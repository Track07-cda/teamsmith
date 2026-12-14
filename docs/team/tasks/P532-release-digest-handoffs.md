---
id: P532
title: 修正任务摘要的交付提示检查和缺失的任务名称
agent: dev3
category: code
phase: opsx-apply
change: -
specs: board-and-status#Delivered-but-unverified work is detected
branch: task/P532-release-digest-handoffs
---

用户已批准修复 0.5.0 首轮完整实测中的失败，不加新功能。基于本次派单 main 在自己的独立工作树和指定分支提交；不要切换或更改冻结候选 a3490000。main 对候选仅差发布版本准备和账本，不能把候选版本号带回来。见 docs/team/reviews/V219.md 及 git show 8416f518:docs/team/reports/V219-verify.md。私有只读证据根 /run/host/var/tmp/rel050-a349.72j6GO/v219-r3.cHM5XJ，索引 failure-index.tsv，子日志 t/teamsmith-smoke-work-0c9a453f.5qcW3r/；只看本单所需，原始材料不得提交。

负责第 49/50/74/76/78/83 段共九条。读 board-and-status 现行条款、已定稿 pulse-actionable-notices 说明、cmd-status.sh:1059、pulse-actions.sh 及原 f6-digest/m43c-committed/m94-d-digest/m94-g-digest/m95-b-digest/p109-digest/m16-digest.log。六条旧命令检查和 M16D 需逐条对照输入事实：不能把无交付证明的提交改回催复验，不能让不可识别任务书的报错替代应有覆盖。按各原场景目的修实样本与正反断言，保留有交付与无交付、草稿、完整连字符编号、已关任务排除、复验版本/计数等区分；已有等效正例可引用，不机械补重复用例。M16A/B 原报告及收尾行有名，但新增事项来源行无名；按原同一行有名要求查所有同源展示，存在可确认名称则展示，未知不编，不能只排除该行。只改展示和错误测试前提，不改动作判定、排序、已读/提醒、计数或写状态，不硬编名字或复制名称查找实现。独立复验计划：一次精确选原六段及对应反例。

只修已定义行为，不改规格、不扩功能、不放宽断言、不新增测试段。仅在本工作树修改下面指明的范围；smoke.sh 的其他段有人并行负责，不合入他人分支。作者交付限读取原始证据、git diff --check、对改动的 .sh 逐份 bash -n、静态检查所改声明；不执行完整或选段测试、不重试，行为和旧版反例由 PM 另派独立者一次验收。报告写明逐条原始坐标、原因、变更和未实测范围、建议最短验证命令，不能自报通过。遇超范围问题写 BLOCKED 交回 PM。不得改真实项目状态、重启 PM/Pulse、推送、发布、清理或写其他工作树。

归属：skills/teamsmith 下的 `scripts/lib/{cmd-status,pulse-actions}.sh` 摘要展示；`tests/smoke.sh` 仅 §11h/11i/21/23/25/30；报告 docs/team/reports/P532-dev3.md。
