#!/usr/bin/env bash
# install-shape.sh — headless fixtures for the npm bin entry and the project-local skill install (P40).
#
#   bash skills/teamsmith/tests/install-shape.sh                    # every section
#   bash skills/teamsmith/tests/install-shape.sh install conflict   # selected sections
#   TEAM_INSTALL_KEEP=1 bash ...                                   # keep the fixture directory
#   TEAM_INSTALL_TREE=<tree> bash ...                              # run against another checkout (the flip section builds scratch trees)
#   TEAM_INSTALL_OLD_PACKAGE_FILES=<list> bash ...                 # feed a recorded old package manifest to the existing flip check
#
# Sections: surfaces install conflict shell pack doctor extension flip
# Exit: 0 green; ordinary assertions 1; setup 3; required pack/flip steps retain their original nonzero status.
#
# Nothing here touches the caller's project: every fixture is a fresh git repo under $TMPDIR, the caller's
# TEAM_*/TMUX identity is stripped first, and no tmux or pi process is started. The doctor section uses a
# stub `pi` on PATH so its assertions are about the install row, not about the host's agent CLI.
set -uo pipefail

# ── 身份隔离（必须最先做）：绝不继承调用者的团队身份 ──────────────────────────────
# （自己声明的树参数先存下来：下面的清理会把 TEAM_* 全清掉）
_tree_arg="${TEAM_INSTALL_TREE:-}"
_old_package_files_arg="${TEAM_INSTALL_OLD_PACKAGE_FILES:-}"
_keep_arg="${TEAM_INSTALL_KEEP:-0}"
_tmpkeep="${TEAM_TMP_KEEP:-}"
while IFS='=' read -r _v _; do
  case "$_v" in TEAM_*) unset "$_v" 2>/dev/null || true ;; esac
done < <(env)
unset _v 2>/dev/null || true
unset TMUX TMUX_PANE 2>/dev/null || true

here="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# P53：临时根的唯一创建者（${TMPDIR:-/tmp} + owned 家族 + 回收）
. "$here/lib/tmp-root.sh"
tree="${_tree_arg:-$(cd -P "$here/../../.." && pwd)}"
team_cli="$tree/skills/teamsmith/scripts/team"
wrapper="$tree/bin/team.mjs"

[ -f "$team_cli" ] || { printf 'install-shape: 没有 CLI：%s\n' "$team_cli" >&2; exit 3; }

[ -n "$_tmpkeep" ] && export TEAM_TMP_KEEP="$_tmpkeep"
keep="$_keep_arg"
[ "$keep" = "1" ] && export TEAM_TMP_KEEP=1
tmp="$(tmp_root_create install-shape)" || exit 3
# P577 / V254 W4：脚本级私有 HOME 与 npm 缓存/配置，打包与安装绝不继承调用方环境。
export HOME="$tmp/home"; mkdir -p "$HOME" || exit 3
export NPM_CONFIG_CACHE="$tmp/npm-cache"; mkdir -p "$NPM_CONFIG_CACHE" || exit 3
export NPM_CONFIG_USERCONFIG="$tmp/npmrc"; : > "$NPM_CONFIG_USERCONFIG" || exit 3
export XDG_CONFIG_HOME="$tmp/xdg-config" XDG_CACHE_HOME="$tmp/xdg-cache"
mkdir -p "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" || exit 3
PASS=0
FAIL=0
SKIP=0

cleanup() {
  [ "${BASHPID:-$$}" = "$$" ] || return 0
  if [ "$keep" = "1" ]; then printf '\n保留夹具目录：%s\n' "$tmp"
  else tmp_root_reap_all; fi
}
trap cleanup EXIT

section() { printf '\n\033[1m== %s ==\033[0m\n' "$1"; }
ok()  { printf '  \033[32m✓\033[0m %s\n' "$1"; PASS=$((PASS + 1)); }
bad() {
  printf '  \033[31m✗\033[0m %s\n' "$1"; FAIL=$((FAIL + 1))
  if [ "${REQUIRED_MODE:-0}" = "1" ]; then
    printf '  必要检查失败，停止后续打包、安装与反例。\n' >&2
    exit 1
  fi
}
required_fail() { # <步骤> <原退出> [详细输出]：主进程保留具体失败与原状态
  local label="$1" rc="$2" details="${3:-}"
  [ "$rc" -ne 0 ] || rc=1
  printf '  \033[31m✗\033[0m %s（rc=%s）\n' "$label" "$rc" >&2
  [ -z "$details" ] || printf '%s\n' "$details" >&2
  FAIL=$((FAIL + 1))
  exit "$rc"
}
skip() { printf '  \033[33mSKIP\033[0m %s\n' "$1"; SKIP=$((SKIP + 1)); }
assert_eq() { [ "$2" = "$3" ] && ok "$1" || bad "$1（期望 [$3]，实际 [$2]）"; }
assert_has() { grep -qF -- "$2" "$1" 2>/dev/null && ok "$3" || bad "$3（$1 里找不到 [$2]）"; }
assert_not() { grep -qF -- "$2" "$1" 2>/dev/null && bad "$3（不该出现 [$2]）" || ok "$3"; }
assert_file() { [ -f "$1" ] && ok "$2" || bad "$2（缺 $1）"; }
assert_not_file() { [ ! -e "$1" ] && [ ! -L "$1" ] && ok "$2" || bad "$2（$1 不该存在）"; }
assert_link_to() { [ -L "$1" ] && [ "$(readlink -f "$1" 2>/dev/null)" = "$2" ] && ok "$3" \
  || bad "$3（$1 → $(readlink -f "$1" 2>/dev/null || echo '不是软链')，期望 $2）"; }

SECTIONS=("$@")
[ "${#SECTIONS[@]}" -gt 0 ] || SECTIONS=(surfaces install conflict shell pack doctor extension flip)
want() { local s; for s in "${SECTIONS[@]}"; do [ "$s" = "$1" ] && return 0; done; return 1; }

# ---------------------------------------------------------------- helpers
git_new() { # <dir>：新 git 仓库（一个空提交）
  mkdir -p "$1"
  ( cd "$1" && git init -q -b main && git config user.email c@teamsmith && git config user.name c \
      && git commit -q --allow-empty -m init ) >/dev/null 2>&1
}

run_tree() { # <tree> <repo> <team args...>：在夹具仓库里跑那棵树的 CLI
  local t="$1" d="$2"; shift 2
  ( cd "$d" && bash "$t/skills/teamsmith/scripts/team" "$@" 2>&1 )
}

init_proj() { # <tree> <repo> [extra init args...]
  local t="$1" p="$2"; shift 2
  run_tree "$t" "$p" init --session "$(basename "$p")" --agents "dev verify" --vcs local --gates true \
    --task-models 'routine=deepseek/deepseek-flash analysis=xai/grok-4.6 verify=kimi-coding/k3-256k' \
    --pm-model 'deepseek/deepseek-flash' "$@"
}

paths_of() { local t="$1" d="$2"; ( cd "$d" && bash "$t/skills/teamsmith/scripts/team" paths 2>&1 ); }

assert_isolated() { # <tree> <repo>：任何写盘命令之前，先证明 team 认的是夹具仓库
  local out; out="$(paths_of "$1" "$2")"
  case "$out" in
    *"\"main_root\": \"$2\""*) ok "身份隔离：team paths 认的是夹具仓库 $(basename "$2")" ;;
    *) bad "身份隔离失败（写盘前必须证明）：$out" ;;
  esac
}

files_hash() { # <dir>：目录内容指纹（只算普通文件，软链不跟随）
  ( cd "$1" 2>/dev/null && find . -type f -exec sha256sum {} + 2>/dev/null | sort | sha256sum | awk '{print $1}' )
}
file_hash() { sha256sum "$1" 2>/dev/null | awk '{print $1}'; }

inbox_hash() { # <仓库>：真实仓库收件箱指纹（M7.2 的反向守卫：夹具不许往真账本喂幻影待办）
  ( cd "$1" 2>/dev/null || return 0
    find docs/team/inbox -type f 2>/dev/null | sort \
      | while IFS= read -r f; do sha256sum "$f"; done | sha256sum | awk '{print $1}'
  )
}
# P360 实测（2026-10-22）：指纹比对在**活着的项目**上必然红 —— 收件箱由投递机制与巡检持续写入，
# 跟夹具一点关系都没有（那条红在我自己跑的三次里出现两次，另一次恰好在投递间隙）。判据的本意是
# 「夹具不许往真账本喂幻影待办」，所以判它自己留下的痕迹：本轮私有临时根路径出现在真实收件箱里。
inbox_fixture_leaks() { # <仓库> <本轮私有根>：真实收件箱里出现本轮夹具路径的行数
  ( cd "$1" 2>/dev/null || return 0
    find docs/team/inbox -type f 2>/dev/null | sort \
      | while IFS= read -r f; do grep -hF -- "${2:-/nonexistent}" "$f" 2>/dev/null; done | wc -l | tr -d ' '
  )
}

# ── 版本锚点（P218）：唯一来源 = 那棵树自己的 common.sh（TEAM_VERSION），本文件里不出现版本字面量 ──
# 现场（P214）：这四处改坏副本的 sed 原来写死成当时的版本号（`1.42.0`）；版本改成 0.1.0 后 sed 空转 → 副本没被改坏 →
# 五条断言连带红，而 flip ③ 的红侧成了橡皮章（它红是因为前提不成立，证明不了「warn 被静默」）。
# 纪律：改坏之后必须**回读**证明版本真的与运行版本不同；不成立就报「夹具没生效」并停（exit 3），
# 不许继续往下跑 —— 假红之后跟着的每一条绿都没有意义。
fail_setup() { # <原因>：夹具前提不成立 —— 响亮、非 0（3 = setup failure，见文件头），不往下跑
  printf '\033[31m✗ 夹具没生效（setup）\033[0m %s\n' "$*" >&2
  [ "${BASHPID:-$$}" = "$$" ] \
    || printf '  注意：在子 shell 里（$(…)/管道）被调用 —— exit 只杀子 shell，父进程会继续跑。\n' >&2
  exit 3
}
tree_version() { # <tree> → 该树的运行版本（TEAM_VERSION，唯一来源）
  local t="$1" v
  v="$(sed -n 's/^TEAM_VERSION="\([^"]*\)"[[:space:]]*$/\1/p' \
       "$t/skills/teamsmith/scripts/lib/common.sh" 2>/dev/null | head -1)"
  [ -n "$v" ] || fail_setup "读不到 TEAM_VERSION（$t/skills/teamsmith/scripts/lib/common.sh）"
  case "$v" in *[!A-Za-z0-9._+-]*) fail_setup "运行版本含 sed 元字符：[$v]" ;; esac
  printf '%s' "$v"
}
skill_md_version_of() { # <skill 目录> → frontmatter 的 version（与产品 team_skill_md_version 同一读法）
  awk '
    /^---[[:space:]]*$/ { n++; if (n == 2) exit 0; next }
    n == 1 && /^[[:space:]]+version:[[:space:]]*/ {
      sub(/^[[:space:]]+version:[[:space:]]*/, ""); gsub(/"/, ""); sub(/[[:space:]]+$/, ""); print; exit 0
    }
  ' "$1/SKILL.md" 2>/dev/null
}
drift_skill_copy() { # <tree> <repo> → DRIFT_VER = 漂移版本；自检不过 = 报「夹具没生效」并 exit 3
  # 结果走全局 DRIFT_VER（照上面 doctor_capture 的 DOC_OUT 形态），**不靠 stdout**：
  # 若在 $(…) 里调用，fail_setup 的 exit 只杀子 shell，守卫会静默失效（P218 红侧实测把它抓了出来）。
  local t="$1" p="$2" dest v_run v_before v_drift
  DRIFT_VER=""
  dest="$p/.pi/skills/teamsmith"
  v_run="$(tree_version "$t")"
  v_before="$(skill_md_version_of "$dest")"
  [ -n "$v_before" ] || fail_setup "副本没有可读的 SKILL.md frontmatter version（$dest）"
  [ "$v_before" = "$v_run" ] || fail_setup "副本版本 $v_before ≠ 运行版本 $v_run（副本不是这棵树装的？）"
  v_drift="${v_run}-drift"
  sed -i "s/^  version: \"[^\"]*\"/  version: \"$v_drift\"/" "$dest/SKILL.md"
  [ "$(skill_md_version_of "$dest")" = "$v_drift" ] \
    || fail_setup "副本版本改不动（sed 没命中 frontmatter 的 version 行）：$dest/SKILL.md"
  [ "$v_drift" != "$v_run" ] || fail_setup "漂移版本与运行版本相同：[$v_drift]"
  ok "漂移副本自检：$dest 的版本 $v_before → $v_drift（≠ 运行版本 $v_run）"
  DRIFT_VER="$v_drift"
}
DRIFT_VER=""

# P361：技能名的真源 —— 源里有几个技能，而不是代码里写死的数字。口径与产品 team_skill_inventory 同一条：
# 真实目录（不是软链）+ 有 SKILL.md + frontmatter 的 name 与目录名一致。装上第四个技能时，下面所有「数了几个」
# 的断言跟着源清单走（写死的 2 会先红一次再被改掉 —— P361 就是这么暴的）。
skill_md_name_of() { # <skill 目录> → frontmatter 的 name（与产品 team_skill_md_name 同一读法）
  awk '
    /^---[[:space:]]*$/ { n++; if (n == 2) exit 0; next }
    n == 1 && /^name:[[:space:]]*/ {
      sub(/^name:[[:space:]]*/, ""); sub(/[[:space:]]+$/, ""); print; exit 0
    }
  ' "$1/SKILL.md" 2>/dev/null
}
src_skill_names() { # <tree>：源里真实存在的技能名（一项一行，排序）
  local t="$1" d n
  for d in "$t"/skills/*/; do
    [ -d "$d" ] || continue
    [ -L "${d%/}" ] && continue
    n="$(basename "$d")"
    [ "$(skill_md_name_of "$d")" = "$n" ] || continue
    printf '%s\n' "$n"
  done | sort
}

# 假 pi：doctor 的其它行不该由宿主环境决定（本节只测 install 行）
FAKE_PI="$tmp/fake-pi"
mkdir -p "$FAKE_PI"
cat > "$FAKE_PI/pi" <<'EOPI'
#!/usr/bin/env bash
case "${1:-}" in
  --version|-v) printf 'pi 0.0.0 (install-shape-stub)\n' ;;
  --help|-h) printf 'usage: pi [--session-id <id>] [-e <ext>] [--skill <dir>]\n' ;;
esac
exit 0
EOPI
chmod +x "$FAKE_PI/pi"

run_doctor() { # <tree> <repo>：stub pi + 依赖项降级，让退出码只反映 install 行以外的硬失败
  ( cd "$2" && PATH="$FAKE_PI:$PATH" TEAM_REQUIRE_MAGIC_CONTEXT=0 TEAM_REQUIRE_OPENSPEC=0 TEAM_REQUIRE_JS=0 \
      bash "$1/skills/teamsmith/scripts/team" doctor 2>&1 )
}

# doctor 一次 3 秒级（真跑环境探针）：每个夹具状态只跑一次，输出与 rc 都缓存下来
doctor_capture() { # <tree> <repo> → DOC_OUT / DOC_RC
  DOC_OUT="$(run_doctor "$1" "$2")"; DOC_RC=$?
}
install_row_in() { # <captured 输出> → install 行（没有则空）
  printf '%s\n' "$1" | grep -F '项目 skill 安装' | head -1
}

# ── 可重用判据（正常段与 flip 段都用同一份；返回 0 = 判据成立，非 0 = 红并把原因写在 stdout）──

chk_wrapper_transparent() { # <tree>：包装器与 bash 入口逐字节、逐 rc 一致
  local t="$1" v1 v2 rc1 rc2
  [ -f "$t/bin/team.mjs" ] || { printf '缺 %s/bin/team.mjs\n' "$t"; return 1; }
  v1="$("$NODE_BIN" "$t/bin/team.mjs" version 2>&1)"; rc1=$?
  v2="$(bash "$t/skills/teamsmith/scripts/team" version 2>&1)"; rc2=$?
  if [ "$rc1" != "$rc2" ] || [ "$v1" != "$v2" ]; then
    printf 'version 不一致：wrapper rc=%s [%s] / bash rc=%s [%s]\n' "$rc1" "$v1" "$rc2" "$v2"; return 1
  fi
  if ! diff <("$NODE_BIN" "$t/bin/team.mjs" help 2>&1) <(bash "$t/skills/teamsmith/scripts/team" help 2>&1) >/dev/null; then
    printf 'help 输出不一致\n'; return 1
  fi
  "$NODE_BIN" "$t/bin/team.mjs" bogus >/dev/null 2>&1; rc1=$?
  bash "$t/skills/teamsmith/scripts/team" bogus >/dev/null 2>&1; rc2=$?
  if [ "$rc1" != "$rc2" ]; then printf '未知子命令 rc 不一致：wrapper=%s bash=%s\n' "$rc1" "$rc2"; return 1; fi
  if [ "$rc1" = "0" ]; then printf '未知子命令居然退出 0\n'; return 1; fi
  printf 'version/help/未知子命令 rc 三处一致（rc=%s）\n' "$rc1"
  return 0
}

# 最低大版本只有一处真源：bin/team.mjs 的 BASH_MIN_MAJOR。夹具从这里读，禁止写死
# （2026-10-01 实测：把 CLI 的下限从 4 提到 5 之后，本文件里写死的 4 让 39 段红了三条 ✗）
bash_floor_of() { # <tree>
  grep -oE 'BASH_MIN_MAJOR *= *[0-9]+' "$1/bin/team.mjs" 2>/dev/null | grep -oE '[0-9]+' | head -1
}

chk_no_bash_red() { # <tree> <空 PATH 目录>：没有 bash 时必须拒跑、给修法、不打版本行
  local t="$1" d="$2" out rc floor; floor="$(bash_floor_of "$t")"
  [ -n "$floor" ] || { printf '找不到 BASH_MIN_MAJOR（真源缺失）\n'; return 1; }
  out="$(PATH="$d" "$NODE_BIN" "$t/bin/team.mjs" version 2>&1)"; rc=$?
  if [ "$rc" -eq 0 ]; then printf '没有 bash 时居然 rc=0\n'; return 1; fi
  case "$out" in *bash*) ;; *) printf '没点名 bash：[%s]\n' "$out"; return 1 ;; esac
  case "$out" in *"$floor"*) ;; *) printf '没点名最低版本 %s：[%s]\n' "$floor" "$out"; return 1 ;; esac
  case "$out" in *Requirements*) ;; *) printf '没有指向 README 的 Requirements：[%s]\n' "$out"; return 1 ;; esac
  if printf '%s' "$out" | grep -qE '^teamsmith [0-9]'; then printf '居然打了版本行：[%s]\n' "$out"; return 1; fi
  printf '拒跑并给修法（rc=%s）\n' "$rc"
  return 0
}

chk_old_bash_red() { # <tree> <假 bash 目录（对 BASH_VERSINFO 探针答 3，其余转交真 bash）>
  local t="$1" shim="$2" out rc floor; floor="$(bash_floor_of "$t")"
  [ -n "$floor" ] || { printf '找不到 BASH_MIN_MAJOR（真源缺失）\n'; return 1; }
  out="$(PATH="$shim:$PATH" "$NODE_BIN" "$t/bin/team.mjs" version 2>&1)"; rc=$?
  if [ "$rc" -eq 0 ]; then printf '老 bash 下居然 rc=0\n'; return 1; fi
  case "$out" in *bash*) ;; *) printf '没点名 bash：[%s]\n' "$out"; return 1 ;; esac
  case "$out" in *3*) ;; *) printf '没点名找到的大版本 3：[%s]\n' "$out"; return 1 ;; esac
  case "$out" in *"$floor"*) ;; *) printf '没点名最低大版本 %s：[%s]\n' "$floor" "$out"; return 1 ;; esac
  if printf '%s' "$out" | grep -qE '^teamsmith [0-9]'; then printf 'CLI 居然跑了：[%s]\n' "$out"; return 1; fi
  printf '点名找到的 3 与最低的 %s（rc=%s）\n' "$floor" "$rc"
  return 0
}

chk_unknown_survives() { # <tree> <已在 .pi/skills/teamsmith 放了未识别条目的仓库>
  local t="$1" p="$2" before after out rc dest
  dest="$p/.pi/skills/teamsmith"
  before="$(files_hash "$dest")"
  out="$(init_proj "$t" "$p")"; rc=$?
  if [ "$rc" -eq 0 ]; then printf '未识别的条目居然 rc=0\n'; return 1; fi
  case "$out" in *红线*|*不认识的条目*) ;; *) printf '没说明红线：[%s]\n' "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1 ;; esac
  after="$(files_hash "$dest")"
  if [ "$before" != "$after" ]; then printf '拒绝时把字节改了\n'; return 1; fi
  out="$(init_proj "$t" "$p" --force)"; rc=$?
  if [ "$rc" -eq 0 ]; then printf '--force 下未识别的条目居然 rc=0\n'; return 1; fi
  after="$(files_hash "$dest")"
  if [ "$before" != "$after" ]; then printf '--force 把未识别的条目动了\n'; return 1; fi
  printf '拒绝且连 --force 都不删（rc=%s，sha 不变）\n' "$rc"
  return 0
}

# ── P361 · 技能源口径：**谁是源**由发现回答，**少了谁**只能由声明回答 ──
chk_skill_sources_ok() { # <tree> <repo>：源完整 → 全部装上、没有 miss、没有不合法裁决
  local t="$1" p="$2" out rc want got
  out="$(init_proj "$t" "$p")"; rc=$?
  if [ "$rc" -ne 0 ]; then printf 'init rc=%s（完整的源不该有裁决）\n' "$rc"; return 1; fi
  case "$out" in
    *'  miss  '*) printf '源完整却报了 miss：[%s]\n' "$(printf '%s' "$out" | grep -F '  miss  ' | head -1)"; return 1 ;;
    *不合法*) printf '源完整却裁了「不合法」：[%s]\n' "$(printf '%s' "$out" | grep -F '不合法' | head -1)"; return 1 ;;
  esac
  want="$(src_skill_names "$t" | tr '\n' ' ')"; got="$(ls -1A "$p/.pi/skills" 2>/dev/null | sort | tr '\n' ' ')"
  if [ "$got" != "$want" ]; then printf '.pi/skills/ 与源清单不一致：装成 [%s]，源里 [%s]\n' "$got" "$want"; return 1; fi
  printf '源里 %s 个技能全部装上（%s），没有 miss / 不合法\n' "$(printf '%s' "$want" | wc -w | tr -d ' ')" "$want"
  return 0
}

chk_skill_bad_name_reported() { # <tree> <repo>：frontmatter 的 name 与目录名不符 → 非 0 并点名两个名字
  local t="$1" p="$2" out rc
  out="$(init_proj "$t" "$p")"; rc=$?
  if [ "$rc" -eq 0 ]; then printf 'name 不符却 rc=0\n'; return 1; fi
  case "$out" in *不合法*) ;; *) printf '没裁「不合法」：%s\n' "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1 ;; esac
  case "$out" in *handover-x*) ;; *) printf '没点名 SKILL.md 里的错名字 handover-x\n'; return 1 ;; esac
  case "$out" in *'/skills/handover '*) ;; *) printf '没点名源目录 skills/handover\n'; return 1 ;; esac
  printf 'rc=%s，点名源目录 skills/handover 与错名字 handover-x\n' "$rc"
  return 0
}

chk_skill_no_note() { # <tree> <repo>：声明面完整 → 全部装上且**没有** note 行（未登记分支不该被触发）
  local t="$1" p="$2" out rc want got
  out="$(init_proj "$t" "$p")"; rc=$?
  if [ "$rc" -ne 0 ]; then printf 'init rc=%s（声明面完整不该有裁决）\n' "$rc"; return 1; fi
  case "$out" in
    *'  note  '*) printf '声明面完整却报了未登记：[%s]\n' "$(printf '%s' "$out" | grep -F '  note  ' | head -1)"; return 1 ;;
  esac
  want="$(src_skill_names "$t" | tr '\n' ' ')"; got="$(ls -1A "$p/.pi/skills" 2>/dev/null | sort | tr '\n' ' ')"
  if [ "$got" != "$want" ]; then printf '.pi/skills/ 与源清单不一致：装成 [%s]，源里 [%s]\n' "$got" "$want"; return 1; fi
  printf '没有 note 行，%s 个技能全部装上（%s）\n' "$(printf '%s' "$want" | wc -w | tr -d ' ')" "$want"
  return 0
}

chk_skill_unregistered_reported() { # <tree> <repo> <name>：源里有、声明里没有 → 照装（rc=0）并点名它是未登记
  local t="$1" p="$2" name="$3" out rc want got
  out="$(init_proj "$t" "$p")"; rc=$?
  if [ "$rc" -ne 0 ]; then printf '未登记只是「照装并喊一声」，不该 rc=%s\n' "$rc"; return 1; fi
  case "$out" in *"  note  $name "*) ;; *) printf '没有可见地说 %s 未登记：%s\n' "$name" "$(printf '%s' "$out" | head -2 | tr '\n' ' ')"; return 1 ;; esac
  want="$(src_skill_names "$t" | tr '\n' ' ')"; got="$(ls -1A "$p/.pi/skills" 2>/dev/null | sort | tr '\n' ' ')"
  if [ "$got" != "$want" ]; then printf '未登记的技能没被装上：装成 [%s]，源里 [%s]\n' "$got" "$want"; return 1; fi
  printf 'rc=0，点名 note %s，%s 个技能全部照装（%s）\n' "$name" "$(printf '%s' "$want" | wc -w | tr -d ' ')" "$want"
  return 0
}

chk_skill_missing_reported() { # <tree> <repo> <name>：源里少一个技能 → 不崩（rc=0）且可见地点名少了谁
  local t="$1" p="$2" name="$3" out rc n_n m_n
  out="$(init_proj "$t" "$p")"; rc=$?
  if [ "$rc" -ne 0 ]; then printf '少一个技能源就 rc=%s（安装不该崩）\n' "$rc"; return 1; fi
  case "$out" in *"  miss  $name（源 "*) ;; *) printf '没有可见地说少了 %s：%s\n' "$name" "$(printf '%s' "$out" | head -2 | tr '\n' ' ')"; return 1 ;; esac
  n_n="$(src_skill_names "$t" | wc -l | tr -d ' ')"; m_n="$(ls -1A "$p/.pi/skills" 2>/dev/null | wc -l | tr -d ' ')"
  if [ "$n_n" != "$m_n" ]; then printf '装了 %s 个，源里 %s 个\n' "$m_n" "$n_n"; return 1; fi
  printf 'rc=0，点名 miss %s，其余 %s 个照装\n' "$name" "$m_n"
  return 0
}

mk_unknown() { # <repo> <shape>：造一个不认识的条目（nodir=没有 SKILL.md / othername=name 不符 / file=普通文件）
  local p="$1" shape="$2" dest
  dest="$p/.pi/skills/teamsmith"
  case "$shape" in
    nodir) mkdir -p "$dest"; printf 'not a skill\n' > "$dest/random.txt" ;;
    othername) mkdir -p "$dest"; printf -- '---\nname: something-else\ndescription: wrong-name fixture\n---\n\n# other\n' > "$dest/SKILL.md" ;;
    file) mkdir -p "$p/.pi/skills"; printf 'not a directory\n' > "$dest" ;;
  esac
}

chk_doctor_drift_warns() { # <tree> <已装了一份漂移副本的仓库> <漂移版本（drift_skill_copy 的输出）>
  local out rc row
  out="$(run_doctor "$1" "$2")"; rc=$?
  if [ "$rc" -ne 0 ]; then printf 'doctor 因 install 行以外的东西非 0（rc=%s）\n' "$rc"; return 1; fi
  row="$(install_row_in "$out")"
  case "$row" in *'!'*) ;; *) printf 'install 行没有 warn：[%s]\n' "$row"; return 1 ;; esac
  case "$row" in *"$3"*) ;; *) printf 'warn 没点名找到的版本 %s：[%s]\n' "$3" "$row"; return 1 ;; esac
  case "$row" in *'team init --force'*) ;; *) printf 'warn 没给修法：[%s]\n' "$row"; return 1 ;; esac
  printf 'warn 点名版本 %s 与修法（%s）\n' "$3" "$(printf '%s' "$row" | awk '{print $NF}')"
  return 0
}

chk_bootstrap_installs() { # <tree> <已初始化但删掉 .pi/skills 的仓库>
  local t="$1" p="$2" h1 h2 out rc
  h1="$(file_hash "$p/.pi/team/config.sh")"
  out="$(run_tree "$t" "$p" bootstrap --no-pulse --agents dev)"; rc=$?
  if [ "$rc" -ne 0 ]; then printf 'bootstrap rc=%s：[%s]\n' "$rc" "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1; fi
  if [ ! -L "$p/.pi/skills/teamsmith" ]; then printf '没有装上 .pi/skills/teamsmith\n'; return 1; fi
  if [ "$(readlink -f "$p/.pi/skills/teamsmith")" != "$t/skills/teamsmith" ]; then printf '软链目标不对\n'; return 1; fi
  h2="$(file_hash "$p/.pi/team/config.sh")"
  if [ "$h1" != "$h2" ]; then printf 'config.sh 被改了\n'; return 1; fi
  if ! chk_trust_hint "$out" >/dev/null; then
    printf 'bootstrap 升级路径的信任提示行不达标：[%s]\n' "$(printf '%s\n' "$out" | grep -F -- 'pi --approve' | head -1)"
    return 1
  fi
  printf '已存在配置也装了 skill，config.sh 未动，信任提示行也在（同一行契约）\n'
  return 0
}

# ---------------------------------------------------------------- P270 · `/team` 扩展安装面（同一张冲突表，单文件形状）
chk_ext_installed_link() { # <tree> <repo>：装成指向运行树的软链
  local t="$1" p="$2"
  local dest="$p/.pi/extensions/team.ts"
  [ -L "$dest" ] || { printf '没有把 /team 扩展装成软链（%s）\n' "$dest"; return 1; }
  [ "$(readlink -f "$dest")" = "$t/skills/teamsmith/extension/team.ts" ] \
    || { printf '软链目标不对：%s\n' "$(readlink -f "$dest")"; return 1; }
  printf '扩展软链指向运行树\n'
  return 0
}
chk_ext_unmarked_survives() { # <tree> <repo（.pi/extensions/team.ts 是不带标记的普通文件）>
  local t="$1" p="$2"
  local dest="$p/.pi/extensions/team.ts" before after out rc
  before="$(file_hash "$dest")"
  out="$(init_proj "$t" "$p")"; rc=$?
  [ "$rc" -ne 0 ] || { printf '未标记的扩展文件居然 rc=0\n'; return 1; }
  case "$out" in *红线*|*不认识的条目*) ;; *) printf '没说明红线：[%s]\n' "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1 ;; esac
  after="$(file_hash "$dest")"
  [ "$before" = "$after" ] || { printf '拒绝时把字节改了\n'; return 1; }
  out="$(init_proj "$t" "$p" --force)"; rc=$?
  [ "$rc" -ne 0 ] || { printf '--force 下未标记的扩展文件居然 rc=0\n'; return 1; }
  after="$(file_hash "$dest")"
  [ "$before" = "$after" ] || { printf '--force 把未标记的扩展文件动了\n'; return 1; }
  printf '拒绝且连 --force 都不删（rc=%s）\n' "$rc"
  return 0
}
chk_ext_marked_copy_force() { # <tree> <repo（扩展是带标记、改坏了一行的副本）>
  local t="$1" p="$2"
  local dest="$p/.pi/extensions/team.ts" before out rc
  before="$(file_hash "$dest")"
  out="$(init_proj "$t" "$p")"; rc=$?
  [ "$rc" -ne 0 ] || { printf '带标记的漂移副本居然 rc=0\n'; return 1; }
  [ "$(file_hash "$dest")" = "$before" ] || { printf '拒绝时把漂移副本改了\n'; return 1; }
  init_proj "$t" "$p" --force >/dev/null 2>&1; rc=$?
  [ "$rc" -eq 0 ] || { printf '--force 退出 %s\n' "$rc"; return 1; }
  cmp -s "$t/skills/teamsmith/extension/team.ts" "$dest" || { printf '--force 后字节与源不同\n'; return 1; }
  printf '带标记的漂移副本：默认拒绝、--force 换成源\n'
  return 0
}
chk_ext_foreign_link_force() { # <tree> <repo（扩展软链指向 $tmp/foreign-ext.ts）>
  local t="$1" p="$2"
  local dest="$p/.pi/extensions/team.ts" out rc
  out="$(init_proj "$t" "$p")"; rc=$?
  [ "$rc" -ne 0 ] || { printf '别源软链居然 rc=0\n'; return 1; }
  [ "$(readlink "$dest")" = "$tmp/foreign-ext.ts" ] || { printf '拒绝时被重指了\n'; return 1; }
  init_proj "$t" "$p" --force >/dev/null 2>&1; rc=$?
  [ "$rc" -eq 0 ] || { printf '--force 退出 %s\n' "$rc"; return 1; }
  [ "$(readlink -f "$dest")" = "$t/skills/teamsmith/extension/team.ts" ] || { printf '--force 没重指到运行树\n'; return 1; }
  printf '别源软链：默认拒绝、--force 重指\n'
  return 0
}
chk_bootstrap_installs_ext() { # <tree> <已初始化但删掉 .pi/extensions 的仓库>
  local t="$1" p="$2" h1 h2 out rc dest
  dest="$p/.pi/extensions/team.ts"
  h1="$(file_hash "$p/.pi/team/config.sh")"
  out="$(run_tree "$t" "$p" bootstrap --no-pulse --agents dev)"; rc=$?
  [ "$rc" -eq 0 ] || { printf 'bootstrap rc=%s：[%s]\n' "$rc" "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1; }
  [ -L "$dest" ] || { printf 'bootstrap 没装回扩展\n'; return 1; }
  [ "$(readlink -f "$dest")" = "$t/skills/teamsmith/extension/team.ts" ] || { printf '软链目标不对\n'; return 1; }
  h2="$(file_hash "$p/.pi/team/config.sh")"
  [ "$h1" = "$h2" ] || { printf 'config.sh 被改了\n'; return 1; }
  printf '已存在配置也装了扩展，config.sh 未动\n'
  return 0
}
ext_doctor_row() { # <captured 输出> → `/team 扩展安装` 行（没有则空）
  printf '%s\n' "$1" | grep -F '/team 扩展安装' | head -1
}
chk_ext_doctor_missing() { # <tree> <repo（扩展被删掉）>
  local out rc row
  out="$(run_doctor "$1" "$2")"; rc=$?
  [ "$rc" -eq 0 ] || { printf 'doctor 因 install 行以外的东西非 0（rc=%s）\n' "$rc"; return 1; }
  row="$(ext_doctor_row "$out")"
  case "$row" in *'!'*'.pi/extensions/team.ts'*'team init'*) ;; *) printf '缺失行的形状不对：[%s]\n' "$row"; return 1 ;; esac
  case "$row" in *'--force'*) printf '缺失不该给 --force：[%s]\n' "$row"; return 1 ;; esac
  printf '缺失：warn 点名路径与修法 team init\n'
  return 0
}
chk_ext_doctor_drift() { # <tree> <repo（扩展副本改坏一行）>
  local out rc row
  out="$(run_doctor "$1" "$2")"; rc=$?
  [ "$rc" -eq 0 ] || { printf 'doctor 因 install 行以外的东西非 0（rc=%s）\n' "$rc"; return 1; }
  row="$(ext_doctor_row "$out")"
  case "$row" in *'!'*'.pi/extensions/team.ts'*'team init --force'*) ;; *) printf '漂移行的形状不对：[%s]\n' "$row"; return 1 ;; esac
  printf '漂移：warn 点名路径与修法 team init --force\n'
  return 0
}
chk_ext_no_install_silent() { # <tree> <没有项目本地安装的仓库>
  local out rc
  out="$(run_doctor "$1" "$2")"; rc=$?
  [ "$rc" -eq 0 ] || { printf 'doctor 因 install 行以外的东西非 0（rc=%s）\n' "$rc"; return 1; }
  if printf '%s\n' "$out" | grep -qF '/team 扩展安装'; then printf '没有项目本地安装却刷了 /team 行\n'; return 1; fi
  printf '没有项目本地安装：一行都不打\n'
  return 0
}

# P59 + P299：安装步的信任提示行 —— 同一行必须点名**两处**触发资源（.pi/skills/ 与 .pi/extensions/）
# 与三条出路（pi --approve / /trust / team init --no-skills），而且只能出现一次。
chk_trust_hint() { # <init 捕获输出>
  local line n t miss=""
  line="$(printf '%s\n' "$1" | grep -F -- 'pi --approve' | head -1)"
  if [ -z "$line" ]; then
    printf '输出里没有信任提示行（要一行点名 .pi/skills/ + .pi/extensions/ + pi --approve + /trust + team init --no-skills）\n'
    return 1
  fi
  for t in '.pi/skills/' '.pi/extensions/' 'pi --approve' '/trust' 'team init --no-skills'; do
    case "$line" in *"$t"*) ;; *) miss="$miss [$t]" ;; esac
  done
  if [ -n "$miss" ]; then
    printf '提示行缺要点：%s —— 行原文：[%s]\n' "$miss" "$line"; return 1
  fi
  n="$(printf '%s' "$1" | grep -cF -- 'pi --approve' || true)"
  if [ "$n" != "1" ]; then printf '提示行不是恰好一行（%s 行）\n' "$n"; return 1; fi
  printf '信任提示行打了一次：[%s]\n' "$(printf '%s' "$line" | LC_ALL=C sed 's/^[[:space:]]*//' | cut -c1-56)"
  return 0
}
chk_trust_hint_case() { # <tree> <repo>：init 一次并检查提示行
  local out rc
  out="$(init_proj "$1" "$2")"; rc=$?
  [ "$rc" -eq 0 ] || { printf 'init rc=%s\n' "$rc"; return 1; }
  chk_trust_hint "$out"
}
chk_no_skills_silent() { # <tree> <repo>：--no-skills 下不许出现这一行
  local out rc
  out="$(init_proj "$1" "$2" --no-skills)"; rc=$?
  [ "$rc" -eq 0 ] || { printf -- '--no-skills init rc=%s\n' "$rc"; return 1; }
  if printf '%s\n' "$out" | grep -qF -- 'pi --approve'; then printf -- '--no-skills 下打了信任提示行\n'; return 1; fi
  printf -- '--no-skills 安静（没打信任提示行）\n'
  return 0
}

# P299（init-skill 场景 3 的红侧面）：两处 init 文档必须**同页**点名「触发资源 + 三条答案」——
# 判据用稳定 token（不是整句），删掉任一个 token 必红。五个 token = 两处触发资源 + 三条出路。
chk_init_docs_fact() { # <tree>
  local d t miss=""
  for d in skills/teamsmith-init/SKILL.md skills/teamsmith-init/references/bootstrap.md; do
    for t in '.pi/skills/' '.pi/extensions/' 'pi --approve' '/trust' 'team init --no-skills'; do
      grep -qF -- "$t" "$1/$d" || miss="$miss $d[$t]"
    done
  done
  if [ -n "$miss" ]; then printf 'init 文档没同页点名触发资源/答案：%s\n' "$miss"; return 1; fi
  printf '两处 init 文档都同页点名 .pi/skills/ + .pi/extensions/ + pi --approve + /trust + team init --no-skills\n'
  return 0
}

chk_pack_manifest() { # <tree>：声明面 —— 唯一的 bin entry 是 team，files 带着 bin/
  python3 - "$1/package.json" <<'PYMANI'
import json, sys
p = json.load(open(sys.argv[1]))
binmap = p.get("bin") or {}
files = p.get("files") or []
problems = []
# P378：0.3.2–0.3.3 把 pkill/killall/pgrep/pidof 加进 bin，`npm i -g` 于是在用户的全局 prefix/bin
# 里建这四个链接——Teamsmith 之外的一个普通终端敲 `pgrep -f …` 都会进闸门并 exit 64。闸门本来就由
# `team_tmux_shim_exports` 注入 PM/worker 窗口的 PATH，全局命令名一个都不需要（init-skill 规格：
# 「exactly one bin entry, team」）。
want = ["team"]
if list(binmap.keys()) != want:
    problems.append("bin 键不是只有 team：%r" % (list(binmap.keys()),))
elif binmap["team"].lstrip("./") != "bin/team.mjs":
    problems.append("bin.team 指向 %r（要 bin/team.mjs）" % binmap["team"])
if "bin/" not in files:
    problems.append("files 白名单里没有 bin/：%r" % (files,))
if problems:
    print("；".join(problems)); sys.exit(1)
print("bin 只有 team→bin/team.mjs（四个信号入口不占全局命令名）+ files 带 bin/")
PYMANI
}

chk_pack_walk() { # <文件清单> <tree>：同一份判据服务实际样包、实装清单与私有反例
  local list="$1" t="$2" name src_skill_entries=()
  [ -f "$list" ] || { printf '文件清单不存在：%s\n' "$list"; return 1; }
  while IFS= read -r name; do
    [ -n "$name" ] && src_skill_entries+=("skills/$name/SKILL.md")
  done < <(src_skill_names "$t")
  python3 - "$list" "${src_skill_entries[@]}" <<'PYPACK'
import sys
files = []
for raw in open(sys.argv[1], encoding="utf-8"):
    path = raw.strip()
    if not path or path.endswith("/"):
        continue
    if path.startswith("package/"):
        path = path[len("package/"):]
    files.append(path)
mandatory = [
    "skills/teamsmith/SKILL.md",
    "skills/teamsmith-init/SKILL.md",
    "skills/teamsmith-worker/SKILL.md",
    "skills/teamsmith-config/SKILL.md",
]
source_skills = list(sys.argv[2:])
if not source_skills:
    print("源技能清单为空（无法确认源技能都在包里）"); sys.exit(1)
want = list(dict.fromkeys([
    "bin/team.mjs",
    "install.sh",
    "skills/teamsmith/scripts/team",
    "skills/teamsmith/scripts/starter-task-labels.tsv",
    "skills/teamsmith/extension/team.ts",
    "skills/teamsmith/scripts/lib/pulse-actions.sh",
    "skills/teamsmith/scripts/panel/panel.js",
    "skills/teamsmith/templates/PROTOCOL.md.tmpl",
    "skills/teamsmith/tests/tmp-hygiene.sh",
] + mandatory + source_skills))
missing = [p for p in want if p not in files]
forbidden = [p for p in files if p.startswith(("docs/team/", ".pi/", "openspec/")) or "node_modules" in p]
maintenance = [p for p in files if p.startswith("skills/teamsmith/tests/") and p != "skills/teamsmith/tests/tmp-hygiene.sh"]
problems = []
if missing:
    problems.append("缺：" + "、".join(missing))
if forbidden:
    problems.append("不该在包里：" + "、".join(forbidden[:3]))
if maintenance:
    problems.append("维护文件不该在普通包里：" + "、".join(maintenance))
if problems:
    print("；".join(problems)); sys.exit(1)
print("清单齐全（%d 项，含运行入口与源清单的 SKILL.md），不含账本/node_modules，tests/ 只有 tmp-hygiene.sh" % len(files))
PYPACK
}

pack_tree() { # <tree> <pack dir>：只实际打包一次，PREPARED_TGZ 指向留存样包
  local t="$1" pack_dir="$2" tgz rc
  PREPARED_TGZ=""
  tgz="$(cd "$pack_dir" && npm pack "$t" 2>"$pack_dir/npm-pack.stderr" | tail -1)"; rc=$?
  if [ "$rc" -ne 0 ]; then
    printf 'npm pack 失败（rc=%s，完整错误保存在 %s）\n' "$rc" "$pack_dir/npm-pack.stderr"
    return "$rc"
  fi
  [ -n "$tgz" ] && [ -f "$pack_dir/$tgz" ] || { printf 'npm pack 没产出 tgz\n'; return 1; }
  PREPARED_TGZ="$pack_dir/$tgz"
}
PREPARED_TGZ=""

install_packed() { # <private prefix> <tarball> <install log>：安装调用方已核清单和哈希的同一文件
  local prefix="$1" tgz="$2" log="$3" rc
  rm -rf "$prefix"; rc=$?
  [ "$rc" -eq 0 ] || { printf '无法清空私有 prefix：%s\n' "$prefix" >&2; return "$rc"; }
  mkdir -p "$prefix"; rc=$?
  [ "$rc" -eq 0 ] || { printf '无法建私有 prefix：%s\n' "$prefix" >&2; return "$rc"; }
  npm install -g --prefix "$prefix" --no-audit --no-fund "$tgz" >"$log" 2>&1; rc=$?
  if [ "$rc" -ne 0 ]; then
    printf 'npm install -g --prefix 失败（rc=%s）：%s\n' "$rc" "$(tail -1 "$log")" >&2
    return "$rc"
  fi
}

prepare_prefix_install() { # 坏包沿用组合入口；正常包分开留存实际清单与哈希后再安装
  local rc
  pack_tree "$1" "$3"; rc=$?
  [ "$rc" -eq 0 ] || return "$rc"
  install_packed "$2" "$PREPARED_TGZ" "$3/npm-i.log"
}

normal_pack_dir="$tmp/normal package"
normal_prefix="$tmp/normal prefix with spaces"
normal_manifest="$normal_pack_dir/package-files.txt"
normal_installed_manifest="$normal_pack_dir/installed-files.txt"
normal_tgz=""
normal_state="new"
prepare_normal_install() { # 声明和实际清单通过后才安装；所有必要失败由原调用链停止
  local rc
  case "$normal_state" in
    ready) return 0 ;;
    failed) return 1 ;;
  esac
  normal_state="failed"
  require_holds "声明面：bin 只有 team→bin/team.mjs + files 带 bin/" chk_pack_manifest "$tree"
  mkdir -p "$normal_pack_dir"; rc=$?
  [ "$rc" -eq 0 ] || { printf '无法建正常样包目录\n' >&2; return "$rc"; }
  NPM_CONFIG_CACHE="$tmp/npm-cache" pack_tree "$tree" "$normal_pack_dir"; rc=$?
  [ "$rc" -eq 0 ] || return "$rc"
  normal_tgz="$PREPARED_TGZ"
  python3 - "$normal_tgz" "$normal_manifest" <<'PYTAR'
import sys, tarfile
with tarfile.open(sys.argv[1], "r:gz") as archive:
    files = []
    for member in archive.getmembers():
        if not member.isfile():
            continue
        if not member.name.startswith("package/"):
            raise SystemExit("样包路径没有 package/ 前缀：" + member.name)
        files.append(member.name[len("package/"):])
if not files:
    raise SystemExit("实际样包没有普通文件")
if len(files) != len(set(files)):
    raise SystemExit("实际样包有重复路径")
with open(sys.argv[2], "w", encoding="utf-8") as out:
    out.write("\n".join(sorted(files)) + "\n")
PYTAR
  rc=$?
  [ "$rc" -eq 0 ] || { printf '无法留存实际样包清单\n' >&2; return "$rc"; }
  ( cd "$normal_pack_dir" && sha256sum "$(basename "$normal_tgz")" ) >"$normal_pack_dir/package.sha256"
  rc=$?
  [ "$rc" -eq 0 ] || { printf '无法留存实际样包哈希\n' >&2; return "$rc"; }
  require_holds "实际样包清单：运行入口、四类 Skill、handover、清理入口齐全，维护文件不随包" \
    chk_pack_walk "$normal_manifest" "$tree"
  NPM_CONFIG_CACHE="$tmp/npm-cache" install_packed "$normal_prefix" "$normal_tgz" "$normal_pack_dir/npm-i.log"; rc=$?
  [ "$rc" -eq 0 ] || return "$rc"
  ( cd "$normal_prefix/lib/node_modules/teamsmith" && find . -type f -printf '%P\n' | LC_ALL=C sort ) \
    >"$normal_installed_manifest"
  rc=$?
  [ "$rc" -eq 0 ] || { printf '无法留存实装文件清单\n' >&2; return "$rc"; }
  require_holds "实装清单：与样包使用同一判据" chk_pack_walk "$normal_installed_manifest" "$tree"
  require_holds "实装文件清单与实际样包逐路一致" cmp -s "$normal_manifest" "$normal_installed_manifest"
  normal_state="ready"
}

prepare_flip_prefix() { # <tree> <fresh private prefix>：构造成功后才有这一次坏包打包安装
  local pack_dir="$2-pack" rc
  mkdir "$pack_dir"; rc=$?
  [ "$rc" -eq 0 ] || { printf '无法建坏包目录：%s\n' "$pack_dir" >&2; return "$rc"; }
  prepare_prefix_install "$1" "$2" "$pack_dir"
}

omit_manifest_entry() { # <源清单> <目标清单> <精确路径>：反例必须真的删掉一项
  local source="$1" dest="$2" entry="$3"
  [ "$(grep -cxF "$entry" "$source")" = "1" ] || return 1
  grep -vxF "$entry" "$source" >"$dest" || return 1
  ! cmp -s "$source" "$dest"
}

chk_installed_prefix() { # <tree> <private prefix>：逐项检查已安装的包
  local t="$1" prefix="$2" check_dir rc installed_rc direct_rc
  check_dir="$(mktemp -d "$tmp/installed-prefix-check.XXXXXX")"; rc=$?
  [ "$rc" -eq 0 ] || { printf '无法建实装检查目录（rc=%s）\n' "$rc"; return "$rc"; }
  if [ ! -x "$prefix/lib/node_modules/teamsmith/bin/team.mjs" ]; then printf 'npm 没把 bin 目标 chmod 成可执行\n'; return 1; fi
  "$prefix/bin/team" version >"$check_dir/version-installed.out" 2>&1; installed_rc=$?
  [ "$installed_rc" -eq 0 ] || {
    printf '已安装入口 version 失败（rc=%s，输出见 %s）\n' "$installed_rc" "$check_dir/version-installed.out"
    return "$installed_rc"
  }
  bash "$t/skills/teamsmith/scripts/team" version >"$check_dir/version-direct.out" 2>&1; direct_rc=$?
  [ "$direct_rc" -eq 0 ] || {
    printf '直接入口 version 失败（rc=%s，输出见 %s）\n' "$direct_rc" "$check_dir/version-direct.out"
    return "$direct_rc"
  }
  if ! diff "$check_dir/version-installed.out" "$check_dir/version-direct.out" >/dev/null; then
    printf 'prefix 的 version 不一致（已安装输出见 %s，直接输出见 %s）\n' \
      "$check_dir/version-installed.out" "$check_dir/version-direct.out"; return 1
  fi
  "$prefix/bin/team" help >"$check_dir/help-installed.out" 2>&1; installed_rc=$?
  [ "$installed_rc" -eq 0 ] || {
    printf '已安装入口 help 失败（rc=%s，输出见 %s）\n' "$installed_rc" "$check_dir/help-installed.out"
    return "$installed_rc"
  }
  bash "$t/skills/teamsmith/scripts/team" help >"$check_dir/help-direct.out" 2>&1; direct_rc=$?
  [ "$direct_rc" -eq 0 ] || {
    printf '直接入口 help 失败（rc=%s，输出见 %s）\n' "$direct_rc" "$check_dir/help-direct.out"
    return "$direct_rc"
  }
  if ! diff "$check_dir/help-installed.out" "$check_dir/help-direct.out" >/dev/null; then
    printf 'prefix 的 help 与 bash 入口不一致（已安装输出见 %s，直接输出见 %s）\n' \
      "$check_dir/help-installed.out" "$check_dir/help-direct.out"; return 1
  fi
  # P378：npm 只应给 `team` 建链接 —— 四个信号入口靠窗口前缀注入，不能占用户的全局命令名。
  chk_prefix_bin_scope "$prefix" || return 1
  # P321：安装物还得带上信号闸门的四个入口。npm 的 tarball **不携带 120000 软链** —— 0.3.0 的包里
  # pkill/killall/pgrep/pidof 四个名字全部缺失，装完全部落到 /usr/bin（docs/team/reviews/release-0.3.0.md）。
  # 判据不看名字在不在：在**安装物**的 gated PATH 里用同名 argv 记录桩验拒绝/放行（不发任何信号）。
  chk_prefix_signal_entries "$prefix" || return 1
  printf '私有 prefix 安装后 version/help 与 bash 入口一致；prefix/bin 只有 team；四个 shim 在包内且判定生效（%s/bin/team）\n' "$prefix"
  return 0
}

chk_prefix_bundle_flow() { # <private prefix>（私有 pack 安装 A 的副本）：日常目录误指完整 B 在建目标前失败；恢复后正常 bin/前缀别名成功
  local prefix="$1" A tmpd cwd npmroot B stub out rc alias_prefix A2prefix A2 home_redirect home_bin home_alias
  local real_b_skills real_a2_skills path_stub env_clean
  A="$prefix/lib/node_modules/teamsmith"
  [ -f "$A/package.json" ] && [ -f "$A/skills/teamsmith/scripts/team" ] \
    || { printf 'pack prefix A 不完整：%s' "$A"; return 1; }
  tmpd="$(mktemp -d "$tmp/prefix-bundle.XXXXXX")" || return 1
  cwd="$tmpd/outside-project"; npmroot="$tmpd/npm-prefix-b"; stub="$tmpd/bin/npm"
  mkdir -p "$cwd" "$tmpd/bin" "$npmroot/lib/node_modules" || return 1
  B="$npmroot/lib/node_modules/teamsmith"
  cp -a "$A" "$B" || { printf '无法复制完整 B'; return 1; }
  # shell 的 npm 属于 B：记录调用并回答 root -g 为 B 的 node_modules；产品不得咨询它。
  cat > "$stub" <<EOF
#!/usr/bin/env bash
printf '%s\\n' "\$*" >> "$tmpd/npm-calls.log"
if [ "\${1:-}" = root ] && [ "\${2:-}" = -g ]; then printf '%s\\n' "$npmroot/lib/node_modules"; exit 0; fi
exit 1
EOF
  chmod +x "$stub" || return 1
  : > "$tmpd/npm-calls.log" || return 1
  path_stub="$tmpd/bin:$PATH"
  real_b_skills="$(readlink -f "$B/skills")" || return 1
  # 破坏性样本放在 A 的副本上：把副本内的日常目录指向完整 B，命令必须在创建目标前失败。
  A2prefix="$tmpd/prefix-a-copy"; cp -a "$prefix" "$A2prefix" || return 1
  A2="$A2prefix/lib/node_modules/teamsmith"
  [ -f "$A2/bin/team.mjs" ] || { printf 'prefix 副本缺 bin/team.mjs'; return 1; }
  [ -L "$A2prefix/bin/team" ] || { printf 'prefix 副本没有保留 npm 安装的 bin/team 链接'; return 1; }
  [ "$(readlink -f "$A2prefix/bin/team")" = "$(readlink -f "$A2/bin/team.mjs")" ] \
    || { printf 'prefix 副本的 bin/team 没有解析到包内 bin/team.mjs'; return 1; }
  mv "$A2/skills/teamsmith" "$tmpd/A2-teamsmith-original" || return 1
  ln -s "$B/skills/teamsmith" "$A2/skills/teamsmith" || return 1
  env_clean=(env -u TEAM_ROOT -u TEAM_MAIN_ROOT -u TEAM_PROJECT -u TEAM_SESSION -u TEAM_SKILL_DIR -u TEAM_CONFIG -u TEAM_CONFIG_FILE -u TEAM_STATE_DIR)
  home_redirect="$tmpd/home-redirect"; mkdir -p "$home_redirect" || return 1
  out="$( cd "$cwd" && "${env_clean[@]}" HOME="$home_redirect" PATH="$path_stub" "$A2prefix/bin/team" install 2>&1 )"; rc=$?
  [ "$rc" -ne 0 ] || { printf 'A 日常目录误指完整 B 竟成功：%s' "$(printf '%s' "$out" | tail -1)"; return 1; }
  case "$out" in *"source check failed"*"teamsmith skill directory"*) ;; *) printf 'A 误指 B 的错误输出未点名源问题：%s' "$(printf '%s' "$out" | tr '\n' ' ')"; return 1 ;; esac
  [ ! -e "$home_redirect/.agents" ] || { printf 'A 误指 B 时已创建共享目标/父目录'; return 1; }
  [ ! -s "$tmpd/npm-calls.log" ] || { printf 'A 误指 B 时咨询了 npm（B）'; return 1; }
  rm "$A2/skills/teamsmith" || return 1
  mv "$tmpd/A2-teamsmith-original" "$A2/skills/teamsmith" || return 1
  real_a2_skills="$(readlink -f "$A2/skills")" || return 1
  [ "$real_a2_skills" != "$real_b_skills" ] || { printf '恢复后 A 与 B 指向同一 skills，夹具没生效'; return 1; }
  home_bin="$tmpd/home-bin"; mkdir -p "$home_bin" || return 1
  out="$( cd "$cwd" && "${env_clean[@]}" HOME="$home_bin" PATH="$path_stub" "$A2prefix/bin/team" install 2>&1 )"; rc=$?
  [ "$rc" -eq 0 ] || { printf '恢复后 A 正常 bin install rc=%s: %s' "$rc" "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1; }
  [ -L "$home_bin/.agents/skills/teamsmith.bundle" ] \
    && [ "$(readlink -f "$home_bin/.agents/skills/teamsmith.bundle")" = "$real_a2_skills" ] \
    || { printf '恢复后 A 正常 bin 没有链到 A/skills'; return 1; }
  alias_prefix="$tmpd/prefix-a-alias"; ln -s "$A2prefix" "$alias_prefix" || return 1
  home_alias="$tmpd/home-alias"; mkdir -p "$home_alias" || return 1
  out="$( cd "$cwd" && "${env_clean[@]}" HOME="$home_alias" PATH="$path_stub" "$alias_prefix/bin/team" install 2>&1 )"; rc=$?
  [ "$rc" -eq 0 ] || { printf '恢复后 A 前缀别名 install rc=%s: %s' "$rc" "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1; }
  [ -L "$home_alias/.agents/skills/teamsmith.bundle" ] \
    && [ "$(readlink -f "$home_alias/.agents/skills/teamsmith.bundle")" = "$real_a2_skills" ] \
    || { printf '恢复后 A 前缀别名没有链到 A/skills'; return 1; }
  [ ! -s "$tmpd/npm-calls.log" ] || { printf 'A 的调用咨询了 npm（B）'; return 1; }
  printf '私有 pack：日常目录误指完整 B 在创建前失败；恢复后正常 bin 与前缀别名均链到 A/skills，且未咨询 npm'
}

chk_prefix_bin_scope() { # <prefix>：npm 只给 team 建链接；四个信号入口由窗口前缀注入，不占全局命令名
  local prefix="$1" pkg skill shim t missing="" shadowed="" got sys notsys="" probe want_n ok_n val
  pkg="$prefix/lib/node_modules/teamsmith"
  skill="$pkg/skills/teamsmith"
  shim="$skill/scripts/shim"
  # ① 包里仍带着四个入口：撤掉的是 npm 的全局链接，不是闸门本身
  for t in pkill killall pgrep pidof; do
    [ -f "$shim/$t" ] && [ -x "$shim/$t" ] || missing="${missing:+$missing }$t"
  done
  if [ -n "$missing" ]; then
    printf '安装包里没有可执行的信号闸门入口：%s\n' "$missing"; return 1
  fi
  # ② 用户的全局 prefix/bin 里只有 team
  if [ ! -x "$prefix/bin/team" ]; then
    printf '安装后 prefix/bin 里没有可执行的 team（实际：[%s]）\n' "$(ls -1A "$prefix/bin" 2>/dev/null | tr '\n' ' ')"; return 1
  fi
  for t in pkill killall pgrep pidof; do
    if [ -e "$prefix/bin/$t" ] || [ -L "$prefix/bin/$t" ]; then shadowed="${shadowed:+$shadowed }$t"; fi
  done
  if [ -n "$shadowed" ]; then
    printf '安装后 prefix/bin 里有 %s —— npm 又把信号闸门做成了全局命令（Teamsmith 之外的普通终端敲这些名字会进闸门、exit 64）；它们只应由 team_tmux_shim_exports 注入 PM/worker 窗口的 PATH\n' "$shadowed"
    return 1
  fi
  # ③ 普通 shell：prefix/bin 放在 PATH 最前，pkill/pgrep 仍解析到系统可执行（不是包内 shim）
  for t in pkill pgrep; do
    got="$(PATH="$prefix/bin:/usr/bin:/bin" command -v "$t" 2>/dev/null)"
    sys="$(PATH=/usr/bin:/bin command -v "$t" 2>/dev/null)"
    case "$got" in
      "$pkg"/*|"$prefix"/*)
        printf '普通 shell 里 %s 解析到安装包内 [%s] —— 全局遮蔽还在\n' "$t" "$got"; return 1 ;;
    esac
    if [ -n "$sys" ] && [ "$got" != "$sys" ]; then
      printf '普通 shell 里 %s 解析到 [%s]，不是系统可执行 [%s]\n' "$t" "${got:-<解析不出>}" "$sys"; return 1
    fi
    [ -n "$sys" ] || notsys="${notsys:+$notsys }$t"
  done
  # ④ 管理会话：窗口前缀（team_tmux_shim_exports）仍把四个名字解析到包内的 shim
  probe="$(env -u TEAM_ROOT -u TEAM_MAIN_ROOT -u TEAM_PROJECT -u TEAM_SESSION \
        TEAM_SKILL_DIR="$skill" TEAM_STATE_DIR="$tmp/managed-session-state" bash -c '
    . "$1/skills/teamsmith/scripts/lib/common.sh"
    eval "$(team_tmux_shim_exports)"
    for t in pkill killall pgrep pidof; do printf "%s=%s\n" "$t" "$(command -v "$t" 2>/dev/null)"; done
  ' _ "$pkg" 2>&1)" || {
    printf '从安装包渲染 team_tmux_shim_exports 失败：%s\n' "$(printf '%s' "$probe" | tail -2 | tr '\n' ' ')"; return 1
  }
  want_n=0; ok_n=0
  for t in pkill killall pgrep pidof; do
    want_n=$((want_n + 1))
    val="$(printf '%s\n' "$probe" | sed -n "s/^$t=//p")"
    if [ "$val" = "$shim/$t" ]; then ok_n=$((ok_n + 1)); else
      printf '窗口前缀下 %s 解析到 [%s]，不是包内 shim [%s]\n' "$t" "${val:-<解析不出>}" "$shim/$t"
    fi
  done
  [ "$ok_n" -eq "$want_n" ] || return 1
  printf 'prefix/bin 只有 team；普通 shell 的 pkill/pgrep 仍是系统可执行%s；窗口前缀把四个名字解析回包内 shim\n' \
    "${notsys:+（本机没有系统的 $notsys，只断言「不是包内入口」）}"
  return 0
}

chk_prefix_signal_entries() { # <prefix>：安装物的 pkill/killall/pgrep/pidof 在、解析到安装目录、判定生效
  local prefix="$1" shim backends stub wlog log t form out rc line fargs missing=""
  shim="$prefix/lib/node_modules/teamsmith/skills/teamsmith/scripts/shim"
  backends="$tmp/prefix-signal-backends"; rm -rf "$backends"; mkdir -p "$backends"
  stub="$backends/.witness"
  cat > "$stub" <<'WITNESS'
#!/usr/bin/env bash
printf 'WITNESS tool=%s argc=%s argv=%s\n' "$(basename "$0")" "$#" "$*" >> "${WITNESS_LOG:?}"
[ -n "${WITNESS_OUT:-}" ] && printf '%s\n' "$WITNESS_OUT"
[ -n "${WITNESS_ERR:-}" ] && printf '%s\n' "$WITNESS_ERR" >&2
exit "${WITNESS_EXIT:-0}"
WITNESS
  chmod +x "$stub"
  for t in pkill killall pgrep pidof; do ln -sf .witness "$backends/$t"; done
  for t in pkill killall pgrep pidof; do
    [ -f "$shim/$t" ] && [ -x "$shim/$t" ] || missing="${missing:+$missing }$t"
  done
  if [ -n "$missing" ]; then
    printf '安装包没有携带信号闸门入口（npm 丢 120000 软链的历史形状）：%s\n' "$missing"; return 1
  fi
  # P378：这里**不再**要求 prefix/bin 里有这四个链接（那正是要撤掉的全局遮蔽）；链接形状由
  # chk_prefix_bin_scope 反向钉住。本函数只证明「包里的闸门文件还在、判定没被削弱」。
  for t in pkill killall pgrep pidof; do
    line="$(PATH="$shim:$backends:/usr/bin:/bin" command -v "$t" 2>/dev/null)"
    if [ "$line" != "$shim/$t" ]; then
      printf 'gated PATH 里 %s 解析到 [%s]，不是安装包的入口\n' "$t" "$line"; return 1
    fi
  done
  log="$tmp/prefix-signal-calls.log"; rm -f "$log" "$log.forensics"
  wlog="$tmp/prefix-signal-witness.log"; rm -f "$wlog"
  # 拒绝：exit 64、stdout 留空、同名后端一次也没被执行
  for form in "pkill -f marker" "killall sleep" "pgrep -f marker" "pgrep sleep" "pidof sleep"; do
    read -r -a fargs <<< "$form"
    out="$(env -u TEAM_SIGNAL_REAL PATH="$shim:$backends:/usr/bin:/bin" TEAM_SIGNAL_CALLS_LOG="$log" \
          WITNESS_LOG="$wlog" "$shim/${fargs[0]}" "${fargs[@]:1}" 2>/dev/null)"; rc=$?
    if [ "$rc" != "64" ] || [ -n "$out" ]; then
      printf '安装包入口 [%s] 应拒绝（64 + 空 stdout），实际 rc=%s stdout=[%s]\n' "$form" "$rc" "$out"; return 1
    fi
    unset fargs
  done
  if [ -s "$wlog" ]; then
    printf '拒绝路径执行了同名后端：%s\n' "$(head -2 "$wlog" | tr '\n' ' ')"; return 1
  fi
  # 放行：--help 与显式 -P 的原样 argv / stdout / stderr / 非零状态都来自同名后端
  out="$(env -u TEAM_SIGNAL_REAL PATH="$shim:$backends:/usr/bin:/bin" TEAM_SIGNAL_CALLS_LOG="$log" \
        WITNESS_LOG="$wlog" WITNESS_EXIT=3 WITNESS_OUT=sel-out WITNESS_ERR=sel-err \
        "$shim/pgrep" --help 2>"$tmp/prefix-signal.err")"; rc=$?
  if [ "$rc" != "3" ] || [ "$out" != "sel-out" ] || [ "$(cat "$tmp/prefix-signal.err")" != "sel-err" ]; then
    printf 'pgrep --help 没有原样透传：rc=%s stdout=[%s] stderr=[%s]\n' "$rc" "$out" "$(cat "$tmp/prefix-signal.err")"
    return 1
  fi
  grep -qF 'WITNESS tool=pgrep argc=1 argv=--help' "$wlog" \
    || { printf 'pgrep --help 的 argv 没落到同名后端：[%s]\n' "$(cat "$wlog")"; return 1; }
  out="$(env -u TEAM_SIGNAL_REAL PATH="$shim:$backends:/usr/bin:/bin" TEAM_SIGNAL_CALLS_LOG="$log" \
        WITNESS_LOG="$wlog" WITNESS_EXIT=0 WITNESS_OUT=42 \
        "$shim/pgrep" -P 12 2>/dev/null)"; rc=$?
  if [ "$rc" != "0" ] || [ "$out" != "42" ]; then
    printf 'pgrep -P 12 没有原样透传：rc=%s stdout=[%s]\n' "$rc" "$out"; return 1
  fi
  grep -qF 'WITNESS tool=pgrep argc=2 argv=-P 12' "$wlog" \
    || { printf 'pgrep -P 12 的 argv 没落到 pgrep 后端：[%s]\n' "$(cat "$wlog")"; return 1; }
  grep -qF 'act=pass · tool=pgrep' "$log" \
    || { printf '安装包入口的日志没有 act=pass · tool=pgrep：[%s]\n' "$(cat "$log")"; return 1; }
  grep -qF 'act=refused · tool=pidof' "$log" \
    || { printf '安装包入口的拒绝日志没有 tool=pidof：[%s]\n' "$(cat "$log")"; return 1; }
  return 0
}

check_holds() { # <label> <chk fn> <args...>：判据成立 → 绿
  local label="$1" fn="$2"; shift 2
  local out rc
  out="$("$fn" "$@" 2>&1)"; rc=$?
  if [ "$rc" -eq 0 ]; then ok "$label：$out"; else bad "$label：$out"; fi
}

check_breaks() { # <label> <chk fn> <args...>：判据必须红（翻转侧；夹具/环境失败不算红）
  local label="$1" fn="$2"; shift 2
  local out rc
  out="$("$fn" "$@" 2>&1)"; rc=$?
  if [ "$rc" -eq 0 ]; then
    bad "$label：翻转后判据还绿（没钉住）"
  elif [ "$rc" -eq 3 ] || [ -z "$out" ] \
    || [[ "$out" == *"夹具没生效"* ]] || [[ "$out" == *"没有 CLI"* ]] \
    || [[ "$out" == *"No such file"* ]] || [[ "$out" == *"command not found"* ]]; then
    bad "$label：翻转后因夹具或环境失败，不能算红（$out）"
  else
    ok "$label：翻转后红（$out）"
  fi
}
require_step() { # <步骤> <command...>：必要命令失败立即停，不改成通用 setup/ assertion 状态
  local label="$1" rc; shift
  "$@"; rc=$?
  [ "$rc" -eq 0 ] || required_fail "$label" "$rc"
}

require_holds() { # <label> <chk fn> <args...>：正常对照失败不得进入安装或反例
  local label="$1" fn="$2"; shift 2
  local out rc
  out="$("$fn" "$@" 2>&1)"; rc=$?
  [ "$rc" -eq 0 ] || required_fail "$label" "$rc" "$out"
  ok "$label：$out"
}

require_breaks_match() { # <label> <预期红因与准确路径> <chk fn> <args...>
  local label="$1" needle="$2" fn="$3"; shift 3
  local out rc
  out="$("$fn" "$@" 2>&1)"; rc=$?
  [ "$rc" -ne 0 ] || required_fail "$label：预期失败却通过" 1 "$out"
  [[ "$out" == *"$needle"* ]] || required_fail "$label：实际失败原因或路径不符" "$rc" "$out"
  ok "$label：按预期原因和路径拒绝（$out）"
}

require_prefix_break() { # <label> <global|missing> <tree> <prefix>：只接受指定的四入口故障
  local label="$1" kind="$2" t="$3" prefix="$4" out rc expected
  out="$(chk_installed_prefix "$t" "$prefix" 2>&1)"; rc=$?
  [ "$rc" -ne 0 ] || required_fail "$label：坏包意外通过" 1 "$out"
  case "$kind" in
    global) expected='安装后 prefix/bin 里有 pkill killall pgrep pidof ——' ;;
    missing) expected='安装包里没有可执行的信号闸门入口：pkill killall pgrep pidof' ;;
    *) required_fail "$label：未知预期故障 $kind" 3 ;;
  esac
  case "$out" in
    "$expected"*) ok "$label：四个入口按指定原因失败（$out）" ;;
    *) required_fail "$label：不是指定的四入口故障" "$rc" "$out" ;;
  esac
}

scratch_tree() { # <dir>：复制失败保留原退出，调用方可决定是否必须停止
  local d="$1" rc
  mkdir -p "$d"; rc=$?
  [ "$rc" -eq 0 ] || { printf '无法建私有树：%s\n' "$d" >&2; return "$rc"; }
  ( cd "$tree" && tar -cf - --exclude='./.git' --exclude='*/node_modules' \
      package.json install.sh bin skills ) | tar -C "$d" -xf -
  rc=$?
  [ "$rc" -eq 0 ] || { printf '私有树复制失败：%s\n' "$d" >&2; return "$rc"; }
}

make_signal_symlinks() { # <tree>：四个原入口必须全部变成指定软链，缺一项都不准打包
  local t="$1" name path target rc
  for name in pkill killall pgrep pidof; do
    path="$t/skills/teamsmith/scripts/shim/$name"
    if [ ! -f "$path" ] || [ -L "$path" ] || [ ! -x "$path" ]; then
      printf '⑥ 私有源不是四个可执行普通文件，问题入口：%s\n' "$path" >&2
      return 1
    fi
  done
  for name in pkill killall pgrep pidof; do
    path="$t/skills/teamsmith/scripts/shim/$name"
    rm -f "$path"; rc=$?
    [ "$rc" -eq 0 ] || { printf '⑥ 删除入口失败：%s\n' "$path" >&2; return "$rc"; }
    ln -s signal-gate "$path"; rc=$?
    [ "$rc" -eq 0 ] || { printf '⑥ 建软链失败：%s\n' "$path" >&2; return "$rc"; }
    target="$(readlink "$path")"; rc=$?
    [ "$rc" -eq 0 ] || { printf '⑥ 回读软链失败：%s\n' "$path" >&2; return "$rc"; }
    if [ ! -L "$path" ] || [ "$target" != "signal-gate" ]; then
      printf '⑥ 软链目标不对：%s → %s\n' "$path" "$target" >&2
      return 1
    fi
  done
}

NODE_BIN="$(command -v node 2>/dev/null || true)"
# 反向守卫（M7.2）：整轮夹具跑完，真实仓库的收件箱必须一个字节都没变
inbox_before="$(inbox_hash "$tree")"

# ── P400 · AGENTS 受管段夹具（change: instruction-context-slimming）─────────────────────────
# 夹具由测试自己拼：head（到 begin 行、含）+ 旧正文 + tail（end 行起、含）；期望文件用「同参数渲染出的
# 受管段」拼回去，然后整文件逐字节比较 —— 「正文用了 begin 行自己的终止符」「EOF 不多一个字节」
# 「行尾不被归一化」这类差异会直接红，而不是靠范围断言近似。围栏外的示例（引用两行标记、旧名标记）
# 是普通内容，必须原样留着：改写它就是丢用户字节。
agents_head() { # <file> <crlf 0|1>：围栏外示例 + 空行 + 整份行尾之后是 begin 行（head 的最后一行）
  cat > "$1" <<'AGH'
# Project handbook

## 项目规则（标记外）
- 永远用中文回复。
- 门禁：make check。

## Quoted markers are ordinary content
Inline `<!-- teamsmith:begin -->` in prose and `<!-- teamsmith:end -->` too.
  <!-- teamsmith:begin -->

```md
<!-- teamsmith:begin -->
<!-- teamsmith:end -->
```

<!-- teamsmith:begin -->
AGH
  [ "${2:-0}" = "1" ] && sed -i 's/$/\r/' "$1"
  return 0
}
agents_old_body() { # <file>：测试自造的冗长旧受管正文（唯一哨兵 + 超过当前渲染长度的说明行）
  { printf 'OLD-MANAGED-BODY-块内的旧项目规则\n'; printf '\n'
    awk 'BEGIN { for (i = 1; i <= 400; i++) printf "旧版协议段第 %03d 行：这一段只用来说明旧受管段比当前渲染结果长。\n", i }'
  } > "$1"
  return 0
}
agents_tail() { # <file> <crlf 0|1>：end 行（tail 的第一行）+ 尾部项目规则
  cat > "$1" <<'AGT'
<!-- teamsmith:end -->

## 尾部规则（标记外）
- 不问就动手。
- 门禁：make check。
AGT
  [ "${2:-0}" = "1" ] && sed -i 's/$/\r/' "$1"
  return 0
}
agents_legacy_pair() { # <head-in> <tail-in> <head-exp> <tail-exp>：受管对换旧名；围栏里的旧名示例两侧都有
  cp "$1" "$3"; cp "$2" "$4"
  # 期望侧的 head 也要带那份围栏示例（它是标记外内容，必须原样保留），但不换成旧名受管对
  printf '```md\n<!-- pi-team:begin -->\n<!-- pi-team:end -->\n```\n\n' | cat - "$3" > "$3.tmp" && mv "$3.tmp" "$3"
  printf '```md\n<!-- pi-team:begin -->\n<!-- pi-team:end -->\n```\n\n' | cat - "$1" > "$1.tmp" && mv "$1.tmp" "$1"
  sed -i '$ s|<!-- teamsmith:begin -->|<!-- pi-team:begin -->|' "$1"
  sed -i '1 s|<!-- teamsmith:end -->|<!-- pi-team:end -->|' "$2"
  return 0
}
agents_case_body() { # <render> <crlf 0|1> <out>：渲染结果去掉两行标记 = 受管段正文
  sed '1d;$d' "$1" > "$3"
  [ "${2:-0}" = "1" ] && sed -i 's/$/\r/' "$3"
  return 0
}
agents_run_case() { # <tree> <repo> <render> <label> <head-crlf> <tail-crlf> <body-crlf> <final-newline> <legacy> → 0/1
  local t="$1" p="$2" render="$3" label="$4" hcrlf="${5:-0}" tcrlf="${6:-0}" bcrlf="${7:-0}" fnl="${8:-1}" legacy="${9:-0}"
  local d="$p/.agents-fixture" rc
  rm -rf "$d"; mkdir -p "$d"
  agents_head "$d/head" "$hcrlf"; agents_tail "$d/tail" "$tcrlf"
  cp "$d/head" "$d/head.exp"; cp "$d/tail" "$d/tail.exp"
  [ "$legacy" = "1" ] && agents_legacy_pair "$d/head" "$d/tail" "$d/head.exp" "$d/tail.exp"
  agents_old_body "$d/oldbody"   # 测试自造的冗长旧受管段（比当前渲染结果长 → 刷新后文件必须变短）
  [ "$fnl" = "0" ] && { truncate -s -1 "$d/tail"; truncate -s -1 "$d/tail.exp"; }   # 末行没有换行
  cat "$d/head" "$d/oldbody" "$d/tail" > "$p/AGENTS.md"
  cp "$p/AGENTS.md" "$d/old.md"
  run_tree "$t" "$p" init --session "$(basename "$p")" --agents "dev verify" --vcs local --gates true \
    --task-models 'routine=deepseek/deepseek-flash analysis=xai/grok-4.6 verify=kimi-coding/k3-256k' \
    --pm-model 'deepseek/deepseek-flash' >"$d/init.log" 2>&1; rc=$?
  [ "$rc" = "0" ] || { printf '%s：init 非 0（%s）\n%s' "$label" "$(tail -1 "$d/init.log")" "$(cat "$d/init.log")"; return 1; }
  agents_case_body "$render" "$bcrlf" "$d/body"
  cat "$d/head.exp" "$d/body" "$d/tail.exp" > "$d/expected"
  cmp -s "$d/expected" "$p/AGENTS.md" || {
    printf '%s：整文件与期望不同（实际 %s 字节 / 期望 %s 字节）%s' "$label" \
      "$(wc -c < "$p/AGENTS.md")" "$(wc -c < "$d/expected")" "$(diff <(od -c "$d/expected") <(od -c "$p/AGENTS.md") | head -4 | tr '\n' ' ')"
    return 1
  }
  # 计数在去掉 CR 的副本上做（CRLF 夹具的行内容带着 \r，逐字节比较由上面的整文件 cmp 负责）
  tr -d '\r' < "$p/AGENTS.md" > "$d/nocr"
  [ "$(grep -cxF '<!-- teamsmith:begin -->' "$d/nocr")" -ge 1 ] \
    || { printf '%s：刷新后没有当前名 begin 行' "$label"; return 1; }
  if [ "$legacy" = "1" ]; then
    # 旧名只允许留在围栏外的示例里（一行 begin、一行 end），受管对已迁移
    [ "$(grep -cxF '<!-- pi-team:begin -->' "$d/nocr")" = "1" ] \
      || { printf '%s：围栏外的旧名示例没保住（%s 行）' "$label" "$(grep -cxF '<!-- pi-team:begin -->' "$d/nocr")"; return 1; }
    [ "$(grep -cxF '<!-- pi-team:end -->' "$d/nocr")" = "1" ] \
      || { printf '%s：围栏里的旧名 end 示例没保住' "$label"; return 1; }
  fi
  [ "$(wc -c < "$d/old.md")" -ge "$(wc -c < "$p/AGENTS.md")" ] \
    || { printf '%s：刷新后文件没有变短（旧 %s / 新 %s）' "$label" "$(wc -c < "$d/old.md")" "$(wc -c < "$p/AGENTS.md")"; return 1; }
  printf '%s：块外字节逐字节保留、受管段等于独立渲染（%s 字节）' "$label" "$(wc -c < "$p/AGENTS.md")"
  return 0
}

# ── P402 · 既有契约的渲染参数（change: instruction-context-slimming · 现场缺陷面）──────────────
# 现场（PM 2026-11-03 实测）：`TEAM_SESSION=teamsmith`、`TEAM_AGENTS="dev verify dev2 dev3 dev-bob"` 的
# 既有契约上跑裸 `team init --no-skills`，受管块写成 `pm-skills:pm` / `dev verify` —— 会话名取了目录名，
# 名册取自契约或硬编码默认。判据两半：既有契约 → 契约会话/窗口/docs 仍按契约写入与落盘且名册/门禁取契约值、
# 受管块不固定来源字面（整块逐字节等于同参数显式渲染）；无契约的新项目 → 目录名写入默认会话 + 默认名册 + 默认 docs/team。
init_cfg_fixture() { # <tree> <repo> [init flags]：把非默认的渲染参数写进契约（P402 的既有契约夹具）
  local t="$1" p="$2"; shift 2
  run_tree "$t" "$p" init "$@" --session cfg-session --agents "alice bob carol" \
    --pm-window cfg-pm --docs docs/crew --vcs local --gates "make check" \
    --task-models 'routine=deepseek/deepseek-flash analysis=xai/grok-4.6 verify=kimi-coding/k3-256k' \
    --pm-model 'deepseek/deepseek-flash'
}

chk_init_render_from_config() { # <tree> <已 init 的仓库>：裸 init 取契约现值，既有契约字节不变
  local t="$1" p="$2" base cfg before after out rc e
  cfg="$p/.pi/team/config.sh"; base="$(basename "$p")"
  [ -f "$cfg" ] || { printf '夹具没有既有契约（这是对照组的形状）'; return 1; }
  before="$(file_hash "$cfg")"
  out="$(run_tree "$t" "$p" init 2>&1)"; rc=$?
  [ "$rc" = "0" ] || { printf '裸 init rc=%s（%s）' "$rc" "$(printf '%s\n' "$out" | tail -1)"; return 1; }
  after="$(file_hash "$cfg")"
  [ "$before" = "$after" ] || { printf '裸 init 改了既有契约（sha %s → %s）' "$before" "$after"; return 1; }
  # 承重判据：参考树与裸 init 都默认安装，整块逐字节比较；单项 grep 只用来点名是哪一条错。
  e="$p.expected"; rm -rf "$e"; git_new "$e"
  init_cfg_fixture "$t" "$e" >/dev/null 2>&1 || { printf '参考渲染（同一组参数显式 init）失败'; return 1; }
  cmp -s "$e/AGENTS.md" "$p/AGENTS.md" || {
    local _roster_exp _roster_act
    _roster_exp="$(grep -m1 -F 'Roster: ' "$e/AGENTS.md")" && _roster_exp="${_roster_exp#Roster: }" && _roster_exp="${_roster_exp%% (*}" || _roster_exp=""
    _roster_act="$(grep -m1 -F 'Roster: ' "$p/AGENTS.md")" && _roster_act="${_roster_act#Roster: }" && _roster_act="${_roster_act%% (*}" || _roster_act=""
    printf '裸 init 的受管块与同参数的显式渲染不同（实际 %s 字节 / 期望 %s 字节）：%s' \
      "$(wc -c < "$p/AGENTS.md")" "$(wc -c < "$e/AGENTS.md")" \
      "$(diff "$e/AGENTS.md" "$p/AGENTS.md" | head -6 | tr '\n' ' ')"
    if [ "$_roster_exp" = "alice bob carol" ] && [ "$_roster_act" = "dev verify" ]; then
      printf '\n名册回落对照=[%s]->[%s]' "$_roster_exp" "$_roster_act"
    fi
    printf '\n'
    return 1
  }
  grep -qF 'TEAM_SESSION="cfg-session"' "$cfg" && grep -qF 'TEAM_PM_WINDOW="cfg-pm"' "$cfg" \
    && grep -qF 'TEAM_DOCS_DIR="docs/crew"' "$cfg" \
    || { printf '裸 init 改写或丢失了契约里的会话/窗口/docs 参数'; return 1; }
  grep -qF "tmux \`$base:pm\`" "$p/AGENTS.md" \
    && { printf '受管段把会话名写成了固定目录名（%s）' "$base"; return 1; }
  [ "$(grep -cF 'Roster: alice bob carol (editable' "$p/AGENTS.md" || true)" = "1" ] \
    || { printf '受管段没写契约里的名册（实际：%s）' "$(grep -m1 -F 'Roster:' "$p/AGENTS.md")"; return 1; }
  grep -qF 'Roster: dev verify' "$p/AGENTS.md" \
    && { printf '受管段把名册写成了硬编码默认（dev verify）'; return 1; }
  { [ -f "$p/docs/crew/OWNERSHIP.md" ] && grep -qF 'docs/crew/reviews/' "$p/docs/crew/OWNERSHIP.md" \
    && [ "$(grep -cE 'cfg-session|cfg-pm|docs/crew' "$p/AGENTS.md" || true)" = "0" ] \
    && [ "$(grep -cF '`threads/<agent>.md`' "$p/AGENTS.md" || true)" = "1" ]; } \
    || { printf '受管段或骨架没按契约 docs/crew 落盘、或受管段固定了来源字面'; return 1; }
  [ ! -e "$p/docs/team" ] || { printf '裸 init 又回到默认 docs/team（契约写的是 docs/crew）'; return 1; }
  [ "$(grep -cF 'Gates are `make check`;' "$p/AGENTS.md" || true)" = "1" ] \
    || { printf '受管段没写契约里的门禁（实际：%s）' "$(grep -m1 -F 'Gates are' "$p/AGENTS.md")"; return 1; }
  printf '裸 init 保留契约参数与 docs/crew 写入，受管块不固定来源，名册与门禁取契约值，整块等于显式渲染，契约字节不变'
  return 0
}

chk_init_defaults_fresh() { # <tree> <无契约的仓库>：新项目裸 init 仍写目录名与默认名册
  local t="$1" p="$2" base out rc
  base="$(basename "$p")"
  [ ! -f "$p/.pi/team/config.sh" ] || { printf '对照夹具已经有契约了（应是无契约的新项目）'; return 1; }
  out="$(run_tree "$t" "$p" init --no-skills \
    --task-models 'routine=deepseek/deepseek-flash analysis=xai/grok-4.6 verify=kimi-coding/k3-256k' \
    --pm-model 'deepseek/deepseek-flash' 2>&1)"; rc=$?
  [ "$rc" = "0" ] || { printf '无契约 init rc=%s（%s）' "$rc" "$(printf '%s\n' "$out" | tail -1)"; return 1; }
  grep -qF "TEAM_SESSION=\"$base\"" "$p/.pi/team/config.sh" && ! grep -qF "$base:pm" "$p/AGENTS.md" \
    || { printf '新项目默认会话没按目录名写入配置、或固定进了受管段（实际：%s）' "$(grep -m1 -F 'A **PM (orchestrator)**' "$p/AGENTS.md")"; return 1; }
  [ "$(grep -cF 'Roster: dev verify (editable' "$p/AGENTS.md" || true)" = "1" ] \
    || { printf '新项目没写默认名册（实际：%s）' "$(grep -m1 -F 'Roster:' "$p/AGENTS.md")"; return 1; }
  { [ -f "$p/docs/team/OWNERSHIP.md" ] && grep -qF 'docs/team/reviews/' "$p/docs/team/OWNERSHIP.md" \
    && [ "$(grep -cF '`threads/<agent>.md`' "$p/AGENTS.md" || true)" = "1" ] \
    && ! grep -qF 'docs/team/threads/' "$p/AGENTS.md"; } \
    || { printf '新项目没把骨架写进默认 docs/team、或受管段固定了默认 docs 路径'; return 1; }
  printf '无契约：目录名 %s 写入默认会话配置与默认 docs/team 骨架 + 默认名册 dev verify + 受管块不固定来源' "$base"
  return 0
}

chk_agents_refresh() { # <tree> <repo>：LF / CRLF / 末行无换行 / 旧名标记 四例都整文件等于期望
  local t="$1" p="$2"
  local render="$p/.agents-render"
  [ -f "$p/AGENTS.md" ] || { printf '夹具仓库没有 AGENTS.md（没 init 过）'; return 1; }
  cp "$p/AGENTS.md" "$render"
  [ "$(head -1 "$render")" = '<!-- teamsmith:begin -->' ] && [ "$(tail -1 "$render")" = '<!-- teamsmith:end -->' ] \
    || { printf '参照渲染不是一整块受管段（首/末行不是标记）'; return 1; }
  agents_run_case "$t" "$p" "$render" 'LF' 0 0 0 1 0 || return 1
  agents_run_case "$t" "$p" "$render" 'CRLF' 1 1 1 1 0 || return 1
  agents_run_case "$t" "$p" "$render" '混合行尾（标记外 CRLF 段 + LF 段）' 1 0 1 1 0 || return 1
  agents_run_case "$t" "$p" "$render" '末行无换行' 0 0 0 0 0 || return 1
  agents_run_case "$t" "$p" "$render" '旧名标记迁移' 0 0 0 1 1 || return 1
  return 0
}

# ── P577 · team install（用户级整包 skill 链接）夹具 ─────────────────────────────────────
gs_src_of() { # <tree> → 该树被链接的整包 skills 目录（真实路径）
  printf '%s/skills\n' "$(cd -P "$1" && pwd -P)"
}
gs_manifest() { # <dir> <outfile>：根自身 + 全树类型/权限/属主/链接自身身份/路径/链接文本/大小 + 普通文件哈希；任何失败都返回非 0
  local d="$1" out="$2" tree="$2.tree" sums="$2.sha"
  [ -d "$d" ] || { printf 'gs_manifest: 不是目录：%s\n' "$d" >&2; return 1; }
  if ! ( cd "$d" || exit 1
         find . -mindepth 1 -printf '%y\t%m\t%u:%g\t%D:%i\t%P\t%l\t%s\n' \
           | awk -F'\t' 'BEGIN{OFS="\t"} {if ($1=="d") $7="-"; print}' \
           | LC_ALL=C sort > "$tree" || exit 1
         find . -type f ! -type l -print0 | LC_ALL=C sort -z | xargs -0 -r sha256sum > "$sums" || exit 1
       ); then
    rm -f "$tree" "$sums"
    return 1
  fi
  if ! { printf '%s\n' '--root--'; stat -c '%d:%i %f %a %u:%g' "$d" || exit 1; printf '%s\n' '--tree--'; cat "$tree" || exit 1; printf '%s\n' '--sha--'; cat "$sums" || exit 1; } > "$out"; then
    rm -f "$tree" "$sums" "$out"
    return 1
  fi
  rm -f "$tree" "$sums"
  return 0
}
gs_tree_meta() { # <dir> <outfile>：全树元数据（类型/权限/属主/身份/大小/mtime/路径/链接文本），不读大文件内容
  local d="$1" out="$2" tmpout="$2.tmp"
  [ -d "$d" ] || { printf 'gs_tree_meta: 不是目录：%s\n' "$d" >&2; return 1; }
  if ! ( cd "$d" || exit 1
         { printf '%s\n' '--root--'; stat -c '%d:%i %f %a %u:%g %Y' "$d" || exit 1
           find . -mindepth 1 -printf '%y\t%m\t%u:%g\t%D:%i\t%s\t%T@\t%P\t%l\n' | LC_ALL=C sort
         } > "$tmpout" || exit 1 ); then
    rm -f "$tmpout"
    return 1
  fi
  mv "$tmpout" "$out" || { rm -f "$tmpout"; return 1; }
  return 0
}
gs_parent_identity() { # <dir> → 目录自身身份（设备/inode/类型权限/属主）
  stat -c '%d:%i %f %a %u:%g' "$1"
}
gs_link_identity() { # <link> → 链接自身身份（不跟随；设备/inode）
  stat -c '%d:%i' "$1"
}
gs_run() { # <tree> <cwd> <home> [VAR=VAL ...] -- <team args...> → stdout+stderr；rc 是命令自己的
  local t="$1" cwd="$2" home="$3"; shift 3
  local -a extra=()
  while [ "$#" -gt 0 ] && [ "$1" != "--" ]; do extra+=("$1"); shift; done
  [ "$#" -gt 0 ] && shift
  ( cd "$cwd" && env -u TEAM_ROOT -u TEAM_MAIN_ROOT -u TEAM_PROJECT -u TEAM_SESSION \
      -u TEAM_SKILL_DIR -u TEAM_CONFIG -u TEAM_CONFIG_FILE -u TEAM_STATE_DIR HOME="$home" "${extra[@]}" \
      bash "$t/skills/teamsmith/scripts/team" "$@" 2>&1 )
}
gs_has_one_link_line() { # <output>
  printf '%s\n' "$1" | awk 'index($0,"  link  "){n++} END{exit (n==1?0:1)}'
}
gs_chk_ok() { # <tree>：空 HOME/非项目目录的精确单链、源与结果；二次同源 skip 不变
  local t="$1" tmpd home cwd out rc bundle want name entries got_bundle
  tmpd="$(mktemp -d "$tmp/gs-ok.XXXXXX")" || return 1
  home="$tmpd/home"; cwd="$tmpd/not-a-project"; mkdir -p "$home" "$cwd"
  gs_manifest "$cwd" "$tmpd/cwd.before" || return 1
  out="$(gs_run "$t" "$cwd" "$home" -- install)"; rc=$?
  [ "$rc" -eq 0 ] || { printf 'fresh install rc=%s: %s' "$rc" "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1; }
  gs_has_one_link_line "$out" || { printf 'fresh install did not report exactly one link line: %s' "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1; }
  bundle="$home/.agents/skills/teamsmith.bundle"; want="$(gs_src_of "$t")"
  parent_id0="$(gs_parent_identity "$home/.agents/skills")" || return 1
  bundle_id0="$(gs_link_identity "$bundle")" || return 1
  case "$out" in *"$bundle"*"$want"*) ;; *) printf 'install output misses destination/source: %s' "$(printf '%s' "$out" | tail -1)"; return 1 ;; esac
  if [ -L "$bundle" ]; then got_bundle="$(readlink -f "$bundle")"; else got_bundle=absent; fi
  [ -L "$bundle" ] && [ "$got_bundle" = "$want" ] \
    || { printf 'bundle link wrong: %s -> %s (want %s)' "$bundle" "$got_bundle" "$want"; return 1; }
  entries="$(ls -1A "$home/.agents/skills")" || return 1
  [ "$entries" = "teamsmith.bundle" ] || { printf 'destination contained [%s] instead of only teamsmith.bundle' "$entries"; return 1; }
  for name in teamsmith teamsmith-worker teamsmith-config teamsmith-init handover; do
    [ -f "$bundle/$name/SKILL.md" ] || { printf 'linked directory misses %s/SKILL.md' "$name"; return 1; }
  done
  gs_manifest "$cwd" "$tmpd/cwd.after" || return 1
  cmp -s "$tmpd/cwd.before" "$tmpd/cwd.after" || { printf 'install wrote something into the caller cwd'; return 1; }
  gs_manifest "$home" "$tmpd/home.before" || return 1
  out="$(gs_run "$t" "$cwd" "$home" -- install)"; rc=$?
  [ "$rc" -eq 0 ] || { printf 'second install rc=%s: %s' "$rc" "$(printf '%s' "$out" | tail -1)"; return 1; }
  case "$out" in *'  skip  '*) ;; *) printf 'second install did not report skip: %s' "$(printf '%s' "$out" | tail -1)"; return 1 ;; esac
  gs_manifest "$home" "$tmpd/home.after" || return 1
  cmp -s "$tmpd/home.before" "$tmpd/home.after" || { printf 'second install changed the home tree'; return 1; }
  [ "$(gs_link_identity "$bundle")" = "$bundle_id0" ] || { printf 'second install changed the bundle link identity'; return 1; }
  [ "$(gs_parent_identity "$home/.agents/skills")" = "$parent_id0" ] || { printf 'second install changed the shared parent identity'; return 1; }
  printf '唯一整包链接、源/目标/结果清楚、无项目写入、二次 skip 且逐项不变'
}
gs_chk_extra() { # <tree>：scratch 树加一个未登记的有效 Skill，整包链接照样包含它且不改清单
  local t="$1" ft="$tmp/gs-extra-src" home="$tmp/gs-extra-home" out rc bundle
  rm -rf "$ft" "$home"
  scratch_tree "$ft" || return 1
  mkdir -p "$ft/skills/future-skill" || return 1
  printf -- '---\nname: future-skill\ndescription: future fixture skill\n---\n# future\n' > "$ft/skills/future-skill/SKILL.md" || return 1
  mkdir -p "$home" || return 1
  out="$(gs_run "$ft" "$tmp" "$home" -- install)"; rc=$?
  [ "$rc" -eq 0 ] || { printf 'install with extra skill rc=%s: %s' "$rc" "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1; }
  bundle="$home/.agents/skills/teamsmith.bundle"
  [ "$(readlink -f "$bundle")" = "$(gs_src_of "$ft")" ] \
    || { printf 'bundle does not point to the whole scratch skills directory'; return 1; }
  [ -f "$bundle/future-skill/SKILL.md" ] || { printf 'extra unregistered skill not reachable through bundle'; return 1; }
  [ -f "$bundle/handover/SKILL.md" ] || { printf 'handover not reachable through bundle'; return 1; }
  printf '未登记的有效 Skill 也经由整包链接可达'
}
gs_chk_ignores_project() { # <tree>：cwd 项目与继承的 TEAM_* 都不参与，链接只认所调用包
  local t="$1" tmpd proj home out rc
  tmpd="$(mktemp -d "$tmp/gs-project.XXXXXX")" || return 1
  proj="$tmpd/proj"; git_new "$proj" || return 1
  printf '# project\n' > "$proj/README.md" || return 1
  home="$tmpd/home"; mkdir -p "$home" || return 1
  gs_manifest "$proj" "$tmpd/proj.before" || return 1
  out="$(gs_run "$t" "$proj" "$home" \
    TEAM_ROOT="$proj" TEAM_MAIN_ROOT="$proj" TEAM_PROJECT=foreign TEAM_SESSION=foreign \
    TEAM_SKILL_DIR="$tmpd/other/skills/teamsmith" TEAM_CONFIG="$proj/.pi/team/config.sh" \
    TEAM_STATE_DIR="$proj/.pi/team/state" -- install)"; rc=$?
  [ "$rc" -eq 0 ] || { printf 'install with inherited identity rc=%s: %s' "$rc" "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1; }
  [ "$(readlink -f "$home/.agents/skills/teamsmith.bundle")" = "$(gs_src_of "$t")" ] \
    || { printf 'link did not follow the invoked package'; return 1; }
  gs_manifest "$proj" "$tmpd/proj.after" || return 1
  cmp -s "$tmpd/proj.before" "$tmpd/proj.after" || { printf 'install changed the caller project or created .pi there'; return 1; }
  printf '项目与继承身份不参与：链接指向所调用树、项目逐字节逐权限不变'
}
gs_chk_old_entries() { # <tree>：旧直接入口/断链/手写 handover/无关条目/设置/旧项目配置全保留，只新增 bundle
  local t="$1" tmpd home proj out rc marker dest bundle want before_entry
  tmpd="$(mktemp -d "$tmp/gs-old.XXXXXX")" || return 1
  home="$tmpd/home"; proj="$tmpd/old-project"
  mkdir -p "$home/.agents/skills" "$home/.pi/agent" "$tmpd/old-current" "$tmpd/old-older" "$tmpd/unrelated" || return 1
  printf 'current direct\n' > "$tmpd/old-current/SKILL.md"; chmod 0644 "$tmpd/old-current/SKILL.md" || return 1
  printf 'older direct\n' > "$tmpd/old-older/SKILL.md"; chmod 0644 "$tmpd/old-older/SKILL.md" || return 1
  printf 'unrelated\n' > "$tmpd/unrelated/SKILL.md"; chmod 0644 "$tmpd/unrelated/SKILL.md" || return 1
  ln -s "$tmpd/old-current" "$home/.agents/skills/teamsmith" || return 1
  ln -s "$tmpd/old-older" "$home/.agents/skills/teamsmith-init" || return 1
  ln -s "$tmpd/missing-old-entry" "$home/.agents/skills/teamsmith-worker" || return 1
  mkdir -p "$home/.agents/skills/handover" || return 1
  printf '# handwritten handover\n' > "$home/.agents/skills/handover/SKILL.md" || return 1
  printf 'hand notes\n' > "$home/.agents/skills/handover/notes.txt" || return 1
  chmod 0640 "$home/.agents/skills/handover/SKILL.md" || return 1
  chmod 0600 "$home/.agents/skills/handover/notes.txt" || return 1
  ln -s "$tmpd/unrelated" "$home/.agents/skills/unrelated-skill" || return 1
  printf 'keep note\n' > "$home/.agents/skills/note.txt"; chmod 0600 "$home/.agents/skills/note.txt" || return 1
  printf '{"theme":"dark"}\n' > "$home/.pi/agent/settings.json"; chmod 0640 "$home/.pi/agent/settings.json" || return 1
  git_new "$proj" || return 1
  mkdir -p "$proj/.pi/team" "$proj/.pi/skills/teamsmith" "$proj/.pi/extensions" "$proj/docs/team" || return 1
  marker="$tmpd/sourced-marker"
  printf 'touch %q\nTEAM_ROOT=%q\n' "$marker" "$proj" > "$proj/.pi/team/config.sh" || return 1
  chmod 0640 "$proj/.pi/team/config.sh" || return 1
  printf 'project copy\n' > "$proj/.pi/skills/teamsmith/SKILL.md" || return 1
  printf '// project extension\n' > "$proj/.pi/extensions/team.ts" || return 1
  printf '# project\n' > "$proj/AGENTS.md" || return 1
  dest="$home/.agents/skills/teamsmith.bundle"
  before_entry="$(gs_parent_identity "$home/.agents/skills")" || return 1
  gs_manifest "$home" "$tmpd/home.before" || return 1
  gs_manifest "$proj" "$tmpd/proj.before" || return 1
  gs_tree_meta "$(gs_src_of "$t")" "$tmpd/src.before" || return 1
  gs_manifest "$tmpd/old-current" "$tmpd/old-current.before" || return 1
  gs_manifest "$tmpd/old-older" "$tmpd/old-older.before" || return 1
  gs_manifest "$tmpd/unrelated" "$tmpd/unrelated.before" || return 1
  out="$(gs_run "$t" "$proj" "$home" TEAM_ROOT="$proj" TEAM_MAIN_ROOT="$proj" TEAM_CONFIG="$proj/.pi/team/config.sh" TEAM_CONFIG_FILE="$proj/.pi/team/config.sh" -- install --config "$proj/.pi/team/config.sh")"; rc=$?
  [ "$rc" -eq 0 ] || { printf 'install with old entries rc=%s: %s' "$rc" "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1; }
  gs_has_one_link_line "$out" || { printf 'install did not report exactly one link line'; return 1; }
  bundle="$dest"; want="$(gs_src_of "$t")"
  [ -L "$bundle" ] && [ "$(readlink -f "$bundle")" = "$want" ] || { printf 'bundle link is wrong'; return 1; }
  [ ! -e "$marker" ] || { printf 'old project config was sourced (marker exists)'; return 1; }
  [ "$(gs_parent_identity "$home/.agents/skills")" = "$before_entry" ] || { printf 'shared parent identity changed'; return 1; }
  [ "$(readlink "$home/.agents/skills/teamsmith")" = "$tmpd/old-current" ] || { printf 'old direct link changed'; return 1; }
  [ "$(readlink "$home/.agents/skills/teamsmith-init")" = "$tmpd/old-older" ] || { printf 'older direct link changed'; return 1; }
  [ -L "$home/.agents/skills/teamsmith-worker" ] && [ "$(readlink "$home/.agents/skills/teamsmith-worker")" = "$tmpd/missing-old-entry" ] || { printf 'broken direct link changed'; return 1; }
  [ "$(stat -c '%a' "$home/.agents/skills/handover/SKILL.md")" = "640" ] || { printf 'handwritten handover mode changed'; return 1; }
  cmp -s "$home/.agents/skills/handover/SKILL.md" <(printf '# handwritten handover\n') || { printf 'handwritten handover bytes changed'; return 1; }
  gs_manifest "$home" "$tmpd/home.after" || return 1
  awk -F'\t' '$5 != ".agents/skills/teamsmith.bundle"' "$tmpd/home.after" > "$tmpd/home.nobundle" || return 1
  cmp -s "$tmpd/home.before" "$tmpd/home.nobundle" || { printf 'existing home entries/settings changed beyond the new bundle link'; return 1; }
  gs_manifest "$proj" "$tmpd/proj.after" || return 1
  cmp -s "$tmpd/proj.before" "$tmpd/proj.after" || { printf 'old project files/resources changed'; return 1; }
  gs_tree_meta "$(gs_src_of "$t")" "$tmpd/src.after" || return 1
  cmp -s "$tmpd/src.before" "$tmpd/src.after" || { printf 'package source tree changed'; return 1; }
  gs_manifest "$tmpd/old-current" "$tmpd/old-current.after" || return 1
  cmp -s "$tmpd/old-current.before" "$tmpd/old-current.after" || { printf 'external direct current page changed'; return 1; }
  gs_manifest "$tmpd/old-older" "$tmpd/old-older.after" || return 1
  cmp -s "$tmpd/old-older.before" "$tmpd/old-older.after" || { printf 'external direct older page changed'; return 1; }
  gs_manifest "$tmpd/unrelated" "$tmpd/unrelated.after" || return 1
  cmp -s "$tmpd/unrelated.before" "$tmpd/unrelated.after" || { printf 'unrelated external skill changed'; return 1; }
  printf '旧直接入口/断链/手写 handover/无关条目/设置/旧项目资源逐字节逐权限保留，配置未 source，仅新增 bundle'
}
gs_chk_parent_alias() { # <tree> <same|sub|outside>：共享父目录别名（直接同源根 / 源内子目录 / 普通外部别名）
  local t="$1" mode="$2" tmpd home cwd src out rc bundle real_shared before after
  tmpd="$(mktemp -d "$tmp/gs-parent.XXXXXX")" || return 1
  home="$tmpd/home"; cwd="$tmpd/cwd"; mkdir -p "$home/.agents" "$cwd" || return 1
  src="$(gs_src_of "$t")"; bundle="$home/.agents/skills/teamsmith.bundle"
  gs_tree_meta "$src" "$tmpd/src.before" || return 1
  case "$mode" in
    same) ln -s "$src" "$home/.agents/skills" || return 1 ;;
    sub) ln -s "$src/teamsmith" "$home/.agents/skills" || return 1 ;;
    outside)
      real_shared="$tmpd/real-shared"; mkdir -p "$real_shared" || return 1
      ln -s "$real_shared" "$home/.agents/skills" || return 1 ;;
    *) printf 'unknown parent alias mode %s' "$mode"; return 1 ;;
  esac
  out="$(gs_run "$t" "$cwd" "$home" -- install)"; rc=$?
  gs_tree_meta "$src" "$tmpd/src.after" || return 1
  cmp -s "$tmpd/src.before" "$tmpd/src.after" || { printf '%s parent alias: source tree changed' "$mode"; return 1; }
  case "$mode" in
    same)
      [ "$rc" -eq 0 ] || { printf 'same parent alias rc=%s: %s' "$rc" "$(printf '%s' "$out" | tail -1)"; return 1; }
      case "$out" in *'  skip  '*) ;; *) printf 'same parent alias not reported as skip: %s' "$(printf '%s' "$out" | tail -1)"; return 1 ;; esac
      case "$out" in *'  link  '*) printf 'same parent alias reported a link creation'; return 1 ;; esac
      [ ! -e "$bundle" ] && [ ! -L "$bundle" ] || { printf 'same parent alias wrote a target into the source tree'; return 1; }
      printf '共享父目录直接指向源 skills 根：skip、不写源、不报新建' ;;
    sub)
      [ "$rc" -ne 0 ] || { printf 'sub parent alias unexpectedly rc=0'; return 1; }
      case "$out" in *"source check failed"*"resolves inside the package skills tree"*) ;; *) printf 'sub parent alias wrong refusal: %s' "$(printf '%s' "$out" | tr '\n' ' ')"; return 1 ;; esac
      [ ! -e "$bundle" ] && [ ! -L "$bundle" ] || { printf 'sub parent alias wrote into source subtree'; return 1; }
      printf '共享父目录落在源内子目录：拒绝且不写源/目标' ;;
    outside)
      [ "$rc" -eq 0 ] || { printf 'outside parent alias rc=%s: %s' "$rc" "$(printf '%s' "$out" | tail -1)"; return 1; }
      [ -L "$bundle" ] && [ "$(readlink -f "$bundle")" = "$src" ] || { printf 'outside parent alias link wrong'; return 1; }
      [ "$(ls -1A "$real_shared" | tr '\n' ' ')" = "teamsmith.bundle " ] || { printf 'outside parent alias entries wrong'; return 1; }
      printf '普通共享父目录别名：照常新建唯一（正常别名不被拒绝）' ;;
  esac
}
gs_chk_conflict() { # <tree> <file|dir|foreign|broken|fifo>：占用该名时拒绝、既有条目逐字节逐权限不变、重跑同结果
  local t="$1" shape="$2" tmpd home dest out rc before parent_before want
  tmpd="$(mktemp -d "$tmp/gs-conflict.XXXXXX")" || return 1
  home="$tmpd/home"; dest="$home/.agents/skills/teamsmith.bundle"; mkdir -p "$home/.agents/skills" || return 1
  case "$shape" in
    file) printf 'keep-file\n' > "$dest"; chmod 0640 "$dest" || return 1 ;;
    dir) mkdir -p "$dest"; printf 'keep-dir\n' > "$dest/marker"; chmod 0600 "$dest/marker" || return 1 ;;
    foreign)
      mkdir -p "$tmpd/foreign-pkg" || return 1
      cp -a "$t/skills" "$tmpd/foreign-pkg/skills" || return 1
      ln -s "$tmpd/foreign-pkg/skills" "$dest" || return 1 ;;
    broken) ln -s "$tmpd/missing-target" "$dest" || return 1 ;;
    fifo) mkfifo "$dest" || return 2 ;;
    *) printf 'unknown conflict shape %s' "$shape"; return 1 ;;
  esac
  parent_before="$(gs_parent_identity "$home/.agents/skills")" || return 1
  gs_manifest "$home" "$tmpd/before" || return 1
  out="$(gs_run "$t" "$tmp" "$home" -- install)"; rc=$?
  want="$(gs_src_of "$t")"
  [ "$rc" -ne 0 ] || { printf '%s conflict unexpectedly rc=0: %s' "$shape" "$(printf '%s' "$out" | tail -1)"; return 1; }
  case "$out" in *"conflict at $dest"*"nothing changed"*) ;; *) printf '%s conflict output misses target/nothing changed: %s' "$shape" "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1 ;; esac
  case "$out" in *"$want"*) ;; *) printf '%s conflict output misses intended source: %s' "$shape" "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1 ;; esac
  if [ "$shape" = foreign ]; then
    case "$out" in *"link -> $(readlink -f "$tmpd/foreign-pkg/skills")"*) ;; *) printf 'foreign conflict output misses actual target: %s' "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1 ;; esac
  fi
  gs_manifest "$home" "$tmpd/after" || return 1
  cmp -s "$tmpd/before" "$tmpd/after" || { printf '%s conflict changed the existing entry or directory' "$shape"; return 1; }
  [ "$(gs_parent_identity "$home/.agents/skills")" = "$parent_before" ] || { printf '%s conflict changed parent identity' "$shape"; return 1; }
  out="$(gs_run "$t" "$tmp" "$home" -- install)"; rc=$?
  [ "$rc" -ne 0 ] || { printf '%s conflict rerun unexpectedly rc=0' "$shape"; return 1; }
  gs_manifest "$home" "$tmpd/after2" || return 1
  cmp -s "$tmpd/before" "$tmpd/after2" || { printf '%s conflict changed on rerun' "$shape"; return 1; }
  printf '%s 占用：拒绝（rc=%s）、既有条目/父目录身份不变、重跑仍拒绝' "$shape" "$rc"
}
gs_chk_refuse_source() { # <tree> <needle...>：被拒绝且没有创建 HOME/目标/父目录
  local t="$1"; shift
  local home out rc needle cwd
  cwd="${GS_CWD:-$tmp}"
  home="$(mktemp -d "$tmp/gs-refuse.XXXXXX")" || return 1
  rmdir "$home" || { printf '无法移除空 HOME 夹具：%s' "$home"; return 1; }
  out="$(gs_run "$t" "$cwd" "$home" -- install)"; rc=$?
  [ "$rc" -ne 0 ] || { printf 'invalid source accepted (rc=0): %s' "$(printf '%s' "$out" | tail -1)"; return 1; }
  [ ! -e "$home" ] && [ ! -L "$home" ] || { printf 'refusal wrote under HOME'; return 1; }
  case "$out" in *"source check failed"*) ;; *) printf 'refusal leak: %s' "$(printf '%s' "$out" | tr '\n' ' ')"; return 1 ;; esac
  for needle in "$@"; do
    case "$out" in *"$needle"*) ;; *) printf 'refusal did not name [%s]: %s' "$needle" "$(printf '%s' "$out" | tr '\n' ' ')"; return 1 ;; esac
  done
  printf '拒绝（rc=%s）且未创建目标或父目录；%s' "$rc" "$(printf '%s' "$out" | tail -1)"
}
gs_chk_option() { # <tree> <flag> [extra...]：不支持的参数 exit 2 且不写 HOME
  local t="$1" flag="$2"; shift 2
  local tmpd home out rc
  tmpd="$(mktemp -d "$tmp/gs-option.XXXXXX")" || return 1
  home="$tmpd/home"; mkdir -p "$home" || return 1
  out="$(gs_run "$t" "$tmp" "$home" -- install "$flag" "$@")"; rc=$?
  [ "$rc" -eq 2 ] || { printf '%s should exit 2, actual %s: %s' "$flag" "$rc" "$(printf '%s' "$out" | tail -1)"; return 1; }
  case "$out" in *"$flag"*) ;; *) printf '%s refusal did not name the option' "$flag"; return 1 ;; esac
  gs_manifest "$home" "$tmpd/after" || return 1
  local entries
  entries="$(find "$home" -mindepth 1 -print -quit)" || return 1
  [ -z "$entries" ] || { printf '%s refusal wrote under HOME' "$flag"; return 1; }
  printf '%s 被拒绝（exit 2）且无写入' "$flag"
}
gs_chk_existing_link() { # <tree>：既有同源链接（绝对与相对）被跳过，rc=0 且逐项不变
  local t="$1" tmpd mode home want bundle rel out rc before
  want="$(gs_src_of "$t")"
  for mode in absolute relative; do
    tmpd="$(mktemp -d "$tmp/gs-existing.XXXXXX")" || return 1
    home="$tmpd/home"; bundle="$home/.agents/skills/teamsmith.bundle"
    mkdir -p "$home/.agents/skills" || return 1
    if [ "$mode" = absolute ]; then
      ln -s "$want" "$bundle" || return 1
    else
      rel="$(realpath --relative-to="$home/.agents/skills" "$want")" || return 1
      case "$rel" in ''|/*) printf 'relative link fixture failed: %s' "$rel"; return 1 ;; esac
      ln -s "$rel" "$bundle" || return 1
    fi
    before="$(readlink "$bundle")" || return 1
    parent_id0="$(gs_parent_identity "$home/.agents/skills")" || return 1
    bundle_id0="$(gs_link_identity "$bundle")" || return 1
    gs_manifest "$home" "$tmpd/before" || return 1
    out="$(gs_run "$t" "$tmp" "$home" -- install)"; rc=$?
    if [ "$rc" -ne 0 ]; then
      case "$out" in
        *"conflict at $bundle"*"intended source $want"*)
          printf '%s existing exact link refused at target/intended source (rc=%s): %s' "$mode" "$rc" "$(printf '%s' "$out" | tail -1)" ;;
        *)
          printf '%s existing exact link unexpected failure rc=%s without target diagnostic: %s' "$mode" "$rc" "$(printf '%s' "$out" | tail -1)" ;;
      esac
      return 1
    fi
    case "$out" in *'  skip  '*) ;; *) printf '%s existing exact link not skipped: %s' "$mode" "$(printf '%s' "$out" | tail -1)"; return 1 ;; esac
    [ "$(readlink "$bundle")" = "$before" ] || { printf '%s existing link text changed' "$mode"; return 1; }
    [ "$(gs_link_identity "$bundle")" = "$bundle_id0" ] || { printf '%s existing link identity changed' "$mode"; return 1; }
    [ "$(gs_parent_identity "$home/.agents/skills")" = "$parent_id0" ] || { printf '%s existing link changed shared parent identity' "$mode"; return 1; }
    gs_manifest "$home" "$tmpd/after" || return 1
    cmp -s "$tmpd/before" "$tmpd/after" || { printf '%s existing exact link changed tree' "$mode"; return 1; }
  done
  printf '既有同源链接（绝对与相对）被跳过（skip, rc=0, 文本与目录不变）'
}
gs_chk_late_obstacle() { # <tree> <dir|dirlink>：唯一创建前由真实 ln 包装器放入障碍，原参数调用真实 ln
  local t="$1" kind="$2" tmpd home cwd wrap dest src tmpb bdir real_ln out rc nested moved_manifest bmanifest
  local calls_before calls_after calls_first first_line retry_line expected_ln_t expected_ln_plain race_id
  tmpd="$(mktemp -d "$tmp/gs-late.XXXXXX")" || return 1
  home="$tmpd/home"; cwd="$tmpd/not-a-project"; wrap="$tmpd/bin"; bdir="$tmpd/b-dir"
  mkdir -p "$home" "$cwd" "$wrap" "$bdir" || return 1
  printf 'keep-b\n' > "$bdir/marker"; chmod 0600 "$bdir/marker" || return 1
  src="$(gs_src_of "$t")"; dest="$home/.agents/skills/teamsmith.bundle"
  real_ln="$(command -v ln)" || return 1
  cat > "$wrap/ln" <<EOF
#!/usr/bin/env bash
printf 'call' >> "$tmpd/ln-calls.log" || exit 97
for a in "\$@"; do printf ' %q' "\$a" >> "$tmpd/ln-calls.log" || exit 97; done
printf '\n' >> "$tmpd/ln-calls.log" || exit 97
if [ ! -e "$tmpd/race-done" ]; then
  mkdir -p "$(dirname "$dest")" || exit 97
  case "$kind" in
    dir) mkdir "$dest" || exit 97 ;;
    dirlink) "$real_ln" -sT -- "$bdir" "$dest" || exit 97 ;;
  esac
  stat -c '%d:%i' "$dest" > "$tmpd/race-done" || exit 97
fi
exec "$real_ln" "\$@"
EOF
  chmod +x "$wrap/ln" || return 1
  gs_manifest "$bdir" "$tmpd/b.before" || return 1
  expected_ln_t="$(printf 'call'; printf ' %q' -sT -- "$src" "$dest"; printf '\n')" || return 1
  expected_ln_plain="$(printf 'call'; printf ' %q' -s -- "$src" "$dest"; printf '\n')" || return 1
  out="$(gs_run "$t" "$cwd" "$home" PATH="$wrap:$PATH" -- install)"; rc=$?
  # 先证明包装器触发、真实 ln 恰好按原参数调用一次、障碍确实是指定对象，再判预期失败或误报。
  [ -e "$tmpd/race-done" ] || { printf 'late %s obstacle: wrapper did not trigger' "$kind"; return 1; }
  [ -s "$tmpd/ln-calls.log" ] || { printf 'late %s obstacle: real ln was not called' "$kind"; return 1; }
  calls_first="$(wc -l < "$tmpd/ln-calls.log" | tr -d ' ')" || return 1
  [ "$calls_first" -eq 1 ] || { printf 'late %s obstacle: real ln called %s times on first attempt (want 1)' "$kind" "$calls_first"; return 1; }
  first_line="$(sed -n '1p' "$tmpd/ln-calls.log")" || return 1
  [ "$first_line" = "$expected_ln_t" ] || [ "$first_line" = "$expected_ln_plain" ] \
    || { printf 'late %s obstacle: real ln first call args differ: %s' "$kind" "$first_line"; return 1; }
  race_id="$(cat "$tmpd/race-done")" || return 1
  [ -n "$race_id" ] || { printf 'late %s obstacle: wrapper did not record obstacle identity' "$kind"; return 1; }
  if [ "$kind" = dir ]; then
    [ -d "$dest" ] && [ ! -L "$dest" ] || { printf 'late dir obstacle: obstacle is not a real directory'; return 1; }
  else
    [ -L "$dest" ] && [ "$(readlink "$dest")" = "$bdir" ] || { printf 'late dirlink obstacle: obstacle is not the designated link'; return 1; }
  fi
  [ "$(stat -c '%d:%i' "$dest")" = "$race_id" ] \
    || { printf 'late %s obstacle: obstacle identity changed after install' "$kind"; return 1; }
  if [ "$rc" -eq 0 ]; then printf 'late %s obstacle: install reported success (rc=0)' "$kind"; return 1; fi
  case "$out" in *"  link  "*) printf 'late %s obstacle: reported a link creation' "$kind"; return 1 ;; esac
  case "$out" in *"link failed"*) ;; *) printf 'late %s obstacle: operation not identified: %s' "$kind" "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1 ;; esac
  if [ "$kind" = dir ]; then
    nested="$(find "$dest" -mindepth 1 -print -quit)" || { printf 'late dir obstacle find failed'; return 1; }
    [ -z "$nested" ] || { printf 'late dir obstacle got nested write: %s' "$nested"; return 1; }
  fi
  gs_manifest "$bdir" "$tmpd/b.after" || return 1
  cmp -s "$tmpd/b.before" "$tmpd/b.after" || { printf 'late %s obstacle wrote inside B directory' "$kind"; return 1; }
  mv "$dest" "$tmpd/obstacle-moved" || return 1
  gs_manifest "$tmpd/obstacle-moved" "$tmpd/moved.before" || return 1
  calls_before="$calls_first"
  out="$(gs_run "$t" "$cwd" "$home" PATH="$wrap:$PATH" -- install)"; rc=$?
  [ "$rc" -eq 0 ] || { printf 'late %s retry rc=%s: %s' "$kind" "$rc" "$(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; return 1; }
  calls_after="$(wc -l < "$tmpd/ln-calls.log" | tr -d ' ')" || return 1
  [ "$calls_after" -eq "$((calls_before + 1))" ] || { printf 'late %s retry: real ln calls %s -> %s (want one more)' "$kind" "$calls_before" "$calls_after"; return 1; }
  retry_line="$(sed -n '2p' "$tmpd/ln-calls.log")" || return 1
  [ "$retry_line" = "$expected_ln_t" ] || [ "$retry_line" = "$expected_ln_plain" ] \
    || { printf 'late %s retry: real ln args differ: %s' "$kind" "$retry_line"; return 1; }
  [ -L "$dest" ] && [ "$(readlink -f "$dest")" = "$src" ] || { printf 'late %s retry did not create the link' "$kind"; return 1; }
  [ "$(ls -1A "$home/.agents/skills" | tr '\n' ' ')" = "teamsmith.bundle " ] \
    || { printf 'late %s retry: parent does not contain exactly the one new entry' "$kind"; return 1; }
  gs_manifest "$tmpd/obstacle-moved" "$tmpd/moved.after" || return 1
  cmp -s "$tmpd/moved.before" "$tmpd/moved.after" || { printf 'late %s retry changed the moved obstacle' "$kind"; return 1; }
  printf '创建前 %s 障碍：障碍与真实 ln 调用已核实，失败且无嵌套写/无创建误报，移开后重试只加一条链接' "$kind"
}

# ---------------------------------------------------------------- surfaces · R1
if want surfaces; then
  section "surfaces · 安装节在前、.pi/skills 被点名（R1 的四个宣称面）"
  init_skill="$tree/skills/teamsmith-init/SKILL.md"
  daily_skill="$tree/skills/teamsmith/SKILL.md"
  lines="$(wc -l < "$init_skill")"
  [ "$lines" -le 100 ] && ok "teamsmith-init/SKILL.md 仍是 $lines 行（≤ 100）" || bad "teamsmith-init/SKILL.md 超行数（$lines）"
  n_npm="$(grep -nF 'npm install -g teamsmith' "$init_skill" | head -1 | cut -d: -f1)"
  n_init="$(grep -nF 'team init' "$init_skill" | head -1 | cut -d: -f1)"
  n_boot="$(grep -nF 'team bootstrap' "$init_skill" | head -1 | cut -d: -f1)"
  if [ -n "$n_npm" ] && [ -n "$n_init" ] && [ -n "$n_boot" ] && [ "$n_npm" -lt "$n_init" ] && [ "$n_init" -lt "$n_boot" ]; then
    ok "init SKILL 的行序：npm($n_npm) < team init($n_init) < team bootstrap($n_boot)"
  else
    bad "init SKILL 行序不对：npm=[$n_npm] init=[$n_init] bootstrap=[$n_boot]"
  fi
  grep -qF '.pi/skills/' "$init_skill" && ok "init SKILL 点名项目目标 .pi/skills/" || bad "init SKILL 没点名 .pi/skills/"
  # P299：两处 init 文档都要同页带「触发资源 + 三条答案」的稳定 token（红侧在 flip ⑨）
  check_holds "P299 两处 init 文档同页点名触发资源与答案" chk_init_docs_fact "$tree"
  grep -qF 'pi install' "$init_skill" && grep -qF 'install.sh' "$init_skill" \
    && ok "init SKILL 同时保留两条替代路线（pi install / install.sh）" \
    || bad "init SKILL 少了替代路线"
  # P260 起帮助面分三级：init / bootstrap 的用法行与说明在各自的命令页上（读整页，不再截三行窗口）
  help_out="$(bash "$team_cli" help init 2>&1)"
  case "$help_out" in *'.pi/skills'*'--copy'*'--no-skills'*)
      ok "team help init 页点名 .pi/skills / --copy / --no-skills" ;;
    *) bad "team help init 页没说全（$(printf '%s' "$help_out" | tr '\n' ' ' | cut -c1-200)）" ;;
  esac
  printf '%s\n' "$(bash "$team_cli" help bootstrap 2>&1)" | grep -qF '.pi/skills' \
    && ok "team help bootstrap 页点名装 skill 一步" || bad "team help bootstrap 页没点名装 skill"
  grep -F '| Init / self-check |' "$daily_skill" | grep -qF '.pi/skills/' \
    && ok "日常 skill 的命令表 init 行点名项目 skill 安装" || bad "日常 skill 的命令表 init 行没点名安装"
  n_r_npm="$(grep -nF 'npm install -g teamsmith' "$tree/README.md" | head -1 | cut -d: -f1)"
  n_r_pi="$(grep -nF 'pi install' "$tree/README.md" | head -1 | cut -d: -f1)"
  n_r_sh="$(grep -nF './install.sh' "$tree/README.md" | head -1 | cut -d: -f1)"
  if [ -n "$n_r_npm" ] && [ -n "$n_r_pi" ] && [ -n "$n_r_sh" ] && [ "$n_r_npm" -lt "$n_r_pi" ] && [ "$n_r_npm" -lt "$n_r_sh" ]; then
    ok "README §Install 的行序：npm+team init($n_r_npm) 在两条替代路线之前"
  else
    bad "README §Install 行序不对：npm=[$n_r_npm] pi install=[$n_r_pi] install.sh=[$n_r_sh]"
  fi
  floor_r="$(bash_floor_of "$tree")"
  grep -F 'bash' "$tree/README.md" | grep -F "≥ $floor_r" | grep -qiF 'checks' \
    && ok "README 的 bash 行写明入口会检查它（≥ $floor_r）" || bad "README 的 bash 行没写检查（要求 ≥ $floor_r 且有 checks；真源 BASH_MIN_MAJOR=$floor_r）"
fi

# ---------------------------------------------------------------- install · R2
if want install; then
  section "install · link/--copy/--no-skills/幂等/.gitignore/linked worktree/bootstrap 升级路径"
  # ① 默认 link 两条 + .gitignore + 第二次 init skip
  p="$tmp/p-link"; git_new "$p"; assert_isolated "$tree" "$p"
  out="$(init_proj "$tree" "$p")"; rc=$?
  assert_eq "init 退出码 0" "$rc" "0"
  n_src="$(src_skill_names "$tree" | wc -l | tr -d ' ')"
  [ "$n_src" -ge 3 ] || fail_setup "源里只找到 $n_src 个技能（期望至少 teamsmith / teamsmith-init / handover 三个）：$(src_skill_names "$tree" | tr '\n' ' ')"
  assert_eq "输出逐 skill 一条 link 行（源里 $n_src 个技能：$(src_skill_names "$tree" | tr '\n' ' '))" \
    "$(printf '%s' "$out" | grep -cE '^  link  .*/\.pi/skills/[A-Za-z0-9._-]+ → ' || true)" "$n_src"
  while IFS= read -r s_name; do
    assert_link_to "$p/.pi/skills/$s_name" "$tree/skills/$s_name" ".pi/skills/$s_name 是指向源 $s_name 的软链"
  done < <(src_skill_names "$tree")
  # P59：装完打一行信任提示（.pi/skills/ 是 Pi 的信任资源 → 第一次跑 pi 会问；三条出路）
  check_holds "P59 装完一行信任提示（触发资源 + 三条出路）" chk_trust_hint "$out"
  case "$out" in *"link  $p/.pi/skills/teamsmith → $tree/skills/teamsmith"*) ok "link 行是逐 skill 一行（含目标与源）" ;;
    *) bad "link 行形状不对：$(printf '%s' "$out" | grep link | tr '\n' ' ')" ;; esac
  assert_eq ".gitignore 有 .pi/skills/ 且只一条" "$(grep -cxF '.pi/skills/' "$p/.gitignore" || true)" "1"
  t1="$(readlink -f "$p/.pi/skills/teamsmith")"; t2="$(readlink -f "$p/.pi/skills/teamsmith-init")"
  out2="$(init_proj "$tree" "$p")"; rc2=$?
  assert_eq "第二次 init 退出码 0" "$rc2" "0"
  case "$out2" in *"skip  $p/.pi/skills/teamsmith（"*) ok "第二次 init 报 skip" ;; *) bad "第二次 init 没有 skip 行" ;; esac
  assert_eq "第二次 init 后目标不变" "$(readlink -f "$p/.pi/skills/teamsmith")" "$t1"
  assert_eq "第二次 init 后兄弟目标不变" "$(readlink -f "$p/.pi/skills/teamsmith-init")" "$t2"
  check_holds "P59 重跑（skip）仍然打那一行" chk_trust_hint "$out2"
  assert_eq ".pi/skills/ 里的名字与源清单一致（$n_src 个：$(src_skill_names "$tree" | tr '\n' ' ')）" \
    "$(ls -1A "$p/.pi/skills" | sort | tr '\n' ' ')" "$(src_skill_names "$tree" | tr '\n' ' ')"
  out3="$(init_proj "$tree" "$p" --copy)"; rc3=$?
  assert_eq "--copy 对着已有软链退出 0（skip，不是覆盖）" "$rc3" "0"
  assert_eq "--copy 后仍是同一软链目标" "$(readlink -f "$p/.pi/skills/teamsmith")" "$t1"

  # ①b P400（task 3.1）：AGENTS 受管段刷新 —— 只换一对标记之间，标记外逐字节不变
  # 四个例子（LF / CRLF / 末行无换行 / 旧名标记）整文件与期望逐字节比较，证据在 chk_agents_refresh 里；
  # 这一段另外把单条事实逐条点名（一对标记、旧块消失、标记外完整、同输入重跑字节稳定）。
  p="$tmp/p-agents"; git_new "$p"; assert_isolated "$tree" "$p"
  init_proj "$tree" "$p" >/dev/null; rc=$?
  assert_eq "AGENTS 夹具：首次 init 退出码 0" "$rc" "0"
  check_holds "刷新受管段：LF / CRLF / 混行尾 / 末行无换行 / 旧名标记五例整文件等于期望" chk_agents_refresh "$tree" "$p"
  # 单条事实（在同一个 LF 夹具上逐条点名；上面的整文件比较才是承重判据）
  agents_head "$p/AGENTS.md" 0
  printf 'OLD-MANAGED-BODY-块内的旧项目规则\n' >> "$p/AGENTS.md"
  agents_tail "$p/AGENTS.tail" 0; cat "$p/AGENTS.tail" >> "$p/AGENTS.md"
  init_proj "$tree" "$p" >/dev/null; rc=$?
  assert_eq "AGENTS 夹具：带旧块的 init 退出码 0" "$rc" "0"
  assert_not "$p/AGENTS.md" "OLD-MANAGED-BODY" "旧受管段的内容已消失（块内是被替换区域，不是保留区）"
  assert_eq "刷新后刚好一对独行的当前标记（2 行）" \
    "$(grep -cxF '<!-- teamsmith:begin -->' "$p/AGENTS.md")/$(grep -cxF '<!-- teamsmith:end -->' "$p/AGENTS.md")" "2/2"
  assert_eq "缩进的标记示例没被改写" "$(grep -cxF '  <!-- teamsmith:begin -->' "$p/AGENTS.md" || true)" "1"
  assert_eq "行内引用标记的正文没被改写" \
    "$(grep -cxF 'Inline `<!-- teamsmith:begin -->` in prose and `<!-- teamsmith:end -->` too.' "$p/AGENTS.md" || true)" "1"
  assert_eq "围栏外项目规则（中文）还在，且顺序看起来、只出现一次" "$(grep -cxF -- '- 永远用中文回复。' "$p/AGENTS.md" || true)" "1"
  assert_eq "标记外尾部规则还在" "$(grep -cxF -- '- 不问就动手。' "$p/AGENTS.md" || true)" "1"
  # 重跑幂等：同一输入第二次刷新后字节不变（不追加第二对、不漂移）
  cp "$p/AGENTS.md" "$p/AGENTS.once"
  init_proj "$tree" "$p" >/dev/null
  cmp -s "$p/AGENTS.once" "$p/AGENTS.md" && ok "重复刷新：AGENTS 字节不变（幂等，不追加第二对）" \
    || bad "重复刷新：AGENTS 字节漂了"
  # 拒绝：两条对 / 孤立 begin → 字节不动 + 点名失败，不当成刷新
  p="$tmp/p-agents-two"; git_new "$p"; init_proj "$tree" "$p" >/dev/null
  printf '# H\n<!-- teamsmith:begin -->\nA\n<!-- teamsmith:end -->\nmid\n<!-- teamsmith:begin -->\nB\n<!-- teamsmith:end -->\nend\n' > "$p/AGENTS.md"
  cp "$p/AGENTS.md" "$p/AGENTS.before"
  out="$(init_proj "$tree" "$p" 2>&1)"; rc=$?
  [ "$rc" -ne 0 ] && ok "两对标记：init 非 0（拒绝，不当成刷新）" || bad "两对标记：init 居然 0"
  case "$out" in *'标记形状无法确定'*) ok "两对标记：失败点名原因（标记形状无法确定）" ;; *) bad "两对标记：没点名原因" ;; esac
  cmp -s "$p/AGENTS.before" "$p/AGENTS.md" && ok "两对标记：文件逐字节未动" || bad "两对标记：文件被改了"
  p="$tmp/p-agents-lone"; git_new "$p"; init_proj "$tree" "$p" >/dev/null
  printf '# H\n<!-- teamsmith:begin -->\nA\n' > "$p/AGENTS.md"; cp "$p/AGENTS.md" "$p/AGENTS.before"
  out="$(init_proj "$tree" "$p" 2>&1)"
  cmp -s "$p/AGENTS.before" "$p/AGENTS.md" && ok "孤立 begin：文件逐字节未动" || bad "孤立 begin：文件被改了"
  case "$out" in *'有开始标记没有结束标记'*) ok "孤立 begin：失败点名具体原因" ;; *) bad "孤立 begin：没点名原因" ;; esac

  # ② --no-skills：不建目录、也不动 .gitignore
  p="$tmp/p-noskills"; git_new "$p"; assert_isolated "$tree" "$p"
  out="$(init_proj "$tree" "$p" --no-skills)"; rc=$?
  assert_eq "--no-skills 退出码 0" "$rc" "0"
  case "$out" in *'--no-skills'*) ok "--no-skills 明说跳过了这一步" ;; *) bad "--no-skills 没有说明" ;; esac
  check_holds "P59 --no-skills 不打信任提示行" chk_no_skills_silent "$tree" "$p"
  assert_not_file "$p/.pi/skills" "--no-skills 没建 .pi/skills/"
  assert_not_file "$p/.pi/extensions" "--no-skills 也没建 .pi/extensions/"
  assert_eq ".gitignore 没被塞进 .pi/skills/" "$(grep -cxF '.pi/skills/' "$p/.gitignore" || true)" "0"
  assert_eq ".gitignore 没被塞进 .pi/extensions/" "$(grep -cxF '.pi/extensions/' "$p/.gitignore" || true)" "0"
  # P400（task 3.3）：--no-skills 只是跳过装 skill，AGENTS 受管段照旧刷新（旧的整块换掉，标记外保留）
  agents_head "$p/AGENTS.md" 0; agents_old_body "$p/AGENTS.old"; cat "$p/AGENTS.old" >> "$p/AGENTS.md"
  agents_tail "$p/AGENTS.tail" 0; cat "$p/AGENTS.tail" >> "$p/AGENTS.md"; cp "$p/AGENTS.md" "$p/AGENTS.stale"
  out="$(init_proj "$tree" "$p" --no-skills)"; rc=$?
  assert_eq "--no-skills 对着旧受管段退出码 0" "$rc" "0"
  assert_not "$p/AGENTS.md" "OLD-MANAGED-BODY" "--no-skills 也刷新了受管段（旧块内容已消失）"
  assert_eq "--no-skills 刷新后标记行还是示例 1 对 + 受管 1 对（没有长出第二批）" \
    "$(grep -cxF '<!-- teamsmith:begin -->' "$p/AGENTS.md")/$(grep -cxF '<!-- teamsmith:end -->' "$p/AGENTS.md")" "2/2"
  assert_eq "--no-skills 刷新后标记外的尾部规则仍在" "$(grep -cxF -- '- 不问就动手。' "$p/AGENTS.md")" "1"
  [ "$(wc -c < "$p/AGENTS.md")" -lt "$(wc -c < "$p/AGENTS.stale")" ] \
    && ok "--no-skills 刷新后文件变短（旧块被替换而不是追加）" || bad "--no-skills 刷新后文件没变短"
  assert_not_file "$p/.pi/skills" "--no-skills 刷新后依然没有 .pi/skills/"
  assert_not_file "$p/.pi/extensions" "--no-skills 刷新后依然没有 .pi/extensions/"

  # ②b P402：既有契约 + 非 --force 的裸 init → 渲染参数取契约现值（不是目录名/硬编码默认）；
  # 对照组是无契约的新项目：仍是目录名与默认名册（证明没有把两条路径合并成一条）。
  p="$tmp/p-cfg-render"; git_new "$p"; assert_isolated "$tree" "$p"
  init_cfg_fixture "$tree" "$p" --no-skills >/dev/null; rc=$?
  assert_eq "P402 夹具：非默认渲染参数写进契约" "$rc" "0"
  check_holds "P402 裸 init 取契约里的 session/名册/docs/PM 窗口/门禁（整块等于同参数的显式渲染）" \
    chk_init_render_from_config "$tree" "$p"
  p="$tmp/p-cfg-fresh"; git_new "$p"; assert_isolated "$tree" "$p"
  check_holds "P402 对照：无契约的新项目裸 init 写目录名与默认名册" chk_init_defaults_fresh "$tree" "$p"

  # ③ --copy：真目录、字节相等、不带 node_modules/.git
  p="$tmp/p-copy"; git_new "$p"; assert_isolated "$tree" "$p"
  init_proj "$tree" "$p" --copy >/dev/null; rc=$?
  assert_eq "--copy 退出码 0" "$rc" "0"
  [ -d "$p/.pi/skills/teamsmith" ] && [ ! -L "$p/.pi/skills/teamsmith" ] \
    && ok "--copy 装的是真目录（不是软链）" || bad "--copy 装的不是目录"
  assert_eq "--copy 的 SKILL.md 与源逐字节相等" "$(cmp -s "$tree/skills/teamsmith/SKILL.md" "$p/.pi/skills/teamsmith/SKILL.md" && echo same || echo differ)" "same"
  assert_file "$p/.pi/skills/teamsmith/scripts/team" "--copy 带着可运行的 scripts/team"
  assert_not_file "$p/.pi/skills/teamsmith/scripts/panel/node_modules" "--copy 排除了 node_modules/"
  assert_not_file "$p/.pi/skills/teamsmith/.git" "--copy 排除了 .git/"
  assert_not_file "$p/.pi/skills/teamsmith-init/scripts/panel/node_modules" "--copy 的兄弟条目也排除 node_modules/"
  # P361：每个源技能都得是「真目录 + 逐字节 + 自己认得出自己」（判定入口是 SKILL.md 的 name:）
  for s_name in $(src_skill_names "$tree"); do
    [ -d "$p/.pi/skills/$s_name" ] && [ ! -L "$p/.pi/skills/$s_name" ] \
      && ok "--copy 的 $s_name 是真目录（不是软链）" || bad "--copy 的 $s_name 不是真目录"
    assert_eq "--copy 的 $s_name/SKILL.md 与源逐字节相等" \
      "$(cmp -s "$tree/skills/$s_name/SKILL.md" "$p/.pi/skills/$s_name/SKILL.md" && echo same || echo differ)" "same"
    assert_eq "--copy 的 $s_name/SKILL.md 的 name: 等于目录名" "$(skill_md_name_of "$p/.pi/skills/$s_name")" "$s_name"
  done

  # ④ linked worktree：装到主工作树，不装到 worktree
  p="$tmp/p-wt"; git_new "$p"; init_proj "$tree" "$p" --no-skills >/dev/null
  ( cd "$p" && git add -A >/dev/null 2>&1 && git commit -qm init2 >/dev/null 2>&1 )
  ( cd "$p" && git worktree add -q "$p/.worktrees/wt" -b task/wt >/dev/null 2>&1 )
  wt_agents_before="$(file_hash "$p/.worktrees/wt/AGENTS.md")"
  out="$(run_tree "$tree" "$p/.worktrees/wt" init --session wt --vcs local --gates 'make wt-gate')"; rc=$?
  assert_eq "worktree 里 init 退出码 0" "$rc" "0"
  assert_link_to "$p/.pi/skills/teamsmith" "$tree/skills/teamsmith" "安装落在主工作树的 .pi/skills/"
  assert_not_file "$p/.worktrees/wt/.pi/skills" "worktree 侧没有安装条目"
  assert_not_file "$p/.worktrees/wt/.pi/extensions" "worktree 侧也没有 /team 扩展（席位不需要斜杠命令）"
  # P400（task 3.3）：worktree 里 init 刷新的是主根 AGENTS，不在 worktree 里另生一份
  assert_file "$p/AGENTS.md" "worktree 里的 init 写的是主根 AGENTS.md"
  assert_eq "主根 AGENTS 确实被这次 worktree 里的 init 刷新（写入本次独有门禁参数）" \
    "$(grep -cF 'Gates are `make wt-gate`;' "$p/AGENTS.md" || true)" "1"
  assert_eq "worktree 侧检出的 AGENTS.md 一个字节都没被 init 动过（没有私有副本）" \
    "$(file_hash "$p/.worktrees/wt/AGENTS.md")" "$wt_agents_before"

  # ⑤ bootstrap 升级路径（配置已存在、.pi/skills 缺席）
  p="$tmp/p-boot"; git_new "$p"; assert_isolated "$tree" "$p"
  init_proj "$tree" "$p" >/dev/null; rm -rf "$p/.pi/skills"
  check_holds "bootstrap 对已存在的项目跑同一实现" chk_bootstrap_installs "$tree" "$p"
  assert_eq "bootstrap 后 .gitignore 仍有 .pi/skills/（幂等，不重复）" "$(grep -cxF '.pi/skills/' "$p/.gitignore" || true)" "1"

  # ⑥ bootstrap --print：点名这一步、什么都不写
  p="$tmp/p-bootprint"; git_new "$p"; assert_isolated "$tree" "$p"
  before="$(files_hash "$p/.git")"
  out="$(run_tree "$tree" "$p" bootstrap --no-pulse --print)"; rc=$?
  assert_eq "bootstrap --print 退出码 0" "$rc" "0"
  case "$out" in *'.pi/skills/'*) ok "--print 的计划点名装 skill 一步" ;; *) bad "--print 没点名装 skill 一步" ;; esac
  case "$out" in *'.pi/extensions/'*) ok "--print 的计划同时点名 /team 扩展一步" ;; *) bad "--print 没点名 /team 扩展一步" ;; esac
  assert_not_file "$p/.pi/skills" "--print 没写 .pi/skills/"
  assert_not_file "$p/.pi/team/config.sh" "--print 没写配置"
  assert_eq "--print 没动仓库（.git 指纹不变）" "$(files_hash "$p/.git")" "$before"

  # ── P577 · team install：用户级整包链接、项目独立、冲突表与源检查 ──
  require_holds "P577 ① 空 HOME/无项目：精确单链、源/目标/结果、二次 skip 逐项不变" gs_chk_ok "$tree"
  require_holds "P577 ② 整包链接包含独立的 handover 与未登记的有效 Skill（不改清单）" gs_chk_extra "$tree"
  require_holds "P577 ③ cwd 项目与继承身份不参与：链接所调用树、项目逐字节逐权限不变" gs_chk_ignores_project "$tree"
  require_holds "P577 ④ 旧直接入口/断链/手写 handover/无关条目/设置/旧项目资源保留，配置未 source，仅新增 bundle" gs_chk_old_entries "$tree"
  pa="$tmp/gs-parent-same"; require_step "P577 ④b same 父目录私有树准备" scratch_tree "$pa"
  require_holds "P577 ④b 共享父目录直接指向源 skills 根：skip、不写源、不报新建" gs_chk_parent_alias "$pa" same
  pa="$tmp/gs-parent-sub"; require_step "P577 ④b sub 父目录私有树准备" scratch_tree "$pa"
  require_holds "P577 ④b 共享父目录落在源内子目录：拒绝且不写源/目标" gs_chk_parent_alias "$pa" sub
  pa="$tmp/gs-parent-outside"; require_step "P577 ④b outside 父目录私有树准备" scratch_tree "$pa"
  require_holds "P577 ④b 普通共享父目录别名：照常新建唯一链接" gs_chk_parent_alias "$pa" outside
  require_holds "P577 ⑤a 既有同源链接（绝对与相对）被跳过且文本/目录不变" gs_chk_existing_link "$tree"
  for shape in file dir foreign broken; do
    require_holds "P577 ⑤ 冲突条目 $shape：拒绝且保留既有条目（含重跑）" gs_chk_conflict "$tree" "$shape"
  done
  if mkdir -p "$tmp/gs-fifo-probe" && mkfifo "$tmp/gs-fifo-probe/p" 2>/dev/null; then
    rm -rf "$tmp/gs-fifo-probe"
    require_holds "P577 ⑤ 冲突条目 fifo：拒绝且保留既有条目（含重跑）" gs_chk_conflict "$tree" fifo
  else
    rm -rf "$tmp/gs-fifo-probe"; skip "本机不能建 FIFO：跳过 other existing entry 冲突臂"
  fi
  require_holds "P577 ⑤b 唯一创建前出现真实目录（原参数走真实 ln）：失败、无嵌套写、移开重试成功" \
    gs_chk_late_obstacle "$tree" dir
  require_holds "P577 ⑤b 唯一创建前出现异源目录链接（原参数走真实 ln）：失败、B 不被写、移开重试成功" \
    gs_chk_late_obstacle "$tree" dirlink
  ft="$tmp/gs-src-missing"; require_step "P577 ⑥ missing dir 私有树复制" scratch_tree "$ft"
  require_step "P577 ⑥ missing dir 删除 handover" rm -rf "$ft/skills/handover"
  require_holds "P577 ⑥ 源检查 missing dir：点名 missing declared skill handover，不建目标" \
    gs_chk_refuse_source "$ft" "missing declared skill handover"
  ft="$tmp/gs-src-missing-page"; require_step "P577 ⑥ missing page 私有树复制" scratch_tree "$ft"
  require_step "P577 ⑥ missing page 删除页面" rm -f "$ft/skills/handover/SKILL.md"
  require_holds "P577 ⑥ 源检查 missing page：目录在但 SKILL.md 缺失，点名 invalid declared skill handover" \
    gs_chk_refuse_source "$ft" "invalid declared skill handover"
  ft="$tmp/gs-src-misnamed-handover"; require_step "P577 ⑥ misnamed handover 私有树复制" scratch_tree "$ft"
  require_step "P577 ⑥ misnamed handover 改页面名" sed -i 's/^name: handover$/name: handover-x/' "$ft/skills/handover/SKILL.md"
  require_holds "P577 ⑥ 源检查 misnamed handover：点名 invalid declared skill handover" \
    gs_chk_refuse_source "$ft" "invalid declared skill handover"
  ft="$tmp/gs-src-misnamed"; require_step "P577 ⑥ misnamed 私有树复制" scratch_tree "$ft"
  require_step "P577 ⑥ misnamed 复制页面" cp "$ft/skills/handover/SKILL.md" "$ft/skills/teamsmith-worker/SKILL.md"
  require_holds "P577 ⑥ 源检查 misnamed：点名 invalid declared skill teamsmith-worker" \
    gs_chk_refuse_source "$ft" "invalid declared skill teamsmith-worker"
  bt="$tmp/gs-src-complete-b"; require_step "P577 ⑥ 完整 B 私有树复制" scratch_tree "$bt"
  ft="$tmp/gs-src-redirect-page"; require_step "P577 ⑥ redirect page 私有树复制" scratch_tree "$ft"
  require_step "P577 ⑥ redirect page 删除目录" rm -rf "$ft/skills/handover"
  require_step "P577 ⑥ redirect page 建目录链接" ln -s "$bt/skills/handover" "$ft/skills/handover"
  require_holds "P577 ⑥ 源检查 redirected declared 目录：目录误链到完整 B 也被拒绝" \
    gs_chk_refuse_source "$ft" "declared skill handover" "directory resolves to"
  ft="$tmp/gs-src-redirect-page-file"; require_step "P577 ⑥ redirect 页面文件私有树复制" scratch_tree "$ft"
  require_step "P577 ⑥ redirect 页面文件删除原页" rm -f "$ft/skills/handover/SKILL.md"
  require_step "P577 ⑥ redirect 页面文件建链接" ln -s "$bt/skills/handover/SKILL.md" "$ft/skills/handover/SKILL.md"
  require_holds "P577 ⑥ 源检查 redirected SKILL.md：目录未动但页面文件误链到完整 B 也被拒绝" \
    gs_chk_refuse_source "$ft" "declared skill handover" "page resolves to"
  ft="$tmp/gs-src-redirect-daily"; require_step "P577 ⑥ redirect teamsmith 私有树复制" scratch_tree "$ft"
  require_step "P577 ⑥ redirect teamsmith 移走目录" mv "$ft/skills/teamsmith" "$ft/teamsmith-elsewhere"
  require_step "P577 ⑥ redirect teamsmith 建目录链接" ln -s "$ft/teamsmith-elsewhere" "$ft/skills/teamsmith"
  require_holds "P577 ⑥ 源检查 redirected teamsmith 目录：整目录误链被拒绝" \
    gs_chk_refuse_source "$ft" "teamsmith skill directory is missing or redirected"
  ft="$tmp/gs-src-redirect-skills"; require_step "P577 ⑥ redirect skills 私有树复制" scratch_tree "$ft"
  require_step "P577 ⑥ redirect skills 移走整树" mv "$ft/skills" "$ft/skills-real"
  require_step "P577 ⑥ redirect skills 建整树链接" ln -s "$ft/skills-real" "$ft/skills"
  require_holds "P577 ⑥ 源检查 redirected skills/：整树软链被拒绝" \
    gs_chk_refuse_source "$ft" "skills tree is missing or redirected"
  ft="$tmp/gs-src-redirect-cli"; require_step "P577 ⑥ redirect CLI 私有树复制" scratch_tree "$ft"
  require_step "P577 ⑥ redirect CLI 移走入口" mv "$ft/skills/teamsmith/scripts/team" "$ft/team-real"
  require_step "P577 ⑥ redirect CLI 建入口链接" ln -s "$ft/team-real" "$ft/skills/teamsmith/scripts/team"
  require_holds "P577 ⑥ 源检查 redirected CLI：解析到别处的 team 被拒绝" \
    gs_chk_refuse_source "$ft" "invoked CLI resolves"
  ft="$tmp/gs-src-incomplete"; require_step "P577 ⑥ incomplete 私有树复制" scratch_tree "$ft"
  require_step "P577 ⑥ incomplete 删除 package.json" rm -f "$ft/package.json"
  require_holds "P577 ⑥ 源检查 incomplete：缺 package.json 被拒绝" \
    gs_chk_refuse_source "$ft" "not a teamsmith package"
  proj="$tmp/gs-src-project-copy"; require_step "P577 ⑥ project copy 建仓库" git_new "$proj"
  require_step "P577 ⑥ project copy 建项目技能目录" mkdir -p "$proj/.pi/skills/handover"
  printf -- '---\nname: handover\ndescription: project-only handover fixture\n---\nproject-only\n' > "$proj/.pi/skills/handover/SKILL.md" \
    || required_fail "P577 ⑥ project copy 写项目页面失败" 1
  ft="$tmp/gs-src-missing-with-project"; require_step "P577 ⑥ project-only 私有树复制" scratch_tree "$ft"
  require_step "P577 ⑥ project-only 删除 handover" rm -rf "$ft/skills/handover"
  GS_CWD="$proj" require_holds "P577 ⑥ 源检查 project-only copy：不借用项目副本，仍拒绝且不写" \
    gs_chk_refuse_source "$ft" "missing declared skill handover"
  require_holds "P577 ⑦ 参数拒绝 --target" gs_chk_option "$tree" --target "$tmp/gs-option-target"
  [ ! -e "$tmp/gs-option-target" ] && ok "P577 ⑦ --target 不创建自定义目标" || bad "P577 ⑦ --target 意外创建了目标"
  for flag in --copy --uninstall --force; do
    require_holds "P577 ⑦ 参数拒绝 $flag" gs_chk_option "$tree" "$flag"
  done

fi

# ---------------------------------------------------------------- conflict · R2
if want conflict; then
  section "conflict · 冲突表逐格：认得出的可被 --force 替换，不认识的连 --force 都不删"
  # ① 三种不认识的形状：都拒绝、字节不动、--force 也不删
  for shape in nodir othername file; do
    p="$tmp/c-$shape"; git_new "$p"; mk_unknown "$p" "$shape"
    check_holds "未识别形状 $shape：拒绝且字节不动（含 --force）" chk_unknown_survives "$tree" "$p"
  done
  # ② 手改过的副本：默认拒绝（字节不动），--force 换成源
  p="$tmp/c-copy"; git_new "$p"; init_proj "$tree" "$p" --copy >/dev/null
  drift_skill_copy "$tree" "$p"
  before="$(file_hash "$p/.pi/skills/teamsmith/SKILL.md")"
  out="$(init_proj "$tree" "$p")"; rc=$?
  [ "$rc" -ne 0 ] && ok "手改副本：默认 init 非 0（rc=$rc）" || bad "手改副本：默认 init 居然 0"
  case "$out" in *'team init --force'*|*'init --force'*) ok "冲突消息给出 --force 出路" ;; *) bad "冲突消息没给 --force 出路" ;; esac
  assert_eq "手改副本：拒绝时 SKILL.md 字节不变" "$(file_hash "$p/.pi/skills/teamsmith/SKILL.md")" "$before"
  init_proj "$tree" "$p" --force >/dev/null 2>&1; rc=$?
  assert_eq "手改副本：--force 退出 0" "$rc" "0"
  assert_eq "手改副本：--force 后 SKILL.md 与源逐字节相等" \
    "$(cmp -s "$tree/skills/teamsmith/SKILL.md" "$p/.pi/skills/teamsmith/SKILL.md" && echo same || echo differ)" "same"
  # ③ 指向别处的软链：默认拒绝且目标不变，--force 重指
  p="$tmp/c-foreign"; git_new "$p"; mkdir -p "$p/.pi/skills" "$tmp/foreign-skill"
  printf -- '---\nname: teamsmith\ndescription: foreign fixture\n---\n' > "$tmp/foreign-skill/SKILL.md"
  ln -s "$tmp/foreign-skill" "$p/.pi/skills/teamsmith"
  out="$(init_proj "$tree" "$p")"; rc=$?
  [ "$rc" -ne 0 ] && ok "别源软链：默认 init 非 0（rc=$rc）" || bad "别源软链：默认 init 居然 0"
  assert_eq "别源软链：拒绝时没被重指" "$(readlink "$p/.pi/skills/teamsmith")" "$tmp/foreign-skill"
  init_proj "$tree" "$p" --force >/dev/null 2>&1; rc=$?
  assert_eq "别源软链：--force 退出 0" "$rc" "0"
  assert_link_to "$p/.pi/skills/teamsmith" "$tree/skills/teamsmith" "别源软链：--force 重指到运行树"
fi

# ---------------------------------------------------------------- shell · R4
if want shell; then
  section "shell · 包装器的三面：透明 / 没有 bash / bash 太旧"
  if [ -z "$NODE_BIN" ]; then
    skip "本机没有 node：包装器的三面都跳过（npm 入口要 node）"
  else
    check_holds "真实树：包装器与 bash 入口逐字节逐 rc 一致" chk_wrapper_transparent "$tree"
    nobash="$tmp/no-bash"; mkdir -p "$nobash"
    check_holds "没有 bash：拒跑、点名 bash 与最低版本、指向 Requirements" chk_no_bash_red "$tree" "$nobash"
    real_bash="$(command -v bash)"
    shim="$tmp/old-bash"; mkdir -p "$shim"
    printf '#!%s\nfor a in "$@"; do case "$a" in *BASH_VERSINFO*) printf 3; exit 0 ;; esac; done\nexec %s "$@"\n' \
      "$real_bash" "$real_bash" > "$shim/bash"
    chmod +x "$shim/bash"
    check_holds "老 bash（探针答 3）：点名找到的版本与最低版本、CLI 没跑" chk_old_bash_red "$tree" "$shim"
  fi
fi

starter_in() { # <project> <receipt-name> <command...>
  local project="$1" receipt="$2"; shift 2
  ( cd "$project" && "$@" ) >"$starter_proof/$receipt.log" 2>&1
}

starter_require() { # same arguments, fail before dependent operations
  local rc
  starter_in "$@"; rc=$?
  [ "$rc" -eq 0 ] || required_fail "P514: $2 failed" "$rc" "see $starter_proof/$2.log"
}

starter_check_file() {
  local project="$1" docs="$2" mode="$3"
  cmp "$starter_proof/expected.tsv" "$project/$docs/task-labels.tsv" &&
    ok "$mode: exact eight definitions, no attachments" || bad "$mode: initial catalog differs"
  if [ "$docs" != docs/team ]; then
    assert_not_file "$project/docs/team/task-labels.tsv" "$mode: no catalog in the default directory"
  fi
}

starter_check_ls() { # <project> <receipt> <command...>
  local project="$1" receipt="$2"; shift 2
  starter_require "$project" "$receipt" "$@" board label ls
  cmp "$starter_proof/rows.tsv" "$starter_proof/$receipt.log" &&
    ok "$receipt: ordinary label ls reads the eight definitions" || bad "$receipt: label ls differs"
}

starter_hidden() ( # move only the private prefix asset, and restore it even if a test fails
  local src="$1"; shift
  mv -- "$src" "$src.hidden" || return 1
  trap 'mv -- "$src.hidden" "$src" || exit 3' EXIT
  "$@"
)

starter_restore() {
  local project="$1" docs="$2" mode="$3" entry="$4"
  diff -u <(sort "$starter_proof/expected.tsv") <(sort "$project/$docs/task-labels.tsv") &&
    ok "$mode: exact eight definitions restored and no attachments" || bad "$mode: restored catalog differs"
  starter_require "$project" "$mode-ls" "$BASH" "$entry" board label ls
  diff -u <(sort "$starter_proof/rows.tsv") <(sort "$starter_proof/$mode-ls.log") &&
    ok "$mode: ordinary label ls reads the restored catalog" || bad "$mode: restored label ls differs"
}

starter_publication_race() {
  local winner="$1" dir="$starter_proof/race-$1" project="$starter_proof/$1" final identity ready
  local a_ready a_go b_ready b_go init_pid writer_pid init_rc=0 writer_rc=0
  final="$project/work/race/task-labels.tsv"
  git_new "$project" && mkdir -p "$dir/bin" && mkfifo "$dir"/{init,writer}.{ready,go} ||
    fail_setup "P514: cannot prepare private first-publication race $winner"
  # Private read/write fds make opening a FIFO nonblocking; reads and both commands have deadlines.
  exec {a_ready}<>"$dir/init.ready" {a_go}<>"$dir/init.go" {b_ready}<>"$dir/writer.ready" {b_go}<>"$dir/writer.go" ||
    fail_setup "P514: cannot open race events in $dir"
  cat >"$dir/bin/ln" <<'P514LN'
#!/bin/bash
set -eu
if [[ "${@: -1}" == "$P514_CATALOG" ]]; then
  printf 'init\n' >"$P514_EVENTS/init.ready"
  read -r release <"$P514_EVENTS/init.go"
fi
exec "$P514_LN" "$@"
P514LN
  chmod +x "$dir/bin/ln" || fail_setup "P514: cannot make the private ln wrapper executable"
  (
    cd "$project" && exec timeout -k 2s 60s env -u TEAM_JS_BIN PATH="$dir/bin:$starter_bin" \
      P514_EVENTS="$dir" P514_CATALOG="$final" P514_LN="$starter_bin/ln" \
      "$BASH" "$starter_cli" init --no-skills --docs work/race "${starter_models[@]}"
  ) >"$dir/init.log" 2>&1 & init_pid=$!
  # Timeouts keep these particular children bounded even if fixture setup aborts here.
  read -r -t 20 -u "$a_ready" ready && [ "$ready" = init ] ||
    fail_setup "P514: init did not reach the final publication in $dir"
  [[ -f "$project/.pi/team/config.sh" && -f "$(dirname "$final")/BOARD.md" && ! -e "$final" && ! -L "$final" ]] &&
    ( cd "$project" && starter_fixture_paths "$project" "$(dirname "$final")" "$BASH" "$starter_cli" ) ||
    fail_setup "P514: race must start with real config/board and an absent catalog in $project"

  (
    cd "$project" && exec timeout -k 2s 60s env TEAM_JS_BIN="$NODE_BIN" \
      NODE_OPTIONS="--require=\"$starter_proof/pause-publish.cjs\"" P514_CATALOG="$final" P514_EVENTS="$dir" \
      "$BASH" "$starter_cli" board label define Race --color '#123456'
  ) >"$dir/writer.log" 2>&1 & writer_pid=$!
  read -r -t 20 -u "$b_ready" ready && [ "$ready" = writer ] ||
    fail_setup "P514: define did not reach publication after reading the absent catalog in $dir"
  if [ "$winner" = init-first ]; then
    printf 'release\n' >&"$a_go"
    wait "$init_pid" || init_rc=$?
    assert_eq "$winner: init publishes successfully" "$init_rc" 0
    cmp "$starter_proof/expected.tsv" "$final" ||
      fail_setup "P514: init did not publish the eight expected definitions in $dir"
    identity="$(stat -c '%d:%i' "$final")" || fail_setup "P514: cannot identify $final"
    printf 'release\n' >&"$b_go"
    wait "$writer_pid" || writer_rc=$?
    assert_eq "$winner: define exits nonzero" "$writer_rc" 1
    assert_has "$dir/writer.log" 'appeared during the write' 'define names the first-publication conflict'
    cmp "$starter_proof/expected.tsv" "$final" && [ "$(stat -c '%d:%i' "$final")" = "$identity" ] &&
      ok 'define leaves the original eight definitions and file intact' || bad 'define changed the winning catalog'
  else
    printf 'release\n' >&"$b_go"
    wait "$writer_pid" || writer_rc=$?
    assert_eq "$winner: define publishes successfully" "$writer_rc" 0
    printf 'label\tRace\t#123456\t0\n' >"$dir/expected.tsv"
    cmp "$dir/expected.tsv" "$final" ||
      fail_setup "P514: define did not publish exactly Race in $dir"
    identity="$(stat -c '%d:%i' "$final")" || fail_setup "P514: cannot identify $final"
    printf 'release\n' >&"$a_go"
    wait "$init_pid" || init_rc=$?
    assert_eq "$winner: init exits nonzero" "$init_rc" 1
    assert_has "$dir/init.log" 'an existing catalog was not replaced' 'init names the first-publication conflict'
    assert_not "$dir/init.log" 'write starter labels' 'losing init has no catalog success receipt'
    cmp "$dir/expected.tsv" "$final" && [ "$(stat -c '%d:%i' "$final")" = "$identity" ] &&
      ok 'init leaves the manual definition and file intact' || bad 'init changed the winning catalog'
  fi
  exec {a_ready}>&- {a_go}>&- {b_ready}>&- {b_go}>&-
}

starter_pack_checks() {
  local prefix="$1" pkg="$1/lib/node_modules/teamsmith" entry="$1/bin/team"
  local starter_proof="$tmp/starter" starter_bin="$tmp/starter/bash-only"
  local starter_cli="$pkg/skills/teamsmith/scripts/team"
  local source="$pkg/skills/teamsmith/scripts/starter-task-labels.tsv" tool tool_path docs rc=0
  local -a starter_models=(--task-models 'routine=example/light' --pm-model example/strong)
  local TMUX_TMPDIR="$starter_proof/tmux"
  export TMUX_TMPDIR
  mkdir -p "$starter_bin" "$TMUX_TMPDIR" || fail_setup "P514: cannot prepare starter fixtures"
  . "$here/lib/starter-labels.sh"
  starter_rows >"$starter_proof/rows.tsv"
  awk '{print "label\t"$0}' "$starter_proof/rows.tsv" >"$starter_proof/expected.tsv"
  cmp "$starter_proof/expected.tsv" "$source" || fail_setup "P514: packed catalog differs from the eight agreed definitions"

  local copied="$starter_proof/copied" linked="$starter_proof/linked"
  git_new "$copied" && git_new "$linked" || fail_setup "P514: cannot create installed CLI projects"
  starter_require "$copied" copy-init "$entry" init --copy --docs work/ledger "${starter_models[@]}"
  starter_check_ls "$copied" copy-entry "$entry"
  starter_check_file "$copied" work/ledger copy-init
  starter_require "$linked" link-preview env TEAM_DOCS_DIR=work/linked-ledger "$entry" \
    bootstrap --no-pulse --print "${starter_models[@]}"
  assert_not_file "$linked/.pi/team/config.sh" 'preview creates no config'
  assert_not_file "$linked/work/linked-ledger/BOARD.md" 'preview creates no board'
  assert_not_file "$linked/work/linked-ledger/task-labels.tsv" 'preview creates no catalog'
  starter_require "$linked" link-bootstrap env TEAM_DOCS_DIR=work/linked-ledger "$entry" \
    bootstrap --no-pulse "${starter_models[@]}"
  starter_check_ls "$linked" link-entry "$entry"
  starter_check_ls "$linked" link-override env TEAM_DOCS_DIR=work/linked-ledger "$entry"
  starter_check_file "$linked" work/linked-ledger link-bootstrap

  local link_entry="$linked/.pi/skills/teamsmith/scripts/team"
  local copy_entry="$copied/.pi/skills/teamsmith/scripts/team"
  [ "$(realpath "$link_entry")" = "$starter_cli" ] && [ "$(realpath "$copy_entry")" = "$copy_entry" ] ||
    fail_setup "P514: expected a linked skill and an independent copied skill from $prefix"
  local copy_asset="${copy_entry%/*}/starter-task-labels.tsv"
  [ -f "$copy_asset" ] && [ ! -L "$copy_asset" ] || fail_setup "P514: copied asset is not a regular file"
  starter_require "$linked" link-delete "$BASH" "$link_entry" board label delete Feature
  assert_not "$linked/work/linked-ledger/task-labels.tsv" $'label\tFeature\t' 'linked project genuinely has a missing starter'
  starter_require "$linked" link-add "$BASH" "$link_entry" board label add-starters --json
  assert_eq 'linked Bash entry adds the missing definition' "$(< "$starter_proof/link-add.log")" '{"result":"ok"}'
  starter_restore "$linked" work/linked-ledger link-restore "$link_entry"
  starter_require "$copied" copy-delete "$BASH" "$copy_entry" board label delete Feature
  assert_not "$copied/work/ledger/task-labels.tsv" $'label\tFeature\t' 'copied project genuinely has a missing starter'
  # Report through the parent test process: assertions in the subshell would lose their counters.
  starter_hidden "$source" starter_in "$copied" copy-restore "$BASH" "$copy_entry" board label add-starters --json
  rc=$?
  [ "$rc" -eq 0 ] || required_fail "P514: copied Bash entry failed with its upstream asset hidden" "$rc" "see $starter_proof/copy-restore.log"
  assert_eq 'copied Bash entry added a missing definition without the upstream asset' \
    "$(< "$starter_proof/copy-restore.log")" '{"result":"ok"}'
  starter_restore "$copied" work/ledger copy-restored "$copy_entry"

  # Keep JS runtimes out of the Bash PATH; provide real flock for the first pair write. Both init routes render templates with cat.
  for tool in awk basename bash cat chmod cp cut date diff dirname env find flock git grep head id ln mkdir mktemp mv \
      od readlink realpath rm rmdir sed sha256sum sort stat sync tail tar touch tr uname wc xargs; do
    tool_path="$(type -P "$tool")" && [ -f "$tool_path" ] && [ -x "$tool_path" ] &&
      ln -s "$tool_path" "$starter_bin/$tool" && [ -x "$starter_bin/$tool" ] ||
      fail_setup "P514: cannot provide executable $tool on the restricted PATH"
  done
  env -u TEAM_JS_BIN PATH="$starter_bin" "$BASH" -c '
    command -v flock >/dev/null 2>&1 || exit 1
    for tool in node bun tsx; do if command -v "$tool"; then exit 1; fi; done
  ' || fail_setup "P514: restricted Bash PATH lacks flock or still resolves a JavaScript runner"
  ok "restricted Bash PATH has real flock and no JavaScript runner"
  local plain_init="$starter_proof/bash-init" plain_boot="$starter_proof/bash-boot" missing="$starter_proof/missing"
  git_new "$plain_init" && git_new "$plain_boot" && git_new "$missing" || fail_setup "P514: cannot create direct Bash projects"
  starter_require "$plain_init" bash-init env -u TEAM_JS_BIN TEAM_DOCS_DIR= PATH="$starter_bin" \
    "$BASH" "$starter_cli" init --no-skills "${starter_models[@]}"
  starter_check_file "$plain_init" docs/team bash-init
  starter_require "$plain_boot" bash-bootstrap env -u TEAM_JS_BIN PATH="$starter_bin" \
    "$BASH" "$starter_cli" bootstrap --no-pulse "${starter_models[@]}"
  starter_check_file "$plain_boot" docs/team bash-bootstrap
  # Capture the one expected failed bootstrap while the private asset is hidden.
  starter_hidden "$source" starter_in "$missing" missing-asset env -u TEAM_JS_BIN PATH="$starter_bin" \
    "$BASH" "$starter_cli" bootstrap --no-pulse "${starter_models[@]}" || rc=$?
  assert_eq "first bootstrap fails if the asset is missing" "$rc" 1
  assert_has "$starter_proof/missing-asset.log" 'starter-task-labels.tsv' 'failed bootstrap names the missing asset'
  assert_has "$starter_proof/missing-asset.log" 'init: cannot read starter labels' 'failed bootstrap identifies the catalog step'
  assert_not "$starter_proof/missing-asset.log" 'write starter labels' 'failed bootstrap has no catalog success receipt'
  assert_not "$starter_proof/missing-asset.log" '③ 请 PM 执行' 'failed bootstrap never reaches worktree instructions'
  assert_file "$missing/docs/team/BOARD.md" 'already written board remains after late failure'
  assert_not_file "$missing/docs/team/task-labels.tsv" 'failed bootstrap did not expose any partial catalog'
  [ -z "$(find "$missing/docs/team" -maxdepth 1 -name '.task-labels-init.*' -print -quit)" ] &&
    ok 'failed bootstrap cleaned up the staged file' || bad 'failed bootstrap left a staged file'
  assert_file "$source" 'the private prefix asset was restored'

  local conflict="$starter_proof/conflict" old_board="$starter_proof/old-board" old_catalog="$starter_proof/old-catalog"
  git_new "$conflict" && git_new "$old_board" && git_new "$old_catalog" || fail_setup "P514: cannot prepare previous-data cases"
  rc=0
  starter_in "$conflict" docs-conflict env TEAM_DOCS_DIR=work/env "$entry" init --no-skills --docs work/flag \
    "${starter_models[@]}" || rc=$?
  assert_eq 'conflicting --docs and environment exit nonzero' "$rc" 1
  assert_has "$starter_proof/docs-conflict.log" "--docs 'work/flag' and TEAM_DOCS_DIR 'work/env'" 'both selected directories are named'
  assert_not_file "$conflict/.pi/team/config.sh" 'directory conflict creates no config'
  assert_not_file "$conflict/work" 'directory conflict creates neither selected board nor catalog'
  assert_not_file "$conflict/docs" 'directory conflict does not fall back to the default directory'

  docs=work/previous
  mkdir -p "$old_board/$docs" "$old_catalog/$docs" || fail_setup "P514: cannot prepare prior ledger entries"
  printf '# Existing board\n' >"$starter_proof/prior-board.md"
  printf 'label\tProject only\t#123456\t9\n' >"$starter_proof/prior-catalog.tsv"
  cp "$starter_proof/prior-board.md" "$old_board/$docs/BOARD.md" &&
    cp "$starter_proof/prior-catalog.tsv" "$old_catalog/$docs/task-labels.tsv" || fail_setup "P514: cannot write prior ledger entries"
  starter_require "$old_board" prior-board "$entry" init --no-skills --docs "$docs" "${starter_models[@]}"
  cmp "$starter_proof/prior-board.md" "$old_board/$docs/BOARD.md" &&
    ok 'init preserves a pre-existing board' || bad 'init altered the pre-existing board'
  assert_not_file "$old_board/$docs/task-labels.tsv" 'prior board keeps its missing catalog'
  starter_require "$old_catalog" prior-catalog "$entry" init --no-skills --docs "$docs" "${starter_models[@]}"
  cmp "$starter_proof/prior-catalog.tsv" "$old_catalog/$docs/task-labels.tsv" &&
    ok 'init preserves a pre-existing catalog' || bad 'init changed the pre-existing catalog'
  ( cd "$old_catalog" && starter_fixture_paths "$old_catalog" "$old_catalog/$docs" "$entry" ) ||
    fail_setup "P514: configured prior catalog is not in the expected private ledger"
  : >"$old_catalog/$docs/task-labels.tsv"
  starter_require "$old_catalog" empty-force "$entry" init --force --no-skills --docs "$docs" "${starter_models[@]}"
  [ -f "$old_catalog/$docs/task-labels.tsv" ] && [ ! -s "$old_catalog/$docs/task-labels.tsv" ] &&
    ok 'force init preserves a valid empty catalog' || bad 'force init did not leave the catalog empty'
  mv -- "$old_catalog/$docs/task-labels.tsv" "$starter_proof/prior-empty.tsv" ||
    fail_setup "P514: cannot prepare a deleted catalog"
  cp "$old_catalog/$docs/BOARD.md" "$starter_proof/preview-board.md" &&
    cp "$old_catalog/.pi/team/config.sh" "$starter_proof/preview-config.sh" || fail_setup "P514: cannot capture preview baseline"
  starter_require "$old_catalog" existing-preview "$entry" bootstrap --no-pulse --print "${starter_models[@]}"
  cmp "$starter_proof/preview-board.md" "$old_catalog/$docs/BOARD.md" &&
    cmp "$starter_proof/preview-config.sh" "$old_catalog/.pi/team/config.sh" &&
    ok 'existing-project preview preserves board and config' || bad 'existing-project preview changed board or config'
  assert_not_file "$old_catalog/$docs/task-labels.tsv" 'existing-project preview preserves catalog absence'
  starter_require "$old_catalog" existing-bootstrap "$entry" bootstrap --no-pulse "${starter_models[@]}"
  assert_not_file "$old_catalog/$docs/task-labels.tsv" 'existing bootstrap preserves deleted catalog'
  assert_not_file "$old_board/docs/team/task-labels.tsv" 'prior-board project has no fallback catalog'
  assert_not_file "$old_catalog/docs/team/task-labels.tsv" 'prior-catalog project has no fallback catalog'

  cat >"$starter_proof/pause-publish.cjs" <<'P514RACE'
const fs = require('node:fs')
const path = require('node:path')
for (const method of ['linkSync', 'renameSync']) {
  const publish = fs[method]
  fs[method] = (from, to) => {
    if (path.basename(to) === 'task-labels.tsv' &&
        path.join(fs.realpathSync(path.dirname(to)), path.basename(to)) === process.env.P514_CATALOG) {
      fs.writeFileSync(path.join(process.env.P514_EVENTS, 'writer.ready'), 'writer\n')
      const fd = fs.openSync(path.join(process.env.P514_EVENTS, 'writer.go'), 'r')
      try { fs.readSync(fd, Buffer.alloc(8), 0, 8, null) } finally { fs.closeSync(fd) }
    }
    return publish(from, to)
  }
}
require('node:module').syncBuiltinESMExports()
P514RACE
  [ -x "$NODE_BIN" ] && command -v flock >/dev/null ||
    fail_setup "P514: the separate writer PATH must have Node and flock"
  starter_publication_race init-first
  starter_publication_race writer-first
}

# ---------------------------------------------------------------- pack · R3
if want pack; then
  section "pack · npm pack 清单 + 私有 prefix 安装后的真用户路径"
  if ! command -v npm >/dev/null 2>&1; then
    skip "本机没有 npm：打包清单与 prefix 安装都跳过（可见 SKIP，不是静默通过）"
  else
    require_step "正常样包与含空格的 prefix 准备" prepare_normal_install
    ok "同一实际样包已留存：$(basename "$normal_tgz") · SHA-256 $(awk '{print $1}' "$normal_pack_dir/package.sha256") · 含空格的 prefix 只安装一次"
    require_holds "私有 prefix 安装后 version/help、全局命令与包内信号入口" chk_installed_prefix "$tree" "$normal_prefix"
    require_holds "私有 pack A：正常 bin/前缀别名（npm 指向 B）成功，日常目录误指完整 B 在创建前失败" chk_prefix_bundle_flow "$normal_prefix"
    REQUIRED_MODE=1
    require_step "已安装 starter 真用户路径" starter_pack_checks "$normal_prefix"
    REQUIRED_MODE=0
  fi
fi

# ---------------------------------------------------------------- doctor · R5
if want doctor; then
  section "doctor · 三条口径：link=pass / 没有=安静 / 漂移=warn+修法（永不 fail）"
  # ① link → pass 行点名路径与目标；doctor 退出 0
  p="$tmp/d-link"; git_new "$p"; init_proj "$tree" "$p" >/dev/null 2>&1
  doctor_capture "$tree" "$p"; row="$(install_row_in "$DOC_OUT")"
  case "$row" in *'✓'*"$p/.pi/skills/teamsmith"*"$tree/skills/teamsmith"*)
      ok "link：pass 行点名入口与目标" ;; *) bad "link：行不对（$row）" ;; esac
  case "$row" in *'!'*) bad "link：居然 warn" ;; *) ok "link：不 warn" ;; esac
  assert_eq "link：doctor 退出 0" "$DOC_RC" "0"
  # ② 没有安装 → 不刷行；doctor 退出 0
  p="$tmp/d-absent"; git_new "$p"; init_proj "$tree" "$p" --no-skills >/dev/null 2>&1
  doctor_capture "$tree" "$p"
  assert_eq "没有安装：doctor 里没有 install 行" "$(install_row_in "$DOC_OUT" | wc -l)" "0"
  assert_eq "没有安装：doctor 退出 0" "$DOC_RC" "0"
  # ③ 漂移的副本 → warn 点名版本与修法；--force 之后回到 pass
  p="$tmp/d-drift"; git_new "$p"; init_proj "$tree" "$p" --copy >/dev/null 2>&1
  drift_skill_copy "$tree" "$p"; d_drift="$DRIFT_VER"
  check_holds "漂移副本：warn 点名 $d_drift 与 team init --force" chk_doctor_drift_warns "$tree" "$p" "$d_drift"
  init_proj "$tree" "$p" --force >/dev/null 2>&1
  doctor_capture "$tree" "$p"; row="$(install_row_in "$DOC_OUT")"
  case "$row" in *'✓'*"$tree/skills/teamsmith"*) ok "漂移修复：--force 后回到 pass" ;; *) bad "漂移修复后行不对（$row）" ;; esac
  # ④ 指向别处的软链 → warn 点名两侧路径；--force 修复
  p="$tmp/d-foreign"; git_new "$p"; init_proj "$tree" "$p" --no-skills >/dev/null 2>&1
  mkdir -p "$p/.pi/skills"
  ln -s "$tmp/foreign-skill" "$p/.pi/skills/teamsmith"
  doctor_capture "$tree" "$p"; row="$(install_row_in "$DOC_OUT")"
  case "$row" in *'!'*"$tmp/foreign-skill"*"$tree/skills/teamsmith"*'team init --force'*)
      ok "别源软链：warn 点名两侧路径与修法" ;; *) bad "别源软链：行不对（$row）" ;; esac
  assert_eq "别源软链：warn 不改退出码（doctor 0）" "$DOC_RC" "0"
  init_proj "$tree" "$p" --force >/dev/null 2>&1
  assert_link_to "$p/.pi/skills/teamsmith" "$tree/skills/teamsmith" "别源软链：--force 修复到运行树"
  # ⑤ P270：扩展 link → pass 行点名路径与源；不 warn
  p="$tmp/d-ext-link"; git_new "$p"; init_proj "$tree" "$p" >/dev/null 2>&1
  doctor_capture "$tree" "$p"; row="$(ext_doctor_row "$DOC_OUT")"
  case "$row" in *'✓'*"$p/.pi/extensions/team.ts"*"$tree/skills/teamsmith/extension/team.ts"*)
      ok "/team 扩展 link：pass 行点名入口与源" ;; *) bad "/team 扩展 link：行不对（$row）" ;; esac
  case "$row" in *'!'*) bad "/team 扩展 link：居然 warn" ;; *) ok "/team 扩展 link：不 warn" ;; esac
  assert_eq "/team 扩展 link：doctor 退出 0" "$DOC_RC" "0"
  # ⑥ 扩展缺失 → warn 点名路径与修法 team init；修复后回到 pass
  p="$tmp/d-ext-missing"; git_new "$p"; init_proj "$tree" "$p" >/dev/null 2>&1; rm -f "$p/.pi/extensions/team.ts"
  check_holds "扩展缺失：warn 点名路径与修法 team init" chk_ext_doctor_missing "$tree" "$p"
  init_proj "$tree" "$p" >/dev/null 2>&1
  doctor_capture "$tree" "$p"; row="$(ext_doctor_row "$DOC_OUT")"
  case "$row" in *'✓'*) ok "扩展缺失修复：team init 后回到 pass" ;; *) bad "扩展缺失修复后行不对（$row）" ;; esac
  # ⑦ 副本漂移 → warn 点名路径与修法 team init --force；--force 之后回到 pass
  p="$tmp/d-ext-drift"; git_new "$p"; init_proj "$tree" "$p" --copy >/dev/null 2>&1
  printf '\n// drift\n' >> "$p/.pi/extensions/team.ts"
  check_holds "扩展漂移：warn 点名路径与修法 team init --force" chk_ext_doctor_drift "$tree" "$p"
  init_proj "$tree" "$p" --force >/dev/null 2>&1
  doctor_capture "$tree" "$p"; row="$(ext_doctor_row "$DOC_OUT")"
  case "$row" in *'✓'*"$tree/skills/teamsmith/extension/team.ts"*) ok "扩展漂移修复：--force 后回到 pass" ;; *) bad "扩展漂移修复后行不对（$row）" ;; esac
  # ⑧ 没有项目本地安装 → 一行都不打
  p="$tmp/d-ext-absent"; git_new "$p"; init_proj "$tree" "$p" --no-skills >/dev/null 2>&1
  check_holds "没有项目本地安装：/team 行一行都不打" chk_ext_no_install_silent "$tree" "$p"
fi

# ---------------------------------------------------------------- extension · P270
if want extension; then
  section "extension · /team 扩展安装面（link/copy/冲突表/--no-skills/bootstrap）"
  # ① 默认 link：逐条一行 + .gitignore + 目标指向运行树
  p="$tmp/x-link"; git_new "$p"; assert_isolated "$tree" "$p"
  out="$(init_proj "$tree" "$p")"; rc=$?
  assert_eq "init 退出码 0" "$rc" "0"
  case "$out" in *"link  $p/.pi/extensions/team.ts → $tree/skills/teamsmith/extension/team.ts"*)
      ok "输出逐条一行：扩展 link 行（含目标与源）" ;;
    *) bad "扩展 link 行形状不对：$(printf '%s' "$out" | grep extensions | tr '\n' ' ')" ;; esac
  check_holds "扩展装成指向运行树的软链" chk_ext_installed_link "$tree" "$p"
  assert_eq ".gitignore 有 .pi/extensions/ 且只一条" "$(grep -cxF '.pi/extensions/' "$p/.gitignore" || true)" "1"
  # ② 幂等：第二次 init 报 skip；--copy 对着已有软链也 skip，目标不变
  x1="$(readlink -f "$p/.pi/extensions/team.ts")"
  out2="$(init_proj "$tree" "$p")"; rc2=$?
  assert_eq "第二次 init 退出码 0" "$rc2" "0"
  case "$out2" in *"skip  $p/.pi/extensions/team.ts（"*) ok "第二次 init 报扩展 skip" ;; *) bad "第二次 init 没有扩展 skip 行" ;; esac
  assert_eq "第二次 init 后扩展目标不变" "$(readlink -f "$p/.pi/extensions/team.ts")" "$x1"
  out3="$(init_proj "$tree" "$p" --copy)"; rc3=$?
  assert_eq "--copy 对着已有扩展软链退出 0（skip，不覆盖）" "$rc3" "0"
  assert_eq "--copy 后仍是同一软链目标" "$(readlink -f "$p/.pi/extensions/team.ts")" "$x1"
  # ③ --copy：真文件、字节相等
  p="$tmp/x-copy"; git_new "$p"; init_proj "$tree" "$p" --copy >/dev/null 2>&1
  [ -f "$p/.pi/extensions/team.ts" ] && [ ! -L "$p/.pi/extensions/team.ts" ] \
    && ok "--copy 装的是真文件（不是软链）" || bad "--copy 装的扩展不是文件"
  assert_eq "--copy 的扩展与源逐字节相等" \
    "$(cmp -s "$tree/skills/teamsmith/extension/team.ts" "$p/.pi/extensions/team.ts" && echo same || echo differ)" "same"
  # ④ --no-skills：两个目录都不建
  p="$tmp/x-noskills"; git_new "$p"; init_proj "$tree" "$p" --no-skills >/dev/null 2>&1
  assert_not_file "$p/.pi/skills" "--no-skills 没建 .pi/skills/"
  assert_not_file "$p/.pi/extensions" "--no-skills 也没建 .pi/extensions/"
  assert_eq ".gitignore 没被塞进 .pi/extensions/" "$(grep -cxF '.pi/extensions/' "$p/.gitignore" || true)" "0"
  # ⑤ 冲突表：不带标记的普通文件 —— 拒绝且连 --force 都不删（红线）
  p="$tmp/x-unmarked"; git_new "$p"; init_proj "$tree" "$p" --no-skills >/dev/null 2>&1
  mkdir -p "$p/.pi/extensions"; printf 'not the extension\n' > "$p/.pi/extensions/team.ts"
  check_holds "未标记的普通文件：拒绝且连 --force 都不删" chk_ext_unmarked_survives "$tree" "$p"
  # ⑥ 带标记的漂移副本：默认拒绝、--force 换源
  p="$tmp/x-marked"; git_new "$p"; init_proj "$tree" "$p" --copy >/dev/null 2>&1
  printf '\n// drift\n' >> "$p/.pi/extensions/team.ts"
  check_holds "带标记的漂移副本：默认拒绝、--force 换源" chk_ext_marked_copy_force "$tree" "$p"
  # ⑦ 别源软链：默认拒绝、--force 重指
  p="$tmp/x-foreign"; git_new "$p"; init_proj "$tree" "$p" --no-skills >/dev/null 2>&1
  mkdir -p "$p/.pi/extensions"
  printf '// teamsmith /team extension\n' > "$tmp/foreign-ext.ts"
  ln -s "$tmp/foreign-ext.ts" "$p/.pi/extensions/team.ts"
  check_holds "别源软链：默认拒绝、--force 重指" chk_ext_foreign_link_force "$tree" "$p"
  # ⑧ bootstrap 升级路径（配置已存在、扩展缺席）
  p="$tmp/x-boot"; git_new "$p"; init_proj "$tree" "$p" >/dev/null 2>&1; rm -rf "$p/.pi/extensions"
  check_holds "bootstrap 对已存在的项目装回扩展" chk_bootstrap_installs_ext "$tree" "$p"
fi

# ---------------------------------------------------------------- flip
if want flip; then
  section "flip · 每条承诺一个 scratch 树红侧（真实树不动；结束比对 git status）"
  porcelain_before="$(cd "$tree" && git status --porcelain | sha256sum)"
  # ① 包装器把 exit status 透传改成 exit 0 → 一致性判据红
  ft="$tmp/f-exit"; scratch_tree "$ft"
  python3 - "$ft/bin/team.mjs" <<'PYEXIT'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
n = s.replace("process.exit(child.status ?? 1)", "process.exit(0)")
if n == s:
    print("没找到透传行"); sys.exit(1)
open(p, "w", encoding="utf-8").write(n)
PYEXIT
  if [ -z "$NODE_BIN" ]; then skip "没有 node：包装器翻转跳过"; else
    check_holds "① 对照：真实树一致" chk_wrapper_transparent "$tree"
    check_breaks "① 翻转 exit status → exit 0" chk_wrapper_transparent "$ft"
  fi
  # ② 冲突表里「不认识的目录」改成可删 → 红线判据红
  ft="$tmp/f-conflict"; scratch_tree "$ft"
  python3 - "$ft/skills/teamsmith/scripts/lib/cmd-init.sh" <<'PYCONF'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = 'team_skill_install_refuse_unknown "$dest" "$name"\n        rc=1'
new = 'rm -rf "$dest"\n        rc=1'
if old not in s:
    print("没找到未识别拒绝行"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PYCONF
  pg="$tmp/f-conflict-green"; git_new "$pg"; mk_unknown "$pg" nodir
  pf="$tmp/f-conflict-red"; git_new "$pf"; mk_unknown "$pf" nodir
  check_holds "② 对照：真实树拒绝不认识的目录" chk_unknown_survives "$tree" "$pg"
  check_breaks "② 翻转：把未识别目录改成可删（rm -rf）" chk_unknown_survives "$ft" "$pf"
  # ③ doctor 的 warn 静默 → 漂移判据红
  ft="$tmp/f-doctor"; scratch_tree "$ft"
  printf '\n# FLIP：把 doctor 的 install 行静默掉\nteam_project_skill_install_row() { return 0; }\n' \
    >> "$ft/skills/teamsmith/scripts/lib/cmd-init.sh"
  pg="$tmp/f-doctor-green"; git_new "$pg"; init_proj "$tree" "$pg" --copy >/dev/null 2>&1
  drift_skill_copy "$tree" "$pg"; pg_drift="$DRIFT_VER"
  pf="$tmp/f-doctor-red"; git_new "$pf"; init_proj "$ft" "$pf" --copy >/dev/null 2>&1
  drift_skill_copy "$ft" "$pf"; pf_drift="$DRIFT_VER"
  check_holds "③ 对照：真实树漂移 warn" chk_doctor_drift_warns "$tree" "$pg" "$pg_drift"
  check_breaks "③ 翻转：doctor 的 warn 被静默" chk_doctor_drift_warns "$ft" "$pf" "$pf_drift"
  # ④ bootstrap 的装 skill 步去掉 → 升级路径判据红
  ft="$tmp/f-bootstrap"; scratch_tree "$ft"
  python3 - "$ft/skills/teamsmith/scripts/lib/cmd-bootstrap.sh" <<'PYBOOT'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = '    team_init_install_skills || return 1\n'
if old not in s:
    print("没找到 bootstrap 的装 skill 调用"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, '', 1))
PYBOOT
  pg="$tmp/f-boot-green"; git_new "$pg"; init_proj "$tree" "$pg" >/dev/null 2>&1; rm -rf "$pg/.pi/skills"
  pf="$tmp/f-boot-red"; git_new "$pf"; init_proj "$ft" "$pf" >/dev/null 2>&1; rm -rf "$pf/.pi/skills"
  check_holds "④ 对照：真实树 bootstrap 装 skill" chk_bootstrap_installs "$tree" "$pg"
  check_breaks "④ 翻转：bootstrap 去掉装 skill 一步" chk_bootstrap_installs "$ft" "$pf"
  # ⑤ 声明面 flip：正常对照、私有构造、预期失败任一不符都停止后续准备
  if ! command -v npm >/dev/null 2>&1; then
    skip "没有 npm：打包相关翻转跳过"
  else
    # flip ①–④ 仍用原判据；任何前置失败都不能带着计数进入实包构造与打包。
    [ "$FAIL" -eq 0 ] || required_fail "⑤ 实包路径之前已有 $FAIL 项检查失败" 1
    require_holds "⑤a 对照：真实树声明面齐全" chk_pack_manifest "$tree"
    ft="$tmp/f-pack"
    require_step "⑤a 私有树复制" scratch_tree "$ft"
    require_step "⑤a 删除 files 中的 bin/" python3 - "$ft/package.json" <<'PYPACKF'
import json, sys
p = sys.argv[1]
d = json.load(open(p))
d["files"] = [f for f in d["files"] if f != "bin/"]
json.dump(d, open(p, "w"), indent=2)
PYPACKF
    require_breaks_match "⑤a 翻转：files 丢掉 bin/（npm 仍会带 bin 目标，所以钉在声明面）" \
      "files 白名单里没有 bin/" chk_pack_manifest "$ft"
    require_step "正常样包与含空格的 prefix 准备" prepare_normal_install
    require_holds "⑤b 对照：实际样包清单齐全" chk_pack_walk "$normal_manifest" "$tree"
    require_step "⑤b 私有清单删除 bin/team.mjs" \
      omit_manifest_entry "$normal_manifest" "$tmp/f-pack-bin.files" "bin/team.mjs"
    require_breaks_match "⑤b 翻转：实际清单缺 bin/team.mjs" "缺：bin/team.mjs" chk_pack_walk "$tmp/f-pack-bin.files" "$tree"
    for role in teamsmith-worker teamsmith-config; do
      ft="$tmp/f-pack-$role"
      require_step "⑤b2 $role 私有源复制" scratch_tree "$ft"
      require_step "⑤b2 $role 私有源前提" test -f "$ft/skills/$role/SKILL.md"
      require_step "⑤b2 $role 从私有源删除角色" rm -rf "$ft/skills/$role"
      require_step "⑤b2 $role 私有源确已删除" test ! -e "$ft/skills/$role"
      role_manifest="$tmp/f-pack-$role.files"
      require_step "⑤b2 $role 同步删除私有清单项" \
        omit_manifest_entry "$normal_manifest" "$role_manifest" "skills/$role/SKILL.md"
      require_breaks_match "⑤b2 $role 源和清单同时缺项" "缺：skills/$role/SKILL.md" \
        chk_pack_walk "$role_manifest" "$ft"
      require_step "⑤b2 $role 恢复私有源" cp -a "$tree/skills/$role" "$ft/skills/$role"
      require_holds "⑤b2 $role 恢复后原始实际清单仍通过" chk_pack_walk "$normal_manifest" "$ft"
    done
    require_step "⑤b3 私有清单删除清理入口" \
      omit_manifest_entry "$normal_manifest" "$tmp/f-pack-hygiene.files" "skills/teamsmith/tests/tmp-hygiene.sh"
    require_breaks_match "⑤b3 翻转：实际清单缺清理入口，独立点名 tmp-hygiene.sh" \
      "缺：skills/teamsmith/tests/tmp-hygiene.sh" chk_pack_walk "$tmp/f-pack-hygiene.files" "$tree"
    old_package_files="$_old_package_files_arg"
    if [ -z "$old_package_files" ]; then
      skip "⑤b4 未提供 V222 原始 package-files.txt；旧实包反例留待 3.3 用原件执行"
    else
      require_step "⑤b4 V222 原始清单是文件" test -f "$old_package_files"
      require_step "⑤b4 V222 原始清单可读" test -r "$old_package_files"
      old_package_out="$(chk_pack_walk "$old_package_files" "$tree" 2>&1)"; old_package_rc=$?
      [ "$old_package_rc" -ne 0 ] || required_fail "⑤b4 V222 旧实包清单意外通过" 1 "$old_package_out"
      case "$old_package_out" in
        *"维护文件不该在普通包里："*"skills/teamsmith/tests/smoke.sh"*)
          ok "⑤b4 V222 原始清单未改：按维护文件原因和准确路径拒绝（$old_package_out）" ;;
        *)
          required_fail "⑤b4 V222 实际失败原因不是超额维护文件" "$old_package_rc" "$old_package_out" ;;
      esac
    fi
    # ⑤c 正常对照先于坏包构造；四个全局映射和四个可执行源文件全部回读后才打包
    require_holds "⑤c 对照：同一实装的 prefix/bin 只有 team，普通 shell 的 pkill/pgrep 仍是系统可执行" \
      chk_installed_prefix "$tree" "$normal_prefix"
    ft="$tmp/f-pack-bin-global"
    require_step "⑤c 私有树复制" scratch_tree "$ft"
    require_step "⑤c 四个全局入口构造与回读" python3 - "$ft/package.json" "$ft" <<'PYPACKBIN'
import json, os, sys
p, root = sys.argv[1:]
with open(p, encoding="utf-8") as src:
    d = json.load(src)
expected = dict(d["bin"])
for name in ("pkill", "killall", "pgrep", "pidof"):
    rel = "./skills/teamsmith/scripts/shim/" + name
    source = os.path.join(root, rel)
    if not os.path.isfile(source) or os.path.islink(source) or not os.access(source, os.X_OK):
        print("⑤c 源入口不是可执行普通文件：" + source); sys.exit(1)
    expected[name] = rel
d["bin"] = expected
with open(p, "w", encoding="utf-8") as out:
    json.dump(d, out, indent=2)
with open(p, encoding="utf-8") as src:
    actual = json.load(src)
if actual.get("bin") != expected:
    print("⑤c 四个全局 bin 映射没有全部形成"); sys.exit(1)
PYPACKBIN
    require_step "⑤c 指定坏包打包安装" prepare_flip_prefix "$ft" "$ft-prefix"
    require_prefix_break "⑤c 翻转：四个入口造成全局冲突" global "$ft" "$ft-prefix"
    # ⑥ 正常对照先于坏包构造；四个软链全部回读后才打包
    require_holds "⑥ 对照：同一实装带着四个可执行信号入口且判定生效" chk_installed_prefix "$tree" "$normal_prefix"
    ft="$tmp/f-pack-symlink"
    require_step "⑥ 私有树复制" scratch_tree "$ft"
    require_step "⑥ 四个入口改成指定软链并回读" make_signal_symlinks "$ft"
    require_step "⑥ 指定坏包打包安装" prepare_flip_prefix "$ft" "$ft-prefix"
    require_prefix_break "⑥ 翻转：四个入口在包内缺失" missing "$ft" "$ft-prefix"
  fi
  # ⑦ P59：安装步的信任提示行 —— 去掉它 → 判据红；让它在 --no-skills 下出现 → 判据红
  ft="$tmp/f-trustline"; scratch_tree "$ft"
  python3 - "$ft/skills/teamsmith/scripts/lib/cmd-init.sh" <<'PYTRUST'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
i = s.find('  team_dim "  提示：.pi/skills/')
if i < 0:
    print("没找到信任提示行"); sys.exit(1)
j = s.find("\n", i)
open(p, "w", encoding="utf-8").write(s[:i] + s[j+1:])
PYTRUST
  pg="$tmp/f-trust-green"; git_new "$pg"
  pf="$tmp/f-trust-red"; git_new "$pf"
  check_holds "⑦a 对照：真实树装完打信任提示行" chk_trust_hint_case "$tree" "$pg"
  check_breaks "⑦a 翻转：去掉安装步的信任提示行" chk_trust_hint_case "$ft" "$pf"
  ft2="$tmp/f-trust-noskills"; scratch_tree "$ft2"
  python3 - "$ft2/skills/teamsmith/scripts/lib/cmd-init.sh" <<'PYTRUST2'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = "    printf '  skip  %s 与 %s（--no-skills：只做配置/文档，没装项目本地 skill/扩展）\\n' \\\n      \"$target\" \"$(team_project_extension_target)\"\n    return 0"
if old not in s:
    print("没找到 --no-skills 分支"); sys.exit(1)
new = old.replace('    return 0', '    team_dim "  提示：.pi/skills/ 与 .pi/extensions/ pi --approve /trust team init --no-skills"\n    return 0')
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PYTRUST2
  pg2="$tmp/f-trust-noskills-green"; git_new "$pg2"
  pf2="$tmp/f-trust-noskills-red"; git_new "$pf2"
  check_holds "⑦b 对照：真实树 --no-skills 安静" chk_no_skills_silent "$tree" "$pg2"
  check_breaks "⑦b 翻转：提示行也打进 --no-skills 分支" chk_no_skills_silent "$ft2" "$pf2"
  # ⑦c P299：只删输出行里的 `.pi/extensions/`（其余原样）→ 判据必须红并点名那一行
  ft="$tmp/f-trust-extline"; scratch_tree "$ft"
  python3 - "$ft/skills/teamsmith/scripts/lib/cmd-init.sh" <<'PYTRUSTEXT'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = '  team_dim "  提示：.pi/skills/ 与 .pi/extensions/'
new = '  team_dim "  提示：.pi/skills/ 与 '
if old not in s:
    print("没找到信任提示行"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PYTRUSTEXT
  pg3="$tmp/f-trust-extline-green"; git_new "$pg3"
  pf3="$tmp/f-trust-extline-red"; git_new "$pf3"
  check_holds "⑦c 对照：真实树信任行点名两处资源" chk_trust_hint_case "$tree" "$pg3"
  check_breaks "⑦c 翻转：信任行删掉 .pi/extensions/" chk_trust_hint_case "$ft" "$pf3"
  # ⑨ P299：两处 init 文档的稳定 token（场景 3 的红侧：删掉 token → 同一判据红）
  ft="$tmp/f-docs-skill"; scratch_tree "$ft"
  python3 - "$ft/skills/teamsmith-init/SKILL.md" <<'PYDOCSKILL'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
if '.pi/extensions/' not in s:
    print("SKILL.md 里找不到 .pi/extensions/"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace('.pi/extensions/', '', 1))
PYDOCSKILL
  check_holds "⑨a 对照：两处 init 文档的 token 都在" chk_init_docs_fact "$tree"
  check_breaks "⑨a 翻转：SKILL.md 删掉 .pi/extensions/ token" chk_init_docs_fact "$ft"
  ft2="$tmp/f-docs-boot"; scratch_tree "$ft2"
  python3 - "$ft2/skills/teamsmith-init/references/bootstrap.md" <<'PYDOCBOOT'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
if '/trust' not in s:
    print("bootstrap.md 里找不到 /trust"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace('/trust', '', 1))
PYDOCBOOT
  check_breaks "⑨b 翻转：bootstrap.md 删掉 /trust token" chk_init_docs_fact "$ft2"
  # ⑧ P270：扩展红线（不带标记的普通文件连 --force 都不删）与 /team 的 doctor 行
  ft="$tmp/f-ext-refuse"; scratch_tree "$ft"
  python3 - "$ft/skills/teamsmith/scripts/lib/cmd-init.sh" <<'PYEXT'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = ('team_extension_install_refuse_unknown() { # <dest>：普通文件/目录但没有源的标记行 —— 红线：--force 也不删\n'
       '  local dest="$1"\n')
new = ('team_extension_install_refuse_unknown() { # <dest>：普通文件/目录但没有源的标记行 —— 红线：--force 也不删\n'
       '  local dest="$1"\n  rm -f "$dest"\n')
if old not in s:
    print("没找到扩展红线函数"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PYEXT
  pg="$tmp/f-ext-refuse-green"; git_new "$pg"; init_proj "$tree" "$pg" --no-skills >/dev/null 2>&1
  mkdir -p "$pg/.pi/extensions"; printf 'not the extension\n' > "$pg/.pi/extensions/team.ts"
  pf="$tmp/f-ext-refuse-red"; git_new "$pf"; init_proj "$ft" "$pf" --no-skills >/dev/null 2>&1
  mkdir -p "$pf/.pi/extensions"; printf 'not the extension\n' > "$pf/.pi/extensions/team.ts"
  check_holds "⑧a 对照：真实树拒绝未标记的扩展文件" chk_ext_unmarked_survives "$tree" "$pg"
  check_breaks "⑧a 翻转：红线函数改成 rm -f（未标记的文件被删）" chk_ext_unmarked_survives "$ft" "$pf"
  ft="$tmp/f-ext-doctor"; scratch_tree "$ft"
  printf '\n# FLIP：把 /team 扩展的 doctor 行静默掉\nteam_project_extension_install_row() { return 0; }\n' \
    >> "$ft/skills/teamsmith/scripts/lib/cmd-init.sh"
  pg="$tmp/f-ext-doctor-green"; git_new "$pg"; init_proj "$tree" "$pg" >/dev/null 2>&1; rm -f "$pg/.pi/extensions/team.ts"
  pf="$tmp/f-ext-doctor-red"; git_new "$pf"; init_proj "$ft" "$pf" >/dev/null 2>&1; rm -f "$pf/.pi/extensions/team.ts"
  check_holds "⑧b 对照：真实树报扩展缺失" chk_ext_doctor_missing "$tree" "$pg"
  check_breaks "⑧b 翻转：/team 的 doctor 行被静默" chk_ext_doctor_missing "$ft" "$pf"
  # ⑩ P361：源的 frontmatter name 与目录名不符 → 安装必须红并**点名**（读数 4 的红侧①）
  ft="$tmp/f-skill-name"; scratch_tree "$ft"
  python3 - "$ft/skills/handover/SKILL.md" <<'PYNAME'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
if "\nname: handover\n" not in s:
    print("handover/SKILL.md 里找不到 name: handover"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace("\nname: handover\n", "\nname: handover-x\n", 1))
PYNAME
  pg="$tmp/f-skill-name-green"; git_new "$pg"
  pf="$tmp/f-skill-name-red"; git_new "$pf"
  check_holds "⑩ 对照：真实树的源都合法、全部装上" chk_skill_sources_ok "$tree" "$pg"
  check_breaks "⑩ 翻转：handover 的 name: 改成 handover-x" chk_skill_sources_ok "$ft" "$pf"
  check_holds "⑩ 红侧点名：非 0 且点名源目录与错名字" chk_skill_bad_name_reported "$ft" "$pf"
  # ⑪ P361：源里整个少一个技能 → 不崩（rc=0），并且**可见地**说出少了一个（读数 4 的红侧②）
  ft="$tmp/f-skill-missing"; scratch_tree "$ft"; rm -rf "$ft/skills/teamsmith-worker"
  pg="$tmp/f-skill-missing-green"; git_new "$pg"
  pf="$tmp/f-skill-missing-red"; git_new "$pf"
  check_holds "⑪ 对照：真实树没有 miss 行" chk_skill_sources_ok "$tree" "$pg"
  check_breaks "⑪ 翻转：源里删掉 teamsmith-worker 整个目录" chk_skill_sources_ok "$ft" "$pf"
  check_holds "⑪ 红侧点名：rc=0 且可见地说少了 teamsmith-worker" chk_skill_missing_reported "$ft" "$pf" teamsmith-worker
  # ⑫ P361：声明面漏登记 → 源里的技能**照装**，但必须喊出来（未登记分支的抗体；V93 实测它原先没人钉）
  ft="$tmp/f-skill-unregistered"; scratch_tree "$ft"
  python3 - "$ft/skills/teamsmith/scripts/lib/cmd-init.sh" <<'PYDECL'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = "team_skill_declared() { printf '%s\\n' teamsmith teamsmith-init teamsmith-worker teamsmith-config handover; return 0; }"
if old not in s:
    print("声明面形状变了，夹具需要跟着改：" + repr([l for l in s.splitlines() if "team_skill_declared()" in l]))
    sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, old.replace(" teamsmith-config", ""), 1))
PYDECL
  pg="$tmp/f-skill-unregistered-green"; git_new "$pg"
  pf="$tmp/f-skill-unregistered-red"; git_new "$pf"
  check_holds "⑫ 对照：真实树声明面完整、没有 note 行" chk_skill_no_note "$tree" "$pg"
  check_breaks "⑫ 翻转：声明面删掉 teamsmith-config（源里还有）" chk_skill_no_note "$ft" "$pf"
  check_holds "⑫ 红侧点名：rc=0 且可见地说 teamsmith-config 未登记、照装" chk_skill_unregistered_reported "$ft" "$pf" teamsmith-config
  # ⑬–⑮ P400（tasks 3.6 a/b/c/d）：受管段的三个承诺各打一个窄变异，红侧必须落在对应断言上
  # ⑭ 对照：真实树的四例整文件比较绿
  pg="$tmp/f-agents-green"; require_step "⑭ 测试准备失败：对照仓库建立" git_new "$pg"
  require_step "⑭ 测试准备失败：对照初始化" init_proj "$tree" "$pg" >/dev/null
  require_holds "⑭ 对照：真实树刷新受管段、标记外逐字节保留" chk_agents_refresh "$tree" "$pg"
  # ⑭a 把「只认围栏外独占行」放宽成围栏盲（示例里的标记也当候选）→ 围栏误识别对应失败
  ft="$tmp/f-agents-fence"; require_step "⑭a 测试准备失败：私有源复制" scratch_tree "$ft"
  require_step "⑭a 测试准备失败：围栏误识别源码改坏" python3 - "$ft/skills/teamsmith/scripts/lib/cmd-project.sh" <<'PYFENCE'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = '    if [ -z "$fc" ]; then\n'
new = '    fc=""; if [ -z "$fc" ]; then\n'
if old not in s:
    print("夹具没生效：找不到围栏判定行"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PYFENCE
  pf="$tmp/f-agents-fence-red"; require_step "⑭a 测试准备失败：反例仓库建立" git_new "$pf"
  require_step "⑭a 测试准备失败：反例初始化" init_proj "$ft" "$pf" >/dev/null
  require_breaks_match "⑭a 翻转：扫描不认围栏（闭合示例里的标记当成受管段）" \
    "有多对受管标记" chk_agents_refresh "$ft" "$pf"
  # ⑭b 让正文总用 LF（把现行 bodyterm 赋值行改成固定 LF）→ 只认 CRLF 整文件差异，前例 LF 必须通过
  ft="$tmp/f-agents-lfbody"; require_step "⑭b 测试准备失败：私有源复制" scratch_tree "$ft"
  require_step "⑭b 测试准备失败：正文固定 LF 源码改坏" python3 - "$ft/skills/teamsmith/scripts/lib/cmd-project.sh" <<'PYBODY'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = '    bodyterm="${MS_TERM[bi]:-$\'\\n\'}"\n'
new = "    bodyterm=$'\\n'\n"
if old not in s:
    print("夹具没生效：找不到现行 bodyterm 赋值行"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PYBODY
  pf="$tmp/f-agents-lfbody-red"; require_step "⑭b 测试准备失败：反例仓库建立" git_new "$pf"
  require_step "⑭b 测试准备失败：反例初始化" init_proj "$ft" "$pf" >/dev/null
  require_breaks_match "⑭b 翻转：正文不再跟随 begin 行的终止符（CRLF 块被写成 LF）" \
    "CRLF：整文件与期望不同" chk_agents_refresh "$ft" "$pf"
  # ⑭c 把旧名迁移退化回对实际主根 AGENTS 路径的全局 sed → 只认旧名标记迁移整文件差异，前四例必须通过
  ft="$tmp/f-agents-legacy-sed"; require_step "⑭c 测试准备失败：私有源复制" scratch_tree "$ft"
  require_step "⑭c 测试准备失败：全局 sed 源码改坏" python3 - "$ft/skills/teamsmith/scripts/lib/cmd-project.sh" <<'PYLEGACY'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = '  team_write_section "$TEAM_MAIN_ROOT/AGENTS.md" \\\n'
new = ("  if [ -f \"$TEAM_MAIN_ROOT/AGENTS.md\" ]; then sed -i 's|<!-- pi-team:begin -->|<!-- teamsmith:begin -->|;"
       " s|<!-- pi-team:end -->|<!-- teamsmith:end -->|' \"$TEAM_MAIN_ROOT/AGENTS.md\"; fi\n" + old)
if old not in s:
    print("夹具没生效：找不到写入器调用"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PYLEGACY
  pf="$tmp/f-agents-legacy-sed-red"; require_step "⑭c 测试准备失败：反例仓库建立" git_new "$pf"
  require_step "⑭c 测试准备失败：反例初始化" init_proj "$ft" "$pf" >/dev/null
  require_breaks_match "⑭c 翻转：旧名迁移退化回全局 sed（围栏里的示例被一并改写）" \
    "旧名标记迁移：整文件与期望不同" chk_agents_refresh "$ft" "$pf"
  # ⑮ P402：把「既有契约取现值」的回落关掉 → 裸 init 写成目录名/硬编码默认，名册反例与整块比较必须红
  ft="$tmp/f-init-render"; require_step "⑮ 测试准备失败：私有源复制" scratch_tree "$ft"
  require_step "⑮ 测试准备失败：契约回落源码改坏" python3 - "$ft/skills/teamsmith/scripts/lib/cmd-project.sh" <<'PYINITRENDER'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = '  if [ "$had_config" = "1" ] && [ "$force" != "1" ]; then\n    local _cfgv\n'
new = '  if [ "0" = "1" ]; then\n    local _cfgv\n'
if old not in s:
    print("夹具没生效：找不到 P402 的契约回落块"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PYINITRENDER
  pg="$tmp/f-init-render-green"; require_step "⑮ 测试准备失败：对照仓库建立" git_new "$pg"
  require_step "⑮ 测试准备失败：对照契约初始化" init_cfg_fixture "$tree" "$pg" --no-skills >/dev/null
  pf="$tmp/f-init-render-red"; require_step "⑮ 测试准备失败：反例仓库建立" git_new "$pf"
  require_step "⑮ 测试准备失败：反例契约初始化" init_cfg_fixture "$ft" "$pf" --no-skills >/dev/null
  require_holds "⑮ 对照：真实树裸 init 取契约现值" chk_init_render_from_config "$tree" "$pg"
  require_breaks_match "⑮ 翻转：回落顺序退回目录名/硬编码默认（不看契约现值）" \
    "名册回落对照=[alice bob carol]->[dev verify]" chk_init_render_from_config "$ft" "$pf"
  # ⑯ P577（install-global-skills · task 1.4）：team install 的源检查/冲突/既有链接红侧
  # 全部夹具在 flip 单独选中时也自足；正对照失败立即停，反例只接受指定红因与具体误写。
  require_holds "⑯ 对照：真实树整包链接可用" gs_chk_ok "$tree"
  require_holds "⑯ 对照：真实树跳过既有同源链接" gs_chk_existing_link "$tree"
  require_holds "⑯ 对照：真实树拒绝 file 占用" gs_chk_conflict "$tree" file
  require_holds "⑯ 对照：真实树拒绝 dir 占用" gs_chk_conflict "$tree" dir
  # ⑯a/b 共用同一处 missing/broken 分支改坏；独立输入保留缺页和错名两种来源差异。
  ctl="$tmp/f-gs-missing-ctl"; require_step "⑯a 对照树复制" scratch_tree "$ctl"
  require_step "⑯a 对照缺 handover 页" rm -rf "$ctl/skills/handover"
  require_step "⑯a 对照 CLI 可执行" test -x "$ctl/skills/teamsmith/scripts/team"
  require_holds "⑯a 对照：真实树拒绝缺 handover 的源" gs_chk_refuse_source "$ctl" "missing declared skill handover"
  fm_base="$tmp/f-gs-missing-broken-open"; require_step "⑯a/b 坏副本复制" scratch_tree "$fm_base"
  require_step "⑯a/b 坏副本 CLI 可执行" test -x "$fm_base/skills/teamsmith/scripts/team"
  python3 - "$fm_base/skills/teamsmith/scripts/lib/cmd-init.sh" <<'PYGSMISS'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = r"""      missing|broken)
        if printf '%s\n' "$declared" | grep -qxF -- "$name"; then
          if [ "$kind" = missing ]; then
            team_err "install: source check failed: missing declared skill $name ($detail)"
          else
            team_err "install: source check failed: invalid declared skill $name ($detail)"
          fi
          bad=1
        fi ;;
"""
if old not in s:
    print("夹具没生效：找不到 P577 missing/broken 检查块"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, '      missing|broken) : ;;\n', 1))
PYGSMISS
  [ "$?" -eq 0 ] || fail_setup "P577 missing/broken 翻转夹具没生效"
  require_step "⑯a/b 改坏落到 missing/broken 分支" grep -qF 'missing|broken) : ;;' "$fm_base/skills/teamsmith/scripts/lib/cmd-init.sh"
  fm="$tmp/f-gs-missing-open"; require_step "⑯a 缺 handover 坏副本复制" cp -a "$fm_base" "$fm"
  require_step "⑯a 缺 handover 页面" rm -rf "$fm/skills/handover"
  require_step "⑯a 坏副本 CLI 可执行" test -x "$fm/skills/teamsmith/scripts/team"
  require_breaks_match "⑯a 翻转：拆掉 missing 拒绝 → 缺 handover 也被链接" \
    "invalid source accepted" gs_chk_refuse_source "$fm" "missing declared skill handover"
  ctl="$tmp/f-gs-misnamed-ctl"; require_step "⑯b 对照树复制" scratch_tree "$ctl"
  require_step "⑯b 对照复制页面" cp "$ctl/skills/handover/SKILL.md" "$ctl/skills/teamsmith-worker/SKILL.md"
  require_step "⑯b 对照 CLI 可执行" test -x "$ctl/skills/teamsmith/scripts/team"
  require_holds "⑯b 对照：真实树拒绝名实不符的 teamsmith-worker" gs_chk_refuse_source "$ctl" "invalid declared skill teamsmith-worker"
  fm="$tmp/f-gs-broken-open"; require_step "⑯b 名实不符坏副本复制" cp -a "$fm_base" "$fm"
  require_step "⑯b 名实不符复制页面" cp "$fm/skills/handover/SKILL.md" "$fm/skills/teamsmith-worker/SKILL.md"
  require_step "⑯b 坏副本 CLI 可执行" test -x "$fm/skills/teamsmith/scripts/team"
  require_breaks_match "⑯b 翻转：拆掉 broken 拒绝 → 名实不符的源也被链接" \
    "invalid source accepted" gs_chk_refuse_source "$fm" "invalid declared skill teamsmith-worker"
  # ⑯c redirected declared handover 目录：真实树拒绝；拆掉目录+页面两处物理来源比对后链接成功
  ctl="$tmp/f-gs-redirect-ctl"; require_step "⑯c 对照树复制" scratch_tree "$ctl"
  require_step "⑯c 对照移走 handover" mv "$ctl/skills/handover" "$ctl/handover-elsewhere"
  require_step "⑯c 对照建目录链接" ln -s "$ctl/handover-elsewhere" "$ctl/skills/handover"
  require_step "⑯c 对照 CLI 可执行" test -x "$ctl/skills/teamsmith/scripts/team"
  require_holds "⑯c 对照：真实树拒绝 redirected handover 目录" gs_chk_refuse_source "$ctl" "declared skill handover" "directory resolves to"
  fm="$tmp/f-gs-redirect-open"; require_step "⑯c 坏副本复制" scratch_tree "$fm"
  require_step "⑯c 移走 handover" mv "$fm/skills/handover" "$fm/handover-elsewhere"
  require_step "⑯c 建目录链接" ln -s "$fm/handover-elsewhere" "$fm/skills/handover"
  python3 - "$fm/skills/teamsmith/scripts/lib/cmd-init.sh" <<'PYGSREDIR'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old_dir = '          elif [ "$actual" != "$src/$name" ]; then\n'
old_page = '          elif [ "$actual" != "$src/$name/SKILL.md" ]; then\n'
for old in (old_dir, old_page):
    if old not in s:
        print("夹具没生效：找不到 P577 redirected 目录/页面比对"); sys.exit(1)
    s = s.replace(old, '          elif false; then\n', 1)
open(p, "w", encoding="utf-8").write(s)
PYGSREDIR
  [ "$?" -eq 0 ] || fail_setup "P577 redirected 目录翻转夹具没生效"
  require_step "⑯c 改坏落到目录与页面比对" bash -c 'test "$(grep -c "elif false; then" "$1")" = 2' _ "$fm/skills/teamsmith/scripts/lib/cmd-init.sh"
  require_step "⑯c 坏副本 CLI 可执行" test -x "$fm/skills/teamsmith/scripts/team"
  require_breaks_match "⑯c 翻转：拆掉 redirected 目录与页面比对 → handover 目录指向别处也照链" \
    "invalid source accepted" gs_chk_refuse_source "$fm" "declared skill handover" "directory resolves to"
  # ⑯c2 SKILL.md 文件误链到完整 B：真实树拒绝；只拆掉页面来源比对后链接成功
  ctl="$tmp/f-gs-redirect-file-ctl"; require_step "⑯c2 对照树复制" scratch_tree "$ctl"
  require_step "⑯c2 对照建暂存页" mkdir -p "$ctl/redirected-page"
  require_step "⑯c2 对照复制页面" cp "$ctl/skills/handover/SKILL.md" "$ctl/redirected-page/SKILL.md"
  require_step "⑯c2 对照删原页" rm -f "$ctl/skills/handover/SKILL.md"
  require_step "⑯c2 对照建页面链接" ln -s "$ctl/redirected-page/SKILL.md" "$ctl/skills/handover/SKILL.md"
  require_step "⑯c2 对照 CLI 可执行" test -x "$ctl/skills/teamsmith/scripts/team"
  require_holds "⑯c2 对照：真实树拒绝 SKILL.md 误链（目录本身未动）" gs_chk_refuse_source "$ctl" "declared skill handover" "page resolves to"
  fm="$tmp/f-gs-redirect-file-open"; require_step "⑯c2 坏副本复制" scratch_tree "$fm"
  require_step "⑯c2 建暂存页" mkdir -p "$fm/redirected-page"
  require_step "⑯c2 复制页面" cp "$fm/skills/handover/SKILL.md" "$fm/redirected-page/SKILL.md"
  require_step "⑯c2 删原页" rm -f "$fm/skills/handover/SKILL.md"
  require_step "⑯c2 建页面链接" ln -s "$fm/redirected-page/SKILL.md" "$fm/skills/handover/SKILL.md"
  python3 - "$fm/skills/teamsmith/scripts/lib/cmd-init.sh" <<'PYGSREDIRFILE'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old_page = '          elif [ "$actual" != "$src/$name/SKILL.md" ]; then\n'
if old_page not in s:
    print("夹具没生效：找不到 P577 redirected 页面文件比对"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old_page, '          elif false; then\n', 1))
PYGSREDIRFILE
  [ "$?" -eq 0 ] || fail_setup "P577 redirected 文件翻转夹具没生效"
  require_step "⑯c2 改坏落到页面比对" grep -qF 'elif false; then' "$fm/skills/teamsmith/scripts/lib/cmd-init.sh"
  require_step "⑯c2 坏副本 CLI 可执行" test -x "$fm/skills/teamsmith/scripts/team"
  require_breaks_match "⑯c2 翻转：拆掉 SKILL.md 来源比对 → 页面文件误链也照链" \
    "invalid source accepted" gs_chk_refuse_source "$fm" "declared skill handover" "page resolves to"
  # ⑯d 既有外源软链：真实树拒绝；改成 rm+ln 覆盖后冲突判据红
  fm="$tmp/f-gs-conflict-link-open"; require_step "⑯d 坏副本复制" scratch_tree "$fm"
  require_step "⑯d 坏副本 CLI 可执行" test -x "$fm/skills/teamsmith/scripts/team"
  python3 - "$fm/skills/teamsmith/scripts/lib/cmd-init.sh" <<'PYGSLINK'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = """    if [ -z "$dest_real" ]; then
      team_err "install: conflict at $dest: broken link -> ${dest_link:-<unknown>}; intended source $src; nothing changed"
    else
      team_err "install: conflict at $dest: link -> $dest_real; intended source $src; nothing changed"
    fi
    return 1
"""
new = """    rm -f "$dest"
    ln -sT -- "$src" "$dest"
    return 0
"""
if old not in s:
    print("夹具没生效：找不到 P577 软链冲突块"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PYGSLINK
  [ "$?" -eq 0 ] || fail_setup "P577 软链冲突翻转夹具没生效"
  require_step "⑯d 改坏落到软链冲突块" bash -c '! grep -qF "conflict at \$dest: link ->" "$1" && grep -qF "rm -f \"\$dest\"" "$1"' _ "$fm/skills/teamsmith/scripts/lib/cmd-init.sh"
  require_breaks_match "⑯d 翻转：外源软链改成 rm+ln 覆盖 → 冲突判据红" \
    "foreign conflict unexpectedly rc=0" gs_chk_conflict "$fm" foreign
  # ⑯e file/dir 既有占用：真实树拒绝；改成 rm -rf 后冲突判据红
  fm="$tmp/f-gs-conflict-entry-open"; require_step "⑯e 坏副本复制" scratch_tree "$fm"
  require_step "⑯e 坏副本 CLI 可执行" test -x "$fm/skills/teamsmith/scripts/team"
  python3 - "$fm/skills/teamsmith/scripts/lib/cmd-init.sh" <<'PYGSENTRY'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = """  if [ -e "$dest" ]; then
    if [ -d "$dest" ]; then
      team_err "install: conflict at $dest: directory exists; intended source $src; nothing changed"
    elif [ -f "$dest" ]; then
      team_err "install: conflict at $dest: ordinary file exists; intended source $src; nothing changed"
    else
      team_err "install: conflict at $dest: an existing entry is not a link; intended source $src; nothing changed"
    fi
    return 1
  fi
"""
new = """  if [ -e "$dest" ]; then
    rm -rf "$dest"
  fi
"""
if old not in s:
    print("夹具没生效：找不到 P577 既有占用冲突块"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PYGSENTRY
  [ "$?" -eq 0 ] || fail_setup "P577 既有占用冲突翻转夹具没生效"
  require_step "⑯e 改坏落到既有占用冲突块" bash -c '! grep -qF "directory exists; intended source" "$1" && grep -qF "rm -rf \"\$dest\"" "$1"' _ "$fm/skills/teamsmith/scripts/lib/cmd-init.sh"
  require_breaks_match "⑯e 翻转：file/dir 占用改成 rm -rf 覆盖 → 冲突判据红" \
    "dir conflict unexpectedly rc=0" gs_chk_conflict "$fm" dir
  # ⑯f 既有同源链接：真实树 skip；把同源判定反转后 skip 判据红
  fm="$tmp/f-gs-existing-open"; require_step "⑯f 坏副本复制" scratch_tree "$fm"
  require_step "⑯f 坏副本 CLI 可执行" test -x "$fm/skills/teamsmith/scripts/team"
  python3 - "$fm/skills/teamsmith/scripts/lib/cmd-init.sh" <<'PYGSEXIST'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = '    if [ -n "$dest_real" ] && [ "$dest_real" = "$src_real" ]; then\n'
new = '    if [ -n "$dest_real" ] && [ "$dest_real" != "$src_real" ]; then\n'
if old not in s:
    print("夹具没生效：找不到 P577 同源链接判定"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PYGSEXIST
  [ "$?" -eq 0 ] || fail_setup "P577 既有链接翻转夹具没生效"
  require_step "⑯f 改坏落到同源判定" grep -qF '[ "$dest_real" != "$src_real" ]' "$fm/skills/teamsmith/scripts/lib/cmd-init.sh"
  require_breaks_match "⑯f 翻转：同源链接判定反转 → 既有同源链接不再 skip" \
    "existing exact link refused at target/intended source" gs_chk_existing_link "$fm"
  # ⑯g 旧直接入口保留：真实树不动旧条目；注入 rm -rf 旧 teamsmith 后判据红
  require_holds "⑯g 对照：真实树保留旧直接入口与无关条目" gs_chk_old_entries "$tree"
  fm="$tmp/f-gs-old-open"; require_step "⑯g 坏副本复制" scratch_tree "$fm"
  require_step "⑯g 坏副本 CLI 可执行" test -x "$fm/skills/teamsmith/scripts/team"
  python3 - "$fm/skills/teamsmith/scripts/lib/cmd-init.sh" <<'PYGSOLD'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = '  if ! mkdir -p "$parent"; then\n'
new = '  rm -rf "$home/.agents/skills/teamsmith"\n  if ! mkdir -p "$parent"; then\n'
if old not in s:
    print("夹具没生效：找不到 P577 父目录创建行"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PYGSOLD
  [ "$?" -eq 0 ] || fail_setup "P577 旧入口翻转夹具没生效"
  require_step "⑯g 改坏落到父目录创建前" grep -qF 'rm -rf "$home/.agents/skills/teamsmith"' "$fm/skills/teamsmith/scripts/lib/cmd-init.sh"
  require_breaks_match "⑯g 翻转：安装前 rm -rf 旧直接入口 → 保留判据红" \
    "old direct link changed" gs_chk_old_entries "$fm"
  # ⑯h 创建前障碍：真实树用 -T 失败且无嵌套写；去掉 -T 的副本产生嵌套写/误报成功 → 判据红；恢复后两臂再验
  require_holds "⑯h 对照：真实树创建前目录障碍由真实 ln 拒绝且移开后重试成功" gs_chk_late_obstacle "$tree" dir
  require_holds "⑯h 对照：真实树创建前目录链接障碍由真实 ln 拒绝且移开后重试成功" gs_chk_late_obstacle "$tree" dirlink
  fm="$tmp/f-gs-late-open"; require_step "⑯h 坏副本复制" scratch_tree "$fm"
  require_step "⑯h 坏副本 CLI 可执行" test -x "$fm/skills/teamsmith/scripts/team"
  python3 - "$fm/skills/teamsmith/scripts/lib/cmd-init.sh" <<'PYGSLATE'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
old = '    if ln -sT -- "$src" "$dest"; then\n'
new = '    if ln -s -- "$src" "$dest"; then\n'
if old not in s:
    print("夹具没生效：找不到 P577 精确建链行"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PYGSLATE
  [ "$?" -eq 0 ] || fail_setup "P577 精确建链翻转夹具没生效"
  require_step "⑯h 改坏落到精确建链行" grep -qF 'if ln -s -- "$src" "$dest"; then' "$fm/skills/teamsmith/scripts/lib/cmd-init.sh"
  require_breaks_match "⑯h 翻转：去掉 -T 后目录障碍被嵌套写入/误报成功" \
    "late dir obstacle: install reported success" gs_chk_late_obstacle "$fm" dir
  require_breaks_match "⑯h 翻转：去掉 -T 后目录链接障碍被写入 B/误报成功" \
    "late dirlink obstacle: install reported success" gs_chk_late_obstacle "$fm" dirlink
  python3 - "$fm/skills/teamsmith/scripts/lib/cmd-init.sh" <<'PYGSLATERESTORE'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
old = '    if ln -s -- "$src" "$dest"; then\n'
new = '    if ln -sT -- "$src" "$dest"; then\n'
if old not in s:
    print("夹具没生效：找不到 P577 去掉 -T 的副本行"); sys.exit(1)
open(p, "w", encoding="utf-8").write(s.replace(old, new, 1))
PYGSLATERESTORE
  [ "$?" -eq 0 ] || fail_setup "P577 精确建链恢复夹具没生效"
  require_step "⑯h 恢复落到精确建链行" grep -qF 'if ln -sT -- "$src" "$dest"; then' "$fm/skills/teamsmith/scripts/lib/cmd-init.sh"
  require_holds "⑯h 恢复：把 -T 恢复后目录障碍重新通过" gs_chk_late_obstacle "$fm" dir
  require_holds "⑯h 恢复：把 -T 恢复后目录链接障碍重新通过" gs_chk_late_obstacle "$fm" dirlink
  # ⑥ 真实树没被夹具动过：git status 指纹前后一致
  porcelain_after="$(cd "$tree" && git status --porcelain | sha256sum)"
  assert_eq "⑥ 夹具没碰真实树（git status 指纹不变）" "$porcelain_after" "$porcelain_before"
fi

# ---------------------------------------------------------------- 结果
# 判「夹具自己的痕迹」而不是「文件有没有被任何进程写过」：活着的项目里收件箱一直在长。
assert_eq "反向守卫（M7.2）：真实仓库收件箱里没有本轮夹具路径的痕迹" \
  "$(inbox_fixture_leaks "$tree" "$tmp")" "0"
printf '\n\033[1m== 结果 ==\033[0m  ✓ %d  ✗ %d  SKIP %d\n' "$PASS" "$FAIL" "$SKIP"
[ "$FAIL" -eq 0 ] && exit 0
exit 1
