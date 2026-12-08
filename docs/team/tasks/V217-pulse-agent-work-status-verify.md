---
id: V217
title: 独立实测 Pulse 忙闲、后台作业和退出后的画面
agent: verify
deps: P526,V216
category: verify
phase: opsx-verify
change: pulse-agent-work-status
specs: panel
deltas: -
branch: task/V217-pulse-agent-work-status-verify
---

# V217 · 在隔离项目验证真实会话及界面

实现者 dev；固定独立干净检出 `/var/tmp/p527-review.jAoOpp`，SHA `bfcb4617f1bb98f818480d1c61cb263d56459171`。实施报告 `c84ff44cf3cd` 与上述版本只有任务书一个非产品词句不同；支线不变，首轮 1011/1 保留。比较 `6df0f2da..ed56baa0` 只改新增快照采样。读 AGENTS、线程、OWNERSHIP、P527 报告、受审 OpenSpec 四工件及 panel 正式说明。仅作独立验收，不在候选或产品中修问题。状态报告先记录以下实际证据，再在本席分支提交。

- 开始前核本人身份、固定 SHA、候选干净、受影响路径的授权范围，以及已写的工作状态信号是否独立于启动、通知、进程状态和作业控制。账本隐私定点重查用项目已有扫描和实际名单路径，不读取、输出或修改名单；若仍有命中，只报告文件、行号和总数，不复述名称。首轮隐私 FAIL 留着。仅已审单变更严格和引用检查，不运行全库 strict 或全套。
- 用一次团队原生 `team review P527 --dir /var/tmp/p527-review.jAoOpp --branch bfcb4617f1bb98f818480d1c61cb263d56459171`，指定自己的最小 `TEAM_GATES` 脚本，机器共用锁，不重入第二把锁；从固定检出顺序执行。真实 Pi 和选段的完整记录存自己明确的 `mktemp -d -p /var/tmp` 目录；先保存 stdout/stderr、每步退出码、时刻、实际入口及证据文件后才汇总。去掉外部 TMUX 与共享环境，隔离 HOME、配置、进程、终端，仅本地 loopback 假响应驱动**真实 Pi**，不使用真实模型或用户项目。一次后台作业启动后结束回合，正常收割，不轮询。
- 先做工件 2.3–2.4 的**一次** `env -u TMUX -u TMUX_PANE TMPDIR=/var/tmp P442_EVIDENCE="$evidence" P442_KEEP=1 bash skills/teamsmith/tests/remind-tool-real.sh --select=work-status`。按 2.4 核完整原件：真实开始、继续、取消至空闲、重载与真实会话切换；工作进程退出时作业仍继续；同 SID 但不发新值的替代进程不借旧读数；真实请求 A 的旧画面被采用、B 明确在退出与按 r 之后读取并采用，旧忙状态消失、作业仍在；待新读数与读取失败的画面按工件区分。只有实际采样的真记录，不用模拟事件或独立 JSON 代替真实画面。记录每个阶段，实际重试不在这轮范围。
- 然后按 2.1/2.2 各一次：`TEAM_SMOKE_FAST=0 TEAM_SMOKE_KEEP=1 bash skills/teamsmith/tests/smoke.sh --select 13c,26,28,41 </dev/null`（保留 §13c 内部 `bg-harness.log` 的 S4 变异命中、恢复和 §28 的 `p28-snapshots.log` 及相关多个真实快照，不能只截尾巴、不能把前置记成额外授权）；`bash skills/teamsmith/tests/team-bg-stop.sh </dev/null`。§13c 已在同一用例内用私有副本变更结束边界，不另外造一份实现和重跑；原始日志要核确有 S4 修改失效与原行为还原。保留 §41 的实跑无跳过、只读与背景身份对照、§26 无活动列、§28 的 59/100/120 中英文及原列。索引原件若未保留或子脚本未真正执行，明确标未覆盖而非通过。
- 首个任一行为入口失败即停止，不重试、不扩大，不改输入或产品，不运行剩下行为入口。已通过、首败、未到达三者分别报告；终态不冒称所有实测执行。只写 `docs/team/reports/V217-verify.md`，另有原生 P527 记录；报告给完整身份、命令、退出值和原件路径，附未验证限制、可重放步骤。V217 /`Agent: verify` 本地提交，不推送、不合并、不重启 Pulse；合并版另任务书指令。

## 第二轮 · 启动取证修正后只补未到达的实测

原验证者原会话、模型、分支不变。首轮 `bfcb4617` 的原生 FAIL 与 `39ac775d` 原报告保留，原件校验在 `.pi/team/state/evidence/P527/verify-round1/`。固定修正版 `a7340c481a414dc4e820809eb2e19d7b07494f71`、独立干净检出 `/var/tmp/p527-review-2831b7df.TrA55Z`，原作者报告 `2831b7df`，同样只补任务书去名。对照首轮、候选，只应多出 `remind-tool-real.mjs` 的私有启动取证及作者报告。只读核改动，不重复通过的规格与引用检查；账本扫描可确认已变化的报告/任务说明，没有改名单或扫描。

按本单原顺序从新固定检出只执行一次原生 `team review P527 --dir /var/tmp/p527-review-2831b7df.TrA55Z --branch a7340c481a414dc4e820809eb2e19d7b07494f71`。先一次真实 `work-status` 路径：新 argv 原件是私有 Bash 即将交给 `exec` 的**实际参数**；运行时 PID、进程启动刻度、pane 和真实 SID 都与之相配；原 Pi、同 SID 替代 Pi 都有各自记录，并能分辨发布器加载与否。仍核原定全条真实事件/终端帧 A/B/作业证据；若通过才各执行之前没到的四个选段与停止作业。原真 Pi 的启动段必须连接到同一个新运行，不能拼首轮启动与第二轮画面来冒充连续证据。再遇失败当即停，不改脚本、不重试。保留每步完整 stdout/stderr、rc、真实帧及日志路径；报告明确哪些实测、哪些没到，不补造结果。

## 第三轮 · 等到目标行同时出现状态与作业数

仍由原验证者在同一任务分支、会话和模型继续。前两轮 FAIL、报告 `fb0cc199` 和 `.pi/team/state/evidence/P527/verify-round{1,2}/` 原件不变。第三轮固定 `1edc6776401fca296e26f29c4572266d710488f2`，独立检出 `/var/tmp/p527-review-b07a4aeb.Trvo5V`，作者交付 `b07a4aeb`。对比二轮 `a7340c48` 只有 `remind-tool-real.mjs` 的 `panelRow` 及作者报告变更；核同一代理行目标条件，避免旧忙碌帧被当作作业数新帧。原二轮旧帧仅供只读对照，不另跑用例验证它。

把本单第二轮固定路径和 SHA 换为上述值，仍只运行一次原生复验，先连续执行一次真实 Pi 场景；取到作业 1 的实际画面后，再接取消、新旧会话、退出与作业继续、A/B/F、同 SID 替代，不放宽断言。只在通过后运行原来没到的选段和停止作业；沿用已确认的规格结果。首败停止，保留实际新读取、响应与画面证据，不重试或扩范围，不用较早画面或独立读取代替新帧。
