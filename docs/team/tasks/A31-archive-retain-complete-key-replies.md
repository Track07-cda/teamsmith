---
id: A31
title: 定稿关键答复逐条保存说明
agent: verify
deps: P565,V243
category: docs
phase: archive
change: retain-complete-key-replies
specs: key-replies,verification
deltas: -
branch: task/A31-archive-retain-complete-key-replies
---

仅按 D307 定稿 retain-complete-key-replies。先读 AGENTS、本人线程、OWNERSHIP、D226/D241/D306/D307、reviews/retain-complete-key-replies-proposal.md、reviews/V243.md、reports/V243-verify.md 最后两节及 2.2 的原证据、变更全部工件与两份正式规格。按 openspec-archive-change 和 A30 方式核非实施者、本地根、变更状态和所有前序已完成。只据 8b8aa32c、78d50b5a、3bad54d5 勾 2.2，加简短证据指针，其他勾选和工作范围不变，单独提交。不得将发布前真实模型 PM 标成已做。

核 6c67b247 以来除 tasks.md 外方案和正式规格未变、清单 6/6，读 archive 与 specs 指引。仅同步已审 key-replies 一条和 verification 两条 MODIFIED 原文；原故障标题见 V242，不另改名。先在 mktemp -d -p /var/tmp 本人私有副本演练 openspec archive -y retain-complete-key-replies，逐条核未涉及内容、顺序及原工件不变。无歧义才在本人任务分支同法定稿并对比结果。缺证、冲突、丢失要求、额外变化或需新取舍即停报 BLOCKED。只清理本人本轮演练目录。

按 D226 使用 OpenSpec 1.16.0、本机 Node、禁遥测。按 A30 做 openspec validate --all、bash skills/teamsmith/tests/spec-refs.sh --check、已有账本隐私检查和 Git 范围及字节对比；长检查用 team_bg_run。不得运行全仓 strict、产品、选测、共享测试、team review、安装、容器、模型或发布。仅本人任务分支小步提交 A31、Agent: verify，报告 docs/team/reports/A31-verify.md 结论在前，列真实命令、原始结果和边界，不含私有路径。不改中央记录，不合并或推送。
