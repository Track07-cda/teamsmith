# A31 · 定稿关键答复逐条保存说明

agent: verify   status: DONE   time: 2026-12-17T18:15:40Z
branch: `task/A31-archive-retain-complete-key-replies`   PR/MR: -

**结论：已按 D307 将已审的 `key-replies` 一条、`verification` 两条 MODIFIED 原文同步到正式规格，六份变更工件移入 `openspec/changes/archive/2026-12-17-retain-complete-key-replies/`。** 2.2 只依据指定的反证、候选验收与合入版复核记录补勾并附指针，其他勾选、工作范围和原故障场景标题未改。私有试做与正式归档的整个 `openspec/` 树逐字节相同，未改产品、配置、其他变更或中央记录。

小步提交：`ed7a69a2` 只补 2.2 完成依据；`4f1da37b` 只含六份原工件移档和两份正式规格同步。本报告另提交。未推送、未合并。**发布前一次性真实模型 PM 验证仍未执行，本任务没有把它标成已做。**

## Deliverables

| Path | What |
|---|---|
| `openspec/changes/archive/2026-12-17-retain-complete-key-replies/tasks.md` | 2.2 据 `8b8aa32c`、`78d50b5a`、`3bad54d5` 补勾并附简短指针；1.1–2.1 和后续实测边界不变 |
| `openspec/changes/archive/2026-12-17-retain-complete-key-replies/` | `.openspec.yaml`、proposal、design、tasks 和两份 delta 共六份文件；归档暂存核对均为 R100 |
| `openspec/specs/key-replies/spec.md` | 仅同步一条 MODIFIED；要求数 13→13，其余 12 条正文和相对顺序不变 |
| `openspec/specs/verification/spec.md` | 仅同步两条 MODIFIED；要求数 51→51，其余 49 条正文和相对顺序不变 |
| `docs/team/reports/A31-verify.md` | 判定、真实命令、原件指针、逐块比较和未测边界 |

## 前序核对与采用证据

- 本人不是实施者：P565 报告署名 `dev3`，P564 方案署名 `dev2`；本人执行 V243 独立验证，现按 D307 以非实施者身份归档。实际合入提交为 `32675f9e`，候选验收为 `78d50b5a`，原验证者合入版复核为 `3bad54d5`。
- `docs/team/reviews/retain-complete-key-replies-proposal.md` 为 ACCEPTED；`docs/team/reviews/V243.md` 页首判 PASS，接受候选指定检查、三组受控真实 Pi 观察和合入版复核。早期 C1、C2、W1–W3 已在候选验收前修订并复验，最终无未解决 CRITICAL。
- D307 明确保留首次失败、单项补验和受控输入边界，并由 PM 按 D241 对这次小范围、可撤回的文档收尾作限定确认；本任务不新增产品决定。
- 补勾前 `team change status` 显示 P564、P565、V242、V243 均 done；阻塞只有 A31 自身和 2.2 空框。补勾后 OpenSpec 读取为 6/6，阻塞只剩 A31 自身。只读命令以单次 `TEAM_SPEC_DIR="$PWD/openspec"` 指定本分支规格根，未改配置。
- `6c67b247` 以来的路径核对中，proposal、design、两份 delta、`.openspec.yaml` 和两份正式规格均无差异；整个 change 只显示 tasks.md 原有的 1.1–2.1 实施勾选。2.2 是本任务随后单独补勾的唯一新增清单变化。

## OpenSpec assessment

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | PASS（归档范围） | 清单 6/6；原生输出 `+ 0, ~ 3, - 0, → 0`；六份现存工件全部入档 |
| Correctness | PASS（说明同步范围） | key-replies 一条、verification 两条 MODIFIED 与已审 delta 正文相同；12 加 49 个未点名要求块、Purpose 和原有顺序不变 |
| Coherence | PASS（归档范围） | 私有试做和正式结果 `diff -r` 无差异；整树只有预期移档和两份目标规格变化，其他变更与产品未改 |

## CRITICAL

None。

## WARNING

- V243 的证据是指定选组、定点补验、反证及三组隔离真实 Pi 受控输入，不是完整 smoke、全套测试或真实外部模型验证；首次配置检查和首次观察器启动失败均保留，不能记成一次完整全绿。本任务原样保留这些边界，不重跑也不扩大其结论。
- 合入版复核逐字比较变更和运行前提，复用仍适用的候选原件，没有在合入版重新实测。发布前另行授权的一次性本地真实模型 PM 验证仍未执行，在用 PM 未重启。
- 普通 `openspec validate --all` 保留既有长条文和 Purpose 警告；D226 只要求普通全量校验。本次未运行全仓 strict，不能据此声称 strict 通过。

## SUGGESTION

None。

## Final assessment

- Counts: CRITICAL 0 · WARNING 3 · SUGGESTION 0。
- Readiness: 三条说明同步、2.2 证据勾选和原生移档已完成；结论仅限 D307、V243 已接受记录及本报告的静态、字节和原生归档核对，交 PM 审阅与合并。
- Unverified applicable checks and reasons: 按任务书未跑全仓 strict、产品或选测、共享测试、smoke、`team review`、容器、安装、模型或发布；未执行真实团队修改、生产操作、推送或合并。候选与合入版行为证据引用 V243 原件，本任务不重跑；发布前真实模型 PM 验证仍需另行安排。

## Verification evidence

### 工具、前序和无漂移基准

实际使用固定 OpenSpec 1.16.0 与本机 Node；`$HOME` 仅缩写已安装工具位置：

```text
$ node --version
v24.22.1
$ OPENSPEC_TELEMETRY=0 node "$HOME/.bun/install/global/node_modules/@fission-ai/openspec/bin/openspec.js" --version
1.16.0

$ OPENSPEC_TELEMETRY=0 node "$HOME/.bun/install/global/node_modules/@fission-ai/openspec/bin/openspec.js" list --json
root.source=nearest；root.path=本人任务工作树
补勾前：completedTasks=5,totalTasks=6,status=in-progress
补勾后：completedTasks=6,totalTasks=6,status=complete
归档后：changes=[]

$ TEAM_SPEC_DIR="$PWD/openspec" bash skills/teamsmith/scripts/team change status retain-complete-key-replies
补勾前：P564/P565/V242/V243 done；blockers=A31 自身 + checklist 2.2；rc=1
补勾后：P564/P565/V242/V243 done；blockers=A31 自身；rc=1
归档后：ready，blockers=无；rc=0（PM 验收与合并仍是后续步骤）
```

`status --change retain-complete-key-replies --json` 返回 `schemaName=spec-driven`、`isPlanningComplete=true`、`isComplete=true`，proposal/specs/design/tasks 四份工件均 done，delta 为 `specs/key-replies/spec.md` 与 `specs/verification/spec.md`。`instructions archive` 与 `instructions specs` 均返回有效 JSON；没有额外 operation guidance 或 specs rules，未把工具说明复制进规格。

```text
$ git diff --exit-code 6c67b247..HEAD -- <五份未勾工件及两份正式规格>
[无输出]
TEXT_AND_FORMAL_SPEC_DIFF_RC=0

$ git diff --name-status 6c67b247..HEAD -- <整个 change 及两份正式规格>
M  openspec/changes/retain-complete-key-replies/tasks.md
```

### 私有试做与逐块审计

在 `/var/tmp` 用 `mktemp -d` 建本次私有根，复制 `openspec` 为 `project/openspec` 与 `before-openspec`，只在副本执行一次：

```text
$ OPENSPEC_TELEMETRY=0 node "$HOME/.bun/install/global/node_modules/@fission-ai/openspec/bin/openspec.js" archive -y retain-complete-key-replies
Task status: ✓ Complete
Specs to update:
  key-replies: update
  verification: update
Applying changes to openspec/specs/key-replies/spec.md:
  ~ 1 modified
Applying changes to openspec/specs/verification/spec.md:
  ~ 2 modified
Totals: + 0, ~ 3, - 0, → 0
Specs updated successfully.
Change 'retain-complete-key-replies' archived as '2026-12-17-retain-complete-key-replies'.
TRIAL_ARCHIVE_RC=0
```

逐文件和逐要求块解析结果：

```text
TREE_REMOVED=6 TREE_ADDED=6 TREE_MODIFIED=2 TREE_OTHER=0
ARCHIVED_ORIGINALS_BYTE_MATCH=6/6
CAPABILITY=key-replies
REQUIREMENT_COUNT=13->13
DELTA_COUNTS=added:0,modified:1,removed:0,renamed:0
MODIFIED_NAMES_MATCH=True (1)
PREFIX_BYTE_IDENTICAL=True
REQUIREMENT_ORDER_EXACT=True
UNMODIFIED_BLOCKS_BYTE_IDENTICAL=12/12 (block-separator LF ignored)
MODIFIED_BLOCKS_EQUAL_DELTA=1/1
SEPARATOR_ONLY_BLOCKS=none
CAPABILITY=verification
REQUIREMENT_COUNT=51->51
DELTA_COUNTS=added:0,modified:2,removed:0,renamed:0
MODIFIED_NAMES_MATCH=True (2)
PREFIX_BYTE_IDENTICAL=True
REQUIREMENT_ORDER_EXACT=True
UNMODIFIED_BLOCKS_BYTE_IDENTICAL=49/49 (block-separator LF ignored)
MODIFIED_BLOCKS_EQUAL_DELTA=2/2
SEPARATOR_ONLY_BLOCKS=none
ORIGINAL_FAULT_SCENARIO_TITLE_RETAINED=True
ACTIVE_TARGET_CHANGE_COUNT=0
ARCHIVED_FILE_COUNT=6
TRIAL_CONTENT_ASSERTION=PASS
TRIAL_AUDIT_RC=0
PRE_ARCHIVE_TREE_MATCH=1
```

三条替换分别为 `A marked source earns one automatic attempt only after final settlement`、`A gate that cannot judge says so` 和 `Marker reply evidence exercises product capture and real Pi boundaries`。没有新增、删除或改名要求，Purpose 与所有未涉及要求块不变，也没有额外文件；原故障标题 `The final assistant supersedes earlier marked success` 保留。

### 正式原生移档与提交形状

正式执行前，工作树 `openspec` 与试做前副本 `diff -qr` 无输出。随后在本人任务分支只执行一次相同 archive 命令，输出与试做相同，`FORMAL_ARCHIVE_RC=0`；正式与试做整树 `diff -r` 无输出，`FORMAL_TRIAL_TREE_MATCH=1`。

```text
APPROVED_ORIGINALS_BYTE_MATCH=5/5
CHECKLIST_BYTE_MATCH=ed7a69a2
ARCHIVED_FILE_COUNT=6 ACTIVE_TARGET_CHANGE_COUNT=0

$ git diff --cached --name-status -M100%
R100  .openspec.yaml → archive/.openspec.yaml
R100  design.md → archive/design.md
R100  proposal.md → archive/proposal.md
R100  specs/key-replies/spec.md → archive/specs/key-replies/spec.md
R100  specs/verification/spec.md → archive/specs/verification/spec.md
R100  tasks.md → archive/tasks.md
M     openspec/specs/key-replies/spec.md
M     openspec/specs/verification/spec.md
R100=6 M=2 OTHER=0

$ git diff --cached --check
[无输出]
```

正式结果为 `4f1da37b`；活动目录已消失，归档目录六份文件齐全。五份未改工件与 `6c67b247` 逐字相同，勾选后的 tasks.md 与 `ed7a69a2` 逐字相同。`git diff --name-status -M100% feb342509..HEAD` 的净差异中，五份未改工件显示 R100；tasks.md 因先前单独补勾而显示为原路径删除和归档路径新增。归档暂存时使用显式 `-M100%`，六份均为 R100；不把默认相似度识别混作逐字重命名证据。

### 最终规定检查

```text
$ OPENSPEC_TELEMETRY=0 node "$HOME/.bun/install/global/node_modules/@fission-ai/openspec/bin/openspec.js" validate --all
[保留既有长条文与 Purpose 警告]
Totals: 20 passed, 0 failed (20 items)
OPENSPEC_VALIDATE_ALL_RC=0

$ TMPDIR=/var/tmp bash skills/teamsmith/tests/spec-refs.sh --check
spec-refs: judged 115 reference(s) (48 distinct) in 15224 effective line(s); retired 0; undeclared 0; id families used [D,E,F,M,P,V] named [D,E,F,M,P,V]
SPEC_REFS_RC=0

$ TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=<worktree> scope=published files=3500 hits=0 names=ok user=resolved
LEDGER_BAN_RC=0

$ diff -r openspec <trial>/project/openspec
[无输出]
FINAL_FORMAL_TRIAL_TREE_MATCH=1

$ git diff --check
$ git diff --check feb342509..HEAD
[两条均无输出；报告入库前另对暂存报告执行 git diff --cached --check]
GIT_DIFF_CHECKS_RC=0
```

- Verdict: PASS（仅限上述说明归档与静态检查范围）。
- Notes: 普通 validate 的既有警告已在上文披露；未运行 strict、产品测试、选测、完整套件、`team review`、容器、共享锁、安装、模型或发布。试做与正式移档各一次；完整输出随本次私有根一并删除，只删除该根。
- Ledger ban: 修订后最终实际结果见上；检查在本人任务分支工作树执行，包含本报告。

## Flip evidence

N/A：本任务是已验收说明的归档，不是缺陷修复；未做产品变异或行为翻转。2.2 的既有反证与还原证据只按 D307 引用，不在本任务重跑。

## Decisions and deviations

- 采用 D307 的 PM 限定确认，没有新增产品决定。
- 为让只读的 `team change status` 看到本分支而非主检出的清单，单次以 `TEAM_SPEC_DIR="$PWD/openspec"` 指定规格根；未写配置或改变工具。
- 首次私有审计封装把一个 `## MODIFIED Requirements` 标题误当成一条要求，导致 verification 的期望计数写成 1 而非 2，封装因此 rc=1；实际名称、正文、顺序和原件比较均已通过。只修正审计封装为计算 delta 要求块，并在同一试做结果上重跑比较，未重跑 archive、未改任何工件。正式归档前已取得 `TRIAL_CONTENT_ASSERTION=PASS`。
- 原生工具没有调整块末分隔符；没有手工同步正文、额外写入或第二次正式归档。
- 发布前真实模型 PM 验证保持未做，未改变 Workflow follow-up 的范围或状态。

## Suggested next steps

- PM 按本报告与实际提交验收 A31；通过后按项目分支规则合入。发布前一次性真实模型 PM 验证另按既有授权与边界安排；本任务无产品重启、安装或发布事项。
