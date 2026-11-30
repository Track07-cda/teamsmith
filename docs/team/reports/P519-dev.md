# P519 · 普通巡检只提醒 PM 当前可处理的事项

agent: dev · status: DONE（实现与作者静态检查完成，行为未独立验证）

branch: `task/P519-pulse-actionable-notices-apply` · PR/MR: -

## 结论

巡检与 `team digest` 共用 `team_pulse_actions`。看板与任务书一致、前置任务完成、所需阶段批准可查且没有现有归属或交付的待派任务，可以提醒 PM 派单；能绑定任务、实际受检 Git 提交、干净独立运行记录与关联复验任务的结果，可以提醒 PM 查看结果。已尝试提醒但尚未解决的事项仍在 digest 里；排序复用现有标签分值，只改变顺序，不改变哪些事项有资格提醒。

只展示，不把它们变成普通提醒：手工收件、会议发言、草稿、仍由席位持有的任务、只有看板 `blocked` 或结束回执的任务。新提交、新报告和普通 `[auto]` 完成回执不能证明作者正式交回了该版本；digest 显示新旧版本与报告来源，不猜测交回、复验安排、合并阶段或验收。没有证明 PM 接手的工作不自动提示恢复；不能从普通 job 退出、归属不明的回执或未知中断推定接手。独立死亡通知、会议敲门、定时提醒、收件和 PM 不在时的恢复规则仍走原入口。

这次只执行了静态检查。以下私有实测入口和失败对照均已准备或在已接受工件中指明，**未由作者运行**。无本项目巡检、待命、消息或安装改动；无真实模型调用、发布、推送或合并。

## 实际写集与分步提交

| 提交 | 路径 | 替换或保留的判断 |
|---|---|---|
| `dbbedb9a` | `skills/teamsmith/scripts/lib/{common,cmd-status,pulse-actions}.sh` | digest 把当前可做的事、原始记录和旧统计分开；旧报告候选、草稿、关闭跳过及其他段落继续保留。 |
| `5338e4c3` | `skills/teamsmith/scripts/lib/{common,cmd-watch,outbox,pulse-notice}.sh` | 移除正类别集合与整批冷却的普通发送判断。继续用 `watchdog.nudge` 记录尝试，同项目并行巡检共用一个锁；在锁内复读 PM 和 Standby 后先落盘、再调用原有投递。只有投递模块明确返回入队前 `SHELL`/`NOPANE` 才按间隔重试。不改变发信、草稿、进队或排水规则。 |
| `a1e6e610` | `skills/teamsmith/scripts/lib/pulse-actions.sh` | 同时读取原生任务书和现行 front matter；待提交的启动记录不当作任务无人负责。 |
| `242a6fec` | `skills/teamsmith/tests/{pulse-nudge-key.sh,smoke.sh}` | 替换 §59 类别序列与整批重复检查、§11b 运行中用未读量提醒、§12b-h 的强制零间隔、§55 的会议补发假设。不加选段。 |
| `20e0b8ed` | `skills/teamsmith/references/{workflows,protocol,config}.md`、`skills/teamsmith/templates/config.sh.tmpl`、`openspec/changes/pulse-actionable-notices/tasks.md` | 更新读法与安全重试说明，保留默认值、旧配置名、原通道和面板字段；只勾实现项 1.1–2.6。 |

### 可重放的行为验证入口

- 私有真实 CLI：`tests/pulse-nudge-key.sh --transitions` 在两个干净被验提交上经非作者工作树调用原生 `team review --dir … --branch …`，使用本组的实际检查命令和独立锁；同一份项目数据给 `team digest` 和 `team watch --once` 使用。A 与 B 同判定、旧计数相同；中间的未交回 B 仅展示。这里的假 tmux 不证明提交进会话。`--observers` 走真实命令读面板、任务详情与 digest，单独让任务书来源读不到再恢复，比较状态文件内容和修改时间。
- 受控判断：`--transitions` 中的读时钟与投递结果对照只覆盖精确重试边界、未知结果及 Standby 读失败；`--keys`、`--policy`、`--migration` 分别保留重排/残缺状态、旧统计、旧配置优先级对照。
- 私有 tmux：§11b 区分运行中的可派任务与不在运行时的未读恢复；§12b-h 从两个临时目录同时到同一个项目锁，比对排队载荷、草稿、实际提交及排水，另覆盖等待锁期间转入 Standby；§55 比对会议和来信原路与普通巡检无重发。标签分值用相邻大整数、同分、零、负分及错误数据验证。
- 独立员按 tasks 3.1 跑 `TMPDIR=/var/tmp TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --select 59,11b,12b,55 </dev/null` 一次，保留完整输出及该轮临时日志。3.2 在一次性候选副本上只恢复旧正类别决定，运行同 `--transitions` 检查 B 是否在相同计数下漏发；恢复并比对字节，不重跑已通过的同一正常模式。作者未运行这两项，**没有红绿证据**；真实修订交回的正例仍无专用来源，不能计作覆盖。指出这一点不需要新增记录系统。

## 作者检查

在 `bash -lc` 中执行，`bash`、`node`、`openspec` 可解析到相应可执行文件；检查提交 `20e0b8ed`：

```bash
export PATH="$HOME/.bun/bin:$PATH" TMPDIR=/var/tmp CI=1 OPENSPEC_TELEMETRY=0
set -o pipefail
base=82372e77124201e05f415f8bedfa46f90dda502e
git diff --name-only --diff-filter=ACMR -z "$base" HEAD -- skills/teamsmith/scripts skills/teamsmith/tests | (
  set -e
  while IFS= read -r -d '' f; do
    case "$f" in *.sh|skills/teamsmith/scripts/team) bash -n "$f";; *.mjs|*.js) node --check "$f";; esac
  done
)
git diff --check "$base" HEAD
git diff --cached --check
openspec validate pulse-actionable-notices --type change --strict --no-interactive
```

```text
syntax: skills/teamsmith/scripts/lib/pulse-actions.sh
syntax: skills/teamsmith/scripts/lib/pulse-notice.sh
syntax: skills/teamsmith/tests/pulse-nudge-key.sh
syntax: skills/teamsmith/tests/smoke.sh
rc=0 (all 8 modified shell files)
git diff --check base HEAD: rc=0
git diff --cached --check: rc=0
Change 'pulse-actionable-notices' is valid
rc=0
```

账本检查（本人工作树）：

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=/home/<user>/Documents/syncthing/Work/Projects/pm-skills/.worktrees/dev scope=published files=3234 hits=0 names=ok user=resolved
rc=0
```

OpenSpec 独立完成度、正确性与一致性评估由独立席位执行；报告以上作者静态结果，不作为行为或合并验收证据。

## 验收前返修：`417e642f` → `a0d48508`

**结论：旧作业不再算到新任务头上；能够核实的完成结果给 PM 接手入口，异常停工有处理建议但不重复走普通巡检。** 作业目录或记录读不到时，不建议派单；独立复验结果照常可看。任务明确关闭会清掉它的普通提醒记录，临时读不到、稳定重排和迟到来信不会因此产生新提醒。

| 来源与情况 | 返修后的处理 |
|---|---|
| 派单的任务、工作树、分支与启动记录；`state/bg.log` 的 `start`；`state/bg/<id>.job` 的 PID 与启动指纹 | 旧 `start` 在本轮启动以前，排除，不查旧 PID。时间只用于排除旧作业，不用于单独认领新作业。在跑还要和当前启动有进程父子关系。同一目录、消失的 PID 或缺项只供核对。 |
| `team-notify.ts` 保存的带分支/任务及 `awaiting=` 的原始回合；`team-bg.ts` 的 `wake` 或完成的 `settled`、`wait … outcome=harvested`；匹配本轮启动的退出记录 | 作业 ID 及 PID 绑定到同一条 `start`、有对应任务原始记录与已完成记录、无已收取行、原负责人确实退出且没有新的接手人时，digest 与巡检指出同一份结果，请 PM 核对并按需收取。已收取不再提示；进程消失但无完成记录不算结束。 |
| 本轮非零退出且分支确无已提交报告，作业来源可读、未发现仍在处理的作业 | digest 给出下一步与退出来源；用现有死亡判断取同一 `death:<identity>`，核对原死亡记录、待发/暂存和近期投递记录。已走专用路径、正在走或无法确定是否走过的都不补发。原通道的写入和发送未改。 |
| 原生 B 复验运行与关联复验任务 | 可提示检查 B 的结果；不把 A 报告当成 B 已交回的依据，也不猜复验阶段或 PM 验收。随后提交 B 报告或修订作者报告措辞，不会使同一个原生结果重发。 |
| 看板当前终态 | `watchdog.nudge` 里该任务的派单、复验和作业尝试一起退出；只读失败、缺行或仍开放不当作终态。 |

现有记录不能区分的情形留作来源，不加新记录：

- 同一工作树旧会话与新会话使用同名作业时，`team-bg.ts` 的 `wake`、`settled`、`wait` 只带作业名，不能区分前后两轮；没有同任务的 `awaiting` 来源时，`.job` 也不能区分同目录的两个会话。`bg.log` 写入失败不会阻止工具返回，若最后一次收取没有落盘，末条完成记录也不能证明从未收取。通知因此要求核对结果，而不是断言无人收过。只有 `gone` 或正常退出时，不能区分原负责人是否已收取或交回，不能当作缺报告的交付。
- `.exit` 的 `130`/`143` 和对应的中断信号本身不能区分请求停止和意外中断，只显示来源。对已能证实的中断，死亡记录先写、入队在后；没有队列回执不能区分从未投递与已有尝试但回执丢失，普通巡检不补发。
- 只有新版提交、报告和完整 `[auto]` 回合，不能区分一般进度与正式交回该版本；原生 `team review` 确认运行对象，不证明报告对应 B、部署阶段或 PM 验收。工件 1.1 留未勾，不以这些来源缺口宣告完整；3.1–3.2 继续留空。

| 返修提交 | 实际写入 |
|---|---|
| `87f562bd` | `skills/teamsmith/scripts/lib/{common,pulse-actions,pulse-work}.sh`：绑定本轮派单、作业与中断来源；区分报告真正缺失与 Git 读取失败；复验结果不借用旧报告。 |
| `855ca43e` | `skills/teamsmith/scripts/lib/pulse-notice.sh`、`skills/teamsmith/tests/pulse-nudge-key.sh`、OpenSpec 实施勾选：清理关闭任务的记录；在原 §59 流程对照旧作业、实际仍在跑的私有进程、完工与收取、原死亡通道、损坏的数据来源、B 只有原生运行，以及提前退出失败。 |
| `a0d48508` | `skills/teamsmith/scripts/lib/pulse-work.sh`、原 §59：提醒核对完成结果，未以缺少收取行断言无人收过。 |

仍在本人工作树、`bash -lc` 执行上节同四条静态检查，最后检查的产品提交 `a0d48508`。没有运行 §59 或其他选段、旧规则对照、实际巡检或真实投递。

```text
candidate=a0d48508
syntax: skills/teamsmith/scripts/lib/pulse-work.sh
syntax: skills/teamsmith/tests/pulse-nudge-key.sh
syntax: skills/teamsmith/tests/smoke.sh
syntax rc=0（共九个修改的 Shell 文件）
git diff --check base HEAD rc=0
git diff --cached --check rc=0
Change 'pulse-actionable-notices' is valid
openspec validate rc=0
```

返修后的账本扫描（本人工作树）：

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=/home/<user>/Documents/syncthing/Work/Projects/pm-skills/.worktrees/dev scope=published files=3234 hits=0 names=ok user=resolved
rc=0
```

## V211 首轮失败后：修正记录读取与测试入口

V211 在 `a5dc3a7d321a` 的失败记录保留：两次独立审核真实执行并通过，但两次巡检都因 `awk` 语法错误漏报。`89097dd3` 只把原生记录读取中的变量 `log` 改名为 `output_path`；受检对象、执行者、实际运行、干净检出与输出路径的条件不变。用 V211 留存的 A/B 实际记录读取成功，不代表巡检已经补验通过。

`906ee447` 更正三处测试定位或预期，不改变产品计数、选择器或终端操作：

- `skills/teamsmith/tests/pulse-nudge-key.sh`：V211 的 `observers/zero.log` 在已读通知后仍有 `todo 1`，P913 在事项中单列。现在分别核对这两处，读操作不写状态的对照仍保留。零旧计数但有新复验结果由原生 A/B 流程验证。
- `skills/teamsmith/tests/smoke.sh`、`skills/teamsmith/tests/section-paths.tsv`：恢复 §55 准备与 §56 实际终端投递两个段首，§56 仍依赖 §55；原来通过的终端行为和计数未动。§59 的索引标题同步到现名。
- `openspec/changes/pulse-actionable-notices/tasks.md`：2.5 的会议终端更正为 §56；3.1 的完整入口更正为 `--select 59,11b,12b-h0c,56`，其中 `12b-h0c` 带入 `12b`，`56` 带入 `55`。⑥ 需核实本轮私有 tmux 会话和 socket。此处取代首份报告中的旧选段命令；3.1、3.2 仍未勾选。此次补验范围由 PM 按 V211 记录交原验证者。

### 只读解析与静态检查

在本人工作树用 `bash -lc` 运行；唯一产品调用是原生记录读取函数，不调用 `team digest` 或 `team watch`，不改 A/B 原件：

```bash
bash -lc '
set -euo pipefail
. skills/teamsmith/scripts/lib/pulse-actions.sh
records="$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/state/evidence/P519/round1/transitions"
for sample in A B; do
  fields="$(team_pulse_review_read P514 "$records/result-$sample.md")"
  IFS="$(printf "\037")" read -r object verdict executor output_path <<< "$fields"
  case "$sample" in A) expected=4e4d6ae60 ;; B) expected=b77b7f52b ;; esac
  printf "result-%s.md: HEAD=%s verdict=%s executor=%s output=%s\n" "$sample" "$object" "$verdict" "$executor" "$output_path"
  [ "$object/$verdict/$executor/$output_path" = "$expected/PASS/verify/docs/team/reviews/P514-verify.log" ]
done
'; rc=$?; printf 'reader rc=%s\n' "$rc"; exit "$rc"
```

```text
result-A.md: HEAD=4e4d6ae60 verdict=PASS executor=verify output=docs/team/reviews/P514-verify.log
result-B.md: HEAD=b77b7f52b verdict=PASS executor=verify output=docs/team/reviews/P514-verify.log
reader rc=0
```

按上节同四条作者静态命令核对 `906ee447`，未跑行为选段、实际巡检或旧规则对照：

```text
candidate=906ee447
syntax scope: skills/teamsmith/tests/pulse-nudge-key.sh
syntax scope: skills/teamsmith/tests/section-paths.tsv
syntax scope: skills/teamsmith/tests/smoke.sh
syntax rc=0（九个 Shell 文件检查；TSV 只在差异清单）
git diff --check base HEAD rc=0
git diff --cached --check rc=0
Change 'pulse-actionable-notices' is valid
openspec validate rc=0
```

## 合并版只读缺陷：摘要不再创建发送队列

**修正的是查看时建目录，不是如何决定或投递提醒。** V211 的 `76c0e13ae2d3` 在合并版 `27f3e14b2ed4` 只运行一次摘要：`digest.rc` 为 `0`，`digest.log` 正确列 P914，但 `state.diff` 记录 `project/.pi/team/state/outbox` 从不存在变为空目录。原件保留在主检出 `.pi/team/state/evidence/P519/merged-first/`；本次只读核对，不改原件。

- `ba9e6267`：`skills/teamsmith/scripts/lib/outbox.sh` 中，摘要和状态共用 `team_outbox_status_line → team_outbox_count → team_outbox_entries`，列目录改取已有的 `team_outbox_dir_ro`。没有目录即返回空清单，数量为零；已存在时仍按原规则合并活动与暂存条目、按文件名排序，状态行原有计数与诊断不改。入队仍在 `team_outbox_enqueue` 先用 `team_outbox_dir` 创建目录，再取队列锁、写文件和更名；排水也仍在 `team_outbox_reap_claims` 走原路径。发件、待命、巡检及终端操作不变。
- `cbf5b5f6`：`skills/teamsmith/tests/pulse-nudge-key.sh` 保留 `--observers` 此前的非空队列与观察检查。在已有 `digest-withdrawn` 前，把本样本的队列保存到 `$O/outbox-before-withdrawn` 并确认原路径不存在；原有 P913 检查后，要求该路径读后仍不存在。没有增加一次摘要、测试组或等待。

本人工作树在 `bash -lc` 执行原四条静态命令，仅将 Git 比较起点设为 `base=0a314fc31e97`；未调用产品命令、未跑行为测试、未移动合并版或实机。保留 V211 合并版 FAIL，冷启动读取由原验证者补验，不重跑之前通过的巡检和排序。

```text
candidate=cbf5b5f6
syntax: skills/teamsmith/scripts/lib/outbox.sh
syntax: skills/teamsmith/tests/pulse-nudge-key.sh
syntax rc=0
git diff --check base HEAD rc=0
git diff --cached --check rc=0
Change 'pulse-actionable-notices' is valid
openspec validate rc=0
```

## 首次摘要继续返修：读取通知记录不再创建状态目录

**只改通知记录的读取路径。** V211 的 `cded0419ba12` 实测 `86c4fdd1f254`：`cold-first/digest.rc` 为 `0`，摘要仍列 P914；`before.jsonl` 与 `after.jsonl` 显示发送队列始终不存在，`state.diff` 的唯一新增对象是空 `project/.pi/team/state`。原件在主检出 `.pi/team/state/evidence/P519/cold-first/`。

`f8fa19ce` 只改 `skills/teamsmith/scripts/lib/cmd-status.sh` 一行：`team_cmd_digest → team_knock_pointer_failed_count → team_knock_ledger_path` 直接用 `TEAM_STATE_DIR` 取原 `notify-knock.log`，不再调用会建目录的 `team_state_dir`。日志不存在仍返回零，已有日志仍只统计当前文件里 `pointer=failed` 的通知。`cmd-agents.sh` 的 `team_notify_knock_ledger_append → team_notify_knock_ledger_path → team_state_dir` 保留原样；队列修正、测试、待命与投递都没改。

静态追踪同一份无状态样本：队列清单在目录不存在时返回空；通知已读位置和任务状态直接查现有文件；后台作业只扫描现成记录；会议与投递通道诊断只查路径；没有状态定位文件时，待读取从 `readStandby` 转到 `unfiledStandby`，不会进入加锁分支。未在该样本的其余读取中找到另一处可证实的状态目录创建点；这不是首次读取补验结果。

本人工作树在 `bash -lc` 沿用原四条静态命令，Git 比较起点为 `base=86c4fdd1f254`。未调用摘要、未改样本或预建目录、未运行或新增行为检查；实际首次摘要仍由原验证者定点补验。

```text
candidate=f8fa19ce
syntax: skills/teamsmith/scripts/lib/cmd-status.sh
syntax rc=0
git diff --check base HEAD rc=0
git diff --cached --check rc=0
Change 'pulse-actionable-notices' is valid
openspec validate rc=0
```
