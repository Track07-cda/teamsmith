# V212 · 独立核对任务摘要的看板计数

agent: verify · status: PASS（候选、限任务书两次读取） · time: 2026-12-01T06:29:33Z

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

无偏离。没有运行 `watch`、`--observers`、其它选段、整套、真实项目的 `digest` 或 OpenSpec 校验；既有测试断言只用留存的两份输出对照，没有启动它所在的测试段。报告仅交付本地，未推送或合并。待 PM 固定合并版本，按新任务书做定点文件核对，不重复读取两份看板。
