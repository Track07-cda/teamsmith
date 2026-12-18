---
id: V250
title: 核清三处测试报错和 Pulse 及验收排队说明的修订范围
agent: verify
deps: V237,V245
category: verify
phase: verify
change: -
specs: panel#The activity column is part of the default layout and stays bounded and session-scoped
deltas: -
branch: task/V250-maintenance-scope-review
---

0.5.2 仅方案，独立静态核对 D310 的维护范围。读 AGENTS、本人线程、OWNERSHIP、V237 与 V245 报告（后者 41 行起）、release-0.5.1 复盘。直接复用三处反引号报错已有证据，不重查现场。只核现行位置、最小修正与后续可证伪验法，避免顺手改测试逻辑。重点独立读 protocol.md §8c、§9b 及相应 panel、verification 条款、monitor/配置、真实验收排队代码：新模板值与未设置时的值、活动流与界面列是否一回事；上级运行持有锁的证明与记录有什么差别，是否可以只凭记录。对照 0.5.1，说明哪些文字确需改、哪些原本正确，不提行为改动。若需变更正式条款指出冲突，留给 PM。结论供版本汇总，不能当作产品验收。

只写本分支 docs/team/reports/V250-verify.md。仅静态阅读、git diff --check、报告隐私和范围核对。禁止运行产品、安装、测试、门禁、模型、容器，禁止读用户配置、会话、其它检出或修改其它文件。提交 V250 和 Agent: verify，不推送合并。
