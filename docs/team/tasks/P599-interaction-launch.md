---
id: P599
title: 独立对话的入口、首次选模和会话分离
agent: dev2
deps: P596,V268,V269
category: code
phase: apply
change: add-interaction-agent
specs: init-skill,pm-lifecycle,memory-and-deps
deltas: -
branch: task/P599-interaction-launch
---

按 D333、D336、D337 做已审的 tasks.md 1.1，不是再做方案。先读 AGENTS、本人线程、主检出 OWNERSHIP、reviews/add-interaction-agent-proposal.md 最终 ACCEPTED、reports/P594-dev.md 的实际入口与分工。本人任务分支按同源 worker 和 opsx-apply 核目录、状态、指令、所有工件及对应正式规格。开发起点应含 fa6853eb9，交互提案树 b049288667e3d73b0c8de66989c8abade8f3d147；启动工作以 design §1–2、Migration 和 1.1 为准，四项取舍按 D336。先交独立选模和设置的可核小提交，不等待规划指引验收。再做启动、当次身份和连接所需的接线、入口说明、替换用例，逐步提交。把 1.2 需复用的最小接口、文件和实际提交尽早一次告知 PM，别等全组交付；不另建一套会话或消息系统。

## Boundaries · 临时写权，仅限 1.1 对应段

- skills/teamsmith/scripts/team、scripts/lib/{cmd-config,cmd-project,cmd-bootstrap,cmd-watch,cmd-help,common}.sh、scripts/strings/{commands,help.zh,help.en}.tsv、templates/config.sh.tmpl、references/config.md（未写全路径的文件均在 skills/teamsmith/ 下）。按需新建 scripts/lib/cmd-chat.sh、scripts/chat-launch.mjs、extension/team-chat-launch.ts、templates/chat-prompt.md.tmpl 中确实需要的文件，只放启动、就绪与角色隔离，定向问答另交 1.2。能沿用现有实现就不另起模块。缺少必要接口时如实显示未接通，不能据窗口存活开放连接或让未限定工具的角色使用模型。不可凭指引假设已隔离。
- tests/config-cli.sh、tests/task-model-routing.sh、tests/lib/model-routing-{roles,expansion,boundary}.sh 的既有 A 样本。用双角色对照替代单角色检查，保留原语义，复用现有记录参数的替身，不加测试段、真实账号或产品自测。按实际差异写出可令断言失败的改坏方式，不在产品中放测试分支。新增独立入口的身份、权限检查是因为现有 PM 启动记录不能证明这是获准传送私人对话的独立实例。
- 仅本人 docs/team/reports/P599-dev2.md。**暂不改** P595 六份共用文件；等 PM 在本任务书追加交接后按实际合入版接剩余文字。openspec/changes/add-interaction-agent/tasks.md 仅在 1.1 全部完成时勾该项，回读原位并刷新进度。现在先交非重叠部分，未完成项留空。需要交接不阻止其余工作。
- 不碰正式规格、其他方案、现行配置、安装、真实项目或其他工作树；不改普通投递、派单、提醒、巡检、待命、控制台或 PM 既有续聊语义。不实现 1.2 及以后，绝不提前开放交办。超出文件、需改变现行行为或无法可靠区分身份时停受影响部分，告知 PM 具体反例。

本阶段检查替代全套。只在本人分支核静态、既有独立临时测试项目和记录型假程序，不运行真实 Pi/团队、容器、模型或网络，不读用户配置或凭据。先确认 A 实际只走测试用目录、私有 tmux 及假程序，否则停报，不转真实环境。命令按需要逐项，A 在完成相应部分后用 team_bg_run 串行各一次，保留输出；不得为重复确认再跑。
```bash
export OPENSPEC_TELEMETRY=0 TMPDIR=/var/tmp
openspec list --json
openspec status --change add-interaction-agent --json
openspec instructions apply --change add-interaction-agent --json
openspec validate add-interaction-agent --strict --no-interactive
git diff --check
git diff --cached --check
git diff --cached --name-only
# 改过的 shell 文件逐份 bash -n，新增 .mjs 用 node --check
bash skills/teamsmith/tests/config-cli.sh models shape completeness docs json
bash skills/teamsmith/tests/task-model-routing.sh --select init,config,pm,preview,machine
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
提交分开产品、测试、报告，含 P599、Agent: dev2。账本检查报告提交前和提交后各一次，后一次结果仅随通知。短报实际变更、接口、命令尾与退出码、尚未覆盖及移交条件，不能把替身说成实际连接；缺交接用 PARTIAL / BLOCKED: 留下一步。失败留原件，查明原因再交 PM，不盲重跑。功能实证非作者另验。仅本地，不合并、不推送。
