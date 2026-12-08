---
id: P524
title: 修正摘要和巡检把其他表格的行当成待办
agent: dev
deps: P523,V214
category: code
phase: opsx-apply
change: scope-pending-to-task-table
specs: board-and-status,watchdog
deltas: -
branch: task/P524-scope-pending-to-task-table-apply
---

# P524 · 只从任务表读取待办

用户已授权实施。D274；已接受方案 `8e21bfb614f2` 与独立复审 `746078de1048` 已合入基线 `0e720133f5a253c67ee166ebd2887deecada87b3`；`docs/team/reviews/scope-pending-to-task-table-proposal.md` 为 ACCEPTED。按本工作树 AGENTS、本人线程及 OWNERSHIP 开始。以 `openspec status --change scope-pending-to-task-table --json`、`openspec instructions apply --change scope-pending-to-task-table --json` 的工件为准。

只交付工件 1.1、1.2、2.1、2.2。将 `common.sh` 已有任务表识别复用于待办直读和缓存，`pulse-actions.sh` 的事项读同一组行；旧索引、看板展示、报告归属和所有写入不改，不动 `cmd-watch.sh`。在 `tests/pulse-nudge-key.sh` 原 `--observers` 和 `tests/smoke.sh` 原 §11b 替换输入与断言；保留所有原有独立覆盖，不加模式、段、巡检拍或测试专用产品入口。依 V214 复审保留既有 P910/P911 弃用行以免改变报告筛选；2.3 的旧版仅由独立验证者在同一样本中临时使用，不把旧提交或旧检出加成常驻测试依赖。测试准备、修改看板和真实巡检在只读比较之外。若方案里的预计文本或步骤与现有真实入口抵触，按原需求指出具体冲突，不把场景改弱或悄悄删掉。不要处理代理忙闲显示，另项调查。

写入仅四个实现/测试文件（`skills/teamsmith/scripts/lib/{common,pulse-actions}.sh`、`skills/teamsmith/tests/{pulse-nudge-key,smoke}.sh`）、工件 `tasks.md` 实施项及本人报告 `docs/team/reports/P524-dev.md`。按实施、原测试修订分别小步提交；只勾已完成的实施项，2.3 留给独立验收。保留所有规格正文。仅在本人工作树执行以下静态核对：

```bash
set -euo pipefail
export PATH="$HOME/.bun/bin:$PATH" TMPDIR=/var/tmp CI=1 OPENSPEC_TELEMETRY=0
for file in skills/teamsmith/scripts/lib/{common,pulse-actions}.sh skills/teamsmith/tests/{pulse-nudge-key,smoke}.sh; do
  bash -n "$file"
done
git diff --check 0e720133f5a253c67ee166ebd2887deecada87b3 HEAD
openspec validate scope-pending-to-task-table --type change --strict --no-interactive
```

报告说明删去的旧取行规则、保留的入口、替换的断言和实跑命令/退出值。作者不运行两项终端行为检查、旧版对照或整套测试；独立验证者将在固定干净检出按 2.1–2.3 执行。不得推送、合并、改正式规格、配置、待命、运行中的 Pulse 或其他项目。提交带 P524 与 `Agent: dev`，交回固定 SHA 和已知未测范围。

## 候选交回后的静态核对 · 仅修最后一个表头字段

`f1e90e296efa` 的 `task_table_row` 新定位循环用 `i<NF`，最后一格总被跳过；合法管道表头不写结尾竖线时，最后一格不是空字段。把状态或标题放在末格（例如 `| 编号 | 状态 | Agent | 分支 | 依赖 | 任务`）会无法确认任务表，违反已审「按名字定位，不要求整表宽度」；不改旧显示/旧列解析。只修新定位遍历使有无尾竖线等价，优先把原纯中文检查的该表头改为无尾竖线，带 ID 的新旧对照开始前恢复有尾竖线，旧、新程序的对照输入仍完全相同。不增加一次读取、测试模式或巡检拍。沿用原分支/会话和原静态命令，不运行产品验收；报告说明 `f1e90e29` 差异与新 SHA。其余范围不动。

## V215 首轮 FAIL · 只修一处中文用例的报告预期

候选 `643a5a0a`、报告 `efe77969`，首轮原生 FAIL 已留存。纯中文无尾竖线时，看板待办 `todo=1/blocked=1`、未读 4、P913 可派且无 P915 已实际证明；保留不改的旧报告查法仍计 P910/P911 两份待复验（旧查看路径无法用这张表的中文换序认出弃用状态）。纯中文一处调用 `pk_observer_pending chinese` 的期望改成 `reports=2,total=8` 和原文 `未读通知 4 · 待复验 2 · todo 1 · blocked 1 · 需 PM 处理`。不改候选产品、输入、后续带 ID 对照、只读性、任何第二条断言或正式工件。第三条失败是验证者自己的短前缀比较，已用首轮输出核清，不改候选来迎合。只运行现有静态检查，补本人报告、原会话小步提交；不运行读取、巡检或测试。
