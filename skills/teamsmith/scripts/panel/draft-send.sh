#!/usr/bin/env bash
# teamsmith · panel send bridge (pulse-console B2)
#
#   bash scripts/panel/draft-send.sh <draft-file> [extra args to `team draft send`...]
#
# Why this exists: `team draft send` reports its machine outcome in the shell variables
# `TEAM_SEND_OUTCOME` / `TEAM_OUTBOX_RESULT`, which a caller cannot read across a process boundary
# — and the console's receipt contract forbids parsing the human prose (`✓ draft：已确认送达 …`)
# that the CLI prints next to them. The bridge therefore runs the **same guarded send function**
# in its own shell and prints exactly one machine line:
#
#   rc=<n> outcome=<token> result=<token>
#
# `outcome` is `TEAM_SEND_OUTCOME` (delivered|queued|forced|unknown-sent|duplicate|offline|…),
# `result` is the finer `TEAM_OUTBOX_RESULT` (delivered|held|busy|queued|offline|terminal|skip).
# The prose goes to stderr unchanged so the console can show it as the receipt's detail.
#
# The bridge is panel code on purpose: it lives under `scripts/panel/**` and changes nothing in
# the CLI's own files. If the CLI ever grows a machine-readable send output (the `[v1.1]`
# `team draft send --json`), this bridge is the one file that goes away.
set -uo pipefail

self="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
skill="$(cd -P "$self/../.." && pwd)"
# P309: the temp root comes from the one resolver (no second `${TMPDIR:-/tmp}` here)
# shellcheck source=../lib/common.sh
. "$skill/scripts/lib/common.sh"
emit() { printf 'rc=%s outcome=%s result=%s\n' "${1:-1}" "${TEAM_SEND_OUTCOME:-}" "${TEAM_OUTBOX_RESULT:-}"; }

# 草稿参数始终直接沿用脚本原始位置参数 $1（其余参数沿用 ${@:2}）：不转存为普通全局 file 以免被加载配置里的
# 同名 file 赋值覆盖，也不把 file 设为只读以免让合法写有 file 变量的配置脚本失效。
if [ -z "${1:-}" ] || [ ! -f "${1:-}" ]; then
  printf 'draft-send: 草稿文件不存在（%s）\n' "${1:--}" >&2
  emit 2
  exit 2
fi

# P309: the resolved root is only *ours* to create on the default leg; an explicit root that is
# unusable fails loudly instead of sending through some other directory.
if ! team_tmp_root_prepare >/dev/null 2>&1; then
  printf 'draft-send: 临时根不可用（%s）\n' "$(team_tmp_root 2>/dev/null || printf '?')" >&2
  emit 2
  exit 2
fi
# 创建临时日志之前先用 Bash 动态分配原 stdout/stderr fd，成功后立即 readonly（不可被 source 同名变量覆盖，且不是函数局部变量，
# 退出时不依赖已返回栈帧）；保存失败发生在建日志之前，直接报错并 emit 2 退出，无临时文件需清理。
ds_out_fd="" ; ds_err_fd=""
if ! exec {ds_out_fd}>&1 {ds_err_fd}>&2; then
  printf 'draft-send: 保存原输出描述符失败\n' >&2
  emit 2
  exit 2
fi
readonly ds_out_fd ds_err_fd

ds_tmp="$(mktemp "$(team_tmp_root)/.teamsmith-panel-draft-send.XXXXXX")" || { printf 'draft-send: 临时日志创建失败\n' >&2; emit 2; exit 2; }
if [ -z "$ds_tmp" ] || [ ! -f "$ds_tmp" ]; then printf 'draft-send: 临时日志未成功创建\n' >&2; emit 2; [ -z "$ds_tmp" ] || rm -f -- "$ds_tmp"; exit 2; fi
readonly _DS_LOG_PATH="$ds_tmp"

# 唯一清理实现：只删本次创建的临时日志；删除失败向原 stderr 报错但不改写原退出码。
_ds_clean_log() {
  if rm -f -- "$_DS_LOG_PATH"; then return 0; fi
  printf 'draft-send: 清理本次临时日志失败（%s）\n' "$_DS_LOG_PATH" >&"$ds_err_fd"
  return 1
}

# 建日志后安装单一全程 EXIT trap，直到进程结束不撤：覆盖 load 的 set -e 中止、team_die 的 exit（如空白草稿）、正常 exit。
# 所有路径统一在这里回传一次原日志（写原 stderr，不写回日志自己）、输出唯一机器行（写原 stdout）并做一次清理；
# 不设完成开关、不在正常尾部重复回传或清理。set -e 退出时重定向尚未撤销，所以必须用保存的 ds_out_fd/ds_err_fd。
trap '
  _ds_rc=$?
  set +e   # 有说明：先保存原退出码再关 errexit，确保回传与清理都执行完；最终按原故障/投递状态退出
  cat -- "$_DS_LOG_PATH" >&"$ds_err_fd" || printf "draft-send: 回传本次临时日志失败\n" >&"$ds_err_fd"
  emit "$_ds_rc" >&"$ds_out_fd"
  if ! _ds_clean_log; then :; fi   # 有说明：清理失败已在函数内报错，不改写原退出码
  exit "$_ds_rc"
' EXIT

TEAM_SKILL_DIR="${TEAM_SKILL_DIR:-$skill}"; export TEAM_SKILL_DIR
TEAM_CLI="${TEAM_CLI:-team}"; export TEAM_CLI

rc=0
. "$skill/scripts/lib/common.sh" >>"$_DS_LOG_PATH" 2>&1 || rc=$?
if [ "$rc" = "0" ]; then
  for f in "$skill"/scripts/lib/cmd-*.sh; do
    # shellcheck disable=SC1090
    . "$f" >>"$_DS_LOG_PATH" 2>&1 || rc=$?
    [ "$rc" = "0" ] || break
  done
fi
if [ "$rc" = "0" ]; then
  team_identity_resolve >>"$_DS_LOG_PATH" 2>&1 || true
  # 同一 shell 内开 -e 裸调 team_load_config（不在 || 或 if 左侧）：配置中途导入失败立即停，由全程 EXIT trap 统一回传与清理。
  ds_had_e=0; case $- in *e*) ds_had_e=1 ;; esac
  set -e
  team_load_config >>"$_DS_LOG_PATH" 2>&1
  if [ "$ds_had_e" = "0" ]; then set +e; fi
  rc=0
fi
# M40：身份冲突（继承了别的项目的 TEAM_* 身份）→ 拒绝投递 —— 否则草稿会进错项目的队列。
# 身份本身已经按 cwd（= 面板的 root）解析，告警也写进同一个日志，由调用方原样展示。
if [ "$rc" = "0" ]; then
  team_identity_gate draft >>"$_DS_LOG_PATH" 2>&1 || rc=$?
fi
if [ "$rc" = "0" ]; then
  # The CLI's own command handler (`team draft send`), one layer below the `team` wrapper's arg
  # parsing: same dispatch, same guarded path, but the outcome variables stay readable here.
  team_cmd_draft send "$1" "${@:2}" >>"$_DS_LOG_PATH" 2>&1 || rc=$?
fi

exit "$rc"
