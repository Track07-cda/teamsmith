---
id: P600
title: 在独立对话中向 PM 查询项目事实并接收答复
agent: dev3
deps: P596,V268,V269
category: code
phase: apply
change: add-interaction-agent
specs: pm-lifecycle,notify-and-inbox,memory-and-deps
deltas: -
branch: task/P600-interaction-questions
---

12-30 05:42 UTC · 首笔 cf096ddef 已收到，继续同一实现，不重做已交部分。对照新版 design:44,65,72,76，核 Q:65,267–289 的正文返回：`sameConversation` 目前只约束 witness，角色、来源与模型相同不能单独证明会话相同或交接完成。查此前问题时，区分同一真实会话续开与新 PM 尚未核交接；后者只能待核，不交旧题和答复正文或补写。核对现有上游判断是否已覆盖，若有请给依据，若无按原范围一起补；沿原 S25d 样本。说明模型去向无法确认时的影响边界，勿影响未采用问答的普通 PM。服务许可与诊断未证明部分仍留待核，不拓宽到通用交接或模型路由。

12-30 05:39 UTC · **恢复 1.2 的问答实施。** 用户选 B，P602 已复审、PM 接受并合入 dev。原人原会话从 52c0e32bec933f3fd5c2753748534e1b80283b13 接续，不合入其他分支。只读主检出最新本任务与 OWNERSHIP。按已定修订取代下文 C1/C3 中“原 PM 后续上下文不得含必要内容”的限制；其余已交部分和授权边界不变。本人任务分支仍是旧方案，必须用以下固定版本核受影响五件及相邻上下文，不以旧副本作准：
```bash
p=242e36766d0e1f3eaf268e42f06bb07f1d7211b8
git rev-parse HEAD "$p:openspec/changes/add-interaction-agent"  # 52c0e32be… / 3982f635584e39851eab11d5720c7825194f7119
git show "$p:docs/team/DECISIONS.md" | tail -7
git show "$p:docs/team/reviews/add-interaction-agent-proposal.md" | tail -12
git show "$p:docs/team/reports/V272-dev-bob.md" | tail -24
git diff afaf91f50 "$p" -- openspec/changes/add-interaction-agent
```

- 先交当前 PM 在原对话接题、按题只读核实必要原题与证据的最小可审修改，再处理原号补答；遵循新版 design:55,63–82 及两份修订场景。核真实调用关系，列表仍只给必要状态，按原件和尝试核实才可供当前 PM 查阅；查题不触发投递或复查。区分本次对话里的最新明确选择、项目正式记录和实际产出。不得把提问当指令、不读取对端历史、不另开会话、不拓宽资料或服务许可、不改普通消息发布规则。对照启动侧固定 3068272d8。重试、工具后续、普通输入插入时分别核实内部回复身份，普通用户回复不得误判；涉及另一端的最小配合及时报 PM。
- 已存答案、有本次可核确认结果但未存答复、结果无据三种情况按修订处理。只能补已核实的缺失部分，不许用任意工具文字或助手条目当已查完的证明，不加第二套存储、重试或调查。若某种确认在现有接口确实不可能，给出最小反例与缺的证据，不伪造可用，不阻碍其余可交部分。
- 仅 Q、E 两个原模块、既有 S25d 样本和本人报告。动现有例证并保留能揭露原错误的对照，不加检查段。不要动共用启动、普通工具和 Pi。P599 并行查诊断范围。沿原提交和名单纪律，按产品、样本、报告分笔提交；基准改为 52c0e32be，跑修改文件适用的原静态语法及差异检查。新版方案已由 V272 在独立检出严格核过，不跑旧方案检查。勿跑 B、真实模型、容器或整套，不改清单、不开放交办。首笔就告知提交及需交接处，原人独立复核另派。

12-29 20:26 UTC · 已核 C2 首笔 041782ab4，C3 按 20:25 交接继续。指纹仅证明原件匹配，不能单独证明 PM 已知道原题、查完或已回答。证据不足保留待核；若仍缺只看必要原文或只补答的安全入口，明确记未解决，交 C1 一并判断。不另建库，不从普通工具尝试猜测结论。

12-29 20:23 UTC · [V272 第二轮](../reports/V272-dev-bob.md#L89) d9038cf5c9d912fb81f572a83d6f6053d0604320:89–97。原分支从 3b4e0ab2e0b2dc369b763dbaa68e849b81c35594 接 C2、C3，不处理启动或关键回复。C1 由 dev2 只读查可行边界，**本轮不授权改写普通历史、普通工具或 Pi**。按设计 §2–3、notify-and-inbox 的两条问答场景保持同一原件、答复和来源；旧版、报告和独立副本留存。

- C2 先单交。核 Q:105–116,289–315 及双向调用。两次检查之间变忙、进入待命、失去连接时，若能确认根本没交出，就让同一事项保留待发，恢复正常条件后能接上；若确已调用、交出与否不明或中断无证，仍按未知查原件，不自动重投。并发中不得回退另一方已认领、已答或已显示的状态。只修这一差异，不加轮询、第二套队列或重试。
- C3 按 Q:258–285、E:248–259 和原件追到恢复入口。沿用同一原编号、最近尝试和原有受限接口，**核对不等于同意再次投递**。在不重复调查前提下确认哪些证据已存、尚缺什么；有结果时只补回告，未处理才续办，不能用另起一次模型调查来查看原题。无可核结果就留未明，不把工具尝试或推测当结论。不要把原题、内部答复或读到的材料塞入普通 PM 工具结果、提示、日志、界面或新一轮普通请求；不读对端历史，不改交互侧两项工具上限。若需 C1 的配合，先交不依赖部分，明确缺口与最小接口给 PM，勿自行放宽权限、开通新会话或另建存储。不要扩大到通用重启交接。
- 只在原问答两模块、既有 S25d 样本及本人报告。对照明确未发与已发未证、核原件前后投递次数、已答不重问，保留旧断言、不开新段。分问题先交产品再交样本与报告；原静态命令及名单检查照旧，差异改用 `git diff --check 3b4e0ab2e HEAD`，勿重复未改部分。只在本人报告末尾按证据追加，不跑 B、实际 Pi、模型、容器或整套，不勾清单。启动侧只读对照 e9e3518f3，非作者核验另行安排。

12-29 20:07 UTC · V272 F6 按你报的 pi.events 同步配合处理。只在本任务收发扩展中接 teamsmith.chat.protect 的发起，另一端只由 dev2 按 P599 20:07 接；不改普通关键回复规则。对端参数 {sessionId, attempt, accept} 不带正文；每次实际请求重核为唯一匹配的内部问答、当次会话与原始尝试、无普通输入混入，获同步确认后才给本次所需内容。未确认、切换、旧程序、混合或结果不明均不交正文，保持可查，不能借一次同意影响后续用户消息或再次发送。收发端必须核当前来源与对端实际支持，不能把旧登记当能力；无问答的正常 PM 不受影响。不要向任何通知附加私人原文。若必须改变通用发布或普通工作方式，停这部分交 PM。原窗口启动方代码 4c6dfdb5f47d4e2a8cdbdea61e1dc6fd5b3c5352，可只读对照。保留原有 S25d 界限，普通入口与内部问答交错的实际效果另由非作者验；其余修订继续。

12-29 20:03 UTC · F5 按你与 dev2 已报的原窗口补查方案交接，启动侧由 dev2 另做。你在同源 scripts/chat-exchange.mjs 提供同步 `readAnswers(proof)` 返回 `{text, confirm}`，text 只含可向用户展示的内容，confirm() 只确认本次实际输出的对应版本，失败可再查。读取和确认分别核当次身份、来源和原问题。未连接时不新问，不能用此替代正常自动答复。不改原有交互工具数量。三句状态按原报，接口完成后交具体提交。启动对照 72bdfc528，身份与前一版变化仅见 `git diff bfcd6dcfb 72bdfc528 -- skills/teamsmith/scripts/chat-launch.mjs`，保存后已核实配置真实位置和有效选择。
F6 只限本模块的用途控制。普通 PM 能查项目，不要求改成无工具；不得把私人历史路径当作查询资料。若本轮无法可靠区分 PM 的正常用户答复和内部问答，留定向工作待核，不让私人正文进普通通知或关键回复，不以冻结普通用户入口代替。先交可做的部分并给 PM 实际 Pi 事件和最小配合点，不擅改 team-reply 或全局权限；待命沿原语义，不声称能消除尚未核实的竞争。

12-29 19:59 UTC · [V272 首轮](../reports/V272-dev-bob.md) 9fe4a5bf26bf5059409a168fc407870042b67060:23–35 退修。原分支、同一会话从 9d2fe5ab295e631950bd820691765c063fb0804a 继续。旧候选与报告保留。下文启动对照提交改为 bfcd6dcfb2821d6f3be38d8b1614a5e447f9cbbe，树 ff24e702ccd480a4d828b4b754ad48d79a806207，按原 git show 命令读代码，报告仍参考首稿；不合并、不抄实现。按 design §1–3、tasks 1.2、首轮报告及以下分工一次处理。第一笔先交目录与两端来源，再修未结与恢复，测试、报告分提交。早告知 PM 原窗提示、查回或启动接口须配合的最小差异，以便启动作者并行，别等整批结束。

- F2、F3、W2：按 f99606dc5 的 identity.directory、identity.sessions 和 last.json 分别核实际位置，不用 sessions 父目录反推。两端在同一个已采用的项目对接，正常链接可用，未采用的 PM 不建目录、不写入、不加工具。已失效、换来源或换分支后未核实的连接不能沿用旧确认；陈旧来源的内容不能经查询给新来源。勿改通用路径、工作流、Pi 或现用配置，不因普通设置调整一律断开。
- F1、F4、F5、W1、W3：原件与原编号贯穿。按设计区分实际进入会话、退出后可找回、已回答和原窗输出。message_start 单独不能证明后面三者。核当前未处理的原问题、当前尝试及已保存答复；结果不明先对原件，不盲重发，也不让同一实例无法继续。已答未见可从原窗找回，不让 PM 再查一次。优先复用原两项交互工具和已有状态通路，不在屏幕显示内部消息或要求输入内部编号。核实际投递点与待命、首次创建失败、失效和竞争时的行为。不要造第二个收件箱、常驻服务、重试循环或一套新流程。
- F6：通知只提示有事，按编号取当次获准的必要内容。不要在自定义通知正文、详情或普通收件中夹带问答原文。核 PM 实际得到的内容、可调用操作和关键回复去向，不能靠隐藏显示、提示词或模拟事件证明隔离。区分获准向 PM 分享的事实问题与私人讨论，后者不交 PM，也不允许 PM 读私人历史。语义判断归独立实测，不承诺程序能识别全部私人理由。不改普通 PM 对话、公开回复规则、共享写入器、通用工具、读写权限或 Pi。若必须改其他模块或既有规则，先报具体触发、证据和最小交接，只停受影响处，继续其余修正。
- F7：沿用 B 的 S25d，不减少原普通收件与错对象断言，优先让现有样本能识别实际接线缺失。没有固定合成版不能证明的部分留给非作者，别额外造替身或扩大测试。其余边界、静态命令、报告和原件保留按下文，另核 `git diff --check 9d2fe5ab2 HEAD`。报告只追加，逐项列位置、证据和未验；当前不跑 B、不启动 Pi 或模型、不勾 1.2、不交办。

仅做 tasks.md **1.2** 的独立收发、定向指引和 B 的既有用例调整。1.1 正独立核验，未证明的能力不能当作已生效。先交可单独审阅的问答小提交，不等发布，不改 1.1，不启用交办。
先读 AGENTS.md、本人线程、主检出最新 OWNERSHIP、D333/D336/D337 及 reviews/add-interaction-agent-proposal.md 的 ACCEPTED 结论。按同源 worker 和对应阶段指引，核项目、状态、指令、全部工件及相关正式条款：
```bash
export TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"
openspec list --json
openspec status --change add-interaction-agent --json
openspec instructions apply --change add-interaction-agent --json
```

在本人从 dev 建立的分支开发。应含 b00b04843，原变更目录树 b049288667e3d73b0c8de66989c8abade8f3d147。按 design §1–3、Migration、P594 调查和下列**固定接口**核实，不读浮动分支、不合入 P599、不自行复制启动代码。PM 另备合成版本交接；没有该版本时可以先做独立实现，不能声称已接通。
```bash
c=2e71b1821ee491805f4ea180850d10233683e15e
git rev-parse "$c^{tree}" HEAD:openspec/changes/add-interaction-agent
git show "$c:docs/team/reports/P599-dev2.md"
git show "$c:skills/teamsmith/extension/team-chat-launch.ts"
git show "$c:skills/teamsmith/scripts/chat-launch.mjs"
git diff b00b04843 "$c" -- skills/teamsmith/scripts/lib/common.sh skills/teamsmith/templates/chat-prompt.md.tmpl
```
P599 树 8cd765111faa68ed0e9629dd778624cf515b9178。交互侧已有 resolveInteractionIdentity(pi, ctx)；启动方只认同源 team-chat-exchange.ts 的 team_chat_ask、team_chat_pending。PM 侧看 scripts/reply-capture.mjs:625 的 resolvePMIdentity 及调用处，按实际接口，不把 PM 在跑当作连接。普通 inbox、提醒、待命、关键回复和 worker 均不移作问答。与启动、状态显示、输入时重新核对、响应到屏幕有关的接线缺口，尽早把**固定提交、必要参数和反例**交 PM，由原启动作者补齐，不并写。

限 skills/teamsmith/extension/team-chat-exchange.ts，确需两端共用的纯收发逻辑可放 skills/teamsmith/scripts/chat-exchange.mjs。指引限本扩展定向作用的部分；若要改模板，先交具体位置。用现有 tests/team-inbox-watch-harness.mjs 的消息样本改做双向对照，保留原普通收件断言和外层可见的检查名；不增测试段、不改 smoke.sh、无新增产品自测。定向身份和实收判断不可省：普通收件预览不证明哪个实际会话收到这条问题或答复。若原样本不能兼顾，列出可替换样本和缺口给 PM，先交其余代码。不得动其他文件、正式规格、配置、派单、草稿、旧消息路径；不做 1.3 及以后。进度 1.2 待固定接线与实际核对后另行交接，本轮不写共用 tasks.md。

先在本人分支只做静态检查，替代全套。B 依赖启动作者的定向加载和完整测试副本，留合成后由 PM 安排；第一、三组由非作者隔离验收。不得在宿主启动团队、跑套件、真实 Pi、模型或联网。
```bash
git diff --check
openspec validate add-interaction-agent --strict --no-interactive
node --check skills/teamsmith/tests/team-inbox-watch-harness.mjs
# 若创建了下列共用文件
node --check skills/teamsmith/scripts/chat-exchange.mjs
```
报告 docs/team/reports/P600-dev3.md；产品、现有测试、报告分提交，含 P600 与 Agent: dev3。注明原反例怎么证伪、没有动哪些旧入口以及尚需接线处，未集成时只报部分完成。
只在本人工作树、小步提交，提交前核 `pwd`、`git branch --show-current`、`git diff --cached --check` 和 `git diff --cached --name-only`。报告提交前后分别执行：
```bash
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
后一次结果只随通知，不预写。短报结论先行，附实际命令、版本、行号、退出码、关键输出和未验事项。失败保留原件，查因，缺权限或证据写 BLOCKED: 并通知 PM，别默跳或盲重跑。长命令用 team_bg_run 后结束当轮。只在本地，不推送、不改在用项目配置、安装或会话，不接触凭据或其他人的工作树。
