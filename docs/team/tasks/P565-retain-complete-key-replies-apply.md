---
id: P565
title: 修复后续工具调用和提醒导致已完成关键答复漏存
agent: dev3
deps: P564,V242
category: code
phase: apply
change: retain-complete-key-replies
specs: key-replies,verification
deltas: -
branch: task/P565-retain-complete-key-replies-apply
---

先读 AGENTS、本人线程、OWNERSHIP、D226/295/306、reviews/retain-complete-key-replies-proposal.md（6c67b247 已 ACCEPTED）、reviews/V242.md 及 reports/V242-verify.md、V240 实验边界。按 openspec-apply-change 在本人工作树核根、status、instructions apply 并读全套工件与两份现行规格对应条款。涉及 Pi 事件与会话行为先完整阅读本机相关扩展文档、例子及事件来源，按 V242 引用定位。

仅实施获审的 1.1–1.4、2.1 代码、测试及三处指引。限 proposal.md:26 七份文件、本人报告、变更 tasks.md 中本人已完成项。每步核任务原文再修改，按实际完成情况记进度；有独立实测未完成的项留空并在报告列出，尤其不得勾 2.2。不要把实验取证、重复投递或备用分支带入产品。按 V242 逐项对照原六个状态与三个 Pi 用例的相反预期及所有直接事件构造，防止测试因缺字段走错路径或依赖时间、顺序判身份，保留其余断言和故障对照。优先复用现有写入、恢复和测试，不新增检查段、队列或配置。超范围、需改变提醒、Pi 接口、原存储或另作取舍即停报 BLOCKED。

本阶段验收命令替代通用命令，仅 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" 的 list --json、status --change retain-complete-key-replies --json、instructions apply --change retain-complete-key-replies --json、validate retain-complete-key-replies --type change --strict --no-interactive；node --check 分别核上述三份 mjs、git diff --check、暂存及基线范围检查，另静态核 TypeScript 和指引。禁止运行产品、测试、变异、真实 PM、实验、模型调用、容器或共享锁；不接触真实回复、现有会话、在用项目、提醒、待命或配置，不改正式规格，不安装、重启、发布或推送。独立验证另派。

每个可检查步骤在本人分支小步提交，含 P565 和 Agent: dev3。只交 docs/team/reports/P565-dev3.md，首句结论，列实际差异、原九例到替换项及保留项、证据与未测范围，区分本地静态和后续独立实测。不得写私人路径、身份或真实消息，不合并或写中央记录。
