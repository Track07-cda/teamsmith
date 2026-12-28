#!/usr/bin/env bash
# teamsmith · PM 相关：up（恢复 PM）/ resume（PM 工具）/ watch（前台巡检）/ pulse（巡检窗口）/ standby（PM 停工）
#
# 设计前提：**不依赖任何 agent（包括 PM）来负责恢复**。
#   - PM 没在跑且有待办 → pulse 用配置的 PM CLI 把它拉起来（Pi 默认 = -c，历史不丢；M8.1 起可用 TEAM_PM_CMD）
#   - agent 停了 → 不管（agent 归 PM 管：team resume）
#   - pulse 自己挂了 → 由 PM 手动 `team pulse up` 重建（**只有一个后端**：同 session 的 tmux 窗口；
#     不引入第二个运行时不代表没有恢复能力：PM 被叫醒后第一件事就是看 pulse status）
# 所有状态都在磁盘上（state/ + docs/ + git 分支），所以任何一环重启都是可续的。
# （v1.36.0 前命令组叫 `team watchdog`、窗口叫 `watchdog`：别名期旧名照用，印一行弃用提示。）

. "${BASH_SOURCE[0]%/*}/pulse-notice.sh"

team_watch_log() { printf '%s\n' "$TEAM_STATE_DIR/watchdog.log"; }

team_wlog() { # <line>
  mkdir -p "$TEAM_STATE_DIR"
  printf '%s %s\n' "$(team_timestamp)" "$1" >> "$(team_watch_log)"
  # 只保留最近 500 行，避免无限长大
  # （注意：必须写成 if 块并显式 return 0——函数最后一条命令失败会让调用方在 set -e 下直接退出）
  local f; f="$(team_watch_log)"
  if [ "$(wc -l < "$f")" -gt 500 ]; then
    tail -n 500 "$f" > "$f.tmp" && mv "$f.tmp" "$f"
  fi
  return 0
}

team_watch_pid_alive() {
  local pidf="$TEAM_STATE_DIR/watchdog.pid" pid
  [ -f "$pidf" ] || return 1
  pid="$(cat "$pidf" 2>/dev/null)"
  if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then return 0; fi
  return 1
}

team_watch_lock() { # 防止两个 watchdog 打架（**自己持有**的锁不是冲突：代码漂移重启用 exec，PID 不变）
  local pid
  pid="$(cat "$TEAM_STATE_DIR/watchdog.pid" 2>/dev/null || true)"
  case "${pid:-}" in
    ''|*[!0-9]*) ;;
    "${BASHPID:-$$}"|"$$") ;;   # 上一版代码就是我们自己（exec 重启）：续用这把锁
    *) if kill -0 "$pid" 2>/dev/null; then
         team_err "巡检已在运行（pid $pid）；停止它：\`team pulse status\` 看详情，kill 掉即可"
         return 1
       fi ;;
  esac
  mkdir -p "$TEAM_STATE_DIR"
  printf '%s\n' "$$" > "$TEAM_STATE_DIR/watchdog.pid"
  return 0
}

team_watch_unlock() { rm -f "$TEAM_STATE_DIR/watchdog.pid"; }

# ---------------------------------------------------------------- 代码快照漂移（M9.8）
# 巡检进程是**长命的**：watchdog 窗口里的 `team monitor` 可以跑几天，而磁盘上的代码随时在更新
# （每次交付都在改 scripts/lib/**）。2026-09-15 的现场：窗口里的进程是前一天 14:12 起来的（v1.19.0），
# 它按旧规则算出「待复验 6」，而同一时刻新进程的 digest 清单是空的 —— 唤醒理由与 digest 分家，
# 根因不是规则写得不一样（早就是同一个函数了），而是**进程里的代码快照过期**。
# 纪律：判定「要不要叫醒 PM」必须用**磁盘上的代码**。所以每一圈先比一次指纹，变了就把自己 exec 成
# 新进程（exec 保留 PID、tmux pane 与 PM 会话，只有代码被换掉），理由写进 watchdog.log 与面板。
# 说明：指纹用文件清单（大小 + mtime + 名字）而不是版本号 —— 版本号靠人记得改，代码改了没升版就测不出来。
team_watch_lib_files() { # → "<大小> <mtime> <名字>" 每行一个（稳定排序；读不到 → 空）
  local d="$TEAM_SKILL_DIR/scripts/lib"
  [ -d "$d" ] || return 0
  ( cd "$d" && ls -l --time-style=+%s ./*.sh 2>/dev/null ) | awk '{print $5, $6, $7}' | sort
}

team_watch_code_fp() { # → 本进程加载的 lib 代码**内容**指纹（读不到 → "-"）
  # 内容而不是版本号：版本靠人记得改（改代码没升版就测不出漂移）；内容级也不漏「同一秒、同样大小的改动」。
  local d="$TEAM_SKILL_DIR/scripts/lib" fp
  [ -d "$d" ] || { printf -- '-\n'; return 0; }
  fp="$(cat "$d"/*.sh 2>/dev/null | cksum | awk '{print $1}')"
  if [ -n "$fp" ]; then printf '%s\n' "$fp"; else printf -- '-\n'; fi
}

team_watch_code_newest_mtime() { # → 磁盘上 lib 文件里最新的 mtime（读不到 → 空）
  team_watch_lib_files | awk '{ if ($2 + 0 > m) m = $2 + 0 } END { if (m > 0) print m }'
}

# <启动指纹> <子命令> [子命令参数…]：磁盘上的代码与本进程启动时不同 → 用新代码 exec 自己。
team_watch_reexec_if_stale() { # <启动指纹> <子命令> [子命令参数…]
  local fp0="${1:-}" cmd="${2:-}" fp
  [ -n "$cmd" ] || return 0
  shift 2
  fp="$(team_watch_code_fp)"
  case "${fp:-}" in ''|'-') return 0 ;; esac
  [ "$fp" = "$fp0" ] && return 0
  team_wlog "巡检进程的代码快照过期（本进程 v$TEAM_VERSION，$fp0 → 磁盘 $fp）→ 用磁盘上的代码重启本进程"
  team_warn "巡检进程的代码不是磁盘上的最新版（本进程 v$TEAM_VERSION）：用磁盘上的代码重启它，窗口与 PM 不受影响"
  exec bash "$TEAM_SKILL_DIR/scripts/team" "$cmd" "$@"
}

# 窗口里的巡检进程是什么时候起来的（watchdog-status 用它报「代码快照过旧」）。
team_watch_process_start_epoch() { # <tmux 目标> → 进程启动的 epoch 秒（判不出 → 空）
  local pid et
  pid="$(team_tmux display-message -p -t "$1" '#{pane_pid}' 2>/dev/null | head -1 || true)"
  case "${pid:-}" in ''|*[!0-9]*) return 0 ;; esac
  et="$(ps -o etimes= -p "$pid" 2>/dev/null | tr -d ' ' || true)"
  case "${et:-}" in ''|*[!0-9]*) return 0 ;; esac
  printf '%s\n' "$(( $(date +%s) - et ))"
}

team_watch_snapshot_line() { # <窗口进程启动 epoch|空> → 一行说明（空 = 判不出）
  local started="${1:-}" newest
  case "$started" in ''|*[!0-9]*) return 0 ;; esac
  newest="$(team_watch_code_newest_mtime)"
  case "$newest" in ''|*[!0-9]*) return 0 ;; esac
  if [ "$newest" -gt "$started" ]; then
    printf '★ 过旧：窗口里的巡检进程启动于 %ss 前，之后 scripts/lib 又更新过 → 唤醒理由可能比 digest 旧；跑 %s pulse restart\n' \
      "$(( $(date +%s) - started ))" "$TEAM_CLI"
  else
    printf '与磁盘上的 scripts/lib 一致（进程起来之后代码没变过）\n'
  fi
}

# P36（C）：启动前的只读探测 —— 同一个 cwd 里还活着的 PM CLI 会话（`-c` 会按目录续上一个会话，
# 两个进程续同一个会话文件 = 双写）。**只提示、不阻断**；也不碰 M6.5 的 PM 判活/替换语义。
team_pm_same_dir_warn() {
  local pids n
  pids="$(team_pm_other_sessions_in_dir "$TEAM_MAIN_ROOT")"
  [ -n "$pids" ] || return 0
  n="$(printf '%s\n' "$pids" | wc -l | tr -d ' ')"
  team_warn "检测到同目录（$TEAM_MAIN_ROOT）还有 $n 个活着的 $(team_pm_cli_name) 会话：pid $(printf '%s' "$pids" | tr '\n' ' ' | sed 's/ $//')"
  team_warn "  默认的 -c 按目录续上一个会话：两个进程同时写同一个会话文件，可能互相覆盖"
  team_dim "  建议：先退出它；或者在干净的新会话里跑 $TEAM_CLI up --fresh-pm（本次新开一场对话）"
}


# ---------------------------------------------------------------- 启动自愈（P261 · startup-self-heal）
# 落点分工（design §1）：纯决策在 cmd-config.sh（team_config_migration_*），这里只做编排：打印、备份、
# 复用同一个写入器、exec 自己、身份预告、版本提示。一个字节都不写的承诺由纯决策层保证。
team_up_migration_rows_text() { # 逐键 before → after（值可见）
  local row old_key old_val new_key new_val note
  while IFS='|' read -r old_key old_val new_key new_val note; do
    [ -n "$old_key" ] || continue
    printf '  %s %s → %s %s%s\n' "$old_key" "$old_val" "$new_key" "$new_val" "${note:+（$note）}"
  done <<< "${TEAM_MIGRATION_ROWS:-}"
}
team_up_migration_backup_line() { # 备份与还原命令（同一份文本给成功路径与失败路径）
  local backup="$1" cfg="$2"
  printf '  备份：%s\n  还原：cp %q %q\n' "$backup" "$backup" "$cfg"
}
# 迁移可用（action=apply）时的逐键表 + 备份路径 + 为什么。
team_up_migration_preview() { # <cfg> <备份路径> → stdout 预告块
  printf 'i 检测到旧形状配置（迁移 %s：形状 %s → %s，%s 引入）；值一个都不改：\n' \
    "${TEAM_MIGRATION_ROW:-m1}" "${TEAM_MIGRATION_FROM:-1}" "${TEAM_MIGRATION_TO:-2}" "${TEAM_MIGRATION_INTRODUCED:-0.2.0}"
  team_up_migration_rows_text
  team_up_migration_backup_line "$2" "$1"
  [ -z "$TEAM_MIGRATION_NOTES" ] || printf '  推导说明：%s\n' "$TEAM_MIGRATION_NOTES"
  printf '  为什么：0.2.0 起派单按任务类别选模型（brief 的 category: 行）；这两个退休键不再被读取。\n'
}
# 迁移决策与编排（design §1 的 1/1a/1b/1c）。0 = 继续；1 = 拒绝（已打印）；10 = 已在 print 下预告了迁移
team_up_migration_step() { # <print|no-migrate|real> <argv…>
  local mode="$1"; shift
  local cfg; cfg="$(team_config_contract_path)" || return 1
  if ! team_config_migration_plan "$cfg"; then
    team_err "启动迁移拒绝（${TEAM_MIGRATION_SHAPE:-unknown}）：${TEAM_MIGRATION_WHY}"
    team_dim "  一个字节都没写（不写配置、不建备份、不写审计）" >&2
    if [ -n "${TEAM_MIGRATION_PARTIAL_MAP:-}" ]; then
      printf '  其余已推导出的对可以先手工提交（非法那一对用占位符）：\n    %s config upgrade-models \\\n      --task-models '"'"'%s'"'"' \\\n      --pm-model '"'"'<独立模型>'"'"' --dry-run\n' \
        "$TEAM_CLI" "$TEAM_MIGRATION_PARTIAL_MAP"
    fi
    team_dim "  手工路线：$TEAM_CLI config upgrade-models --task-models '<完整映射>' --pm-model '<独立模型>' --dry-run" >&2
    return 1
  fi
  [ "$TEAM_MIGRATION_ACTION" = 'apply' ] || return 0
  local ts; ts="$(date -u +%Y%m%dT%H%M%SZ)"
  local backup="$TEAM_MIGRATION_BACKUP_HINT"
  [ -n "$backup" ] || backup="$(team_config_backup_dir)/$(team_config_backup_name "$cfg" "$ts")"
  if [ "$mode" = 'print' ]; then
    team_up_migration_preview "$cfg" "$backup"
    return 10
  fi
  if [ "$mode" = 'no-migrate' ]; then
    team_err "--no-migrate：不写盘，也不启动（旧形状配置还在）"
    printf '  修法（建议·按你现在的配置推导，类别名可以改）：\n    %s config upgrade-models \\\n      --task-models '"'"'%s'"'"' \\\n      --pm-model '"'"'%s'"'"' --dry-run\n' \
      "$TEAM_CLI" "$TEAM_MIGRATION_MAP" "$TEAM_MIGRATION_PM"
    [ -z "$TEAM_MIGRATION_NOTES" ] || printf '  （推导说明：%s）\n' "$TEAM_MIGRATION_NOTES"
    team_dim "  手工事务路线（去掉 --no-migrate 就是自动）：$TEAM_CLI config upgrade-models --task-models '<完整映射>' --pm-model '<独立模型>' --yes" >&2
    return 1
  fi
  # 真实迁移：计划 → 备份 → 同一个写入器（actor=up-migration，附形状号）→ 结果/还原 → exec 自己
  team_up_migration_preview "$cfg" "$backup"
  mkdir -p "$TEAM_STATE_DIR" 2>/dev/null || true
  local fp; fp="$(team_config_fingerprint "$cfg")"
  if ! backup="$(team_config_backup_write "$cfg" "$ts")"; then
    team_err "迁移中止：备份写不出来（$backup）—— 配置一个字节都没动"
    return 1
  fi
  local rc=0
  team_with_lock "config:$cfg" team_config_locked_call team_config_upgrade_transaction \
    "$cfg" "$TEAM_MIGRATION_MAP" "$TEAM_MIGRATION_PM" 0 "$fp" 'up-migration' \
    "TEAM_CONFIG_VERSION=$TEAM_CONFIG_SHAPE_CURRENT" || rc=$?
  if [ "$rc" != 0 ]; then
    team_err "迁移写入失败（rc=$rc）：配置保持原样（或已由事务回滚）"
    team_up_migration_backup_line "$backup" "$cfg" >&2
    return 1
  fi
  team_up_migration_backup_line "$backup" "$cfg"
  team_ok "迁移完成（审计已写）：重新执行 up 读取新配置"
  export TEAM_MIGRATION_BACKUP="$backup"
  exec bash "$TEAM_SKILL_DIR/scripts/team" up "$@"
}
# 迁移之后仍失败：信息里带上本次迁移的备份与还原命令（design §5；--print 不设置该变量）。
team_up_backup_note() {
  [ -n "${TEAM_MIGRATION_BACKUP:-}" ] || return 0
  team_dim "  本次迁移的还原命令：cp $(printf '%q' "$TEAM_MIGRATION_BACKUP") $(printf '%q' "$TEAM_CONFIG")" >&2
}
# --print 的身份预告（design §7）：不写盘；缺记录 → 打印将要登记的那一行；不一致 → 两边值 + 拒绝。
team_pm_identity_preview() { # → 0 = 一致/将登记；1 = 不一致（已打印两边值）
  local want_model want_resume
  want_model="$(team_pm_model_resolve)"; want_resume="$(team_pm_resume_key)"
  if [ ! -f "$TEAM_STATE_DIR/pm-launch.env" ]; then
    printf 'i 身份预告：此前没有启动记录；这次启动会登记 model=%s resume_key=%s mode=%s（要换 PM 模型必须 --fresh-pm）\n' \
      "$want_model" "$want_resume" "$(case "$(team_pm_continuity)" in continued:*) printf continued ;; *) printf fresh ;; esac)"
    return 0
  fi
  if ! team_pm_metadata_load; then
    team_err "身份预告：已有记录不可读/不属于本项目本窗口/是旧版本（${TEAM_IDENTITY_DIAGNOSTIC:-unreadable}）→ 启动时会拒绝"
    return 1
  fi
  if [ "$TEAM_PM_SELECTED_MODEL" != "$want_model" ] || [ "$TEAM_PM_RECORDED_RESUME_KEY" != "$want_resume" ]; then
    team_err "身份预告：recorded model=$TEAM_PM_SELECTED_MODEL（suffix 显式）≠ 现在 model=$want_model；recorded resume_key=$TEAM_PM_RECORDED_RESUME_KEY ≠ 现在 resume_key=$want_resume → 启动时会拒绝（--fresh-pm 或 --adopt-pm-identity --yes）"
    return 1
  fi
  printf 'i 身份预告：记录与当前解析一致（model=%s resume_key=%s）\n' "$want_model" "$want_resume"
  return 0
}

# 版本提示（design §8）：只在 team up 真实运行时触发；有界 ≤2s、缓存 24h、除「本地落后」外一律静默、不改 rc。
team_version_newer() { # <local> <published> → 0 = published 的数字段严格更大
  local -a ls ps; local i a b
  IFS=. read -r -a ls <<< "${1%%[-+]*}"
  IFS=. read -r -a ps <<< "${2%%[-+]*}"
  for i in 0 1 2; do
    a="${ls[$i]:-0}"; b="${ps[$i]:-0}"
    case "$a$b" in *[!0-9]*) return 1 ;; esac
    [ "$b" -gt "$a" ] && return 0
    [ "$b" -lt "$a" ] && return 1
  done
  return 1
}
team_update_lookup() { # → stdout npm 上的最新版本（严格 ^[0-9]+.[0-9]+.[0-9]+$）；查不到 → 空
  command -v npm >/dev/null 2>&1 || return 0
  local tmp rc=0 pid i=0 out
  team_tmp_root_prepare >/dev/null 2>&1 || true
  team_tmp_root_prepare >/dev/null 2>&1 || true
  tmp="$(mktemp "$(team_tmp_root)/teamsmith-npm.$(team_project_ns).XXXXXX" 2>/dev/null)" || return 0
  if command -v timeout >/dev/null 2>&1; then
    timeout 2 npm view teamsmith version --registry https://registry.npmjs.org >"$tmp" 2>/dev/null || rc=$?
  else
    npm view teamsmith version --registry https://registry.npmjs.org >"$tmp" 2>/dev/null &
    pid=$!
    while [ "$i" -lt 20 ]; do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; i=$((i+1)); done
    if kill -0 "$pid" 2>/dev/null; then kill -TERM "$pid" 2>/dev/null || true; rc=124; fi
    wait "$pid" 2>/dev/null || { [ "$rc" != 0 ] || rc=1; }
  fi
  out="$(tr -d '[:space:]' < "$tmp" 2>/dev/null || true)"
  rm -f "$tmp"
  [ "$rc" = 0 ] || return 0
  case "$out" in
    [0-9]*.[0-9]*.[0-9]*) case "$out" in *[!0-9.]*) return 0 ;; esac; printf '%s\n' "$out" ;;
    *) return 0 ;;
  esac
}
team_update_cache_write() { # <epoch> <latest|-> <local>（原子写；失败也不影响启动）
  local f="$TEAM_STATE_DIR/update-check.env" tmp
  mkdir -p "$TEAM_STATE_DIR" 2>/dev/null || return 0
  tmp="$f.tmp.$$"
  if printf 'CHECKED_AT=%s\nLATEST=%s\nLOCAL=%s\n' "$1" "$2" "$3" > "$tmp" 2>/dev/null; then
    mv -f "$tmp" "$f" 2>/dev/null || rm -f "$tmp"
  else
    rm -f "$tmp"
  fi
  return 0
}
team_update_check_notice() { # 真实 up 的版本提示：打一行或什么都不打；任何失败都不改 rc
  [ "${TEAM_UPDATE_CHECK:-1}" = "0" ] && return 0
  local cache="$TEAM_STATE_DIR/update-check.env" now checked='' latest='' local_v="${TEAM_VERSION:-0.0.0}"
  now="$(date +%s)"
  if [ -f "$cache" ]; then
    checked="$(sed -n 's/^CHECKED_AT=//p' "$cache" 2>/dev/null | head -1)"
    latest="$(sed -n 's/^LATEST=//p' "$cache" 2>/dev/null | head -1)"
  fi
  case "$checked" in ''|*[!0-9]*) checked=0 ;; esac
  if [ "$checked" = 0 ] || [ $((now - checked)) -ge 86400 ] || [ -z "$latest" ]; then
    latest="$(team_update_lookup)"
    [ -n "$latest" ] || latest='-'
    team_update_cache_write "$now" "$latest" "$local_v"
  fi
  [ "$latest" = '-' ] && return 0
  team_version_newer "$local_v" "$latest" || return 0
  printf 'i teamsmith %s is installed; npm has %s (this tool never installs itself). Optional first-time shared discovery: team install. Upgrade: npm i -g teamsmith@%s --registry https://registry.npmjs.org\n' \
    "$local_v" "$latest" "$latest"
  return 0
}

# ---------------------------------------------------------------- team up
# 人来跑的工具：把 PM 恢复起来。
# agent 归 PM 管，所以默认不动 agent；要顺手把停了的 agent 也续起来就加 --agents。
team_cmd_up() {
  local with_agents=0 show_prompt=0 pm_fail=0 pm_fresh=0 no_migrate=0 adopt_pm=0 register=0
  local -a up_argv=("$@")
  while [ $# -gt 0 ]; do
    case "$1" in
      --agents) with_agents=1; shift ;;
      --fresh-pm) pm_fresh=1; shift ;;
      --print) show_prompt=1; shift ;;
      --no-migrate) no_migrate=1; shift ;;
      --adopt-pm-identity) adopt_pm=1; shift ;;
      -*) team_usage_die "up: 未知参数 $1" ;;
      *) team_usage_die "up: 多余参数 $1" ;;
    esac
  done
  # P36（A）：--fresh-pm 只影响**这一次启动**（与 dispatch/resume 的 --fresh 同族：不写进配置）。
  # 导出给同一次启动里的 team_pm_pi_args / team_pm_launch_cmd / team_pm_continuity。
  [ "$pm_fresh" = "1" ] && export TEAM_PM_FRESH_LAUNCH=1

  # P261 ①（design §1）：迁移决策在所有其它步骤**之前**（身份守卫之前、建场地之前、拉起 PM 之前）。
  local up_mode=real mig=0
  [ "$show_prompt" = "1" ] && up_mode=print
  [ "$no_migrate" = "1" ] && up_mode=no-migrate
  # 建议命令里打印的是**将要使用的**备份路径（真跑时才创建）；plan 已就绪时先算出来。
  TEAM_MIGRATION_BACKUP_HINT=''
  team_up_migration_step "$up_mode" "${up_argv[@]}" || mig=$?
  if [ "$mig" = 1 ]; then
    team_up_backup_note
    return 1
  fi

  if [ "$show_prompt" = "1" ]; then
    if [ "$mig" = 10 ]; then
      # 旧配置的 --print：只预告（逐键表 + 备份路径 + 身份预告），不打印基于**未迁移**值的启动命令，
      # 也不为预览开 guard 投影通道（design §6 裁定点 7）；迁移可用时退 0。
      team_pm_identity_preview || true
      printf '\n（迁移后重跑 %s up --print 才有完整启动预览；迁移可用时 --print 退 0）\n' "$TEAM_CLI"
      printf '（本可检查 npm 上的新版本：--print 下不联网、不写缓存）\n'
      return 0
    fi
    if ! team_pm_identity_guard; then
      # --print 不写盘（design §6/§7）：adopt 的写入只发生在真实启动路径上。
      [ "$adopt_pm" != 1 ] || team_dim "  --print 不写盘：--adopt-pm-identity 的写入只发生在真实启动时（去掉 --print 重跑）" >&2
      team_up_backup_note; return 1
    fi
    team_pm_identity_preview || true
    team_pm_prompt
    # P36（A）：--print 是「看清这一次启动」的地方 —— 会话判定（fresh:/continued:/lost:）与渲染出的
    # 完整命令都要看得见、能断言（有没有 -c 一眼可见）。不写任何状态、不动 tmux。
    printf '\n—— 本次启动 ——\n会话判定：%s\n完整命令：%s\n' \
      "$(team_pm_continuity)" \
      "$(team_pm_launch_cmd "$(team_pm_prompt_file)" "$(team_pm_spawn_file)")"
    printf '（本可检查 npm 上的新版本：--print 下不联网、不写缓存）\n'
    return 0
  fi

  team_require_docs
  team_require_cmd tmux "team up 需要 tmux（PM 跑在 tmux 窗口里）"
  team_assert_own_session "team up" || team_die "team up 拒绝在「不属于本项目的 session」上动手（见上）"
  team_hdr "teamsmith up · $TEAM_PROJECT（只负责 PM）"

  # Running/starting PM is never restarted by a policy edit. Otherwise guard BEFORE windows.
  case "$(team_pm_state)" in
    running:*|starting:*)
      # P261：adopt 声明的是**这次续跑**的身份，而运行中的 PM 的身份就是记录里那一个（政策改变不重启它）。
      # 这时写记录会把它改成「没有在跑的那个模型」，下一次续跑就接着一份对不上的会话 —— 拒绝，并给两条路。
      if [ "$adopt_pm" = "1" ]; then
        team_err "--adopt-pm-identity：PM 正在运行/正在起（$(team_pm_state)），它的身份是记录里那一个；这次不写记录"
        team_dim "  要换续跑身份：等 PM 停了再 $TEAM_CLI up --adopt-pm-identity [--yes]；要换 PM 模型：$TEAM_CLI up --fresh-pm" >&2
        return 1
      fi ;;
    *)
      if [ "$adopt_pm" = "1" ]; then
        team_pm_identity_adopt "${TEAM_ASSUME_YES:-0}" || { team_up_backup_note; return 1; }
      fi
      team_pm_identity_guard || { team_up_backup_note; return 1; }
      register=0; [ "${TEAM_PM_IDENTITY_REGISTER:-0}" = 1 ] && register=1 ;;
  esac
  # 1) tmux 场地：人跑 up 就是明确要求“把工地建起来”，所以这里允许建 session/窗口
  if ! team_tmux_has_session "$TEAM_SESSION"; then
    team_warn "tmux session '$TEAM_SESSION' 不存在：重建"
    team_tmux_ensure_session
    team_tmux set-option -t "$TEAM_SESSION" destroy-unattached off >/dev/null 2>&1 || true
  fi
  if ! team_pm_window_exists; then
    # V60 R2：这里曾经是 `|| true` + 无条件的成功行 —— 窗口没建出来（tmux 起不来 / 路径不可用）时
    # 用户看到的是「✓ 创建 PM 窗口」，接着 up 按「窗口存在」的样子往下走。失败就用 rc 说话：
    # 点名目标、保留 tmux 自己的诊断（不重定向），不打印成功行、也不继续。
    local pm_win_rc=0
    team_tmux_new_window "$TEAM_SESSION" "$TEAM_PM_WINDOW" || pm_win_rc=$?
    if [ "$pm_win_rc" != "0" ]; then
      team_err "创建 PM 窗口失败（$TEAM_SESSION:$TEAM_PM_WINDOW，tmux new-window rc=$pm_win_rc；上面是 tmux 的诊断）：窗口不存在，PM 没有起来"
      team_dim "  修法：确认 tmux server 可用（tmux ls）后重跑 $TEAM_CLI up；窗口在、里面是空的：up 会重启 PM" >&2
      team_up_backup_note
      return 1
    fi
    team_ok "创建 PM 窗口 $TEAM_SESSION:$TEAM_PM_WINDOW"
  fi

  # 2) PM 进程
  local pm_state; pm_state="$(team_pm_state)"
  case "$pm_state" in
    running:*) team_ok "PM 在运行（${pm_state#running:}）"
               [ "$pm_fresh" = "1" ] && team_dim "  --fresh-pm 只影响“这一次启动”：PM 已在运行，没有发生启动（要新开会话：先退出它，再跑 $TEAM_CLI up --fresh-pm）" ;;
    starting:*)
               # M7.2：启动在飞行中（另一支巡检/另一条 up 已经拉过它）——再 respawn 一次会杀掉正在起来的 PM
               team_warn "PM 正在启动（${pm_state#starting:}；证据：$(team_pm_evidence "$pm_state")）：不重复拉起"
               team_dim "  等它起来；若卡住：启动标记会过期（TEAM_PM_START_WAIT=${TEAM_PM_START_WAIT:-6}s + 5s），过期后再跑 $TEAM_CLI up；证据看 $TEAM_CLI pulse status" ;;
    idle:*)    team_warn "PM 没在跑（空提示符）：启动 $(team_pm_cli_name)"
               team_pm_same_dir_warn
               if team_pm_start; then
                 team_ok "PM 已启动（cli=$(team_pm_cli_name)，proof=$(team_pm_proof || echo '?')，$(team_pm_identity_claim)）"
               else
                 pm_fail=1
                 team_err "PM 启动失败：请手动到 $TEAM_SESSION:$TEAM_PM_WINDOW 里跑 $(team_pm_bin_path)；诊断见 $(team_pm_launch_failed_log)"
               fi ;;
    unknown:*)
               # 窗口里是本项目 cwd 的**非 PM** 进程（新建空窗的瞬态、sleep、编辑器…）：
               # 不是 PM 就不能压制恢复（M6.5 就是「空窗被当成 PM，up 什么也不干还说成功」）
               local _ucwd; _ucwd="$(team_pane_cwd "$(team_pm_target)" 2>/dev/null || echo '?')"
               team_warn "PM 窗口里有非 PM 进程（${pm_state#unknown:}，cwd=$_ucwd）：不算存活"
               team_pm_same_dir_warn
               if team_pm_start; then
                 team_ok "PM 已启动（替换了非 PM 进程；cli=$(team_pm_cli_name)，proof=$(team_pm_proof || echo '?')，$(team_pm_identity_claim)）"
               else
                 pm_fail=1
                 team_err "PM 启动失败：请手动到 $TEAM_SESSION:$TEAM_PM_WINDOW 里跑 $(team_pm_bin_path)；诊断见 $(team_pm_launch_failed_log)"
               fi ;;
    foreign:*)
               local _cwd; _cwd="$(team_pane_cwd "$(team_pm_target)" 2>/dev/null || echo '?')"
               if [ "${TEAM_REPLACE_FOREIGN_PM:-0}" = "1" ]; then
                 team_warn "PM 窗口被外来进程占用（cwd=$_cwd）：按 TEAM_REPLACE_FOREIGN_PM=1 覆盖"
                 team_pm_same_dir_warn
                 if team_pm_start; then
                   team_ok "PM 已启动（覆盖了外来进程；proof=$(team_pm_proof || echo '?')）"
                 else
                   team_err "覆盖失败：看上面的原因"
                 fi
               else
                 pm_fail=1
                 team_warn "PM 窗口 $TEAM_SESSION:$TEAM_PM_WINDOW 被不属于本项目的进程占用（cwd=$_cwd）：不覆盖、也不新开窗口"
                 team_dim "  关掉那个窗口（或改窗口名）后重跑 $TEAM_CLI up；确认要覆盖：TEAM_REPLACE_FOREIGN_PM=1 $TEAM_CLI up"
               fi ;;
    *)         pm_fail=1; team_warn "PM 窗口状态异常（$pm_state）：不抢窗口" ;;
  esac

  # 3) 可选：agent 续跑（默认不做：agent 由 PM 决定）
  if [ "$with_agents" = "1" ]; then
    team_info ""
    team_cmd_resume
  else
    team_dim "  agent 不归 pulse/up 管：需要续跑时跑 $TEAM_CLI resume [--dry-run]"
  fi

  # P261 ②（design §7）：缺记录时登记本次启动身份并说明（写入由成功启动后的 publish 完成）；
  # --adopt-pm-identity 的声明行由 team_pm_identity_adopt 打印（那一刻就写完了）。
  if [ "$register" = 1 ] && [ "$pm_fail" != 1 ]; then
    if team_pm_metadata_load 2>/dev/null; then
      printf 'i 此前没有启动记录；已登记本次启动身份：model=%s resume_key=%s mode=%s（要换 PM 模型必须 --fresh-pm）\n' \
        "$TEAM_PM_SELECTED_MODEL" "$TEAM_PM_RECORDED_RESUME_KEY" "$TEAM_PM_RECORDED_MODE"
    else
      printf 'i 此前没有启动记录；本次启动的身份登记未确认（记录读不回来）\n'
    fi
  fi

  if team_in_standby; then
    team_warn "注意：当前 standby on（原因：$(team_standby_reason || echo -)）。pulse 不会自动叫醒 PM；处理好后跑 $TEAM_CLI standby off"
  fi

  team_info ""
  team_capacity_line
  # P276：孤儿席位进程读数（启动决策**之后**的一行；只读、不发信号）
  team_orphan_up_line
  team_dim "  旁观：tmux attach -t $TEAM_SESSION ｜ 待办：$TEAM_CLI digest"
  # P261 ③（design §8）：版本提示在启动决策**之后**，任何失败都不改 rc、不启动/停止任何东西。
  team_update_check_notice || true
  team_up_backup_note
  # 状态就是承诺：PM 没起来就不许退 0（否则脚本里的 `team up && …` 会把失败当成功）
  [ "$pm_fail" = "1" ] && return 1
  return 0
}

# ---------------------------------------------------------------- team resume（PM 的工具）
# 注意：watchdog 不调用这个。agent 的启停由 PM 决定（PM 开场会 --dry-run 看一眼）。
team_cmd_resume() {
  local only="" all=1 dry=0 quiet=0 failed=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --agent) only="${2:?}"; all=0; shift 2 ;;
      --all) all=1; shift ;;
      --dry-run) dry=1; shift ;;
      --quiet) quiet=1; shift ;;
      -*) team_usage_die "resume: 未知参数 $1" ;;
      # 位置参数也当 agent 名（外部项目反馈：team resume dev 应该能用）
      *) if [ -z "$only" ]; then only="$1"; all=0; shift; else team_usage_die "resume: 多余参数 $1"; fi ;;
    esac
  done
  team_require_docs
  [ -n "$only" ] && team_require_agent "$only"

  local a task taskfile live=0 n=0
  [ "$quiet" != "1" ] && team_hdr "teamsmith resume · $TEAM_PROJECT"
  for a in $(team_agents); do
    [ -n "$only" ] && [ "$a" != "$only" ] && continue
    task="$(team_state_get "$a" task '')"
    if [ -z "$task" ]; then
      if [ -n "$only" ]; then
        team_err "$a: no recorded assignment to resume；保留磁盘交接后显式 dispatch <task> <brief> --fresh"
        failed=1
      fi
      continue
    fi
    if team_agent_live "$a"; then live=$((live + 1)); continue; fi
    taskfile="$(team_state_get "$a" taskfile '')"
    if [ ! -f "$taskfile" ]; then
      team_warn "$a：任务 $task 的任务书不见了（$taskfile）→ 跳过"
      failed=1
      [ "$dry" != 1 ] || continue
      team_cmd_thread "$a" --re "$task" "pulse 想续跑 $task，但任务书 $taskfile 不存在。请 PM 重新生成或改用 --task 指定。" >/dev/null 2>&1 || true
      team_inbox_append "$a" blocked "pulse: 任务书丢失，无法续跑 $task"
      continue
    fi
    n=$((n + 1))
    if [ "$dry" = "1" ]; then
      # P240：dry-run 是 PM「一眼看清哪些席位有活可续」的清单入口（workflows.md：the PM looks for itself）。
      # P228 的合同要求 dry-run 解析与真派单同一套预检/计划（退非 0、不写盘），那条走下面的 --print；
      # 但清单行本身是既有输出契约（--select 11c / 6k⑥ / M9.3-③ 都钉它），两个都要在：先列清单，再看计划。
      printf '  %s 可续跑：%s → %s\n' "$a" "$task" "$taskfile"
      team_cmd_dispatch "$a" "$task" "$taskfile" --print || failed=1
    else
      team_info "  续跑 $a · $task"
      # M9.3：resume / `up --agents` 与 dispatch 共用同一扇门，而它们派的**永远是这个 agent 自己
      # 记着的任务** —— 在叠任务守卫眼里就是「同一任务 = 继续」，不会被拦；要拦的是「另一个任务
      # 压着这个 agent」（state 与这次要派的 ID 不一致），那由 dispatch 里的守卫统一负责。
      if team_cmd_dispatch "$a" "$task" "$taskfile"; then
        team_wlog "resume agent=$a task=$task"
      else
        # 常见两类：容量/并发排队（正常），或工作树状态不允许（需要 PM 处理）
        failed=1
        team_warn "$a 续跑没成功：看上面一行原因（容量/并发属正常排队；工作树脏/分支不对要 PM 处理）"
      fi
    fi
  done
  if [ "$n" -eq 0 ]; then
    [ "$quiet" != "1" ] && team_dim "  没有需要续跑的 agent（在跑 $live 个）"
  fi
  return "$failed"
}

# ---------------------------------------------------------------- team watch
# pulse 就是“定时看看有没有活儿，并叫醒 PM”：
#   ① 每次记一行容量趋势
#   ② PM 在跑：只按当前可处理的事项决定普通提醒。
#   ③ PM 不在跑：仍按原有待办计数、身份和配额决定是否拉起。
#   ④ Standby 不发送普通提醒、不拉起 PM。
# 不管 tmux 布局（除非 TEAM_PULSE_REBUILD_TMUX=1），不管 agent（那是 PM 的事）。
team_watch_once() {
  mkdir -p "$TEAM_STATE_DIR"
  # M50：巡检是长驻进程 —— 每拍开一个扫描新纪元，缓存绝不跨拍（拍内的重复读吃缓存）
  team_scan_refresh

  # ① 容量留痕（只观察，不干预）
  local cap; cap="$(team_capacity_line)"
  printf '%s %s\n' "$(team_timestamp)" "$cap" >> "$TEAM_STATE_DIR/capacity.log"
  if [ "$(wc -l < "$TEAM_STATE_DIR/capacity.log")" -gt 500 ]; then
    tail -n 500 "$TEAM_STATE_DIR/capacity.log" > "$TEAM_STATE_DIR/capacity.log.tmp" && \
      mv "$TEAM_STATE_DIR/capacity.log.tmp" "$TEAM_STATE_DIR/capacity.log"
  fi
  printf '%s %s\n' "$(date +%s)" "$(team_timestamp)" > "$TEAM_STATE_DIR/watchdog.last"

  # ①a 席位死因（agent-death-reason）：停跑席位分类 → 未记录的异常死亡先落 deaths.log 再入队 knock。
  #     放在 outbox drain **之前**：PM 窗口空闲时同拍就能投出去；放待命判断之前，standby 在步内自己顺延。
  team_watch_deaths_step

  # ①b 延后投递：一拍排一次水（delivery-guard 的第二个调用者）。
  #     放在待办/待命判断之前：队列里的消息是人或别的路径明确要投的，不属于「待办」，
  #     也不该因为 PM standby 而烂在队列里。没有 daemon：不新建窗口、不留后台进程。
  team_outbox_drain --quiet
  # delivery-truth D2：阻碍（geometry-untrusted / queue-stalled）在巡检日志里留一条可审计记录 ——
  # 巡检不承诺「清空后自动投递」，也不静默：held 的条目与诊断 sidecar 同时可见（status/digest/panel）。
  if [ "${TEAM_OUTBOX_LAST_IMPEDED:-0}" -gt 0 ]; then
    team_wlog "outbox-impeded n=${TEAM_OUTBOX_LAST_IMPEDED} reason=${TEAM_OUTBOX_LAST_IMPEDED_REASON:--}（held/：原因与恢复见 $TEAM_CLI outbox list）"
  fi

  local st; st="$(team_pm_state)"
  if [[ "$st" == running:* ]]; then
    team_pulse_nudge_running "$st"
    return 0
  fi

  # Counts still govern non-running recovery, not ordinary running-PM notices.
  team_scan_warm --reports
  local counts text sig
  counts="$(team_panel_pending_counts_fast || true)" # Existing partial-statistic recovery behavior.
  text="$(team_pending_text "$counts")"
  sig="$(team_pending_sig "$counts")"

  # ④ 待命：PM 明确说了不要叫醒它
  if team_in_standby; then
    local sbreason; sbreason="$(team_standby_reason || echo -)"
    if [ "$sig" != "$(team_state_get _watch last_sig '')" ] || [ -n "$text" ]; then
      team_state_set _watch last_sig "$sig"
      team_wlog "standby 中：不叫醒 PM（原因：$sbreason）${text:+；待办积压：$text}"
    fi
    return 0
  fi

  # ③a 没待办：不叫醒、不启动（不要求 PM 一直跑）
  if [ -z "$text" ]; then
    if [ "$(team_state_get _watch last_sig '')" != "$sig" ]; then
      team_state_set _watch last_sig "$sig"
      team_wlog "无待办：不叫醒 PM"          # 日志去重（避免每 15 分钟刷一行）
    fi
    team_dim "pulse: 无待办（PM 未在跑：不启动，等有活再叫）"
    return 0
  fi

  # ③b' 有启动在飞行中（state/pm.pid.starting 新鲜）：既不能当它是活的去提醒，更不能当它不在再拉一个 ——
  #      再 respawn 一次会杀掉正在起来的 PM，配额也会把一次启动记成两次（M7.2 实测的根因）。
  if [ "${st%%:*}" = "starting" ]; then
    team_wlog "PM 正在启动（证据：$(team_pm_evidence "$st")）→ 不重复拉起、不计数（待办：$text）"
    team_dim "pulse: PM 正在启动（${st#starting:}）→ 不重复拉起（待办：$text）"
    return 0
  fi

  if ! team_pm_identity_guard; then
    team_wlog "PM continuity blocked；人工 $TEAM_CLI up --fresh-pm；不计 attempt/restart，不建窗"
    return 0
  fi
  # ③c 有待办但 PM 没在跑 → 把它拉起来（除非 tmux 场地不在且不允许重建）
  #     idle（空提示符）与 unknown（本项目里的非 PM 占用者）都算「没有 PM」；foreign 不碰。
  case "$st" in
    idle:*) ;;
    unknown:*) team_wlog "PM 窗口里不是 PM（$st）：按「没有 PM」处理" ;;
    *)
      if [ "$TEAM_PULSE_REBUILD_TMUX" = "1" ]; then
        if ! team_assert_own_session "pulse 重建 tmux"; then
          team_wlog "拒绝重建：session '${TEAM_SESSION:-}' 不属于本项目（授权后加 --yes 或 TEAM_ALLOW_FOREIGN_SESSION=1）"
          return 0
        fi
        if ! team_tmux_has_session "$TEAM_SESSION"; then
          team_wlog "tmux session 丢失，重建（TEAM_PULSE_REBUILD_TMUX=1）"
          team_tmux_ensure_session
          team_tmux set-option -t "$TEAM_SESSION" destroy-unattached off >/dev/null 2>&1 || true
        fi
        if ! team_pm_window_exists; then
          team_wlog "PM 窗口丢失，重建（TEAM_PULSE_REBUILD_TMUX=1）"
          team_tmux_new_window "$TEAM_SESSION" "$TEAM_PM_WINDOW" || true
        fi
      else
        if [ "$sig" != "$(team_state_get _watch last_sig '')" ]; then
          team_state_set _watch last_sig "$sig"
          team_wlog "有待办（$text）但 PM 找不到（$st；证据：$(team_pm_evidence "$st")）：pulse 不管 tmux，不重建；请人工 $TEAM_CLI up"
          team_warn "pulse: 有待办（$text）但 PM 找不到（$st）—— tmux 场地不在，需要人工 $TEAM_CLI up（不想人工就设 TEAM_PULSE_REBUILD_TMUX=1）"
        fi
        return 0
      fi ;;
  esac

  # 配额只拦「真的再拉一次」；记账（pm-restarts.log）推迟到拉起成功之后 ——
  # 失败/超时不再吃掉一次配额（以前失败也记一行，日志里的「重启 N 次」就不是事实）。
  if ! team_pm_restart_allowed; then
    team_wlog "PM 拉起被配额拦下（$st；证据：$(team_pm_evidence "$st")；待办：$text）"
    team_warn "pulse: PM 拉起失败或被配额拦下（$st；待办：$text）"
    return 0
  fi
  team_pm_attempt_record "state=${st%%:*} evidence=$(team_pm_evidence "$st")"
  if team_pm_start; then
    team_pm_restart_record "state=${st%%:*} evidence=$(team_pm_evidence "$st")"
    team_state_set _watch last_sig "$sig"
    team_wlog "PM 未在运行（$st；证据：$(team_pm_evidence "$st")）→ 已拉起（待办：$text）"
    team_ok "pulse: 有待办（$text）但 PM 没在跑（$st）→ 已拉起"
    team_inbox_append pm pulse "PM 会话曾停止（状态 $st），pulse 因有待办（$text）而用 $(team_pm_cli_name) 拉起它并注入开场提示词（state/pm-prompt.md）"
  else
    team_wlog "PM 拉起失败（$st；证据：$(team_pm_evidence "$st")；未计入配额；待办：$text）"
    team_warn "pulse: PM 拉起失败（$st；待办：$text）—— 未计入重启配额（只有真的重启才计数）"
  fi
  return 0
}

team_cmd_watch() {
  local once=0 interval="$TEAM_PULSE_INTERVAL" ui=0
  local argv=("$@") fp0=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --once) once=1; shift ;;
      --ui) ui=1; shift ;;
      --interval) interval="${2:?}"; shift 2 ;;
      -*) team_usage_die "watch: 未知参数 $1" ;;
      *) team_usage_die "watch: 多余参数 $1" ;;
    esac
  done
  team_require_docs

  if [ "$ui" = "1" ]; then team_cmd_monitor ${once:+--once}; return $?; fi

  if [ "$once" = "1" ]; then
    team_watch_once
    team_ok "watch --once 完成（日志：${TEAM_STATE_DIR#"$TEAM_MAIN_ROOT"/}/watchdog.log）"
    return 0
  fi

  team_require_cmd tmux "pulse 需要 tmux 来拉起 PM/agent"
  team_watch_lock || return 1
  local patrol_pid='' recovery_pid='' sleep_pid='' recovery_pending=0 recovery_seen=''
  team_watch_loop_alive() { # <pid>：kill -0 对等待 wait 的僵尸仍为真，不能拿它当“还在跑”
    local stat; stat="$(ps -o stat= -p "$1" 2>/dev/null | tr -d '[:space:]')"
    [ -n "$stat" ] && [[ "$stat" != Z* ]]
  }
  team_watch_loop_cleanup() {
    local pid child
    for pid in "$patrol_pid" "$recovery_pid" "$sleep_pid"; do
      [ -n "$pid" ] || continue
      # The patrol/recovery is a shell child; stop its current external command too (for example a
      # patrol sleep), then wait for the direct child. A process that already exited is expected here.
      for child in $(ps -o pid= --ppid "$pid" 2>/dev/null); do
        kill "$child" 2>/dev/null || true  # 留：外部命令可能已先退出；仍须继续回收其余子进程
      done
      kill "$pid" 2>/dev/null || true  # 留：登记的子进程可能已先退出；继续解锁
      wait "$pid" 2>/dev/null || true  # 留：被 TERM 的子进程 wait 返回 143（或已被回收），这不是清理失败
    done
    team_watch_unlock
  }
  trap 'team_watch_loop_cleanup' EXIT
  # INT/TERM 必须立刻生效：sleep 放后台 + wait（被捕获的信号会立刻打断 wait），handler 里 exit 走 EXIT trap。
  trap 'exit 130' INT
  trap 'exit 143' TERM
  fp0="$(team_watch_code_fp)"
  team_hdr "teamsmith pulse · $TEAM_PROJECT（每 ${interval}s 一次；Ctrl-C 退出）"
  team_dim "  只做两件事：记录容量趋势 ｜ PM 没在跑就在它的窗口里把 $(team_pm_cli_name) 拉起来"
  team_dim "  不管 tmux 布局，不管 agent（agent 归 PM 管：team resume）"
  # agent-self-reminder 4.1：巡检节拍之外再加一个**轻量**的到期检查（默认 I10s）。它不是第二个后端、
  # 不重扫项目、不调用模型：remind-tick.mjs 读一份有界快照，只在真到点时拿一次权威锁。完整巡检的
  # 周期不变（下一个巡检点按 duration 从本次结束算，不会因为切片而变密）。
  local slice="${TEAM_REMIND_TICK_SECS:-10}" next_patrol=0 now pulse_started
  case "$slice" in ''|*[!0-9]*|0) slice=10 ;; esac
  pulse_started="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  while :; do
    # Reap first: a finished child must never look like an in-flight reason to skip the coalesced recheck.
    if [ -n "$patrol_pid" ] && ! team_watch_loop_alive "$patrol_pid"; then
      wait "$patrol_pid"; patrol_pid=''; next_patrol=$(( $(date +%s) + interval )); recovery_seen=''
    fi
    if [ -n "$recovery_pid" ] && ! team_watch_loop_alive "$recovery_pid"; then
      wait "$recovery_pid"; recovery_pid=''
    fi

    # The lightweight child is synchronous and independent of the long patrol below. Queueing can
    # therefore commit during that patrol; one bit coalesces every recovery need until it ends.
    team_remind_due_tick "$pulse_started"
    if [ "${TEAM_REMIND_RECOVERY_REQUIRED:-0}" = "1" ] && [ "${TEAM_REMIND_RECOVERY_SIGNATURE:-}" != "$recovery_seen" ]; then
      recovery_pending=1
    fi

    # A due ordinary patrol goes first; recovery runs in the gap after it. Without this priority a
    # permanently refused recovery would consume every free slot and starve the ordinary patrol.
    now="$(date +%s)"
    if [ "$now" -ge "$next_patrol" ] && [ -z "$patrol_pid" ] && [ -z "$recovery_pid" ]; then
      # M9.8：判定必须用磁盘上的代码（漂移就重启本进程）—— 否则唤醒理由可能比 digest 旧
      team_watch_reexec_if_stale "$fp0" watch ${argv[@]+"${argv[@]}"}
      team_watch_once & patrol_pid=$!
    fi
    if [ -z "$patrol_pid" ] && [ -z "$recovery_pid" ] && [ "$recovery_pending" = "1" ]; then
      recovery_pending=0; recovery_seen="${TEAM_REMIND_RECOVERY_SIGNATURE:-}"
      team_remind_recovery "$pulse_started" & recovery_pid=$!
    fi
    sleep "$slice" & sleep_pid=$!
    wait "$sleep_pid"; sleep_pid=''
  done
}


# ---------------------------------------------------------------- team monitor
# pulse 窗口里跑的就是它：面板是一个提交进仓库的 Ink bundle（scripts/panel/panel.js），
# 团队字段由 `team __panel-data`（bash 读者 + 队列目录，全程只读）给出，
# 活动流仍然来自数据层 monitor.mjs（--json 契约一字未动）。
#
# 四种输出模式（契约见 openspec 的 panel 能力）：
#   TUI（默认，TTY）    panel.js 自己持有刷新周期与 tick 循环：一个窗口、一个进程、一个巡检
#   --once              一帧（按同一套渲染器选择），到期就跑一次 tick —— 今天语义不变
#   --print             一帧纯文本：没有 ANSI、不 clear、不写 state、绝不 tick
#   --json              {"panel": {...}, "activity": [...]}：不写 state、绝不 tick
# 非 TTY（auto）走纯文本路径：管道里不再出现控制字节（管道里给 TUI 清屏=污染调用方的输出）。
# 没有 JS 运行时时**每一个模式**都响亮失败（一行说清修法）——空面板报成功是假绿。

# ---- 净化 + JSON：面板自己要读的字符串（分支名/任务 id/state 值/队列名）先过一遍净化。
#      数据层那条净化只覆盖数据层自己的输出；这里是第二条独立通道，也保证传输的 JSON 合法
#      （原始控制字节会让 JSON.parse 直接失败）。
team_panel_clean() { # <文本> → 去掉 C0 控制字节（\t 保留），保留可见文本
  # 注意：**不要**用 tr 删 0x80-0x9F —— 那会把 UTF-8 多字节字符的后续字节也删掉（中文直接变乱码）。
  # C1 控制符在 UTF-8 里是 0xC2 0x80-0x9F，交给 panel.js 的净化按字符处理。
  printf '%s' "${1:-}" | LC_ALL=C tr -d '\000-\010\013-\037\177'
}

team_panel_json_str() { # <文本> → JSON 字符串字面量（含引号）
  local v; v="$(team_panel_clean "${1:-}")"
  # JSON 字符串里不能有裸换行/制表符（面板的字段都是单行；这里把多行的折叠成空格）
  v="$(printf '%s' "$v" | tr '\n\t' '  ')"
  v="${v//\\/\\\\}"; v="${v//\"/\\\"}"
  printf '"%s"' "$v"
}

team_panel_num() { # <值> [默认] → 非负整数（面板字段只接受数字）
  local v="${1:-}"
  case "$v" in ''|*[!0-9]*) v="${2:-0}" ;; *) v=$((v)) ;; esac
  printf '%s' "$v"
}

# delivery-truth D2 · 阻碍（held 且原因 ∈ geometry-untrusted / queue-stalled）的**只读**呈现。
# 扫描/判定只有一份实现（`_team_outbox_impediment_scan`，outbox.sh）；这里只把它渲染成面板 JSON。
# 计数以 HOLDING.log 的 hold 原因为准（sidecar 缺失/读不出 → diagnostic=unavailable，绝不静默当零）；
# 绝不建目录、绝不读 pane、绝不排水。
team_panel_impediments_json() {
  local e t r lo dp dg n=0 out="" first=1
  while IFS=$'\t' read -r e t r lo dp dg; do
    [ -n "$e" ] || continue
    n=$((n + 1))
    [ "$first" = "1" ] || out="$out, "
    first=0
    out="$out{\"entry\": $(team_panel_json_str "$(basename "$e")"), \"target\": $(team_panel_json_str "$t"), \
\"reason\": $(team_panel_json_str "$r"), \"last_observed\": $(team_panel_json_str "${lo:--}"), \
\"durable_text_path\": $(team_panel_json_str "${dp:--}"), \"diagnostic\": $(team_panel_json_str "$dg")}"
  done < <(_team_outbox_impediment_scan)
  printf '{"impeded": %s, "impediments": [%s]}' "$(team_panel_num "$n")" "$out"
}

# 延后投递：只读计数，**绝不创建目录、绝不排水**（排水属于 sender / tick / outbox flush）。
# 目录不存在 = 0（P5 未 apply 的项目就是这个形状，不是错误）。
team_panel_outbox_json() {
  local dir="$TEAM_STATE_DIR/outbox" queued=0 held=0 forced=0 oldest="" age="null" imp _p1 _p2
  imp="$(team_panel_impediments_json)"
  _p1="$(printf '%s' "$imp" | sed -n 's/.*"impeded": \([0-9][0-9]*\).*/\1/p')"
  _p2="$(printf '%s' "$imp" | sed -n 's/^{"impeded": [0-9][0-9]*, "impediments": \(.*\)}$/\1/p')"
  case "${_p1:-}" in ''|*[!0-9]*) _p1=0 ;; esac
  case "${_p2:-}" in '') _p2='[]' ;; esac
  if [ -d "$dir" ]; then
    queued="$(find "$dir" -maxdepth 1 -name '*.msg' -type f 2>/dev/null | grep -c . || true)"
    held="$(find "$dir/held" -maxdepth 1 -name '*.msg' -type f 2>/dev/null | grep -c . || true)"
    oldest="$(find "$dir" -maxdepth 1 -name '*.msg' -type f 2>/dev/null | LC_ALL=C sort | head -1)"
    if [ -f "$dir/forced.log" ]; then forced="$(grep -c . "$dir/forced.log" 2>/dev/null || true)"; fi
  fi
  if [ -n "$oldest" ]; then
    local base ms now_ms
    base="$(basename "$oldest")"; ms="${base%%-*}"
    case "$ms" in
      ''|*[!0-9]*) ;;
      *) now_ms="$(date +%s%3N 2>/dev/null || printf '%s000' "$(date +%s)")"
         if [ "$now_ms" -gt "$ms" ]; then age=$(( (now_ms - ms) / 1000 )); else age=0; fi ;;
    esac
  fi
  printf '{"queued": %s, "held": %s, "oldest_age_s": %s, "forced": %s, "impeded": %s, "impediments": %s}' \
    "$(team_panel_num "$queued")" "$(team_panel_num "$held")" "$age" "$(team_panel_num "$forced")" \
    "$_p1" "$_p2"
}

# 容量：RAM/磁盘 swap/还能再加几个 + capacity.log 尾部的迷你图 + P144 的磁盘/inode 条目。
# zram 物理 MB **不进面板**（它留在 `team pulse status`）；所以这里自己算，不直接用 team_capacity_line 的整行。
# 磁盘条目与派单腿读**同一个** team_disk_stats（临时根 + 工作树根；同一个文件系统只出一条）：
# 读不到的 avail_mb/readable=false、不报 inode 表的 free_inodes=null —— 面板渲染 `—`，绝不编数字。
# 源不可用（没有可读、非空的 capacity.log）= 这个块降级：打印尽力而为的 JSON 并返回非 0，面板渲染 `—`。
team_panel_capacity_json() {
  local avail swapfree swaptotal diskfree disktotal zram_pct zram_phys
  read -r avail swapfree swaptotal <<< "$(team_mem_stats)"
  read -r diskfree disktotal zram_pct zram_phys <<< "$(team_swap_breakdown)"
  local f="$TEAM_STATE_DIR/capacity.log" spark="[]" ram="$avail" joined="" v degraded=1
  local -a vals=()
  if [ -r "$f" ]; then
    while IFS= read -r v; do
      [ -n "$v" ] && vals+=("$v")
    done < <(sed -n 's/.*RAM 可用 \([0-9][0-9]*\)MB.*/\1/p' "$f" | tail -40)
  fi
  if [ "${#vals[@]}" -gt 0 ]; then
    ram="${vals[${#vals[@]}-1]}"
    for v in "${vals[@]}"; do joined="${joined:+$joined, }$v"; done
    spark="[$joined]"
    degraded=0
  fi
  [ -n "${ram:-}" ] || ram=0
  local p t a it iff id seen=" " entries="" avail_json ino_json readable
  local temp_root; temp_root="$(team_tmp_root 2>/dev/null || true)"
  for p in "$temp_root" "${TEAM_MAIN_ROOT:-$PWD}/${TEAM_WORKTREES_DIR:-.worktrees}"; do
    [ -n "$p" ] || continue
    team__disk_stats "$p"; t="$_D_T"; a="$_D_A"; it="$_D_IT"; iff="$_D_IFF"; id="$_D_ID"
    if [ -n "$id" ]; then
      case "$seen" in *" $id "*) continue ;; esac
      seen="$seen$id "
    fi
    avail_json="null"; ino_json="null"; readable="false"
    if [ -n "$a" ]; then
      avail_json="$(team_panel_num "$((a / 1024))")"; readable="true"
      [ -n "$iff" ] && ino_json="$(team_panel_num "$iff")"
    fi
    entries="$entries${entries:+, }{\"path\": $(team_panel_json_str "$p"), \"avail_mb\": $avail_json, \"free_inodes\": $ino_json, \"readable\": $readable}"
  done
  printf '{"ram_avail_mb": %s, "swap_free_mb": %s, "agents": %s, "temp_root": %s, "temp_root_source": %s, "disk": [%s], "spark": %s}\n' \
    "$(team_panel_num "$ram")" "$(team_panel_num "$diskfree")" \
    "$(team_panel_num "$(team_agent_capacity)")" \
    "$(team_panel_json_str "${temp_root:-}")" "$(team_panel_json_str "$(team_tmp_root_source 2>/dev/null || printf 'default')")" \
    "$entries" "$spark"
  [ "$degraded" = "0" ]
}

# Work evidence is shared by the publisher binding and the agents reader. The
# process and tmux coordinates come from the same live-pane observation.
team_panel_work_owner() { # <seat> <physical worktree> <live proof>
  local seat="$1" wt="$2" pid pane session server socket boot start
  IFS=$'\t' read -r pid pane session server socket <<< "$3"
  [[ "$pid" =~ ^[1-9][0-9]*$ && "$pane" =~ ^%[0-9]+$ && "$session" =~ ^\$[0-9]+$ && "$server" =~ ^[1-9][0-9]*$ && "$socket" = /* ]] || return 1
  start="$(team_bg_start_of "$pid")" || return 1
  [[ "$start" =~ ^[0-9]+$ ]] || return 1
  # Missing boot identity (e.g. on a host without Linux /proc) cannot prove work.
  IFS= read -r boot 2>/dev/null < /proc/sys/kernel/random/boot_id || return 1
  printf 'project=%s\nworktree=%s\nseat=%s\npid=%s\npane=%s\nsession=%s\nserver=%s\nsocket=%s\nboot=%s\nstart=%s\n' \
    "$(team_identity_norm_dir "$TEAM_MAIN_ROOT")" "$wt" "$seat" "$pid" "$pane" "$session" "$server" "$socket" "$boot" "$start"
}

team_panel_work_binding() { # invoked from the worker's own checkout, including before commit
  local seat wt w proof
  wt="$(team_identity_norm_dir "$TEAM_ROOT")"
  seat="$(team_sender_from_dir)"
  [ "$seat" != pm ] && team_agent_known "$seat" || return 1
  [ "$wt" = "$(team_identity_norm_dir "$(team_agent_worktree "$seat")")" ] || return 1
  _team_wt_cache_load
  [ "${_TEAM_WT_SEEN[$wt]:-}" = 1 ] || return 1
  w="$(team_state_get "$seat" window "$seat")"
  proof="$(team_agent_alive_in_pane "$TEAM_SESSION:$w" --identity)" || return 1
  team_panel_work_owner "$seat" "$wt" "$proof"
}

team_panel_work_status() { # <seat> <physical worktree> <live proof>
  local seat="$1" wt="$2" owner file body
  file="$wt/.pi/team/state/panel-work"
  [ -n "$wt" ] && [ -f "$file" ] && [ -O "$file" ] || return 1
  # Read one replaceable snapshot. Missing, corrupt or undelivered evidence is open-only.
  # A new owner may revoke the snapshot between the file check and this open.
  body="$(cat -- "$file" 2>/dev/null)" || return 1
  team_assignment_load "$seat" || return 1
  if [ -n "${TEAM_AGENT_CMD:-}" ]; then
    [[ $'\n'"$TEAM_IDENTITY_DATA" == *$'\nidentity_via='* ]] || return 1
  fi
  team_identity_delivered session_id || return 1
  [ "$(team_identity_norm_dir "${TEAM_ASSIGN[worktree]}")" = "$wt" ] || return 1
  owner="$(team_panel_work_owner "$seat" "$wt" "$3")" || return 1
  owner+=$'\n'"sid=${TEAM_ASSIGN[sid]}"$'\ninstance='
  [[ "$body" == "$owner"* ]] || return 1
  body="${body#"$owner"}"
  [[ "${body%%$'\n'*}" =~ ^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$ && "$body" == *$'\n'* ]] || return 1
  case "${body#*$'\n'}" in value=busy) printf busy ;; value=idle) printf idle ;; *) return 1 ;; esac
}

team_panel_job_counts() { # populate job_counts for the caller's registered worktree map
  local wt root dir dir_fd f id origin identity seat
  local -A seen=() owners=()
  local -a roots=("$TEAM_STATE_DIR")
  for wt in "${!origins[@]}"; do roots+=("$wt/.pi/team/state"); done
  for root in "${roots[@]}"; do
    # Missing/invalid roots contain no observable job. Hold the directory open
    # while scanning so an alias changing later cannot redirect the reads.
    [ -d "$root/bg" ] || continue
    { exec {dir_fd}<"$root/bg"; } 2>/dev/null || continue
    if ! dir="$(team_bg_dir_resolve "/proc/self/fd/$dir_fd" "$root")" || [ -n "${seen[$dir]:-}" ]; then
      exec {dir_fd}<&-
      continue
    fi
    seen[$dir]=1
    for f in /proc/self/fd/"$dir_fd"/*.job; do
      id="${f##*/}"
      team_bg_check_record "${id%.job}" "$dir" "$root" "$dir_fd" || continue
      [ "$TEAM_BG_VERDICT" = holds ] || continue
      case "$TEAM_BG_PROC_STATE" in ''|Z|X|x) continue ;; esac
      [[ "$TEAM_BG_SESSION_CWD" = /* ]] && [ -d "$TEAM_BG_SESSION_CWD" ] || continue
      origin="$(team_identity_norm_dir "$TEAM_BG_SESSION_CWD")"
      [ -n "$origin" ] && [ -n "${origins[$origin]+x}" ] || continue
      identity="$((10#$TEAM_BG_PID)):$TEAM_BG_START"
      if [ -z "${owners[$identity]+x}" ]; then
        owners[$identity]="$origin"
      elif [ "${owners[$identity]}" != "$origin" ]; then
        owners[$identity]='' # Once conflicting, no later copy restores the count.
      fi
    done
    exec {dir_fd}<&-
  done
  for origin in "${owners[@]}"; do
    [ -n "$origin" ] || continue
    seat="${origins[$origin]}"
    [ -n "$seat" ] || continue
    job_counts[$seat]="$(( ${job_counts[$seat]:-0} + 1 ))"
  done
}

# agent 表：状态/任务（state 文件）+ 分支/脏/领先（team_git_cols）+ 会话规模（team_session_*）。
# elapsed/idle/事件数来自数据层（panel.js 合并，JSON 里保留，表格不显示 uptime）。
team_panel_agents_json() {
  local out="[" first=1 a state task wt cols branch dirty ahead upahead
  local model mtok mwin mbytes mfile size dirty_json ahead_json known physical proof work_json value
  local -A origins=() job_counts=() registered=()
  _team_wt_cache_load
  for a in $(team_agents); do
    known="$(team_agent_worktree "$a")"
    [ -d "$known" ] || continue
    physical="$(team_identity_norm_dir "$known")"
    [ -n "$physical" ] && [ "${_TEAM_WT_SEEN[$physical]:-}" = 1 ] || continue
    if [ -n "${origins[$physical]+x}" ]; then origins[$physical]=''; else origins[$physical]="$a"; fi
    registered[$a]="$physical"
  done
  team_panel_job_counts
  for a in $(team_agents); do
    # M50：窗口存在性每个 agent 只问一次 tmux（原：live 一次 + window_exists 又一次，同一个 tmux 答案问两遍）
    # P55：座位状况统一走唯一读取器（team_seat_condition）。机器面 state 词表不变（三态）——
    # 死 pane 落在新增的 pane/pane_exit 键上；running 的证据规则不变（M6.5/M37），遗体绝不出现成 running。
    local cond_seat pane_json="" pane_exit="" cause_json="" c_fields c_cat c_src c_time c_raw
    cond_seat="$(team_seat_condition "$a" --identity)"
    proof="${cond_seat#*$'\n'}"
    cond_seat="${cond_seat%%$'\n'*}"
    case "$cond_seat" in
      running) state="running"; pane_json=", \"pane\": \"live\"" ;;
      dead*)   state="exited";  pane_json=", \"pane\": \"dead\""
               pane_exit="${cond_seat#dead}"; pane_exit="${pane_exit# }" ;;
      exited)  state="exited";  pane_json=", \"pane\": \"live\"" ;;
      *)       state="absent" ;;
    esac
    [ -n "$pane_exit" ] && pane_json="$pane_json, \"pane_exit\": $(team_panel_json_str "$pane_exit")"
    work_json=""
    if [ "$state" = running ] && value="$(team_panel_work_status "$a" "${registered[$a]:-}" "$proof")"; then
      work_json=", \"work_status\": \"$value\""
    fi
    if [ -n "${job_counts[$a]:-}" ]; then work_json+=", \"background_jobs\": ${job_counts[$a]}"; fi
    # agent-death-reason：异常死亡的席位带 cause/cause_source/cause_line/cause_time；没有可读来源
    # 的 unknown 不带键（cause_source 的闭集是 pane|session|recorded，没有 "none"）。state/pane/pane_exit 不动。
    if [ "$state" != "running" ]; then
      c_fields="$(team_seat_death_fields "$a")"
      if [ -n "$c_fields" ]; then
        IFS=$'\t' read -r c_cat c_src c_time c_raw <<< "$c_fields"
        case "$c_src" in
          pane|session|recorded)
            cause_json=", \"cause\": $(team_panel_json_str "$c_cat"), \"cause_source\": $(team_panel_json_str "$c_src")"
            [ -n "$c_raw" ] && cause_json="$cause_json, \"cause_line\": $(team_panel_json_str "$c_raw")"
            if [ -n "$c_time" ] && [ "$c_time" != "-" ]; then
              cause_json="$cause_json, \"cause_time\": $(team_panel_json_str "$c_time")"
            fi ;;
        esac
      fi
    fi
    task="$(team_state_get "$a" task '')"
    wt="$(team_agent_worktree "$a")"
    cols="$(team_git_cols "$wt")"
    IFS=$'\t' read -r branch dirty ahead upahead <<< "$cols"
    IFS=$'\t' read -r model mtok mwin mbytes mfile <<< "$(team_agent_session_cols "$a")"
    size="$(team_session_size_text "$mtok" "$mwin")"
    dirty_json="false"
    [ "$(team_panel_num "$dirty")" -gt 0 ] && dirty_json="true"
    ahead_json="null"
    case "${ahead:-}" in ''|*[!0-9]*) ;; *) ahead_json="$ahead" ;; esac
    [ "$first" = "1" ] || out="$out, "
    first=0
    out="$out{\"name\": $(team_panel_json_str "$a"), \"state\": $(team_panel_json_str "$state"), \
\"task\": $(team_panel_json_str "$task"), \"branch\": $(team_panel_json_str "$branch"), \
\"dirty\": $dirty_json, \"ahead\": $ahead_json, \"upstream_ahead\": $(team_panel_json_str "$upahead"), \
\"model\": $(team_panel_json_str "$model"), \"session_tokens\": $(team_panel_num "$mtok"), \
\"session_window\": $(team_panel_num "$mwin"), \"session_text\": $(team_panel_json_str "$size")$pane_json$cause_json$work_json}"
  done
  printf '%s]' "$out"
}

team_panel_recent_json() { # watchdog.log 的最后 6 行（面板右栏的审计尾巴）
  local f="$TEAM_STATE_DIR/watchdog.log" out="[" first=1 line
  if [ -f "$f" ]; then
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      [ "$first" = "1" ] || out="$out, "
      first=0
      out="$out$(team_panel_json_str "$line")"
    done < <(tail -6 "$f")
  fi
  printf '%s]' "$out"
}

team_panel_pm_json() { # PM 状态用**闭集**词表：running|starting|absent|foreign|unknown
  local st state detail watch
  st="$(team_pm_state)"
  case "$st" in
    running:*)  state="running"; detail="${st#running:}" ;;
    starting:*) state="starting"; detail="${st#starting:}" ;;
    idle:*)     state="absent";  detail="${st#idle:}" ;;
    unknown:*)  state="unknown"; detail="${st#unknown:}" ;;
    foreign:*)  state="foreign"; detail="${st#foreign:}" ;;
    *)          state="absent";  detail="" ;;
  esac
  # M46/M53：投递通道降级（没有 inbox-watch 注册，或注册在、watcher 失败）。
  # 面板模板只加固定前缀「投递降级：」，所以**这一类降级的后果**在这里拼进字段：没有注册 → 退回输入框
  # 粘贴慢路径；watcher 失败 → 只是唤醒退化为轮询、投递不中断（绝不把后者说成退回粘贴路径）。
  local watch
  watch="$(team_inbox_watch_degraded_text "$(team_pm_target)" "$st" 2>/dev/null || true)"
  if [ -n "$watch" ] && ! team_inbox_watch_watcher_degraded_text "$(team_pm_target)" >/dev/null 2>&1; then
    watch="$watch → 通知退回输入框粘贴慢路径（重启进程才加载扩展）"
  fi
  printf '{"state": %s, "detail": %s, "evidence": %s, "delivery_warning": %s}' \
    "$(team_panel_json_str "$state")" "$(team_panel_json_str "$detail")" \
    "$(team_panel_json_str "$(team_pm_evidence "$st")")" "$(team_panel_json_str "$watch")"
}

team_panel_standby_json() {
  # 全屏面板吞不下诊断（stderr 会弄花整帧）：读不到权威时按 off 显示，诊断留给 `team standby status`。
  if team_in_standby 2>/dev/null; then
    printf '{"on": true, "reason": %s}' "$(team_panel_json_str "$(team_standby_reason 2>/dev/null || echo '-')")"
  else
    printf '{"on": false, "reason": ""}'
  fi
}

# 面板专用的快速候选枚举：与 cmd-status.sh 的 team_report_candidates +
# team_report_primary_candidates + team_report_copy_rank 同序同集，但每个报告文件的
# basename/id/首行/看板/任务书检查全部走 bash 内建（旧路径 177 个文件 × sed|grep|awk|basename
# ≈ 4300 次进程调用，光枚举就 9s；这里是 1 次 awk + 每个工作树 1 次 git）。
# **过滤一行都不复制**：看板 done/closed、草稿、复验记录仍然交给 cmd-status.sh 的
# team_reports_pending_list --actionable。等价性由 smoke 的同夹具逐行对照断言钉住。
# 面板专用的候选枚举：M50 起直接委托 cmd-status.sh 的 team_report_primary_candidates
# （纪元 memo 后的单进程扫描）。历史：这里曾是另一套手写并行实现（"fast"），名义上「同序同集」；
# M50 在真实语料上实测两者逐字节一致（100/100 行），两套逻辑没有并存必要——
# 27-c 的同夹具逐行对照断言仍在，委托后它继续绿。
team_panel_report_primary_candidates_fast() { # → 每行 "<id>\t<路径>"（同序同集）
  team_report_primary_candidates
}

# 待复验计数（面板口径）：快速枚举 + cmd-status.sh 的同一套过滤（--actionable）。
team_panel_reports_pending_fast() { # → 与 team_reports_pending 相同的数
  local cands
  cands="$(team_panel_report_primary_candidates_fast)"
  [ -n "$cands" ] || { printf '0\n'; return 0; }
  team_reports_pending_list --actionable "$cands" | wc -l | tr -d ' '
}

# 待办计数（面板与巡检共用）：与 team_pending_counts 同值，只把待复验换成快速枚举。
# 看板读取失败时返回非 0；只给巡检保留原有的部分计数，面板不把它当成真实待办数。
team_panel_pending_counts_fast() { # → "inbox reports todo wip review blocked stopped meetings"
  local a n inbox=0 stopped=0 task board_ok=1
  for a in $(team_inbox_recipients); do
    n="$(team_inbox_new "$a")"; inbox=$((inbox + n))
  done
  for a in $(team_agents); do
    task="$(team_state_get "$a" task '')"
    if [ -n "$task" ] && ! team_agent_live "$a"; then stopped=$((stopped + 1)); fi
  done
  local todo=0 wip=0 review=0 blocked=0 bc
  if bc="$(team_board_counts)"; then
    read -r todo wip review blocked <<< "$bc"
  else
    board_ok=0
  fi
  if [ "$TEAM_PULSE_PENDING_BOARD" != "1" ]; then
    # 只保留“现在就等 PM 处理”的信号：todo/wip/review 列仍会在面板与 digest 里显示
    todo=0; wip=0; review=0
  fi
  # 未读会议轮次：与 team_pending_counts **同一份**读数（D2：单一实现，两个读者不各自扫）
  local meetings=0
  if command -v team_meetings_unread_count >/dev/null 2>&1; then
    meetings="$(team_meetings_unread_count 2>/dev/null || true)"
    case "$meetings" in ''|*[!0-9]*) meetings=0 ;; esac
  fi
  printf '%s %s %s %s %s %s %s %s\n' "$inbox" "$(team_panel_reports_pending_fast)" \
    "$todo" "$wip" "$review" "$blocked" "$stopped" "$meetings"
  [ "$board_ok" = "1" ]
}

team_panel_pending_json() {
  local counts
  counts="$(team_panel_pending_counts_fast)" || return
  local inbox reports todo wip review blocked stopped meetings
  read -r inbox reports todo wip review blocked stopped meetings <<< "$counts"
  local total=$(( $(team_panel_num "$inbox") + $(team_panel_num "$reports") + $(team_panel_num "$todo") \
                  + $(team_panel_num "$wip") + $(team_panel_num "$review") + $(team_panel_num "$blocked") \
                  + $(team_panel_num "$stopped") + $(team_panel_num "${meetings:-0}") ))
  printf '{"inbox": %s, "reports": %s, "todo": %s, "wip": %s, "review": %s, "blocked": %s, "stopped": %s, "meetings": %s, "total": %s, "text": %s}\n' \
    "$(team_panel_num "$inbox")" "$(team_panel_num "$reports")" "$(team_panel_num "$todo")" \
    "$(team_panel_num "$wip")" "$(team_panel_num "$review")" "$(team_panel_num "$blocked")" \
    "$(team_panel_num "$stopped")" "$(team_panel_num "${meetings:-0}")" "$total" \
    "$(team_panel_json_str "$(team_pending_text "$counts")")"
}

# frame 块：项目/时刻/巡检周期/待命/活动源（极便宜，跟每个 tick 重建）。
team_panel_frame_json() {
  printf '{"project": %s, "timestamp": %s, "interval": %s, "standby": %s, "activity_source": %s}\n' \
    "$(team_panel_json_str "$TEAM_PROJECT")" "$(team_panel_json_str "$(team_timestamp)")" \
    "$(team_panel_num "$TEAM_PULSE_INTERVAL")" "$(team_panel_standby_json)" \
    "$(team_panel_json_str "${TEAM_AGENT_LOG_GLOB:-}")"
}

team_panel_json() { # → panel 对象（严格只读：不 mkdir、不 tick、不改任何文件）
  # 兼容路径（旧 bundle / 人工调用）：与块模式同一批读者，键与顺序与 P10 的契约一致。
  printf '{ "project": %s, "timestamp": %s, "interval": %s, "standby": %s, "pm": %s, "pending": %s, "outbox": %s, "capacity": %s, "agents": %s, "recent": %s, "activity_source": %s }' \
    "$(team_panel_json_str "$TEAM_PROJECT")" "$(team_panel_json_str "$(team_timestamp)")" \
    "$(team_panel_num "$TEAM_PULSE_INTERVAL")" "$(team_panel_standby_json)" "$(team_panel_pm_json)" \
    "$(team_panel_pending_json || printf 'null')" "$(team_panel_outbox_json)" \
    "$(team_panel_capacity_json || true)" "$(team_panel_agents_json)" \
    "$(team_panel_recent_json)" "$(team_panel_json_str "${TEAM_AGENT_LOG_GLOB:-}")"
}

# 活动流：数据层的 --json 原样透传（只在本 session 有窗口时读；关闭时一个文件都不碰）。
team_panel_activity_json() { # <1|0> <events>
  local on="${1:-1}" events="${2:-4}"
  [ "$on" = "1" ] || { printf '[]'; return 0; }
  local runner js out only="" a w g=()
  runner="$(team_js_runner)"
  js="$TEAM_SKILL_DIR/scripts/monitor.mjs"
  [ -n "$runner" ] && [ -f "$js" ] || { printf '[]'; return 0; }
  for a in $(team_agents); do
    w="$(team_state_get "$a" window "$a")"
    team_tmux_has_window "$TEAM_SESSION" "$w" && only="${only:+$only,}$a"
  done
  team_pm_window_exists && only="${only:+$only,}pm"
  # 本 session 里没有任何窗口 → 不翻别人的会话（也不给 monitor.mjs 传空 --only，那等于「全都要」）
  [ -n "$only" ] || { printf '[]'; return 0; }
  [ -n "${TEAM_AGENT_LOG_GLOB:-}" ] && g=(--log-glob "$TEAM_AGENT_LOG_GLOB")
  out="$("$runner" "$js" --root "$TEAM_MAIN_ROOT" --state-dir "$TEAM_STATE_DIR" --only "$only" --events "$events" \
        ${g[@]+"${g[@]}"} --json 2>/dev/null || true)"
  case "${out:-}" in
    \[*) printf '%s' "$out" ;;
    *)   printf '[]' ;;
  esac
}

# ---------------------------------------------------------------- B3 只读读者（控制台页面）
# 三页控制台要的块：BOARD 行、活动变更+阶段、规格计数、最近决策、延后队列逐条、收件箱/缐道、
# 巡检日志尾、健康（技能版本 + doctor；上次门禁 v1 恒为 —）。全部只读：不 mkdir、不排水、不改文件；
# 源坏就非 0（渲染层画 `—`），其余块照常。机读出口 --print/--json 不渲染这些块。

# 多行 JSON 字符串：team_panel_json_str 把换行折成空格（表格字段要单行），队列全文要保留换行。
team_panel_json_str_ml() { # <文本> → JSON 字符串字面量（换行转义为 \n）
  local v; v="$(team_panel_clean "${1:-}")"
  v="${v//\\/\\\\}"; v="${v//\"/\\\"}"; v="${v//$'\r'/}"; v="${v//$'\n'/\\n}"; v="${v//$'\t'/\\t}"
  printf '"%s"' "$v"
}

team_panel_mtime_age() { # <文件> → 秒数（不可读/判不出时不打印）
  local f="$1" mt now
  [ -f "$f" ] || return 1
  mt="$(stat -c %Y "$f" 2>/dev/null || true)"
  case "$mt" in ''|*[!0-9]*) return 1 ;; esac
  now="$(date +%s)"
  [ "$now" -gt "$mt" ] && printf '%s' "$((now - mt))" || printf '0'
}

team_panel_tail_line() { # <文件> → 最后一条非空行（净化后，截 120 列内）
  local f="$1" line
  [ -f "$f" ] || return 0
  line="$(grep -v '^[[:space:]]*$' "$f" 2>/dev/null | tail -1 || true)"
  printf '%s' "$(team_panel_clean "$line" | head -c 480 | iconv -c -f UTF-8 -t UTF-8 2>/dev/null || true)"
}

# BOARD.md 行与计数：**一次 awk 出一整段 JSON**。此前是「每行 6 次 $(team_panel_json_str)」——
# 73 行的看板要起 400+ 个子 shell（实测 1.5s CPU/次），控制台的 <1% 红线就是这么被吃掉的。
# 过滤规则不变（列号跟头部走；表头/占位/空行跳过），转义在 awk 里做。
team_panel_board_awk() { # 内部：把列号拼成 awk 参数
  printf '%s\n%s\n%s\n%s\n%s\n%s\n' \
    "$(team_board_col id)" "$(team_board_col task)" "$(team_board_col agent)" \
    "$(team_board_col branch)" "$(team_board_col deps)" "$(team_board_col status)"
}

# 最近交付：reports/ 里最新的三个报告文件（身份从文件名拆：<id>-<agent>.md）。
team_panel_deliveries_json() { # → JSON 数组
  local dir="$TEAM_DOCS_ABS/reports" out="[" first=1 line mt f base id agent at
  [ -d "$dir" ] || { printf '[]'; return 0; }
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    mt="${line%% *}"; f="${line#* }"
    base="${f##*/}"; base="${base%.md}"
    case "$base" in *-*) id="${base%-*}"; agent="${base##*-}" ;; *) id="$base"; agent="-" ;; esac
    # The *mtime clock*, not an age: an age makes two identical runs seconds apart render different
    # frames (26-c's byte-stability), while the clock only changes when a delivery really lands.
    at="$(date -u -d "@${mt%.*}" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || true)"
    [ "$first" = "1" ] || out="$out, "
    first=0
    out="$out{\"id\": $(team_panel_json_str "$id"), \"agent\": $(team_panel_json_str "$agent"), \"at\": $(team_panel_json_str "$at")}"
  done < <(find "$dir" -maxdepth 1 -name '*.md' -printf '%T@ %p\n' 2>/dev/null | sort -rn | head -3)
  printf '%s]' "$out"
}

team_panel_board_json() { # 看板行 + 四态计数（含 done/dropped）+ 最近交付；BOARD 在但读不了 = 非 0
  local f="$TEAM_DOCS_ABS/BOARD.md"
  [ -e "$f" ] || return 0
  [ -r "$f" ] || return 1
  local with_labels="${1:-0}" label_entry
  local cols ic tc ac bc dc sc rows counts todo wip review blocked done dropped total
  cols="$(team_panel_board_awk)"
  { read -r ic; read -r tc; read -r ac; read -r bc; read -r dc; read -r sc; } <<< "$cols"
  # M29/P18：每行带上任务书的 `phase:`（看板页的卡片要它）。一次 awk 里先扫任务书建表、再扫 BOARD.md 出行
  # ——不是每行 fork 一个进程（参考板 73 行）；没有任务书/没有该头 → `-`。
  local tfiles=() tf
  for tf in "$TEAM_DOCS_ABS/tasks"/*.md; do [ -f "$tf" ] && tfiles+=("$tf"); done
  rows="$(awk -F'|' -v ic="$ic" -v tc="$tc" -v ac="$ac" -v bc="$bc" -v dc="$dc" -v sc="$sc" -v bf="$f" -v labels="$with_labels" "$_TEAM_BOARD_TIME_AWK$_team_board_label_awk"'
    function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    function esc(s) { if (labels) return label_json(s); gsub(/\\/, "\\\\", s); gsub(/"/, "\\\"", s); gsub(/\t/, " ", s); gsub(/\r/, "", s); return s }
    function keep(id, st) {
      if (id == "" || st == "") return 0
      if (st == "state" || st == "状态" || st == "status") return 0
      if (id ~ /^[-–—]+$/ || id == "ID") return 0
      return 1
    }
    FILENAME != bf {
      if ($0 ~ /^task:/) { tid = trim(substr($0, 6)); want = 1 }
      else if (want && $0 ~ /^phase:/) { ph[tid] = trim(substr($0, 7)); want = 0 }
      next
    }
    { bt_scan(); eligible = labels && label_task(ic,tc,sc) }
    /^\|/ {
      id = trim($(ic)); st = trim($(sc))
      if (!keep(id, st)) next
      phase = (id in ph && ph[id] != "") ? ph[id] : "-"
      row[++n] = sprintf("{\"id\": \"%s\", \"title\": \"%s\", \"agent\": \"%s\", \"branch\": \"%s\", \"deps\": \"%s\", \"state\": \"%s\", \"phase\": \"%s\"", esc(id), esc(trim($(tc))), esc(trim($(ac))), esc(trim($(bc))), esc(trim($(dc))), esc(st), esc(phase))
      if (labels) row[n] = row[n] ", \"taskTable\": " (eligible ? "true" : "false")
      if (bt_row(id) && NF==bt_width && bt_last_cell() && ic==bt_col["id"] && tc==bt_col["task"] && sc==bt_col["status"]) {
        stamp = bt_trim($(bt_col["time"]))
        if (stamp ~ /^[0-9TZ:-]+$/) time[n] = stamp
      }
    }
    END {
      for (i=1; i<=n; i++) {
        printf "%s%s", (i>1 ? ", " : ""), row[i]
        if (bt_tables==1 && i in time) printf ", \"updated_at\": \"%s\"", time[i]
        printf "}"
      }
    }' "${tfiles[@]}" "$f")" || return 1
  counts="$(awk -F'|' -v ic="$ic" -v sc="$sc" '
    function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    function keep(id, st) {
      if (id == "" || st == "") return 0
      if (st == "state" || st == "状态" || st == "status") return 0
      if (id ~ /^[-–—]+$/ || id == "ID") return 0
      return 1
    }
    /^\|/ {
      id = trim($(ic)); st = trim($(sc))
      if (!keep(id, st)) next
      total++
      if (st == "todo") todo++
      else if (st == "wip") wip++
      else if (st == "review") review++
      else if (st == "blocked") blocked++
      else if (st == "done") done++
      else if (st == "dropped") dropped++
    }
    END { printf "%d %d %d %d %d %d %d", todo+0, wip+0, review+0, blocked+0, done+0, dropped+0, total+0 }' "$f")" || return 1
  read -r todo wip review blocked done dropped total <<< "$counts"
  local board enriched catalog="$TEAM_DOCS_ABS/task-labels.tsv"
  printf -v board '{"rows": [%s], "counts": {"todo": %s, "wip": %s, "review": %s, "blocked": %s, "done": %s, "dropped": %s}, "total": %s, "deliveries": %s}' \
    "$rows" "$todo" "$wip" "$review" "$blocked" "$done" "$dropped" "$total" "$(team_panel_deliveries_json)"
  if [ "$with_labels" = 0 ]; then printf '%s' "$board"; return 0; fi
  # Confirm absence by directory entry, not a failed target stat (a broken link is present).
  if [ ! -e "$catalog" ] && [ ! -L "$catalog" ] &&
     label_entry="$(find -H "$TEAM_DOCS_ABS" -maxdepth 1 -name task-labels.tsv -printf 1 -quit)" && [ -z "$label_entry" ]; then
    printf '%s' "$board"
  elif enriched="$(team_board_labels_run panel <<< "$board")" && [ -n "$enriched" ]; then
    printf '%s' "$enriched"
  else
    printf '%s, "labels": {"unavailable": true}}' "${board%\}}"
  fi
}

team_panel_change_phase() { # <change 目录> → explore|propose|apply|verify
  local d="$1" total done
  if [ ! -f "$d/tasks.md" ]; then
    [ -f "$d/proposal.md" ] && printf 'propose' || printf 'explore'
    return 0
  fi
  total="$(grep -cE '^- \[[ xX]\]' "$d/tasks.md" 2>/dev/null || true)"
  done="$(grep -cE '^- \[[xX]\]' "$d/tasks.md" 2>/dev/null || true)"
  if [ "${total:-0}" -gt 0 ] && [ "${done:-0}" -ge "${total:-0}" ]; then printf 'verify'; else printf 'apply'; fi
}

team_panel_change_age() { # <change 目录> → 人类可读年龄（无 mtime 时 "-"）
  local age
  age="$(team_panel_mtime_age "$1/tasks.md" 2>/dev/null || true)"
  case "${age:-}" in
    ''|*[!0-9]*) printf -- '-' ;;
    *) if [ "$age" -lt 3600 ]; then printf '%sm' "$((age / 60))"; \
       elif [ "$age" -lt 86400 ]; then printf '%sh' "$((age / 3600))"; \
       else printf '%sd' "$((age / 86400))"; fi ;;
  esac
}

# P45/B2：一个 change 的任务 token（面板 changes 块用）——与 digest 的 [6] 段同源：
# team_change_tasks 是严格 change: 映射的唯一实现，board/verdict 直接读（不 spawn `team` 子进程）。
# 上限固定（TEAM_CHANGE_TASK_CAP，digest 段用同一默认值）：超出只留计数 tasks_more，
# 布局按它画 +N —— token 数组因此有界，一行不会随任务数无界增长。
team_panel_change_tasks_json() { # <change id> → "tasks": [...], "tasks_more": N（调用方补逗号）
  local id="$1" tid tphase _agent _brief board verdict cap="${TEAM_CHANGE_TASK_CAP:-8}"
  local out="[" first=1 n=0 more=0
  while IFS=$'\t' read -r tid tphase _agent _brief; do
    [ -n "$tid" ] || continue
    n=$((n + 1))
    if [ "$n" -gt "$cap" ]; then more=$((more + 1)); continue; fi
    board="$(team_board_status "$tid")"; [ -n "$board" ] || board="-"
    verdict="$(team_review_verdict "$tid")"
    [ "$first" = "1" ] || out="$out, "
    first=0
    out="$out{\"id\": $(team_panel_json_str "$tid"), \"phase\": $(team_panel_json_str "$tphase"), \"board\": $(team_panel_json_str "$board"), \"verdict\": $(team_panel_json_str "$verdict")}"
  done < <(team_change_tasks "$id")
  printf '"tasks": %s], "tasks_more": %s' "$out" "$more"
}

# 活动变更 + 阶段：优先 `openspec list`（约 1s，TTL 30s），CLI 不可用/失败 → 目录扫描。
team_panel_changes_json() {
  local spec_dir dir bin listed="" src="dir" out="[" first=1 id done total age phase n_changes=0
  spec_dir="$(team_spec_dir_abs)"; dir="$spec_dir/changes"
  # 软链按**落点**判（P424）：`openspec` 或 `openspec/changes` 整体搬到项目内别处照常列；
  # 落点在项目根外才一条都不列 —— 列表跟详情走同一条判据，不把根外条目画成可 enter 的行。
  if ! team_panel_detail_container_ok "$spec_dir" "$spec_dir" \
     || ! team_panel_detail_container_ok "$spec_dir" "$dir"; then
    printf '{"available": false, "source": "none", "changes": [], "count": 0}'; return 0
  fi
  if [ "${TEAM_SPEC_WORKFLOW:-openspec}" != brief ]; then
    bin="$(team_openspec_bin_path 2>/dev/null || true)"
    if [ -n "$bin" ] && command -v "$bin" >/dev/null 2>&1 && [ -d "$TEAM_MAIN_ROOT" ]; then
      listed="$(cd "$TEAM_MAIN_ROOT" && "$bin" list 2>/dev/null | sed -n 's/^[[:space:]]\{2,\}\([^[:space:]]*\)[[:space:]]\{1,\}\([0-9][0-9]*\)\/\([0-9][0-9]*\).*/\1\t\2\t\3/p' || true)"
      [ -n "$listed" ] && src="openspec"
    fi
  fi
  if [ -n "$listed" ]; then
    while IFS=$'\t' read -r id done total; do
      [ -n "$id" ] || continue
      n_changes=$((n_changes + 1))
      phase="$(team_panel_change_phase "$dir/$id")"; age="$(team_panel_change_age "$dir/$id")"
      [ "$first" = "1" ] || out="$out, "
      first=0
      out="$out{\"id\": $(team_panel_json_str "$id"), \"done\": $(team_panel_num "$done"), \"total\": $(team_panel_num "$total"), \"age\": $(team_panel_json_str "$age"), \"phase\": $(team_panel_json_str "$phase"), $(team_panel_change_tasks_json "$id")}"
    done <<< "$listed"
  else
    [ -d "$dir" ] || { printf '{"available": false, "source": "none", "changes": [], "count": 0}'; return 0; }
    local d
    for d in "$dir"/*/; do
      [ -d "$d" ] || continue
      id="${d%/}"; id="${id##*/}"
      [ "$id" = "archive" ] && continue
      n_changes=$((n_changes + 1))
      total="$(grep -cE '^- \[[ xX]\]' "$d/tasks.md" 2>/dev/null || true)"
      done="$(grep -cE '^- \[[xX]\]' "$d/tasks.md" 2>/dev/null || true)"
      phase="$(team_panel_change_phase "$d")"; age="$(team_panel_change_age "$d")"
      [ "$first" = "1" ] || out="$out, "
      first=0
      out="$out{\"id\": $(team_panel_json_str "$id"), \"done\": $(team_panel_num "$done"), \"total\": $(team_panel_num "$total"), \"age\": $(team_panel_json_str "$age"), \"phase\": $(team_panel_json_str "$phase"), $(team_panel_change_tasks_json "$id")}"
    done
  fi
  out="$out]"
  printf '{"available": true, "source": %s, "count": %s, "changes": %s}' \
    "$(team_panel_json_str "$src")" "$n_changes" "$out"
}

# 规格计数：`openspec list --specs`，失败 → specs/*/spec.md 的目录扫描 + Requirement 数。
team_panel_specs_json() {
  local spec_dir bin listed="" src="dir" out="[" first=1 name reqs count=0 total=0 line
  spec_dir="$(team_spec_dir_abs)"
  # 同 changes：软链按落点判，项目内照常列，根外一条都不列。
  if ! team_panel_detail_container_ok "$spec_dir" "$spec_dir" \
     || ! team_panel_detail_container_ok "$spec_dir" "$spec_dir/specs"; then
    printf '{"available": false, "count": 0, "requirements": 0, "specs": []}'; return 0
  fi
  if [ "${TEAM_SPEC_WORKFLOW:-openspec}" != brief ]; then
    bin="$(team_openspec_bin_path 2>/dev/null || true)"
    if [ -n "$bin" ] && command -v "$bin" >/dev/null 2>&1 && [ -d "$TEAM_MAIN_ROOT" ]; then
      listed="$(cd "$TEAM_MAIN_ROOT" && "$bin" list --specs 2>/dev/null | sed -n 's/^[[:space:]]\{2,\}\([^[:space:]]*\)[[:space:]]\{1,\}requirements[[:space:]]\{1,\}\([0-9][0-9]*\).*/\1\t\2/p' || true)"
      [ -n "$listed" ] && src="openspec"
    fi
  fi
  if [ -z "$listed" ]; then
    if [ -d "$spec_dir/specs" ]; then
      local f
      listed=""
      for f in "$spec_dir/specs"/*/spec.md; do
        [ -f "$f" ] || continue
        name="${f%/spec.md}"; name="${name##*/}"
        reqs="$(grep -cE '^### Requirement:' "$f" 2>/dev/null || true)"
        if [ -z "$listed" ]; then listed="$name"$'\t'"${reqs:-0}"; else listed="$listed"$'\n'"$name"$'\t'"${reqs:-0}"; fi
      done
    fi
  fi
  if [ -z "$listed" ]; then
    printf '{"available": false, "count": 0, "requirements": 0, "specs": []}'
    return 0
  fi
  while IFS=$'\t' read -r name reqs; do
    [ -n "$name" ] || continue
    count=$((count + 1)); total=$((total + $(team_panel_num "$reqs")))
    [ "$first" = "1" ] || out="$out, "
    first=0
    out="$out{\"name\": $(team_panel_json_str "$name"), \"requirements\": $(team_panel_num "$reqs")}"
  done <<< "$listed"
  out="$out]"
  printf '{"available": true, "count": %s, "requirements": %s, "specs": %s}' "$count" "$total" "$out"
}

team_panel_decisions_json() { # DECISIONS.md：标题数 + 最新三条（新→旧）
  local f="$TEAM_DOCS_ABS/DECISIONS.md" out="[" first=1 line count=0
  # 软链按落点判：账本搬到项目内别处（例如 `docs/team` 指到项目内另一棵树）照常列，
  # 落点在项目根外才不列（详情面会点名真实落点与项目根）。
  if ! team_panel_detail_container_ok "$TEAM_DOCS_ABS" "$TEAM_DOCS_ABS" \
     || ! team_panel_detail_container_ok "$TEAM_DOCS_ABS" "$f"; then
    printf '{"count": 0, "recent": []}'; return 0
  fi
  [ -f "$f" ] || { printf '{"count": 0, "recent": []}'; return 0; }
  count="$(grep -c '^## ' "$f" 2>/dev/null || true)"
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    [ "$first" = "1" ] || out="$out, "
    first=0
    out="$out$(team_panel_json_str "$line")"
  done < <(grep '^## ' "$f" 2>/dev/null | tail -3 | awk '{a[NR]=$0} END {for (i=NR; i>=1; i--) print a[i]}' | sed 's/^## //')
  printf '{"count": %s, "recent": %s}' "$(team_panel_num "$count")" "$out]"
}

# 延后队列逐条（只读）：queued + held，年龄、头部字段、净化后的全文（上限 4KiB/条）。
team_panel_outbox_list_json() {
  local dir="$TEAM_STATE_DIR/outbox" q=0 h=0 out="[" first=1 e state age_json age target kind from reason text
  [ -d "$dir" ] || { printf '{"entries": [], "queued": 0, "held": 0}'; return 0; }
  while IFS= read -r e; do
    [ -n "$e" ] || continue
    state="$(team_outbox_entry_state "$e")"
    [ "$state" = "held" ] && h=$((h + 1)) || q=$((q + 1))
    age="$(team_entry_age_sec "$e" 2>/dev/null || true)"
    age_json=null; case "${age:-}" in ''|*[!0-9]*) ;; *) age_json="$age" ;; esac
    target="$(team_outbox_header "$e" target)"
    kind="$(team_outbox_header "$e" kind)"
    from="$(team_outbox_header "$e" from)"
    reason="-"; [ "$state" = "held" ] && reason="$(team_outbox_hold_reason "$e" 2>/dev/null || true)"
    text="$(team_outbox_payload "$e" 2>/dev/null | head -c 4096 | iconv -c -f UTF-8 -t UTF-8 2>/dev/null || true)"
    [ "$first" = "1" ] || out="$out, "
    first=0
    out="$out{\"name\": $(team_panel_json_str "$(basename "$e")"), \"state\": $(team_panel_json_str "$state"), \
\"age_s\": $age_json, \"target\": $(team_panel_json_str "$target"), \"kind\": $(team_panel_json_str "$kind"), \
\"from\": $(team_panel_json_str "$from"), \"reason\": $(team_panel_json_str "${reason:--}"), \"text\": $(team_panel_json_str_ml "$text")}"
  done < <(team_outbox_entries)
  printf '{"entries": %s], "queued": %s, "held": %s}' "$out" "$q" "$h"
}

# 收件箱与缐道：每个收件人一行（行数/未读/年龄/尾行）——只读，不 ack。
team_panel_inbox_json() {
  local out="[" first=1 a f tf new lines thread_lines age thread_age tail ttail
  for a in $(team_inbox_recipients); do
    [ -n "$a" ] || continue
    f="$TEAM_DOCS_ABS/inbox/$a.md"; tf="$TEAM_DOCS_ABS/threads/$a.md"
    new="$(team_inbox_new "$a" 2>/dev/null || echo 0)"
    lines=0; [ -f "$f" ] && lines="$(grep -c . "$f" 2>/dev/null || true)"
    thread_lines=0; [ -f "$tf" ] && thread_lines="$(grep -c . "$tf" 2>/dev/null || true)"
    age="$(team_panel_mtime_age "$f" 2>/dev/null || true)"; [ -n "$age" ] || age=null
    thread_age="$(team_panel_mtime_age "$tf" 2>/dev/null || true)"; [ -n "$thread_age" ] || thread_age=null
    tail="$(team_panel_tail_line "$f")"; ttail="$(team_panel_tail_line "$tf")"
    [ "$first" = "1" ] || out="$out, "
    first=0
    out="$out{\"agent\": $(team_panel_json_str "$a"), \"inbox_new\": $(team_panel_num "$new"), \"inbox_lines\": $(team_panel_num "$lines"), \
\"inbox_age_s\": $age, \"inbox_tail\": $(team_panel_json_str "$tail"), \"thread_lines\": $(team_panel_num "$thread_lines"), \
\"thread_age_s\": $thread_age, \"thread_tail\": $(team_panel_json_str "$ttail")}"
  done
  printf '{"agents": %s]}' "$out"
}

team_panel_patrol_json() { # 巡检日志尾（watchdog.log，最多 12 行）
  local f="$TEAM_STATE_DIR/watchdog.log" out="[" first=1 line count=0
  [ -f "$f" ] || { printf '{"lines": [], "count": 0}'; return 0; }
  count="$(grep -c . "$f" 2>/dev/null || true)"
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    [ "$first" = "1" ] || out="$out, "
    first=0
    out="$out$(team_panel_json_str "$line")"
  done < <(tail -12 "$f")
  printf '{"lines": %s], "count": %s}' "$out" "$(team_panel_num "$count")"
}

# 健康：技能版本（本进程的 TEAM_VERSION + SKILL.md frontmatter）+ doctor rc；上次门禁 v1 恒为 —
# （没有任何文件记录 gate 运行，tasks.md 4.2 / design §8 明说用它当占位）。
team_panel_health_json() {
  local version="${TEAM_VERSION:-}" doc doctor="unavailable" rc=0
  doc="$(team_skill_doc_version 2>/dev/null || true)"
  if [ -x "$TEAM_SKILL_DIR/scripts/team" ]; then
    "$TEAM_SKILL_DIR/scripts/team" --root "$TEAM_MAIN_ROOT" doctor >/dev/null 2>&1 || rc=$?
    [ "$rc" = "0" ] && doctor="ok" || doctor="fail"
  fi
  printf '{"version": %s, "doc_version": %s, "doctor": %s, "gates": "—"}' \
    "$(team_panel_json_str "$version")" "$(team_panel_json_str "$doc")" "$(team_panel_json_str "$doctor")"
}

# ---- 项目设置块（P22/B2）：payload 就是 `team config list --json`，按需构建。
# 控制台只在「项目设置」视图打开时请求它（detail 块的同一模式），常规帧的节拍里没有这个子进程。
team_panel_settings_json() {
  team_cmd_config_list --json
}

# ---- 详情块（P18/B3）：按入口 id **只读发现**关联文件，给详情视图一个数据块。
#
# 发现面（design §6 / spec「A focused card opens a read-only markdown detail view」）：
#   docs/team/tasks/<ID>-*.md       → tab brief（多份时首份 `brief`、其余 `brief:<后缀>`）
#   docs/team/reports/<ID>-*.md     → tab report:<后缀>（只认文件，包目录不算）
#   docs/team/reviews/<ID>.md       → tab review
#   docs/team/reviews/<ID>-*.md     → tab review:<后缀>
# `<ID>` 后面必须是 `-` 或 `.`（逐字面量比较），所以 `P1` 永远不会匹配到 `P17` 的文件。
# `--file` 只服务**发现集里的**路径：任何别的路径都非 0 且不打印内容——面板不会变成任意文件读取器。
# 正文上限 128 KiB（超出截断并带 truncated 标记），UTF-8 边界用 iconv -c 收尾。

# 发现记录：每行 `<相对路径>\t<tab 名>\t<字节数>\t<flag>\t<note>`，顺序 = 树上/账本上的呈现序。
# source 缺省 entry（既有语义逐字不变）；spec/change/decision 三类见各自函数。
# P424：flag=0 = 可服务（note = 路径上经过的软链段，`|` 连接，可为空），flag=1 = 拒绝（note = 真实
# 落点与边界）。被拒的路径排除出发现集（`--file` 选不到它）并在 reason 里点名两个路径。
team_panel_detail_rel() { # <绝对路径> → 相对 main root（不在 root 下时原样）
  local f="$1"
  case "$f" in "$TEAM_MAIN_ROOT"/*) printf '%s' "${f#"$TEAM_MAIN_ROOT"/}" ;; *) printf '%s' "$f" ;; esac
}

# ---- 详情读路径的落点判据（P424）---------------------------------------------------------
# 软链不再按「路径上任一段是软链」一律拒绝：项目内的软链是用户自己的账本摆放（例如
# `docs/team → module/docs/team`），读它没有越界风险。越界的定义是**解析后的落点**：
#   * 落点在边界内（允许根在项目内时 = 项目根的物理路径）→ 可读，并把经过的软链段如实报给详情块；
#   * 落点在边界外 → 拒绝，点名「真实落点」与边界（不再只报「哪一段是软链」）；
#   * 允许根**在项目外**（绝对路径的 TEAM_DOCS_DIR / TEAM_SPEC_DIR）时没有更外层的可信锚点 ——
#     边界就是那个根自己（与改动前的锚点语义一致，不把根外布局读穿）。
# 判据只有这一份：发现面（能不能进发现集）、读面（open 之后从 fd 量身份与落点）与列表块都用它。
team_panel_detail_project_real() { # 项目根的物理路径（TEAM_MAIN_ROOT 自己是软链属本机布局）
  local real
  real="$(cd "$TEAM_MAIN_ROOT" 2>/dev/null && pwd -P)" || return 1
  printf '%s' "${real:-/}"
}

# 逐段解析到物理落点：先跟完叶节点的软链（环上限 40），再把父目录 `pwd -P`（中间段软链一起解析）。
# 落点不存在 / 解析不出 → rc 1（调用方按「不可读」处理，不做更宽的猜）。
team_panel_detail_landing() { # <abs> → 物理落点
  local p="$1" d b t hops=0
  case "$p" in /*) ;; *) return 1 ;; esac
  while [ -L "$p" ]; do
    hops=$((hops + 1))
    [ "$hops" -le 40 ] || return 1
    t="$(readlink -- "$p" 2>/dev/null)" || return 1
    [ -n "$t" ] || return 1
    case "$t" in
      /*) p="$t" ;;
      *)  d="$(dirname -- "$p")"; p="$d/$t" ;;
    esac
  done
  [ -e "$p" ] || return 1
  d="$(cd "$(dirname -- "$p")" 2>/dev/null && pwd -P)" || return 1
  b="$(basename -- "$p")" || return 1
  case "$d" in /) printf '/%s' "$b" ;; *) printf '%s/%s' "${d%/}" "$b" ;; esac
}

# 落点边界：允许根在项目内（或允许根本身就是项目根）→ 项目根的物理路径；允许根在项目外 → 允许根自己。
# 拿不到允许根的物理路径 → rc 1（fail-closed：拿不到边界就不放行）。
team_panel_detail_boundary() { # <允许根|->
  local root="${1:-}" real
  case "$root" in
    -|'') root="$TEAM_MAIN_ROOT" ;;
  esac
  case "$root" in
    "$TEAM_MAIN_ROOT"|"$TEAM_MAIN_ROOT"/*) team_panel_detail_project_real ;;
    *)
      [ -d "$root" ] || return 1
      real="$(cd "$root" 2>/dev/null && pwd -P)" || return 1
      printf '%s' "${real%/}"
      ;;
  esac
}

team_panel_detail_within() { # <边界 abs> <落点 abs>
  case "$2" in "$1"|"$1"/*) return 0 ;; esac
  return 1
}

# 落点判定：rc=0 在边界内；rc=1 越界（打印「<真实落点> 不在 <边界> 内」）；rc=5 解析不出。
# 调用方把 rc=1 的这段字串拼进「软链拒绝：」后面的原因里 —— 两个路径都点名，排错时不用猜。
team_panel_detail_landing_reason() { # <允许根> <abs>
  local root="$1" abs="$2" real boundary
  real="$(team_panel_detail_landing "$abs")" || return 5
  boundary="$(team_panel_detail_boundary "$root")" || return 5
  team_panel_detail_within "$boundary" "$real" && return 0
  printf '%s 不在 %s 内' "$real" "$boundary"
  return 1
}

# 容器段（`openspec`、`docs`、`docs/team` 这类目录/文件）：不存在的段不在这里判（缺目录由各块自己的
# 缺省分支处理），存在就必须落在边界内 —— 列表块用它决定「照常列」还是「一条都不列」。
team_panel_detail_container_ok() { # <允许根> <abs 目录/文件>
  [ -e "$2" ] || return 0
  team_panel_detail_landing_reason "$1" "$2" >/dev/null
}

# 路径上从项目根到候选的**软链段**（相对项目根，`|` 连接；没有软链 → 空）。详情块把它当排错线索
# 如实报告（`links` 字段），不当错误：项目内软链是合法布局。
team_panel_detail_link_segs() { # <abs>
  local abs="$1" rel cur c out=""
  rel="$(team_panel_detail_rel "$abs")"
  [ "$rel" != "$abs" ] || return 0
  cur="$TEAM_MAIN_ROOT"
  local IFS=/
  for c in $rel; do
    [ -n "$c" ] || continue
    cur="$cur/$c"
    if [ -L "$cur" ]; then out="${out:+$out|}${cur#"$TEAM_MAIN_ROOT"/}"; fi
  done
  printf '%s' "$out"
}

team_panel_detail_source_root() { # <source> → 该 source 的允许根（entry/decision 不走软链目录判定）
  case "$1" in
    spec)   printf '%s/specs' "$(team_spec_dir_abs)" ;;
    change) printf '%s/changes' "$(team_spec_dir_abs)" ;;
  esac
}

# `设备:inode` 读数：GNU（-c）优先、BSD/macOS（-f）兜底（仓里既有写法，如 common.sh 的 `stat -c … || stat -f …`）。
# follow = -L（跟到目标，软链给的是目标身份）；nofollow = 不跟（lstat，软链给的是**链接自己**的 inode）。
team_panel_detail_stat_id() { # <follow|nofollow> <路径>
  case "$1" in
    follow)   stat -Lc '%d:%i' -- "$2" 2>/dev/null || stat -Lf '%d:%i' -- "$2" 2>/dev/null ;;
    nofollow) stat -c '%d:%i' -- "$2" 2>/dev/null || stat -f '%d:%i' -- "$2" 2>/dev/null ;;
  esac
}

# 读面判据（P424）：把「判」与「读」合成原子 —— 一次 open，之后只从**同一个 fd** 读。
#   * 落点 = fd 解析出的物理路径（`/proc/self/fd`，`/dev/fd` 兜底），必须在**边界**内：项目内的软链
#     （`docs/team` 指到项目内别处、`openspec` 整体搬家）照常读，越界（`/etc`、项目外的工作树…）仍然
#     一个字节都不读。
#   * `stat -L` 的 fd 身份必须等于 `stat -L` 路径此刻的身份 —— open 前后被换成别的文件（含换成软链）
#     仍然拒绝；正文只从 fd 读，所以「判据作用的对象」与「读出的内容」是同一个 inode。
#   * 非普通文件（FIFO、设备、目录、坏链）在 open **之前**就挡下：bash 没有 O_NONBLOCK 的 open，
#     FIFO 的 open 会一直等写者。发现面已按 `-f` 过滤过一次，这里是读前再判一次。
# rc=0 读到（可能空正文 —— 与 `head -c` 打不开同形）；rc=3 越界 / open 前后被换；rc=4 既没有
# /proc/self/fd 也没有 /dev/fd（拿不到 fd 身份就不读，宁可拒也不拿可能被换过的路径去读）。
# `<cap>` 写 `-` = 读到 EOF（决策源要拿到整篇才能切片）。
team_panel_detail_read_nofollow() { # <允许根|-> <abs> <cap>
  local root="$1" abs="$2" cap="$3" id_fd="" id_path="" p boundary real
  [ -f "$abs" ] || return 0
  { exec 9<"$abs"; } 2>/dev/null || return 0
  for p in /proc/self/fd/9 /dev/fd/9; do
    id_fd="$(team_panel_detail_stat_id follow "$p")"
    [ -n "$id_fd" ] && break
  done
  if [ -z "$id_fd" ]; then exec 9<&-; return 4; fi
  id_path="$(team_panel_detail_stat_id follow "$abs")"
  if [ -z "$id_path" ] || [ "$id_fd" != "$id_path" ]; then exec 9<&-; return 3; fi
  # 判据作用于**读的那个对象**：句柄自己解析出的物理路径必须在边界内（项目根；允许根在项目外时是
  # 允许根自己）。拿不到句柄路径或边界 → 拒绝（fail-closed）。
  real="$(readlink /proc/self/fd/9 2>/dev/null || readlink /dev/fd/9 2>/dev/null)"
  boundary="$(team_panel_detail_boundary "$root")"
  if [ -z "$real" ] || [ -z "$boundary" ] || ! team_panel_detail_within "$boundary" "$real"; then
    exec 9<&-; return 3
  fi
  if [ "$cap" = - ]; then
    iconv -c -f UTF-8 -t UTF-8 <&9 2>/dev/null || true
  else
    head -c "$cap" <&9 2>/dev/null | iconv -c -f UTF-8 -t UTF-8 2>/dev/null || true
  fi
  exec 9<&-
  return 0
}

# 一条发现记录（P424）：`<相对路径>\t<tab>\t<字节>\t<flag>\t<note>`。
# flag=0 = 可服务（note = 路径上经过的软链段，`|` 连接，可为空）；flag=1 = 拒绝（note = 真实落点与
# 边界）。落点解析不出的文件不进发现集（与改动前的「坏链不可读」同形）。
team_panel_detail_record_file() { # <允许根> <abs 文件> <tab> <字节>
  local root="$1" f="$2" tab="$3" size="${4:-0}" note rc
  rc=0
  note="$(team_panel_detail_landing_reason "$root" "$f")" || rc=$?
  case "$rc" in
    0) printf '%s\t%s\t%s\t%s\t%s\n' "$(team_panel_detail_rel "$f")" "$tab" "$size" "0" "$(team_panel_detail_link_segs "$f")" ;;
    1) printf '%s\t%s\t%s\t%s\t%s\n' "$(team_panel_detail_rel "$f")" "$tab" "$size" "1" "$note" ;;
    *) return 0 ;;
  esac
}

# 非普通文件的人话类型（FIFO / 设备 / 目录 / 套接字 / 坏链）——拒绝原因要说得清拒绝的是什么。
team_panel_detail_type_name() { # <abs>
  if [ -p "$1" ]; then printf 'FIFO'; return 0; fi
  if [ -b "$1" ] || [ -c "$1" ]; then printf '设备文件'; return 0; fi
  if [ -d "$1" ]; then printf '目录'; return 0; fi
  if [ -S "$1" ]; then printf '套接字'; return 0; fi
  if [ -L "$1" ]; then printf '坏链'; return 0; fi
  printf '不是普通文件'
}

# 发现集的一条候选（P424）：普通文件走落点判据；存在但不是普通文件的不服务、但要**点名**（FIFO 在
# open 上会一直等写者，所以它连读面都进不去）；不存在的候选静静跳过（各块自己的缺省分支会持）。
team_panel_detail_record_path() { # <允许根> <abs> <tab>
  if [ -f "$2" ]; then
    # 读不到字节数（权限/IO）按 0 报：大小是展示值，不是判据（判据是落点与文件类型）。
    team_panel_detail_record_file "$1" "$2" "$3" "$(wc -c < "$2" 2>/dev/null | tr -d ' ' || true)"
    return 0
  fi
  if [ -e "$2" ] || [ -L "$2" ]; then
    printf '%s\t%s\t%s\t%s\t%s\n' "$(team_panel_detail_rel "$2")" "$3" "0" "2" "$(team_panel_detail_type_name "$2")"
  fi
  return 0
}

team_panel_detail_records_entry() { # <id>
  local LC_ALL=C
  local id="$1" f name suffix tab size note rc first=1
  # 账本根（`docs` 或 `docs/team`）整体是软链时按落点判：项目内照常发现，项目外整条拒绝并点名。
  if [ -e "$TEAM_DOCS_ABS" ] || [ -L "$TEAM_DOCS_ABS" ]; then
    rc=0
    note="$(team_panel_detail_landing_reason "$TEAM_DOCS_ABS" "$TEAM_DOCS_ABS")" || rc=$?
    if [ "$rc" != 0 ]; then
      [ "$rc" = 5 ] && note="落点解析不出（目标不存在或链成环）"
      printf '%s\t%s\t%s\t%s\t%s\n' "$(team_panel_detail_rel "$TEAM_DOCS_ABS")" "brief" "0" "1" "$note"
      return 0
    fi
  fi
  [ -d "$TEAM_DOCS_ABS" ] || return 0
  for f in "$TEAM_DOCS_ABS/tasks/$id"-*.md; do
    name="${f##*/}"; suffix="${name#"$id"-}"; suffix="${suffix%.md}"
    tab="brief"; [ "$first" = 1 ] || tab="brief:$suffix"
    [ -f "$f" ] && first=0
    team_panel_detail_record_path "$TEAM_DOCS_ABS" "$f" "$tab"
  done
  for f in "$TEAM_DOCS_ABS/reports/$id"-*.md; do
    name="${f##*/}"; suffix="${name#"$id"-}"; suffix="${suffix%.md}"
    team_panel_detail_record_path "$TEAM_DOCS_ABS" "$f" "report:$suffix"
  done
  f="$TEAM_DOCS_ABS/reviews/$id.md"
  if [ -f "$f" ] || [ -e "$f" ] || [ -L "$f" ]; then
    team_panel_detail_record_path "$TEAM_DOCS_ABS" "$f" "review"
  fi
  for f in "$TEAM_DOCS_ABS/reviews/$id"-*.md; do
    name="${f##*/}"; suffix="${name#"$id"-}"; suffix="${suffix%.md}"
    team_panel_detail_record_path "$TEAM_DOCS_ABS" "$f" "review:$suffix"
  done
  return 0
}

# source spec：`<spec_dir>/specs/<capability>/spec.md`（唯一的那个文件，tab `spec`）。
team_panel_detail_records_spec() { # <capability>
  local id="$1" f size note rc root
  root="$(team_spec_dir_abs)/specs"
  f="$root/$id/spec.md"
  # 目录段（`specs/<cap>` 是软链）按落点判（`-f`/`-d` 都会跟随它）：项目内照常读，根外整条拒绝并点名。
  if [ -e "$root/$id" ] || [ -L "$root/$id" ]; then
    rc=0
    note="$(team_panel_detail_landing_reason "$root" "$root/$id")" || rc=$?
    if [ "$rc" != 0 ]; then
      [ "$rc" = 5 ] && note="落点解析不出（目标不存在或链成环）"
      printf '%s\t%s\t%s\t%s\t%s\n' "$(team_panel_detail_rel "$root/$id")" "spec" "0" "1" "$note"
      return 0
    fi
  fi
  if [ ! -f "$f" ] && [ ! -e "$f" ] && [ ! -L "$f" ]; then return 0; fi
  team_panel_detail_record_path "$root" "$f" "spec"
}

# source change：该 change 自己的 proposal/design/tasks（按此序，缺的不补；archive 到不了）。
team_panel_detail_records_change() { # <change id>
  local id="$1" dir f name size note rc root
  root="$(team_spec_dir_abs)/changes"
  dir="$root/$id"
  # 同上：`changes/<id>` 是软链时按落点判 —— 项目内（例如整棵 openspec 搬到项目里）照常读，根外拒绝。
  if [ -e "$dir" ] || [ -L "$dir" ]; then
    rc=0
    note="$(team_panel_detail_landing_reason "$root" "$dir")" || rc=$?
    if [ "$rc" != 0 ]; then
      [ "$rc" = 5 ] && note="落点解析不出（目标不存在或链成环）"
      printf '%s\t%s\t%s\t%s\t%s\n' "$(team_panel_detail_rel "$dir")" "change" "0" "1" "$note"
      return 0
    fi
  fi
  [ -d "$dir" ] || return 0
  for name in proposal design tasks; do
    f="$dir/$name.md"
    team_panel_detail_record_path "$root" "$f" "$name"
  done
}

# 决策切片：条目标题 = `##`/`###` 且 id 后跟非数字；正文到「同层或更浅的下一个标题」为止，
# 同 id 的更深层补记（`### D7 补记`）留在正文里。查无此号 → 无输出（由 json 给空表 + reason）。
team_panel_detail_decision_slice() { # <D编号> [文件]（缺省账本；`-` = 从 stdin 读）
  local id="$1" f="${2:-$TEAM_DOCS_ABS/DECISIONS.md}"
  [ "$f" = - ] || [ -f "$f" ] || return 0
  awk -v want="$id" '
    { lines[NR] = $0 }
    END {
      start = 0; level = 0
      for (i = 1; i <= NR; i++) {
        lv = 0
        if (lines[i] ~ /^### /) lv = 3; else if (lines[i] ~ /^## /) lv = 2
        if (lv == 0) continue
        h = lines[i]; sub(/^#+[ \t]+/, "", h)
        if (h ~ ("^" want "([^0-9]|$)")) { start = i; level = lv; break }
      }
      if (start == 0) { exit }
      end = NR
      for (i = start + 1; i <= NR; i++) {
        lv = 0
        if (lines[i] ~ /^### /) lv = 3; else if (lines[i] ~ /^## /) lv = 2
        if (lv > 0 && lv <= level) { end = i - 1; break }
      }
      for (i = start; i <= end; i++) print lines[i]
    }' "$f"
}

# source decision：只服务所请求条目的切片（不提供整文件出口）。
team_panel_detail_records_decision() { # <D编号>
  local id="$1" f="$TEAM_DOCS_ABS/DECISIONS.md" slice size note rc
  # 账本本身是软链时按落点判：项目内照常读，根外整条拒绝并点名（正文一个字节都不读）。
  if [ -e "$f" ] || [ -L "$f" ]; then
    rc=0
    note="$(team_panel_detail_landing_reason "$TEAM_DOCS_ABS" "$f")" || rc=$?
    if [ "$rc" != 0 ]; then
      [ "$rc" = 5 ] && note="落点解析不出（目标不存在或链成环）"
      printf '%s\t%s\t%s\t%s\t%s\n' "$(team_panel_detail_rel "$f")" "$id" "0" "1" "$note"
      return 0
    fi
  fi
  [ -f "$f" ] || return 0
  slice="$(team_panel_detail_decision_slice "$id")"
  [ -n "$slice" ] || return 0
  size="$(printf '%s\n' "$slice" | wc -c | tr -d ' ')"
  printf '%s\t%s\t%s\t%s\t%s\n' "$(team_panel_detail_rel "$f")" "$id" "${size:-0}" "0" "$(team_panel_detail_link_segs "$f")"
}


team_panel_detail_records() { # <id> [source]
  case "${2:-entry}" in
    entry)    team_panel_detail_records_entry "$1" ;;
    spec)     team_panel_detail_records_spec "$1" ;;
    change)   team_panel_detail_records_change "$1" ;;
    decision) team_panel_detail_records_decision "$1" ;;
  esac
  return 0
}

# 详情块：文件清单 + 被服务文件的正文（默认第一份；`--file` 指定时必须已在发现集里）。
# `--source`（第三参）决定发现集；缺省 entry 与今天逐字一致。目标缺失不是错误：空文件表 + reason。
team_panel_detail_json() { # <id> [file] [source]
  local id="${1:-}" want="${2:-}" source="${3:-entry}" cap="${TEAM_PANEL_DETAIL_CAP:-131072}"
  [ -n "$id" ] || { printf 'team: __panel-data --block detail 需要 --id <ID>\n' >&2; return 2; }
  case "$source" in
    ''|entry|spec|change|decision) source="${source:-entry}" ;;
    *) printf 'team: __panel-data --block detail: 未知的 --source %s\n' "$source" >&2; return 2 ;;
  esac
  # id 直接进路径/glob：decision 只接受 `D<数字>`，其余 source 只接受字母数字与 . _ -，
  # 且明确拒绝 `.`/`..`（前者是 glob 通配符与穿越字符，后者会从 specs/<id>/ 爬上一层）。
  if [ "$source" = decision ]; then
    case "$id" in
      D[0-9]*) ;;
      *) printf 'team: __panel-data --block detail: 非法的 --id %s（decision 只接受 D<数字>）\n' "$id" >&2; return 2 ;;
    esac
    case "${id#D}" in
      ''|*[!0-9]*) printf 'team: __panel-data --block detail: 非法的 --id %s（decision 只接受 D<数字>）\n' "$id" >&2; return 2 ;;
    esac
  else
    case "$id" in
      *[!A-Za-z0-9._-]*|.|..) printf 'team: __panel-data --block detail: 非法的 --id %s\n' "$id" >&2; return 2 ;;
    esac
  fi
  local -a paths=() tabs=() sizes=()
  local path tab size flag note refused="" refused_type="" links=""
  while IFS=$'\t' read -r path tab size flag note; do
    [ -n "$path" ] || continue
    # 被拒的路径不进发现集（`--file` 选不到、正文不读），原因里点名它 + 真实落点与边界。
    if [ "${flag:-0}" = 1 ]; then
      refused="${refused:+$refused · }$path${note:+（$note）}"
      continue
    fi
    # 不是普通文件（FIFO / 设备 / 目录 / 坏链）：同样不进发现集，但拒绝原因要说清它是什么。
    if [ "${flag:-0}" = 2 ]; then
      refused_type="${refused_type:+$refused_type · }$path${note:+（$note）}"
      continue
    fi
    paths+=("$path"); tabs+=("$tab"); sizes+=("${size:-0}")
    [ -z "${note:-}" ] || links="${links:+$links|}$note"
  done < <(team_panel_detail_records "$id" "$source")
  local n="${#paths[@]}" i pick=0
  if [ -n "$want" ]; then
    local found=-1
    for ((i = 0; i < n; i++)); do
      if [ "${paths[$i]}" = "$want" ]; then found="$i"; break; fi
    done
    if [ "$found" -lt 0 ]; then
      printf 'team: __panel-data --block detail: --file 不在发现集里（%s）\n' "$want" >&2
      return 1
    fi
    pick="$found"
  fi
  local out="[" first=1 t
  for ((i = 0; i < n; i++)); do
    t=false; [ "${sizes[$i]}" -gt "$cap" ] && t=true
    [ "$first" = 1 ] || out="$out, "
    first=0
    out="$out{\"tab\": $(team_panel_json_str "${tabs[$i]}"), \"name\": $(team_panel_json_str "${paths[$i]##*/}"), \"path\": $(team_panel_json_str "${paths[$i]}"), \"size\": $(team_panel_num "${sizes[$i]}"), \"truncated\": $t}"
  done
  out="$out]"
  local file="" text="" truncated=false abs read_hit="" read_unchecked="" read_root="-" read_rc=0 read_note="" decision_rel="" decision_body=""
  if [ "$n" -gt 0 ]; then
    file="${paths[$pick]}"
    case "$file" in /*) abs="$file" ;; *) abs="$TEAM_MAIN_ROOT/$file" ;; esac
    case "$source" in
      spec|change) read_root="$(team_panel_detail_source_root "$source")" ;;
      entry|decision) read_root="$TEAM_DOCS_ABS" ;;
    esac
    # 读前再判一次落点（发现之后、读之前路径被换成指向根外的软链）：判据与发现面同源；
    # 原因里同时点名真实落点与边界，越界的路径一个字节都不读。
    read_rc=0
    read_note="$(team_panel_detail_landing_reason "$read_root" "$abs")" || read_rc=$?
    if [ "$read_rc" = 1 ]; then
      read_hit="$file（$read_note）"; file=""
    fi
    if [ -n "$read_hit" ]; then
      : # 越界：正文一个字节都不读（下面 reason 里点名）
    elif [ "$source" = decision ]; then
      # 决策源也是「发现到的路径」：先原子读账本，再从**读到的那份正文**切片 —— 账本在发现之后被换掉，
      # 切出来的一样不是树外内容。
      read_rc=0
      decision_rel="$(team_panel_detail_rel "$TEAM_DOCS_ABS/DECISIONS.md")"
      decision_body="$(team_panel_detail_read_nofollow "$TEAM_DOCS_ABS" "$TEAM_DOCS_ABS/DECISIONS.md" -)" || read_rc=$?
      case "$read_rc" in
        3) read_hit="$decision_rel"; file="" ;;
        4) read_unchecked="$decision_rel"; file="" ;;
        *) text="$(printf '%s\n' "$decision_body" | team_panel_detail_decision_slice "$id" - | head -c "$cap" | iconv -c -f UTF-8 -t UTF-8 2>/dev/null || true)" ;;
      esac
    else
      # 读面原子化：判据与读取作用于同一个 inode（open 一次 + fd 身份 + 落点现查）。
      read_rc=0
      text="$(team_panel_detail_read_nofollow "$read_root" "$abs" "$cap")" || read_rc=$?
      case "$read_rc" in
        3) read_hit="$file"; file="" ;;
        4) read_unchecked="$file"; file="" ;;
      esac
    fi
    [ "${sizes[$pick]}" -gt "$cap" ] && truncated=true
  fi

  # 被拒的路径点名（越界软链 / 不是普通文件）；目标根本不存在时给可读原因（不是错误帧，
  # 也不拿邻居的正文充数）。
  local reason=""
  if [ -n "$read_hit" ]; then
    reason="软链拒绝：$read_hit"
  elif [ -n "$read_unchecked" ]; then
    reason="读取身份无法确认（没有 /proc/self/fd 也没有 /dev/fd）：$read_unchecked"
  elif [ -n "$refused" ] || [ -n "$refused_type" ]; then
    [ -z "$refused" ] || reason="软链拒绝：$refused"
    [ -z "$refused_type" ] || reason="${reason:+$reason · }不是普通文件，不打开：$refused_type"
  elif [ "$n" -eq 0 ]; then
    case "$source" in
      spec)     reason="${TEAM_SPEC_DIR:-openspec}/specs/$id/spec.md 不存在" ;;
      change)   reason="${TEAM_SPEC_DIR:-openspec}/changes/$id/ 下没有 proposal/design/tasks" ;;
      decision) reason="DECISIONS.md 里没有 $id" ;;
    esac
  fi
  # P424：项目内的软链照常读，但把经过的软链段如实报出来（`links`，排错线索，不是错误、不再挡读）。
  local links_json="" seg seen=" "
  if [ -n "$links" ]; then
    while IFS= read -r seg; do
      [ -n "$seg" ] || continue
      case "$seen" in *" $seg "*) continue ;; esac
      seen="$seen$seg "
      links_json="$links_json${links_json:+, }$(team_panel_json_str "$seg")"
    done < <(printf '%s\n' "$links" | tr '|' '\n')
  fi
  local links_json_field=""
  [ -n "$links_json" ] && links_json_field=", \"links\": [$links_json]"
  local reason_json=""
  [ -n "$reason" ] && reason_json=", \"reason\": $(team_panel_json_str "$reason")"
  printf '{"id": %s, "count": %s, "file": %s, "text": %s, "truncated": %s, "files": %s%s%s}\n' \
    "$(team_panel_json_str "$id")" "$(team_panel_num "$n")" "$(team_panel_json_str "$file")" \
    "$(team_panel_json_str_ml "$text")" "$truncated" "$out" "$links_json_field" "$reason_json"
}

# ---- 关键回复块（change: pulse-key-replies）：三个 console-only 只读块，直接进 helper。
# 这三块**不参与** team_scan_warm：回复读路径的 IO 边界必须在自己的 helper 里被证明，
# 不能被既有 board/report 的全量扫描掩盖（design §4）。helper 自己不 mkdir、不写盘、不等 writer 锁。
team_panel_reply_helper() { # <helper 子命令> [args...]
  local helper="$TEAM_SKILL_DIR/scripts/replies.mjs"
  if [ ! -f "$helper" ]; then
    printf 'team: __panel-data: 缺存储 helper（%s）\n' "$helper" >&2
    return 4
  fi
  local runner; runner="$(team_js_runner)"
  if [ -z "$runner" ]; then
    printf 'team: __panel-data: 缺 JS 运行时（node/bun/tsx）\n' >&2
    return 4
  fi
  local state_dir="${TEAM_STATE_DIR:-$TEAM_MAIN_ROOT/.pi/team/state}"
  "$runner" "$helper" "$@" --main-root "$TEAM_MAIN_ROOT" --state-dir "$state_dir"
}

team_panel_reply_summary_json() { team_panel_reply_helper summary; }

team_panel_reply_list_json() { # [--before <no>]
  if [ -n "${1:-}" ] && [ "${1:-}" != "-" ]; then
    team_panel_reply_helper list --before "$1" --format json
  else
    team_panel_reply_helper list --format json
  fi
}

team_panel_reply_body_json() { # <no>
  [ -n "${1:-}" ] || { printf 'team: __panel-data --block reply_body 需要 --no <编号>\n' >&2; return 2; }
  team_panel_reply_helper show --no "$1" --format json
}

# 块分发：一个块一个子进程（panel.js 用 --block 起一片），源坏时返回非 0，
# 由渲染层把那一块画成 `—`，其余块照常渲染。
team_panel_block() { # <块名> <activity 1|0> <events> [id] [file] [before] [no] [source]
  case "$1" in
    frame)    team_panel_frame_json ;;
    pm)       team_panel_pm_json ;;
    pending)  team_panel_pending_json ;;
    outbox)   team_panel_outbox_json ;;
    capacity) team_panel_capacity_json ;;
    agents)   team_panel_agents_json ;;
    work_binding) team_panel_work_binding ;;
    recent)   team_panel_recent_json ;;
    board)    team_panel_board_json "${9:-0}" ;;
    changes)  team_panel_changes_json ;;
    specs)    team_panel_specs_json ;;
    decisions) team_panel_decisions_json ;;
    outbox_list) team_panel_outbox_list_json ;;
    inbox)    team_panel_inbox_json ;;
    patrol)   team_panel_patrol_json ;;
    health)   team_panel_health_json ;;
    detail)   team_panel_detail_json "${4:-}" "${5:-}" "${8:-}" ;;
    settings) team_panel_settings_json ;;
    reply_summary) team_panel_reply_summary_json ;;
    reply_list)    team_panel_reply_list_json "${6:-}" ;;
    reply_body)    team_panel_reply_body_json "${7:-}" ;;
    activity) team_panel_activity_json "${2:-1}" "${3:-4}" ;;
    *) team_usage_die "__panel-data: 未知块名 $1" ;;
  esac
}

# 内部命令：给 panel.js 一个 JSON（{panel, activity}）或一个块（--block <名>）。
# 名字带 __ 前缀 = 不是给人用的命令面。
team_cmd_panel_data() {
  local activity=1 events="${TEAM_MONITOR_EVENTS:-4}" block="" did="" dfile="" rbefore="" rno="" dsource="" with_labels=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --no-activity) activity=0; shift ;;
      --activity) activity=1; shift ;;
      --events) events="${2:?__panel-data: --events 需要数字}"; shift 2 ;;
      --block) block="${2:?__panel-data: --block 需要块名}"; shift 2 ;;
      --with-labels) with_labels=1; shift ;;
      --id) did="${2:?__panel-data: --id 需要入口 id}"; shift 2 ;;
      --file) dfile="${2:?__panel-data: --file 需要路径}"; shift 2 ;;
      --source) dsource="${2:?__panel-data: --source 需要取值}"; shift 2 ;;
      --before) rbefore="${2:?__panel-data: --before 需要编号}"; shift 2 ;;
      --no) rno="${2:?__panel-data: --no 需要编号}"; shift 2 ;;
      -*) team_usage_die "__panel-data: 未知参数 $1" ;;
      *) team_usage_die "__panel-data: 多余参数 $1" ;;
    esac
  done
  team_require_docs
  if [ "$with_labels" = 1 ] && [ "$block" != board ]; then team_usage_die "__panel-data: --with-labels requires --block board"; fi
  # M50：activity 块（monitor.mjs，node 冷启 ~0.4s）与「预热 + panel 组装」并行——
  # 进程替换起一个后台产者，末尾再收；输出键序与字节与串行完全一致。
  local _act_fd _act_out='[]'
  if [ -n "$block" ]; then
    # 只给复用扫描结果的块预热；PM、容量等独立块不预读看板。
    case "$block" in
      pending) team_scan_warm --reports ;;
      agents|board|changes) team_scan_warm ;;
    esac
    team_panel_block "$block" "$activity" "$events" "$did" "$dfile" "$rbefore" "$rno" "$dsource" "$with_labels"
    return $?
  fi
  if [ "$activity" = "1" ]; then
    exec {_act_fd}< <( team_panel_activity_json "$activity" "$events" )
  fi
  team_scan_warm --reports   # M50：panel 一拍读遍 board/agents/reports/reviews，预热后全部吃热缓存
  if [ "$activity" = "1" ]; then
    _act_out="$(cat <&$_act_fd)"
    exec {_act_fd}<&-
    case "${_act_out:-}" in \[*) ;; *) _act_out='[]' ;; esac
  fi
  printf '{"panel": %s, "activity": %s}\n' "$(team_panel_json)" "$_act_out"
}

# 旧调用点（team_panel）走这里：一帧纯文本，不 tick、不写 state。
team_panel_text() {
  local runner panel
  team_require_js_runtime "team panel"
  runner="$(team_js_runner)"
  panel="$TEAM_SKILL_DIR/scripts/panel/panel.js"
  [ -f "$panel" ] || team_die "team panel: 面板 bundle 缺失（$panel）——skills/teamsmith 安装不完整"
  local cfg_args=(); [ -z "${TEAM_CONFIG:-}" ] || cfg_args=(--config "$TEAM_CONFIG")
  "$runner" "$panel" --root "$TEAM_ROOT" ${cfg_args[@]+"${cfg_args[@]}"} --team-cli "$TEAM_SKILL_DIR/scripts/team" --print "$@"
}

team_cmd_monitor() {
  local once=0 interval="${TEAM_MONITOR_REFRESH:-3}" with_pulse=1 headless=0
  local mode="" width="" height="" activity_arg="" events="" state_dir=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --once) once=1; shift ;;
      --headless) headless=1; shift ;;
      --print) mode="--print"; shift ;;
      --json) mode="--json"; shift ;;
      --no-pulse) with_pulse=0; shift ;;
      --no-watchdog) with_pulse=0; shift ;;   # 旧旗标（别名期保留到 v2.0.0）：与 --no-pulse 同义
      --activity) activity_arg="--activity"; shift ;;
      --no-activity) activity_arg="--no-activity"; shift ;;
      --interval) interval="${2:?monitor: --interval 需要秒数}"; shift 2 ;;
      --events) events="${2:?monitor: --events 需要数字}"; shift 2 ;;
      --width) width="${2:?monitor: --width 需要列数}"; shift 2 ;;
      --height) height="${2:?monitor: --height 需要行数}"; shift 2 ;;
      --state-dir) state_dir="${2:?monitor: --state-dir 需要目录}"; shift 2 ;;
      -*) team_usage_die "monitor: 未知参数 $1" ;;
      *) team_usage_die "monitor: 多余参数 $1" ;;
    esac
  done
  team_require_docs
  # --headless：控制台 "q 收起" 后同一个窗口里跑的形态——纯巡检循环（tick 不中断），没有渲染器，
  # 也不需要 JS 运行时。锁、代码漂移重 exec、INT/TERM 语义都复用 watch 循环那一份实现。
  if [ "$headless" = "1" ]; then
    team_cmd_watch
    return $?
  fi
  # 运行时是硬要求：其余四个模式都过这一关（TEAM_REQUIRE_JS=0 只管 doctor 那一行）
  team_require_js_runtime "team monitor"
  local runner panel; runner="$(team_js_runner)"
  panel="$TEAM_SKILL_DIR/scripts/panel/panel.js"
  [ -f "$panel" ] || team_die "team monitor: 面板 bundle 缺失（$panel）——skills/teamsmith 安装不完整"
  local -a args=("$panel" --root "$TEAM_ROOT" --team-cli "$TEAM_SKILL_DIR/scripts/team"
                 --state-dir "${state_dir:-$TEAM_STATE_DIR}"
                 --events "${events:-${TEAM_MONITOR_EVENTS:-4}}" --refresh "$interval"
                 --tick-every "$TEAM_PULSE_INTERVAL" --tick-log "$TEAM_STATE_DIR/watchdog.tick.log")
  [ -n "$mode" ] && args+=("$mode")
  [ "$once" = "1" ] && args+=(--once)
  [ "$with_pulse" = "0" ] && args+=(--no-pulse)
  [ -n "$activity_arg" ] && args+=("$activity_arg")
  [ -n "$width" ] && args+=(--width "$width")
  [ -n "$height" ] && args+=(--height "$height")
  [ -z "${TEAM_CONFIG:-}" ] || args+=(--config "$TEAM_CONFIG")
  # exec：窗口里的进程就是面板本身（不是它的 bash 父进程）——kill 窗口/PID 就是 kill 面板，
  # 不会留下一个孤儿渲染进程；进程数也只多这一个。
  # M40：面板进程（及其子进程）只带本命令推导出的身份 —— 继承的 TEAM_* 已在入口被忽略，
  # 这里再清一遍，保证 __panel-data / watch --once / draft-send 不会从环境里读到别的项目。
  local -a idenv=() ipairs=() _v
  for _v in TEAM_ROOT TEAM_MAIN_ROOT TEAM_PROJECT TEAM_SESSION; do
    idenv+=(-u "$_v")
    [ -n "${!_v:-}" ] && ipairs+=("$_v=${!_v}")
  done
  idenv+=(-u TEAM_SESSION_FROM -u TEAM_CONFIG_FILE -u TEAM_SPEC_WORKFLOW)
  # GNU env 的选项必须在第一个赋值之前（`env -u A A=1 -u B` 会把 -u 当成命令）
  exec env "${idenv[@]}" ${ipairs[@]+"${ipairs[@]}"} "$runner" ${args[@]+"${args[@]}"}
}

# ---------------------------------------------------------------- pulse：只有一个后端（tmux 窗口）
# 由 PM（或人）用 `team pulse up` 启动：同一个 tmux session 的 `pulse` 窗口常驻跑
# `team monitor`（上半屏团队状态，下半屏可选活动流），并按其内部节拍做定时巡检。
# 为什么不做第二个后端（容器/systemd 等）：本 skill 的底线是**依赖越少越可靠**——
# 少一个运行时、少一层 socket/权限/镜像问题，出问题时只有一个地方要查；
# 巡检的职责只是"定时看看有没有活儿、有待办就叫醒 PM"，它不需要跨 tmux server 存活
# （tmux server 没了 PM 也没了，重建时一起起来即可，`team up` / `pulse up` 都在）。
# （v1.36.0 起由 watchdog 改名 pulse：别名期旧命令/旧窗口名/TEAM_WATCH_* 照用，见下。）

# 窗口解析：TEAM_PULSE_WINDOW（＞ 别名期的 TEAM_WATCH_WINDOW）＞ 默认 pulse
team_pulse_window() { printf '%s\n' "${TEAM_PULSE_WINDOW:-pulse}"; }

# 旧名窗口探针（别名期）：解析出的窗口不在、但旧名 `watchdog` 窗口在（且解析名本身就不是 watchdog）→
# 后端就是那个旧窗口。它里面跑着**升级前的代码**：这时绝不能再开一个巡检 ——
# 两个巡检并存正是 state 文件名在别名期保持不变要防的事（它们共享 pid 锁与提醒签名，但旧进程
# 不会认识新代码的判定规则，唤醒理由会分家）。
team_pulse_legacy_window() { # → 旧窗口名（不适用/不在 → 返回 1）
  local w; w="$(team_pulse_window)"
  [ "$w" = "watchdog" ] && return 1
  team_tmux_has_window "$TEAM_SESSION" "$w" && return 1
  team_tmux_has_window "$TEAM_SESSION" watchdog || return 1
  printf 'watchdog\n'
}

# 实际当作后端的窗口：解析名在 → 解析名；不在而旧名在 → 旧名；都不在 → 解析名（缺席）。
team_pulse_backend_window() {
  local lw
  if lw="$(team_pulse_legacy_window 2>/dev/null)"; then printf '%s\n' "$lw"; else team_pulse_window; fi
}

# 统一的后端无关存活判定（ps / digest / doctor / pulse status 都用它）
# 输出 "tmux:<session>:<window>" | "fg:<pid>" | "off"
team_pulse_state() {
  local w; w="$(team_pulse_backend_window)"
  if team_tmux_has_window "$TEAM_SESSION" "$w" && team_pane_busy "$TEAM_SESSION:$w"; then
    printf 'tmux:%s:%s\n' "$TEAM_SESSION" "$w"; return 0
  fi
  # 窗口在、但前台不是我们认识的面板命令（比如 pager/子进程）→ 只要 pane 忙就算在跑，避免误报
  # （上面已覆盖；fg: 是前台 `team watch` 的存活证据）
  if team_watch_pid_alive; then printf 'fg:%s\n' "$(cat "$TEAM_STATE_DIR/watchdog.pid")"; return 0; fi
  printf 'off\n'
}

team_pulse_state_text() {
  local st; st="$(team_pulse_state)"
  case "$st" in
    tmux:*:*)
      if [ "${st##*:}" != "$(team_pulse_window)" ]; then
        printf '● tmux 窗口 %s 在跑（旧名窗口 → %s pulse restart 换成 %s）' "${st#tmux:}" "$TEAM_CLI" "$(team_pulse_window)"
      else
        printf '● tmux 窗口 %s 在跑' "${st#tmux:}"
      fi ;;
    fg:*)        printf '● 前台巡检 pid %s' "${st#fg:}" ;;
    *)           printf '○ 未在跑（%s pulse up）' "$TEAM_CLI" ;;
  esac
  return 0
}

# 解析出的窗口自己的状态（up/down 的建窗决策只看它；旧名窗口走 team_pulse_legacy_window）
team_pulse_window_state() { # running | idle | absent
  local w; w="$(team_pulse_window)"
  team_tmux_has_window "$TEAM_SESSION" "$w" || { printf 'absent'; return 0; }
  if team_pane_busy "$TEAM_SESSION:$w"; then printf 'running'; else printf 'idle'; fi
}

# 窗口的两个形态（D26 §7）：console = 渲染器进程持有 tick（`team monitor` → panel.js）；
# headless = 同一窗口重建的无界面循环（`team monitor --headless` → watch 循环）。
# 从 pane 的进程命令行判，不依赖新写的状态文件（控制台不许写 patrol state）。
team_pulse_shape() { # console | headless | unknown
  local w pane args
  w="$(team_pulse_backend_window)"
  team_tmux_has_window "$TEAM_SESSION" "$w" || { printf 'unknown'; return 0; }
  pane="$(team_tmux list-panes -t "$TEAM_SESSION:$w" -F '#{pane_pid}' 2>/dev/null | head -1)"
  case "${pane:-}" in ''|*[!0-9]*) printf 'unknown'; return 0 ;; esac
  args="$(ps -o args= -p "$pane" 2>/dev/null || true)"
  case "$args" in
    *panel.js*) printf 'console' ;;
    *"monitor --headless"*|*"team watch"*) printf 'headless' ;;
    *) printf 'unknown' ;;
  esac
}

# 巡检窗口（console / headless 两种形态）里跑的完整命令（M40）：先清掉继承的 TEAM_* 身份、
# 写入**按目录推导的**身份，再 cd 到主工作树 —— 「在哪个目录里启动，长驻进程就属于哪个项目」。
# 事故②（cwd=other_project 却渲染 this-project 看板）的修复点就在这里；`pulse --print` 打印的也是这条。
team_pulse_window_cmd() { # [--headless]
  local mode="${1:-}" cli="$TEAM_SKILL_DIR/scripts/team" _pw_pre=""
  _pw_pre="$(team_identity_env_prefix "$TEAM_MAIN_ROOT")" || return 1
  printf '%scd %s && exec bash %s monitor' \
    "$_pw_pre" "$(team_squote "$TEAM_MAIN_ROOT")" "$(team_squote "$cli")"
  [ "$mode" = "--headless" ] && printf ' --headless'
  return 0
}

# tmux 后端（默认）：巡检就住在同一个 tmux session 的 `pulse` 窗口里。
# 好处：① 与开发环境同版本（tmux/ps/git/pi 都在原环境）；② 顺手就是个状态监视器（--ui 面板）；
#       ③ 少一层容器。代价：tmux server 死了它也死（但那时 PM 也死了，重建时一起起来）。
team_pulse_tmux_up() {
  team_require_cmd tmux "巡检需要 tmux（它就跑在同 session 的窗口里）"
  # 窗口里的进程就是面板：没有 JS 运行时时先拒绝，绝不建一个渲染不出来的窗口
  # （那样的窗口会被 pulse status 当成「在跑」，是 D19 明确要避免的假绿）
  team_require_js_runtime "team pulse up"
  team_tmux_ensure_session
  team_tmux set-option -t "$TEAM_SESSION" destroy-unattached off >/dev/null 2>&1 || true
  local w st lw shape; w="$(team_pulse_window)"; st="$(team_pulse_window_state)"
  if [ "$st" = "running" ]; then
    # 无界面形态（q 收起过）→ 同一窗口原地恢复控制台，不开第二个窗口。
    shape="$(team_pulse_shape)"
    if [ "$shape" = "headless" ]; then
      team_tmux respawn-window -k -t "$TEAM_SESSION:$w" -- bash -c "$(team_pulse_window_cmd)"
      sleep 1.5
      if [ "$(team_pulse_window_state)" = "running" ] && [ "$(team_pulse_shape)" = "console" ]; then
        team_ok "已把无界面巡检恢复成控制台（$TEAM_SESSION:$w）"
        return 0
      fi
      team_err "窗口重建后没看到控制台（形态 $(team_pulse_shape)）：tmux attach -t $TEAM_SESSION 看输出"
      return 1
    fi
    team_ok "巡检已在跑：$TEAM_SESSION:$w（面板：tmux attach -t $TEAM_SESSION）"; return 0
  fi
  # 别名期：旧名窗口还在跑 = 后端已存在（升级前的进程）——不开第二个巡检，只指迁移路径
  lw="$(team_pulse_legacy_window 2>/dev/null || true)"
  if [ -n "$lw" ]; then
    team_warn "旧窗口 $TEAM_SESSION:$lw 仍在跑 → $TEAM_CLI pulse restart 换成 $TEAM_SESSION:$w（up 不开第二个巡检）"
    return 0
  fi
  [ "$st" = "idle" ] && { team_warn "窗口 $w 停在空提示符：重开"; team_tmux kill-window -t "$TEAM_SESSION:$w" 2>/dev/null || true; }
  team_tmux new-window -t "$TEAM_SESSION" -n "$w" -d -- bash -c "$(team_pulse_window_cmd)"
  sleep 1.5
  st="$(team_pulse_window_state)"
  if [ "$st" = "running" ]; then
    team_ok "巡检已在 $TEAM_SESSION:$w 跑（每 ${TEAM_PULSE_INTERVAL}s 一屏；logs: $TEAM_CLI pulse logs）"
  else
    team_err "窗口起来了但没在跑（$st）：tmux attach -t $TEAM_SESSION 看输出"
    return 1
  fi
}

team_pulse_tmux_down() {
  local w found=0; w="$(team_pulse_window)"
  if team_tmux_has_window "$TEAM_SESSION" "$w"; then
    team_tmux kill-window -t "$TEAM_SESSION:$w" 2>/dev/null && { team_ok "已关掉巡检窗口：$TEAM_SESSION:$w"; found=1; } || team_warn "关窗口失败"
  fi
  # 别名期：结束巡检 = 两个名字都结束（旧窗口里可能是升级前的进程）
  if [ "$w" != "watchdog" ] && team_tmux_has_window "$TEAM_SESSION" watchdog; then
    team_tmux kill-window -t "$TEAM_SESSION:watchdog" 2>/dev/null && { team_ok "已关掉旧名巡检窗口：$TEAM_SESSION:watchdog"; found=1; } || team_warn "关旧名窗口失败"
  fi
  [ "$found" = "0" ] && team_dim "没有巡检窗口（$TEAM_SESSION:$w）"
  return 0
}

team_pulse_tmux_logs() { # 打印面板最近若干行（pane 快照；旧名窗口也是后端，迁移前照样能看）
  local w; w="$(team_pulse_backend_window)"
  team_tmux_has_window "$TEAM_SESSION" "$w" || { team_err "没有巡检窗口（$TEAM_SESSION:$w）；$TEAM_CLI pulse up 起一个"; return 1; }
  team_tmux capture-pane -p -t "$TEAM_SESSION:$w" -S -60 2>/dev/null | sed '/^$/d' | tail -60
}

# `q` 收起控制台：同一个窗口原地 respawn 成无界面循环。窗口在、形态是 console 才动手。
team_pulse_tmux_collapse() {
  team_require_cmd tmux "收起面板需要 tmux（窗口就在这里）"
  local w shape; w="$(team_pulse_window)"
  if ! team_tmux_has_window "$TEAM_SESSION" "$w"; then
    team_err "没有巡检窗口（$TEAM_SESSION:$w）：$TEAM_CLI pulse up 起一个"
    return 1
  fi
  shape="$(team_pulse_shape)"
  if [ "$shape" != "console" ]; then
    team_dim "巡检窗口已经是无界面形态（$shape）：不需要收起"
    return 0
  fi
  team_tmux respawn-window -k -t "$TEAM_SESSION:$w" -- bash -c "$(team_pulse_window_cmd --headless)"
  team_ok "已收起控制台：$TEAM_SESSION:$w 改为无界面巡检（tick 继续，$TEAM_CLI pulse up 恢复）"
}

team_cmd_pulse() {
  local sub="status" print_only=0
  while [ $# -gt 0 ]; do
    case "$1" in
      up|down|restart|status|logs|collapse) sub="$1"; shift ;;
      --print) print_only=1; shift ;;     # 打印它会做什么（不执行）
      --container) team_usage_die "pulse: 容器后端已移除（v1.12.0）——巡检就是同 session 的 pulse 窗口；用 team pulse up" ;;
      -*) team_usage_die "pulse: 未知参数 $1" ;;
      *) team_usage_die "pulse: 多余参数 $1" ;;
    esac
  done
  team_require_docs

  if [ "$print_only" = "1" ]; then
    printf 'tmux 窗口：%s:%s\n' "$TEAM_SESSION" "$(team_pulse_window)"
    printf '窗口命令：%s\n' "$(team_pulse_window_cmd)"
    local ivnote="（TEAM_PULSE_INTERVAL）"
    case " ${TEAM_PULSE_LEGACY_USED:-} " in *" TEAM_WATCH_INTERVAL "*) ivnote="（来源：TEAM_WATCH_INTERVAL，别名期兜底）" ;; esac
    printf '巡检周期：%ss%s\n' "$TEAM_PULSE_INTERVAL" "$ivnote"
    return 0
  fi
  case "$sub" in
    up)      team_pulse_tmux_up ;;
    down)    team_pulse_tmux_down ;;
    restart) team_pulse_tmux_down >/dev/null 2>&1 || true; team_pulse_tmux_up ;;
    collapse) team_pulse_tmux_collapse ;;
    logs)    team_pulse_tmux_logs ;;
    status)  team_cmd_pulse_status ;;
  esac
  return $?
}

# 旧命令名（别名期保留到 v2.0.0）：stdout 第一行印弃用提示，然后把活原样交给 pulse 实现。
# 内部调用者（bootstrap 等）直接调 team_cmd_pulse / team_pulse_tmux_*，不经过这里，所以不会印这行。
team_watchdog_deprecated() { printf '[deprecated] team watchdog 已改名 team pulse（别名保留到 v2.0.0）\n'; }
team_cmd_watchdog()           { team_watchdog_deprecated; team_cmd_pulse "$@"; }
team_cmd_watchdog_status()    { team_watchdog_deprecated; team_cmd_pulse_status "$@"; }
team_cmd_install_watchdog()   { team_watchdog_deprecated; team_cmd_pulse up "$@"; }
team_cmd_uninstall_watchdog() { team_watchdog_deprecated; team_cmd_pulse down "$@"; }

team_cmd_pulse_status() {
  team_hdr "teamsmith pulse · $TEAM_PROJECT"
  local w tst lw
  w="$(team_pulse_window)"; tst="$(team_pulse_window_state)"
  lw="$(team_pulse_legacy_window 2>/dev/null || true)"
  case "$tst" in
    running)
      local shape; shape="$(team_pulse_shape)"
      case "$shape" in
        console)  team_ok "  巡检              tmux 窗口 $TEAM_SESSION:$w 在跑（控制台）" ;;
        headless) team_ok "  巡检              tmux 窗口 $TEAM_SESSION:$w 在跑（无界面 tick；$TEAM_CLI pulse up 恢复控制台）" ;;
        *)        team_ok "  巡检              tmux 窗口 $TEAM_SESSION:$w 在跑（形态判不出）" ;;
      esac ;;
    idle)    team_warn "  巡检              窗口 $w 停在空提示符 → $TEAM_CLI pulse up" ;;
    *)       if [ -n "$lw" ]; then
               team_warn "  巡检              旧窗口 $TEAM_SESSION:$lw 仍在跑 → $TEAM_CLI pulse restart 换成 $TEAM_SESSION:$w"
             else
               team_dim "  巡检              未起 → $TEAM_CLI pulse up"
             fi ;;
  esac
  printf '  后端              tmux（同 session 的窗口 —— 只有一个后端，无容器依赖）\n'
  printf '  日志              %s pulse logs ／ tmux attach -t %s\n' "$TEAM_CLI" "$TEAM_SESSION"
  printf '  巡检周期          %ss（建议 300~3600；不是心跳保活，是定时看看有没有活儿）%s\n' "$TEAM_PULSE_INTERVAL" "$(team_pulse_legacy_suffix)"
  if [ -n "${TEAM_PULSE_LEGACY_USED:-}" ]; then
    printf '  旧变量            别名期兜底生效中：%s（v2.0.0 前请改名 TEAM_PULSE_*）\n' "$TEAM_PULSE_LEGACY_USED"
  fi
  # M9.8：唤醒理由必须由磁盘上的代码算出 —— 窗口里的进程比磁盘上的 lib 旧时明说（现场：唤醒
  # 「待复验 6」而 digest 清单是空的，根因就是窗口里跑着前一天起来的进程）。
  local snap; snap="$(team_watch_snapshot_line "$(team_watch_process_start_epoch "$TEAM_SESSION:$(team_pulse_backend_window)")")"
  if [ -n "$snap" ]; then printf '  代码快照          %s\n' "$snap"
  else printf '  代码快照          判不出（窗口不在，或 ps/tmux 不可用）\n'; fi
  printf '  tmux 重建         %s\n' "$([ "$TEAM_PULSE_REBUILD_TMUX" = "1" ] && echo '允许（TEAM_PULSE_REBUILD_TMUX=1）' || echo '不接管（session/窗口没了只告警）')"
  local pm; pm="$(team_pm_state)"
  case "$pm" in
    running:*) team_ok "  PM              在运行（${pm#running:}$(team_pm_proof_suffix)）" ;;
    starting:*) team_info "  PM              正在启动（${pm#starting:}；证据：$(team_pm_evidence "$pm")）：不重复拉起，等它起来" ;;
    idle:*)    team_warn "  PM              未在跑（空提示符）；有待办时 pulse 会拉起它（$TEAM_CLI up 手动）" ;;
    unknown:*) team_warn "  PM              窗口里不是 PM（${pm#unknown:}，cwd=$(team_pane_cwd "$(team_pm_target)" 2>/dev/null || echo '?')）：**不算存活**；$TEAM_CLI up 会替换它" ;;
    foreign:*) team_warn "  PM              窗口被**不属于本项目**的进程占用（cwd=$(team_pane_cwd "$(team_pm_target)" 2>/dev/null || echo '?')）：不覆盖" ;;
    *)         team_warn "  PM              窗口缺失（有待办时：$TEAM_CLI up，或设 TEAM_PULSE_REBUILD_TMUX=1）" ;;
  esac
  local pend; pend="$(team_pending_text "$(team_panel_pending_counts_fast || true)")"
  if [ -n "$pend" ]; then
    # 同一拍里 PM 行与待办行必须一致：suffix 由那**一次** team_pm_state 读取决定（M7.2）
    printf '  待办              %s%s\n' "$pend" "$(team_pm_pending_suffix "$pm")"
  else
    printf '  待办              %s\n' "无（不叫醒 PM）"
  fi
  printf '  %s\n' "$(team_capacity_line)"
  printf '\n  职责：定时看看有没有活儿 + 容量留痕；不管 tmux 布局、不管 agent（agent 归 PM 管）\n'
  if team_in_standby; then
    printf '  待命              on（原因：%s）—— 不叫醒 PM；累积的待办仍记在 watchdog.log\n' "$(team_standby_reason || echo -)"
  fi
  return 0
}

team_cmd_standby() {
  local action="status" reason="-"
  while [ $# -gt 0 ]; do
    case "$1" in
      on|off|status|migrate) action="$1"; shift ;;
      --reason) reason="${2:?}"; shift 2 ;;
      -*) team_usage_die "standby: 未知参数 $1" ;;
      *) team_usage_die "standby: 多余参数 $1" ;;
    esac
  done
  case "$action" in
    on)
      # 写失败就停住：一个报错的 `standby on` 之后团队到底是不是待命，不能靠猜。
      team_standby_on "$reason" || team_die "待命没有写进去（上面是权威层的原因）；状态未变，修好后重跑"
      team_wlog "standby on（原因：$reason）"
      team_ok "已进入待命：pulse 不会再叫醒 PM（原因：$reason）"
      team_dim "  待办不会丢：积压会记进 ${TEAM_STATE_DIR#"$TEAM_MAIN_ROOT"/}/watchdog.log；恢复用 $TEAM_CLI standby off"
      ;;
    off)
      team_standby_off || team_die "待命没有关掉（上面是权威层的原因）；状态未变，修好后重跑"
      team_wlog "standby off"
      team_ok "已退出待命：下个巡检周期起，有待办就会叫醒/拉起 PM"
      ;;
    migrate)
      # 旧 state/standby 一次性并入统一状态（保留原因/时间，不加代次）；重复跑不变。
      team_standby_migrate || team_die "待命迁移失败（上面是权威层的原因）；统一状态未有改动"
      ;;
    *)
      team_standby_status || team_die "读不到待命状态（上面是权威层的原因）"
      local pend; pend="$(team_pending_text "$(team_panel_pending_counts_fast || true)")"
      printf '待办：%s\n' "${pend:-无}"
      ;;
  esac
  return 0
}
