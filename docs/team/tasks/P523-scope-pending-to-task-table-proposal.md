---
id: P523
title: 设计让摘要与巡检只从任务表判断待办
agent: dev2
deps: P522
category: analysis
phase: opsx-propose
change: scope-pending-to-task-table
specs: board-and-status,watchdog,panel
deltas: board-and-status,watchdog
branch: task/P523-scope-pending-to-task-table-proposal
---

# P523 · 一处判定任务表，保留原样查看看板

先读已接受的 `reviews/P522.md` 与 `reports/P522-dev2.md`（`3e16ca0d3449`），对照私有留存 `.pi/team/state/evidence/P520/related/` 的老看板与实测输出。遵循原生 OpenSpec propose 流程，仅在自己的工作树建 `scope-pending-to-task-table` 的 proposal、design、两处 delta 与实施清单。要改的是 [1]、[3] 及它们与面板待办数字和巡检共用的读取，不重作 [5]。行为约定只写在 delta，不另立规则表，不改正式规格。

方案审查要能一眼回答：
- 当前首次确认真正任务表的规则用哪一处负责。只共用范围判定，计数直读/缓存一致，事项用同一批真任务行读 ID、状态及业务列，不能窄读 ID 后仍用全文件的首行状态。说明同编号的表外记录不能压住真任务，真重复仍按现有规则报告；保留真缺任务说明、原有终态处理和已完成验收结果的边界。支持现有中英文列名、顺序可变与没有更新时间列的旧输入，不迁移或猜任务表、不加新登记。
- 保留普通 `board ls` 和任务卡对非任务表的原样展示；现有写入、按 ID 查看、报告归属/计数、标签、排序、通知投递、待命、PM 恢复条件不改。区分面板待办数字（随此次共用修正）与面板任务卡（不变）。不新增存储、进程、配置或另一个 Markdown 判断；读命令不创建目录或发消息。对源码推导的误恢复，不写成已实测。触及巡检和待办显示，实施合并后按项目规则重启本项目正在运行的 Pulse，不改 PM 或待命。
- 给两条已有验证的精确替换位置，不增加测试段或产品入口。建议用 `pulse-nudge-key.sh --observers` 保留实际原有的正例、排除独立/同编号的两条表外行、旧格式、真缺说明、缓存/直读一致及只读；逐个检查原场景有真实任务确实可派并仍能生成提醒，别用诊断代替实际结果。另沿用 `smoke.sh --select 11b` 里私有 PM 恢复的已有无待办/有待办两侧：空任务表外只有 `todo/blocked` 时不启动，真信号仍启动；不改恢复判据、不触发在用 PM。指出如何沿用旧实测对照以及静态风险中需要什么可区分的实际结果；范围不加整套、面板视觉回归或性能判定。

只运行原生提案检查 `openspec validate scope-pending-to-task-table --type change --strict --no-interactive`、`bash skills/teamsmith/tests/spec-refs.sh --check`、`git diff --check` 与账本隐私检查。不执行产品、真终端或实施验收。提交文件只限上述变更目录与本人 `docs/team/reports/P523-dev2.md`；报告给建议、实查结果与未证事项，带 P523 和 `Agent: dev2` 本地分步提交。不能确定兼容范围就指出具体反例，不补一套规则。不推送、不合并、不实施；冻结后由另一席位独立审阅。
