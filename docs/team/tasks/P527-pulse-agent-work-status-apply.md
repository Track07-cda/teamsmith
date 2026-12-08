---
id: P527
title: 实现 Pulse 代理忙闲与后台作业分开显示
agent: dev
deps: P526,V216
category: code
phase: opsx-apply
change: pulse-agent-work-status
specs: panel
deltas: -
branch: task/P527-pulse-agent-work-status-apply
---

# P527 · 实施已审的代理工作状态显示

用户已明确授权实施。接受记录 `docs/team/reviews/pulse-agent-work-status-proposal.md`，方案 `db63a2233568`、独立审阅 `7e3d338ece0f` 已在基线 `092488c1eb17765faab8fe9c7e6627426dd93104`；D275、D277/D278。读 AGENTS、本人线程、OWNERSHIP，运行 `openspec status --change pulse-agent-work-status --json` 与 `openspec instructions apply --change pulse-agent-work-status --json`，按返回路径读四份工件和现行 panel 正式说明。OpenSpec 任务工件是唯一行为约定；不得写已批准的方案、设计、新旧规格。发现方案和真实 Pi 接口抵触，把可核源码、后果、最小改法记为 BLOCKED，不擅自改规格、压弱验证或猜状态。

实施 1.1–1.3、2.1–2.3，分开提交可核的进程/作业读数、界面与私有复现。按已审设计复用 Pi 事件、同一会话与进程证明、后台作业来源和现有代理数据读取；既有机器进程状态、启动与恢复、传递、待命、通知、容量和作业控制保持不变。为了取得显示数据不在读取时建目录，不加守护进程、心跳、历史、配置或产品测试入口。不动刷新间隔。真实独立验证 2.4 和验收方签收由 PM 另派；不要自行标通过，不用命令退出或静态读代码冒充可见行为。最终英文保留短词、不用单字母；最窄先省图标，退出、死因和任务优先。

验收/回执：
- 按工件 1.3 用本仓 `bash skills/teamsmith/scripts/panel/build.sh` 重建实际提交的 bundle；用既定依赖和 panel 既有类型检查；记录精确命令、退出值。不得修改依赖版本或安装全局包。
- 按 2.1/2.2 替换受影响的现有断言、保留原覆盖，故意改坏一处只能在私有副本。有授权的实测仅 `TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --select 13c,26,28,41 </dev/null`（含原前置）和一次 `bash skills/teamsmith/tests/team-bg-stop.sh`，同一时间只跑一个；经现有锁与后台作业收割，保留完整输出在 `/var/tmp`。若失败先报告实际失败点及原件，不擅自反复跑、加范围或改先前已经通过的无关断言。
- 2.3 只把 `--select=work-status` 接入原测试入口。原有提醒或恢复套件用原选择和默认选择执行时，不能选进新用例或改变既有汇总。实际真 Pi 回放 2.4 留给另一席在固定独立检出只执行一次；所有计划之内的进程终止、分支标记和状态写入仅在私有运行环境，不碰实际团队，不访问外部模型。按现有仓库发布政策的真实本地 PM 检查若涉及发布，另在发布前记录，不能用发布或别的项目试代替。
- 用锁定工具执行单变更严格校验 `openspec validate pulse-agent-work-status --type change --strict --no-interactive`、`bash skills/teamsmith/tests/spec-refs.sh --check`、`git diff --check` 和本仓账本隐私检查。不跑全库严格或完整产品套件。只勾自己完成且有证据的条目，不抢勾验证、合并或发布。不改看板、不重启当前 Pulse/PM、不访问或改动其他项目、不推送。

报告 `docs/team/reports/P527-dev.md`：先答交付范围、行为、限制及缺口；附完整记录路径、使用的 Pi 版本、选段/跳过的边界、正反证据、候选提交、分支状态。可验证的步骤分别本地提交（P527 与 `Agent: dev`）。若无法在约定边界内完成，不改其它人的文件，明示 BLOCKED 待 PM 处置。

## 首轮选段失败：只修新快照入口

`6df0f2da0e5c` 首轮选段 1011/1；§13c 74/0、§26 156/0、§41 121/0，§28-c 子脚本 58/5；总记录已留，子失败详情与帧未保留。新增 `work` 矩阵调用 `--print`；这个出口不按 zh/en 画实际 TUI 布局。只更正 `panel-snapshots.sh` 中新增比较，让它使用本脚本原有的 `--snapshot` 与去色处理；仍须核真实 `59/100/120` 的中英文、状态和独立作业、59 会话值及宽屏原任务/退出原因。不能更改产品、缩小断言或增加用例；若正确入口暴露真实产品错，保留原件、停止，不顺手修其它处。收完原允的一次独立作业停止检查与静态检查，保存状态及原失败；不要重跑选段、快照行为或真 Pi。小步本地提交候选，补本人报告；等独立验收实测。

## V217 首轮只修真实回放的启动参数记录

V217 `39ac775d` 首轮正式 FAIL，产品与旧候选相同；初始 Pi 事件、实际 SID、同 PID/pane 和初始 `idle` 已见。停止于 `remind-tool-real.mjs` §workStatusReplay 的 `launch`：Pi 启动后 `/proc/<pid>/cmdline` 只剩标题 `pi` 与空字段，不是原参数。仅改既有测试该启动段：在同一个私有启动 shell、紧邻真正 `exec` 记录**实际已展开参数**（不另拼一份预计参数），命令和回执从同一 argv 得出；与先前的 PID/进程启动刻度、pane 和 Pi 实际上下文 SID 交叉核验。原进程和替代进程分别确认是否带 `-e team-bg.ts`，不能直接删除检查、只比自身手写模板、记录外部环境变量或更改真实应用。只修 `remind-tool-real.mjs` 这一段及本人报告；不改产品、规格、测试其余阶段或命令，不重跑源套件、真 Pi 或其它行为。只做语法、差异；首轮原件在 `.pi/team/state/evidence/P527/verify-round1/`。任务书去名只由 PM 在验证检出补，不修改本席原始分支记录。

## V217 二轮只修同一目标行的画面等待

`a7340c48`、报告 `fb0cc199`，原件在 `.pi/team/state/evidence/P527/verify-round2/`。真实 Pi 启动、初始三张画面、真实工具后读取忙且后台 1 都已见。两张 Busy 帧逐字节同一；新请求已经开始，但还没有返回，测试初次满足只含 Busy 的查找就退出，作业数断言立刻失败。本轮只修 `remind-tool-real.mjs` 既有 `panelRow` 的等待：在已有时限内等待同一目标代理行的**状态、作业数和当前标记**共同匹配，再执行原精确断言；至少要拒绝留存的只有 Busy、无作业数旧帧。一起核这个帮助函数的所有现用调用，不能把旁边行或仅标题的字样算到该代理身上。A/B 的请求、返回、脏标记和采纳先后，F 的失败条件，原读数及停止都不能变；不能修改刷新频率、增加固定 sleep、重复按 r、减少断言、读 JSON 当画面、改产品或另造帮手框架。只允许作者静态检查和把原二轮旧帧用于只读比对，不运行行为、真 Pi 或选段。原分支提交修正与本人报告，PM 再固定给原验证者。

## V217 三轮只修私有模型对重载通知的答复

候选 `1edc6776`、报告 `e208ace6`；原件在 `.pi/team/state/evidence/P527/verify-round3/`。真实终端已出现 `Busy · Background jobs 1` 和 Escape 后 `Idle · Background jobs 1`。重载撤回旧记录，同 SID 新实例收到原有 `[teamsmith-reloaded]`，真的开始新请求、显示忙；测试却把第三条响应留给忙时退出，又立即要求空闲。只改 `remind-tool-real.mjs` 私有 `workStatusReplay`：按当前请求最末的实际输入区分重载通知与后续退出场景，不按第几次请求抢占答复。不关闭正常通知，看到新实例及通知的真实请求和结算后才检查空闲与作业数；后续实际退出场景仍独立扣住其响应。静态通读 `/reload`、`/new`、`/resume` 到退出的请求归属，用原件说明不会把历史消息认成当前请求；不为假想后续问题改其它断言或加时限、轮询、固定等待。不改产品、A/B/F、作业控制、验收顺序或原授权；作者只做静态检查和读取原件，不重跑真 Pi、选段或其它行为。修正及本人报告提交本任务分支。
