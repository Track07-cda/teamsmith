#!/usr/bin/env bash
# tmp-hygiene.sh — 调用项目临时目录的唯一运行入口。
#
#   bash skills/teamsmith/tests/tmp-hygiene.sh [--root DIR] [--config FILE] --status
#   bash skills/teamsmith/tests/tmp-hygiene.sh [--root DIR] [--config FILE] --sweep [--dry-run] [--age N]
#
# 维护 lint/docs/self-test 与显式整机 tmux 动作在同版本源码的 tmp-hygiene-checks.sh；
# 普通安装没有该助手，相关请求在任何目录删除、socket unlink 或信号之前拒绝。
#
# 口径（design.md §D4–D6、specs/verification 的 3 条要求；P122 起）：
#   - 只认 owned 家族：直接位于 ${TMPDIR:-/tmp} 下、名字以 `teamsmith-` 或 `review-` 开头的**目录**；
#     点开头的一律不是候选（`--status` 照列，永远不删）；家族里的**文件**（lock / probe / queue 残留）
#     也只列不删。
#   - **归属要有正证**：`review-<ID>` 只认精确 Git 关联；`teamsmith-*` 必须有 run 标记、精确
#     path/run 台账条目及相同的调用项目仓库身份。名字、同 ID 记录、目录形状与「没有别家证据」
#     都不能授权删除。别家（foreign）与归属未证（unproven）都逐条点名、保持原样，且不妨碍另一个
#     已证合格目录回收。
#   - 删除前先**证明无占用**：扫活进程的 cwd / fd / exe 是否落在根里（Linux /proc；lsof 作为交叉核对）。
#     没有可用机制 → exit 3，一个都不删。占用中的根无论多老都跳过。
#   - **一处拒绝不再全停**（P122）：安全前提不成立 / 归属不明的候选**跳过并点名**（路径 + 原因），
#     其余候选照常回收。`--sweep` 退出码：0 = 候选按规则处理（有跳过也逐条列出）；3 = 全部候选都被
#     挡下、一个都没做。`review-<ID>` 回收前打印主工作树配置记录目录下的 `reviews/<ID>.md` 及提交状态；记录缺失 /
#     未提交 / 有未提交改动 → 该候选跳过（逐条点名），不影响其余候选。已注册的 worktree 绝不 `rm -rf`，只打印
#     `git -C <main> worktree remove --force <path>`（目录已不在的注册打印 `worktree prune`）。
#   - `--dry-run` 打印同一份清单但什么都不删。
#   - tmux 侧残留（P122 / D57 缺口 A）：`--status` 报**孤儿私有 server**（socket 目录/socket 已消失）
#     与**陈旧 socket**（非 default、`ss -xl` 无监听、年龄下限）的计数；`--sweep` 默认只报不动。
#     显式整机动作只从同版本源码的 tmp-hygiene-checks.sh 发起；default 永不触碰。
#   - 台账里还活着的根（门禁的泄漏断言用）由 tests/lib/tmp-root.sh 写；本脚本不碰它。
#   - **已删除但仍被持有**的文件（P313）：`--status` 报合计字节 + 持有进程数（只报总量，别家的 pid 不
#     点名），并把「可归属本项目」（删除目标的路径带本项目 ns）里**父进程已不在**的那部分单独报出来。
#     `--sweep` 只对**可归属 + 父进程已不在**的持有者给出「建议结束」的计划 —— 父链还在的持有者是某个
#     正在跑的夹具在用，建议结束它等于建议打断别人的运行（2026-10-18 交付时现场就有一个：ppid=1、
#     已跑 50 分钟、持着 2 个已删 fd）；仍要求显式 pid —— 本脚本绝不发信号。
#     现场：78 个孤儿心跳进程持有 11.98 GB 已删除文件。
#   - **命名空间与锁对**（P287）：活运行**为自己**直接落在临时根上的东西，要么点开头（台账 / pid /
#     诊断），要么带本项目的 ns（`<slug>-<hash8>`）；根是 `teamsmith-<kind>-<ns>.XXXXXX`。`--sweep` 的
#     候选谓词不动（根仍是家族目录 + 台账归因），`--status` 多一列 ns，并把**锁对**按角色报出来
#     （发布路径 = 兼容声明 / 伴生锁 = 运行互斥 / `<companion>.runs/` = 运行注册）。维护 lint 的规则
#     在同版本源码的 tmp-hygiene-checks.sh，不属于普通安装的运行入口。
#
# 运行配置：TEAM_TMP_SWEEP_AGE 默认 30（分钟），--age 覆盖。
# 维护自检的故障注回只作用于 tmp-hygiene-checks.sh 生成的私有源码副本；本运行文件没有自检开关。
set -uo pipefail

SELF_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(cd -P "$SELF_DIR/.." && pwd)"

# 与 scripts/team 相同的全局选择：先选调用工作树和配置，再解析任何临时目录。
HY_ORIGINAL_ARGS=("$@")
HY_INVOCATION_PWD="$PWD"
HY_CALL_ROOT="" HY_CALL_CONFIG=""
HY_ROOT_SET=0 HY_CONFIG_SET=0
HY_ARGS=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --root) [ "$#" -ge 2 ] || { printf 'tmp-hygiene: --root 需要目录\n' >&2; exit 2; }; HY_CALL_ROOT="$2"; HY_ROOT_SET=1; shift 2 ;;
    --root=*) HY_CALL_ROOT="${1#*=}"; HY_ROOT_SET=1; shift ;;
    --config) [ "$#" -ge 2 ] || { printf 'tmp-hygiene: --config 需要文件\n' >&2; exit 2; }; HY_CALL_CONFIG="$2"; HY_CONFIG_SET=1; shift 2 ;;
    --config=*) HY_CALL_CONFIG="${1#*=}"; HY_CONFIG_SET=1; shift ;;
    --) shift; break ;;
    *) break ;;
  esac
done
if [ "$#" -gt 0 ]; then HY_ARGS=("$@"); fi
set -- "${HY_ARGS[@]}"
if [ "$HY_ROOT_SET" = "1" ] && [ -z "$HY_CALL_ROOT" ]; then printf 'tmp-hygiene: --root 不许为空\n' >&2; exit 2; fi
if [ "$HY_CONFIG_SET" = "1" ] && [ -z "$HY_CALL_CONFIG" ]; then printf 'tmp-hygiene: --config 不许为空\n' >&2; exit 2; fi

# 全局选项只能位于动词前；后置不得静默忽略后按当前目录清理。
for HY_ARG in "$@"; do
  case "$HY_ARG" in
    --root|--root=*|--config|--config=*)
      printf 'tmp-hygiene: --root/--config 必须放在动词之前：%s\n' "$HY_ARG" >&2
      exit 2 ;;
  esac
done

# 源码维护转交发生在加载项目配置之前，原始 --root/--config 一并保留。
if [ "${TMP_HYGIENE_LIBRARY_ONLY:-0}" != "1" ] && [ -f "$SELF_DIR/tmp-hygiene-checks.sh" ]; then
  case "${1:-}" in
    --lint|--docs-check|--self-test)
      exec bash "$SELF_DIR/tmp-hygiene-checks.sh" "${HY_ORIGINAL_ARGS[@]}" ;;
    --sweep)
      HY_TMUX=0
      for HY_ARG in "$@"; do [ "$HY_ARG" = "--tmux-sockets" ] && HY_TMUX=1; done
      [ "$HY_TMUX" = "0" ] || exec bash "$SELF_DIR/tmp-hygiene-checks.sh" "${HY_ORIGINAL_ARGS[@]}" ;;
  esac
fi

# P287：ns（项目命名空间）与伴生锁路径的**唯一实现**在 scripts/lib/ 下那两处 —— 本脚本只调它们。
if ! declare -F team_tmp_root >/dev/null 2>&1 && [ -f "$SKILL_DIR/scripts/lib/common.sh" ]; then
  # shellcheck source=../scripts/lib/common.sh
  . "$SKILL_DIR/scripts/lib/common.sh"
fi

# 命令行优先；否则保留环境里的显式配置。相对路径按发起调用的目录，而非 --root 目标目录解析。
if [ -z "$HY_CALL_CONFIG" ] && [ -n "${TEAM_CONFIG_FILE:-}" ]; then HY_CALL_CONFIG="$TEAM_CONFIG_FILE"; fi
case "$HY_CALL_CONFIG" in
  '') ;;
  /*) ;;
  *) HY_CALL_CONFIG="$HY_INVOCATION_PWD/$HY_CALL_CONFIG" ;;
esac
if [ -n "$HY_CALL_ROOT" ]; then
  [ -d "$HY_CALL_ROOT" ] || { printf 'tmp-hygiene: 调用工作树不存在：%s\n' "$HY_CALL_ROOT" >&2; exit 3; }
  cd -P -- "$HY_CALL_ROOT" || { printf 'tmp-hygiene: 无法进入调用工作树：%s\n' "$HY_CALL_ROOT" >&2; exit 3; }
fi
unset GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR
team_identity_resolve || { printf 'tmp-hygiene: 无法从调用目录确定项目；请传 --root <工作树>。\n' >&2; exit 3; }
if [ -n "$HY_CALL_CONFIG" ]; then
  if [ ! -f "$HY_CALL_CONFIG" ] || [ ! -r "$HY_CALL_CONFIG" ]; then
    printf 'tmp-hygiene: 显式配置不存在或不可读：%s\n' "$HY_CALL_CONFIG" >&2
    exit 3
  fi
  TEAM_CONFIG_FILE="$HY_CALL_CONFIG"
fi
# 同一 shell 局部开 -e 裸调 team_load_config（不在 || 左侧）：source 中途导入失败立即停，与原输出/退出码 3 一致；
# 成功恢复原 -e 选项与原（无）EXIT trap，不做任何变量序列化或中间文件搬运。
hy_had_e=0; case $- in *e*) hy_had_e=1 ;; esac
trap 'rc=$?; if [ "$rc" -ne 0 ]; then printf "tmp-hygiene: 项目配置加载失败；不会改用安装目录或默认配置。\n" >&2; exit 3; fi' EXIT
set -e
team_load_config
trap - EXIT
if [ "$hy_had_e" = "0" ]; then set +e; fi
if [ "${_TEAM_CONFIG_SOURCE_RC:-0}" != "0" ]; then
  printf 'tmp-hygiene: 配置执行失败（rc=%s）：%s\n' "$_TEAM_CONFIG_SOURCE_RC" "${TEAM_CONFIG:-<未知>}" >&2
  exit 3
fi
MAIN_ROOT="$TEAM_MAIN_ROOT"
REPO="$MAIN_ROOT"
DOCS_ABS="${TEAM_DOCS_ABS:-}"
[ -n "$DOCS_ABS" ] || { printf 'tmp-hygiene: 配置没有给出主工作树记录目录 TEAM_DOCS_ABS。\n' >&2; exit 3; }

# P309：基准 = 产品的**唯一**解析器（TMPDIR → TEAM_TMP_ROOT → 磁盘默认 /var/tmp/teamsmith-<ns>）。
# 项目身份与配置已经确定；安装目录不参与默认根命名空间。
BASE="$(team_tmp_root)" || { printf '✗ 临时根解析失败（--status 需要可用的解析器）\n' >&2; exit 3; }
BASE_SRC="$(team_tmp_root_source 2>/dev/null || printf 'default')"
# BASE 归一化成绝对路径（worktree 列表、/proc 链接都是绝对路径；相对 TMPDIR 会让比对全错）
BASE_ABS="$(cd -P "$BASE" 2>/dev/null && pwd -P || printf '%s' "$BASE")"
[ -n "$BASE_ABS" ] && BASE="$BASE_ABS"
FAMILY_RE='^(teamsmith-|review-)'
_hy_base_note() { # 一行「它是怎么解析出来的」（含 TMPDIR 盖过项目钉的值时的分歧）
  team_tmp_root_note 2>/dev/null || printf 'source=%s' "$BASE_SRC"
}
if [ -z "${GATE_LOCK_LIB:-}" ] && [ -f "$SKILL_DIR/scripts/lib/gate-lock.sh" ]; then
  # shellcheck source=../scripts/lib/gate-lock.sh
  . "$SKILL_DIR/scripts/lib/gate-lock.sh"
fi
_hy_ns() { team_project_ns 2>/dev/null || printf 'nosig-00000000'; }
_hy_companion() { # <发布路径> → 伴生锁（机器锁）路径；库不在时按公式退一步
  if declare -F gate_lock_companion_path >/dev/null 2>&1; then
    gate_lock_companion_path "$1"
  else
    printf '%s/.%s.machine\n' "$(dirname "$1")" "$(basename "$1")"
  fi
}

_usage() {
  cat <<'EOF'
用法：bash tests/tmp-hygiene.sh [--root DIR] [--config FILE] <verb> [选项]
  --status                 只读清单（根 / 归属未证·别家 / 不是根 / 占用 / 余量 / 工具身份 /
                           已删除但仍被持有的文件）；永远 exit 0
  --sweep [--dry-run] [--age N]
                           只回收归属已证、陈旧且无占用的目录（默认 30 分钟 / TEAM_TMP_SWEEP_AGE）；
                           别家与归属未证的目录逐条点名、永不碰；默认不修改 tmux
  维护检查与显式 --tmux-sockets：从同版本源码运行 tests/tmp-hygiene-checks.sh
exit: 0 做了事（有跳过也照常回收其余；逐条列名） · 3 一个都没做（全被挡下 / 别家 / 不明）
EOF
}

# ---------------------------------------------------------------- 小工具
human_kb() { # <KB> → 人话
  local kb="${1:-0}"
  case "$kb" in ''|*[!0-9]*) kb=0 ;; esac
  if [ "$kb" -ge 1048576 ]; then awk -v k="$kb" 'BEGIN{printf "%.1f GB", k/1048576}'
  elif [ "$kb" -ge 1024 ]; then awk -v k="$kb" 'BEGIN{printf "%.1f MB", k/1024}'
  else printf '%s KB' "$kb"; fi
}
human_age() { # <分钟>
  local m="${1:-0}"
  if [ "$m" -ge 1440 ] 2>/dev/null; then printf '%s 天' "$((m / 1440))"
  elif [ "$m" -ge 60 ] 2>/dev/null; then printf '%s 小时' "$((m / 60))"
  else printf '%s 分钟' "$m"; fi
}
_dir_kb()   { du -sk "$1" 2>/dev/null | awk '{print $1}'; }
_dir_files() { find "$1" 2>/dev/null | wc -l | tr -d ' '; }
_newest_epoch() { # <path> → 最新 mtime（epoch 秒）
  find "$1" -printf '%T@\n' 2>/dev/null | sort -n | tail -1 | cut -d. -f1
}
_age_minutes() { # <path> → 距最新 mtime 多少分钟（读不到 → 空）
  local newest now
  newest="$(_newest_epoch "$1")"
  [ -n "$newest" ] || return 1
  now="$(date +%s)"
  printf '%s\n' "$(( (now - newest) / 60 ))"
}
_family_name() { case "${1:-}" in teamsmith-*|review-*) return 0 ;; *) return 1 ;; esac; }
_is_dir_root() { [ -d "$1" ] && [ ! -L "$1" ]; }
_marker_get() { # <root> <key>
  [ -f "$1/.teamsmith-tmp" ] || return 1
  sed -n "s/^$2=//p" "$1/.teamsmith-tmp" 2>/dev/null | head -1
}
_proc_stat_snapshot() { # <pid> → "<state>\t<线程数>\t<启动时刻>"；按位置取所需字段
  local pid="${1:-}" stat
  local -a f
  case "$pid" in ''|*[!0-9]*) return 1 ;; esac
  [ -r "/proc/$pid/stat" ] || return 1
  stat="$(< "/proc/$pid/stat")" || return 1
  [ -n "$stat" ] || return 1
  # 进程名可以带空格、右括号或换行；从最后一个 `) ` 之后取字段。
  # f[0]=state，f[17]=线程数，f[19]=启动时刻。
  stat="${stat##*\) }"
  IFS=' ' read -r -a f <<<"$stat" || return 1
  [ "${#f[@]}" -ge 20 ] || return 1
  case "${f[0]}" in ?) ;; *) return 1 ;; esac
  case "${f[17]}" in ''|*[!0-9]*) return 1 ;; esac
  case "${f[19]}" in ''|*[!0-9]*) return 1 ;; esac
  [ "${f[19]}" -gt 0 ] || return 1
  printf '%s\t%s\t%s\n' "${f[0]}" "${f[17]}" "${f[19]}"
}
_proc_start() { # <pid> → /proc/<pid>/stat 的 starttime
  local snap
  snap="$(_proc_stat_snapshot "${1:-}")" || return 1
  printf '%s\n' "${snap##*$'\t'}"
}
_proc_alive() { # <pid> [start]
  local pid="${1:-}" want="${2:-}" snap state threads st
  case "$pid" in ''|*[!0-9]*) return 1 ;; esac
  snap="$(_proc_stat_snapshot "$pid")" || return 1
  IFS=$'\t' read -r state threads st <<<"$snap" || return 1
  [ -n "$want" ] && [ "$want" != "unknown" ] && [ "$st" != "$want" ] && return 1
  [ "$state" = "Z" ] && return 1
  return 0
}
_proc_definitely_exited() { # <pid> → 0 仅当两次取样都为完整 Z 单线程且启动时刻一致
  local pid="${1:-}" first second state_a threads_a start_a state_b threads_b start_b
  first="$(_proc_stat_snapshot "$pid")" || return 1
  second="$(_proc_stat_snapshot "$pid")" || return 1
  IFS=$'\t' read -r state_a threads_a start_a <<<"$first" || return 1
  IFS=$'\t' read -r state_b threads_b start_b <<<"$second" || return 1
  [ "$state_a" = "Z" ] && [ "$state_b" = "Z" ] || return 1
  [ "$threads_a" = "1" ] && [ "$threads_b" = "1" ] || return 1
  [ "$start_a" = "$start_b" ]
}

# ---------------------------------------------------------------- 占用扫描（一次扫完，按根匹配）
_SCAN_PID=(); _SCAN_WHAT=(); _SCAN_PATH=(); _SCAN_MECH=""
_SCAN_INCOMPLETE=0
_scan_proc() { # 0 = 基础机制可用（可能部分进程不可读）；1 = 基础机制不可用
  _SCAN_PID=(); _SCAN_WHAT=(); _SCAN_PATH=(); _SCAN_INCOMPLETE=0
  [ -d /proc/1 ] || return 1
  command -v readlink >/dev/null 2>&1 || return 1
  # self 在外部 readlink 进程里会换人；始终用当前 Bash 的真实 PID。
  local proc_self="/proc/$BASHPID"
  readlink "$proc_self/cwd" >/dev/null 2>&1 || return 1
  readlink "$proc_self/exe" >/dev/null 2>&1 || return 1
  [ -d "$proc_self/fd" ] || return 1
  local pid id link f self_fd fd_seen=0
  for self_fd in "$proc_self"/fd/*; do
    [ -L "$self_fd" ] || continue
    readlink "$self_fd" >/dev/null 2>&1 || return 1
    fd_seen=1
  done
  [ "$fd_seen" = "1" ] || return 1
  for pid in /proc/[0-9]*; do
    id="${pid#/proc/}"
    if [ -L "$pid/cwd" ]; then
      link="$(readlink "$pid/cwd" 2>/dev/null)" || {
        [ -L "$pid/cwd" ] || continue
        _proc_definitely_exited "$id" && continue
        _SCAN_INCOMPLETE=1; link=""
      }
      if [ -n "$link" ] && [ "$link" = "$BASE" -o "${link#"$BASE"/}" != "$link" ]; then
        _SCAN_PID+=("$id"); _SCAN_WHAT+=("cwd"); _SCAN_PATH+=("$link")
      fi
    fi
    if [ -L "$pid/exe" ]; then
      link="$(readlink "$pid/exe" 2>/dev/null)" || {
        [ -L "$pid/exe" ] || continue
        _proc_definitely_exited "$id" && continue
        _SCAN_INCOMPLETE=1; link=""
      }
      if [ -n "$link" ] && [ "${link#"$BASE"/}" != "$link" ]; then
        _SCAN_PID+=("$id"); _SCAN_WHAT+=("exe"); _SCAN_PATH+=("$link")
      fi
    fi
    if [ -d "$pid/fd" ] && { [ ! -r "$pid/fd" ] || [ ! -x "$pid/fd" ]; }; then
      [ -d "$pid" ] || continue
      _proc_definitely_exited "$id" && continue
      _SCAN_INCOMPLETE=1
      continue
    fi
    for f in "$pid"/fd/*; do
      [ -L "$f" ] || continue
      link="$(readlink "$f" 2>/dev/null)" || {
        [ -L "$f" ] || continue
        _proc_definitely_exited "$id" && continue 2
        _SCAN_INCOMPLETE=1; link=""
      }
      [ -n "$link" ] || continue
      if [ "${link#"$BASE"/}" != "$link" ]; then
        _SCAN_PID+=("$id"); _SCAN_WHAT+=("fd"); _SCAN_PATH+=("$link")
      fi
    done
  done
  return 0
}
_have_lsof() { command -v lsof >/dev/null 2>&1; }
# 占用证明机制：/proc 扫描（首选）→ lsof（退路）。_SCAN_MECH 记实际用的是哪个；返回 1 = 都没有。
_SCAN_MECH="none"
_prove_mechanism() {
  _SCAN_MECH="none"
  if _scan_proc; then _SCAN_MECH="proc"; return 0; fi
  if _have_lsof; then _SCAN_MECH="lsof"; return 0; fi
  return 1
}
# 一次 lsof 查询 → "complete|empty|incomplete\t<pid 列表>"：保留原始退出码。
# rc=1 的空白结果是 lsof 的典型无匹配；rc≥2、告警或错误文本均无法确认。命中始终保留。
_hy_lsof_query() {
  local raw rc pids extra state
  raw="$(lsof "$@" 2>&1)"; rc=$?
  pids="$(printf '%s\n' "$raw" | sed -n 's/^p\([0-9][0-9]*\)$/\1/p' | sort -u)"
  extra="$(printf '%s\n' "$raw" | sed -n '/^p[0-9][0-9]*$/d; /^$/d; p')"
  if [ "$rc" -ge 2 ] || [ -n "$extra" ]; then
    state="incomplete"
  elif [ "$rc" -eq 0 ] && [ -n "$pids" ]; then
    state="complete"
  else
    state="empty"
  fi
  printf '%s\t%s\n' "$state" "$pids"
}
_hy_lsof_occupants() { # <root> → 0 完成（含命中）；1 无法证明无占用
  local root="$1" full full_state full_pids pid out=""
  full="$(_hy_lsof_query -F p +D "$root")"
  full_state="${full%%$'\t'*}"; full_pids="${full#*$'\t'}"
  if [ -z "$full_pids" ]; then
    [ "$full_state" = "empty" ] || return 1
    return 0
  fi
  while IFS= read -r pid; do
    [ -n "$pid" ] || continue
    out="${out:+$out, }$pid"   # 备用查询只有 PID，不虚构 cwd/exe/fd 类型。
  done <<<"$full_pids"
  printf '%s\n' "$out"
}
_occupants_of() { # <root> → 0 完成查询（输出可为空）；1 无法判定
  local root="$1" i out="" n="${#_SCAN_PID[@]}" p
  if [ "${_SCAN_MECH:-proc}" != "lsof" ]; then
    for ((i = 0; i < n; i++)); do
      p="${_SCAN_PATH[$i]}"
      if [ "$p" = "$root" ] || [ "${p#"$root"/}" != "$p" ]; then
        out="${out:+$out, }${_SCAN_PID[$i]}(${_SCAN_WHAT[$i]})"
      fi
    done
    # 已证占用不依赖剩余进程是否可读；只有完整扫描才能把空结果判为空闲。
    if [ -n "$out" ] || [ "${_SCAN_INCOMPLETE:-0}" = "0" ]; then
      printf '%s\n' "$out"
      return 0
    fi
  fi
  _have_lsof || return 1
  _hy_lsof_occupants "$root"
}

# ---------------------------------------------------------------- 已删除但仍被持有（P313）
# 「根」的扫描只看得到还在磁盘上的东西：被删掉的日志 / 临时文件只要还有进程开着 fd，块就归还不了 ——
# `df` 与 `du` 的差额正是这里。现场（2026-10-18）：78 个孤儿心跳进程合计持有 **11.98 GB** 已删除文件，
# 而它们写入的目标（夹具的临时根）早就被清理了。
# 口径：只统计**删除目标的路径在临时根下**、且读得到的 fd（同用户）；字节按 inode 去重（同一个文件被
# 多个 fd 打开只算一次），进程按 pid 去重。归属只按路径：删除目标所在的路径里，**某一层目录名**是本
# 项目的运行根（`teamsmith-*-<ns>.*`，P287）才算「可归属本项目」—— 别家的持有者只进合计，**不点名
# pid**。`--sweep` 对可归属者只给「建议结束」的计划，**计划行点名被持有的目标路径**（扫描时就有，不拿
# argv 的前 140 字节顶替 —— argv 里常常一个路径字符都没有），绝不自己发信号（动手要显式 pid）。
_HO_OK=0
_HO_PROCS=0; _HO_FILES=0; _HO_BYTES=0; _HO_OWN_PROCS=0; _HO_OWN_BYTES=0
_HO_ORPH_PROCS=0; _HO_ORPH_BYTES=0
_HO_PIDS=(); _HO_PID_BYTES=(); _HO_PID_FILES=(); _HO_PID_OWN=(); _HO_PID_ARGV=(); _HO_PID_ORPH=()
_HO_PID_PATHS=()   # 每个 pid 持有的已删目标路径（换行分隔，按 inode 去重；计划行点名它）
# 父进程还在吗？僵尸按「不在」算（与 lib/bounded-spin.sh 同一口径）。
# 「父进程已不在」是这个泄漏的**签名**：被打断的运行把心跳孤儿留在 init 名下（ppid=1），
# 而它的写目标早已被清理。活着的运行（父链还在）不该被建议结束 —— 那正是夹具在用的东西。
_ho_parent_alive() { # <ppid>
  local pid="${1:-}" st
  case "$pid" in ''|0|*[!0-9]*) return 1 ;; esac
  [ -d /proc/1 ] || { kill -0 "$pid" 2>/dev/null; return; }
  [ -r "/proc/$pid/stat" ] || return 1
  st="$(awk '{ sub(/^.*\) /, ""); print $1 }' "/proc/$pid/stat" 2>/dev/null || true)"
  [ "$st" = "Z" ] && return 1
  return 0
}
_ho_human_bytes() { # <bytes> → 人话（1024 进制，与 human_kb 同口径）
  awk -v b="${1:-0}" 'BEGIN {
    if (b >= 1073741824) printf "%.1f GB", b / 1073741824
    else if (b >= 1048576) printf "%.1f MB", b / 1048576
    else if (b >= 1024) printf "%.1f KB", b / 1024
    else printf "%d B", b
  }'
}
_HO_ROOTS=()
_ho_roots() { # 扫哪些根：解析出的临时根 + $TMPDIR + 旧默认根 /tmp（P313 的泄漏就在 /tmp）
  local r legacy
  {
    # 解析出的根本身，以及它的**基**（P309 默认 /var/tmp）：验证者的副本（/var/tmp/<run>/teamsmith-…）、
    # 旧默认根 /tmp、显式 TMPDIR —— 泄漏可能在任何一个里，而 df 与 du 的差额是全盘的事。
    printf '%s\n' "$BASE"
    printf '%s\n' "$(dirname "$BASE")"
    for r in "${TMPDIR:-}" /tmp; do
      [ -n "$r" ] || continue
      legacy="$(cd "$r" 2>/dev/null && pwd || printf '%s' "$r")"
      [ "$legacy" = "$BASE" ] && continue
      printf '%s\n' "$legacy"
    done
  } | awk '!seen[$0]++' | awk 'length($0) > 1'
  return 0
}
_ho_path_ours() { # <删除目标的路径> → 0 = 路径里**任何一层**是本项目的运行根（根名带本项目 ns）
  local p="$1" root rest comp
  for root in "${_HO_ROOTS[@]}"; do
    [ "${p#"$root"/}" != "$p" ] || continue
    rest="${p#"$root"/}"
    # 逐层看：规范根下第一层就是运行根；而在基（/var/tmp、/tmp）下，运行根可能被套在验证者的副本目录
    # 里（/var/tmp/<副本>/teamsmith-smoke-<ns>.XXXX），所以不能只看第一层。
    while [ -n "$rest" ]; do
      comp="${rest%%/*}"
      case "$comp" in teamsmith-*-"$(_hy_ns)".*) return 0 ;; esac
      [ "$comp" = "$rest" ] && break
      rest="${rest#*/}"
    done
  done
  return 1
}
_scan_held_deleted() { # 0 = 扫过（读数可信）；1 = 读不到（≠ 没有）
  _HO_OK=0
  _HO_PROCS=0; _HO_FILES=0; _HO_BYTES=0; _HO_OWN_PROCS=0; _HO_OWN_BYTES=0
  _HO_ORPH_PROCS=0; _HO_ORPH_BYTES=0
  _HO_PIDS=(); _HO_PID_BYTES=(); _HO_PID_FILES=(); _HO_PID_OWN=(); _HO_PID_ARGV=(); _HO_PID_ORPH=()
  _HO_PID_PATHS=()
  [ -d /proc/1 ] || return 1
  local pid id f link di size dilist pbytes pfiles owns argv root hit ppid orphan
  local -A fbytes=() fpath=()
  _HO_ROOTS=()
  while IFS= read -r root; do [ -n "$root" ] && _HO_ROOTS+=("$root"); done < <(_ho_roots)
  [ "${#_HO_ROOTS[@]}" -gt 0 ] || return 1
  for pid in /proc/[0-9]*; do
    id="${pid#/proc/}"
    dilist=""
    for f in "$pid"/fd/*; do
      link="$(readlink "$f" 2>/dev/null || true)"
      case "$link" in *' (deleted)') ;; *) continue ;; esac
      link="${link% (deleted)}"
      hit=0
      for root in "${_HO_ROOTS[@]}"; do
        [ "${link#"$root"/}" != "$link" ] && { hit=1; break; }
      done
      [ "$hit" = "1" ] || continue
      di="$(stat -c '%d:%i' -L "$f" 2>/dev/null || true)"
      [ -n "$di" ] || continue
      if [ -z "${fbytes[$di]+x}" ]; then
        size="$(stat -c %s -L "$f" 2>/dev/null || printf 0)"
        case "$size" in ''|*[!0-9]*) size=0 ;; esac
        fbytes[$di]="$size"; fpath[$di]="$link"
      fi
      case " $dilist " in *" $di "*) ;; *) dilist="$dilist $di" ;; esac
    done
    [ -n "$dilist" ] || continue
    pbytes=0; pfiles=0; owns=0; ppaths=""
    for di in $dilist; do
      pbytes=$((pbytes + ${fbytes[$di]:-0})); pfiles=$((pfiles + 1))
      # 目标路径（扫描时已在 fpath[] 里）：计划行要印它，所以按 pid 记下来 —— 不靠 argv 反推。
      if [ -n "$ppaths" ]; then ppaths="$ppaths"$'\n'"${fpath[$di]:-}"; else ppaths="${fpath[$di]:-}"; fi
      if _ho_path_ours "${fpath[$di]:-}"; then owns=1; fi
    done
    _HO_PIDS+=("$id"); _HO_PID_BYTES+=("$pbytes"); _HO_PID_FILES+=("$pfiles")
    _HO_PID_PATHS+=("$ppaths")
    argv="$(tr '\0' ' ' < "/proc/$id/cmdline" 2>/dev/null | cut -c1-140 || true)"
    _HO_PID_ARGV+=("$argv")
    ppid="$(awk '{ sub(/^.*\) /, ""); print $2 }' "/proc/$id/stat" 2>/dev/null || true)"
    orphan=0
    _ho_parent_alive "${ppid:-}" || orphan=1
    [ "${ppid:-}" = "1" ] && orphan=1
    _HO_PID_ORPH+=("$orphan")
    if [ "$owns" = "1" ]; then
      _HO_PID_OWN+=("1")
      _HO_OWN_PROCS=$((_HO_OWN_PROCS + 1)); _HO_OWN_BYTES=$((_HO_OWN_BYTES + pbytes))
      if [ "$orphan" = "1" ]; then
        _HO_ORPH_PROCS=$((_HO_ORPH_PROCS + 1)); _HO_ORPH_BYTES=$((_HO_ORPH_BYTES + pbytes))
      fi
    else
      _HO_PID_OWN+=("0")
    fi
  done
  if [ "${#fbytes[@]}" -gt 0 ]; then
    for di in "${!fbytes[@]}"; do
      _HO_BYTES=$((_HO_BYTES + fbytes[$di])); _HO_FILES=$((_HO_FILES + 1))
    done
  fi
  _HO_PROCS="${#_HO_PIDS[@]}"
  _HO_OK=1
  return 0
}
_ho_status_block() { # --status 的一段：只报总量（别家的 pid 不点名）
  printf '\n已删除但仍被持有（P313；df 与 du 的差额就在这里）：\n'
  if ! _scan_held_deleted; then
    printf '  合计：无法判定（/proc 不可用 —— 读不到不等于没有）\n'
    return 0
  fi
  printf '  合计：%s 个进程 · %s（%s B）· %s 个已删文件\n' \
    "$_HO_PROCS" "$(_ho_human_bytes "$_HO_BYTES")" "$_HO_BYTES" "$_HO_FILES"
  if [ "${#_HO_ROOTS[@]}" -gt 1 ]; then
    printf '  扫描的根：%s（旧默认根也算 —— P309 之前的运行都写在那里）\n' "$(printf '%s · ' "${_HO_ROOTS[@]}" | sed 's/ · $//')"
  fi
  if [ "$_HO_PROCS" -gt 0 ]; then
    printf '  可归属本项目（删除目标所在路径里有一层是本项目的运行根 teamsmith-*-%s.*）：%s 个进程 · %s（%s B）\n' \
      "$(_hy_ns)" "$_HO_OWN_PROCS" "$(_ho_human_bytes "$_HO_OWN_BYTES")" "$_HO_OWN_BYTES"
    printf '    其中父进程已不在（被打断的运行留下的孤儿）：%s 个进程 · %s（%s B）\n' \
      "$_HO_ORPH_PROCS" "$(_ho_human_bytes "$_HO_ORPH_BYTES")" "$_HO_ORPH_BYTES"
    printf '  只报总量（别家的 pid 不点名）；结束它们要显式 pid —— --sweep 只给计划，绝不动手\n'
  else
    printf '  没有这种持有（0 就是 0，不是「读不到」）\n'
  fi
  return 0
}
_ho_sweep_block() { # --sweep 的一段：可归属者只给「建议结束」的计划，绝不发信号
  printf '\n已删除但仍被持有（P313）：'
  if ! _scan_held_deleted; then
    printf '无法判定（/proc 不可用）—— 不碰\n'
    return 0
  fi
  printf '合计 %s 个进程 · %s（%s B）· %s 个已删文件\n' \
    "$_HO_PROCS" "$(_ho_human_bytes "$_HO_BYTES")" "$_HO_BYTES" "$_HO_FILES"
  if [ "$_HO_PROCS" -eq 0 ]; then
    printf '  没有这种持有。\n'
    return 0
  fi
  if [ "$_HO_OWN_PROCS" -eq 0 ]; then
    printf '  可归属本项目的持有者：0 个（别家的只进合计、不点名 pid；要它们停下请找各自的运行）\n'
    return 0
  fi
  if [ "$_HO_ORPH_PROCS" -eq 0 ]; then
    printf '  可归属本项目的 %s 个持有者都还有活着的父进程（= 还在跑的运行在用它们）→ 不建议结束\n' \
      "$_HO_OWN_PROCS"
    return 0
  fi
  printf '  建议结束（只给计划：本脚本绝不发信号；要动手请显式给 pid）：\n'
  local i nl=$'\n' first ln
  for ((i = 0; i < ${#_HO_PIDS[@]}; i++)); do
    [ "${_HO_PID_OWN[$i]}" = "1" ] || continue
    [ "${_HO_PID_ORPH[$i]}" = "1" ] || continue
    # 计划行的第一栏就是**被持有的目标路径**（扫描时读到的 fpath[]，按 inode 去重）：argv 里没有路径
    # 的持有者（`exec sleep` + fd）与长路径都要点全，不截断。argv 另起一行，只作形状识别用。
    first="${_HO_PID_PATHS[$i]%%"$nl"*}"
    printf '    [suggest-kill] pid=%s · %s（%s B）· %s 个已删文件 · 父进程已不在 · 目标：%s\n' \
      "${_HO_PIDS[$i]}" "$(_ho_human_bytes "${_HO_PID_BYTES[$i]}")" "${_HO_PID_BYTES[$i]}" \
      "${_HO_PID_FILES[$i]}" "${first:-（路径读不到）}"
    while IFS= read -r ln; do
      [ -n "$ln" ] || continue
      [ "$ln" = "$first" ] && continue
      printf '      目标：%s\n' "$ln"
    done <<<"${_HO_PID_PATHS[$i]}"
    printf '      argv：%s\n' "${_HO_PID_ARGV[$i]:-（argv 读不到）}"
  done
  return 0
}

# ---------------------------------------------------------------- 仓库 / worktree / 记录
_repo_root() { printf '%s\n' "$MAIN_ROOT"; }
_main_root() { printf '%s\n' "$MAIN_ROOT"; }
_hy_git() { env -u GIT_DIR -u GIT_WORK_TREE -u GIT_COMMON_DIR git "$@"; }
_is_registered_worktree() { # <path> → 0 已注册 / 1 确无注册 / 2 查询失败（不可判定）
  local m out line p want
  m="$(_main_root)" || return 2
  want="$(_abs_norm "$1")"
  out="$(_hy_git -C "$m" worktree list --porcelain 2>/dev/null)" || return 2
  while IFS= read -r line; do
    case "$line" in
      worktree\ *)
        p="${line#worktree }"
        [ "$(_abs_norm "$p")" = "$want" ] && return 0 ;;
    esac
  done <<<"$out"
  return 1
}
_review_record_state() { # <ID> → "<ok|missing|uncommitted|dirty>\t<详情>"
  local id="$1" m rel f docs_rel
  m="$(_main_root)" || { printf 'missing\t找不到主仓库\n'; return 0; }
  case "$DOCS_ABS" in
    "$m"/*) docs_rel="${DOCS_ABS#"$m"/}" ;;
    *) printf 'missing\t记录目录不在主工作树里：%s\n' "$DOCS_ABS"; return 0 ;;
  esac
  rel="$docs_rel/reviews/$id.md"
  f="$DOCS_ABS/reviews/$id.md"
  if [ ! -f "$f" ]; then printf 'missing\t%s 不存在\n' "$f"; return 0; fi
  if ! _hy_git -C "$m" cat-file -e "HEAD:$rel" 2>/dev/null; then
    printf 'uncommitted\t%s 不在 HEAD 里（未提交）\n' "$f"; return 0
  fi
  if ! _hy_git -C "$m" diff --quiet HEAD -- "$rel" 2>/dev/null; then
    printf 'dirty\t%s 有未提交改动\n' "$f"; return 0
  fi
  printf 'ok\t%s（已提交）\n' "$f"
}
_stale_worktree_registrations() { # → 目录已不在的注册路径；查询失败返回 2
  local m out line p
  m="$(_main_root)" || return 2
  out="$(_hy_git -C "$m" worktree list --porcelain 2>/dev/null)" || return 2
  while IFS= read -r line; do
    case "$line" in
      worktree\ *)
        p="${line#worktree }"   # 去掉固定前缀，不按空白截断带空格路径。
        [ -d "$p" ] || printf '%s\n' "$p" ;;
    esac
  done <<<"$out"
}

# ---------------------------------------------------------------- 归属证明（P122：名字不是证据）
# 本仓库的 git 公共目录（所有 worktree 共用的那个 .git 的绝对路径）
_repo_common_dir() {
  local m g
  m="$(_main_root)" || return 1
  g="$(_hy_git -C "$m" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || return 1
  [ -n "$g" ] || return 1
  printf '%s\n' "$g"
}
_abs_norm() { # <path> → 归一化绝对路径（父目录在就 cd -P 解开符号链接与 ..；否则原样）
  local p="$1" dir base
  case "$p" in
    /*) ;;
    *) p="$PWD/$p" ;;
  esac
  dir="${p%/*}"; base="${p##*/}"
  if [ -n "$dir" ] && [ -d "$dir" ]; then
    (cd -P "$dir" 2>/dev/null && printf '%s/%s\n' "$PWD" "$base")
  else
    printf '%s\n' "$p"
  fi
}
# 自己是谁：绝对路径 + 仓库 rev。现场教训（P122 返工）：**未合并的旧副本**（主工作树的工具）会把
# review-* 当自己的——把工具身份打进输出，跑错副本一眼可辨。
_tool_identity() {
  local p dir rev
  p="${BASH_SOURCE[0]}"
  dir="$(cd -P "$(dirname "$p")" 2>/dev/null && pwd || true)"
  [ -n "$dir" ] && p="$dir/$(basename "$p")"
  rev="$(_hy_git -C "${dir:-.}" rev-parse --short HEAD 2>/dev/null || true)"
  printf '%s · rev %s' "$p" "${rev:-未知（不在 git 仓库里）}"
}
# <dir> → "<ours|foreign|unproven>\t<detail>"：review-<ID> 只认精确 Git 关联。
# 同 ID 记录、目录名字和目录形状都不是归属证明；别仓库的 Git 证据优先。
_review_verdict_of() {
  local d="$1" gd theirs top reg_rc
  d="$(_abs_norm "$d")"
  if [ ! -e "$d/.git" ]; then
    # 明确登记仍是保留证据：即使 .git 丢失，也只能给 worktree 处理提示，不能递归删除。
    _is_registered_worktree "$d"; reg_rc=$?
    case "$reg_rc" in
      0) printf 'ours\t路径仍登记在调用项目（.git 不在，禁止递归删除）\n' ;;
      2) printf 'unproven\t%s 没有 .git，且登记查询失败\n' "$d" ;;
      *) printf 'unproven\t%s 没有可证明项目归属的 Git 关联或明确登记\n' "$d" ;;
    esac
    return 0
  fi
  # Git 必须在这个候选自身结束于同一物理顶层；向上找到调用项目或外部 GIT_DIR 都不是证据。
  top="$(_hy_git -C "$d" rev-parse --show-toplevel 2>/dev/null)" || {
    printf 'unproven\t%s 的 Git 顶层查询失败\n' "$d"; return 0;
  }
  [ -n "$top" ] || { printf 'unproven\t%s 的 Git 顶层为空\n' "$d"; return 0; }
  if [ "$(_abs_norm "$top")" != "$d" ]; then
    printf 'unproven\t%s 不是独立检出顶层（Git 向上找到 %s）\n' "$d" "$top"; return 0
  fi
  theirs="$(_hy_git -C "$d" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || {
    printf 'unproven\t%s 的 Git 公共目录查询失败\n' "$d"; return 0;
  }
  [ -n "$theirs" ] || { printf 'unproven\t%s 的 Git 公共目录为空\n' "$d"; return 0; }
  theirs="$(_abs_norm "$theirs")"
  gd="$(_repo_common_dir 2>/dev/null)" || {
    printf 'unproven\t调用项目的 Git 公共目录查询失败\n'; return 0;
  }
  [ -n "$gd" ] || { printf 'unproven\t调用项目的 Git 公共目录为空\n'; return 0; }
  gd="$(_abs_norm "$gd")"
  if [ "$theirs" = "$gd" ]; then
    printf 'ours\t检出顶层与公共目录都属于调用项目（%s）\n' "$theirs"
  else
    printf 'foreign\t检出顶层的 Git 指向别的仓库（%s）\n' "$theirs"
  fi
}
# <root> → "<ours|foreign|unproven>\t<detail>"：run 标记 + 精确 path/run 条目 + 本仓库身份缺一不可。
_root_ledger_repo_verdict() {
  local root="$1" run ledger line repo mine header_run
  local path pid start kind created entry_run bound=1
  run="$(_marker_get "$root" run || true)"
  [ -n "$run" ] || { printf 'unproven\t没有 owner 标记/run\n'; return 0; }
  ledger="$BASE/.teamsmith-tmp-ledger.$run"
  [ -f "$ledger" ] || { printf 'unproven\t同类 run 台账已不在（%s）\n' "$ledger"; return 0; }
  line="$(head -1 "$ledger" 2>/dev/null || true)"
  header_run="${line#* run=}"; header_run="${header_run%% *}"
  [ "$header_run" = "$run" ] || { printf 'unproven\t台账头 run 与 owner 标记不一致（%s）\n' "$ledger"; return 0; }
  [ "${line##* repo=}" != "$line" ] || { printf 'unproven\t旧台账没有 repo= 字段\n'; return 0; }
  repo="${line#* repo=}"
  repo="${repo% ns=*}"   # ns 是表头最后一键；从末尾剥离，保留仓库路径里的空格。
  { [ -n "$repo" ] && [ "$repo" != "unknown" ]; } || { printf 'unproven\t台账没有可比的仓库身份\n'; return 0; }
  mine="$(_abs_norm "$(_main_root 2>/dev/null || true)")"
  repo="$(_abs_norm "$repo")"
  if [ -z "$mine" ] || [ "$repo" != "$mine" ]; then
    printf 'foreign\t台账 %s 记的仓库是 %s（不是调用项目 %s）\n' "$ledger" "$repo" "$mine"; return 0
  fi
  while IFS=$'\t' read -r path pid start kind created entry_run; do
    case "$path" in ''|'#'*) continue ;; esac
    [ "$entry_run" = "$run" ] || continue
    [ "$(_abs_norm "$path")" = "$(_abs_norm "$root")" ] || continue
    bound=0; break
  done <"$ledger"
  [ "$bound" = "0" ] || { printf 'unproven\t台账 %s 没有精确匹配此路径与 run=%s 的条目\n' "$ledger" "$run"; return 0; }
  printf 'ours\t台账 %s 同时匹配精确路径、run 与调用项目\n' "$ledger"
}
# 家族里**不是**本项目候选的（review-* 未证/foreign + teamsmith-* 台账 foreign）→ "<path>\t<verdict>\t<detail>"
_unowned_family_dirs() {
  local e b v
  for e in "$BASE"/*/; do
    [ -d "$e" ] || continue
    e="${e%/}"; b="${e##*/}"
    case "$b" in .*) continue ;; esac
    _family_name "$b" || continue
    case "$b" in
      review-*)
        v="$(_review_verdict_of "$e")"
        case "$v" in ours*) continue ;; esac ;;
      teamsmith-*)
        v="$(_root_ledger_repo_verdict "$e")"
        case "$v" in ours*) continue ;; esac ;;
      *) continue ;;
    esac
    printf '%s\t%s\n' "$e" "$v"
  done
}

# ---------------------------------------------------------------- tmux 侧残留（P122 / D57 缺口 A）
_tmux_uid() { id -u 2>/dev/null || printf '%s' "${UID:-0}"; }
_tmux_socket_dir() { # $TMUX 的目录 > TMUX_TMPDIR（存在才认）> /tmp
  if [ -n "${TMUX:-}" ]; then printf '%s\n' "$(dirname "${TMUX%%,*}")"; return 0; fi
  local d="${TMUX_TMPDIR:-}"
  case "$d" in
    /*) [ -d "$d" ] && { printf '%s\n' "$d/tmux-$(_tmux_uid)"; return 0; } ;;
  esac
  printf '%s\n' "/tmp/tmux-$(_tmux_uid)"
}
_have_ss() { command -v ss >/dev/null 2>&1; }
_tmux_listeners() { # 原样输出监听地址；ss/地址解析失败 → 非 0，不把查不了当没监听
  local raw line
  raw="$(ss -xlH 2>/dev/null)" || return 1
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    # recv-q / send-q / 含原始空白的本地地址 / local-port / peer-address / peer-port。
    if [[ "$line" =~ ^u_str[[:space:]]+LISTEN[[:space:]]+([^[:space:]]+)[[:space:]]+([^[:space:]]+)[[:space:]]+(.+)[[:space:]]+([^[:space:]]+)[[:space:]]+([^[:space:]]+)[[:space:]]+([^[:space:]]+)$ ]]; then
      printf '%s\n' "${BASH_REMATCH[3]}"
    else
      return 1
    fi
  done <<<"$raw"
}
# <age 分钟> → 陈旧 socket 路径（非 default · 无监听 · 到年龄）。没有 ss 一律不判（绝不把「查不了」当「没监听」）
_tmux_stale_sockets() {
  local dir p name age listeners listener listener_norm
  dir="$(_abs_norm "$(_tmux_socket_dir)")"
  [ -d "$dir" ] || return 0
  _have_ss || return 0
  listeners="$(_tmux_listeners)" || return 1
  for p in "$dir"/*; do
    [ -S "$p" ] || continue
    p="$(_abs_norm "$p")"
    name="${p##*/}"
    [ "$name" = "default" ] && continue                 # default 永不触碰
    age="$(_age_minutes "$p" 2>/dev/null || true)"
    case "$age" in ''|*[!0-9]*) continue ;; esac
    [ "$age" -ge "$1" ] 2>/dev/null || continue
    listener=""
    while IFS= read -r listener; do
      listener_norm="$(_abs_norm "$listener")"
      [ "$listener_norm" = "$p" ] && continue 2   # 原始空白与物理路径都一致；不制造 SIGPIPE。
    done <<<"$listeners"
    printf '%s\n' "$p"
  done
}
_pid_is_ancestor() { # <pid> → 0 = 自身或祖先（D37：绝不给自己/调用链发信号）
  local p=$$ i=0
  while [ "$i" -lt 128 ]; do
    [ "$p" = "$1" ] && return 0
    case "$p" in ''|*[!0-9]*|0|1) return 1 ;; esac
    p="$(awk '{sub(/^.*\) /,""); print $2}' "/proc/$p/stat" 2>/dev/null || true)"
    i=$((i + 1))
  done
  return 1
}
# <age 分钟> → "<pid>\t<socket 路径>\t<证据>"：孤儿私有 server（socket 已消失）。/proc 逐字段证明。
_tmux_orphan_servers() {
  local pid comm argv0 sock name tmpd et i f
  [ -d /proc/1 ] || return 0
  local -a args=()
  for pid in /proc/[0-9]*; do
    pid="${pid#/proc/}"
    [ "$pid" != "$$" ] || continue
    # 2>/dev/null **在** <file 前：进程抢在两次读之间退出时，重定向错误也进 /dev/null
    IFS= read -r comm 2>/dev/null <"/proc/$pid/comm" || continue
    [ "$comm" = "tmux: server" ] || continue
    _pid_is_ancestor "$pid" && continue
    argv0="$(tr '\0' '\n' 2>/dev/null <"/proc/$pid/cmdline" | head -1)"
    [ "${argv0##*/}" = "tmux" ] || continue              # D57：逐 argv 字段判身份，不用整条命令行
    args=()
    while IFS= read -r f; do args+=("$f"); done < <(tr '\0' '\n' 2>/dev/null <"/proc/$pid/cmdline")
    name=""; sock=""
    for ((i = 1; i < ${#args[@]}; i++)); do
      case "${args[$i]}" in
        -L) name="${args[$((i + 1))]:-}"; i=$((i + 1)) ;;
        -L*) name="${args[$i]#-L}" ;;
        -S) sock="${args[$((i + 1))]:-}"; i=$((i + 1)) ;;
        -S*) sock="${args[$i]#-S}" ;;
      esac
    done
    if [ -n "$sock" ]; then
      case "$sock" in /*) ;; *) continue ;; esac
      [ "${sock##*/}" = "default" ] && continue
    else
      [ -n "$name" ] || continue                          # 没 -L/-S 的是 default 命名的 server：不碰
      [ "$name" = "default" ] && continue
      tmpd="$(tr '\0' '\n' <"/proc/$pid/environ" 2>/dev/null | sed -n 's/^TMUX_TMPDIR=//p' | head -1)"
      case "$tmpd" in /*) ;; *) tmpd=/tmp ;; esac
      sock="$tmpd/tmux-$(_tmux_uid)/$name"
    fi
    [ -S "$sock" ] && continue                            # socket 还在 → 不是孤儿
    # 年龄下限：刚起的 server 可能还没建出 socket（竞态）——只有老的才算孤儿
    et="$(ps -o etimes= -p "$pid" 2>/dev/null | tr -d ' ')"
    case "$et" in ''|*[!0-9]*) continue ;; esac
    [ $((et / 60)) -ge "${1:-0}" ] 2>/dev/null || continue
    printf '%s\t%s\t私有 server（-L/-S），socket 已消失\n' "$pid" "$sock"
  done
}

# ---------------------------------------------------------------- 候选枚举
_candidate_dirs() { # <path>\t<一次归属判定>：计划、证据输出和删除共用同一结果
  local e b v
  for e in "$BASE"/*/; do
    [ -d "$e" ] || continue
    b="${e%/}"; b="${b##*/}"
    case "$b" in .*) continue ;; esac
    _family_name "$b" || continue
    case "$b" in
      review-*) v="$(_review_verdict_of "${e%/}")" ;;
      teamsmith-*) v="$(_root_ledger_repo_verdict "${e%/}")" ;;
    esac
    printf '%s\0%s\0' "${e%/}" "$v"
  done
}

# ---------------------------------------------------------------- --status
cmd_status() {
  if [ "$#" -ne 0 ]; then
    printf 'tmp-hygiene: --status 不接受额外参数：%s\n' "$*" >&2
    return 2
  fi
  local base_note missing_note
  base_note="$(_hy_base_note)"
  missing_note="$(team_tmp_root_ancestor_note "$BASE" 2>/dev/null || true)"
  printf '\033[1m临时根：%s（%s）\033[0m\n' "$BASE" "$base_note"
  [ -n "$missing_note" ] && printf '  %s\n' "$missing_note"; :
  printf '  调用项目：%s\n' "$MAIN_ROOT"
  printf '  主工作树记录：%s\n' "$DOCS_ABS"
  printf '  工具：%s\n' "$(_tool_identity)"
  if [ -d "$BASE" ]; then
    local total avail itotal ifree
    read -r total avail <<<"$(df -P -k "$BASE" 2>/dev/null | awk 'NR==2{print $2, $4}')"
    read -r itotal ifree <<<"$(df -P -i "$BASE" 2>/dev/null | awk 'NR==2{print $2, $4}')"
    if [ -n "${avail:-}" ] && [ -n "${ifree:-}" ]; then
      printf '  bytes: 可用 %s / 总 %s · inode: 可用 %s / 总 %s\n' \
        "$(human_kb "${avail:-0}")" "$(human_kb "${total:-0}")" "$ifree" "$itotal"
    else
      printf '  \033[33m!\033[0m 读不到 %s 的余量（df 失败）\n' "$BASE"
    fi
  else
    printf '  \033[33m!\033[0m %s 不存在\n' "$BASE"
  fi
  _ho_status_block

  # P309：默认值搬到磁盘后，旧默认根里的残留不会自己搬家。这里只**数**一下并给**一条**命令：
  # 一次 `--sweep` 只作用于一个基准，所以回收旧根 = 同一条命令把旧基准显式选出来（候选谓词、
  # 归属证明、占用证明、年龄判据一个都不变）。只读：不删、不改任何东西。
  local legacy_base legacy_n=0 le lb
  legacy_base="${TMPDIR:-/tmp}"
  legacy_base="$(cd -P "$legacy_base" 2>/dev/null && pwd -P || printf '%s' "$legacy_base")"
  if [ "$BASE" != "$legacy_base" ] && [ -d "$legacy_base" ]; then
    for le in "$legacy_base"/*/; do
      [ -d "$le" ] || continue
      lb="${le%/}"; lb="${lb##*/}"
      _family_name "$lb" || continue
      legacy_n=$((legacy_n + 1))
    done
    printf '\n旧默认根（%s）下的家族目录：%s 个（只读计数，不是本次的基准）\n' "$legacy_base" "$legacy_n"
    printf '  回收它们（同一条命令，把旧基准显式选出来）：\n'
    printf '    %s\n' "$(team_tmp_hygiene_command dry-run "$legacy_base")"
    printf '    %s\n' "$(team_tmp_hygiene_command sweep "$legacy_base")"
  fi

  local mech="none"
  _prove_mechanism || true   # 留：清单只读；没有占用证明机制时逐条写「无法证明」，不把读不到当没有。
  mech="$_SCAN_MECH"

  local roots=0 reclaimable=0 occupied=0 unowned=0
  local e b kb files age occ occ_rc
  # P287：历史平铺根（名字里没有本项目的 ns）—— P287 之前创建的根一律长这样；只标出来（一行细节），
  # 不改候选判据，也不新增清扫规则。ns 只问一次（它要问 git），不是每个根一次。
  local hy_self_ns; hy_self_ns="$(_hy_ns)"
  printf '\n根（%s 下的 owned 家族；只有这些是 --sweep 候选）：\n' "$BASE"
  for e in "$BASE"/*/; do
    [ -d "$e" ] || continue
    e="${e%/}"; b="${e##*/}"
    _family_name "$b" || continue
    case "$b" in
      review-*)
        case "$(_review_verdict_of "$e")" in ours*) ;; *) unowned=$((unowned + 1)); continue ;; esac ;;
      teamsmith-*)
        case "$(_root_ledger_repo_verdict "$e")" in ours*) ;; *) unowned=$((unowned + 1)); continue ;; esac ;;
    esac
    roots=$((roots + 1))
    kb="$(_dir_kb "$e")"; files="$(_dir_files "$e")"; age="$(_age_minutes "$e" 2>/dev/null || printf '?')"
    local pid start kind run owner occ_state ns legacy=""
    pid="$(_marker_get "$e" pid || true)"; start="$(_marker_get "$e" start || true)"
    kind="$(_marker_get "$e" kind || true)"; run="$(_marker_get "$e" run || true)"
    ns="$(_marker_get "$e" ns || true)"
    case "$b" in
      teamsmith-*) case "$b" in *"-$hy_self_ns."*) ;; *) legacy=" legacy（P287 之前的平铺名，没有 ns）" ;; esac ;;
    esac
    if [ -n "$pid" ]; then
      if _proc_alive "$pid" "$start"; then owner="pid=$pid 存活"; else owner="pid=$pid 已退出"; fi
      owner="$owner${kind:+ kind=$kind}${ns:+ ns=$ns}"
      grep -q '^detached=1$' "$e/.teamsmith-tmp" 2>/dev/null && owner="$owner · detached（生命周期归调用方）"
    else
      owner="无 owner 标记（不是经助手创建的根）"
    fi
    owner="$owner$legacy"
    if [ "$mech" = "none" ]; then
      occ="无法证明（既无 /proc 也无 lsof）"
    else
      occ="$(_occupants_of "$e")"; occ_rc=$?
      if [ "$occ_rc" != "0" ]; then occ="无法证明（占用查询失败）"; fi
      [ -n "$occ" ] || occ="无"
    fi
    case "$occ" in
      无) reclaimable=$((reclaimable + 1)) ;;
      无法证明*) ;;
      *) occupied=$((occupied + 1)) ;;
    esac
    printf '  %s\n' "$e"
    printf '    目录 · %s · %s 文件 · 年龄 %s · %s · 占用：%s\n' \
      "$(human_kb "${kb:-0}")" "${files:-0}" "$(human_age "${age:-0}")" "$owner" "$occ"
  done
  [ "$roots" -eq 0 ] && printf '  （没有 owned 家族的根）\n'
  if [ "$unowned" -gt 0 ]; then
    printf '  \033[33m!\033[0m 另有 %s 个家族目录**归属未证/别家**（不进候选、永不碰；需 Git/run 台账正证）：\n' "$unowned"
    _unowned_family_dirs | while IFS=$'\t' read -r _p _v _d; do
      printf '      [%s] %s —— %s\n' "$_v" "$_p" "$_d"
    done
  fi

  printf '\n不是根（家族里的文件 / 本项目的点开头诊断与台账；--status 只列，--sweep 永不删）：\n'
  local listed=0
  for e in "$BASE"/* "$BASE"/.[!.]* "$BASE"/..?*; do
    [ -e "$e" ] || [ -L "$e" ] || continue
    b="${e##*/}"
    case "$b" in
      .teamsmith*) ;;                        # 本项目的诊断/台账（.teamsmith-smoke-diag.* 等）
      .*) continue ;;                        # 别家的点文件不是我们的家族，不列
      *) _family_name "$b" || continue ;;
    esac
    [ -d "$e" ] && [ ! -L "$e" ] && continue
    kb=0; [ -f "$e" ] && kb="$(( ($(stat -c %s "$e" 2>/dev/null || printf 0) + 1023) / 1024 ))"
    age="$(_age_minutes "$e" 2>/dev/null || printf '?')"
    printf '  %s  %s · %s · 年龄 %s\n' "$e" "$([ -L "$e" ] && printf '符号链接' || printf '文件')" \
      "$(human_kb "${kb:-0}")" "$(human_age "${age:-0}")"
    listed=$((listed + 1))
  done
  [ "$listed" -eq 0 ] && printf '  （没有这类条目）\n'

  # P287：锁对 —— 文件永远不是 --sweep 的候选（候选只认家族**目录**），但运维在共享临时根里读到这
  # 三样时要能一眼分清「运行互斥」「兼容声明」「运行注册」。
  local hy_pub hy_comp hy_runs_n
  hy_pub="${TEAM_SMOKE_LOCK:-}"
  if [ -z "$hy_pub" ]; then
    if declare -F gate_lock_default_path >/dev/null 2>&1; then
      hy_pub="$(gate_lock_default_path)"
    else
      hy_pub="${TMPDIR:-/tmp}/teamsmith-smoke.lock"   # 冻结的发布路径，不随本次清理基准搬动。
    fi
  fi
  hy_comp="$(_hy_companion "$hy_pub")"
  hy_runs_n="$([ -d "$hy_comp.runs" ] && find "$hy_comp.runs" -maxdepth 1 -name '*.run' 2>/dev/null | wc -l | tr -d ' ' || printf 0)"
  printf '\n不是根 · 锁对（P287：互斥在伴生锁上；发布路径只是兼容声明；三样都不是 --sweep 的候选）：\n'
  printf '  [machine     运行互斥] %s（%s）\n' "$hy_comp" \
    "$([ -e "$hy_comp" ] && printf '存在' || printf '不存在（下一次取锁按需创建）')"
  printf '  [published   兼容声明] %s（%s）\n' "$hy_pub" \
    "$([ -e "$hy_pub" ] && printf '存在；P287 之前的写入者只取这一把' || printf '不存在（下一次取锁按需创建）')"
  printf '  [records     运行注册] %s（%s 条）\n' "$hy_comp.runs" "${hy_runs_n:-0}"

  local stale stale_out stale_rc prune_cmd
  stale_out="$(_stale_worktree_registrations)"; stale_rc=$?
  if [ "$stale_rc" = "0" ]; then
    stale="$(printf '%s\n' "$stale_out" | awk 'NF { n++ } END { print n + 0 }')"
    if [ "${stale:-0}" -gt 0 ] 2>/dev/null; then
      printf -v prune_cmd 'git -C %q worktree prune' "$MAIN_ROOT"
      printf '\n已注册但目录不在的 worktree：%s 个 —— 修法：%s\n' "$stale" "$prune_cmd"
    fi
  else
    printf '\nworktree 注册清单查询失败：不判断失效注册，也不给 prune 命令。\n'
  fi

  local tdir torphan tstale ss_ok proc_ok
  tdir="$(_tmux_socket_dir)"
  ss_ok=1; _have_ss && _tmux_listeners >/dev/null 2>&1 || ss_ok=0
  proc_ok=0; [ -d /proc/1 ] && proc_ok=1
  torphan="$(_tmux_orphan_servers "$(_default_age)" 2>/dev/null | wc -l | tr -d ' ')"
  tstale="$([ "$ss_ok" = 1 ] && _tmux_stale_sockets "$(_default_age)" 2>/dev/null | wc -l | tr -d ' ')"
  printf '\ntmux 侧残留（P122/D57：默认只报不动 · default 永不触碰）：\n'
  printf '  显式整机清理只从同版本源码运行：bash skills/teamsmith/tests/tmp-hygiene-checks.sh --sweep --tmux-sockets\n'
  printf '  孤儿私有 server %s 个（socket 已消失）· 陈旧 socket %s 个\n' \
    "$([ "$proc_ok" = 1 ] && printf '%s' "$torphan" || printf '?（/proc 不可用，无法判）')" \
    "$([ "$ss_ok" = 1 ] && printf '%s' "$tstale" || printf '?（没有 ss，无法判）')"
  printf '  判据：非 default · ss -xl 无监听 · 年龄 ≥ %s 分钟；socket 目录 %s\n' "$(_default_age)" "$tdir"

  printf '\n合计：%s 个根（无占用 %s · 占用 %s）\n' "$roots" "$reclaimable" "$occupied"
  return 0
}

# ---------------------------------------------------------------- --sweep
_hy_age_normalize() { # 只输出可安全参与 Bash 整数比较的十进制分钟值
  local value="$1" n
  case "$value" in ''|*[!0-9]*) return 2 ;; esac
  n="$(printf '%s' "$value" | sed 's/^0*//')"
  [ -n "$n" ] || n=0
  [ "${#n}" -le 19 ] || return 2
  if [ "${#n}" = "19" ] && [[ "$n" > "9223372036854775807" ]]; then return 2; fi
  printf '%s\n' "$n"
}
_default_age() {
  local a="${TEAM_TMP_SWEEP_AGE:-30}"
  case "$a" in ''|*[!0-9]*) a=30 ;; esac
  printf '%s\n' "$a"
}
cmd_sweep() {
  local dry=0 age tmux_sockets=0; age="$(_default_age)"
  while [ $# -gt 0 ]; do
    case "$1" in
      --dry-run) dry=1 ;;
      --tmux-sockets) tmux_sockets=1 ;;
      --age)
        shift
        if [ "$#" -eq 0 ] || [ -z "$1" ] || [[ "$1" == *[!0-9]* ]]; then
          printf 'tmp-hygiene: --age 需要非负整数分钟值，收到：%s\n' "${1:-<缺值>}" >&2
          return 2
        fi
        age="$1" ;;
      --age=*)
        age="${1#--age=}"
        if [ -z "$age" ] || [[ "$age" == *[!0-9]* ]]; then
          printf 'tmp-hygiene: --age 需要非负整数分钟值，收到：%s\n' "$age" >&2
          return 2
        fi ;;
      *)
        printf 'tmp-hygiene: --sweep 不认识的参数：%s\n' "$1" >&2
        return 2 ;;
    esac
    shift
  done
  if ! age="$(_hy_age_normalize "$age")"; then
    printf 'tmp-hygiene: --age 超出可比较的整数范围：%s\n' "$age" >&2
    return 2
  fi

  # 普通包的整机清理在任何目录删除、socket unlink 或信号之前拒绝。
  if [ "$tmux_sockets" = 1 ] && ! declare -F _hy_maintenance_tmux_sweep >/dev/null 2>&1; then
    printf 'tmp-hygiene: --tmux-sockets 只属同版本维护源码；普通安装不执行目录或 tmux 清理。\n' >&2
    printf '  从同版本源码运行：bash skills/teamsmith/tests/tmp-hygiene-checks.sh --sweep --tmux-sockets\n' >&2
    return 3
  fi
  if declare -F _hy_maintenance_tmux_preflight >/dev/null 2>&1; then
    _hy_maintenance_tmux_preflight "$tmux_sockets" || return 3
  fi

  local mech_ok=0 mech_name="none" occ_unproven=0
  if _prove_mechanism; then
    mech_ok=1; mech_name="$_SCAN_MECH"
  else
    occ_unproven=1
  fi

  local -a plan_path=() plan_dec=() plan_kb=() plan_files=() plan_note=() plan_owner=() plan_record=()
  local -a u_path=() u_verdict=() u_detail=()
  local refuses=0 e b kb files age_m occ occ_rc rec state detail wt_cmd prune_cmd reg_rc stale_out stale_rc
  local owner_proof record_evidence owner_verdict owner_state
  while IFS= read -r -d '' e && IFS= read -r -d '' owner_verdict; do
    [ -n "$e" ] || continue
    owner_state="${owner_verdict%%$'\t'*}"
    owner_proof="${owner_verdict#*$'\t'}"
    case "$owner_state" in
      ours) ;;
      foreign|unproven)
        u_path+=("$e"); u_verdict+=("$owner_state"); u_detail+=("$owner_proof")
        continue ;;
      *)
        u_path+=("$e"); u_verdict+=("unproven"); u_detail+=("无法识别的归属判定：$owner_verdict")
        continue ;;
    esac
    [ -L "$e" ] && continue
    b="${e##*/}"
    if [ -d "$e" ]; then
      kb="$(_dir_kb "$e")"; files="$(_dir_files "$e")"
    else
      continue
    fi
    age_m="$(_age_minutes "$e" 2>/dev/null || printf 0)"
    record_evidence=""

    # review-<ID>：检出不是证据 —— 记录状态先看
    if case "$b" in review-*) true ;; *) false ;; esac; then
      IFS=$'\t' read -r state detail <<<"$(_review_record_state "${b#review-}")"
      record_evidence="$state：$detail"
      case "$state" in
        ok) ;;
        *)
          plan_path+=("$e"); plan_owner+=("$owner_proof"); plan_record+=("$record_evidence"); plan_dec+=("refuse"); plan_kb+=("$kb"); plan_files+=("$files")
          plan_note+=("记录不可回收（$state）：$detail")
          refuses=$((refuses + 1))
          continue ;;
      esac
    fi

    # 已注册的 worktree：绝不 rm -rf（只打印可执行的那条 git 命令）
    _is_registered_worktree "$e"; reg_rc=$?
    case "$reg_rc" in
      0)
        plan_path+=("$e"); plan_owner+=("$owner_proof"); plan_record+=("$record_evidence"); plan_dec+=("worktree"); plan_kb+=("$kb"); plan_files+=("$files")
        printf -v wt_cmd 'git -C %q worktree remove --force %q' "$MAIN_ROOT" "$e"
        plan_note+=("已注册 worktree —— 修法：$wt_cmd")
        continue ;;
      2)
        plan_path+=("$e"); plan_owner+=("$owner_proof"); plan_record+=("$record_evidence"); plan_dec+=("refuse"); plan_kb+=("$kb"); plan_files+=("$files")
        plan_note+=("worktree 注册查询失败：无法判定就不删")
        refuses=$((refuses + 1))
        continue ;;
    esac

    # 占用证明（d37：只扫，不发信号；占用中的根无论多老都跳过）
    if [ "$mech_ok" != "1" ]; then
        occ_unproven=1
        plan_path+=("$e"); plan_owner+=("$owner_proof"); plan_record+=("$record_evidence"); plan_dec+=("refuse"); plan_kb+=("$kb"); plan_files+=("$files")
        plan_note+=("无占用证明机制（/proc 不可用且没有 lsof）—— 一个都不删")
        refuses=$((refuses + 1))
        continue
      fi
    occ="$(_occupants_of "$e")"; occ_rc=$?
    if [ "$occ_rc" != "0" ]; then
      occ_unproven=1
      plan_path+=("$e"); plan_owner+=("$owner_proof"); plan_record+=("$record_evidence"); plan_dec+=("refuse"); plan_kb+=("$kb"); plan_files+=("$files")
      plan_note+=("占用查询失败：无法证明就不删")
      refuses=$((refuses + 1))
      continue
    fi
    if [ -n "$occ" ]; then
      plan_path+=("$e"); plan_owner+=("$owner_proof"); plan_record+=("$record_evidence"); plan_dec+=("occupied"); plan_kb+=("$kb"); plan_files+=("$files")
      plan_note+=("占用中（$occ）")
      continue
    fi

    # 年龄（次要守卫；占用才是证明）
    if [ "$age_m" -lt "$age" ] 2>/dev/null; then
      plan_path+=("$e"); plan_owner+=("$owner_proof"); plan_record+=("$record_evidence"); plan_dec+=("young"); plan_kb+=("$kb"); plan_files+=("$files")
      plan_note+=("年龄 $(human_age "$age_m") < ${age} 分钟")
      continue
    fi
    plan_path+=("$e"); plan_owner+=("$owner_proof"); plan_record+=("$record_evidence"); plan_dec+=("reclaim"); plan_kb+=("$kb"); plan_files+=("$files")
    plan_note+=("无占用、年龄 $(human_age "$age_m") ≥ ${age} 分钟")
  done < <(_candidate_dirs)

  printf '\033[1m临时根 %s · sweep（age=%s 分钟 · 占用机制=%s%s）\033[0m\n' \
    "$BASE" "$age" "$mech_name" "$([ "$dry" = 1 ] && printf ' · dry-run' || true)"
  printf '  来源：%s\n' "$(_hy_base_note)"
  printf '  调用项目：%s\n' "$MAIN_ROOT"
  printf '  主工作树记录：%s\n' "$DOCS_ABS"
  printf '  工具：%s\n' "$(_tool_identity)"
  # 非本项目项与计划来自同一轮归属判定，不重新读取台账或 Git。
  local unowned_n="${#u_path[@]}" unproven_n=0 _uv _ui
  for _uv in "${u_verdict[@]}"; do
    [ "$_uv" = "unproven" ] && unproven_n=$((unproven_n + 1))
  done
  if [ "$unowned_n" -gt 0 ]; then
    printf '\n不碰的家族目录（Git/run 台账正证不足或指向别仓库 → 拒并点名）：\n'
    for ((_ui = 0; _ui < unowned_n; _ui++)); do
      printf '  [%s] %s\n        %s\n' "${u_verdict[$_ui]}" "${u_path[$_ui]}" "${u_detail[$_ui]}"
    done
  fi

  local reclaim_kb=0 reclaim_n=0 reclaim_files=0 worktree_n=0 i
  if [ "${#plan_path[@]}" -eq 0 ]; then
    printf '  没有 owned 家族的目录候选。\n'
  else
    printf '\n清单（先打印，后删除；安全前提挡下的候选逐条点名）：\n'
    for ((i = 0; i < ${#plan_path[@]}; i++)); do
      printf '  [%s] %s\n      %s · %s 文件 · %s · 归属：%s%s\n' "${plan_dec[$i]}" "${plan_path[$i]}" \
        "$(human_kb "${plan_kb[$i]}")" "${plan_files[$i]}" "${plan_note[$i]}" \
        "${plan_owner[$i]}" "${plan_record[$i]:+ · 记录：${plan_record[$i]}}"
      if [ "${plan_dec[$i]}" = "reclaim" ]; then
        reclaim_kb=$((reclaim_kb + plan_kb[i])); reclaim_n=$((reclaim_n + 1))
        reclaim_files=$((reclaim_files + plan_files[i]))
      elif [ "${plan_dec[$i]}" = "worktree" ]; then
        worktree_n=$((worktree_n + 1))   # 按规则处理（只打印 git 命令，不 rm -rf）也算「做了事」
      fi
    done
    [ "$reclaim_n" -gt 0 ] && printf '\n将回收：%s 个根 · %s · 文件合计 %s\n' \
      "$reclaim_n" "$(human_kb "$reclaim_kb")" "$reclaim_files"
  fi

  if [ "$occ_unproven" = "1" ]; then
    printf '\n\033[31m占用证明不完整：整次停止，任何目录、socket 或进程都不处理。\033[0m\n'
    return 3
  fi

  _ho_sweep_block

  local stale
  stale_out="$(_stale_worktree_registrations)"; stale_rc=$?
  case "$stale_rc" in
    0)
      stale="$(printf '%s\n' "$stale_out" | awk 'NF { n++ } END { print n + 0 }')"
      if [ "${stale:-0}" -gt 0 ] 2>/dev/null; then
        printf -v prune_cmd 'git -C %q worktree prune' "$MAIN_ROOT"
        printf '另有 %s 个注册目录已不在的 worktree —— 修法：%s\n' "$stale" "$prune_cmd"
      fi ;;
    *) printf 'worktree 注册清单查询失败：不判断失效注册，也不给 prune 命令。\n' ;;
  esac

  # ── tmux 侧残留（P122/D57 缺口 A）：默认只报不动；tmuxtouch 是「没开关也动」的旧缺陷形状（红侧）──
  local -a t_orph=() t_orph_why=() t_stale=()
  local tmux_scan_ok=1 tmux_ss_ok=1 _pid _sock _why _s t_would=0
  if [ ! -d /proc/1 ]; then tmux_scan_ok=0; fi
  _have_ss && _tmux_listeners >/dev/null 2>&1 || tmux_ss_ok=0
  if [ "$tmux_scan_ok" = 1 ]; then
    while IFS=$'\t' read -r _pid _sock _why; do
      [ -n "$_pid" ] || continue
      t_orph+=("${_pid}"$'\t'"${_sock}"); t_orph_why+=("${_why}")
    done < <(_tmux_orphan_servers "$age")
  fi
  if [ "$tmux_ss_ok" = 1 ]; then
    while IFS= read -r _s; do [ -n "$_s" ] && t_stale+=("$_s"); done < <(_tmux_stale_sockets "$age")
  fi
  t_would=$(( ${#t_orph[@]} + ${#t_stale[@]} ))
  if [ "$t_would" -gt 0 ]; then
    printf '\ntmux 侧残留（%s；判据：非 default · ss -xl 无监听 · 年龄 ≥ %s 分钟）：\n' \
      "$([ "$tmux_sockets" = 1 ] && printf '本次清理由源码维护助手显式执行' || printf '默认不动；整机清理须从同版本源码的 tmp-hygiene-checks.sh 显式执行')" "$age"
    for ((i = 0; i < ${#t_orph[@]}; i++)); do
      printf '  [tmux-orphan] pid=%s · %s（%s）\n' "${t_orph[$i]%%$'\t'*}" "${t_orph[$i]#*$'\t'}" "${t_orph_why[$i]}"
    done
    for _s in "${t_stale[@]}"; do printf '  [tmux-stale]  %s\n' "$_s"; done
  elif [ "$tmux_scan_ok" = 0 ] || [ "$tmux_ss_ok" = 0 ]; then
    printf '\ntmux 侧残留：无法判定（%s%s）—— 不碰\n' \
      "$([ "$tmux_scan_ok" = 0 ] && printf '/proc 不可用' || true)" \
      "$([ "$tmux_ss_ok" = 0 ] && printf '%s没有 ss' "$([ "$tmux_scan_ok" = 0 ] && printf ' · ' || true)" || true)"
  fi

  # ── 退出码：候选或 tmux 做了事（dry-run = 将做）→ 0；全部候选被安全前提挡下、什么都没做 → 3 ──
  local touch_tmux="$tmux_sockets"
  local will_do=$((reclaim_n + worktree_n))
  [ "$touch_tmux" = 1 ] && will_do=$((will_do + t_would))
  local skipped_n=$((refuses + unowned_n))
  if [ "$skipped_n" -gt 0 ]; then
    printf '\n\033[33m跳过 %s 个（别家 / 归属不明 / 安全前提不成立，逐条见上）—— 其余照常处理\033[0m\n' "$skipped_n"
    if [ "$will_do" -eq 0 ]; then
      printf '\033[31m没有可做的事：所有候选都被挡下或归属不明，一个都没做\033[0m\n'
      return 3
    fi
  fi
  if [ "$will_do" -eq 0 ] && [ "$tmux_sockets" = 1 ] && { [ "$tmux_scan_ok" = 0 ] || [ "$tmux_ss_ok" = 0 ]; }; then
    printf '\n\033[31m没有可做的事：--tmux-sockets 的判据不可用（%s%s）\033[0m\n' \
      "$([ "$tmux_scan_ok" = 0 ] && printf '/proc 不可用' || true)" \
      "$([ "$tmux_ss_ok" = 0 ] && printf '%s没有 ss' "$([ "$tmux_scan_ok" = 0 ] && printf ' · ' || true)" || true)"
    return 3
  fi
  if [ "$dry" = 1 ]; then
    printf '\n\033[33mdry-run：没有删除任何东西\033[0m（将回收 %s 个根 · tmux 残留 %s 条 · 跳过 %s 个）\n' \
      "$reclaim_n" "$t_would" "$skipped_n"
    return 0
  fi
  local done_kb=0 done_n=0
  for ((i = 0; i < ${#plan_path[@]}; i++)); do
    [ "${plan_dec[$i]}" = "reclaim" ] || continue
    if rm -rf -- "${plan_path[$i]}" 2>/dev/null; then
      done_kb=$((done_kb + plan_kb[i])); done_n=$((done_n + 1))
      printf '  已回收 %s（%s）\n' "${plan_path[$i]}" "$(human_kb "${plan_kb[$i]}")"
    else
      printf '  \033[31m回收失败\033[0m %s\n' "${plan_path[$i]}"
    fi
  done

  # 整机 tmux 动作只由源码维护助手提供；普通包在参数预检已拒绝。
  local t_done=0
  if [ "$touch_tmux" = 1 ] && [ "$t_would" -gt 0 ]; then
    _hy_maintenance_tmux_sweep
  fi
  printf '\n回收完成：%s 个根 · %s%s\n' "$done_n" "$(human_kb "$done_kb")" \
    "$([ "$t_done" -gt 0 ] && printf ' · tmux 残留 %s 条' "$t_done" || true)"
  return 0
}

# ---------------------------------------------------------------- 入口
if [ "${TMP_HYGIENE_LIBRARY_ONLY:-0}" != "1" ]; then
  case "${1:-}" in
    --status)  shift; cmd_status "$@" ;;
    --sweep)
      _hy_tmux=0
      for _hy_arg in "$@"; do [ "$_hy_arg" = "--tmux-sockets" ] && _hy_tmux=1; done
      if [ "$_hy_tmux" = "1" ] && [ -f "$SELF_DIR/tmp-hygiene-checks.sh" ]; then
        exec bash "$SELF_DIR/tmp-hygiene-checks.sh" "$@"
      fi
      shift; cmd_sweep "$@" ;;
    --lint|--docs-check|--self-test)
      if [ -f "$SELF_DIR/tmp-hygiene-checks.sh" ]; then
        exec bash "$SELF_DIR/tmp-hygiene-checks.sh" "$@"
      fi
      printf 'tmp-hygiene: %s 只属同版本维护源码，普通安装不运行维护检查。\n' "$1" >&2
      printf '  从同版本源码运行：bash skills/teamsmith/tests/tmp-hygiene-checks.sh %s\n' "$1" >&2
      exit 2 ;;
    -h|--help|"") _usage ;;
    *) printf 'tmp-hygiene: 不认识的参数 [%s]\n' "$1" >&2; _usage >&2; exit 2 ;;
  esac
fi
