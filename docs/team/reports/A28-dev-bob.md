# A28 · 定稿四类团队指引及职责说明

agent: dev-bob   status: DONE   time: 2026-12-17T06:01:39Z
branch: `task/A28-archive-role-guidance`   PR/MR: -

**结论：已按 D301 将已审的十条说明变更同步到 `dispatch`、`init-skill`、`writing-discipline`，七份变更工件原样移入 `openspec/changes/archive/2026-12-17-split-guidance-by-role/`。** 1.1–2.3 和 3.1 只依据 V229 已接受证据补勾并附原件指针；A27 的新增授权要求保留。私有试做与正式归档的整个 `openspec/` 树逐字节相同，未改产品、`separate-maintenance-tests` 或中央记录。

小步提交：`7ab84817` 只补七项完成依据；`2b861223` 只含七份 R100 移档和三份正式规格同步。本报告另提交。未推送、未合并。

## Deliverables

| Path | What |
|---|---|
| `openspec/changes/archive/2026-12-17-split-guidance-by-role/tasks.md` | 七项均按 V229 末节补勾并附提交指针；保留第一例首错、退出 1、无终答及三次中止等原判定 |
| `openspec/changes/archive/2026-12-17-split-guidance-by-role/` | `.openspec.yaml`、proposal、design、tasks 和三份 delta 共七份文件，全部 R100 |
| `openspec/specs/dispatch/spec.md` | 仅同步 1 条 MODIFIED、1 条 ADDED；要求数 22→23，原有要求相对顺序不变 |
| `openspec/specs/init-skill/spec.md` | 仅同步 5 条 MODIFIED、2 条 ADDED；要求数 18→20，A27 的 `Implementation approval covers qualified local development merges` 正文保留 |
| `openspec/specs/writing-discipline/spec.md` | 仅同步 1 条 MODIFIED；要求数 4→4，其它三条正文和顺序不变 |
| `docs/team/reports/A28-dev-bob.md` | 判定、真实命令、原件指针、逐块比较和未测边界 |

## 前序核对与采用证据

- 本人不是实施者：P546 候选提交 `55a95173` 的记录为 `Agent: dev`，实际合入为 `841a3729`；原验证者报告 `3131b59b` 为 `Agent: verify`。`docs/team/reviews/V229.md` 页首判 PASS，D301 接受该合入版证据并限定本次只做说明定稿。
- P540 规划稿 `22c4218e` 经 V225 复核，P547 单句勘误 `d6154e3b` 经 V228 复核；`docs/team/reviews/split-guidance-by-role-proposal.md` 为 ACCEPTED。D241/D301 提供本次小步、可逆、已覆盖批准方案的 PM 代理确认。
- 归档前任务映射中 P540、P546、P547、V225、V228、V229 均为 done，P542 为 dropped；没有前序未完成任务。普通 `team change status` 仍读主检出的七项空框；以 `TEAM_SPEC_DIR="$PWD/openspec"` 只读指向本分支后，阻塞只剩 A28 自己，OpenSpec 同时读取为 7/7。未改配置或工具。
- 补勾前 `git diff --exit-code 98988eee..HEAD -- openspec/changes/split-guidance-by-role` 无输出，已审变更条文未漂移。三份目标正式规格的同一比较只有 `init-skill` 变化，即 A27 新增要求；`dispatch` 与 `writing-discipline` 无差异。
- 七项完成依据均来自 `docs/team/reports/V229-verify.md` 末节及其指向的原件：1.1 `976765c1`；1.2 `976765c1`、`fb16ae69`、`fdd1f9a4`；1.3 `fbb30843`；2.1 `976765c1`、`eaa7f448`、`03c4f464`、`42e4a74f`；2.2 `976765c1`、`42e4a74f`；2.3 `976765c1`、`fbb30843`；3.1 `64313cf8`/`eaa7f448`、`ff60ff42`、`fbb30843`。本任务没有把这些引用扩大为新的行为实测。

## OpenSpec assessment

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | PASS（归档范围） | 清单 7/7；原生输出 `+ 3, ~ 7, - 0, → 0`；七份现存工件全部入档 |
| Correctness | PASS（说明同步范围） | 7 个修改块、3 个新增块均与已审 delta 正文相同；未点名要求块正文、Purpose 和原有顺序不变；A27 单独断言保留 |
| Coherence | PASS（归档范围） | 私有试做和正式结果 `diff -r` 无差异；整树只有预期移档和三份目标规格变化，其它变更与产品未改 |

## CRITICAL

None。

## WARNING

- V229 的边界原样保留：第一例只接受首错前的分工证据，三次中止、后续编辑错误、退出 1 和无终答均未改判；旧版 10 项本地生成文件跳过、另 1 项非 tmux 环境跳过及 126 段未跑不称为通过。合入版复核只重核身份与文件同一性，未重跑样本、功能组、模型、安装、配置或排队。
- 普通 `openspec validate --all` 仍打印既有长条文和 `seat-visibility` Purpose 占位警告。D226 指定普通校验，本任务未跑全仓 strict，也未为消除旧警告改写条文。
- V229 提到的既有排队文案问题仍另案跟踪；本归档未借此修改排队实现、其它说明或 `separate-maintenance-tests`。

## SUGGESTION

None。

## Final assessment

- Counts: CRITICAL 0 · WARNING 3 · SUGGESTION 0。
- Readiness: 十条说明同步、七项证据勾选和原生移档已完成；结论仅限 D301、V229 已接受记录及本报告的静态、字节和原生归档核对，交 PM 审阅与合并。
- Unverified applicable checks and reasons: 按任务书未跑全仓 strict、产品或共享测试、smoke、`team review`、容器、安装、模型或发布；未执行真实 PM、配置写入、升级、推送或合并。候选与合入版行为证据引用 V229 原件，本任务不重跑也不扩大其结论。

## Verification evidence

### 工具、前序和无漂移基准

实际使用固定 OpenSpec 1.16.0 与本机 Node；下列命令中的 `$HOME` 仅缩写本次实际使用的已安装工具位置：

```text
$ node --version
v24.22.1
$ OPENSPEC_TELEMETRY=0 node "$HOME/.bun/install/global/node_modules/@fission-ai/openspec/bin/openspec.js" --version
1.16.0

$ TEAM_SPEC_DIR="$PWD/openspec" bash skills/teamsmith/scripts/team change status split-guidance-by-role
change split-guidance-by-role · not ready
  A28 archive dev-bob wip
  P540 done；P542 dropped；P546 done；P547 done；V225 done；V228 done；V229 done
  blockers: 仅 A28 自身 wip/报告/归档目录
CHANGE_STATUS_RC=1

$ git diff --exit-code 98988eee..HEAD -- openspec/changes/split-guidance-by-role
[无输出]
APPROVED_CHANGE_DIFF_RC=0
$ git diff --name-status 98988eee..HEAD -- \
    openspec/specs/dispatch openspec/specs/init-skill openspec/specs/writing-discipline
M	openspec/specs/init-skill/spec.md
```

补勾后 OpenSpec `list --json` 返回本变更 `completedTasks=7, totalTasks=7, status=complete`，四份工件均 done。该步只改 tasks.md 并单独提交 `7ab84817`。

### 私有试做与逐块审计

在 `/var/tmp` 用 `mktemp -d` 建本次私有根，复制 `openspec` 为 `project/openspec` 与 `before-openspec`，只在副本执行一次：

```text
$ OPENSPEC_TELEMETRY=0 node "$HOME/.bun/install/global/node_modules/@fission-ai/openspec/bin/openspec.js" archive -y split-guidance-by-role
Task status: ✓ Complete
Specs to update:
  dispatch: update
  init-skill: update
  writing-discipline: update
Totals: + 3, ~ 7, - 0, → 0
Specs updated successfully.
Change 'split-guidance-by-role' archived as '2026-12-17-split-guidance-by-role'.
TRIAL_ARCHIVE_RC=0

$ diff -qr before-openspec/changes/split-guidance-by-role \
    project/openspec/changes/archive/2026-12-17-split-guidance-by-role
[无输出]
ARCHIVED_ORIGINALS_DIFF_RC=0

$ diff -qr before-openspec project/openspec
Only in project/openspec/changes/archive: 2026-12-17-split-guidance-by-role
Only in before-openspec/changes: split-guidance-by-role
Files before-openspec/specs/dispatch/spec.md and project/openspec/specs/dispatch/spec.md differ
Files before-openspec/specs/init-skill/spec.md and project/openspec/specs/init-skill/spec.md differ
Files before-openspec/specs/writing-discipline/spec.md and project/openspec/specs/writing-discipline/spec.md differ
TREE_DIFF_RC=1（上述五项预期差异）
```

逐要求块解析结果：

```text
CAPABILITY=dispatch
REQUIREMENT_COUNT=22->23
DELTA_COUNTS=added:1,modified:1,removed:0,renamed:0
PREFIX_BYTE_IDENTICAL=True
REQUIREMENT_ORDER_EXACT=True
ALL_UNMODIFIED_BLOCKS_BYTE_IDENTICAL=True
ALL_MODIFIED_BLOCKS_EQUAL_DELTA=True
ALL_ADDED_BLOCKS_EQUAL_DELTA=True
A27_PRESERVED=True

CAPABILITY=init-skill
REQUIREMENT_COUNT=18->20
DELTA_COUNTS=added:2,modified:5,removed:0,renamed:0
PREFIX_BYTE_IDENTICAL=True
REQUIREMENT_ORDER_EXACT=True
ALL_UNMODIFIED_BLOCKS_BYTE_IDENTICAL=True
ALL_MODIFIED_BLOCKS_EQUAL_DELTA=True
ALL_ADDED_BLOCKS_EQUAL_DELTA=True
A27_PRESERVED=True

CAPABILITY=writing-discipline
REQUIREMENT_COUNT=4->4
DELTA_COUNTS=added:0,modified:1,removed:0,renamed:0
PREFIX_BYTE_IDENTICAL=True
REQUIREMENT_ORDER_EXACT=True
ALL_UNMODIFIED_BLOCKS_BYTE_IDENTICAL=True
ALL_MODIFIED_BLOCKS_EQUAL_DELTA=True
ALL_ADDED_BLOCKS_EQUAL_DELTA=True
A27_PRESERVED=True

TRIAL_CONTENT_ASSERTION=PASS
```

格式差异只有两处各一个末尾 LF：`init-skill` 的 A27 原末项后为新增要求增加一个空行；`writing-discipline` 的修改块后与下一条原有要求之间增加一个空行。除此之外，修改和新增块的正文与 delta 相同，未有点名外正文、额外要求或顺序变化。

### 正式原生移档与提交形状

正式执行前 `diff -r openspec <trial>/before-openspec` 无输出。随后在本人任务分支只执行一次相同 archive 命令，输出与试做相同，`FORMAL_ARCHIVE_RC=0`；正式与试做整树 `diff -r` 无输出，`FORMAL_TRIAL_TREE_MATCH=1`。

```text
$ for rel in .openspec.yaml proposal.md design.md specs/dispatch/spec.md specs/init-skill/spec.md specs/writing-discipline/spec.md; do
    cmp <(git show "98988eee:openspec/changes/split-guidance-by-role/$rel") \
      "openspec/changes/archive/2026-12-17-split-guidance-by-role/$rel"
  done
APPROVED_BYTE_MATCH=6/6
$ cmp <(git show '7ab84817:openspec/changes/split-guidance-by-role/tasks.md') \
    openspec/changes/archive/2026-12-17-split-guidance-by-role/tasks.md
CHECKLIST_BYTE_MATCH=7ab84817
ARCHIVED_CHECKED=7 ARCHIVED_ALL=7 ARCHIVED_FILE_COUNT=7

$ git diff --cached --name-status -M100%
R100  .openspec.yaml → archive/.openspec.yaml
R100  design.md → archive/design.md
R100  proposal.md → archive/proposal.md
R100  specs/dispatch/spec.md → archive/specs/dispatch/spec.md
R100  specs/init-skill/spec.md → archive/specs/init-skill/spec.md
R100  specs/writing-discipline/spec.md → archive/specs/writing-discipline/spec.md
R100  tasks.md → archive/tasks.md
M     openspec/specs/dispatch/spec.md
M     openspec/specs/init-skill/spec.md
M     openspec/specs/writing-discipline/spec.md
R100=7 M=3 OTHER=0
$ git diff --cached --check
[无输出]
$ git diff --exit-code -- openspec/changes/separate-maintenance-tests
[无输出]
SEPARATE_MAINTENANCE_DIFF_RC=0
```

正式结果为 `2b861223`；活动目录已消失，归档目录七份文件齐全。

### 最终规定检查

```text
$ OPENSPEC_TELEMETRY=0 node "$HOME/.bun/install/global/node_modules/@fission-ai/openspec/bin/openspec.js" validate --all
[保留 D226 所述既有长条文与 seat-visibility Purpose 警告]
Totals: 21 passed, 0 failed (21 items)
OPENSPEC_VALIDATE_ALL_RC=0

$ TMPDIR=/var/tmp bash skills/teamsmith/tests/spec-refs.sh --check
retired openspec/specs/verification/spec.md:957 docs/team/reviews/<ID>.md by separate-maintenance-tests
retired openspec/specs/verification/spec.md:986 docs/team/reviews/T1.1.md by separate-maintenance-tests
spec-refs: judged 115 reference(s) (48 distinct) in 15145 effective line(s); retired 2; undeclared 0; id families used [D,E,F,M,P,V] named [D,E,F,M,P,V]
SPEC_REFS_RC=0

$ TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=<worktree> scope=published files=3408 hits=0 names=ok user=resolved
LEDGER_BAN_RC=0

$ diff -r openspec <trial>/project/openspec
[无输出]
FINAL_FORMAL_TRIAL_TREE_MATCH=1

$ git diff --check
$ git diff --cached --check
$ git diff --check f07f18bf..HEAD
[三条均无输出]
GIT_DIFF_CHECKS_RC=0
```

- Verdict: PASS（仅限上述说明归档与静态检查范围）。
- Notes: 普通 validate 的警告已在上文披露；完整输出在正式比对后随本次私有根一并删除，只删除该根，`TRIAL_ROOT_REMOVED=1`。未运行 strict、产品测试、完整套件、`team review`、容器、共享锁、安装或发布。
- Ledger ban: 最终实际结果见上；检查在本人任务分支工作树执行，包含本报告。

## Flip evidence

N/A：本任务是已验收说明的归档，不是缺陷修复；未做产品变异或行为翻转。

## Decisions and deviations

- 采用 D301 的 PM 限定确认，没有新增产品决定。
- 为让只读的 `team change status` 看到本分支而非主检出的清单，单次以 `TEAM_SPEC_DIR="$PWD/openspec"` 指定规格根；未写配置或改变工具。OpenSpec 自身的 7/7 计数与该结果一致。
- 原生工具仅增加上述两个分隔 LF；没有手工同步正文、额外写入或第二次正式归档。
- 私有试做与正式移档各一次；没有跳过参数、强行归档或清理其它工作位置。

## Suggested next steps

- PM 按本报告与实际提交验收 A28；通过后按项目分支规则合入。无产品重启、安装或发布事项。
