# A25 · 同步 Pulse 代理忙闲和后台作业的正式说明

agent: dev2   status: delivered   time: 2026-12-08T10:59:34Z
branch: `task/A25-archive-pulse-agent-work-status`   PR/MR: -

**归档范围内已交付。** OpenSpec 1.16.0 私有试做与本人分支正式 `archive -y pulse-agent-work-status` 各执行一次，均 rc=0；正式目录为 `2026-12-08-pulse-agent-work-status`。五份规划文件全部 R100；`panel` 只同步已审两条 MODIFIED 要求，新增 80 行、删除 0 行。原生工具在第二条目标要求末尾、下一条原有要求之前增加一个空行；正文、场景文字和顺序无其他差异。正式与试做的整个 `openspec/` 树逐字节相同。普通 validate 20/20、spec-refs 117 条、账本隐私及 Git 范围核对通过；未运行全仓 strict、产品、终端或发布检查。

## Deliverables

| Path | What |
|---|---|
| `openspec/changes/archive/2026-12-08-pulse-agent-work-status/` | 原生一次归档；五份工件与入档前版本逐字节相同，清单 8/8 |
| `openspec/specs/panel/spec.md` | 只同步 `The agent table…` 与 `The activity column…` 两条已审 MODIFIED 要求 |
| `docs/team/reports/A25-dev2.md` | 本报告、证据映射、原生归档、原件同一性、目标范围及静态检查回执 |

清单勾选提交：`5ba679b7`（只改五项 `[ ]` 为 `[x]`，正文不变；证据位置写入提交说明）。原生归档提交：`7c1b6b27`。报告另作小步提交；不推送、不合并。私有试做、完整日志、审计脚本和差异文件保留在 `/var/tmp/a25-pulse-agent-work-status.UmvPXb/`，待 PM 收存后再处理，本席位未提前清理。

## 已验证证据与清单勾选

勾选只引用已有原件，没有补跑产品行为：

| 清单 | 采用的已有证据 |
|---|---|
| 1.3 | `docs/team/reports/V217-verify.md` 第七轮：同六张原始画面，旧断言 2/4、修订后 6/0；59/100/120 列中英文均保留三种会话状态、独立作业数、任务与退出原因，100 列英文使用 `Open · Jobs 1`。 |
| 2.1 | V217 第六轮：§13c 74/0/0，S4 在中间结束误写 Idle 的隔离副本上实际变红、恢复后通过；§26 156/0/0；§41 121/0/0 且确实执行，身份、同源/冲突来源、作业结束和只读状态指纹断言均保留。 |
| 2.2 | V217 第七轮六帧 6/0，同一轮 `team-bg-stop.sh` 76/0；第六轮 §28 原始结果 175/1/0 与其后定点证据组合使用，不把旧总数改写成全绿。 |
| 2.4 | V217 第六轮真实 Pi `work-status` 1/0：启动、工作、工具后继续、取消、重载、切换/恢复、A/B/F 的实际采用、同 SID 无发布者替代及作业结束均有原件；第七轮确认相应产品与回放输入未变。 |
| 3.1 | V217 第一轮单变更 strict `Change 'pulse-agent-work-status' is valid`、spec-refs rc=0；合并 `d7d8b866` 的 19 项中 18 个 Teamsmith/OpenSpec 文件及作者报告与候选相同。P529 的 V218 合并 `61e9b862` 又核对 81 个相关文件与候选相同，2,044 份历史记录上实际页面仍为五行、仅发起者计一项；`docs/team/reviews/V218.md` 接受本项目现场。 |

V217 第一至第六轮原生 FAIL、第六轮选段 1008/1/3、三个前置 `skill-load` 跳过及 124 个未选段均保留；V218 首轮缺少 `rg` 的 FAIL 与后续 76/0 补验也保留。本单没有重跑或改判这些行为记录，不声称完整套件、真实模型重试或刷新时间已验证。

## OpenSpec assessment

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | 5/5 工件；0 added / 2 modified | 清单 8/8；试做与正式输出均为 `+ 0, ~ 2, - 0, → 0`，五份现存工件全部入档 |
| Correctness | PASS（归档范围） | 五份工件 R100；两个目标块与已接受 delta 相同，仅第二个块末多一个原生分隔空行；普通 validate 20 passed / 0 failed、spec-refs undeclared 0 |
| Coherence | PASS（归档范围） | 正式与试做 `diff -r openspec …` 无输出；其余 565 份共同文件逐字节相同，未点名正文与顺序相同，无额外写集 |

## CRITICAL

- None（本单归档同步范围）。

## WARNING

- None（本单归档同步范围）。普通 `openspec validate --all` 有 224 条 `[WARNING]` 文字长度或 Purpose 提示、0 failed，最终 rc=0。本单按 D226 使用非 strict 校验，不将这些提示写成全仓 strict 已通过。

## SUGGESTION

- None。

## Final assessment

- Counts: CRITICAL 0 · WARNING 0 · SUGGESTION 0（本单归档同步范围）。
- Readiness: 五份原件移动、两条正式说明的目标同步及本报告列出的静态检查范围内可交付。
- Unverified applicable checks and reasons: 按任务书明确不跑全仓 strict、产品行为、完整 smoke、终端、发布、当前 Pulse 或真实项目操作；这些项目本轮未执行，不记为通过。历史验证的警告、跳过和未运行范围见上节，未被归档覆盖成新的成功证据。

## Verification evidence (must have actually been run)

以下 OpenSpec 命令均使用：

```text
$ export PATH="$HOME/.bun/bin:$PATH" OPENSPEC_TELEMETRY=0 TMPDIR=/var/tmp
$ openspec --version
1.16.0
```

### 分支、归属和归档前置条件

```text
$ git branch --show-current
task/A25-archive-pulse-agent-work-status
$ git status --short
[无输出]

$ bash skills/teamsmith/scripts/team change status pulse-agent-work-status
change pulse-agent-work-status · not ready
  tasks
    A25     archive       dev2     wip     …
    P526    opsx-propose  dev3     done    docs/team/P526.md: PASS
    P527    opsx-apply    dev      done    docs/team/P527.md: PASS
    V216    opsx-verify   dev-bob  done    docs/team/V216.md: PASS
    V217    opsx-verify   verify   done    docs/team/V217.md: PASS
  blockers
    A25 · archive · wip · … 复验记录不存在；… 本报告未提交；… 尚无归档目录
    checklist · 5 项未勾 · 1.3 / 2.1 / 2.2 / 2.4 / 3.1
change_status_rc=1
```

该 rc=1 只来自 A25 自己当时的 wip、尚无报告/归档目录和五项未勾；其它四项任务均 done。`OWNERSHIP.md` 临时授予本席位该 change、唯一归档目录、`panel` 原批准条款及本报告；D279 按 D241 只确认已验证说明同步。

第一步只更新五个勾选框，`git diff --check` rc=0，`checked=8 all=8`，提交 `5ba679b7`。任务正文没有改动。

### 私有试做：一次

```text
$ mktemp -d -p /var/tmp a25-pulse-agent-work-status.XXXXXX
/var/tmp/a25-pulse-agent-work-status.UmvPXb
$ cp -a openspec <根>/project/openspec
$ cp -a openspec <根>/before-openspec
source_files=571
trial_files=571

$ cd <根>/project && openspec archive -y pulse-agent-work-status
Task status: ✓ Complete
Specs to update:
  panel: update
Applying changes to openspec/specs/panel/spec.md:
  ~ 2 modified
Totals: + 0, ~ 2, - 0, → 0
Specs updated successfully.
Change 'pulse-agent-work-status' archived as '2026-12-08-pulse-agent-work-status'.
trial_archive_rc=0
```

私有文件审计对全部 571 份文件比较相对路径和字节：

```text
before_files=571 after_files=571
artifact_count=5 artifact_bytes_equal=true
only_expected_moves=true
only_panel_modified=true
unchanged_common_files=565
file_audit_rc=0
panel_numstat=80 0 …/specs/panel/spec.md
spec_audit_rc=0
```

`audit_specs.py` 逐块比较两个目标要求：第一条与 delta 精确相同；第二条等于 delta 加一个末尾 `\n`，即下一条原有要求之前多一个空行。移除两个目标块后，试做前后剩余字节与顺序完全相同。没有正文删改、额外交接取舍或其它格式差异。完整原件为私有根的 `trial-file-audit.json`、`trial-spec-audit.log`、`trial-panel.diff`、`trial-tree-diff.txt`。

### 唯一一次正式原生归档

```text
$ openspec archive -y pulse-agent-work-status
Task status: ✓ Complete
Specs to update:
  panel: update
Applying changes to openspec/specs/panel/spec.md:
  ~ 2 modified
Totals: + 0, ~ 2, - 0, → 0
Specs updated successfully.
Change 'pulse-agent-work-status' archived as '2026-12-08-pulse-agent-work-status'.
formal_archive_rc=0

$ diff -r openspec /var/tmp/a25-pulse-agent-work-status.UmvPXb/project/openspec
[无输出]
formal_trial_tree_diff_rc=0
formal_trial_tree_diff_bytes=0
```

没有手工移动或同步、跳过参数或第二次正式归档；试做的逐块字节审计因此也适用于正式结果。

### 五份原件同一性与精确文件集

归档提交的 `git show --format= --name-status -M100% HEAD` 为五条 R100 加一条 M：

```text
R100  openspec/changes/pulse-agent-work-status/.openspec.yaml
      → openspec/changes/archive/2026-12-08-pulse-agent-work-status/.openspec.yaml
R100  …/design.md    → …/design.md
R100  …/proposal.md  → …/proposal.md
R100  …/tasks.md     → …/tasks.md
R100  …/specs/panel/spec.md → …/specs/panel/spec.md
M  openspec/specs/panel/spec.md
R100=5
M=1
```

完整未缩写路径在私有根 `committed-name-status.tsv`；隐藏元数据 `.openspec.yaml` 也在五份 R100 内。`archived_checked=8 archived_all=8 active_change_dirs=0`。归档提交前后 `git diff --cached --check` 与 `git diff HEAD^ HEAD --check` 均无输出、rc=0。

### 归档后普通校验与引用

```text
$ openspec validate --all
…
Totals: 20 passed, 0 failed (20 items)
validate_rc=0
validate_warning_markers=224

$ bash skills/teamsmith/tests/spec-refs.sh --check
spec-refs: judged 117 reference(s) (48 distinct) in 14891 effective line(s); retired 0; undeclared 0; id families used [D,E,F,M,P,V] named [D,E,F,M,P,V]
spec_refs_rc=0
```

普通 validate 完整输出为私有根 `formal-validate.log`；省略号只省略同类 warning 和成功行，不省略失败。没有运行 strict。

### 账本隐私检查

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: names：名单已配置（…/.pi/team/forbidden-names.txt，命中即红）
ledger-ban: root=<worktree> scope=published files=3304 hits=0 names=ok user=resolved
ledger_report_rc=0
```

- Verdict: pass（归档同步及以上静态检查范围）。
- Notes: 只声明归档同步与上述静态检查；未运行项已在 Final assessment 列明。
- Ledger ban: 在本人 worktree、本人分支最终报告树上运行，实际结果见上；完整原始输出保存在私有根 `ledger-ban-report.log`。

## Flip evidence

N/A — 本单是已验收文字变更的归档同步，不是缺陷修复。P527/V217、P529/V218 的候选、合并及各轮 FAIL/PASS 保持原记录，本单没有重跑或复制成新证据。

## Decisions and deviations

- 原生工具只在第二条目标要求末尾增加一个分隔空行；逐块审计确认其等于已审 delta 加 `\n`，无正文差异，未另开返修或手改原生结果。
- 没有改产品、测试、配置、看板、真实运行状态、当前 Pulse 或发布对象；没有清理私有试做根。

## Suggested next steps

- PM 复验本分支的归档对象、目标范围、字节审计和静态回执后按 local 模式合并；不推送、不发布。临时证据根留给 PM 收存，本席位不提前清理。
