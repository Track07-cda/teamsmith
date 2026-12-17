---
id: V236
title: 独立核对定时提醒与关键回复漏存的关系
agent: verify
deps: -
category: verify
phase: verify
change: -
specs: key-replies#A marked source earns one automatic attempt only after final settlement
deltas: -
branch: task/V236-key-reply-interruption-review
---

仅独立审查 P556 调查结论和确定最小反证，不批准改产品。读 AGENTS、本人线程、OWNERSHIP、D213–216、D295、P556 任务书，PM 已备只读 /var/tmp/p556-review.FeEzOv @ b0f91a544689f13bd03a03764d2ac654959fc59d（相对 101e072e 仅 docs/team/reports/P556-dev2.md）。PM 核对当时原始记录：正常 stop 的标记答复已绑定到条目，始终 pending，没见最终见证或尝试，约 162ms 后的相邻条目确为 custom_message team-reminder。没有实际 agent_settled 事件时序证明。不要读取真实会话、正文或用户状态。

独立核对已安装 Pi 公开类型、事件实现与本仓真实入口、key-replies 和 agent-self-reminder 相关条文、原有用例，优先挑战 P556 的解释：同一活动继续与另起活动如何区分、哪些事实不能倒推、潜在误发或误退待命的风险。核候选建议有没有漏掉更简单、能保留真实提醒原提交和观察语义的办法，若无证据直说。只围绕已确认的定时提醒，收件箱和后台通知只作边界，不展开别的功能。不需要新机制或复述整篇原报告。

给出最短的可证伪实测建议：用现有真实 Pi、真实两个扩展、受控回复、无外网无真实模型，区分正常时机与提醒先排队时机，以顺序不以毫秒判定，记录原始事件与保存次数、编号及提醒只被观察一次、原绑定待命不越代。明确如何在不改变被测时序的情况下观察，不写实现。若测试依赖不具备，指出缺口。交付仅本人任务分支 docs/team/reports/V236-verify.md，首句说明结论与证据限制，列路径行号。不得披露真实用户路径或现场标识。验收仅只读源码和文档、只读 Git 及 git diff --check、报告隐私检查。禁启动程序、测试、样例、会话、容器、校验程序、模型、共享锁或清理；不改产品、配置或规格，不推送不合并。提交 V236 与 Agent: verify。
