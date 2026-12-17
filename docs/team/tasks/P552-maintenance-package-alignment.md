---
id: P552
title: 将精简安装包方案与已定稿的四类指引对齐
agent: dev
deps: P544,V226,A28
category: analysis
phase: propose
change: separate-maintenance-tests
specs: init-skill
deltas: init-skill
branch: task/P552-maintenance-package-alignment
---

你是 P544 原作者。本次只按已审设计第 4 节对齐一条打包要求，不做产品或测试。读 AGENTS、本人线程、OWNERSHIP、D300/D301、P544/V226 及已审变更、A28 和正式 init-skill。比较 498bedd0 的 openspec/specs/init-skill/spec.md:364–391 与 openspec/changes/separate-maintenance-tests/specs/init-skill/spec.md:26 起 The CLI ships as one npm bin entry and the package carries what it runs。

仅改上述变更文件中的这条 MODIFIED 要求（含旧 two skills 标题），以正式四入口为准，不能退回两入口、丢掉缺新增角色页会被点名的反例或把真包检查改回 dry-run。保留已经批准的实包复用、声明与实际缺文件分别判定、wrapper 和原有排除项。若发现还需改其它条目，交回证据。不改正式规格、其它变更、已审决定或产品；P551 与本任务分开。无需重新写提案或重做整项调查。

只允许静态走读、git diff --check 和 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate separate-maintenance-tests --type change --strict --no-interactive。禁行为测试、打包安装、清理、模型、容器、team review 或共享锁。仅本人任务分支、小步本地提交 P552 与 Agent: dev，报告 docs/team/reports/P552-dev.md 列准确差异、依据、实际命令和边界，不含私人路径。交非作者复核，不推送、不合并。

06:10 UTC · b3d4959e 的阻塞裁定，取代上文不改正式规格的限制仅一行：同步修正正式 openspec/specs/init-skill/spec.md:375 与变更稿 :36 中相同的场景标题。两边均用 “The packed tarball carries the entry and the team guidance skills, and nothing of the ledger”，数量以两边已明确的正文为准。两处标题同一笔提交；正式规格除此行外逐字节不动，变更正文保持 38822ffb，历史定稿一律不改。保留第一次报错和单改失败记录，报告更新为实际结论。只对新配对核对 Git 差异、原授权的单变更 strict，再对正式说明用同一工具 validate init-skill --type spec --no-interactive（D226 普通校验），不扩大到全仓或产品。遇其它问题停报。
