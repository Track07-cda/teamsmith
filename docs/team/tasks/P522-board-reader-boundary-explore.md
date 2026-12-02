---
id: P522
title: 查清摘要和巡检哪里把别的表当成任务
agent: dev2
deps: A23
category: analysis
phase: opsx-explore
change: -
specs: watchdog#Ordinary patrol distinguishes running-PM actions from recovery
deltas: -
branch: task/P522-board-reader-boundary-explore
---

# P522 · 找到共用的读法，先不修第二遍

V212 的旧格式样本中，看板实际只有一条待办 P976；另一张表的 P977 恰好也写着 `todo`。同一份摘要的 [5] 已正确排除 P977，[1] 却报 `todo 2`，[3] 还报 P977 找不到任务说明。使用主检出的私有 `.pi/team/state/evidence/P520/candidate/legacy/digest.log`、同次样本的留存看板 `.pi/team/state/evidence/P520/related/legacy-board.md`和 `docs/team/reports/V212-verify.md`，先核对原件，再从源码追到具体判断点。不要把 [5] 再修一次。

只读调查：核对 `team_board_counts_direct`、共用缓存及状态/事项来源的读行函数；查 `team digest`、命令行列表、Pulse 运行中提醒、PM 停止后的启动判断各自到底依赖哪一路。区分「已有实测误报」「静态可达但没有实测」「无关」。尤其不要把 [3] 的诊断当成已证实的唤醒。对照当下已有任务行识别，给一处最小共用修正方案；如其它读者刻意包括非任务行或有不同兼容语义，指出具体入口及证据，不要求一律合并。需保住无时间列旧看板、真缺任务说明的诊断、同编号/列顺序/非任务表原有合理行为以及查看只读；不建议新建一份状态或并列一套解析。在报告中推荐能验证实际效果的最少既有检查及可替换的断言，写清哪个用户入口会变、是否须更新运行中的 Pulse；不主动改变任何入口。

只写本人报告 `docs/team/reports/P522-dev2.md`；不写产品、规格、项目看板或候选记录。不重跑摘要、巡检、旧样本或完整检查，不触碰运行中的 Pulse 和其它项目。不读凭据。用 `git diff --check` 和账本隐私检查核正文，按任务号和 `Agent: dev2` 本地提交，不推送或合并。
