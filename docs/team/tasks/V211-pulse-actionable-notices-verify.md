---
id: V211
title: 独立实测普通巡检何时提醒 PM、先报哪项
agent: verify
deps: P518,V210
category: verify
phase: opsx-verify
change: pulse-actionable-notices
specs: watchdog,board-and-status,init-skill,notify-and-inbox,panel
deltas: -
branch: task/V211-pulse-actionable-notices-verify
---

# V211 · 对实际巡检、任务摘要与原有通知做一次独立核对

实现者 dev；本席未参与本变更的方案或实施。PM 已固定干净独立检出 `/var/tmp/p519-review-a5dc3a7d.2lmBCe`，完整 `a5dc3a7d321abea27b9562257e1cb99a68a38151`，最后产品提交 `a0d48508`，实施起点 `005dea56`；`417e642f` 是验收前退回的首稿，不是已验版本。先读 AGENTS、本人线程与归属、P519 任务末段、固定检出的作者报告、已接受方案 `82372e77`。按 verify skill 在固定检出读取原生 `openspec status --change pulse-actionable-notices --json`、`openspec instructions apply --change pulse-actionable-notices --json` 及所指工件。工件 3.1、3.2 是范围；不因 1.1 未勾就推断缺陷或擅自勾上。区分设计明知不能证明的交回与本来应可证明的结果。

从本人工作树执行原生 `team review P519`，保留真实外层身份、共用锁和默认超时；外层允许仅写主项目的 `docs/team/reviews/P519.md` 和 `docs/team/reviews/P519-verify.log`。先核对固定检出 HEAD、无工作树/忽略文件，确认前述作者提交与候选之间只改了报告。本人用 `mktemp -d -p /var/tmp v211.XXXXXX` 建证据根。runner 内从空环境传所需的真实程序 PATH、私有 HOME/Git、私有 tmux socket 基址、`TMPDIR=/var/tmp`（短 socket 回退也在 `/var/tmp`），以及外层已经取得的原生锁上下文；不得把真实 TEAM 根、TMUX、Pi 身份、凭据或现网收件箱传给试验，不伪造持锁/跳锁。内部测试自有的小审核用其独立锁，不向外层锁再排一次。写前确认私有路径/终端与在用项目不相交。不能确认就保留原因并停，不向在用 PM 发测试消息。只保留本轮现场；不得清理他人目录。

```bash
TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock \
 TEAM_GATES='bash /var/tmp/<本人证据根>/run.sh' \
 bash skills/teamsmith/scripts/team review P519 \
   --dir /var/tmp/p519-review-a5dc3a7d.2lmBCe \
   --branch a5dc3a7d321abea27b9562257e1cb99a68a38151
```

1. 按 3.1 在独立源一次运行 `TMPDIR=/var/tmp TEAM_SMOKE_KEEP=1 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --select 59,11b,12b,55 </dev/null`。沿用选择器自动带入的前置段，不另跑四遍。完整输出写磁盘，不用 `tail` 代替日志。记录各段和 §59 五种模式实际到达的位置、失败、跳过、耗时与退出值。结论引用同次真实证据：两个提交的旧计数相同但 B 的审核结果有新通知；只有新提交并没有交回时不催派单；同目录旧作业不顶替本次、完成与收取分开、接手与专用停工通知不重复；关闭清理。并发巡检与待命、草稿/实际排队/排水、中英文原消息与会议、标签精确权重及同分顺序等以原 2.1–2.6 对应记录判定，不另加场景。区分真实 CLI、小范围可控结果、实际私有终端，模拟的投递不算终端实收。
2. 按 3.2，仅当上一步的正常 `--transitions` 已实际走到且通过 **B 同计数的新结果** 对照，才在一次性副本只恢复旧的普通巡检按计数/类别决定发送这一处，使用同一候选、同样的输入与原 `--transitions` 入口跑一次 `TMPDIR=/var/tmp TEAM_TMP_KEEP=1 bash skills/teamsmith/tests/pulse-nudge-key.sh --transitions </dev/null`。保留改动的 diff、真实 A/B 输出与命名断言、退出值；不能用身份/准备失败或较早的失败代替 B 的对照。恢复副本并比对字节，不再跑相同正常模式。若正例没走到、运行记录不完整或不能分辨来源，记未验证和具体缺口，不自动重试、不以失败的准备冒充通过。

两步在一个本席后台批次内串行；`team_bg_run` 后结束回合，完成通知再收，最终原生退出反映真实结果。留 runner、完整输出、原生记录、测试临时根和可复查的原始日志/队列内容/画面。报告先给结论、各项证据路径和边界，再按 verify skill 给完整度/正确性/一致性；只在本人分支提交 `docs/team/reports/V211-verify.md`，带 V211 和 `Agent: verify`。不改候选、规格或现行看板，不运行全套、不重启在用 Pulse/PM、不调整待命或标签、不发版、不推送。合并后由同一人按另给的固定合并版做短核，本轮不做。

## 首轮已接收为 FAIL；新候选固定前不运行

报告 `315ec97115cc`、两份原生记录及 35 份相关材料已另存 `state/evidence/P519/round1`（相对项目 `.pi/team/`）；保留原目录，勿覆盖。PM 已确认测试源码的段边界：`12b-h0c` 带 `12b`，真正的 ⑥ 在前者；会议真终端原本在 56，依赖 55。继续用同一席位/会话。**等 PM 给固定检出和 SHA 后**，一个新证据根、一次原生 `team review P519`，只做以下补验：

- `pulse-nudge-key.sh --transitions` 和 `--observers` 各一次，留原始输出（`TMPDIR=/var/tmp TEAM_TMP_KEEP=1`）；证明 A 提醒、B 未交回仅显示、B 真审核后同计数有新提醒，关闭前确有审核尝试而关闭后删除；以及零未读与仍可派的一项分别真实显示。其它三种模式和 §11b 不重跑，核对相应未改部分。
- 一次 `TMPDIR=/var/tmp TEAM_SMOKE_KEEP=1 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --select 12b-h0c </dev/null`，含必需前置段及首轮失败的 0c 入口检查。不再单跑 12b。保持真实审核锁父链；首轮 `/usr/bin/tmux` 为 3.7b，runner 清掉了真实项目的 TMUX，单建空 socket 目录并不会使 ⑤⑥ 可运行。保持 `env -i`，使用可核对、由本轮单独创建的私有终端身份使 suite 建立其自己的私有终端；不传入团队实际 socket、不捏造 TMUX 或关闭原有安全检查。核实 ⑥ 的命名断言、`p519-guarded/` 下入队原文、同时巡检、待命开关、草稿及排水均实际到达，不把 SKIP 当通过。外层已取锁时不要把实测交给失去原父链的另一台 tmux server 自行再排外层锁。
- 用源码/选择清单比对恢复的 `56 → 55` 和首轮已过的会议样本；若除了段首和说明没有改过行为、准备和断言，复用首轮 168 项与原始私有终端记录，不重跑这组。若字节差异涉及行为，先列出，不擅自扩大范围。0b 的三项沿用原跳过，不修环境来扩大测试。
- 正常 `--transitions` 实际通过原定 B 对照后，再按 3.2 在隔离副本做一次旧计数决定对照并还原；仍需到达 B，不把准备失败或早退当反例。逐项记录实际结果，任何未过如实交回，不自动重试。

**第二轮已给固定版：** `0a314fc31e97104ed2cdc88823f3ac2064b5227e`，干净检出 `/var/tmp/p519-review-0a314fc3.WaZVYm`。原分支、模型、会话和执行者不变，按本节补验，不执行上面的首轮整批。原生 `team review P519 --dir /var/tmp/p519-review-0a314fc3.WaZVYm --branch 0a314fc31e97104ed2cdc88823f3ac2064b5227e` 可替换中央的旧两份：旧件已比对并另存。其余报告和源记录不得覆盖。作者读出旧 A/B 的字段成功不是新巡检提示的证据。

## 已接受候选；合并版只做文件比对和一次只读摘要

接受 `e7c1fa629694`，三项正常结果 68/0、27/0、310/0/3；旧规则在真正审核过 B 后未发 B，首轮故障、第二轮正常结果及一次旧规则对照的原件均保留。本次固定合并版 `27f3e14b2ed43ea7c332f35dd06ceae4bf5942a4`，独立检出 `/var/tmp/p519-merged-27f3e14b.ihnMqh`；参考候选 `/var/tmp/p519-review-0a314fc3.WaZVYm`。中央候选记录与 64 份相关材料已比对另存，可以由新原生记录替换。仍由原会话从本人工作树调用 `team review P519 --dir /var/tmp/p519-merged-27f3e14b.ihnMqh --branch 27f3e14b2ed43ea7c332f35dd06ceae4bf5942a4`，原生锁与超时不改。

1. 核实两份固定检出与干净状态。用 `git diff --name-only 005dea56..0a314fc3 -- skills/teamsmith` 取得 14 个交付文件，逐个比对 Git 对象与实际字节，报告两个 SHA 及计数。没有产品差异才复用此前证据。工件仅补勾与验收出处，3.1 由两轮组成，不声称最终版整批通过；1.1 保留原定不可证的未审核交回。
2. 新建 `mktemp -d -p /var/tmp v211-merged.XXXXXX` 私有环境和独立普通 Git 项目，从第二轮 `.../teamsmith-pulse-nudge-key-pm_skills-deb708fe.XrVtsU/observers/repo` **只复制**项目的配置、看板和 P913/P914 任务书（普通文件）。不复制 .git 指针、安装链接、旧作业、队列或凭据，不改旧样本。与首轮相同在 runner 内从空环境传必要 PATH、私有 HOME/短 socket、独立会议目录，实际 CLI 必须是合并检出的 `skills/teamsmith/scripts/team`。在私有仓库先核 `team paths` 的项目和文档绝对路径；沿用 `TEAM_PULSE_PENDING_BOARD=1`，只调用一次 `team digest`：P914 的可派动作应有并与原 `observers/digest-withdrawn.log` 对得上；已放弃的 P913 不得列为可派。留原输出与调用前后的看板、通知文件（包括原不存在）、派发/队列状态读数，确认摘要不发消息、不变任务。如环境/前提不成立即记录，不把无关页的正常退出算通过。

只做这项合并版短核，不发真实消息、不启动 PM、不跑 `watch --once`、不重跑选段/旧规则。按原范围补本人报告，保留原始输出、回执和临时根供接收，之后等 PM 关单。

## 合并版首次摘要 FAIL 已接受：现在不重跑

`76c0e13ae2d3`、`27f3e14b2ed4` 的两份原生记录和实际前后状态已另存 `state/evidence/P519/merged-first/`。任务判断、无消息、14 文件一致均保留。首次读取创建了项目的空队列目录，这项不通过，已交回 P519。新候选固定前不执行。届时沿用该次一次性项目的四份原输入和同一检查，在另一处私有普通 Git 仓从**没有项目 state/outbox** 开始；不在旧现场重跑、也不预建项目 state。tmux 自身的私有 `tmux-$(id -u)` 运行目录可在取前照前按正常权限准备，不启动服务器、不删比较项。仍逐项比对项目路径、原件和队列的前后状态，只执行原失败的摘要读取；不重跑排序、投递或整组选段，不重跑旧对照。原生记录保留各轮各自的真实判定。

**补验版本已固定：** `86c4fdd1f254d39fe3918bcbacdfa55c4d429613`，干净检出 `/var/tmp/p519-review-86c4fdd1.Tcjvk8`。原验证者在自己工作树原会话发起一次 `team review P519 --dir /var/tmp/p519-review-86c4fdd1.Tcjvk8 --branch 86c4fdd1f254d39fe3918bcbacdfa55c4d429613`，不要执行上面较早的整组选段或 14 文件检查。参考上轮 `/var/tmp/v211-merged.2zLiEG/run.sh` 的四份输入（`project/` 内）、身份隔离、原始快照和 P914/P913 的输出对照。真实摘要 CLI 必须改用这次固定检出。取快照前核实项目 `state` 原不存在；私有 tmux 用户目录在准备阶段建好，始终不能有活动服务器。前后快照保留缺失目录和文件、目录条目、内容和时间，明确让差异导致非零。不得复制旧 `state` 或预建队列来取得通过。只读一次真实摘要，不发消息，不运行 `--observers` 或 `watch --once`。旧原生 FAIL 已在 `merged-first` 保存并核对，可由本轮中央记录替换；另存本轮原件并更新自己的报告。通过后如合入时产品树完全相同，同一验证者只比对合并版产品及证据，不再运行摘要。

**此轮已接收为 FAIL，不是待执行的命令。** `cded0419ba12` 及 20 份材料存 `state/evidence/P519/cold-first/`。`86c4fdd1f254` 不再创建 `outbox/`，仍会新建空 `state/`，已交原作者修正读取 `notify-knock.log` 的路径。等 PM 给出新固定提交和检出后，再在新的无 `state/` 私有项目以相同四份输入执行一次同样的 `digest`；保留这两轮 FAIL，不重跑未受影响项目。

**当前补验：** `562469b0a440ef95071c520fdae71b519fa0936f`，独立检出 `/var/tmp/p519-review-562469b0.wtLA8k`。从本席位运行一次 `team review P519 --dir /var/tmp/p519-review-562469b0.wtLA8k --branch 562469b0a440ef95071c520fdae71b519fa0936f`。复用 `/var/tmp/v211-first.JJsmqW/run.sh` 的隔离、四份输入、完整快照和一条真实 `digest`；仅更新这次 SHA、CLI、私有新目录和原件的引用。上轮 `state/` 为空仍算失败；这次读前读后都必须不存在，不能创建后再清掉。保留 `P914`、不建议派 `P913`、没有消息和任务变动的原判断。两轮失败原件已经分别保存，新的原生结果和本人报告照常交回。不要重跑其他选段、旧版或上轮已比过的 14 文件。

**最终合并后的唯一检查：只比对，不运行摘要。** 候选 `562469b0a440ef95071c520fdae71b519fa0936f` 的一次首次摘要通过，报告 `c99f26540142` 与两份原生记录在 `.pi/team/state/evidence/P519/cold-pass/` 已逐字节保存并校验。合并版 `22c48eca57e4ca1881c8754ebcae2b33a4f94cb6`，干净检出 `/var/tmp/p519-final-22c48eca.wPMBe8`；候选检出 `/var/tmp/p519-review-562469b0.wtLA8k`。同一验证者在自己工作树原会话执行一次 `team review P519 --dir /var/tmp/p519-final-22c48eca.wPMBe8 --branch 22c48eca57e4ca1881c8754ebcae2b33a4f94cb6`，短检查仅确认两个 SHA/干净状态、`skills/teamsmith` 整树对象相同、相对初次合并 `27f3e14b2ed4` 这三份技能文件（`scripts/lib/{cmd-status,outbox}.sh`、`tests/pulse-nudge-key.sh`）实际字节与候选相同，并核对 `cold-pass` 的既有实际 SHA、原生 PASS、完整前后快照与空差异。如不全相同就写出差异并停止，不自行扩大执行。原件另存，补本人报告。不得再跑 digest、巡检、选段、整套或实机操作。
