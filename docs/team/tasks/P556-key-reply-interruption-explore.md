---
id: P556
title: 查明团队提醒紧随回复时关键回复漏存的原因
agent: dev2
deps: -
category: analysis
phase: explore
change: -
specs: key-replies#A marked source earns one automatic attempt only after final settlement
deltas: -
branch: task/P556-key-reply-interruption-explore
---

只读调查。按 AGENTS、本人线程、OWNERSHIP、openspec-explore 和 key-replies 现行规格工作。已知现场：一条有明确标记、成功结束并有落盘编号的 PM 用户答复后约 162ms 接到团队提醒。该答复的自动保存记录为 pending，未见 settledLeaf、attempt 或保存编号。手动补录和另一次正常自动保存可用。另有未写标记的遗漏，不能合并归因。现场由 PM 保管，勿读取任何会话、回复正文、状态记录或凭据。

核 scripts/reply-capture.mjs、实际 PM 扩展、提醒/收件箱/后台任务消息的送达路径和现有验证，按需只读本机已安装 Pi 的公开说明、类型及相关实现。还原消息结束、落盘、排队继续、最终结束时各方确切可见的事实；分清能证实和不能证实的先后及身份、预期规则与实现缺陷。尤其核实团队消息在回复已经发出后进入下一轮与同一轮中间步骤能否可靠区分；若现有事件不能区分则说明，勿猜时间阈值。比较最小解决路径及代价，包括是否可从投递时机解决、是否需要改规格或上游支持。保护普通排队输入、工具续跑、重试、取消、换分支、重复事件和一次自动尝试限制。不得自动补发历史 pending、扩大公开范围或推断正文含义。提出最小可否证验证方法，复用已有效证据。不得将调查结论当作实施批准。

只写本人任务分支 docs/team/reports/P556-dev2.md，首段回答问题，引用源码路径和行号，公开文本不带真实项目私密路径、标识、会话或内容。验收只做静态阅读、git diff --check、报告隐私检查。不执行产品、样本、测试、容器、安装或其他模型，不访问其他工作树、共享锁，不改配置、产品、规格或在用团队。提交 P556 和 Agent: dev2，不推送合并。
