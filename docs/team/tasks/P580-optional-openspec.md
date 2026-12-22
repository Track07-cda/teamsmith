---
id: P580
title: 新项目可选普通任务流程的完整方案
agent: dev3
deps: P573,V247
category: analysis
phase: propose
change: optional-openspec
specs: memory-and-deps,init-skill,dispatch,verification,board-and-status,panel
deltas: memory-and-deps,init-skill,dispatch,verification,board-and-status,panel
branch: task/P580-optional-openspec
---

08:27 UTC · 首轮审阅未通过。原分支从 89f0ade300a9 继续，先读 git show c6e5c99973b5:docs/team/reports/V255-dev.md 全文。仅修两项 CRITICAL、两项 WARNING 和可删的关闭步骤；相关工件及本人报告同步，原限制不变。直接 bootstrap 示例明列两个不同的已有合格人员，预览和实写一致，不改默认，不用模型类别代替名册。两路首单均能派给不同人员，单人不足先停，不重复自主实测。同一项目配置来源冲突不得使派单、执行、续办、面板和验证各走一套；保留明确指定、合法链接和实际项目命令，不能靠另存选择、静默忽略指定文件或禁用所有替代配置解决。覆盖双向不同选择及同源链接，明确观察条件。核实已有记录和 --fresh、检查至启动的数据一致性，分开“失败时应停”的走读和实证，精简无效步骤。若涉及额外取舍先记未决。仅本变更单项严格校验及原定静态检查，不执行产品。请逐项标修订位置，交原审阅人复核。

先读 AGENTS.md、同源 worker 页、本人线程、OWNERSHIP 和本任务全部内容。仅在本人工作树及本任务分支。从 dev 的 D316 记录出发。涉及跨入口取舍，需核对实际源码并说明取舍。

仅方案，不实施。依据 D311 的 5A 和 D316，读 P573、V247 两份报告及其评审，逐项处理 V247 的四个缺口。按 openspec-propose 先以 openspec list --json 和 openspec context --json 确认根及配置，按本机工具指示生成 proposal、design、必要的 specs 和 tasks。核现行正式条款与 recommend-magic-context 已审提案的重叠。以后者尚未合入为事实，以当前正式文本为准，只提普通流程必要差异，不夹带记忆策略；在设计中说明两种落地顺序下哪些共用条款须重新比对、实施前如何避免互相覆盖。列举的能力是允许触及的上限，不改无关条款。不得改原提案或正式规格。

从一次首次选择到真正交付走读，而非只降低诊断要求。重点查默认、首次两入口及重读、既有项目及旧值、保留检查、真实生成的任务与报告、派单和续办、解决自验和错绑、独立检出和候选/合并证据、正常关闭与回退。仅首次显式选普通，不增加新人必答项，不引入另一套规格管理、不改本仓选择或授权规则。尽量复用既有机制，不加专用验证系统。独立验收方法以真实动作和结果为准，不约束命令拼写；明确可离线验证与确需实测的分界。

只写 openspec/changes/optional-openspec/** 和本人报告。准许本地工件命令及 openspec status --change optional-openspec、openspec validate optional-openspec --strict，不跑全套或产品。独立审阅由 PM 后派，未接受前不开发。

交 docs/team/reports/P580-dev3.md：结论、可定位证据、未验边界和下一步；不预填检查结果。仅本地静态阅读、上述指定命令、git diff --check、git diff --cached --check、范围和公开隐私检查；报告提交前后按项目约定核对 ledger-ban。禁止访问凭据、其他项目、其他工作树、实际会话、在用配置、网络或模型，不改环境，不合并推送。每步小提交，含 P580 与 Agent: dev3 尾注。异常保留证据，清理自己的临时物，通知 PM 后停。
