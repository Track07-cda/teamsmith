---
id: P560
title: 设计合并后补交记录时的安全提示
agent: dev
deps: P559
category: analysis
phase: propose
change: safe-late-record-guidance
specs: verification
deltas: verification
branch: task/P560-safe-late-records-proposal
---

读 AGENTS、本人线程、OWNERSHIP、D294/295。仅方案。读 D303、P559 及评审、V231、verification/spec.md:2527–2549 和现行输出。按 openspec-propose 从本人工作树核对根后，只写 openspec/changes/safe-late-record-guidance/** 与本人报告。目标是减去不安全或无效的命令建议，不增加新流程。把 P559 反例和建议作为审查起点；核无合入基准、目标与任务同改、目标后来删除或另增、混合删除、仅单侧新增和无关冲突的边界，不能仅凭无警告推定可覆盖。保留检查只读、现有判定与授权边界，考虑现有暂存与未暂存记录的风险，不顺手处理其他功能。优先删减，比较保留可确认安全的快捷方式与删除整个写命令生成的代价。复用原测试替换原断言，不增加独立测试段。无实施授权。

仅可在本工作树用 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" 的提案操作及 validate safe-late-record-guidance --type change --strict --no-interactive，核 git diff --check、引用与报告隐私。不运行产品、测试套件或示例，不操作真实项目，不改现行规格和验收结论。

交付 docs/team/reports/P560-dev.md，首句结论，给范围、行号、实际检查及未证实内容。不写私人路径和真实会话。只在本人任务分支小步提交，含 P560 与 Agent: dev。禁止共享锁、外部请求、推送、合并及中央写入。

12:56 UTC · 仅修 V239 首轮 C1、C2。见主检出 docs/team/reviews/V239.md 与 git show 820342e2:docs/team/reports/V239-verify.md。精确同步替代清单，限制示例为现有分类确实列出的路径，保留全部输出均无补交写命令的边界。只改本提案对应条款及本人报告，不扩写其他内容、产品、测试或现行规格。原静态验收范围不变。
