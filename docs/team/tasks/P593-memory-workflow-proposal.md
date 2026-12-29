---
id: P593
title: 按普通任务定稿修订记忆插件依赖和首次使用方案
agent: dev2
deps: P572,V251,P585,V260
category: analysis
phase: propose
change: recommend-magic-context
specs: memory-and-deps,init-skill
deltas: memory-and-deps,init-skill
branch: task/P593-memory-workflow-proposal
---

你是 P572 原作者。只修订已审提案，依 D311、D320、D327–328、optional-openspec design §6，不恢复 P576 实施或 V253 实测。先读 AGENTS、本人线程、OWNERSHIP、上述决定、原案全部工件和 reviews/recommend-magic-context-proposal.md。写前 openspec list --json 核根。本人任务分支从 dev 建立，**普通任务定稿的只读底本**为 57ed81a31f767a2d9bab59b3402be265bd70a9d5，直接 git show 该提交的 openspec/specs/{memory-and-deps,init-skill}/spec.md、openspec/changes/archive/2026-12-29-optional-openspec/design.md §6 和 docs/team/reports/A33-dev-bob.md 的冲突。该版本不是 dev，dev 尚有旧标题；不得从旧正式条文直接修，不切换或合入他人分支。

仅改授权的后案五份工件及本人报告。按 §6 逐场景保留普通任务及既有项目两类流程、两项独立检查和初始化例外，只叠加已审记忆差异，去掉过时的删除/新建和重复 JS 修改。同步方案、设计及任务里旧标题、先后顺序、初始化与重建影响，保留原政策、反例和验收边界，不勾实施任务。核对共用指引、模板、配置、脚本及原有测试涉及的衔接位置，报告仅列差异与证据。不得改正式规格、前案、其它变更、产品、测试、检查工具或配置，不读私存资料，不启动容器/模型，不合并推送。

本人分支执行 git diff --check、OPENSPEC_TELEMETRY=0 openspec validate recommend-magic-context --strict、openspec validate --all（D226）、bash skills/teamsmith/tests/spec-refs.sh --check，使用本机 1.16。引用检查支持前案新增标题，未合并状态不是最终证明。PM 另备组合版本交非作者独立复核，不在本任务定稿。任何新增产品取舍、冲突或检查失败停报，不绕过。长检查 team_bg_run，按任务小步提交及 Agent: dev2；docs/team/reports/P593-dev2.md 单独提交，列真实命令、退出码、覆盖与未验边界，按固定行提交前后检查 ledger-ban。仅本地交付。
