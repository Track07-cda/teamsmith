---
id: P549
title: 设计 Teamsmith 开发分支合并默认授权
agent: dev2
deps: P548
category: analysis
phase: propose
change: authorize-development-merges
specs: init-skill,verification
deltas: init-skill,verification
branch: task/P549-development-merge-authorization-proposal
---

仅提案。先读 AGENTS、本人线程、OWNERSHIP、D297、P548 调查和评审、现行能力与角色拆分已有工件。用 openspec-propose 先确认 openspec list --json 所在根，再按实际工具建立 authorize-development-merges。仅写 openspec/changes/authorize-development-merges/** 和本人报告 docs/team/reports/P549-dev2.md。以初步授权为范围，未涉及的规格不改，需其他规格先带具体冲突返回。不要改现有 split-guidance-by-role 或写产品。

用户已经决定，重点是让默认规则能实际使用且不需逐个项目新设开关。P548 的证据用于判断最小变更。区分本地合并与远端另有授权；对照明确专用开发、兼任发布、目标不明、用户更严格限制和验收不合格等场景，核 PM 日常、启动、初始化和升级、验收结果与后续操作指引的一致性。不在共享 AGENTS 重写 PM 专属教程。核合入排队调整后的 cmd-review.sh:1801–1802 文字与角色调整的相互影响。尽量把独立授权解释单列为小增量，让两个顺序均不因覆盖整项旧条款丢失规则；确有前后依赖则明确哪一步必须等和如何核对。不要为解决冲突添加新配置、程序检查或改授权执行逻辑。按照 D295，由非作者审查实际分支用途与判断，确定性事实复用既有验证。保留合并后复核，不追求文案匹配或多轮真实模型试验。

验收仅限本提案静态检查：OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate authorize-development-merges --type change --strict --no-interactive、bash skills/teamsmith/tests/spec-refs.sh --check、git diff --check、账本隐私检查。既有历史限制按 D226 如实标明。禁止运行产品、实际测试、共享锁、安装或额外模型。仅本人工作树小步提交，带 P549 和 Agent: dev2；不推送、合并、切换其他工作树或改项目状态。交回独立审阅。

首轮修订：只处理主检出 reviews/V230.md 和 git show b3e83eee1242:docs/team/reports/V230-dev-bob.md 的 R1、R2、W1。允许在方案中纳入 scripts/team 已移除命令提示、合并前补交提示及关联指引文字，不改任何产品。复用既有反例、查明现有测试依赖，不增加自动化文字检查。原任务分支修订提案并附本人报告，原静态范围不变，交回原审阅者。
