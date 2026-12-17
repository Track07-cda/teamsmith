---
id: P561
title: 纠正按文件选测试和测试窗口清理顺序
agent: dev3
deps: P558
category: code
phase: apply
change: -
specs: verification#A changed-path list selects the sections to run, or the full suite
deltas: -
branch: task/P561-maintenance-selection-and-cleanup
---

读 AGENTS、本人线程、OWNERSHIP、D294/295。仅维护测试纠错，读 D303、P558 和评审、verification/spec.md:1177–1219,1346–1352。仅可改 skills/teamsmith/tests/section-paths.tsv 的 6d 精确路径、同目录 task-model-routing.sh 中 stop_fixture_seat 的定义位置及本人报告。先静态确认是否有遗漏；若有反证先报。不得扩大目录匹配、修改选择算法或产品、删除原检查、改变现有窗口目标或新增吞错。已存在的预期无窗口情形就地注明，其他清理错误风险另报，不扩大本次修改。每项单独提交。无需新增永久测试，复用现有场景，另派非作者取证。

本人验收仅 git diff --check、git diff --cached --check、bash -n skills/teamsmith/tests/task-model-routing.sh 与静态阅读。严禁执行产品、选段、测试、模型、清理、终端命令或容器；不动当前团队。独立复验另行安排，报告不得声称运行通过。

交付 docs/team/reports/P561-dev3.md，首句结论，给范围、行号、实际检查及未证实内容。不写私人路径和真实会话。只在本人任务分支小步提交，含 P561 与 Agent: dev3。禁止共享锁、外部请求、推送、合并及中央写入。

12:56 UTC · V238 原件见 git show 606fdc53:docs/team/reports/V238-dev2.md 末节。6d 选段已证实，不重做。候选 --check 另报 8 处，现限同一任务追加修正：仅 section-paths.tsv 的 6b、19、34 三行声明所缺精确路径，核对 40 的 smoke.sh:23108 确为外部样本自建文件且无文件名依赖后，仅改该行两次文件名为独立样本名，保留真实提交、工作树和断言；如有反证先报。不得给 40 虚加本仓 README 依赖、加通配、改选择器、改其他检查或掩盖失败。不改原 6d 和清理修正。本人只做既定静态检查及 bash -n skills/teamsmith/tests/smoke.sh，严禁实际运行或复测。更新本人报告，变更分步提交。
