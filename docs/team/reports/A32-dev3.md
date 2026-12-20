# A32 · 定稿全局安装和升级说明

agent: dev3   status: DONE   time: 2026-12-20T19:09:43Z
branch: `task/A32-archive-install-global-skills`   PR/MR: -

**结论：已按 D312 将 `install-global-skills` 定稿到 `openspec/changes/archive/2026-12-20-install-global-skills/`。** 2.3、3.1 只依据指定的六项已验记录补勾并附指针，清单 8/8；正式 `init-skill` 仅同步已审的四条 ADDED、一条 MODIFIED 原文，要求数 21→25，其余 20 条内容与相对顺序不变。五份原工件均逐字保留。私有预演与正式归档的整个 `openspec/` 树逐字节相同，未改产品、当前安装、项目配置、中央记录或发布状态。

小步提交：`b6bbefc7` 只补两项完成依据；`e958c61c` 只含五份原工件移档和一份正式规格同步。本报告另提交；19:13 核对后的时间说明纠正也只改本报告。未推送、未合并。

## Deliverables

| Path | What |
|---|---|
| `openspec/changes/archive/2026-12-20-install-global-skills/tasks.md` | 2.3 依据 94d48cba、d63c713a、7d733702；3.1 依据 121f4564、47382ae5、1d169d65，其他任务文字和既有勾选不变 |
| `openspec/changes/archive/2026-12-20-install-global-skills/` | `.openspec.yaml`、proposal、design、tasks 和一份 init-skill delta 共五份；归档暂存核对均为 R100 |
| `openspec/specs/init-skill/spec.md` | 仅同步四条新增、一条修改；其余 20 条要求块及原 21 条的相对顺序不变 |
| `docs/team/reports/A32-dev3.md` | 判定、真实命令、逐块比较、检查输出和未测边界 |

## 前序核对与采用证据

- 本人不是实施者：P575 方案和 P577 实施均由 dev 执行；本人执行 V252、V254 独立审查，现按 D312 以非实施者身份归档。实际合入提交为 `8e4f09ff`，候选验收提交为 `47382ae5`，原验证者合入版复核为 `1d169d65`。
- `docs/team/reviews/install-global-skills-proposal.md` 为 ACCEPTED；`docs/team/reviews/V254.md` 最终判 PASS，指定检查 700 通过、0 失败、1 项缺 V222 历史包清单跳过。早期 NEEDS-CHANGES 和实测准备失败均保留，最终无未解决 CRITICAL。
- D312 由 PM 按 D241 对这次小范围、可撤回的文档收尾作限定确认，只批准两项证据勾选、五条说明同步和原工件移动。本任务未新增产品取舍。
- `team change status` 补勾前显示 P575、P577、V249、V252、V254 均 done，阻塞只有 A32 自身和 2.3、3.1；补勾后只剩 A32 自身；归档后 ready、无阻塞。只读命令以单次 `TEAM_SPEC_DIR="$PWD/openspec"` 指定本分支规格根，未改配置。
- `68ff56a4` 至 `8e4f09ff` 及当前分支的工件与正式规格比较，除 tasks.md 实施进度外无差异。`.openspec.yaml`、proposal、design、delta 和正式规格的基准 blob 均逐字相同；本任务正式同步前的正式规格 blob 为 `61203b21eaa7`。

## OpenSpec assessment

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | PASS（归档范围） | 清单 8/8；原生输出 `+ 4, ~ 1, - 0, → 0`；五份现存工件全部入档 |
| Correctness | PASS（说明同步范围） | 四条 ADDED、一条 MODIFIED 与已审 delta 相同；其余 20 条正文和原 21 条相对顺序不变 |
| Coherence | PASS（归档范围） | 私有预演和正式结果 `diff -r` 无差异；整树只有预期移档和一份目标规格变化，其他变更与产品未改 |

## CRITICAL

None。

## WARNING

- V254 的证据是指定选组、真实 Pi 1.10.0 隔离对照、候选验收和合入版静态复核，合计 700 通过、0 失败、1 项因缺 V222 历史包清单跳过；不是全量测试、联网安装、正式发布或真实用户会话验证。首次临时脚本失败、updatecheck 环境前置失败及修正记录均保留。本任务只引用这些已接受证据，没有重跑或扩大结论。
- 普通 `openspec validate --all` 保留既有长条文和 Purpose 警告，实际结果 21 passed、0 failed；D226 只要求普通全量校验。本次未运行全仓 strict，不能据此声称 strict 通过。

## SUGGESTION

None。

## Final assessment

- Counts: CRITICAL 0 · WARNING 2 · SUGGESTION 0。
- Readiness: 两项证据勾选、五条说明同步和原生移档已完成；结论仅限 D312、V254 已接受记录及本报告的静态、字节和原生归档核对，交 PM 审阅与合并。
- Unverified applicable checks and reasons: 按任务书未跑全仓 strict、产品或选测、共享测试、smoke、`team review`、安装、容器、模型或发布；未执行真实团队修改、生产操作、推送或合并。候选与合入版行为证据引用 V254 原件，本任务不重跑。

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
补勾前：completedTasks=6,totalTasks=8,status=in-progress
补勾后：completedTasks=8,totalTasks=8,status=complete
归档后：ACTIVE_TARGET_CHANGE_COUNT=0，另一个无关变更仍在活动区

$ TEAM_SPEC_DIR="$PWD/openspec" bash skills/teamsmith/scripts/team change status install-global-skills
补勾前：P575/P577/V249/V252/V254 done；blockers=A32 自身 + checklist 2.3、3.1；rc=1
补勾后：上述前序均 done；blockers=A32 自身；rc=1
归档后：ready，blockers=无；rc=0（PM 验收与合并仍是后续步骤）
```

`status --change install-global-skills --json` 返回 `schemaName=spec-driven`、`isPlanningComplete=true`、`isComplete=true`，proposal/specs/design/tasks 四份工件均 done，唯一 delta 为 `specs/init-skill/spec.md`。`instructions archive` 与 `instructions specs` 均返回有效 JSON；没有额外 operation guidance 或 specs rules，未把工具说明复制进规格。

```text
$ git diff --name-status 68ff56a4..8e4f09ff -- openspec/changes/install-global-skills openspec/specs/init-skill/spec.md
M  openspec/changes/install-global-skills/tasks.md
$ git diff --name-status 8e4f09ff..HEAD -- openspec/changes/install-global-skills openspec/specs/init-skill/spec.md
[无输出；在本任务两项勾选前执行]
```

五份未勾工件及正式规格的跨版本对象比较均相同：`.openspec.yaml=2460f1d82660`、proposal=`798849b347aa`、design=`6ac32803229f`、delta=`1781c2f21fe5`、正式规格=`61203b21eaa7`。

### 证据勾选与私有预演

`b6bbefc7` 的 diff 只有 2.3、3.1 两行：空框改为已勾，并追加上述简短提交指针。OpenSpec 随后读取为 8/8；`team change status` 不再有 checklist 阻塞。

在 `/var/tmp` 用 `mktemp -d` 建本人私有根，复制 `openspec` 为 `project/openspec` 与 `before-openspec`，只在副本执行一次：

```text
$ OPENSPEC_TELEMETRY=0 node "$HOME/.bun/install/global/node_modules/@fission-ai/openspec/bin/openspec.js" archive -y install-global-skills
Task status: ✓ Complete
Specs to update:
  init-skill: update
Applying changes to openspec/specs/init-skill/spec.md:
  + 4 added
  ~ 1 modified
Totals: + 4, ~ 1, - 0, → 0
Specs updated successfully.
Change 'install-global-skills' archived as '2026-12-20-install-global-skills'.
TRIAL_ARCHIVE_RC=0
```

逐文件和逐要求块解析结果：

```text
TREE_REMOVED=5 TREE_ADDED=5 TREE_MODIFIED=1 TREE_OTHER=0
ARCHIVED_ORIGINALS_BYTE_MATCH=5/5
ACTIVE_TARGET_CHANGE_COUNT=0 ARCHIVED_FILE_COUNT=5
DELTA_COUNTS=added:4,modified:1,removed:0,renamed:0
REQUIREMENT_COUNT=21->25
PREFIX_BYTE_IDENTICAL=True
ADDED_NAMES_MATCH=True (4)
MODIFIED_NAMES_MATCH=True (1)
REQUIREMENT_ORDER_EXACT=True
UNMODIFIED_BLOCKS_BYTE_IDENTICAL=20/20 (block-separator LF ignored)
MODIFIED_BLOCKS_EQUAL_DELTA=1/1
ADDED_BLOCKS_EQUAL_DELTA=4/4
DELTA_HEADERS_IN_MAIN=0
TRIAL_CONTENT_ASSERTION=PASS
```

新增要求为 `One shared directory link from the invoked CLI`、`One shared entry is never replaced`、`Pi can rediscover the linked tree without reinstalling`、`Global installation guidance separates adoption, upgrade and recovery`；修改要求为 `The startup path reports a newer tool release without installing it`。没有删除或改名要求，Purpose 与所有未涉及要求块不变。

### 正式原生移档与提交形状

正式执行前，工作树 `openspec` 与预演前副本 `diff -qr` 无输出，`PRE_ARCHIVE_TREE_MATCH=1`。随后在本人任务分支只执行一次相同 archive 命令，输出与预演相同，`FORMAL_ARCHIVE_RC=0`；正式与预演整树 `diff -r` 无输出，`FORMAL_TRIAL_TREE_MATCH=1`。

```text
$ git diff --cached --name-status -M100%
R100  .openspec.yaml → archive/.openspec.yaml
R100  design.md → archive/design.md
R100  proposal.md → archive/proposal.md
R100  specs/init-skill/spec.md → archive/specs/init-skill/spec.md
R100  tasks.md → archive/tasks.md
M     openspec/specs/init-skill/spec.md
R100=5 M=1 OTHER=0

$ git diff --cached --check
[无输出]
```

正式结果为 `e958c61c`；活动目录已消失，归档目录五份文件齐全。四份未改工件与 `68ff56a4` 逐字相同，勾选后的 tasks.md 与 `b6bbefc7` 逐字相同。`git diff --name-status -M100% 4e2f13bc..HEAD` 的净差异中，四份未改工件显示 R100；tasks.md 因先前单独补勾而显示为原路径删除和归档路径新增。归档暂存时使用显式 `-M100%`，五份均为 R100，不把默认相似度识别混作逐字重命名证据。

### 最终规定检查

```text
$ OPENSPEC_TELEMETRY=0 node "$HOME/.bun/install/global/node_modules/@fission-ai/openspec/bin/openspec.js" validate --all
[保留既有长条文与 Purpose 警告]
Totals: 21 passed, 0 failed (21 items)
OPENSPEC_VALIDATE_ALL_RC=0

$ TMPDIR=/var/tmp bash skills/teamsmith/tests/spec-refs.sh --check
spec-refs: judged 115 reference(s) (48 distinct) in 15352 effective line(s); retired 0; undeclared 0; id families used [D,E,F,M,P,V] named [D,E,F,M,P,V]
SPEC_REFS_RC=0

$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=<worktree> scope=published files=3574 hits=0 names=ok user=resolved
PRE_REPORT_LEDGER_RC=0

$ git diff --check
$ git diff --check 4e2f13bc..HEAD
[两条均无输出；报告入库前另对暂存报告执行 git diff --cached --check]
GIT_DIFF_CHECKS_RC=0

$ diff -r openspec <trial>/project/openspec
[无输出]
FINAL_FORMAL_TRIAL_TREE_MATCH=1
```

- Verdict: PASS（仅限上述说明归档与静态检查范围）。
- Notes: 普通 validate 的既有警告已在上文披露；未运行 strict、产品测试、选测、完整套件、`team review`、容器、共享锁、安装、模型或发布。预演与正式移档各一次；只删除本人本次私有根。
- Ledger ban: 报告提交前结果见上；首笔报告的时间更正及可独立读取的提交后回执见下方最终交付记录。

## Flip evidence

N/A：本任务是已验收说明的归档，不是缺陷修复；未做产品变异或行为翻转。2.3、3.1 的既有实测和反证只按 D312 引用，不在本任务重跑。

## Decisions and deviations

- 采用 D312 的 PM 限定确认，没有新增产品决定。
- 为让只读的 `team change status` 看到本分支而非主检出的清单，单次以 `TEAM_SPEC_DIR="$PWD/openspec"` 指定规格根；未写配置或改变工具。
- 首次私有审计封装把要求总数误写为 25→29，因实际输出 21→25 而停止；实际名称、正文、顺序和原件比较尚未执行到失败点之后的断言。只修正审计封装的预期数为 21→25，并在同一预演结果上重跑比较，未重跑 archive、未改任何工件。正式归档前已取得 `TRIAL_CONTENT_ASSERTION=PASS`。
- 原生工具没有调整块末分隔符；没有手工同步正文、额外写入或第二次正式归档。

## Suggested next steps

- PM 按本报告与实际提交验收 A32；通过后按项目分支规则本地合入。本任务无产品重启、安装或发布事项。

## 最终交付记录

**时间更正：`90178496` 首笔报告中的本节是预填，并非该提交完成后才产生的记录。** Git 显示该提交时间为 2026-12-20T19:11:49Z，且提交内容已含“报告提交后实际命令和结果”及结果，因此当时把它写成提交后记录是不实的。预填后确实补跑过相同命令，但这不能倒改首笔报告的形成顺序。

实际时点与留存证据：

1. `90178496` 于 19:11:49Z 首次提交报告。`git show 90178496:docs/team/reports/A32-dev3.md` 可直接看到该段已在首笔提交中，这是预填的确定性证据。
2. 首笔提交后、19:12:45Z 自动交付回执前，实际执行过一次相同的隐私检查及状态、日志命令，输出与当时预填一致；但该轮只有会话工具输出，没有可独立读取的外部时间回执，具体起止时刻不补造，也不把它充当独立的提交后凭据。
3. 19:15:24Z–19:15:26Z 按 19:13 任务书只对已提交的 `90178496` 补跑一次隐私检查。前后 HEAD 相同，`hits=0`、退出码 0；独立回执保存在主项目 `.pi/team/state/bg/A32-post-report-ledger-receipt.log`，不是本报告自述：

```text
PRE_HEAD=90178496da3eb0a63c2cbbb4053eb9c71139c9a7
PRE_TIME=2026-12-20T19:15:24Z
ledger-ban: root=<worktree> scope=published files=3574 hits=0 names=ok user=resolved
POST_HEAD=90178496da3eb0a63c2cbbb4053eb9c71139c9a7
POST_TIME=2026-12-20T19:15:26Z
LEDGER_BAN_RC=0
```

本次只纠正报告的时间说明。纠正报告提交前、后的隐私检查按既定规则另行执行；新的提交后结果只保存在外部回执，不在本文预填。
