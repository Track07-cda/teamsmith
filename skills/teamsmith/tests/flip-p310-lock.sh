#!/usr/bin/env bash
# flip-p310-lock.sh — P310 ② 的翻转夹具 + P545 的私有现场入口
#
#   bash skills/teamsmith/tests/flip-p310-lock.sh [--keep]                 # 原三条腿（顶层等待 / 祖辈证明）
#   bash skills/teamsmith/tests/flip-p310-lock.sh --scene-start <name> <workdir> <rcfile> <infofile> -- <cmd…>
#   bash skills/teamsmith/tests/flip-p310-lock.sh --scene-wait <infofile> <rcfile> [<timeout_s>]
#   bash skills/teamsmith/tests/flip-p310-lock.sh --scene-kill <infofile>
#   bash skills/teamsmith/tests/flip-p310-lock.sh --scene-run <name> <workdir> <rcfile> <infofile> [<timeout_s>] -- <cmd…>
#   bash skills/teamsmith/tests/flip-p310-lock.sh --scene-exec <name> <workdir> <rcfile> <infofile> [<timeout_s>] -- <cmd…>  （= --scene-run，输出转发到 stdout）
#
# 三条腿（都在私有锁 + 私有临时根上跑；不碰机器锁，不碰别的项目的目录；只对自己 spawn 的进程发信号）：
#   leg green  ：真代码 + 真祖辈持两把锁（写记录 + 真实持锁描述符）→ 子 review 不排队（queued=0s）、rc=0；
#   leg red    ：镜像树里把角色证明换成只看可继承的环境标记（改动前形状）→ 必须排队撞上限；
#   leg control：持锁者是非祖辈（兄弟 flock + 旧形状记录）→ 照常排队。
#
# P545（scope-review-queue-by-project）：
#   · 必须等待的样本不得靠「换 TMPDIR / 清环境 / 后台 &」伪装成顶层，而要从**私有 tmux socket**里的
#     独立现场窗口运行（窗口进程的真实祖先链不含外层持锁者与外层 review，现场核对并出具）。
#   · 没有可用私有 socket / 无法证明隔离时 → 明确记缺覆盖（exit 3），绝不回落到用户会话或同一持锁父链；
#     独立验证者可在无受管持锁祖辈的 shell 从同一入口直跑。
#   · 默认三腿若检测到自己的父链上有受管持锁者或外层 review：自动把自身放回一个私有现场窗口重跑一次
#     （TEAM_P545_SCENE_CHILD=1 防止递归）；如果调用方声明必须用给定私有 socket（TEAM_P545_REQUIRE_GIVEN_SOCKET=1）
#     而它不可用 → exit 3 记缺覆盖。
set -uo pipefail

SELF_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(cd -P "$SELF_DIR/.." && pwd)"
. "$SELF_DIR/lib/tmp-root.sh"
. "$SKILL_DIR/scripts/lib/gate-lock.sh"   # gate_lock_companion_path（伴生锁路径的唯一实现）
TEAM_CLI="$SKILL_DIR/scripts/team"
[ -f "$TEAM_CLI" ] || { printf 'flip-p310-lock: 找不到 %s\n' "$TEAM_CLI" >&2; exit 2; }
command -v git >/dev/null 2>&1 || { printf 'flip-p310-lock: 需要 git\n' >&2; exit 2; }

KEEP=0
MODE="legs"
SC_NAME=""; SC_WORKDIR=""; SC_RCFILE=""; SC_INFO=""; SC_TIMEOUT=120
SC_ARGS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --keep) KEEP=1; shift ;;
    --scene-start) MODE="start"; shift; [ $# -ge 4 ] || { printf 'flip-p310-lock: --scene-start 需要 <name> <workdir> <rcfile> <infofile> -- <cmd…>\n' >&2; exit 2; }
      SC_NAME="$1"; SC_WORKDIR="$2"; SC_RCFILE="$3"; SC_INFO="$4"; shift 4 ;;
    --scene-wait) MODE="wait"; shift; [ $# -ge 2 ] || { printf 'flip-p310-lock: --scene-wait 需要 <infofile> <rcfile> [<timeout>]\n' >&2; exit 2; }
      SC_INFO="$1"; SC_RCFILE="$2"; shift 2
      if [ $# -gt 0 ] && [ "$1" != "--" ]; then SC_TIMEOUT="$1"; shift; fi ;;
    --scene-kill) MODE="kill"; shift; [ $# -ge 1 ] || { printf 'flip-p310-lock: --scene-kill 需要 <infofile>\n' >&2; exit 2; }
      SC_INFO="$1"; shift ;;
    --scene-run|--scene-exec) MODE="run"; shift; [ $# -ge 4 ] || { printf 'flip-p310-lock: %s 需要 <name> <workdir> <rcfile> <infofile> [<timeout>] -- <cmd…>\n' "$1" >&2; exit 2; }
      SC_NAME="$1"; SC_WORKDIR="$2"; SC_RCFILE="$3"; SC_INFO="$4"; shift 4
      if [ $# -gt 0 ] && [ "$1" != "--" ]; then SC_TIMEOUT="$1"; shift; fi ;;
    --) shift; SC_ARGS=("$@"); break ;;
    -h|--help) sed -n '2,22p' "$0"; exit 0 ;;
    *) printf 'flip-p310-lock: 未知参数 %s\n' "$1" >&2; exit 2 ;;
  esac
done
[ "$KEEP" = "1" ] && export TEAM_TMP_KEEP=1

P545_SOCK_NAME="default"
P545_PRINTF_SKIP() { printf '  \033[33mSKIP（缺覆盖：%s）\033[0m %s\n' "$1" "${2:-}"; }

# ── 私有 tmux socket 初始化 ──────────────────────────────────────────────────────────────
# 结果：P545_SCENE_TMPDIR（目录）、P545_SOCKET_OWNED=1 表示本进程新造（收尾 kill-server）
p545_scene_socket_init() {
  local require_given="${1:-0}" dir=""
  P545_SOCKET_OWNED=0
  command -v tmux >/dev/null 2>&1 || { P545_PRINTF_SKIP "没有 tmux" "无法建立私有现场"; return 3; }
  if [ -n "${TMUX_TMPDIR:-}" ] && [ -d "${TMUX_TMPDIR:-}" ]; then
    dir="$TMUX_TMPDIR"
  else
    if [ "$require_given" = "1" ] || [ "${TEAM_P545_REQUIRE_GIVEN_SOCKET:-0}" = "1" ]; then
      P545_PRINTF_SKIP "没有可用的私有 tmux socket（TMUX_TMPDIR 未设置）" "不回落用户会话或同一持锁父链"
      return 3
    fi
    # 预期：找不到 ≤107 字节的 socket 目录时返回空 → 下面按缺覆盖退出 3（不回落）。
    dir="$(tmp_root_socket_dir tmux "tmux-$(id -u)/default" 2>/dev/null || true)"
    [ -n "$dir" ] || { P545_PRINTF_SKIP "找不到 ≤107 字节的私有 socket 目录" ""; return 3; }
    P545_SOCKET_OWNED=1
  fi
  # 归属证明：必须真实指向这个私有 socket 目录（不是共享默认 socket）。server 未起时由起后复验接手。
  [ -d "$dir" ] || return 3
  [ $(( ${#dir} + 1 + ${#P545_SOCK_NAME} )) -le 107 ] || {
    P545_PRINTF_SKIP "私有 socket 目录太长（${#dir} + ./tmux-$(id -u)/default > 107 字节）" "$dir"; return 3
  }
  P545_SCENE_TMPDIR="$dir"
  return 0
}

p545_tmux() { # <tmux-args…>（强制走私有 socket，不带调用者的 TMUX/TMUX_PANE）
  env -u TMUX -u TMUX_PANE TMUX_TMPDIR="$P545_SCENE_TMPDIR" tmux "$@"
}

p545_socket_verify_after_start() {
  [ -d "$P545_SCENE_TMPDIR" ] || return 1
  [ $(( ${#P545_SCENE_TMPDIR} + 1 + ${#P545_SOCK_NAME} )) -le 108 ] || return 1
  local out expected actual shared
  shared="/tmp/tmux-$(id -u)/default"
  # 预期：server 未起或显示命令失败时读不到 socket_path → 返回 1（无法证明归属，按缺覆盖处理）。
  out="$(p545_tmux display-message -p '#{socket_path}' 2>/dev/null || true)"
  [ -n "$out" ] || return 1
  expected="${P545_SCENE_TMPDIR}/tmux-$(id -u)/default"
  # 预期：realpath 解析失败（路径不存在）时退回原字符串比较；不比出真实路径就判不成立。
  actual="$(realpath -m -- "$out" 2>/dev/null || printf '%s' "$out")"
  expected="$(realpath -m -- "$expected" 2>/dev/null || printf '%s' "$expected")"
  [ "$actual" = "$expected" ] || return 1
  [ "$actual" != "$(realpath -m -- "$shared" 2>/dev/null || printf '%s' "$shared")" ] || return 1
  return 0
}

# ── 现场窗口的进程链检查：真实祖先链不得含外层持锁者或外层 review ──────────────────────────
p545_pid_is_outer_holder() { # <pid>
  local p="$1" st fd link clean f role dino id_fd start
  # 预期：进程已退出或 /proc 不可读 → 读不到 starttime 就按「不能证明干净」返回 0（fail closed）。
  st="$(gate_lock_proc_start "$p" 2>/dev/null || true)"
  [ -n "$st" ] || return 0   # 读不到 starttime → 不能证明干净（fail closed）
  # 外层 review：fd 7 状态目录（预期：该进程没有 fd 7 时 readlink 失败 → 空串，继续看别的证据）。
  link="$(readlink "/proc/$p/fd/7" 2>/dev/null || true)"
  case "${link##*/}" in .teamsmith-review-state.*) return 0 ;; esac
  # 外层 review 命令行（没有 fd 7 的旧入口）
  local cmdargs
  # 预期：进程并发退出导致 cmdline 读不到 → 空串，不据此认定是外层 review。
  cmdargs="$(tr '\0' ' ' < "/proc/$p/cmdline" 2>/dev/null || true)"
  case "$cmdargs" in
    *"/team review "*|*" team review "*|*"/scripts/team review "*) return 0 ;;
  esac
  for fd in 6 8 9; do
    # 预期：遍历 /proc 时 fd 恰好关闭 → 读不到就跳过这个 fd（不是持锁证明）。
    link="$(readlink "/proc/$p/fd/$fd" 2>/dev/null || true)"
    [ -n "$link" ] || continue
    clean="${link% (deleted)}"
    gate_lock_fdinfo_flock "$p" "$fd" || continue
    id_fd="$(gate_lock_fd_identity "$p" "$fd")"
    [ -n "$id_fd" ] && [ "$id_fd" != "-" ] || continue
    for f in "$(gate_lock_holder_file "$clean")" "$(gate_lock_runs_dir "$clean")"/*.run; do
      gate_lock_record_matches_pid "$f" "$p" "$st" || continue
      role="$(gate_lock_record_role "$f")"
      case "$role" in project|suite) dino="$(gate_lock_record_get "$f" lock_dev_ino)"
        if [ -z "$dino" ] || [ "$dino" = "-" ] || [ "$dino" = "$id_fd" ]; then return 0; fi ;;
      esac
    done
  done
  return 1
}

p545_pane_chain_clean() { # <pane_pid> → 0 = 链干净；否则打印原因并返回 1
  local pid="$1" chain cur i=0
  # 预期：/proc 不可读时祖先链为空 → 下面无法证明外层，由调用方的现场检查另判缺覆盖。
  chain="$(gate_lock_ancestry_chain "$pid" 2>/dev/null | tr '\n' ' ')"
  P545_PANE_CHAIN="$chain"
  for cur in "$pid" $chain; do
    [ "$cur" = "$pid" ] && continue
    if p545_pid_is_outer_holder "$cur"; then
      printf '现场祖先链 pid=%s 仍是外层持锁者或外层 review（链：%s %s）\n' "$cur" "$pid" "$chain"
      return 1
    fi
  done
  return 0
}

# ── 现场窗口启动 / 等待 / 收尾 ───────────────────────────────────────────────────────────
# info 文件 key=value；wait/kill 只读它（跨进程状态只在磁盘上）
p545_info_get() { # <infofile> <key> → 值（空 = 没记）
  [ -r "$1" ] || return 0
  # 正常处理：info 文件不可读/没有该键都返回空（调用方按没记处理，不编值）。
  sed -n "s/^$2=//p" "$1" 2>/dev/null | head -1
}

p545_scene_start_core() { # <name> <workdir> <rcfile> <infofile> <cmd…>
  local name="$1" workdir="$2" rcfile="$3" info="$4"; shift 4
  local sess win fname wrapper cmdscript go pane pane_pid pane_start created=0
  command -v tmux >/dev/null 2>&1 || return 3
  # 预期故障：现场目录建不出来 → 返回 2（调用方记失败，不静默开始）。
  mkdir -p "$workdir" "$(dirname "$rcfile")" "$(dirname "$info")" 2>/dev/null || return 2
  # 不能把命令行原样拼进 shell 字符串：写到脚本文件里，逐参数保留
  fname="${name//[^A-Za-z0-9_.-]/_}"
  cmdscript="$workdir/.p545-cmd-$fname.sh"
  wrapper="$workdir/.p545-wrap-$fname.sh"
  go="$workdir/.p545-go-$fname"
  # 正常处理：清掉本现场上一次同名运行的临时脚本/放行标记；不存在也成功（rm -f）。
  rm -f "$cmdscript" "$wrapper" "$go" "$rcfile" "$rcfile.out" 2>/dev/null || true
  {
    printf '#!/usr/bin/env bash\n'
    printf 'set -uo pipefail\n'
    printf 'unset TEAM_SMOKE_LOCK SMOKE_LOCK SMOKE_LOCK_WRAPPED SMOKE_LOCK_QUEUED SMOKE_LOCK_MARKER SMOKE_LOCK_ANCESTOR\n'
    printf 'unset SMOKE_LOCK_CLAIMER_PID SMOKE_LOCK_CLAIMER_IDENTITY SMOKE_LOCK_CLAIMER_DEV_INO SMOKE_LOCK_IDENTITY SMOKE_LOCK_DEV_INO\n'
    printf 'unset TEAM_SMOKE_FAST TEAM_SMOKE_NO_LOCK TEAM_SMOKE_LOCK_WAIT TEAM_SMOKE_BREAK TEAM_SMOKE_FIXTURE TEAM_SMOKE_SECTION_HANG_CAP\n'
    printf 'cd %q || exit 2\n' "$workdir"
    printf 'exec'
    local a
    for a in "$@"; do printf ' %q' "$a"; done
    printf '\n'
  } > "$cmdscript" || return 2
  {
    printf '#!/usr/bin/env bash\n'
    printf 'set -uo pipefail\n'
    printf 'while [ ! -e %q ]; do sleep 0.05; done\n' "$go"
    printf 'bash %q > %q 2>&1\n' "$cmdscript" "$rcfile.out"
    printf 'rc=$?\n'
    printf 'printf "%%s\\n" "$rc" > %q && mv -f %q %q\n' "$rcfile.tmp" "$rcfile.tmp" "$rcfile"
    printf 'exit "$rc"\n'
  } > "$wrapper" || return 2
  sess="${TEAM_P545_SESSION:-p545-soc-$$-$RANDOM}"
  # 正常处理：会话不存在（has-session 非 0）才建；建不出来是预期故障 → 返回 3。
  if ! p545_tmux has-session -t "$sess" 2>/dev/null; then
    p545_tmux new-session -d -s "$sess" -n pm -x 120 -y 30 -c "$workdir" 2>/dev/null || return 3
    created=1
  fi
  p545_socket_verify_after_start || {
    # 正常清理：归属核对失败时关掉本次新建的会话，再按缺覆盖返回 3。
    [ "$created" = "1" ] && p545_tmux kill-session -t "$sess" 2>/dev/null; return 3; }
  win="p545-${fname}-$$-${RANDOM}"
  p545_tmux new-window -d -t "$sess" -n "$win" -c "$workdir" "bash $(printf '%q' "$wrapper")" 2>/dev/null || return 3
  # 预期：remain-on-exit 设置失败只让退出状态读成 unknown，不影响窗口启动；下面按读不到处理。
  p545_tmux set-option -w -t "$sess:$win" remain-on-exit on 2>/dev/null || true
  # 预期故障：读不到 pane id/pid → 现场不可核对，清理并返回 3（不当作有效现场）。
  pane="$(p545_tmux display-message -p -t "$sess:$win" '#{pane_id}' 2>/dev/null || true)"
  pane_pid="$(p545_tmux display-message -p -t "$sess:$win" '#{pane_pid}' 2>/dev/null || true)"
  if [ -z "$pane" ] || [ -z "$pane_pid" ]; then
    p545_tmux kill-window -t "$sess:$win" 2>/dev/null || true
    [ "$created" = "1" ] && p545_tmux kill-session -t "$sess" 2>/dev/null || true
    return 3
  fi
  # 预期：/proc 不可读时 starttime 留空（info 记 -），后续祖先核对会拒绝它。
  pane_start="$(gate_lock_proc_start "$pane_pid" 2>/dev/null || true)"
  {
    printf 'status=started\n'
    printf 'name=%s\n' "$name"
    printf 'session=%s\n' "$sess"
    printf 'session_created=%s\n' "$created"
    printf 'window=%s\n' "$win"
    printf 'pane=%s\n' "$pane"
    printf 'pane_pid=%s\n' "$pane_pid"
    printf 'pane_start=%s\n' "${pane_start:--}"
    printf 'socket_tmproot=%s\n' "$P545_SCENE_TMPDIR"
    printf 'socket_owned=%s\n' "${P545_SOCKET_OWNED:-0}"
    printf 'workdir=%s\n' "$workdir"
    printf 'rcfile=%s\n' "$rcfile"
    printf 'outfile=%s\n' "$rcfile.out"
    printf 'go=%s\n' "$go"
  } > "$info" || return 2
  if ! p545_pane_chain_clean "$pane_pid" > "$workdir/.p545-chain-err" 2>&1; then
    printf 'status=invalid\n' >> "$info"
    # 预期：错误文件可能没写出来 → 空值照记 invalid（不吞掉 invalid 结论）。
    printf 'invalid=%s\n' "$(head -1 "$workdir/.p545-chain-err" 2>/dev/null)" >> "$info"
    # 正常清理：无效现场立刻关掉窗口/新建会话，再返回 3。
    p545_tmux kill-window -t "$sess:$win" 2>/dev/null || true
    [ "$created" = "1" ] && p545_tmux kill-session -t "$sess" 2>/dev/null || true
    return 3
  fi
  printf 'pane_ancestry=%s\n' "${P545_PANE_CHAIN:-}" >> "$info"
  # 预期：/proc 不可读时启动器祖先链为空（info 如实记空，现场已被上面的核对拒绝）。
  printf 'launcher_ancestry=%s\n' "$(gate_lock_ancestry_chain "$pane_pid" 2>/dev/null | tr '\n' ' ')" >> "$info"
  # 预期故障：放行标记建不出来 → 返回 2（命令不会开始，调用方记失败）。
  : > "$go" 2>/dev/null || return 2
  return 0
}

p545_scene_wait_core() { # <infofile> <rcfile> [<timeout>]
  local info="$1" rcfile="$2" tmo="${3:-120}"
  local sess win pane t0 last_dead="" dead status why=""
  [ -r "$info" ] || return 2
  sess="$(p545_info_get "$info" session)"
  win="$(p545_info_get "$info" window)"
  pane="$(p545_info_get "$info" pane)"
  if [ "$(p545_info_get "$info" status)" = "invalid" ]; then return 3; fi
  t0="$(date +%s)"
  while [ ! -f "$rcfile" ]; do
    if [ "$(( $(date +%s) - t0 ))" -ge "$tmo" ]; then why="timeout"; break; fi
    sleep 0.1
  done
  if [ -z "$why" ]; then
    # 收集本轮窗口退出证据：pane_dead / pane_dead_status（读不到就记 unknown，不编）
    local i
    for i in $(seq 1 100); do
      # 预期：窗口已关闭/显示命令失败 → 读不到就继续等（退出证据读不到时下面记 unknown，不编）。
      dead="$(p545_tmux display-message -p -t "$sess:$win" '#{pane_dead}' 2>/dev/null || true)"
      [ "$dead" = "1" ] && break
      sleep 0.05
    done
    # 预期：pane_dead_status 读不到 → 记 unknown（不是编造退出码）。
    status="$(p545_tmux display-message -p -t "$sess:$win" '#{pane_dead_status}' 2>/dev/null || true)"
    [ -n "$status" ] || status="unknown"
    {
      printf 'status=finished\n'
      # 正常处理：rcfile 刚确认存在；若并发被删则退出码记空（status=finished 仍写出）。
      printf 'exit_rc=%s\n' "$(cat "$rcfile" 2>/dev/null | tr -d '[:space:]')"
      printf 'pane_dead=%s\n' "${dead:-unknown}"
      printf 'pane_dead_status=%s\n' "$status"
    } >> "$info"
    return 0
  fi
  {
    printf 'status=timeout\n'
    printf 'timeout_why=%s\n' "$why"
  } >> "$info"
  return 4
}

p545_scene_kill_core() { # <infofile>
  local info="$1" sess win created owned sockdir
  [ -r "$info" ] || return 0
  sess="$(p545_info_get "$info" session)"
  win="$(p545_info_get "$info" window)"
  created="$(p545_info_get "$info" session_created)"
  owned="$(p545_info_get "$info" socket_owned)"
  sockdir="$(p545_info_get "$info" socket_tmproot)"
  if [ -n "$sockdir" ]; then P545_SCENE_TMPDIR="$sockdir"; fi
  # 正常清理：窗口/会话可能已经退出；kill 失败不影响已完成的等待结果；只关本现场记录的资源。
  if [ -n "$sess" ] && [ -n "$win" ]; then
    p545_tmux kill-window -t "$sess:$win" 2>/dev/null || true
  fi
  if [ "$created" = "1" ] && [ -n "$sess" ]; then
    p545_tmux kill-session -t "$sess" 2>/dev/null || true
  fi
  if [ "$owned" = "1" ] && [ -n "$sockdir" ]; then
    p545_tmux kill-server 2>/dev/null || true
    rm -rf "$sockdir" 2>/dev/null || true
  fi
  return 0
}

case "$MODE" in
  start)
    [ $# -eq 0 ] && [ ${#SC_ARGS[@]} -gt 0 ] || { printf 'flip-p310-lock: --scene-start 需要 -- <cmd…>\n' >&2; exit 2; }
    rc=0; p545_scene_socket_init "${TEAM_P545_REQUIRE_GIVEN_SOCKET:-0}" || rc=$?
    [ "$rc" = "0" ] || exit "$rc"
    rc=0; p545_scene_start_core "$SC_NAME" "$SC_WORKDIR" "$SC_RCFILE" "$SC_INFO" "${SC_ARGS[@]}" || rc=$?
    [ "$rc" = "0" ] || exit "$rc"
    exit 0 ;;
  wait)
    rc=0; p545_scene_wait_core "$SC_INFO" "$SC_RCFILE" "$SC_TIMEOUT" || rc=$?
    if [ "$rc" = "0" ] && [ -r "$SC_RCFILE.out" ]; then cat "$SC_RCFILE.out"; fi
    exit "$rc" ;;
  kill)
    p545_scene_kill_core "$SC_INFO"; exit 0 ;;
  run)
    [ ${#SC_ARGS[@]} -gt 0 ] || { printf 'flip-p310-lock: --scene-run 需要 -- <cmd…>\n' >&2; exit 2; }
    rc=0; p545_scene_socket_init "${TEAM_P545_REQUIRE_GIVEN_SOCKET:-0}" || rc=$?
    [ "$rc" = "0" ] || exit "$rc"
    rc=0; p545_scene_start_core "$SC_NAME" "$SC_WORKDIR" "$SC_RCFILE" "$SC_INFO" "${SC_ARGS[@]}" || rc=$?
    [ "$rc" = "0" ] || exit "$rc"
    wrc=0; p545_scene_wait_core "$SC_INFO" "$SC_RCFILE" "$SC_TIMEOUT" || wrc=$?
    if [ -r "$SC_RCFILE.out" ]; then cat "$SC_RCFILE.out"; fi
    p545_scene_kill_core "$SC_INFO"
    [ "$wrc" = "0" ] || exit "$wrc"
    # 正常处理：wait 已完成后 rcfile 缺失按失败 1 返回（不当作成功 0）。
    exit "$(cat "$SC_RCFILE" 2>/dev/null | tr -d '[:space:]' || printf 1)" ;;
  legs) : ;;
esac

# ── 默认三腿：若父链上有受管持锁者或外层 review，自动放回私有现场窗口重跑（不伪装顶层） ──────
p545_launcher_has_outer() {
  # 预期：/proc 读不到就没有可证明的受管持锁祖辈 → 返回 1（调用方按无外层处理；有 /proc 时照常判断）。
  [ -n "$(gate_lock_ancestor_managed_locks 2>/dev/null || true)" ] && return 0
  local p link args
  for p in $(gate_lock_ancestry_chain "$$"); do
    # 预期：祖先没有 fd 7 时 readlink 失败 → 空串，继续看命令行证据。
    link="$(readlink "/proc/$p/fd/7" 2>/dev/null || true)"
    case "${link##*/}" in .teamsmith-review-state.*) return 0 ;; esac
    args="$(tr '\0' ' ' < "/proc/$p/cmdline" 2>/dev/null || true)"
    case "$args" in
      *"/team review "*|*" team review "*|*"/scripts/team review "*) return 0 ;;
    esac
  done
  return 1
}
if [ "${TEAM_P545_SCENE_CHILD:-0}" != "1" ] && p545_launcher_has_outer; then
  rc=0; p545_scene_socket_init "${TEAM_P545_REQUIRE_GIVEN_SOCKET:-0}" || exit $?
  P545_AUTO_DIR="$(mktemp -d "${TMPDIR:-/var/tmp}/.p545-auto.XXXXXX")" || exit 2
  P545_AUTO_RC="$P545_AUTO_DIR/rc"; P545_AUTO_INFO="$P545_AUTO_DIR/info"
  P545_AUTO_ARGS=()
  [ "$KEEP" = "1" ] && P545_AUTO_ARGS+=(--keep)
  rc=0
  p545_scene_start_core "legs" "$P545_AUTO_DIR" "$P545_AUTO_RC" "$P545_AUTO_INFO" \
    env TEAM_P545_SCENE_CHILD=1 bash "$SELF_DIR/$(basename "${BASH_SOURCE[0]}")" ${P545_AUTO_ARGS[@]+"${P545_AUTO_ARGS[@]}"} || rc=$?
  if [ "$rc" != "0" ]; then
    p545_scene_kill_core "$P545_AUTO_INFO"; rm -rf "$P545_AUTO_DIR"
    exit "$rc"
  fi
  wrc=0; p545_scene_wait_core "$P545_AUTO_INFO" "$P545_AUTO_RC" 600 || wrc=$?
  [ -r "$P545_AUTO_RC.out" ] && cat "$P545_AUTO_RC.out"
  # 先取真实退出码再清理现场目录；缺失/空/非数字按失败 1（不当作通过）。
  P545_AUTO_CHILD_RC=1
  if [ -r "$P545_AUTO_RC" ]; then
    P545_AUTO_CHILD_RC="$(tr -d '[:space:]' < "$P545_AUTO_RC")"
    case "$P545_AUTO_CHILD_RC" in ''|*[!0-9]*) P545_AUTO_CHILD_RC=1 ;; esac
  fi
  p545_scene_kill_core "$P545_AUTO_INFO"; rm -rf "$P545_AUTO_DIR"
  [ "$wrc" = "0" ] || exit "$wrc"
  exit "$P545_AUTO_CHILD_RC"
fi

command -v flock >/dev/null 2>&1 || { printf 'flip-p310-lock: 没有 flock —— 这条腿判不了\n' >&2; exit 2; }
[ "$MODE" = "legs" ] || exit 2

TMP="$(tmp_root_create flip-p310lock)" || exit 3
cleanup() {
  [ "${BASHPID:-$$}" = "$$" ] || return 0
  p310l_release_holder
  [ "$KEEP" = "0" ] && tmp_root_reap_all
}
trap cleanup EXIT

FAILED=0
case_ok()  { printf '  \033[32m✓\033[0m %s\n' "$*"; }
case_bad() { printf '  \033[31m✗\033[0m %s\n' "$*"; FAILED=1; }

LOCK="$TMP/lock"; LOCK_COMP="$(gate_lock_companion_path "$LOCK")"
REPO="$TMP/repo"; mkdir -p "$REPO"
REC="$REPO/docs/team/reviews/T1.1.md"

# ── 现场：一个干净的夹具项目（init 出来的）─────────────────────────────────────────────
( cd "$REPO" && git init -q -b main && git config user.email flip@teamsmith && git config user.name flip \
  && echo "# p310" > README.md && git add -A && git commit -qm init ) >/dev/null 2>&1
p310l_env() { # <cmd…>：身份干净 + 私有锁 + 沙盒脏树/忽略产物覆盖（夹具仓的 docs/team 是 init 出来的）
  ( cd "$REPO" && env -u TEAM_ROOT -u TEAM_MAIN_ROOT -u TEAM_ROOT_SOURCE -u TEAM_ROOT_WAS -u TEAM_PROJECT \
      -u TEAM_SESSION -u TEAM_SESSION_FROM -u TEAM_STATE_DIR -u TEAM_DOCS_DIR -u TEAM_CONFIG_FILE \
      -u TEAM_GATES -u TEAM_VCS -u TEAM_WORKTREES_DIR -u TEAM_SKILL_DIR -u TEAM_ALLOW_FOREIGN_IDENTITY \
      -u SMOKE_LOCK_WRAPPED -u SMOKE_LOCK_QUEUED \
      TEAM_REVIEW_ALLOW_DIRTY=1 TEAM_REVIEW_ALLOW_IGNORED=1 "$@" )
}
p310l_env bash "$TEAM_CLI" init --session "flip-p310l-$$" --agents "dev verify" --vcs local --gates "true" \
  --docs docs/team \
  --task-models 'routine=deepseek/deepseek-flash analysis=xai/grok-4.6 verify=kimi-coding/k3-256k' \
  --pm-model 'deepseek/deepseek-flash' >"$TMP/init.log" 2>&1 \
  || { printf 'flip-p310-lock: 夹具项目 init 失败（%s）\n' "$TMP/init.log" >&2; tail -3 "$TMP/init.log" >&2; exit 2; }
mkdir -p "$REPO/docs/team/reports" "$REPO/docs/team/reviews"
printf '# T1.1 · 夹具报告\n\nagent: dev\n' > "$REPO/docs/team/reports/T1.1-dev.md"
printf '\033[1m══ P310 ②：嵌套 review 认祖辈的持锁证明（不是可继承的环境标记）══\033[0m\n'

# ── 祖辈包装器：取**两把**锁 + 写自己的记录（kind=top），再把命令当子进程跑 ────────────────
ANC="$TMP/ancestor.sh"
cat > "$ANC" <<'ANC_EOF'
#!/usr/bin/env bash
# <skill-dir> <lock> <log> <cmd…>：真祖辈。取锁顺序/记录字段与产品同源（gate-lock.sh 的唯一实现）。
set -uo pipefail
skill="$1"; lock="$2"; log="$3"; shift 3
. "$skill/scripts/lib/gate-lock.sh"
gate_lock_acquire_pair "$lock" || { printf 'p310-ancestor: 取锁失败 %s\n' "$?" >&2; exit 9; }
comp="$(gate_lock_companion_path "$lock")"
IFS=$'\t' read -r ident ino < <(gate_lock_claim_identity "$comp")
gate_lock_write_holder "$comp" "$$" top "p310-ancestor" dev "$PWD" "$(date +%s)" 60 240 3 0 - - "$ident" "$ino" suite
"$@" >"$log" 2>&1
rc=$?
gate_lock_remove_holder "$comp"
exit "$rc"
ANC_EOF
chmod +x "$ANC"

# ── 非祖辈持锁者（leg control）：兄弟 flock + 旧形状持有者记录（review 读得到它点名）────────
P310L_HOLDER=""
p310l_hold() { # <秒>
  : >>"$LOCK"
  flock -x "$LOCK" sleep "$1" &
  P310L_HOLDER=$!
  sleep 0.3
  printf '%s pid=%s cmd=p310-holder\n' "$(date -Is)" "$P310L_HOLDER" >"$LOCK.holder"
}
p310l_release_holder() {
  # 正常清理：持锁助手可能已自己退出（kill/wait 失败无妨）；只删本夹具自己的记录文件。
  [ -n "${P310L_HOLDER:-}" ] && { kill "$P310L_HOLDER" 2>/dev/null; wait "$P310L_HOLDER" 2>/dev/null; }
  P310L_HOLDER=""; rm -f "$LOCK.holder" 2>/dev/null || true
}

# ── 一条腿：跑一次 review，回 rc；log/记录路径固定 ────────────────────────────────────────
LEG_RC=""; LEG_LOG=""; LEG_T0=""; LEG_T1=""
p310l_review() { # <日志> <lock_wait> <CLI> [前置命令…]
  local log="$1" cap="$2" cli="$3"; shift 3
  rm -f "$REC"
  LEG_LOG="$log"; LEG_T0="$(date +%s)"
  LEG_RC=0
  p310l_env TEAM_SMOKE_LOCK="$LOCK" TEAM_SMOKE_LOCK_WAIT="$cap" TEAM_GATES='true' TEAM_REVIEW_TIMEOUT=30 \
    "$@" bash "$cli" review T1.1 --dir "$REPO" --branch main >"$log" 2>&1 || LEG_RC=$?
  LEG_T1="$(date +%s)"
}
p310l_ancestor_review() { # <日志> <lock_wait> <skill 树（含被拷/换过的 lib）>
  local log="$1" cap="$2" skill="$3"
  p310l_review "$log" "$cap" "$skill/scripts/team" bash "$ANC" "$skill" "$LOCK" "$log.body"
}
rec_has() { grep -aqF -- "$1" "$REC" 2>/dev/null; }   # 正常处理：记录不存在/无匹配都按「没有」返回 1

# ── leg green：真祖辈持锁 → 不排队 ─────────────────────────────────────────────────────────
printf '\n\033[1m── leg green：真祖辈持两把锁（带记录）→ 子 review 不排队 ──\033[0m\n'
p310l_ancestor_review "$TMP/green.log" 30 "$SKILL_DIR"
ELAPSED=$(( LEG_T1 - LEG_T0 ))
if [ "$LEG_RC" != "0" ]; then
  case_bad "leg green：review rc=$LEG_RC（期望 0）"
  # 预期：失败现场可能没有子日志（这本身就是失败信息），读到多少印多少。
  sed -n '1,6p' "$TMP/green.log.body" 2>/dev/null | sed 's/^/      /'
elif ! rec_has '进程树 + starttime 证明：祖辈 pid='; then
  case_bad "leg green：记录里没有「已由祖先持有（进程树 + starttime 证明：祖辈 pid=…）」"
  grep -a '门禁锁' "$REC" | head -2 | sed 's/^/      /'
elif rec_has '排队等满上限'; then
  case_bad "leg green：祖辈持锁却仍在排队（记录写「排队等满上限」）"
else
  case_ok "leg green：rc=0 · queued=0s · 记录点名被证明的祖辈 pid（· 参考 用时 ${ELAPSED}s）"
fi

# ── 镜像树：把角色证明回退成「看可继承的环境标记」（改动前的形状）────────────────────────────
# 用一份独立的 gate-lock.sh 追加覆盖：证明恒失败 + 不认受管子树（只剩环境标记才能让旧判据放行）。
MUT="$TMP/mut/skills/teamsmith"; mkdir -p "$MUT/scripts/lib"
cp -f "$TEAM_CLI" "$MUT/scripts/team"
for f in "$SKILL_DIR"/scripts/lib/*.sh; do
  case "$(basename "$f")" in gate-lock.sh|cmd-review.sh) ;; *) ln -sf "$f" "$MUT/scripts/lib/$(basename "$f")" ;; esac
done
for f in "$SKILL_DIR"/scripts/shim "$SKILL_DIR"/scripts/panel; do
  [ -e "$f" ] && ln -sf "$f" "$MUT/scripts/$(basename "$f")"
done
for f in "$SKILL_DIR"/SKILL.md "$SKILL_DIR"/references "$SKILL_DIR"/templates "$SKILL_DIR"/tests \
         "$SKILL_DIR"/scripts/replies.mjs "$SKILL_DIR"/scripts/monitor.mjs "$SKILL_DIR"/strings; do
  [ -e "$f" ] && ln -sf "$f" "$MUT/$(basename "$f")"
done
cp -f "$SKILL_DIR/scripts/lib/cmd-review.sh" "$MUT/scripts/lib/cmd-review.sh"
cp -f "$SKILL_DIR/scripts/lib/gate-lock.sh" "$MUT/scripts/lib/gate-lock.sh"
cat >> "$MUT/scripts/lib/gate-lock.sh" <<'MUT_EOF'

# P310 红侧（镜像）：判据回退成只看可继承环境标记；不认受管子树证明（改动前的形状）
gate_lock_prove_ancestor_locked() { return 1; }
gate_lock_ancestor_managed_locks() { return 0; }
MUT_EOF
MUT_F="$MUT/scripts/lib/cmd-review.sh"
if ! grep -q 'P310 红侧' "$MUT/scripts/lib/gate-lock.sh"; then
  printf 'flip-p310-lock: 镜像树的判据回退没打上 —— 夹具前提不成立\n' >&2
  exit 2
fi
bash -n "$MUT_F" || { printf 'flip-p310-lock: 镜像树的 cmd-review.sh 语法坏了\n' >&2; exit 2; }
bash -n "$MUT/scripts/lib/gate-lock.sh" || { printf 'flip-p310-lock: 镜像树的 gate-lock.sh 语法坏了\n' >&2; exit 2; }

# ── leg red：同一现场 + 判据回退 → 必须排队撞上限 ─────────────────────────────────────────
printf '\n\033[1m── leg red：判据回退成看环境标记（改动前）→ 同一个祖辈现场必须排队撞上限 ──\033[0m\n'
WAIT_CAP=2
p310l_ancestor_review "$TMP/red.log" "$WAIT_CAP" "$MUT"
ELAPSED=$(( LEG_T1 - LEG_T0 ))
if [ "$LEG_RC" != "1" ]; then
  case_bad "leg red：review rc=$LEG_RC（期望 1 —— 排队撞上限）"
elif ! rec_has '排队等满上限'; then
  case_bad "leg red：记录里没有「排队等满上限」（判据回退没有复现回归）"
elif rec_has '已由祖先持有'; then
  case_bad "leg red：判据回退后仍认出了祖先（镜像树没生效）"
else
  case_ok "leg red：rc=1 · 排队等满上限 · 记录「排队等满上限」且没有「已由祖先持有」（回归复现；· 参考 用时 ${ELAPSED}s）"
fi

# ── leg control：持锁者不是祖辈 → 照常排队（不许因为「有祖先」就跳过排队）──────────────────
printf '\n\033[1m── leg control：有祖先但祖先没持锁（持锁者是兄弟）→ 必须照常排队 ──\033[0m\n'
p310l_hold 20
p310l_review "$TMP/control.log" "$WAIT_CAP" "$TEAM_CLI"
p310l_release_holder
ELAPSED=$(( LEG_T1 - LEG_T0 ))
if [ "$LEG_RC" != "1" ]; then
  case_bad "leg control：review rc=$LEG_RC（期望 1 —— 排队撞上限）"
elif rec_has '已由祖先持有'; then
  case_bad "leg control：把**非祖辈**的持锁者当成了祖先（证明太松）"
elif ! grep -aq '门禁锁正被持有\|项目验收锁正被持有' "$TMP/control.log"; then
  case_bad "leg control：日志里没有「门禁锁正被持有…排队」（它没有排队）"
elif ! rec_has '排队等满上限'; then
  case_bad "leg control：记录里没有「排队等满上限」"
else
  case_ok "leg control：rc=1 · 排队等满上限 · 点名持锁者（祖先没持锁时照常排队；· 参考 用时 ${ELAPSED}s）"
fi

p310l_release_holder

printf '\n'
if [ "$FAILED" = "0" ]; then
  printf '\033[32mflip-p310-lock：三条腿都对上了\033[0m\n'
  [ "$KEEP" = "1" ] && printf '保留：%s\n' "$TMP"
  exit 0
fi
printf '\033[31mflip-p310-lock：有腿没按预期\033[0m\n' >&2
[ "$KEEP" = "1" ] && printf '保留：%s\n' "$TMP"
exit 1
