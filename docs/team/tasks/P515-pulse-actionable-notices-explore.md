---
id: P515
title: 查明哪些任务变化值得 Pulse 提醒 PM
agent: dev2
deps: A22
category: analysis
phase: opsx-explore
change: pulse-actionable-notices
specs: watchdog,board-and-status
deltas: -
branch: task/P515-pulse-actionable-notices-explore
---

# P515 · 普通巡检的十种情况，先查真实来源

用户已要求开工，方向见 D273。标签的精确权重已交付，不重做。此单只调查：能否用已有记录让运行中 PM 收到「哪件事变了、下一步归谁」，而不是一行全团队的未读数。唯一写入是自己工作树的 `docs/team/reports/P515-dev2.md`；不建 change、不写实现或并行规格表。

按以下十种情况逐一核实：①未开工且前置条件齐全（可派任务开关）；②有人在处理或后台仍在跑；③新的已提交交付尚未安排独立验证；④有对应版本的验证结论等接收；⑤作业已结束无人收取或没有应交报告；⑥验证后所涉代码又变了，不含纯报告、账本变动；⑦未交付且无后台继续的意外中断；⑧新增阻塞、明确等人决定、阻塞解除且下一步归 PM；⑨给 PM 的新直接来信或有效会议请求；⑩已处理、关闭、放弃或重新打开。每行用现有来源/字段、负责人、什么事实有别于上一次、报或不报、给谁的下一步来回答；能报的给简短普通英文及可读原件入口。不能可靠区分的标明缺什么，给出不猜的最小处理，不把“未读/进程存在/超时/退出 0”当作有待办、工作完成或批准。不是让你从聊天自动提取结论。

从 `scripts/lib/common.sh` 的 `team_pending_{counts,text,nudge_key}`、`team_nudge`、`cmd-watch.sh:team_watch_once/team_panel_pending_counts_fast` 和 `cmd-status.sh:team_cmd_digest/team_report_primary_candidates/team_report_pending_action` 两端追；按需读 `cmd-bg.sh`、交付/验收记录、消息、会议和异常退出各自的生产者。路径相对 `skills/teamsmith/`。区分同一个结果的直接通知与普通巡检、生成记录与真实送达；两者不能靠清空已读或更改已有投递来去重。用本仓已经关闭的 A22（同一次中断、之后新交付、人工及自动清理回执）和一例真实的补交新候选/后台正常运行对照。不写示例到活看板、不把私有通知正文放进公开报告。

对比现行 watchdog 的 pending/rate limit/standby/death 相关原文和所用测试，点名该替换与该保留的位置。给出一个最小推荐接入点，使巡检和 digest 对“等 PM 处理什么”共用判断，保留原统计供人查看。查 `scripts/task-labels.mjs` 的精确加总和稳定排序，说明仅给可推进任务排序、无标签照报、改颜色/权重不单独唤醒，不能用浮点重算。说明新交付替换旧交付（哪怕数量不变）、旧事项从多件中消失、待命后恢复、排序变化怎样不重复报；区分有显式责任人的新请求和单纯等人回复。不要增加第二份任务状态、常驻服务或额外权限；若记录根本不支持，要指出边界而非虚构信号。保持 PM 停机恢复、定时提醒、直接投递、异常回执、待命与授权原样。

只给足以推翻误判的最少定点验证方向和可替换的旧检查，不新增整套检查、不执行验收、不操作当前 Pulse、其他项目、账号或远端。交一份有来源定位、能供独立审阅的报告；短检查 `git diff --cached --check` 和 `TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"`，记录实际结果，本地提交带 P515 和 `Agent: dev2`。不推送或合并。
