#!/usr/bin/env bash
# routes.sh — route sincerity (P99 / roster-writer-and-route-truth, R3).
#
# The CLI prints routes (team help's usage lines; the contract schema's notes) that promise a behaviour.
# This walk judges the printed surface against the real one:
#
#   Walk A  every command-block line of `team help` → command path + every --flag it prints → probe
#           (`<path> <flag>` in a fixture). A parser that answers with the tool's unknown-parameter /
#           unknown-subcommand refusal is RED, naming path+flag. A line that cannot be attributed to a
#           command and its flags is RED, naming the line — never skipped.
#   Control non-vacuity: every path that prints at least one flag must REFUSE an unknown flag
#           (`--frobnicate-probe`); a command that swallows unknown arguments reads as "accepted"
#           otherwise, so it is RED naming the command.
#   Walk B  every schema note that names a `team <cmd>`: the command must resolve, and the key must have
#           a declared promise probe that makes the sentence's promise really happen in the fixture
#           (probes assert the EFFECT, never the exit code). The set of keys needing a probe is derived
#           from the schema, so a note added without one is RED naming the key.
#
#   pages   file-facing samples for the former column-zero, undeclared-usage and unread-level arms:
#           two damaged/normal single-page renderer pairs plus menu/group/command file judgement.
#   flips   the remaining parser, schema-promise, cleanup and refusal mutations that MUST redden their
#           guard, a control arm that must stay green, two landing-check red sides, and one unconditional
#           non-FAST invocation of pages. They are the walk's own proof that it can fail.
#           Every mutation must PROVE IT LANDED (target text 1→0 / new text 0→1, and the copy must
#           differ from the pristine file byte-wise) BEFORE its verdict is judged: a silent no-op patch is
#           reported as `变异没落地（夹具缺陷）`, never as `没有兑现` (M21). And every verdict reads the
#           nested log as a FILE — never `printf … | grep -q`, which under `set -o pipefail` can read a
#           matched log as unmatched (grep -q exits first, printf takes SIGPIPE, the pipeline turns 141).
#
# Usage / knobs:
#   bash skills/teamsmith/tests/routes.sh [walk] [control] [promises] [refusals] [pages] [flips]
#   TEAM_ROUTES_TREE=<tree>     tree under test (default: this checkout; flips use scratch copies)
#   TEAM_ROUTES_KEEP=1          keep the fixture root and print it
#   TEAM_ROUTES_TIMEOUT=<s>     per-probe timeout, default 15 (containment, never a verdict: a probe
#                               that times out is recorded as accepted with a visible note)
#   TEAM_ROUTES_FAST=1          (or TEAM_SMOKE_FAST=1) run walk/control/promises, SKIP the flips visibly
#   TEAM_TMP_KEEP=1             inherited from the gate's `--keep`: the flips' nested runs keep their
#                               temp roots on purpose — the tail prints them and does NOT call it a leak
# Exit: 0 every selected section green; 1 at least one finding; 3 setup failure.
#
# Containment (the walk must not touch the caller): one owned temp root via tests/lib/tmp-root.sh
# (`${TMPDIR:-/tmp}/teamsmith-routes.XXXXXX`), every run in a fresh git repo under it, a recording
# `tmux` shim first on PATH that answers session queries as absent and NEVER calls the real tmux,
# TEAM_MEETINGS_DIR/TEAM_PI_AGENT_DIR inside the fixture, stdin from /dev/null, a hard timeout per probe
# and an EXIT trap that reaps every directory (unless TEAM_TMP_KEEP=1 asks to keep it, as the CI gate's
# `--keep` does). Nothing here reads or writes the caller's project.
set -uo pipefail

# ── knobs + identity isolation (must happen first): never inherit the caller's team identity ────────
_tree_arg="${TEAM_ROUTES_TREE:-}"
_keep_arg="${TEAM_ROUTES_KEEP:-0}"
_timeout_arg="${TEAM_ROUTES_TIMEOUT:-}"
_fast_arg="${TEAM_ROUTES_FAST:-}"
_smoke_fast_arg="${TEAM_SMOKE_FAST:-}"
_tmpkeep="${TEAM_TMP_KEEP:-}"
while IFS='=' read -r _v _; do
  case "$_v" in TEAM_*) unset "$_v" 2>/dev/null || true ;; esac
done < <(env)
unset _v 2>/dev/null || true

here="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tree="${_tree_arg:-$(cd -P "$here/../../.." && pwd)}"
skill="$tree/skills/teamsmith"
team="$skill/scripts/team"
perf_sh="$skill/tests/perf.sh"
timeout_sec="${_timeout_arg:-15}"
case "$timeout_sec" in ''|*[!0-9]*) timeout_sec=15 ;; esac
keep="$_keep_arg"
case "${_fast_arg:-${_smoke_fast_arg:-0}}" in
  1|y|Y|yes|YES|true|TRUE|on|ON) FAST=1 ;;
  *) FAST=0 ;;
esac
[ -n "$_tmpkeep" ] && export TEAM_TMP_KEEP="$_tmpkeep"

# 嵌套 run 与父 run 共享同一份 run 台账：SMOKE_TMP_RUN_ID 是非 TEAM_ 的传播位（嵌套 run 的身份清理
# 会清掉 TEAM_*，清不掉它）；没有它时自己起一个 —— 收尾的「嵌套根都回收了」据此能看见**每一个**
# 嵌套根（find -newer 只看得到最后一个：任何后续 scratch 树的建删都会刷新 $tmp 的 mtime）。
export SMOKE_TMP_RUN_ID="${SMOKE_TMP_RUN_ID:-routes-$$-$(date +%s 2>/dev/null || printf 0)}"

# shellcheck source=tests/lib/tmp-root.sh
. "$here/lib/tmp-root.sh"
. "$here/lib/model-policy.sh"
tmp="$(tmp_root_create routes)" || { printf 'routes: 临时根建不起来\n' >&2; exit 3; }
export HOME="$tmp/home"; mkdir -p "$HOME"
PASS=0
FIND=0
SKIP=0

cleanup() {
  [ "${BASHPID:-$$}" = "$$" ] || return 0          # subshell-guarded (P50 hygiene)
  if [ "$keep" = "1" ]; then printf '\n保留夹具目录：%s\n' "$tmp"
  else tmp_root_reap_all; fi
}
trap cleanup EXIT
section() { printf '\n\033[1m== %s ==\033[0m\n' "$1"; }
ok()      { printf '  \033[32m✓\033[0m %s\n' "$1"; PASS=$((PASS + 1)); }
finding() { printf '  \033[31m✗\033[0m %s\n' "$1"; FIND=$((FIND + 1)); }
skip()    { printf '  \033[33mSKIP\033[0m %s\n' "$1"; SKIP=$((SKIP + 1)); }

[ -f "$here/lib/routes-pages.sh" ] || { printf 'routes: 没有共享页面判定：%s\n' "$here/lib/routes-pages.sh" >&2; exit 3; }
# shellcheck source=tests/lib/routes-pages.sh
. "$here/lib/routes-pages.sh"

[ -f "$team" ] || { printf 'routes: 没有 CLI：%s\n' "$team" >&2; exit 3; }
[ -f "$perf_sh" ] || { printf 'routes: 没有 tests/perf.sh：%s\n' "$perf_sh" >&2; exit 3; }
TIMEOUT_BIN=""
command -v timeout >/dev/null 2>&1 && TIMEOUT_BIN=timeout

SECTIONS=("$@")
# 段集是**显式**的：给了段名就只跑给的段；不带段名跑真实走查与 flips（pages 由 flips 调用，也可显式运行）。
# 旧写法给任何不含 flips 的子集追加 flips —— flips 的每一臂都在 scratch 树上再跑一遍
# `routes.sh walk`，那个嵌套 run 又被追加 flips，于是自己生自己：实测进程链每 ~40 秒长一层、
# 跑 12 分钟不返回（08:08 → 08:20，32 个进程），只能人工杀。子集的边界由调用者给。
[ "${#SECTIONS[@]}" -gt 0 ] || SECTIONS=(walk control promises refusals flips)
[ "${#SECTIONS[@]}" -gt 0 ] || SECTIONS=(walk control promises refusals)
want() { local s; for s in "${SECTIONS[@]}"; do [ "$s" = "$1" ] && return 0; done; return 1; }

# ── containment: the recording tmux shim (never calls the real tmux) ────────────────────────────────
# P140 扩展：除了记账，它还替窗口 harness 签证 —— 窗口注册表（new-window/kill-window/list-windows）
# 让“窗口存在”这件事自洽；SMOKE_ROUTES_FAKE_LAUNCH=1 时，respawn-pane 把 harness 命令里的
# (nonce, marker) 解析出来写下启动/退出证据（假窗口但真证据，不碰真 server）。
# 载体（TMUX_LOG/WINDOWS/FAKE_LAUNCH）故意用非 TEAM_ 的 SMOKE_ROUTES_* 前缀（P320）：产品的
# team_tmux 对可能起 server 的动词会剥掉整个 TEAM_* 命名空间（M67/P274），载体落在里面就收不到。
SHIM="$tmp/shim"
TMUX_LOG="$tmp/tmux-calls.log"
WINREG="$tmp/windows.reg"
mkdir -p "$SHIM"
cat > "$SHIM/tmux" <<'SHIM'
#!/usr/bin/env bash
# Recording tmux: session queries answer "absent", windows live in a registry file, everything is
# recorded and exits 0. It never invokes the real tmux, so no call this process makes can reach a
# live server.
printf '%s\n' "$*" >> "${SMOKE_ROUTES_TMUX_LOG:-/dev/null}" 2>/dev/null || true
win="${SMOKE_ROUTES_WINDOWS:-/dev/null}"
sub="" t="" name=""
while [ $# -gt 0 ]; do
  case "$1" in
    -L|-S|-f|-T|-c) shift 2 ;;
    -*) shift ;;
    *) sub="$1"; shift; break ;;
  esac
done
rest=("$@")
_i=0
while [ "$_i" -lt ${#rest[@]} ]; do
  case "${rest[$_i]}" in
    -t) t="${rest[$((_i+1))]:-}"; _i=$((_i+2)) ;;
    -n) name="${rest[$((_i+1))]:-}"; _i=$((_i+2)) ;;
    *) _i=$((_i+1)) ;;
  esac
done
reg() { [ -n "$1" ] || return 0; grep -qxF "$1" "$win" 2>/dev/null || printf '%s\n' "$1" >> "$win"; }
unreg() { [ -n "$1" ] || return 0; [ -f "$win" ] || return 0; grep -vxF "$1" "$win" > "$win.tmp" 2>/dev/null || true; mv "$win.tmp" "$win"; }
case "$sub" in
  has-session) exit 1 ;;
  list-windows)
    [ -f "$win" ] || exit 0
    if [ -n "$t" ]; then awk -F: -v s="$t" '$1==s{print $2}' "$win"; else cat "$win"; fi
    exit 0 ;;
  new-window) reg "${t:-?}:$name"; exit 0 ;;
  kill-window) unreg "${t:-?}"; exit 0 ;;
  respawn-pane)
    # P140：SMOKE_ROUTES_FAKE_LAUNCH=1 时替窗口 harness 写下本轮 (nonce, pid) 启动证据与 (nonce, 0)
    # 退出证据 —— 内容从 harness 命令行里解析，不是猜的；默认关着（只有最终拒绝路线真拉起时用）。
    if [ "${SMOKE_ROUTES_FAKE_LAUNCH:-0}" = "1" ]; then
      inner="" prev=""
      for a in "${rest[@]}"; do [ "$prev" = "-lc" ] && inner="$a"; prev="$a"; done
      if [ -n "$inner" ]; then
        marker="$(printf '%s' "$inner" | grep -oE "/[^ \"']*dispatch-[A-Za-z0-9_.-]+\.spawn" | head -1)"
        exitf="$(printf '%s' "$inner" | grep -oE "/[^ \"']*dispatch-[A-Za-z0-9_.-]+\.exit" | head -1)"
        nonce="$(printf '%s' "$inner" | sed -n 's/.*printf "%s %s\\n" \([^ ][^ ]*\) \$\$ >.*/\1/p' | head -1)"
        [ -n "$marker" ] && [ -n "$nonce" ] && printf '%s %s\n' "$nonce" 4242 > "$marker"
        [ -n "$exitf" ] && [ -n "$nonce" ] && printf '%s %s\n' "$nonce" 0 > "$exitf"
      fi
    fi
    exit 0 ;;
  list-panes|list-sessions|display-message|set-window-option|capture-pane) exit 0 ;;
  show-options) printf 'on\n'; exit 0 ;;
esac
exit 0
SHIM
chmod +x "$SHIM/tmux"
# `team` 解析器（Walk C 要**粘贴路线本身**并执行：路线里的 `team …` 必须落在被测的那棵树上）
cat > "$SHIM/team" <<EOF
#!/usr/bin/env bash
exec bash $(printf '%q' "$team") "\$@"
EOF
chmod +x "$SHIM/team"
: > "$TMUX_LOG"
: > "$WINREG"

# ── fixtures ───────────────────────────────────────────────────────────────────────────────────────
# new_fixture <name> → a fresh git repo under $tmp, `team init`-ed with a clean identity.
# The tree under test provides the CLI, so a scratch TEAM_ROUTES_TREE flips the tool too.
new_fixture() {
  local name="$1"
  local d="$tmp/$name"
  rm -rf "$d"; mkdir -p "$d"
  ( cd "$d" && git init -q -b main && git config user.email routes@teamsmith && git config user.name routes \
      && printf '{"name":"%s","scripts":{"verify":"true"}}\n' "$name" > package.json \
      && git add -A && git commit -qm init ) >/dev/null 2>&1
  routing_fixture_config "$d/.pi/team/config.sh" "$skill/templates/config.sh.tmpl" "routes-$name" 'dev verify' || return 1
  if ! ( cd "$d" && env PATH="$SHIM:$PATH" TEAM_PI_BIN=/bin/true SMOKE_ROUTES_TMUX_LOG="$TMUX_LOG" \
           TEAM_MEETINGS_DIR="$d/.meetings" TEAM_PI_AGENT_DIR="$d/.pi-agent" \
           bash "$team" init --no-skills --session "routes-$name" --agents "dev verify" --vcs local \
             --gates true --docs docs/team ) >"$tmp/$name-init.log" 2>&1; then
    printf 'routes: 夹具 %s 的 team init 失败：\n' "$name" >&2
    tail -5 "$tmp/$name-init.log" >&2
    return 1
  fi
  printf '%s\n' "$d"
}

# mr_run <fixture> <team args...> → stdout+stderr in MR_OUT, exit code in MR_RC (timeout contained)
mr_run() {
  local d="$1"; shift
  local out rc
  out="$( cd "$d" && env -u TMUX -u TMUX_PANE \
            PATH="$SHIM:$PATH" TEAM_PI_BIN=/bin/true SMOKE_ROUTES_TMUX_LOG="$TMUX_LOG" \
            TEAM_MEETINGS_DIR="$d/.meetings" TEAM_PI_AGENT_DIR="$d/.pi-agent" \
            ${TIMEOUT_BIN:+"$TIMEOUT_BIN" "$timeout_sec"} bash "$team" "$@" </dev/null 2>&1 )"
  rc=$?
  MR_OUT="$out"; MR_RC="$rc"
}

first_line() { printf '%s' "$1" | grep -av '^[[:space:]]*$' | head -1 | cut -c1-90; }
sha_file() { sha256sum "$1" 2>/dev/null | awk '{print $1}'; }

# ── the CLI's command table (derived from the source, not a hand-kept list) ─────────────────────────
# tops: the dispatcher's own case labels in scripts/team (+ the pre-dispatch help/version).
# subs: `parent sub` pairs from every `case "$sub" in` block, attributed to its enclosing team_cmd_<x>.
mr_known_tables() {
  local src="$skill/scripts/team" f
  MRI_TOPS="help"
  MRI_TOPS="$MRI_TOPS $(awk '
    /^case "\$CMD" in/ { inb=1; next }
    inb && /^esac/ { inb=0 }
    inb && /^[[:space:]]+[A-Za-z0-9_'"'"'|.-]+\)/ {
      line=$0; sub(/^[[:space:]]+/,"",line); sub(/\).*/,"",line)
      n=split(line,a,"|"); for (i=1;i<=n;i++){ if (a[i] ~ /^__/) continue; gsub(/[^a-z0-9-]/,"",a[i]); if(a[i]!="") printf "%s ", a[i] }
    }' "$src")"
  MRI_SUBS=""
  for f in "$skill"/scripts/lib/cmd-*.sh; do
    [ -f "$f" ] || continue
    MRI_SUBS="$MRI_SUBS $(awk '
      /^[a-z_]+\(\) *\{/ { fn=$0; sub(/\(\).*/,"",fn); sub(/^team_cmd_/,"",fn) }
      /case "\$sub" in/ { insub=1; depth=0; next }
      insub && /case .* in/ { depth++; next }
      insub && /^[[:space:]]*esac/ { if (depth>0) { depth--; next } insub=0; next }
      insub && /^[[:space:]]+[A-Za-z0-9_'"'"'|.-]+\)/ {
        line=$0; sub(/^[[:space:]]+/,"",line); sub(/\).*/,"",line)
        n=split(line,a,"|"); for (i=1;i<=n;i++){ gsub(/[^a-z0-9-]/,"",a[i]); if(a[i]!="" && fn!="") printf "%s:%s;", fn, a[i] }
      }' "$f")"
  done
  # `board label` delegates its leaf routes (including add/remove) to the JS parser.
  MRI_SUBS+="$(awk '
    /^[[:space:]]*const fields = \{/ {
      while (match($0, /[a-z][a-z-]*: \[/)) {
        printf "board label:%s;", substr($0, RSTART, RLENGTH - 3)
        $0 = substr($0, RSTART + RLENGTH)
      }
    }
    /^[[:space:]]*if \(command === '\''ls'\''\) \{/ { printf "board label:ls;" }
  ' "$skill/scripts/task-labels.mjs")"
  if [ "${ROUTES_DEBUG_TABLES:-0}" = "1" ]; then
    printf 'tops=[%s]\nsubs=[%s]\n' "$MRI_TOPS" "$MRI_SUBS" > "$tmp/debug-tables.txt"
  fi
}

# ── Walk A: parse `team help` (awk), then probe every claim ─────────────────────────────────────────
# mr_probe_mode <path> → `run`（默认）或 `source:<file>:<reason>`。
# `source` 只用于「这条命令只是 exec 另一个程序」的路径：跑它来验证一个旗标会真的把那个程序跑起来
# （perf = 性能套件）—— 那时读它自己的参数表。声明必须带文件与理由。
mr_probe_mode() {
  case "$1" in
    perf) printf 'source:%s:%s\n' "$perf_sh" 'perf 只 exec tests/perf.sh；--host 是它的布尔模式，跑了就是跑整套性能测量' ;;
    *)    printf 'run\n' ;;
  esac
}

# The board-label parser has its own diagnostic, not team_usage_die's suffix.
mr_label_option_refused() { # <path> <flag>; mr_run has set MR_RC and MR_OUT
  [[ "$1" == 'board label '* && "$MR_RC" == 2 && "$MR_OUT" == *": unexpected or repeated option: $2" ]]
}

# mr_probe_claim <fixture> <path> <flag> → 0 accepted / 1 refused（被解析器明确拒绝）
# Refused = the tool's unknown-parameter or unknown-subcommand refusal that names this flag.
mr_probe_claim() {
  local d="$1" path="$2" flag="$3" mode file reason
  mode="$(mr_probe_mode "$path")"
  case "$mode" in
    source:*)
      file="${mode#source:}"; reason="${file#*:}"; file="${file%%:*}"
      if [ -f "$file" ] && grep -qE "(^|[[:space:]|])${flag//-/\\-}\\)" "$file"; then
        MR_OUT="source 模式（$reason）：$file 的参数表里有一整条 $flag 分支"
        MR_RC=0
        return 0
      fi
      MR_OUT="source 模式（$reason）：$file 的参数表里找不到 $flag 分支"
      MR_RC=1
      return 1 ;;
  esac
  mr_run "$d" $path "$flag"
  if mr_label_option_refused "$path" "$flag"; then return 1; fi
  case "$MR_OUT" in
    *未知参数*|*未知子命令*) case "$MR_OUT" in *"$flag"*) return 1 ;; esac ;;
  esac
  return 0
}

# ── Walk A: the manifest's usage lines, rendered on every level and probed ─────────────────────────
# The working set comes from the command manifest (the same file the renderer reads), never from
# whatever text a page happens to yield: for every command the manifest carries, every usage line it
# declares must be printed on that command's page and probed, and a command the CLI accepts while the
# manifest omits it is a finding naming that command. Coverage is "every command × every usage line".
mr_manifest() { printf '%s\n' "$skill/scripts/strings/commands.tsv"; }
mr_cmds()     { awk -F'\t' '$1=="cmd"{print $2}' "$(mr_manifest)"; }
mr_groups()   { awk -F'\t' '$1=="group"{print $2}' "$(mr_manifest)"; }
mr_field()    { awk -F'\t' -v n="$1" -v f="$2" '$1=="cmd" && $2==n {print $f}' "$(mr_manifest)"; }
mr_begin()    { awk -F'\t' '$1=="begin"{for(i=2;i<=NF;i++) printf "%s ", $i}' "$(mr_manifest)"; }
mr_is_alias() { awk -F'\t' -v a="$1" '$1=="cmd"{n=split($7,x," "); for(i=1;i<=n;i++) if(x[i]==a) f=1} END{exit !f}' "$(mr_manifest)"; }
mr_is_cmd()   { awk -F'\t' -v a="$1" '$1=="cmd" && $2==a {f=1} END{exit !f}' "$(mr_manifest)"; }

# mr_fragments → every declared usage fragment, one per line (with the command it belongs to)
mr_fragments() {
  awk -F'\t' '$1=="cmd"{n=split($4,f," ;; "); for(i=1;i<=n;i++) print $2 "\t" f[i]}' "$(mr_manifest)"
}

# mr_pages → render the menu, every group page and every command page; prints "<kind>\t<label>"
mr_pages() {
  local pages="$tmp/pages" spec kind label
  mkdir -p "$pages"
  local -a jobs=()
  local g n
  jobs+=("menu:")
  for g in $(mr_groups); do jobs+=("group:$g"); done
  for n in $(mr_cmds); do jobs+=("command:$n"); done
  local running=0
  for spec in "${jobs[@]}"; do
    kind="${spec%%:*}"; label="${spec#*:}"
    ( cd "$tmp" && env -u TMUX -u TMUX_PANE bash "$team" help $label > "$pages/$kind--$label.txt" 2>/dev/null ) &
    running=$((running + 1))
    if [ "$running" -ge 6 ]; then wait -n 2>/dev/null || true; running=$((running - 1)); fi
  done
  wait 2>/dev/null || true
  printf '%s\n' "${jobs[@]}"
}

# mr_manifest_claims → $tmp/walk-a.tsv: the manifest's usage lines, judged by the same parser.
# The walk and its non-vacuity control both take their working set from here, so neither can drift
# from the command manifest the renderer reads.
mr_manifest_claims() {
  mr_known_tables
  mr_write_parser
  { printf '── manifest ──\n'
    while IFS=$'\t' read -r c frag; do printf '  %s\n' "$frag"; done < <(mr_fragments)
  } > "$tmp/manifest-page.txt"
  awk -v tops="$MRI_TOPS" -v subs="$MRI_SUBS" -f "$tmp/walk-a.awk" "$tmp/manifest-page.txt" \
    > "$tmp/walk-a.tsv" 2>"$tmp/manifest-claims.err"
  [ -s "$tmp/manifest-claims.err" ] && return 1
  return 0
}

mr_walk_a() {
  section "walk · 帮助面每一级（菜单 / 组页 / 命令页）↔ 命令清单 ↔ 真解析器"
  local manifest; manifest="$(mr_manifest)"
  if [ ! -f "$manifest" ]; then
    finding "walk: 没有命令清单（$manifest）—— 帮助面没有单一真源"
    return 1
  fi
  mr_known_tables
  mr_write_parser
  local failed=0

  # ① 覆盖度：dispatcher 接受的每个名字都要有记录或别名声明；清单里每个命令都要真的被接受
  local n missing=0
  for n in $MRI_TOPS; do
    [ "$n" = "panel-data" ] && continue
    mr_is_cmd "$n" && continue
    mr_is_alias "$n" || { finding "walk: dispatcher 接受的 $n 在命令清单里没有记录（也没有别名声明）"; missing=1; }
  done
  [ "$missing" = "0" ] && ok "清单盖住 dispatcher 接受的每个名字（$(printf '%s\n' $MRI_TOPS | grep -c . || true) 个标签，内部标签 __* 不算命令名）"
  local orphan=0
  for n in $(mr_cmds); do
    printf '%s\n' $MRI_TOPS | grep -qx "$n" || { finding "walk: 清单里的 $n 不是 dispatcher 接受的命令"; orphan=1; }
  done
  [ "$orphan" = "0" ] && ok "清单里每个命令都被 dispatcher 接受（$(mr_cmds | grep -c . || true) 个命令）"

  # ② 工作集来自清单：把清单的每个用法片段喂同一个解析器
  if ! mr_manifest_claims; then
    finding "walk: 清单解析器报错：$(head -2 "$tmp/manifest-claims.err" | tr '\n' ' ')"
    return 1
  fi
  while IFS=$'\t' read -r _ ln rest; do
    finding "walk: 清单里有无法归属的用法行（解析器拒绝静默跳过）：$rest"
    failed=1
  done < <(grep -a '^FAIL' "$tmp/walk-a.tsv")
  local n_manifest_claims n_manifest_entries
  n_manifest_claims="$(grep -ac '^CLAIM' "$tmp/walk-a.tsv" || true)"
  n_manifest_entries="$(grep -ac '^ENTRY' "$tmp/walk-a.tsv" || true)"
  if [ "${n_manifest_entries:-0}" -lt 5 ] || [ "${n_manifest_claims:-0}" -lt 10 ]; then
    finding "walk: 清单解析出的条目/断言太少（entry=$n_manifest_entries claim=$n_manifest_claims）"
    return 1
  fi

  # ③ 逐级渲染：每一页都必须真的打印清单声明的那几行，且每一页都要能被同一个解析器读
  local list; list="$(mr_pages)"
  local spec kind label page n_pages=0 n_entries=0 n_claims=0
  local -A LEVEL_OK=()
  while IFS=':' read -r kind label; do
    page="$tmp/pages/$kind--$label.txt"
    # Same shell: the shared operation owns ok/finding/FIND; this call site preserves failed=1.
    mr_page_judge "$kind" "$label" "$page" || failed=1
  done <<< "$list"
  # Same shell: only pages actually read above can satisfy a level.
  mr_level_finish || failed=1

  # ④ 每条 (命令, 旗标) 断言喂真解析器；探针结果按 (命令,旗标) 去重
  local fixture
  fixture="$(new_fixture walk-a)" || return 1
  local path flag note n_probed=0
  while IFS=$'\t' read -r _ ln path flag; do
    if mr_probe_claim "$fixture" "$path" "$flag"; then
      note="$(first_line "$MR_OUT")"
      ok "断言：$path $flag → rc=$MR_RC ${note:+｜ $note}"
      n_probed=$((n_probed + 1))
    else
      finding "断言：$path $flag 被自己的解析器拒绝（原文：$(first_line "$MR_OUT")）"
      failed=1
    fi
  done < <(grep -a '^CLAIM' "$tmp/walk-a.tsv")
  [ "$failed" = "1" ] && return 1
  printf '  \033[2m·\033[0m walk 覆盖面：%d 个页面（1 菜单 + %d 组页 + %d 命令页）、%d 条用法行、%d 条 (命令,旗标) 断言，逐条喂过真解析器\n' \
    "$n_pages" "$(mr_groups | grep -c . || true)" "$(mr_cmds | grep -c . || true)" "$n_manifest_entries" "$n_probed"
  return 0
}

# ── control: an unknown flag must be refused by every flag-printing path ────────────────────────────
mr_control() {
  section "control · 非空洞臂：打印旗标的每条路径都必须拒绝未知参数（--frobnicate-probe）"
  [ -f "$tmp/walk-a.tsv" ] || mr_manifest_claims
  local fixture p paths bad=0
  if ! paths="$(awk -F'\t' '$1=="CLAIM" {print $3}' "$tmp/walk-a.tsv")" || [ -z "$paths" ]; then
    finding "控制臂没有扫到任何路径（上游解析空转）"
    return 1
  fi
  fixture="$(new_fixture control)" || return 1
  while IFS= read -r p; do
    mr_run "$fixture" $p --frobnicate-probe
    if mr_label_option_refused "$p" --frobnicate-probe; then
      ok "控制：$p --frobnicate-probe 被拒（解析器点名未知参数，rc=$MR_RC）"; continue
    fi
    case "$MR_OUT" in
      *未知参数*|*未知子命令*) case "$MR_OUT" in *--frobnicate-probe*)
          ok "控制：$p --frobnicate-probe 被拒（解析器的未知参数消息，rc=$MR_RC）"; continue ;;
        esac ;;
    esac
    # 用法行拒绝也算拒（team_usage_die 的签名行）—— reload 就是这种形状（设计 §1.2 实测）。
    if [ "$MR_RC" != "0" ] && printf '%s' "$MR_OUT" | tail -1 | grep -qE '^run: .* help$'; then
      ok "控制：$p --frobnicate-probe 被拒（用法行，rc=$MR_RC）"
      continue
    fi
    finding "控制：$p 吞掉了未知参数 --frobnicate-probe（rc=$MR_RC）—— 「打印出来就被接受」不可信"
    bad=1
  # add/remove 有独立解析路径，但帮助不列选项，因此不会产生旗标 CLAIM。
  done < <(printf '%s\n' "$paths" 'board label add' 'board label remove' | sort -u)
  [ "$bad" = "1" ] && return 1
  return 0
}

# ── Walk B: the schema notes' promises ─────────────────────────────────────────────────────────────
# Probe declaration table: key → probe id. The set of keys needing a probe is derived from the schema
# notes themselves; a note that names a team command without an entry here is a finding naming the key.
mr_probe_for() { # <KEY> → probe id（空 = 没有声明）
  case "$1" in
    TEAM_PROJECT|TEAM_SESSION|TEAM_PM_WINDOW) printf 'identity\n' ;;
    TEAM_AGENTS)                              printf 'roster\n' ;;
    TEAM_TASK_MODELS)                         printf 'task-model\n' ;;
    TEAM_PM_MODEL)                            printf 'pm-model\n' ;;
    TEAM_PULSE_WINDOW)                        printf 'pulse-window\n' ;;
    TEAM_BG_STOP_GRACE)                       printf 'bg-stop-grace\n' ;;
    TEAM_ORPHAN_SCAN)                         printf 'orphan-scan\n' ;;
    *) printf '\n' ;;
  esac
}

mr_schema_rows() { # → KEY|note（每行一条；note 是 schema 第 8 列）
  env PATH="$SHIM:$PATH" bash -c '
    set -uo pipefail
    . "$1"
    team_config_schema' _ "$skill/scripts/lib/cmd-config.sh" 2>/dev/null \
  | awk -F'|' '!/^#/ && NF>=8 { txt=$7; if (txt=="-") txt=""; if ($8!="") txt = (txt=="" ? $8 : txt " " $8); print $1 "\t" txt }'
}

mr_walk_b() {
  section "promises · schema 注释点名的命令 ↔ 夹具里真的会发生（探针断言效果，不看退出码）"
  local rows="$tmp/schema-notes.tsv"
  mr_schema_rows > "$rows"
  if [ "$(wc -l < "$rows")" -lt 50 ]; then
    finding "schema 读不出足够的行（$(wc -l < "$rows")）—— cmd-config.sh 的 schema 形状变了"
    return 1
  fi
  mr_known_tables
  local top_re=" $MRI_TOPS "
  local bad=0 key note rest cmd probe
  while IFS=$'\t' read -r key note; do
    [ -n "$key" ] || continue
    rest="$note"
    local seen_cmds=""
    while [[ "$rest" =~ team[[:space:]]+([a-z][a-z0-9-]*) ]]; do
      cmd="${BASH_REMATCH[1]}"
      rest="${rest#*"${BASH_REMATCH[0]}"}"
      case "$seen_cmds" in *" $cmd "*) continue ;; esac
      seen_cmds="$seen_cmds$cmd "
      case "$top_re" in
        *" $cmd "*) ;;
        *) finding "promise：$key 的注释点名了 CLI 没有的命令「team $cmd」"; bad=1 ;;
      esac
    done
    [ -n "$seen_cmds" ] || continue
    probe="$(mr_probe_for "$key")"
    if [ -z "$probe" ]; then
      finding "promise：$key 的注释点名了 team 命令（${seen_cmds% }）但没有声明 promise 探针（schema 就是覆盖来源）"
      bad=1
      continue
    fi
    case "$probe" in
      identity)      mr_promise_identity "$key" || bad=1 ;;
      roster)        mr_promise_roster "$key" || bad=1 ;;
      task-model)    mr_promise_task_model "$key" || bad=1 ;;
      pm-model)      mr_promise_pm_model "$key" || bad=1 ;;
      pulse-window)  mr_promise_pulse_window "$key" || bad=1 ;;
      bg-stop-grace) mr_promise_bg_stop_grace "$key" || bad=1 ;;
      orphan-scan)   mr_promise_orphan_scan "$key" || bad=1 ;;
      *)             finding "promise：$key 的探针 id「$probe」没有实现（覆盖表与实现脱节）"; bad=1 ;;
    esac
  done < "$rows"
  # P316 · V61：`TEAM_BG_STOP_GRACE` 的 schema 注释**没有点名任何 team 命令**，所以上面的
  # schema 驱动循环永远走不到它 —— 那两腿此前是死代码（旋钮怎么改都没人红）。按现有机制补一次
  # 点名调用（不新造覆盖来源）：旋钮承诺「TERM 之后等这么多秒再 KILL」，由两条腿的效果差来守。
  mr_promise_bg_stop_grace TEAM_BG_STOP_GRACE || bad=1
  [ "$bad" = "1" ] && return 1
  return 0
}

# -- the promise probes -----------------------------------------------------------------------------
# P159 的宽限承诺（P316 · V63/V64 返修）。V63 实测过上一版的反例：把实现固定成 grace=2，两条断言照样绿 ——
# 因为上一版两腿用的是两个**不同的作业**，那只说明「两种作业结局不同」，说明不了「配置值决定等多久」。
# 现在：
#   ① 真实进程腿（保留，P159 原证据）：忽略 TERM 的真作业（`trap "" TERM`，SIG_IGN 被 exec 继承）+
#      配置 0 → 只能 KILL：账本 signal=TERM,KILL、进程真的被收掉。
#   ② 逻辑腿：在测试侧**局部加载 `team_bg_stop` 本身**，替换它的计时/信号/存活判定，以及记录判定、
#      账本与输出这几处依赖（全部换成局部替身），把等待累加成**逻辑秒数**、把信号记成**顺序**；
#      **同一份作业状态**跑三遍，只改配置值：
#        · 配置 0 + 会自己死的作业 → **0 逻辑等待**、直接 TERM,KILL（固定成 grace=2 会等 2s → 红）
#        · 配置 2 + 同一作业       → 先 TERM、它在窗口内自己死 → **不升级**
#        · 配置 2 + 不响应的作业   → 等满配置的宽限（逻辑时间**精确等于 2**）再 KILL
#      逻辑时间是计数的，不受机器负载影响，所以这三条不需要性能阈值。不钉 sleep 次数、不钉内部 ticks 算法
#      （只按 sleep 的参数累加秒数），没有产品钩子，也没有通用时钟框架。
mr_bg_ignore_term_job() { # <fixture> <id> → 起作业、写记录；MR_BG_PID/MR_BG_PGID/MR_BG_START
  local d="$1" id="$2" st rest
  setsid bash -c 'trap "" TERM; sleep 300 & echo $! > "$1"; wait' _ "$d/$id-child.pid" >/dev/null 2>&1 &
  MR_BG_PID=$!
  disown "$MR_BG_PID" 2>/dev/null || true   # 收掉作业时不要打「Killed」噪声（判定只看进程与账本）
  sleep 0.3
  st="$(cat "/proc/$MR_BG_PID/stat" 2>/dev/null)" || return 1
  rest="${st##*)}"
  # shellcheck disable=SC2086
  set -- $rest
  MR_BG_PGID="$3"; MR_BG_START="${20}"
  mkdir -p "$d/.pi/team/state/bg"
  printf 'id=%s\npid=%s\npgid=%s\nstart=%s\ncwd=%s\nlog=%s\ncmd=sleep 300\n' \
    "$id" "$MR_BG_PID" "$MR_BG_PGID" "$MR_BG_START" "$d" "$d/.pi/team/state/bg/$id.log" \
    > "$d/.pi/team/state/bg/$id.job"
  return 0
}

# 宽限的逻辑替身（V64）：作业状态只在本进程里记着，`kill -KILL` 之后它**确实已死**（不扛 SIGKILL）；
# `team_bg_pid_alive` 读的唯一依据是这份替身状态，与真实 .job 记录无关（这里不假装测了文件载入）。
# 值由 env 给出（`TEAM_BG_STOP_GRACE`），这个局部函数不重写 config.sh —— 载入不在本探针的验证范围。
mr_grace_logic() { # <fixture> <grace> <alive-after-term-s> → stdout: "<逻辑等待秒> <信号顺序> <rc>"
  local d="$1" grace="$2" alive_for="$3"
  ( cd "$d" && env -u TMUX -u TMUX_PANE -u TEAM_ROOT -u TEAM_MAIN_ROOT -u TEAM_PROJECT -u TEAM_SESSION \
      TEAM_BG_STOP_GRACE="$grace" MR_ALIVE_FOR="$alive_for" PATH="$SHIM:$PATH" TEAM_PI_BIN=/bin/true \
      TEAM_MEETINGS_DIR="$d/.meetings" TEAM_PI_AGENT_DIR="$d/.pi-agent" \
      bash -c '
        set -uo pipefail
        . "$1/scripts/lib/cmd-bg.sh" >/dev/null 2>&1 || { echo "0 none source-failed"; exit 0; }
        G_WAITED=0; G_SIGS=""; G_TERMED=0; G_W_TERM=""; G_W_KILL=""
        sleep() {   # 只累加参数秒数，不睡
          case "${1:-}" in ""|*[!0-9.]*) return 0 ;; esac
          G_WAITED="$(awk -v a="$G_WAITED" -v b="$1" "BEGIN { printf \"%.2f\", a + b }")"
        }
        kill() {    # 记信号顺序与「TERM 之后又等了多久」；KILL 让替身作业**真的死**
          local a
          for a in "$@"; do
            case "$a" in
              -TERM|TERM|-15|15) G_SIGS="${G_SIGS:+$G_SIGS,}TERM"; G_TERMED=1; G_W_TERM="$G_WAITED" ;;
              -KILL|KILL|-9|9)   G_SIGS="${G_SIGS:+$G_SIGS,}KILL"; G_W_KILL="$G_WAITED"; G_TERMED=2 ;;
            esac
          done
          return 0
        }
        # 替身作业状态：0 = 还没收到 TERM（活着）；1 = 收到 TERM、过 MR_ALIVE_FOR 逻辑秒后自己死；
        # 2 = 已被 SIGKILL（立刻已死，不再复活 —— 扛 KILL 的替身会掩盖产品「KILL 之后仍在等」的错误）。
        team_bg_pid_alive() {
          case "$G_TERMED" in
            2) return 1 ;;
            0) return 0 ;;
          esac
          awk -v w="$G_WAITED" -v lim="${MR_ALIVE_FOR:-0}" "BEGIN { exit !(w + 0 < lim + 0) }"
        }
        team_bg_dir() { printf "%s\n" "$PWD/.pi/team/state/bg"; }
        team_bg_check_record() { TEAM_BG_PID=999999; TEAM_BG_PGID=999999; TEAM_BG_CMD="sleep 300"; TEAM_BG_VERDICT=holds; return 0; }
        team_bg_ledger() { :; }
        team_info() { :; }; team_dim() { :; }; team_err() { :; }; team_warn() { :; }
        # 受测函数的返回值**不会被 printf 覆盖**：意外非零就照原样交给调用者（唯一判断在这一个 if 上）。
        if team_bg_stop gl >/dev/null 2>&1; then rc=0; else rc=$?; fi
        GAP="$(awk -v a="${G_W_TERM:-0}" -v b="${G_W_KILL:-${G_W_TERM:-0}}" "BEGIN { printf \"%.2f\", b - a }")"
        printf "%s %s %s\n" "$GAP" "${G_SIGS:-none}" "$rc"
      ' _ "$skill" 2>"$d/grace-logic.err"
  )
}

mr_promise_bg_stop_grace() { # <KEY>mr_promise_bg_stop_grace() { # <KEY>
  local key="$1" d
  d="$(new_fixture promise-bg-stop-grace)" || return 1
  # ① 宽限 0：TERM 之后**不等待**，直接 KILL
  printf 'TEAM_BG_STOP_GRACE=0\n' >> "$d/.pi/team/config.sh"
  mr_bg_ignore_term_job "$d" grace0 || { finding "promise（$key）：作业夹具起不来"; return 1; }
  mr_run "$d" bg stop grace0
  if kill -0 "$MR_BG_PID" 2>/dev/null; then
    kill -KILL "$MR_BG_PID" 2>/dev/null || true
    finding "promise（$key）：宽限 0 时忽略 TERM 的作业没有被 KILL 收掉（rc=$MR_RC，$(first_line "$MR_OUT")）"
    return 1
  fi
  # P316：不判「等了几秒」；宽限 0 的语义由账本 signal=TERM,KILL（下面）+ 进程已被收掉守。
  if ! grep -q 'stop id=grace0 signal=TERM,KILL result=stopped' "$d/.pi/team/state/bg.log" 2>/dev/null; then
    finding "promise（$key）：账本没有记下 TERM→KILL 的升级（$(first_line "$(cat "$d/.pi/team/state/bg.log" 2>/dev/null)"）)"
    return 1
  fi
  ok "promise（$key）：宽限 0 → 忽略 TERM 的作业被立刻 KILL（账本 signal=TERM,KILL）"
  # ② 逻辑腿：**同一份作业状态**，只改配置 0/2，看「TERM→KILL 之间的逻辑等待」与「信号顺序」。
  local r0 rc0 r2a rc2a r2b rc2b
  mr_grace_logic "$d" 0 0.3  >"$tmp/grace-logic-0.txt" 2>&1    # 配置 0 + 会响应的作业
  mr_grace_logic "$d" 2 0.3  >"$tmp/grace-logic-2a.txt" 2>&1   # 配置 2 + 同一个会响应的作业
  mr_grace_logic "$d" 2 99   >"$tmp/grace-logic-2b.txt" 2>&1   # 配置 2 + 不响应的作业（要等满窗口才升级）
  read -r r0 sig0 rc0   <"$tmp/grace-logic-0.txt"  || true
  read -r r2a sig2a rc2a <"$tmp/grace-logic-2a.txt" || true
  read -r r2b sig2b rc2b <"$tmp/grace-logic-2b.txt" || true
  # 受测函数必须自己返回 0；替身里没有第二层判断，意外非零会走到这里（V64：不许被 printf 吞掉）。
  local want
  for want in "0:${rc0:-缺}" "2a:${rc2a:-缺}" "2b:${rc2b:-缺}"; do
    case "$want" in
      *:0) ;;
      *) finding "promise（$key）：逻辑腿 ${want%%:*} 的 team_bg_stop 返回了 ${want#*:}（期望 0；原始 stderr：$(first_line "$(cat "$d/grace-logic.err" 2>/dev/null)")）"
         return 1 ;;
    esac
  done
  local miss=""
  case "${r0:-}"  in ''|*[!0-9.]*) miss="wait0" ;; esac
  case "${r2a:-}" in ''|*[!0-9.]*) miss="${miss:+$miss,}wait2a" ;; esac
  case "${r2b:-}" in ''|*[!0-9.]*) miss="${miss:+$miss,}wait2b" ;; esac
  case "${sig0:-}"  in TERM|TERM,KILL) ;; *) miss="${miss:+$miss,}sig0" ;; esac
  case "${sig2a:-}" in TERM|TERM,KILL) ;; *) miss="${miss:+$miss,}sig2a" ;; esac
  case "${sig2b:-}" in TERM|TERM,KILL) ;; *) miss="${miss:+$miss,}sig2b" ;; esac
  if [ -n "$miss" ]; then
    finding "promise（$key）：逻辑腿没有给出读数（缺 ${miss}；0:[${r0:-} ${sig0:-}] 2a:[${r2a:-} ${sig2a:-}] 2b:[${r2b:-} ${sig2b:-}]）"
    return 1
  fi
  # 配置 0 ⇒ 先 TERM 再立刻 KILL，二者之间**零等待**。实现若固定成 grace=2，这里会等出 2s（V63 的反例）。
  [ "$sig0" = "TERM,KILL" ] \
    || { finding "promise（$key）：配置 0 却没升级成 KILL（信号顺序 [$sig0]）"; return 1; }
  awk -v w="$r0" 'BEGIN { exit !(w + 0 == 0) }' \
    || { finding "promise（$key）：配置 0 却在 TERM→KILL 之间等了 ${r0}s —— 「0 = 不等待」没被遵守"; return 1; }
  # 配置 2 + 会响应的作业 ⇒ 作业在窗口内自己死，不升级。
  [ "$sig2a" = "TERM" ] \
    || { finding "promise（$key）：配置 2 下作业在窗口内自己退了却仍升级（信号顺序 [$sig2a]）"; return 1; }
  # 配置 2 + 不响应的作业 ⇒ **等满配置的宽限**（逻辑时间，精确等于 2）再升级。
  [ "$sig2b" = "TERM,KILL" ] \
    || { finding "promise（$key）：配置 2 下不响应的作业没有升级成 KILL（信号顺序 [$sig2b]）"; return 1; }
  awk -v w="$r2b" 'BEGIN { exit !(w + 0 == 2) }' \
    || { finding "promise（$key）：配置 2 的 TERM→KILL 等待是 ${r2b}s，不是配置的完整宽限 2s"; return 1; }
  ok "promise（$key）：同一作业状态下配置 0/2 给出不同等待（0 → 立即 KILL；2 → 等满 2.00s；会响应的作业不升级）"
  return 0
}

# -- the other promise probes -----------------------------------------------------------------------
mr_promise_identity() { # <KEY>（三个身份键共享一条承诺：手改有效；team init 是 skip；--force 重渲染并回模板值）
  local key="$1" d base
  d="$(new_fixture promise-identity)" || return 1
  base="$(basename "$d")"
  printf 'TEAM_PROJECT="handedited"\n' >> "$d/.pi/team/config.sh"
  sed -i 's/^TEAM_GATES=.*/TEAM_GATES="bash my-gate.sh"/' "$d/.pi/team/config.sh"
  mr_run "$d" paths
  case "$MR_OUT" in
    *'"project": "handedited"'*|*'"project":"handedited"'*)
      ok "promise（$key）：手改 TEAM_PROJECT 后 team paths 报 handedited" ;;
    *) finding "promise（$key）：手改 TEAM_PROJECT 后 team paths 没变（$(first_line "$MR_OUT")）"; return 1 ;;
  esac
  local sha0 sha1 sha2
  sha0="$(sha_file "$d/.pi/team/config.sh")"
  mr_run "$d" init
  sha1="$(sha_file "$d/.pi/team/config.sh")"
  if [ "$sha0" = "$sha1" ]; then ok "promise（$key）：裸 team init 打印 skip，契约逐字节不变"
  else finding "promise（$key）：裸 team init 改了契约（sha $sha0 → $sha1）—— 注释把它当路线就是在骗人"; fi
  mr_run "$d" init --force --yes
  sha2="$(sha_file "$d/.pi/team/config.sh")"
  local now_proj now_gates
  now_proj="$(grep -E '^TEAM_PROJECT=' "$d/.pi/team/config.sh" | head -1)"
  now_gates="$(grep -E '^TEAM_GATES=' "$d/.pi/team/config.sh" | head -1)"
  if [ "$sha2" != "$sha1" ] && [ "$now_proj" = "TEAM_PROJECT=\"$base\"" ] && [ "$now_gates" != 'TEAM_GATES="bash my-gate.sh"' ]; then
    ok "promise（$key）：team init --force 重渲染（sha 变了；TEAM_PROJECT 回模板值，TEAM_GATES 回检测值）"
  else
    finding "promise（$key）：team init --force 没有兑现「重渲染并回模板值」（sha0=$sha1？proj=[$now_proj] gates=[$now_gates]）"
    return 1
  fi
  return 0
}

mr_promise_roster() { # <KEY>
  local key="$1"
  local d a
  d="$(new_fixture promise-roster)" || return 1
  a="$d/.pi/team/state/config.log"
  mr_run "$d" add-agent routescheck --register --no-install
  if [ "$MR_RC" != "0" ] || ! grep -q '^TEAM_AGENTS=.*routescheck' "$d/.pi/team/config.sh"; then
    finding "promise（$key）：team add-agent routescheck --register 没有改 TEAM_AGENTS（rc=$MR_RC；$(first_line "$MR_OUT")）"
    return 1
  fi
  if tail -1 "$a" 2>/dev/null | grep -q 'result=ok actor=cli key=TEAM_AGENTS'; then
    ok "promise（$key）：注册改了名册行并落一行 result=ok actor=cli（TEAM_AGENTS）"
  else
    finding "promise（$key）：注册改了名册行但没有审计行（$(tail -1 "$a" 2>/dev/null)）"
    return 1
  fi
  mr_run "$d" teardown --agent routescheck --register
  if [ "$MR_RC" = "0" ] && ! grep -q 'routescheck' "$d/.pi/team/config.sh"; then
    ok "promise（$key）：teardown --register 从名册移除该席位（同一条写入器）"
  else
    finding "promise（$key）：teardown --register 没有移除席位（rc=$MR_RC；$(first_line "$MR_OUT")）"
    return 1
  fi
  return 0
}

mr_promise_seat_model() { # <KEY>
  local key="$1" d
  d="$(new_fixture promise-seat-model)" || return 1
  mr_run "$d" config set-agent-model dev vendor/m9
  if [ "$MR_RC" != "0" ] || ! grep -q "^TEAM_AGENT_MODELS='dev=vendor/m9'" "$d/.pi/team/config.sh"; then
    finding "promise（$key）：set-agent-model 没写进 TEAM_AGENT_MODELS（rc=$MR_RC；$(first_line "$MR_OUT")）"
    return 1
  fi
  if ! tail -1 "$d/.pi/team/state/config.log" | grep -q 'result=ok .*key=TEAM_AGENT_MODELS'; then
    finding "promise（$key）：set-agent-model 没有审计行"
    return 1
  fi
  mr_run "$d" config list --json
  if printf '%s' "$MR_OUT" | grep -q '"agent":"dev","model":"vendor/m9".*"override":true'; then
    ok "promise（$key）：席位行写入、审计，读侧的 dev 席位带着 vendor/m9 与 override:true"
  else
    finding "promise（$key）：读侧的 dev 席位没有带 vendor/m9/override:true"
    return 1
  fi
  return 0
}

mr_promise_pm_model() { # <KEY>
  local key="$1" d
  d="$(new_fixture promise-pm-model)" || return 1
  mr_run "$d" config set TEAM_PM_MODEL vendor/pm9 --yes
  [ "$MR_RC" = "0" ] || { finding "promise（$key）：独立 PM writer 失败（$(first_line "$MR_OUT")）"; return 1; }
  mr_run "$d" up --fresh-pm --print
  if printf '%s' "$MR_OUT" | grep -q -- '--provider vendor --model pm9'; then
    ok "promise（$key）：team up --print 渲染出的命令带着 --provider vendor --model pm9"
  else
    finding "promise（$key）：team up --print 的命令没带 --provider vendor --model pm9"
    return 1
  fi
  return 0
}

mr_promise_pulse_window() { # <KEY>
  local key="$1" d
  d="$(new_fixture promise-pulse-window)" || return 1
  mr_run "$d" config set TEAM_PULSE_WINDOW pulse9 --yes
  [ "$MR_RC" = "0" ] || { finding "promise（$key）：设置 TEAM_PULSE_WINDOW 失败（$(first_line "$MR_OUT")）"; return 1; }
  : > "$TMUX_LOG"
  mr_run "$d" pulse up
  if grep -qE 'new-window .*-n pulse9( |$)' "$TMUX_LOG"; then
    ok "promise（$key）：pulse up 记下的 new-window 用新窗口名 pulse9（rc=$MR_RC，不看退出码）"
  else
    finding "promise（$key）：pulse up 没有按新窗口名建窗（记录：$(grep -c . "$TMUX_LOG" 2>/dev/null || echo 0) 条 tmux 调用）"
    return 1
  fi
  return 0
}

# P276：孤儿普查开关的探针。schema 注释点名了 `team reap`（「0 = 完全不扫 /proc（读数只剩一行点名的跳过；
# team reap --orphans 也随之不可用）」），所以那条句子要在真夹具里真的发生。判的是**效果**：
#   ① 开关开着时 `team reap --orphans` 正常给出计划/空计划（不是拒绝）—— 非空洞对照；
#   ② 关掉后同一个命令**拒绝**并点名那个键；③ 读数只剩一行点名的跳过（没有 pid、没有清理命令）。
mr_promise_orphan_scan() { # <KEY>
  local key="$1" d line n_pid
  d="$(new_fixture promise-orphan-scan)" || return 1
  # ① 对照：开关开着 → 同一命令不拒绝（否则下面的「拒绝」什么也证明不了）
  mr_run "$d" reap --orphans
  case "$MR_OUT" in
    *TEAM_ORPHAN_SCAN*) finding "promise（$key）：开关开着时 reap --orphans 就已经拿开关当理由拒绝了（$(first_line "$MR_OUT")）"; return 1 ;;
    *没有本项目孤儿*) : ;;
    *) finding "promise（$key）：开关开着时 reap --orphans 没有给出计划（$(first_line "$MR_OUT")）"; return 1 ;;
  esac
  ok "promise（$key）：开关开着 → reap --orphans 给出计划（rc=$MR_RC，不看退出码）"
  # ② 用真路由关掉它（顺便验证这个键在 config 路由上真的可写）
  mr_run "$d" config set TEAM_ORPHAN_SCAN 0 --yes
  [ "$MR_RC" = "0" ] || { finding "promise（$key）：config set TEAM_ORPHAN_SCAN 0 失败（$(first_line "$MR_OUT")）"; return 1; }
  mr_run "$d" reap --orphans
  case "$MR_OUT" in
    *TEAM_ORPHAN_SCAN*) ok "promise（$key）：关掉之后 reap --orphans 拒绝并点名该键（rc=$MR_RC）" ;;
    *) finding "promise（$key）：关掉之后 reap --orphans 照样列孤儿（$(first_line "$MR_OUT")）"; return 1 ;;
  esac
  # ③ 读数只剩一行点名的跳过，且不含 pid / 清理命令
  mr_run "$d" ps
  line="$(printf '%s\n' "$MR_OUT" | grep '^孤儿席位进程' | tail -1)"
  case "$line" in
    *TEAM_ORPHAN_SCAN*) : ;;
    *) finding "promise（$key）：关掉之后 ps 的读数不是一行点名的跳过（$line）"; return 1 ;;
  esac
  if [ "$(printf '%s\n' "$MR_OUT" | grep -c '^孤儿席位进程')" != "1" ]; then
    finding "promise（$key）：关掉之后 ps 的读数不止一行"; return 1
  fi
  case "$line" in
    *reap*) finding "promise（$key）：跳过行里还带着清理命令（$line）"; return 1 ;;
  esac
  ok "promise（$key）：关掉之后 ps 的读数恰好一行、点名该键、无 pid 无清理命令"
  return 0
}

mr_promise_task_model() { # <KEY>
  local key="$1" d br
  d="$(new_fixture promise-default-model)" || return 1
  mkdir -p "$d/docs/team/tasks" "$d/openspec/specs/routes"
  cat > "$d/docs/team/tasks/T1-anchor.md" <<'BRIEF'
# T1 · fixture

```
task:   T1
agent:  dev
category: routine
change: -
specs:  routes#The fixture requirement
phase:  apply
deps:   -
status: todo
```

body
BRIEF
  printf '### Requirement: The fixture requirement\n\nfixture\n' > "$d/openspec/specs/routes/spec.md"
  br="$( cd "$d" && env -u TMUX -u TMUX_PANE PATH="$SHIM:$PATH" bash -c '
      . "$0/skills/teamsmith/scripts/lib/common.sh"
      for f in "$0"/skills/teamsmith/scripts/lib/cmd-*.sh; do . "$f" 2>/dev/null || true; done
      team_load_config >/dev/null 2>&1
      TEAM_DOCS_ABS="${TEAM_DOCS_ABS:-$TEAM_MAIN_ROOT/$TEAM_DOCS_DIR}"
      team_branch_for_agent "$1" "$2"' "$tree" dev T1 )"
  [ -n "$br" ] || { finding "promise（$key）：夹具算不出任务分支"; return 1; }
  if ! git -C "$d" worktree add -b "$br" "$d/.worktrees/dev" main >/dev/null 2>&1; then
    finding "promise（$key）：夹具建不出 worktree"; return 1
  fi
  rm -f "$d/.pi/team/state/dev.env"
  mr_run "$d" config set-task-model routine vendor/dm9 --yes
  [ "$MR_RC" = "0" ] || { finding "promise（$key）：类别 upsert 失败"; return 1; }
  grep -q 'result=ok .*key=TEAM_TASK_MODELS' "$d/.pi/team/state/config.log" || { finding "promise（$key）：类别编辑无审计"; return 1; }
  mr_run "$d" config list --json
  printf '%s' "$MR_OUT" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert next(x for x in d["models"]["policy"]["categories"] if x["category"]=="routine")["model"]=="vendor/dm9"; assert "seats" not in d["models"]' || { finding "promise（$key）：JSON 未来策略不一致/伪造实际模型"; return 1; }
  mr_run "$d" dispatch dev T1 docs/team/tasks/T1-anchor.md --print
  if printf '%s' "$MR_OUT" | grep -q -- '--provider vendor --model dm9'; then
    ok "promise（$key）：dispatch --print 渲染出的启动命令带着 --provider vendor --model dm9"
  else
    finding "promise（$key）：dispatch --print 没带 --provider vendor --model dm9（rc=$MR_RC；$(first_line "$MR_OUT")）"
    return 1
  fi
  return 0
}

# ── Walk C（P140 · dispatch-friction）· 拒绝路线：每条打印出来的 修法/改行 都真的能粘 ──────────────
#
# 两个判定：
#   C1 目录对账：cmd-agents.sh 里每一条 `修法：`/`改行：` 发射必须被下面的 family 表认领（认领片段）；
#      没人认领 = finding —— 新守卫的路线不能绕过走查（"印了一条没人走过"就是缺陷）。
#   C2 逐族走查：每个 family 在一个全新夹具里跑一次拒绝命令 → 期望的阻塞项 + 路线；把**打印出来的**
#      路线原样粘回去（`改行：` 写进任务书头，`修法：` 当命令跑）；重跑要求阻塞项消失（clear）
#      或按覆盖契约兑现（force：警告 + 真拉起时恰好多一行审计）。
#
# 夹具纪律：一律 new_fixture（私有 git 仓库 + 私有身份）、PATH 最前是录制 shim（假窗口但真启动证据）、
# stdin /dev/null、每条命令有硬超时；没有一条命令能碰到调用者的项目或真 tmux。
RC_CLAIMS=(
  'dirty-stash|修法：git -C %q stash push -u -m %q'
  'branch-create|修法：git -C %q switch -c %q'
  'branch-switch|修法：git -C %q switch %q'
  'worktree-add|修法：git -C %q worktree add -b %q'
  'briefs|修法：git -C %q mv %q %q'
  'stack-resume|修法：$TEAM_CLI resume --agent $agent'
  'force|修法：$TEAM_CLI dispatch $agent $id $brief --force'
  'branch-decl|修法：$TEAM_CLI dispatch $agent $id $brief --branch $derived'
  'change-line|改行：change: '
  'deltas-line|改行：deltas: '
  'branch-line|改行：branch: '
  'config-agent-bin|修法：$TEAM_CLI config set TEAM_AGENT_BIN'
  'config-pi-bin|修法：$TEAM_CLI config set TEAM_PI_BIN'
  'session-fresh|修法：$TEAM_CLI dispatch $agent $id $taskfile --fresh'
  'session-overflow|修法：$TEAM_CLI dispatch $agent $id $taskfile --allow-overflow'
  'capacity-override|修法：$(team_dispatch_mem_fix_cmd'
  'tmp-root-mkdir|修法：mkdir -p '
)
RC_EXTRA=()
RC_PI_BIN=""
RC_OMIT_PI_BIN=0
RC_FAKE_LAUNCH=0

# rc_team <dir> <team 参数…> → 组合输出；rc = 被测 CLI 的 rc
rc_team() {
  local d="$1"; shift
  local -a e=(env -u TMUX -u TMUX_PANE "PATH=$SHIM:$PATH" "SMOKE_ROUTES_WINDOWS=$WINREG"
              "SMOKE_ROUTES_TMUX_LOG=$TMUX_LOG" "TEAM_MEETINGS_DIR=$d/.meetings" "TEAM_PI_AGENT_DIR=$d/.pi-agent")
  [ "$RC_OMIT_PI_BIN" = "1" ] || e+=("TEAM_PI_BIN=${RC_PI_BIN:-/bin/true}")
  [ "$RC_FAKE_LAUNCH" = "1" ] && e+=("SMOKE_ROUTES_FAKE_LAUNCH=1" "TEAM_DISPATCH_VERIFY_SEC=2" "TEAM_DISPATCH_ALIVE_SEC=0")
  [ "${#RC_EXTRA[@]}" -gt 0 ] && e+=("${RC_EXTRA[@]}")
  ( cd "$d" && ${TIMEOUT_BIN:+"$TIMEOUT_BIN" "$timeout_sec"} "${e[@]}" bash "$team" "$@" </dev/null 2>&1 )
}

# rc_sh <dir> <命令字符串> → 把打印出来的路线原样当命令跑（fake launch 开着）
rc_sh() {
  local d="$1" cmd="$2"
  local -a e=(env -u TMUX -u TMUX_PANE "PATH=$SHIM:$PATH" "SMOKE_ROUTES_WINDOWS=$WINREG"
              "SMOKE_ROUTES_TMUX_LOG=$TMUX_LOG" "TEAM_MEETINGS_DIR=$d/.meetings" "TEAM_PI_AGENT_DIR=$d/.pi-agent"
              "SMOKE_ROUTES_FAKE_LAUNCH=1" "TEAM_DISPATCH_VERIFY_SEC=2" "TEAM_DISPATCH_ALIVE_SEC=0")
  [ "$RC_OMIT_PI_BIN" = "1" ] || e+=("TEAM_PI_BIN=${RC_PI_BIN:-/bin/true}")
  [ "${#RC_EXTRA[@]}" -gt 0 ] && e+=("${RC_EXTRA[@]}")
  ( cd "$d" && ${TIMEOUT_BIN:+"$TIMEOUT_BIN" "$timeout_sec"} "${e[@]}" bash -c "$cmd" </dev/null 2>&1 )
}

# rc_canon <dir> <ID> [agent] → 被测 CLI 给这个任务推导出的分支名
rc_canon() {
  local d="$1" id="$2" agent="${3:-dev}"
  ( cd "$d" && env -u TEAM_ROOT -u TEAM_MAIN_ROOT -u TEAM_SKILL_DIR -u TEAM_PROJECT -u TEAM_SESSION \
      bash -c '
        . "'"$skill"'/scripts/lib/common.sh"
        for _f in "'"$skill"'"/scripts/lib/cmd-*.sh; do . "$_f" 2>/dev/null || true; done
        team_load_config >/dev/null 2>&1
        team_branch_for_agent "$1" "$2"' _ "$agent" "$id" )
}

# rc_brief <dir> <ID> <change> <anchor> <deltas> [phase] [agent] [branch-line] → 打印任务书路径
rc_brief() {
  local d="$1" id="$2" change="$3" anchor="$4" deltas="$5" phase="${6:-apply}" agent="${7:-dev}" br="${8:-}" f
  f="$d/docs/team/tasks/$id-fixture.md"
  mkdir -p "$d/docs/team/tasks"
  {
    printf '# %s · fixture\n\n```\n' "$id"
    local category=routine; case "$phase" in *explore*|*propose*) category=analysis ;; *verify*) category=verify ;; esac
    printf 'task:   %s\nagent:  %s\ncategory: %s\nissue:  -\n' "$id" "$agent" "$category"
    [ -n "$br" ] && printf 'branch: %s\n' "$br"
    printf 'change: %s\nspecs:  -\nanchor: %s\nphase:  %s\n' "$change" "$anchor" "$phase"
    printf 'deltas: %s\ndeps:   -\nstatus: todo\nbudget: -\n```\n\nbody\n' "$deltas"
  } > "$f"
  printf '%s\n' "$f"
}

rc_board() { # <dir> <ID> <title> [status]
  local d="$1" id="$2" title="$3" st="${4:-todo}"
  rc_team "$d" board add "$id" "$title" dev - - >/dev/null 2>&1 || true
  [ "$st" = "todo" ] || rc_team "$d" board set "$id" "$st" >/dev/null 2>&1 || true
}

rc_wt() { # <dir> <agent> <branch>
  local d="$1" a="$2" br="$3"
  git -C "$d" worktree add -q -b "$br" "$d/.worktrees/$a" main >/dev/null 2>&1 \
    || git -C "$d" worktree add -q "$d/.worktrees/$a" "$br" >/dev/null 2>&1 || true
}

rc_route() { # <输出> <片段> → 提取打印出来的路线（**原样**：去标记与首尾空白，不剥尾注）
  local out="$1" frag="$2" line txt
  line="$(printf '%s\n' "$out" | grep -aF -- "$frag" | head -1)"
  [ -n "$line" ] || return 1
  case "$line" in
    *修法：*) txt="${line#*修法：}" ;;
    *改行：*) txt="${line#*改行：}" ;;
    *) return 1 ;;
  esac
  # P151（F1/F2）：不再在「（」处截断 —— 打印出来的**整行**就是整条命令（命令与说明分行）。
  # 这一行就是原样粘贴回归的判据：任何还留在路线行上的说明文字都会让下面的粘贴失败。
  printf '%s\n' "$(printf '%s' "$txt" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
}

rc_apply_line() { # <任务书> <字段> <确切行>：把该字段的现有行换成这条
  local f="$1" field="$2" line="$3" tmp="$1.p140tmp"
  awk -v field="$field" -v line="$line" '
    index($0, field ":") == 1 { if (!done) { print line; done=1 } ; next }
    { print }
  ' "$f" > "$tmp" && mv "$tmp" "$f"
}

rc_audit_lines() { local f="$1/.pi/team/state/watchdog.log"; if [ -f "$f" ]; then wc -l < "$f" | tr -d ' '; else printf '0'; fi; }

# rc_case <family> <期望阻塞项正则> <路线片段> <apply:line:<字段>|apply:cmd> <rerun:same|route> <effect:clear|proceed|force|resume> [<重跑额外断言片段>]
rc_case() {
  local fam="$1" expect="$2" frag="$3" apply="$4" rerun="$5" effect="$6" extra="${7:-}"
  local d="$RC_DIR" b="$RC_BRIEF" out rc route audit0 audit1 out2="" rc2=0
  apply="${apply#apply:}"    # 调用点写 apply:cmd / apply:line:<字段>，这里归一到 cmd / line:<字段>
  out="$(rc_team "$d" "${RC_CMD[@]}")"; rc=$?
  if [ "$rc" -eq 0 ]; then finding "C2/$fam：拒绝命令没有拒绝（rc=0）"; return 1; fi
  if ! printf '%s' "$out" | grep -aqE -- "$expect"; then
    finding "C2/$fam：拒绝输出里没有期望的阻塞项（$expect）：$(first_line "$out")"; return 1
  fi
  route="$(rc_route "$out" "$frag")" || { finding "C2/$fam：拒绝输出里没有路线（片段 $frag）"; return 1; }
  audit0="$(rc_audit_lines "$d")"
  case "$apply" in
    line:*)
      rc_apply_line "$b" "${apply#line:}" "$route"
      out2="$(rc_team "$d" "${RC_CMD[@]}")"; rc2=$?
      ;;
    cmd)
      if [ "$rerun" = "route" ]; then
        out2="$(rc_sh "$d" "$route")"; rc2=$?
      else
        rc_sh "$d" "$route" >/dev/null 2>&1 || true
        out2="$(rc_team "$d" "${RC_CMD[@]}")"; rc2=$?
      fi
      ;;
  esac
  case "$effect" in
    clear)
      if printf '%s' "$out2" | grep -aqE -- "$expect"; then
        finding "C2/$fam：粘了路线后阻塞项还在（$expect）"
      elif [ "$rc2" != "0" ]; then
        finding "C2/$fam：路线清了阻塞项但重跑仍失败（rc=$rc2）：$(first_line "$out2")"
      else
        ok "C2/$fam：$([ "$apply" = "cmd" ] && echo '修法' || echo '改行')路线让阻塞项消失（$(printf '%s' "$route" | cut -c1-72)）"
      fi ;;
    proceed)
      if [ "$rc2" != "0" ]; then
        finding "C2/$fam：路线没有兑现（rc=$rc2）：$(first_line "$out2")"
      elif [ -n "$extra" ] && ! printf '%s' "$out2" | grep -aqF -- "$extra"; then
        finding "C2/$fam：重跑缺少期望的说明（$extra）"
      else
        ok "C2/$fam：打印出来的路线真的能跑（rc=0${extra:+；$extra}）"
      fi ;;
    force)
      audit1="$(rc_audit_lines "$d")"
      if [ "$rc2" != "0" ]; then
        finding "C2/$fam：--force 路线没有兑现（rc=$rc2）：$(first_line "$out2")"
      elif ! printf '%s' "$out2" | grep -aqF '显式覆盖'; then
        finding "C2/$fam：重跑没有打印覆盖警告（不许静默接管）"
      elif [ "$((audit1 - audit0))" != "1" ]; then
        finding "C2/$fam：覆盖后应恰好多一行审计（$audit0 → $audit1）"
      else
        ok "C2/$fam：覆盖路线兑现（警告 + 恰好多一行审计 $audit0 → $audit1）"
      fi ;;
    resume)
      if [ "$rc2" != "0" ] || ! printf '%s' "$out2" | grep -aqF -- "$extra"; then
        finding "C2/$fam：继续旧任务的路线没有兑现（rc=$rc2）：$(first_line "$out2")"
      else
        ok "C2/$fam：路线让旧任务继续（$extra）"
      fi ;;
  esac
}

mr_refusals_catalog() {
  local f="$skill/scripts/lib/cmd-agents.sh" line hit claim n=0 claimed=0
  [ -f "$f" ] || { finding "C1：找不到派单文案目录：$f"; return 0; }
  while IFS= read -r line; do
    case "$line" in
      *修法：*|*改行：*) ;;
      *) continue ;;
    esac
    [[ "$line" =~ ^[[:space:]]*# ]] && continue      # 注释（含缩进注释）里提到标记不算发射
    n=$((n + 1))
    claim=""
    for hit in "${RC_CLAIMS[@]}"; do
      case "$line" in *"${hit#*|}"*) claim="${hit%%|*}"; break ;; esac
    done
    if [ -z "$claim" ]; then
      finding "C1：没人认领的路线发射（family 表里没有条目）：$(printf '%s' "$line" | sed 's/^[[:space:]]*//' | cut -c1-110)"
    else
      claimed=$((claimed + 1))
    fi
  done < "$f"
  if [ "$n" -eq 0 ]; then
    finding "C1：没有扫到任何路线发射（$f 里一条都没有？）"
  elif [ "$n" -eq "$claimed" ]; then
    ok "C1：$n 条路线发射全部被 family 表认领（$(printf '%s\n' "${RC_CLAIMS[@]}" | cut -d'|' -f1 | sort -u | wc -l | tr -d ' ') 个 family）"
  fi
}

mr_refusals() {
  section "refusals · 拒绝路线：每条打印的 修法/改行 都被粘回去并且真的生效（P140）"
  mr_refusals_catalog
  local d b br wt

  # ① 脏工作树（换任务）→ 修法：git -C … stash push
  d="$(new_fixture refuse-dirty)"; RC_DIR="$d"
  rc_board "$d" OLD "OLD fixture" dropped
  rc_board "$d" P1 "P1 fixture"
  b="$(rc_brief "$d" P1 - "none (infra) — fixture" -)"; RC_BRIEF="$b"
  br="$(rc_canon "$d" P1)"; rc_wt "$d" dev "$br"
  printf 'wip from OLD\n' > "$d/.worktrees/dev/wip.txt"
  mkdir -p "$d/.pi/team/state"
  routing_fixture_record "$d/.pi/team/state" dev OLD "$d/.worktrees/dev" "$d/docs/team/tasks/OLD-fixture.md" deepseek/deepseek-flash "routes-OLD" policy '' routine "$br"
  rc_brief "$d" OLD - "none (infra) — fixture" - >/dev/null
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case dirty-stash '有 1 个未提交改动.*属于上一个任务 OLD' '修法：git -C' 'apply:cmd' same clear
  # ② 工作树停在别的任务的分支上 → 修法：git -C … switch（清掉）
  d="$(new_fixture refuse-branch-switch)"; RC_DIR="$d"
  rc_board "$d" P1 "P1 fixture"
  b="$(rc_brief "$d" P1 - "none (infra) — fixture" -)"; RC_BRIEF="$b"
  rc_wt "$d" dev task/P9-other
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case branch-switch '停在不属于本任务（P1）的分支上' ' switch ' 'apply:cmd' same clear

  # ③ 工作树 detached → 修法：git -C … switch -c（建好并切过去）
  d="$(new_fixture refuse-branch-create)"; RC_DIR="$d"
  rc_board "$d" P1 "P1 fixture"
  b="$(rc_brief "$d" P1 - "none (infra) — fixture" -)"; RC_BRIEF="$b"
  git -C "$d" worktree add -q --detach "$d/.worktrees/dev" main >/dev/null 2>&1 || true
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case branch-create 'detached HEAD' ' switch -c ' 'apply:cmd' same clear

  # ④ 工作树不存在 → 修法：git -C … worktree add -b（PM 该跑的那条命令）
  d="$(new_fixture refuse-worktree-add)"; RC_DIR="$d"
  rc_board "$d" P1 "P1 fixture"
  b="$(rc_brief "$d" P1 - "none (infra) — fixture" -)"; RC_BRIEF="$b"
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case worktree-add 'worktree 不存在' ' worktree add -b ' 'apply:cmd' same clear

  # ⑤ 同一个 ID 两份任务书 → 修法：git mv 把过期那份改名出 glob
  d="$(new_fixture refuse-briefs)"; RC_DIR="$d"
  rc_board "$d" P1 "P1 fixture"
  b="$(rc_brief "$d" P1 - "none (infra) — fixture" -)"; RC_BRIEF="$b"
  rc_brief "$d" P1-stale - "none (infra) — fixture" - >/dev/null
  # 路线是 git mv：真实项目里任务书受版本控制（未跟踪的文件 git mv 会拒）——夹具照现实提交
  git -C "$d" add -A >/dev/null 2>&1 && git -C "$d" -c user.email=routes@teamsmith -c user.name=routes commit -qm briefs >/dev/null 2>&1 || true
  br="$(rc_canon "$d" P1)"; rc_wt "$d" dev "$br"
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case briefs '有多份任务书' ' mv ' 'apply:cmd' same clear

  # ⑥ change: 行尾随文字 → 改行：change: <第一个合法 id>
  d="$(new_fixture refuse-change-line)"; RC_DIR="$d"
  rc_board "$d" P1 "P1 fixture"
  b="$(rc_brief "$d" P1 'panel（说明）' - -)"; RC_BRIEF="$b"
  br="$(rc_canon "$d" P1)"; rc_wt "$d" dev "$br"
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case change-line 'change: 行不合法' '改行：change: ' 'apply:line:change' same clear

  # ⑦ change: 两行 → 改行：change: alpha（把该字段的行全部换成这一条）
  #    R2 的"第一行就带示例与原因"在同一夹具里再纬一次（两行的原因点名）
  d="$(new_fixture refuse-change-line-two)"; RC_DIR="$d"
  rc_board "$d" P1 "P1 fixture"
  b="$(rc_brief "$d" P1 alpha - -)"; RC_BRIEF="$b"
  br="$(rc_canon "$d" P1)"; rc_wt "$d" dev "$br"
  printf 'change: beta\n' >> "$b"
  out="$(rc_team "$d" dispatch dev P1 "$b" --print)" || true
  case "$(printf '%s\n' "$out" | head -1)" in
    *合法示例*change:*) ok "C2/change-line：第二行 change: 时首行带具体原因与合法示例" ;;
    *) finding "C2/change-line：两行 change: 的首行没有示例：$(printf '%s\n' "$out" | head -1 | cut -c1-160)" ;;
  esac
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case change-line 'change: 有 2 行' '改行：change: ' 'apply:line:change' same clear

  # ⑧ deltas: 三种畸形 → 改行：deltas: <建议>；逗号列表本身被接受（控制组）
  d="$(new_fixture refuse-deltas-line)"; RC_DIR="$d"
  rc_board "$d" P1 "P1 fixture"
  br="$(rc_canon "$d" P1)"; rc_wt "$d" dev "$br"
  b="$(rc_brief "$d" P1 alpha - 'panel · verification')"; RC_BRIEF="$b"
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case deltas-line 'deltas: 行不合法' '改行：deltas: ' 'apply:line:deltas' same clear
  for pair in 'panel,|尾部空项' 'panel verification|空白不是分隔符'; do
    val="${pair%%|*}"; why="${pair#*|}"
    b="$(rc_brief "$d" P1 alpha - "$val")"; RC_BRIEF="$b"
    out="$(rc_team "$d" dispatch dev P1 "$b" --print)" || true
    case "$(printf '%s\n' "$out" | head -1)" in
      *合法示例*deltas:*) ok "C2/deltas-line[$val]：首行带具体原因（$why）与合法示例" ;;
      *) finding "C2/deltas-line[$val]：首行没有示例：$(printf '%s\n' "$out" | head -1 | cut -c1-160)" ;;
    esac
    RC_CMD=(dispatch dev P1 "$b" --print)
    rc_case "deltas-line[$val]" 'deltas: 行不合法' '改行：deltas: ' 'apply:line:deltas' same clear
  done
  b="$(rc_brief "$d" P1 alpha - 'panel, verification')"; RC_BRIEF="$b"
  RC_CMD=(dispatch dev P1 "$b" --print)
  if rc_team "$d" "${RC_CMD[@]}" >/dev/null 2>&1; then ok "C2/deltas-line：示例形状 \`panel, verification\` 真的被接受（控制组）"
  else finding "C2/deltas-line：示例形状却没被接受"; fi

  # ⑨ 任务书 branch: 行指到别的任务 → 改行：branch: <本任务分支>
  d="$(new_fixture refuse-branch-line)"; RC_DIR="$d"
  rc_board "$d" P1 "P1 fixture"
  b="$(rc_brief "$d" P1 - "none (infra) — fixture" - apply dev task/P9-other)"; RC_BRIEF="$b"
  br="$(rc_canon "$d" P1)"; rc_wt "$d" dev "$br"
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case branch-line '分支声明不属于本任务' '改行：branch: ' 'apply:line:branch' same clear

  # ⑩ --branch 指到别的任务 → 修法：用本任务的 --branch 重派（路线本身就是重跑命令）
  d="$(new_fixture refuse-branch-decl)"; RC_DIR="$d"
  rc_board "$d" P1 "P1 fixture"
  b="$(rc_brief "$d" P1 - "none (infra) — fixture" -)"; RC_BRIEF="$b"
  br="$(rc_canon "$d" P1)"; rc_wt "$d" dev "$br"
  RC_CMD=(dispatch dev P1 "$b" --branch task/P9-other --print)
  rc_case branch-decl '分支声明不属于本任务' '修法：team dispatch' 'apply:cmd' route proceed
  # ⑪ 叠任务 → 修法一 resume（让旧任务继续）/ 修法二 --force（覆盖 + 一行审计）
  d="$(new_fixture refuse-stack)"; RC_DIR="$d"
  rc_board "$d" OLD "OLD fixture" wip
  rc_board "$d" P1 "P1 fixture"
  rc_brief "$d" OLD - "none (infra) — fixture" - >/dev/null
  b="$(rc_brief "$d" P1 - "none (infra) — fixture" -)"; RC_BRIEF="$b"
  br="$(rc_canon "$d" P1)"; rc_wt "$d" dev "$br"
  mkdir -p "$d/.pi/team/state"
  routing_fixture_record "$d/.pi/team/state" dev OLD "$d/.worktrees/dev" "$d/docs/team/tasks/OLD-fixture.md" deepseek/deepseek-flash "routes-OLD" policy '' routine "$br"
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case stack-force '还有一个没结束的任务' '修法：team dispatch' 'apply:cmd' route force

  # ⑪b 叠任务 · resume 路线：先收尾旧任务（honored：旧任务的窗口真的被拉起，不是 cleared）
  #     夹具与 ⑪ 不同：工作树停在 OLD 自己的分支上（resume OLD 要被放行）
  d="$(new_fixture refuse-stack-resume)"; RC_DIR="$d"
  rc_board "$d" OLD "OLD fixture" wip
  rc_board "$d" P1 "P1 fixture"
  rc_brief "$d" OLD - "none (infra) — fixture" - >/dev/null
  b="$(rc_brief "$d" P1 - "none (infra) — fixture" -)"; RC_BRIEF="$b"
  br_old="$(rc_canon "$d" OLD)"; rc_wt "$d" dev "$br_old"
  mkdir -p "$d/.pi/team/state"
  routing_fixture_record "$d/.pi/team/state" dev OLD "$d/.worktrees/dev" "$d/docs/team/tasks/OLD-fixture.md" deepseek/deepseek-flash "routes-OLD" policy '' routine "$br_old"
  RC_CMD=(dispatch dev P1 "$b" --print)
  out="$(rc_team "$d" "${RC_CMD[@]}")" || true
  route="$(rc_route "$out" '修法：team resume') || true"
  if [ -z "$route" ]; then
    finding "C2/stack-resume：叠任务拒绝里没有 resume 路线"
  else
    out2="$(rc_sh "$d" "$route")"; rc2=$?
    if [ "$rc2" != "0" ] || ! printf '%s' "$out2" | grep -aqF 'dispatched OLD'; then
      finding "C2/stack-resume：resume 路线没有把旧任务交回座位（rc=$rc2）：$(first_line "$out2")"
    else
      ok "C2/stack-resume：resume 路线真的让旧任务继续（dispatched OLD，rc=0）"
    fi
  fi

  # ⑫ 没有 change 也没有锚 → 修法：--force（覆盖 + 一行审计）
  d="$(new_fixture refuse-anchor)"; RC_DIR="$d"
  rc_board "$d" P1 "P1 fixture"
  b="$(rc_brief "$d" P1 - - -)"; RC_BRIEF="$b"
  br="$(rc_canon "$d" P1)"; rc_wt "$d" dev "$br"
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case anchor-force '必须声明它的锚' '修法：team dispatch' 'apply:cmd' route force

  # ⑬ delta 单写者冲突 → 修法：--force
  d="$(new_fixture refuse-delta-writer)"; RC_DIR="$d"
  rc_board "$d" SIB "SIB fixture" wip
  rc_board "$d" P1 "P1 fixture"
  rc_brief "$d" SIB alpha - panel >/dev/null
  b="$(rc_brief "$d" P1 alpha - panel)"; RC_BRIEF="$b"
  br="$(rc_canon "$d" P1)"; rc_wt "$d" dev "$br"
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case delta-writer-force '单写者规则' '修法：team dispatch' 'apply:cmd' route force

  # ⑭ verify 席位 = apply 作者 → 修法：--force
  d="$(new_fixture refuse-verify-seat)"; RC_DIR="$d"
  rc_board "$d" AP "AP fixture" wip
  rc_board "$d" V1 "V1 fixture"
  rc_brief "$d" AP alpha - panel apply dev >/dev/null
  b="$(rc_brief "$d" V1 alpha - - verify dev)"; RC_BRIEF="$b"
  br="$(rc_canon "$d" V1)"; rc_wt "$d" dev "$br"
  RC_CMD=(dispatch dev V1 "$b" --print)
  rc_case verify-seat-force 'verification 不独立' '修法：team dispatch' 'apply:cmd' route force

  # ⑮ TEAM_PI_BIN 解析不到 → 修法：team config set TEAM_PI_BIN "$(command -v pi)"
  d="$(new_fixture refuse-config-pi)"; RC_DIR="$d"
  rc_board "$d" P1 "P1 fixture"
  b="$(rc_brief "$d" P1 - "none (infra) — fixture" -)"; RC_BRIEF="$b"
  br="$(rc_canon "$d" P1)"; rc_wt "$d" dev "$br"
  sed -i 's|^TEAM_PI_BIN=.*|TEAM_PI_BIN="/nonexistent/pi-fixture"|' "$d/.pi/team/config.sh"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$SHIM/pi"; chmod +x "$SHIM/pi"
  RC_OMIT_PI_BIN=1
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case config-pi-bin '找不到 pi 可执行文件' '修法：team config set TEAM_PI_BIN' 'apply:cmd' same clear
  RC_OMIT_PI_BIN=0

  # ⑯ 自定义 adapter 的可执行文件解析不到 → 修法：team config set TEAM_AGENT_BIN
  d="$(new_fixture refuse-config-agent)"; RC_DIR="$d"
  rc_board "$d" P1 "P1 fixture"
  b="$(rc_brief "$d" P1 - "none (infra) — fixture" -)"; RC_BRIEF="$b"
  br="$(rc_canon "$d" P1)"; rc_wt "$d" dev "$br"
  sed -i 's|^TEAM_AGENT_CMD=.*|TEAM_AGENT_CMD="fakeagent --run {prompt_file}"|' "$d/.pi/team/config.sh"
  sed -i 's|^TEAM_AGENT_BIN=.*|TEAM_AGENT_BIN="/nonexistent/fakeagent"|' "$d/.pi/team/config.sh"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$SHIM/fakeagent"; chmod +x "$SHIM/fakeagent"
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case config-agent-bin '找不到 agent 可执行文件' '修法：team config set TEAM_AGENT_BIN' 'apply:cmd' same clear

  # ⑰ 会话超过窗口 → 修法：--fresh / --allow-overflow
  d="$(new_fixture refuse-session)"; RC_DIR="$d"
  rc_board "$d" P1 "P1 fixture"
  b="$(rc_brief "$d" P1 - "none (infra) — fixture" -)"; RC_BRIEF="$b"
  br="$(rc_canon "$d" P1)"; rc_wt "$d" dev "$br"
  printf 'TEAM_MODEL_WINDOWS="deepseek/deepseek-flash=8"\n' >> "$d/.pi/team/config.sh"
  enc="$(printf '%s' "$d/.worktrees/dev" | sed -e 's|^/||' -e 's|[/\\:]|-|g')"
  mkdir -p "$d/.pi-agent/sessions/--$enc--"
  printf '%s\n' "$(head -c 400 /dev/zero | tr '\0' 'x')" > "$d/.pi-agent/sessions/--$enc--/x_routes-refuse-session-dev.jsonl"
  routing_fixture_record "$d/.pi/team/state" dev P1 "$d/.worktrees/dev" "$b" deepseek/deepseek-flash routes-refuse-session-dev policy '' routine "$br"
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case session-fresh '拒绝复用这个会话' '修法：team dispatch' 'apply:cmd' route proceed
  # Fresh now commits a different SID; restore overflow's own complete identity for the independent override probe.
  routing_fixture_record "$d/.pi/team/state" dev P1 "$d/.worktrees/dev" "$b" deepseek/deepseek-flash routes-refuse-session-dev policy '' routine "$br"
  out="$(rc_team "$d" "${RC_CMD[@]}")" || true
  route="$(printf '%s\n' "$out" | grep -aF '修法：team dispatch' | grep -aF -- '--allow-overflow' | head -1 | sed 's/.*修法：//; s/（.*//' | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' || true)"
  if [ -z "$route" ]; then
    finding "C2/session-overflow：拒绝输出里没有 --allow-overflow 路线"
  else
    out2="$(rc_sh "$d" "$route")"; rc2=$?
    if [ "$rc2" != "0" ] || ! printf '%s' "$out2" | grep -aqF '显式放行'; then
      finding "C2/session-overflow：路线没有兑现（rc=$rc2）"
    else
      ok "C2/session-overflow：路线按自己的契约兑现（显式放行警告，rc=0）"
    fi
  fi

  # ⑱ 容量底线拒绝 → 修法：显式降低底线重派（覆盖路线：真的放行）；「等一个席位」是建议行，不是路线
  d="$(new_fixture refuse-capacity)"; RC_DIR="$d"
  rc_board "$d" P1 "P1 fixture"
  b="$(rc_brief "$d" P1 - "none (infra) — fixture" -)"; RC_BRIEF="$b"
  br="$(rc_canon "$d" P1)"; rc_wt "$d" dev "$br"
  printf 'MemTotal:       32768000 kB\nMemFree:        1024000 kB\nMemAvailable:    102400 kB\nSwapTotal:     16777216 kB\nSwapFree:       8388608 kB\n' > "$d/meminfo-low"
  printf 'Filename\t\t\t\tType\t\tSize\t\tUsed\t\tPriority\n/var/swapfile                           file\t\t67108860\t1048576\t\t-1\n' > "$d/swaps-plenty"
  RC_EXTRA=("TEAM_MEMINFO_FILE=$d/meminfo-low" "TEAM_SWAPFILE_PATH=$d/swaps-plenty" "TEAM_MIN_AVAIL_MB=1024")
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case capacity-override 'MemAvailable 只剩' '修法：TEAM_MIN_AVAIL_MB=0' 'apply:cmd' route proceed "dispatched P1"
  RC_EXTRA=()

  # ⑲ P309：显式选定的临时根不存在 → 修法：mkdir -p <根>（兑现：建完就放行；不许换用别的根）
  # P344：源由这条走查**自己**决定，不许靠「调用者的环境里碰巧没导出 TMPDIR」。产品的文档化优先级
  # 是 TMPDIR > TEAM_TMP_ROOT（唯一实现在 common.sh/team_tmp_root_source），所以两条腿都显式给出来，
  # 断言拒绝行点名的就是 TMPDIR 那条腿（source=tmpdir）：优先级反过来、或换成别的根，这里当场红
  # （「跑完路线仍被拒」也会红）。TEAM_TMP_ROOT 腿的「谁来建 + 可粘贴的 mkdir」由 §40 的 P314 走查钉着。
  d="$(new_fixture refuse-tmp-root)"; RC_DIR="$d"
  rc_board "$d" P1 "P1 fixture"
  b="$(rc_brief "$d" P1 - "none (infra) — fixture" -)"; RC_BRIEF="$b"
  br="$(rc_canon "$d" P1)"; rc_wt "$d" dev "$br"
  RC_EXTRA=("TMPDIR=$d/tmpdir-root" "TEAM_TMP_ROOT=$d/explicit-root")
  RC_CMD=(dispatch dev P1 "$b" --print)
  rc_case tmp-root-mkdir '临时根不可用：.*（source=tmpdir）' '修法：mkdir -p ' 'apply:cmd' same clear
  RC_EXTRA=()
}

# ── flips: scratch trees that MUST redden the walk ──────────────────────────────────────────────────
mr_scratch_tree() { # <name> → 打印 scratch 树（skills/teamsmith 的完整副本 + 同级 teamsmith-init）
  local name="$1"
  local s="$tmp/$name"
  rm -rf "$s"; mkdir -p "$s/skills"
  # 整棵副本（不再挑目录）：控制臂扫的是清单声明的**每条路径**，其中包括会走到 tests/ 的命令
  # （`smoke`）——最小副本会让它们在嵌套 run 里以「环境缺件」的形状红，而那与「吞掉未知旗标」
  # 无关（P260 实测：同一段嵌套 walk control 在整棵副本上 ✓179/✗0，在最小副本上红一条）。
  cp -a "$skill" "$s/skills/teamsmith" 2>/dev/null || true
  local init="$skill/../teamsmith-init"
  [ -d "$init" ] && cp -a "$init" "$s/skills/teamsmith-init" 2>/dev/null || true
  printf '%s\n' "$s"
}

# mr_flip_run <scratch> <section...> → 在 scratch 树上跑 walk 子集；日志落在 $tmp/flip-run.log
#   （路径记进 MR_FLIP_LOGF：判据读**文件**，不再把日志搬进变量再走管道 —— 见 mr_flip_log_has）
mr_flip_run() {
  local scratch="$1"; shift
  MR_FLIP_LOGF="$tmp/flip-run.log"
  # TEAM_ROUTES_NESTED：flips 在 scratch 树上跑 walk —— 嵌套 run 永不跑 flips（结构上的不递归守卫，
  # 与段集规则双保险：谁给嵌套 run 传 flips 都只会打印一行 skip）。
  env -u TMUX -u TMUX_PANE TEAM_ROUTES_NESTED=1 TEAM_ROUTES_TREE="$scratch" bash "$here/routes.sh" "$@" >"$MR_FLIP_LOGF" 2>&1
  MR_FLIP_RC=$?
  # TEAM_TMP_KEEP=1 时嵌套 run 的助手会保留自己的根并**打印路径**——收起来给收尾的可见说明用
  # （$tmp/flip-run.log 每次覆盖，只有这里攒得下每一个保留的根）。
  grep -a '^保留临时根：' "$MR_FLIP_LOGF" 2>/dev/null >>"$tmp/kept-roots.log" || true
}

# mr_flip_log_has <literal…> → 0 = 本次嵌套 run 的日志里逐字都在（**直接读文件**，不走管道）
#   P202：旧写法 `printf '%s' "$MR_FLIP_LOG" | grep -q …` 在 set -o pipefail 下会假红 —— grep -q 一命中
#   就退出，仍在写的 printf 收 SIGPIPE(141)，整条管道变非 0，判据于是把「红且点名」读成「没有兑现」
#   （现场：同一段日志既被当证据贴出来、又被判成没兑现）。实测：170KB 日志、命中点在中间 → 3/3 误判。
mr_flip_log_has() {
  local p
  for p in "$@"; do grep -qF -- "$p" "$MR_FLIP_LOGF" || return 1; done
  return 0
}

# mr_flip_evidence → 「没有兑现」时贴的现场：优先前两条**真 finding**（红色 ✗；正文里那个 ✗ 是
#   用法行的标记，不是 finding）；一条都没有时贴日志尾巴（例如嵌套 run 起不来时只有一句 setup 失败）。
mr_flip_evidence() {
  local ev
  ev="$(grep -aF -e $'\033[31m✗' "$MR_FLIP_LOGF" 2>/dev/null | head -2 | tr '\n' ' ')"
  [ -n "$ev" ] || ev="$(grep -a . "$MR_FLIP_LOGF" 2>/dev/null | tail -2 | tr '\n' ' ')"
  printf '%s' "$ev"
}

# mr_flip_cnt <file> <literal> → 含该文本的行数（文件不在/无命中都是 0）
mr_flip_cnt() { grep -cF -- "$2" "$1" 2>/dev/null || true; }

# mr_flip_landed <label> <scratch> <rel-path> <gone|-> <present|-> → 0 = 变异落地；1 = 没落地
#   纯判据（不发 finding，理由写在 MR_FLIP_WHY）：红侧要的就是「没落地」这个判定本身；
#   翻转本身用 mr_flip_require。
#   变异**前**的状态取自真树（副本是它的 cp -a），**后**取自副本：
#     a) 副本必须与真树逐字节不同 —— 「补丁静默 no-op」在这里就断了；
#     b) <gone>（≠ -）：真树 ≥1 → 副本 0（目标文本由 1 变 0；模式陈旧当场露馅）；
#     c) <present>（≠ -）：真树 0 → 副本 ≥1（新文本由 0 变 1；只删不插、只插不删都过不去）。
#   任一不成立 → MR_FLIP_WHY 写成原因并返回 1 —— 这是**夹具缺陷**，不是「没有兑现」；外层的嵌套 run
#   由调用者跳过（既然没改到东西，判它红不红没有信息）。
mr_flip_landed() {
  local label="$1" scratch="$2" rel="$3" gone="$4" present="$5"
  local real="$skill/$rel" copy="$scratch/skills/teamsmith/$rel" g n p
  MR_FLIP_WHY=""
  if [ ! -f "$copy" ]; then
    MR_FLIP_WHY="$rel 在副本里不存在（cp 没落或路径变了）"
  elif cmp -s "$real" "$copy"; then
    MR_FLIP_WHY="$rel 与真树逐字节相同 —— 变异一个字都没改"
  elif [ "$gone" != "-" ]; then
    g="$(mr_flip_cnt "$real" "$gone")"; n="$(mr_flip_cnt "$copy" "$gone")"
    if [ "${g:-0}" -lt 1 ]; then MR_FLIP_WHY="目标文本在真树里就找不到（模式已陈旧）：gone 0→${n:-0}"
    elif [ "${n:-0}" -ne 0 ]; then MR_FLIP_WHY="目标文本还在：gone ${g:-0}→${n:-0}（替换没匹配上）"; fi
  fi
  if [ -z "$MR_FLIP_WHY" ] && [ "$present" != "-" ]; then
    g="$(mr_flip_cnt "$real" "$present")"; p="$(mr_flip_cnt "$copy" "$present")"
    if [ "${g:-0}" -ne 0 ]; then MR_FLIP_WHY="新文本在真树里本来就有（判据不成立）：present ${g:-0}→${p:-0}"
    elif [ "${p:-0}" -lt 1 ]; then MR_FLIP_WHY="新文本没出现：present 0→${p:-0}"; fi
  fi
  [ -z "$MR_FLIP_WHY" ] && return 0
  return 1
}

# mr_flip_require <label> <scratch> <rel-path> <gone|-> <present|-> → 落地则 0；没落地则发 finding 并返回 1
mr_flip_require() {
  mr_flip_landed "$1" "$2" "$3" "$4" "$5" && return 0
  finding "$1：变异没落地（夹具缺陷）—— $MR_FLIP_WHY"
  return 1
}

# ── pages: shared file judgement replacing exactly three complete walks ─────────────────────────────
mr_pages_render() { # <tree> <label> <output>: one bounded real renderer call
  local root="$1" label="$2" out="$3" rc bytes
  MR_SAMPLE_WHY=""
  [ -n "$TIMEOUT_BIN" ] || { MR_SAMPLE_WHY="没有 timeout，不能执行有界渲染"; return 1; }
  mkdir -p "$(dirname "$out")"
  ( cd "$tmp" && env -u TMUX -u TMUX_PANE "$TIMEOUT_BIN" "$timeout_sec" \
      bash "$root/skills/teamsmith/scripts/team" help "$label" >"$out" ) </dev/null 2>"$out.err"
  rc=$?; bytes="$(wc -c <"$out" 2>/dev/null || printf 0)"
  printf 'tree=%s command=team help %s rc=%s bytes=%s output=%s\n' \
    "$root" "$label" "$rc" "$bytes" "$out" >>"$tmp/pages-renders.log"
  if [ "$rc" -ne 0 ] || [ ! -s "$out" ]; then
    MR_SAMPLE_WHY="team help $label 渲染失败或为空（rc=$rc bytes=$bytes；$out.err）"; return 1
  fi
}

# Expected negatives have their own counters and cannot contaminate the sample's FIND.
mr_pages_child() { # <log> <finish-levels:0|1> [<kind> <label> <file>]…
  local logf="$1" levels="$2"; shift 2
  (
    PASS=0; FIND=0; SKIP=0
    local n_pages=0 n_entries=0 n_claims=0 failed=0 kind label page
    local -A LEVEL_OK=()
    while [ "$#" -gt 0 ]; do
      kind="$1"; label="$2"; page="$3"; shift 3
      mr_page_judge "$kind" "$label" "$page" || failed=1
    done
    [ "$levels" != "1" ] || mr_level_finish || failed=1
    printf 'SAMPLE_STATE pages=%d menu=%s group=%s command=%s findings=%d failed=%d\n' \
      "$n_pages" "${LEVEL_OK[menu]:-0}" "${LEVEL_OK[group]:-0}" "${LEVEL_OK[command]:-0}" "$FIND" "$failed"
    [ "$FIND" -eq 0 ] && [ "$failed" -eq 0 ]
  ) >"$logf" 2>&1
  MR_SAMPLE_RC=$?
}

mr_pages_log_has() { local f="$1" p; shift; for p in "$@"; do grep -qF -- "$p" "$f" || return 1; done; }
mr_pages_log_clean() { ! grep -qF $'\033[31m✗' "$1"; }
mr_pages_finding_count() { grep -cF $'\033[31m✗' "$1" 2>/dev/null || true; }

mr_sample_unattributable() {
  local s damaged normal bad_log good_log bad_rc good_rc
  MR_SAMPLE_WHY=""; s="$(mr_scratch_tree pages-unattributable)"
  python3 - "$s/skills/teamsmith/scripts/lib/cmd-help.sh" <<'MUT'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = '  local plain="${_TH_USAGE[$i]// ;; /;;;}"'
new = old + '\n  [ "$name" != "board" ] || team_help_flow 0 4 "board add <ID> [--allow-dup]"'
assert s.count(old) == 1, 'the usage renderer must match exactly once'
open(p, 'w', encoding='utf-8').write(s.replace(old, new, 1))
MUT
  if ! mr_flip_require "替代④" "$s" scripts/lib/cmd-help.sh - 'team_help_flow 0 4 "board add <ID> [--allow-dup]"'; then
    MR_SAMPLE_WHY="$MR_FLIP_WHY"; return 1
  fi
  damaged="$tmp/page-samples/board-damaged.txt"; normal="$tmp/page-samples/board-normal.txt"
  mr_pages_render "$s" board "$damaged" || return 1
  mr_pages_render "$tree" board "$normal" || return 1
  bad_log="$tmp/page-samples/board-damaged.judge.log"; good_log="$tmp/page-samples/board-normal.judge.log"
  mr_pages_child "$bad_log" 0 command board "$damaged"; bad_rc="$MR_SAMPLE_RC"
  mr_pages_child "$good_log" 0 command board "$normal"; good_rc="$MR_SAMPLE_RC"
  if [ "$bad_rc" -ne 0 ] && mr_pages_log_has "$bad_log" '列 0 的行' '无法归属' 'board add <ID> [--allow-dup]' && \
     [ "$good_rc" -eq 0 ] && mr_pages_log_clean "$good_log"; then return 0; fi
  MR_SAMPLE_WHY="受损页 rc=$bad_rc，正常页 rc=$good_rc；需要列 0 归属诊断且正常页无 finding（$bad_log；$good_log）"
  return 1
}

mr_sample_page_ghost() {
  local s damaged normal bad_log good_log bad_rc good_rc
  MR_SAMPLE_WHY=""; MR_SAMPLE_NORMAL_DISPATCH=""; s="$(mr_scratch_tree pages-ghost)"
  python3 - "$s/skills/teamsmith/scripts/lib/cmd-help.sh" <<'MUT'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = '  local plain="${_TH_USAGE[$i]// ;; /;;;}"'
new = old + '\n  [ "$name" != "dispatch" ] || team_help_flow 2 4 "dispatch --ghost-probe"'
assert s.count(old) == 1, 'the usage renderer must match exactly once'
open(p, 'w', encoding='utf-8').write(s.replace(old, new, 1))
MUT
  if ! mr_flip_require "替代⑪" "$s" scripts/lib/cmd-help.sh - 'team_help_flow 2 4 "dispatch --ghost-probe"'; then
    MR_SAMPLE_WHY="$MR_FLIP_WHY"; return 1
  fi
  damaged="$tmp/page-samples/dispatch-damaged.txt"; normal="$tmp/page-samples/dispatch-normal.txt"
  mr_pages_render "$s" dispatch "$damaged" || return 1
  mr_pages_render "$tree" dispatch "$normal" || return 1
  MR_SAMPLE_NORMAL_DISPATCH="$normal"
  bad_log="$tmp/page-samples/dispatch-damaged.judge.log"; good_log="$tmp/page-samples/dispatch-normal.judge.log"
  mr_pages_child "$bad_log" 0 command dispatch "$damaged"; bad_rc="$MR_SAMPLE_RC"
  mr_pages_child "$good_log" 0 command dispatch "$normal"; good_rc="$MR_SAMPLE_RC"
  if [ "$bad_rc" -ne 0 ] && mr_pages_log_has "$bad_log" 'dispatch' '页与清单不一致' '页上多出' 'dispatch --ghost-probe' && \
     [ "$good_rc" -eq 0 ] && mr_pages_log_clean "$good_log"; then return 0; fi
  MR_SAMPLE_WHY="受损页 rc=$bad_rc，正常页 rc=$good_rc；需要集合差/页上多出诊断，特例字面量不算（$bad_log；$good_log）"
  return 1
}

mr_sample_file_variant() { # <name> <file> <required-literal>…
  local name="$1" file="$2" logf; shift 2
  logf="$tmp/page-samples/$name.judge.log"
  mr_pages_child "$logf" 0 command dispatch "$file"
  if [ "$MR_SAMPLE_RC" -ne 0 ] && mr_pages_log_has "$logf" '页与清单不一致' "$@"; then return 0; fi
  MR_SAMPLE_WHY="$name 没有给出要求的集合差诊断（rc=$MR_SAMPLE_RC；$logf）"; return 1
}

# 嵌套 run 的根：本轮台账里 kind=routes 且 pid 不是本进程的存活根，加上文件系统里新于本夹具根的
# owned 家族目录（兜住「不用助手、裸 mkdir」的形状）。台账是主来源（父/子共享 run 台账，每个嵌套
# 根都在册，与 mtime 无关）；find 是次要来源（原始形状，保留不放松）。
# <base> 可换：翻转⑧在私有 TMPDIR 里造「不回收」形状，不让刻意的残留落进共享临时目录。
mr_nested_leftovers() { # [<base>]
  local base="${1:-$(team_tmp_root)}"
  {
    tmp_root_ledger_survivors 2>/dev/null | awk -F'\t' -v me="$$" -v base="$base" \
      '$2 != me && $3 == "routes" && index($1, base "/") == 1 { print $1 }'
    # P287：根名带 ns（`teamsmith-routes-<ns>.<rand>`）—— 两种形状都认（[.-] 覆盖平铺与带 ns）
    find "$base" -maxdepth 1 -name 'teamsmith-routes[.-]*' -newer "$tmp" 2>/dev/null | grep -v "^$tmp\$" || true
  } | sed '/^$/d' | sort -u
}

mr_sample_levels() {
  local group menu group_page command_page missing_log restored_log missing_rc restored_rc n frag
  MR_SAMPLE_WHY=""; command_page="${MR_SAMPLE_NORMAL_DISPATCH:-$tmp/page-samples/dispatch-normal.txt}"
  [ -s "$command_page" ] || { MR_SAMPLE_WHY="没有已渲染的正常 dispatch 文件输入"; return 1; }
  group="$(mr_groups | head -1)"; [ -n "$group" ] || { MR_SAMPLE_WHY="清单没有组"; return 1; }
  menu="$tmp/page-samples/menu-file.txt"; group_page="$tmp/page-samples/group-file.txt"
  {
    printf '── 用法 ──\n'
    for n in $(mr_begin); do frag="$(mr_field "$n" 4)"; printf '  %s\n' "${frag%% ;;*}"; done
  } >"$menu"
  {
    printf '── 用法 ──\n'
    awk -F'\t' -v g="$group" '$1=="cmd" && $3==g {n=split($4,f," ;; "); print "  " f[1]}' "$(mr_manifest)"
  } >"$group_page"
  # Planned is not read: this existing group file is not supplied to the first child.
  missing_log="$tmp/page-samples/levels-missing-group.log"
  mr_pages_child "$missing_log" 1 menu "" "$menu" command dispatch "$command_page"; missing_rc="$MR_SAMPLE_RC"
  restored_log="$tmp/page-samples/levels-restored-group.log"
  mr_pages_child "$restored_log" 1 menu "" "$menu" group "$group" "$group_page" command dispatch "$command_page"; restored_rc="$MR_SAMPLE_RC"
  if [ "$missing_rc" -ne 0 ] && [ "$(mr_pages_finding_count "$missing_log")" -eq 1 ] && \
     mr_pages_log_has "$missing_log" 'group 这一级一条都没被判到' 'walk: menu' 'walk: command dispatch' \
       'SAMPLE_STATE pages=2 menu=1 group=0 command=1 findings=1 failed=1' && \
     [ "$restored_rc" -eq 0 ] && mr_pages_log_clean "$restored_log" && \
     mr_pages_log_has "$restored_log" 'SAMPLE_STATE pages=3 menu=1 group=1 command=1 findings=0 failed=0'; then return 0; fi
  MR_SAMPLE_WHY="缺组 rc=$missing_rc/findings=$(mr_pages_finding_count "$missing_log")，恢复 rc=$restored_rc；需要缺组为唯一 finding 且恢复全绿（$missing_log；$restored_log）"
  return 1
}

mr_sample_empty_page() {
  local empty="$tmp/page-samples/dispatch-empty.txt" logf="$tmp/page-samples/dispatch-empty.judge.log"
  : >"$empty"; mr_pages_child "$logf" 0 command dispatch "$empty"
  if [ "$MR_SAMPLE_RC" -ne 0 ] && [ "$(mr_pages_finding_count "$logf")" -eq 1 ] && \
     mr_pages_log_has "$logf" '帮助面缺一页' 'SAMPLE_STATE pages=0 menu=0 group=0 command=0 findings=1 failed=1'; then return 0; fi
  MR_SAMPLE_WHY="空文件必须发原缺页 finding 且不得计作已读（rc=$MR_SAMPLE_RC；$logf）"; return 1
}

mr_page_samples() {
  section "pages · 文件判定样本（替代④ / 替代⑪ / 替代⑬）"
  mr_known_tables; mr_write_parser
  local named=0 usage continuation duplicate missing
  if mr_sample_unattributable; then
    ok "替代④：列 0 归属诊断 + 未变异 board 正常页（两次渲染均 rc=0 且非空）"; named=$((named + 1))
  else finding "替代④没有兑现：$MR_SAMPLE_WHY"; fi
  if mr_sample_page_ghost; then
    ok "替代⑪：集合差页上多出诊断 + 未变异 dispatch 正常页（两次渲染均 rc=0 且非空）"; named=$((named + 1))
  else finding "替代⑪没有兑现：$MR_SAMPLE_WHY"; fi

  usage="$(mr_field dispatch 4)"; usage="${usage%% ;;*}"
  continuation="$tmp/page-samples/dispatch-continuation.txt"
  duplicate="$tmp/page-samples/dispatch-duplicate.txt"; missing="$tmp/page-samples/dispatch-missing.txt"
  if [ -n "$usage" ]; then
    python3 - "$usage" "$continuation" "$duplicate" "$missing" <<'PY'
import pathlib, sys
usage, continuation, duplicate, missing = sys.argv[1:]
line = "  " + usage
assert " [--fresh]" in line, "continuation split anchor must exist"
continued = line.replace(" [--fresh]", "\n    [--fresh]", 1)
pathlib.Path(continuation).write_text("── Usage ──\n" + continued + "\n")
pathlib.Path(duplicate).write_text("── Usage ──\n" + line + "\n" + line + "\n")
pathlib.Path(missing).write_text("── Usage ──\n")
PY
    mr_pages_child "$tmp/page-samples/dispatch-continuation.judge.log" 0 command dispatch "$continuation"
    if [ "$MR_SAMPLE_RC" -eq 0 ] && mr_pages_log_clean "$tmp/page-samples/dispatch-continuation.judge.log"; then
      ok "文件判定：缩进续行拼回原用法，正常输入无 finding"
    else finding "文件判定：续行没有按原规则拼回（$tmp/page-samples/dispatch-continuation.judge.log）"; fi
    if mr_sample_file_variant duplicate "$duplicate" '页上多出' "$usage"; then
      ok "文件判定：重复用法按 sort 多重集比较，不被 sort -u 吞掉"
    else finding "文件判定：重复用法没有兑现（$MR_SAMPLE_WHY）"; fi
    if mr_sample_file_variant missing "$missing" '页上缺少' "$usage"; then
      ok "文件判定：缺失用法进入集合差并点名完整行"
    else finding "文件判定：缺失用法没有兑现（$MR_SAMPLE_WHY）"; fi
  else
    finding "文件判定：没有正常 dispatch 文件，续行/重复/缺失用例不能跳过"
  fi
  if mr_sample_levels; then
    ok "替代⑬：菜单/命令文件通过，缺 group 是唯一 finding，恢复 group 后无 finding"; named=$((named + 1))
  else finding "替代⑬没有兑现：$MR_SAMPLE_WHY"; fi
  if mr_sample_empty_page; then ok "文件判定：空文件发原缺页 finding，且不计作已读"
  else finding "文件判定：空文件没有兑现（$MR_SAMPLE_WHY）"; fi
  [ "$named" -ge 3 ] || finding "pages 样本缺少具名成功结果（替代④/⑪/⑬只有 $named/3）"
}

mr_flips() {
  section "flips · 把树改坏 → walk 必须红并点名（翻转证据）"
  local s log out ev
  # 判据卫生（P202）：现场那条「没有兑现」贴出来的证据必须是真的 finding。旧写法 `grep '✗'` 会把
  # ✓ 断言正文里那个用法行标记（`｜ ✗ change status <id> [--json]`）当 finding 贴出去 —— 读者于是
  # 分不清「守卫没红」和「变异没落地」（P202 的现场证词就是这种形状）。这条把「只贴真 finding」
  # 钉住：把 mr_flip_evidence 改回宽 grep 就会红。
  MR_FLIP_LOGF="$tmp/flip-evidence-probe.log"
  printf '  \033[32m✓\033[0m 断言 L31：change status --json → rc=2 ｜ ✗ change status <id> [--json]\n  \033[31m✗\033[0m 断言 L38：add-agent --fresh 被自己的解析器拒绝\n' > "$MR_FLIP_LOGF"
  ev="$(mr_flip_evidence)"
  if [ "${ev#*add-agent --fresh}" != "$ev" ] && [ "${ev#*change status <id>}" = "$ev" ]; then
    ok "判据卫生：没有兑现时的现场只贴真 finding（正文里的用法行标记不冒充 finding）"
  else
    finding "判据卫生：证据里混进了正文的用法行标记（$ev）"
  fi
  # ① 场地缺陷：重新印出已退休的 add-agent --model，并让解析器明确拒绝它。
  s="$(mr_scratch_tree flip-model)"
  python3 - "$s/skills/teamsmith/scripts/strings/commands.tsv" <<'MUT'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = 'add-agent <a> [--register] [--create]'
new = 'add-agent <a> [--register] [--model <m>] [--create]'
assert s.count(old) == 1, 'add-agent usage route must match exactly once'
open(p, 'w', encoding='utf-8').write(s.replace(old, new, 1))
MUT
  python3 - "$s/skills/teamsmith/scripts/lib/cmd-agents.sh" <<'MUT'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = "--model|--model=*) team_err 'add-agent --model retired；使用 task category 和 config set-task-model'; return 2 ;;"
new = '--model|--model=*) team_usage_die "add-agent: 未知参数 --model" ;;'
assert s.count(old) == 1, 'retired model branch must match exactly once'
s = s.replace(old, new, 1)
open(p, 'w', encoding='utf-8').write(s)
MUT
  # 落地证明（P202）：两种 --model 拼法如今在同一退休分支，仍检查原分支消失、新分支出现与字节变化。
  if mr_flip_require "翻转①" "$s" scripts/lib/cmd-agents.sh \
       "--model|--model=*) team_err 'add-agent --model retired；使用 task category 和 config set-task-model'; return 2 ;;" \
       '--model|--model=*) team_usage_die "add-agent: 未知参数 --model" ;;' &&
     mr_flip_require "翻转① help" "$s" scripts/strings/commands.tsv \
       'add-agent <a> [--register] [--create]' \
       'add-agent <a> [--register] [--model <m>] [--create]'; then
    mr_flip_run "$s" walk
    if [ "$MR_FLIP_RC" != "0" ] && mr_flip_log_has 'add-agent --model'; then
      ok "翻转①：清单打印 --model 而解析器拒绝 → walk 红并点名 add-agent --model"
    else
      finding "翻转①没有兑现（rc=$MR_FLIP_RC）：$(mr_flip_evidence)"
    fi
  fi
  # ② 兄弟旗标：--fresh 是 dispatch 的，add-agent 不接受
  s="$(mr_scratch_tree flip-sibling)"
  sed -i 's/^cmd\tadd-agent\tseats\tadd-agent <a> \[--register\]/cmd\tadd-agent\tseats\tadd-agent <a> [--fresh]/' "$s/skills/teamsmith/scripts/strings/commands.tsv"
  if mr_flip_require "翻转②" "$s" scripts/strings/commands.tsv 'add-agent <a> [--register]' 'add-agent <a> [--fresh]'; then
    mr_flip_run "$s" walk
    if [ "$MR_FLIP_RC" != "0" ] && mr_flip_log_has 'add-agent --fresh'; then
      ok "翻转②：add-agent 行印上兄弟命令的 --fresh → walk 红并点名 add-agent --fresh"
    else
      finding "翻转②没有兑现（rc=$MR_FLIP_RC）：$(mr_flip_evidence)"
    fi
  fi
  # 落地判据自己的红侧（P202：判据不能是橡皮章）。两条都只做文件级检查，不跑嵌套 run：
  #   a) 陈旧模式：sed 的搜索端在文件里根本不存在 → 谁都没改 → 必须报「变异没落地」；
  #   b) 只插不删：新文本出现了、旧文本还在 → 判据的另一侧必须红（证明 gone 一侧承重）。
  s="$(mr_scratch_tree flip-stale-pattern)"
  sed -i 's/add-agent <a> \[--frosh\]/add-agent <a> [--fresh]/' "$s/skills/teamsmith/scripts/strings/commands.tsv"
  if mr_flip_landed "落地判据红侧 a" "$s" scripts/strings/commands.tsv 'add-agent <a> [--register]' 'add-agent <a> [--fresh]'; then
    finding "落地判据红侧 a：陈旧 sed 什么也没改，判据却放行了（判据是橡皮章）"
  else
    ok "落地判据红侧 a：陈旧 sed（搜索端不存在）→ 判据报「变异没落地」：$MR_FLIP_WHY"
  fi
  s="$(mr_scratch_tree flip-half-landed)"
  sed -i 's/add-agent <a> \[--register\]/add-agent <a> [--register] [--fresh]/' "$s/skills/teamsmith/scripts/strings/commands.tsv"
  if mr_flip_landed "落地判据红侧 b" "$s" scripts/strings/commands.tsv 'add-agent <a> [--register]' 'add-agent <a> [--fresh]'; then
    finding "落地判据红侧 b：旧文本还在（只插不删），判据却放行了"
  else
    ok "落地判据红侧 b：只插不删 → 判据报「变异没落地」：$MR_FLIP_WHY"
  fi
  # ③ 吞旗标：ps 不再拒绝未知参数（今天 version/meeting list 是实测的两种形状，已在 D6 修掉）
  s="$(mr_scratch_tree flip-swallow)"
  python3 - "$s/skills/teamsmith/scripts/lib/cmd-status.sh" <<'PY'
import sys, re
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
i = s.index('team_cmd_ps() {')
j = s.index('while [ $# -gt 0 ]; do', i)
k = s.index('case "$1" in', j)
ins = s.index('\n', k) + 1
s = s[:ins] + '      -*) shift ;;\n' + s[ins:]
open(p, 'w', encoding='utf-8').write(s)
PY
  # ps 在 help 里不打印旗标 —— 控制臂按设计只覆盖「打印旗标的路径」；这里把 ps 的用法行改印一个旗标，
  # 让这段翻转的能量落在「吞旗标必须红」上（形状与今天实测的 version/meeting list 同类）。
  python3 - "$s/skills/teamsmith/scripts/strings/commands.tsv" <<'MUT'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = 'cmd\tps\tobserve\tps\t-'
new = 'cmd\tps\tobserve\tps [--frobnicate-probe]\t--frobnicate-probe'
assert s.count(old) == 1, 'the ps row must match exactly once'
open(p, 'w', encoding='utf-8').write(s.replace(old, new, 1))
MUT
  if mr_flip_require "翻转③" "$s" scripts/lib/cmd-status.sh - '-*) shift ;;' \
     && mr_flip_require "翻转③" "$s" scripts/strings/commands.tsv "$(printf 'cmd\tps\tobserve\tps\t-')" "$(printf 'cmd\tps\tobserve\tps [--frobnicate-probe]')"; then
    mr_flip_run "$s" walk control
    if [ "$MR_FLIP_RC" != "0" ] && mr_flip_log_has '控制：ps'; then
      ok "翻转③：ps 吞掉未知旗标 → 控制臂红并点名 ps"
    else
      finding "翻转③没有兑现（rc=$MR_FLIP_RC）：$(mr_flip_evidence)"
    fi
  fi
  # ⑤ schema 注释点名不存在的命令
  s="$(mr_scratch_tree flip-schema-route)"
  sed -i 's/TEAM_GATES|apply|cmd||plain||-|||workflow/TEAM_GATES|apply|cmd||plain||-|team frob off||workflow/' "$s/skills/teamsmith/scripts/lib/cmd-config.sh"
  if mr_flip_require "翻转⑤" "$s" scripts/lib/cmd-config.sh 'TEAM_GATES|apply|cmd||plain||-|||workflow' 'TEAM_GATES|apply|cmd||plain||-|team frob off||workflow'; then
    mr_flip_run "$s" promises
    if [ "$MR_FLIP_RC" != "0" ] && mr_flip_log_has 'team frob' 'TEAM_GATES'; then
      ok "翻转⑤：TEAM_GATES 的注释点名 team frob → walk 红并点名 TEAM_GATES / team frob"
    else
      finding "翻转⑤没有兑现（rc=$MR_FLIP_RC）：$(mr_flip_evidence)"
    fi
  fi
  # ⑥ schema 注释点名命令但没有 promise 探针
  s="$(mr_scratch_tree flip-unprobed)"
  python3 - "$s/skills/teamsmith/scripts/lib/cmd-config.sh" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
anchor = "EOF\n}\n"
i = s.index(anchor)
row = "TEAM_ROUTES_UNPROBED|apply|text||plain||-|维护：team config set-agent-model <seat> <model>||workflow\n"
s = s[:i] + row + s[i:]
open(p, 'w', encoding='utf-8').write(s)
PY
  if mr_flip_require "翻转⑥" "$s" scripts/lib/cmd-config.sh - 'TEAM_ROUTES_UNPROBED|apply|text||plain||-|维护：team config set-agent-model <seat> <model>||workflow'; then
    mr_flip_run "$s" promises
    if [ "$MR_FLIP_RC" != "0" ] && mr_flip_log_has 'TEAM_ROUTES_UNPROBED' && ! mr_flip_log_has 'promise：TEAM_GATES'; then
      ok "翻转⑥：新键的注释点名命令却没有探针 → walk 红并只点名该键"
    else
      finding "翻转⑥没有兑现（rc=$MR_FLIP_RC）：$(mr_flip_evidence)"
    fi
  fi
  # ⑦ 承诺被破坏：注册命令 rc=0 但名册没变
  s="$(mr_scratch_tree flip-broken-promise)"
  python3 - "$s/skills/teamsmith/scripts/lib/cmd-config.sh" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
a = "\n  local why\n  if ! why=\"$(team_config_list_violation \"$new\")\"; then"
b = "\n  if [ \"$op\" = \"add\" ]; then return 0; fi   # flip: 注册命令报成功但不写\n  local why\n  if ! why=\"$(team_config_list_violation \"$new\")\"; then"
assert a in s, 'anchor not found'
s = s.replace(a, b, 1)
open(p, 'w', encoding='utf-8').write(s)
PY
  if mr_flip_require "翻转⑦" "$s" scripts/lib/cmd-config.sh - '# flip: 注册命令报成功但不写'; then
    mr_flip_run "$s" promises
    if [ "$MR_FLIP_RC" != "0" ] && mr_flip_log_has 'promise（TEAM_AGENTS）'; then
      ok "翻转⑦：注册报成功而名册没变 → promise 探针红并点名 TEAM_AGENTS（断言的是效果）"
    else
      finding "翻转⑦没有兑现（rc=$MR_FLIP_RC）：$(mr_flip_evidence)"
    fi
  fi
  # ⑧ 收尾断言本身必须能被证伪：让嵌套 run 的回收失效（TMP_ROOT_BREAK=noreap，tmp-root.sh 自带的
  #    自检旋钮）跑一次 walk —— 收尾扫描必须看得见那个残留（默认 KEEP 未设时，这就是那条断言的红侧）。
  #    刻意的残留落在私有 TMPDIR 里，随本夹具的根一起被回收，不进共享临时目录。
  s="$(mr_scratch_tree flip-tail-leak)"
  local lkdir="$tmp/flip-tail-leak-tmp"
  mkdir -p "$lkdir"
  #    变异（这个旋钮）的落地证明：helper 里**有**这个分支（在真树里数得着），且这次 run 真的没回收 ——
  #    私有 TMPDIR 里直接看得见一个 teamsmith-routes* 根。它与收尾扫描互为对照（后者走台账+find）：
  #    根在、扫描看不见 = 扫描瞎了；根不在 = 旋钮没生效。
  s="$(mr_scratch_tree flip-tail-leak)"
  local lkdir="$tmp/flip-tail-leak-tmp"
  mkdir -p "$lkdir"
  local knob left_fs
  knob="$(mr_flip_cnt "$skill/tests/lib/tmp-root.sh" '[ "${TMP_ROOT_BREAK:-}" = "noreap" ] && continue')"
  env -u TMUX -u TMUX_PANE TEAM_ROUTES_NESTED=1 TEAM_ROUTES_TREE="$s" TMPDIR="$lkdir" TMP_ROOT_BREAK=noreap \
    bash "$here/routes.sh" walk >"$tmp/flip-tail-leak.log" 2>&1 || true
  grep -a '^保留临时根：' "$tmp/flip-tail-leak.log" 2>/dev/null >>"$tmp/kept-roots.log" || true
  left_fs="$(find "$lkdir" -maxdepth 1 -name 'teamsmith-routes[.-]*' -type d 2>/dev/null | head -1)"
  if [ "${knob:-0}" -lt 1 ] || [ -z "$left_fs" ]; then
    finding "翻转⑧：变异没落地（夹具缺陷）—— helper 里的 noreap 分支 ${knob:-0} 处；私有 TMPDIR 里没留下根（旋钮没生效）"
  elif [ -n "$(mr_nested_leftovers "$lkdir")" ]; then
    ok "翻转⑧：嵌套 run 不回收 → 收尾扫描看得见残留（默认 KEEP 未设时判红）"
  else
    finding "翻转⑧没有兑现：嵌套 run 不回收（根还在：$left_fs），收尾扫描却没看见残留"
  fi
  # ⑨ P140：印了一条 family 表里没有条目的路线 → C1 目录对账必须红并点名它（沉默的路线不可接受）
  s="$(mr_scratch_tree flip-unclaimed-route)"
  python3 - "$s/skills/teamsmith/scripts/lib/cmd-agents.sh" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
anchor = 'team_df_err "  规则 1 没有 --force 逃生门'
assert anchor in s, 'anchor not found'
s = s.replace(anchor, 'team_df_err "  修法：team frob on（没有走查条目的路线）"\n  ' + anchor, 1)
open(p, 'w', encoding='utf-8').write(s)
PY
  if mr_flip_require "翻转⑨" "$s" scripts/lib/cmd-agents.sh - '修法：team frob on（没有走查条目的路线）'; then
    mr_flip_run "$s" refusals
    if [ "$MR_FLIP_RC" != "0" ] && mr_flip_log_has '没人认领' 'team frob'; then
      ok "翻转⑨：印了一条 family 表没有的路线 → C1 目录对账红并点名它"
    else
      finding "翻转⑨没有兑现（rc=$MR_FLIP_RC）：$(mr_flip_evidence)"
    fi
  fi
  # ⑩ P140：打印的修法修错了目标（switch 到别的任务）→ 逐族走查必须红并点名 family；Walk A/B 同树照旧绿
  s="$(mr_scratch_tree flip-mutated-fix)"
  python3 - "$s/skills/teamsmith/scripts/lib/cmd-agents.sh" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
# 只改**别的任务分支**那一支的两条路线（switch / switch -c），别动 detached 支的同形路线
anchor = 'team_df_dim "  （拒绝的理由：复验/交付记录会以工作树的分支为证据，不能张冠李戴）"'
assert anchor in s, 'reason anchor not found'
a = s.index(anchor)
start = s.rindex('  if git -C "$wt" show-ref --verify --quiet "refs/heads/$want"; then', 0, a)
block = s[start:a]
assert block.count('"$want"') >= 2, 'expected both route variants in the block'
s = s[:start] + block.replace('"$want"', '"task/T9-wrong"') + s[a:]
open(p, 'w', encoding='utf-8').write(s)
PY
  if mr_flip_require "翻转⑩" "$s" scripts/lib/cmd-agents.sh - 'task/T9-wrong'; then
    mr_flip_run "$s" refusals
    if [ "$MR_FLIP_RC" != "0" ] && mr_flip_log_has 'C2/branch-switch' '路线'; then
      ok "翻转⑩：打印的 switch 目标修错（task/T9-wrong）→ 逐族走查红并点名 branch-switch"
    else
      finding "翻转⑩没有兑现（rc=$MR_FLIP_RC）：$(mr_flip_evidence)"
    fi
    mr_flip_run "$s" walk control
    if [ "$MR_FLIP_RC" = "0" ]; then
      ok "翻转⑩对照：同一棵修坏的树上 Walk A/控制臂照旧绿（只红拒绝路线那一族）"
    else
      finding "翻转⑩对照：修坏的树上 Walk A/控制臂不该变红（rc=$MR_FLIP_RC）"
    fi
  fi
  # ⑫ 清单漏掉一个 CLI 仍然接受的命令 —— 与帮助面夹具的 coverage 红侧同形（那条更便宜），
  #    这里不重复跑一遍 Walk A。
  # 旧④/⑪/⑬的完整 walk 已由同一脚本的 pages 样本替代；非 FAST 到这里无条件执行一次。
  mr_flip_run "$tree" pages
  local page_name page_missing=""
  for page_name in '替代④' '替代⑪' '替代⑬'; do
    grep -aF $'\033[32m✓\033[0m '"$page_name" "$MR_FLIP_LOGF" >/dev/null || page_missing="$page_missing $page_name"
  done
  if [ "$MR_FLIP_RC" = "0" ] && [ -z "$page_missing" ]; then
    ok "页面替代样本：pages rc=0，替代④/⑪/⑬三条具名成功结果齐全"
  else
    finding "页面替代样本没有兑现（rc=$MR_FLIP_RC；缺少具名成功结果：${page_missing:-无}）：$(mr_flip_evidence)"
  fi
  # 收尾：flips 自己的 scratch 树与嵌套 run 的根都不留下。
  # TEAM_TMP_KEEP=1（门禁的 --keep 让子进程都继承它）是**刻意的保留**，不是泄漏 —— 与 smoke §40
  # 同口径：打一条可见说明，并把嵌套 run 打印的保留路径逐个列出（静默保留仍是缺陷）。
  # 本夹具自己的根也会被保留：助手在 EXIT 时打印它的路径。
  if [ "${TEAM_TMP_KEEP:-0}" = "1" ]; then
    ok "翻转收尾：本轮声明保留（TEAM_TMP_KEEP=1），不判泄漏"
    printf '  \033[2m·\033[0m 保留本夹具的根：%s（助手在 EXIT 时也会打印）\n' "$tmp"
    if [ -s "$tmp/kept-roots.log" ]; then
      sort -u "$tmp/kept-roots.log" | while IFS= read -r line; do
        printf '  \033[2m·\033[0m %s\n' "$line"
      done
    fi
  else
    local leftovers n
    leftovers="$(mr_nested_leftovers)"
    n="$(printf '%s\n' "$leftovers" | grep -c . || true)"
    if [ "${n:-0}" = "0" ]; then
      ok "翻转收尾：嵌套 run 的临时根都回收了"
    else
      finding "翻转收尾：留下 $n 个嵌套临时根：$(printf '%s' "$leftovers" | tr '\n' ' ')"
    fi
  fi
}

# ── 结果 ────────────────────────────────────────────────────────────────────────────────────────────
if want walk; then
  if mr_walk_a; then :; fi
fi
if want control; then
  if mr_control; then :; fi
fi
if want promises; then
  if mr_walk_b; then :; fi
fi
if want refusals; then
  if mr_refusals; then :; fi
fi
if want pages; then
  if mr_page_samples; then :; fi
fi
if want flips; then
  if [ "${TEAM_ROUTES_NESTED:-0}" = "1" ]; then
    skip "flips（嵌套 run：flips 自己在 scratch 树上跑 walk，不再往下递归）"
  elif [ "$FAST" = "1" ]; then
    skip "flips（FAST 模式：翻转要重跑 walk N 次，独立运行时跑；完整门禁会跑）"
  else
    mr_flips
  fi
fi

printf '\n\033[1m== 结果 ==\033[0m  ✓ %d  ✗ %d  SKIP %d\n' "$PASS" "$FIND" "$SKIP"
[ "$FIND" -eq 0 ] && exit 0
exit 1
