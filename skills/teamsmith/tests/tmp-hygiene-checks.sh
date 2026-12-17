#!/usr/bin/env bash
# tmp-hygiene-checks.sh — 同版本维护源码里的检查与显式整机 tmux 动作。
# 目录清点、归属证明、占用证明与回收实现仍只在 tmp-hygiene.sh；本文件不复制第二套 sweep。

set -uo pipefail
HY_CHECKS_SELF_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP_HYGIENE_LIBRARY_ONLY=1
# shellcheck source=tmp-hygiene.sh
. "$HY_CHECKS_SELF_DIR/tmp-hygiene.sh" || {
  printf 'tmp-hygiene-checks: 运行入口加载失败：%s\n' "$HY_CHECKS_SELF_DIR/tmp-hygiene.sh" >&2
  exit 3
}

PASS=0; FAIL=0
ok()  { printf '  \033[32m✓\033[0m %s\n' "$1"; PASS=$((PASS + 1)); }
bad() { printf '  \033[31m✗\033[0m %s\n' "$1"; FAIL=$((FAIL + 1)); }

_usage() {
  cat <<'EOF'
用法：bash tests/tmp-hygiene-checks.sh [--root DIR] [--config FILE] <verb> [选项]
  --status                 同一运行入口的只读清单
  --sweep [--dry-run] [--age N] [--tmux-sockets]
                           同一运行入口的回收；整机 tmux 动作必须显式给 --tmux-sockets
  --lint [--dir D]         临时根模板静态检查
  --docs-check [--dir D]   文档面一致性检查
  --self-test [--break=…]  维护自检（私有源副本的故障注回）
EOF
}

# 普通包没有本文件；私有自检还必须证明 socket 与 server 样本都来自本次目录。
_hy_maintenance_tmux_preflight() {
  if [ "${HY_TEST_PRIVATE:-0}" = "1" ]; then
    [ -n "${HY_TEST_D:-}" ] && [ "$(_tmux_socket_dir)" = "$HY_TEST_D/tmux-sock" ] || {
      printf 'tmp-hygiene-checks: 私有 socket 目录加载失败，拒绝任何实际动作。\n' >&2
      return 3
    }
    if [ "${1:-0}" = "1" ] || [ "${HY_TEST_FORCE_TMUX:-0}" = "1" ]; then
      [ -f "$HY_TEST_D/fake-servers" ] \
        && [[ "$(declare -f _tmux_orphan_servers)" == *'HY_TEST_D/fake-servers'* ]] || {
        printf 'tmp-hygiene-checks: 私有 server 样本加载失败，拒绝任何实际动作。\n' >&2
        return 3
      }
    fi
  fi
  return 0
}

# 由 cmd_sweep 的动态作用域提供 touch_tmux / t_orph / t_stale / t_done。
_hy_maintenance_tmux_sweep() {
  # ── tmux 清理：只在显式开关（或红侧）下、且在全部判定之后执行 ──
  if [ "$touch_tmux" = 1 ] && [ "$t_would" -gt 0 ]; then
    for ((i = 0; i < ${#t_orph[@]}; i++)); do
      _pid="${t_orph[$i]%%$'\t'*}"
      if kill -TERM "$_pid" 2>/dev/null; then
        printf '  已 TERM 孤儿 server pid=%s（%s）\n' "$_pid" "${t_orph[$i]#*$'\t'}"; t_done=$((t_done + 1))
      else
        printf '  \033[31mTERM 失败\033[0m pid=%s\n' "$_pid"
      fi
    done
    for _s in "${t_stale[@]}"; do
      if rm -f -- "$_s" 2>/dev/null; then
        printf '  已删陈旧 socket %s\n' "$_s"; t_done=$((t_done + 1))
      else
        printf '  \033[31m删除失败\033[0m %s\n' "$_s"
      fi
    done
  fi
}

# ---------------------------------------------------------------- --lint
# P287 的规则（作用域 = 整棵 skill 树：夹具 **与** 产品自己的临时模板；跳过扫描器自己的源码与嵌套根
# `$TMP/…`）：
#   * 直接落在解析后临时根（`${TMPDIR:-/tmp}`）上的每一个 `mktemp` 模板：要么点开头（台账 / pid /
#     诊断），要么带本项目的 ns（`<slug>-<hash8>`）；
#   * `mktemp -d` 的**根**还必须在 owned 家族里（`teamsmith-<kind>-<ns>.XXXXXX`）；
#   * 写死一个别的绝对目录（不是解析后的临时根）或相对模板 → finding。
# finding 仍是 `<file>:<line>`、退出码 1。裸 `mktemp`（没有模板参数）没有模板可判 —— 静态闸不猜。
_lint_first_arg() { # <“mktemp” 之后的文本> → 第一个参数（保留引号）；空 = 没有模板
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"        # 去前导空白
  # 选项：本树的 mktemp 只用 -d（其余形状按「没有模板」处理，不猜）
  case "$s" in -d) printf '\n'; return 0 ;; esac
  case "$s" in -d*) s="${s#-d}"; s="${s#"${s%%[![:space:]]*}"}" ;; esac
  s="${s#"${s%%[![:space:]]*}"}"
  [ -n "$s" ] || { printf '\n'; return 0; }
  local q="${s:0:1}" out="" i ch
  if [ "$q" = '"' ] || [ "$q" = "'" ]; then
    s="${s:1}"
    i=0
    while [ "$i" -lt "${#s}" ]; do
      ch="${s:$i:1}"
      [ "$ch" = "$q" ] && break
      out="$out$ch"; i=$((i + 1))
    done
    printf '%s\n' "$out"
    return 0
  fi
  i=0
  while [ "$i" -lt "${#s}" ]; do
    ch="${s:$i:1}"
    case "$ch" in
      ' '|'	'|')'|';'|'|'|'&'|'>'|'<'|'"'|"'") break ;;
    esac
    out="$out$ch"; i=$((i + 1))
  done
  printf '%s\n' "$out"
}
# P309 · 第二条规则：**任何自己算临时根的地方都是 finding**（`${TMPDIR:-/tmp}`、`${TMPDIR}`、JS 侧的同类
# 回落、写死 `/tmp/…` 的 mktemp 模板）。理由：两处各算 = 两个答案 = 清扫器与门禁对不上基准。
# 豁免只有两处：
#   ① 解析器自己的定义（`scripts/lib/common.sh` 里 team_tmp_root* —— 它的行里没有这两个 token）；
#   ② 冻结的门禁锁发布路径（P287：`${TMPDIR:-/tmp}/teamsmith-smoke.lock` **不许搬**，搬走会在升级窗口里
#      新开一条静默并发窗口；它留在 gate-lock.sh 的那一行，别处只调 gate_lock_default_path）。
_lint_self_computed() { # <file> <line> <logical line> → 0 = finding（已打印）/ 1 = ok
  local f="$1" ln="$2" line="$3" tok=""
  # 冻结的锁发布路径：门禁锁（P287）与项目锁（P309 同一条纪律，跨版本串行）。
  case "$line" in
    *teamsmith-lock-*|*teamsmith-smoke.lock*|*teamsmith-perf.lock*) return 1 ;;
  esac
  # 解析器自己（含 tmp_root_socket_dir 的「放不下就退平台默认」那一步）：唯一实现，别处只能调它。
  case "$f" in
    */scripts/lib/common.sh|*/tests/lib/tmp-root.sh) return 1 ;;
    */tests/tmp-hygiene.sh)
      # 唯一例外是状态面明确选择「上一个默认基准」；它不是当前根的第二个解析器。
      case "$line" in *'legacy_base="${TMPDIR:-/tmp}"'*) return 1 ;; esac ;;
  esac
  case "$line" in
    *'${TMPDIR:-/tmp}'*) tok='${TMPDIR:-/tmp}' ;;
    *'${TMPDIR}'*)       tok='${TMPDIR}' ;;
    *'process.env.TMPDIR'*) tok='process.env.TMPDIR' ;;
    *'tmpdir()'*)        tok='tmpdir()' ;;
    *) return 1 ;;
  esac
  printf '%s:%s: 自己算临时根（%s）—— 必须调唯一的解析器 team_tmp_root（TMPDIR → TEAM_TMP_ROOT → 平台默认）\n' \
    "$f" "$ln" "$tok"
  return 0
}

# P309 · 第三条规则：夹具里的 tmux socket 目录要留得下 AF_UNIX 的 107 字节。临时根搬到
# `/var/tmp/teamsmith-<ns>` 之后，凡是把 `TMUX_TMPDIR` 挂在 `$TMP` 下的夹具都长了 ~20 字节：
# `$TMP/m36/priv-tmpdir/tmux-<uid>/default` 从 83 涨到 113，私有 server 直接绑不上（31c 就是这样红的）。
# 这里按最长 uid（10 位）与本次的实际运行根名算，超了就点名（真跑起来才发现的坑，静态就拦掉）。
_lint_socket_room() { # <file> <line> <logical> → 0 = finding（已打印）/ 1 = ok
  local f="$1" ln="$2" line="$3" frag base worst
  case "$line" in
    *'TMUX_TMPDIR="$TMP'*) frag="${line#*TMUX_TMPDIR=\"\$TMP}"; frag="${frag%%\"*}" ;;
    *) return 1 ;;
  esac
  base="$(team_tmp_root)/teamsmith-smoke-$(_hy_ns).XXXXXX"
  worst=$(( ${#base} + ${#frag} + 18 ))
  [ "$worst" -le 107 ] && return 1
  printf '%s:%s: tmux socket 目录太长（最长 %s 字节 > AF_UNIX 上限 107）—— 夹具的 socket 端点别挂在临时根下，放到本轮私有 tmux 基址（SMOKE_TMUX_TMPDIR）下\n' \
    "$f" "$ln" "$worst"
  return 0
}

_lint_judge() { # <file> <line> <template> <is_root> → 0 合规 / 1 finding（打印到 stdout）
  local f="$1" ln="$2" t="$3" is_root="$4" u first ns
  if [ -z "$t" ]; then
    if [ "$is_root" = "1" ]; then
      printf '%s:%s: 无模板（裸 mktemp -d 的名字不在 owned 家族、也没有本项目的 ns）\n' "$f" "$ln"; return 1
    fi
    return 0                          # 裸 mktemp（文件）：没有模板，静态闸不猜
  fi
  u="$t"
  case "$u" in \"*\") u="${u#\"}"; u="${u%\"}" ;; \'*\') u="${u#\'}"; u="${u%\'}" ;; esac
  case "$u" in
    /*)
      printf '%s:%s: 写死绝对路径（%s）—— 必须建在 ${TMPDIR:-/tmp} 下\n' "$f" "$ln" "$u"; return 1 ;;
    '$(team_tmp_root)/'*) first="${u#'$(team_tmp_root)/'}"; first="${first%%/*}" ;;
    '$(tmp_root_base)/'*) first="${u#'$(tmp_root_base)/'}"; first="${first%%/*}" ;;
    '${TMPDIR:-/tmp}/'*) first="${u#'${TMPDIR:-/tmp}/'}"; first="${first%%/*}" ;;
    '$TMPDIR/'*)         first="${u#'$TMPDIR/'}"; first="${first%%/*}" ;;
    ''|'$'*|'${'*)
      return 0 ;;                     # 变量模板（嵌套根 / 变量前缀）：静态判不了，豁免
    *)
      printf '%s:%s: 相对/非临时根的模板（%s）\n' "$f" "$ln" "$u"; return 1 ;;
  esac
  # first = 直接落在解析后临时根上的那一段名字模板
  case "$first" in
    .*) return 0 ;;                   # 点开头：天然不是别人的前缀 glob 的猎物
  esac
  case "$first" in
    teamsmith-*|review-*) ;;
    *) printf '%s:%s: 名字不在 owned 家族（%s）—— 必须是 teamsmith-<kind>-<ns>.XXXXXX，或点开头\n' \
         "$f" "$ln" "$u"; return 1 ;;
  esac
  case "$first" in
    *'$'*) return 0 ;;                # 参数化名字：ns 由运行时的展开给（模板里写着变量）
  esac
  ns="$(_hy_ns)"
  case "$first" in *"$ns"*) return 0 ;; esac
  if [ "$is_root" = "1" ]; then
    printf '%s:%s: 根模板没有带本项目的命名空间（%s）—— 必须是 teamsmith-<kind>-<ns>.XXXXXX\n' \
      "$f" "$ln" "$u"
  else
    printf '%s:%s: 每运行模板既不是点开头、也没有本项目的命名空间（%s）\n' "$f" "$ln" "$u"
  fi
  return 1
}
# ---------------------------------------------------------------- --docs-check
# P314 · 文档面一致性（change: tmp-root-on-disk）。默认根从 `${TMPDIR:-/tmp}` 搬到**磁盘**上的
# `/var/tmp/teamsmith-<ns>`，解析来源（`source=`）成了必须写出来的事实。文档里若还在教老行为，
# 下一个照着文档操作的人就会被引回内存盘。这里只用**稳定 token**（路径形状 / 键名 / 单位），不锚整句：
# 措辞可以改，事实不能退回去。
#   must    : 这棵树里必须出现的 token（漏了 = 文档没跟着改）
#   mustnot : 老行为的指纹（出现 = 残留）
# `${TMPDIR:-/tmp}` 在 protocol.md 里**有**合法位置（冻结的门禁锁发布路径与危险 glob 的反例），
# 所以只在 troubleshooting.md / config.md 里当作残留；protocol.md 只按旧根名判。
# 这两个文档也仍允许冻结的套件锁发布路径字面量（旧写者兼容），但不允许把它当默认临时根。
# 其余写法都报，不按文件或行号豁免。
_DOC_RULES=(
  'references/troubleshooting.md|must|var/tmp/teamsmith-|默认根在磁盘上（不再是内存盘）'
  'references/troubleshooting.md|must|source=|解析来源必须写出来（谁怎么解析的）'
  'references/troubleshooting.md|must|TEAM_TMP_ROOT=/tmp|回滚口令要写清'
  'references/troubleshooting.md|mustnot|15 GB tmpfs|旧读数（tmpfs 大小）已不是现在的默认根'
  'references/troubleshooting.md|mustnot|${TMPDIR:-/tmp}|旧基准写法（默认根不再是它）'
  'references/troubleshooting.md|mustnot|teamsmith-<kind>.XXXXXX|旧根名（P287 之后带 -<ns>）'
  'references/migration.md|must|TEAM_TMP_ROOT|升级与回滚的入口要写清'
  'references/migration.md|must|var/tmp/teamsmith-|新默认根'
  'references/config.md|must|var/tmp/teamsmith-|新默认根'
  'references/config.md|mustnot|${TMPDIR:-/tmp}|旧基准写法（默认根不再是它）'
  'references/protocol.md|must|var/tmp/teamsmith-|新默认根'
  'references/protocol.md|mustnot|teamsmith-<kind>.XXXXXX|旧根名（P287 之后带 -<ns>）'
)
cmd_docs_check() {
  local root="$SKILL_DIR" rule f mode tok why path line hit text n=0 rc=0 seen=" "
  local frozen_lock_path='${TMPDIR:-/tmp}/teamsmith-smoke.lock'
  while [ $# -gt 0 ]; do
    case "$1" in
      --dir) root="${2:?--dir 需要目录}"; shift 2 ;;
      --dir=*) root="${1#*=}"; shift ;;
      *) printf 'tmp-hygiene: --docs-check 不认识的参数 [%s]\n' "$1" >&2; return 2 ;;
    esac
  done
  for rule in "${_DOC_RULES[@]}"; do
    IFS='|' read -r f mode tok why <<<"$rule"
    path="$root/$f"
    n=$((n + 1))
    case "$seen" in *" $f "*) ;; *) seen="$seen$f " ;; esac
    if [ ! -f "$path" ]; then
      printf '\033[31m✗\033[0m %s：文件不在（%s 缺它）\n' "$f" "$root"
      rc=1; continue
    fi
    case "$mode" in
      must)
        LC_ALL=C grep -qF -- "$tok" "$path" 2>/dev/null && continue
        printf '\033[31m✗\033[0m %s：缺 token [%s] —— %s\n' "$f" "$tok" "$why"
        rc=1 ;;
      mustnot)
        while IFS= read -r hit; do
          [ -n "$hit" ] || continue
          line="${hit%%:*}"; text="${hit#*:}"
          if [ "$tok" = '${TMPDIR:-/tmp}' ]; then
            # 只掩掉冻结的锁发布路径本身；同行是否还有别的旧默认根写法仍继续判。
            text="${text//"$frozen_lock_path"/}"
            case "$text" in *"$tok"*) ;; *) continue ;; esac
          fi
          printf '\033[31m✗\033[0m %s:%s：残留 token [%s] —— %s\n' "$f" "$line" "$tok" "$why"
          rc=1
        done < <(LC_ALL=C grep -nF -- "$tok" "$path" 2>/dev/null)
        ;;
    esac
  done
  local nf; nf="$(printf '%s' "$seen" | wc -w | tr -d ' ')"
  if [ "$rc" -eq 0 ]; then
    printf '  \033[32m✓\033[0m 文档面与解析后的临时根一致（%s 个文件 · %s 条规则）\n' "$nf" "$n"
  else
    printf '\033[31m文档面不一致（%s 个文件 · %s 条规则）\033[0m\n' "$nf" "$n"
  fi
  return "$rc"
}

cmd_lint() {
  local dir="$SKILL_DIR"                # P287：默认扫整棵 skill 树（夹具 + 产品自己的临时模板）
  while [ $# -gt 0 ]; do
    case "$1" in
      --dir) dir="${2:-$dir}"; shift ;;
      --dir=*) dir="${1#--dir=}" ;;
    esac
    shift
  done
  local checked=0 findings=0 f ln logical rest tmpl is_root
  local literal_for='^[[:blank:]]*for[[:blank:]]+[a-zA-Z_][a-zA-Z0-9_]*[[:blank:]]+in([[:blank:]]+[a-zA-Z0-9_./+-]+)+[[:blank:]]*(;|$)'
  local self_file="$SELF_DIR/$(basename "${BASH_SOURCE[0]}")"
  while IFS= read -r f; do
    # 扫描器自己的源码里有 `mktemp` 的**文字**（注释/格式串/自检夹具）—— 它不是产品面，跳过
    # （`-ef`：同一个文件的相对/绝对路径都要认出来）
    [ "$f" -ef "$self_file" ] && continue
    while IFS=$'\t' read -r ln logical; do
      # 整行注释里的 `mktemp` 是文字，不是模板
      case "${logical#"${logical%%[![:space:]]*}"}" in '#'*) continue ;; esac
      # P309 · 第二、三条规则先判（自己算根 / socket 目录太长）；命中了就不再按模板判同一条行
      if _lint_self_computed "$f" "$ln" "$logical"; then findings=$((findings + 1)); continue; fi
      if _lint_socket_room "$f" "$ln" "$logical"; then findings=$((findings + 1)); continue; fi
      case "$logical" in *mktemp*) ;; *) continue ;; esac
      rest="$logical"
      # 只移除行首的 for 裸字面量表头；分号后的命令、含命令替换的表头仍照常扫描。
      if [[ "$rest" =~ $literal_for ]]; then
        rest="${rest:${#BASH_REMATCH[0]}}"
      fi
      while :; do
        case "$rest" in *mktemp*) ;; *) break ;; esac
        rest="${rest#*mktemp}"
        # 函数定义 `mktemp() { … }`（task-model-routing.sh 的桩）不是一次调用
        case "${rest#"${rest%%[![:space:]]*}"}" in '('*) continue ;; esac
        is_root=0
        case "${rest#"${rest%%[![:space:]]*}"}" in -d*) is_root=1 ;; esac
        tmpl="$(_lint_first_arg "$rest")"
        checked=$((checked + 1))
        _lint_judge "$f" "$ln" "$tmpl" "$is_root" || findings=$((findings + 1))
      done
    done < <(awk '{
        buf = buf $0; if (start==0) start=NR
        if (buf ~ /\\$/) { sub(/\\$/, "", buf); buf = buf " "; next }
        if (buf != "") print start "\t" buf
        buf=""; start=0
      } END { if (buf != "") print start "\t" buf }' "$f")
  done < <(find "$dir" -type f -name '*.sh' 2>/dev/null | sort)
  # P309 · JS 侧：产品面板源码里“自己算临时根”的同类回落（`process.env.TMPDIR` / 无参 `tmpdir()`）。
  # 范围 = `scripts/panel/src/**`（产品面；测试夹具的 JS 临时目录从 shell 继承 TMPDIR，不是第二份解析）。
  local jsf jsln jstext
  while IFS= read -r jsf; do
    [ -n "$jsf" ] || continue
    jsln=0
    while IFS= read -r jstext; do
      jsln=$((jsln + 1))
      case "${jstext#"${jstext%%[![:space:]]*}"}" in '#'*|'//'*|'*'*) continue ;; esac
      checked=$((checked + 1))
      if _lint_self_computed "$jsf" "$jsln" "$jstext"; then findings=$((findings + 1)); fi
    done < "$jsf"
  done < <(find "$dir/scripts/panel/src" -type f -name '*.ts' 2>/dev/null | sort)
  printf '\n检查了 %s 个 mktemp 模板与面板源码行（%s；规则：点开头或带 ns「%s」，根还要在 owned 家族里；' \
    "$checked" "$dir" "$(_hy_ns)"
  printf '自己算临时根 = finding，豁免只有解析器定义与冻结的锁发布路径）\n'
  if [ "$findings" -gt 0 ]; then
    printf '\033[31m%s 个 finding\033[0m\n' "$findings"
    return 1
  fi
  printf '\033[32mowned 家族 / TMPDIR / 命名空间口径全部合规\033[0m\n'
  return 0
}

# ================================================================ 自检
_hy_selftest() {
  local break_stage="" a
  for a in "$@"; do
    case "$a" in
      --break=*) break_stage="${a#--break=}" ;;
      -h|--help) printf '用法：bash %s --self-test [--break=<stage>]\n' "${BASH_SOURCE[0]}"; return 0 ;;
      *) printf 'tmp-hygiene: 不认识的自检参数 [%s]\n' "$a" >&2; return 2 ;;
    esac
  done
  case "$break_stage" in
    ''|occupied|orphan|unknown|foreign|lock|worktree|record|lint|reviewproof|ledgerrepo|blockskip|tmuxtouch|\
    held|heldpath|inline-root|fixed-floor|missing-root) ;;
    *) printf 'tmp-hygiene: 不认识的 break 阶段 [%s]\n' "$break_stage" >&2; return 2 ;;
  esac
  # 每个子进程都从私有源码副本运行；故障只注回该副本，不给运行文件留测试开关。
  _hy() ( # <flip> <args…>：子 shell 内失败即停；命令替换多次调用也不会复用目录
    set -e
    local _f="$1"; shift
    local root="${HY_TEST_REPO:-$MAIN_ROOT}" mut prelude
    mut="$(mktemp -d "$D/hy-private.XXXXXX")"
    mkdir -p "$mut/tests"
    ln -s "$SKILL_DIR/scripts" "$mut/scripts"
    ln -s "$SKILL_DIR/references" "$mut/references"
    ln -s "$SELF_DIR/lib" "$mut/tests/lib"
    cp "$SELF_DIR/tmp-hygiene.sh" "$mut/tests/tmp-hygiene.sh"
    cp "$me" "$mut/tests/tmp-hygiene-checks.sh"
    # 只在私有副本包装 sweep；运行文件不含自检分支。
    sed -i 's/^cmd_sweep() {/_hy_cmd_sweep_operational() {/' "$mut/tests/tmp-hygiene.sh"
    grep -q '^_hy_cmd_sweep_operational() {' "$mut/tests/tmp-hygiene.sh"
    printf '# 独立空配置：不读取调用项目的任何设置\n' >"$mut/empty-config.sh"
    prelude="$mut/tests/test-prelude.sh"
    printf 'HY_TEST_D=%q\nHY_TEST_PRIVATE=1\n' "$D" >"$prelude"
    printf 'HY_TEST_EXPECT_BASE=%q\n' "${TMPDIR:-}" >>"$prelude"
    cat >>"$prelude" <<'EOF'
_hy_test_base_guard() {
  local expected
  [ -n "$HY_TEST_EXPECT_BASE" ] && [ -f "$HY_TEST_D/.hy-selftest-owner" ] || {
    printf 'tmp-hygiene-checks: 本轮目录标记或临时根缺失，拒绝 sweep。\n' >&2
    return 3
  }
  expected="$(_abs_norm "$HY_TEST_EXPECT_BASE")"
  case "$expected" in
    "$HY_TEST_D"|"$HY_TEST_D"/*) ;;
    *) printf 'tmp-hygiene-checks: 目标 %s 不在本轮目录 %s 内，拒绝 sweep。\n' "$expected" "$HY_TEST_D" >&2; return 3 ;;
  esac
  [ -d "$expected" ] || { printf 'tmp-hygiene-checks: 目标目录不存在：%s\n' "$expected" >&2; return 3; }
  [ "$BASE" = "$expected" ] || {
    printf 'tmp-hygiene-checks: 实际临时根 %s 不是本轮目标 %s，拒绝 sweep。\n' "$BASE" "$expected" >&2
    return 3
  }
}
cmd_sweep() {
  _hy_test_base_guard || return 3
  _hy_cmd_sweep_operational "$@"
}
EOF
    cat >>"$prelude" <<'EOF'
_tmux_socket_dir() { printf '%s\n' "$HY_TEST_D/tmux-sock"; }
_tmux_orphan_servers() {
  local pid sock
  [ -f "$HY_TEST_D/fake-servers" ] || return 0
  while IFS=$'\t' read -r pid sock; do
    [ -n "$pid" ] || continue
    kill -0 "$pid" 2>/dev/null || continue
    [ ! -S "$sock" ] || continue
    printf '%s\t%s\t私有样本：socket 已消失\n' "$pid" "${sock:--}"
  done <"$HY_TEST_D/fake-servers"
}
EOF
    if [ "${HY_TEST_LIMIT_HELD:-0}" = "1" ]; then
      cat >>"$prelude" <<'EOF'
_ho_roots() {
  if [ -f "$HY_TEST_D/held-roots" ]; then cat "$HY_TEST_D/held-roots"; return 0; fi
  printf '%s\n' "$BASE"
}
EOF
    fi
    case "$_f" in
      occupied|orphan) cat >>"$prelude" <<'EOF'
_occupants_of() { printf '\n'; }
EOF
        ;;
      unknown) cat >>"$prelude" <<'EOF'
_prove_mechanism() { _SCAN_MECH="none(flip)"; return 0; }
EOF
        ;;
      reviewproof) cat >>"$prelude" <<'EOF'
_review_verdict_of() { printf 'ours\t私有副本关闭了 Git 归属证明\n'; }
EOF
        ;;
      ledgerrepo) cat >>"$prelude" <<'EOF'
_root_ledger_repo_verdict() { printf 'ours\t私有副本关闭了台账归属证明\n'; }
EOF
        ;;
      worktree) cat >>"$prelude" <<'EOF'
_is_registered_worktree() { return 1; }
EOF
        ;;
      record) cat >>"$prelude" <<'EOF'
_review_record_state() { printf 'ok\t私有副本跳过了记录状态\n'; }
EOF
        ;;
      held) cat >>"$prelude" <<'EOF'
_scan_held_deleted() { _HO_OK=1; return 0; }
EOF
        ;;
      foreign) cat >>"$prelude" <<'EOF'
_candidate_dirs() { local e; for e in "$BASE"/*/; do [ -d "$e" ] && printf '%s\0ours\t私有反例\0' "${e%/}"; done; }
EOF
        ;;
      lock) cat >>"$prelude" <<'EOF'
_candidate_dirs() {
  local e
  for e in "$BASE"/*; do
    case "${e##*/}" in teamsmith-*|*.lock.holder) ;;
      *) continue ;;
    esac
    [ -e "$e" ] && printf '%s\0ours\t私有反例\0' "$e"
  done
}
EOF
        sed -i '/^_hy_cmd_sweep_operational() {/,/^}/ s/if \[ -d "$e" \]; then/if [ -d "$e" ] || [ -f "$e" ]; then/' "$mut/tests/tmp-hygiene.sh"
        ;;
    esac
    case "$_f" in
      noproc)
        mkdir -p "$D/no-proc"
        sed -i "s|/proc/|$D/no-proc/|g" "$mut/tests/tmp-hygiene.sh" ;;
      inline-root)
        sed -i 's|^BASE=.*team_tmp_root).*$|BASE="${TMPDIR:-/tmp}"|' "$mut/tests/tmp-hygiene.sh" ;;
      tmuxtouch)
        printf 'HY_TEST_FORCE_TMUX=1\n' >>"$prelude"
        sed -i 's|local touch_tmux="$tmux_sockets"|local touch_tmux=1|' "$mut/tests/tmp-hygiene.sh" ;;
      blockskip)
        sed -i '/local skipped_n=/i\  if [ "$refuses" -gt 0 ]; then return 3; fi' "$mut/tests/tmp-hygiene.sh" ;;
      heldpath)
        sed -i '/first="\${_HO_PID_PATHS/c\    first=""' "$mut/tests/tmp-hygiene.sh"
        sed -i '/done <<<"\${_HO_PID_PATHS/c\    done </dev/null' "$mut/tests/tmp-hygiene.sh" ;;
      lint)
        sed -i '/printf.*写死绝对路径/i\      return 0' "$mut/tests/tmp-hygiene-checks.sh" ;;
    esac
    # 插入固定相对副本位置，路径内容不会再次展开；恰好命中一处才允许执行。
    awk '
      /^PASS=0; FAIL=0$/ {
        print ". \"$HY_CHECKS_SELF_DIR/test-prelude.sh\" || { printf \"tmp-hygiene-checks: 私有 prelude 加载失败\\n\" >&2; exit 3; }"
        print
        found++
        next
      }
      { print }
      END { if (found != 1) exit 1 }
    ' "$mut/tests/tmp-hygiene-checks.sh" >"$mut/tests/.with-prelude"
    mv "$mut/tests/.with-prelude" "$mut/tests/tmp-hygiene-checks.sh"
    [ -s "$prelude" ]
    bash -n "$prelude"
    bash -n "$mut/tests/tmp-hygiene.sh"
    bash -n "$mut/tests/tmp-hygiene-checks.sh"
    env -u TEAM_TMP_ROOT -u TEAM_CONFIG_FILE -u TEAM_DOCS_DIR \
      bash "$mut/tests/tmp-hygiene-checks.sh" --root "$root" --config "$mut/empty-config.sh" "$@"
  )
  _hy_register_root() { # <root> <run> [repo] [ledger-base]：给合格样本完整 path/run/repo 正证
    local root="$1" run="$2" repo="${3:-$MAIN_ROOT}" base="${4:-$D}"
    local pid start kind ledger
    if [ ! -f "$root/.teamsmith-tmp" ]; then
      printf 'kind=selftest\npid=999999\nstart=0\nrun=%s\n' "$run" >"$root/.teamsmith-tmp"
    fi
    pid="$(_marker_get "$root" pid || printf 999999)"
    start="$(_marker_get "$root" start || printf 0)"
    kind="$(_marker_get "$root" kind || printf selftest)"
    ledger="$base/.teamsmith-tmp-ledger.$run"
    if [ ! -f "$ledger" ]; then
      printf '# teamsmith temp ledger run=%s owner=1 started=0 repo=%s\n' "$run" "$repo" >"$ledger"
    fi
    printf '%s\t%s\t%s\t%s\t0\t%s\n' "$root" "$pid" "$start" "$kind" "$run" >>"$ledger"
  }
  _hyflip() { # <allowed…> → break_stage 在列表里就用它，否则空
    local _x
    for _x in "$@"; do [ "$_x" = "$break_stage" ] && { printf '%s' "$break_stage"; return 0; }; done
    printf ''
  }

  local D
  team_tmp_root_prepare >/dev/null 2>&1 || true    # 默认腿按需建（0700）；显式根只校验
  D="$(mktemp -d "$BASE/teamsmith-hygiene-selftest.XXXXXX")" || { printf '自检建不出临时目录\n' >&2; return 3; }
  printf 'owner=selftest\n' >"$D/.hy-selftest-owner"
  trap "rm -rf -- '$D'" EXIT
  # 自检永远不会扫真实的 tmux socket 目录（否则断言会依赖机器状态、清扫也碰不到真东西）
  mkdir -p "$D/tmux-sock"

  printf '\n\033[1m== tmp-hygiene.sh 自检 ==\033[0m（break=%s）\n' "${break_stage:-none}"
  local me="$SELF_DIR/$(basename "${BASH_SOURCE[0]}")"

  # ── ① status：陈旧/存活/非根条目都可见
  local stale="$D/teamsmith-old.A1" live="$D/teamsmith-live.B2"
  mkdir -p "$stale" "$live"
  printf 'x' >"$stale/file"; touch -d '2 hours ago' "$stale"
  printf 'kind=selftest\npid=999999\nstart=0\nrun=t\n' >"$stale/.teamsmith-tmp"
  _hy_register_root "$stale" t
  ( cd "$live" && sleep 60 ) & local live_holder=$!
  printf 'kind=selftest\npid=%s\nstart=%s\nrun=t\n' "$$" "$(_proc_start $$ 2>/dev/null || printf 0)" >"$live/.teamsmith-tmp"
  _hy_register_root "$live" t
  printf 'probe' >"$D/teamsmith-inotify-probe.A1.js"
  printf 'diag' >"$D/.teamsmith-smoke-diag.A1.log"
  printf 'foreign' >"$D/.foreign-dot.hm"
  local out rc=0
  out="$(TMPDIR="$D" _hy "" --status 2>&1)" || rc=$?
  local o_status="$out"
  [ "$rc" = 0 ] && ok "status 退出码 0" || bad "status 退出码 $rc（期望 0）"
  assert_out "$o_status" "$stale" "status 列出陈旧的根"
  assert_out "$o_status" "$live" "status 列出存活的根"
  assert_out "$o_status" "$live_holder(cwd)" "status 把存活根的占用者（pid）报出来"
  assert_out "$o_status" "$D/teamsmith-inotify-probe.A1.js" "status 列出家族里的文件（不是根）"
  # P287：根的 ns 列 + 锁对按角色报出
  printf 'kind=selftest\npid=999999\nstart=0\nrun=t\nns=%s\n' "$(_hy_ns)" >"$stale/.teamsmith-tmp"
  out="$(TMPDIR="$D" _hy "" --status 2>&1)"
  assert_out "$out" "ns=$(_hy_ns)" "status 在根的归属行里报出 ns"
  printf 'kind=selftest\npid=999999\nstart=0\nrun=t\n' >"$stale/.teamsmith-tmp"
  assert_out "$out" "[machine     运行互斥]" "status 按角色报出伴生锁（运行互斥）"
  assert_out "$out" "[published   兼容声明]" "status 按角色报出发布路径（兼容声明）"
  assert_out "$out" "[records     运行注册]" "status 按角色报出运行注册目录"
  # P287：历史平铺根（名字里没有 ns）标 legacy；带 ns 的根不标（一行细节，不改候选判据）
  # 注意（第一版没牙，被变异测试抓到）：fixture 目录名里**不能**出现 legacy 这个词，断言也不能只 grep
  # `legacy` —— 否则命中的是**路径本身**，把标注去掉后断言仍然绿。所以目录叫 oldflat，断言只认标注文本。
  local lgc="$D/teamsmith-oldflat.L1" curn="$D/teamsmith-selftest-$(_hy_ns).L2"
  local lg_label='legacy（P287 之前的平铺名，没有 ns）'
  mkdir -p "$lgc" "$curn"; touch -d '2 hours ago' "$lgc" "$curn"
  _hy_register_root "$lgc" t
  _hy_register_root "$curn" t
  local o_legacy; o_legacy="$(TMPDIR="$D" _hy "" --status 2>&1)"
  if printf '%s\n' "$o_legacy" | grep -A1 -F "  $lgc" | grep -qF "$lg_label"; then
    ok "P287 status：历史平铺根标 legacy"
  else
    bad "P287 status：历史平铺根没有 legacy 标注（$(printf '%s' "$o_legacy" | grep -A1 -F "$lgc" | tr '\n' '|')）"
  fi
  if printf '%s\n' "$o_legacy" | grep -A1 -F "  $curn" | grep -qF "$lg_label"; then
    bad "P287 status：带 ns 的根也被标了 legacy（不许）"
  else
    ok "P287 status：带 ns 的根不标 legacy"
  fi
  rm -rf -- "$lgc" "$curn"
  assert_out "$o_status" "$D/.teamsmith-smoke-diag.A1.log" "status 列出本项目的点开头诊断（不是根）"
  case "$o_status" in *"$D/.foreign-dot.hm"*) bad "status 列了别家的点文件（不是我们的家族，不该列）" ;; *) ok "status 不列别家的点文件（.foreign-dot.hm 不在输出里）" ;; esac

  # ── ② occupied：占用中的根被跳过（红侧：break=occupied 会删掉它）
  out="$(TMPDIR="$D" _hy "$(_hyflip occupied orphan)" --sweep --age 0 2>&1)"; rc=$?
  [ "$rc" = 0 ] && ok "占用候选在场时 sweep 仍然退出 0" || bad "sweep 退出码 $rc（期望 0）"
  assert_out "$out" "occupied" "sweep 打印了 occupied 决定"
  [ -d "$live" ] && ok "占用中的根没被删（$live）" || bad "占用中的根被删了（D37 违规形状）"
  kill -KILL "$live_holder" 2>/dev/null || true; wait "$live_holder" 2>/dev/null || true

  # ── ③ orphan：owner 已死但活进程 cwd 在根里 → 仍然是占用
  local orph="$D/teamsmith-orph.C3"; mkdir -p "$orph"
  printf 'kind=selftest\npid=999998\nstart=0\nrun=t\n' >"$orph/.teamsmith-tmp"
  _hy_register_root "$orph" t
  ( cd "$orph" && sleep 60 ) & local orph_holder=$!
  out="$(TMPDIR="$D" _hy "$(_hyflip occupied orphan)" --sweep --age 0 2>&1)"
  [ -d "$orph" ] && ok "orphan 根（活进程 cwd 在里面）被跳过" || bad "orphan 根被删了（活进程还在里面）"
  assert_out "$out" "occupied" "orphan 根也被打印为 occupied（不是 free）"
  kill -KILL "$orph_holder" 2>/dev/null || true; wait "$orph_holder" 2>/dev/null || true
  rm -rf -- "$orph" "$live" "$stale"

  # ── ④ unknown：私有副本的 /proc 指到真实空目录 + PATH 里没有 lsof → exit 3、一个都不删
  # 没有运行文件的 NOPROC 开关；缺少证据是该私有环境的实际状态。
  local shim="$D/no-lsof-bin"; mkdir -p "$shim"
  local _c _p
  for _c in dirname du find wc tr tail head cut date sort awk sed stat df grep readlink rm mkdir touch sleep mktemp cat env mv cp chmod bash ln git cksum basename id paste; do
    _p="$(command -v "$_c" 2>/dev/null || true)"; [ -n "$_p" ] && ln -sf "$_p" "$shim/$_c"
  done
  local unk="$D/teamsmith-unknown.D4" unk_flip="noproc"
  [ "$break_stage" = "unknown" ] && unk_flip="unknown"
  mkdir -p "$unk"; touch -d '2 hours ago' "$unk"
  _hy_register_root "$unk" t
  out="$(TMPDIR="$D" PATH="$shim" _hy "$unk_flip" --sweep --age 0 2>&1)"; rc=$?
  [ "$rc" = 3 ] && ok "无机制（私有空 /proc + PATH 里没有 lsof）→ exit 3" || bad "无机制时 sweep 退出码 $rc（期望 3）"
  [ -d "$unk" ] && ok "无机制时一个都没删" || bad "无机制时删了东西"
  assert_out "$out" "[refuse] $unk" "无占用证据必须点名该合格目录的拒绝项，不能由归属失败冒充"
  assert_out "$out" "无占用证明机制" "无占用证据的退出原因必须是占用证明不可用"

  # ── ⑤ foreign：不属于家族的名字 / 点开头诊断永远不是候选
  local fc="$D/pc.F5" fm="$D/m62flip.F6" fdot="$D/.teamsmith-diag.F7"
  mkdir -p "$fc" "$fm" "$fdot"; touch -d '2 hours ago' "$fc" "$fm" "$fdot"
  out="$(TMPDIR="$D" _hy "$(_hyflip foreign)" --sweep --age 0 2>&1)"; rc=$?
  [ "$rc" = 0 ] && ok "外来名字在场时 sweep 退出 0" || bad "外来名字让 sweep 退出 $rc"
  [ -d "$fc" ] && [ -d "$fm" ] && [ -d "$fdot" ] && ok "pc.*/m62flip.*/点开头目录都不是候选（原样保留）" \
    || bad "外来名字被动了（候选规则失效）"
  rm -rf -- "$fc" "$fm" "$fdot"

  # ── ⑥ lock：**锁对三样**（发布路径 + 伴生锁 + 运行注册）与两边的 .holder 只列不删；
  #    同名的陈旧平铺根照收（tick 5.2 的夹具：三样 + 一个陈旧平铺根，收完只剩根被回收）。
  local lockd="$D/teamsmith-smoke.G8"; mkdir -p "$lockd"; touch -d '2 hours ago' "$lockd"
  _hy_register_root "$lockd" t
  printf '' >"$D/teamsmith-smoke.lock"; printf 'holder' >"$D/teamsmith-smoke.lock.holder"
  printf '' >"$D/.teamsmith-smoke.lock.machine"
  printf 'holder' >"$D/.teamsmith-smoke.lock.machine.holder"
  mkdir -p "$D/.teamsmith-smoke.lock.machine.runs"
  printf 'x' >"$D/.teamsmith-smoke.lock.machine.runs/1.run"
  out="$(TMPDIR="$D" _hy "$(_hyflip lock)" --sweep --age 0 2>&1)"
  if [ -f "$D/teamsmith-smoke.lock" ] && [ -f "$D/teamsmith-smoke.lock.holder" ] \
     && [ -f "$D/.teamsmith-smoke.lock.machine" ] && [ -f "$D/.teamsmith-smoke.lock.machine.holder" ] \
     && [ -f "$D/.teamsmith-smoke.lock.machine.runs/1.run" ] && [ ! -d "$lockd" ]; then
    ok "锁对三样（发布路径 / 伴生锁 / 运行注册）与两个 .holder 全存活，只有陈旧平铺根被回收"
  else
    bad "锁保护失效（pub=$([ -f "$D/teamsmith-smoke.lock" ] && echo 在 || echo 没了) comp=$([ -f "$D/.teamsmith-smoke.lock.machine" ] && echo 在 || echo 没了) runs=$([ -f "$D/.teamsmith-smoke.lock.machine.runs/1.run" ] && echo 在 || echo 没了) dir=$([ -d "$lockd" ] && echo 在 || echo 没了)）"
  fi
  rm -f "$D/teamsmith-smoke.lock" "$D/teamsmith-smoke.lock.holder" \
        "$D/.teamsmith-smoke.lock.machine" "$D/.teamsmith-smoke.lock.machine.holder"
  rm -rf "$D/.teamsmith-smoke.lock.machine.runs"

  # ── ⑦ lint：绿侧干净 / 三条红侧各点名 file:line（写死 /tmp、丢 ns、既非点开头也非 ns）
  local ld="$D/lint-src"; mkdir -p "$ld"
  cat >"$ld/ok.sh" <<'EOS'
#!/usr/bin/env bash
TMP="$(mktemp -d "$(team_tmp_root)/teamsmith-ok-$(team_project_ns).XXXXXX")"
FILE="$(mktemp "$(team_tmp_root)/teamsmith-probe.$(team_project_ns).XXXXXX")"
NEST="$(mktemp -d "$TMP/login-home.XXXXXX")"
DOT="$(mktemp "$(team_tmp_root)/.teamsmith-dot.XXXXXX")"
for tool in touch mktemp \
    cp; do :; done
EOS
  out="$(TMPDIR="$D" _hy "$(_hyflip lint)" --lint --dir "$ld" 2>&1)"; rc=$?
  [ "$rc" = 0 ] && ok "lint 对合规模板（根带 ns / 文件带 ns / 嵌套 / 点开头）及字面量工具列表退出 0" || bad "lint 对绿侧样本退出 $rc（$(printf '%s' "$out" | head -2 | tr '\n' '|')）"
  cat >"$ld/bad.sh" <<'EOS'
#!/usr/bin/env bash
for tool in cp mktemp mv; do :; done; TMP="$(mktemp -d /tmp/whatever.XXXXXX)"
EOS
  out="$(TMPDIR="$D" _hy "$(_hyflip lint)" --lint --dir "$ld" 2>&1)"; rc=$?
  [ "$rc" = 1 ] && ok "lint 对写死 /tmp 退出 1" || bad "lint 对写死 /tmp 退出 $rc（期望 1）"
  assert_out "$out" "$ld/bad.sh:2: 写死绝对路径（/tmp/whatever.XXXXXX）" "lint 点名工具列表之后同一行写死的路径"
  # P287 红侧 ①：保留家族前缀但丢 ns（根），即使调用在列表的命令替换中
  cat >"$ld/nons.sh" <<'EOS'
#!/usr/bin/env bash
for root in "$(mktemp -d "$(team_tmp_root)/teamsmith-nons.XXXXXX")"; do :; done
EOS
  out="$(TMPDIR="$D" _hy "$(_hyflip lint)" --lint --dir "$ld" 2>&1)"; rc=$?
  [ "$rc" = 1 ] && ok "lint 对「家族前缀但丢 ns」的根模板退出 1" || bad "lint 对丢 ns 的根模板退出 $rc（期望 1）"
  assert_out "$out" "$ld/nons.sh:2: 根模板没有带本项目的命名空间" "lint 点名工具列表命令替换中丢 ns 的根"
  assert_out "$out" "命名空间" "丢 ns 的 finding 说明是命名空间问题"
  # P287 红侧 ②：每运行模板既不是点开头、也没有 ns
  cat >"$ld/flat.sh" <<'EOS'
#!/usr/bin/env bash
TMP="$(mktemp "$(team_tmp_root)/teamsmith-flat.XXXXXX")"
EOS
  out="$(TMPDIR="$D" _hy "$(_hyflip lint)" --lint --dir "$ld" 2>&1)"; rc=$?
  [ "$rc" = 1 ] && ok "lint 对「既非点开头也无 ns」的每运行模板退出 1" || bad "lint 对平铺每运行模板退出 $rc（期望 1）"
  assert_out "$out" "$ld/flat.sh:2" "平铺每运行模板 finding 点名 file:line"
  # 红侧：break=lint 只关掉「不许写死绝对路径」这一条（ns 两条照判）
  rm -f "$ld/bad.sh"
  out="$(TMPDIR="$D" _hy lint --lint --dir "$ld" 2>&1)"; rc=$?
  [ "$rc" = 1 ] && ok "break=lint 只关写死 /tmp 那条：ns 两条仍然红（rc=1）" || bad "break=lint 把 ns 规则也关掉了（rc=$rc，期望 1）"
  rm -f "$ld/nons.sh" "$ld/flat.sh"
  out="$(TMPDIR="$D" _hy "$(_hyflip lint)" --lint --dir "$ld" 2>&1)"; rc=$?
  [ "$rc" = 0 ] && ok "删掉违规模板后 lint 回到 0" || bad "lint 没有回到 0（rc=$rc）"

  # ── ⑦b P309 · 第二条规则：自己算临时根 = finding（`${TMPDIR:-/tmp}` / `${TMPDIR}` / JS 侧同类回落）
  local scd="$D/selfcomputed"; mkdir -p "$scd/scripts/lib" "$scd/scripts/panel/src"
  cat >"$scd/scripts/lib/selfbase.sh" <<'EOS'
#!/usr/bin/env bash
TMP="$(mktemp -d "${TMPDIR:-/tmp}/teamsmith-selfbase-$(team_project_ns).XXXXXX")"
EOS
  cat >"$scd/scripts/panel/src/clip.ts" <<'EOS'
const dir = process.env.TMPDIR || tmpdir()
EOS
  out="$(TMPDIR="$D" _hy "" --lint --dir "$scd" 2>&1)"; rc=$?
  [ "$rc" = 1 ] && ok "P309 lint：自己算临时根 → 退出 1" || bad "P309 lint：自己算临时根没有判红（rc=$rc）"
  assert_out "$out" "selfbase.sh:2: 自己算临时根" "P309 lint finding 点名 file:line（shell 侧）"
  assert_out "$out" "clip.ts:1: 自己算临时根" "P309 lint finding 点名 file:line（JS 侧）"
  rm -rf -- "$scd"

  # ── ⑦c P309 · 解析：一处实现、来源打印、分歧不静默、只读面按祖先判
  local r1 r2 src_out
  r1="$(TMPDIR="$D" bash -c '. "'"$SKILL_DIR"'/scripts/lib/common.sh"; team_tmp_root')"
  [ "$r1" = "$D" ] && ok "P309 解析：TMPDIR 赢（root=\$TMPDIR）" || bad "P309 解析：TMPDIR 没赢（[$r1]）"
  r2="$(env -u TMPDIR -u TEAM_TMP_ROOT bash -c '. "'"$SKILL_DIR"'/scripts/lib/common.sh"; team_tmp_root')"
  case "$r2" in
    /var/tmp/teamsmith-*) ok "P309 解析：两块都不设 → 磁盘默认（$r2）" ;;
    *) bad "P309 解析：默认腿不在磁盘上（[$r2]）" ;;
  esac
  r2="$(env -u TMPDIR TEAM_TMP_ROOT="$D" bash -c '. "'"$SKILL_DIR"'/scripts/lib/common.sh"; team_tmp_root')"
  local r2src
  r2src="$(env -u TMPDIR TEAM_TMP_ROOT="$D" bash -c '. "'"$SKILL_DIR"'/scripts/lib/common.sh"; team_tmp_root_source')"
  [ "$r2" = "$D" ] && [ "$r2src" = "config" ] \
    && ok "P309 解析：TMPDIR 不设时契约键生效（source=config）" \
    || bad "P309 解析：契约键没生效（[$r2] source=[$r2src]）"
  src_out="$(env TEAM_TMP_ROOT="$D/other" TMPDIR="$D" bash -c '. "'"$SKILL_DIR"'/scripts/lib/common.sh"; team_tmp_root_note')"
  assert_out "$src_out" "source=tmpdir" "P309 分歧行说 TMPDIR 赢了"
  assert_out "$src_out" "TEAM_TMP_ROOT=$D/other 未生效" "P309 分歧行点名没生效的契约值（不静默）"
  # 默认根不存在时：只读面按最近的存在祖先判，且**不创建**任何东西
  local ghost="$D/ghost-root/nested"
  mkdir -p "$D/ghost-root"
  src_out="$(TMPDIR="$ghost" _hy "" --status 2>&1)"; rc=$?
  assert_out "$src_out" "$ghost" "P309 只读面点名解析出的根（即使它还不存在）"
  assert_out "$src_out" "尚未创建，按 $D/ghost-root 的文件系统判" "P309 只读面按最近的存在祖先判"
  [ -e "$ghost" ] && bad "P309 只读面把不存在的根创建出来了" || ok "P309 只读面没有创建任何东西"
  # 动态红侧①：直接在子 shell unset 后调函数，先看真实退出与首行；空配置隔离项目默认值。
  local defroot defroot_rc default_line empty_config="$D/empty-config.sh"
  printf '# 私有空配置\n' >"$empty_config"
  defroot="$(
    cd "${HY_TEST_REPO:-$MAIN_ROOT}" && env -u TMPDIR -u TEAM_TMP_ROOT -u TEAM_CONFIG_FILE -u TEAM_DOCS_DIR \
      bash -c '. "$1/scripts/lib/common.sh"; team_identity_resolve && TEAM_CONFIG_FILE="$2" && team_load_config && team_tmp_root' \
        _ "$SKILL_DIR" "$empty_config"
  )"; defroot_rc=$?
  if [ "$defroot_rc" != "0" ] || [ -z "$defroot" ]; then
    bad "P309 默认场景：同一私有仓库/空配置的预期根解析失败（rc=$defroot_rc）"
  fi
  if [ "$break_stage" = "inline-root" ]; then
    out="$( (unset TMPDIR TEAM_TMP_ROOT TEAM_CONFIG_FILE; _hy inline-root --status) 2>&1)"; rc=$?
    default_line="${out%%$'\n'*}"
    [ "$rc" = "0" ] || bad "P309 红侧①：status 未正常执行（rc=$rc）"
    assert_out "$default_line" "$defroot" "P309 红侧①：清扫器自己算基准时必须点名同一默认（这条在 break=inline-root 下应红）"
  else
    out="$( (unset TMPDIR TEAM_TMP_ROOT TEAM_CONFIG_FILE; _hy "" --status) 2>&1)"; rc=$?
    default_line="${out%%$'\n'*}"
    [ "$rc" = "0" ] || bad "P309 默认场景：status 未正常执行（rc=$rc）"
    assert_out "$default_line" "$defroot" "P309 status 表头点名解析出的根"
  fi

  # ── ⑦d P309 · 地板绑选定根：选定的根很空、旧默认 /tmp 很满时不许拒绝
  local ftem="$D/floor.table"
  : >"$ftem"
  printf '%s\t15245736\t5242880\t3811434\t2978499\n' "$BASE" >>"$ftem"
  [ "$BASE" = "/tmp" ] || printf '/tmp\t15245736\t122880\t3811434\t40000\n' >>"$ftem"
  local fout frc=0 judged="$BASE"
  # 红侧②（break=fixed-floor）：把地板**指回固定 /tmp**（缺陷形状）—— 下面的守门断言必须因此变红
  [ "${break_stage}" = "fixed-floor" ] && judged="/tmp"
  [ "${break_stage}" = "inline-root" ] && judged="/tmp"
  fout="$(env -u TEAM_TMP_ROOT TMPDIR="$BASE" TEAM_DISK_STATS_FILE="$ftem" \
    bash -c '. "'"$SKILL_DIR"'/scripts/lib/common.sh"; team_disk_guard "$1"' _ "$judged" 2>&1)" || frc=$?
  if [ "$frc" = 0 ]; then ok "P309 地板：选定的根很空 → 放行（不看 /tmp）"
  else bad "P309 地板：判的是 $judged 而不是选定的根（$fout）"; fi
  case "$fout" in
    *"/tmp "*) bad "P309 地板：拒绝/读数里出现了 /tmp（判的不是选定的根）" ;;
    *) ok "P309 地板：读数只提选定的根" ;;
  esac
  # 同一份夹具指向 /tmp 时**必须**拒绝并点名它 —— 证明上面那条放行真的看了「选定的根」这一行
  frc=0
  fout="$(env -u TEAM_TMP_ROOT TEAM_DISK_STATS_FILE="$ftem" \
    bash -c '. "'"$SKILL_DIR"'/scripts/lib/common.sh"; team_disk_guard /tmp' 2>&1)" || frc=$?
  [ "$frc" = 1 ] && assert_out "$fout" "/tmp 磁盘不足" "P309 红侧②对照：同一份夹具指向 /tmp 就拒绝并点名它" \
    || bad "P309 红侧②对照：指向 /tmp 却没拒绝（rc=$frc）"

  # ── ⑦e P309 · 创建者：显式根不可用 = 具名失败 + 修法，绝不回落 /tmp
  local crc=0 cout before_tmp after_tmp
  before_tmp="$(ls -A /tmp 2>/dev/null | wc -l | tr -d ' ')"
  local crbreak=""; [ "$break_stage" = "missing-root" ] && crbreak="fallback"
  cout="$(env TMPDIR= TEAM_TMP_ROOT="$D/does-not-exist" TMP_ROOT_BREAK="$crbreak" \
    bash -c '. "'"$SKILL_DIR"'/tests/lib/tmp-root.sh"; tmp_root_create selftest' 2>&1)" || crc=$?
  after_tmp="$(ls -A /tmp 2>/dev/null | wc -l | tr -d ' ')"
  if [ "$break_stage" = "missing-root" ]; then
    # 翻转预期：回落形状下创建会“成功”，守门断言因此红
    [ "$crc" = 0 ] && bad "P309 红侧③：break=missing-root 下创建者静默回落了（守门断言应当红 —— 翻转预期）"
  else
    [ "$crc" = 3 ] && ok "P309 创建者：显式根不存在 → 退出 3" || bad "P309 创建者：显式根不存在退出 $crc（期望 3）"
    assert_out "$cout" "$D/does-not-exist" "P309 创建者：失败点名那个路径"
    assert_out "$cout" "修法：" "P309 创建者：失败给修法"
    [ "$before_tmp" = "$after_tmp" ] && ok "P309 创建者：失败后 /tmp 下没有新条目" || bad "P309 创建者：失败时在 /tmp 下留下了东西"
  fi
  # 不是目录 / 不可写：两种形状都具名失败
  : >"$D/afile"
  crc=0; cout="$(env TMPDIR= TEAM_TMP_ROOT="$D/afile" bash -c '. "'"$SKILL_DIR"'/tests/lib/tmp-root.sh"; tmp_root_create selftest' 2>&1)" || crc=$?
  [ "$crc" = 3 ] && assert_out "$cout" "不是目录" "P309 创建者：不是目录 → 具名失败" || bad "P309 创建者：不是目录退出 $crc（期望 3）"
  mkdir -p "$D/ro"; chmod 500 "$D/ro"
  if [ ! -w "$D/ro" ]; then
    crc=0; cout="$(env TMPDIR= TEAM_TMP_ROOT="$D/ro" bash -c '. "'"$SKILL_DIR"'/tests/lib/tmp-root.sh"; tmp_root_create selftest' 2>&1)" || crc=$?
    [ "$crc" = 3 ] && assert_out "$cout" "不可写" "P309 创建者：不可写 → 具名失败" || bad "P309 创建者：不可写退出 $crc（期望 3）"
  else
    printf '  \033[2m(skip)\033[0m P309 创建者：root 绕过权限位（不可写形状跑不出来）\n'
  fi
  chmod 700 "$D/ro" 2>/dev/null || true

  # ── ⑧ worktree / record：注册的 worktree 只打印命令；没有已提交记录的检出被拒
  local repo="$D/repo" wt="$D/review-T1.1"
  mkdir -p "$repo"
  ( cd "$repo" && git init -q -b main && git config user.email t@t && git config user.name t \
      && mkdir -p docs/team/reviews && printf 'record\n' >docs/team/reviews/T1.1.md \
      && git add -A && git commit -qm init && git branch -q wt-branch \
      && git worktree add -q "$wt" wt-branch ) >/dev/null 2>&1
  HY_TEST_REPO="$repo"
  out="$(TMPDIR="$D" _hy "$(_hyflip worktree)" --sweep --age 0 2>&1)"; rc=$?
  [ "$rc" = 0 ] && ok "注册 worktree 的候选 → sweep 退出 0" || bad "注册 worktree 让 sweep 退出 $rc"
  assert_out "$out" "worktree remove --force" "sweep 打印 worktree remove --force 命令"
  [ -d "$wt" ] && ok "注册的 worktree 目录还在（sweep 没有 rm -rf）" || bad "注册的 worktree 被删了"
  # 后续 record 断言要单看 T2.2 的拒绝：把 worktree 候选先撤掉（也算 done → 会抬高 rc）
  ( cd "$repo" && git worktree remove --force "$wt" ) >/dev/null 2>&1 || rm -rf -- "$wt"

  # 记录缺失 / 未提交 → exit 3，一个都不删（精确 Git 关联证明归属；目录形状不参与）。
  local rv="$D/review-T2.2"; mkdir -p "$rv"; touch -d '2 hours ago' "$rv"
  printf 'gitdir: %s\n' "$repo/.git" >"$rv/.git"
  out="$(TMPDIR="$D" _hy "$(_hyflip record)" --sweep --age 0 2>&1)"; rc=$?
  [ "$rc" = 3 ] && ok "review 记录缺失 → exit 3" || bad "review 记录缺失时退出 $rc（期望 3）"
  assert_out "$out" "docs/team/reviews/T2.2.md" "拒绝时点名记录路径"
  [ -d "$rv" ] && ok "记录缺失时一个都没删" || bad "记录缺失时删了东西"
  # 记录存在但未提交
  printf 'draft\n' >"$repo/docs/team/reviews/T2.2.md"
  out="$(TMPDIR="$D" _hy "$(_hyflip record)" --sweep --age 0 2>&1)"; rc=$?
  [ "$rc" = 3 ] && ok "review 记录未提交 → exit 3" || bad "记录未提交时退出 $rc（期望 3）"
  # 记录已提交 → 可以回收
  ( cd "$repo" && git add docs/team/reviews/T2.2.md && git commit -qm record >/dev/null 2>&1 )
  out="$(TMPDIR="$D" _hy "$(_hyflip record)" --sweep --age 0 2>&1)"; rc=$?
  [ "$rc" = 0 ] && [ ! -d "$rv" ] && ok "记录已提交 → 检出被回收" || bad "记录已提交时没有回收（rc=$rc, dir=$([ -d "$rv" ] && echo 在 || echo 没了)）"
  HY_TEST_REPO="$MAIN_ROOT"

  # ── ⑨ killresidue：KILL 掉的 run 留下的根可被 --status 看见并被 --sweep 回收
  local kr_out="$D/kill.out"
  ( export TMPDIR="$D"; exec bash -c '. "'"$SELF_DIR"'/lib/tmp-root.sh"; r="$(tmp_root_create residue)"; printf "ROOT=%s\n" "$r"; sleep 600 & printf "SLEEP=%s\n" $!; wait' ) >"$kr_out" 2>&1 &
  local kr_pid=$! _i=0
  while [ "$_i" -lt 50 ] && ! grep -q '^ROOT=' "$kr_out" 2>/dev/null; do sleep 0.1; _i=$((_i + 1)); done
  local kr_root kr_sleep; kr_root="$(sed -n 's/^ROOT=//p' "$kr_out" | head -1)"
  kr_sleep="$(sed -n 's/^SLEEP=//p' "$kr_out" | head -1)"
  kill -KILL "$kr_pid" 2>/dev/null || true; wait "$kr_pid" 2>/dev/null || true
  kill -KILL "$kr_sleep" 2>/dev/null || true
  if [ -n "$kr_root" ] && [ -d "$kr_root" ]; then
    out="$(TMPDIR="$D" _hy "" --status 2>&1)"
    assert_out "$out" "$kr_root" "status 列出 KILL 残留的根"
    assert_out "$out" "无" "status 证明它没有被占用"
    out="$(TMPDIR="$D" _hy "" --sweep --age 0 2>&1)"; rc=$?
    [ "$rc" = 0 ] && [ ! -d "$kr_root" ] && ok "KILL 残留被 --sweep 回收" || bad "KILL 残留没被回收（rc=$rc）"
  else
    bad "KILL 残留夹具没造出来（root=[$kr_root]）"
  fi

  # ── ⑩ young：默认年龄下年轻的根被跳过（私有 BASE：不跟前几段的残留纠缠）
  local ygbase="$D/young-base" yg="$D/young-base/teamsmith-young.E9"; mkdir -p "$yg"
  _hy_register_root "$yg" t "$MAIN_ROOT" "$ygbase"
  out="$(TMPDIR="$ygbase" _hy "" --sweep 2>&1)"; rc=$?
  [ "$rc" = 0 ] && [ -d "$yg" ] && ok "年轻（默认 age=30）的根被跳过、退出 0" || bad "年轻根处理错（rc=$rc, dir=$([ -d "$yg" ] && echo 在 || echo 没了)）"
  assert_out "$out" "young" "sweep 打印了 young 决定"
  rm -rf -- "$ygbase"

  # ── ⑪ 归属证明（P122 返工）：review-* 只靠名字不够 —— 「真 ID + 别仓库」必须被拒且逐条点名
  # 现场形状：/tmp/review-M8.2 属于另一个项目的 worktree（.git 指向别处），本项目恰好也有 M8.2 记录。
  local foreign_repo="$D/foreign-repo" fr="$D/review-M8.2" fu="$D/review-U6.6" ours5="$D/review-T5.5"
  mkdir -p "$foreign_repo" "$fu" "$ours5" \
    "$D/teamsmith-good.H1" "$D/teamsmith-good.H2"
  ( cd "$foreign_repo" && git init -q -b main && git config user.email t@t && git config user.name t \
      && printf 'foreign\n' >README.md && git add README.md && git commit -qm foreign \
      && git branch -q p551-foreign && git worktree add -q "$fr" p551-foreign ) >/dev/null 2>&1
  : >"$fu/.git"                       # 残损 .git 查询失败 → 不明确（unproven），不读文本回退
  printf 'gitdir: %s\n' "$repo/.git" >"$ours5/.git"
  _hy_register_root "$D/teamsmith-good.H1" p551-good-1 "$repo"
  _hy_register_root "$D/teamsmith-good.H2" p551-good-2 "$repo"
  # M8.2 在本项目有已提交记录 —— 记录同名也挡不住「.git 指向别的仓库」这个反证
  ( cd "$repo" && printf 'record\n' >docs/team/reviews/M8.2.md && git add -A && git commit -qm m82 ) >/dev/null 2>&1
  if [ ! -d "$fr" ] || ! _hy_git -C "$fr" rev-parse --show-toplevel >/dev/null 2>&1 \
     || ! _hy_git -C "$repo" cat-file -e 'HEAD:docs/team/reviews/M8.2.md' 2>/dev/null; then
    bad "P122 夹具：外仓库 worktree 或本地记录未准备好，停止，不执行清理"
    return 1
  fi
  touch -d '2 hours ago' "$fr" "$fu" "$ours5" "$D/teamsmith-good.H1" "$D/teamsmith-good.H2"
  HY_TEST_REPO="$repo"
  out="$(TMPDIR="$D" _hy "$(_hyflip reviewproof)" --status 2>&1)"; rc=$?
  [ "$rc" = 0 ] && ok "P122 status：有归属未证条目时仍退出 0" || bad "P122 status 退出 $rc（期望 0）"
  # 根清单里的行是 `  <path>`；点名行是 `      [foreign] <path> —— …`：前者出现才算进了候选
  if printf '%s\n' "$out" | grep -qxF "  $fr"; then
    bad "P122 真 ID + 别仓库的影子被列成了根（应该在“归属未证/别家”段）"
  else
    ok "P122 真 ID + 别仓库（M8.2）只出现在点名段，不在根清单"
  fi
  assert_out "$out" "[foreign] $fr" "P122 status 逐条点名别家（[foreign] + 路径）"
  assert_out "$out" "[unproven] $fu" "P122 status 逐条点名不明确（[unproven] + 路径）"
  out="$(TMPDIR="$D" _hy "$(_hyflip reviewproof blockskip)" --sweep --age 0 2>&1)"; rc=$?
  [ "$rc" = 0 ] && ok "P122 1 拒绝 + 2 合格：sweep 退出 0（拒绝不再全停）" || bad "P122 sweep 退出 $rc（期望 0）"
  if [ ! -d "$D/teamsmith-good.H1" ] && [ ! -d "$D/teamsmith-good.H2" ]; then
    ok "P122 1 拒绝 + ≥2 合格 → 两个合格的真被删"
  else
    bad "P122 合格根没被回收（拒绝阻塞了其余候选）"
  fi
  if [ -d "$fr" ] && [ -d "$fu" ] && [ -d "$ours5" ]; then
    ok "P122 别家 / 不明 / 被拒的检出一个都没动"
  else
    bad "P122 不安全候选被动了"
  fi
  assert_out "$out" "[foreign] $fr" "P122 sweep 逐条点名别家"
  assert_out "$out" "[unproven] $fu" "P122 sweep 逐条点名不明确"
  assert_out "$out" "$ours5" "P122 sweep 点名记录缺失的自家检出"
  assert_out "$out" "docs/team/reviews/T5.5.md" "P122 sweep 点名缺失的记录路径"
  # 红侧（reviewproof flip）：关掉归属证明 → 同一影子进候选（同名已提交记录）→ 真被删
  out="$(TMPDIR="$D" _hy reviewproof --sweep --age 0 2>&1)"; rc=$?
  [ "$rc" = "0" ] && [ ! -d "$fr" ] && ok "P122 红侧：关掉归属证明后影子按预期 rc=0 被删" \
    || bad "P122 红侧：退出或删除结果不符（rc=$rc）"
  [ -d "$fu" ] && ok "P122 红侧：flip 下无记录的不明目录仍被拒（$fu 在）" || bad "P122 红侧：flip 下不明目录被删了"
  rm -rf -- "$fr" "$fu" "$foreign_repo" "$ours5"

  # ── ⑪b 全被挡下 → exit 3（做事了→0 / 都没做→3）
  local ar="$D/all-refused"; mkdir -p "$ar/review-V7.7"; touch -d '2 hours ago' "$ar/review-V7.7"
  printf 'gitdir: %s\n' "$repo/.git" >"$ar/review-V7.7/.git"
  out="$(TMPDIR="$ar" _hy "" --sweep --age 0 2>&1)"; rc=$?
  [ "$rc" = 3 ] && ok "P122 全部候选被挡下 → exit 3（一个都没做）" || bad "P122 全挡下时退出 $rc（期望 3）"
  [ -d "$ar/review-V7.7" ] && ok "P122 exit 3 时一个都没删" || bad "P122 exit 3 却删了东西"
  rm -rf -- "$ar"
  HY_TEST_REPO="$MAIN_ROOT"

  # ── ⑫ tmux 侧残留（P122/D57 缺口 A）：默认只报不动；--tmux-sockets 才清；default 永不触碰
  if command -v python3 >/dev/null 2>&1; then
    local tmds="$D/tmux-sock"
    python3 - "$tmds/stale-a" "$tmds/stale-b" "$tmds/default" <<'PY' >/dev/null 2>&1
import socket, sys
for p in sys.argv[1:]:
    s = socket.socket(socket.AF_UNIX); s.bind(p); s.close()
PY
    touch -d '2 hours ago' "$tmds/stale-a" "$tmds/stale-b" "$tmds/default"
    local bystander orphan; sleep 600 & bystander=$!; sleep 600 & orphan=$!
    printf '%s\t%s\n' "$orphan" "$tmds/gone-socket" >"$D/fake-servers"
    out="$(TMPDIR="$D" _hy "" --status 2>&1)"
    assert_out "$out" "孤儿私有 server 1 个" "P122 status 报孤儿私有 server 计数"
    assert_out "$out" "陈旧 socket 2 个" "P122 status 报陈旧 socket 计数（default 不算）"
    out="$(TMPDIR="$D" _hy "$(_hyflip tmuxtouch)" --sweep --age 0 2>&1)"; rc=$?
    [ -S "$tmds/stale-a" ] && [ -S "$tmds/stale-b" ] && ok "P122 sweep 默认不动 tmux 残留" || bad "P122 没给 --tmux-sockets 就动了 stale socket"
    [ -S "$tmds/default" ] && ok "P122 default socket 永不触碰" || bad "P122 default socket 被删了"
    kill -0 "$orphan" 2>/dev/null && ok "P122 没给 --tmux-sockets 时孤儿 server 不动" || bad "P122 没给开关就杀了孤儿 server"
    out="$(TMPDIR="$D" _hy "" --sweep --age 0 --tmux-sockets 2>&1)"; rc=$?
    [ "$rc" = 0 ] && ok "P122 --tmux-sockets 清扫退出 0" || bad "P122 --tmux-sockets 退出 $rc"
    [ ! -e "$tmds/stale-a" ] && [ ! -e "$tmds/stale-b" ] && ok "P122 --tmux-sockets 清掉陈旧 socket" || bad "P122 陈旧 socket 没清掉"
    [ -S "$tmds/default" ] && ok "P122 清扫后 default 仍在" || bad "P122 清扫动了 default"
    local _j=0; while [ "$_j" -lt 50 ] && kill -0 "$orphan" 2>/dev/null; do sleep 0.1; _j=$((_j + 1)); done
    kill -0 "$orphan" 2>/dev/null && bad "P122 孤儿 server 未被 TERM" || ok "P122 孤儿 server 被 TERM（只对判定的 pid）"
    kill -0 "$bystander" 2>/dev/null && ok "P122 未被判定的 pid 不受影响" || bad "P122 伤到了没被判定的 pid"
    assert_out "$out" "pid=$orphan" "P122 清扫时点名 pid"
    kill -KILL "$bystander" "$orphan" 2>/dev/null || true
    wait "$bystander" "$orphan" 2>/dev/null || true
  else
    printf '  \033[2m(skip)\033[0m P122 tmux 夹具：本机没有 python3（建不出真 socket）\n'
  fi

  # ── ⑬ 台账 repo= 归因（P122）：带 owner 标记的 teamsmith-* 用 run 台账证明归属
  local frun="fr9" froot="$D/teamsmith-ledgerforeign.G9"
  mkdir -p "$froot"; touch -d '2 hours ago' "$froot"
  printf 'kind=selftest\npid=999997\nstart=0\nrun=%s\n' "$frun" >"$froot/.teamsmith-tmp"
  printf '# teamsmith temp ledger run=%s owner=1 started=0 repo=/some/other/project\n' "$frun" >"$D/.teamsmith-tmp-ledger.$frun"
  # path/run 都与标记精确匹配，只有 repo 不同；判定不能靠缺条目碰巧通过。
  printf '%s\t999997\t0\tselftest\t0\t%s\n' "$froot" "$frun" >>"$D/.teamsmith-tmp-ledger.$frun"
  out="$(TMPDIR="$D" _hy "$(_hyflip ledgerrepo)" --status 2>&1)"; rc=$?
  [ "$rc" = 0 ] && ok "P122 台账归因：status 退出 0" || bad "P122 台账归因 status 退出 $rc"
  if printf '%s\n' "$out" | grep -qxF "  $froot"; then
    bad "P122 台账别家的根被列成了根（应该在“归属未证/别家”段）"
  else
    ok "P122 台账别家的根只出现在点名段"
  fi
  out="$(TMPDIR="$D" _hy "$(_hyflip ledgerrepo)" --sweep --age 0 2>&1)"; rc=$?
  if [ "$break_stage" = "ledgerrepo" ]; then
    if [ "$rc" = "0" ] && [ ! -d "$froot" ]; then
      bad "P122 红侧：绕过仓库比较后 rc=0 且异仓根被删（翻转预期，必须被守门抓到）"
    else
      bad "P122 红侧未形成预期删除（rc=$rc，目录仍在），不得记作成功"
    fi
  else
    [ "$rc" = "3" ] && [ -d "$froot" ] && ok "P122 只有异仓目录：rc=3、目录保留" \
      || bad "P122 只有异仓目录时结果错误（rc=$rc，期望 3 且保留）"
  fi
  assert_out "$out" "[foreign] $froot" "P122 path/run 完整匹配时仍必须仅因仓库不同点名 foreign"
  rm -rf -- "$froot" "$D/.teamsmith-tmp-ledger.$frun"

  # ── ⑭ P313：已删除但仍被持有的文件（df 与 du 的差额）
  #    两个方向都要：有人持有已删文件 → 读数必须 >0（归属本项目的那一个进 --sweep 的计划）；
  #    没人持有 → 读数必须恰好 0（「0 就是 0，不是读不到」）。红侧 break=held：这条读数回到
  #    旧形状（不存在）→ 正方向断言必须红，而 0 方向仍绿。红侧 break=heldpath：计划行退回
  #    「只印 argv」的旧形状 → 「计划行点名目标路径」那条断言必须红（V58 F1）。
  local hd="$D/p313-held" hpid_own hpid_for hpid_live hpid_launcher hwait hout hn np nb nf
  hd="$D/p313-held"; mkdir -p "$hd" "$hd/teamsmith-heldforeign.Z9"
  # ① 的目标文件套在一串长目录名下：计划行要印**完整**路径（V58 实测 argv 里 171 字符的路径被
  #    截在 140 字节），而持有者自己的 argv（`exec sleep 60`）里一个路径字符都没有。
  local hown="$hd/teamsmith-held-$(_hy_ns).H1/run-tmp-a-very-long-dir-name-for-the-v58-path-clause/fixture-stuck-1.log"
  mkdir -p "$(dirname "$hown")" "$hd/teamsmith-held-$(_hy_ns).H1"
  printf '%02048d\n' 0 >"$hown"
  printf '%01024d\n' 0 >"$hd/teamsmith-heldforeign.Z9/x.log"
  printf '%03072d\n' 0 >"$hd/teamsmith-held-$(_hy_ns).H1/live.log"
  # 三个持有者，形状就是现场那三种：
  #   ① 孤儿（= 被打断的运行留下的）：中间短命 shell 起心跳后立刻退 → 心跳被 init 收养，父进程已不在；
  #   ② 活着的（= 某个正在跑的夹具在用）：父链就是本脚本 → **不许**进建议；
  #   ③ 别家的（根名不带本项目 ns）：只进合计。
  # 等它们的外壳退场，好让 ① 的原父进程消失；可由 PID 1 或其它收养进程接管。
  ( hwait=""; bash -c 'exec 3<"$1"; rm -f "$1"; exec sleep 60' _ "$hown" &
    hwait=$!; printf '%s\n' "$hwait" >"$hd/own.pid" ) &
  hpid_launcher=$!
  ( bash -c 'exec 3<"$1"; rm -f "$1"; exec sleep 60' _ "$hd/teamsmith-heldforeign.Z9/x.log" &
    printf '%s\n' "$!" >"$hd/for.pid" ) &
  ( exec 3<"$hd/teamsmith-held-$(_hy_ns).H1/live.log"; rm -f "$hd/teamsmith-held-$(_hy_ns).H1/live.log"; exec sleep 60 ) &
  hpid_live=$!
  local _w=0
  while [ "$_w" -lt 40 ]; do
    [ -s "$hd/own.pid" ] && [ -s "$hd/for.pid" ] && break
    sleep 0.05; _w=$((_w + 1))
  done
  hpid_own="$(cat "$hd/own.pid" 2>/dev/null || true)"
  hpid_for="$(cat "$hd/for.pid" 2>/dev/null || true)"
  _w=0
  local ppid_now
  while [ "$_w" -lt 40 ]; do
    _ho_parent_alive "$hpid_launcher" || break
    sleep 0.05; _w=$((_w + 1))
  done
  ppid_now="$(awk '{ sub(/^.*\) /, ""); print $2 }' "/proc/${hpid_own:-0}/stat" 2>/dev/null || true)"
  case "$ppid_now" in
    ''|*[!0-9]*)
      bad "P313 夹具：读不到子进程状态，不能宣称孤儿场景已形成" ;;
    1)
      ok "P313 夹具：原启动者已退出且由 PID 1 收养，命中产品的孤儿例外" ;;
    *)
      if _ho_parent_alive "$ppid_now"; then
        bad "P313 夹具：当前收养进程 $ppid_now 仍存活，按产品判据不是孤儿，未形成场景"
      else
        ok "P313 夹具：原启动者已退出，当前父进程也不满足存活，孤儿判据成立"
      fi ;;
  esac
  sleep 0.2
  # 旧默认根也在扫描面里（P309 之前的运行都写在 /tmp —— P313 的泄漏就在那里）。这一条只读根清单，
  # 不往 /tmp 里写任何东西；机器上真实的持有者会让计数变化，但不会让这条断言失准。
  hout="$(TMPDIR="$hd" _hy "" --status 2>&1)"
  case "$hout" in
    # 夹具的根在 run 临时根里，所以「它的基」是 run 根（真实运行时是 /var/tmp —— 验证者的副本就套在那里）。
    # 断言三件：解析出的根在最前、基在中间、旧默认根 /tmp 在最后。
    *"扫描的根：$hd · "*" · /tmp"*)
      ok "P313 status：扫描面 = 解析出的根 + 它的基（/var/tmp 那一层，验证者副本在那里）+ 旧默认根（/tmp）" ;;
    *) bad "P313 status：扫描面没有点名基与旧默认根（$(printf '%s' "$hout" | grep -F '扫描的根' | head -1)）" ;;
  esac
  # 只有下面的计数断言限制扫描根；上面的默认范围仍走运行文件自己的 _ho_roots。
  HY_TEST_LIMIT_HELD=1
  printf '%s\n' "$hd" >"$D/held-roots"
  hout="$(TMPDIR="$hd" _hy "$(_hyflip held)" --status 2>&1)"
  hn="$(printf '%s\n' "$hout" | sed -n 's/^  合计：\([0-9][0-9]*\) 个进程 · .*（\([0-9][0-9]*\) B）· \([0-9][0-9]*\) 个已删文件$/\1 \2 \3/p' | head -1)"
  np=""; nb=""; nf=""
  [ -n "$hn" ] && read -r np nb nf <<<"$hn"
  if [ "${np:-0}" -ge 3 ] 2>/dev/null && [ "${nb:-0}" -ge 6144 ] 2>/dev/null; then
    ok "P313 status：有人持有已删文件时读数 >0（${np} 个进程 · ${nb} B · ${nf} 个文件）"
  else
    bad "P313 status：持有已删文件时读数是 [$hn]（期望 ≥3 个进程 / ≥6144 B）—— 这一项就是 df 与 du 的差额"
  fi
  assert_out "$hout" "可归属本项目（删除目标所在路径里有一层是本项目的运行根" "P313 status：把「可归属本项目」的持有者数单独报出来"
  assert_out "$hout" "其中父进程已不在（被打断的运行留下的孤儿）：1 个进程" "P313 status：把「父进程已不在」的那部分单独报出来（孤儿才是泄漏）"
  case "$hout" in
    *"[suggest-kill]"*) bad "P313 status：点了建议结束的 pid（status 只报总量）" ;;
    *) ok "P313 status：只报总量，不点名 pid（别家的 pid 不进这一面）" ;;
  esac
  hout="$(TMPDIR="$hd" _hy "$(_hyflip held heldpath)" --sweep --age 0 2>&1)"
  assert_out "$hout" "[suggest-kill] pid=$hpid_own" "P313 sweep：可归属本项目 + 父进程已不在的持有者进「建议结束」的计划（点名 pid）"
  # F1 / V58：「计划行要点名目标路径」—— 这个持有者的 argv 里没有路径（`exec sleep` + fd），
  # 路径只能来自扫描时的 fpath[]；长路径要完整印。
  case "$(tr '\0' ' ' <"/proc/$hpid_own/cmdline" 2>/dev/null || true)" in
    *"$hown"*) bad "P313 sweep：夹具失效 —— 持有者的 argv 里带了路径（红侧测不到「argv 里没有路径」）" ;;
    *) ok "P313 sweep：红侧持有者的 argv 里没有路径（exec sleep + fd 持有已删文件）" ;;
  esac
  assert_out "$hout" "目标：$hown" "P313 sweep：计划行点名被持有的目标路径（长路径完整印，不从 argv 顶替）"
  case "$hout" in
    *"[suggest-kill] pid=$hpid_for"*) bad "P313 sweep：点了别家的持有者 pid（只许合计里计数）" ;;
    *) ok "P313 sweep：别家的持有者只进合计，不点名 pid" ;;
  esac
  case "$hout" in
    *"pid=$hpid_live"*) bad "P313 sweep：把一个父链还在的持有者列为建议结束（那是别人正在跑的夹具）" ;;
    *) ok "P313 sweep：父链还在的持有者不进建议（活着的运行在用它们）" ;;
  esac
  kill -0 "$hpid_own" 2>/dev/null && kill -0 "$hpid_for" 2>/dev/null && kill -0 "$hpid_live" 2>/dev/null \
    && ok "P313 sweep：计划就是计划（三个持有者都还活着，脚本没发信号）" \
    || bad "P313 sweep：sweep 对持有者动了手（只许给计划）"
  kill -KILL "$hpid_own" "$hpid_for" "$hpid_live" 2>/dev/null || true
  wait "$hpid_own" "$hpid_for" "$hpid_live" 2>/dev/null || true
  hout="$(TMPDIR="$hd" _hy "" --status 2>&1)"
  HY_TEST_LIMIT_HELD=0
  rm -f "$D/held-roots"
  hn="$(printf '%s\n' "$hout" | sed -n 's/^  合计：\([0-9][0-9]*\) 个进程 · .*（\([0-9][0-9]*\) B）· \([0-9][0-9]*\) 个已删文件$/\1 \2 \3/p' | head -1)"
  if [ "$hn" = "0 0 0" ]; then
    ok "P313 status：没有持有时读数恰好 0（0 个进程 · 0 B · 0 个文件）"
  else
    bad "P313 status：没有持有时读数是 [$hn]（期望「0 0 0」）"
  fi
  rm -rf -- "$hd"

  printf '\n\033[1m== 结果 ==\033[0m  ✓ %d  ✗ %d\n' "$PASS" "$FAIL"
  [ "$FAIL" -eq 0 ] && { printf '\033[32mtmp-hygiene.sh 自检全绿\033[0m\n'; return 0; }
  printf '\033[31mtmp-hygiene.sh 自检有失败项（break=%s）\033[0m\n' "${break_stage:-none}"
  return 1
}
assert_out() { case "$1" in *"$2"*) ok "$3" ;; *) bad "$3（输出里找不到 [$2]）" ;; esac; }

# ---------------------------------------------------------------- 维护入口
case "${1:-}" in
  --status)  shift; cmd_status "$@" ;;
  --lint)    shift; cmd_lint "$@" ;;
  --docs-check) shift; cmd_docs_check "$@" ;;
  --sweep)   shift; cmd_sweep "$@" ;;
  --self-test) shift; _hy_selftest "$@" ;;
  -h|--help|"") _usage ;;
  *) printf 'tmp-hygiene-checks: 不认识的参数 [%s]\n' "$1" >&2; _usage >&2; exit 2 ;;
esac
