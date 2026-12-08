# V215 · 独立验证：摘要与巡检只读任务表

agent: verify · status: **FAIL / 退回测试预期** · time: 2026-12-08T06:06:10Z

branch: `task/V215-scope-pending-to-task-table-verify` · PR/MR: —

**带 ID 的同一看板，新旧摘要和面板待办都实读了：开启时 `todo` 从 2 降到 1，表外的 P915 不再被报成缺任务说明。私有巡检也实测通过：只有表外记录不启动 PM，有真任务仍生成提醒，有未读通知仍能启动。整体未通过：纯中文无尾竖线用例的两个原断言没有计入旧规则仍统计的两份待复验报告。** 本轮正式记录保留 `FAIL`，不建议合并当前候选。

## Deliverables

| Path | What |
|---|---|
| `docs/team/reports/V215-verify.md` | 独立结论和首轮实测边界。 |
| `docs/team/reviews/P524.md`、`docs/team/reviews/P524-verify.log` | 原生 `team review` 记录，执行者 `verify`，固定候选 `643a5a0ab582919c9535bab9501e0349e4ae89ea`，实际运行 126 秒，判定 `FAIL`。 |
| `/var/tmp/v215.ftPzLs/` | 原生记录副本、原脚本和证据副本的精确 `observers.diff`、各命令完整 stdout/stderr、时间和退出值、私有项目与逐项原件。 |

## OpenSpec assessment

固定候选没有生成的 `.pi/skills/openspec-verify-change/SKILL.md`，按报告模板执行等效核对。`openspec status --change scope-pending-to-task-table --json` 与 `openspec instructions apply --change scope-pending-to-task-table --json` 均退出 0；前者定位 `proposal/specs/design/tasks` 四类工件，后者明确 4/5、仅 2.3 未勾。工件存在不等于行为通过。

| Dimension | Assessment | Evidence |
|---|---|---|
| Completeness | 2.2 通过，2.1/2.3 未通过 | 两条授权命令均已跑；§11b 自身 62/0，纯中文摘要和面板两个原断言失败。新旧同输入的实际读数成立；首次比较脚本错误和原 FAIL 均保留。 |
| Correctness | 已证待办范围与恢复；有一处验收预期需更正 | 带 ID 对照、纯中文的看板数字、P914 提醒和私有 PM 两侧均有原件。纯中文场景的 `reports=2` 来自未改的报告筛选，不是表外待办回到统计。 |
| Coherence | 所读实现与方案分工一致 | `common.sh` 的 `task_table_row` 复用第一张表的边界，`_team_board_task_view_direct` 与缓存同源，`pulse-actions.sh` 从选中行取状态和字段。`cmd-watch.sh`、`cmd-status.sh`、两份变更规格正文及正式规格无改动；原 `[5]` 实测保持只列真行。 |

## CRITICAL

- **修正无尾竖线中文样本的报告预期，不改生产报告规则。** `chinese.digest` 实际为 `未读通知 4 · 待复验 2 · todo 1 · blocked 1 · 需 PM 处理`；`chinese.json` 为 `inbox=4 reports=2 todo=1 wip=0 review=0 blocked=1 total=8`，仍建议派 P913 且无 P915。断言预期 `reports=0 total=6`，所以两个都失败。`chinese.before` 记有 P910/P911 的真实报告和任务说明；`common.sh:6274` 的旧表头筛选先要求包含 `ID`，跳过这张纯中文换序表，缓存旧列布局回退到第 7 格，而此样本第 7 格是标题。报告筛选未按第 3 格识别这两条 `dropped`，因此计入待复验；严格限定看板待办的新读取已正确取第 3 格。返回带 ID、有尾竖线的输入后，在同一报告集合下 `reports=0`。建议只更新纯中文用例的 `reports/text/total` 断言，保留中文标题在最后一格且无尾竖线，带 ID 矩阵不变。如果必须使中文用例仅包含看板和收件箱计数，也可在只读比较之外临时移开并原样恢复这两份报告，不扩大产品变更。

## WARNING

- 首轮私有新旧对比的附加脚本，把 P913 的整行与不含 `Source: team status P913.` 的前缀作相等比较，因此对新旧两版各两次开启读取共误报 4 项失败；候选原脚本本身 4 项带 ID 断言均通过。`id-readback-final.stdout` 仅重读已保存的 stdout、JSON 和状态清单，按含来源的完整行核对后 8 组读数均符合，未重跑 CLI，也未修改首轮脚本、输出或正式判定。

## SUGGESTION

无。返修只需解决上述预期；已通过的 §11b 无需原样重跑来证明这个测试预期的修改。

## Final assessment

- Counts: CRITICAL 1 · WARNING 1 · SUGGESTION 0。
- Readiness: 当前候选未通过独立验证；不合并、不归档。`2.3` 不勾，候选检出前后干净，原脚本和候选脚本逐字节相同。相对基线 `0e720133f5a253c67ee166ebd2887deecada87b3`，产品和测试改动限四个授权文件；最终候选相对实际产品提交 `e7338d96ef6095268427ab8b30d49c5e3170ee4c` 只增作者报告段落。
- Unverified: 不跑旧巡检，不用旧摘要证明误启动；不跑 §59 其它四个模式、27-b 真实不可读文件、面板视觉或整套。`wip/review` 只在这组输入核对为 0，`done` 独立复验关联、标签、卡片及所有旧写入未另做实测，未动合并版、实际运行的项目和模型。§11b 加前置共选 11/141 段（`0 0b 0c 0d 2 4 5 3b 6 6i 11b`；`0b` 三项跳过），全部未执行的 130 个键见 `smoke-11b.stdout:435–436`。

## Verification evidence

```text
$ TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock \
    TEAM_GATES='bash /var/tmp/v215.ftPzLs/run.sh' bash skills/teamsmith/scripts/team review P524 \
    --dir /var/tmp/p524-review-643a5a0a.05T9ux --branch 643a5a0ab582919c9535bab9501e0349e4ae89ea
✓ review checkout: … @ 643a5a0ab（…，干净）
✓ 门禁输出：docs/team/reviews/P524-verify.log（FAIL，126s）
✓ 复验记录：docs/team/reviews/P524.md（FAIL）
rc=1

$ bash /var/tmp/v215.ftPzLs/pulse-nudge-key.observers.sh --observers
== §59 results == ✓83 ✗3
rc=1（46.65s；两个原断言和一项附加比较断言）

$ TEAM_SMOKE_KEEP=1 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --select 11b </dev/null
11b … ✓62 ✗0 SKIP0
== 选段结果 == ✓373 ✗0（含前置；另 SKIP3）
rc=0（79.38s）
```

`run.sh` 由原生复验调用，子进程 `env -i` 使用真实 PATH、私有 HOME/Git/Pi/临时目录，无外层终端 socket 或真实团队根。§11b 证明祖辈持有原生共用锁 `/var/tmp/teamsmith-smoke.lock`；`p519-11b-paths.json` 绑定私有项目、`teamsmith-smoke-2906362:pm` 和 `fake-bin/pi-sleep`，控制台确认 socket `/var/tmp/v215.ftPzLs/tmp/.t-1000.xcrbzi/tmux-1000/default`；没有联网或启动模型。

- **② 仅表外记录**：`wd-idle.log` 报「待办 无」；`watch-quiet.log` 报「无待办（PM 未在跑：不启动，等有活再叫）」且无普通提醒或启动。原断言比较了同一个 pane ID 和进程、参数行数不变、仍在 `idle:bash`。`capacity.log`、`watchdog.log` 有 06:05:38 的本拍记录，`watchdog.last` 写入由原断言检查。
- **③ 真任务**：`watch-nudge.log` 实际生成 P519Ready 派单建议，`nudges.log` 有 `Source: team status P519Ready`；原断言确认同事项只尝试一次、没有重启 PM。此为提醒生成和记录，不主张模型收到。
- **④ 仅原未读信号**：`watch2.log` 报「未读通知 1」且 `idle:bash → 已拉起`，`watchdog.log` 在 06:05:44 对应同理由；本步断言启动记录恰好一条，假 PM 参数行 33→49；`p519-11b-recovery-input.log` 和私有 `docs/team/inbox/dev.md` 保留 `Recovery count fixture`。后续同组选段继续写启动记录，不用收尾时的文件行数冒充 ④ 时的值。
- **P914 两面**：真表两行时 `digest-duplicate-task.log` 为 `todo 3`，报 `P914: More than one task row` 且不派单。恢复真表单行、保留前置表外同号后，`p914-nudge.log` 唯一新记录及 `tick-failed-source.log` 的 `[pulse]` 正文只列 P914 和来源；`p914-watchdog.log` 只报 P913 真缺说明，P915 和表外 P914 都不引入诊断。坏后台来源时不派，恢复不重发。
- **只读与旧展示**：`digest-withdrawn.log` 的 `[5] 任务板` 为 `todo=1 wip=0 review=0 blocked=0 done=0`，只列真 P914。只有 `split-header.digest` 报 `Cannot read task rows`；有效空表和缺表不报，三种输入都没有看板计数或派单，两份旧报告数另计。`id-readback-final.stdout` 复核 4 种双版本组合及 9 个候选输入的看板、通知、状态文件校验值、修改时间、类型及路径一致；无队列读取前后都没有 Outbox。

账本扫描在本席位分支运行（路径显示已遮蔽）：

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=/home/<user>/Documents/syncthing/Work/Projects/pm-skills/.worktrees/verify scope=published files=3278 hits=0 names=ok user=resolved
rc=0
```

## Flip evidence

带 ID 的同一看板 SHA-256 `1775637e53bc81f46a1020b1d5542d651bec84970bf52d9b3da9adb66efc7b85`。`observers/v215-id/identity` 记录两份精确 SHA 与共同项目、HOME、终端替身及 PM 进程。旧 CLI 从固定 `305166b7f381aaa07f8fa747aac33b6ee44e5df1` 只解包 `skills/teamsmith/scripts`，在同一 `pk_in` 内调用，先比新方已存快照再读旧方。原候选断言确认 8 条 CLI 读取退出 0；旧 CLI 8 个 `.result` 也全为 0。

| 缓存 | `TEAM_PULSE_PENDING_BOARD` | 旧 `todo / total` | 新 `todo / total` | 旧→新事项 |
|---|---:|---:|---:|---|
| 默认 | 1 | 2 / 7 | 1 / 6 | 两版都建议派 P913；仅旧版报 P915 缺说明 |
| 关闭 | 1 | 2 / 7 | 1 / 6 | 同上 |
| 默认 | 0 | 0 / 5 | 0 / 5 | 两版都不建议派 P913；旧版仍报 P915，新版不报 |
| 关闭 | 0 | 0 / 5 | 0 / 5 | 同上 |

均为 `inbox=4 blocked=1`，余项为 0；摘要和面板全文分别为 `未读通知 4 · todo 2/1 · blocked 1 · 需 PM 处理`，关闭时省略 `todo`。留存历史 `.pi/team/state/evidence/P520/related/legacy-digest.log:6,19,27` 的 `[1] todo 2`、`[3]` 报 P977、`[5] todo=1` 是另一份输入，只证明当时摘要误计，不是本轮副行压过真任务或旧巡检误启动的证据。

## Decisions and next step

**BLOCKED（首轮）:** P524 作者修正纯中文样本中未改变的待复验报告预期；PM 再指定新固定候选和定点复验范围。首次比较脚本错误由本席位承担，若需再执行，按含 `Source:` 的完整原行比对；首轮仅核原件，不绕过失败重新运行。无推送、合并、重启或归档。

## 第二轮 · 修正版预期与原始输出一致

**只读核对 PASS。** PM 指定的修正版 `f1aa57611ef55fb41e261ea44048f073adef9d8b` 仅修正现有测试的一行预期；未改产品。两个固定检出均无跟踪、未跟踪或忽略文件差异。Git 树共 4,148 个文件，只 `skills/teamsmith/tests/pulse-nudge-key.sh` 和 `docs/team/reports/P524-dev.md` 不同；其余 288 个 `skills/teamsmith/` 路径还在两份检出逐字节核过。对测试文件排除第 498 行后逐行相同，输入、后续 P913/P915 断言及所有其余测试保持不变。

第二轮不是产品重跑。脚本从第 498 行读取实际候选的 `pk_observer_pending chinese …` 参数，与首轮原始 `chinese.json` 的全部字段和 `chinese.digest` 的完整正文逐项相等：`inbox=4 reports=2 todo=1 wip=0 review=0 blocked=1 stopped=0 meetings=0 total=8`，两处都显示 `未读通知 4 · 待复验 2 · todo 1 · blocked 1 · 需 PM 处理`。原摘要建议派 P913、不报 P915；同一看板校验值和读前读后看板、通知、状态的文件摘要、修改时间及路径清单相同。

```text
$ TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock \
    TEAM_GATES='bash /var/tmp/v215-r2.4dmd1e/read-only.sh' bash skills/teamsmith/scripts/team review P524 \
    --dir /var/tmp/p524-review-f1aa5761.Y36rCl --branch f1aa57611ef55fb41e261ea44048f073adef9d8b
✓ review checkout: … @ f1aa57611（…，干净）
✓ 门禁输出：docs/team/reviews/P524-verify.log（PASS，0s）
✓ 复验记录：docs/team/reviews/P524.md（PASS）
rc=0（只读脚本 rc=0；用时 0.42s）
```

`/var/tmp/v215-r2.4dmd1e/` 保留 `correction.diff`、`check.{stdout,stderr,result}`、`review.{stdout,stderr,result}` 和两份原生记录副本。`check.stdout` 记录首轮本地原件与 `.pi/team/state/evidence/P524/round1/V215-raw.tar.gz` 中 24 份同名文件逐字节一致，包括首轮正式 `FAIL`、带 ID 的 `id-readback-final.stdout`、P914 实际生成的单条提醒及 §11b 的 `watch-quiet.log`、`watch-nudge.log`、`watch2.log` 和退出值，来源均未改。首轮 `83/3` 与 §11b `62/0` 保留，不把这两轮合称为修正版产品行为全绿或 `86/0`。

首轮唯一需作者处理的预期已纠正；交 PM 评估两轮证据。本轮未执行产品、旧 CLI、终端、任何行为测试，未验证合并提交、未合并或推送。最终分支账本扫描仍为 `files=3278 hits=0 names=ok user=resolved`，`rc=0`。

## 第三轮 · 合并版只读核对通过

**PASS，限文件及既有证据核对。** 固定合并 `ee54f78c0c25f6e94a2cff9355238614447e143c` 与固定候选 `f1aa57611ef55fb41e261ea44048f073adef9d8b` 均为干净检出。相对合并父提交 `0d9d1c89d01b6e7591950f7c3b66227c67798551`，4 个 `skills/teamsmith/` 路径和 `openspec/changes/scope-pending-to-task-table/tasks.md` 是全部非账本差异；这 5 个文件在候选与合并版中 Git 条目及磁盘字节均相同。其余合并变化只有作者报告与 PM 的验证记录。

```text
$ TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock \
    TEAM_GATES='bash /var/tmp/v215-merged.y87fHy/receipt.sh' bash skills/teamsmith/scripts/team review P524 \
    --dir /var/tmp/p524-merged-ee54f78c --branch ee54f78c0c25f6e94a2cff9355238614447e143c
✓ review checkout: … @ ee54f78c0（…，干净）
✓ 门禁输出：docs/team/reviews/P524-verify.log（PASS，0s）
✓ 复验记录：docs/team/reviews/P524.md（PASS）
rc=0（只读脚本 rc=0，用时 0.10s）
```

`.pi/team/state/evidence/P524/{round1,candidate}/SHA256SUMS` 分别 11/11、15/15 校验通过：首轮 `643a5a0a` 原生 FAIL、第二轮 `f1aa5761` 原生只读 PASS 保留。实际行为仍引用首轮 `id-readback-final.stdout`、`p914-nudge.log` 及 §11b 的 `watch-quiet.log`、`watch-nudge.log`、`watch2.log`：带 ID 摘要 `todo 2→1`，真任务 P914 生成一条提醒，只有表外记录时不启动 PM、原未读通知仍能启动。第三轮未重新执行这些行为，未检查或改动正在运行的 Pulse、PM、看板或配置，也未运行静态校验或整套测试。

最终原件在 `/var/tmp/v215-merged.y87fHy/`（`check.*`、`review.*`、两份原生记录副本）；两轮前件保留在原处。交 PM 按已核范围关闭。
