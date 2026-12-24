---
id: P588
title: 恢复原 MIT 开源许可并保留后续使用说明
agent: dev-bob
deps: -
category: docs
phase: apply
change: -
anchor: none (infra) — 用户撤回许可切换，仅恢复原有项目法律文本和分发声明
deltas: -
branch: task/P588-restore-mit
---

优先按 D322 用户最新决定执行。先读 AGENTS、本人线程、OWNERSHIP。仅本人工作树和本任务分支，从派发的 dev 开始，不接续此前任务。核 0260364b2^ 即 f97ba04d0 与 v0.5.1 原始 MIT 文件，不下载、不改写历史。

仅逆转 0260364b2 的八份产品许可差异。根 LICENSE 逐字节恢复 f97ba04d0 并保留原署名；README.md 仅还原原 License 行，package.json 仅 license 恢复 MIT，skills/{handover,teamsmith,teamsmith-worker,teamsmith-init,teamsmith-config}/SKILL.md 仅 license 恢复 MIT。不要整份回退指引：其后两份有 P581/P586 的修改，必须逐字保留。第三方声明、历史记录与其它内容一律不动。无测试、依赖、版本或功能改动。

仅静态核实：全量项目有效声明无遗漏，八文件变化和原提交许可差异精确相反、原署名、JSON 其余键、五份 Skill、第三方及现有指引独立不变，git diff --check、--cached --check、范围对照。单独提交八文件，随后只写 docs/team/reports/P588-dev-bob.md，报告提交前后各核 bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"。各提交含 P588 及 Agent: dev-bob 尾注。只做本地工作，禁止联网、打包、运行产品或套件、安装、推送、合并或发布；由非作者独立离线核包。发现范围冲突即报。
