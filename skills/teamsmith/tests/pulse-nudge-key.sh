#!/usr/bin/env bash
# §59: shared action read, ordinary retry, and legacy count observers.
# Usage: pulse-nudge-key.sh [--keys|--transitions|--policy|--observers|--migration|--all]
# CLI modes use isolated Git projects and a private tmux shim, never a real model.
# Exact clock/guard outcomes belong to the sourced boundary, not the CLI tests.
set -uo pipefail
SELF_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(cd -P "$SELF_DIR/.." && pwd)"
. "$SELF_DIR/lib/tmp-root.sh"
case "${1:---all}" in
  --keys|--transitions|--policy|--observers|--migration|--all) MODE="${1:---all}"; MODE="${MODE#--}" ;;
  -h|--help) printf 'Usage: %s [--keys|--transitions|--policy|--observers|--migration|--all]\n' "$0"; exit 0 ;;
  *) printf 'Unknown mode: %s\n' "$1" >&2; exit 2 ;;
esac
[ "$#" -le 1 ] || exit 2
TMP="$(tmp_root_create pulse-nudge-key)" || exit 3
PK_PIDS=()
cleanup() {
  [ "$BASHPID" = "$$" ] || return 0
  local pid
  for pid in "${PK_PIDS[@]}"; do
    # These are our assigned fixture children; a child may already have exited.
    if kill -0 "$pid" 2>/dev/null; then kill "$pid"; fi
    wait "$pid" 2>/dev/null || : # Expected termination, not a gate result.
  done
  tmp_root_reap_all
}
trap cleanup EXIT
PASS=0 FAIL=0
ok() { PASS=$((PASS + 1)); printf '  ✓ %s\n' "$*"; }
bad() { FAIL=$((FAIL + 1)); printf '  ✗ %s\n' "$*"; }
eq() { if [ "$2" = "$3" ]; then ok "$1"; else bad "$1: expected [$3], got [$2]"; fi; }
has() { if grep -aFq -- "$2" "$3"; then ok "$1"; else bad "$1: missing [$2] in $3"; fi; }
not_has() { if grep -aFq -- "$2" "$3"; then bad "$1: unexpected [$2] in $3"; else ok "$1"; fi; }
lines() { if [ -f "$1" ]; then awk 'END {print NR+0}' "$1"; else printf '0\n'; fi; }
run() { local file="$1"; shift; "$@" >"$file" 2>&1 || { bad "rc=$? for $* (see $file)"; return 1; }; }

PK_PURE="$TMP/pure"; mkdir -p "$PK_PURE/state" "$PK_PURE/repo/docs/team"
export TEAM_ROOT="$PK_PURE/repo" TEAM_MAIN_ROOT="$PK_PURE/repo" TEAM_STATE_DIR="$PK_PURE/state" \
  TEAM_DOCS_ABS="$PK_PURE/repo/docs/team" TEAM_DOCS_DIR=docs/team TEAM_SESSION=p519-sourced \
  TEAM_PROJECT=pk TEAM_AGENTS='' TEAM_WORKTREES_DIR=.worktrees TEAM_CLI=team TEAM_PM_WINDOW=pm \
  TEAM_PM_INBOX=pm TEAM_PROTECTED_BRANCH=main TEAM_SKILL_DIR="$SKILL_DIR" TEAM_SCAN_CACHE=0 \
  TEAM_PULSE_NUDGE_GAP=3600 TEAM_PULSE_PENDING_BOARD=0 TEAM_NOTIFY_TMUX=0
unset TMUX TMUX_PANE
. "$SKILL_DIR/scripts/lib/common.sh"
for lib in "$SKILL_DIR"/scripts/lib/cmd-*.sh; do . "$lib"; done
pk_clean_env=(-u TEAM_ROOT -u TEAM_MAIN_ROOT -u TEAM_PROJECT -u TEAM_SESSION -u TEAM_STATE_DIR
  -u TEAM_DOCS_ABS -u TEAM_DOCS_DIR -u TEAM_SKILL_DIR -u TEAM_AGENTS -u TEAM_SCAN_CACHE -u TEAM_CLI
  -u TEAM_PM_WINDOW -u TEAM_PM_INBOX -u TEAM_PROTECTED_BRANCH -u TEAM_WORKTREES_DIR
  -u TEAM_PULSE_NUDGE_GAP -u TEAM_PULSE_PENDING_BOARD -u TEAM_NOTIFY_TMUX -u TEAM_MEETINGS_DIR
  -u TEAM_GATES -u TEAM_SMOKE_LOCK -u TEAM_TMUX_SOCKET -u TEAM_TMUX_BIN)

pk_nudges() { lines "$TEAM_STATE_DIR/nudges.log"; }
pk_reset() {
  rm -rf -- "$TEAM_STATE_DIR"; mkdir -p "$TEAM_STATE_DIR"
  : > "$PK_PURE/sends.log"
  PK_NOW=100000 PK_OUTCOME=queued PK_PRE='' PK_FACTS=P601 PK_STANDBY=false
}
pk_sourced() { # Only this boundary supplies a clock and guarded outcomes.
  team_pm_state() { printf 'running:fixture\n'; }
  team_pm_target() { printf 'p519-sourced:pm\n'; }
  team_pulse_running_identity() { printf 'fixture identity\n'; }
  team_authority_cli() { printf '%s\n' "$PK_STANDBY"; [ "$PK_STANDBY" != unreadable ]; }
  team_pulse_actions() {
    local id
    for id in $PK_FACTS; do team_pulse_fact A "$id" ready:task "$id: Assign the task. Source: team status $id."; done
  }
  team_send_guarded() {
    printf '%s\n' "$PK_OUTCOME/$PK_PRE" >> "$PK_PURE/sends.log"
    TEAM_SEND_OUTCOME="$PK_OUTCOME"; TEAM_SEND_PRE_HANDOFF="$PK_PRE"
    case "$PK_OUTCOME" in offline|unknown-failed|'') return 1 ;; esac
  }
  date() { if [ "$*" = +%s ]; then printf '%s\n' "$PK_NOW"; else command date "$@"; fi; }
}
pk_tick() { run "$PK_PURE/tick-$PK_NOW.log" team_pulse_nudge_running running:fixture; }

pk_mode_keys() (
  printf '\n== keys: retained attempt, not count order ==\n'
  pk_sourced; pk_reset
  PK_FACTS='P601 P602'; pk_tick
  eq 'one attempt for two new facts' "$(pk_nudges)/$(lines "$PK_PURE/sends.log")" '1/1'
  PK_NOW=120000; PK_FACTS='P602 P601'; pk_tick
  eq 'reorder and elapsed gap do not replay' "$(pk_nudges)" 1
  cp "$TEAM_STATE_DIR/watchdog.nudge" "$PK_PURE/intact"
  printf 'pulse-actions-v1\n' > "$TEAM_STATE_DIR/watchdog.nudge"
  PK_FACTS=P603; pk_tick
  has 'incomplete snapshot refuses send' 'Cannot read ordinary reminder state:' "$TEAM_STATE_DIR/watchdog.log"
  eq 'incomplete snapshot is not replaced or followed by a send' "$(lines "$TEAM_STATE_DIR/watchdog.nudge")/$(pk_nudges)" '1/1'
  cp "$PK_PURE/intact" "$TEAM_STATE_DIR/watchdog.nudge"
  PK_FACTS='P602 P603'; pk_tick
  has 'intact snapshot only allows the new fact' 'P603: Assign the task' "$PK_PURE/tick-$PK_NOW.log"
  not_has 'intact snapshot spares the earlier fact' 'P602: Assign the task' "$PK_PURE/tick-$PK_NOW.log"
  printf '%s %s\n' "$PASS" "$FAIL" > "$TMP/keys.count"
)

pk_retry_cases() {
  local arm outcome proof
  pk_sourced
  for arm in 'offline SHELL' 'offline NOPANE' 'offline -' 'unknown-failed -' 'queued -' 'held -' '- -'; do
    read -r outcome proof <<< "$arm"
    pk_reset; PK_OUTCOME="${outcome#-}" PK_PRE="${proof#-}"; pk_tick
    PK_NOW=100001; PK_FACTS='P601 P602'; PK_OUTCOME=queued PK_PRE=''; pk_tick
    eq "$arm: another fact is not held by this gap" "$(pk_nudges)" 2
    has "$arm: only the new fact is in that payload" 'P602: Assign the task' "$PK_PURE/tick-$PK_NOW.log"
    PK_FACTS=P601 PK_NOW=103599; pk_tick
    eq "$arm: no retry before the boundary" "$(pk_nudges)" 2
    PK_NOW=103600; pk_tick
    case "$proof" in
      SHELL|NOPANE) eq "$arm: exact before-handoff refusal retries at the boundary" "$(pk_nudges)" 3 ;;
      *) eq "$arm: generic, guarded or missing outcome does not retry" "$(pk_nudges)" 2 ;;
    esac
  done
  pk_reset; PK_STANDBY=unreadable; pk_tick
  eq 'failed Standby read spends no reservation or guarded call' "$(pk_nudges)/$(lines "$PK_PURE/sends.log")/$(lines "$TEAM_STATE_DIR/watchdog.nudge")" '0/0/0'
  has 'failed authority read is diagnosed' 'Cannot read Standby' "$TEAM_STATE_DIR/watchdog.log"
  PK_STANDBY=false; pk_tick
  eq 'still-current fact can notify when authority recovers' "$(pk_nudges)" 1
}

pk_cli_init() {
  O="$1" R="$1/repo" H="$1/home" S="$1/repo/.pi/team/state" SHIM="$1/shim" PK_SESSION="pk-${1##*/}-$$" PK_PM_PID=''
  mkdir -p "$R" "$H/.pi/agent" "$SHIM" "$O/meetings"
  ( cd "$R" && git init -q -b main && git config user.email pk@fixture && git config user.name pk &&
      printf '# Private patrol fixture\n' > README.md && git add README.md && git commit -qm init ) || return 1
  cat > "$SHIM/tmux" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$PK_TMUX_LOG"
case "$*" in
  *list-windows*) if [ -n "$PK_FIXTURE_PM" ]; then printf 'pm\n'; else printf 'dev\n'; fi ;;
  *has-session*) case "$*" in *"$PK_FIXTURE_SESSION"*) exit 0 ;; *) exit 1 ;; esac ;;
  *'#{socket_path}'*) printf '%s\n' "$PK_FIXTURE_SOCKET" ;;
  *list-panes*) if [ -n "$PK_FIXTURE_PM" ]; then printf '1 %s 0 pi\n' "$PK_FIXTURE_PM"; else exit 1; fi ;;
  *'#{pane_id}'*) [ -n "$PK_FIXTURE_PM" ] && printf '%%7\n' ;;
  *'#{pane_pid}'*) printf '%s\n' "$PK_FIXTURE_PM" ;;
  *'#{pane_current_command}'*) printf 'pi\n' ;;
  *'#{pane_width}'*) printf '120\n' ;;
  *capture-pane*) printf '%s\n' '────────────────────────────────────────────────────────────' ' fixture draft' ' fixture model  max' '────────────────────────────────────────────────────────────' ;;
  *send-keys*|*paste-buffer*) printf 'unexpected actual submit request\n' >&2; exit 1 ;;
  *) exit 1 ;;
esac
EOF
  chmod +x "$SHIM/tmux"
  run "$O/init.log" pk_cli init --session "$PK_SESSION" --agents 'dev verify' --vcs local --gates true --docs docs/team \
    --task-models 'routine=deepseek/deepseek-flash analysis=xai/grok-4.6 verify=kimi-coding/k3-256k' --pm-model 'deepseek/deepseek-flash' || return 1
  run "$O/paths.json" pk_cli paths || return 1
  if ! python3 - "$O/paths.json" "$R" "$PK_SESSION" <<'PY'
import json, os, sys
p = json.load(open(sys.argv[1]))
assert os.path.realpath(p['main_root']) == os.path.realpath(sys.argv[2])
assert p['session'] == sys.argv[3] and p['pm_window'] == 'pm'
assert os.path.realpath(p['docs']) == os.path.realpath(sys.argv[2] + '/docs/team')
PY
  then bad 'private project or PM identity did not resolve'; return 1; fi
  [ -f "$R/.pi/team/config.sh" ] && [ "$S" = "$R/.pi/team/state" ] && [ -x "$SHIM/tmux" ] || return 1
  local socket
  socket="$(pk_in "$R" tmux display-message -p -t "$PK_SESSION:pm" '#{socket_path}')" || return 1
  [ "$socket" = "$O/private-shim.socket" ] || return 1
  mkdir -p "$S"
}
pk_in() {
  local cwd="$1"; shift
  ( cd "$cwd" && env "${pk_clean_env[@]}" "PATH=$SHIM:$PATH" "HOME=$H" "TEAM_PI_AGENT_DIR=$H/.pi/agent" \
    "TEAM_MEETINGS_DIR=$O/meetings" "PK_TMUX_LOG=$O/tmux.log" "PK_FIXTURE_PM=$PK_PM_PID" \
    "PK_FIXTURE_SESSION=$PK_SESSION" "PK_FIXTURE_SOCKET=$O/private-shim.socket" "$@" )
}
pk_cli() { pk_in "$R" bash "$SKILL_DIR/scripts/team" "$@"; }
pk_start_pm() {
  ( cd "$R" && exec sleep 600 ) & PK_PM_PID=$!; PK_PIDS+=("$PK_PM_PID")
  printf '%s\n' "$PK_PM_PID" > "$S/pm.pid"
  run "$O/pm-state.log" pk_cli pulse status || return 1
  if grep -aqE -- "PM[[:space:]]+在运行（$PK_PM_PID([^0-9]|$)" "$O/pm-state.log"; then ok 'fixture PM identity is running before patrol'; else bad "fixture PM is not running: $O/pm-state.log"; return 1; fi
}
pk_ready_cli() {
  pk_in "$R" env TEAM_PULSE_PENDING_BOARD=1 bash "$SKILL_DIR/scripts/team" "$@"
}
pk_brief() { # <ID> <seat> <phase> <change> <branch> <deps>
  mkdir -p "$R/docs/team/tasks"
  printf -- '---\nid: %s\nagent: %s\nphase: %s\nchange: %s\nbranch: %s\ndeps: %s\n---\n' "$@" > "$R/docs/team/tasks/$1-fixture.md"
}
pk_real_review() {
  local name="$1" oid="$2" verdict_file="$R/docs/team/reviews/P514.md"
  git -C "$R" worktree add -qd "$O/checkout-$name" "$oid" || { bad 'could not prepare clean reviewed checkout'; return 1; }
  run "$O/review-$name.log" pk_in "$R/.worktrees/verify" env "TEAM_SMOKE_LOCK=$O/private-review.lock" \
    "TEAM_GATES=bash $O/gate.sh" "PK_EXPECTED=$oid" bash "$SKILL_DIR/scripts/team" review P514 --dir "$O/checkout-$name" --branch "$oid" || return 1
  has "$name: native clean PASS bound to assessed HEAD" "HEAD: \`${oid:0:9}\` · 判定: **PASS**" "$verdict_file"
  has "$name: native executor is the non-author" '实际执行者：`verify`' "$verdict_file"
  has "$name: focused command actually ran for exact SHA" "checked $oid" "$R/docs/team/reviews/P514-verify.log"
  cp "$verdict_file" "$O/result-$name.md" && cp "$R/docs/team/reviews/P514-verify.log" "$O/output-$name.log"
}
pk_verifier_report() {
  local name="$1" oid="$2" dir="$R/.worktrees/verify"
  mkdir -p "$dir/docs/team/reports" &&
    printf '# V208 · Independent fixture run\n\nChecked %s.\n' "$oid" > "$dir/docs/team/reports/V208-verify.md" &&
    git -C "$dir" add docs/team/reports/V208-verify.md && git -C "$dir" commit -qm "Report $name"
}

pk_transition_job() {
  local audience="$1" now worker pid pgid start vtip i job="$S/bg/check.job"
  now="$(command date -u +%FT%TZ)"
  (
    cd "$audience" || exit 1
    printf 'fixture-v208 %s\n' "$BASHPID" > "$S/dispatch-verify.spawn"
    sleep 600 & child=$!
    trap 'kill "$child"; exit 1' TERM
    printf '%s\n' "$child" > "$O/worker-child"
    wait "$child" || : # Fixture ends the child before writing its designated exit status.
    printf 'fixture-v208 7\n' > "$S/dispatch-verify.exit"
  ) & worker=$!; PK_PIDS+=("$worker")
  for i in $(seq 1 50); do [ ! -s "$O/worker-child" ] || break; sleep 0.02; done
  read -r pid < "$O/worker-child" || return 1
  PK_PIDS+=("$pid")
  read -r pgid < <(ps -o pgid= -p "$pid") || return 1
  start="$(team_bg_start_of "$pid")" || return 1
  mkdir -p "$S/bg" || return 1
  # Same checkout from an earlier task. It must not be read as a current live
  # job or a current unresolved result. Retain it alongside the current run.
  printf 'id=old-check\npid=%s\npgid=%s\nstart=%s\nsession_cwd=%s\ncwd=%s\n' \
    "$pid" "$pgid" "$start" "$audience" "$audience" > "$S/bg/old-check.job"
  printf '2025-01-01T00:00:00.000Z start id=old-check pid=%s\n2025-01-01T00:00:01.000Z wait id=old-check outcome=harvested waited_s=0.0\n' "$pid" > "$S/bg.log"
  printf '%s start id=check pid=%s\n' "$(command date -u +%FT%T.%3NZ)" "$pid" >> "$S/bg.log"
  printf 'id=check\npid=%s\npgid=%s\nstart=%s\nsession_cwd=%s\ncwd=%s\nlog=%s\ncmd=fixture check\n' \
    "$pid" "$pgid" "$start" "$audience" "$audience" "$S/bg/check.log" > "$job"
  printf 'fixture result\n' > "$S/bg/check.log"
  printf 'assignment_version=1\ntask=V208\ntaskfile=%s\ncategory=verify\nbranch=task/V208-fixture\nworktree=%s\nwindow=verify\nseat=verify\nmodel=kimi-coding/k3-256k\nselected_via=policy\nlaunch_via=policy\nsid=fixture-v208\nlaunch_nonce=fixture-v208\nstarted=%s\nmode=fresh\nsid_bytes=0\n' \
    "$R/docs/team/tasks/V208-fixture.md" "$audience" "$now" > "$S/verify.env"
  vtip="$(git -C "$audience" rev-parse HEAD)" || return 1
  printf '%s [auto·suspended] agent:verify · V208 · branch=task/V208-fixture · uncommitted=0 · awaiting=check · unpushed=0 · task=V208 tip=%s\n' \
    "$(command date -u +%FT%T.%3NZ)" "${vtip:0:12}" > "$O/owned-line"
  run "$O/owned-line.log" pk_cli __inbox-write --agent verify --from-file "$O/owned-line" || return 1
  run "$O/digest-live-job.log" pk_cli digest || return 1
  has 'live job remains with the current launch' 'V208: Background job is still running with its owner' "$O/digest-live-job.log"
  not_has 'old job at the same checkout is not a source for V208' 'old-check.job' "$O/digest-live-job.log"
  run "$O/tick-live-job.log" pk_cli watch --once || return 1
  eq 'live job is not an ordinary attempt' "$(lines "$S/nudges.log")" 1
  kill "$pid" || return 1
  wait "$worker" || return 1
  unset "PK_PIDS[$((${#PK_PIDS[@]} - 1))]" "PK_PIDS[$((${#PK_PIDS[@]} - 2))]"
  run "$O/digest-gone-job.log" pk_cli digest || return 1
  not_has 'vanished process without completion does not offer recovery' 'Check the completed background result and recover it if needed' "$O/digest-gone-job.log"
  printf '%s wake count=1 ids=check\n' "$(command date -u +%FT%T.%3NZ)" >> "$S/bg.log"
  run "$O/digest-ended-job.log" pk_cli digest || return 1
  has 'the completed and unharvested result has an actionable PM step' 'V208: Check the completed background result and recover it if needed' "$O/digest-ended-job.log"
  has 'recovery links the existing result log' "$S/bg/check.log" "$O/digest-ended-job.log"
  run "$O/tick-ended-job.log" pk_cli watch --once || return 1
  has 'the undelivered recovery fact is offered once' 'V208: Check the completed background result and recover it if needed' "$O/tick-ended-job.log"
  eq 'one new attempt for the proven ownerless result' "$(lines "$S/nudges.log")" 2
  printf '%s wait id=check outcome=harvested waited_s=0.0\n' "$(command date -u +%FT%T.%3NZ)" >> "$S/bg.log"
  run "$O/tick-interrupted.log" pk_cli watch --once || return 1
  has 'the dedicated path owns this interruption' 'nonce:fixture-v208' "$S/deaths.log"
  eq 'the dedicated interruption is never repeated by ordinary patrol' "$(lines "$S/nudges.log")" 2
  run "$O/digest-interrupted.log" pk_cli digest || return 1
  has 'the same launch exit is actionable after the job stop is resolved' 'V208: The worker stopped before a report was committed. Decide how to continue.' "$O/digest-interrupted.log"
  not_has 'a harvested result is not recoverable again' 'Check the completed background result and recover it if needed' "$O/digest-interrupted.log"
  rm -- "$S/verify.env" || return 1
  run "$O/ack-verify.log" pk_cli inbox verify --ack
}

pk_mode_transitions() {
  printf '\n== transitions: native same-count result replacement ==\n'
  pk_cli_init "$TMP/transitions" || { bad 'transition CLI setup failed'; return 1; }
  local a b vtip count_a audience board author
  board="$R/docs/team/BOARD.md" author="$R/.worktrees/dev"
  pk_brief P514 dev opsx-apply patrol-fixture task/P514-fixture P513,V207 || return 1
  pk_brief V208 verify opsx-verify patrol-fixture task/V208-fixture P513,V207 || return 1
  printf '| ID | Task | Agent | Branch | Deps | Status |\n|---|---|---|---|---|---|\n| P514 | Reviewed fixture | dev | - | P513,V207 | review |\n| V208 | Verify fixture | verify | - | P513,V207 | wip |\n' > "$board"
  cat > "$O/gate.sh" <<'EOF'
#!/usr/bin/env bash
set -eu
test "$(git rev-parse HEAD)" = "$PK_EXPECTED"
grep -Ex '[AB]' product.txt
printf 'checked %s\n' "$PK_EXPECTED"
EOF
  git -C "$R" worktree add -qb task/P514-fixture "$author" &&
    git -C "$R" worktree add -qb task/V208-fixture "$R/.worktrees/verify" || { bad 'author/non-author worktrees missing'; return 1; }
  mkdir -p "$author/docs/team/reports"
  printf 'A\n' > "$author/product.txt"; printf '# P514 · candidate A\n' > "$author/docs/team/reports/P514-dev.md"
  git -C "$author" add product.txt docs/team/reports/P514-dev.md && git -C "$author" commit -qm 'Candidate A' || { bad 'cannot record candidate A'; return 1; }
  a="$(git -C "$author" rev-parse HEAD)" || return 1
  pk_real_review A "$a" || return 1
  pk_start_pm || return 1
  run "$O/counts-A.json" pk_cli __panel-data --block pending || return 1
  count_a="$(< "$O/counts-A.json")"
  if pk_json "$O/counts-A.json" 'p["total"] == 0'; then ok 'review A starts with zero old pending counts'; else bad 'review A is not the zero-count control'; fi
  run "$O/tick-A.log" pk_cli watch --once || return 1
  has 'new native result A identified even with zero old count' "Review result PASS at $a" "$O/tick-A.log"
  eq 'result A created one attempt' "$(lines "$S/nudges.log")" 1

  printf 'B\n' > "$author/product.txt"; printf '# P514 · candidate B\n' > "$author/docs/team/reports/P514-dev.md"
  git -C "$author" add product.txt docs/team/reports/P514-dev.md && git -C "$author" commit -qm 'Candidate B, not handed back' || { bad 'cannot record candidate B'; return 1; }
  b="$(git -C "$author" rev-parse HEAD)" || return 1
  printf '%s [auto] agent:dev · P514 · branch=task/P514-fixture · uncommitted=0 · task=P514 tip=%s :: fixture ordinary turn\n' \
    "$(command date -u +%FT%TZ)" "${b:0:12}" > "$O/ordinary-turn"
  run "$O/ordinary-turn.log" pk_cli __inbox-write --agent dev --from-file "$O/ordinary-turn" || return 1
  run "$O/digest-unhanded.log" pk_cli digest || return 1
  has 'changed B is visible with its report and last assessed A' "Branch changed to $b; last reviewed at $a. Sources: docs/team/reports/P514-dev.md" "$O/digest-unhanded.log"
  run "$O/tick-unhanded.log" pk_cli watch --once || return 1
  eq 'changed B plus clean ordinary turn, no B handoff or result: no notice' "$(lines "$S/nudges.log")" 1
  audience="$R/.worktrees/verify"
  pk_transition_job "$audience" || return 1

  pk_verifier_report A "$a" || return 1
  # The completed A verifier task is not another pending report for the B count control.
  TEAM_BOARD_DONE_FORCE=1 TEAM_BOARD_DONE_REASON='Private fixture: A finished' \
    run "$O/verify-A-done.log" pk_cli board set V208 done || return 1
  vtip="$(git -C "$audience" rev-parse HEAD)" || return 1
  pk_real_review B "$b" || return 1
  run "$O/ack-originals.log" pk_cli inbox --ack || return 1
  run "$O/counts-B-read.json" pk_cli __panel-data --block pending || return 1
  eq 'native A/B leave the same old count snapshot after reading the originals' "$(< "$O/counts-B-read.json")" "$count_a"
  # A source failure must not give permission to assign another task, nor
  # hide a credible native review result from an independent source.
  mv -- "$S/bg" "$O/bg-backup" && printf 'unavailable\n' > "$S/bg" || return 1
  run "$O/tick-B.log" pk_cli watch --once || return 1
  has 'same-count B result is the new work inside the gap, despite a job source failure' "Review result PASS at $b. Check the review result." "$O/tick-B.log"
  not_has 'B notice does not replay A' "$a" "$O/tick-B.log"
  not_has 'assessed SHA is not the verifier tip' "$vtip" "$O/tick-B.log"
  not_has 'A report does not turn B result into a handoff' 'handoff' "$O/tick-B.log"
  not_has 'B notice is not an assignment or stage decision' 'Assign the task' "$O/tick-B.log"
  rm -- "$S/bg" && mv -- "$O/bg-backup" "$S/bg" || return 1
  eq 'review A, ownerless result and review B each generated one attempt' "$(lines "$S/nudges.log")" 3

  pk_verifier_report B "$b" || return 1
  printf '\nReport correction only.\n' >> "$author/docs/team/reports/P514-dev.md"
  git -C "$author" add docs/team/reports/P514-dev.md && git -C "$author" commit -qm 'Report wording only' || return 1
  run "$O/tick-report-only.log" pk_cli watch --once || return 1
  eq 'verifier report and author report-only edit do not create another result' "$(lines "$S/nudges.log")" 3
  { head -2 "$board"; tail -n +3 "$board" | tac; } > "$O/board-reordered"; mv "$O/board-reordered" "$board" || return 1
  run "$O/tick-reordered.log" pk_cli watch --once || return 1
  eq 'stable reorder adds no attempt' "$(lines "$S/nudges.log")" 3
  has 'review attempt is retained while the task remains open' $'P514\treview:' "$S/watchdog.nudge"
  run "$O/drop.log" pk_cli board set P514 dropped || return 1
  printf '%s [manual] agent:dev · task=P514 · tip=%s :: late cleanup receipt\n' "$(command date -u +%FT%TZ)" "$b" >> "$R/docs/team/inbox/pm.md"
  run "$O/tick-closed.log" pk_cli watch --once || return 1
  not_has 'closing retires the old review attempt' $'P514\treview:' "$S/watchdog.nudge"
  not_has 'closing the verifier task retires its job attempt' $'V208\tjob:' "$S/watchdog.nudge"
  eq 'removal and late closed-task receipt add no attempt' "$(lines "$S/nudges.log")" 3
  # Preserve real CLI verdicts; these next assertions exercise only the sourced boundary.
  ( pk_retry_cases; printf '%s %s\n' "$PASS" "$FAIL" > "$TMP/retry.count" ) || return 1
  read -r PASS FAIL < "$TMP/retry.count"
}

pk_mode_policy() (
  printf '\n== policy: legacy normal/fast count and pending-board behavior ==\n'
  local R="$TMP/policy" board want counts fast
  TEAM_STATE_DIR="$R/state" TEAM_MAIN_ROOT="$R/repo" TEAM_ROOT="$R/repo" TEAM_DOCS_ABS="$R/repo/docs/team" TEAM_AGENTS=dev
  TEAM_MEETINGS_DIR="$R/meetings"
  mkdir -p "$TEAM_STATE_DIR" "$TEAM_DOCS_ABS"/{inbox,reports,reviews,tasks} "$TEAM_MEETINGS_DIR/m"/{transcript,read}
  cat > "$TEAM_DOCS_ABS/BOARD.md" <<'EOF'
| ID | Task | Agent | Branch | Deps | Status |
|---|---|---|---|---|---|
| P901 | todo row | dev | - | - | todo |
| P902 | wip row | dev | - | - | wip |
| P903 | review row | dev | - | - | review |
| P904 | blocked row | dev | - | - | blocked |
EOF
  printf 'One unread\n' > "$TEAM_DOCS_ABS/inbox/pm.md"
  printf '# P905 · fixture report\n' > "$TEAM_DOCS_ABS/reports/P905-dev.md"
  printf '# P905 · fixture brief\n' > "$TEAM_DOCS_ABS/tasks/P905-fixture.md"
  printf 'task=P906\n' > "$TEAM_STATE_DIR/dev.env"
  printf 'PARTICIPANTS=pk\nSTATUS=open\nOPENED_EPOCH=%s\nTTL_HOURS=72\n' "$(date +%s)" > "$TEAM_MEETINGS_DIR/m/state.env"
  printf 'fixture own turn\n' > "$TEAM_MEETINGS_DIR/m/transcript/0001_pk_info.md"
  printf 'fixture peer turn\n' > "$TEAM_MEETINGS_DIR/m/transcript/0002_peer_info.md"
  # Counts are real; this boundary declares that the test seat is not running.
  team_agent_live() { return 1; }
  for board in 0 1; do
    want="1 1 $board $board $board 1 1 2"
    counts="$(TEAM_PULSE_PENDING_BOARD="$board" team_pending_counts)"
    fast="$(TEAM_PULSE_PENDING_BOARD="$board" team_panel_pending_counts_fast)"
    eq "board=$board: canonical count values" "$counts" "$want"
    eq "board=$board: fast count values" "$fast" "$counts"
  done
  printf '%s %s\n' "$PASS" "$FAIL" > "$TMP/policy.count"
)

pk_mode_migration() (
  printf '\n== migration: old counts do not establish a current attempt ==\n'
  pk_sourced; pk_reset
  printf '99900 pending:v1:inbox\n' > "$TEAM_STATE_DIR/watchdog.nudge"
  pk_tick; has 'current fact can notify despite old count stamp' 'P601: Assign the task' "$PK_PURE/tick-$PK_NOW.log"
  PK_NOW=100100; pk_tick; eq 'known same-fact attempt is remembered' "$(pk_nudges)" 1
  pk_reset; printf '99900 31270149\n' > "$TEAM_STATE_DIR/watchdog.nudge"
  PK_FACTS=''; pk_tick; eq 'legacy traffic alone creates no attempt' "$(pk_nudges)" 0
  PK_FACTS=P602; PK_OUTCOME=offline PK_PRE=NOPANE TEAM_PULSE_NUDGE_GAP=1200; pk_tick
  PK_NOW=101199; pk_tick; eq 'configured safe retry gap not reached' "$(pk_nudges)" 1
  PK_NOW=101200; pk_tick; eq 'configured safe retry gap reached' "$(pk_nudges)" 2
  eq 'new gap wins over the alias' "$(TEAM_PULSE_NUDGE_GAP=1200 TEAM_WATCH_NUDGE_GAP=600 team_pulse_var NUDGE_GAP 900)" 1200
  eq 'empty new value uses alias' "$(TEAM_PULSE_NUDGE_GAP= TEAM_WATCH_NUDGE_GAP=600 team_pulse_var NUDGE_GAP 900)" 600
  eq 'no override uses default' "$(unset TEAM_PULSE_NUDGE_GAP TEAM_WATCH_NUDGE_GAP; team_pulse_var NUDGE_GAP 900)" 900
  printf '%s %s\n' "$PASS" "$FAIL" > "$TMP/migration.count"
)

pk_observer_state() {
  ( cd "$R" && find docs/team .pi/team -printf '%y %p %T@\n' | LC_ALL=C sort &&
    find docs/team .pi/team -type f -exec sha256sum {} + | LC_ALL=C sort )
}
pk_observer_unchanged() {
  local tag="$1"
  pk_observer_state > "$O/$tag.after" || return 1
  if diff -u "$O/$tag.before" "$O/$tag.after"; then
    ok "$tag: reads leave board, notices and state unchanged"
  else
    bad "$tag: observer changed the fixture"
  fi
}
pk_json() {
  python3 - "$1" "$2" <<'PY'
import json, sys
obj = json.load(open(sys.argv[1]))
p = obj.get('panel', obj)
sys.exit(not eval(sys.argv[2]))
PY
}
pk_observer_pending() { # <tag> <board flag> <cached|direct> <inbox> <todo> <blocked> <total> <text> [reports]
  local tag="$1" pending="$2" path="$3" inbox="$4" todo="$5" blocked="$6" total="$7" expected="$8" reports="${9:-0}"
  local -a scan=()
  if [ "$path" = direct ]; then scan=(TEAM_SCAN_CACHE=0); fi
  pk_observer_state > "$O/$tag.before" || return 1
  run "$O/$tag.digest" pk_in "$R" env "TEAM_PULSE_PENDING_BOARD=$pending" "${scan[@]}" bash "$SKILL_DIR/scripts/team" digest &&
    run "$O/$tag.json" pk_in "$R" env "TEAM_PULSE_PENDING_BOARD=$pending" "${scan[@]}" bash "$SKILL_DIR/scripts/team" __panel-data --block pending || return 1
  pk_observer_unchanged "$tag" || return 1
  eq "$tag: digest pending text ($path, board=$pending, rc=0)" "$(grep -F '待办计数' "$O/$tag.digest")" \
    "  待办计数         ${expected:-0}"
  if pk_json "$O/$tag.json" "tuple(p[k] for k in ('inbox', 'reports', 'todo', 'wip', 'review', 'blocked', 'stopped', 'meetings', 'total')) == ($inbox, $reports, $todo, 0, 0, $blocked, 0, 0, $total) and p['text'] == '$expected'"; then
    ok "$tag: panel pending counts and text ($path, board=$pending, rc=0)"
  else
    bad "$tag: unexpected panel pending fields: $O/$tag.json"
  fi
}
pk_mode_observers() {
  printf '\n== observers: current counts, original mail, partial source failure ==\n'
  pk_cli_init "$TMP/observers" || { bad 'observer CLI setup failed'; return 1; }
  local i back board="$R/docs/team/BOARD.md" path tag before_nudges before_diagnostics
  local p914='| P914 | todo | dev | task/P914-observer | P912 | Other action |'
  for i in $(seq 1 40); do
    printf '2026-01-01T00:00:%02dZ RAM 可用 %sMB ｜ 磁盘 swap 空闲 31306MB，zram 用 50%%/物理 6145MB ｜ 估算可再加 5 个 agent\n' "$i" "$((4000 + i))" >> "$S/capacity.log"
  done
  mkdir -p "$R/docs/team/"{tasks,reports,reviews,inbox} "$S/outbox" || return 1
  printf '2026-01-01T00:00:00Z [manual] agent:dev · Original observer mail\n' > "$R/docs/team/inbox/pm.md"
  for i in P910 P911; do
    pk_brief "$i" dev - - - - || return 1
    printf '# %s · fixture report\n' "$i" > "$R/docs/team/reports/$i-dev.md"
    run "$O/add-$i.log" pk_cli board add "$i" "Observer $i" dev - && run "$O/set-$i.log" pk_cli board set "$i" review || return 1
  done
  run "$O/add-blocked.log" pk_cli board add P912 'Observer blocked' dev - && run "$O/set-blocked.log" pk_cli board set P912 blocked || return 1
  for i in 001 002 003; do printf 'kind: notify\ntarget: pm\n---\nqueue %s\n' "$i" > "$S/outbox/$(command date +%s%3N)-$i-pm.msg"; done
  run "$O/band.json" pk_cli monitor --json --no-activity && run "$O/band.txt" pk_cli monitor --print --no-activity || return 1
  if pk_json "$O/band.json" 'p["pm"]["state"] == "absent" and (p["pending"]["inbox"], p["pending"]["reports"], p["pending"]["blocked"], p["pending"]["total"]) == (1, 2, 1, 4) and p["outbox"]["queued"] == 3 and p["capacity"]["ram_avail_mb"] == 4040 and len(p["capacity"]["spark"]) >= 2'; then
    ok 'band retains original count, capacity and absent-PM fields'; else bad "unexpected baseline band: $O/band.json"; fi
  has 'band prints deferred-delivery count' '延后投递 3' "$O/band.txt"
  not_has 'band does not print zram' 'zram' "$O/band.txt"

  for i in P910 P911 P912; do run "$O/drop-$i.log" pk_cli board set "$i" dropped || return 1; done
  pk_brief P913 dev - - - - || return 1
  run "$O/add-action.log" pk_cli board add P913 'Observer action' dev - || return 1
  pk_start_pm || return 1
  printf 'unavailable\n' > "$S/bg"
  run "$O/digest-unavailable-jobs.log" pk_ready_cli digest && run "$O/tick-unavailable-jobs.log" pk_ready_cli watch --once || return 1
  has 'unreadable job source is named' 'Cannot read background jobs:' "$O/digest-unavailable-jobs.log"
  not_has 'missing job proof does not permit assignment advice' 'P913: Prerequisites are complete' "$O/digest-unavailable-jobs.log"
  eq 'missing job proof spends no assignment attempt' "$(lines "$S/nudges.log")" 0
  rm -- "$S/bg" || return 1
  run "$O/tick-action.log" pk_ready_cli watch --once || return 1
  has 'first tick creates the ordinary notice' '[pulse] New work for the PM' "$O/tick-action.log"
  has 'first tick names the action instead of original mail' 'P913: Prerequisites are complete' "$O/tick-action.log"
  not_has 'ordinary payload does not include original mail' 'Original observer mail' "$O/tick-action.log"
  back="$(< "$S/watchdog.nudge")"
  printf 'Second line\nThird line\nFourth line\n' >> "$R/docs/team/inbox/pm.md"
  run "$O/tick-count.log" pk_ready_cli watch --once || return 1
  eq '4 unread lines do not create another action attempt' "$(lines "$S/nudges.log")" 1
  eq 'count-only tick does not change reminder bytes' "$(< "$S/watchdog.nudge")" "$back"
  pk_observer_state > "$O/original-observers.before" || return 1
  run "$O/digest.log" pk_ready_cli digest && run "$O/detail.log" pk_cli status P913 &&
    run "$O/pending.json" pk_cli __panel-data --block pending && run "$O/monitor.json" pk_cli monitor --json --no-activity &&
    run "$O/monitor.txt" pk_cli monitor --print --no-activity || return 1
  pk_observer_unchanged original-observers || return 1
  has 'digest still lists the already attempted actionable task' 'P913: Prerequisites are complete' "$O/digest.log"
  # The existing inbox preview is three lines: verify separation against the original source as well.
  has 'digest shows unread originals in the notification section' 'Fourth line' "$O/digest.log"
  has 'task details are reached through the real status reader' 'P913' "$O/detail.log"
  if pk_json "$O/pending.json" 'p["inbox"] == p["total"] == 4 and "未读通知 4" in p["text"]' &&
     pk_json "$O/monitor.json" 'p["pending"]["inbox"] == p["pending"]["total"] == 4'; then ok 'observers expose the current four counts'; else bad 'pending counts are not fresh'; fi
  has 'print also shows four unread' '未读通知 4' "$O/monitor.txt"

  # Keep the dropped report IDs so the existing report readers still exclude them.
  pk_brief P912 dev - - - - || return 1
  cat > "$board" <<'EOF' || return 1
| 编号 | 状态 | Agent | 分支 | 依赖 | 任务
| --- | --- | --- | --- | --- | --- |
| P910 | dropped | dev | - | - | Observer P910 |
| P911 | dropped | dev | - | - | Observer P911 |
| P912 | blocked | dev | - | - | Observer blocked |
| P913 | todo | dev | - | - | Observer action |

| Record | Phase | Owner | Ref | Notes | Item |
| --- | --- | --- | --- | --- | --- |
| P915 | todo | verify | - | - | Unrelated record |
EOF
  pk_observer_pending chinese 1 cached 4 1 1 8 '未读通知 4 · 待复验 2 · todo 1 · blocked 1 · 需 PM 处理' 2 || return 1
  has 'reordered Chinese heading still permits P913 assignment' '- P913: Prerequisites are complete. Assign the task.' "$O/chinese.digest"
  not_has 'reordered Chinese heading excludes P915 from current actions' 'P915:' "$O/chinese.digest"

  # Restore the trailing pipe for the shared old/new input and legacy [5] reader.
  sed -i '1s/编号/ID/;1s/$/ |/' "$board" || return 1
  for path in cached direct; do
    tag="id-$path-on"
    pk_observer_pending "$tag" 1 "$path" 4 1 1 6 '未读通知 4 · todo 1 · blocked 1 · 需 PM 处理' || return 1
    has "$tag: real todo is assignable" '- P913: Prerequisites are complete. Assign the task.' "$O/$tag.digest"
    not_has "$tag: external row supplies no action or diagnostic" 'P915:' "$O/$tag.digest"
    tag="id-$path-off"
    pk_observer_pending "$tag" 0 "$path" 4 0 1 5 '未读通知 4 · blocked 1 · 需 PM 处理' || return 1
    not_has "$tag: disabled todo is not assignable" 'P913: Prerequisites are complete' "$O/$tag.digest"
    not_has "$tag: external row supplies no action or diagnostic" 'P915:' "$O/$tag.digest"
  done
  sed -i 's/^| P912 | blocked /| P912 | dropped /' "$board" || return 1
  run "$O/ack.log" pk_cli inbox --ack && pk_observer_state > "$O/acknowledged.before" &&
    run "$O/zero.log" pk_ready_cli digest || return 1
  pk_observer_unchanged acknowledged || return 1
  eq 'after acknowledging mail, one todo contributes to the count' "$(grep -F '待办计数' "$O/zero.log")" '  待办计数         todo 1'
  has 'digest still lists P913 separately from the count' '- P913: Prerequisites are complete. Assign the task.' "$O/zero.log"
  not_has 'after acknowledging mail, the external row is still not a task' 'P915:' "$O/zero.log"
  not_has 'the count line does not predict ordinary notices' 'pulse 不会打扰 PM' "$O/zero.log"

  # Make just the previously-read brief source unavailable. The same loader,
  # project, board and PM still work; a second brief proves an unrelated action.
  mv "$R/docs/team/tasks/P913-fixture.md" "$O/P913-original.md" || return 1
  mkdir "$R/docs/team/tasks/P913-fixture.md" || return 1
  pk_brief P914 dev - - task/P914-observer P912 || return 1
  cat > "$board" <<EOF || return 1
| Record | Phase | Owner | Ref | Notes | Item |
| --- | --- | --- | --- | --- | --- |
| P914 | blocked | verify | other-branch | P915 | External same-ID row |
| P915 | todo | verify | - | - | Unrelated record |

| ID | 状态 | Agent | 分支 | 依赖 | 任务 |
| --- | --- | --- | --- | --- | --- |
| P910 | dropped | dev | - | - | Observer P910 |
| P911 | dropped | dev | - | - | Observer P911 |
| P912 | closed | dev | - | - | Observer blocked |
| P913 | todo | dev | - | - | Observer action |
$p914
EOF
  cp "$board" "$O/board-single.md" && pk_observer_state > "$O/single-task.before" &&
    run "$O/digest-failed-source.log" pk_ready_cli digest || return 1
  pk_observer_unchanged single-task || return 1
  eq 'reports and external rows do not inflate true todo counts' "$(grep -F '待办计数' "$O/digest-failed-source.log")" '  待办计数         todo 2'
  has 'same-ID external row cannot hide the real P914 assignment' '- P914: Prerequisites are complete. Assign the task.' "$O/digest-failed-source.log"
  awk -v row="$p914" '{ print; if ($0 == row) print }' "$O/board-single.md" > "$board" || return 1
  pk_observer_state > "$O/duplicate-task.before" && run "$O/digest-duplicate-task.log" pk_ready_cli digest || return 1
  pk_observer_unchanged duplicate-task || return 1
  eq 'two rows inside the task table both count' "$(grep -F '待办计数' "$O/digest-duplicate-task.log")" '  待办计数         todo 3'
  has 'in-table duplicate keeps its diagnostic' 'P914: More than one task row' "$O/digest-duplicate-task.log"
  not_has 'in-table duplicate cannot be assigned' 'P914: Prerequisites are complete' "$O/digest-duplicate-task.log"

  cp "$O/board-single.md" "$board" || return 1
  before_nudges="$(lines "$S/nudges.log")"; before_diagnostics="$(lines "$S/watchdog.log")"
  run "$O/tick-failed-source.log" pk_ready_cli watch --once || return 1
  tail -n "+$((before_nudges + 1))" "$S/nudges.log" > "$O/p914-nudge.log" &&
    tail -n "+$((before_diagnostics + 1))" "$S/watchdog.log" > "$O/p914-watchdog.log" || return 1
  has 'source diagnostic from live digest reader' 'P913: Cannot identify one readable task brief' "$O/digest-failed-source.log"
  has 'source diagnostic from this patrol tick' 'P913: Cannot identify one readable task brief' "$O/p914-watchdog.log"
  for i in digest-failed-source p914-watchdog; do
    not_has "$i: unrelated row supplies no diagnostic" 'P915:' "$O/$i.log"
    eq "$i: same-ID external row supplies no duplicate or field diagnostic" \
      "$(awk '/P914:/ && !/P914: Prerequisites are complete[.] Assign the task[.]/ { print }' "$O/$i.log")" ''
  done
  eq 'this tick records exactly one new ordinary attempt' "$(lines "$O/p914-nudge.log")" 1
  has 'that record names only P914 and its source' '[pulse] New work for the PM | - P914: Prerequisites are complete. Assign the task. Source: team status P914. | Details: team digest' "$O/p914-nudge.log"
  has 'patrol emits the ordinary notice body' '[pulse] New work for the PM' "$O/tick-failed-source.log"
  eq 'the notice body names only P914' "$(awk '/^\[pulse\] New work for the PM$/ { notice=1; next } /^Details:/ { notice=0 } notice { print }' "$O/tick-failed-source.log")" \
    '- P914: Prerequisites are complete. Assign the task. Source: team status P914.'
  rmdir "$R/docs/team/tasks/P913-fixture.md" && mv "$O/P913-original.md" "$R/docs/team/tasks/P913-fixture.md" || return 1
  run "$O/tick-recovered-source.log" pk_ready_cli watch --once || return 1
  eq 'recovered source does not replay old attempt' "$(lines "$S/nudges.log")" 2
  sed -i 's/^| P913 | todo /| P913 | dropped /' "$board" || return 1
  # Keep the earlier nonempty-queue checks, then read with no queue at all.
  mv -T -- "$S/outbox" "$O/outbox-before-withdrawn" || return 1
  if [ -e "$S/outbox" ] || [ -L "$S/outbox" ]; then
    bad 'withdrawal digest requires the fixture outbox to be absent'; return 1
  fi
  pk_observer_state > "$O/withdrawn.before" && run "$O/digest-withdrawn.log" pk_ready_cli digest || return 1
  pk_observer_unchanged withdrawn || return 1
  eq 'withdrawal has no read failure or assignment; the board counts and lists only P914' "$(awk '
    /P913: (Cannot identify|Prerequisites are complete)/ { print; next }
    /^\[5\] 任务板$/ { board=1; next }
    /^\[/ { board=0 }
    board && NF { print }' "$O/digest-withdrawn.log")" \
    "$(printf '%s\n' '  todo=1 wip=0 review=0 blocked=0 done=0' "  $p914")"

  cp "$board" "$O/board-withdrawn.md" || return 1
  # Without their dropped rows, P910/P911 still have briefs and reports. The old
  # report reader counts both again; only the four board counts must be zero here.
  cat > "$board" <<'EOF' || return 1
| ID | Task | Owner | Ref | Notes | Phase |
| --- | --- | --- | --- | --- | --- |

| ID | Item | Owner | Ref | Notes | Status |
| --- | --- | --- | --- | --- | --- |
| P915 | Unrelated record | verify | - | - | todo |
EOF
  pk_observer_pending split-header 1 cached 0 0 0 2 '待复验 2' 2 || return 1
  has 'split headings cannot establish a task table' 'Cannot read task rows' "$O/split-header.digest"
  printf '| ID | 任务 | Agent | Branch | Deps | Status |\n| --- | --- | --- | --- | --- | --- |\n' > "$board" || return 1
  pk_observer_pending empty-table 1 cached 0 0 0 2 '待复验 2' 2 || return 1
  rm -- "$board" || return 1
  pk_observer_pending missing-board 1 cached 0 0 0 2 '待复验 2' 2 || return 1
  for i in split-header empty-table missing-board; do
    not_has "$i: no task can be assigned" 'Assign the task.' "$O/$i.digest"
  done
  for i in empty-table missing-board; do
    not_has "$i: not reported as an unreadable source" 'Cannot read task rows' "$O/$i.digest"
  done
  cp "$O/board-withdrawn.md" "$board" || return 1
  if [ ! -e "$S/outbox" ] && [ ! -L "$S/outbox" ]; then
    ok 'withdrawal and source observers leave the outbox absent'; else bad 'observer created the absent outbox'; fi
  run "$O/standby-on.log" pk_cli standby on --reason 'waiting for the user' && run "$O/standby.json" pk_cli monitor --json --no-activity || return 1
  if pk_json "$O/standby.json" 'p["standby"]["on"] is True and p["standby"]["reason"] == "waiting for the user"'; then ok 'band reflects original Standby reason'; else bad 'Standby flag or reason missing'; fi
  run "$O/standby-off.log" pk_cli standby off
}

for mode in keys transitions policy migration observers; do
  [ "$MODE" = all ] || [ "$MODE" = "$mode" ] || continue
  if "pk_mode_$mode"; then
    case "$mode" in keys|policy|migration)
      if [ ! -f "$TMP/$mode.count" ] || ! read -r PASS FAIL < "$TMP/$mode.count"; then
        bad "$mode stopped before its final assertions"
      fi ;;
    esac
  else
    bad "$mode did not complete"
  fi
done
printf '\n== §59 results == ✓%s ✗%s\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
