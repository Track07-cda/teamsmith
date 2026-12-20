#!/usr/bin/env bash
# teamsmith · 观察类命令：roster / status / ps / digest / inbox

team_inbox_file() { printf '%s\n' "$(team_inbox_dir)/$1.md"; }

# 缺文件回 0；文件存在时读/数失败非零（不再用 `|| printf 0` 把失败说成空箱）。
team_inbox_total() { local f; f="$(team_inbox_file "$1")"; if [ -f "$f" ]; then wc -l < "$f" | tr -d ' '; else printf '0'; fi; }

# ---------------------------------------------------------------- 收件箱的已读基线（P241/B3）
# 基线是**席位自己的记账**，不是派单身份，所以它住在 sidecar `state/<seat>.inbox`：写进
# `state/<seat>.env` 会把那份 v1 assignment 记录变成「legacy 记录」，该席位下一次非 fresh 派单
# 被无故拒掉（V25 的 B3，11 条红）。语义：基线跟**记录**同生命周期 —— `team_state_clear`
#（close/teardown）删记录时一并删它，收件箱重新从未读展示（宁可重放已读，不可吞掉未读）。
# 读侧兼容升级前写在 env 里的 `inbox_lines`：sidecar 不在时回落到它，免得升级后一次性重放历史行。
team_inbox_ack_file() { printf '%s\n' "$TEAM_STATE_DIR/$1.inbox"; }

team_inbox_acked() { # <agent> → 已 ack 的行数基线（sidecar 优先，缺 sidecar 时回落 env 的旧键）
  local f acked
  f="$(team_inbox_ack_file "$1")"
  if [ -f "$f" ]; then acked="$(head -n 1 "$f" 2>/dev/null || true)"
  else acked="$(team_state_get "$1" inbox_lines 0)"; fi
  case "$acked" in ''|*[!0-9]*) acked=0 ;; esac
  printf '%s\n' "$acked"
}

team_inbox_ack_set() { # <agent> <行数>：只写 sidecar（原子替换），永不碰 assignment 文件
  local dir tmp; dir="$(team_state_dir)"
  tmp="$(mktemp "$dir/.inbox-ack.XXXXXX")" || return 1
  printf '%s\n' "$2" > "$tmp" && mv -f "$tmp" "$dir/$1.inbox"
}

# turn-notice-in-pm-inbox · 「一条通知只数一次」的判据（唯一实现，team_inbox_new / team_inbox_since 共用）：
# 一条 auto 类行（[auto] / [auto·suspended] / [auto·interrupted]）的 `agent:<name>` 等于**这个收件箱文件
# 自己的席位名**时，它是该席位的**记录**（历史/明细），不是它的未读流量；否则它是流量（[manual]/
# [draft]/[nudge]/pulse 行，以及 pm.md 里的指针行 —— 指针的 agent: 是发送者）。
# 不写成「文件名是 pm」的特例：判据只看行与文件席位，别的席位之间同样成立。
team_inbox_line_is_record() { # <文件席位> <行> → 0 = 该席位自己的记录
  local seat="$1" line="$2" body tag ag
  body="${line#- }"
  case "$body" in *' ['*) ;; *) return 1 ;; esac
  tag="${body#*\[}"; tag="${tag%%\]*}"
  case "$tag" in auto|'auto·suspended'|'auto·interrupted') ;; *) return 1 ;; esac
  case "$body" in *agent:*) ;; *) return 1 ;; esac
  ag="${body#*agent:}"; ag="${ag%% *}"
  [ "$ag" = "$seat" ]
}

# 文件被截短/重建（acked > total）时 ack 基线失效：把剩下的行当未读重新展示一次。
# 不这样，一条新消息会因为旧的 ack 计数比文件行数大而**永远看不见**（F26 的 live 现场）。
# 生效起点只在这里算一次：原始区间、未读计数、收件读取与确认共用这一处。
team_inbox_start() { # <agent> <total> → 生效的已读起点
  local start
  start="$(team_inbox_acked "$1")"
  case "$start" in ''|*[!0-9]*) start=0 ;; esac
  [ "$start" -gt "$2" ] && start=0
  printf '%s\n' "$start"
}

# 未 ack 的**原始**行（不筛记录）：ack 基线记的是行数，所以必须按行取完再筛。
# 起点与上界一起固定本次读取区间；短读、无换行残行或读取失败一律非零，调用方不得据此确认。
team_inbox_raw_range() { # <文件> <起点> <总行数> → 起点之后的完整行；短读非零
  local f="$1" start="$2" total="$3" want
  want=$((total - start))
  [ "$want" -gt 0 ] || return 0
  { sed -n "$((start + 1)),${total}p" "$f" && printf '\001\002'; } \
    | awk -v want="$want" '{ if (NR > 1) print prev; prev = $0 } END { if (prev != "\001\002" || NR - 1 != want) exit 1 }'
}

team_inbox_raw_since() { # <agent> [<start> <total>] → 未 ack 的行
  local f start total
  f="$(team_inbox_file "$1")"
  if [ "$#" -ge 3 ]; then
    team_inbox_raw_range "$f" "$2" "$3"
    return
  fi
  [ -f "$f" ] || return 0
  total="$(team_inbox_total "$1")"
  start="$(team_inbox_start "$1" "$total")"
  team_inbox_raw_range "$f" "$start" "$total"
}

team_inbox_filter() { # <席位> → 从 stdin 滤掉该席位自己的 auto 记录
  local seat="$1" line
  while IFS= read -r line; do
    team_inbox_line_is_record "$seat" "$line" && continue
    printf '%s\n' "$line"
  done
}

team_inbox_since() { # <agent> [<start> <total>] → 未 ack 的行（不含该席位自己的 auto 记录）
  local seat="$1"
  team_inbox_raw_since "$@" | team_inbox_filter "$seat"
}

team_inbox_new() { # <agent> → 未 ack 的**流量**行数（记录不计数：一次交付让待办 +1 而不是 +2）
  local n
  n="$(team_inbox_since "$1" | wc -l | tr -d ' ')"
  case "$n" in ''|*[!0-9]*) n=0 ;; esac
  printf '%s\n' "$n"
}

# ---------------------------------------------------------------- turn-notice-in-pm-inbox（A2）
# digest 的「未敲门」与「指针缺失」两行（design §5）。
#   未敲门 = PM 收件箱里**尚未 ack** 的指针行的 `knock=skipped:<类>`（一条 run 一行）；读了并按 --ack
#            标记就归零 —— 它是「还没被回答」的量，不需要第二个已读通道。
#   指针缺失 = 结果账**当前代**里 pointer=failed 的条数：这一档不会随阅读消失（pm.md 里本来就没有那行）。
# 两行都**只显示**：不进 team_pending_text、不进任何叫醒判据（挂起只记录不叫醒是用户的裁定，
# 一条不会自己消失的故障也不该每一拍都把 PM 叫醒一次）。
TEAM_KNOCK_SKIPPED_CLASSES=" suspended merged dedup turn-unfinished write-failed notify-off no-pane pm-not-running pm-window-missing enqueue-failed "

team_knock_class_known() { # <类> → 0 = 在闭集里
  case "$TEAM_KNOCK_SKIPPED_CLASSES" in *" $1 "*) return 0 ;; *) return 1 ;; esac
}

# 读侧遇到闭集外的类**原样打印**（归在 `其它（<类> <n>）` 里）—— 不吞、不改写、不丢。
team_inbox_skipped_knock_summary() { # → "<N>\t<suspended 1 · 其它（something-new 1）>"；0 条 → 什么都不打印
  local line cls i total=0 hit part out=''
  local classes=() counts=()
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    case "$line" in *'knock=skipped:'*) ;; *) continue ;; esac
    cls="${line#*knock=skipped:}"; cls="${cls%% *}"
    [ -n "$cls" ] || cls='-'
    total=$((total + 1))
    hit=0
    for i in "${!classes[@]}"; do
      if [ "${classes[$i]}" = "$cls" ]; then counts[$i]=$(( ${counts[$i]} + 1 )); hit=1; break; fi
    done
    [ "$hit" = 1 ] || { classes+=("$cls"); counts+=(1); }
  done < <(team_inbox_raw_since pm)
  [ "$total" -gt 0 ] || return 0
  for i in "${!classes[@]}"; do
    if team_knock_class_known "${classes[$i]}"; then
      part="${classes[$i]} ${counts[$i]}"
    else
      part="其它（${classes[$i]} ${counts[$i]}）"
    fi
    out="${out}${out:+ · }$part"
  done
  printf '%s\t%s\n' "$total" "$out"
}

# notice-fulltext-and-asks · digest 的「待回答」一行（design §6）：
#   范围 = PM 收件箱里**未 ack 的指针行**中 asks>=1 的那些 —— 与「未敲门」读同一个来源
#   （team_inbox_raw_since pm），**一条 run 算一条**（指针行本来就是合并后的一行，不按事件数算）。
#   指针行的判据 = 带 run 级字段 knock=（pm.md 里只有指针行带它；手写/别人的行不会被误数）。
#   只显示：不进 team_pending_text —— 那行通知本身已经在唤醒判据里，再加一条理由等于对同一件事
#   敲两次（与「未敲门」「指针缺失」两行同一口径）。为 0 时什么都不打印。
#   点名最多 3 条，剩下的压成「… 另 N 条」：这一行是索引，全文在 pm.md 的那一行上。
team_inbox_asks_summary() { # → "<N>\t<agent:x · P1 · asks=1；…>"；0 条 → 什么都不打印
  local line head seat av task after total=0
  local items=() i out=''
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    head="${line%% :: *}"
    case "$head" in *'knock='*) ;; *) continue ;; esac
    av=''
    case "$head" in *'asks='*) av="${head#*asks=}"; av="${av%% *}" ;; esac
    case "$av" in ''|*[!0-9]*) continue ;; esac
    [ "$av" -ge 1 ] || continue
    case "$head" in *'agent:'*) ;; *) continue ;; esac
    seat="${head#*agent:}"; seat="${seat%% *}"
    [ -n "$seat" ] || continue
    task=''
    case "$head" in *'task='*) task="${head#*task=}"; task="${task%% *}" ;; esac
    if [ -z "$task" ]; then
      after="${head#*agent:$seat }"; after="${after#· }"; task="${after%% · *}"
    fi
    [ -n "$task" ] || task='-'
    total=$((total + 1))
    items+=("agent:$seat · $task · asks=$av")
  done < <(team_inbox_raw_since pm)
  [ "$total" -gt 0 ] || return 0
  for i in "${!items[@]}"; do
    [ "$i" -ge 3 ] && break
    out="${out}${out:+；}${items[$i]}"
  done
  [ "$total" -gt 3 ] && out="${out}；… 另 $((total - 3)) 条"
  printf '%s\t%s\n' "$total" "$out"
}

team_knock_ledger_path() { printf '%s/notify-knock.log\n' "$TEAM_STATE_DIR"; }

team_knock_pointer_failed_count() { # → 当前代的 pointer=failed 条数（轮转出去的那一代不计）
  local f n
  f="$(team_knock_ledger_path)"
  [ -f "$f" ] || { printf '0\n'; return 0; }
  n="$(grep -c '^- .*pointer=failed' "$f" 2>/dev/null || true)"
  case "$n" in ''|*[!0-9]*) n=0 ;; esac
  printf '%s\n' "$n"
}

# worker 存活判据（team_agent_live / team_agent_window_exists）在 common.sh —— digest 的「停了的 agent」
# （team_pending_counts）与 roster / resume / 面板 agents 块必须共用同一份判据（M37）。

# ---------------------------------------------------------------- M4.3 C：报告草稿 vs 已交付
# `team review` 从任务分支的 checkout 里**摘录**报告，所以工作区里的草稿根本摘不到：
# 旧实现对草稿也喊「→ team review」，PM 于是收到一个**还不能执行**的待办（DECISIONS D9 事件 C）。
# 判定「在 HEAD 里」：跟踪了、且工作区与 HEAD 一致（改过/只 staged 的都算草稿）。
team_report_committed() { # <报告路径>
  local f="$1" dir
  [ -f "$f" ] || return 1
  if team_scan_cache_on; then
    # M50：工作树归属走缓存的工作树清单（原来每份报告一次 rev-parse --show-toplevel），
    # 跟踪/差异判定走每工作树一次的批量集合（ls-files + diff --name-only HEAD）。
    # 不在任何已知工作树 / 不在其 reports 目录里 → 落回直读（语义逐字节不变）。
    local wt rel
    wt="$(team_worktree_of "$f")"
    if [ -n "$wt" ]; then
      case "$f" in "$wt/${TEAM_DOCS_DIR:-docs/team}/reports/"*) ;; *) wt="" ;; esac
    fi
    if [ -n "$wt" ]; then
      _team_wtrep_load "$wt"
      rel="${f#"$wt"/}"
      [ "${_TEAM_WTREP_TRACKED[$wt|$rel]:-}" = "1" ] || return 1
      [ "${_TEAM_WTREP_BROKEN[$wt]:-}" = "1" ] && return 1   # diff 失败：原实现对每份文件都判「不算已提交」
      [ "${_TEAM_WTREP_DIRTY[$wt|$rel]:-}" = "1" ] && return 1
      return 0
    fi
  fi
  dir="$(git -C "$(dirname "$f")" rev-parse --show-toplevel 2>/dev/null || true)"
  [ -n "$dir" ] || return 1
  git -C "$dir" ls-files --error-unmatch -- "$f" >/dev/null 2>&1 || return 1
  git -C "$dir" diff --quiet HEAD -- "$f" 2>/dev/null || return 1
  return 0
}

# M9.8：**草稿**（agent 工作树里还没提交的报告）= 太早的信号：PM 现在动不了它，digest [3] 也只说
# 「先等 agent 交付」。所以这个判据只写一遍，**列表显示**与**唤醒计数**共用它 —— 两处各判一次
# 就是 M9.8 的现场（唤醒理由「待复验 6」而 digest 清单空）的温床。
# 只对 agent 工作树里的报告这么判：主工作树里的是 PM 侧副本，`team review` 的候选链本来就会回退到它
# （cmd-review.sh 的 F14 设计），那里「文件存在」就是可用的。
team_report_is_draft() { # <报告路径> → 0=草稿
  case "$1" in
    "$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR/"*) ;;
    *) return 1 ;;
  esac
  team_report_committed "$1" && return 1
  return 0
}

# P109：`--actionable` 的第二条「PM 现在动不了」判据（M9.8 草稿之外的 in-flight 形状）：任务还没交付/
# 收尾（看板 todo|wip），而它的**归属席位**进程在跑 —— 作者可能还在往分支上补提交，此刻喊复验是噪声
# （现场 2026-09-28：每 TEAM_PULSE_NUDGE_GAP 叫醒一次，PM 无事可做）。作者交付时 notify 会另外叫醒 PM
# （与草稿同一个理由：signal 早于可操作）。digest [3] 的全量清单照旧列它，只是不计入唤醒（显示口径不动）。
#
# 归属席位按账本解析（第一个定得出来的）：① state 里 task=<id> 的席位（dispatch 记录 —— 与
# team_pending_counts 判「停了的 agent」同一份映射，同一个席位不会一边算在跑一边算停了）；② 看板行的
# agent 列（任务的指派）；③ 报告所在 agent 工作树的主人（仅当这份报告是该工作树的**归属副本** rank 1
# —— 与 digest 打「（在 X 分支上）」同一个判据）。定不出席位 = 证明不了 in-flight → 不算这条
# （照旧计数：判不出来就静默是假阴性，比噪声坏；wip + 席位停跑也照旧计数，那才是真待办 → resume）。
team__report_seat_owner() { # <id> <报告路径> → _R = 归属席位名（定不出 → 空）
  local row who="" a
  for a in $(team_agents); do
    team__state_get "$a" task ''
    [ "$_R" = "$1" ] && { who="$a"; break; }
  done
  if [ -z "$who" ]; then
    row="$(team_board_row "$1" 2>/dev/null || true)"
    if [ -n "$row" ]; then
      who="$(team_board_field "$row" agent)"
      case "$who" in ''|'-') who="" ;; esac
    fi
  fi
  if [ -z "$who" ]; then
    case "$2" in
      "$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR/"*)
        a="${2#"$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR"/}"; a="${a%%/*}"
        team__report_copy_rank "$2" "$1"
        [ "$_R" = "1" ] && who="$a" ;;
    esac
  fi
  _R="$who"
}

team_report_seat_live() { # <id> <报告路径> → 0 = 归属席位在跑（in-flight：不叫醒的形状之一）
  local who
  team__report_seat_owner "$1" "$2"; who="$_R"
  [ -n "$who" ] || return 1
  team_agent_live "$who"
}

# ---------------------------------------------------------------- M4.3 D：squash 合并后的分支
# PM 在 local 模式 squash 合并后，agent 分支仍持有原提交：`领先 N` 与「收尾：提交并 push」会永远留着噪音。
# 判据是**启发式**且很便宜：分支 tip 的 tree 出现在保护分支最近 TEAM_SQUASH_LOOKBACK 个提交的 tree 里
# （squash 合并且没有别的改动时正是这个形状：内容相同、却没有共同提交）。
# 窗口外/部分 squash 会落回诚实的「领先 N」；文档里写明这是启发式（references/workflows.md）。
team_branch_squash_merged() { # <worktree> → 0=内容已在保护分支里
  local wt="${1:-}" tree lookback="${TEAM_SQUASH_LOOKBACK:-200}" trees=""
  [ -d "$wt" ] || return 1
  case "$lookback" in ''|*[!0-9]*) lookback=200 ;; esac
  tree="$(git -C "$wt" rev-parse 'HEAD^{tree}' 2>/dev/null || true)"
  [ -n "$tree" ] || return 1
  # M50：保护分支的 tree 清单一个纪元读一次（原来每个工作树一次 git log）
  # P350：两条腿都**先落变量再匹配**。`printf … | grep -qx` / `git log … | grep -qx` 的右端一命中就
  # 退出，左端还在写的那段拿到 SIGPIPE（141），CLI 顶层的 `set -o pipefail` 于是把「已在清单里」判成
  # 「不在」——已 squash 合并的分支被报成「领先 N」。判据仍是同一行精确匹配，只是不再经过管道。
  if team_scan_cache_on; then
    _team_prot_trees_load
    trees="$_TEAM_PROT_TREES"
  else
    trees="$(git -C "$wt" log --format=%T --max-count="$lookback" "$TEAM_PROTECTED_BRANCH" 2>/dev/null || true)"   # 留：查不到=空答案（不是故障）
  fi
  grep -qx "$tree" <<< "$trees"
}

# 这个 worktree 是不是「已 squash 合并、且没有别的未收尾信号」：脏工作区/真的未 push 优先说了算。
team_wrapup_is_squash_merged() { # <worktree> <dirty> <ahead> <upstream-ahead>
  local wt="$1" dirty="${2:-0}" ahead="${3:-0}" upahead="${4:--}"
  [ "${dirty:-0}" -eq 0 ] 2>/dev/null || return 1
  [ "${ahead:-0}" -gt 0 ] 2>/dev/null || return 1
  case "${upahead:-}" in ''|-) ;; *) return 1 ;; esac
  team_branch_squash_merged "$wt"
}

# ---------------------------------------------------------------- 待复验清单（复验证据 + 看板感知版）
# M6.2 · F3 + F12：common.sh 里那版是「reviews/<ID>.md 存在 == 已复验」，于是
#   ① 记录永远压制待办（分支后来又交付了提交，digest 也不再提示）；
#   ② --no-gates 写的 SKIPPED 记录和 PASS 一样被当成证据。
# 这里覆盖成：只有「记录有效」才算复验过 —— 判定是跑过门禁的
# （PASS/FAIL/TIMEOUT）**且**记录里的 HEAD 就是任务分支当前 tip；
# 分支已被合并删除（解析不到）时记录仍算有效，否则合并后的任务会永远待办。
# 无效的记录不会被静默藏起来：仍列在 digest [3] 里，显示名后带 gates: none / stale: … 标记，
# 这样“没跑过门禁的复验”和“分支在复验后又动了”都看得见。
# 注意：这是对 common.sh 同名函数的**覆盖**（cmd-status.sh 在它之后 source）；pending 逻辑
# 归 M6.2（见 M6.2 任务书），M6.1 负责的状态/看板函数不动。
# M9.4 再加两条（都是真实假信号：P1 已 done 还每拍被列出来）：
#   ③ **看板已裁决的不列**：done/closed/dropped 的行不能同时又「等 PM 复验」——done/closed 的证据是
#      在看板转变那一刻核对的（M9.2 的 team_done_evidence），dropped 是 PM 的显式丢弃（不是「已交付
#      待复验」），三种都算「看板已裁决」，清单不得反过来质疑看板。跳过的报告不静默丢：
#      digest 用一行点名（team_reports_skipped_by_board），team status <ID> 也说明为什么；
#      （P211 现场：BOARD 两行 V1.1 都是 dropped，digest 仍把它列进「待复验 1」并让巡逻叫醒 PM。）
#   ④ **副本归属**：叠分支（apply 建在 propose 上，DECISIONS D16）会把 propose 阶段的报告带进
#      apply 的工作树。同一个 id 有多份副本时先归属副本、后继承副本，digest 也不会把继承副本
#      说成「在 <别人的> 分支上」。
# 候选清单可以**传进来**：digest 在同一拍里要问两遍（列出来的 + 被看板跳过的），
# 传进来就只解析一轮 BOARD/工作树（几十个文件 × awk + git，不复用就是白花一倍时间）。
team_reports_pending_list() { # [候选清单] [--actionable] → 每行 "<id>\t<显示名[ 标记]>\t<路径>"
  # --actionable = 只要**现在能动的**（草稿要等交付，PM 动不了）：digest [3] 用全量（草稿照旧列出来并
  # 标注），唤醒计数用 --actionable。两边是**同一个函数**、同一套过滤，唯一差别是这一个开关。
  local cands="" only_actionable=0 arg id path base note bst
  for arg in "$@"; do
    case "$arg" in
      --actionable) only_actionable=1 ;;
      --*) ;;
      *) [ -n "$cands" ] || cands="$arg" ;;
    esac
  done
  [ -n "$cands" ] || cands="$(team_report_primary_candidates)"
  while IFS=$'\t' read -r id path; do
    [ -n "$id" ] || continue
    # M9.4 ③ + P211：看板已裁决（done/closed/dropped）→ 不列。跳过的那些由 team_reports_skipped_by_board 点名。
    team__board_status "$id"; bst="$_R"; case "$bst" in done|closed|dropped) continue ;; esac
    if [ "$only_actionable" = "1" ]; then
      # M9.8：草稿不叫醒（标注但不计数）。
      if team_report_is_draft "$path"; then continue; fi
      # P109：看板还 todo/wip 且归属席位在跑 → 报告还在作者手里（PM 动不了），不计数。
      case "$bst" in
        todo|wip) if team_report_seat_live "$id" "$path"; then continue; fi ;;
      esac
    fi
    base="${path##*/}"; base="${base%.md}"
    if [ -f "$TEAM_DOCS_ABS/reviews/$id.md" ]; then
      team__review_record_note "$id"; note="$_R"
      [ -n "$note" ] || continue          # 记录有效且新鲜 → 不算待办
      printf '%s\t%s [%s]\t%s\n' "$id" "$base" "$note" "$path"
    else
      printf '%s\t%s\t%s\n' "$id" "$base" "$path"
    fi
  done <<< "$cands"
}

# 报告候选：主工作树 + 各 agent 工作树（**全部**目录，不只名册：叠分支的副本会落在别人的工作树里）。
# 输出顺序即优先级（team_report_primary_candidates 的去重取第一个）：主工作树 → 归属副本 → 继承副本。
team_report_candidates() { # → 每行 "<id>\t<路径>"
  local glob base id rank pass
  for glob in "$TEAM_DOCS_ABS/reports/"*.md; do
    [ -f "$glob" ] || continue
    base="${glob##*/}"; base="${base%.md}"; team__report_task_id "$glob"; id="$_R"   # F6：id 可以带 '-'，按最长已知前缀取
    team_report_is_task "$glob" "$id" || continue
    printf '%s\t%s\n' "$id" "$glob"
  done
  for pass in 1 2; do
    for glob in "$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR"/*/"$TEAM_DOCS_DIR"/reports/*.md; do
      [ -f "$glob" ] || continue
      base="${glob##*/}"; base="${base%.md}"; team__report_task_id "$glob"; id="$_R"
      team_report_is_task "$glob" "$id" || continue
      team__report_copy_rank "$glob" "$id"; rank="$_R"
      [ "$rank" = "$pass" ] || continue
      printf '%s\t%s\n' "$id" "$glob"
    done
  done
}

# M9.4 ④：这份工作树里的报告是**本任务的**（正本），还是叠分支带过来的旧拷贝？
#   0 = 主工作树（PM 侧副本，本来就不是「在谁的分支上」）
#   1 = 归属工作树：报告文件名里的作者就是这份工作树的主人（<ID>-<agent>.md 在 .worktrees/<agent>/），
#       或派单记录说它现在的任务就是这个（team_state_get），或它 HEAD 就是 task/<ID>
#   2 = 继承副本：以上都不是 —— 文件是历史/叠分支带过来的（apply 分支建在 propose 分支上，D16）
team_report_copy_rank() { # <报告路径> <id> → 0|1|2
  team__report_copy_rank "$@"; printf '%s\n' "$_R"
}

team__report_copy_rank() { # <报告路径> <id> → _R = 0|1|2（M50 进程内变体）
  local rep="$1" id="$2" who wt branch
  case "$rep" in
    "$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR/"*) ;;
    *) _R=0; return 0 ;;
  esac
  # M50：纪元内 memo（digest 对同一（报告， id) 在两个 pass 与各显示段落里重复问）
  if team_scan_cache_on && [ -n "${_TEAM_REP_RANK[$rep|$id]+x}" ]; then
    _R="${_TEAM_REP_RANK[$rep|$id]}"; return 0
  fi
  local rank=2 base
  who="${rep#"$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR"/}"; who="${who%%/*}"
  base="${rep##*/}"; base="${base%.md}"
  case "$base" in "$id-$who") rank=1 ;; esac
  if [ "$rank" != "1" ]; then
    team__state_get "$who" task ''
    [ "$_R" = "$id" ] && rank=1
  fi
  if [ "$rank" != "1" ]; then
    wt="$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR/$who"   # = team_agent_worktree（一行 printf，热循环里省下 fork）
    team__worktree_branch "$wt"; branch="$_R"   # M50：进程内缓存（原来是每份报告一次 rev-parse）
    case "$branch" in "$TEAM_TASK_BRANCH_PREFIX/$id") rank=1 ;; esac
  fi
  if team_scan_cache_on; then _TEAM_REP_RANK[$rep|$id]="$rank"; fi
  _R="$rank"
}

# 每个任务只留一份副本（优先级见 team_report_candidates）；返回的这份就是 digest / status 说的那份。
team_report_primary_candidates() { # → 每行 "<id>\t<路径>"
  # M50：纪元内 memo（digest 一拍里 pending 计数、[3] 清单、看板跳过清单共用同一份扫描）
  if team_scan_cache_on && [ "${_TEAM_CANDS_EPOCH:-}" = "$_TEAM_SCAN_EPOCH" ]; then
    printf '%s' "$_TEAM_CANDS_OUT"; return 0
  fi
  local id path ids=" " out=""
  while IFS=$'\t' read -r id path; do
    [ -n "$id" ] || continue
    case "$ids" in *" $id "*) continue ;; esac
    ids="$ids$id "
    out="${out}${id}"$'\t'"${path}"$'\n'
  done < <(team_report_candidates)
  if team_scan_cache_on; then _TEAM_CANDS_OUT="$out"; _TEAM_CANDS_EPOCH="$_TEAM_SCAN_EPOCH"; fi
  printf '%s' "$out"
}

# Keep the existing report statistic and its filters for observers and PM recovery.
# Running-PM notices use the same current-action read as digest, not this count.
. "${BASH_SOURCE[0]%/*}/pulse-actions.sh"
team_reports_pending() { team_reports_pending_list --actionable | wc -l | tr -d ' '; }

# <ID> → 0=这份报告在「看板没裁决」时会列为待复验（M6.2 的记录规则：没有记录 / 记录过期 / 没跑门禁）
team_report_unverified() { # <ID>
  [ -f "$(team_review_record_path "$1")" ] || return 0
  [ -n "$(team_review_record_note "$1")" ] || return 1
  return 0
}

# M9.4：待复验条目给的「下一步」。声明了 phase 的任务里，explore/propose/archive 的交付**不在代码分支上**
# （探索结论 / 提案审查记录 / 归档目录），那句通用的 `team review <ID>` 会让 PM 去验错东西；
# 这三类阶段给出阶段证据（M9.2 的 team_done_phase_evidence）与下一步。apply/verify 的交付就是代码与复验
# 记录本身，动作与未声明 phase 的任务逐字一致（不借 phase 把行动搅浑）。
team_report_pending_action() { # <ID> → 一行「下一步」
  local id="$1" phase change pev
  phase="$(team_task_phase "$id")"
  case "$phase" in
    explore|propose|archive)
      change="$(team_task_change "$id")"
      if pev="$(team_done_phase_evidence "$id" "$phase" "$change")"; then
        printf '阶段证据已就绪（%s）→ 等 PM 把看板移入 done\n' "$pev"
      else
        printf '阶段 %s 证据未就绪：%s\n' "$phase" "$pev"
      fi
      return 0 ;;
  esac
  printf '→  %s review %s\n' "$TEAM_CLI" "$id"
}

# M9.4 ③：因为看板已裁决而**不列**、但本来会被列出来的报告（digest 用一行点名；静默跳过 = 假阴性藏身处）。
team_reports_skipped_by_board() { # [候选清单] → 每行 "<id>\t<显示名>\t<路径>"
  local cands="${1:-}" id path st
  [ -n "$cands" ] || cands="$(team_report_primary_candidates)"
  while IFS=$'\t' read -r id path; do
    [ -n "$id" ] || continue
    st="$(team_board_status "$id")"
    case "$st" in done|closed|dropped) ;; *) continue ;; esac
    team_report_unverified "$id" || continue
    printf '%s\t%s\t%s\n' "$id" "$(basename "$path" .md)" "$path"
  done <<< "$cands"
}

# F4：push 状态必须相对 @{upstream} 量。旧实现拿保护分支当代理 —— 分支 push 过、又被 squash 合并后，
# 相对保护分支永远「领先 N」，digest 便永远喊「未 push」（头写着未 push，量的却是别的 ref）。
#   <n>  相对 @{upstream} 的领先提交数
#   -    没有 upstream（push 状态**无法判定**，不等于「未 push」）
#   ?    配了 upstream 但解析不到（例如远端分支已被删/被 prune 掉）
team_git_upstream_ahead() { # <worktree> → 见上
  local wt="$1" up
  [ -d "$wt" ] || { printf -- '-\n'; return 0; }
  up="$(git -C "$wt" rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null || true)"
  [ -n "$up" ] || { printf -- '-\n'; return 0; }
  git -C "$wt" rev-list --count '@{upstream}..HEAD' 2>/dev/null || printf '?\n'
}

team_git_cols() { # <worktree> → "branch dirty ahead-of-protected ahead-of-upstream"
  local wt="$1" branch dirty ahead
  [ -d "$wt" ] || { printf -- '-\t-\t-\t-\n'; return 0; }
  branch="$(team_worktree_branch "$wt")"   # M50：进程内缓存（原：rev-parse --abbrev-ref HEAD）
  [ -n "$branch" ] || branch="-"
  dirty="$(git -C "$wt" status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
  # M50：保护分支存在性走纪元内的 refs 缓存（原：rev-parse --verify）
  if team_scan_cache_on; then
    _team_ref_cache_load
    if [ -n "${_TEAM_REF_TIP[$TEAM_PROTECTED_BRANCH]:-}" ]; then
      ahead="$(git -C "$wt" rev-list --count "$TEAM_PROTECTED_BRANCH..HEAD" 2>/dev/null || echo '?')"
    else
      ahead="?"
    fi
  elif git -C "$wt" rev-parse --verify -q "$TEAM_PROTECTED_BRANCH" >/dev/null 2>&1; then
    ahead="$(git -C "$wt" rev-list --count "$TEAM_PROTECTED_BRANCH..HEAD" 2>/dev/null || echo '?')"
  else
    ahead="?"
  fi
  printf '%s\t%s\t%s\t%s\n' "$branch" "$dirty" "$ahead" "$(team_git_upstream_ahead "$wt")"
}

# ---------------------------------------------------------------- M16：代号必须随身带人话名字
# 面向用户的输出里，代号（M12 / P14 / V15 / T1.1）单独出现 = 让读者自己去翻台账："P14 要决" 这种话
# 让人先查文件才知道 P14 是什么。规则（用户反馈 2026-09-17）：**同一处必须带短名字**（`M12（修冒烟抖动）`）——
# 代号是台账的钥匙（命令里照旧原样用），名字是给人读的，两者不许分家。
# 名字来源（按可信度）：① BOARD 的「任务」列（PM 维护的正式短名）→ ② 任务书 H1（`# M16 · …`）
# → ③ 该任务的报告 H1（`# M16-dev2 · …`；叠分支、任务书还没写名字时的兜底）。
# 查不到名字就返回空，调用方只印代号 —— **绝不编名字，也绝不因为查不到名字就不打印代号**：
# 代号丢失比名字缺失更糟（账本就靠它对上人）。
team_task_name() { # <ID> → 一行短名字（没有 → 空）
  local id="${1:-}" t f title
  [ -n "$id" ] || return 0
  t="$(team_task_title "$id" 2>/dev/null || true)"        # ① 看板 → ② 任务书（team_task_title 的实现）
  if [ -n "$t" ] && [ "$t" != "$id" ]; then printf '%s\n' "$t"; return 0; fi
  f="$(team_find_report "$id" 2>/dev/null || true)"
  if [ -n "$f" ] && [ -f "$f" ]; then                     # ③ 报告 H1 的兜底
    title="$(sed -n '1{/^#[[:space:]]/p}' "$f" 2>/dev/null | sed -e 's/^#[[:space:]]*//')"
    # `# M16 · title` / `# M16-dev2 · title`：吃掉代号（含 "-<agent>" 后缀）与后随的分隔符
    title="$(printf '%s' "$title" | sed -E "s@^$(team_regex_escape "$id")([-[:alnum:]_]+)?[[:space:]]*[·:—–-][[:space:]]*@@")"
    if [ -n "$title" ] && [ "$title" != "$id" ]; then printf '%s\n' "$title"; return 0; fi
  fi
  return 0
}

team_task_label() { # <ID> → "M16（沟通纪律：代号必须随身带人话名字）"；查不到名字 → 原样 <ID>
  local id="${1:-}" name
  [ -n "$id" ] || return 0
  name="$(team_task_name "$id" 2>/dev/null || true)"
  if [ -n "$name" ]; then printf '%s（%s）\n' "$id" "$name"; else printf '%s\n' "$id"; fi
  return 0
}

team_task_name_suffix() { # <ID> → "（短名字）"；查不到 → 空（贴在已显示的名字/代号后面，不重复代号）
  local name
  name="$(team_task_name "${1:-}" 2>/dev/null || true)"
  [ -n "$name" ] && printf '（%s）\n' "$name"
  return 0
}

team_cmd_roster() {
  team_require_docs
  printf '%-10s %-12s %-26s %4s %8s %7s  %-34s %-16s %s\n' AGENT 状态 分支 脏 领先 未push 模型 会话 任务
  printf '%-10s %-12s %-26s %4s %8s %7s  %-34s %-16s %s\n' ----- ------ -------------------------- ---- ------ ------- ---------------------------------- ---------------- ----
  local a w wt cols branch dirty ahead upahead task state cli model msrc mtok mwin mbytes mfile size
  cli="$(team_agent_cli_name)"
  for a in $(team_agents); do
    wt="$(team_agent_worktree "$a")"
    if team_agent_live "$a"; then state="● $cli 在跑"
    elif team_agent_window_exists "$a"; then state="○ $cli 已退出"
    else state="· 无窗口"; fi
    cols="$(team_git_cols "$wt")"
    IFS=$'\t' read -r branch dirty ahead upahead <<< "$cols"
    # M4.3 D：内容已在保护分支里的分支不再计「领先 N」（squash 合并的形状）
    if [ "${ahead:-0}" -gt 0 ] 2>/dev/null && team_branch_squash_merged "$wt"; then ahead="已合并"; fi
    # M4.3 A：会话大小 vs 模型窗口（只 stat 字节数，不读内容）
    IFS=$'\t' read -r model mtok mwin mbytes mfile <<< "$(team_agent_session_cols "$a")"
    size="$(team_session_size_text "$mtok" "$mwin")"
    # M14：模型列带来源标注 —— 名册旧记录不再冒充当前配置（历史记录 = 配置在它之后改了）
    msrc="$(team_agent_model_src "$a")"
    # M16：任务列不再只印代号 —— 名字跟在代号后面（查不到名字时原样只印代号）
    task="$(team_task_label "$(team_state_get "$a" task -)")"
    printf '%-10s %-12s %-26s %4s %8s %7s  %-34s %-16s %s\n' "$a" "$state" "$branch" "$dirty" "$ahead" "$upahead" "$model·$msrc" "$size" "$task"
  done
  printf '\n● %s 在跑 ｜ ○ 窗口在但 %s 已退出（team resume 可续）｜ · 无窗口\n' "$cli" "$cli"
  printf '  脏=未提交 ｜ 领先=相对 %s（已合并=squash 后的内容已在 %s 里）｜ 未push=相对 @{upstream}（- = 没有 upstream，无法判定）\n' "$TEAM_PROTECTED_BRANCH" "$TEAM_PROTECTED_BRANCH"
  printf '  会话=估算 tok/模型窗口（JSONL 字节÷4，粗糙；窗口 ? = 解析不到 → 派单用保守阈值 %s）⚠=已超窗口\n' "${TEAM_SESSION_WARN_TOKENS:-200000}"
  printf '  模型·来源：配置=当前配置解析（或无记录，取配置）｜显式=上次 --model 指定｜历史记录=名册旧记录，配置已改 → 下次派单用新配置\n'
  [ -n "$TEAM_SESSION" ] && team_dim "session: $TEAM_SESSION（attach: tmux attach -t $TEAM_SESSION）"
  return 0
}

# ---------------------------------------------------------------- 孤儿席位进程读数（P276 · change: orphan-visibility）
# 普查本体在 common.sh（team_orphan_census，只读、有界、不写盘）；这里是**呈现**：ps/status 的读数块、
# up 的一行、digest 容量行的行尾提示。三者共用同一份普查与同一个判定，不各写一份。
team_orphan_rss_text() { case "${1:-}" in ''|-) printf '%s' '-' ;; *) printf '%sMB' "$1" ;; esac; }

team_orphan_ts() { # <epoch|-> → ISO 时间（解析不到就原样）
  case "${1:-}" in ''|-) printf '%s' '-' ; return 0 ;; esac
  date -u -d "@$1" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || printf '%s' "$1"
}

# 一次普查 → 全局汇总（每行一条记录：pid kind seat task start rss judge，见 team_orphan_census）
#   own 的**孤儿**逐条进 TEAM_ORPHAN_OWN_LINES（可点名、可清理）；别的项目/身份为空只累计；
#   unjudged 单独计数（server 查询不到 → 不猜、不当孤儿）。
team_orphan_scan() {
  TEAM_ORPHAN_OWN_LINES=()
  TEAM_ORPHAN_OWN_N=0; TEAM_ORPHAN_OWN_MB=0
  TEAM_ORPHAN_OTHER_N=0; TEAM_ORPHAN_OTHER_MB=0
  TEAM_ORPHAN_OTHER_LINES=()
  TEAM_ORPHAN_UNJUDGED_N=0
  local pid kind seat task start rss judge
  while IFS=$'\t' read -r pid kind seat task start rss judge; do
    [ -n "$pid" ] || continue
    case "$judge" in
      unjudged) TEAM_ORPHAN_UNJUDGED_N=$((TEAM_ORPHAN_UNJUDGED_N + 1)); continue ;;
      orphan)   ;;
      *)        continue ;;
    esac
    case "$kind" in
      own)
        TEAM_ORPHAN_OWN_N=$((TEAM_ORPHAN_OWN_N + 1))
        case "$rss" in ''|-) ;; *) TEAM_ORPHAN_OWN_MB=$((TEAM_ORPHAN_OWN_MB + rss)) ;; esac
        TEAM_ORPHAN_OWN_LINES+=("$pid"$'\t'"$rss"$'\t'"$seat"$'\t'"$task"$'\t'"$start") ;;
      *)
        TEAM_ORPHAN_OTHER_N=$((TEAM_ORPHAN_OTHER_N + 1))
        case "$rss" in ''|-) ;; *) TEAM_ORPHAN_OTHER_MB=$((TEAM_ORPHAN_OTHER_MB + rss)) ;; esac
        TEAM_ORPHAN_OTHER_LINES+=("$pid"$'\t'"$rss"$'\t'"$seat"$'\t'"$task"$'\t'"$start") ;;
    esac
  done < <(team_orphan_census)
  return 0
}

# ps/status 追加的读数块。只**增行**（既有的每一行逐字节不变）；一个信号都不发、一个文件都不写。
# 没有本项目孤儿时恰好一行、零命令（合同 §3）；别的项目/身份为空只给计数与**下限**合计（≥）。
team_orphan_reading() {
  if [ "${TEAM_ORPHAN_SCAN:-1}" != "1" ]; then
    printf '孤儿席位进程：普查已关闭（TEAM_ORPHAN_SCAN=0）\n'
    return 0
  fi
  team_orphan_scan
  if [ "$TEAM_ORPHAN_OWN_N" -eq 0 ]; then
    if [ "$TEAM_ORPHAN_OTHER_N" -eq 0 ] && [ "$TEAM_ORPHAN_UNJUDGED_N" -eq 0 ]; then
      printf '孤儿席位进程：无\n'
    else
      printf '孤儿席位进程：无本项目孤儿（别的项目/身份不明 %s 个，合计 ≥ %sMB；未判定 %s 个）\n' \
        "$TEAM_ORPHAN_OTHER_N" "$TEAM_ORPHAN_OTHER_MB" "$TEAM_ORPHAN_UNJUDGED_N"
    fi
    return 0
  fi
  printf '孤儿席位进程（主机侧 /proc 普查；记录任务=state/<席位>.env 里的任务，可能比进程新）：\n'
  local rec pid rss seat task start
  for rec in "${TEAM_ORPHAN_OWN_LINES[@]}"; do
    IFS=$'\t' read -r pid rss seat task start <<< "$rec"
    printf '  %s  %s  席位=%s  记录任务=%s  启动=%s  → %s reap %s --yes\n' \
      "$pid" "$(team_orphan_rss_text "$rss")" "$seat" "$task" "$(team_orphan_ts "$start")" "${TEAM_CLI:-team}" "$pid"
  done
  [ "$TEAM_ORPHAN_OTHER_N" -gt 0 ] && printf '  别的项目/身份不明：%s 个，合计 ≥ %sMB（下限：形状判据只认得本项目配置的 agent 形状）\n' \
    "$TEAM_ORPHAN_OTHER_N" "$TEAM_ORPHAN_OTHER_MB"
  [ "$TEAM_ORPHAN_UNJUDGED_N" -gt 0 ] && printf '  未判定：%s 个（它自己那个 tmux server 查询不到；不当作孤儿）\n' "$TEAM_ORPHAN_UNJUDGED_N"
  return 0
}

# team up 的读数：一行（有孤儿 → 计数 + 合计 + 可复制命令；没有 → 一行「无」）。
team_orphan_up_line() {
  if [ "${TEAM_ORPHAN_SCAN:-1}" != "1" ]; then
    printf '孤儿席位进程：普查已关闭（TEAM_ORPHAN_SCAN=0）\n'
    return 0
  fi
  team_orphan_scan
  if [ "$TEAM_ORPHAN_OWN_N" -eq 0 ]; then printf '孤儿席位进程：无\n'; return 0; fi
  printf '孤儿席位进程：%s 个本项目孤儿（合计 %sMB）→ %s reap --orphans --yes\n' \
    "$TEAM_ORPHAN_OWN_N" "$TEAM_ORPHAN_OWN_MB" "${TEAM_CLI:-team}"
}

# digest 容量行**行尾**的提示：主机侧孤儿合计 ≥ TEAM_ORPHAN_WARN_MB 时才有（不是红、不改退出码、
# 不新开行——它落在既有实时字段那一行里，闸门的 digest 归一化一个字都不用改）。
team_orphan_digest_hint() {
  [ "${TEAM_ORPHAN_SCAN:-1}" = "1" ] || return 0
  team_orphan_scan
  local total=$(( TEAM_ORPHAN_OWN_MB + TEAM_ORPHAN_OTHER_MB )) warn="${TEAM_ORPHAN_WARN_MB:-1024}"
  case "$warn" in ''|*[!0-9]*) warn=1024 ;; esac
  [ "$total" -ge "$warn" ] || return 0
  printf '  ｜ 孤儿席位进程合计 ≥ %sMB（本项目 %sMB）→ %s reap --orphans --yes' \
    "$total" "$TEAM_ORPHAN_OWN_MB" "${TEAM_CLI:-team}"
}

team_cmd_ps() {
  team_hdr "容量 · $TEAM_PROJECT"
  printf '  %s\n' "$(team_capacity_line)"
  printf '  底线：空闲 swap ≥ %sMB、RAM+swap ≥ %sMB（低于则拒绝派单）；RAM < %sMB 只警告（卡顿）\n' \
    "$TEAM_MIN_FREE_SWAP_MB" "$TEAM_MIN_TOTAL_MB" "$TEAM_WARN_AVAIL_MB"

  printf '\n存活：\n'
  local pm; pm="$(team_pm_state)"
  case "$pm" in
    running:*) printf '  PM（%s）在运行（%s%s）\n' "$TEAM_PM_WINDOW" "${pm#running:}" "$(team_pm_proof_suffix)" ;;
    starting:*) printf '  PM（%s）正在启动（%s；证据：%s）：不重复拉起\n' \
                 "$TEAM_PM_WINDOW" "${pm#starting:}" "$(team_pm_evidence "$pm")" ;;
    idle:*)    printf '  PM（%s）**未在跑**（空提示符）→ team up\n' "$TEAM_PM_WINDOW" ;;
    unknown:*) printf '  PM（%s）窗口里是**非 PM 进程**（%s，cwd=%s）：不算存活 → team up\n' \
                 "$TEAM_PM_WINDOW" "${pm#unknown:}" "$(team_pane_cwd "$(team_pm_target)" 2>/dev/null || echo '?')" ;;
    foreign:*) printf '  PM（%s）窗口被**别的项目**的进程占着（cwd=%s）：不覆盖\n' \
                 "$TEAM_PM_WINDOW" "$(team_pane_cwd "$(team_pm_target)" 2>/dev/null || echo '?')" ;;
    *)         printf '  PM 窗口缺失 → team up\n' ;;
  esac
  printf '  pulse %s\n' "$(team_pulse_state_text)"

  printf '\n%-30s %8s %8s %9s\n' MODEL RUNNING LIMIT WINDOW
  printf '%-30s %8s %8s %9s\n' ----- ------- ----- ---------
  local m limit running seen=" " win
  for m in $(team_models_known); do
    case "$m" in *=*) m="${m#*=}" ;; esac
    [ -n "$m" ] || continue
    case "$seen" in *" $m "*) continue ;; esac
    seen="$seen$m "
    running="$(team_model_running "$m")"
    limit="$(team_model_limit "$m")"; [ "$limit" = "0" ] && limit="-"
    win="$(team_model_window "$m")"
    [ -n "$win" ] && win="$(team_tokens_human "$win")" || win="?"
    printf '%-30s %8s %8s %9s\n' "$m" "$running" "$limit" "$win"
  done
  team_dim "  WINDOW = 模型上下文窗口（? = 解析不到：TEAM_MODEL_WINDOWS 或 Pi 的模型目录里没有它）"
  # M4.3 A：每个 agent 的会话大小 vs 它当前模型的窗口（只 stat 字节数，不读内容）
  # Committed assignment only; future policy is not the recovery identity.
  printf '\nagent 会话（估算 tok / 模型窗口）：\n'
  local asess any_sess=0 amodel asrc atok awin abytes afile atext a
  for a in $(team_agents); do
    IFS=$'\t' read -r amodel atok awin abytes afile <<< "$(team_agent_session_cols "$a")"
    case "$atok" in ''|*[!0-9]*) continue ;; esac
    [ "$atok" -gt 0 ] || continue
    any_sess=1
    asrc="$(team_agent_model_src "$a")"
    atext="$(team_session_size_text "$atok" "$awin")"
    printf '  %-10s %-34s %10s' "$a" "$amodel·$asrc" "$atext"
    if [ -n "$awin" ] && [ "$atok" -gt "$awin" ]; then
      printf '  ← 超过窗口：复用会被 dispatch 拒绝（--fresh / --allow-overflow）'
    fi
    printf '\n'
  done
  [ "$any_sess" -eq 0 ] && team_dim "  （无：还没有 agent 会话文件）"
  printf '\n活跃窗口（%s）：\n' "$TEAM_SESSION"
  team_tmux_windows "$TEAM_SESSION" 2>/dev/null | sed 's/^/  - /' || team_dim "  session 不存在"
  # P276：孤儿席位进程读数（只增行；只读、不发信号）
  printf '\n'
  team_orphan_reading
  return 0
}

team_cmd_status() {
  team_require_docs
  team_scan_warm   # M50：宽度档（不扫报告）——roster 的 $(…) 子壳经 fork 继承热缓存，免 5×loader 重装
  local id="${1:-}"
  team_cmd_roster
  # 延后队列非空时补一行（delivery-guard 的可见性；空队列不打印任何东西）
  team_outbox_status_line "" || true
  # M46：投递通道降级（没有 inbox-watch 注册时绝不静默退回慢路径；没降级就一个字都不加）
  local dbg; dbg="$(team_inbox_watch_degraded_line 2>/dev/null || true)"
  [ -n "$dbg" ] && team_warn "$dbg"
  # 会议现场（D4）：未读会议与过期未关闭的会议；没有事项 → 一行都不加
  if command -v team_meeting_status_lines >/dev/null 2>&1; then
    team_meeting_status_lines || true
  fi
  printf '\n'
  if [ -n "$id" ]; then
    # M16：抬头行也带名字（`任务 M16：沟通纪律…`）—— 保持 `任务 <ID>：` 前缀不变（既有断言/习惯），
    # 名字直接跟在冒号后面（查不到名字时就是原来的行为）。
    printf '任务 %s：%s\n' "$id" "$(team_task_name "$id")"
    team_board_row "$id" | sed 's/^/  /' || true
    if team_find_report "$id" >/dev/null 2>&1; then
      printf '  报告 %s（%s 行）\n' "$(team_find_report "$id")" "$(wc -l < "$(team_find_report "$id")" | tr -d ' ')"
    else
      printf '  报告：缺失\n'
    fi
    [ -f "$TEAM_DOCS_ABS/reviews/$id.md" ] && {
      # F12：路径旁边必须带判定（否则“没跑过门禁的 SKIPPED”和 PASS 在账本上长得一样）
      local rv rhead rnote rextra=""
      rv="$(team_review_record_verdict "$id")"
      rhead="$(team_review_record_head "$id")"
      rnote="$(team_review_record_note "$id")"
      [ -n "$rhead" ] && rextra=" · HEAD $rhead"
      [ -n "$rnote" ] && rextra="$rextra · $rnote"
      printf '  复验 %s（判定: %s%s）\n' "$TEAM_DOCS_ABS/reviews/$id.md" "${rv:-未知}" "$rextra"
    }
    # M9.4 + P211：看板已裁决（done/closed/dropped）→ 这份报告不列在待复验里。为什么必须说出来：
    # 静默跳过是假阴性藏身的地方，PM 看不到“它没被列”就只能猜。
    local bst brp
    bst="$(team_board_status "$id")"
    case "$bst" in
      done|closed)
        brp="$(team_find_report "$id" 2>/dev/null || true)"
        if [ -n "$brp" ] && team_report_unverified "$id"; then
          printf '  待复验：**不列**（看板是 %s；报告的证据在看板转变时核对，见 %s/reviews/%s-done.md）\n' \
            "$bst" "$TEAM_DOCS_DIR" "$id"
        fi ;;
      dropped)
        # dropped 不走 done 的证据闸门，也没有 reviews/<ID>-done.md 可指：如实说「被丢弃」，别指一份不存在的记录。
        brp="$(team_find_report "$id" 2>/dev/null || true)"
        if [ -n "$brp" ] && team_report_unverified "$id"; then
          printf '  待复验：**不列**（看板是 dropped：任务已被显式丢弃，不是「已交付待复验」；digest 的「已按看板跳过」一行会点名它）\n'
        fi ;;
    esac
  else
    printf 'BOARD：\n'
    grep -E '^\|' "$TEAM_DOCS_ABS/BOARD.md" 2>/dev/null | tail -n +3 | sed 's/^/  /' || true
  fi
  # P276：孤儿席位进程读数（只增行；ps 与 status 共用同一个函数 → 两处逐字一致）
  printf '\n'
  team_orphan_reading
  return 0
}

# M31（V18 F-V18-4）+ P47/R2：复验/交付记录写在**任何一个工作区**却没入账 —— `team review` 把记录写进
# `$TEAM_DOCS_ABS/reviews/`（主检出的 docs 目录），agent 的报告与包文件写在工作树里，而 PM 的 squash
# 合并只带分支内容：这些文件会原地悬置（M22/M28/M30/P18/P36 的 reviews 与报告包都 untracked）。digest
# 必须让 PM 在合并流里立刻看见，所以**主检出与每个工作树都扫**。
# 只读：每个源一次 `git status --porcelain --untracked-files=all`（`--untracked-files=all` 让报告包
# 目录里的文件也点名），不写任何东西；只看配置的 `<docs>/reviews` 与 `<docs>/reports` 两条路径
# （其它脏文件、构建临时目录一律静默）。
# 输出：主检出一行一个 <相对主检出的记录路径>；工作树一行一个 `<agent>: <工作树内相对路径>`
# （工作树目录名即 agent；包内文件用它自己的路径）。工作树里 `git status` 失败（陈旧目录已不是工作树）
# → 静默跳过。一份记录也没有（或读不出）→ 返回 1（调用方按「无」处理）。
team_untracked_records() {
  local found=0 dir out rel i
  local -a dirs=() names=()
  dirs=("$TEAM_MAIN_ROOT"); names=("")
  for dir in "$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR"/*/; do
    [ -d "$dir" ] || continue
    [ -e "${dir%/}/.git" ] || continue      # 不是工作树（陈旧目录）→ 不必花一次 git status
    dir="${dir%/}"
    dirs+=("$dir"); names+=("$(basename "$dir")")
  done
  for i in "${!dirs[@]}"; do
    out="$(git -C "${dirs[$i]}" status --porcelain --untracked-files=all -- \
          "$TEAM_DOCS_DIR/reviews" "$TEAM_DOCS_DIR/reports" 2>/dev/null)" || continue
    [ -n "$out" ] || continue
    while IFS= read -r rel; do
      [ -n "$rel" ] || continue
      if [ -n "${names[$i]}" ]; then printf '%s: %s\n' "${names[$i]}" "$rel"
      else printf '%s\n' "$rel"; fi
      found=1
    done < <(printf '%s\n' "$out" | sed -n 's/^?? //p' | awk -F/ '$NF !~ /^\./')
  done
  [ "$found" -eq 1 ] || return 1
  return 0
}

# M31 × M16：记录文件名里带着任务代号，警告行必须随身带名字（与 [3]/[4]/[5] 同一口径）。
# 从路径尽力而为地取候选 id（reviews/<ID>[-suffix].{md,log} / reports/<ID>-<agent>[/…]），
# 逐段往前试「已知任务」；都不认识时退回第一段 —— 查不到名字时调用方只印路径，不编名字。
team_record_task_id() { # <记录路径> → 候选任务 id（取不到 → 空）；工作树记录带 `<agent>: ` 前缀，先剥掉
  local rel="${1:-}" base comp p
  [ -n "$rel" ] || return 0
  case "$rel" in *": "*) rel="${rel#*: }" ;; esac
  case "$rel" in
    "$TEAM_DOCS_DIR/reviews/"*) base="$(basename "$rel")"; base="${base%.md}"; base="${base%.log}" ;;
    "$TEAM_DOCS_DIR/reports/"*) comp="${rel#"$TEAM_DOCS_DIR/reports/"}"; comp="${comp%%/*}"; base="${comp%.md}" ;;
    *) return 0 ;;
  esac
  p="$base"
  while [ -n "$p" ]; do
    team_task_id_known "$p" && { printf '%s\n' "$p"; return 0; }
    case "$p" in *-*) p="${p%-*}" ;; *) break ;; esac
  done
  printf '%s\n' "${base%%-*}"
}

# ---------------------------------------------------------------- P45/B2 · change 归组（digest 的 [6] 段）
# 判据与 `team change status` 同源：任务映射走 team_change_tasks（严格 `change:` 读取的唯一实现），就绪
# 走 team_change_readiness（design §6 的唯一谓词）—— 两个界面不会各写一份。token 上限是**一个**常量
# （面板 reader 用同一默认值），所以行宽有界；超出的 change 只留一条 `+N` 尾巴（与 digest 其它有界列表同风格）。
TEAM_CHANGE_TASK_CAP="${TEAM_CHANGE_TASK_CAP:-8}"
team_change_token_text() { # <change id> → "<ID> <看板状态> · … · +N"（没有映射任务 → 空输出）
  local id="$1" tid _tphase _agent _brief st n=0 more=0 text=""
  while IFS=$'\t' read -r tid _tphase _agent _brief; do
    [ -n "$tid" ] || continue
    n=$((n + 1))
    if [ "$n" -gt "$TEAM_CHANGE_TASK_CAP" ]; then more=$((more + 1)); continue; fi
    st="$(team_board_status "$tid")"; [ -n "$st" ] || st="-"
    text="${text:+$text · }$tid $st"
  done < <(team_change_tasks "$id")
  [ "$more" -gt 0 ] && text="${text:+$text · }+$more"
  [ -n "$text" ] && printf '%s\n' "$text"
  return 0
}

# [6] 段的全部行（不含缩进/颜色；调用方决定空段怎么 dim）。判定权全在既有函数手里：
#   · 「有没有任务」/ token 由 team_change_tasks（严格 change: 的唯一实现）决定；
#   · 就绪标记由 team_change_readiness（design §6 的唯一谓词）决定——只对**要显示的正常行**算（有界）。
# 排序：两种标记行在先（「任务指向不存在的目录」→「目录没有任务指向」），正常行在后（名字序）；
# 因此真正需要人看的异常不会被 8 行的上限挤到 +N 里。
# 归档的 change 不算「目录不存在」（归档是正常终点，openspec list / team change status 也只认活动目录）。
team_change_group_lines() { # [<最多几行>] → 每行一条
  local cap="${1:-$TEAM_CHANGE_TASK_CAP}" spec_dir dir id line mark
  local -a ids=() have=()
  local -A toks=()   # change id → token 文本（只算一次）
  spec_dir="$(team_spec_dir_abs)"; dir="$spec_dir/changes"
  local d
  if [ -d "$dir" ]; then
    for d in "$dir"/*/; do
      [ -d "$d" ] || continue
      id="${d%/}"; id="${id##*/}"
      [ "$id" = "archive" ] && continue
      ids+=("$id"); have+=("1")
    done
  fi
  if [ -d "$TEAM_DOCS_ABS/tasks" ]; then
    local cand seen="|"
    for id in ${ids[@]+"${ids[@]}"}; do seen="$seen$id|"; done
    while IFS= read -r cand; do
      [ -n "$cand" ] || continue
      case "$cand" in -|*[!A-Za-z0-9._-]*) continue ;; esac
      case "$seen" in *"|$cand|"*) continue ;; esac
      seen="$seen$cand|"
      ids+=("$cand"); have+=("0")
    done < <(awk 'match($0, /^[[:space:]]*change:[[:space:]]+[^[:space:]]/) {
        v = $0; sub(/^[[:space:]]*change:[[:space:]]*/, "", v); sub(/[[:space:]]+#.*$/, "", v)
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", v); if (v != "" && v != "-") print v
      }' "$TEAM_DOCS_ABS/tasks"/*.md 2>/dev/null | LC_ALL=C sort -u)
  fi
  local i
  for i in "${!ids[@]}"; do toks["${ids[$i]}"]="$(team_change_token_text "${ids[$i]}")"; done
  # ① 分类：标记行（缺失目录 → 无任务）在前，正常行（有目录 + 有任务）在后
  local -a marks=() normal=()
  for i in "${!ids[@]}"; do
    id="${ids[$i]}"
    if [ -z "${toks[$id]}" ] && [ "${have[$i]}" = "1" ]; then
      marks+=("change $id · （没有任务指向它）")
    elif [ -n "${toks[$id]}" ] && [ "${have[$i]}" = "0" ]; then
      if [ -d "$spec_dir/changes/archive/$id" ] || compgen -G "$spec_dir/changes/archive/*-$id" >/dev/null 2>&1; then continue; fi
      mark="ready"; team_change_ready "$id" || mark="not ready"
      marks+=("change $id · $mark（change 目录不存在）→ ${toks[$id]}")
    elif [ -n "${toks[$id]}" ]; then
      normal+=("$id")
    fi
  done
  # ② 标记行在前（异常不会被上限挤到 +N 里），正常行按名字序；整体 8 行上限 + 「+N」尾巴
  local shown=0 hidden=0
  for line in ${marks[@]+"${marks[@]}"}; do
    shown=$((shown + 1)); [ "$shown" -gt "$cap" ] && { hidden=$((hidden + 1)); continue; }
    printf '%s\n' "$line"
  done
  local -a sorted=()
  while IFS= read -r id; do if [ -n "$id" ]; then sorted+=("$id"); fi; done < <(printf '%s\n' ${normal[@]+"${normal[@]}"} | LC_ALL=C sort)
  for id in ${sorted[@]+"${sorted[@]}"}; do
    mark="ready"; team_change_ready "$id" || mark="not ready"
    line="change $id · $mark → ${toks[$id]}"
    shown=$((shown + 1)); [ "$shown" -gt "$cap" ] && { hidden=$((hidden + 1)); continue; }
    printf '%s\n' "$line"
  done
  [ "$hidden" -gt 0 ] && printf '… +%s（另有 %s 个未归档 change）\n' "$hidden" "$hidden"
  return 0
}

team_cmd_digest() {
  team_require_docs
  team_scan_warm --reports   # M50：全量档 —— [3] 逐份迭代报告，预热后所有判定函数吃热缓存（判定逻辑不变）
  team_hdr "teamsmith digest · $TEAM_PROJECT · $(team_timestamp)"

  local live=0 total=0 a
  for a in $(team_agents); do
    total=$((total + 1)); team_agent_live "$a" && live=$((live + 1))
  done
  # skill 版本：本会话加载的 vs 磁盘（skill 更新靠 /reload）
  printf '  %s\n' "$(team_update_notice)"

  printf '\n%s\n' "[1] 容量与存活"
  printf '  agent %s/%s 在跑 ｜ %s' "$live" "$total" "$(team_capacity_line)"
  local pm; pm="$(team_pm_state)"
  case "$pm" in
    running:*) printf '  PM ● 在运行（%s%s）' "${pm#running:}" "$(team_pm_proof_suffix)" ;;
    starting:*) printf '  PM ○ 正在启动（%s；不重复拉起）' "${pm#starting:}" ;;
    idle:*)    printf '  PM ○ **未在跑**（空提示符）→ team up' ;;
    unknown:*) printf '  PM ○ 窗口里是非 PM 进程（%s）→ team up' "${pm#unknown:}" ;;
    foreign:*) printf '  PM ○ 窗口被别的项目占着（不覆盖）' ;;
    *)         printf '  PM ○ 窗口缺失 → team up' ;;
  esac
  printf ' ｜ pulse %s%s\n' "$(team_pulse_state_text)" "$(team_orphan_digest_hint)"
  # 延后投递：队列非空才打印（delivery-guard：排队/held 必须看得见；空队列一个字都不加）
  team_outbox_status_line "  " || true
  # M46：投递通道降级（PM 的一行视角；`team_pm_state` 已经在手，复用同一次读取）
  local dbg; dbg="$(team_inbox_watch_degraded_line "$(team_pm_target)" "$pm" 2>/dev/null || true)"
  [ -n "$dbg" ] && team_warn "  $dbg"

  local pend; pend="$(team_pending_text || true)"
  if team_in_standby; then
    printf '  待命             on（原因：%s）→ pulse 不会叫醒 PM；%s standby off 恢复\n' "$(team_standby_reason || echo -)" "$TEAM_CLI"
  fi
  printf '  待办计数         %s\n' "${pend:-0}"
  # 会议现场（D4）：未读的会议与过期未关闭的会议（没有事项 → 一行都不加）
  local mtg=""
  if command -v team_meeting_status_lines >/dev/null 2>&1; then
    mtg="$(team_meeting_status_lines 2>/dev/null || true)"
  fi
  [ -n "$mtg" ] && printf '%s\n' "$mtg"
  # M48：看板重复 ID 的可见性（面板光标按行身份走，但状态/报告按 ID 指行——重复不能只靠肉眼）
  local bdup; bdup="$(team_board_duplicate_line || true)"
  [ -n "$bdup" ] && team_warn "  $bdup（board add 会拒绝新重复；board set / assign 按 ID 寻址）"

  printf '\n%s\n' "[2] 待处理通知"
  local any=0 n rlabel
  # 收件人 = 名册 + inbox/ 里实际存在的文件（含 PM 自己的收件箱与打错名字的收件箱）：
  # 写了一行却没人看见是 M6.3 F26/F18 的根因。
  for a in $(team_inbox_recipients); do
    n="$(team_inbox_new "$a")"
    if [ "$n" -gt 0 ]; then
      any=1
      rlabel=""; [ "$a" = "pm" ] && rlabel="（PM 自己的收件箱）"
      printf '  %s%s · %s 条新\n' "$a" "$rlabel" "$n"
      team_inbox_since "$a" | tail -3 | sed 's/^/      /'
    fi
  done
  [ "$any" -eq 0 ] && team_dim "  （无）"
  # turn-notice-in-pm-inbox（A2）：敲门被跳过的通知、以及没写进 PM 收件箱的指针 —— 两行只为回答
  # 「为什么我没收到通知」；为 0 不打印，也不进待办计数（叫醒判据在 team_pending_text）。
  local skipped pfailed
  skipped="$(team_inbox_skipped_knock_summary || true)"
  if [ -n "$skipped" ]; then
    printf '  未敲门 %s 条已记录的通知没有叫醒 PM（%s）—— 见 %s/inbox/pm.md 的 knock= 字段\n' \
      "${skipped%%$'\t'*}" "${skipped#*$'\t'}" "$TEAM_DOCS_DIR"
  fi
  pfailed="$(team_knock_pointer_failed_count || true)"
  case "$pfailed" in ''|*[!0-9]*) pfailed=0 ;; esac
  if [ "$pfailed" -gt 0 ]; then
    printf '  指针缺失 %s 条通知没有写进 PM 收件箱（pointer-write-failed；state/notify-knock.log 当前代，更早的代不计）\n' "$pfailed"
  fi
  # notice-fulltext-and-asks：一条完成消息的末尾在问 PM 要裁决时，它自己带 asks=<n>；这里只把它数给 PM 看。
  local asked; asked="$(team_inbox_asks_summary || true)"
  if [ -n "$asked" ]; then
    printf '  待回答 %s 条完成消息里有待你回答的问题（%s）—— team inbox pm 读原文\n' \
      "${asked%%$'\t'*}" "${asked#*$'\t'}"
  fi
  local ign; ign="$(team_reports_ignored || true)"
  [ -n "$ign" ] && team_dim "  忽略的非任务报告：$(printf '%s' "$ign" | tr '\n' ' ')（里程碑/结项类；要计为任务就让它出现在 BOARD 里）"

  printf '\n%s\n' "[3] 待复验（真任务报告：记录缺失 / 记录已过期（分支又动了）/ 没跑过门禁；草稿另标；看板已 done/closed/dropped 的不列）"
  local facts actions kind fact_id fact_key fact_line sources=''
  if facts="$(team_pulse_actions)"; then
    actions="$(team_pulse_action_lines --digest <<< "$facts")"
    printf '  PM 当前事项\n%s\n' "${actions:-  （无）}"
    while IFS=$'\x1f' read -r kind fact_id fact_key fact_line; do
      case "$kind" in S|D) sources+="  - $(team_pulse_digest_line "$fact_id" "$fact_line")"$'\n' ;; esac
    done <<< "$facts"
    [ -z "$sources" ] || printf '  事项来源\n%s' "$sources"
  else
    printf '  Cannot read current PM actions.\n'
  fi
  printf '  报告记录\n'
  any=0
  # M9.4：候选清单只解析一轮，列清单与被看板跳过的清单共用它（这个段落每次巡检都跑）
  local cands; cands="$(team_report_primary_candidates)"
  local rid disp rep where act
  while IFS=$'\t' read -r rid disp rep; do
    [ -n "$disp" ] || continue
    any=1
    where=""
    case "$rep" in
      "$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR/"*)
        local who="${rep#"$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR"/}"; who="${who%%/*}"
        # M9.4 ④：叠分支会把别的任务的报告带进这个工作树 —— 那是副本，不是「在它的分支上」。
        if [ "$(team_report_copy_rank "$rep" "${rid:-${disp%%-*}}")" = "1" ]; then
          where="（在 $who 分支上）"
        else
          where="（副本：在 $who 的工作树里，本任务自己的工作树里没有它）"
        fi ;;
    esac
    # M4.3 C：`team review` 从任务分支的 checkout 里摘录报告 —— 还在 agent 工作区里的草稿摘不到，
    # 所以草稿不能指向 review（“signal 早于可操作”的现场），只说明等交付；仍然列出来（不静默丢）。
    # M9.8：草稿判据只有一份实现（team_report_is_draft）—— 它同时决定「算不算唤醒」（不算）；
    # 两边各判一次就会分家：digest 说「等交付」、watchdog 却按它叫醒你。
    if team_report_is_draft "$rep"; then
      act="report 未提交：先等 agent 交付（不指 review：这份报告还不在任务分支的 HEAD 里）"
    else
      # Retain phase evidence as a source, not a conclusion about who owns the next step.
      case "$(team_task_phase "${rid:-${disp%%-*}}")" in
        explore|propose|archive) act="$(team_report_pending_action "${rid:-${disp%%-*}}")" ;;
        *) act="已提交报告；是否需要处理见上方事项。" ;;
      esac
    fi
    # M16：待复验清单的每个代号都要在同一行带名字。名字贴在**整条显示单元的最后**
    # （`<报告名> [标记]（归属）（名字）`）：前面的报告名/标记/归属是既有回归断言钉住的产物，
    # 名字加在后面既让同一行有名字，也不动那些历史的守门断言。
    printf '  %s%s%s  %s\n' "$disp" "$where" "$(team_task_name_suffix "${rid:-${disp%%-*}}")" "$act"
  done < <(team_reports_pending_list "$cands")
  [ "$any" -eq 0 ] && team_dim "  （无）"
  local ign; ign="$(team_reports_ignored || true)"
  [ -n "$ign" ] && team_dim "  忽略的非任务报告：$(printf '%s' "$ign" | tr '\n' ' ')（里程碑/结项类；要计为任务就让它出现在 BOARD 里）"
  # M9.4 ③：被看板跳过的要点名（静默跳过 = 假阴性藏身处）。只报「本来会被列出来」的那些：
  # 有有效记录的报告本来也不列，把它们混进来只会制造新噪音。
  local sskip sid sname spath sname_list="" sn=0
  sskip="$(team_reports_skipped_by_board "$cands" || true)"
  while IFS=$'\t' read -r sid sname spath; do
    [ -n "$sid" ] || continue
    # M16：跳过行同样要点到名字（这一行是 PM 唯一能看到「它为什么没列」的地方）
    sn=$((sn + 1)); sname_list="${sname_list:+$sname_list、}${sname}$(team_task_name_suffix "$sid")"
  done <<< "$sskip"
  if [ "$sn" -gt 0 ]; then
    team_dim "  已按看板跳过 ${sn} 份报告（任务已 done/closed/dropped）：$sname_list · done/closed 的证据在 board set 时核对（M9.2），dropped 是显式丢弃，这里不重复质疑"
  fi

  # 待收尾：agent 做了活但没收干净（脏工作区 / 相对 upstream 有未 push 的提交）——CEP 实测的盲区。
  # F4：这里只对「真的没 push 出去」报警；领先保护分支是**另一个指标**，单独标出来（旧实现混为一谈）。
  printf '\n%s\n' "[4] 待收尾（脏工作区 / 相对 upstream 未 push 的提交；领先按 $TEAM_PROTECTED_BRANCH 另计；squash 已合并单独标注）"
  local sa swt sbranch sdirty sahead supahead stask sany=0 sfacts supnote sact
  for sa in $(team_agents); do
    swt="$(team_agent_worktree "$sa")"
    [ -d "$swt" ] || continue
    IFS=$'\t' read -r sbranch sdirty sahead supahead <<< "$(team_git_cols "$swt")"
    # M4.3 D：squash 合并后的分支不是「待收尾」（内容已在保护分支里）：不喊 push、不给 say 建议。
    # 脏工作区 / 真的未 push 优先：那种情况下这个判定不成立，走下面的旧逻辑。
    if team_wrapup_is_squash_merged "$swt" "$sdirty" "$sahead" "$supahead"; then
      sany=1
      stask="$(team_task_label "$(team_state_get "$sa" task '-')")"
      printf '  %-10s %-52s ｜ %s ｜ %s\n' "$sa" "已合并（squash，内容一致）· 无需 push" "$sbranch" "$stask"
      printf '             %s\n' "（启发式：tip 的 tree 出现在 $TEAM_PROTECTED_BRANCH 最近 ${TEAM_SQUASH_LOOKBACK:-200} 个提交里；不放心就 git diff $TEAM_PROTECTED_BRANCH..$sbranch）"
      continue
    fi
    sfacts=""; supnote=""
    [ "${sdirty:-0}" -gt 0 ] 2>/dev/null && sfacts="脏 $sdirty"
    case "${supahead:-}" in
      -)  # 没有 upstream：push 状态无法判定，绝不冒充「未 push N」
          supnote="无 upstream（未 push 无法判定）"
          if [ "${sahead:-0}" -gt 0 ] 2>/dev/null; then
            if [ "${TEAM_VCS:-local}" = "local" ]; then supnote="$supnote · 领先 $TEAM_PROTECTED_BRANCH $sahead（本地模式：PM 合并，不需要 push）"
            else supnote="$supnote · 领先 $TEAM_PROTECTED_BRANCH $sahead（要 push 先 git push -u $TEAM_REMOTE HEAD）"; fi
          fi ;;
      '?') sfacts="${sfacts:+$sfacts · }未 push ?（upstream 解析不到）" ;;
      *)   if [ "${supahead:-0}" -gt 0 ] 2>/dev/null; then
             sfacts="${sfacts:+$sfacts · }未 push $supahead（相对 @{upstream}）· 领先 $TEAM_PROTECTED_BRANCH ${sahead:-?}"
           fi ;;
    esac
    [ -n "$sfacts" ] || [ -n "$supnote" ] || continue
    sany=1
    stask="$(team_task_label "$(team_state_get "$sa" task '-')")"
    sact="${sfacts:-—}"; [ -n "$supnote" ] && sact="${sact}${sact:+ ｜ }$supnote"
    printf '  %-10s %-52s ｜ %s ｜ %s\n' "$sa" "$sact" "$sbranch" "$stask"
    if [ -n "$sfacts" ]; then
      case "${supahead:-}" in
        '?') printf '             → %s say %s "收尾：提交并 push（upstream 解析不到：先 git fetch --prune 或重设 upstream）"\n' "$TEAM_CLI" "$sa" ;;
        *)   printf '             → %s say %s "收尾：提交并 push"\n' "$TEAM_CLI" "$sa" ;;
      esac
    fi
  done
  # M31（V18 F-V18-4）：记录只在工作区、没进任何提交 —— squash 合并带不走它们（归档时才发现就晚了）。
  # M16：路径里带代号 → 每条记录自己一行并随身带名字（不同记录不共行：某条查不到名字时
  # 不能因为同行别处的括号看起来像“给它编了名字”）。
  local recs nrecs total r
  recs="$(team_untracked_records || true)"
  if [ -n "$recs" ]; then
    total="$(printf '%s\n' "$recs" | grep -c .)"
    sany=1
    printf '  %s记录未入账%s       %s 份 untracked（squash 合并只带分支内容，先提交再合并/归档）：\n' \
      "$C_YEL" "$C_RESET" "$total"
    nrecs=0
    while IFS= read -r r; do
      [ -n "$r" ] || continue
      nrecs=$((nrecs + 1))
      if [ "$nrecs" -gt 8 ]; then printf '    · …（另有 %s 份，%s status 看全量）\n' "$((total - 8))" "$TEAM_CLI"; break; fi
      printf '    · %s%s\n' "$r" "$(team_task_name_suffix "$(team_record_task_id "$r")")"
    done <<< "$recs"
  fi
  [ "$sany" -eq 0 ] && team_dim "  （无：没有脏工作区，也没有相对 upstream 的未 push 提交）"

  printf '\n%s\n' "[5] 任务板"
  # Resolve the columns and select task rows from the same board bytes.
  local board="$TEAM_DOCS_ABS/BOARD.md" snapshot='' cols ic tc sc
  if [ -f "$board" ]; then snapshot="$(< "$board")" || return; fi
  cols="$(team_board_cols_direct - <<< "$snapshot")" || return
  read -r ic tc _ _ _ sc <<< "${cols:-2 3 4 5 6 7}"
  awk -F'|' -v ic="$ic" -v tc="$tc" -v sc="$sc" "$_team_board_label_awk"'
    function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    label_task(ic,tc,sc) {
      st = trim($(sc))
      if (st == "dropped") next
      count[st]++
      if (st != "done") row[++n] = $0
    }
    END {
      printf "  todo=%d wip=%d review=%d blocked=%d done=%d\n", count["todo"], count["wip"], count["review"], count["blocked"], count["done"]
      for (i=1; i<=n; i++) print "  " row[i]
    }' <<< "$snapshot" || return

  printf '\n%s\n' "[5] 建议"
  local suggestion=0
  for a in $(team_agents); do
    if ! team_agent_live "$a"; then
      local task; task="$(team_state_get "$a" task '')"
      [ -n "$task" ] && { printf '  · %s 未在跑但仍有任务 %s → %s dispatch 续跑，或 close %s\n' "$a" "$(team_task_label "$task")" "$TEAM_CLI" "$task"; suggestion=1; }
    fi
  done
  [ "$suggestion" -eq 0 ] && team_dim "  （无）"

  printf '\n%s\n' "[6] change 归组"
  local cgl
  cgl="$(team_change_group_lines)"
  if [ -z "$cgl" ]; then
    team_dim "  （无）"
  else
    printf '%s\n' "$cgl" | sed 's/^/  /'
  fi
  printf '\n'
}

# ---------------------------------------------------------------- 明细读面：team inbox <agent> --detail
# turn-notice-merge · 收件箱行是**汇总**，原始事件在 state/notify.log（一行一事件）。这里只读：
# 不 ack、不改未读数；对每条合并行核对 `×N` 与当前代里该键的记录数，缺文件/被轮转出去 →
# 点名缺口与 state/notify.log.1 并非零退出（「静默空输出」就是这条要消灭的假绿）。
team_inbox_detail() { # <agent> → 0 = 当前代记录完整；1 = 有缺口（点名）
  local agent="$1"
  local f detail rot_file line r k n count pair rc=0 recs_n=0 merged_n=0 gap_n=0
  f="$(team_inbox_file "$agent")"
  detail="$TEAM_STATE_DIR/notify.log"
  rot_file="${detail}.1"
  printf '%s=== %s --detail（回合通知的原始明细；只读）%s\n' "$C_BOLD" "$agent" "$C_RESET"
  if [ -f "$detail" ]; then
    local gen="当前代" hdr
    hdr="$(head -n 1 "$detail" 2>/dev/null || true)"
    case "$hdr" in '# rotation '*) gen="当前代（本轮由轮转开始：${hdr#\# rotation }）" ;; esac
    printf '  读取：%s（%s）\n' "$detail" "$gen"
  else
    printf '  读取：%s（缺失）\n' "$detail"
  fi
  [ -f "$rot_file" ] && printf '  上一代：%s\n' "$rot_file"
  # 当前代的原始记录按**各自的合并键**计数（键的第一个分量就是发送者）。
  # turn-notice-in-pm-inbox：合并行的 ×N 必须与**该行自己的键**的记录比，不能按文件席位取：pm.md 里
  # 的指针行属于发送者（键是 dev|delivered|P362|-），按文件席位取会把每一条 ×N 指针行都判成缺口。
  # 缺口判据（缺文件、被轮转出去）一字不松。
  local -a RKEYS=()
  local -A KC=() SHOWN=()
  local runs_n
  if [ -f "$detail" ]; then
    while IFS= read -r line; do
      case "$line" in '- '*) ;; *) continue ;; esac
      k="$(team_notify_line_key "$line" 2>/dev/null || true)"
      [ -n "$k" ] || continue
      RKEYS+=("$k"); KC["$k"]=$(( ${KC["$k"]:-0} + 1 ))
    done < "$detail"
  fi
  # 列出的键 = 本文件里出现的键（合并行与单事件行都算）∪ 文件席位自己的键
  # （后一半让「行被删/被轮转出去」时原始记录仍然可读，与旧行为一致）。
  if [ -f "$f" ]; then
    while IFS= read -r line; do
      k="$(team_notify_line_key "$line" 2>/dev/null || true)"
      [ -n "$k" ] && SHOWN["$k"]=1
    done < "$f"
  fi
  for k in "${RKEYS[@]:-}"; do
    [ -n "$k" ] || continue
    [ "${k%%|*}" = "$agent" ] && SHOWN["$k"]=1
  done
  recs_n=0; runs_n=0
  for k in "${!SHOWN[@]}"; do runs_n=$((runs_n + 1)); recs_n=$((recs_n + ${KC["$k"]:-0})); done
  printf '  原始记录：%s 条（%s 个 run；键的第一个分量是发送者）\n' "$recs_n" "$runs_n"
  for k in $(printf '%s\n' "${!SHOWN[@]}" | LC_ALL=C sort); do
    printf '    agent:%s · %s · %s · awaiting=%s → %s 条\n' \
      "${k%%|*}" "$(printf '%s' "$k" | cut -d'|' -f2)" "$(printf '%s' "$k" | cut -d'|' -f3)" "$(printf '%s' "$k" | cut -d'|' -f4)" "${KC["$k"]:-0}"
  done
  printf '  合并行核对：\n'
  if [ -f "$f" ]; then
    while IFS= read -r line; do
      local head="${line#- }"
      head="${head%% :: *}"
      case "$head" in *'×'*) ;; *) continue ;; esac
      merged_n=$((merged_n + 1))
      n="$(team_notify_line_events "$line")"
      k="$(team_notify_line_key "$line" 2>/dev/null || true)"
      count="${KC["$k"]:-0}"
      pair="$(team_notify_line_iso "$line")/$(team_notify_line_iso_last "$line")"
      if [ "$count" -ge "$n" ]; then
        printf '    ×%s first=%s last=%s → 记录 %s/%s OK\n' "$n" "${pair%%/*}" "${pair#*/}" "$count" "$n"
      else
        gap_n=$((gap_n + 1))
        printf '    ×%s first=%s last=%s → 记录 %s/%s **缺口**（键 agent:%s · %s）；state/notify.log 当前代只有 %s 条；更早的记录在 state/notify.log.1\n' \
          "$n" "${pair%%/*}" "${pair#*/}" "$count" "$n" "${k%%|*}" "$(printf '%s' "$k" | cut -d'|' -f2)" "$count"
        rc=1
      fi
    done < "$f"
  fi
  [ "$merged_n" -gt 0 ] || printf '    （没有合并行）\n'
  if [ "$gap_n" -gt 0 ]; then
    printf '  **缺口汇总**：%s 条合并行的原始记录不完整（找不到的请到 state/notify.log.1 找；未被记录的事件不会出现在任何 ×N 里）\n' "$gap_n"
    rc=1
  fi
  return "$rc"
}

team_cmd_inbox() {
  local agent="" ack=0 all=0 detail=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --ack) ack=1; shift ;;
      --all) all=1; shift ;;
      --detail) detail=1; shift ;;
      -*) team_usage_die "inbox: 未知参数 $1" ;;
      *) agent="$1"; shift ;;
    esac
  done
  if [ "$detail" = 1 ] && [ "$ack" = 1 ]; then team_usage_die "inbox: --detail 与 --ack 不同用（--detail 只读）"; fi
  local targets=()
  if [ -n "$agent" ]; then targets=("$agent"); else mapfile -t targets < <(team_inbox_recipients); fi
  local a n f label rc=0 total start shown
  for a in "${targets[@]}"; do
    if [ "$detail" = 1 ]; then
      team_inbox_detail "$a" || rc=1
      continue
    fi
    f="$(team_inbox_file "$a")"
    [ -f "$f" ] || continue
    # 上界与打印内容来自同一次有界读取：区间在打印前固定，打印后不重数；短读/输出失败在确认前非零退出。
    total="$(team_inbox_total "$a")"
    label=""; [ "$a" = "pm" ] && label="（PM 自己的收件箱）"
    if [ "$all" = "1" ]; then
      printf '%s === %s%s（全部 %s 行）%s\n' "$C_BOLD" "$a" "$label" "$total" "$C_RESET"
      team_inbox_raw_since "$a" 0 "$total" | sed 's/^/  /'
    else
      start="$(team_inbox_start "$a" "$total")"
      shown="$(team_inbox_since "$a" "$start" "$total" && printf x)"
      shown="${shown%x}"
      n="$(printf '%s' "$shown" | wc -l | tr -d ' ')"
      [ "$n" -gt 0 ] || continue
      printf '%s === %s%s（新 %s 条）%s\n' "$C_BOLD" "$a" "$label" "$n" "$C_RESET"
      printf '%s' "$shown" | sed 's/^/  /'
    fi
    if [ "$ack" = "1" ]; then
      team_inbox_ack_set "$a" "$total"
    fi
  done
  [ "$ack" = "1" ] && team_ok "已标记为已读（--ack）"
  return "$rc"
}

# ---------------------------------------------------------------- P23/B1 · change 视图（只读）
# design §7：把「一个 change 的任务 / delta 写者 / 阻塞」摆在一屏里。只读：不写文件、不写看板。
# 分支 diff 只在**能解析到分支**的任务上各跑一次 `git diff --name-only`（一个 change 一次命令，
# 不进巡检热路径）；其余全部来自一次 awk 扫描与既有的 done 闸门判据。
team_json_str() { printf '"%s"' "$(team_json_escape "${1:-}")"; }

team_json_array() { # stdin：每行一个字符串（空行跳过） → ["a","b"]
  local first=1 line
  printf '['
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    [ "$first" = 1 ] || printf ','
    first=0
    team_json_str "$line"
  done
  printf ']'
}

team_cmd_change() {
  local sub="${1:-status}"
  [ $# -gt 0 ] && shift
  case "$sub" in
    status) ;;
    -*) team_usage_die "change: 未知参数 $sub" ;;
    *) team_usage_die "change: 未知子命令 $sub（change status <id> [--json]）" ;;
  esac
  local id="" json=0 arg
  for arg in "$@"; do
    case "$arg" in
      --json) json=1 ;;
      -*) team_usage_die "change status: 未知参数 $arg" ;;
      *) if [ -z "$id" ]; then id="$arg"; else team_usage_die "change status: 多余参数 $arg"; fi ;;
    esac
  done
  [ -n "$id" ] || team_usage_die "change status <id> [--json]"
  team_require_docs

  local spec_root cdir have_dir=0 rows
  spec_root="$(team_spec_dir_abs)"
  cdir="$spec_root/changes/$id"
  [ -d "$cdir" ] && have_dir=1
  rows="$(team_change_tasks "$id")"
  if [ -z "$rows" ] && [ "$have_dir" = "0" ]; then
    if [ "$json" = "1" ]; then
      printf '{"id":%s,"ready":false,"tasks":[],"deltas":[],"blockers":[%s]}\n' \
        "$(team_json_str "$id")" "$(team_json_str "没有任务指向它，也没有 $TEAM_SPEC_DIR/changes/$id/ 目录")"
    fi
    team_err "change $id：没有任务指向它（$TEAM_DOCS_DIR/tasks/*.md 里没有 change: $id），也没有 $TEAM_SPEC_DIR/changes/$id/ 目录"
    return 1
  fi

  local authors; authors="$(team_change_apply_authors "$id")"
  local -a T_ID=() T_PHASE=() T_AGENT=() T_BOARD=() T_EV=() T_SELF=() T_DECL=() T_RAW=() T_TOUCH=()
  local tid tphase tagent brief st ev self decl raw rawd touched branch tip
  while IFS=$'\t' read -r tid tphase tagent brief; do
    [ -n "$tid" ] || continue
    st="$(team_board_status "$tid")"; [ -n "$st" ] || st='-'
    touched=""; branch=""; tip=""
    # 注意：team_resolve_branch 解析不到时会 team_die（exit 1）—— `exit` 会直接终结它所在的那层
    # 子 shell，`|| true` 根本没有机会跑（set -e 下会连带杀掉调用者）。多包一层 `( … )` 把
    # 那个 exit 关在里层子 shell 里，本命令才能继续按「解析不到 → —」渲染。
    branch="$( ( team_resolve_branch "$tid" "" 2>/dev/null ) || true )"
    # P244：evidence 列要能说出「已按 squash 合并 / 内容部分一致 / 未合并」，判据与 blocker ② 同源 ——
    # 分支先解析、再渲染 evidence（两处各写一份就会分家）。
    ev="$(team_task_evidence_line "$tid" "$branch")"
    self=""
    [ "$tphase" = "verify" ] && self="$(team_self_verify_mark "$tagent" "$authors")"
    decl="$(team_task_delta_targets "$brief" "$id" 2>/dev/null || true)"
    raw="$(team_brief_field_raw "$brief" deltas | tr '\n' ';')"
    case "$raw" in
      "")  rawd='（没有 deltas: 行 → 全量）' ;;
      -)   rawd='-' ;;
      *)   rawd="$raw" ;;
    esac
    if [ -n "$branch" ]; then
      tip="$(git -C "$TEAM_MAIN_ROOT" rev-parse --verify --quiet "$branch^{commit}" 2>/dev/null || true)"
      if [ -n "$tip" ]; then
        # P244：三点（merge-base → 分支）=「这个任务自己改过哪些 delta 文件」；两点在 squash 合并后
        # 几乎恒空（内容被合并带走了），会把 touched by 变成一句谎。
        # -z：路径名里的非 ASCII/引号/反斜杠默认会被 C 转义加引号打印（与判据同一个坑），
        # 这里只要不转义的原样路径（合并成换行分隔，交给下面的逐行消费者）。
        touched="$(git -C "$TEAM_MAIN_ROOT" diff --name-only -z "$TEAM_PROTECTED_BRANCH...$branch" \
          -- "$TEAM_SPEC_DIR/changes/$id/specs" 2>/dev/null | tr '\0' '\n' || true)"
      fi
    fi
    T_ID+=("$tid"); T_PHASE+=("$tphase"); T_AGENT+=("$tagent"); T_BOARD+=("$st")
    T_EV+=("$ev"); T_SELF+=("$self"); T_DECL+=("$decl"); T_RAW+=("$rawd"); T_TOUCH+=("$touched")
  done <<< "$rows"

  local blockers rc=0 ready=0
  blockers="$(team_change_readiness "$id")" || rc=$?
  [ "$rc" -eq 0 ] && ready=1

  if [ "$json" = "1" ]; then
    local i j x tj="" dj="" bj="" tch arg fbase
    local -a darr tarr barr
    for i in "${!T_ID[@]}"; do
      tch="$(printf '%s\n' "${T_TOUCH[$i]}" | team_json_array)"
      tj="${tj}${tj:+,}{\"id\":$(team_json_str "${T_ID[$i]}"),\"phase\":$(team_json_str "${T_PHASE[$i]}"),\"agent\":$(team_json_str "${T_AGENT[$i]}"),\"board\":$(team_json_str "${T_BOARD[$i]}"),\"evidence\":$(team_json_str "${T_EV[$i]}"),\"self_verify\":$(team_json_str "${T_SELF[$i]}"),\"touched\":$tch}"
    done
    while IFS= read -r arg; do
      [ -n "$arg" ] || continue
      darr=(); tarr=(); fbase="${arg#"$TEAM_SPEC_DIR/changes/$id/specs/"}"
      for j in "${!T_ID[@]}"; do
        if printf '%s\n' "${T_DECL[$j]}" | grep -qxF -- "$arg"; then darr+=("${T_ID[$j]}"); fi
        if printf '%s\n' "${T_TOUCH[$j]}" | grep -qxF -- "$arg"; then tarr+=("${T_ID[$j]}"); fi
      done
      dj="${dj}${dj:+,}{\"file\":$(team_json_str "$fbase")"
      dj="$dj,\"declared_by\":$(printf '%s\n' "${darr[@]:-}" | team_json_array)"
      dj="$dj,\"touched_by\":$(printf '%s\n' "${tarr[@]:-}" | team_json_array)}"
    done <<< "$(team_change_delta_files "$id")"
    while IFS= read -r arg; do [ -n "$arg" ] && barr+=("$arg"); done <<< "$blockers"
    printf '{"id":%s,"ready":%s,"tasks":[%s],"deltas":[%s],"blockers":%s}\n' \
      "$(team_json_str "$id")" "$([ "$ready" = 1 ] && echo true || echo false)" "$tj" "$dj" "$(printf '%s\n' "${barr[@]:-}" | team_json_array)"
    [ "$ready" = 1 ] && return 0 || return 1
  fi

  printf 'change %s · %s\n' "$id" "$([ "$ready" = 1 ] && printf 'ready' || printf 'not ready')"
  printf '  tasks\n'
  if [ "${#T_ID[@]}" -eq 0 ]; then
    team_dim '    （没有任务指向它）'
  else
    local i pad
    for i in "${!T_ID[@]}"; do
      pad="${T_SELF[$i]:+  ${T_SELF[$i]}}"
      printf '    %-7s %-8s %-9s %-7s %s%s\n' "${T_ID[$i]}" "${T_PHASE[$i]}" "${T_AGENT[$i]}" "${T_BOARD[$i]}" "${T_EV[$i]}" "$pad"
    done
  fi
  printf '  delta files (%s/changes/%s/specs/)\n' "$TEAM_SPEC_DIR" "$id"
  local files; files="$(team_change_delta_files "$id")"
  if [ -z "$files" ]; then
    team_dim '    （没有 specs/*/spec.md）'
  else
    local f dby tby i2
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      dby=""; tby=""
      for i2 in "${!T_ID[@]}"; do
        if printf '%s\n' "${T_DECL[$i2]}" | grep -qxF -- "$f"; then
          dby="${dby:+$dby、}${T_ID[$i2]}"
          [ "${T_RAW[$i2]}" = '（没有 deltas: 行 → 全量）' ] && dby="$dby（读作全量）"
        fi
        if printf '%s\n' "${T_TOUCH[$i2]}" | grep -qxF -- "$f"; then tby="${tby:+$tby、}${T_ID[$i2]}"; fi
      done
      printf '    %s  declared by %s · touched by %s\n' \
        "${f#"$TEAM_SPEC_DIR/changes/$id/specs/"}" "${dby:-—}" "${tby:-—}"
    done <<< "$files"
  fi
  printf '  blockers\n'
  if [ -z "$blockers" ]; then
    team_dim '    （无：全部任务已结束）'
  else
    printf '%s\n' "$blockers" | sed 's/^/    /'
  fi
  [ "$ready" = 1 ] && return 0 || return 1
}

# ---------------------------------------------------------------- 状态面板（pulse 窗口跑的就是它）
# 真正的渲染在 scripts/panel/panel.js（Ink bundle；纯文本模式 = --print）。这里保留函数名，
# 因为它是面板的文本入口：spawn/诊断不需要知道 bundle 的位置。
team_panel() { team_panel_text "$@"; }

# ---------------------------------------------------------------- P53 / P144 / P309：磁盘余量（doctor 行）
# 临时根是**解析出的**那个根（`team_tmp_root`：TMPDIR → TEAM_TMP_ROOT → 磁盘默认 `/var/tmp/teamsmith-<ns>`），
# 不是这里再算一遍的默认值（P309）。它今天不再默认落内存盘；但工作树与它共盘时仍会报出与代码无关的
# 假红（2026-09-22 的 ENOSPC 现场）。
# P144 把这一行从「只报临时根」扩成「每个被判的文件系统一行」：临时根 + 工作树根（同一个文件系统
# 只印一行），读的是派单腿的**同一个** team_disk_stats、**同一对**阈值 —— 于是 doctor 警告 ⟺
# 下一次派单会被拒绝（design D1）。与 inotify 余量行同型：全局资源、只读、只警告、给操作者的修法，
# **绝不删除任何东西**、也不读临时根里面的任何文件（面板 health 路径上，只允许两次 df/路径）。
# 制表符分隔 <ok|warn>\t<行名>\t<人话>。默认底线 TEAM_TMP_MIN_FREE_MB=1024 /
# TEAM_TMP_MIN_FREE_INODES=100000（非数字回退默认，同 TEAM_INOTIFY_MIN_FREE 的口径）；
# 路径或数字读不到 → warn，绝不报 ok；inode 表不适用 → 说出来，不印数字也不因此判红。
team_tmp_human_kb() { team_disk_human_kb "$@"; }   # P53 的名字保留（外部/文档引用），口径只有一份

team_disk_remedy_rows() { # <path>：清理命令一行一条，不混进状态行或说明文字
  local p="$1" cmd
  [ "$(team_disk_label "$p")" = "临时根" ] || return 0
  while IFS= read -r cmd; do
    [ -n "$cmd" ] && printf 'remedy\t%s\n' "$cmd"
  done < <(team_disk_remedy "$p")
}

team_disk_headroom_lines() { # [path...] → 每个被判文件系统一行 "ok|warn\t<行名>\t<人话>"
  local min_mb="${TEAM_TMP_MIN_FREE_MB:-1024}" min_ino="${TEAM_TMP_MIN_FREE_INODES:-100000}"
  case "$min_mb" in ''|*[!0-9]*) min_mb=1024 ;; esac
  case "$min_ino" in ''|*[!0-9]*) min_ino=100000 ;; esac
  local -a paths=("$@")
  [ "${#paths[@]}" -gt 0 ] || paths=("$(team_tmp_root 2>/dev/null || true)" "${TEAM_MAIN_ROOT:-$PWD}/${TEAM_WORKTREES_DIR:-.worktrees}")
  local p t a it iff id seen=" " label crossed ino_note measure note srcnote
  for p in "${paths[@]}"; do
    [ -n "$p" ] || continue
    # P309：未创建的默认根按最近的存在祖先判（不创建、不编数字）；显式根不可用时如实报
    measure="$(team_tmp_root_stat_path "$p" 2>/dev/null || printf '%s' "$p")"
    note="$(team_tmp_root_ancestor_note "$p")"
    team__disk_stats "$measure"; t="$_D_T"; a="$_D_A"; it="$_D_IT"; iff="$_D_IFF"; id="$_D_ID"
    if [ -n "$id" ]; then                          # 同一个文件系统只印一行
      case "$seen" in *" $id "*) continue ;; esac
      seen="$seen$id "
    fi
    label="$(team_disk_label "$p")余量"
    srcnote=""
    if [ "$label" = "临时根余量" ]; then
      srcnote=" · $(team_tmp_root_note)"
      # P314 / V59：doctor 是只读面 —— 根还不存在时，这一行是操作者唯一的提示，所以**每个来源**都要
      # 说清「谁负责建它」（clause 由 team_tmp_root_creation_note 一处给出：默认腿 = 运行时按需建；
      # config/tmpdir 腿 = 任何命令都不代建，给可复制的 mkdir）。按 source 挡住 = 配置来的根只剩
      # 「还没有」，读者会以为它会自己出现 —— 这条子句不再有条件。
      srcnote="$srcnote · $(team_tmp_root_creation_note "$p")"
      srcnote="${srcnote% · }"   # 根已存在时助手返回空串，别留下悬空的「 · 」
    fi
    if [ -z "$a" ]; then
      if [ "$label" = "临时根余量" ]; then
        printf 'warn\t%s\t%s%s 的余量读不出来（df 失败、缺列或路径不可访问）—— 绝不当作充足；修法：%s\n' \
          "$label" "$p" "$note" "$srcnote"
        team_disk_remedy_rows "$p"
      else
        printf 'warn\t%s\t%s%s 的余量读不出来（df 失败、缺列或路径不可访问）—— 绝不当作充足；修法：%s%s\n' \
          "$label" "$p" "$note" "$(team_disk_remedy "$p")" "$srcnote"
      fi
      continue
    fi
    crossed=""
    if [ "$min_mb" -gt 0 ] && [ "$a" -lt "$((min_mb * 1024))" ]; then
      crossed="可用 $(team_disk_human_kb "$a") / 总 $(team_disk_human_kb "$t") 低于底线 ${min_mb}MB"
    fi
    if [ -n "$it" ] && [ -n "$iff" ] && [ "$min_ino" -gt 0 ] && [ "$iff" -lt "$min_ino" ]; then
      crossed="${crossed:+$crossed、}inode 可用 ${iff} / 总 ${it} 低于底线 ${min_ino}"
    fi
    if [ -n "$crossed" ]; then
      if [ "$label" = "临时根余量" ]; then
        printf 'warn\t%s\t%s%s：%s —— 现在派单会被拒绝；修法：%s\n' \
          "$label" "$p" "$note" "$crossed" "$srcnote"
        team_disk_remedy_rows "$p"
      else
        printf 'warn\t%s\t%s%s：%s —— 现在派单会被拒绝；修法：%s%s\n' \
          "$label" "$p" "$note" "$crossed" "$(team_disk_remedy "$p")" "$srcnote"
      fi
      continue
    fi
    if [ -z "$it" ]; then ino_note="inode 不适用（这个文件系统不报 inode 表）"
    elif [ -z "$iff" ]; then ino_note="inode 读数读不出来"
    else ino_note="inode 可用 ${iff} / 总 ${it}"; fi
    printf 'ok\t%s\t%s%s：可用 %s / 总 %s · %s%s\n' \
      "$label" "$p" "$note" "$(team_disk_human_kb "$a")" "$(team_disk_human_kb "$t")" "$ino_note" "$srcnote"
  done
}

# 锁文件系统的一条**只警告**行（P309 · D6）：门禁锁的发布路径仍是冻结的那一条（P287 的跨版本串行），
# 它可能落在没有别的行覆盖的文件系统上。`/tmp` 满会挡住取锁（锁守卫会响亮地停），但它**不拒绝派单**，
# 所以这条行永远是 warn，且只在没有别的行已经覆盖那个文件系统时出现。
team_disk_lock_row() { # → 0 或一行 "warn\t<行名>\t<人话>"
  local lock p id t a it iff label
  if declare -F gate_lock_default_path >/dev/null 2>&1; then lock="$(gate_lock_default_path)"
  else lock="${TEAM_SMOKE_LOCK:-/tmp/teamsmith-smoke.lock}"; fi
  [ -n "$lock" ] || return 0
  local -a judged=("$(team_tmp_root 2>/dev/null || true)" "${TEAM_MAIN_ROOT:-$PWD}/${TEAM_WORKTREES_DIR:-.worktrees}")
  team__disk_stats "$lock"; id="$_D_ID"; t="$_D_T"; a="$_D_A"; it="$_D_IT"; iff="$_D_IFF"
  [ -n "$id" ] || return 0                    # 读不到 → 不判、也不编一行
  for p in "${judged[@]}"; do
    [ -n "$p" ] || continue
    team__disk_stats "$(team_tmp_root_stat_path "$p" 2>/dev/null || printf '%s' "$p")"
    [ "$_D_ID" = "$id" ] && return 0         # 已被别的行覆盖
  done
  label="锁文件系统"
  printf 'warn\t%s\t%s 所在的文件系统：可用 %s / 总 %s · %s —— 它不拒绝派单，但满了会让门禁取不到锁；修法：%s\n' \
    "$label" "$lock" "$(team_disk_human_kb "${a:-0}")" "$(team_disk_human_kb "${t:-0}")" \
    "$( [ -z "$it" ] && printf 'inode 不适用' || printf 'inode 可用 %s' "${iff:-?}")" \
    "腾空这个文件系统：$(dirname "$lock")"
}

# doctor 的这几行：调用方是 team_cmd_doctor，借它的 check/pass/warn（同一 shell 里可见）。
team_disk_doctor_rows() {
  local line st label text
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    IFS=$'\t' read -r st label text <<<"$line"
    if [ "$st" = "remedy" ]; then
      printf '  %s\n' "$label"
      continue
    fi
    check "$label"
    if [ "$st" = "ok" ]; then pass "$text"; else warn "$text"; fi
  done < <(team_disk_headroom_lines; team_disk_lock_row)
}

# ================================================================ P55 · 席位四态（死 pane 是座位状况）
# 本段只加在文件末尾（P53 在同文件并行，约定谁都不动中段）：唯一读取器 team_seat_condition 给出
# running / exited / dead / absent 四态；roster 整函数覆盖（行与图例的形状变了），
# status / digest / doctor 用「改名保存 + 同名包装」在原输出之后追加各自的死 pane 行，
# 原实现（本文件中段、cmd-project.sh）一个字节不动。重复 source 幂等（哨兵跳过二次包装）。
# 判据与证据：openspec/changes/agent-pane-survivability/design.md 的 D3/D7。纪律：
#   · 这些面全是只读 —— 不写 .pi/team/state/ 里任何文件（内容与时间戳都不许动）；
#   · 死 pane 绝不以「活座位」身份出现（running 仍要 M6.5/M37 的 pane 进程树证明，铁证优先）；
#   · 遗体窗口的存在本身不是异常：登记任务未结束才算（D7），close --keep-window 留下的不吭声。

team_p55_wrap() { # <原名> <保存名>：把 <原名> 的当前定义复制成 <保存名>（之后同名重定义 = 包装原实现）
  declare -f "$1" >/dev/null 2>&1 || return 0
  eval "$2() $(declare -f "$1" | tail -n +2)"
}

# 唯一席位读取器：一行 `running` | `exited` | `dead <证据>` | `absent`。顺序即语义：
# 窗口不在 → absent；pane 已死（pane_dead=1，tmux census 铁证）→ dead（带退出证据）；
# 都不是再按 M6.5/M37 的证明规则判 running；剩下才是 exited（窗口与 pane 活着、里面没有 agent）。
team_seat_condition() { # <agent> [--identity] → existing state; optional live proof on a second line
  local a="${1:-}" w f dead status signal dtime proof
  [ -n "$a" ] || { printf 'absent\n'; return 0; }
  w="$(team_state_get "$a" window "$a")"
  team_tmux_has_window "$TEAM_SESSION" "$w" || { printf 'absent\n'; return 0; }
  f="$(team_pane_dead_fields "$TEAM_SESSION:$w" 2>/dev/null || true)"
  dead="${f%%|*}"
  if [ "$dead" = "1" ]; then
    IFS='|' read -r dead status signal dtime <<< "$f"
    printf 'dead %s\n' "$(team_pane_evidence_text "${status:-}" "${signal:-}")"
    return 0
  fi
  if [ "${2:-}" = --identity ]; then
    if proof="$(team_agent_alive_in_pane "$TEAM_SESSION:$w" --identity)"; then
      printf 'running\n%s\n' "$proof"; return 0
    fi
  elif team_agent_alive_in_pane "$TEAM_SESSION:$w"; then
    printf 'running\n'; return 0
  fi
  printf 'exited\n'
}

team_seat_condition_text() { # <condition行> → 人读文本
  local c="${1:-}" ev
  case "$c" in
    running) printf '在跑（M6.5/M37 证明成立）\n' ;;
    exited)  printf '已退出（窗口与 pane 活着，里面没有 agent → team resume 可续）\n' ;;
    dead*)
      ev="${c#dead}"; ev="${ev# }"
      printf 'pane 已死（%s；窗口是遗体：最后画面与退出证据还在，投递已换道收件箱）\n' "${ev:-证据未知}" ;;
    absent)  printf '无窗口\n' ;;
    *)       printf '%s\n' "$c" ;;
  esac
}

# roster 覆盖（P55）：四态分行、遗体行带退出证据、图例说全四态。列结构与其余列不变。
team_cmd_roster() {
  team_require_docs
  printf '%-10s %-12s %-26s %4s %8s %7s  %-34s %-16s %s\n' AGENT 状态 分支 脏 领先 未push 模型 会话 任务
  printf '%-10s %-12s %-26s %4s %8s %7s  %-34s %-16s %s\n' ----- ------ -------------------------- ---- ------ ------- ---------------------------------- ---------------- ----
  local a w wt cols branch dirty ahead upahead task state cli model msrc mtok mwin mbytes mfile size cond
  cli="$(team_agent_cli_name)"
  for a in $(team_agents); do
    wt="$(team_agent_worktree "$a")"
    cond="$(team_seat_condition "$a")"
    case "$cond" in
      running) state="● $cli 在跑" ;;
      exited)  state="○ $cli 已退出" ;;
      dead*)   state="▲ 已死${cond#dead}" ;;   # cond="dead signal=9" → "▲ 已死 signal=9"（证据在行内）
      *)       state="· 无窗口" ;;
    esac
    cols="$(team_git_cols "$wt")"
    IFS=$'\t' read -r branch dirty ahead upahead <<< "$cols"
    # M4.3 D：内容已在保护分支里的分支不再计「领先 N」（squash 合并的形状）
    if [ "${ahead:-0}" -gt 0 ] 2>/dev/null && team_branch_squash_merged "$wt"; then ahead="已合并"; fi
    # M4.3 A：会话大小 vs 模型窗口（只 stat 字节数，不读内容）
    IFS=$'\t' read -r model mtok mwin mbytes mfile <<< "$(team_agent_session_cols "$a")"
    size="$(team_session_size_text "$mtok" "$mwin")"
    # M14：模型列带来源标注 —— 名册旧记录不再冒充当前配置（历史记录 = 配置在它之后改了）
    msrc="$(team_agent_model_src "$a")"
    # M16：任务列不再只印代号 —— 名字跟在代号后面（查不到名字时原样只印代号）
    task="$(team_task_label "$(team_state_get "$a" task -)")"
    printf '%-10s %-12s %-26s %4s %8s %7s  %-34s %-16s %s\n' "$a" "$state" "$branch" "$dirty" "$ahead" "$upahead" "$model·$msrc" "$size" "$task"
  done
  printf '\n● %s 在跑 ｜ ○ 窗口在但 %s 已退出（team resume 可续）｜ ▲ pane 已死（窗口是遗体：画面与退出证据还在；team status <ID> 看现场，复用会先抓现场再替换）｜ · 无窗口\n' "$cli" "$cli"
  printf '  脏=未提交 ｜ 领先=相对 %s（已合并=squash 后的内容已在 %s 里）｜ 未push=相对 @{upstream}（- = 没有 upstream，无法判定）\n' "$TEAM_PROTECTED_BRANCH" "$TEAM_PROTECTED_BRANCH"
  printf '  会话=估算 tok/模型窗口（JSONL 字节÷4，粗糙；窗口 ? = 解析不到 → 派单用保守阈值 %s）⚠=已超窗口\n' "${TEAM_SESSION_WARN_TOKENS:-200000}"
  printf '  模型·来源：配置=当前配置解析（或无记录，取配置）｜显式=上次 --model 指定｜历史记录=名册旧记录，配置已改 → 下次派单用新配置\n'
  [ -n "$TEAM_SESSION" ] && team_dim "session: $TEAM_SESSION（attach: tmux attach -t $TEAM_SESSION）"
  return 0
}

# P75：第三个来源的**读取器侧尾空行裁剪**。P65 的 F1：tmux capture 的末尾是 pane 下半屏的成片
# 空行，按字面取「最后 N 行」只剩空行 —— TEAM_AGENT_SCENE_LINES=3 时一个有内容的文件被读成
# 「没有画面内容」。这里裁掉末尾空行（中间的保留）、再取最后 N 行；行数不足 N 就给现有的全部；
# 文件里没有非空行 → 空输出（调用方给明确措辞）。第一/第二层来源的语义不碰。
team_status_tail_scene() { # <文件> <N> → 最后 N 行（去尾空行）；N=0 → 空输出（绝不让 tail -n 0 中止命令）
  local f="${1:-}" n="${2:-40}"
  [ -f "$f" ] || return 0
  case "$n" in ''|*[!0-9]*) n=40 ;; esac
  # P94：`tail -n 0` 立刻退出、什么都不读 → awk 写端吃 SIGPIPE → 调用链的 pipefail 把 rc=141 变成
  # **命令中止**（P88 的 F1）。这里是读取器自己的护栏：0 行就是**没有输出**，不是「读一个空管道」。
  if [ "$n" -eq 0 ]; then return 0; fi
  awk '{ if (NF) last = NR; line[NR] = $0 } END { for (i = 1; i <= last; i++) print line[i] }' "$f" \
    | tail -n "$n"
}

# status <ID> 的席位段：该任务登记席位的状况 + 退出证据 + 最近现场。三个来源按序：
# 活的死 pane（带 scrollback 现读）→ state/dispatch-<agent>-pane-dead.txt（复用留证）
# → state/dispatch-<agent>-tail.txt（harness 在 agent 退出时自抓）。都没有就只印状况、不印现场块。
# P94：TEAM_AGENT_SCENE_LINES=0 的语义 = 按配置不打印现场块。判定与显式措辞同源：
# 返回 0 = 措辞已打印、调用方应**在选来源之前**返回（三个来源一个都不读）。旧实现把 0
# 直接交给 `tail -n 0`：tail 立刻退出、awk 写端吃 SIGPIPE，CLI 的 `set -o pipefail` 把
# rc=141 带出来，status 整体中止、席位段的现场块压根不出现（P88 的 F1）。
team_seat_scene_zero_note() { # <N> → 0=已按配置打印「不打印画面」并应跳过现场块 | 1=不是 0，照常读来源
  case "${1:-}" in ''|*[!0-9]*) return 1 ;; esac
  [ "$1" -eq 0 ] || return 1
  printf '  现场：（按 TEAM_AGENT_SCENE_LINES=0：不打印画面）\n'
  return 0
}

team_seat_scene_print() { # <agent>
  local a="${1:-}" w n scene src mtime f dead status signal dtime line_note="" empty_note=""
  n="$(team_agent_scene_lines)"
  # P94：0 = 按配置不打印现场块（不是「取最后 0 行」）。守卫必须在选来源之前返回 —— 三个来源
  # （活遗体 capture / pane-dead 留证 / tail 文件）的读取管道末尾都有那个 `tail -n 0`。
  if team_seat_scene_zero_note "$n"; then return 0; fi
  w="$(team_state_get "$a" window "$a")"
  if team_agent_pane_dead "$a"; then
    src="活遗体 pane（tmux capture-pane -p -S -，含 scrollback）"
    f="$(team_pane_dead_fields "$TEAM_SESSION:$w" 2>/dev/null || true)"
    IFS='|' read -r dead status signal dtime <<< "${f:- }"
    mtime="$(team_pane_dead_time_text "${dtime:-}")"
    scene="$(team_agent_corpse_scene "$TEAM_SESSION:$w")"
  elif [ -f "$(team_agent_pane_dead_file "$a")" ]; then
    f="$(team_agent_pane_dead_file "$a")"
    src="$f（dispatch 替换遗体前抓的现场）"
    mtime="$(sed -n 's/^dead_time: //p' "$f" | head -1)"
    [ -n "$mtime" ] || mtime="$(sed -n 's/^captured: //p' "$f" | head -1)"
    scene="$(sed -n '/^--- scene ---/,$p' "$f" | tail -n +2 | tail -n "$n")"
  elif [ -f "$TEAM_STATE_DIR/dispatch-$a-tail.txt" ]; then
    f="$TEAM_STATE_DIR/dispatch-$a-tail.txt"
    src="$f（agent 退出时 harness 自抓的尾屏）"
    mtime="$(date -d "@$(stat -c %Y "$f" 2>/dev/null || echo 0)" '+%Y-%m-%d %H:%M:%S %Z' 2>/dev/null || echo '?')"
    # 声明要说清这一层和别层的差别：它读的是「最后 N 行（去尾空行）」，不是字面末 N 行
    line_note="（去尾空行）"
    scene="$(team_status_tail_scene "$f" "$n")"
    # 空的两个形状分开说：文件里有非空行但取窗为空（旧读取器的症状；读时被改写也走这里）
    # vs 文件本身没有非空行（后者绝不静默印空块，明说没有可读内容）。
    if grep -q '[^[:space:]]' "$f" 2>/dev/null; then
      empty_note="来源在但没有画面内容"
    else
      empty_note="来源里没有可读内容——没有非空行"
    fi
  else
    return 0
  fi
  if [ -z "$scene" ]; then
    printf '  现场：（%s）来源=%s\n' "${empty_note:-来源在但没有画面内容}" "$src"
    return 0
  fi
  printf '  现场（来源：%s · 记录时间：%s · 最后 %s 行%s）：\n' "$src" "${mtime:-?}" "$n" "$line_note"
  printf '%s\n' "$scene" | sed 's/^/    | /'
}

team_status_seat_section() { # <ID>：找到登记了这个任务的席位才印；没有席位记录就一行不加
  local id="${1:-}" a cond
  [ -n "$id" ] || return 0
  for a in $(team_agents); do
    [ "$(team_state_get "$a" task '')" = "$id" ] || continue
    cond="$(team_seat_condition "$a")"
    printf '  座位 %s：%s\n' "$a" "$(team_seat_condition_text "$cond")"
    team_seat_scene_print "$a"
    # agent-death-reason：异常死亡时加一行死因（分类 + 来源 + 原始证据行）；干净退出/在跑/已收尾不印
    team_seat_death_text "$a"
    return 0
  done
  return 0
}

if [ -z "${TEAM_P55_STATUS_WRAP:-}" ]; then
  TEAM_P55_STATUS_WRAP=1
  team_p55_wrap team_cmd_status team_cmd_status__p55_core
  team_cmd_status() {
    local rc=0
    team_cmd_status__p55_core "$@" || rc=$?
    if [ "$rc" = "0" ]; then
      case "${1:-}" in ''|-*) ;; *) team_status_seat_section "$1" ;; esac
    fi
    return "$rc"
  }
fi

# digest 的死 pane 席位段（P79 起段号 [7]）：任何遗体窗口都点名（静默 = 假阴性的藏身处）；登记任务未结束的标「!」
#（异常，D7），已收尾的（close --keep-window 清过任务记录）标「·」（刻意保留，不算异常、不计 stopped）。
# 段号：P55 原本用 [6]，与 P45/B2 后合并的 [6] change 归组 撞号（P69 的 F1）——按 P69 裁定
# 「保留 B2 的 [6]、P55 顺延」，这里是 [7]；断言在 tests/smoke.sh §41（P79：段号逐行唯一）。
team_digest_dead_pane_section() {
  local a cond task ev any=0
  for a in $(team_agents); do
    cond="$(team_seat_condition "$a")"
    case "$cond" in dead*) ;; *) continue ;; esac
    if [ "$any" = "0" ]; then printf '\n%s\n' "[7] 死 pane 席位（窗口是遗体：现场可读；死 pane 不是投递目标，消息已换道收件箱）"; fi
    any=1
    task="$(team_state_get "$a" task '')"
    ev="${cond#dead}"; ev="${ev# }"
    if [ -n "$task" ]; then
      printf '  ! %s pane 已死（%s）· 登记任务 %s 未结束 → 现场：%s status %s ｜ 恢复：%s resume --agent %s\n' \
        "$a" "${ev:-证据未知}" "$(team_task_label "$task")" "$TEAM_CLI" "$task" "$TEAM_CLI" "$a"
    else
      printf '  · %s pane 已死（%s）· 无登记任务（刻意保留的窗口；不算异常）\n' "$a" "${ev:-证据未知}"
    fi
  done
  return 0
}

if [ -z "${TEAM_P55_DIGEST_WRAP:-}" ]; then
  TEAM_P55_DIGEST_WRAP=1
  team_p55_wrap team_cmd_digest team_cmd_digest__p55_core
  team_cmd_digest() {
    local rc=0
    team_cmd_digest__p55_core "$@" || rc=$?
    team_digest_dead_pane_section
    return "$rc"
  }
fi

# doctor 的死 pane 告警：每个「登记任务未结束 + pane 已死」的席位一条，带退出证据与现场入口
# （team status <ID>）；没有就一行不印；退出码由原实现决定，这条检查不碰它。
team_doctor_dead_pane_warn() {
  local a cond task ev
  for a in $(team_agents); do
    cond="$(team_seat_condition "$a")"
    case "$cond" in dead*) ;; *) continue ;; esac
    task="$(team_state_get "$a" task '')"
    [ -n "$task" ] || continue
    ev="${cond#dead}"; ev="${ev# }"
    printf '  %-24s %s!%s %s\n' "死 pane 席位 $a" "$C_YEL" "$C_RESET" \
      "pane 已死（${ev:-证据未知}），登记任务 $(team_task_label "$task") 未结束 → 现场：$TEAM_CLI status $task"
  done
  return 0
}

if [ -z "${TEAM_P55_DOCTOR_WRAP:-}" ]; then
  TEAM_P55_DOCTOR_WRAP=1
  team_p55_wrap team_cmd_doctor team_cmd_doctor__p55_core
  team_cmd_doctor() {
    local rc=0
    team_cmd_doctor__p55_core "$@" || rc=$?
    team_doctor_dead_pane_warn
    return "$rc"
  }
fi
