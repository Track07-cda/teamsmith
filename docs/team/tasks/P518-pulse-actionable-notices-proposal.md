---
id: P518
title: 制定按任务实际变化提醒 PM 的巡检方案
agent: dev2
deps: P515
category: analysis
phase: opsx-propose
change: pulse-actionable-notices
specs: watchdog,board-and-status,init-skill,notify-and-inbox,panel
deltas: watchdog,board-and-status,init-skill,notify-and-inbox,panel
branch: task/P518-pulse-actionable-notices-proposal
---

# P518 · 用已有记录生成能行动的巡检提醒

读 D273、`docs/team/reviews/P515.md` 及 `docs/team/reports/P515-dev2.md`（`fc1ad6147459`）。在本人工作树，用原生 OpenSpec 建 `pulse-actionable-notices` 的 proposal、design、必要的 delta 和实施清单，另交本人 `docs/team/reports/P518-dev2.md`。本单只写方案，不写产品及测试。用户已定“状态先选、标签再排、英文普通词、不要反复催”，不再征集方向。十类状态都交代可观测事实、下一步归谁、提醒/静默/只查原文及未知边界；正文写在 OpenSpec，无须在报告再复制一遍。

- 以实际的 ordinary running-PM 分支和 digest 为入口，列出最小共享读法与实际输出例（任务/变化/下一步/来源），群组只取这次新增且归 PM 的事项；待命与读取详情不消耗还未送出的提醒。明确 digest 的当前可处理事项（包括已提醒但仍未解决的）与巡检“这次该发什么”的区别。旧统计保留给面板、状态和收件箱；旧计数为空或非空都不能替新的运行中判断。停机恢复仍走原判据、原配额，勿把直接投递、死因通知或定时 Reminder 并入新途径。
- 从有权威来源的事件/任务、提交与责任归属判断，不能靠全文扫描自由对话。明确“刚有新报告、相关内容变了、只有报告修字、验证安排在旧/新版本、验证 PASS/FAIL 待接收、仍在后台、结束无人收取、关闭又有回执”等如何分开。若受验版本或被动等待者不能从现有字段绑定，给出保守且**可实现**的结果；不能要求项目改填新字段、注册第二份任务状态或另开进程。不要把同一 ID 的任意通知都当同一行动。对明确发给 PM 的独立新来信可以只说去哪里读，不从未知文字猜审批；旧回执和失效会议不另发；不改原直接投递及任何已读标志。
- 区分发现行动、生成消息、已经入队或交给会话、接收者实际处理。无直达来源的确凿新事项不能被默认为已发；同一事实已在途、已提交或结果未知不能作为再送的理由。说明如何利用既有少量提醒记录，避免每一拍回读全历史；不要另建通知账或复制各通道。现有 gap 不是按钟重发已提醒事项；明确失败可安全重试时才遵守最短间隔。只移除旧项、改计数、回执重放、改标签/权重、同分重排不造新行动；新的同类候选不被旧间隔吞掉。待命、空转、部分来源不可读、重开、首次升级从旧记录进入和同一轮多事项都要能说明实际后果。排序用现有精确总权重，无标签为零、同分保持看板行序，标签读坏不能把其它待办吞掉；独立来信不虚构任务得分。
- 除 watchdog 的提醒/限频和 board-and-status 的待办展示，逐点处理 `reviews/P515.md` 点出的三处旧前提（init-skill、notify-and-inbox、panel）。只做必要的文字衔接，不翻译用户原话，不扩改面板/模板行为；保持参考资料与两项已有配置的实际含义一致。保留面板 JSON/已读/投递日志原有语义，不把“没有二次提醒”说成 PM 已接受。计数是数量，具体事项是行动，两者不能再在 digest 里互相作假证。
- 验证计划用既有 §59 为主，其他现有组只替换确受影响的前提，保留原通道及恢复断言，不加套件。必须能区分同数换新候选、正常后台/关闭后的重复回执、两件可做事项的优先级及没有标签仍报、读失败与真的变空、独立消息不被吞，以及只浏览不改状态。给出可在私有项目从真实入口跑的最短组合和旧式计数会误判的对照，不给当前 PM 发试验消息、不跑整套。明确本次替换哪些旧检查，不把十个状态变成十套验收；未测到的不作通过。

按所用 CLI 原生流程先确认本工作树 root，再建上述单项；只作 `openspec validate pulse-actionable-notices --type change --strict --no-interactive`、`bash skills/teamsmith/tests/spec-refs.sh --check`、`git diff --cached --check` 与 `TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"` 及必要只读比对。记录真实命令、适用范围及不能证明的项。本地小步提交 P518 / `Agent: dev2`；不要修改正式规格、现有配置、运行中 Pulse 或任一检出以外的东西，不推送、不合并、不发版。交付后另由非作者审阅。

## 首轮退回，仅修方案

保留首版 `2614167dc6ba`，原分支和原会话继续。读 main 的 `docs/team/reviews/pulse-actionable-notices-proposal.md` 及 `docs/team/reports/V210-dev3.md`（审阅提交 `031bd0d0456f`）：只修 R1–R3 及直接受影响的 W1–W3。让最常见的新版交付有诚实可执行的提示；无法确认是否已经直接投递的来信和会议消息保留原件，不因为“没有找到回执”再次发送；同项目不同临时目录重叠巡检和待命切换只允许一次普通发送决定。不要改派单或投递协议、要求用户额外登记字段、让子进程去读其它项目，或把一次已通过的实测变成两次。哪些例子有现有字段、哪些只能查原件，请用实际路径说清；三处旧规格只在受影响时改。继续只做任务书上面的短文档校验，不实现，不运行巡检/产品测试。在原报告追加定点修正与实际检查，交原审阅者核对。
