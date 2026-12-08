# A24 · 同步任务表待办判定的正式说明

agent: dev2   status: delivered   time: 2026-12-08T06:37:34Z
branch: `task/A24-archive-scope-pending-to-task-table`   PR/MR: -

**归档范围内已交付。** OpenSpec 1.16.0 私有试做与本人分支正式 `archive -y scope-pending-to-task-table` 各执行一次，均 rc=0；正式目录为 `2026-12-08-scope-pending-to-task-table`。六份规划文件全部 R100；`board-and-status` 只新增已审一条，`watchdog` 只修改同名一条，`panel` 未改。正式与试做的整个 `openspec/` 树逐字节相同，Purpose、其余要求、内容、场景和顺序均未改。普通 validate 20/20、spec-refs 117 条、账本隐私及 Git 范围核对通过；未运行全仓 strict、产品或发布检查。

## Deliverables

| Path | What |
|---|---|
| `openspec/changes/archive/2026-12-08-scope-pending-to-task-table/` | 原生一次归档；六份工件与入档前版本逐字节相同 |
| `openspec/specs/board-and-status/spec.md` | 只追加 `Board-derived pending work comes only from the task table` 及其五个场景 |
| `openspec/specs/watchdog/spec.md` | 只替换 `Ordinary patrol distinguishes running-PM actions from recovery` 的已审要求与场景 |
| `docs/team/reports/A24-dev2.md` | 本报告、原生归档、原件同一性、目标范围及静态检查回执 |

原生同步提交：`d691c8fd`（`docs(openspec): archive task-table pending scope (A24)`）。报告另作小步提交；不推送、不合并。私有试做、完整日志、审计脚本和差异文件保留在 `/var/tmp/a24-board-pending-archive.Svb4Bk/`，待 PM 收存后再清，本席位未提前清理。

## OpenSpec assessment

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | 6/6 工件；1 added / 1 modified | 实施清单实际 5/5；试做与正式输出均为 `+ 1, ~ 1, - 0, → 0`，六份现存工件全部入档 |
| Correctness | PASS（归档范围） | 六份工件全部 R100；目标块与已接受 delta 精确相同，普通 validate 20 passed / 0 failed、spec-refs undeclared 0，均 rc=0 |
| Coherence | PASS（归档范围） | 正式与试做 `diff -r openspec …` 无输出；逐块字节审计为全部 MATCH、unexpected=0，`panel` 字节不变 |

## CRITICAL

- None。

## WARNING

- None（归档范围）。普通 `openspec validate --all` 有 224 条 `[WARNING]` 文字长度或 Purpose 提示、0 条 `[ERROR]`，最终 20 passed / 0 failed、rc=0。本单按 D226 使用非 strict 校验，不将这些提示写成 strict 已通过。

## SUGGESTION

- None。

## Final assessment

- Counts: CRITICAL 0 · WARNING 0 · SUGGESTION 0（本单归档同步范围）。
- Readiness: 六份原件移动、两份正式说明的目标同步及本报告列出的静态检查范围内可交付。
- Unverified applicable checks and reasons: 按任务书明确不跑全仓 strict、产品行为、完整 smoke、终端、发布、当前 Pulse 或真实项目操作；这些项目本轮未执行，不记为通过。V215 首轮正式 FAIL 保留；本单采用其首轮行为、修正预期只读核对及合并版 `ee54f78c` 的已接受组合证据，没有重跑或改判产品检查。

## Verification evidence (must have actually been run)

以下 OpenSpec 命令均使用：

```text
$ export PATH="$HOME/.bun/bin:$PATH"
$ openspec --version
1.16.0
```

### 分支、归属和归档前置条件

```text
$ git branch --show-current
task/A24-archive-scope-pending-to-task-table
$ git status --short
[无输出]
```

`OWNERSHIP.md` 临时授予本席位该 change、唯一归档目录、两份正式规格中的目标要求及本报告。D276 按 D241 确认只做文档同步；`reviews/V215.md` 接受合并版 `ee54f78c` 与原验证者 `8d9087bf` 的合并证据。

```text
$ bash skills/teamsmith/scripts/team change status scope-pending-to-task-table
change scope-pending-to-task-table · not ready
  tasks
    A24     archive      dev2    wip     …
    P523    opsx-propose dev2    done    docs/team/P523.md: PASS
    P524    opsx-apply   dev     done    docs/team/P524.md: PASS
    V214    opsx-verify  dev3    done    docs/team/V214.md: PASS
    V215    opsx-verify  verify  done    docs/team/V215.md: PASS
  blockers
    A24 · archive · wip · 看板状态 wip；① 复验记录不存在；② 尚无本报告；③ 尚无归档目录
change_status_rc=1
$ rg -c '^- \[x\] [12]\.' openspec/changes/scope-pending-to-task-table/tasks.md
5
$ rg -c '^- \[[ x]\] [12]\.' openspec/changes/scope-pending-to-task-table/tasks.md
5
```

该 rc=1 只来自 A24 自己当时的 wip 状态、尚无报告和归档目录；其它四项任务均 done，实施清单 5/5，没有其它 blocker。

### 私有试做：一次

试做根由指定命令创建：

```text
$ mktemp -d -p /var/tmp a24-board-pending-archive.XXXXXX
/var/tmp/a24-board-pending-archive.Svb4Bk
$ cp -a openspec /var/tmp/a24-board-pending-archive.Svb4Bk/project/openspec
$ cp -a openspec /var/tmp/a24-board-pending-archive.Svb4Bk/before-openspec
source_files=566
trial_files=566
```

随后只在该副本执行：

```text
$ openspec archive -y scope-pending-to-task-table
Task status: ✓ Complete

Specs to update:
  board-and-status: update
  watchdog: update
Applying changes to openspec/specs/board-and-status/spec.md:
  + 1 added
Applying changes to openspec/specs/watchdog/spec.md:
  ~ 1 modified
Totals: + 1, ~ 1, - 0, → 0
Specs updated successfully.
Change 'scope-pending-to-task-table' archived as '2026-12-08-scope-pending-to-task-table'.
trial_archive_rc=0
```

私有审计脚本 `audit_trial.py` 对全部 566 份文件计算 SHA-256，检查文件集合、六份原件、`panel` 不变及两个目标块的精确重建。最终输出：

```text
MATCH artifact .openspec.yaml
MATCH artifact design.md
MATCH artifact proposal.md
MATCH artifact specs/board-and-status/spec.md
MATCH artifact specs/watchdog/spec.md
MATCH artifact tasks.md
MATCH panel spec unchanged
MATCH board-and-status is original bytes plus approved ADDED requirement
MATCH watchdog is approved MODIFIED requirement with all other bytes unchanged
PASS files=566 artifacts=6 modified=2 unexpected=0
trial_byte_audit_rc=0
```

`board-and-status` 的试做结果等于原文件加原生块间空行及已审 ADDED requirement；`watchdog` 等于已审 MODIFIED requirement 原位替换，其它字节不变。没有额外交接取舍或格式差异。完整差异与日志为私有根的 `trial-tree-diff.txt`、`trial-board.diff`、`trial-watchdog.diff`、`trial-byte-audit.log`。

### 唯一一次正式原生归档

```text
$ openspec archive -y scope-pending-to-task-table
Task status: ✓ Complete

Specs to update:
  board-and-status: update
  watchdog: update
Applying changes to openspec/specs/board-and-status/spec.md:
  + 1 added
Applying changes to openspec/specs/watchdog/spec.md:
  ~ 1 modified
Totals: + 1, ~ 1, - 0, → 0
Specs updated successfully.
Change 'scope-pending-to-task-table' archived as '2026-12-08-scope-pending-to-task-table'.
formal_archive_rc=0

$ diff -r openspec /var/tmp/a24-board-pending-archive.Svb4Bk/project/openspec
[无输出]
formal_trial_tree_diff_rc=0
formal_trial_tree_diff_bytes=0
```

没有手工移动或同步、跳过参数或第二次正式归档；试做的逐块字节审计因此也适用于正式结果。

### 六份原件同一性与精确文件集

归档提交的 `git diff HEAD^ HEAD --name-status -M100%` 为六条 R100 加两条 M：

```text
R100  openspec/changes/scope-pending-to-task-table/.openspec.yaml
      → openspec/changes/archive/2026-12-08-scope-pending-to-task-table/.openspec.yaml
R100  …/design.md    → …/design.md
R100  …/proposal.md  → …/proposal.md
R100  …/tasks.md     → …/tasks.md
R100  …/specs/board-and-status/spec.md → …/specs/board-and-status/spec.md
R100  …/specs/watchdog/spec.md         → …/specs/watchdog/spec.md
M  openspec/specs/board-and-status/spec.md
M  openspec/specs/watchdog/spec.md
R100=6
M=2
other=0
```

完整未缩写路径保存在私有根 `committed-name-status.tsv`；隐藏元数据 `.openspec.yaml` 也在六份 R100 内。没有 `panel` 或其它写集。

### 归档后普通校验、引用与 Git 检查

```text
$ openspec validate --all
…
✓ spec/writing-discipline
Totals: 20 passed, 0 failed (20 items)
validate_rc=0
validate_warning_markers=224
validate_error_markers=0

$ bash skills/teamsmith/tests/spec-refs.sh --check
spec-refs: judged 117 reference(s) (48 distinct) in 14811 effective line(s); retired 0; undeclared 0; id families used [D,E,F,M,P,V] named [D,E,F,M,P,V]
spec_refs_rc=0

$ git diff --cached --check
[归档提交前无输出]
cached_diff_check_rc=0
$ git diff HEAD^ HEAD --check
[归档提交后无输出]
archive_commit_diff_check_rc=0
```

普通 validate 完整输出为私有根的 `formal-validate.log`；省略号只省略同类 warning 和成功行，不省略失败。没有运行 strict。

### 账本隐私检查

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: names：名单已配置（…/.pi/team/forbidden-names.txt，命中即红）
ledger-ban: root=<worktree> scope=published files=3285 hits=0 names=ok user=resolved
ledger_report_rc=0

$ git diff --check
[无输出]
report_diff_check_rc=0
```

完整原始输出保存在私有根 `ledger-ban-report.log`。

- Verdict: pass（归档同步及以上静态检查范围）。
- Notes: 只声明归档同步与上述静态检查；未运行项已在 Final assessment 列明。
- Ledger ban: 在本人 worktree、本人分支最终报告树上运行，实际结果见上。

## Flip evidence

N/A — 本单是已验收文字变更的归档同步，不是缺陷修复。P524/V215 的候选、合并及首轮 FAIL 保持原记录，本单没有重跑或复制成新证据。

## Decisions and deviations

- 无范围偏离。实际六份工件包含 `.openspec.yaml`，均按原生工具 R100 入档。
- 原生结果没有试做与正式差异，也没有目标外正文或额外空行变化；没有手改待同步文字。
- 没有改产品、测试、配置、看板、真实运行状态、当前 Pulse 或发布对象；没有清理私有试做根。

## Suggested next steps

- PM 复验本分支的归档对象、目标范围、字节审计和静态回执后按 local 模式合并；不推送、不发布。临时证据根留给 PM 收存，本席位不提前清理。
