#!/usr/bin/env bash
# gate-lock.sh — 门禁共享锁的**记录格式**与它的唯一读写实现（change: gate-lock-hygiene · 实现：P281）
#
# 被 `tests/smoke.sh` 与 `scripts/lib/cmd-review.sh` source（两者共用同一份实现；格式常量只在这里
# 定义一次）。契约文本在 `openspec/specs/verification/spec.md`：
#   * The gate lock's holder record names its kind, its owner, its elapsed time and its bound
#   * A nested run does not queue on the machine lock, and its work stays inside the section that spawned it
#   * The hard timeout covers the gate run, not the queue（排队上限跟随持有者心跳）
#
# 两个位置、一个写者规则：
#   `<lock>.holder`            只有**真的持有 flock 的那个进程**写它、也只有它删它（收尾时）。
#   `<lock>.runs/<pid>.run`    **每个**参与的运行登记自己的一条（顶层与嵌套），退出时删自己那条。
# 为什么不是单文件追加：多个运行同时写同一个文件会互相覆写/删除（EXP1 的病）；每运行一条文件天然
# 无竞争，等待者 glob 一次读全。
#
# 记录格式（两处同形，制表符分隔；**值里不许有空白**，解析按空白切）：
#   <ISO-8601>  pid=<pid>  start=<进程 starttime>  cmd=<命令名>  kind=<top|nested>
#   agent=<席位>  worktree=<绝对路径>  started=<epoch>  expected=<Σband_s>  bound=<Σbudget_s>
#   sections=<段数>  no_lock=<0|1>  ancestor=<pid|->  heartbeat=<section-guard 心跳路径|->
#   lock_identity=<fd|path|->  lock_dev_ino=<dev:ino|->   （P287：持有者记下自己握的那把锁的身份）
# 旧形状（`<ISO> pid=<pid> cmd=<...>`，空格分隔）照旧可读：缺的字段按「不知道」处理（打印 `?`，
# 不编）。`start` 是进程 starttime —— pid 复用安全的判据（`pid` 活着且 starttime 仍是那一次才算它）。
#
# 读取：glob + pid/starttime 过滤。已死但没清掉的条目打印 `stale` 并**忽略**（等待者不去删别人的
# 文件：一处误判就可能删掉别人正在跑的东西）。席位/工作树按 `team notify` 发送者的同一条规则
# （运行时目录，名册拼写优先，**不取窗口名**；推导本体是 common.sh 的 team_seat_from_paths，只此
# 一份 —— 本库只供给 git 上下文）；解析不出来就写 `?`——如实说不知道（记录必须写成功）。
#
# `/proc` 只用于 pid 复用安全与祖辈证明：没有 `/proc` → 证明不成立 → fail closed（一律按顶层）。

GATE_LOCK_LIB=1

# ---------------------------------------------------------------- 时间 / 进程
gate_lock_now() { date +%s; }

gate_lock_proc_start() { # <pid> → /proc/<pid>/stat 的 starttime（pid 复用安全的判据）
  local st; st="$(LC_ALL=C cat "/proc/$1/stat" 2>/dev/null)" || return 1
  st="${st##*\) }"; set -- $st
  [ -n "${20:-}" ] || return 1
  printf '%s\n' "${20}"
}

gate_lock_ppid() { # <pid> → ppid
  local st; st="$(LC_ALL=C cat "/proc/$1/stat" 2>/dev/null)" || return 1
  st="${st##*\) }"; set -- $st
  [ -n "${2:-}" ] || return 1
  printf '%s\n' "$2"
}

gate_lock_proc_zombie() { # <pid> → 0 = 存在且状态是 Z（僵尸：已经跑完了，只等被 wait 收尸）
  # 僵尸不持有任何东西。不认它会把「一次 SIGKILL 留下的僵尸记录」当成活着的持有者，
  # 于是后来的**合法**持有者会被 gate_lock_holder_claimable 挡在门外（记录永远写不上去）。
  local raw
  raw=""; { IFS= read -r raw < "/proc/$1/stat"; } 2>/dev/null || raw=""
  raw="${raw##*\) }"; case "${raw%% *}" in Z) return 0 ;; esac
  return 1
}

gate_lock_pid_alive() { # <pid> [<starttime>] → 0 = 活着（非僵尸）且（给了 starttime 时）还是那一次
  local pid="${1:-}" want="${2:-}" st
  case "$pid" in ''|*[!0-9]*) return 1 ;; esac
  [ "$pid" -gt 1 ] || return 1
  kill -0 "$pid" 2>/dev/null || return 1
  gate_lock_proc_zombie "$pid" && return 1
  if [ -n "$want" ]; then
    st="$(gate_lock_proc_start "$pid" 2>/dev/null || true)"
    [ "$st" = "$want" ] || return 1
  fi
  return 0
}

gate_lock_proc_tree_available() { [ -r /proc/self/stat ]; }

gate_lock_default_path() { # 默认锁路径（与 smoke.sh / cmd-review.sh 改动前的口径一致）
  printf '%s\n' "${TEAM_SMOKE_LOCK:-${TMPDIR:-/tmp}/teamsmith-smoke.lock}"
}

# ---------------------------------------------------------------- 项目验收锁 P(A)（scope-review-queue-by-project）
# P(A) 只按发起方所属 Git 仓库排队：解析已验证发起方仓库（TEAM_MAIN_ROOT）的 Git 公共目录物理路径，
# 在其下使用固定 `.teamsmith-review.lock`。主检出、linked/detached worktree 与物理目录别名共用；
# 独立 clone 不共用。不取 `--dir` 的仓库、不取 TEAM_PROJECT、不按 TMPDIR 选项目。
gate_lock_repo_common_dir() { # <dir> → Git 公共目录的物理路径（解析不出 → 非 0）
  local d="${1:-}" common
  [ -n "$d" ] || return 1
  # 预期故障：目录不是 Git 仓库或 git 无法解析路径 → 返回非 0，由调用方具名报告。
  common="$(git -C "$d" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || return 1
  [ -n "$common" ] || return 1
  ( cd -P "$common" 2>/dev/null && pwd -P ) || return 1
}

gate_lock_project_path() { # <Git 公共目录物理路径> → <common>/.teamsmith-review.lock
  printf '%s/.teamsmith-review.lock\n' "${1%/}"
}

# 取项目锁：单文件、单资源；在**本进程**里开 fd 6 并加 flock。
#   0 = 拿到；1 = 被另一个进程持有；2 = 没有 flock / 建不出来。
gate_lock_acquire_project() { # <path>
  local p="$1"
  command -v flock >/dev/null 2>&1 || return 2
  # 预期故障：锁文件/目录建不出来或打不开 → 2（让调用方打印可见降级），不吞成「已取得」。
  mkdir -p "$(dirname "$p")" 2>/dev/null || return 2
  { : >>"$p"; } 2>/dev/null || return 2
  { exec 6>>"$p"; } 2>/dev/null || return 2
  if ! flock -n 6 2>/dev/null; then
    # 正常处理：没抢到锁，关掉本次打开的 fd 6 再返回 1（余下参数/状态不改动）。
    { exec 6>&-; } 2>/dev/null || true
    return 1
  fi
  GATE_LOCK_PROJECT_PATH="$p"
  return 0
}

gate_lock_release_project() {
  # 正常处理：关闭可能已经关掉的 fd 6；关闭失败说明锁本就不在本进程，不影响释放结论。
  { exec 6>&-; } 2>/dev/null || true
  GATE_LOCK_PROJECT_PATH=""
  return 0
}

gate_lock_fd_link_of_pid_fd() { # <pid> <fd> → 描述符指向的路径（读不到 → 非 0）
  local l
  # 预期故障：进程已退出或 /proc 不可读（fd 不存在）→ 返回非 0，调用方视为无此证据。
  l="$(readlink "/proc/${1:-}/fd/${2:-}" 2>/dev/null)" || return 1
  [ -n "$l" ] || return 1
  printf '%s\n' "$l"
}

# <pid> <fd> → 0 = 该描述符的 fdinfo 里有一条 FLOCK 的实际锁记录
# （只打开文件没有 lock: 行；这是「真握着锁」与「只是把文件打开着」的区别）。
gate_lock_fdinfo_flock() { # <pid> <fd>
  local f="/proc/${1:-}/fdinfo/${2:-}" line
  [ -r "$f" ] || return 1
  while IFS= read -r line; do
    case "$line" in lock:*FLOCK*) return 0 ;; esac
  done < "$f"
  return 1
}

# <pid> <fd> <路径> <期望 dev:ino> → 0 = 那个进程确实在这个描述符上握着该文件对象的锁。
gate_lock_pid_holds_locked_fd() { # <pid> <fd> <path> <want_dev_ino>
  local pid="${1:-}" fd="${2:-}" p="${3:-}" want="${4:-}" link now
  [ -n "$pid" ] && [ -n "$fd" ] && [ -n "$p" ] && [ -n "$want" ] || return 1
  # 预期故障：描述符链接读不到 → 不能证明持有 → 返回 1（fail closed，不当作持锁）。
  link="$(gate_lock_fd_link_of_pid_fd "$pid" "$fd" 2>/dev/null)" || return 1
  case "$link" in "$p"|"$p (deleted)") ;; *) return 1 ;; esac
  now="$(gate_lock_fd_identity "$pid" "$fd")"
  [ "$now" = "$want" ] || return 1
  gate_lock_fdinfo_flock "$pid" "$fd"
}

# <pid> <路径> [<期望 dev:ino>] → 0 = 该进程某个描述符指向该路径、带期望身份且真的加着 FLOCK。
gate_lock_pid_locks_path() { # <pid> <path> [<want_dev_ino>]
  local pid="${1:-}" p="${2:-}" want="${3:-}" f link fd now
  [ -n "$pid" ] && [ -d "/proc/$pid/fd" ] || return 1
  for f in "/proc/$pid"/fd/*; do
    [ -L "$f" ] || [ -e "$f" ] || continue
    # 预期故障：遍历 /proc 时该 fd 恰好关闭（进程并发退出）→ 读不到就跳过这个 fd，继续找。
    link="$(readlink "$f" 2>/dev/null || true)"
    case "$link" in "$p"|"$p (deleted)") ;; *) continue ;; esac
    fd="${f##*/}"
    now="$(gate_lock_fd_identity "$pid" "$fd")"
    if [ -n "$want" ] && [ "$now" != "$want" ]; then continue; fi
    gate_lock_fdinfo_flock "$pid" "$fd" && return 0
  done
  return 1
}

# <路径> <fd> [<pid>] → "<fd|path>\t<dev:ino>"（与 gate_lock_claim_identity 同形，但针对指定 fd）
gate_lock_claim_identity_fd() { # <path> <fd> [<pid>]
  local p="$1" fd="$2" pid="${3:-$$}" ids link
  ids="$(gate_lock_fd_identity "$pid" "$fd")"
  # 正常处理：读不到链接时退到路径身份（lock_identity=path），并在记录里如实写种类。
  link="$(gate_lock_fd_link_of_pid_fd "$pid" "$fd" 2>/dev/null || true)"
  case "$link" in "$p"|"$p (deleted)") ;; *) link="" ;; esac
  if [ -n "$link" ] && [ -n "$ids" ] && [ "$ids" != "-" ]; then
    printf 'fd\t%s\n' "$ids"; return 0
  fi
  # 正常处理：路径也不在了就如实写 -（记录不许编造身份）。
  ids="$(gate_lock_path_identity "$p" 2>/dev/null || true)"
  printf 'path\t%s\n' "${ids:--}"
}

# ---------------------------------------------------------------- 伴生锁与身份（P287 · D1–D3）
# 两把锁、一个顺序（合同文本在 openspec/specs/verification：*The gate's lock is identified, and losing
# it stops the run loudly*）：
#   ① **发布路径** `<pub>`（默认 `${TMPDIR:-/tmp}/teamsmith-smoke.lock`）—— **兼容声明**：P287 之前的
#      写入者只认这一把。先取它、后取伴生锁；文件不存在就建（旧写入者也是这么建的），**永不 unlink**。
#   ② **伴生锁** `<pub 同目录>/.<pub basename>.machine` —— **运行互斥**：本变更之后互斥**实际落在**它
#      上面。点开头，于是别人的 `rm -rf /tmp/teamsmith-smoke.*` 前缀 glob 够不着它（D184 的事故形状）。
# 身份：持锁进程**自己的**描述符身份（`stat -L /proc/<持有者>/fd/<n>` 的 `dev:ino`）——只有持有那个 fd
# 的进程（或读得到它 /proc 的同 uid 进程）读得到；读不到时退回「解析路径」的身份，并**如实写**是哪一种
# （`lock_identity=fd|path`）。design §4 D3：首选「取锁的那个进程自己握着 fd」，取锁瞬间的替换窗口
# （flock 开文件与 stat 之间）因此关掉。
gate_lock_companion_path() { # <发布路径> → 伴生锁路径（同行同目录、basename + `.machine`、点开头）
  local pub="$1" dir base
  dir="$(dirname "$pub")"; base="$(basename "$pub")"
  printf '%s/.%s.machine\n' "$dir" "$base"
}

GATE_LOCK_PUB_FD=8            # 发布路径（兼容声明）的 fd
GATE_LOCK_FD=9                # 伴生锁（运行互斥）的 fd
GATE_LOCK_PROJECT_FD=6        # 项目验收锁 P(A) 的 fd（与 M 的 8/9、状态目录的 7 不同）
GATE_LOCK_STATE_FD=7          # review 本次运行状态目录的 fd

# <路径> → dev:ino（读不到 → 非 0）。GNU stat 优先，BSD/macOS 兜底（仓里既有写法）。
gate_lock_path_identity() {
  stat -c '%d:%i' "$1" 2>/dev/null || stat -f '%d:%i' "$1" 2>/dev/null
}

# <路径> → mtime 的 epoch 秒（读不到 → 非 0）。同一个两平台写法：心跳是 mtime，内容不必解析。
gate_lock_path_mtime() {
  stat -c '%Y' "$1" 2>/dev/null || stat -f '%m' "$1" 2>/dev/null
}

# <pid> <路径> → "<fd>\t<link>"：该进程第一个指向 <路径>（或 "<路径> (deleted)"）的描述符
gate_lock_fd_of_pid() {
  local pid="${1:-}" p="$2" f l
  [ -n "$pid" ] || return 1
  [ -d "/proc/$pid/fd" ] || return 1
  for f in "/proc/$pid"/fd/*; do
    [ -L "$f" ] || [ -e "$f" ] || continue
    l="$(readlink "$f" 2>/dev/null || true)"
    case "$l" in "$p"|"$p (deleted)") printf '%s\t%s\n' "${f##*/}" "$l"; return 0 ;; esac
  done
  return 1
}

# <pid> <路径> <期望 dev:ino> → 0 = 那个进程确实握着一个指向该路径、且身份等于期望值的描述符。
# 判据是**它的 /proc 里真有那个 fd**（不是「它自称」——环境变量里的 pid/身份单独不作数）。
gate_lock_pid_holds_path() {
  local pid="${1:-}" p="$2" want="${3:-}" l fd now
  [ -n "$pid" ] && [ -n "$want" ] || return 1
  l="$(gate_lock_fd_of_pid "$pid" "$p" 2>/dev/null)" || return 1
  fd="${l%%$'\t'*}"
  now="$(gate_lock_fd_identity "$pid" "$fd")"
  # 结尾必须显式 return（不能以 `&&` 链收尾：set -e 的调用方会静默退出；§0c 静态检查会红）
  if [ -n "$now" ] && [ "$now" = "$want" ]; then return 0; fi
  return 1
}

# <pid> <fd> → 那个描述符指向的 inode 的 dev:ino（文件被 unlink 也读得到）
gate_lock_fd_identity() {
  stat -Lc '%d:%i' "/proc/${1:-}/fd/${2:-}" 2>/dev/null || printf -- '-'
}

# 取两把锁（**在本进程里**开 fd、加锁；顺序固定：发布路径 → 伴生锁）。GATE_LOCK_COMPANION 设好。
#   0 = 两把都拿到（fd 8 = 发布路径，fd 9 = 伴生锁）
#   1 = 发布路径被别人持有（旧的写入者，或另一个本版本运行）
#   3 = 伴生锁被别人持有
#   2 = 建不出来 / 没有 flock
# 为什么不用 `flock --close` 包一层：本进程自己握着 fd，才能从**持有者**的描述符读到真身份；而跑套件
# 的是本进程的**子进程**，用 `8>&- 9>&-` 把这两个 fd 关掉 —— 子孙（夹具留下的后台进程）不会继承锁
# fd，运行退出即释放（M23 的「漏锁」教训在这里是构造性关掉的）。
gate_lock_release_pair() { # 关闭本进程持有的 8/9（释放锁；锁文件永不 unlink）
  # 正常处理：关闭可能未打开的 8/9；失败只说明该 fd 本就不在本进程，不影响锁释放结论。
  { exec 8>&-; } 2>/dev/null || true
  { exec 9>&-; } 2>/dev/null || true
  GATE_LOCK_COMPANION=""
  return 0
}

gate_lock_acquire_pair() {
  local pub="$1" comp
  comp="$(gate_lock_companion_path "$pub")"
  # 注意：`exec … 2>/dev/null` 会把**本 shell 的 stderr** 永久改成 /dev/null（exec 的重定向作用于
  # shell 本身）—— 实测过一次：静默吃掉后面所有的诊断与点名行。要静默就用**花括号组**（临时重定向）。
  mkdir -p "$(dirname "$pub")" 2>/dev/null || return 2
  : >>"$pub" 2>/dev/null || true
  { exec 8>>"$pub"; } 2>/dev/null || return 2
  if ! flock -n 8 2>/dev/null; then { exec 8>&-; } 2>/dev/null || true; return 1; fi
  mkdir -p "$(dirname "$comp")" 2>/dev/null || { { exec 8>&-; } 2>/dev/null || true; return 2; }
  { exec 9>>"$comp"; } 2>/dev/null || { { exec 8>&-; } 2>/dev/null || true; return 2; }
  if ! flock -n 9 2>/dev/null; then
    { exec 9>&-; } 2>/dev/null || true; { exec 8>&-; } 2>/dev/null || true; return 3
  fi
  GATE_LOCK_COMPANION="$comp"
  return 0
}

# 上面那把锁的**身份**：打印 "<fd|path>\t<dev:ino>"。读得到持有者（本进程）的描述符就用 `fd`+那个
# inode；读不到（没有 /proc / 描述符已经不在）就用解析路径的身份。两个值都读不到 → "-\t-"。
gate_lock_claim_identity() { # <伴生锁> [<pid>]
  local comp="$1" pid="${2:-$$}" ids
  ids="$(gate_lock_fd_identity "$pid" "$GATE_LOCK_FD")"
  if [ -n "$ids" ] && [ "$ids" != "-" ] && gate_lock_fd_of_pid "$pid" "$comp" >/dev/null 2>&1; then
    printf 'fd\t%s\n' "$ids"; return 0
  fi
  ids="$(gate_lock_path_identity "$comp" 2>/dev/null || true)"
  printf 'path\t%s\n' "${ids:--}"
}

# 守卫探针：<路径> <身份种类> <dev:ino> <持有者 pid> → "ok" ｜ "gone<TAB>为什么" ｜ "replaced<TAB>期望<TAB>实测"
# 判定（design §4/§5 + 合同的两条文案）：
#   * 先从**持有它的那个进程**读描述符（那才是「我持有的那个文件」）；描述符被 unlink 时读出来的
#     dev:ino 仍是那个孤儿 inode，readlink 带 ` (deleted)`；
#   * 再看路径现在是谁：
#       路径存在且 == 持有者的 inode            → ok（互斥完好）
#       路径存在但 != 持有者的 inode            → replaced（**删了又建**与 **mv 覆盖**都落在这条；
#                                                 期望 = 我持有的，实测 = 路径上的）
#       路径不存在且描述符已 deleted            → gone（被外部删除，没有重建）
#       读不到描述符（身份是 path / 持有者已退）→ 只看路径：不存在 → gone；inode 不同 → replaced
gate_lock_snapshot() {
  local p="$1" ident="${2:-fd}" want="${3:-}" hpid="${4:-}" l fd now path_ino= path_ok=0
  if [ -e "$p" ] || [ -L "$p" ]; then
    path_ok=1; path_ino="$(gate_lock_path_identity "$p" 2>/dev/null || true)"
  fi
  if [ -n "$hpid" ] && [ "$ident" = "fd" ]; then
    if l="$(gate_lock_fd_of_pid "$hpid" "$p" 2>/dev/null)"; then
      fd="${l%%$'\t'*}"; now="$(gate_lock_fd_identity "$hpid" "$fd")"
      if [ "$path_ok" = "1" ] && [ -n "$path_ino" ] && [ "$path_ino" = "$now" ]; then return 0; fi
      if [ "$path_ok" = "1" ]; then
        printf 'replaced\t%s\t%s\n' "${now:--}" "${path_ino:--}"; return 0
      fi
      case "${l#*$'\t'}" in
        "$p (deleted)") printf 'gone\t%s\n' "持有者（pid=$hpid）握着的 inode 已被外部 unlink，路径上没有重建"; return 0 ;;
      esac
      printf 'gone\t%s\n' "锁文件已不在（持有者 pid=$hpid 的描述符也没了）"; return 0
    fi
    if ! kill -0 "$hpid" 2>/dev/null; then
      printf 'gone\t%s\n' "持有者进程 pid=$hpid 已退出（锁随之释放）"; return 0
    fi
  fi
  if [ "$path_ok" != "1" ]; then printf 'gone\t%s\n' "路径上的文件已不在"; return 0; fi
  if [ -n "$want" ] && [ "$path_ino" = "$want" ]; then return 0; fi
  printf 'replaced\t%s\t%s\n' "${want:--}" "${path_ino:--}"
  return 0
}

# 入场检查（design §6）：拿到锁之后、跑套件之前 —— 读伴生锁边上的**活登记**，若有一条 top 登记记着
# **另一个身份**，说明互斥已经断了（旧持有者还活着，但路径上已经是另一个 inode）。打印一行；空 = 干净。
#   <comp> <我的 dev:ino> <我自己的 pid> <我的祖先 pid 名单（空格分隔）>
gate_lock_entry_conflict() {
  local comp="$1" mine="$2" me="${3:-$$}" chain=" ${4:-} " f pid st got who
  # 返回：0 = 干净；1 = 已知互斥冲突（另一个活登记记着不同身份）；2 = 读取故障（参数缺失/记录不可读）。
  if [ -z "$comp" ] || [ -z "$mine" ] || [ -z "$me" ]; then
    printf '入场检查读取故障：缺少锁记录位置或当前锁身份（comp=%s mine=%s me=%s）\n' "${comp:--}" "${mine:--}" "${me:--}"
    return 2
  fi
  if [ -e "$(gate_lock_holder_file "$comp")" ] && [ ! -f "$(gate_lock_holder_file "$comp")" ]; then
    printf '入场检查读取故障：锁持有者记录不是普通文件 %s\n' "$(gate_lock_holder_file "$comp")"
    return 2
  fi
  for f in "$(gate_lock_holder_file "$comp")" "$(gate_lock_runs_dir "$comp")"/*.run; do
    [ -e "$f" ] || continue
    if [ ! -r "$f" ]; then
      printf '入场检查读取故障：读不到锁记录 %s\n' "$f"
      return 2
    fi
    [ -f "$f" ] || continue
    gate_lock_record_live "$f" || continue
    pid="$(gate_lock_record_get "$f" pid)"
    [ -n "$pid" ] || continue
    [ "$pid" = "$me" ] && continue
    case "$chain" in *" $pid "*) continue ;; esac          # 我的祖辈（同一套运行的持有者）
    case "$(gate_lock_record_get "$f" kind)" in top|'') ;; *) continue ;; esac
    got="$(gate_lock_record_get "$f" lock_dev_ino)"
    case "$got" in ''|'-') continue ;; esac                # 没记身份的老记录不参与判定
    [ "$got" = "$mine" ] && continue
    who="$(gate_lock_describe_one "$f")"
    printf '另一个活着的运行登记着**另一个身份**（%s）：它的 dev:ino=%s，路径上现在是 %s —— 互斥已断\n' \
      "$who" "$got" "${mine:--}"
    return 1
  done
  return 0
}

# 伙伴记录：读锁记录时优先**伴生锁**边上那份（本版本写的），退回这条路径自己的（P287 之前的写入者
# 写在 <published>.holder）。返回实际用的路径；空 = 两边都没有可用记录。
gate_lock_record_source() { # <发布路径> → 打印 "<记录路径>\t<current|legacy|->"
  local pub="$1" comp ch ph comp_any=0 pub_any=0
  comp="$(gate_lock_companion_path "$pub")"
  ch="$(gate_lock_holder_file "$comp")"; ph="$(gate_lock_holder_file "$pub")"
  if [ -s "$ch" ] || compgen -G "$(gate_lock_runs_dir "$comp")/*.run" >/dev/null 2>&1; then comp_any=1; fi
  if [ -s "$ph" ] || compgen -G "$(gate_lock_runs_dir "$pub")/*.run" >/dev/null 2>&1; then pub_any=1; fi
  # ① **活着的**持有者记录优先（本版本写在伴生锁边上；P287 之前的写入者写在发布路径边上）——
  #    不然一条陈旧记录会遮住正在挡着你的那个持有者（实测：34② 的上限与 34⑦ 的点名都被带偏）。
  if [ -s "$ch" ] && gate_lock_record_live "$ch"; then printf '%s\tcurrent\n' "$comp"; return 0; fi
  if [ -s "$ph" ] && gate_lock_record_live "$ph"; then printf '%s\tlegacy\n' "$pub"; return 0; fi
  # ② 没有活记录：谁有东西就报谁（陈旧记录仍会被打印成「陈旧记录」并忽略），发布路径那条优先
  #    —— 它是旧写入者（与 P281 时代的夹具）写的地方。
  if [ "$pub_any" = "1" ]; then printf '%s\tlegacy\n' "$pub"; return 0; fi
  if [ "$comp_any" = "1" ]; then printf '%s\tcurrent\n' "$comp"; return 0; fi
  printf '\t-\n'
}

# ---------------------------------------------------------------- marker（「我真的是持有者」的证据）
# `flock` 的包装进程在**拿到锁之后**写一行 `<epoch> <pid>`：pid 就是被 exec 起来的那次运行的 pid。
# 这是「本进程就是 flock 的持有者」的唯一证据 —— 环境标记（SMOKE_LOCK_WRAPPED）会被子孙继承，
# 所以它只配当线索，不配当证明（EXP1：带标记的嵌套运行覆写并删掉了真持有者的记录）。
gate_lock_marker_write() { # <marker> <pid>
  printf '%s %s\n' "$(gate_lock_now)" "$2" > "$1" 2>/dev/null || true
}
gate_lock_marker_pid() { # <marker> → 记的 pid（旧形状只有 epoch / 读不到 → 空）
  local line; line="$(head -1 "$1" 2>/dev/null || true)"
  case "$line" in *' '*) printf '%s\n' "${line##* }" ;; *) printf '\n' ;; esac
}
gate_lock_marker_epoch() { # <marker> → 记的 epoch（读不到 → 空）
  local line; line="$(head -1 "$1" 2>/dev/null || true)"
  printf '%s\n' "${line%% *}"
}

# ---------------------------------------------------------------- 记录：写
gate_lock_record_write() { # <file> <pid> <kind> <cmd> <agent> <worktree> <started> <expected> <bound> <sections> <no_lock> <ancestor> <heartbeat> [<identity> <dev:ino> [<role>]]
  local f="$1" pid="$2" kind="$3" cmd="$4" agent="$5" wt="$6" started="$7" \
        expected="$8" bound="$9" sections="${10}" no_lock="${11}" ancestor="${12}" hb="${13}" \
        ident="${14:--}" dino="${15:--}" role="${16:-suite}"
  local st tmp; st="$(gate_lock_proc_start "$pid" 2>/dev/null || true)"; [ -n "$st" ] || st="-"
  case "$ident" in ''|fd|path) ;; *) ident="-" ;; esac
  case "$dino" in ''|*[!0-9:]*) dino="-" ;; esac
  case "$role" in project|suite|perf) ;; *) role="suite" ;; esac
  mkdir -p "$(dirname "$f")" 2>/dev/null || true
  tmp="$f.$$.tmp"
  # 原子写：读的人要么看到旧的一条完整的，要么看到新的一条完整的，不会看到半行
  # P287：末两个字段 = 我持有的那把锁的身份（`lock_identity=fd|path` + `lock_dev_ino=<dev:ino>`）；
  # 不持有锁的运行（嵌套 / no_lock）**如实写 `-`**（合同：记不下来就不许编）。
  # scope-review-queue-by-project：追加 `role=project|suite|perf` —— 记录与相邻的真实锁共同证明角色。
  if printf '%s\tpid=%s\tstart=%s\tcmd=%s\tkind=%s\tagent=%s\tworktree=%s\tstarted=%s\texpected=%s\tbound=%s\tsections=%s\tno_lock=%s\tancestor=%s\theartbeat=%s\tlock_identity=%s\tlock_dev_ino=%s\trole=%s\n' \
      "$(date -Is)" "$pid" "$st" "$cmd" "$kind" "$agent" "$wt" "$started" \
      "$expected" "$bound" "$sections" "$no_lock" "$ancestor" "$hb" "$ident" "$dino" "$role" > "$tmp" 2>/dev/null; then
    mv -f "$tmp" "$f" 2>/dev/null || rm -f "$tmp" 2>/dev/null || true
  else
    rm -f "$tmp" 2>/dev/null || true
  fi
  return 0
}

gate_lock_holder_file() { printf '%s\n' "$1.holder"; }
gate_lock_runs_dir()    { printf '%s\n' "$1.runs"; }
gate_lock_run_file()    { printf '%s\n' "$1.runs/$2.run"; }

gate_lock_write_holder() { # <lock> <pid> …（字段同 gate_lock_record_write）
  local lock="$1"; shift
  gate_lock_record_write "$(gate_lock_holder_file "$lock")" "$@"
}
gate_lock_register_run() { # <lock> <pid> …（字段同 gate_lock_record_write）
  local lock="$1"; shift
  mkdir -p "$(gate_lock_runs_dir "$lock")" 2>/dev/null || true
  gate_lock_record_write "$(gate_lock_run_file "$lock" "$1")" "$@"
}
gate_lock_remove_holder() { rm -f "$(gate_lock_holder_file "$1")" 2>/dev/null || true; }
gate_lock_remove_run()    { rm -f "$(gate_lock_run_file "$1" "$2")" 2>/dev/null || true; }

# 持有者记录的写权（返修轮次 1 · F4）：记录里**活着的 pid** 是唯一不可继承的证明。
# `SMOKE_LOCK_MARKER` 只是一条环境里的路径，一个继承了它的后代可以改写那个文件、把自己的 pid 填进去
# ——「自述是持有者」于是变成自证。这里在**写之前**再问一句：记录现在是谁的？
#   没有记录 / 空 / 缺 pid（旧形状）→ 可以写（不猜，不把「读不到」当拒绝）；
#   记录就是我（重入）              → 可以写；
#   记录是别人但已不活（pid 死了 / 僵尸 / pid 复用后 starttime 不符）→ 陈旧，可以接管；
#   记录是另一个**活着的**进程      → 不许写、也不许删（真持有者的记录只由它自己删）。
gate_lock_holder_claimable() { # <lock> <pid> → 0 = 可以写/删 <lock>.holder
  local lock="$1" pid="${2:-$$}" f rp
  f="$(gate_lock_holder_file "$lock")"
  [ -s "$f" ] || return 0
  rp="$(gate_lock_record_get "$f" pid)"
  [ -n "$rp" ] || return 0
  [ "$rp" = "$pid" ] && return 0
  gate_lock_record_live "$f" && return 1
  return 0
}

# ---------------------------------------------------------------- 记录：读
gate_lock_record_get() { # <file> <key> → 值（缺 → 空）
  local f="$1" k="$2" line field
  line="$(head -1 "$f" 2>/dev/null || true)"
  [ -n "$line" ] || return 0
  # 新记录按制表符分字段：cmd=team review T1.1 这类值必须完整保留（不能把空格当字段边界）。
  # 旧记录是空格分隔的 `<ISO> pid=… cmd=…`：没有制表符时退回逐词读取，保持旧版兼容。
  case "$line" in
    *$'\t'*)
      local IFS=$'\t'
      for field in $line; do
        case "$field" in "$k="*) printf '%s\n' "${field#"$k="}"; return 0 ;; esac
      done
      return 0 ;;
  esac
  for field in $line; do
    case "$field" in "$k="*) printf '%s\n' "${field#"$k="}"; return 0 ;; esac
  done
  return 0
}

# 祖辈的 section-guard 心跳（返修轮次 1 · F1）：沿着**已证明的祖辈 pid** 去读它记录里公布的
# `heartbeat=`。证明成功时手里就有那个 pid，所以这正是「读记录」而不是「读环境里的一个变量」——
# 套件自己的夹具会清掉环境变量，那时今日的实现会**无声**退回自己的表预算（V43 的 F1）。
# 只认**活着的那一条**（pid 相符且 gate_lock_record_live），读不到 → 非 0（调用方按自己的表预算走，
# 并且必须把这次退回打出来）。
gate_lock_heartbeat_of_pid() { # <lock> <pid> → 该 pid 记录里公布的 heartbeat 路径（无 → 非 0）
  local lock="$1" pid="${2:-}" f rp hb
  [ -n "$pid" ] || return 1
  for f in "$(gate_lock_holder_file "$lock")" "$(gate_lock_runs_dir "$lock")"/*.run; do
    [ -f "$f" ] || continue
    rp="$(gate_lock_record_get "$f" pid)"
    [ "$rp" = "$pid" ] || continue
    gate_lock_record_live "$f" || continue
    hb="$(gate_lock_record_get "$f" heartbeat)"
    case "$hb" in ''|'-') return 1 ;; esac
    printf '%s\n' "$hb"; return 0
  done
  return 1
}

gate_lock_record_live() { # <file> → 0 = pid 活着且 starttime 相符（没记 start 时只看活着）
  local f="$1" pid st
  pid="$(gate_lock_record_get "$f" pid)"; st="$(gate_lock_record_get "$f" start)"
  [ -n "$pid" ] || return 1
  case "$st" in ''|'-') st="" ;; esac
  gate_lock_pid_alive "$pid" "$st"
}

gate_lock_record_role() { # <file> → project|suite|perf（新字段优先；旧记录按 cmd 识别性能记录）
  local f="$1" r c
  r="$(gate_lock_record_get "$f" role)"
  case "$r" in project|suite|perf) printf '%s\n' "$r"; return 0 ;; esac
  c="$(gate_lock_record_get "$f" cmd)"
  case "$c" in perf.sh|'team perf'*|'team perf') printf 'perf\n'; return 0 ;; esac
  printf 'suite\n'
}

gate_lock_record_matches_pid() { # <file> <pid> <starttime> → 0 = 记录活着且 pid/starttime 相符
  local f="$1" pid="${2:-}" start="${3:-}" rs
  [ -f "$f" ] || return 1
  [ -n "$pid" ] && [ -n "$start" ] || return 1
  [ "$(gate_lock_record_get "$f" pid)" = "$pid" ] || return 1
  rs="$(gate_lock_record_get "$f" start)"
  case "$rs" in ''|'-') return 1 ;; esac
  [ "$rs" = "$start" ] || return 1
  gate_lock_pid_alive "$pid" "$start"
}

gate_lock_describe_one() { # <file> → 一个内联片段（缺的字段打 `?`，不编）
  local f="$1" kind pid cmd agent wt started expected bound age="?" now nolock="" rolepart="" role
  kind="$(gate_lock_record_get "$f" kind)";   pid="$(gate_lock_record_get "$f" pid)"
  cmd="$(gate_lock_record_get "$f" cmd)";     agent="$(gate_lock_record_get "$f" agent)"
  wt="$(gate_lock_record_get "$f" worktree)"; started="$(gate_lock_record_get "$f" started)"
  expected="$(gate_lock_record_get "$f" expected)"; bound="$(gate_lock_record_get "$f" bound)"
  role="$(gate_lock_record_get "$f" role)"
  [ -n "$role" ] && rolepart=" role=$role"
  case "$started" in ''|'-'|*[!0-9]*) ;; *)
    now="$(gate_lock_now)"; age=$(( now - started )); [ "$age" -lt 0 ] && age=0 ;;
  esac
  # 残余窗口（TEAM_SMOKE_NO_LOCK / 没有 flock / FAST）在记录里是 no_lock=1，等待者要能看见它 ——
  # 只在**它是 1** 时打出来（0 的运行不加噪音，行里的字段照旧可逐项断言）。
  [ "$(gate_lock_record_get "$f" no_lock)" = "1" ] && nolock=" no_lock=1"
  # P287：P287 之前的写入者只写 `<ISO> pid=… cmd=…`（没有 kind/席位/上限/身份）—— 有多少字段打多少，
  # 缺的写 `?`，并**标出来**是旧版本的记录（绝不印「持有者未知」）。
  local ver=""
  [ -z "$kind" ] && ver=" version=legacy"    # 旧写入者的记录没有 kind —— 有多少字段打多少，并标出来
  printf 'kind=%s pid=%s cmd=%s agent=%s worktree=%s 已跑 %ss expected=%s bound=%s%s%s%s' \
    "${kind:-?}" "${pid:-?}" "${cmd:-?}" "${agent:-?}" "${wt:-?}" "$age" "${expected:-?}" "${bound:-?}" "$nolock" "$ver" "$rolepart"
}

# <发布路径> → 一行：优先伴生锁边上的记录（本版本）；没有就退回发布路径自己的（旧写入者，标 legacy）
gate_lock_describe_pair() {
  local pub="$1" src kind
  IFS=$'\t' read -r src kind < <(gate_lock_record_source "$pub")
  if [ -z "$src" ]; then printf '持有者未知\n'; return 0; fi
  gate_lock_describe "$src"
}

# <发布路径> <wait> → gate_lock_patience 的同一行，但记录优先读伴生锁边上的那份（旧写入者的退回发布路径）
gate_lock_patience_pair() {
  local pub="$1" src kind
  IFS=$'\t' read -r src kind < <(gate_lock_record_source "$pub")
  [ -n "$src" ] || src="$pub"
  gate_lock_patience "$src" "$2"
}

gate_lock_describe() { # <lock> → 一行：活着的记录逐个列出；陈旧条目标 `stale` 并忽略
  local lock="$1" f pid seen=" " live="" stale="" n=0
  for f in "$(gate_lock_holder_file "$lock")" "$(gate_lock_runs_dir "$lock")"/*.run; do
    [ -f "$f" ] || continue
    pid="$(gate_lock_record_get "$f" pid)"; [ -n "$pid" ] || pid="?"
    case "$seen" in *" $pid "*) continue ;; esac
    seen="$seen$pid "
    if gate_lock_record_live "$f"; then
      live="${live:+$live；}$(gate_lock_describe_one "$f")"; n=$((n + 1))
    else
      stale="${stale:+$stale；}$(gate_lock_describe_one "$f")"
    fi
  done
  if [ "$n" -eq 0 ]; then
    printf '持有者未知%s\n' "${stale:+（陈旧记录：$stale）}"
  else
    printf '%s%s\n' "$live" "${stale:+（陈旧记录：$stale）}"
  fi
}

# ---------------------------------------------------------------- 祖辈证明（嵌套判定的唯一依据）
gate_lock_ancestry_chain() { # [<起点 pid>] → 祖先 pid，从近到远（不含起点；没有 /proc → 空）
  # 起点默认是**本脚本进程**（`$$`）：这个函数按惯例在 `$( )` 里跑，`BASHPID` 会是那个子 shell
  # 的 pid，于是「自己的父进程」会被当成「祖辈」——实测过，是真阳性的假证（P281 自测抓到）。
  local pid="${1:-$$}" i=0 pp
  while [ "$i" -lt 64 ]; do
    pp="$(gate_lock_ppid "$pid" 2>/dev/null || true)"
    case "$pp" in ''|0|1) break ;; esac
    printf '%s\n' "$pp"
    pid="$pp"; i=$((i + 1))
  done
}

gate_lock_prove_ancestor() { # <lock> → 最近的「记录里活着且 starttime 相符」的祖辈 pid；证不出 → 空
  local lock="$1" p st f rp rs
  for p in $(gate_lock_ancestry_chain "$$"); do
    st="$(gate_lock_proc_start "$p" 2>/dev/null || true)"
    for f in "$(gate_lock_holder_file "$lock")" "$(gate_lock_runs_dir "$lock")"/*.run; do
      [ -f "$f" ] || continue
      rp="$(gate_lock_record_get "$f" pid)"; rs="$(gate_lock_record_get "$f" start)"
      [ -n "$rp" ] && [ "$rp" = "$p" ] || continue
      case "$rs" in ''|'-') ;; *) [ "$rs" = "$st" ] || continue ;; esac
      printf '%s\n' "$p"; return 0
    done
  done
  return 1
}

# <发布路径>：祖辈证明与心跳都按**记录实际所在的那一侧**读（伴生锁优先，退回发布路径）
# ---------------------------------------------------------------- 角色证明（scope-review-queue-by-project）
# 沿用「祖先链 + starttime」，但复用前还要核对：
#   · 角色（记录里的 role；旧记录按 cmd 认性能记录，性能记录不能当套件持有证明）；
#   · 锁文件身份（记录里的 lock_dev_ino 与祖先描述符指向的 inode 一致）；
#   · 祖辈**真的持有描述符**：/proc/<pid>/fdinfo/<fd> 里有 FLOCK 的 lock: 行（只打开不算）。
# 只沿祖先链看已有套件 fd 8/9 和保留给项目锁的 fd 6；不扫其它 fd、Git 目录或别的项目。
# 输出行：<role>\t<pid>\t<fd>\t<锁路径>\t<dev:ino>
gate_lock_ancestor_managed_locks() {
  local p start fd link clean id_fd f got
  for p in $(gate_lock_ancestry_chain "$$"); do
    # 预期故障：祖辈在遍历时退出 / /proc 不可读 → 读不到 starttime 就跳过这个 pid（不当作持锁证明）。
    start="$(gate_lock_proc_start "$p" 2>/dev/null || true)"
    [ -n "$start" ] || continue
    for fd in 6 9 8; do
      link="$(gate_lock_fd_link_of_pid_fd "$p" "$fd" 2>/dev/null || true)"
      [ -n "$link" ] || continue
      clean="${link% (deleted)}"
      gate_lock_fdinfo_flock "$p" "$fd" || continue
      id_fd="$(gate_lock_fd_identity "$p" "$fd")"
      [ -n "$id_fd" ] && [ "$id_fd" != "-" ] || continue
      case "$fd" in
        6)
          [ "$(basename "$clean")" = ".teamsmith-review.lock" ] || continue
          for f in "$(gate_lock_holder_file "$clean")" "$(gate_lock_runs_dir "$clean")"/*.run; do
            gate_lock_record_matches_pid "$f" "$p" "$start" || continue
            [ "$(gate_lock_record_role "$f")" = "project" ] || continue
            [ "$(gate_lock_record_get "$f" lock_dev_ino)" = "$id_fd" ] || continue
            printf 'project\t%s\t%s\t%s\t%s\n' "$p" "$fd" "$clean" "$id_fd"; break
          done ;;
        9)
          for f in "$(gate_lock_holder_file "$clean")" "$(gate_lock_runs_dir "$clean")"/*.run; do
            gate_lock_record_matches_pid "$f" "$p" "$start" || continue
            [ "$(gate_lock_record_role "$f")" = "suite" ] || continue
            [ "$(gate_lock_record_get "$f" lock_dev_ino)" = "$id_fd" ] || continue
            printf 'suite\t%s\t%s\t%s\t%s\n' "$p" "$fd" "$clean" "$id_fd"; break
          done ;;
        8)
          # 旧发布侧兼容：只核对本次请求的路径（记录在发布路径边上，路径仍与 fd 同 inode）。
          # 预期故障：fd 8 的路径副本已经改/删 → 身份核对失败，跳过这个 fd（不借它证明）。
          [ "$(gate_lock_path_identity "$clean" 2>/dev/null || true)" = "$id_fd" ] || continue
          for f in "$(gate_lock_holder_file "$clean")" "$(gate_lock_runs_dir "$clean")"/*.run; do
            gate_lock_record_matches_pid "$f" "$p" "$start" || continue
            [ "$(gate_lock_record_role "$f")" = "suite" ] || continue
            got="$(gate_lock_record_get "$f" lock_dev_ino)"
            if [ -n "$got" ] && [ "$got" != "-" ] && [ "$got" != "$id_fd" ]; then continue; fi
            printf 'suite\t%s\t%s\t%s\t%s\n' "$p" "$fd" "$clean" "$id_fd"; break
          done ;;
      esac
    done
  done
  return 0
}

gate_lock_prove_ancestor_locked() { # <lock> <project|suite> → 第一行匹配的 <role>\t<pid>\t<fd>\t<path>\t<dev:ino>
  local lock="$1" role="$2" line r p fd path id comp
  comp="$(gate_lock_companion_path "$lock")"
  while IFS=$'\t' read -r r p fd path id; do
    [ -n "$r" ] || continue
    [ "$r" = "$role" ] || continue
    case "$role" in
      project) [ "$path" = "$lock" ] || continue ;;
      suite) [ "$path" = "$comp" ] || { [ "$fd" = "8" ] && [ "$path" = "$lock" ]; } || continue ;;
    esac
    printf '%s\t%s\t%s\t%s\t%s\n' "$r" "$p" "$fd" "$path" "$id"; return 0
  done < <(gate_lock_ancestor_managed_locks)
  return 1
}

gate_lock_prove_ancestor_pair() {
  local pub="$1" src kind
  IFS=$'\t' read -r src kind < <(gate_lock_record_source "$pub")
  [ -n "$src" ] || return 1
  gate_lock_prove_ancestor "$src"
}

gate_lock_heartbeat_of_pid_pair() { # <发布路径> <祖辈 pid>
  local pub="$1" src kind
  IFS=$'\t' read -r src kind < <(gate_lock_record_source "$pub")
  [ -n "$src" ] || return 1
  gate_lock_heartbeat_of_pid "$src" "$2"
}

# ---------------------------------------------------------------- 等待者的耐心（跟随心跳，不是预算投影）
# change: gate-waiter-patience（P338）。上限每轮**按现场重算**，判据只有等待者自己的已等时长：
#   live     本锁某条活登记公布的心跳文件 < W 秒前还在动  → 上限 4 × W（硬顶，再久也不等）
#   stalled  公布了，但已经 >= W 秒没动（边界归这一侧）  → 上限 W（持有者按卡死处理）
#   none     没有活登记公布心跳 / 公布的是 `-` / 路径上的文件不在 → 上限 W（旧记录：与今天一字不改）
# 心跳取**本锁所有活登记里最新的那一条**（`<lock>.holder` 与 `<lock>.runs/*.run`）：顶层 smoke.sh 的
# 持有者记录公布的是取锁包装器的路径（那个文件没人写），真正在动的是子套件自己那条登记；`team review`
# 的持有者记录直接写 `heartbeat=-`，它跑的门禁只在子登记里公布心跳。只读 `.holder` 两种真实形状都
# 读不到，等于没改（design §3）。
# 读取**不校验**登记与当前持有者的祖先关系：一条遗留但仍活着的登记还能把上限顶到 4W —— 本 change
# 明写接受这条有界放宽（默认值下最坏 2 小时），不在实现里补认证。
gate_lock_heartbeat_newest() { # <lock> → "path<TAB>mtime"（没有可用心跳 → 非 0，无输出）
  local lock="$1" f hb mt best_path="" best_mt=""
  for f in "$(gate_lock_holder_file "$lock")" "$(gate_lock_runs_dir "$lock")"/*.run; do
    [ -f "$f" ] || continue
    gate_lock_record_live "$f" || continue
    hb="$(gate_lock_record_get "$f" heartbeat)"
    case "$hb" in ''|'-') continue ;; esac
    mt="$(gate_lock_path_mtime "$hb")" || continue
    [ -n "$mt" ] || continue
    case "$mt" in *[!0-9]*) continue ;; esac
    if [ -z "$best_mt" ] || [ "$mt" -gt "$best_mt" ]; then best_path="$hb"; best_mt="$mt"; fi
  done
  [ -n "$best_mt" ] || return 1
  printf '%s\t%s\n' "$best_path" "$best_mt"
}

gate_lock_patience() { # <lock> <wait> → "ceiling<TAB>state<TAB>silent_for<TAB>heartbeat"
  local lock="$1" wait="$2" newest hb mt now silent
  # 唯一的时钟来源是既有的 gate_lock_now（测试可以在子 shell 里局部覆写它把时刻钉住）
  newest="$(gate_lock_heartbeat_newest "$lock" 2>/dev/null || true)"
  if [ -z "$newest" ]; then printf '%s\tnone\t-\t-\n' "$wait"; return 0; fi
  hb="${newest%%$'\t'*}"; mt="${newest#*$'\t'}"
  now="$(gate_lock_now)"
  silent=$(( now - mt )); [ "$silent" -lt 0 ] && silent=0
  if [ "$silent" -ge "$wait" ]; then
    printf '%s\tstalled\t%s\t%s\n' "$wait" "$silent" "$hb"
  else
    printf '%s\tlive\t%s\t%s\n' "$(( wait * 4 ))" "$silent" "$hb"
  fi
}

# <state> <silent_for> → 一句话说明上限来自哪里（排队行与失败行共用同一份措辞，只有这一处）
gate_lock_patience_note() {
  case "$1" in
    live)    printf '心跳仍在动（%ss 前更新）\n' "$2" ;;
    stalled) printf '心跳已停 %ss\n' "$2" ;;
    *)       printf '没有可用心跳\n' ;;
  esac
}

# ---------------------------------------------------------------- 席位 / 工作树（team notify 同一条规则）
# 运行时目录 = cwd 的 git toplevel；主检出 → `pm`；`<main>/<worktrees>/<名字>` 之下 → 那个一级目录名
# （名册里真有这个名字时用名册的拼写）。**绝不读窗口名**（tmux-identity-scope 的教训）。
gate_lock_worktree_of_dir() { # <dir> → 绝对路径（解析不出 → `?`）
  local top
  top="$(cd "$1" 2>/dev/null && git rev-parse --path-format=absolute --show-toplevel 2>/dev/null || true)"
  [ -n "$top" ] || { printf '?\n'; return 0; }
  printf '%s\n' "$top"
}

gate_lock_seat_of_dir() { # <dir> [<名册>] [<worktrees 相对/绝对>] [<main root>] → 席位（`?` = 解析不出）
  # 推导本体只有一份：common.sh 的 team_seat_from_paths（与 `team notify` 的发送者同一个函数）。
  # 本函数只负责给它上下文（dir → git toplevel、主检出），并把「解析不出」收成 `?` —— 记录必须写
  # 成功，它是诊断证据（P329）。
  local dir="$1" roster="${2:-${TEAM_AGENTS:-}}" wtr="${3:-${TEAM_WORKTREES_DIR:-.worktrees}}" main="${4:-}"
  local top common n
  top="$(cd "$dir" 2>/dev/null && git rev-parse --path-format=absolute --show-toplevel 2>/dev/null || true)"
  [ -n "$top" ] || { printf '?\n'; return 0; }
  if [ -z "$main" ]; then
    common="$(cd "$dir" 2>/dev/null && git rev-parse --path-format=absolute --git-common-dir 2>/dev/null || true)"
    [ -n "$common" ] && main="$(dirname "$common")"
  fi
  [ -n "$main" ] || { printf '?\n'; return 0; }
  top="$(cd "$top" 2>/dev/null && pwd -P || printf '%s' "$top")"
  main="$(cd "$main" 2>/dev/null && pwd -P || printf '%s' "$main")"
  n="$(team_seat_from_paths "$top" "$main" "$wtr" "$roster")"
  [ -n "$n" ] || { printf '?\n'; return 0; }
  printf '%s\n' "$n"
}

# ---------------------------------------------------------------- 期望用时（Σband / Σbudget / 段数）
# 段清单从**正在跑的那份脚本**里读（选段副本与全量同一份实现），键按 `section "…"` 的 id 与预算表
# 对齐；表里没登记的段用有界默认（同 section-guard 的 SG_DEFAULT_BUDGET）。
gate_lock_expected() { # <suite-file> <budgets-file> [<默认预算>] → "expected<TAB>bound<TAB>sections"
  local suite="$1" budgets="$2" dflt="${3:-900}" line ids="" n=0
  [ -r "$suite" ] || { printf '0\t0\t0\n'; return 0; }
  while IFS= read -r line; do
    case "$line" in
      *'section "'*)
        if [[ $line =~ ^[[:space:]]*section[[:space:]]+\"([^\"]+)\" ]]; then
          ids="${ids}${ids:+$'\n'}${BASH_REMATCH[1]}"; n=$((n + 1))
        fi ;;
    esac
  done < "$suite"
  # 一次 awk 读完（旧写法每段起一个 awk：129 段 ≈ 129 个进程，嵌套运行里肉眼可见地慢）
  # 注意：这里不能用 `NR==FNR` 的「第一份输入」技巧 —— 第一份是 stdin（`-`），awk 不保证 FNR 会归零。
  [ -r "$budgets" ] || { printf '0\t0\t%s\n' "$n"; return 0; }
  awk -F'\t' -v dflt="$dflt" -v n="$n" -v wantstr="$ids" '
    BEGIN { nw = split(wantstr, W, "\n"); for (i = 1; i <= nw; i++) want[W[i]] = 1 }
    /^[[:space:]]*#/ { next }
    ($1 in want) {
      b = $2; u = $3
      if (b ~ /^[0-9.]+$/) bands += b
      if (u ~ /^[0-9]+$/) bud += u; else bud += dflt
      seen[$1] = 1
      next
    }
    END {
      for (k in want) if (!(k in seen)) bud += dflt
      printf "%d\t%d\t%d\n", bands + 0.5, bud, n
    }
  ' "$budgets" || printf '0\t0\t%s\n' "$n"
}

# ---------------------------------------------------------------- 本次运行的拒绝回执（scope-review-queue-by-project · D4）
# 父 review 在 `team_tmp_root` 下建一个短命私有目录，持有目录专用 fd 7，并在里面预建一个空的
# 「尚无拒绝」文件 `not-refused`。受管入口（review / smoke）在实际作出「不进场」决定时，沿祖先链
# 找每个仍运行 review 的 `/proc/<pid>/fd/7` 目录：先删掉它的 `not-refused`（不存在 = 同次另一拒绝
# 已删，不再创建），再用临时文件 + 原子 rename 发布具名详情。这样即使之后写入遇 ENOSPC 或原子发布
# 失败，空目录也不再表示「没有拒绝」。只记入口、资源、已知持有者和原因；不新增设置/服务/协议。
gate_lock_state_dir_name() { # <pid> [<starttime>] → 目录名前缀（身份核对用）
  local pid="${1:-}" st="${2:-}"
  # 预期故障：/proc 不可读时写 `?`；后续身份核对会拒绝 `?`（不许拿读不到当核对通过）。
  [ -n "$st" ] || st="$(gate_lock_proc_start "$pid" 2>/dev/null || true)"
  [ -n "$st" ] || st="?"
  printf '.teamsmith-review-state.%s.%s' "$pid" "$st"
}

# <root> <unique> → 建好目录并预建 not-refused；打印目录路径（失败 → 非 0）
gate_lock_state_create() {
  local root="${1:-}" uniq="${2:-$$.${RANDOM}}" name dir
  [ -n "$root" ] || return 1
  name="$(gate_lock_state_dir_name "$$")"
  [ "$name" != ".teamsmith-review-state.$$.?" ] || return 1
  dir="$root/${name}.${uniq}"
  # 预期故障：目录/预建 marker 建不了 → 返回非 0，由 review 按 state_failed 判 FAIL 并具名。
  mkdir -p "$root" 2>/dev/null || return 1
  mkdir "$dir" 2>/dev/null || return 1
  # 正常清理：预建 marker 失败时尽力删掉刚建的空目录（删不掉也只影响空目录残留，返回值仍是失败）。
  { : > "$dir/not-refused"; } 2>/dev/null || { rmdir "$dir" 2>/dev/null || true; return 1; }
  printf '%s\n' "$dir"
}

# <祖先 fd 7 的目录路径> <祖先 pid> → 0 = 目录名里的 pid/starttime 与这个真实祖辈相符
gate_lock_state_dir_identity_ok() { # <dir> <pid>
  local dir="$1" pid="$2" base rest p start now
  base="${dir##*/}"
  case "$base" in .teamsmith-review-state.*) ;; *) return 1 ;; esac
  rest="${base#.teamsmith-review-state.}"
  p="${rest%%.*}"; rest="${rest#*.}"; start="${rest%%.*}"
  [ "$p" = "$pid" ] && [ -n "$start" ] && [ "$start" != "?" ] || return 1
  # 预期故障：读不到当前 starttime → 身份核对失败（返回 1，不把读不到当相符）。
  now="$(gate_lock_proc_start "$pid" 2>/dev/null || true)"
  if [ -n "$now" ] && [ "$now" = "$start" ]; then return 0; fi
  return 1
}

# <entry> <resource> <holder> <reason> → 把本次拒绝写进每个仍运行 review 祖先的 fd 7 目录。
# 返回：0 = 找到至少一层且全部更新成功；1 = 祖先链上没有 review 状态目录（无可归属）；
#       2 = 找到目录但至少一层删除 not-refused 或发布详情失败（父级仍会把空目录判成未完成）。
gate_lock_refusal_record() { # <entry> <resource> <holder> <reason>
  local entry="${1:-review}" resource="${2:-}" holder="${3:-}" reason="${4:-}"
  local p link dir base ok=0 fail=0 found=0 tmp final now st
  # 值里不许有空白/制表符/换行：记录按空白切
  entry="$(printf '%s' "$entry" | tr '[:space:]' '_')"
  resource="$(printf '%s' "$resource" | tr '[:space:]' '_')"
  holder="$(printf '%s' "$holder" | tr '[:space:]' '_')"
  reason="$(printf '%s' "$reason" | tr '[:space:]' '_')"
  # 预期故障：写不出的自身 starttime 记 `-`（拒绝仍可发布，只是详情上标读不到）；祖先 fd 7 不存在就跳过。
  now="$$"; st="$(gate_lock_proc_start "$$" 2>/dev/null || printf -- '-')"
  for p in $(gate_lock_ancestry_chain "$$"); do
    link="$(readlink "/proc/$p/fd/7" 2>/dev/null || true)"
    [ -n "$link" ] || continue
    case "$link" in *' (deleted)') fail=$((fail + 1)); found=1; continue ;; esac
    dir="$link"; base="${dir##*/}"
    gate_lock_state_dir_identity_ok "$dir" "$p" || continue
    found=1
    [ -d "$dir" ] || { fail=$((fail + 1)); continue; }
    # 先删预建的「尚无拒绝」：不存在表示同次另一拒绝已删，不再创建；删不动就是发布失败。
    if ! rm -f -- "$dir/not-refused" 2>/dev/null; then fail=$((fail + 1)); continue; fi
    tmp="$dir/.refusal.$p.$$.$RANDOM.tmp"
    final="$dir/refused.$p.$$.$RANDOM.refusal"
    # 预期故障：ENOSPC / rename 失败 → 走 else 记 fail；这里清掉可能留下的临时文件（删不掉仍记 fail）。
    if printf 'entry=%s\tresource=%s\tholder=%s\treason=%s\tpid=%s\tstart=%s\n' \
         "$entry" "$resource" "$holder" "$reason" "$now" "$st" > "$tmp" 2>/dev/null \
       && mv -f -- "$tmp" "$final" 2>/dev/null; then
      ok=$((ok + 1))
    else
      rm -f -- "$tmp" 2>/dev/null || true
      fail=$((fail + 1))
    fi
  done
  if [ "$found" = "0" ]; then return 1; fi
  [ "$fail" = "0" ] && return 0
  return 2
}

# <dir> → 本次运行的状态读数（仅父 review 用；调用前已核对目录身份）：
#   clean                          = 尚无拒绝文件还在、且没有拒绝详情
#   refused<TAB><n>                = 有 n 条可读详情（随后每行一条详情原文）
#   refused-nodetail               = 尚无拒绝已被取消，但没有任何可读详情（保存失败）
#   broken<TAB><why>               = 目录/预建文件读不了（不允许通过）
gate_lock_state_read() { # <dir>
  local dir="$1" f n=0 pending=0 line
  [ -d "$dir" ] || { printf 'broken\t状态目录不在\n'; return 0; }
  [ -r "$dir" ] && [ -x "$dir" ] || { printf 'broken\t状态目录不可读\n'; return 0; }
  [ -e "$dir/not-refused" ] && pending=1
  for f in "$dir"/*.refusal; do
    [ -f "$f" ] || continue
    n=$((n + 1))
  done
  if [ "$pending" = "1" ] && [ "$n" = "0" ]; then printf 'clean\n'; return 0; fi
  if [ "$n" = "0" ]; then printf 'refused-nodetail\n'; return 0; fi
  printf 'refused\t%s\n' "$n"
  for f in "$dir"/*.refusal; do
    [ -f "$f" ] || continue
    # 预期故障：详情文件读不到 → 返回空行（仍保留 refusal 计数，父级会报未能保存详情）。
    line="$(head -1 "$f" 2>/dev/null || true)"
    [ -n "$line" ] && printf '%s\n' "$line"
  done
  return 0
}
