# P524 · 只从任务表读取待办

agent: dev · status: STATIC-PASS / 待独立行为验收 · time: 2026-12-08T05:51:27Z

branch: `task/P524-scope-pending-to-task-table-apply` · PR/MR: —
受检实现与测试：`2c4f9a7fa9b7cbca6bbb5e22dbc1e1fed359edba`

摘要、面板待办数字与巡检事项现在从同一张任务表取数；实现和测试静态核对通过，尚未用终端或真实巡检验证行为。普通看板、标签视图、任务卡、按编号查询、报告归属和巡检恢复条件保持原入口。

## Deliverables

| Path | What |
|---|---|
| `skills/teamsmith/scripts/lib/common.sh` | 删除扫整份看板状态列的统计。提取 `label_task` 的表头和表尾判断；待办只从同一表头定位列，直接读取和缓存都从一次读取的源字节得到四态数字和有序实体行。旧编号、状态、首行索引仍由原方法生成；`[5]` 与标签继续传原列布局及六态筛选。 |
| `skills/teamsmith/scripts/lib/pulse-actions.sh` | 不再用全文件编号和首行索引拼装事项；编号、状态、责任人、分支、依赖都取自范围内的同一行。保留合法编号、真重复、终态和 `done` 复验结果关联的分支。有效空表有表头但无任务，缺表无事项，表头不完整或读失败继续给事项来源诊断。 |
| `skills/teamsmith/tests/pulse-nudge-key.sh` | `--observers` 保留原未读、报告、阻塞、延后投递、容量、待命、坏后台来源及不重发检查。新增用原读取入口核对纯中文换序、带 ID 开关及直读/缓存的精确计数；区分表外同号和真重复；复用原失败来源巡检拍，同时检查 P913 真实缺任务说明和唯一 P914 提醒正文及记录；在无队列时核对旧 `[5]`、拆开的表头、有效空表、缺表。读取前后比较私有项目 `docs/team`、`.pi/team` 的路径、类型、修改时间及文件摘要。 |
| `skills/teamsmith/tests/smoke.sh` | §11b ② 把原安静对照改为私有项目上任务表为空、另一张表含 `todo` 和 `blocked`。保留容量、时间戳、无待办、不启动和参数行数的断言，再核对同一 pane 和进程仍是空提示符。③ 保留真实任务提醒；④ 保留真实未读恢复、进程或参数和次数，并检查启动理由及原通知正文。没有增加巡检拍。 |
| `openspec/changes/scope-pending-to-task-table/tasks.md` | 勾选 1.1、1.2、2.1、2.2 的实现与测试编写；2.3 未勾，两份变更规格正文和正式规格未改。 |

## OpenSpec assessment

| Dimension | Author evidence |
|---|---|
| Completeness | 按原生 apply 清单交付 1.1–2.2；2.3 的实测和旧版对照交独立验证。 |
| Correctness | 四文件 Bash 语法、提交差异和本变更严格校验退出 0；此结论不覆盖 Awk 运行、终端或巡检行为。 |
| Coherence | `team_board_counts` 保持原调用入口，`label_task` 保持原来传入的列与状态规则，没有改 `cmd-watch.sh`、看板写入或报告筛选。 |

## Verification evidence

在本席位工作树、受检提交 `2c4f9a7f` 实跑：

```text
$ export PATH="$HOME/.bun/bin:$PATH" TMPDIR=/var/tmp CI=1 OPENSPEC_TELEMETRY=0
$ for file in skills/teamsmith/scripts/lib/{common,pulse-actions}.sh skills/teamsmith/tests/{pulse-nudge-key,smoke}.sh; do bash -n "$file"; done
bash -n skills/teamsmith/scripts/lib/common.sh: rc=0
bash -n skills/teamsmith/scripts/lib/pulse-actions.sh: rc=0
bash -n skills/teamsmith/tests/pulse-nudge-key.sh: rc=0
bash -n skills/teamsmith/tests/smoke.sh: rc=0
$ git diff --check 0e720133f5a253c67ee166ebd2887deecada87b3 HEAD
rc=0
$ openspec validate scope-pending-to-task-table --type change --strict --no-interactive
Change 'scope-pending-to-task-table' is valid
rc=0
```

```text
$ TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=/home/<user>/Documents/syncthing/Work/Projects/pm-skills/.worktrees/dev scope=published files=3273 hits=0 names=ok user=resolved
rc=0
```

## Flip evidence and next step

作者未执行 `pulse-nudge-key.sh --observers`、`smoke.sh --select 11b`、27-b、旧版读数对照或整套测试；没有本轮运行的修前／修后结果。独立验证者按 2.1–2.3 在固定干净检出执行两项行为检查、用同一带 ID 输入读取旧 CLI，并保留真实提醒、私有 PM 和只读前后的证据。P520 历史摘要不作为旧版误启动证据。

只读示例中用于报告筛选的 P910/P911 `dropped` 行保留在真任务表版本。拆开的表头、有效空表和缺表没有这些行，但两份原报告及任务说明仍在，原报告筛选会重新计入两份待复验；脚本故断言四个看板数为零、另计待复验 2，而不改报告规则或把总数断言成零。§11b ② 临时移出并恢复完整套件前段留下的报告，例如 §4b 的 T9.8，避免替换为空任务表后用这些报告触发恢复。两处准备均在实际读取或巡检之前。

本地候选不推送；未操作团队中的 PM、Pulse、待命、配置或其他项目。代理忙闲显示不在本任务范围。

## 定点修正：任务表头没有结尾竖线

相对首份候选 `f1e90e296efa`，受检实现 `e7338d96ef6095268427ab8b30d49c5e3170ee4c` 只改两处。`common.sh` 的新列定位检查最后一个字段；没有结尾竖线时末格是实际字段，不再漏掉末格的任务标题或状态。有结尾竖线时末格为空，不会被识别成列名。旧显示和旧列定位未改。`pulse-nudge-key.sh` 的原纯中文表头去掉尾竖线，把「任务」放在末格；开始带 ID 对照时补回尾竖线，新旧 CLI 仍使用同一份输入。未增加读取、测试模式或巡检拍。

重新执行上节四项 `bash -n`，每项 `rc=0`；以任务起点 `0e720133f5a253c67ee166ebd2887deecada87b3` 执行 `git diff --check … HEAD`，`rc=0`；严格校验打印 `Change 'scope-pending-to-task-table' is valid`，`rc=0`。本轮未运行终端行为检查或新旧对照；无尾竖线场景的行为证据仍由 2.1–2.3 取得。

## V215 首轮后：纠正纯中文样本的报告计数预期

V215 首轮报告 `efe77969` 在 `643a5a0a` 上实测纯中文样本：未读 4、`todo=1`、`blocked=1`，建议派 P913，未把 P915 当成任务。旧报告读法不能从这份中文换序输入认出 P910/P911 的弃用状态，因此仍显示待复验 2，总数为 8。首轮 FAIL 保留；验证者短前缀比较的问题不改候选来处理。

`e9183a2873a977b9a2b1bd7e2da89e61ad4830b0` 只改 `pulse-nudge-key.sh` 中调用 `pk_observer_pending chinese` 的一行：要求 `reports=2`、`total=8`，正文必须为 `未读通知 4 · 待复验 2 · todo 1 · blocked 1 · 需 PM 处理`。产品代码、样本、其它断言及 OpenSpec 工件未变。四个文件的 `bash -n`、`git diff --check 0e720133f5a253c67ee166ebd2887deecada87b3 HEAD` 和原变更 OpenSpec 严格校验均 `rc=0`，校验输出 `Change 'scope-pending-to-task-table' is valid`。按返修范围不重跑行为，修正后的测试结果仍待独立确认。
