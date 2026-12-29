#!/usr/bin/env bash
# teamsmith · init / doctor / help

team_help() { # 兼容入口：`team help` 的三级路由在 scripts/lib/cmd-help.sh（唯一渲染器）
  team_help_route 0 help "$@"
}

# ---------------------------------------------------------------- init
# ── 受管段扫描：这条规则的唯一实现（change instruction-context-slimming · decision 3b）─────
# 受管段 = 一对「围栏外、独占整行、逐字节等于标记」的行，两者之间的内容由 init 替换；文件里其它
# 每个字节都归项目自己。这里刻意不写第二个猜测式实现：写入器与 doctor 的迁移提示都读这一份结果。
#
# 扫描结果（全局，调用后立刻用）：
#   MS_LINES[i] 第 i 行的内容（只去掉行终止符；CRLF 的 CR 属于终止符，不在内容里）
#   MS_TERM[i]  该行自己的终止符：$'\n' / $'\r\n' / ''（文件末行没有换行）
#   内容 + 自己的终止符 = 原字节，所以重写时逐字节还原，不做任何行尾归一化
#   MS_IDX[] / MS_KIND[]  候选行：行下标 + curBegin|curEnd|legBegin|legEnd
#   MS_FENCE_OPEN 1 = 文件结束在一个未闭合的代码围栏里（往那里追加会落进围栏、而且每次重跑都再追加一次）
#
# 围栏口径与已接受的 key-replies 解析器同一条窄词法规则（不是 Markdown 解析器）：围栏行长 ≤3 个
# 前导空格 + 至少三个反引号或波浪号开启，只由同字符、长度不小于开启串、其后只有空白的行关闭；
# 反引号围栏的 info string 里再出现反引号则不算围栏。未闭合的围栏一直延续到文件末尾。
MS_FENCE_OPEN_RE='^ {0,3}(`{3,}|~{3,})(.*)$'
team_marker_scan() { # <file> <begin> <end> [<legacy-begin> <legacy-end>]
  local f="$1" b="$2" e="$3" lb="${4:-}" le="${5:-}"
  local -a raw=(); local c fc info op i n lastnl=1 tail_close_fence_re
  MS_LINES=(); MS_TERM=(); MS_IDX=(); MS_KIND=(); MS_FENCE_OPEN=0
  mapfile -t raw < "$f"
  n=${#raw[@]}
  [ "$n" -gt 0 ] || return 0
  [ "$(tail -c 1 "$f" | wc -l)" -eq 1 ] || lastnl=0
  fc=""
  for ((i = 0; i < n; i++)); do
    c="${raw[i]%$'\r'}"
    MS_LINES[i]="$c"
    if [ "$i" -eq $((n - 1)) ] && [ "$lastnl" = "0" ]; then
      MS_TERM[i]=""
    elif [ "${raw[i]}" != "$c" ]; then
      MS_TERM[i]=$'\r\n'
    else
      MS_TERM[i]=$'\n'
    fi
    if [ -z "$fc" ]; then
      if [[ $c =~ $MS_FENCE_OPEN_RE ]]; then
        op="${BASH_REMATCH[1]}"; info="${BASH_REMATCH[2]}"
        # 反引号围栏的 info string 里带反引号 → 不是围栏（CommonMark），按普通内容继续
        if ! { [ "${op:0:1}" = '`' ] && [[ $info == *'`'* ]]; }; then
          fc="${op:0:1}"; tail_close_fence_re="^ {0,3}${fc}{${#op},}[[:space:]]*$"
          continue
        fi
      fi
      case "$c" in
        "$b") MS_IDX+=("$i"); MS_KIND+=(curBegin) ;;
        "$e") MS_IDX+=("$i"); MS_KIND+=(curEnd) ;;
        *)
          if [ -n "$lb" ] && [ "$c" = "$lb" ]; then MS_IDX+=("$i"); MS_KIND+=(legBegin)
          elif [ -n "$le" ] && [ "$c" = "$le" ]; then MS_IDX+=("$i"); MS_KIND+=(legEnd)
          fi ;;
      esac
    elif [[ $c =~ $tail_close_fence_re ]]; then
      fc=""
    fi
  done
  # 只有「文件结束在围栏里」才影响决定：已闭合的围栏里那对示例行是普通内容
  [ -n "$fc" ] && MS_FENCE_OPEN=1
  return 0
}

# 只回答一件事：文件里有没有「可迁移的旧标记候选行」（给 doctor 的迁移提示用）。
# 漂在正文、缩进、或被围栏圈起来的旧标记示例不是候选 —— 提示只该指向 init 真会改的那两行。
team_legacy_marker_candidates() { # <file> <legacy-begin> <legacy-end> → 候选行数
  local f="$1"
  [ -f "$f" ] && [ -s "$f" ] || { printf '0'; return 0; }
  team_marker_scan "$f" '<!-- teamsmith:begin -->' '<!-- teamsmith:end -->' "$2" "$3"
  local i cnt=0
  for i in "${MS_KIND[@]}"; do
    case "$i" in legBegin|legEnd) cnt=$((cnt + 1)) ;; esac
  done
  printf '%s' "$cnt"
}

team_write_section() { # <file> <begin-marker> <end-marker> <content-file> [<legacy-begin> <legacy-end>]
  local target="$1" begin="$2" end="$3" content="$4" lb="${5:-}" le="${6:-}"
  local cb=0 ce=0 lbb=0 lee=0 bi=-1 ei=-1 lbi=-1 lei=-1 reason="" i
  local dest tdir tmp parent_phys target_existed=0 um newmode ws_action="" out="" add="" bodyterm=$'\n' aterm=$'\n' legacy=0 k m
  local -a body=()
  mkdir -p "$(dirname -- "$target")" || { team_err "AGENTS 受管段：无法创建目录 $(dirname -- "$target")"; return 1; }
  if [ -d "$target" ]; then team_err "AGENTS 受管段：目标 $target 是目录而非文件"; return 1; fi
  if [ -L "$target" ] && [ ! -e "$target" ]; then
    team_err "AGENTS 受管段：目标 $target 是断链符号链接（不代为指向其它位置创建）"; return 1
  fi
  # 不在写入成功前先创建空目标：目标原先不存在时保持不存在直到同目录临时文件完整写好再 mv 发布
  if [ -e "$target" ]; then
    target_existed=1
    dest="$(realpath -e -- "$target" 2>/dev/null)" || { team_err "AGENTS 受管段：无法解析目标真实路径 $target"; return 1; }
    team_marker_scan "$target" "$begin" "$end" "$lb" "$le" || { team_err "AGENTS 受管段：读取目标标记失败（未改动）$target"; return 1; }
  else
    target_existed=0
    parent_phys="$(realpath -e -- "$(dirname -- "$target")" 2>/dev/null)" || { team_err "AGENTS 受管段：无法解析目标父目录 $target"; return 1; }
    dest="$parent_phys/$(basename -- "$target")"
    MS_LINES=(); MS_TERM=(); MS_IDX=(); MS_KIND=(); MS_FENCE_OPEN=0
  fi
  tdir="$(dirname -- "$dest")"
  for i in "${!MS_KIND[@]}"; do
    case "${MS_KIND[i]}" in
      curBegin) cb=$((cb + 1)); bi=${MS_IDX[i]} ;;
      curEnd)   ce=$((ce + 1)); ei=${MS_IDX[i]} ;;
      legBegin) lbb=$((lbb + 1)); lbi=${MS_IDX[i]} ;;
      legEnd)   lee=$((lee + 1)); lei=${MS_IDX[i]} ;;
    esac
  done
  if [ "${MS_TERM[0]:-}" = $'\r\n' ]; then aterm=$'\r\n'; fi

  if [ "$((cb + ce + lbb + lee))" -eq 0 ]; then
    if [ "$MS_FENCE_OPEN" = "1" ]; then
      team_err "AGENTS 受管段：$target 的标记形状无法确定，文件未改动"
      team_dim "  原因：文件结束在一个未闭合的代码围栏里（追加的协议段会落进围栏、且每次重跑都会再追加一块）；先补上围栏的结束行" >&2
      return 1
    fi
    mapfile -t body < "$content" || { team_err "AGENTS 受管段：内容文件读取失败（原文件未改动）：$content"; return 1; }
    [ ! -s "$target" ] || add="$aterm"
    add+="$begin$aterm"
    for k in "${!body[@]}"; do
      if [ "${body[k]}" = "$begin" ] || [ "${body[k]}" = "$end" ]; then continue; fi
      add+="${body[k]}$aterm"
    done
    add+="$end$aterm"
    ws_action=append
  else
    # 形状判定：先数完全部候选再决定，绝不「取第一对」
    if { [ "$cb" -gt 0 ] || [ "$ce" -gt 0 ]; } && { [ "$lbb" -gt 0 ] || [ "$lee" -gt 0 ]; }; then
      reason="新旧标记混用（当前 $((cb + ce)) 行、旧名 $((lbb + lee)) 行）——无法判断哪一对是受管段"
    elif [ "$cb" -gt 1 ] || [ "$ce" -gt 1 ]; then
      reason="有多对受管标记（开始 $cb 行、结束 $ce 行）"
    elif [ "$cb" -eq 1 ] && [ "$ce" -eq 0 ]; then
      reason="有开始标记没有结束标记（开始标记在第 $((bi + 1)) 行）"
    elif [ "$ce" -eq 1 ] && [ "$cb" -eq 0 ]; then
      reason="有结束标记没有开始标记（结束标记在第 $((ei + 1)) 行）"
    elif [ "$cb" -eq 1 ] && [ "$ce" -eq 1 ] && [ "$bi" -ge "$ei" ]; then
      reason="结束标记在开始标记之前（第 $((ei + 1)) 行 / 第 $((bi + 1)) 行）"
    elif [ "$lbb" -gt 1 ] || [ "$lee" -gt 1 ]; then
      reason="有多对旧名标记（开始 $lbb 行、结束 $lee 行）"
    elif [ "$lbb" -eq 1 ] && [ "$lee" -eq 0 ]; then
      reason="有旧名开始标记没有结束标记（旧名开始标记在第 $((lbi + 1)) 行）"
    elif [ "$lee" -eq 1 ] && [ "$lbb" -eq 0 ]; then
      reason="有旧名结束标记没有开始标记（旧名结束标记在第 $((lei + 1)) 行）"
    elif [ "$((lbb + lee))" -gt 0 ] && [ "$lbi" -ge "$lei" ]; then
      reason="旧名结束标记在开始标记之前（第 $((lei + 1)) 行 / 第 $((lbi + 1)) 行）"
    fi
    if [ -n "$reason" ]; then
      team_err "AGENTS 受管段：$target 的标记形状无法确定，文件未改动"
      team_dim "  原因：$reason；请手工改成恰好一对围栏外独占行的标记，再跑同一条命令" >&2
      return 1
    fi
    if [ "$cb" -eq 0 ]; then bi="$lbi"; ei="$lei"; fi
    [ "$cb" -eq 0 ] && legacy=1
    bodyterm="${MS_TERM[bi]:-$'\n'}"
    mapfile -t body < "$content" || { team_err "AGENTS 受管段：内容文件读取失败（目标未更新）：$content"; return 1; }
    m=${#MS_LINES[@]}
    for ((k = 0; k < bi; k++)); do out+="${MS_LINES[k]}${MS_TERM[k]}"; done
    if [ "$legacy" = "1" ]; then out+="$begin${MS_TERM[bi]}"; else out+="${MS_LINES[bi]}${MS_TERM[bi]}"; fi
    for k in "${!body[@]}"; do
      if [ "${body[k]}" = "$begin" ] || [ "${body[k]}" = "$end" ]; then continue; fi
      out+="${body[k]}$bodyterm"
    done
    if [ "$legacy" = "1" ]; then out+="$end${MS_TERM[ei]}"; else out+="${MS_LINES[ei]}${MS_TERM[ei]}"; fi
    for ((k = ei + 1; k < m; k++)); do out+="${MS_LINES[k]}${MS_TERM[k]}"; done
    ws_action=replace
  fi

  # 两路共用：同目录 mktemp 独占临时文件（绝不借用/覆盖/删除用户已有的 *.tmp 或其链接目标）；
  # 内存拼好后单次 printf 写入并核返回值；全部成功后才 mv 到 dest（符号链接的落点，保留链接与权限）。
  tmp="$(mktemp "${tdir}/.teamsmith-agents.XXXXXX")" || { team_err "AGENTS 受管段：无法在本目录创建独占临时文件 $tdir"; return 1; }
  if [ "$ws_action" = append ]; then
    if [ "$target_existed" = 1 ]; then
      if ! cat -- "$target" > "$tmp" 2>/dev/null; then
        rm -f -- "$tmp" 2>/dev/null || team_warn "AGENTS 受管段：临时文件清理失败 $tmp"
        team_err "AGENTS 受管段：原文件复制到临时文件失败（原文件未改动）$dest"
        return 1
      fi
    fi
    if ! printf '%s' "$add" >> "$tmp" 2>/dev/null; then
      rm -f -- "$tmp" 2>/dev/null || team_warn "AGENTS 受管段：临时文件清理失败 $tmp"
      team_err "AGENTS 受管段：追加写入失败（原文件未改动）$dest"
      return 1
    fi
  else
    if ! printf '%s' "$out" > "$tmp" 2>/dev/null; then
      rm -f -- "$tmp" 2>/dev/null || team_warn "AGENTS 受管段：临时文件清理失败 $tmp"
      team_err "AGENTS 受管段：临时文件写入失败（目标未更新）$dest"
      return 1
    fi
  fi
  if [ "$target_existed" = 1 ]; then
    if ! chmod --reference="$target" "$tmp" 2>/dev/null; then
      rm -f -- "$tmp" 2>/dev/null || team_warn "AGENTS 受管段：临时文件清理失败 $tmp"
      team_err "AGENTS 受管段：保留原权限失败（原文件未改动）$dest"
      return 1
    fi
  else
    # 新建文件按正常重定向创建权限（0666 & ~umask）而非 mktemp 的 0600
    um="$(umask)"
    newmode="$(printf '%04o' "$(( 0666 & ~um ))")"
    if ! chmod "$newmode" "$tmp" 2>/dev/null; then
      rm -f -- "$tmp" 2>/dev/null || team_warn "AGENTS 受管段：临时文件清理失败 $tmp"
      team_err "AGENTS 受管段：设置新文件权限失败 $dest"
      return 1
    fi
  fi
  if ! mv -- "$tmp" "$dest"; then
    rm -f -- "$tmp" 2>/dev/null || team_warn "AGENTS 受管段：临时文件清理失败 $tmp"
    team_err "AGENTS 受管段：替换目标失败（目标未更新）$dest"
    return 1
  fi
  if [ "$ws_action" = append ]; then
    team_ok "append $target（团队协议段落）"
    return 0
  fi
  [ "$legacy" = "1" ] && team_dim "  旧名标记已迁移为 teamsmith 标记"
  team_ok "update $target（协议段落已刷新）"
  return 0
}

team_gitignore_add() { # <entry> ...
  local f="$TEAM_MAIN_ROOT/.gitignore" e added=0
  touch "$f" || { team_err "gitignore: 无法写 $f"; return 1; }
  if ! grep -q '^# teamsmith' "$f"; then
    printf '\n# teamsmith\n' >> "$f" || { team_err "gitignore: 写入失败 $f"; return 1; }
  fi
  for e in "$@"; do
    grep -qxF "$e" "$f" && continue
    printf '%s\n' "$e" >> "$f" || { team_err "gitignore: 写入失败 $f"; return 1; }
    added=$((added + 1))
  done
  [ "$added" -gt 0 ] && team_ok "update .gitignore（$added 条）" || team_dim "skip  .gitignore"
  return 0
}

team_detect_gates() {
  [ -n "$TEAM_GATES" ] && { printf '%s' "$TEAM_GATES"; return; }
  local pm="-"
  [ -f "$TEAM_MAIN_ROOT/pnpm-lock.yaml" ] && pm="pnpm"
  [ -f "$TEAM_MAIN_ROOT/yarn.lock" ] && pm="yarn"
  [ -f "$TEAM_MAIN_ROOT/bun.lockb" ] && pm="bun"
  [ -f "$TEAM_MAIN_ROOT/package-lock.json" ] && pm="npm"
  if [ -f "$TEAM_MAIN_ROOT/package.json" ]; then
    if grep -q '"verify"[[:space:]]*:' "$TEAM_MAIN_ROOT/package.json"; then
      case "$pm" in pnpm) printf 'pnpm verify' ;; yarn) printf 'yarn verify' ;; bun) printf 'bun run verify' ;; *) printf 'npm run verify' ;; esac
      return
    fi
    if grep -q '"test"[[:space:]]*:' "$TEAM_MAIN_ROOT/package.json"; then
      case "$pm" in pnpm) printf 'pnpm test' ;; yarn) printf 'yarn test' ;; bun) printf 'bun test' ;; *) printf 'npm test' ;; esac
      return
    fi
  fi
  printf ''
}

team_detect_vcs() {
  local url; url="$(team_git remote get-url origin 2>/dev/null || true)"
  case "$url" in
    *github.com*) printf 'github' ;;
    *gitlab*)     printf 'gitlab' ;;
    *)            printf 'local' ;;
  esac
}

# ---------------------------------------------------------------- 模型策略（P235 · S3）
# 退休的席位/全局默认模型键：只要文件里还有真赋值行（注释里提不算），init/bootstrap 就停下并
# 指向唯一升级事务 —— 这不是「零变化重入」，而是未完成迁移的项目。
team_config_legacy_model_keys() { # <file> → 每行一个仍在文件里的退休键；没有则空
  local f="${1:-}" k
  [ -n "$f" ] && [ -f "$f" ] || return 0
  for k in TEAM_DEFAULT_MODEL TEAM_AGENT_MODELS; do
    grep -vE '^[[:space:]]*#' "$f" 2>/dev/null \
      | grep -Eq "(^|[^A-Za-z0-9_])$k([[:space:]]*=|[[:space:]])" && printf '%s\n' "$k"
  done
  return 0
}

# Discovery stays in team_load_config. For a selected file that cannot be read, its initial
# fingerprint read already stops the CLI and names the path, before sourcing anything.
team_init_config_paths_check() { # <cmd> <init target>
  local cmd="$1" target="$2" selected="${TEAM_CONFIG_FILE:-}" discovered="${TEAM_CONFIG:-}"
  # With no discovery result no config was sourced, so this is still the caller's selection.
  if [ -z "$discovered" ] && [ -n "$selected" ]; then
    team_err "$cmd: 所选配置不可用：$selected"
    return 4
  fi
  # Bootstrap with a discovered config will not use the init target.
  if [ "$cmd" = bootstrap ] && [ -n "$discovered" ]; then return 0; fi
  if [ -e "$target" ] || [ -L "$target" ]; then
    if [ ! -f "$target" ] || [ ! -r "$target" ]; then
      team_err "$cmd: 项目配置不可用，请检查：$target"
      return 4
    fi
    if [ "$cmd" = bootstrap ]; then
      team_err "bootstrap: 未找到项目配置，但主工作目录已有配置：$target"
      team_dim "  请在主工作目录运行，或用 --config $(printf '%q' "$target") 指定该配置。" >&2
      return 4
    fi
  fi
  return 0
}

team_init_retired_model_flag() { # <cmd> <flag> <existing config or init target>
  local cmd="$1" flag="$2" cfg="$3" legacy_keys
  team_err "$cmd: $flag 已退休：项目不再有席位或全局模型设置"
  if [ ! -f "$cfg" ]; then
    team_dim "  新项目：运行 $TEAM_CLI $cmd，使用 Pi 用户设置中保存的默认模型；也可用 --task-models 或 --pm-model 覆盖。" >&2
  else
    legacy_keys="$(team_config_legacy_model_keys "$cfg")"
    if [ -n "$legacy_keys" ]; then
      team_dim "  已有项目升级：$TEAM_CLI config upgrade-models --task-models '<完整映射>' --pm-model '<独立模型>' --dry-run" >&2
    else
      team_dim "  已有项目：$TEAM_CLI config set-task-model <category> <model>，或 $TEAM_CLI config set TEAM_PM_MODEL '<独立模型>' --yes。" >&2
    fi
  fi
}

team_init_missing_model_text() { # <cmd> <resolved task map> <resolved PM> <first run 0|1>
  local cmd="$1" in_map="$2" in_pm="$3" first_run="$4" missing flags
  if [ -z "$in_map" ] && [ -z "$in_pm" ]; then
    missing='任务类型模型和 PM 模型'; flags='--task-models 和 --pm-model'
  elif [ -z "$in_map" ]; then
    missing='任务类型模型'; flags='--task-models'
  else
    missing='PM 模型'; flags='--pm-model'
  fi
  if [ "$first_run" = 1 ]; then
    printf '%s: 缺少%s。无法从 Pi 用户设置取得可用的默认模型。请在 Pi 保存默认模型，或给 %s %s 加上 %s。\n' \
      "$cmd" "$missing" "$TEAM_CLI" "$cmd" "$flags"
  else
    printf '%s: 缺少%s。请给 %s %s 加上 %s。\n' "$cmd" "$missing" "$TEAM_CLI" "$cmd" "$flags"
  fi
}

team_init_saved_model_candidates() {
  local runner
  runner="$(team_js_runner)"
  [ -n "$runner" ] || return 0 # No JS runner means there is no saved default available to this command.
  # An unavailable runner cannot supply a default either; keep its diagnostics out of the plan.
  "$runner" "$TEAM_SKILL_DIR/scripts/pi-saved-model.mjs" 2>/dev/null
}

# Output two model lines. Status 5 carries a partial first-run result for the read-only preview.
team_init_model_policy_resolve() { # <cfg> <task map> <PM> <map set 0|1> <PM set 0|1> <cmd> <first run 0|1>
  local cfg="$1" in_map="$2" in_pm="$3" map_set="$4" pm_set="$5" cmd="$6" first_run="$7"
  local reason
  if [ "$map_set" = "1" ]; then
    if ! reason="$(team_config_validate_value TEAM_TASK_MODELS "$in_map")"; then
      team_err "$cmd: --task-models 不合法：$reason"
      team_dim "  形如 'routine=provider/light analysis=provider/strong verify=provider/strong'（类别 [a-z][a-z0-9-]*，模型 provider/model，第一个 / 分 provider）" >&2
      return 4
    fi
  fi
  if [ "$pm_set" = "1" ]; then
    if ! reason="$(team_config_validate_value TEAM_PM_MODEL "$in_pm")"; then
      team_err "$cmd: --pm-model 不合法：$reason"
      team_dim "  独立 PM 模型：provider/model（可选 :suffix），例如 provider/strong-model:high" >&2
      return 4
    fi
  fi

  if [ -f "$cfg" ]; then
    if [ "$map_set" = 0 ]; then
      if ! in_map="$(team_config_file_value "$cfg" TEAM_TASK_MODELS)" ||
         ! team_task_map_violation "$in_map" >/dev/null; then
        team_err "$cmd: $cfg 的任务类型模型缺失或不合法。请用 $TEAM_CLI config set TEAM_TASK_MODELS '<完整映射>' --yes 修正。"
        return 4
      fi
    fi
    if [ "$pm_set" = 0 ]; then
      if ! in_pm="$(team_config_file_value "$cfg" TEAM_PM_MODEL)" ||
         ! team_config_model_shape_ok "$in_pm"; then
        team_err "$cmd: $cfg 的 PM 模型缺失或不合法。请用 $TEAM_CLI config set TEAM_PM_MODEL '<独立模型>' --yes 修正。"
        return 4
      fi
    fi
  elif [ "$map_set" = 0 ] || [ "$pm_set" = 0 ]; then
    if [ "$first_run" = 0 ]; then
      team_err "$(team_init_missing_model_text "$cmd" "$in_map" "$in_pm" 0)"
      return 4
    fi
    local candidates model map
    if candidates="$(team_init_saved_model_candidates)"; then
      while IFS= read -r model; do
        [ -n "$model" ] || continue
        map="routine=$model analysis=$model verify=$model"
        if [ "$map_set" = 0 ] && ! team_config_validate_value TEAM_TASK_MODELS "$map" >/dev/null; then continue; fi
        if [ "$pm_set" = 0 ] && ! team_config_validate_value TEAM_PM_MODEL "$model" >/dev/null; then continue; fi
        if [ "$map_set" = 0 ]; then in_map="$map"; fi
        if [ "$pm_set" = 0 ]; then in_pm="$model"; fi
        break
      done <<< "$candidates"
    fi
  fi
  printf '%s\n%s\n' "$in_map" "$in_pm"
  if [ -z "$in_map" ] || [ -z "$in_pm" ]; then return 5; fi
  return 0
}

# PROTOCOL 是公开账本：命令路径从项目根解析，不记录运行 CLI 的绝对家目录。
# 源仓直接使用随仓库提交的技能；普通项目使用 init 随后安装的项目副本；跳过安装时只给明确占位。
team_init_protocol_skill_dir() { # <install-mode>
  case "$1" in
    --no-skills) printf '<skill-dir>\n'; return 0 ;;
  esac
  if [ -f "$TEAM_MAIN_ROOT/skills/teamsmith/SKILL.md" ] \
     && [ -f "$TEAM_MAIN_ROOT/skills/teamsmith/scripts/team" ]; then
    printf 'skills/teamsmith\n'
  else
    printf '.pi/skills/teamsmith\n'
  fi
}

team_init_starter_labels() (
  local dir="$1" target="$1/task-labels.tsv" source="$TEAM_SKILL_DIR/scripts/starter-task-labels.tsv" staged
  if ! staged="$(mktemp -- "$dir/.task-labels-init.XXXXXXXX")"; then
    team_err "init: cannot stage starter labels beside $target"
    return 1
  fi
  trap 'if [ -n "$staged" ]; then rm -- "$staged"; fi' EXIT
  if ! cp -- "$source" "$staged"; then
    team_err "init: cannot read starter labels from $source for $target"
    return 1
  fi
  if ! sync -- "$staged"; then
    team_err "init: cannot sync staged starter labels for $target"
    return 1
  fi
  if ! ln -T -- "$staged" "$target"; then
    team_err "init: cannot establish starter labels at $target; an existing catalog was not replaced"
    return 1
  fi
  if ! rm -- "$staged"; then
    team_err "init: cannot remove $staged; starter labels at $target may already be visible"
    return 1
  fi
  staged=""
  if ! sync -- "$dir"; then
    team_err "init: cannot confirm starter labels at $target; the file may already be visible"
    return 1
  fi
  team_ok "write starter labels $target"
)

# 首次两件发布：同一计划写临时 JSON 与带配对标识的 Bash，校验语法/模型/读回后，在目标目录 fd 锁内
# 先发布 JSON 再发布 Bash（硬链接 ln 不覆盖任何已有入口），两件之间的失败保留已发布 JSON 并停。
team_write_first_config_pair() { # <主 config.sh 目标> <wf> <tm> <pm> <session> <pmwin> <docs> <agents> <gates> <vcs>
  local target_sh="$1" wf="$2" tm="$3" pm="$4" p_session="$5" p_pmwin="$6" p_docs="$7" p_agents="$8" p_gates="$9" p_vcs="${10}"
  local tdir target_json tmpl tmp_sh tmp_j lk_fd="" rc=0 marker_line="$TEAM_WORKFLOW_MARKER"
  tdir="$(dirname -- "$target_sh")"; target_json="$tdir/config.json"
  # 在 mkdir、建临时文件或任何写入之前核主根与父目录符号链接归属（.pi / .pi/team 链向他库立即拒绝）
  team_config_write_parent_check "$target_sh" "$TEAM_MAIN_ROOT" || return 1
  team_config_write_parent_check "$target_json" "$TEAM_MAIN_ROOT" || return 1
  mkdir -p -- "$tdir" || { team_err "init: 建配置目录失败：$tdir"; return 1; }
  command -v flock >/dev/null 2>&1 || { team_err "init: 首次创建配置找不到 flock；请安装 util-linux 或把可执行的 flock 加入 PATH 后重试"; return 1; }
  # 只读打开目录 fd 加排他锁：不在目录内创建锁文件，也避免 bootstrap 嵌套 init 锁重入冲突
  if ! exec {lk_fd}<"$tdir"; then team_err "init: 打不开配置目录 $tdir；请检查目录访问权限后重试"; return 1; fi
  if ! flock -x "$lk_fd"; then team_err "init: flock 锁定配置目录 $tdir 失败；请检查 flock 是否可执行、目录权限及文件系统是否支持目录锁后重试"; exec {lk_fd}>&-; return 1; fi

  # 锁内重查初态：任何已有文件或链接（含断链）都不再是首次
  if [ -e "$target_sh" ] || [ -L "$target_sh" ] || [ -e "$target_json" ] || [ -L "$target_json" ]; then
    team_err "init: 配置目标已存在（并发首次或已有配置，不覆盖也不切换流程）：$target_sh / $target_json"
    flock -u "$lk_fd" 2>/dev/null || team_warn "init: 释放目录锁失败"
    exec {lk_fd}>&-
    return 4
  fi

  tmp_sh="$(mktemp "$tdir/.config.sh.tmp.XXXXXX")" || { team_err "init: 无法创建临时 Bash 配置"; exec {lk_fd}>&-; return 1; }
  tmp_j="$(mktemp "$tdir/.config.json.tmp.XXXXXX")" || { rm -f -- "$tmp_sh"; team_err "init: 无法创建临时 JSON 配置"; exec {lk_fd}>&-; return 1; }
  local project; project="$(basename "$TEAM_MAIN_ROOT")"
  # 渲染与校验全部在临时文件上完成（不触碰目标入口）
  tmpl="$(team_tmpl_dir)/config.sh.tmpl"
  if ! team_render "$tmpl" \
      "PROJECT=$project" "SESSION=$p_session" "PM_WINDOW=$p_pmwin" \
      "DOCS_DIR=$p_docs" "AGENTS=$p_agents" "GATES=$(team_escape_dq "$p_gates")" \
      "VCS=$p_vcs" "SKILL_DIR=$TEAM_SKILL_DIR" \
      "DETECTED_VCS=$(team_detect_vcs)" "TODAY=$(date +%F)" \
      "PAIR_MARKER_LINE=$marker_line" "REQUIRE_OPENSPEC=$([ "$wf" = brief ] && printf 0 || printf 1)" \
      "CONFIG_VERSION=$TEAM_CONFIG_SHAPE_CURRENT" > "$tmp_sh"; then
    team_err "init: 渲染临时 Bash 配置失败"
    rc=1
  elif ! team_config_set_in_file "$tmp_sh" TEAM_TASK_MODELS "$tm" || ! team_config_set_in_file "$tmp_sh" TEAM_PM_MODEL "$pm"; then
    team_err "init: 临时 Bash 配置模型策略写入失败"
    rc=1
  elif ! bash -n "$tmp_sh" 2>/dev/null; then
    team_err "init: 临时 Bash 配置语法校验失败（未发布任何文件）"
    rc=1
  elif ! printf '{"workflow":"%s"}\n' "$wf" > "$tmp_j"; then
    team_err "init: 写临时流程 JSON 失败"
    rc=1
  elif [ "$(team_workflow_json_read "$tmp_j" 2>/dev/null)" != "$wf" ]; then
    team_err "init: 临时流程 JSON 读回核对失败（未发布任何文件）"
    rc=1
  elif ! chmod 0644 "$tmp_sh" "$tmp_j" || ! sync "$tmp_sh" "$tmp_j"; then
    team_err "init: 临时配置文件同步或权限设置失败（未发布）"
    rc=1
  fi

  local json_linked=0 sh_linked=0
  if [ "$rc" -eq 0 ]; then
    # ln -T：目标若是已存在目录也直接失败，绝不把链接建进目录内
    if ! ln -T -- "$tmp_j" "$target_json"; then
      team_err "init: 首次 JSON 发布失败（并发占用、目录同名或权限问题），未发布 Bash：$target_json"
      rc=1
    else
      json_linked=1
      if ! sync "$tdir"; then
        team_err "init: JSON 已链接但首次目录同步失败（保留已发布 JSON，停止发布 Bash）：$tdir / $target_json"
        rc=1
      elif ! ln -T -- "$tmp_sh" "$target_sh"; then
        team_err "init: 流程 JSON 已发布但 Bash 发布失败（保留已发布 JSON 并停，不接手完成）：$target_json / $target_sh"
        rc=1
      else
        sh_linked=1
      fi
    fi
  fi
  # 只清理本次创建的临时名（已 ln 的目标保留），收尾目录同步失败也如实非零、不打成功
  if ! rm -f -- "$tmp_sh" "$tmp_j"; then
    team_err "init: 临时配置文件清理失败：$tmp_sh / $tmp_j"
    rc=1
  fi
  if [ "$json_linked" = 1 ] && ! sync "$tdir"; then
    team_err "init: 发布收尾目录同步失败（请核实已落盘文件后按已有项目处理，不假称完整成功）：$tdir"
    rc=1
  fi
  if ! flock -u "$lk_fd" 2>/dev/null; then team_err "init: 释放配置目录锁失败"; rc=1; fi
  if ! exec {lk_fd}>&-; then rc=1; fi
  if [ "$rc" -eq 0 ] && [ "$json_linked" = 1 ] && [ "$sh_linked" = 1 ]; then
    team_ok "write $target_json + $target_sh（流程 $wf）"
  fi
  return "$rc"
}

# 在 config 主目标同名锁内执行：先核加载时原落点与版本未变 → 渲染/写模型/语法校验到目标目录独占临时文件 →
# 替换前再次核原版本/原落点/JSON 未变 → 同步后原子 mv。任何失败只清理本次临时文件并返回非零，原文件不动。
team_force_replace_main_locked() { # <主 cfg 路径> <模板> <project> <session> <pmwin> <docs> <agents> <gates> <vcs> <pair_marker> <req_openspec> <task_models> <pm_model>
  local cfg="$1" tmpl="$2" project="$3" session="$4" pmwin="$5" docs="$6" agents="$7" gates="$8" vcs="$9"
  local pair_marker="${10}" req_openspec="${11}" task_models="${12}" pm_model="${13}"
  team_verify_main_unchanged_since_load || return 1
  local fdest fdir ftmp
  fdest="$(realpath -e -- "$cfg")" || { team_err "init: --force 无法解析主配置真实落点：$cfg"; return 1; }
  fdir="$(dirname -- "$fdest")"
  team_config_write_parent_check "$cfg" "$TEAM_MAIN_ROOT" || return 1
  ftmp="$(mktemp "$fdir/.config-force.XXXXXX")" || { team_err "init: 无法在目标目录创建重建临时文件：$fdir"; return 1; }
  if ! team_render "$tmpl" \
      "PROJECT=$project" "SESSION=$session" "PM_WINDOW=$pmwin" \
      "DOCS_DIR=$docs" "AGENTS=$agents" "GATES=$(team_escape_dq "$gates")" "VCS=$vcs" \
      "SKILL_DIR=$TEAM_SKILL_DIR" \
      "DETECTED_VCS=$(team_detect_vcs)" "TODAY=$(date +%F)" \
      "PAIR_MARKER_LINE=$pair_marker" "REQUIRE_OPENSPEC=$req_openspec" \
      "CONFIG_VERSION=$TEAM_CONFIG_SHAPE_CURRENT" > "$ftmp"; then
    team_err "init: 渲染重建临时配置失败（原文件未动）"
    rm -f -- "$ftmp" || return 1
    return 1
  fi
  if ! TEAM_CONFIG_LOCKED=0 team_config_set_in_file_unlocked "$ftmp" TEAM_TASK_MODELS "$task_models" \
     || ! TEAM_CONFIG_LOCKED=0 team_config_set_in_file_unlocked "$ftmp" TEAM_PM_MODEL "$pm_model" \
     || ! bash -n "$ftmp"; then
    team_err "init: 模型策略写入或语法校验失败（原文件未改动）"
    rm -f -- "$ftmp" || return 1
    return 1
  fi
  # 替换前最后一次版本/落点/JSON 核对（与 config set 共用同一把主配置锁，期间其他 config set 不会穿插）
  if ! team_verify_main_unchanged_since_load; then
    rm -f -- "$ftmp"
    return 1
  fi
  if ! chmod --reference="$fdest" "$ftmp" || ! sync "$ftmp"; then
    rm -f -- "$ftmp"
    team_err "init: 临时文件权限或同步失败（原文件未替换）：$fdest"
    return 1
  fi
  if ! mv -T -- "$ftmp" "$fdest"; then
    rm -f -- "$ftmp" || team_warn "临时文件清理失败：$ftmp"
    team_err "init: 原子替换主配置失败（原文件未更新）：$fdest"
    return 1
  fi
  if ! sync "$fdir"; then team_err "init: 主配置已原子替换为本次重建内容，但目录同步失败（请核实现场并手动重读，不假称完整成功）：$fdir"; return 1; fi
  return 0
}

team_cmd_init() { team_cmd_init_run "" "$@"; }

team_cmd_init_run() { # <内部首次计划流程: ''|openspec|brief> [公开 init 参数...] —— 内部函数参数，不经环境或新 CLI 选项
  local _first_plan_wf="$1"; shift
  case "$_first_plan_wf" in ''|openspec|brief) ;; *) team_err "init: 内部首次流程参数无效"; return 2 ;; esac
  local session="" agents="" vcs="" gates="" docs="" pmwin="" force=0 install_mode="" workflow="" workflow_set=0
  local task_models="" pm_model="" task_models_set=0 pm_model_set=0
  local cfg="$TEAM_MAIN_ROOT/.pi/team/config.sh"
  team_init_config_paths_check init "$cfg" || return $?
  while [ $# -gt 0 ]; do
    case "$1" in
      --session) session="${2:?}"; shift 2 ;;
      --agents) agents="${2:?}"; shift 2 ;;
      --vcs) vcs="${2:?}"; shift 2 ;;
      --gates) gates="${2:?}"; shift 2 ;;
      --docs) docs="${2:?}"; shift 2 ;;
      --pm-window) pmwin="${2:?}"; shift 2 ;;
      --task-models) task_models="${2:?}"; task_models_set=1; shift 2 ;;
      --pm-model) pm_model="${2:?}"; pm_model_set=1; shift 2 ;;
      --model|--default-model)
        team_init_retired_model_flag init "$1" "${TEAM_CONFIG:-$cfg}"
        return 2 ;;
      --copy) install_mode="--copy"; shift ;;
      --no-skills) install_mode="--no-skills"; shift ;;
      --force) force=1; shift ;;
      --workflow)
        if [ "$#" -lt 2 ] || [ -z "${2:-}" ] || [ "${2#-}" != "${2:-}" ]; then
          team_err "init: --workflow 需要一个值（仅首次可选 brief；缺省为 openspec）"; return 2
        fi
        [ "$workflow_set" = 0 ] || { team_err "init: --workflow 不能重复指定"; return 2; }
        workflow="$2"; workflow_set=1; shift 2 ;;
      *) team_usage_die "init: 未知参数 $1" ;;
    esac
  done

  local project; project="$(basename "$TEAM_MAIN_ROOT")"
  local cfg_json; cfg_json="$(dirname "$cfg")/config.json"
  local cfg_existed=0; { [ -e "$cfg" ] || [ -L "$cfg" ]; } && cfg_existed=1
  local json_existed=0; { [ -e "$cfg_json" ] || [ -L "$cfg_json" ]; } && json_existed=1
  local had_config=0; [ -f "$cfg" ] && had_config=1
  # Explicit-only selected file without a main target: selecting it for reads never authorizes writing that
  # external file or creating a competing config beside it. Stop before model lookup or any side effect.
  if [ "$cfg_existed" = 0 ] && [ -n "${TEAM_CONFIG:-}" ] && [ -f "$TEAM_CONFIG" ]; then
    team_err "init: 主目标配置 $cfg 不存在，当前读到的是所选配置 $TEAM_CONFIG；选读不授权改写外部原件或在别处另造配置"
    team_err "  请继续用原 --config / TEAM_CONFIG_FILE 调用该部署；确需主配置须 PM 先核实目标路径与来源。"
    return 4
  fi
  # Validate the first-creation choice before Pi default lookup or any setup effect.
  if [ "$workflow_set" = 1 ]; then
    if [ "$workflow" != brief ]; then team_err "init: --workflow 只接受 brief（默认 openspec 无需传参）；收到：$workflow"; return 2; fi
    if [ "$force" = 1 ]; then team_err "init: --workflow 不能与 --force 同用（已有配置的重建按目标已选流程）"; return 4; fi
    if [ "$cfg_existed" = 1 ] || [ "$json_existed" = 1 ]; then
      team_err "init: --workflow 只用于首次创建；主配置或 JSON 已存在（$cfg / $cfg_json），不能用重复 init 切换流程"
      return 4
    fi
  fi
  if [ -n "$_first_plan_wf" ] && { [ "$workflow_set" = 1 ] || [ "$force" = 1 ]; }; then
    team_err "init: bootstrap 首次计划调用不能与 --workflow 或 --force 混用"
    return 2
  fi
  local _first_plan=0 _first_wf=""
  if [ -n "$_first_plan_wf" ]; then _first_plan=1; _first_wf="$_first_plan_wf"; fi
  if [ "$_first_plan" = 1 ]; then
    # 来自直接 bootstrap 的首次计划：绝不因并发已写入而降级为普通 skip；必须在加锁成对发布器内确认本次计划胜出
    if [ "$force" = 1 ] || [ -n "${TEAM_CONFIG:-}" ] || [ "$had_config" = 1 ] || [ "$json_existed" = 1 ]; then
      team_err "init: bootstrap 首次计划在进入初始化时配置目标已被占用或选中（并发另一写入已完成/正在进行，按已有项目核实后再入，不继续本次首次计划）：$cfg / $cfg_json"
      return 4
    fi
  fi
  local spec_workflow="openspec" req_openspec="1" pair_marker="#"
  # 加载时文件存在状态若在进入 init 前已改变（并发另一进程写入了配置），停下请调用方重入，不中途从首次变重入
  local _cur_cfg_st; _cur_cfg_st="$(team_path_state "$cfg")"
  if [ -n "${TEAM_CFG_STATE_AT_LOAD:-}" ] && [ "$_cur_cfg_st" != "$TEAM_CFG_STATE_AT_LOAD" ]; then
    team_err "init: 项目配置在加载与初始化之间发生变化（并发写入/删除：加载时 $TEAM_CFG_STATE_AT_LOAD、现在 $_cur_cfg_st；路径 $cfg），请重新运行"
    return 4
  fi
  if [ "$_first_plan" = 1 ]; then
    spec_workflow="$_first_wf"
  elif [ "$had_config" = 1 ] || [ "$json_existed" = 1 ]; then
    spec_workflow="${TEAM_SPEC_WORKFLOW:-openspec}"
  else
    spec_workflow="${workflow:-openspec}"
  fi
  if [ "$spec_workflow" = brief ]; then req_openspec="0"; else req_openspec="1"; fi
  if [ "${TEAM_WORKFLOW_PAIR_STATE:-}" = paired ]; then
    pair_marker="$TEAM_WORKFLOW_MARKER"
  elif [ "$cfg_existed" = 0 ] && [ "$json_existed" = 0 ] && [ "$force" = 0 ] && [ -z "${TEAM_CONFIG:-}" ]; then
    pair_marker="$TEAM_WORKFLOW_MARKER"
  fi
  local gates_from_config=0
  # P402：既有契约（且不是 --force 重渲染）时，命令行上没给的渲染参数取**契约里的现值** —— 受管块是
  # agent 读到的「PM 在哪、有谁」的权威说明，写目录名/硬编码默认就是文档撒谎（2026-11-03 现场：
  # TEAM_SESSION=teamsmith、TEAM_AGENTS="dev verify dev2 dev3 dev-bob" 的项目被渲染成 `pm-skills:pm`
  # 与 `dev verify`）。显式参数仍然优先；键缺失（老契约/手改）是预期分支，保持下面的默认。
  if [ "$had_config" = "1" ] && [ "$force" != "1" ]; then
    local _cfgv
    if [ -z "$session" ] && _cfgv="$(team_config_file_value "$cfg" TEAM_SESSION)"; then session="$_cfgv"; fi
    if [ -z "$agents" ] && _cfgv="$(team_config_file_value "$cfg" TEAM_AGENTS)"; then agents="$_cfgv"; fi
    if [ -z "$docs" ] && _cfgv="$(team_config_file_value "$cfg" TEAM_DOCS_DIR)"; then docs="$_cfgv"; fi
    if [ -z "$pmwin" ] && _cfgv="$(team_config_file_value "$cfg" TEAM_PM_WINDOW)"; then pmwin="$_cfgv"; fi
    if [ -z "$gates" ] && _cfgv="$(team_config_file_value "$cfg" TEAM_GATES)"; then
      gates="$_cfgv"; gates_from_config=1
    fi
  fi
  session="${session:-$project}"
  agents="${agents:-dev verify}"
  vcs="${vcs:-$(team_detect_vcs)}"
  local create_labels=0 selecting_new_docs=0
  if [ ! -e "$cfg" ] && [ ! -L "$cfg" ] && [ -z "${TEAM_CONFIG:-}" ]; then
    selecting_new_docs=1
    if [ "${_TEAM_INIT_DOCS_SET:-}" = x ]; then
      if [ -n "$docs" ]; then
        local flag_path env_path
        flag_path="$(realpath -m -- "$TEAM_MAIN_ROOT/$docs")" || return 1
        env_path="$(realpath -m -- "$TEAM_MAIN_ROOT/$_TEAM_INIT_DOCS_OVERRIDE")" || return 1
        if [ "$flag_path" != "$env_path" ]; then
          team_err "init: --docs '$docs' and TEAM_DOCS_DIR '$_TEAM_INIT_DOCS_OVERRIDE' select different directories"
          return 1
        fi
      else
        docs="$_TEAM_INIT_DOCS_OVERRIDE"
      fi
    fi
  fi
  docs="${docs:-docs/team}"
  local docs_abs="$TEAM_MAIN_ROOT/$docs"
  if [ "$selecting_new_docs" = 1 ] &&
     [ ! -e "$docs_abs/BOARD.md" ] && [ ! -L "$docs_abs/BOARD.md" ] &&
     [ ! -e "$docs_abs/task-labels.tsv" ] && [ ! -L "$docs_abs/task-labels.tsv" ]; then
    create_labels=1
  fi
  pmwin="${pmwin:-pm}"

  # 外部所选文件但没有主配置：init（含 --force）在模型策略解析与任何写入之前明确拒绝，不误报为缺模型或配对损坏
  if [ ! -f "$cfg" ] && [ -n "${TEAM_CONFIG:-}" ]; then
    team_err "init: 所选外部配置无项目主配置（init 只为项目主配置创建或重建，不把外部单文件当主页、也不另造主配置）：所选外部文件 $TEAM_CONFIG；期望主目标 $cfg"
    return 4
  fi

  # 0) 模型策略闸门（P235）：退休键 / 缺输入 / 非法值都在**任何写入之前**停住。
  #    已有合法新策略允许不带输入重入（保留策略）；退休键则连 --force 都不能当迁移捷径。
  if [ "$had_config" = "1" ]; then
    local legacy_keys; legacy_keys="$(team_config_legacy_model_keys "$cfg")"
    if [ -n "$legacy_keys" ]; then
      team_err "init: $cfg 还在用退休的模型键（$(printf '%s' "$legacy_keys" | tr '\n' ' ')）—— 任何写入之前停住"
      team_dim "  项目模型策略是破坏式升级：init / init --force / bootstrap 都不是迁移路径"
      team_legacy_model_route_lines "$cfg"
      return 1
    fi
  fi
  local _policy _rc=0 first_run=0
  if [ "$force" = 0 ] && [ "$had_config" = 0 ] && [ -z "${TEAM_CONFIG:-}" ]; then first_run=1; fi
  _policy="$(team_init_model_policy_resolve "$cfg" "$task_models" "$pm_model" "$task_models_set" "$pm_model_set" init "$first_run")" || _rc=$?
  case "$_rc" in
    5) team_err "$(team_init_missing_model_text init "$task_models" "$pm_model" 1)"; return 4 ;;
    0) ;;
    *) return "$_rc" ;;
  esac
  { IFS= read -r task_models; IFS= read -r pm_model; } <<< "$_policy"
  # 已有配置（不带 --force）原样保留：显式输入与现有策略不同就拒绝，不静默忽略。
  if [ "$had_config" = "1" ] && [ "$force" != "1" ]; then
    local cur_map cur_pm
    cur_map="$(team_config_file_value "$cfg" TEAM_TASK_MODELS 2>/dev/null || true)"
    cur_pm="$(team_config_file_value "$cfg" TEAM_PM_MODEL 2>/dev/null || true)"
    if [ "$task_models_set" = "1" ] && [ "$task_models" != "$cur_map" ]; then
      team_err "init: 现有配置会被保留（skip），但 --task-models 与现有映射不同 —— 不静默忽略"
      team_dim "  改一个类别：$TEAM_CLI config set-task-model <category> <model>；整映射：$TEAM_CLI config set TEAM_TASK_MODELS '<完整映射>' --yes"
      team_dim "  或 --force 重渲染整份契约（其它键会回到模板值）"
      return 4
    fi
    if [ "$pm_model_set" = "1" ] && [ "$pm_model" != "$cur_pm" ]; then
      team_err "init: 现有配置会被保留（skip），但 --pm-model 与现有值不同 —— 不静默忽略"
      team_dim "  改 PM 模型：$TEAM_CLI config set TEAM_PM_MODEL '<provider/model>' --yes；或 --force 重渲染"
      return 4
    fi
  fi

  # --force = 重渲染整份契约：此时不把**旧契约读回来的** TEAM_GATES 当模板值 —— 它是旧值，
  # 不是这次要渲染的模板值（P99 身份 note 承诺的代价：其它键回到模板值）。真正从环境继承
  # （export 过）的值仍算显式覆盖，照旧优先。
  if [ "$force" = "1" ] && [ -z "$gates" ]; then
    # 只把入口进程环境里的 TEAM_GATES（加载前 env -0 捕获，含入口 export 与显式空）当入口覆盖；
    # 另选 B 脚本里自己 export 的 TEAM_GATES 在加载后才带 export 属性，不能写回主 A。
    local _eg _ep _entry_gate="" _has_entry_gate=0
    for _ep in ${_TEAM_ENTRY_ENV_PAIRS[@]+"${_TEAM_ENTRY_ENV_PAIRS[@]}"}; do
      if [ "${_ep%%=*}" = TEAM_GATES ]; then _has_entry_gate=1; _entry_gate="${_ep#*=}"; fi
    done
    if [ "$_has_entry_gate" = 1 ]; then
      gates="$_entry_gate"
    else
      # 在目标主根子目录（而非所选 B 所在外置目录）探测项目检查命令，且不修改全局 TEAM_GATES
      gates="$(cd "$TEAM_MAIN_ROOT" && TEAM_GATES="" team_detect_gates)"
    fi
  elif [ "$gates_from_config" = "1" ]; then
    :   # P402：契约现值（含空值）就是这次渲染的值，不再拿检测结果替换契约的「未配置」
  else
    gates="${gates:-$(team_detect_gates)}"
  fi

  # 门禁值是契约里的一个键（P21 任务 1.7）：写入前用唯一校验器验一遍。旧行为是把它塞进模板就完事，
  # 值里带 `#` 时 notify 读取器会截断、带换行时契约直接坏掉，而 init 照样报成功。
  if [ -n "$gates" ]; then
    local gates_reason
    if ! gates_reason="$(team_config_validate_value TEAM_GATES "$gates")"; then
      team_err "init: --gates 的值不能写进契约（$gates_reason）"
      team_dim "  契约是单行 KEY='value' 文件：不能含换行或 #；要么换一个能表示的值，要么手改 .pi/team/config.sh"
      return 1
    fi
  fi

  team_hdr "teamsmith init → $TEAM_MAIN_ROOT"

  # 1) 配置
  TEAM_AGENTS="$agents"; TEAM_DOCS_DIR="$docs"
  local tmpl; tmpl="$(team_tmpl_dir)/config.sh.tmpl"
  local pair_saved_note="" pair_rc=0
  # 替换或首次新建主配置前的窗口来源预核：若进程入口带有属于本主根的真窗口来源标记且其会话与本次计划写入会话不同，
  # 在替换文件之前直接拒绝（不在落盘完成后重读时才发现冲突、留下半改文件）。普通 skip 与无窗口标记的同进程重读不受影响。
  if [ "${#_TEAM_ENTRY_LC_PAIRS[@]}" -gt 0 ] && { [ "$force" = "1" ] || { [ "$had_config" = 0 ] && [ -z "${TEAM_CONFIG:-}" ]; }; }; then
    local _lep _in_main_p="" _in_sess_p="" _pre_main_r="" _self_r=""
    for _lep in "${_TEAM_ENTRY_LC_PAIRS[@]}"; do
      case "${_lep%%=*}" in
        TEAM_LAUNCH_CFG_MAIN) _in_main_p="${_lep#*=}" ;;
        TEAM_LAUNCH_CFG_SESSION) _in_sess_p="${_lep#*=}" ;;
      esac
    done
    if [ -n "$_in_main_p" ] && [ -n "$_in_sess_p" ]; then
      _pre_main_r="$(realpath -e -- "$_in_main_p" 2>/dev/null)" || _pre_main_r=""
      _self_r="$(realpath -e -- "$TEAM_MAIN_ROOT" 2>/dev/null)" || _self_r=""
      if [ -n "$_pre_main_r" ] && [ "$_pre_main_r" = "$_self_r" ] && [ "$_in_sess_p" != "$session" ]; then
        team_err "计划写入主配置的会话 $session 与进程启动窗口交付的会话 $_in_sess_p 不一致（在替换或写入主配置前拒绝，未改动文件）"
        return 4
      fi
    fi
  fi
  if [ "$force" != "1" ]; then
    if [ "$had_config" = 1 ]; then
      # 普通重入跳过配置写入（使用入口处已加载并核过的状态；若此刻文件消失则停止后续文档改写）
      if [ ! -f "$cfg" ]; then
        team_err "init: 配置在初始化前检查后消失（可能并发替换，停止后续文档改写）：$cfg"
        return 1
      fi
      # 普通重入在刷新 AGENTS 前先核主配置与 JSON 自加载后未被改动（不把上次流程与变动后的主文件混拼）
      team_verify_main_unchanged_since_load || return 1
      team_dim "skip  $cfg（已存在，保留配置）"
    elif [ "$cfg_existed" = 0 ] && [ "$json_existed" = 0 ] && [ -z "${TEAM_CONFIG:-}" ]; then
      # 首次计划：始终走加锁的成对发布器在锁内重查初态；并发另一方已写入则原样返回非零，绝不转入 skip 改文档
      team_write_first_config_pair "$cfg" "$spec_workflow" "$task_models" "$pm_model" \
        "$session" "$pmwin" "$docs" "$agents" "$gates" "$vcs" || pair_rc=$?
      if [ "$pair_rc" -ne 0 ]; then
        team_err "init: 首次成对配置未发布成功（rc=$pair_rc；若另一并发写入已完成，请核实原选择后按已有项目重入）"
        return "$pair_rc"
      fi
      # 核刚写入的两份文件并裸加载一次新主配置恢复全部变量；本地渲染参数 gates 保持原计划值不被首载空值覆盖
      team_verify_written_config first "$spec_workflow" "$req_openspec" 1
      pair_saved_note="（配置对已保存：流程 $spec_workflow，路径 $cfg_json 与 $cfg；后续失败请核实步骤后不带 --workflow 按已有项目重新进入，不改选）"
    else
      team_err "init: 非首次状态不得新建主配置（存在本地坏入口或仅选外部配置 $TEAM_CONFIG）"
      return 4
    fi
  elif [ "$had_config" = 1 ]; then
    # 授权 --force 重建：与 config set 用同一规范目标锁（team_config_lock_canon）；锁内写前与替换前核原版本/落点/JSON，
    # 重建后统一走 team_verify_written_config（所选为主目标裸重读主件；外置所选只核存在/原落点/未变字节，不重新执行也不换诊断）。
    local _force_exp_mark=0
    [ "${TEAM_WORKFLOW_PAIR_STATE:-}" = paired ] && _force_exp_mark=1
    local _f_lock_rc=0 _cfg_lock_id="$(team_config_lock_canon "$cfg")"
    team_with_lock "config:$_cfg_lock_id" team_force_replace_main_locked "$cfg" "$tmpl" "$project" "$session" "$pmwin" \
      "$docs" "$agents" "$gates" "$vcs" "$pair_marker" "$req_openspec" "$task_models" "$pm_model" || _f_lock_rc=$?
    if [ "$_f_lock_rc" -ne 0 ]; then
      team_err "init: --force 锁内原子重建未成功（rc=$_f_lock_rc；未覆盖未核原版本）"
      return "$_f_lock_rc"
    fi
    team_verify_written_config rebuild "$spec_workflow" "$req_openspec" "$_force_exp_mark"
    team_ok "write $cfg（重建并读回核对）"
  else
    team_err "init: --force 目标主配置不存在，不能另造配置或改写外置所选文件：$cfg"
    return 4
  fi

  # 2) 文档骨架
  local tdir; tdir="$(team_tmpl_dir)"
  local docs_skill_dir; docs_skill_dir="$(team_init_protocol_skill_dir "$install_mode")"
  TEAM_DOCS_ABS="$docs_abs"
  mkdir -p "$TEAM_DOCS_ABS"/{tasks,reports,threads,inbox,reviews} || { team_err "init: 建文档目录失败：$TEAM_DOCS_ABS${pair_saved_note}"; return 1; }
  { team_render_to "$tdir/BOARD.md.tmpl"          "$TEAM_DOCS_ABS/BOARD.md"          "$force" "PROJECT=$project" "TODAY=$(date +%F)" \
    && team_render_to "$tdir/ROADMAP.md.tmpl"        "$TEAM_DOCS_ABS/ROADMAP.md"        "$force" "PROJECT=$project" \
    && team_render_to_workflow "$spec_workflow" "$tdir/OWNERSHIP.md.tmpl" "$TEAM_DOCS_ABS/OWNERSHIP.md" "$force" "PROJECT=$project" "DOCS_DIR=$docs" \
    && team_render_to "$tdir/DECISIONS.md.tmpl"      "$TEAM_DOCS_ABS/DECISIONS.md"      "$force" "PROJECT=$project" "TODAY=$(date +%F)" \
    && team_render_to "$tdir/threads-README.md"      "$TEAM_DOCS_ABS/threads/README.md" "$force" "PROJECT=$project" "AGENTS=$agents" \
    && team_render_to_workflow "$spec_workflow" "$tdir/PROTOCOL.md.tmpl" "$TEAM_DOCS_ABS/PROTOCOL.md" "$force" \
      "PROJECT=$project" "DOCS_DIR=$docs" "WORKTREES_DIR=$(basename "${TEAM_WORKTREES_DIR:-.worktrees}")" \
      "SKILL_DIR=$docs_skill_dir" "GATES=${gates:-<未配置>}" "SESSION=$session" "PM_WINDOW=$pmwin"
  } || { team_err "init: 文档骨架写入失败：$TEAM_DOCS_ABS${pair_saved_note}"; return 1; }
  for d in tasks reports reviews; do
    if [ ! -f "$TEAM_DOCS_ABS/$d/.gitkeep" ]; then
      : > "$TEAM_DOCS_ABS/$d/.gitkeep" || { team_err "init: .gitkeep 写入失败：$TEAM_DOCS_ABS/$d${pair_saved_note}"; return 1; }
    fi
  done
  printf '# 临时收件箱：agent 回合结束自动追加，不入库\n*\n' > "$TEAM_DOCS_ABS/inbox/.gitignore" || { team_err "init: inbox/.gitignore 写入失败${pair_saved_note}"; return 1; }
  printf '# 复验日志：本地证据，不入库\n*.log\n' > "$TEAM_DOCS_ABS/reviews/.gitignore" || { team_err "init: reviews/.gitignore 写入失败${pair_saved_note}"; return 1; }

  # 3) AGENTS.md 协议段落
  local agents_skill_dir="$docs_skill_dir"
  if [ "$agents_skill_dir" = '.pi/skills/teamsmith' ]; then
    agents_skill_dir='"$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/skills/teamsmith"'
  fi
  local section; section="$(mktemp)" || { team_err "init: mktemp 失败（AGENTS 段落）"; return 1; }
  team_render_workflow "$spec_workflow" "$tdir/AGENTS.section.md.tmpl" \
    "PROJECT=$project" "DOCS_DIR=$docs" "SESSION=$session" "PM_WINDOW=$pmwin" \
    "SKILL_DIR=$agents_skill_dir" "AGENTS=$agents" "GATES=${gates:-<未配置>}" \
    "WORKTREES_DIR=${TEAM_WORKTREES_DIR:-.worktrees}" "PROTECTED_BRANCH=main" > "$section" || { rm -f "$section"; team_err "init: AGENTS 段落渲染失败${pair_saved_note}"; return 1; }
  team_write_section "$TEAM_MAIN_ROOT/AGENTS.md" \
    "<!-- teamsmith:begin -->" "<!-- teamsmith:end -->" "$section" \
    "<!-- pi-team:begin -->" "<!-- pi-team:end -->" || { rm -f "$section"; team_err "init: AGENTS.md 段落写入失败${pair_saved_note}"; return 1; }
  rm -f "$section" || return 1

  # 4) .gitignore
  team_gitignore_add ".pi/team/state/" "$docs/inbox/" "$docs/reviews/*.log" "${TEAM_WORKTREES_DIR:-.worktrees}/" \
    "${TEAM_TOKEN_FILE:-.gh-pat}" "${TEAM_GITLAB_TOKEN_FILE:-.gitlab-pat}" || { team_err "init: .gitignore 更新失败${pair_saved_note}"; return 1; }

  # 5) 项目本地 skill（<main worktree>/.pi/skills/）：Pi 的项目级搜索路径。bootstrap 复用同一函数
  #    （见 cmd-init.sh）—— 一个实现，两个调用点；--copy/--no-skills 由 init 自己解析。
  local install_args=()
  [ -n "$install_mode" ] && install_args+=("$install_mode")
  [ "$force" = "1" ] && install_args+=("--force")
  team_init_install_skills ${install_args[@]+"${install_args[@]}"} || { team_err "init: 项目技能安装失败$pair_saved_note"; return 1; }

  if [ "$create_labels" = 1 ]; then
    team_init_starter_labels "$docs_abs" || { local lrc=$?; team_err "init: 初始标签写入失败（标签不自动补写，需另行明确授权）$pair_saved_note"; return "$lrc"; }
  fi

  printf '\n'
  team_hdr "下一步"
  if [ "$spec_workflow" = brief ]; then
    printf '  流程：brief（凭已批准任务书交付，不需 OpenSpec 规格或阶段命令；项目门禁按配置原样执行）\n'
    printf '  1) %s doctor   # 先核环境与项目门禁命令是否可执行\n' "$TEAM_CLI"
    printf '  2) 核两名已登记人员：TEAM_AGENTS 须含实施人与另一验收人；仅一人时先经授权用 %s add-agent <名字> --register 补人再继续\n' "$TEAM_CLI"
    printf '  3) 建单后先备分支与工作树：%s task T1 --title "..." --category routine --agent dev；填批准范围/例子/检查并提交任务书、OWNERSHIP，准备任务分支与工作树\n' "$TEAM_CLI"
    printf '  4) 确认分支/工作树与两人后再派实施：%s dispatch dev T1 %s/tasks/T1-*.md（保持 phase: -；不靠类别名当角色）\n' "$TEAM_CLI" "$docs"
    printf '  5) 交审后另建 V1：%s task V1 --title "verify T1" --category verify --agent <非作者验收人> --deps T1，把头中 phase: - 改为 phase: verify，派给非作者对 T1 做两轮独立验收，PM 写 V1 接受记录后分别 close\n' "$TEAM_CLI"
  else
    printf '  1) 核对 %s/.pi/team/config.sh（名册 TEAM_AGENTS、门禁 TEAM_GATES、任务类别映射）\n' "$project"
    printf '     改一个类别：%s config set-task-model <category> <model>；整映射：%s config set TEAM_TASK_MODELS <完整映射> --yes\n' "$TEAM_CLI" "$TEAM_CLI"
    printf '  2) 按初始化指引准备 OpenSpec CLI 和规格目录，已有则跳过\n'
    printf '  3) %s doctor\n' "$TEAM_CLI"
    printf '  4) PM 启动后按项目类别和人员建单：%s task T1.1 --title "第一个任务" --category routine --agent dev\n' "$TEAM_CLI"
    printf '  5) 按 references/workflows.md §B 填变更与阶段或已有规格。仅基础设施任务可改填理由\n'
    printf '     提交任务书、看板和分工，按任务书 branch: 准备干净工作树\n'
    printf '  6) 预览：%s dispatch dev T1.1 %s/tasks/T1.1-*.md --print，确认后去掉 --print 派单\n' "$TEAM_CLI" "$docs"
    printf '  7) %s digest   # PM 看板\n' "$TEAM_CLI"
  fi
}

# ---------------------------------------------------------------- doctor
# M7.1：这个项目要不要读迁移指南？判据来自可查的真实状态，不猜：
#   ① AGENTS.md 里还有围栏外的旧名标记 <!-- pi-team:begin -->（init 会就地改写；改写后不再触发）——
#     判据是「可迁移的候选行」，所以正文里引用、缩进或围栏里的旧名示例不会让这条提示永不消失。
# 干净项目上保持静默（doctor 不该多刷一行）；返回原因字符串，没有原因则返回空。
# P417：以前这里还有第二条判据「本会话加载的 skill 比磁盘旧」——它读 `state/pm-loaded.env` 这份
# 由人记得写的记录，没人写就永远停在上一版。记录删掉了，会话新旧改由推导给出（见下面的「skill 新鲜度」）。
team_migration_reasons() {
  local reasons="" f="$TEAM_MAIN_ROOT/AGENTS.md"
  # 只看「init 真会改的那两行」：围栏外、独占整行、逐字节等于旧名标记。正文引用、缩进
  # 或围栏里的旧名示例都不会被 init 改写，所以它们也不该让这条提示永不消失。
  if [ -f "$f" ] && [ "$(team_legacy_marker_candidates "$f" '<!-- pi-team:begin -->' '<!-- pi-team:end -->')" -gt 0 ]; then
    reasons="AGENTS.md 还是旧名标记"
  fi
  [ -n "$reasons" ] && printf '%s' "$reasons"
  return 0
}

# ---------------------------------------------------------------- PM 窗口名漂移（M11）
# 「配置里的 PM 窗口名」与「现场窗口」不符时，医生必须把这句人话说出来：
# 事故（本项目实测）：bootstrap 把当时窗口碰巧的名字写进配置（写成 pi），窗口后来被改回 pm、配置不改 ——
# 面板报「PM 窗口缺失」而 PM 明明活着；更糟的是照着「→ team up」会照配置另开一个窗口（两个 PM）。
# 判据与 team_pm_state 的「人工启动的 PM」同一标准（argv 命中配置的 PM CLI + cwd 在本项目里），
# 再排掉名册 / 巡检 / 草稿窗口（它们跑的是同一个 agent 可执行文件）。认不出来就返回空 ——
# 这条检查宁可沉默，也不许猜一个窗口名字出来。
team_is_agentish_window() { # <窗口名> → 0 = 名册 / 巡检 / 草稿窗口（不能当成 PM 现场）
  local w="${1:-}" a
  [ -n "$w" ] || return 1
  [ "$w" = "$(team_pulse_window)" ] && return 0
  case "$w" in pulse|watchdog|draft) return 0 ;; esac
  for a in $(team_agents); do
    [ "$w" = "$a" ] && return 0
    [ "$w" = "$(team_state_get "$a" window "$a")" ] && return 0
  done
  return 1
}

team_pm_window_drift() { # → 现场像 PM 的窗口名（空格分隔，可能多个）；没有则空
  local w pid cwd out=""
  team_have_cmd tmux || return 0
  team_tmux_has_session "$TEAM_SESSION" || return 0
  while IFS= read -r w; do
    [ -n "$w" ] || continue
    [ "$w" = "$TEAM_PM_WINDOW" ] && continue
    team_is_agentish_window "$w" && continue
    pid="$(team_pm_pane_agent_pid "$TEAM_SESSION:$w" 2>/dev/null || true)"
    [ -n "$pid" ] || continue
    cwd="$(team_proc_cwd "$pid" 2>/dev/null || true)"
    [ -n "$cwd" ] || continue
    team_cwd_in_project "$cwd" || continue
    out="${out:+$out }$w"
  done < <(team_tmux_windows "$TEAM_SESSION")
  [ -n "$out" ] && printf '%s\n' "$out"
  return 0
}

team_cmd_doctor() {
  local fails=0 warns=0
  check() { printf '  %-24s ' "$1"; }
  pass()  { printf '%s✓%s %s\n' "$C_GRN" "$C_RESET" "${1:-}"; }
  warn()  { printf '%s!%s %s\n' "$C_YEL" "$C_RESET" "$1"; warns=$((warns + 1)); }
  fail()  { printf '%s✗%s %s\n' "$C_RED" "$C_RESET" "$1"; fails=$((fails + 1)); }

  team_hdr "teamsmith doctor · $TEAM_PROJECT"
  printf '%s\n' "  skill: $TEAM_SKILL_DIR ($TEAM_VERSION)  main: $TEAM_MAIN_ROOT"

  check "config"; if [ -n "$TEAM_CONFIG" ]; then pass "$TEAM_CONFIG"; else warn "未找到 .pi/team/config.sh（先跑 $TEAM_CLI init）"; fi
  check "docs 骨架"; if [ -d "$TEAM_DOCS_ABS" ]; then pass "$TEAM_DOCS_DIR"; else fail "缺 $TEAM_DOCS_DIR/（先跑 $TEAM_CLI init）"; fi
  # M48：同一 ID 多行（历史遗留的共用 ID）—— 面板焦点/状态/报告都按 ID 指行，重复必须看得见。
  # 警告不是失败：旧看板本来就可能是这个形状，doctor 只要求它能被看见（处置见 troubleshooting）。
  check "BOARD 重复 ID"; local bdups; bdups="$(team_board_duplicate_ids || true)"
  if [ -z "$bdups" ]; then pass "无"
  else warn "$(printf '%s' "$bdups" | awk 'NR>1{printf "、"} {printf "%s", $0}') （同 ID 多行：焦点按行身份走，但状态/报告按 ID 指行；$TEAM_CLI board ls）"; fi
  check "bash"; if [ "${BASH_VERSINFO[0]}" -ge 5 ]; then pass "${BASH_VERSION%%(*}"; else fail "需要 bash >= 5（实测 4.0 下 help/init 退出 2）"; fi
  check "git"; if team_have_cmd git; then pass "$(git --version | awk '{print $3}')"; else fail "缺 git"; fi

  check "tmux"; if team_have_cmd tmux; then
      if team_tmux_has_session "$TEAM_SESSION"; then pass "session $TEAM_SESSION 在运行"
      else warn "tmux 在，但 session '$TEAM_SESSION' 不存在（dispatch 会创建；PM 需要在 <session>:<pm-window> 里跑）"; fi
    else warn "无 tmux：agent 无法交互旁观，仅支持 -p 非交互（不建议）"; fi

  # M67 · 退役键的 server 残留（只读探测，不建 server）：跑着的 tmux server 全局环境里还带着
  # TEAM_ALLOW_DESTRUCTIVE_TMUX 时提示一行 —— 它**不再授权任何操作**（闸门按目标判定），残留只是
  # 旧 server 启动环境的化石；重启该 server 后消失（重启会结束它上面所有会话，时机由人定）。
  if team_have_cmd tmux; then
    local retired_residue=""
    retired_residue="$(tmux show-environment -g TEAM_ALLOW_DESTRUCTIVE_TMUX 2>/dev/null | head -1 || true)"
    if [ -n "$retired_residue" ]; then
      check "tmux 闸门退役键"
      warn "运行的 tmux server 全局环境里还有 $retired_residue（M67 退役）：它不再授权任何操作（判定按目标）；重启该 server 后残留消失"
    fi
  else
    check "tmux 闸门退役键"; printf '%s\n' "SKIP：没有 tmux，无法探测 server 全局环境"
  fi

  # P304 · 本项目身份在运行中 server 全局环境里的残留（**只读**报告，绝不代改）：残留会让同一 server 上
  # **别的项目**新开的窗口继承本项目的身份（用户 2026-10-15 报的形状：server 死了重开，在别的项目里
  # 被自己的身份守卫拒掉）。本 change 落地后产品路径不再新增它；这份只读行是「人自己决定清不清」的
  # 出口（清它 = 改共享 server 的全局环境，属用户的管辖）。判据与读侧归因同源。
  if team_have_cmd tmux; then
    local id_residue="" id_vars="" id_route=""
    id_residue="$(team_identity_server_residue_vars)"
    if [ -n "$id_residue" ]; then
      id_vars="$(printf '%s\n' "$id_residue" | awk -F= 'NF { printf "%s%s", (NR > 1 ? " " : ""), $1 }')"
      id_route="$(team_identity_residue_route $id_vars)"
      check "tmux 身份残留"
      warn "运行中的 tmux server 全局环境里还有本项目的身份残留（$(printf '%s' "$id_residue" | tr '\n' ' ')）——它会让同一 server 上别的项目新开的窗口继承本项目的身份；只报告不代改，清掉（改共享 server，时机由你定）：$id_route"
    fi
  fi

  # P427：doctor 是只读面 —— 外部命令一律走 team_readonly_run（关掉子进程的编译缓存 / jiti 缓存 /
  # 插件日志：`pi` 的入口会调 enableCompileCache()，拿到 TMPDIR 就把它建出来了）。
  check "pi"; if [ -n "${TEAM_AGENT_CMD:-}" ]; then
      pass "本项目用自定义 agent adapter：不需要 pi"
    elif team_have_cmd pi; then
      local pv; pv="$(team_readonly_run pi --version 2>/dev/null | head -1 || true)"
      if team_readonly_run pi --help 2>&1 | grep -q -- '--session-id'; then pass "${pv:-present}"; else fail "pi 版本过旧：缺 --session-id"; fi
    else fail "缺 pi（PATH 里没有）"; fi

  # agent adapter：空 TEAM_AGENT_CMD = 内置 Pi（默认）；配了就用任意 TUI agent 的命令模板。
  # 判定口径：只有「配了但可执行文件根本解析不到」才算 fail；默认路径仍然由上面那条 pi 检查负责。
  check "agent adapter"
  local adapt_bin; adapt_bin="$(team_agent_bin_path)"
  if [ -z "${TEAM_AGENT_CMD:-}${TEAM_AGENT_BIN:-}" ]; then pass "$(team_agent_adapter_label) → $adapt_bin"
  elif command -v "$adapt_bin" >/dev/null 2>&1; then pass "$(team_agent_adapter_label) → $adapt_bin"
  else fail "$(team_agent_adapter_label) → 解析不到可执行文件：$adapt_bin（看 TEAM_AGENT_BIN / TEAM_AGENT_CMD 首词）"; fi

  check "agent notify"
  if [ -z "${TEAM_AGENT_NOTIFY_CMD:-}" ]; then
    if [ -n "${TEAM_AGENT_CMD:-}" ]; then warn "自定义 adapter 但没配 TEAM_AGENT_NOTIFY_CMD：worker 回合结束不会自动通知 PM"
    else pass "Pi notify 扩展（内置）"; fi
  else
    local nre=""
    if nre="$(team_agent_notify_check)"; then pass "$TEAM_AGENT_NOTIFY_CMD"
    else warn "$TEAM_AGENT_NOTIFY_CMD（$nre）"; fi
  fi

  # M26（E8 P1）建、M29（用户拍板）改写：harness 行保留（omp 会话自带后台，文案不同）；
  # 插件行只**告知已装什么** —— 永不推荐第三方功能包（推荐只限 teamsmith 必需/自带的东西）。
  # 判定次序：配的 harness 就是 omp ≫ PATH 里有 omp（但本项目配的可能是 pi）≫ pi ≫ 都不在。
  check "harness"
  local h_bin h_name omp_on_path=0
  h_bin="$(team_pi_bin_path)"
  h_name="$(basename "$h_bin")"
  if team_have_cmd omp; then omp_on_path=1; fi
  if [ -n "${TEAM_AGENT_CMD:-}" ]; then
    warn "自定义 adapter（TEAM_AGENT_CMD）：后台任务能力取决于该 harness，无法探测"
  elif [ "$h_name" = "omp" ] && command -v "$h_bin" >/dev/null 2>&1; then
    warn "omp 自带后台任务（bash 后台派发 / hub wait·cancel / /jobs）"
  elif [ "$omp_on_path" = "1" ]; then
    warn "PATH 里有 omp（自带后台任务：bash 后台派发 / hub wait·cancel / /jobs）；本项目配的是 $h_name（内置无后台 bash）"
  elif team_have_cmd pi; then
    pass "pi（内置无后台 bash：团队会话的长任务由自带的 team-bg 覆盖）"
  else
    warn "pi/omp 都不在 PATH：harness 无法判定（先看上面 pi 那一行）"
  fi

  # 已装插件（M29：信息行，只告知不推荐）。读两份设置文件（项目 + 用户），**不 spawn harness**：
  # doctor 在巡检面板 health 块的等待路径上（panel/src/data.ts: ttl 600s / timeout 30s），
  # spawn 在 TEAM_PI_BIN 不响应时会白等满超时 —— M26 实测过一次。
  check "已装插件 packages"
  local plug_all plug_shown plug_name plug_lvl plug_n=0
  plug_all="$(team_plugin_list)"
  if [ -z "$plug_all" ]; then
    warn "未检测到插件（teamsmith 不依赖第三方插件；团队会话的后台任务由自带 team-bg 覆盖）"
  else
    plug_shown=""
    while IFS=$'\t' read -r plug_name plug_lvl; do
      [ -n "$plug_name" ] || continue
      plug_n=$((plug_n + 1))
      [ "$plug_n" -le 3 ] && plug_shown="$plug_shown${plug_shown:+、}$plug_name（$plug_lvl）"
    done <<< "$plug_all"
    if [ "$plug_n" -gt 3 ]; then pass "$plug_shown 等 $plug_n 个"; else pass "$plug_shown"; fi
  fi

  check "门禁 TEAM_GATES"; if [ -n "$TEAM_GATES" ]; then pass "$TEAM_GATES"; else warn "未配置门禁命令：复验无法自动判定，只能靠人读 diff"; fi
  # 性能工具在匹配版本源码中运行，只提供读数，不作正确性判定。
  check "perf suite"; if [ -f "$TEAM_SKILL_DIR/tests/perf.sh" ]; then
      pass "源码维护套件存在（$TEAM_CLI perf --container 请求参考容器，以实际报告为准 ｜ $TEAM_CLI perf --host 为非参考读数）"
    else pass "在匹配版本源码中运行：bash skills/teamsmith/scripts/team perf --container 或 bash skills/teamsmith/scripts/team perf --host"; fi
  # M29：名册为空不再是失败（PM-only 开局合法）；真正拦住的是 dispatch（没有 agent 可用）。
  check "名册 TEAM_AGENTS"
  if [ -n "$(team_agents)" ]; then pass "$(team_agents | tr '\n' ' ')"
  else warn "名册为空：可以 PM-only 开局；要派单先 $TEAM_CLI add-agent <name>"; fi

  check "worktree 目录"; if [ -d "$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR" ]; then
      pass "$(ls -1 "$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR" 2>/dev/null | wc -l) 个"
    else warn "尚未创建 $TEAM_WORKTREES_DIR/（add-agent 时创建）"; fi

  check "notify 扩展"; local ext="$TEAM_SKILL_DIR/extension/team-notify.ts"
    if [ -f "$ext" ]; then
      local tsrunner; tsrunner="$(team_ts_runner)"
      if [ -n "$tsrunner" ] && $tsrunner -e "await import('$ext')" >/dev/null 2>&1; then
        pass "可加载（$tsrunner 预检通过；worktree 里需 -e 显式加载）"
      elif [ -n "$tsrunner" ]; then
        pass "存在（$tsrunner 未能预检，pi 内部用打包器，通常仍可用）"
      else
        pass "存在（本机无 node/bun/tsx 可预检）"
      fi
    else fail "缺 $ext"; fi

  # 只读设置和包版本，不能据此判断当前 PM 会话能否检索。
  check "PM 记忆 magic-context"
  local mc_ver
  mc_ver="$(team_magic_context_version)"
  if [ -n "$mc_ver" ]; then
    pass "检测到 Magic Context 版本 $mc_ver"
  elif [ "$TEAM_REQUIRE_MAGIC_CONTEXT" = "1" ]; then
    fail "项目要求 Magic Context，未检测到。安装：pi install npm:@cortexkit/pi-magic-context；指定设置文件：TEAM_PI_SETTINGS_FILE；仅本次跳过要求：TEAM_REQUIRE_MAGIC_CONTEXT=0"
  else
    warn "未检测到 Magic Context。可从项目记录继续。"
  fi

  # OpenSpec 依赖按首次选择的流程判定：brief 的 0 是不适用（不是降级警告）；
  # brief 上临时 TEAM_REQUIRE_OPENSPEC=1 或旧流程 require=1 仍逐项检查并给原修法；旧流程 0 仍只是警告。
  check "OpenSpec CLI"
  local os_bin os_ver
  os_bin="$(team_openspec_bin_path)"
  if [ "${TEAM_SPEC_WORKFLOW:-openspec}" = brief ] && [ "${TEAM_REQUIRE_OPENSPEC:-0}" != "1" ]; then
    pass "brief 流程不要求 OpenSpec（TEAM_REQUIRE_OPENSPEC=0 为不适用）"
  elif command -v "$os_bin" >/dev/null 2>&1; then
    os_ver="$(team_readonly_run "$os_bin" --version 2>/dev/null | head -1)"
    pass "${os_ver:-已解析}（$os_bin）"
  elif [ "${TEAM_REQUIRE_OPENSPEC:-1}" = "1" ]; then
    fail "找不到：$os_bin（装上 OpenSpec CLI 并确保在 PATH 里，或设 TEAM_OPENSPEC_BIN；临时可 TEAM_REQUIRE_OPENSPEC=0 降级）"
  else
    warn "找不到：$os_bin（TEAM_REQUIRE_OPENSPEC=0 已降级）"
  fi
  check "OpenSpec 规格目录"
  if [ "${TEAM_SPEC_WORKFLOW:-openspec}" = brief ] && [ "${TEAM_REQUIRE_OPENSPEC:-0}" != "1" ]; then
    pass "brief 流程不要求规格目录"
  elif [ -d "$(team_spec_dir_abs)" ]; then
    pass "$TEAM_SPEC_DIR"
  elif [ "${TEAM_REQUIRE_OPENSPEC:-1}" = "1" ]; then
    fail "缺 $TEAM_SPEC_DIR/：在项目里跑 openspec init --tools none"
  else
    warn "缺 $TEAM_SPEC_DIR/（TEAM_REQUIRE_OPENSPEC=0 已降级）：跑 openspec init --tools none"
  fi

  # JS 运行时（必需依赖，D19）：面板是提交进仓库的 Ink bundle（scripts/panel/panel.js），
  # 跑它要 node/bun/tsx 之一。失败行必须点名解析到的东西（路径或版本），不能把「PATH 里没有」报成「没装」。
  check "JS 运行时 node/bun"
  local js_st js_path js_ver js_detail js_fix
  IFS=$'\t' read -r js_st js_path js_ver js_detail <<< "$(team_js_check)"
  js_fix="装 node ≥ ${TEAM_JS_MIN_NODE_MAJOR} 或 bun ≥ ${TEAM_JS_MIN_BUN_MINOR}；已装但不在 PATH 就设 TEAM_JS_BIN 指向绝对路径；临时可 TEAM_REQUIRE_JS=0 降级 doctor 这一行（面板仍需运行时）"
  case "$js_st" in
    ok) pass "$js_path ($js_ver)" ;;
    missing)
      if [ "${TEAM_REQUIRE_JS:-1}" = "1" ]; then fail "解析不到 node/bun/tsx：$js_fix"
      else warn "解析不到（TEAM_REQUIRE_JS=0 已降级）：$js_fix"; fi ;;
    bad)
      if [ "${TEAM_REQUIRE_JS:-1}" = "1" ]; then fail "TEAM_JS_BIN=$js_path $js_detail：修好它，或改指向可执行的 node/bun"
      else warn "TEAM_JS_BIN=$js_path $js_detail（TEAM_REQUIRE_JS=0 已降级）"; fi ;;
    old)
      if [ "${TEAM_REQUIRE_JS:-1}" = "1" ]; then fail "版本过低：$js_path $js_ver（$js_detail）——升级 node 或 bun"
      else warn "版本过低：$js_path $js_ver（$js_detail；TEAM_REQUIRE_JS=0 已降级）"; fi ;;
    *)
      warn "找到了但版本判不出：${js_path:-?} ${js_ver:-}${js_detail:+（$js_detail）}——确认它能跑 --version" ;;
  esac

  # Standby 与 Reminder 共用这一个 OS 锁；没有 Reminder 的项目也不能缺少它。
  # 已初始化时再对真实 authority.lock 取一次锁：PATH 里有可执行文件不等于这个文件系统支持锁。
  check "状态锁 flock"
  local flock_st flock_path flock_detail flock_probe="" flock_probe_rc=0
  IFS=$'\t' read -r flock_st flock_path flock_detail <<< "$(team_flock_check)"
  case "$flock_st" in
    missing)
      fail "PATH 里没有可执行 flock：安装 util-linux（提供 flock），或把可执行文件放进 PATH；Standby/Reminder 不会无锁写入" ;;
    unusable)
      fail "$flock_path 存在但不可执行或不是普通文件：修复执行权限（chmod +x $(printf '%q' "$flock_path")），或安装 util-linux 并修正 PATH" ;;
    unavailable)
      if [ "${TEAM_REQUIRE_JS:-1}" = "1" ]; then fail "$flock_detail：先修上面的 JS 运行时，再重跑 doctor"
      else warn "$flock_detail（TEAM_REQUIRE_JS=0 已降级）；Standby/Reminder 仍需 JS 与 flock" ; fi ;;
    ok)
      if ! "$flock_path" --version >/dev/null 2>&1; then
        fail "$flock_path 无法执行（--version 失败）：重新安装 util-linux，或修正 PATH 指向可用的 flock；不会无锁降级"
      elif [ -f "$TEAM_MAIN_ROOT/.pi/team/reminder-locator.json" ] && [ -f "$TEAM_STATE_DIR/reminders/authority.lock" ]; then
        flock_probe="$(team_authority_flock_probe 2>&1)" || flock_probe_rc=$?
        if [ "$flock_probe_rc" -eq 0 ]; then
          pass "$flock_path（真实 authority.lock 排他锁可用）"
        else
          fail "真实 authority.lock 加锁失败：$flock_probe；检查 $TEAM_STATE_DIR/reminders 所在文件系统是否支持 flock，修复或迁到支持排他锁的文件系统；不会无锁降级"
        fi
      else
        pass "$flock_path（状态权威尚未初始化；首次 Standby/Reminder 写入会验证文件系统锁）"
      fi ;;
    *) fail "flock 诊断返回未知状态：$flock_st $flock_detail" ;;
  esac

  # M53 · wake 通道的 inotify 余量：额度 + **可证明**的占用 + 一次性注册探针。降级 ≠ 故障 ——
  # 这是环境事实，只警告（fails 不动）并给修法；探针不是 ok 或已知余量低于底线才开口。
  check "inotify 额度"
  local ino_status ino_text
  IFS=$'\t' read -r ino_status ino_text <<< "$(team_inotify_headroom_line)"
  if [ "$ino_status" = "ok" ]; then pass "$ino_text"; else warn "$ino_text"; fi

  # P53/P144 · 磁盘余量（与 inotify 同型的宿主资源行；只警告、不动 fails）—— 实现与读数在 cmd-status.sh：
  # 临时根 + 工作树根，每个被判的文件系统一行（同一个文件系统只印一行）
  team_disk_doctor_rows

  check "容量 / swap 底线"; local avail swapfree swaptotal
    read -r avail swapfree swaptotal <<< "$(team_mem_stats)"
    if [ -n "$avail" ] && [ "${avail:-0}" -gt 0 ] 2>/dev/null; then
      if [ "$TEAM_MIN_FREE_SWAP_MB" -gt 0 ] && [ "$swapfree" -lt "$TEAM_MIN_FREE_SWAP_MB" ]; then
        warn "空闲 swap ${swapfree}MB < 底线 ${TEAM_MIN_FREE_SWAP_MB}MB：现在派单会被拒绝"
      else
        pass "$(team_capacity_line)"
      fi
    else warn "无法探测内存/swap（可设 TEAM_MEMINFO_FILE 指定 meminfo 文件）"; fi

  # M11：PM 窗口名漂移（配置说 A、现场的 PM 在 B）。只在真看得见漂移时开口（干净项目不刷行，
  # 与「迁移指引」同一风格），而且必须把话说到底：up 只认配置，会另开一个 A 窗口 → 两个 PM。
  local pmwin_drift=""
  if team_have_cmd tmux && team_tmux_has_session "$TEAM_SESSION" \
     && ! team_tmux_has_window "$TEAM_SESSION" "$TEAM_PM_WINDOW"; then
    pmwin_drift="$(team_pm_window_drift)"
    if [ -n "$pmwin_drift" ]; then
      check "PM 窗口名"
      warn "配置写的是 '$TEAM_PM_WINDOW'，但 $TEAM_SESSION 里在跑 PM 的窗口叫 '$pmwin_drift'（改名漂移）：先对齐名字再动手 —— $TEAM_CLI up 只认配置，会另开一个 '$TEAM_PM_WINDOW' 窗口（两个 PM）。二选一：tmux rename-window -t $TEAM_SESSION:${pmwin_drift%% *} $TEAM_PM_WINDOW ／ 把配置改成 TEAM_PM_WINDOW=\"${pmwin_drift%% *}\""
    fi
  fi

  check "PM 存活"; local pmstate; pmstate="$(team_pm_state)"
    case "$pmstate" in
      running:*) pass "pi 在运行（${pmstate#running:}）" ;;
      idle:*)    warn "窗口 $TEAM_SESSION:$TEAM_PM_WINDOW 停在 ${pmstate#idle:}：PM 没在跑 → team up" ;;
      unknown:*) warn "窗口 $TEAM_SESSION:$TEAM_PM_WINDOW 里不是 PM（${pmstate#unknown:}）：不算存活 → team up（会替换它）" ;;
      foreign:*) warn "窗口 $TEAM_SESSION:$TEAM_PM_WINDOW 被别的项目的进程占着（cwd=$(team_pane_cwd "$(team_pm_target)" 2>/dev/null || echo '?')）：不覆盖" ;;
      *) if [ -n "$pmwin_drift" ]; then
           warn "PM 窗口 $TEAM_SESSION:$TEAM_PM_WINDOW 不存在，但 '$pmwin_drift' 里跑着 PM（见上一条「PM 窗口名」）→ 先对齐名字，别直接 up"
         else
           warn "PM 窗口 $TEAM_SESSION:$TEAM_PM_WINDOW 不存在 → team up"
         fi ;;
    esac

  # P442 · PM 自我提醒工具：证据只来自当前扩展自己发布的注册/错误记录，并与活进程和启动记录核对。
  # 查不到另一个 Pi 进程里的工具表，所以缺失/过期/不匹配只能报 unknown，不能报加载失败或成功。
  check "PM 提醒工具"
  local remind_runner remind_runtime="" remind_inspect_rc=0
  remind_runner="$(team_js_runner)"
  if [ -n "$remind_runner" ] && { [[ "$pmstate" == running:* ]] || [ -f "$TEAM_STATE_DIR/remind-tool/current.json" ]; }; then
    remind_runtime="$(team_readonly_run "$remind_runner" -e '
      import(require("node:url").pathToFileURL(process.argv[1]).href).then(m => {
        const [root,state,config,session,window,skill] = process.argv.slice(2);
        const r = m.inspectRemindCapability({root,state,config,session,window,skill});
        console.log(`${r.state} ${r.reason}; at=${r.at || "unknown"}; loaded=${r.loaded || "unknown"}; disk=${r.disk || "unknown"}`);
      }).catch(e => { console.error(`capability diagnostic unavailable: ${e.code || e.name}`); process.exitCode=1 })
      ' "$TEAM_SKILL_DIR/scripts/remind-capability.mjs" "$TEAM_MAIN_ROOT" "$TEAM_STATE_DIR" "${TEAM_CONFIG:-${TEAM_CONFIG_FILE:-}}" "$TEAM_SESSION" "$TEAM_PM_WINDOW" "$TEAM_SKILL_DIR")" || remind_inspect_rc=$?
  fi
  if [ -n "$(team_trim "${TEAM_PM_CMD:-}${TEAM_PM_BIN:-}")" ]; then
    warn "unknown：自定义 PM adapter 不支持 team_remind 能力证据"
  elif [[ "$remind_runtime" == error\ * ]]; then
    # A live extension can diagnose a bad generated session/window even though that same config hides the PM pane.
    warn "$remind_runtime"
  elif [[ "$pmstate" != running:* ]]; then
    warn "not-running：PM 未在运行（$pmstate）"
  elif [ -z "$remind_runner" ]; then
    warn "unknown：无可用 JS 运行时，未核实注册证据"
  elif [ "$remind_inspect_rc" -eq 0 ] && [ -n "$remind_runtime" ]; then
    case "$remind_runtime" in
      ready\ *) pass "$remind_runtime" ;;
      *) warn "$remind_runtime" ;;
    esac
  else warn "unknown：注册证据诊断执行失败（未当作启用或加载失败）"; fi

  # M46 · 投递通道：PM 没有 inbox-watch 注册时，通知会退回输入框粘贴慢路径 —— 这条降级必须看得见。
  # 只在「内置 Pi 的 PM」这条 lane 上判（自定义 PM CLI 不吃这个扩展，绝不劝告）；PM 没在跑且
  # 没有活痕迹时不刷行（没有可降级的目标）；注册在 → pass 一行，让人知道快路径真的连着。
  if [ -z "${TEAM_PM_CMD:-}${TEAM_PM_BIN:-}" ]; then
    local watch_dbg
    watch_dbg="$(team_inbox_watch_degraded_line "$(team_pm_target)" "$pmstate" 2>/dev/null || true)"
    if [ -n "$watch_dbg" ]; then
      check "投递通道 inbox-watch"; warn "$watch_dbg"
    elif [ "${pmstate#running:}" != "$pmstate" ]; then
      check "投递通道 inbox-watch"; pass "PM 会话已注册（通知走收件箱唤醒，不碰输入框）"
    fi
  fi

  # Disk, directed launch and actual process registration are separate evidence; disk mtimes are not runtime proof.
  check "关键回复磁盘"
  if [ -f "$TEAM_SKILL_DIR/extension/team-reply.ts" ] && [ -f "$TEAM_SKILL_DIR/scripts/reply-capture.mjs" ]; then
    pass "捕获源码存在（不代表当前 PM 已加载）"
  else warn "捕获源码缺失"; fi
  check "关键回复启动"
  if [ -z "$(team_trim "${TEAM_PM_CMD:-}")" ]; then
    pass "内置 Pi 启动定向注入 team-reply；旧进程未带 -e 时 /reload 不会补入口，须获权重启"
  else warn "自定义 PM 命令不注入捕获扩展，首版不承诺兼容"; fi
  check "关键回复运行"
  local reply_runner reply_runtime
  reply_runner="$(team_js_runner)"
  if [ -z "$reply_runner" ]; then
    warn "unknown：无可用 JS 运行时，未核实 live 注册"
  elif reply_runtime="$(team_readonly_run "$reply_runner" -e '
    import(require("node:url").pathToFileURL(process.argv[1]).href).then(m => {
      const [root,state,config,session,window,skill] = process.argv.slice(2);
      const r = m.inspectRuntime({root,state,config,session,window,skill});
      console.log(`${r.state} disk=${r.disk || "unknown"} loaded=${r.loaded || "unknown"} generation=${r.generation || "unknown"}; ${r.reason}`);
    }).catch(e => { console.error(`runtime diagnostic unavailable: ${e.code || e.name}`); process.exitCode=1 })
    ' "$TEAM_SKILL_DIR/scripts/reply-capture.mjs" "$TEAM_MAIN_ROOT" "$TEAM_STATE_DIR" "${TEAM_CONFIG:-${TEAM_CONFIG_FILE:-}}" "$TEAM_SESSION" "$TEAM_PM_WINDOW" "$TEAM_SKILL_DIR")"; then
    case "$reply_runtime" in ready\ *) pass "$reply_runtime" ;; *) warn "$reply_runtime" ;; esac
  else warn "unknown：live 注册诊断执行失败（未当作启用）"; fi

  check "巡检（pulse）"; local legacy_note; legacy_note="$(team_pulse_legacy_suffix)"
    case "$(team_pulse_state)" in
      off) warn "没在跑 → $TEAM_CLI pulse up（pulse 由 PM 配置）$legacy_note" ;;
      *)   pass "$(team_pulse_state_text)$legacy_note" ;;
    esac

  # forge：不探测、不假设（v1.12.0 起 skill 与 forge 完全解耦）
  # PM 自己用 git / curl / gh / glab / 网页；这里只把项目登记的标签打出来，缺命令行工具不算问题。
  check "forge"; case "$TEAM_VCS" in
      local|"") pass "local（不依赖 forge；合并由 PM 用 git 完成）" ;;
      *)        pass "$TEAM_VCS（仅登记：PM 自己用 git/curl/任意 CLI 调 forge，skill 不参与）" ;;
    esac

  check "保护分支"; if team_git rev-parse --verify -q "$TEAM_PROTECTED_BRANCH" >/dev/null; then
      pass "$TEAM_PROTECTED_BRANCH @ $(team_git rev-parse --short "$TEAM_PROTECTED_BRANCH")"
    else warn "本地没有分支 $TEAM_PROTECTED_BRANCH（配置对吗？）"; fi

  check "gitignore"; local missing=0 e
    for e in ".pi/team/state/" "$TEAM_DOCS_DIR/inbox/" "${TEAM_WORKTREES_DIR}/"; do
      grep -qxF "$e" "$TEAM_MAIN_ROOT/.gitignore" 2>/dev/null || missing=$((missing + 1))
    done
    if [ "$missing" -eq 0 ]; then pass "临时目录已忽略"; else warn "$missing 条未忽略（收件箱/worktree 会被误提交）"; fi

  # R5（P40）：项目本地 skill 安装（team init 装到 <main>/.pi/skills/）—— 没装**不刷行**（Pi 包安装、
  # ~/.agents/skills 软链、settings 的 skills 条目都不该被唠叨）；漂移（别源软链 / 旧副本 / 读不到
  # SKILL.md）warn 并给一行修法，**永不 fail**（与「陈旧会话版本」同一条 warn-don't-fail 线）。
  local skill_row; skill_row="$(team_project_skill_install_row)"
  if [ -n "$skill_row" ]; then
    check "项目 skill 安装"
    case "$skill_row" in
      pass\ *) pass "${skill_row#pass }" ;;
      warn\ *) warn "${skill_row#warn }" ;;
    esac
  fi

  # P270：项目本地的 `/team` 扩展（同一条 warn-don't-fail 线，同一个「没装就不刷行」的口径）。
  local ext_row; ext_row="$(team_project_extension_install_row)"
  if [ -n "$ext_row" ]; then
    check "/team 扩展安装"
    case "$ext_row" in
      pass\ *) pass "${ext_row#pass }" ;;
      warn\ *) warn "${ext_row#warn }" ;;
    esac
  fi

  check "陈旧 state"; local stale=0 a w
    for a in $(team_agents); do
      w="$(team_state_get "$a" window "$a")"
      if [ -f "$TEAM_STATE_DIR/$a.env" ] && ! team_tmux_has_window "$TEAM_SESSION" "$w"; then stale=$((stale + 1)); fi
    done
    if [ "$stale" -eq 0 ]; then pass "干净"; else warn "$stale 个 agent 的 state 与 tmux 不一致（roster 会自动清理）"; fi

  # 迁移/升级指引（M7.1）：只在真的需要迁移时多打一行，指向 references/migration.md（不新增子命令）。
  local mig; mig="$(team_migration_reasons)"
  if [ -n "$mig" ]; then
    check "迁移指引"; warn "$mig：读 $TEAM_SKILL_DIR/references/migration.md（重命名 / 已删命令 / 必需依赖 / 行为变更 / 升级配方 / 回滚）"
  fi

  # P417：skill 比这台 PM 新吗？由「PM 进程启动时刻 vs skill 文件最近 mtime」推导，不维护任何记录。
  # 磁盘比进程新才说话（给出那个时间与 /reload）；没有 PM 在跑时不谈会话；都没问题就整行不出现。
  local skill_stale; skill_stale="$(team_skill_stale_line)"
  if [ -n "$skill_stale" ]; then
    check "skill 新鲜度"; warn "$skill_stale"
  fi


  printf '\n'
  if [ "$fails" -gt 0 ]; then team_err "doctor: $fails 项失败 / $warns 项警告"; return 1; fi
  if [ "$warns" -gt 0 ]; then team_warn "doctor: 0 项失败 / $warns 项警告（可继续）"; return 0; fi
  team_ok "doctor: 全部通过"
}
