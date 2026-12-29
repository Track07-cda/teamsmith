---
id: A33
title: 定稿普通任务流程和两轮验收说明
agent: dev-bob
deps: P585,V260
category: docs
phase: archive
change: optional-openspec
specs: memory-and-deps,init-skill,dispatch,verification,board-and-status,panel
deltas: -
branch: task/A33-archive-optional-openspec
---

只按 D327 定稿 optional-openspec，非实施者执行。先读 AGENTS、本人线程、OWNERSHIP，D226/241/311/323–325/327，reviews/optional-openspec-proposal.md、reviews/V260.md、reviews/P585-static.md 相关验收与保留记录、reports/P585-dev3.md、本案所有工件及六份正式规格。按本仓 OpenSpec 指引、openspec-archive-change 和 A32 方式执行。本人干净任务分支，确认从 dev 出发、P585/V260 和其余前序均 done，确认非实施者。仅本人分支写入，不操作主检出；不读其它会话或私有原始材料。

使用本机 OpenSpec 1.16，OPENSPEC_TELEMETRY=0，按需用 /usr/local/bin/node "$HOME/.bun/bin/openspec"。写前先 openspec list --json 核根和计数。核 cb20e08b9、e0a042585、14586a7af 至当前分支的六份正式规格、变更工件是否相符；对照 design §6，确认先定本案，记忆插件与规划保存提案不随本次同步。前序只勾 1.1；现在按任务逐项核实现和独立证据，只将有依据的 1.2–1.5、2.1–2.2、3.1、4.1–4.2 标完成，留简短指针、单独提交，核 10/10。保留选测边界、两处模型偏差、清理违规与更正、用户指定范围以外的资料保留；不写成全部清空或所有检查通过。证据不支持就列具体缺项停报，不补跑产品。

核 status、archive 和 specs 指引。先在 mktemp -d -p /var/tmp 本人独立副本预演 openspec archive -y optional-openspec，逐条确认 6 份共 10 改、6 增、1 删；已审正文、场景不遗漏，其余条款内容和顺序、Purpose 和其它变更不动。相符才在本人分支同法定稿并复比，日期目录只移动本案原件。若有冲突、额外修改或需改写原文即停报 BLOCKED。仅清本人此次已核无占用、无唯一内容的预演副本，不碰 V260 留存。

按 D226 验收：openspec validate --all、bash skills/teamsmith/tests/spec-refs.sh --check、git diff --check 及实际变化范围；报告提交前后按本仓固定 ledger-ban 行核对，保存实际回执，不预写结果。长检查用 team_bg_run。单独报告 docs/team/reports/A33-dev-bob.md，给出结论、范围、实际命令、退出码和未覆盖项。按任务小步本地提交，Agent: dev-bob。不跑全库 strict、团队实测、安装、容器或发布，不改产品、任何设置或其它任务，不合并推送。
