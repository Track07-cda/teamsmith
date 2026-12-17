# A27 · 定稿开发分支合并授权说明

agent: dev-bob   status: DONE   time: 2026-12-17T03:54:24Z
branch: `task/A27-archive-development-merge-authorization`   PR/MR: -

**结论：两条已审 ADDED 要求已分别同步到 `init-skill` 与 `verification`，六份变更工件已按原字节移入 `openspec/changes/archive/2026-12-17-authorize-development-merges/`。** 2.3、3.1、3.2 仅依据已接受的 V231 证据补勾；本任务没有修改产品、其它变更或中央记录，也没有重跑行为验收。

小步提交：`05efc678` 只补三项证据指针；`38f24639` 只含六份 R100 移档和两份正式规格新增。报告另提交。未推送、未合并。

## Deliverables

| Path | What |
|---|---|
| `openspec/changes/authorize-development-merges/tasks.md` → `openspec/changes/archive/2026-12-17-authorize-development-merges/tasks.md` | 按已接受证据勾选 2.3、3.1、3.2，保留首轮取证错误、局部样本、两项命令限制及 P546 尚未合入的边界；归档清单 7/7 |
| `openspec/changes/archive/2026-12-17-authorize-development-merges/` | 原生一次移档；`.openspec.yaml`、`proposal.md`、`design.md`、`tasks.md`、两份 delta 共六份文件均为 R100 |
| `openspec/specs/init-skill/spec.md` | 仅新增 `Implementation approval covers qualified local development merges`；既有 17 条要求内容和顺序不变 |
| `openspec/specs/verification/spec.md` | 仅新增 `Review guidance separates evidence from merge authority and completion`；既有 47 条要求内容和顺序不变，前序 A26 条款保留 |
| `docs/team/reports/A27-dev-bob.md` | 本报告、真实命令、范围、证据和异常 |

## 前序核对与采用证据

- 本人不是实施者：P550 由 dev3 实施；本人承担 V230/V231 独立审阅。D241 允许 PM 按验证流程决定归档，D299 明确本次只定稿 `2ec5a789` 已审的两条新增要求，并接受 V231 `1a47f0fd` 对实际合入版 `1ed65a60` 的评估。
- 归档前 `team change status authorize-development-merges` 返回 1：P549、P550、V230、V231 均为 done；阻塞仅为 A27 自己的 wip/报告/归档目录及清单 2.3、3.1、3.2。A27 之外没有未完成任务。
- `2ec5a789` 至归档前的受保护比较覆盖 proposal、design、两份 delta 和两份正式规格，`git diff --exit-code` 为 0。变更目录既有差异只有 P550 对 tasks.md 的 1.1–2.2 勾选。
- 2.3 采用 V231 首轮独立小样本实际留取的 FAIL/PASS 两份清单及 PM 核收；首次后续五项因取证方法错误未到达，原 FAIL 保留，未为重取清单跑整组。
- 3.1 采用固定候选 `74afbd4d` 的七场景核对与 4+5 独立小样本。T4 整份替换会覆盖目标独有内容、T5 纯删除示例缺少首个 Git 子命令，两项既有命令生成限制未修，示例未执行。
- 3.2 采用原验证者对 `1ed65a60` 的合入版实测：13/13 文件一致，未重跑九项；PM 已在 `docs/team/reviews/V231.md` 页首接受。P546 尚未合入，后合者仍须按 design §4 核重叠指引。

## OpenSpec assessment

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | PASS（归档范围） | 清单 7/7；原生输出 `+ 2, ~ 0, - 0, → 0`；六份现存工件全部入档 |
| Correctness | PASS（说明同步范围） | 两份新要求与 `2ec5a789` 的 ADDED 块逐字节相同；两份正式规格各只增加指定一条，既有要求顺序和内容不变 |
| Coherence | PASS（归档范围） | 私有试做与正式结果 `diff -r` 无差异；整树比较只有预期移档和两份目标规格变化，A26 与其它变更未改 |

## CRITICAL

None。

## WARNING

- V231 的验收边界原样保留：首轮取证方法错误、4+5 局部样本、T4/T5 两项命令生成限制均未改判或修复；P546 尚未合入，不声称两项角色指引已经联合落地。
- 普通 `openspec validate --all` 仍打印长条文与 `seat-visibility` Purpose 占位警告。D226 指定普通校验，本任务未跑全仓 strict，也未为消除旧警告改写条文。

## SUGGESTION

None。

## Final assessment

- Counts: CRITICAL 0 · WARNING 2 · SUGGESTION 0。
- Readiness: 两条说明同步、证据勾选和原生移档已完成；结论仅限 D299、V231 已接受记录及本报告的静态/字节核对，交 PM 审阅与合并。
- Unverified applicable checks and reasons: 按任务书未跑全仓 strict、产品测试、smoke、`team review`、容器、共享锁、安装或发布；未执行提示中的 Git 示例、真实合并、推送或升级。候选与合入版行为证据引用 V231 原件，本任务没有重跑或扩大其结论。

## Verification evidence

### 工具、前序和无漂移基准

实际使用固定 OpenSpec 1.16.0 与本机 Node：

```text
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" --version
1.16.0
$ /usr/local/bin/node --version
v24.22.1

$ bash skills/teamsmith/scripts/team change status authorize-development-merges
change authorize-development-merges · not ready
  P549 propose done；P550 apply done；V230 verify done；V231 verify done
  blockers: A27 自身 wip/报告/归档目录；checklist 2.3、3.1、3.2 未勾
CHANGE_STATUS_RC=1

$ git diff --stat 2ec5a789 HEAD -- openspec/changes/authorize-development-merges
 openspec/changes/authorize-development-merges/tasks.md | 8 ++++----
 1 file changed, 4 insertions(+), 4 deletions(-)
$ git diff --exit-code 2ec5a789 HEAD -- \
    openspec/changes/authorize-development-merges/{proposal.md,design.md,specs/init-skill/spec.md,specs/verification/spec.md} \
    openspec/specs/{init-skill,verification}/spec.md
[无输出]
BASELINE_BYTE_DIFF_RC=0
```

补勾后 OpenSpec 读取 `authorize-development-merges` 为 `completedTasks=7, totalTasks=7, status=complete`。该步只改 tasks.md 并单独提交 `05efc678`。

### 私有试做与逐块审计

私有根 `/var/tmp/a27-archive.xHF5dI`，先复制 `openspec` 为 `project/openspec` 与 `before-openspec`，只在副本执行：

```text
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" archive -y authorize-development-merges
Task status: ✓ Complete
Specs to update:
  init-skill: update
  verification: update
Applying changes to openspec/specs/init-skill/spec.md:
  + 1 added
Applying changes to openspec/specs/verification/spec.md:
  + 1 added
Totals: + 2, ~ 0, - 0, → 0
Specs updated successfully.
Change 'authorize-development-merges' archived as '2026-12-17-authorize-development-merges'.
TRIAL_ARCHIVE_RC=0
```

原件、整树与要求块比较：

```text
$ diff -qr before-openspec/changes/authorize-development-merges \
    project/openspec/changes/archive/2026-12-17-authorize-development-merges
[无输出]
ARCHIVED_ORIGINALS_DIFF_RC=0

$ diff -qr before-openspec project/openspec
Only in project/openspec/changes/archive: 2026-12-17-authorize-development-merges
Only in before-openspec/changes: authorize-development-merges
Files before-openspec/specs/init-skill/spec.md and project/openspec/specs/init-skill/spec.md differ
Files before-openspec/specs/verification/spec.md and project/openspec/specs/verification/spec.md differ
TREE_DIFF_RC=1（上述四项预期差异）

CAPABILITY=init-skill
PREFIX_BYTE_IDENTICAL=True
REQUIREMENT_COUNT=17->18
EXISTING_REQUIREMENT_ORDER_IDENTICAL=true
ALL_EARLIER_REQUIREMENT_BLOCKS_BYTE_IDENTICAL=True
PREVIOUS_LAST_BLOCK_ONLY_EXTRA_LF=True
DELTA_BYTE_MATCH exact=True

CAPABILITY=verification
PREFIX_BYTE_IDENTICAL=True
REQUIREMENT_COUNT=47->48
EXISTING_REQUIREMENT_ORDER_IDENTICAL=true
ALL_EARLIER_REQUIREMENT_BLOCKS_BYTE_IDENTICAL=True
PREVIOUS_LAST_BLOCK_ONLY_EXTRA_LF=True
DELTA_BYTE_MATCH exact=True
TRIAL_CONTENT_ASSERTION=PASS
AUDIT_RC=0
```

格式差异仅是原生工具在每份规格的原末项与新增末项之间增加一个空行，即原末项块多一个末尾 LF；新增正文与 delta 完全相同，没有其它格式或内容差异。

### 正式原生移档与提交形状

正式执行前 `diff -r openspec /var/tmp/a27-archive.xHF5dI/before-openspec` 无输出。随后在同一任务分支只执行一次相同 archive 命令，输出与试做相同，`FORMAL_ARCHIVE_RC=0`。

```text
$ diff -r openspec /var/tmp/a27-archive.xHF5dI/project/openspec
[无输出]
FORMAL_TRIAL_TREE_MATCH=1
$ git diff --cached --name-status -M100%
R100  …/.openspec.yaml → …/.openspec.yaml
R100  …/design.md → …/design.md
R100  …/proposal.md → …/proposal.md
R100  …/specs/init-skill/spec.md → …/specs/init-skill/spec.md
R100  …/specs/verification/spec.md → …/specs/verification/spec.md
R100  …/tasks.md → …/tasks.md
M     openspec/specs/init-skill/spec.md
M     openspec/specs/verification/spec.md
R100=6 M=2 OTHER=0
$ git diff --cached --check
[无输出]
```

正式结果为 `38f24639`；活动目录已消失，归档目录六份文件齐全，`ARCHIVED_CHECKED=7`、`ARCHIVED_ALL=7`。

### 最终规定检查

归档 delta、提案、设计和正式规格前基准均与 `2ec5a789` 直接 `cmp` 通过；最终 `openspec` 与私有试做树再次 `diff -r` 无差异：

```text
ARCHIVED_DELTA_EQUALS_2EC5A789 init-skill=1
ARCHIVED_DELTA_EQUALS_2EC5A789 verification=1
PRE_ARCHIVE_FORMAL_EQUALS_2EC5A789 init-skill=1
PRE_ARCHIVE_FORMAL_EQUALS_2EC5A789 verification=1
ARCHIVED_ORIGINAL_EQUALS_2EC5A789 proposal.md=1
ARCHIVED_ORIGINAL_EQUALS_2EC5A789 design.md=1
ARCHIVED_ORIGINAL_EQUALS_2EC5A789 .openspec.yaml=1
FINAL_FORMAL_TRIAL_TREE_MATCH=1
ARCHIVED_CHECKED=7 ARCHIVED_ALL=7
ARCHIVED_FILE_COUNT=6

$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all
✓ spec/writing-discipline
Totals: 22 passed, 0 failed (22 items)
OPENSPEC_VALIDATE_ALL_RC=0

$ TMPDIR=/var/tmp bash skills/teamsmith/tests/spec-refs.sh --check
retired openspec/specs/verification/spec.md:957 docs/team/reviews/<ID>.md by separate-maintenance-tests
retired openspec/specs/verification/spec.md:986 docs/team/reviews/T1.1.md by separate-maintenance-tests
spec-refs: judged 116 reference(s) (48 distinct) in 15175 effective line(s); retired 2; undeclared 0; id families used [D,E,F,M,P,V] named [D,E,F,M,P,V]
SPEC_REFS_RC=0

$ TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=/home/<user>/Documents/syncthing/Work/Projects/pm-skills/.worktrees/dev-bob scope=published files=3402 hits=0 names=ok user=resolved
LEDGER_BAN_RC=0

$ git diff --check
$ git diff --cached --check
$ git diff --check e4fc7ac2..HEAD
[三条均无输出]
GIT_DIFF_CHECKS_RC=0
```

- Verdict: PASS（仅限上述说明归档与静态检查范围）。
- Notes: 普通 validate 的警告已在上文披露；完整日志在私有根 `archive.log`、`audit.log`、`formal-archive.log`、`final-validate.log`、`final-spec-refs.log`、`final-ledger-ban.log`。未运行 strict、产品测试、完整套件、`team review`、容器、共享锁、安装或发布。
- Ledger ban: 实际结果见上，rc=0；读取的是本人任务分支工作树，包含本报告。

## Flip evidence

N/A：本任务是已验收说明的归档，不是缺陷修复；未做产品变异或行为翻转。

## Decisions and deviations

- 采用 D299 的 PM 限定确认，没有新增产品决定。
- 仅两份规格原末项各多一个原生分隔 LF；没有其它内容偏差、额外写入或手工同步。
- 私有试做与正式移档各一次；没有跳过参数、强行归档、第二次正式归档或清理其它工作位置。私有根保留供 PM 核对。

## Suggested next steps

- PM 按本报告与实际提交验收 A27；通过后按项目分支规则合入。无产品重启、安装或发布事项。
