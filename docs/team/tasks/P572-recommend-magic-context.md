---
id: P572
title: 设计未安装 Magic Context 时的使用和接手流程
agent: dev2
deps: P543
category: analysis
phase: propose
change: recommend-magic-context
specs: memory-and-deps,init-skill
deltas: memory-and-deps,init-skill
branch: task/P572-recommend-magic-context
---

09:31 UTC 补充：读 git show 62912f11:docs/team/reports/V248-dev-bob.md，只修本提案 R1–R3 及 W1，最小改动，评估显式重建是否应沿用已有整体覆盖约定，不能把新选择当作用户已定。避免自行解析或二次执行 Bash。明确旧项目、临时值、读取与写入位置不同和新手步骤。仅重验修订后单项、静态差异和隐私，保留旧证据，交原审阅人。

09:44 UTC · 用户已选择 D311 的 3A、4A、5A。仅把 b5a1a3c8 已审候选 A 和整份重建按新模板覆盖的取舍落为定稿，删除待裁决或相反现行说法（报告历史保留），不变更已审行为或增加重建步骤；明确普通升级、旧空值和单独授权重置。OpenSpec 仍默认使用，选择普通流程另案。仅原工件和报告、单项严格校验及静态核对，交原审阅人核定稿差异。暂不实施。

0.5.2 只做方案，不实施。先读 AGENTS、同源 worker 指引、本人线程、OWNERSHIP、D310、对应阶段 Skill 及任务关联正式规格。

P543 已完成本项调查；读其第 3、4 节及 D292、D295、D310，重新核实 0.5.1 四份 Skill、初始化/启动/诊断/路径、恢复及文档、测试与现行规格。按 openspec-propose 在自己任务工作树确认 openspec list/context 的根与 config，按工具指示生成 proposal/design/specs/tasks。仅设计 Magic Context 推荐化，核无插件时用户如何正常开始、如何凭项目记录恢复与说明能力差异，明确已有显式严格要求、旧配置无值、新项目和插件已启用时的处理。不可把探测文件存在说成记忆可用。涉及既有项目选择不明先列方案及影响，不自行改旧项目。
memory-and-deps 首条同时涉及 OpenSpec，必须保留其现行含义及其它要求，说明下一项如何接续，不把两个选择混成一个开关。只在确需时改 init-skill 对应条款。复用现有核查方式，提出能被反例推翻的最小验收，简化或替换旧检查。仅在本人工作树对本 change 运行 openspec status 和 openspec validate recommend-magic-context --strict，报告真实结果，不跑全量。

仅写本人任务分支 openspec/changes/recommend-magic-context/ 工件和 docs/team/reports/P572-dev2.md。先写结论，附可以复核的路径与行号、未验证边界及影响；公开文字不含本机信息。除上述明确允许的检查外只做静态阅读、git diff --check、改动范围和隐私核对。不开其它模型、安装、产品命令、运行测试或容器，不读用户配置、凭据、会话、其他项目及其他工作树；不改产品、正式规格或运行环境。分步提交含 P572 和 Agent: dev2，不推送合并。
