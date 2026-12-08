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
