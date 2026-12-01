---
id: P520
title: 修正任务摘要把一个待办显示成九个
agent: dev3
deps: A23
category: code
phase: opsx-apply
change: -
specs: board-and-status#Delivered-but-unverified work is detected
deltas: -
branch: task/P520-digest-board-count
---

# P520 · 让摘要的“任务板”与实际任务对应

只修既有 `team digest` 的 `[5] 任务板` 读数与该段紧随的未完成任务明细，不改功能约定。先读 AGENTS、自己的线程、OWNERSHIP。PM 留存了 V211 的同一份原始输入与原输出：在主检出被忽略的 `.pi/team/state/evidence/P520/baseline/`，四份输入已与 V211 运行前的逐文件哈希核对；仅作只读定位，不拷进公开账本。原输出的“待办计数”是 `todo 1`，可派项只有 `P914`；但 `[5]` 是 `todo=9 wip=0 review=0 blocked=0 done=0`，明细还印出已放弃的任务、模板占位及另一张表。原因见 `skills/teamsmith/scripts/lib/cmd-status.sh` 打印 `[5] 任务板` 处的两个独立管道：按倒数位置取状态，凡没认出的就算 todo；第二个管道也没有以任务表为界。

只在自己的工作树改 `skills/teamsmith/scripts/lib/cmd-status.sh` 的这段，必要时允许在同目录 `common.sh` 复用现有按表头识别实际任务行的读取（先看 `_team_board_label_awk`、`team_board_col` 和它的调用者；不改变其他读者的行为）。两个显示部分以同一批实际任务行为准，按状态列而不是最后一列或整行搜词；按现有五个字段显示计数，明细保留进行中的各状态任务的原行和表中顺序，done 计数但不列作未完成，dropped 不当待办。不要新增优先级、状态或显示栏。不得改其它摘要段、巡检、派单、看板写入、标签、Pulse 或既有规格。没有时间列的旧看板不需要迁移。无需复制看板解析器、引入新运行时或增加持久文件。

回归断言只在现有 `skills/teamsmith/tests/pulse-nudge-key.sh` 中调整：利用已经执行过的 `digest-withdrawn.log`，替换或合并现有断言，保留对撤销后既不报告读取失败也不可派、outbox 不被创建的覆盖，同时核对该段五个数与列出的真实任务。不要为它再启动一次摘要、巡检或终端，也不要新开测试段。实现者不跑行为验收。独立验证者会用上述原样本执行实入口 `TEAM_PULSE_PENDING_BOARD=1 bash "$cli" digest`，与原输出对照，再用一份无更新时间列、覆盖各状态的旧看板执行一次；查看前后文件不变，输出留原件。不重跑巡检和全套，不修改本项目数据。

作者只做静态检查：从自己的工作树运行 `bash -n skills/teamsmith/scripts/lib/cmd-status.sh`、`bash -n skills/teamsmith/scripts/lib/common.sh`、`bash -n skills/teamsmith/tests/pulse-nudge-key.sh`、`git diff --check` 和账本隐私检查（沿用仓库已有名单，跳过如实记）。按独立可核步骤提交，报告 `docs/team/reports/P520-dev3.md` 写明范围、指令与实际结果、未跑的验收及留给验证者的入口。提交带 P520 与 `Agent: dev3`。不要推送或合并，不等待询问。
