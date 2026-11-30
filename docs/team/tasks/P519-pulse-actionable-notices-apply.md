---
id: P519
title: 让普通巡检按实际变化和标签优先级提醒 PM
agent: dev
deps: P518,V210
category: code
phase: opsx-apply
change: pulse-actionable-notices
specs: watchdog,board-and-status,init-skill,notify-and-inbox,panel
deltas: -
branch: task/P519-pulse-actionable-notices-apply
---

# P519 · 实施接受的普通巡检方案

D273；PM 方案审阅 `docs/team/reviews/pulse-actionable-notices-proposal.md` 为 ACCEPTED，原件 `6e8cbe8d3fd2`、独立审阅 `2543943e6c68` 已合入 `82372e77`。这是一个实施任务，不是新一轮探索。先读本工作树 AGENTS、本人线程与 OWNERSHIP。用 `openspec status --change pulse-actionable-notices --json` 及 `openspec instructions apply --change pulse-actionable-notices --json` 读实际工件：以这份 design、五份 delta 和 tasks 为准，不照首版或初步探索重新实施。

交付工件 1.1–2.6 所列的产品、原有测试及使用说明，小步提交：先打通同一来源的 digest/事项读取，再接普通发送与已有投递结果，随后替换原检查及过时的说明。只勾实际完成的实施项；3.1–3.2 需要独立执行，在作者分支留空。不要用代码里声称“可判定”或一组手写 PASS 代替真实来源。没有明确交回依据的普通提交（即使报告也改了）只供查看；会议与普通手工来信不补发；不另设登记来填补缺口。版本确定的独立结果与可派任务分别验证自己的行为。所有新普通提醒用通俗英文；原错误、任务标题、消息和来源原样保留。

**写入范围**（均相对本工作树）：
- `skills/teamsmith/scripts/lib/{cmd-status,cmd-watch,common}.sh`：共享现有读数、正常运行时的普通巡检决定及其调用；`lib/outbox.sh` 只在确有必要时向调用者暴露已存在的入队前拒绝分支，原有发送、草稿保护、入队、排水、直接通知及其结果不改。`scripts/task-labels.mjs` 只准复用既有精确权重排序，不复制计分规则或改标签数据。若内聚的读取/状态写入确需拆小文件，限 `skills/teamsmith/scripts/` 或 `scripts/lib/` 下的私有实现并从原入口引用；不另建公开命令、项目配置、服务、任务或投递记录系统。保持本项目正常目录/权限可用，不动现有待命写入、PM 生命周期、定时提醒或席位/会议直达通道。
- `skills/teamsmith/tests/{pulse-nudge-key.sh,smoke.sh}`，仅原 §59、§11b、§12b-h、§55 中已审的替换。确需共享的测试准备只在 tests 内，已有等待/选段清单若因真实改动需要同步，只更对应条目。不加测试组、产品测试开关、真实模型调用或直接写 PASS。使用真实 `team review` 的测试须像 §P440 那样从私有非作者目录发起、用本组自己的小检查和 `TEAM_SMOKE_LOCK`，不能等自己所在的外层锁。对照原生审核记录的实际字段、读/发两边的来源、现有入口及参数；到不了目标的准备失败不算行为对照。
- `skills/teamsmith/references/{workflows,protocol,config}.md`、`skills/teamsmith/templates/config.sh.tmpl` 只换原有说明；如实际旧配置说明在 `lib/cmd-config.sh` 中，限同一现有键的描述。保留原默认值、别名和功能，不改本项目配置。只在相关改动使旧文字失实时顺带理顺，不进行批量文档改写。
- `openspec/changes/pulse-actionable-notices/tasks.md` 仅实施项勾选；本人报告 `docs/team/reports/P519-dev.md`。不改已接受的规格、主检出、UI、发布包版本或其他项目。若真实入口和已审行为有实质冲突，写清具体记录、影响和最小修正交 PM；不默默取消行为、不用临时替身伪装实测。

**作者检查**：仅在本人工作树做下列静态核对，保留真实命令、输出和退出值；不提前运行选段、反例、完整测试或实际巡检。下列 Git 检查在本任务分步提交后、最后报告之前执行；若有未加入 Git 的产品文件，先按范围纳入该提交，避免漏检。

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

报告先答：新代码从何处确定下一步，哪些只展示、哪些会发、哪些无法从现有记录自动判定。列明分步提交、实际写集和替换掉的旧判断/旧断言、私有实测的入口、未跑的项目。独立验证将按工件 3.1–3.2 在 PM 准备的独立检出运行原四个选段及一个定点旧规则对照，不重复正常全批；如需失败材料，务必能保留完整输出。仅本地提交，带 P519 及 `Agent: dev`。不推送、不合并，不更改本项目/其他项目的 Pulse、待命、消息、标签或全局安装。

## 首份交付 `417e642f1bd9`：验收前返修，尚未运行行为检查

PM 核实六笔本地提交、14 文件及静态报告，未执行候选。排序、英文通知、原直接通道、待命再检查和未知交回只列来源的设计不重开。候选的 `pulse-actions.sh` 只有两处可发送的 `A`（行 134、310）：可派、查看结果；不能以“仅这两种”宣告工件 1.1–2.6 全部完成。保留本次提交和报告，按原方案纠正以下实际落差，不增加新系统。

1. **工作目录不是本次任务的身份；读不到也不是没人工作。** 行 233–263 将当前派单按目录建表，仅以同一 `session_cwd` 认领历史作业，连已经结束的也写成这项任务的阻挡来源。真实主项目在 P519 开始（11-30 10:52:00Z）以前，同一个 dev 工作目录就留有 31 份旧作业记录；例如 P497-recent-static 在 11-26 02:27:08Z 开始、02:27:21Z 已收取。不是 P519 的作业。已接受设计 §2 行 2、5、7 明定以本次任务/启动、作业 ID/PID/启动指纹、相应完成与收取、原负责人是否还能处理等实际来源做区分；仅目录、mtime、进程消失都不是正面证据。背景来源读不到时，当前代码只记一条诊断，后面仍可能因为空映射建议派单。无法排除仍由他人处理时不建议派给第二个人，不吞独立的可信结果。不在活项目跑样本，不逐个重验全历史的旧进程，不加新登记。
2. **确需 PM 接手的工作不能一律静默；已走原通道的同一件事不能再发。** 按设计 §2 行 5、7 和 §3 使用已有完成/收取、派单及本次异常记录：能确认原负责人已经不能收取、无人接手的完成结果，或有本次异常中断、确无交付/继续作业时，应在 digest 给出 PM 可做的动作和原件。是否另发普通提醒再看同一件事有无专用/直接通知（例如 `death:<identity>`）；已有、在途或结果不明不补发，不能因没有回执假称未送。原死亡、来信、会议和定时提醒写入/发送代码不改。若某个正例实际没有足够的原生字段，逐项给出两种**无法区分**的事实及其原记录，只留来源交 PM，不造确认、不把该项勾成已实现。对上版审核结果也同理：行 115–126 只要求相关验证分支存在任一报告，不能用 A 已提交的报告证明 B 也已交回。只有原生 B 运行记录时，最多按其能证明的范围展示/提醒查看 B，不宣称验证者已完成 B 的交接；试用例要区分两种证据。
3. **结束与暂时读不到须区分。** `pulse-notice.sh:91–95` 确认任务终态后只去除 ready 的记录；review 记录仅在有另一个内容的 R 时去掉，而终态行不会再产 R。因此已关闭任务的验证提醒可一直留在现行清单。只保留当前事项必需的记录，确认关闭才退出；短暂读错、转交、迟到回执都不是重发理由。用已经存在的 §59 流程对照这次交付的行为；复用当前准备与样本，不新增测试组。确保已有 `--transitions` 等模式真的完成才可报通过：`pulse-nudge-key.sh` 目前个别准备命令 `|| return`（如提交报告文字修订）直接退出，而总循环不看模式的返回值，可能完全漏掉随后比较。让未跑到与断言失败都传到整段的实际返回值；不用再加一套自检。

仍只跑上节作者静态检查，保持 3.1–3.2 未勾；不试投真实消息、不自行跑那批选段。分步提交实际修正，在原报告追加来源、各情形的判定与尚未实测的部分，完成后再交独立验收。

## V211 首轮 FAIL 后，只改这一处产品问题及三处测试问题

记录 `docs/team/reviews/V211.md`、验证者 `315ec97115cc:docs/team/reports/V211-verify.md`，候选 `a5dc3a7d321a`，原件 `.pi/team/state/evidence/P519/round1/`。原分支、席位、模型和会话继续，不改已接受的功能边界。

1. `team_pulse_review_read` 的 awk 程序用非内建名称读取 `输出` 路径，保留实际受检对象、执行者、干净检出、真正运行与输出的全部要求。两份旧记录可以只读使用：在本人工作树仅调用该读取函数，用留存的 `transitions/result-{A,B}.md` 证明字段确实可读；不要修改原件，不用手写 PASS，不将纯解析当作巡检实测。
2. 还原 `smoke.sh` 中会议的原有 §55、§56 `section` 边界（§56 需要 §55），仅修失实的段号/说明，保留首轮实际通过的终端行为和各自计数。**不要**删除索引 56、挪整段去迎合错误命令，也不要改通用选择器。必要时同步 `section-paths.tsv` 中已改名的本次段标题，不改无关行。`pulse-nudge-key.sh --observers` 中 `P913` 存在且打开看板统计，清空来信后应核对真实 `todo 1` 与 P913 仍单列，不要强行把统计置零；零旧计数但新版本有结果已由真实 A/B 覆盖。保持读操作副作用检查。
3. PM 授权仅订正本变更 `tasks.md` 的执行定位：2.5 的会议终端在 §56（沿用 §55 准备）；3.1 完整选择为 `--select 59,11b,12b-h0c,56`，清单由 `12b-h0c` 带入 `12b`、`56` 带入 `55`，并注明 ⑥ 要有本轮真实私有 tmux 身份。没有增加测试场景、产品要求或新的测试组。不得移动/代勾独立验收项，也不改五份规格与原提案。

只按原作者静态命令和上面两份记录的只读解析做检查，**不要运行**选段、旧规则或现行项目的巡检。产品修正、测试/入口修正分别小步提交，报告追加实际改动与证据。V211 首轮结果保留，返修仅由相同的非作者另作定点补验。

## 合并后只修一处：查看摘要不能创建项目的发送队列

V211 的 `76c0e13ae2d3` 实测了合并版 `27f3e14b2ed4`；与本分支 `0a314fc31e97` 的 14 个交付文件一致。一次 `team digest` 返回 0，任务显示正确、没有消息，却把原不存在的 `.pi/team/state/outbox/` 建了出来。原始前后清单、输出与 FAIL 已另存主检出 `.pi/team/state/evidence/P519/merged-first/`。这是原有队列读取的写入，不改变已审方案：board-and-status 明定只读，不以“目录是空的”为由豁免。

继续原席位、分支、模型和会话，从 `0a314fc31e97` 向前提交；不合并 main、不改历史。只修 `skills/teamsmith/scripts/lib/outbox.sh` 中摘要和状态共用的读取路径：`team_outbox_status_line → team_outbox_count → team_outbox_entries` 取路径时调用了建目录的 `team_outbox_dir`；复用已有不建目录的读法，确认需要创建目录的写入者仍在自己的写入路径上创建。缺少队列应继续表示零，有队列时保留条目、计数、顺序和诊断。不在两个命令头各加例外，不改发件、排队、待命、巡检决策、tmux 或其它命令的行为。

在既有 `skills/teamsmith/tests/pulse-nudge-key.sh --observers` 的 `digest-withdrawn` 上补足同一个只读断言：保留前面的非空队列及所有已测操作，最后这次摘要开始前让该私有样本的队列路径确实不存在；仍核实原有任务判断，并要求读完目录仍不存在。可把用过的样本队列移到本测试的证据目录保留，不动别的目录。不要新增一次摘要、测试组或长等待。产品和对应检查小步提交。在原报告追加实际差异与调用源；作者只做原静态检查，Git 比较从 `0a314fc31e97` 起，不运行行为测试、不移动合并版或实机。该次执行已留故障对照；新的真实冷启动读取只交原验证者，不重跑前面通过的巡检和排序。

## 首次摘要继续返修：读取通知记录仍会创建父目录

原验证者 `cded0419ba12` 实测 `86c4fdd1f254`：队列在读前、读后都不存在，四份输入相同，任务显示正确，通知、队列、终端均未变。唯一新增对象是空 `.pi/team/state/`；完整快照和原生 FAIL 在主检出 `.pi/team/state/evidence/P519/cold-first/`。保留上一步实现，不再改 `outbox.sh` 或其测试。

在原分支、原模型、原会话从 `86c4fdd1f254` 继续。`team_cmd_digest` 每次调用 `team_knock_pointer_failed_count`，`team_knock_ledger_path` 在检查 `notify-knock.log` 前调用 `common.sh` 的 `team_state_dir`；这个函数会 `mkdir -p`。**只改 `skills/teamsmith/scripts/lib/cmd-status.sh` 的这处读取**：直接从配置的状态目录取同一日志路径，不创建目录；没有文件仍为零、有文件仍按原规则读取当前日志。写入通知用的是 `cmd-agents.sh` 中另一个函数，不动写入、通用目录创建、待命或投递。静态核对本次无状态样本能经过的其他读取，若还有可证实的创建点先指出调用链，不按相同字符串批量改代码。

产品小改与本人报告分别提交，沿用原静态命令，从 `86c4fdd1f254` 比较。两次实测的前后清单已经给出反例，不新建或重跑测试、不更换样本或预建目录。实际确认仍交原验证者只做同一次首次摘要。
