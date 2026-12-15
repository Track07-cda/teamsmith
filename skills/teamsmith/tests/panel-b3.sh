#!/usr/bin/env bash
# Console-surface fixtures (pulse-console B3, P14): the pty/tmux proofs for tasks.md items
# 4.1 pages/panel-page, 4.3 the queue list and full view, 5.1 settings/panel.conf, 5.2 resize,
# 6.2 language switch, 6.3 SGR mouse (direct pty + the tmux chain), 7.1 the q collapse.
#
#   bash skills/teamsmith/tests/panel-b3.sh                 # every scenario
#   bash skills/teamsmith/tests/panel-b3.sh pages settings  # selected scenarios
#   TEAM_B3_KEEP=1 bash skills/teamsmith/tests/panel-b3.sh  # keep the fixture directory
#
# Every scenario runs on a private tmux server (`-L p14b3-$$`) and a fresh fixture project.
# Data comes from `panel-b3-stub.sh` except the board scenario's real sandbox board/detail reads.
# Exit: 0 every selected scenario green, 1 at least one assertion failed, 3 setup failure.
#
# Fixture knob (only under TEAM_SMOKE_FIXTURE=1; otherwise printed as ignored):
#   TEAM_B3_SLOW_JS=<可执行的 JS runner>  控制台首帧真的晚到（P68 的 recipe B）：它是通过产品自己的
#   `TEAM_JS_BIN` 缝生效的（`team pulse up` → `team monitor` → `team_js_runner` → exec runner）。
#   collapse 场景是首帧晚到的作用域，所以不用 TEAM_B3_PANEL：那条路只影响夹具自己 start_panel 起的
#   面板，而 collapse 跑的是产品自己的 `team pulse up`（读 skill 树里的 bundle）。runner 应该在
#   `--version` 上直通（`team_require_js_runtime` 的探测不该被拖慢），只在真正启动面板的调用上延迟。
set -uo pipefail

# ── identity isolation (must be first): never inherit the caller's team identity ────────────────
_slow_js_arg="${TEAM_B3_SLOW_JS:-}"
_smoke_fixture_arg="${TEAM_SMOKE_FIXTURE:-0}"
unset TEAM_ROOT TEAM_MAIN_ROOT TEAM_ROOT_SOURCE TEAM_ROOT_WAS TEAM_PROJECT TEAM_SESSION TEAM_SESSION_FROM \
      TEAM_PM_WINDOW TEAM_AGENTS TEAM_DOCS_DIR TEAM_WORKTREES_DIR TEAM_GATES TEAM_VCS TEAM_CONFIG_FILE \
      TEAM_ALLOW_FOREIGN_SESSION TEAM_PULSE_WINDOW TEAM_WATCH_WINDOW TEAM_STATE_DIR TEAM_JS_BIN \
      TEAM_MONITOR_REFRESH TEAM_MONITOR_UI TEAM_MONITOR_ACTIVITY TEAM_AGENT_LOG_GLOB TEAM_PULSE_INTERVAL \
      TEAM_WATCH_INTERVAL 2>/dev/null || true
# P68 注入缝（仅夹具模式 + 可执行）：把产品自己的 TEAM_JS_BIN 指向慢启动的 runner。
if [ -n "$_slow_js_arg" ]; then
  if [ "$_smoke_fixture_arg" = "1" ] && [ -x "$_slow_js_arg" ]; then
    export TEAM_JS_BIN="$_slow_js_arg"
  else
    printf 'panel-b3: 忽略 TEAM_B3_SLOW_JS=%s（只有 TEAM_SMOKE_FIXTURE=1 且指向可执行文件时才生效）\n' \
      "$_slow_js_arg" >&2
  fi
fi

here="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# P53：临时根的唯一创建者（${TMPDIR:-/tmp} + owned 家族 + 回收）
. "$here/lib/tmp-root.sh"
# P162：破坏性调用（kill-server/kill-session/kill-window）动手前先证明私有 socket 生效
. "$here/lib/tmux-iso.sh"
# P68/fixture-waits-for-landed-reads：控制台自己的状态（首帧标题、日志、capacity.log 行数）也要等数据态，
# 不再是固定 sleep + 单次采样。复用 P48 的等待引擎（settled frame / 轮数 / 上界 / 归因），不另造一套。
. "$here/lib/pty-wait.sh"
tree="${TEAM_B3_TREE:-$(cd -P "$here/../../.." && pwd)}"
skill="$tree/skills/teamsmith"
panel="${TEAM_B3_PANEL:-$skill/scripts/panel/panel.js}"
stub="$here/panel-b3-stub.sh"
pty_direct="$here/panel-b3-pty-mouse.py"
pty_tmux="$here/panel-b3-pty-tmux-mouse.py"

js="${TEAM_B3_JS:-$(command -v node || true)}"
[ -n "$js" ] || js="$(command -v bun || true)"
sock="p14b3-$$"
sess="p14b3-$$"
keep="${TEAM_B3_KEEP:-0}"
[ "$keep" = "1" ] && export TEAM_TMP_KEEP=1
tmp="$(tmp_root_create panel-b3)" || exit 3
PASS=0
FAIL=0
ROOT=""
current=""

cleanup() {
  [ "${BASHPID:-$$}" = "$$" ] || return 0
  # P162：收尾先证明私有 socket 生效（不成立就拒绝；cleanup 里不许 exit）
  tmux_iso_guard_soft "panel-b3" "收尾：私有 server" --tmpdir "${TMUX_TMPDIR:-}" --sock-name "$sock" \
    && tmux -L "$sock" kill-server 2>/dev/null || true
  rm -f "${TMUX_TMPDIR:-/tmp}/tmux-$(id -u)/$sock" 2>/dev/null || true
  if [ "$keep" = "1" ]; then
    printf '\n保留夹具目录：%s\n' "$tmp"
  else
    tmp_root_reap_all
  fi
}
trap cleanup EXIT

section() { printf '\n\033[1m== %s ==\033[0m\n' "$1"; }
ok() { printf '  \033[32m✓\033[0m %s\n' "$1"; PASS=$((PASS + 1)); }
bad() { printf '  \033[31m✗\033[0m %s\n' "$1"; FAIL=$((FAIL + 1)); }
assert_eq() { [ "$2" = "$3" ] && ok "$1" || bad "$1（期望 [$3]，实际 [$2]）"; }
assert_has() { grep -qF -- "$2" "$1" 2>/dev/null && ok "$3" || bad "$3（$1 里找不到 [$2]）"; }
assert_not() { grep -qF -- "$2" "$1" 2>/dev/null && bad "$3（不该出现 [$2]）" || ok "$3"; }
assert_match() { grep -qE -- "$2" "$1" 2>/dev/null && ok "$3" || bad "$3（$1 里没有匹配 [$2]）"; }

# ---------------------------------------------------------------- P68 数据态等待
# fixture-waits-for-landed-reads：控制台自己的状态（首帧标题、工具写的日志、capacity.log 的行数）在断言
# 之前先观察到，不再用固定 sleep + 单次采样。每一条都守 pty-wait.sh 的纪律：计数轮 + 上界 + 耗尽时一行
# 归因（等待名 / 轮数 / 最后读数）。上界是失败探测器，不是性能阈值（D33）：慢但落在界内的写入必须绿。
# 实测带（P52 F2）：收紧前的 5s/6s 固定窗口在负载主机上 6 次红 4 次；安静机上首帧 <1s、
# pulse up 的日志在窗口起来后 <1s 内写完、capacity.log 的周期配置成 2s —— 下面的上界都是这个带的 4-7 倍。
b3_cap_pane="panel"   # 稳定帧等待捕哪个窗口；collapse 场景在自己的作用域里把它指到 pulse
pty_cap() {
  local args=(-p -t "$sess:${b3_cap_pane:-panel}")
  [ "${b3_visible:-0}" = 1 ] || args+=(-S -400)
  if [ "${b3_style:-0}" = 1 ]; then args+=(-e); fi
  tmux -L "$sock" capture-pane "${args[@]}" 2>/dev/null
}
pty_keys() { keys "$@"; }
pty_pane_state() { tmux -L "$sock" list-panes -t "$sess:${b3_cap_pane:-panel}" -F '#{pane_dead}:#{pane_dead_status}' 2>/dev/null | head -1; }

# 等控制台自己的标题（`teamsmith pulse`）在稳定帧上。视界用 tests/lib/pty-wait.sh 的默认
# （基础 100 轮 + 仍在绘制时最多 5 倍 ≈ 300s），只防死等；耗尽一律红并报「没等到」（P316：
# 没有机器前提，没有 SKIP 出口）。耗时只是参考读数。
wait_console() { # <outfile> <label>
  wait_frame "$1" "$2" 'teamsmith pulse'
}

# 把 pty-wait 的 rc 翻成夹具的断言：0 → ✓；其它（含「没等到」）→ ✗。
b3_wait_verdict() { # <rc> <ok text> <bad text>
  case "$1" in
    0) ok "$2" ;;
    3) bad "$3" ;;   # P316：没有机器前提/ SKIP 出口；耗尽就是「没等到」
    *) bad "$3" ;;
  esac
}

# 等面板帧满足 needle... 后把捕获写到 <outfile>（needle 以 `!` 开头表示必须缺席）。
wait_frame() { # <outfile> <label> <needle...>
  local _out="$1" _label="$2"; shift 2
  local PTY_WAIT_PAUSE=0.4 PTY_SETTLE_PAUSE=0.25   # 视界用 pty-wait 的默认（只防死等）
  pty_wait_frame "$_out" "$_label" "$@"
}

# P68：固定 sleep + 单次 cap_has/cap_not 的替代（稳定帧上等到 needle 再断言；耗尽按 D33 分派）。
wait_cap_has() { # <file name> <needle> <message>
  local f="$tmp/$current/$1" needle="$2" msg="$3"
  if wait_frame "$f" "$msg" "$needle"; then
    assert_has "$f" "$needle" "$msg"
  else
    b3_wait_verdict $? "$msg" "$msg（稳定帧里没等到 [$needle]）"
  fi
}
wait_cap_not() { # <file name> <needle> <message>
  local f="$tmp/$current/$1" needle="$2" msg="$3"
  if wait_frame "$f" "$msg" "!$needle"; then
    assert_not "$f" "$needle" "$msg"
  else
    b3_wait_verdict $? "$msg" "$msg（稳定帧里 [$needle] 一直没消失）"
  fi
}

# 等一个由工具自己写的文件里出现 <needle>（例如 `pulse up` 的日志点名窗口）：20 轮 × 0.5s = 10s。
wait_file_has() { # <file> <needle> <label>
  local file="$1" needle="$2" label="$3" i=1
  while [ "$i" -le "${B3_FILE_ITERS:-600}" ]; do
    grep -qF -- "$needle" "$file" 2>/dev/null && return 0
    sleep 0.5
    i=$((i + 1))
  done
  printf '  \033[33m·\033[0m 等待超时：%s（%s 轮/%s；%s 里缺 [%s]，最后两行：%s）\n' \
    "$label" "$((i - 1))" "${B3_FILE_ITERS:-600}" "$file" "$needle" \
    "$(tail -2 "$file" 2>/dev/null | tr '\n' ';')" >&2
  return 1
}

# 等某个窗口名从会话里消失（命令自己跑完，tmux 关窗）：30 轮 × 0.5s = 15s。
# P412：collapse 的辅助窗口 `cmd` 命令末尾有 `sleep 1`；它的存在与否会改变 `list-windows | wc -l` 的读数。
wait_window_gone() { # <window> <label>
  local win="$1" label="$2" i=1
  while [ "$i" -le 30 ]; do
    tmux -L "$sock" list-windows -t "$sess" -F '#{window_name}' 2>/dev/null | grep -qx -- "$win" || return 0
    sleep 0.5
    i=$((i + 1))
  done
  printf '  \033[33m·\033[0m 等待超时：%s（窗口 %s 还在；当前窗口表：%s）\n' \
    "$label" "$win" "$(tmux -L "$sock" list-windows -t "$sess" -F '#{window_name}' 2>/dev/null | tr '\n' ',')" >&2
  return 1
}

# 等窗格里的进程参数命中 <needle>（q 收起后窗口里应换成 --headless 巡检循环）：30 轮 × 0.5s = 15s。
wait_pane_args() { # <pane> <needle> <label>
  local pane="$1" needle="$2" label="$3" i=1 pid args
  while [ "$i" -le "${B3_ARGS_ITERS:-600}" ]; do
    pid="$(tmux -L "$sock" list-panes -t "$sess:$pane" -F '#{pane_pid}' 2>/dev/null | head -1)"
    args="$(ps -o args= -p "${pid:-0}" 2>/dev/null || true)"
    if [ -n "$args" ] && printf '%s' "$args" | grep -qF -- "$needle"; then return 0; fi
    sleep 0.5
    i=$((i + 1))
  done
  printf '  \033[33m·\033[0m 等待超时：%s（%s 轮/%s；窗格进程参数里缺 [%s]，最后读到 [%s]）\n' \
    "$label" "$((i - 1))" "${B3_ARGS_ITERS:-600}" "$needle" "${args:-（无）}" >&2
  return 1
}

# 等 capacity.log 的行数真的长过 <floor>（巡检还在跑的正证据）：30 轮 × 0.5s = 15s；成功时打印行数。
wait_capacity_growth() { # <file> <floor> <label>
  local file="$1" floor="$2" label="$3" i=1 c=0
  while [ "$i" -le "${B3_CAP_ITERS:-600}" ]; do
    c="$(grep -c . "$file" 2>/dev/null || echo 0)"
    if [ "${c:-0}" -gt "$floor" ]; then printf '%s\n' "$c"; return 0; fi
    sleep 0.5
    i=$((i + 1))
  done
  printf '  \033[33m·\033[0m 等待超时：%s（%s 轮/%s；%s 的行数停在 %s，没长过 %s）\n' \
    "$label" "$((i - 1))" "${B3_CAP_ITERS:-600}" "$file" "${c:-?}" "$floor" >&2
  return 1
}

if ! command -v tmux >/dev/null 2>&1; then
  printf 'panel-b3: tmux is required (the fixtures drive real panes)\n' >&2
  exit 3
fi
if ! command -v python3 >/dev/null 2>&1; then
  printf 'panel-b3: python3 is required (the pty drivers)\n' >&2
  exit 3
fi
if [ -z "$js" ]; then
  printf 'panel-b3: no node/bun runtime for the console bundle\n' >&2
  exit 3
fi
[ -f "$panel" ] || { printf 'panel-b3: no bundle at %s\n' "$panel" >&2; exit 3; }
[ -f "$stub" ] || { printf 'panel-b3: no stub at %s\n' "$stub" >&2; exit 3; }

# ---------------------------------------------------------------- fixture plumbing
server_up() { # <name> → fresh project + private tmux session
  current="$1"
  ROOT="$tmp/$1/root"
  mkdir -p "$ROOT"
  ( cd "$ROOT" && git init -q -b main && git config user.email b3@teamsmith && git config user.name b3 \
    && echo "# $1" > README.md && git add -A && git commit -qm init ) >/dev/null 2>&1
  mkdir -p "$ROOT/docs/team" "$ROOT/.pi/team/state"
  # P162：重启前的 kill-server 也要先证明私有 socket 生效（不成立 → 硬停，绝不静默回退）
  tmux_iso_require "panel-b3" "重起私有 server 前的 kill-server" --tmpdir "${TMUX_TMPDIR:-}" --sock-name "$sock"
  tmux -L "$sock" kill-server 2>/dev/null || true
  rm -f "${TMUX_TMPDIR:-/tmp}/tmux-$(id -u)/$sock" 2>/dev/null || true
  ( cd "$ROOT" && bash "$skill/scripts/team" init --session "$sess" --agents "dev verify" --vcs local \
      --gates "true" --docs docs/team --task-models 'routine=deepseek/deepseek-flash analysis=xai/grok-4.6 verify=kimi-coding/k3-256k' --pm-model 'deepseek/deepseek-flash' ) >"$tmp/$1/init.log" 2>&1 \
    || { printf 'panel-b3: team init failed\n' >&2; tail -3 "$tmp/$1/init.log" >&2; exit 3; }
  mkdir -p "$ROOT/.pi/team/state" "$ROOT/docs/team"
  tmux -L "$sock" new-session -d -s "$sess" -x 120 -y 32 -n bootstrap -c "$ROOT" 'sleep 900'
  tmux -L "$sock" set -g window-size manual 2>/dev/null || true
  state="$ROOT/.pi/team/state"
}

start_panel() { # [extra env assignments] [panel args...]
  local extra="${1:-}"
  [ $# -gt 0 ] && shift
  tmux -L "$sock" kill-window -t "$sess:panel" 2>/dev/null || true
  tmux -L "$sock" new-window -d -t "$sess" -n panel -c "$ROOT" \
    "TEAM_JS_BIN=$(printf '%q' "$js") $extra exec '$js' '$panel' --root '$ROOT' --state-dir '$state' \
      --team-cli '${panel_cli:-$stub}' --no-pulse --interval 1 ${*:-}"
  wait_panel
}

wait_panel() {
  local i
  for i in $(seq 1 60); do
    if tmux -L "$sock" capture-pane -p -t "$sess:panel" 2>/dev/null | grep -qF 'teamsmith pulse'; then
      sleep 0.4
      return 0
    fi
    sleep 0.25
  done
  printf 'panel-b3: the console pane never rendered (%s)\n' "$current" >&2
  tmux -L "$sock" capture-pane -p -t "$sess:panel" 2>/dev/null | tail -5 >&2
  return 1
}

cap() { tmux -L "$sock" capture-pane -p -t "$sess:panel" -S -400 2>/dev/null; }
cap_to() { cap > "$tmp/$current/${1:-cap}.txt"; }
cap_has() { local f="$tmp/$current/${2:-cap}.txt"; cap >"$f"; assert_has "$f" "$1" "捕获里有 [$1]"; }
cap_not() { local f="$tmp/$current/${2:-cap}.txt"; cap >"$f"; assert_not "$f" "$1" "捕获里没有 [$1]"; }
keys() { tmux -L "$sock" send-keys -t "$sess:panel" "$@" 2>/dev/null; }
conf() { printf '%s/panel.conf' "$state"; }
page_file() { printf '%s/panel-page' "$state"; }
conf_set() { mkdir -p "$state"; printf '%s\n' "$@" > "$(conf)"; }
page_of() { cat "$(page_file)" 2>/dev/null | tr -d '\n'; }
conf_of() { cat "$(conf)" 2>/dev/null || true; }
hash_state() { ( cd "$ROOT" && find .pi/team/state -type f | sort | while IFS= read -r f; do printf '%s ' "$f"; md5sum "$f" | cut -d' ' -f1; done ) | md5sum; }


# The action kinds present in a `--snapshot --targets` dump (comma-separated, sorted).
kinds_of() { # <file>
  python3 - "$1" <<'PYT'
import json, sys

try:
    data = json.load(open(sys.argv[1]))
except Exception as e:
    print(f"<unreadable: {e}>")
else:
    print(",".join(sorted({t["action"]["kind"] for t in data})))
PYT
}

# Which card id sits under the focus cursor (the board page's `›`), or `-` when there is none.
focused_id() { # <capture file>
  python3 - "$1" <<'PYF'
import re, sys

rows = [re.sub(r"\x1b\[[0-9;]*m", "", l.rstrip("\n")) for l in open(sys.argv[1], encoding="utf-8")]
ids = []
for r in rows:
    if "›" not in r:
        continue
    hit = re.search(r"›[^A-Za-z0-9]*([A-Za-z]+[0-9][0-9-]*)", r)
    if hit:
        ids.append(hit.group(1))
print(ids[0] if len(ids) == 1 else (",".join(ids) if ids else "-"))
PYF
}
# The whole row that carries the focus cursor: two rows may share an id (M48), so the title — not
# the id — is what tells the focused one apart. One cursor glyph must mean exactly one row; two
# cursors is a defect of its own, so the file never contains a row text in that case (a substring
# assertion must not be able to pass on two lit rows).
focused_row() { # <capture file>
  python3 - "$1" <<'PYR'
import re, sys

rows = [re.sub(r"\x1b\[[0-9;]*m", "", l.rstrip("\n")) for l in open(sys.argv[1], encoding="utf-8")]
hits = [r.strip() for r in rows if "›" in r]
if len(hits) == 1:
    print(hits[0])
elif hits:
    print(f"AMBIGUOUS-CURSOR:{len(hits)}")
else:
    print("-")
PYR
}
# The ids visible in the lane whose column contains <col> (1-based display column).
lane_ids() { # <capture file> <col>
  python3 - "$1" "$2" <<'PYL'
import re, sys

WIDE = [(0x1100,0x115f),(0x2e80,0x303e),(0x3041,0x33ff),(0x3400,0x4dbf),(0x4e00,0x9fff),(0xa000,0xa4cf),(0xac00,0xd7a3),(0xf900,0xfaff),(0xfe10,0xfe19),(0xfe30,0xfe6f),(0xff00,0xff60),(0xffe0,0xffe6)]

def cells(text):
    out = []
    for ch in text:
        out.append(ch)
        if any(a <= ord(ch) <= b for a, b in WIDE):
            out.append("")
    return out

rows = [re.sub(r"\x1b\[[0-9;]*m", "", l.rstrip("\n")) for l in open(sys.argv[1], encoding="utf-8")]
col = int(sys.argv[2])
ids = []
for r in rows:
    c = cells(r)
    win = "".join(c[col - 1 : col + 20]) if col - 1 < len(c) else ""
    hit = re.search(r"([A-Za-z]+[0-9][0-9-]*)", win)
    if hit:
        ids.append(hit.group(1))
print(",".join(ids))
PYL
}

# ---------------------------------------------------------------- 看板页在场（判行为，不判列宽）
# 120 列的并排档里，空车道按规格折成三列小框（openspec/specs/panel/spec.md「three-column frame」），
# 框里放不下 `已放弃` 这样的标签，所以「某个车道标签在帧上」不能当「看板页在场」的判据（P125 换形态后
# 它就恒假，P351 归因）。改判产品自己的两条行为：
#   ① 展开车道的头（`▾ 待办`）只在看板页画 —— 这一帧是不是看板页；
#   ② 目标表按图例顺序给出六条车道 —— 六条车道在不在（车道顺序由规格写死）。
# 车道清单来自产品自己的 `--snapshot --targets`（点击目标就是「这条车道在这里」的承诺），跑在同一个
# 夹具状态上，所以它判的是这一版的布局行为，不是某一档的列宽。前提：夹具的看板里至少还有一条展开的
# 车道（默认就是这样——空车道才折，而 `todo` 有卡片），车道头的字才在帧上。
board_anchor="▾ 待办"
board_lane_order="todo,wip,review,done,blocked,dropped"

board_lane_list() { # <outfile> → 按图例顺序去重的 lane-fold 车道名
  "$js" "$panel" --snapshot --targets --root "$ROOT" --state-dir "$state" --team-cli "${panel_cli:-$stub}" \
    --lang zh --theme dark --width 120 --height 32 --page 4 >"$1" 2>/dev/null
  python3 - "$1" <<'PYL'
import json, sys

try:
    data = json.load(open(sys.argv[1]))
except Exception as e:  # 读不出的 dump 必须让断言红，不能当成「六条车道都在」
    print(f"<unreadable: {e}>")
    raise SystemExit
seen = []
for t in data:
    a = t.get("action") or {}
    if a.get("kind") == "lane-fold" and a.get("lane") not in seen:
        seen.append(a.get("lane"))
print(",".join(seen))
PYL
}

board_anchor_hits() { # <capture file> → 帧上展开车道头的处数（读不到按 0，断言随之红）
  local n
  n="$(grep -cF -- "$board_anchor" "$1" 2>/dev/null)"
  printf '%s\n' "${n:-0}"
}

assert_board_page() { # <capture file> <label>
  local lanes hits
  lanes="$(board_lane_list "$tmp/$current/board-lanes.json")"
  hits="$(board_anchor_hits "$1")"
  if [ "$hits" -ge 1 ] && [ "$lanes" = "$board_lane_order" ]; then
    ok "$2（帧上是看板页：车道头 ${hits} 处；六条车道按图例顺序：${lanes}）"
  else
    bad "$2（帧上车道头 ${hits} 处、期望 ≥1；车道目标 [${lanes}]、期望 [${board_lane_order}]）"
  fi
}

assert_not_board_page() { # <capture file> <label>
  local hits
  hits="$(board_anchor_hits "$1")"
  if [ "$hits" -eq 0 ]; then
    ok "$2（帧上没有看板页的车道头）"
  else
    bad "$2（帧上出现看板页的车道头 ${hits} 处）"
  fi
}

# 6.1 的点击坐标从帧里取：行 = 画着那张卡的那一行，列 = 那张卡的 id 所在的显示列。P125 把未折叠
# 车道 19→22 列之后，写死的 25 落到卡片内边距那一列，点击就不再落在卡片上；从帧里取坐标的断言判的
# 是「画出来的这张卡片点得中」，换一版宽度分配也成立。取不到就打印空，由下面的断言红（不回落常数）。
card_point() { # <capture file> <card id> → "col row"（显示列/行，1-based）
  python3 - "$1" "$2" <<'PYX'
import re, sys

WIDE = [(0x1100,0x115f),(0x2e80,0x303e),(0x3041,0x33ff),(0x3400,0x4dbf),(0x4e00,0x9fff),(0xa000,0xa4cf),(0xac00,0xd7a3),(0xf900,0xfaff),(0xfe10,0xfe19),(0xfe30,0xfe6f),(0xff00,0xff60),(0xffe0,0xffe6)]

def cells(text):
    out = []
    for ch in text:
        out.append(ch)
        if any(a <= ord(ch) <= b for a, b in WIDE):
            out.append("")
    return out

rows = [re.sub(r"\x1b\[[0-9;]*m", "", l.rstrip("\n")) for l in open(sys.argv[1], encoding="utf-8")]
needle = sys.argv[2]
for row, r in enumerate(rows, 1):
    c = cells(r)  # 每个显示列一个元素（宽字符的第二列是空串），下标 + 1 就是显示列
    for i in range(len(c) - len(needle) + 1):
        if "".join(c[i:i + len(needle)]) != needle:
            continue
        before = c[i - 1] if i else ""
        after = c[i + len(needle)] if i + len(needle) < len(c) else ""
        if (before and before.isalnum()) or (after and after.isdigit()):  # 不是 P140 这类更长的 id
            continue
        print(i + 1, row)
        raise SystemExit
PYX
}

# Read one history lane's actual card ids and bottom count, by its bordered body cell.
board_history_window() { # <complete frame> <id prefix D or X>
  awk -F'│' -v pat="${2}[0-9][0-9]" '
    { lines[NR]=$0; if (!slot) for (i=2;i<NF;i++) if ($i ~ pat) { slot=i; break } }
    END {
      if (!slot) exit 1
      for(i=1;i<=NR;i++) {
        split(lines[i], cells, FS); cell=cells[slot]
        if (match(cell, pat)) ids=ids (ids=="" ? "" : ",") substr(cell, RSTART, RLENGTH)
        if (match(cell, /↓[0-9]+/)) { below=substr(cell, RSTART, RLENGTH); sub(/^↓/, "", below) }
      }
      print ids, below+0
    }' "$1"
}

board_first_hidden() { # <complete frame> <prefix> <expected full lane order, space-separated>
  local ids below i
  local actual=() expected=()
  read -r ids below < <(board_history_window "$1" "$2") || return 1
  IFS=, read -r -a actual <<< "$ids"
  read -r -a expected <<< "$3"
  for ((i=0; i<${#actual[@]}; i++)); do
    [ "${actual[i]}" = "${expected[i]:-}" ] || { printf 'actual window: %s; full order: %s\n' "$ids" "$3" >&2; return 1; }
  done
  [ "$below" -gt 0 ] && [ "$below" -eq "$((${#expected[@]} - i))" ] || {
    printf 'actual window: %s; hidden below: %s; full order: %s\n' "$ids" "$below" "$3" >&2; return 1;
  }
  printf '%s\n' "${expected[i]}"
}

# ---------------------------------------------------------------- scenarios

scn_pages() {
  section "pages · 三页 + panel-page 记忆（4.1）"
  server_up pages
  start_panel
  cap_has "项目进度" p1.txt
  cap_has "代理" p1.txt
  keys 2
  wait_cap_has p2.txt "任务看板" "捕获里有 [任务看板]"
  wait_cap_has p2.txt "活动变更" "捕获里有 [活动变更]"
  assert_eq "按 2 后 panel-page=2" "$(page_of)" "2"
  # The compose line opens from every page (B2's requirement, kept by the console).
  keys m
  wait_cap_has p2-compose.txt "Enter 发送" "捕获里有 [Enter 发送]"
  keys Escape
  sleep 0.3
  keys 3
  wait_cap_has p3.txt "延后队列" "捕获里有 [延后队列]"
  # P20/B6 改名：消息页说「往来」，不再说「线程」（目录/命令/英文 term 不变）。
  wait_cap_has p3-inbox "收件箱与往来" "捕获里有 [收件箱与往来]"
  if wait_frame "$tmp/$current/p3-inbox.txt" "消息页计数行（往来，无线程）" '收件箱' '往来' '!线程'; then
    assert_not "$tmp/$current/p3-inbox.txt" "线程" "捕获里没有 [线程]"
  else
    b3_wait_verdict $? "捕获里没有 [线程]" "消息页计数行没等到（超过等待上限）"
  fi
  assert_eq "按 3 后 panel-page=3" "$(page_of)" "3"
  keys m
  wait_cap_has p3-compose.txt "Enter 发送" "捕获里有 [Enter 发送]"
  keys Escape
  sleep 0.3
  # Relaunch: the page is restored (no key sent).
  start_panel
  cap_has "延后队列" p3-relaunch.txt
  assert_eq "重启后打开上次的页（panel-page=3）" "$(page_of)" "3"
  keys 1
  wait_cap_has p1-again.txt "项目进度" "捕获里有 [项目进度]"
  assert_eq "按 1 回总览" "$(page_of)" "1"
}

scn_settings() {
  section "settings · 设置浮层 + panel.conf（5.1/6.2）"
  server_up settings
  conf_set "lang=zh" "page=1" "activity=1" "mouse=1" "density=comfortable" "theme=auto"
  start_panel
  keys ,
  wait_cap_has overlay.txt "设置" "捕获里有 [设置]"
  # The selected row is language: Enter switches zh -> en and it applies on the next frame.
  keys Enter
  wait_cap_has lang-en.txt "language" "捕获里有 [language]"
  wait_file_has "$(conf)" "lang=en" "语言切换写进 panel.conf" || bad "语言偏好没等到落盘（超过等待上限）"
  assert_has "$(conf)" "lang=en" "切换语言写进 panel.conf"
  # Down three rows to the mouse preference and toggle it off.
  keys Down Down Down
  sleep 0.3
  keys Enter
  wait_file_has "$(conf)" "mouse=0" "鼠标开关写进 panel.conf" || bad "鼠标偏好没等到落盘（超过等待上限）"
  assert_has "$(conf)" "mouse=0" "鼠标开关写进 panel.conf"
  keys Down
  sleep 0.2
  keys Enter
  wait_file_has "$(conf)" "density=compact" "密度开关写进 panel.conf" || bad "密度偏好没等到落盘（超过等待上限）"
  assert_has "$(conf)" "density=compact" "密度开关写进 panel.conf"
  keys ,
  wait_cap_not overlay-closed.txt "设置" "捕获里没有 [设置]"
  # Relaunch keeps the preferences (English + the overlay values).
  start_panel
  cap_has "progress" relaunch.txt
  assert_match "$(conf)" '^lang=en$' "重启后语言偏好仍在"
  # defaultPage cycles over the five pages and wraps (P18/B2 left the cycle over three; B3 pinned
  # four; pulse-key-replies made page 5 a real page and pins five).
  keys ,
  sleep 0.6
  keys Down
  sleep 0.3
  local cyc
  for cyc in 2 3 4 5 1; do
    keys Enter
    wait_file_has "$(conf)" "page=$cyc" "defaultPage 循环到 $cyc" || bad "defaultPage 没等到（超过等待上限）循环到 $cyc"
    assert_eq "defaultPage 循环到 $cyc（五页 + 回绕）" "$(sed -n 's/^page=//p' "$(conf)" | tr -d '\n')" "$cyc"
  done
  keys Escape
  sleep 0.4
}

scn_conf() {
  section "settings · 坏/缺 panel.conf 走默认，机读出口不受影响（5.1）"
  server_up conf
  local -a cap_env=(TEAM_MEMINFO_FILE="$tmp/meminfo" TEAM_SWAPFILE_PATH="$tmp/swaps")
  printf 'MemTotal: 1000000 kB\nMemAvailable: 4040000 kB\nSwapFree: 0 kB\n' > "$tmp/meminfo"
  printf 'Filename Type Size Used Priority\n' > "$tmp/swaps"
  ( cd "$ROOT" && env "${cap_env[@]}" bash "$skill/scripts/team" monitor --print --width 120 --height 20 ) >"$tmp/$current/print-a.txt" 2>/dev/null
  mkdir -p "$state"; printf '\000\001garbage\377\n' > "$(conf)"
  ( cd "$ROOT" && env "${cap_env[@]}" bash "$skill/scripts/team" monitor --print --width 120 --height 20 ) >"$tmp/$current/print-b.txt" 2>/dev/null
  RC=$?
  assert_eq "坏 panel.conf 下 --print 退出 0" "$RC" "0"
  norm() { sed -E 's/[0-9]{2}:[0-9]{2}:[0-9]{2}/TIME/' "$1"; }
  if diff <(norm "$tmp/$current/print-a.txt") <(norm "$tmp/$current/print-b.txt") >/dev/null; then
    ok "坏 panel.conf 与无 panel.conf 的 --print 逐字一致（除时间戳）"
  else
    bad "坏 panel.conf 改变了 --print 的内容"; diff <(norm "$tmp/$current/print-a.txt") <(norm "$tmp/$current/print-b.txt") | head -4
  fi
  # The TUI falls back to the defaults (zh).
  start_panel
  cap_has "项目进度" tui-defaults.txt
}

scn_queue() {
  section "queue · 队列列表 + 全文只读（4.3）"
  server_up queue
  local ob="$state/outbox"
  mkdir -p "$ob/held"
  printf 'kind: notify\ntarget: pm\n---\n第一行\n第二行\n' > "$ob/1758000000000-001-pm.msg"
  printf 'kind: say\ntarget: pm\n---\n排队中的第二条\n' > "$ob/1758000001000-002-pm.msg"
  printf 'kind: notify\ntarget: pm\n---\n被扣住的副本\n' > "$ob/held/1757990000000-003-pm.msg"
  local before after
  before="$(hash_state)"
  start_panel
  keys 3
  wait_cap_has queue-list.txt "延后队列 2" "捕获里有 [延后队列 2]"
  wait_cap_has queue-list.txt "1758000001000-002-pm.msg" "捕获里有 [1758000001000-002-pm.msg]"
  wait_cap_has queue-list.txt "滞留" "捕获里有 [滞留]"
  wait_cap_has queue-list.txt "扣住原因：draft-raced" "捕获里有 [扣住原因：draft-raced]"
  keys Enter
  wait_cap_has queue-view.txt "条目全文" "捕获里有 [条目全文]"
  cap_has "第一行" queue-view.txt
  cap_has "第二行" queue-view.txt
  keys Escape
  wait_cap_has queue-back.txt "延后队列 2" "捕获里有 [延后队列 2]"
  after="$(hash_state)"
  # The page/conf files are the console's own; the queue must be byte-identical.
  local qbefore qafter
  qbefore="$(cd "$ROOT" && find .pi/team/state/outbox -type f | sort | xargs -r md5sum | md5sum)"
  keys 1
  sleep 0.8
  qafter="$(cd "$ROOT" && find .pi/team/state/outbox -type f | sort | xargs -r md5sum | md5sum)"
  assert_eq "查看全文/翻页后队列逐字节不变" "$qafter" "$qbefore"
  [ "$before" != "$after" ] && ok "夹具自检：state 的指纹确实变了（面板写了 page/conf 这两处）" \
    || bad "夹具自检：state 指纹没变（断言可能是空的）"
}

scn_workdetail() {
  section "workdetail · P20/B5 工作页看板行：焦点 / 详情 / 原地返回 / 空与降级无死项"
  server_up workdetail
  wcap() { cap > "$tmp/$current/$1.txt"; }
  wfile() { printf '%s/%s.txt' "$tmp/$current" "$1"; }
  conf_set "lang=zh" "page=2" "activity=1" "mouse=1" "density=comfortable" "theme=dark"
  printf '2\n' > "$(page_file)"
  start_panel

  # ① ↓ 聚焦第一绘制行（P14），enter 打开详情，仍在第 2 页
  keys Down; sleep 0.6
  wcap focus
  assert_eq "B5 ↓ 后焦点在第一绘制行 P14" "$(focused_id "$(wfile focus)")" "P14"
  assert_eq "B5 工作页焦点光标恰好一个" "$(grep -o '›' "$(wfile focus)" | wc -l | tr -d ' ')" "1"
  keys Enter; sleep 1.4
  wcap detail
  assert_has "$(wfile detail)" "详情 P14" "B5 enter 打开第一行的详情"
  assert_has "$(wfile detail)" "[brief]" "B5 详情第一个文件 tab 默认打开"
  assert_not "$(wfile detail)" "任务看板" "B5 详情替换了工作页的块"
  assert_eq "B5 打开详情后仍在第 2 页" "$(page_of)" "2"

  # ② q 原地回工作页
  keys q; sleep 0.8
  wcap back-q
  assert_has "$(wfile back-q)" "任务看板" "B5 q 回到工作页"
  assert_not "$(wfile back-q)" "详情 P14" "B5 q 关掉了详情"
  assert_eq "B5 返回后 panel-page 仍是 2" "$(page_of)" "2"

  # ③ ↓ 再走一行：焦点到 V14（走的是绘制顺序）
  keys Down; sleep 0.5
  wcap focus-2
  assert_eq "B5 ↓ 沿绘制顺序到 V14" "$(focused_id "$(wfile focus-2)")" "V14"

  # ④ 看板页：enter 开详情、esc 回看板页（不是工作页）。焦点状态两页共用（按 entry id），
  # 工作页刚把它走到 V14，所以看板页打开的也是 V14 —— 验证的是「返回原页」，不是 id。
  keys 4; sleep 1
  wcap board
  assert_board_page "$(wfile board)" "B5 切到看板页"
  assert_eq "B5 焦点状态两页共用（看板页也在 V14）" "$(focused_id "$(wfile board)")" "V14"
  keys Enter; sleep 1.4
  wcap board-detail
  assert_has "$(wfile board-detail)" "详情 V14" "B5 看板页 enter 打开焦点卡详情"
  keys Escape; sleep 0.8
  wcap board-back
  assert_board_page "$(wfile board-back)" "B5 esc 回到看板页"
  assert_eq "B5 看板页返回后 panel-page=4" "$(page_of)" "4"
  assert_eq "B5 看板页返回后焦点仍是 V14" "$(focused_id "$(wfile board-back)")" "V14"

  # ⑤ 点击：第一下聚焦 V14，第二下打开（直驱 pty，字节证据）
  local pstate="$tmp/$current/state-click"
  mkdir -p "$pstate"
  printf 'lang=zh\npage=2\nactivity=1\nmouse=1\ndensity=comfortable\ntheme=dark\n' > "$pstate/panel.conf"
  printf '2\n' > "$pstate/panel-page"
  python3 "$pty_direct" --js "$js" --panel "$panel" --root "$ROOT" --state-dir "$pstate" --team-cli "$stub" \
    --out "$tmp/$current/click.bin" --out2 "$tmp/$current/click-after.bin" --expect-enable yes \
    --click-col 20 --click-row 6 --click2-col 20 --click2-row 6 --cols 120 --rows 32 \
    >"$tmp/$current/click.log" 2>&1
  assert_eq "B5 直驱 pty：两次点击注入成功" "$?" "0"
  python3 - "$tmp/$current/click.bin" > "$tmp/$current/click-clean.txt" <<'PYW'
import re, sys
raw = open(sys.argv[1], "rb").read().decode("utf-8", "replace")
print(re.sub(r"\x1b\[[0-9;?]*[A-Za-z]", "", raw))
PYW
  if grep -qE '›\s*(·\s*)?V14' "$tmp/$current/click-clean.txt"; then
    ok "B5 第一次点击把焦点移到 V14"
  else
    bad "B5 第一次点击没有聚焦 V14"
  fi
  if LC_ALL=C grep -aq '详情 V14' "$tmp/$current/click-after.bin"; then
    ok "B5 第二次点击（同一行）打开 V14 的详情"
  else
    bad "B5 第二次点击没有打开详情"
  fi

  # ⑥ 空看板 + 预览块也清空：没有光标、没有行键、没有 focus/open-focused 目标、enter 不开任何东西
  python3 - "$tmp/$current/empty.json" <<'PYE'
import json, sys
json.dump({"rows": [], "counts": {}, "total": 0, "deliveries": []}, open(sys.argv[1], "w"))
PYE
  printf '2\n' > "$(page_file)"
  start_panel "B3_STUB_BOARD_FILE='$tmp/$current/empty.json' B3_STUB_PREVIEWS=empty"
  keys Down; sleep 0.5
  keys Enter; sleep 0.8
  wcap empty
  assert_eq "B5 空看板 + 空预览块：没有焦点光标" "$(grep -o '›' "$(wfile empty)" | wc -l | tr -d ' ')" "0"
  assert_not "$(wfile empty)" "详情" "B5 空看板 + 空预览块：enter 不开详情"
  assert_eq "B5 空看板 + 空预览块：panel-page 仍是 2" "$(page_of)" "2"
  assert_not "$(wfile empty)" "↑/↓ 行" "B5 空看板 + 空预览块：键位带不发行键"
  B3_STUB_BOARD_FILE="$tmp/$current/empty.json" B3_STUB_PREVIEWS=empty "$js" "$panel" --snapshot --targets --root "$ROOT" --state-dir "$state" \
    --team-cli "$stub" --lang zh --theme dark --width 120 --height 32 --page 2 >"$tmp/$current/empty-targets.json" 2>/dev/null
  local kinds
  kinds="$(kinds_of "$tmp/$current/empty-targets.json")"
  case ",$kinds," in
    *",focus,"*|*",open-focused,"*) bad "B5 空看板 + 空预览块的目标表还有 focus/open-focused（$kinds）" ;;
    *) ok "B5 空看板 + 空预览块的目标表没有 focus/open-focused（$kinds）" ;;
  esac

  # ⑥b 空看板 + 预览行（P249）：↓ 落在页面行序的第一行（变更块首行），enter 开它的预览，q 原地返回
  start_panel "B3_STUB_BOARD_FILE='$tmp/$current/empty.json'"
  keys Down; sleep 0.6
  wcap empty-preview-focus
  assert_eq "B5 空看板 + 预览行：↓ 后恰好一个光标" "$(grep -o '›' "$(wfile empty-preview-focus)" | wc -l | tr -d ' ')" "1"
  if grep -qE '› +pulse-console' "$(wfile empty-preview-focus)"; then
    ok "B5 空看板 + 预览行：焦点落在变更块第一行（空看板不是丢掉活行的理由）"
  else
    bad "B5 空看板 + 预览行：焦点没有落到变更块第一行"
  fi
  keys Enter; sleep 1.4
  wcap empty-preview-detail
  assert_has "$(wfile empty-preview-detail)" "[proposal]" "B5 空看板 + 预览行：enter 打开变更预览（proposal tab）"
  assert_has "$(wfile empty-preview-detail)" "the proposal body" "B5 空看板 + 预览行：变更预览渲染正文"
  assert_not "$(wfile empty-preview-detail)" "任务看板" "B5 变更预览替换了工作页的块"
  assert_eq "B5 打开预览后仍在第 2 页" "$(page_of)" "2"
  keys q; sleep 0.8
  wcap empty-preview-back
  assert_has "$(wfile empty-preview-back)" "活动变更" "B5 预览 q 回工作页"
  assert_not "$(wfile empty-preview-back)" "详情" "B5 预览 q 关掉了详情"
  assert_eq "B5 预览返回后 panel-page 仍是 2" "$(page_of)" "2"

  # ⑥c 空看板 + 只有规格块一行（P249 的第三个夹具）：↓ 落到 specs 行，enter 开 spec 预览
  start_panel "B3_STUB_BOARD_FILE='$tmp/$current/empty.json' B3_STUB_PREVIEWS=specs-only"
  keys Down; sleep 0.6
  wcap specs-focus
  assert_eq "B5 空看板 + 规格行：↓ 后恰好一个光标" "$(grep -o '›' "$(wfile specs-focus)" | wc -l | tr -d ' ')" "1"
  if grep -qE '› +panel' "$(wfile specs-focus)"; then
    ok "B5 空看板 + 规格行：焦点落在规格块的那一行"
  else
    bad "B5 空看板 + 规格行：焦点没有落到规格块"
  fi
  keys Enter; sleep 1.4
  wcap specs-detail
  assert_has "$(wfile specs-detail)" "[spec]" "B5 规格预览：spec tab 默认打开"
  assert_has "$(wfile specs-detail)" "Requirement: One" "B5 规格预览：渲染 spec 正文"
  assert_eq "B5 规格预览返回后仍在第 2 页" "$(page_of)" "2"
  keys q; sleep 0.8

  # ⑦ 60x10 降级 + 预览块清空：没有光标、没有行键、没有死项目标（旧断言的新夹具）
  start_panel "B3_STUB_PREVIEWS=empty"
  tmux -L "$sock" resize-window -t "$sess:panel" -x 60 -y 10 2>/dev/null || true
  sleep 1.4
  keys Down; sleep 0.5
  keys Enter; sleep 0.8
  wcap degraded
  assert_eq "B5 60x10 降级 + 空预览块：没有焦点光标" "$(grep -o '›' "$(wfile degraded)" | wc -l | tr -d ' ')" "0"
  assert_not "$(wfile degraded)" "详情" "B5 60x10 降级 + 空预览块：enter 不开详情"
  assert_not "$(wfile degraded)" "↑/↓ 行" "B5 60x10 降级 + 空预览块：键位带不发行键"
  B3_STUB_PREVIEWS=empty "$js" "$panel" --snapshot --targets --root "$ROOT" --state-dir "$state" --team-cli "$stub" \
    --lang zh --theme dark --width 60 --height 10 --page 2 >"$tmp/$current/degraded-targets.json" 2>/dev/null
  kinds="$(kinds_of "$tmp/$current/degraded-targets.json")"
  case ",$kinds," in
    *",focus,"*|*",open-focused,"*) bad "B5 60x10 降级 + 空预览块的目标表还有 focus/open-focused（$kinds）" ;;
    *) ok "B5 60x10 降级 + 空预览块的目标表没有 focus/open-focused（$kinds）" ;;
  esac

  # ⑦b 60x10 降级 + 预览行：↓ 落到一盏可开的预览行，enter 打开它的预览（不留在板内死路上）
  start_panel
  tmux -L "$sock" resize-window -t "$sess:panel" -x 60 -y 10 2>/dev/null || true
  sleep 1.4
  keys Down; sleep 0.6
  wcap degraded-preview-focus
  assert_eq "B5 60x10 降级 + 预览行：恰好一个光标" "$(grep -o '›' "$(wfile degraded-preview-focus)" | wc -l | tr -d ' ')" "1"
  keys Enter; sleep 1.4
  wcap degraded-preview-detail
  if grep -qE '\[(proposal|spec|D[0-9]+)\]' "$(wfile degraded-preview-detail)"; then
    ok "B5 60x10 降级：enter 打开的是预览（不是板内死项）"
  else
    bad "B5 60x10 降级：enter 没有打开预览"
  fi
  assert_eq "B5 60x10 降级预览返回后仍在第 2 页" "$(page_of)" "2"
  keys q; sleep 0.8

  # ⑧ 一页一行序（delta 的场景：板 2 行 + 规格 1 行）：三↓ 依次落在板首行、板次行、规格块行
  python3 - "$tmp/$current/two.json" <<'PYW2'
import json, sys
json.dump({"rows": [
    {"id": "P14", "title": "一", "agent": "dev", "branch": "task/P14", "deps": "-", "state": "wip", "phase": "apply"},
    {"id": "V14", "title": "二", "agent": "verify", "branch": "-", "deps": "P14", "state": "todo", "phase": "verify"},
], "counts": {"todo": 1, "wip": 1, "review": 0, "done": 0, "blocked": 0, "dropped": 0}, "total": 2, "deliveries": []}, open(sys.argv[1], "w"))
PYW2
  start_panel "B3_STUB_BOARD_FILE='$tmp/$current/two.json' B3_STUB_PREVIEWS=specs-only"
  keys Down; sleep 0.5
  wcap walk-1
  assert_eq "B5 一页一行序：第一 ↓ 落在板首行 P14" "$(focused_id "$(wfile walk-1)")" "P14"
  assert_eq "B5 一页一行序：第一步恰好一个光标" "$(grep -o '›' "$(wfile walk-1)" | wc -l | tr -d ' ')" "1"
  keys Down; sleep 0.4
  wcap walk-2
  assert_eq "B5 一页一行序：第二 ↓ 落在板次行 V14" "$(focused_id "$(wfile walk-2)")" "V14"
  assert_eq "B5 一页一行序：第二步恰好一个光标" "$(grep -o '›' "$(wfile walk-2)" | wc -l | tr -d ' ')" "1"
  keys Down; sleep 0.5
  wcap walk-3
  if grep -qE '› +panel' "$(wfile walk-3)"; then
    ok "B5 一页一行序：第三 ↓ 跨块落到规格行"
  else
    bad "B5 一页一行序：第三 ↓ 没有跨到规格行（跨块断掉）"
  fi
  assert_eq "B5 一页一行序：第三步恰好一个光标" "$(grep -o '›' "$(wfile walk-3)" | wc -l | tr -d ' ')" "1"
  keys Enter; sleep 1.2
  wcap walk-open
  assert_has "$(wfile walk-open)" "[spec]" "B5 一页一行序：规格行 enter 开 spec 预览"
  assert_eq "B5 一页一行序：预览仍在第 2 页" "$(page_of)" "2"
  keys q; sleep 0.7
  wcap walk-back
  assert_eq "B5 一页一行序：关闭后焦点仍在同一行" "$(grep -cE '› +panel' "$(wfile walk-back)")" "1"

  # ⑨ 变更行与决策行各自开自己的 source（delta 的场景）：默认夹具里走到 D40，enter 开决策预览
  start_panel
  wfocused=-1
  for wi in $(seq 1 30); do
    if cap | grep -qE '› +D40'; then wfocused=0; break; fi
    keys Down; sleep 0.25
  done
  assert_eq "B5 决策行：↓ 在 30 步内走到决策块第一行 D40" "$wfocused" "0"
  keys Enter; sleep 1.4
  wcap decision-detail
  assert_has "$(wfile decision-detail)" "[D40]" "B5 决策预览：tab 是条目号 D40"
  assert_has "$(wfile decision-detail)" "D40 body" "B5 决策预览：渲染条目正文"
  assert_has "$(wfile decision-detail)" "deeper addendum" "B5 决策预览：同号补记留在正文里"
  assert_eq "B5 决策预览：打开后仍在第 2 页" "$(page_of)" "2"
  keys q; sleep 0.8
  wcap decision-back
  assert_has "$(wfile decision-back)" "最近决策" "B5 决策预览：q 原地回工作页"
  assert_not "$(wfile decision-back)" "详情" "B5 决策预览：q 关掉了详情"
}

scn_mouse() {
  section "mouse · SGR 直驱 + tmux 全链路（6.3）"
  server_up mouse
  conf_set "lang=zh" "page=1" "activity=1" "mouse=1" "density=comfortable" "theme=dark"
  # (a) direct pty with the preference on: enable sequence + a click on the 工作 tab switches the page.
  python3 "$pty_direct" --js "$js" --panel "$panel" --root "$ROOT" --state-dir "$state" --team-cli "$stub" \
    --out "$tmp/$current/direct-on.bin" --expect-enable yes --expect-page 2 --click-col 12 --click-row 2 \
    >"$tmp/$current/direct-on.log" 2>&1
  assert_eq "直驱 pty：鼠标开 → 有 enable 序列且点页签切到 P2" "$?" "0"
  # (b) preference off: no sequence at all, and the click does nothing.
  conf_set "lang=zh" "page=1" "activity=1" "mouse=0" "density=comfortable" "theme=dark"
  rm -f "$(page_file)"
  python3 "$pty_direct" --js "$js" --panel "$panel" --root "$ROOT" --state-dir "$state" --team-cli "$stub" \
    --out "$tmp/$current/direct-off.bin" --expect-enable no --expect-page "" --click-col 12 --click-row 2 \
    >"$tmp/$current/direct-off.log" 2>&1
  assert_eq "直驱 pty：鼠标关 → 0 个鼠标序列" "$?" "0"
  if [ "$(page_of)" = "2" ]; then
    bad "鼠标关时点击页签仍然切了页（click 不该生效）"
  else
    ok "鼠标关时点击页签没有切页"
  fi
  if grep -qF $'\033[?1000h' "$tmp/$current/direct-off.bin"; then
    bad "鼠标关时仍写了 1000h"
  else
    ok "鼠标关的原始字节里没有 1000h/1006h"
  fi
  # (d) the overlay's mouse toggle takes effect on the next frame: after toggling it off the console
  # emits the disable sequence (and no new enable), and the tab click no longer switches pages.
  conf_set "lang=zh" "page=1" "activity=1" "mouse=1" "density=comfortable" "theme=dark"
  rm -f "$(page_file)"
  python3 "$pty_direct" --js "$js" --panel "$panel" --root "$ROOT" --state-dir "$state" --team-cli "$stub" \
    --out "$tmp/$current/toggle.bin" --expect-enable yes --toggle-mouse-off --click-col 12 --click-row 2 \
    >"$tmp/$current/toggle.log" 2>&1
  assert_eq "直驱 pty：浮层里关掉鼠标 → 下一帧发出 disable 序列" "$?" "0"
  if [ "$(page_of)" = "2" ]; then
    bad "关掉鼠标后点击页签仍切页"
  else
    ok "关掉鼠标后点击页签无效（偏好已即时生效）"
  fi
  assert_has "$(conf)" "mouse=0" "浮层写回 panel.conf"

  # (c) the full chain: a real terminal clicks the m hint and the compose line opens.
  conf_set "lang=zh" "page=1" "activity=1" "mouse=1" "density=comfortable" "theme=dark"
  start_panel
  python3 "$pty_tmux" --sock "$sock" --session "$sess" --pane "$sess:panel" --hint "m 写信" \
    --out "$tmp/$current/chain.bin" --rows 32 --cols 120 >"$tmp/$current/chain.log" 2>&1
  assert_eq "tmux 全链路：点在 m 提示上" "$?" "0"
  wait_cap_has chain-compose.txt "Enter 发送" "捕获里有 [Enter 发送]"
}

scn_wheel() {
  section "mouse · 滚轮滚动（6.3）"
  server_up wheel
  conf_set "lang=zh" "page=3" "activity=1" "mouse=1" "density=comfortable" "theme=dark"
  # The wheel shifts the patrol block's visible window (the stub has five lines). tmux keeps wheel
  # events for itself even when the pane has requested reporting (measured), so the wheel is driven
  # the same way the reference measurement was: directly on the pty (the click chain keeps tmux).
  python3 "$pty_direct" --js "$js" --panel "$panel" --root "$ROOT" --state-dir "$state" --team-cli "$stub" \
    --out "$tmp/$current/wheel.bin" --out2 "$tmp/$current/wheel-after.bin" --expect-enable yes \
    --click-col 72 --click-row 6 --wheel down --wheel-clicks 3 >"$tmp/$current/wheel.log" 2>&1
  assert_eq "直驱 pty：滚轮事件已注入且退出 0" "$?" "0"
  if grep -qF '10:00:00Z' "$tmp/$current/wheel-after.bin"; then
    bad "滚轮后滚出的帧里还有 10:00:00Z（窗口没有后移）"
  elif grep -qF '10:45:00Z' "$tmp/$current/wheel-after.bin"; then
    ok "滚轮下滚 3 格：可见窗口后移（10:00:00Z 移出、10:45:00Z 进入）"
  else
    bad "滚轮后滚出的帧里没有 10:45:00Z（滚动没生效）"; head -c 300 "$tmp/$current/wheel-after.bin" | cat -v
  fi
}

scn_resize() {
  section "layout · resize 实时重排（5.2）"
  server_up resize
  tmux -L "$sock" resize-window -t "$sess:panel" -x 99 -y 32 2>/dev/null || true
  start_panel
  tmux -L "$sock" resize-window -t "$sess:panel" -x 99 -y 32 2>/dev/null || true
  sleep 0.6
  cap_to narrow
  # Reflow to the wide tier: the agent table and the right block share a row.
  tmux -L "$sock" resize-window -t "$sess:panel" -x 160 -y 32 2>/dev/null || true
  sleep 1.2
  cap_to wide
  # Two columns sharing a row: the left column, the interior gap and the right column's own content
  # on one line. (Not "both headers on one line": the columns are packed by priority and the
  # overview's new latest-reply card legitimately offsets their headers — the layout's contract is
  # side-by-side columns, not header pairing.)
  if grep -qE '│ +│ +[^│]' "$tmp/$current/wide.txt"; then
    ok "160 列：重排成双列（同一行里两列并排）"
  else
    bad "160 列：没有重排成双列"; sed -n '1,3p' "$tmp/$current/wide.txt"
  fi
  # Boundary captures at the four tiers (the real pane is resized for each).
  for w in 160 100 99 60 59; do
    tmux -L "$sock" resize-window -t "$sess:panel" -x "$w" -y 32 2>/dev/null || true
    sleep 0.9
    cap_to "w$w"
    if ! grep -q 'teamsmith pulse' "$tmp/$current/w$w.txt"; then
      bad "$w 列：帧是空的"
      continue
    fi
    if [ "$w" = "160" ] || [ "$w" = "100" ]; then
      if grep -qE '│ +│ +[^│]' "$tmp/$current/w$w.txt"; then
        ok "$w 列：双列（同一行里两列并排）"
      else
        bad "$w 列：应为双列"
      fi
    elif [ "$w" = "99" ] || [ "$w" = "60" ]; then
      if grep -qE '│ +│ +[^│]' "$tmp/$current/w$w.txt"; then
        bad "$w 列：不该是双列"
      else
        ok "$w 列：单列"
      fi
    else
      # The stub proves a live session, not work. At 59 columns the task column drops;
      # the same developer still shows P14 at 60 and the complete session size at 59.
      local frame="$tmp/$current/w$w.txt" at60="$tmp/$current/w60.txt"
      if [ "$(tmux -L "$sock" display-message -p -t "$sess:panel" '#{pane_width}')" = "$w" ] &&
        grep -qE '^│ (代理 +状态 +会话|agent +state +session) +│$' "$frame" &&
        grep -qE '^│ dev +● (已打开|Open) *41k/272k +│$' "$frame" &&
        grep -qE '^│ dev +● (会话已打开|已打开|Session open|Open) *P14 +' "$at60"; then
        ok "$w 列：最小档（会话状态简写、会话用量完整；60 列保留任务号）"
      else
        bad "$w 列：最小档或与 60 列的布局差异不符"
        grep -hE '^│ (代理 |agent |dev )' "$at60" "$frame"
      fi
    fi
  done
}

scn_collapse() {
  section "collapse · q 收起后巡检仍在跑（7.1）"
  server_up collapse
  # P68：本场景的稳定帧等待捕 pulse 窗口（控制台在这里，不在 panel 窗口）。
  local b3_cap_pane="pulse"
  # The patrol interval is 2s so the tick's capacity line grows inside the fixture window. It must
  # live in the project config, not the launcher's shell: `respawn-window` starts the headless loop
  # from the tmux server's environment, not from the collapsing pane's.
  printf 'TEAM_PULSE_INTERVAL=2\n' >> "$ROOT/.pi/team/config.sh"
  tmux -L "$sock" new-window -d -t "$sess" -n cmd -c "$ROOT" \
    "bash '$skill/scripts/team' pulse up > '$tmp/$current/up.log' 2>&1; sleep 1"
  # P68：等日志自己点名窗口（原来是 sleep 5 + 单次采样）。
  wait_file_has "$tmp/$current/up.log" "巡检已在" "pulse up 的日志点名窗口" \
    || bad "pulse up 的日志没等到点名窗口"
  assert_has "$tmp/$current/up.log" "巡检已在" "pulse up 起了窗口"
  # P68：等控制台自己的标题在稳定帧上（原来是 sleep 5 + 单次 capture-pane）。
  if wait_console "$tmp/$current/console.txt" "pulse 窗口里的控制台首帧"; then
    assert_has "$tmp/$current/console.txt" "teamsmith pulse" "pulse 窗口里是控制台"
  else
    b3_wait_verdict $? "pulse 窗口里是控制台" "pulse 窗口里没等到（超过等待上限）控制台"
  fi
  # 计数前先等辅助窗口 cmd 自己退掉：它的命令末尾有 `sleep 1`。P412 实测（2026-11-04 的快机）：控制台
  # 出首帧比它快，于是 wins_before 数到 [bootstrap,cmd,pulse] = 3；等到 q 收起 + wait_pane_args 之后 cmd
  # 已退，wins_after = 2，断言假红「期望 [3]，实际 [2]」（轮询实测窗口表：bootstrap → bootstrap,cmd →
  # bootstrap,cmd,pulse → bootstrap,pulse）。慢机上反而绿——读数时点压在竞态上。这条等待把读数钉在
  # 「只剩后端窗口」上，断言本身（q 收起不增删窗口）不变。
  wait_window_gone cmd "collapse：辅助窗口 cmd 自己退掉" \
    || bad "collapse：辅助窗口 cmd 没退掉（窗计数会把辅助窗口算进后端）"
  local wins_before wins_names_before
  wins_before="$(tmux -L "$sock" list-windows -t "$sess" | wc -l | tr -d ' ')"
  wins_names_before="$(tmux -L "$sock" list-windows -t "$sess" -F '#{window_name}' 2>/dev/null | tr '\n' ',')"
  # q collapses: same window, a headless tick loop, capacity.log keeps gaining lines.
  tmux -L "$sock" send-keys -t "$sess:pulse" q
  # P68：等窗口里的进程真的换成 --headless 巡检循环（原来是 sleep 3 后单次看 ps）。
  wait_pane_args "pulse" "--headless" "q 收起后的无界面巡检" \
    || bad "q 收起后窗口里的进程不是 --headless"
  local wins_after wins_names_after
  wins_after="$(tmux -L "$sock" list-windows -t "$sess" | wc -l | tr -d ' ')"
  wins_names_after="$(tmux -L "$sock" list-windows -t "$sess" -F '#{window_name}' 2>/dev/null | tr '\n' ',')"
  # 失败时把两张窗口表都写进结果行：下一次真走到这条红的人不必再轮询一次才知道差的是哪个窗口。
  if [ "$wins_after" = "$wins_before" ]; then
    ok "收前后窗口数不变（一个后端、一个窗口；窗口表 ${wins_names_before}）"
  else
    bad "收前后窗口数不变（一个后端、一个窗口）（期望 [$wins_before:${wins_names_before}]，实际 [$wins_after:${wins_names_after}]）"
  fi
  local pane_pid args
  pane_pid="$(tmux -L "$sock" list-panes -t "$sess:pulse" -F '#{pane_pid}' | head -1)"
  args="$(ps -o args= -p "$pane_pid" 2>/dev/null || true)"
  if printf '%s' "$args" | grep -q -- '--headless'; then
    ok "窗口里跑的是无界面巡检（$(printf '%s' "$args" | tr -s ' ' | cut -c1-80)）"
  else
    bad "窗口里的进程不是 --headless：$args"
  fi
  local c1 c2
  c1="$(grep -c . "$state/capacity.log" 2>/dev/null || echo 0)"
  if c2="$(wait_capacity_growth "$state/capacity.log" "${c1:-0}" "收起后巡检仍在跑（capacity.log 行数增长）")"; then
    ok "收起后巡检仍在跑（capacity.log $c1 → $c2 行）"
  else
    bad "收起后巡检停了（capacity.log $c1 → ${c2:-?} 行）"
  fi
  tmux -L "$sock" new-window -d -t "$sess" -n cmd2 -c "$ROOT" \
    "bash '$skill/scripts/team' pulse status > '$tmp/$current/status-headless.log' 2>&1; sleep 0.3; \
     bash '$skill/scripts/team' pulse up > '$tmp/$current/up2.log' 2>&1"
  # P68：两份由命令自己写的日志分别等（原来是 sleep 6 + 两次单次采样）。
  wait_file_has "$tmp/$current/status-headless.log" "无界面 tick" "pulse status 报无界面形态" \
    || bad "pulse status 没等到无界面形态"
  assert_has "$tmp/$current/status-headless.log" "无界面 tick" "pulse status 报无界面形态"
  wait_file_has "$tmp/$current/up2.log" "恢复成控制台" "pulse up 原地恢复控制台" \
    || bad "pulse up 没等到恢复控制台"
  assert_has "$tmp/$current/up2.log" "恢复成控制台" "pulse up 原地恢复控制台"
  if wait_console "$tmp/$current/restored.txt" "恢复后的控制台首帧"; then
    assert_has "$tmp/$current/restored.txt" "teamsmith pulse" "恢复后同一窗口里又是控制台"
  else
    b3_wait_verdict $? "恢复后同一窗口里又是控制台" "恢复后同一窗口里没等到（超过等待上限）控制台"
  fi
}

scn_board() {
  section "board · 看板页：第四页记忆 / 最近实际更新 / 原行焦点 / 车道滚动 / 鼠标"
  server_up board
  local work="$tmp/$current" board="$ROOT/docs/team/BOARD.md" board_cli="$tmp/$current/board-cli" name actual_state
  local panel_cli="$board_cli" real_date
  local clear=(TEAM_ROOT TEAM_MAIN_ROOT TEAM_ROOT_SOURCE TEAM_ROOT_WAS TEAM_CWD TEAM_PROJECT TEAM_SESSION
    TEAM_SESSION_FROM TEAM_PM_WINDOW TEAM_CONFIG TEAM_CONFIG_FILE TEAM_DOCS_DIR TEAM_DOCS_ABS TEAM_SKILL_DIR
    TEAM_STATE_DIR TEAM_STATE_DIR_EXPLICIT TMUX TMUX_PANE "${!TEAM_IDENTITY_@}")
  local isolated=(env)
  for name in "${clear[@]}"; do isolated+=(-u "$name"); done
  {
    printf '#!/usr/bin/env bash\nset -euo pipefail\nroot=%q\nreal=%q\nstub=%q\n' "$ROOT" "$skill/scripts/team" "$stub"
    printf 'unset'; printf ' %q' "${clear[@]}"; printf '\n'
    cat <<'BCLI'
cd -P -- "$root"
if [ "${3:-}" = __panel-data ]; then
  [ "$1" = --root ] && [ "$2" = "$root" ] && [ "${4:-}" = --block ] || exit 3
  case "${5:-}" in
    board|detail)
      # The same CLI read feeds the pane and, in the labeled phase, its saved receipt.
      if [ -n "${B3_REAL_READS:-}" ]; then
        reply="$B3_REAL_READS/$5.$BASHPID"
        if bash "$real" "$@" | tee -- "$reply"; then
          mv -- "$reply" "$B3_REAL_READS/$5.json"
        else
          rc=$?
          rm -f -- "$reply"
          exit "$rc"
        fi
        exit 0
      fi
      ;;
    *) exec "$stub" "$@" ;;
  esac
fi
exec bash "$real" "$@"
BCLI
  } > "$board_cli" && chmod +x "$board_cli" || { bad '无法准备真实看板入口'; return; }
  "$board_cli" paths > "$work/paths.json" && python3 - "$ROOT" "$work/paths.json" <<'BPATH'
import json, sys
from pathlib import Path
root = Path(sys.argv[1]).resolve()
paths = json.loads(Path(sys.argv[2]).read_text())
want = {"main_root": str(root), "worktree": str(root), "docs": str(root / "docs/team")}
if any(paths[key] != value for key, value in want.items()):
    raise SystemExit(f"board fixture identity mismatch: expected {want}, got {paths}")
BPATH
  if [ "$?" -ne 0 ]; then bad '真实 CLI 没有解析到夹具的 main_root/worktree/docs'; return; fi
  actual_state="$(cd "$ROOT" && "${isolated[@]}" bash -euc '
    . "$1"; CMD=paths; team_identity_resolve "$PWD"; team_load_config; printf "%s\n" "$TEAM_STATE_DIR"
  ' _ "$skill/scripts/lib/common.sh")" || { bad '无法核实真实 CLI 的默认状态目录'; return; }
  if [ "$actual_state" != "$state" ]; then bad "状态目录不一致：CLI=$actual_state，面板=$state"; return; fi
  printf '%s\n' "$actual_state" > "$work/state-path.txt"
  ok '真实 CLI 和面板使用同一私有项目及状态目录'

  real_date="$(command -v date)" || { bad '缺少 date'; return; }
  mkdir -p "$work/clock"
  {
    printf '#!/usr/bin/env bash\nreal=%q\nreads=%q\n' "$real_date" "$work/clock-reads.txt"
    cat <<'BCLOCK'
if [ "$#" -eq 2 ] && [ "$1" = -u ] && [ "$2" = +%Y-%m-%dT%H:%M:%SZ ]; then
  printf '%s\n' "$B3_BOARD_NOW" >> "$reads" && printf '%s\n' "$B3_BOARD_NOW"
else
  exec "$real" "$@"
fi
BCLOCK
  } > "$work/clock/date" && chmod +x "$work/clock/date" || { bad '无法准备受控时钟'; return; }
  board_at() {
    local second="$1"; shift
    PATH="$work/clock:$PATH" B3_BOARD_NOW="2026-01-02T00:00:0${second}Z" "$board_cli" board "$@" > "$work/write-$second.log" 2>&1 || {
      bad "真实 board $* 失败（write-$second.log）"; tail -4 "$work/write-$second.log"; return 1;
    }
  }
  row_stamp() { "$board_cli" board row "$1" | awk -F'|' '{v=$8; gsub(/^[ \t]+|[ \t]+$/, "", v); print v}'; }
  bfile() { printf '%s/%s.txt' "$work" "$1"; }
  # Use the same counted stable-frame wait; match order and the one cursor on the current screen,
  # not text left in tmux scrollback. The .observed file retains the derived reading for failures.
  bframe() { # <name> <order regex> <comma-separated order> <unique cursor regex> [extra needles]
    local file order_re="$2" wanted="$3" cursor_re="$4"
    file="$(bfile "$1")"; shift 4
    local needles=("$@")
    [ -z "$order_re" ] || needles+=("B3 order: [$wanted]")
    [ -z "$cursor_re" ] || needles+=("B3 focus: matched")
    if ( pty_cap() {
      tmux -L "$sock" capture-pane -p -t "$sess:panel" | awk -v order="$order_re" -v cursor="$cursor_re" -v narrow="${b3_narrow_cards:-0}" '
        { print; if (/›/) { count++; line=$0 }
          if (narrow && /^ ( |›) · M[0-9]+ +[^ ]/) {
            # Only the card readout loses its ID padding. The frame used for clicks stays raw.
            card=$0; sub(/^ ( |›) · /, "", card); sub(/ +/, " ", card); sub(/ *$/, "", card)
            cards[++n]=card
          }
          if (order!="") {
            raw=$0
            while (match(raw, order)) {
              part=substr(raw, RSTART, RLENGTH); gsub(/ +/, " ", part)
              ids=ids (ids=="" ? "" : ",") part
              raw=substr(raw, RSTART+RLENGTH)
            }
          }
        }
        END {
          print "B3 order: [" ids "]"
          if (cursor!="" && count==1 && line ~ cursor) print "B3 focus: matched"
          for (i=1; i<=n; i++) print "B3 card: [" cards[i] "]"
        }'
    }; wait_frame "$file.observed" "board/$file" "${needles[@]}" ); then
      awk '!/^B3 (order|focus|card):/' "$file.observed" > "$file"
    else
      bad "没有等到 $file（原读数：$file.observed）"
      return 1
    fi
  }

  local history=36 lane prefix i stamp done_order dropped_order
  {
    printf '| ID | 任务 | Agent | 分支 | 依赖 | 状态 | Teamsmith Updated UTC |\n|---|---|---|---|---|---|---|\n'
    printf '| M7 | Wip card | dev | - | - | wip |\n'
    for lane in done dropped; do
      prefix=D; [ "$lane" = done ] || prefix=X
      for ((i=1; i<=history; i++)); do
        printf '| %s%02d | Old | dev | - | - | %s |' "$prefix" "$i" "$lane"
        case "$i" in 2|4) printf ' 2025-01-01T00:00:%02dZ |' "$i" ;; esac
        printf '\n'
      done
    done
  } > "$board"
  for i in 9 8 39; do
    printf '# M%s\n\nBoard body M%s proof\n' "$i" "$i" > "$ROOT/docs/team/tasks/M$i-board.md"
  done
  board_at 1 add M9 'Card A' dev - && board_at 2 add M8 'Card B' dev - || return
  cp "$board" "$work/board-after-adds.md" || { bad '无法保存新增两行后的表'; return; }
  local order_re='M[89]'
  bstart() { start_panel && tmux -L "$sock" resize-window -t "$sess:panel" -x 120 -y 32; }
  conf_set 'lang=zh' 'page=1' 'activity=1' 'mouse=1' 'density=comfortable' 'theme=dark'
  rm -f "$(page_file)"
  bstart || { bad '看板面板未启动'; return; }
  keys 4
  bframe focus-a "$order_re" 'M8,M9' '› · M8' "$board_anchor" || return
  assert_board_page "$(bfile focus-a)" '按 4 切到看板页（六车道在场；后加的 M8 在前）'
  assert_eq '按 4 后 panel-page=4' "$(page_of)" '4'
  bstart && bframe relaunch "$order_re" 'M8,M9' '› · M8' "$board_anchor" || { bad '重启未恢复看板页'; return; }
  assert_eq '重启后 panel-page 仍是 4' "$(page_of)" '4'
  printf '9\n' > "$(page_file)"
  bstart && bframe oob '' '' '' '项目进度' "!$board_anchor" || { bad '非法页码未回到总览'; return; }
  assert_not_board_page "$(bfile oob)" 'panel-page=9：没有渲染看板页'
  keys 4
  bframe focus-reopen "$order_re" 'M8,M9' '› · M8' || return
  keys Down
  bframe focus-m9 "$order_re" 'M8,M9' '› · M9' || return
  board_at 3 assign M9 reviewer || return
  assert_eq 'M9 实际换人后写入第三个 UTC 秒' "$(row_stamp M9)" '2026-01-02T00:00:03Z'
  cp "$board" "$work/board-a-updated.md" || { bad '无法保存 A 实际更新后的表'; return; }
  keys r
  bframe focus-reordered "$order_re" 'M9,M8' '› · M9' || return
  ok '真实新增和换人：M8,M9 → M9,M8，焦点仍是 M9'
  stamp="$(row_stamp M8)"
  board_at 4 assign M8 'dev ' || return
  assert_eq 'M8 同值重写（尾空白）仍保留第二个 UTC 秒' "$(row_stamp M8),$stamp" '2026-01-02T00:00:02Z,2026-01-02T00:00:02Z'
  keys r
  bframe focus-noop "$order_re" 'M9,M8' '› · M9' || return
  keys Down
  bframe focus-b "$order_re" 'M9,M8' '› · M8' || return
  keys Enter
  bframe key-detail '' '' '' 'Board body M8 proof' '!Board body M9 proof' || return
  keys Escape
  bframe key-back "$order_re" 'M9,M8' '› · M8' || return
  ok '重排后 ↓/Enter 打开 M8 的真实任务书；Esc 返回仍选中 M8'
  local click_col click_row
  if read -r click_col click_row < <(card_point "$(bfile key-back)" M9); then
    python3 "$pty_direct" --js "$js" --panel "$panel" --root "$ROOT" --state-dir "$state" --team-cli "$board_cli" \
      --out "$work/click-card.bin" --click-col "$click_col" --click-row "$click_row" --cols 120 --rows 32 \
      --board-open M9 M8 'Board body M9 proof' > "$work/click-card.log" 2>&1
    assert_eq '直驱鼠标：一次点卡只选中 M9；再次点击读到 M9 正文；Esc 返回 M9' "$?" '0'
  else bad '当前帧没有 M9 的点击坐标'; fi

  # The live reader still supplies the same lane order in both grouped widths. A deliberately
  # shorter pane then makes the group follow the keyboard over the edge of its original frame.
  tmux -L "$sock" resize-window -t "$sess:panel" -x 99 -y 32 || { bad '无法改为 99 列'; return; }
  bframe grouped-99 "$order_re" 'M9,M8' '› · M8' "$board_anchor" '!╭─ ▾ 待办' || return
  tmux -L "$sock" resize-window -t "$sess:panel" -x 59 -y 12 || { bad '无法改为 59 列'; return; }
  bframe grouped-59 "$order_re" 'M9,M8' '› · M8' "$board_anchor" '!╭─ ▾ 待办' || return
  keys Right
  bframe grouped-wip '' '' '› ▸ M7' || return
  keys Right
  bframe grouped-history '' '' '› ✓ D04' || return
  local hidden='' id
  local tail_ids=()
  for ((i=history;i>=1;i--)); do if [ "$i" -ne 4 ] && [ "$i" -ne 2 ]; then printf -v id '%02d' "$i"; tail_ids+=("$id"); fi; done
  done_order='D04 D02'; dropped_order='X04 X02'
  for id in "${tail_ids[@]}"; do done_order+=" D$id"; dropped_order+=" X$id"; done
  for id in ${done_order#D04 }; do
    if ! grep -qF "$id" "$(bfile grouped-history)"; then hidden="$id"; fi
    keys Down
    bframe "grouped-$id" '' '' "› ✓ $id" || return
    [ -z "$hidden" ] || break
  done
  if [ -n "$hidden" ]; then ok "99/59 列保持同序；窄窗随键盘焦点跨过原窗边界，显示 $hidden"; else bad '窄窗没有可验证的首窗外旧行'; fi

  tmux -L "$sock" resize-window -t "$sess:panel" -x 120 -y 32 || { bad '无法恢复 120 列'; return; }
  keys Left
  bframe back-wip '' '' '› ▸ M7' '╭' || return
  keys Left
  bframe lane-first "$order_re" 'M9,M8' '› · M9' 'D36' 'X36' || return
  if read -r click_col click_row < <(card_point "$(bfile lane-first)" D04); then
    local before="$work/wheel-lane-before.txt" after="$work/wheel-lane-after.txt" hidden_done hidden_drop
    python3 "$pty_direct" --js "$js" --panel "$panel" --root "$ROOT" --state-dir "$state" --team-cli "$board_cli" \
      --out "$work/wheel-lane.bin" --out2 "$work/wheel-lane-after.bin" --no-click --wheel down --wheel-clicks 3 \
      --wheel-ready D36 --wheel-before-frame "$before" --wheel-after-frame "$after" \
      --click-col "$click_col" --click-row "$click_row" --cols 120 --rows 32 > "$work/wheel-lane.log" 2>&1
    assert_eq '直驱滚轮：取到同一进程的滚动前后整帧' "$?" '0'
    if hidden_done="$(board_first_hidden "$before" D "$done_order")" && hidden_drop="$(board_first_hidden "$before" X "$dropped_order")"; then
      ok "done/dropped 首窗：两张有时间的卡按时间倒序，旧卡从文件尾显示，首窗外分别是 $hidden_done/$hidden_drop，底边数量准确"
      assert_not "$before" "$hidden_done" 'done 首窗外的指定旧卡尚未出现'
      assert_not "$before" "$hidden_drop" 'dropped 首窗外的指定旧卡尚未出现'
      assert_has "$after" "$hidden_done" '内容区向下滚动后，done 首窗外的指定旧卡出现'
      assert_eq '滚 done 后 dropped 可见卡和底边数量未变' "$(board_history_window "$after" X)" "$(board_history_window "$before" X)"
      assert_eq '滚 done 后焦点仍在原卡' "$(focused_id "$after")" 'M9'
    else bad '两条历史栏的实际首窗、隐藏行或数量与原表不符'; fi
  else bad '当前帧没有 done 内容区坐标'; fi

  keys Down
  bframe before-removal "$order_re" 'M9,M8' '› · M8' || return
  awk '!/^\| M8 /' "$board" > "$board.tmp" && mv "$board.tmp" "$board" || { bad '无法移除 M8 夹具行'; return; }
  keys r
  bframe focus-vanished "$order_re" 'M9' '› · M9' '!M8' || return
  ok 'M8 离开看板后，焦点回到同栏首张 M9'

  # Same-ID rows use the same task file; their unique cursor is checked by row title instead.
  cat > "$board.tmp" <<'BDUP'
| ID | 任务 | Agent | 分支 | 依赖 | 状态 | Teamsmith Updated UTC |
|---|---|---|---|---|---|---|
| M39 | 第一条 | reviewer | - | - | todo | 2026-01-01T00:00:00Z |
| M39 | 第二条 | dev | - | - | todo | 2026-01-01T00:00:00Z |
| M48 | 第三条 | dev | - | - | todo |
| M49 | 第四条 | dev | - | - | todo | 2025-02-29T12:00:00Z |

| Risk | Item | Owner | Branch | Deps | Status | Date |
|---|---|---|---|---|---|---|
| M39 | 表外 | dev | - | - | blocked | 2099-01-01T00:00:00Z |
BDUP
  mv "$board.tmp" "$board" || { bad '无法写入重复 ID 夹具'; return; }
  local dup_re='M39 +第一条|M39 +第二条|M48 +第三条|M49 +第四条'
  local original='M39 第一条,M39 第二条,M48 第三条,M49 第四条'
  local reordered='M39 第二条,M39 第一条,M48 第三条,M49 第四条'
  bstart && bframe dup-1 "$dup_re" "$original" '› · M39 第一条' || { bad '等时、缺时、坏日期没有按约定首排'; return; }
  keys Down
  bframe dup-2 "$dup_re" "$original" '› · M39 第二条' || return
  board_at 5 assign M39 reviewer || return
  keys r
  bframe dup-refresh "$dup_re" "$reordered" '› · M39 第二条' || return
  "$board_cli" --root "$ROOT" __panel-data --block board > "$work/dup-data.json" && python3 - "$work/dup-data.json" <<'BTIMES'
import json, sys
rows = json.load(open(sys.argv[1]))["rows"]
actual = [(r["title"], r.get("updated_at")) for r in rows if r["id"] == "M39"]
want = [("第一条", "2026-01-01T00:00:00Z"), ("第二条", "2026-01-02T00:00:05Z"), ("表外", None)]
if actual != want:
    raise SystemExit(f"M39 row times: expected {want}, got {actual}")
BTIMES
  assert_eq '同 ID 分行比较：仅第二行获新时刻，表外日期不是更新时间' "$?" '0'
  assert_match "$board" '^\| M39 \| 表外 \| reviewer \| - \| - \| blocked \| 2099-01-01T00:00:00Z \|$' '表外同 ID 仍按旧业务规则换人，原自定义日期不变'
  keys Enter
  bframe dup-detail '' '' '' 'Board body M39 proof' || return
  keys Escape
  bframe dup-back "$dup_re" "$reordered" '› · M39 第二条' || return
  keys Down Down
  bframe dup-3 "$dup_re" "$reordered" '› · M48 第三条' || return
  ok '同 ID 是两个停靠点：等时按文件序；刷新上移后第二行仍唯一选中；打开/返回不串行；连按两次 ↓ 到第三条'
  board_at 6 set M48 blocked && board_at 7 set M48 blocked || return
  assert_eq '缺时间的 M48 实际改状态才补时间，重复 set 保留第六秒' \
    "$("$board_cli" board row M48 | awk -F'|' '{gsub(/[ \t]/, "", $7); gsub(/[ \t]/, "", $8); print $7 "," $8}')" 'blocked,2026-01-02T00:00:06Z'
  assert_eq '四次真实更新加一次重复行更新各只取一次时间；两次同值操作不取时间' \
    "$(cut -c18-19 "$work/clock-reads.txt" | paste -sd,)" '01,02,03,05,06'

  printf '2\n' > "$(page_file)"
  bstart && bframe dup-work-1 '' '' '›.*M39.*第一条' || { bad '工作页首行不是原表第一行'; return; }
  keys Down
  bframe dup-work-anchor '' '' '›.*M39.*第一条' || return
  keys Down
  bframe dup-work-2 '' '' '›.*M39.*第二条' || return
  keys Down
  bframe dup-work-3 '' '' '›.*M48.*第三条' || return
  ok '工作页仍沿真实文件顺序：同 ID 第一条、第二条、M48'

  # Keep the duplicate walk and detail refresh on the same private server_up board project.
  local real="$tmp/$current/live-labels" ledger="$ROOT/docs/team" live_env b3_visible=1
  local tty_idle='全部任务' title1='First' title2='Second' next='Neighbor' outside='Outside'
  local long_a='Shared label text beyond the control width A'
  local long_b='Shared label text beyond the control width B'
  # The real CLI's paths were verified above before any board setup.
  [ "$ROOT" = "$tmp/board/root" ] && [ "$(realpath "$ledger")" = "$ROOT/docs/team" ] ||
    { bad "P514: board writes require the isolated initialized ledger"; return; }
  mkdir -p "$real" || { bad "P514: cannot prepare label evidence directory"; return; }
  if [ -e "$ledger/task-labels.tsv" ] || [ -L "$ledger/task-labels.tsv" ]; then
    mv -- "$ledger/task-labels.tsv" "$real/init.tsv" || { bad "P514: cannot save the initial catalog"; return; }
  fi
  # M39's brief was created above for the nonempty detail assertion. Keep it as evidence
  # outside the ledger so the same ID now exercises the real no-file reply.
  mv -- "$ledger/tasks/M39-board.md" "$real/pre-label-M39-board.md" ||
    { bad "P497: cannot retire the earlier M39 brief before the empty-detail check"; return; }
  live_env="B3_REAL_READS='$real' FORCE_COLOR=3"
  lcli() { "$board_cli" --root "$ROOT" board "$@"; }
  lframe() {
    local tag="$1"; shift
    wait_frame "$(bfile "$tag")" "$tag" "$@" || { bad "P497: scene $tag did not reach its expected frame"; return 1; }
  }
  lfocus() {
    local tag="$1" label="$2"; shift 2
    lframe "$tag" "$@" || return 1
    focused_row "$(bfile "$tag")" > "$real/$tag.focus"
    assert_has "$real/$tag.focus" "$label" "P497: one cursor on $label"
  }
  lpress() { keys "$@"; }
  lmouse() { # <SGR button> <capture tag> <visible target>
    local x y
    read -r x y < <(card_point "$(bfile "$2")" "$3") ||
      { bad "P497: no mouse coordinate for $3 in $2"; return 1; }
    keys -l "$(printf '\033[<%s;%s;%sM' "$1" "$x" "$y")"
  }
  lchoose() { # keyboard choice while preserving the modal frame
    local tag="$1" key="$2" label="$3"; shift 3
    keys "$key"
    lframe "$tag-picker" "$label" "Esc 取消" || return 1
    keys "$@"
  }
  cat >"$ledger/BOARD.md" <<'BOARD'
# Board

| ID | Title | Agent | Branch | Deps | Status | Teamsmith Updated UTC |
|---|---|---|---|---|---|---|
| M39 | First | dev | - | - | todo | 2026-02-01T00:00:01Z |
| M39 | Second | verify | - | - | todo | 2026-02-01T00:00:02Z |
| M48 | Neighbor | dev | - | - | todo |
| M51 | Other | dev | - | - | todo |
| M52 | Cross lane | dev | - | - | wip |
BOARD
  local i
  for i in $(seq -w 1 40); do
    stamp=''
    case "$i" in 02|04) stamp="2026-02-01T00:00:${i}Z" ;; esac
    printf '| D%s | Done %s | dev | - | - | done | %s |\n' "$i" "$i" "$stamp"
    printf '| X%s | Dropped %s | dev | - | - | dropped | %s |\n' "$i" "$i" "$stamp"
  done >>"$ledger/BOARD.md"
  cat >>"$ledger/BOARD.md" <<'BOARD'

## Another table

| Ref | Risk | Owner | Branch | Deps | State |
|---|---|---|---|---|---|
| M39 | Outside | dev | - | - | todo |
BOARD
  lcli label define Bug --color '#0969da' --weight 3 &&
  lcli label define Urgent --color '#aa00aa' --weight 5 &&
  lcli label define Peer --color '#123456' --weight 10 &&
  lcli label define "$long_a" --color '#cccccc' &&
  lcli label define "$long_b" --color '#cccccc' &&
  lcli label define Cross --color '#aaaa00' &&
  lcli label define Empty --color '#010101' &&
  lcli label add M39 Bug Urgent && lcli label add M48 Peer "$long_a" &&
  lcli label add M51 "$long_b" && lcli label add M52 Cross &&
  lcli label add D01 Peer && lcli label add X01 Peer ||
    { bad "P497: cannot populate isolated label catalog"; return; }
  printf '4\n' > "$(page_file)"
  start_panel "$live_env"
  tmux -L "$sock" resize-window -t "$sess:panel" -x 160 -y 32
  bframe label-history-default 'M39 +(First|Second)' 'M39 Second,M39 First' '› · M39 Second' \
    'M39 Outside' 'D04' 'D02' 'D40' 'X04' 'X02' 'X40' '!D01' '!X01' || return
  lfocus label-dup-start "M39 $title2" '› · M39 Second' || return
  lpress Enter
  lframe dup-first-detail "详情 M39" "优先级 8" "● Bug" "● Urgent" "没有关联文件" || return
  cp "$real/detail.json" "$real/first-detail-reply.json"
  assert_has "$real/first-detail-reply.json" '"files": []' "P497: real file reply is empty"
  local b3_style=1
  lframe swatch-before '38;2;9;105;218' || return
  lcli label edit Bug --color '#33bb77' || { bad "P497: color-only write failed"; return; }
  lpress r
  lframe swatch-after '38;2;51;187;119' '!38;2;9;105;218' || return
  b3_style=0
  lframe swatch-plain '优先级 8' '● Bug' '● Urgent' '没有关联文件' || return
  ok "P497: color-only refresh repaints the open swatch; the name and 8 remain"
  lpress Escape
  lframe dup-first-return '› · M39 Second' || return
  lpress Down
  lfocus label-dup-next "M39 $title1" '› · M39 First' || return
  lpress Enter
  lframe dup-second-detail "详情 M39" "优先级 8" "● Bug" "● Urgent" "没有关联文件" || return
  lpress Escape
  lframe dup-second-return '› · M39 First' || return
  lpress Down
  lfocus label-dup-neighbor "M48 $next" '› · M48 Neighbor' || return
  lpress Up
  lframe batch-origin '› · M39 First' || return
  printf '# M51\n\nLabel board M51 proof\n' > "$ledger/tasks/M51-board.md"
  lpress Down Down Enter
  lframe batch-detail '详情 M51' 'Label board M51 proof' || return
  lpress Escape
  lframe dup-other '› · M51 Other' || return
  lpress Down
  lfocus dup-outside "M39 $outside" '› · M39 Outside' || return
  lpress Enter
  lframe dup-outside-detail "详情 M39" "没有关联文件" "!优先级" "!● Bug" || return
  lpress Escape
  lframe dup-outside-back '› · M39 Outside' || return
  lpress Up Up Up
  lframe dup-batched-up '› · M39 First' || return
  lpress Up
  lframe dup-priority-from '› · M39 Second' || return

  lchoose priority-start o 排序 Down Enter || return
  lfocus priority-start "M39 $title2" '› · M39 Second' 'D01' 'X01' '!D40' '!X40' || return
  lcli label edit Bug --weight 6 || { bad "P497: weight edit failed"; return; }
  lpress r
  if ! wait_file_has "$real/board.json" '"score":"11"' 'board refresh got changed score'; then bad "P497: refreshed score not received"; return; fi
  cp "$real/board.json" "$real/priority-board-reply.json"
  # Wait for the refreshed score in the detail before comparing the new rendered order.
  lpress Enter
  lframe dup-priority-detail '详情 M39' '优先级 11' '● Bug' || return
  lpress Escape
  lfocus dup-back "M39 $title2" '› · M39 Second' 'M48 Neighbor' || return
  if python3 - "$(bfile priority-start)" "$(bfile dup-back)" <<'PYORDER'
from pathlib import Path
import sys
def order(path):
    s = Path(path).read_text()
    return [s.index(x) for x in ("M39 First", "M39 Second", "M48 Neighbor", "M39 Outside")]
a, b = map(order, sys.argv[1:])
assert a[2] < a[0] < a[1] < a[3] and b[0] < b[1] < b[2] < b[3], (a,b)
PYORDER
  then ok "P497: weight-only refresh changes lane order (outside row stays unranked)"; else bad "P497: refresh did not reorder cards"; fi

  lchoose filter-bug t Bug Down Enter || return
  lfocus filter-bug "M39 $title2" '› · M39 Second' 'M39 First' '待办 2' '!M39 Outside' '!M48 Neighbor' || return
  lpress Down
  lframe filter-no-next '› · M39 Second' '!M39 Outside' || return
  lpress c
  lframe filter-folded '!M39 First' '!M39 Second' || return
  lpress Enter
  lframe filter-folded-detail '详情 M39' '优先级 11' || return
  lpress Escape
  lframe filter-folded-back '!详情 M39' '!M39 Second' || return
  lpress c
  lframe filter-unfolded '› · M39 Second' || return
  lchoose tie-recent o 最近更新 Up Enter || return
  bframe tie-recent 'M39 +(First|Second)' 'M39 Second,M39 First' '› · M39 Second' '● Bug' '待办 2' '!M39 Outside' || return
  lchoose tie-priority o 优先级 Down Enter || return
  bframe tie-priority 'M39 +(First|Second)' 'M39 First,M39 Second' '› · M39 Second' '● Bug' '待办 2' '!M39 Outside' || return
  # The chooser owns the pane. Down/Cursor, wheel, or clicking a page tab must not move the board.
  lpress t
  lframe filter-cancel 'Esc 取消' 'Empty' '全部任务' || return
  lmouse 65 filter-cancel 'Empty' || return
  lframe filter-wheel 'Esc 取消' '› ● Urgent' || return
  lpress 2 o Down
  lframe filter-modal 'Esc 取消' '› ● Peer' '!排序: 优先级' || return
  lpress Escape
  lfocus filter-cancelled "M39 $title2" '› · M39 Second' '!Esc 取消' || return
  lchoose filter-same t "$long_a" Down Down Down Enter || return
  lfocus filter-same "M48 $next" '› · M48 Neighbor' '!M39 First' '!M51 Other' || return
  lchoose filter-cross t Cross Down Down Enter || return
  lfocus filter-cross 'M52 Cross lane' '› ▸ M52 Cross lane' '!M48 Neighbor' || return
  lchoose filter-empty t Empty Down Enter || return
  lframe filter-empty '无匹配任务' '待办 0' '!›' || return
  lpress Enter
  lframe filter-no-open '无匹配任务' '!详情' || return
  lcli label edit Empty --name Renamed || { bad "P497: selected label rename failed"; return; }
  lpress r
  lframe filter-renamed "$tty_idle" '排序: 优先级' 'M39 First' 'M39 Outside' || return
  lpress o
  lframe default-picker '最近更新' 'Esc 取消' || return
  lpress Up Enter
  lframe history-restored '排序: 最近更新' 'D04' 'D02' 'D40' 'X04' 'X02' 'X40' '!D01' '!X01' || return

  # Work-page navigation uses original occurrence and opens the same files. Inserting a real
  # same-ID task before an outside detail must not transfer its label eligibility.
  lpress 2
  lframe dup-work 'M39' 'Outside' 'First' 'Second' '[工作]' || return
  lmouse 0 dup-work 'First' || return
  lfocus dup-work-1 First 'First' '[工作]' || return
  lpress Down
  lfocus dup-work-2 Second 'Second' '[工作]' || return
  lpress Down
  lfocus dup-work-3 Neighbor 'Neighbor' '[工作]' || return
  lmouse 0 dup-work-3 'Outside' || return
  lfocus dup-work-outside Outside 'Outside' '[工作]' || return
  mkdir -p "$ledger/reports"
  local outside_report="$ledger/reports/M39-dev.md"
  printf '# Fixture report\n\nOutside report before refresh\n' > "$outside_report"
  lpress Enter
  lframe dup-work-outside-detail '详情 M39' 'Outside report before refresh' '!优先级' '!● Bug' || return
  lcli add M39 Inserted dev - --allow-dup >"$real/insert.log" 2>&1 ||
    { bad "P497: actual task insertion before the outside row failed"; return; }
  # Advance the same file shown in the open reader, so an old frame cannot pass the absence check.
  printf '# Fixture report\n\nOutside report after refresh\n' > "$outside_report"
  lpress r
  if ! wait_file_has "$real/board.json" '"title":"Inserted"' "actual board reply has the new row"; then bad "P497: refresh did not read new task"; return; fi
  cp "$real/board.json" "$real/insert-board-reply.json"
  if python3 - "$real/insert-board-reply.json" <<'PYMEMBERSHIP'
import json, sys
rows = json.load(open(sys.argv[1]))["rows"]
assert [(r["title"], r["taskTable"]) for r in rows if r["id"] == "M39"] == [
    ("First", True), ("Second", True), ("Inserted", True), ("Outside", False)]
PYMEMBERSHIP
  then ok "P497: the actual refresh moved the real task into the former outside occurrence"
  else bad "P497: refresh receipt has wrong row identity"; fi
  lframe dup-work-outside-refreshed '详情 M39' 'Outside report after refresh' '!优先级' '!● Bug' || return
  lpress Escape
  lframe work-outside-back '[工作]' '!详情 M39' 'Outside' || return
  rm "$outside_report"
  lpress t o
  lframe work-scope '[工作]' '!Esc 取消' '!Sort:' || return

  # Corrupt and restore the real source once, with the same running console and real detail.
  lpress 4
  lframe valid-catalog '排序: 最近更新' 'M39 First' 'M39 Outside' || return
  lmouse 0 valid-catalog 'First' || return
  lframe valid-focus '› · M39 First' || return
  lpress Enter
  lframe valid-detail '详情 M39' '优先级 11' '● Bug' || return
  cp "$ledger/task-labels.tsv" "$real/valid.tsv"
  printf 'broken\tlabel\n' > "$real/bad.tsv"
  mv "$real/bad.tsv" "$ledger/task-labels.tsv"
  lpress r
  if ! wait_file_has "$real/board.json" '"unavailable": true' 'board reply marks labels unavailable'; then bad "P497: invalid input did not get a board result"; return; fi
  cp "$real/board.json" "$real/invalid-board-reply.json"
  lframe invalid-detail '详情 M39' '没有关联文件' '!优先级' '!● Bug' || return
  lpress Escape
  lframe invalid-board '标签不可用' 'M39 First' 'M39 Second' 'M39 Inserted' 'M39 Outside' 'M48 Neighbor' '!全部任务' || return
  cp "$real/valid.tsv" "$ledger/task-labels.tsv.new"
  mv "$ledger/task-labels.tsv.new" "$ledger/task-labels.tsv"
  lpress r
  lframe recovered-board "$tty_idle" '!标签不可用' 'M39 Inserted' 'M39 Outside' || return
  lpress Enter
  lframe recovered-detail '详情 M39' '优先级 11' '● Bug' || return
  lpress Escape
  lframe recovered-back "$tty_idle" '!详情 M39' || return
  lchoose remember o 排序 Down Enter || return
  lframe remember-priority '排序: 优先级' || return
  lchoose remember-label t Bug Down Enter || return
  lframe remember-label '● Bug' '排序: 优先级' '!M39 Outside' || return
  lpress 3
  lframe remember-other '![看板]' '!排序: 优先级' || return
  lpress 4
  lframe remember-return '● Bug' '排序: 优先级' '!M39 Outside' || return

  # Second console, same isolated project, English and 59 columns. Select both controls by mouse
  # using the current screen coordinates; use names that are identical at chip width.
  conf_set "lang=en" "page=4" "activity=1" "mouse=1" "density=comfortable" "theme=dark"
  cp "$(conf)" "$real/before-choices.conf"
  cat >"$real/editor.sh" <<'EDITOR'
#!/bin/sh
printf '%s\n' "$1" > .pi/team/state/editor.receipt
EDITOR
  chmod +x "$real/editor.sh"
  start_panel "$live_env TEAM_PANEL_EDITOR='$real/editor.sh'"
  tmux -L "$sock" resize-window -t "$sess:panel" -x 59 -y 32
  local b3_narrow_cards=1
  bframe en-default '' '' '' 't Labels: All tasks' 'o Sort: Recent updates' 'B3 card: [M39 Outside]' || return
  lmouse 0 en-default 't Labels' || return
  lframe en-labels 'Enter Apply' "$long_a" "$long_b" || return
  lmouse 0 en-labels "$long_b" || return
  bframe en-filter-b '' '' '' 'B3 card: [M51 Other]' 'o Sort: Recent updates' '!B3 card: [M48 Neighbor]' '!Enter Apply' || return
  lmouse 0 en-filter-b 't Labels' || return
  lframe en-labels-again 'Enter Apply' "$long_a" "$long_b" || return
  lmouse 0 en-labels-again "$long_a" || return
  bframe en-filter-a '' '' '' 'B3 card: [M48 Neighbor]' '!B3 card: [M51 Other]' '!Enter Apply' || return
  lmouse 0 en-filter-a 'o Sort' || return
  lframe en-order 'Recent updates' 'Priority' 'Enter Apply' || return
  lmouse 0 en-order Priority || return
  bframe en-priority '' '' '' 'o Sort: Priority' 'B3 card: [M48 Neighbor]' '!Enter Apply' || return
  lpress C-o
  lframe en-plain-only 'o Sort: Priority' '!Enter Apply' || return
  lpress m
  lframe en-compose 'Enter send' || return
  lpress t o
  lpress C-o
  if wait_file_has "$state/editor.receipt" "$state/draft.md" "Ctrl+o opened the compose editor"; then
    ok "P497: Ctrl+o in compose still opens the editor"
  else bad "P497: Ctrl+o did not relay the compose draft to the editor"; fi
  if cmp "$real/before-choices.conf" "$(conf)" && cmp "$real/valid.tsv" "$ledger/task-labels.tsv"; then
    ok "P497: board choices leave catalog and panel preferences alone"
  else bad "P497: selecting a view persisted a choice"; fi

  # The selected occurrence is replaced by the same ID outside the table. Keep another match
  # under the existing exact-name filter and check the next Enter against its real file.
  lpress Escape
  bframe fallback-ready '' '' '' 'o Sort: Priority' 'B3 card: [M48 Neighbor]' '!Enter send' || return
  lcli label add M39 "$long_a" && lcli label add M51 "$long_a" ||
    { bad "P497: cannot prepare the filtered refresh"; return; }
  lpress r
  bframe fallback-matches '' '' '' 'B3 card: [M39 First]' 'B3 card: [M39 Second]' 'B3 card: [M39 Inserted]' \
    'B3 card: [M48 Neighbor]' 'B3 card: [M51 Other]' '!B3 card: [M39 Outside]' || return
  lmouse 0 fallback-matches First || return
  bframe fallback-before '' '' '^ › · M39 +First *$' '!B3 card: [M39 Outside]' || return
  awk '/^\| M39 \| Outside \|/ || !/^\| M39 \|/' "$board" > "$board.tmp" &&
    mv "$board.tmp" "$board" || { bad "P497: could not remove the last matching M39 occurrence"; return; }
  lpress r
  bframe fallback-other '' '' '' 'B3 card: [M48 Neighbor]' 'B3 card: [M51 Other]' \
    '!B3 card: [M39 First]' '!B3 card: [M39 Second]' '!B3 card: [M39 Inserted]' '!B3 card: [M39 Outside]' || return
  cp "$real/board.json" "$real/fallback-board-reply.json"
  if python3 - "$real/fallback-board-reply.json" <<'PYFILTER'
import json, sys
rows = json.load(open(sys.argv[1]))["rows"]
assert [(r["title"], r["taskTable"]) for r in rows if r["id"] == "M39"] == [("Outside", False)]
PYFILTER
  then ok "P497: real refresh retained only the outside M39 row"
  else bad "P497: filtered refresh did not retain the outside same-ID row"; return; fi
  bframe fallback-focus '' '' '^ › · M48 +Neighbor *$' '!B3 card: [M39 Outside]' || return
  printf '# M48\n\nLabel board M48 proof\n' > "$ledger/tasks/M48-board.md"
  lpress Enter
  lframe fallback-detail 'M48' 'Label board M48 proof' '!M39' || return
}

scn_detail() {
  section "detail · 详情视图：打开/返回 / tab / 滚动 / 只读 / 首帧（9.1–9.4）"
  server_up detail
  dcap() { cap > "$tmp/$current/$1.txt"; }
  dfile() { printf '%s/%s.txt' "$tmp/$current" "$1"; }
  local docs_before other_before
  # Real files under docs/ so the read-only proof has something to hash; the data itself is the stub.
  mkdir -p "$ROOT/docs/team/tasks" "$ROOT/docs/team/reports" "$ROOT/docs/team/reviews"
  printf '# fixture board\n' > "$ROOT/docs/team/BOARD.md"
  printf '# V14 · real brief\n\nhand-written\n' > "$ROOT/docs/team/tasks/V14-a.md"
  printf '# V14 · real report\n' > "$ROOT/docs/team/reports/V14-dev.md"
  printf '# V14 · real review\n' > "$ROOT/docs/team/reviews/V14.md"
  printf '# V14 · real review (done)\n' > "$ROOT/docs/team/reviews/V14-done.md"
  conf_set "lang=zh" "page=4" "activity=1" "mouse=1" "density=comfortable" "theme=dark"
  printf '4\n' > "$(page_file)"
  # 9.3's baseline: everything under docs/ plus every state file except the console's own three
  # (draft.md / panel.conf / panel-page — the console is allowed to write exactly those).
  docs_before="$(cd "$ROOT" && find docs -type f | sort | xargs -r md5sum | md5sum)"
  other_before="$(cd "$ROOT" && find .pi/team/state -type f ! -name draft.md ! -name panel.conf ! -name panel-page | sort | xargs -r md5sum | md5sum)"
  start_panel
  dcap board
  assert_board_page "$(dfile board)" "夹具：控制台停在看板页（六车道在场）"

  # 9.1 + 9.4: Enter opens the focused card's detail; the first detail frame is timed from the key,
  # then the view is waited for (the first frame is the loading state — the block is one child away).
  local t0 t1 opened=1 i last_state=""
  t0="$(date +%s.%N)"
  keys Enter
  # P316：上限 300s（防死等）；耗尽报「没等到详情视图」并带最后一次状态；耗时只作参考打印。
  for i in $(seq 1 10000); do
    last_state="$(cap || true)"
    if printf '%s' "$last_state" | grep -qF '详情'; then opened=0; break; fi
    sleep 0.03
  done
  t1="$(date +%s.%N)"
  assert_eq "详情视图出现（上限 300s；没等到时下面打最后状态）" "$opened" "0"
  [ "$opened" = "0" ] || printf '  \033[33m没等到\033[0m 详情视图：最后一次状态=%s\n' "$(printf '%s' "$last_state" | tail -3 | tr '\n' '|')"
  printf '  \033[36m· 参考\033[0m 首帧耗时（Enter→详情标题上屏）：%ss\n' "$(awk -v a="$t0" -v b="$t1" 'BEGIN { printf "%.3f", b - a }')"
  for i in $(seq 1 6000); do
    if { cap || true; } | grep -qF '[brief]'; then break; fi
    sleep 0.05
  done
  dcap open
  assert_has "$(dfile open)" "详情 V14" "详情视图打开（卡片聚焦的入口）"
  assert_has "$(dfile open)" "[brief]" "第一个文件 tab 默认打开"
  assert_has "$(dfile open)" "fixture brief" "详情视图渲染了 brief 的正文"
  assert_has "$(dfile open)" "verbatim fence body" "围栏代码块正文原样上屏"
  assert_not_board_page "$(dfile open)" "详情视图替换了看板块（替换块不留内容）"

  # 9.2: ←/→ switch files, ↑/↓ scroll the document.
  keys Right
  sleep 0.8
  dcap report
  assert_has "$(dfile report)" "[report:dev]" "→ 切到第二个文件 tab"
  assert_has "$(dfile report)" "report line 01" "报告的正文从第一行开始"
  for i in 1 2 3 4 5 6 7 8; do keys Down; sleep 0.08; done
  sleep 0.6
  dcap scrolled
  assert_has "$(dfile scrolled)" "report line 09" "↓×8 把文档窗口后移（第 9 行进入视图）"
  assert_not "$(dfile scrolled)" "report line 01" "滚动后第 1 行移出窗口"
  keys Up
  sleep 0.5
  dcap scrolled-back
  assert_has "$(dfile scrolled-back)" "report line 08" "↑ 往回滚一行（第 8 行回到视图）"

  # 9.1: q and Esc both return to the board page without collapsing the console.
  keys q
  sleep 0.8
  dcap back-q
  assert_board_page "$(dfile back-q)" "q 返回看板页"
  assert_not "$(dfile back-q)" "详情 V14" "q 之后详情视图关闭"
  local pane_pid args
  pane_pid="$(tmux -L "$sock" list-panes -t "$sess:panel" -F '#{pane_pid}' | head -1)"
  args="$(ps -o args= -p "$pane_pid" 2>/dev/null || true)"
  if printf '%s' "$args" | grep -q 'panel.js' && ! printf '%s' "$args" | grep -q -- '--headless'; then
    ok "q 没有收起控制台（窗口进程仍是渲染器：$(printf '%s' "$args" | tr -s ' ' | cut -c1-60)）"
  else
    bad "q 之后窗口进程不是渲染器：$args"
  fi
  keys Enter
  sleep 0.8
  keys Escape
  sleep 0.8
  dcap back-esc
  assert_board_page "$(dfile back-esc)" "Esc 返回看板页"
  assert_not "$(dfile back-esc)" "详情 V14" "Esc 之后详情视图关闭"

  # P249: a preview's artifacts switch with ←/→, ↑/↓ scrolls the document and q returns to the work
  # page it was opened from — the same view and the same close contract as an entry's detail.
  printf '2\n' > "$(page_file)"
  start_panel "B3_STUB_PREVIEW_LONG=40"
  local wi wfocused=-1
  for wi in $(seq 1 16); do
    keys Down; sleep 0.25
    if cap | grep -qE '› +pulse-console'; then wfocused=0; break; fi
  done
  assert_eq "P249 预览：↓ 在 16 步内走到变更块第一行" "$wfocused" "0"
  keys Enter; sleep 1.4
  dcap preview-proposal
  assert_has "$(dfile preview-proposal)" "[proposal]" "P249 预览：变更的第一 tab 是 proposal"
  assert_has "$(dfile preview-proposal)" "the proposal body" "P249 预览：proposal 正文上屏"
  assert_eq "P249 预览：打开后仍在第 2 页" "$(page_of)" "2"
  keys Right; sleep 0.8
  dcap preview-design
  assert_has "$(dfile preview-design)" "[design]" "P249 预览：→ 切到 design tab"
  assert_has "$(dfile preview-design)" "the design body" "P249 预览：design 正文上屏"
  keys Right; sleep 0.8
  dcap preview-tasks
  assert_has "$(dfile preview-tasks)" "[tasks]" "P249 预览：再 → 切到 tasks tab"
  assert_has "$(dfile preview-tasks)" "the task body" "P249 预览：tasks 正文上屏"
  keys q; sleep 0.8
  dcap preview-back
  assert_has "$(dfile preview-back)" "活动变更" "P249 预览：q 回工作页"
  assert_not "$(dfile preview-back)" "详情" "P249 预览：q 关掉了详情"
  # 规格预览：一个 tab，长正文可滚动；Esc 同样原地返回
  wfocused=-1
  for wi in $(seq 1 6); do
    if cap | grep -qE '› +panel'; then wfocused=0; break; fi
    keys Down; sleep 0.3
  done
  assert_eq "P249 预览：关闭后继续走到规格行" "$wfocused" "0"
  keys Enter; sleep 1.4
  dcap preview-spec
  assert_has "$(dfile preview-spec)" "[spec]" "P249 预览：规格一个 tab"
  assert_has "$(dfile preview-spec)" "spec line 01" "P249 预览：规格正文第一行"
  for i in 1 2 3 4 5 6 7 8; do keys Down; sleep 0.08; done
  sleep 0.6
  dcap preview-spec-scrolled
  assert_has "$(dfile preview-spec-scrolled)" "spec line 09" "P249 预览：↓×8 滚动规格正文（第 9 行进入视图）"
  keys Escape; sleep 0.8
  dcap preview-spec-back
  assert_has "$(dfile preview-spec-back)" "任务看板" "P249 预览：Esc 回工作页"
  assert_not "$(dfile preview-spec-back)" "详情" "P249 预览：Esc 关掉了详情"

  # 9.3: read-only — only the console's own three state files may differ after the session.
  local docs_after other_after
  docs_after="$(cd "$ROOT" && find docs -type f | sort | xargs -r md5sum | md5sum)"
  other_after="$(cd "$ROOT" && find .pi/team/state -type f ! -name draft.md ! -name panel.conf ! -name panel-page | sort | xargs -r md5sum | md5sum)"
  assert_eq "详情会话没有写 docs/ 下任何文件" "$docs_before" "$docs_after"
  assert_eq "详情会话没有写 state/ 下除控制台自有三文件之外的任何文件" "$other_before" "$other_after"

  # 9.2 [real] mouse: a click on a tab switches files; the wheel scrolls the document (the driver's
  # own byte stream is the evidence, because tmux keeps wheel events for itself — measured in the
  # board scenario).
  python3 "$pty_direct" --js "$js" --panel "$panel" --root "$ROOT" --state-dir "$state" --team-cli "$stub" \
    --out "$tmp/$current/detail-open.bin" --out2 "$tmp/$current/detail-click.bin" --expect-enable yes --no-click \
    --send enter --click2-col 27 --click2-row 4 --cols 120 --rows 32 >"$tmp/$current/detail-click.log" 2>&1
  assert_eq "直驱 pty：详情视图里点 review tab 注入成功" "$?" "0"
  detail_clean() { python3 - "$1" <<'PYD'
import re, sys
raw = open(sys.argv[1], "rb").read().decode("utf-8", "replace")
print(re.sub(r"\x1b\[[0-9;?]*[A-Za-z]", "", raw))
PYD
}
  # A redirect, not a pipe: `grep -q` exits early and a piped python would die with SIGPIPE under
  # `set -o pipefail`, turning a match into a failure (measured while writing this fixture).
  detail_clean "$tmp/$current/detail-click.bin" > "$tmp/$current/detail-click.txt"
  assert_has "$tmp/$current/detail-click.txt" '[review]' "点击 tab 行切到 review（[review] 高亮）"
  python3 "$pty_direct" --js "$js" --panel "$panel" --root "$ROOT" --state-dir "$state" --team-cli "$stub" \
    --out "$tmp/$current/detail-wheel.bin" --out2 "$tmp/$current/detail-wheel-after.bin" --expect-enable yes --no-click \
    --send enter,right --wheel down --wheel-clicks 6 --click-col 60 --click-row 8 --cols 120 --rows 32 \
    >"$tmp/$current/detail-wheel.log" 2>&1
  assert_eq "直驱 pty：详情视图里滚轮注入成功" "$?" "0"
  detail_clean "$tmp/$current/detail-wheel-after.bin" > "$tmp/$current/detail-wheel.txt"
  if grep -qE 'report line (09|1[0-9])' "$tmp/$current/detail-wheel.txt"; then
    ok "滚轮把详情文档窗口后移（更靠后的报告行上屏）"
  else
    bad "滚轮没有让详情文档滚动"
  fi

  # 8.2 [real]: a hostile fixture text embedding ESC [2J cannot inject escape sequences into the
  # pane — the reader strips the raw control byte and the panel's sanitizer drops the CSI sequence,
  # so the frame survives and only the fence's visible text shows (the plain capture carries no
  # 0x1b byte, and the -e capture carries no injected clear).
  python3 - "$tmp/$current/hostile.json" <<'PYX'
import json, sys

doc = "```\nBEFORE\u001b[2JAFTER\n```\n"
json.dump({"id": "X3", "count": 1, "file": "docs/team/tasks/X3-a.md", "text": doc, "truncated": False,
           "files": [{"tab": "brief", "name": "X3-a.md", "path": "docs/team/tasks/X3-a.md", "size": 40, "truncated": False}]},
          open(sys.argv[1], "w", encoding="utf-8"), ensure_ascii=False)
PYX
  start_panel "B3_STUB_DETAIL_FILE='$tmp/$current/hostile.json'"
  keys Enter
  sleep 1.0
  cap > "$tmp/$current/hostile-plain.txt"
  tmux -L "$sock" capture-pane -p -e -t "$sess:panel" > "$tmp/$current/hostile-esc.txt" 2>/dev/null
  assert_has "$tmp/$current/hostile-plain.txt" "BEFORE" "敌意字节：围栏前的可见文本仍在（帧没被清屏）"
  assert_has "$tmp/$current/hostile-plain.txt" "AFTER" "敌意字节：围栏后的可见文本仍在"
  if LC_ALL=C grep -q $'\x1b' "$tmp/$current/hostile-plain.txt"; then
    bad "敌意字节：纯文本捕获里出现了 0x1b"
  else
    ok "敌意字节：纯文本捕获里没有 0x1b 字节"
  fi
  if grep -qF '[2J' "$tmp/$current/hostile-esc.txt"; then
    bad "敌意字节：带转义的捕获里出现了注入的 [2J"
  else
    ok "敌意字节：带转义的捕获里没有注入的清屏序列"
  fi
}

# ---------------------------------------------------------------- P123 fold (看板卡片与车道折叠)
scn_fold() {
  section "fold · 看板折叠：c 键 / 车道头点击 / 滚轮 / 空车道默认 / 重启持久化（P123）"
  server_up fold
  fcap() { cap > "$tmp/$current/$1.txt"; }
  ffile() { printf '%s/%s.txt' "$tmp/$current" "$1"; }
  # The display column (1-based) where the <nth> occurrence of <needle> starts. The default is
  # the first occurrence; a folded lane's frame is found with its corner glyph `╭─╮` (the rows of
  # two frames look alike, so the caller picks the ordinal instead of a label the frame cannot
  # carry).
  lane_col() { # <capture file> <needle> [nth]
    python3 - "$1" "$2" "${3:-1}" <<'PYC'
import re, sys

WIDE = [(0x1100, 0x115f), (0x2e80, 0x303e), (0x3041, 0x33ff), (0x3400, 0x4dbf), (0x4e00, 0x9fff),
        (0xa000, 0xa4cf), (0xac00, 0xd7a3), (0xf900, 0xfaff), (0xfe10, 0xfe19), (0xfe30, 0xfe6f),
        (0xff00, 0xff60), (0xffe0, 0xffe6), (0x1f300, 0x1f64f), (0x1f900, 0x1f9ff)]

def dw(text):
    total = 0
    for ch in text:
        cp = ord(ch)
        if cp in (0x200d, 0xfe0f) or 0x0300 <= cp <= 0x036f:
            continue
        total += 2 if any(a <= cp <= b for a, b in WIDE) else 1
    return total

rows = [re.sub(r"\x1b\[[0-9;]*m", "", l.rstrip("\n")) for l in open(sys.argv[1], encoding="utf-8")]
needle, want = sys.argv[2], int(sys.argv[3])
seen = 0
for row in rows:
    i = -1
    while True:
        i = row.find(needle, i + 1)
        if i < 0:
            break
        seen += 1
        if seen == want:
            print(dw(row[:i]) + 1)
            sys.exit(0)
PYC
  }
  conf_set "lang=zh" "page=4" "activity=1" "mouse=1" "density=comfortable" "theme=dark"
  printf '4\n' > "$(page_file)"
  start_panel
  # Default: the empty review/dropped lanes fold to their three-column frames; the focus sits on
  # the todo card.
  sleep 0.8
  fcap p123-default
  assert_not "$(ffile p123-default)" "▸ 待复验 0（已折叠）" "宽档：空车道不再是原地一行"
  assert_has "$(ffile p123-default)" "╭─╮" "空车道默认折叠（三列小框：圆角 + 省略号列）"
  assert_has "$(ffile p123-default)" "▾ 待办 1" "展开的车道头带镜像标记"
  focused_row "$(ffile p123-default)" > "$tmp/$current/p123-default-row.txt"
  assert_has "$tmp/$current/p123-default-row.txt" "V14" "初始焦点在 todo 的 V14"
  # `c` folds the focused lane and writes the explicit state at once.
  keys c
  sleep 1
  fcap p123-folded
  assert_has "$(ffile p123-folded)" "╭─╮" "c 把焦点车道折成三列小框"
  assert_not "$(ffile p123-folded)" "▸ 待办 1（已折叠）" "宽档折叠后不再画原地一行"
  assert_not "$(ffile p123-folded)" "V14" "折叠后该车道不再建卡片行"
  assert_has "$(ffile p123-folded)" "待办 1" "聚焦折叠车道的标签与计数显示在底栏（三列放不下标签）"
  focused_row "$(ffile p123-folded)" > "$tmp/$current/p123-folded-row.txt"
  assert_has "$tmp/$current/p123-folded-row.txt" "│›│" "聚焦车道折叠时焦点光标落在三列小框里（恰好一个）"
  conf_of > "$tmp/$current/p123-conf-folded.txt"
  assert_match "$tmp/$current/p123-conf-folded.txt" '^boardFold=todo$' "c 立即把 boardFold=todo 写进 panel.conf"
  # ↑/↓ no-op while the focused lane is folded; ←/→ still stop on it; Enter still opens the card.
  keys Down
  sleep 0.6
  fcap p123-down
  focused_row "$(ffile p123-down)" > "$tmp/$current/p123-down-row.txt"
  assert_has "$tmp/$current/p123-down-row.txt" "│›│" "聚焦车道折叠时 ↓ 不动焦点"
  keys Right
  sleep 0.8
  fcap p123-right
  focused_row "$(ffile p123-right)" > "$tmp/$current/p123-right-row.txt"
  assert_has "$tmp/$current/p123-right-row.txt" "P14" "→ 仍能走到（折叠车道之外的）下一车道卡片"
  keys Left
  sleep 0.8
  fcap p123-left
  focused_row "$(ffile p123-left)" > "$tmp/$current/p123-left-row.txt"
  assert_has "$tmp/$current/p123-left-row.txt" "│›│" "← 仍然停在持卡的折叠车道上"
  keys Enter
  sleep 1.4
  fcap p123-detail
  assert_has "$(ffile p123-detail)" "详情 V14" "Enter 仍打开折叠车道里焦点卡的详情"
  keys Escape
  sleep 0.8
  # Restart: the explicit fold survives.
  start_panel
  sleep 0.8
  fcap p123-restart
  assert_not "$(ffile p123-restart)" "▾ 待办 1" "重启后 todo 仍折叠（显式状态持久：展开头不出现）"
  assert_has "$(ffile p123-restart)" "│›│" "重启后 todo 的三列小框仍带焦点光标"
  assert_has "$(ffile p123-restart)" "待办 1" "重启后底栏仍点名被聚焦的折叠车道"
  # A second `c` is an explicit unfold, and it sticks across emptiness (review stays boxed).
  keys c
  sleep 1
  fcap p123-unfolded
  assert_has "$(ffile p123-unfolded)" "▾ 待办 1" "第二次 c 显式展开 todo"
  focused_row "$(ffile p123-unfolded)" > "$tmp/$current/p123-unfolded-row.txt"
  assert_has "$tmp/$current/p123-unfolded-row.txt" "V14" "第二次 c 展开后焦点仍落在同一张卡（V14）"
  conf_of > "$tmp/$current/p123-conf-shown.txt"
  assert_match "$tmp/$current/p123-conf-shown.txt" '^boardShow=todo$' "显式展开写 boardShow=todo"
  # The empty-lane default can be turned off: the empty lanes render boxed with the dim marker.
  keys c
  sleep 0.6 # (todo folded again; the next restart reads the file below)
  conf_set "lang=zh" "page=4" "activity=1" "mouse=1" "density=comfortable" "theme=dark" "boardEmptyFold=0"
  start_panel
  sleep 0.8
  fcap p123-emptyoff
  assert_has "$(ffile p123-emptyoff)" "▾ 待复验 0" "boardEmptyFold=0：空车道展开成盒子"
  assert_not "$(ffile p123-emptyoff)" "▸ 待复验 0（已折叠）" "boardEmptyFold=0：空车道不再默认折叠"
  # A click on a lane's header line toggles that lane: click the folded review line (row 3 = the
  # board's header row) and the conf records the explicit unfold.
  conf_set "lang=zh" "page=4" "activity=1" "mouse=1" "density=comfortable" "theme=dark"
  start_panel
  sleep 0.8
  fcap p123-clickbase
  review_col="$(lane_col "$(ffile p123-clickbase)" '╭─╮' 1)"
  python3 "$pty_direct" --js "$js" --panel "$panel" --root "$ROOT" --state-dir "$state" --team-cli "$stub" \
    --out "$tmp/$current/p123-click.bin" --expect-enable yes \
    --click-col "${review_col:-40}" --click-row 3 --cols 120 --rows 32 >"$tmp/$current/p123-click.log" 2>&1
  assert_eq "直驱 pty：折叠车道头上的点击注入成功" "$?" "0"
  conf_of > "$tmp/$current/p123-conf-click.txt"
  assert_match "$tmp/$current/p123-conf-click.txt" '^boardShow=review$' "点击折叠车道头 = 展开该车道（写 boardShow）"
  # The wheel over a folded line is that lane's region: the folded lane has nothing to scroll, and
  # the page behind is not the target either — the fold stays folded and no card appears.
  conf_set "lang=zh" "page=4" "activity=1" "mouse=1" "density=comfortable" "theme=dark" "boardFold=done"
  start_panel
  sleep 0.8
  fcap p123-wheelbase
  done_col="$(lane_col "$(ffile p123-wheelbase)" '╭─╮' 2)"
  python3 "$pty_direct" --js "$js" --panel "$panel" --root "$ROOT" --state-dir "$state" --team-cli "$stub" \
    --out "$tmp/$current/p123-wheel.bin" --out2 "$tmp/$current/p123-wheel-after.bin" --expect-enable yes --no-click \
    --wheel down --wheel-clicks 3 --click-col "${done_col:-60}" --click-row 3 --cols 120 --rows 32 \
    >"$tmp/$current/p123-wheel.log" 2>&1
  assert_eq "直驱 pty：折叠车道线上的滚轮注入成功" "$?" "0"
  if grep -aq 'P13' "$tmp/$current/p123-wheel-after.bin" 2>/dev/null || grep -aq '▾ 完成' "$tmp/$current/p123-wheel-after.bin" 2>/dev/null; then
    bad "滚轮在折叠车道线上把折叠翻开了（出现卡片或展开的车道头）"
  else
    ok "滚轮在折叠车道线上：折叠保持、没有卡片出现（页面没被滚动）"
  fi
  # An unfolded header still keeps its lane's wheel region. The sample is longer than the
  # window; identify a missing old card from this PTY's own initial frame, not an old stream.
  conf_set "lang=zh" "page=4" "activity=1" "mouse=1" "density=comfortable" "theme=dark"
  printf '4\n' > "$(page_file)"
  start_panel "B3_STUB_DONE=36" && wait_frame "$(ffile p123-hwheelbase)" '展开历史栏可滚动' 'D36' '▾ 完成' \
    || { bad '展开历史栏首帧没有出现'; return; }
  done_col="$(lane_col "$(ffile p123-hwheelbase)" '▾ 完成')"
  local before after hidden neighbor after_neighbor
  before="$(ffile p123-hwheel-before)"; after="$(ffile p123-hwheel-after)"
  B3_STUB_DONE=36 python3 "$pty_direct" --js "$js" --panel "$panel" --root "$ROOT" --state-dir "$state" --team-cli "$stub" \
    --out "$tmp/$current/p123-hwheel.bin" --out2 "$tmp/$current/p123-hwheel-after.bin" --expect-enable yes --no-click \
    --wheel down --wheel-clicks 3 --wheel-ready D36 --wheel-before-frame "$before" --wheel-after-frame "$after" \
    --click-col "${done_col:-0}" --click-row 3 --cols 120 --rows 32 >"$tmp/$current/p123-hwheel.log" 2>&1
  assert_eq '直驱 pty：展开栏头滚动的前后整帧' "$?" '0'
  local ids _
  if read -r ids _ < <(board_history_window "$before" D) && [[ ${ids##*,} =~ ^D([0-9]{2})$ ]] \
    && [ "${BASH_REMATCH[1]}" -gt 1 ]; then
    printf -v hidden 'D%02d' "$((10#${BASH_REMATCH[1]} - 1))"
    assert_not "$before" "$hidden" '展开栏头：选定的旧卡不在同一 PTY 首帧'
    assert_has "$after" "$hidden" "展开栏头向下滚后，首窗外的 $hidden 出现"
  else bad '展开栏头首帧没有可核对的窗外旧卡'; fi
  if neighbor="$(card_point "$before" V21)" && after_neighbor="$(card_point "$after" V21)" && [ -n "$neighbor" ]; then
    assert_eq '栏头只滚本栏，邻栏 V21 在前后整帧的位置不变' "$after_neighbor" "$neighbor"
  else bad '栏头滚动前后没有可核对的邻栏 V21'; fi
}

# ---------------------------------------------------------------- run
want=("$@")
# P249: `--all` is the explicit whole-suite selector the task's acceptance commands use; with no
# argument the behaviour is unchanged (every scenario), and an unknown name stays a no-op.
if [ "${want[0]:-}" = "--all" ]; then want=(); fi
run_scn() {
  local name="$1"
  if [ ${#want[@]} -gt 0 ]; then
    local w
    for w in "${want[@]}"; do [ "$w" = "$name" ] && { "$2"; return; }; done
    return
  fi
  "$2"
}

run_scn pages scn_pages
run_scn settings scn_settings
run_scn conf scn_conf
run_scn queue scn_queue
run_scn board scn_board
run_scn fold scn_fold
run_scn detail scn_detail
run_scn workdetail scn_workdetail
run_scn mouse scn_mouse
run_scn wheel scn_wheel
run_scn resize scn_resize
run_scn collapse scn_collapse

printf '\n\033[1m== 结果 ==\033[0m  ✓ %d  ✗ %d\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ] && { printf '\033[32mpanel-b3 全绿\033[0m\n'; exit 0; }
printf '\033[31mpanel-b3 有失败项（TEAM_B3_KEEP=1 保留现场）\033[0m\n'
exit 1
