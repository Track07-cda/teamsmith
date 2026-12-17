#!/usr/bin/env bash
# teamsmith · 复验 / 合并 / 收尾：review / merge / pr / close
#
# 设计要点（来自 CEP 的教训）：agent 的自述不算证据，PM 必须在**独立 worktree** 上
# checkout 该分支、跑门禁、看 diff，并把结论写成 <docs>/reviews/<ID>.md。
#
# P281（change: gate-lock-hygiene）：门禁共享锁的记录格式与读写是 `lib/gate-lock.sh` 里的**唯一**
# 实现（`tests/smoke.sh` 共用同一份）。它不叫 `cmd-*.sh`（不是一条命令），所以不在 `scripts/team`
# 的 `lib/cmd-*.sh` 装载循环里 —— 这里显式装。
REVIEW_LIB_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd || printf '%s' "$SELF_DIR/lib")"
if [ -z "${GATE_LOCK_LIB:-}" ]; then
  # shellcheck source=lib/gate-lock.sh
  . "$REVIEW_LIB_DIR/gate-lock.sh"
fi

# 解析分支：--branch > 任务在跑的 agent 的当前分支 > 唯一的 task/<ID>-* 分支
team__resolve_branch() { # <ID> → _R；rc：0=唯一命中 1=找不到 2=歧义。M50 进程内变体（永不 team_die）
  # memo **只记成功结果**（解析是 state/工作树/refs 的纯函数）；失败路径不 memo：
  # 打印版的 team_die 文案是契约，每次都该重新走完整解析。
  local id="$1" a wt b found=""
  _R=""
  if team_scan_cache_on && [ -n "${_TEAM_RESOLVE_BRANCH[$id]+x}" ]; then
    _R="${_TEAM_RESOLVE_BRANCH[$id]}"; return 0
  fi
  for a in $(team_agents); do
    team__state_get "$a" task ''
    [ "$_R" = "$id" ] || continue
    # ① state 里记的分支最可靠（task 模式切换任务后仍能定位）
    team__state_get "$a" branch ''; b="$_R"
    case "$b" in ""|HEAD|"$TEAM_PROTECTED_BRANCH") ;; *)
      _R="$b"; if team_scan_cache_on; then _TEAM_RESOLVE_BRANCH[$id]="$_R"; fi
      return 0 ;;
    esac
    wt="$(team_agent_worktree "$a")"
    [ -d "$wt" ] || continue
    team__worktree_branch "$wt"; b="$_R"   # M50：进程内缓存（原：rev-parse --abbrev-ref HEAD）
    case "$b" in ""|HEAD) ;; *)
      _R="$b"; if team_scan_cache_on; then _TEAM_RESOLVE_BRANCH[$id]="$_R"; fi
      return 0 ;;
    esac
  done
  _R=""
  while IFS= read -r b; do
    case "$b" in
      */"$id"-*|*/"$id") [ -n "$found" ] && { found="AMBIGUOUS"; break; }; found="$b" ;;
    esac
  done < <(team_ref_task_branches)   # M50：refs 一个纪元列一次（原：每个 ID 一次 for-each-ref）
  case "$found" in
    "") return 1 ;;
    AMBIGUOUS) return 2 ;;
    *)
      _R="$found"
      if team_scan_cache_on; then _TEAM_RESOLVE_BRANCH[$id]="$_R"; fi
      return 0 ;;
  esac
}

team_resolve_branch() { # <ID> [--branch b] —— 对外语义一字不变（含找不到/歧义的 team_die 原文）
  local id="$1" branch="${2:-}" rc=0
  if [ -n "$branch" ]; then printf '%s\n' "$branch"; return 0; fi
  team__resolve_branch "$id" || rc=$?   # rc 捕获必须 || 设防：裸调用在 set -e 下会直接带走进程（M50/34 实钉）
  case "$rc" in
    0) printf '%s\n' "$_R" ;;
    1) team_die "找不到 $id 的分支：用 --branch 指定" ;;
    2) team_die "$id 有多个候选分支，用 --branch 指定" ;;
  esac
}

team_task_title() { # <ID> → 标题（BOARD 的「任务」列，其次任务书第一行 #）
  local row t f
  row="$(team_board_row "$1" 2>/dev/null || true)"
  if [ -n "$row" ]; then
    t="$(team_board_field "$row" task)"
    case "$t" in ""|-|"—") ;; *) [ -n "$t" ] && { printf '%s\n' "$t"; return 0; } ;; esac
  fi
  for f in "$TEAM_DOCS_ABS/tasks/$1-"*.md; do
    [ -f "$f" ] || continue
    sed -n '1{/^#/p}' "$f" | sed -e 's/^#[[:space:]]*//' -e "s/^$1[[:space:]]*·[[:space:]]*//"
    return 0
  done
  printf '%s\n' "$1"
}

# ---------------------------------------------------------------- 复验记录的读取与判定
# 复验记录是 PM 合并的许可证，所以它必须能被账本重新读出来：
#   · digest/status 用「判定 + 被验 HEAD」判断这条记录还新不新鲜（F3：记录只对它验过的 revision 负责）；
#   · 一条“没跑过门禁”的记录（--no-gates → SKIPPED / 未配置 → UNKNOWN）不算证据（F12）。
# 抬头里的 `分支: `x`` / `HEAD: `sha`` / `判定: **X**` 因此是稳定接口（改抬头要同步这些读取函数）。
# M9.5：新鲜度还按**阶段**取被判对象 —— verify 的记录绑定的是被验分支（抬头 `分支:`），复验者自己的
# 分支不是被判对象；其余任务仍是任务分支当前 tip。
team_review_record_path() { printf '%s\n' "$TEAM_DOCS_ABS/reviews/$1.md"; }

# root 左侧不能仍是路径字符，避免 HOME=/tmp 改坏 /var/tmp；root/ 的子路径仍可替换。
# 裸 root 的 ASCII 字母数字后缀，以及后随字母数字的 -_. 才算兄弟路径延续。
# 句末 -_. 与其它右边界（含所有中文标点）都接受，不维护分隔符白名单，也不依赖 locale 的字符分类。
team_review_ledger_display_root() { # <文本> <绝对根> <占位>
  local rest="$1" root="$2" marker="$3" out="" before after right continuation skip
  [ -n "$root" ] || { printf '%s' "$rest"; return 0; }
  while [[ "$rest" == *"$root"* ]]; do
    before="${rest%%"$root"*}"
    after="${rest#*"$root"}"
    right="${after:0:1}"
    continuation=0
    case "${before: -1}" in [A-Za-z0-9/_.-]) continuation=1 ;; esac
    case "$right" in
      [A-Za-z0-9]) continuation=1 ;;
      [-_.]) case "${after:1:1}" in [A-Za-z0-9]) continuation=1 ;; esac ;;
    esac
    if [ "$continuation" = "1" ]; then
      skip=$(( ${#before} + 1 ))
      out="$out${rest:0:skip}"; rest="${rest:skip}"
    else
      out="$out$before$marker"; rest="$after"
    fi
  done
  printf '%s' "$out$rest"
}

# 公开账本只保留可移植的显示路径。执行仍使用真实绝对路径；这里只净化最终 Markdown，
# 因而模板字段、锁记录、报告摘录与门禁输出都走同一规则，独立 /var/tmp checkout 不受影响。
team_review_ledger_display() {
  local line main="${TEAM_MAIN_ROOT%/}" home="${HOME%/}"
  while IFS= read -r line || [ -n "$line" ]; do
    line="$(team_review_ledger_display_root "$line" "$main" '<main-root>')"
    line="$(team_review_ledger_display_root "$line" "$home" '<home>')"
    printf '%s\n' "$line"
  done
}

# 128+n → 信号名（写复验记录用；认不出来就给数字，不编名字）
team_review_signal_name() { # <signal number> → SIGTERM / SIGKILL / SIG<n>
  local n="${1:-}" name=""
  case "$n" in
    1)  name=SIGHUP ;;
    2)  name=SIGINT ;;
    3)  name=SIGQUIT ;;
    6)  name=SIGABRT ;;
    9)  name=SIGKILL ;;
    14) name=SIGALRM ;;
    15) name=SIGTERM ;;
  esac
  if [ -z "$name" ] && team_have_cmd kill; then
    name="$(kill -l "$n" 2>/dev/null | head -1 || true)"
    case "$name" in ''|*[!A-Za-z]*) name="" ;; *) name="SIG$name" ;; esac
  fi
  [ -n "$name" ] || name="SIG$n"
  printf '%s\n' "$name"
}

team_review_record_verdict() { # <ID> → PASS|FAIL|TIMEOUT|SKIPPED|UNKNOWN（没有记录 → 空）
  team__review_record_verdict "$1"; [ -n "$_R" ] && printf '%s\n' "$_R"; return 0
}

team__review_record_verdict() { # <ID> → _R（M50 进程内变体）
  # M50：纪元内缓存（判定行一个纪元批量扫一次；输出与逐文件 grep 逐字节一致）
  if team_scan_cache_on; then
    _team_rev_cache_load
    _R="${_TEAM_REV_VERDICT[$1]:-}"
    return 0
  fi
  local f v; f="$(team_review_record_path "$1")"
  _R=""
  [ -f "$f" ] || return 0
  v="$(grep -m1 -oE '判定: \*\*[A-Z]+\*\*' "$f" 2>/dev/null || true)"
  [ -n "$v" ] || return 0
  _R="$(printf '%s\n' "$v" | tr -d '*' | sed 's/^判定: //')"
}

team_review_record_head() { # <ID> → 记录里被验的 HEAD（9 位）
  team__review_record_head "$1"; [ -n "$_R" ] && printf '%s\n' "$_R"; return 0
}

team__review_record_head() { # <ID> → _R（M50 进程内变体）
  if team_scan_cache_on; then
    _team_rev_cache_load
    _R="${_TEAM_REV_HEAD[$1]:-}"
    return 0
  fi
  local f h; f="$(team_review_record_path "$1")"
  _R=""
  [ -f "$f" ] || return 0
  h="$(grep -m1 -oE 'HEAD: `[0-9a-f]{7,40}`' "$f" 2>/dev/null || true)"
  [ -n "$h" ] || return 0
  _R="$(printf '%s\n' "$h" | sed -e 's/^HEAD: //' -e 's/`//g')"
}

team_review_branch_tip() { # <ID> → 任务分支当前 tip（解析不到 → 空。分支已被合并删除时为空，不算“过期”）
  local b; b="$(team_resolve_branch "$1" 2>/dev/null || true)"
  [ -n "$b" ] || return 0
  team_branch_tip "$b"   # M50：本地分支走 refs 缓存（原：每次调用一次 rev-parse --verify）
}

# M9.5：verify 任务的被判对象是**记录验过的那个 revision**，不是复验者自己的分支。
# 复验者会把报告提交在自己的分支上（记录写完之后它还会动一格），拿它当判据会把一份「被验东西什么都没变」
# 的记录每拍标成过期 —— 真实现场：V2 的 PASS 记录绑着 P2.1 的 398716887，digest 却按 verify 自己的
# task/V2-… 分支判它 stale。记录抬头里已经写着被验分支，verify 阶段就读它。
team_review_record_branch() { # <ID> → 记录抬头 `时间: … · 分支: \`x\`` 里的分支（没有这个形状 → 空）
  team__review_record_branch "$1"; [ -n "$_R" ] && printf '%s\n' "$_R"; return 0
}

team__review_record_branch() { # <ID> → _R（M50 进程内变体）
  if team_scan_cache_on; then
    _team_rev_cache_load
    _R="${_TEAM_REV_BRANCH[$1]:-}"
    return 0
  fi
  local f b; f="$(team_review_record_path "$1")"
  _R=""
  [ -f "$f" ] || return 0
  # 只认抬头行的形状：正文里引用同一条格式（V1.1/V4.0 的报告里就有）不算
  b="$(awk -F'分支: `' '/^时间: / && NF>1 { split($2, a, "`"); print a[1]; exit }' "$f" 2>/dev/null || true)"
  [ -n "$b" ] || return 0
  _R="$b"
}

# staleness 判定用的「被判对象当前 tip」：
#   apply / 未声明 phase → 任务分支当前 tip（M6.2 的行为，逐字不变）；
#   verify             → 记录绑定的被验分支当前 tip。
# 解析不到（记录没写分支 / 写的是 HEAD / 分支已被合并删除 / 记录绑的是 sha）→ 空 = 无法判定「又动了」。
# 与既有规则一致：解析不到不算过期，否则合并后的任务会永远待办。
team__review_subject_tip() { # <ID> → _R = 被判对象的当前 tip（无法判定 → 空）。M50 进程内变体
  local id="$1" b
  _R=""
  team__task_phase "$id"
  if [ "$_R" = "verify" ]; then
    team__review_record_branch "$id"; b="$_R"
    [ -n "$b" ] || { _R=""; return 0; }
    case "$b" in HEAD|-|—) _R=""; return 0 ;; esac
    team__branch_tip "$b"   # M50：本地分支走 refs 缓存
    return 0
  fi
  # 非 verify：解析记录对应任务的活跃分支（解析不到/歧义 = 原实现子 shell 里 die → 空，不算“过期”）
  local rc=0
  team__resolve_branch "$id" || rc=$?   # 同上：|| 设防，set -e 下裸调用会死在 rc=$? 之前
  if [ "$rc" -ne 0 ]; then _R=""; return 0; fi
  b="$_R"
  [ -n "$b" ] || { _R=""; return 0; }
  team__branch_tip "$b"
}
team_review_subject_tip() { team__review_subject_tip "$1"; [ -n "$_R" ] && printf '%s\n' "$_R"; return 0; }

team_review_record_note() { # <ID> → "" / 一行标记：gates: none / stale: verified A, branch now B
  team__review_record_note "$1"; [ -n "$_R" ] && printf '%s\n' "$_R"; return 0
}

team__review_record_note() { # <ID> → _R = "" / 一行标记（M50 进程内变体；纪元内 memo）
  # note 是（记录抬头 + refs + state）在纪元内的纯函数；digest 一拍对同一 ID 问 2–3 次
  # （pending 全量 / --actionable / skipped_by_board），memo 后只算一次。
  if team_scan_cache_on && [ -n "${_TEAM_REV_NOTE[$1]+x}" ]; then
    _R="${_TEAM_REV_NOTE[$1]}"; return 0
  fi
  local id="$1" verdict rec_head tip
  team__review_record_verdict "$id"; verdict="$_R"
  _R=""
  if [ -n "$verdict" ]; then
    case "$verdict" in
      SKIPPED) _R='gates: none' ;;
      UNKNOWN) _R='gates: unconfigured' ;;
      *)
        team__review_record_head "$id"; rec_head="$_R"
        _R=""   # 捕获后必须清零：下面任何早退路径的 note 都是空（原实现 return 0 无输出）
        if [ -z "$rec_head" ]; then _R='verified revision unknown'
        else
          team__review_subject_tip "$id"; tip="$_R"; _R=""   # 进程内变体；捕获后清 _R（fresh 时 note 为空）
          if [ -n "$tip" ]; then
            case "$tip" in "$rec_head"*) ;; *)
              printf -v _R 'stale: verified %s, branch now %s' "$rec_head" "${tip:0:9}" ;;
            esac
          fi
        fi ;;
    esac
  fi
  if team_scan_cache_on; then _TEAM_REV_NOTE[$id]="$_R"; fi
  return 0
}

# ---------------------------------------------------------------- checkout 内容真相（F8/F9）
team_review_ignored_paths() { # <checkout> → 被 .gitignore 忽略、不在提交里的路径（逐行）
  local d="$1" out=""
  out="$(git -C "$d" status --porcelain --ignored=matching --untracked-files=all 2>/dev/null | sed -n 's/^!! //p' || true)"
  if [ -z "$out" ]; then
    # 老 git 不认 --ignored=matching：退回传统 --ignored（只说目录名，够用）
    out="$(git -C "$d" status --porcelain --ignored 2>/dev/null | sed -n 's/^!! //p' || true)"
  fi
  printf '%s' "$out" | sed '/^$/d'
}

team_review_artifacts() { # <checkout> → 不在提交里的产物："ignored\t<path>" / "untracked\t<path>"
  local d="$1"
  git -C "$d" status --porcelain --untracked-files=all 2>/dev/null | sed -n 's/^?? /untracked\t/p' || true
  team_review_ignored_paths "$d" | sed 's/^/ignored\t/'
}

# ---------------------------------------------------------------- P76 · 合并前的「未入账记录」检查（D45）
# 事实（D45，2026-09-22）：`git merge --squash` 只带**已提交**内容。agent 常把报告/证据包留在工作树里
# 没提交（`??`），或改了 <docs>/ 下的记录没提交（` M`）—— 合并不带它们，工作树一被复用/复位就永久
# 丢了。同一个形状当天丢了 5 次（P36/P40/P42/P65/P67）。既有防线（M31/P47 的 digest 警告）没有坏，
# 但**合并流程根本不跑 digest**：`git merge --squash` 是一条纯 git 命令，它不看 docs/team/。
# 所以合并步要有一条一条命令的自检：`team review <ID> --pre-merge`（非零退出 = 能当合并门）。
# 范围刻意窄：只查**这个任务分支的工作树**（未入账文件只存在于工作树里），只查 <docs>/ 下的记录
# （state/、构建产物等脏文件不拦路；ignored 本来就不在提交里，也不算）；**只打印，不替 agent 提交** ——
# 谁提交的必须是真的，PM 手工提交也要带 `Agent:` trailer（D45）。
team_review_unlanded_records() { # <worktree> → 每行 `<XY>\t<相对路径>`（XY = git status --porcelain 状态码）
  local wt="$1"
  git -C "$wt" status --porcelain --untracked-files=all -- "$TEAM_DOCS_DIR" 2>/dev/null \
    | sed -n 's/^\(..\) \(.*\)$/\1\t\2/p' || true
}

team_review_unlanded_label() { # <XY> → 一行说明（认识的码写清形状，别的落到兜底，不编语义）
  case "$1" in
    '??') printf '未跟踪（新文件，从未提交）' ;;
    ' M') printf '已改未提交（工作区改动）' ;;
    'M ') printf '已暂存未提交' ;;
    'MM') printf '暂存后又有改动' ;;
    'A ') printf '新文件已暂存未提交' ;;
    'AM') printf '新文件已暂存，之后又有改动' ;;
    'D ') printf '删除已暂存未提交' ;;
    ' D') printf '工作区删除未提交' ;;
    *)    printf '未提交改动' ;;
  esac
}

# P76：未入账文件只存在于工作树里，所以先定位**这个任务分支**的工作树（state 里记的分支 → refs 里的
# task/<ID>-*；再扫 .worktrees/ 里停在那个分支上的工作树）。定位不到 → 报错不猜：合并门 fail closed，
# 不能让「没检查」看起来像「没问题」。
team_review_premerge_worktree() { # <ID> → 打印 `<agent>\t<worktree>\t<branch>`；定位不到 → 1
  local id="$1" b="" wt wb rc=0
  team__resolve_branch "$id" || rc=$?
  [ "$rc" = "0" ] || return 1
  b="$_R"; _R=""
  [ -n "$b" ] || return 1
  case "$b" in HEAD|-|—) return 1 ;; esac
  for wt in "$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR"/*/; do
    [ -d "$wt" ] || continue
    wt="${wt%/}"
    [ -e "$wt/.git" ] || continue          # 陈旧目录不是工作树 → 不必花一次 git 调用
    team__worktree_branch "$wt"; wb="$_R"; _R=""
    [ "$wb" = "$b" ] || continue
    printf '%s\t%s\t%s\n' "$(basename "$wt")" "$wt" "$b"
    return 0
  done
  return 1
}

team_cmd_review_premerge() { # <ID>：合并前的未入账记录检查（只读；0=干净且零输出 / 1=有未入账 / 2=无法检查）
  local id="$1" target a wt b records n=0 code path
  local -a rels=()
  if ! target="$(team_review_premerge_worktree "$id")"; then
    team_err "review $id --pre-merge：定位不到这个任务分支的工作树，无法检查未入账记录（不猜）"
    team_err "  解析：state 里没有 task=$id 的分支记录，refs 里也没有唯一的 task/$id-* 分支；或没有工作树停在它上面"
    team_err "  → 看任务/席位/分支：$TEAM_CLI status $id"
    team_err "  → 工作树若已删除，未入账文件也随它消失了（没有内容会被这次合并漏掉）"
    return 2
  fi
  IFS=$'\t' read -r a wt b <<< "$target"
  records="$(team_review_unlanded_records "$wt")"
  [ -n "$records" ] || return 0     # 干净 → 安静（合并门：退出码 0，零输出）
  n="$(printf '%s\n' "$records" | grep -c .)"
  team_err "review $id --pre-merge：$n 份记录未入账（squash 合并只带已提交内容，它们会被留下）"
  printf '  工作树：%s（%s @ %s）\n' "$a" "$wt" "$b"
  printf '  未入账（只看 %s/ 下；ignored 与其它脏文件不算）：\n' "$TEAM_DOCS_DIR"
  while IFS=$'\t' read -r code path; do
    [ -n "$path" ] || continue
    rels+=("$path")
    printf '    %s: %s  [%s %s]\n' "$a" "$path" "$code" "$(team_review_unlanded_label "$code")"
  done <<< "$records"
  printf '  注意：--pre-merge 只查 %s/ 下的未入账记录，不能证明没有其它已暂存内容，也不能证明该版本已经过独立验收。\n' "$TEAM_DOCS_DIR"
  printf '  先看完整暂存差异（git -C %s diff --cached）与拟提交的记录内容；只提交获准且逐一核实的记录。\n' "$wt"
  printf '  若列表里夹杂未获准内容、部分暂存与文件实际不符，或有产品工作待处理：不要照抄下面的命令，也不要重置或代交，交有权执行者处理。\n'
  printf '  只有上述情形都不成立时，才按以下只列同一批明确记录路径的 add 与 commit 提交（skill 不替 agent 提交，保留 `Agent:` trailer）：\n'
  printf '    git -C %s add -A --' "$wt"
  printf ' %q' "${rels[@]}"
  printf '\n'
  printf '    git -C %s commit --only -m "docs(team): %s 未入账记录" -m "Agent: %s" --' "$wt" "$id" "$a"
  printf ' %q' "${rels[@]}"
  printf '\n'
  printf '  若验收后补交改变了候选（即使只补报告）：停止直接合并，按实际 A→B 差异由非作者在 B 上补验并说明沿用的证据，PM 核对后再决定。\n'
  printf '  → 提交后重跑：%s review %s --pre-merge\n' "$TEAM_CLI" "$id"
  return 1
}

# ---------------------------------------------------------------- P91 · 合并后的「分支又动了」核对（D49 的另一半）
# 事实（D49，2026-09-22）：P82 被 squash 合并（16 个提交）之后，作者又在分支上提交了两条**只动记录**
# 的提交 → main 的记录停在旧版。P76 的 --pre-merge 看不到这个形状（它查的是合并**前**工作树里未入账
# 的文件）。合并后要能一条命令核对 `main..task/<分支>`，并把 <docs>/ 与 skills/ 两条线分开说：
#   <docs>/ 下有差异 → 记录有更新：取它（`git checkout <分支> -- <路径>`）；
#   skills/ 下有差异 → 更响：**代码有未合并的改动 —— 不能只取记录，必须重新合并并重跑门禁**（非零退出）。
#
# 判定必须经得起「分支已经落后」的现场：main 上别的任务合进来之后，`main..<分支>` 会把**别人的**工作
# 当成「分支删掉了它们」—— 照字面报出来就是假红（P82 的分支现在落后 main 几十个提交：直接列会给出
# 上百个与它无关的路径，还会给出「取别人的记录」这种会把它们删掉的修法）。所以逐路径做三路比较
# （base = merge-base(main, 分支)）：
#   ① 分支相对分叉点没动过这个路径（分支版 == base 版）→ 差异在 main 一侧（别的工作）→ 不是它的新增；
#   ② main 没动过这个路径（main 版 == base 版）→ 分支有 main 没有的内容 → **合并后新增**；
#   ③ 两边都动过 → main 的版本是不是分支历史里用过的版本（git log --raw 的旧/新 blob）？
#        是 → 分支在 main 那一版之后又动了它 → **合并后新增**；
#        否 → 再看反向：分支这一版 main 曾经有过吗？是 → main 的后继改动，它只是落后（别人的工作）；
#        都判不出来 → 拿 git 自己的三路合并（main ← 分支，base 为祖先）当裁判：结果 == main → main
#        已含分支的改动；== 分支 → 分支更新；冲突/第三个结果 → **版本对不上**（冲突解决 / 从未合并 /
#        晚到的改动撞上了别人的改动），报出来让人看一眼，不静默丢。
# 这样 D49 的形状照旧点名，别的任务的工作不会混进来。只读：不跑门禁、不写记录、不动工作树。
team_review_postmerge_had_blob() { # <ref> <path> <blob> → 0=<ref> 的历史里用过这个 blob
  # 一次 git log --raw 把这条路径在 <ref> 上的每次改动列出来（:100644 100644 <old> <new> <status>），
  # 旧/新两个 blob 都算「用过」—— 合并进 main 的那一版正是分支历史里的其中之一。
  local ref="$1" path="$2" blob="$3" line meta f_old f_new
  while IFS= read -r line; do
    case "$line" in :*) ;; *) continue ;; esac
    meta="${line%%$'\t'*}"       # :100644 100644 <old> <new> M
    meta="${meta#* }"             # 100644 <old> <new> M
    meta="${meta#* }"             # <old> <new> M
    f_old="${meta%% *}"
    meta="${meta#* }"
    f_new="${meta%% *}"
    [ "$f_old" = "$blob" ] || [ "$f_new" = "$blob" ] || continue
    return 0
  done < <(git -C "$TEAM_MAIN_ROOT" log --no-abbrev --raw --no-renames --format= "$ref" -- "$path" 2>/dev/null || true)
  return 1
}

team_review_postmerge_merge3() { # <base> <branch> <path> → stdout 三路合并结果（把分支合并进 main，base 为祖先）；rc=0 干净 / 1 冲突
  # 两边都动过、blob 历史又都判不出来时，用 git 自己的合并引擎当裁判（不用自己的行集合启发式：
  # 结果 == main = main 已含分支的改动；== 分支 = 分支更新；冲突/第三个结果 = 不确定。
  local base="$1" branch="$2" path="$3" root="$TEAM_MAIN_ROOT" d rc=0
  team_tmp_root_prepare >/dev/null 2>&1 || true
  d="$(mktemp -d "$(team_tmp_root)/teamsmith-p91-merge3-$(team_project_ns).XXXXXX")" || return 1
  git -C "$root" show "$TEAM_PROTECTED_BRANCH:$path" > "$d/main" 2>/dev/null || : > "$d/main"
  git -C "$root" show "$base:$path" > "$d/base" 2>/dev/null || : > "$d/base"
  git -C "$root" show "$branch:$path" > "$d/branch" 2>/dev/null || : > "$d/branch"
  cp "$d/main" "$d/out"
  git merge-file -q "$d/out" "$d/base" "$d/branch" 2>/dev/null || rc=$?
  cat "$d/out"
  rm -rf "$d"
  return "$rc"
}

# ---------------------------------------------------------------- P95 · 比较基准 = 该任务的 squash 提交
# 现场（P91 的复验 + P82 真仓库实测）：`squash 合并 + PM 手工解冲突`之后，被解过冲突的文件必然「两边都动过」
# → 旧口径（vs 保护分支的 tip）报「版本对不上 → 重新合并」——那是**解冲突**，不是「代码没合并」。
# P95 把基准换成**该任务的 squash 提交**：后来者（别人的合并）不再进来，解冲突那一版也不再被当成
# 「分支的新增」。判定方向不变：分支有而合并提交没有的代码 → 非零；找不到合并提交（分支从未合并）→
# 明说并回落旧口径。定位约定（本仓库既有写法）：subject 以 `<ID>[: ]` 开头（squash 提交就是这么写的），
# 或带 `Agent:` trailer 且在 subject 里点名这个任务（词边界）。多个候选（同一任务落过多次：propose/
# apply/补丁）先按 `Agent:` trailer 收窄，仍多个就取**最新**那个（线性历史里它包含其余候选的内容）
# 并把这件事写在输出里 —— 不静默，也不把基准选成更旧/更窄的那个。
team_review_postmerge_squash() { # <ID> → 打印 `<sha>\t<subject>\t<note>`（note 可空）；1=没找到
  local id="$1" root="$TEAM_MAIN_ROOT" line sha subj id_re
  local -a cand=() subj_of=()
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    sha="${line%%$'\t'*}"; subj="${line#*$'\t'}"
    case "$subj" in
      "$id:"*|"$id "*) cand+=("$sha"); subj_of+=("$subj") ;;
    esac
  done < <(git -C "$root" log --format='%H%x09%s' "$TEAM_PROTECTED_BRANCH" 2>/dev/null || true)
  if [ "${#cand[@]}" = "0" ]; then
    # 约定②：带 `Agent:` trailer 且 subject 里点名这个任务（git log 一次列全；subject 在 bash 里按词边界过）
    id_re="$(printf '%s' "$id" | sed 's/[][\.*^$+?(){}|\\]/\\&/g')"
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      sha="${line%%$'\t'*}"; subj="${line#*$'\t'}"
      grep -qE "(^|[^[:alnum:]])${id_re}([^[:alnum:]]|$)" <<< "$subj" || continue
      cand+=("$sha"); subj_of+=("$subj")
    done < <(git -C "$root" log -E --format='%H%x09%s' --grep='^Agent: ' "$TEAM_PROTECTED_BRANCH" 2>/dev/null || true)
  fi
  if [ "${#cand[@]}" -gt "1" ]; then
    # 多个候选：先按 `Agent:` trailer 收窄（PM 建 squash 提交时带 trailer；记录类提交不带）
    local -a keep=() keep_subj=() i
    for i in "${!cand[@]}"; do
      grep -qE '^Agent: ' <<< "$(git -C "$root" log -1 --format='%B' "${cand[$i]}" 2>/dev/null || true)" || continue
      keep+=("${cand[$i]}"); keep_subj+=("${subj_of[$i]}")
    done
    [ "${#keep[@]}" = "1" ] && { cand=("${keep[0]}"); subj_of=("${keep_subj[0]}"); }
  fi
  local note=""
  if [ "${#cand[@]}" -gt "1" ]; then
    note="这个任务在 $TEAM_PROTECTED_BRANCH 上有 ${#cand[@]} 个候选合并提交（<ID>[: ] 前缀 / Agent: trailer）—— 取最新的那个（线性历史里它包含其余候选的内容）"
  fi
  if [ "${#cand[@]}" -ge "1" ]; then
    printf '%s\t%s\t%s\n' "${cand[0]}" "${subj_of[0]}" "$note"
    return 0
  fi
  return 1
}

team_review_postmerge_versions_collide() { # <branch> <path> → 0 = 保护分支的 tip 与分支这一版互不来自对方（两边都动过、版本对不上）
  # 只给「分支有而合并提交没有」的路径用：合并提交那一版可能是解冲突的结果，保护分支的 tip 又可能被
  # 后来者动过 —— 这时重新合并/取记录都要按内容解，不能机械覆盖。
  local branch="$1" path="$2" root="$TEAM_MAIN_ROOT" pbsha bsha
  bsha="$(git -C "$root" rev-parse --verify --quiet "$branch:$path" 2>/dev/null || true)"
  pbsha="$(git -C "$root" rev-parse --verify --quiet "$TEAM_PROTECTED_BRANCH:$path" 2>/dev/null || true)"
  [ -n "$bsha" ] && [ -n "$pbsha" ] || return 1
  [ "$pbsha" = "$bsha" ] && return 1
  team_review_postmerge_had_blob "$TEAM_PROTECTED_BRANCH" "$path" "$bsha" && return 1
  team_review_postmerge_had_blob "$branch" "$path" "$pbsha" && return 1
  return 0
}

team_review_postmerge_paths() { # <branch> [<basis-ref>] → 每行 `<kind>\t<status>\t<path>`；status=git 的 A/M/D（基准→分支方向）
  # 缺省 basis = 保护分支的 tip（P91 的旧口径；P95 找不到合并提交时的回落）；给了 = 该任务的 squash 提交
  # （P95 的基准：后来者合进保护分支的内容不再进来，PM 解冲突那一版也不再被当成「分支的新增」）。
  # kind：late = 分支有而基准没有（合并后新增）；behind = 分支没动过这条路径（差异在基准一侧）；
  #   other = 基准在分支那一版之后又动过它（分支只是落后）；unclear = 旧口径下三路合并也说不清的；
  #   converged = 分支这一版已经在保护分支上（取过/覆盖过）；resolved = 两边都动过、版本互不来自对方
  #   （解冲突的形状：不报「代码没合并」，报出来让人按内容核对）。
  local branch="$1" basis="${2:-$TEAM_PROTECTED_BRANCH}" root="$TEAM_MAIN_ROOT" base line meta path st msha bsha bbase merged mrc
  local with_basis=0
  if [ -n "$2" ]; then with_basis=1; fi
  base="$(git -C "$root" merge-base "$basis" "$branch" 2>/dev/null || true)"
  [ -n "$base" ] || return 1
  local -a diff_paths=()
  local -A base_blob=()
  local -A prot_blob=()
  local raw
  raw="$(git -C "$root" diff --raw --no-renames --no-abbrev "$basis".."$branch" 2>/dev/null || true)"
  [ -n "$raw" ] || return 0
  while IFS= read -r line; do
    case "$line" in :*) ;; *) continue ;; esac
    diff_paths+=("${line#*$'\t'}")
  done <<< "$raw"
  # base 那一版：一次 ls-tree 拿全（没有这条路径 = 分叉点处不存在 → 空）
  while IFS=$'\t' read -r meta path; do
    [ -n "$path" ] || continue
    base_blob["$path"]="${meta##* }"
  done < <(git -C "$root" ls-tree --full-tree "$base" -- "${diff_paths[@]}" 2>/dev/null || true)
  # 保护分支 tip 那一版：判「取过没有」（P95 的收敛；同样一次 ls-tree 拿全）
  if [ "$with_basis" = "1" ]; then
    while IFS=$'\t' read -r meta path; do
      [ -n "$path" ] || continue
      prot_blob["$path"]="${meta##* }"
    done < <(git -C "$root" ls-tree --full-tree "$TEAM_PROTECTED_BRANCH" -- "${diff_paths[@]}" 2>/dev/null || true)
  fi
  while IFS= read -r line; do
    case "$line" in :*) ;; *) continue ;; esac
    meta="${line%%$'\t'*}"; path="${line#*$'\t'}"
    meta="${meta#* }"; meta="${meta#* }"     # <old> <new> <status>
    msha="${meta%% *}"; meta="${meta#* }"
    bsha="${meta%% *}"
    [ "$msha" = "0000000000000000000000000000000000000000" ] && msha="-"
    [ "$bsha" = "0000000000000000000000000000000000000000" ] && bsha="-"
    bbase="${base_blob[$path]:--}"
    st="${meta#* }"                        # <status>（基准→分支方向：A=分支新增 / D=分支删除 / M=两边都有）
    if [ "$bbase" = "$bsha" ]; then         # ① 分支没动过它 → 差异在基准一侧
      printf 'behind\t%s\t%s\n' "$st" "$path"; continue
    fi
    if [ "$with_basis" = "1" ]; then        # ---- P95 口径：基准 = 该任务的 squash 提交 ----
      # ① 分支这一版已经在保护分支上（同版，或历史里用过）→ 取过/覆盖过，不是「还没合并」
      if [ "$bsha" != "-" ] \
         && { [ "${prot_blob[$path]:--}" = "$bsha" ] || team_review_postmerge_had_blob "$TEAM_PROTECTED_BRANCH" "$path" "$bsha"; }; then
        printf 'converged\t%s\t%s\n' "$st" "$path"; continue
      fi
      # ② 基准没动过这条路径（或分支在基准记下的那一版之后又动了它）→ 分支有而合并提交没有
      if [ "$bbase" = "$msha" ] \
         || { [ "$msha" != "-" ] && team_review_postmerge_had_blob "$branch" "$path" "$msha"; }; then
        printf 'late\t%s\t%s\n' "$st" "$path"; continue
      fi
      # ③ 基准在分支那一版之后又动过它 → 分支只是落后（解冲突 / 别人的工作；不报「没合并」）
      if [ "$bsha" != "-" ] && team_review_postmerge_had_blob "$basis" "$path" "$bsha"; then
        printf 'other\t%s\t%s\n' "$st" "$path"; continue
      fi
      # ④ 两边都动过、版本互不来自对方 = 解冲突的形状 → 报出来但不按「代码没合并」处理
      printf 'resolved\t%s\t%s\n' "$st" "$path"; continue
    fi
    # ---- 回落口径（找不到合并提交）：P91 的形状判定一字不动 ----
    if [ "$bbase" = "$msha" ] \
       || { [ "$msha" != "-" ] && team_review_postmerge_had_blob "$branch" "$path" "$msha"; }; then
      printf 'late\t%s\t%s\n' "$st" "$path"
    elif [ "$bsha" != "-" ] && team_review_postmerge_had_blob "$TEAM_PROTECTED_BRANCH" "$path" "$bsha"; then
      printf 'other\t%s\t%s\n' "$st" "$path"     # 保护分支曾经有过分支这一版 → 它只是落后（别人的后续改动）
    else
      # 最后一道裁判：git 自己的三路合并（|| mrc=$? 设防：merge-file 冲突时 rc≠0，裸赋值在 set -e 下会带走整个扫描）
      mrc=0
      merged="$(team_review_postmerge_merge3 "$base" "$branch" "$path")" || mrc=$?
      if [ "$mrc" = "0" ] && [ "$merged" = "$(git -C "$root" show "$TEAM_PROTECTED_BRANCH:$path" 2>/dev/null)" ]; then
        printf 'other\t%s\t%s\n' "$st" "$path"   # main 已包含分支的改动（只是后来又改了）
      elif [ "$mrc" = "0" ] && [ "$merged" = "$(git -C "$root" show "$branch:$path" 2>/dev/null)" ]; then
        printf 'late\t%s\t%s\n' "$st" "$path"    # main 的改动全在分支里 → 分支更新
      else
        printf 'unclear\t%s\t%s\n' "$st" "$path" # 冲突/第三个结果 → 看一眼，不静默丢
      fi
    fi
  done <<< "$raw"
  return 0
}

team_review_postmerge_take_cmd() { # <root> <branch> <id> <keep|drop>:<路径>… → 打印一条自带提交的「取记录」命令
  # P96/F1（并入 P95）：修法必须**自带收敛** —— 只 checkout 不提交的话，下一次 --post-merge 还会报同一个
  # 非零（记录没进保护分支的树里）。所以打印的是一行 `checkout … && rm … && commit -- <路径>`：
  #   · commit 用 pathspec 形式（只提交这些路径的工作树状态），PM 手上别的暂存改动不会被顺手带走；
  #   · 删除的路径（分支上删掉、main 上还在）走 `git rm -f`，同样进那次 commit；
  #   · 提交信息不带 `<ID>[: ]` 前缀也不带 `Agent:` trailer —— 别让这条「取记录」的提交混进
  #     「该任务的 squash 提交」的候选集里（基准必须仍是合并那一次）。
  local root="$1" branch="$2" id="$3"; shift 3
  local -a keep=() drop=() spec=() a
  for a in "$@"; do
    case "$a" in
      keep:*) keep+=("${a#keep:}"); spec+=("${a#keep:}") ;;
      drop:*) drop+=("${a#drop:}"); spec+=("${a#drop:}") ;;
    esac
  done
  printf '    git -C %s' "$root"
  if [ "${#keep[@]}" -gt 0 ]; then
    printf ' checkout %s --' "$branch"
    printf ' %q' "${keep[@]}"
  fi
  if [ "${#drop[@]}" -gt 0 ]; then
    printf ' && git -C %s rm -f --' "$root"
    printf ' %q' "${drop[@]}"
  fi
  printf ' && git -C %s commit -m "docs(team): take %s'\''s late records from %s" --' "$root" "$id" "$branch"
  printf ' %q' "${spec[@]}"
  printf '\n'
}

team_cmd_review_postmerge() { # <ID>：合并后的「分支又动了」核对（只读；0=没有代码未合并 / 1=有合并后新增 / 2=无法核对）
  local id="$1" rc=0 branch="" root="$TEAM_MAIN_ROOT" mtip="" btip=""
  team__resolve_branch "$id" || rc=$?
  if [ "$rc" != "0" ]; then
    team_err "review $id --post-merge：定位不到唯一的任务分支，无法核对（不猜）"
    [ "$rc" = "2" ] && team_err "  这个 ID 有多个候选分支；--post-merge 不接受 --branch —— 先让任务/席位把分支落清楚"
    team_err "  → 看任务/席位/分支：$TEAM_CLI status $id"
    team_err "  → 分支已删除时它也不可能再带来「合并后新增」；但这次没有核对过，不报绿"
    return 2
  fi
  branch="$_R"; _R=""
  if git -C "$root" merge-base --is-ancestor "$branch" "$TEAM_PROTECTED_BRANCH" 2>/dev/null; then
    printf 'review %s --post-merge：分支 %s（tip %s）已经是 %s 的祖先（真合并 / fast-forward）—— 没有合并后新增\n' \
      "$id" "$branch" "$(git -C "$root" rev-parse --short "$branch" 2>/dev/null || printf '?')" "$TEAM_PROTECTED_BRANCH"
    return 0
  fi
  if ! git -C "$root" rev-parse --verify --quiet "$branch^{commit}" >/dev/null 2>&1; then
    team_err "review $id --post-merge：分支 $branch 在主仓库里解析不到（已删除/改名？）—— 无法核对"
    team_err "  分支不存在时它的提交只可能已经在 $TEAM_PROTECTED_BRANCH 里；但这次没有核对过，不报绿"
    return 2
  fi
  mtip="$(git -C "$root" rev-parse --short "$TEAM_PROTECTED_BRANCH" 2>/dev/null || printf '?')"
  btip="$(git -C "$root" rev-parse --short "$branch" 2>/dev/null || printf '?')"
  # P95：基准 = 该任务的 squash 提交（在保护分支的提交信息里按约定定位）。找不到（分支从未合并）或
  # 有多个候选（不猜）→ 回落 P91 的旧口径（与保护分支的 tip 比），并把这件事明说。
  local sq_rc=0 sq_line="" sq_sha="" sq_subj="" sq_note="" basis=""
  sq_line="$(team_review_postmerge_squash "$id")" || sq_rc=$?
  if [ "$sq_rc" = "0" ]; then
    IFS=$'\t' read -r sq_sha sq_subj sq_note <<< "$sq_line" || true
    basis="$sq_sha"
    printf 'review %s --post-merge：分支 %s（tip %s）vs %s 的合并提交 %s（%s）\n' \
      "$id" "$branch" "$btip" "$TEAM_PROTECTED_BRANCH" "$(printf '%.10s' "$sq_sha")" "$sq_subj"
    printf '  基准 = 这个任务的 squash 提交（%s 的 tip 是 %s）：后来者合进 %s 的内容不再计入\n' \
      "$TEAM_PROTECTED_BRANCH" "$mtip" "$TEAM_PROTECTED_BRANCH"
    [ -n "$sq_note" ] && printf '  注：%s\n' "$sq_note"
  else
    printf 'review %s --post-merge：分支 %s（tip %s）vs %s（tip %s）\n' \
      "$id" "$branch" "$btip" "$TEAM_PROTECTED_BRANCH" "$mtip"
    printf '  基准：未找到这个任务的合并提交（约定：subject 以「%s:」/「%s 」开头，或带 `Agent:` trailer）—— 回落与 %s 的 tip 比较\n' \
      "$id" "$id" "$TEAM_PROTECTED_BRANCH"
  fi

  local -a late_records=() late_code=() late_other=() late_unclear=() resolved_paths=() collide=()
  local -A gone=()
  local kind st path nbehind=0 nother=0 nconverged=0
  while IFS=$'\t' read -r kind st path; do
    [ -n "$path" ] || continue
    case "$kind" in
      late)
        case "$path" in
          "$TEAM_DOCS_DIR"/*) late_records+=("$path") ;;
          skills/*)           late_code+=("$path") ;;
          *)                  late_other+=("$path") ;;
        esac
        # 分支这一版不存在（删除了这个路径）→ 取记录要用 git rm，不是 checkout
        [ "$st" = "D" ] && gone["$path"]=1 ;;
      behind)    nbehind=$((nbehind + 1)) ;;
      other)     nother=$((nother + 1)) ;;
      converged) nconverged=$((nconverged + 1)) ;;
      unclear)   late_unclear+=("$path") ;;
      resolved)  resolved_paths+=("$path"); [ "$st" = "D" ] && gone["$path"]=1 ;;
    esac
  done < <(team_review_postmerge_paths "$branch" "$basis")   # 定位不到 merge-base 时上面已经挡掉（rc 2）

  # P95：基准是合并提交时，「分支有而合并提交没有」的路径若在保护分支的 tip 上又跟别人撞了版本，
  # 重新合并 / 取记录都要按内容解 —— 单独点出来（旧口径里这就是那句「版本对不上」）。
  local p
  if [ -n "$basis" ] && [ "$(( ${#late_code[@]} + ${#late_other[@]} + ${#late_records[@]} ))" -gt 0 ]; then
    for p in "${late_code[@]:-}" "${late_other[@]:-}" "${late_records[@]:-}"; do
      [ -n "$p" ] || continue
      team_review_postmerge_versions_collide "$branch" "$p" && collide+=("$p")
    done
  fi

  local nred=$(( ${#late_code[@]} + ${#late_other[@]} + ${#late_unclear[@]} ))
  local nlate=$(( nred + ${#late_records[@]} ))
  if [ "$nlate" = "0" ] && [ "${#resolved_paths[@]}" = "0" ]; then
    if [ "$((nbehind + nother + nconverged))" = "0" ]; then
      printf '  已核对：两边的树相同 —— 没有合并后新增（刚合并完、分支没再动）\n'
    else
      printf '  已核对：没有合并后新增 —— 共 %d 个路径的差异来自基准一侧、或已经在 %s 上（取过 / 覆盖过），不是这条分支合并后又提交的内容\n' \
        "$((nbehind + nother + nconverged))" "$TEAM_PROTECTED_BRANCH"
    fi
    return 0
  fi
  # P95 解冲突形状：报出来，但不按「代码没合并」处理（P82 的现场；先响再准要靠基准）
  if [ "${#resolved_paths[@]}" -gt 0 ]; then
    printf '  解冲突形状（%d 个路径）：合并提交那一版与分支这一版互不来自对方 —— 这不是「代码没合并」：\n' "${#resolved_paths[@]}"
    for p in "${resolved_paths[@]:-}"; do
      [ -n "$p" ] || continue
      printf '      %s%s\n' "$p" "$([ -n "${gone[$p]:-}" ] && printf '  [删除]' || true)"
    done
    printf '  做什么：先核对这些路径的变化与授权，按内容核对（`git diff %s..%s -- <路径>` / grep 关键符号）确认分支的改动确实进了合并提交；\n' \
      "$(printf '%.10s' "$basis")" "$branch"
    printf '          两边都有新内容的路径不要照抄整份取回命令：只补实际差异，交获权人员处理。只有逐项核实并获准、整份替换安全、无重叠修改且不是纯删除的晚到记录才可按差异取；形成的新提交仍由原验证者复核实际合并版本，PM 接受\n'
  fi
  if [ "$nlate" = "0" ]; then
    return 0
  fi
  if [ "${#late_unclear[@]}" -gt 0 ]; then
    team_err "review $id --post-merge：✗ 两边都动过、版本对不上（main 那一版不来自这条分支，分支这一版 main 也没有过）—— 自己看一眼，别直接取："
    for p in "${late_unclear[@]}"; do printf '      %s\n' "$p"; done
  fi
  if [ "${#late_code[@]}" -gt 0 ]; then
    team_err "review $id --post-merge：✗ 先按 daily 规则核清目标与合并授权，并让新版本先经非作者独立验收（检查本身不证明通过）；代码有未合并的改动 —— 不能只取记录，必须重新合并并重跑门禁："
    for p in "${late_code[@]}"; do printf '      %s\n' "$p"; done
  fi
  if [ "${#late_other[@]}" -gt 0 ]; then
    team_err "review $id --post-merge：✗ 先核目标与授权，并让新版本先经非作者独立验收（检查本身不证明通过）；$TEAM_DOCS_DIR/ 与 skills/ 之外也有合并后新增（既不是记录也不是技能代码）—— 按代码对待：重新合并并重跑门禁："
    for p in "${late_other[@]}"; do printf '      %s\n' "$p"; done
  fi
  if [ "${#collide[@]}" -gt 0 ]; then
    printf '  另：这些路径在 %s 的 tip 上两边都动过、版本对不上（tip 那一版不来自这条分支，分支这一版 tip 也没有过）—— 不要机械覆盖，也不要照抄下方整份取回命令；交获权人员按实际差异处理：\n' "$TEAM_PROTECTED_BRANCH"
    for p in "${collide[@]}"; do printf '      %s\n' "$p"; done
  fi
  if [ "${#late_code[@]}" -gt 0 ] || [ "${#late_other[@]}" -gt 0 ] || [ "${#late_unclear[@]}" -gt 0 ]; then
    if [ "${#late_records[@]}" -gt 0 ]; then
      printf '  记录也有更新（%d 个路径；重新合并会把它们一起带走）：\n' "${#late_records[@]}"
      for p in "${late_records[@]}"; do printf '      %s%s\n' "$p" "$([ -n "${gone[$p]:-}" ] && printf '  [删除]' || true)"; done
    fi
    printf '  说明：这里只报告核对结果，不证明该版本通过；重新合并前须按 daily 开发合并规则核清目标与授权，新版本由非作者独立验收。\n'
    printf '  修法：重新合并这条分支（squash 或新 PR）+ 重跑门禁；合并后仍由原验证者复核实际合并版本，PM 接受且交付条件满足后才 board set %s done\n' "$id"
    return 1
  fi

  # 只有记录：先逐项核实、确认授权与整份替换条件；取回形成新提交仍由原验证者复核实际合并版本。
  printf '  记录有更新（合并后分支上又提交了 %s/ 下的记录）。先逐项核实并确认授权、整份替换安全、无两边重叠修改且不是纯删除；否则不要照抄下方命令，交获权人员按实际差异处理：\n' "$TEAM_DOCS_DIR"
  local -a keep=() drop=() take=()
  for p in "${late_records[@]}"; do
    if [ -n "${gone[$p]:-}" ]; then drop+=("$p"); take+=("drop:$p"); else keep+=("$p"); take+=("keep:$p"); fi
    printf '      %s%s\n' "$p" "$([ -n "${gone[$p]:-}" ] && printf '  [删除]' || true)"
  done
  printf '  示例（仅在上述条件都满足时可用。记录无需重跑整套门禁；形成的新提交仍由原验证者复核实际合并版本，PM 接受且交付条件满足后才恢复收尾。命令是否成功以实际提交与核对为准，重查返回 0 不证明已取回或通过）：\n'
  team_review_postmerge_take_cmd "$root" "$branch" "$id" "${take[@]}"
  printf '  → 取回后先核对实际提交内容，再运行：%s review %s --post-merge；重查返回 0 不证明已取回或通过\n' "$TEAM_CLI" "$id"
  return 0
}

# ---------------------------------------------------------------- 强复验证据的结构化判定（F13/F14）
# 旧实现是纯关键词 grep：报告只要“提到”翻转 / 独立验证包就被判成“满足”，而 M4.1 之后的
# 英文写法（independent verification package / red before → green after）反倒判“缺”。
# 现在按结构判定，并把「看了什么、命中了哪一行、缺哪一条」写进复验记录（判定必须能解释自己）：
#   翻转   = 有「flip / 翻转 / red→green / 破坏实现」小节，且该小节里同时出现失败(red)与通过(green)结果；
#   独立包 = 报告里给出一条**指向包/脚本的路径**（只说“独立”不提路径不算）+ 独立性声明。
# 命令行、路径是否存在只作为提示项记进记录，不参与判定。
team_strong_cell() { # <"行号:文本"> → 表格单元格用的短文本（去行号、压空白、转义竖线）
  printf '%s' "$1" | sed -e 's/^[^:]*://' -e 's/[[:space:]]\{1,\}/ /g' -e 's/|/\\|/g' | cut -c1-110
}

team_strong_resolve() { # <路径tok> <checkout> <报告> → 解析到的真实路径（按报告里常见的 4 个基准依次尝试）
  local tok="$1" revdir="$2" rep="$3" cand
  for cand in "$revdir/$tok" "$(dirname "$rep")/$tok" "${rep%.md}/$tok"; do
    [ -e "$cand" ] && { printf '%s\n' "$cand"; return 0; }
  done
  if [ -n "${TEAM_MAIN_ROOT:-}" ] && [ -e "$TEAM_MAIN_ROOT/$tok" ]; then
    printf '%s\n' "$TEAM_MAIN_ROOT/$tok"
  fi
  return 0
}

# 报告候选（PM 复现过：只看 checkout 会把“报告在主工作树/agent worktree、checkout 是干净分支”
# 判成“缺证据”，而那正是 F14 这条 finding 本身）：
#   ① checkout 里的报告（在被验 revision 上，最权威）
#   ② 记录里实际会摘录的那份（team_find_report：主工作树 / agent worktree）
# 逐个候选解析，取“证据最全”的那份（翻转有+独立包有 > 一个 > 没有；并列时 checkout 优先），
# 并把候选清单/采用哪份/那份是否在 checkout 里都写进记录。
team_strong_parse() { # <报告> <checkout>；结果写入调用方的 STRONG_* 变量（动态作用域）
  local rep="$1" revdir="$2"
  STRONG_REP="$rep"; STRONG_OK=0; STRONG_SCORE=0; STRONG_IN_CHECKOUT=0
  STRONG_FLIP_HDR=""; STRONG_FLIP_LN=""; STRONG_RED=""; STRONG_RED_LN=""
  STRONG_GREEN=""; STRONG_GREEN_LN=""; STRONG_CMD=""; STRONG_CMD_LN=""
  STRONG_PATH=""; STRONG_PATH_STATE="（报告里没有给出包/脚本路径）"; STRONG_PATH_SRC=""
  STRONG_INDEP=""; STRONG_INDEP_LN=""
  STRONG_FLIP_STATUS="缺"; STRONG_PKG_STATUS="缺"; STRONG_FLIP_WHY=""; STRONG_PKG_WHY=""

  case "$rep" in
    "") STRONG_DISP="（没有找到任务报告）"; STRONG_FLIP_WHY="没有找到任务报告"; STRONG_PKG_WHY="没有找到任务报告"; return 0 ;;
    "$revdir"/*) STRONG_DISP="${rep#"$revdir"/}"; STRONG_IN_CHECKOUT=1 ;;
    *) STRONG_DISP="$rep" ;;
  esac
  [ -f "$rep" ] || { STRONG_FLIP_WHY="报告文件不存在：$rep"; STRONG_PKG_WHY="报告文件不存在"; return 0; }

  # ① 翻转小节：标题措辞对齐 templates/report.md.tmpl 与 references/protocol.md 里实际用的写法
  #    （flip evidence / flip / red before … green after / break the implementation / 翻转 / 破坏 …）
  STRONG_FLIP_HDR="$(grep -m1 -nEi '^#{1,6}[[:space:]].*(flip|red[[:space:]]+before|green[[:space:]]+after|red[[:space:]]*(->|→|/|vs)|红[[:space:]]*(→|->)|翻转|破坏|break[[:space:]]+(the[[:space:]]+)?implementation|回归|regression|guard[[:space:]]+test|守门|adversar|对抗|control[[:space:]]+experiment)' "$rep" 2>/dev/null || true)"
  local sect="" sect_end=""
  if [ -n "$STRONG_FLIP_HDR" ]; then
    STRONG_FLIP_LN="${STRONG_FLIP_HDR%%:*}"
    sect_end="$(awk -v s="$STRONG_FLIP_LN" 'NR>s && /^#{1,6}[[:space:]]/ {print NR-1; exit}' "$rep" 2>/dev/null || true)"
    [ -n "$sect_end" ] || sect_end="$(grep -c '' "$rep" 2>/dev/null || true)"
    sect="$(sed -n "${STRONG_FLIP_LN},${sect_end}p" "$rep" 2>/dev/null || true)"
    STRONG_RED="$(printf '%s\n' "$sect" | grep -m1 -nEi '(^|[^a-z])(red|fail|failed|failing|before|broken)([^a-z]|$)|✗|×|红|失败|未通过|退出码[[:space:]]*[1-9]|rc[[:space:]]*=[[:space:]]*[1-9]|exit[[:space:]]+[1-9]' 2>/dev/null || true)"
    STRONG_GREEN="$(printf '%s\n' "$sect" | grep -m1 -nEi '(^|[^a-z])(green|pass|passed|after|restore|restored)([^a-z]|$)|✓|绿|通过|恢复|退出码[[:space:]]*0|rc[[:space:]]*=[[:space:]]*0|exit[[:space:]]+0' 2>/dev/null || true)"
    STRONG_CMD="$(printf '%s\n' "$sect" | grep -m1 -nE '^[[:space:]]*(\$[[:space:]]|bash[[:space:]]|sh[[:space:]]|git[[:space:]]|team[[:space:]]|python3?[[:space:]]|node[[:space:]]|bun[[:space:]]|npm[[:space:]]|pnpm[[:space:]]|make[[:space:]]|cargo[[:space:]]|go[[:space:]]|pytest|\./|[A-Za-z0-9_.@+-]+/[A-Za-z0-9_.@+-]*\.sh)' 2>/dev/null || true)"
    [ -n "$STRONG_RED" ] && STRONG_RED_LN="$((STRONG_FLIP_LN + ${STRONG_RED%%:*} - 1))"
    [ -n "$STRONG_GREEN" ] && STRONG_GREEN_LN="$((STRONG_FLIP_LN + ${STRONG_GREEN%%:*} - 1))"
    [ -n "$STRONG_CMD" ] && STRONG_CMD_LN="$((STRONG_FLIP_LN + ${STRONG_CMD%%:*} - 1))"
  fi
  if [ -n "$STRONG_FLIP_HDR" ] && [ -n "$STRONG_RED" ] && [ -n "$STRONG_GREEN" ]; then
    STRONG_FLIP_STATUS="有"
  elif [ -z "$STRONG_FLIP_HDR" ]; then
    STRONG_FLIP_WHY="没有 flip/翻转/red before…green after/破坏实现 小节标题"
  elif [ -z "$STRONG_RED" ]; then
    STRONG_FLIP_WHY="翻转小节里没有失败(red)结果"
  else
    STRONG_FLIP_WHY="翻转小节里没有通过(green)结果"
  fi

  # ② 独立验证包：一条**路径**（不是词）+ 独立性声明
  #    路径接受：存在的脚本/目录（PM 要求：任何指向脚本/目录且真实存在的路径）、
  #    包形状路径（.../pkg/run.sh、docs/team/reports/<ID>-<agent>/pkg/...，未提交也算——
  #    记录里会注明“checkout 里没有这个路径”）。
  STRONG_INDEP="$(grep -nEi 'independent|not[[:space:]]+re(using|use)|does[[:space:]]+not[[:space:]]+reuse|from[[:space:]]+scratch|不复用|不依赖|独立(验证|复验|包|测试)|自写|从零|自有' "$rep" 2>/dev/null | grep -viE 'no[[:space:]]|没有|不存在|缺|merely|只是提到' | head -1 || true)"
  if [ -n "$STRONG_INDEP" ]; then STRONG_INDEP_LN="${STRONG_INDEP%%:*}"; fi
  local rep_rel="" tmp="" best_tok="" best_score=0 tok score pkgish script exists real
  case "$rep" in "$revdir"/*) rep_rel="${rep#"$revdir"/}" ;; esac
  tmp="$(mktemp)"
  sed 's#https\{0,1\}://[^ )]*##g' "$rep" > "$tmp" 2>/dev/null || cp "$rep" "$tmp"
  while IFS= read -r tok; do
    [ -n "$tok" ] || continue
    tok="$(printf '%s' "$tok" | sed 's/[.,;:)（(]*$//')"
    [ -n "$tok" ] || continue
    [ "$tok" = "$rep_rel" ] && continue
    local resp=""; resp="$(team_strong_resolve "$tok" "$revdir" "$rep")"
    exists=0; [ -n "$resp" ] && exists=1
    pkgish=0; script=0
    case "$tok" in
      *.sh|*.mjs|*.js|*.ts|*.py) script=1 ;;
    esac
    real=0
    # 「真实存在的脚本/目录」：目录 / 可执行 / 脚本后缀都算（`bash pkg/run.sh` 不需要 +x）
    if [ "$exists" = "1" ] && { [ -d "$resp" ] || [ -x "$resp" ] || [ "$script" = "1" ]; }; then real=1; fi
    case "$tok" in
      *pkg*|*package*|*verif*|*adversar*|*attack*|*flip*|*repro*) pkgish=1 ;;
    esac
    [ "$real" = "1" ] || [ "$pkgish" = "1" ] || [ "$script" = "1" ] || continue
    score=$((real * 4 + pkgish * 2 + script))
    if [ "$score" -gt "$best_score" ]; then best_score="$score"; best_tok="$tok"; fi
  done < <( { grep -nEo '([A-Za-z0-9_.@+-]+/)+[A-Za-z0-9_.@+-]+' "$tmp" 2>/dev/null || true; \
              grep -nEo '[A-Za-z0-9_.@+-]+\.(sh|mjs|js|ts|py)' "$tmp" 2>/dev/null || true; } | sed 's/^[0-9]*://' )
  rm -f "$tmp"
  if [ -n "$best_tok" ]; then
    STRONG_PATH="$best_tok"
    local res; res="$(team_strong_resolve "$best_tok" "$revdir" "$rep")"
    if [ -n "$res" ]; then
      case "$res" in
        "$revdir"/*) STRONG_PATH_STATE="checkout 里存在（$([ -d "$res" ] && echo 目录 || echo 文件)：${res#"$revdir"/}）" ;;
        *) STRONG_PATH_STATE="**不在 checkout 里**，但相对主工作树存在：${res#"$TEAM_MAIN_ROOT"/}（未随被验分支提交）" ;;
      esac
    else
      STRONG_PATH_STATE="**checkout 里没有这个路径（未随分支提交）**"
    fi
  fi
  if [ -n "$STRONG_PATH" ]; then
    STRONG_PKG_STATUS="有"
  else
    STRONG_PKG_WHY="报告里没有给出包/脚本的路径（只出现“独立”这种词不算；路径可以是 .../pkg/run.sh、docs/team/reports/<ID>-<agent>/pkg/… 或任何真实存在的脚本/目录）"
  fi

  [ "$STRONG_FLIP_STATUS" = "有" ] && STRONG_SCORE=$((STRONG_SCORE + 2))
  [ "$STRONG_PKG_STATUS" = "有" ] && STRONG_SCORE=$((STRONG_SCORE + 1))
  [ "$STRONG_FLIP_STATUS" = "有" ] && [ "$STRONG_PKG_STATUS" = "有" ] && STRONG_OK=1
  return 0
}

team_strong_scan() { # <checkout> <ID> → 打印复验记录用的「强复验」markdown 块
  local revdir="$1" id="$2" c r chosen="" best_rep="" best_score=-1 cand_list=""
  local -a cands=()
  for c in "$revdir/$TEAM_DOCS_DIR/reports/$id-"*.md; do [ -f "$c" ] && cands+=("$c"); done
  c="$(team_find_report "$id" 2>/dev/null || true)"
  if [ -n "$c" ] && [ -f "$c" ]; then
    local cr cd dup=0
    cr="$(readlink -f "$c" 2>/dev/null || printf '%s' "$c")"
    for cd in "${cands[@]:-}"; do
      [ -n "$cd" ] || continue
      [ "$(readlink -f "$cd" 2>/dev/null || printf '%s' "$cd")" = "$cr" ] && dup=1
    done
    [ "$dup" = "1" ] || cands+=("$c")
  fi
  for c in "${cands[@]:-}"; do
    [ -n "$c" ] || continue
    case "$c" in "$revdir"/*) cand_list="$cand_list\`${c#"$revdir"/}\`（checkout 内）　" ;; *) cand_list="$cand_list\`$c\`（主工作树/agent worktree）　" ;; esac
  done
  for c in "${cands[@]:-}"; do
    [ -n "$c" ] || continue
    team_strong_parse "$c" "$revdir"
    if [ "$STRONG_OK" = "1" ]; then chosen="$c"; best_rep="$c"; best_score=9; break; fi
    if [ "$STRONG_SCORE" -gt "$best_score" ]; then best_score="$STRONG_SCORE"; best_rep="$c"; fi
  done
  team_strong_parse "$best_rep" "$revdir"     # 重新解析被选中的那份（所有 STRONG_* 都用它渲染）

  printf '## 强复验（结构化判定：翻转证据 + 独立验证包）\n\n'
  printf -- '- 报告候选（%s）：%s\n' "${#cands[@]}" "${cand_list:-（无）}"
  if [ -n "$STRONG_REP" ]; then
    printf -- '- 采用：`%s`［%s］\n' "$STRONG_DISP" "$([ "$STRONG_IN_CHECKOUT" = "1" ] && echo '在被验的 checkout 里' || echo '不在 checkout 里（被验 revision 上没有这份报告）')"
  else
    printf -- '- 采用：（没有找到任务报告）\n'
  fi
  printf -- '- 判定规则（大小写不敏感，措辞对齐 templates/report.md.tmpl 与 references/protocol.md）：\n'
  printf -- '  **翻转** = 有「flip / flip evidence / red before…green after / break the implementation / 翻转 / 破坏」小节，且该小节里同时出现失败(red)与通过(green)结果；\n'
  printf -- '  **独立包** = 报告里给出一条**路径**（形如 `.../pkg/run.sh`、`docs/team/reports/<ID>-<agent>/pkg/...`，或任何真实存在的脚本/目录）；独立性声明只作提示项记录。\n'
  printf -- '- 命令行、路径是否存在只作提示项记录，不参与判定（避免“结论看起来比证据强”）。\n\n'
  printf '| 证据 | 结果 | 依据（文件:行 · 命中文本） |\n'
  printf '| --- | --- | --- |\n'
  printf '| 翻转小节 | %s | %s |\n' "$STRONG_FLIP_STATUS" "$([ -n "$STRONG_FLIP_LN" ] && printf '`%s:%s`「%s」' "$STRONG_DISP" "$STRONG_FLIP_LN" "$(team_strong_cell "$STRONG_FLIP_HDR")" || printf '（无）')"
  printf '| 翻转结果 red（失败侧） | %s | %s |\n' "$([ -n "$STRONG_RED" ] && echo 有 || echo 缺)" "$([ -n "$STRONG_RED_LN" ] && printf '`%s:%s`「%s」' "$STRONG_DISP" "$STRONG_RED_LN" "$(team_strong_cell "$STRONG_RED")" || printf '（无）')"
  printf '| 翻转结果 green（通过侧） | %s | %s |\n' "$([ -n "$STRONG_GREEN" ] && echo 有 || echo 缺)" "$([ -n "$STRONG_GREEN_LN" ] && printf '`%s:%s`「%s」' "$STRONG_DISP" "$STRONG_GREEN_LN" "$(team_strong_cell "$STRONG_GREEN")" || printf '（无）')"
  printf '| 可复现命令（提示项） | %s | %s |\n' "$([ -n "$STRONG_CMD" ] && echo 有 || echo 缺)" "$([ -n "$STRONG_CMD_LN" ] && printf '`%s:%s`「%s」' "$STRONG_DISP" "$STRONG_CMD_LN" "$(team_strong_cell "$STRONG_CMD")" || printf '（无：证据可以只是一个包路径，只要另一半有命令即可复核）')"
  printf '| 独立包路径 | %s | %s |\n' "$([ -n "$STRONG_PATH" ] && echo 有 || echo 缺)" "$([ -n "$STRONG_PATH" ] && printf '`%s`「%s」→ %s' "$STRONG_DISP" "$STRONG_PATH" "$STRONG_PATH_STATE" || printf '（无）')"
  printf '| 独立性声明（提示项） | %s | %s |\n' "$([ -n "$STRONG_INDEP" ] && echo 有 || echo 缺)" "$([ -n "$STRONG_INDEP" ] && printf '`%s:%s`「%s」' "$STRONG_DISP" "$STRONG_INDEP_LN" "$(team_strong_cell "$STRONG_INDEP")" || printf '（无）')"
  if [ "$STRONG_OK" = "1" ]; then
    printf '| **判定** | **满足强复验** | 翻转证据与独立包路径都可结构化复核%s |\n' "$([ -n "$STRONG_INDEP" ] && echo '' || echo '（提示：报告里没有独立性声明）')"
  else
    local why=""
    [ "$STRONG_FLIP_STATUS" = "缺" ] && why="翻转：$STRONG_FLIP_WHY"
    [ "$STRONG_PKG_STATUS" = "缺" ] && why="${why:+$why；}独立包：$STRONG_PKG_WHY"
    printf '| **判定** | **不满足（不阻塞合并，但里程碑收口前应补齐）** | 缺：%s |\n' "$why"
  fi
}

team_cmd_review() {
  team_require_docs
  local id="" branch="" no_gates=0 strong=0 revdir="" allow_unresolved=0 pre_merge=0 post_merge=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --branch) branch="${2:?}"; shift 2 ;;
      --no-gates) no_gates=1; shift ;;
      --strong) strong=1; shift ;;          # 强复验：结构化判定对抗性验证包 + finding 翻转证据（team_strong_scan）
      --allow-unresolved-branch) allow_unresolved=1; shift ;;   # 显式覆盖：给解析不到的分支/提交盖章（会写进记录）
      --dir) revdir="${2:?}"; shift 2 ;;    # PM 准备好的独立 checkout（skill 不碰 git）
      --pre-merge) pre_merge=1; shift ;;    # P76/D45：合并前查任务工作树里未入账的 <docs>/ 记录（不跑门禁、不写记录）
      --post-merge) post_merge=1; shift ;;  # P91/D49：合并后查这条分支相对保护分支又动了什么（不跑门禁、不写记录）
      -*) team_usage_die "review: 未知参数 $1" ;;
      *) id="$1"; shift ;;
    esac
  done
  [ -n "$id" ] || team_usage_die "review <ID> --dir <独立checkout> [--no-gates] [--strong] [--allow-unresolved-branch]
  或：review <ID> --pre-merge   # 合并前查这个任务工作树里未入账的 <docs>/ 记录（D45/P76；不跑门禁、不写记录）
  或：review <ID> --post-merge  # 合并后查这条分支相对 <保护分支> 又新增了什么（D49/P91；记录→取它，代码→非零）"
  [ "$pre_merge" = "0" ] || [ "$post_merge" = "0" ] || team_usage_die "review $id --pre-merge 与 --post-merge 不同用（一个是合并前、一个是合并后）"
  # P76/D45：--pre-merge 是合并门前置检查（只读；干净时零输出、退出码 0）。它不是一次复验：不跑门禁、
  # 不写记录、不动工作树，所以与复验专用的旋钮互斥 —— 含混用法直接拒绝，不猜。
  if [ "$pre_merge" = "1" ]; then
    [ -z "$revdir" ] || team_usage_die "review $id --pre-merge 不与 --dir 同用（它只查任务工作树，不是一次复验）"
    [ "$no_gates" = "0" ] || team_usage_die "review $id --pre-merge 不与 --no-gates 同用（它不跑门禁）"
    [ "$strong" = "0" ] || team_usage_die "review $id --pre-merge 不与 --strong 同用（它不跑门禁）"
    [ "$allow_unresolved" = "0" ] || team_usage_die "review $id --pre-merge 不与 --allow-unresolved-branch 同用"
    [ -z "$branch" ] || team_usage_die "review $id --pre-merge 不与 --branch 同用（任务分支由 state/refs 自动定位）"
    local pm_rc=0
    team_cmd_review_premerge "$id" || pm_rc=$?
    return "$pm_rc"
  fi
  # P91/D49：--post-merge 是合并后的核对（只读；不跑门禁、不写记录、不动工作树）—— 同样的互斥，含混用法直接拒绝。
  if [ "$post_merge" = "1" ]; then
    [ -z "$revdir" ] || team_usage_die "review $id --post-merge 不与 --dir 同用（它只比对分支与保护分支，不是一次复验）"
    [ "$no_gates" = "0" ] || team_usage_die "review $id --post-merge 不与 --no-gates 同用（它不跑门禁）"
    [ "$strong" = "0" ] || team_usage_die "review $id --post-merge 不与 --strong 同用（它不跑门禁）"
    [ "$allow_unresolved" = "0" ] || team_usage_die "review $id --post-merge 不与 --allow-unresolved-branch 同用"
    [ -z "$branch" ] || team_usage_die "review $id --post-merge 不与 --branch 同用（任务分支由 state/refs 自动定位）"
    local po_rc=0
    team_cmd_review_postmerge "$id" || po_rc=$?
    return "$po_rc"
  fi
  [ -n "$revdir" ] || team_die "review 需要 --dir <路径>：请 PM 自己准备独立 checkout（skill 不执行 git）
  例： git -C $TEAM_MAIN_ROOT worktree add --detach /tmp/review-$id <branch>
        $TEAM_CLI review $id --dir /tmp/review-$id"
  branch="$(team_resolve_branch "$id" "$branch")"

  # 用 PM 给的 checkout（只读使用：不 fetch、不 checkout、不改它）
  [ -d "$revdir" ] || team_die "目录不存在：$revdir"
  revdir="$(cd "$revdir" && pwd)"
  git -C "$revdir" rev-parse --is-inside-work-tree >/dev/null 2>&1 || team_die "$revdir 不是 git checkout"
  local branch_now; branch_now="$(git -C "$revdir" rev-parse --abbrev-ref HEAD 2>/dev/null || echo HEAD)"
  [ -z "$branch" ] && branch="$branch_now"
  local head; head="$(git -C "$revdir" rev-parse HEAD)"

  # ── checkout 必须真的对应该任务分支（V1.1 对抗性复核实测：拿 main / 别的任务分支 / 子目录
  #    都能拿到 PASS，而记录抬头照样写着任务分支 —— 复验就变成了"验错东西还盖章"）
  local revroot; revroot="$(git -C "$revdir" rev-parse --show-toplevel 2>/dev/null || true)"
  [ -n "$revroot" ] || team_die "$revdir 不是 git checkout（没有仓库根）"
  if [ "$(cd "$revroot" && pwd -P)" != "$(cd "$revdir" && pwd -P)" ]; then
    team_die "--dir 必须是 checkout 的**根目录**：$revdir 在仓库 $revroot 的子目录里
  → 换成根目录，或重新准备：git -C $TEAM_MAIN_ROOT worktree add --detach /tmp/review-$id $branch"
  fi
  # ── F7（V4.0·high）：--branch 解析不到时旧实现整段跳过一致性守卫 —— 任何干净的 checkout
  #    都能被盖上「分支: no-such-branch」的章，记录从此与真实验过的 revision 不符。
  #    现在默认 **fail closed**：解析不到就拒绝，并说清期望什么 ref、找到了哪些候选。
  #    合法场景（复验已删分支的历史提交）→ --allow-unresolved-branch，且写进复验记录。
  local want_head="" unresolved_override=0
  want_head="$(git -C "$TEAM_MAIN_ROOT" rev-parse --verify --quiet "$branch^{commit}" 2>/dev/null || true)"
  if [ -z "$want_head" ]; then
    if [ "$allow_unresolved" = "1" ] || [ "${TEAM_REVIEW_ALLOW_UNRESOLVED_BRANCH:-0}" = "1" ]; then
      unresolved_override=1
      team_warn "分支 $branch 在主工作树里解析不到：--allow-unresolved-branch 显式覆盖（会写进复验记录）"
    else
      local cands
      cands="$(git -C "$TEAM_MAIN_ROOT" for-each-ref --format='%(refname:short)' refs/heads/ 2>/dev/null | grep -F -- "$id" | head -5 || true)"
      [ -n "$cands" ] || cands="（没有名字里带 $id 的本地分支）"
      team_die "分支解析不到（不拒绝就会盖章到一个不存在的 revision）：$branch
  期望：在 $TEAM_MAIN_ROOT 里 \`$branch^{commit}\` 能解析成一个提交；实际解析不到
  --dir 的 HEAD：$(git -C "$revdir" rev-parse --short HEAD)（checkout 现在在：$branch_now）
  名字里带 $id 的本地分支：
$(printf '%s\n' "$cands" | sed 's/^/    /')
  → 用真实存在的分支重跑：$TEAM_CLI review $id --dir $revdir --branch <existing-branch>
  → 确实要给一个解析不到的分支/提交盖章（已删分支、外部 revision）：加 --allow-unresolved-branch（会写进复验记录）"
    fi
  fi
  if [ -n "$want_head" ] && [ "$want_head" != "$head" ] && [ "${TEAM_REVIEW_ANY_DIR:-0}" != "1" ]; then
    team_die "checkout 与任务分支不一致（复验会验错东西）：分支 $branch = ${want_head:0:9}，--dir 的 HEAD = ${head:0:9}
  → 重新准备：git -C $TEAM_MAIN_ROOT worktree add --detach /tmp/review-$id $branch
  → 确实要用这个 checkout（比如复验一个历史提交）：TEAM_REVIEW_ANY_DIR=1 $TEAM_CLI review $id --dir $revdir --branch ${head:0:9}"
  fi
  # ── F8 + F9（V4.0）：“干净”必须是真的。
  #    F8：TEAM_REVIEW_ALLOW_DIRTY=1 覆盖时旧实现照样打印「干净」、记录里没有脏树标注；
  #    F9：git status --porcelain 看不见 ignored 文件，门禁能读一个不在提交里的产物而记录说 PASS。
  #    现在：脏树/被忽略产物都记进记录（数量 + 路径头部 + 用的是哪个覆盖开关）；ignored 默认拒绝。
  local dirty_n=0 dirty_override=0 ignored_n=0 ignored_override=0 ignored_list="" artifacts_before=""
  dirty_n="$(git -C "$revdir" status --porcelain 2>/dev/null | grep -c . || true)"
  ignored_list="$(team_review_ignored_paths "$revdir")"
  ignored_n="$(printf '%s' "$ignored_list" | grep -c . || true)"
  artifacts_before="$(team_review_artifacts "$revdir")"
  if [ "${dirty_n:-0}" -gt 0 ] 2>/dev/null; then
    if [ "${TEAM_REVIEW_ALLOW_DIRTY:-0}" != "1" ]; then
      team_die "checkout 有 $dirty_n 处未提交改动：复验必须在干净提交上跑（否则盖章的不是分支上的代码）
$(git -C "$revdir" status --short | head -5)
  → 看是什么：git -C $revdir status --short
  → 干净重建：git -C $TEAM_MAIN_ROOT worktree remove --force $revdir && git -C $TEAM_MAIN_ROOT worktree add --detach $revdir $branch
  → 确认要在脏树上跑：TEAM_REVIEW_ALLOW_DIRTY=1 $TEAM_CLI review $id --dir $revdir"
    fi
    dirty_override=1
  fi
  if [ "${ignored_n:-0}" -gt 0 ] 2>/dev/null; then
    if [ "${TEAM_REVIEW_ALLOW_IGNORED:-0}" != "1" ]; then
      team_die "checkout 里有 $ignored_n 个被 .gitignore 忽略、不在提交里的产物（门禁会读到它们，而 status --porcelain 看不见）：
$(printf '%s\n' "$ignored_list" | head -5)
  → 干净重建：git -C $TEAM_MAIN_ROOT worktree remove --force $revdir && git -C $TEAM_MAIN_ROOT worktree add --detach $revdir $branch
  → 确认要在这种树上跑：TEAM_REVIEW_ALLOW_IGNORED=1 $TEAM_CLI review $id --dir $revdir"
    fi
    ignored_override=1
  fi
  local dir_state=""
  if [ "$dirty_override" = "1" ]; then dir_state="dirty: $dirty_n 处未提交改动（TEAM_REVIEW_ALLOW_DIRTY=1 覆盖）"; fi
  if [ "$ignored_override" = "1" ]; then dir_state="${dir_state:+$dir_state；}ignored: $ignored_n 个未提交产物（TEAM_REVIEW_ALLOW_IGNORED=1 覆盖）"; fi
  if [ "$unresolved_override" = "1" ]; then dir_state="${dir_state:+$dir_state；}分支 $branch 未解析（--allow-unresolved-branch 覆盖）"; fi
  [ -n "$dir_state" ] || dir_state="干净"
  if [ "$dirty_override$ignored_override$unresolved_override" = "000" ]; then
    team_ok "review checkout: $revdir @ ${head:0:9}（分支 $branch，$dir_state）"
  else
    team_warn "review checkout: $revdir @ ${head:0:9}（分支 $branch，$dir_state）"
  fi

  # 报告提交在 agent 分支上（合并前不出现在主工作树）：直接摘录进复验记录，
  # 不往主工作树拷文件（否则会让主工作树变脏、阻塞后续 squash merge）
  local report_excerpt="" branch_report
  for branch_report in "$revdir/$TEAM_DOCS_DIR/reports/$id-"*.md; do
    [ -f "$branch_report" ] || continue
    report_excerpt="$(cat "$branch_report")"
    team_ok "已摘录 agent 报告：${branch_report#"$revdir"/}"
  done

  # 门禁准备失败不算一次复验：不取锁，也不改旧记录或日志。
  # 发起方仓库（TEAM_MAIN_ROOT）的 Git 公共目录物理路径决定项目验收锁 P(A)：主检出/worktree/物理别名共用，
  # 独立 clone 不共用；不取 --dir 的仓库、不按 TMPDIR 或项目名选项目。
  local repo_common="" repo_lock_path=""
  if [ "$no_gates" = "0" ] && [ -n "$TEAM_GATES" ]; then
    repo_common="$(gate_lock_repo_common_dir "${TEAM_MAIN_ROOT:-}")" || {
      team_err "review：解析发起方仓库的 Git 公共目录失败（TEAM_MAIN_ROOT=${TEAM_MAIN_ROOT:-}）"
      return 1
    }
    repo_lock_path="$(gate_lock_project_path "$repo_common")"
    team_tmp_root_prepare || return 1
  fi
  mkdir -p "$TEAM_DOCS_ABS/reviews"
  local log="$TEAM_DOCS_ABS/reviews/$id-verify.log"
  local verdict="PASS" gates_out="" gate_timeout="${TEAM_REVIEW_TIMEOUT:-1800}" gates_marker="ran"
  local gate_elapsed="" gate_signal=""   # 门禁实际用时 / 被信号终止的信号名（写进复验记录）
  # G1（P26）：门禁锁的排队阶段与记账。queue_state: none（不执行门禁）/ held（祖先持有）/
  # queued（本次自己排队）/ oneshot（持有其他受管锁的子树只试一次、直接取得）/ noqueue（无法取锁，降级）/
  # broken（入场互斥检查拒绝）。
  local queue_state="none" queued_elapsed="" queue_holder="" used_lock="" lock_cap=""
  local lock_note="" refusal_text="" refusal_count="" refusal_flag=""
  local lock_broken="" lock_broken_kind="" lock_ancestor="" p_reused_pid=""
  if [ "$no_gates" = "1" ]; then
    verdict="SKIPPED"; gates_marker="none"
    gates_out="（--no-gates：PM 选择人工看 diff；**没有跑过任何门禁**，本记录不是 PASS 证据）"
  elif [ -z "$TEAM_GATES" ]; then
    verdict="UNKNOWN"; gates_marker="unconfigured"
    gates_out="（TEAM_GATES 未配置：无法自动判定，只能人工评审）"
  else
    # CEP 教训：池无超时 × 测试无 --test-timeout × bash timeout 设成 1800000s → 门禁挂死 85 分钟。
    # 所以门禁一律套硬超时；超时按失败处理并明确写进复验记录。
    # F10/F11（V4.0）：判定只认 timeout **包装器**的退出码（124=TERM 生效；137=TERM 被忽略后
    # 被 kill-after KILL），绝不 grep 门禁自己的日志 —— 旧实现既漏掉真挂死（GNU timeout 默认
    # 不打字），又把「日志里恰好有 timeout 字样」的普通失败记成 TIMEOUT。
    # F15（M6.5）：124/137 只是「可能是超时」，不是证据本身 —— 门禁自己 exit 124、或套件里某个测试
    # 把 124 传上来，也会被记成「被 deadline 杀死」（实测：同一次 smoke 一次记 TIMEOUT、一次记 FAIL）。
    # 现在两条证据都要：包装器退出码 **且** 实际用时确实贴住 deadline；否则就是 FAIL（被信号终止时
    # 把信号名字也记下来，不拿「超时」顶替「被杀」）。
    local runner=() used_timeout=0
    if team_have_cmd timeout && [ "${gate_timeout:-0}" -gt 0 ] 2>/dev/null; then
      runner=(timeout --verbose --signal=TERM --kill-after=60 "$gate_timeout")
      used_timeout=1
    fi
    # M25-①：门禁子进程**不许**继承复验覆盖项（TEAM_REVIEW_*）。
    local -a gate_env=() rev_var
    while IFS= read -r rev_var; do
      [ -n "$rev_var" ] && gate_env+=(-u "$rev_var")
    done < <(env | sed -n 's/^\(TEAM_REVIEW_[A-Za-z0-9_]*\)=.*$/\1/p')
    team_info "跑门禁：$TEAM_GATES（硬超时 ${gate_timeout}s；可调 TEAM_REVIEW_TIMEOUT）"

    # ── 排队阶段（scope-review-queue-by-project）───────────────────────────────────────────
    # 两个资源、两种身份：
    #   P(A)  项目验收锁：发起方仓库 Git 公共目录下的 `.teamsmith-review.lock`（fd 6，单文件）；
    #   M     Teamsmith 套件锁：只在入口收到**非空** TEAM_SMOKE_LOCK 时请求（fd 8 发布路径 / 9 伴生锁）。
    # 同仓同资源可复用祖先的证明；持有任何另一把受管锁的子树缺少资源时只试一次非阻塞取锁；
    # 真正的顶层才按原有 W/4W 轮询排队。新版不为子调用合成 TEAM_SMOKE_LOCK；SMOKE_LOCK 只是套件内部路径。
    local lock="" lock_comp="" m_requested=0
    if [ -n "${TEAM_SMOKE_LOCK:-}" ]; then
      m_requested=1; lock="$TEAM_SMOKE_LOCK"; lock_comp="$(gate_lock_companion_path "$lock")"
    fi
    local lock_dev_ino="" lock_identity="" lock_record_written=0 m_proof_fd=""
    local m_reused=0 m_own=0 m_oneshot=0 m_degraded=0 m_run_registered=0 m_record_side=""
    local p_own=0 p_oneshot=0 p_degraded=0 p_record_written=0 p_run_registered=0
    local p_identity="" p_dev_ino="" p_proof_fd="" p_proof_path=""
    local lock_cap_hit=0 gate_rc=0 gate_did_run=0
    local queue_block_kind="" queue_block_path=""
    # 显式双锁按实际等待对象分别记持有者；整体排队时间只在闸门计时记一次，不伪造每把锁各自的等候时长。
    local p_blocked=0 m_blocked=0 p_blocked_holder="" m_blocked_holder=""
    local inner_refused=0 inner_refused_resource="" inner_refused_holder="" inner_refused_reason=""
    local lock_wait lock_pat lock_silent
    lock_cap="${TEAM_SMOKE_LOCK_WAIT:-1800}"
    case "$lock_cap" in ''|*[!0-9]*) lock_cap=1800 ;; esac
    lock_wait="$lock_cap"
    local queue_started; queue_started="$(date +%s)"
    local entry_chain entry_msg
    entry_chain="$(gate_lock_ancestry_chain "$$" | tr '\n' ' ')"
    local lock_flock_ok=1
    command -v flock >/dev/null 2>&1 || lock_flock_ok=0

    # 1) 角色冲突：项目锁与显式套件配置若实际指向同一个文件，入场报告，不在一次调用里重复争抢同一 inode。
    if [ "$lock_flock_ok" = "1" ] && [ "$m_requested" = "1" ]; then
      local p_real m_real mc_real
      # realpath 解析失败（路径不存在）时退回原路径比较：这里只做角色冲突诊断，不改变锁路径。
      p_real="$(realpath -m -- "$repo_lock_path" 2>/dev/null || printf '%s' "$repo_lock_path")"
      m_real="$(realpath -m -- "$lock" 2>/dev/null || printf '%s' "$lock")"
      mc_real="$(realpath -m -- "$lock_comp" 2>/dev/null || printf '%s' "$lock_comp")"
      if [ "$p_real" = "$m_real" ] || [ "$p_real" = "$mc_real" ]; then
        lock_broken="入场角色冲突：项目验收锁与显式套件锁指向同一个文件（${p_real}）—— 同一次调用不在同一 inode 上重复争抢两个角色"
        lock_broken_kind="conflict"
        gate_rc=2
      elif [ -e "$repo_lock_path" ] && [ -e "$lock" ] \
        && [ "$(gate_lock_path_identity "$repo_lock_path")" = "$(gate_lock_path_identity "$lock")" ]; then
        lock_broken="入场角色冲突：项目验收锁与显式套件锁指向同一个文件（$(gate_lock_path_identity "$repo_lock_path")）—— 同一次调用不在同一 inode 上重复争抢两个角色"
        lock_broken_kind="conflict"
        gate_rc=2
      fi
    fi

    if [ -n "$lock_broken" ]; then
      team_err "$lock_broken → 本次**不跑门禁**（这不是对代码的判定）"
      queue_state="broken"
      queued_elapsed=0
    elif [ "$lock_flock_ok" != "1" ]; then
      queue_state="noqueue"
      queued_elapsed=0
      p_degraded=1; m_degraded=1
      team_warn "本机没有 flock → 门禁排队未启用（并发两套门禁时可能互相干扰；见 references/protocol.md §9b）"
    else
      # 2) 祖先证明（角色 + 锁文件身份 + 祖辈真实持锁描述符）；同锁复用，其它受管锁只试一次。
      local p_proof="" m_proof="" tree_locks=""
      # 证明读不到（/proc 缺失、记录不可读）就是「没有可复用的祖先持有」，随后按顶层等待（fail closed）。
      p_proof="$(gate_lock_prove_ancestor_locked "$repo_lock_path" project)" || p_proof=""
      if [ "$m_requested" = "1" ]; then
        m_proof="$(gate_lock_prove_ancestor_locked "$lock" suite)" || m_proof=""
      fi
      if [ -n "$p_proof" ]; then
        local pr_role pr_pid pr_fd pr_path pr_id cur_p_ino
        IFS=$'\t' read -r pr_role pr_pid pr_fd pr_path pr_id <<< "$p_proof"
        # 身份读不到（文件被移走等）时不复用祖先证明，随后照常尝试取锁。
        cur_p_ino="$(gate_lock_path_identity "$repo_lock_path")" || cur_p_ino=""
        if [ -n "$cur_p_ino" ] && [ "$cur_p_ino" = "$pr_id" ]; then
          p_reused_pid="$pr_pid"; p_proof_fd="$pr_fd"; p_proof_path="$pr_path"
        fi
      fi
      if [ -n "$m_proof" ]; then
        local mr_role mr_pid mr_fd mr_path mr_id cur_m_ino
        IFS=$'\t' read -r mr_role mr_pid mr_fd mr_path mr_id <<< "$m_proof"
        if [ "$mr_path" = "$lock_comp" ]; then
          cur_m_ino="$(gate_lock_path_identity "$lock_comp")" || cur_m_ino=""
        else
          cur_m_ino="$(gate_lock_path_identity "$lock")" || cur_m_ino=""
        fi
        if [ -n "$cur_m_ino" ] && [ "$cur_m_ino" = "$mr_id" ]; then
          lock_ancestor="$mr_pid"; m_reused=1; m_record_side="$mr_path"; m_proof_fd="$mr_fd"
        fi
      fi
      tree_locks="$(gate_lock_ancestor_managed_locks)" || tree_locks=""

      if [ -n "$p_reused_pid" ]; then
        queue_state="held"; queued_elapsed=0
        team_info "项目验收锁：已由祖辈 pid=${p_reused_pid} 持有（进程树 + starttime 证明 + 实际锁对象）→ 本次不排队"
      fi
      if [ "$m_reused" = "1" ]; then
        queue_state="held"; queued_elapsed=0
        team_info "门禁锁：已由祖辈 pid=${lock_ancestor} 持有（进程树 + starttime 证明 + 实际锁对象）→ 本次不排队"
      fi

      local p_have=0 m_have=0
      [ -n "$p_reused_pid" ] && p_have=1
      [ "$m_reused" = "1" ] && m_have=1
      local p_needed=1 m_needed="$m_requested"
      local tree_managed=0
      [ -n "$tree_locks" ] && tree_managed=1

      if [ "$tree_managed" = "1" ]; then
        # 已持有任何受管锁的子树：缺少的资源只做一次不阻塞取锁；忙 → 释放本次已取的部分、点名不进场。
        local nested_refuse=0 nf_resource="" nf_holder="" nf_reason=""
        if [ "$p_needed" = "1" ] && [ "$p_have" != "1" ] && [ "$p_own" != "1" ]; then
          local np=0
          gate_lock_acquire_project "$repo_lock_path" || np=$?
          if [ "$np" = "0" ]; then
            p_own=1; p_oneshot=1
            IFS=$'\t' read -r p_identity p_dev_ino < <(gate_lock_claim_identity_fd "$repo_lock_path" 6)
          elif [ "$np" = "1" ]; then
            nested_refuse=1; nf_resource="project"; nf_holder="$(gate_lock_describe "$repo_lock_path")"; nf_reason="同仓验收正在运行（内层不等待）"
          else
            p_degraded=1
            team_warn "项目验收锁 $repo_lock_path 建不了 → 同仓验收串行未启用（并发同仓复验时可能互相干扰）"
          fi
        fi
        if [ "$nested_refuse" = "0" ] && [ "$m_needed" = "1" ] && [ "$m_have" != "1" ] && [ "$m_own" != "1" ]; then
          local nm=0
          gate_lock_acquire_pair "$lock" || nm=$?
          if [ "$nm" = "0" ]; then
            m_own=1; m_oneshot=1
          elif [ "$nm" = "1" ] || [ "$nm" = "3" ]; then
            nested_refuse=1; nf_resource="suite"; nf_holder="$(gate_lock_describe_pair "$lock")"; nf_reason="机器门禁锁正被持有（内层不等待）"
          else
            m_degraded=1
            team_warn "锁文件 $lock 建不了 → 门禁排队未启用（并发两套门禁时可能互相干扰）"
          fi
        fi
        if [ "$nested_refuse" = "1" ]; then
          if [ "$p_own" = "1" ]; then gate_lock_release_project; p_own=0; p_identity=""; p_dev_ino=""; fi
          if [ "$m_own" = "1" ]; then gate_lock_release_pair; m_own=0; fi
          inner_refused=1; inner_refused_resource="$nf_resource"; inner_refused_holder="$nf_holder"; inner_refused_reason="$nf_reason"
          queued_elapsed=0
          gate_rc=1
          local nfr_rc=0
          gate_lock_refusal_record "review" "$nf_resource" "$nf_holder" "$nf_reason" || nfr_rc=$?
          team_err "内层验收未进入：资源=${nf_resource} 正被持有（${nf_holder}）→ 本次不等待、不重放命令（这不是对代码的判定）"
          if [ "$nfr_rc" = "2" ]; then team_err "本次未能把拒绝详情写入祖辈的本次运行状态"; fi
        elif [ "$p_own" = "1" ] || [ "$m_own" = "1" ]; then
          if [ "$queue_state" != "held" ]; then queue_state="oneshot"; fi
          queued_elapsed=0
        elif [ -z "$lock_ancestor" ] && [ "$queue_state" != "held" ]; then
          # 祖先只持有别的受管锁且所需资源都已在别处（无新增）时仍不是顶层排队
          queue_state="oneshot"; queued_elapsed=0
        fi
      else
        # 顶层：有界轮询，等满上限；显式双锁每轮先试 P、再试 M，一处忙即释放本轮新取得的全部部分。
        queue_state="queued"
        local lock_reported_for="" lock_waited_path="" lock_waited_id="" lock_probe_id=""
        local blocked_kind="" blocked_holder="" blocked_path="" blocked_rc=0
        while :; do
          blocked_kind=""; blocked_holder=""; blocked_path=""; blocked_rc=0
          local round_p=0 round_m=0 pp=0 mp=0
          if [ "$p_have" != "1" ] && [ "$p_own" != "1" ] && [ "$p_degraded" != "1" ]; then
            gate_lock_acquire_project "$repo_lock_path" || pp=$?
            if [ "$pp" = "0" ]; then p_own=1; round_p=1
            elif [ "$pp" = "1" ]; then blocked_kind="project"; blocked_rc=1
            else
              p_degraded=1
              team_warn "项目验收锁 $repo_lock_path 建不了 → 同仓验收串行未启用（并发同仓复验时可能互相干扰）"
            fi
          fi
          if [ -z "$blocked_kind" ] && [ "$m_needed" = "1" ] && [ "$m_have" != "1" ] && [ "$m_own" != "1" ] && [ "$m_degraded" != "1" ]; then
            gate_lock_acquire_pair "$lock" || mp=$?
            if [ "$mp" = "0" ]; then m_own=1; round_m=1
            elif [ "$mp" = "1" ] || [ "$mp" = "3" ]; then blocked_kind="suite"; blocked_rc="$mp"
            else
              m_degraded=1
              team_warn "锁文件 $lock 建不了 → 门禁排队未启用（并发两套门禁时可能互相干扰）"
            fi
          fi
          if [ -n "$blocked_kind" ]; then
            if [ "$round_p" = "1" ]; then gate_lock_release_project; p_own=0; fi
            if [ "$round_m" = "1" ]; then gate_lock_release_pair; m_own=0; fi
            if [ "$blocked_kind" = "project" ]; then
              blocked_path="$repo_lock_path"
              blocked_holder="$(gate_lock_describe "$repo_lock_path")"
              IFS=$'\t' read -r lock_cap lock_pat lock_silent _ < <(gate_lock_patience "$repo_lock_path" "$lock_wait")
              case "$lock_cap" in ''|*[!0-9]*) lock_cap="$lock_wait" ;; esac
              lock_note="$(gate_lock_patience_note "$lock_pat" "$lock_silent")"
            else
              if [ "$blocked_rc" = "1" ]; then blocked_path="$lock"; else blocked_path="$lock_comp"; fi
              blocked_holder="$(gate_lock_describe_pair "$lock")"
              IFS=$'\t' read -r lock_cap lock_pat lock_silent _ < <(gate_lock_patience_pair "$lock" "$lock_wait")
              case "$lock_cap" in ''|*[!0-9]*) lock_cap="$lock_wait" ;; esac
              lock_note="$(gate_lock_patience_note "$lock_pat" "$lock_silent")"
            fi
            if [ "$blocked_kind" = "project" ]; then
              p_blocked=1; p_blocked_holder="$blocked_holder"
            else
              m_blocked=1; m_blocked_holder="$blocked_holder"
            fi
            if [ -n "$lock_waited_path" ]; then
              lock_probe_id="$(gate_lock_path_identity "$lock_waited_path")" || lock_probe_id=""
              if [ "$lock_probe_id" != "$lock_waited_id" ]; then
                team_warn "我等的那把锁（$lock_waited_path）已经变了 —— 旧身份 ${lock_waited_id:-（已不在）}，现在 ${lock_probe_id:-（已不在）}；按路径重新解析后继续等"
              fi
              lock_waited_id="$lock_probe_id"
            fi
            if [ "$lock_reported_for" != "$blocked_kind:$blocked_path" ]; then
              lock_reported_for="$blocked_kind:$blocked_path"
              queue_holder="$blocked_holder"
              local role_label="门禁锁"
              [ "$blocked_kind" = "project" ] && role_label="项目验收锁"
              team_info "${role_label}正被持有（${queue_holder}）；排队，最多等 ${lock_cap}s（${lock_note}；下限 TEAM_SMOKE_LOCK_WAIT=${lock_wait}s，上限 4×=$(( lock_wait * 4 ))s；TEAM_SMOKE_LOCK_WAIT 可调）"
            fi
            if [ "$lock_waited_path" != "$blocked_path" ]; then
              lock_waited_path="$blocked_path"
              lock_waited_id="$(gate_lock_path_identity "$blocked_path")" || lock_waited_id=""
            fi
            queue_block_kind="$blocked_kind"; queue_block_path="$blocked_path"; queue_holder="$blocked_holder"
            queued_elapsed=$(( $(date +%s) - queue_started ))
            [ "$queued_elapsed" -lt 0 ] && queued_elapsed=0
            if [ "$queued_elapsed" -ge "$lock_cap" ]; then
              lock_cap_hit=1; gate_rc=1
              break
            fi
            sleep 1
          else
            break
          fi
        done
        if [ "$lock_cap_hit" = "0" ]; then
          queued_elapsed=$(( $(date +%s) - queue_started ))
          [ "$queued_elapsed" -lt 0 ] && queued_elapsed=0
          if [ "$p_own" = "1" ] && [ -z "$p_dev_ino" ]; then
            IFS=$'\t' read -r p_identity p_dev_ino < <(gate_lock_claim_identity_fd "$repo_lock_path" 6)
          fi
        fi
      fi

      # 3) 记录：只在完整取得所需资源后发布；P 侧入场检查先于写记录（不覆盖旧活持有者的记录）。
      local GATE_AGENT_V GATE_WT_V GATE_EXP_V GATE_BND_V GATE_SECS_V
      GATE_AGENT_V="$(gate_lock_seat_of_dir "${TEAM_CWD:-$PWD}")"
      GATE_WT_V="$(gate_lock_worktree_of_dir "${TEAM_CWD:-$PWD}")"
      # 普通项目验收没有 Teamsmith 套件估计：不要读取随维护源码提供的 smoke/预算表。
      # 只有入口显式请求套件锁时才沿用原估计；精简安装缺表仍由 gate_lock_expected 返回既有的 0/0/0。
      GATE_EXP_V=0 GATE_BND_V=0 GATE_SECS_V=0
      if [ "$m_requested" = "1" ]; then
        IFS=$'\t' read -r GATE_EXP_V GATE_BND_V GATE_SECS_V \
          < <(gate_lock_expected "${TEAM_SKILL_DIR:-$SELF_DIR/..}/tests/smoke.sh" "${TEAM_SKILL_DIR:-$SELF_DIR/..}/tests/section-budgets.tsv")
      fi
      export GATE_KIND=top GATE_CMD="team review $id" GATE_NOLOCK=0 GATE_ANCESTOR=-
      export GATE_AGENT="$GATE_AGENT_V" GATE_WT="$GATE_WT_V"
      export GATE_STARTED="$(date +%s)" GATE_HB=-
      export GATE_EXP="$GATE_EXP_V" GATE_BND="$GATE_BND_V" GATE_SECS="$GATE_SECS_V"
      if [ "$lock_cap_hit" = "0" ] && [ "$inner_refused" = "0" ] && [ -z "$lock_broken" ]; then
        if [ "$p_own" = "1" ]; then
          local pe_msg="" pe_rc=0
          pe_msg="$(gate_lock_entry_conflict "$repo_lock_path" "$p_dev_ino" "$$" "$entry_chain")" || pe_rc=$?
          if [ "$pe_rc" = "1" ]; then
            lock_broken="项目验收锁入场检查：${pe_msg:-检测到另一个活着的运行登记着另一个身份}"
            lock_broken_kind="conflict"
            team_err "入场检查：${pe_msg:-另一个活着的运行登记着另一个身份} → 本次**不跑门禁**（互斥已经断了；这不是对代码的判定）"
            gate_rc=2
          elif [ "$pe_rc" != "0" ]; then
            lock_broken="项目验收锁入场检查读取故障（rc=$pe_rc）：${pe_msg:-无详情}"
            lock_broken_kind="read"
            team_err "入场检查读取故障：${pe_msg:-无详情} → 本次**不跑门禁**（无法确认互斥；这不是对代码的判定）"
            gate_rc=2
          elif gate_lock_holder_claimable "$repo_lock_path" "$$"; then
            gate_lock_write_holder "$repo_lock_path" "$$" top "team review $id" "$GATE_AGENT_V" "$GATE_WT_V" \
              "$GATE_STARTED" "$GATE_EXP_V" "$GATE_BND_V" "$GATE_SECS_V" 0 - - "$p_identity" "$p_dev_ino" project \
              && p_record_written=1
          else
            team_warn "拿到项目验收锁了，但 $(gate_lock_holder_file "$repo_lock_path") 里的持有记录是**另一个活着的进程**（$(gate_lock_describe_one "$(gate_lock_holder_file "$repo_lock_path")")）→ 不覆写它"
          fi
        elif [ -n "$p_reused_pid" ]; then
          gate_lock_register_run "$p_proof_path" "$$" nested "team review $id" "$GATE_AGENT_V" "$GATE_WT_V" \
            "$GATE_STARTED" "$GATE_EXP_V" "$GATE_BND_V" "$GATE_SECS_V" 0 "$p_reused_pid" - - - project
          p_run_registered=1
        fi
        if [ -z "$lock_broken" ] && [ "$m_requested" = "1" ]; then
          if [ "$m_own" = "1" ]; then
            # 取锁时刷 mtime 让按年龄清理的清理器认出活锁；touch 失败只影响那一提示，不改变互斥。
            touch "$lock" "$lock_comp" 2>/dev/null || true
            IFS=$'\t' read -r lock_identity lock_dev_ino < <(gate_lock_claim_identity "$lock_comp")
            if gate_lock_holder_claimable "$lock_comp" "$$"; then
              gate_lock_write_holder "$lock_comp" "$$" top "team review $id" "$GATE_AGENT_V" "$GATE_WT_V" \
                "$GATE_STARTED" "$GATE_EXP_V" "$GATE_BND_V" "$GATE_SECS_V" 0 - - "$lock_identity" "$lock_dev_ino" suite \
                && lock_record_written=1
            else
              team_warn "拿到锁了，但 $(gate_lock_holder_file "$lock_comp") 里的持有记录是**另一个活着的进程**（$(gate_lock_describe_one "$(gate_lock_holder_file "$lock_comp")")）→ 不覆写它"
            fi
            local me_msg="" me_rc=0
            me_msg="$(gate_lock_entry_conflict "$lock_comp" "$lock_dev_ino" "$$" "$entry_chain")" || me_rc=$?
            if [ "$me_rc" = "1" ]; then
              lock_broken="门禁锁入场检查：${me_msg:-检测到另一个活着的运行登记着另一个身份}"
              lock_broken_kind="conflict"
              team_err "入场检查：${me_msg:-另一个活着的运行登记着另一个身份} → 本次**不跑门禁**（互斥已经断了；这不是对代码的判定）"
              gate_rc=2
            elif [ "$me_rc" != "0" ]; then
              lock_broken="门禁锁入场检查读取故障（rc=$me_rc）：${me_msg:-无详情}"
              lock_broken_kind="read"
              team_err "入场检查读取故障：${me_msg:-无详情} → 本次**不跑门禁**（无法确认互斥；这不是对代码的判定）"
              gate_rc=2
            fi
          elif [ "$m_reused" = "1" ]; then
            gate_lock_register_run "$m_record_side" "$$" nested "team review $id" "$GATE_AGENT_V" "$GATE_WT_V" \
              "$GATE_STARTED" "$GATE_EXP_V" "$GATE_BND_V" "$GATE_SECS_V" 0 "$lock_ancestor" - - - suite
            m_run_registered=1
          fi
          if [ "$m_own" = "1" ] || [ "$m_reused" = "1" ]; then used_lock="$lock"; fi
        fi
      fi
    fi

    local gate_started grace deadline_min lock_now
    local -a gate_cmd=()
    gate_cmd+=(${runner[@]+"${runner[@]}"} env ${gate_env[@]+"${gate_env[@]}"} bash -c "$TEAM_GATES")
    local review_state_dir="" state_failed=0 refusal_state="clean"
    local review_tmp_root=""
    if [ -n "$lock_broken" ] || [ "$lock_cap_hit" = "1" ] || [ "$inner_refused" = "1" ]; then
      : > "$log"
    else
      # 4) 本次运行状态目录（fd 7；预建 not-refused）。预建/核对失败不允许通过。
      # 预期故障：临时根解析/状态目录建立失败 → state_failed，下面按「验收未完成」判 FAIL，不静默通过。
      review_tmp_root="$(team_tmp_root)" || state_failed=1
      if [ "$state_failed" = "0" ]; then
        review_state_dir="$(gate_lock_state_create "$review_tmp_root" "$$.$RANDOM")" || state_failed=1
      fi
      if [ "$state_failed" = "0" ]; then
        # 预期故障：fd 7 打不开或 /proc 核对不到这个目录 → 无法归属内层拒绝 → state_failed 判 FAIL。
        { exec 7<"$review_state_dir"; } 2>/dev/null || state_failed=1
        if [ "$state_failed" = "0" ]; then
          # /proc 不可读或 fd 7 不指向本轮目录都让核对为空/不符 → state_failed（不许当作干净通过）。
          local fd7_link=""; fd7_link="$(readlink "/proc/$$/fd/7" 2>/dev/null)" || fd7_link=""
          [ "$fd7_link" = "$review_state_dir" ] || state_failed=1
        fi
      fi
      if [ "$state_failed" = "1" ]; then
        gate_rc=1
        : > "$log"
      else
        gate_did_run=1
        # 只量实际命令，不把入场检查、排队或锁的收尾算进硬超时证据。
        gate_started="$(date +%s)"
        ( cd "$revdir" && "${gate_cmd[@]}" 6>&- 7>&- 8>&- 9>&- ) > "$log" 2>&1 < /dev/null || gate_rc=$?
        gate_elapsed=$(( $(date +%s) - gate_started ))
        # 预期故障：状态目录读失败不是 clean，而是 broken（下面按验收未完成判 FAIL）。
        refusal_state="$(gate_lock_state_read "$review_state_dir")" || refusal_state=$'broken\t状态读取失败'
      fi
    fi
    # 收尾：只删**自己**写的持有者记录与本次登记（锁文件永不 unlink；别人的活记录绝不碰）；关闭 fd 7 并清状态目录。
    if [ "$p_run_registered" = "1" ] && [ -n "$p_proof_path" ]; then gate_lock_remove_run "$p_proof_path" "$$"; fi
    if [ "$m_run_registered" = "1" ] && [ -n "$m_record_side" ]; then gate_lock_remove_run "$m_record_side" "$$"; fi
    if [ "$p_record_written" = "1" ] && gate_lock_holder_claimable "$repo_lock_path" "$$"; then
      gate_lock_remove_holder "$repo_lock_path"
      # 正常处理：runs 目录可能已被别人删掉或非空，收尾只尽力删空目录，不影响已写好的记录。
      rmdir "$repo_lock_path.runs" 2>/dev/null || true
    fi
    if [ "$lock_record_written" = "1" ] && [ -n "$lock_comp" ] && gate_lock_holder_claimable "$lock_comp" "$$"; then
      gate_lock_remove_holder "$lock_comp"
      # 正常处理：可选 runs 目录收尾删空，失败不影响判定（记录已在上一步删除）。
      rmdir "$lock_comp.runs" 2>/dev/null || true
    fi
    if [ -n "$review_state_dir" ]; then
      # 正常处理：判定与状态读取都已完成，关闭 fd 7 并清私有状态目录；清理失败不改变判定。
      { exec 7<&-; } 2>/dev/null || true
      rm -rf "$review_state_dir" 2>/dev/null || true
    fi
    # 入场检查拒绝（互斥已断 / 角色冲突）或排队撞上限 / 内层拒绝 / 状态目录失败：门禁不跑。
    if [ -n "$lock_broken" ] && [ "$gate_did_run" = "0" ]; then
      verdict="FAIL"
      gates_marker="mutexbroken"
      queue_state="broken"
      [ -n "$lock_comp" ] && queue_holder="$(gate_lock_describe_pair "$lock")"
      used_lock="${used_lock:-$lock}"
      if [ "$lock_broken_kind" = "read" ]; then
        gates_out="（入场检查读取故障：**门禁没有运行**。${lock_broken}。这不是对代码的判定 —— 修复锁记录读取后重跑。）"
      else
        gates_out="（互斥已断：**门禁没有运行**。${lock_broken}。这不是对代码的判定 —— 等那个运行结束后重跑。）"
      fi
      used_timeout=0
    elif [ "$lock_cap_hit" = "1" ]; then
      verdict="FAIL"
      gates_marker="queuecap"
      if [ "$queue_block_kind" = "project" ]; then
        queue_holder="$(gate_lock_describe "$repo_lock_path")"
        used_lock="$repo_lock_path"
        gates_out="（项目验收锁排队超过上限 ${lock_cap}s：**门禁没有运行**。持锁者：${queue_holder}。${lock_note}这不是对代码的判定 —— 等持锁者结束，或抬 TEAM_SMOKE_LOCK_WAIT 后重跑。）"
        team_err "项目验收锁排队超过上限 ${lock_cap}s → 门禁没有运行（持锁者：${queue_holder}；${lock_note}）"
      else
        queue_holder="$(gate_lock_describe_pair "$lock")"
        used_lock="$lock"
        gates_out="（门禁锁排队超过上限 ${lock_cap}s：**门禁没有运行**。持锁者：${queue_holder}。${lock_note}这不是对代码的判定 —— 等持锁者结束，或抬 TEAM_SMOKE_LOCK_WAIT 后重跑。）"
        team_err "门禁锁排队超过上限 ${lock_cap}s → 门禁没有运行（持锁者：${queue_holder}；${lock_note}）"
      fi
      used_timeout=0
    elif [ "$inner_refused" = "1" ]; then
      verdict="FAIL"
      gates_marker="innerrefused"
      used_timeout=0
      gates_out="（内层验收未进入：资源=${inner_refused_resource} 正被持有（${inner_refused_holder}）；${inner_refused_reason}。**门禁没有运行** —— 不等待、不重放命令；这不是对代码的判定。）"
    elif [ "$state_failed" = "1" ]; then
      verdict="FAIL"
      gates_marker="incomplete"
      used_timeout=0
      gates_out="（本次运行状态目录建立/核对失败：**门禁没有运行**；验收未完成，无法确认内层没有拒绝。）"
    fi
    grace="${TEAM_REVIEW_TIMEOUT_GRACE:-2}"
    case "$grace" in ''|*[!0-9]*) grace=2 ;; esac
    deadline_min=$(( gate_timeout - grace ))
    [ "$deadline_min" -lt 0 ] && deadline_min=0
    if [ "$gate_did_run" = "1" ]; then
      if [ "$gate_rc" -eq 0 ]; then
        verdict="PASS"
      else
        verdict="FAIL"
        if [ "$used_timeout" = "1" ] && [ -n "$gate_elapsed" ] && [ "$gate_elapsed" -ge "$deadline_min" ]; then
          case "$gate_rc" in
            124) verdict="TIMEOUT"
                 printf '\n[teamsmith] 门禁在 %ss 未结束，被硬超时终止（timeout 包装器退出码 124：TERM 生效；实际用时 %ss；判定 TIMEOUT→按失败处理）\n' "$gate_timeout" "$gate_elapsed" >> "$log" ;;
            137) verdict="TIMEOUT"
                 printf '\n[teamsmith] 门禁在 %ss 未结束，TERM 被忽略后被 kill-after KILL（timeout 包装器退出码 137；实际用时 %ss；判定 TIMEOUT→按失败处理）\n' "$gate_timeout" "$gate_elapsed" >> "$log" ;;
          esac
        fi
        if [ "$verdict" = "FAIL" ]; then
          case "$gate_rc" in
            124) printf '\n[teamsmith] 门禁退出码 124，但实际只跑了 %ss（< 硬超时 %ss − %ss 宽限）：这是门禁**自己**返回 124，不是被 deadline 杀死的 → 判定 FAIL\n' "$gate_elapsed" "$gate_timeout" "$grace" >> "$log" ;;
            137) gate_signal="SIGKILL"
                 printf '\n[teamsmith] 门禁退出码 137（SIGKILL），但实际只跑了 %ss（< 硬超时 %ss − %ss 宽限）：不是被 deadline 杀死的（外部 kill -9 / OOM 也会这样） → 判定 FAIL\n' "$gate_elapsed" "$gate_timeout" "$grace" >> "$log" ;;
            125) printf '\n[teamsmith] timeout 包装器自身失败（退出码 125，如不支持 --verbose）：门禁结果未知 → 判定 FAIL（实际用时 %ss）\n' "$gate_elapsed" >> "$log" ;;
            *)   if [ "$gate_rc" -gt 128 ]; then
                   gate_signal="$(team_review_signal_name "$(( gate_rc - 128 ))")"
                   printf '\n[teamsmith] 门禁被信号终止（退出码 %s，$gate_signal；实际用时 %ss）：不是超时 → 判定 FAIL\n' "$gate_rc" "$gate_elapsed" >> "$log"
                 fi ;;
          esac
        fi
      fi
      # 门禁跑完后复核「我还握着入场时那个 inode 吗」—— P 与 M 各自持有才复核。
      if [ "$p_own" = "1" ] && [ -n "$p_dev_ino" ]; then
        p_now="$(gate_lock_snapshot "$repo_lock_path" "$p_identity" "$p_dev_ino" "$$")"
        case "$p_now" in
          ok|'') ;;
          *) lock_broken="$(printf '%s' "$p_now" | cut -s -f1) 现场：$(printf '%s' "$p_now" | cut -s -f2-)"
             team_err "项目验收锁运行期间互斥被破坏（$(printf '%s' "$p_now" | tr '\t' ' ')）→ 这次判定不可信，判 FAIL"
             verdict="FAIL"; gates_marker="mutexbroken" ;;
        esac
      fi
      if [ "$m_own" = "1" ] && [ -n "$lock_dev_ino" ]; then
        lock_now="$(gate_lock_snapshot "$lock_comp" "$lock_identity" "$lock_dev_ino" "$$")"
        case "$lock_now" in
          ok|'') ;;
          *) lock_broken="$(printf '%s' "$lock_now" | cut -s -f1) 现场：$(printf '%s' "$lock_now" | cut -s -f2-)"
             team_err "门禁运行期间互斥被破坏（$(printf '%s' "$lock_now" | tr '\t' ' ')）→ 这次判定不可信，判 FAIL"
             verdict="FAIL"; gates_marker="mutexbroken" ;;
        esac
      fi
      # 构造最终判定前读取本次状态：真硬超时仍 TIMEOUT 并另记已知拒绝；否则取消「尚无拒绝」即 FAIL。
      local rf_kind="${refusal_state%%$'\t'*}" rf_rest="" rf_lines=""
      [ "$refusal_state" != "$rf_kind" ] && rf_rest="${refusal_state#*$'\t'}"
      case "$rf_kind" in
        clean) ;;
        refused)
          rf_lines="$(printf '%s\n' "$refusal_state" | sed -n '2,$p')"
          # grep -c 在 0 行时返回 1：计数为 0 是正常结果（详情文件存在但为空），保留 0 继续判未完成。
          refusal_count="$(printf '%s\n' "$rf_lines" | grep -c .)" || refusal_count=0
          local refusal_detail="" rf_line
          while IFS= read -r rf_line; do
            [ -n "$rf_line" ] || continue
            rf_line="${rf_line//$'\t'/ }"
            if [ -n "$refusal_detail" ]; then refusal_detail="$refusal_detail；$rf_line"; else refusal_detail="$rf_line"; fi
          done <<< "$rf_lines"
          refusal_text="验收未完成：内层步骤未运行（已知拒绝 ${refusal_count} 条）：${refusal_detail}"
          if [ "$verdict" = "TIMEOUT" ]; then
            refusal_flag="· inner refusal recorded（另记内层拒绝）"
          else
            refusal_flag="· gate incomplete（内层步骤未运行：验收未完成）"
            verdict="FAIL"; gates_marker="incomplete"
          fi ;;
        refused-nodetail)
          refusal_text="验收未完成，未能保存内层拒绝详情"
          if [ "$verdict" = "TIMEOUT" ]; then
            refusal_flag="· inner refusal recorded（另记内层拒绝）"
          else
            refusal_flag="· gate incomplete（内层步骤未运行：验收未完成）"
            verdict="FAIL"; gates_marker="incomplete"
          fi ;;
        broken)
          refusal_text="验收未完成：本次运行状态无法读取/核对（${rf_rest:-读取失败}）"
          if [ "$verdict" = "TIMEOUT" ]; then
            refusal_flag="· inner refusal recorded（另记内层拒绝）"
          else
            refusal_flag="· gate incomplete（内层步骤未运行：验收未完成）"
            verdict="FAIL"; gates_marker="incomplete"
          fi ;;
      esac
    fi
    if [ "$gate_did_run" = "1" ]; then gates_out="$(tail -25 "$log")"; fi
    if [ -n "$lock_broken" ] && [ "$gate_did_run" = "1" ]; then
      gates_out="（互斥在运行期间被破坏，这次判定不可信；判 FAIL。现场：${lock_broken}）$(printf '\n')${gates_out}"
    fi
    if [ -n "$refusal_text" ]; then
      gates_out="（${refusal_text}）$(printf '\n')${gates_out}"
    fi
    if [ "$gate_did_run" = "1" ]; then
      team_ok "门禁输出：${log#"$TEAM_MAIN_ROOT"/}（${verdict}，${gate_elapsed}s）"
    else
      team_ok "门禁输出：${log#"$TEAM_MAIN_ROOT"/}（${verdict}，未运行）"
    fi
  fi
  # F9 的后半：门禁自己会在 checkout 里造东西（未跟踪/被忽略的产物）——
  # 也要记进记录（前/后对比），这样“盖章的代码”和“门禁实际读到的树”之间的差别是可见的。
  local artifacts_after="" artifacts_new=""
  artifacts_after="$(team_review_artifacts "$revdir")"
  artifacts_new="$(comm -13 <(printf '%s\n' "$artifacts_before" | sort -u) <(printf '%s\n' "$artifacts_after" | sort -u) 2>/dev/null | sed '/^$/d' || true)"

  local diffstat commits changed
  diffstat="$(git -C "$revdir" diff --stat "$TEAM_PROTECTED_BRANCH...HEAD" 2>/dev/null | tail -1 || true)"
  commits="$(git -C "$revdir" log --oneline --no-decorate "$TEAM_PROTECTED_BRANCH..HEAD" 2>/dev/null | head -40 || true)"
  changed="$(git -C "$revdir" diff --name-status "$TEAM_PROTECTED_BRANCH...HEAD" 2>/dev/null | head -200 || true)"

  # 强复验（CEP 的实践）：要求证据表明「测试真的会失败」——对抗性验证包 + finding 测试翻转。
  # F13/F14（V4.0）：旧实现是纯关键词 grep（提到就“有”，按 M4.1 的英文写法却“缺”），
  # 现在由 team_strong_scan 按结构判定，并把「看了什么、命中哪一行、缺哪一条」写进复验记录。
  local strong_lines=""
  if [ "$strong" = "1" ]; then
    strong_lines="$(team_strong_scan "$revdir" "$id")"
    # 注意：别用 `printf ... | grep -q`（grep 提前退出 + pipefail ⇒ 误报“证据不完整”）
    case "$strong_lines" in
      *'| **判定** | **满足强复验** |'*) ;;
      *) team_warn "强复验证据不完整：看复验记录里的结构化清单（缺什么、在哪一行看到的）" ;;
    esac
  fi

  local report="$TEAM_DOCS_ABS/reviews/$id.md"
  # F8/F9/F12：抬头里把这些“本记录不是在干净树上跑的门禁结果”的事实一次性标清，
  # 读到记录/摘要的人不需要再去 checkout 现场猜。
  local head_flags=""
  [ "$dirty_override" = "1" ] && head_flags="$head_flags · checkout: dirty $dirty_n file(s) (override)"
  [ "$ignored_override" = "1" ] && head_flags="$head_flags · checkout: ignored $ignored_n artifact(s) (override)"
  [ "$unresolved_override" = "1" ] && head_flags="$head_flags · branch-unresolved (override)"
  [ "$gates_marker" = "none" ] && head_flags="$head_flags · gates: none"
  [ "$gates_marker" = "queuecap" ] && head_flags="$head_flags · gate queue cap exceeded（门禁没跑）"
  # P287：互斥被破坏（入场检查拒绝 → 门禁没跑；或跑完复核发现锁没了 → 判定不可信）。抬头里点名，
  # 与 `queuecap` 同形 —— 这条也必须是机器可读的。
  [ "$gates_marker" = "mutexbroken" ] && head_flags="$head_flags · gate mutex broken（互斥被破坏：判定不可信）"
  [ "$gates_marker" = "innerrefused" ] && head_flags="$head_flags · gate inner refused（内层验收未进入：门禁没跑）"
  [ -n "$refusal_flag" ] && head_flags="$head_flags $refusal_flag"
  [ "$gates_marker" = "incomplete" ] && [ -z "$refusal_flag" ] && head_flags="$head_flags · gate incomplete（内层步骤未运行：验收未完成）"
  # 被信号终止（不是超时）：把信号名写进抬头，别拿「超时」顶替「被杀」（M6.5 / F15）
  [ -n "$gate_signal" ] && head_flags="$head_flags · gate killed: $gate_signal"
  local executor; executor="$(team_sender_from_dir)"; [ -n "$executor" ] || executor="unknown"
  {
    printf '# %s · 独立复验\n\n' "$id"
    printf '时间: %s · 分支: `%s` · HEAD: `%s` · 判定: **%s**%s\n\n' "$(team_timestamp)" "$branch" "${head:0:9}" "$verdict" "$head_flags"
    printf '## 复验方式\n\n'
    printf -- '- 实际执行者：`%s`（从调用者的运行时工作树身份解析；与 checkout 准备者、实现作者及 PM 接受分开）\n' "$executor"
    printf -- '- 独立 checkout：`%s`（PM 准备；被验内容只读，不信任 agent 工作区）\n' "$revdir"
    printf -- '- 记录绑定：本判定只对上面的 HEAD `%s` 负责（分支再动一格，digest/status 会把它重新列为待复验）\n' "${head:0:9}"
    printf -- '- 门禁命令：`%s`（硬超时 %ss%s；TIMEOUT 需要「包装器 124/137 + 用时贴住 deadline」两条证据，按失败处理）\n' \
      "${TEAM_GATES:-<未配置>}" "${TEAM_REVIEW_TIMEOUT:-1800}" "${gate_elapsed:+，实际用时 ${gate_elapsed}s}"
    # G1（P26）：排队与运行分开记账 —— 硬超时只量「运行」，排队是 review 自己的有上限阶段。
    # `limit=… queued=… ran=…` 是刻意的机器可读形（场景要的就是两个区间分开、各不相同）。
    if [ "$gates_marker" != "none" ] && [ "$gates_marker" != "unconfigured" ]; then
      local q_acc r_acc
      case "$queued_elapsed" in ''|*[!0-9]*) q_acc="?" ;; *) q_acc="$queued_elapsed" ;; esac
      case "$gate_elapsed" in ''|*[!0-9]*) r_acc="?" ;; *) r_acc="$gate_elapsed" ;; esac
      if [ -n "${repo_lock_path:-}" ]; then
        if [ "${queue_state:-}" = "queued" ] && [ "${queue_block_kind:-}" = "project" ] && [ "$gates_marker" = "queuecap" ]; then
          printf -- '- 项目验收锁：`%s`；排队等满上限 %ss 仍未拿到（持有者：%s）\n' "$repo_lock_path" "$lock_cap" "${queue_holder:-未知}"
        elif [ -n "${p_reused_pid:-}" ]; then
          printf -- '- 项目验收锁：`%s`；**已由祖先持有**（进程树 + starttime 证明：祖辈 pid=%s；实际锁对象 fd=%s）→ 本次不排队（queued=0s）\n' "$repo_lock_path" "$p_reused_pid" "${p_proof_fd:--}"
        elif [ "${p_own:-0}" = "1" ]; then
          if [ "${p_oneshot:-0}" = "1" ]; then
            printf -- '- 项目验收锁：`%s`；直接取得（未排队；持有其他受管锁只试一次）\n' "$repo_lock_path"
          elif [ "${m_requested:-0}" = "1" ]; then
            if [ "${p_blocked:-0}" = "1" ]; then
              printf -- '- 项目验收锁：`%s`；本次等待后取得（持有者：%s；整体排队见闸门计时）\n' "$repo_lock_path" "${p_blocked_holder:-未知}"
            else
              printf -- '- 项目验收锁：`%s`；本次直接取得（未阻塞；整体排队见闸门计时）\n' "$repo_lock_path"
            fi
          else
            printf -- '- 项目验收锁：`%s`；本次排队 %ss（上限 %ss，持有者：%s）\n' "$repo_lock_path" "$q_acc" "$lock_cap" "${queue_holder:-未知}"
          fi
        fi
      fi
      if [ "${m_requested:-0}" = "1" ]; then
        if [ "${m_reused:-0}" = "1" ]; then
          printf -- '- 门禁锁：`%s`；**已由祖先持有**（进程树 + starttime 证明：祖辈 pid=%s；实际锁对象 fd=%s）→ 本次不排队（queued=0s；避免与自己祖先死锁）\n' "${lock:-}" "${lock_ancestor:--}" "${m_proof_fd:--}"
        elif [ "${m_own:-0}" = "1" ]; then
          if [ "${queue_state:-}" = "queued" ] && [ "${queue_block_kind:-}" = "suite" ] && [ "$gates_marker" = "queuecap" ]; then
            printf -- '- 门禁锁：`%s`；排队等满上限 %ss 仍未拿到（持有者：%s）\n' "${lock:-}" "$lock_cap" "${queue_holder:-未知}"
          elif [ "${m_oneshot:-0}" = "1" ]; then
            printf -- '- 门禁锁：`%s`；直接取得（未排队；持有其他受管锁只试一次）\n' "${lock:-}"
          elif [ "${m_requested:-0}" = "1" ]; then
            if [ "${m_blocked:-0}" = "1" ]; then
              printf -- '- 门禁锁：`%s`；本次等待后取得（持有者：%s；整体排队见闸门计时）\n' "${lock:-}" "${m_blocked_holder:-未知}"
            else
              printf -- '- 门禁锁：`%s`；本次直接取得（未阻塞；整体排队见闸门计时）\n' "${lock:-}"
            fi
          else
            printf -- '- 门禁锁：`%s`；本次排队 %ss（上限 %ss，持有者：%s）\n' "${lock:-}" "$q_acc" "$lock_cap" "${queue_holder:-未知}"
          fi
        elif [ "${queue_state:-}" = "queued" ] && [ "${queue_block_kind:-}" = "suite" ] && [ "$gates_marker" = "queuecap" ]; then
          printf -- '- 门禁锁：`%s`；排队等满上限 %ss 仍未拿到（持有者：%s）\n' "$lock" "$lock_cap" "${queue_holder:-未知}"
        fi
      fi
      if [ "${queue_state:-}" = "noqueue" ]; then
        printf -- '- 门禁锁：**排队未启用**（本机无 flock 或锁文件建不了）→ 并发两套门禁时可能互相干扰\n'
      fi
      if [ "$queue_state" = "noqueue" ]; then
        if [ "$gate_did_run" = "1" ]; then
          printf -- '- 闸门计时：limit=%ss ran=%ss（无排队机制，`queued` 无意义）\n' "$gate_timeout" "$r_acc"
        else
          printf -- '- 闸门计时：limit=%ss ran=未跑（无排队机制，门禁没有运行）\n' "$gate_timeout"
        fi
      elif [ "$gates_marker" = "queuecap" ]; then
        printf -- '- 闸门计时：limit=%ss queued=%ss（等满上限）ran=未跑（持锁者未释放）\n' "$gate_timeout" "$q_acc"
      elif [ "$gate_did_run" = "1" ]; then
        if [ "$queue_state" = "held" ]; then
          printf -- '- 闸门计时：limit=%ss queued=0s ran=%ss（硬超时只量 ran；锁已由祖先持有）\n' "$gate_timeout" "$r_acc"
        else
          printf -- '- 闸门计时：limit=%ss queued=%ss ran=%ss（硬超时只量 ran；排队超限不会得到 TIMEOUT）\n' \
            "$gate_timeout" "$q_acc" "$r_acc"
        fi
      else
        printf -- '- 闸门计时：limit=%ss queued=%ss ran=未跑（门禁没有运行）\n' "$gate_timeout" "$q_acc"
      fi
      if [ "$verdict" = "TIMEOUT" ]; then
        printf -- '- 超时证据：ran=%ss（包装器退出码 %s + 用时贴住 deadline %ss）\n' "$r_acc" "${gate_rc:-?}" "$gate_timeout"
      fi
    fi
    if [ -n "$gate_signal" ]; then
      printf -- '- 门禁被信号终止：**%s**（实际用时 %ss，**不是**被 deadline 杀死 → 判定 FAIL）\n' "$gate_signal" "$gate_elapsed"
    fi
    case "$gates_marker" in
      none)         printf -- '- 门禁：**none（--no-gates：没有跑过任何门禁）** —— 本记录不是 PASS 证据，digest 会继续把它列为待复验\n' ;;
      unconfigured) printf -- '- 门禁：**unconfigured（TEAM_GATES 未配置）** —— 没有自动判定，只能人工评审\n' ;;
      queuecap)     printf -- '- 门禁：**queuecap（排队超上限，门禁没有运行）** —— 持锁者：%s；上限 %ss。这不是对代码的判定\n' "${queue_holder:-未知}" "$lock_cap" ;;
      innerrefused) printf -- '- 门禁：**innerrefused（内层验收未进入，门禁没有运行）** —— 资源：%s；持锁者：%s；%s。这不是对代码的判定\n' "${inner_refused_resource:-?}" "${inner_refused_holder:-未知}" "${inner_refused_reason:-}" ;;
      incomplete)   printf -- '- 门禁：**incomplete（验收未完成：内层步骤未运行/状态不可确认）** —— %s\n' "${refusal_text:-验收未完成}" ;;
      mutexbroken)
        if [ "$gate_did_run" = "1" ]; then
          printf -- '- 门禁：**mutexbroken（互斥在运行期间被破坏，判定不可信）** —— 门禁已运行，结果不可采信，判定 FAIL\n'
        else
          printf -- '- 门禁：**mutexbroken（入场检查未通过，门禁没有运行）** —— %s。这不是对代码的判定\n' "${lock_broken:-?}"
        fi ;;
      *)            printf -- '- 门禁：ran（判定 %s）\n' "$verdict" ;;
    esac
    if [ -n "$refusal_text" ]; then
      printf -- '- 内层拒绝：%s\n' "$refusal_text"
      printf -- '- 本次门禁命令退出码：%s（已执行部分照实保留；内层未运行不是对代码的失败判定）\n' "${gate_rc:-?}"
    fi
    printf -- '- 输出：`%s`\n' "${log#"$TEAM_MAIN_ROOT"/}"
    if [ "$dirty_override" = "1" ]; then
      printf -- '- **checkout dirty: %s files (override TEAM_REVIEW_ALLOW_DIRTY=1)** —— 门禁在**脏树**上跑的，本记录的判定不可复现\n' "$dirty_n"
      printf '```\n%s\n```\n' "$(git -C "$revdir" status --short | head -10)"
    else
      printf -- '- checkout clean：`git status --porcelain` 无输出（被验内容 == 提交内容）\n'
    fi
    if [ "${ignored_n:-0}" -gt 0 ] 2>/dev/null; then
      local ignored_suffix=""
      if [ "$ignored_override" = "1" ]; then ignored_suffix="（override TEAM_REVIEW_ALLOW_IGNORED=1：门禁可能读到了它们）"; fi
      printf -- '- **ignored artifacts: %s**（不在提交里；`status --porcelain` 看不见它们）%s\n' "$ignored_n" "$ignored_suffix"
      printf '```\n%s\n```\n' "$(printf '%s\n' "$ignored_list" | head -10)"
    else
      printf -- '- ignored artifacts: 0（`git status --porcelain --ignored=matching` 无输出）\n'
    fi
    if [ -n "$artifacts_new" ]; then
      printf -- '- 门禁跑完后新增的未跟踪/忽略产物：%s 个（门禁确实在 checkout 里写了东西；下次复验前先清场）\n' "$(printf '%s\n' "$artifacts_new" | grep -c . || true)"
      printf '```\n%s\n```\n' "$(printf '%s\n' "$artifacts_new" | head -10)"
    fi
    if [ "$unresolved_override" = "1" ]; then
      printf -- '- **分支未解析（--allow-unresolved-branch）**：`%s` 在主工作树里解析不到，checkout 一致性无法自动校验\n' "$branch"
    fi
    if team_find_report "$id" >/dev/null 2>&1; then
      printf -- '- agent 报告：`%s`\n' "$(team_find_report "$id")"
    else
      printf -- '- agent 报告：**缺失**（没有报告本身就是问题）\n'
    fi
    printf '\n'
    [ -n "$strong_lines" ] && printf '%s\n' "$strong_lines"
    printf '## 变更概览\n\n```\n%s\n```\n\n' "${diffstat:-（无）}"
    printf '## 提交\n\n```\n%s\n```\n\n' "${commits:-（无）}"
    printf '## 文件\n\n```\n%s\n```\n\n' "${changed:-（无）}"
    printf '## 门禁输出尾部\n\n```\n%s\n```\n\n' "$gates_out"
    if [ -n "$report_excerpt" ]; then
      printf '## agent 报告原文（从分支检出，供对照）\n\n%s\n\n' "$report_excerpt"
    else
      printf '## agent 报告原文\n\n**缺失**：分支上没有 `%s/reports/%s-<agent>.md`，这本身就是问题。\n\n' "$TEAM_DOCS_DIR" "$id"
    fi
    printf '## PM 接受清单（由 PM 审阅填写；不代表 PM 执行了上述门禁）\n\n'
    case "$verdict" in
      PASS) printf -- '- [ ] 已读 diff，与任务书交付物一致\n- [ ] 未发现「报告与实际不符」\n- [ ] 已核对候选身份（实际验收的版本）、原始独立证据与适用评估（如 OpenSpec assessment），以及当前交付要求；缺证据、缺评估或换了版本先补验\n- [ ] 已按 daily 的开发合并规则核清合并对象、范围与授权：条件符合才合入开发集成目标；推送、PR/MR、删除分支等远端或额外操作另核授权\n- [ ] 合并后仍由原验证者在实际合并版本上复核，PM 接受且要求交付满足后才 `%s board set %s done`\n' "$TEAM_CLI" "$id" ;;
      FAIL) printf -- '- [ ] 先分清失败类型：未运行（按下文具名原因补足条件后独立复验）／未完成（先完成或修复验收条件）／产品问题（交回获权执行者按证据修正，再由非作者独立验收；PM 不自修产品）；可把证据放到线程：`%s thread <agent> "<failure evidence>"`\n' "$TEAM_CLI"
            if [ "$gates_marker" = "queuecap" ]; then
              printf -- '- [ ] **这不是对代码的判定**：门禁因为拿不到门禁锁（上限 %ss、持锁者 %s）**根本没有跑** → 等持锁者结束，或抬 `TEAM_SMOKE_LOCK_WAIT` 后重跑\n' "$lock_cap" "${queue_holder:-未知}"
            fi
            if [ -n "$gate_signal" ]; then
              printf -- '- [ ] 门禁是被信号 %s 终止的（**不是超时**——先看是不是 OOM/外部 kill，再查门禁自己）\n' "$gate_signal"
            fi ;;
      TIMEOUT) printf -- '- [ ] 门禁被硬超时终止（TIMEOUT→按失败处理）：查门禁自己为何挂死，或调 `TEAM_REVIEW_TIMEOUT` 后重跑\n' ;;
      *)    printf -- '- [ ] 人工评审（门禁未跑/未配置：这不等于通过，digest 会继续把它列为待复验）\n' ;;
    esac
  } | team_review_ledger_display > "$report"
  team_scan_invalidate review   # M50：同进程里「写完再读」必须读到新记录
  team_ok "复验记录：${report#"$TEAM_MAIN_ROOT"/}（$verdict）"

  case "$verdict" in FAIL|TIMEOUT) return 1 ;; esac
  return 0
}

# Only close owns this helper. Final identity check and kill/clear share dispatch locks.
team_close_seat_locked() {
  local a="$1" id="$2" keep="$3" window
  [ "$(team_state_get "$a" task '')" = "$id" ] || { team_err "close: $a assignment changed，未杀窗/清记录"; return 1; }
  window="$(team_state_get "$a" window "$a")"
  if [ "$keep" != 1 ] && team_tmux_has_window "$TEAM_SESSION" "$window"; then
    tmux kill-window -t "$TEAM_SESSION:$window" 2>/dev/null || return 1
    team_ok "kill window $TEAM_SESSION:$window"
  fi
  team_state_clear "$a"
  rm -f "$TEAM_STATE_DIR/$a.pending" "$TEAM_STATE_DIR"/.assignment-"$a"-*
}
team_cmd_close() {
  team_require_docs
  local id="" status="done" keep_window=0 force=0 reason=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --status) status="${2:?}"; shift 2 ;;
      --keep-window) keep_window=1; shift ;;
      --force) force=1; shift ;;
      --reason) reason="${2:?--reason 需要文本}"; shift 2 ;;
      -*) team_usage_die "close: 未知参数 $1" ;;
      *) id="$1"; shift ;;
    esac
  done
  [ -n "$id" ] || team_usage_die "close <ID> [--status done|blocked|dropped] [--keep-window] [--force --reason <文本>]"
  case "$status" in
    todo|wip|review|done|blocked|dropped) ;;
    *) team_die "状态非法：$status（todo|wip|review|done|blocked|dropped）" ;;
  esac

  # ① 「有东西可关吗」：没有的话就不是成功，而是打错字（F29 的同一个原则：no-op 不能看起来像写入）
  local a w b known=0 ids
  for a in $(team_agents); do
    [ "$(team_state_get "$a" task '')" = "$id" ] && known=1
  done
  team_board_has "$id" && known=1
  if [ "$known" != "1" ]; then
    team_err "close $id：BOARD 里没有这一行，也没有 agent 在跑这个任务（没有可关闭的东西）"
    ids="$(team_board_ids | tr '\n' ' ')"
    [ -n "${ids// /}" ] && team_err "  现有 id：${ids% }"
    team_die "  → 新增一行：$TEAM_CLI board add $id <标题>，或先用 $TEAM_CLI task 建任务书"
  fi

  # ② done 的准入证据（F1）：**先核对、后动手**；被拒时窗口与状态原样不动
  local done_ev="" done_label=""
  if [ "$force" = "1" ] && [ "$status" != "done" ]; then
    team_warn "--force/--reason 只对 --status done 有意义（当前 status=$status）：已忽略"
  fi
  if [ "$status" = "done" ]; then
    done_label="$TEAM_CLI close $id --status done"
    if [ "$force" = "1" ]; then
      [ -n "$(team_trim "$reason")" ] || team_die "--force 需要 --reason \"为什么\"：覆盖会记进 $TEAM_DOCS_DIR/reviews/$id-done.md"
      done_ev="$(TEAM_BOARD_DONE_FORCE=1 TEAM_BOARD_DONE_REASON="$reason" team_done_gate "$id" "$done_label")" || return 1
    else
      done_ev="$(team_done_gate "$id" "$done_label")" || return 1
    fi
    team_dim "  done 证据：$(printf '%s' "$done_ev" | head -1)"
  fi

  for a in $(team_agents); do
    [ "$(team_state_get "$a" task '')" = "$id" ] || continue
    team_with_lock "seat:$a" team_with_lock worker-admission team_close_seat_locked "$a" "$id" "$keep_window" || return 1
    # 分支归 PM：这里只说清楚「现在在哪、复位命令是什么」，不替 PM 切分支（见 openspec board-and-status）
    b="$(git -C "$(team_agent_worktree "$a")" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
    case "$b" in
      ""|HEAD|"$TEAM_PROTECTED_BRANCH") ;;
      *)
        if team_branch_mode_is_task && [ "${TEAM_TASK_BRANCH_RESET:-1}" = "1" ]; then
          team_dim "  $a 仍在 $b 上 → 复位（git 归 PM：下面这条由你跑，CLI 不碰 git）："
          team_dim "    git -C $(team_agent_worktree "$a") switch --detach $TEAM_PROTECTED_BRANCH"
        else
          team_dim "  $a 仍在 $b 上（TEAM_TASK_BRANCH_RESET=0：CLI 不复位、也不提复位命令）"
        fi ;;
    esac
  done
  if team_board_write "$id" "$status"; then
    [ -n "$done_ev" ] && team_done_record "$id" "$done_label" "$done_ev"
  else
    team_warn "BOARD 未更新（$id 不在表里？）"
  fi
  team_ok "closed $id（status=$status）"
  if [ -f "$TEAM_DOCS_ABS/reviews/$id.md" ]; then
    team_dim "  复验记录 $TEAM_DOCS_DIR/reviews/$id.md 保留；agent worktree 保留（复用）"
  else
    team_dim "  没有复验记录（$TEAM_DOCS_DIR/reviews/$id.md 不存在）；agent worktree 保留（复用）"
  fi
}
