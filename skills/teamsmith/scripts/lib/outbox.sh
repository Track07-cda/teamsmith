#!/usr/bin/env bash
# teamsmith · 投递守卫 + 延后队列（delivery-guard）
#
# 为什么要这一层（D20，E3 §1.1(e) 实测复现）：自动化消息用 `send-keys -l` + `Enter` 打字，
# 若人正在输入框里写草稿，草稿会被粘在消息前面、一起被 Enter 送出去 —— 人写的半句话离开输入框，
# agent 回答了一条没人写过的消息。本文件是**粘贴路径**的唯一实现（M30 起：pi 通道不走它）：
#
#   1. 守卫（guard）：从光标行锚定输入框的上下边框，读光标所在行及其上方的内容行；
#      有内容 = BUSY → 一个键都不发，消息进 state/outbox/ 排队。
#   2. 队列（outbox）：一条消息 = 一个不可变文件（tmp+rename），头 + `---` + 原文；FIFO 按文件名。
#   3. 排水（drain）：粘贴路径只有一个打字入口；先 claim 再打字（两个并发排水只投一次），
#      Enter 之后用 pane 指纹确认；确认不了就进 held/，绝不重复粘贴。
#   4. pi 通道（M30）：目标 pi 会话装了 inbox-watch 扩展（活的 `state/inbox-watch/<key>.reg`）时，
#      投递 = 写 durable 收件箱 + 往 `state/inbox-watch/<key>.wake` 追加一行指针；会话里的扩展读到
#      就 `sendMessage(triggerTurn)` 唤醒 —— **一个键都不碰**。五次 draft-race 事故（D20/M17/M24/…）
#      的结论：框检测判不准「人的草稿 vs 我们刚贴进去的 payload」，所以 pi 通道换道而不是继续修。
#      粘贴路径（守卫 + 收回）保留给非 pi target、没有可用 watcher 的默认 `say` 直投尝试，以及人的显式
#      逃生门（`outbox flush --now` / `draft send --now`）。
#
# 已知的诚实边界（写进 references/troubleshooting.md §3，不许静默）：
#   - 只有空白的草稿会被判成 EMPTY（光标相对检测法的实测盲区）；
#   - 找不到输入框形状（非 Pi TUI）= UNKNOWN → 按今天的行为投递 + 一行警告，绝不永久滞留；
#   - 「检查 → 打字」不是原子的：打字前会**再检查一次**，打完还会核对输入框里是否只多出我们这段；
#     残余窗口是「一次命令」，不是循环重发。
#
# 约定：函数名以 team_ 开头；不依赖 jq / python / node；mawk 下框线必须用字节正则（见 E3 §1.7）。

# ---------------------------------------------------------------- 时间 / 小工具
team_epoch_ms() {
  local ms
  ms="$(date +%s%3N 2>/dev/null || true)"
  case "$ms" in ''|*[!0-9]*) ms="$(( $(date +%s) * 1000 ))" ;; esac
  printf '%s\n' "$ms"
}

team_epoch_sec() { date +%s; }

# 文件名第一段是 enqueue 时刻的 epoch-ms（队列的年龄从文件名算，不解析时间字符串）
team_entry_created_ms() { # <entry 路径>
  local b; b="$(basename "$1")"
  case "${b%%-*}" in ''|*[!0-9]*) printf '0\n' ;; *) printf '%s\n' "${b%%-*}" ;; esac
}

team_entry_age_sec() { # <entry 路径> → 秒（负数按 0）
  local ms now age
  ms="$(team_entry_created_ms "$1")"; now="$(team_epoch_ms)"
  age=$(( (now - ms) / 1000 ))
  [ "$age" -lt 0 ] && age=0
  printf '%s\n' "$age"
}

team_defer_ttl() { # TEAM_DEFER_TTL（默认 300s）
  local t="${TEAM_DEFER_TTL:-300}"
  case "$t" in ''|*[!0-9]*) t=300 ;; esac
  printf '%s\n' "$t"
}

team_outbox_max() { # TEAM_OUTBOX_MAX（默认 200）
  local n="${TEAM_OUTBOX_MAX:-200}"
  case "$n" in ''|*[!0-9]*) n=200 ;; esac
  printf '%s\n' "$n"
}

team_dedup_sec() { # TEAM_NOTIFY_DEDUP_SEC（默认 20s）
  local n="${TEAM_NOTIFY_DEDUP_SEC:-20}"
  case "$n" in ''|*[!0-9]*) n=20 ;; esac
  printf '%s\n' "$n"
}

# ---------------------------------------------------------------- 守卫：输入框几何
# 光标锚定（E3 §1.2/§1.5）：Pi 的输入框不在 pane 底部，光标永远落在内容行上，所以
# 从光标行向下找**最低的**合格完整横线（下边框；P80：不是最近的那条 —— 草稿自己画的
# 等宽框线要留在框内），再向上找**最高的**候选行（上边框 / 工作中的 spinner 行）。
# 输出每行 "OFFSET|TEXT|ROW"（TEXT 已去尾空白）；找不到边框输出 NONE。
# 陷阱（E3 §1.7）：mawk + UTF-8 下字面量框线正则永远不匹配，必须 LC_ALL=C + 字节形 \xe2\x94\x80；
# 而且必须先缓存所有行、在 END 里算行号（单遍算 bottom-offset 会得到负数）。
# M45：先标出 pi 的更新横幅块（_team_box_banner_rows），几何扫描时整块跳过 —— 见下面那段注释。
_team_box_banner_rows() { # <cy>：标记更新横幅块的行（stdout：行号，空格分隔；无则空）
  LC_ALL=C awk -v cy="$1" '
    { L[NR]=$0 }
    END {
      # ── 为什么必须排除（M45 真实现场）──
      # pi 0.86.0 发布后，pi 的 TUI 在输入框**上方**画「Update Available / Package Updates Available」
      # 横幅：chat 区的 DynamicBorder 与输入框边框**同形等宽**（都是整行 ─ × pane 宽）。
      # _team_box_geometry 的「取最高」于是把横幅的上界当成输入框上边框 → 框被算大 → 空框里
      # 读到了横幅文字 + 框自己的上边框 → 判成 BUSY（RETRACT=failed / verdict=EMPTY 消失）。
      # 帧与现场：tests/frames/pi-0.85.1-update-banner.txt（真 pi 实拍）。
      #
      # ── 识别规则：只看**块界、两行配对头与紧贴闭界的尾行**，块内文字一律不看 ──
      # release note 是任意 markdown（不能按内容识别），所以块内的正文既不参与判定也不要求形状；
      # 注意它自己可能画出整行 ─（markdown 的 `---` 在 pane 宽 ≤ 80 时就是等宽横线）——
      # 所以闭界不能靠「下一个等宽 ─」猜，而是靠「紧贴它上面那行是这条横幅的固定尾行」。
      # 这样规则既窄（要同时命中：整行 ─ 的开界、紧随的两行配对头、尾行、等宽整行 ─ 的闭界）
      # 又可测（两个横幅形态都有真帧；草稿里出现这几行的组合概率可忽略）。
      #   版本横幅：`Update Available` / `New version <ver> is available. Run …` / 尾行 `Changelog: …`
      #   包横幅：`Package Updates Available` / `Package updates are available. Run …` /
      #          块内有 `Packages:` / 尾行 `- <包名>`
      n=0
      for (i=1;i<=NR;i++) {
        if (i >= cy) continue                            # 只在光标（框内）**上方**找 chrome
        if (L[i] !~ /^(\xe2\x94\x80)+$/) continue
        w=length(L[i])
        s1=L[i+1]; gsub(/^[ \t]+|[ \t]+$/, "", s1)
        s2=L[i+2]; gsub(/^[ \t]+|[ \t]+$/, "", s2)
        kind=""
        if (s1 == "Update Available" && s2 ~ /^New version [^ \t]+ is available\. Run /) kind="pi"
        else if (s1 == "Package Updates Available" && s2 ~ /^Package updates are available\. Run /) kind="pkg"
        if (kind == "") continue
        for (j=i+1;j<=NR && j-i<=24;j++) {          # 24 行窗口：真帧的两个横幅分别是 6/7 行
          if (L[j] !~ /^(\xe2\x94\x80)+$/ || length(L[j])!=w) continue
          p=L[j-1]; gsub(/^[ \t]+|[ \t]+$/, "", p)  # 紧贴闭界的那一行
          if (kind == "pi") { if (p !~ /^Changelog: /) continue }
          else {
            if (p !~ /^- /) continue
            haspkg=0
            for (k=i+1;k<j;k++) { s=L[k]; if (s ~ /^[ \t]*Packages:[ \t]*$/) { haspkg=1; break } }
            if (!haspkg) continue
          }
          for (k=i;k<=j;k++) BAN[k]=1
          i=j; break
        }
      }
      for (k=1;k<=NR;k++) if (BAN[k]) printf "%d ", k
    }'
}

# 下边框候选的**尝试顺序** = 候选**顺序**的唯一决策点（P80, design D3「一处实现」；准入条件
# （P86，`_team_box_top_border_max_row`）是另一项决策，同一种影子模式）。
# stdin：合格候选，每行 `<下边框候选行> <上边框行>`（按候选行号升序）；stdout：按尝试顺序排列的
# 同一批行；**第一行就是胜者**。默认 **最低优先**：下边框 = 光标下方**最低的**合格整行规则行 ——
# 上边框 HIGHEST（V9-A4/A5/A8/A10）的镜像。草稿自己画的等宽框线/spinner 行因此落在框**内**成为
# 内容 → BUSY；「最近优先」（旧行为）正好相反：草稿的框线被当成下边框，它下方（常常还有）的草稿
# 落在框外 → 脏框判空 → 粘连。红侧不靠产品开关：测试进程把这个函数影子成 `cat`（保持升序 =
# 旧的最近优先）即可**逐字**复现旧判定（与 M24_SHADOW_CHROME / M45_NO_STRIP 同一模式；
# 生产里没有开关 —— 有开关就等于发布两种行为，而规格钉的是这一种）。
_team_box_bottom_candidate_order() {
  LC_ALL=C awk '{ a[NR]=$0 } END { for (i=NR;i>=1;i--) print a[i] }'
}

# 下边框候选的**准入条件**（P86, design D1/D3）：候选配到的上边框必须**严格位于这一行之上** ——
# 定位出的框因此**总是包含光标行**。返回光标行的上一行（上边框允许的最大行号）。
# 为什么必须有（P84 的 F1，安全回归）：只把下边框从「最近」改成「最低」之后，配对可以**整个落在
# 光标下方**（混宽度帧里下方另有一对自成配对的规则行 → 新框 [5 7] 与光标框 [1 3] 不相交）→
# 框读空 → 就绪门放行 → payload 打进人的草稿。准入条件把这种候选**跳过**（继续在更近的候选里找；
# 全都不满足 → 既有的 unknown-shape 路径）。它不是新造行为：`_team_box_geometry` 只把它当 awk 的
# 数值上界用，配对规则（tier1 等宽 / tier2 spinner）、横幅排除、两遍回退全部照旧。
# 红侧同样不靠产品开关：测试进程把它影子成一个极大的行号（= 不设准入条件）即可逐字复现 P80
# （本 change 的 apply 版本）在 F1 帧上的 `idle-read=EMPTY`（M24_SHADOW_CHROME / P80 顺序影子同一模式）。
_team_box_top_border_max_row() { # <cy> → 上边框允许的最大行号（= 光标行上一行）
  local cy="${1:-}"
  printf '%s\n' "$(( cy - 1 ))"
}

# 旧域几何（无支持布局证据时）：stdin=capture 全文，$1=光标行（1-based）→ "top bottom"（找不到 → 空）。
# P147 起这是**后备域**：有 Pi 支持布局证据时先走 _team_box_layout_decision（见下）。
_team_box_geometry_legacy() { # <cy>
  local cy="${1:-}" raw ban pass useban res ordered pick maxrow
  raw="$(cat)"
  maxrow="$(_team_box_top_border_max_row "$cy")"
  ban="$(_team_box_banner_rows "$cy" <<< "$raw")"
  # 两遍：第一遍跳过横幅；若跳完**连一个框都找不出来**，说明那一堆标记把真框也吞了
  # （可构造的对抗形状：草稿自己就是“整行 ─ + 两行头 + 尾行 + 整行 ─”，而框的上边框被当成开界）
  # → 退回不跳的保守行为（框算大 → BUSY），绝不退成 NONE（NONE = 守卫失效 → 白打字进人的框）。
  for pass in 1 2; do
    if [ "$pass" -eq 1 ] && [ -n "$ban" ]; then useban=1; else useban=0; fi
    # 每个合格候选的「下边框候选 → 上边框」对，按候选行号升序（**顺序不在这里定**：
    # 胜者由 _team_box_bottom_candidate_order 决定 —— 顺序由它独家决定，准入由 P86 的上界定）。
    res="$(printf '%s\n' "$raw" | LC_ALL=C awk -v cy="$cy" -v ban="$ban" -v useban="$useban" -v maxrow="$maxrow" '
      { L[NR]=$0 }
      END {
        if (ban != "") { n=split(ban, X, " "); for (z=1;z<=n;z++) BAN[X[z]+0]=1 }
        # M45：横幅块（ban 里的行号）在几何里**整块跳过** —— 它们是 chat 区的 chrome，不是框的一部分。
        # 跳过而不是「最近优先」：V9-A4/A5/A8/A10 的保守方向（草稿自己画的等宽框线要留在框内 → BUSY）
        # 一个字都不改；横幅块被标出来之后，「取最高」自然落到真正的输入框上边框。
        #
        # 候选下边框：光标行**以下**、整行全是 ─ 的行。光标行自己不算：光标永远落在内容行上
        # （E3 §1.2），光标行若整行 ─，那是草稿自己画的等宽框线（V9-A10：把它当下边框会让上方正文
        # 落进提示行槽位被排除 → 脏框判空 → 粘连）。
        nb=0
        for (i=cy+1;i<=NR;i++) if (!(useban && BAN[i]) && L[i] ~ /^(\xe2\x94\x80)+$/) { nb++; B[nb]=i }
        for (k=1;k<=nb;k++) {
          cand=B[k]; w=length(L[cand])   # LC_ALL=C 下 ─ 定宽 3 字节：等字节 = 等宽
          # 上边框 = 下边框以上**最高的**候选（tier1：等宽整行 ─；tier2：spinner 形态）。
          # 取最高而不是最近（V9-A4/A5/A8/A10）：草稿自己画的等宽框线/spinner 形状行
          # 若在框内，「最近优先」会把它当成上边框、把它上方的正文排除在框外 → 脏框判空
          # → 粘连（D20 损害）。取最高者时这些行落在框**内**成为内容 → BUSY（保守方向）。
          # 代价：对话区若真有等宽整行 ─，框会被算大 → BUSY——永不粘连。真实 Pi 0.85.1
          # 内容区按 119 折行（边框 120），等宽内容行不可达（V9 90.C/90.F 实测），该代价
          # 只在「裁切型」TUI 上存在。
          # 配对结果还要过**准入条件**（P86）：配到的上边框必须严格在光标行之上（<= maxrow），
          # 否则这个候选跳过 —— 「取最高」在混宽度帧上可以整对落在光标下方，那种框不含光标。
          hi1=0; hi2=0
          for (i=cand-1;i>=1;i--) {
            if (useban && BAN[i]) continue
            if (L[i] ~ /^(\xe2\x94\x80)+$/) {
              # 向下扫、不断覆写 → 循环结束时留下的是行号最小（最高）的候选
              if (length(L[i])==w) hi1=i   # tier1：等宽整行 ─（不等宽的是草稿自己的短框线，V8-N1/N1c）
              continue
            }
            # tier2：spinner 形态（"── ⠇ …" 开头、尾部一段长 ─）。E3 实测工作中 Pi 用
            # spinner 行顶替上边框；0.85.1 改画在框上方独立一行（V9-D2，见 troubleshooting）。
            if (L[i] ~ /^\xe2\x94\x80\xe2\x94\x80 / && \
                L[i] ~ /(\xe2\x94\x80){8}[ \t]*$/) hi2=i
          }
          top = (hi1 ? hi1 : hi2)                  # 配对规则不变：tier1 等宽优先，否则 tier2 spinner
          if (top && top <= maxrow) print cand, top # 准入：框必须包含光标行（P86）
        }
      }')"
    [ -n "$res" ] || continue
    ordered="$(_team_box_bottom_candidate_order <<< "$res")"
    pick="${ordered%%$'\n'*}"
    [ -n "$pick" ] || continue
    printf '%s %s\n' "${pick##* }" "${pick%% *}"
    return 0
  done
  return 0
}

# ---------------------------------------------------------------- 支持布局准入（delivery-truth D1，P147）
# Pi 0.99.2 真帧（P138/P147 两次实拍）把编辑器画成：
#   [b] 整行 ─ 下边框 → [b+1] cwd 行（可选 ` (分支)` 装饰）→ [b+2] `1.2%/128k (auto) …` 状态行
# 而对话区里也常有整行 ─（P138 真帧 row 21）——旧的「取最高」把对话区那条当上边框，
# 框 [21 30] 覆盖了对话文字 → 假 BUSY → 一条永不兑现的「清空后自动投递」（P147 的红）。
#
# 准入规则（design D1；唯一决策点，红侧由测试进程把本函数影子成 `none` 实现，生产无开关）：
#   1. 末两行是 Pi 页脚：cwd 行（去掉末尾 ` (…)` 装饰后与 expected cwd 逐字相等；cwd 本身
#      以 `(…)` 结尾时原样相等也算）+ 状态行闭集语法（`<pct>%/<ctx><k|M> (mode)`）。
#   2. 下边框 = 紧贴页脚上方那条整行 ─；光标严格在它上面。
#   3. 上边框候选 = 同年宽（= pane 宽）的整行 ─、严格在光标上方、内容行数 <= max(5, R*3/10)。
#   4. 候选矩形内部：每行字节数 <= 规则行字节数-3（多字节字符只让字节数更大 → 这是
#      terminal-cell 宽度的**保守上界**：能装进 pane_width-1 列的行不可能超过它），且内部
#      不能再有整宽 ─（对话区的另一条规则行把更大的矩形判死 → 编辑器顶线才是唯一存活者）。
#   5. 恰好一个矩形存活 → `closed <top> <bottom>`；0 或 >1 → `untrusted`（识别出 Pi 但几何
#      冲突：不打字、不给人扣「有草稿」的帽子）；不认识页脚 → `none`（维持既有保守域）。
_team_box_layout_decision() { # <cy> [<expect_cwd>]；stdin = capture 全文 → closed t b | untrusted | none
  local cy="${1:-}" cwd="${2:-}"
  [ -n "$cy" ] || { printf 'none\n'; return 0; }
  [ -n "$cwd" ] || { printf 'none\n'; return 0; }
  LC_ALL=C awk -v cy="$cy" -v cwd="$cwd" '
    { L[NR]=$0 }
    END {
      R=NR
      if (R < 8) { print "none"; exit }
      f1=L[R-1]; f2=L[R]
      p=f1; sub(/[ \t]+$/, "", p)
      q=p; sub(/ \([^()]*\)$/, "", q)
      # 第一级：末行必须是 Pi 的 context 状态行、上一行必须是绝对路径——两条同时成立 =「识别出
      # Pi 页脚」。不成立 → none（旧域，既有的保守几何不动）。
      if (f2 !~ /^[ \t]*[0-9]+(\.[0-9]+)?%\/[0-9]+[kKmM][ \t]+\([A-Za-z0-9_-]+\)/) { print "none"; exit }
      if (p !~ /^\//) { print "none"; exit }
      # 第二级：页脚目录必须与 target 的运行时 cwd 一致（用户像不像路径不算证据）——
      # 是 Pi 页脚但目录对不上 = 冲突证据 → untrusted，不打字、不给人扣「有草稿」的帽子。
      if (!(p==cwd || q==cwd)) { print "untrusted"; exit }
      b=R-2
      if (b <= cy) { print "untrusted"; exit }
      if (L[b] !~ /^(\xe2\x94\x80)+$/) { print "untrusted"; exit }
      W=length(L[b])
      if (W < 30) { print "untrusted"; exit }
      H=int(R*3/10); if (H < 5) H=5
      n=0; best=0
      for (i=1;i<cy;i++) {
        if (L[i] !~ /^(\xe2\x94\x80)+$/ || length(L[i])!=W) continue
        h=b-i-1
        if (h<1 || h>H) continue
        bad=0
        for (j=i+1;j<b;j++) {
          s=L[j]
          if (length(s) > W-3) { bad=1; break }
          if (s ~ /^(\xe2\x94\x80)+$/ && length(s)==W) { bad=1; break }
        }
        if (bad) continue
        n++; best=i
      }
      if (n==1) print "closed " best " " b; else print "untrusted"
    }'
}

# 几何定位的唯一实现：stdin=capture 全文，$1=光标行（1-based），$2=期望 cwd → 输出 "top bottom"；
# 识别出 Pi 但几何冲突 → `UNTRUSTED`（调用方必须走「不打字」的路径，不能当 UNKNOWN 打字）。
_team_box_geometry() { # <cy> [<expect_cwd>]
  local cy="${1:-}" cwd="${2:-}" raw dec
  raw="$(cat)"
  dec="$(printf '%s\n' "$raw" | _team_box_layout_decision "$cy" "$cwd")"
  case "$dec" in
    closed\ *) printf '%s\n' "${dec#closed }"; return 0 ;;
    untrusted) printf 'UNTRUSTED\n'; return 0 ;;
  esac
  printf '%s\n' "$raw" | _team_box_geometry_legacy "$cy"
}

# target 的运行时 cwd（页脚必须与它一致；读不出来 → 空 = 不做支持布局判定）。
team_pane_cwd() { # <target>
  tmux display-message -p -t "$1" '#{pane_current_path}' 2>/dev/null || true
}

# 帧 → 框内容行（纯函数：stdin=capture 全文，$1=光标行 1-based，$2=期望 cwd）。
# 抽出来是为了让夹具能拿**真实帧**跑同一条判据（M45：更新横幅），不必开 tmux ——
# 端到端（真 pane）与纯帧用同一条实现，不会漂移。
_team_box_rows_of_frame() { # <cy> [<expect_cwd>]
  local cy="${1:-}" cwd="${2:-}" raw geo t b dec
  raw="$(cat)"
  dec="$(printf '%s\n' "$raw" | _team_box_layout_decision "$cy" "$cwd")"
  case "$dec" in
    untrusted) printf 'NONE\n'; return 0 ;;
    closed\ *) geo="${dec#closed }" ;;
    *) geo="$(printf '%s\n' "$raw" | _team_box_geometry_legacy "$cy")"
       case "$geo" in ''|UNTRUSTED) printf 'NONE\n'; return 0 ;; esac ;;
  esac
  t="${geo%% *}"; b="${geo##* }"
  printf '%s\n' "$raw" | LC_ALL=C awk -v t="$t" -v b="$b" '
    NR>t && NR<b { s=$0; sub(/[ \t]+$/, "", s); printf "%d|%s|%d\n", b-NR, s, NR }'
}

team_input_box_rows() { # <target>
  local target="${1:-}" cy cap
  team_tmux_target_required "input-box" "$target" || return 1
  cy="$(tmux display-message -p -t "$target" '#{cursor_y}' 2>/dev/null || true)"
  [ -n "$cy" ] || return 1
  cy=$(( cy + 1 ))
  cap="$(tmux capture-pane -p -t "$target" 2>/dev/null)" || return 1
  printf '%s\n' "$cap" | _team_box_rows_of_frame "$cy"
}

# 对话区文本（上边框以上的行）——提交证据的搜索区（V9-B5）。找不到框 → 返回 1。
# M45：横幅块的行不算对话内容（它们是 pi 画的通知 chrome）——不排除的话，引用了横幅原文的
# payload 特征串会在基线里就命中一次（把「已经提交了」的证据做成真假象）。
team_transcript_text() { # <target>
  local target="$1" cy cap geo ban cwd
  cy="$(tmux display-message -p -t "$target" '#{cursor_y}' 2>/dev/null || true)"
  [ -n "$cy" ] || return 1
  cy=$(( cy + 1 ))
  cap="$(tmux capture-pane -p -t "$target" 2>/dev/null)" || return 1
  cwd="$(team_pane_cwd "$target")"
  geo="$(printf '%s\n' "$cap" | _team_box_geometry "$cy" "$cwd")"
  case "$geo" in ''|UNTRUSTED) return 1 ;; esac
  ban="$(_team_box_banner_rows "$cy" <<< "$cap")"
  printf '%s\n' "$cap" | LC_ALL=C awk -v t="${geo%% *}" -v ban="$ban" '
    BEGIN { if (ban != "") { n=split(ban, X, " "); for (z=1;z<=n;z++) BAN[X[z]+0]=1 } }
    NR<t && !BAN[NR]'
}

# 字符数（= 码点，与 pi 折叠占位符 `[paste #N <chars> chars]` 同口径）。
# 实测（M24，真实 pi 0.85.1）：3 行 ×400 个中文字 = 3602 字节 → pi 报 `1202 chars`，
# 即**字符**不是字节（tests/pm-box-real.sh 的现场帧）。计数强制在 UTF-8 locale 下做：
# 调用方可能是 LC_ALL=C 的夹具，那时的 `${#var}`/`wc -m` 会按字节算，判定就会全错。
team_text_chars() { # <文本> → 字符数（不带结尾换行）
  local loc="" cand
  for cand in C.UTF-8 en_US.UTF-8 C.utf8; do
    LC_ALL="$cand" bash -c 'true' 2>/dev/null && { loc="$cand"; break; }
  done
  if [ -n "$loc" ]; then
    printf '%s' "$1" | LC_ALL="$loc" wc -m | tr -d ' '
  else
    printf '%s' "$1" | wc -m | tr -d ' '
  fi
}

# 提交证据的特征串：payload 首个非空白行，去全部空白后截 48 字节（去空白是为了穿透折行；
# 截取前 48 字节是因为气泡区可能只回显消息头部）。空白 payload 没有特征串（空串）。
# 全程 LC_ALL=C：48 字节可能正好切在多字节字符中间——C locale 下 cut/grep 都是纯字节语义，
# 半个字符的字节序列仍然是完整字符的前缀，照样匹配；UTF-8 locale 下非法模式反而匹配不上（V9 实测）。
team_payload_slice() { # <payload>
  printf '%s\n' "$1" | LC_ALL=C awk 'NF {print; exit}' | LC_ALL=C tr -d '[:space:]' | LC_ALL=C cut -c1-48
}

# 对话区里「这条 payload 被提交了」的证据数 = 特征串出现次数 + 匹配 +K 的折叠占位符出现次数
# （有的 TUI 连气泡区也折叠长粘贴，只显示 `[paste #N +K lines]`；K == payload 行数的那份才算）。
# 找不到框 → 0（没有证据概念）。
team_transcript_mentions() { # <target> <slice> <payload 行数> [payload 字符数]
  local tr n=0
  tr="$(team_transcript_text "$1" 2>/dev/null | LC_ALL=C tr -d '[:space:]')" || { printf '0\n'; return 0; }
  [ -n "$tr" ] || { printf '0\n'; return 0; }
  if [ -n "$2" ]; then
    n="$(printf '%s\n' "$tr" | LC_ALL=C grep -oF "$2" | grep -c . || true)"
  fi
  if [ "${3:-0}" -ge 2 ] 2>/dev/null; then
    # 对话区已被 tr 去空白：`[paste #1 +14 lines]` → `[paste#1+14lines]`
    n=$(( n + $(printf '%s\n' "$tr" | LC_ALL=C grep -oE '\[paste#[0-9]+\+'"$3"'lines\]' | grep -c . || true) ))
  fi
  if [ "${4:-0}" -ge 2 ] 2>/dev/null; then
    # M24：气泡区也可能用 char 形式折叠长粘贴（提交后同样只留 `[paste #N <chars> chars]`）。
    n=$(( n + $(printf '%s\n' "$tr" | LC_ALL=C grep -oE '\[paste#[0-9]+'"$4"'chars\]' | grep -c . || true) ))
  fi
  printf '%s\n' "$n"
}

# 框内**内容**行的唯一提取（P67）：光标锚定 + 边框邻行按内容读。
#
# 历史（为什么不能再按槽位排除）：0.85.1 的框把自带状态行（" k3  Kimi Coding  max"）画在
# **紧贴下边框那一行**（OFFSET==1），所以老规则无条件排除 OFFSET==1 —— 在 0.85.1 上正确。
# Pi 0.87.0 把状态行搬到了下边框**下面**，边框邻行正是**单行草稿**所在：老规则让它在
# team_input_box_text / 夹具判定里当场消失（框读成空 → 就绪门放行、投递路径会盖掉草稿；
# P61 的 15b/15d 现场）。
#
# 新规则（design §3，逐行、顺序敏感）——注意光标优先权在 _team_box_row_is_chrome 里实现：
#   ① 空文本 → 不是内容；
#   ② 边框邻行（OFFSET==1）交给 _team_box_row_is_chrome：光标落在该行 → 内容（不论文本长
#      什么样：Pi 的光标从不落在框自带状态行上，人的草稿可能长得像任何东西），形状命中 →
#      chrome（排除）；
#   ③ 其余行 → 内容（找不到框 → rc 1）。
# 「光标行是内容」由谓词给出（而不是调用方自己先判）正是为了让影子成 `return 0` 的测试进程
# 完整复现老行为（老的槽位排除连光标行一起排除）——2.4 的红侧就是这么可证伪的。
# 排除集合严格变小：任何今天看得见的草稿都不会变得看不见（只会发现更多草稿），所以这不削弱
# 「框里有草稿 → 一个键都不发」的红线（M24/M30）。残余写进 references/troubleshooting.md §3。
#
# 唯一实现（design §4）：team_input_box_text（真 pane）、box-judge.sh 的
# team_box_frame_verdict（纯帧，夹具/门禁）与门禁自己的帧探针都走这里；再写第二份排除逻辑
# 就是规格违规。红侧不靠产品开关：测试进程把 _team_box_row_is_chrome 影子成 `return 0`
# （= 老的「边框邻行一律排除」）即可复现旧判定。
_team_box_row_is_chrome() { # <cy> <row> <text> → 0 = 框自带 chrome（排除）；非 0 = 内容
  local cy="${1:-}" row="${2:-}" text="${3:-}"
  [ -n "$cy" ] && [ "$row" = "$cy" ] && return 1     # 光标行永远是内容
  # 实测形状（两个真样本：0.85.1 帧第 28 行 ` deepseek-flash  Deepseek  max`；guard-matrix
  # 的 ` k3  Kimi Coding  max`）：一个前导空格 / 无空格的模型 token / 两个空格 / provider
  # 显示名 / 两个空格 / Pi 的 thinking level。故意窄：不认识的拼写读成内容（→ 忙 → 消息
  # 排队而不是被粘掉，保守方向）。
  LC_ALL=C grep -qE '^ [^ ]+  [^ ].*  (off|minimal|low|medium|high|xhigh|max)$' <<< "$text"
}

_team_box_text_of_frame() { # <cy> [<expect_cwd>]；stdin = capture 全文 → 框内容行拼起来（去空白）
  # rc 0 = 读到；rc 1 = 找不到框；rc 2 = geometry-untrusted（识别出 Pi 但几何冲突）。
  local cy="${1:-}" cwd="${2:-}" raw line off row text out="" rows dec
  raw="$(cat)"
  dec="$(printf '%s\n' "$raw" | _team_box_layout_decision "$cy" "$cwd")"
  [ "$dec" = "untrusted" ] && return 2
  rows="$(printf '%s\n' "$raw" | _team_box_rows_of_frame "$cy" "$cwd")"
  case "$rows" in ""|NONE) return 1 ;; esac
  # _team_box_rows_of_frame 已按屏幕行号自上而下输出，不再排序（老实现那句 sort 键在
  # 行文本含 `|` 时会错位）。
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    off="${line%%|*}"; row="${line##*|}"; text="${line#*|}"; text="${text%|*}"
    [ -n "$text" ] || continue                        # ① 空行不是内容
    # ②③ 边框邻行由谓词定（光标行 → 内容；实测形状 → chrome）；其余行一律内容
    if [ "$off" = "1" ] && _team_box_row_is_chrome "$cy" "$row" "$text"; then continue; fi
    out+="$text"
  done <<< "$rows"
  printf '%s\n' "$out"
}

team_input_box_text() { # <target>
  local target="${1:-}" cy cap cwd
  team_tmux_target_required "input-box" "$target" || return 1
  cy="$(tmux display-message -p -t "$target" '#{cursor_y}' 2>/dev/null || true)"
  [ -n "$cy" ] || return 1
  cy=$(( cy + 1 ))
  cap="$(tmux capture-pane -p -t "$target" 2>/dev/null)" || return 1
  cwd="$(team_pane_cwd "$target")"
  printf '%s\n' "$cap" | _team_box_text_of_frame "$cy" "$cwd"
}

# 只有空白（或什么都没画出来）时的判定：
#   EMPTY     = 框内（提示行除外）没有内容 → 可以打字
#   BUSY      = 有内容（光标上下都算）→ 一个键都不发
#   UNTRUSTED = 识别出 Pi 但支持布局几何冲突（footer 在、矩形不唯一）→ 不打字、不给「有草稿」
#              的结论，走 held/geometry-untrusted（delivery-truth D1）
#   UNKNOWN   = 找不到输入框（非 Pi TUI / 主题破坏了几何）→ 按今天的行为投递 + 一行警告
team_input_box_state() { # <target> → EMPTY|BUSY|UNTRUSTED|UNKNOWN
  local target="${1:-}" rows text rc=0
  rows="$(team_input_box_rows "$target" 2>/dev/null || true)"
  if [ -z "$rows" ] || [ "$rows" = "NONE" ]; then
    # 读不出框：先看这是不是「识别出 Pi 但几何冲突」——那要 hold，不能按 UNKNOWN 打字。
    local cy cap cwd dec
    cy="$(tmux display-message -p -t "$target" '#{cursor_y}' 2>/dev/null || true)"
    if [ -n "$cy" ]; then
      cy=$(( cy + 1 ))
      cap="$(tmux capture-pane -p -t "$target" 2>/dev/null || true)"
      cwd="$(team_pane_cwd "$target")"
      dec="$(printf '%s\n' "$cap" | _team_box_layout_decision "$cy" "$cwd")"
      [ "$dec" = "untrusted" ] && { printf 'UNTRUSTED\n'; return 0; }
    fi
    printf 'UNKNOWN\n'; return 0
  fi
  text="$(team_input_box_text "$target" 2>/dev/null)" || rc=$?
  [ "$rc" -eq 2 ] && { printf 'UNTRUSTED\n'; return 0; }
  if [ -n "$(printf '%s' "$text" | tr -d '[:space:]')" ]; then printf 'BUSY\n'; else printf 'EMPTY\n'; fi
}

# 「这一帧是粘贴折叠的中间渲染吗」：真实 TUI 是异步渲染的，折叠占位符不是一帧画完——
# 中间帧是 `[paste #1 +1` 这样的半成品（有前缀、没有完整占位符正则）。它既不是「框停下来了」
# 也不是「有别人的字」（V8-N3：静止判定撞上中间帧会误判竞态，干净消息被终态扣在 held/）。
# 判据是**整行匹配**（某一整行就是半成品形态），不做子串：payload 正文里写着 `[paste #`
# 字样（不含完整占位符）时，子串匹配会把我们自己的正文误判成「还在渲染」（V9-B1，
# 真实 Pi 复现：静止判定永远等不到停 → 干净消息被判竞态、终态扣在 held/）。
team_box_mid_render() { # <文本>
  # 两种折叠占位符（M24 实测真实 pi 0.85.1）：
  #   行数少、字符多 → `[paste #N <chars> chars]`；行数多 → `[paste #N +K lines]`。
  # 半成品是前缀（`[paste #1 +14` / `[paste #2 100`），完整形态一律不算中间帧。
  printf '%s' "$1" | LC_ALL=C grep -qE '^[[:space:]]*\[paste #[0-9]+ [+0-9]+[[:space:]]*$' || return 1
  printf '%s' "$1" | LC_ALL=C grep -qE '\[paste #[0-9]+ [+0-9]+ (lines|chars)\]' && return 1
  return 0
}

# 「pane 忙吗」+ 守卫的合并判定（投递路径唯一的入口判定）：
#   NOPANE  = 窗口不在 → 不投、留在队列
#   SHELL   = 停在空提示符 → 绝不能打字（会被 shell 当命令执行；历史上真实事故）
#   BUSY / EMPTY / UNKNOWN = 交给守卫
team_delivery_verdict() { # <target> → NOPANE|SHELL|BUSY|EMPTY|UNTRUSTED|UNKNOWN
  local target="${1:-}" sess
  [ -n "$target" ] || { printf 'NOPANE\n'; return 0; }
  sess="${target%%:*}"
  team_have_cmd tmux || { printf 'NOPANE\n'; return 0; }
  team_tmux_has_session "$sess" || { printf 'NOPANE\n'; return 0; }
  tmux display-message -p -t "$target" '#{pane_id}' >/dev/null 2>&1 || { printf 'NOPANE\n'; return 0; }
  team_pane_busy "$target" || { printf 'SHELL\n'; return 0; }
  team_input_box_state "$target"
}

# 打完字之后核对：输入框里是否**只有**我们这段（框在检查时刻是 EMPTY，即除了提示行没有可见文字）。
# 不许用长度启发式（V7-F2：真实 Pi v0.85.1 把大粘贴折叠成 `[paste #N +K lines]` 占位符，
# 可见字符数远小于 payload 长度，长度判据必然放行，人的草稿就这样被粘走）。判据（顺序敏感）：
#   1. 先逐字（去空白）：可见文字 == payload → 我们的。必须先于占位符剥除——payload 自己写着
#      "[paste #1 +3 lines]" 字样时，剥除路径会把原文剥出一个洞，误判「占位符 + 别人的字」
#      （V8-N2：干净消息被终态扣在 held/，框里留下一条没人提交的自动消息）；
#   2. 空框（粘贴没落上/已被收走）→ 按 Enter 无害；
#   3. 折叠占位符：仅当**整个框**就是一个占位符、且 +K == payload 行数时才算我们的——多于一个
#      占位符（人的粘贴也被折叠；V8-N4）或 K 对不上都不是「只有我们」；
#   4. 可见区是 payload 的前缀/后缀（滚动/截断的显示窗口；V8-N6 边界记录在案）；
#   5. 其它一律返回 1（竞态期间有人打字）→ 不按 Enter。
# 纯文本判据（不读 pane，输入 = team_input_box_text 的结果）：<框文本> <payload> → 0 = 只有我们这段。
team_box_text_holds_only() { # <got> <payload>
  local got="$1" want want_lines want_chars k
  want="$(printf '%s' "$2" | tr -d '[:space:]')"
  local gotnows; gotnows="$(printf '%s' "$got" | tr -d '[:space:]')"
  [ -n "$want" ] && [ "$gotnows" = "$want" ] && return 0
  [ -z "$gotnows" ] && return 0
  if printf '%s' "$got" | LC_ALL=C grep -qE '^[[:space:]]*\[paste #[0-9]+ \+[0-9]+ lines\][[:space:]]*$'; then
    k="$(printf '%s' "$got" | LC_ALL=C sed -n 's/^[[:space:]]*\[paste #[0-9][0-9]* +\([0-9][0-9]*\) lines\][[:space:]]*$/\1/p')"
    want_lines="$(printf '%s' "$2" | grep -c '')"
    [ -n "$k" ] && [ "$k" = "$want_lines" ] && return 0
    return 1
  fi
  # M24：真实 pi 0.85.1 的第二种折叠：`[paste #N <chars> chars]`（行数少、字符多时用它；
  # 现场事故的敲门摘要正是这种形状 → 旧代码不认 → 判成「混了别人的字」→ 不按 Enter → rc 3）。
  # 只认字符数对得上的那一份：人的粘贴字符数不同 → 仍然返回 1，判定力不降。
  if printf '%s' "$got" | LC_ALL=C grep -qE '^[[:space:]]*\[paste #[0-9]+ [0-9]+ chars\][[:space:]]*$'; then
    k="$(printf '%s' "$got" | LC_ALL=C sed -n 's/^[[:space:]]*\[paste #[0-9][0-9]* \([0-9][0-9]*\) chars\][[:space:]]*$/\1/p')"
    want_chars="$(team_text_chars "$2")"
    [ -n "$k" ] && [ -n "$want_chars" ] && [ "$k" = "$want_chars" ] && return 0
    return 1
  fi
  [ "${want%"$gotnows"}" != "$want" ] && return 0   # 可见区是 payload 的后缀（滚动了）
  [ "${want#"$gotnows"}" != "$want" ] && return 0   # 可见区是 payload 的前缀（截断/横滚窗口）
  return 1
}

team_box_holds_only() { # <target> <payload>
  local got
  got="$(team_input_box_text "$1" 2>/dev/null)" || return 0   # 读不出来：按旧语义当「只有我们」（Enter 路径）
  team_box_text_holds_only "$got" "$2"
}

# M17：放弃 Enter 之前决定「收回还是一个键都不碰」。同一份框文本上判：
#   ① 逐字 / 单占位符 +K 对得上 / 前后缀窗口 / 空框 都是我们的（team_box_text_holds_only）；
#   ② 整框就是一个我们自己的半成品占位符帧（`[paste #N +M`，V8-N3 形状）——粘贴是我们打进去的，
#      框里没有第二个东西；
#   ③ 其它（混了人的字、两个占位符、读不出框）→ 不可收回（宁留不删）。
# 空框也算「可收回」= 没有残留；清键对空框是幂等空操作（team_tmux_retract 不会为它发键）。
team_box_retract_safe() { # <target> <payload> → 0 = 框里此刻只有我们打进去的东西
  local got
  got="$(team_input_box_text "$1" 2>/dev/null)" || return 1
  team_box_text_holds_only "$got" "$2" && return 0
  team_box_mid_render "$got"
}

# pane 是否请求了 bracketed paste（DECSET 2004）。tmux 的 paste-buffer -p 只在
# 应用请求过这个模式时才加包装（tmux 3.7 手册），所以这条要先问 tmux，不能假设。
team_pane_bracketed_paste() { # <target> → 0 = 支持
  [ "$(tmux display-message -p -t "$1" '#{bracket_paste_flag}' 2>/dev/null)" = "1" ]
}

# 多行 payload 的实际投递文本：
#  - 目标支持 bracketed paste（Pi 这类 TUI）→ 原样（paste-buffer -p 会把三行当一个输入框内容）；
#  - 不支持（非 Pi TUI）→ 按今天的规矩：多行落成文件，只打一行指针（绝不拆成多条提交）。
# 警告走 stderr，所以调用方可以用 $(...) 取文本。
team_deliver_text() { # <target> <payload> → stdout: 真正要打进去的文本
  local target="$1" payload="$2" f
  case "$payload" in
    *$'\n'*)
      if ! team_pane_bracketed_paste "$target"; then
        f="$(team_state_dir)/draft/multiline-$(team_epoch_ms)-$$.md"
        mkdir -p "$(dirname "$f")"
        printf '%s\n' "$payload" > "$f"
        team_warn "目标 TUI 没开 bracketed paste（DECSET 2004）：多行内容落成文件 $f，只打一行指针" >&2
        printf '（%s draft）多行消息已存到 %s：目标 TUI 不支持 bracketed paste，请读那个文件\n' "$TEAM_CLI" "$f"
        return 0
      fi ;;
  esac
  printf '%s\n' "$payload"
}

# ---------------------------------------------------------------- 打字（唯一实现）
# 单行用 send-keys -l（今天的行为）；多行用 load-buffer + paste-buffer -p
# （E3 §3.2 实测：不加 -p 三行会被拆成三条提交，加了才有一个输入框内容）。
team_tmux_type_payload() { # <target> <payload>
  local target="${1:-}" payload="$2" buf
  case "$payload" in
    *$'\n'*)
      buf="team-outbox-$$-$RANDOM"
      printf '%s' "$payload" | tmux load-buffer -b "$buf" - 2>/dev/null || return 1
      tmux paste-buffer -p -b "$buf" -d -t "$target" 2>/dev/null || { tmux delete-buffer -b "$buf" >/dev/null 2>&1 || true; return 1; }
      return 0 ;;
    *)
      tmux send-keys -t "$target" -l "$payload" 2>/dev/null ;;
  esac
}

# 收回（M17/M24）：把**只有我们**的那段内容从框里清掉 —— 放弃按 Enter 时不许把字留在人的框里。
#
# 键序是**实测**出来的，不是猜的（M24：tests/pm-box-real.sh 在真实 pi 0.85.1 上的现场帧）：
#   * M17 用的 `ctrl+a` + `ctrl+k` 在真实 pi 上**不清框**：3 行展开的粘贴只掉最后一行、另两行留在框里，
#     所以「已收回」一次都没成功过（现场：draft-raced-left ×3 / draft-raced-retracted ×0）。
#     假 TUI（tests/fake-tui.py）那套键位模型与真实 pi 不符：真实 pi 的 C-k 不删到行尾、C-a 也不是
#     「到行首」——夹具的模型已按实测改正。
#   * `ctrl+u`（deleteToStartOfLine）= 删掉光标所在行的左半段并把上一行并过来 → 逐行清空 ✓；
#     每按一次回读框，清空即止（空框上不再发键 = 幂等）。
#   * `ctrl+c`（题面写的 clear/exit）= 一次性清空整个输入框 ✓，但**空框上按它会退出 pi** ✗ ——
#     只在「刚读到框非空、框里只有我们的 payload、且 ctrl+u 连续三拍没有进展」时补**一记**，
#     全程最多一次，发完立刻回读。
#
# 红线（不动）：「框里混了人的字就一个键都不碰」。每一步之前先判「还是我们的」（完整 payload /
# 折叠占位符 / payload 的前缀），不是就立即停手并返回 1（字留在框里，条目进 held/ 可见）。
# 空框直接返回 0，不写键。
team_tmux_retract() { # <target> <payload> → 0 = 框里不再有我们的内容；1 = 没收干净/无法确认
  local target="${1:-}" payload="${2:-}" got i last="" stall=0 cleared_c=0 g p
  local step="${TEAM_RETRACT_STEP:-0.12}" maxp="${TEAM_RETRACT_MAX:-48}"
  case "$step" in ''|*[!0-9.]*) step=0.12 ;; esac
  case "$maxp" in ''|*[!0-9]*) maxp=48 ;; esac
  team_tmux_target_required "retract" "$target" || return 1
  got="$(team_input_box_text "$target" 2>/dev/null || true)"
  [ -z "$(printf '%s' "$got" | tr -d '[:space:]')" ] && return 0   # 已经空了：没有残留要收
  for i in $(seq 1 "$maxp"); do
    g="$(printf '%s' "$got" | tr -d '[:space:]')"
    p="$(printf '%s' "$payload" | tr -d '[:space:]')"
    if ! team_box_text_holds_only "$got" "$payload" && { [ -z "$g" ] || [ -z "${p#"$g"}" ]; }; then
      team_warn "收回中止：框里出现了不属于这条 payload 的内容（一个键都不再发，字留在框里）" >&2
      return 1
    fi
    if [ "$got" = "$last" ]; then stall=$((stall + 1)); else stall=0; last="$got"; fi
    if [ "$stall" -ge 3 ] && [ "$cleared_c" = "0" ]; then
      cleared_c=1
      tmux send-keys -t "$target" C-c 2>/dev/null || return 1
      sleep 0.25
      got="$(team_input_box_text "$target" 2>/dev/null || true)"
      [ -z "$(printf '%s' "$got" | tr -d '[:space:]')" ] && return 0
      continue
    fi
    tmux send-keys -t "$target" C-u 2>/dev/null || return 1
    sleep "$step"
    got="$(team_input_box_text "$target" 2>/dev/null || true)"
    [ -z "$(printf '%s' "$got" | tr -d '[:space:]')" ] && return 0
  done
  return 1
}

# 打字 + 守卫复检 + Enter + 指纹确认。返回：
#   0 已确认送达 ｜ 2 框里有草稿（一个键都没发，交给上层排队）｜ 3 放弃 Enter，框里混了人的字（一个键都没碰）
#   7 放弃 Enter，框里只有我们的内容 → 已收回（M17：清掉框里的残留，没按 Enter）
#   1 粘贴落上了但没确认（写了 Enter 而 pane 没变化 / Enter 没发出去）：payload 已进过框一次，终态
#   4 打字本身就失败（粘贴没落上）：payload 没碰过框，可以安全重试
#   5 渲染停顿超过等待上限（旧语义，仍被 process_entry 认作可恢复；M17 起新条目不再走它）
#   6 resume 重试时框里已不只有 payload：不重贴，留在 held/
team_tmux_deliver() { # <target> <payload> [--no-verify] [--assume-free] [--resume]
  local target="$1" payload="$2"; shift 2
  local noverify=0 assume_free=0 shape_known=1 resume=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --no-verify) noverify=1; shift ;;
      --assume-free) assume_free=1; shift ;;
      --resume) resume=1; shift ;;
      *) shift ;;
    esac
  done
  local v=""
  # 先算「真正要打进去的文本」（resume 的 holds_only 要按同一份文本判 +K 行数）与 pane 快照。
  local before text
  before="$(team_pane_snapshot "$target")"
  text="$(team_deliver_text "$target" "$payload")"
  if [ "$assume_free" != "1" ]; then
    v="$(team_delivery_verdict "$target")"
    case "$v" in
      BUSY)
        # resume（held/stall-timeout 的重试）：payload 上一轮已经贴进框但没按 Enter，
        # 框里恰好只有它 → 继续补 Enter（不重贴）；否则不投（留在 held/）。
        if [ "$resume" = "1" ]; then
          team_box_holds_only "$target" "$text" || return 2
        else
          return 2
        fi ;;
      UNKNOWN) shape_known=0; team_warn "输入框形状无法识别（$target）：按今天的行为投递，这次的守卫不生效" ;;
      SHELL|NOPANE) return 2 ;;
    esac
  else
    shape_known=0
    team_warn "输入框形状无法识别（$target）：按今天的行为投递，这次的守卫不生效"
  fi
  # resume（held/stall-timeout 的重试）：先看 payload 是不是还在框里。
  #   - 还在（verbatim 或 +K 对得上的折叠占位符）→ 不重贴，直接进 Enter 阶段补上上次没发的 Enter；
  #   - 不在 → 它已经进过人的框一次（可能随人的 Enter 提交了）→ 绝不重贴（V8-F4c），返回 6；
  #     「没投出去」与「投了两遍」之间选前者：条目留在 held/ 可见，由人核实后 drop 或重发。
  local resumed=0
  if [ "$resume" = "1" ] && [ "$assume_free" != "1" ] && [ "$shape_known" = "1" ]; then
    if team_box_holds_only "$target" "$text"; then
      resumed=1
    else
      return 6
    fi
  fi
  # V9-B5 基线：打字前对话区里 payload 特征串（与匹配 +K 折叠占位符）的出现次数。
  # 送达的确认不再看「payload 离开输入框」（TUI 吞掉 Enter 也会清空框），而看「对话区里
  # 特征串出现次数变多」（真实 TUI 提交后消息进气泡区；清空只是消失）。
  local ev_slice ev_k ev_chars ev_base=0
  ev_slice="$(team_payload_slice "$text")"
  ev_k="$(printf '%s' "$text" | grep -c '')"
  ev_chars="$(team_text_chars "$text")"
  if [ "$shape_known" = "1" ] && [ "$noverify" != "1" ]; then
    ev_base="$(team_transcript_mentions "$target" "$ev_slice" "$ev_k" "$ev_chars")"
  fi
  if [ "$resumed" != "1" ]; then
    team_tmux_type_payload "$target" "$text" || return 4
  fi
  # Enter 之前的最后一次复检（spec：check → paste 之间的草稿要拦住，不能粘出去）。
  # 不能刚打完就判：TUI 是异步渲染的（真 Pi 折叠、夹具逐键），判据要落在「停下来的框」上——
  # 连续两次读到相同内容才算停；还在变就等一拍；4 拍还停不下来按竞态处理（保守 = 不按 Enter）。
  if [ "$shape_known" = "1" ]; then
    local prev="<unset>" tries=0 extra=0 stalled=0 now_txt want_nowsp
    want_nowsp="$(printf '%s' "$text" | tr -d '[:space:]')"
    while [ "$tries" -lt 4 ]; do
      sleep 0.2
      now_txt="$(team_input_box_text "$target" 2>/dev/null || true)"
      # payload 已逐字进框 = 渲染完成——哪怕 payload 自己写着半成品占位符字样
      # （V9-B1：那样的干净消息被中间帧判据永远等不到停、终态扣住）。先查逐字再查中间帧。
      if printf '%s' "$now_txt" | tr -d '[:space:]' | grep -qF "$want_nowsp"; then break; fi
      if team_box_mid_render "$now_txt"; then
        # 半成品占位符帧：不是「停下来了」也不是「别人的字」（V8-N3）——继续等渲染完成，
        # 最多多等 8 拍（≈1.6s）。等完还画不完不是竞态（V9-B6）：帧一直是我们的粘贴在渲染，
        # 消息不该被终态扣住 → stalled 标上，交给「可恢复的 stall-timeout」（见下）。
        extra=$((extra + 1))
        [ "$extra" -ge 8 ] && { stalled=1; tries=4; break; }
        prev="$now_txt"
        continue
      fi
      [ "$now_txt" = "$prev" ] && break
      prev="$now_txt"; tries=$((tries + 1))
    done
    if [ "$tries" -ge 4 ] || ! team_box_holds_only "$target" "$text"; then
      # 调查用的取证钩子（默认关）
      if [ -n "${TEAM_RESUME_DEBUG:-}" ]; then
        printf 'RS resumed=%s tries=%s stalled=%s holds=%s box=[%s] text=[%s]\n' "$resumed" "$tries" "$stalled" \
          "$(team_box_holds_only "$target" "$text" && printf y || printf n)" \
          "$(printf '%s' "$now_txt" | tr '\n' '|')" "$(printf '%s' "$text" | tr '\n' '|')" >> "$TEAM_RESUME_DEBUG"
      fi
      # M17：放弃 Enter 之前先「收回」——不许把我们打进去的字留在人的框里。
      # 收回的前提是**此刻**框里只有我们打进去的东西（逐字/折叠/前后缀窗口，或整框一个我们自己的
      # 半成品帧）；混进了人的字就一个键都不碰（宁留不删）。收回成功 → rc 7（框已清空）；
      # 收回失败（键被吞/形状变了）→ rc 3（框里仍有内容，绝不再发键）。
      if team_box_retract_safe "$target" "$text"; then
        if team_tmux_retract "$target" "$text"; then
          team_warn "Enter 前复检没能确认框里只有我们的 payload（$target）：已收回打进去的内容，条目转入 outbox/held/（框里已清空）"
          return 7
        fi
        team_warn "Enter 前复检没能确认框里只有我们的 payload（$target）：收回没成功（框里仍有内容）→ 一个键都不再发，消息转入 outbox/held/"
        return 3
      fi
      team_warn "打字期间输入框里多了别人的文字（$target）：框里已有人的内容，未动；不发 Enter，消息转入 outbox/held/"
      return 3
    fi
  fi
  tmux send-keys -t "$target" Enter 2>/dev/null || return 1
  [ "$noverify" = "1" ] && return 0
  # 投递确认（V9-B5）：「payload 离开输入框」**本身不算送达**——TUI 吞掉 Enter（覆盖层/转义
  # 处理/重绘）同样把框清空，旧判据在那条形状下报「已确认送达」并删除条目，消息不可恢复地丢。
  # 送达 = 框空（或只剩别人新打的字）**且** 对话区里 payload 的证据数比打字前多（真实 TUI
  # 提交后消息进气泡区；清空只是消失）。没有提交证据 → 返回 1：立即终态 held/（永不删除、
  # 永不重贴；持久副本随 hold 落进收件箱）。只有框形状读不出来（UNKNOWN）时才退回尾部指纹。
  local i after st extra=0
  for i in 1 2 3 4 5 6; do
    sleep 0.3
    if [ "$shape_known" = "1" ]; then
      st="$(team_input_box_state "$target" 2>/dev/null || printf 'UNKNOWN\n')"
      if [ -n "${TEAM_DELIVER_DEBUG:-}" ]; then
        # 调查用的取证钩子（默认关）：每拍记下框状态与证据计数
        printf 'poll=%s st=%s mentions=%s base=%s slice=[%s] k=%s\n' "$i" "$st" \
          "$(team_transcript_mentions "$target" "$ev_slice" "$ev_k" "$ev_chars")" "$ev_base" "$ev_slice" "$ev_k" >> "$TEAM_DELIVER_DEBUG"
      fi
      case "$st" in
        EMPTY)
          # 框空了不算数：要看到对话区里多出一份我们的 payload（气泡/折叠气泡）才算送达
          [ "$(team_transcript_mentions "$target" "$ev_slice" "$ev_k" "$ev_chars")" -gt "$ev_base" ] && return 0 ;;
        BUSY)
          if team_box_holds_only "$target" "$text"; then
            # 框里还只有我们这段（含折叠占位符独占）：Enter 被吞了 → 从第 2 拍起至多补一次（规格）
            if [ "$extra" = "0" ] && [ "$i" -ge 2 ]; then
              tmux send-keys -t "$target" Enter 2>/dev/null || true
              extra=1
            fi
          else
            local cbox craw ptext
            craw="$(team_input_box_text "$target" 2>/dev/null || true)"
            cbox="$(printf '%s' "$craw" | tr -d '[:space:]')"
            ptext="$(printf '%s' "$text" | tr -d '[:space:]')"
            if printf '%s' "$craw" | LC_ALL=C grep -q '\\[paste #[0-9][0-9]* +[0-9][0-9]* lines\\]'; then
              # 折叠占位符还在 = 我们的粘贴还在框里（verbatim 比对对折叠框无效），旁边多了
              # 别人的字 → 再按 Enter 会粘出去 → 部分投递，转 held（终态）
              team_warn "确认期间输入框里多了别人的文字（$target）：不再按 Enter，消息转入 outbox/held/"
              return 3
            elif printf '%s' "$cbox" | LC_ALL=C grep -qF "$ptext"; then
              # 框里 = 我们的 payload + 别人的字：同上，不再按 Enter
              team_warn "确认期间输入框里多了别人的文字（$target）：不再按 Enter，消息转入 outbox/held/"
              return 3
            else
              # 框里只剩别人的字、我们的 payload 出框了——仍要提交证据才算送达（V9-B5：
              # 人也可能清框后自己打字，那条形状下 payload 从没提交）
              [ "$(team_transcript_mentions "$target" "$ev_slice" "$ev_k" "$ev_chars")" -gt "$ev_base" ] && return 0
            fi
          fi ;;
        UNKNOWN)
          after="$(team_pane_snapshot "$target")"
          [ "$after" != "$before" ] && return 0 ;;
      esac
    else
      after="$(team_pane_snapshot "$target")"
      [ "$after" != "$before" ] && return 0
      [ "$i" = "2" ] && { tmux send-keys -t "$target" Enter 2>/dev/null || true; }
    fi
  done
  return 1
}

# ---------------------------------------------------------------- 队列：文件即契约
# $TEAM_STATE_DIR/outbox/<epoch-ms>-<seq>-<target>.msg
#   kind: say|notify|nudge|knock|draft
#   target: <session:window>
#   from: <谁发的>
#   created: <ISO8601>
#   dedup: <去重键，或 ->
#   ---
#   <payload 原文>
# 不可变：写 tmp + rename；只有排水/掉队才会移动它（held/ 保持同名，FIFO 不变）。
team_outbox_dir() { mkdir -p "$TEAM_STATE_DIR/outbox"; printf '%s\n' "$TEAM_STATE_DIR/outbox"; }
team_outbox_held_dir() { mkdir -p "$TEAM_STATE_DIR/outbox/held"; printf '%s\n' "$TEAM_STATE_DIR/outbox/held"; }
# 日志函数的目录也要先建：--now 可能在队列目录还不存在时就写 forced.log（实测：`printf >>` 失败
# 会让整个 send 在 set -e 下静默中止，一个键都没打）
team_outbox_delivered_log() { mkdir -p "$TEAM_STATE_DIR/outbox"; printf '%s\n' "$TEAM_STATE_DIR/outbox/delivered.log"; }
team_outbox_holding_log() { mkdir -p "$TEAM_STATE_DIR/outbox"; printf '%s\n' "$TEAM_STATE_DIR/outbox/HOLDING.log"; }

team_outbox_hold_reason() { # <entry> → HOLDING.log 里最后一次原因（没有则 -）
  local base r
  base="$(basename "$1")"
  r="$(grep -s "name=$base " "$(team_outbox_holding_log)" | tail -1 | sed -n 's/.*reason=\([^ ]*\).*/\1/p' || true)"
  printf '%s\n' "${r:--}"
}
# 只读版的 hold 原因（观察者用：HOLDING.log 不存在就是无记录，绝不建目录）
_team_outbox_hold_reason_ro() { # <entry> → 原因（没有则空）
  local base hlog
  base="$(basename "$1")"
  hlog="$(team_outbox_dir_ro)/HOLDING.log"
  [ -r "$hlog" ] || return 0
  grep -s "name=$base " "$hlog" 2>/dev/null | tail -1 | sed -n 's/.*reason=\([^ ]*\).*/\1/p' || true
}
team_outbox_forced_log() { mkdir -p "$TEAM_STATE_DIR/outbox"; printf '%s\n' "$TEAM_STATE_DIR/outbox/forced.log"; }

# 队列锁（mkdir 原子；拿不到就回收陈旧锁再试）。所有写队列的动作都拿它。
team_outbox_lock() {
  local dir tries=0
  dir="$(team_outbox_dir)/.lock"
  while ! mkdir "$dir" 2>/dev/null; do
    tries=$((tries + 1))
    if [ "$tries" -gt 100 ]; then
      rmdir "$dir" 2>/dev/null || true
      mkdir "$dir" 2>/dev/null && return 0
      return 1
    fi
    sleep 0.05
  done
  return 0
}
team_outbox_unlock() { rmdir "$(team_outbox_dir)/.lock" 2>/dev/null || true; }

team_outbox_header() { # <entry> <field>
  LC_ALL=C awk -v k="$2" '
    $0 == "---" { exit }
    { p=index($0, ": "); if (p > 0 && substr($0,1,p-1) == k) { print substr($0, p+2); exit } }' "$1"
}

team_outbox_payload() { # <entry> → payload（尾部换行会被命令替换 strip，投递时正是要的）
  LC_ALL=C awk 'seen { print } $0 == "---" { seen=1 }' "$1"
}

# 排队的条目（活动 + held，按文件名 FIFO 合并）。没有队列时只返回空清单。
team_outbox_entries() {
  local dir; dir="$(team_outbox_dir_ro)"
  [ -d "$dir" ] || return 0
  { find "$dir" -maxdepth 1 -name '*.msg' -type f 2>/dev/null
    find "$dir/held" -maxdepth 1 -name '*.msg' -type f 2>/dev/null
  } | LC_ALL=C awk -F/ '{print $NF"\t"$0}' | LC_ALL=C sort | cut -f2-
}

team_outbox_active_entries() { find "$(team_outbox_dir)" -maxdepth 1 -name '*.msg' -type f 2>/dev/null | LC_ALL=C sort; }
team_outbox_count() { team_outbox_entries | grep -c . 2>/dev/null || true; }
team_outbox_active_count() { team_outbox_active_entries | grep -c . 2>/dev/null || true; }
team_outbox_held_count() { find "$(team_outbox_dir)/held" -maxdepth 1 -name '*.msg' -type f 2>/dev/null | grep -c . 2>/dev/null || true; }

# M46 · 目标已消失的 held 条目数（只数，不删；人显式 `outbox drop gone` 才清）。
# 没有 tmux / 判不出来时一律不算「消失」（宁可少报，不制造假清理信号）。
team_outbox_held_gone_count() {
  local e c=0
  while IFS= read -r e; do
    [ -n "$e" ] || continue
    team_outbox_is_held "$e" || continue
    if team_outbox_target_gone "$(team_outbox_header "$e" target)"; then c=$((c + 1)); fi
  done < <(team_outbox_entries)
  printf '%s\n' "$c"
}
team_outbox_is_held() { case "$1" in */held/*) return 0 ;; *) return 1 ;; esac; }

# M46 · 残留清掉记录（只读：HOLDING.log 里的 `residue-clear entry=<name> …`）
# 为什么单独一列：draft-raced-left / unconfirmed 是终态（规格：后续 drain 绝不给它发键），
# 残留只能靠人提交/删掉或重新投递——但「框已经干净了」这件事必须能自动、可审计地记下来，
# 否则状态行会永远骗人说「留在框里 N」。
team_outbox_residue_resolved() { # <entry> → 0 = 已有 box-clear 记录
  local base; base="$(basename "$1")"
  grep -qs "residue-clear entry=$base " "$(team_outbox_holding_log)" 2>/dev/null
}

# <entry> → cleared|in-box|unknown（只读；绝不发键）。判据：已有 residue-clear 记录 / 没有目标 /
# 目标消失 / payload 不在框里 = cleared；payload 还在框里 = in-box；框读不出来 = unknown。
team_outbox_residue_state() {
  local e="$1" target payload got gotnows want
  team_outbox_residue_resolved "$e" && { printf 'cleared\n'; return 0; }
  target="$(team_outbox_header "$e" target)"
  [ -n "$target" ] || { printf 'cleared\n'; return 0; }
  team_outbox_target_gone "$target" && { printf 'cleared\n'; return 0; }
  payload="$(team_outbox_payload "$e")"
  [ -n "$(printf '%s' "$payload" | tr -d '[:space:]')" ] || { printf 'cleared\n'; return 0; }
  got="$(team_input_box_text "$target" 2>/dev/null)" || { printf 'unknown\n'; return 0; }
  gotnows="$(printf '%s' "$got" | tr -d '[:space:]')"
  # 空框 = 没有残留（不能拿 box_text_holds_only 判：那里空框算「只有我们」，是 Enter 路径的语义）
  [ -n "$gotnows" ] || { printf 'cleared\n'; return 0; }
  want="$(printf '%s' "$payload" | tr -d '[:space:]')"
  if team_box_text_holds_only "$got" "$payload"; then printf 'in-box\n'; return 0; fi
  case "$gotnows" in *"$want"*) printf 'in-box\n'; return 0 ;; esac
  printf 'cleared\n'
}

# M46 · 残留巡检（**只读，绝不发键**）：对 draft-raced-left / unconfirmed / draft-raced 的 held
# 条目，读一眼目标输入框：我们的 payload 已不在框里（人提交/删了）或目标已消失 → 记一条
# residue-clear，状态行不再报「留在框里」。payload 还在框里（含混着人的字）→ 什么都不记
# （残留是真的，不能自欺）。读不出框 → 没有证据，不判。绝不发键：规格把 draft-raced 定为终态
# （后续 drain 不给它发任何键）——这里只观察，动框的只有人。
team_outbox_sweep_residue() {
  local e r st target why
  while IFS= read -r e; do
    [ -n "$e" ] || continue
    team_outbox_is_held "$e" || continue
    r="$(team_outbox_hold_reason "$e")"
    case "$r" in
      draft-raced|draft-raced-left|unconfirmed) ;;
      *) continue ;;
    esac
    team_outbox_residue_resolved "$e" && continue
    st="$(team_outbox_residue_state "$e")"
    [ "$st" = "cleared" ] || continue
    target="$(team_outbox_header "$e" target)"
    why="box-clear"
    if team_outbox_target_gone "$target"; then why="target-gone"; fi
    printf '%s residue-clear entry=%s target=%s reason=%s why=%s\n' \
      "$(team_timestamp)" "$(basename "$e")" "${target:--}" "$r" "$why" >> "$(team_outbox_holding_log)"
  done < <(team_outbox_entries)
  return 0
}

# M46 · 目标已消失？<target> → 0 = session/window 都不在了（算不出/没有 tmux 不算消失）
team_outbox_target_gone() {
  local target="${1:-}" sess
  [ -n "$target" ] || return 0
  team_have_cmd tmux || return 1
  sess="${target%%:*}"
  team_tmux_has_session "$sess" || return 0
  tmux display-message -p -t "$target" '#{pane_id}' >/dev/null 2>&1 && return 1
  return 0
}

# held 条目按「框里的残留」分档（M17）：*retracted* = 我们打进去的已收回（框里无残留）；
# *left* = 没收（框里还有人的字或收回失败，宁留不删）；但 M46 的只读巡检已经记过
# residue-clear（下一拍排水时读框确认 payload 不在框里了/目标没了）的不再算「留在框里」；
# 其它 = 从未进过框的 hold（TTL/cap/no-target）或收不回但已投过 Enter 的 unconfirmed。
# 注意：这里只读记录（不在 status/digest 上再读一次框）——"框里有没有"的活体判定在排水时的
# team_outbox_sweep_residue；状态行与账本一致（M17 的既有分档因此原样保持）。
team_outbox_held_residue_counts() {
  local e r retracted=0 left=0 other=0
  while IFS= read -r e; do
    [ -n "$e" ] || continue
    team_outbox_is_held "$e" || continue
    r="$(team_outbox_hold_reason "$e")"
    case "$r" in
      *retracted*) retracted=$((retracted + 1)) ;;
      *left*)      if team_outbox_residue_resolved "$e"; then other=$((other + 1)); else left=$((left + 1)); fi ;;
      *)           other=$((other + 1)) ;;
    esac
  done < <(team_outbox_entries)
  printf '%s %s %s\n' "$retracted" "$left" "$other"
}

# 可见性：status/digest 共用的一行（队列为空时返回 1，调用方不打印任何东西）。
# M17：held 非空时把「已收回 / 留在框里」的分档带在同一行 —— 人不该为了知道框里有没有残留
# 去翻 HOLDING.log。
team_outbox_status_line() { # [前缀]
  local n held oldest age detail retracted left other
  n="$(team_outbox_count)"
  case "${n:-0}" in ''|*[!0-9]*) n=0 ;; esac
  [ "$n" -gt 0 ] || return 1
  held="$(team_outbox_held_count)"
  case "${held:-0}" in ''|*[!0-9]*) held=0 ;; esac
  oldest="$(team_outbox_entries | head -1)"
  age="$(team_entry_age_sec "$oldest")"
  detail="held $held"
  # delivery-truth D2：阻碍（geometry-untrusted / queue-stalled）必须在 status/digest 上以
  # 非零计数 + 原因可见（只读 HOLDING.log/条目，绝不读框、绝不排水）。
  local imp imp_sum
  imp_sum="$(team_outbox_impeded_summary)"
  imp="${imp_sum%% *}"
  case "${imp:-0}" in ''|*[!0-9]*) imp=0 ;; esac
  [ "$imp" -gt 0 ] && detail="$detail · 阻碍 $imp（${imp_sum#* }）→ $TEAM_CLI outbox list（恢复：$(team_outbox_recovery_hint geometry-untrusted)）"
  if [ "$held" -gt 0 ]; then
    read -r retracted left other <<< "$(team_outbox_held_residue_counts)"
    if [ "$((retracted + left))" -gt 0 ]; then
      detail="$detail：已收回 $retracted · 留在框里 $left"
      [ "${other:-0}" -gt 0 ] && detail="$detail · 其它 $other"
    fi
    # M46：目标已消失的 held 条目不能静默堆着（other_project 的旧会话名残渣就是这样）
    local gone; gone="$(team_outbox_held_gone_count)"
    [ "${gone:-0}" -gt 0 ] && detail="$detail · $gone 条目标已消失（$TEAM_CLI outbox drop gone）"
  fi
  printf '%soutbox %s 条待投递（%s）· 最老 %ss · %s outbox list\n' "${1:-}" "$n" "$detail" "$age" "$TEAM_CLI"
  return 0
}

# ---------------------------------------------------------------- M30 · pi 通道：收件箱监视唤醒
# 目标 pi 会话装了 inbox-watch 扩展时，投递**完全不碰输入框**：写 durable 收件箱 + 往 spool 追加一行
# 指针，由会话里的扩展唤醒（`pi.sendMessage(triggerTurn)`）。
#
# 「目标是 pi 且有监视」的判据只有一条：扩展自己写的注册（`state/inbox-watch/<key>.reg`）是**活的**
# —— pid 活着 + cwd 在本项目内（cwd 读不出来时才退回心跳新鲜度）。为什么不认「adapter=pi」这类配置：
# 配置只能证明意图，注册能证明「扩展真的加载了、进程真的在跑」（M30 的取舍，写进报告）。
team_inbox_watch_dir() { printf '%s\n' "$TEAM_STATE_DIR/inbox-watch"; }

team_inbox_watch_field() { # <reg 文件> <字段>
  LC_ALL=C sed -n "s/^$2=//p" "$1" 2>/dev/null | head -1
}

team_inbox_watch_stale() { # TEAM_INBOX_WATCH_STALE（默认 300s）
  local n="${TEAM_INBOX_WATCH_STALE:-300}"
  case "$n" in ''|*[!0-9]*) n=300 ;; esac
  printf '%s\n' "$n"
}

# <target> → "key<TAB>inbox"（有活的监视器）；否则返回 1（调用方走粘贴路径）。
team_inbox_watch_route() {
  local target="${1:-}" dir f pid cwd hb base age rcwd rroot
  [ -n "$target" ] || return 1
  dir="$(team_inbox_watch_dir)"
  [ -d "$dir" ] || return 1
  for f in "$dir"/*.reg; do
    [ -f "$f" ] || continue
    [ "$(team_inbox_watch_field "$f" target)" = "$target" ] || continue
    pid="$(team_inbox_watch_field "$f" pid)"
    case "$pid" in ''|*[!0-9]*) continue ;; esac
    kill -0 "$pid" 2>/dev/null || continue          # 进程没了 = 陈旧注册（别把消息交给一个不存在的监视器）
    cwd="$(team_inbox_watch_field "$f" cwd)"
    if [ -z "$cwd" ]; then
      # 注册里没写 cwd（写不进去/老版本）：退回心跳新鲜度 —— 陈旧心跳 = 扩展的定时器停了，不能算活
      hb="$(team_inbox_watch_field "$f" heartbeat)"
      case "$hb" in ''|*[!0-9]*) continue ;; esac
      age=$(( $(team_epoch_sec) - hb ))
      [ "$age" -le "$(team_inbox_watch_stale)" ] || continue
    else
      # cwd 是本项目内 = 这个监视器属于本项目（硬条件）；写法差异（软链接）拿真实路径再比一次，
      # 但**跨项目/项目外一律不认**（心跳不是身份证）。
      case "$cwd" in
        "$TEAM_MAIN_ROOT"|"$TEAM_MAIN_ROOT"/*) ;;
        *)
          rcwd="$(readlink -f "$cwd" 2>/dev/null || true)"
          rroot="$(readlink -f "$TEAM_MAIN_ROOT" 2>/dev/null || true)"
          case "${rcwd:-/nonexistent}" in
            "${rroot:-/also-nonexistent}"|"${rroot:-/also-nonexistent}"/*) ;;
            *) continue ;;
          esac ;;
      esac
    fi
    base="$(basename "$f" .reg)"
    printf '%s\t%s\n' "$base" "$(team_inbox_watch_field "$f" inbox)"
    return 0
  done
  return 1
}

# M46 · 降级痕迹：扩展跳过 setup（会话名不符 / …）时写的 `<key>.skip`（与 .reg 同一种 KEY=VALUE）。
# 为什么需要它：“本项目 PM 没有注册”有两种原因（会话名不符 vs 扩展没加载），只有扩展自己知道前者；
# 没有这份记录，检查方只能给一句笼统的「未注册」。痕迹也讲身份：pid 活着 + cwd 在本项目内才认
# （cwd 缺失退回心跳新鲜度，与 route 同口径）。
team_inbox_watch_skip_files() { # → 每个 .skip 一行（没有 → 无输出）
  local dir; dir="$(team_inbox_watch_dir)"
  [ -d "$dir" ] || return 0
  find "$dir" -maxdepth 1 -name '*.skip' -type f 2>/dev/null | LC_ALL=C sort
}

team_inbox_watch_skip_live() { # <skip 文件> → 0 = 这条痕迹是活的（写它的进程还活着且属于本项目）
  local f="$1" pid cwd hb age
  pid="$(team_inbox_watch_field "$f" pid)"
  case "$pid" in ''|*[!0-9]*) return 1 ;; esac
  kill -0 "$pid" 2>/dev/null || return 1
  cwd="$(team_inbox_watch_field "$f" cwd)"
  if [ -z "$cwd" ]; then
    hb="$(team_inbox_watch_field "$f" heartbeat)"
    case "$hb" in ''|*[!0-9]*) return 1 ;; esac
    age=$(( $(team_epoch_sec) - hb ))
    [ "$age" -le "$(team_inbox_watch_stale)" ] || return 1
    return 0
  fi
  team_cwd_in_project "$cwd"
}

# <skip 文件> → 人话（reason 是闭集；未知 reason 原样给 detail —— 绝不丢信息）
team_inbox_watch_skip_text() {
  local f="$1" reason detail expect session
  reason="$(team_inbox_watch_field "$f" reason)"
  detail="$(team_inbox_watch_field "$f" detail)"
  expect="$(team_inbox_watch_field "$f" expect)"
  session="$(team_inbox_watch_field "$f" session)"
  case "$reason" in
    session-mismatch) printf '会话名不符（配置 TEAM_SESSION=%s，实际会话 %s）' "${expect:--}" "${session:--}" ;;
    no-tmux-target)  printf '进程里没有 tmux target（TMUX_PANE 缺失）' ;;
    *)                printf '%s' "${detail:-$reason}" ;;
  esac
}

# <target> → 该 target 的**活着的** skip 原因；没有 → 返回 1（无证据不开口）。
# 匹配规则有两条，因为事故的形状就是「会话名不符」：① target 逐字相同；② 同一个**窗口名**的
# session-mismatch 痕迹（配置说会话是 X，真实会话是 Y —— 检查方按配置算出来的 target 是 X:pm，
# 而扩展记的是 Y:pm；只认逐字相同就正好错过要修的那个形状）。痕迹的 cwd 必须在本项目内。
team_inbox_watch_skip_reason() {
  local target="${1:-}" f ft fw want_win reason
  [ -n "$target" ] || return 1
  want_win="${target##*:}"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    ft="$(team_inbox_watch_field "$f" target)"
    fw="$(team_inbox_watch_field "$f" window)"
    reason="$(team_inbox_watch_field "$f" reason)"
    if [ "$ft" != "$target" ]; then
      [ "$fw" = "$want_win" ] && [ "$reason" = "session-mismatch" ] || continue
    fi
    team_inbox_watch_skip_live "$f" || continue
    team_inbox_watch_skip_text "$f"
    return 0
  done < <(team_inbox_watch_skip_files)
  return 1
}

# M53 · watcher 降级（注册还在、`fs.watch` 注册失败）：与 `.skip` 同一证据规则（pid 活着 + cwd 在
# 本项目内），但它是**另一类**降级 —— `.reg` 仍在，路由不变（发送方继续写收件箱 spool），只有唤醒
# 退化为轮询。陈旧记录（pid 已死 / cwd 在外）不是证据，绝不报降级。
team_inbox_watch_degraded_files() { # → 每个 .degraded 一行（没有 → 无输出）
  local dir; dir="$(team_inbox_watch_dir)"
  [ -d "$dir" ] || return 0
  find "$dir" -maxdepth 1 -name '*.degraded' -type f 2>/dev/null | LC_ALL=C sort
}

team_inbox_watch_degraded_live() { # <degraded 文件> → 0 = 这条记录活着（写它的进程还活着且属于本项目）
  local f="$1" pid cwd hb age
  pid="$(team_inbox_watch_field "$f" pid)"
  case "$pid" in ''|*[!0-9]*) return 1 ;; esac
  kill -0 "$pid" 2>/dev/null || return 1
  cwd="$(team_inbox_watch_field "$f" cwd)"
  if [ -z "$cwd" ]; then
    hb="$(team_inbox_watch_field "$f" heartbeat)"
    case "$hb" in ''|*[!0-9]*) return 1 ;; esac
    age=$(( $(team_epoch_sec) - hb ))
    [ "$age" -le "$(team_inbox_watch_stale)" ] || return 1
    return 0
  fi
  team_cwd_in_project "$cwd"
}

# <target> → 该 target 的**活**降级记录的人话（errno / watches <used>/<max> / 轮询 / 修法）；没有 → 1。
# 这句话同时是 doctor / status / 面板的同一份措辞（面板只加固定前缀）。
team_inbox_watch_watcher_degraded_text() {
  local target="${1:-}" f ft errno watches
  [ -n "$target" ] || return 1
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    ft="$(team_inbox_watch_field "$f" target)"
    [ "$ft" = "$target" ] || continue
    team_inbox_watch_degraded_live "$f" || continue
    errno="$(team_inbox_watch_field "$f" errno)"
    watches="$(team_inbox_watch_field "$f" watches)"
    printf 'watcher 注册失败（errno=%s；watches %s）：唤醒退化为轮询，投递不中断；修法：抬高 fs.inotify.max_user_watches=524288（宿主 /etc/sysctl.d/；Syncthing 与 VSCode 是常见占用者）' \
      "${errno:--}" "${watches:--}"
    return 0
  done < <(team_inbox_watch_degraded_files)
  return 1
}

# M46 · 降级判定：<target> 没有活的注册时，能证明出原因就打印**短文本**并返回 0，否则返回 1。
# 两种证据：① 扩展留下的活 .skip（会话名不符 / …）；② 调用方告知 PM 进程已被证实是本项目的
# 内置 Pi（running:*）而注册缺失 —— 扩展没加载/启动早于扩展安装。内置 Pi 之外（自定义 PM CLI）
# 不适用这条 lane，绝不劝告。
team_inbox_watch_degraded_text() { # <target> [<pm-state>]
  local target="${1:-}" pmstate="${2:-}" reason
  [ -n "$target" ] || return 1
  # M53 先判「注册在、watcher 失败」：它比「没有注册」更精确，出路也不同（**不**退回粘贴路径）。
  if reason="$(team_inbox_watch_watcher_degraded_text "$target")"; then
    printf '%s' "$reason"
    return 0
  fi
  team_inbox_watch_route "$target" >/dev/null 2>&1 && return 1
  if reason="$(team_inbox_watch_skip_reason "$target")"; then
    printf '%s' "$reason"
    return 0
  fi
  [ -z "${TEAM_PM_CMD:-}${TEAM_PM_BIN:-}" ] || return 1
  [ -n "$pmstate" ] || pmstate="$(team_pm_state)"
  case "$pmstate" in
    running:*) printf 'PM 进程在跑但没有注册（扩展未加载 / 进程启动早于扩展安装）'; return 0 ;;
  esac
  return 1
}

# 完整告警行（status / digest / doctor / 面板共用一份措辞）。返回 1 = 没降级，不输出任何东西。
# M53：两类降级的出路不同 —— 注册在、watcher 失败时**不能说**「没有注册」/「重启进程」（注册就是活的），
# 只把同一份读者文本包上「投递通道降级」抬头；「没有注册」这条路的措辞逐字不变。
team_inbox_watch_degraded_line() { # [<target>] [<pm-state>]
  local target="${1:-$(team_pm_target)}" pmstate="${2:-}" text
  [ -n "$target" ] || return 1
  if text="$(team_inbox_watch_watcher_degraded_text "$target")"; then
    printf '本项目 PM 的投递通道降级：%s' "$text"
    return 0
  fi
  text="$(team_inbox_watch_degraded_text "$target" "$pmstate")" || return 1
  printf '本项目 PM 的投递通道降级：%s 没有 inbox-watch 注册（%s）→ 通知退回输入框粘贴慢路径；扩展在进程启动时加载，重启进程才会生效：%s up（或 %s resume）' \
    "$target" "$text" "${TEAM_CLI:-team}" "${TEAM_CLI:-team}"
  return 0
}


# P28/B6 · 预览有界（默认 700 字节）且**不切开多字节字符**。
# 为什么不能直接用 `cut -c1-700`：本机（GNU coreutils 9.10）上 `cut -c` 在 C 与 C.UTF-8 下都按
# **字节**裁，切在多字节字符中间时写出的 spool 行就不是合法 UTF-8（读者侧曾因此把 offset 推过文件
# 末尾，触发 2026-09-20 事故）。做法与面板 cmd-watch.sh 的收尾同一惯用法：按字节取前缀，再用
# `iconv -c` 丢弃不完整的尾部字节 —— 丢字节、绝不引入 U+FFFD；输出是合法 UTF-8 且不长于上限。
# 判据只用「输出」不看退出码：GNU iconv 即使丢掉了尾部半截序列也会以 1 退出（并已经在 stdout 上
# 给出合法前缀），所以 rc≠0 不能当成“iconv 不可用”。
team_inbox_watch_clip() { # <text> [<max-bytes=700>] → stdout
  local text="${1:-}" max="${2:-700}" cut clipped
  [ -n "$text" ] || return 0
  cut="$(printf '%s' "$text" | LC_ALL=C head -c "$max")"
  clipped="$(printf '%s' "$cut" | LC_ALL=C iconv -c -f UTF-8 -t UTF-8 2>/dev/null || true)"
  if [ -n "$clipped" ] || [ -z "$cut" ]; then printf '%s' "$clipped"; return 0; fi
  # iconv 不可用：退回「最后一个 ASCII 字节之前」——宁可短，也绝不写出非法 UTF-8
  printf '%s' "$cut" | LC_ALL=C sed 's/[^ -~]*$//'
}

# notice-fulltext-and-asks · 预览被剪时**每一层自己说出「剪了、剪了多少、原文在哪」**（design §4）。
# 标记是 spool 行的**第 7 个 Tab 字段**，不塞进 preview 字段：后者必须仍然是「≤ 界的最长整字符
# 前缀」（既有契约），把标记塞进去两边都不成立。老读者只看前 5–6 个字段（team-inbox-watch.ts
# 按 f[4]/f[5] 取）—— 多一个字段不炸，且**没有第 7 字段的旧行不得被当成「被剪了」**。
# `full=` 的取值顺序：durable 指向的收件箱文件（条目头部就是真相）→ 载荷里自带的 `full=`
# （knock 的载荷在扩展那一层被剪时就写了自己那个定位，它指向 worker 收件箱的那一行）。
# 两者都没有的形状是「durable=- 且载荷没带定位」（nudge、或短到扩展都没剪的敲门）：此时只写
# `<shown>/<total>`，不编造一个不存在的文件 —— 那份正文在发送方自己的日志里（唤醒文本的尾句点名了它）。
team_inbox_watch_cut_marker() { # <原载荷（已扁平）> <剪后的预览> <durable> → stdout（没剪 → 空）
  local payload="$1" preview="$2" durable="$3" total shown locator
  [ "$preview" != "$payload" ] || return 0
  total="$(printf '%s' "$payload" | LC_ALL=C wc -c | tr -d ' ')"
  shown="$(printf '%s' "$preview" | LC_ALL=C wc -c | tr -d ' ')"
  case "$total$shown" in *[!0-9]*|'') return 0 ;; esac
  locator=''
  if [ -n "$durable" ] && [ "$durable" != '-' ]; then
    locator="full=${TEAM_DOCS_DIR}/inbox/${durable}.md"
  else
    locator="$(printf '%s' "$payload" | tr ' ' '\n' | LC_ALL=C awk '/^full=/ { print; exit }')"
  fi
  printf 'truncated=preview:%s/%sB' "$shown" "$total"
  [ -n "$locator" ] && printf ' %s' "$locator"
  return 0
}

# 顺序不能反：spool 行存在 ⟹ 收件箱里已经有这条（唤醒不会指向空气）。
# durable 的判定（条目头部是契约，不靠正文逐字匹配 —— 重复的相同消息不会被误吞）：
#   inbox + inbox-written=1 → 发送方已经写过了（名字可能是 `-` ：它的记录在自家日志里，如 nudges.log）
#   inbox（无 written）　　→ 通道现在写（tag = kind），defer 语义在 pi 通道就是「这一刻写」
#   knock / nudge 无声明　 → `-`：敲门/叫醒本身就是唤醒，发送方的记录在别处（worker 收件箱 / nudges.log）
#   其它（say/draft/自写条目）→ 写进监视器的收件箱（默认必须可读，绝不让正文只活在指针里）
# 返回 0 = 已投递；1 = 投不出去（条目留在队列里重试，绝不假装投过）。
team_inbox_watch_deliver() { # <entry> <kind> <from> <key> <route-inbox> <payload> → 0 已投递 / 1 投不出去
  local e="$1" kind="$2" from="$3" key="$4" route_inbox="$5" payload="$6"
  local dir req_ib="" durable="-" preview clipped marker
  dir="$(team_inbox_watch_dir)"
  mkdir -p "$dir" || return 1
  req_ib="$(team_outbox_header "$e" inbox)"
  if [ "$(team_outbox_header "$e" inbox-written)" = "1" ]; then
    durable="${req_ib:--}"
  elif [ -n "$req_ib" ] && [ "$req_ib" != "-" ]; then
    team_inbox_append "$req_ib" "$kind" "$payload" || return 1
    durable="$req_ib"
  elif [ "$kind" = "knock" ] || [ "$kind" = "nudge" ]; then
    durable="-"
  else
    team_inbox_append "$route_inbox" "$kind" "$payload" || return 1
    durable="$route_inbox"
  fi
  preview="$(printf '%s' "$payload" | LC_ALL=C tr '\n\t' '  ' | LC_ALL=C sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]\{1,\}/ /g')"
  # 预览有界（700 字节）：spool 行保持小（并发 `>>` 的自追加写尽量落在一次 write 里；扩展侧还会按
  # TEAM_INBOX_WATCH_PREVIEW 再截一次字符数）。正文全文在收件箱/发送方日志里，不在这里。
  # P28/B6：按**字符**边界裁（`cut -c` 在任何 locale 下都按字节，会把多字节字符截半）。
  clipped="$(team_inbox_watch_clip "$preview" 700)"
  marker="$(team_inbox_watch_cut_marker "$preview" "$clipped" "$durable")"
  preview="$clipped"
  # P81：第 6 字段 = 发送方自己的 durable 记录名（outbox 条目名，与 state/outbox/delivered.log 的 name
  # 列同一个串）—— 接收方的唤醒文本与投递日志用它点名「这是哪一条」；老读者按 5 字段照读。
  # 第 7 字段 = 本层自己的截断标记（见 team_inbox_watch_cut_marker）；没剪就是空字段。
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$(team_epoch_ms)" "$kind" "${from:--}" "$durable" "$preview" "$(basename "$e")" "$marker" >> "$dir/$key.wake" || return 1
  return 0
}

# 陈旧 claim（进程被 kill 留下的空目录）回收
team_outbox_reap_claims() {
  find "$(team_outbox_dir)" -maxdepth 2 -name '*.claim' -type d -mmin +10 -exec rmdir {} + 2>/dev/null || true
}

team_outbox_claim() { mkdir "$1.claim" 2>/dev/null; }
team_outbox_release() { rmdir "$1.claim" 2>/dev/null || true; }

# 去重：同一个 key 在 排队/held/最近投递 里出现过 → 0
team_outbox_dedup_hit() { # <key> <window-sec>
  local key="${1:-}" win="${2:-20}" e f now line ts k
  [ -n "$key" ] || return 1
  while IFS= read -r e; do
    [ -n "$e" ] || continue
    [ "$(team_outbox_header "$e" dedup)" = "$key" ] && return 0
  done < <(team_outbox_entries)
  f="$(team_outbox_delivered_log)"
  [ -f "$f" ] || return 1
  now="$(team_epoch_sec)"
  while IFS=$'\t' read -r ts k _name _outcome; do
    [ "$k" = "$key" ] || continue
    case "$ts" in ''|*[!0-9]*) continue ;; esac
    [ $(( now - ts )) -le "$win" ] && return 0
  done < <(tail -n 200 "$f" 2>/dev/null || true)
  return 1
}

team_outbox_record_delivered() { # <entry> <dedup> <outcome>
  local k="${2:--}"
  printf '%s\t%s\t%s\t%s\n' "$(team_epoch_sec)" "$k" "$(basename "$1")" "$3" >> "$(team_outbox_delivered_log)"
}

# ---------------------------------------------------------------- 投递回执（P160 F1）
# 条目可以带一个 `meeting-ledger: <slug>\t<turn>\t<peer_proj>\t<intent>` 头（只有 kind=meeting-knock 会有）：
# 入队时不写共享区（`meeting` 规格的承诺），**真正投递确认后**在这里补记会议的敲门账本 ——
# 只写一次（写完后调用方紧接着删掉条目），发送者取条目自己的 `from:` 字段。
# 会议库不在（函数没被加载/目录没了）就什么都不写；回执绝不影响本次投递的结论。
team_outbox_record_delivery_receipt() { # <entry>
  local e="$1" kind="" line="" slug="" turn="" proj="" intent=""
  [ -n "$e" ] && [ -f "$e" ] || return 0
  [ "$(team_outbox_header "$e" kind)" = "meeting-knock" ] || return 0
  line="$(team_outbox_header "$e" meeting-ledger)"
  [ -n "$line" ] || return 0
  IFS=$'\t' read -r slug turn proj intent <<< "$line"
  [ -n "$slug" ] && [ -n "$turn" ] || return 0
  declare -F team_meeting_knock_ledger_record >/dev/null 2>&1 || return 0
  # 账本写不进去不能让一次**已经发生的投递**半途中断（那会让条目留下、下一次再投一遍）：
  # 记账失败只响亮地说出来，投递结论不变。
  if ! team_meeting_knock_ledger_record "$slug" "$turn" "$proj" "$(team_outbox_header "$e" from)" "$intent"; then
    team_outbox_note warn "outbox：会议敲门账本写不进去（$slug#$turn）—— 投递已完成，账本缺这一行"
  fi
  return 0
}

# ---------------------------------------------------------------- 投递阻碍诊断（delivery-truth D2）
# `state/outbox/diagnostics/<entry>.json` 记录**可信空框读**的连续计数与阻碍原因（design D2）：
#   schema / entry / target / observed_verdict / trust / consecutive_empty / first_observed /
#   last_observed / reason / durable_inbox / durable_text_path
# 写入者只有持有条目 claim 的那次评估（tmp+rename 原子）；观察者（list/status/digest/panel）
# 只读、绝不在这里加一次框读或发一个键。缺失/读不出的 sidecar = 未知（renders unavailable），
# **不是**「零阻碍」的证据；阻碍计数以 HOLDING.log 的 hold 原因为准，缺失 sidecar 也照数。
# 只读的 outbox 目录路径（观察者用：**绝不 mkdir** —— smoke §26-j 钉住「面板不许把 outbox/ 建出来」；
# team_outbox_dir() 会 mkdir，写命令用它，读命令只用这一对 _ro）。
team_outbox_dir_ro() { printf '%s\n' "$TEAM_STATE_DIR/outbox"; }
team_outbox_diag_dir_ro() { printf '%s\n' "$TEAM_STATE_DIR/outbox/diagnostics"; }

team_outbox_diag_dir() { team_outbox_diag_dir_ro; }
team_outbox_diag_file() { printf '%s\n' "$(team_outbox_diag_dir_ro)/$(basename "$1" .msg).json"; }

# 只读取值（字段不存在/文件坏 → 空；不报错、不建目录）
team_outbox_diag_field() { # <entry> <字段> → 字符串值
  local f; f="$(team_outbox_diag_file "$1")"
  [ -r "$f" ] || return 1
  sed -n 's/.*"'"$2"'": *"\([^"]*\)".*/\1/p' "$f" 2>/dev/null | head -1
}
team_outbox_diag_num() { # <entry> <字段> → 整数值
  local f; f="$(team_outbox_diag_file "$1")"
  [ -r "$f" ] || return 1
  sed -n 's/.*"'"$2"'": *\([0-9][0-9]*\).*/\1/p' "$f" 2>/dev/null | head -1
}
team_outbox_diag_available() { [ -r "$(team_outbox_diag_file "$1")" ]; }
team_outbox_diag_rm() { [ -n "${1:-}" ] && rm -f "$(team_outbox_diag_file "$1")" 2>/dev/null || true; }

# sidecar 的 durable 全文路径：条目头部的 inbox（写了/将写进 docs/team/inbox/<name>.md）；
# 没有 durable 收件人（knock/nudge）时就是条目文件自己（held 后也指那里）。
team_outbox_durable_path() { # <entry>
  local e="$1" ib
  ib="$(team_outbox_header "$e" inbox)"
  if [ -n "$ib" ] && [ "$ib" != "-" ]; then printf '%s\n' "$TEAM_DOCS_DIR/inbox/$ib.md"
  else printf '%s\n' "$e"; fi
}
team_outbox_durable_inbox() { # <entry> → 收件人名（无 → -）
  local ib; ib="$(team_outbox_header "$1" inbox)"
  if [ -n "$ib" ] && [ "$ib" != "-" ]; then printf '%s\n' "$ib"; else printf '%s\n' '-'; fi
}

_team_outbox_json_escape() { # <文本> → JSON 字符串转义（只有反斜杠/引号需要）
  printf '%s' "${1:-}" | LC_ALL=C sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

# 写 sidecar（原子；只应由持有 claim 的评估调用）。first_observed 从旧文件继承（若有）。
team_outbox_diag_write() { # <entry> <observed_verdict> <trust> <consecutive_empty> <reason>
  local e="$1" verdict="$2" trust="$3" count="$4" reason="$5"
  local d f t first last target inbox durable
  [ -f "$e" ] || return 0
  d="$(team_outbox_diag_dir)"; mkdir -p "$d" 2>/dev/null || return 0
  f="$(team_outbox_diag_file "$e")"
  target="$(team_outbox_header "$e" target)"
  inbox="$(team_outbox_durable_inbox "$e")"
  durable="$(team_outbox_durable_path "$e")"
  first="$(team_outbox_diag_field "$e" first_observed 2>/dev/null || true)"
  case "$first" in ''|*[!0-9T:-]*) first="$(team_timestamp)" ;; esac
  last="$(team_timestamp)"
  t="$f.tmp.$$"
  {
    printf '{\n'
    printf '  "schema": 1,\n'
    printf '  "entry": "%s",\n' "$(_team_outbox_json_escape "$(basename "$e")")"
    printf '  "target": "%s",\n' "$(_team_outbox_json_escape "$target")"
    printf '  "observed_verdict": "%s",\n' "$(_team_outbox_json_escape "$verdict")"
    printf '  "trust": "%s",\n' "$(_team_outbox_json_escape "$trust")"
    printf '  "consecutive_empty": %s,\n' "$(team_panel_num "$count" 2>/dev/null || printf '%s' "${count:-0}")"
    printf '  "first_observed": "%s",\n' "$(_team_outbox_json_escape "$first")"
    printf '  "last_observed": "%s",\n' "$(_team_outbox_json_escape "$last")"
    printf '  "reason": "%s",\n' "$(_team_outbox_json_escape "$reason")"
    printf '  "durable_inbox": "%s",\n' "$(_team_outbox_json_escape "$inbox")"
    printf '  "durable_text_path": "%s"\n' "$(_team_outbox_json_escape "$durable")"
    printf '}\n'
  } > "$t" 2>/dev/null && mv -f "$t" "$f" 2>/dev/null || rm -f "$t" 2>/dev/null
  return 0
}

# 一次**评估**的观察（唯一计数规则；入队/重试/tick/flush 都经 process_entry 走这里）：
#   EMPTY 且条目仍留在队列（无进展）→ 连续空读 +1；BUSY/working 读 → 清零（有草稿/在工作，
#   不是「空框投不出去」这个缺陷）；其它 verdict 不适用。 stdout = 新计数（不适用 → 空）。
# 并发安全：只有在自己的条目 claim 下调用；sidecar 是 tmp+rename。
team_outbox_observe() { # <entry> <EMPTY|BUSY> → 新计数
  local e="$1" v="$2" prev
  case "$v" in
    EMPTY)
      prev="$(team_outbox_diag_num "$e" consecutive_empty 2>/dev/null || true)"
      case "${prev:-}" in ''|*[!0-9]*) prev=0 ;; esac
      prev=$((prev + 1))
      team_outbox_diag_write "$e" EMPTY trusted "$prev" ""
      printf '%s\n' "$prev" ;;
    BUSY)
      team_outbox_diag_available "$e" || return 0
      team_outbox_diag_write "$e" BUSY trusted 0 ""
      printf '0\n' ;;
  esac
}

# 阻碍（impediment）的唯一定义：held 且 hold 原因属于闭集（geometry-untrusted / queue-stalled）。
# 只读条目 + HOLDING.log + sidecar；**绝不**读 pane、绝不排水（观察者契约）。
# 每行：<entry>\t<target>\t<reason>\t<last_observed|->\t<durable_text_path|->\t<diag:available|unavailable>
team_outbox_impediments() { _team_outbox_impediment_scan; }

# 唯一一份阻碍扫描（只读、不 mkdir、不看 pane、不排水）：
#   <entry>\t<target>\t<reason>\t<last_observed|->\t<durable_text_path|->\t<diagnostic:available|unavailable>
# list / status / digest / __panel-data 都从这里派生，避免四处各写一份「什么算阻碍」。
_team_outbox_impediment_scan() {
  local dir e base r t lo dp dg
  dir="$(team_outbox_dir_ro)"                   # 读路径：绝不 mkdir（观察者契约）
  [ -d "$dir/held" ] || return 0
  while IFS= read -r e; do
    [ -n "$e" ] && [ -f "$e" ] || continue
    base="$(basename "$e")"
    r="$(_team_outbox_hold_reason_ro "$e")"
    case "$r" in geometry-untrusted|queue-stalled) ;; *) continue ;; esac
    t="$(team_outbox_header "$e" target 2>/dev/null || true)"
    lo="$(team_outbox_diag_field "$e" last_observed 2>/dev/null || true)"
    dp="$(team_outbox_diag_field "$e" durable_text_path 2>/dev/null || true)"
    if team_outbox_diag_available "$e"; then dg=available; else dg=unavailable; fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$e" "${t:--}" "$r" "${lo:--}" "${dp:--}" "$dg"
  done < <(find "$dir/held" -maxdepth 1 -name '*.msg' -type f 2>/dev/null | LC_ALL=C sort)
  return 0
}
team_outbox_impeded_count() { team_outbox_impediments | grep -c . 2>/dev/null || true; }

# status/digest 共用的一份汇总：“<count> geometry-untrusted=<n> queue-stalled=<n>”
team_outbox_impeded_summary() {
  local e t r lo dp dg n=0 gu=0 qs=0
  while IFS=$'\t' read -r e t r lo dp dg; do
    [ -n "$e" ] || continue
    case "$r" in
      geometry-untrusted) gu=$((gu + 1)); n=$((n + 1)) ;;
      queue-stalled)      qs=$((qs + 1)); n=$((n + 1)) ;;
    esac
  done < <(_team_outbox_impediment_scan)
  printf '%s' "$n"
  [ "$gu" -gt 0 ] && printf ' geometry-untrusted=%s' "$gu"
  [ "$qs" -gt 0 ] && printf ' queue-stalled=%s' "$qs"
  printf '\n'
}

# 阻碍的恢复命令（同一份措辞给 say/notify/flush/list 用）。
team_outbox_recovery_hint() { # <reason>
  case "${1:-}" in
    geometry-untrusted) printf '%s outbox flush' "${TEAM_CLI:-team}" ;;
    queue-stalled)      printf '%s outbox flush' "${TEAM_CLI:-team}" ;;
    *)                  printf '%s outbox list' "${TEAM_CLI:-team}" ;;
  esac
}

# 掉队：条目移进 held/（保持同名 → FIFO 不变），HOLDING.log 记一行（含 hold 时刻与尝试次数）
team_outbox_hold() { # <entry> <reason> [--claimed]
  local e="$1" why="${2:--}" claimed="${3:-}" held attempts t base ib
  [ -f "$e" ] || return 0
  # 别的进程正在投它（claim 目录存在）时不动它：让那一轮走完，下一拍再处理
  if [ "$claimed" != "--claimed" ] && [ -d "$e.claim" ]; then return 0; fi
  held="$(team_outbox_held_dir)"
  base="$(basename "$e")"
  attempts="$(grep -c "name=$base " "$(team_outbox_holding_log)" 2>/dev/null || true)"
  case "$attempts" in ''|*[!0-9]*) attempts=0 ;; esac
  attempts=$((attempts + 1))
  t="$(team_outbox_header "$e" target)"
  if ! team_outbox_is_held "$e"; then
    # V7-F5：入队时选了「延迟写收件箱」（--inbox-defer）的条目，在第一次真正进 held/ 的时刻
    # 把 durable 记录落盘 —— 从此它确实是「投不出去、只活在队列里」的消息了（规格 R5）。
    ib="$(team_outbox_header "$e" inbox)"
    if [ -n "$ib" ] && [ "$ib" != "-" ] && [ -z "$(team_outbox_header "$e" inbox-written)" ]; then
      team_inbox_append "$ib" "queued" "$(team_outbox_payload "$e")"
    fi
    mv -f "$e" "$held/$base" 2>/dev/null || return 0
  fi
  printf '%s name=%s reason=%s held-since=%s attempts=%s target=%s\n' \
    "$(team_timestamp)" "$base" "$why" "$(team_timestamp)" "$attempts" "${t:--}" >> "$(team_outbox_holding_log)"
  return 0
}

# 入队。返回 0 = 写入（stdout 打印 entry 路径）；3 = 重复（stdout 打印 duplicate）
# 参数：--kind K --target T [--from F] [--dedup K] [--from-file FILE | --payload TEXT]
#        [--inbox AGENT]（入队时立即写 durable 收件箱行）
#        [--inbox-defer AGENT]（只记 destination；投递/进 held 那一刻才写）
#        [--inbox-written AGENT]（调用方**已经**写了 durable 行：只记 destination，绝不重复写）
team_outbox_enqueue() {
  local kind="" target="" from="-" dedup="" file="" payload="" payload_set=0 inbox="" inbox_defer="" inbox_written="" meeting_ledger=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --kind) kind="${2:?}"; shift 2 ;;
      --target) target="${2:?}"; shift 2 ;;
      --from) from="${2:?}"; shift 2 ;;
      --dedup) dedup="${2:?}"; shift 2 ;;
      --from-file) file="${2:?}"; shift 2 ;;
      --payload) payload="${2:-}"; payload_set=1; shift 2 ;;
      --inbox) inbox="${2:?}"; shift 2 ;;
      --inbox-defer) inbox_defer="${2:?}"; shift 2 ;;
      --inbox-written) inbox_written="${2:?}"; shift 2 ;;
      --meeting-ledger) meeting_ledger="${2:-}"; shift 2 ;;
      --durable) shift 2 ;;
      *) shift ;;
    esac
  done
  [ -n "$kind" ] && [ -n "$target" ] || team_die "outbox enqueue：需要 --kind 和 --target"
  if [ -n "$file" ]; then
    [ -f "$file" ] || team_die "outbox enqueue --from-file：文件不存在（$file）"
    payload="$(cat "$file")"
    payload_set=1
  fi
  [ "$payload_set" = "1" ] || team_die "outbox enqueue：需要 --from-file 或 --payload"
  [ -n "$(printf '%s' "$payload" | tr -d '[:space:]')" ] || team_die "outbox enqueue：payload 不能是空白"

  local dir; dir="$(team_outbox_dir)"
  if [ -n "$dedup" ] && team_outbox_dedup_hit "$dedup" "$(team_dedup_sec)"; then
    printf 'duplicate\n'
    return 3
  fi
  # durable 记录先落盘：条目可以在 TTL 之后被 hold，但消息本身绝不能只活在队列里。
  # V7-F5：--inbox 立即写（调用方已知这条消息要排队）；--inbox-defer 只记 inbox: 头，
  # 等条目真的进 held/ 那一刻才由 team_outbox_hold 落盘 —— 已确认送达的消息不写收件箱，
  # 不制造「自己叫醒自己」的假待办。
  [ -n "$inbox" ] && team_inbox_append "$inbox" "queued" "$payload"

  team_outbox_lock || team_die "outbox enqueue：拿不到队列锁（$dir/.lock）"
  local ms seq name tmp i
  ms="$(team_epoch_ms)"
  seq=0
  name=""
  for i in $(seq 1 200); do
    seq=$((seq + 1))
    name="$(printf '%s-%04d-%s.msg' "$ms" "$seq" "$(printf '%s' "$target" | tr -c 'A-Za-z0-9._:-' '_')")"
    [ -e "$dir/$name" ] || break
  done
  tmp="$dir/.$name.tmp"
  {
    printf 'kind: %s\n' "$kind"
    printf 'target: %s\n' "$target"
    printf 'from: %s\n' "$from"
    printf 'created: %s\n' "$(team_timestamp)"
    printf 'dedup: %s\n' "${dedup:--}"
    # P160 F1：投递回执（只有会议敲门会带）—— 入队时不写共享区，投递确认后由
    # team_outbox_record_delivery_receipt 补记；头部里是 tab 分隔的 <slug> <turn> <peer_proj> <intent>。
    if [ -n "$meeting_ledger" ]; then printf 'meeting-ledger: %s\n' "$meeting_ledger"; fi
    if [ -n "$inbox" ]; then
      printf 'inbox: %s\n' "$inbox"
      printf 'inbox-written: 1\n'
    elif [ -n "$inbox_written" ]; then
      # 调用方已经写了 durable 行（team notify / team-notify 扩展）：只记 destination + 已写标记
      printf 'inbox: %s\n' "$inbox_written"
      printf 'inbox-written: 1\n'
    elif [ -n "$inbox_defer" ]; then
      printf 'inbox: %s\n' "$inbox_defer"
    fi
    printf -- '---\n'
    printf '%s\n' "$payload"
  } > "$tmp" || { team_outbox_unlock; team_die "outbox enqueue：写临时文件失败（$tmp）"; }
  mv -f "$tmp" "$dir/$name" || { team_outbox_unlock; team_die "outbox enqueue：rename 失败（$dir/$name）"; }
  team_outbox_unlock

  # 上限（TEAM_OUTBOX_MAX，默认 200）：超了就把**最老**的活动条目升级成 held（cap 事件必须可见）
  local max oldest
  max="$(team_outbox_max)"
  while [ "$(team_outbox_active_count)" -gt "$max" ]; do
    oldest="$(team_outbox_active_entries | head -1)"
    [ -n "$oldest" ] || break
    team_outbox_hold "$oldest" "cap"
    team_warn "outbox 超过上限 TEAM_OUTBOX_MAX=$max：最老的条目转入 held/（$(basename "$oldest")）"
  done
  printf '%s\n' "$dir/$name"
  return 0
}

# 强制投递（--now）：故意重建今天的行为（往有草稿的框里打字），但留一条审计
team_outbox_force_log() { # <target> <kind> <from> <entry>
  printf '%s kind=%s from=%s target=%s entry=%s\n' "$(team_timestamp)" "$2" "$3" "$1" \
    "$(basename "${4:-none}")" >> "$(team_outbox_forced_log)"
}

# ---------------------------------------------------------------- 排水（唯一的投递路径）
# 处理一个条目。设置 TEAM_OUTBOX_RESULT=delivered|held|queued|busy|skip|offline
team_outbox_note() { # <ok|warn|plain> <文本>：--quiet 时整段静音（警告也走 stdout，才能被 quiet 压住）
  [ "${TEAM_OUTBOX_QUIET:-0}" = "1" ] && return 0
  case "${1:-plain}" in
    ok)   shift; team_ok "$*" ;;
    warn) shift; team_warn "$*" ;;
    *)    shift; printf '%s\n' "$*" ;;
  esac
}

team_outbox_process_entry() { # <entry> [--now] [--no-verify] [--watch-only]
  local e="$1"; shift
  local now=0 noverify=0 watch_only=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --now) now=1; shift ;;
      --no-verify) noverify=1; shift ;;
      # P393 · 私有的一次性模式（只有「已选中监视通道的默认 say」会传）：本次只走监视通道；
      # 路由消失/持久化失败就留下条目，绝不换道去打字。不进队头、不持久化、不影响后续普通排水。
      --watch-only) watch_only=1; shift ;;
      *) shift ;;
    esac
  done
  TEAM_OUTBOX_RESULT="skip"
  TEAM_OUTBOX_CHANNEL=""                # "watch" = pi 收件箱监视通道；空 = 粘贴路径
  TEAM_OUTBOX_IMPEDED=""                # geometry-untrusted / queue-stalled（本次评估产生的阻碍）
  local target kind from dedup age ttl payload v rc=0 resume=0 route
  target="$(team_outbox_header "$e" target)"
  kind="$(team_outbox_header "$e" kind)"
  from="$(team_outbox_header "$e" from)"
  dedup="$(team_outbox_header "$e" dedup)"
  [ -n "$target" ] || { team_outbox_hold "$e" "no-target"; TEAM_OUTBOX_RESULT="held"; return 0; }
  team_outbox_claim "$e" || return 0            # 并发的另一个排水已经在投它

  # V7-F3 跳投递去重：draft-raced（以及 M17 的 draft-raced-left / draft-raced-retracted）/ unconfirmed
  # 的条目 = payload 已经进过人的框一次（可能随人的提交到了 agent——unconfirmed 是 Enter 被吞后框里卡着我们
  # 的 payload，人随后自己的 Enter 就把它提交了，下一次排水再贴一遍就是同一 payload 到两遍：V8-F4c）。
  # 它们是**终态**：留在 held/ 可见，durable 副本在收件箱；要重发请显式再 say/draft send，要丢弃用 outbox drop。
  if team_outbox_is_held "$e"; then
    case "$(team_outbox_hold_reason "$e")" in
      draft-raced|draft-raced-*|unconfirmed)
        team_outbox_note warn "outbox：$(basename "$e") 是 $(team_outbox_hold_reason "$e") 终态（payload 已进过人的框一次，绝不重复粘贴）→ 留在 held/"
        TEAM_OUTBOX_RESULT="terminal"
        team_outbox_release "$e"
        return 0 ;;
    esac
  fi

  # delivery-truth D2 · 阻碍 hold（geometry-untrusted / queue-stalled）是**可见的停靠点**：
  # tick / 发送方排水不自动重试（否则 held 原因每个 tick 都会消失），只有人显式 `outbox flush`
  # （TEAM_OUTBOX_RETRY_IMPEDED=1）才重试。终态（draft-raced* / unconfirmed）在上面已拦，任何
  # 情况下都不重试。
  if team_outbox_is_held "$e"; then
    case "$(team_outbox_hold_reason "$e")" in
      geometry-untrusted|queue-stalled)
        if [ "${TEAM_OUTBOX_RETRY_IMPEDED:-0}" != "1" ]; then
          TEAM_OUTBOX_RESULT="held"
          team_outbox_release "$e"
          return 0
        fi ;;
    esac
  fi

  payload="$(team_outbox_payload "$e")"

  # M30 · pi 通道：目标是装了 inbox-watch 扩展的 pi 会话 → 只写收件箱 + spool 指针，**不碰输入框**。
  # 放在 --now 之前：--now 是人的显式逃生门（故意重建旧行为），pi 通道不吃它。
  if [ "$now" != "1" ] && route="$(team_inbox_watch_route "$target")"; then
    local rkey rib
    rkey="${route%%$'\t'*}"; rib="${route#*$'\t'}"
    if team_inbox_watch_deliver "$e" "$kind" "$from" "$rkey" "$rib" "$payload"; then
      team_outbox_record_delivery_receipt "$e"
      rm -f "$e"
      team_outbox_diag_rm "$e"
      team_outbox_record_delivered "$e" "$dedup" "watch"
      team_outbox_note ok "outbox：已投递（pi 监视通道）$(basename "$e") → ${rib}.md（输入框零按键）"
      team_outbox_release "$e"
      TEAM_OUTBOX_CHANNEL="watch"
      TEAM_OUTBOX_RESULT="delivered"
      return 0
    fi
    team_outbox_note warn "outbox：$(basename "$e") pi 通道投递失败（收件箱写不进去）→ 留在队列重试"
    team_outbox_release "$e"
    TEAM_OUTBOX_CHANNEL="watch-pending"
    TEAM_OUTBOX_RESULT="queued"
    return 0
  fi

  # P393：已选中的监视通道本次不可用（路由已消失）—— 条目留在队列、零按键；
  # 不落到下面的 EMPTY/BUSY 守卫，也不走 forced。后续普通排水仍是原来的受守卫排水。
  if [ "$watch_only" = "1" ]; then
    team_outbox_note warn "outbox：$(basename "$e") 已选中的监视通道路由已消失 → 留在队列（本次不打字）"
    team_outbox_release "$e"
    TEAM_OUTBOX_CHANNEL="watch-pending"
    TEAM_OUTBOX_RESULT="queued"
    return 0
  fi

  age="$(team_entry_age_sec "$e")"; ttl="$(team_defer_ttl)"


  # stall-timeout（V9-B6）是**可恢复的**：payload 已进框但没按 Enter（渲染停顿超过等待上限）。
  # 下次排水只补 Enter（--resume：框里恰好只有它时继续，绝不重贴）；条件不满足就留在 held/。
  # 必须在 verdict/BUSY 分支之前算好：BUSY 的 resume 分支要看它决定「继续投」还是「留在 held/」。
  if team_outbox_is_held "$e" && [ "$(team_outbox_hold_reason "$e")" = "stall-timeout" ]; then resume=1; fi

  if [ "$now" = "1" ]; then
    team_outbox_force_log "$target" "$kind" "$from" "$e"
    team_warn "--now：跳过守卫，直接往 $target 打字（今天的旧行为，已记入 outbox/forced.log）"
    team_tmux_type_payload "$target" "$(team_deliver_text "$target" "$payload")" 2>/dev/null || true
    tmux send-keys -t "$target" Enter 2>/dev/null || true
    team_outbox_record_delivery_receipt "$e"
    rm -f "$e"
    team_outbox_diag_rm "$e"
    team_outbox_record_delivered "$e" "$dedup" "forced"
    team_outbox_release "$e"
    team_outbox_note ok "outbox：--now 已投递 $(basename "$e") → $target"
    TEAM_OUTBOX_RESULT="delivered"
    return 0
  fi

  v="$(team_delivery_verdict "$target")"
  case "$v" in
    NOPANE|SHELL)
      # 目标不在跑：不投、不删。TTL 到了就 hold（消息的 durable 记录早就写了）
      if [ "$age" -ge "$ttl" ]; then
        team_outbox_hold "$e" "expired-$(printf '%s' "$v" | tr 'A-Z' 'a-z')" --claimed
        team_outbox_note warn "outbox：$(basename "$e") 目标不可投递（$v）且超过 TTL=$(team_defer_ttl)s → held/"
        TEAM_OUTBOX_RESULT="held"
      else
        TEAM_OUTBOX_RESULT="offline"
      fi
      team_outbox_release "$e"
      return 0 ;;
    BUSY)
      # stall-timeout 的重试（resume）：框里应当是我们的折叠占位符——不进这个分支的
      # 「有别人的草稿」处理，交给下面的投递路径（它自己用 holds_only 判框里是不是我们）。
      if [ "$resume" != "1" ]; then
        # 有草稿 / 正在工作 = 不是「可信空框却投不出去」这个缺陷：连续空读计数清零
        # （规格：a later busy/working read resets the consecutive-empty count）。
        team_outbox_observe "$e" BUSY >/dev/null
        if [ "$age" -ge "$ttl" ]; then
          team_outbox_hold "$e" "expired-ttl" --claimed
          team_outbox_note warn "outbox：$(basename "$e") 输入框一直有草稿且超过 TTL=$(team_defer_ttl)s → held/"
          TEAM_OUTBOX_RESULT="held"
        else
          TEAM_OUTBOX_RESULT="busy"
        fi
        team_outbox_release "$e"
        return 0
      fi ;;
    UNTRUSTED)
      # delivery-truth D1/D2：识别出 Pi 但支持布局几何冲突 —— 一个键都不发、不给人扣「有草稿」
      # 的帽子，立即终态化这条**从未碰过框**的消息：durable 副本 + held/geometry-untrusted +
      # 非零退出（可恢复：几何回到可信后 `outbox flush` 重试）。
      team_outbox_diag_write "$e" "-" untrusted 0 "geometry-untrusted"
      local _durable; _durable="$(team_outbox_durable_path "$e")"   # 在 hold 挪走文件**之前**取
      team_outbox_hold "$e" "geometry-untrusted" --claimed
      team_outbox_note warn "outbox：$(basename "$e") 识别出 Pi 但支持布局几何冲突（$target）→ held/geometry-untrusted：一个键都没发；durable 全文：$_durable；恢复：$(team_outbox_recovery_hint geometry-untrusted)"
      TEAM_OUTBOX_IMPEDED="geometry-untrusted"
      team_outbox_release "$e"
      TEAM_OUTBOX_RESULT="held"
      return 0 ;;
  esac

  # EMPTY（或 UNKNOWN = 按今天的行为投递）
  if [ "$v" = "UNKNOWN" ]; then
    team_tmux_deliver "$target" "$payload" --assume-free --no-verify || rc=$?
  elif [ "$noverify" = "1" ]; then
    team_tmux_deliver "$target" "$payload" --no-verify || rc=$?
  elif [ "$resume" = "1" ]; then
    team_tmux_deliver "$target" "$payload" --resume || rc=$?
  else
    team_tmux_deliver "$target" "$payload" || rc=$?
  fi
  case "$rc" in
    0)
      team_outbox_record_delivery_receipt "$e"
      rm -f "$e"
      team_outbox_diag_rm "$e"
      team_outbox_record_delivered "$e" "$dedup" "delivered"
      team_outbox_note ok "outbox：已投递 $(basename "$e") → $target"
      TEAM_OUTBOX_RESULT="delivered" ;;
    2)
      if [ "$resume" = "1" ]; then
        # stall-timeout 重试时框里不只有我们的 payload（人上手了/形状变了）→ 不投，留在 held/
        team_outbox_note warn "outbox：$(basename "$e") stall-timeout 重试：框里不只有我们的 payload → 留在 held/ 等人工核实"
        TEAM_OUTBOX_RESULT="held"
      else
        # 打字前又变忙了：一个键都没发，留在队列里（不是 held）
        team_outbox_note warn "outbox：$(basename "$e") 的目标在打字前又变成有草稿 → 留在队列"
        TEAM_OUTBOX_RESULT="busy"
      fi ;;
    3)
      team_outbox_hold "$e" "draft-raced-left" --claimed
      team_outbox_note warn "outbox：$(basename "$e") 打字期间有草稿介入（没有按 Enter，框里已有人的内容，未动）→ held/"
      TEAM_OUTBOX_RESULT="held" ;;
    7)
      # M17：复检失败但框里只有我们的内容（或只剩我们的半成品帧）——已收回，框里没有残留。
      # 收回同样是终态：payload 进过框一次，人自己的 Enter 可能在收回前提交过它（或收回的键序与人的
      # 按键交错），自动重贴有双发风险。
      team_outbox_hold "$e" "draft-raced-retracted" --claimed
      team_outbox_note warn "outbox：$(basename "$e") 复检失败后已收回框里的 payload（没有按 Enter，框里无残留）→ held/"
      TEAM_OUTBOX_RESULT="held" ;;
    1)
      # 投递未确认：payload 已经进过框一次（粘贴发生了），人之后的 Enter 可能已把它提交——再自动
      # 重贴就是第二次投递（V8-F4c）。规格逐字要求立即进 held/（V8-F4b：不能等 TTL），且与
      # draft-raced 同为终态（排水永不重贴，flush --now 也不例外）。
      team_outbox_hold "$e" "unconfirmed" --claimed
      team_outbox_note warn "outbox：$(basename "$e") 投递未确认（payload 已进框一次，终态，绝不重贴）→ held/"
      TEAM_OUTBOX_RESULT="held" ;;
    4)
      # 打字本身就失败（粘贴没落上）：payload 没碰过框，留在队列里重试是安全的
      team_outbox_note warn "outbox：$(basename "$e") 打字失败（粘贴没落上）→ 留在队列重试"
      TEAM_OUTBOX_RESULT="queued" ;;
    5)
      # V9-B6：渲染停顿超过等待上限——payload 已进框一次、Enter 没发。不是竞态，**不是终态**：
      # 原因记 stall-timeout，下个排水周期用 --resume 只补 Enter（绝不重贴）。
      team_outbox_hold "$e" "stall-timeout" --claimed
      team_outbox_note warn "outbox：$(basename "$e") 渲染停顿超过等待上限（payload 已进框、未发 Enter）→ held/（stall-timeout，下次排水只补 Enter）"
      TEAM_OUTBOX_RESULT="held" ;;
    6)
      # V9-B6 的 resume 失败分支：payload 已经不在框里（可能随人的 Enter 提交了）。
      # 绝不重贴（V8-F4c）——留在 held/ 可见，由人核实后 drop 或重发。
      team_outbox_note warn "outbox：$(basename "$e") stall-timeout 重试时 payload 已不在框里（可能已提交）→ 不再重贴，留在 held/ 等人工核实"
      TEAM_OUTBOX_RESULT="held" ;;
    *)
      if [ "$age" -ge "$ttl" ]; then
        team_outbox_hold "$e" "unconfirmed" --claimed
        team_outbox_note warn "outbox：$(basename "$e") 投递未确认且超过 TTL → held/"
        TEAM_OUTBOX_RESULT="held"
      else
        team_outbox_note warn "outbox：$(basename "$e") 投递未确认 → 留在队列重试"
        TEAM_OUTBOX_RESULT="queued"
      fi ;;
  esac
  # delivery-truth D2 · 「可信空框 + 无进展」的连续计数（唯一规则）：只在这次评估读的是可信 EMPTY
  # 且条目仍留在队列时 +1；打字前复检看到真草稿（rc 2 → busy）时清零。第三条 → held/queue-stalled
  # （可见结论 + 恢复命令 + 非零退出），payload 与不可变头部一个字都不改。
  if [ "$v" = "EMPTY" ] && [ "$resume" != "1" ]; then
    case "$TEAM_OUTBOX_RESULT" in
      queued)
        local n; n="$(team_outbox_observe "$e" EMPTY)"
        case "${n:-}" in ''|*[!0-9]*) n=0 ;; esac
        if [ "$n" -ge 3 ]; then
          local _durable; _durable="$(team_outbox_durable_path "$e")"   # 在 hold 挪走文件**之前**取
          team_outbox_diag_write "$e" EMPTY trusted "$n" "queue-stalled"
          team_outbox_hold "$e" "queue-stalled" --claimed
          team_outbox_note warn "outbox：$(basename "$e") 连续 $n 次可信空框评估都在队列里没有进展 → held/queue-stalled（durable 全文：$_durable；恢复：$(team_outbox_recovery_hint queue-stalled)）"
          TEAM_OUTBOX_IMPEDED="queue-stalled"
          TEAM_OUTBOX_RESULT="held"
        fi ;;
      busy) team_outbox_observe "$e" BUSY >/dev/null ;;
    esac
  fi
  team_outbox_release "$e"
  return 0
}

# 排水：所有调用者唯一入口（sender 的有界重试 / watchdog 一拍一次 / team outbox flush）
# --retry-impeded（只有 `outbox flush` 传）：让 geometry-untrusted / queue-stalled 的 held 条目
# 用当下的几何重试一次（人的恢复动作）；默认 tick/发送方不重试，阻碍停靠点保持可见。
team_outbox_drain() { # [--now] [--quiet] [--max N] [--retry-impeded]
  local now=0 quiet=0 max=0 retry_impeded=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --now) now=1; shift ;;
      --quiet) quiet=1; shift ;;
      --max) max="${2:?}"; shift 2 ;;
      --retry-impeded) retry_impeded=1; shift ;;
      *) shift ;;
    esac
  done
  team_outbox_reap_claims
  team_outbox_sweep_residue   # M46：先把「残留已清」的事实记下来（只读；不碰任何框）
  TEAM_OUTBOX_QUIET=$quiet
  TEAM_OUTBOX_RETRY_IMPEDED=$retry_impeded
  local e n=0 delivered=0 held=0 impeded=0 imp_reason=""
  while IFS= read -r e; do
    [ -n "$e" ] || continue
    [ -f "$e" ] || continue
    n=$((n + 1))
    [ "$max" -gt 0 ] && [ "$n" -gt "$max" ] && break
    if [ "$now" = "1" ]; then
      team_outbox_process_entry "$e" --now
    else
      team_outbox_process_entry "$e"
    fi
    case "$TEAM_OUTBOX_RESULT" in
      delivered) delivered=$((delivered + 1)) ;;
      held)      held=$((held + 1)) ;;
    esac
    if [ -n "${TEAM_OUTBOX_IMPEDED:-}" ]; then
      impeded=$((impeded + 1))
      imp_reason="$TEAM_OUTBOX_IMPEDED"
    fi
  done < <(team_outbox_entries)
  TEAM_OUTBOX_LAST_DELIVERED="$delivered"
  TEAM_OUTBOX_LAST_IMPEDED="$impeded"
  TEAM_OUTBOX_LAST_IMPEDED_REASON="$imp_reason"
  [ "$delivered" -gt 0 ] && team_outbox_note ok "outbox：投递 $delivered 条"
  [ "$impeded" -gt 0 ] && team_outbox_note warn "outbox：$impeded 条被阻碍（${imp_reason}）→ held/：原因与 durable 副本见 $TEAM_CLI outbox list；恢复：$(team_outbox_recovery_hint "$imp_reason")"
  return 0
}

# ---------------------------------------------------------------- 守卫 + 队列的对外入口
# 所有「往 TUI 输入框打字」的发送方都走这里。设置 TEAM_SEND_OUTCOME：
#   delivered（已确认送达）｜watched（pi 监视通道：已写收件箱 + 唤醒指针，输入框零按键）｜queued（进队列了）
#   ｜held（阻碍 hold：geometry-untrusted / queue-stalled，返回非 0）
#   ｜forced（--now 或 kind=say 的默认直投：一次尝试，不是回执）
#   ｜offline-handled（say 的直投前检查已把消息落收件箱并解释原因）
#   ｜persist-failed（已选监视通道但队列条目写不进去：非零持久化错误）
#   ｜unknown-sent｜unknown-failed｜offline｜duplicate
team_send_guarded() { # <target> <payload> <kind> [--from F] [--dedup K] [--inbox A] [--inbox-written A] [--now] [--no-verify] [--meeting-ledger V]
  local target="$1" payload="$2" kind="$3"; shift 3
  local from="-" dedup="" inbox="" inbox_written="" now=0 noverify=0 queue_offline=0 meeting_ledger=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --from) from="${2:-}"; shift 2 ;;
      --dedup) dedup="${2:-}"; shift 2 ;;
      --inbox) inbox="${2:-}"; shift 2 ;;
      --inbox-written) inbox_written="${2:-}"; shift 2 ;;
      --now) now=1; shift ;;
      --no-verify) noverify=1; shift ;;
      --queue-offline) queue_offline=1; shift ;;
      --meeting-ledger) meeting_ledger="${2:-}"; shift 2 ;;
      *) shift ;;
    esac
  done
  TEAM_SEND_OUTCOME=""
  TEAM_SEND_ENTRY=""
  TEAM_SEND_REASON=""
  TEAM_SEND_PRE_HANDOFF=""
  local entry="" rc=0 v="" watch_route="" default_direct=0 watch_only=0

  # M30 · pi 通道：目标装了 inbox-watch 扩展（活的注册）→ 不查输入框、不判 SHELL/NOPANE
  # （那些问题问的是「能不能打字」；pi 通道根本不打字），直接入队，投递由 process_entry 走收件箱 + spool。
  # P393：这一次查询同时就是 fresh `kind=say` 的路由选择（watch 优先）。
  [ "$now" = "1" ] || watch_route="$(team_inbox_watch_route "$target" 2>/dev/null || true)"

  # P393 · 默认 say = 先 watch、没有可用 watcher 才走旧 forced 动作。
  # 意图只由**这次发送**的 kind=say 解释（不是新的 flag，也不进入队头/排水）：
  # team_outbox_process_entry 不按 kind 强制，所以后续普通排水仍是受守卫的排水。
  # 目标资格检查（窗口/死 pane/空提示符）在决定直投的这一刻、按键之前做（team_say_prepare_direct）。
  if [ "$kind" = "say" ] && [ "$now" != "1" ] && [ -n "$inbox" ]; then
    if [ -z "$watch_route" ]; then
      local prep=0
      team_say_prepare_direct "$inbox" "$target" "$payload" || prep=$?
      case "$prep" in
        0) default_direct=1 ;;
        *) # 已经离线处理完（收件箱已写、原因已打印）：不重复追加、不打字
           TEAM_SEND_OUTCOME="offline-handled"
           return 0 ;;
      esac
    else
      watch_only=1            # 已选中监视通道：这次即时处理只走监视通道，路由/持久化失败不换道
    fi
  fi

  if [ "$now" = "1" ] || [ "$default_direct" = "1" ]; then
    team_outbox_force_log "$target" "$kind" "$from"
    if [ "$now" = "1" ]; then
      team_warn "--now：跳过守卫，直接往 $target 打字（今天的旧行为，已记入 outbox/forced.log）"
    else
      # 只由 kind=say 的默认直投走到这里：决不展示已退休的 flag，也不声称已确认送达。
      team_warn "say：没有可用的监视通道，直接往 $target 打字（立即尝试，未确认模型接收；已记入 outbox/forced.log）"
    fi
    local before="" i after="" text
    text="$(team_deliver_text "$target" "$payload")"
    [ "$noverify" = "1" ] || before="$(team_pane_snapshot "$target")"
    team_tmux_type_payload "$target" "$text" || true
    tmux send-keys -t "$target" Enter 2>/dev/null || true
    if [ "$noverify" != "1" ]; then
      for i in 1 2 3 4; do
        sleep 0.3
        after="$(team_pane_snapshot "$target")"
        [ "$after" != "$before" ] && break
        [ "$i" = "2" ] && tmux send-keys -t "$target" Enter 2>/dev/null || true
      done
    fi
    TEAM_SEND_OUTCOME="forced"
    return 0
  fi

  # 入队的参数只构造一次：离线也排队（--queue-offline）和正常路径共用同一份参数
  local enq=(--kind "$kind" --target "$target" --from "$from")
  [ -n "$dedup" ] && enq+=(--dedup "$dedup")
  [ -n "$meeting_ledger" ] && enq+=(--meeting-ledger "$meeting_ledger")
  # --inbox-written 是「调用方已经写过 durable 行」的声明：优先于 --inbox（否则会重复写一行）
  if [ -n "$inbox_written" ]; then enq+=(--inbox-written "$inbox_written")
  elif [ -n "$inbox" ]; then enq+=(--inbox "$inbox"); fi
  enq+=(--payload "$payload")

  # M30 · pi 通道：见上面的路由选择（watch_route 已在进入时查询过；显式 --now 不查）
  if [ -n "$watch_route" ]; then
    v=""                      # pi 通道：不打字，就不需要判 SHELL/NOPANE/BUSY
  else
    v="$(team_delivery_verdict "$target")"
    case "$v" in
      SHELL|NOPANE)
        if [ "$queue_offline" = "1" ]; then
          # 目标没在跑，但消息是人的（草稿/敲门）：排队等它回来，同时落 durable 记录
          entry="$(team_outbox_enqueue "${enq[@]}")" || true
          if [ -n "$entry" ] && [ -f "$entry" ]; then
            TEAM_SEND_OUTCOME="queued"
          else
            TEAM_SEND_OUTCOME="offline"
          fi
          return 0
        fi
        TEAM_SEND_OUTCOME="offline"
        TEAM_SEND_PRE_HANDOFF="$v" # Only this branch proves no enqueue or submission was attempted.
        return 1 ;;
      UNKNOWN)
        # 形状未知：按今天的行为投递（一次警告），队列里不留条目 —— 守卫没有证据，就不假装有
        team_tmux_deliver "$target" "$payload" --assume-free --no-verify || rc=$?
        if [ "$rc" = "0" ]; then TEAM_SEND_OUTCOME="unknown-sent"; return 0; fi
        TEAM_SEND_OUTCOME="unknown-failed"
        return 1 ;;
    esac
  fi

  # EMPTY 或 BUSY 都先入队，再接一次有界排水：忙 → 留在队列报 queued；空 → 立刻投递报 delivered。
  # V7-F5：入队时已知要排队（BUSY）才立即写收件箱 durable 行；EMPTY 是「试着立刻投」，
  # 用 --inbox-defer —— 已确认送达就不写收件箱（不制造假待办）；真进了 held/ 再落盘。
  # M30：pi 通道走同一条 defer —— durable 收件箱行由投递那一刻写（tag = kind），一次都不重。
  if { [ "$v" = "EMPTY" ] || [ -n "$watch_route" ]; } && [ -n "$inbox" ] && [ -z "$inbox_written" ]; then
    local enq_defer=(--kind "$kind" --target "$target" --from "$from" --inbox-defer "$inbox")
    [ -n "$dedup" ] && enq_defer+=(--dedup "$dedup")
    [ -n "$meeting_ledger" ] && enq_defer+=(--meeting-ledger "$meeting_ledger")
    enq_defer+=(--payload "$payload")
    enq=("${enq_defer[@]}")
  fi
  entry="$(team_outbox_enqueue "${enq[@]}")" || rc=$?
  if [ "$rc" = "3" ]; then
    TEAM_SEND_OUTCOME="duplicate"
    return 0
  fi
  [ -n "$entry" ] && [ -f "$entry" ] || {
    # P393：已选中监视通道却连队列条目都建不起来 = 真实持久化失败。不许报 offline（那不是离线）、
    # 不许报 queued/收件箱成功，也不许因此改成盲直投 —— 调用方保持这个非零错误。
    if [ -n "$watch_route" ]; then
      TEAM_SEND_OUTCOME="persist-failed"
      return 1
    fi
    TEAM_SEND_OUTCOME="offline"; return 1; }
  TEAM_SEND_ENTRY="$entry"
  local pa=()
  [ "$watch_only" = "1" ] && pa+=(--watch-only)
  [ "$noverify" = "1" ] && pa+=(--no-verify)
  team_outbox_process_entry "$entry" ${pa[@]+"${pa[@]}"}
  case "$TEAM_OUTBOX_RESULT" in
    delivered)
      if [ "$TEAM_OUTBOX_CHANNEL" = "watch" ]; then TEAM_SEND_OUTCOME="watched"
      else TEAM_SEND_OUTCOME="delivered"; fi ;;
    held)
      # delivery-truth D2：阻碍 hold（geometry-untrusted / queue-stalled）不是一个「已排队」的
      # 好消息 —— 调用方必须报 held + 原因 + 恢复命令并非零退出；不是阻碍的 held 仍按 queued 语义。
      if [ -n "${TEAM_OUTBOX_IMPEDED:-}" ]; then
        TEAM_SEND_OUTCOME="held"
        TEAM_SEND_REASON="$TEAM_OUTBOX_IMPEDED"
        return 1
      fi
      TEAM_SEND_OUTCOME="queued" ;;
    *)
      TEAM_SEND_OUTCOME="queued"
      # P393：监视通道在这次即时处理里没走完（路由消失/收件箱写不进去）：条目留在队列，
      # 本次零按键；调用方的输出不能说成「目标有草稿」。
      [ "$TEAM_OUTBOX_CHANNEL" = "watch-pending" ] && TEAM_SEND_REASON="watch-pending" ;;
  esac
  return 0
}
