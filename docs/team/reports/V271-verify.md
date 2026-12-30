# V271 · 独立对话启动源码核对

Agent: verify · status: NEEDS-CHANGES · 2026-12-29 UTC

branch: `task/V271-interaction-launch-verify` · PR/MR: -

**2e71b1821 不进入执行检查，不合入。** 对照已安装 Pi 1.12.0 源码：真实 Pi 在用户开口前不会创建会话文件，当前入口却会先替换上次会话记录；不发言退出后，下一次普通打开会拒绝续开，已有可用历史也会失去默认续开入口。另外，启动参数会把 1.2 需要接入的两项问答工具一并过滤。下列反例均为固定版本的源码推导，不是产品实跑结果；不把尚未实施的问答或交办算作 1.1 的缺件。

## 交付与 OpenSpec 判断

仅交本报告。受检是 dev2 的 P599（相对 `b00b04843` 的 11 个非合并提交均署名 dev2）；本人未参与其实施。按 D333、D336、D337、P599 最新交接及 `reviews/add-interaction-agent-proposal.md` 最终 ACCEPTED 评估，未触及 0.5.2、在用项目或 1.2 的收发实现。候选无 `.pi/prompts/opsx-verify.md` 或 `.pi/skills/openspec-verify-change/SKILL.md`（无 `.pi` 目录）；按 `references/openspec.md` §6 和 `references/workflows.md` §E 作等效三维源码审阅，本轮任务书不授权执行检查。

| 维度 | 结论 | 依据 |
|---|---|---|
| 完整性 | 入口和设置接齐；1.1 不宜保留为已完成 | 25 文件，仅 `tasks.md:7` 勾上 1.1，五份规格增量和正式规格未改。`cmd-project.sh:919–925`、`cmd-bootstrap.sh:371–377,480–485`、`cmd-watch.sh:329–354,470–476` 共用只打印的 `team_chat_entry`；首次 handoff 与日常页保留直达 PM，init 页 99 行。两种流程不增加交互模型问题，未见从 PM/任务状态取聊天初值的路径。F1、F2 表明续开与交接尚未实现到要求。 |
| 正确性 | 未通过源码审阅 | `cmd-chat.sh:17–58` 独立读/验模型、普通终端逐次征求同意，未选择或回答 N 正常路径不启动；目录锁在同意后、实际写模型前，Pi 子进程继承该锁（`chat-launch.mjs:78–79`），不靠 tmux 名字占位。找不到 1.2 模块时不启用问答，`get_state` 与扩展状态都匹配才接收输入。这些路径未实跑；F1–F4 给出了替身没有覆盖的反例。 |
| 一致性 | 有冲突，交回启动作者及 PM | `TEAM_INTERACTION_MODEL` 经 `cmd-config.sh:99,735–741,792–798,840–848`、模板 `:26–31`、`references/config.md:66–71,530–544` 同步；`init --force` 尝试保留设置（`cmd-project.sh:541–568`），不新增任务类别或项目流程 JSON 项。`common.sh:4108–4123` 正常内置 PM 仅在同源模块存在时多加载该模块，提醒恢复排除；本候选没有模块，普通 PM 的 `-c` 等原条件仍在。配置公开入口、预览及诊断有 F4–F5、W1–W3。 |

## CRITICAL · 修正后再准备执行检查

1. **F1 · 不发言退出，会把下次普通打开卡死。** 首次批准后等“可讨论”，直接 `/exit`；或已有带内容的会话，执行 `--fresh` 后不发言退出。`chat-launch.mjs:100–118` 在 `get_state` 对上时立即 `publish(proof)` 并替换 `last.json`，未检查真正存在的会话文件。Pi `dist/core/session-manager.js:718–739,810–845` 先给出目标文件名，只有首条 user/assistant 消息才落盘；`dist/modes/rpc/rpc-mode.js:365–380,658–675` 直接返回该名字，stdin 结束正常退出。下次 `plan:21–46` 既认 last 已存在，又找不到文件，报找不到原对话；有前次历史时原件没删，但 last 已指向空的新会话。同样适用于已显示就绪、首问在 Pi 的权限预检被拒而未写 user 消息（`dist/core/agent-session.js:1793–1819`）。让启动已核实与可续接的历史分开：空的新会话不要盖掉可续接记录，没有持久历史的首次打开应仍能继续使用。满足追加规格 `pm-lifecycle:7–15`、设计 `:44` 后才进入实测；A 的替身开机就写文件，恰好抹掉该反例。
2. **F2 · 1.2 挂入同源模块也得不到定向问答工具。** 在同一来源放入仅注册 `team_chat_ask`、`team_chat_pending` 的模块，`chat-launch.mjs:67–74` 仍传 `--no-tools`。Pi `dist/main.js:467–471` 将其设为 `all`；`dist/core/sdk.js:140–152,299–315` 传空允许名单；`dist/core/agent-session.js:235–239,1265–1270,3065–3078` 在注册表构建阶段先过滤；`dist/core/mcp-servers.js:22–26` 空名单对两名都返回 false。`getAllTools()` 不会看到它们（`agent-session.js:1220–1232`），因此 `team-chat-launch.ts:10–13,45–50` 只能发出空工具状态，`input:55–62` 也不会辨别“模块在却没能力”。这不影响无模块必须无工具，但不满足 P599 的同源接线交接；作者须使准确的工具名、来源和有效可用性都能证明，不用放开通用工具来换取问答。不把这条当 1.2 实收失败。
3. **F3 · Pi 支持的完整模型名会被误认成思考后缀。** 例如在合成 Pi 目录注册精确模型 ID `nested/chat:free`，选择 `vendor/nested/chat:free`。候选写入器接受并保留全值（`cmd-config.sh:467–484`），Pi `dist/core/model-resolver.js:54–59,113–134` 先匹配完整 ID，才考虑它认识的末尾思考档；候选 `chat-launch.mjs:66–73,105–108` 却从第一个冒号开始算后缀，`team-chat-launch.ts:29–31` 给实际 ID 多拼一次 `:free`，随后拒绝；带合法末尾思考档的同一个有冒号 ID 也会重复拼接。不是要求 Pi 接受它不支持的思考档（Pi 的档位限制照旧）；修正应以 Pi 的实际模型 ID 与档位为据，保持 Teamsmith 设置语法和值原样。本项不能以替身 `split(':')[0]` 的结果代证。
4. **F4 · 有明确采用设置的项目，预览或取消仍可写团队日志。** 合成项目启用已有 `TEAM_ALLOW_FOREIGN_IDENTITY=1`，以另一个对象的继承身份运行 `team chat --print`，或进入 `team chat` 后答 N。`scripts/team:119–132` 在 chat 解析、终端和许可检查前调用身份处理；`common.sh:747–769` 在识别只读形式前执行授权分支、建项目状态目录并追加 `watchdog.log`，没有服务许可也会写；`cmd-chat.sh:44–48` 的只读/取消处理到不了这一步之前。通用日志行为是旧代码，新增入口不能承诺“预览不写、取消不改状态”却沿此顺序；修正仅本入口，不改普通角色已有授权规则。追加规格 `init-skill:7–15`、`memory-and-deps:7–13`。
5. **F5 · 新增的公开改设置路径没有与正式规格对齐。** 独立于 `team config set`，直接运行 `team chat --model …` 并回答 Y，`cmd-chat.sh:47–56` 经共用实现写配置，actor 是 `chat`。没有新增底层写入器，但正式 `openspec/specs/memory-and-deps/spec.md:130–144` 的命令名单写的是“only by”，日常 `SKILL.md` 的项目设置行也没将 chat 列为可写者。应由 PM 按已审设计 `:50–51` 明确现有设置入口和首次授权保存如何合一：采用已列公开写入口，或按流程澄清新增入口例外，而非让实现和现行文字各说一套。同路径还要明确顺序：显式选不同模型时，`cmd-chat.sh:53–58` 先保存，`chat-launch.mjs:33–36` 才报没有 `--fresh`、旧会话不能续；A 刻意用这个非零结果为下一次 `--fresh` 提供新配置（`model-routing-roles.sh:93–102`）。这是授权过的选择保存，不是私话已发，但“启动拒绝”和“新模型已保存”必须在批准前可区分。

## WARNING · 需定点收敛或取证

- **W1 · 常用目录布局和诊断。** `chat-launch.mjs:62–65` 在确认位置前创建目录，若私有状态父路径是指向项目的链接，已在项目内留下 `work` 才拒绝；若是指向另一块盘的正常链接，即使物理位置确定在项目外，也因文本不等而被拒。先判真实归属，保留同一正确对象可以读取的项目规则。另有一个可预期的诊断差异：普通 Pi 名称被进程普查匹配且可读取时，清除 `TEAM_*`/TMUX 后，`common.sh:3781–3787,3834–3883` 把前台对话算进“未判定”，`cmd-status.sh:617–621,640–652` 会显示在“孤儿席位进程”下；`cmd-reap.sh:100,202` 拒绝身份为空，不能说它会被清掉或占名册席位。A 在 `task-model-routing.sh:26–27` 关闭普查，未验证设计 `:43`。PM 核对现有读数能否准确区分正常聊天，再决定是否需要对本角色作窄修正；不改普通目标或启动自动清理。
- **W2 · 本地就绪不等于服务真实可用。** `cmd-chat.sh:34–35,46–48` 每次展示模型及 provider 名并询问许可；本轮没有证据证明自定义 provider 名与本次请求实际目的地一致。Pi `dist/core/model-config.js:48,128` 接受覆盖服务地址，`dist/core/model-runtime.js:498–537` 可用实际认证解析地址替换模型地址；两端启动核验均只比较 provider/ID 和档位，不核对应服务。后续需要对实际目的地和拒绝后零发送举证，不读真实设置。另，Pi 延后到首问才核授权，显示“可讨论”仅证明本地入口；遇启动无回复且子进程不退出，`chat-launch.mjs:80–131` 没有到时提示，输入尚未接上，`/exit` 不可用。隔离观察一次未就绪和一次失效的真实画面，不把无回执或无回复当作已有连接。
- **W3 · 审计失败与可运行的指引未覆盖。** `cmd-config.sh:571–583,985–993` 共享写入器会告警但在配置已改、审计目录不可写时返回成功，chat 仍启动（`cmd-chat.sh:53–58`）。这是继承行为，不能把每次授权保存都说成已有审计。另 `skills/teamsmith-init/SKILL.md:86–96` 和 `templates/bootstrap-prompt.md.tmpl:73–77` 给出裸 `team chat`，而直达 PM 示例用源路径；安装仅有技能且 PATH 无全局 `team` 时，另开终端不能照做。共用 CLI 行会打印 `$TEAM_CLI`（`cmd-chat.sh:2–4`），后续首用画面应以实际入口为准，别要求先安装另一份工具。`team chat` 本轮明确提示不能交办，旧/手工启动 PM 不被误认为已连接；能否在不中断当前工作的情况下重接是后续 1.2，当前只应提供直找 PM 的可行路径。

## 核对原件与命令

独立副本 `/var/tmp/p599-review.zxwg1c0N`。检查前后 `realpath -- "$p"` 都返回该路径，`stat -Lc '%d:%i:%a:%u' -- "$p"` 都为 `61:493328616:700:1000`；`GIT_OPTIONAL_LOCKS=0 git -C "$p" status --porcelain --ignored` 均为空。`git rev-parse HEAD 'HEAD^{tree}'` 前后相同：提交 `2e71b1821ee491805f4ea180850d10233683e15e`；树 `8cd765111faa68ed0e9629dd778624cf515b9178`；身份/干净检查退出 0。`git diff --name-status b00b04843 HEAD`、`git diff b00b04843 HEAD` 分文件通读、`git diff --check b00b04843 HEAD` 退出 0，25 件；`wc -l skills/teamsmith-init/SKILL.md` 退出 0、99 行。

在候选设置 `TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"` 后：`openspec --version` 为 **1.16.0**，`openspec list --json` 退出 0、本变更 `1/7 in-progress`；`openspec status --change add-interaction-agent --json` 退出 0、四类规划材料 `done` 且五份规格存在；`openspec instructions apply --change add-interaction-agent --json` 退出 0、`ready`，`complete=1 remaining=6`。这只是清单读数，不确认完成。读完该变更全部材料，后续条款只用来划分范围；正式规格对照 `init-skill:871–885`、`pm-lifecycle:125–158`、`memory-and-deps:130–144,581–613`。

Pi 未运行：`command -v pi` 与 `readlink -f` 显示 `$HOME/.bun/bin/pi` 指向 `$HOME/.bun/install/global/node_modules/@earendil-works/pi-coding-agent/dist/bundle/cli.js`；同包 `package.json:3` 为 **1.12.0**。核同包 `dist/core/extensions/types.d.ts:238–278,622–629,1363–1382` 与实现及 bundle 对应段：RPC 上下文有 `mode`、模型及可选思考档，首次启动和由 CLI 续开都走初始绑定（`agent-session.js:243,2850–2873`）；`setStatus` 的实际字段与 `get_state` 回复符合前台程序的使用。`dist/core/resource-loader.js:488–516,519–536` 与 `dist/core/system-prompt.js:83–126` 支持指定模板、空附加项和仅显式扩展，正常情况下可以得到自定义开头与 model/cwd 段；实际请求没有核。`dist/main.js:375–391` 说明 `--session-id` 可按确切编号续，不像 `-c` 取最近。仓内对照 `tests/reply-capture-real.mjs:97` 使用禁用发现和显式扩展；`tests/slash-team-e2e.sh:148,265` 使用真实 RPC 和独立会话目录，但同时有 `--no-session`，不能证明本案落盘。没有读取用户设置、凭据或真实会话。

A 原件由 dev2 保管于 `/var/tmp/p599-A.hDxyESSQ`。只读原件：`sha:1` 是 `d452ff76c6033078c3af91417c8f1ececffd7a77`，`result:1–2` 为 `config=0`、`routing=0`；`config.log:119` 为 98/0/0（`:98–110` 为原有 JSON 刻意改坏及恢复），`routing.log:1272,1274` 为 `PASS pm-and-private-terminal`、266/0；导出 `argv-jsonl:1–6` 确有执行者、PM、同款对话、同编号续开、新编号换档、模拟失败各次参数。相对 A 版本，候选的 `scripts/`、`extension/`、`tests/` 和 `chat-prompt.md.tmpl` 没有差异。未代作者重跑。A 可证明假的进程确实收到参数，以及替身条件下的取消、并发拒绝、同名窗不变、切换与失败不替换记录；`task-model-routing.sh:105–124` 自行写会话并合成两份就绪回执，从不执行扩展。`help-surface.sh:1149–1184` 的 claims 能证伪没有实际启动、错参数、无回执却报成功，并比较声明的项目写入面；`routes.sh:768–788` 的 promises 能证伪保存的嵌套模型/后缀没到真正的启动参数，不能证工具来源、模型实际解析或历史内容。后二者没有执行。A 这份应保留供返修对照，不处理作者或 PM 的副本。

## 最终判断与后续最小取证范围

本轮 CRITICAL 5、WARNING 3，未列 SUGGESTION。仅完成源码审阅；实测、合入后复核、后续阶段均未完成。

- **BLOCKED: P599 启动作者先修 F1–F4，PM 定 F5 并分配相关文字；原候选不进入执行检查。** 不因本轮静态问题重新搭环境，也不要求当前 1.2 实现补完。确认 W1–W3 的实际影响后只修本入口所需部分。
- 修订固定后，按另行授权跑原 A、claims、promises 中受影响的行为。在同一隔离测试项目的不带工具真实 Pi 中，观测首次到就绪、无发言退出、首问失败、至少一段已落盘会话的同 SID 续开、空的 `--fresh` 不覆盖前会话、换服务/档位不夹带旧历史、活动模型和保存值不同、多终端与同名窗、拒绝前后配置/审计/会话/PM 记录和进程。首用路径实走两个流程并对照原 PM 的普通启动及仅提醒启动。每种修正让对应原反例先失败再过；没有必要为无关测试重复造场景。
- 在获准的固定 1.2 同源版本只补工具加载与 PM 双端；工具未加载或来源不匹配时不转发、不显示连接。若执行需真实请求，按 §E 先确认一次性容器、合成项目、终端、挂载、进程、凭据和网络，默认断网；只连已授权本地 Qwen4，确认实际系统内容、工具和私有历史输入，原件按角色和版本分开保管。未做任何产品、测试、容器、模型、联网或中央 `team review` 运行，未验即保留，不等同 A 替身通过，也不代替合入后的原人复核。

## 提交前账本检查

`bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"`：`scope=published files=3689 hits=0 names=ok user=resolved`，退出 0；提交后的第二次结果另随通知。

## 20:03 续审 · `72bdfc528` · NEEDS-CHANGES

**不把本版送入 A 或真实 Pi 检查。** 首轮的正常空退出、工具参数、模型名、预览写日志、配置写入入口均有对应修正；但首次写会话被中断时仍可能挡住原来能续的历史，Pi 自动整理长对话也有一条没有经过本次对话授权检查的模型请求路径。两处都不需 P600 即可出现，也都不会被当前 A 替身证伪。先由启动作者修这两处，再用固定版跑原 A；不为本轮另建套件，不把 A 当实际模型或问答已通过。

| 首轮项 | 本轮源码对照结果 |
|---|---|
| F1 | `chat-launch.mjs:41–75,139–143,208–215` 将本次实例和可续历史分开；Pi 没写文件时，首次退出后仍能打开，已有会话后空新开用旧历史。**但首次写到一半仍会遮住旧历史，见 R1。** |
| F2 | `chat-launch.mjs:103–112` 只有同源问答模块存在才指定两项工具；Pi 1.12.0 `dist/core/sdk.js:140–152` 使显式 `--tools` 覆盖空名单并指定初始活动项；`agent-session.js:1220–1232,3065–3094,3122–3130` 证实注册和活动集合可读。`team-chat-launch.ts:11–19,30–47` 同时核两个集合和物理来源，不合即不就绪。首轮参数反例消除；真实注册、系统段、模型实际所见须按版本实测，本候选未包含问答模块。 |
| F3 | `team-chat-launch.ts:28–37,50` 与 `chat-launch.mjs:197–207` 对照实际完整 ID、实际思考档和前次解析，不再切第一个冒号。Pi `dist/core/model-resolver.js:54–59,113–134` 的精确 ID 与末尾有效档位顺序支持此做法；`nested/chat:free` 及 `nested/chat:free:high` 原反例在代码比较上消除，A 只给固定读数，不能代证真实模型目录。 |
| F4–F5 | 预览和取消先禁外来身份写日志（`scripts/team:132–138`），同意后才执行真实身份与配置快照检查。`cmd-chat.sh:35–70` 先定历史范围，已知换模不能续时在批准/保存前停止；才用原 CLI `config set` 保存变化，传项目、所选文件、指纹和 actor，读回后区分保存和启动。首轮反例在源码上消除；配置在确认期间变化、取消和日志前后差异留 A。 |
| W1 | `chat-launch.mjs:19–28,98–102,246–252` 先核目录实际位置才创建，项目内路径拒绝，项目外正常链接可解析；`directory` 与 `sessions` 分开交 P600。原只读普查仍可能将前台对话计为“未判定”，并不能清掉它；本轮按任务书不改普查，仍须定点看读数。 |
| W2 | `cmd-chat.sh:23–24,35–38,49–59` 与 `chat-launch.mjs:118–136,214–216,253–261` 在同一终端明示 Pi 服务配置、模型、含不含历史，变化需重新确认；未就绪可退且不送输入，就绪提示不冒称模型可用。最终主机只留隔离实测，Pi `model-runtime.js:498–537` 允许解析覆盖地址。**模型请求检查另漏自动整理，见 R2。** |
| W3 | `cmd-chat.sh:2–7` 输出同源命令及非默认配置参数，三个首用/日常说明同改，init 仍 99 行。审计失败仍按原 `cmd-config.sh:571–583,985–993` 给警告，保存结果另读回，不冒称成功追加审计。两种首用、旧配置、无全局命令时按实际路径启动留行为检查。 |

### 仍阻碍执行检查的两处

1. **R1 · 只写到一半的新会话仍能挡住完好的旧会话。** 已有可续会话，`--fresh` 同模型打开，在写入第一条真实消息过程中发生磁盘写入失败或进程中断，只留下内容不全的会话文件。Pi `dist/core/session-manager.js:816–845` 用 `wx` 后逐行写；`:847–859` 可撤内存项，不撤部分写入的文件。`chat-launch.mjs:139–143,176–179` 仅因文件存在就在退出时更新 `history.json`；即使前台也意外退出使旧 `history.json` 保留，`:47–48` 仍因新文件存在选择 `last.json`，随后 `:58–75` 报缺少消息/损坏并拒绝正常续开。旧文件仍在但没有正常入口。**交 P599：** 以实际读到可续对话作为替换依据；把本次未写成、原可续文件确实丢失和损坏区分开。补原 A 样本“新开后只落文件头／残缺行，旧会话还可定位、不自动发送残片”，保留现有“真历史丢失必须告知”断言。不是要把原文件修补成看似正常。
2. **R2 · 自动整理长对话可以在普通请求复核之前发送旧内容。** Pi 1.12.0 默认开启自动整理（`dist/core/settings-defaults.js:8–12`）。对可触发阈值的已有会话，Pi `dist/core/agent-session.js:1621–1629` 在 `before_agent_start` 之前检查整理，`:525–533,641–653` 也能随同一轮的后续回答触发；`:2711–2769` 在未被 `session_before_compact` 取消时调用 `:2396–2399` 的默认整理。`dist/core/compaction/compaction.js:466–490,516–535` 把旧对话序列化成独立请求，直接走 SDK 的 stream，不传普通对话的 `onPayload`；SDK `:185–201,216–220,255–277` 说明这不是 `context_with_system` 或普通发送前回调路径。当前 `team-chat-launch.ts:53–116` 未接 `session_before_compact`。例如续聊输入检查刚通过、当前实例的证明随后失效，长历史首轮整理仍不再查 `last.json` 就走到发送，普通对话的拒绝发生得更晚。对非虚拟模型，Pi `agent-session.js:292–305` 仍用当前所选模型；**不据此声称已经发往另一家或发生泄漏。** **交 P599：** 在 Pi 现有回调中处理附带私人历史的整理请求，无法核实就只停止该独立会话的该路径，不改普通 PM。Pi 默认还可后台为可缓存服务续缓存（`settings-defaults.js:65`，`cache-warmer.js:147–184`）；它重用上次请求选项，不能仅凭源码说必然跳过普通发送回调，后续按获准服务实际核对撤销后是否仍有请求。

### 留给固定合成版与后续执行

- V272 F2：当前交出 `identity.directory` 作为 `last.json` 父目录，`sessions` 另行解析；没有在启动端替 PM 扫目录或将保存模型当作采用。待 P600 固定后核同源、旧 PM 未连接、外盘链接与未采用项目零接入。V272 F5：本版只在就绪后显示允许的状态及助手文字，状态不是实收；20:03 后交办的原窗 `/answers` 不在本版。V272 F6/W2：Pi `before_agent_start` 的自定义触发与 `context_with_system` 对照 `agent-session.js:1637–1655`、`extensions/runner.js:1016–1023,1050–1079`；同一轮排队的自定义消息可绕开该次初始触发，当前后者只核 system 段和最终工具集合，不是逐条核问答原文或所见分支。问答作者及 PM 在合成版按原范围核实际输入、原窗显示、当前会话与来源、PM 普通上下文和关键回复边界，不在 1.1 承诺。
- A 仍是配置/命令/替身证据：`tests/task-model-routing.sh:107–136` 自建就绪回复，仅第一个问题写完整文件；`tests/lib/model-routing-roles.sh:87–198` 新对照能区分空退出、丢失历史、授权前变化、含冒号参数和未就绪退出，但不执行 TypeScript，不覆盖 R1 的部分写入或 R2 的真实发送。原 claims/promises 仍只证明启动参数和状态变化。等 PM 给固定修订和命令后，先执行受影响的原 A；真实 Pi 再单独核失败拒绝、同 SID、普通首问与长历史整理、实际请求去向、工具及系统内容。未运行 Pi、A、其他套件、容器、真实模型或中央 review。

**BLOCKED: P599 更新 R1、R2 并交固定版后再安排 A；PM 与 P600 另按 V272 合成范围核问答。** 首轮原报告、旧候选、新候选与原 A 均未修改或清理。

续审命令回执：独立检出 `/var/tmp/p599-r2.cj1ZVXTL`，`realpath -e .`、`stat -c '%d:%i:%a:%u' .`、`git rev-parse HEAD 'HEAD^{tree}'` 和 `GIT_OPTIONAL_LOCKS=0 git status --porcelain --ignored` 前后均退出 0，实路径相同、`61:493369208:700:1000`、`72bdfc52835a6048b986f4a51b5e6cfc38cd435f`、`e533bb299f63f43eb99a247fc956a90f8e997a3d`、状态空。`git diff --name-status 2e71b1821 HEAD`、`git diff 2e71b1821 HEAD`、`git diff --check 2e71b1821 HEAD` 退出 0，逐件核读 11 件；正式规格及提案、设计和五份增量 `git diff --exit-code` 退出 0，无变化；`wc -l skills/teamsmith-init/SKILL.md` 退出 0、99 行。`openspec --version` 1.16.0；原三条 OpenSpec 读命令退出 0，`0/7 in-progress`、四类材料 `done`、`ready / remaining=7`。第一次输出筛选因 `jq` 未安装退出 127；仅改用 `python3` 读取 `instructions` 的 JSON，未重跑其他项。Pi 版本及包位置同首轮，只读分发实现和公开类型，未访问用户会话或设置。提交前执行上段相同账本扫描，续审回执 `scope=published files=3689 hits=0 names=ok user=resolved`，退出 0；提交后结果只随通知。

## 20:21 续审 · `3842e8ed4` · 配置检查通过，启动仍需修正

**A 的配置项独立运行一次：98 过、0 失败、0 跳过。启动项未运行，候选仍不能判通过。** R2 已在 Pi 发出长对话整理请求前接上明确取消；R1 只修了残片出现在第一条完整消息之前的情况，若完整问题已经写完、首个答复只写到一半，旧对话仍无法正常续开。以下结论不涉及 P600 问答、原窗补显或关键回复。

| 项 | 固定版核对 |
|---|---|
| **R1 · 仍阻碍** | **已有旧历史：** 以同一模型 `--fresh`，Pi 写完首条问题，写首个答复中断，尚无 `agent_settled`。Pi 1.12.0 `dist/core/agent-session.js:785–792,863–874` 分别持久化消息并在活动结束时发 settled；`dist/core/session-manager.js:825–845` 首次逐行写、后续直接追加。候选 `chat-launch.mjs:52–68` 此时已有完整 user，判尾行残缺为 `damaged`；`:175–179` 不把该新会话写入 `history.json`。重开时 `:82–95` 只对 `missing/partial` 回到原记录，`damaged` 使普通打开拒绝，尽管可确认的旧记录和旧文件都完好。**从未有旧历史：** 初次只留下文件头或半行时，`saved=null` 且 `files.length>0`，`:87–96` 既不走新开，也找不到可续记录，误报项目或设置不符，同样只能手动 `--fresh`。已确认的历史本身损坏或丢失仍应拒绝，不能将其当成这两种未完成的新会话；两种原件均应保留。 |
| **R2 · 源码差异已闭合，未实跑** | `team-chat-launch.ts:70–85` 复用本次身份、模型、工具、提示及 `last.json` 比对，读错/失效时明确返回 `{cancel:true}`，许可仍有效时不拦 Pi 正常整理。Pi `dist/core/extensions/runner.js:822–855` 对该事件直接返回取消；`dist/core/agent-session.js:2733–2752,2766–2769` 随即停止，不到默认请求。对应上一轮确定漏过的调用点；未核到真实发出的请求，不对服务最终地址或缓存刷新背书。 |
| **A 启动样本 · 待补再跑** | `tests/task-model-routing.sh:130–139` 只造文件头、首条消息前的半行和完整文件；`tests/lib/model-routing-roles.sh:180–211` 核旧文件丢失、前两种残片不替换已保存的 SID、残片及旧文件不被改写、已确认历史尾部损坏时报错。它能抓住此前“存在就替换”的实现，不能抓住 R1 的两处剩余分支：这两个场景都未进入样本。未改坏候选，也未运行这一项，因此没有本版本替身的实际 SID 回执。 |

**BLOCKED: P599 修 R1 的两种剩余情形并补原启动样本，不新增测试组。** 复核已确认历史损坏不误续、未确认的新历史残缺不挡旧件、从未保存对话的首次失败能正常重开。固定修订后由 PM 安排启动项一次；真实 Pi 的整理请求另在隔离环境验证有效许可与许可失效两路。源代码判定不是实跑结果。

### 本轮原件和命令

- 候选 `/var/tmp/p599-r3.Kg7RkZEw`。前后 `realpath -e .`、`stat -c '%d:%i:%a:%u' .`、`git rev-parse HEAD 'HEAD^{tree}'`、`GIT_OPTIONAL_LOCKS=0 git status --porcelain --ignored` 均退出 0：相同实路径、`61:493398481:700:1000`、`3842e8ed4b0f19482fecf22f31a3e32d21e3962f` / `8acfec3816893936b7c95ad5814c5707dafa5588`、状态空。两父为 `de81929ed65f6fd40ebf5f550344d9d9c52a53f6` / `e9e3518f3f3df53b770d54d4aba650685fccae53`，`git diff HEAD^1 HEAD`、`git diff --check HEAD^1 HEAD` 退出 0，五件逐项核对；`git diff --exit-code 72bdfc528 HEAD -- openspec` 退出 0、无差异。
- 按任务书仅运行未受影响的配置命令。`config-cli.sh:20–44,62–80,935–990,1317–1407` 使用私有 HOME、临时 Git、单独的 tmux 路径并禁进程普查；选中的配置组只做写入和预览，涉及启动参数的样本用 `/bin/true`、不启动实际 Pi。其原 JSON 负例只在自建临时副本运行，不改受检副本。外层清空继承环境，在候选运行如下命令一次：

```bash
# out=/var/tmp/v271-A.VPvjMKvN，首次运行由 mktemp -d -p /var/tmp v271-A.XXXXXXXX 生成
isolated=(env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$out" TMPDIR=/var/tmp TMP_ROOT_SOCKET_FALLBACK=/var/tmp OPENSPEC_TELEMETRY=0 LANG=C.UTF-8)
"${isolated[@]}" bash skills/teamsmith/tests/config-cli.sh models shape completeness docs json > "$out/config.log" 2>&1
# rc=0，2026-12-29T20:23:21Z 到 20:24:04Z；未运行 routing
```

- 原件 `/var/tmp/v271-A.VPvjMKvN`（目录 700，文件 600）。`version:1–2` 固定提交及树，`result:1–2` 记录退出码、起止与启动项未跑，`tool-versions:1–5` 为 Bash 5.3.9、Git 2.53.0、Python 3.13.12、Node 24.22.1、tmux 3.7b。`config.log:2,17,89,112,116` 对应五段，`:119` 为 98/0/0；`:98–110` 是段内故意改坏 JSON 并还原，不是外层失败或跳过。`config.log` SHA-256 `17e0868d2bed3d9e2d6a5960c9ea8332cb57a700535c0cca1dd6899769a55725`，该目录 `sha256sum -c SHA256SUMS` 四件均 OK。保留给 PM 收存，够用后由 PM 通知处理；未删除任何候选及证据。未运行启动项、真实 Pi、容器、模型、问答或中央 review。
- 提交前同一账本扫描回执：`scope=published files=3689 hits=0 names=ok user=resolved`，退出 0；提交后结果只随通知。

## 20:31 续审 · `a792a00fa` · 原 A 启动项通过

**R1 的两种中断均通过独立启动测试：266 项通过、0 失败。** 有完好旧对话时，写完首问、答复只写半行的新会话不再挡住旧对话；从未保存对话且仅有首次残片时，重新同意后用新编号打开，不带残片。仍会拦住来源不明、已确认记录丢失或损坏的续聊。配置项沿用上一版独立通过的 98 项，本轮未重跑；R2 仍仅确认源码取消路径，问答和真实 Pi 均未验证。

| 检查 | 原件与判据 |
|---|---|
| 首次只留残片；不清楚先前历史时停止 | `argv-jsonl:4–5` 从 `f1004099…` 换到 `c1fa8316…`。`routing.log:1016–1025` 在另有文件、移走 `history.json` 两种情形分别拒绝，原样本 `model-routing-roles.sh:126–155` 核替身调用记录未增加；恢复明确的空记录后，`:1033–1038` 提示未保存及不发送旧内容，同意才启动。首个残片仍在 `sessions/2026_f1004099-0efe-4675-bfdf-03777939de13.jsonl` 且原字节不变。 |
| 已有旧记录；不发言或新写入中断 | `argv-jsonl:8` 确认 `15afe074…`，`:12` 无内容的新开不留文件，`:13` 回原编号；`:11` 仅头、`:14` 首问前半行、`:16` 首问完整且答复半行，再续开用 `:13,15,17` 同一旧编号。对应 `routing.log:1156–1162,1182–1188,1208–1214`，且最终 `history.json` 仍为 `15afe074-f0c8-434c-94ac-f85ee3b92000`。读 `sessions/2026_d51d56f7-a349-4357-acd7-a2a76e77a3e2.jsonl` 实见完整 `user` 行及不完整 `assistant` 行。原样本 `model-routing-roles.sh:210–235` 校验编号、恢复提示和两份文件字节，不只看退出码。 |
| 已确认历史坏了，不选别的 | `routing.log:1124,1222` 分别报原对话不存在、原对话记录损坏；`model-routing-roles.sh:206–211,234–241` 验原件可还原，损坏时无替身调用。只有未确认、编号及文件都不同的对象才能按 `chat-launch.mjs:42–101` 回到原记录；原会话身份冲突不能当作首次使用。本版前两个新增样本在旧 `3842e8ed4` 的 `:82–95` 会在取得预期编号前拒绝，系静态对照；未执行旧版或故意修改候选。 |

### 执行原件和范围

- 候选 `/var/tmp/p599-r4.tVIUL3GX` 前后核实：`realpath -e .` 同路径，`stat -c '%d:%i:%a:%u' .` 为 `61:493415385:700:1000`，`git rev-parse HEAD 'HEAD^{tree}'` 为 `a792a00fafc9ea94713e8191937a8a56734032bf` / `bb9e252b1aa4303dedfc5da652b999524c2416e9`，`GIT_OPTIONAL_LOCKS=0 git status --porcelain --ignored` 为空，均退出 0。`git diff --check 3842e8ed4 HEAD`、`git diff 3842e8ed4 HEAD^1` 退出 0，启动侧仅启动器、两件原测试和一份报告；`3068272d8` 为第一父系祖先。`git diff --exit-code 3842e8ed4 HEAD -- openspec skills/teamsmith/tests/config-cli.sh skills/teamsmith/scripts/lib/cmd-config.sh` 退出 0、无变化。未审另一个父系的问答变更。
- `task-model-routing.sh:20–42,69–105,384–396,817–839`：私有 HOME、临时 Git、关闭进程普查和 npm 查询、私有 tmux 短路径与名称；配置把实际启动固定为 `recording-pi`，它只录参数和返回本地 RPC 样本。外层干净 PATH 预查找不到 `pi`；init 组还单独核自己的 PATH。仅如下命令执行一次，开始 `20:33:24Z`、结束 `20:34:24Z`（2026-12-29 UTC），实际退出 **0**：

```bash
# 在上面的固定副本内，umask 077；out=/var/tmp/v271-start.0eEz1IdR，由 mktemp -d -p /var/tmp v271-start.XXXXXXXX 创建
env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$out" TMPDIR=/var/tmp TMP_ROOT_SOCKET_FALLBACK=/var/tmp OPENSPEC_TELEMETRY=0 LANG=C.UTF-8 TEAM_ROUTING_EVIDENCE="$out" bash skills/teamsmith/tests/task-model-routing.sh --select init,config,pm,preview,machine > "$out/routing.log" 2>&1
```

- 原件 `/var/tmp/v271-start.0eEz1IdR`（目录 700，记录 600）内 `routing.log:1524,1526–1527` 为 `PASS pm-and-private-terminal`、`RESULT pass=266 fail=0 selected=init,config,pm,preview,machine` 和导出目录；没有 SKIP 行，未选的组不计通过。`argv-jsonl` 及六份会话文件、`history.json`/`last.json` 在导出子目录 `teamsmith-task-model-routing-pm_skills-deb708fe.ORrkRJ` 下，具体相对路径见 `ARGV-HISTORY.SHA256`。`sha256sum -c SHA256SUMS` 四件 OK；`sha256sum -c ARGV-HISTORY.SHA256` 九件 OK。`routing.log` SHA-256 为 `203310bb82e30fa20b9f9d25fbbe3acf4950b459a3a307d0d8f981b7c83e259f`，`ARGV-HISTORY.SHA256` 为 `bd499801c9a03dfc5e94f3592e79eb08dcbdbef6e6828f1b435b181551d0b4eb`。版本同上轮，详 `tool-versions:1–5`；`version:1–2`、`result:1–2` 绑定固定树、时间和退出码。
- **交 PM 收存原件，待安排真实 Pi 的独立验证。** 266 项只覆盖替身；未运行真实 Pi、模型、容器、问答、中央 review、其他测试组或合入后复验。实际授权请求、长历史整理、系统段与双端问答仍无本轮实跑证据；不授权合入、不勾完成。未删除候选或证据。提交前用同一账本命令核得 `scope=published files=3689 hits=0 names=ok user=resolved`，退出 0；提交后结果只随通知。

## 12-30 05:43 UTC · D338 问答与启动报错 · 只读裁定

**保留旧有启动报错原文，不保留来源未分的问答窗口内容。P599:175–193 的主要判断成立，但“自定义命令不自动加载问答”不等于“不可能显示问答”。** 影响本次 1.2 的两处是自定义命令退出时自抓、三类入口启动失败时公用诊断读尾屏或重新抓；不是内置 Pi 正常退出，也不是所有启动入口都要重做。照 D338 `design.md:63–67`，保留原 PM 对话本身，不改 1.1 已验证的入口、不缩普通回复能力。只读裁定不是问答实际运行结果。

| 入口（固定 `a792a00fa`） | 能否接新问答、能否续显和被复制 |
|---|---|
| **普通内置 Pi** | `common.sh:4100–4128,4397–4416` 自动带同源扩展；只有采用后、实际会话与两端条件匹配才接新问，`team-chat-exchange.ts:155–173,224–262,266–289`。正常续开可以显示已经保存在原会话的必要内容；成功返回后退出不自抓。若续开画面已渲染而发布 `pm-launch.env` 失败，两个进程证明分支都先调用诊断、后停窗（`:4568–4586`）；本次没有新问也能把可见的旧问答复抓进 `pm-launch-failed.log: pane` 段。 |
| **仅提醒恢复** | `cmd-remind.sh:60–66,115–118` 不用自定义命令；`common.sh:4111–4125,4405–4409` 不加问答扩展、不发送正常开场，且扩展 `:140–142` 即便被加载也会因提醒标记返回。**仍走同一续开参数**；如果正好打开同一个含问答的 Pi 会话，已有助手内容仍可见，启动记录发布失败时仍走同一复抓。此前成功且后来退出，与内置普通启动一样不自抓。 |
| **自定义 PM 命令** | `common.sh:4422–4450,4472–4477` 不自动带问答扩展，支持配置继续参数。纯报错程序或没有载入同一 Pi 历史的程序没有本案内容；但合法的自定义 Pi 续开可指向同一会话，即使不接新问也会看到过去的内容。**反例：** 原普通内置 PM 已保存一段可见答复；自定义 Pi 在同模型、续开身份通过校验后（若续开选择有变，`:3995–4030,4033–4067` 要求按原规则显式核认），通过 `{resume_args}` 续开同一会话；正常退出或显示后异常退出，`:4447` 都会写 `pm-launch-tail.txt`，无需失败复抓。自定义没有受支持的自动接入，不应当成“已连接”；但若自定义程序另外以 `-e` 指向同源扩展、提供正确的启动环境，并实际满足项目、会话、窗格、进程及双方授权条件，当前扩展 `:140–171`、`reply-capture.mjs:624–647` 没有仅按 `TEAM_PM_CMD` 一律排除。不能以配置类别或可执行文件名作为诊断脱离问答的证明。 |

**如何分开。** Pi 1.12.0 `dist/modes/interactive/interactive-mode.js:903–906,3419–3425,3651–3656` 初始化就渲染已有会话助手内容，不须新输入；B 允许保存必要内容，不代表每条隐藏通知会显示。`common.sh:4533–4558` 中前置模板/程序报错和 `respawn-pane` 调用失败直接给现成原因，根本不靠问答窗口；保留。确认进程后发布失败，已有明确步骤、程序、命令、目标和进程证明，`:4070–4082,4568–4586` 不需要把画面当报错。真正的早退如原 `tests/smoke.sh:7031–7054`，程序向 stderr 打印 `FAKE-PM-FAIL` 后退出 7，旧有排查须保留报错原文、退出码和原文件位置；`:4447` 先自抓，`:4301–4306` 优先读非空自抓，否则仍有窗口才重抓。**先打印报错后退出**和**已经显示历史后因启动记录失败**都可在证明完成前发生；标记、耗时、是否刚提新问、扩展是否登记、重抓或缩短行数都不能证明某一行来源。任意程序也可将普通内容写 stderr，不能仅凭流名断言它是启动报错。

**最小范围交 PM 另审。** 保持模板、可执行文件解析、继续会话、提醒恢复、失败后的窗口处置和文件位置；只约束两处诊断正文的来源。已能单独取得的启动报错原文继续保留，连同失败阶段、命令、程序、能确认的退出码；没有单独来源时说明是哪一步失败及如何在隔离窗口重现，不从可见对话补文本。一个经证明不载入该会话也不接问答的原自定义早退场景可保留旧报错行为，无须改其他流程；现有接口却不能对**任意**自定义程序同时保证“把混合窗口最后非空原文写进共享日志”（正式 `agent-adapters:82–84,130–136`；`references/agent-adapters.md:115–120`）和不复制内部内容。若必须覆盖任意命令，需另定独立报错来源，或由用户批准把共享留证约定从“窗口原文”收窄到“可确认的启动报错原文”，不能默默删掉。失败后保窗文字与 `pm-lifecycle:156–158` 实施的停窗不同，本轮不改。后续最小核实保留原退出 7 报错，再各核“自定义续开后退出”和“内置普通/仅提醒续显后发布失败”的两个文件不包含独有问答文字，且错误原因仍在；不因 `task-model-routing.sh:1128–1153` 替换诊断函数后过关就当正文已验。

只读命令回执：`/var/tmp/p599-r4.tVIUL3GX` 前后 `realpath -e`、`stat -c '%d:%i:%a:%u'`、`git rev-parse HEAD 'HEAD^{tree}'`、`GIT_OPTIONAL_LOCKS=0 git status --porcelain --ignored` 均退出 0，同路径、`61:493415385:700:1000`、`a792a00fafc9ea94713e8191937a8a56734032bf` / `bb9e252b1aa4303dedfc5da652b999524c2416e9`、状态空。`git diff --exit-code 528bf0027 HEAD -- skills/teamsmith/scripts/lib/common.sh skills/teamsmith/extension/team-reply.ts openspec/specs/agent-adapters` 退出 0、无差异。`git show 528bf0027:docs/team/reports/P599-dev2.md`（175–193）、`git show 242e36766:docs/team/reviews/add-interaction-agent-proposal.md`（68–82）、`git show 242e36766:openspec/changes/add-interaction-agent/design.md`（1–82）均退出 0，核 D338 接受仅问答设计；其余只读固定版及本机 Pi 公开分发源码。未读真实窗、会话、配置或凭据，未执行产品、测试、真实 Pi、模型、容器或中央 review，不重跑 98/266，不处置副本。提交前同一账本扫描 `scope=published files=3689 hits=0 names=ok user=resolved`，退出 0；提交后结果只随通知。

## 12-30 06:34 UTC · P603 `9adf73ada` · D340 独立复审

**保留可确认报错、停止复制整屏的修订成立；排障指引需改一处再接受。** 仅换一个窗口原样执行 `render`，仍会写入原项目，不能称为隔离复现。除此之外，本轮未找到需要改变启动、续开、提醒恢复或停止未确认 PM 的理由。结论只针对 D340 方案，不是实测结果，也不依赖问答改选。

**需先修正：另开窗口不隔离项目。** `design.md:92` 与 `specs/agent-adapters/spec.md:74–75` 将“在隔离窗口按已渲染命令复现”作为混合报错缺失时的排障方式。对照 `494a60338:skills/teamsmith/scripts/lib/common.sh:4397–4416,4442–4450,4543–4553`，已渲染命令带原项目工作目录、启动提示及 `pm.pid.spawn` 的实际路径；自定义命令还直接写原项目 `pm-launch.exit`。D340 可删抓屏，但这些路径不因换窗口或换 tmux 服务而改变。**反例：** 原项目在下一次启动已写好进程证明，排障人员照指引在另一个隔离窗口粘贴原命令；子进程仍改写原项目 `pm.pid.spawn`，退出还可能覆盖该项目的退出码。`common.sh:3294–3307,4580–4585` 读取此文件认领启动进程，写错后续诊断或启动认领的对象依据就变了。不需要模型请求即可出现此写入。**最小修订：** `render` 保留作核对依据，不给出原样粘贴的操作指引；先核程序路径和参数。获准复现时，用一次性测试项目、独立状态和会话，按所需参数重现；不能安全保留原条件时明确无法复现，不启动原项目。收窄的是排障说明，不改启动命令本身或另造取证工具。

- **两处写入均有覆盖。** D340 `DECISIONS.md:2874–2878` 单独授权缩小共享诊断的正文。旧代码中，自定义启动 `common.sh:4442–4450` 无论退出码都自行抓屏写 `pm-launch-tail.txt`；内置普通及仅提醒 `:4397–4416` 不自抓。三个入口的发布失败都走 `:4568–4586`，未取得启动证明还走 `:4594–4608`；共用 `:4283–4313` 先读非空尾屏，再因文件空白或缺失复抓并追加 `pm-launch-failed.log`。新条文 `:17–21,78–87` 与 `design.md:89–93` 在两端都停混合输出，不靠“是否接过题”、早晚、stderr 或退出码识别；成功后退出不补报失败，原项目的旧日志不作清理。`tasks.md:33` 要核实际两文件、还原任一抓屏写入会使对应对照失败；不把后来找不到一份文件当成保密已证。
- **退出 7 与发布失败证明的事不同。** 原 `smoke.sh:7031–7057` 的程序只向混合终端写 `FAKE-PM-FAIL` 后退出 7；样本作者知道它是报错，启动方没有独立来源。D340 保留非零、路径、本次阶段和原因、命令、实际程序、退出 7 及停未确认进程，只换原有抓整屏正文及字节数断言；缺独立原文须如实说明。发布失败则可单独取得 `common.sh:4070–4082` 写临时记录或改名操作的错误，以及启动方明确产生的发布错误，与窗口分开取证。实施须用真实诊断写入核对原文和尾随空行，不把“发布失败”一行替代已取得的操作报错；让这一步失败而诊断目录仍可写，才能核旧启动记录不变、没有成功声明、新进程停止。若故障同时使诊断文件不可写，只能在当前命令保留确知的错误并如实报未落盘，不能报已写入、也不能省略停止；不另造自动排障路径。
- **没有删除其他启动保障。** 正式 `agent-adapters:82–84,130–136` 要求原窗口输出，新增量对原条的收窄只限不能确认来源的混合输出。前置模板/程序检查和 tmux 调用原错误仍保留；`pm-lifecycle:156–158` 与 `common.sh:4092–4098,4568–4608` 的失败停止规则不变，旧场景“保窗”改为“保留诊断”，与当前执行一致。`git diff --exit-code "$b" HEAD -- skills/teamsmith openspec/specs` 退出 0；改的是变更方案，不是实际启动程序或正式规格。默认命令逐字兼容另由 V272 复审，本轮不以替身 266 或配置 98 项覆盖新诊断。

**BLOCKED: 请 P603 作者只修排障复现边界，PM 核对后再接受 D340 方案；其余两处写入和留证判断可保留。** 本轮无需改代码，无需重跑旧检查；原退出 7、发布失败真实报错、两文件在退出/失败不同情形的实际字节都待另行实施验证。

只读回执：`/var/tmp/p603-v271.LR5nj98M` 前后 `realpath -e .`、`stat -c '%d:%i:%a:%u' .`、`git rev-parse HEAD 'HEAD^{tree}' HEAD:openspec/changes/add-interaction-agent`、`GIT_OPTIONAL_LOCKS=0 git status --porcelain --ignored` 皆退出 0；路径相同，`61:494063621:700:1000`，`9adf73ada9183d3baa01e13e0c2435f3c1d2e1fa` / `120629c13d3933c82b1fd8a5fac895686b2821ec` / `f858fa62b12ae413b6814ef0c963e235b191c578`，状态空。对 `b=a4d77fb1665e0133e3fb43890c751acf9a82c0ad` 的 `git diff --check "$b" HEAD`、`git diff --name-status "$b" HEAD` 与任务书四件方案差异均退出 0，无空白错误、全变更七件。`git show "$c:skills/teamsmith/scripts/lib/common.sh"`、`git show "$c:skills/teamsmith/tests/smoke.sh"`（`c=494a6033847858ab3c5cc048e85d061bdd2913b0`）和定点读 D340、P603 报告、提案审查、两份正式规范均退出 0。未运行产品、OpenSpec、测试、Pi、模型、容器、联网或中央 review；未读真实配置或会话。此副本本轮已用毕，未处置，请 PM 按原安排保管。提交前同一账本扫描 `scope=published files=3689 hits=0 names=ok user=resolved`，退出 0；提交后结果只随通知。

## 12-30 06:44 UTC · D340 复现说明定点复核 · `d6960d081`

**第 153 行的反例已在方案中消除；D340 可接受。** `design.md:92`、`specs/agent-adapters/spec.md:74–78` 把日志原启动命令限定为核对程序路径和参数，不让用户换窗照抄。获准复现须在一次性测试项目，用独立状态和会话按必要参数另生成命令，不能在原项目运行；无法隔离或保留必要条件则明示不能复现。`tasks.md:33` 将“换窗照抄或在原项目执行”列为失败，并要求核对日志与失败提示两处。对照 `9adf73ada`，仅上述三处方案文字及 `docs/team/reports/P603-dev.md:41–48` 报告追加有差异；没有把原反例藏到另一条指引。其余上轮判断不重审，产品行为待实施后验证。

- 独立副本 `/var/tmp/p603-d340.84q5nMZb` 前后 `realpath -e .`、`stat -c '%d:%i:%a:%u' .`、`git rev-parse HEAD 'HEAD^{tree}' HEAD:openspec/changes/add-interaction-agent`、`GIT_OPTIONAL_LOCKS=0 git status --porcelain --ignored` 均退出 0。同一路径、`61:494079521:700:1000`、`d6960d081d7a6322d759ace61dc7d84adf524b14` / `7cec0a15135981d10d1e4f3768ab1828d3400f44` / `b1bf7f83e578feaf92207aa1bf66329ae76acd1a`；状态空。`git diff --check 9adf73ada HEAD` 退出 0 无输出；`git diff 9adf73ada HEAD` 退出 0、上述四件逐一核过。
- 在该副本设置 `TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"`，`openspec --version` 退出 0、`1.16.0`；`openspec validate add-interaction-agent --strict --no-interactive` 独立执行一次，退出 0，原文 `Change 'add-interaction-agent' is valid`。未执行排障命令、产品、测试、Pi、模型或容器；未重复 98/266。副本已用毕，未处置，由 PM 保管。提交前同一账本扫描 `scope=published files=3689 hits=0 names=ok user=resolved`，退出 0；提交后结果随通知。

## 12-30 06:50 UTC · P603 合入后原文复核 · `b770972db`

**D340 合入原文与已通过复审的版本一致。** `design.md:92`、变更的 `specs/agent-adapters/spec.md:74–78` 和 `tasks.md:33` 保留“原启动命令只核对、获准后在独立测试项目重现、无法隔离则不执行”；`design.md:91` 和增量规格 `:17–21,82–90` 仍禁止自定义退出和启动失败诊断两处复制混合画面。相对合入前 `c6ba57ce3` 无产品或正式规格差异。这是方案合入后逐字核对，不是产品验证。

- 独立副本 `/var/tmp/p603-merged-v271.U2nrC3GP`：前后 `realpath -e .`、`stat -c '%d:%i:%a:%u' .`、`git rev-parse HEAD 'HEAD^{tree}' HEAD:openspec/changes/add-interaction-agent`、`GIT_OPTIONAL_LOCKS=0 git status --porcelain --ignored` 均退出 0。路径相同，`61:494089825:700:1000`，`b770972db1f067ce6636d7160d44f5f5a721ffa9` / `33f7c11aeb92be92aefa9e810941b5eeb39f4bef` / `b1bf7f83e578feaf92207aa1bf66329ae76acd1a`，状态空。
- `git diff --check c6ba57ce3 HEAD && git diff --name-status c6ba57ce3 HEAD` 退出 0，无空白错误，12 件均在变更方案或团队记录。`git diff --exit-code d6960d081 HEAD -- openspec docs/team/reports/P603-dev.md`、`git diff --exit-code 651a0e8d0 HEAD -- docs/team/reports/V271-verify.md`、`git diff --exit-code c6ba57ce3 HEAD -- skills/teamsmith openspec/specs` 均退出 0、无输出。未重跑 OpenSpec、产品、模型或容器；副本已用毕、未处置。提交前同一账本扫描 `scope=published files=3689 hits=0 names=ok user=resolved`，退出 0；提交后结果随通知。
