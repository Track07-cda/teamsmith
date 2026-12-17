# V236 · 定时提醒与关键回复漏存

**12:25 UTC 独立实测复现：提醒先排队，Pi 在本次工作结束前就开始答复提醒，前一条有标记的答复未保存；先结束再收到提醒，前一条只保存一次，编号 1。** 两组会话都呈现“答复、定时提醒、下一条答复”连续三条，仅凭现场相邻记录仍不能断言当时的先后。原始事件与实际写入见末节。

### 初次静态审查

**P556 提出的漏存路径成立，但不能认定现场就是这条路径；建议保留真实提醒投递，只改变测试中提醒到期与答复结束的先后。** PM 核实了带标记答复 A 已正常结束、绑定后停在 `pending`，相邻条目确为 `team-reminder`；没有两者之间的 Pi 最终结束事件记录。下述结论来自源码，不是运行结果。

agent: verify · status: 独立复核及两组对照完成 · 2026-12-17 · branch: `task/V236-key-reply-interruption-review` · PR/MR: -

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

## 12:14 UTC 续办 · 仅准备，未运行

**两组对照已准备，尚无运行结果。** 保留上次静态结论。本次未启动 Pi、隔离环境、终端、测试、模型或校验程序，未操作待命或清理。`b0f91a54` 原独立检出仍干净，`skills/teamsmith` 树 `54c3f459`。本次只在本人私有目录准备 4 个文件和输入摘要，仓内只追加本报告。

- 依赖：从 `~/.bun/bin/pi` 的链接核至 `pi-coding-agent/dist/bundle/cli.js`，Pi 和 agent-core 仍为 1.10.0。直接取本机 `/usr/local/bin/node`（二进制版本串及配套头文件均为 24.22.1），不走席位包装命令。系统包清单为 tmux 3.7b-1、bubblewrap 0.11.2-2、Git 2.53.0-1、util-linux 2.42.4-1。私有入口直接提供原驱动所需的 `_P442_PI` 等参数，不运行整套外层脚本。
- 增量：`pair.mjs` 31 行控制两次用户问题、每次一条到期提醒；`observe.ts` 13 行只抄录事件，退出时一次写出。`run.sh` 19 行和 `inside.sh` 16 行负责隔离、拼接。取 `tests/remind-tool-real.mjs:1–12,24–102,142–275,329–335` 的现有回环服务、直接启动、扫描、终端、停止和提醒命令；另定只读测试目录、补离线与私有终端环境，原第 152 行末尾追加只读观察扩展。原测试、响应提供方、两个 PM 扩展与 Pi 不改，不拦截发送、不制造结束事件、不注册续跑处理器。原第 1036–1063 行的忙时保护保留为放行前核 G1、未观察和切换 G2，放行后本人读原始事件、观察次数及 G2 是否仍开，不让程序猜原因。
- 前提：两组各有独立项目、HOME、会话、待命与回复存储。均先收无标记启动答复，再输入同一普通问题并扣住 A 的回环响应。`after` 放行 A 并见其最终通知才添加提醒，保持 G1；`busy` 在 G1 提交、无观察时切换 G2 后才放行。前者预期只退 G1；后者预期保留 G2。**待命条件不同，不能单凭保存数差异归因**；须读 A 与 B 之间有无最终通知和新的活动开始、是否取消、条目绑定及确认记录。放行后 B 均无标记。首次异常停止，不自动再来一遍。
- 隔离与停止：`env -i` 不继承团队、终端、代理和凭据；仅挂载只读系统依赖、包目录、原技能与准备文件，运行输出单独可写，不挂载用户主目录、原项目状态或宿主终端地址。新 PID、网络等命名空间，先查网卡仅 `lo`，只监听 `127.0.0.1`，`--offline`、`PI_OFFLINE=1`、`DO_NOT_TRACK=1`，禁自动扩展和上下文，只用测试提供方。私有 `TMPDIR`、`TMUX_TMPDIR`、`tmux -S` 和项目内锁，不取共享锁。正常用原 `stop` 退出对应 Pi、关闭本组终端；异常由私有 PID 空间退出收走其余进程，外层 300 秒超时。系统允许创建用户命名空间不等于本次可用；若无法建隔离或网卡检查失败，在启动样本前停止，绝不退回宿主运行。

**授权后才可用的命令**（从本人工作树；`D` 为本次私有准备目录，实际路径单独交 PM）：

```sh
bash "$D/plan/run.sh" bee775cdcc5381504964b6ffc5a9b294c75da15af6c1ded5de5497ede5b70ad8
```

`sha256sum` 只生成了 `inputs.sha256` 和上列该清单摘要，未运行校验；入口脚本摘要 `1ac8e57755137425a17dd9e0505321294787cee4e9ec1e1d1285e86e53e98873`。入口将核固定提交、技能目录无差异、清单及其中 21 项输入；独占创建 `out`，不能覆盖前次。拟留原件：`out/{run.log,network.txt,driver.mjs}`；`out/evidence/{after,busy}/` 的 `order.jsonl`、`events.jsonl`、`requests.jsonl`、`launch.txt`、各命令输出及忙组的 `bound.json`、`before-release.json`；`out/work/{after,busy}/` 的私有会话、`done` 及 `.pi/team/state/` 下的 `inbox-watch.log`、`reminders/state.json`、`reply-capture/` 和 `key-replies/`。原件均不进仓。

## 12:21 UTC 一次实测 · 启动前停止

**BLOCKED: 验证环境缺少 `awk` 的中间链接，两组均未启动；没有产品运行结论。** 唯一一次 `team_bg_run` 原样执行上节命令，`team_bg_wait V236-pair` 返回 `exit=1 after 12.3s`。已通过入口的版本与清单检查，进入隔离环境，`out/run.log` 仅两行：

```text
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 qdisc noqueue state UNKNOWN mode DEFAULT group default qlen 1000\    link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00
/plan/inside.sh: line 5: awk: command not found
```

`ip` 仅列已启用的回环网卡，随后用于核对网卡名的命令失败。只读 `ls -l`、`readlink -f` 确认 `/usr/bin/awk → /etc/alternatives/awk → /usr/bin/mawk`；`plan/run.sh:15–17` 挂入 `/usr` 但未提供中间链接。`out/` 只生成 `run.log`（211 字节，SHA-256 `fa98f8d82f56421e6208a6023ab767cd30d710a1443dab0ea77bea60571f8489`）和 `network.txt`（163 字节，`f5cd82f826835002d3832cf95ea8e3281342b62d9c6ef2f78a83a40f7d766969`），未走到 `inside.sh:8–16` 创建项目目录及启动驱动。Pi、终端、两个扩展均未启动，零请求；未操作任何待命，未取得提醒、答复、资格或写入次数证据。不能把未运行判为零次保存。

按授权停止，未降级、未重试、未清理。建议 PM 另行安排仅在隔离环境补该链接，保留原失败和新旧清单差异后再决定是否执行；本次未改脚本。

## 12:22 UTC 续办 · 新目录准备完毕，未再运行

**仅在新私有目录的 `plan/run.sh` 更换自身目录并加一行 `--symlink /usr/bin/mawk /etc/alternatives/awk`。** 目标是原先只读 `/usr` 已有的可执行文件，不挂载宿主的 alternatives 目录，不改变可见目录、网络、进程或样本。原 `inputs.sha256`、`out/run.log`、`out/network.txt` 摘要分别仍以 `bee775cd`、`fa98f8d8`、`f5cd82f8` 开头；旧目录未写入，新目录无 `out`。

- 新目录保留 `run.sh.diff` 和 `inputs.sha256.diff`，用 `diff -U0` 与旧版比较：4 个准备文件换路径，仅 `run.sh` 内容变动，`inside.sh`、`pair.mjs`、`observe.ts` 字节摘要不变。其余 17 项原输入路径、摘要不变，新增第 22 项 `/usr/bin/mawk`，摘要 `094cdcbd065029bf296201180c2ca69fa4ce61b06f61d09d2c70a01800d99a80`。新入口摘要 `fbf1844ab06aace37c00ef89ba052ad5bd9e58817990486d752329dfcb0d32f6`。
- `find` 枚举系统命令目录中经 `/etc/alternatives/` 的链接，`ls -l` 及调用处核对：`ip`、`tee`、`mkdir`、`env`、`bash`、`tmux`、`git`、`getconf`、`flock` 都在 `/usr`；`sh → dash`、`node → /usr/local/bin/node` 均不经过 alternatives。原启动、回环控制、PM 身份核验、写入和提醒相关入口未见另一个必须通过 alternatives 的命令（`plan/inside.sh:4–16`，`tests/remind-tool-real.mjs:46–55,142–179,230–275`，`scripts/reply-capture.mjs:304,544–564,599`，`extension/team-inbox-watch.ts:121,281`）。这是路径检查，不是运行证明。

新清单已生成；以下命令仅供另行授权，`D` 指本次新目录。未启动隔离、程序或校验，未重试。

```sh
bash "$D/plan/run.sh" 730de98ac03cdec6aca2346065ba7d29688def2d01bf10b407f963119353e793
```

## 12:25 UTC 补验 · 已复现，不能用相邻条目反推现场顺序

**确证的是同一活动内被下一条助手消息取代，未进入写入；不是写入命令报错。** 按上节原命令只启动一次，`team_bg_wait V236-pair-new` 返回 `exit=0 after 11.1s`；初次环境失败仍单列，不合并为本次结果。新目录 `out/run.log` 只有 `lo` 已启用和 `remind-tool-real: pi=/opt/bin/pi`。22 项清单匹配后才进入隔离；`launch.txt` 均为 Pi 1.10.0 对应入口、原 `team-inbox-watch.ts` 与 `team-reply.ts` 等 PM 扩展、`--offline`、回环受控提供方及末位记录器。两组各 3 次本机 `controlled` 请求，无外部模型；`done` 均为 0，启动错误输出均空，`inbox-watch.log` 以 stopped 结束，回复扩展退出原因为 `session shutdown`。

逐组读 `out/evidence/<组>/order.jsonl`，下列数字是原始事件序号。两组均为 11 启动答复已结束，12 普通用户启动，16–18 A 开始、正常 stop、按实际条目编号绑定，无工具。分别核过 `out/work/<组>/` 下私有会话的条目与父子关系、`.pi/team/state/reply-capture/` 的唯一来源和 `requests.jsonl` 第 3 条，A 去标记后均为同样 3 字节，B 的请求中仍为该正文及完整提醒。

| 组 | 事件先后 | 实际写入 |
|---|---|---|
| `after` | 18 队列空，19 `agent_end`，20 `agent_settled(false)`，21 本批提醒另起活动，23 提醒进入，25 助手 B 开始，29 再次正常结束 | A 有 `settledLeaf` 指向 18 的条目、一次尝试、`saved` 和编号 1。`key-replies/index.v1` 4096 字节，仅编号 1，所指正文 3 字节，与 A 及索引 SHA-256 一致。B 未保存 |
| `busy` | 18 队列中已有本批完整提醒，19 提醒进入，21 助手 B 开始，22–23 B 正常结束，24–25 才 `agent_end → agent_settled(false)`。A、B 间无最终结束或新活动开始 | A 的 18 号事件所绑定条目仍 `pending`，无 `settledLeaf`、尝试或编号，未生成 `key-replies` 存储。B 未保存 |

- 两组的 `events.jsonl`、`inbox-watch.log`、`reminders/state.json` 分别与对应提醒事件的会话、批次、随机值、有序成员一致，各一次提交、一次进入、一次 `remind-observed`，均 `spent` 且 `rightSpentBy=wake`。`after` 的 G1 只自动退出一次；`busy/bound.json` 为 G1，`before-release.json` 为 G2，原批仍绑定 G1、尚未观察；最终为 `generation-ambiguous`，G2 保持开启。两组待命状态不同，判断依据是 18 至 B 开始的事件及对应条目，不是待命结果或时间差。
- 原件 SHA-256 前 16 位，按 `after`、`busy` 排列：`order.jsonl` 为 `a4fdade57ccc24df`、`97da559b1db9f650`；回复来源文件为 `f078861e21f7ac7b`、`062fbd10cffc2ff7`。正常组索引 `eaf2df2557e9d30b`，正文 `d3b98e5e16ad40a1`。两次目录原件均留原处，固定检出仍干净。

**Final assessment：对照验证通过，漏存机制复现；现场唯一归因仍证据不足。** 两组都符合现行 `key-replies:259,265–268` 和 `agent-self-reminder:100–116,124–128`；若要让两条答复都独立保留，需先决定提醒何时另起活动，不能将一次未取得资格解释为需要补发。未改产品、现用团队或真实待命。
