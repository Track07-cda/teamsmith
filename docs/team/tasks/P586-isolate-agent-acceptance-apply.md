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

按 reviews/isolate-agent-acceptance-proposal.md 及 V257 审阅意见实施 tasks.md 1.1–2.2，交 docs/team/reports/P586-dev.md；3.1 及定稿另派。先按 design Migration Plan 核实际版本；再按 §1–4 提交唯一方法、两张角色页与三处开场。六个文件仅动约定文字及必要路径插值。本单先行，开发版旧适配示例仍有绕过审批括注时仅删括注，不移植 P581 别的内容。区分临时副本和长期人员目录，落实 V257 唯一建议。把反例对应到实际可见段落，标明哪些仍需非作者实测，不硬凑检查数。

与 P585 的流程选择、P576 的接手文字、P581 的范围逐段区分；本任务不改变命令路径选择、清理工具、现行权限或普通使用步骤。保留现有有效信息，简短替换，不重复整套方法，不按测试关键词堆句子，不改测试。对照已有正文生成及缺页测试，若判断冲突先报具体位置。不得重跑 V253 或 V256。

先读 AGENTS.md、同源 worker 页、本人线程、OWNERSHIP、D295/311/316–318、对应 proposal 审定及非作者报告。按 openspec-apply-change（缺页按 references/openspec.md 等效程序），在本人工作树确认 list --json 的根、status、instructions apply，先读返回的全套工件和对应现行条款。每步核 tasks 原文，在本人分支小步提交，任务 ID、Agent 尾注齐全；按实际完成勾选，需非作者或实测方可成立的部分留空并说明，不更改要求。每个可核点都交提交，不等大包。首步共用段比对落本人报告后直接在范围内继续。缺授权、规格冲突或必须超范围时 BLOCKED 并通知 PM，不用折中做法绕过。

本轮以以下静态命令代替通用验收命令：OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" 的 list --json、status --change isolate-agent-acceptance --json、instructions apply --change isolate-agent-acceptance --json、validate isolate-agent-acceptance --type change --strict --no-interactive；改过的 shell 逐份 bash -n、git diff --check、git diff --cached --check、基线范围及约定隐私检查（含报告提交前后 ledger-ban）。不启动产品、测试套件、模型、真实会话或容器，不安装、联网、读凭据、改现有项目配置或提交其他人的记录。功能实测、独立检查及合并版本复核均另派非作者；不得以静读代替结果。仅本人工作树，其他方案按 git show 读，不碰其他目录，不动正式规格、其他提案或运行环境，不推送、合并。临时物用完核清理。报告结论在前，含实际命令、证据、共用段、未验项和下一步。
