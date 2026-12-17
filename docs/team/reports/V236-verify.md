# V236 · 定时提醒与关键回复漏存

**P556 提出的漏存路径成立，但不能认定现场就是这条路径；建议保留真实提醒投递，只改变测试中提醒到期与答复结束的先后。** PM 核实了带标记答复 A 已正常结束、绑定后停在 `pending`，相邻条目确为 `team-reminder`；没有两者之间的 Pi 最终结束事件记录。下述结论来自源码，不是运行结果。

agent: verify · status: 静态复核完成 · 2026-12-17 · branch: `task/V236-key-reply-interruption-review` · PR/MR: -

## 哪个事实能区分两条路径

仓内实现路径相对 `skills/teamsmith/`。S、T 分别为已安装 `pi-coding-agent/dist/core/agent-session.js` 和 `extensions/types.d.ts`（同一 `core` 目录），L 为 `pi-agent-core/dist/agent-loop.js`。两包 `package.json:3` 均为 1.10.0，亦核过 CLI 包内 `dist/bundle/chunks/chunk-A6IMDCBN.js:535,860,862,865,874` 的对应分支；不能据此鉴定现场进程版本。

- **忙时先排队**：`scripts/lib/common.sh:3397–3407` 加载的 `extension/team-inbox-watch.ts:1347–1376,1568–1569` 固定批次后直接提交 `followUp`。S:2006–2033、L:118–126,184–212 表明，Pi 可以在 A 的 `turn_end` 后才取出提醒，发出其 `message_start`，接着开始助手答复 B，最后才 `agent_settled`。**取代 A 的是 B 的助手开始事件，不是提醒本身**。即使 B 无标记或失败也不回找 A，符合 `openspec/specs/key-replies/spec.md:257–273`。
- **另起活动**：单一提醒、无其他输入时，应见 `turn_end(A) → agent_settled(aborted=false) → before_agent_start(custom，匹配该批) → 提醒 message_start → 助手 B 开始`。即使在最终通知中请求新活动，Pi 也先完成全部通知。反之，低层 `agent_end/start`、重置的轮号或队列预览都不能证明另起活动；重试和续跑可在同一活动内跨低层循环（T:778–794,839–848,870–878；S:755–778,974–995,1530–1596,1638–1695）。
- **反向核对**：`extension/team-reply.ts:89–109`、`scripts/reply-capture.mjs:376–445,461–500` 按 `turn_end.messageEntryId` 绑定，最终通知时重新核对身份、分支和最后一条，先记资格再记尝试。记录完整时，A 仍为 `pending` 排除这条来源已尝试写入，不排除最终通知带取消标志、身份复查失败、活动被重置或资格写入失败。相邻条目的时间是追加时间，不是提交时间（S:827–846,2006–2018；`dist/core/session-manager.js:988–999`）。不能由间隔、正文已去标记或相邻类型推出排队顺序、批次已获确认或唯一原因。

## 最短反证：两组都不挪动发送调用

**修正 P556 报告第 51 行的对照。** 把真实调用移进最终通知已经改变了被测行为，不能再用原来的 `intent-sent` 证明忙时已提交。只需复用 `tests/remind-tool-real.mjs:73–96,145–161,176–178,230–241,329–335,1036–1063` 的私有项目、独立 tmux、真实 PM、回环响应和放行开关。两组各从空存储开始；保持 `team-inbox-watch.ts` 和 `team-reply.ts` 原样，其他通知无输入。首轮无标记并结束后，以相同普通用户提示触发 A，回环端先扣住其响应；A 固定为唯一有效末行标记、无工具的 stop，B 为普通无标记 stop。只用私有待命 G1、同一份测试提醒和真实到期扫描，不用真实模型或外网。

| 组别 | 只由外部驱动决定的顺序 | 可推翻的预测 |
|---|---|---|
| 正常 | 放行 A，见该次最终通知且未取消，再添加提醒并让扫描入队，不等写入回执才发提醒 | 另起活动；A 有结束见证、一次尝试、`status=saved, no=1`，存储仅新增 A；提醒确认一次，仍绑定的 G1 只退出一次 |
| 提醒先排队 | A 请求仍被扣住时添加提醒；同批 G1 `intent` 和真实 `intent-sent` 均已出现，尚无对应消息开始及观察；手动关再开成 G2，才放行 A | A 绑定后、B 开始前无最终通知也无另一次活动开始，B 后才正常结束；A 为 `pending`，无见证、尝试、编号或新增保存；原批只确认一次、`generation-ambiguous`，G2 仍开 |

**取证不能代替投递。** 现有 `tests/fixtures/remind-tool-provider.ts:65–73` 默认不记助手开始、条目编号、启动类型或取消位；`tests/fixtures/reply-capture-provider.ts:46–68` 的排队例注入的是用户消息，还注册了可续跑的处理器。不能直接把两例拼成实测。建议仅在测试端沿用后加载的记录器，同步按序复制原事件必要字段到内存，结束后保存原件；不拦截发送、不在回调里等待、发消息或返回修改，不新增 `agent_before_settle` 处理器（S:1673–1695 有不同执行分支）。用外部放行保证先后，不以观察耗时判定。

- 留存两组从 A 启动至 B 最终结束的开始类型、消息角色与类型、结束原因、工具、`turn_end` 编号及队列预览、最终取消位。忙时预览能正向核对同批已排队，不能凭空预览否定后续到达（S:559–591,684–705）。按会话与条目编号对照 A 去标记后的记录及 B 请求历史。正常退出等异步写入结束，再核尝试、回执编号、索引增量和原文，不能在 B 开始时就断言写入失败（`extension/team-reply.ts:106–109`；`tests/reply-capture-real.mjs:188–210`）。
- 按批次、随机值、会话、有序成员和完整测试文本核对一次实际提醒 `message_start`，一次 `remind-observed`、一次权利消耗及绑定代次。以批次记录为准，不把 API 返回或记录器写日志的时点当成唤醒（`extension/team-inbox-watch.ts:1418–1445`；`scripts/remind-store.mjs:318–363`）。若忙组确已先正常结束另开活动却仍漏存，或正常组同样停在 `pending`，停止按提醒覆盖归因，查身份、分支与资格写入；缺事件、混入其他续跑或未证实忙时提交则证据不足。

## 对修复范围的判断

未找到既在忙时按原样提交、又保证独立启动的现成选项。`steer` 可更早介入；`nextTurn` 不主动启动，准备中的活动还可能直接带入它；`triggerTurn:false` 是追加，不走提醒扩展依赖的事件路径（T:1325–1329；S:721–725,1618–1620,2016–2062）。改在 `turn_end` 保存或遇提醒即保存会误发随后被普通续答、工具或取消淘汰的内容；不能补发历史 `pending`（`tests/reply-capture.mjs:258–284`；D213–216）。

等空闲才固定批次可能绑定 G2，此时退出 G2 按新绑定反而合法，却改变了原有 G1 的结果；先固定再等则改变实际提交时点，超过观察期限可转 `unknown`，仍允许匹配的迟到事件，但不能自动重发（`scripts/remind-store.mjs:185–199,241–275,332–350`；`openspec/specs/agent-self-reminder/spec.md:46,64,98–140`）。因此本轮只建议做上述对照，不据此改投递或保存规则。

## 静态验收与交付

唯一交付 `docs/team/reports/V236-verify.md`。按 D295 区分：范围与机制核对通过，现场因果证据不足，对照方法需上述修正。`change: -`，无实施或修复前后实测；本检出无生成的 verify 指引，按现行两份规格核对。CRITICAL 0 · WARNING 1（原对照改变提交时点）· SUGGESTION 0。仅限静态调查，不作实施验收。

```text
$ git -C <固定检出> rev-parse --short=8 HEAD
b0f91a54
$ git -C <固定检出> status --short                 # 无输出
$ git -C <固定检出> diff --name-status 101e072e HEAD
A  docs/team/reports/P556-dev2.md
$ git -C <固定检出> diff --check 101e072e HEAD
无输出，退出 0
$ git diff --check && git diff --cached --check
无输出，退出 0
$ rg -c '<私有绝对路径、网址、UUID、长十六进制串、现场时间、控制行、凭据及个人邮箱模式>' docs/team/reports/V236-verify.md
无匹配，退出 1；逐段复核无真实身份、会话内容或现场标识。
```

本席位 PATH 未找到 `pi`；安装包 CLI 入口、Node 和 tmux 文件可见，后续按 `tests/remind-tool-real.sh:149–161` 显式指定 `P442_PI`，实际启动及组合场景未验证。按任务书未运行程序、测试、`team review` 或 `ledger-ban`，未读现场数据。
