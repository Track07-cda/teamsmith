# P601 · 同一个 PM 能否单独查证和补答

agent: dev · status: EXPLORED · 2026-12-29 UTC · `task/P601-interaction-question-recovery` · local

**有可行的接口组合，未证明实际效果。** 建议用 PM 进程里的 `runAgentLoop` 单独处理一道题，沿用这次 PM 的模型、获准的资料和原问答记录，**替换**现在插进普通聊天的那轮查证。不是让普通 PM 先读题、再叫模型查一遍。省掉的是两种对话混在一起后逐条鉴别、隐藏和恢复的工作；不是零推理，也不保证更便宜。Pi 没有替这次单独调用保存结果或证明实收。**第一次确认结论就写入原问题的答复，之后只补传。查过但没有任何可核结论，不能恢复出那次判断。**

仅交本报告。按 D291、D333、D336、D337（`docs/team/DECISIONS.md:2597–2601,2821–2825,2841–2856`）和 `reviews/add-interaction-agent-proposal.md:62–66` 调查 1.2，不开放交办。下文设计和新增条款相对 `openspec/changes/add-interaction-agent/`；产品相对固定候选的 `skills/teamsmith/`：E = `extension/team-chat-exchange.ts`，Q = `scripts/chat-exchange.mjs`，R = `extension/team-reply.ts`。Pi 行号相对本机 1.12.0 分发包，L = `pi-agent-core/dist/agent-loop.js`，其余 `core/`、`modes/` 在 `pi-coding-agent/dist/`。

## 一道题从哪里进，在哪里停

例：获准转交「D337 记录的 0.5.2 发布准备起点是哪次提交？」。基线 `DECISIONS.md:2852–2856` 记的是 `c7caef7a9e1fe8c6cfde8c1d28ddbb000762231d`，不证明已发布。这里查的是文件，不是一次模型运行。

- **资料界线。** 交互端只取可分享的问题、所指对象和必要限制；不送个人旁白、否决理由、承诺或私人历史，分不开先问范围。E:203–207 给了指引，Q:249–255 只验非空，不能证明取舍正确。PM 原来就可依权限核对该决定；日后直接问 PM，独立查出相同提交号不是泄露。要隔开的是这次内部往来，包括原题、查证调用与返回、助手文字、答复参数及异常原文；不能随普通请求、历史整理、普通窗口、关键回复、共享记忆、通知、公开文件或诊断带出。不是禁止在原交互窗口回答。见设计:50–59、新增 `memory-and-deps:15–28`。
- **现行处理。** E:266–290、Q:82–102,334–389 用 `sendMessage` 送隐藏提示，E:38–109 只替换这次请求里的正文。但 `read` 和 `team_chat_answer` 是普通工具（E:110–127,183–200,252–261）。Pi `core/agent-session.js:2040–2066,857–876`、L:145–176,286–338,380–405 让助手参数先随增量出现，再保存消息、执行调用。`modes/interactive/interactive-mode.js:3042–3068,3141–3151` 处理增量和结果，`scripts/lib/common.sh:4283–4306,4443–4449` 可取退出尾屏。`core/session-manager.js:166–184`、`core/messages.js:97–123`、`core/compaction/utils.js:116–141` 可把已存内容带到续聊或整理。R:108–164 只排除匹配的这一条发布，不能撤回前述内容。**这是可达路径，不是已外传、已复述或已经发布的实测。**
- **更小的分界。** 内置 PM 已加载 E（`scripts/lib/common.sh:4100–4125`）。保留 E 的身份、已有空闲检查和 Q 的原件、尝试、短锁及原子保存（E:155–176,224–247；Q:18–40,67–79,162–232）。只把去 PM 的交付改为本实例按原编号和最新尝试取必要原题，交给下面的一次处理；不向普通 Pi 发题或把原题塞到 `pending`。普通侧至多留状态与核对引用。核原件、比对已有答案是本地读取，不为“看看是否查过”发起推理；需要模型判断才涉及实际请求。反向仍由交互端正常接收，`/answers` 只是原窗补看（Q:119–159,319–325；`scripts/chat-launch.mjs:200–214`）。

## 为什么能单独处理，为什么不能当作已获准

1. `docs/extensions.md:160–163,1218–1224`、`core/extensions/loader.js:55–73` 支持扩展使用 `@earendil-works/pi-agent-core` 和运行中的 `ctx.modelRegistry`。`pi-agent-core/dist/index.d.ts:1–5, agent-loop.d.ts:7–28` 公开 `runAgentLoop`；普通 Agent 本身也调用它（`agent.js:295–300`）。L:48–62,224–249,265–283 接受调用方给的消息、工具、事件接收函数、取消信号和请求函数。可只给本题指引和原题，事件只在本次处理内核对，既不连接普通 Agent 的事件处理，也不取其历史、插话、后续队列或整份系统提示。用的是同一 PM 身份，**不是**原聊天的一轮，没有它的记忆和自动保存。`newSession/fork/switchSession` 会替换活动会话（`docs/extensions.md:1473–1478`），不适合借用后切回。
2. `ctx.modelRegistry.streamSimple` 可用当前模型和实际思考级别，按次给本题的消息；`complete` 单次返回助手消息，不替调用者执行查证工具（`core/extensions/runner.js:653–671`、`core/model-registry.js:69–79`、`core/model-runtime.js:532–569`）。本例可只给受限的项目只读和提交本题答案两项操作。`createReadTool` 可独立使用但会解析传入路径（`dist/index.d.ts:20,26`、`core/tools/read.js:183–204,296–298`）；不是权限证明。只读须落实原有准许范围，不能直接开放任意路径或把“位于项目下”当成获准发给服务。读不到最新依据就列缺口。不要把交互端变成查资料者。
3. **服务与费用。** 普通 `core/sdk.js:187–201,216–276` 才接上请求前检查、响应通知、重试设置和会话缓存；直用注册表不自动经过 E:97–127 或普通工具审批。`core/model-runtime.js:498–529,543–568` 会解析实际服务，虚拟模型可再选另一服务。不能把相同型号、可调用或 `cmd-chat.sh:53–60` 的交互对话许可当作 PM 这次发送的授权。须核实际去向、用途、资料范围及同等限制；不沿用普通服务会话标识（`pi-ai/dist/types.d.ts:139–148`）。无法确认就留待核。L:160–209,380–412,462–464 表明查资料后可能再请求，单个工具要求结束也不保证整批结束；保存成功后不再取证，可用 `finishTurn` 结束，不另请模型复述。用量不会因普通聊天没显示就免费；Pi 有仅登记用量的接口（`docs/extensions.md:1703–1710`），不应附正文。实际次数、价格和服务侧记录未测。

## 正常与中断：同一原件能证明到哪一步

**正常。** 仍先记原问题、项目和来源、目标角色、实例、会话、模型、本次尝试。仅明确没调用才记未发（Q:334–360）。将本题实际进入单独处理的输入与原件逐项比对，按同次尝试留见证；再核实际请求、回应及成功读取的决定版本和位置。L:55–61 的输入事件在请求之前，`onPayload` 在发送前，`onResponse` 也可能是错误或重试（`pi-ai/dist/types.d.ts:66–76`），都不能单独证明服务收到了原题或 PM 查完。例中答案只含上述提交、范围为 D337 所记起点、实际核对时间、文件版本及行号、未核发布。把本次查得的依据引用与五项答复直接由 Q:305–316 的同一写入处保存，沿原编号拒绝迟到覆盖；现有非空校验本身不证明查过。单独处理没有普通分支条目，不能伪造 `savedEntry`。交互端实收、原窗输出、用户已读仍分开。

**中断。** 按原件和尝试先只读核对，不因查询启动模型。设计:61–68、新增 `notify-and-inbox:3–15`、Q:258–315,394–429 对应三种结论：

| 可核事实 | 恢复时只做什么 |
|---|---|
| 已写成答案，回传前中断 | 核原件、`answerAttempt`、`answerRecord`、时间、依据和当前正式决定及实际结果。仍适用才补缺的回告，不重新调查。反向结果不明先核原窗，不盲重发；旧事实只按当时范围报告。 |
| 还没有答复，但有可独立核对、明确对应这道题和这次查证的已确认结论 | 若已有正式结果足以核全内容、范围、时间和依据，PM 可核最新变化后按原号只补缺失答复，不重做已办事项。单有 D337 只能证明决定内容，不能证明上次 PM 做过核对。当前 Q 没有独立的查完记录，E:258–259 还依赖当轮通知；建议让受限处理按原号取证、复用同一写入，不把旧通知冒充新实收，也不另设草稿库。 |
| 查完即中断，结论只在内存里，且无上述可核结果 | 与刚准备请求就中断可能留下同样的 `preparedAt`。指纹、提示入盘、助手条目、工具参数、读过文件都不够。只能报结果未明，不能补造、自动重查或改称未处理。Q:267–302 仅对确认从未准备正文且经核对的原件允许明确恢复，保留这个区别。 |

## 取舍和交接

- 忙或待命时仍排队，不改草稿、不唤起另一端。`isIdle()` 看普通活动与整理，不能锁住随后输入，也看不到独立调用（`core/agent-session.js:1173–1180`、`core/extensions/types.d.ts:261–270`）。沿用 E:266–295 的单次检查，在实际发送、继续取证和写回答案前重核身份、待命及权限；直达 PM 优先，不用 `ctx.abort()` 打断普通工作。只能取消本题后续，不能保证在途无费用或两个请求绝不重叠。
- 换会话、模型、重载或停用应让旧处理失效，不往新窗口补正文。E:210–222,297–310、Q:18–35,64–65,212–232,328–332 区分来源、当前实例、原对话和待命。**关交互窗口不等于撤销参与**：E:243–247 仍可接同源未答题；Q 的待命读取不证明已停用。真正停用后停止新转交、原件保留待交接（设计:125–129）；没有看到能据此证明撤销全部在途调用的实现。升级也会改变 Q 的来源指纹，不能默认新代码接管旧件。跨新会话的私人接手仍属 tasks:18。
- 工作量集中在两处：收发方改 E/Q 的 PM 调用与结果核对，启动与回复方撤掉 R 的问答例外；不是给现有工具换个名字。若采用且双方均已切换，可删 **PM 方向** E:38–136 的普通聊天关联和正文替换、普通 `team_chat_answer` 注册与对应激活检查、R:63–72,108–164 中问答专用的逐条豁免，以及以普通 PM 分支找新题见证的依赖。保留普通 A/C 各自发布、交互端原有保护、旧件核对和反向实收，不改正式 `pm-lifecycle:246–252,269–288`、`notify-and-inbox:693–703`、`memory-and-deps:74–80`、`key-replies:257–275`。
- **给 PM 的判断点：** 设计:64 写的是实际进入对应会话。与当前 PM 会话绑定的单题输入及持久见证不等同于写入普通 Pi 分支。若必须在普通分支看见原文，或单题处理不能证明对应实收，不能自行降低要求，先回正式方案审阅。若需要另授模型用途、费用、资料读取、并发或持久历史，先由用户决定；不据此扩大授权。按 tasks:8,38–44，真实收发、实际请求与画面、补答及普通回复不受影响仍缺独立证据。1.2 不据此通过。

## 静态核对记录

对应 `docs/team/reports/V272-dev-bob.md:89–97,117–139`，只追 C1 和 C3 剩余问题，保留 C2 已确认未发的区分。未运行 Pi、模型、容器、产品、实验或测试套件，未读个人会话、凭据和真实配置；非修复，无故意改坏前后对照。

```bash
pwd && git branch --show-current && git diff --check && git status --short
# rc=0，仓内 .worktrees/dev，task/P601-interaction-question-recovery，无差异输出
git rev-parse HEAD # rc=0，53460ade5eb51bde8a95e21cb9397d77f0c48ea0
c=a792a00fafc9ea94713e8191937a8a56734032bf
git rev-parse "$c^{tree}" "$c:openspec/changes/add-interaction-agent"
# rc=0，bb9e252b1aa4303dedfc5da652b999524c2416e9 / b049288667e3d73b0c8de66989c8abade8f3d147
git diff --exit-code HEAD "$c" -- openspec/changes/add-interaction-agent # rc=0，无差异
git show "$c:docs/team/reports/P599-dev2.md" | nl -ba | tail -30
git show "$c:docs/team/reports/P600-dev3.md" | nl -ba | tail -25
# 各 rc=0，144–173 / 103–127。初查 command -v pi 未命中，rc=1；只按安装位置读分发文件。
p="$HOME/.bun/install/global/node_modules/@earendil-works/pi-coding-agent"
a="$p/../pi-agent-core"
i="$p/../pi-ai"
readlink -f "$HOME/.bun/bin/pi" # rc=0，指向 $p/dist/bundle/cli.js
rg -n '"version":' "$p/package.json" "$a/package.json" "$i/package.json" | cut -d: -f2-
# rc=0，三者第 3 行均 1.12.0，不推断在用 PM 版本
rg -n 'runAgentLoop\(|declareToolChanges\(|finishTurn\?\.|streamFunction\(' "$a/dist/agent-loop.js"
rg -n 'runAgentLoop:.{0,20}' -o "$p/dist/bundle/chunks/"*.js | cut -d/ -f13-
rg -n 'streamSimple\(|before_provider_request' "$p/dist/core/"{sdk,model-registry,model-runtime}.js
# 各 rc=0，L:48,184,224,276；chunk-I52WLI6L.js:536；sdk:218,266 / model-registry:74–75 / model-runtime:543,561,567,571
git show "$c:skills/teamsmith/scripts/chat-exchange.mjs" | nl -ba | awk 'NR==249||NR==267||NR==305||NR==334||NR==379||NR==394'
git show "$c:skills/teamsmith/extension/team-chat-exchange.ts" | nl -ba | awk 'NR==75||NR==252||NR==288'
git show "$c:skills/teamsmith/extension/team-reply.ts" | nl -ba | awk 'NR==138||NR==144'
# 各 rc=0，ask/reconcile/answer/deliver/content/sessionEvidence；PM 分支、pending、deliver；protect、message_end
git diff --cached --check && git diff --cached --name-only
# rc=0，仅 docs/team/reports/P601-dev.md
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
# 提交前 rc=0，scope=published files=3693 hits=0 names=ok user=resolved；提交后结果随通知。
```
