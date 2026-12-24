---
id: P590
title: 修订首次工作流程选择方案，沿用统一 JSON 配置
agent: dev
deps: P589,V263
category: analysis
phase: propose
change: optional-openspec
specs: memory-and-deps,init-skill,dispatch,verification,board-and-status,panel
deltas: memory-and-deps,init-skill,dispatch,verification,board-and-status,panel
branch: task/P590-workflow-json-proposal
---

12-24 13:00 UTC · 首轮 V264 未通过，在本人原分支 a9a47c290 后继续，仅修订原方案和本人报告。先读 git show 5fcb141e4919:docs/team/reports/V264-dev2.md 全文。处理两项 CRITICAL 与恢复 WARNING。明确旧项目恰有同形文件时程序能辨别什么、原项目首次采用前如何核实，不能把一段说明当授权；不加第三份状态或 Bash 语法推断。保留同仓外置工作树和指定命令支持，查收件端与发送端的真实配置判断，核同仓不同会话、不同文档目录和真正外库。明确最小受影响路径及后续需授权的范围，扩展不读流程 JSON；不得凭路径在主目录下就信任嵌套的其他项目。给出可区分的登记、送达、实际读取证据安排。按中断位置区分安装、生成文件缺失和已有残件，既不能重新选流程，也不能强制重建覆盖原工作。沿用本次单项严格检查、六项能力及其他全部限制；如与其他正式条款无法相容则报告边界，不自行扩写。不实施。

先读 AGENTS、同源 worker 页、本人线程、OWNERSHIP、D311/D323、P589 与 V263 报告、原提案全套及 reviews/optional-openspec-proposal.md、reviews/P585.md。复用已有探索与同一变更；静态参照 git show be136e174 的未合入实现及 git show 257258501:docs/team/reports/V260-dev2.md，勿进入其他工作树。按 openspec-propose 先用 openspec list --json、openspec context --json 确认根及项目约束，再查现有 status/instructions 和受影响正式规格。不新建变更。

只修订原提案、设计、必要的变更规格和任务清单，六个能力为上限，按 D323 以一份后续可沿用的 JSON 为准；文件路径优先考察项目主根 .pi/team/config.json，给出最小例及明确选择依据，路径和字段是设计建议，不冒充用户指定。查遍旧 Bash 流程解析、逐文件比较、存储及测试假设，去掉被取代的设计，不新增通用迁移器或第二个流程来源。保留旧提案无关范围与独立验收要求。不能用流程一致代替配置来源及实际验收命令一致。核对原分支任务进度，保留历史，不把被替代设计勾成完成。

结合调查中的反例，走读首次两入口、重入/预览、缺文件与真实旧项目、无效或部分写入、合法链接、外置命令配置、多工作树、旧工具和进程混用、首次读取 JSON 所需运行时与启动成本。说明后续同文件增加设置如何避免覆盖，如何防止错误静默切换、如何恢复，列明无法证明或需裁定的边界；不为未发生迁移增加新手步骤。以真实用户结果安排独立验证与复核，区分本次仅做的计划工作。避免扩大保护机制，遵守净零规则；不改记忆、现有配置、正式规格、源码、产品文档、测试、构建或环境。

仅用本地工件命令、静态查证和 openspec status --change optional-openspec、openspec validate optional-openspec --strict、git diff --check、git diff --cached --check、范围检查。只另写 docs/team/reports/P590-dev.md，先写结论、可核实证据、影响与待决项，报告提交前后各核 bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"。小步提交含 P590、Agent: dev。禁止运行产品、全套检查、模型、读取凭据或在用配置、联网、合并或推送。清理本人临时文件，本地报告交付即停，由 PM 另派非作者审阅。
