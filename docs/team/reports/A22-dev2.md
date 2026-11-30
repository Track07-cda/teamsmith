# A22 · 同步常用任务标签的正式说明

agent: dev2   status: delivered   time: 2026-11-30T06:12:40Z
branch: `task/A22-archive-starter-task-labels`   PR/MR: -

**归档范围内已交付。** OpenSpec 1.16.0 私有试做与正式 `archive -y starter-task-labels` 各执行一次，均 rc=0；正式目录为 `2026-11-30-starter-task-labels`。七份规划文件全部 R100；`board-and-status` 修改两个要求，`init-skill` 新增一个并修改一个要求，`panel` 修改一个要求。正式与试做的整个 `openspec/` 树逐字节相同，Purpose、未点名要求、场景和顺序均保持不变。普通 validate 20/20、spec-refs 122 条及 Git 差异检查通过；未运行全仓 strict 或产品验证。

## Deliverables

| Path | What |
|---|---|
| `openspec/changes/archive/2026-11-30-starter-task-labels/` | 原生一次归档；七份工件与入档前版本逐字节相同 |
| `openspec/specs/board-and-status/spec.md` | 只替换两个已审核的同名要求 |
| `openspec/specs/init-skill/spec.md` | 只追加首次初始化常用标签要求，并替换一个已审核的同名要求 |
| `openspec/specs/panel/spec.md` | 只替换项目设置任务标签管理的同名要求 |
| `docs/team/reports/A22-dev2.md` | 本报告、原件同一性、目标块与格式审计、静态检查回执 |

归档提交：`a963d7c1`（`docs(openspec): archive starter task labels (A22)`）。报告另作小步提交；不推送、不合并。私有试做、原始日志和差异文件保留在 `/var/tmp/a22-starter-task-labels-archive.2NupqF/`，待 PM 收存后再清。

## OpenSpec assessment

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | 4/4；归档 1 added / 4 modified | 清单 4/4；试做与正式输出均为 `+ 1, ~ 4, - 0, → 0`，七份现存工件全部入档 |
| Correctness | PASS（归档范围） | 七份工件全部 R100；五个目标要求块与已接受 delta 相同，其它要求正文不变；普通 validate 20 passed / 0 failed、spec-refs 122 条均 rc=0 |
| Coherence | PASS（归档范围） | 正式与试做 `diff -r openspec …` 无输出；最小 delta 应用与正式结果逐字节相同，没有额外空行或其它格式差异 |

## CRITICAL

- None。

## WARNING

- None（归档范围）。普通 `openspec validate --all` 有 224 条 `[WARNING]` 文字长度或 Purpose 提示、0 条 `[ERROR]`，最终 20 passed / 0 failed、rc=0。本单不将这些提示写成 strict 已通过，也不按任务书运行全仓 strict。

## SUGGESTION

- None。

## Final assessment

- Counts: CRITICAL 0 · WARNING 0 · SUGGESTION 0（本单归档同步范围）。
- Readiness: 七份原件移动、五个目标要求同步及本报告列出的静态检查范围内可交付。
- Unverified applicable checks and reasons: 按任务书明确不跑全仓 strict、产品行为、完整 smoke、安装、UI、发布、当前 Pulse 或真实项目操作；这些项目本轮未执行，不记为通过。V208 首轮 FAIL 与 WARNING 保留原记录；本单采用其最终合并版 `970033f996d5` 的 19/19 同一性与实际补七项证据，没有重跑或改判产品检查。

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
task/A22-archive-starter-task-labels
$ git rev-parse --show-toplevel
<worktree>（本人 `.worktrees/dev2`）
$ git status --short --branch
## task/A22-archive-starter-task-labels
```

`OWNERSHIP.md` 临时授予本席位该 change、唯一归档目录、三份正式规格的五个目标条款及本报告。D272 按 D241 确认只做这项文档同步；V208 最终合并版报告 `970033f996d5` 记录 19/19 文件同一，以及合并版 `80d4077927f4` 在私有样本实际补七项且保留自定义值、关联、看板和配置。

```text
$ bash skills/teamsmith/scripts/team change status starter-task-labels
change starter-task-labels · not ready
  tasks
    A22     archive  dev2      blocked …仅本归档任务自身…
    P512    opsx-explore dev2      done    docs/team/P512.md: PASS
    P513    opsx-propose dev2      done    docs/team/P513.md: PASS
    P514    opsx-apply dev-bob   done    docs/team/P514.md: PASS
    V207    opsx-verify dev3      done    docs/team/V207.md: PASS
    V208    opsx-verify verify    done    docs/team/V208.md: PASS
  blockers
    A22 · archive · blocked · …尚无本报告及归档目录…
change_status_rc=1
```

该 rc=1 只来自 A22 自己当时的 blocked 状态、尚无报告和归档目录；其它任务均 done，没有其它 blocker。

### 私有试做：一次

试做根由 `mktemp -d -p /var/tmp a22-starter-task-labels-archive.XXXXXX` 创建；将实际分支的 `openspec/` 用 `cp -a` 复制到 `$trial_root/project/`，另一份保存为 `$trial_root/before-openspec/`，随后只在该副本执行：

```text
$ openspec archive -y starter-task-labels
Task status: ✓ Complete

Specs to update:
  board-and-status: update
  init-skill: update
  panel: update
Applying changes to openspec/specs/board-and-status/spec.md:
  ~ 2 modified
Applying changes to openspec/specs/init-skill/spec.md:
  + 1 added
  ~ 1 modified
Applying changes to openspec/specs/panel/spec.md:
  ~ 1 modified
Totals: + 1, ~ 4, - 0, → 0
Specs updated successfully.
Change 'starter-task-labels' archived as '2026-11-30-starter-task-labels'.
trial_archive_rc=0
```

试做完整树差异只包含原目录消失、唯一 dated 目录出现和三份目标规格变化；七份工件 `diff -r` rc=0。目标块审计实跑结果：

```text
MATCH board-and-status: Purpose and pre-requirement bytes unchanged (342 bytes)
MATCH board-and-status: original requirement order unchanged; ADDED blocks appended
MATCH board-and-status: Project labels are managed by name beside the board
MATCH board-and-status: Project label definition commands can report a structured outcome
EXACT board-and-status: native output equals original bytes plus named delta blocks; no extra blank-line changes
MATCH init-skill: Purpose and pre-requirement bytes unchanged (378 bytes)
MATCH init-skill: original requirement order unchanged; ADDED blocks appended
MATCH init-skill: First initialization creates the shipped starter task labels
MATCH init-skill: The CLI ships as one npm bin entry and the package carries what it runs
EXACT init-skill: native output equals original bytes plus named delta blocks; no extra blank-line changes
MATCH panel: Purpose and pre-requirement bytes unchanged (734 bytes)
MATCH panel: original requirement order unchanged; ADDED blocks appended
MATCH panel: Project settings manage the current project's task label definitions
EXACT panel: native output equals original bytes plus named delta blocks; no extra blank-line changes
trial_byte_audit_rc=0
```

审计脚本、完整输出和 `trial-tree.diff` 均在私有根；没有手改试做结果。

### 唯一一次正式原生归档

```text
$ openspec archive -y starter-task-labels
Task status: ✓ Complete

Specs to update:
  board-and-status: update
  init-skill: update
  panel: update
Applying changes to openspec/specs/board-and-status/spec.md:
  ~ 2 modified
Applying changes to openspec/specs/init-skill/spec.md:
  + 1 added
  ~ 1 modified
Applying changes to openspec/specs/panel/spec.md:
  ~ 1 modified
Totals: + 1, ~ 4, - 0, → 0
Specs updated successfully.
Change 'starter-task-labels' archived as '2026-11-30-starter-task-labels'.
formal_archive_rc=0

$ diff -r openspec /var/tmp/a22-starter-task-labels-archive.2NupqF/project/openspec
[无输出]
formal_trial_tree_cmp=exact
```

没有手工移动或同步、硬链接、跳过参数或第二次正式归档；试做的逐块字节审计因此也适用于正式结果。

### 七份原件同一性与精确文件集

暂存后的实际 `git diff --cached --name-status -M100%` 为七条 R100 加三条 M：

```text
R100  openspec/changes/starter-task-labels/.openspec.yaml
      → openspec/changes/archive/2026-11-30-starter-task-labels/.openspec.yaml
R100  openspec/changes/starter-task-labels/design.md
      → openspec/changes/archive/2026-11-30-starter-task-labels/design.md
R100  openspec/changes/starter-task-labels/proposal.md
      → openspec/changes/archive/2026-11-30-starter-task-labels/proposal.md
R100  openspec/changes/starter-task-labels/specs/board-and-status/spec.md
      → openspec/changes/archive/2026-11-30-starter-task-labels/specs/board-and-status/spec.md
R100  openspec/changes/starter-task-labels/specs/init-skill/spec.md
      → openspec/changes/archive/2026-11-30-starter-task-labels/specs/init-skill/spec.md
R100  openspec/changes/starter-task-labels/specs/panel/spec.md
      → openspec/changes/archive/2026-11-30-starter-task-labels/specs/panel/spec.md
R100  openspec/changes/starter-task-labels/tasks.md
      → openspec/changes/archive/2026-11-30-starter-task-labels/tasks.md
M  openspec/specs/board-and-status/spec.md
M  openspec/specs/init-skill/spec.md
M  openspec/specs/panel/spec.md
archived_files=7
modified_specs=3
other_changes=0
```

### 归档后普通校验与引用检查

```text
$ openspec validate --all
…
✓ spec/writing-discipline
Totals: 20 passed, 0 failed (20 items)
validate_rc=0
warning_markers=224
error_markers=0

$ bash skills/teamsmith/tests/spec-refs.sh --check
spec-refs: judged 122 reference(s) (49 distinct) in 14788 effective line(s); retired 0; undeclared 0; id families used [D,E,F,M,P,V] named [D,E,F,M,P,V]
spec_refs_rc=0
```

普通 validate 完整输出为私有根的 `formal-validate.log`；上文省略号只省略同类 warning 和成功行，不省略失败。没有运行 strict。

### Git 差异检查

```text
$ git diff --cached --check
[归档提交前无输出]
cached_diff_check_rc=0
$ git diff HEAD^ HEAD --check
[归档提交后无输出]
archive_commit_diff_check_rc=0
```

### 账本隐私检查

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=<worktree> scope=published files=3204 hits=0 names=ok user=resolved
ledger_rc=0
```

- Verdict: pass（归档同步及以上静态检查范围）。
- Notes: 只声明归档同步与上述静态检查；未运行项已在 Final assessment 列明。
- Ledger ban: 在本人 worktree、本人分支树上运行，实际结果见上。

## Flip evidence

N/A — 本单是已验收文字变更的归档同步，不是缺陷修复。P514/V208 已有候选、合并及实际安装与设置证据保持原记录，本单没有重跑或复制成新证据。

## Decisions and deviations

- 无范围偏离。实际七份工件包含 `.openspec.yaml`，均按原生工具 R100 入档。
- 原生工具没有引入额外空行或其它格式变化；精确字节审计 rc=0。
- 没有改产品、测试、真实运行状态、当前 Pulse、看板或任务书；首轮额度中断记录保留，本轮从同一干净分支继续。

## Suggested next steps

- PM 复验本分支的归档对象、目标范围、字节审计和静态回执后按 local 模式合并；不推送、不发布。临时证据根留给 PM 收存，本席位不提前清理。
