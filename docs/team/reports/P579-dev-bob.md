# P579 · 修复新项目首次显式新开 PM 时关键回复漏存与提醒工具缺失

agent: dev-bob   status: DELIVERED（仅静态；待非实施者独立复验）   time: 2026-12-20 UTC
branch: `task/P579-first-pm-session-capture`   PR/MR: -

**结论：启动登记后、首条输入前可能存在超过 5 秒的空档，且提供方不一定会调用 `onPayload`。修订后的 `team-remind.ts` 不再监听 `before_provider_request` 或依赖 `onPayload`：目录尚不存在的 `session_start(reason=startup)` 首次登记仍保留 direct 工具和登记证据，只置 `startupRefreshPending`、暂不启动 5 秒心跳；由 Pi 自身的 `agent_settled` 生命周期事件在会话运行结束时完成首次严格复核。** 收到 `agent_settled` 时若仍 pending：会话父目录仍不存在则保持 pending（纯 custom 开场尚未写入 user/assistant 记录、取消早于写入等“尚未建立”情形，不误判为既有目录丢失）；目录存在则调用既有严格 `refresh(ctx)`，严格解析身份、比对身份、发布新的 `registered/direct` 证据、清除 pending 并启动原 5000 ms 心跳；严格失败沿用 `hide`。已有目录启动的会话仍立即启动心跳；`reload/new/resume/fork`、工具执行、配置回退等路径都不携带首次例外。未引入 context 监听、未复制或修改会话正文、请求内容或工具清单，未增加多套兜底、重试或等待。本轮仅静态阅读、实现和报告。

## Deliverables

| Path | What |
|---|---|
| `skills/teamsmith/extension/team-remind.ts` | 移除 `before_provider_request` 处理器，改为 pending 状态下的 `agent_settled` 严格复核；目录仍缺失时保持 pending，目录存在后复用原 `refresh`/心跳；其余身份与隐藏规则不变。 |
| `docs/team/reports/P579-dev-bob.md` | 本报告：20:43 修订说明、事件顺序与开销、纯 custom/取消/结束路径、纠错后的回复再核时点与反例、真实静态检查。 |

## 改动与事件顺序

- **启动阶段（`team-remind.ts`）**：`session_start(reason=startup)` 首次登记仍使用已审查的 `allowMissingSessionDirectory` 选项；`deferHeartbeat = allowMissingSessionDirectory && !existsSync(dirname(candidate.sessionFile))` 仅在目录尚不存在时为真。此时不启动定时器，保留 `active`/direct 工具与一次 `registered/direct` 证据，置 `startupRefreshPending`。目录存在（已有会话、空目录、默认 `-c`、启动时已建目录）仍立即 `startHeartbeat(ctx)`，5000 ms 间隔不变；`startHeartbeat` 用 `if (heartbeat) return` 防重复，`activate`、`hide`、启动失败和 `session_shutdown` 均停止/清理。
- **恢复事件与顺序（`agent_settled`）**：Pi 1.10.0 的 `_startRun` 在运行结束的 `finally` 调用 `_emitAgentSettled()`，覆盖正常结束、错误返回和中止/取消路径；若 `_prepareRun` 本身抛错则不进入该 `finally`。事件对象为 `{type, aborted}`，不含会话正文；处理器只读取 `ctx` 的 sessionManager 标识并做既有严格解析，不复制历史、不改请求或工具清单。`message_end` 的扩展回调先于 `SessionManager` 持久化，因此不能把该回调或 provider 调用当作已落盘证明；而 `agent_settled` 发生在 `agent.prompt` 完成之后，user/assistant 消息已按 Pi 规则写入（默认会话目录首次写入在此时已建立）。处理器只在 `startupRefreshPending` 且 `active`/`expected` 存在时动作：若目录仍不存在，保持 pending；若目录存在，调用严格 `refresh(ctx)`。
- **严格复核内容**：`refresh(ctx)` 不改动：调用 `resolveRemindIdentity(context(ctx), process.env)`（不含 `allowMissingSessionDirectory`），按 `sameRemindIdentity` 比对，成功后 `publish('registered', 'direct')`、清除 pending、启动原 5 秒心跳；失败调用既有 `hide('PM identity could not be revalidated')`。首次在 pending 中执行时同样严格，失败不会用首次登记例外放行；若目录不存在而未调用 `refresh`，不会发布新证据、不会启动心跳，也不会把缺失目录当作已验证。
- **工具执行与后续路径**：`execute` 的 `verify(ctx)` 仍先严格解析 `requireLaunch: true`、比对身份、刷新证据；严格成功后才清除 pending、启动心跳并调用 `runReminderAuthority`；严格失败抛错且发生在提醒数据访问之前。`refresh`（心跳）、`before_agent_start` 的回退 `activate`、配置错误的 `checkConfiguration: false` 回退均不带首次例外。`reload/new/resume/fork` 仍严格拒绝缺失目录。
- **开销与内容**：没有注册 `context` 监听，因此不会因监听触发 Pi 对请求历史的额外复制；`agent_settled` 的处理器在 pending 清零后每个运行结束仅做一次布尔检查，不读取/修改 `event` 内容，不触碰会话文件正文、提醒数据或工具清单。没有新增依赖、等待、重试定时器或第二套兜底。
- **影响面与测试形状**：本轮只改 `extension/team-remind.ts` 和本人报告；未改 `reply-capture.mjs`、`remind-capability.mjs`、`team-reply.ts`、测试、规格、注入、提醒发送与保存规则。既有 `team-remind.ts` 测试锚点（`publish('error', ...)`、`pi.registerTool(definition('direct') as any)`）保持；未新增测试套件。扩展源码指纹更新；已在运行的旧 PM 需重载/重启加载新源码。

## 边界、反例与纠错

- **纯 custom 开场未建目录**：Pi 的 custom 开篇通过 `appendCustomMessageEntry` 持久化，不满足 `SessionManager._hasConversation()`（仅 user/assistant 计入），所以首请求前目录可以仍不存在。首请求的 `team_remind` 仍为 direct 可见；`context` 未被监听，不会因缺失目录隐藏工具。若随后首答（assistant 消息）持久化，目录在 `agent_settled` 前已建立，处理器严格刷新通过、更新证据并启动心跳；若首轮在写入前取消/结束，`agent_settled` 仍按目录是否已存在决定：不存在时保持 pending、不隐藏、不启动心跳，工具调用仍被严格 `verify` 拒绝；若目录已存在（例如用户消息已持久化）则严格刷新并恢复心跳。
- **“尚未建立”与“既有目录丢失”**：pending 且会话父目录不存在表示从未确认过目录（例如纯 custom 尚无 user/assistant 写入），保持 pending 不当作丢失；启动时目录已存在而立即心跳、或 pending 严格刷新成功后，目录才被视为已确认，此后严格 `refresh` 或工具校验再见缺失/无效路径会 `hide` 或拒绝，不会沿用首次例外。pending 时若目录存在但严格解析因符号链接、非目录、身份/配置/进程不符等失败，`refresh` 仍走既有 `hide`，不因 pending 放行。
- **无首条输入、空闲与会话关闭**：没有输入就没有 `agent_settled`，pending 不启动心跳、不伪造新证据；一次登记的 20 秒诊断有效期到期后 doctor 按 TTL 显示未知/过期，这是诚实状态，不是再次隐藏工具。`session_shutdown` 停止（不存在的）定时器、清除 pending、隐藏并移除本代证据；无遗留定时器或错误状态。
- **回复再核时点（纠正）**：`ReplyCapture.end` 先解析并清理标记，再判断是否可保存；`eligibleHost` 成功后仅缓存到当前活动的 `activity.verified`，同一活动内的 `end`/`turn` 可复用，`settled` 在调用 `eligibleHost` 前先清空 `this.activity`，因此 `settled` 不复用缓存、重新走 `verify`；`recover`、`attempt` 及 writer 调用前同样重新严格 `verify`。若目录在缓存检查后、下一次严格复核前被移除，可能留下暂存 intent/pending，但缺失目录不会让这些路径取得新资格或写入；`settled` 后恢复严格拒绝，初始目录缺失时不进入初始 `recover`。
- **前一版两处反例已纠正**：只去掉 `team-reply.ts` 的首次登记选项只影响关键回复，不会让独立加载的 `team-remind.ts` 失去自己的选项；只忽略 `ENOENT` 不等于会放行符号链接/非目录，已存在组件由共享 `safeDirectory` 主动抛出 `unsafe directory ancestry`。此外，不能把“提供方调用”与“目录已建立”当作无条件事实：非 Pi 核心提供方可不调用 `onPayload`，纯 custom 开篇也不因首条消息而建目录；当前实现都不依赖这些假设。

## 未实测部分

按任务书仅静态阅读、实现和报告：未运行产品、行为测试、Pi、模型、容器、网络或终端控制，未重跑 V253 三组，未实测 `agent_settled` 与等待/取消真实时序、20 秒 TTL 后的 doctor 显示。独立验证者应覆盖：

- 缺目录、首输入前等待超过原 20 秒证据有效期，分别经正常回环和无 `onPayload` 的一次普通用户对话，验证从未调用 `team_remind` 也会在 `agent_settled` 后重新登记、证据更新、启动并按 5 秒持续复核；随后目录丢失会隐藏/拒绝，退出无遗留。
- 首请求工具清单中 `team_remind` 可见；目录未建时首轮工具执行前严格拒绝且不碰提醒数据；纯 custom 开场未建目录、随后首答写入恢复，以及首轮取消/结束（含目录未建与用户消息已持久化两种）不留错误状态；多份定时检查/重复 `agent_settled` 不产生多定时器。
- 已有会话/目录存在、重载/切换/fork、已确认目录后来丢失、无首条输入超过 20 秒、非目录/符号链接/错误身份等既有正反例。

## Verification evidence（报告提交前）

在本人任务工作树 `task/P579-first-pm-session-capture` 执行：

```text
$ git diff --check
# 无输出
$ echo $?
0
$ git diff --cached --check
# 无输出
$ echo $?
0
$ /usr/local/bin/node --check skills/teamsmith/scripts/reply-capture.mjs
# 无输出
$ echo $?
0
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=… scope=published files=3577 hits=0 names=ok user=resolved
$ echo $?
0
```

- Verdict: 静态检查通过；运行时行为 not run。
- Notes: 未运行产品、行为测试、Pi、模型、容器、网络或终端控制；未验证 `agent_settled` 现场顺序、V253 三组或 TTL 显示。报告提交前隐私扫描输出为本树 `files=3577 hits=0 rc=0`；最终提交后的执行前后记录另行私存，不预写进本报告。
- Ledger ban: 固定验收行在本任务工作树、本分支树的报告提交前实跑；输出省略本机根路径。

## Flip evidence（静态预期，作者未运行）

- 反向变异预期：撤去 `team-remind.ts` 的 `agent_settled` 处理器或 `refresh(ctx)` 启动/清除 pending，会使缺目录、首输入前等待超过 20 秒、无 `onPayload` 的普通对话在首轮结束后仍不更新证据/不启动心跳；把 pending 缺失目录直接当作已确认目录或把允许选项传给 `refresh`/`verify`，会让已确认目录丢失后的严格反例错误通过；把 `agent_settled` 处理器改成读改 `event`/请求内容会违反不触碰正文与工具清单的约束；撤去 `safeDirectory` 祖先校验才会让非目录/符号链接路径被错误接受。以上均未执行，留待独立验证者。

## Decisions and deviations

- 按 20:43 UTC 第二次独立审查退修：只改 `extension/team-remind.ts` 和本人报告；取消 `before_provider_request`/`onPayload` 依赖，采用 Pi 自身的 `agent_settled` 事件；不监听 `context`，避免每次请求复制历史；不延迟、不预建目录、不重试、不增加兜底；不修改回复逻辑、通用身份检查、提醒发送或保存规则。
- 分支保留此前所有修订提交（`c98841571`、`83901ae6d`、`7ef13a6a3`、`85e0c12ff`、`40c7fb5aa`、`0917d4c16`）；本轮实现与报告分步提交。

## Suggested next steps

- PM 派原验证者在独立副本按“未实测部分”复验本轮恢复时机、纯 custom/取消路径及既有正反例；作者未准备、未执行运行时证据。最终提交后的隐私检查原件在新建 `/var/tmp` 专用目录，另行告知 PM 位置。
