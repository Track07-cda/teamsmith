---
id: V214
title: 独立审阅只从任务表判断待办的方案
agent: dev3
deps: P522
category: verify
phase: opsx-verify
change: scope-pending-to-task-table
specs: board-and-status,watchdog,panel
deltas: -
branch: task/V214-scope-pending-to-task-table-proposal-review
---

# V214 · 核方案能否保住真任务并排除表外行

作者 dev2，固定干净检出 `/var/tmp/p523-review-b303c85b.GG8Rhk`，SHA `b303c85bc832f16c466150027ea4bce03ae0f974`，起点 `305166b7`。读 P522/P523 交付、原样本与四份方案工件、两份正式规格和 panel 保留的显示约定。对比代码与样本，不以文档校验代替判断。此单只审方案，不执行任务行为或实施。

- 顺着真实共享缓存、直读、按 ID 取行、事项与依赖判定审：是否只共用范围，不影响原样 CLI 和面板卡片、旧索引、报告归属或写入？窄读范围内表头必须由同一行确认，不拼表，支持现有中文/英文布局。验收是否确实覆盖纯中文 `编号` 和换序，而不是仍以 `ID` 开头就算覆盖？留意纯中文换序与保留旧 [5] 输出若确有冲突，给可检验的最小修正，不顺手重做旧展示。真重复、`closed/dropped/done`、完成验证结果链接、有效空表、无法确认表和读取失败必须能分别解释；不另加状态、公开入口或第二套范围判定。
- 对照两处**现有**脚本、变量可用时机和使用的真正入口：`--observers` 里带假字段且排在前面的同编号表外行会不会覆盖真任务？P913 真缺说明、P914 真实提示原样可达？新读命令是否仍在前后对照内？缓存/直读和关闭看板待办开关的效果在新旧分支都可分辨吗？原断言不被弱化，改动不迫使再跑一套。核原 `--select 11b` 实际有一边不会拉起、另一边有既存信号确实拉起，且不会接触在用 PM。任何未来旧行为对照点名执行路径，不能借未启动的项目或原本已存在的真待办声称观察到误启动。保留不动待命、投递、配额和普通提醒文字。
- 写清真正可见变化（摘要顶部数字和事项、Pulse 待办数字／巡检判断），与不变的卡片、列表、写入；只确认实施通过合并后的本项目 Pulse 重启边界，不执行重启。

确认两个 Git 身份和固定树干净；只在固定检出执行一次 `PATH="$HOME/.bun/bin:$PATH" TMPDIR=/var/tmp CI=1 OPENSPEC_TELEMETRY=0 openspec validate --all --strict`，其余只读源码和已存证据。不启动真实项目、测试、提醒、终端、验收或 npm。不改固定检出、主检出或方案。在本人工作树提交 `docs/team/reports/V214-dev3.md`，以 ACCEPT / NEEDS-CHANGES 开头；每处指出哪个用例、实际后果和最小纠正，不为空填问题。记录真实命令和输出，V214 / `Agent: dev3`，不推送或合并。结论不等于实施授权。

## 第二轮：原人、原分支，只核 R1–R3

首轮 `a10ec2b77ae3` 原始报告保留，PM 判定仍是 NEEDS-CHANGES。修订固定 `8e21bfb614f2741bca56afe316af7cb9f79a2c0b`，独立干净检出 `/var/tmp/p523-review-8e21bfb6.wXTs2u`。读 `git diff b303c85bc832..8e21bfb614f2`，应只变 `tasks.md` 与作者报告。只复看三条：纯中文换序如何与旧 [5] 分开；同一份带 ID 的输入怎样明确两种版本、缓存、开关与无误写；真表重复、有效空表和分开候选表头是否能互相区分。核对预计读数、状态准备时序、脚本入口/环境与所声称来源、旧 CLI 只在一次独立对照中使用。指出哪处确实不可能按计划达到，不再审已接受设计或添加新行为。

在该固定检出仅运行 `PATH="$HOME/.bun/bin:$PATH" TMPDIR=/var/tmp CI=1 OPENSPEC_TELEMETRY=0 openspec validate scope-pending-to-task-table --type change --strict --no-interactive` 及本仓既有 D226 的 `openspec validate --all`（同环境，不带 strict）。第一次全库 strict 失败记录保留；正式规格的 Git 树未变，不再次跑全库 strict 或改工具版本。其余只读，不执行真实 `digest`、试验、终端、巡检或测试，不改候选。原报告追加三项实质结论和命令/输出，原会话与模型、分支不变；报告更新后本地提交。
