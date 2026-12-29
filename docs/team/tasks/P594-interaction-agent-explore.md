---
id: P594
title: 调查独立交互 Agent 的消息往返和决定变更
agent: dev
deps: V265
category: analysis
phase: explore
change: -
specs: pm-lifecycle#PM liveness is proven, not inferred
deltas: -
branch: task/P594-interaction-agent-explore
---

先读 AGENTS、本人往来记录、OWNERSHIP、DECISIONS 的 D291/D330/D333、milestones/0.6.0.md 全文和 VISION 对应段。按 opsx-explore 静态调查，供后续同一调查者起草正式提案。D291 三项已定，用户仍可直接找 PM，不重开表决。分析以本任务分支起点为准；公开受控文件和 Git 对象只读。P576 仍待验，必要时只读 301fe4080 对应差异，不假设合入。

围绕里程碑原有五组场景，沿启动、分配模型及会话、收发与唤醒、用户答复、停机和重启追到实际代码与有关规格，给出最小可交付顺序和取舍。比较复用现有机制与确实还缺的能力，列清现有工具哪些依赖 PM / 执行者身份、是否会把交互角色误当执行者、哪些限制只能靠指引。用用户改意和一条迟到或重复消息说明如何分清讨论、授权、队列、实收、处理和实际结果；把两入口冲突、停止范围、不可撤回动作、忙碌或离线、无记忆时恢复以及不泄露个人信息的影响讲具体。不把消息送入队列说成对方已经收到，不把提示词说成强制隔离。给出冲突反例、现有实现证据、可验证办法、最少受影响的规格和代码、规模与独立开发界面。仅列真正改变用户体验或重大架构的待定点，附建议和后果。不要把建议当批准，不顺带做负责人、跨项目或配置迁移。优先减法。

只写 docs/team/reports/P594-dev.md，结论在前，引用固定版本及路径行号，无重复规划或第二套规格。不要改代码、指引、配置、OpenSpec、他人目录或真实状态，不读取个人会话、实际配置和凭据，不联网、启动团队或运行验收。检查本分支 git diff --check、git diff --cached --check、git diff --cached --name-only；报告暂存后与提交后各跑一次：
```bash
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
保留可重放的查证命令与退出结果。只做本地小提交，含 P594 和 Agent: dev，不合并、不推送。交回 PM 决定下一步，不提前建变更。
