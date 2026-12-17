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
