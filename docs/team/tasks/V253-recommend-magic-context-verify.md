---
id: V253
title: 独立验收新项目可选记忆插件及旧配置保留
agent: verify
deps: P572,V251
category: verify
phase: verify
change: recommend-magic-context
specs: memory-and-deps,init-skill
deltas: -
branch: task/V253-recommend-magic-context-verify
---

先读 AGENTS、本人线程、OWNERSHIP、D226/295/311、P576 任务、方案审阅与 V251、reviews/P576.md。按 openspec-verify-change 核 PM 准备的只读独立检出 /var/tmp/p576-review.LtW6ez，95f410672e0296664dc17db5d94033e7a15ec750，树 4f8ddf8156a5ffc5509313edba2df14484734af8，基线 a622510f。确认身份、干净度、17 文件范围，读全套工件、正式规格对应条款、完整差异及开发报告。不得以作者判断代替事实。

首轮只做独立源码审阅。按设计和 tasks.md 挑战默认值/临时覆盖/普通重入/强制重建、选中与写入目标、未写键与空串、二次加载、诊断与实际能力、首次操作顺序、无插件能否依记录接手。关注原有行为测试被换掉是否留下缺口，核脚本退出码和单行 JSON 各字段真实语义、旧配置四态的文件恢复、依赖隔离、是否引用未准备或已污染的样例、选段是否覆盖原先断言与 §2、其它未改检查会否因默认值或文案改变失败。检查移交独立实测的矩阵与两个真实路径，给可复用证据及最小隔离建议。不把真实接手或检索当成本阶段已验。不勾 2.2。

本轮仅许可静态阅读、只读 Git、git diff --check、在固定检出下 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" 的 list --json、status --change recommend-magic-context --json、instructions apply --change recommend-magic-context --json。禁止运行产品、测试、安装、容器、锁、终端、模型、真实会话及接触在用设置，不准备执行材料、不改候选和中央记录。阻碍列证据、反例、影响和最小修法，通知 PM。本人分支仅交 docs/team/reports/V253-verify.md，首句结论，逐项依据与未验范围，不含个人身份、私人路径、会话内容；小步提交含 V253 与 Agent: verify，禁止推送合并。实测与合入后复核另行安排。
