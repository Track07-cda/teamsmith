#!/usr/bin/env bash
# teamsmith · bootstrap：一条命令把项目初始化到“可以派单”的状态（幂等，可反复跑）
#
# 设计给 PM 用：PM 在新项目里被启动后的第一件事就是跑它。它会
#   ① 探测当前 tmux session（PM 自己就在里面）→ 写进配置；PM 窗口名一律用约定（pm，M11）   ② init 配置 + 文档骨架 + AGENTS 段落
#   ③ 按名册建 agent worktree                                    ④ 起巡检窗口（PM 负责配置 pulse）
#   ⑤ 打印“下一步清单”（PM 照做即可开始派单）
#
# 不碰远端：不 push、不建 issue、不改仓库设置。

# ---------------------------------------------------------------- 项目契约的唯一底层写入口
#
# 契约 `.pi/team/config.sh` 的字节只从这里改（`team config set` 是它唯一的命令面；bootstrap/init 也走它）。
# 加固前的实测缺陷（P21 设计 §Context）：改写行的行内注释被吃掉、缺尾换行的文件上追加会粘行、
# 值原样塞进双引号（`'$(touch PWNED)'` 被 source 时执行）、值里的 `"` 静默变义、结尾反斜杠写出
# `bash -n` 都过不了的文件而函数仍返回 0。现在的契约：
#   * 只替换匹配到的那一整行，其余字节逐字保留（注释/空行/顺序）；行内注释按「引号外的第一个 #」
#     扫描后原样接回（值的引号没闭合 = 当成没有注释，绝不截断）。
#   * 缺尾换行时先补一个再追加新行，绝不与上一行粘连。
#   * 值的形态由写入器产生：KEY='value'（form=export 的键写 export KEY='value'），值里的 ' 写成 '\''；
#     换行、`#` 一律拒绝；notify 扩展那 8 个扁平读取器解析的键出现 ' 也拒绝（那个读取器没有转义）。
#   * 原子写：同目录临时文件 → bash -n 复核 → 保留权限 → mv；任何失败都留下原字节、不留临时文件。
# 返回 0 = 已写入；非 0 = 拒绝/写失败（原因在 stderr）。
team_config_set_in_file() {
  if [ "${TEAM_CONFIG_LOCKED:-0}" = 1 ]; then team_config_set_in_file_unlocked "$@"
  else team_with_lock "config:$(team_config_lock_canon "$1")" team_config_locked_call team_config_set_in_file_unlocked "$@"; fi
}
team_config_set_in_file_unlocked() { # <file> <KEY> <value> [remove]
  local f="$1" k="$2" v="${3-}" remove="${4:-}"
  [ -n "$f" ] && [ -n "$k" ] || { printf 'config writer: 缺少文件或键名\n' >&2; return 1; }
  case "$k" in
    ''|[!A-Za-z_]*|*[!A-Za-z0-9_]*) printf 'config writer: 非法键名 %s\n' "$k" >&2; return 1 ;;
  esac
  case "$v" in
    *$'\n'*) printf 'config writer: %s 的值含换行：契约是单行 KEY=value 文件\n' "$k" >&2; return 1 ;;
    *'#'*)   printf 'config writer: %s 的值含 #：notify 扩展的扁平读取器会从这里截断\n' "$k" >&2; return 1 ;;
  esac
  if [ "$(type -t team_config_flat_key 2>/dev/null || true)" = "function" ] && team_config_flat_key "$k" \
     && case "$v" in *"'") true ;; *) false ;; esac; then
    printf 'config writer: %s 的值含单引号，而 notify 扩展的读取器没有转义：拒写\n' "$k" >&2
    return 1
  fi

  # 符号链接：写它指向的目标，绝不把链接换成普通文件
  local target="$f"
  if [ -L "$f" ]; then
    target="$(readlink -f "$f" 2>/dev/null || true)"
    [ -n "$target" ] || { printf 'config writer: %s 是符号链接但解析不到目标\n' "$f" >&2; return 1; }
  fi
  if [ ! -f "$target" ] || [ ! -r "$target" ]; then
    printf 'config writer: 目标不存在或不可读（不预建空文件）：%s\n' "$target" >&2
    return 1
  fi

  local form=""
  if [ "$(type -t team_config_key_form 2>/dev/null || true)" = "function" ]; then
    [ "$(team_config_key_form "$k" 2>/dev/null || true)" = "export" ] && form="export "
  fi
  local quoted; quoted="$(printf '%s' "$v" | sed -e "s/'/'\\\\''/g")"

  local had_nl=0
  [ -s "$target" ] && [ "$(tail -c 1 "$target" | od -An -c | tr -d ' \n')" = '\n' ] && had_nl=1

  local -a lines=() out=()
  if ! mapfile -t lines < "$target"; then
    printf 'config writer: 读取原文件失败，原文件未动：%s\n' "$target" >&2
    return 1
  fi
  local line found=0 comment newline
  for line in "${lines[@]:-}"; do
    [ -n "$line" ] || { out+=(""); continue; }
    if [ "$found" = "0" ] && [[ "$line" =~ ^[[:space:]]*(export[[:space:]]+)?$k= ]]; then
      found=1
      comment="$(printf '%s' "$line" | team_config_inline_comment_of_line)"
      if [ "$remove" = remove ]; then
        [ -z "$comment" ] || out+=("$comment")
      else
        newline="${form}${k}='${quoted}'${comment}"
        out+=("$newline")
      fi
    else
      out+=("$line")
    fi
  done
  if [ "$found" = "0" ] && [ "$remove" != remove ]; then
    newline="${form}${k}='${quoted}'"
    out+=("$newline")
    had_nl=1
  fi

  local dir tmp
  dir="$(dirname "$target")"
  tmp="$(mktemp "$dir/.config-set.XXXXXX")" || { printf 'config writer: 无法创建独占临时文件于 %s\n' "$dir" >&2; return 1; }
  local blob="" _i _last
  _last=$((${#out[@]} - 1))
  for _i in "${!out[@]}"; do
    if [ "$_i" -lt "$_last" ] || [ "$had_nl" = "1" ]; then blob+="${out[$_i]}"$'\n'
    else blob+="${out[$_i]}"; fi
  done
  if ! printf '%s' "$blob" > "$tmp"; then
    printf 'config writer: 无法完整写入临时文件，原文件未动：%s\n' "$tmp" >&2
    rm -f -- "$tmp"
    return 1
  fi
  local mode=""
  if [ -e "$target" ]; then mode="$(stat -c %a "$target" 2>/dev/null || stat -f %Lp "$target")" || mode=""; fi
  if [ -n "$mode" ]; then
    if ! chmod "$mode" "$tmp"; then
      printf 'config writer: 临时文件权限设置失败，原文件未动\n' >&2
      rm -f -- "$tmp"
      return 1
    fi
  fi

  if ! bash -n "$tmp" 2>/dev/null; then
    printf 'config writer: 新内容过不了 bash -n，原文件未动（值：%s）\n' "$k" >&2
    rm -f "$tmp"
    return 1
  fi
  if ! mv -- "$tmp" "$target"; then
    printf 'config writer: mv 失败，原文件未动（%s）\n' "$target" >&2
    rm -f "$tmp"
    return 1
  fi
  return 0
}

# 把「当前窗口」改名成 PM 窗口名（M11）。只在已经证明过这个窗口属于本项目、且目标名没被别的窗口占着时
# 才调用；空目标一律拒绝 —— tmux 的 `-t ""` 等于「当前窗口」，一个空变量就能改错别人的窗口（M6.3 那族）。
team_bootstrap_rename_pm_window() { # <session> <from> <to>
  local sess="${1:-}" from="${2:-}" to="${3:-}"
  [ -n "$sess" ] && [ -n "$from" ] && [ -n "$to" ] || return 1
  tmux rename-window -t "$sess:$from" "$to" 2>/dev/null
}

team_detect_install_cmd() {
  [ -n "${TEAM_INSTALL_CMD:-}" ] && { printf '%s' "$TEAM_INSTALL_CMD"; return 0; }
  local root="$TEAM_MAIN_ROOT"
  if [ -f "$root/pnpm-lock.yaml" ]; then printf 'pnpm install --frozen-lockfile'
  elif [ -f "$root/yarn.lock" ]; then printf 'yarn install --frozen-lockfile'
  elif [ -f "$root/bun.lockb" ] || [ -f "$root/bun.lock" ]; then printf 'bun install --frozen-lockfile'
  elif [ -f "$root/package-lock.json" ]; then printf 'npm ci'
  elif [ -f "$root/pyproject.toml" ] || [ -f "$root/requirements.txt" ]; then printf 'pip install -e . 2>/dev/null || pip install -r requirements.txt'
  elif [ -f "$root/go.mod" ]; then printf 'go mod download'
  else printf ''
  fi
}

team_cmd_bootstrap() {
  local agents="" session="" pmwin="" with_pulse=1 print_only=0
  local task_models="" pm_model="" task_models_set=0 pm_model_set=0 workflow="" workflow_set=0
  team_init_config_paths_check bootstrap "$TEAM_MAIN_ROOT/.pi/team/config.sh" || return $?
  while [ $# -gt 0 ]; do
    case "$1" in
      --agents) agents="${2:?}"; shift 2 ;;
      --create-worktrees) TEAM_CREATE_WORKTREE=1; shift ;;
      --session) session="${2:?}"; shift 2 ;;
      --pm-window) pmwin="${2:?}"; shift 2 ;;
      --task-models) task_models="${2:?}"; task_models_set=1; shift 2 ;;
      --pm-model) pm_model="${2:?}"; pm_model_set=1; shift 2 ;;
      --model|--default-model)
        team_init_retired_model_flag bootstrap "$1" "$TEAM_CONFIG"
        return 2 ;;
      --no-pulse) with_pulse=0; shift ;;
      --no-watchdog) with_pulse=0; shift ;;   # 旧旗标（别名期保留到 v2.0.0）：与 --no-pulse 同义
      --print) print_only=1; shift ;;
      --workflow)
        if [ "$#" -lt 2 ] || [ -z "${2:-}" ] || [ "${2#-}" != "${2:-}" ]; then
          team_err "bootstrap: --workflow 需要一个值（仅首次可选 brief；缺省为 openspec）"; return 2
        fi
        [ "$workflow_set" = 0 ] || { team_err "bootstrap: --workflow 不能重复指定"; return 2; }
        workflow="$2"; workflow_set=1; shift 2 ;;
      -*) team_usage_die "bootstrap: 未知参数 $1" ;;
      *) team_usage_die "bootstrap: 多余参数 $1" ;;
    esac
  done

  team_git rev-parse --show-toplevel >/dev/null 2>&1 || team_die "当前目录不在 git 仓库内"
  local project; project="$(basename "$TEAM_MAIN_ROOT")"
  local had_config=0; [ -n "$TEAM_CONFIG" ] && had_config=1
  local main_cfg_json="$TEAM_MAIN_ROOT/.pi/team/config.json"
  if [ "$workflow_set" = 1 ]; then
    if [ "$workflow" != brief ]; then team_err "bootstrap: --workflow 只接受 brief（默认 openspec 无需传参）；收到：$workflow"; return 2; fi
    if [ "$had_config" = 1 ] || [ -e "$TEAM_MAIN_ROOT/.pi/team/config.sh" ] || [ -L "$TEAM_MAIN_ROOT/.pi/team/config.sh" ] \
       || [ -e "$main_cfg_json" ] || [ -L "$main_cfg_json" ]; then
      team_err "bootstrap: --workflow 只用于首次创建；项目已有配置或流程 JSON，不能切换流程（--print 也不接受）"
      return 4
    fi
  fi
  local spec_workflow="openspec" req_openspec="1"
  if [ "$had_config" = 1 ]; then
    # 已有项目流程由主根 JSON（paired）或旧项目规则决定，不在此扫描 Bash 文本
    spec_workflow="${TEAM_SPEC_WORKFLOW:-openspec}"
    local _prev_raw=""
    if _prev_raw="$(team_config_file_value "$TEAM_CONFIG" TEAM_REQUIRE_OPENSPEC)" && [ -n "$_prev_raw" ]; then
      case "$_prev_raw" in 0) req_openspec="0" ;; *) req_openspec="1" ;; esac
    else
      req_openspec="$([ "$spec_workflow" = brief ] && printf 0 || printf 1)"
    fi
  else
    spec_workflow="${workflow:-openspec}"
    [ "$spec_workflow" != brief ] || req_openspec="0"
  fi

  # ⓪ 模型策略闸门（P235）：退休键/非法策略/缺失输入都在**任何写入**（install/账本/worktree/pulse）
  #    之前停住；--print 只诊断、不写。已有合法新策略允许不带输入重入（保留策略）。
  if [ "$had_config" = "1" ]; then
    local legacy_keys; legacy_keys="$(team_config_legacy_model_keys "$TEAM_CONFIG")"
    if [ -n "$legacy_keys" ]; then
      team_err "bootstrap: $TEAM_CONFIG 还在用退休的模型键（$(printf '%s' "$legacy_keys" | tr '\n' ' ')）—— 任何写入之前停住"
      team_dim "  项目模型策略是破坏式升级：bootstrap 不是迁移路径（init --force 也不是）"
      team_legacy_model_route_lines "$TEAM_CONFIG"
      return 1
    fi
  fi
  local _policy _prc=0 first_run=0
  if [ "$had_config" = 0 ]; then first_run=1; fi
  _policy="$(team_init_model_policy_resolve "$TEAM_CONFIG" "$task_models" "$pm_model" "$task_models_set" "$pm_model_set" bootstrap "$first_run")" || _prc=$?
  case "$_prc" in
    5)
      if [ "$print_only" = 0 ]; then
        team_err "$(team_init_missing_model_text bootstrap "$task_models" "$pm_model" 1)"
        return 4
      fi ;;
    0) ;;
    *) return "$_prc" ;;
  esac
  # Command substitution drops trailing newlines; leave room for an empty second line in an incomplete plan.
  { IFS= read -r task_models; IFS= read -r pm_model; } <<< "$_policy"$'\n'
  # 已有配置（不带 --force）原样保留：显式输入与现有策略不同就拒绝，不静默忽略。
  if [ "$had_config" = "1" ] && [ -n "$task_models" ]; then
    local cur_map cur_pm
    cur_map="$(team_config_file_value "$TEAM_CONFIG" TEAM_TASK_MODELS 2>/dev/null || true)"
    cur_pm="$(team_config_file_value "$TEAM_CONFIG" TEAM_PM_MODEL 2>/dev/null || true)"
    if [ "$task_models_set" = "1" ] && [ "$task_models" != "$cur_map" ]; then
      team_err "bootstrap: 现有配置会被保留，但 --task-models 与现有映射不同 —— 不静默忽略"
      team_dim "  改一个类别：$TEAM_CLI config set-task-model <category> <model>；整映射：$TEAM_CLI config set TEAM_TASK_MODELS '<完整映射>' --yes"
      return 4
    fi
    if [ "$pm_model_set" = "1" ] && [ "$pm_model" != "$cur_pm" ]; then
      team_err "bootstrap: 现有配置会被保留，但 --pm-model 与现有值不同 —— 不静默忽略"
      team_dim "  改 PM 模型：$TEAM_CLI config set TEAM_PM_MODEL '<provider/model>' --yes"
      return 4
    fi
  fi

  # ① 探测 PM 自己所在的 tmux session/窗口
  local det_sess="" det_win="" det_cwd=""
  if [ -n "${TMUX:-}" ] && team_have_cmd tmux; then
    det_sess="$(tmux display-message -p '#{session_name}' 2>/dev/null || true)"
    det_win="$(tmux display-message -p '#{window_name}' 2>/dev/null || true)"
    det_cwd="$(tmux display-message -p '#{pane_current_path}' 2>/dev/null || true)"
    # 探测守卫：只有当「当前 tmux pane 的目录就在本项目里」时才认这个 session。
    # 否则（例如测试/门禁在别的项目的 pane 里跑）会把别人的 session 当成自己的场地 ——
    # v1.11.3 实测：smoke 因此把 PM 自己的 session 当成了测试目标。
    case "${det_cwd:-}" in
      "$TEAM_MAIN_ROOT"/*|"$TEAM_MAIN_ROOT") ;;
      *) [ -n "$det_cwd" ] && { det_sess=""; det_win=""; } ;;
    esac
  fi
  session="${session:-${det_sess:-$TEAM_SESSION}}"
  # M11：PM 窗口名是**约定**（TEAM_PM_WINDOW，默认 pm），不是「当前窗口碰巧叫什么」。
  # 旧写法 ${pmwin:-${det_win:-$TEAM_PM_WINDOW}} 把现场当成了约定：配置里写下「当时正好是这样」的名字
  # （本项目实测写进去过 pi），窗口后来一改名，配置和现场就互相撒谎 —— 面板报「PM 窗口缺失」而 PM
  # 明明活着，照着提示 up 还会另开一个窗口（两个 PM）。--pm-window 是人给的约定，照给。
  pmwin="${pmwin:-${TEAM_PM_WINDOW:-pm}}"
  # 现场对齐：当前窗口不叫 pmwin 时把账当场结清 —— 属于本项目、目标名没被占、而且目标就是约定名 pm
  # 时顺手改名；其它情形只把确切的命令打出来，不替人搬窗口。
  local rename_cmd="" rename_note="" defer_rename=0 defer_from_win="" defer_win_id=""
  if [ -n "$det_win" ] && [ "$det_win" != "$pmwin" ]; then
    rename_cmd="tmux rename-window -t $session:$det_win $pmwin"
    if [ "$print_only" = "1" ]; then
      rename_note="当前窗口叫 $det_win ≠ PM 窗口 $pmwin（--print：只看计划）"
    elif [ "$det_sess" != "$session" ]; then
      rename_note="当前窗口叫 $det_win（属于 $det_sess），不是要写的 $session：不代改"
    elif team_tmux_has_window "$session" "$pmwin"; then
      rename_note="当前窗口叫 $det_win，但 $session:$pmwin 已经有窗口了：不代改"
    elif [ "$pmwin" != "pm" ]; then
      rename_note="当前窗口叫 $det_win ≠ 配置里的 PM 窗口 $pmwin：不代改（约定名是 pm）"
    elif [ "$had_config" != 1 ]; then
      # 首次创建：配置对未成功发布前不改窗口名（失败或输掉并发不改现场；普通重入仍走上面即时分支保留原行为）
      # 同时记录当前 pane 所属窗口的唯一 window_id（不依赖可重名窗口名定位）
      local defer_pane_info="" _w_id="" _w_name="" _w_sess=""
      if [ -n "${TMUX_PANE:-}" ]; then
        defer_pane_info="$(tmux display-message -p -t "$TMUX_PANE" '#{window_id}|#{window_name}|#{session_name}' 2>/dev/null)" || defer_pane_info=""
      fi
      IFS='|' read -r _w_id _w_name _w_sess <<< "$defer_pane_info"
      if [ -n "$_w_id" ] && [ "$_w_name" = "$det_win" ] && [ "$_w_sess" = "$session" ]; then
        defer_rename=1; defer_from_win="$det_win"; defer_win_id="$_w_id"
        rename_note="当前窗口叫 $det_win，将在首次配置对发布成功后改名为 $pmwin（--print 不改名）"
      else
        rename_note="当前窗口（$det_win）未能确认所属唯一 window_id，不自动代改；可稍后手动运行：$rename_cmd"
      fi
    elif team_bootstrap_rename_pm_window "$session" "$det_win" pm; then
      rename_note="当前窗口 $det_win → pm（PM 窗口名是约定，不跟着现场走）"
      rename_cmd=""
    else
      rename_note="当前窗口叫 $det_win，改名失败：请手动改名"
    fi
  fi
  agents="${agents:-${TEAM_AGENTS:-dev}}"
  local gates; gates="$(team_detect_gates)"
  local install_cmd; install_cmd="$(team_detect_install_cmd)"
  local vcs; vcs="$(team_detect_vcs)"

  team_hdr "teamsmith bootstrap · $project"
  printf '  仓库        %s\n' "$TEAM_MAIN_ROOT"
  printf '  tmux        %s:%s%s\n' "$session" "$pmwin" \
     "$([ -n "$det_sess" ] && echo '（探测自当前窗口）' || ([ -n "${TMUX:-}" ] && echo '（当前窗口不属于本项目 → 用配置/项目名）' || echo ''))"
  if [ -n "$rename_note" ]; then printf '      %s\n' "$rename_note"; fi
  if [ -n "$rename_cmd" ]; then printf '      %s\n' "改名：$rename_cmd"; fi
  printf '  名册        %s\n' "$agents"
  local _eff_req="$req_openspec" _ep _ekey _eval=""
  if [ "$had_config" = 1 ]; then
    _eff_req="${TEAM_REQUIRE_OPENSPEC:-$req_openspec}"
  else
    for _ep in ${_TEAM_ENTRY_ENV_PAIRS[@]+"${_TEAM_ENTRY_ENV_PAIRS[@]}"}; do
      _ekey="${_ep%%=*}"
      if [ "$_ekey" = TEAM_REQUIRE_OPENSPEC ]; then _eval="${_ep#*=}"; [ -n "$_eval" ] && _eff_req="$_eval"; fi
    done
  fi
  local _req_extra=""
  if [ "$_eff_req" != "$req_openspec" ]; then _req_extra="；当次有效 ${_eff_req}"; fi
  printf '  工作流      %s（TEAM_REQUIRE_OPENSPEC=%s%s；来源 %s）\n' "$spec_workflow" "$req_openspec" "$_req_extra" "$([ "$had_config" = 1 ] && printf '%s' "${TEAM_WORKFLOW_SOURCE:-legacy}" || printf '首次写入 %s' "$main_cfg_json")"
  printf '  任务类型模型  %s\n' "${task_models:-缺少 --task-models}"
  printf '  PM 模型      %s\n' "${pm_model:-缺少 --pm-model}"
  printf '  版本控制    %s ｜ 门禁 %s ｜ 安装 %s\n' "$vcs" "${gates:-<无>}" "${install_cmd:-<无>}"
  printf '  巡检        %s\n' "$([ "$with_pulse" = "1" ] && echo "tmux 窗口 $(team_slug "$session" 2>/dev/null || echo ''):$(team_pulse_window)（同 session）" || echo '跳过')"

  if [ "$print_only" = "1" ]; then
    printf '\n（--print：只看计划，什么都没改）\n'
    printf '计划步骤：\n'
    if [ "$had_config" = 1 ]; then
      printf '  1. 保留项目配置：%s\n' "$TEAM_CONFIG"
    elif [ "$_prc" = 5 ]; then
      printf '  1. 初始化待补齐模型\n     %s\n' "$(team_init_missing_model_text bootstrap "$task_models" "$pm_model" 1)"
    else
      if [ "$workflow_set" = 1 ]; then
        printf '  1. %s init --session %q --pm-window %q --agents %q --vcs %q --task-models %q --pm-model %q --workflow %q\n' \
          "$TEAM_CLI" "$session" "$pmwin" "$agents" "$vcs" "$task_models" "$pm_model" "$workflow"
      else
        printf '  1. %s init --session %q --pm-window %q --agents %q --vcs %q --task-models %q --pm-model %q\n' \
          "$TEAM_CLI" "$session" "$pmwin" "$agents" "$vcs" "$task_models" "$pm_model"
      fi
    fi
    printf '  1b. 把 skill 与 /team 扩展装进项目 %s 与 %s（%s init 的同一实现；已存在则 skip —— 老项目的升级路径）\n' '.pi/skills/' '.pi/extensions/' "$TEAM_CLI"
    # 检查与安装命令按下方两处独立写入条件分别预告（各自只在自己的值当前为空且检出值非空时才写）
    if [ -z "${TEAM_GATES:-}" ] && [ -n "$gates" ]; then
      printf '  2a. 写入检出的 TEAM_GATES=%s 到 %s\n' "$gates" "${TEAM_CONFIG:-.pi/team/config.sh}"
    else
      printf '  2a. 保留现有 TEAM_GATES（当前非空或无需补写）\n'
    fi
    if [ -z "${TEAM_INSTALL_CMD:-}" ] && [ -n "$install_cmd" ]; then
      printf '  2b. 写入检出的 TEAM_INSTALL_CMD=%s 到 %s\n' "$install_cmd" "${TEAM_CONFIG:-.pi/team/config.sh}"
    else
      printf '  2b. 保留现有 TEAM_INSTALL_CMD（当前非空或无可推断安装命令）\n'
    fi
    if [ "${TEAM_CREATE_WORKTREE:-0}" = "1" ]; then
      printf '  3. --create-worktrees 已指定：为每个 agent 实际代建工作树（%s）\n' "$(printf '%s ' $agents)"
    else
      printf '  3. 仅打印以下 git worktree add 命令（默认不代建；--create-worktrees 才代建）：\n'
      local _pa _pwt
      for _pa in $agents; do
        _pwt="$TEAM_MAIN_ROOT/$(team_agent_worktree "$_pa" | sed "s|^$TEAM_MAIN_ROOT/||")"
        printf '      git -C %s worktree add -b %s %s %s\n' "$TEAM_MAIN_ROOT" "$(team_agent_branch "$_pa")" "$_pwt" "$TEAM_PROTECTED_BRANCH"
      done
    fi
    if [ "$with_pulse" = "1" ]; then
      printf '  4. %s pulse up（巡检窗口：同 session 的 %s 窗口跑 monitor + 定时巡检）\n' "$TEAM_CLI" "$(team_pulse_window)"
    else
      printf '  4. 跳过巡检（--no-pulse 生效，不执行 pulse up）\n'
    fi
    printf '  5. 打印下一步清单\n'
    return 0
  fi

  # ② init（幂等：已有配置不动，只补文档骨架/AGENTS 段落/.gitignore）
  if [ "$had_config" = "1" ]; then
    team_dim "  配置已存在：$TEAM_CONFIG（保留你的设置）"
    # 升级路径（P40）：config 在时 init 被整段跳过 —— 项目本地 skill 仍要装，走同一个实现
    # （cmd-init.sh 的 team_init_install_skills）；冲突会响亮失败，不静默替换。
    team_init_install_skills || return 1
  else
    # 原首次计划经内部函数第一个位置参数传给 team_cmd_init_run（普通 init 调用 team_cmd_init 恒传空，不经环境或新 CLI 选项）；
    # 内部关键写步骤均有显式 || 返回，此处配合 `|| return $?` 使 set -e 与条件调用上下文都在失败时立即停止，不改窗口名。
    # 裸调用让入口顶层 set -e 覆盖内部中间失败（不加 || 左侧包装；内部关键步骤另有显式 || return 保护条件调用方）
    team_cmd_init_run "$spec_workflow" --session "$session" --pm-window "$pmwin" --agents "$agents" --vcs "$vcs" ${gates:+--gates "$gates"} --task-models "$task_models" --pm-model "$pm_model"
    # team_cmd_init 首次真写后已只读核对磁盘 JSON 与 Bash 并刷新已核快照；此处再核版本未变（裸调用不走 || 避免禁用内部 set -e）
    team_workflow_version_recheck
    local _saved_req _json_wf
    _saved_req="$(team_config_file_value "$TEAM_CONFIG" TEAM_REQUIRE_OPENSPEC)" || _saved_req=""
    _json_wf="$(team_workflow_json_read "$main_cfg_json")" || return 1
    if [ "$_json_wf" != "$spec_workflow" ] || [ "$_saved_req" != "$req_openspec" ] || [ "${TEAM_SPEC_WORKFLOW:-}" != "$spec_workflow" ]; then
      team_err "bootstrap: 首次写入后重读流程 JSON/诊断不一致（JSON $_json_wf / Bash 诊断 ${_saved_req:-空} / 加载流程 ${TEAM_SPEC_WORKFLOW:-空}，期望 $spec_workflow / $req_openspec）"
      return 1
    fi
    # 首次配置对已发布且读回一致后才做窗口改名：按当时记录的 window_id 重查真实窗口，核对会话与当前名字未变、目标名查询成功且空闲
    if [ "$defer_rename" = 1 ] && [ -n "$defer_win_id" ]; then
      local _now_w="" _now_wid="" _now_wn="" _now_ws="" _wins="" _taken=0
      _now_w="$(tmux display-message -p -t "$defer_win_id" '#{window_id}|#{window_name}|#{session_name}' 2>/dev/null)" || {
        team_err "bootstrap: 配置对已保存（$spec_workflow），但推迟改名的原窗口已不存在或查询失败：$defer_win_id"
        return 1
      }
      IFS='|' read -r _now_wid _now_wn _now_ws <<< "$_now_w"
      if ! _wins="$(tmux list-windows -t "$session:" -F '#{window_id}|#{window_name}' 2>/dev/null)"; then
        team_err "bootstrap: 配置对已保存（$spec_workflow），但查询会话窗口列表失败（查询失败不等于目标名空闲）"
        return 1
      fi
      if [ "$_now_wid" != "$defer_win_id" ] || [ "$_now_ws" != "$session" ] || [ "$_now_wn" != "$defer_from_win" ]; then
        team_err "bootstrap: 配置对已保存（$spec_workflow），但推迟改名复核未通过（窗口 $defer_win_id 现状「$_now_w」非原窗口原会话原名 $defer_from_win，不改名）"
        return 1
      fi
      local _wwid _wwn
      while IFS='|' read -r _wwid _wwn; do
        [ "$_wwn" = "$pmwin" ] && _taken=1
      done <<< "$_wins"
      if [ "$_taken" = 1 ] || [ "$pmwin" != "pm" ]; then
        team_err "bootstrap: 配置对已保存（$spec_workflow），但目标窗口名 $session:$pmwin 已被占用或非约定名，未改窗口名"
        return 1
      fi
      if tmux rename-window -t "$defer_win_id" "$pmwin" 2>/dev/null && [ "$(tmux display-message -p -t "$defer_win_id" '#{window_name}' 2>/dev/null)" = "$pmwin" ]; then
        printf '  窗口        配置已发布后完成改名：%s → %s\n' "$defer_from_win" "$pmwin"
      else
        team_err "bootstrap: 配置对已保存（$spec_workflow），但按 window_id 改名或读回失败：$defer_win_id → $pmwin（配置未丢，可按已有项目重入）"
        return 1
      fi
    fi
  fi
  team_require_docs
  # 写入失败必须响亮失败：契约里没有这个键就意味着后面的派单/门禁用不到它，
  # 旧写法 `... && team_info ...` 会把「写不进去」静默当成「不需要写」（P21 任务 1.7）。
  if [ -z "$TEAM_GATES" ] && [ -n "$gates" ]; then
    if team_config_set_in_file "$TEAM_CONFIG" TEAM_GATES "$gates"; then
      TEAM_GATES="$gates"
      team_info "  写入 TEAM_GATES=$gates"
    else
      team_err "TEAM_GATES 写入失败：$gates"
      team_dim "  改一个能写进单行契约的值（不能含换行或 #），或手改 $TEAM_CONFIG"
      return 1
    fi
  fi
  if [ -z "$TEAM_INSTALL_CMD" ] && [ -n "$install_cmd" ]; then
    if team_config_set_in_file "$TEAM_CONFIG" TEAM_INSTALL_CMD "$install_cmd"; then
      TEAM_INSTALL_CMD="$install_cmd"
      team_info "  写入 TEAM_INSTALL_CMD=$install_cmd"
    else
      team_err "TEAM_INSTALL_CMD 写入失败：$install_cmd"
      return 1
    fi
  fi

  # ②b 必需依赖体检（D10）：配置写完后立即查 magic-context 与 OpenSpec；
  # 缺了不阻塞 bootstrap，但每一条都把确切的修复/降级命令打出来。
  local dep_issues; dep_issues="$(team_required_dep_issues)"
  if [ -n "$dep_issues" ]; then
    team_info ""
    team_warn "必需依赖还没就绪（不阻塞 bootstrap；装好之前 doctor 会失败）："
    printf '%s\n' "$dep_issues" | sed 's/^/      - /'
  fi

  # ③ agent worktree（git 归 PM：默认只打印命令，--create-worktrees 才代建）
  local a
  if [ "${TEAM_CREATE_WORKTREE:-0}" = "1" ]; then
    for a in $agents; do team_worktree_add "$a" --create; done
  else
    team_info ""
    team_info "  ③ 请 PM 执行这些 git 命令（skill 不代做 git；想让它代建就加 --create-worktrees）："
    for a in $agents; do
      local wt; wt="$TEAM_MAIN_ROOT/$(team_agent_worktree "$a" | sed "s|^$TEAM_MAIN_ROOT/||")"
      printf '      git -C %s worktree add -b %s %s %s\n' "$TEAM_MAIN_ROOT" "$(team_agent_branch "$a")" "$wt" "$TEAM_PROTECTED_BRANCH"
    done
  fi

  # ④ 巡检（PM 负责配置；失败不算致命，只提示）
  if [ "$with_pulse" = "1" ]; then
    team_info ""
    team_cmd_pulse up || team_warn "巡检没起来：稍后再跑 $TEAM_CLI pulse up（不影响派单）"
  fi

  # ⑤ 下一步清单
  printf '\n'
  team_hdr "下一步（PM 的活）"
  if [ "${TEAM_SPEC_WORKFLOW:-openspec}" = brief ]; then
    printf '  流程：brief（普通任务凭批准任务书交付，不需规格字段或五阶段）\n'
    printf '  1) 填 %s/ROADMAP.md、OWNERSHIP.md 并核对项目门禁 TEAM_GATES 非空可执行\n' "$TEAM_DOCS_DIR"
    printf '  2) 核两名已登记人员（当前名册 %s）：不足两人先获授权执行 %s add-agent <验收人> --register 并读回，再建分支/工作树\n' "$agents" "$TEAM_CLI"
    printf '  3) 建 T1：%s task T1 --title "..." --category routine --agent dev；填批准范围/检查，提交任务书/BOARD/OWNERSHIP 并准备其分支与工作树后再派：%s dispatch dev T1 %s/tasks/T1-*.md\n' "$TEAM_CLI" "$TEAM_CLI" "$TEAM_DOCS_DIR"
    printf '  4) 交审后建 V1：%s task V1 --title "verify T1" --category verify --agent <非作者验收人> --deps T1（头部 phase: - 改为 phase: verify），派给非作者对 T1 两轮独立验收\n' "$TEAM_CLI"
    printf '  5) 看板：%s digest ｜ 两轮通过且 PM 写 V1 接受记录后分别 close T1 与 V1（建议先提交脚手架：git add -A && git commit）\n' "$TEAM_CLI"
  else
    printf '  1) 填 %s/ROADMAP.md（目标/里程碑/退出标准）与 OWNERSHIP.md（目录归属）\n' "$TEAM_DOCS_DIR"
    printf '  2) PM 启动后按项目类别建单：%s task T1.1 --title "…" --category routine --agent %s\n' "$TEAM_CLI" "$(printf '%s' "$agents" | awk '{print $1}')"
    printf '     类别决定派单模型：%s config set-task-model <category> <model>\n' "$TEAM_CLI"
    printf '  3) 按 references/workflows.md §B 填变更与阶段或已有规格。仅基础设施任务可改填理由\n'
    printf '     写清背景、交付物、范围和验收命令\n'
    printf '  4) 提交任务书、看板和分工，按 branch: 准备干净工作树\n'
    printf '  5) 预览：%s dispatch %s T1.1 %s/tasks/T1.1-*.md --print，确认后去掉 --print 派单\n' "$TEAM_CLI" "$(printf '%s' "$agents" | awk '{print $1}')" "$TEAM_DOCS_DIR"
    printf '  6) 看板：%s digest ｜ 巡检：%s pulse status\n' "$TEAM_CLI" "$TEAM_CLI"
  fi
  printf '\n  约定：pulse 由 PM 配置并维护（%s pulse up/status/logs）；agent 归 PM 管（%s resume）。\n' "$TEAM_CLI" "$TEAM_CLI"
  return 0
}
