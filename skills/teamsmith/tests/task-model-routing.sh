#!/usr/bin/env bash
# P228: isolated policy/identity front door. Recording agents prove argv/state, not providers.
set -uo pipefail
here="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$here/lib/tmp-root.sh"
source "$here/lib/model-policy.sh"
source "$here/lib/model-routing-boundary.sh"
source "$here/lib/model-routing-expansion.sh"
source "$here/lib/model-routing-roles.sh"
source "$here/lib/tmux-iso.sh"
TREE="${TEAM_ROUTING_TREE:-$(cd "$here/../../.." && pwd)}"
EVIDENCE="${TEAM_ROUTING_EVIDENCE:-}"
SELECT='policy,machine,init,config,upgrade,dispatch,resume,transaction,limits,preview,sid-readers,pm,heal,adopt,updatecheck,boundary'
while [ $# -gt 0 ]; do
  case "$1" in --select) SELECT="${2:?}"; shift 2 ;; --flip) SELECT=flip; shift ;; *) printf 'unknown option: %s\n' "$1"; exit 2 ;; esac
 done
for group in ${SELECT//,/ }; do
  case "$group" in policy|machine|config|upgrade|dispatch|resume|transaction|limits|preview|sid-readers|pm|boundary|init|heal|adopt|updatecheck|parameters|argv-worker|argv-pm|flip) ;; *) printf 'unknown group: %s\n' "$group"; exit 2 ;; esac
 done
while IFS='=' read -r k _; do case "$k" in TEAM_*) unset "$k" 2>/dev/null || true ;; esac; done < <(env)
TMP="$(tmp_root_create task-model-routing)" || exit 3
# Never inherit the shared runtime shim; a private wrapper must exec a real binary, not itself.
IFS=: read -r -a path_parts <<< "$PATH"; clean_path=''
for part in "${path_parts[@]}"; do case "$part" in */scripts/shim) ;; *) clean_path="${clean_path:+$clean_path:}$part" ;; esac; done
export PATH="$clean_path"
unset TMUX TMUX_PANE
export HOME="$TMP/home"; mkdir -p "$HOME"
PASS=0 FAIL=0; LIVE_SOCKET=''
cleanup() {
  [ "${BASHPID:-$$}" = "$$" ] || return 0
  if [ -n "$LIVE_SOCKET" ] && tmux_iso_guard_soft routing cleanup --tmpdir "$TMUX_TMPDIR" --sock-name "$LIVE_SOCKET" --own-root "$TMP" --own-root "$TMUX_TMPDIR"; then
    tmux -L "$LIVE_SOCKET" kill-server 2>/dev/null || true
  fi
  if [ -n "$EVIDENCE" ]; then
    mkdir -p "$EVIDENCE"
    cp -a "$TMP" "$EVIDENCE/$(basename "$TMP")" || printf 'evidence export failed: %s\n' "$EVIDENCE" >&2
    printf 'evidence: %s/%s\n' "$EVIDENCE" "$(basename "$TMP")"
  fi
  tmp_root_reap_all
}
trap cleanup EXIT
has() { case ",$SELECT," in *",$1,"*) return 0 ;; esac; return 1; }
check() { local name="$1"; shift; if "$@"; then PASS=$((PASS+1)); printf 'PASS %s\n' "$name"; else FAIL=$((FAIL+1)); printf 'FAIL %s\n' "$name"; fi; }
setup_fail() { printf 'FAIL setup: %s\n' "$*" >&2; exit 3; }
eq() { [ "$1" = "$2" ]; }
contains() { [[ "$1" == *"$2"* ]]; }
sha() { if [ -f "$1" ]; then sha256sum "$1" | cut -d' ' -f1; else printf absent; fi; }
CLI="$TREE/skills/teamsmith/scripts/team"
SKILL="$TREE/skills/teamsmith"
REPO="$TMP/repo"; STATE="$REPO/.pi/team/state"; CONFIG="$REPO/.pi/team/config.sh"
if has parameters; then
  [ "$SELECT" = parameters ] || { printf 'parameters cannot combine with full groups: %s\n' "$SELECT"; exit 2; }
  source "$SKILL/scripts/lib/common.sh" || exit 3
  routing_parameter_probes
  printf '\nRESULT pass=%s fail=%s selected=%s\n' "$PASS" "$FAIL" "$SELECT"
  [ "$FAIL" = 0 ]; exit $?
fi
if has argv-worker || has argv-pm; then
  for group in ${SELECT//,/ }; do
    case "$group" in argv-worker|argv-pm) ;; *) printf 'argv samples cannot combine with full groups: %s\n' "$group"; exit 2 ;; esac
  done
  routing_argv_setup || { printf 'ERROR argv-setup failed\n'; exit 3; }
  if has argv-worker; then routing_worker_argv_probe; fi
  if has argv-pm; then routing_pm_argv_probes; fi
  printf '\nRESULT pass=%s fail=%s selected=%s\n' "$PASS" "$FAIL" "$SELECT"
  [ "$FAIL" = 0 ]; exit $?
fi
mkdir -p "$REPO/.pi/team" "$REPO/docs/team/tasks" "$REPO/docs/team/threads" || setup_fail "routing 仓库目录建不出"
git -C "$REPO" init -q -b main || setup_fail "routing 仓库 git init 失败"
git -C "$REPO" config user.name fixture || setup_fail "routing git user.name 失败"
git -C "$REPO" config user.email fixture@example.invalid || setup_fail "routing git user.email 失败"
printf '# fixture\n' > "$REPO/README.md" || setup_fail "routing README 写不出"
git -C "$REPO" add README.md || setup_fail "routing README git add 失败"
git -C "$REPO" commit -qm fixture || setup_fail "routing 初始提交失败"
cat > "$REPO/.pi/team/config.sh" <<EOF || setup_fail "routing 配置写入失败"
TEAM_PROJECT='routing-fixture'
TEAM_SESSION='routing-fixture'
TEAM_PM_WINDOW='pm'
TEAM_DOCS_DIR='docs/team'
TEAM_AGENTS='dev verify'
TEAM_TASK_MODELS='routine=vendor/routine analysis=vendor/analysis verify=vendor/verify custom=vendor/custom'
TEAM_PM_MODEL='vendor/pm:high'
TEAM_WORKTREES_DIR='.worktrees'
TEAM_VCS='local'
TEAM_GATES='true'
TEAM_MIN_FREE_SWAP_MB=0
TEAM_MIN_TOTAL_MB=0
TEAM_MIN_AVAIL_MB=0
TEAM_TMP_MIN_FREE_MB=0
TEAM_TMP_MIN_FREE_INODES=0
TEAM_MODEL_LIMITS=''
TEAM_PI_BIN='$TMP/recording-pi'
EOF
[ "$(tail -n 1 "$REPO/.pi/team/config.sh")" = "TEAM_PI_BIN='$TMP/recording-pi'" ] || setup_fail "routing 配置末行缺少 TEAM_PI_BIN"
cat > "$TMP/recording-pi" <<EOF || setup_fail "recording-pi 写入失败"
#!/usr/bin/env bash
printf '%s\\n' "\$@" >> '$TMP/argv.log'
python3 -c 'import json,sys; open(sys.argv[1],"a").write(json.dumps(sys.argv[2:])+chr(10))' '$TMP/argv-jsonl' "\$@"
[ ! -f '$TMP/fail-launch' ] || exit 9
sleep 180
EOF
chmod +x "$TMP/recording-pi" || setup_fail "recording-pi chmod 失败"
[ -x "$TMP/recording-pi" ] || setup_fail "recording-pi 不可执行"
grep -qF "argv.log" "$TMP/recording-pi" || setup_fail "recording-pi 内容缺少记录路径"
effect_snapshot() {
  [ -n "$EVIDENCE" ] || return 0
  { printf '\n%s\n' "$1"; sha256sum "$REPO/.pi/team/config.sh" "$REPO/docs/team/BOARD.md" 2>/dev/null || true
    [ ! -d "$REPO/.pi/team/state" ] || find "$REPO/.pi/team/state" -maxdepth 1 -type f -print0 | sort -z | xargs -0 -r sha256sum
  } >> "$TMP/effect-hashes.log"
}
run() { local rc=0; effect_snapshot "before $*"; OUT="$(cd "$REPO" && timeout 300 bash "$CLI" "$@" 2>&1)" || rc=$?; RC="$rc"; printf 'command=%q ' "$@"; printf '\nrc=%s\n%s\n' "$RC" "$OUT"; effect_snapshot "after rc=$RC $*"; }
STATE="$REPO/.pi/team/state"; CONFIG="$REPO/.pi/team/config.sh"
# ── 每组自足：自己准备自己的前置（P238 坑 1）────────────────────────────────────────────
# 以前夹具的 state 目录只在 sid-readers / boundary 组的正文里被建出来，于是单独 `--select pm`
# 时发布记录（$STATE/pm-launch.env）写不进去、29 条断言连锁红（最早一条是 pm-partial-publication-record，
# 诊断 .pm-launch-test-nonce: No such file or directory）。跨组共享的前置一律在这里按**选中的组**
# 逐组准备，不靠兄弟组先跑过；准备失败时点名，而不是让下游断言各红一遍（缺前置不是静默跳过）。
# 现只有一处：state 目录是发布记录 / 审计 / 快照的落点，每个组都可能写它。
routing_group_setup() { # <组> → 0 = 就绪；1 = 前置准备失败（已点名）
  local g="$1"
  mkdir -p "$STATE" 2>/dev/null && return 0
  printf 'FAIL group-setup:%s 前置准备失败：建不出夹具 state 目录 %s\n' "$g" "$STATE"
  return 1
}
for _setup_group in ${SELECT//,/ }; do routing_group_setup "$_setup_group" || true; done
# Direct library fixtures are still isolated; never load real project state/config.
export TEAM_ROOT="$REPO" TEAM_MAIN_ROOT="$REPO" TEAM_STATE_DIR="$STATE" TEAM_CONFIG="$CONFIG" TEAM_CLI=team TEAM_SKILL_DIR="$SKILL" TEAM_DOCS_ABS="$REPO/docs/team" TEAM_DOCS_DIR=docs/team TEAM_SESSION=routing-fixture TEAM_PM_WINDOW=pm TEAM_AGENTS='dev verify' TEAM_WORKTREES_DIR=.worktrees TEAM_PI_AGENT_DIR="$HOME/.pi/agent"
source "$SKILL/scripts/lib/common.sh"
for lib in "$SKILL"/scripts/lib/cmd-*.sh; do source "$lib"; done
# 本脚本未开 set -e：:130 必须明确定位测试仓库并失败即停，不能靠预置 TEAM_MAIN_ROOT 掩盖跨库拒绝。
# 仅用命令前缀临时给本次 team_load_config 传 TEAM_CWD="$REPO"（函数返回自动还原原 TEAM_CWD），不改 $PWD，不影响其余用例与后续子进程定位。
TEAM_CWD="$REPO" team_load_config || setup_fail "夹具初始 team_load_config 失败（定位测试仓库 $REPO）"
[ "${TEAM_PM_MODEL:-}" = 'vendor/pm:high' ] || setup_fail "夹具配置模型未从配置真实载入（当前 TEAM_PM_MODEL=${TEAM_PM_MODEL:-<unset>}）"
check isolation-root eq "$TEAM_MAIN_ROOT" "$REPO"
check isolation-home contains "$HOME" "$TMP"
if has policy; then
  for map in '' 'routine=x/y analysis=x/z verify=x/v routine=a/b' 'routine=x/y analysis=x/z verify=' 'Routine=x/y analysis=x/z verify=x/v' 'routine=a//b analysis=x/z verify=x/v'; do
    rc=0; team_task_map_violation "$map" || rc=$?; check "policy-invalid:$map" eq "$rc" 1
  done
  check policy-minimum-analysis-verify team_task_map_violation 'analysis=provider/deep/id:high verify=provider/verify'
  check policy-custom-category team_task_map_violation 'custom=provider/name routine=p/r analysis=p/a verify=p/v'
  # F6（真缺陷）：analysis/verify 不是引擎必备类别 —— 合同写「Initial routine/analysis/verify are examples, not
  # mandatory engine categories」（memory-and-deps）与「Initial examples … do not close the engine vocabulary」
  # （dispatch delta）。旧实现无条件要求这两个名字，于是项目自定义词汇的整映射被拒。唯一非法的映射是空映射。
  check policy-custom-vocabulary-only team_task_map_violation 'maintenance=vendor/light'
  check policy-custom-vocabulary-partial team_task_map_violation 'routine=x/y analysis=x/z'
  check policy-drop-analysis-verify team_task_map_violation 'routine=vendor/routine maintenance=vendor/light'
  check policy-drop-routine-analysis team_task_map_violation 'verify=vendor/verify maintenance=vendor/light'
  check policy-custom-vocabulary-multi team_task_map_violation 'ops=vendor/light audit=vendor/audit:high release=vendor/release'
  before="$(sha "$CONFIG")"; run config set TEAM_DEFAULT_MODEL p/old --yes; check retired-key eq "$RC" 5
  run config set-agent-model dev p/old; check retired-command eq "$RC" 5
  run add-agent dev --model p/old; check retired-register-option eq "$RC" 2
  check retired-no-write eq "$(sha "$CONFIG")" "$before"
  run config set-task-model custom vendor/custom:high
  printf '| ID | 任务 | Agent | 分支 | 依赖 | 状态 |\n|---|---|---|---|---|---|\n' > "$REPO/docs/team/BOARD.md"
  run task G1 --title generated --slug generated --category custom --agent dev
  printf 'generator rc=%s\n%s\n' "$RC" "$OUT" > "$TMP/generator-result.log"
  check generated-mapped-category eq "$RC" 0
  check generated-category-header eq "$(grep -cx 'category: custom' "$REPO/docs/team/tasks/G1-generated.md" || true)" 1
  for fault in missing malformed unmapped; do
    case "$fault" in
      missing) run task G2 --title refused --slug refused ;;
      malformed) run task G2 --title refused --slug refused --category Bad/token ;;
      unmapped) run task G2 --title refused --slug refused --category unmapped ;;
    esac
    check "generation-refused:$fault" bash -c '[ "$1" != 0 ]' _ "$RC"
    check "generation-no-file:$fault" bash -c '! test -e "$1"' _ "$REPO/docs/team/tasks/G2-refused.md"
  done
fi
if has machine; then
  run config list --json
  check machine-json python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert "seats" not in d["models"] and "default" not in d["models"]; assert d["models"]["policy"]["pm"]=="vendor/pm:high"; assert all(x["diagnostic"] for x in d["models"]["assignments"]); assert all(not x["model"] for x in d["models"]["assignments"]); assert [k for k in d["keys"] if k["name"]=="TEAM_TASK_MODELS"][0]["group"]=="task-model"' "$OUT"
fi
if has config; then
  before="$(sha "$CONFIG")"; run config set-task-model custom openrouter/amazon/nova-lite:high --dry-run; check map-preview eq "$RC" 0; check map-preview-pure eq "$(sha "$CONFIG")" "$before"
  run config set-task-model custom openrouter/amazon/nova-lite:high; check map-upsert eq "$RC" 0
  run config set-task-model broken a//b; check map-invalid eq "$RC" 4
  fp="$(sha "$CONFIG")"; run config set-task-model custom p/one --fingerprint "$fp"; check map-cas-first eq "$RC" 0
  run config set-task-model custom p/two --fingerprint "$fp"; check map-cas-loser eq "$RC" 3
  fp="$(sha "$CONFIG")"
  (cd "$REPO" && bash "$CLI" config set-task-model race-a p/a --fingerprint "$fp" > "$TMP/race-a.log" 2>&1; printf '%s' "$?" > "$TMP/race-a.rc") & p1=$!
  (cd "$REPO" && bash "$CLI" config set-task-model race-b p/b --fingerprint "$fp" > "$TMP/race-b.log" 2>&1; printf '%s' "$?" > "$TMP/race-b.rc") & p2=$!
  wait "$p1" "$p2"
  check simultaneous-map-cas python3 -c 'import pathlib,sys; assert sorted(pathlib.Path(x).read_text() for x in sys.argv[1:])==["0","3"]' "$TMP/race-a.rc" "$TMP/race-b.rc"
  # F6：写侧整映射（不含 analysis/verify）+ 读侧同一份映射；空映射仍是一个真拒绝。
  map_fixture="$(team_config_file_value "$CONFIG" TEAM_TASK_MODELS)"
  run config set TEAM_TASK_MODELS 'maintenance=vendor/light ops=vendor/ops:high' --yes
  check map-custom-vocabulary-write eq "$RC" 0
  check map-custom-vocabulary-line eq "$(grep -c "^TEAM_TASK_MODELS='maintenance=vendor/light ops=vendor/ops:high'\$" "$CONFIG" || true)" 1
  run config list --json
  check map-custom-vocabulary-read python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert [c["category"] for c in d["models"]["policy"]["categories"]]==["maintenance","ops"], d["models"]["policy"]' "$OUT"
  run config set-task-model release vendor/release --yes
  check map-custom-vocabulary-upsert eq "$RC" 0
  check map-custom-vocabulary-upsert-line eq "$(grep -c "^TEAM_TASK_MODELS='maintenance=vendor/light ops=vendor/ops:high release=vendor/release'\$" "$CONFIG" || true)" 1
  run config set TEAM_TASK_MODELS '' --yes
  check map-empty-refused eq "$RC" 4
  run config set TEAM_TASK_MODELS "$map_fixture" --yes
  check map-fixture-restored eq "$RC" 0
  payload="literal\$(touch '$TMP/PWNED')"
  run config set TEAM_GATES "$payload" --yes
  check writer-literal-payload-accepted eq "$RC" 0
  run config list --json
  check writer-payload-does-not-expand bash -c '[ ! -e "$1" ]' _ "$TMP/PWNED"
  check writer-literal-roundtrip eq "$(bash --noprofile --norc -c 'source "$1"; printf "%s" "$TEAM_GATES"' _ "$CONFIG")" "$payload"
  run config set TEAM_GATES true --yes
fi
if has upgrade; then
  cp -p "$CONFIG" "$TMP/new-policy"
  printf "TEAM_DEFAULT_MODEL='' # retired note\nTEAM_AGENT_MODELS='dev=p/old'\n" >> "$CONFIG"
  before="$(sha "$CONFIG")"; audit="$(sha "$STATE/config.log")"
  run config upgrade-models --task-models 'routine=p/r analysis=p/a verify=p/v' --pm-model p/pm
  check upgrade-preview eq "$RC" 0; check upgrade-preview-config eq "$(sha "$CONFIG")" "$before"; check upgrade-preview-audit eq "$(sha "$STATE/config.log")" "$audit"
  run config upgrade-models --task-models 'analysis=p/a verify=p/v' --pm-model p/pm --yes
  check upgrade-commit eq "$RC" 0
  check upgrade-retired-removed bash -c '! grep -Eq "^TEAM_(DEFAULT_MODEL|AGENT_MODELS)=" "$1" && grep -q "retired note" "$1"' _ "$CONFIG"
  for shape in 'export TEAM_DEFAULT_MODEL="x/y"' 'TEAM_DEFAULT_MODEL=$(printf x/y)' 'TEAM_DEFAULT_MODEL="x/y"; echo nope' 'if true; then TEAM_DEFAULT_MODEL="x/y"; fi' 'TEAM_DEFAULT_MODEL="x/y"\nTEAM_DEFAULT_MODEL="x/z"' 'TEAM_DEFAULT_MODEL="x/y\nx/z"'; do
    cp -p "$TMP/new-policy" "$CONFIG"; printf '%b\n' "$shape" >> "$CONFIG"; before="$(sha "$CONFIG")"
    run config upgrade-models --task-models 'analysis=p/a verify=p/v' --pm-model p/pm --yes
    check "upgrade-refuse:$shape" eq "$RC" 5; check "upgrade-no-write:$shape" eq "$(sha "$CONFIG")" "$before"
  done
  cp -p "$TMP/new-policy" "$CONFIG"
  upgrade_fault() (
    kind="$1"
    printf "TEAM_DEFAULT_MODEL='p/old'\nTEAM_AGENT_MODELS='dev=p/old'\n" >> "$CONFIG"
    old="$(sha "$CONFIG")"; expected=6; result=write-error
    # Alias the trusted loaded function, not config data, so early field writes remain real.
    definition="$(declare -f team_config_set_in_file)"
    eval "${definition/team_config_set_in_file /p228_original_set_in_file }"
    case "$kind" in
      alloc) mktemp() { return 1; } ;;
      copy) cp() { return 1; } ;;
      render) team_config_set_in_file() { [ "$2" != TEAM_PM_MODEL ] || return 1; p228_original_set_in_file "$@"; } ;;
      syntax) bash() { [ "${1:-}" != -n ] || return 1; command bash "$@"; } ;;
      rename) mv() { return 1; } ;;
      late-cas)
        expected=3; result=conflict
        team_config_set_in_file() {
          p228_original_set_in_file "$@" || return
          [ "$2" != TEAM_PM_MODEL ] || printf '# retained concurrent writer\n' >> "$CONFIG"
        } ;;
      stale-cas) expected=3; result=conflict; printf '# retained concurrent writer\n' >> "$CONFIG" ;;
    esac
    rc=0
    team_config_upgrade_transaction "$CONFIG" 'analysis=p/a verify=p/v' p/pm 0 "$old" "p228-$kind" || rc=$?
    printf 'upgrade-fault=%s rc=%s expected=%s\n' "$kind" "$rc" "$expected"
    [ "$rc" = "$expected" ] || return 1
    case "$kind" in
      *cas) grep -q '^# retained concurrent writer$' "$CONFIG" && grep -q '^TEAM_DEFAULT_MODEL=' "$CONFIG" || return 1 ;;
      *) [ "$(sha "$CONFIG")" = "$old" ] || return 1 ;;
    esac
    [ "$(grep -c "result=$result actor=p228-$kind " "$STATE/config.log" || true)" = 1 ] || return 1
    [ "$(find "$(dirname "$CONFIG")" -maxdepth 1 -name '.model-upgrade.*' | wc -l)" = 0 ]
  )
  for fault in alloc copy render syntax rename stale-cas late-cas; do
    cp -p "$TMP/new-policy" "$CONFIG"
    check "upgrade-whole-file-fault:$fault" upgrade_fault "$fault"
  done
  cp -p "$TMP/new-policy" "$CONFIG"
  for fault in missing-map missing-pm invalid-pm invalid-map; do
    before="$(sha "$CONFIG")"
    case "$fault" in
      missing-map) run config upgrade-models --pm-model p/pm --yes ;;
      missing-pm) run config upgrade-models --task-models 'analysis=p/a' --yes ;;
      invalid-pm) run config upgrade-models --task-models 'analysis=p/a' --pm-model p//pm --yes ;;
      invalid-map) run config upgrade-models --task-models 'analysis=p/a analysis=p/b' --pm-model p/pm --yes ;;
    esac
    check "upgrade-input-refused:$fault" bash -c '[ "$1" != 0 ]' _ "$RC"
    check "upgrade-input-pure:$fault" eq "$(sha "$CONFIG")" "$before"
  done
  printf "TEAM_DEFAULT_MODEL='p/old'\nTEAM_AGENT_MODELS='dev=p/old'\nS1_UNRELATED_FINAL='keep # no newline'" >> "$CONFIG"
  run config upgrade-models --task-models 'analysis=p/a verify=p/v' --pm-model p/pm --yes
  check upgrade-no-final-newline-commit eq "$RC" 0
  check upgrade-no-final-newline-preserved python3 -c 'import pathlib,sys; b=pathlib.Path(sys.argv[1]).read_bytes(); assert b.endswith(b"S1_UNRELATED_FINAL=\x27keep # no newline\x27") and not b.endswith(b"\n")' "$CONFIG"
  cp -p "$TMP/new-policy" "$CONFIG"
  upgrade_audit_unwritable() (
    TEAM_STATE_DIR="$TMP/audit-unwritable"; mkdir -p "$TEAM_STATE_DIR/config.log"
    rc=0
    team_config_upgrade_transaction "$CONFIG" 'analysis=p/a verify=p/v' p/pm 0 '' p228-audit-unwritable > "$TMP/upgrade-audit-unwritable.log" 2>&1 || rc=$?
    [ "$rc" = 0 ] && bash -n "$CONFIG" &&
      grep -q 'TEAM_PM_MODEL=.*p/pm' "$CONFIG" && grep -Eqi 'audit|审计' "$TMP/upgrade-audit-unwritable.log"
  )
  check upgrade-audit-unwritable-honest-committed-result upgrade_audit_unwritable
  cp -p "$TMP/new-policy" "$CONFIG"
  upgrade_concurrent_readers() (
    printf "TEAM_DEFAULT_MODEL='p/old'\nTEAM_AGENT_MODELS='dev=p/old'\n" >> "$CONFIG"
    old="$(sha "$CONFIG")"; failed=0
    old_map="$(bash --noprofile --norc -c 'source "$1"; printf "%s" "$TEAM_TASK_MODELS"' _ "$CONFIG")"
    old_pm="$(bash --noprofile --norc -c 'source "$1"; printf "%s" "$TEAM_PM_MODEL"' _ "$CONFIG")"
    definition="$(declare -f team_config_set_in_file)"
    eval "${definition/team_config_set_in_file /p228_original_set_in_file }"
    team_config_set_in_file() {
      p228_original_set_in_file "$@" || return
      if [ "$2" = TEAM_TASK_MODELS ]; then
        touch "$TMP/upgrade-reader-ready"
        for ((j=0; j<400; j++)); do
          [ ! -f "$TMP/upgrade-reader-release" ] || return 0
          sleep .05
        done
        return 1
      fi
    }
    (team_with_lock "config:$CONFIG" team_config_upgrade_transaction "$CONFIG" 'analysis=p/a verify=p/v' p/pm 0 '' p228-readers > "$TMP/upgrade-readers-writer.log" 2>&1) & writer=$!
    for ((j=0; j<200; j++)); do [ ! -f "$TMP/upgrade-reader-ready" ] || break; sleep .05; done
    [ -f "$TMP/upgrade-reader-ready" ] || failed=1
    for ((j=0; j<10; j++)); do
      [ "$(sha "$CONFIG")" = "$old" ] && bash -n "$CONFIG" || failed=1
      bash --noprofile --norc -c 'source "$1"; [ "$TEAM_DEFAULT_MODEL" = p/old ] && [ "$TEAM_PM_MODEL" = "$3" ] && [ "$TEAM_TASK_MODELS" = "$2" ]' _ "$CONFIG" "$old_map" "$old_pm" || failed=1
    done
    touch "$TMP/upgrade-reader-release"
    wait "$writer" || failed=1
    bash --noprofile --norc -c 'source "$1"; [ "${TEAM_DEFAULT_MODEL+x}" != x ] && [ "${TEAM_AGENT_MODELS+x}" != x ] && [ "$TEAM_PM_MODEL" = p/pm ] && [ "$TEAM_TASK_MODELS" = "analysis=p/a verify=p/v" ]' _ "$CONFIG" || failed=1
    [ "$failed" = 0 ]
  )
  check upgrade-readers-wholly-old-before-rename-new-after upgrade_concurrent_readers
  cp -p "$TMP/new-policy" "$CONFIG"
  # F6：升级（现有的迁移/种子入口）也接受自定义词汇整映射，并把未交付的类别报给读侧
  printf "TEAM_DEFAULT_MODEL='p/old'\nTEAM_AGENT_MODELS='dev=p/old'\n" >> "$CONFIG"
  run config upgrade-models --task-models 'ops=vendor/ops audit=vendor/audit:high' --pm-model p/pm --yes
  check upgrade-custom-vocabulary eq "$RC" 0
  check upgrade-custom-vocabulary-line eq "$(grep -c "^TEAM_TASK_MODELS='ops=vendor/ops audit=vendor/audit:high'\$" "$CONFIG" || true)" 1
  run config list --json
  check upgrade-custom-vocabulary-read python3 -c 'import json,sys; d=json.loads(sys.argv[1]); assert [c["category"] for c in d["models"]["policy"]["categories"]]==["ops","audit"], d["models"]["policy"]' "$OUT"
  cp -p "$TMP/new-policy" "$CONFIG"
fi
brief() { cat > "$REPO/docs/team/tasks/$1-fixture.md" <<EOF
# $1 · fixture
agent: $2
phase: apply
category: ${3:-routine}
change: -
anchor: none (infra) — isolated recording fixture
branch: task/$1-fixture
## Scope
No real provider or project state.
EOF
}
brief T1 dev routine; brief T2 verify routine
mkdir -p "$REPO/.worktrees"
git -C "$REPO" worktree add -qb task/T1-fixture "$REPO/.worktrees/dev"
git -C "$REPO" worktree add -qb task/T2-fixture "$REPO/.worktrees/verify"
printf '| ID | 任务 | Agent | 分支 | 依赖 | 状态 |\n|---|---|---|---|---|---|\n| T1 | fixture | dev | task/T1-fixture | - | todo |\n| T2 | fixture | verify | task/T2-fixture | - | todo |\n' > "$REPO/docs/team/BOARD.md"
if has preview || has dispatch || has resume || has transaction || has limits || has boundary; then
  # Private socket bound shim; cleanup never reaches the shared server.
  LIVE_SOCKET="routing-${BASHPID}-${RANDOM}"
  # P309：socket 目录**不能**挂在本轮的临时根下 —— 临时根名带项目 ns（`/var/tmp/teamsmith-<ns>`）之后，
  # `<TMP>/tmux/tmux-<uid>/routing-…` 已经 129 字节 > AF_UNIX 的 107，隔离前置直接硬停（routing 组整组判不了）。
  # 基址要短：tmp_root_socket_dir 先试解析出的临时根、放不下就退 OS 默认临时目录。
  TMUX_TMPDIR="$(tmp_root_socket_dir routing "tmux-$(id -u)/routing-999999-99999")" \
    || TMUX_TMPDIR="$TMP/tmux"
  export TMUX_TMPDIR; mkdir -p "$TMUX_TMPDIR" "$TMP/bin"
  REAL_TMUX="$(type -P tmux)"
  printf '#!/usr/bin/env bash\nexec %q -L %q "$@"\n' "$REAL_TMUX" "$LIVE_SOCKET" > "$TMP/bin/tmux"; chmod +x "$TMP/bin/tmux"
  export PATH="$TMP/bin:$PATH"
  tmux_iso_require routing launch --tmpdir "$TMUX_TMPDIR" --sock-name "$LIVE_SOCKET" --own-root "$TMP" --own-root "$TMUX_TMPDIR"
  # P561：定义前移到选择分组之前——dispatch 分支经 routing_publication_probes（lib/model-routing-roles.sh）
  # 在旧定义之前调用本函数。P568：再移到私有终端建好并核验（上方 tmux_iso_require）之后、任何实际调用
  # 之前——静态 tmux lint 按文件顺序取隔离证据，定义若早于私有 TMUX_TMPDIR 赋值，这条 kill-window 就缺
  # 私有目录证据。需要本函数或同一私有终端的选中组（dispatch、resume、limits、transaction、boundary）
  # 都经过本条件块，块内定义在同一 shell 对后续块有效。2>/dev/null || true 原本就容忍目标窗口不存在——
  # 预期拒绝后的收尾（routing_refusal_observe 之后、roles.sh 的拒绝续跑用例）与未启动/已关窗的预清理
  # （limits 并发只有一席拿到窗口、transaction 开头清一次）都在此列。只改定义时序，不改调用、目标，也不新增吞错。
  stop_fixture_seat() { (cd "$REPO" && tmux kill-window -t "routing-fixture:$1") 2>/dev/null || true; }
  before="$(sha "$STATE/dev.env")"; board="$(sha "$REPO/docs/team/BOARD.md")"
  run dispatch dev T1 docs/team/tasks/T1-fixture.md --print
  check preview-success eq "$RC" 0; check preview-no-assignment eq "$(sha "$STATE/dev.env")" "$before"; check preview-no-board eq "$(sha "$REPO/docs/team/BOARD.md")" "$board"
  check preview-no-prompt bash -c '! test -f "$1/prompt-dev-T1.txt" && ! test -f "$1/dev.pending"' _ "$STATE"
  check preview-no-session bash -c '! tmux -L "$1" has-session 2>/dev/null' _ "$LIVE_SOCKET"
  cp -p "$REPO/docs/team/tasks/T1-fixture.md" "$TMP/legal-brief"
  for fault in missing blank duplicate malformed explore propose verify; do
    cp -p "$TMP/legal-brief" "$REPO/docs/team/tasks/T1-fixture.md"
    case "$fault" in
      missing) sed -i '/^category:/d' "$REPO/docs/team/tasks/T1-fixture.md" ;;
      blank) sed -i 's/^category:.*/category: /' "$REPO/docs/team/tasks/T1-fixture.md" ;;
      duplicate) printf 'category: analysis\n' >> "$REPO/docs/team/tasks/T1-fixture.md" ;;
      malformed) sed -i 's/^category:.*/category: Bad\/token/' "$REPO/docs/team/tasks/T1-fixture.md" ;;
      *) sed -i "s/^phase:.*/phase: $fault/" "$REPO/docs/team/tasks/T1-fixture.md" ;;
    esac
    run dispatch dev T1 docs/team/tasks/T1-fixture.md --model vendor/strong:high --force --print
    case "$fault" in explore|propose|verify) expected=0 ;; *) expected=1 ;; esac
    check "category-explicit-phase-independent:$fault" eq "$RC" "$expected"
    if [ "$expected" = 0 ]; then check "phase-does-not-infer-category:$fault" contains "$OUT" 'category=routine'; fi
    check "category-fault-record-pure:$fault" eq "$(sha "$STATE/dev.env")" "$before"
    check "category-fault-board-pure:$fault" eq "$(sha "$REPO/docs/team/BOARD.md")" "$board"
  done
  cp -p "$TMP/legal-brief" "$REPO/docs/team/tasks/T1-fixture.md"
  brief T2 verify unmapped
  run dispatch verify T2 docs/team/tasks/T2-fixture.md --model vendor/strong:high --force --print
  check new-unmapped-category-override-refused eq "$RC" 1
  check unmapped-override-no-board eq "$(sha "$REPO/docs/team/BOARD.md")" "$board"
  check unmapped-override-no-assignment bash -c '! test -f "$1/verify.env" && ! test -f "$1/prompt-verify-T2.md"' _ "$STATE"
  # F6：同一套守卫在**自定义词汇**下也成立 —— 新选择只要求「类别在当前映射里」，映射里没写的仍拒绝。
  # 任务/分支/工作树仍用本组的 T1 夹具（不碰工作树身份），只换类别。
  map_fixture="$(team_config_file_value "$CONFIG" TEAM_TASK_MODELS)"
  run config set TEAM_TASK_MODELS 'maintenance=vendor/light' --yes
  check new-selection-custom-map-ready eq "$RC" 0
  sed -i 's/^category:.*/category: maintenance/' "$REPO/docs/team/tasks/T1-fixture.md"
  run dispatch dev T1 docs/team/tasks/T1-fixture.md --print
  check new-selection-custom-vocabulary eq "$RC" 0
  check new-selection-custom-vocabulary-model contains "$OUT" 'model=vendor/light'
  sed -i 's/^category:.*/category: ops/' "$REPO/docs/team/tasks/T1-fixture.md"
  run dispatch dev T1 docs/team/tasks/T1-fixture.md --print
  check new-selection-custom-vocabulary-unmapped-refused eq "$RC" 1
  check new-selection-custom-vocabulary-unmapped-reason contains "$OUT" 'category 未映射：ops'
  check new-selection-custom-vocabulary-no-assignment bash -c '! test -f "$1/dev.pending" && ! test -f "$1/dev.env"' _ "$STATE"
  cp -p "$TMP/legal-brief" "$REPO/docs/team/tasks/T1-fixture.md"
  run config set TEAM_TASK_MODELS "$map_fixture" --yes
  check new-selection-custom-map-restored eq "$RC" 0
  brief T2 verify routine
  run dispatch dev T1 docs/team/tasks/T1-fixture.md --model vendor/strong:high --fresh
  check first-recorded-launch eq "$RC" 0
  check first-complete-record team_assignment_load dev
  SID_A="${TEAM_ASSIGN[sid]:-missing}"
  check argv-full-suffix grep -Fxq strong:high "$TMP/argv.log"
  if has resume; then
    tmux kill-window -t routing-fixture:dev
    cp -p "$STATE/dev.env" "$TMP/trusted-assignment"
    argv_before="$(sha "$TMP/argv.log")"
    for fault in missing malformed task_file category worktree branch; do
      cp -p "$TMP/trusted-assignment" "$STATE/dev.env"
      case "$fault" in
        missing) rm "$STATE/dev.env" ;;
        malformed) sed -i 's/^assignment_version=.*/assignment_version=broken/' "$STATE/dev.env" ;;
        task_file) sed -i "s|^taskfile=.*|taskfile=$REPO/docs/team/tasks/T2-fixture.md|" "$STATE/dev.env" ;;
        category) sed -i 's/^category=.*/category=analysis/' "$STATE/dev.env" ;;
        worktree) sed -i "s|^worktree=.*|worktree=$REPO/.worktrees/verify|" "$STATE/dev.env" ;;
        branch) sed -i 's|^branch=.*|branch=task/T2-fixture|' "$STATE/dev.env" ;;
      esac
      damaged="$(sha "$STATE/dev.env")"
      run resume --agent dev --dry-run
      check "untrusted-recovery-refused:$fault" eq "$RC" 1
      check "untrusted-recovery-record-pure:$fault" eq "$(sha "$STATE/dev.env")" "$damaged"
      check "untrusted-recovery-no-launch:$fault" eq "$(sha "$TMP/argv.log")" "$argv_before"
    done
    cp -p "$TMP/trusted-assignment" "$STATE/dev.env"
    run config set TEAM_TASK_MODELS 'analysis=vendor/new verify=vendor/verify' --yes
    run dispatch dev T1 docs/team/tasks/T1-fixture.md --print
    check deleted-routine-recovery eq "$RC" 0; check recovery-model contains "$OUT" 'vendor/strong:high'; check recovery-sid contains "$OUT" "$SID_A"
    run dispatch verify T2 docs/team/tasks/T2-fixture.md --model vendor/strong:high --print
    check new-unmapped-override-refused eq "$RC" 1
    run dispatch dev T1 docs/team/tasks/T1-fixture.md --model vendor/strong:low --print
    check suffix-change-requires-fresh eq "$RC" 1
    run dispatch dev T1 docs/team/tasks/T1-fixture.md --fresh --print
    check fresh-keeps-stored-model eq "$RC" 0; check fresh-model contains "$OUT" 'vendor/strong:high'
    tmux_iso_require routing stop-fixture --tmpdir "$TMUX_TMPDIR" --sock-name "$LIVE_SOCKET" --own-root "$TMP" --own-root "$TMUX_TMPDIR"
    (cd "$REPO" && tmux kill-window -t routing-fixture:dev)
    run resume --agent dev --dry-run
    check resume-stored-identity eq "$RC" 0; check resume-sid contains "$OUT" "$SID_A"
    run resume --agent dev
    check actual-resume-after-policy-removal eq "$RC" 0
    check actual-resume-argv-exact python3 -c 'import json,sys; a=json.loads(open(sys.argv[1]).readlines()[-1]); assert a[a.index("--provider")+1]=="vendor" and a[a.index("--model")+1]=="strong:high" and a[a.index("--session-id")+1]==sys.argv[2]' "$TMP/argv-jsonl" "$SID_A"
    run dispatch dev T1 docs/team/tasks/T1-fixture.md --fresh
    check actual-same-model-fresh-after-policy-removal eq "$RC" 0
    check actual-fresh-record team_assignment_load dev
    SID_FRESH="${TEAM_ASSIGN[sid]:-missing}"
    check actual-fresh-SID-different bash -c '[ "$1" != "$2" ]' _ "$SID_A" "$SID_FRESH"
    (cd "$REPO" && tmux kill-window -t routing-fixture:dev)
    run resume --agent dev
    check actual-resume-retains-fresh-identity eq "$RC" 0
    check actual-resume-fresh-argv-exact python3 -c 'import json,sys; a=json.loads(open(sys.argv[1]).readlines()[-1]); assert a[a.index("--provider")+1]=="vendor" and a[a.index("--model")+1]=="strong:high" and a[a.index("--session-id")+1]==sys.argv[2]' "$TMP/argv-jsonl" "$SID_FRESH"
    (cd "$REPO" && tmux kill-window -t routing-fixture:dev)
  fi
  if has dispatch; then routing_publication_probes; fi
fi
# Hook only the owned fixture shell; shipped files are never modified by these faults.
hooked() {
  (cd "$REPO" && timeout 300 bash --noprofile --norc -c '
    CMD=dispatch; ARGS=()
    source "$1/scripts/lib/common.sh"
    for lib in "$1"/scripts/lib/cmd-*.sh; do source "$lib"; done
    team_load_config || exit
    source "$2"
    shift 2; team_cmd_dispatch "$@"
  ' _ "$SKILL" "$TMP/hook.sh" "$@")
}
run_hook() { RC=0; effect_snapshot "before hook $*"; OUT="$(hooked "$@" 2>&1)" || RC=$?; printf 'hook rc=%s\n%s\n' "$RC" "$OUT"; effect_snapshot "after hook rc=$RC $*"; }
assignment_snapshot() { printf '%s:%s:%s' "$(sha "$STATE/dev.env")" "$(sha "$STATE/dev.pending")" "$(sha "$REPO/docs/team/BOARD.md")"; }
if has boundary; then
  routing_parameter_probes
  routing_template_probes
  routing_pm_template_probes
  routing_expansion_probes worker
  routing_expansion_probes pm
  routing_role_probes worker
  routing_role_probes pm
  routing_resume_role_probes
  routing_renderer_refusal_probes
fi
if has limits || has transaction; then
  run config set TEAM_TASK_MODELS 'routine=vendor/routine analysis=vendor/analysis verify=vendor/verify' --yes
  run dispatch dev T1 docs/team/tasks/T1-fixture.md --model vendor/strong:high --fresh
  check advanced-setup-recorded-launch eq "$RC" 0
fi
if has limits; then
  run config set TEAM_MODEL_LIMITS 'vendor/*=1' --yes
  snap="$(assignment_snapshot)"; argv_before="$(sha "$TMP/argv.log")"
  run dispatch verify T2 docs/team/tasks/T2-fixture.md --model vendor/strong:high --print
  check positive-full-model-cap eq "$RC" 1
  run dispatch verify T2 docs/team/tasks/T2-fixture.md --model vendor/different --print
  check wildcard-bucket-counts-actual-peer eq "$RC" 1
  check cap-refusal-keeps-assignment eq "$(assignment_snapshot)" "$snap"
  check cap-refusal-no-launch eq "$(sha "$TMP/argv.log")" "$argv_before"
  run config set TEAM_MODEL_LIMITS 'vendor/*=1 vendor/strong:low=1' --yes
  run dispatch verify T2 docs/team/tasks/T2-fixture.md --model vendor/strong:low --print
  check exact-suffix-bucket-independent eq "$RC" 0
  run config set TEAM_MODEL_LIMITS 'vendor/*=1 *=0' --yes
  run dispatch verify T2 docs/team/tasks/T2-fixture.md --model vendor/different --print
  check zero-wildcard-does-not-erase-positive-cap eq "$RC" 1
  cp "$STATE/dev.env" "$TMP/known-dev.env"
  python3 - "$STATE/dev.env" <<'PY'
import pathlib,sys
p=pathlib.Path(sys.argv[1]); p.write_text(''.join(x for x in p.read_text().splitlines(True) if not x.startswith('model=')))
PY
  run dispatch verify T2 docs/team/tasks/T2-fixture.md --model vendor/strong:high --force --print
  check unknown-live-peer-fail-closed-even-force eq "$RC" 1
  check unknown-live-peer-named contains "$OUT" 'unknown=dev'
  check unknown-live-peer-clear-route contains "$OUT" 'teardown --agent dev'
  snap="$(assignment_snapshot)"; argv_before="$(sha "$TMP/argv.log")"
  run dispatch verify T2 docs/team/tasks/T2-fixture.md --model vendor/strong:high --force
  check unknown-live-peer-real-launch-refused eq "$RC" 1
  check unknown-live-peer-real-record-preserved eq "$(assignment_snapshot)" "$snap"
  check unknown-live-peer-real-no-launch eq "$(sha "$TMP/argv.log")" "$argv_before"
  run config set TEAM_MODEL_LIMITS 'vendor/*=0' --yes
  run dispatch verify T2 docs/team/tasks/T2-fixture.md --model vendor/strong:high --print
  check unlimited-does-not-demand-peer-model eq "$RC" 0
  cp "$TMP/known-dev.env" "$STATE/dev.env"
  # P228/R6（OBS1）：模板没交付模型的活跃同伴（identity_via 里没有 model）同样是「完整已提交模型身份不存在」
  # —— 不得按记录里的选择计数，正/通配限额下都 fail-closed（同一车道，新的一格）。
  run config set TEAM_MODEL_LIMITS 'vendor/*=1' --yes
  sed -i 's/^identity_via=.*/identity_via=provider,session_id/' "$STATE/dev.env"
  run dispatch verify T2 docs/team/tasks/T2-fixture.md --model vendor/strong:high --force --print
  check undelivered-model-peer-fail-closed eq "$RC" 1
  check undelivered-model-peer-named contains "$OUT" 'unknown=dev'
  cp "$TMP/known-dev.env" "$STATE/dev.env"
  run config set TEAM_MODEL_LIMITS 'vendor/*=0' --yes
  check pm-does-not-consume-worker-bucket bash -c '
    cd "$2" || exit 3
    source "$1/scripts/lib/common.sh"; for lib in "$1"/scripts/lib/cmd-*.sh; do source "$lib"; done; team_load_config || exit 3
    TEAM_AGENTS="dev pm verify"; TEAM_MODEL_LIMITS="vendor/*=1"
    team_agent_live() { return 0; }
    team_model_peers vendor/strong:high verify
    [ "$TEAM_MODEL_KNOWN_COUNT" = 1 ] && [ -z "$TEAM_MODEL_UNKNOWN" ]
  ' _ "$SKILL" "$REPO"
  stop_fixture_seat dev; stop_fixture_seat verify
  run config set TEAM_MODEL_LIMITS 'vendor/*=1' --yes
  for a in dev verify; do
    id=T1; [ "$a" != verify ] || id=T2
    (cd "$REPO" && bash "$CLI" dispatch "$a" "$id" "docs/team/tasks/$id-fixture.md" --model vendor/strong:high --fresh > "$TMP/cap-$a.log" 2>&1; printf '%s' "$?" > "$TMP/cap-$a.rc") &
  done
  wait
  check cross-seat-serialized-admission python3 -c 'import pathlib,sys; assert sorted(pathlib.Path(x).read_text() for x in sys.argv[1:])==["0","1"]' "$TMP/cap-dev.rc" "$TMP/cap-verify.rc"
  windows="$(cd "$REPO" && tmux list-windows -t routing-fixture -F '#{window_name}')"
  check cross-seat-only-one-worker-window eq "$(printf '%s\n' "$windows" | grep -cE '^(dev|verify)$')" 1
  stop_fixture_seat dev; stop_fixture_seat verify
  run config set TEAM_MODEL_LIMITS '' --yes
fi
if has transaction; then
  stop_fixture_seat dev
  run dispatch dev T1 docs/team/tasks/T1-fixture.md --model vendor/strong:high --fresh
  check transaction-initial-complete eq "$RC" 0
  # Both processes must finish preflight on the same old generation before either admits.
  cat > "$TMP/hook.sh" <<'HOOK'
team_dispatch_judge_seat_hint() {
  if [ "${_TEAM_DISPATCH_PREFLIGHT_ONLY:-0}" = 1 ]; then
    printf ready > "$TEAM_MAIN_ROOT/barrier-$FIXTURE_ATTEMPT"
    local i; for ((i=0;i<200;i++)); do
      [ ! -f "$TEAM_MAIN_ROOT/barrier-a" ] || [ ! -f "$TEAM_MAIN_ROOT/barrier-b" ] || return 0
      sleep 0.02
    done
    return 1
  fi
}
HOOK
  calls_before="$(grep -c -- '^--provider$' "$TMP/argv.log")"
  (FIXTURE_ATTEMPT=a hooked dev T1 docs/team/tasks/T1-fixture.md --fresh > "$TMP/same-a.log" 2>&1; printf '%s' "$?" > "$TMP/same-a.rc") & p1=$!
  (FIXTURE_ATTEMPT=b hooked dev T1 docs/team/tasks/T1-fixture.md --fresh > "$TMP/same-b.log" 2>&1; printf '%s' "$?" > "$TMP/same-b.rc") & p2=$!
  wait "$p1" "$p2"
  check same-seat-generation-race python3 -c 'import pathlib,sys; assert sorted(pathlib.Path(x).read_text() for x in sys.argv[1:])==["0","1"]' "$TMP/same-a.rc" "$TMP/same-b.rc"
  check same-seat-loser-no-second-launch eq "$(( $(grep -c -- '^--provider$' "$TMP/argv.log") - calls_before ))" 1
  rm -f "$REPO/barrier-a" "$REPO/barrier-b"
  # External edit bypasses the CLI config lock: final snapshot must still reject it.
  cp "$CONFIG" "$TMP/config-before-race"
  cat > "$TMP/hook.sh" <<'HOOK'
eval "$(declare -f team_dispatch_final_snapshot | sed '1s/team_dispatch_final_snapshot/fixture_original_snapshot/')"
team_dispatch_final_snapshot() { printf '\n# external edit\n' >> "$TEAM_CONFIG"; fixture_original_snapshot "$@"; }
HOOK
  snap="$(assignment_snapshot)"; argv_before="$(sha "$TMP/argv.log")"
  run_hook dev T1 docs/team/tasks/T1-fixture.md --fresh
  check final-config-snapshot-refused eq "$RC" 1
  check final-config-snapshot-record-preserved eq "$(assignment_snapshot)" "$snap"
  check final-config-snapshot-no-launch eq "$(sha "$TMP/argv.log")" "$argv_before"
  cp "$TMP/config-before-race" "$CONFIG"
  cp "$REPO/docs/team/tasks/T1-fixture.md" "$TMP/brief-before-race"
  cat > "$TMP/hook.sh" <<'HOOK'
eval "$(declare -f team_dispatch_final_snapshot | sed '1s/team_dispatch_final_snapshot/fixture_original_snapshot/')"
team_dispatch_final_snapshot() { printf '\nexternal brief edit\n' >> "$TEAM_MAIN_ROOT/docs/team/tasks/T1-fixture.md"; fixture_original_snapshot "$@"; }
HOOK
  run_hook dev T1 docs/team/tasks/T1-fixture.md --fresh
  check final-brief-snapshot-refused eq "$RC" 1
  check final-brief-snapshot-record-preserved eq "$(assignment_snapshot)" "$snap"
  cp "$TMP/brief-before-race" "$REPO/docs/team/tasks/T1-fixture.md"
  # Actual startup failure: owned recording executable exits 9, never a real provider.
  run config set TEAM_AGENT_CMD "$TMP/recording-pi --provider {provider} --model {model} --session-id {session_id}" --yes
  touch "$TMP/fail-launch"; old="$(sha "$STATE/dev.env")"
  run dispatch dev T1 docs/team/tasks/T1-fixture.md --fresh
  check failed-launch-refused eq "$RC" 1
  check failed-launch-old-record-bytes eq "$(sha "$STATE/dev.env")" "$old"
  check failed-launch-nonce-diagnostic bash -c 'test -n "$(find "$1" -name "dispatch-dev.failed-*" -print -quit)"' _ "$STATE"
  rm -f "$TMP/fail-launch"
  run config set TEAM_AGENT_CMD '' --yes
  cat > "$TMP/hook.sh" <<'HOOK'
eval "$(declare -f team_wait_launch_proof | sed '1s/team_wait_launch_proof/fixture_original_wait/')"
team_wait_launch_proof() { fixture_original_wait "$1" "$2" 2 >/dev/null || return; printf 'stale-nonce %s\n' "$BASHPID" > "$(team_dispatch_spawn_file "$1")"; fixture_original_wait "$1" "$2" 0; }
HOOK
  run_hook dev T1 docs/team/tasks/T1-fixture.md --fresh
  check stale-launch-proof-refused eq "$RC" 1
  check stale-launch-proof-old-record eq "$(sha "$STATE/dev.env")" "$old"
  check stale-launch-proof-diagnostic grep -q 'failed=no nonce proof' "$STATE/dispatch-dev.attempts.log"
  cat > "$TMP/hook.sh" <<'HOOK'
mv() { local last="${!#}"; [ "$last" != "$TEAM_STATE_DIR/dev.env" ] || return 1; command mv "$@"; }
HOOK
  run_hook dev T1 docs/team/tasks/T1-fixture.md --fresh
  check failed-publication-refused eq "$RC" 1
  check failed-publication-old-record-bytes eq "$(sha "$STATE/dev.env")" "$old"
  check failed-publication-no-worker-window bash -c '! tmux list-windows -t routing-fixture -F "#{window_name}" 2>/dev/null | grep -Fxq dev'
  cat > "$TMP/hook.sh" <<'HOOK'
team_board_set() { return 1; }
HOOK
  run_hook dev T1 docs/team/tasks/T1-fixture.md --fresh
  check board-failure-after-commit-not-rollback eq "$RC" 0
  check board-failure-complete-record team_assignment_load dev
  check board-failure-new-generation bash -c '[ "$1" != "$2" ]' _ "$(sha "$STATE/dev.env")" "$old"
  check board-failure-pending-matches eq "$(awk -F= '$1=="launch_nonce"{print $2}' "$STATE/dev.pending")" "${TEAM_ASSIGN[launch_nonce]:-missing}"
  stop_fixture_seat dev
  cat > "$TMP/hook.sh" <<'HOOK'
eval "$(declare -f team_dispatch_prepare_record | sed '1s/team_dispatch_prepare_record/fixture_original_prepare/')"
team_dispatch_prepare_record() { fixture_original_prepare "$@" || return; kill -TERM "$BASHPID"; }
HOOK
  old="$(sha "$STATE/dev.env")"; run_hook dev T1 docs/team/tasks/T1-fixture.md --fresh
  check interrupted-before-commit eq "$RC" 143
  check interrupted-before-commit-old-record eq "$(sha "$STATE/dev.env")" "$old"
  pending_nonce="$(awk -F= '$1=="launch_nonce"{print $2}' "$STATE/dev.pending")"
  run dispatch dev T1 docs/team/tasks/T1-fixture.md --print
  check interrupted-pending-requires-explicit-fresh eq "$RC" 1
  run dispatch dev T1 docs/team/tasks/T1-fixture.md --fresh
  check interrupted-pending-fresh-takeover eq "$RC" 0
  check interrupted-pending-preserved test -f "$STATE/dispatch-dev.interrupted-$pending_nonce"
  # Crash AFTER low-model proof but BEFORE rename: a past complete high-model record cannot identify that live peer.
  cat > "$TMP/hook.sh" <<'HOOK'
mv() { local last="${!#}"; if [ "$last" = "$TEAM_STATE_DIR/dev.env" ]; then kill -TERM "$BASHPID"; else command mv "$@"; fi; }
HOOK
  old="$(sha "$STATE/dev.env")"
  run_hook dev T1 docs/team/tasks/T1-fixture.md --fresh --model vendor/strong:low
  check interrupted-proven-unpublished-launch eq "$RC" 143
  check interrupted-proven-old-record-bytes eq "$(sha "$STATE/dev.env")" "$old"
  run config set TEAM_MODEL_LIMITS 'vendor/strong:low=1' --yes
  run dispatch verify T2 docs/team/tasks/T2-fixture.md --model vendor/strong:low --fresh --force --print
  check interrupted-peer-positive-cap-unjudgeable eq "$RC" 1
  check interrupted-peer-current-nonce-mismatch contains "$OUT" 'unknown=dev (interrupted pending launch/assignment nonce mismatch)'
  run config set TEAM_MODEL_LIMITS '' --yes
  run dispatch dev T1 docs/team/tasks/T1-fixture.md --fresh
  check interrupted-proven-fresh-takeover eq "$RC" 0
  cat > "$TMP/hook.sh" <<'HOOK'
team_board_set() { kill -TERM "$BASHPID"; }
HOOK
  run_hook dev T1 docs/team/tasks/T1-fixture.md --fresh
  check interrupted-after-commit eq "$RC" 143
  check interrupted-after-commit-complete team_assignment_load dev
  committed_sid="${TEAM_ASSIGN[sid]:-missing}"
  run dispatch dev T1 docs/team/tasks/T1-fixture.md --print
  check interrupted-after-commit-recoverable eq "$RC" 0
  check interrupted-after-commit-sid contains "$OUT" "$committed_sid"
  # Close/teardown queued AFTER proof cannot kill/clear a provisional worker through the held seat lock.
  for clear_command in teardown close; do
    rm -f "$REPO/proof-ready" "$REPO/proof-release"
    cat > "$TMP/hook.sh" <<'HOOK'
eval "$(declare -f team_wait_launch_proof | sed '1s/team_wait_launch_proof/fixture_original_wait/')"
team_wait_launch_proof() {
  local got i; got="$(fixture_original_wait "$@")" || return
  printf ready > "$TEAM_MAIN_ROOT/proof-ready"
  for ((i=0;i<300;i++)); do [ ! -f "$TEAM_MAIN_ROOT/proof-release" ] || { printf '%s\n' "$got"; return 0; }; sleep 0.02; done
  return 1
}
HOOK
    old="$(sha "$STATE/dev.env")"
    (hooked dev T1 docs/team/tasks/T1-fixture.md --fresh > "$TMP/proof-$clear_command-dispatch.log" 2>&1; printf '%s' "$?" > "$TMP/proof-$clear_command-dispatch.rc") & pending_pid=$!
    for ((i=0;i<300;i++)); do [ ! -f "$REPO/proof-ready" ] || break; sleep 0.02; done
    check "$clear_command-current-proof-held" test -f "$REPO/proof-ready"
    if [ "$clear_command" = teardown ]; then args=(teardown --agent dev); else args=(close T1 --status dropped); fi
    (cd "$REPO" && bash "$CLI" "${args[@]}" > "$TMP/proof-$clear_command-clear.log" 2>&1; printf '%s' "$?" > "$TMP/proof-$clear_command-clear.rc") & clear_pid=$!
    sleep 0.3
    check "$clear_command-waits-for-publication-lock" bash -c '[ ! -f "$1" ] && [ "$2" = "$3" ]' _ "$TMP/proof-$clear_command-clear.rc" "$(sha "$STATE/dev.env")" "$old"
    touch "$REPO/proof-release"; wait "$pending_pid" "$clear_pid"
    check "$clear_command-proof-dispatch-success" eq "$(<"$TMP/proof-$clear_command-dispatch.rc")" 0
    check "$clear_command-queued-clear-success" eq "$(<"$TMP/proof-$clear_command-clear.rc")" 0
    check "$clear_command-no-identity-resurrection" bash -c '[ ! -e "$1" ]' _ "$STATE/dev.env"
    git -C "$REPO/.worktrees/dev" switch task/T1-fixture >/dev/null 2>&1
    run dispatch dev T1 docs/team/tasks/T1-fixture.md --model vendor/strong:high --fresh
    check "$clear_command-proof-fixture-restored" eq "$RC" 0
  done
  # Explicit teardown/close serialized against a dispatch paused BEFORE seat admission.
  for clear_command in teardown close; do
    rm -f "$REPO/clear-ready" "$REPO/clear-release"
    cat > "$TMP/hook.sh" <<'HOOK'
team_dispatch_judge_seat_hint() {
  if [ "${_TEAM_DISPATCH_PREFLIGHT_ONLY:-0}" = 1 ]; then
    printf ready > "$TEAM_MAIN_ROOT/clear-ready"
    local i; for ((i=0;i<250;i++)); do [ ! -f "$TEAM_MAIN_ROOT/clear-release" ] || return 0; sleep 0.02; done
    return 1
  fi
}
HOOK
    (hooked dev T1 docs/team/tasks/T1-fixture.md --fresh > "$TMP/clear-$clear_command.log" 2>&1; printf '%s' "$?" > "$TMP/clear-$clear_command.rc") & p1=$!
    for ((i=0;i<250;i++)); do [ ! -f "$REPO/clear-ready" ] || break; sleep 0.02; done
    check "$clear_command-race-preflight-ready" test -f "$REPO/clear-ready"
    if [ "$clear_command" = teardown ]; then run teardown --agent dev; else run close T1 --status dropped; fi
    check "$clear_command-explicit-clear" eq "$RC" 0
    touch "$REPO/clear-release"; wait "$p1"
    check "$clear_command-race-no-resurrection" eq "$(<"$TMP/clear-$clear_command.rc")" 1
    check "$clear_command-assignment-cleared" bash -c '! test -e "$1/dev.env"' _ "$STATE"
    git -C "$REPO/.worktrees/dev" switch task/T1-fixture >/dev/null 2>&1
    run dispatch dev T1 docs/team/tasks/T1-fixture.md --fresh --model vendor/strong:high
    check "$clear_command-fixture-restored" eq "$RC" 0
  done
  # Deterministic generator forces both a recorded and an on-disk SID collision.
  check collision-source-complete team_assignment_load dev
  COLLISION_A="${TEAM_ASSIGN[sid]}"; dir="$(team_pi_session_dir "$REPO/.worktrees/dev")"; mkdir -p "$dir"
  printf '{}' > "$dir/000_fixed-clock-history.jsonl"; printf 0 > "$TMP/candidate-count"
  printf 'sid=fixed-clock-staged\n' > "$STATE/.assignment-collision-staged"
  eval "$(declare -f team_sid_candidate | sed '1s/team_sid_candidate/fixture_original_candidate/')"
  team_sid_candidate() {
    local n; n="$(<"$TMP/candidate-count")"; n=$((n+1)); printf '%s' "$n" > "$TMP/candidate-count"
    case "$n" in 1) printf '%s' "$COLLISION_A" ;; 2) printf fixed-clock-history ;; 3) printf fixed-clock-staged ;; *) printf fixed-clock-unique ;; esac
  }
  collision_sid="$(team_unique_sid dev "$REPO/.worktrees/dev")"
  check forced-sid-collision-regenerated eq "$collision_sid" fixed-clock-unique
  check forced-sid-collision-four-candidates eq "$(<"$TMP/candidate-count")" 4
  eval "$(declare -f fixture_original_candidate | sed '1s/fixture_original_candidate/team_sid_candidate/')"
  # Alive owners are not stolen; stale PID ownership is reclaimed with evidence.
  check lock-owner-liveness-and-reclaim bash -c '
    export TMPDIR="$2"; mkdir -p "$TMPDIR"; source "$1/scripts/lib/common.sh"
    lock="$(team_lock_path seat:dev)"; mkdir -m 700 "$lock"
    mine="$BASHPID"; printf "%s %s live\n" "$mine" "$(team_proc_start_identity "$mine")" > "$lock/owner"
    TEAM_LOCK_WAIT_TICKS=1 team_with_lock seat:dev true && exit 1
    printf "999999999 123 stale\n" > "$lock/owner"
    team_with_lock seat:dev true || exit
    test -n "$(find "$TMPDIR" -name "*.stale.*" -print -quit)"
  ' _ "$SKILL" "$TMP/lock-tests"
fi
if has sid-readers; then
  mkdir -p "$STATE"; routing_fixture_record "$STATE" dev T1 "$REPO/.worktrees/dev" "$REPO/docs/team/tasks/T1-fixture.md" vendor/strong:high recorded-A explicit
  dir="$(team_pi_session_dir "$REPO/.worktrees/dev")"; mkdir -p "$dir"
  printf '{"type":"session","cwd":"%s"}\n{"type":"message","message":{"role":"assistant","stopReason":"error","errorMessage":"429 rate_limit_error","content":[]}}\n' "$REPO/.worktrees/dev" > "$dir/000_recorded-A.jsonl"
  printf '{"type":"session"}\n{"type":"message","message":{"role":"assistant","stopReason":"error","errorMessage":"403 invalid_api_key","content":[]}}\n' > "$dir/999_newer-B.jsonl"
  check reader-session-A contains "$(team_agent_session_cols dev)" recorded-A.jsonl
  check reader-cause-A contains "$(team_agent_session_latest dev)" recorded-A.jsonl
  OUT="$(node "$SKILL/scripts/monitor.mjs" --root "$REPO" --only dev --json)"
  check reader-monitor-A contains "$OUT" recorded-A.jsonl
  routing_reader_matrix
  rm "$dir/000_recorded-A.jsonl"
  check reader-missing-A-no-B bash -c '! [[ "$1" == *newer-B* ]]' _ "$(team_agent_session_cols dev)"
  cp "$STATE/dev.env" "$TMP/reader-record"; rm "$STATE/dev.env"
  check reader-no-record-no-newest-fallback bash -c '! [[ "$1" == *newer-B* ]]' _ "$(team_agent_session_cols dev)"
  OUT="$(node "$SKILL/scripts/monitor.mjs" --root "$REPO" --only dev --json)"
  check reader-no-record-monitor-unavailable bash -c '! [[ "$1" == *newer-B.jsonl* ]]' _ "$OUT"
  cp "$TMP/reader-record" "$STATE/dev.env"
  : > "$dir/000_recorded-A.jsonl"
  check reader-fresh-zero-bytes eq "$(team_session_bytes recorded-A "$REPO/.worktrees/dev")" 0
  printf '{"type":"message","message":{"role":"assistant","content":[{"type":"text","text":"later recorded A growth"}]}}\n' >> "$dir/000_recorded-A.jsonl"
  check reader-later-A-growth bash -c '[ "$1" -gt 0 ]' _ "$(team_session_bytes recorded-A "$REPO/.worktrees/dev")"
  check reader-growth-still-A contains "$(team_agent_session_cols dev)" recorded-A.jsonl
  rm "$dir/000_recorded-A.jsonl"
  OUT="$(node "$SKILL/scripts/monitor.mjs" --root "$REPO" --only dev --json)"
  check monitor-missing-A-unavailable contains "$OUT" 'committed SID unavailable'
fi
if has init; then
  # Real CLI, private user settings, no inherited team/tmux/Pi identity and no Pi executable.
  i_pi="$TMP/init-pi"; i_settings="$i_pi/settings.json"; i_bin="$TMP/init-bin"
  mkdir -p "$i_pi" "$i_bin" || exit 3
  i_js="$(team_js_runner)"
  if [ -z "$i_js" ] || ! ln -s "$i_js" "$i_bin/${i_js##*/}"; then
    printf 'ERROR init fixture: could not link an existing JS runner\n' >&2; exit 3
  fi
  i_path="$i_bin:/usr/bin:/bin"
  if PATH="$i_path" type -P pi >/dev/null; then
    printf 'ERROR init fixture: Pi is on the controlled PATH\n' >&2; exit 3
  fi
  iclean=(env -i HOME="$HOME" TMPDIR="$TMP" PI_CODING_AGENT_DIR="$i_pi" PATH="$i_path")
  i_new_repo() { # <dir>
    rm -rf "$1"; mkdir -p "$1"
    ( cd "$1" && git init -q -b main && git config user.name fixture && git config user.email fixture@example.invalid \
        && printf '# init fixture\n' > README.md && git add -A && git commit -qm fixture ) >/dev/null 2>&1
  }
  i_run() { # <dir> <team args...>
    local d="$1"; shift
    RC=0; OUT="$( cd "$d" && "${iclean[@]}" bash "$CLI" "$@" 2>&1 )" || RC=$?
    { printf 'command='; printf '%q ' "$@"; printf '\nrc=%s\n%s\n' "$RC" "$OUT"; } >> "$TMP/init-cmds.log"
    return 0
  }
  i_hash_tree() { find "$1" -type f -print0 2>/dev/null | sort -z | xargs -0 -r sha256sum | sha256sum | cut -d' ' -f1; }
  i_fresh_unchanged() { # <repo> <hash before> [extra paths expected absent]
    local repo="$1" before="$2" path; shift 2
    [ "$(i_hash_tree "$repo")" = "$before" ] || return 1
    for path in .pi docs .worktrees AGENTS.md "$@"; do
      [ ! -e "$repo/$path" ] && [ ! -L "$repo/$path" ] || return 1
    done
  }
  i_policy_matches() { # <config list JSON> <expected map> <expected PM>
    python3 -c 'import json, sys
policy = json.loads(sys.argv[1])["models"]["policy"]
assert policy["categories"] == [dict(category=k, model=v) for k, v in (p.split("=", 1) for p in sys.argv[2].split())], policy
assert policy["pm"] == sys.argv[3], policy' "$@"
  }

  # ① 两个显式值原样保留；只给一个时，另一项取 Pi 默认值。
  printf '%s\n' '{"defaultProvider":"vendor","defaultModel":"personal"}' > "$i_settings"
  i_personal_map='routine=vendor/personal analysis=vendor/personal verify=vendor/personal'
  i_explicit_map='maintenance=vendor/light audit=vendor/audit:high'
  i_fresh="$TMP/init-fresh"; i_new_repo "$i_fresh"
  i_run "$i_fresh" init --no-skills --session init-fresh --agents 'dev verify' --vcs local --gates true \
        --task-models "$i_explicit_map" --pm-model 'vendor/pm:max'
  check init-fresh-rc eq "$RC" 0
  check init-fresh-map grep -Fxq "TEAM_TASK_MODELS='$i_explicit_map'" "$i_fresh/.pi/team/config.sh"
  check init-fresh-pm eq "$(grep -c "^TEAM_PM_MODEL='vendor/pm:max'\$" "$i_fresh/.pi/team/config.sh" || true)" 1
  check init-fresh-no-retired-key bash -c '! grep -qE "^(export )?TEAM_(DEFAULT_MODEL|AGENT_MODELS)=" "$1"' _ "$i_fresh/.pi/team/config.sh"
  check init-fresh-ledger test -f "$i_fresh/docs/team/BOARD.md"
  check init-fresh-protocol grep -qF '<!-- teamsmith:begin -->' "$i_fresh/AGENTS.md"
  i_run "$i_fresh" config list --json
  check init-fresh-machine i_policy_matches "$OUT" "$i_explicit_map" 'vendor/pm:max'
  i_pm_only="$TMP/init-fresh-pm"; i_new_repo "$i_pm_only"
  i_run "$i_pm_only" init --no-skills --pm-model 'vendor/pm:max'
  check init-fresh-pm-only-rc eq "$RC" 0
  i_run "$i_pm_only" config list --json
  check init-fresh-pm-only-policy i_policy_matches "$OUT" "$i_personal_map" 'vendor/pm:max'
  i_map_only="$TMP/init-fresh-map"; i_new_repo "$i_map_only"
  i_run "$i_map_only" init --no-skills --task-models "$i_explicit_map"
  check init-fresh-map-only-rc eq "$RC" 0
  i_run "$i_map_only" config list --json
  check init-fresh-map-only-policy i_policy_matches "$OUT" "$i_explicit_map" 'vendor/personal'

  # ② 无 Pi 默认值：正式命令零写入；带一个显式值的预览只标另一项缺失。
  rm "$i_settings"
  i_missing="$TMP/init-missing"; i_new_repo "$i_missing"
  i_missing0="$(i_hash_tree "$i_missing")"
  i_run "$i_missing" init --no-skills --session init-missing --agents dev --vcs local --gates true
  check init-missing-refused eq "$RC" 4
  check init-missing-route contains "$OUT" 'team init 加上 --task-models 和 --pm-model'
  check init-missing-no-side-effect i_fresh_unchanged "$i_missing" "$i_missing0"
  i_run "$i_missing" bootstrap --no-pulse --agents dev --pm-model vendor/pm
  check init-bootstrap-missing-refused eq "$RC" 4
  check init-bootstrap-missing-route contains "$OUT" 'team bootstrap 加上 --task-models'
  check init-bootstrap-missing-only-task-map bash -c '[[ "$1" != *--pm-model* && "$1" != *upgrade-models* ]]' _ "$OUT"
  check init-bootstrap-missing-no-side-effect i_fresh_unchanged "$i_missing" "$i_missing0"
  i_run "$i_missing" bootstrap --no-pulse --print --pm-model vendor/pm
  check init-bootstrap-missing-preview-rc eq "$RC" 0
  check init-bootstrap-missing-preview-values bash -c '[[ "$1" == *"缺少 --task-models"* && "$1" == *vendor/pm* && "$1" != *--pm-model* ]]' _ "$OUT"
  check init-bootstrap-missing-preview-pending bash -c '[[ "$1" == *"1. 初始化待补齐模型"* && "$1" == *"team bootstrap 加上 --task-models"* && "$1" != *"1. team init "* ]]' _ "$OUT"
  check init-bootstrap-missing-preview-no-side-effect i_fresh_unchanged "$i_missing" "$i_missing0"
  i_run "$i_missing" init --no-skills --default-model p/old
  check init-retired-flag eq "$RC" 2
  check init-retired-route bash -c '[[ "$1" == *"新项目：运行 team init"* && "$1" != *upgrade-models* ]]' _ "$OUT"

  # ③ 有默认值也不掩盖非法输入，预览同样拒绝。
  printf '%s\n' '{"defaultProvider":"vendor","defaultModel":"changed"}' > "$i_settings"
  i_bad="$TMP/init-bad"; i_new_repo "$i_bad"
  i_bad0="$(i_hash_tree "$i_bad")"
  i_run "$i_bad" init --no-skills --session init-bad --agents dev --task-models 'notamap' --pm-model 'vendor/pm'
  check init-bad-map eq "$RC" 4
  i_run "$i_bad" init --no-skills --session init-bad --agents dev --task-models 'routine=vendor/light' --pm-model 'badshape'
  check init-bad-pm eq "$RC" 4
  i_run "$i_bad" bootstrap --no-pulse --print --task-models 'notamap'
  check init-bad-preview eq "$RC" 4
  check init-bad-preview-diagnostic bash -c '[[ "$1" == *"bootstrap: --task-models 不合法"* && "$1" != *"计划步骤"* ]]' _ "$OUT"
  check init-bad-no-config i_fresh_unchanged "$i_bad" "$i_bad0"

  # ④ 重入不随 Pi 默认值变化；也不把现有项目缺项当作首次设置。
  i_before="$(sha "$i_fresh/.pi/team/config.sh")"
  i_run "$i_fresh" init --no-skills --session init-fresh --agents dev --vcs local
  check init-reentry-rc eq "$RC" 0
  check init-reentry-keeps-policy eq "$(sha "$i_fresh/.pi/team/config.sh")" "$i_before"
  i_run "$i_fresh" init --no-skills --session init-fresh --agents dev --vcs local --task-models 'routine=other/x' --pm-model 'vendor/pm:max'
  check init-reentry-different-refused eq "$RC" 4
  check init-reentry-different-no-write eq "$(sha "$i_fresh/.pi/team/config.sh")" "$i_before"
  i_run "$i_fresh" bootstrap --no-pulse --print
  check init-reentry-preview-rc eq "$RC" 0
  check init-reentry-preview-retains-config contains "$OUT" "保留项目配置：$i_fresh/.pi/team/config.sh"
  check init-reentry-preview-no-init-command bash -c '[[ "$1" != *"team init --session"* ]]' _ "$OUT"
  i_run "$i_fresh" bootstrap --no-pulse
  check init-reentry-bootstrap-rc eq "$RC" 0
  check init-reentry-bootstrap-keeps-policy eq "$(sha "$i_fresh/.pi/team/config.sh")" "$i_before"
  i_incomplete="$TMP/init-incomplete"; i_new_repo "$i_incomplete"; mkdir -p "$i_incomplete/.pi/team"
  grep -v '^TEAM_PM_MODEL=' "$i_fresh/.pi/team/config.sh" > "$i_incomplete/.pi/team/config.sh" || setup_fail "incomplete 夹具生成主配置失败"
  # 保留配对标识时必须同步复制配套 JSON，否则先撞配对缺失（rc=1）而不是缺 PM 模型拒绝（rc=4）
  cp -p "$i_fresh/.pi/team/config.json" "$i_incomplete/.pi/team/config.json" || setup_fail "incomplete 夹具复制配套 config.json 失败"
  [ -f "$i_incomplete/.pi/team/config.sh" ] && [ -f "$i_incomplete/.pi/team/config.json" ] || setup_fail "incomplete 夹具配对成员不齐"
  i_incomplete0="$(i_hash_tree "$i_incomplete")"
  i_run "$i_incomplete" bootstrap --no-pulse
  check init-existing-incomplete-refused eq "$RC" 4
  check init-existing-incomplete-no-write eq "$(i_hash_tree "$i_incomplete")" "$i_incomplete0"

  # ⑤ 旧配置：init / init --force / bootstrap / bootstrap --print 全在写入之前拒绝；身份与账本哈希不变
  i_legacy="$TMP/init-legacy"; i_new_repo "$i_legacy"
  mkdir -p "$i_legacy/.pi/team" "$i_legacy/docs/team"
  cat > "$i_legacy/.pi/team/config.sh" <<'EOF'
TEAM_PROJECT='init-legacy'
TEAM_SESSION='init-legacy'
TEAM_DOCS_DIR='docs/team'
TEAM_AGENTS='dev verify'
TEAM_AGENT_MODELS='dev=p/old'
TEAM_DEFAULT_MODEL='p/old'
TEAM_GATES='true'
TEAM_VCS='local'
EOF
  printf '# BOARD legacy\n' > "$i_legacy/docs/team/BOARD.md"
  i_cfg0="$(sha "$i_legacy/.pi/team/config.sh")"; i_led0="$(i_hash_tree "$i_legacy/docs")"
  i_run "$i_legacy" init --no-skills --session init-legacy --agents dev
  check init-legacy-plain-refused bash -c '[ "$1" != 0 ]' _ "$RC"
  check init-legacy-plain-route contains "$OUT" 'upgrade-models'
  # P261 返修（V35 F1/F2）：拒绝建议是**从项目自身配置推导**出来的一条可粘贴命令，不是占位符；
  # 两条路线都在（手工事务 + 启动事务）。逐字节断言推导映射（含兜底对）。
  i_derived_cmd='config upgrade-models --task-models '\''dev=p/old default=p/old'\'' --pm-model '\''p/old'\'' --dry-run'
  check init-legacy-plain-derived contains "$OUT" "$i_derived_cmd"
  check init-legacy-plain-startup-route contains "$OUT" '路线 ② 启动事务'
  check init-legacy-plain-no-placeholder bash -c '! [[ "$1" == *"<category=provider/model"* ]]' _ "$OUT"
  i_run "$i_legacy" init --force --no-skills --session init-legacy --agents dev --task-models 'routine=p/new' --pm-model 'p/pm'
  check init-legacy-force-refused bash -c '[ "$1" != 0 ]' _ "$RC"
  check init-legacy-force-route contains "$OUT" 'upgrade-models'
  check init-legacy-force-derived contains "$OUT" "$i_derived_cmd"
  i_run "$i_legacy" bootstrap --no-pulse --agents dev
  check init-legacy-bootstrap-refused bash -c '[ "$1" != 0 ]' _ "$RC"
  # F1：bootstrap 曾只点名手工事务 —— 它必须与 init 同构（两条路线 + 推导命令）。
  check init-legacy-bootstrap-derived contains "$OUT" "$i_derived_cmd"
  check init-legacy-bootstrap-startup-route contains "$OUT" '路线 ② 启动事务'
  i_run "$i_legacy" bootstrap --no-pulse --agents dev --print
  check init-legacy-print-refused bash -c '[ "$1" != 0 ]' _ "$RC"
  check init-legacy-print-readonly contains "$OUT" 'upgrade-models'
  check init-legacy-print-derived contains "$OUT" "$i_derived_cmd"
  # O1：config 写路径在退休配置上也拒绝（写下去就是半迁移状态），同样给推导命令、同样零字节。
  i_run "$i_legacy" config set TEAM_NOTIFY_TMUX 1 --yes
  check init-legacy-config-set-refused eq "$RC" 5
  check init-legacy-config-set-derived contains "$OUT" "$i_derived_cmd"
  check init-legacy-config-set-startup-route contains "$OUT" '路线 ② 启动事务'
  check init-legacy-config-unchanged eq "$(sha "$i_legacy/.pi/team/config.sh")" "$i_cfg0"
  check init-legacy-ledger-unchanged eq "$(i_hash_tree "$i_legacy/docs")" "$i_led0"
  check init-legacy-no-side-effect bash -c '! test -e "$1/.pi/skills" && ! test -e "$1/.pi/team/state" && ! test -e "$1/.worktrees" && ! test -e "$1/AGENTS.md"' _ "$i_legacy"
  # 端到端现场（返修要求）：把拒绝打印的那条命令**原样**粘回去 —— --dry-run 零写入 → --yes 落地
  # → config list rc=0。用独立副本，上面那些「契约字节没变」的断言才继续成立。
  i_paste="$TMP/init-legacy-paste"; i_new_repo "$i_paste"; mkdir -p "$i_paste/.pi/team"
  cp -p "$i_legacy/.pi/team/config.sh" "$i_paste/.pi/team/config.sh"
  i_run "$i_paste" init --no-skills --session init-legacy --agents dev
  check init-paste-refused bash -c '[ "$1" != 0 ]' _ "$RC"
  i_pasted="$(printf '%s\n' "$OUT" | grep -o "config upgrade-models --task-models '[^']*' --pm-model '[^']*' --dry-run" | head -1)"
  check init-paste-derived-exact eq "$i_pasted" "$i_derived_cmd"
  p0="$(sha "$i_paste/.pi/team/config.sh")"
  prc=0; ( cd "$i_paste" && "${iclean[@]}" bash -c "bash $(printf %q "$CLI") $i_pasted" ) >"$TMP/init-paste-dry.log" 2>&1 || prc=$?
  check init-paste-dry-run-rc eq "$prc" 0
  check init-paste-dry-run-pure eq "$(sha "$i_paste/.pi/team/config.sh")" "$p0"
  prc=0; ( cd "$i_paste" && "${iclean[@]}" bash -c "bash $(printf %q "$CLI") ${i_pasted% --dry-run} --yes" ) >"$TMP/init-paste-yes.log" 2>&1 || prc=$?
  check init-paste-yes-rc eq "$prc" 0
  check init-paste-yes-map eq "$(grep -c "^TEAM_TASK_MODELS='dev=p/old default=p/old'\$" "$i_paste/.pi/team/config.sh" || true)" 1
  check init-paste-yes-pm eq "$(grep -c "^TEAM_PM_MODEL='p/old'\$" "$i_paste/.pi/team/config.sh" || true)" 1
  check init-paste-yes-retired-gone bash -c '! grep -qE "^TEAM_(AGENT_MODELS|DEFAULT_MODEL)=" "$1"' _ "$i_paste/.pi/team/config.sh"
  i_run "$i_paste" config list
  check init-paste-config-list eq "$RC" 0
  # 推导不出来时：退回占位符 + 点名障碍（不许打印可能错的命令）—— 同一个拒绝面，同一个渲染器。
  i_under="$TMP/init-legacy-underivable"; i_new_repo "$i_under"; mkdir -p "$i_under/.pi/team"
  cp -p "$i_legacy/.pi/team/config.sh" "$i_under/.pi/team/config.sh"
  sed -i "s/^TEAM_AGENT_MODELS=.*/TEAM_AGENT_MODELS='dev=notamodel'/" "$i_under/.pi/team/config.sh"
  i_run "$i_under" init --no-skills --session init-legacy --agents dev
  check init-underivable-refused bash -c '[ "$1" != 0 ]' _ "$RC"
  check init-underivable-placeholder contains "$OUT" "--task-models '<category=provider/model"
  check init-underivable-obstacle contains "$OUT" '推导不出建议映射'
  check init-underivable-startup-route contains "$OUT" '路线 ② 启动事务'
  check init-underivable-no-derived-map bash -c '! printf %s "$1" | grep -q "upgrade-models --task-models .dev="' _ "$OUT"

  # ⑥ 相同新项目、相同输入：预览只读，正式 bootstrap 准确保存预览里的模型。
  printf '%s\n' '{"defaultProvider":"vendor","defaultModel":"nested/model"}' > "$i_settings"
  i_boot="$TMP/init-boot"; i_new_repo "$i_boot"
  i_boot0="$(i_hash_tree "$i_boot")"
  i_selected="$i_boot/selected-config.sh"
  i_flags=(--config "$i_selected" --task-models "$i_explicit_map" --pm-model vendor/pm)
  i_run "$i_boot" init --no-skills "${i_flags[@]}"
  check init-selected-missing-refused eq "$RC" 4
  check init-selected-missing-path contains "$OUT" "$i_selected"
  check init-selected-missing-no-write i_fresh_unchanged "$i_boot" "$i_boot0" selected-config.sh
  i_run "$i_boot" bootstrap --no-pulse --print "${i_flags[@]}"
  check init-bootstrap-selected-missing-preview-refused eq "$RC" 4
  check init-bootstrap-selected-missing-preview-path contains "$OUT" "$i_selected"
  check init-bootstrap-selected-missing-preview-no-write i_fresh_unchanged "$i_boot" "$i_boot0" selected-config.sh
  i_run "$i_boot" bootstrap --no-pulse "${i_flags[@]}"
  check init-bootstrap-selected-missing-refused eq "$RC" 4
  check init-bootstrap-selected-missing-path contains "$OUT" "$i_selected"
  check init-bootstrap-selected-missing-no-write i_fresh_unchanged "$i_boot" "$i_boot0" selected-config.sh

  i_run "$i_boot" bootstrap --no-pulse --agents dev --print
  check init-print-rc eq "$RC" 0
  i_plan_map="$(printf '%s\n' "$OUT" | sed -n 's/^ *任务类型模型  //p')"
  i_plan_pm="$(printf '%s\n' "$OUT" | sed -n 's/^ *PM 模型      //p')"
  check init-print-map eq "$i_plan_map" 'routine=vendor/nested/model analysis=vendor/nested/model verify=vendor/nested/model'
  check init-print-pm eq "$i_plan_pm" 'vendor/nested/model'
  check init-print-no-writes i_fresh_unchanged "$i_boot" "$i_boot0"
  i_run "$i_boot" bootstrap --no-pulse --agents dev
  check init-bootstrap-fresh-rc eq "$RC" 0
  check init-bootstrap-fresh-map grep -Fxq "TEAM_TASK_MODELS='$i_plan_map'" "$i_boot/.pi/team/config.sh"
  check init-bootstrap-fresh-pm grep -Fxq "TEAM_PM_MODEL='$i_plan_pm'" "$i_boot/.pi/team/config.sh"

  # The same command and JSON are used for the verifier's direct contrast with lookup disabled.
  printf '%s\n' '{"defaultProvider":"vendor","defaultModel":"nested/model","modelThinkingLevels":{"vendor/nested/model":"high"},"defaultThinkingLevel":"low"}' > "$i_settings"
  i_saved="$TMP/init-saved"; i_new_repo "$i_saved"
  i_run "$i_saved" init --no-skills
  check init-saved-rc eq "$RC" 0
  i_run "$i_saved" config list --json
  check init-saved-machine i_policy_matches "$OUT" 'routine=vendor/nested/model:high analysis=vendor/nested/model:high verify=vendor/nested/model:high' 'vendor/nested/model:high'

  # ⑦ 共享来源 vs 未链接的私有集成树：私有树里的 init/升级不碰保留源与链接；指南点名共享读取与四个门
  i_shared="$TMP/shared-source"; rm -rf "$i_shared"; mkdir -p "$i_shared"
  cp -a "$SKILL" "$i_shared/teamsmith"
  i_shared0="$(i_hash_tree "$i_shared/teamsmith")"
  ln -sfn "$i_shared/teamsmith" "$TMP/shared-link"
  i_link0="$(readlink -f "$TMP/shared-link")"
  i_private="$TMP/private-integration"; rm -rf "$i_private"; mkdir -p "$i_private/skills"
  cp -a "$SKILL" "$i_private/skills/teamsmith"
  i_repo="$TMP/init-private"; i_new_repo "$i_repo"
  ( cd "$i_repo" && "${iclean[@]}" bash "$i_private/skills/teamsmith/scripts/team" init --no-skills --session init-private \
      --agents dev --vcs local --gates true --task-models 'routine=vendor/light' --pm-model 'vendor/pm' ) >/dev/null 2>&1
  check init-private-rc eq "$?" 0
  check init-private-shared-source-unchanged eq "$(i_hash_tree "$i_shared/teamsmith")" "$i_shared0"
  check init-private-link-intact eq "$(readlink -f "$TMP/shared-link")" "$i_link0"
  check init-guidance-shared-effect bash -c 'for f in "$1/references/migration.md" "$1/templates/pm-prompt.md.tmpl"; do grep -q "installer" "$f" && grep -qi "shared" "$f" || exit 1; done' _ "$SKILL"
  check init-guidance-separate-gates bash -c 'grep -q '\''separate recorded gates'\'' "$1/references/migration.md" && grep -q '\''separate recorded gates'\'' "$1/templates/pm-prompt.md.tmpl"' _ "$SKILL"
  check init-guidance-ownership-not-model bash -c 'grep -q "not a model" "$1/templates/OWNERSHIP.md.tmpl" && ! grep -qE "^\| Agent \| Model" "$1/templates/OWNERSHIP.md.tmpl"' _ "$SKILL"
fi
if has pm || has boundary; then
  TEAM_TASK_MODELS='analysis=p/a verify=p/v'; TEAM_PM_MODEL='pm-provider/deep/model:high'; TEAM_PM_FRESH_LAUNCH=1
  check pm-independent-model contains "$(team_pm_pi_args)" '--provider pm-provider --model deep/model:high'
  for extra in '--model x/y' '--model=x/y' '--provider=other' '-m other' '--session=/tmp/f.jsonl' '-c' '-r' "$TMP/file.jsonl"; do
    TEAM_PM_EXTRA_PI_ARGS="$extra"; rc=0; team_pm_identity_guard || rc=$?; check "boundary-reject:$extra" eq "$rc" 1
  done
  TEAM_PM_EXTRA_PI_ARGS='--no-tools'; check boundary-harmless team_pm_identity_guard
  TEAM_PM_EXTRA_PI_ARGS=''; TEAM_PM_FRESH_LAUNCH=0
  # P261（design §7）：**缺记录 ≠ 记录不一致** —— 工具对过去没有主张，所以放行并记下「本次要登记」；
  # 登记本身发生在成功启动之后（守卫不预写）。仍会拒绝的是**不可读**的记录（下一条）与值变了的记录
  # （pm-suffix-change-needs-fresh / pm-changed-resume-selector-needs-fresh）。
  rm -f "$STATE/pm-launch.env"; rc=0; TEAM_PM_IDENTITY_REGISTER=0; team_pm_identity_guard || rc=$?
  check pm-missing-record-registers eq "$rc" 0
  check pm-missing-record-flags-registration eq "${TEAM_PM_IDENTITY_REGISTER:-}" 1
  check pm-missing-record-not-precreated bash -c '[ ! -e "$1" ]' _ "$STATE/pm-launch.env"
  printf 'not a launch record\n' > "$STATE/pm-launch.env"; rc=0; team_pm_identity_guard || rc=$?
  check pm-unreadable-record-needs-fresh eq "$rc" 1
  rm -f "$STATE/pm-launch.env"
  TEAM_PM_FRESH_LAUNCH=1; team_pm_metadata_publish test-nonce
  # P228/R6（OBS1）：PM 记录也发布实际交付的身份字段（与 worker 同一份判据）；成功行只声明已交付的
  TEAM_PM_CMD="$TMP/recording-pi --model {model} {prompt}"; TEAM_PM_FRESH_LAUNCH=1
  team_pm_metadata_publish fixture-partial-pm
  check pm-partial-publication-record eq "$(grep '^identity_via=' "$STATE/pm-launch.env" | cut -d= -f2-)" 'model'
  check pm-partial-publication-claim contains "$(TEAM_PM_MODEL='pm-provider/deep/model:high'; team_pm_identity_claim)" 'model=pm-provider/deep/model:high'
  TEAM_PM_CMD="$TMP/recording-pi --ask {prompt}"; TEAM_PM_FRESH_LAUNCH=1
  team_pm_metadata_publish fixture-opaque-pm
  check pm-opaque-publication-record eq "$(grep '^identity_via=' "$STATE/pm-launch.env" | cut -d= -f2-)" ''
  check pm-opaque-publication-claim contains "$(TEAM_PM_MODEL='pm-provider/deep/model:high'; team_pm_identity_claim)" 'model 未由模板交付'
  TEAM_PM_CMD=''; TEAM_PM_FRESH_LAUNCH=1; team_pm_metadata_publish test-nonce
  TEAM_PM_FRESH_LAUNCH=0; check pm-known-continues team_pm_identity_guard
  routing_pm_metadata_matrix
  TEAM_PM_MODEL='pm-provider/deep/model:low'; rc=0; team_pm_identity_guard || rc=$?; check pm-suffix-change-needs-fresh eq "$rc" 1
  TEAM_PM_FRESH_LAUNCH=1; check pm-suffix-explicit-fresh team_pm_identity_guard
  TEAM_PM_MODEL='pm-provider/deep/model:high'; TEAM_PM_FRESH_LAUNCH=0
  TEAM_PM_SESSION_ID=unrecorded-sid; rc=0; team_pm_identity_guard || rc=$?; check pm-changed-resume-selector-needs-fresh eq "$rc" 1
  TEAM_PM_SESSION_ID=''; TEAM_PM_FRESH_LAUNCH=1
  TEAM_PM_RESUME_ARGS='--model wrong/model'; rc=0; team_pm_identity_guard || rc=$?; check pm-resume-args-cannot-shadow-model eq "$rc" 1
  TEAM_PM_RESUME_ARGS=''
  pm_no_respawn_guard() (
    team_pm_window_exists() { return 0; }
    team_pm_starting() { [ "$1" = ignored ]; } # replaced per arm below
    team_tmux_respawn_pane() { touch "$TMP/pm-unexpected-respawn"; return 1; }
    if [ "$1" = starting ]; then
      team_pm_starting() { return 0; }
      team_pm_starting_age() { printf '1\n'; }
      team_pm_evidence() { printf 'owned test starting marker\n'; }
    else
      team_pm_starting() { return 1; }
      team_pm_state() { printf 'running:owned-test-process\n'; }
    fi
    team_pm_start && [ ! -e "$TMP/pm-unexpected-respawn" ]
  )
  check pm-running-not-respawned pm_no_respawn_guard running
  check pm-starting-not-respawned pm_no_respawn_guard starting
  pm_publication_failure() (
    old="$(sha "$STATE/pm-launch.env")"
    team_pm_window_exists() { return 0; }
    team_pm_starting() { return 1; }
    team_pm_state() { printf 'idle:test\n'; }
    team_pm_check_launch() { return 0; }
    team_pm_check_bin() { return 0; }
    team_pm_write_prompt() { printf '%s\n' "$TMP/pm-fixture-prompt"; }
    team_pm_launch_cmd() { printf 'sleep 300\n'; }
    team_pm_pane_agent_pid() { tmux display-message -p -t routing-fixture:pm '#{pane_pid}'; }
    team_pm_launch_diag() { printf 'publication failure before stop\n' > "$TMP/pm-publication-diagnostic"; }
    mv() { return 1; }
    # The recording launcher owns an idle pm window already; do not create an ambiguous duplicate name.
    if ! tmux list-windows -t routing-fixture -F '#{window_name}' | grep -Fxq pm; then
      tmux new-window -d -t routing-fixture -n pm 'sleep 300' || return 1
    fi
    tmux list-windows -t routing-fixture -F '#{window_name} #{pane_id}' > "$TMP/pm-windows-before.log"
    rc=0; team_pm_start || rc=$?
    printf 'pm start rc=%s\n' "$rc" > "$TMP/pm-rollback-result.log"
    [ "$rc" = 1 ] && [ "$(sha "$STATE/pm-launch.env")" = "$old" ] &&
      [ -s "$TMP/pm-publication-diagnostic" ] && [ ! -e "$STATE/pm.pid" ] &&
      [ ! -e "$STATE/pm.pid.proof" ] && ! tmux list-windows -t routing-fixture -F '#{window_name}' 2>/dev/null | grep -Fxq pm
  )
  if [ -n "${LIVE_SOCKET:-}" ]; then check pm-publication-failure-stops-uncommitted pm_publication_failure; fi
fi
# ---------------------------------------------------------------- heal / adopt / updatecheck（P261 · startup-self-heal）
# 三个前门共用一份「干净环境 + 私有 tmux 通道」的现场：真实 `team up` 会把 PM 拉起来（夹具自己的
# recording-pi），所以私有 socket 与私有 $TMP/bin/tmux 是前提（与 preview/boundary 组同一形状）。
# 真 tmux 的解析要跳过**包装层**：PATH 里可能已经有 teamsmith shim（本套件在启动时会清掉
# */scripts/shim，但调用方环境未必）或本套件自己刚装的私有 socket 包装（$TMP/bin/tmux）。
# type -P 会欣然把包装当「真 tmux」返回，于是包装再包一层包装 —— 每次递归都追加一个 -L，最后
# 参数表撑爆（P261 实测：--select 里同时给 dispatch 与 heal 时就撞上）。
routing_real_tmux() {
  local c
  while IFS= read -r c; do
    case "$c" in "$TMP"/*|*/scripts/shim/*) continue ;; esac
    printf '%s\n' "$c"; return 0
  done < <(type -a -p tmux 2>/dev/null)
  return 1
}
if has heal || has adopt || has updatecheck; then
  # preview/boundary 那一块（前面）可能已经装好了**同一条私有通道** —— 复用它，绝不在包装上再包一层。
  if [ -n "${LIVE_SOCKET:-}" ] && [ -x "$TMP/bin/tmux" ]; then
    STARTUP_TMUX_OWN=0
  else
    STARTUP_TMUX_OWN=1; STARTUP_PATH0="$PATH"
    LIVE_SOCKET="routing-${BASHPID}-${RANDOM}"
    TMUX_TMPDIR="$(tmp_root_socket_dir routing "tmux-$(id -u)/routing-999999-99999")" \
      || TMUX_TMPDIR="$TMP/tmux"
    export TMUX_TMPDIR; mkdir -p "$TMUX_TMPDIR" "$TMP/bin" || setup_fail "私有 tmux 目录建不出"
    REAL_TMUX="$(routing_real_tmux)" || { printf 'routing: 找不到真 tmux\n' >&2; exit 3; }
    printf '#!/usr/bin/env bash\nexec %q -L %q "$@"\n' "$REAL_TMUX" "$LIVE_SOCKET" > "$TMP/bin/tmux" || setup_fail "无法写私有 tmux 包装器"
    chmod +x "$TMP/bin/tmux" || setup_fail "无法授权私有 tmux 包装器"
    export PATH="$TMP/bin:$PATH"
  fi
  [ -x "$TMP/bin/tmux" ] || setup_fail "私有 tmux 包装器不可执行"
  grep -qF "$REAL_TMUX" "$TMP/bin/tmux" || setup_fail "私有 tmux 包装器内容不对"
  [ "$(PATH="$TMP/bin:$PATH" command -v tmux)" = "$TMP/bin/tmux" ] || setup_fail "私有 tmux 包装器未排在 PATH 首位"
  ( PATH="$TMP/bin:$PATH"; tmux_iso_require routing launch --tmpdir "$TMUX_TMPDIR" --sock-name "$LIVE_SOCKET" --own-root "$TMP" --own-root "$TMUX_TMPDIR" ) \
    || setup_fail "私有 tmux 终端隔离前置未通过"
fi
startup_clean=(env -u TEAM_ROOT -u TEAM_MAIN_ROOT -u TEAM_ROOT_SOURCE -u TEAM_ROOT_WAS -u TEAM_PROJECT \
  -u TEAM_SESSION -u TEAM_SESSION_FROM -u TEAM_PM_WINDOW -u TEAM_AGENTS -u TEAM_DOCS_DIR \
  -u TEAM_WORKTREES_DIR -u TEAM_GATES -u TEAM_VCS -u TEAM_CONFIG -u TEAM_CONFIG_FILE \
  -u TEAM_STATE_DIR -u TEAM_SKILL_DIR -u TEAM_PULSE_WINDOW -u TEAM_MODEL_RETIRED_ENV -u TEAM_UPDATE_CHECK)
s_run() { # <dir> [VAR=VAL…] -- <team args…>：真 CLI、干净环境、私有 HOME/PATH
  local d="$1"; shift
  local -a extra=()
  while [ $# -gt 0 ] && [ "$1" != '--' ]; do extra+=("$1"); shift; done
  [ "${1:-}" = '--' ] && shift
  RC=0; OUT="$( cd "$d" && "${startup_clean[@]}" "${extra[@]}" HOME="$HOME" PATH="$TMP/bin:$PATH" timeout 300 bash "$CLI" "$@" 2>&1 )" || RC=$?
  printf 'command=%q ' "$@"; printf '\nrc=%s\n%s\n' "$RC" "$OUT"
}
s_new_repo() { # <dir>
  rm -rf "$1" || setup_fail "无法清空 $1"
  mkdir -p "$1/.pi/team" "$1/docs/team/tasks" "$1/docs/team/reports" "$1/docs/team/threads" "$1/docs/team/inbox" "$1/docs/team/reviews" \
    || setup_fail "无法建 startup 仓库目录 $1"
  ( cd "$1" && git init -q -b main && git config user.name fixture && git config user.email fixture@example.invalid \
      && printf '# startup fixture\n' > README.md && git add -A && git commit -qm fixture ) >/dev/null 2>&1 \
    || setup_fail "无法初始化 startup Git 仓库 $1"
}
s_backups() { find "$1/.pi/team/state/config-backups" -maxdepth 1 -type f -name 'config.sh.pre-*' 2>/dev/null | wc -l | tr -d ' '; }
s_audit() { if [ -f "$1/.pi/team/state/config.log" ]; then sha "$1/.pi/team/state/config.log"; else printf absent; fi; }
s_stop_pm() { # <dir> <session>：停掉夹具自己的 PM（私有 socket 与私有 session），等到 up --print 不再放行
  tmux -L "$LIVE_SOCKET" kill-session -t "$2" 2>/dev/null || true
  local i
  for i in 1 2 3 4 5 6 7 8 9 10; do
    s_run "$1" -- up --print
    [ "$RC" != 0 ] && break
    sleep 0.5
  done
}
s_brief() { # <dir> <id> <category>
  cat > "$1/docs/team/tasks/$2-fixture.md" <<EOF || setup_fail "无法写任务样本 $2"
# $2 · fixture
agent: dev
phase: apply
category: $3
change: -
anchor: none (infra) — isolated startup fixture
branch: task/$2-fixture
## Scope
No real provider. The brief only exists so dispatch can resolve its category.
EOF
  mkdir -p "$1/.worktrees" || setup_fail "无法建 $1/.worktrees"
  ( cd "$1" && git worktree add -qb "task/$2-fixture" ".worktrees/dev" ) >/dev/null 2>&1 \
    || setup_fail "无法为 $2 建私有工作树"
}

if has heal; then
  H="$TMP/heal"; s_new_repo "$H"
  cat > "$H/.pi/team/config.sh" <<EOF || setup_fail "heal 配置写入失败"
TEAM_PROJECT='heal-fixture'
TEAM_SESSION='routing-heal'
TEAM_PM_WINDOW='pm'
TEAM_DOCS_DIR='docs/team'
TEAM_AGENTS='dev verify'
TEAM_AGENT_MODELS='dev=vendor/light verify=vendor/strong:high'
TEAM_DEFAULT_MODEL='vendor/base'
TEAM_PM_MODEL='vendor/pm:high'
TEAM_WORKTREES_DIR='.worktrees'
TEAM_VCS='local'
TEAM_GATES='true'
TEAM_MIN_FREE_SWAP_MB=0
TEAM_MIN_TOTAL_MB=0
TEAM_MIN_AVAIL_MB=0
TEAM_TMP_MIN_FREE_MB=0
TEAM_TMP_MIN_FREE_INODES=0
TEAM_MODEL_LIMITS=''
TEAM_UPDATE_CHECK=0
TEAM_PI_BIN='$TMP/recording-pi'
EOF
  [ "$(tail -n 1 "$H/.pi/team/config.sh")" = "TEAM_PI_BIN='$TMP/recording-pi'" ] || setup_fail "heal 配置末行缺少 TEAM_PI_BIN"
  s_brief "$H" H1 default
  cp -p "$H/.pi/team/config.sh" "$TMP/heal-original"
  # ① --print：同一份预告、一个字节都不写（配置 hash / 备份目录 / 审计 / 身份记录四不变）
  h0="$(sha "$H/.pi/team/config.sh")"; hb0="$(s_backups "$H")"; ha0="$(s_audit "$H")"
  s_run "$H" -- up --print
  check heal-print-rc eq "$RC" 0
  check heal-print-pairs bash -c '[[ "$1" == *"TEAM_AGENT_MODELS dev=vendor/light → TEAM_TASK_MODELS dev=vendor/light"* && "$1" == *"TEAM_DEFAULT_MODEL vendor/base → TEAM_TASK_MODELS default=vendor/base"* && "$1" == *"TEAM_PM_MODEL vendor/pm:high → TEAM_PM_MODEL vendor/pm:high"* ]]' _ "$OUT"
  check heal-print-backup contains "$OUT" 'config-backups/config.sh.pre-0.2.0-'
  check heal-print-restore contains "$OUT" '还原：cp '
  check heal-print-identity-preview contains "$OUT" '身份预告：此前没有启动记录'
  check heal-print-skip-npm contains "$OUT" '--print 下不联网、不写缓存'
  check heal-print-pure bash -c '[ "$1" = "$2" ] && [ "$3" = "$4" ] && [ "$5" = "$6" ] && [ ! -e "$7" ]' _ \
    "$(sha "$H/.pi/team/config.sh")" "$h0" "$(s_backups "$H")" "$hb0" "$(s_audit "$H")" "$ha0" "$H/.pi/team/state/pm-launch.env"
  # ② --no-migrate：不写、拒绝、给出可粘贴命令；粘回去 --dry-run 必须绿（P253 的吸收要求）
  s_run "$H" -- up --no-migrate
  check heal-nomigrate-refused bash -c '[ "$1" != 0 ]' _ "$RC"
  check heal-nomigrate-command contains "$OUT" "--task-models 'dev=vendor/light verify=vendor/strong:high default=vendor/base'"
  check heal-nomigrate-manual-route contains "$OUT" 'config upgrade-models'
  check heal-nomigrate-pure bash -c '[ "$1" = "$2" ] && [ "$3" = "$4" ]' _ \
    "$(sha "$H/.pi/team/config.sh")" "$h0" "$(s_backups "$H")" "$hb0"
  heal_derived="$(printf '%s\n' "$OUT" | awk -F"'" '/^ *--task-models /{print $2}' | head -1)"
  heal_derived_pm="$(printf '%s\n' "$OUT" | awk -F"'" '/^ *--pm-model /{print $2}' | head -1)"
  check heal-nomigrate-derived-nonempty bash -c '[ -n "$1" ] && [ -n "$2" ]' _ "$heal_derived" "$heal_derived_pm"
  s_run "$H" -- config upgrade-models --task-models "$heal_derived" --pm-model "$heal_derived_pm" --dry-run
  check heal-nomigrate-command-pasted eq "$RC" 0
  check heal-nomigrate-paste-pure eq "$(sha "$H/.pi/team/config.sh")" "$h0"
  # ③ 真跑：迁移 + 身份登记 + 启动（rc=0），逐键表、备份、审计、形状号、登记行、派单按类别选模型
  s_run "$H" -- up
  check heal-migrate-rc eq "$RC" 0
  check heal-migrate-pairs bash -c '[[ "$1" == *"TEAM_AGENT_MODELS verify=vendor/strong:high → TEAM_TASK_MODELS verify=vendor/strong:high"* ]]' _ "$OUT"
  check heal-migrate-values eq "$(grep -c "^TEAM_TASK_MODELS='dev=vendor/light verify=vendor/strong:high default=vendor/base'\$" "$H/.pi/team/config.sh" || true)" 1
  check heal-migrate-pm-eq eq "$(grep -c "^TEAM_PM_MODEL='vendor/pm:high'\$" "$H/.pi/team/config.sh" || true)" 1
  check heal-migrate-retired-gone bash -c '! grep -qE "^TEAM_(AGENT_MODELS|DEFAULT_MODEL)=" "$1"' _ "$H/.pi/team/config.sh"
  check heal-migrate-shape-number eq "$(grep -c "^TEAM_CONFIG_VERSION='2'\$" "$H/.pi/team/config.sh" || true)" 1
  check heal-migrate-restore-printed contains "$OUT" '还原：cp '
  check heal-backup-exists eq "$(s_backups "$H")" 1
  check heal-backup-name bash -c 'ls "$1"/.pi/team/state/config-backups/ | grep -q "^config.sh.pre-0.2.0-[0-9]*T[0-9]*Z\$"' _ "$H"
  check heal-backup-bytes bash -c 'cmp -s "$(ls "$1"/.pi/team/state/config-backups/config.sh.pre-* | head -1)" "$2"' _ "$H" "$TMP/heal-original"
  # 备份只保留最新 5 份（备份是恢复手段，不是档案）—— 直接调写入器再写 7 份，数一次。
  ( TEAM_STATE_DIR="$H/.pi/team/state" TEAM_MIGRATION_FROM=1
    for i in 1 2 3 4 5 6 7; do team_config_backup_write "$TMP/heal-original" "2026010${i}T000000Z" >/dev/null || exit 1; done )
  check heal-backup-keeps-five eq "$(s_backups "$H")" 5
  check heal-backup-keeps-newest bash -c 'ls "$1"/.pi/team/state/config-backups/ | sort | head -1 | grep -q "20260104T000000Z"' _ "$H"
  check heal-audit-actor contains "$(tail -1 "$H/.pi/team/state/config.log")" 'actor=up-migration'
  check heal-audit-shape contains "$(tail -1 "$H/.pi/team/state/config.log")" 'TEAM_CONFIG_VERSION'
  check heal-registration-line contains "$OUT" '已登记本次启动身份：model=vendor/pm:high resume_key=default'
  check heal-registration-record bash -c 'grep -qx "model=vendor/pm:high" "$1" && grep -qx "mode=continued" "$1"' _ "$H/.pi/team/state/pm-launch.env"
  s_run "$H" -- config list
  check heal-config-list eq "$RC" 0
  s_run "$H" -- dispatch dev H1 docs/team/tasks/H1-fixture.md --print
  check heal-dispatch-category eq "$RC" 0
  check heal-dispatch-model contains "$OUT" 'category=default model=vendor/base'
  cp -p "$H/.pi/team/config.sh" "$TMP/heal-migrated"
  # ④ 迁移后 --print 给出完整启动预览（不再是迁移预告）
  s_run "$H" -- up --print
  check heal-print-complete contains "$OUT" '完整命令：'
  check heal-print-complete-identity contains "$OUT" '身份预告：记录与当前解析一致'
  check heal-print-complete-no-migration bash -c '! [[ "$1" == *"检测到旧形状配置"* ]]' _ "$OUT"
  # ⑤ 失败关闭：rc 非 0、配置 hash 不变、备份不增、审计不变、点名障碍（design §4）
  #    行前缀 "-" = 先删掉那个键的行（替换而不是制造重复键）。
  heal_refusal() { # <name> <期望命中的障碍文本> <config 变更行…>
    local name="$1" want="$2"; shift 2
    cp -p "$TMP/heal-original" "$H/.pi/team/config.sh"
    local line
    for line in "$@"; do
      case "$line" in
        -*) sed -i "/^${line#-}=/d" "$H/.pi/team/config.sh" ;;
        *) printf '%s\n' "$line" >> "$H/.pi/team/config.sh" ;;
      esac
    done
    local c0 b0 a0
    c0="$(sha "$H/.pi/team/config.sh")"; b0="$(s_backups "$H")"; a0="$(s_audit "$H")"
    s_run "$H" -- up
    check "heal-refuse-$name" bash -c '[ "$1" != 0 ]' _ "$RC"
    check "heal-refuse-$name-named" contains "$OUT" "$want"
    check "heal-refuse-$name-pure" bash -c '[ "$1" = "$2" ] && [ "$3" = "$4" ] && [ "$5" = "$6" ]' _ \
      "$(sha "$H/.pi/team/config.sh")" "$c0" "$(s_backups "$H")" "$b0" "$(s_audit "$H")" "$a0"
  }
  heal_refusal not-locatable-duplicate 'duplicate TEAM_DEFAULT_MODEL' 'TEAM_DEFAULT_MODEL="vendor/other"'
  heal_refusal not-locatable-dynamic 'dynamic/indirect value' '-TEAM_DEFAULT_MODEL' 'TEAM_DEFAULT_MODEL=$(printf vendor/x)'
  heal_refusal invalid-model '不合法' '-TEAM_AGENT_MODELS' 'TEAM_AGENT_MODELS="dev=notamodel"'
  heal_refusal invalid-model-advice '其余已推导出的对可以先手工提交' '-TEAM_AGENT_MODELS' 'TEAM_AGENT_MODELS="dev=notamodel verify=vendor/strong:high"'
  heal_refusal unnormalizable '不是合法类别名' '-TEAM_AGENT_MODELS' 'TEAM_AGENT_MODELS="@=vendor/x"'
  heal_refusal seat-collision '两个席位规范化后都叫类别 dev-1' '-TEAM_AGENT_MODELS' 'TEAM_AGENT_MODELS="Dev-1=vendor/x dev_1=vendor/y"'
  heal_refusal fallback-collision '兜底名与它撞名' '-TEAM_AGENT_MODELS' 'TEAM_AGENT_MODELS="Default=vendor/x"'
  heal_refusal contradictory '非空的新键 TEAM_TASK_MODELS' "TEAM_TASK_MODELS='routine=vendor/x'"
  heal_refusal unknown-shape '形状号是 3' "TEAM_CONFIG_VERSION='3'"
  heal_refusal contradictory-shape '却还有退休键' "TEAM_CONFIG_VERSION='2'"
  # 环境里的退休键：形状已是最新、文件里没有退休键，但环境里有 → 拒绝并给 unset（文件一个字节都不写）
  cp -p "$TMP/heal-migrated" "$H/.pi/team/config.sh"
  c0="$(sha "$H/.pi/team/config.sh")"
  s_run "$H" TEAM_AGENT_MODELS='dev=vendor/x' -- up
  check heal-refuse-env-retired bash -c '[ "$1" != 0 ]' _ "$RC"
  check heal-refuse-env-named contains "$OUT" 'unset TEAM_AGENT_MODELS'
  check heal-refuse-env-pure eq "$(sha "$H/.pi/team/config.sh")" "$c0"
  # ⑥ 新项目必须写形状号（init 与 bootstrap 各一条；翻转里删渲染参数 → 这两条必红）
  s_new_repo "$TMP/heal-init"
  s_run "$TMP/heal-init" -- init --no-skills --session heal-init --agents dev --vcs local --gates true \
    --task-models 'routine=vendor/light' --pm-model 'vendor/pm:high'
  check heal-init-shape-number eq "$(team_config_file_value "$TMP/heal-init/.pi/team/config.sh" TEAM_CONFIG_VERSION)" 2
  s_new_repo "$TMP/heal-boot"
  s_run "$TMP/heal-boot" -- bootstrap --no-pulse --agents dev --task-models 'routine=vendor/light' --pm-model 'vendor/pm:high'
  check heal-bootstrap-shape-number eq "$(team_config_file_value "$TMP/heal-boot/.pi/team/config.sh" TEAM_CONFIG_VERSION)" 2
fi

if has adopt; then
  A="$TMP/adopt"; s_new_repo "$A"
  cat > "$A/.pi/team/config.sh" <<EOF || setup_fail "adopt 配置写入失败"
TEAM_PROJECT='adopt-fixture'
TEAM_SESSION='routing-adopt'
TEAM_PM_WINDOW='pm'
TEAM_DOCS_DIR='docs/team'
TEAM_AGENTS='dev verify'
TEAM_TASK_MODELS='routine=vendor/light default=vendor/base'
TEAM_PM_MODEL='vendor/pm:high'
TEAM_CONFIG_VERSION='2'
TEAM_WORKTREES_DIR='.worktrees'
TEAM_VCS='local'
TEAM_GATES='true'
TEAM_MIN_FREE_SWAP_MB=0
TEAM_MIN_TOTAL_MB=0
TEAM_MIN_AVAIL_MB=0
TEAM_TMP_MIN_FREE_MB=0
TEAM_TMP_MIN_FREE_INODES=0
TEAM_MODEL_LIMITS=''
TEAM_UPDATE_CHECK=0
TEAM_PI_BIN='$TMP/recording-pi'
EOF
  [ "$(tail -n 1 "$A/.pi/team/config.sh")" = "TEAM_PI_BIN='$TMP/recording-pi'" ] || setup_fail "adopt 配置末行缺少 TEAM_PI_BIN"
  s_brief "$A" A1 default
  # ① 缺记录：--print 打印将要登记的那一行，且不建文件（design §7）
  s_run "$A" -- up --print
  check adopt-print-rc eq "$RC" 0
  check adopt-print-preview contains "$OUT" '身份预告：此前没有启动记录；这次启动会登记 model=vendor/pm:high'
  check adopt-print-fresh-note contains "$OUT" '--fresh-pm'
  check adopt-print-no-file bash -c '[ ! -e "$1" ]' _ "$A/.pi/team/state/pm-launch.env"
  # ② 真跑：缺记录 → 登记 + 启动，登记行说明 model/resume_key/mode
  s_run "$A" -- up
  check adopt-register-rc eq "$RC" 0
  check adopt-register-line contains "$OUT" '已登记本次启动身份：model=vendor/pm:high resume_key=default mode=continued'
  check adopt-register-record bash -c 'grep -qx "model=vendor/pm:high" "$1" && grep -qx "resume_key=default" "$1" && grep -qx "mode=continued" "$1"' _ "$A/.pi/team/state/pm-launch.env"
  # ③ 记录存在但不一致：仍拒绝，打印两边（suffix 显式）与哪一处变了，给两条出路；记录字节不变
  rec0="$(sha "$A/.pi/team/state/pm-launch.env")"
  sed -i "s|^TEAM_PM_MODEL=.*|TEAM_PM_MODEL='vendor/pm:low'|" "$A/.pi/team/config.sh"
  s_run "$A" -- up --print
  check adopt-changed-refused bash -c '[ "$1" != 0 ]' _ "$RC"
  check adopt-changed-both-sides bash -c '[[ "$1" == *"记录 model=vendor/pm:high"* && "$1" == *"现在 model=vendor/pm:low"* ]]' _ "$OUT"
  check adopt-changed-names-change contains "$OUT" 'model（记录 vendor/pm:high → 现在 vendor/pm:low）'
  check adopt-changed-fresh-route contains "$OUT" '--fresh-pm'
  check adopt-changed-adopt-route contains "$OUT" '--adopt-pm-identity --yes'
  check adopt-changed-record-pure eq "$(sha "$A/.pi/team/state/pm-launch.env")" "$rec0"
  # ③b PM 正在运行时 adopt 不写记录：运行中的身份就是记录里那一个（政策改动不重启它），这时改记录
  #     等于给「下一次续跑」安排一份跟在跑的会话对不上的身份 —— 拒绝并给两条路，记录逐字节不变。
  s_run "$A" -- up
  check adopt-running-still-runs eq "$RC" 0
  check adopt-running-no-change contains "$OUT" 'PM 在运行'
  rec_run="$(sha "$A/.pi/team/state/pm-launch.env")"
  s_run "$A" -- up --adopt-pm-identity --yes
  check adopt-running-refused bash -c '[ "$1" != 0 ]' _ "$RC"
  check adopt-running-named contains "$OUT" '--adopt-pm-identity：PM 正在运行'
  check adopt-running-record-pure eq "$(sha "$A/.pi/team/state/pm-launch.env")" "$rec_run"
  # 让 PM 停下来（夹具自己的私有 socket 与私有 session），后续 adopt 臂都在「停了」的形态下跑
  s_stop_pm "$A" routing-adopt
  check adopt-running-stopped bash -c '[ "$1" != 0 ]' _ "$RC"
  # ④ adopt 不带 --yes：拒绝并点名旗标，一个字节都不写
  s_run "$A" -- up --adopt-pm-identity
  check adopt-no-yes-refused bash -c '[ "$1" != 0 ]' _ "$RC"
  check adopt-no-yes-names-flag contains "$OUT" '--adopt-pm-identity 需要 --yes'
  check adopt-no-yes-record-pure eq "$(sha "$A/.pi/team/state/pm-launch.env")" "$rec0"
  # ⑤ --print 下 adopt 不写盘（预览承诺）
  s_run "$A" -- up --adopt-pm-identity --yes --print
  check adopt-print-refused bash -c '[ "$1" != 0 ]' _ "$RC"
  check adopt-print-no-write-note contains "$OUT" '--print 不写盘'
  check adopt-print-record-pure eq "$(sha "$A/.pi/team/state/pm-launch.env")" "$rec0"
  # ⑥ adopt --yes 真跑：写记录 + config.log 一行审计 + 声明行；之后同一身份能续
  s_run "$A" -- up --adopt-pm-identity --yes
  check adopt-yes-rc eq "$RC" 0
  check adopt-yes-declaration contains "$OUT" '我声明这次续跑的身份是 model=vendor/pm:low'
  check adopt-yes-record eq "$(grep '^model=' "$A/.pi/team/state/pm-launch.env")" 'model=vendor/pm:low'
  check adopt-yes-audit contains "$(tail -1 "$A/.pi/team/state/config.log")" 'key=pm-launch-identity'
  check adopt-yes-audit-old contains "$(tail -1 "$A/.pi/team/state/config.log")" 'model=vendor/pm:high'
  s_run "$A" -- up --print
  check adopt-follow-continues eq "$RC" 0
  check adopt-follow-identity contains "$OUT" '身份预告：记录与当前解析一致'
  check adopt-follow-command contains "$OUT" '完整命令：'
  # ⑦ 不可读记录：即使给了 --yes 仍拒绝（这个旗标声明值，不认领别人的/坏掉的记录）
  s_stop_pm "$A" routing-adopt   # ⑥ 刚把 PM 起起来；运行中的拒绝是另一条判据（③b 证过）
  printf 'garbage\n' > "$A/.pi/team/state/pm-launch.env"
  bad0="$(sha "$A/.pi/team/state/pm-launch.env")"
  s_run "$A" -- up --adopt-pm-identity --yes
  check adopt-unreadable-refused bash -c '[ "$1" != 0 ]' _ "$RC"
  check adopt-unreadable-named contains "$OUT" '不可读'
  check adopt-unreadable-pure eq "$(sha "$A/.pi/team/state/pm-launch.env")" "$bad0"
  # ⑧ --fresh-pm 语义不变：坏记录也拦不住显式的新会话（回归）
  s_run "$A" -- up --print --fresh-pm
  check adopt-fresh-pm-preview eq "$RC" 0
  check adopt-fresh-pm-judgement contains "$OUT" '会话判定：fresh:--fresh-pm'
fi

if has updatecheck; then
  U="$TMP/updatecheck"; s_new_repo "$U"
  # 本地版本从**被测树**取（产品的 local_v 与缓存里的 LOCAL= 都取 scripts/lib/common.sh 的
  # TEAM_VERSION）；写死字面量会在发布落点时变成「与另一个版本比较」（P319 §4：0.2.0 → 0.3.0）。
  U_LOCAL="$(sed -n 's/^TEAM_VERSION=//p' "$SKILL/scripts/lib/common.sh" | head -1 | tr -d "\"'")"
  [ -n "$U_LOCAL" ] || U_LOCAL="$(sed -n 's/^[[:space:]]*"version":[[:space:]]*"\([^"]*\)".*/\1/p' "$TREE/package.json" | head -1)"
  # 更旧的那个必须**严格小于**本地版本：同主版本、次版本减一（0.3.0 → 0.2.0）；次版本为 0 时退主版本。
  U_OLDER="$(printf '%s\n' "$U_LOCAL" | awk -F. '{ if ($2+0 > 0) printf "%d.%d.0\n", $1, $2-1; else printf "%d.0.0\n", ($1+0 > 0 ? $1-1 : 0) }')"
  cat > "$U/.pi/team/config.sh" <<EOF || setup_fail "updatecheck 配置写入失败"
TEAM_PROJECT='updatecheck-fixture'
TEAM_SESSION='routing-update'
TEAM_PM_WINDOW='pm'
TEAM_DOCS_DIR='docs/team'
TEAM_AGENTS='dev verify'
TEAM_TASK_MODELS='routine=vendor/light default=vendor/base'
TEAM_PM_MODEL='vendor/pm:high'
TEAM_CONFIG_VERSION='2'
TEAM_WORKTREES_DIR='.worktrees'
TEAM_VCS='local'
TEAM_GATES='true'
TEAM_MIN_FREE_SWAP_MB=0
TEAM_MIN_TOTAL_MB=0
TEAM_MIN_AVAIL_MB=0
TEAM_TMP_MIN_FREE_MB=0
TEAM_TMP_MIN_FREE_INODES=0
TEAM_MODEL_LIMITS=''
TEAM_UPDATE_CHECK=1
TEAM_PI_BIN='$TMP/recording-pi'
EOF
  [ "$(tail -n 1 "$U/.pi/team/config.sh")" = "TEAM_PI_BIN='$TMP/recording-pi'" ] || setup_fail "updatecheck 配置末行缺少 TEAM_PI_BIN"
  grep -qxF "TEAM_PI_BIN='$TMP/recording-pi'" "$U/.pi/team/config.sh" || setup_fail "updatecheck 配置缺 TEAM_PI_BIN"
  uc_config0="$(sha "$U/.pi/team/config.sh")"
  [ -x "$TMP/recording-pi" ] || setup_fail "updatecheck 的 recording-pi 不可执行"
  grep -qF "argv.log" "$TMP/recording-pi" || setup_fail "updatecheck 的 recording-pi 内容不对"
  s_brief "$U" U1 default
  mkdir -p "$HOME/.agents/skills" "$TMP/updatecheck-foreign-handover" || setup_fail "updatecheck 异源 handover 目录建不出"
  printf -- '---\nname: handover\ndescription: foreign handover fixture\n---\nforeign\n' > "$TMP/updatecheck-foreign-handover/SKILL.md" \
    || setup_fail "updatecheck 异源 handover 页面写不出"
  ln -s "$TMP/updatecheck-foreign-handover" "$HOME/.agents/skills/handover" || setup_fail "updatecheck 异源 handover 链接建不出"
  check updatecheck-foreign-handover-at-place bash -c '[ -L "$1" ] && [ "$(readlink "$1")" = "$2" ] && [ -f "$2/SKILL.md" ]' _ \
    "$HOME/.agents/skills/handover" "$TMP/updatecheck-foreign-handover"
  uc_links_before="$(find "$HOME/.agents/skills" -mindepth 1 -printf '%P -> %l\n' | LC_ALL=C sort)" \
    || setup_fail "updatecheck 共享链接清单读取失败"
  check updatecheck-links-baseline test -n "$uc_links_before"
  check updatecheck-links-foreign-handover-row contains "$uc_links_before" "handover -> $TMP/updatecheck-foreign-handover"
  # 桩 npm（与既有 fake-bin 同族）：计数 + 按答案文件回答；TEAM_UPDATE_CHECK=0 的零调用是可断言的。
  npm_stub() { # <答案|FAIL|SLEEP30>：写完后当场核实写入、可执行、内容与 PATH 首位，才允许后续调用
    local tmp="$TMP/bin/npm.new" answer="$1"
    rm -f "$tmp" || setup_fail "无法清理旧的 npm 替身临时文件"
    case "$answer" in
      FAIL) printf '#!/usr/bin/env bash\nprintf "call\\n" >> "%s"\nexit 1\n' "$TMP/npm-calls" > "$tmp" ;;
      SLEEP30) printf '#!/usr/bin/env bash\nprintf "call\\n" >> "%s"\nsleep 30\n' "$TMP/npm-calls" > "$tmp" ;;
      *) printf '#!/usr/bin/env bash\nprintf "call\\n" >> "%s"\nprintf "%%s\\n" "%s"\n' "$TMP/npm-calls" "$answer" > "$tmp" ;;
    esac || setup_fail "npm 替身写入失败"
    chmod +x "$tmp" || setup_fail "npm 替身 chmod 失败"
    mv -f "$tmp" "$TMP/bin/npm" || setup_fail "npm 替身替换失败"
    [ -x "$TMP/bin/npm" ] || setup_fail "npm 替身不可执行"
    grep -qF "$TMP/npm-calls" "$TMP/bin/npm" || setup_fail "npm 替身内容不对"
    case "$answer" in
      FAIL) grep -qF 'exit 1' "$TMP/bin/npm" || setup_fail "npm 替身缺少失败分支" ;;
      SLEEP30) grep -qF 'sleep 30' "$TMP/bin/npm" || setup_fail "npm 替身缺少超时分支" ;;
      *) grep -qF -- "$answer" "$TMP/bin/npm" || setup_fail "npm 替身缺少答案 $answer" ;;
    esac
    [ "$(PATH="$TMP/bin:$PATH" command -v npm)" = "$TMP/bin/npm" ] || setup_fail "npm 替身未排在 PATH 首位"
  }
  npm_calls() { [ -f "$TMP/npm-calls" ] && wc -l < "$TMP/npm-calls" | tr -d ' ' || printf '0'; }
  npm_stub 9.9.9; : > "$TMP/npm-calls" || setup_fail "无法清空 npm 调用日志"
  check updatecheck-npm-stub-first-on-path eq "$(PATH="$TMP/bin:$PATH" command -v npm)" "$TMP/bin/npm"
  check updatecheck-npm-stub-marker grep -qF "$TMP/npm-calls" "$TMP/bin/npm"
  s_run "$U" -- up
  check updatecheck-start-rc eq "$RC" 0
  check updatecheck-start-decision contains "$OUT" 'PM 已启动'
  uc_notice_lines="$(printf '%s\n' "$OUT" | grep -F 'is installed; npm has ')"
  uc_notice_count="$(printf '%s\n' "$OUT" | grep -cF 'is installed; npm has ')"
  # 指示行要求：本地/线上版本、不自动安装、首次可选 team install 在命令前；npm 升级命令完整占据行尾。
  uc_notice_command="$(printf '%s\n' "$uc_notice_lines" | awk '{i=index($0,"npm i -g "); if(i){print substr($0,i)}}')"
  uc_notice_prefix="$(printf '%s\n' "$uc_notice_lines" | awk '{i=index($0,"npm i -g "); if(i){print substr($0,1,i-1)}}')"
  check updatecheck-notice-exactly-one-line eq "$uc_notice_count" 1
  check updatecheck-notice-local-version contains "$uc_notice_lines" "i teamsmith $U_LOCAL is installed"
  check updatecheck-notice-npm-version contains "$uc_notice_lines" "npm has 9.9.9"
  check updatecheck-notice-no-auto-install contains "$uc_notice_lines" "this tool never installs itself"
  check updatecheck-notice-first-optional contains "$uc_notice_prefix" "Optional first-time shared discovery"
  check updatecheck-notice-first-team-install contains "$uc_notice_prefix" "team install"
  check updatecheck-notice-command-suffix eq "$uc_notice_command" "npm i -g teamsmith@9.9.9 --registry https://registry.npmjs.org"
  # 完整输出（不只筛出的行）不得夹带旧脚本或第二份 npm 升级建议。
  check updatecheck-notice-no-old-script bash -c '! printf "%s\n" "$1" | grep -qE "install\.sh|&&[[:space:]]*(bash|npm|team)"' _ "$OUT"
  check updatecheck-notice-single-npm-upgrade eq "$(printf '%s\n' "$OUT" | grep -oF 'npm i -g teamsmith@' | grep -c .)" 1
  check updatecheck-notice-single-team-install eq "$(printf '%s\n' "$OUT" | grep -oF 'team install' | grep -c .)" 1
  check updatecheck-notice-links-unchanged eq "$(find "$HOME/.agents/skills" -mindepth 1 -printf '%P -> %l\n' | LC_ALL=C sort)" "$uc_links_before"
  check updatecheck-first-call eq "$(npm_calls)" 1
  check updatecheck-cache-written bash -c 'grep -q "^LATEST=9.9.9\$" "$1" && grep -q "^LOCAL=$2\$" "$1" && grep -q "^CHECKED_AT=[0-9]*\$" "$1"' _ "$U/.pi/team/state/update-check.env" "$U_LOCAL"
  # 新鲜缓存：再跑两次，零调用（TTL 24h 内不重复联网），但仍打同一行（缓存里的结论）
  fresh0="$(npm_calls)"
  s_run "$U" -- up; check updatecheck-fresh-rc eq "$RC" 0
  check updatecheck-fresh-decision contains "$OUT" 'PM 在运行'
  s_run "$U" -- up; check updatecheck-fresh-rc2 eq "$RC" 0
  check updatecheck-fresh-zero-calls eq "$(npm_calls)" "$fresh0"
  check updatecheck-cached-line contains "$OUT" 'npm has 9.9.9'
  # 其余四种回答：过期缓存 → 各查一次、一声不响（相同/更旧/报错/解析不出）
  u_arm() { # <答案|FAIL> <名称> [env…]
    local answer="$1" name="$2"; shift 2
    printf 'CHECKED_AT=1\nLATEST=9.9.9\nLOCAL=%s\n' "$U_LOCAL" > "$U/.pi/team/state/update-check.env" || setup_fail "无法写 updatecheck 缓存样本"
    npm_stub "$answer"
    local n0; n0="$(npm_calls)"
    s_run "$U" "$@" -- up
    UCALLS=$(( $(npm_calls) - n0 )); UOUT="$OUT"; URC="$RC"
    check "updatecheck-$name-rc" eq "$URC" 0
    check "updatecheck-$name-decision" contains "$UOUT" 'PM 在运行'
    check "updatecheck-$name-silent" bash -c '! [[ "$1" == *"npm has"* ]]' _ "$UOUT"
  }
  u_arm "$U_LOCAL" same; check updatecheck-same-one-call eq "$UCALLS" 1
  u_arm "$U_OLDER" older; check updatecheck-older-one-call eq "$UCALLS" 1
  u_arm FAIL failing;     check updatecheck-failing-one-call eq "$UCALLS" 1
  check updatecheck-failing-cache bash -c 'grep -q "^LATEST=-\$" "$1"' _ "$U/.pi/team/state/update-check.env"
  u_arm not-a-version unparsable; check updatecheck-unparsable-one-call eq "$UCALLS" 1
  # TEAM_UPDATE_CHECK=0：连查询都不发生，缓存一个字节都不动
  printf 'CHECKED_AT=1\nLATEST=9.9.9\nLOCAL=%s\n' "$U_LOCAL" > "$U/.pi/team/state/update-check.env" || setup_fail "无法写 updatecheck 缓存样本"
  cache0="$(sha "$U/.pi/team/state/update-check.env")"; dis0="$(npm_calls)"
  npm_stub 9.9.9
  s_run "$U" TEAM_UPDATE_CHECK=0 -- up
  check updatecheck-disabled-rc eq "$RC" 0
  check updatecheck-disabled-decision contains "$OUT" 'PM 在运行'
  check updatecheck-disabled-zero-calls eq "$(npm_calls)" "$dis0"
  check updatecheck-disabled-cache-pure eq "$(sha "$U/.pi/team/state/update-check.env")" "$cache0"
  check updatecheck-disabled-silent bash -c '! [[ "$1" == *"npm has"* ]]' _ "$OUT"
  # 有界：桩 npm 挂住 30s → 查询必须在 2s 上限内被放弃（静默、rc 与启动决策不变）
  npm_stub SLEEP30
  printf 'CHECKED_AT=1\nLATEST=9.9.9\nLOCAL=%s\n' "$U_LOCAL" > "$U/.pi/team/state/update-check.env" || setup_fail "无法写 updatecheck 缓存样本"
  uc0="$(npm_calls)"; ut0="$(date +%s)"
  s_run "$U" -- up
  ut1="$(date +%s)"
  check updatecheck-bounded-rc eq "$RC" 0
  check updatecheck-bounded-decision contains "$OUT" 'PM 在运行'
  check updatecheck-bounded-silent bash -c '! [[ "$1" == *"npm has"* ]]' _ "$OUT"
  check updatecheck-bounded-called eq "$(( $(npm_calls) - uc0 ))" 1
  # P316：不判秒数；桩挂 30s 而命令返回，本身就证明它没被拖住（rc/决策/缓存三条已断言）。
  printf '  \033[2m· 参考 updatecheck-bounded：用时 %ss（不判快慢）\033[0m\n' "$((ut1 - ut0))"
  # --print：不联网、不写缓存，并说明跳过了检查
  printf 'CHECKED_AT=1\nLATEST=9.9.9\nLOCAL=%s\n' "$U_LOCAL" > "$U/.pi/team/state/update-check.env" || setup_fail "无法写 updatecheck 缓存样本"
  cache0="$(sha "$U/.pi/team/state/update-check.env")"; pr0="$(npm_calls)"
  npm_stub 9.9.9
  s_run "$U" -- up --print
  check updatecheck-print-rc eq "$RC" 0
  check updatecheck-print-skip contains "$OUT" '--print 下不联网、不写缓存'
  check updatecheck-print-zero-calls eq "$(npm_calls)" "$pr0"
  check updatecheck-print-cache-unchanged eq "$(sha "$U/.pi/team/state/update-check.env")" "$cache0"
  check updatecheck-config-unchanged eq "$(sha "$U/.pi/team/config.sh")" "$uc_config0"
  check updatecheck-links-unchanged-all eq "$(find "$HOME/.agents/skills" -mindepth 1 -printf '%P -> %l\n' | LC_ALL=C sort)" "$uc_links_before"
  rm -f "$TMP/bin/npm" || setup_fail "无法清理 npm 替身"
fi

# 收尾：私有通道如果是**本段**装的，就还原 PATH 并撤掉包装 —— 别把它留给后续（flip 套件会以子进程
# 重跑本套件，继承的 PATH 里留着指向上一轮 socket 的包装，同样会递归）。
if [ "${STARTUP_TMUX_OWN:-0}" = 1 ]; then
  export PATH="$STARTUP_PATH0"
  rm -f "$TMP/bin/tmux"
fi

if has flip; then
  CORE='policy,machine,init,config,upgrade,dispatch,resume,transaction,limits,preview,sid-readers,pm,heal,adopt,updatecheck,boundary'
  # P358's shared arm budget stays unchanged. Its historical 842s template-shadow
  # reading preceded P468's parameters selection; it is not a reading of this
  # replacement. The timeout distinguishes an unfinished child from intended red,
  # never judges performance; the section-level 7200s budget is unchanged too.
  FLIP_ARM_BUDGET=1800
  # 撞上限只是 rc=124（1 是「它自己判红」）。超时必须是一条**点名**的红：只留 rc=124 就把「哪条臂、
  # 用满多少秒」留给下一个人去猜，那正是同一类问题的下一次复发（P358）。
  flip_arm_budget_red() { # <tag> <elapsed-seconds>
    FAIL=$((FAIL+1))
    printf 'FAIL flip-%s-arm-budget 臂 %s 用满臂预算 %ss（实跑 %ss）仍未出结果 —— 这是「它没跑完」，不是「它红了」\n' \
      "$1" "$1" "$FLIP_ARM_BUDGET" "$2"
  }
  # One full normal baseline; each red arm has its own copy. The two resplit
  # and five parameter arms observe healthy/restored on that same copy.
  flip_run() {
    local tag="$1" tree="$2" groups="$3" rc=0 started ended
    started="$(date +%s)"
    TEAM_ROUTING_TREE="$tree" TEAM_ROUTING_EVIDENCE="$TMP/flip-evidence/$tag" timeout "$FLIP_ARM_BUDGET" bash "$here/task-model-routing.sh" --select "$groups" > "$TMP/flip-$tag.log" 2>&1 || rc=$?
    ended="$(date +%s)"
    printf 'CONTROL %s rc=%s elapsed=%ss budget=%ss log=%s\n' "$tag" "$rc" "$((ended - started))" "$FLIP_ARM_BUDGET" "$TMP/flip-$tag.log"
    tail -4 "$TMP/flip-$tag.log"
    [ "$rc" != 124 ] || flip_arm_budget_red "$tag" "$((ended - started))"
    FLIP_RC="$rc"
  }
  flip_run baseline "$TREE" "$CORE"
  check flip-baseline-green eq "$FLIP_RC" 0
  if [ "$FLIP_RC" = 0 ]; then
    for mutation in unmapped-override required-categories fingerprint expanding-quote recovery-drift partial-publication unknown-as-zero latest-shell latest-monitor pm-fallback pm-publication extra-shadow template-shadow template-unbound template-roles monitor-record-drift literal-shell-expansion pm-literal-resplit worker-literal-resplit identity-overclaim init-legacy-proceeds template-retired-key migration-row-removed no-backup no-shape-number missing-record-refused adopt-ignores-yes updatecheck-equal-prints updatecheck-ignores-off updatecheck-print-writes-cache legacy-route-placeholder; do
      case "$mutation" in
        unmapped-override) groups=dispatch ;;
        required-categories) groups=policy,config,upgrade,dispatch ;;
        identity-overclaim) groups=dispatch,limits ;;
        fingerprint|expanding-quote) groups=config ;;
        recovery-drift) groups=resume ;;
        partial-publication) groups=transaction ;;
        unknown-as-zero) groups=limits ;;
        latest-shell|latest-monitor) groups=sid-readers ;;
        pm-fallback) groups=pm ;;
        pm-publication) groups=dispatch,pm ;;
        extra-shadow|template-shadow|template-unbound|template-roles|literal-shell-expansion) groups=parameters ;;
        pm-literal-resplit) groups=argv-pm ;;
        worker-literal-resplit) groups=argv-worker ;;
        monitor-record-drift) groups=sid-readers ;;
        init-legacy-proceeds|template-retired-key) groups=init ;;
        migration-row-removed|no-backup|no-shape-number) groups=heal ;;
        missing-record-refused|adopt-ignores-yes) groups=adopt ;;
        updatecheck-equal-prints|updatecheck-ignores-off|updatecheck-print-writes-cache) groups=updatecheck ;;
        legacy-route-placeholder) groups=init ;;
      esac
      scratch="$TMP/mutants/$mutation"; mkdir -p "$scratch/skills/teamsmith"; touch "$scratch/.routing-mutant"
      # P320/V62：拷贝源目录叫 extension（单数），产品 init 从 $TEAM_SKILL_DIR/extension/team.ts 装扩展；
      # 之前写成 extensions，既有 `[ ! -d ]` 判据就把它们跳过，变异体缺扩展、bootstrap 先报“找不到可安装的扩展源”，
      # 抢在目标拒绝之前失败。只纠正目录名，不加兜底。
      for source_dir in scripts references templates extension; do
        [ ! -d "$SKILL/$source_dir" ] || cp -a "$SKILL/$source_dir" "$scratch/skills/teamsmith/"
      done
      before="$(find "$scratch/skills/teamsmith/scripts" -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -d' ' -f1)"
      case "$mutation" in pm-literal-resplit|worker-literal-resplit|extra-shadow|template-shadow|template-unbound|template-roles|literal-shell-expansion)
        flip_run "$mutation-healthy" "$scratch" "$groups"
        check "flip-$mutation-healthy" eq "$FLIP_RC" 0 ;;
      esac
      python3 "$here/lib/model-routing-flips.py" "$scratch" "$mutation" > "$TMP/mutation-$mutation.json"
      check "flip-$mutation-target-matched" eq "$?" 0
      check "flip-$mutation-shape-valid" bash -c 'for file in "$1"/scripts/lib/*.sh; do bash -n "$file" || exit; done; node --check "$1/scripts/monitor.mjs"' _ "$scratch/skills/teamsmith"
      flip_run "$mutation" "$scratch" "$groups"
      check "flip-$mutation-red" eq "$FLIP_RC" 1
      check "flip-$mutation-named-assertion" grep -q '^FAIL ' "$TMP/flip-$mutation.log"
      case "$mutation" in
        required-categories)
          check flip-required-categories-policy grep -q '^FAIL policy-custom-vocabulary-only$' "$TMP/flip-$mutation.log"
          check flip-required-categories-writer grep -q '^FAIL map-custom-vocabulary-write$' "$TMP/flip-$mutation.log"
          check flip-required-categories-upgrade grep -q '^FAIL upgrade-custom-vocabulary$' "$TMP/flip-$mutation.log"
          check flip-required-categories-selection grep -q '^FAIL new-selection-custom-vocabulary$' "$TMP/flip-$mutation.log" ;;
        identity-overclaim)
          check flip-identity-overclaim-record grep -q '^FAIL publication-record:model-only$' "$TMP/flip-$mutation.log"
          check flip-identity-overclaim-argv grep -q '^FAIL publication-record-equals-argv:model-only$' "$TMP/flip-$mutation.log"
          check flip-identity-overclaim-opaque grep -q '^FAIL publication-record:opaque$' "$TMP/flip-$mutation.log"
          check flip-identity-overclaim-claim grep -q '^FAIL publication-claim-gap:model-only$' "$TMP/flip-$mutation.log" ;;
        extra-shadow) check flip-extra-shadow-specific-model grep -q '^FAIL parameter-extra-refused:model$' "$TMP/flip-$mutation.log" ;;
        template-shadow) check flip-template-shadow-specific-worker grep -q '^FAIL parameter-template-refused:worker:all-hardcoded:continued$' "$TMP/flip-$mutation.log"
          check flip-template-shadow-specific-pm grep -q '^FAIL parameter-template-refused:pm:provider:fresh$' "$TMP/flip-$mutation.log" ;;
        template-unbound)
          check flip-unbound-worker-positional grep -q '^FAIL parameter-template-refused:worker:positional-model:continued$' "$TMP/flip-$mutation.log"
          check flip-unbound-worker-data grep -q '^FAIL parameter-template-refused:worker:data-sid:continued$' "$TMP/flip-$mutation.log"
          check flip-unbound-pm-positional grep -q '^FAIL parameter-template-refused:pm:positional-model:continued$' "$TMP/flip-$mutation.log"
          check flip-unbound-pm-data grep -q '^FAIL parameter-template-refused:pm:data-provider:fresh$' "$TMP/flip-$mutation.log" ;;
        template-roles)
          check flip-role-worker-selector-as-data grep -q '^FAIL parameter-role-refused:worker:model:--skill$' "$TMP/flip-$mutation.log"
          check flip-role-pm-selector-as-data grep -q '^FAIL parameter-role-refused:pm:provider:--skill$' "$TMP/flip-$mutation.log"
          check flip-role-pm-resume-data grep -q '^FAIL parameter-resume-role-refused:--skill --continue$' "$TMP/flip-$mutation.log" ;;
        monitor-record-drift) check flip-monitor-record-drift-specific-nonce grep -q '^FAIL reader-monitor-unavailable:nonce$' "$TMP/flip-$mutation.log" ;;
        literal-shell-expansion)
          check flip-literal-shell-specific-worker-template grep -q '^FAIL parameter-expansion-refused:worker-template:model-glob$' "$TMP/flip-$mutation.log"
          check flip-literal-shell-specific-pm-template grep -q '^FAIL parameter-expansion-refused:pm-template:model-glob$' "$TMP/flip-$mutation.log"
          check flip-literal-shell-specific-shared-extra grep -q '^FAIL parameter-expansion-refused:shared-extra:model-glob$' "$TMP/flip-$mutation.log" ;;
        pm-literal-resplit)
          check flip-pm-resplit-specific-extra grep -q '^FAIL pm-expansion-literal-argv:extra$' "$TMP/flip-$mutation.log"
          check flip-pm-resplit-specific-resume grep -q '^FAIL pm-resume-literal-argv:builtin$' "$TMP/flip-$mutation.log" ;;
        worker-literal-resplit)
          check flip-worker-resplit-specific-extra grep -q '^FAIL worker-expansion-literal-argv:extra$' "$TMP/flip-$mutation.log" ;;
        init-legacy-proceeds)
          check flip-init-legacy-proceeds-plain grep -q '^FAIL init-legacy-plain-refused$' "$TMP/flip-$mutation.log"
          check flip-init-legacy-proceeds-force grep -q '^FAIL init-legacy-force-refused$' "$TMP/flip-$mutation.log"
          # P377：**非 --print** 的 bootstrap 在变异 scratch 上不能按 rc 判红。scratch 只拷
          # scripts/references/templates/extension（不看 SKILL.md、也不带 teamsmith-init / handover），
          # 不是可安装的 skill 源：闸门一拆，bootstrap 过了策略闸门就在装 skill 处 rc=1
          # （`✗ 技能源不合法：… 没有 SKILL.md`）。于是 `init-legacy-bootstrap-refused`（只看
          # rc≠0）在变异体上假绿、在**控制与变异两侧都绿**，这条臂点不到名（0.3.4 冻结门的唯一红）。
          # 闸门被拆掉后同一路径上**真的消失**的是拒绝输出里的推导路线 —— 用它做命名断言；
          # rc 侧的翻转由不装 skill 的 --print 路径证明（变异体 rc=0 → 拒绝断言红）。
          check flip-init-legacy-proceeds-bootstrap grep -q '^FAIL init-legacy-bootstrap-derived$' "$TMP/flip-$mutation.log"
          check flip-init-legacy-proceeds-bootstrap-startup grep -q '^FAIL init-legacy-bootstrap-startup-route$' "$TMP/flip-$mutation.log"
          check flip-init-legacy-proceeds-print grep -q '^FAIL init-legacy-print-refused$' "$TMP/flip-$mutation.log" ;;
        template-retired-key)
          check flip-template-retired-key-specific grep -q '^FAIL init-fresh-no-retired-key$' "$TMP/flip-$mutation.log" ;;
        migration-row-removed)
          check flip-migration-row-removed-specific grep -q '^FAIL heal-print-rc$' "$TMP/flip-$mutation.log" ;;
        no-backup)
          check flip-no-backup-specific grep -q '^FAIL heal-backup-exists$' "$TMP/flip-$mutation.log" ;;
        no-shape-number)
          # 文件没写出也会报同名 FAIL；只认本轮导出的配置里实际留下的模板占位符。
          flip_unrendered_version() {
            local assertion="$1" project="$2" version
            local -a configs=("$TMP/flip-evidence/$mutation"/*/"$project/.pi/team/config.sh")
            grep -Fxq "FAIL $assertion" "$TMP/flip-$mutation.log" || return 1
            [ "${#configs[@]}" -eq 1 ] && [ -f "${configs[0]}" ] || return 1
            version="$(team_config_file_value "${configs[0]}" TEAM_CONFIG_VERSION)" || return 1
            [ "$version" = '{{CONFIG_VERSION}}' ] || return 1
            printf 'CONTROL %s TEAM_CONFIG_VERSION=%s\n' "$assertion" "$version"
          }
          check flip-no-shape-number-init flip_unrendered_version heal-init-shape-number heal-init
          check flip-no-shape-number-bootstrap flip_unrendered_version heal-bootstrap-shape-number heal-boot ;;
        missing-record-refused)
          check flip-missing-record-refused-specific grep -q '^FAIL adopt-print-rc$' "$TMP/flip-$mutation.log" ;;
        adopt-ignores-yes)
          check flip-adopt-ignores-yes-specific grep -q '^FAIL adopt-no-yes-refused$' "$TMP/flip-$mutation.log" ;;
        updatecheck-equal-prints)
          check flip-updatecheck-equal-specific grep -q '^FAIL updatecheck-same-silent$' "$TMP/flip-$mutation.log" ;;
        updatecheck-ignores-off)
          check flip-updatecheck-off-specific grep -q '^FAIL updatecheck-disabled-zero-calls$' "$TMP/flip-$mutation.log" ;;
        updatecheck-print-writes-cache)
          check flip-updatecheck-print-specific grep -q '^FAIL updatecheck-print-cache-unchanged$' "$TMP/flip-$mutation.log" ;;
        legacy-route-placeholder)
          check flip-legacy-route-init grep -q '^FAIL init-legacy-plain-derived$' "$TMP/flip-$mutation.log"
          check flip-legacy-route-bootstrap grep -q '^FAIL init-legacy-bootstrap-derived$' "$TMP/flip-$mutation.log"
          check flip-legacy-route-write-path grep -q '^FAIL init-legacy-config-set-derived$' "$TMP/flip-$mutation.log"
          check flip-legacy-route-paste grep -q '^FAIL init-paste-derived-exact$' "$TMP/flip-$mutation.log" ;;
      esac
      case "$mutation" in
        extra-shadow|template-shadow|template-unbound|template-roles|literal-shell-expansion)
          cp -p "$SKILL/scripts/lib/common.sh" "$scratch/skills/teamsmith/scripts/lib/common.sh" ;;
        *) cp -a "$SKILL/scripts/." "$scratch/skills/teamsmith/scripts/" ;;
      esac
      restored="$(find "$scratch/skills/teamsmith/scripts" -type f -print0 | sort -z | xargs -0 sha256sum | sha256sum | cut -d' ' -f1)"
      check "flip-$mutation-source-restored" eq "$restored" "$before"
      printf 'CONTROL %s source_before=%s source_restored=%s\n' "$mutation" "$before" "$restored"
      case "$mutation" in pm-literal-resplit|worker-literal-resplit|extra-shadow|template-shadow|template-unbound|template-roles|literal-shell-expansion)
        flip_run "$mutation-restored" "$scratch" "$groups"
        check "flip-$mutation-restored" eq "$FLIP_RC" 0 ;;
      esac
    done
  fi
fi
printf '\nRESULT pass=%s fail=%s selected=%s\n' "$PASS" "$FAIL" "$SELECT"
[ "$FAIL" = 0 ]
