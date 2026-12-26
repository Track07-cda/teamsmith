---
id: P592
title: 提出交付规划时保存完整方案的通用指引
agent: dev
deps: P591
category: analysis
phase: propose
change: preserve-project-plans
specs: memory-and-deps,init-skill
deltas: memory-and-deps,init-skill
branch: task/P592-preserve-plans-proposal
---

12-26 18:25 UTC · 原分支 70f69c58e 续修，仅提案。独立审阅 15e6558d7 的 R1 见主检出 docs/team/reviews/preserve-project-plans-proposal.md；同路径两次交付、无目标版本且未形成新决定也须找回当时交付的正文和图，不是全部编辑留档。仅将对照并进原有场景，顺带在原走读中区分已支持的普通流程与 OpenSpec 项目缺依赖。保持原验收、写权和禁令，修后交同一人复审。

先读 AGENTS、本人线程、OWNERSHIP、D326、P591 报告与审查记录、V265 独立复审。按 openspec-propose 使用仓内 OpenSpec，先查本机 status、list、context、现有规格和在途方案，再按依赖生成新提案 preserve-project-plans、设计、必要的规格变更和任务清单。仅提案，不实施。把 P591 六处作为调查上限，不要求为凑数而改。优先补足 memory-and-deps 已有的磁盘接手要求；只有确需明确入口职责时才涉及 init-skill。核实与 optional-openspec、recommend-magic-context、isolate-agent-acceptance 的范围和先后关系；不得改其他变更或把未合入版本当作现行。改同一文件前必须有明确的协调顺序。

说明如何由 PM 在交付规划时保留完整可共享方案、图与权衡及可追溯的决定，不要求每次闲聊入库。覆盖 P591 的两个相反例子和旧项目已有文档；比较不拆页、引用已有正文、复杂时按需拆页。无权写入、敏感内容、版本未定、改意、延期、恢复旧记录时不虚构、不越权。不把记录方案当成批准实施，正式规格不重复，不因恢复规划增加角色权限。只改指引和模板的方案，不改命令、运行行为、默认文件生成或已有项目；不增加新手首单步骤、守卫、测试节或额外服务。指出可删重复，说明如何由非作者按实际阅读和现有依据验收。避免多个入口复制一份长规则。不得将本仓的版本、命名偏好或私有例子写成通用要求。

仅写 openspec/changes/preserve-project-plans/ 和 docs/team/reports/P592-dev.md。只读受控资料、使用本地 OpenSpec 工件命令；关闭遥测，验收为 openspec status --change preserve-project-plans、openspec validate preserve-project-plans --strict、git diff --check、git diff --cached --check、范围核对及报告提交前后各一次 bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"。不改产品、正式规格或其他记录，不读凭据、原会话和在用配置，不联网、运行产品、模型测试或全套检查。小步本地提交含 P592、Agent: dev；不推送不合并。报告交原始证据、取舍与未决项，非作者另行独立审阅。
