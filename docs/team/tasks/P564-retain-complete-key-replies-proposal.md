---
id: P564
title: 按每条完整答复修复关键回复漏存的方案
agent: dev2
deps: P562,V240
category: analysis
phase: propose
change: retain-complete-key-replies
specs: key-replies,verification
deltas: key-replies,verification
branch: task/P564-retain-complete-key-replies-proposal
---

仅方案。先读 AGENTS、本人线程、OWNERSHIP、D226/D295/D306、P556/V236 与 P562/V240 报告和审阅。P562 已完成探索，V240 是可行性证据，不是候选验收；不重做实验。按 openspec-propose 在本人工作树确认项目根、上下文与所需工件，基于现行 key-replies 及 verification 起草最小变更。仅在既有测试保留要求确实冲突时才写 verification 的精确修改，否则明确其无须变化。不得回退已合入的其他条款。涉及 Pi 生命周期先按项目规则读本机相关扩展文档、示例和实际事件来源。

核 key-replies/spec.md:257 起、reply-capture.mjs 的消息、绑定、结束和恢复路径、team-reply.ts、reply-capture 原测试及相邻指引。按 D306 定案区分一条成功答复之后另起工具消息与同条含工具、无提醒的单独续跑、排队提醒、两条同文与同事件重复。区分单条结束状态和整轮取消、异常或没有结束证据，核误绑定、会话分支变化、旧 pending、重启恢复和多条保存时单条出错的原有约束。只解决已批准的漏存，不改投递时机，不按正文猜身份，不另建队列或存储。若需批准范围外的新取舍，列出具体冲突交回，不自行扩展。

结合 V236/V240 的事实与限制设计最小可证伪验证：列出现有相反断言和替换依据，不减少无关覆盖，不扩建测试系统。区分可复用原版事实、修订版独立实测、合入版复核及发布前一次性真实 PM 验证；明确在保存、编号、正文、操作次数和正常结束前后的可见结果上如何判定，不用脚本猜语义。实验专用记录和重复输入逻辑不得放入产品。

仅本工作树提案写入及本人报告；允许只读源码与 Git、禁遥测的本机 Node + OpenSpec 1.16.0 提案命令、validate retain-complete-key-replies --type change --strict --no-interactive、git diff --check 和报告隐私核对。不得实施、修改正式规格、执行产品/测试/实验、访问真实会话或回复数据、调用外部服务、占用共享锁、安装、重启、推送或合并。报告 docs/team/reports/P564-dev2.md 结论在前，附范围、依据、检查结果及未验证项，不含个人身份或私有路径。小步本地提交 P564 与 Agent: dev2。
