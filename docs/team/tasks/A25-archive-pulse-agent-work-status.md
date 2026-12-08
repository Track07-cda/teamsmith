---
id: A25
title: 同步 Pulse 代理忙闲和后台作业的正式说明
agent: dev2
deps: P527,V217,P528,P529,V218
category: docs
phase: archive
change: pulse-agent-work-status
specs: panel
deltas: -
branch: task/A25-archive-pulse-agent-work-status
---

读 AGENTS、线程、OWNERSHIP、D241/D279、P526 正式方案和 `docs/team/reports/V217-verify.md` 末两轮、`docs/team/reviews/V218.md`。本席只做过 P528 只读诊断，未实施 P527/P529。确认记录只覆盖原已批准、已验证的说明写入和移档；不改产品、测试、Pulse 或其他项目。

在本人干净任务工作树检查 `team change status pulse-agent-work-status`，仅本任务可未完成。用 V217 第七轮 1.3/2.1/2.2/2.4、单变更严格/引用和 P527/P529 两次合并后证据逐项核对尚未勾的 1.3、2.1、2.2、2.4、3.1。有原件的标完成并引用准确证据，保留警告和未运行范围；如有无法确认的先写 BLOCKED，不把未验证的内容勾上或自行补跑。第一步小提交只更新该清单勾选并附证据位置，正文不改。

用本项目固定 OpenSpec 版本，按原生 archive 工作流，确认所有工件和任务完整。一次私有 `/var/tmp` 副本试做 `openspec archive -y pulse-agent-work-status`；只允许已审 panel 要求同步及五份对应规划文件原样移动（以实际状态图为准，不删任何工件）。核对正式说明未点名的要求、正文和顺序不变、已审文字不增删；报告明确空行与正文差异。对照原生私有结果后再在本席分支执行同一命令。如有正文偏差、冲突、额外写集或不完整工件则停。按 D226 只跑 `openspec validate --all`、`bash skills/teamsmith/tests/spec-refs.sh --check`、已有账本隐私检查与 Git 字节核对；不跑产品、全仓 strict、终端或发布。提交报告 `docs/team/reports/A25-dev2.md`、真实命令和退出值以及原件位置；不推送、不合并、不清理 PM/其他人的现场。