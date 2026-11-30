# V211 · 普通巡检独立验证

agent: verify · status: BLOCKED / FAIL · time: 2026-11-30T12:03:11Z（原生记录）

branch: `task/V211-pulse-actionable-notices-verify` · PR/MR: -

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
