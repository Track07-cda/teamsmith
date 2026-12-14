---
id: P534
title: 查明不同项目验收互相等待的范围与最小调整办法
agent: dev2
deps: -
category: analysis
phase: opsx-explore
change: -
specs: verification#The hard timeout covers the gate run, not the queue
deltas: -
branch: task/P534-review-lock-scope-explore
---

用户已决定 0.5.1 调整验收排队，见 D283。只作只读调查，留给提案阶段；任何成果不得并入 0.5.0。读项目 AGENTS、线程、OWNERSHIP、verification 相关约定和现有证据（M23 报告、2026-09-21-gate-hygiene、gate-lock-*、gate-waiter-patience、D184）。不接触其他项目或会话，不给外部个案定因。

追清 team review 在任意 TEAM_GATES 前取锁的范围、直接 smoke/选段/自检、嵌套 review、性能读数、状态显示和清理命令各用什么锁。按 D283 比较最小可行方案，说明如何兼顾同项目不同检出/工作树、同名不同仓、显式 TEAM_SMOKE_LOCK、TMPDIR、祖先持锁与超时计时、旧版兼容及独立测试容器。尤其确认外层 review 取得项目锁后内层 smoke 是否会误认为机器锁已持有、深层调用是否反向互等；不用猜命令字符串决定。给出最小的跨项目并行、同项目串行、套件互斥、异常退出与旧版本边界的可证伪验收建议，观察真实执行先后，不靠秒数阈值。不新造配置或清单来规避问题。

只写 docs/team/reports/P534-dev2.md，首段结论，引用路径和行号，区分历史证据和未测假设。只允许只读查仓库及 git diff --check，不改产品/规格，不跑门禁、并发实验、模型、外部访问、真实机器锁或任何运行中的项目。提交带任务号与 Agent: dev2，不推送。
