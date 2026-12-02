# V212 · 独立核对任务摘要的看板计数

agent: verify · status: PASS（候选两次读取、合并版定点核对；保留首次合并核对失败） · time: 2026-12-02T01:44:38Z

branch: `task/V212-digest-board-count-verify`   PR/MR: -

- **原看板：待办确实只有 1 个，不是 9 个。** 待办汇总仍是 `todo 1`，可派事项只有 P914；`[5] 任务板` 现在只计 1 个待办，也只列带原始时间的 P914。已放弃的 P913 未被列出、未被建议派发、未报读取错误。
- **旧格式看板：无更新时间列也能正确显示。** `[5] 任务板` 的五项各计 1；按原顺序列出四条未完成任务，标题为 `done` 的 P971 仍按其实际状态 `wip` 显示。已完成任务只计不列，已放弃任务和表外行不计不列。两次读取前后文件无差异、无新消息，旧看板原字节不变。

## 交付物与证据位置

| 路径 | 内容 |
|---|---|
| `docs/team/reviews/P520.md`、`docs/team/reviews/P520-verify.log` | 原生记录绑定实际执行者 `verify`、固定 SHA、干净检出和 PASS；共享锁排队 0 秒，实际执行 3 秒。 |
| `/var/tmp/v212.MsDc9A/` | `run.sh`、`review.{log,rc}`、`candidate.diff` 和文件清单、基线哈希核对、原旧输出及断言差异；`original/`、`legacy/` 各有 `digest.{log,err,rc}`、`paths.json`、看板段预期/实际输出、读取前后快照与私有终端检查。 |

候选 `a4a451a6a8fcdb93a05a2bdf9f393dc1f98518d6` 与 `fce259e1` 比较，只有 `docs/team/reports/P520-dev3.md`、`skills/teamsmith/scripts/lib/cmd-status.sh` 的 `[5] 任务板`、`skills/teamsmith/tests/pulse-nudge-key.sh` 的一处断言改变；`git diff --check` 退出 0，固定检出前后无改动或忽略产物。基线 `SHA256SUMS` 五项通过，复制的四份输入逐份 `cmp` 一致。两项目通过候选入口 `paths` 确认是各自私有根，未继承真实项目或会话环境。

## 规格范围与发现

`change: -`，按现行 `board-and-status#Delivered-but-unverified work is detected` 做定点核对，不涉及规格变更或归档。

| 维度 | 结论 | 依据 |
|---|---|---|
| 完整性 | 本轮通过 | 两份看板的整段文字逐行精确比对，覆盖现格式、无时间列格式、六种实际状态和表外行。 |
| 正确性 | 本轮通过 | 原样本缺陷由留存旧输出与本轮新输出对照；更新后的既有断言拒绝旧输出、接受新输出。 |
| 一致性 | 本轮通过 | 原样本的可派事项未变；两份快照覆盖各私有项目中除 `.git` 内部文件外的所有文件，以及明确记录的缺失状态、通知、队列、私有 HOME、终端和会议目录。 |

- CRITICAL 0 · WARNING 0 · SUGGESTION 0：限本次改动的 `[5] 任务板` 和原样本待办、可派与只读条件。
- 已观察但不属于本次改动：旧格式样本的 `[1] 待办计数` 显示 `todo 2`，`[3] 事项来源` 仍把表外 P977 作为缺任务书诊断；`[5] 任务板` 则为 `todo=1` 且不列 P977。实际读数见 `legacy/digest.log`。这两个摘要段的实现不在候选差异中；本轮不把它们宣称为已修，也未用旧版本再读取该样本。

## 实际指令与输出

```text
$ TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock TEAM_GATES="bash /var/tmp/v212.MsDc9A/run.sh" bash skills/teamsmith/scripts/team review P520 --dir /var/tmp/p520-review-a4a451a6.roFi3L --branch a4a451a6a8fcdb93a05a2bdf9f393dc1f98518d6
跑门禁：bash /var/tmp/v212.MsDc9A/run.sh（硬超时 1800s；可调 TEAM_REVIEW_TIMEOUT）
✓ 门禁输出：docs/team/reviews/P520-verify.log（PASS，3s）
✓ 复验记录：docs/team/reviews/P520.md（PASS）
review rc=0

$ TEAM_PULSE_PENDING_BOARD=1 bash /var/tmp/p520-review-a4a451a6.roFi3L/skills/teamsmith/scripts/team digest
original: digest_rc=0 state_diff_rc=0
[5] 任务板
  todo=1 wip=0 review=0 blocked=0 done=0
  | P914 | Other action | dev | - | - | todo | 2026-11-30T12:21:59Z |

$ TEAM_PULSE_PENDING_BOARD=1 bash /var/tmp/p520-review-a4a451a6.roFi3L/skills/teamsmith/scripts/team digest
legacy: digest_rc=0 state_diff_rc=0
[5] 任务板
  todo=1 wip=1 review=1 blocked=1 done=1
  | P971 | done | dev | - | - | wip |
  | P973 | review entry | dev | - | - | review |
  | P974 | blocked entry | dev | - | - | blocked |
  | P976 | todo entry | dev | - | - | todo |
```

两个 `digest.err`、`paths-state.diff`、`state.diff` 及终端监听记录均为 0 字节；`[2] 待处理通知` 均显示 `（无）`，项目状态、收件箱、通知日志和发送队列仍缺失。原看板、旧看板各执行一次，无重试。

### 缺陷前后对照

用候选对既有断言的提取和精确对照，分别应用到留存原输出及本轮原看板输出，**未再运行 CLI**。原读数 `todo=9 wip=0 review=0 blocked=0 done=0`，还混有 P913、模板占位及其它表，整段对照退出码 1；新读数 `todo=1 wip=0 review=0 blocked=0 done=0` 加唯一带原始时间的 P914 行，退出码 0。原件为 `original/assertion-{old,new}.diff` 与 `flip.log`。

### 账本隐私检查

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=/home/<user>/Documents/syncthing/Work/Projects/pm-skills/.worktrees/verify scope=published files=3247 hits=0 names=ok user=resolved
ledger-ban rc=0
```

## 偏离与下一步

无偏离。没有运行 `watch`、`--observers`、其它选段、整套、真实项目的 `digest` 或 OpenSpec 校验；既有测试断言只用留存的两份输出对照，没有启动它所在的测试段。报告仅交付本地，未推送或合并。

## 合并版核对 · 2026-12-02

**两份已验文件与候选逐字节一致，但本次原生核对为 FAIL，退出 1。** 检查脚本第 48 行把旧 PASS 记录里的短版本号限定为 8 位，实际记录为 9 位 `a4a451a6a`；完整候选 SHA 与 PASS 均匹配。该处提前终止，不是两份文件或留存哈希有差异。

```text
$ TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock TEAM_GATES="bash /var/tmp/v212-merged.HtGGRL/run.sh" bash skills/teamsmith/scripts/team review P520 --dir /var/tmp/p520-merged-6fd46814.tMal8e --branch 6fd46814b21d27b1487fc5266bef5c9295a7b32e
candidate HEAD=a4a451a6a8fcdb93a05a2bdf9f393dc1f98518d6
candidate: clean, no untracked or ignored artifacts
merged HEAD=6fd46814b21d27b1487fc5266bef5c9295a7b32e
merged: clean, no untracked or ignored artifacts
skills/teamsmith tree: candidate=5b7903a014e6b2a4093489763bf2b4ed23f3506e merged=5b7903a014e6b2a4093489763bf2b4ed23f3506e
scripts/lib/cmd-status.sh: bytes identical; merged bash -n rc=0
tests/pulse-nudge-key.sh: bytes identical; merged bash -n rc=0
22 candidate evidence hashes verified
merge integrity check failed: line=48 rc=1
merge integrity check failed: line=62 rc=1
review rc=1
```

候选留存清单 22 项均校验成功；其中原看板的前后快照同为 `c735efd49e4bc0cbf7756dff2bae9791e859a93ae5966939a191f046e98544a1`，旧格式样本的前后快照同为 `261d8f5f4c1187177a1104fef27ba3235ddb64fa9fbdde87b0b0f948c4f04157`。前后快照独立的 `cmp` 和缺失状态逐项断言未执行到。本轮未重新运行 `digest`、巡检、测试段或原生核对。

本轮脚本、原生报告/输出、退出值与错配证据均在 `/var/tmp/v212-merged.HtGGRL/`；候选 PASS 原件仍保存在项目私有的 `P520/candidate/`。

首次核对结论（当时）：BLOCKED，合并版原生记录未通过；保留该次 FAIL。PM 已保存这轮原件并授权下面的定点补核。

### 合并版补核 · 2026-12-02

**补核 PASS，退出 0。** 候选报告的完整 SHA、短号前缀、实际执行者和 PASS 均核实。两份留存摘要均退出 0；逐字节核实读前后快照相同，预期与实际看板段相同；两份快照所记录的项目内通知、状态目录、发送队列和收件箱均未创建。结合首次已通过的文件比对和 22 项哈希，合并版定点核对通过；首次 FAIL 原件与候选实测均保留，未运行产品命令。

```text
$ TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock TEAM_GATES="bash /var/tmp/v212-merged-finish.izZmk2/run.sh" bash skills/teamsmith/scripts/team review P520 --dir /var/tmp/p520-merged-6fd46814.tMal8e --branch 6fd46814b21d27b1487fc5266bef5c9295a7b32e
native review target (brief): 6fd46814b21d27b1487fc5266bef5c9295a7b32e
saved candidate native record: full SHA=a4a451a6a8fcdb93a05a2bdf9f393dc1f98518d6 short prefix=a4a451a6a executor=verify verdict=PASS review_rc=0
original: digest_rc=0 snapshots_equal=yes (32 rows) board_sections_equal=yes
legacy: digest_rc=0 snapshots_equal=yes (30 rows) board_sections_equal=yes
Continuation complete; earlier file/hash checks and product commands were not repeated.
review rc=0
```

原生 PASS：`docs/team/reviews/P520.md` 与 `docs/team/reviews/P520-verify.log`。补核脚本、原生记录副本、完整输出及退出值在 `/var/tmp/v212-merged-finish.izZmk2/`；首次 FAIL 原件已存项目私有 `P520/merged-first/`，不以本轮替代。未重做文件/语法/哈希检查，未核查 P522。
