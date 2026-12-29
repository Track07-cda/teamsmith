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

12-29 19:25 UTC · P595 已在 b00b04843 通过合入复核，替代下文共用文件暂缓条款。原人原分支原会话，在当前独立检查结束且工作树干净后接入固定 dev 基准。PM 核 d452ff76c 与该提交无冲突；若你已有后续本任务提交，先核相对 d452ff76c 增量未碰下列三份说明、无额外路径，重算合并树。只在本人分支照下列命令，冲突/身份不符即停，不手调、不变基、不碰 dev。
```bash
test "$(git branch --show-current)" = task/P599-interaction-launch
git merge-base --is-ancestor d452ff76c6033078c3af91417c8f1ececffd7a77 HEAD
test -z "$(git status --porcelain)"
merged_tree=$(git merge-tree --write-tree HEAD b00b0484314093e5c25a60a72f89c8f5ee186d56)
git merge --no-ff -m 'chore(P599): use the verified planning guidance for the entry handoff' -m 'Agent: dev2' b00b0484314093e5c25a60a72f89c8f5ee186d56
test "$(git rev-parse 'HEAD^{tree}')" = "$merged_tree"
```
仅接 skills/teamsmith/SKILL.md 的命令表、skills/teamsmith-init/SKILL.md 的 Handoff 段及其 templates/bootstrap-prompt.md.tmpl 的交接说明。沿原语种和篇幅，首用页保持不超过 99 行。不复制设计，不动规划文字、PM 模板、工作流、路线图、工作者或设置页。按真实可用情况写，不宣传未验证的连接和交办。核 git diff、wc -l skills/teamsmith-init/SKILL.md 和原范围静态检查；A 通过且不受影响时复用，不重跑。不要提前结束问答部分的交接，若需状态显示或工具接线补改，等 PM 给固定 1.2 版本。仅 1.1 全部实施且核回原文后可勾 1.1；独立验收另行，1.2 不勾。

12-29 19:18 UTC · 同一任务接帮助和设置检查。原 A 样本允许用本次临时根内独立 HOME、TMUX_TMPDIR、去除继承的 TMUX/TMUX_PANE 等实现原要求；原用户环境不动。仅补 tests/help-surface.sh 既有命令表与检查内 chat 一项、tests/routes.sh 已有模型检查扩为 PM/交互对照。在这两处复用原来的假程序与现有样本，不能把 up 或只读预览当成真正的 chat 启动，不把普通 tmux 调用当作启动证据，不放松原声明、删命令或增测试段。help-surface.sh:434,972,1167 及 routes.sh:474–535 是现有逐命令声明对照，实际行为必须由外部观察，不能由产品自证。无可靠隔离时只停相应检查并报告。
- 正式跑带全部命令的 help-surface claims、routes promises 留给隔离后的非作者，不在本机跑。你负责静态 bash -n 和原 A；若查看原样本不能确认安全，留给独立核验。未跑不报通过。
- 已收 b755c78db/0849b0875 接口。保留问答未接通的实际提示；1.2 临时约定为同源扩展，交互侧仅 team_chat_ask 与 team_chat_pending，两端按实际加载结果核验，未加载须无工具。你负责启动侧和定向工具名单；问答作者另写 team-chat-exchange.ts，双方不要并写。特别核 session_start 与 input 两次检查，不能因合法问答工具存在而一律停用，也不允许其他工具；未证明身份时不得转发输入或宣称连接。交办不在本轮。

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
