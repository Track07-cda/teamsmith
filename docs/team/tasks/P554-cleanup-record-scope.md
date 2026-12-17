---
id: P554
title: 澄清一份验收记录不合格时其余目录的处理
agent: dev
deps: P544,V226,P552,V232
category: analysis
phase: propose
change: separate-maintenance-tests
specs: verification
deltas: verification
branch: task/P554-cleanup-record-scope
---

你是原提案作者。仅澄清 V234 W2 一处歧义，不重新设计清理策略。先读 AGENTS、本人线程、OWNERSHIP、D300、reviews/V234.md、原审阅和该变更及 verification 正式规格。核 docs/team/tasks/P122-tmp-sweep-fix.md:26,37,52–53、reports/P122-dev-bob.md:104–111、reviews/P122.md 第②项、现行脚本和既有反例；另读 git show 07d7742c:docs/team/reports/V234-dev-bob.md。P122 只作处理范围依据，不能恢复旧归属标准。

仅在 openspec/changes/separate-maintenance-tests/specs/verification/spec.md 的原有清理要求和相关场景内澄清本地验收记录缺失、未提交或含未提交修改时的逐项结果，含只此一项被拒、另有可独立证明合格目录两例。回到 P122 实际约定，保留单项拒绝、原场景名、全局错误、占用/归属不明、外项目、登记、锁和预览保护，不增加检查组，不改变执行行为。若其它表述有冲突只报告。W2 之外一律不改，不改正式规格、产品、任务清单和其他变更。

只做静态阅读、git diff --check 和 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate separate-maintenance-tests --type change --strict --no-interactive。不得运行其他校验、测试、自检、清理、安装、打包、模型、容器、team review 或共享锁。只写上述变更一份及 docs/team/reports/P554-dev.md，报告给出修改范围、事实依据、实际回执和边界，不含私人路径。本人分支小步本地提交 P554 与 Agent: dev，交非作者审阅，不推送合并。
