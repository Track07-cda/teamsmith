---
id: P596
title: 设计独立交互 Agent 与 PM 协作的首轮方案
agent: dev
deps: P594
category: analysis
phase: propose
change: add-interaction-agent
specs: pm-lifecycle,init-skill,memory-and-deps,notify-and-inbox,dispatch
deltas: pm-lifecycle,init-skill,memory-and-deps,notify-and-inbox,dispatch
branch: task/P596-interaction-agent-proposal
---

12-29 18:43 UTC · 按 D336 第四项原意定点澄清。原人原会话、原分支从 eaee70346 继续，先读主检出 reviews/add-interaction-agent-proposal.md 末条及 git show 321f177b0:docs/team/reports/V269-dev-bob.md 第 15–21 行。只修正“已经获准但还没实际把工作交出去时，暂停先登记”这段顺序；和已经交出但不知是否开始的情形对照。最小改动限本提案 proposal、design、specs/dispatch/spec.md、tasks.md 现有场景及本人报告。要求说明如何排定先后，不把已获准、准备中或窗口存在当实际交出，也不能把是否已发不清当成没发。沿原机制，不发明新确认、不跨等待持锁、不改变普通派单语义。若现有设计无法成立先报，不作新产品选择。

保留全部历史记录，方案和报告分笔本地提交。沿 18:25 静态限制，增量基线 eaee70346，仅单项严格校验、增量差异及固定账本检查；报告用行号和结果简记。不得运行产品、模型或实验，不推送合并，交原审阅者只核此处。

12-29 18:25 UTC · 用户已决定 ABAA。仍由原人原会话在原分支从 47bd33246 继续。只按主检出 DECISIONS D336、milestones/0.6.0.md 和 reviews/add-interaction-agent-proposal.md 最新条修订受影响处。对照 4a55200d7:docs/team/reports/V268-dev-bob.md:76–89。重点消除 memory-and-deps 对“第一次”的歧义，核查 design:50、73、129 起及相邻规格、任务中的 PM 模型初值、首用、私人对话服务许可和普通提交不能辨认时的处理。不预选 PM 的模型，不把单独选择误写成不能选同款模型；不得要求建队或直达 PM 时先选交互模型。专用发送已是同入口获准的备选，不代表已证明来源；正常提交已发出后不得再自动重发一次。仍须验证实施可行性，不以指引冒充实际效果。不重议四项决定、不作模型比较或另设架构。

仅改已授权的在途提案及本人报告。按 10:14 条的静态限制及检查执行，增量基线改为 47bd33246，不重跑未受影响检查；简报只追加决定所涉改动、固定证据及未验项，方案、报告分笔本地提交。不得实施、实验、访问运行环境、推送或合并。交 PM 给非作者复核。

12-29 10:14 UTC · 首稿退修，仍只做提案。原作者原分支、原会话从 fd0be3374 继续，先读主检出 docs/team/reviews/add-interaction-agent-proposal.md 和 git show 336a9752d:docs/team/reports/V268-dev-bob.md 全文，按其中 1–4 项逐一处理。特别核实 cmd-draft.sh 的命令路径也标为 human，不能仅看标签；不以“全部先停”掩盖无法辨明对象，不改变人从原入口交办的既定权利。把首次能做什么、已有 PM 未连接、已保存模型与实际运行模型不同的选择说清楚，列为建议而非裁决。能合并的说明和重复准备就合并，不把设计扩成审批系统。

仅在已授权的原提案范围和本人报告内修改；复用既有场景和任务，说明若需额外产品或重大架构选择将在哪一步停下。若确需变更现行人工草稿或普通派单的既有规定，说明理由交 PM，不改正式规格或扩写其他能力。原报告保留，追加四项位置、前后影响、检查原件定位和未定项，勿抄审阅正文。沿原静态限制，小步本地提交；使用现有 PATH="$HOME/.bun/bin:$PATH"、关闭遥测，只核此次修改的变更状态与单项严格校验、git diff --check fd0be3374 HEAD、暂存范围和差异、固定账本提交前后检查。不得实施、实验、运行产品或模型；交原审阅者复审。

先读 AGENTS、本人往来记录、OWNERSHIP、D291/D330/D333/D334、milestones/0.6.0.md、P594 报告与 PM 审查。沿用原调查，只提案，依 openspec-propose 在本分支生成 add-interaction-agent 的 proposal、design、必要规格变更与 tasks。先核 openspec list --json 和 context --json、在途变更及实际代码。不能取得阶段页时按 skills/teamsmith/references/openspec.md 的明确替代流程。上列五处为写入上限，不为凑数扩改；已有职责优先复用，确需额外规格先交 PM。仅写 openspec/changes/add-interaction-agent/ 与 docs/team/reports/P596-dev.md，正式规格、现有变更与产品均不得改。

五组场景、既定分工和范围以原计划、D291 与 D334 为准。不把调查建议当批准设计。先讲清用户从首次进入到交办、改意、恢复时实际看到什么，用一幅图和一个跨入口的具体往返说明。区分当前代码能证明、需新增、只能靠角色遵循和无法保证的事。入口忙时的用户输入与工具投递能否区分、停止与动作先后如何成立、如何避免一条旧指令被当新授权，给出可核来源与反例，不能假定做得到。把尚需产品或重大架构裁决的点单列为建议、替代与影响。找不到依据时不编造，不把未证明的能力当运行前提。不要为此建通用审批、全量复制会话、新服务或第二份正式决定。交代与其他在途方案的文件顺序、最小可分工范围和各步独立核验方式；核对现有入口和重启、旧配置、私有资料、首单不加题。新增检查优先替换已有检查，无法替换时说明为何产品本身不能承担。仅设计验收，不执行产品或另写测试。

只读受控仓库资料、固定 Git 对象及本地 OpenSpec 工件命令。不得访问其他项目、真实配置、私人会话、验收原件、凭据或网络；不启动产品、团队、模型、容器或全套测试，不改已有安装。静态检查按阶段执行：
```bash
export OPENSPEC_TELEMETRY=0
openspec list --json
openspec context --json
# 按阶段创建变更、读取工件指令、逐步交付
openspec status --change add-interaction-agent
openspec validate add-interaction-agent --strict
git diff --check
git diff --cached --check
git diff --cached --name-only
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
按可核工作分笔提交，含 P596 和 Agent: dev，报告只列建议、待定、证据及未验边界，不复写方案。记录实际输出和退出码，未执行的不预写；提交前和报告提交后分别做账本检查，最后一次结果从通知送回。只交本地分支，不推送合并。完成交 PM 安排非作者审阅，不进入实施。
