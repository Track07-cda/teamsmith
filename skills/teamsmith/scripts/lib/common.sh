#!/usr/bin/env bash
# teamsmith · 公共库：配置解析、路径推导、tmux/git 辅助、守卫。
# 由 scripts/team 与各 cmd-*.sh source；不要直接执行。
# 约定：所有函数名以 team_ 前缀；不依赖 jq / python / node。

TEAM_VERSION="0.5.2"

# ---------------------------------------------------------------- 输出
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_RESET=$'\033[0m'; C_BOLD=$'\033[1m'; C_DIM=$'\033[2m'
  C_RED=$'\033[31m'; C_GRN=$'\033[32m'; C_YEL=$'\033[33m'; C_CYA=$'\033[36m'
else
  C_RESET=; C_BOLD=; C_DIM=; C_RED=; C_GRN=; C_YEL=; C_CYA=
fi

team_info() { printf '%s\n' "$*"; }
team_ok()   { printf '%s✓%s %s\n' "$C_GRN" "$C_RESET" "$*"; }
team_warn() { printf '%s!%s %s\n' "$C_YEL" "$C_RESET" "$*" >&2; }
team_err()  { printf '%s✗%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }
team_die()  { team_err "$*"; exit 1; }
team_hdr()  { printf '%s%s%s\n' "$C_BOLD" "$*" "$C_RESET"; }
team_dim()  { printf '%s%s%s\n' "$C_DIM" "$*" "$C_RESET"; }

team_usage_die() { team_err "$*"; printf 'run: %s help\n' "$TEAM_CLI" >&2; exit 2; }

# ---------------------------------------------------------------- skill 目录
# 解析 symlink 链，得到 skill 根目录（无论本文件被 source 还是被 -e 加载）。
team_skill_dir() {
  local src="${BASH_SOURCE[0]}" dir root
  while [ -L "$src" ]; do
    dir="$(cd -P "$(dirname "$src")" && pwd)" || return 1
    src="$(readlink "$src")"
    case "$src" in /*) ;; *) src="$dir/$src" ;; esac
  done
  root="$(cd -P "$(dirname "$src")/../.." && pwd)" || return 1
  printf '%s\n' "$root"
}

# ---------------------------------------------------------------- git 路径
team_git() { command git -C "${TEAM_CWD:-$PWD}" "$@"; }
# 仓库级操作（worktree add/merge/push/branch）一律锚定主工作树，避免从 worktree 调用时作用域错位
team_git_main() { command git -C "$TEAM_MAIN_ROOT" "$@"; }

team_is_git_repo() { team_git rev-parse --show-toplevel >/dev/null 2>&1; }

# 当前工作树顶层（在 linked worktree 里就是那个 worktree）
team_worktree_top() { team_git rev-parse --show-toplevel 2>/dev/null; }   # 留：查不到=空答案（不是故障）

# 主工作树顶层（worktree 的 `.git` 文件指向主仓库的 .git 目录）
team_main_root() {
  local common d root
  common="$(team_git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || return 1   # 留：查不到=空答案（不是故障）
  [ -n "$common" ] || return 1
  d="$(dirname "$common")"
  root="$(cd "$d" && pwd)" || return 1
  printf '%s\n' "$root"
}

# ---------------------------------------------------------------- 项目命名空间（ns）
# P287（change: gate-lock-external-deletion）：运行**自己的**东西必须能证明「是本项目的」。
# 事故（D184，2026-10-15）：另一个项目的清理命令里带了一条 `rm -rf /tmp/teamsmith-smoke.*`，
# 删掉了当时**正在跑**的门禁的工作根与锁文件 —— 只靠共享前缀（teamsmith-）区分不了归属，
# 而任何装了 teamsmith 的项目都会很自然地写这条命令。
#   ns = <slug>-<hash8>：slug 取 TEAM_PROJECT（有则用）否则**主检出**目录名，只保留 [A-Za-z0-9_]、
#   截断 24；hash8 = 主检出 realpath 的 sha256 前 8 位。
# 主检出 = dirname(`git rev-parse --path-format=absolute --git-common-dir`)，在**本文件所在的仓库**里
# 解析 —— 与 tmp-root 台账头的 repo= 是同一条（所有 worktree 因此共用一个 ns，两个项目装在同一台
# 机器上不会撞）。git 不可用（无 git 的检出）→ 退到 skill 自己的仓库根。
# 纯函数：不读配置、不创建任何东西、没有 git / 没有 sha256 工具也不报错。
team_hash8() { # <字符串> → sha256 前 8 位十六进制（三种工具都缺 → 00000000）
  local sum=""
  if command -v sha256sum >/dev/null 2>&1; then
    sum="$(printf '%s' "$1" | sha256sum 2>/dev/null | cut -c1-8)"   # 留：本机可能没这项能力，按回退走
  elif command -v shasum >/dev/null 2>&1; then
    sum="$(printf '%s' "$1" | shasum -a 256 2>/dev/null | cut -c1-8)"   # 留：本机可能没这项能力，按回退走
  elif command -v openssl >/dev/null 2>&1; then
    sum="$(printf '%s' "$1" | openssl dgst -sha256 2>/dev/null | awk '{print $NF}' | cut -c1-8)"   # 留：本机可能没这项能力，按回退走
  fi
  case "$sum" in ''|*[!0-9a-f]*) sum=00000000 ;; esac
  printf '%s\n' "$sum"
}

team_project_ns() {
  local lib g main slug
  if [ "${TEAM_IDENTITY_LOCKED:-0}" = "1" ] && [ -n "${TEAM_MAIN_ROOT:-}" ]; then
    # 普通 CLI / 独立清理器：项目身份来自调用工作树，安装目录只提供代码。
    main="$TEAM_MAIN_ROOT"
  else
    # 源码套件直接 source 本库、没有项目上下文：保留原维护检出作用域。
    lib="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    g=""
    [ -n "$lib" ] && g="$(git -C "$lib" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
    if [ -n "$g" ]; then
      main="$(dirname "$g")"
    elif [ -n "$lib" ]; then
      main="$(cd -P "$lib/../../../.." 2>/dev/null && pwd || printf '%s' "$lib")"   # 留：查不到=空答案（不是故障）
    else
      main="unknown"
    fi
  fi
  slug="${TEAM_PROJECT:-$(basename "$main")}"
  slug="$(printf '%s' "$slug" | tr -c 'A-Za-z0-9_' '_')"
  slug="${slug:0:24}"
  [ -n "$slug" ] || slug=project
  printf '%s-%s\n' "$slug" "$(team_hash8 "$main")"
}

# ---------------------------------------------------------------- M50 · 读路径扫描缓存（进程内，判定不变）
# 实测现场（M50 任务书）：`team digest` 一次 1646 次 git 调用 / 85 秒 —— 不是 markdown 慢，是
# 每次辅助调用都重新解析仓库根（5 次 rev-parse）、每份报告都重新 fork 一次 `git rev-parse`
# 问「这个工作树在哪个分支」。这一层只把「同一进程里反复问同一个问题」改成「问一次，记住」；
# 判定逻辑（状态枚举、复验判定、待收尾规则、报告/记录的发现规则）一行不改 —— 每个缓存读者
# 都保留原实现作 *_direct / 直读落回路径，缓存与直读结果由 smoke 34 节逐字节对照钉住。
#
# 纪律：
#   · 生命周期 = 扫描纪元（_TEAM_SCAN_EPOCH）。一次性命令（digest/status/review/__panel-data/
#     board …）进程即纪元：首次用到时惰性加载；读重的入口（digest/status/panel-data/巡检拍）
#     开头 team_scan_warm 预热，之后所有 $(…) 子 shell 通过 fork 继承吃到热缓存
#     （子 shell 里的惰性加载只服务那一次调用 —— 写不进父进程，但也绝不会读到错值）。
#   · 长驻进程只有巡检循环：team_watch_once 每拍开头 team_scan_refresh 开新纪元，缓存绝不跨拍。
#   · 写路径当场失效：team_board_write / team_state_set / team_state_clear / 复验记录落盘 /
#     worktree 增删 都调 team_scan_invalidate —— 同一进程里「写完再读」永远读到新值。
#   · TEAM_SCAN_CACHE=0 整层关掉（全部落回直读实现）—— 它是等价性对照开关。

team_scan_cache_on() { # 关联数组可用（bash≥4）且没被显式关掉
  [ "${TEAM_SCAN_CACHE:-1}" = "0" ] && return 1
  [ "${BASH_VERSINFO[0]:-0}" -ge 4 ] || return 1
  return 0
}

_TEAM_SCAN_EPOCH=0
declare -a _TEAM_ENTRY_GIT=()          # 入口给首次配置读取的 Git 查询结果，不从环境继承
declare -A _TEAM_DIR_ROOTS_MEMO=()      # 进程级：目录 → "wt\tmain"（目录的 git 归属在进程内不变）
_TEAM_BOARD_EPOCH=-1; _TEAM_BOARD_EXISTS=0; _TEAM_BOARD_BROKEN=0; _TEAM_BOARD_COLS=""; _TEAM_BOARD_IDS_OUT=""
declare -A _TEAM_BOARD_ROW=(); declare -A _TEAM_BOARD_STATUS=()
_TEAM_WT_EPOCH=-1; _TEAM_WT_KEYS_NL=""
declare -A _TEAM_WT_BRANCH=(); declare -A _TEAM_WT_SEEN=()
_TEAM_REF_EPOCH=-1; _TEAM_REFS_TASK=""
declare -A _TEAM_REF_TIP=()
_TEAM_REV_EPOCH=-1
declare -A _TEAM_REV_EXISTS=(); declare -A _TEAM_REV_VERDICT=(); declare -A _TEAM_REV_VERDICT_ANY=(); declare -A _TEAM_REV_HEAD=(); declare -A _TEAM_REV_BRANCH=()
_TEAM_PROT_EPOCH=-1; _TEAM_PROT_TREES=""
_TEAM_CANDS_EPOCH=-1; _TEAM_CANDS_OUT=""
_TEAM_IGNORED_EPOCH=-1; _TEAM_IGNORED_OUT=""
declare -A _TEAM_STATE_EPOCH=(); declare -A _TEAM_STATE_KV=(); declare -A _TEAM_STATE_KEYS=()
declare -A _TEAM_WTREP_LOADED=(); declare -A _TEAM_WTREP_TRACKED=(); declare -A _TEAM_WTREP_DIRTY=(); declare -A _TEAM_WTREP_BROKEN=()
# 逐文件/逐 id 判定 memo（报告扫描的三层问题各只算一次）：
declare -A _TEAM_REP_TID=()      # 报告路径 → 任务 id（team_report_task_id）
declare -A _TEAM_TID_KNOWN=()    # id → 1|0（team_task_id_known）
declare -A _TEAM_REP_ISTASK=()   # 路径|id → 1|0（team_report_is_task）
declare -A _TEAM_REP_RANK=()     # 路径|id → 0|1|2（team_report_copy_rank）
declare -A _TEAM_RESOLVE_BRANCH=()  # id → 分支（team_resolve_branch 的默认解析；空串也 memo）
declare -A _TEAM_REV_NOTE=()      # id → team_review_record_note 行（记录抬头 + refs + state 的纯函数）
declare -A _TEAM_MEMO_PHASE=()    # id → 任务书 phase（team_task_phase；任务书内容纪元内不变）
_TEAM_PHASE_EPOCH=-1
declare -A _TEAM_PHASE_EXACT=()   # id → 1：phase 来自 <ID>.md 精确形（优先级标记）
declare -A _TEAM_ID_ESC=()       # id → ERE 转义串（team_regex_escape 是纯函数：进程级 memo，无失效问题）

team_scan_refresh() { # 开新纪元（长驻进程每拍开头调用；一次性命令不需要）
  _TEAM_SCAN_EPOCH=$((_TEAM_SCAN_EPOCH + 1))
  return 0
}

team_scan_invalidate() { # <board|state:<agent>|review|cands|git|all>：写路径当场失效对应缓存
  team_scan_cache_on || return 0
  case "${1:-all}" in
    board)   _TEAM_BOARD_EPOCH=-1; _TEAM_BOARD_BROKEN=0; _TEAM_CANDS_EPOCH=-1; _TEAM_IGNORED_EPOCH=-1
             _TEAM_REP_TID=(); _TEAM_TID_KNOWN=(); _TEAM_REP_ISTASK=(); _TEAM_REP_RANK=() ;;
    state:*)
      _TEAM_STATE_EPOCH[${1#state:}]=-1
      # state 的 task=/branch= 键参与报告副本归属与分支解析 → 相关 memo 一起失效
      _TEAM_CANDS_EPOCH=-1; _TEAM_REP_RANK=(); _TEAM_RESOLVE_BRANCH=(); _TEAM_REV_NOTE=() ;;
    review)  _TEAM_REV_EPOCH=-1; _TEAM_REV_NOTE=() ;;
    cands)   _TEAM_CANDS_EPOCH=-1; _TEAM_IGNORED_EPOCH=-1 ;;
    git)     _TEAM_REF_EPOCH=-1; _TEAM_WT_EPOCH=-1; _TEAM_PROT_EPOCH=-1; _TEAM_RESOLVE_BRANCH=(); _TEAM_REV_NOTE=() ;;
    *)       _TEAM_BOARD_EPOCH=-1; _TEAM_REV_EPOCH=-1; _TEAM_CANDS_EPOCH=-1; _TEAM_IGNORED_EPOCH=-1
             _TEAM_REF_EPOCH=-1; _TEAM_WT_EPOCH=-1; _TEAM_PROT_EPOCH=-1
             _TEAM_STATE_EPOCH=()
             _TEAM_REP_TID=(); _TEAM_TID_KNOWN=(); _TEAM_REP_ISTASK=(); _TEAM_REP_RANK=()
             _TEAM_RESOLVE_BRANCH=(); _TEAM_REV_NOTE=(); _TEAM_MEMO_PHASE=(); _TEAM_PHASE_EPOCH=-1; _TEAM_PHASE_EXACT=() ;;
  esac
  return 0
}

# ---- BOARD.md：列布局 + 全部行 + 状态列，一个纪元读一次（原实现是每次调用 fork 一次 awk）
_team_board_cache_load() { # 纪元内幂等；无 BOARD → _TEAM_BOARD_EXISTS=0（读者按原语义返回）
  [ "${_TEAM_BOARD_EPOCH:-}" = "$_TEAM_SCAN_EPOCH" ] && return 0
  _TEAM_BOARD_EPOCH="$_TEAM_SCAN_EPOCH"
  _TEAM_BOARD_ROW=(); _TEAM_BOARD_STATUS=()
  _TEAM_BOARD_COLS=""; _TEAM_BOARD_IDS_OUT=""; _TEAM_BOARD_EXISTS=0; _TEAM_BOARD_BROKEN=0
  unset _TEAM_BOARD_TASK_VIEW
  local f="${TEAM_DOCS_ABS:-}/BOARD.md" snapshot
  if [ -z "${TEAM_DOCS_ABS:-}" ] || { [ ! -e "$f" ] && [ ! -L "$f" ]; }; then
    _TEAM_BOARD_TASK_VIEW=""  # Missing is distinct from a readable board without a task header.
    return 0
  fi
  # `$(< file)` can abort the calling shell on an open error during expansion, even inside `if`.
  # Let cat report the read error as a command status; actual board readers can then handle it.
  if [ ! -f "$f" ] || ! snapshot="$(cat -- "$f")"; then
    _TEAM_BOARD_BROKEN=1
    return 0
  fi
  _TEAM_BOARD_EXISTS=1
  # Derive every view from the same bytes even if a board writer renames the file.
  # If the scoped parse fails, only its readers fall back to direct reads.
  _TEAM_BOARD_TASK_VIEW="$(_team_board_task_view_direct - <<< "$snapshot")" || unset _TEAM_BOARD_TASK_VIEW
  local idcol stcol k v
  _TEAM_BOARD_COLS="$(team_board_cols_direct - <<< "$snapshot")" || { _TEAM_BOARD_BROKEN=1; return 0; }
  read -r idcol _ _ _ _ stcol <<< "${_TEAM_BOARD_COLS:-2 3 4 5 6 7}"
  _TEAM_BOARD_IDS_OUT="$(team_board_ids_direct - "$idcol" <<< "$snapshot")" || { _TEAM_BOARD_BROKEN=1; return 0; }
  # 行文本里可能含制表符，分隔符用不可能出现在 markdown 里的 \x1f。
  # 原实现对同一个 id 取「第一个」匹配行（exit）：重复 key 只留第一行。
  while IFS=$'\x1f' read -r k v; do
    [ -n "$k" ] || continue
    [ -n "${_TEAM_BOARD_ROW[$k]+x}" ] || _TEAM_BOARD_ROW[$k]="$v"
  done < <(awk -v c="$idcol" 'BEGIN{FS="|"}
    /^\|/ { v=$(c); gsub(/^[[:space:]]+|[[:space:]]+$/,"",v); if (v!="") print v "\x1f" $0 }' <<< "$snapshot")
  while IFS=$'\x1f' read -r k v; do
    [ -n "$k" ] || continue
    [ -n "${_TEAM_BOARD_STATUS[$k]+x}" ] || _TEAM_BOARD_STATUS[$k]="$v"
  done < <(awk -v c="$idcol" -v sc="$stcol" 'BEGIN{FS="|"}
    /^\|/ { v=$(c); gsub(/^[[:space:]]+|[[:space:]]+$/,"",v); s=$(sc); gsub(/^[[:space:]]+|[[:space:]]+$/,"",s)
            if (v!="") print v "\x1f" s }' <<< "$snapshot")
  return 0
}

# ---- 工作树 → 分支（`git worktree list --porcelain` 一次全列；原来是每份报告文件一次 rev-parse）
_team_wt_cache_load() {
  [ "${_TEAM_WT_EPOCH:-}" = "$_TEAM_SCAN_EPOCH" ] && return 0
  _TEAM_WT_EPOCH="$_TEAM_SCAN_EPOCH"
  _TEAM_WT_BRANCH=(); _TEAM_WT_SEEN=(); _TEAM_WT_KEYS_NL=""
  [ -n "${TEAM_MAIN_ROOT:-}" ] || return 0
  team_have_cmd git || return 0
  local line wt="" k n
  while IFS= read -r line; do
    case "$line" in
      "worktree "*)
        wt="${line#worktree }"
        _TEAM_WT_KEYS_NL="${_TEAM_WT_KEYS_NL}${wt}"$'\n' ;;
      "HEAD "*|bare|"locked "*|locked) ;;
      detached)
        [ -n "$wt" ] && { _TEAM_WT_BRANCH[$wt]="HEAD"; _TEAM_WT_SEEN[$wt]=1; } ;;
      "branch refs/heads/"*)
        [ -n "$wt" ] && { _TEAM_WT_BRANCH[$wt]="${line#branch refs/heads/}"; _TEAM_WT_SEEN[$wt]=1; } ;;
      prunable*)
        # 目录可能已不在：不缓存，调用方落回直读（与旧的 rev-parse 失败路径逐字节一致）
        [ -n "$wt" ] && _TEAM_WT_SEEN[$wt]=0 ;;
    esac
  done < <(git -C "$TEAM_MAIN_ROOT" worktree list --porcelain 2>/dev/null || true)   # 留：loader 不许弄死进程（纪律见 452 行）
  # 路径写法别名：worktree list 打的是 git 的路径写法，调用方拿的是 TEAM_MAIN_ROOT 拼出来的
  # 写法（可能穿符号链接）。两种写法都注册进表；仍然 miss 的永远可以落回直读，绝不允许给错答案。
  local extra=""
  while IFS= read -r k; do
    [ -n "$k" ] || continue
    [ "${_TEAM_WT_SEEN[$k]:-}" = "1" ] || continue
    n="$(team_identity_norm_dir "$k")"
    if [ "$n" != "$k" ] && [ -z "${_TEAM_WT_SEEN[$n]:-}" ]; then
      _TEAM_WT_BRANCH[$n]="${_TEAM_WT_BRANCH[$k]}"; _TEAM_WT_SEEN[$n]=1; extra="${extra}${n}"$'\n'
    fi
  done <<< "$_TEAM_WT_KEYS_NL"
  _TEAM_WT_KEYS_NL="${_TEAM_WT_KEYS_NL}${extra}"
  return 0
}

team_worktree_branch() { # <worktree> → 分支短名（detached → HEAD；判不出/不存在 → 空）。M50：进程内缓存
  team__worktree_branch "$1"; printf '%s\n' "$_R"
}

team__worktree_branch() { # <worktree> → _R = 分支短名（M50 进程内变体）
  local wt="$1" b
  if team_scan_cache_on; then
    _team_wt_cache_load
    if [ "${_TEAM_WT_SEEN[$wt]:-}" = "1" ]; then _R="${_TEAM_WT_BRANCH[$wt]:-}"; return 0; fi
    b="$(git -C "$wt" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
    # 同一纪元内 git 会给同一个答案（含「判不出」的空串）—— 负结果也 memo
    _TEAM_WT_BRANCH[$wt]="$b"; _TEAM_WT_SEEN[$wt]=1; _TEAM_WT_KEYS_NL="${_TEAM_WT_KEYS_NL}${wt}"$'\n'
    _R="$b"
    return 0
  fi
  _R="$(git -C "$wt" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
}

team_worktree_of() { # <绝对路径> → 它所在的工作树（已知工作树的最长前缀命中；都不含 → 空）
  local p="$1" k best=""
  team_scan_cache_on || return 0
  _team_wt_cache_load
  while IFS= read -r k; do
    [ -n "$k" ] || continue
    [ "${_TEAM_WT_SEEN[$k]:-}" = "1" ] || continue
    case "$p" in
      "$k"|"$k/"*) [ "${#k}" -gt "${#best}" ] && best="$k" ;;
    esac
  done <<< "$_TEAM_WT_KEYS_NL"
  printf '%s\n' "$best"
}

# ---- 本地分支 tip（`for-each-ref` 一次全列；原来是每条待复验记录一次 for-each-ref + verify）
_team_ref_cache_load() {
  [ "${_TEAM_REF_EPOCH:-}" = "$_TEAM_SCAN_EPOCH" ] && return 0
  _TEAM_REF_EPOCH="$_TEAM_SCAN_EPOCH"
  _TEAM_REF_TIP=(); _TEAM_REFS_TASK=""
  [ -n "${TEAM_MAIN_ROOT:-}" ] || return 0
  team_have_cmd git || return 0
  local ref sha
  while IFS=' ' read -r ref sha; do
    [ -n "$ref" ] || continue
    _TEAM_REF_TIP[$ref]="$sha"
    # for-each-ref 的输出本来就按 refname 排序：任务分支清单按到达顺序拼接，次序与旧实现一致
    case "$ref" in "${TEAM_TASK_BRANCH_PREFIX:-task}/"*) _TEAM_REFS_TASK="${_TEAM_REFS_TASK}${ref}"$'\n' ;; esac
  done < <(git -C "$TEAM_MAIN_ROOT" for-each-ref --format='%(refname:short) %(objectname)' refs/heads/ 2>/dev/null || true)   # 留：查不到=空答案（不是故障）
  return 0
}

team_ref_task_branches() { # → 本地任务分支逐行（`for-each-ref refs/heads/<task前缀>/` 的缓存版，同序）
  if team_scan_cache_on; then
    _team_ref_cache_load
    printf '%s' "$_TEAM_REFS_TASK"
    return 0
  fi
  git -C "$TEAM_MAIN_ROOT" for-each-ref --format='%(refname:short)' "refs/heads/$TEAM_TASK_BRANCH_PREFIX/"
}

team_branch_tip() { team__branch_tip "$1"; printf '%s\n' "$_R"; }   # 打印版（语义与原实现逐字节一致）

team__branch_tip() { # <分支短名/rev> → _R = tip sha（解析不到 → 空）。M50：本地分支走 refs 缓存，其余落回直读
  local b="$1"
  _R=""
  if team_scan_cache_on; then
    _team_ref_cache_load
    if [ -n "${_TEAM_REF_TIP[$b]:-}" ]; then _R="${_TEAM_REF_TIP[$b]}"; return 0; fi
    # 缓存未命中：tag/sha/HEAD/远端 ref 或「不存在」—— 落回同一个 git 问法（答案逐字节一致）
  fi
  _R="$(git -C "$TEAM_MAIN_ROOT" rev-parse --verify --quiet "$b^{commit}" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
}

team_ref_tip() { # <分支短名> → commit sha（不存在 → 空）。`rev-parse --verify --quiet <b>^{commit}` 的缓存版
  local b="$1"
  [ -n "$b" ] || return 0
  if team_scan_cache_on; then
    _team_ref_cache_load
    [ -n "${_TEAM_REF_TIP[$b]:-}" ] && printf '%s\n' "${_TEAM_REF_TIP[$b]}"
    return 0
  fi
  git -C "$TEAM_MAIN_ROOT" rev-parse --verify --quiet "$b^{commit}" 2>/dev/null || return 0   # 留：查不到=空答案（不是故障）
}

# ---- 复验记录抬头（判定 / 被验 HEAD / 被验分支）：一个纪元三场批量扫描（grep -Z/-H 或 awk 一次过
#      全部 reviews/*.md），替代每条记录一次的 grep fork。每条正则/字段规则与原函数逐字一致。
_team_rev_cache_load() {
  [ "${_TEAM_REV_EPOCH:-}" = "$_TEAM_SCAN_EPOCH" ] && return 0
  _TEAM_REV_EPOCH="$_TEAM_SCAN_EPOCH"
  _TEAM_REV_EXISTS=(); _TEAM_REV_VERDICT=(); _TEAM_REV_VERDICT_ANY=(); _TEAM_REV_HEAD=(); _TEAM_REV_BRANCH=()
  local d="${TEAM_DOCS_ABS:-}/reviews"
  { [ -n "${TEAM_DOCS_ABS:-}" ] && [ -d "$d" ]; } || return 0
  compgen -G "$d/*.md" >/dev/null || return 0
  local f m g
  # 文件存在性按目录实情记（两个判定读者一个有 missing 语义，不能只靠「有判定行」推断）
  for g in "$d"/*.md; do
    [ -f "$g" ] || continue
    g="${g##*/}"; _TEAM_REV_EXISTS[${g%.md}]=1
  done
  # -m1 = 每个文件只取第一个命中（与逐文件 grep -m1 一致）；-Z 让文件名以 NUL 结尾（路径里可以有 : 空格）
  # 两种判定正则各扫一遍：cmd-review 读者是 [A-Z]+，common 的 team_review_verdict 是 [A-Za-z]+，
  # 首命中位置可能不同（**Pass** 在前 **FAIL** 在后时两个读者答案不同）—— 缓存必须分别复刻。
  while IFS= read -r -d '' f && IFS= read -r m; do
    f="${f##*/}"; f="${f%.md}"
    m="${m//\*/}"; m="${m#判定: }"
    _TEAM_REV_VERDICT[$f]="$m"
  done < <(grep -ZHm1 -oE '判定: \*\*[A-Z]+\*\*' "$d"/*.md 2>/dev/null || true)   # 留：查不到=空答案（不是故障）
  while IFS= read -r -d '' f && IFS= read -r m; do
    f="${f##*/}"; f="${f%.md}"
    m="${m//\*/}"; m="${m#判定: }"
    _TEAM_REV_VERDICT_ANY[$f]="$m"
  done < <(grep -ZHm1 -oE '判定: \*\*[A-Za-z]+\*\*' "$d"/*.md 2>/dev/null || true)   # 留：查不到=空答案（不是故障）
  while IFS= read -r -d '' f && IFS= read -r m; do
    f="${f##*/}"; f="${f%.md}"
    m="${m#HEAD: \`}"; m="${m%\`}"
    _TEAM_REV_HEAD[$f]="$m"
  done < <(grep -ZHm1 -oE 'HEAD: `[0-9a-f]{7,40}`' "$d"/*.md 2>/dev/null || true)   # 留：查不到=空答案（不是故障）
  # 原实现：awk 每个文件第一条 /^时间: / 且含「分支: `」的行，取反引号前段
  while IFS=$'\x1f' read -r f m; do
    f="${f##*/}"; f="${f%.md}"
    _TEAM_REV_BRANCH[$f]="$m"
  done < <(awk -F'分支: `' 'FNR==1{done=0} !done && /^时间: / && NF>1 { split($2,a,"`"); print FILENAME "\x1f" a[1]; done=1 }' "$d"/*.md 2>/dev/null || true)   # 留：查不到=空答案（不是故障）
  return 0
}

# ---- 保护分支最近 N 个提交的 tree 集合（squash 合并启发式的被判对象；一个纪元一次 git log）
_team_prot_trees_load() {
  [ "${_TEAM_PROT_EPOCH:-}" = "$_TEAM_SCAN_EPOCH" ] && return 0
  _TEAM_PROT_EPOCH="$_TEAM_SCAN_EPOCH"; _TEAM_PROT_TREES=""
  [ -n "${TEAM_MAIN_ROOT:-}" ] || return 0
  _TEAM_PROT_TREES="$(git -C "$TEAM_MAIN_ROOT" log --format=%T --max-count="${TEAM_SQUASH_LOOKBACK:-200}" "$TEAM_PROTECTED_BRANCH" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  return 0
}

# ---- 工作树 reports 目录的「已跟踪集合 + 与 HEAD 不同集合」：每个工作树一个纪元两次 git，
#      替代每份报告三次（rev-parse + ls-files --error-unmatch + diff --quiet）。
_team_wtrep_load() { # <wt>
  local wt="$1" p
  [ "${_TEAM_WTREP_LOADED[$wt]:-}" = "$_TEAM_SCAN_EPOCH" ] && return 0
  _TEAM_WTREP_LOADED[$wt]="$_TEAM_SCAN_EPOCH"
  while IFS= read -r p; do
    [ -n "$p" ] && _TEAM_WTREP_TRACKED["$wt|$p"]=1
  done < <(git -C "$wt" ls-files -- "${TEAM_DOCS_DIR:-docs/team}/reports" 2>/dev/null || true)   # 留：查不到=空答案（不是故障）
  if p="$(git -C "$wt" diff --name-only HEAD -- "${TEAM_DOCS_DIR:-docs/team}/reports" 2>/dev/null)"; then   # 留：查不到=空答案（不是故障）
    local _one
    while IFS= read -r _one; do
      [ -n "$_one" ] && _TEAM_WTREP_DIRTY["$wt|$_one"]=1
    done <<< "$p"
  else
    # diff 失败（例如 HEAD 未出生）：原实现对每份文件都判「不算已提交」—— 用哨兵复刻
    _TEAM_WTREP_BROKEN[$wt]=1
  fi
  return 0
}

# ---- agent state 文件（<state>/<agent>.env）：一个纪元读一次（bash 内建读，无 grep fork）。
#      与原实现的两个已知差异都按原语义复刻：重复键取第一个（grep|head -1）；值为空时回落默认值。
_team_state_cache_load() { # <agent>
  local a="$1"
  [ "${_TEAM_STATE_EPOCH[$a]:-}" = "$_TEAM_SCAN_EPOCH" ] && return 0
  _TEAM_STATE_EPOCH[$a]="$_TEAM_SCAN_EPOCH"
  # 重载（文件被外部改了）：先清掉这个 agent 的旧键，键集以新文件为准
  local k
  for k in ${_TEAM_STATE_KEYS[$a]:-}; do unset '_TEAM_STATE_KV['"$a|$k"']'; done
  _TEAM_STATE_KEYS[$a]=""
  local f="${TEAM_STATE_DIR:-}/$a.env" line
  [ -n "${TEAM_STATE_DIR:-}" ] && [ -f "$f" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in *=*) ;; *) continue ;; esac
    k="${line%%=*}"
    [ -n "${_TEAM_STATE_KV[$a|$k]+x}" ] && continue   # 第一个命中赢
    _TEAM_STATE_KV["$a|$k"]="${line#*=}"
    _TEAM_STATE_KEYS[$a]="${_TEAM_STATE_KEYS[$a]}$k "
  done < "$f" 2>/dev/null || true   # 重定向失败（读不了的 state 文件）：与直读的 grep -s 同语义——空
  return 0
}

# ---- 预热：读重命令的入口（父 shell）调一次，之后所有 $(…) 子 shell 吃热缓存
team_scan_warm() { # [--reports]：两档预热，按命令的真实读取面付账（M50 A/B 实测定案）
  #   无参（宽度档，~0.2s）：board/worktree/refs/reviews/state 五个 breadth loader。
  #     给 status/roster 这类「每 agent 读一轮、但不逐份迭代报告」的中等命令 —— 子壳读者经 fork
  #     继承热缓存，不再每个 $(…) 各装一遍 loader（懒加载在它们身上是负优化：5×worktree-list 重装）。
  #   --reports（全量档，~0.85s）：再加报告三件套（工作树脏标记 + 候选清单 + 忽略清单）。
  #     只给真的逐份迭代报告的命令（digest / panel 一拍 / 巡检一拍）—— status 从不碰 candidates，
  #     为它预扫是把 0.43s+ 扔进水里（实测：全量档 status 1.56s vs 宽度档 ~0.9s vs 基线 0.69s）。
  team_scan_cache_on || return 0
  _team_board_cache_load
  _team_wt_cache_load
  _team_ref_cache_load
  _team_rev_cache_load
  local a wt
  for a in $(team_agents); do
    _team_state_cache_load "$a"
    [ "${1:-}" = "--reports" ] || continue
    wt="$(team_agent_worktree "$a")"
    [ -d "$wt" ] || continue
    compgen -G "$wt/${TEAM_DOCS_DIR:-docs/team}/reports/*.md" >/dev/null && _team_wtrep_load "$wt"
  done
  [ "${1:-}" = "--reports" ] || return 0
  compgen -G "${TEAM_DOCS_ABS:-}/reports/*.md" >/dev/null && [ -n "${TEAM_MAIN_ROOT:-}" ] && _team_wtrep_load "$TEAM_MAIN_ROOT"
  # 候选清单 / 忽略清单进 memo：digest 一拍问三遍的东西只扫一遍。
  # 预热是优化层：绝不许弄死进程（坏源夹具 27-b 实测：loader 一死，set -e 带走整条命令）——|| true
  if declare -F team_report_primary_candidates >/dev/null; then team_report_primary_candidates >/dev/null || true; fi
  if declare -F team_reports_ignored >/dev/null; then team_reports_ignored >/dev/null || true; fi
  return 0
}

# ---------------------------------------------------------------- M40 · 身份 = 运行时目录
# 两起同族实测事故（2026-09-19）：shell 继承了别的项目的 TEAM_* 身份，而解析顺序是「env 优先于 cwd」。
#   ① 在 other_project 目录里跑 team up，被解析成 this-project（护栏拦住了，方向对，但用户被迫清环境）；
#   ② pulse 面板进程 cwd=other_project，却渲染了 this-project 的看板（没有护栏，静默读错项目）。
# 用户的规格：身份（项目根/主工作树/项目名/会话名）**默认从 cwd 推导**；继承来的 TEAM_* 身份
# **绝不许静默赢过 cwd**。规则只在这里实现一处，所有入口共用（team CLI / draft-send / 面板子进程）：
#   · 会改共享状态/起进程的命令：冲突 → 拒绝（与 team_assert_own_session 同款语义与措辞）；
#   · 纯观察形式（paths / --print / --dry-run / status …）与「在空目录建项目」（init/bootstrap）：
#     按 cwd 解析并**大声告警** —— 排障命令必须能告诉你真实身份，拒绝它等于把眼睛蒙上。

# 从目录推导 git 工作树/主工作树（不读任何 TEAM_* 变量）
# M50：① 一次 rev-parse 同时取 --show-toplevel 与 --git-common-dir（原来是两次）；② 结果按目录
# memo 在本进程里（目录的 git 归属在进程生命周期内不变）。形状异常（bare 仓库等）落回旧的分两次问法。
team_dir_roots_load() { # <目录>：计算并装进 _TEAM_DIR_ROOTS_MEMO（父进程上下文调用才留得下）
  local d="${1:-$PWD}" wt="" common="" main="" out l1 l2
  d="$(cd "$d" 2>/dev/null && pwd -P || true)"   # 留：查不到=空答案（不是故障）
  if [ -n "$d" ]; then
    if out="$(command git -C "$d" rev-parse --path-format=absolute --show-toplevel --git-common-dir 2>/dev/null)"; then   # 留：查不到=空答案（不是故障）
      l1="${out%%$'\n'*}"
      case "$out" in *$'\n'*) l2="${out#*$'\n'}" ;; *) l2="" ;; esac
      case "$l2" in *$'\n'*) l2="" ;; esac   # 多于两行 = 异常形状，落回旧问法
      if [ -n "$l1" ] && [ -n "$l2" ]; then wt="$l1"; common="$l2"; fi
    fi
    if [ -z "$common" ]; then
      # 旧问法（两次 rev-parse）：bare 仓库等 --show-toplevel 会失败的形状必须和原来一样
      wt="$(command git -C "$d" rev-parse --show-toplevel 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
      common="$(command git -C "$d" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
    fi
    if [ -n "$common" ]; then main="$(cd "$(dirname "$common")" 2>/dev/null && pwd -P || true)"; fi   # 留：查不到=空答案（不是故障）
  fi
  # 仅主工作树的普通布局：保留 Git 实际返回的两项，不能从 main 反推公共目录。
  if [ "${2:-}" = entry ] && [ -n "$wt" ] && [ "$wt" = "$main" ] && [ "$common" = "$wt/.git" ]; then
    _TEAM_ENTRY_GIT=("$PWD" "$wt" "$common")
  fi
  if team_scan_cache_on && [ -n "$d" ]; then _TEAM_DIR_ROOTS_MEMO[$d]="$wt"$'\t'"$main"; fi
  printf '%s\t%s\n' "$wt" "$main"
}

team_dir_roots() { # <目录> → "<worktree>\t<main>"（不是 git 仓库 → 两列皆空）
  local d="${1:-$PWD}"
  d="$(cd "$d" 2>/dev/null && pwd -P || true)"   # 留：查不到=空答案（不是故障）
  if team_scan_cache_on && [ -n "$d" ] && [ -n "${_TEAM_DIR_ROOTS_MEMO[$d]+x}" ]; then
    printf '%s\n' "${_TEAM_DIR_ROOTS_MEMO[$d]}"
    return 0
  fi
  team_dir_roots_load "${1:-$PWD}"
}

# 入口身份解析（一处实现全体共用）：team_identity_resolve [<显式根>]
# 成功（base 在 git 工作树里）→ 导出 TEAM_IDENTITY_LOCKED=1 / ROOT / MAIN_ROOT / PROJECT；
# 继承的四个身份变量存档进 TEAM_IDENTITY_INHERIT_*（供冲突判定），**不进**锁定值。
# 失败（base 不在 git 仓库）→ LOCKED=0，照旧交给 team_load_config 的现有报错路径。
team_identity_resolve() {
  # 本次工具进程入口一次性去掉继承的 Git 定位三变量（参 tmp-hygiene.sh 先例；unset 是 shell 内建），
  # 防外部另一仓库 GIT_DIR 把首次目录判定或后续内部 git 操作引到另一库；只在函数内清本进程 shell，
  # 不改调用者环境、不改手动 source common.sh 的顶层环境，也不选完配置后恢复旧定位。
  unset GIT_DIR GIT_COMMON_DIR GIT_WORK_TREE
  local base="${1:-$PWD}" roots wt main
  TEAM_IDENTITY_INHERIT_ROOT="${TEAM_IDENTITY_INHERIT_ROOT-${TEAM_ROOT:-}}"
  TEAM_IDENTITY_INHERIT_MAIN_ROOT="${TEAM_IDENTITY_INHERIT_MAIN_ROOT-${TEAM_MAIN_ROOT:-}}"
  TEAM_IDENTITY_INHERIT_PROJECT="${TEAM_IDENTITY_INHERIT_PROJECT-${TEAM_PROJECT:-}}"
  TEAM_IDENTITY_INHERIT_SESSION="${TEAM_IDENTITY_INHERIT_SESSION-${TEAM_SESSION:-}}"
  TEAM_IDENTITY_INHERIT_STATE_DIR="${TEAM_IDENTITY_INHERIT_STATE_DIR-${TEAM_STATE_DIR:-}}"
  TEAM_IDENTITY_INHERIT_CONFIG_FILE="${TEAM_IDENTITY_INHERIT_CONFIG_FILE-${TEAM_CONFIG_FILE:-}}"
  # 注意：这六个 TEAM_IDENTITY_* 一律**不 export** —— 它们是本进程内部的判定输入，
  # 泄进子进程会让子进程拿父进程的冲突档案去判自己的身份（M40 实测：panel 的 __panel-data 孩子被误拒）。
  # M50：先在父进程上下文把目录身份装进 memo（$(…) 子 shell 里的 memo 写留不下来，
  # 后面的冲突判定/配置载入会反复问同一个目录）
  _TEAM_ENTRY_GIT=()
  team_scan_cache_on && team_dir_roots_load "$base" entry >/dev/null
  roots="$(team_dir_roots "$base")"
  wt="${roots%%$'\t'*}"; main="${roots#*$'\t'}"
  if [ -z "$wt" ] || [ -z "$main" ]; then
    TEAM_IDENTITY_LOCKED=0
    return 1
  fi
  TEAM_IDENTITY_LOCKED=1
  TEAM_IDENTITY_ROOT="$wt"
  TEAM_IDENTITY_MAIN_ROOT="$main"
  TEAM_IDENTITY_PROJECT="$(basename "$main")"
  return 0
}

# 锁定入口在载入配置前调用：把继承的身份 env 存档后清掉 —— 之后的赋值只可能来自
# 项目自己的配置（source config.sh）或目录推导结果。幂等。
team_identity_lock_env() {
  TEAM_IDENTITY_INHERIT_ROOT="${TEAM_IDENTITY_INHERIT_ROOT-${TEAM_ROOT:-}}"
  TEAM_IDENTITY_INHERIT_MAIN_ROOT="${TEAM_IDENTITY_INHERIT_MAIN_ROOT-${TEAM_MAIN_ROOT:-}}"
  TEAM_IDENTITY_INHERIT_PROJECT="${TEAM_IDENTITY_INHERIT_PROJECT-${TEAM_PROJECT:-}}"
  TEAM_IDENTITY_INHERIT_SESSION="${TEAM_IDENTITY_INHERIT_SESSION-${TEAM_SESSION:-}}"
  unset TEAM_ROOT TEAM_MAIN_ROOT TEAM_PROJECT TEAM_SESSION
  return 0
}

# 目录的物理路径（比对用；不存在/不可读 → 原样返回，绝不因为一个坏值就崩）
team_identity_norm_dir() { ( cd "${1:-}" 2>/dev/null && pwd -P ) || printf '%s' "${1:-}"; }   # 留：查不到=空答案（不是故障）

# 冲突对：每行 "<VAR>\t<继承值>\t<最终值>"（无冲突 → 无输出）。最终值 = 载入配置后的身份。
# 判据是「同一个项目吗」，不是「同一个路径吗」——
#   · 继承的 TEAM_ROOT 指向**本项目的主工作树**（PM 窗口的常规环境），而 cwd 在某个 agent 工作树里：
#     同一个项目，不是冲突（worker 窗口就是这个形状；按路径比会把每个 worker 的每条命令都拒掉）。
#     继承值到底是不是同一家，用「它的主工作树 == 我们的主工作树」判定。
#   · 不是 git 仓库的继承值 → 主工作树解析为空 → 当外来值（告警/拒绝），因为无法证明它属于本项目。
team_identity_conflict_pairs() {
  local var key inh final _inh_wt inh_main
  for var in TEAM_ROOT TEAM_MAIN_ROOT TEAM_PROJECT TEAM_SESSION; do
    key="${var#TEAM_}"
    eval "inh=\${TEAM_IDENTITY_INHERIT_$key:-}"
    [ -n "$inh" ] || continue
    final="${!var:-}"
    case "$var" in
      TEAM_ROOT)
        # 父进程给的是主工作树、我们在工作树里（或反之）→ 同一项目
        # M50：先走零 git 的路径相等判（继承值就是本进程的根/主工作树 = 同一项目，PM 窗口的
        # 常规形状）；路径不相等才问 git（team_dir_roots 有进程级 memo，foreign 值也只花一次）。
        local _inh_n="$(team_identity_norm_dir "$inh")"
        if [ "$_inh_n" = "$(team_identity_norm_dir "$TEAM_MAIN_ROOT")" ] || [ "$_inh_n" = "$(team_identity_norm_dir "$TEAM_ROOT")" ]; then
          continue
        fi
        IFS=$'\t' read -r _inh_wt inh_main <<< "$(team_dir_roots "$inh")"
        if [ -n "$inh_main" ] && [ "$(team_identity_norm_dir "$inh_main")" = "$(team_identity_norm_dir "$TEAM_MAIN_ROOT")" ]; then
          continue
        fi ;;
      TEAM_MAIN_ROOT)
        [ "$(team_identity_norm_dir "$inh")" = "$(team_identity_norm_dir "$TEAM_MAIN_ROOT")" ] && continue ;;
      *)
        [ "$inh" = "$final" ] && continue ;;
    esac
    printf '%s\t%s\t%s\n' "$var" "$inh" "$final"
  done
  return 0
}

# 冲突告警（观察形式/显式授权时用；身份已经按 cwd 解析，只是把冲突大声打出来）
# 一律走 stderr：观察形式里有**机读出口**（paths / monitor --json / __panel-data --block …），
# 往 stdout 掺告警行会把 JSON 弄坏 —— 「看一眼真实身份」不该让下游解析失败（M40 翻转实验实测：
# 面板的数据子进程就是这么被弄坏的）。
team_identity_report() {
  local pairs; pairs="$(team_identity_conflict_pairs)"
  [ -n "$pairs" ] || return 0
  team_warn "TEAM_IDENTITY_CONFLICT：身份以目录为准 —— 当前目录属于 '$TEAM_PROJECT'（$TEAM_MAIN_ROOT），继承的环境指向别的项目"
  local var inh final
  while IFS=$'\t' read -r var inh final; do
    [ -n "$var" ] || continue
    team_dim "  $var=$inh（继承） ≠ $final（按目录推导）：继承值被忽略，本命令按目录执行" >&2
  done <<< "$pairs"
  team_dim "  清掉继承变量：env -u TEAM_ROOT -u TEAM_MAIN_ROOT -u TEAM_PROJECT -u TEAM_SESSION …（或 cd 到目标项目）" >&2
  return 0
}

# 冲突拒绝（与 team_assert_own_session 同款语义/措辞）：原样报出两个项目，并给出两条出路
team_identity_refuse() { # <命令名>
  local cmd="${1:-}" pairs var inh final
  pairs="$(team_identity_conflict_pairs)"
  [ -n "$pairs" ] || return 0
  team_err "身份冲突被拒（${cmd:-命令}）：当前目录属于 '$TEAM_PROJECT'（$TEAM_MAIN_ROOT），而继承的环境指向别的项目"
  while IFS=$'\t' read -r var inh final; do
    [ -n "$var" ] || continue
    team_dim "  $var=$inh（继承） ≠ $final（按目录推导）" >&2
  done <<< "$pairs"
  team_dim "  这通常意味着继承了别的项目的 TEAM_*（测试/门禁/嵌套调用）。继承的身份不许静默赢过 cwd。" >&2
  team_dim "  处理：清掉继承变量（env -u TEAM_ROOT -u TEAM_MAIN_ROOT -u TEAM_PROJECT -u TEAM_SESSION …）或 cd 到目标项目" >&2
  team_dim "  只看不改：${TEAM_CLI:-team} paths（按目录解析并告警），或给任何命令加 --print/--dry-run 看它会做什么" >&2
  team_dim "  确认要按这个目录动手（一次性授权，会写进 state/watchdog.log 审计）：TEAM_ALLOW_FOREIGN_IDENTITY=1 ${TEAM_CLI:-team} $cmd …" >&2
  return 1
}

# P304 · 读侧**来源归因**（规格 pm-lifecycle#Identity inherited from the shared server's global
# environment resolves by the working directory）：运行中的 tmux server 在它自己的**全局环境**里持有的
# 该变量的值（`VAR=value` → 打印值；`unknown variable` / 没有 server → 非 0）。
# 只读：不建 server（show-environment 不会启动 server）、不写全局环境；也**不**碰调用者的环境。
team_identity_server_global_value() { # <VAR>
  local var="${1:-}" line
  [ -n "$var" ] || return 1
  line="$(team_tmux show-environment -g "$var" 2>/dev/null || true)"   # 留：本机可能没这项能力，按回退走
  case "$line" in
    "$var="*) printf '%s\n' "${line#*=}"; return 0 ;;
    -"$var") return 1 ;;      # `-VAR` 是「标记移除」，不是值
    *) return 1 ;;
  esac
}

# 可归因 ⇔ 冲突里**每一个**变量的继承值都恰好等于运行中 server 全局环境里的值。三条边界
# （任一条不成立 = 不可归因，调用方照旧拒绝）：
#   · 调用发生在 tmux 里（TMUX 非空）—— 不在 tmux 里就没有「运行中的 server」可归因；
#   · **每一个**冲突变量都要能归因（半可归因 = 不可归因）；
#   · 不做「值相同就归因」的放宽（那会把夹具/门禁里**显式继承**的外来环境也放行 —— 那正是
#     §32③/§32⑧a 要求继续拒绝的形状，等于把守卫关掉）。
team_identity_server_residue() { # → 0 = 冲突可归因于运行中 server 的全局环境
  local pairs var inh
  [ -n "${TMUX:-}" ] || return 1
  pairs="$(team_identity_conflict_pairs)"
  [ -n "$pairs" ] || return 1
  while IFS=$'\t' read -r var inh _; do
    [ -n "$var" ] || continue
    [ "$inh" = "$(team_identity_server_global_value "$var")" ] || return 1
  done <<< "$pairs"
  return 0
}

team_identity_residue_route() { # <VAR…> → 能直接粘的 tmux 命令链（清这些变量的全局环境残留）
  local v out=""
  for v in "$@"; do
    [ -n "$v" ] || continue
    out="${out}${out:+ \\; }set-environment -gu $v"
  done
  [ -n "$out" ] && printf 'tmux %s\n' "$out"
  return 0
}

# 可归因路径的**一行说明**（stderr；机读 stdout 不受影响）：点名来源（运行中的 tmux server 的
# 全局环境）与清除它的那条命令。**只读** —— 不清、不重写共享 server 的任何东西（跨项目状态属用户
# 的管辖），也不改调用者的环境：命令照 cwd 解析后继续。
team_identity_residue_note() {
  local pairs var inh final vars="" route
  pairs="$(team_identity_conflict_pairs)"
  while IFS=$'\t' read -r var inh final; do
    [ -n "$var" ] || continue
    vars="${vars:+$vars }$var"
  done <<< "$pairs"
  route="$(team_identity_residue_route $vars)"
  # 规格要的是**一行**把来源与清除路径都说清楚；tmux 的 set-environment 一次只收一个名字
  # （实测 3.7b：多名字报 too many arguments），所以命令链用 `\;` 链接，人能直接粘。
  team_warn "TEAM_IDENTITY_RESIDUE：继承的身份来自运行中的 tmux server 的全局环境（共享残留，不是调用者的意图）—— 按目录 '$TEAM_PROJECT'（$TEAM_MAIN_ROOT）执行；清掉它（改共享 server，时机由你定）：$route"
  return 0
}

# doctor 的只读探测（P304 裁定点 E）：运行中 server 的全局环境里**属于本项目**的身份变量，
# 每行 `VAR=value`；「属于本项目」= 值指回本项目（TEAM_ROOT/TEAM_MAIN_ROOT 规范化后是本项目的
# 工作树/主工作树；TEAM_PROJECT/TEAM_SESSION 字面相等）。没有 server / 没有本项目的值 → 空。
# 只读：不写全局环境、不建 server（show-environment 不会启动 server）。
team_identity_value_is_ours() { # <VAR> <value> → 0 = 这个值指回本项目
  local var="${1:-}" val="${2:-}" _wt _main
  [ -n "$val" ] || return 1
  case "$var" in
    TEAM_PROJECT)   [ "$val" = "${TEAM_PROJECT:-}" ] ;;
    TEAM_SESSION)   [ "$val" = "${TEAM_SESSION:-}" ] ;;
    TEAM_MAIN_ROOT) [ "$(team_identity_norm_dir "$val")" = "$(team_identity_norm_dir "${TEAM_MAIN_ROOT:-}")" ] ;;
    TEAM_ROOT)
      [ "$(team_identity_norm_dir "$val")" = "$(team_identity_norm_dir "${TEAM_ROOT:-}")" ] && return 0
      IFS=$'\t' read -r _wt _main <<< "$(team_dir_roots "$val")"
      [ -n "$_main" ] && [ "$(team_identity_norm_dir "$_main")" = "$(team_identity_norm_dir "${TEAM_MAIN_ROOT:-}")" ] ;;
    *) return 1 ;;
  esac
}

team_identity_server_residue_vars() { # → 每行 VAR=value（没有 → 无输出）
  local var val out=""
  for var in TEAM_ROOT TEAM_MAIN_ROOT TEAM_PROJECT TEAM_SESSION; do
    val="$(team_identity_server_global_value "$var")" || continue
    team_identity_value_is_ours "$var" "$val" || continue
    out="${out}${out:+$'\n'}$var=$val"
  done
  [ -n "$out" ] && printf '%s\n' "$out"
  return 0
}

# 纯观察/建项目形式：冲突时按目录放行（只告警）——「看可以，动不行」。
# 判断只看「这条命令会不会改本项目共享状态 / 起进程」，与身份无关；拿不准的一律算「会动」。
team_identity_observe_only() { # <cmd> [args...] → 0=纯观察/建项目
  local cmd="${1:-}"; if [ "$#" -gt 0 ]; then shift; fi
  case "$cmd" in
    paths|help|version|changelog|roster|status|ps|digest|inbox|doctor|change) return 0 ;;
    __panel-data) return 0 ;;                                # 面板的数据读器（只读；panel 每个块一个子进程）
    init|bootstrap) return 0 ;;                                  # 在空目录建项目：按目录走不会误伤别人
    board)   case "${1:-}" in row|ls|"") return 0 ;; esac ;;
    outbox)  case "${1:-}" in list|"") return 0 ;; esac ;;
    # reply 的只读面（list/show）是纯观察；post 是修改入口，照旧按「动」判定。
    reply)   case "${1:-}" in list|show|"") return 0 ;; esac ;;
    pulse)   case "${1:-}" in status|logs) return 0 ;; esac ;;
    standby) case "${1:-}" in status) return 0 ;; esac ;;
    meeting) case "${1:-}" in read|inbox|list|"") return 0 ;; esac ;;
    thread)  [ "$#" -eq 0 ] && return 0 ;;                      # 没给消息 = 读线程
    monitor) case " $* " in *" --print "*|*" --json "*) return 0 ;; esac ;;
  esac
  # 任何带 --print/--dry-run 的形式都是「打印它会做什么」（up/pulse/dispatch/resume 都一样）
  case " $* " in *" --print "*|*" --dry-run "*) return 0 ;; esac
  return 1
}

# 入口闸门：有冲突时——显式授权或观察形式 → 告警放行；其余 → 拒绝。返回 1 = 命令不许继续。
# 显式授权（TEAM_ALLOW_FOREIGN_IDENTITY=1）不是「静默」：照旧打告警，并往 state/watchdog.log
# 落一条审计 —— 事后能倒查「谁在什么时候按目录而不是按环境动了手」。
team_identity_gate() { # <cmd> [args...]
  local pairs; pairs="$(team_identity_conflict_pairs)"
  [ -n "$pairs" ] || return 0
  # P304：先问**来源** —— 冲突的每一个变量都恰好是运行中 server 全局环境里的值时，这是共享 server
  # 的残留，不是调用者的意图：按 cwd 解析（身份早已按目录解析）、stderr 一行说明、**不拒绝**；
  # 不清、不重写共享 server 的任何东西。其余一切分歧照旧走下面的拒绝/授权路径。
  if team_identity_server_residue; then
    team_identity_residue_note
    return 0
  fi
  if [ "${TEAM_ALLOW_FOREIGN_IDENTITY:-0}" = "1" ]; then
    team_identity_report
    if [ -n "${TEAM_STATE_DIR:-}" ]; then
      mkdir -p "$TEAM_STATE_DIR" || team_warn "身份审计：建不出 state 目录 $TEAM_STATE_DIR（这条 audit 没落盘）"
      printf '%s %s\n' "$(team_timestamp)" \
        "TEAM_IDENTITY_ALLOW（TEAM_ALLOW_FOREIGN_IDENTITY=1）：按目录 '$TEAM_PROJECT'（$TEAM_MAIN_ROOT）执行 ${1:-}；忽略的继承值：$(printf '%s' "$pairs" | awk -F'\t' '{printf "%s=%s→目录值%s ", $1, $2, $3}')" \
        >> "$TEAM_STATE_DIR/watchdog.log" || team_warn "身份审计：写不进 $TEAM_STATE_DIR/watchdog.log（这条 audit 没落盘）"
    fi
    return 0
  fi
  if team_identity_observe_only "$@"; then
    team_identity_report
    return 0
  fi
  team_identity_refuse "${1:-}"
  return 1
}

# 长驻窗口的启动环境前缀（shell 语句，拼进任何由 shell 解析的启动命令）：先清掉继承的
# TEAM_* 身份，再写入**目标目录推导出的**身份 —— 在哪个目录里启动，长驻进程就属于哪个项目。
# 目标目录可选（默认：本命令的身份）：dispatch 传 agent 工作树（窗口 cwd 就是它），
# PM/pulse/草稿窗口传主工作树（它们都 `cd` 到主工作树再 exec）。这样窗口里的进程带着的身份
# 与它自己的 cwd 一致 —— 之后它在窗口里跑的任何 team 命令都不会看到「继承值 vs 目录」的假冲突。
# 只带身份（+配置文件定位）；TEAM_PULSE_* / TEAM_STATE_DIR 这类旋钮照旧按窗口环境继承。
team_identity_env_prefix() { # [<目标目录>]
  local dir="${1:-}" v val root="${TEAM_ROOT:-}" roots wt main out same_proj=1
  if [ -n "$dir" ]; then
    roots="$(team_dir_roots "$dir")"
    wt="${roots%%$'\t'*}"; main="${roots#*$'\t'}"
    # 只在目标确实是本项目的一棵工作树时才改根（防止调用方传一个别的项目的目录）
    if [ -n "$wt" ] && [ -n "$main" ] && [ "$(team_identity_norm_dir "$main")" = "$(team_identity_norm_dir "${TEAM_MAIN_ROOT:-$main}")" ]; then
      root="$wt"
    else
      same_proj=0
    fi
  fi
  out="unset TEAM_ROOT TEAM_MAIN_ROOT TEAM_PROJECT TEAM_SESSION TEAM_SESSION_FROM TEAM_CONFIG_FILE TEAM_REMINDER_ONLY_RECOVERY TEAM_SPEC_WORKFLOW TEAM_LAUNCH_CFG_MAIN TEAM_LAUNCH_CFG_FILE TEAM_LAUNCH_CFG_REAL TEAM_LAUNCH_CFG_SESSION TEAM_LAUNCH_CFG_DOCS TEAM_LAUNCH_CFG_PM"
  out="$out TEAM_IDENTITY_LOCKED TEAM_IDENTITY_ROOT TEAM_IDENTITY_MAIN_ROOT TEAM_IDENTITY_PROJECT"
  out="$out TEAM_IDENTITY_INHERIT_ROOT TEAM_IDENTITY_INHERIT_MAIN_ROOT TEAM_IDENTITY_INHERIT_PROJECT TEAM_IDENTITY_INHERIT_SESSION; "
  local _lv
  for v in TEAM_ROOT TEAM_MAIN_ROOT TEAM_PROJECT TEAM_SESSION; do
    case "$v" in TEAM_ROOT) val="$root" ;; *) val="${!v:-}" ;; esac
    [ -n "$val" ] || continue
    out="$out""export $v=$(team_squote "$val"); "
  done
  # The selected config was already checked against the main config's literal workflow by team_load_config.
  # Pass that exact file across the cleaned window environment instead of inheriting a foreign pointer.
  if [ "$same_proj" = 1 ] && [ -n "${TEAM_CONFIG:-}" ]; then
    out="$out""export TEAM_CONFIG_FILE=$(team_squote "$TEAM_CONFIG"); "
    # 严格 realpath -e（文件本身必须存在）：文件消失或链接改向时返回非零且不输出任何前缀片段（调用方 || return 1 停止）。
    local _sel_r_now=""
    _sel_r_now="$(realpath -e -- "${TEAM_CONFIG:-}" 2>/dev/null)" || _sel_r_now=""
    if [ -n "${TEAM_LAUNCH_CFG_REAL:-}" ] && { [ -z "$_sel_r_now" ] || [ "$_sel_r_now" != "$TEAM_LAUNCH_CFG_REAL" ]; }; then
      team_err "窗口前缀生成时所选配置已消失或链接改向（拒绝生成窗口启动命令）：${TEAM_CONFIG:-空}"
      return 1
    fi
    for _lv in TEAM_LAUNCH_CFG_MAIN TEAM_LAUNCH_CFG_FILE TEAM_LAUNCH_CFG_REAL TEAM_LAUNCH_CFG_SESSION TEAM_LAUNCH_CFG_DOCS TEAM_LAUNCH_CFG_PM; do
      [ -z "${!_lv:-}" ] || out="$out""export $_lv=$(team_squote "${!_lv}"); "
    done
  fi
  printf '%s' "$out"
}

# ---------------------------------------------------------------- P82 · 发送者 = 运行时目录
# 事故（P72 的提案实测）：`team notify pm --from-file <worker 摘要>` 在 worker 工作树里跑，durable 收件箱行、
# knock 文本、outbox 条目的 from: 三处都写 `agent:pm` —— 收件人冒充发送者（PM 的收件箱里 55 行
# `[manual] agent:pm` 的作者对不上 docs/team/reports/**）。假绿比没有更糟（references/philosophy.md），
# 所以：解析不出来**拒绝**，绝不静默退回 `pm`。规则只在这两个函数里实现一处（推导本体在
# team_seat_from_paths，与门禁锁记录共用）：
#   --from <名字>（显式声明，原样记录）＞ 运行时目录（M40 身份；主工作树 → pm，
#   <main>/<worktrees>/<name> → <name>，在它的子目录里跑也算）＞ 未解析（调用方负责拒绝）。
# P201：主工作树那一格不再是「无条件 pm」——主检出里出现本名册的席位线索时**拒绝**（见下面
# team_sender_seat_clues 的头注）；只有无线索的主检出才是 PM 自己。
# 收件人**永远只是收件人**（收件箱文件名 + 敲门目标）。

# 运行时目录 → 座位名的**唯一一份推导**（P329：锁记录的 gate_lock_seat_of_dir 也走这里）。
# 失败语义**不在这里**：推不出来就返回空，由调用方各自收尾 —— 锁记录写 `?`（诊断证据，必须写成功），
# `team notify` 拒绝（发给谁都不知道）。
#   <top>      运行时目录的 git toplevel（物理路径）
#   <main>     主检出（物理路径）
#   <wt>       worktrees 目录（相对主检出或绝对）
#   <名册>     名册拼写（空格分隔）
team_seat_from_paths() { # <top> <main> <wt> <名册> → stdout: <座位名> | 空
  local top="$1" main="$2" wt="${3:-.worktrees}" roster="${4:-}" rest n a
  [ -n "$top" ] && [ -n "$main" ] || return 0
  # 主工作树 = PM 自己（M40：身份就是运行时目录，不是继承来的 TEAM_*）
  [ "$top" = "$main" ] && { printf 'pm\n'; return 0; }
  case "$wt" in /*) ;; *) wt="$main/$wt" ;; esac
  wt="$(team_identity_norm_dir "$wt")"   # worktrees 目录也按物理路径比（它可以是软链）
  case "$top" in
    "$wt"/*) rest="${top#"$wt"/}" ;;
    *) return 0 ;;                 # 本项目的其它工作树（worktree add 到别处）→ 未解析
  esac
  n="${rest%%/*}"                  # worktrees 目录下的一级目录名（review-<ID> 这类非席位目录也算名字）
  [ -n "$n" ] || return 0
  # 名册优先：名字与席位一致时用名册里的拼写（大小写/别名以名册为准；不等则照目录名记）
  for a in $roster; do
    [ "$n" = "$a" ] && { printf '%s\n' "$a"; return 0; }
  done
  printf '%s\n' "$n"
}

# 运行时目录 → 座位名；推不出来 → 空（stdout）。只负责把它身处的三个环境量与名册喂给推导。
team_sender_from_dir() { # → stdout: <座位名> | 空
  local main="${TEAM_MAIN_ROOT:-}" root="${TEAM_ROOT:-}" wt="${TEAM_WORKTREES_DIR:-.worktrees}"
  local nroot nmain
  [ -n "$main" ] && [ -n "$root" ] || return 0
  # 物理路径比较：软链/尾斜杠/相对路径都不许把「同一个工作树」判成两个
  nroot="$(team_identity_norm_dir "$root")"
  nmain="$(team_identity_norm_dir "$main")"
  [ -n "$nroot" ] || return 0
  team_seat_from_paths "$nroot" "$nmain" "$wt" "$(team_agents)"
}

# P201 · 主检出的**席位线索**：只许**否决**目录的 `pm` 声明，绝不自行成为发送者。
# 事故（P155 实测）：worker 的 cwd 落在**主检出**里时（例如去主树里跑一条命令），旧的
# team_sender_from_dir 直接返回 `pm` —— 不看任何会话线索、零告警，和 PM 自己的合法调用逐字节相同。
# 账本记的是**作者**：「目录赢」是 M40 给读/状态命令的规矩，用在署名上会把席位的活记成 PM。
# 线索清单（都只认**本名册**里的名字；非名册的名字一律不是线索）：
#   ① 调用者自己那块 pane 的窗口名 —— 必须 `-t $TMUX_PANE` 问它**自己**：不带目标的
#      display-message 回答的是 attached client 的当前窗口（tmux 3.7c 实测：从 dev2 pane 里问出来
#      `pm`，那是回声不是线索）；而且窗口名只在 pane 的会话就是本项目会话（TEAM_SESSION）时算数 ——
#      别的会话里的同名窗口不是本项目的席位（扩展的 [auto] 路径 P82 起就是这条口径）。
#   ② 继承来的 TEAM_AGENT。
# 线索只在「目录声称 pm（主检出）」时起作用，作用只有一个：**拒绝**（判不出来时不猜 —— P82/哲学：
# 假绿比没有更糟）。有线索的席位要署自己的名，两条出路：从自己的工作树里调用，或显式 --from。
team_sender_is_main_checkout() { # 运行时目录是不是主检出（与 team_sender_from_dir 的 pm 分支同一判据）
  local nroot nmain
  nroot="$(team_identity_norm_dir "${TEAM_ROOT:-}")"
  nmain="$(team_identity_norm_dir "${TEAM_MAIN_ROOT:-}")"
  [ -n "$nroot" ] || return 1
  [ "$nroot" = "$nmain" ]
}

team_sender_seat_clues() { # → stdout: "<来源>\t<名字>" 每行一个；无线索 → 空
  local a w s pane="${TMUX_PANE:-}"
  if [ -n "$pane" ] && [ -n "${TMUX:-}" ] && team_have_cmd tmux; then
    w="$(team_tmux display-message -p -t "$pane" '#{window_name}' 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    s="$(team_tmux display-message -p -t "$pane" '#{session_name}' 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    w="$(team_trim "$w")"; s="$(team_trim "$s")"
    if [ -n "$w" ] && [ -n "$s" ] && [ "$s" = "${TEAM_SESSION:-}" ] && team_agent_known "$w"; then
      printf '窗口名\t%s\n' "$w"
    fi
  fi
  a="${TEAM_AGENT:-}"
  if [ -n "$a" ] && team_agent_known "$a"; then
    printf 'TEAM_AGENT\t%s\n' "$a"
  fi
}

# 一次解析出**发送者**（收件人不是发送者）。显式 --from ＞ 运行时目录 ＞ 拒绝。
# 拒绝 = 返回 1（调用方必须在此之后**什么都不写**：不收件箱行、不入队 knock），错误里点名 --from。
team_sender_resolve() { # [<显式 --from>] → stdout:<发送者>；1 = 未解析（已打错误）
  local claim="${1:-}" dir=""
  dir="$(team_sender_from_dir)"
  if [ -n "$claim" ]; then
    if [ -n "$dir" ] && [ "$claim" != "$dir" ]; then
      team_warn "notify：--from $claim 与运行时目录解析出的座位 '$dir' 不一致 —— 按显式声明记 $claim（目录：$TEAM_ROOT）"
    elif [ -z "$dir" ]; then
      team_dim "notify：运行时目录（${TEAM_ROOT:-$PWD}）给不出座位名 —— 按显式声明记 --from $claim" >&2
    fi
    printf '%s\n' "$claim"
    return 0
  fi
  if [ -z "$dir" ]; then
    team_err "notify：发送者无法解析 —— 运行时目录（${TEAM_ROOT:-$PWD}）不在本项目的工作树里（主工作树，或 $TEAM_MAIN_ROOT/${TEAM_WORKTREES_DIR:-.worktrees}/<名字>）"
    team_dim "  发送者按运行时目录解析，绝不用收件人冒充；这里没有任何东西被写入。" >&2
    team_dim "  从别处调用请显式声明发送者：$TEAM_CLI notify <收件人> --from <你的名字> --from-file <摘要文件>" >&2
    return 1
  fi
  # P201：主检出（目录声称 pm）+ 本名册的席位线索 → **拒绝**（不猜）。谁是作者判不出来：
  # 按目录记 pm 会把席位的活记成 PM，按线索记又会把可改的 UI 状态/继承值当成身份（P82 已否决）。
  if [ "$dir" = "pm" ] && team_sender_is_main_checkout; then
    local src name conflicts=""
    while IFS=$'\t' read -r src name; do
      [ -n "$name" ] || continue
      [ "$name" = "pm" ] && continue
      conflicts="${conflicts:+$conflicts、}$src '$name'"
    done < <(team_sender_seat_clues)
    if [ -n "$conflicts" ]; then
      team_err "notify：发送者冲突 —— 目录说 'pm'（运行时目录是主检出），线索说 $conflicts"
      team_dim "  账本记的是作者：主检出里按目录署 'pm' 会把席位的活记成 PM，所以这里拒绝而不是猜。" >&2
      team_dim "  两条出路：① 从自己的 worktree（$TEAM_MAIN_ROOT/${TEAM_WORKTREES_DIR:-.worktrees}/<你的名字>）里调用；② 显式声明发送者：$TEAM_CLI notify <收件人> --from <你的名字> --from-file <摘要文件>" >&2
      return 1
    fi
  fi
  # 继承来的 TEAM_AGENT（dispatch/install 都不设它）绝不许压过运行时目录 —— 分歧点名，目录赢
  if [ -n "${TEAM_AGENT:-}" ] && [ "$TEAM_AGENT" != "$dir" ]; then
    team_warn "notify：忽略继承的 TEAM_AGENT=$TEAM_AGENT —— 发送者按运行时目录记 '$dir'（$TEAM_ROOT）"
  fi
  printf '%s\n' "$dir"
}

# ---------------------------------------------------------------- 配置
# 查找顺序：$TEAM_CONFIG_FILE → 从 $TEAM_ROOT（没有就用 $PWD）向上找 .pi/team/config.sh
# Main checkout's config path for THIS Git project (derived from directory/git common dir, never config text).
team_main_config_file_path() {
  local mr="${TEAM_IDENTITY_MAIN_ROOT:-}" gcd="" base="${TEAM_IDENTITY_ROOT:-${TEAM_CWD:-$PWD}}"
  if [ -z "$mr" ]; then
    gcd="$(git -C "$base" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || gcd=""
    if [ -n "$gcd" ]; then mr="$(dirname "$gcd")"; else mr="${TEAM_MAIN_ROOT:-${TEAM_ROOT:-$base}}"; fi
  fi
  [ -n "$mr" ] && printf '%s/.pi/team/config.sh\n' "$mr"
  return 0
}

team_find_config() { # stdout 路径；rc 0=找到可读普通文件，1=确实未找到（父目录可访问），2=发现同名配置路径但不可用/链接或父目录异常
  if [ -n "${TEAM_CONFIG_FILE:-}" ]; then
    local sel="$TEAM_CONFIG_FILE"
    case "$sel" in /*) ;; *) sel="${TEAM_CWD:-$PWD}/$sel" ;; esac
    if [ "$(team_path_state "$sel")" = file ]; then printf '%s\n' "$sel"; return 0; fi
    printf '%s\n' "$sel"; return 2
  fi
  # 锁定模式：从目录推导出的工作树根向上查到当前 Git 工作树根为止；坏副本或坏 .pi/.pi/team 父链接判 2，不越过取主件
  local d="${TEAM_IDENTITY_ROOT:-${TEAM_ROOT:-$PWD}}" c c_st
  if [ ! -d "$d" ]; then return 2; fi
  d="$(cd "$d" && pwd)" || return 2
  while :; do
    c="$d/.pi/team/config.sh"
    c_st="$(team_path_state "$c")"
    if [ "$c_st" = file ]; then printf '%s\n' "$c"; return 0; fi
    if [ "$c_st" = broken ]; then printf '%s\n' "$c"; return 2; fi
    [ "$d" = "/" ] && break
    { [ -d "$d/.git" ] || [ -f "$d/.git" ]; } && break
    d="$(dirname "$d")"
  done
  local main_cfg; main_cfg="$(team_main_config_file_path)" || main_cfg=""
  if [ -n "$main_cfg" ]; then
    c_st="$(team_path_state "$main_cfg")"
    if [ "$c_st" = file ]; then printf '%s\n' "$main_cfg"; return 0; fi
    if [ "$c_st" = broken ]; then printf '%s\n' "$main_cfg"; return 2; fi
  fi
  return 1
}

team_config_inline_comment_of_line() { # <line> → comment（含 #）
  awk '
    {
      line = $0
      p = index(line, "=")
      if (p == 0) { exit 0 }
      s = substr(line, p + 1)
      n = length(s); q = 0; i = 1
      while (i <= n) {
        c = substr(s, i, 1)
        if (q == 0) {
          if (c == "\"") q = 2
          else if (c == "'\''") q = 1
          else if (c == "#") { g = i; while (g > 1 && (substr(s, g-1, 1) == " " || substr(s, g-1, 1) == "\t")) g--; print substr(s, g); exit 0 }
        } else if (q == 1) {
          if (c == "'\''") q = 0
        } else if (q == 2) {
          if (c == "\\") i++
          else if (c == "\"") q = 0
        }
        i++
      }
      exit 0
    }
  '
}

team_config_file_line() { # <file> <KEY> → 该键在文件里的整行（无 → 返回 1）
  local f="$1" k="$2"
  grep -E "^[[:space:]]*(export[[:space:]]+)?$k=" "$f" 2>/dev/null | head -1
}

team_config_value_of_line() { # <KEY=value 行> → 字面值（去引号/行内注释；与 file_value 同一规则）
  local line="$1" rest comment
  rest="${line#*=}"
  comment="$(printf '%s' "$line" | team_config_inline_comment_of_line)" || return 1
  [ -n "$comment" ] && rest="${rest%"$comment"}"
  rest="$(team_trim "$rest")" || return 1
  case "$rest" in
    \"*\")
      rest="${rest#\"}"; rest="${rest%\"}"
      # 只逆回 team_escape_dq 转义的四种字符（反斜杠、双引号、$、反引号）；\.、\n 等其余反斜杠序列原样保留
      if [[ "$rest" == *\\* ]]; then
        local _unesc="" _i=0 _n=${#rest} _c _next
        while [ "$_i" -lt "$_n" ]; do
          _c="${rest:$_i:1}"
          if [ "$_c" = "\\" ] && [ $((_i + 1)) -lt "$_n" ]; then
            _next="${rest:$((_i + 1)):1}"
            if [ "$_next" = "\\" ] || [ "$_next" = '"' ] || [ "$_next" = '$' ] || [ "$_next" = '`' ]; then
              _unesc+="$_next"
            else
              _unesc+="\\$_next"
            fi
            _i=$((_i + 2))
          else
            _unesc+="$_c"; _i=$((_i + 1))
          fi
        done
        rest="$_unesc"
      fi ;;
    \'*\') rest="${rest#\'}"; rest="${rest%\'}" ;;
  esac
  printf '%s\n' "$rest"
}
team_config_file_value() { # <file> <KEY> → 文件里的字面值（去引号/行内注释；无 → 返回 1）
  local f="$1" k="$2" line
  line="$(team_config_file_line "$f" "$k")" || return 1
  [ -n "$line" ] || return 1
  team_config_value_of_line "$line" || return 1
}


# 项目流程只存于 Git 主工作树 .pi/team/config.json（design §2.1，D323）：
# 只认 {"workflow":"openspec"} 或 {"workflow":"brief"}（允许 JSON 空白与末尾换行），不展开转义、不收额外字段或重复键。
# 主 config.sh 里配一条完全相同的无值注释行（不含流程值，不可执行），表示两件须成对存在。
TEAM_WORKFLOW_MARKER='# teamsmith: requires config.json'

# 唯一解析辅助：目标存在时给真实落点 realpath；目标尚不存在（如首次空仓库）时从最近已存在的祖先目录解析 realpath
# 并拼上尚未创建的后缀。父链上任一处为断链符号链接、祖先非目录或不可读/不可搜索、或目标本身是断链时返回非零（坏路径，非真缺失）。
team_physical_candidate_path() { # <path> -> stdout 解析后的物理路径；rc 1 断链/不可访问父链
  local p="$1" d rel="" base crd=""
  case "$p" in /*) ;; *) p="${TEAM_CWD:-$PWD}/$p" ;; esac
  if [ -e "$p" ]; then
    realpath -- "$p"
    return $?
  fi
  [ -L "$p" ] && return 1
  d="$(dirname -- "$p")"; base="$(basename -- "$p")"
  while :; do
    if [ -L "$d" ] && [ ! -e "$d" ]; then return 1; fi
    if [ -e "$d" ]; then break; fi
    [ "$d" = "/" ] && return 1
    rel="$(basename -- "$d")${rel:+/$rel}"
    d="$(dirname -- "$d")"
  done
  { [ -d "$d" ] && [ -r "$d" ] && [ -x "$d" ]; } || return 1
  crd="$(realpath -e -- "$d" 2>/dev/null)" || return 1
  if [ -n "$rel" ]; then printf '%s/%s/%s\n' "${crd%/}" "$rel" "$base"
  else printf '%s/%s\n' "${crd%/}" "$base"; fi
}

team_path_state() { # <path> -> file（可读普通文件）| absent（确实不存在且父目录链正常）| broken（断链/不可访问父链/非普通文件）
  local p="$1"
  [ -n "$p" ] || { printf 'absent'; return 0; }
  team_physical_candidate_path "$p" >/dev/null || { printf 'broken'; return 0; }
  if [ ! -e "$p" ]; then printf 'absent'; return 0; fi
  if [ -f "$p" ] && [ -r "$p" ]; then printf 'file'; else printf 'broken'; fi
}

team_workflow_marker_in_file() { # <file> -> rc 0 含完整独立配对行；rc 1 不含；rc 2 读取失败
  local f="$1"
  awk -v m="$TEAM_WORKFLOW_MARKER" '
    { s = $0; sub(/\r$/, "", s); gsub(/^[ \t]+|[ \t]+$/, "", s); if (s == m) found = 1 }
    END { exit (found ? 0 : 1) }
  ' "$f" 2>/dev/null
}

team_workflow_json_read() { # <json_path> -> stdout openspec|brief（rc 0）；rc 1 内容不支持/损坏；rc 2 读取失败
  local f="$1" bytes out arc mbytes wf
  if [ "$(team_path_state "$f")" != file ]; then
    team_err "项目流程配置 JSON 不可读或不是普通文件：$f"
    return 2
  fi
  bytes="$(wc -c < "$f" 2>/dev/null | tr -d ' ')" || { team_err "无法读取项目流程配置字节数：$f"; return 2; }
  out="$(LC_ALL=C awk '
BEGIN { RS = "\x00"; nrec = 0 }
{ nrec++; whole = (nrec == 1 ? $0 : whole "\x00" $0) }
END {
  if (nrec != 1) exit 3
  ws = "[ \t\r\n]*"
  if (match(whole, "^" ws "\\{" ws "\"workflow\"" ws ":" ws "\"(openspec|brief)\"" ws "\\}" ws "$")) {
    tmp = whole; gsub(/[ \t\r\n]/, "", tmp)
    if (tmp == "{\"workflow\":\"openspec\"}") { printf "%d:openspec", length(whole); exit 0 }
    if (tmp == "{\"workflow\":\"brief\"}") { printf "%d:brief", length(whole); exit 0 }
  }
  exit 1
}
' "$f" 2>/dev/null)"; arc=$?
  if [ "$arc" -ne 0 ] && [ "$arc" -ne 1 ] && [ "$arc" -ne 3 ]; then
    team_err "读取项目流程配置 JSON 时发生读取错误（非格式问题）：$f"
    return 2
  fi
  if [ "$arc" -eq 0 ]; then
    mbytes="${out%%:*}"; wf="${out#*:}"
    if [ "$mbytes" = "$bytes" ] && { [ "$wf" = openspec ] || [ "$wf" = brief ]; }; then
      printf '%s\n' "$wf"
      return 0
    fi
  fi
  team_err "项目流程配置 JSON 格式不支持或损坏（仅认 {\"workflow\":\"openspec\"} 或 {\"workflow\":\"brief\"} 及其空白排版；转义、附加字段、重复键、NUL 或非 ASCII 拼写均不支持，原件未改）：$f"
  return 1
}

team_workflow_pair_eval() { # <主 config.sh 路径> <所选命令文件路径（可空）> → 设 TEAM_WF_PAIR_*；不一致/异常返回 1
  local main_sh="$1" sel="${2:-}" mr="" json=""
  mr="${main_sh%/.pi/team/config.sh}"; json="${main_sh%config.sh}config.json"
  local ms js ss m_mark=0 s_mark=0 jwf="" rc_marker=0
  TEAM_WF_PAIR_STATE="" TEAM_WF_PAIR_WORKFLOW="" TEAM_WF_PAIR_SOURCE=""
  ms="$(team_path_state "$main_sh")"; js="$(team_path_state "$json")"
  if [ "$ms" = broken ]; then
    team_err "主配置路径异常（断链、目录、不可读或父目录链接异常）：$main_sh"
    return 1
  fi
  if [ "$js" = broken ]; then
    team_err "项目流程配置 JSON 路径异常（断链、目录、不可读或父目录链接异常）：$json"
    return 1
  fi
  if [ -n "$sel" ]; then
    ss="$(team_path_state "$sel")"
    if [ "$ss" != file ]; then
      team_err "所选命令配置不可用（不存在、不是可读普通文件或链接异常）：$sel"
      return 1
    fi
    # 同一文件别名判定：符号链接 realpath 相同，或硬链接 dev:inode 相同，都拒绝把项目 JSON 当命令脚本加载
    local sel_real="" sel_id="" j_id="" rc_marker=0
    sel_real="$(realpath -- "$sel")" || { team_err "无法解析所选配置真实路径：$sel"; return 1; }
    sel_id="$(stat -c '%d:%i' -- "$sel" 2>/dev/null)" || sel_id=""
    if [ "$js" = file ]; then
      local j_real=""
      j_real="$(realpath -- "$json")" || { team_err "无法解析项目流程 JSON 真实路径：$json"; return 1; }
      j_id="$(stat -c '%d:%i' -- "$json" 2>/dev/null)" || j_id=""
      if [ "$sel_real" = "$j_real" ] || { [ -n "$sel_id" ] && [ -n "$j_id" ] && [ "$sel_id" = "$j_id" ]; }; then
        team_err "项目流程配置 JSON 及其别名不能作为 Bash 命令文件加载：$sel（对应 JSON $json）"
        return 1
      fi
    fi
    rc_marker=0; team_workflow_marker_in_file "$sel" || rc_marker=$?
    if [ "$rc_marker" -eq 0 ]; then s_mark=1
    elif [ "$rc_marker" -eq 1 ]; then s_mark=0
    else team_err "读取所选配置配对标识失败：$sel"; return 1; fi
  fi
  if [ "$ms" = file ]; then
    rc_marker=0; team_workflow_marker_in_file "$main_sh" || rc_marker=$?
    if [ "$rc_marker" -eq 0 ]; then m_mark=1
    elif [ "$rc_marker" -eq 1 ]; then m_mark=0
    else team_err "读取主配置配对标识失败：$main_sh"; return 1; fi
  fi

  if [ "$js" = absent ]; then
    if [ "$m_mark" = 1 ]; then
      team_err "主配置带配对标识但缺少配套 JSON（须成对存在，不自动补写或改选）：需要 $json（主配置 $main_sh）"
      return 1
    fi
    if [ "$s_mark" = 1 ]; then
      team_err "主配置无配对标识或无主配置，而所选副本带配对标识且无 JSON，来源不成对：$sel（主配置 $main_sh）"
      return 1
    fi
    # 无 JSON 且双方均无配对标识：旧项目（有主配置）或仅有获准旧单文件 → OpenSpec；两者都无 → 未初始化
    TEAM_WF_PAIR_WORKFLOW="openspec"
    TEAM_WF_PAIR_SOURCE="legacy"
    if [ "$ms" = file ]; then TEAM_WF_PAIR_STATE="legacy"
    elif [ -n "$sel" ]; then TEAM_WF_PAIR_STATE="legacy"
    else TEAM_WF_PAIR_STATE="fresh"; fi
    return 0
  fi

  # js == file
  if [ "$ms" != file ]; then
    team_err "项目存在 JSON 但主配置文件缺失（不成对）：$json（缺少主配置 $main_sh）"
    return 1
  fi
  if [ "$m_mark" = 0 ]; then
    team_err "主配置无配对标识，旁边却存在同名 JSON（旧项目同名文件不能自动当作选择；须由 PM 核实来历）：$main_sh 与 $json"
    return 1
  fi
  jwf="$(team_workflow_json_read "$json")" || return 1
  TEAM_WF_PAIR_STATE="paired"
  TEAM_WF_PAIR_WORKFLOW="$jwf"
  TEAM_WF_PAIR_SOURCE="$json"
  return 0
}

# 文件与落点版本快照（区分确实不存在与损坏；含 sha 与 realpath），用于加载前后及输出列表前一致性核对
team_workflow_snapshot() { # <主 config.sh> <所选 Bash> -> stdout 6 个制表符分隔字段
  local main_sh="$1" sel="${2:-}" json=""
  json="${main_sh%config.sh}config.json"
  local j_st m_st s_st j_fp="absent" j_real="absent" m_fp="absent" m_real="absent" s_fp="absent" s_real="absent"
  j_st="$(team_path_state "$json")"; m_st="$(team_path_state "$main_sh")"
  if [ -n "$sel" ]; then s_st="$(team_path_state "$sel")"; else s_st="absent"; fi
  if [ "$j_st" = file ]; then
    j_fp="$(sha256sum "$json" | cut -d' ' -f1)" || return 1; j_real="$(realpath -- "$json")" || return 1
  elif [ "$j_st" = broken ]; then j_fp="broken"; j_real="broken"; fi
  if [ "$m_st" = file ]; then
    m_fp="$(sha256sum "$main_sh" | cut -d' ' -f1)" || return 1; m_real="$(realpath -- "$main_sh")" || return 1
  elif [ "$m_st" = broken ]; then m_fp="broken"; m_real="broken"; fi
  if [ "$s_st" = file ]; then
    s_fp="$(sha256sum "$sel" | cut -d' ' -f1)" || return 1; s_real="$(realpath -- "$sel")" || return 1
  elif [ "$s_st" = broken ]; then s_fp="broken"; s_real="broken"; fi
  printf '%s\t%s\t%s\t%s\t%s\t%s' "$j_fp" "$j_real" "$m_fp" "$m_real" "$s_fp" "$s_real"
}

# 首次配置写入后的真实重读：只保留进程真实环境（printenv 可见）或入口快照中的覆盖，清掉首载派生默认后再走完整加载。
# 首次写入或 --force 重建后的磁盘读回核对（只读不执行 Bash，不再次 source 所选脚本）：
# 用标准 JSON 读取器核 config.json，用文本读取器核主 Bash 的配对行与诊断行，并核对所选 Bash 未意外改变；
# 全部相符后把加载快照推进到刚核过的文件版本，使后续 version_recheck / 列表指纹与已核磁盘字节一致。
# 写前与替换前复核：主配置原路径、真实落点、sha 与主 JSON 的加载时快照字段（存在/缺失/链接落点与内容 sha）均未变化。
# 在任何目标文件替换或主配置派生文档改写之前调用，杜绝“先覆盖后发现变化”或拿新变动当新基准。
team_verify_main_unchanged_since_load() {
  team_workflow_version_recheck || return 1
  return 0
}

# 配置写入锁的目标规范身份：解析到真实文件 realpath（使经不同符号链接别名指向同一文件的 config set / 写入器 / --force 互相同步）。
team_config_lock_canon() { # <文件路径> -> stdout 锁用规范路径（失败返回非零）
  [ -n "${1:-}" ] || { team_err "配置写入锁规范路径失败：目标路径为空"; return 1; }
  local r=""
  if r="$(realpath -e -- "$1" 2>/dev/null)"; then printf '%s\n' "$r"
  else r="$(readlink -m -- "$1")" || return 1; [ -n "$r" ] || return 1; printf '%s\n' "$r"; fi
}

team_verify_written_config() { # <mode: first|rebuild> <期望 workflow: openspec|brief> <期望诊断文本: 0|1> <期望配对标识: 0|1> -> rc 0/1
  local mode="$1" want_wf="$2" want_req="$3" expect_marker="$4"
  local main_sh="${TEAM_WF_MAIN_SH:-}" sel_sh="${TEAM_WF_SEL_SH:-}"
  local main_json="" disk_req="" pair_wf="" pair_src="" pair_state="" pair_mark=0 snap_now=""
  main_json="${main_sh%config.sh}config.json"
  [ -n "$main_sh" ] || { team_err "读回核对缺少已加载的主配置路径"; return 1; }
  [ "$(team_path_state "$main_sh")" = file ] || { team_err "读回核对：主配置 $main_sh 不是可读普通文件"; return 1; }

  # 复用 pair_eval 的既有新旧项目判断读回主根两件（不执行 Bash；旧无 JSON 项目按 legacy openspec 返回、来源 legacy）
  team_workflow_pair_eval "$main_sh" "" || { team_err "写入后主根配置对核对失败：$main_sh / $main_json"; return 1; }
  pair_wf="$TEAM_WF_PAIR_WORKFLOW"
  pair_src="$TEAM_WF_PAIR_SOURCE"
  pair_state="$TEAM_WF_PAIR_STATE"
  if [ "$pair_state" = paired ]; then pair_mark=1; fi
  disk_req="$(team_config_file_value "$main_sh" TEAM_REQUIRE_OPENSPEC)" || disk_req=""
  if [ "$pair_wf" != "$want_wf" ] || [ "$pair_mark" != "$expect_marker" ] || [ "$disk_req" != "$want_req" ]; then
    team_err "写入后读回不一致（未重新执行配置）：流程 $pair_wf（期望 $want_wf）、配对标识 $pair_mark（期望 $expect_marker）、Bash 诊断 ${disk_req:-空}（期望 $want_req）：$main_sh / $main_json"
    return 1
  fi

  local sel_real="" main_real=""
  main_real="$(realpath -- "$main_sh" 2>/dev/null)" || main_real=""
  if [ -n "$sel_sh" ]; then
    if [ "$(team_path_state "$sel_sh")" != file ]; then
      team_err "读回核对时发现先前所选配置文件已消失或不可读（拒绝重新选路）：$sel_sh"
      return 1
    fi
    sel_real="$(realpath -e -- "$sel_sh" 2>/dev/null)" || sel_real=""
    if [ -n "${TEAM_WF_SEL_REAL:-}" ] && [ "$sel_real" != "$TEAM_WF_SEL_REAL" ]; then
      team_err "写入前后所选配置真实落点改变（拒绝沿用已改向来源）：原落点 $TEAM_WF_SEL_REAL，现落点 $sel_real"
      return 1
    fi
  fi

  # 所选在加载时即为主文件的真实落点（允许经主件的符号链接别名寻址）且现在仍解析到主件 → 固定该原所选路径裸重读一次；
  # 所选是外部文件或外部链接中途改指主文件 → 绝不重新 source，只核存在/原落点/字节未变并推进主配置摘要与快照。
  if [ "$mode" = first ] || [ -z "$sel_sh" ] || { [ "$sel_real" = "$main_real" ] && [ "$sel_real" = "${TEAM_WF_SEL_REAL_AT_LOAD:-}" ]; }; then
    local _save_tcf_set="${TEAM_CONFIG_FILE+x}" _save_tcf="${TEAM_CONFIG_FILE:-}" _save_argc="${_TEAM_CONFIG_ARGV:-}" _save_tcf_exp=0
    local _pin_target="${sel_sh:-$main_sh}"
    case "$(declare -p TEAM_CONFIG_FILE 2>/dev/null)" in "declare -x"*) _save_tcf_exp=1 ;; esac
    TEAM_CONFIG_FILE="$_pin_target"; _TEAM_CONFIG_ARGV=1
    team_load_config
    local _rl_rc=$?
    if [ "$_save_tcf_set" = x ]; then
      TEAM_CONFIG_FILE="$_save_tcf"
      if [ "$_save_tcf_exp" = 1 ]; then export TEAM_CONFIG_FILE; else export -n TEAM_CONFIG_FILE; fi
    else
      unset TEAM_CONFIG_FILE
    fi
    _TEAM_CONFIG_ARGV="$_save_argc"
    if [ "$_rl_rc" -ne 0 ]; then return "$_rl_rc"; fi
    local _loaded_r=""
    _loaded_r="$(realpath -e -- "${TEAM_CONFIG:-}" 2>/dev/null)" || _loaded_r=""
    if [ -z "$_loaded_r" ] || [ "$_loaded_r" != "$main_real" ]; then
      team_err "写后重读所选落点与刚写主配置真实目标不一致（所选 ${TEAM_CONFIG:-无}，主目标 $main_real）"
      return 1
    fi
  else
    local cur_sel_fp=""
    cur_sel_fp="$(sha256sum "$sel_sh" 2>/dev/null | cut -d' ' -f1)" || cur_sel_fp=""
    if [ -z "$cur_sel_fp" ] || [ "$cur_sel_fp" != "${TEAM_CONFIG_LOADED_FP:-}" ]; then
      team_err "写入期间所选外部命令文件发生变化（未触碰但已变动，停止）：$sel_sh"
      return 1
    fi
    TEAM_SPEC_WORKFLOW="$want_wf"
    TEAM_WORKFLOW_SOURCE="$pair_src"
    TEAM_WORKFLOW_PAIR_STATE="$pair_state"
    TEAM_WF_MAIN_SH="$main_sh"
    TEAM_WF_SEL_SH="$sel_sh"
    TEAM_WF_SEL_REAL="$sel_real"
    snap_now="$(team_workflow_snapshot "$main_sh" "$sel_sh")" || return 1
    TEAM_WF_LOAD_SNAPSHOT="$snap_now"
    TEAM_CONFIG_MAIN_LOADED_FP="$(sha256sum "$main_sh" | cut -d' ' -f1)"
    TEAM_CONFIG_LOADED_FP="$cur_sel_fp"
  fi

  if [ -z "${TEAM_CONFIG:-}" ] || [ -z "${TEAM_WF_SEL_SH:-}" ]; then
    team_err "写入后所选命令路径仍为空（状态未完整恢复）：$main_sh"
    return 1
  fi
  if [ "${TEAM_SPEC_WORKFLOW:-}" != "$want_wf" ]; then
    team_err "写入后已加载流程 ${TEAM_SPEC_WORKFLOW:-空} 与期望 $want_wf 不符"
    return 1
  fi
  return 0
}

team_workflow_version_recheck() { # 与本次 team_load_config 加载时快照比对：任一主根/JSON/主 Bash/所选 Bash 改变即拒绝
  local cur main_sh="${TEAM_WF_MAIN_SH:-}" sel="${TEAM_WF_SEL_SH:-}"
  if [ -z "${TEAM_WF_LOAD_SNAPSHOT:-}" ] || [ -z "$main_sh" ]; then
    team_err "尚未完成配置加载快照（不能证明显示值与文件版本一致）"
    return 1
  fi
  cur="$(team_workflow_snapshot "$main_sh" "$sel")" || { team_err "读取配置对当前版本失败（不输出可能混搭的结果）：$main_sh / ${sel:-（无）}"; return 1; }
  if [ "$cur" != "$TEAM_WF_LOAD_SNAPSHOT" ]; then
    team_err "配置来源在加载后发生变化（项目 JSON / 主 config.sh / 所选 Bash 的存在性、落点或内容已变，请重新读取）：主配置 $main_sh；所选配置 ${sel:-（无）}；项目 JSON ${main_sh%config.sh}config.json"
    return 1
  fi
  return 0
}

# 载入配置 + 填默认值。TEAM_CWD 固定为调用时的工作目录（后续 cd 不影响 git 定位）。

# ---------------------------------------------------------------- TEAM_PULSE_* 解析（D22 改名）
# 巡检在 v1.36.0 由 watchdog 改名 pulse。别名期（→ v2.0.0）六个变量的有效值一律是：
#   TEAM_PULSE_<NAME>（非空）＞ TEAM_WATCH_<NAME>（非空，用到就点名）＞ 文档默认值
# 优先级只许存在这一个函数里；脚本各处只读解析结果 $TEAM_PULSE_*，不再各自拼兜底。
TEAM_PULSE_VAR_NAMES="INTERVAL NUDGE_GAP MAX_RESTARTS PENDING_BOARD REBUILD_TMUX WINDOW"

team_pulse_var() { # <NAME> <默认值> → 有效值（必须在 team_load_config 覆盖 TEAM_PULSE_* 之前调用）
  local pn="TEAM_PULSE_$1" wn="TEAM_WATCH_$1"
  if [ -n "${!pn:-}" ]; then printf '%s\n' "${!pn}"; return 0; fi
  if [ -n "${!wn:-}" ]; then printf '%s\n' "${!wn}"; return 0; fi
  printf '%s\n' "$2"
}

team_pulse_legacy_vars() { # → 别名期里**正在生效**的旧变量名（空格分隔；必须在 TEAM_PULSE_* 被填默认前调用）
  local n pn wn out=""
  for n in $TEAM_PULSE_VAR_NAMES; do
    pn="TEAM_PULSE_$n"; wn="TEAM_WATCH_$n"
    if [ -z "${!pn:-}" ] && [ -n "${!wn:-}" ]; then out="${out:+$out }$wn"; fi
  done
  printf '%s\n' "$out"
}

team_pulse_legacy_suffix() { # → “（legacy: TEAM_WATCH_INTERVAL=17 …）”；没有旧变量在生效 → 空
  local n v out=""
  for n in ${TEAM_PULSE_LEGACY_USED:-}; do
    v="${!n:-}"
    out="${out:+$out }$n=$v"
  done
  [ -n "$out" ] && printf '（legacy: %s）\n' "$out"
  return 0
}

# 统一配置来源归属核对（design §2.3.1、§2.4）：用于显式 --config、继承 TEAM_CONFIG_FILE、目录发现与主根回落，
# 只此一份判断。同时看词法路径（realpath -sm 不展开链接）与真实落点：两端各自向上找最近的 Git 仓库（嵌套库先命中内层），
# 其 git-common-dir（主库 .git 真实目录）若与当前项目主根的 git-common-dir 不同，则属另一仓库不可作来源；
# 同一 Git 公共目录下的外置工作树 W 及合法链接放行；不属于任何 Git 仓库的非标准外置单文件也放行。
team_config_source_check() { # <候选配置路径> <当前项目主根（Git 推导）> [首次读取时已核实的主工作树公共目录]
  local p="$1" self_root="$2" orig="" cr="" q d gcd gcd_r top self_gcd self_gcd_r side
  [ -n "$p" ] || return 0
  case "$p" in /*) ;; *) p="${TEAM_CWD:-$PWD}/$p" ;; esac
  if orig="$(realpath -sm -- "$p" 2>/dev/null)"; then :; else orig=""; fi
  if ! cr="$(team_physical_candidate_path "$p")"; then
    team_err "配置路径是断链链接、父目录链接异常或父目录不可访问（不按缺失处理）：$p"
    return 1
  fi
  local self_base="${self_root:-}"
  if [ -z "$self_base" ]; then self_base="$(dirname "$(dirname "$(dirname "$cr")")")"; fi
  self_gcd="${3:-}"
  if [ -z "$self_gcd" ]; then
    self_gcd="$(git -C "$self_base" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || self_gcd=""
  fi
  if [ -z "$self_gcd" ] || ! self_gcd_r="$(realpath -- "$self_gcd" 2>/dev/null)"; then
    team_err "无法确认当前项目 Git 公共目录（Git 身份查询失败不等于没有 Git），不按未核归属配置继续：$self_base"
    return 1
  fi
  for q in "$orig" "$cr"; do
    [ -n "$q" ] || continue
    d="$(dirname -- "$q")"
    while :; do
      if [ -e "$d/.git" ] || [ -L "$d/.git" ]; then
        # 两条路径仍各自找最近的 .git；只有正好命中入口已核实的工作树才免于重问。
        if [ -n "${3:-}" ] && [ "$d" = "$self_base" ]; then break; fi
        gcd="$(git -C "$d" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || gcd=""
        if [ -z "$gcd" ] || ! gcd_r="$(realpath -- "$gcd" 2>/dev/null)"; then
          team_err "配置来源所在 Git 仓库身份查询失败（不当作普通外置文件放行）：$q（目录 $d）"
          return 1
        fi
        top="$(git -C "$d" rev-parse --show-toplevel 2>/dev/null)" || top=""
        if [ -z "$top" ]; then
          team_err "配置来源所在目录 Git 工作树查询失败：$q（目录 $d）"
          return 1
        fi
        if [ "$gcd_r" != "$self_gcd_r" ]; then
          side="词法路径"; [ "$q" = "$cr" ] && side="链接落点"
          team_err "配置来源$side属于另一 Git 项目，不能作为本项目命令来源（显式指定、继承或目录发现均同样拒绝）："
          team_err "  候选配置 $p（$side $q，归属仓库 $top）≠ 当前项目主根 $self_root"
          team_err "  请先清除继承的 TEAM_CONFIG_FILE 或用 --config 显式选择同项目/非 Git 位置的获准文件。"
          return 1
        fi
        break
      fi
      [ "$d" = "/" ] && break
      d="$(dirname -- "$d")"
    done
  done
  return 0
}

# 首次或重建写前核目标父目录归属：父目录（或 .pi/.pi/team 符号链接落点）属于另一 Git 仓库时在 mkdir/写任何字节前拒绝。
team_config_write_parent_check() { # <目标 config.sh> <当前项目主根> -> rc 0 安全；rc 1 具名拒绝
  local t="$1" root="$2" resolved="" d="" self_real=""
  resolved="$(team_physical_candidate_path "$t")" || { team_err "目标路径断链或父目录链异常，拒绝创建：$t"; return 1; }
  team_config_source_check "$t" "$root" || return 1
  d="$(dirname -- "$resolved")"
  while [ ! -d "$d" ]; do
    [ -L "$d" ] && { team_err "目标父目录祖先含断链：$d"; return 1; }
    d="$(dirname -- "$d")"
  done
  d="$(realpath -e -- "$d")" || return 1
  self_real="$(realpath -e -- "$root")" || { team_err "当前项目主根不可解析：$root"; return 1; }
  case "$d" in
    "$self_real"|"$self_real"/*) return 0 ;;
  esac
  # 主根外的链接目标：只有与本项目同一 git-common-dir（如同仓另一链接工作树 W 的目录）才属合法同仓落点；
  # 其它外部非 Git 位置或无授权跨目录写入一律拒绝（真实外库已被上方 team_config_source_check 拒绝）。
  local d_gcd="" s_gcd="" d_rgcd="" s_rgcd=""
  d_gcd="$(git -C "$d" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || d_gcd=""
  s_gcd="$(git -C "$self_real" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || s_gcd=""
  if [ -n "$d_gcd" ] && [ -n "$s_gcd" ]; then
    d_rgcd="$(realpath -- "$d_gcd" 2>/dev/null)" || d_rgcd=""
    s_rgcd="$(realpath -- "$s_gcd" 2>/dev/null)" || s_rgcd=""
    [ -n "$d_rgcd" ] && [ "$d_rgcd" = "$s_rgcd" ] && return 0
  fi
  team_err "配置创建/写入物理父目录不在项目主根内且不属于同一 Git 仓库（拒绝写向外部未授权位置）：$t（父目录祖先 $d）"
  return 1
}

team_load_config() {
  # 入口结果只交给紧接的这次读取；换目录、重读（含失败后重试）及写前检查仍独立查 Git。
  local _wf_entry_gcd=""
  if [ "${_TEAM_ENTRY_GIT[0]:-}" = "$PWD" ] && [ "${_TEAM_ENTRY_GIT[1]:-}" = "${TEAM_IDENTITY_MAIN_ROOT:-}" ] &&
     [ -d "${_TEAM_ENTRY_GIT[2]:-}" ] && [ ! -L "${_TEAM_ENTRY_GIT[2]:-}" ]; then
    _wf_entry_gcd="${_TEAM_ENTRY_GIT[2]}"
  fi
  _TEAM_ENTRY_GIT=()
  # 启动来源标记区分：真入口标记只在一次性入口捕获块里从 env -0 记入 _TEAM_ENTRY_LC_PAIRS（不可变）；
  # 本函数末尾为子窗口生成的 TEAM_LAUNCH_CFG_* 只是当前加载派生的非导出 shell 变量，不作为同进程重读的外部窗口要求。
  local _in_lc_main="" _in_lc_file="" _in_lc_real="" _in_lc_sess="" _in_lc_docs="" _in_lc_pm=""
  TEAM_CWD="${TEAM_CWD:-$PWD}"
  TEAM_SKILL_DIR="${TEAM_SKILL_DIR:-$(team_skill_dir)}"

  # M40：锁定入口已从目录推导出身份 —— 继承的 TEAM_* 身份先存档再清掉；之后它们只可能由
  # 项目自己的配置或推导结果填值。非锁定调用（测试夹具直接 source common.sh）行为与历史一致。
  if [ "${TEAM_IDENTITY_LOCKED:-0}" = "1" ]; then team_identity_lock_env; fi

  TEAM_MODEL_RETIRED_ENV=""
  local _retired
  for _retired in TEAM_DEFAULT_MODEL TEAM_AGENT_MODELS; do
    [ -z "${!_retired+x}" ] || TEAM_MODEL_RETIRED_ENV="${TEAM_MODEL_RETIRED_ENV:+$TEAM_MODEL_RETIRED_ENV }$_retired"
  done
  TEAM_UPGRADE_CONFIRMED="${TEAM_ASSUME_YES:-0}"
  # 只在首次加载一次性从进程环境（env -0）捕获入口导出的真覆盖（只读环境，不用 export -p 查名字以免主动导出）。
  if [ "${_TEAM_ENTRY_ENV_CAPTURED:-0}" != 1 ]; then
    _TEAM_ENTRY_ENV_PAIRS=()
    _TEAM_ENTRY_LC_PAIRS=()
    local _kv _k
    while IFS= read -r -d '' _kv; do
      case "$_kv" in TEAM_*=*) ;; *) continue ;; esac
      _k="${_kv%%=*}"
      case "$_k" in
        TEAM_LAUNCH_CFG_*) _TEAM_ENTRY_LC_PAIRS+=("$_kv"); continue ;;
        TEAM_CONFIG_FILE|TEAM_ASSUME_YES|TEAM_CLI|TEAM_SPEC_WORKFLOW) continue ;;
      esac
      if [ "${TEAM_IDENTITY_LOCKED:-0}" = "1" ]; then
        case "$_k" in TEAM_ROOT|TEAM_MAIN_ROOT|TEAM_PROJECT|TEAM_SESSION) continue ;; esac
      fi
      _TEAM_ENTRY_ENV_PAIRS+=("$_kv")
    done < <(env -0)
    _TEAM_ENTRY_ENV_CAPTURED=1
  fi
  # 从一次性入口标记数组还原不可变的真入口标记（不读当前 shell 或当下 env，避免把上次生成值或后续改动当窗口要求）
  local _lp_kv=""
  for _lp_kv in ${_TEAM_ENTRY_LC_PAIRS[@]+"${_TEAM_ENTRY_LC_PAIRS[@]}"}; do
    case "${_lp_kv%%=*}" in
      TEAM_LAUNCH_CFG_MAIN) _in_lc_main="${_lp_kv#*=}" ;;
      TEAM_LAUNCH_CFG_FILE) _in_lc_file="${_lp_kv#*=}" ;;
      TEAM_LAUNCH_CFG_REAL) _in_lc_real="${_lp_kv#*=}" ;;
      TEAM_LAUNCH_CFG_SESSION) _in_lc_sess="${_lp_kv#*=}" ;;
      TEAM_LAUNCH_CFG_DOCS) _in_lc_docs="${_lp_kv#*=}" ;;
      TEAM_LAUNCH_CFG_PM) _in_lc_pm="${_lp_kv#*=}" ;;
    esac
  done
  # 完成真入口捕获和局部快照之后才清除进程环境中的六个启动变量：既保证 env -0 首捕能读到窗口真传入值，
  # 又保证随后 source 配置脚本时环境中不含启动标记，且 _env_pairs 不恢复它们。
  unset TEAM_LAUNCH_CFG_MAIN TEAM_LAUNCH_CFG_FILE TEAM_LAUNCH_CFG_REAL TEAM_LAUNCH_CFG_SESSION TEAM_LAUNCH_CFG_DOCS TEAM_LAUNCH_CFG_PM
  # 上一次成功加载在同一进程留下的所选原路径与落点（供同一进程写后重读防止目标消失后被重新选路）
  local _prev_sel_path="${TEAM_WF_SEL_SH:-}" _prev_sel_real="${TEAM_WF_SEL_REAL:-}"
  local _wf_explicit_ptr=0 _wf_inherited_ptr=0
  if [ -n "${TEAM_CONFIG_FILE:-}" ]; then
    _wf_explicit_ptr=1
    # CLI --config 标 _TEAM_CONFIG_ARGV=1；其余非空 TEAM_CONFIG_FILE 若与入口环境快照一致则是继承指针。
    if [ "${_TEAM_CONFIG_ARGV:-0}" != 1 ] && [ -n "${TEAM_IDENTITY_INHERIT_CONFIG_FILE:-}" ] \
       && [ "$TEAM_CONFIG_FILE" = "${TEAM_IDENTITY_INHERIT_CONFIG_FILE}" ]; then
      _wf_inherited_ptr=1
    elif [ "${_TEAM_CONFIG_ARGV:-0}" != 1 ] && [ -z "${TEAM_IDENTITY_INHERIT_CONFIG_FILE+x}" ] \
         && [[ "$(declare -p TEAM_CONFIG_FILE 2>/dev/null)" == "declare -x "* ]]; then
      _wf_inherited_ptr=1
    fi
  fi
  # 项目主根严格来自本次目录或 --root 的 Git 身份（TEAM_IDENTITY_MAIN_ROOT 由入口 team_identity_resolve 推导），
  # 求取失败不回退相对路径、当前目录或配置自报路径，也不回退环境自报 TEAM_MAIN_ROOT。
  local _wf_mr="${TEAM_IDENTITY_MAIN_ROOT:-}"
  if [ -z "$_wf_mr" ]; then
    local _wf_gbase="${_TEAM_ROOT_ARG:-${TEAM_CWD:-$PWD}}" _wf_gcd=""
    if [ -d "$_wf_gbase" ] && _wf_gcd="$(git -C "$_wf_gbase" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" && [ -n "$_wf_gcd" ]; then
      _wf_gcd="$(realpath -- "$_wf_gcd")" && _wf_mr="$(dirname -- "$_wf_gcd")" || _wf_mr=""
    fi
  fi
  local _wf_main_cfg="" _wf_self_main="$_wf_mr"
  if [ -z "$_wf_mr" ] || [[ "$_wf_mr" != /* ]]; then
    team_err "无法从 Git 身份确定项目主工作树根（不在 Git 工作树或主根求取失败），不以相对路径或当前目录代替"
    return 1
  fi
  _wf_main_cfg="$_wf_mr/.pi/team/config.sh"

  local _wf_find_rc=0
  # 仅在该查找点接住预期非零（1=新仓库尚无配置，2=找到路径但不是可读普通文件）：
  # || 列表阻止顶层 set -e 在分号前退出，且保留命令替换输出的目标路径供下方按路径报错；
  # 不把整个 team_load_config 放进条件，后续 source 配置中途失败仍由顶层 set -e / _TEAM_CONFIG_SOURCE_RC 立即终止。
  TEAM_CONFIG="$(team_find_config)" || _wf_find_rc=$?
  if [ "$_wf_find_rc" -eq 2 ] || { [ -n "$TEAM_CONFIG" ] && { [ ! -f "$TEAM_CONFIG" ] || [ ! -r "$TEAM_CONFIG" ]; }; }; then
    if [ "$_wf_explicit_ptr" = 1 ]; then
      team_err "所选配置不可用（不存在、不是普通文件或不可读）：${TEAM_CONFIG:-${TEAM_CONFIG_FILE:-}}"
      # 仅 init / bootstrap（含预览）对显式所选配置不可用恢复既有退出码 4；其余命令落到共用 return 1
      if [ "${CMD:-}" = init ] || [ "${CMD:-}" = bootstrap ]; then return 4; fi
    else
      team_err "发现的项目配置路径不是可读的普通文件（不越过它取父目录/主配置）：$TEAM_CONFIG"
    fi
    return 1
  fi
  if [ -z "$TEAM_CONFIG" ]; then
    if [ "$_wf_explicit_ptr" = 1 ]; then
      team_err "所选配置不可用：$TEAM_CONFIG_FILE"
      if [ "${CMD:-}" = init ] || [ "${CMD:-}" = bootstrap ]; then return 4; fi
      return 1
    fi
  fi
  # 同一进程重载时已有所选文件：若该原路径已无法解析（被删/断链）或这次找到的文件与加载时的原路径/落点不同，
  # 一律拒绝重新选路（不允许文件消失后悄悄退到主配置或目录里另一份配置）。
  if [ -n "$_prev_sel_path" ]; then
    if [ -z "$TEAM_CONFIG" ] || ! team_physical_candidate_path "$_prev_sel_path" >/dev/null 2>&1; then
      team_err "先前所选配置文件在重读时已消失或路径不可解析（拒绝重新选择其它配置）：$_prev_sel_path"
      return 1
    fi
    local _new_sel_real="" _now_prev_real=""
    _new_sel_real="$(realpath -- "$TEAM_CONFIG" 2>/dev/null)" || _new_sel_real=""
    _now_prev_real="$(realpath -- "$_prev_sel_path" 2>/dev/null)" || _now_prev_real=""
    if [ -z "$_now_prev_real" ] || [ "$_now_prev_real" != "${_prev_sel_real:-$_now_prev_real}" ] || [ "$_new_sel_real" != "$_now_prev_real" ]; then
      team_err "重读前后所选配置真实落点不一致（疑似符号链接改向，不重新选文件）：原路径 $_prev_sel_path，重读所选 ${TEAM_CONFIG:-空}"
      return 1
    fi
  fi
  # 先核所有可能读取/执行路径的 Git 归属（主 config.sh、主 JSON、所选 Bash），确认归属后才读取内容或快照；主根只取 Git 身份推导。
  local _wf_self_mr="${_wf_main_cfg%/.pi/team/config.sh}"
  if [ -z "$_wf_self_mr" ] || [[ "$_wf_self_mr" != /* ]]; then
    team_err "配置主根不是绝对路径（$_wf_main_cfg），拒绝继续"
    return 1
  fi
  team_config_source_check "$_wf_main_cfg" "$_wf_self_main" "$_wf_entry_gcd" || return 1
  team_config_source_check "${_wf_main_cfg%config.sh}config.json" "$_wf_self_main" "$_wf_entry_gcd" || return 1
  if [ -n "$TEAM_CONFIG" ]; then
    team_config_source_check "$TEAM_CONFIG" "$_wf_self_main" "$_wf_entry_gcd" || return 1
  elif [ -n "${TEAM_CONFIG_FILE:-}" ]; then
    team_config_source_check "$TEAM_CONFIG_FILE" "$_wf_self_main" "$_wf_entry_gcd" || return 1
  fi
  local _wf_snap_before="" _wf_sel_real=""
  TEAM_CFG_STATE_AT_LOAD="$(team_path_state "$_wf_main_cfg")"
  _wf_snap_before="$(team_workflow_snapshot "$_wf_main_cfg" "$TEAM_CONFIG")" || { team_err "配置对版本快照读取失败"; return 1; }
  if [ -n "$_in_lc_main" ] && [ "$(realpath -e -- "$_in_lc_main" 2>/dev/null)" = "$(realpath -e -- "$_wf_mr" 2>/dev/null)" ]; then
    local _pre_sel_r="" _pre_orig_r=""
    if [ -n "${TEAM_CONFIG:-}" ]; then _pre_sel_r="$(realpath -e -- "$TEAM_CONFIG" 2>/dev/null)" || _pre_sel_r=""; fi
    if [ -n "$_in_lc_file" ]; then _pre_orig_r="$(realpath -e -- "$_in_lc_file" 2>/dev/null)" || _pre_orig_r=""; fi
    if [ -z "$_pre_sel_r" ] || [ "$_pre_sel_r" != "${_in_lc_real:-}" ] || [ "$_pre_orig_r" != "${_in_lc_real:-}" ]; then
      team_err "启动窗口交付的配置原路径/落点在 source 前已失效或改向（拒绝执行）：原路径 ${_in_lc_file:-空}；当前候选 ${TEAM_CONFIG:-无}"
      return 1
    fi
  fi
  if ! team_workflow_pair_eval "$_wf_main_cfg" "$TEAM_CONFIG"; then
    return 1
  fi
  # 先读结果保存在本次加载私有局部变量中：后续 source 即使定义同名全局 TEAM_WF_* 也不能改变本次流程决定
  local _wf_json_result="$TEAM_WF_PAIR_WORKFLOW" _wf_source_result="$TEAM_WF_PAIR_SOURCE" _wf_state_result="$TEAM_WF_PAIR_STATE"
  local _wf_main_fp_at_read="" _wf_sel_fp_at_read=""
  _wf_main_fp_at_read="$(sha256sum "$_wf_main_cfg" 2>/dev/null | cut -d' ' -f1)" || _wf_main_fp_at_read="absent"
  if [ "$(team_path_state "$_wf_main_cfg")" != file ]; then _wf_main_fp_at_read="absent"; fi
  if [ -n "$TEAM_CONFIG" ]; then
    _wf_sel_fp_at_read="$(sha256sum "$TEAM_CONFIG" 2>/dev/null | cut -d' ' -f1)" || { team_err "无法读取所选配置版本摘要：$TEAM_CONFIG"; return 1; }
    _wf_sel_real="$(realpath -- "$TEAM_CONFIG")" || { team_err "无法解析所选配置的真实路径：$TEAM_CONFIG"; return 1; }
  fi
  # Keep the selected path (including a legitimate symlink path). Only an explicit pointer stays exported
  # for child team invocations; a directory-discovered config is not exported (window prefix sets it explicitly).
  if [ -n "$TEAM_CONFIG" ]; then
    TEAM_CONFIG_FILE="$TEAM_CONFIG"
    if [ "$_wf_explicit_ptr" = 1 ] && [ "$_wf_inherited_ptr" = 0 ]; then export TEAM_CONFIG_FILE; else export -n TEAM_CONFIG_FILE; fi
  fi
  _TEAM_CONFIG_SOURCE_RC=0
  # Migration must refuse dynamic relevant shapes before sourcing them. Normal config remains trusted Bash.
  if [ -n "$TEAM_CONFIG" ] && [ "${CMD:-}" = config ] && [ "${ARGS[1]:-}" = upgrade-models ]; then
    team_config_model_source_shape "$TEAM_CONFIG" || return $?
  fi

  TEAM_CONFIG_MAIN_LOADED_FP="$_wf_main_fp_at_read"
  if [ -n "$TEAM_CONFIG" ]; then
    TEAM_CONFIG_LOADED_FP="$_wf_sel_fp_at_read"
    # 环境变量优先于配置文件；TEAM_SPEC_WORKFLOW 永不从 Bash 或环境恢复，只在加载后由 JSON 结果赋值。
    # 环境覆盖只取首次从入口环境捕获的那份固定清单（含显式空值），绝不在重读时再扫当前 shell 变量。
    local _env_pairs=(${_TEAM_ENTRY_ENV_PAIRS[@]+"${_TEAM_ENTRY_ENV_PAIRS[@]}"}) _team_ifs_saved="" _team_ifs_was_set=0
    if [ "${IFS+x}" = "x" ]; then _team_ifs_saved="$IFS"; _team_ifs_was_set=1; fi
    set +u
    unset TEAM_SPEC_WORKFLOW TEAM_REQUIRE_OPENSPEC TEAM_REQUIRE_MAGIC_CONTEXT
    # shellcheck disable=SC1090
    . "$TEAM_CONFIG"
    _TEAM_CONFIG_SOURCE_RC=$?
    unset TEAM_SPEC_WORKFLOW
    if [ "$_team_ifs_was_set" = "1" ]; then IFS="$_team_ifs_saved"; else unset IFS; fi
    if [ "$_TEAM_CONFIG_SOURCE_RC" -ne 0 ]; then
      set -u
      team_err "配置文件执行失败（退出码 $_TEAM_CONFIG_SOURCE_RC）：$TEAM_CONFIG"
      return "$_TEAM_CONFIG_SOURCE_RC"
    fi
    set -u
    for _k in "${_env_pairs[@]:-}"; do
      [ -n "$_k" ] || continue
      printf -v "${_k%%=*}" '%s' "${_k#*=}" || { team_err "恢复环境覆盖失败：${_k%%=*}"; return 1; }
    done
  else
    unset TEAM_SPEC_WORKFLOW
  fi

  # 加载结束复核：主配置、JSON、所选文件及链接落点在加载前后必须完全一致，否则放弃本次决定。
  local _wf_snap_after=""
  _wf_snap_after="$(team_workflow_snapshot "$_wf_main_cfg" "$TEAM_CONFIG")" || { team_err "加载后配置版本快照读取失败"; return 1; }
  if [ "$_wf_snap_after" != "$_wf_snap_before" ]; then
    team_err "配置来源在加载期间发生变化（项目 JSON / 主配置 / 所选配置版本或链接落点改变，请重新读取）：主配置 $_wf_main_cfg；所选配置 ${TEAM_CONFIG:-（无）}；项目 JSON ${_wf_main_cfg%config.sh}config.json"
    return 1
  fi
  # 上方快照已逐字节与落点证明主配置、JSON、所选文件与加载前完全一致，直接复用加载前私有局部结果（每次加载只完整读一次配对，不重复解析）
  TEAM_WF_MAIN_SH="$_wf_main_cfg"
  TEAM_WF_SEL_SH="${TEAM_CONFIG:-}"
  TEAM_WF_SEL_REAL="${_wf_sel_real:-}"
  TEAM_WF_SEL_REAL_AT_LOAD="$TEAM_WF_SEL_REAL"
  if [ -z "$TEAM_WF_SEL_REAL" ] && [ -n "$TEAM_CONFIG" ]; then TEAM_WF_SEL_REAL="$(realpath -- "$TEAM_CONFIG" 2>/dev/null)" || TEAM_WF_SEL_REAL=""; fi
  TEAM_WF_LOAD_SNAPSHOT="$_wf_snap_before"
  # 流程只来自配对 JSON（或旧项目固定默认 OpenSpec）；Bash 内同名赋值或环境变量一律不参与。
  TEAM_SPEC_WORKFLOW="$_wf_json_result"
  TEAM_WORKFLOW_SOURCE="$_wf_source_result"
  TEAM_WORKFLOW_PAIR_STATE="$_wf_state_result"
  TEAM_MAIN_REAL_AT_LOAD="$(realpath -- "$_wf_main_cfg" 2>/dev/null)" || TEAM_MAIN_REAL_AT_LOAD=""
  if [ "$(team_path_state "$_wf_main_cfg")" != file ]; then TEAM_MAIN_REAL_AT_LOAD=""; fi

  # M50：锁定入口已经在 team_identity_resolve 里证明过「cwd 在 git 工作树里」（那一次的
  # rev-parse 就是这次检查要的答案），同一进程不再重问。非锁定路径（测试夹具直接 source）保持原检查。
  if [ "${TEAM_IDENTITY_LOCKED:-0}" != "1" ]; then
    team_is_git_repo || team_die "当前目录不在 git 仓库内（teamsmith 需要 git 来做 worktree 隔离）"
  fi
  if [ "${TEAM_IDENTITY_LOCKED:-0}" = "1" ]; then
    # 身份=目录推导（配置只能给出项目名/会话名这类**项目自己的**值）
    TEAM_ROOT="$TEAM_IDENTITY_ROOT"
    TEAM_MAIN_ROOT="$TEAM_IDENTITY_MAIN_ROOT"
  else
    TEAM_ROOT="${TEAM_ROOT:-$(team_worktree_top)}"
    TEAM_MAIN_ROOT="${TEAM_MAIN_ROOT:-$(team_main_root)}"
  fi

  TEAM_PROJECT="${TEAM_PROJECT:-$(basename "$TEAM_MAIN_ROOT")}"
  _team_session_preset="${TEAM_SESSION:-}"
  TEAM_SESSION="${TEAM_SESSION:-$TEAM_PROJECT}"
  TEAM_SESSION_FROM="${TEAM_SESSION_FROM:-$([ -n "$_team_session_preset" ] && echo explicit || echo default)}"
  TEAM_PM_WINDOW="${TEAM_PM_WINDOW:-pm}"
  TEAM_DOCS_DIR="${TEAM_DOCS_DIR:-docs/team}"
  TEAM_WORKTREES_DIR="${TEAM_WORKTREES_DIR:-.worktrees}"
  TEAM_AGENT_BRANCH_PREFIX="${TEAM_AGENT_BRANCH_PREFIX:-agent}"
  TEAM_TASK_BRANCH_PREFIX="${TEAM_TASK_BRANCH_PREFIX:-task}"
  # 分支模型：task（默认，一任务一分支，复验/合并/回滚的单位都是任务）| agent（一 agent 一长期分支）
  TEAM_BRANCH_MODE="${TEAM_BRANCH_MODE:-task}"
  TEAM_TASK_BRANCH_RESET="${TEAM_TASK_BRANCH_RESET:-1}"     # close 后把 agent worktree 切回保护分支（task 模式）
  TEAM_PROTECTED_BRANCH="${TEAM_PROTECTED_BRANCH:-main}"
  TEAM_REMOTE="${TEAM_REMOTE:-origin}"
  TEAM_VCS="${TEAM_VCS:-local}"
  # 项目自己的 forge 命令模板（可选）。占位符：{branch} {base} {title} {pr} {body} {remote}
  # 例（Gitea）：TEAM_PR_CMD="tea pr create --base {base} --head {branch} --title {title}"
  TEAM_PR_CMD="${TEAM_PR_CMD:-}"
  TEAM_MERGE_PR_CMD="${TEAM_MERGE_PR_CMD:-}"
  # 项目自己的 forge 命令模板（可选）。占位符：{branch} {base} {title} {pr} {body} {remote}
  # 例（Gitea）：TEAM_PR_CMD="tea pr create --base {base} --head {branch} --title {title}"
  TEAM_PR_CMD="${TEAM_PR_CMD:-}"
  TEAM_MERGE_PR_CMD="${TEAM_MERGE_PR_CMD:-}"
  TEAM_TOKEN_FILE="${TEAM_TOKEN_FILE:-.gh-pat}"
  TEAM_GITLAB_HOST="${TEAM_GITLAB_HOST:-}"
  TEAM_GITLAB_PROJECT="${TEAM_GITLAB_PROJECT:-}"
  TEAM_GITLAB_TOKEN_FILE="${TEAM_GITLAB_TOKEN_FILE:-$HOME/.gitlab-pa-token}"
  TEAM_GATES="${TEAM_GATES:-}"
  TEAM_PI_BIN="${TEAM_PI_BIN:-pi}"
  TEAM_MEMINFO_FILE="${TEAM_MEMINFO_FILE:-}"
  TEAM_INSTALL_CMD="${TEAM_INSTALL_CMD:-}"
  TEAM_TASK_MODELS="${TEAM_TASK_MODELS:-}"
  # PM policy is independent and required; loader remains reachable for repairs.
  TEAM_PM_MODEL="${TEAM_PM_MODEL:-}"
  TEAM_PM_SESSION_ID="${TEAM_PM_SESSION_ID:-}" # 空 = 用 pi -c 延续本目录上一个会话（保住历史）
  TEAM_PM_EXTRA_PI_ARGS="${TEAM_PM_EXTRA_PI_ARGS:-}"
  # 模型并发上限：支持通配（如 openai-codex/*=1）。默认给低额度订阅留出安全边界。
  TEAM_MODEL_LIMITS="${TEAM_MODEL_LIMITS:-kimi-coding/k3=2 openai-codex/*=1}"
  # 容量硬线（zram 页存在 RAM 里，不能当并发额度；所以「磁盘 swap 空闲」单独算）
  TEAM_MIN_FREE_SWAP_MB="${TEAM_MIN_FREE_SWAP_MB:-1024}"    # 磁盘 swap 空闲底线（不含 zram）
  TEAM_MIN_AVAIL_MB="${TEAM_MIN_AVAIL_MB:-1024}"            # MemAvailable 底线（CEP 用的 4096）
  TEAM_ZRAM_WARN_PCT="${TEAM_ZRAM_WARN_PCT:-85}"            # zram 占用超过该百分比只警告
  TEAM_MIN_TOTAL_MB="${TEAM_MIN_TOTAL_MB:-512}"            # RAM+swap 的绝对底线
  TEAM_WARN_AVAIL_MB="${TEAM_WARN_AVAIL_MB:-2048}"         # RAM 低于此值：只警告（允许卡顿）
  TEAM_AGENT_MEM_MB="${TEAM_AGENT_MEM_MB:-6144}"           # 单个 agent 的经验占用（估算用）
  # 新项目推荐 Magic Context；已选配置缺键或留空仍按旧规则严格检查。入口覆盖已在上方恢复。
  if [ -n "$TEAM_CONFIG" ]; then
    TEAM_REQUIRE_MAGIC_CONTEXT="${TEAM_REQUIRE_MAGIC_CONTEXT:-1}"
  else
    TEAM_REQUIRE_MAGIC_CONTEXT="${TEAM_REQUIRE_MAGIC_CONTEXT:-0}"
  fi
  TEAM_PI_SETTINGS_FILE="${TEAM_PI_SETTINGS_FILE:-$HOME/.pi/agent/settings.json}"
  # M4.3：会话规模守卫（复用大会话 + 小窗口模型 = 必然 wedge；现场见 DECISIONS D9 事件 A）
  TEAM_PI_AGENT_DIR="${TEAM_PI_AGENT_DIR:-$(dirname "$TEAM_PI_SETTINGS_FILE")}"  # Pi 的 agent 目录（sessions/ 与模型目录都在它下面）
  TEAM_MODEL_WINDOWS="${TEAM_MODEL_WINDOWS:-}"                    # "provider/model=272000 …" 显式覆盖窗口（Pi 目录解析不到时用）
  TEAM_SESSION_WARN_TOKENS="${TEAM_SESSION_WARN_TOKENS:-200000}"  # 窗口解析不到时的保守阈值（tokens）
  TEAM_DISPATCH_VERIFY_SEC="${TEAM_DISPATCH_VERIFY_SEC:-8}"       # 派单后等「启动证据」的秒数（M4.3 B）
  TEAM_DISPATCH_ALIVE_SEC="${TEAM_DISPATCH_ALIVE_SEC:-1}"         # 拿到启动证据后再确认「进程还在」的秒数（只对内置 Pi；0=跳过）
  TEAM_SQUASH_LOOKBACK="${TEAM_SQUASH_LOOKBACK:-200}"             # 判定「squash 已合并」时回看保护分支的提交数
  # 规格管理（依赖）：OpenSpec 负责“为什么改/改成什么”，teamsmith 不再长第二套 spec 体系。
  # 两个键分别管「CLI 能不能解析」与「项目里的 spec 根目录存不存在」。
  # Exported environment overrides were already restored by _env_pairs above; fill default only when unset/empty.
  TEAM_REQUIRE_OPENSPEC="${TEAM_REQUIRE_OPENSPEC:-$([ "$TEAM_SPEC_WORKFLOW" = brief ] && printf 0 || printf 1)}"
  TEAM_OPENSPEC_BIN="${TEAM_OPENSPEC_BIN:-openspec}"
  TEAM_SPEC_DIR="${TEAM_SPEC_DIR:-openspec}"
  # 巡检（pulse；D22 改名，别名期到 v2.0.0）：有效值 = TEAM_PULSE_<NAME> ＞ TEAM_WATCH_<NAME> ＞ 默认。
  # TEAM_PULSE_LEGACY_USED 必须在填默认之前抓（抓到的是 env/配置文件的原始值）；status/doctor 靠它点名旧变量。
  TEAM_PULSE_LEGACY_USED="$(team_pulse_legacy_vars)"
  TEAM_PULSE_INTERVAL="$(team_pulse_var INTERVAL 900)"         # 巡检周期（秒）
  TEAM_PULSE_NUDGE_GAP="$(team_pulse_var NUDGE_GAP 900)"       # Minimum retry interval after a proven refusal before handoff (seconds).
  TEAM_PULSE_MAX_RESTARTS="$(team_pulse_var MAX_RESTARTS 5)"   # PM 每小时最多自动拉起次数（防崩溃循环）
  TEAM_PULSE_REBUILD_TMUX="$(team_pulse_var REBUILD_TMUX 0)"   # 0=不管 tmux（session/窗口没了只告警）；1=允许重建 PM 窗口
  TEAM_PULSE_WINDOW="$(team_pulse_var WINDOW pulse)"           # tmux 后端的窗口名（旧窗口名 watchdog 的迁移见 team_pulse_legacy_window）
  TEAM_REVIEW_TIMEOUT="${TEAM_REVIEW_TIMEOUT:-1800}"       # team review 跑门禁的硬超时（秒）
  TEAM_MONITOR_REFRESH="${TEAM_MONITOR_REFRESH:-3}"        # 控制台的数据刷新节拍（秒；B3 起默认 5→3，见 openspec panel 能力）
  TEAM_MONITOR_EVENTS="${TEAM_MONITOR_EVENTS:-4}"          # 活动列里每个 agent 显示最近几条事件
  # 活动列默认**打开**（v1.38.0 的契约变更，见 openspec panel 能力）：新布局给了它专门一列，
  # 默认关等于留一列空白。仍然只覆盖本 session 在跑的窗口，仍然是有界尾窗（64KiB）。
  # 回到旧布局：TEAM_MONITOR_ACTIVITY=0（或 `team monitor --no-activity`）。
  TEAM_MONITOR_ACTIVITY="${TEAM_MONITOR_ACTIVITY:-1}"
  TEAM_MONITOR_UI="${TEAM_MONITOR_UI:-auto}"              # auto（TTY 才走 TUI）| tui（强制）| text（纯文本）
  # JS 运行时（必需依赖，D19）：面板是提交进仓库的 Ink bundle，需要 node/bun/tsx 之一跑它。
  # TEAM_JS_BIN（绝对路径）优先，其次 PATH 上的 node → bun → tsx（解析只在 team_js_check 一处）。
  # TEAM_REQUIRE_JS=0 只把 doctor 那一行降级成警告；面板本身仍然要运行时（空面板 = 假绿）。
  TEAM_JS_BIN="${TEAM_JS_BIN:-}"
  TEAM_REQUIRE_JS="${TEAM_REQUIRE_JS:-1}"
  # 看板里的 todo/wip 算不算“要叫醒 PM 的活”：默认不算（backlog 长期存在，不该每 15 分钟敲一次）；
  # blocked / 未读通知 / 待复验 / 停了的 agent 仍然算。想连 backlog 一起提醒就设 1。
  TEAM_PULSE_PENDING_BOARD="$(team_pulse_var PENDING_BOARD 0)"
  # 边界守卫：只允许往本团队 session 里的窗口打字。
  # 跨项目讨论走 `team meeting`（文件为真相 + 可选敲门），不允许直接给别的 PM 发消息。
  TEAM_GUARD_FOREIGN_TARGET="${TEAM_GUARD_FOREIGN_TARGET:-1}"
  # 跨项目会议：共享区、TTL、每边上限、是否允许敲门
  TEAM_MEETINGS_DIR="${TEAM_MEETINGS_DIR:-$HOME/.pi/team/meetings}"
  TEAM_MEETING_TTL_HOURS="${TEAM_MEETING_TTL_HOURS:-72}"
  TEAM_MEETING_MAX_TURNS="${TEAM_MEETING_MAX_TURNS:-20}"
  TEAM_MEETING_KNOCK="${TEAM_MEETING_KNOCK:-0}"
  TEAM_PM_START_WAIT="${TEAM_PM_START_WAIT:-6}"            # 启动 PM 后等它起来的秒数
  TEAM_NOTIFY_TMUX="${TEAM_NOTIFY_TMUX:-1}"
  TEAM_NOTIFY_DEDUP_SEC="${TEAM_NOTIFY_DEDUP_SEC:-20}"
  TEAM_NOTIFY_LOG="${TEAM_NOTIFY_LOG:-/tmp/teamsmith-notify.log}"
  # 明细文件（state/notify.log）的事件上界：越界轮转到 state/notify.log.1（只留一代）。
  TEAM_NOTIFY_DETAIL_MAX="${TEAM_NOTIFY_DETAIL_MAX:-2048}"
  TEAM_INBOX_IN_MAIN="${TEAM_INBOX_IN_MAIN:-1}"
  TEAM_CONFIRM_WRITES="${TEAM_CONFIRM_WRITES:-1}"
  TEAM_AGENTS="${TEAM_AGENTS:-}"
  TEAM_EXTRA_PI_ARGS="${TEAM_EXTRA_PI_ARGS:-}"
  # ---- agent adapter（任意 TUI agent）：空值 = 内置 Pi 行为（历史默认，逐字节不变） ----
  # TEAM_AGENT_CMD       ：启动 agent CLI 的命令模板（占位符见 references/agent-adapters.md）
  # TEAM_AGENT_NOTIFY_CMD：非 Pi agent 在回合结束时通知 PM 的命令模板（{summary} 等占位符）
  # TEAM_AGENT_LOG_GLOB  ：可选的日志/会话文件通配（monitor --activity 用；{agent} = agent 名）
  # TEAM_AGENT_BIN       ：可选的可执行文件（doctor/dispatch 的就绪与存在性检查）；空 = 从上面推断
  TEAM_AGENT_CMD="${TEAM_AGENT_CMD:-}"
  TEAM_AGENT_NOTIFY_CMD="${TEAM_AGENT_NOTIFY_CMD:-}"
  TEAM_AGENT_LOG_GLOB="${TEAM_AGENT_LOG_GLOB:-}"
  TEAM_AGENT_BIN="${TEAM_AGENT_BIN:-}"
  # ---- PM adapter（PM 也能跑在任意 TUI agent 上）：空值 = 内置 Pi 行为（历史默认，逐字节不变） ----
  # TEAM_PM_CMD        ：启动 PM 的命令模板（占位符见 references/agent-adapters.md 的 PM side）
  # TEAM_PM_BIN        ：PM 的可执行文件（存在性检查 + 存活身份判定）；空 = 从 TEAM_PM_CMD 首词推断，再退回 TEAM_PI_BIN
  # TEAM_PM_RESUME_ARGS：延续 PM 上一会话的参数（模板里用 {resume_args} 取）。Pi 路径下空值 = 沿用历史的
  #                      -c / --session-id；自定义 CLI 下空值 = **不延续历史**（pulse/up 会明说）
  TEAM_PM_CMD="${TEAM_PM_CMD:-}"
  TEAM_PM_BIN="${TEAM_PM_BIN:-}"
  TEAM_PM_RESUME_ARGS="${TEAM_PM_RESUME_ARGS:-}"

  TEAM_DOCS_ABS="$TEAM_MAIN_ROOT/$TEAM_DOCS_DIR"
  # TEAM_STATE_DIR 可以被显式指定（夹具把它指到临时目录 → 队列/收件箱一点都不写进真仓库；
  # delivery-guard 的 spec 场景「TEAM_STATE_DIR moves the queue」就是这一条）
  TEAM_STATE_DIR="${TEAM_STATE_DIR:-$TEAM_MAIN_ROOT/.pi/team/state}"
  # P420 · state 目录也是「调用者身份」（与上面的身份四件套同一族）：继承来的 TEAM_STATE_DIR 指向
  # **别的项目**的 `.pi/team/state` 时不许采用 —— 否则派单会按别人的席位记录判守卫（实测：PM 窗口里跑
  # 门禁，沙盒派单读到了真实项目的 state/dev.env），还会把派单提示词与 assignment 写进那个项目。
  # 临时/替代目录形状照旧生效（夹具靠它）。唯一的例外是 reload：它整条命令就是在写这个目录，
  # 判据更硬（拒绝并点名两个目录，见 team_cmd_reload）—— 所以这里不替它做决定。
  # state-authority 自己也在例外名单里：它的定位函数要看到**原始**的 state 根才能拒绝外来项目
  # （P406 的「inside another project's .pi/team」断言）；先在这里替换掉，它就只能看到替换后的值。
  # Only rewrite an **inherited** value. A caller that explicitly set TEAM_STATE_DIR for this invocation
  # (the authority fixture, a deliberate alternative root) is not inheritance: the authority must see it
  # verbatim so it can refuse a foreign root instead of silently landing on the project's own one.
  # An explicit per-invocation value that names another project is still rejected by the authority's own
  # locator, so the shell boundary does not need to rewrite it.
  _sa_inherited=0
  if [ "${TEAM_STATE_DIR_EXPLICIT:-0}" != 1 ] && [ "${TEAM_STATE_DIR:-}" = "${TEAM_IDENTITY_INHERIT_STATE_DIR:-__unset__}" ] && [ -n "${TEAM_STATE_DIR:-}" ]; then _sa_inherited=1; fi
  if [ "${CMD:-}" != reload ] && [ "$_sa_inherited" = 1 ] && team_state_dir_foreign; then
    team_warn "TEAM_STATE_DIR=$TEAM_STATE_DIR 是别的项目的 state 目录（本项目是 $TEAM_MAIN_ROOT/.pi/team/state）：继承值被忽略，本命令按本项目执行"
    team_dim "  清掉继承变量：env -u TEAM_STATE_DIR …（或 cd 到那个项目再执行）" >&2
    TEAM_STATE_DIR="$TEAM_MAIN_ROOT/.pi/team/state"
  fi
  TEAM_CLI="${TEAM_CLI:-team}"
  # 首次加载末尾按实际集合差捕获本次派生的 TEAM_* 变量名（不含入口覆盖、身份锁、启动标记、只读常量与模块常量）。
  # 启动标记按本次实际加载结果生成为非导出 shell 变量（不 export 给普通子进程，仅窗口前缀显式导出到同项目窗口）。
  if [ -n "$_in_lc_main" ] && [ -n "${_in_lc_sess:-}" ] \
     && [ "$(realpath -e -- "$_in_lc_main" 2>/dev/null)" = "$(realpath -e -- "$_wf_mr" 2>/dev/null)" ] \
     && [ "${TEAM_SESSION:-}" != "$_in_lc_sess" ]; then
    team_err "启动窗口交付的配置会话值在加载后改变（拒绝使用）：${_in_lc_sess} ≠ ${TEAM_SESSION:-空}"
    return 1
  fi
  unset TEAM_LAUNCH_CFG_MAIN TEAM_LAUNCH_CFG_FILE TEAM_LAUNCH_CFG_REAL TEAM_LAUNCH_CFG_SESSION TEAM_LAUNCH_CFG_DOCS TEAM_LAUNCH_CFG_PM
  if [ -n "${TEAM_CONFIG:-}" ] && [ -n "${TEAM_WF_SEL_REAL:-}" ]; then
    TEAM_LAUNCH_CFG_MAIN="$_wf_mr"
    TEAM_LAUNCH_CFG_FILE="$TEAM_CONFIG"
    TEAM_LAUNCH_CFG_REAL="$TEAM_WF_SEL_REAL"
    TEAM_LAUNCH_CFG_SESSION="${TEAM_SESSION:-}"
    TEAM_LAUNCH_CFG_DOCS="${TEAM_DOCS_DIR:-}"
    TEAM_LAUNCH_CFG_PM="${TEAM_PM_WINDOW:-}"
  fi
}

team_docs_abs() { printf '%s\n' "$TEAM_DOCS_ABS"; }
team_inbox_dir() { printf '%s\n' "$TEAM_DOCS_ABS/inbox"; }

# 收件人 = 名册 agent + inbox/ 里真实存在的 *.md 文件名。
# 为什么：收件箱是 durable 通道，文件名就是真相 —— PM 自己的收件箱（team notify pm，
# references/agent-adapters.md 推荐的那条通道）和打错名字的收件箱都写了一行，
# 但以前只有名册里的名字会被统计/展示，于是“无待办”把 PM 的未读通知吞掉（M6.3 F26/F18）。
# 顺序：名册在前（旧输出稳定），随后是文件里多出来的名字；去重。
team_inbox_recipients() {
  local dir; dir="$(team_inbox_dir)"
  { team_agents
    if [ -d "$dir" ]; then
      local f
      for f in "$dir"/*.md; do
        [ -f "$f" ] || continue
        basename "$f" .md
      done
    fi
  } | awk 'NF && !seen[$0]++'
}

# 找报告：主工作树 → 各 agent worktree → 复验 worktree（报告提交在 agent 分支上，
# 合并前不会出现在主工作树，所以不能只看主工作树）
team_find_report() { # <ID> → 路径（无则返回 1）
  local id="$1" f a wt
  for f in "$TEAM_DOCS_ABS/reports/$id-"*.md; do [ -f "$f" ] && { printf '%s\n' "$f"; return 0; }; done
  for a in $(team_agents); do
    wt="$(team_agent_worktree "$a")"; [ -d "$wt" ] || continue
    for f in "$wt/$TEAM_DOCS_DIR/reports/$id-"*.md; do [ -f "$f" ] && { printf '%s\n' "$f"; return 0; }; done
  done
  for f in "$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR/review-$id/$TEAM_DOCS_DIR/reports/$id-"*.md; do
    [ -f "$f" ] && { printf '%s\n' "$f"; return 0; }
  done
  return 1
}
team_agent_worktree() { printf '%s\n' "$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR/$1"; }
team_agent_branch() { printf '%s\n' "$TEAM_AGENT_BRANCH_PREFIX/$1"; }

team_branch_slug() { # <文本> → 分支名用的 slug（非 ASCII 直接退化为空）
  printf '%s' "$1" | tr 'A-Z' 'a-z' | sed -e 's/[^a-z0-9]\+/-/g' -e 's/^-\+//' -e 's/-\+$//' | cut -c1-28
}

team_task_branch_for_id() { # <ID> [title] → task/<ID>-<slug>
  local id="$1" title="${2:-}" slug
  [ -n "$title" ] || title="$(team_task_title "$id" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  slug="$(team_branch_slug "$title")"
  [ -n "$slug" ] || slug="$(team_branch_slug "$id")"
  printf '%s/%s-%s\n' "$TEAM_TASK_BRANCH_PREFIX" "$id" "${slug:-task}"
}

team_branch_mode_is_task() { [ "${TEAM_BRANCH_MODE:-task}" = "task" ]; }

team_branch_for_agent() { # <agent> <ID> → 该 agent 在这个任务上应该用的分支名
  if team_branch_mode_is_task; then team_task_branch_for_id "$2"
  else team_agent_branch "$1"; fi
}

# 输出一份「可直接写进派单提示词」的路径清单（agent_adapter = 当前生效的 agent 适配器）
team_paths_json() {
  team_workflow_version_recheck || return 1
  printf '{ "project": "%s", "main_root": "%s", "worktree": "%s", "docs": "%s", "worktrees": "%s", "session": "%s", "pm_window": "%s", "agent_adapter": "%s", "agent_bin": "%s", "openspec_bin": "%s", "spec_dir": "%s", "require_magic_context": "%s", "require_openspec": "%s", "spec_workflow": "%s", "workflow_source": "%s", "config": "%s", "pulse_window": "%s", "pulse_interval": "%s", "js_runner": "%s", "require_js": "%s", "flock_runner": "%s" }\n' \
    "$(team_json_escape "$TEAM_PROJECT")" "$(team_json_escape "$TEAM_MAIN_ROOT")" "$(team_json_escape "$TEAM_ROOT")" \
    "$(team_json_escape "$TEAM_DOCS_ABS")" "$(team_json_escape "$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR")" \
    "$(team_json_escape "$TEAM_SESSION")" "$(team_json_escape "$TEAM_PM_WINDOW")" \
    "$(team_json_escape "$(team_agent_adapter_label)")" "$(team_json_escape "$(team_agent_bin_path)")" \
    "$(team_json_escape "$(team_openspec_bin_path)")" "$(team_json_escape "$(team_spec_dir_abs)")" \
    "$(team_json_escape "$TEAM_REQUIRE_MAGIC_CONTEXT")" "$(team_json_escape "$TEAM_REQUIRE_OPENSPEC")" \
    "$(team_json_escape "${TEAM_SPEC_WORKFLOW:-openspec}")" "$(team_json_escape "${TEAM_WORKFLOW_SOURCE:-legacy}")" "$(team_json_escape "${TEAM_CONFIG:-}")" \
    "$(team_json_escape "$(team_pulse_window)")" "$(team_json_escape "$TEAM_PULSE_INTERVAL")" \
    "$(team_json_escape "$(team_js_runner)")" "$(team_json_escape "$TEAM_REQUIRE_JS")" \
    "$(team_json_escape "$(team_flock_runner)")"
}

# ---------------------------------------------------------------- JS 运行时（必需依赖，D19）
# 面板（`scripts/panel/panel.js` 的 Ink bundle）要 node/bun/tsx 之一；解析规则只有这一处：
#   TEAM_JS_BIN（绝对路径）＞ PATH 上的 node ＞ bun ＞ tsx
# doctor / `team paths` / `team monitor` / `team pulse up` 都读 team_js_check，不各自拼兜底。
# 返回**绝对路径**（不只名字）：窗口/子进程的 PATH 可能比交互 shell 窄（M8.1 的实测教训）。
TEAM_JS_MIN_NODE_MAJOR=20
TEAM_JS_MIN_BUN_MINOR="1.3"

team_js_runner() { # → 解析出的运行时绝对路径；解析不到（含 TEAM_JS_BIN 不可用）→ 空
  local p
  if [ -n "${TEAM_JS_BIN:-}" ]; then
    [ -x "$TEAM_JS_BIN" ] && printf '%s\n' "$TEAM_JS_BIN"
    return 0
  fi
  for p in node bun tsx; do
    if p="$(command -v "$p")" && [ -n "$p" ]; then printf '%s\n' "$p"; return 0; fi
  done
  return 0
}

# flock 的解析只有 state-authority.mjs 一份：paths、doctor 与实际事务都读它。
# 输出 <ok|missing|unusable|unavailable>\t<路径>\t<说明>；unavailable 表示连解析助手都跑不了。
team_flock_check() {
  local runner out
  runner="$(team_js_runner)"
  if [ -z "$runner" ]; then printf 'unavailable\t\t缺 JS 运行时，无法调用共享 flock 解析器\n'; return 0; fi
  out="$("$runner" "${TEAM_SKILL_DIR:-$(team_skill_dir)}/scripts/state-authority.mjs" --flock-check 2>/dev/null)"
  if [ -n "$out" ]; then printf '%s\n' "$out"; else printf 'unavailable\t\t共享 flock 解析器执行失败\n'; fi
}
team_flock_runner() {
  local st path detail
  IFS=$'\t' read -r st path detail <<< "$(team_flock_check)"
  [ "$st" = "ok" ] && printf '%s\n' "$path"
  return 0
}

team_js_version() { # <可执行路径> → 版本字符串（v24.19.0 / 1.3.14）；判不出 → 空
  local v
  v="$("$1" --version 2>/dev/null | head -1 | tr -d '[:space:]' || true)"   # 留：本机可能没这项能力，按回退走
  case "$v" in ''|*[!0-9A-Za-z.+-]*) v="" ;; esac
  printf '%s\n' "$v"
}

# → "<status>\t<路径>\t<版本>\t<说明>"；status: ok | missing | bad | old | unknown
#   ok      = 解析到且满足最低版本
#   missing = node/bun/tsx 都不在，TEAM_JS_BIN 也没指向什么
#   bad     = TEAM_JS_BIN 指的东西不存在/不可执行（点名那个路径，不当成「没装」）
#   old     = 版本低于 bundle 声明的底线（node 20 / bun 1.3）
#   unknown = 找到了但 --version 读不出/判不出（警告，不冒充失败）
team_js_check() {
  local path ver base maj min
  if [ -n "${TEAM_JS_BIN:-}" ]; then
    if [ ! -e "$TEAM_JS_BIN" ]; then printf 'bad\t%s\t\t不存在\n' "$TEAM_JS_BIN"; return 0; fi
    if [ ! -x "$TEAM_JS_BIN" ]; then printf 'bad\t%s\t\t不可执行\n' "$TEAM_JS_BIN"; return 0; fi
    path="$TEAM_JS_BIN"
  else
    path="$(team_js_runner)"
    [ -n "$path" ] || { printf 'missing\t\t\t\n'; return 0; }
  fi
  ver="$(team_js_version "$path")"
  [ -n "$ver" ] || { printf 'unknown\t%s\t\t--version 读不到\n' "$path"; return 0; }
  base="$(basename "$path")"
  case "$base" in
    *bun*)
      IFS=. read -r maj min _ <<< "${ver#v}"
      case "${maj:-}" in ''|*[!0-9]*) printf 'unknown\t%s\t%s\t版本判不出\n' "$path" "$ver"; return 0 ;; esac
      if [ "$maj" -gt 1 ] || { [ "$maj" -eq 1 ] && [ "${min:-0}" -ge 3 ]; }; then
        printf 'ok\t%s\t%s\t\n' "$path" "$ver"
      else
        printf 'old\t%s\t%s\t需要 bun ≥ %s\n' "$path" "$ver" "$TEAM_JS_MIN_BUN_MINOR"
      fi ;;
    *)
      maj="${ver#v}"; maj="${maj%%.*}"
      case "$maj" in ''|*[!0-9]*) printf 'unknown\t%s\t%s\t版本判不出\n' "$path" "$ver"; return 0 ;; esac
      if [ "$maj" -ge "$TEAM_JS_MIN_NODE_MAJOR" ]; then printf 'ok\t%s\t%s\t\n' "$path" "$ver"
      else printf 'old\t%s\t%s\t需要 node ≥ %s\n' "$path" "$ver" "$TEAM_JS_MIN_NODE_MAJOR"; fi ;;
  esac
}

# 面板/巡检真的需要运行时：解析不到/不可用就一行说清修法。
# 注意 TEAM_REQUIRE_JS=0 **不**影响这里（那只降级 doctor 的一行）：空面板报成功才是假绿。
team_require_js_runtime() { # <用途>
  local what="${1:-panel}" st path ver detail
  IFS=$'\t' read -r st path ver detail <<< "$(team_js_check)"
  case "$st" in
    ok) return 0 ;;
    missing) team_die "$what: 缺少 JS 运行时（node/bun/tsx 都解析不到）——装 node ≥ ${TEAM_JS_MIN_NODE_MAJOR} 或 bun ≥ ${TEAM_JS_MIN_BUN_MINOR}，或设 TEAM_JS_BIN 指向绝对路径" ;;
    bad)     team_die "$what: TEAM_JS_BIN 不可用（$path：$detail）——修好它，或改指向可执行的 node/bun" ;;
    old)     team_die "$what: JS 运行时版本过低（$path $ver：$detail）——升级 node 或 bun" ;;
    *)       team_die "$what: JS 运行时无法确认（$path ${ver:+$ver }$detail）——检查它能不能跑 --version" ;;
  esac
}

team_js_runner_text() { # → doctor/日志用的一行："<路径> (<版本>)"；没有 → 空
  local st path ver _detail
  IFS=$'\t' read -r st path ver _detail <<< "$(team_js_check)"
  case "$st" in
    ok) printf '%s (%s)\n' "$path" "$ver" ;;
    *)  printf '\n' ;;
  esac
}

# ---------------------------------------------------------------- inotify 余量（M53）
# 唤醒通道的额度是一个**用户级**资源：宿主的 inotify 配额被占满时 `fs.watch` 直接 ENOSPC，
# 会话只剩轮询兜底（watch-degradation 的降级状态）。doctor 要能提前看见这件事，并且给修法。

# `/proc/sys/fs/inotify/max_user_watches`；读不到/非法 → unknown。
team_inotify_max_watches() {
  local v
  v="$(cat /proc/sys/fs/inotify/max_user_watches 2>/dev/null || true)"   # 留：本机可能没这项能力，按回退走
  case "$v" in ''|*[!0-9]*) printf 'unknown\n' ;; *) printf '%s\n' "$v" ;; esac
}

# 当前用户的 inotify watch 占用：只在**可证明完整**时给数字，否则 unknown。
# 完整性前提：我们不在嵌套的 PID 命名空间里（/proc/self/status 的 NSpid 只有一个值）—— 容器里
# /proc 只是局部视图（本机实测容器内只看得见 16 个 watch，而宿主已占 65312），把局部计数当总量
# 就是假绿。同 UID 进程的 fd/fdinfo 有一个读不到 → 同样 unknown，绝不报部分量。
team_inotify_used_watches() {
  local nspid uid pid fd link n total=0
  nspid="$(LC_ALL=C awk '/^NSpid:/{print NF-1; exit}' /proc/self/status 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  [ "${nspid:-}" = "1" ] || { printf 'unknown\n'; return 0; }
  uid="$(id -u 2>/dev/null || true)"   # 留：本机可能没这项能力，按回退走
  case "$uid" in ''|*[!0-9]*) printf 'unknown\n'; return 0 ;; esac
  for pid in /proc/[0-9]*; do
    [ -d "$pid" ] || continue
    [ "$(stat -c %u "$pid" 2>/dev/null || true)" = "$uid" ] || continue   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    [ -r "$pid/fd" ] || { printf 'unknown\n'; return 0; }
    for fd in "$pid"/fd/*; do
      link="$(readlink "$fd" 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
      [ "$link" = "anon_inode:inotify" ] || continue
      [ -r "$pid/fdinfo/${fd##*/}" ] || { printf 'unknown\n'; return 0; }
      n="$(LC_ALL=C awk '/^inotify wd:/{print $2}' "$pid/fdinfo/${fd##*/}" 2>/dev/null | LC_ALL=C sort -u | wc -l)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
      total=$((total + n))
    done
  done
  printf '%s\n' "$total"
}

# 一次性注册探针：用项目已解析的运行时在私有临时目录上注册一个 watch 再删掉。
# 判据是「这个用户此刻能不能注册」（不是「计数大不大」——计数在容器里可能是局部视图）。
# 输出：ok | errno=<E> | unavailable（解析不到运行时 / 探针起不来）。TEAM_INOTIFY_PROBE_TIMEOUT 秒。
team_inotify_probe() {
  local runner script out ns root probe_base
  runner="$(team_js_runner)"
  [ -n "$runner" ] || { printf 'unavailable\n'; return 0; }
  ns="$(team_project_ns)"
  # P287：直接落在解析后临时根上的东西要么点开头要么带 ns（探针脚本与探针目录都是如此）
  # P309：探针目录也跟随**同一个**解析出的根（JS 侧不再自己回落到 os.tmpdir()）
  # P314：这个探针是 **doctor（只读面）** 的一部分 —— 它**不建**默认根（旧实现先调
  # team_tmp_root_prepare，于是跑一次 doctor 就把尚未创建的默认根建出来了，与规格
  # `never created by a read-only surface` 相反）。根还不存在时，探针落在最近的存在祖先上：
  # 与「余量行按祖先判」同一个判据，同一个文件系统，注册能力也相同。
  # P427：落地目录落在祖先上还不够 —— **运行时自己**也看 TMPDIR（Node 的编译缓存、jiti 的转换
  # 缓存、pi 插件日志都写在 `os.tmpdir()` 下），所以跑它一律走 team_readonly_run（关掉那些写入，
  # 不换目录：换目录只是换个被污染的地方）。
  root="$(team_tmp_root)" || root=""
  [ -n "$root" ] || { printf 'unavailable\n'; return 0; }
  probe_base="$root"
  if [ ! -d "$root" ]; then
    probe_base="$(team_tmp_root_stat_path "$root")" || probe_base=""
    [ -n "$probe_base" ] && [ -d "$probe_base" ] || { printf 'unavailable\n'; return 0; }
  fi
  if ! script="$(mktemp "$probe_base/teamsmith-inotify-probe.${ns}.XXXXXX.js")"; then printf 'unavailable\n'; return 0; fi
  [ -n "$script" ] || { printf 'unavailable\n'; return 0; }
  cat > "$script" <<'TEAM_INOTIFY_PROBE_JS' || { rm -f "$script"; printf 'unavailable\n'; return 0; }
const fs = require('fs'), path = require('path')
const root = process.env.TEAM_INOTIFY_ROOT || ''
if (!root) { process.stdout.write('errno=noroot\n'); process.exit(0) }
const dir = fs.mkdtempSync(path.join(root, 'teamsmith-inotify-probe.' + (process.env.TEAM_INOTIFY_NS || 'nosig-00000000') + '-'))
let verdict = 'ok'
try {
  const w = fs.watch(dir, () => {})
  w.close()
} catch (error) {
  verdict = 'errno=' + ((error && error.code) ? error.code : 'unknown')
} finally {
  try { fs.rmSync(dir, { recursive: true, force: true }) } catch {}
}
process.stdout.write(verdict + '\n')
TEAM_INOTIFY_PROBE_JS
  if command -v timeout >/dev/null 2>&1; then
    out="$(TEAM_INOTIFY_ROOT="$probe_base" TEAM_INOTIFY_NS="$ns" team_readonly_run timeout "${TEAM_INOTIFY_PROBE_TIMEOUT:-10}" "$runner" "$script" 2>/dev/null || true)"   # 留：本机可能没这项能力，按回退走
  else
    out="$(TEAM_INOTIFY_ROOT="$probe_base" TEAM_INOTIFY_NS="$ns" team_readonly_run "$runner" "$script" 2>/dev/null || true)"   # 留：本机可能没这项能力，按回退走
  fi
  rm -f "$script"
  case "$out" in
    ok) printf 'ok\n' ;;
    errno=*) printf '%s\n' "$out" ;;
    *) printf 'errno=unknown\n' ;;
  esac
}

# doctor 的 inotify 余量一条：额度 + **可证明**的占用 + 探针结论。制表符分隔 <ok|warn>\t<人话>。
# 警告条件：探针不是 ok，或已知空闲（读不出来就不算数）低于 TEAM_INOTIFY_MIN_FREE（默认 1024，
# 非数字回默认）。占用不可知时用 max 当空闲的**上界**：连上界都低于底线 → 按已知证据警告。
# 这条只是警告：额度是环境事实，不是本项目的缺陷；doctor 的 rc 不能因此变红。
team_inotify_headroom_line() {
  local max used probe minfree free status text remedy
  max="$(team_inotify_max_watches)"
  used="$(team_inotify_used_watches)"
  probe="$(team_inotify_probe)"
  minfree="${TEAM_INOTIFY_MIN_FREE:-1024}"
  case "$minfree" in ''|*[!0-9]*) minfree=1024 ;; esac
  free="unknown"
  if [ "$max" != "unknown" ] && [ "$used" != "unknown" ]; then free=$((max - used)); fi
  remedy="fs.inotify.max_user_watches=524288（宿主 /etc/sysctl.d/；Syncthing 与 VSCode 是常见占用者）"
  status=ok
  [ "$probe" = "ok" ] || status=warn
  if [ "$free" != "unknown" ]; then
    [ "$free" -ge "$minfree" ] || status=warn
  elif [ "$max" != "unknown" ]; then
    [ "$max" -ge "$minfree" ] || status=warn
  fi
  text="inotify 额度 max_user_watches=${max}，已用 ${used}（空闲 ${free}，底线 ${minfree}），注册探针 ${probe}"
  [ "$status" = "ok" ] || text="${text}；修法：抬高 ${remedy}"
  printf '%s\t%s\n' "$status" "$text"
}

# 能直接 import .ts 的运行时（node 需启用类型剥离，否则用 bun/tsx）
team_ts_runner() {
  if team_have_cmd node && node -e 'process.exit(process.features.typescript?0:1)' >/dev/null 2>&1; then
    printf 'node'
  elif team_have_cmd bun; then
    printf 'bun'
  elif team_have_cmd tsx; then
    printf 'tsx'
  fi
}

# ---------------------------------------------------------------- 小工具
team_slug() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]' \
    | sed -e 's/[^a-z0-9]\+/-/g' -e 's/^-//' -e 's/-$//' | cut -c1-48
}

team_hash() { printf '%s' "$1" | cksum | awk '{print $1}'; }

team_require_cmd() {
  command -v "$1" >/dev/null 2>&1 || team_die "缺少命令：$1（$2）"
}

team_have_cmd() { command -v "$1" >/dev/null 2>&1; }

# 把 {KEY} 占位符替换成值（项目自定义 forge 命令模板用；bash 参数展开，不做 sed 替换）
team_tpl_fill() { # <template> KEY=VALUE ...
  local tpl="$1"; shift
  local kv k v
  for kv in "$@"; do
    k="${kv%%=*}"; v="${kv#*=}"
    tpl="${tpl//\{$k\}/$v}"
  done
  printf '%s\n' "$tpl"
}

team_agents() {
  # 名册：TEAM_AGENTS 空格分隔；也兼容换行
  local a
  for a in $(printf '%s' "$TEAM_AGENTS" | tr '\n\t' '  '); do
    [ -n "$a" ] && printf '%s\n' "$a"
  done
}

team_agent_known() {
  local a
  for a in $(team_agents); do [ "$a" = "$1" ] && return 0; done
  return 1
}

team_models_known() {
  team_model_shape_require || return 1
  local tok a
  if team_task_map_violation "${TEAM_TASK_MODELS:-}" >/dev/null; then
    for tok in $TEAM_TASK_MODELS; do printf '%s\n' "${tok#*=}"; done
  fi
  team_config_model_shape_ok "${TEAM_PM_MODEL:-}" && printf '%s\n' "$TEAM_PM_MODEL"
  for a in $(team_agents); do team_assignment_load "$a" && team_identity_delivered model && printf '%s\n' "${TEAM_ASSIGN[model]}"; done
}
team_agent_model() {
  team_assignment_load "$1" || return 0
  printf '%s\n' "${TEAM_ASSIGN[model]}"
}

# M14：模型列的来源标注 —— 名册 state 里的 model 只是「上次用了什么」的展示记录，不参与派单解析
# （解析顺序：--model 显式 ＞ 配置），所以展示必须说清它是哪来的：
#   配置     = 没有记录（展示的就是配置解析），或记录与当前配置解析一致；
#   显式     = 上次派单由 --model 指定（dispatch 记 model_src=explicit）；
#   历史记录 = 旧记录，配置在那之后改了 —— 下次派单会用新配置，不是它。
team_agent_model_src() { # <agent> → 配置 | 显式 | 历史记录
  team_assignment_load "$1" || { printf 'unavailable\n'; return 0; }
  printf '%s/%s\n' "${TEAM_ASSIGN[selected_via]}" "${TEAM_ASSIGN[launch_via]}"
  return 0
}

team_require_agent() {
  team_agent_known "$1" || team_die "未知 agent：$1（名册：$(team_agents | tr '\n' ' ')）"
}

# ---------------------------------------------------------------- Task model policy and committed launch identity (P228)
# 模型值形状的**一处判定**（change: model-id-shape R1）：provider = 第一个 `/` 之前（非空、不含 `:`），
# model = 之后全部（先剥第一个 `:` 起的思考档后缀再判：body 非空、每段非空），整体不含空白。
# 它住在 config 命令模块 `cmd-config.sh`（CLI 的 shape/config 面：model kind、pairlist token、
# set-agent-model、add-agent --model 全走那一份），本文件有 5 个使用点。P241/B2：只加载了基础库的
# 调用方（夹具探针、monitor 的校验器）拿不到命令模块，旧实现在这些路径上报
# `team_config_model_violation: command not found` —— 每个使用点先用这里确保模块已加载：
# 同一份实现（不长第二份），加载后与全量加载逐字节一致。
team_model_shape_require() { # P241/B2：确保模型值形状判定已可用（幂等）
  declare -F team_config_model_violation >/dev/null 2>&1 && return 0
  local _d; _d="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  # shellcheck source=lib/cmd-config.sh
  [ -f "$_d/cmd-config.sh" ] && . "$_d/cmd-config.sh"
  declare -F team_config_model_violation >/dev/null 2>&1 || {
    team_err "模型值形状判定不可用：$_d/cmd-config.sh 缺失或加载失败（装坏的 skill？）"; return 1; }
}

team_category_valid() { [[ "${1:-}" =~ ^[a-z][a-z0-9-]*$ ]]; }

team_task_map_violation() {
  team_model_shape_require || { printf '模型值形状判定不可用（cmd-config.sh 缺失或加载失败）；修法：重装 skill\n'; return 1; }
  local value="${1:-}" tok cat model seen=' '
  case "$value" in ''|*$'\n'*|*$'\r'*|*'#'*) printf 'task map 必须非空、单行、可表示\n'; return 1 ;; esac
  for tok in $value; do
    cat="${tok%%=*}"; model="${tok#*=}"
    if [[ "$tok" != *=* ]] || [[ "$model" == *=* ]] || ! team_category_valid "$cat"; then
      printf 'category token 不合法：%s；接受 category=provider/model\n' "$tok"; return 1
    fi
    case "$seen" in *" $cat "*) printf 'category 重复：%s\n' "$cat"; return 1 ;; esac
    seen="$seen$cat "
    team_config_model_violation "$model" || return 1
  done
  # 唯一非法的映射是**空映射**（上面第一行）以及重复/畸形/不可表示等值规则；类别词汇是项目自己的。
  # 旧实现在这里强制 analysis/verify 两个名字（P228 第六轮 F6）：合同明确写 initial routine/analysis/verify
  # 只是示例、示例映射不关闭引擎词汇（specs/memory-and-deps + dispatch delta），而写者/读侧加载器共用
  # 这个函数，于是「自定义词汇整映射」被拒、config list --json 判 policy.categories=[]（V19 第五轮实测）。
  # 未映射类别用于**新选择**仍由 team_task_policy_model 拒绝；可信恢复不看映射成员（同任务不改身份）。
  return 0
}

team_task_policy_model() {
  local tok
  for tok in ${TEAM_TASK_MODELS:-}; do
    [ "${tok%%=*}" != "$1" ] || { printf '%s\n' "${tok#*=}"; return 0; }
  done
  return 1
}

team_model_policy_issues() {
  # 契约：stdout 每段一个问题（一段可多行：迁移建议按 shell 续行写）。模块缺失本身就是问题 ——
  # 不让「坏装」被守卫读成干净策略。
  team_model_shape_require || { printf 'TEAM_MODEL_SHAPE: 模型值形状判定不可用（cmd-config.sh 缺失或加载失败）；修法：重装 skill\n'; return 0; }
  local key reason file_keys='' env_keys=''
  for key in TEAM_DEFAULT_MODEL TEAM_AGENT_MODELS; do
    if [ -n "${TEAM_CONFIG:-}" ] && team_config_file_key_present "$TEAM_CONFIG" "$key"; then
      file_keys="${file_keys:+$file_keys、}$key"
    fi
    case " ${TEAM_MODEL_RETIRED_ENV:-} " in *" $key "*) env_keys="${env_keys:+$env_keys }$key" ;; esac
  done
  if [ -n "$file_keys" ]; then
    # P261：两条退休键同属一次迁移事务 —— 一条建议，不是每条键一行；命令从**同一张**推导表来（design §3）。
    # 提示块本体由 team_legacy_model_route_lines 渲染 —— init / bootstrap / config 写路径用的是同一个（返修 F1/F2/O1）。
    printf 'migration_required: %s 含退休键 %s；项目模型策略是破坏式升级，这条写路径不是迁移路径；修法（建议·按你现在的配置推导，类别名可以改）：\n' "$TEAM_CONFIG" "$file_keys"
    team_legacy_model_route_lines "$TEAM_CONFIG"
  fi
  for key in $env_keys; do
    printf 'migration_required: 环境退休键 %s；修法：unset %s\n' "$key" "$key"
  done
  # 文件里还带着退休键时，空的新键**是这次迁移的后果，不是另一个问题** —— 同一件事只报一次
  # （P261 实测：旧项目的派单拒绝里会多出一行「TEAM_TASK_MODELS: task map 必须非空」，修法还指向
  # 另一条路线）。迁移块本身已经把该做的说清楚了；迁移之后这两条检查照常生效。
  [ -n "$file_keys" ] && return 0
  if ! reason="$(team_task_map_violation "${TEAM_TASK_MODELS:-}")"; then printf 'TEAM_TASK_MODELS: %s；修法：%s config set TEAM_TASK_MODELS <完整映射> --yes\n' "$reason" "$TEAM_CLI"; fi
  if ! reason="$(team_config_model_violation "${TEAM_PM_MODEL:-}")"; then printf 'TEAM_PM_MODEL: %s；修法：%s config set TEAM_PM_MODEL <独立模型> --yes\n' "$reason" "$TEAM_CLI"; fi
}
# P261 · 拒绝建议与自动迁移**共用**一张推导表（cmd-config.sh 的 team_config_migration_plan）：
# 成功 → TEAM_MIGRATION_MAP / PM / NOTES 就绪；失败 → TEAM_MIGRATION_ADVICE_WHY 点名障碍（绝不打印可能错的命令）。
# 路径可给（init 用的是它自己解析出来的契约路径），默认 $TEAM_CONFIG。
team_model_migration_advice() { # [<cfg 路径>]
  team_model_shape_require || { TEAM_MIGRATION_ADVICE_WHY='模型值形状判定不可用'; return 1; }
  TEAM_MIGRATION_ADVICE_WHY=''
  local f="${1:-${TEAM_CONFIG:-}}"
  if [ -z "$f" ] || [ ! -f "$f" ]; then TEAM_MIGRATION_ADVICE_WHY='配置文件的路径读不到'; return 1; fi
  team_config_migration_plan "$f" || { TEAM_MIGRATION_ADVICE_WHY="${TEAM_MIGRATION_WHY:-推导不出来}"; return 1; }
  [ "$TEAM_MIGRATION_ACTION" = 'apply' ] || { TEAM_MIGRATION_ADVICE_WHY='文件里没有可迁移的退休键'; return 1; }
  return 0
}
# P261（返修 F1/F2/O1）· 旧配置拒绝建议的**唯一**渲染器：一条从推导表来的可粘贴命令 + 两条路线
# （手工事务 / 启动事务）。init / bootstrap / config 写路径 / 派单拒绝共用它 —— 谁都不许再抄第二份文案
# （design §3）。推导失败 → 占位符 + 点名障碍，绝不打印可能错的命令。
team_legacy_model_route_lines() { # [<cfg 路径>]
  local cfg="${1:-${TEAM_CONFIG:-}}"
  if team_model_migration_advice "$cfg"; then
    team_dim "  路线 ① 手工事务（先预览）：$TEAM_CLI config upgrade-models --task-models '$TEAM_MIGRATION_MAP' --pm-model '$TEAM_MIGRATION_PM' --dry-run"
    team_dim "  路线 ② 启动事务（机械形状由它迁移）：$TEAM_CLI up（--print 只预告，--no-migrate 只报告）"
    [ -z "$TEAM_MIGRATION_NOTES" ] || team_dim "  （推导说明：$TEAM_MIGRATION_NOTES）"
  else
    team_dim "  路线 ① 手工事务（先预览）：$TEAM_CLI config upgrade-models --task-models '<category=provider/model …>' --pm-model '<provider/model>' --dry-run"
    team_dim "  （推导不出建议映射：${TEAM_MIGRATION_ADVICE_WHY:-推导不出来}；请手工把退休键的值翻成类别映射 category=provider/model）"
    team_dim "  路线 ② 启动事务（机械形状由它迁移）：$TEAM_CLI up（--print 只预告，--no-migrate 只报告）"
  fi
}
team_model_policy_guard() {
  local issues; issues="$(team_model_policy_issues)"
  [ -z "$issues" ] && return 0
  # P261：派单驱动已经把这个块印在报告最前面（TEAM_MODEL_POLICY_REPORTED=1）——这里仍然拒绝，
  # 但不重复同一段文字（一次拒绝里同一件事只出现一次）。
  [ "${TEAM_MODEL_POLICY_REPORTED:-0}" = 1 ] && return 1
  team_err "$issues"; return 1
}

# Locks are outside project state: preview/refusal never alters project timestamps.
# Fixed order: seat -> admission -> config. PID start time prevents PID-reuse theft.
team_proc_start_identity() { [ -r "/proc/$1/stat" ] && awk '{print $22}' "/proc/$1/stat"; }
team_lock_path() {
  # 配置写锁资源（config:<path>）统一在这里规范化为文件真实目标身份：原路径或符号链接别名落同一把锁；非配置锁原样。
  local res="$1" _lc_res=""
  case "$res" in
    config:*)
      _lc_res="config:$(team_config_lock_canon "${res#config:}")" || return 1
      [ -n "$_lc_res" ] && [ "$_lc_res" != "config:" ] || return 1
      res="$_lc_res" ;;
  esac
  local identity="${TEAM_MAIN_ROOT:-$PWD}|$res" sum
  sum="$(printf '%s' "$identity" | sha256sum | cut -d' ' -f1)" || return 1
  # P309：**锁不跟着临时根搬**（与门禁锁的发布路径同一条纪律，P287）。锁是跨版本串行用的共享状态：
  # 旧版本（`/tmp/…`）与新版本（`/var/tmp/…`）会各取各的锁 = 升级窗口里多出一条静默并发写。
  # 夹具的临时目录是本变更搬的对象；锁的位置是环境里的 TMPDIR（未设则 /tmp），两件事别混。
  printf '%s/teamsmith-lock-%s\n' "${TMPDIR:-/tmp}" "$sum"
}
team_with_lock() ( # <resource> <command> [args...]
  local resource="$1"; shift
  local lock owner start attempt i=0 max="${TEAM_LOCK_WAIT_TICKS:-100}" mine="$BASHPID"
  lock="$(team_lock_path "$resource")" || { team_err "锁路径计算失败：$resource"; return 1; }
  while ! mkdir -m 700 "$lock" 2>/dev/null; do   # 留：锁/记录可能还没写（竞态），调用方按空值处理
    owner=''; start=''; read -r owner start attempt < "$lock/owner" 2>/dev/null || true   # 留：锁/记录可能还没写（竞态），调用方按空值处理
    if [[ "$owner" =~ ^[0-9]+$ ]] && [ -n "$start" ] && { [ ! -d "/proc/$owner" ] || [ "$(team_proc_start_identity "$owner")" != "$start" ]; }; then
      # Preserve stale ownership evidence before reclaiming. Pending launch remains authoritative.
      local stale="$lock.stale.$mine.$RANDOM"
      mv "$lock" "$stale" 2>/dev/null && continue   # 留：锁/记录可能还没写（竞态），调用方按空值处理
    fi
    i=$((i + 1)); [ "$i" -le "$max" ] || { team_err "锁等待失败：$resource owner=${owner:-unknown}（不强抢）"; return 1; }
    sleep 0.1
  done
  printf '%s %s %s\n' "$mine" "$(team_proc_start_identity "$mine")" "${TEAM_LAUNCH_NONCE:-none}" > "$lock/owner"
  trap 'rm -f "$lock/owner"; rmdir "$lock" 2>/dev/null || true' EXIT   # 留：锁/记录可能还没写（竞态），调用方按空值处理
  trap 'exit 130' INT
  trap 'exit 143' TERM
  "$@"
)

# ---------------------------------------------------------------- 项目状态权威（P406 · agent-self-reminder 1.1/1.2）
# 一个状态根、一份版本化快照、一把 flock 事务锁：CLI / Pulse（Bash）与 Pi（Node）共用
# scripts/state-authority.mjs 这一份实现。这里只做身份与入口 —— 锁、原子写、快照校验、错误语义
# 全在助手里。**没有**不持锁的落回路径：缺 flock / 等锁超时 / 快照读不懂都是显式失败。
#
# 身份只认目录：继承的 TEAM_MAIN_ROOT 只有在与当前目录所属项目一致时才接受；不一致 → 拒绝
# （不挑一个状态权威、也不把提醒/Standby 写进另一个项目）。状态根本身由项目自己的定位器钉住：
# 首次使用写 <main>/.pi/team/reminder-locator.json，之后每次比对 —— 改 override 需要显式迁移。
team_authority_main_root() { # → 本项目的物理主工作树（继承值必须与目录一致）
  local inherited="${TEAM_MAIN_ROOT:-}" dir_main main
  dir_main="$(team_main_root)" || dir_main=""   # 留：不在 git 仓库里 = 空答案，下一行具名拒绝
  [ -n "$dir_main" ] || { team_err "state-authority：当前目录不在 git 工作树里，定不出项目主工作树"; return 1; }
  main="${inherited:-$dir_main}"
  if [ -n "$inherited" ] && [ "$(team_identity_norm_dir "$inherited")" != "$(team_identity_norm_dir "$dir_main")" ]; then
    team_err "state-authority：继承的 TEAM_MAIN_ROOT=$inherited 与当前目录所属项目（$dir_main）不一致 —— 不挑一个状态权威；清掉继承值或 cd 到目标项目"
    return 1
  fi
  printf '%s\n' "$main"
}
team_authority_cli() { # <resolve|init|read|allocate> [参数]；助手自己取 flock，这里只解析运行时
  local runner main state
  runner="$(team_js_runner)"
  [ -n "$runner" ] || { team_err "state-authority：缺 JS 运行时（node/bun/tsx 都解析不到）—— 装一个或设 TEAM_JS_BIN 指向绝对路径"; return 1; }
  main="$(team_authority_main_root)" || return 1
  state="${TEAM_STATE_DIR:-}"
  [ -n "$state" ] || { team_err "state-authority：TEAM_STATE_DIR 未解析（先 team_load_config）"; return 1; }
  # The common layer deliberately tolerates a foreign inherited state directory (it is only a warning for
  # dispatch paths), but the authority must never silently adopt it: a fixture pointing at another project's
  # .pi/team/state would otherwise start a second authority over there. The helper's locate() refuses that
  # shape, so make the shell boundary fail closed as well.
  # Unlike the ordinary warning in the common layer, this is a fail-closed refusal: the authority must
  # never silently adopt a foreign root (a fixture pointing at another project's .pi/team/state would
  # otherwise create a second authority there). Compare canonical paths, because a worktree main root
  # may be a symlink target different from the directory that was passed in.
  # Compare against the root the helper itself resolved, not against the environment variable:
  # inside a fixture that runs from another project's directory the two differ, and the refusal must
  # fire on the project the authority would actually create.
  case "$state" in
    */.pi/team/state)
      _sa_other="${state%/.pi/team/state}"
      if [ -n "$_sa_other" ] && { [ -d "$_sa_other/.git" ] || [ -f "$_sa_other/.git" ]; }; then
        if [ "$_sa_other" != "$main" ]; then
          team_err "state-authority：state 根在别的项目的 .pi/team 下（inside another project's .pi/team）：$state（本项目 $main/.pi/team/state）——请传本项目自己的状态根"
          return 2
        fi
      fi
      ;;
  esac
  "$runner" "${TEAM_SKILL_DIR:-$(team_skill_dir)}/scripts/state-authority.mjs" --cli "$main" "$state" "$@"
}
# 只读诊断：已初始化的项目对它真实的 authority.lock 取一次排他锁，不读改快照、不建文件。
team_authority_flock_probe() {
  local runner main state
  runner="$(team_js_runner)"
  [ -n "$runner" ] || { team_err "state-authority：缺 JS 运行时，无法验证 flock"; return 1; }
  main="$(team_authority_main_root)" || return 1
  state="${TEAM_STATE_DIR:-}"
  [ -n "$state" ] || { team_err "state-authority：TEAM_STATE_DIR 未解析"; return 1; }
  "$runner" "${TEAM_SKILL_DIR:-$(team_skill_dir)}/scripts/state-authority.mjs" --flock-lock-check "$main" "$state"
}
team_authority_state_root() { TEAM_AUTHORITY_CALL=1 team_authority_cli resolve --print stateRoot; }
team_authority_init() { TEAM_AUTHORITY_CALL=1 team_authority_cli init; }
team_authority_read() { TEAM_AUTHORITY_CALL=1 team_authority_cli read; }
team_authority_allocate() { # <reminder|batch|queue> → 分配到的序号（持久 high-water，不重用）
  local kind="${1:-}"
  [ -n "$kind" ] || { team_err "state-authority：allocate 需要序号类别（reminder|batch|queue）"; return 1; }
  team_authority_cli allocate "$kind" --print value
}

team_identity_snapshot() { # One bounded DATA snapshot, for worker and PM records.
  local f="$1" data='' bytes
  TEAM_IDENTITY_DATA=''; TEAM_IDENTITY_DIAGNOSTIC='missing identity record'
  [ -f "$f" ] || return 1
  bytes="$(team_file_bytes "$f")"
  [[ "$bytes" =~ ^[0-9]+$ ]] && [ "$bytes" -le 65536 ] || { TEAM_IDENTITY_DIAGNOSTIC='identity exceeds bounded read'; return 1; }
  # Bash would silently drop NUL. A successful read means NUL/overlong data,
  # including growth after the stat. Monitor validates its own captured bytes.
  if IFS= read -r -d '' -n 65537 data < "$f"; then TEAM_IDENTITY_DIAGNOSTIC='NUL/oversized identity'; return 1; fi
  TEAM_IDENTITY_DATA="$data"; TEAM_IDENTITY_DIAGNOSTIC=''
}
# P241/B3：哪些键属于「assignment 记录」—— v1 字段 + v0.1.2 的历史字段。判据只回答「这份文件
# 是不是记录」，不参与值校验；收件箱记账之类的无关键（inbox_lines 等）不在其中。
team_assignment_field() { # <key> → 0 = 是 assignment 字段
  case "${1:-}" in
    assignment_version|task|taskfile|category|branch|worktree|window|seat|model|model_src|selected_via|launch_via|sid|launch_nonce|started|sid_bytes|mode|identity_via|review_subject) return 0 ;;
    *) return 1 ;;
  esac
}
team_assignment_record_present() { # <seat> → 0 = state/<seat>.env 自称是一份 assignment 记录
  local f="$TEAM_STATE_DIR/$1.env" data line
  [ -f "$f" ] || return 1
  # 读不了 / 超限 / 含 NUL：当作「有记录」（保守：仍走拒绝路径，不假装文件不存在）
  team_identity_snapshot "$f" || return 0
  data="$TEAM_IDENTITY_DATA"
  while IFS= read -r line || [ -n "$line" ]; do
    if team_assignment_field "${line%%=*}"; then return 0; fi
  done < <(printf '%s' "$data")
  return 1
}
team_assignment_load() { # DATA, never source/eval; shared parse also used by monitor.
  local seat="$1" f="${2:-$TEAM_STATE_DIR/$1.env}"
  declare -gA TEAM_ASSIGN=(); TEAM_ASSIGN_DIAGNOSTIC='missing assignment'
  [ -f "$f" ] || return 1
  team_identity_snapshot "$f" || { TEAM_ASSIGN_DIAGNOSTIC="$TEAM_IDENTITY_DIAGNOSTIC"; return 1; }
  team_assignment_parse "$seat" "$TEAM_IDENTITY_DATA"
}
team_assignment_parse() { # seat snapshot; also the monitor's authoritative validator
  local seat="$1" data="$2" line key val assignment_fields=0
  declare -gA TEAM_ASSIGN=(); TEAM_ASSIGN_DIAGNOSTIC='malformed assignment'
  [ "${#data}" -le 65536 ] || { TEAM_ASSIGN_DIAGNOSTIC='assignment exceeds bounded read'; return 1; }
  team_model_shape_require || { TEAM_ASSIGN_DIAGNOSTIC='model shape module missing'; return 1; }
  while IFS= read -r line || [ -n "$line" ]; do
    [[ "$line" == *=* ]] || { TEAM_ASSIGN_DIAGNOSTIC='malformed line'; return 1; }
    key="${line%%=*}"; val="${line#*=}"
    [[ "$key" =~ ^[a-z_]+$ ]] || { TEAM_ASSIGN_DIAGNOSTIC='malformed field'; return 1; }
    [ -z "${TEAM_ASSIGN[$key]+x}" ] || { TEAM_ASSIGN_DIAGNOSTIC="duplicate $key"; return 1; }
    TEAM_ASSIGN[$key]="$val"
    if team_assignment_field "$key"; then assignment_fields=1; fi
  done < <(printf '%s' "$data")
  # P241/B3：一份**没有任何 assignment 字段**的文件不是记录（旧实现只看 assignment_version，
  # 于是一份只有无关记账键的文件被判成 legacy 记录，挡住非 fresh 派单）。只有真正带 assignment
  # 字段（v1 字段或 v0.1.2 的历史字段）却没有版本号的，才是 legacy。
  [ "$assignment_fields" = 1 ] || { TEAM_ASSIGN_DIAGNOSTIC='not an assignment record'; return 1; }
  [ "${TEAM_ASSIGN[assignment_version]:-}" = 1 ] || { TEAM_ASSIGN_DIAGNOSTIC='legacy/unknown assignment_version'; return 1; }
  for key in task taskfile category branch worktree window seat model selected_via launch_via sid launch_nonce started mode; do
    [ -n "${TEAM_ASSIGN[$key]:-}" ] || { TEAM_ASSIGN_DIAGNOSTIC="incomplete $key"; return 1; }
  done
  # P228/R6（OBS1）：identity_via = 模板实际交付的身份字段（记录形状的一部分）。缺失 = 历史记录
  # （内建 Pi 路径：Teamsmith 自己渲染完整身份），按完整交付读；写了就必须是合法集合，
  # 否则这份记录本身可疑 → 当成不可信记录。
  [ -n "${TEAM_ASSIGN[identity_via]+x}" ] || TEAM_ASSIGN[identity_via]='provider,model,session_id'
  team_identity_field_list_valid "${TEAM_ASSIGN[identity_via]}" || { TEAM_ASSIGN_DIAGNOSTIC='malformed identity_via'; return 1; }
  [ -n "${TEAM_ASSIGN[sid_bytes]+x}" ] || { TEAM_ASSIGN_DIAGNOSTIC='incomplete sid_bytes'; return 1; }
  [ "${TEAM_ASSIGN[seat]}" = "$seat" ] && [ "${TEAM_ASSIGN[window]}" = "$seat" ] || { TEAM_ASSIGN_DIAGNOSTIC='seat/window mismatch'; return 1; }
  team_category_valid "${TEAM_ASSIGN[category]}" && team_config_model_shape_ok "${TEAM_ASSIGN[model]}" || { TEAM_ASSIGN_DIAGNOSTIC='malformed category/model'; return 1; }
  if [ -n "${TEAM_ASSIGN[review_subject]+x}" ]; then
    case "${TEAM_ASSIGN[review_subject]}" in
      -) ;;
      *) team_task_token_ok "${TEAM_ASSIGN[review_subject]}" || { TEAM_ASSIGN_DIAGNOSTIC='malformed review_subject'; return 1; } ;;
    esac
  fi
  [[ "${TEAM_ASSIGN[sid]}" =~ ^[A-Za-z0-9._-]+$ ]] && [[ "${TEAM_ASSIGN[launch_nonce]}" =~ ^[A-Za-z0-9._-]+$ ]] || { TEAM_ASSIGN_DIAGNOSTIC='malformed SID/nonce'; return 1; }
  case "${TEAM_ASSIGN[selected_via]}" in policy|explicit) ;; *) TEAM_ASSIGN_DIAGNOSTIC='malformed selected_via'; return 1 ;; esac
  case "${TEAM_ASSIGN[launch_via]}" in policy|explicit|assignment) ;; *) TEAM_ASSIGN_DIAGNOSTIC='malformed launch_via'; return 1 ;; esac
  case "${TEAM_ASSIGN[mode]}" in fresh|continued) ;; *) TEAM_ASSIGN_DIAGNOSTIC='malformed mode'; return 1 ;; esac
  case "${TEAM_ASSIGN[sid_bytes]}" in *[!0-9]*) TEAM_ASSIGN_DIAGNOSTIC='malformed sid_bytes'; return 1 ;; esac
  for key in taskfile worktree; do
    team_launch_path_valid "${TEAM_ASSIGN[$key]}" || { TEAM_ASSIGN_DIAGNOSTIC="noncanonical $key"; return 1; }
  done
  team_launch_time_valid "${TEAM_ASSIGN[started]}" || { TEAM_ASSIGN_DIAGNOSTIC='malformed started'; return 1; }
  [[ "${TEAM_ASSIGN[taskfile]}" == /* ]] && [[ "${TEAM_ASSIGN[worktree]}" == /* ]] || { TEAM_ASSIGN_DIAGNOSTIC='noncanonical path'; return 1; }
  TEAM_ASSIGN_DIAGNOSTIC=''; return 0
}
team_launch_path_valid() { # canonical absolute data path; no GNU readlink -m dependency
  local path="$1" probe="$1" suffix='' canonical base
  [[ "$path" == /* ]] || return 1
  [ "$path" != / ] || return 0
  case "$path/" in *'//'*|*'/./'*|*'/../'*) return 1 ;; esac
  # Resolve the nearest existing directory physically, preserving a missing
  # suffix for historical records. A link as the final component is not the
  # canonical name (including a dangling link).
  while [ ! -d "$probe" ]; do
    [ ! -L "$probe" ] || return 1
    base="${probe##*/}"; suffix="/$base$suffix"; probe="${probe%/*}"
    [ -n "$probe" ] || probe=/
  done
  [ ! -L "$probe" ] || return 1
  canonical="$(cd "$probe" 2>/dev/null && pwd -P)" || return 1   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  if [ "$canonical" = / ] && [ -n "$suffix" ]; then canonical=''; fi
  [ "$canonical$suffix" = "$path" ]
}
team_launch_time_valid() { # exact publisher UTC format; no GNU/BSD date dependency
  local value="$1" year month day hour minute second max_day=31
  [[ "$value" =~ ^([0-9]{4})-([0-9]{2})-([0-9]{2})T([0-9]{2}):([0-9]{2}):([0-9]{2})Z$ ]] || return 1
  year=$((10#${BASH_REMATCH[1]})); month=$((10#${BASH_REMATCH[2]})); day=$((10#${BASH_REMATCH[3]}))
  hour=$((10#${BASH_REMATCH[4]})); minute=$((10#${BASH_REMATCH[5]})); second=$((10#${BASH_REMATCH[6]}))
  ((year >= 1 && month >= 1 && month <= 12 && day >= 1 && hour <= 23 && minute <= 59 && second <= 59)) || return 1
  case "$month" in
    4|6|9|11) max_day=30 ;;
    2) max_day=28; if ((year % 400 == 0 || (year % 4 == 0 && year % 100 != 0))); then max_day=29; fi ;;
  esac
  ((day <= max_day))
}
# A deliberately narrow literal argv grammar, not a shell parser. Never eval an
# adapter to discover its argv: substitutions/operators make ownership unprovable.
# Unquoted pathname/brace/tilde expansion is likewise not literal: its result
# depends on the launch cwd/HOME and can introduce owned options after the guard.
team_literal_argv() {
  local text="$1" c quote='' word='' raw='' active=0 i placeholder
  TEAM_LITERAL_TOKENS=(); TEAM_LITERAL_RAW=()
  for ((i=0; i<${#text}; i++)); do
    c="${text:i:1}"
    case "$c" in '$'|'`'|$'\n'|$'\r') team_err 'identity argv cannot contain expansion/newline；使用 literal 参数和未加引号的身份占位符'; return 1 ;; esac
    if [ -n "$quote" ]; then
      # Double-quoted backslashes have shell escape semantics; single-quoted
      # backslashes are literal. Do not silently parse a different value.
      if [ "$quote" = '"' ] && [ "$c" = '\' ]; then
        team_err 'identity argv cannot contain double-quoted shell escapes；改用 single-quoted literal 数据'; return 1
      fi
      raw+="$c"
      if [ "$c" = "$quote" ]; then quote=''; else word+="$c"; fi
      active=1; continue
    fi
    case "$c" in
      "'"|'"') quote="$c"; raw+="$c"; active=1 ;;
      '\') # Conservatively refuse escaping rather than infer a hidden option.
        team_err 'identity argv cannot contain shell escapes；使用 literal 参数和身份占位符'; return 1 ;;
      ';'|'|'|'&'|'<'|'>'|'('|')'|'#') team_err 'identity argv cannot contain shell operators；使用单条 CLI 与身份占位符'; return 1 ;;
      '*'|'?'|'['|']'|'~')
        team_err 'identity argv cannot contain unquoted pathname/tilde expansion；literal 数据须加引号'; return 1 ;;
      '{')
        # The template's closed placeholder vocabulary is data substituted with
        # shell-quoted values. Everything else must be quoted literal data, not
        # a brace expression for the launch shell to turn into another argv.
        placeholder="${text:i}"; placeholder="${placeholder%%\}*}}"
        case "$placeholder" in
          '{cwd}'|'{session_id}'|'{model}'|'{provider}'|'{prompt_file}'|'{prompt}'|'{skill_dir}'|'{notify_ext}'|'{bg_ext}'|'{extra_args}'|'{resume_args}'|'{summary_file}'|'{summary}'|'{agent}')
            word+="$placeholder"; raw+="$placeholder"; active=1; i=$((i+${#placeholder}-1)) ;;
          *) team_err 'identity argv cannot contain unquoted brace expansion；使用已知占位符或加引号的 literal 数据'; return 1 ;;
        esac ;;
      '}') team_err 'identity argv cannot contain unquoted braces；literal 数据须加引号'; return 1 ;;
      ' '|$'\t') if [ "$active" = 1 ]; then TEAM_LITERAL_TOKENS+=("$word"); TEAM_LITERAL_RAW+=("$raw"); word=''; raw=''; active=0; fi ;;
      *) word+="$c"; raw+="$c"; active=1 ;;
    esac
  done
  [ -z "$quote" ] || { team_err 'identity argv has unclosed quote'; return 1; }
  [ "$active" != 1 ] || { TEAM_LITERAL_TOKENS+=("$word"); TEAM_LITERAL_RAW+=("$raw"); }
}
# Role proof for the literal grammar, not a Pi option/arity catalogue. The only
# foreign scalar pairs interpreted here are the tool-loading pairs Teamsmith
# itself emits (-e/--skill). Everything else with unknown arity must be AFTER
# every protected selector/list: it cannot consume an earlier argument. Quoting
# an option does not change its role. Ordinary suffix data stays literal/opaque.
team_argv_roles_guard() { # first argv index; TEAM_LITERAL_* are caller-owned
  local first="${1:-0}" i j arg value later
  for ((i=first; i<${#TEAM_LITERAL_TOKENS[@]}; i++)); do
    arg="${TEAM_LITERAL_TOKENS[i]}"
    case "$arg" in
      -e|--skill)
        i=$((i+1)); value="${TEAM_LITERAL_TOKENS[i]:-}"
        case "$value" in ''|-*|*'{provider}'*|*'{model}'*|*'{session_id}'*|*'{extra_args}'*|*'{resume_args}'*)
          team_err "identity argv role unprovable: $arg needs one literal tool-data value, not a selector/list；补普通数据值"; return 1 ;; esac ;;
      --provider|--model|--session-id|--session|-m|-s)
        i=$((i+1)) ;; # ownership/value is checked separately, never counted twice
      --provider=*|--model=*|--session-id=*|--session=*|-m?*|-s?*|--continue*|--resume*|-c*|-r*) ;;
      --no-tools) ;; # the existing zero-arity literal control, not an unknown flag
      -*)
        for ((j=i+1; j<${#TEAM_LITERAL_TOKENS[@]}; j++)); do
          later="${TEAM_LITERAL_TOKENS[j]}"
          case "$later" in
            *'{provider}'*|*'{model}'*|*'{session_id}'*|*'{extra_args}'*|*'{resume_args}'*|--provider*|--model*|--session*|--continue*|--resume*|-m*|-s*|-c*|-r*)
              team_err "identity argv role unprovable: unknown arity $arg before protected $later；把未知参数移到全部身份/恢复参数之后"; return 1 ;; esac
        done ;;
    esac
  done
}
team_identity_extra_guard() { # The same owned-option vocabulary for worker/PM.
  local arg
  team_literal_argv "${1:-}" && team_argv_roles_guard 0 || return 1
  for arg in "${TEAM_LITERAL_TOKENS[@]}"; do
    case "$arg" in --model*|--provider*|--session*|--continue*|--resume*|-c*|-r*|-m*|-s*|*.jsonl|*/sessions/*|--)
      team_err "extra identity argument refused: $arg；移除该 extra，由 Teamsmith 选择 model/provider/session/continue"; return 1 ;; esac
  done
}
team_template_identity_guard() { # kind template [fresh|continued]
  local kind="$1" tpl="$2" mode="${3:-fresh}" arg raw value expected field i count token
  TEAM_TEMPLATE_BOUND_FIELDS=''   # P228/R6：本函数证明出的「已绑定身份字段」只对本次调用有效
  [ -n "$tpl" ] || return 0
  team_literal_argv "$tpl" || { team_err "$(team_agent_kind_var "$kind"): 身份不可证明；修正为单条 literal CLI + 身份占位符"; return 1; }
  local -a words=("${TEAM_LITERAL_TOKENS[@]}") raws=("${TEAM_LITERAL_RAW[@]}")
  local -A seen=() refs=()
  # Prove the surrounding roles before the ownership walk. Expand argv-list
  # fragments into this proof too: a dangling tool flag or unknown-arity extra
  # must not eat a later selector or {resume_args}. Retain list markers even when
  # empty/fresh, since a template declaring a binding cannot downgrade to opaque.
  local -a role_words=() role_raws=()
  for ((i=0; i<${#words[@]}; i++)); do
    role_words+=("${words[i]}"); role_raws+=("${raws[i]}")
    case "${raws[i]}" in
      '{extra_args}')
        local extra="${TEAM_EXTRA_PI_ARGS:-}"
        [ "$kind" != pm ] || extra="${TEAM_PM_EXTRA_PI_ARGS:-}"
        team_literal_argv "$extra" || return 1
        role_words+=("${TEAM_LITERAL_TOKENS[@]}"); role_raws+=("${TEAM_LITERAL_RAW[@]}") ;;
      '{resume_args}')
        team_literal_argv "${TEAM_PM_RESUME_ARGS:-}" || return 1
        role_words+=("${TEAM_LITERAL_TOKENS[@]}"); role_raws+=("${TEAM_LITERAL_RAW[@]}") ;;
    esac
  done
  TEAM_LITERAL_TOKENS=("${role_words[@]}"); TEAM_LITERAL_RAW=("${role_raws[@]}")
  team_argv_roles_guard 1 || return 1
  # Count every occurrence, including separate selector values and duplicates in
  # one word, before the selector walk consumes those values.
  for raw in "${raws[@]}"; do
    for token in provider model session_id extra_args resume_args; do
      local rest="$raw"
      while [[ "$rest" == *"{$token}"* ]]; do
        # An identity inside a quoted shell/script word or concatenated data is
        # not an owned argv value, even when all placeholder names occur.
        case "$token:$raw" in
          'provider:{provider}'|'provider:--provider={provider}'|\
          'model:{model}'|'model:--model={model}'|'model:-m{model}'|\
          'session_id:{session_id}'|'session_id:--session-id={session_id}'|'session_id:-s{session_id}'|\
          'extra_args:{extra_args}'|'resume_args:{resume_args}') ;;
          *) team_err "$(team_agent_kind_var "$kind"): {$token} 必须是独立未加引号的 argv 值，不能藏在 shell/script/拼接词里"; return 1 ;;
        esac
        refs[$token]=$((${refs[$token]:-0}+1)); rest="${rest#*"{$token}"}"
      done
    done
  done
  for ((i=0; i<${#words[@]}; i++)); do
    arg="${words[i]}"; raw="${raws[i]}"; field=''; value=''; expected=''
    if [[ "$arg" =~ [[:space:]](--model|--provider|--session|--continue|--resume|-m|-s|-c|-r) ]]; then
      team_err "$(team_agent_kind_var "$kind"): identity option hidden in quoted/script argv；使用单条 literal CLI + 身份占位符"; return 1
    fi
    case "$arg" in
      -e|--skill) i=$((i+1)); continue ;; # proved scalar data, never a selector
      --provider|--model|--session-id|-m|-s)
        case "$arg" in --provider) field=provider ;; --model|-m) field=model ;; *) field=session_id ;; esac
        i=$((i+1)); value="${raws[i]:-}" ;;
      --provider=*|--model=*|--session-id=*)
        field="${arg%%=*}"; field="${field#--}"; [ "$field" != session-id ] || field=session_id
        value="${raw#*=}" ;;
      -m*) field=model; value="${raw#-m}" ;;
      -s*) field=session_id; value="${raw#-s}" ;;
      --session*|--continue*|--resume*|-c*|-r*|*.jsonl|*/sessions/*|--)
        team_err "$(team_agent_kind_var "$kind"): hard-coded continuity/identity refused: $arg；worker 用 --session-id {session_id}，PM 用 {resume_args}"; return 1 ;;
    esac
    if [ -n "$field" ]; then
      expected="{$field}"
      [ "$kind" != pm ] || [ "$field" != session_id ] || { team_err 'TEAM_PM_CMD: session selector 必须仅来自 {resume_args}（fresh-pm 会清空它）'; return 1; }
      [ "$value" = "$expected" ] && [ "$raw" = "$arg" ] || { team_err "$(team_agent_kind_var "$kind"): $arg 必须绑定未加引号的 $expected；不接受 hard-coded/missing identity"; return 1; }
      [ -z "${seen[$field]+x}" ] || { team_err "$(team_agent_kind_var "$kind"): duplicate identity selector $field"; return 1; }
      seen[$field]=1
    fi
    case "$arg" in *'{extra_args}'*|*'{resume_args}'*)
      [ "$raw" = '{extra_args}' ] || [ "$raw" = '{resume_args}' ] || { team_err 'argv-list placeholder must stand alone and unquoted'; return 1; } ;; esac
  done
  for token in provider model session_id extra_args resume_args; do
    count="${refs[$token]:-0}"; [ "$count" -le 1 ] || { team_err "$(team_agent_kind_var "$kind"): duplicate {$token}"; return 1; }
  done
  # Presence is not ownership: a bare identity or an unrelated option's value
  # never proves that the CLI receives that identity selector. This applies to
  # fresh too; opaque fresh templates without identity refs remain opaque.
  for token in provider model session_id; do
    if [ "${refs[$token]:-0}" != 0 ] && [ "${seen[$token]:-0}" != 1 ]; then
      team_err "$(team_agent_kind_var "$kind"): unbound {$token}；必须绑定对应 identity selector，不能作为 positional 或其他参数值"; return 1
    fi
  done
  # P228/R6（OBS1）：把**已绑定**的身份字段留给发布方 —— 发布不得多于 argv 实际交付。
  # 全绑（内建 Pi 与完整身份模板）→ 三个字段；部分绑定（如 codex 的 `-m {model}`）→ 只发布绑定的；
  # opaque（一个不绑）→ 空 = 不宣称任何已启动身份。
  for token in provider model session_id; do
    [ "${seen[$token]:-0}" = 1 ] || continue
    TEAM_TEMPLATE_BOUND_FIELDS="${TEAM_TEMPLATE_BOUND_FIELDS:+$TEAM_TEMPLATE_BOUND_FIELDS }$token"
  done
  if [ "$mode" = continued ]; then
    local required='provider model session_id'; [ "$kind" != pm ] || required='provider model'
    for token in $required; do
      [ "${seen[$token]:-0}" = 1 ] || { team_err "$(team_agent_kind_var "$kind"): guarded continuation lacks bound {$token}；补完整身份 selector 或显式 fresh 磁盘交接"; return 1; }
    done
    if [ "$kind" = pm ] && [ "${refs[resume_args]:-0}" != 1 ]; then
      team_err 'TEAM_PM_CMD: guarded continuation lacks {resume_args}；补完整身份占位符或显式 fresh 磁盘交接'; return 1
    fi
  fi
}
# P228/R6（OBS1）：「发布不得多于 argv 实际交付」的唯一判据来源。
#   <kind> worker|pm，<tpl> 空 = 内建 renderer（Teamsmith 自己渲染完整身份）
#   → 一行，逗号分隔的已交付字段（按 provider,model,session_id 的规范顺序）；模板不合法/判不出 → 非 0
# 模板里已绑定的 selector 就是 argv 会拿到的字段（角色守卫刚刚逐词证明过）；partial/opaque 只是少发布，
# 不是拒绝——诚实 opaque（如 `codex exec {prompt}`）仍在已接受合同的车道里。
team_launch_identity_fields() { # <kind> <模板> [fresh|continued]
  local kind="$1" tpl="$2" mode="${3:-fresh}" field out=''
  if [ -z "$tpl" ]; then printf 'provider,model,session_id\n'; return 0; fi
  team_template_identity_guard "$kind" "$tpl" "$mode" >/dev/null 2>&1 || return 1
  for field in provider model session_id; do
    case " ${TEAM_TEMPLATE_BOUND_FIELDS:-} " in *" $field "*) out="${out:+$out,}$field" ;; esac
  done
  printf '%s\n' "$out"
}
team_identity_field_list_valid() { # 记录里 identity_via 的形状：规范顺序、无重复、无未知字段
  case "${1:-}" in
    ''|provider|model|session_id|provider,model|provider,session_id|model,session_id|provider,model,session_id) return 0 ;;
  esac
  return 1
}
team_identity_field_in() { # <字段> <逗号列表>：字段是否在已交付集合里
  case ",${2:-}," in *",$1,"*) return 0 ;; esac
  return 1
}
team_identity_undelivered_text() { # <逗号列表> → 未交付字段（全交则空串）
  local out='' field
  for field in provider model session_id; do
    team_identity_field_in "$field" "${1:-}" && continue
    out="${out:+$out,}$field"
  done
  printf '%s\n' "$out"
}
team_identity_delivered_set() { # → 当前 assignment 的交付集合；键不存在 = 历史记录（内建 Pi：完整交付）
  if [ -z "${TEAM_ASSIGN[identity_via]+x}" ]; then printf 'provider,model,session_id\n'
  else printf '%s\n' "${TEAM_ASSIGN[identity_via]}"; fi
}
team_identity_delivered() { # <provider|model|session_id>：当前加载的 assignment 是否交付了该字段
  team_identity_field_in "$1" "$(team_identity_delivered_set)"
}
team_dispatch_identity_claim() { # <已交付集合> <provider> <model（不含 provider）> <sid> → 横幅里的身份声明
  # 全交付（内建 Pi / 完整身份模板）→ 与旧文案逐字节相同（`provider=P model=M session=S`）。
  local delivered="$1" provider="$2" model="$3" sid="$4" parts='' missing
  team_identity_field_in provider "$delivered" && parts="${parts:+$parts }provider=$provider"
  team_identity_field_in model "$delivered" && parts="${parts:+$parts }model=$model"
  team_identity_field_in session_id "$delivered" && parts="${parts:+$parts }session=$sid"
  missing="$(team_identity_undelivered_text "$delivered")"
  [ -z "$missing" ] || parts="${parts:+$parts；}模板未交付 $missing（不当作已启动身份发布）"
  printf '%s\n' "$parts"
}

team_sid_candidate() { printf '%s-%s-%s-%s-%s-%s\n' "$TEAM_SESSION" "$1" "$(date +%s)" "$BASHPID" "$RANDOM" "$RANDOM"; }
team_unique_sid() {
  local seat="$1" wt="$2" sid i
  for ((i=0; i<40; i++)); do
    sid="$(team_sid_candidate "$seat")"
    grep -qsFx "sid=$sid" "$TEAM_STATE_DIR"/*.env "$TEAM_STATE_DIR"/*.pending "$TEAM_STATE_DIR"/.assignment-* && continue
    [ -z "$(team_session_file "$sid" "$wt" 2>/dev/null || true)" ] || continue   # 留：查不到=空答案（不是故障）
    printf '%s\n' "$sid"; return 0
  done
  team_err '无法分配无冲突 SID'; return 1
}

# ---------------------------------------------------------------- 状态（PM 的仪表盘）
# 项目身份（M40 同族；P417 的 reload 守卫与 P420 的派单身份共用**这一处**判据）：
# `<某根>/.pi/team/state` 而那个根不是本项目 = 别的项目的 state 目录。临时/替代目录形状（夹具靠它）
# 不算：`TEAM_STATE_DIR` 允许被显式指到任何地方，只有「另一个项目的 state」才是继承事故的形状。
team_state_dir_foreign() { # [<目录>]（默认 TEAM_STATE_DIR）→ 0 = 看起来是别的项目的 state 目录
  local dir="${1:-${TEAM_STATE_DIR:-}}" root
  case "$dir" in
    */.pi/team/state) root="${dir%/.pi/team/state}" ;;
    *) return 1 ;;
  esac
  [ -n "$root" ] || return 1
  root="$(cd "$root" 2>/dev/null && pwd -P)" || return 1   # 留：目录不存在＝解析不出，按“不是我们的”处理
  [ -n "$root" ] || return 1
  case "$root" in
    "$TEAM_MAIN_ROOT"|"$TEAM_MAIN_ROOT"/*) return 1 ;;
  esac
  return 0
}

team_state_dir() { mkdir -p "$TEAM_STATE_DIR"; printf '%s\n' "$TEAM_STATE_DIR"; }

team_state_set() { # <agent> <key> <value>
  local dir; dir="$(team_state_dir)"
  local k esc
  esc="$(printf '%s' "$3" | sed -e 's/[&\\|]/\\&/g')"
  k="$(grep -s "^$2=" "$dir/$1.env" | head -1 | cut -d= -f1 || true)"   # 留：没有这个键=空答案（grep 的 1 不是故障）
  if [ -n "$k" ]; then
    sed -i "s|^$2=.*|$2=$esc|" "$dir/$1.env"
  else
    printf '%s=%s\n' "$2" "$3" >> "$dir/$1.env"
  fi
  team_scan_invalidate "state:$1"   # M50：写完再读（同进程）必须读到新值
}

team_state_get_direct() { # <agent> <key> [default]（直读实现；TEAM_SCAN_CACHE=0 时全体落回这里）
  local f="$TEAM_STATE_DIR/$1.env" v=""
  if [ -f "$f" ]; then
    v="$(grep -s "^$2=" "$f" | head -1 | cut -d= -f2- || true)"   # 留：没有这个键=空答案（grep 的 1 不是故障）
  fi
  if [ -n "$v" ]; then printf '%s\n' "$v"
  elif [ $# -ge 3 ]; then printf '%s\n' "$3"
  else printf '\n'
  fi
  return 0
}

team_state_get() { # <agent> <key> [default]
  team__state_get "$@"; printf '%s\n' "$_R"
}

team__state_get() { # <agent> <key> [default] → _R（M50：进程内变体，热循环用；$(…) 里 memo 写留不下来）
  # M50：纪元内缓存。复刻原语义两条细节：重复键取第一个（加载器保证）；值为空串时回落默认值。
  local v=""
  if team_scan_cache_on; then
    _team_state_cache_load "$1"
    if [ -n "${_TEAM_STATE_KV[$1|$2]+x}" ]; then v="${_TEAM_STATE_KV[$1|$2]}"; fi
    if [ -n "$v" ]; then _R="$v"; elif [ $# -ge 3 ]; then _R="$3"; else _R=""; fi
    return 0
  fi
  _R="$(team_state_get_direct "$@")"
}

team_state_clear() {
  rm -f "$TEAM_STATE_DIR/$1.env"
  # M4.3 B：启动证据文件也属于这个 agent 的运行时状态（teardown/close 时一起清）
  rm -f "$TEAM_STATE_DIR/dispatch-$1.spawn"
  # P241/B3：收件箱的已读基线（cmd-status.sh 的 team_inbox_acked）也是本席位的记账，与 env
  # 同生命周期地清 —— 记录没了就重新从未读展示，宁可重放已读不可吞掉未读。
  rm -f "$TEAM_STATE_DIR/$1.inbox"
  team_scan_invalidate "state:$1"   # M50
}

# ---------------------------------------------------------------- tmux
# tmux 调用包装（change: tmux-identity-scope · apply-1 · design §1）
# 根因（提案实测）：tmux server 在**启动那一刻**把启动它的那个客户端的环境复制进 server 的**全局环境**；
# 此后新建的 session/window/pane 只继承全局环境，**不继承发起那次调用的客户端环境**。所以「谁启动了
# server」= 谁把本项目的 TEAM_* 命名空间泄漏给同一 server 上**所有**项目的新窗口。能启动 server 的只有
# 建对象的动词（new-session/new-window/split-window/respawn-*）；其余动词在没有 server 时 rc≠0 且不留
# socket。于是：
#   · 建对象/起 server 的动词（`new*`/`split*`/`respawn*`/`start*`，含别名与无歧义缩写）→ 子进程环境里
#     摘掉**整个** `TEAM_*` 命名空间；
#   · 其余动词（kill 类、只读类、set-option 类）→ **保留**环境：M67 闸门的 `allowed-owned` 判定绑在
#     `TEAM_SESSION`/`TEAM_ROOT` 与 cwd 的关系上，而它们**不可能**启动 server（无 server 时 tmux 直接
#     报错退出、不留 socket —— 夹具 ①f 钉住这条事实），所以「保留」既不泄漏也不削弱闸门；这也是 §31c
#     ⑪/⑫ 的既有契约（CLI 的 tmux 子进程看得见身份，否则窗口清理退化成 no-identity）。
#     （P274 实测：最初按「只保留 kill 类」统一，只读动词也摘 → §31c ⑪/⑫ 四条红：桩收不到
#     `TEAM_SESSION`/`TEAM_ROOT`，且 `has_window` 的只读调用丢了 `TEAM_TMUX_REAL`，teardown 根本没
#     走到 `kill-window`。design §1 把这一条写作「无所谓」的简化，实际是必须保留的契约；摘身份的集合
#     按规范原文只取「可能启动 server」的那一族。）
# 身份怎么到达窗口：沿用 M40 的窗口启动命令显式 export（team_identity_env_prefix），以及建 session 时的
# 会话作用域 -e（裁定点 B）—— 两者都不写 server 的全局环境。产品面新增的 tmux 调用必须走这个包装。
team_tmux_verb() { # <argv…> → 第一个动词（跳过全局选项与其值）；判不出 → 非 0
  local a
  while [ $# -gt 0 ]; do
    a="$1"; shift
    case "$a" in
      -S|-L|-f|-c|-T) [ $# -gt 0 ] && shift ;;
      -*) ;;
      *) printf '%s\n' "$a"; return 0 ;;
    esac
  done
  return 1
}

team_tmux_strip_identity() { # 摘掉当前 shell 里整个 TEAM_* 命名空间（调用方负责放进子 shell）
  local v
  for v in $(compgen -v TEAM_); do
    unset "$v" 2>/dev/null || true   # 留：本机可能没这项能力，按回退走
  done
}

team_tmux_starts_server() { # <verb> → 0 = 这个动词能启动 server（建对象/显式 start）
  case "$1" in
    new*|split*|respawn*|start*) return 0 ;;
    *) return 1 ;;
  esac
}

team_tmux() { # <tmux argv…>：产品面唯一的 tmux 出口
  local verb
  verb="$(team_tmux_verb "$@" || true)"   # 留：动词判不出=空（下面按「不起 server」处理）
  if team_tmux_starts_server "$verb"; then
    ( team_tmux_strip_identity; command tmux "$@" )   # 可能起 server：摘掉整个命名空间
  else
    command tmux "$@"                                 # 不可能起 server：保留环境（闸门要绑身份）
  fi
}

team_tmux_enabled() { [ "$TEAM_NOTIFY_TMUX" = "1" ] && team_have_cmd tmux && [ -n "${TMUX:-}" ]; }

team_tmux_has_session() { team_tmux has-session -t "$1" 2>/dev/null; }   # 留：目标可能还没起/已经没了，rc 就是答案

team_tmux_windows() { team_tmux list-windows -t "$1" -F '#{window_name}' 2>/dev/null; }   # 留：目标可能还没起/已经没了，rc 就是答案

team_tmux_has_window() { team_tmux_windows "$1" | grep -qx "$2"; }

team_tmux_ensure_session() {
  team_assert_own_session "建 tmux session" || return 1
  team_tmux_has_session "$TEAM_SESSION" && return 0
  # 裁定点 B：身份写进**会话作用域**（-e），不写 server 全局环境 —— 于是本项目会话里人手新开的窗口
  # 照旧带本项目身份（M67 闸门对人手 kill-* 的 allowed-owned 判定与今天一致）。
  local -a idenv=()
  [ -n "${TEAM_ROOT:-}" ]      && idenv+=(-e "TEAM_ROOT=$TEAM_ROOT")
  [ -n "${TEAM_MAIN_ROOT:-}" ] && idenv+=(-e "TEAM_MAIN_ROOT=$TEAM_MAIN_ROOT")
  [ -n "${TEAM_PROJECT:-}" ]   && idenv+=(-e "TEAM_PROJECT=$TEAM_PROJECT")
  [ -n "${TEAM_SESSION:-}" ]   && idenv+=(-e "TEAM_SESSION=$TEAM_SESSION")
  team_tmux new-session -d -s "$TEAM_SESSION" -n "$TEAM_PM_WINDOW" ${idenv[@]+"${idenv[@]}"} || team_err "建不出 tmux session $TEAM_SESSION（tmux 起不来？后面的窗口操作都会失败）"
}

# 破坏性 tmux 操作前调用：只允许操作「本项目自己的 session」，且目标必须非空。
# 事故背景：tmux 的 `-t ""` 等于「当前窗口/会话」，测试里一个空变量就能把调用者的窗口打掉。
team_assert_own_session() { # <操作名>
  local op="${1:-tmux 操作}"
  if [ -z "${TEAM_SESSION:-}" ]; then
    team_err "$op 被拒：TEAM_SESSION 为空（空目标等于当前窗口/会话，禁止操作）"
    return 1
  fi
  # 「运行在本项目里」：cwd 的仓库必须就是 TEAM_ROOT —— 防止在别的项目里嵌套调用时误伤
  local _cwd_root _root_real
  _cwd_root="$(team_git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  [ -n "$_cwd_root" ] && _cwd_root="$(cd "$(dirname "$_cwd_root")" 2>/dev/null && pwd -P || echo "")"   # 留：查不到=空答案（不是故障）
  _root_real="$(cd "${TEAM_ROOT:-}" 2>/dev/null && pwd -P || echo "${TEAM_ROOT:-}")"   # 留：查不到=空答案（不是故障）
  local _root_common=""
  if [ -n "$_root_real" ]; then
    _root_common="$(team_git -C "$_root_real" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
    [ -n "$_root_common" ] && _root_common="$(cd "$(dirname "$_root_common")" 2>/dev/null && pwd -P || echo "")"   # 留：查不到=空答案（不是故障）
  fi
  # 「同一个仓库」判定用 git common dir：这样在 worktree 里调用也算本项目的操作
  if [ -n "$_cwd_root" ] && [ -n "$_root_common" ] && [ "$_cwd_root" != "$_root_common" ] \
     && [ "${TEAM_ASSUME_YES:-0}" != "1" ] && [ "${TEAM_ALLOW_FOREIGN_SESSION:-0}" != "1" ]; then
    team_err "$op 被拒：当前目录属于 '$(basename "$_cwd_root")'，而要被操作的是 '$TEAM_PROJECT'（$_root_real）"
    team_dim "  这通常意味着继承了别的项目的 TEAM_ROOT（测试/门禁/嵌套调用）。" >&2
    team_dim "  确认要操作它：TEAM_ALLOW_FOREIGN_SESSION=1 …（或 --yes）" >&2
    return 1
  fi
  if [ "$(team_session_from)" != "explicit" ] \
     && [ "$TEAM_SESSION" != "$TEAM_PROJECT" ] \
     && [ "${TEAM_ASSUME_YES:-0}" != "1" ] && [ "${TEAM_ALLOW_FOREIGN_SESSION:-0}" != "1" ]; then
    team_err "$op 被拒：session '$TEAM_SESSION' 既不是配置/环境显式指定的，也不等于项目名 '$TEAM_PROJECT'"
    team_dim "  这通常意味着继承了别的项目的环境（TEAM_ROOT/TEAM_SESSION）。" >&2
    team_dim "  确认要操作它：TEAM_ALLOW_FOREIGN_SESSION=1 …（或 --yes）" >&2
    return 1
  fi
  return 0
}

team_session_from() { printf '%s\n' "${TEAM_SESSION_FROM:-default}"; }

# 空/纯空白目标 = tmux 的「当前窗口 / pane / 会话」：测试里一个空变量就能把调用者的现场打掉
# （真实事故发生过两次，见 M6.3 F27）。所以「目标必须非空」集中在这里，所有 tmux 包装都走它，
# 不再各写各的 —— 这一条不变量的唯一来源就是本函数。
# 只判空白字符（空格/制表/换行），不判 `:` 这类「session 名是空」的间接目标：
# 那些要看调用方拿到的 session 变量，属于 team_assert_own_session 的职责。
team_tmux_target_required() { # <操作名> <target>
  local op="${1:-tmux 操作}" t="${2:-}"
  case "$t" in
    '') team_err "$op 被拒：目标为空（空目标 = 当前窗口/pane/会话，会误伤调用者）"; return 1 ;;
    *[![:space:]]*) return 0 ;;
    *) team_err "$op 被拒：目标只有空白（空目标 = 当前窗口/pane/会话，会误伤调用者）"; return 1 ;;
  esac
}

# 安全包装：拒绝空目标，避免 `-t ""` 打到当前窗口/会话
team_tmux_kill_window() { # <session:window>
  local t="${1:-}"
  team_tmux_target_required "kill-window" "$t" || return 1
  team_tmux kill-window -t "$t"
}
team_tmux_kill_session() { # <session>
  local t="${1:-}"
  team_tmux_target_required "kill-session" "$t" || return 1
  team_tmux kill-session -t "$t"
}
team_tmux_new_window() { # <session> <name>
  local t="${1:-}" n="${2:-}"
  team_tmux_target_required "new-window" "$t" || return 1
  team_tmux new-window -t "$t" -n "$n" -d
}
team_tmux_respawn_pane() { # <pane-or-target> <cmd>
  local t="${1:-}" cmd="${2:-}"
  team_tmux_target_required "respawn-pane" "$t" || return 1
  team_tmux respawn-pane -k -t "$t" "$cmd"
}

team_target_session() { # <session:window> → session 名
  printf '%s\n' "${1%%:*}"
}

# 边界守卫：teamsmith 只在自己的 tmux session 里动作。
# 跨项目/跨 session 的沟通不是 agent 的活 —— 要走「本团队 PM → 用户 → 对方」。
team_foreign_target_ok() { # <session:window> [meeting-slug] → 0=允许
  [ "${TEAM_GUARD_FOREIGN_TARGET:-1}" = "1" ] || return 0
  local sess; sess="$(team_target_session "$1")"
  [ -n "$sess" ] || return 0
  [ -n "$TEAM_SESSION" ] || return 0
  [ "$sess" = "$TEAM_SESSION" ] && return 0
  # 例外：**已登记的会议参与方** —— 只用于会议通知（敲门），不是聊天通道
  if [ -n "${2:-}" ] && [ -n "${TEAM_MEETINGS_DIR:-$HOME/.pi/team/meetings}" ]; then
    local map kv
    map="$(grep -s '^PEER_SESSIONS=' "$(team_meetings_dir 2>/dev/null)/$2/state.env" | head -1 | cut -d= -f2- || true)"   # 留：没登记=空（grep 的 1 不是故障）
    for kv in $(printf '%s' "$map" | tr ';' ' '); do
      case "$kv" in
        "=$sess"|*=*) [ "${kv#*=}" = "$sess" ] && return 0 ;;
      esac
    done
  fi
  team_err "拒绝跨 session 操作：目标 $1 不在本团队 session（$TEAM_SESSION）"
  team_err "边界规则：跨项目讨论走 $TEAM_CLI meeting（PM 对 PM）；不允许直接给别的 session 打字或指挥别的 PM"
  return 1
}

team_rule() { # 一条水平线（面板/阅读器用）
  local w="${1:-74}"
  printf '%.0s─' $(seq 1 "$w")
  printf '\n'
  return 0
}

team_tmux_send_text() { # <session:window> <text> [meeting-slug]
  team_tmux_target_required "send-text" "${1:-}" || return 1
  team_foreign_target_ok "$1" "${3:-}" || return 1
  team_tmux send-keys -t "$1" -l "$2" || return 1
  team_tmux send-keys -t "$1" Enter || return 1
}

# 只有目标窗口在跑 agent CLI 时才敢打字：往停在提示符的 shell 里 send-keys 等于把那串文本
# 当命令执行（真实事故）。这种情况只写收件箱，不敲键盘。
# 名字里的 pi 是历史（内置路径）；行为与 CLI 无关：M8.1 起 PM 也能是任意 TUI agent，
# 判据是「pane 忙不忙」而不是「进程叫什么」（team_pane_busy）。
team_tmux_send_to_pi() { # <session:window> <text>
  team_tmux_target_required "send-to-pi" "${1:-}" || return 1
  team_pane_busy "$1" || return 1
  team_tmux_send_text "$1" "$2"
}

team_pane_cmd() { # <session:window> → 前台命令名
  team_tmux_target_required "pane_current_command" "${1:-}" || { printf '%s\n' ""; return 1; }
  team_tmux display-message -p -t "$1" '#{pane_current_command}' 2>/dev/null || true   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
}

# P210：本窗口 pane 的三件事**一次读全**（pid / 是否遗体 / 前台命令）。为什么必须一次读：同一拍里
# 「pane 是死的吗」「前台是什么」必须来自同一个 pane —— 分成两次读，中间 pane 可以被 respawn/替换，
# 两次读数就不是同一个现场了（判据要的是证据，不是采样）。
# 没有窗口/pane、读不到 → 非 0 + 无输出（失败关闭；不拿值当证据）。
# 注意别用 display-message 读这些字段：窗口名写错时它会**静默回退到当前窗口**（M37 的实测），
# 判据会拿到别的窗口的 pane。list-panes 找不到目标就报错、没有输出。
team_pane_facts() { # <session:window> [--identity]
  local target="${1:-}" fmt='#{pane_active} #{pane_pid} #{pane_dead} #{pane_current_command}' lines line
  team_tmux_target_required "pane_facts" "$target" || return 1
  if [ "${2:-}" = --identity ]; then
    fmt+=' #{pane_id} #{session_id} #{pid}'$'\t''#{socket_path}'
  fi
  # The window may disappear. Select the active pane (or first pane) from one reply.
  lines="$(team_tmux list-panes -t "$target" -F "$fmt" 2>/dev/null)" || return 1
  line="$(awk 'NR == 1 { first = $0 } /^1 / { print; found = 1; exit } END { if (!found && NR) print first }' <<< "$lines")"
  [ -n "${line#* }" ] || return 1
  printf '%s\n' "${line#* }"
}

team_is_shell_cmd() { # 空/常见 shell → 窗口可能停在提示符，也可能是 shell 脚本在跑（需再查子进程）
  case "${1:-}" in
    bash|sh|zsh|fish|dash|ash|ksh|nu|elvish|'') return 0 ;;
    *) return 1 ;;
  esac
}

# pane 里是否有东西在跑（≠ 空提示符）。
# 为什么不能只看 pane_current_command：pi 若用 shell wrapper 启动（或自测用假 pi 脚本），
# 前台名会显示 bash。为什么不能只看“shell 有子进程”：用户 rc 钩子（如 conda shell hook）
# 会常驻一个子进程，导致空提示符被误判成忙。所以看三点：
#   1) 前台不是 shell → 在跑
#   2) pane_pid 的命令行里有非选项参数（shell 在跑脚本/子命令）→ 在跑
#   3) 前台进程组不是 pane_pid 自己（job control：子命令被放到新进程组）→ 在跑
team_shell_running_command() { # <pid> → 0 表示这个 shell 进程在跑脚本/子命令
  local args toks=() tok
  args="$(ps -o args= -p "$1" 2>/dev/null | head -1)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  [ -n "$args" ] || return 1
  [ "${TEAM_DEBUG:-0}" = "1" ] && printf '[dbg]     shell_running? pid=%s args=[%s]\n' "$1" "$args" >&2
  # 窗口刚建好的一瞬间，pane_pid 可能还是 tmux 自己（args 里有 -s/-n 这类参数会被误判成"在跑命令"）
  case "${args%% *}" in
    */tmux|tmux|*/tmux:*) return 1 ;;
  esac
  read -r -a toks <<< "$args"
  local i=1
  while [ "$i" -lt "${#toks[@]}" ]; do
    tok="${toks[$i]}"
    case "$tok" in
      -*) ;;
      *) return 0 ;;
    esac
    i=$((i + 1))
  done
  return 1
}

team_pgroup_has_process() { # <pgid> → 0 表示这个进程组里还有活进程
  local g="${1:-}"
  [ -n "$g" ] || return 1
  if team_have_cmd ps; then
    [ -n "$(ps -eo pgid=,pid= 2>/dev/null | awk -v g="$g" '$1==g {print $2; exit}')" ] && return 0   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  fi
  if team_have_cmd pgrep; then
    [ -n "$(pgrep -g "$g" 2>/dev/null | head -1)" ] && return 0   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  fi
  return 1
}

team_pane_busy() { # <session:window> → 0 = 里面有东西在跑（不是空提示符）
  local target="${1:-}" cmd pid args first
  team_tmux_target_required "pane_busy" "$target" || return 1
  cmd="$(team_pane_cmd "$target")"
  [ "${TEAM_DEBUG:-0}" = "1" ] && printf '[dbg] busy? %s cmd=%s\n' "$target" "$cmd" >&2
  team_is_shell_cmd "$cmd" || return 0            # 前台不是 shell（pi/node…）→ 在跑
  pid="$(team_tmux display-message -p -t "$target" '#{pane_pid}' 2>/dev/null)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  [ -n "$pid" ] || return 1
  args="$(ps -o args= -p "$pid" 2>/dev/null | head -1)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  first="${args%% *}"
  [ "${TEAM_DEBUG:-0}" = "1" ] && printf '[dbg]   pid=%s args=[%s]\n' "$pid" "$args" >&2
  # 只有 pane_pid 真的是个 shell 才继续判；
  # 刚建窗口的一瞬间 pane_pid 可能是 tmux 自己（args 形如 "[tmux: server]"）或空，
  # 这时当成"没在跑"——否则会把刚建的窗口误判成"忙"，PM 就永远拉不起来。
  case "${first##*/}" in
    bash|sh|zsh|fish|dash|ash|ksh|nu|elvish) ;;
    *) return 1 ;;
  esac
  # shell 在跑脚本/子命令：命令行里有非选项参数（如 bash -lc 'exec pi …'）
  team_shell_running_command "$pid" && return 0
  # job control：前台进程组不是这个 shell 自己 → 有前台命令
  local tpgid
  tpgid="$(ps -o tpgid= -p "$pid" 2>/dev/null | tr -d ' ')"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  if [ -n "$tpgid" ] && [ "$tpgid" != "$pid" ]; then return 0; fi
  return 1
}

# ---------------------------------------------------------------- PM 存活
team_pm_target() { printf '%s:%s\n' "$TEAM_SESSION" "$TEAM_PM_WINDOW"; }

team_pm_window_exists() { team_tmux_has_window "$TEAM_SESSION" "$TEAM_PM_WINDOW"; }

# ---------------------------------------------------------------- 进程 / 归属
# 为什么需要：`team_pm_state` 以前只看「窗口在 + 前台不是 shell」，
# 于是**任何** pi 都会被当成本项目的 PM —— 实测踩过：smoke 留下的 dummy fixture PM
# （cwd 是已删除的 /tmp/teamsmith-smoke.*/repo）在窗口里挂着，团队工具一直把它当真 PM。
team_proc_cwd() { # <pid> → 该进程的 cwd（Linux /proc；macOS 退 lsof）
  [ -n "${1:-}" ] || return 1
  if [ -e "/proc/$1/cwd" ]; then
    readlink -f "/proc/$1/cwd" 2>/dev/null && return 0   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  fi
  if team_have_cmd lsof; then
    local out; out="$(lsof -a -p "$1" -d cwd -Fn 2>/dev/null | sed -n 's/^n//p' | head -1)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    [ -n "$out" ] && { printf '%s\n' "$out"; return 0; }
  fi
  return 1
}

# 窗口里的「真正在跑的进程」：前台不是 shell 就是它；是 shell 就看它的子进程（pi 常见形态）
team_pane_proc_pid() { # <session:window>
  local target="${1:-}" pid cmd child
  team_tmux_target_required "pane_pid" "$target" || return 1
  pid="$(team_tmux display-message -p -t "$target" '#{pane_pid}' 2>/dev/null | head -1)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  [ -n "$pid" ] || return 1
  cmd="$(team_pane_cmd "$target")"
  if [ -n "$cmd" ] && ! team_is_shell_cmd "$cmd"; then printf '%s\n' "$pid"; return 0; fi
  child="$(ps -o pid= --ppid "$pid" 2>/dev/null | head -1 | tr -d ' ')"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  [ -n "$child" ] && printf '%s\n' "$child" || printf '%s\n' "$pid"
}

team_pane_cwd() { # <session:window> → 窗口里那个进程的 cwd
  team_tmux_target_required "pane_cwd" "${1:-}" || return 1
  local pid; pid="$(team_pane_proc_pid "${1:-}")" || return 1
  team_proc_cwd "$pid"
}

team_cwd_in_project() { # <cwd> → 0=属于本项目（含它的 worktree）
  local c="${1:-}" common
  [ -n "$c" ] || return 1
  case "$c" in
    "$TEAM_MAIN_ROOT"|"$TEAM_MAIN_ROOT"/*) return 0 ;;
  esac
  common="$(team_git -C "$c" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  [ -n "$common" ] || return 1
  if [ "$(cd "$(dirname "$common")" && pwd -P)" = "$TEAM_MAIN_ROOT" ]; then
    return 0
  fi
  return 1
}

# ---------------------------------------------------------------- PM 存活：是「证明」，不是「猜」
# 事故（M6.5）：旧 `team_pm_state` 只问「窗口在 + 前台不是 shell」，于是**刚建好的空窗口**
# （pane 那一瞬间的进程名是 tmux 自己）被判成 running:tmux → `team up` 打印「PM 在运行」却
# 什么也没启动，watchdog-status / ps / digest 照抄这个谎，环境重启后 7 条 smoke 断言变红。
# 这也是「status 就是承诺」那一类：工具存在的意义是暴露问题，不是把问题盖住。
#
# 现在的规则：
#   ① 我们自己启动过 PM（state/pm.pid）→ 该 pid 活着 **且** cwd 在本项目里 = running（最强证据）；
#   ② 人工在窗口里起的 PM → 窗口里（pane_pid 本身或它的直接子进程）命令行中出现**配置的 PM
#      可执行文件**（M8.1：解析顺序 TEAM_PM_BIN > TEAM_PM_CMD 首词 > TEAM_PI_BIN，见 team_pm_bin_path）
#      **且** cwd 在本项目里 = running；
#   ③ 占用者 cwd 不属于本项目 = foreign:<cmd>（up 默认拒绝覆盖，TEAM_REPLACE_FOREIGN_PM=1 才动）；
#   ④ 本项目 cwd 里的非 agent 进程 = unknown:<cmd>（新建空窗、sleep/编辑器/tmux 瞬态都在这里）：
#      **不是 PM**，所以不得压制恢复 —— `team up` 会替换它，并且明确说自己在替换。
# 读命令绝不改状态（M6.1 F28）：这里只读 pm.pid，不删。
team_pm_pid_file() { printf '%s\n' "$TEAM_STATE_DIR/pm.pid"; }

team_pm_pid_record() { # <pid>：记下「本工具启动的 PM」的 pid
  local p="${1:-}"
  case "$p" in ''|*[!0-9]*) return 1 ;; esac
  mkdir -p "$TEAM_STATE_DIR"
  printf '%s\n' "$p" > "$(team_pm_pid_file)"
}

team_pm_pid_clear() { rm -f "$(team_pm_pid_file)" "$(team_pm_proof_file)"; }

# 启动证据（M6.3 F30）：argv = 窗口里的进程就是配置的 agent 可执行文件；
# spawn = 我们 spawn 出来并写下自己 pid 的进程还活着且 cwd 在本项目里
# （wrapper agent（脚本 exec 掉自己）会换掉进程映像，argv 认不出来，但 pid 仍然是我们的）。
team_pm_proof_file() { printf '%s\n' "$TEAM_STATE_DIR/pm.pid.proof"; }

team_pm_proof_record() { # argv|spawn
  case "${1:-}" in argv|spawn) ;; *) return 1 ;; esac
  mkdir -p "$TEAM_STATE_DIR"
  printf '%s\n' "$1" > "$(team_pm_proof_file)"
}

team_pm_proof() { head -1 "$(team_pm_proof_file)" 2>/dev/null || true; }   # 留：查不到=空答案（不是故障）

team_pm_proof_suffix() { local p; p="$(team_pm_proof)"; [ -n "$p" ] && printf '，proof=%s' "$p"; }

# 启动命令里让 pane 里的 shell 在 exec 之前把 **自己的 pid** 写盘（exec 不换 pid）
team_pm_spawn_file() { printf '%s\n' "$TEAM_STATE_DIR/pm.pid.spawn"; }

# 我们 spawn 的那个 pid 还算不算「我们启动的 PM」：活着 + cwd 在本项目里
team_pm_spawn_pid() {
  local f p cwd
  f="$(team_pm_spawn_file)"
  [ -f "$f" ] || return 1
  p="$(head -1 "$f" | tr -dc '0-9')"
  [ -n "$p" ] || return 1
  kill -0 "$p" 2>/dev/null || return 1   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  cwd="$(team_proc_cwd "$p" 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  [ -n "$cwd" ] || return 1
  team_cwd_in_project "$cwd" || return 1
  printf '%s\n' "$p"
}

team_pm_recorded_pid() { # → 记录的 pid（没有/不合法 → 非 0）
  local f p
  f="$(team_pm_pid_file)"
  [ -f "$f" ] || return 1
  p="$(head -1 "$f" | tr -dc '0-9')"
  [ -n "$p" ] || return 1
  printf '%s\n' "$p"
}

# 记录的 pid 还算不算「本项目的 PM」：活着 + cwd 属于本项目
# （只 pid 活着不够：pid 会被回收，别的项目/别的目录的进程都可能顶替这个号）
team_pm_pid_live() {
  local pid cwd
  pid="$(team_pm_recorded_pid)" || return 1
  kill -0 "$pid" 2>/dev/null || return 1   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  cwd="$(team_proc_cwd "$pid" 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  [ -n "$cwd" ] || return 1
  team_cwd_in_project "$cwd"
}

# 这个 pid 的命令行里有没有「某个可执行文件」？
# 不能只看 argv[0]：pi 可能是 node/bun 脚本（前台名 node/bun），经 shell 包装启动时还会多一层
# `bash /path/pi-sleep …`。所以按分词找，命中任一个词的 basename 即可（cwd 归属另判）。
# M7.2：**我们自己的启动命令不算证据** —— 启动命令形如
#   bash -c 'cd <root> && printf…> <state>/pm.pid.spawn && exec <agent> …'
# 那个 shell 的命令行里也有 agent 路径，但它还没 exec，不是 PM。
# （不排除它的话，启动窗口里会把 shell 报成 running:bash，进而跳过「正在启动」这个状态。）
team_proc_cmdline_is_bin() { # <pid> <可执行文件路径或名字> [已读到的 args（可选，闭掉两次读的竞态）]
  local pid="${1:-}" want="${2:-}" preraw="${3:-}" base args tok
  [ -n "$pid" ] && [ -n "$want" ] || return 1
  case "$want" in
    /*) base="$(basename "$want")" ;;
    *)  base="$want" ;;
  esac
  [ -n "$base" ] || return 1
  # M39：调用方（team_proc_is_agent_bin）已经读过一次命令行时就把快照传进来 —— 一次判定里读两次会让
  # `execve` 落在两次读之间时误判（第一次读还没看到排除标记、第二次读已经看到 agent 路径）。
  args="${preraw:-$(ps -o args= -p "$pid" 2>/dev/null | head -1)}"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  [ -n "$args" ] || return 1
  # M8.1：**我们自己的启动命令不算证据** —— harness 的命令行里就写着 spawn 文件路径
  # （`( printf "%s\n" "$BASHPID" > <state>/pm.pid.spawn`）：出现它就说明这个进程是那个
  # 「还没 exec 完的壳」，不是 PM。整串判断（而不是逐 token）：单引号引用被 `'\''` 拆开后，
  # token 可能以 `spawn'\''` 结尾，逐 token 的尾匹配会漏掉，而 harness 又是个活得很久的父 shell ——
  # 漏掉就会把一个永不退出的 pid 记成 PM（假存活）。
  case "$args" in *pm.pid.spawn*) return 1 ;; esac
  for tok in $args; do
    [ -n "$tok" ] || continue
    case "${tok##*/}" in
      "$base") return 0 ;;
    esac
  done
  return 1
}

# P217：这个 pid **自己正在执行** <bin> 吗 —— 判据是 argv[1]（`bash <agent>` 的语义就是「跑这个脚本」）。
# 与 team_proc_cmdline_is_bin 的分岔点正是 P103 的那条洞：那个问「命令行里**提到**它吗」
# （harness 的 `-lc '<agent>; :'`、启动壳的 `-s <agent>` 都只是提到），这个问「它**在跑**它吗」。
# 两个形状的 argv 前几个词几乎一样，唯一稳定的分界是**第二个词**：
#   bash /path/agent                     → argv[1] 就是它 = 在执行它（P217：算在跑）
#   bash --noprofile --norc -s /path/agent → argv[1] 是选项 = 只是提到它（P103：不算，绝不放回来）
# 为什么必须分开（P217 的现场）：`bash <agent>` 是脚本型 agent 被**直接当 pane 命令**起的形状
# （§41 夹具、人工在座位窗口里直接起 agent）。只认「直接子进程」会把它判成 exited，而判停的下一步
# 就是 `team resume` 的 respawn —— 那个误判会**杀掉一个正在干活的 agent**（比假活更贵）。
team_proc_executing_bin() { # <pid> <可执行文件路径或名字> [已读到的 args（可选）]
  local pid="${1:-}" want="${2:-}" preraw="${3:-}" base args argv1 rest
  [ -n "$pid" ] && [ -n "$want" ] || return 1
  case "$want" in
    /*) base="$(basename "$want")" ;;
    *)  base="$want" ;;
  esac
  [ -n "$base" ] || return 1
  args="${preraw:-$(ps -o args= -p "$pid" 2>/dev/null | head -1)}"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  [ -n "$args" ] || return 1
  # M7.2/M8.1 同款排除：启动壳与派单 harness 的命令行里也写着 agent 路径，但它们还没在跑它
  # （整串判断，理由同 team_proc_cmdline_is_bin 里那条注释）。
  case "$args" in *pm.pid.spawn*|*dispatch-*.spawn*) return 1 ;; esac
  read -r _ argv1 rest <<< "$args" || return 1
  [ -n "${argv1:-}" ] || return 1
  case "${argv1##*/}" in
    "$base") return 0 ;;
  esac
  return 1
}

# 这个 pid 是不是「本项目的 PM」的 CLI 进程？M8.1：身份按 **PM 的**可执行文件判定
# （team_pm_bin_path = TEAM_PM_BIN > TEAM_PM_CMD 首词 > TEAM_PI_BIN），不再按 worker adapter 的
# TEAM_AGENT_BIN/CMD —— 于是「worker 用 codex、PM 还是 pi」这种组合下，人工启动的 Pi PM 也认得出来，
# 而且 PM 的 CLI 不叫 pi 也算数（wrapper 脚本在 exec 掉自己之前也带着配置的名字；exec 之后靠 spawn 证据）。
team_proc_is_pm_bin() { # <pid>
  team_proc_cmdline_is_bin "${1:-}" "$(team_pm_bin_path 2>/dev/null || true)"   # 留：本机可能没这项能力，按回退走
}

# ---------------------------------------------------------------- PM 启动在飞行中（M7.2）
# 事故（M7.2）：从「决定启动」到「拿到启动证据」之间有一个窗口，窗口里的 pane 是一个正在跑启动命令的
# shell（cwd 在本项目里、命令行里带 agent 路径）——`team_pm_state` 那时只能报 `unknown`（或刚 respawn
# 完的 `unknown:tmux`）。于是**另一拍**（同一个 watchdog 窗口的巡检、人跑的 `team up`、并发的
# `watch --once`）把它当成「没有 PM」再拉起一次：`respawn-pane` 会**杀掉刚刚起来的那个 PM**，
# 配额日志也把一次启动记成两次（实测：24 行 agent argv、2 行 pm-restarts.log、1 个活着的 PM）。
# 所以启动前先落一枚「正在启动」标记：读到的每一拍都能区分「没有 PM」与「PM 正在起来」。
# 标记是**证据**不是锁：只有新鲜（TEAM_PM_START_WAIT + 5 秒内）才算数，过期的标记一律忽略；
# 读命令不写状态（M6.1 F28），清理只发生在启动路径里。
team_pm_starting_file() { printf '%s\n' "$TEAM_STATE_DIR/pm.pid.starting"; }

team_pm_starting_begin() { # [target]：落标记（epoch / 发起者 pid / 目标窗口）
  mkdir -p "$TEAM_STATE_DIR"
  printf '%s %s %s\n' "$(date +%s)" "$$" "${1:-$(team_pm_target)}" > "$(team_pm_starting_file)"
}

team_pm_starting_end() { rm -f "$(team_pm_starting_file)"; }

team_pm_starting_age() { # → 标记存在了多少秒（没有/不可解析 → 非 0）
  local f started
  f="$(team_pm_starting_file)"
  [ -f "$f" ] || return 1
  started="$(awk 'NR==1{print $1}' "$f" | tr -dc '0-9')"
  [ -n "$started" ] || return 1
  printf '%s\n' "$(( $(date +%s) - started ))"
}

# 有启动在飞行中吗？新鲜 **且** 是给当前 PM 窗口的标记才算（别的窗口的标记不该压住这一拍）。
team_pm_starting() {
  local f want age limit
  f="$(team_pm_starting_file)"
  [ -f "$f" ] || return 1
  want="$(awk 'NR==1{print $3}' "$f")"
  [ -z "$want" ] || [ "$want" = "$(team_pm_target)" ] || return 1
  age="$(team_pm_starting_age)" || return 1
  limit=$(( ${TEAM_PM_START_WAIT:-6} + 5 ))
  [ "$age" -le "$limit" ] || return 1
  return 0
}

# pane_pid 本身或它的直接子进程里，第一个满足 <谓词函数> 的 pid（谓词按可执行文件身份判定）。
# <scope>（P210）：all（默认）= 历史口径（pane_pid 自己 + 直接子进程）；children = 只看直接子进程。
# children 给「前台是 shell 的 worker 窗口」用：那时 pane_pid 自己的命令行不是 agent 证据
# （启动壳里写着 agent 路径、遗体 pane 的号还可能已被回收给别的进程），见 team_agent_alive_in_pane。
# M37：worker 存活（team_pane_agent_pid）与 M6.5 的 PM 存活（team_pm_pane_agent_pid）共用这条扫描 ——
# 「同源」是字面意义上的同一份代码，不是两句长得像的注释。为什么必须是进程树而不是
# pane_current_command：真干活的 CLI 常常是 pane shell 的子进程（前台名显示 bash，见 team_proc_is_agent_bin）。
team_pane_proc_tree_pid() { # <session:window> <谓词函数> [all|children]
  local target="${1:-}" pred="${2:-}" scope="${3:-all}" pane p
  [ -n "$target" ] && [ -n "$pred" ] || return 1
  # list-panes 而不是 display-message：窗口名写错/窗口已消失时 display-message 会**静默回退到当前窗口**
  # （实测 `-t teamsmith:nope-window` 返回当前窗口的 pane_pid 且 rc=0），探活会拿到别的窗口的进程 ——
  # 「证明」不能带这种回声。list-panes 找不到窗口就报错、没有输出 → 失败关闭（非 0）。
  pane="$(team_tmux list-panes -t "$target" -F '#{pane_active} #{pane_pid}' 2>/dev/null | awk '$1 == "1" { print $2; exit }')"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  [ -n "$pane" ] || pane="$(team_tmux list-panes -t "$target" -F '#{pane_pid}' 2>/dev/null | head -1)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  [ -n "$pane" ] || return 1
  team_sampled_pane_proc_tree_pid "$pane" "$pred" "$scope"
}

team_sampled_pane_proc_tree_pid() { # <sampled pane pid> <predicate> <all|children>
  local pane="$1" pred="$2" scope="$3" p
  if [ "$scope" != "children" ]; then
    "$pred" "$pane" && { printf '%s\n' "$pane"; return 0; }
  fi
  for p in $(ps -o pid= --ppid "$pane" 2>/dev/null | tr -d ' '); do   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    "$pred" "$p" && { printf '%s\n' "$p"; return 0; }
  done
  return 1
}

# 窗口里跑着配置的 PM CLI 的那个 pid（pane_pid 本身，或它的直接子进程；都没命中 → 非 0）
team_pm_pane_agent_pid() { # <session:window>
  team_pane_proc_tree_pid "${1:-}" team_proc_is_pm_bin
}

# missing | idle:<cmd> | running:<cmd> | foreign:<cmd> | unknown:<cmd>
#   running = **证明**是本项目的 PM（记录的 pid 活着且在本项目，或窗口里的进程就是配置的 agent）
#   idle    = 空提示符（可以安全地 respawn 成 PM）
#   foreign = 占用者 cwd 不属于本项目（up 默认不覆盖）
#   unknown = 占用者 cwd 在本项目里、但不是我们的 agent（刚建好的空窗 / sleep / 编辑器 / tmux 瞬态）
team_pm_state() {
  team_pm_window_exists || { printf 'missing'; return 0; }
  local target cmd pane pid cwd apid
  target="$(team_pm_target)"
  cmd="$(team_pane_cmd "$target")"
  pane="$(team_tmux display-message -p -t "$target" '#{pane_pid}' 2>/dev/null | head -1)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  pid="$(team_pane_proc_pid "$target" 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  # ① 归属：占用者不在本项目里 → foreign（先判，绝不给别的项目的进程发「PM 在运行」的证书）
  for pid in ${pid:-} ${pane:-}; do
    [ -n "$pid" ] || continue
    cwd="$(team_proc_cwd "$pid" 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    if [ -n "$cwd" ] && ! team_cwd_in_project "$cwd"; then
      printf 'foreign:%s' "${cmd:-unknown}"; return 0
    fi
  done
  # ② 我们自己启动过，而且它还活着、还在本项目里
  if team_pm_pid_live; then printf 'running:%s' "$(team_pm_recorded_pid)"; return 0; fi
  # ③ 有启动在飞行中（标记新鲜）：不是「证明在跑」，但**必须**压住第二次拉起
  #    （放在窗口证据之前：启动命令自己的命令行里就提到 agent 路径，没 exec 完的启动不能算 running；
  #      放在空提示符之前：启动中的 pane 也不能被当成空提示符）
  if team_pm_starting; then printf 'starting:%ss' "$(team_pm_starting_age)"; return 0; fi
  # ④ 人工启动的 PM：窗口里的进程就是配置的 agent 可执行文件（cwd 已在上面的归属校验里过）
  apid="$(team_pm_pane_agent_pid "$target" 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  if [ -n "$apid" ]; then
    cwd="$(team_proc_cwd "$apid" 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    [ -n "$cwd" ] && team_cwd_in_project "$cwd" && { printf 'running:%s' "${cmd:-agent}"; return 0; }
  fi
  # ⑤ 空提示符：可以安全地替换成 PM
  if team_is_shell_cmd "$cmd" && ! team_pane_busy "$target"; then printf 'idle:%s' "${cmd:-shell}"; return 0; fi
  # ⑥ 本项目里的非 agent 占用者：不是 PM，也就不能压制启动
  printf 'unknown:%s' "${cmd:-unknown}"
}

# 只有 running 才算「PM 在跑」：starting:/unknown:/foreign: 都不是 PM（否则就会出现 M6.5 那个假存活）。
# 注意 starting 的用法：它不是存活，但**也不能**被当成「没有 PM」而再拉一个（那会杀掉刚起来的 PM）。
team_pm_alive() {
  case "$(team_pm_state)" in running:*) return 0 ;; *) return 1 ;; esac
}

# 这一拍凭什么说 PM 是这个状态（M7.2：拉起/不拉起的决策必须能说出证据；日志和状态视图共用）
team_pm_evidence() { # [state]
  local st="${1:-$(team_pm_state)}" f want age
  case "$st" in
    running:*)
      if team_pm_pid_live; then
        printf 'state/pm.pid=%s（proof=%s）' "$(team_pm_recorded_pid)" "$(team_pm_proof || echo '?')"
      else
        printf 'PM 窗口里的进程=%s（argv 命中配置的 PM CLI）' "${st#running:}"
      fi ;;
    starting:*)
      f="$(team_pm_starting_file)"
      want="$(awk 'NR==1{print $3}' "$f" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
      age="$(team_pm_starting_age || echo '?')"
      printf 'state/pm.pid.starting（%ss 前由 pid %s 发起，target=%s）' \
        "$age" "$(awk 'NR==1{print $2}' "$f" 2>/dev/null || echo '?')" "${want:-?}" ;;   # 留：查不到=空答案（不是故障）
    idle:*)    printf 'PM 窗口是空提示符（cmd=%s）' "${st#idle:}" ;;
    unknown:*) printf 'PM 窗口里是项目内非 agent 进程（cmd=%s，cwd=%s）' \
                 "${st#unknown:}" "$(team_pane_cwd "$(team_pm_target)" 2>/dev/null || echo '?')" ;;   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    foreign:*) printf 'PM 窗口被不属于本项目的进程占用（cmd=%s，cwd=%s）' \
                 "${st#foreign:}" "$(team_pane_cwd "$(team_pm_target)" 2>/dev/null || echo '?')" ;;   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    *)         printf 'PM 窗口不存在' ;;
  esac
}

# 待办那一行能不能说「PM 未在跑：pulse 会拉起」：只有真的会拉起才能印
# （M7.2：同一拍里 PM 行说「在跑/正在启动」而待办行说「会拉起」是自相矛盾）
team_pm_pending_suffix() { # <state>
  case "${1:-}" in
    running:*)  printf '' ;;
    starting:*) printf '（PM 正在启动：pulse 不重复拉起）' ;;
    foreign:*)  printf '（PM 窗口被别的项目占用：pulse 不覆盖）' ;;
    missing|missing:*) if [ "$TEAM_PULSE_REBUILD_TMUX" = "1" ]; then
                 printf '（PM 窗口不存在：pulse 会重建并拉起）'
               else
                 printf '（PM 窗口不存在：需要人工 %s up）' "$TEAM_CLI"
               fi ;;
    *)          printf '（PM 未在跑：pulse 会拉起）' ;;
  esac
}

# ---------------------------------------------------------------- worker 存活（M37）：与 PM 判据同源，看进程树
# 事故（2026-09-19 实测两次假告警）：worker 窗口的 `pane_current_command` 报 `bash`，而真在干活的是它的
# 子进程 pi（pane_pid=bash └─ pi）。旧判据只看「pane 忙不忙」（team_pane_busy，走 pane_current_command
# + 进程组），于是把正在干活的 dev / dev2 说成「停了」——pulse 的「停了的 agent」两次误报，
# roster / ps / digest 也把人看成 idle。pane_current_command 只是**旁证**，不是身份证明。
#
# 判据与 M6.5 的 PM 存活是同一套（#1057：是「证明」而不是「猜」）：
#   pane_pid **本身或它的直接子进程**的命令行里出现配置的 agent 可执行文件
#   （TEAM_AGENT_BIN > TEAM_AGENT_CMD 首词 > TEAM_PI_BIN，解析见 team_agent_bin_path），
#   且该进程 cwd 在本项目内（含它的 worktree）。缺任一 → 非 0：报告「没证据」，不猜。
# P210 起对 worker 这一侧再加两道（裸 shell 的 pane 不算在跑：遗体 pane 的号会被回收、前台是
# shell 时 pane_pid 自己的命令行不算证据）；P217 把第二道补准（「在执行 agent」= argv[1] 就是它，
# 也算证据；只有「命令里提到它」不算）—— 三道都在 team_agent_alive_in_pane，扫描仍只有这一份。
# 放在 common.sh 是因为 team_pending_counts（digest / pulse 的「停了的 agent」、面板待办）与
# roster / resume / 面板 agents 块共用它 —— 各写一份就是下一个假告警的温床。
team_proc_is_agent_bin() { # <pid>
  local args
  # 我们自己的派单 harness（M4.3 B / M8.2）命令行里就写着 agent 可执行文件，但它还没 exec 出 agent：
  # 不算证据（PM 侧的对应物是 team_proc_cmdline_is_bin 里的 pm.pid.spawn 排除）。
  args="$(ps -o args= -p "${1:-}" 2>/dev/null | head -1)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  case "$args" in *dispatch-*.spawn*) return 1 ;; esac
  # M39：把同一次读到的快照传下去（同一次判定只读一次命令行）。
  team_proc_cmdline_is_bin "${1:-}" "$(team_agent_bin_path 2>/dev/null || true)" "$args"   # 留：本机可能没这项能力，按回退走
}

# 窗口里跑着配置的 agent CLI 的那个 pid（pane_pid 本身，或它的直接子进程；都没命中 → 非 0）
team_pane_agent_pid() { # <session:window>
  team_pane_proc_tree_pid "${1:-}" team_proc_is_agent_bin
}

# P36（C）：`team up` 启动前的**只读**探测 —— 同一个 cwd 里是否已经有活着的 PM CLI 进程。
# 为什么需要：PM 默认 `-c`（按 cwd 找本目录上一个会话，见 team_pm_pi_args），而 init 恰恰是在项目根
# 跑的那场对话 —— 它若还没退出，`up` 用 -c 会让两个进程继同一个会话文件（双写，历史可能互相覆盖）。
# 判据与 M6.5 的存活判定**无关**（不碰 team_pm_state / team_pm_alive）：/proc/<pid>/cwd 的解析结果
# 等于 <dir>，且 argv 命中 PM 的可执行文件（team_proc_cmdline_is_bin 已排除我们自己的启动 harness）。
team_pm_other_sessions_in_dir() { # <dir> → 该目录里活着的 PM CLI 进程 pid（每行一个）
  local dir="${1:-}" want bin base p args cwd
  [ -n "$dir" ] || return 0
  want="$(cd "$dir" 2>/dev/null && pwd -P)" || want="$dir"   # 留：查不到=空答案（不是故障）
  bin="$(team_pm_bin_path 2>/dev/null || true)"   # 留：本机可能没这项能力，按回退走
  [ -n "$bin" ] || return 0
  base="$(basename "$bin")"
  # 一次 ps 先把绝大多数进程筛掉，只对命令行里出现该 basename 的 pid 读 /proc（否则每个 pid 都要 fork）。
  # args 快照从这一次读传给 team_proc_cmdline_is_bin（M39：一次判定只读一次命令行，闭竞态）。
  ps -ww -eo pid=,args= 2>/dev/null | while read -r p args; do   # 留：本机可能没这项能力，按回退走
    [ -n "$p" ] || continue
    case " $args " in *"$base"*) ;; *) continue ;; esac
    team_proc_cmdline_is_bin "$p" "$bin" "$args" || continue
    cwd="$(team_proc_cwd "$p" 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    [ -n "$cwd" ] && [ "$cwd" = "$want" ] && printf '%s\n' "$p"
  done
  return 0
}

# 窗口里**证明**跑着配置的 worker agent：进程树命中 + cwd 在本项目内（缺证据 → 非 0）。
# P210（判据收紧）：**裸 shell 的 pane 不算在跑**。两条，都是「不许把不是证据的东西当证据」：
#   ① 遗体 pane（pane_dead=1）→ 不在跑。`pane_pid` 是**过期的号**：进程已经退出，内核会把号回收给
#      别的进程（本机 pid 空间 4M、实测 churn ~2 万/分钟 → 几小时内必定回收）。回收到的那个进程
#      命令行里出现 agent 可执行文件时，旧判据会把一个**没有进程的 pane** 说成「在跑」——
#      2026-10-03→04 的 P103 就是这样被静默漏掉一天的：dev-bob 的 pane 已是遗体，pulse 每 15 分钟
#      算一次「无待办」，PM 26 小时没被叫醒（P103 报告在看板上 wip、席位记录着任务）。
#   ② 前台命令是**裸 shell**（bash/sh/zsh…）→ pane_pid 「命令行里提到 agent」不算证据，只认它的
#      **直接子进程**。M37 的承诺不变（不许误杀）：真干活的 agent 就是 pane shell 的直接子进程 ——
#      dispatch 的 harness 正是「bash 父 + agent 子」（旧判据在启动壳/遗留壳的 argv 里读到 agent 路径
#      就会假活）。
# P217（判据补准，不是放宽）：② 的判词曾是「pane_pid 自己的命令行一概不算」，把**真的在执行 agent**
# 的那一种形状（`bash <agent>`，argv[1] 就是 agent）也一起否掉了 —— §41 的夹具与人工在座位窗口里
# 直接起脚本型 agent 都是这个形状，读成 exited 之后 resume 会把一个活着的 agent 重新 respawn 掉。
# 现在这一支分两步：pane_pid **在执行**那个 agent（team_proc_executing_bin，argv[1] 逐词相等）→
# 算证据；否则才退回「只看直接子进程」。P103 的洞照旧堵着：那条假活是 `-s <agent>`（argv[1] 是选项），
# 不属于「在执行」。
team_agent_alive_in_pane() { # <session:window> [--identity] → optional PID and tmux identity from the live proof
  local target="${1:-}" identity="${2:-}" facts pane dead cmd pid cwd pane_id session_id server socket
  [ -n "$target" ] || return 1
  # An exiting window may leave no sample.
  facts="$(team_pane_facts "$target" "$identity")" || return 1
  read -r pane dead cmd pane_id session_id server <<< "${facts%%$'\t'*}"
  socket="${facts#*$'\t'}"
  [ -n "$pane" ] || return 1
  [ "$dead" = "1" ] && return 1
  if team_is_shell_cmd "$cmd"; then
    # P217：前台是 shell 时，pane_pid **自己**可能就在执行 agent（`bash <agent>`，argv[1] 是它）。
    # 先问这一条（逐词相等，不是「整串里提到」），不成立才退回「只看直接子进程」。
    if team_proc_executing_bin "$pane" "$(team_agent_bin_path 2>/dev/null || true)"; then   # 留：本机可能没这项能力，按回退走
      pid="$pane"
    else
      pid="$(team_sampled_pane_proc_tree_pid "$pane" team_proc_is_agent_bin children)" || return 1
    fi
  else
    pid="$(team_sampled_pane_proc_tree_pid "$pane" team_proc_is_agent_bin all)" || return 1
  fi
  cwd="$(team_proc_cwd "$pid")" || return 1
  [ -n "$cwd" ] && team_cwd_in_project "$cwd" || return 1
  if [ "$identity" = --identity ]; then
    printf '%s\t%s\t%s\t%s\t%s\n' "$pid" "$pane_id" "$session_id" "$server" "$socket"
  fi
}

# ---------------------------------------------------------------- 孤儿席位进程普查（P276 · change: orphan-visibility）
# 事故（2026-10-15，PM 实测）：机器 OOM 之后本项目的席位进程全没了，同机**其他项目**留下一批孤儿 Pi
# 进程——tmux 窗口已死（`tmux list-panes` 找不到），进程还活着、各自占 0.2–0.6 GB，合计约 4 GB。它们
# 对使用者是**不可见**的：窗口没了、`team status`/`team resume` 也看不到（存活判据 `team_agent_alive_in_pane`
# 是**按窗口**的：没有窗口 = 看不到 = 不计数），但内存被占着，直接加剧下一次 OOM。
#
# 这一节补一条**从主机侧**看的读数（合同：openspec/changes/orphan-visibility/specs/seat-visibility/spec.md）：
#   · 不经过 tmux 枚举，直接读 `/proc`；身份从进程**自己**的 environ 读（TEAM_MAIN_ROOT/TEAM_ROOT），
#     形状复用 team_agent_bin_path / team_pm_bin_path —— 「普查说它是席位」与「存活判据说它在跑」用的
#     是**同一个**定义（各写一份就是下一个假告警的温床）。
#   · 孤儿 = **没有活着的 pane**，且按进程**自己那个** tmux server 判（pane id 每 server 唯一：拿默认
#     server 的 pane 表比对别的 socket，会把活着的席位判成孤儿）；server 查询不到 → **未判定**，绝不猜。
#   · 只读：不发信号、**不写任何文件**（因此这里不调 team_state_dir——那个函数会 mkdir）。
#   · 有界：一次 ps 先把绝大多数进程筛掉，读不到的条目一律跳过，绝不让调用命令失败。
team_orphan_proc_root() { printf '%s\n' "${TEAM_ORPHAN_PROC_ROOT:-/proc}"; }

team_orphan_proc_dir() { printf '%s\n' "$(team_orphan_proc_root)/${1:-}"; }

team_orphan_norm_path() { # <path> → 物理路径（解析不到就原样）
  local p="${1:-}"
  [ -n "$p" ] || return 1
  readlink -f -- "$p" 2>/dev/null || printf '%s\n' "$p"   # 留：查不到=空答案（不是故障）
}

# 命令行快照（空格连接）。这也是夹具接缝的一环：夹具根里的进程不是真进程，`ps -p` 读不到它们，
# 所以普查**自己**读 argv，再把快照传给 team_proc_cmdline_is_bin（同 M39 的既有做法）。
team_orphan_read_cmdline() { # <pid> → args；读不到/空命令行 → 非 0
  local f raw
  f="$(team_orphan_proc_dir "${1:-}")/cmdline"
  [ -r "$f" ] || return 1
  raw="$(tr '\0' ' ' < "$f")" || return 1
  raw="${raw% }"
  [ -n "$raw" ] || return 1
  printf '%s\n' "$raw"
}

# 环境快照（每行一个 KEY=VAL；bash 存不了 NUL，所以先 tr）。
# 「读不到」（权限拒绝 / 条目中途消失 / 悬空软链）→ 非 0：调用方**跳过**，绝不猜它的身份。
# 「空环境」（读得到但一个键都没有）→ 空文本、rc 0：它是**身份为空**的同形状进程，只计数、不点名。
team_orphan_read_environ() { # <pid> → 环境文本；读不到 → 非 0
  local f
  f="$(team_orphan_proc_dir "${1:-}")/environ"
  [ -r "$f" ] || return 1
  # P366：`[ -r ]`（access(2)）与真正的读**不是同一道门**。容器 `--pid=host` 下两者差得很远（实测一次全扫：
  # access 答「可读」600 条，其中 599 条真读被拒），宿主上也有同形状的进程（非 dumpable 的同 uid 进程）。
  # 读放在子 shell 里、把内核/shell 的报错收进**这条判定本身**：读不到 → rc≠0（身份未知，调用方跳过、
  # 不猜身份），stdout/stderr 一个字节都不多；读得到时 stdout 与改动前逐字节相同（子 shell 只透传，
  # 不缓冲、不改写）。诊断由**返回值**承担，不许让 shell 的报错顶替读数。
  ( tr '\0' '\n' < "$f" ) 2>/dev/null || return 1
  return 0
}

# 进程自己的启动时刻（epoch 秒）= /proc/<pid>/stat 的第 22 字段（starttime，tick）+ 内核 btime。
# 读不到（或字段不是数）→ 非 0：读数里**不写**启动时间，绝不填 0/占位。
team_orphan_start_epoch() { # <pid> → epoch 秒；读不到 → 非 0
  local dir stat rest start btime statf clk
  dir="$(team_orphan_proc_dir "${1:-}")"
  [ -r "$dir/stat" ] || return 1
  stat="$(cat "$dir/stat")" || return 1
  # comm 字段可能含空格与括号 → 从**最后一个** `) ` 之后切（字段 3 起），starttime 就是第 20 个
  case "$stat" in *') '*) ;; *) return 1 ;; esac
  rest="${stat##*) }"
  start="$(printf '%s\n' "$rest" | awk '{print $20}')"
  case "$start" in ''|*[!0-9]*) return 1 ;; esac
  statf="$(team_orphan_proc_root)/stat"
  btime="$(awk '/^btime /{print $2; exit}' "$statf" 2>/dev/null || true)"   # 留：本机可能没这项能力，按回退走
  [ -n "$btime" ] || btime="$(awk '/^btime /{print $2; exit}' /proc/stat 2>/dev/null || true)"   # 留：本机可能没这项能力，按回退走
  case "$btime" in ''|*[!0-9]*) return 1 ;; esac
  clk="$(getconf CLK_TCK 2>/dev/null || true)"   # 留：本机可能没这项能力，按回退走
  case "$clk" in ''|*[!0-9]*) clk=100 ;; esac
  [ "$clk" -gt 0 ] || clk=100
  printf '%s\n' "$(( btime + start / clk ))"
}

# 常驻内存 VmRSS（MB，整数）。读不到 → 非 0（读数里写 `-`，不编造）。
team_orphan_rss_mb() { # <pid> → MB；读不到 → 非 0
  local f kb
  f="$(team_orphan_proc_dir "${1:-}")/status"
  [ -r "$f" ] || return 1
  kb="$(awk '/^VmRSS:/{print $2; exit}' "$f")"
  case "$kb" in ''|*[!0-9]*) return 1 ;; esac
  printf '%s\n' "$(( kb / 1024 ))"
}

# 席位名：由进程自己的 TEAM_ROOT 相对**该项目**的工作树目录推出（PM 在主检出里 → PM 窗口名）。
team_orphan_seat_name() { # <项目 main root> <进程 TEAM_ROOT>
  local mr="${1:-}" r="${2:-}" wt
  [ -n "$mr" ] && [ -n "$r" ] || { printf '%s\n' '-'; return 0; }
  wt="$mr/${TEAM_WORKTREES_DIR:-.worktrees}"
  case "$r" in
    "$wt"/*) r="${r#"$wt"/}"; printf '%s\n' "${r%%/*}" ;;
    "$mr")   printf '%s\n' "${TEAM_PM_WINDOW:-pm}" ;;
    *)       printf '%s\n' "$(basename -- "$r")" ;;
  esac
}

# 本项目的**已提交派单记录**里的任务（state/<seat>.env）。这是「记录里的任务」，不是「它现在在干什么」——
# 记录可能比进程新（席位被重派过），所以读数必须标明来源。身份不明/别的项目没有记录可读 → 空。
# **直接读，不调 team_state_dir**（那个函数会 mkdir：普查是只读的）。
team_orphan_record_task() { # <seat> → task 值（读不到 → 空）
  local f v
  [ -n "${TEAM_STATE_DIR:-}" ] && [ -n "${1:-}" ] || return 0
  f="$TEAM_STATE_DIR/$1.env"
  [ -f "$f" ] || return 0
  v="$(grep -s '^task=' "$f" | head -1 | cut -d= -f2- || true)"   # 留：没有这个键=空答案（grep 的 1 不是故障）
  printf '%s\n' "$v"
}

# 进程自己那个 tmux server 的 pane 集合（`TMUX` 的第一段就是 socket 路径）。
# 查询不到（socket 没了 / tmux 不在 / 查询失败）→ 非 0：调用方判「未判定」，**绝不**当成孤儿。
team_orphan_server_panes() { # <socket> → pane id（每行一个）；查询不到 → 非 0
  local sock="${1:-}" out
  [ -n "$sock" ] || return 1
  command -v tmux >/dev/null 2>&1 || return 1
  out="$(tmux -S "$sock" list-panes -a -F '#{pane_id}' 2>/dev/null)" || return 1   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  printf '%s\n' "$out"
}

# 孤儿判据（合同 §2）：TMUX_PANE 为空 → 孤儿；否则拿它比对**它自己那个 socket** 的 pane 集合。
# 三条禁令：不许问「是不是当前窗口的 pane」、不许问「是不是本项目的窗口」、不许拿别的 server 的
# pane 表比对（pane id 每 server 唯一）。
team_orphan_judge() { # <TMUX> <TMUX_PANE> → orphan|live|unjudged
  local tmx="${1:-}" pane="${2:-}" sock panes
  if [ -z "$pane" ]; then printf 'orphan\n'; return 0; fi
  [ -n "$tmx" ] || { printf 'unjudged\n'; return 0; }
  # TMUX = <socket>,<server pid>,<session index> → 第一段就是那个 server 的 socket
  sock="${tmx%%,*}"
  if ! panes="$(team_orphan_server_panes "$sock")"; then printf 'unjudged\n'; return 0; fi
  case $'\n'"$panes"$'\n' in *$'\n'"$pane"$'\n'*) printf 'live\n' ;; *) printf 'orphan\n' ;; esac
}

# 候选进程（pid + argv 快照）：真 /proc 用**一次** `ps -eo pid=,args=` 先筛，夹具根直接枚举条目
# （夹具里的进程不是真进程，ps 看不到它们）。这里只按 basename 做**粗筛**（子串，不要求两侧有空格：
# 席位进程的 argv[0] 常常是**全路径**，` pi ` 那种写法会把它们全漏掉）——精确判据在
# team_orphan_record_for 里用 team_proc_cmdline_is_bin 做。粗筛多留几个没关系（多一次便宜的比较），
# 漏掉一个就是一次真实的不可见（本任务要修的就是这个）。
team_orphan_candidates() { # 每行 pid<TAB>args
  local root base_a base_p p args d
  root="$(team_orphan_proc_root)"
  base_a="$(basename -- "$(team_agent_bin_path 2>/dev/null || true)")"   # 留：本机可能没这项能力，按回退走
  base_p="$(basename -- "$(team_pm_bin_path 2>/dev/null || true)")"   # 留：本机可能没这项能力，按回退走
  [ -n "$base_a" ] || base_a='pi'
  [ -n "$base_p" ] || base_p="$base_a"
  if [ "$root" = "/proc" ]; then
    ps -ww -eo pid=,args= 2>/dev/null | while read -r p args; do   # 留：本机可能没这项能力，按回退走
      [ -n "$p" ] || continue
      case "$args" in *"$base_a"*|*"$base_p"*) ;; *) continue ;; esac
      printf '%s\t%s\n' "$p" "$args"
    done
    return 0
  fi
  for d in "$root"/*/; do
    [ -d "$d" ] || continue
    p="$(basename -- "${d%/}")"
    case "$p" in ''|*[!0-9]*) continue ;; esac
    args="$(team_orphan_read_cmdline "$p" 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    [ -n "$args" ] || continue
    case "$args" in *"$base_a"*|*"$base_p"*) ;; *) continue ;; esac
    printf '%s\t%s\n' "$p" "$args"
  done
}

# 一次解析普查要用的常量（agent/PM 可执行文件 + 本项目 main root）。census 与 reap 共用，
# 所以「普查说它是席位」与「清理前复验说它是席位」用的是同一个定义。
team_orphan_ctx_init() {
  TEAM_ORPHAN_AGENT_BIN="$(team_agent_bin_path 2>/dev/null || true)"   # 留：本机可能没这项能力，按回退走
  TEAM_ORPHAN_PM_BIN="$(team_pm_bin_path 2>/dev/null || true)"   # 留：本机可能没这项能力，按回退走
  TEAM_ORPHAN_SELF_MAIN="$(team_orphan_norm_path "${TEAM_MAIN_ROOT:-}" 2>/dev/null || printf '%s' "${TEAM_MAIN_ROOT:-}")"   # 留：查不到=空答案（不是故障）
}

# 形状判据：命令行命中本项目的 agent 或 PM 可执行文件（与 team_proc_is_agent_bin / team_proc_is_pm_bin
# **同一套**定义，不新造第二套）。两处排除必须带上，否则派单/启动 harness 会被算成席位（P103 的旧形状）：
#   · pm.pid.spawn / dispatch-*.spawn —— 「还没 exec 出 agent 的那个壳」（team_proc_cmdline_is_bin 与
#     team_proc_is_agent_bin 各自的既有排除，这里用同一份 args 快照一次做全）。
team_orphan_shape_match() { # <pid> <args 快照>
  local pid="${1:-}" args="${2:-}"
  case "$args" in *pm.pid.spawn*|*dispatch-*.spawn*) return 1 ;; esac
  team_proc_cmdline_is_bin "$pid" "$TEAM_ORPHAN_AGENT_BIN" "$args" && return 0
  team_proc_cmdline_is_bin "$pid" "$TEAM_ORPHAN_PM_BIN" "$args"
}

# 判定**一个**进程并输出**一条**记录：pid<TAB>kind<TAB>seat<TAB>task<TAB>start<TAB>rss<TAB>judge
#   kind  own    = 进程自己的 TEAM_MAIN_ROOT 就是本项目（可点名、可清理）
#         foreign= 身份属于别的项目（只计数：pid/项目名/席位名/路径**一律不打印**）
#         anon   = 同形状但没有身份（只计数）
#   judge orphan = 没有活着的 pane（孤儿）；live = pane 还活着；unjudged = server 查询不到（不猜）
#   start/rss 读不到写 `-`（绝不填 0）；task 为空写 `-`（它是**记录里**的任务，来源见 team_orphan_record_task）。
# 非 0 = **不是席位形状**或**身份读不到**（调用方跳过：不猜、不计数——未知不是空）。
team_orphan_record_for() { # <pid> <argv 快照>
  local pid="${1:-}" args="${2:-}" envtext line mr r tmx tpane kind seat task start rss judge nmr nr
  [ -n "$pid" ] && [ -n "$args" ] || return 1
  case "$pid" in ''|*[!0-9]*) return 1 ;; esac
  [ -n "${TEAM_ORPHAN_AGENT_BIN+x}" ] || team_orphan_ctx_init
  # 身份只能从进程自己的 environ 读；读不到 → 跳过（既不点名也不计数：它的身份是**未知**，不是空）
  envtext="$(team_orphan_read_environ "$pid")" || return 1
  mr=''; r=''; tmx=''; tpane=''
  while IFS= read -r line; do
    case "$line" in
      TEAM_MAIN_ROOT=*) mr="${line#TEAM_MAIN_ROOT=}" ;;
      TEAM_ROOT=*)      r="${line#TEAM_ROOT=}" ;;
      TMUX=*)           tmx="${line#TMUX=}" ;;
      TMUX_PANE=*)      tpane="${line#TMUX_PANE=}" ;;
    esac
  done <<< "$envtext"
  # 形状：命令行命中本项目配置的 agent 或 PM 可执行文件（复用既有解析，不新造第二套）
  team_orphan_shape_match "$pid" "$args" || return 1
  judge="$(team_orphan_judge "$tmx" "$tpane")"
  start="$(team_orphan_start_epoch "$pid" 2>/dev/null || true)"; [ -n "$start" ] || start='-'   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  rss="$(team_orphan_rss_mb "$pid" 2>/dev/null || true)";       [ -n "$rss" ] || rss='-'   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  seat='-'; task='-'
  if [ -n "$mr" ] && [ -n "$r" ]; then
    nmr="$(team_orphan_norm_path "$mr" 2>/dev/null || printf '%s' "$mr")"   # 留：查不到=空答案（不是故障）
    if [ -n "$TEAM_ORPHAN_SELF_MAIN" ] && [ "$nmr" = "$TEAM_ORPHAN_SELF_MAIN" ]; then
      kind='own'
      nr="$(team_orphan_norm_path "$r" 2>/dev/null || printf '%s' "$r")"   # 留：查不到=空答案（不是故障）
      seat="$(team_orphan_seat_name "$TEAM_ORPHAN_SELF_MAIN" "$nr")"
      task="$(team_orphan_record_task "$seat")";        [ -n "$task" ] || task='-'
    else
      kind='foreign'
    fi
  else
    kind='anon'
  fi
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$pid" "$kind" "$seat" "$task" "$start" "$rss" "$judge"
}

# 普查本体（只读、有界）：枚举候选 → 逐个判定。
team_orphan_census() {
  [ "${TEAM_ORPHAN_SCAN:-1}" = "1" ] || return 0
  local root pid args
  root="$(team_orphan_proc_root)"
  [ -d "$root" ] || return 0
  team_orphan_ctx_init
  while IFS=$'\t' read -r pid args; do
    [ -n "$pid" ] || continue
    team_orphan_record_for "$pid" "$args" || true   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  done < <(team_orphan_candidates)
  return 0
}

team_agent_window_exists() { # <agent> → 0/1：只看窗口存在（与存活区分：窗口在但 agent 退了）
  local w; w="$(team_state_get "$1" window "$1")"
  team_tmux_has_window "$TEAM_SESSION" "$w"
}

team_agent_live() { # <agent> → 0/1：窗口存在**且**里面证明确实跑着配置的 agent（M37）
  local w; w="$(team_state_get "$1" window "$1")"
  team_tmux_has_window "$TEAM_SESSION" "$w" || return 1
  team_agent_alive_in_pane "$TEAM_SESSION:$w"
}

team_pm_prompt() { # PM 开场/恢复提示词（模板在 skill 内，可随 skill 升级）
  local tmpl="$TEAM_SKILL_DIR/templates/pm-prompt.md.tmpl"
  if [ ! -f "$tmpl" ]; then
    printf '你是 %s 的 PM。工具：bash %s/scripts/team help；开局先查 `team pulse status`、`team digest` 和只读的 `team inbox`。按 see= 读原文。合并通知用只读的 `team inbox <agent> --detail` 定位日志、核数量，再读 $TEAM_STATE_DIR/notify.log 或 notify.log.1 中对应原文。缺原文不确认该箱。处理完一箱未读后单独用 `team inbox <agent> --ack` 确认该箱，pm 为自己的箱。检查确认输出，后来消息也要读原文并处理。以项目记录为准，答现行决定前重读最新依据。只对已核实的未完任务用 `team resume --agent <agent>` 续办。自主 Agent 实测只在已授权且实际隔离已核的一次性容器内进行，由非实施者独立核实实际输入、动作、结果与影响，PM 先定范围、停止和存证责任并核证，不代跑；范围、隔离或独立存证不明就停止，不在宿主补做。日常页：%s/SKILL.md；唯一方法：%s/references/workflows.md §E；缺页不搜索同名替代或安装，只停缺乏依据的工作。先保存必要原件，每次用完及时处理本人临时材料；关闭前逐份核候选、合并及额外副本的权限、项目、对象、创建者、占用、待收结果、存证、后续需要及暂存、未暂存、未跟踪或忽略的独有内容；年龄、强删提示和关闭都不是证明。只在确认后按项目办法正常非强制清理，不按名字批删、不删分支、正式记录、他人或长期人员目录；不确定就保留并在交接中写明位置、原因、责任人与释放条件。\n' \
      "$TEAM_PROJECT" "$TEAM_SKILL_DIR" "$TEAM_SKILL_DIR" "$TEAM_SKILL_DIR"
    return 0
  fi
  team_render_workflow "${TEAM_SPEC_WORKFLOW:-openspec}" "$tmpl" \
    "PROJECT=$TEAM_PROJECT" "MAIN_ROOT=$TEAM_MAIN_ROOT" "SKILL_DIR=$TEAM_SKILL_DIR" \
    "DOCS_DIR=$TEAM_DOCS_DIR" "DOCS_ABS=$TEAM_DOCS_ABS" "STATE_DIR=$TEAM_STATE_DIR" "CONFIG=$TEAM_CONFIG" \
    "SESSION=$TEAM_SESSION" "PM_WINDOW=$TEAM_PM_WINDOW" \
    "AGENTS=$(team_agents | tr '\n' ' ')" "GATES=${TEAM_GATES:-<未配置>}" \
    "PROTECTED_BRANCH=$TEAM_PROTECTED_BRANCH" "WORKTREES_DIR=$TEAM_WORKTREES_DIR"
}

# P36（A）：`team up --fresh-pm` 的「这一次启动新开会话」。口径与 dispatch/resume 的 `--fresh` 同族：
# **只影响这一次启动**，不写进配置（旗标由 cmd-watch.sh 的 team_cmd_up 导出成 TEAM_PM_FRESH_LAUNCH=1）。
# 优先级裁断（也写进 `team help` 的 up 行）：本次启动里 --fresh-pm **最优先** —— TEAM_PM_SESSION_ID /
# TEAM_PM_RESUME_ARGS 这一次都不生效（显式的人造意图 > 持久配置键）。
team_pm_fresh_launch() { [ "${TEAM_PM_FRESH_LAUNCH:-0}" = "1" ]; }
# Only the eligible-Reminder recovery path sets this for the one start. Ordinary up/watch stays promptful.
team_pm_reminder_only() { [ "${TEAM_REMINDER_ONLY_RECOVERY:-0}" = "1" ]; }

# Required independent PM policy. No worker/default fallback, even when empty.
team_pm_model_resolve() { printf '%s\n' "${TEAM_PM_MODEL:-}"; }
team_pm_resume_key() {
  if team_pm_fresh_launch; then printf default
  elif [ -n "${TEAM_PM_SESSION_ID:-}" ]; then printf 'sid:%s' "$TEAM_PM_SESSION_ID"
  elif [ -n "$(team_trim "${TEAM_PM_RESUME_ARGS:-}")" ]; then printf 'args:%s' "$(team_trim "$TEAM_PM_RESUME_ARGS")"
  else printf default; fi
}
team_pm_metadata_load() {
  local f="$TEAM_STATE_DIR/pm-launch.env" line key val fields='' field
  team_model_shape_require || return 1
  declare -A meta=()
  TEAM_PM_SELECTED_MODEL=''; TEAM_PM_RECORDED_RESUME_KEY=''; TEAM_PM_METADATA_JSON='{}'; TEAM_PM_IDENTITY_VIA=''; TEAM_PM_RECORDED_MODE=''
  team_identity_snapshot "$f" || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    [[ "$line" == *=* ]] || return 1
    key="${line%%=*}"; val="${line#*=}"
    [[ "$key" =~ ^[a-z_]+$ ]] && [ -z "${meta[$key]+x}" ] || return 1
    meta[$key]="$val"
  done < <(printf '%s' "$TEAM_IDENTITY_DATA")
  [ "${meta[metadata_version]:-}" = 1 ] && [ "${meta[project]:-}" = "$TEAM_MAIN_ROOT" ] && [ "${meta[window]:-}" = "$TEAM_PM_WINDOW" ] || return 1
  for field in model nonce time mode resume_key; do [ -n "${meta[$field]:-}" ] || return 1; done
  # P228/R6（OBS1）：PM 记录里的 identity_via —— 缺失 = 历史记录（内建路径：完整交付）；
  # 写了就必须是合法集合（否则这份记录本身可疑）。
  [ -n "${meta[identity_via]+x}" ] || meta[identity_via]='provider,model,session_id'
  team_identity_field_list_valid "${meta[identity_via]}" || return 1
  TEAM_PM_IDENTITY_VIA="${meta[identity_via]}"
  TEAM_PM_RECORDED_RESUME_KEY="${meta[resume_key]}"
  team_config_model_shape_ok "${meta[model]}" && [[ "${meta[nonce]}" =~ ^[A-Za-z0-9._-]+$ ]] && team_launch_time_valid "${meta[time]}" || return 1
  case "${meta[mode]}" in fresh|continued) ;; *) return 1 ;; esac
  for field in project window model nonce time mode resume_key; do
    team_config_json_escape_set "${meta[$field]}"; fields="${fields:+$fields,}\"$field\":\"$CFG_ESC\""
  done
  TEAM_PM_SELECTED_MODEL="${meta[model]}"; TEAM_PM_RECORDED_MODE="${meta[mode]}"; TEAM_PM_METADATA_JSON="{$fields}"
}
team_pm_resume_args_guard() {
  team_literal_argv "${TEAM_PM_RESUME_ARGS:-}" && team_argv_roles_guard 0 || return 1
  local -a words=("${TEAM_LITERAL_TOKENS[@]}")
  local arg value i selectors=0
  for ((i=0; i<${#words[@]}; i++)); do
    arg="${words[i]}"
    case "$arg" in
      -e|--skill) i=$((i+1)) ;; # scalar role already proved; its data is not continuity
      --model*|--provider*|-m*) team_err "PM resume_args may not override selected model/provider: $arg"; return 1 ;;
      --session-id|--session)
        i=$((i+1)); value="${words[i]:-}"
        [ -n "$value" ] && [[ "$value" != -* ]] || { team_err 'PM resume_args missing session value'; return 1; }
        selectors=$((selectors+1)) ;;
      --session-id=*|--session=*) [ -n "${arg#*=}" ] || { team_err 'PM resume_args missing session value'; return 1; }; selectors=$((selectors+1)) ;;
      --continue|-c|--resume|-r) selectors=$((selectors+1))
        if [ "$arg" = --resume ] || [ "$arg" = -r ]; then
          value="${words[i+1]:-}"; [ -z "$value" ] || [[ "$value" == -* ]] || i=$((i+1))
        fi ;;
      --continue=*|--resume=*|-r?*|-s?*) selectors=$((selectors+1)) ;;
      -s) i=$((i+1)); [ -n "${words[i]:-}" ] && [[ "${words[i]}" != -* ]] || { team_err 'PM resume_args missing session value'; return 1; }; selectors=$((selectors+1)) ;;
      *.jsonl|*/sessions/*) selectors=$((selectors+1)) ;;
      --*session*|--*continue*|--*resume*|-c?*|--) team_err "PM resume_args unverifiable selector: $arg"; return 1 ;;
    esac
  done
  [ "$selectors" -le 1 ] || { team_err 'PM resume_args duplicate/conflicting continuity selectors'; return 1; }
}
team_pm_identity_guard() {
  team_pm_check_launch || return 1
  team_model_policy_guard && team_identity_extra_guard "${TEAM_PM_EXTRA_PI_ARGS:-}" || return 1
  team_pm_resume_args_guard || return 1
  local continuity; continuity="$(team_pm_continuity)"
  local mode=fresh; case "$continuity" in continued:*) mode=continued ;; esac
  team_template_identity_guard pm "${TEAM_PM_CMD:-}" "$mode" || return 1
  TEAM_PM_IDENTITY_REGISTER=0
  case "$continuity" in fresh:*|lost:*) return 0 ;; esac
  # P261（design §7）：**缺记录 ≠ 记录不一致**。文件根本不存在时工具对过去没有主张 —— 放行并记下
  # 「本次要登记」；真正的写入仍由成功启动后的 team_pm_metadata_publish 完成（不在 guard 里预写）。
  if [ ! -f "$TEAM_STATE_DIR/pm-launch.env" ]; then
    TEAM_PM_IDENTITY_REGISTER=1
    TEAM_PM_IDENTITY_WANT_MODEL="$(team_pm_model_resolve)"
    TEAM_PM_IDENTITY_WANT_RESUME_KEY="$(team_pm_resume_key)"
    TEAM_PM_IDENTITY_WANT_MODE="$mode"
    return 0
  fi
  if ! team_pm_metadata_load; then
    # 存在但不可读/异项目/异窗口/老版本：这份记录不能证明是同项目同窗口的同一个模型 → 仍拒绝。
    team_err "PM launch identity 不可读/不属于本项目本窗口/是旧版本记录（${TEAM_IDENTITY_DIAGNOSTIC:-unreadable}）：不能接着续跑"
    team_dim "  记录：$TEAM_STATE_DIR/pm-launch.env（现在解析 model=$(team_pm_model_resolve)，resume_key=$(team_pm_resume_key)）" >&2
    team_dim "  出路 ① $TEAM_CLI up --fresh-pm：新开一场对话；磁盘账本是交接，Pi 历史不动" >&2
    team_dim "  出路 ② $TEAM_CLI up --adopt-pm-identity --yes：声明按当前解析续跑（写记录 + 一行审计）" >&2
    return 1
  fi
  local want_model want_resume changed=''
  want_model="$(team_pm_model_resolve)"; want_resume="$(team_pm_resume_key)"
  [ "$TEAM_PM_SELECTED_MODEL" = "$want_model" ] || changed="model（记录 $TEAM_PM_SELECTED_MODEL → 现在 $want_model）"
  [ "$TEAM_PM_RECORDED_RESUME_KEY" = "$want_resume" ] \
    || changed="${changed:+$changed、}resume_key（记录 $TEAM_PM_RECORDED_RESUME_KEY → 现在 $want_resume）"
  [ -n "$changed" ] || return 0
  team_err "PM launch identity changed：$changed"
  team_dim "  记录 model=$TEAM_PM_SELECTED_MODEL（suffix 显式）／现在 model=$want_model；记录 resume_key=$TEAM_PM_RECORDED_RESUME_KEY／现在 resume_key=$want_resume" >&2
  team_dim "  出路 ① $TEAM_CLI up --fresh-pm：新开一场对话（磁盘账本是交接，Pi 历史不动）" >&2
  team_dim "  出路 ② $TEAM_CLI up --adopt-pm-identity --yes：声明这次续跑的身份是 model=$want_model resume_key=$want_resume（写记录 + 一行审计）" >&2
  return 1
}
# P261（design §7）：--adopt-pm-identity 是**唯一**显式、有审计的认领入口。
# 缺记录 → 直接写；已存在且不一致 → 不给 --yes 拒绝并点名旗标，给了则写记录 + config.log 一行审计 + 声明行。
# 存在但不可读/异项目/异窗口/旧版本 → **仍拒绝**（这个旗标声明的是值，不是认领别人的记录）。
team_pm_identity_adopt() { # <assume_yes 0|1> → 0 = 记录已就绪；1 = 拒绝（已打印原因）
  team_pm_check_launch || return 1
  local yes="${1:-0}" want_model want_resume mode nonce
  want_model="$(team_pm_model_resolve)"; want_resume="$(team_pm_resume_key)"
  mode=fresh; case "$(team_pm_continuity)" in continued:*) mode=continued ;; esac
  TEAM_PM_IDENTITY_ADOPTED=0
  if [ -f "$TEAM_STATE_DIR/pm-launch.env" ]; then
    if ! team_pm_metadata_load; then
      team_err "--adopt-pm-identity 拒绝：这份记录不可读/不属于本项目本窗口/是旧版本记录（${TEAM_IDENTITY_DIAGNOSTIC:-unreadable}）"
      team_dim "  它不能证明是同项目同窗口的同一个模型；这个旗标只声明**现在的值**，不认领别人的记录" >&2
      team_dim "  出路：$TEAM_CLI up --fresh-pm（新开一场对话，磁盘账本照旧交接）" >&2
      return 1
    fi
    if [ "$TEAM_PM_SELECTED_MODEL" = "$want_model" ] && [ "$TEAM_PM_RECORDED_RESUME_KEY" = "$want_resume" ]; then
      return 0
    fi
    if [ "$yes" != "1" ]; then
      team_err "--adopt-pm-identity 需要 --yes：这是把现在的解析声明成这次续跑的身份"
      team_dim "  记录 model=$TEAM_PM_SELECTED_MODEL（suffix 显式）／现在 model=$want_model；记录 resume_key=$TEAM_PM_RECORDED_RESUME_KEY／现在 resume_key=$want_resume" >&2
      team_dim "  要新开一场对话而不是认领：$TEAM_CLI up --fresh-pm" >&2
      return 1
    fi
    mkdir -p "$TEAM_STATE_DIR" || team_warn "adopt：建不出 state 目录 $TEAM_STATE_DIR（adopt 审计字段没落盘）"
    team_config_audit_write ok 'adopt-pm-identity' pm-launch-identity \
      "model=$TEAM_PM_SELECTED_MODEL resume_key=$TEAM_PM_RECORDED_RESUME_KEY" \
      "model=$want_model resume_key=$want_resume" || team_warn "adopt：审计行写不进 $TEAM_STATE_DIR（adopt 审计字段没落盘）"
  fi
  mkdir -p "$TEAM_STATE_DIR" || team_warn "adopt：建不出 state 目录 $TEAM_STATE_DIR（后续记录可能写不进）"
  nonce="adopt-$(date +%s)-$BASHPID"
  team_pm_metadata_publish "$nonce" || { team_err 'adopt：写 PM 启动身份记录失败'; return 1; }
  TEAM_PM_IDENTITY_ADOPTED=1
  team_info "我声明这次续跑的身份是 model=$want_model resume_key=$want_resume mode=$mode（已写记录 + 一行审计）"
  return 0
}
team_pm_metadata_publish() {
  local nonce="$1" tmp="$TEAM_STATE_DIR/.pm-launch-$1" mode=continued identity_via
  team_pm_fresh_launch && mode=fresh
  case "$(team_pm_continuity)" in lost:*) mode=fresh ;; esac
  # P228/R6（OBS1）：发布不得多于 argv 交付 —— PM 侧与 worker 侧同一份判据（模板已绑定的 selector）。
  # 模板**不可证明**（selector-as-data 之类，真实启动会被 team_pm_identity_guard 拒在前头）时不报错：
  # 看作「什么都没证明交付」的空集（仍是诚实的 under-claim），因为这条 record 只服务于发布；
  # 真实启动路径根本走不到这里。
  identity_via="$(team_launch_identity_fields pm "${TEAM_PM_CMD:-}" "$mode")" || identity_via=''
  printf 'metadata_version=1\nproject=%s\nwindow=%s\nmodel=%s\nnonce=%s\ntime=%s\nmode=%s\nresume_key=%s\nidentity_via=%s\n' \
    "$TEAM_MAIN_ROOT" "$TEAM_PM_WINDOW" "$(team_pm_model_resolve)" "$nonce" "$(team_timestamp)" "$mode" "$(team_pm_resume_key)" "$identity_via" > "$tmp" && mv -f "$tmp" "$TEAM_STATE_DIR/pm-launch.env" || {
    team_err 'PM proof obtained but metadata publication failed；保留诊断，后续需 fresh-pm'; rm -f "$tmp"; return 1;
  }
}
team_pm_identity_claim() { # P228/R6：PM 成功行的身份声明（只发布刚发布的记录里真交付了的字段）
  local delivered='' loaded=0 model="${TEAM_PM_MODEL:-}"
  if team_pm_metadata_load 2>/dev/null; then loaded=1; delivered="${TEAM_PM_IDENTITY_VIA:-}"; model="${TEAM_PM_SELECTED_MODEL:-$model}"; fi   # 留：查不到=空答案（不是故障）
  [ "$loaded" = 1 ] || delivered='provider,model,session_id'   # 读不到记录：回退到内建 Pi 的完整交付（旧行为）
  if team_identity_field_in model "$delivered"; then printf 'model=%s\n' "$model"
  else printf 'model 未由模板交付（不当作已启动身份发布）\n'; fi
}

team_pm_abort_uncommitted() { # only the window started by this attempt
  local target="$1"
  team_pm_pid_clear
  rm -f "$(team_pm_spawn_file)"
  team_pm_starting_end
  team_tmux_kill_window "$target" || { team_err "uncommitted PM stop failed: $target；检查保存的诊断"; return 1; }
}

team_pm_pi_args() { # PM 定向加载 bg/inbox-watch/reply/remind，不加载 notify；默认 -c 延续本目录上一个会话
  team_pm_identity_guard || return 1
  local model="$(team_pm_model_resolve)" args=()
  args=(--provider "${model%%/*}" --model "${model#*/}")
  # M27：PM 的团队后台车道（team_bg_run/team_bg_wait），与 worker 侧同一个扩展
  [ -d "$TEAM_SKILL_DIR" ] && args+=(-e "$TEAM_SKILL_DIR/extension/team-bg.ts")
  # M30：PM 的收件箱监视唤醒（投递换道：pi 通道不再往输入框粘贴）
  [ -d "$TEAM_SKILL_DIR" ] && args+=(-e "$TEAM_SKILL_DIR/extension/team-inbox-watch.ts")
  [ -d "$TEAM_SKILL_DIR" ] && args+=(-e "$TEAM_SKILL_DIR/extension/team-reply.ts")
  # P442：PM 自我提醒工具只在已验证的主检出 PM 里激活；worker 与 /team 不注入。
  [ -d "$TEAM_SKILL_DIR" ] && args+=(-e "$TEAM_SKILL_DIR/extension/team-remind.ts")
  [ -d "$TEAM_SKILL_DIR" ] && args+=(--skill "$TEAM_SKILL_DIR")
  # 续跑参数（M8.1）：TEAM_PM_SESSION_ID > 显式 TEAM_PM_RESUME_ARGS > 历史的 -c。
  # 默认三个都空 = 与历史逐字节一致；显式配了 resume 参数就换掉默认的 -c（同一套键也服务于自定义 CLI）。
  # P36（A）：--fresh-pm 本次启动新开会话 → 上面三条都不走（旧会话文件原样留在历史里）。
  if team_pm_fresh_launch; then :
  elif [ -n "${TEAM_PM_SESSION_ID:-}" ]; then args+=(--session-id "$TEAM_PM_SESSION_ID")
  elif [ -n "$(team_trim "${TEAM_PM_RESUME_ARGS:-}")" ]; then
    team_literal_argv "$TEAM_PM_RESUME_ARGS" || return 1
    args+=("${TEAM_LITERAL_TOKENS[@]}")
  else args+=(-c); fi
  if [ -n "${TEAM_PM_EXTRA_PI_ARGS:-}" ]; then
    team_literal_argv "$TEAM_PM_EXTRA_PI_ARGS" || return 1
    args+=("${TEAM_LITERAL_TOKENS[@]}")
  fi
  printf '%q ' "${args[@]}"
}

# 启动命令里不把提示词直接塞进命令行：一行命令太长会被 TTY 的 4096 字节规范输入限制截断。
# 改成写文件 + `pi @file`（pi 支持 @file 作为初始消息），命令行保持短。
team_pm_prompt_file() { printf '%s\n' "$TEAM_STATE_DIR/pm-prompt.md"; }

team_pm_write_prompt() {
  mkdir -p "$TEAM_STATE_DIR"
  team_pm_prompt > "$(team_pm_prompt_file)"
  printf '%s\n' "$(team_pm_prompt_file)"
}

# ---------------------------------------------------------------- PM adapter（PM 也能跑在任意 TUI agent 上）
# 契约与 worker adapter 共用同一个占位符引擎（team_agent_*），只多一个 PM 专有的 {resume_args}：
#   TEAM_PM_CMD 为空 → team_pm_launch_cmd 走内置 Pi 分支（与历史逐字节一致，见团队测试的 invariance 段）；
#   TEAM_PM_CMD 非空 → 展开模板。提示词仍然落盘 state/pm-prompt.md：{prompt_file} 是它的引用路径，
#   {prompt} 走窗口 harness 的 argv[0]（$0）—— 与 worker 的 {prompt} 同一条路，提示词不进命令行。
# 与 worker 的差别：PM 没有 notify 扩展（它就是收件人），收不到自动通知；非 Pi 的 PM 由
# watchdog 的「有待办 → 拉起/提醒」逻辑唤醒，靠 `team inbox` 读消息（见 references/agent-adapters.md）。
team_pm_cli_name() { # → 给人看的 PM CLI 名（默认仍是 pi）
  local bin
  if [ -n "$(team_trim "${TEAM_PM_CMD:-}${TEAM_PM_BIN:-}")" ]; then bin="$(team_pm_bin_path)"; basename "$bin"
  else printf 'pi'; fi
}

# PM 的可执行文件：TEAM_PM_BIN > TEAM_PM_CMD 首词 > TEAM_PI_BIN。
# 默认路径（两个新键都空）= team_pi_bin_path，所以内置 Pi 的解析结果一字不变。
# 存活身份检查（team_proc_is_pm_bin）用它：**不要求名字叫 pi**，wrapper 脚本也算。
team_pm_bin_path() {
  local bin p cmd
  cmd="$(team_trim "${TEAM_PM_CMD:-}")"
  bin="$(team_trim "${TEAM_PM_BIN:-}")"
  if [ -z "$bin" ] && [ -n "$cmd" ]; then bin="$(team_agent_cmd_first_word pm "$cmd" pm)"; fi
  if [ -z "$bin" ]; then team_pi_bin_path; return 0; fi
  case "$bin" in /*) printf '%s\n' "$bin"; return 0 ;; esac
  p="$(command -v "$bin" | head -1)"
  if [ -n "$p" ]; then printf '%s\n' "$p"; else printf '%s\n' "$bin"; fi
}

# 启动前校验 TEAM_PM_CMD：畸形/未知占位符、纯空白、多行 → 直接失败（复用 worker 引擎的判定，不另写一套）
team_pm_check_launch() {
  local cmd="${TEAM_PM_CMD-}" bad
  [ -n "$cmd" ] || return 0                       # 未配置 → 内置 Pi
  [ -n "$(team_trim "$cmd")" ] || \
    team_die "TEAM_PM_CMD 只有空白（配了等于没配）：要么留空走内置 Pi，要么写一条真正的命令"
  case "$cmd" in
    *$'\n'*) team_die "TEAM_PM_CMD 含换行：adapter 模板必须是**一条**命令行（第二行会被窗口 shell 当新命令执行）" ;;
  esac
  bad="$(team_agent_bogus_tokens pm "$cmd")"
  if [ -n "$bad" ]; then
    team_die "TEAM_PM_CMD 里有未知占位符（含空格/双花括号/引号等畸形写法）：$(printf '%s' "$bad" | tr '\n' ' ')（支持：$(team_agent_support_list pm)）$(team_agent_bogus_hint "$bad")"
  fi
  return 0
}

# 配了自定义 PM CLI 时，可执行文件必须解析得到（写错名字 → 现在就说，而不是拉起来一个空窗口）
# M8.1 退回点 1：解析到绝对路径的裸名字**是**合法配置（文档示例就写裸名字）——
# 启动时会把首词换成这个绝对路径，所以这里只要求「能解析到」：解析不到才是错。
team_pm_check_bin() {
  local bin
  [ -n "$(team_trim "${TEAM_PM_CMD:-}${TEAM_PM_BIN:-}")" ] || return 0   # 内置 Pi 路径由启动后的证据说话
  bin="$(team_pm_bin_path)"
  case "$bin" in
    /*) [ -x "$bin" ] || team_die "PM 可执行文件不存在或不可执行：$bin（检查 TEAM_PM_BIN / TEAM_PM_CMD 的首词）" ;;
    *)  team_die "找不到 PM 可执行文件：$bin（它不在你的 PATH 里，窗口里也不会凭空有 —— 把绝对路径写进 TEAM_PM_BIN）" ;;
  esac
  return 0
}

# 模板首词的「裸名字 → 绝对路径」替换（M8.1 退回点 1）。
# 为什么需要：模板命令在窗口里由 `bash -lc` 执行，而登录 bash 的 PATH 来自 /etc/profile + ~/.bash_profile，
# 常常没有用户交互式 rc 里加的目录。实测（本机）：调用者 PATH 里有 ~/.bun/bin，而
#   bash -lc 'command -v codex'  →  NOT-FOUND-IN-LOGIN-BASH
# 于是 `exec codex …` 直接 command not found、窗口消失，而工具的预检（在调用者 PATH 里解析）却过了。
# 为什么选「替换首词」而不是「把 bin 目录前置进窗口 PATH」：① 启动用的二进制 == 存活身份检查看的那个
# 二进制，不会出现「跑的是 PATH 里的 A、身份找的是 B」；② 不往窗口里塞一个会遮蔽 node/npm 的目录
# （~/.bun/bin 就在 PATH 首位就会遮蔽同名命令）；③ 与内置 Pi 分支（命令里写绝对路径）同一形状。
# 首词不是裸名字（含 / 引号 $ { }）时原样交回：那种模板已经越出「首词是裸可执行名」的契约，
# team_pm_check_bin 会先报错。
team_pm_subst_first_word() { # <已展开的模板> <替换词（已引用）>
  local tpl="$1" word="$2" first rest
  first="${tpl%%[[:space:]]*}"
  case "$first" in
    ''|*/*|*\"*|*\'*|*'$'*|*'{'*|*'}'*) printf '%s\n' "$tpl"; return 0 ;;
  esac
  rest="${tpl#"$first"}"
  printf '%s%s\n' "$word" "$rest"
}

# PM 启动失败时的诊断（M8.1 退回点 2）：以前只留一句「6s 内没看到…」——
# 而窗口里的 `command not found`（登录 PATH 没有那个目录）会连窗口一起消失，用户拿不到任何线索。
# 现在：harness 用子 shell 跑 CLI、CLI 退出后回到一个可交互的 shell（窗口不消失），失败路径把
# 窗口最后几行 + 渲染出的命令 + 解析到的可执行文件 + CLI 退出码一次写进 state/pm-launch-failed.log。
team_pm_launch_exit_file() { printf '%s\n' "$TEAM_STATE_DIR/pm-launch.exit"; }
team_pm_launch_tail_file() { printf '%s\n' "$TEAM_STATE_DIR/pm-launch-tail.txt"; }
team_pm_launch_failed_log() { printf '%s\n' "$TEAM_STATE_DIR/pm-launch-failed.log"; }

team_pm_launch_exit_code() { # → harness 记下的 CLI 退出码（没有/不可解析 → 空）
  local f; f="$(team_pm_launch_exit_file)"
  [ -f "$f" ] || return 0
  # 文件是 `<epoch> <code>`；只有一个字段时也认（旧的/手写的）
  awk 'NR==1{print (NF>1 ? $2 : $1)}' "$f" | tr -dc '0-9'
}

# 「窗口里有没有值得写进诊断的东西」：pane 是**渲染后**的屏幕，pty 输出到 tmux 屏幕之间有极短的竞态——
# 刚抓到一片空白并不代表 CLI 什么都没说（M8.1 实测：诊断里出现空屏，而 CLI 的报错几百毫秒后才上屏）。
# 于是：抓到空白就再等一拍（有界重试，不是无限等），并且把「全空白」当成**没有抓到**。
team_text_has_content() { # 0=有非空白内容
  case "${1:-}" in *[![:space:]]*) return 0 ;; *) return 1 ;; esac
}

# 尾屏归一化（M8.1 实测的第二只虫子）：capture-pane 抓的是**整屏 + 历史** —— 一个刚起来的窗口里
# 往往是「CLI 的报错在最上面几行 + 后面几十行空行」。对这样的文件用 `tail -30` 会把**唯一的信号**丢掉
# （只剩空行），于是诊断看起来像「窗口没输出」。这里：去掉空行、每行截到 300 字、最多留 30 行非空输出。
# 注释里说的「最后 30 行」在实现上就是这份归一化输出；空行本来就不携带信息。
team_pane_tail_normalize() { # stdin → stdout
  local all n
  all="$(sed -e 's/[[:space:]]*$//' -e '/^[[:space:]]*$/d' | cut -c1-300)"
  team_text_has_content "$all" || return 0
  n="$(printf '%s\n' "$all" | wc -l | tr -d ' ')"
  printf '%s\n' "$all" | head -30
  [ "$n" -gt 30 ] && printf '……（共 %s 行非空输出，只留了前 30 行）\n' "$n"
  return 0
}

team_pm_pane_tail() { # [<重试次数>] → stdout = 窗口输出（归一化；窗口不存在/始终空白 → 空）
  local tries="${1:-12}" i=0 out=""
  team_pm_window_exists || return 0
  while :; do
    out="$(team_tmux capture-pane -p -t "$(team_pm_target)" -S -200 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    team_text_has_content "$out" && break
    [ "$i" -ge "$tries" ] && break
    i=$((i + 1)); sleep 0.1
  done
  team_text_has_content "$out" || return 0
  printf '%s\n' "$out" | team_pane_tail_normalize
  return 0
}

team_pm_launch_diag() { # <原因> [<渲染出的命令>] → 诊断文件路径（同时把内容追加进去）
  local reason="$1" cmd="${2:-}" f rc
  f="$(team_pm_launch_failed_log)"; mkdir -p "$TEAM_STATE_DIR"
  rc="$(team_pm_launch_exit_code)"
  {
    printf '==== %s · PM 启动失败 ====\n' "$(team_timestamp)"
    printf 'reason : %s\n' "$reason"
    printf 'target : %s\n' "$(team_pm_target)"
    printf 'state  : %s\n' "$(team_pm_state 2>/dev/null || echo '?')"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    printf 'cmd    : TEAM_PM_CMD=%s\n' "$(printf '%q' "${TEAM_PM_CMD:-}")"
    printf 'bin    : %s\n' "$(team_pm_bin_path 2>/dev/null || echo '?')"   # 留：本机可能没这项能力，按回退走
    [ -n "$rc" ] && printf 'exit   : %s（harness 记录的 CLI 退出码）\n' "$rc"
    [ -n "$cmd" ] && printf 'render : %s\n' "$cmd"
    # 窗口输出：优先用 harness **在 CLI 退出那一刻** 自己抓的那份（pm-launch-tail.txt）——
    # CLI 退出后容器的 shell 启动链有可能清屏，事后从外面 capture 可能只拿到一片空。
    # 「只有空白」不算抓到了（见 team_pane_tail_normalize 的注释）：这时从外面重抓（带同样的有界重试）。
    local tailf pane src tail_bytes
    tailf="$(team_pm_launch_tail_file)"; pane=""; src=""; tail_bytes=""
    # 先判存在再读数：`wc -c < <不存在的文件>` 是 **shell** 自己报错（`2>/dev/null` 写在 `<` 之后，
    # 处理这个重定向时还没生效），而 `wc` 没跑、管道里的 `tr` 照样退出 0 —— `|| echo 0` 于是不触发，
    # 字节数印成空白。读者看到的是「一条来路不明的 shell 报错 + 一个空数字」，像诊断自己坏了。
    if [ -f "$tailf" ]; then
      tail_bytes="$(wc -c < "$tailf" | tr -dc '0-9')"
      if [ -n "$tail_bytes" ]; then
        printf 'pane   : %s（%s 字节）\n' "$tailf" "$tail_bytes"
      else
        printf 'pane   : %s（读不出字节数：判了存在之后、读之前文件被移走或不可读）\n' "$tailf"
      fi
    else
      printf 'pane   : %s（未写出：harness 还没落这份尾屏）\n' "$tailf"
    fi
    if [ -s "$tailf" ] && grep -q '[^[:space:]]' "$tailf"; then
      src="CLI 退出那一刻，harness 自抓"
      pane="$(team_pane_tail_normalize < "$tailf")"
    elif team_pm_window_exists; then
      src="重新抓取"
      pane="$(team_pm_pane_tail)"
    fi
    if team_text_has_content "$pane"; then
      printf -- '--- pane（%s）---\n%s\n--- end ---\n' "$src" "$pane"
    else
      printf -- '--- pane ---\n（窗口已不存在或始终空白：用上面的 render 命令手工跑一次看它的报错）\n'
    fi
  } >> "$f"
  printf '%s\n' "$f"
}

# POSIX 单引号引用（不依赖 bash 的 %q：respawn 的命令字符串会被**窗口的 shell** 解析，可能是 dash）
team_squote() { local s="${1//\'/\'\\\'\'}"; printf "'%s'" "$s"; }

# ---------------------------------------------------------------- M36 · tmux 运行时闸门（destructive-call gate）
# 背景：默认 tmux server 多次全灭都查不出肇事命令（默认 server 死亡不留日志）；M28 的 lint 只能静态管
# 仓库脚本，管不到 agent 窗口里的 ad-hoc 命令。闸门 = 一个名叫 tmux 的包装脚本（scripts/shim/tmux），
# 由下面这个前缀注入 PM/worker 窗口启动命令（PATH 最前 + 日志路径 + 真 tmux 路径）：
#   · 每次调用记一行进 state/tmux-calls.log（act=pass/allowed-owned/refused/explicit-flag + socket + 参数 + pid/cwd）；
#   · 判定**按目标**（M67）：解析到默认 socket（/tmp/tmux-<uid>/default）的 kill-server/kill-session/
#     kill-window/kill-pane → 拒绝执行（exit 64 + 醒目一行），除非有效 -t 命中绑定到调用者的 TEAM_SESSION
#     的命名对象；私有 socket 放行；TEAM_ALLOW_DESTRUCTIVE_TMUX 已退役、对判定零影响；
#   · 带内唯一放行 = 人在 argv 里的 `--teamsmith-allow-destructive`（全局参数位；剥掉、记 explicit-flag）。
#   · 只读命令从不拦（照样记一行）。
# 为什么注入点在渲染出的启动命令里（而不是 tmux set-environment）：窗口 harness 是 bash -lc，
# 登录 profile 会把 PATH 重建成系统默认（M23 实测）——只有在 harness 里显式 export 才活得到里层。
# shim 不在（比如旧版 skill 目录）→ 前缀为空，启动语义与以前逐字节一致（fail-open；31c 段钉存在性）。
team_tmux_shim_dir() { printf '%s\n' "$TEAM_SKILL_DIR/scripts/shim"; }

# 真 tmux 的绝对路径：PATH 扫描，跳过 shim 自己（调用者窗口可能已经把 shim 放在 PATH 最前 ——
# 直接 command -v tmux 会解析成 shim，渲染进窗口就成递归）。找不到 → 空（不导出 TEAM_TMUX_REAL）。
team_tmux_real_bin() {
  local self="" d c cd
  self="$(cd -P "$(team_tmux_shim_dir)" 2>/dev/null && pwd)" || self=""   # 留：本机可能没这项能力，按回退走
  if [ -n "${TEAM_TMUX_REAL:-}" ] && [ -x "${TEAM_TMUX_REAL:-}" ]; then
    cd="$(cd -P "$(dirname "${TEAM_TMUX_REAL}")" && pwd)"
    if [ -z "$self" ] || [ "$cd" != "$self" ]; then printf '%s\n' "$TEAM_TMUX_REAL"; return 0; fi
  fi
  local IFS=':'
  for d in $PATH; do
    [ -n "$d" ] || continue
    c="$d/tmux"
    [ -x "$c" ] || continue
    cd="$(cd -P "$d" && pwd)"
    if [ -n "$self" ] && [ "$cd" = "$self" ]; then continue; fi
    printf '%s\n' "$c"; return 0
  done
  return 0
}

# 真 pkill 的绝对路径（P159 信号闸门的 TEAM_SIGNAL_REAL）：与 team_tmux_real_bin 同一形状 ——
# PATH 扫描（先 pkill 后 killall），跳过 shim 自己（窗口里 PATH 最前就是这个目录，
# 直接 `command -v pkill` 会解析成闸门入口，渲染进窗口就成递归）。找不到 → 空。
team_signal_real_bin() {
  local self="" d c cd name
  self="$(cd -P "$(team_tmux_shim_dir)" 2>/dev/null && pwd)" || self=""   # 留：本机可能没这项能力，按回退走
  if [ -n "${TEAM_SIGNAL_REAL:-}" ] && [ -x "${TEAM_SIGNAL_REAL:-}" ]; then
    cd="$(cd -P "$(dirname "${TEAM_SIGNAL_REAL}")" && pwd)"
    if [ -z "$self" ] || [ "$cd" != "$self" ]; then printf '%s\n' "$TEAM_SIGNAL_REAL"; return 0; fi
  fi
  local IFS=':'
  for name in pkill killall; do
    for d in $PATH; do
      [ -n "$d" ] || continue
      c="$d/$name"
      [ -x "$c" ] || continue
      cd="$(cd -P "$d" && pwd)"
      if [ -n "$self" ] && [ "$cd" = "$self" ]; then continue; fi
      printf '%s\n' "$c"; return 0
    done
  done
  return 0
}

# 窗口启动命令的闸门前缀（五段 export；shim 缺失 → 空串）。
# 日志路径用**渲染时**解析出的 state 路径写死：窗口里谁也不保证还读得到团队配置。
# 两个 pin 的顺序与内容都是断言锚（M36 段 + P159 段逐段比）：tmux 两段在前、信号两段在后，
# 且这里**不写任何授权变量**（M62/M67 的泄漏链：环境不是授权）。
team_tmux_shim_exports() {
  local d real sreal; d="$(team_tmux_shim_dir)"
  [ -x "$d/tmux" ] || { printf ''; return 0; }
  printf 'export PATH=%s:"$PATH"; export TEAM_TMUX_CALLS_LOG=%s; ' \
    "$(printf '%q' "$d")" "$(printf '%q' "$TEAM_STATE_DIR/tmux-calls.log")"
  real="$(team_tmux_real_bin)"
  [ -n "$real" ] && printf 'export TEAM_TMUX_REAL=%s; ' "$(printf '%q' "$real")"
  printf 'export TEAM_SIGNAL_CALLS_LOG=%s; ' "$(printf '%q' "$TEAM_STATE_DIR/signal-calls.log")"
  sreal="$(team_signal_real_bin)"
  [ -n "$sreal" ] && printf 'export TEAM_SIGNAL_REAL=%s; ' "$(printf '%q' "$sreal")"
  return 0
}

team_pm_launch_cmd() { # <prompt_file> <spawn_file> → respawn-pane 的 shell-command
  team_pm_identity_guard || return 1
  local pf="$1" spawnfile="$2" pi_bin expanded inner pm_bin exitfile tailfile _pl_pre=""
  _pl_pre="$(team_identity_env_prefix "$TEAM_MAIN_ROOT")" || return 1
  # 内置 Pi（默认）：M36 起带闸门 exports 前缀；其余与历史逐字节一致 —— cd && 写 spawn pid && exec pi <args> @<prompt 文件>
  if [ -z "$(team_trim "${TEAM_PM_CMD:-}")" ]; then
    pi_bin="$(team_pm_bin_path)"
    # M40：启动前先清洗身份 env（继承的 TEAM_* 一律清掉，只写本命令推导出的身份）
    if team_pm_reminder_only; then
      printf '%s%sexport TEAM_STATE_DIR=%q TEAM_CONFIG_FILE=%q TEAM_PM_WINDOW=%q TEAM_REMINDER_ONLY_RECOVERY=1; cd %q && printf "%%s\\n" $$ > %q && exec %q %s' \
        "$_pl_pre" "$(team_tmux_shim_exports)" \
        "$TEAM_STATE_DIR" "${TEAM_CONFIG:-${TEAM_CONFIG_FILE:-}}" "$TEAM_PM_WINDOW" \
        "$TEAM_MAIN_ROOT" "$spawnfile" "$pi_bin" "$(team_pm_pi_args)"
    else
      printf '%s%sexport TEAM_STATE_DIR=%q TEAM_CONFIG_FILE=%q TEAM_PM_WINDOW=%q; cd %q && printf "%%s\\n" $$ > %q && exec %q %s @%q' \
        "$_pl_pre" "$(team_tmux_shim_exports)" \
        "$TEAM_STATE_DIR" "${TEAM_CONFIG:-${TEAM_CONFIG_FILE:-}}" "$TEAM_PM_WINDOW" \
        "$TEAM_MAIN_ROOT" "$spawnfile" "$pi_bin" "$(team_pm_pi_args)" "$pf"
    fi
    return 0
  fi
  if team_pm_reminder_only; then
    team_err 'Reminder-only recovery supports the built-in Pi PM only; a custom adapter has no verified prompt-free watcher contract'
    return 1
  fi
  expanded="$(team_agent_expand pm "$TEAM_PM_CMD" pm "${TEAM_PM_SESSION_ID:-}" \
    "$TEAM_MAIN_ROOT" "$pf" "" "" "$(team_pm_model_resolve)")" || return 1
  # 裸名字 → 解析出的绝对路径（M8.1 退回点 1；见 team_pm_subst_first_word 的注释）。
  # 只在「要执行的二进制 == 身份检查看的二进制」时替换：TEAM_PM_BIN 为空时它俩本来就是一个；
  # 显式把 TEAM_PM_BIN 指向**另一个**名字（例如 TEAM_PM_BIN=bash 配一个脚本型 CLI）时，
  # 命令要不要改是模板作者的事，工具不去改他写的命令行。
  pm_bin="$(team_pm_bin_path)"
  case "$pm_bin" in
    /*)
      if [ -z "$(team_trim "${TEAM_PM_BIN:-}")" ] \
         || [ "${expanded%%[[:space:]]*}" = "$pm_bin" ] \
         || [ "$(basename "${expanded%%[[:space:]]*}")" = "$(basename "$pm_bin")" ]; then
        expanded="$(team_pm_subst_first_word "$expanded" "$(printf '%q' "$pm_bin")")"
      fi ;;
  esac
  # 提示词走 argv[0]：`bash -lc '<inner>' "$(cat <prompt_file>)"` —— 命令行短、提示词不做 shell 解释。
  # CLI 用**子 shell**跑（`( … exec <cli> )`），而不是直接 exec：
  #   - spawn 证据（F30）仍是被 exec 成 agent 的那个 pid（子 shell 的 $BASHPID），
  #   - CLI 退出后窗口**留在提示符**（最后几行还在），失败路径才抓得到诊断（M8.1 退回点 2），
  #     下一拍 up/watchdog 把空提示符当「没有 PM」照样会替换它。
  exitfile="$(team_pm_launch_exit_file)"
  tailfile="$(team_pm_launch_tail_file)"
  # 尾屏抓取带**有界重试**：pty 输出 → tmux 屏幕是异步的（初次 capture 可能还是一片空屏，
  # 而空白也是「有内容」的字节），所以抓到非空白才停（最多 ~1s，然后照抓一份，供诊断说明情况）。
  # 生成脚本里的 `capture-pane … 2>/dev/null` 是有意的：pane 可能刚消失/窗口刚关（竞态），抓不到就留空。
  inner="$(printf '%s%scd %s\n( printf "%%s\\n" "$BASHPID" > %s\nexec %s )\nrc=$?\nprintf "%%s %%s\\n" "$(date +%%s)" "$rc" > %s\nif [ -n "${TMUX_PANE:-}" ] && command -v tmux >/dev/null 2>&1; then _n=0; while [ "$_n" -lt 10 ]; do tmux capture-pane -p -t "$TMUX_PANE" -S -200 > %s 2>/dev/null; grep -q "[^[:space:]]" %s && break; _n=$((_n + 1)); sleep 0.1; done; fi\nexec bash' \
    "$_pl_pre" "$(team_tmux_shim_exports)" "$(team_squote "$TEAM_MAIN_ROOT")" "$(team_squote "$spawnfile")" "$expanded" \
    "$(team_squote "$exitfile")" "$(team_squote "$tailfile")" "$(team_squote "$tailfile")")"
  printf 'exec bash -lc %s "$(cat %s)"' "$(team_squote "$inner")" "$(team_squote "$pf")"
}

# 这次启动会不会延续 PM 的历史？（up / watchdog 的成功文案共用；也是「没延续」时的行动指引）
# → continued:<怎么延续的> | lost:<为什么没延续>
team_pm_continuity() {
  # P36（A）：--fresh-pm = 这一次显式新开会话（旧会话文件原样留在历史里）。裁断在这里落地 ——
  # 启动成功文案与 `team up --print` 都拿这一行当可断言的证据。
  if team_pm_fresh_launch; then
    if [ -z "$(team_trim "${TEAM_PM_CMD:-}")" ]; then
      printf 'fresh:--fresh-pm（本次启动新开会话，不带 -c；旧历史留在原会话文件里）\n'
    else
      printf 'fresh:--fresh-pm（本次启动不续跑：%s 的 {resume_args} 渲染为空）\n' "$(team_pm_cli_name)"
    fi
    return 0
  fi
  if [ -z "$(team_trim "${TEAM_PM_CMD:-}")" ]; then
    if [ -n "${TEAM_PM_SESSION_ID:-}" ]; then printf 'continued:--session-id %s\n' "$TEAM_PM_SESSION_ID"; return 0; fi
    if [ -n "$(team_trim "${TEAM_PM_RESUME_ARGS:-}")" ]; then
      printf 'continued:TEAM_PM_RESUME_ARGS=%s\n' "$(team_trim "${TEAM_PM_RESUME_ARGS:-}")"; return 0; fi
    printf 'continued:pi -c（本目录上一个会话）\n'; return 0
  fi
  if [ -z "$(team_trim "${TEAM_PM_RESUME_ARGS:-}")" ]; then
    printf 'lost:TEAM_PM_RESUME_ARGS 为空（%s 的续跑参数没配）\n' "$(team_pm_cli_name)"; return 0
  fi
  case "${TEAM_PM_CMD:-}" in
    *'{resume_args}'*) printf 'continued:%s（模板里的 {resume_args}）\n' "$(team_trim "${TEAM_PM_RESUME_ARGS:-}")" ;;
    *) printf 'lost:TEAM_PM_RESUME_ARGS 配了，但 TEAM_PM_CMD 里没有 {resume_args}（参数不会带上）\n' ;;
  esac
}

team_pm_continuity_note() { # 打在启动成功之后：延续 or 明确说「不延续 + 该靠什么接手」
  local c; c="$(team_pm_continuity)"
  case "$c" in
    fresh:*)     team_dim "  新会话：${c#fresh:}"    # P36（A）：--fresh-pm 的这一次启动不延续历史
                 team_dim "  接着干：正式记录在 $TEAM_DOCS_DIR/**（BOARD/DECISIONS/threads/reports）与 $TEAM_CLI inbox；开局先跑 $TEAM_CLI digest" ;;
    continued:*) team_dim "  续跑：${c#continued:}" ;;
    lost:*)      team_warn "  这次启动**不延续** PM 的历史上下文：${c#lost:}"
                 team_dim "  接着干：正式记录在 $TEAM_DOCS_DIR/**（BOARD/DECISIONS/threads/reports）与 $TEAM_CLI inbox；开局先跑 $TEAM_CLI digest" ;;
  esac
  return 0
}

# 在 PM 窗口启动 PM。
# 用 respawn-pane 把 pane 的进程直接换成我们的命令，而不是把命令“打字”进去：
#   - 打字受 TTY 行长限制（4KB）和 shell wrapper/rc 钩子/按键时序影响，不可靠；
#   - respawn 是确定性的：同一个 pane，命令就是我们要的。
# 只在 pane 里没有真 PM 时才 respawn：idle（空提示符）/ unknown（本项目里的非 PM 占用者）都算
# 「没有 PM」；foreign（别的项目的进程）默认不抢，要 TEAM_REPLACE_FOREIGN_PM=1 显式授权。
# 启动成功后把**证明了是 agent 的那个 pid** 写进 state/pm.pid —— 这是后续 team_pm_alive 的证据，
# 而不再是「窗口在 + 前台不是 shell」这种猜测（M6.5）。
# M7.2：启动全程在 state/pm.pid.starting 里留下「正在启动」标记（见 team_pm_starting）——
# 否则从 respawn 到拿到证据之间那一拍看起来像「没有 PM」，并发的另一拍会把刚刚起来的 PM 杀掉。
team_pm_start() {
  local target state cmd pf i wait apid age
  TEAM_PM_START_OUTCOME=''
  target="$(team_pm_target)"
  team_pm_window_exists || return 1
  # 已经有一次启动在飞行中（同一窗口、标记新鲜）→ 不重复拉起：再 respawn 一次会把
  # 那个正在起来的 PM 直接杀掉（M7.2 的实测就是 1 个 PM、2 次拉起、2 行配额）。
  # 标记过期（TEAM_PM_START_WAIT+5s）后自然失效，所以卡在启动中的窗口不会永久锁死。
  if team_pm_starting; then
    age="$(team_pm_starting_age || echo '?')"
    team_dim "  PM 正在启动（${age}s 前发起，证据：$(team_pm_evidence)）：不重复拉起"
    TEAM_PM_START_OUTCOME='already-starting'
    return 0
  fi
  state="$(team_pm_state)"
  case "$state" in
    running:*) team_dim "  PM 已在运行（${state#running:}）"; TEAM_PM_START_OUTCOME='already-running'; return 0 ;;
    idle:*)    ;;
    unknown:*)
      local ucwd; ucwd="$(team_pane_cwd "$target" 2>/dev/null || echo '?')"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
      team_warn "PM 窗口 $target 里的进程不是 PM（${state#unknown:}，cwd=$ucwd）：按 up 的语义替换它"
      team_dim "  那是你手动在跑的东西？先退出或挪到别的窗口；不想被替换就别跑 up" >&2 ;;
    foreign:*)
      local fcwd; fcwd="$(team_pane_cwd "$target" 2>/dev/null || echo '?')"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
      team_err "PM 窗口 $target 被**不属于本项目**的进程占用（cwd=$fcwd）：不覆盖它"
      team_dim "  （实测踩过：smoke 残留的 dummy PM 挂着，工具却把它当本项目的 PM）" >&2
      team_dim "  处理：关掉那个窗口/改窗口名，或用 TEAM_REPLACE_FOREIGN_PM=1 显式覆盖（会杀掉它）" >&2
      [ "${TEAM_REPLACE_FOREIGN_PM:-0}" = "1" ] || return 1 ;;
    *)         team_warn "PM 窗口状态异常（$state），不重启；处理完再跑 team up"; return 1 ;;
  esac
  # 启动前的两道门（M8.1）：畸形的 PM adapter 模板 / 解析不到的 PM 可执行文件，都在这里就失败 ——
  # 不 respawn 一条半截命令、也不留下一枚没人清的 starting 标记。
  team_pm_identity_guard || return 1
  team_pm_check_launch
  team_pm_check_bin
  if team_pm_reminder_only && [ -n "$(team_trim "${TEAM_PM_CMD:-}")" ]; then
    team_err 'Reminder-only recovery 不支持自定义 PM adapter（没有 prompt-free Pi watcher 契约）'
    return 1
  fi
  local pm_nonce="$(date +%s)-$BASHPID-$RANDOM-$RANDOM"
  if team_pm_reminder_only; then pf=''; else pf="$(team_pm_write_prompt)"; fi
  # spawn 证明（M6.3 F30）：让 pane 里的 shell 在 exec 之前把自己的 pid 写盘。
  # wrapper agent（脚本最后 exec 掉自己，用来钉环境变量/flags）会换掉进程映像，
  # 配置的 agent 名字就看不到了 —— 但那个 pid 仍然是我们启动的、还在本项目里。
  local spawnfile; spawnfile="$(team_pm_spawn_file)"
  # 命令由 team_pm_launch_cmd 渲染：TEAM_PM_CMD 空 = 内置 Pi（与历史逐字节一致），
  # 非空 = 模板 + 窗口 harness（提示词以 argv[0] 交给 {prompt}，见那边的注释）。
  cmd="$(team_pm_launch_cmd "$pf" "$spawnfile")" || return 1
  team_pm_starting_begin "$target"   # 启动在飞行中：别的拍从此看到 starting 而不是「没有 PM」
  team_pm_pid_clear      # 旧记录先作废（pid + 证据标记）：这一行下面是“换进程”
  rm -f "$spawnfile" "$(team_pm_launch_exit_file)" "$(team_pm_launch_tail_file)"    # 上一轮的 pid/退出码/尾屏不许当成这一轮的证据
  team_tmux_respawn_pane "$target" "$cmd" || {
    team_err "respawn-pane 失败：$target"
    team_pm_starting_end
    return 1
  }
  # 记录 pid = **等到有证据**才把 pid 写盘。证据二选一：
  #   (a) 窗口里的进程就是配置的 PM 可执行文件（人工启动的 PM 也走这条）；
  #   (b) 我们 spawn 出来并写下自己 pid 的那个进程还活着且 cwd 在本项目里。
  # 不能 respawn 完立刻读 pane_pid：那一瞬间 tmux 可能还报自己（这正是 M6.5 假存活的来源）。
  # 判据仍是「非 shell 不算证据」：没写下 pid 的进程（比如别人放的 sleep）永远走不到 (b)。
  wait="${TEAM_PM_START_WAIT:-6}"
  i=0
  while [ "$i" -lt "$wait" ]; do
    [ "${i}" -gt 0 ] && sleep 1
    apid="$(team_pm_pane_agent_pid "$target" 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    if [ -n "$apid" ]; then
      team_pm_pid_record "$apid"; team_pm_proof_record argv
      team_pm_metadata_publish "$pm_nonce" || {
        team_pm_launch_diag 'model metadata publication failed' "$cmd" >/dev/null
        team_pm_abort_uncommitted "$target"; return 1;
      }
      team_pm_starting_end
      team_pm_continuity_note   # 延续了就说怎么延续；没延续就明说 + 指出靠 docs/team/** 与 inbox 接手
      TEAM_PM_START_OUTCOME='started'
      return 0
    fi
    apid="$(team_pm_spawn_pid 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    if [ -n "$apid" ]; then
      team_pm_pid_record "$apid"; team_pm_proof_record spawn
      team_pm_metadata_publish "$pm_nonce" || {
        team_pm_launch_diag 'model metadata publication failed' "$cmd" >/dev/null
        team_pm_abort_uncommitted "$target"; return 1;
      }
      team_pm_starting_end
      team_pm_continuity_note
      TEAM_PM_START_OUTCOME='started'
      return 0
    fi
    i=$((i + 1))
  done
  team_pm_starting_end
  # 失败必须留下证据（M8.1 退回点 2）：先把窗口最后几行 + 渲染出的命令 + CLI 退出码写进 state/pm-launch-failed.log，
  # 再停止未提交窗口并报错；诊断在杀窗前保存，下一次启动不能把遗留进程当成功证明。
  local diag why ec
  ec="$(team_pm_launch_exit_code 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  if [ -n "$ec" ]; then why="窗口里的 $(team_pm_cli_name) 立刻退出了（exit code $ec）"
  else why="${wait}s 内既没看到配置的 PM 进程，也没等到我们 spawn 的 pid 写盘"; fi
  diag="$(team_pm_launch_diag "$why" "$cmd")"
  team_err "PM 启动失败：$why"
  team_err "  诊断（窗口最后 30 行 + 渲染出的命令 + 解析到的可执行文件）已写入：$diag"
  team_dim "  手工复现：在隔离窗口跑诊断中的 render；或写绝对路径：TEAM_PM_BIN=/abs/path/<cli> $TEAM_CLI up" >&2
  team_dim "  常见原因：CLI 在窗口的登录 PATH 里不存在（本工具已把裸名字换成解析出的绝对路径）、参数/模型不认、未登录" >&2
  team_pm_abort_uncommitted "$target"
  TEAM_PM_START_OUTCOME='failed'
  return 1
}

# 重启配额：防止 PM 反复崩溃把机器打爆（1 小时内最多 TEAM_PULSE_MAX_RESTARTS 次）。
# M7.2 起这里**只检查**：记账（team_pm_restart_record）发生在真拉起成功之后。
# 以前把「拉起尝试」当「重启」记，失败/超时也吃掉一次配额，于是日志说重启了 2 次而窗口里只有 1 个 PM。
team_pm_restart_allowed() {
  local log attempts now win max n a
  log="$TEAM_STATE_DIR/pm-restarts.log"; attempts="$(team_pm_attempts_file)"
  now="$(date +%s)"; win=3600; max="$TEAM_PULSE_MAX_RESTARTS"
  mkdir -p "$TEAM_STATE_DIR"
  if [ -f "$log" ]; then
    n="$(awk -v now="$now" -v win="$win" '$1 > now - win' "$log" | wc -l | tr -d ' ')"
    if [ "$n" -ge "$max" ]; then
      team_err "PM 在 1 小时内已被重启 $n 次（上限 $max）：先排查崩溃原因（state/watchdog.log、PM 窗口输出）"
      return 1
    fi
  fi
  # 失败/超时的尝试不记「重启」，但 respawn 已经把进程拉起来了 —— 也受限流（否则失败循环没有上限）
  if [ -f "$attempts" ]; then
    a="$(awk -v now="$now" -v win="$win" '$1 > now - win' "$attempts" | wc -l | tr -d ' ')"
    if [ "$a" -ge "$max" ]; then
      team_err "PM 在 1 小时内已尝试拉起 $a 次（上限 $max；成功次数见 state/pm-restarts.log）：先排查拉起失败的原因"
      return 1
    fi
  fi
  return 0
}

# 兼容旧名：V4.0 独立包直接调它检查配额（语义 = 只检查，不记账）
team_pm_can_restart() { team_pm_restart_allowed; }

# 记一次**真的**重启（第 1 列必须是 epoch：配额与历史包都按它算窗口）
team_pm_restart_record() { # <evidence>
  mkdir -p "$TEAM_STATE_DIR"
  printf '%s %s %s\n' "$(date +%s)" "$(team_timestamp)" "${1:--}" >> "$TEAM_STATE_DIR/pm-restarts.log"
  return 0
}

# 拉起**尝试**日志（与 pm-restarts.log 分开）：失败的尝试不算「重启」，否则 "PM 重启了 N 次" 就不是事实；
# 但 respawn 本身会拉起进程，一个「每次都拉不起来」的循环不能无上限（teamsmith 的规范：1 小时内最多
# TEAM_PULSE_MAX_RESTARTS 次），所以配额也看这份计数。行尾带决策证据，出问题时能直接看到为什么拉。
team_pm_attempts_file() { printf '%s\n' "$TEAM_STATE_DIR/pm-start-attempts.log"; }

team_pm_attempt_record() { # <evidence>
  local f
  mkdir -p "$TEAM_STATE_DIR"
  f="$(team_pm_attempts_file)"
  printf '%s %s %s\n' "$(date +%s)" "$(team_timestamp)" "${1:--}" >> "$f"
  if [ "$(wc -l < "$f" || echo 0)" -gt 500 ]; then
    tail -n 500 "$f" > "$f.tmp" && mv "$f.tmp" "$f"
  fi
  return 0
}

# ---------------------------------------------------------------- agent 会话与模型窗口（M4.3）
# 事故（DECISIONS D9 事件 A）：verify 的会话累积到 ~361k tokens（JSONL 1.6MB），用 272k 窗口的模型重派 →
# 立刻 `Context full` + `Connection error` 循环，而 roster 仍显示「pi 在跑」——PM 只能靠读 pane 才发现。
# 这里的零件让「会话大小 vs 模型窗口」在**派单时**和**状态视图里**都看得见。代价约定：
#   * 只 stat 会话 JSONL 的**字节数**，不读内容（roster/ps 每次渲染都会用到它）；
#   * token ≈ 字节 / 4 —— 粗糙估算，只用来发现**数量级**不匹配，别当精确值。
team_pi_agent_dir() { # Pi 的 agent 目录（sessions/ 与模型目录都在它下面）；跟着 TEAM_PI_SETTINGS_FILE 走
  printf '%s\n' "${TEAM_PI_AGENT_DIR:-$(dirname "${TEAM_PI_SETTINGS_FILE:-$HOME/.pi/agent/settings.json}")}"
}

team_pi_session_dir() { # <worktree> → Pi 给这个 cwd 用的会话目录（cwd 编码规则与 Pi 一致）
  local wt="${1:-}" safe
  safe="$(printf '%s' "$wt" | sed -e 's|^/||' -e 's|[/\\:]|-|g')"
  printf '%s/sessions/--%s--\n' "$(team_pi_agent_dir)" "$safe"
}

team_file_bytes() { # <file> → 字节数（stat；不支持时退回 wc -c）
  local f="$1" n
  n="$(stat -c %s "$f" 2>/dev/null || stat -f %z "$f" 2>/dev/null || wc -c < "$f" 2>/dev/null || true)"   # 留：本机可能没这项能力，按回退走
  case "$n" in ''|*[!0-9]*) printf '0\n' ;; *) printf '%s\n' "$n" ;; esac
}

team_session_files() { # <session-id> <worktree> → 该会话的 JSONL（同 id 可能建过多次）
  local sid="${1:-}" wt="${2:-}" d f
  [ -n "$sid" ] || return 0
  d="$(team_pi_session_dir "$wt")"
  [ -d "$d" ] || return 0
  for f in "$d"/*_"$sid".jsonl; do [ -f "$f" ] && printf '%s\n' "$f"; done
  return 0
}

team_session_file() { # <session-id> <worktree> → 最大的那份（没有 → 非 0）
  local f best="" b bestb=-1
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    b="$(team_file_bytes "$f")"
    if [ "$b" -gt "$bestb" ]; then best="$f"; bestb="$b"; fi
  done < <(team_session_files "${1:-}" "${2:-}")
  [ -n "$best" ] || return 1
  printf '%s\n' "$best"
}

team_session_bytes() { # <session-id> <worktree> → 字节数（0 = 没有会话文件）
  local f; f="$(team_session_file "${1:-}" "${2:-}" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  if [ -n "$f" ]; then team_file_bytes "$f"; else printf '0\n'; fi
}

team_session_tokens_est() { # <bytes> → token 估算（字节/4；粗糙，够发现数量级不匹配）
  local b="${1:-0}"
  case "$b" in ''|*[!0-9]*) b=0 ;; esac
  printf '%s\n' "$((b / 4))"
}

team_tokens_human() { # <tokens> → 361k / 1.0M / 512 / ?
  local t="${1:-0}"
  case "$t" in ''|*[!0-9]*) printf '?\n'; return 0 ;; esac
  if [ "$t" -ge 1000000 ]; then awk -v t="$t" 'BEGIN{printf "%.1fM", t/1000000}'
  elif [ "$t" -ge 1000 ]; then printf '%dk' $(((t + 500) / 1000))
  else printf '%d' "$t"; fi
  printf '\n'
}

# `:思考档` 后缀的闭集，就是 Pi 的档位表（P102 design.md 记的 Pi 源码：parseModelPattern 先原样匹配，
# 再在最后一个 `:` 处切、后缀落在 `off|minimal|low|medium|high|xhigh|max` 里才算档位）。窗口解析只在
# 尾段正好是其中之一时才允许去后缀重试；其它 `:` 后缀（如 openai/gpt-6-sol-pro:batch）是真实模型 id
# 的一部分，按原样匹配。
_TEAM_MODEL_THINKING_TIERS="off minimal low medium high xhigh max"

# 窗口查询的候选形态（**唯一一份**去后缀口径）：原样在前；只有尾段落在闭集里才追加去掉它的形态。
# TEAM_MODEL_WINDOWS 与 Pi 模型目录两条来源都必须经这里取候选，不许各写一份。
team_model_window_candidates() { # <provider/model> → 逐行候选（原样优先）
  local want="${1:-}" tier
  [ -n "$want" ] || return 0
  printf '%s\n' "$want"
  case "$want" in *:*) ;; *) return 0 ;; esac
  tier="${want##*:}"
  case " $_TEAM_MODEL_THINKING_TIERS " in
    *" $tier "*) printf '%s\n' "${want%:*}" ;;
  esac
  return 0
}

# 模型窗口（tokens）：TEAM_MODEL_WINDOWS 显式覆盖 → Pi 的模型目录（models.json / models-store.json）。
# 两条来源用同一份候选口径（team_model_window_candidates）：每个候选先按原样比，匹配不到再试去后缀的形态；
# 每个来源内先原样、后去后缀，TEAM_MODEL_WINDOWS 整体仍优先于 Pi 目录（显式覆盖赢过目录）。
# 解析不到 → **空**：调用方必须明说自己不知道并退回保守阈值，绝不猜一个数字出来
# （猜错会让守卫误拦合法派单，或者误放行一个必然 wedge 的组合）。
team_model_window() { # <provider/model 或 model>
  local want="${1:-}" cands cand pair pat w got
  [ -n "$want" ] || return 0
  cands="$(team_model_window_candidates "$want")"   # 一份候选，两条来源共用
  while IFS= read -r cand; do
    [ -n "$cand" ] || continue
    for pair in $(printf '%s' "${TEAM_MODEL_WINDOWS:-}" | tr '\n\t' '  '); do
      case "$pair" in *=*) ;; *) continue ;; esac
      pat="${pair%=*}"; w="${pair#*=}"
      case "$w" in ''|*[!0-9]*) continue ;; esac
      case "$cand" in "$pat"|*/"$pat") printf '%s\n' "$w"; return 0 ;; esac
    done
  done <<< "$cands"
  while IFS= read -r cand; do
    [ -n "$cand" ] || continue
    got="$(team_model_window_from_pi "$cand")"
    if [ -n "$got" ]; then printf '%s\n' "$got"; return 0; fi
  done <<< "$cands"
  return 0
}

# 从 Pi 的模型目录解析窗口：models.json（providers.<p>.models[]）与 models-store.json（<p>.models[]）。
# 宽容的 awk 解析（两种形状都认：provider 键在缩进 ≤ 4 的对象键上，id/contextWindow 同级）；
# 任何解析不到的情况返回空 —— 不猜。
team_model_window_from_pi() { # <provider/model>
  local want="${1:-}" prov model f got
  [ -n "$want" ] || return 0
  case "$want" in */*) prov="${want%%/*}"; model="${want#*/}" ;; *) prov=""; model="$want" ;; esac
  for f in "$(team_pi_agent_dir)/models.json" "$(team_pi_agent_dir)/models-store.json"; do
    [ -f "$f" ] || continue
    got="$(awk -v want_prov="$prov" -v want_model="$model" '
      function lvl(s) { return index(s, "\"") - 1 }
      function keyof(s) { if (s !~ /^[ \t]*"[^"]+"/) return ""; sub(/^[ \t]*"/, "", s); sub(/".*$/, "", s); return s }
      function valof(s) { if (s !~ /:[ \t]*"/) return ""; sub(/^[^:]*:[ \t]*"/, "", s); sub(/".*$/, "", s); return s }
      function numof(s) { if (s !~ /:[ \t]*[0-9]/) return ""; sub(/^[^:]*:[ \t]*/, "", s); sub(/[^0-9].*$/, "", s); return s }
      function field_str(s, key,   t) { if (!match(s, "\"" key "\"[ \t]*:[ \t]*\"")) return ""; t = substr(s, RSTART + RLENGTH); sub(/".*$/, "", t); return t }
      function field_num(s, key,   t) { if (!match(s, "\"" key "\"[ \t]*:[ \t]*[0-9]")) return ""; t = substr(s, RSTART + RLENGTH - 1); sub(/[^0-9].*$/, "", t); return t }
      BEGIN { prov = ""; id = ""; idlv = -1 }
      {
        # 紧凑写法：整个 model 对象在一行里（{"id": "…", … "contextWindow": N}）
        if ($0 ~ /"id"[ \t]*:/ && $0 ~ /"contextWindow"[ \t]*:/) {
          mid = field_str($0, "id"); mn = field_num($0, "contextWindow")
          if (mid != "" && mn != "" && mid == want_model && (want_prov == "" || prov == want_prov || index($0, "\"" want_prov "\"") > 0)) { print mn; exit }
          next
        }
        k = keyof($0)
        if (k == "") next
        if ($0 ~ /\{[ \t]*$/ && k != "providers" && lvl($0) <= 4) { prov = k; id = ""; idlv = -1; next }
        if (k == "id") { id = valof($0); idlv = lvl($0); next }
        if (k == "contextWindow" && id != "" && lvl($0) == idlv) {
          n = numof($0)
          if (n != "" && id == want_model && (want_prov == "" || prov == want_prov)) { print n; exit }
        }
      }' "$f" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
    if [ -n "$got" ]; then printf '%s\n' "$got"; return 0; fi
  done
  return 0
}

# 一个 agent 的「模型 · 会话大小」原始列：model<TAB>tokens<TAB>window<TAB>bytes<TAB>file
team_agent_session_cols() { # <agent>
  local a="$1" wt sid model f b
  team_assignment_load "$a" || { printf '\t\t\t\t\n'; return 0; }
  wt="${TEAM_ASSIGN[worktree]}"; model="${TEAM_ASSIGN[model]}"; sid="${TEAM_ASSIGN[sid]}"
  # P228/R6（OBS1）：模型列只发布模板真的交付了的模型（未交付 → 标出来，不当成在跑的模型）
  team_identity_delivered model || model="$model（未交付）"
  f="$(team_session_file "$sid" "$wt" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  b=""; [ -n "$f" ] && b="$(team_file_bytes "$f")"
  [ -n "$b" ] || [ "${TEAM_ASSIGN[mode]}" != fresh ] || b=0
  printf '%s\t%s\t%s\t%s\t%s\n' "$model" "$([ -z "$b" ] || team_session_tokens_est "$b")" "$(team_model_window "${TEAM_ASSIGN[model]}")" "$b" "${f:-}"
}

# 人看的会话大小："361k/272k ⚠"（无会话 → "-"；窗口解析不到 → "361k/?"）
team_session_size_text() { # <tokens> <window>
  local t="${1:-0}" w="${2:-}"
  case "$t" in ''|*[!0-9]*) t=0 ;; esac
  [ "$t" -gt 0 ] || { printf '%s\n' '-'; return 0; }
  if [ -n "$w" ]; then
    if [ "$t" -gt "$w" ]; then printf '%s/%s ⚠\n' "$(team_tokens_human "$t")" "$(team_tokens_human "$w")"
    else printf '%s/%s\n' "$(team_tokens_human "$t")" "$(team_tokens_human "$w")"; fi
  else printf '%s/?\n' "$(team_tokens_human "$t")"; fi
}

# ---------------------------------------------------------------- 门禁
# 内存守卫（底线 = 不把 RAM/zram 一起打满）：
#   swap 见底 → 拒绝派单（一打满就会被 OOM killer 杀进程，连带 PM 一起挂）
#   RAM 紧张 → 只警告，允许继续（代价是卡顿，不是崩）
# 数据源：TEAM_MEMINFO_FILE（测试/容器显式覆盖）> /proc/meminfo > macOS sysctl > free
# 输出 "avail_mb swap_free_mb swap_total_mb"
team_mem_stats() {
  local f="${TEAM_MEMINFO_FILE:-/proc/meminfo}"
  if [ -r "$f" ] && grep -q '^MemTotal' "$f"; then
    awk '/^MemAvailable/{a=$2} /^MemFree/{if(a=="")a=$2} /^SwapFree/{s=$2} /^SwapTotal/{t=$2}
         END{printf "%d %d %d\n", a/1024, s/1024, t/1024}' "$f"
    return 0
  fi
  if team_have_cmd sysctl; then   # macOS
    local avail swap
    avail="$(vm_stat 2>/dev/null | awk '/page size/ {ps=$8} /Pages free/ {gsub(/\./,"",$3); printf "%d", $3*ps/1048576}')"   # 留：本机可能没这项能力，按回退走
    swap="$(sysctl -n vm.swapusage 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="free"){gsub(/M/,"",$(i+2)); print $(i+2)}}')"   # 留：本机可能没这项能力，按回退走
    [ -n "$avail" ] && { printf '%s %s 0\n' "$avail" "${swap:-0}"; return 0; }
  fi
  if team_have_cmd free; then
    free -m | awk '/^Mem:/{a=$7} /^Swap:/{s=$4; t=$2} END{printf "%d %d %d\n", a, s, t}'
    return 0
  fi
  printf '0 0 0\n'
}

team_available_mb() { team_mem_stats | awk '{print $1}'; }
team_swap_free_mb() { team_mem_stats | awk '{print $2}'; }

# zram / 磁盘 swap 分账（CEP 的教训：zram 的页存在 RAM 里，空闲 swap 里混着被压缩的 RAM）
# 输出 "disk_free disk_total zram_used_pct zram_phys_mb"
team_swap_breakdown() {
  local swapfile="${TEAM_SWAPFILE_PATH:-/proc/swaps}"
  local zram_used=0 zram_total=0 zram_pct=0 zram_phys=0
  local disk_free=0 disk_total=0
  if [ -r "$swapfile" ]; then
    # 逐行看 /proc/swaps：Filename Type Size Used Priority
    while read -r dev type size used prio; do
      case "$dev" in Filename*) continue ;; esac
      # /proc/swaps 的单位是 KB → 统一换成 MB
      size=$((size / 1024)); used=$((used / 1024))
      case "$dev" in
        /dev/zram*) zram_used=$((zram_used + used)); zram_total=$((zram_total + size)) ;;
        *) disk_free=$((disk_free + size - used)); disk_total=$((disk_total + size)) ;;
      esac
    done < "$swapfile"
  fi
  [ "$zram_total" -gt 0 ] && zram_pct=$((zram_used * 100 / zram_total))
  # zram 物理占用（mm_stat 的 mem_used，优先原值 mem_used，其次 mem_used_total）
  local d mm
  for d in /sys/block/zram*/mm_stat; do
    [ -r "$d" ] || continue
    mm="$(awk '{for(i=1;i<=NF;i++) if ($i ~ /^mem_used/) {print $(i+1); exit}}' "$d")"
    if [ -n "$mm" ] && [ "$mm" -gt 0 ]; then zram_phys=$((zram_phys + mm / 1048576))
    else
      mm="$(awk '{print $3}' "$d")"
      [ -n "$mm" ] && [ "$mm" -gt 0 ] && zram_phys=$((zram_phys + mm / 1048576))
    fi
  done
  printf '%s %s %s %s\n' "$disk_free" "$disk_total" "$zram_pct" "$zram_phys"
}

team_mem_guard() {
  local avail swapfree swaptotal min_swap min_total warn_avail min_avail zram_warn
  read -r avail swapfree swaptotal <<< "$(team_mem_stats)"
  local diskfree disktotal zram_pct zram_phys
  read -r diskfree disktotal zram_pct zram_phys <<< "$(team_swap_breakdown)"
  min_swap="${TEAM_MIN_FREE_SWAP_MB:-1024}"
  min_total="${TEAM_MIN_TOTAL_MB:-512}"
  warn_avail="${TEAM_WARN_AVAIL_MB:-4096}"
  min_avail="${TEAM_MIN_AVAIL_MB:-1024}"
  zram_warn="${TEAM_ZRAM_WARN_PCT:-85}"
  [ -n "$avail" ] || return 0

  # 硬线 ①：MemAvailable（zram 里的页也算在 RAM 里，所以这条最能反映真实余量）
  if [ "$min_avail" -gt 0 ] && [ "$avail" -lt "$min_avail" ]; then
    team_err "MemAvailable 只剩 ${avail}MB（底线 ${min_avail}MB）：拒绝派单（机上有 zram=${zram_pct}%）"
    team_err "处理：等一个 agent 结束后重派；或显式降低底线（派单不接受项会给出具体命令）"
    return 1
  fi
  # 硬线 ②：磁盘 swap 空闲（**不计 zram** —— zram 占的是 RAM，不是安全网）
  if [ "$disktotal" -gt 0 ] && [ "$min_swap" -gt 0 ] && [ "$diskfree" -lt "$min_swap" ]; then
    team_err "磁盘 swap 只剩 ${diskfree}MB（底线 ${min_swap}MB，不计 zram）：拒绝派单"
    return 1
  fi
  # 硬线 ③：RAM + 磁盘 swap 的总余量
  if [ "$min_total" -gt 0 ] && [ "$((avail + diskfree))" -lt "$min_total" ]; then
    team_err "MemAvailable + 磁盘 swap 空闲仅 $((avail + diskfree))MB < 底线 ${min_total}MB，拒绝派单"
    return 1
  fi
  if [ "$warn_avail" -gt 0 ] && [ "$avail" -lt "$warn_avail" ]; then
    team_warn "MemAvailable ${avail}MB < ${warn_avail}MB：新 agent 会开始吃 swap/zram，机器会变卡（允许，继续）"
  fi
  if [ "$zram_warn" -gt 0 ] && [ "$zram_pct" -ge "$zram_warn" ]; then
    team_warn "zram 已用 ${zram_pct}%（≥${zram_warn}%，物理 ${zram_phys}MB 压在 RAM 里）：zram 满后基本常满，注意 RAM"
  fi
  return 0
}

# ---------------------------------------------------------------- 临时根解析器（tmp-root-on-disk · P309）
# 解析顺序的**唯一实现**（规格 verification#One resolution decides every temp path, and it says how it
# decided）：
#   TMPDIR（调用进程自己设了、非空） → TEAM_TMP_ROOT（项目契约） → 平台默认
# 为什么 TMPDIR 在前：它是本仓 84 处嵌套夹具做隔离的机制（规格里 12 处场景直接写成 `TMPDIR=D`）；
# 把它排到契约键之后，任何钉了 TEAM_TMP_ROOT 的项目，门禁的隔离断言会集体变红。代价是「环境里一个
# TMPDIR 会盖过项目钉的值」—— 那件事不许静默，由 team_tmp_root_note 打印出来。
# 平台默认是**磁盘**上的 /var/tmp/teamsmith-<ns>（本机 /tmp 是 15 GB tmpfs：夹具写盘 = 吃 RAM，与
# OOM killer 读同一个池；见 change tmp-root-on-disk 的 design.md 与 reports/P306-dev2.md 的读数）；
# /var/tmp 不可写时退回 /tmp。
# 纪律：纯函数，不创建任何东西；相对路径 / 空串 = 具名失败（不猜 CWD 相对的意思），绝不静默回落。
team_tmp_root_default() {
  local base="${TEAM_TMP_DEFAULT_BASE:-/var/tmp}" ns
  if [ -d "$base" ] && [ -w "$base" ]; then
    ns="$(team_project_ns)"
    [ -n "$ns" ] || ns="nosig-00000000"
    printf '%s/teamsmith-%s\n' "${base%/}" "$ns"
  else
    printf '/tmp\n'
  fi
}

team_tmp_root_source() { # → tmpdir | config | default（顺序只在这里实现）
  if [ -n "${TMPDIR:-}" ]; then printf 'tmpdir\n'
  elif [ -n "${TEAM_TMP_ROOT:-}" ]; then printf 'config\n'
  else printf 'default\n'; fi
}

team_tmp_root_raw() { # 解析出的路径（未归一化、未校验；诊断与比较用）
  case "$(team_tmp_root_source)" in
    tmpdir) printf '%s\n' "${TMPDIR:-}" ;;
    config) printf '%s\n' "${TEAM_TMP_ROOT:-}" ;;
    *) team_tmp_root_default ;;
  esac
}

team_tmp_root__norm() { # <path> → 去掉尾随 /（根 "/" 保持）
  local p="${1:-}"
  while [ "${#p}" -gt 1 ] && [ "${p%/}" != "$p" ]; do p="${p%/}"; done
  printf '%s\n' "$p"
}

team_tmp_root() { # → 绝对路径；相对/空 = 具名失败（rc=1，stdout 不印路径）
  local p src
  src="$(team_tmp_root_source)"; p="$(team_tmp_root_raw)"
  case "$p" in
    /*) team_tmp_root__norm "$p"; return 0 ;;
    '') team_err "临时根解析失败：来源 $src 给的是空路径"
        team_err "  修法：给绝对路径（TEAM_TMP_ROOT=/var/tmp/... 或 TMPDIR=/abs/dir），或清掉它走平台默认"
        return 1 ;;
    *)  team_err "临时根解析失败：来源 $src 给的 [$p] 不是绝对路径（相对路径不猜 CWD）"
        team_err "  修法：给绝对路径（TEAM_TMP_ROOT=/var/tmp/... 或 TMPDIR=/abs/dir），或清掉它走平台默认"
        return 1 ;;
  esac
}

team_tmp_root_source_text() { printf 'source=%s\n' "$(team_tmp_root_source)"; }

# 一行「它是怎么解析出来的」；TMPDIR 盖过项目钉的值时**必须**说出来（静默不允许）。
team_tmp_root_note() {
  local src
  src="$(team_tmp_root_source)"
  case "$src" in
    tmpdir)
      if [ -n "${TEAM_TMP_ROOT:-}" ] \
         && [ "$(team_tmp_root__norm "$TEAM_TMP_ROOT")" != "$(team_tmp_root__norm "${TMPDIR:-}")" ]; then
        printf 'source=tmpdir（项目配置 TEAM_TMP_ROOT=%s 未生效：环境里的 TMPDIR 赢了）' "$TEAM_TMP_ROOT"
        return 0
      fi
      printf 'source=tmpdir' ;;
    config) printf 'source=config' ;;
    *) printf 'source=default' ;;
  esac
}

team_tmp_root_usable() { # <path> → 0 = 存在、是目录、可写
  local p="${1:-}"
  if [ -n "$p" ] && [ -d "$p" ] && [ -w "$p" ]; then return 0; fi
  return 1
}
team_tmp_root_stat_path() { # <path> → 存在就是它；否则最近的存在祖先（只读面判余量用；不创建）
  local p="${1:-}" d
  [ -n "$p" ] || return 1
  d="$p"
  while [ "$d" != "/" ] && [ ! -e "$d" ]; do d="$(dirname "$d")"; done
  printf '%s\n' "$d"
}

team_tmp_root_ancestor_note() { # <path> → "" 或「（尚未创建，按 <祖先> 的文件系统判）」
  local p="${1:-}" a
  [ -n "$p" ] || return 0
  [ -e "$p" ] && return 0
  a="$(team_tmp_root_stat_path "$p" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  [ -n "$a" ] || return 0
  printf '（尚未创建，按 %s 的文件系统判）' "$a"
}

# ---------------------------------------------------------------- 只读面的子进程环境（P427）
# 只读面不许替操作者把根建出来（规格 verification：`never created by a read-only surface`），
# 也**不许把这份写入挪到另一个目录**去换个地方污染（独立复核 2026-11-09：把子进程 TMPDIR 指到
# 最近的存在祖先，于是缓存落在了被检的基准目录里 —— 只是换了个地方留下东西）。
# 写入的来源是**子进程自己**：Node ≥ 23 的编译缓存、jiti 的转换缓存、pi 插件（magic-context）的
# 日志默认都落在 `os.tmpdir()` 下，并会把那个目录递归建出来。2026-11-07 夜间实测：
# `TMPDIR=<尚不存在的目录> pi --version` 把整个根建了出来（里面是 `node-compile-cache/`）。
# 所以只读面交给子进程的不是「另一个临时目录」，而是**关掉这些写入的开关**（探针命令用环境变量
# 关缓存是既有做法，同 GIT_OPTIONAL_LOCKS=0 / PIP_NO_CACHE_DIR=1）；TMPDIR 原样不动。
# 根不存在时：余量行照旧按最近的存在祖先判、报告照旧读解析出的那个根。
# 新的写入者会被 §40 咬住（「显式根跑完仍然不存在」「默认基准下一个条目没多」）—— 到那时在这里
# 补一个开关，而不是换目录。
team_readonly_run() { # <cmd> [args...] → 子进程的 stdout/stderr/rc 原样
  NODE_DISABLE_COMPILE_CACHE=1 JITI_FS_CACHE=false MAGIC_CONTEXT_LOG_PATH=/dev/null "$@"
}

# 「谁负责建这个还不存在的根」——只对**不存在**的根说话（存在时返回空串）。三条腿三种答案，
# 绝不用一句话糊过去（V59 §1.4：把「不会被创建」这层意思按 source 挡住，配置来的根就只剩「还没有」，
# 读者会以为它会自己出现）：
#   default        → 本命令（只读面）不建，第一个写盘命令在运行时按需建（0700）；
#   config/tmpdir  → **任何命令都不代建**（team_tmp_root_prepare 只对默认腿 mkdir），要操作者自己建，
#                    所以给出可复制的 mkdir 命令 + 「换个已存在的可写目录」两个出口。
team_tmp_root_creation_note() { # <path> → "" 或「谁建它」的人话
  local p="${1:-}" src
  [ -n "$p" ] || return 0
  [ -e "$p" ] && return 0
  src="$(team_tmp_root_source)"
  case "$src" in
    default)
      printf '默认根本命令不建：由夹具/门禁在运行时按需创建（0700）' ;;
    config)
      printf "这个根不会被自动创建（任何命令都不代建）：先 mkdir -p -m 700 '%s'，或把 TEAM_TMP_ROOT 改到已存在的可写目录" "$p" ;;
    tmpdir)
      printf "这个根不会被自动创建（任何命令都不代建）：先 mkdir -p -m 700 '%s'，或把 TMPDIR 改到已存在的可写目录" "$p" ;;
    *)
      printf "这个根不会被自动创建（任何命令都不代建）：先 mkdir -p -m 700 '%s'" "$p" ;;
  esac
}

# 写盘前的准备：**默认腿**的目录按需建（0700，本变更里唯一被自动创建的目录）；显式选定的根
# （TMPDIR / TEAM_TMP_ROOT）必须已经存在且可写 —— 绝不代建、绝不回落。
team_tmp_root_prepare() {
  local p src
  src="$(team_tmp_root_source)"
  p="$(team_tmp_root)" || return 1
  if [ "$src" = "default" ]; then
    [ -d "$p" ] && { [ -w "$p" ] && return 0; }
    if mkdir -p -m 700 -- "$p" 2>/dev/null && [ -w "$p" ]; then   # 留：失败由紧随其后的 team_err 具名报告（这里只免掉重复噪音）
      printf '临时根目录已创建：%s（source=default，0700）\n' "$p" >&2
      return 0
    fi
    team_err "临时根不可用：$p 建不出来（只读 / ENOSPC / 权限）"
    team_err "  修法：mkdir -p -m 700 '$p'（或把 TEAM_TMP_ROOT 指到已存在的可写目录）"
    return 1
  fi
  team_tmp_root_usable "$p" && return 0
  local why="不存在"
  [ -e "$p" ] && { [ -d "$p" ] || why="不是目录"; [ -d "$p" ] && [ ! -w "$p" ] && why="不可写"; }
  team_err "临时根不可用：$p（source=$src）$why"
  team_err "  修法：mkdir -p '$p' 并确保可写；或把 $([ "$src" = "tmpdir" ] && printf 'TMPDIR' || printf 'TEAM_TMP_ROOT') 改到已存在的可写目录"
  return 1
}

# ---------------------------------------------------------------- 磁盘/inode 腿（P144 · capacity-floor-disk）
# 一次真实事故（D67）：`/tmp` 是共享 tmpfs，被门禁夹具填满后 pi 以 ENOSPC 死在回合中间（报告与证据全丢）。
# 旧的内存腿只看 RAM/swap，于是 worker 是在文件系统已经贴墙时被拉起来的 —— 这里补上磁盘/inode 读数，
# 并用**同一份读数**做派单前的拒绝判断（doctor / capacity.log / 面板读的都是这几个函数，不另造一份）。
#
# 读数口径（change design D3）：
#   team_disk_stats <path> → "total_kb<TAB>avail_kb<TAB>itotal<TAB>ifree<TAB>fsid>"
#     * 生产：`df -P -k` 与 `df -P -i` 的第 2 行；fsid = df 的挂载点（同一个挂载点 = 同一个文件系统，
#       于是 /tmp 与工作树落在同一个 fs 时只判一次、只印一次）。
#     * 夹具：TEAM_DISK_STATS_FILE（`path<TAB>total<TAB>avail<TAB>itotal<TAB>ifree`，最长前缀匹配；
#       这就是 TEAM_MEMINFO_FILE 的同一招）；fsid = 命中的行路径。
#     * 读不到（df 失败 / 缺列 / 非数字 / 夹具里没有行）→ 字段留空；调用方**绝不**据此拒绝或猜数。
#     * itotal 空 / 0 / "-" = 这个文件系统不报 inode 表 → inode 腿不适用（ifree 也留空）。
team__disk_norm() { # <total> <avail> <itotal> <ifree> <fsid> → 归一化的五字段行（空字段印 "-"）
  local t="$1" a="$2" it="$3" iff="$4" id="$5"
  # 字节腿：总数与可用都必须是纯数字；任缺一个 → 这条腿读不到（空）
  case "$t" in ''|*[!0-9]*) t="" ;; esac
  case "$a" in ''|*[!0-9]*) a="" ;; esac
  [ -n "$a" ] || t=""
  # inode 腿：itotal 空/0/"-" = 不报 inode 表（n/a）；ifree 非数字 = 这条腿读不到
  case "$it" in ''|'-'|*[!0-9]*) it="" ;; esac
  case "$iff" in ''|'-'|*[!0-9]*) iff="" ;; esac
  if [ -z "$it" ] || [ "$it" -eq 0 ]; then it=""; iff=""; fi
  [ -n "$it" ] || iff=""
  printf '%s\t%s\t%s\t%s\t%s\n' "${t:--}" "${a:--}" "${it:--}" "${iff:--}" "${id:--}"
}

# 按 tab 精确切 5 列（空字段不折叠；bash 的 IFS 会把连续 tab 当一个分隔符，这里不能用 read）
team__disk_split5() { # <line> → _S1.._S5
  local line="$1" rest
  _S1="${line%%$'\t'*}"; rest="${line#*$'\t'}"
  _S2="${rest%%$'\t'*}"; rest="${rest#*$'\t'}"
  _S3="${rest%%$'\t'*}"; rest="${rest#*$'\t'}"
  _S4="${rest%%$'\t'*}"; rest="${rest#*$'\t'}"
  _S5="$rest"
}

team_disk_stats() { # <path> → "total_kb<TAB>avail_kb<TAB>itotal<TAB>ifree<TAB>fsid>"（读不到 = 每列 "-"）
  local p="$1" f="${TEAM_DISK_STATS_FILE:-}" best_ln=0 bt="" ba="" bi="" bf="" bid="" ln line
  if [ -n "$f" ] && [ -r "$f" ]; then
    while IFS= read -r line; do
      case "$line" in ''|'#'*) continue ;; esac
      case "$line" in *$'\t'*$'\t'*$'\t'*$'\t'*) ;; *) continue ;; esac   # 列数不够的畸形行：当没有这行
      team__disk_split5 "$line"
      case "$p" in "$_S1"|"$_S1"/*)
        ln=${#_S1}
        [ "$ln" -gt "$best_ln" ] && { best_ln=$ln; bt="$_S2"; ba="$_S3"; bi="$_S4"; bf="$_S5"; bid="$_S1"; } ;;
      esac
    done < "$f"
    [ -n "$bid" ] || { printf -- '-\t-\t-\t-\t-\n'; return 0; }
    team__disk_norm "$bt" "$ba" "$bi" "$bf" "$bid"
    return 0
  fi
  local k i t a it iff mnt ap
  k="$(df -P -k "$p" 2>/dev/null)" || k=""   # 留：查不到=空答案（不是故障）
  if [ -z "$k" ]; then
    # P309：未创建的路径（默认腿的根第一次用之前）按**最近的存在祖先**读 —— 同一个文件系统、只读、不创建。
    # 夹具表那条腿不走这里：表按**给定的路径**做最长前缀匹配（夹具断言的就是它写的那一行）。
    ap="$(team_tmp_root_stat_path "$p" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
    [ -n "$ap" ] && [ "$ap" != "$p" ] && k="$(df -P -k "$ap" 2>/dev/null)" || k=""   # 留：查不到=空答案（不是故障）
  fi
  [ -n "$k" ] || { printf -- '-\t-\t-\t-\t-\n'; return 0; }
  i="$(df -P -i "$p" 2>/dev/null)" || i=""   # 留：查不到=空答案（不是故障）
  t="$(printf '%s\n' "$k" | awk 'NR==2{print $2}')"
  a="$(printf '%s\n' "$k" | awk 'NR==2{print $4}')"
  mnt="$(printf '%s\n' "$k" | awk 'NR==2{print $6}')"
  it="$(printf '%s\n' "$i" | awk 'NR==2{print $2}')"
  iff="$(printf '%s\n' "$i" | awk 'NR==2{print $4}')"
  team__disk_norm "$t" "$a" "$it" "$iff" "$mnt"
}

# 进程内读者（tab 字段可能是空的，bash 的 IFS 会把连续 tab 折叠，所以走 "-" 占位再还原）：
#   team__disk_stats <path> → _D_T / _D_A / _D_IT / _D_IFF / _D_ID（空串 = 读不到或不适用）
team__disk_stats() {
  local t a it iff id
  IFS=$'\t' read -r t a it iff id < <(team_disk_stats "$1")
  _D_T=""; _D_A=""; _D_IT=""; _D_IFF=""; _D_ID=""
  case "${t:--}" in '-'|'') ;; *) _D_T="$t" ;; esac
  case "${a:--}" in '-'|'') ;; *) _D_A="$a" ;; esac
  case "${it:--}" in '-'|'') ;; *) _D_IT="$it" ;; esac
  case "${iff:--}" in '-'|'') ;; *) _D_IFF="$iff" ;; esac
  case "${id:--}" in '-'|'') ;; *) _D_ID="$id" ;; esac
}

# <KB> → 人话（与 P53 的临时根行同一口径：GB/MB/KB 三档）
team_disk_human_kb() {
  local kb="${1:-0}"
  case "$kb" in ''|*[!0-9]*) kb=0 ;; esac
  if [ "$kb" -ge 1048576 ]; then awk -v k="$kb" 'BEGIN{printf "%.1f GB", k/1048576}'
  elif [ "$kb" -ge 1024 ]; then awk -v k="$kb" 'BEGIN{printf "%.1f MB", k/1024}'
  else printf '%s KB' "$kb"; fi
}

# 一条读数的人话（可见面共用）：可用 7.4 GB（inode 3017869）/（inode n/a）/ 无法读取
team_disk_reading_text() { # <total_kb> <avail_kb> <itotal> <ifree>
  local a="$2" it="$3" iff="$4" ino
  if [ -z "$a" ]; then printf '无法读取'; return 0; fi
  if [ -z "$it" ]; then ino="n/a"
  elif [ -z "$iff" ]; then ino="无法读取"
  else ino="$iff"; fi
  printf '可用 %s（inode %s）' "$(team_disk_human_kb "$a")" "$ino"
}

# 这条路径在读数里的身份（派单腿只判这两类路径；其余按工作树处理）。P309 起比较的是**解析出的**根。
team_disk_label() { # <path> → 临时根 / 工作树
  local p="$1" tmp
  tmp="$(team_tmp_root 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  if [ -n "$tmp" ] && [ "$p" = "$tmp" ]; then printf '临时根'; else printf '工作树'; fi
}

# 生成一条可直接执行的清理命令：调用工作树、配置、脚本与路径全部 shell-quote。
# 正常路线保留当前 resolver 来源；只有显式选择旧基准时才给该次调用设置 TMPDIR。
team_tmp_hygiene_command() { # <status|dry-run|sweep> [旧基准] [附加参数…]
  local mode="$1" legacy="${2:-}"
  [ "$#" -gt 0 ] && shift
  [ "$#" -gt 0 ] && shift
  local script root config cmd arg
  local -a env_unsets=() env_values=()
  script="${TEAM_SKILL_DIR:-$SELF_DIR/..}/tests/tmp-hygiene.sh"
  root="${TEAM_ROOT:-${TEAM_CWD:-$PWD}}"
  config="${TEAM_CONFIG_FILE:-}"
  case "$config" in
    '') ;;
    /*) ;;
    *) config="${TEAM_CWD:-$PWD}/$config" ;;
  esac
  # 用 env 显式重放有效覆盖；原 shell 里可能仍导出的同名变量不能改变这次诊断。
  if [ -n "$legacy" ]; then
    env_values+=("TMPDIR=$legacy")
  elif [ -n "${TMPDIR:-}" ]; then
    env_values+=("TMPDIR=$TMPDIR")
  else
    env_unsets+=(-u TMPDIR)
  fi
  if [ "${TEAM_TMP_ROOT+x}" = "x" ]; then env_values+=("TEAM_TMP_ROOT=$TEAM_TMP_ROOT"); else env_unsets+=(-u TEAM_TMP_ROOT); fi
  if [ "${TEAM_DOCS_DIR+x}" = "x" ]; then env_values+=("TEAM_DOCS_DIR=$TEAM_DOCS_DIR"); else env_unsets+=(-u TEAM_DOCS_DIR); fi
  if [ "${TEAM_TMP_DEFAULT_BASE+x}" = "x" ]; then env_values+=("TEAM_TMP_DEFAULT_BASE=$TEAM_TMP_DEFAULT_BASE"); else env_unsets+=(-u TEAM_TMP_DEFAULT_BASE); fi
  [ -n "$config" ] || env_unsets+=(-u TEAM_CONFIG_FILE)
  printf -v cmd 'env'
  # env 遇到首个 KEY=value 就结束选项解析：所有 -u 必须先于所有赋值。
  for arg in "${env_unsets[@]}" "${env_values[@]}"; do printf -v cmd '%s %q' "$cmd" "$arg"; done
  printf -v cmd '%s bash %q --root %q' "$cmd" "$script" "$root"
  if [ -n "$config" ]; then printf -v cmd '%s --config %q' "$cmd" "$config"; fi
  case "$mode" in
    status) cmd="$cmd --status" ;;
    dry-run) cmd="$cmd --sweep --dry-run" ;;
    sweep) cmd="$cmd --sweep" ;;
    *) return 2 ;;
  esac
  for arg in "$@"; do printf -v cmd '%s %q' "$cmd" "$arg"; done
  printf '%s\n' "$cmd"
}

# 拒绝时的修法（D6：归属有据的回收才是修法 —— 临时根走 tmp-hygiene 的归属证明，工作树只腾自己的路径）
team_disk_remedy() { # <path> → 可逐条执行的清单 / 预览 / 回收命令
  local p="$1" tmp inventory preview sweep
  tmp="$(team_tmp_root 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  if [ -n "$tmp" ] && [ "$p" = "$tmp" ]; then
    inventory="$(team_tmp_hygiene_command status)" || return 1
    preview="$(team_tmp_hygiene_command dry-run)" || return 1
    sweep="$(team_tmp_hygiene_command sweep)" || return 1
    printf '%s\n%s\n%s\n' "$inventory" "$preview" "$sweep"
  else
    printf '腾空这个文件系统：%s（清掉占用它的产物；本工具不代删）' "$p"
  fi
}

# 派单前的磁盘/inode 守卫：0 = 放行，1 = 拒绝（拒绝理由逐条打印，含路径/读数/阈值/修法/逃生口令）。
# 三条纪律（design D3/D7）：读不到不判、inode 表不适用只判字节、同一个文件系统只判一次。
team_disk_guard() { # <path...>
  local min_mb="${TEAM_TMP_MIN_FREE_MB:-1024}" min_ino="${TEAM_TMP_MIN_FREE_INODES:-100000}"
  case "$min_mb" in ''|*[!0-9]*) min_mb=1024 ;; esac
  case "$min_ino" in ''|*[!0-9]*) min_ino=100000 ;; esac
  local p t a it iff id seen_ids=" " seen_paths=" " crossed rc=0 measure note
  for p in "$@"; do
    [ -n "$p" ] || continue
    # P309：读的是解析出的那个根（不是这里再算的默认）；未创建时按最近的存在祖先读（只读、不创建，
    # 见 team_disk_stats）。夹具表仍按给定的路径匹配。
    note="$(team_tmp_root_ancestor_note "$p")"
    team__disk_stats "$p"; t="$_D_T"; a="$_D_A"; it="$_D_IT"; iff="$_D_IFF"; id="$_D_ID"
    [ -n "$a" ] || continue                       # 读不到 → 不判、不说（绝不猜一个数字来拒绝）
    if [ -n "$id" ]; then                          # 同一个文件系统只判一次（真实 df 用挂载点；夹具用命中的行）
      case "$seen_ids" in *" $id "*) continue ;; esac
      seen_ids="$seen_ids$id "
    else
      case "$seen_paths" in *" $p "*) continue ;; esac
      seen_paths="$seen_paths$p "
    fi
    crossed=""
    if [ "$min_mb" -gt 0 ] && [ "$a" -lt "$((min_mb * 1024))" ]; then
      crossed="可用 $(team_disk_human_kb "$a") < 底线 ${min_mb}MB"
    fi
    if [ -n "$it" ] && [ -n "$iff" ] && [ "$min_ino" -gt 0 ] && [ "$iff" -lt "$min_ino" ]; then
      crossed="${crossed:+$crossed、}inode 可用 ${iff} < 底线 ${min_ino}"
    fi
    [ -n "$crossed" ] || continue
    rc=1
    team_err "$(team_disk_label "$p") $p$note 磁盘不足（$crossed）：拒绝派单"
    team_err "  读数：$(team_disk_reading_text "$t" "$a" "$it" "$iff")（总 $(team_disk_human_kb "${t:-0}")）"
    [ "$(team_disk_label "$p")" = "临时根" ] && team_err "  来源：$(team_tmp_root_note)"
    team_err "  修法："
    team_disk_remedy "$p" >&2
    team_err "  或显式冒险：TEAM_TMP_MIN_FREE_MB=0（关字节腿）/ TEAM_TMP_MIN_FREE_INODES=0（关 inode 腿）team dispatch …"
  done
  return "$rc"
}

# 粗略估算还能再加几个 agent（team ps 显示用；TEAM_AGENT_MEM_MB 是经验值）
team_agent_capacity() {
  local avail swapfree per min_total n diskfree
  read -r avail swapfree _ <<< "$(team_mem_stats)"
  read -r diskfree _ _ _ <<< "$(team_swap_breakdown)"
  swapfree="$diskfree"   # 只把磁盘 swap 当余量
  per="${TEAM_AGENT_MEM_MB:-6144}"; min_total="${TEAM_MIN_TOTAL_MB:-512}"
  [ "$per" -gt 0 ] || { printf '?'; return 0; }
  n=$(( (avail + swapfree - min_total) / per ))
  [ "$n" -lt 0 ] && n=0
  printf '%s' "$n"
}

# 容量读数（P144 起带磁盘/inode 腿）：RAM 在最前、agent 估算在最后，中间是每个被判文件系统的一段。
# 默认判「临时根 + 工作树根」（无目标的共享面）；派单传自己真正要写的两个路径。
# 同一个文件系统只印一次；读不到印「无法读取」，不适用印 n/a —— 都不编数字。
team_capacity_line() {
  local avail swapfree swaptotal diskfree disktotal zram_pct zram_phys
  read -r avail swapfree swaptotal <<< "$(team_mem_stats)"
  read -r diskfree disktotal zram_pct zram_phys <<< "$(team_swap_breakdown)"
  local zram_note=""
  [ "$zram_pct" -gt 0 ] && zram_note="，zram 用 ${zram_pct}%${zram_phys:+/物理 ${zram_phys}MB}"
  local -a paths=("$@")
  [ "${#paths[@]}" -gt 0 ] || paths=("$(team_tmp_root 2>/dev/null || true)" "${TEAM_MAIN_ROOT:-$PWD}/${TEAM_WORKTREES_DIR:-.worktrees}")   # 留：查不到=空答案（不是故障）
  local disk="" p t a it iff id seen=" " srcnote note
  for p in "${paths[@]}"; do
    [ -n "$p" ] || continue
    note="$(team_tmp_root_ancestor_note "$p")"
    team__disk_stats "$p"; t="$_D_T"; a="$_D_A"; it="$_D_IT"; iff="$_D_IFF"; id="$_D_ID"
    if [ -n "$id" ]; then
      case "$seen" in *" $id "*) continue ;; esac
      seen="$seen$id "
    fi
    srcnote=""
    [ "$(team_disk_label "$p")" = "临时根" ] && srcnote="· $(team_tmp_root_note) "
    disk="$disk$(team_disk_label "$p") $p$note $(team_disk_reading_text "$t" "$a" "$it" "$iff")${srcnote:+ $srcnote}｜ "
  done
  printf 'RAM 可用 %sMB%s ｜ 磁盘 swap 空闲 %sMB%s ｜ %s估算可再加 %s 个 agent\n' \
    "$avail" "" "${diskfree}" "$zram_note" "$disk" "$(team_agent_capacity)"
}

# ---------------------------------------------------------------- 巡检待办
# “有没有值得把 PM 叫醒的事”——只统计团队需要 PM 处理的事，
# 不把 watchdog 自己写的记录算进去（否则会造成“自己叫醒自己”的循环）。
# 报告算不算“待复验”：必须像一份**任务**报告 ——
#   ① 文件名前缀是任务 ID，且 ② 该 ID 在 BOARD 里有行（或 docs/<docs>/tasks/<ID>-*.md 存在）
# 这样 PM 自己的里程碑/结项报告（reports/P2-closure.md 之类）不会被一直当成待复验。
# F6：任务 id 里**可以带 '-'**（API-2、M6.4-verify…）。旧实现用 `id="${base%%-*}"` 切名字，
# reports/API-2-dev.md 会被判成 id=API 的报告：真报告掉进「忽略的非任务报告」，永远不变成待复验。
# 现在按「最长已知任务 id 前缀」匹配；已知来源 = BOARD 行 + docs/<docs>/tasks/<id>-*.md。
team_task_id_known() { # <候选 id> → 0=看起来是个真任务 id
  local id="$1" t
  [ -n "$id" ] || return 1
  # M50：纪元内 memo（只看板行/任务书 glob 的纯判定，digest 一拍问它两千多次）
  if team_scan_cache_on && [ -n "${_TEAM_TID_KNOWN[$id]+x}" ]; then
    [ "${_TEAM_TID_KNOWN[$id]}" = "1" ]
    return
  fi
  local rc=1
  if team_board_has "$id"; then rc=0
  elif [ -f "$TEAM_DOCS_ABS/tasks/$id.md" ]; then rc=0
  else
    for t in "$TEAM_DOCS_ABS/tasks/$id-"*.md; do [ -f "$t" ] && { rc=0; break; }; done
  fi
  if team_scan_cache_on; then
    if [ "$rc" -eq 0 ]; then _TEAM_TID_KNOWN[$id]=1; else _TEAM_TID_KNOWN[$id]=0; fi
  fi
  return "$rc"
}

team_report_task_id() { # <报告文件> → 任务 id
  team__report_task_id "$1"; printf '%s\n' "$_R"
}

team__report_task_id() { # <报告文件> → _R = 任务 id（M50 进程内变体）
  # 逐个前缀试（长 → 短）：API-2-dev → API-2-dev / API-2 / API，第一个「已知」的胜出；
  # 都不认识时退回旧的「第一个 '-' 前」启发式（行为不变，非任务报告照样被忽略但可见）。
  local f="$1" base p c
  # M50：纪元内 memo（结果是 basename 与已知 id 集合的纯函数；digest 一拍对同一文件问三遍）
  if team_scan_cache_on && [ -n "${_TEAM_REP_TID[$f]+x}" ]; then
    _R="${_TEAM_REP_TID[$f]}"; return 0
  fi
  base="${f##*/}"; base="${base%.md}"   # 同 basename "$f" .md（reports glob 不匹配点文件，无空名边界）
  local -a cands=()
  p="$base"
  while :; do
    cands+=("$p")
    case "$p" in *-*) p="${p%-*}" ;; *) break ;; esac
  done
  for c in "${cands[@]}"; do
    if team_task_id_known "$c"; then
      if team_scan_cache_on; then _TEAM_REP_TID[$f]="$c"; fi
      _R="$c"; return 0
    fi
  done
  c="${base%%-*}"
  if team_scan_cache_on; then _TEAM_REP_TID[$f]="$c"; fi
  _R="$c"
}

team_report_is_task() { # <file> <id>
  local f="$1" id="$2"
  [ -n "$id" ] || return 1
  # M50：纪元内 memo（digest 一拍对同一（文件， id) 问三遍；键分隔符 | 不会出现在仓库路径里）
  if team_scan_cache_on && [ -n "${_TEAM_REP_ISTASK[$f|$id]+x}" ]; then
    [ "${_TEAM_REP_ISTASK[$f|$id]}" = "1" ]
    return
  fi
  local rc=1
  case "$id" in _*|.*) ;; *)
    case "${f##*/}" in
      *-closure*|*-summary*|*-milestone*|*closure-*|*summary-*) ;;
      *)
        # 标题必须是 "# <ID> · …"（ID 打头），否则视为非任务报告。
        # M50：sed+grep 两个 fork 换成 bash 内建读第一行 + ERE 匹配（team_regex_escape 是纯 bash）。
        # 语义对齐说明：原 grep 模式里的 $id 未转义（regex 元字符被当通配符）—— id 只可能来自
        # 「已知任务前缀」（字母数字与 . - _），转义后与旧行为等价，且更严（通配误配的旧歪路被堵死）。
        local _first="" _esc
        IFS= read -r _first < "$f" 2>/dev/null || true   # 留：查不到=空答案（不是故障）
        if [ -n "${_TEAM_ID_ESC[$id]+x}" ]; then _esc="${_TEAM_ID_ESC[$id]}"
        else _esc="$(team_regex_escape "$id")"; _TEAM_ID_ESC[$id]="$_esc"; fi
        if [[ "$_first" =~ ^#[[:space:]]+${_esc}([[:space:]]|·|:|$) ]]; then
          if team_board_row "$id" >/dev/null 2>&1; then rc=0
          else
            local t
            for t in "$TEAM_DOCS_ABS/tasks/$id-"*.md; do [ -f "$t" ] && { rc=0; break; }; done
          fi
        fi ;;
    esac ;;
  esac
  if team_scan_cache_on; then
    if [ "$rc" -eq 0 ]; then _TEAM_REP_ISTASK[$f|$id]=1; else _TEAM_REP_ISTASK[$f|$id]=0; fi
  fi
  return "$rc"
}

team_reports_pending_list() { # → 每行 "<显示名>\t<路径>"，只列**真任务**报告（主工作树 + 各 agent worktree）
  local glob base id ids=" "
  for glob in "$TEAM_DOCS_ABS/reports/"*.md "$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR"/*/"$TEAM_DOCS_DIR"/reports/*.md; do
    [ -f "$glob" ] || continue
    base="${glob##*/}"; base="${base%.md}"; team__report_task_id "$glob"; id="$_R"
    [ -f "$TEAM_DOCS_ABS/reviews/$id.md" ] && continue
    case "$ids" in *" $id "*) continue ;; esac
    team_report_is_task "$glob" "$id" || continue
    ids="$ids$id "
    printf '%s\t%s\n' "$base" "$glob"
  done
}

team_reports_pending() { # 报告已交但未复验的**任务**数
  team_reports_pending_list | wc -l | tr -d ' '
}

team_reports_ignored() { # 被上面规则排除掉的报告（供 digest 提示，不静默丢）
  # M50：纪元内 memo（digest 在 [2]/[3] 各问一次，扫描只跑一遍）
  if team_scan_cache_on && [ "${_TEAM_IGNORED_EPOCH:-}" = "$_TEAM_SCAN_EPOCH" ]; then
    printf '%s' "$_TEAM_IGNORED_OUT"; return 0
  fi
  local f base id glob out=""
  for glob in "$TEAM_DOCS_ABS/reports/"*.md; do
    [ -f "$glob" ] || continue
    base="${glob##*/}"; base="${base%.md}"; team__report_task_id "$glob"; id="$_R"
    [ -f "$TEAM_DOCS_ABS/reviews/$id.md" ] && continue
    team_report_is_task "$glob" "$id" || out="${out}${glob##*/}"$'\n'   # 原实现打 basename（带 .md）
  done
  if team_scan_cache_on; then _TEAM_IGNORED_OUT="$out"; _TEAM_IGNORED_EPOCH="$_TEAM_SCAN_EPOCH"; fi
  printf '%s' "$out"
}

team_board_counts_direct() { # [file|-] → "todo wip review blocked"
  local f="${1:-$TEAM_DOCS_ABS/BOARD.md}" view
  view="$(_team_board_task_view_direct "$f")" || return
  local counts="${view%%$'\n'*}"
  printf '%s\n' "${counts:-0 0 0 0}"
}

# M50：带缓存的公共读口（列布局/ids/计数在纪元内只读一次；输出去自重命名前的直读实现）
team_board_cols() {
  if team_scan_cache_on; then
    _team_board_cache_load
    if [ "$_TEAM_BOARD_BROKEN" != "1" ]; then   # 坏源不冒充：落回直读（M50/27-b）
      [ -n "$_TEAM_BOARD_COLS" ] && printf '%s\n' "$_TEAM_BOARD_COLS"
      return 0
    fi
  fi
  team_board_cols_direct
}

team_board_counts() { # → "todo wip review blocked"
  if team_scan_cache_on; then
    _team_board_cache_load
    if [ "${_TEAM_BOARD_TASK_VIEW+x}" ]; then
      local counts="${_TEAM_BOARD_TASK_VIEW%%$'\n'*}"
      printf '%s\n' "${counts:-0 0 0 0}"
      return 0
    fi
  fi
  team_board_counts_direct
}

team_pending_counts() { # → "inbox reports todo wip review blocked stopped meetings"
  local a n inbox=0 stopped=0 task
  # 未读通知按**收件人**算（含 pm 与任何有收件箱文件的名字），不是只按名册
  for a in $(team_inbox_recipients); do
    n="$(team_inbox_new "$a")"; inbox=$((inbox + n))
  done
  for a in $(team_agents); do
    task="$(team_state_get "$a" task '')"
    if [ -n "$task" ] && ! team_agent_live "$a"; then stopped=$((stopped + 1)); fi
  done
  local bc; bc="$(team_board_counts)"
  local todo wip review blocked; read -r todo wip review blocked <<< "$bc"
  if [ "$TEAM_PULSE_PENDING_BOARD" != "1" ]; then
    # 只保留“现在就等 PM 处理”的信号：todo/wip/review 列仍会在面板与 digest 里显示
    todo=0; wip=0; review=0
  fi
  # 未读会议轮次（D2）：函数只在完整 CLI 上下文里定义（只 source common.sh 的夹具退回 0，待办形状不变）
  local meetings=0
  if command -v team_meetings_unread_count >/dev/null 2>&1; then
    meetings="$(team_meetings_unread_count 2>/dev/null || true)"   # 留：本机可能没这项能力，按回退走
    case "$meetings" in ''|*[!0-9]*) meetings=0 ;; esac
  fi
  printf '%s %s %s %s %s %s %s %s\n' "$inbox" "$(team_reports_pending)" "$todo" "$wip" "$review" "$blocked" "$stopped" "$meetings"
}

team_pending_text() { # <counts> → 人类可读摘要（空字符串 = 无待办）
  # 末字段 meetings 是后加的：旧形状（7 词）照读 —— bash 会把多余的词折进最后一个变量，
  # 所以这里必须多读一个变量、且对缺失值按 0 处理（旧夹具字面量不许因此变红）。
  local inbox reports todo wip review blocked stopped meetings
  read -r inbox reports todo wip review blocked stopped meetings <<< "${1:-$(team_pending_counts)}"
  local parts=()
  [ "$inbox" -gt 0 ] && parts+=("未读通知 ${inbox}")
  [ "$reports" -gt 0 ] && parts+=("待复验 ${reports}")
  [ "$todo" -gt 0 ] && parts+=("todo ${todo}")
  [ "$wip" -gt 0 ] && parts+=("wip ${wip}")
  [ "$review" -gt 0 ] && parts+=("review ${review}")
  [ "$blocked" -gt 0 ] && parts+=("blocked ${blocked}" "需 PM 处理")
  if [ "$stopped" -gt 0 ]; then
    # agent-death-reason：停跑的席位带分类（dev=quota, dev2=unknown）。读取器缺席（只 source 过
    # common.sh 的旧夹具）或读不到任何死因 → 退回裸计数（死因永远不许把巡逻弄挂）。
    local deaths=""
    if command -v team_stopped_deaths_text >/dev/null 2>&1; then
      deaths="$(team_stopped_deaths_text 2>/dev/null || true)"   # 留：本机可能没这项能力，按回退走
    fi
    parts+=("停了的 agent ${stopped}${deaths}")
  fi
  [ "${meetings:-0}" -gt 0 ] && parts+=("未读会议 ${meetings}")
  [ "${#parts[@]}" -eq 0 ] && return 0
  local out="" p
  for p in "${parts[@]}"; do out="${out}${out:+ · }$p"; done
  printf '%s\n' "$out"
}

team_pending_sig() { team_hash "${1:-$(team_pending_counts)}"; }

# ---------------------------------------------------------------- 待命（PM 主动停工）
# 读写都走项目状态权威（scripts/state-authority.mjs 的事务） —— 统一状态里的 standby 槽位是唯一真相，
# 旧的 state/standby 标记只由迁移读一次，之后就不再被当成真相。这里没有第二个文件、第二把锁；
# 缺 flock / 等锁超时 / 快照读不懂都由权威层显式失败（不落回写文件，也不冒充「已关掉」）。
# 读（status / in_standby / 面板）不建定位器、不发布快照：展示路径不写盘。
team_standby_on() { # <reason>
  team_authority_cli standby-on --reason "${1:--}" >/dev/null
}
team_standby_off() { team_authority_cli standby-off >/dev/null; }
team_standby_reason() { team_authority_cli standby-read --print reason; }
team_standby_status() { team_authority_cli standby-read; }        # 已渲染好的一行：standby: on（自 …，原因：…）
team_standby_migrate() { team_authority_cli standby-import; }
team_in_standby() { [ "$(team_authority_cli standby-read --print on)" = "true" ]; }

# 模型并发守卫：TEAM_MODEL_LIMITS="kimi-coding/k3=2 openai-codex/gpt-5.6-sol=1"
team_model_limit() {
  local want="$1" pair pat
  local best=0
  for pair in $(printf '%s' "$TEAM_MODEL_LIMITS" | tr '\n\t' '  '); do
    case "$pair" in *=*) ;; *) continue ;; esac
    pat="${pair%=*}"
    case "$want" in
      "$pat") printf '%s\n' "${pair#*=}"; return 0 ;;     # 精确匹配优先
    esac
    # 通配（openai-codex/*=1 这种）：取满足的最严格（最小）上限
    case "$want" in
      $pat)
        [ "${pair#*=}" -gt 0 ] || continue
        if [ "$best" -eq 0 ] || [ "${pair#*=}" -lt "$best" ]; then best="${pair#*=}"; fi ;;
    esac
  done
  printf '%s\n' "$best"
}

# 模型并发计数：**只读**。窗口不在了 = 这个槽位自动释放（不计数），但绝不顺手删状态文件。
# F28 事故背景（V4.0）：这里曾经对「窗口没了」的 agent 调 team_state_clear，于是 `team ps` 这种
# 只读命令跑一次，崩溃 agent 的 task/branch/worktree 记录就没了 —— digest 报「无待办」、resume 说
# 「没有需要续跑的 agent」，工具正好在它存在的意义上瞎了。
# 现在的口径：状态文件是「这个 agent 在干什么」的持久记录（只有 dispatch/close/teardown 这类真改状态
# 的命令才写它）；「还在不在跑」是 tmux 的现场事实，每次查询现算。
team_assignment_running_proof() { # A complete *past* record alone cannot identify a live replacement.
  local seat="$1" pending="$TEAM_STATE_DIR/$1.pending" nonce pid rest pane pending_nonce
  if [ -f "$pending" ]; then
    pending_nonce="$(awk -F= '$1=="launch_nonce"{print substr($0,14)}' "$pending")"
    if [ "$pending_nonce" != "${TEAM_ASSIGN[launch_nonce]}" ]; then
      TEAM_ASSIGN_DIAGNOSTIC='interrupted pending launch/assignment nonce mismatch'; return 1
    fi
  fi
  if ! IFS=' ' read -r nonce pid rest < "$TEAM_STATE_DIR/dispatch-$seat.spawn" 2>/dev/null ||   # 留：查不到=空答案（不是故障）
     [ "$nonce" != "${TEAM_ASSIGN[launch_nonce]}" ] || ! [[ "$pid" =~ ^[0-9]+$ ]] || [ "$pid" -le 1 ]; then
    TEAM_ASSIGN_DIAGNOSTIC='current launch proof missing/assignment nonce mismatch'; return 1
  fi
  read -r pane rest <<< "$(team_pane_facts "$TEAM_SESSION:${TEAM_ASSIGN[window]}" 2>/dev/null || true)"   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
  if [ "$pane" != "$pid" ] || ! kill -0 "$pid" 2>/dev/null; then   # 留：进程/窗口可能刚消失（竞态），调用方按空值处理
    TEAM_ASSIGN_DIAGNOSTIC='current pane PID does not match committed launch proof'; return 1
  fi
}
team_model_peers() {
  local want="$1" exclude="${2:-}" a m pat
  TEAM_MODEL_KNOWN_COUNT=0; TEAM_MODEL_UNKNOWN=''; TEAM_MODEL_UNKNOWN_SEATS=''
  pat="$(team_model_limit_pattern_for "$want")"; pat="${pat:-$want}"
  for a in $(team_agents); do
    [ "$a" != pm ] && [ "$a" != "$exclude" ] || continue
    team_agent_live "$a" || continue
    if ! team_assignment_load "$a" || ! team_assignment_running_proof "$a"; then
      TEAM_MODEL_UNKNOWN="${TEAM_MODEL_UNKNOWN:+$TEAM_MODEL_UNKNOWN; }$a ($TEAM_ASSIGN_DIAGNOSTIC)"
      TEAM_MODEL_UNKNOWN_SEATS="${TEAM_MODEL_UNKNOWN_SEATS:+$TEAM_MODEL_UNKNOWN_SEATS }$a"; continue
    fi
    # P228/R6（OBS1）：模板没把模型交给 CLI 的席位，其「完整已提交模型身份」就是没有的 ——
    # 不得按记录里的**选择**计数（那是 Teamsmith 的意图，不是 argv 交付）。
    if ! team_identity_delivered model; then
      TEAM_MODEL_UNKNOWN="${TEAM_MODEL_UNKNOWN:+$TEAM_MODEL_UNKNOWN; }$a (template delivered no model identity)"
      TEAM_MODEL_UNKNOWN_SEATS="${TEAM_MODEL_UNKNOWN_SEATS:+$TEAM_MODEL_UNKNOWN_SEATS }$a"; continue
    fi
    m="${TEAM_ASSIGN[model]}"
    case "$m" in $pat) TEAM_MODEL_KNOWN_COUNT=$((TEAM_MODEL_KNOWN_COUNT+1)) ;; esac
  done
}
team_model_running() {
  team_model_peers "$1" "${2:-}"
  if [ -n "$TEAM_MODEL_UNKNOWN" ]; then printf '%s+unknown\n' "$TEAM_MODEL_KNOWN_COUNT"
  else printf '%s\n' "$TEAM_MODEL_KNOWN_COUNT"; fi
}

team_model_limit_pattern_for() { # <model> → 命中的通配模式（没有则是空）
  local want="$1" pair pat lim best=0 chosen=''
  for pair in ${TEAM_MODEL_LIMITS:-}; do
    pat="${pair%=*}"; lim="${pair#*=}"
    [ "$pat" != "$want" ] || { printf '%s\n' "$want"; return 0; }
    case "$want" in $pat)
      if [ "$lim" -gt 0 ] && { [ "$best" = 0 ] || [ "$lim" -lt "$best" ]; }; then best="$lim"; chosen="$pat"; fi ;; esac
  done
  printf '%s\n' "$chosen"
}

team_model_guard() {
  local model="$1" exclude="${2:-}" limit running rule
  team_config_validate_value TEAM_MODEL_LIMITS "${TEAM_MODEL_LIMITS:-}" >/dev/null || { team_err 'invalid TEAM_MODEL_LIMITS；通过 config set 修复后重试，不猜容量'; return 1; }
  limit="$(team_model_limit "$model")"
  [ "$limit" -le 0 ] && return 0
  team_model_peers "$model" "$exclude"
  running="$TEAM_MODEL_KNOWN_COUNT"; rule="$(team_model_limit_pattern_for "$model")"
  if [ -n "$TEAM_MODEL_UNKNOWN" ]; then
    team_err "unjudgeable admission: target=$model rule=$rule limit=$limit known_count=$running unknown=$TEAM_MODEL_UNKNOWN"
    local peer
    for peer in $TEAM_MODEL_UNKNOWN_SEATS; do
      team_err "保留 $peer 的诊断/磁盘交接；用其合法 brief --fresh 接管，或由 PM 显式执行本项目 $TEAM_CLI teardown --agent $(printf '%q' "$peer")（不带 purge/register）；不代执行"
    done
    return 1
  fi
  if [ "$running" -ge "$limit" ]; then
    team_err "模型 ${model} 并发上限 ${limit}，当前已运行 ${running} 个，拒绝派单"
    team_err "空闲后重试；调整本项目限额须经 $TEAM_CLI config set TEAM_MODEL_LIMITS '<完整限额映射>'，不绕过配置写入器"
    return 1
  fi
  return 0
}

# ---------------------------------------------------------------- 写操作确认
# 所有改变远端/共享状态的操作都必须 --yes（用户显式授权），skill 不替用户做主。
team_allow_write() {
  [ "$TEAM_CONFIRM_WRITES" = "1" ] || return 0
  [ "${TEAM_ASSUME_YES:-0}" = "1" ] && return 0
  team_err "该操作会改变共享/远端状态，需要显式授权：加 --yes（或 TEAM_ASSUME_YES=1）"
  return 1
}

# ---------------------------------------------------------------- 文档骨架
team_docs_file() { printf '%s\n' "$TEAM_DOCS_ABS/$1"; }

team_require_docs() {
  [ -d "$TEAM_DOCS_ABS" ] || team_die "未初始化：缺 $TEAM_DOCS_DIR/（先跑 $TEAM_CLI init）"
}

team_touch_file() { # 不存在才创建，内容从 stdin
  [ -f "$1" ] && { cat >/dev/null; return 0; }
  mkdir -p "$(dirname "$1")"
  cat > "$1"
}

# 往文件追加一段（自动补空行，保持 append-only 语义）
team_append() { # <file> <block>
  local f="$1"; shift
  mkdir -p "$(dirname "$f")"
  [ -s "$f" ] && printf '\n' >> "$f"
  printf '%s\n' "$*" >> "$f"
}

team_timestamp() { date -u +%Y-%m-%dT%H:%M:%SZ; }

# BOARD.md 行更新：| ID | 任务 | Agent | 分支 | 依赖 | 状态 |
team_board_ids_direct() { # [file|- [ID column]] → board IDs, one per line
  local f="${1:-$TEAM_DOCS_ABS/BOARD.md}" col
  [ "$f" = - ] || [ -f "$f" ] || return 0
  col="${2:-$(team_board_col id)}"
  awk -v c="$col" 'BEGIN{FS="|"}
    /^\|/ { v=$(c); gsub(/^[ \t]+|[ \t]+$/,"",v)
            if (v=="" || v=="ID" || v=="编号" || v ~ /^-+$/) next
            print v }' "$f"
}

team_board_ids() { # → 表里现有的 id（每行一个，给「未知 id」的报错用）
  if team_scan_cache_on; then
    _team_board_cache_load
    if [ "$_TEAM_BOARD_BROKEN" != "1" ]; then   # 坏源落回直读（M50/27-b）
      [ -n "$_TEAM_BOARD_IDS_OUT" ] && printf '%s\n' "$_TEAM_BOARD_IDS_OUT"
      return 0
    fi
  fi
  team_board_ids_direct
}

# M48：同一 ID 出现多行（历史遗留：不同任务共用 ID；PM 实测被同 ID 两行卡住了看板光标）。
# 输出 "<ID> ×<行数>"（按首次出现顺序），没有重复 → 空。面板/状态/报告按 ID 指行，重复只靠肉眼。
# 只看**任务表**（从带 ID/编号 表头的那一行到表尾）：模板的占位行与下面的风险表共用 2 列，
# 「—」与表外的 # 不是一个任务 ID。
team_board_duplicate_ids() { # → "M4.3 ×2" 每行一个
  local f="$TEAM_DOCS_ABS/BOARD.md" col hdr
  [ -f "$f" ] || return 0
  col="$(team_board_col id)"
  hdr="$(awk -v c="$col" 'BEGIN{FS="|"} /^\|/ { v=$(c); gsub(/^[ \t]+|[ \t]+$/,"",v); if (v=="ID" || v=="编号") { print NR; exit } }' "$f")"
  [ -n "$hdr" ] || return 0
  awk -v c="$col" -v start="$hdr" 'BEGIN{FS="|"}
    NR<start { next }
    $0 !~ /^\|/ { exit }
    { v=$(c); gsub(/^[ \t]+|[ \t]+$/,"",v)
      if (v=="" || v=="ID" || v=="编号" || v=="-" || v=="–" || v=="—") next
      if (!(v in seen)) order[++k]=v
      seen[v]++ }
    END { for (i=1;i<=k;i++) { v=order[i]; if (seen[v]>1) printf "%s ×%d\n", v, seen[v] } }' "$f"
  return 0
}

# M48：一行话的重复报告（board ls / digest / doctor 共用同一份判据，避免三处各写一份）。
team_board_duplicate_line() { # → "BOARD 有重复 ID：M4.3 ×2、M6.3 ×2"；没有 → 空
  local dups
  dups="$(team_board_duplicate_ids)"
  [ -n "$dups" ] || return 0
  printf 'BOARD 有重复 ID：'
  printf '%s' "$dups" | awk 'NR>1{printf "、"} {printf "%s", $0} END{printf "\n"}'
}

# The first task table: look for the three headings together, then stop at its end.
# Legacy label/display callers supply their existing columns; pending locates them on one row.
_TEAM_BOARD_TASK_AWK='
    function task_column(s) {
      if (s == "ID" || s == "编号") return "id"
      if (s ~ /^(任务|标题|Title|Task)$/) return "task"
      if (s ~ /^(状态|Status)$/) return "status"
      if (s ~ /^[Aa]gent$/) return "agent"
      if (s == "Branch" || s == "分支") return "branch"
      if (s ~ /^(Deps|Depends|依赖)$/) return "deps"
      return ""
    }
    function task_table_row(ic, tc, sc,    i, name, col, header) {
      if (task_table == 2) return 0
      if ($0 !~ /^\|/) { if (task_table == 1) task_table = 2; return 0 }
      if (ic) {
        header = task_column(trim($(ic))) == "id" && task_column(trim($(tc))) == "task" && task_column(trim($(sc))) == "status"
      } else {
        for (i=2; i<=NF; i++) {
          name = task_column(trim($i))
          if (name != "") col[name] = i
        }
        header = col["id"] && col["task"] && col["status"]
        if (header && !task_table) {
          task_id = col["id"]; task_status = col["status"]
          task_cols = sprintf("%d %d %d %d %d %d", task_id, col["task"], col["agent"], col["branch"], col["deps"], task_status)
        }
      }
      if (header) { task_table = task_table == 1 ? 2 : 1; return 0 }
      return task_table == 1
    }
    function task_has_id(id) { return id != "" && id !~ /^[-–—: ]+$/ }'

_team_board_task_view_direct() { # counts, then layout (if recognized), then ID/US/status/US/row
  local f="${1:-$TEAM_DOCS_ABS/BOARD.md}"
  if [ "$f" != - ]; then
    if [ ! -e "$f" ] && [ ! -L "$f" ]; then return 0; fi
    [ -f "$f" ] || return 1
  fi
  awk -F'|' "$_TEAM_BOARD_TASK_AWK"'
    function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    task_table_row(0,0,0) {
      id = trim($(task_id)); st = trim($(task_status))
      if (!task_has_id(id) || id == "ID" || id == "编号") next
      count[st]++
      row[++n] = id "\037" st "\037" $0
    }
    task_table == 2 { exit }
    END {
      printf "%d %d %d %d\n", count["todo"], count["wip"], count["review"], count["blocked"]
      if (task_cols != "") print task_cols
      for (i=1; i<=n; i++) print row[i]
    }' "$f"
}

_team_board_task_view() {
  if team_scan_cache_on; then
    _team_board_cache_load
    if [ "${_TEAM_BOARD_TASK_VIEW+x}" ]; then
      printf '%s' "$_TEAM_BOARD_TASK_VIEW"
      return 0
    fi
  fi
  _team_board_task_view_direct
}

# The label/display row rules stay separate from pending and current actions.
_team_board_label_awk="$_TEAM_BOARD_TASK_AWK"'
    function label_task(ic, tc, sc) {
      return task_table_row(ic,tc,sc) && task_has_id(trim($(ic))) && trim($(sc)) ~ /^(todo|wip|review|done|blocked|dropped)$/
    }
    function label_json(s,    i, j, ch, out) {
      for (i=1; i<=length(s); i++) {
        ch = substr(s,i,1)
        if (ch == "\\" || ch == "\"") out = out "\\" ch
        else if (ch == "\t") out = out "\\t"
        else if (ch == "\r") out = out "\\r"
        else if (ch ~ /[\001-\037]/) {
          for (j=1; j<32; j++) if (ch == sprintf("%c",j)) { out = out sprintf("\\u%04x",j); break }
        } else out = out ch
      }
      return out
    }'

team_board_label_rows() {
  local f="$TEAM_DOCS_ABS/BOARD.md" ic tc sc
  if [ ! -e "$f" ] && [ ! -L "$f" ]; then printf '[]'; return 0; fi
  ic="$(team_board_col id)"; tc="$(team_board_col task)"; sc="$(team_board_col status)"
  awk -F'|' -v ic="$ic" -v tc="$tc" -v sc="$sc" "$_team_board_label_awk"'
    function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    BEGIN { printf "[" }
    label_task(ic,tc,sc) {
      printf "%s{\"id\":\"%s\",\"state\":\"%s\",\"title\":\"%s\"}", (n++ ? "," : ""), label_json(trim($(ic))), label_json(trim($(sc))), label_json(trim($(tc)))
    }
    END { printf "]" }' "$f"
}

team_board_labels_run() {
  local runner
  runner="$(team_js_runner)"
  if [ -z "$runner" ]; then
    team_err "task-labels.tsv: 找不到可用的 JavaScript 运行时"
    return 1
  fi
  "$runner" "$TEAM_SKILL_DIR/scripts/task-labels.mjs" "$TEAM_DOCS_ABS" "$@"
}

# 注意：team_board_row 对「没有这一行」也返回 0（awk 正常结束），所以判存在必须看输出
# 是否非空 —— F29 的根因就是「写」从不检查行是否存在。
team_board_has() { # <id> → 0=表里有这一行
  # M50：缓存开着时零 fork（原实现每次调用 fork 一次拿 team_board_row 的输出）
  if team_scan_cache_on; then
    _team_board_cache_load
    if [ "$_TEAM_BOARD_BROKEN" != "1" ]; then   # 坏源落回直读（M50/27-b）
      [ "$_TEAM_BOARD_EXISTS" = "1" ] || return 1
      [ -n "${_TEAM_BOARD_ROW[$1]:-}" ]
      return
    fi
  fi
  [ -n "$(team_board_row_direct "$1" 2>/dev/null || true)" ]   # 留：查不到=空答案（不是故障）
}

# Shared awk for the optional time cell only. Neither the CLI writers nor the panel reader
# use it to choose their business fields or rows. A candidate is a named header plus its
# adjacent separator; its physical rows end at the first non-pipe line.
_TEAM_BOARD_TIME_AWK='
  function bt_trim(s) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); return s }
  function bt_field(s) {
    if (s=="ID" || s=="编号") return "id"
    if (s=="任务" || s=="标题" || s=="Title" || s=="Task") return "task"
    if (s ~ /^[Aa]gent$/) return "agent"
    if (s=="分支" || s=="Branch") return "branch"
    if (s=="依赖" || s=="Deps" || s=="Depends") return "deps"
    if (s=="状态" || s=="Status") return "status"
    if (s=="Teamsmith Updated UTC") return "time"
    return ""
  }
  function bt_scan(   i, name) {
    if ($0 !~ /^\|/) { bt_pending=0; return }
    if (bt_head && FNR==bt_end+1) {
      bt_end=FNR
      if (NF>bt_width) bt_extra=1
    }
    if (bt_pending && NF==bt_pending && $NF ~ /^[[:space:]]*$/) {
      for (i=2; i<NF && bt_trim($i) ~ /^:?-+:?$/; i++) {}
      if (i==NF) {
        if (++bt_tables==1) {
          bt_head=FNR-1; bt_end=FNR; bt_width=NF; bt_extra=0
          for (name in bt_candidate) bt_col[name]=bt_candidate[name]
        }
        bt_pending=0
        return
      }
    }
    bt_pending=0
    if ($NF !~ /^[[:space:]]*$/) return
    for (name in bt_candidate) delete bt_candidate[name]
    for (i=2; i<NF; i++) {
      name=bt_field(bt_trim($i))
      if (name=="") continue
      # mawk creates a missing array element when evaluating the assignment target.
      if (name in bt_candidate) bt_candidate[name]=-1
      else bt_candidate[name]=i
    }
    if (bt_candidate["id"]>0 && bt_candidate["task"]>0 && bt_candidate["status"]>0) bt_pending=NF
  }
  function bt_task_id(id) {
    return id!="" && id!="ID" && id!="编号" && id !~ /^[-–—]+$/
  }
  function bt_row(id) {
    return bt_tables==1 && FNR>bt_head+1 && FNR==bt_end && $0 ~ /^\|/ && bt_task_id(id) && $NF ~ /^[[:space:]]*$/
  }
  function bt_last_cell() {
    return bt_col["time"]==bt_width-1
  }
  function bt_writable() {
    return bt_tables==1 && (bt_last_cell() || (!bt_col["time"] && !bt_extra))
  }
  function bt_append(line, value,   end) {
    end=match(line, /\|[[:space:]]*$/)
    return substr(line, 1, end) value "|" substr(line, end+1)
  }
'

team_board_lock_key() { # The directory entry mv replaces, not a symlink target at that entry.
  local f="$1"
  ( CDPATH='' cd -P -- "${f%/*}" && printf 'board:%s/%s\n' "${PWD%/}" "${f##*/}" )
}

# M48：按旧列位写所有匹配行；失败不替换。调用进程而不是锁的子进程负责清缓存。
team_board_write_col() { # <id> <列名> <值>
  local f="$TEAM_DOCS_ABS/BOARD.md" key
  key="$(team_board_lock_key "$f")" || return 1
  team_with_lock "$key" team_board_write_col_locked "$f" "$@" || return 1
  team_scan_invalidate board
}

team_board_write_col_locked() {
  local f="$1" id="$2" name="$3" val="$4" idcol col plan at='' head=0 tc=0 marks=''
  local TEAM_SCAN_CACHE=0
  [ -f "$f" ] || return 1
  idcol="$(team_board_col id)"; col="$(team_board_col "$name")"
  # Use the same awk -v value as the original writer (including its escape handling).
  plan="$(awk -F'|' -v id="$id" -v val="$val" -v ic="$idcol" -v c="$col" -v name="$name" "$_TEAM_BOARD_TIME_AWK"'
    {
      bt_scan()
      if (bt_row(bt_trim($(ic))) && bt_trim($(ic))==id && ic==bt_col["id"] && c==bt_col[name] &&
          (NF==bt_width || (bt_last_cell() && NF==bt_width-1)) && val !~ /[|\n]/ &&
          bt_trim($(c))!=bt_trim(" "val" ")) marks=marks " " FNR
    }
    END {
      if (marks!="" && bt_writable()) printf "%d %d%s\n", (bt_last_cell() ? 0 : bt_head), bt_width-(bt_last_cell() ? 1 : 0), marks
    }' "$f")" || return 1
  if [ -n "$plan" ]; then
    read -r head tc marks <<< "$plan"
    at="$(team_timestamp)" || return 1
  fi
  awk -v id="$id" -v val="$val" -v ic="$idcol" -v c="$col" -v head="$head" -v tc="$tc" -v marks="$marks" -v at="$at" "$_TEAM_BOARD_TIME_AWK"'
    BEGIN { FS=OFS="|"; n=split(marks, rows, " "); for (i=1; i<=n; i++) changed[rows[i]]=1 }
    head && FNR==head { print bt_append($0, " Teamsmith Updated UTC "); next }
    head && FNR==head+1 { print bt_append($0, "---"); next }
    /^\|/ && bt_trim($(ic))==id {
      $(c)=" "val" "; found=1
      if (FNR in changed) {
        if (NF==tc) { print bt_append($0, " "at" "); next }
        $(tc)=" "at" "
      }
    }
    { print }
    END { exit(found ? 0 : 1) }
  ' "$f" > "$f.tmp" || { rm -f "$f.tmp"; return 1; }
  mv "$f.tmp" "$f" || { rm -f "$f.tmp"; return 1; }
}

team_board_write() { # <id> <status> → 状态列（board set 的写口）
  team_board_write_col "$1" status "$2"
}

# ---------------------------------------------------------------- done 的准入证据（F1）
# 「状态是承诺」：`done` 必须当场有可核对的东西（只读检查，skill 不碰 git 写操作）：
#   ① 复验记录 <docs>/reviews/<ID>.md 存在，且判定不是 FAIL/TIMEOUT（PASS/UNKNOWN/SKIPPED 都算）；或
#   ② 任务分支的 tip 已经在保护分支里（真 merge/fast-forward）**且该分支的提交里有一份已提交的报告**
#      <docs>/reports/<ID>-*.md（M9.6）。**squash 合并不会满足 ②**，所以走 squash 流程时靠 ① 解锁。
# M9.6：② 为什么要报告 —— 「tip 是祖先」对**刚建出来、一个提交都没有**的分支同样成立
#   （`main..tip` 对「合并了」和「没动过」都是 0），git 分不出这两者。提交进分支的报告才是
#   「这个分支真的干过活」的形状；报告路径规则与 M4.3-C 同源（草稿不算，git 里只有提交）。
# 覆盖：PM 显式给理由（TEAM_BOARD_DONE_FORCE=1 + TEAM_BOARD_DONE_REASON="…"），并落盘审计。
team_review_verdict() { # <ID> → PASS|FAIL|TIMEOUT|SKIPPED|UNKNOWN|none|missing
  # M50：纪元内缓存（missing=文件不在 / none=文件在但没有判定行，与直读逐字节一致）
  if team_scan_cache_on; then
    _team_rev_cache_load
    [ "${_TEAM_REV_EXISTS[$1]:-}" = "1" ] || { printf 'missing\n'; return 0; }
    printf '%s\n' "${_TEAM_REV_VERDICT_ANY[$1]:-none}"
    return 0
  fi
  local f="$TEAM_DOCS_ABS/reviews/$1.md" v=""
  [ -f "$f" ] || { printf 'missing\n'; return 0; }
  v="$(grep -m1 -oE '判定: \*\*[A-Za-z]+\*\*' "$f" | tr -d '*' | sed 's/^判定: //' || true)"   # 留：没有判定行=空（grep 的 1 不是故障）
  printf '%s\n' "${v:-none}"
  return 0
}

# —— M9.2：阶段感知的交付证据 ——
# OpenSpec 流水线（references/openspec.md §1）里的阶段任务**合法地不产出代码**：explore 的交付是
# 「PM 接受方案」（写进 DECISIONS.md）、propose 的交付是提案审查记录（reviews/<change>-proposal.md，
# 判定 ACCEPTED）、archive 是 PM 的动作、连分支都没有。任务书声明了 `phase:` 时，done **额外**接受一条
# 该阶段专属的交付证据；没有 phase、值是 `-`、或值不认识的任务，规则**一字不改** —— 不得放宽
# 未声明阶段的任务（这条不变量比阶段路线本身更重要）。

# ERE 元字符转义（task id 常规是字母数字与 . - _；其余字符也兜住，宁可匹配不上也不误配）
team_regex_escape() { # <字符串> → 转义后的 ERE
  local s="$1" out="" ch i
  for ((i = 0; i < ${#s}; i++)); do
    ch="${s:i:1}"
    case "$ch" in
      .|'['|']'|'\'|'^'|'$'|'*'|'+'|'?'|'('|')'|'{'|'}'|'|') out="$out\\$ch" ;;
      *) out="$out$ch" ;;
    esac
  done
  printf '%s\n' "$out"
}

# 任务书头块里的一行字段（值里的注释与首尾空白去掉；只认第一个匹配行）
team_brief_field() { # <任务书> <字段名> → 值（没有该字段 → 空）
  local f="$1" key="$2"
  [ -f "$f" ] || return 0
  awk -v key="$key" '$0 ~ ("^[[:space:]]*" key ":") {
      sub("^[[:space:]]*" key ":[[:space:]]*", ""); sub(/[[:space:]]*#.*$/, "");
      gsub(/^[[:space:]]+|[[:space:]]+$/, ""); print; exit }' "$f" 2>/dev/null || true   # 留：查不到=空答案（不是故障）
  return 0
}

team_task_brief() { # <ID> → 任务书路径（team task 建的是 <ID>-<slug>.md；没有 → 空）
  local id="$1" t
  [ -f "$TEAM_DOCS_ABS/tasks/$id.md" ] && { printf '%s\n' "$TEAM_DOCS_ABS/tasks/$id.md"; return 0; }
  for t in "$TEAM_DOCS_ABS/tasks/$id-"*.md; do
    [ -f "$t" ] && { printf '%s\n' "$t"; return 0; }
  done
  return 0
}

# M9.3（D16 的工具侧）：同一个 ID 的**全部**任务书（不是「第一份」）。改了标题再 `team task <ID>` 会多出
# 一份（<ID>-<旧slug>.md + <ID>-<新slug>.md），而旧实现按 glob 顺序取第一份：算分支名时用旧 slug
# （撞名 `fatal: a branch named … already exists`），更糟的是把旧任务书的 scope 派出去。
# 给出全部候选，让调用方自己决定怎么处理（派单一律拒绝，不猜）。
team_task_briefs() { # <ID> → 每行一份任务书路径（没有 → 空）
  local id="$1" t
  [ -f "$TEAM_DOCS_ABS/tasks/$id.md" ] && printf '%s\n' "$TEAM_DOCS_ABS/tasks/$id.md"
  for t in "$TEAM_DOCS_ABS/tasks/$id-"*.md; do
    [ -f "$t" ] && printf '%s\n' "$t"
  done
  return 0
}

# Brief workflow closed-header reader (front matter `---` or `# title` + code fence; `task:` maps to `id`).
# Reads header ONLY — never body quotes or category names for role. Sets OB_* globals and OB_ERROR.
team_ordinary_brief_parse() { # <任务书> → 0 with OB_* or 1 with OB_ERROR
  local f="$1" line close="" legacy=0 opened=0 ended=0 line_no=0 k v
  OB_ID=""; OB_AGENT=""; OB_CATEGORY=""; OB_PHASE=""; OB_CHANGE=""; OB_BRANCH=""; OB_DEPS=""
  OB_ERROR=""
  local -A _ob_seen=()
  if [ ! -f "$f" ] || [ ! -r "$f" ]; then OB_ERROR="任务书不可读：$f"; return 1; fi
  while IFS= read -r line || [ -n "$line" ]; do
    line_no=$((line_no + 1))
    if [ "$opened" = 0 ]; then
      if [ "$line_no" -eq 1 ]; then
        if [ "$line" = "---" ]; then opened=1; close="---"; continue; fi
        case "$line" in "# "*) legacy=1; continue ;; esac
        OB_ERROR="任务书首行不是 --- 或 # 标题封闭头部：$f"; return 1
      fi
      if [ "$legacy" = 1 ]; then
        [ -n "$line" ] || continue
        if [ "$line" = '```' ]; then opened=1; close='```'; continue; fi
        OB_ERROR="任务书标题后未紧接代码块围栏：$f"; return 1
      fi
      continue
    fi
    if [ "$line" = "$close" ]; then ended=1; break; fi
    if [[ "$line" =~ ^(id|task|agent|category|branch|phase|change|specs|anchor|deltas|deps): ]]; then
      k="${line%%:*}"; if [ "$k" = task ] && [ "$legacy" = 1 ]; then k="id"; fi
      if [ -n "${_ob_seen[$k]:-}" ]; then OB_ERROR="任务书头部字段重复/冲突声明：$k（$f）"; return 1; fi
      _ob_seen[$k]=1
      v="${line#*:}"; v="$(team_trim "${v%%[[:space:]]#*}")"
      case "$k" in
        id) OB_ID="$v" ;; agent) OB_AGENT="$v" ;; category) OB_CATEGORY="$v" ;;
        branch) OB_BRANCH="$v" ;; deps) OB_DEPS="$v" ;;
        phase) OB_PHASE="$v" ;; change) OB_CHANGE="$v" ;;
        specs) OB_ERROR="普通流程任务书不得声明 specs: 行"; return 1 ;;
        anchor) OB_ERROR="普通流程任务书不得声明 anchor: 行"; return 1 ;;
        deltas) OB_ERROR="普通流程任务书不得声明 deltas: 行"; return 1 ;;
      esac
    fi
  done < "$f"
  [ "$ended" = 1 ] || { OB_ERROR="任务书封闭头部未闭合：$f"; return 1; }
  [ -n "$OB_ID" ] && [ -n "$OB_AGENT" ] || { OB_ERROR="普通任务书头部缺 task/id 或 agent：$f"; return 1; }
  case "$OB_CHANGE" in ''|-) OB_CHANGE="-" ;; *) OB_ERROR="普通任务书 change: 只能未写或 -，收到：$OB_CHANGE"; return 1 ;; esac
  case "$OB_PHASE" in ''|-) OB_PHASE="-" ;; verify) ;; *) OB_ERROR="普通任务书 phase: 只能未写、- 或 verify，收到：$OB_PHASE"; return 1 ;; esac
  return 0
}

# ---- 任务书 phase 批量加载：一次 awk 扫全部 tasks/*.md（原：每个 id 一次 awk fork）。
# 文件名 → id 的映射与 team_task_brief 逐字对齐：<ID>.md 精确形优先于 <ID>-<slug>.md（glob 序首个）。
_team_phase_cache_load() {
  [ "${_TEAM_PHASE_EPOCH:-}" = "$_TEAM_SCAN_EPOCH" ] && return 0
  _TEAM_PHASE_EPOCH="$_TEAM_SCAN_EPOCH"
  local d="${TEAM_DOCS_ABS:-}/tasks"
  { [ -n "${TEAM_DOCS_ABS:-}" ] && [ -d "$d" ]; } || return 0
  compgen -G "$d/*.md" >/dev/null || return 0
  local id p ex
  # awk 对每份任务书打一条 <id><phase><精确形0/1>（每文件第一条 phase 行，与 brief_field 的 exit 一致）；
  # 优先级在 bash 侧落实：精确形覆盖，glob 形只填空缺。
  while IFS=$'\x1f' read -r id p ex; do
    [ -n "$id" ] || continue
    if [ "$ex" = "1" ]; then _TEAM_MEMO_PHASE[$id]="$p"; _TEAM_PHASE_EXACT[$id]=1
    elif [ -z "${_TEAM_PHASE_EXACT[$id]:-}" ] && [ -z "${_TEAM_MEMO_PHASE[$id]+x}" ]; then
      _TEAM_MEMO_PHASE[$id]="$p"
    fi
  done < <(awk '
    FNR==1 {
      f=FILENAME; sub(/.*\//, "", f); sub(/\.md$/, "", f)
      id=f; sub(/-.*/, "", id)
      exact=(f == id) ? 1 : 0
    }
    /^[[:space:]]*phase:/ {
      v=$0; sub(/^[[:space:]]*phase:[[:space:]]*/, "", v); sub(/[[:space:]]*#.*$/, "", v)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", v)
      if (v!="explore" && v!="propose" && v!="apply" && v!="verify" && v!="archive") v=""
      print id "\x1f" v "\x1f" exact
      nextfile
    }' "$d"/*.md 2>/dev/null || true)   # 留：查不到=空答案（不是故障）
  return 0
}

team__task_phase() { # <ID> → _R = phase（未声明 / `-` / 不认识 → 空）。M50 进程内变体
  if [ "${TEAM_SPEC_WORKFLOW:-openspec}" = brief ]; then
    local _all _bf
    _all="$(team_task_briefs "$1")"
    if [ -z "$_all" ] || [ "$(printf '%s\n' "$_all" | grep -c . || true)" -ne 1 ]; then _R=""; return 0; fi
    _bf="$_all"
    if team_ordinary_brief_parse "$_bf" && [ "$OB_ID" = "$1" ] && [ "$OB_PHASE" = verify ]; then _R=verify; else _R=""; fi
    return 0
  fi
  if team_scan_cache_on; then
    _team_phase_cache_load
    if [ -n "${_TEAM_MEMO_PHASE[$1]+x}" ]; then _R="${_TEAM_MEMO_PHASE[$1]}"; return 0; fi
    # 任务书不在批量扫描结果里（不存在）→ 空；与原实现 [ -f ] 失败路径一致
    _R=""
    return 0
  fi
  local p
  p="$(team_brief_field "$(team_task_brief "$1")" phase)"
  case "$p" in explore|propose|apply|verify|archive) ;; *) p="" ;; esac
  _R="$p"
}
team_task_phase() { team__task_phase "$1"; [ -n "$_R" ] && printf '%s\n' "$_R"; return 0; }

team_task_change() { # <ID> → 任务书 change: 行的 change id（`-`/空 → 空）
  [ "${TEAM_SPEC_WORKFLOW:-openspec}" = brief ] && return 0
  local c
  c="$(team_brief_field "$(team_task_brief "$1")" change)"
  case "$c" in ""|-|—) return 0 ;; esac
  printf '%s\n' "$c"
  return 0
}

# ---------------------------------------------------------------- P23/B1 · 头部字段的严格读取层
# 背景（change-centric-discipline design §1）：`change:` 过去按「第一个匹配行」原样返回 ——
# `change: alpha, beta` 会带着逗号流进 state/<agent>.env 与复验记录名，两行 `change:` 里第二行
# 永远读不到。这里补一层严格读取：raw 层给**全部**匹配行，严格层只接受语法允许的形状，坏值
# **非 0 退出并把出错的那一行带出来**（守卫把「错在哪」原样打给 PM，而不是替它猜）。
# 注释语义：只有 ` #`（前面有空白的 `#`）才是注释 —— `specs: panel#需求名` 里的 `#` 是分隔符。
team_brief_field_raw() { # <任务书> <字段名> → 每行一个匹配行的值（去掉 ` # 注释` 与首尾空白）
  local f="$1" key="$2"
  [ -f "$f" ] || return 0
  awk -v key="$key" '$0 ~ ("^[[:space:]]*" key ":") {
      sub("^[[:space:]]*" key ":[[:space:]]*", "");
      sub(/[[:space:]]+#.*$/, "");
      gsub(/^[[:space:]]+|[[:space:]]+$/, ""); print }' "$f" 2>/dev/null || true   # 留：查不到=空答案（不是故障）
  return 0
}

# 正常形态的 change id：首字符字母数字，其余允许字母数字与 . _ -
team_task_token_ok() { # <值> <前缀（报错用）> → 0=形状合法
  case "$1" in
    [A-Za-z0-9]*) case "$1" in *[!A-Za-z0-9._-]*) return 1 ;; *) return 0 ;; esac ;;
  esac
  return 1
}

# → 0 = stdout 一行值：一个 change id，或 `-`（行缺失与 `-` 同义）；1 = stdout 一行拒绝原因
# P140（dispatch-friction · R2）：拒绝原因说具体（两行 / 多个 id / id 之外的字符），dispatch 把
# 「合法示例 + 原因」拼在拒绝的第一行；这里保持「一行原因」的契约不变。
team_task_change_value() { # <任务书>
  local f="$1" vals n val lead rest why
  vals="$(team_brief_field_raw "$f" change)"
  n="$(printf '%s\n' "$vals" | grep -c . || true)"   # 留：无匹配=0，负数也是答案
  [ "${n:-0}" -eq 0 ] && { printf -- '-\n'; return 0; }
  if [ "$n" -gt 1 ]; then
    printf 'change: 有 %s 行（%s）—— 只接受一个 change id（[A-Za-z0-9][A-Za-z0-9._-]*）或 `-`；一个任务最多属于一个 change，只留一行\n' \
      "$n" "$(printf '%s\n' "$vals" | awk 'NR>1{printf "、"} {printf "%s", $0}')"
    return 1
  fi
  val="$vals"
  [ "$val" = "-" ] && { printf -- '-\n'; return 0; }
  if team_task_token_ok "$val"; then printf '%s\n' "$val"; return 0; fi
  # 值里第一个合法的 id 前缀（可能为空）与它之外的尾巴 —— 失败原因据此点名具体的那一段
  lead="$(printf '%s' "$val" | sed -n 's/^\([A-Za-z0-9][A-Za-z0-9._-]*\).*/\1/p')"
  rest="${val#"$lead"}"
  case "$val" in
    *,*|*" "*|*$'\t'*)
      why='逗号/空白分开的是多个 id（一个任务只写一个 id，不要用逗号或空格列）' ;;
    *)
      if [ -n "$lead" ]; then why="id 之外的字符 \`$rest\` 不接受"
      else why="\`$val\` 不是合法 id（首字符必须是字母数字，其余是字母数字与 . _ -）"; fi ;;
  esac
  printf 'change: 的值是 `%s` —— 只接受一个 change id（[A-Za-z0-9][A-Za-z0-9._-]*）或 `-`；%s\n' "$val" "$why"
  return 1
}

# P140：给 `deltas:` 行的 `改行：` 建议 —— 一个**合法**的确切值（design D3）：
# 按逗号切、每段 trim；每一段都是合法 capability → 用 `, ` 重连；否则 `-`（不替调用方猜意图）。
team_task_deltas_suggestion() { # <任务书> → 一行 `<cap>[, <cap>…]` 或 `-`
  local f="$1" vals val rest tok out="" all=1
  vals="$(team_brief_field_raw "$f" deltas)"
  if [ "$(printf '%s\n' "$vals" | grep -c . || true)" != "1" ]; then printf '%s\n' "-"; return 0; fi   # 留：无匹配=0，负数也是答案
  val="$vals"
  [ "$val" = "-" ] && { printf '%s\n' "-"; return 0; }
  rest="$val"
  while [ -n "$rest" ]; do
    if [ "${rest#*,}" = "$rest" ]; then tok="$rest"; rest=""; else tok="${rest%%,*}"; rest="${rest#*,}"; fi
    tok="$(team_trim "$tok")"
    if team_task_token_ok "$tok"; then out="${out:+$out, }$tok"; else all=0; fi
  done
  if [ "$all" = "1" ] && [ -n "$out" ]; then printf '%s\n' "$out"; else printf '%s\n' "-"; fi
  return 0
}

# → 0 = stdout 声明：每行一个 capability token；空输出 = `-`（本任务不写任何 delta）；
#       `*` = 行缺失（unknown —— 按「整个 change 的 delta 集」处理）；1 = 一行拒绝原因
# P140（dispatch-friction · R3）：拒绝原因点名具体分隔符（`·`/`;`/空白）与首个坏 token，不再把整个值
# 当「不是一个 token」；合法示例由 dispatch 拼在第一行。
team_task_deltas() { # <任务书>
  local f="$1" vals n val rest tok why
  vals="$(team_brief_field_raw "$f" deltas)"
  n="$(printf '%s\n' "$vals" | grep -c . || true)"   # 留：无匹配=0，负数也是答案
  [ "${n:-0}" -eq 0 ] && { printf '*\n'; return 0; }
  if [ "$n" -gt 1 ]; then
    printf 'deltas: 有 %s 行（%s）—— 只留一行，逗号分隔 capability\n' \
      "$n" "$(printf '%s\n' "$vals" | awk 'NR>1{printf "、"} {printf "%s", $0}')"
    return 1
  fi
  val="$vals"
  [ "$val" = "-" ] && return 0
  # 末尾逗号 = 空项（列表说「有一个 capability」，但那个名字是空的）—— 不静默当空集
  case "$val" in *,)
    printf 'deltas: 的值是 `%s` —— 逗号列表末尾有空项（`,` 后面要跟一个 capability）\n' "$val"
    return 1 ;;
  esac
  rest="$val"
  while [ -n "$rest" ]; do
    if [ "${rest#*,}" = "$rest" ]; then tok="$rest"; rest=""; else tok="${rest%%,*}"; rest="${rest#*,}"; fi
    tok="$(team_trim "$tok")"
    if team_task_token_ok "$tok"; then printf '%s\n' "$tok"; continue; fi
    case "$tok" in
      *·*) why='分隔符是英文逗号 `,`，`·` 不是分隔符' ;;
      *\;*) why='分隔符是英文逗号 `,`，`;` 不是分隔符' ;;
      *[[:space:]]*) why='分隔符是英文逗号 `,`，空白不是分隔符' ;;
      *) why="\`${tok:-（空项）}\` 不是 capability token（[A-Za-z0-9][A-Za-z0-9._-]*）" ;;
    esac
    printf 'deltas: 的值是 `%s` —— %s\n' "$val" "$why"
    return 1
  done
  return 0
}

# `anchor: none (infra) — <理由>` 的形状识别（理由可以为空，调用方据此报「理由必填」）。
# → 0 = stdout 理由；1 = 不是 none (infra) 形状；2 = 是 infra 形状但缺 `—` 分隔符
team_anchor_infra_reason() { # <anchor 值>
  local v="$1" rest sep
  case "$v" in none*) ;; *) return 1 ;; esac
  rest="$(printf '%s' "$v" | sed -E 's/^none[[:space:]]*\([[:space:]]*infra[[:space:]]*\)[[:space:]]*//')"
  [ "$rest" != "$v" ] || return 1
  sep="$rest"
  rest="$(printf '%s' "$sep" | sed -E 's/^(—|–|--|-)[[:space:]]*//')"
  [ "$rest" != "$sep" ] || return 2
  printf '%s\n' "$rest"
  return 0
}

# change-less 任务书的锚（design §3「policy B」）：`specs:` 必须解析到
# `<spec dir>/specs/<capability>/spec.md`（带 `#<需求名>` 时该文件里要有 `### Requirement: <需求名>`），
# 或者 `anchor: none (infra) — <非空理由>`。
# → 0 = stdout 一行 "<specs|infra>\t<值>"；1 = stdout 多行拒绝明细（含两种接受形式与查找路径）
team_task_anchor() { # <任务书>
  local f="$1" specs anchor out rc reason spec_root entry cap req rel path rest n
  specs="$(team_brief_field_raw "$f" specs | tr '\n' ';')"; specs="${specs%;}"
  anchor="$(team_brief_field_raw "$f" anchor | tr '\n' ';')"; anchor="${anchor%;}"
  spec_root="$(team_spec_dir_abs)"
  local forms="接受两种形式：\n    · specs: <capability>#<requirement>      在 $TEAM_SPEC_DIR/specs/<capability>/spec.md 里解析\n    · anchor: none (infra) — <非空理由>      环境/CI/工具链、纯内部重构、文档与夹具"
  if [ -n "$anchor" ]; then
    if reason="$(team_anchor_infra_reason "$anchor")"; then
      if [ -n "$(team_trim "$reason")" ]; then printf 'infra\t%s\n' "$reason"; return 0; fi
      printf 'anchor: `%s` 少了理由 —— `none (infra)` 后面要用 `—` 跟上非空理由\n' "$anchor"
    else
      rc=$?
      case "$rc" in
        2) printf 'anchor: `%s` 少了 `—` 分隔符 —— 写成 `none (infra) — <理由>`\n' "$anchor" ;;
        *) printf 'anchor: `%s` 不是可识别的锚 —— 只接受 `none (infra) — <理由>`\n' "$anchor" ;;
      esac
    fi
    printf '%b\n' "$forms"
    return 1
  fi
  case "$(team_trim "$specs")" in ""|-|";"|"-") specs="" ;; esac
  if [ -z "$specs" ]; then
    printf '任务书没有 change: 行（或值是 `-`），也没声明锚：specs: 是空的，anchor: 也没有\n'
    printf '%b\n' "$forms"
    return 1
  fi
  rest="$specs"; n=0
  while [ -n "$rest" ]; do
    if [ "${rest#*;}" = "$rest" ]; then entry="$rest"; rest=""; else entry="${rest%%;*}"; rest="${rest#*;}"; fi
    entry="$(team_trim "$entry")"
    [ -n "$entry" ] || continue
    n=$((n + 1))
    case "$entry" in "-") continue ;; esac
    cap="${entry%%#*}"; req=""
    case "$entry" in *"#"*) req="${entry#*#}" ;; esac
    if ! team_task_token_ok "$cap"; then
      printf 'specs: 的条目 `%s` 不是 <capability>[#<requirement>]（capability 只允许 [A-Za-z0-9][A-Za-z0-9._-]*）\n' "$entry"
      printf '%b\n' "$forms"
      return 1
    fi
    rel="$TEAM_SPEC_DIR/specs/$cap/spec.md"
    path="$spec_root/specs/$cap/spec.md"
    if [ ! -f "$path" ]; then
      printf 'specs: 的锚 `%s` 解析不到：找不到 %s\n' "$entry" "$rel"
      printf '%b\n' "$forms"
      return 1
    fi
    if [ -n "$req" ] && ! grep -qxF -- "### Requirement: $req" "$path"; then
      printf 'specs: 的锚 `%s` 解析不到：%s 里没有 `### Requirement: %s`\n' "$entry" "$rel" "$req"
      printf '%b\n' "$forms"
      return 1
    fi
  done
  [ "$n" -gt 0 ] || { printf 'specs: 是空的，anchor: 也没有\n'; printf '%b\n' "$forms"; return 1; }
  printf 'specs\t%s\n' "$specs"
  return 0
}

# 提案审查记录的判定（抬头 `verdict: **ACCEPTED**` 或 `判定: **ACCEPTED**`）
# → ACCEPTED|NEEDS-CHANGES|none|missing
team_proposal_verdict() { # <change>
  local f="$TEAM_DOCS_ABS/reviews/$1-proposal.md" v
  [ -f "$f" ] || { printf 'missing\n'; return 0; }
  v="$(grep -m1 -oE '(verdict|判定): \*\*[A-Za-z_-]+\*\*' "$f" | tr -d '*' \
       | sed -E 's/^(verdict|判定): //' | tr '[:lower:]' '[:upper:]' || true)"   # 留：无匹配=0，负数也是答案
  printf '%s\n' "${v:-none}"
  return 0
}

# M9.6：分支/提交里**已提交**的报告（`<docs>/reports/<ID>-*.md`）。M4.3-C 的「草稿不算」在 git 里的版本：
# 只认提交树里的文件 —— 未跟踪 / 改过 / 只 staged 的草稿一律不算（那正是「报告写在别人工作区里」的形状）。
# 为什么 ② 需要它：「分支 tip 是保护分支的祖先」对**刚建出来、一个提交都没有**的分支同样成立
# （`main..tip` 对「合并了」和「没动过」都是 0），git 分不出这两者。任务分支的提交树里有一份报告，
# 才是「这个分支真的干过活」的形状（M4.3-C 的草稿规则 + F14 的「报告是交付物」）。
# <ID> <rev> [strict] → 0=找到（stdout 分支里的路径）/1=没有；strict 时 2=Git 读取失败
team_committed_report() {
  local id="$1" rev="$2" p base paths
  [ -n "$id" ] && [ -n "$rev" ] || return 1
  if [ "${3:-}" = strict ]; then
    paths="$(git -C "$TEAM_MAIN_ROOT" ls-tree -r --name-only "$rev" -- "$TEAM_DOCS_DIR/reports/")" || return 2
  else
    # Legacy callers use absence for a missing or unresolved revision.
    paths="$(git -C "$TEAM_MAIN_ROOT" ls-tree -r --name-only "$rev" -- "$TEAM_DOCS_DIR/reports/" 2>/dev/null)" || return 1
  fi
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    base="${p##*/}"
    case "$base" in "$id"-*.md) ;; *) continue ;; esac
    # 非任务报告（closure/summary/milestone 之类）不算交付 —— 与 team_report_is_task 的排除一致
    case "$base" in *-closure*|*-summary*|*-milestone*) continue ;; esac
    printf '%s\n' "$p"
    return 0
  done <<< "$paths"
  return 1
}

# 阶段专属交付证据：stdout = 一行「找到了什么」（成立）或「差什么、去哪找」（不成立）；0=成立。
team_done_phase_evidence() { # <ID> <phase> <change>
  local id="$1" phase="$2" change="$3" f rel v d spec_root ready_why heads
  rel="$TEAM_DOCS_DIR/reviews/$id.md"
  case "$phase" in
    explore)
      f="$TEAM_DOCS_ABS/DECISIONS.md"
      # 「PM 接受记录」= DECISIONS.md 里一个**标题条目**点名任务 id。正文里顺带提一句不算：
      # 旧条目的正文经常提到别的任务 id，那会变成「提过就算接受」——把守卫放宽。
      # P350：标题流**先落变量再匹配**。`grep … | grep -q` 的右端一命中就退出，左端还在写的那段拿到
      # SIGPIPE（141），CLI 顶层的 `set -o pipefail` 于是把「命中」判成「没命中」——标题流一长
      # （约 16 KB，或同一份 DECISIONS.md 里点名条目前面还有一大段标题）这个判定就是必错的。
      # 判据不变：仍是「标题行里有这个 id、且两侧不是字母数字下划线」，只是不再经过管道。
      heads=""
      if [ -f "$f" ] && heads="$(grep -E '^#{1,6}[[:space:]]' "$f")" \
           && grep -qE "(^|[^[:alnum:]_])$(team_regex_escape "$id")([^[:alnum:]_]|$)" <<< "$heads"; then
        printf 'PM 接受记录 %s（标题点名 %s）\n' "$TEAM_DOCS_DIR/DECISIONS.md" "$id"; return 0
      fi
      v="$(team_review_verdict "$id")"
      case "$v" in
        PASS|UNKNOWN|SKIPPED) printf '复验记录 %s（判定 %s：PM 的记录式接受）\n' "$rel" "$v"; return 0 ;;
        missing)  printf '既没有标题点名 %s 的 %s，也没有 %s\n' "$id" "$TEAM_DOCS_DIR/DECISIONS.md" "$rel" ;;
        *)        printf '%s 存在，但判定是 %s（FAIL/TIMEOUT 不是「接受」）\n' "$rel" "$v" ;;
      esac
      return 1 ;;
    propose)
      if [ -z "$change" ]; then
        printf '任务书没有 change: 行 —— 提案审查记录按它命名（PM 补上 change id）\n'; return 1
      fi
      rel="$TEAM_DOCS_DIR/reviews/$change-proposal.md"
      v="$(team_proposal_verdict "$change")"
      case "$v" in
        ACCEPTED)      printf '提案审查记录 %s（判定 ACCEPTED）\n' "$rel"; return 0 ;;
        NEEDS-CHANGES) printf '%s 的判定是 NEEDS-CHANGES（先按 findings 改提案并复审，再 done）\n' "$rel"; return 1 ;;
        missing)       printf '%s 不存在\n' "$rel"; return 1 ;;
        *)             printf '%s 没有可识别的判定行（要 `verdict: **ACCEPTED**`）\n' "$rel"; return 1 ;;
      esac ;;
    apply)
      printf 'apply 与代码任务同规则（① 判定 PASS 的复验记录 / ② 已并入 %s）；没有额外的阶段证据\n' \
        "$TEAM_PROTECTED_BRANCH"
      return 1 ;;
    verify)
      printf 'verify 的交付就是复验记录 %s（用 ① 的 team review 生成，判定 PASS）\n' "$rel"
      return 1 ;;
    archive)
      if [ -z "$change" ]; then
        printf '任务书没有 change: 行 —— 归档目录按 change id 匹配（PM 补上 change id）\n'; return 1
      fi
      spec_root="$(team_spec_dir_abs)"
      for d in "$spec_root/changes/archive/$change" "$spec_root/changes/archive/"*"-$change"; do
        if [ -d "$d" ]; then
          # P23/B6：归档目录只是必要条件，不再是充分条件 —— 整个 change 必须就绪。判据与
          # `team change status` 的 blockers 逐字同源（team_change_readiness）；归档任务自己
          # 不算「兄弟」（否则它永远等不到自己结束）。标记只对本次 readiness 调用生效：
          # 嵌套的 team_task_open_reason → team_done_phase_evidence 不再重复问就绪，避免自递归。
          if [ -z "${TEAM_CHANGE_READY_GATE:-}" ]; then
            if ! ready_why="$(TEAM_CHANGE_READY_GATE=1 team_change_readiness "$change" "$id")"; then
              printf 'change %s 还没就绪（归档前提：至少一个任务，且除归档任务自己外全部结束）：\n%s\n' \
                "$change" "$ready_why"
              return 1
            fi
          fi
          printf '归档目录 %s\n' "${d#"$TEAM_MAIN_ROOT"/}"
          return 0
        fi
      done
      printf '%s 下没有 %s（或 *-%s）目录\n' "$TEAM_SPEC_DIR/changes/archive" "$change" "$change"
      return 1 ;;
  esac
  return 1
}

# 拒绝时给 PM 的「阶段专属下一步」（没声明 phase → 空；调用方据此决定要不要打印 ③）
team_done_phase_next() { # <ID>
  local id="$1" phase change
  [ "${TEAM_SPEC_WORKFLOW:-openspec}" != brief ] || return 0
  phase="$(team_task_phase "$id")"
  [ -n "$phase" ] || return 0
  change="$(team_task_change "$id")"
  case "$phase" in
    explore) printf 'PM 把接受结论落盘：%s/DECISIONS.md 里用一个标题条目点名 %s，或写 %s/reviews/%s.md\n' \
               "$TEAM_DOCS_DIR" "$id" "$TEAM_DOCS_DIR" "$id" ;;
    propose)
      if [ -n "$change" ]; then
        printf 'PM 对 change %s 的提案给出结论：%s/reviews/%s-proposal.md 判定 ACCEPTED（NEEDS-CHANGES 不算）\n' \
          "$change" "$TEAM_DOCS_DIR" "$change"
      else
        printf '先给任务书补 change: 行（提案审查记录按它命名）\n'
      fi ;;
    apply)   printf 'apply 沿用上面 ①/②，没有额外的阶段证据\n' ;;
    verify)  printf 'verify 的交付就是复验记录：跑 ① 的命令并让判定为 PASS\n' ;;
    archive)
      if [ -n "$change" ]; then
        printf 'PM 归档 change %s（openspec archive -y %s）后，%s 下会出现 *-%s 目录\n' \
          "$change" "$change" "$TEAM_SPEC_DIR/changes/archive" "$change"
      else
        printf '先给任务书补 change: 行（归档目录按 change id 匹配）\n'
      fi ;;
  esac
  return 0
}

# ---------------------------------------------------------------- P244 · 「分支已并入」要认 squash 合并
# 现场（P244 · D148②）：blocker ②「分支是否已并入保护分支」原来只用祖先关系
# （`merge-base --is-ancestor`）；而本队按纪律用 `git merge --squash` 合并 —— squash 只带**内容**、
# 不产生祖先关系，于是已合并的分支永远报「未合并」，归档前置的核心信号对改过代码的 change 恒假。
# 判据换成**内容**（在 squash 下成立，且不假阳）：分叉点 base = merge-base(保护分支, 分支)；分支相对
# base 改过的路径 = 这次交付的内容；逐路径比较「保护分支现在的内容是不是分支那一版」：
#   merged   每条都一致（squash 合并的常态）→ 内容已全部落地
#   partial  只有一部分一致 → 点名还差的路径（解过冲突、或后来者又动过同一文件都长这样，交人核对）
#   unmerged 一条都不一致 → 真的没合并（点名分支 tip 与保护分支现状）
#   empty    分支相对 base 没有任何改动（刚建出来 / 净改动为空）——**绝不**当作已合并
#            （M9.6 的同一个坑：空分支的 tip 同样是祖先、两边树也相同）
#   nobranch 分支名解析不到 commit
# 为什么不用 3 路合并（`git merge-tree`）当判据：「已解过冲突 + 后来者又动过同一文件」在本仓库是常态，
# 3 路合并这时会冲突，把已合并的分支判成未合并 —— 宁可报 partial 让人按内容核对，也不假阳。
# 路径一律用 `-z`（NUL 分隔、逐字节原样）读进数组：`git diff --name-only` 默认（core.quotePath=true）
# 会把含非 ASCII / 双引号 / 反斜杠的路径**C 转义并加引号**后再打印，拿那一串当字面 pathspec 就永远
# 匹配不到 —— 这些路径会被当成「main 上已经是分支那一版」（假阳，P244 返修轮次 1 · V30 F1）。
# `-c core.quotePath=false` 救不了：它只放开非 ASCII，含 `"` 或 `\` 的路径照样被引号包住（实测）。
# 输出：一行 `<state>\t<detail>`（恒 rc 0；调用方按 state 决定措辞与是否算证据）。
team_branch_content_merge_state() { # <分支> [<保护分支>]
  local br="${1:-}" into="${2:-$TEAM_PROTECTED_BRANCH}" root="${TEAM_MAIN_ROOT:-$PWD}"
  local base btip ptip p n_all=0 n_diff=0 list="" i=0
  local -a changed=() spec=() missing=()
  if [ -z "$br" ]; then printf 'nobranch\t分支名为空\n'; return 0; fi
  if ! git -C "$root" rev-parse --verify --quiet "$br^{commit}" >/dev/null 2>&1; then
    printf 'nobranch\t分支 %s 解析不到 commit\n' "$br"; return 0
  fi
  base="$(git -C "$root" merge-base "$into" "$br" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  if [ -z "$base" ]; then
    printf 'unmerged\t分支 %s 与 %s 没有共同祖先（分叉点不存在）\n' "$br" "$into"; return 0
  fi
  btip="$(git -C "$root" rev-parse --short "$br" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  ptip="$(git -C "$root" rev-parse --short "$into" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  # --no-renames：改名的老路径也要留在「改过的路径」集合里，逐路径比较才不会漏（默认的改名检测会把它藏起来）
  while IFS= read -r -d '' p; do [ -n "$p" ] && changed+=("$p"); done \
    < <(git -C "$root" diff --name-only -z --no-renames "$base" "$br" 2>/dev/null || true)   # 留：查不到=空答案（不是故障）
  n_all="${#changed[@]}"
  if [ "$n_all" -eq 0 ]; then
    printf 'empty\t分支 %s 相对分叉点 %s 没有任何改动（%s..分支 %s 个提交）—— 没东西可并，也绝不算已合并\n' \
      "$br" "${base:0:9}" "$into" "$(git -C "$root" rev-list --count "$into..$br" 2>/dev/null || printf '?')"   # 留：查不到=空答案（不是故障）
    return 0
  fi
  for p in "${changed[@]}"; do spec+=(":(literal)$p"); done
  while IFS= read -r -d '' p; do [ -n "$p" ] && missing+=("$p"); done \
    < <(git -C "$root" diff --name-only -z --no-renames "$br" "$into" -- "${spec[@]}" 2>/dev/null || true)   # 留：查不到=空答案（不是故障）
  n_diff="${#missing[@]}"
  if [ "$n_diff" -eq 0 ]; then
    printf 'merged\t分支改过的 %s 条路径，%s 现在的内容就是分支那一版\n' "$n_all" "$into"
    return 0
  fi
  if [ "$n_diff" -eq "$n_all" ]; then
    printf 'unmerged\t分支改过的 %s 条路径没有一条在 %s 上是分支那一版（分支 tip %s · %s 现状 %s）\n' \
      "$n_all" "$into" "${btip:-?}" "$into" "${ptip:-?}"
    return 0
  fi
  for p in "${missing[@]}"; do
    i=$((i + 1)); [ "$i" -gt 3 ] && break
    # 显示用：控制字符（换行/制表/回车）会毁掉「一行一条 blocker」的结构，转义成可见写法；
    # 其余字节原样（空格、双引号、反斜杠、非 ASCII 都能直接复制回命令行）。判定仍按原始字节。
    p="${p//$'\n'/\\n}"; p="${p//$'\t'/\\t}"; p="${p//$'\r'/\\r}"
    list="${list:+$list、}${p}"
  done
  [ "$n_diff" -gt 3 ] && list="${list}（另 $((n_diff - 3)) 条）"
  printf 'partial\t分支改过的 %s 条路径里 %s 条已是分支那一版，还差 %s 条：%s（分支 tip %s · %s 现状 %s）\n' \
    "$n_all" "$((n_all - n_diff))" "$n_diff" "$list" "${btip:-?}" "$into" "${ptip:-?}"
  return 0
}

# <content_merge>=1 时 ② 路线改用上面的**内容**判据（认 squash 合并）；只有 change 读取链传 1
# （team_change_unfinished → team_task_open_reason）；done 闸门（team close / board set done）不传，
# 行为逐字不变（P244 要求 4）。
team_done_evidence() { # <ID> [<content_merge>] → 0=有证据（stdout 一行证据）/1=没证据（stdout 检查明细）
  local id="$1" content_merge="${2:-0}" rel="$TEAM_DOCS_DIR/reviews/$id.md" verdict branch tip detail="" phase="" change="" pev=""
  local rep_glob="$TEAM_DOCS_DIR/reports/$id-*.md" rep="" report_detail="" csline="" cstate="" cdetail=""
  verdict="$(team_review_verdict "$id")"
  case "$verdict" in
    PASS)    printf '复验记录 %s（判定 PASS）\n' "$rel"; return 0 ;;
    UNKNOWN) printf '复验记录 %s（判定 UNKNOWN：门禁未配置，人工评审）\n' "$rel"; return 0 ;;
    SKIPPED) printf '复验记录 %s（判定 SKIPPED：PM 选择人工看 diff）\n' "$rel"; return 0 ;;
    missing) detail="不存在" ;;
    none)    detail="存在，但没有「判定: **…**」这一行（不能当作已复验的证据）" ;;
    *)       detail="存在但判定是 $verdict（FAIL/TIMEOUT 不算证据）" ;;
  esac
  branch="$(team_resolve_branch "$id" "" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  tip=""
  if [ -n "$branch" ]; then
    tip="$(git -C "$TEAM_MAIN_ROOT" rev-parse --verify --quiet "$branch^{commit}" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  fi
  if [ -n "$tip" ] && git -C "$TEAM_MAIN_ROOT" merge-base --is-ancestor "$tip" "$TEAM_PROTECTED_BRANCH" 2>/dev/null; then   # 留：查不到=空答案（不是故障）
    # M9.6：祖先还不够 —— 刚建出来、一个提交都没有的分支 tip 同样是祖先（git 分不出「合并了」和「没动过」）。
    # 这条路线再要求分支的提交里有一份报告：报告是交付物，空分支交不出来。
    if rep="$(team_committed_report "$id" "$tip")"; then
      printf '分支 %s（%s）已经是 %s 的祖先，且提交里有报告 %s（代码真的落地了）\n' \
        "$branch" "${tip:0:9}" "$TEAM_PROTECTED_BRANCH" "$rep"
      return 0
    fi
    report_detail="分支 $branch（${tip:0:9}）已经是 $TEAM_PROTECTED_BRANCH 的祖先，但它的提交里没有报告 $rep_glob（刚建出来、一个提交都没有的分支也长这样 —— 报告要提交进 git，工作区里的草稿不算）"
  fi
  # P244：② 路线的 squash 形状 —— tip 不是祖先，但分支改过的路径内容已经全在保护分支上。
  if [ -z "$report_detail" ] && [ -n "$tip" ] && [ "$content_merge" = "1" ]; then
    csline="$(team_branch_content_merge_state "$branch" "$TEAM_PROTECTED_BRANCH")"
    cstate="${csline%%$'\t'*}"; cdetail="${csline#*$'\t'}"
    case "$cstate" in
      merged)
        # 与 M9.6 的祖先路线同规则：并入之外还要分支的提交里有一份报告（报告是交付物）
        if rep="$(team_committed_report "$id" "$tip")"; then
          printf '分支 %s（%s）已按 squash 合并（内容一致）：%s；提交里有报告 %s（代码真的落地了）\n' \
            "$branch" "${tip:0:9}" "$cdetail" "$rep"
          return 0
        fi
        report_detail="已按 squash 合并（内容一致）：$cdetail；但分支的提交里没有报告 $rep_glob（报告要提交进 git，工作区里的草稿不算）" ;;
      partial)
        report_detail="内容部分一致：$cdetail（解过冲突、或后来者又动过同一文件都长这样 —— 按内容核对，别机械重并）" ;;
      unmerged)
        report_detail="未合并：$cdetail" ;;
      empty)
        report_detail="未合并（分支没有自己的改动）：$cdetail" ;;
    esac
  fi
  # M9.2：声明了已知 phase 的任务再给一条**阶段专属**的证据路线；phase 为空（未声明/`-`/不认识）
  # 时整段跳过 —— 旧规则逐字不变。
  phase="$(team_task_phase "$id")"
  if [ -n "$phase" ] && [ "${TEAM_SPEC_WORKFLOW:-openspec}" != brief ]; then
    change="$(team_task_change "$id")"
    if pev="$(team_done_phase_evidence "$id" "$phase" "$change")"; then
      printf '阶段 %s 的交付证据：%s\n' "$phase" "$pev"
      return 0
    fi
  fi
  printf '  - ① 复验记录 %s：%s\n' "$rel" "$detail"
  if [ -n "$report_detail" ]; then
    printf '  - ② 分支是否已并入 %s：%s\n' "$TEAM_PROTECTED_BRANCH" "$report_detail"
  elif [ -z "$branch" ]; then
    printf '  - ② 分支是否已并入 %s：找不到 %s 的分支\n' "$TEAM_PROTECTED_BRANCH" "$id"
  elif [ -z "$tip" ]; then
    printf '  - ② 分支是否已并入 %s：分支 %s 解析不到 commit\n' "$TEAM_PROTECTED_BRANCH" "$branch"
  else
    printf '  - ② 分支是否已并入 %s：%s（%s）的提交还不在里面（squash 合并不会让分支 tip 变成祖先）\n' \
      "$TEAM_PROTECTED_BRANCH" "$branch" "${tip:0:9}"
  fi
  [ -n "$phase" ] && printf '  - ③ 阶段 %s 的交付证据：%s\n' "$phase" "$pev"
  return 1
}

# M9.3（D16 的工具侧）：这个任务**结束了吗**？—— 派单前用它判断「是不是在同一个 agent 上叠第二个任务」。
# 判据与 done 闸门同源（① 复验记录 / ② 已并入保护分支 / ③ 阶段证据），再加看板裁决：
# done·closed·dropped 是在看板转变那一刻核对过证据的（M9.2/M9.4），这里不反过来质疑它。
# 0 → stdout 一行「凭什么算结束」；1 → stdout 一行「为什么还没结束」（看板状态 + 交付证据的明细）。
team_task_open_reason() { # <ID> [<content_merge>] → 0=已结束 / 1=还没结束（stdout 都是一行，供消息直接引用）
  # <content_merge>=1：② 路线用 P244 的**内容**判据（认 squash 合并）。change 读取链传 1
  # （team_change_unfinished）；派单叠任务守卫不传，判据与 done 闸门保持一致。
  local id="$1" st ev detail
  st="$(team_board_status "$id")"
  case "$st" in
    done|closed|dropped) printf '看板状态 %s\n' "$st"; return 0 ;;
  esac
  if ev="$(team_done_evidence "$id" "${2:-0}" 2>/dev/null)"; then printf '%s\n' "$ev"; return 0; fi   # 留：查不到=空答案（不是故障）
  # 没结束：把 team_done_evidence 的明细（每行 "  - …"）压成一行 —— 不另写一套判据，免得两处漂移
  detail="$(printf '%s\n' "$ev" | sed -n 's/^  - /；/p' | tr -d '\n')"
  printf '看板状态 %s%s\n' "${st:-（BOARD 里没有这一行）}" "${detail:-（没有交付证据）}"
  return 1
}

# ---------------------------------------------------------------- P23/B1 · change 读取模型
# 任务书是 task↔change 映射的**唯一**账本（design §2「不做第二个 spec 系统」）：
# 一次 awk 扫过 docs/team/tasks/*.md 拿到全部映射行，没有 per-file 子进程、没有 state/changes.json。
team_change_tasks() { # <change id> → 每行 "<ID>\t<phase>\t<agent>\t<brief 绝对路径>"（严格 change: 相等；按文件名序）
  local want="$1" dir="$TEAM_DOCS_ABS/tasks"
  [ -n "$want" ] || return 0
  [ -d "$dir" ] || return 0
  awk -v want="$want" '
    function trim(s) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", s); return s }
    function val(line) { v = substr(line, index(line, ":") + 1); sub(/[[:space:]]+#.*$/, "", v); return trim(v) }
    function flush() {
      if (row_id != "" && nchg == 1 && chg == want)
        printf "%s\t%s\t%s\t%s\n", row_id, (phase == "" ? "-" : phase), (agent == "" ? "-" : agent), file
    }
    FNR == 1 {
      flush()
      file = FILENAME; row_id = ""; phase = ""; agent = ""; chg = ""; nchg = 0
      base = FILENAME; sub(/^.*\//, "", base); sub(/\.md$/, "", base); base = base "-"; sub(/-.*$/, "", base)
      row_id = base; has_task = 0
    }
    match($0, /^[[:space:]]*[A-Za-z_][A-Za-z0-9_-]*:/) {
      key = $0; sub(/:.*/, "", key); gsub(/^[[:space:]]+/, "", key)
      v = val($0)
      if (key == "task")               { if (!has_task && v != "") { has_task = 1; row_id = v } }
      else if (key == "phase")         { if (phase == "") phase = v }
      else if (key == "agent")         { if (agent == "") agent = v }
      else if (key == "change")        { nchg++; chg = v }
    }
    END { flush() }' "$dir"/*.md 2>/dev/null || true   # 留：查不到=空答案（不是故障）
}

# 未结束的任务（判据 = team_task_open_reason，与 done 闸门/叠任务守卫同源，不另立一套）
# P244：这里是 change 读取链（change status / 归档闸门 / delta 单写者守卫）的唯一入口 —— 传
# content_merge=1，让 ② 路线认 squash 合并（不然「所有任务完成」对改过代码的 change 恒假）。
team_change_unfinished() { # <change id> → 每行 "<ID>\t<phase>\t<看板状态>\t<没结束的原因>\t<brief 绝对路径>"
  local id="$1" tid tphase tagent brief reason st
  while IFS=$'\t' read -r tid tphase tagent brief; do
    [ -n "$tid" ] || continue
    if reason="$(team_task_open_reason "$tid" 1)"; then continue; fi
    st="$(team_board_status "$tid")"
    printf '%s\t%s\t%s\t%s\t%s\n' "$tid" "$tphase" "${st:--}" "$reason" "$brief"
  done < <(team_change_tasks "$id")
  return 0
}

# 阻塞项（人类可读、两处共用同一份措辞：team change status 的 blockers 与归档闸门的拒绝）
# → 每行一个阻塞任务；0 = 没有阻塞任务（注意：没有任务时也不叫 ready）
team_change_blockers() { # <change id> [<排除的任务 id>]
  local id="$1" skip="${2:-}" n=0 tid tphase st reason _brief
  while IFS=$'\t' read -r tid tphase st reason _brief; do
    [ -n "$tid" ] || continue
    [ -n "$skip" ] && [ "$tid" = "$skip" ] && continue
    n=$((n + 1))
    printf '%s · %s · %s · %s\n' "$tid" "$tphase" "$st" "$reason"
  done < <(team_change_unfinished "$id")
  [ "$n" -eq 0 ]
}

# P209 · 清单（tasks.md）也是归档前提：同族第三次（P151 F3 · P175 F3 · P206 F1 —— 每次都有人
# 发现 23/24/16 项 0 勾却归档了）。判据只数**空框**（`[ ]`）：勾上并注明原因的项（例如「引用 P206」）
# 不拦——「勾选要如实」是 apply 作者的承诺，不是这里能判的。
# 清单文件在哪：活动目录优先；change 已归档时读归档那一份（`openspec archive` 之后归档任务的 done
# 闸门才跑，这时活动目录已经不在；只读活动目录的话，真实时序里的第二道闸门永远看不到清单）。
# 解析与 openspec 自己的 task-progress.js 对齐：允许前导空白与 `*` 项目符号，`[x]`/`[X]` 一律算勾上。
team_change_tasks_file() { # <change id> → stdout 清单路径（没有 → 空输出，恒 rc 0）
  local id="$1" root d best=""
  [ -n "$id" ] || return 0
  root="$(team_spec_dir_abs)/changes"
  if [ -f "$root/$id/tasks.md" ]; then printf '%s\n' "$root/$id/tasks.md"; return 0; fi
  for d in "$root/archive/$id/tasks.md" "$root/archive/"*"-$id/tasks.md"; do
    [ -f "$d" ] && best="$d"
  done
  if [ -n "$best" ]; then printf '%s\n' "$best"; fi
  return 0
}

# 未勾项 > 0 → stdout 一行（计数 + 前三条的行号/标题，行宽有界）；0 = 没有未勾项。
# 与 team_change_blockers 同一份措辞口径：调用方（team change status / 归档闸门）原样打印。
team_change_checklist_blockers() { # <change id> → 0=没有未勾项 / 1=有（stdout 一行点名）
  local id="$1" f n=0 out="" line no body title
  f="$(team_change_tasks_file "$id")"
  [ -n "$f" ] && [ -f "$f" ] || return 0
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    no="${line%%:*}"
    body="${line#*:}"
    title="$(printf '%s\n' "$body" | sed -E 's/^[[:space:]]*[-*][[:space:]]+\[[[:space:]]\][[:space:]]*//; s/[[:space:]]+$//')"
    [ -n "$title" ] || title="-"
    if [ "${#title}" -gt 60 ]; then title="${title:0:60}…"; fi
    n=$((n + 1))
    if [ "$n" -le 3 ]; then out="${out}${out:+ · }tasks.md:${no}「${title}」"; fi
  done < <(grep -nE '^[[:space:]]*[-*][[:space:]]+\[[[:space:]]\][[:space:]]*' "$f" 2>/dev/null || true)   # 留：查不到=空答案（不是故障）
  [ "$n" -gt 0 ] || return 0
  [ "$n" -gt 3 ] && out="${out} · 另有 $((n - 3)) 项"
  printf 'checklist · %s 项未勾 · %s\n' "$n" "$out"
  return 1
}

# 就绪判据只有这一处（design §6）：至少一个任务指向它，且除 <排除的任务> 外全部结束，且清单没有未勾项。
# stdout = 「为什么没就绪」（ready 时为空）；0 = ready / 1 = 没就绪。
team_change_readiness() { # <change id> [<排除的任务 id>（归档任务自己）]
  local id="$1" skip="${2:-}" rows n=0 rc=0
  rows="$(team_change_tasks "$id")"
  [ -n "$rows" ] && n="$(printf '%s\n' "$rows" | grep -c . || true)"   # 留：无匹配=0，负数也是答案
  if [ "${n:-0}" -eq 0 ]; then
    printf '没有任务指向 change %s（就绪 = 至少一个任务，且除归档任务自己外全部结束）\n' "$id"
    return 1
  fi
  team_change_blockers "$id" "$skip" || rc=1
  team_change_checklist_blockers "$id" || rc=1
  return "$rc"
}

team_change_ready() { # <change id> → 0 = ready / 1 = 没就绪（stdout 吞掉明细）
  team_change_readiness "$1" >/dev/null
}

# 一个 change 的 delta 文件（repo 相对路径；`specs/*/spec.md`）。不调 git，纯 glob。
team_change_delta_files() { # <change id> → 每行一个 "<spec dir>/changes/<id>/specs/<cap>/spec.md"
  local id="$1" d f
  d="$(team_spec_dir_abs)/changes/$id/specs"
  for f in "$d"/*/spec.md; do
    [ -f "$f" ] || continue
    printf '%s\n' "${f#"$TEAM_MAIN_ROOT"/}"
  done
  return 0
}

# 任务书声明的 delta 目标，展开成**文件**（design §4）：`-` → 空；缺行（team_task_deltas 给 `*`）→
# 该 change 现有的每一个 delta 文件；列表 → `specs/<cap>/spec.md`。
# → 0 = 每行一个文件；1 = stdout 一行拒绝原因（deltas: 行坏掉时不静默当作空集）
team_task_delta_targets() { # <任务书> <change id>
  local brief="$1" change="$2" toks tok
  toks="$(team_task_deltas "$brief")" || { printf '%s\n' "$toks"; return 1; }
  case "$toks" in
    '*') team_change_delta_files "$change"; return 0 ;;
    '')  return 0 ;;
  esac
  while IFS= read -r tok; do
    [ -n "$tok" ] || continue
    printf '%s/changes/%s/specs/%s/spec.md\n' "$TEAM_SPEC_DIR" "$change" "$tok"
  done <<< "$toks"
  return 0
}

# 一个 change 的 apply（或未声明 phase 的）任务作者集合 —— 规则 3 的唯一判据（视图与守卫共用）。
# 输出三类行（0 恒定；列序固定 kind → agent → task id）：
#   agent\t<agent>\t<task id>      该作者写过一个 apply 任务
#   dropped\t-\t<task id>           apply 任务已 dropped（显式排除，并在消息里点名）
#   missing\t-\t<task id>\t<为什么>  读不到任务书 / 头里没有 agent:（信号缺失要吵，但不冒充干净）
team_change_apply_authors() { # <change id>
  local id="$1" tid tphase tagent brief a
  while IFS=$'\t' read -r tid tphase tagent brief; do
    [ -n "$tid" ] || continue
    case "$tphase" in apply|-) ;; *) continue ;; esac
    if [ ! -f "$brief" ]; then printf 'missing\t-\t%s\t任务书读不到（%s）\n' "$tid" "$brief"; continue; fi
    case "$(team_board_status "$tid")" in dropped) printf 'dropped\t-\t%s\n' "$tid"; continue ;; esac
    a="$tagent"
    [ "$a" = "-" ] && a="$(team_brief_field_raw "$brief" agent | head -1)"
    if [ -z "$a" ] || [ "$a" = "-" ]; then printf 'missing\t-\t%s\t头里没有 agent: 行\n' "$tid"; continue; fi
    printf 'agent\t%s\t%s\n' "$a" "$tid"
  done < <(team_change_tasks "$id")
  return 0
}

# 「自验」标记（design §5）：verify 任务的 agent 同时是同一 change 的某个 apply 任务的 agent。
# 视图（team change status）与派单守卫共用这一个谓词，两处不各写一份。
team_self_verify_mark() { # <verify 任务的 agent> <team_change_apply_authors 的输出> → 标记行（没有 → 空）
  local agent="$1" lines="$2" kind a tid out=""
  while IFS=$'\t' read -r kind a tid _why; do
    [ "$kind" = agent ] || continue
    [ "$a" = "$agent" ] || continue
    out="${out:+$out、}$tid"
  done <<< "$lines"
  [ -n "$out" ] && printf 'self-verify: %s（作者任务 %s）\n' "$agent" "$out"
  return 0
}

# 任务的**一行**交付证据（team change status 的 evidence 列；与 done 闸门同源）
# P244：<分支> 传进来时，没有复验判定与阶段证据的行改用**内容**判据说清「分支落地了吗」——
# 三种状态（已按 squash 合并 / 内容部分一致 / 未合并）在行里就读得出来，不必去 blockers 里找。
team_task_evidence_line() { # <ID> [<分支>]
  local id="$1" branch="${2:-}" v phase change pev st csline cstate cdetail
  v="$(team_review_verdict "$id")"
  case "$v" in
    PASS|FAIL|TIMEOUT|SKIPPED|UNKNOWN) printf '%s/%s.md: %s\n' "$TEAM_DOCS_DIR" "$id" "$v"; return 0 ;;
  esac
  phase="$(team_task_phase "$id")"
  change="$(team_task_change "$id")"
  if [ -n "$phase" ]; then
    if pev="$(team_done_phase_evidence "$id" "$phase" "$change" 2>/dev/null)"; then   # 留：查不到=空答案（不是故障）
      printf '%s\n' "$pev"; return 0
    fi
  fi
  if [ -n "$branch" ]; then
    csline="$(team_branch_content_merge_state "$branch" "$TEAM_PROTECTED_BRANCH")"
    cstate="${csline%%$'\t'*}"; cdetail="${csline#*$'\t'}"
    case "$cstate" in
      merged)   printf '已按 squash 合并（内容一致）：%s\n' "$cdetail"; return 0 ;;
      partial)  printf '内容部分一致：%s\n' "$cdetail"; return 0 ;;
      unmerged) printf '未合并：%s\n' "$cdetail"; return 0 ;;
      empty)    printf '未合并（分支没有自己的改动）：%s\n' "$cdetail"; return 0 ;;
    esac
  fi
  st="$(team_board_status "$id")"
  printf '—（看板 %s）\n' "${st:-没有这一行}"
}

# done 的闸门：证据 / 显式覆盖。成功时 stdout 第一行是「判定行」（OK/FORCED），后面是证据明细；
# 失败时 stdout 空、明细与继续办法都打到 stderr（调用方照原样返回 1 即可）。
team_done_gate() { # <ID> <命令标签>
  local id="$1" label="$2" ev reason="" phase="" hint=""
  if ev="$(team_done_evidence "$id")"; then
    printf 'OK：%s\n' "$ev"
    return 0
  fi
  if [ "${TEAM_BOARD_DONE_FORCE:-0}" = "1" ]; then
    reason="${TEAM_BOARD_DONE_REASON:-}"
    if [ -z "$(team_trim "$reason")" ]; then
      team_err "TEAM_BOARD_DONE_FORCE=1 但 TEAM_BOARD_DONE_REASON 是空的：覆盖要写清楚为什么，否则审计里只有一个'forced'"
      printf '%s\n' "$ev" >&2
      return 1
    fi
    printf 'FORCED：PM 显式覆盖（理由：%s）\n%s\n' "$reason" "$ev"
    return 0
  fi
  printf '%s\n' "$ev" >&2
  team_err "没有可核对的证据（BOARD 未改动）——done 是一句承诺，不能只凭手写"
  team_err "  ① 先复验（判定 PASS），或把**带已提交报告**（$TEAM_DOCS_DIR/reports/$id-*.md）的分支并入 $TEAM_PROTECTED_BRANCH（M9.6：合并与报告要同时在）"
  team_err "     复验：$TEAM_CLI review $id --dir <独立checkout>"
  team_err "  ② PM 确认可以直接 done：TEAM_BOARD_DONE_FORCE=1 TEAM_BOARD_DONE_REASON=\"为什么\" $label"
  # 声明了 phase 的任务再把**阶段专属**的下一步写出来（没声明 → hint 为空，消息与以前逐字相同）
  phase="$(team_task_phase "$id")"
  [ "${TEAM_SPEC_WORKFLOW:-openspec}" = brief ] && phase=""
  hint="$(team_done_phase_next "$id")"
  [ -n "$phase" ] && team_err "  ③ 阶段 $phase 的交付：$hint"
  return 1
}

# 审计：每次真的写上 done 都留一条（含当时核对了什么 / 为什么覆盖）
team_done_record() { # <ID> <命令标签> <team_done_gate 的判定行及明细>
  local id="$1" label="$2" ev="$3" f
  f="$TEAM_DOCS_ABS/reviews/$id-done.md"
  mkdir -p "$(dirname "$f")"
  {
    [ -s "$f" ] && printf '\n'
    printf -- '- %s · `%s` · %s\n' "$(team_timestamp)" "$label" "$(printf '%s' "$ev" | head -1)"
    printf '%s' "$ev" | tail -n +2 | sed 's/^/  - /'
  } >> "$f"
  return 0
}

team_board_set() { # <id> <status> → 未知 id / done 无证据：返回 1 且**不写文件**
  local f="$TEAM_DOCS_ABS/BOARD.md" id="$1" st="$2" ev="" label
  [ -f "$f" ] || return 1
  if ! team_board_has "$id"; then
    team_err "BOARD 里没有 $id：没有改动，也不算「更新成功」"
    local ids; ids="$(team_board_ids | tr '\n' ' ')"
    [ -n "${ids// /}" ] && team_err "  现有 id：${ids% }"
    team_err "  新增一行：$TEAM_CLI board add $id <标题>；或按项目类别建单：$TEAM_CLI task $id --title … --category routine"
    return 1
  fi
  label="$TEAM_CLI board set $id $st"
  if [ "$st" = "done" ]; then
    ev="$(team_done_gate "$id" "$label")" || return 1
    team_dim "  done 证据：$(printf '%s' "$ev" | head -1)"
  fi
  team_board_write "$id" "$st" || return 1
  [ "$st" = "done" ] && team_done_record "$id" "$label" "$ev"
  return 0
}

# M48：给**已有行**指派 agent 的正门 —— 以前只能再 `board add` 一行（重复 ID 就是这么进来的，
# 而 add 的「已有行就不加」守卫在 task --title 那条路上，指派这条路根本没有入口）。
# 只改那一行的 agent 列，行数不变；未知 id / 空参数拒绝且一个字节都不写（与 board set 同风格）。
# 寻址语义与 board set 一致：按 ID 找，同 ID 的多行一起改（本次不改变既有寻址语义）。
team_board_assign() { # <id> <agent> → 0=改了一行；1=拒绝（不落盘）
  local id="$1" ag="$2"
  [ -f "$TEAM_DOCS_ABS/BOARD.md" ] || return 1
  if [ -z "$id" ] || [ -z "$ag" ]; then
    team_err "用法：$TEAM_CLI board assign <ID> <agent>"
    return 1
  fi
  if ! team_board_has "$id"; then
    team_err "BOARD 里没有 $id：没有改动"
    local ids; ids="$(team_board_ids | tr '\n' ' ')"
    [ -n "${ids// /}" ] && team_err "  现有 id：${ids% }"
    return 1
  fi
  team_board_write_col "$id" agent "$ag" || return 1
  return 0
}

team_board_add() { # <id> <title> <agent> <branch> <deps> [allow-dup:0|1]
  local f="$TEAM_DOCS_ABS/BOARD.md" key
  key="$(team_board_lock_key "$f")" || return 1
  team_with_lock "$key" team_board_add_locked "$f" "$@" || return 1
  team_scan_invalidate board
}

team_board_add_locked() {
  local f="$1"; shift
  local TEAM_SCAN_CACHE=0
  [ -f "$f" ] || return 1
  # M48：同 ID 的第二行先拒绝（与 board set 的「未知 id 不写」同风格：拒绝时一个字节都不写）。
  # 历史遗留的共用 ID 保留，但**新增**重复必须显式说清楚（--allow-dup 并落一条审计）。
  local allow_dup="${6:-0}" dup_prev=0
  if team_board_has "$1"; then
    if [ "$allow_dup" != "1" ]; then
      local prev pst ptitle
      prev="$(team_board_row "$1" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
      pst="$(team_board_field "$prev" status)"
      ptitle="$(team_board_field "$prev" task)"
      team_err "BOARD 里已经有 $1（状态 ${pst:-?} · 「${ptitle}」）：没有改动"
      team_err "  同 ID 多行会让面板焦点/状态/报告指错行。改 ID 里程碑编号，或确实要两条时显式允许："
      team_err "  $TEAM_CLI board add $1 <标题> --allow-dup   （会往 state/watchdog.log 落一条审计）"
      team_err "  只是要给已有行指派 agent → $TEAM_CLI board assign $1 <agent>（只改那一行，行数不变）"
      return 1
    fi
    dup_prev=1
  fi
  # 与文件现有列数对齐：额外的列填 -（这样加了自定义列也不会错位）
  local ncols idcol taskcol agentcol branchcol depscol stcol cells=() i
  # 列数取「任务表表头行」的列数（文件里可能还有别的表，取最后一行会数错）
  ncols="$(awk 'BEGIN{FS="|"} /^\|/ { v=$2; gsub(/^[ \t]+|[ \t]+$/,"",v); if (v=="ID") { print NF; exit } }' "$f")" || return 1
  [ -n "$ncols" ] || ncols=8
  idcol="$(team_board_col id)"; taskcol="$(team_board_col task)"; agentcol="$(team_board_col agent)"
  branchcol="$(team_board_col branch)"; depscol="$(team_board_col deps)"; stcol="$(team_board_col status)"
  for ((i=1;i<ncols;i++)); do cells+=( " " ); done
  cells[$((idcol-1))]=" $1 "; cells[$((taskcol-1))]=" $2 "; cells[$((agentcol-1))]=" $3 "
  cells[$((branchcol-1))]=" $4 "; cells[$((depscol-1))]=" ${5:--} "; cells[$((stcol-1))]=" todo "
  # 字段 1 是行首的空单元（在第一个 | 之前），要打印的是字段 2..ncols-1 → cells[1..ncols-2]
  local row="|"
  for ((i=1;i<ncols-1;i++)); do row="$row${cells[$i]:- }|"; done
  # 插到「任务表」的最后一行之后（模板末尾还有别的表：直接 append 会跑到别的表里去）
  local hdr last
  hdr="$(awk 'BEGIN{FS="|"} /^\|/ { v=$'"$idcol"'; gsub(/^[ \t]+|[ \t]+$/,"",v); if (v=="ID") { print NR; exit } }' "$f")" || return 1
  if [ -n "$hdr" ]; then
    last="$(awk -v start="$hdr" 'NR>=start { if ($0 ~ /^\|/) last=NR; else if (last) exit } END{print last}' "$f")" || return 1
  else
    last="$(awk '/^\|/ { last=NR } END{print last}' "$f")" || return 1
  fi
  if [ -n "$last" ]; then
    local plan stamp='' head=0 tc=0
    plan="$(awk -F'|' -v last="$last" -v row="$row" -v ic="$idcol" -v tc="$taskcol" -v ac="$agentcol" \
      -v bc="$branchcol" -v dc="$depscol" -v sc="$stcol" -v native_width="$ncols" "$_TEAM_BOARD_TIME_AWK"'
      { bt_scan() }
      END {
        if (!bt_writable() || last!=bt_end || row ~ /\n/ || ic!=bt_col["id"] || tc!=bt_col["task"] ||
            ac!=bt_col["agent"] || bc!=bt_col["branch"] || dc!=bt_col["deps"] || sc!=bt_col["status"]) exit
        n=split(row, cells, FS)
        if (n==native_width && bt_task_id(bt_trim(cells[ic])) && (n==bt_width || (bt_last_cell() && n==bt_width-1))) {
          if (!bt_last_cell()) printf "%d 0\n", bt_head
          else printf "0 %d\n", (n==bt_width ? bt_col["time"] : 0)
        }
      }' "$f")" || return 1
    if [ -n "$plan" ]; then
      read -r head tc <<< "$plan"
      stamp="$(team_timestamp)" || return 1
    fi
    awk -v last="$last" -v row="$row" -v head="$head" -v tc="$tc" -v stamp="$stamp" "$_TEAM_BOARD_TIME_AWK"'
      BEGIN {
        FS=OFS="|"
        if (stamp!="") {
          if (!tc) row=bt_append(row, " "stamp" ")
          else { n=split(row, cells, FS); cells[tc]=" "stamp" "; row=cells[1]; for(i=2;i<=n;i++) row=row OFS cells[i] }
        }
      }
      head && FNR==head { $0=bt_append($0, " Teamsmith Updated UTC ") }
      head && FNR==head+1 { $0=bt_append($0, "---") }
      { print; if (FNR==last) print row }
    ' "$f" > "$f.tmp" || { rm -f "$f.tmp"; return 1; }
  else
    # Preserve the original append bytes even when a legacy board has no pipe lines.
    { cat "$f" && printf '%s\n' "$row"; } > "$f.tmp" || { rm -f "$f.tmp"; return 1; }
  fi
  mv "$f.tmp" "$f" || { rm -f "$f.tmp"; return 1; }
  # 显式允许的重复：审计里留一条（谁在什么时候往同一个 ID 加了第二行、当时几行）
  if [ "$dup_prev" = "1" ]; then
    local dupline; dupline="$(team_board_duplicate_ids | grep -F "$1 ×" | head -1 || true)"   # 留：无匹配=0，负数也是答案
    team_wlog "board add $1 --allow-dup：显式新增同 ID 行（${dupline:-同 ID 多行}；标题「$2」）"
  fi
}

# ---------------------------------------------------------------- 模板渲染
# 模板里用 {{KEY}} 占位；值里的 sed 元字符会被转义。
team_render() { # <template-file> [KEY=VALUE ...]
  # 替换用 bash 参数展开（不经过 sed —— sed 替换串里 & = 命中文本）。
  # 但 bash 5.2+ 默认打开 patsub_replacement，替换串里的 & 同样会变成"命中文本"：
  # 于是 TEAM_GATES="a && b" 会渲染成 "a {{GATES}}{{GATES}} b"（外部项目实测踩过）。
  # 所以这里显式关掉它，替换完再恢复。
  local tmpl="$1"; shift
  local out kv k v had_pr=0
  if shopt -q patsub_replacement 2>/dev/null; then had_pr=1; shopt -u patsub_replacement; fi   # 留：本机可能没这项能力，按回退走
  out="$(cat "$tmpl")" || { team_err "模板不可读：$tmpl"; return 1; }
  for kv in "$@"; do
    k="${kv%%=*}"; v="${kv#*=}"
    out="${out//\{\{$k\}\}/$v}"
  done
  [ "$had_pr" = "1" ] && shopt -s patsub_replacement
  printf '%s\n' "$out"
}

# Select workflow-tagged blocks (`<!-- workflow:openspec:start -->` … `:end -->`) after normal {{KEY}} render.
# Shared text outside markers is kept verbatim; marker lines themselves never reach the generated file.
team_workflow_blocks() { # <openspec|brief>
  local wf="$1"
  case "$wf" in openspec|brief) ;; *) return 2 ;; esac
  awk -v wf="$wf" '
    /^<!-- workflow:(openspec|brief):start -->$/ {
      tag=$0; sub(/^<!-- workflow:/,"",tag); sub(/:start -->$/,"",tag)
      skip=(tag != wf); next
    }
    /^<!-- workflow:(openspec|brief):end -->$/ { skip=0; next }
    !skip { print }
  '
}
team_render_workflow() { # <openspec|brief> <template-file> [KEY=VALUE ...]
  local wf="$1" tmpl="$2"; shift 2
  team_render "$tmpl" "$@" | team_workflow_blocks "$wf"
}
# 共用落盘处理：先把渲染结果完整写到目标所在物理目录的独占临时文件，再发布到真实落点。
# 目标为合法符号链接时写其落点文件而不替换链接本身；原先不存在时用 ln -T 发布（并发已新建则失败返回，不覆盖并发创建）；
# 原先已存在（且 --force）时 mv -T 原子替换目标文件。任何失败只清理本次临时文件。
team_publish_rendered_tmp() { # <目标原路径 dest> <已写好的临时文件 dtmp> <是否原不存在: 0|1>
  local dest="$1" dtmp="$2" was_absent="$3" real_dest=""
  real_dest="$(realpath -e -- "$dest" 2>/dev/null)" || real_dest=""
  if [ "$was_absent" = 1 ]; then
    if ln -T -- "$dtmp" "$dest" 2>/dev/null; then
      rm -f -- "$dtmp" || { team_err "write 失败（临时文件清理失败）：$dtmp"; return 1; }
      return 0
    fi
    rm -f -- "$dtmp" || team_warn "临时文件清理失败：$dtmp"
    team_err "write 失败（目标在写入期间已被并发创建或链接异常，未覆盖）：$dest"
    return 1
  fi
  if [ -z "$real_dest" ] || ! mv -T -- "$dtmp" "$real_dest"; then
    rm -f -- "$dtmp" || team_warn "临时文件清理失败：$dtmp"
    team_err "write 失败（原子替换目标失败，目标未确认更新）：$dest"
    return 1
  fi
  return 0
}

team_prepare_render_tmp() { # <dest> -> stdout 同目录独占临时文件路径（调用方随后写入并负责清理）
  local dest="$1"
  [ ! -d "$dest" ] || { team_err "write 失败：目标是目录（$dest）"; return 1; }
  mkdir -p "$(dirname -- "$dest")" || { team_err "write 失败（建目录）：$(dirname -- "$dest")"; return 1; }
  mktemp "$(dirname -- "$dest")/.team-render.XXXXXX"
}

team_finish_render_tmp() { # <dest> <dtmp> <was_absent> -> 设权限并发布
  local dest="$1" dtmp="$2" was_absent="$3" _um
  if [ "$was_absent" = 0 ] && [ -e "$dest" ]; then
    if ! chmod --reference="$dest" "$dtmp"; then
      rm -f -- "$dtmp" || team_warn "临时文件清理失败：$dtmp"
      team_err "write 失败（保留原权限失败，目标未改动）：$dest"
      return 1
    fi
  else
    _um="$(umask)"
    if ! chmod "$(printf '%04o' "$(( 0666 & ~_um ))")" "$dtmp"; then
      rm -f -- "$dtmp" || team_warn "临时文件清理失败：$dtmp"
      team_err "write 失败（新文件权限设置失败）：$dest"
      return 1
    fi
  fi
  team_publish_rendered_tmp "$dest" "$dtmp" "$was_absent"
}

team_render_to_workflow() { # <wf> <template> <dest> <force:0|1> [KEY=VALUE ...] —— 与 team_render_to 共用同一套落盘处理
  local wf="$1" tmpl="$2" dest="$3" force="$4"; shift 4
  if [ -f "$dest" ] && [ "$force" != "1" ]; then
    team_dim "skip  $dest（已存在）"
    return 0
  fi
  local was_absent=0 dtmp="" rendered=""
  [ -e "$dest" ] || [ -L "$dest" ] || was_absent=1
  # 先捕获 team_render 返回码（避免管道后段成功掩盖模板读取失败），再按工作流块过滤写入临时文件
  if ! rendered="$(team_render "$tmpl" "$@")"; then
    team_err "write 失败（渲染模板未成功，目标未改动）：$tmpl"
    return 1
  fi
  dtmp="$(team_prepare_render_tmp "$dest")" || return 1
  if ! printf '%s\n' "$rendered" | team_workflow_blocks "$wf" > "$dtmp"; then
    rm -f -- "$dtmp" || team_warn "临时文件清理失败：$dtmp"
    team_err "write 失败（写入临时文件失败，目标未改动）：$dest"
    return 1
  fi
  team_finish_render_tmp "$dest" "$dtmp" "$was_absent" || return 1
  team_ok "write $dest"
}

team_render_to() { # <template> <dest> <force:0|1> [KEY=VALUE ...] —— 共用落盘处理，正文仍走原 plain 渲染器
  local tmpl="$1" dest="$2" force="$3"; shift 3
  if [ -f "$dest" ] && [ "$force" != "1" ]; then
    team_dim "skip  $dest（已存在）"
    return 0
  fi
  local was_absent=0 dtmp=""
  [ -e "$dest" ] || [ -L "$dest" ] || was_absent=1
  dtmp="$(team_prepare_render_tmp "$dest")" || return 1
  if ! team_render "$tmpl" "$@" > "$dtmp"; then
    rm -f -- "$dtmp" || team_warn "临时文件清理失败：$dtmp"
    team_err "write 失败（渲染模板未成功，目标未改动）：$tmpl"
    return 1
  fi
  team_finish_render_tmp "$dest" "$dtmp" "$was_absent" || return 1
  team_ok "write $dest"
}

team_tmpl_dir() { printf '%s\n' "$TEAM_SKILL_DIR/templates"; }

# 主工作树里「与代码无关」的脏文件：PM 自己的文档/看板/复验记录不阻塞合并
# （gitignored 的 inbox/state 本来就不在 status 里）
team_main_dirty_external() {
  local line path
  team_git_main status --porcelain | while IFS= read -r line; do
    [ -n "$line" ] || continue
    path="${line:3}"; path="${path##* -> }"
    case "$path" in
      "$TEAM_DOCS_DIR/"*|.pi/team/*|"${TEAM_TOKEN_FILE:-.gh-pat}"|"${TEAM_GITLAB_TOKEN_FILE:-.gitlab-pat}")
        [ "${TEAM_DEBUG:-0}" = "1" ] && printf 'ignored: %s\n' "$line" >&2 ; continue ;;
      *) printf '%s\n' "$line" ;;
    esac
  done
}

# ---------------------------------------------------------------- BOARD
# BOARD.md 行更新：| ID | 任务 | Agent | 分支 | 依赖 | 状态 |

# ---------------------------------------------------------------- BOARD 列映射（②）
# BOARD 的列必须可容忍额外列：按表头名字定位，而不是硬编码列号。
# 输出 "<id> <task> <agent> <branch> <deps> <status>"（1-based 列号；缺表头时用默认 2 3 4 5 6 7）
team_board_cols_direct() { # [file|-]; uncached reader
  local f="${1:-$TEAM_DOCS_ABS/BOARD.md}"
  if [ "$f" = - ] || [ -f "$f" ]; then
    awk 'BEGIN{FS="|"}
      /^\|/ {
        line=$0
        if (line !~ /[Ii][Dd]/) next
        n=NF
        for (i=2;i<n;i++) { name=$(i); gsub(/^[ \t]+|[ \t]+$/,"",name)
          if (name=="ID"||name=="编号") id=i
          else if (name=="任务"||name=="标题"||name=="Title"||name=="Task") task=i
          else if (name ~ /^[Aa]gent$/) agent=i
          else if (name=="分支"||name=="Branch") branch=i
          else if (name=="依赖"||name=="Deps"||name=="Depends") deps=i
          else if (name=="状态"||name=="Status") status=i
        }
        if (id && task && status) { printf "%d %d %d %d %d %d\n", id, task, agent?agent:0, branch?branch:0, deps?deps:0, status; exit }
      }' "$f"
  fi
}

team_board_col() { # <name> → 列号（找不到时给默认）
  local name="$1" cols
  cols="$(team_board_cols)"
  if [ -n "$cols" ]; then
    local id task agent branch deps status
    read -r id task agent branch deps status <<< "$cols"
    case "$name" in
      id) printf '%s\n' "$id"; return 0 ;;
      task) printf '%s\n' "$task"; return 0 ;;
      agent) [ "$agent" -gt 0 ] && { printf '%s\n' "$agent"; return 0; }; printf '4\n'; return 0 ;;
      branch) [ "$branch" -gt 0 ] && { printf '%s\n' "$branch"; return 0; }; printf '5\n'; return 0 ;;
      deps) [ "$deps" -gt 0 ] && { printf '%s\n' "$deps"; return 0; }; printf '6\n'; return 0 ;;
      status) printf '%s\n' "$status"; return 0 ;;
    esac
  fi
  case "$name" in
    id) printf '2\n' ;; task) printf '3\n' ;; agent) printf '4\n' ;;
    branch) printf '5\n' ;; deps) printf '6\n' ;; status) printf '7\n' ;;
  esac
}

team_board_field() { # <row-line> <name> [column] → trimmed value
  local line="$1" name="$2" col
  col="${3:-$(team_board_col "$name")}"
  printf '%s\n' "$line" | awk -v c="$col" 'BEGIN{FS="|"} { v=$(c); gsub(/^[ \t]+|[ \t]+$/,"",v); print v }'
}

# 表头与期望列不一致时给出提醒（board ls / digest 用）
team_board_layout_warning() {
  local f="$TEAM_DOCS_ABS/BOARD.md"
  [ -f "$f" ] || return 1
  local cols; cols="$(team_board_cols)"
  [ -n "$cols" ] || { printf 'BOARD.md 找不到带 ID/任务/状态 的表头行：列解析会退回默认位置\n'; return 0; }
  local id task agent branch deps status
  read -r id task agent branch deps status <<< "$cols"
  if [ "$id" != "2" ] || [ "$task" != "3" ] || [ "$status" != "7" ]; then
    printf 'BOARD.md 是非标准列布局（ID=%s 任务=%s 状态=%s）：按表头名解析，能容忍额外列\n' "$id" "$task" "$status"
  fi
  return 0
}

team_board_row_direct() { # <id> → 整行（列位置由表头决定）（直读实现）
  local f="$TEAM_DOCS_ABS/BOARD.md" col
  [ -f "$f" ] || return 1
  col="$(team_board_col id)"
  awk -v id="$1" -v c="$col" 'BEGIN{FS="|"}
    /^\|/ { v=$(c); gsub(/^[[:space:]]+|[[:space:]]+$/,"",v); if (v==id) { print; exit } }' "$f"
}

team_board_row() { # <id> → 整行（列位置由表头决定）
  # M50：纪元内缓存。原语义：文件不在 → rc 1；文件在 → rc 0（查无此行也是 rc 0、无输出）。
  # 文件在但读不了（27-b 降级夹具）：落回直读，把旧实现的成功/失败原样上交。
  if team_scan_cache_on; then
    _team_board_cache_load
    if [ "$_TEAM_BOARD_BROKEN" != "1" ]; then
      [ "$_TEAM_BOARD_EXISTS" = "1" ] || return 1
      [ -n "${_TEAM_BOARD_ROW[$1]:-}" ] && printf '%s\n' "${_TEAM_BOARD_ROW[$1]}"
      return 0
    fi
  fi
  team_board_row_direct "$1"
}

# M9.4：某个任务在看板上的状态（BOARD 里没有这一行 → 空）。调用方用它判断「看板已经裁决过了吗」：
# done/closed 的行不能同时又「等 PM 复验」——清单不得反过来质疑看板的决定。
team_board_status() { # <id> → todo|wip|review|done|blocked|dropped|closed|…（没有这一行 → 空）
  team__board_status "$1"; printf '%s\n' "$_R"
}

team__board_status() { # <id> → _R = 状态列（M50 进程内变体）
  # M50：纪元内缓存（状态列在加载时已按表头解析好）；坏源落回直读（27-b）
  if team_scan_cache_on; then
    _team_board_cache_load
    if [ "$_TEAM_BOARD_BROKEN" != "1" ]; then
      _R=""
      if [ "$_TEAM_BOARD_EXISTS" = "1" ] && [ -n "${_TEAM_BOARD_ROW[$1]:-}" ]; then
        _R="${_TEAM_BOARD_STATUS[$1]:-}"
      fi
      return 0
    fi
  fi
  local row
  row="$(team_board_row_direct "$1" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  if [ -n "$row" ]; then _R="$(team_board_field "$row" status)"; else _R=""; fi
  return 0
}

# ---------------------------------------------------------------- pi 可执行文件（窗口 PATH 就绪竞态，外部项目实测）
# dispatch/resume 在窗口 shell 加载完 PATH 前就 exec pi → "pi: command not found"。
# 对策：解析成绝对路径写进窗口命令 + 派单前先校验存在。
# 注：team_pi_bin_path 定义在本节末尾（agent adapter 的兜底分支会调用它）。
# JSON 字符串转义（paths --json 要让机器读得懂）
team_json_escape() {
  local v="$1"
  v="${v//\\/\\\\}"
  v="${v//\"/\\\"}"
  printf '%s\n' "$v"
}

# ---------------------------------------------------------------- agent adapter（任意 TUI agent）
# 契约：teamsmith 负责「在 tmux 窗口里 cd 到 worktree、等二进制就绪、把提示词交给 agent CLI」，
# 而「agent CLI 怎么调用」由 TEAM_AGENT_CMD 模板描述；为空时走内置 Pi 命令（与历史逐字节一致）。
# 占位符清单是**唯一真相**：错误信息、校验、文档与 smoke 自测都从这几个函数取，不各写一份。
team_agent_placeholders() { # <launch|notify|pm> → 每行一个支持的占位符
  case "${1:-launch}" in
    launch) printf '%s\n' '{cwd}' '{session_id}' '{model}' '{provider}' '{prompt_file}' '{prompt}' '{skill_dir}' '{notify_ext}' '{bg_ext}' '{extra_args}' ;;
    notify) printf '%s\n' '{summary}' '{summary_file}' '{agent}' '{cwd}' '{session_id}' '{model}' '{provider}' '{skill_dir}' ;;
    # M8.1 PM adapter：与 launch 同一套（PM 没有 notify 扩展 → 没有 {notify_ext}），多一个 PM 专有的
    # {resume_args}（延续上一会话的参数：TEAM_PM_RESUME_ARGS）。worker 模板里写 {resume_args} 照样报未知。
    # M27：{bg_ext} 两侧都有 —— PM 也要团队后台车道（长门禁），与 worker 用同一个扩展。
    pm)     printf '%s\n' '{cwd}' '{session_id}' '{model}' '{provider}' '{prompt_file}' '{prompt}' '{skill_dir}' '{bg_ext}' '{extra_args}' '{resume_args}' ;;
    *) team_die "team_agent_placeholders: 未知 kind ${1:-}（launch|notify|pm）" ;;
  esac
}

team_trim() { # 去掉首尾空白（含换行）
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s\n' "$s"
}

team_one_line() { # <文本> → 单行（收件箱是一行一条）；不做任何 shell 解释，其余字节原样
  local s="$1"
  s="$(printf '%s' "$s" | tr -d '\r' | tr '\n' ' ')"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s\n' "$s"
}

# 模板里所有「看起来想当占位符」的 token（含畸形形态：{ cwd } / {cwd } / {{cwd}} / {cwd'}'）。
# 规则：从 { 起找到第一个 }，中间去掉首尾空白/花括号/引号后形如标识符 → 是占位符候选；
# 跳过 ${VAR}（前面是 $，那是 shell 变量展开，不是我们的占位符）。
# 用 awk 逐字符扫，是为了 catch 那些「既不展开也不报错、原样进命令行」的 typo（F4）。
team_agent_token_candidates() { # <模板> → 每行一个候选（原样，含花括号）
  printf '%s' "$1" | awk '
    { s = s $0 "\n" }
    END {
      q = sprintf("%c", 39); d = sprintf("%c", 34)
      n = length(s); i = 1
      while (i <= n) {
        if (substr(s, i, 1) == "{" && (i == 1 || substr(s, i-1, 1) != "$")) {
          rest = substr(s, i+1); j = index(rest, "}")
          if (j > 0) {
            mid = substr(rest, 1, j-1)
            if (mid ~ /^[A-Za-z_][A-Za-z0-9_]*$/) {
              print "{" mid "}"          # 正常形态：就是它，别再吞后面的引号/括号
              i = i + 1 + j
              continue
            }
            t = mid
            gsub("^[[:space:]{}]+", "", t)
            gsub("[[:space:]{}]+", "", t)
            gsub("^[" q "]+", "", t); gsub("[" q "]+$", "", t)
            if (t ~ /^[A-Za-z_][A-Za-z0-9_]*$/) {
              # 畸形写法：把紧跟其后的多余 } 与引号一起算进来，报错里原样回显他敲的东西
              ext = 0
              while (1) {
                c = substr(rest, j+1+ext, 1)
                if (c == "}" || c == q || c == d) ext++
                else break
              }
              print "{" mid substr(rest, j, 1+ext)
              i = i + 1 + j + ext
              continue
            }
            i = i + 1 + j
            continue
          }
        }
        i++
      }
    }'
}

# 不是「原样写成 {name} 且在支持集里」的候选 → 全都是错的（含只差空格/双花括号的近似写法）。
team_agent_bogus_tokens() { # <kind> <模板> → 每行一个不合法 token
  local kind="$1" tpl="$2" tok known=""
  known="$(team_agent_placeholders "$kind" | tr '\n' ' ')"
  while IFS= read -r tok; do
    [ -n "$tok" ] || continue
    case " $known" in *" $tok "*) ;; *) printf '%s\n' "$tok" ;; esac
  done < <(team_agent_token_candidates "$tpl" | sort -u)
}

team_agent_bogus_hint() { # 畸形 token 的补充说明（只差空格/花括号/引号的写法最容易被写出来）
  local tok
  for tok in $1; do
    case "$tok" in
      "{"*)
        case "$tok" in
          *" "*|*'{'*"{"*|*\'*) printf '（注意：占位符必须原样写成 {name}，不能加空格、双花括号或引号）' ;;
        esac ;;
    esac
  done
}

team_agent_kind_var() { # <launch|notify|pm> → 对应的配置键名（错误信息用）
  case "$1" in
    notify) printf '%s\n' 'TEAM_AGENT_NOTIFY_CMD' ;;
    pm)     printf '%s\n' 'TEAM_PM_CMD' ;;
    *)      printf '%s\n' 'TEAM_AGENT_CMD' ;;
  esac
}

team_agent_adapter_label() { # → "built-in (Pi)" | "custom: <cmd>"
  if [ -n "${TEAM_AGENT_CMD:-}" ]; then printf 'custom: %s\n' "$TEAM_AGENT_CMD"
  else printf 'built-in (Pi)\n'; fi
}

team_agent_check_launch() { # 派单前校验 TEAM_AGENT_CMD：畸形/未知占位符、纯空白、多行 → 直接 die
  local cmd="${TEAM_AGENT_CMD-}" bad
  [ -n "$cmd" ] || return 0                       # 未配置 → 内置 Pi
  [ -n "$(team_trim "$cmd")" ] || \
    team_die "TEAM_AGENT_CMD 只有空白（配了等于没配）：找不到 agent 可执行文件；要么留空走内置 Pi，要么写一条真正的命令"
  case "$cmd" in
    *$'\n'*) team_die "TEAM_AGENT_CMD 含换行：adapter 模板必须是**一条**命令行（第二行会被窗口 shell 当新命令执行）" ;;
  esac
  bad="$(team_agent_bogus_tokens launch "$cmd")"
  if [ -n "$bad" ]; then
    team_die "TEAM_AGENT_CMD 里有未知占位符（含空格/双花括号/引号等畸形写法）：$(printf '%s' "$bad" | tr '\n' ' ')（支持：$(team_agent_support_list launch)）$(team_agent_bogus_hint "$bad")"
  fi
  return 0
}

team_agent_prompt_file() { # <agent> <ID> → 本次派单的提示词文件（{prompt_file} 与排障用）
  printf '%s\n' "$TEAM_STATE_DIR/prompt-$1-$2.md"
}

team_agent_summary_file() { # <agent> <ID> → worker 写「回合结束摘要」的文件（{summary_file} / {summary}）
  printf '%s\n' "$TEAM_STATE_DIR/summary-$1-$2.md"
}

team_agent_support_list() { # <kind> → 支持的占位符，空格分隔（错误信息用，无尾随空格）
  local s; s="$(team_agent_placeholders "$1" | tr '\n' ' ')"
  printf '%s\n' "${s% }"
}

team_agent_cli_name() { # → 给人看的 CLI 名（roster/say 的存活文案；默认仍是 pi）
  local bin
  if [ -n "$(team_trim "${TEAM_AGENT_CMD:-}${TEAM_AGENT_BIN:-}")" ]; then bin="$(team_agent_bin_path)"; basename "$bin"
  else printf 'pi'; fi
}

team_agent_unknown_placeholders() { # <kind> <模板> → 每行一个不合法占位符（空 = 全认识）
  team_agent_bogus_tokens "$1" "$2"
}

# {summary} 的安全替换文本：永远展开成「一个词」的文件读取（$(cat '<path>')），
# 所以 worker 的摘要**不可能**被当 shell 代码执行；按模板里占位符两侧的引号选形态：
#   "{summary}" → $(cat '…')      （外层双引号由模板保留）
#   '{summary}' → '"$(cat '…')'"  （闭合单引号、双引号内取值、再开单引号）
#   其余        → "$(cat '…')"    （自己带一对双引号）
team_agent_summary_ref() { # <前一个字符> <后一个字符> <summary 文件> [<摘要文本>]
  local prev="$1" next="$2" f="$3" text="${4-}" val
  # 调用方直接给了摘要文本（老签名/工具）→ 强引用成「一个词」：能单引号就单引号（可读、字节原样），
  # 含单引号/换行时退回 %q；两条路都不会让文本被 shell 解释。
  # 渲染给 worker 的提示词（没给文本）→ 读摘要文件的引用：$(cat '<path>')
  if [ -n "$text" ]; then
    case "$text" in
      *"'"*|*$'\n'*) val="$(printf '%q' "$text")" ;;
      *)              val="'${text}'" ;;
    esac
  else val="$(printf '$(cat %q)' "$f")"; fi
  if [ "$prev" = '"' ] && [ "$next" = '"' ]; then printf '%s\n' "$val"
  elif [ "$prev" = "'" ] && [ "$next" = "'" ]; then printf "'%s'\n" "\"$val\""
  else printf '"%s"\n' "$val"; fi
}

# 展开模板：值统一 %q 转义（命令一定是「可直接交给 shell 的单行」）。
# 例外：{prompt} → "$0"（窗口 harness 以 argv[0] 传提示词，避免超长命令行）；
#       {extra_args} → 原样插入（引号由模板作者负责）；
#       {summary} → 文件读取引用（见 team_agent_summary_ref，摘要永远是数据）。
# **单趟从左到右扫描**：插入的值不会再被当模板扫一遍（{extra_args} 里写 {cwd} 也不会二次展开）。
team_agent_expand() { # <kind> <模板> <agent> <session_id> <worktree> <prompt_file> [<summary_file>] [<summary_text>] [<model>]
  local kind="$1" tpl="$2" agent="$3" sid="$4" wt="$5" prompt_file="$6" sfile="${7-}" stext="${8-}" model_arg="${9-}"
  local bad tok val model provider out="" head prev next
  bad="$(team_agent_bogus_tokens "$kind" "$tpl")"
  if [ -n "$bad" ]; then
    team_die "$(team_agent_kind_var "$kind") 里有未知占位符（含空格/双花括号/引号等畸形写法）：$(printf '%s' "$bad" | tr '\n' ' ')（支持：$(team_agent_support_list "$kind")）$(team_agent_bogus_hint "$bad")"
  fi
  # M4.3：{model}/{provider} 用**本次派单选的**模型（dispatch 传入），不再回读 state ——
  # 旧行为靠 state，而 state 是在启动之后才写的，所以 `--model` 在“第一次派单/换模型”时
  # 会被静默忽略：派单印着 sub2api，实际拉起来的是默认模型（team_agent_launch_cmd 同理）。
  model="$model_arg"
  # M14：缺省回读配置（与 dispatch 同一解析来源）；名册 state 不参与（它只是展示记录）。
  [ -n "$model" ] || model="$(team_agent_model "$agent")"
  provider="${model%%/*}"
  while [ -n "$tpl" ]; do
    case "$tpl" in
      *'{'*) ;;
      *) out="$out$tpl"; break ;;
    esac
    head="${tpl%%\{*}"                 # 第一个 { 之前
    out="$out$head"
    tpl="${tpl#"$head"}"
    tok="${tpl%%\}*}"; tok="${tok}}"  # 从 { 到第一个 }（含）
    tpl="${tpl#"${tok%\}}"}"; tpl="${tpl#\}}"
    case "$tok" in
      '{cwd}')         val="$(printf '%q' "$wt")" ;;
      '{session_id}')  val="$(printf '%q' "$sid")" ;;
      '{model}')       val="$(printf '%q' "${model#*/}")" ;;
      '{provider}')    val="$(printf '%q' "$provider")" ;;
      '{prompt_file}') val="$(printf '%q' "$prompt_file")" ;;
      '{prompt}')      val='"$0"' ;;
      '{skill_dir}')   val="$(printf '%q' "$TEAM_SKILL_DIR")" ;;
      '{notify_ext}')  val="$(printf '%q' "$TEAM_SKILL_DIR/extension/team-notify.ts")" ;;
      '{bg_ext}')      val="$(printf '%q' "$TEAM_SKILL_DIR/extension/team-bg.ts")" ;;
      '{extra_args}')
        # PM 的「额外参数」是 PM 自己的键（TEAM_PM_EXTRA_PI_ARGS）；worker 那边是 TEAM_EXTRA_PI_ARGS。
        if [ "$kind" = "pm" ]; then val="${TEAM_PM_EXTRA_PI_ARGS:-}"; else val="${TEAM_EXTRA_PI_ARGS:-}"; fi ;;
      '{resume_args}')  # 仅 PM 模板支持（见 team_agent_placeholders）
        # P36（A）：PM 的 --fresh-pm 也覆盖模板路径 —— 这一次启动 {resume_args} 渲染为空（不续跑）。
        # {session_id} 是身份、不是续跑开关：续跑参数按 references/agent-adapters.md 走 {resume_args}。
        if [ "$kind" = "pm" ] && team_pm_fresh_launch; then val=""; else val="${TEAM_PM_RESUME_ARGS:-}"; fi ;;
      '{summary_file}') val="$(printf '%q' "$sfile")" ;;
      '{summary}')
        prev=""; next=""
        [ -n "$head" ] && prev="${head: -1}"
        [ -n "$tpl" ] && next="${tpl:0:1}"
        val="$(team_agent_summary_ref "$prev" "$next" "$sfile" "$stext")" ;;
      '{agent}')       val="$(printf '%q' "$agent")" ;;
      *) val="$tok" ;;                 # 不是占位符的花括号（JSON body、awk 程序…）原样保留
    esac
    out="$out$val"
  done
  printf '%s\n' "$out"
}

# 启动命令：空 TEAM_AGENT_CMD → 内置 Pi（默认路径，输出与历史逐字节一致）；否则展开模板。
# 提示词通过窗口 harness 的 argv[0]（shell 里的 "$0"）传入，模板里用 {prompt} 取。
team_agent_launch_cmd() { # <agent> <session_id> <worktree> <prompt_file> [model]
  local agent="$1" sid="$2" wt="$3" prompt_file="$4" model="${5:-}" pi_bin piargs expanded agent_bin first
  team_identity_extra_guard "${TEAM_EXTRA_PI_ARGS:-}" || return 1
  if [ -n "${TEAM_AGENT_CMD:-}" ]; then
    team_agent_check_launch && team_template_identity_guard launch "$TEAM_AGENT_CMD" "${TEAM_SELECTED_MODE:-fresh}" || return 1
    expanded="$(team_agent_expand launch "$TEAM_AGENT_CMD" "$agent" "$sid" "$wt" "$prompt_file" "" "" "$model")" || return 1
    # 裸名字 → 解析出的绝对路径（M8.2；与 PM 侧 M8.1 的 team_pm_launch_cmd 同一形状）。
    # 为什么需要：命令在窗口里由 `bash -lc` 执行，登录 bash 的 PATH（/etc/profile + ~/.bash_profile）
    # 常常没有用户交互式 rc 里加的目录 —— 模板首词写裸名字时窗口里就是 command not found，
    # 而派单预检（在调用者 PATH 里解析）却过了。实测：`bash -lc 'command -v codex'` 找不到，调用者找得到。
    # 为什么是替换首词而不是把 bin 目录前置进窗口 PATH：与 PM 侧同样的三条理由 ——
    # ① 启动的二进制 == 身份检查看的二进制；② 不遮蔽 node/npm 之类的同名 shim；
    # ③ 与内置 Pi 分支（命令里写绝对路径）同一形状。
    # 只在「要执行的二进制 == 身份检查看的二进制」时替换：TEAM_AGENT_BIN 显式指向**另一个**名字
    # （例如 TEAM_AGENT_BIN=bash 配一个脚本型 CLI）时，命令要不要改是模板作者的事，工具不去改。
    agent_bin="$(team_agent_bin_path)"
    case "$agent_bin" in
      /*)
        first="${expanded%%[[:space:]]*}"
        if [ -z "$(team_trim "${TEAM_AGENT_BIN:-}")" ] \
           || [ "$first" = "$agent_bin" ] \
           || [ "$(basename "$first")" = "$(basename "$agent_bin")" ]; then
          expanded="$(team_pm_subst_first_word "$expanded" "$(printf '%q' "$agent_bin")")"
        fi ;;
    esac
    printf '%s%s\n' "$(team_tmux_shim_exports)" "$expanded"
    return 0
  fi
  # M4.3：显式传入的模型优先；缺省回读配置（M14：不再回读 state —— state 是启动后才写的展示记录，
  # 第一次派单会拿到旧值；配置才是解析来源）
  [ -n "$model" ] || model="$(team_agent_model "$agent")"
  pi_bin="$(team_pi_bin_path)"
  piargs="$(team_pi_args "$model")" || return 1
  printf '%s%s %s--session-id %q "$0"' "$(team_tmux_shim_exports)" "$(printf '%q' "$pi_bin")" "$piargs" "$sid"
}

# 回合结束通知命令（worker 的摘要永远走文件通道：写进 <summary_file>，命令里不含 worker 文本）。
team_agent_notify_cmd() { # <agent> <session_id> <worktree> <summary_file> [<摘要文本（会被 %q 引用，工具/测试用）>]
  [ -n "${TEAM_AGENT_NOTIFY_CMD:-}" ] || return 0
  team_agent_expand notify "$TEAM_AGENT_NOTIFY_CMD" "$1" "$2" "$3" "" "$4" "${5-}"
}

# notify 模板「看起来可用吗」：有问题时每行一条原因打到 stdout（dispatch 只警告、不阻断派单 ——
# 这是 M3.0 的契约；提示词那边会用同一个判断把整段换成「写进报告」，见 F8）。
# 检查项：① 不是纯空白；② 单行；③ 无畸形/未知占位符；④ 首词能解析到（首词带 $/{/引号时跳过，那是命令替换不是可执行名）。
team_agent_notify_issues() {
  local tpl="${TEAM_AGENT_NOTIFY_CMD:-}" bad agent first
  [ -n "$tpl" ] || return 0
  if [ -z "$(team_trim "$tpl")" ]; then printf '只有空白\n'; return 0; fi
  if [ -z "$(team_trim "${TEAM_AGENT_CMD:-}")" ]; then
    printf 'TEAM_AGENT_CMD 为空（内置 Pi 用自己的通知扩展，提示词不会带这段）：要自定义通知就同时配 TEAM_AGENT_CMD\n'
  fi
  case "$tpl" in *$'\n'*) printf '是多行模板（notify 命令必须单行）\n' ;; esac
  bad="$(team_agent_bogus_tokens notify "$tpl")"
  [ -n "$bad" ] && printf '占位符不认识：%s（支持：%s）\n' "$(printf '%s' "$bad" | tr '\n' ' ')" "$(team_agent_support_list notify)"
  agent="${TEAM_AGENTS%% *}"; agent="${agent:-dev}"
  first="$(team_agent_cmd_first_word notify "$tpl" "$agent")"
  case "$first" in
    ''|*'$'*|*'{'*|*'"'*|*"'"*) ;;      # 命令替换/占位符开头 → 无法用 command -v 判，跳过
    *) command -v "$first" >/dev/null 2>&1 || printf '首词不可执行：%s\n' "$first" ;;
  esac
  return 0
}

# 兼容旧名（M3.0 的测试与文档提到过它）：返回非 0 表示「有问题」，原因打到 stdout。
team_agent_notify_check() {
  local issues; issues="$(team_agent_notify_issues)"
  [ -z "$issues" ] && return 0
  printf '%s\n' "$issues"
  return 1
}

# adapter 的可执行文件：TEAM_AGENT_BIN > TEAM_AGENT_CMD 首词 > TEAM_PI_BIN。
# 用于 dispatch 的「窗口 PATH 就绪」等位与存在性检查，以及 doctor 的解析结论。
# 首词必须是个**裸**可执行名（不带引号）：带引号的 "my agent" 无法在 shell 外解析成可执行文件，
# 这种模板要么把名字写裸，要么用 TEAM_AGENT_BIN 显式指定。
team_agent_cmd_first_word() { # <launch|notify> <模板> [<agent>]
  local kind="${1:-launch}" tpl="$2" agent="${3:-}" expanded sfile
  [ -n "$agent" ] || { agent="${TEAM_AGENTS%% *}"; agent="${agent:-dev}"; }
  sfile="$(team_agent_summary_file "$agent" sample)"
  case "$tpl" in
    *'{'*)
      # 不合法占位符交给 team_agent_check_launch / team_agent_expand 报错（这里不抢报，避免重复刷屏）
      if [ -n "$(team_agent_bogus_tokens "$kind" "$tpl")" ]; then expanded="$tpl"
      else expanded="$(team_agent_expand "$kind" "$tpl" "$agent" "${TEAM_SESSION:-teamsmith}-$agent" "$TEAM_MAIN_ROOT" "$(team_agent_prompt_file "$agent" sample)" "$sfile")"; fi ;;
    *)     expanded="$tpl" ;;
  esac
  printf '%s' "$expanded" | awk '{print $1}'
}

team_pi_bin_path() {
  local bin="${TEAM_PI_BIN:-pi}" p
  case "$bin" in /*) printf '%s\n' "$bin"; return 0 ;; esac
  p="$(command -v "$bin" | head -1)"
  if [ -n "$p" ]; then printf '%s\n' "$p"; else printf '%s\n' "$bin"; fi
}

team_agent_bin_path() { # → 绝对路径（在 PATH 里）或原样首词
  local bin p cmd
  cmd="$(team_trim "${TEAM_AGENT_CMD:-}")"
  bin="$(team_trim "${TEAM_AGENT_BIN:-}")"
  if [ -z "$bin" ] && [ -n "$cmd" ]; then bin="$(team_agent_cmd_first_word launch "$cmd")"; fi
  if [ -z "$bin" ]; then team_pi_bin_path; return 0; fi
  case "$bin" in /*) printf '%s\n' "$bin"; return 0 ;; esac
  p="$(command -v "$bin" | head -1)"
  if [ -n "$p" ]; then printf '%s\n' "$p"; else printf '%s\n' "$bin"; fi
}

# ---------------------------------------------------------------- 必需依赖（D10）：magic-context + OpenSpec
# 两者都不是可选项：缺 magic-context → PM 的长期记忆是空的（只能靠 /compact + 落盘）；
# 缺 OpenSpec → 项目没有「为什么改/改成什么」的规格层（teamsmith 不再长第二套 spec 体系）。
# 缺它们**不阻止**派单（worker 照样能干活），但 doctor 会判失败、dispatch 会告警，让 PM 看见。

# magic-context 的版本（检测不到 → 空）：只看 Pi 的 settings.json 里有没有这个包，
# 再去包自己的 package.json 取版本。**不读任何凭据文件。**
# 包的位置跟着 settings 文件走（默认 $HOME/.pi/agent/settings.json → $HOME/.pi/agent/npm/node_modules/…），
# 所以 TEAM_PI_SETTINGS_FILE 指向别处（测试/多用户）时也能一致地找到包。
team_magic_context_version() {
  local settings="${TEAM_PI_SETTINGS_FILE:-$HOME/.pi/agent/settings.json}" pkg
  [ -f "$settings" ] || return 0
  grep -q 'pi-magic-context' "$settings" || return 0
  pkg="$(dirname "$settings")/npm/node_modules/@cortexkit/pi-magic-context/package.json"
  sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$pkg" 2>/dev/null | head -1   # 留：本机可能没这项能力，按回退走
  # M26 实测踩到：包目录不存在时上面这条管道返回 sed 的退出码 2，而 CLI 是 set -euo pipefail ——
  # `mc_ver="$(team_magic_context_version)"` 会把整个 doctor 从表中间掐断（输出停在那行、rc=2）。
  # 这个函数的契约就是「检测不到 → 空」，补上 return 0 兑现它。
  return 0
}

# ---------------------------------------------------------------- 已装插件清单（M26 建、M29 改写：只告知，不推荐）
# 用户拍板（M29）：doctor/init 只**列出这个项目装了哪些插件**，永不推荐第三方功能包；推荐只限于 teamsmith
# 必需或自带的东西（magic-context 走它自己的依赖检查行；团队会话的后台任务由随 skill 分发的 team-bg 覆盖）。
# 这套探测**不装、不改、不读凭据、也不 spawn harness**：只读两份设置文件 —— 这正是 `pi list --approve`
# 打印的 "Project packages" / "User packages" 两个小节的数据来源。
# 为什么不 spawn：doctor 在巡检面板 health 块的等待路径上（panel/src/data.ts: ttl 600s / timeout 30s），
# TEAM_PI_BIN 指到一个不响应的东西时 spawn 会白等满超时 —— M26 实测过一次（面板首帧被推到 5s 之后，
# 连累既有断言「pulse logs 有画面」变红）。
team_plugin_settings_files() { # → 每行「设置文件<TAB>级别」；项目级在前（同名包去重时项目级胜出）
  printf '%s\t%s\n' "$TEAM_MAIN_ROOT/.pi/settings.json" "项目级"
  printf '%s\t%s\n' "${TEAM_PI_SETTINGS_FILE:-$HOME/.pi/agent/settings.json}" "用户级"
}

team_plugin_list() { # → 每行「包名<TAB>级别」；空 = 这个项目没装插件
  local f lvl
  while IFS=$'\t' read -r f lvl; do
    [ -f "$f" ] || continue
    # settings.json 的 packages 数组：先压平成一行，再取方括号里的条目（不引入 jq / python）
    # 留：文件刚判过 -f，读失败=空（不让 set -e 掐断 doctor）
    printf '%s' "$(tr -d '\n' < "$f" || true)" \
      | sed -n 's/.*"packages"[[:space:]]*:[[:space:]]*\[\([^]]*\)\].*/\1/p' \
      | tr ',' '\n' | sed -n 's/^[[:space:]]*"\([^"]*\)".*/\1/p' \
      | while IFS= read -r p || [ -n "$p" ]; do   # `|| [ -n "$p" ]`：最后一行没有结尾换行时 read 会返回非 0
          [ -n "$p" ] || continue
          printf '%s\t%s\n' "$p" "$lvl"
        done
  done < <(team_plugin_settings_files) | awk -F'\t' 'NF && !seen[$1]++'
  return 0
}

# OpenSpec CLI：绝对路径优先，否则在 PATH 里解析（与 TEAM_PI_BIN 同一套路）
team_openspec_bin_path() {
  local bin="${TEAM_OPENSPEC_BIN:-openspec}" p
  case "$bin" in /*) printf '%s\n' "$bin"; return 0 ;; esac
  p="$(command -v "$bin" | head -1)"
  if [ -n "$p" ]; then printf '%s\n' "$p"; else printf '%s\n' "$bin"; fi
}

# 项目里的 spec 根目录（TEAM_SPEC_DIR 相对路径按主工作树解析）
team_spec_dir_abs() {
  case "${TEAM_SPEC_DIR:-openspec}" in
    /*) printf '%s\n' "$TEAM_SPEC_DIR" ;;
    *)  printf '%s\n' "$TEAM_MAIN_ROOT/${TEAM_SPEC_DIR:-openspec}" ;;
  esac
}

# 必需依赖的体检：每行一个「问题 + 修复/降级说明」（空 = 都齐）。
# dispatch 用它告警、bootstrap 用它打修复命令，doctor 用上面的小函数逐项报三态。
team_required_dep_issues() {
  local bin
  if [ "$TEAM_REQUIRE_MAGIC_CONTEXT" = "1" ]; then
    [ -n "$(team_magic_context_version)" ] || \
      printf '项目要求 Magic Context，未检测到。安装：pi install npm:@cortexkit/pi-magic-context；指定设置文件：TEAM_PI_SETTINGS_FILE；仅本次跳过要求：TEAM_REQUIRE_MAGIC_CONTEXT=0\n'
  fi
  if [ "${TEAM_REQUIRE_OPENSPEC:-1}" = "1" ]; then
    bin="$(team_openspec_bin_path)"
    command -v "$bin" >/dev/null 2>&1 || \
      printf 'OpenSpec CLI 找不到（%s）：装上它并确保在 PATH 里，或设 TEAM_OPENSPEC_BIN 指向绝对路径（临时可 TEAM_REQUIRE_OPENSPEC=0 降级）\n' "$bin"
    [ -d "$(team_spec_dir_abs)" ] || \
      printf 'spec 目录不存在（%s）：在项目里跑 openspec init --tools none\n' "$TEAM_SPEC_DIR"
  fi
  return 0
}

# ---------------------------------------------------------------- 投递守卫 + 延后队列
# 单独一个文件、单独一份契约（references/troubleshooting.md §3 / 规格 delivery-guard）：
# outbox.sh 里的函数是**唯一**允许往 TUI 输入框打字的实现，见该文件头部注释。
_team_lib_dir="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/outbox.sh
[ -f "$_team_lib_dir/outbox.sh" ] && . "$_team_lib_dir/outbox.sh"
unset _team_lib_dir

# 把值转成可以安全放进 config.sh 双引号里的形式（$ ` \ " 在 source 时会被当代码解析）
team_escape_dq() {
  local v="$1"
  v="${v//\\/\\\\}"
  v="${v//\"/\\\"}"
  v="${v//\$/\\$}"
  v="${v//\`/\\\`}"
  printf '%s\n' "$v"
}
