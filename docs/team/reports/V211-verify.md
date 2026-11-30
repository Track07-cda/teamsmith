# V211 · 普通巡检独立验证

agent: verify · status: PASS（最终合并版文件与证据核对） · time: 2026-11-30T13:06:59Z（原生记录）

branch: `task/V211-pulse-actionable-notices-verify` · PR/MR: -

**最终合并版 `22c48eca` 核对通过。** 它与实际通过首次摘要检查的候选 `562469b0` 拥有相同的 Teamsmith 技能树；相对初次合并版新增修改的三份文件也逐字节一致。候选实测证据仍适用于合并版，本轮没有重新运行摘要或巡检。

## 最终合并版 · `22c48eca57e4ca1881c8754ebcae2b33a4f94cb6`

两份固定检出 HEAD 符合任务书，均无已修改、未跟踪或忽略产物。被验候选 `562469b0a440ef95071c520fdae71b519fa0936f` 与最终合并版的 `skills/teamsmith` Git 树对象均为 `cdbaa2624ff0865149f02ec0af610ebc8ababc89`。相对初次合并 `27f3e14b2ed4` 只变这三份技能文件，实际文件 `cmp` 为 3/3：`scripts/lib/cmd-status.sh`、`scripts/lib/outbox.sh`、`tests/pulse-nudge-key.sh`。

`.pi/team/state/evidence/P519/cold-pass/` 中 20 项 SHA-256 全通过；候选报告与 `c99f26540142` 的文件一致，两份候选原生记录和前后快照分别与原件逐字节一致。记录绑定候选完整 SHA、独立执行者 `verify`、原生 `PASS`、实际 `digest_rc=0 state_diff_rc=0`；前后快照逐字节一致、两目录始终不存在、`state.diff` 为空。保存的两次 FAIL 未被这份最终记录改写。

```text
$ TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock TEAM_GATES='bash /var/tmp/v211-final.EW4VVy/run.sh' bash skills/teamsmith/scripts/team review P519 --dir /var/tmp/p519-final-22c48eca.wPMBe8 --branch 22c48eca57e4ca1881c8754ebcae2b33a4f94cb6
skills/teamsmith candidate tree=cdbaa2624ff0865149f02ec0af610ebc8ababc89 final tree=cdbaa2624ff0865149f02ec0af610ebc8ababc89
actual_bytes_match=3
cold-pass manifest verified; original native receipts and full snapshots match; state.diff is empty
✓ 门禁输出：docs/team/reviews/P519-verify.log（PASS，0s）
✓ 复验记录：docs/team/reviews/P519.md（PASS）
rc=0
```

原始记录和比对输出同存 `/var/tmp/v211-final.EW4VVy/`：`run.sh`、`outer.log`、`tree-and-byte-comparison.log`、`prior-evidence.log`、`changes-since-first-merge.tsv`、`P519-native.md` 和 `P519-native-verify.log`。默认超时 1800s，排队与执行的原生整秒读数均为 0。这里的 PASS 是合并文件和已有实测证据相符，不是合并版重新跑过产品。没有执行摘要、巡检、选段、整套或任何在用项目操作；交 PM 接收。

## 候选 · 首次摘要定点补验 PASS

**首次摘要定点补验通过。** 在一个没有项目状态目录、也没有发送队列的新项目里，只读一次摘要；两个目录读前读后均不存在，完整快照逐字节一致。P914 仍列为可派，已放弃的 P913 没有被建议派发，未发通知、入队或改任务。这段记录候选实测；最终合并版比对见上。

## 通知记录读取修正 · 固定候选 `562469b0a440ef95071c520fdae71b519fa0936f`

`/var/tmp/v211-ledger.K6z6M4/repair.diff` 显示，相对 `86c4fdd1` 唯一产品变化是 `cmd-status.sh:159` 直接拼通知日志路径，不再调用会建目录的函数；没有改动已有日志的读取条件。固定检出前后干净。新普通 Git 仓仅逐字节复制上次同四份输入；`paths.json` 确认真实 CLI 解析到新私有项目和文档。空环境、私有 HOME、会议目录和预备的 tmux 用户目录沿用上一轮，前后无监听；未预建项目 `state/` 或 `outbox/`。

```text
$ TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock TEAM_GATES='bash /var/tmp/v211-ledger.K6z6M4/run.sh' bash skills/teamsmith/scripts/team review P519 --dir /var/tmp/p519-review-562469b0.wtLA8k --branch 562469b0a440ef95071c520fdae71b519fa0936f
$ TEAM_PULSE_PENDING_BOARD=1 bash /var/tmp/p519-review-562469b0.wtLA8k/skills/teamsmith/scripts/team digest
digest_rc=0 state_diff_rc=0
- P914: Prerequisites are complete. Assign the task. Source: team status P914.
✓ 门禁输出：docs/team/reviews/P519-verify.log（PASS，1s）
✓ 复验记录：docs/team/reviews/P519.md（PASS）
rc=0
```

`before.jsonl` 与 `after.jsonl` 的 SHA-256 均为 `f5f8a83323ff456b26d7945f54d9607a4f390d2b2a98b66ec9e2d3e7d21167b0`；`state.diff` 0 字节。快照包括目录条目、文件内容和修改时间、缺失的状态/队列、通知与派发文件。没有清理后再取快照。P914 事项与 `86c4fdd1` 原件字节相同，P913 仅出现在看板的 `dropped` 行。原生 `verify`、排队 1s、计时 1s、默认超时 1800s。证据根留 `run.sh`、`digest.log`、`digest.rc`、`paths.json`、完整快照、`P519-native.md` 和 `P519-native-verify.log`；旧两轮 FAIL 原件未改。一次常规首次摘要，不重跑旧版、14 文件比对、选段、排序、投递或巡检，未改变在用项目；最终合并只按 PM 后续指令作文件与证据比对。

## 历史 · 首次摘要定点补验 FAIL

**修正已消除空队列目录，但首次摘要仍不是完全只读。** 在 `86c4fdd1` 上，P914 仍列为可派，已放弃的 P913 不列为可派；没有发通知、入队或改任务。首次读取通知失败记录时仍创建了空的项目状态目录，前后快照不同，原生复验返回 1。

## 首次摘要修正 · 固定候选 `86c4fdd1f254d39fe3918bcbacdfa55c4d429613`

使用 `/var/tmp/v211-first.JJsmqW/` 的新普通 Git 仓，四份输入逐字节复制自上轮一次性项目，无旧状态、安装链接、作业或队列。`paths.json` 证实项目与文档均在私有根内。私有 tmux 用户目录按任务书预建，`sockets-before.log`、`sockets-after.log` 均为空，目录无条目，未启动终端服务器。候选前后检出干净。`repair.diff` 记录队列读取改走不建目录的函数、原 observers 检查调整；本轮没有重复比对 14 文件或运行 observers。

```text
$ TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock TEAM_GATES='bash /var/tmp/v211-first.JJsmqW/run.sh' bash skills/teamsmith/scripts/team review P519 --dir /var/tmp/p519-review-86c4fdd1.Tcjvk8 --branch 86c4fdd1f254d39fe3918bcbacdfa55c4d429613
Before digest: project state and outbox absent; private tmux user directory empty, no private listener.
$ TEAM_PULSE_PENDING_BOARD=1 bash /var/tmp/p519-review-86c4fdd1.Tcjvk8/skills/teamsmith/scripts/team digest
digest_rc=0 state_diff_rc=1
- P914: Prerequisites are complete. Assign the task. Source: team status P914.
✓ 门禁输出：docs/team/reviews/P519-verify.log（FAIL，1s）
✓ 复验记录：docs/team/reviews/P519.md（FAIL）
rc=1
```

- **这次修对了什么。** 上轮 `27f3e14b` 的 `state.diff` 同时出现了 `state/` 和空 `outbox/`；新 `before.jsonl`、`after.jsonl` 均明确记 `state/outbox` 不存在。通知为空，P914 事项与上轮逐字节相同，P913 只有 `dropped` 看板行；看板、任务书、收件箱、通知、派发、队列和私有终端均无变化。
- **仍缺什么。** 本轮 `state.diff` 的实际新增对象仅 `project/.pi/team/state` 空目录，父目录条目和时间随之改变；`notify-knock.log` 未创建。`cmd-status.sh:1004` 调 `team_knock_pointer_failed_count`，其 `:159–166` 在判断日志存在前通过 `team_state_dir` 拼路径，而 `common.sh:2127` 会执行 `mkdir -p`。在没有通知日志的新项目，读摘要就能创建状态目录；修复需把这处读取换成不建目录的路径计算，同时保留已有失败记录的读取。
- 完整原件：证据根中的 runner、`outer.log`、原生 `P519-native.md` / `P519-native-verify.log`、`digest.log` / `digest.rc`、`before.jsonl` / `after.jsonl` / `state.diff` 和对照事项文件。实际执行者 `verify`，默认超时 1800s、排队 0s、主体 1s。没有重复摘要、运行巡检或重跑已过场景。该结果只改变首次摘要的验收结论，不推翻候选的提醒、排序或投递证据，也不证明合入完成。

**BLOCKED:** 交回 PM，请 dev 修正读取通知失败记录时建项目状态目录的路径。保留本轮原生 FAIL 和两个现场，不预建项目状态让检查绕过问题。

## 历史 · 合并版首次摘要 FAIL

**合并版 14 个交付文件与已验候选完全一致，摘要正确，但原生短核未通过。** P914 仍可派，已放弃的 P913 只在看板出现，不列为可派；没有发消息、写通知、入队或变更任务。首次打开摘要仍创建了空的发送队列目录和私有 tmux 目录，未达到本轮前后完全不变的检查。该目录创建路径在本次修改前已存在，不是合并引入的差异；不把原生 FAIL 改写成 PASS，不重跑。

## 合并版 · `27f3e14b2ed43ea7c332f35dd06ceae4bf5942a4`

- `/var/tmp/v211-merged.2zLiEG/object-and-byte-comparison.tsv`：按 `git diff --name-only 005dea56..0a314fc3 -- skills/teamsmith` 得到的 14 个交付文件，逐项比较了模式与 Git 对象、用 `cmp` 比较真实文件；14/14 一致。候选 `0a314fc31e97104ed2cdc88823f3ac2064b5227e` 与合并版两份检出前后均干净，无未跟踪或忽略文件。`openspec.diff` 只涉及 `tasks.md` 的 1.1、3.1、3.2 勾选和一段验收出处，仍明确未审核的正式交回缺少可验证来源，3.1 是两轮组合而非一次全过。此前候选证据可用于相同文件，不代替本轮原生结果。
- `private-inputs.txt`、`paths.json`：新建普通 Git 仓，只复制配置、看板、P913/P914 两份任务书；项目与文档绝对路径都在该证据根。空环境使用私有 HOME、tmux、会议目录；实际 CLI 来自固定合并版。`digest.log` 是唯一一次摘要调用，`rc=0`，显示 `todo 1`、无未读通知。`merged-action.txt` 和 `prior-action.txt` 字节相同：`- P914: Prerequisites are complete. Assign the task. Source: team status P914.`。P913 只在看板行显示 `dropped`，没有 `- P913:` 事项。
- `before.jsonl`、`after.jsonl`、`state.diff`：看板、任务书、收件箱、通知日志、派发文件均同前，原不存在的通知或派发文件仍不存在，没有队列条目或监听 socket。不同的是 `.pi/team/state/`、其中的空 `outbox/` 与私有 `tmux-1000/` 从无到有，因此 `state_diff_rc=1`。源码定位到 `cmd-status.sh:965` 的队列状态读取，经 `outbox.sh:1007–1013` 调用队列计数，最终用 `outbox.sh:840` 的 `mkdir -p` 取路径；基线 `005dea56` 同样有该调用链。未对基线额外运行摘要。私有 tmux 系统目录为空、滞留监听为零，不当成发消息或拉起 PM 的证据。

```text
$ TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock TEAM_GATES='bash /var/tmp/v211-merged.2zLiEG/run.sh' bash skills/teamsmith/scripts/team review P519 --dir /var/tmp/p519-merged-27f3e14b.ihnMqh --branch 27f3e14b2ed43ea7c332f35dd06ceae4bf5942a4
matched_git_objects_and_worktree_bytes=14
digest_rc=0 state_diff_rc=1
✓ 门禁输出：docs/team/reviews/P519-verify.log（FAIL，2s）
✓ 复验记录：docs/team/reviews/P519.md（FAIL）
rc=1
```

原生记录在该根另存 `P519-native.md`、`P519-native-verify.log`，runner、外层输出及完整快照同目录。默认超时 1800s，排队 0s，实际执行者 `verify`。未再运行摘要、巡检、选段或旧规则对照；未启动 PM，未动在用项目状态。

**BLOCKED:** PM 接收此轮原生 FAIL，并决定把既有的空目录创建另行修正，或明确确认只读验收是否允许空目录初始化。本人不改产品、不重跑、不宣布关单。

## 候选 · 第二轮 PASS（原结论保留）

**返修候选通过，可交 PM 审阅合入。** 旧待办数同为 0 时，巡检现在分别提醒实际审核通过的 A 和 B；只有新提交、还没有审核结果时，摘要给出来源但不催派单。恢复旧计数决定后，B 的实际审核仍通过，但提醒消失。之前漏跑的私有终端检查实际走完：两次同时巡检只入队一次，草稿不变，清空后实际提交，标签按精确分值排序。此段为候选阶段结论；合并版短核见上。

## 第二轮 · 固定候选 `0a314fc31e97104ed2cdc88823f3ac2064b5227e`

候选前后均干净。相对首轮 `a5dc3a7d` 的六文件差异见 `/var/tmp/v211-r2.HZH8yF/round2.diff`；唯一产品差异为 `pulse-actions.sh:75–79` 的 awk 输出路径变量更名。`--transitions` 与其余三个初轮通过的模式正文没改，`--observers` 仅修正一条计数预期并明确验证事项分列。§11b 和 §12b-h ⑥ 的测试正文没改。原生工件的任务数仍为 7/10：`tasks.md` 只改 2.5/3.1 的测试位置与调用说明；未改勾选、方案或差异规格。

| 本轮执行 | 结果 | 原件 |
|---|---|---|
| `TMPDIR=/var/tmp TEAM_TMP_KEEP=1 bash skills/teamsmith/tests/pulse-nudge-key.sh --transitions </dev/null` | 68/0，rc=0，18s | `transitions.log`；样本根 `/var/tmp/teamsmith-pulse-nudge-key-pm_skills-deb708fe.EnHLaa/` |
| `TMPDIR=/var/tmp TEAM_TMP_KEEP=1 bash skills/teamsmith/tests/pulse-nudge-key.sh --observers </dev/null` | 27/0，rc=0，16s | `observers.log`；样本根 `/var/tmp/teamsmith-pulse-nudge-key-pm_skills-deb708fe.XrVtsU/` |
| `TMPDIR=/var/tmp TEAM_SMOKE_KEEP=1 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --select 12b-h0c </dev/null` | 310/0/3，rc=0，148s | `guarded.log`；样本根 `/var/tmp/teamsmith-smoke-pm_skills-deb708fe.KFFFiR/` |
| 隔离副本恢复旧计数决定，再运行同一个 `--transitions` | 56/12，rc=1，18s；到达 B 具名断言且按预期漏报 | `contrast.log`、`old-rule.diff`、`restored.log`；样本根 `/var/tmp/teamsmith-pulse-nudge-key-old_rule-c0fbed6b.62t3kr/` |

表内 `.log` 文件均在 `/var/tmp/v211-r2.HZH8yF/`，同目录保留 `run.sh`、`anchor.sh`、`anchor-proof.log`、`preflight.log`、`results.log`、各命令退出值和原生两文件私有副本。

```text
$ TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock TEAM_GATES='bash /var/tmp/v211-r2.HZH8yF/run.sh' bash skills/teamsmith/scripts/team review P519 --dir /var/tmp/p519-review-0a314fc3.WaZVYm --branch 0a314fc31e97104ed2cdc88823f3ac2064b5227e
✓ 门禁输出：docs/team/reviews/P519-verify.log（PASS，200s）
✓ 复验记录：docs/team/reviews/P519.md（PASS）
rc=0
```

原生执行者 `verify`，排队 1s、运行 200s、默认超时 1800s；后台总用时 207.2s。私有 tmux 中读出真实 `TMUX` 和 pane，只供测试套件判断调用者身份；套件另建实际终端 `/var/tmp/.t-1000.G94aFZ/tmux-1000/default`，并确认原生锁由同一父进程链持有。两个私有终端地址收尾后均无监听，未把真实项目身份、收件箱或 tmux 地址传入。`0c` 的段落一致性静态检查输出 `ok 141 bad 0`。实际运行 `0,0b,0c,0d,2,5,12b,12b-h0c`；`12b-h0c` 145/0/0，83s；`12b` 是依赖，未单跑。`0b` 仍是相同三项 Pi 解析器条件跳过；完整未选键清单在 `guarded.log`，不是全套运行。

### 定点证据

- **审核提醒和关闭清理。** `transitions/` 两份原生记录和 `output-A.log`、`output-B.log` 绑定实际受检 SHA：A `1be2dcef73d5a302a81d595692cd04dbdf5d83fb`，B `81ae865b9f2325135a0b2b9927974b20795f43df`，均为干净独立 `PASS`。两个 `counts-*.json` 字节相同、八项及总数为 0。`tick-A.log` 先报 A；`digest-unhanded.log` 给出未交回 B、旧 A 和报告来源、`tick-unhanded.log` 不增尝试；B 实际审核后 `tick-B.log` 只报 B 并指示核对审核结果，不代派或宣称交回。`transitions.log` 正常记录 3 次尝试（A、需接手作业、B），审核尝试关闭前存在、关闭后删除，修辞改动、稳定重排和迟到回执不重发；旧作业、已收取结果和专用停工通知断言均过。这里是实际 CLI 和原生审核，对话终端是替身，不算实际提交。`observers/zero.log` 显示读完后 `todo 1`、无未读通知、另列 P913；面板计数与事项不混用。
- **旧规则对照。** `old-rule.diff` 只在一次性技能副本的 `cmd-watch.sh` 恢复历史空计数及正类别/间隔决定；保留现有审核解析和发送实现，输入与测试入口不变。对照的 A=`3d90a5ff69c1c161f8a4b92cd5c169187acef527`、B=`74eb1d5d65521a41d66f69877e99d194fbdd2bb8` 仍实际 `PASS`，两个计数 JSON 同为零且相同；`contrast.log:28` 在 `same-count B result is the new work inside the gap…` 明确报缺 B，B 的 CLI 已执行，整模式到达结果行。A 也被旧规则抑制，不把前面的失败当成 B 的证据。恢复后全技能目录 `diff -qr` 无差异，改动文件两份 SHA-256 均为 `ceda6b2a735c75b05d1351d95d512d89f9c4ae5af4d84f902f8bc3706be6dc63`；未重跑正常模式。
- **普通巡检确实入队和实收。** `p519-guarded/` 内 `paths.json` 证实私有项目。两个临时目录抵达同一个状态锁，日志断言只生成一次尝试、只入一条、记五项。`entry.before`、`payload.txt` 与 `digest.txt` 的任务顺序都是 `P519H P519L P519T P519Z P519N`：相邻大整数区分，同分按看板，无标签零分，负分末尾，高分验证中任务不入列。`digest-invalid.txt` 给出错误并保留 `P519L P519H P519T P519Z P519N` 看板顺序，修好不重发。等待锁时打开待命、以及受控读取待命失败，各未增加尝试或改动旧队列；恢复后只报 `P519After`。`cmp draft.before draft.after` 为 0，保留草稿期间 0 次提交；清空后 `drain.log` 实际投递 2 条，终端替身收到 2 次提交、队列清空，不是模型已读或 PM 接受。
- **会议和保留范围。** 源码恢复 `56` 段、索引明列 `56 → 55`；会议差异仅段首、注释、跳过或断言的说明编号，未改变准备、条件、载荷和比较值。复用首轮 168/0/0 及 `p139/` 私有终端样本，不重跑；首轮通过的 `keys`、`policy`、`migration` 与 §11b 同样保留。首轮真实失败与两份原生记录的私有副本均未覆盖。

### 当前 OpenSpec 结论

完整度：按 PM 定点范围，3.1 由首轮保留证据与本轮改动后的实测共同覆盖；3.2 已运行并证明旧决定漏报，非整套原样一次运行。正确性：首轮两份真审核漏报、新旧段号不一致、零计数错误预期和私有终端缺测均已关闭。保持原方案边界：不能从提交和报告证明未审核的正式交回，本轮没有造这个正例；原有同文通知身份/回放、真实模型与在用项目、§0b 的三项、其余未选段及合并版未验证。一致性：同一摘要和巡检读取、专用通知及原保护投递边界未改，检查范围符合新选择表。**当前 CRITICAL 0 · WARNING 0 · SUGGESTION 0**，限候选定点核对；不能据此宣告合并版或归档已通过。

第二轮本人分支账本检查：下列同一命令 `files=3235 hits=0 names=ok user=resolved`，rc=0；`git diff --cached --check` rc=0。

## 第一轮 · 历史 FAIL（原结论保留）

原生记录时间：2026-11-30T12:03:11Z。

**不建议合入。** 固定版 `a5dc3a7d321abea27b9562257e1cb99a68a38151` 漏报了两个实际独立审核的结果。A、B 都通过审核、旧待办数都为 0，但巡检读取审核记录时出错，两次均未报告结果。选段总计 **637 通过、2 失败、3 跳过**，原生 `team review P519` 返回 **1**。可派任务提醒、原有恢复路径和会议直达实测通过；并发巡检、普通提醒排队及标签排序所在的测试代码没有被本次命令选中。按任务书没有执行旧规则对照。

## 交付与证据

| 路径 | 内容 |
|---|---|
| `docs/team/reviews/P519.md`、`docs/team/reviews/P519-verify.log` | 原生记录：独立执行者 `verify`、固定 SHA、干净检出、0 忽略产物、真实 FAIL。 |
| `/var/tmp/v211.dzRHJT/` | `run.sh`、执行环境 `preflight.log`、完整 `normal.log`、`normal.rc`、`outer.log`、原生记录副本 `P519-native.md` 与 `P519-native-verify.log`、未运行对照的 `contrast-status.log`。 |
| `/var/tmp/teamsmith-smoke-pm_skills-deb708fe.8tny02/` | 段落计时 `sections.tsv` / `sections.log`，§59 五种模式 `p519-ordinary.log`，§11b 私有项目与 §55 `p139/` 中的原始通知、终端投递、队列与会议记录。 |
| `/var/tmp/teamsmith-pulse-nudge-key-pm_skills-deb708fe.sUw3Nd/` | §59 保留数据；`transitions/` 的 A/B 原生结果、计数、巡检、摘要、作业与直接通知记录，以及 `observers/` 的真实读数。 |

经核对，`a0d48508..a5dc3a7d` 只改了作者报告；`005dea56..a5dc3a7d` 的变更仅为已批实现、检查、说明与实施勾选，共 15 文件。候选前后 `git status --porcelain=v1 --untracked-files=all --ignored=matching` 均无输出。`417e642f` 是验前退回稿，不作为本轮基线。

## 发现与处置

### CRITICAL

1. **有实际审核结果也不会提醒。** `transitions/result-{A,B}.md` 是非作者真正运行的干净 `PASS`，`output-{A,B}.log` 写出分别核对的完整 SHA；两个计数 JSON 字节相同且 `total: 0`。`tick-A.log`、`tick-B.log` 同报 `awk: line 10: syntax error at or near =`，B 已到达具名断言才失败，不是准备未完成。`pulse-actions.sh:62–80` 把 awk 内建函数名 `log` 当变量赋值、比较和输出，语法错误使 `team_pulse_review` 把干净记录误判为未证实；`digest-unhanded.log` 正好显示 `Review record does not establish a clean, completed run`，应显示 B 已改变及上次审核 A 的来源。请由 dev 把解析变量改为非内建名称，并以同一真实原生记录验证 A、未交回 B、已审核 B。仅换预期字符串或改成手写审核记录不能修复漏报。
2. **这条验收命令没有跑到普通提醒排队、并发待命和精确排序。** `--select …,12b,…` 只运行 §12b 前部（102/0）；`smoke.sh:10250–10485` 的真终端分支在 `section "12b-h0c …"` 之后、`section "12b-pi …"` 之前，不在 §12b 的选中范围，且 `section-paths.tsv` 没有独立 `12b-h` 键。`normal.log` 把 `12b-h0c` 列为未跑，完整运行中没有 `12b-h ⑥` 输出及 `p519-guarded/` 现场。该结果不说明产品并发或排序失败，也不能算覆盖。PM 应修正工件 3.1 与验收入口的映射；定点运行真正包含 ⑥ 的既有选段，不增测试组。
3. **会议测试的段名和索引对不上。** P519 在 `smoke.sh:24746–24749` 把原 `section "56 …"` 换成 §55 内的普通打印，但 `section-paths.tsv:187` 仍声明 `56`。§0c 的实际错误是 `section-select: 未知 key：56`，不是执行变慢，也与 §55 真终端的 168 项全绿不矛盾。请由 dev 让段名、依赖和选择表一致，保留原会议实测，不删除 §0c 换绿。

### WARNING

1. **零计数样本仍有一个待派任务。** `pulse-nudge-key.sh:456–458` 清收件箱后，用启用 `TEAM_PULSE_PENDING_BOARD=1` 的 `pk_ready_cli digest` 断言 `0`。`observers/zero.log` 实际是 `待办计数         todo 1`，下方准确列出 `P913`；计数读者在开关开启时本来就计算 `todo`（`cmd-watch.sh:1028–1047`）。这是样本预期矛盾，不是面板把计数显示错。保留此处对计数与事项分列的检查；零旧计数仍有行动用现有 A/B 结果验证，不为凑出 0 改产品计数。

### SUGGESTION

无。

## 实际命令与输出

在固定检出读取 `openspec status --change pulse-actionable-notices --json` 和 `openspec instructions apply --change pulse-actionable-notices --json`，两次均成功。OpenSpec 1.16.0 输出 `spec-driven`、本地仓库根、四类工件、实施 `7/10`；已读所列 proposal、design、tasks、五份差异规格，使用项目生成的 `openspec-verify-change/SKILL.md`。实施方未勾的 1.1 不自动定性：下面区分预期的证据缺口与已复现的漏报。3.1、3.2 不改勾选。

```text
$ TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock TEAM_GATES='bash /var/tmp/v211.dzRHJT/run.sh' bash skills/teamsmith/scripts/team review P519 --dir /var/tmp/p519-review-a5dc3a7d.2lmBCe --branch a5dc3a7d321abea27b9562257e1cb99a68a38151
✓ review checkout: /var/tmp/p519-review-a5dc3a7d.2lmBCe @ a5dc3a7d3（…，干净）
✓ 门禁输出：docs/team/reviews/P519-verify.log（FAIL，201s）
✓ 复验记录：docs/team/reviews/P519.md（FAIL）
rc=1

$ TMPDIR=/var/tmp TEAM_SMOKE_KEEP=1 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --select 59,11b,12b,55 </dev/null
账本自查：14 段收口 · 增量 ✓637 ✗2 SKIP3 ｜ 结果行 ✓637 ✗2 —— 一致
== 选段结果 ==  ✓ 637  ✗ 2
rc=1
```

外层排队 1s、运行 201s，默认超时 1800s；后台总用时 206.4s。`normal.log` 证实内层由真实祖辈持 `/var/tmp/teamsmith-smoke.lock`，没有再次排队；两次样本审核使用 `transitions/private-review.lock`。运行环境由 `env -i` 构建，私有 HOME、Git 身份与调用者 socket 基址，短 socket 回退用 `/var/tmp`。实际私有终端 socket `/var/tmp/.t-1000.Vu0YDZ/tmux-1000/default` 长 41 字节，测试项目 `team paths` 指向私有项目；该地址收尾后没有正在监听的进程。保留测试根和 socket 文件，不触碰在用 PM、Pulse、收件箱或待命状态。

| 段 | 通过/失败/跳过 | 秒 |
|---|---:|---:|
| 0、0b、0c、0d | 3/0/0、0/0/3、8/1/0、9/0/0 | 0、0、2、1 |
| 2、4、5、3b、6、6i | 38/0/0、5/0/0、3/0/0、54/0/0、63/0/0、127/0/0 | 1、0、0、7、5、20 |
| 11b、12b、55、59 | 57/0/0、102/0/0、168/0/0、0/1/0 | 29、54、43、35 |

§0b 三项因私有环境找不到 Pi 的 `dist/core/skills.js` 而显式跳过；未改 `PI_DIST` 或重跑。未选键清单完整见 `normal.log` 的「这次不跑的键」（工具列出 127 键，含内部收尾键）；没有运行全套。

### 各项证据能证明什么

- **§59 五种模式都到达末尾，98/14，全段 35s，未单独计时。** `keys` 6/0 核实尝试记录和残缺记录不重发；`transitions` 55/13；`policy` 4/0 核对两种计数读法和设置；`migration` 8/0 核对旧记录不代替当前事项；`observers` 25/1。各条输出在 `p519-ordinary.log`。`observers/digest.log`、`pending.json`、`monitor.{json,txt}` 与 `detail.log` 证明已提醒事项仍在、未读从 1 到 4、只读操作保持文件字节与修改时间；`digest-failed-source.log`、`tick-failed-source.log` 展示 P913 来源问题未掩盖 P914，恢复不重发。唯一独立失败是上述零计数样本。
- **审核结果与任务交回不是一回事。** A=`4e4d6ae60b13bc4f7d89d4f31b1f9f93c278260f`，B=`b77b7f52ba189c96624a9a9c55ed9c0df660020b`。B 审核前已有新内容、新报告和无未提交文件的普通回合（`transitions/ordinary-turn`），该拍没有普通提醒；但由于 A 已读失败，不能把此现象认作完整的「新提交未交回」对照。B 审核后也没有通知；不把 A 的报告或 B 的审核当成交回 B 或 PM 接受。两个审核实际运行均为 `PASS`，外层 P519 则为 `FAIL`。
- **作业的正反证来自真实 CLI 与受控现场。** `digest-live-job.log` 显示当前作业归当前负责人，未列同目录旧作业 `old-check.job`；进程消失但未有完工记录时无接手动作。`digest-ended-job.log`、`tick-ended-job.log` 在补入完工记录后给出唯一一条核对结果的普通尝试；`digest-interrupted.log` 在收取记录落下后不再建议收取，显示停工建议及同一次专用通知来源，`deaths.log` 有 `nonce:fixture-v208`。这与总尝试期望 3 实得 1 一致：两个审核尝试丢失，作业尝试仍在。该次已见作业记录被清理；审核尝试从未建立，不能把关闭后无审核记录当作清理正例。§59 终端为替身，以上不证明 PM 终端实收。
- **重试边界是受控判断。** §59 在同一运行确认仅入队前明确的 `SHELL` / `NOPANE` 到边界才重试；通用 `offline`、`unknown-failed`、`queued`、`held`、丢失结果均未触发重试，读取待命失败不占用尝试。不是实际终端并发或排水的证据。
- **§11b 和 §55 接过真实私有终端。** §11b 运行中点名 `P519Ready`、引用任务来源、不重启、不重报；另一未运行样本从原有未读通知启动，非就绪任务替代，保持原恢复、配额和待命检查。§55 的中英文原消息仍可读，带或不带任务标记的来信、待在发起方队列且无共享回执的会议请求均未产生第二条普通提醒；真实终端中草稿不改，清空后原通知提交一次并排水，收尾回收私有会话和假 PM。§12b 前部通过只证明本轮实际执行的原入队、排水和草稿断言，不替代未选的 §12b-h ⑥。未给真实模型或用户发消息。

### Flip evidence · 未执行

`p519-ordinary.log` 同时有 `✓ native A/B leave the same old count snapshot after reading the originals` 与 `✗ same-count B result is the new work inside the gap…`。`contrast-status.log` 记录 `3.2 NOT RUN`：按任务书只有候选真正通过 B 才允许做旧规则对照。`old-rule.py` 是预备脚本，无一次性候选副本、无改动 diff、无对照退出值、未宣称恢复。没有用首次失败充当旧规则反证，也没有重跑正常批次。

## OpenSpec 评估

| 维度 | 结论 | 证据 |
|---|---|---|
| 完整度 | 原生 7/10；独立项 3.1 未通过、3.2 未运行 | 五份差异规格合计 7 项新增或修改要求、2 项移除。旧按计数选普通提醒与按类别重发不再进入 `cmd-watch.sh:584–597` 的运行中路径；该计数逻辑保留给未运行恢复。§59 已取到真实结果却不能识别，§12b-h ⑥ 无运行证据。 |
| 正确性 | 有通过，也有不通过和未验证 | `watchdog`、`board-and-status` 的审核识别失败；接手证据、受控重试、恢复和来源诊断有实际原件。`notify-and-inbox` 的原有直达、`panel` 新鲜计数与 `init-skill` 的 `[pulse]` 英文提醒有对应证据；没有把未运行的同文两信回放、真实模型、未获许可全套或实况部署写成通过。 |
| 一致性 | 主路径结构符合设计，审核读法及选段接入需修 | 共用 `team_pulse_actions`，普通锁在现有项目状态目录，投递沿现有守卫，启动恢复在独立分支；固定版没有改面板、标签读写、待命写入、安装或发布。新通知保留 `team digest` 指引，不带待命操作；已有设置键默认值与回退名保持。§55/56 段名接口与清单不一致。 |

**最终：CRITICAL 3 · WARNING 1 · SUGGESTION 0。** 不具备合入或收尾条件。按已接受方案，没有现成独立记录能证明「有新版提交和报告，但尚未审核时已正式交回该版本」；这个正例未验证、不另造记录，也不因 1.1 未勾把这条边界当缺陷。其余未验证：报告修辞/关闭后对既有审核尝试不重发（A/B 未建立尝试）、§12b-h 的普通并发/待命/标签/草稿实收、旧规则对照、§0b 三项与其余未选段、实际合并版。未增跑或补跑。

**BLOCKED:** PM 退回 dev 修审核记录读取、§55/56 的段名接入和零计数样本；确定 §12b-h ⑥ 的正确既有入口后，另给固定返修版与定点复验范围。保留本次失败原件。未改候选、需求或运行状态，未推送。

### 账本检查

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=/home/<user>/Documents/syncthing/Work/Projects/pm-skills/.worktrees/verify scope=published files=3235 hits=0 names=ok user=resolved
rc=0
```
