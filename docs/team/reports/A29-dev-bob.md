# A29 · 定稿普通安装与维护测试分离说明

agent: dev-bob   status: DONE   time: 2026-12-17T12:04:58Z
branch: `task/A29-archive-separate-maintenance-tests`   PR/MR: -

**结论：已按 D302 将 P544、P552、P554 已审的十项条文同步到 `init-skill` 与 `verification`，六份变更工件移入 `openspec/changes/archive/2026-12-17-separate-maintenance-tests/`。** 1.1–3.4 八项只依据 V235 已接受的合入版证据补勾并附指针。私有试做与正式归档的整个 `openspec/` 树逐字节相同，未改产品、其它变更或中央记录。

小步提交：`fc133f7f` 只补八项完成依据；`ac61fdd5` 只含六份原工件移档和两份正式规格同步。本报告另提交。未推送、未合并。

## Deliverables

| Path | What |
|---|---|
| `openspec/changes/archive/2026-12-17-separate-maintenance-tests/tasks.md` | 八项均按 V235 合入版证据表补勾并附提交指针；保留分批实测、原 §40 失败和 strict 未通过事实 |
| `openspec/changes/archive/2026-12-17-separate-maintenance-tests/` | `.openspec.yaml`、proposal、design、tasks 和两份 delta 共六份文件；归档提交中全部 R100 |
| `openspec/specs/init-skill/spec.md` | 仅同步 1 条 ADDED、1 条 MODIFIED；要求数 20→21，其余 19 条正文和相对顺序不变 |
| `openspec/specs/verification/spec.md` | 仅同步 3 条 ADDED、5 条 MODIFIED；要求数 48→51，其余 43 条正文和相对顺序不变 |
| `docs/team/reports/A29-dev-bob.md` | 判定、真实命令、原件指针、逐块比较和未测边界 |

## 前序核对与采用证据

- 本人不是实施者：P551 报告署名 `dev2`，P553/P555 报告署名 `dev3`，P544/P552/P554 的规划与勘误由 `dev` 实施。本人完成的 V234 是独立静态审阅，不是实现。合入提交 `2ee57ce6` 为 PM 集成；原验证者 `b175ac20` 为 `Agent: verify`。
- `docs/team/reviews/V235.md` 页首判 PASS，接受 `b175ac20` 合入版复核及 `2ee57ce6` 原件；D302 再次接受并限定本次只做十项条文同步和八项清单。`docs/team/reviews/separate-maintenance-tests-proposal.md` 为 ACCEPTED；P552/P554 的对应审阅分别接受 `df747b7e`、`ffd12290`。
- 归档前 `team change status` 显示 P544、P551、P552、P553、P554、P555、V226、V232、V233、V234、V235 共 11 项均 done；阻塞只有 A29 自身和八项空框。补勾后 OpenSpec 读取为 8/8，阻塞只剩 A29 自身。普通命令需要本分支的规格根，故只读设置单次 `TEAM_SPEC_DIR="$PWD/openspec"`，未改配置。
- 补勾前 `git diff --exit-code ffd12290..HEAD -- openspec/changes/separate-maintenance-tests openspec/specs/init-skill/spec.md openspec/specs/verification/spec.md` 无输出，批准条文和正式规格均未漂移。
- 八项完成依据均来自 `docs/team/reports/V235-verify.md` 开头的合入版证据表：1.1 V234/`6da739d6`；1.2 `a069136c`/`65a9ab49`/`3c79eb78`；1.3 `caa0315c`/`6da739d6`；2.1 `ab57a114`/`dea85509`；3.1 `b90cd7d4`/`dea85509`；3.2 `65a9ab49`，旧错误 `f20e589c` 不作通过证据；3.3 `ab57a114`；3.4 `96b34031` 原 38/4/0 加 `a069136c`/`3c79eb78` 定点补验，未整段重跑。本任务没有把这些引用扩大为新的行为实测。

## OpenSpec assessment

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | PASS（归档范围） | 清单 8/8；原生输出 `+ 4, ~ 6, - 0, → 0`；六份现存工件全部入档 |
| Correctness | PASS（说明同步范围） | init-skill 一增一改、verification 三增五改均与已审 delta 正文相同；62 个未点名要求块、Purpose 和原有顺序不变 |
| Coherence | PASS（归档范围） | 私有试做和正式结果 `diff -r` 无差异；整树只有预期移档和两份目标规格变化，其它变更与产品未改 |

## CRITICAL

None。

## WARNING

- V235 的实测边界原样保留：1.1–3.4 采用分批证据和相同前提下的合入版同一性复核，不是全套重跑。原 §40 为 38/4/0；后续只补对应失败和缺项。旧自定义配置组的意外输出及未及时停止仍由 `f20e589c` 记录，不作为通过证据。
- 候选验收的全仓 strict 为 4/21、225 条既有警告，未通过；D302 明确保留该事实。此次按 D226 只跑普通 `openspec validate --all`，归档后为 20/20、同样有 225 条警告；较少的单项是已归档的 change，不能据此声称 strict 通过。
- 合入版只复核 26 项改动及实包 120/120 内容和模式一致，未重新打包、安装、清理或测量性能。本归档沿用该范围，不新增产品、安装或发布结论。

## SUGGESTION

None。

## Final assessment

- Counts: CRITICAL 0 · WARNING 3 · SUGGESTION 0。
- Readiness: 十项说明同步、八项证据勾选和原生移档已完成；结论仅限 D302、V235 已接受记录及本报告的静态、字节和原生归档核对，交 PM 审阅与合并。
- Unverified applicable checks and reasons: 按任务书未跑全仓 strict、产品或共享测试、smoke、`team review`、容器、安装、模型或发布；未执行真实项目迁移、配置写入、升级、推送或合并。候选与合入版行为证据引用 V235 原件，本任务不重跑也不扩大其结论。

## Verification evidence

### 工具、前序和无漂移基准

实际使用固定 OpenSpec 1.16.0 与本机 Node；下列命令中的 `$HOME` 仅缩写本次实际使用的已安装工具位置：

```text
$ node --version
v24.22.1
$ OPENSPEC_TELEMETRY=0 node "$HOME/.bun/install/global/node_modules/@fission-ai/openspec/bin/openspec.js" --version
1.16.0

$ TEAM_SPEC_DIR="$PWD/openspec" bash skills/teamsmith/scripts/team change status separate-maintenance-tests
change separate-maintenance-tests · not ready
  A29 archive dev-bob wip
  P544/P551/P552/P553/P554/P555/V226/V232/V233/V234/V235 done
  blockers: A29 自身；checklist · 8 项未勾
CHANGE_STATUS_RC=1

$ git diff --exit-code ffd12290..HEAD -- \
    openspec/changes/separate-maintenance-tests \
    openspec/specs/init-skill/spec.md openspec/specs/verification/spec.md
[无输出]
APPROVED_BASELINE_DIFF_RC=0
```

OpenSpec `list --json` 的项目根为本人工作树，四份工件均 done；补勾前所选 change 为 `completedTasks=0,totalTasks=8`，补勾后为 `8/8,status=complete`。`instructions archive` 与 `instructions specs` 均返回有效 JSON，无额外 operation guidance 或 specs rules。补勾后再次 `team change status` 只剩 A29 自身，rc=1 符合归档任务在飞的预期。

### 私有试做与逐块审计

在 `/var/tmp` 用 `mktemp -d` 建本次私有根，复制 `openspec` 为 `project/openspec` 与 `before-openspec`，只在副本执行一次：

```text
$ OPENSPEC_TELEMETRY=0 node "$HOME/.bun/install/global/node_modules/@fission-ai/openspec/bin/openspec.js" archive -y separate-maintenance-tests
Task status: ✓ Complete
Specs to update:
  init-skill: update
  verification: update
Applying changes to openspec/specs/init-skill/spec.md:
  + 1 added
  ~ 1 modified
Applying changes to openspec/specs/verification/spec.md:
  + 3 added
  ~ 5 modified
Totals: + 4, ~ 6, - 0, → 0
Specs updated successfully.
Change 'separate-maintenance-tests' archived as '2026-12-17-separate-maintenance-tests'.
TRIAL_ARCHIVE_RC=0

$ diff -qr before-openspec/changes/separate-maintenance-tests \
    project/openspec/changes/archive/2026-12-17-separate-maintenance-tests
[无输出]
ARCHIVED_ORIGINALS_DIFF_RC=0

$ diff -qr before-openspec project/openspec
Only in project/openspec/changes/archive: 2026-12-17-separate-maintenance-tests
Only in before-openspec/changes: separate-maintenance-tests
Files before-openspec/specs/init-skill/spec.md and project/openspec/specs/init-skill/spec.md differ
Files before-openspec/specs/verification/spec.md and project/openspec/specs/verification/spec.md differ
TREE_DIFF_RC=1（上述四项预期差异）
```

逐要求块解析结果：

```text
ARCHIVED_ORIGINALS_BYTE_MATCH=6/6
CAPABILITY=init-skill
REQUIREMENT_COUNT=20->21
DELTA_COUNTS=added:1,modified:1,removed:0,renamed:0
PREFIX_BYTE_IDENTICAL=True
REQUIREMENT_ORDER_EXACT=True
UNMODIFIED_BLOCKS_BYTE_IDENTICAL=19/19
MODIFIED_BLOCKS_EQUAL_DELTA=1/1
ADDED_BLOCKS_EQUAL_DELTA=1/1

CAPABILITY=verification
REQUIREMENT_COUNT=48->51
DELTA_COUNTS=added:3,modified:5,removed:0,renamed:0
PREFIX_BYTE_IDENTICAL=True
REQUIREMENT_ORDER_EXACT=True
UNMODIFIED_BLOCKS_BYTE_IDENTICAL=43/43
MODIFIED_BLOCKS_EQUAL_DELTA=5/5
ADDED_BLOCKS_EQUAL_DELTA=3/3
TRIAL_CONTENT_ASSERTION=PASS
```

格式差异仅为块末换行：两份原末项及两份修改块后各由 1 个 LF 变 2 个 LF；两个新增末块相对 delta 各由 2 个 LF 变 1 个 LF。逐块断言已排除这些分隔符后确认正文与场景不变，没有其它空白或内容差异。

### 正式原生移档与提交形状

正式执行前 `diff -r openspec <trial>/before-openspec` 无输出。随后在本人任务分支只执行一次相同 archive 命令，输出与试做相同，`FORMAL_ARCHIVE_RC=0`；正式与试做整树 `diff -r` 无输出，`FORMAL_TRIAL_TREE_MATCH=1`。

```text
$ for rel in .openspec.yaml proposal.md design.md specs/init-skill/spec.md specs/verification/spec.md; do
    cmp <(git show "ffd12290:openspec/changes/separate-maintenance-tests/$rel") \
      "openspec/changes/archive/2026-12-17-separate-maintenance-tests/$rel"
  done
APPROVED_ORIGINALS_BYTE_MATCH=5/5
$ cmp <(git show 'fc133f7f:openspec/changes/separate-maintenance-tests/tasks.md') \
    openspec/changes/archive/2026-12-17-separate-maintenance-tests/tasks.md
CHECKLIST_BYTE_MATCH=fc133f7f
ARCHIVED_FILE_COUNT=6

$ git diff --cached --name-status -M100%
R100  .openspec.yaml → archive/.openspec.yaml
R100  design.md → archive/design.md
R100  proposal.md → archive/proposal.md
R100  specs/init-skill/spec.md → archive/specs/init-skill/spec.md
R100  specs/verification/spec.md → archive/specs/verification/spec.md
R100  tasks.md → archive/tasks.md
M     openspec/specs/init-skill/spec.md
M     openspec/specs/verification/spec.md
R100=6 M=2 OTHER=0
$ git diff --cached --check
[无输出]
```

正式结果为 `ac61fdd5`；活动目录已消失，归档目录六份文件齐全。相对任务起点的最终净差异中，五份未改工件仍识别为 R100；tasks.md 因先前单独补勾而显示为原路径删除和归档路径新增，归档提交本身已证明它是 R100。

### 最终规定检查

```text
$ OPENSPEC_TELEMETRY=0 node "$HOME/.bun/install/global/node_modules/@fission-ai/openspec/bin/openspec.js" validate --all
[保留 D226 所述既有长条文与 seat-visibility Purpose 警告]
Totals: 20 passed, 0 failed (20 items)
OPENSPEC_VALIDATE_ALL_RC=0
VALIDATE_WARNING_COUNT=225
FORMAL_SPEC_COUNT=20
ACTIVE_TARGET_CHANGE_COUNT=0
ARCHIVED_TARGET_CHANGE_COUNT=1

$ TMPDIR=/var/tmp bash skills/teamsmith/tests/spec-refs.sh --check
spec-refs: judged 115 reference(s) (48 distinct) in 15152 effective line(s); retired 0; undeclared 0; id families used [D,E,F,M,P,V] named [D,E,F,M,P,V]
SPEC_REFS_RC=0

$ TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=<worktree> scope=published files=3438 hits=0 names=ok user=resolved
LEDGER_BAN_RC=0

$ diff -r openspec <trial>/project/openspec
[无输出]
FINAL_FORMAL_TRIAL_TREE_MATCH=1

$ git diff --check
$ git diff --check 96c88a13..HEAD
[两条均无输出]
GIT_DIFF_CHECKS_RC=0
```

- Verdict: PASS（仅限上述说明归档与静态检查范围）。
- Notes: 普通 validate 的 225 条警告已在上文披露；未运行 strict、产品测试、完整套件、`team review`、容器、共享锁、安装或发布。试做与正式移档各一次；完整输出随本次私有根一并删除，只删除该根。
- Ledger ban: 最终实际结果见上；检查在本人任务分支工作树执行，包含本报告。

## Flip evidence

N/A：本任务是已验收说明的归档，不是缺陷修复；未做产品变异或行为翻转。

## Decisions and deviations

- 采用 D302 的 PM 限定确认，没有新增产品决定。
- 为让只读的 `team change status` 看到本分支而非主检出的清单，单次以 `TEAM_SPEC_DIR="$PWD/openspec"` 指定规格根；未写配置或改变工具。
- 原生工具只调整上述块末分隔 LF；没有手工同步正文、额外写入或第二次正式归档。
- 提交前的自定义统计封装曾误用空计数、`name-only` 行数和未跟踪文件的 `git diff` 结果，均在 commit 前停止。最终改按 `name-status` 与 `git status` 核对实际范围：6×R100、2×M、0 其它，报告为唯一剩余新增文件；未重跑 archive，未改变任何归档字节。

## Suggested next steps

- PM 按本报告与实际提交验收 A29；通过后按项目分支规则合入。无产品重启、安装或发布事项。
