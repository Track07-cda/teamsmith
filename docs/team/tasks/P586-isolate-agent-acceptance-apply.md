---
id: P586
title: 落实容器化自主验收与及时清理通用指引
agent: dev
deps: P584,V257
category: docs
phase: apply
change: isolate-agent-acceptance
specs: verification,init-skill
deltas: -
branch: task/P586-isolate-agent-acceptance-apply
---

10:05 UTC · V259 对 db39c1cfc 的原生候选验收未通过。仅在原分支修改日常 SKILL.md 本次新增的临时副本处理文字与本人报告。该段把使用情况写成 no users、把工作目录检查写成 confirmed clean，既不明确谁在占用、哪些内容还须保留，也使既有第 19 组误判为用户确认条款。删重复表达，直接写明没有仍在用它的人或进程、没有待收结果、没有唯一内容且满足原有清理条件；与用户授权和 OpenSpec 确认判据分清。不得移动或改写真正的用户确认条款、加关键词、改测试或任何运行逻辑。核其余同类文字有无歧义并报告，其他文件先不改。仅按原单静态指令；不触碰验收副本、容器或证据，禁止自行执行测试、合并或推送。

12-23 08:40 UTC · 按主检出本段继续原任务。仅在本人干净原分支 b6c6780ddfb1488e908fb2bbe57f950b422a4c70，核后允许 git merge --no-commit --no-ff b81e83c6623670a1aae9258194bfdbf1cbfb3a84 将固定开发基准纳入自己的任务分支，核后单独提交，保留双方历史。严禁向 dev 合并、改写历史、推送。预览仅 references/agent-adapters.md 一个冲突，P581 已移除括注并将该段限定历史事实，故此文件最终须逐字等于新开发基准。保留 P581 其他修改、P587 的 MITNC-1.0、P586 已审定的六处通用指引和进度。核自动合成的两份 SKILL.md 与 workflows.md，不整页覆盖，不加入其他规则。相对固定基准只可原六处、tasks.md 和本人报告。出现额外冲突、真实产品取舍或不能保留两方内容即停并报告。

只按本单静态命令和核对范围，不运行产品或套件。单独更新本人报告，纠正 1.1 及同类表述：上次版本尚非逐箱已读，不将未合入的 P576 当作既有结果；标明不同版本、承接历史证据的范围和当前需实测之处。原 V259 旧计划已停止，更新后另交原非作者复核。不接触无关工作、凭据或实际项目配置。

按 reviews/isolate-agent-acceptance-proposal.md 及 V257 审阅意见实施 tasks.md 1.1–2.2，交 docs/team/reports/P586-dev.md；3.1 及定稿另派。先按 design Migration Plan 核实际版本；再按 §1–4 提交唯一方法、两张角色页与三处开场。六个文件仅动约定文字及必要路径插值。本单先行，开发版旧适配示例仍有绕过审批括注时仅删括注，不移植 P581 别的内容。区分临时副本和长期人员目录，落实 V257 唯一建议。把反例对应到实际可见段落，标明哪些仍需非作者实测，不硬凑检查数。

与 P585 的流程选择、P576 的接手文字、P581 的范围逐段区分；本任务不改变命令路径选择、清理工具、现行权限或普通使用步骤。保留现有有效信息，简短替换，不重复整套方法，不按测试关键词堆句子，不改测试。对照已有正文生成及缺页测试，若判断冲突先报具体位置。不得重跑 V253 或 V256。

先读 AGENTS.md、同源 worker 页、本人线程、OWNERSHIP、D295/311/316–318、对应 proposal 审定及非作者报告。按 openspec-apply-change（缺页按 references/openspec.md 等效程序），在本人工作树确认 list --json 的根、status、instructions apply，先读返回的全套工件和对应现行条款。每步核 tasks 原文，在本人分支小步提交，任务 ID、Agent 尾注齐全；按实际完成勾选，需非作者或实测方可成立的部分留空并说明，不更改要求。每个可核点都交提交，不等大包。首步共用段比对落本人报告后直接在范围内继续。缺授权、规格冲突或必须超范围时 BLOCKED 并通知 PM，不用折中做法绕过。

本轮以以下静态命令代替通用验收命令：OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" 的 list --json、status --change isolate-agent-acceptance --json、instructions apply --change isolate-agent-acceptance --json、validate isolate-agent-acceptance --type change --strict --no-interactive；改过的 shell 逐份 bash -n、git diff --check、git diff --cached --check、基线范围及约定隐私检查（含报告提交前后 ledger-ban）。不启动产品、测试套件、模型、真实会话或容器，不安装、联网、读凭据、改现有项目配置或提交其他人的记录。功能实测、独立检查及合并版本复核均另派非作者；不得以静读代替结果。仅本人工作树，其他方案按 git show 读，不碰其他目录，不动正式规格、其他提案或运行环境，不推送、合并。临时物用完核清理。报告结论在前，含实际命令、证据、共用段、未验项和下一步。
