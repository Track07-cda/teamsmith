# A26 · 定稿按项目排队的验收说明

agent: dev3   status: DONE   time: 2026-12-17T02:50:25Z
branch: `task/A26-archive-project-review-queue`   PR/MR: -

**结论：四条已审 `verification` 说明已同步，五份变更工件已按原字节移入 `openspec/changes/archive/2026-12-17-scope-review-queue-by-project/`。** 3.1 依据原验证者在实际合入版 `74447d25` 的证据勾选；本任务只做文字定稿和原生移档，没有修改产品、补跑行为测试或宣称全量通过。

## Deliverables

| Path | What |
|---|---|
| `openspec/changes/scope-review-queue-by-project/tasks.md` → `openspec/changes/archive/2026-12-17-scope-review-queue-by-project/tasks.md` | 勾选 3.1 并附 V227 报告、正式接受记录及范围/观察限制；归档清单 7/7 |
| `openspec/changes/archive/2026-12-17-scope-review-queue-by-project/` | 原生一次移档；`.openspec.yaml`、`proposal.md`、`design.md`、`tasks.md`、`specs/verification/spec.md` 五份原件均为 R100 |
| `openspec/specs/verification/spec.md` | 仅同步四条经审 MODIFIED 要求；其余 43 条要求、前置正文和全部顺序不变 |
| `docs/team/reports/A26-dev3.md` | 本报告、真实命令、范围与异常记录 |

小步提交：`2796ab10` 只勾选并注明 3.1 证据；`7d1fa3ea` 只含五条 R100 与目标规格一条 M（118 行新增、36 行删除）。报告另提交。未推送、未合并。

## 前序核对与采用证据

- D241 允许 PM 按验证流程决定归档；D298 明确本次只定稿四条既定说明，已审方案为 `81e2fccf`，实际合入版验收为 `74447d25`。
- 初次 `team change status scope-review-queue-by-project` 返回 1：P538、P545、V224、V227 均为 done；P541 为 dropped，未复用其撤回草稿；阻塞只有 A26 自己的 wip/报告/归档目录和清单 3.1。A26 之外没有未完成任务。
- 3.1 采用 `docs/team/reports/V227-dev3.md` 合入后实跑及 `docs/team/reviews/V227.md` 的 PM 接受结论：候选指定场景与合入后真实 `team review → smoke.sh --select 0b` 接入成立；合入后仅 4/141 段，24 通过、0 失败、0 跳过，不是全套或发版验收。
- 观察限制原样保留：最后一次锁表计数存在设备号表示差异，不能单独证明容器退出前某一瞬间没有任何残留副本；这不改变已经直接观察到的项目锁/套件锁双持、进入顺序、真实加载与原生 PASS。候选早期 FAIL 和分轮补验仍保留在原报告，未改判。

勾选后在本分支复跑状态工具仍显示主检出的旧空框；`team_change_tasks_file` 从 `team_spec_dir_abs` 取清单，而这次工具输出没有反映本分支刚提交的文件。因此后读不用于宣称 ready：本分支清单以 `openspec list --json` 的 7/7、归档文件 `ARCHIVED_CHECKED=7 / ARCHIVED_ALL=7` 和 Git 提交字节为准。这个后读异常不改变首次状态核对中“其它前序任务均 done/dropped”的事实。

## OpenSpec assessment

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | PASS（归档范围） | 规划工件完整；清单 7/7；原生输出 `+ 0, ~ 4, - 0, → 0`；五份现存工件全部入档 |
| Correctness | PASS（说明同步范围） | 47 条正式要求中仅指定四条变化；四个结果块与已审 delta 相同，仅第四块末多一个原生分隔空行；其它块逐字节相同 |
| Coherence | PASS（归档范围） | 正式与私有试做 `diff -r` 无差异；规格前缀、要求顺序及其它正文不变；普通 validate 与 spec-refs 均 rc=0 |

## CRITICAL

None。

## WARNING

- V227 的退场锁表观测限制如上，未补做试取、重放或新产品实验。
- 普通 `openspec validate --all` 仍打印长条文警告（包括本次经审的完整 MODIFIED 长块）以及其它规格的 Purpose 占位警告；D226 指定普通校验，本任务未跑全仓 strict，也未为消除旧警告改写条文。

## SUGGESTION

None。

## Final assessment

- Counts: CRITICAL 0 · WARNING 2 · SUGGESTION 0。
- Readiness: 说明同步和原生移档已完成，证据范围限 D298、V227 已接受记录及本报告的静态/字节核对；交 PM 审阅与合并。
- Unverified applicable checks and reasons: 按任务书未跑全仓 strict、产品测试、完整套件、`team review`、共享锁、安装或发布；候选与合入版行为证据引用 V227 原件，本任务没有重跑或扩大其结论。

## Verification evidence

### 工具绑定与基准无漂移

实际使用项目固定 OpenSpec 1.16.0 和本机 Node，不安装或更新工具：

```text
$ /usr/local/bin/node "$HOME/.bun/bin/openspec" --version
1.16.0
$ /usr/local/bin/node --version
v24.22.1
```

归档前直接比较 `81e2fccf` 到当时 HEAD：

```text
$ git diff --stat 81e2fccf HEAD -- openspec/changes/scope-review-queue-by-project openspec/specs/verification/spec.md
 openspec/changes/scope-review-queue-by-project/tasks.md | 12 ++++++------
 1 file changed, 6 insertions(+), 6 deletions(-)
$ git diff --exit-code 81e2fccf HEAD -- openspec/changes/scope-review-queue-by-project/specs/verification/spec.md openspec/specs/verification/spec.md
[无输出]
SPEC_BYTE_DIFF_RC=0
```

唯一既有差异是 P545 已接受的 1.1–2.4 勾选；原四条 delta 与正式规格基准均未漂移。

### 私有试做与逐块审计

私有根 `/var/tmp/a26-archive.GIrMRO`，先复制 `openspec` 为 `project/openspec` 与 `before-openspec`，再只在副本执行：

```text
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" archive -y scope-review-queue-by-project
Task status: ✓ Complete
Specs to update:
  verification: update
Applying changes to openspec/specs/verification/spec.md:
  ~ 4 modified
Totals: + 0, ~ 4, - 0, → 0
Specs updated successfully.
Change 'scope-review-queue-by-project' archived as '2026-12-17-scope-review-queue-by-project'.
```

原件与整树比较：

```text
$ diff -qr before-openspec/changes/scope-review-queue-by-project project/openspec/changes/archive/2026-12-17-scope-review-queue-by-project
[无输出]
ARCHIVED_ORIGINALS_DIFF_RC=0
$ diff -qr before-openspec project/openspec
Only in project/openspec/changes/archive: 2026-12-17-scope-review-queue-by-project
Only in before-openspec/changes: scope-review-queue-by-project
Files before-openspec/specs/verification/spec.md and project/openspec/specs/verification/spec.md differ
TREE_DIFF_RC=1（上述预期差异；比较本身无执行错误）
```

逐块脚本输出：

```text
PREFIX_BYTE_IDENTICAL=true
REQUIREMENT_ORDER_IDENTICAL=true
REQUIREMENT_COUNT=47
CHANGED_REQUIREMENTS=4
CHANGED_SET_EQUALS_DELTA=true
ALL_OTHER_REQUIREMENT_BLOCKS_BYTE_IDENTICAL=true
DELTA_BYTE_MATCH=The hard timeout covers the gate run, not the queue exact=True ignoring_trailing_newlines=True
DELTA_BYTE_MATCH=The gate lock's holder record names its kind, its owner, its elapsed time and its bound exact=True ignoring_trailing_newlines=True
DELTA_BYTE_MATCH=A nested run does not queue on the machine lock, and its work stays inside the section that spawned it exact=True ignoring_trailing_newlines=True
DELTA_BYTE_MATCH=The correctness gate judges correctness only, and a duration is a reading exact=False ignoring_trailing_newlines=True
ONLY_TRAILING_NEWLINE_FORMAT_DIFFERENCES=true
TRIAL_CONTENT_ASSERTION=PASS
```

唯一格式差异：第四条目标要求块在下一项原有要求之前多一个末尾换行，即原生分隔空行；正文没有差别。完整 diff 保存为私有根的 `verification.diff`。

### 正式原生移档与提交形状

正式执行前 `diff -r openspec /var/tmp/a26-archive.GIrMRO/before-openspec` 无输出，确认输入仍是试做同一份。随后在同一任务分支只执行一次相同 archive 命令，输出与试做相同；`FORMAL_ARCHIVE_RC=0`。

```text
$ diff -r openspec /var/tmp/a26-archive.GIrMRO/project/openspec
[无输出]
FORMAL_TRIAL_TREE_MATCH=1
$ git diff --cached --name-status -M100%
R100  …/.openspec.yaml → …/.openspec.yaml
R100  …/design.md → …/design.md
R100  …/proposal.md → …/proposal.md
R100  …/specs/verification/spec.md → …/specs/verification/spec.md
R100  …/tasks.md → …/tasks.md
M     openspec/specs/verification/spec.md
R100=5 M=1 OTHER=0
$ git diff --cached --check
[无输出]
```

正式结果为 `7d1fa3ea`；活动目录已消失，归档目录五份文件齐全，`ARCHIVED_CHECKED=7`、`ARCHIVED_ALL=7`。

### 最终规定检查

在本人分支、报告已写入的工作树上实际执行：

```text
$ cmp <(git show 81e2fccf:openspec/changes/scope-review-queue-by-project/specs/verification/spec.md) openspec/changes/archive/2026-12-17-scope-review-queue-by-project/specs/verification/spec.md
[无输出]
ARCHIVED_DELTA_EQUALS_81E2FCCF=1
$ cmp <(git show 81e2fccf:openspec/specs/verification/spec.md) /var/tmp/a26-archive.GIrMRO/before-openspec/specs/verification/spec.md
[无输出]
PRE_ARCHIVE_MAIN_EQUALS_81E2FCCF=1

$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all
✓ spec/writing-discipline
Totals: 22 passed, 0 failed (22 items)
OPENSpec_VALIDATE_ALL_RC=0

$ TMPDIR=/var/tmp bash skills/teamsmith/tests/spec-refs.sh --check
retired openspec/specs/verification/spec.md:957 docs/team/reviews/<ID>.md by separate-maintenance-tests
retired openspec/specs/verification/spec.md:986 docs/team/reviews/T1.1.md by separate-maintenance-tests
spec-refs: judged 116 reference(s) (48 distinct) in 15120 effective line(s); retired 2; undeclared 0; id families used [D,E,F,M,P,V] named [D,E,F,M,P,V]
SPEC_REFS_RC=0

$ TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=/home/<user>/Documents/syncthing/Work/Projects/pm-skills/.worktrees/dev3 scope=published files=3389 hits=0 names=ok user=resolved
LEDGER_BAN_RC=0

$ git diff --check
$ git diff --cached --check
$ git diff --check 7cb27334..HEAD
[三条均无输出]
GIT_DIFF_CHECKS_RC=0

$ diff -r openspec /var/tmp/a26-archive.GIrMRO/project/openspec
[无输出]
FINAL_FORMAL_TRIAL_TREE_MATCH=1
ARCHIVED_CHECKED=7 ARCHIVED_ALL=7
```

- Verdict: PASS（仅限上述说明归档与静态检查范围）。
- Notes: 普通 validate 的警告已在上文披露；完整日志在私有根 `final-validate.log`、`final-spec-refs.log`、`final-ledger-ban.log`。未运行 strict、产品测试、完整套件、team review、共享锁、安装或发布。
- Ledger ban: `files=3389 hits=0 names=ok user=resolved`，rc=0；读取的是本人工作树，包含本报告。

## Flip evidence

N/A：本任务是已验收说明的归档，不是缺陷修复；未做产品变异或行为翻转。

## Decisions and deviations

- 采用 D298 的 PM 限定确认，没有新增产品决定。
- 仅第四条目标块出现上述原生末尾空行；没有其它内容偏差、额外写入或手工同步。
- 私有试做与正式移档各一次；没有跳过参数、强行归档、第二次正式归档或清理其它工作位置。私有根保留供 PM 核对。

## Suggested next steps

- PM 按本报告与实际提交验收 A26；通过后按项目分支规则合入。无产品重启、安装或发布事项。
