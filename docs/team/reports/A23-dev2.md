# A23 · 同步普通巡检和任务摘要的正式说明

agent: dev2   status: delivered   time: 2026-11-30T13:25:56Z
branch: `task/A23-archive-pulse-actionable-notices`   PR/MR: -

**归档范围内已交付。** OpenSpec 1.16.0 私有试做与正式 `archive -y pulse-actionable-notices` 各执行一次，均 rc=0；正式目录为 `2026-11-30-pulse-actionable-notices`。九份规划文件全部 R100；`watchdog` 移除两条旧要求并新增两条已审要求，其余四份规格共修改五个同名要求。正式与试做的整个 `openspec/` 树逐字节相同，Purpose、未点名要求、场景和顺序均保持不变。普通 validate 20/20、spec-refs 117 条及 Git 差异检查通过；未运行全仓 strict 或产品验证。

## Deliverables

| Path | What |
|---|---|
| `openspec/changes/archive/2026-11-30-pulse-actionable-notices/` | 原生一次归档；九份工件与入档前版本逐字节相同 |
| `openspec/specs/watchdog/spec.md` | 只移除两条已审旧要求并追加两条已审新要求 |
| `openspec/specs/board-and-status/spec.md` | 只替换任务摘要识别待验交付的同名要求 |
| `openspec/specs/init-skill/spec.md` | 只替换共享规则与角色程序说明中的普通通知场景 |
| `openspec/specs/notify-and-inbox/spec.md` | 只替换两个同名要求中的旧周期提醒前提 |
| `openspec/specs/panel/spec.md` | 只替换状态栏当前计数与只读观察的同名要求 |
| `docs/team/reports/A23-dev2.md` | 本报告、原件同一性、目标块与格式审计、静态检查回执 |

归档提交：`bc0f23b1`（`docs(openspec): archive pulse actionable notices (A23)`）。报告另作小步提交；不推送、不合并。私有试做、原始日志、审计脚本和差异文件保留在 `/var/tmp/a23-pulse-notices-archive.4lkOVe/`，待 PM 收存后再清。

## OpenSpec assessment

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | 9/9；归档 2 added / 5 modified / 2 removed | 清单 10/10；试做与正式输出均为 `+ 2, ~ 5, - 2, → 0`，九份现存工件全部入档 |
| Correctness | PASS（归档范围） | 九份工件全部 R100；目标要求块与已接受 delta 相同，其它要求正文不变；普通 validate 20 passed / 0 failed、spec-refs 117 条均 rc=0 |
| Coherence | PASS（归档范围） | 正式与试做 `diff -r openspec …` 无输出；除下列四处原生边界空行外，逐块字节审计无额外差异 |

## CRITICAL

- None。

## WARNING

- None（归档范围）。普通 `openspec validate --all` 有 223 条 `[WARNING]` 文字长度或 Purpose 提示、0 条 `[ERROR]`，最终 20 passed / 0 failed、rc=0。本单不将这些提示写成 strict 已通过，也不按任务书运行全仓 strict。

## SUGGESTION

- None。

## Final assessment

- Counts: CRITICAL 0 · WARNING 0 · SUGGESTION 0（本单归档同步范围）。
- Readiness: 九份原件移动、五份规格的目标要求同步及本报告列出的静态检查范围内可交付。
- Unverified applicable checks and reasons: 按任务书明确不跑全仓 strict、产品行为、完整 smoke、实机、发布、当前 Pulse 或真实项目操作；这些项目本轮未执行，不记为通过。V211 首轮及两次首次摘要 FAIL 保留原记录；本单采用其最终合并版 `22c48eca57e4` 与验证者 `7d562c5c49ea` 的已接受证据，没有重跑或改判产品检查。未审核提交的正式交回、同文通知回放、§0b 三项、真实模型及其他未选段仍属原报告的未测边界。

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
task/A23-archive-pulse-actionable-notices
$ git status --short --branch
## task/A23-archive-pulse-actionable-notices
```

`OWNERSHIP.md` 临时授予本席位该 change、唯一归档目录、五份正式规格中 delta 点名的要求及本报告。D273 按 D241 确认只做这项文档同步；`reviews/V211.md` 接受最终合并版 `22c48eca57e4`，验证者报告 `7d562c5c49ea` 记录技能树同一、三份后续文件 3/3 一致及首次摘要 20 份材料校验通过。

```text
$ bash skills/teamsmith/scripts/team change status pulse-actionable-notices
change pulse-actionable-notices · not ready
  tasks
    A23     archive  dev2      wip     未合并（分支没有自己的改动）…
    P515    opsx-explore dev2      done    docs/team/P515.md: PASS
    P518    opsx-propose dev2      done    docs/team/P518.md: PASS
    P519    opsx-apply dev       done    docs/team/P519.md: PASS
    V210    opsx-verify dev3      done    docs/team/V210.md: PASS
    V211    opsx-verify verify    done    docs/team/V211.md: PASS
  blockers
    A23 · archive · wip · 看板状态 wip；① 复验记录不存在；② 尚无本报告；③ 尚无归档目录
change_status_rc=1
```

该 rc=1 只来自 A23 自己当时的 wip 状态、尚无报告和归档目录；其它五项任务均 done，实施清单 10/10，没有其它 blocker。

### 私有试做：一次

试做根由 `mktemp -d -p /var/tmp a23-pulse-notices-archive.XXXXXX` 创建；将实际分支的 `openspec/` 用 `cp -a` 复制到 `$trial_root/project/`，另一份保存为 `$trial_root/before-openspec/`，随后只在该副本执行：

```text
$ openspec archive -y pulse-actionable-notices
Task status: ✓ Complete

Specs to update:
  board-and-status: update
  init-skill: update
  notify-and-inbox: update
  panel: update
  watchdog: update
Applying changes to openspec/specs/board-and-status/spec.md:
  ~ 1 modified
Applying changes to openspec/specs/init-skill/spec.md:
  ~ 1 modified
Applying changes to openspec/specs/notify-and-inbox/spec.md:
  ~ 2 modified
Applying changes to openspec/specs/panel/spec.md:
  ~ 1 modified
Applying changes to openspec/specs/watchdog/spec.md:
  + 2 added
  - 2 removed
Totals: + 2, ~ 5, - 2, → 0
Specs updated successfully.
Change 'pulse-actionable-notices' archived as '2026-11-30-pulse-actionable-notices'.
trial_archive_rc=0
```

试做完整树差异只包含原目录消失、唯一 dated 目录出现和五份目标规格变化。最终字节审计为 146 条 MATCH、0 条 FAIL；九份工件 `diff` 全部一致。`audit_trial.py`、`trial-byte-audit.log` 和 `spec-diffs.txt` 均在私有根；没有手改试做结果。

原生工具只在下列四处条款边界各增加一个空行，按 D266 逐处保留并记录；目标块文字及场景没有额外变化：

1. `board-and-status`：`Delivered-but-unverified work is detected` 之后。
2. `init-skill`：`Installed team instructions separate shared rules from role procedures without losing required duties` 之后。
3. `panel`：`The status band answers "who is in charge" and "is there work"` 之后。
4. `watchdog`：`SID-linked evidence follows the committed launch rather than a neighboring session` 之后、两条新增要求之前。

`notify-and-inbox` 没有额外空行；五份规格的 Purpose 与要求前缀字节均未改变。

### 唯一一次正式原生归档

```text
$ openspec archive -y pulse-actionable-notices
Task status: ✓ Complete
…
Totals: + 2, ~ 5, - 2, → 0
Specs updated successfully.
Change 'pulse-actionable-notices' archived as '2026-11-30-pulse-actionable-notices'.
formal_archive_rc=0

$ diff -r openspec /var/tmp/a23-pulse-notices-archive.4lkOVe/project/openspec
[无输出]
formal_trial_tree_diff_rc=0
formal_trial_tree_diff_bytes=0
```

正式输出的五份规格及总数与试做逐项相同；省略号只省略上述已列的相同步骤。没有手工移动或同步、跳过参数或第二次正式归档；试做的逐块字节审计因此也适用于正式结果。

### 九份原件同一性与精确文件集

暂存后的实际 `git diff --cached --name-status -M100%` 为九条 R100 加五条 M：

```text
R100  openspec/changes/pulse-actionable-notices/.openspec.yaml
      → openspec/changes/archive/2026-11-30-pulse-actionable-notices/.openspec.yaml
R100  openspec/changes/pulse-actionable-notices/design.md
      → openspec/changes/archive/2026-11-30-pulse-actionable-notices/design.md
R100  openspec/changes/pulse-actionable-notices/proposal.md
      → openspec/changes/archive/2026-11-30-pulse-actionable-notices/proposal.md
R100  openspec/changes/pulse-actionable-notices/tasks.md
      → openspec/changes/archive/2026-11-30-pulse-actionable-notices/tasks.md
R100  …/specs/board-and-status/spec.md  → …/specs/board-and-status/spec.md
R100  …/specs/init-skill/spec.md       → …/specs/init-skill/spec.md
R100  …/specs/notify-and-inbox/spec.md → …/specs/notify-and-inbox/spec.md
R100  …/specs/panel/spec.md            → …/specs/panel/spec.md
R100  …/specs/watchdog/spec.md         → …/specs/watchdog/spec.md
M  openspec/specs/board-and-status/spec.md
M  openspec/specs/init-skill/spec.md
M  openspec/specs/notify-and-inbox/spec.md
M  openspec/specs/panel/spec.md
M  openspec/specs/watchdog/spec.md
R100=9
M=5
other=0
```

完整未缩写路径保存在私有根 `staged-name-status.tsv`；隐藏元数据 `.openspec.yaml` 也在九份 R100 内。

### 归档后普通校验与引用检查

```text
$ openspec validate --all
…
✓ spec/watchdog
✓ spec/writing-discipline
Totals: 20 passed, 0 failed (20 items)
validate_rc=0
warning_markers=223
error_markers=0

$ bash skills/teamsmith/tests/spec-refs.sh --check
spec-refs: judged 117 reference(s) (48 distinct) in 14765 effective line(s); retired 0; undeclared 0; id families used [D,E,F,M,P,V] named [D,E,F,M,P,V]
spec_refs_rc=0
```

普通 validate 完整输出为私有根的 `formal-validate.log`；省略号只省略同类 warning 和成功行，不省略失败。没有运行 strict。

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
ledger-ban: names：名单已配置（…/.pi/team/forbidden-names.txt，命中即红）
ledger-ban: root=<worktree> scope=published files=3241 hits=0 names=ok user=resolved
ledger_rc=0
```

完整原始输出保存在私有根 `ledger-ban.log`。

- Verdict: pass（归档同步及以上静态检查范围）。
- Notes: 只声明归档同步与上述静态检查；未运行项已在 Final assessment 列明。
- Ledger ban: 在本人 worktree、本人分支树上运行，实际结果见上。

## Flip evidence

N/A — 本单是已验收文字变更的归档同步，不是缺陷修复。P519/V211 的候选、合并、首次摘要及普通巡检证据保持原记录，本单没有重跑或复制成新证据。

## Decisions and deviations

- 无范围偏离。实际九份工件包含 `.openspec.yaml`，均按原生工具 R100 入档。
- 原生工具引入的四处边界空行已逐处列明；没有改写长条款、Purpose 或其它正文。
- 没有改产品、测试、配置、看板、任务总数、真实运行状态或当前 Pulse；没有处理另记 ROADMAP 的摘要统计问题。

## Suggested next steps

- PM 复验本分支的归档对象、目标范围、字节审计和静态回执后按 local 模式合并；不推送、不发布。临时证据根留给 PM 收存，本席位不提前清理。
