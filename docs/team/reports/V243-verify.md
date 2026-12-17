# V243 · 关键答复逐条保留：候选源码审阅

**不建议在 `b23b614d` 上启动实测。** 有一类完整答复会因内存与文件对空值的表示不同而永远留在待定状态；另有一项检查会在产品正确排除工具说明时读不存在的文件，导致正常版和还原版都报错。以下为静态反例，未运行产品或测试。

agent: verify · phase: verify · 2026-12-17 · branch: `task/V243-retain-complete-key-replies-verify` · PR/MR: -

仅交 `docs/team/reports/V243-verify.md`。使用项目生成的 `openspec-verify-change` 审阅 `retain-complete-key-replies`。以下仓内产品路径相对 `skills/teamsmith/`；Pi 路径相对本机 1.10.0 各包，S 为 coding-agent 的 `dist/core/agent-session.js`，L 为 agent-core 的 `dist/agent-loop.js`。

## OpenSpec assessment

| 维度 | 结果 | 依据 |
|---|---|---|
| 完整性 | 勾选 5/6，三条 MODIFIED 均有对应改动 | 1.1–1.3 对应捕获与状态检查，1.4 三处指引，2.1 原 Pi 入口；勾选不代表已执行。2.2 未勾，见 C3。 |
| 正确性 | 3/3 已定位，不能判通过 | `key-replies` 现行 259、266–268 按新规格 5–36 判；`verification` 现行 1352、1528、1590、2206–2207 按新规格 153–163、429–432 判。实际场景及反证未验。 |
| 一致性 | 分开当前消息与本轮已绑定来源，仍用原记录和写入路径；有下述偏差 | 仅七份指定文件、五处勾选和实施报告；未改扩展、提醒、存储或正式规格。无新增命令、配置或测试入口。 |

## CRITICAL

**C1 · 产品不符：有效来源在最终核对时变成永久待定。** `scripts/reply-capture.mjs:399–409,423–428` 先用内存消息核对本条。若无工具的正常 `stop` 含一个非文本块，其可选属性显式为 `undefined`，随后为合法带标记正文，首次核对两边都有该属性，可以绑定。记录经 252、263 的 JSON 写读后该属性消失；Pi `session-manager.js:845–877,1049–1050` 的 `getEntry` 仍返回内存对象。349–357 对非文本块作严格深比较，**新加的 459–466 因此跳过这条**。477–507 只恢复 `eligible`，重启后也救不回 `pending`。基线 433–440 先给资格，虽当时的恢复比较也会不等，但重载双方均从文件读取后还能恢复。

这不是假设 Pi 必须提供非法消息：pi-ai `dist/api/google-generative-ai.js:88–101,224`、`google-vertex.js:91–104` 会建立带 `thinkingSignature: undefined` 的块，`google-shared.js:119–145` 允许该块没有签名，签名可只在最后的另一块。`lazy.js:25–38`、L:313–326 不作 JSON 往返。这里只核代码可产生的形状，不推断线上发生率。建议在原 `sameReplyMessage` 对非文本块按相同持久化表示比较，保留真实字段差异、块顺序和文本规则；用已有双条用例让一条带该空属性，核两条均可保存，不改 Pi、存储或历史记录。

**C2 · 验证方法有误：独立工具例必读空路径。** `tests/reply-capture.mjs:211–227,245,419–425` 每例从空目录开始。此例唯一消息为 `toolUse`，产品 304、402 在创建文件前返回，413–415 没有意图，474–505 的恢复按 235–245 默认不创建。于是 424 的 `records(f)` 必经 227 的 `readFileSync` 触发 `ENOENT`，还没查空列表。1035–1038、1062–1063 会计失败，1003–1006 的还原也跑同一组。建议只把 424 的记录数判断换为 266 已有的 `!existsSync(f.journal.path)`，保留清理、工具、零调用和空列表，不给通用读取加兜底。

**C3 · 2.2 尚未完成，属已安排的后续工作，不是本轮漏跑。** 修订后由非实施者在指定版本完成只存末条、提前给资格、忽略整轮取消的具名失败及还原；C2 的文件错误不能算任何一项反证。保留原解析、竞争、崩溃、分支及重复加载反证。

## WARNING

**W1 · 同文两次不能证明两条各一次。** `tests/reply-capture.mjs:223,272–312,396–458` 只累计 `calls`，从产品记录取得编号再读正文。若同文 e1 被交给写入函数两次、e3 从未交付，却把第二次返回记在 e3，两个编号、正文、标题、总数仍都对。结束前只查 `pending` 和部分字段，提前填 `settledLeaf` 仍可漏过。488–543 的异常配对也只统计次数。建议复用现有测试侧写入函数，按实际传入的 `entryId` 留每次输入与对应退出码、原始返回；逐条对照预期来源、尝试、号与 `show --raw`，坏回执在改坏前留原返回。原六例结束前同时查无 `settledLeaf`、尝试、编号、调用和可读答复。无需产品埋点或按返回顺序配号。

**W2 · 授权替换的九例之外，原单条对照被改了。** 基线状态 276–280、294–306 分别检查单条成功后整轮取消并恢复，以及两个独立活动各自重复 end/turn/settled、恢复且依次获 1、2 号。候选 314–323 改为双条取消；426–459 把两条放到同一活动，另发第三条但没有该条重复与恢复。单条取消错误授予资格但写入失败，真实 Pi 的零索引检查也未必发现。按 `verification` 新稿 153–163 和设计 36–38，建议保留原单条及跨活动输入和断言，完整事件及等待改用新写法；同轮双条另在现有用例内核，不能把跨活动的有序编号要求套给并行写入。

**W3 · 真实 Pi 顺序只核到第二次消息结束。** `tests/reply-capture-real.mjs:178–192,219–245` 对齐了分组后的条目和正文，但 `end1, turn1, end2, settled, turn2, end3, turn3` 仍满足 241 的不等式；第三次请求即使漏了首答，243 也只查第二次。建议在原三例直接核过滤后的完整事件顺序、每次终态与 outcome、重试第三次请求的首答和无失败消息；保留原请求数、历史、编号及字节断言。观察器排在产品之后，`extensions/runner.js:828–834` 逐个等待，产品 528–530 的写入可能先于观察器记结束，不能据两份日志先后判早发。

## 逐项复核

- **真实事件。** 对照 `docs/extensions.md:663–695,715–786`、示例 `debug-provider.ts:66–85`、`trigger-compact.ts:27–40`、`titlebar-spinner.ts:47–55`。S:827–846,959–1028 先替换终稿再追加；L:145–212 工具完成后才给本条结果，排队可续答。S:559–601,990–994 用实际编号发一次边界，无编号则报错并不发，不能假定任意异常都有条目。L:148–158,313–326 的错误返回和 `agent.js:361–383` 的抛错补发在追加成功时均有结束路径。受控 503 的底层默认重试为零（`settings-manager.js:755–759`、pi-ai `utils/provider-retry.js:77–93`）；S:919–947,1647–1652,3254–3276 原始错误条目仍在，只从后续请求中移除，故预期三次 `completed/error/completed` 有依据。`fixtures/reply-capture-provider.ts:69` 原有 `willRetry` 不在扩展 `AgentEndEvent` 类型中，S:829,979–980 仅给公共监听者；这里记不到且无断言依赖，不影响新增字段，不代表类型检查通过。
- **六项状态、三项 Pi。** 基线状态 259–275 的普通、工具、错误、长度、单条中止从零改为仅前条，双成功从末条改为各自一次；候选 272–312 仍核清理和正文。原 Pi `queued/continued/retry` 从零改为第一条 1 号，真实入口 196–245,336–338 保留请求数 2/2/3；`tool` 仍零且查结果，`overallabort` 仍零且查取消。S:755–778,1555–1579,1673–1695,2133–2143 允许后条失败但整轮未取消；产品 450–454 仅接受显式 false 并先清活动再复核身份。状态 324–394 另核缺结束位、错号、旧同文、工具结果、缺结果数组与矛盾终态；原直接调用和退出点已补所消费字段。
- **来源、恢复、结果。** 383–448 按本次追加前位置、新编号和序号绑定，已确认编号的重投不占新意图，错配失效。291–295,456–507 核起点、来源、结束位置；`extension/team-reply.ts:71–115` 复核身份、限制加载者并在切换时清活动。状态 460–487,545–604,625–759 保留旧待定、离开结束位置、旧页、竞争、失主与中断路径。507–545 先持久登记每次尝试，再按来源与令牌独立接收结果；`scripts/replies.mjs:514–531,569–588` 锁内分号。成功、未确认候选号、坏回执不确定与忙未写仍分开，不自动重试。
- **提醒及指引。** `extension/team-inbox-watch.ts:1372–1376,1418–1429` 提交与实际进入分开；未动发送。原 Pi 例是用户排队或结束前续答，不是提醒。`references/protocol.md:231–244`、`templates/pm-prompt.md.tmpl:57–82`、`SKILL.md:63,313–323` 同为按读者标记、工具同条不发、整轮后每来源至多一次，保留手动补录。`tests/key-replies.sh:800–858,1260–1265,1339–1369,1605–1624` 的 guide/workflow/capture 只含指引示例、发布不阻断、状态脚本 `--all` 和有依赖才运行的私有 Pi；仍需核两份子日志、跳过与退出码，不是完整 §62。真实入口 31–34 的等待只限于外部条件，不能替代事件证据。

## 静态检查实录

```text
$ git -C <固定检出> rev-parse HEAD HEAD^{tree}
b23b614d47be9a2e4a385896a25ec8216f0852ce
1ab19bed22345915b999808388f419f24fc48fc6
$ git --no-optional-locks -C <固定检出> status --porcelain=v1
前后均空，HEAD 独立；基线 d2fb901f768c227bc45528535afc53f342456c3b
$ git diff --stat d2fb901f b23b614d
9 files changed, 515 insertions(+), 103 deletions(-)
$ git -C <固定检出> diff --check d2fb901f HEAD
无输出，退出 0。逐文件核完整差异，八笔提交均为实施席位。
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" list --json
root.source=nearest，唯一变更 in-progress 5/6
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" status --change retain-complete-key-replies --json
spec-driven，四类规划材料 done
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" instructions apply --change retain-complete-key-replies --json
progress={total:6,complete:5,remaining:1}，state=ready；以上三项均在固定检出退出 0
```

## Final assessment

CRITICAL 3（含后续 2.2）· WARNING 3 · SUGGESTION 0。**BLOCKED: 请 PM 将 C1、C2 和 W1–W3 交实施者在原文件内修订，再固定候选。** 此轮静态审阅完成，不接受为修复通过。按任务书未运行 `ledger-ban.sh`、类型检查、规格验证、`team review`、测试或改坏还原；未取候选三组（忙时提醒、提醒加工具、无提醒加工具）、合入版或发布前真实 PM 证据。原调查和实验不能替代这些实测。未改勾选、中央记录、候选或现场。

## 第二轮 · 仅复审 `b23b614d..1b579edf`

**五项修订均解决了首轮的静态反例，可以进入独立实测；尚不能判产品通过。** 首轮退回结论仅适用于旧版；本轮 C1、C2、W1–W3 无遗留阻塞，C3 仍待执行。只核六笔修订的四份文件及其直接影响，实施报告不作为运行证据。

```text
$ git --no-optional-locks -C <新固定检出> status -sb
## HEAD (no branch)
$ git -C <新固定检出> rev-parse HEAD HEAD^{tree}
1b579edf3b65407ba9a2f69b076fa5e591f40d96
40e22931b0a00e56062c052294669f95337a6163
$ git -C <新固定检出> diff --stat b23b614d HEAD
4 files changed, 191 insertions(+), 34 deletions(-)
$ git -C <新固定检出> diff --check b23b614d HEAD
无输出，退出 0；读完完整 diff 后 status --porcelain=v1 仍为空。
```

- **C1 已修。** `scripts/reply-capture.mjs:349–365` 仍逐位置核块数和类型，文本规则不变；非文本两端走与文件相同的 JSON 表示后深比较。显式 `undefined` 与缺项一致，但非空签名从 `sig-a` 改成 `sig-b` 仍不等，不能序列化则不匹配。`tests/reply-capture.mjs:323–350,545–562` 一正一反：双条用例查文件中已无该属性且两条各自可读，另一例先确认已绑定，再改实际签名并检查结束及恢复均无写入。不是简单忽略签名字段。
- **C2 已修。** 状态脚本 478–483 对只有工具说明的输入直接查无日志文件，仍查标记清除、工具块保留、零调用和空列表；没有放宽通用读取。该例不再因不存在的文件先报错。
- **W1 已修。** 状态脚本 223–230、251–273、303–350、449–477、519–544 在调用前取来源、标题和正文，完成后复制原始结果；逐条比来源集合、尝试、返回号、记录号及按号原文。把 e1 交两次替代 e3 会在来源列表处失败，互换两次成功回执的编号会在逐条核号处失败。并发场景不要求完成顺序。结束前查待定、无结束位置/尝试/编号、零调用和空列表。产品 307–325 原样传 `close(status, signal)`，正常退出的 `signal` 是 `null`，未发生启动错误的 `error` 才是 `undefined`，与新断言一致。状态脚本 590–669、777–795 区分退出 6 的候选号和原本成功但返回被改坏的编号；先复制 stdout 再改坏，仍查异常来源不重发。
- **W2 已修。** 状态脚本 351–376、485–544 恢复单条取消后恢复不写，以及两次独立活动各自重复结束通知、按次获 1/2 号；原实例先 `await drain()`，新实例 `recover()` 后等自身 `drain()`，与产品 535–552 登记及清除在途操作的顺序一致。同轮两条的取消和重复通知仍分别检查。
- **W3 已修。** `tests/reply-capture-real.mjs:219–257` 对排队、续答、重试分别要求 2/2/3 对助手结束与条目事件完整交替且只在最后结束活动；观察器 `fixtures/reply-capture-provider.ts:46–75` 只记助手 `message_end`，用户续答不会多算。重试要求 `stop/error/stop` 和 `completed/error/completed`，第二、第三次请求各只有一条助手历史且等于首条清理后正文。首轮所列提前结束或第三次漏首答均不能通过。这里证明的是待查的事件与请求内容，不以观察器的日志时间判写入早晚。

**后续最小准备建议，尚未执行。** 沿用设计 45–62 的 `guide,workflow,capture`，分别保留状态及真实 Pi 子日志、退出与跳过情况；2.2 只在私有副本改坏三处并逐一核具名失败、还原。三组组合观察不由该选择自动覆盖：分别从空存储开始，用私有 HOME、项目、终端、锁和离线回环，先固定输入、候选加载身份及记录方法；复用原忙时投递与续答工具样本，不改产品。保留最后一条结束前的待定证据、按来源可对应的实际调用和返回、会话及按号正文。隔离或归属无法证明即停。未准备运行材料、未运行任何测试或产品，未重做未变检查；三组观察、合入版核对、发布前一次性真实 PM 均未验。

## 17:13 UTC 续项 · 仅准备第一条选组命令

**材料已备妥，隔离环境还未启动，选组没有运行结果。** `D` 是本次唯一新建的私有目录，路径单交 PM。沿用第二轮固定检出，前后均为独立 HEAD、状态空，技能树 `12e987684faa6dfea9c0ae3af83625dc9c2bf0f2`。未准备 2.2 或三组组合观察。

- 取 `skills/teamsmith` 原目录副本，不带项目根、`.git` 或 `.pi`。`diff -qr` 无差异；按 `git ls-tree -r HEAD skills/teamsmith` 顺序逐文件 `git hash-object --no-filters --stdin-paths`，与 291 个 Git 对象号 `cmp` 一致。固定检出和副本实际模式均为 222 个 600、69 个 700，与树中的 100644/100755 执行位一一对应，不改权限。`bash -n` 分别查 `run.sh`、`plan/inside.sh`，均退出 0。生成 408 项 SHA-256 清单：291 份源码、93 份 Pi bundle、20 份依赖和包信息、4 份准备文件。外层脚本 `04bb7f57e4ff744236b6283afbcec8979f440045d8fea63693f6ff5401c8e6ea`，内层 `ec981a0120d3f7eca8b1511c0718ebc24b8d10b339fff405e61979c3fb2aea9d`。未运行准备脚本或启动前清单校验。
- 静态来源：Pi 链接到 `pi-coding-agent/dist/bundle/cli.js`，再加载同目录 `cli-runtime.js`，摘要前 16 位分别 `e79626f2dd6f94aa`、`9be6705f08effa8b`；Pi 与 agent-core 的包版本 1.10.0。拟在隔离内用 `/opt/bin/pi` 直连同一只读包，`/usr/local/bin/node` 配套头文件 24.22.1、二进制摘要前 16 位 `e32e2d16081cf644`。系统包清单为 bubblewrap 0.11.2-2、tmux 3.7b-1、Git 2.53.0-1、util-linux 2.42.4-1。核过 Python、Perl、终端描述文件及 `/usr/bin/awk → /etc/alternatives/awk → /usr/bin/mawk`；复用 V236 修正后的中间链接。不是运行时版本证明。
- 复用 V236/V240 的清空环境、新进程和网络空间、只读系统及包、私有输出做法。本次只挂 `source` 到只读 `/src`，原入口从该根读 `skills/teamsmith`；`tests/lib/reply-guard.sh:31–32,165–186` 检查的是隔离内根，不是现场。`check`、`run` 各自独占新建输出，分别把 `work` 挂到整个 `/var/tmp`，覆盖状态脚本 172、212、897、1053、1113 及真实脚本 14 的硬编码根。私有 HOME、TMPDIR、项目锁；不挂用户主目录、真实终端、共享锁或主检出。环境检查仅核只读挂载、非 root、路径、命令、包信息、摘要和仅有 `lo` 且启用，不启动 Pi、终端或产品。正跑前重复这些检查；真实脚本 14–26、63–70、92–108 用独立 `tmux -S`、每例新项目和 HOME、离线选项、受控提供方及 `127.0.0.1`，它重建子进程环境，不依赖外层离线变量透传。检查失败不回退宿主。

**分开授权的两条命令，均未执行。** 从本人工作树，`D` 由 PM 私信定位；第二条要求第一条同清单退出 0。每次只运行所授权的一条。

```sh
H=6058198b9af0798c7997b1a20ad89e851b9db3b45e99057b4e5b8fca5ad254b3
/usr/bin/bash "$D/run.sh" check "$H"
/usr/bin/bash "$D/run.sh" run "$H"
```

内部仅 `run` 在环境检查后执行 `TEAM_REPLY_EVIDENCE="$E/source" P396_EVIDENCE="$E/pi" P396_PI="$P396_PI" bash skills/teamsmith/tests/key-replies.sh --select guide,workflow,capture`。外层分别看 `check-out`、`run-out` 的 `run.log`、`status` 和 `work/network.txt`；正跑另核 `run-out/work/evidence/entry.status`、`source/{capture-source.log,capture-real-pi.log}` 和 `pi/` 原件。入口 `key-replies.sh:1605–1648` 收集失败后仍继续，状态脚本 `--all` 即使失败也会在依赖齐全时运行真实 Pi，最后还有隔离范围自检和前后比较。子程序各自也会继续其余样本和内置改坏、还原检查；这不是另跑 2.2。两份子日志在两者结束后才复制，未独立写退出码文件；以入口各自的成功行代表 0、失败行所列 `rc` 为非零，交叉核两份 `passed/failed` 尾行、外层退出和 `SKIP0`。缺日志、被跳过或只有外层零退出均不足判通过。不是完整 §62。

## 17:18 UTC 续项 · 一次环境检查

**仅隔离与依赖检查通过；未进入 `run`。** 启动前 `wc -l` 为 408，`sha256sum` 核清单及两脚本与上节完整摘要一致，两个输出目录均不存在。仅一次 `team_bg_run` 执行上节 `/usr/bin/bash "$D/run.sh" check "$H"`，完成通知后 `team_bg_wait V243-check` 返回 `exit=0 after 7.3s`，末行 `check exit=0`，与 `check-out/status` 的 0 一致。

清单 408 项和源码副本核对完成后才进入隔离。`check-out/run.log` 显示 `/src`、`/plan`、`/opt/node_modules`、`/usr` 均 `ro`，列出 24 个命令路径；awk 链接解析至 mawk，Pi 包版本 1.10.0，入口、运行文件、Node、三份测试文件、捕获脚本和扩展的八个摘要与准备清单相符。网络记录只有启用的 `lo`，末行 `environment ready`。`work/home` 为空，`check-out/work/evidence` 和 `run-out` 均不存在；未启动产品、测试、Pi、终端或模型，未重试、未改材料、未清理。`check-out` 全部四份原件留原处：

```text
SHA-256                                                           bytes  file
4868e85e25ddadde90dce48f118e1293093dc4ea3bf0a59ccf2efc22295cb9cf     65  manifest
227407e052b10d97534519e994cc9751b883da99166938f09a010bce3719c916   1699  run.log
9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa      2  status
f5cd82f826835002d3832cf95ea8e3281342b62d9c6ef2f78a83a40f7d766969    163  work/network.txt
```

## 17:19 UTC 续项 · 原入口一次运行

**BLOCKED: 选组未通过。九个目标用例均通过，唯一失败是隔离环境缺少配置命令写诊断用的目录，原配置对照未能完成。** 请 PM 单独安排环境修正及该对照补验；不能把此次异常当成预期失败，也不能据此判捕获产品失败或整组通过。

- 启动前复核上节四份原件、清单、两脚本摘要完全相同，`run-out` 不存在，`1b579edf` 及树未变，独立检出干净。只执行一次 `/usr/bin/bash "$D/run.sh" run "$H"`，同上节 D、H；`team_bg_wait V243-selected` 返回 `exit=1 after 151.9s`。`run-out/status` 和 `work/evidence/entry.status` 都为 1。下文 `E` 为 `run-out/work/evidence`。仅私有终端、离线 Pi 和回环，`work/network.txt` 仍只有 `lo`。未改材料或重试，未执行独立 2.2、其他选组或三组组合，现场保留。
- `run.log:42,78,97–99,293–300`：`guide,workflow,capture` 和入口自带的隔离自检，末行 `✓49 ✗1 SKIP0`。指引示例、七组改坏及还原、工作流五种结果后同文及账本不变、隔离内 `/src` 存储前后不变均通过。状态子程序退出 0，真实 Pi 子程序退出 1；分别由 98 行成功判定、99 行 `capture：真 Pi rc=1` 及两份子日志核实，非由外层合计推定。
- `E/source/capture-source.log:63–92,95–122,123–149`：`reply-capture: passed=147 failed=0`。后续普通、工具、错误、长度、单条中止各保留首答，连续两条分别保存，六项均 PASS。单条和多条整轮取消、混合工具单条及同文两条、重复和错绑、有效空属性与实际签名变动、不同结果配对、竞争及中断对照均 PASS；解析、来源竞争、尝试持久化、分支与属主反证均点名，解析和状态还原通过。
- `E/source/capture-real-pi.log:1–12,31–43`：`reply-capture-real: passed=24 failed=1`。逐项读 `E/pi/{queued,continued,retry}` 的请求、事件、会话、来源和正文。分别 2/2/3 次请求；前两项皆 `completed/completed`，重试为 `completed/error/completed`，第三次仍只带清理后的首条助手正文。三项均一次活动、一次未取消结束，第一条会话编号与唯一 `saved` 来源一致、有尝试且是 1 号，索引各 4096 字节，正文分别是 `决定 <用例名> 保留。` 加换行，原 `show --raw` 断言通过。`tool` 首条 `toolUse` 带一个结果、后条未标记；`overallabort` 结束取消，首条仍待定、无尝试和编号，两例均无索引。原诊断和重复加载者改坏及还原、切换、身份和运行状态检查通过。这些不是忙时提醒组合实测。

**首错及边界。** `E/pi/config-flip.log`、`capture-real-pi.log:13–30`、`run.log:261–290` 同一处：`cmd-config.sh: line 972: /tmp/.team-config-writer.52298: No such file or directory`，`TEAM_TASK_MODELS 写入失败（原文件未动）`，CLI `6 !== 0`。`scripts/lib/cmd-config.sh:972–978` 在调用写入函数前向固定绝对路径重定向，`TMPDIR` 不改变该路径。本次只提供了私有 `/var/tmp`，环境检查未覆盖该目录需求。`tests/reply-capture-real.mjs:320,359–368` 中改坏版子进程虽退出 1，却没到应触发的 `task-model edit leaves runtime ready` 断言；父进程在 367 行正确拒绝该结果，未生成 `config-control`。入口自身继续其他用例，不是外部重跑。建议只在新隔离内将所需路径映射到本次独享的磁盘目录，不挂宿主同名目录；如获授权，只补原 `config-mutations` 两臂及核对正常版，旧结果不改。本轮未做该准备。

```text
SHA-256                                                           run-out 下原件
b6f6a58f07ed6589d0690a75bb11cb09c24e7e848d322dfb88a5e58f2d15cbae  run.log
4355a46b19d348dc2f57c046f8ef63d4538ebb936000f3c9ee954a27460dd865  status、work/evidence/entry.status 各自
f12c7e67950ceecc1101fd5947780043895a7d12d984a8b5c075d9f582a3beee  work/evidence/source/capture-source.log
f8087ebb9582e30bf0ea4ff17260cb879187ab9d1d18b7a1fc3b30bc524181ac  work/evidence/source/capture-real-pi.log
daa47a7b138d4839a879ac2c2c09714a2ce7aa749f5e8c924214b1fbb448ecac  work/evidence/pi/config-flip.log
```

## 17:24 UTC 续项 · 仅准备原配置对照

**补验材料已备，未启动隔离或实测；首轮一次选组失败的结论不变。** 新目录 D 单交 PM。固定检出 `1b579edf`、树 `40e22931` 仍干净，原清单与失败 `run.log` 摘要未变。保留原目录 B，继续从 B 只读取同版技能副本及模式清单，未挂入旧输出。新清单与旧清单第 3–408 项 `cmp` 相同；仅替换两个准备脚本，两次 `bash -n` 均为 0。未执行清单校验、两臂、其他场景或任何产品。

- `run.sh.diff`：输出改到 D；每次独占新建 `work` 和同级空 `config-tmp`，均位于私有磁盘目录。外层查不同对象，绑定前者至隔离内 `/var/tmp`、后者至隔离内 `/tmp`，不使用宿主同名临时目录。源、依赖、私有 HOME、终端与网络隔离不变。
- `inside.sh.diff`：两根须分别为准确挂载点、`rw`、可写可进入、互非同一对象，另查配置临时根为空。这里只查了代码与语法，实际挂载和可写性等 `check`。该模式仍先于测试出口；`run` 仍要求同清单的 `check-out/status=0`，另建目录重复环境检查。仅将执行行换为 `P396_EVIDENCE="$E/pi" P396_PI="$P396_PI" bash skills/teamsmith/tests/reply-capture-real.sh --select=config-mutations`。新目录尚无 `check-out`、`run-out`。

```text
SHA-256                                                           D 下文件
8e0e98cc669da4482de3d799a4cd9856dc13d6be6cf412a519667ad39b22ddaf  inputs.sha256
978c26bbd69c03676b512d93f33f5fe49fffb1d7f9aa4812207024d5edd1c67a  run.sh
123a145f9e859d128fc885f62b8a2302752ec383fa848eecf864e2252fcaff30  plan/inside.sh
29f1499ae71829ec7c7556aa07a60ce2057c7018c9af3857dab78cc04ae788d2  run.sh.diff
21b0b3c06ede7c29c51a54cfb0c4c9ab8e9bf002e70c5cf7ca791fbd64b5701b  inside.sh.diff
```

分别待授权：`H` 为上表新清单摘要，从本人工作树先 `/usr/bin/bash "$D/run.sh" check "$H"`；另行安排后才 `/usr/bin/bash "$D/run.sh" run "$H"`。只补原 `tests/reply-capture-real.mjs:312–342,359–369`。核外层与 `entry.status`，读 `E/pi/{config-flip,config-control}.log` 及各自 `config-change/`。改坏版须实际完成配置替换、走过内容与 inode 检查，在 326 行 `task-model edit leaves runtime ready` 失败且退出 1，不能错在 CLI 或仅凭退出码。正常版须真实执行，核配置写入、回复清理、保存一条且来源确认、运行状态及 `doctor.txt` 的 `ready disk=`，退出 0、`passed=1 failed=0`；缺任一臂不能通过。

## 17:27 UTC 续项 · 新目录环境检查

**两处私有临时目录均已独立挂载且可写；配置对照尚未运行。** 先核新清单 408 行与两脚本的摘要均与上表相同、无输出目录。仅一次 `/usr/bin/bash "$D/run.sh" check "$H"`，`team_bg_wait V243-config-check` 返回 `exit=0 after 9.5s`，`check-out/status` 为 0。`run.log` 前六行显示隔离内 `/var/tmp`、`/tmp` 分别 `rw`，`/src`、`/plan`、`/opt/node_modules`、`/usr` 均 `ro`。两根均通过准确挂载点、可写、可进入和不同对象检查；外部 `work` 与 `config-tmp` 均为本次磁盘目录下 700 的 overlayfs 目录，设备相同、inode 不同，后者为空。仅 `lo` 已启用；24 个依赖路径、Pi 包版本 1.10.0 与八项文件摘要同前，末行 `environment ready`。无 `run-out`，未启动 Pi、产品、终端或测试，未重试、未清理。四份新原件留在新 `check-out`：

```text
SHA-256                                                           bytes  file
fd06246f2fbac222fe13030993205b8386fa13f5595eac3e64503c687f2f61b1     65  manifest
413d6382bed4a4ed968aa644d3b4eb12b7e7a57a08b1258dbaa562caf0086323   1763  run.log
9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa      2  status
f5cd82f826835002d3832cf95ea8e3281342b62d9c6ef2f78a83a40f7d766969    163  work/network.txt
```

## 17:28 UTC 续项 · 配置对照一次补验

**补验通过：改坏版在指定判断处失败，正常版更换任务模型配置后仍保存本次答复。** 此项补齐原选组唯一未完成的对照，不把原 `49/1/0` 改记为一次全过。运行前复核新 408 项清单摘要、两脚本、四份 `check-out` 原件、固定提交与树，均同上；新 `run-out` 不存在。仅一次 `/usr/bin/bash "$D/run.sh" run "$H"`，`team_bg_wait V243-config-pair` 为 `exit=0 after 9.8s`。`run-out/status` 与 `work/evidence/entry.status` 均为 0，`run.log` 末行为 `reply-capture-real: passed=1 failed=0`。下列路径相对新 `work/evidence/pi`。

- `config-flip.log`：`passed=0 failed=1`，`task-model edit leaves runtime ready`，`'stale' !== 'ready'`，精确落在 `reply-capture-real.mjs:326:14`。已过 320–324 的 CLI、内容、inode 替换及新值检查，不是上次的写入错误。两臂子程序退出分别为 1、0，由父程序 360–367 对实际状态逐项断言。改坏版 `events.jsonl` 另见 `ECONNRESET`；149 行在该判断退出时才放行受控响应，随后进入关闭流程，未执行正常交互段，不能用断连代替目标失败或据它判断答复是否可存。
- `config-control.log`：`PASS real Pi task-model CLI edit keeps live capture and doctor ready`、`passed=1 failed=0`。两个 `config-change.txt` 均为空 stdout，不据此判替换；正常版 `config-change/state/config.log` 有 `result=ok`，仅 routine 从 `p396/controlled` 变为 `p396/after-config`。`doctor.txt` 的关键回复运行项 `ready`，`disk` 与 `loaded` 同为 `fe4b443a282be8db…`。`events.jsonl` 终稿无控制行，`turn_end` 完成且编号与唯一来源一致，活动未取消。来源有尝试、`saved` 1 号；唯一 4096 字节索引的 `body_id` 指向实际正文 `决定 config-change 保留。` 加换行，共 31 字节，摘要与索引一致。`done` 为 0。
- 原件未清理；两臂启动均为离线 Pi，网络仍仅回环，独立检出仍干净。没有重跑其他组、改真实配置或运行 2.2、三组组合观察。后两项仍待安排。

```text
SHA-256                                                           新 run-out 内原件
a1fb496c6827ea4955525e2467b56e1508b97210a475a8a373eeeb61be62ee18  run.log
094a73c6410fbabefd1967d2e5c76c948f2d16c8afbf9452d95df3053c5f084f  work/evidence/pi/config-flip.log
18336bb6787d440776cd42b2962300b9c3831ba7d918b3416d4374bc3cafe06f  work/evidence/pi/config-control.log
d4047acaba4e28b0400a2228cb143039c0e0ab506e9d361a908e9efd8e5d4a68  正常版 doctor.txt
b595be8c1a5a01748ba41f038196b383c8dd05395525d8be608efc261d421324  正常版 state/config.log
91976a50708443a71962a09529f8d8400664f2896043d1bd98f69aa4f5ad14a7  正常版 index.v1
c8b130990f50b3e7c2a7e994d4d96e2b14c36d14e3c0fa11e5a88f38c7e09537  正常版正文
```

## 17:30 UTC 续项 · 2.2 反证与还原准备

**三份单点改坏副本及一份同文还原已准备，尚未运行。** 配置对照已在 `e70490f2` 确认。新私有磁盘目录 D 单交 PM。固定检出仍为 `1b579edf`、树 `40e22931` 且干净；沿用只读技能副本、隔离命令、两处临时目录及依赖。未改产品、测试、原件或任务勾选。`original/` 保存原两文件；`plan/{last-only,early,cancel,restore}/` 各自只放捕获模块和相邻 `replies.mjs`。独立的 `last-only.diff`、`early.diff`、`cancel.diff` 取 `diff -U0`，逐份核过均只有以下一处差异。四份相邻依赖均与原件 `cmp` 一致，还原的两个文件亦逐字节相同。只执行了文件和摘要核对、两脚本 `bash -n` 与四份捕获模块 `node --check` 语法检查，没有启动隔离、产品、Pi 或任何测试。

**预期而非实测**（行号相对候选 `scripts/reply-capture.mjs` 与 `tests/reply-capture.mjs`）：

- `last-only`：464 行遍历来源时只留 `a.latest?.entryId`，而非最后一个合格来源。`later queued ordinary message does not supersede an earlier marked stop` 在 312 行应为调用 0 而非 1；`retry/before-settle continuation preserves both marked stops` 在 337 行应为 1 而非 2。后续工具、错误、长度、中止、坏兄弟、同文两条、分支见证和两种配对结果也可能漏掉首条。
- `early`：447 行在绑定时直接存 `eligible` 和当时的 `settledLeaf`，不另改验证器或调用写入。`null first leaf stages unbound then actual binding pending then settled saved/raw` 在 284 行、双条在 332 行应在结束前看到已获资格而不是待定。另查 `external process death after-binding: only durable eligible can recover`：855 行绑定后、857 行整轮结束前退出，869 行应出现恢复调用 1 而非 0。这是提前授予资格的后果，不是假称原进程当场发了答复。其他查待定、取消、旧记录、签名变化和分支结束位置的用例可能连带失败。
- `cancel`：460 行由只认 `false` 改为接受任一布尔值，仍排除缺字段。`overall abort after successful stop denies eligibility` 和 `overall abort after successful stops denies eligibility for every entry` 在 354、369 行应分别出现 1、2 次调用而非 0。561–563 行旧待定例也可能已进入尝试；缺结束位不应因此获得资格。
- `restore`：原件独立副本，不叠加前三处改动。前三份各自必须退出 1，核具体用例、实际值和堆栈，其他失败逐一说明，不能以启动失败或任意非零代替；还原须退出 0、全部状态例通过且无遗漏，对照首次 `capture-source.log:61–122` 的 62 个状态例。

**分开运行的入口，均待授权。** `H` 为下表新清单摘要。先 `/usr/bin/bash "$D/run.sh" check "$H"`；之后每次仅 `/usr/bin/bash "$D/run.sh" <项> "$H"`，项依次是 `last-only`、`early`、`cancel`、`restore`，不会串行自动续跑。每项 `TEST_CAPTURE_MODULE=/plan/<项>/reply-capture.mjs`，只用原 `node skills/teamsmith/tests/reply-capture.mjs --select state`。测试 9–12 行实际按该路径导入，210 行只滤 `TEAM_`，恢复与退出子进程继承该模块选择；209 行的真实写入 CLI 仍来自只读源。1163–1166 行单例失败仍继续本组。入口不改写子程序退出码；各自留 `<项>-out/run.log`、`status` 和 `work/evidence/entry.status`，运行前印出所用模块、依赖和原测试摘要。不是 `--all`，不另跑解析、属主、内置变异、真实 Pi、额外选组或三组组合观察。

新清单 418 项：第 3–408 项与配置补验清单 `cmp` 一致，前两项换隔离入口，增加原件和四组副本共 10 项；另存 `run.sh.diff` 与 `inside.sh.diff`。尚无任何输出目录。

```text
SHA-256                                                           文件
63fd7732bf552db6f5720aed6c49f92775a4cfff4fa859c19863f11aa6d3c5e3  inputs.sha256
a8960f967da4635890f0fce6b9376927d34663d4467ad6174cb17469823d7ec8  run.sh
4f1c780b13849c0de6807f69d498e7c0cfb6cb79ab5239511614f09c87e9a6d5  plan/inside.sh
e0d075564a938675748a1c4967affa8bb36a36bca134f713c8f9dae17335c203  original、restore 两份 reply-capture.mjs
f350c2796924dbc0859ca1dc4a1329a7794785d9a1636b8341092a9fc28d08ea  全部 replies.mjs
6daae672d0e4be273a6007de72102091d4803f07e5d7def2e739865548e28aeb  last-only/reply-capture.mjs
285cf060f727b47c9d7327014390d13540af459f76d35727ff09c01bcdd21ae5  early/reply-capture.mjs
9c2fb6221fbd6c9b5e92f93f59982ebe1ab59bc6c5334d320a01929fdc359c1a  cancel/reply-capture.mjs
```

## 17:33 UTC 续项 · 逐份执行 2.2

**环境检查通过。** 固定检出、上表清单及入口和四份模块摘要与准备时一致，首次对照 `capture-source.log` 摘要仍为 `f12c7e67…`，运行前无输出目录。逐次入口均为 `/usr/bin/bash "$D/run.sh" <项> "$H"`，D 为本轮独立目录，H 为上表完整 418 项清单摘要。只执行一次 `check`，`team_bg_wait V243-state-check` 为 `exit=0 after 9.7s`，`check-out/status` 为 0。检查日志末行 `environment ready`，与上次通过的环境日志同摘要：四处只读、两个独立可写挂载、24 个依赖路径和八份摘要匹配、仅启用回环。外部两目录均为 700、overlayfs、不同 inode，配置临时目录空。完整 `check-out` 保留；`manifest` 文件 SHA-256 `487ebd1da376d5c36acac95ad3335ded901327a37966818e8b0f1c608b35be22`，`run.log`、`status`、`work/network.txt` 与 17:27 表同摘要。

**last-only 命中预期。** `V243-last-only` 21.7 秒，作业、`status`、`work/evidence/entry.status` 均 1；`last-only-out/run.log` SHA-256 `503119b26814a4e7205c83abec84d0d342362d4e72d861cce8bed657ce3af86b`，`passed=50 failed=12`。日志开头与本轮环境检查一致，实际 `/plan/last-only/reply-capture.mjs`、相邻依赖均与准备表一致，原测试 `5c9b2f05ca72ad64…`；与首次 62 例逐名逐序相同。`later queued ordinary message does not supersede an earlier marked stop` 等五例在 312 行均 `0 !== 1`，`retry/before-settle continuation preserves both marked stops` 在 337 行 `1 !== 2`。其余六项同因：末条绑定失败使前条零调用（442），混合工具两侧、同文双条及两种回执配对只调用一次（462、527、604、644），普通末条之前的来源仍 `pending` 而非 `eligible`（580）。无其他错误。

**early 命中预期。** `V243-early` 19.5 秒，内外均 1；`early-out/run.log` SHA-256 `b4cdc9816f3eb264dc4cc11c1ce05779a027d5253b25a55574edac9844e6eb42`，`passed=44 failed=18`。环境前缀一致，实际 `/plan/early/reply-capture.mjs`、依赖和原测试摘要与预定一致，首次 62 例逐名逐序均在。`null first leaf stages unbound then actual binding pending then settled saved/raw` 在 284 行出现 `eligible` 而非 `pending`，连续双条在 332 行两条都提前获资格。包括这两项在内共 16 项败在应待定的检查（另五种后续、单/双取消、缺结束、工具两侧、同文、非文本变化前、旧来源与两种配对），一项提前把结束位置记成 `e1` 而非 `e2`（581）。不是当场写入：306、330 行的零调用均已通过。第 18 项 `external process death after-binding: only durable eligible can recover` 在 869 行 `1 !== 0`，即整轮未结束便中断，恢复时才实际多调用一次。

**cancel 命中预期。** `V243-cancel` 26.0 秒，内外均 1；`cancel-out/run.log` SHA-256 `aace4f363e1156080e7d9ee2fbe42ba5aceb20a0d40c63abb10606c3fe4f175f`，`passed=59 failed=3`。环境前缀、`/plan/cancel/reply-capture.mjs`、依赖、原测试摘要及首次 62 个用例名称与顺序均核准。`overall abort after successful stop denies eligibility` 在 354 行 `1 !== 0`，其双条对照在 369 行 `2 !== 0`；第三项为旧来源在取消后已进入 `attempting` 而非 `pending`（563）。缺结束位、后条消息级中止及本条 outcome 矛盾三项仍 PASS，未混同整轮取消。还原前再次 `cmp` 原件及相邻依赖，均同文。

**restore 通过，2.2 三项反证与还原均符合预期。** `V243-restore` 26.9 秒，内外均 0；`restore-out/run.log` SHA-256 `dda00b7f35dc89399bbdca0dcc7bb5e8420bd0be74261565a1f7bdc0592b4875`，`reply-capture: passed=62 failed=0`。实际 `/plan/restore/reply-capture.mjs`、相邻依赖与原件摘要一致，测试脚本未换；逐名逐序比对首次 62 例，无遗漏、无跳过，前三份所有失败点还原后均 PASS。四份的环境前缀均与 `check-out/run.log` 一致，清单和网络原件摘要分别同 `487ebd1d…` 与 `f5cd82f8…`，内外退出文件逐项一致，前三项的退出文件 SHA-256 为 `4355a46b19d348dc2f57c046f8ef63d4538ebb936000f3c9ee954a27460dd865`，还原项同检查的 `9a271f2a…`。五次作业分开执行、每次一次，确认上一项原件后才启动下一项；全套原件保留，独立检出仍干净。本轮仅 `--select state`，不等同于完整选组或全套检查；未运行 Pi、三组组合观察、合入版复核或发布前实测，未勾任务。

## 17:38 UTC 续项 · 三组独立 Pi 观察准备

**已备妥，不曾启动隔离、Pi、终端、提醒或测试。** 同文答复的取证点改在本次私有 Pi 自己的 Node 调试接口，读实际执行帧中的来源、子进程和原始返回，不替换写入函数。能否在运行中取得全部字段尚待实测；缺任一项即停报证据不足，不扩大权限或换实验代码。

### 原件和差异

- 独立检出仍是 `1b579edf`、树 `40e22931`，状态空。重新对照 `git ls-tree -r HEAD skills/teamsmith`、副本的 `git hash-object --no-filters --stdin-paths`、文件模式表和 `diff -qr`，291 份均同一版本。只读挂入原干净副本，不挂项目或其 Git 指针。V240 的 `capture.diff` 改了捕获行为，`observe.diff` 改写扩展记录写入并重复传入事件，两者均不使用。无替代写入器、预设返回、事件重放、发送拦截或投递修改。
- 新私有目录 D，沿用配置补验的双临时根、独立 HOME/项目/锁、PID、网络、只读包和源码。保留 `run.sh.diff`、`inside.sh.diff`；入口只接受检查或一个组。相对 V240 原驱动和末位观察器留 `driver.mjs.diff`、`observe.ts.diff`。驱动取本版 `tests/remind-tool-real.mjs:1–12,24–102,142–275,329–335`，仍用原私有 tmux 地址、回环服务器、启动、到期扫描、停止及命令；改挂载位置，移除实验重放参数，增加第三组输入、暂停续答时的快照和次数/字节核对。仅第三组附加 `continue.ts`，所有组最后加载 `observe.ts`。产品从 `scripts/lib/common.sh:3402–3421` 的原定向入口加载，提前核 `launch.txt`、运行登记和实际脚本身份，不把只读挂载等同于已加载。
- 两个 shell 文件 `bash -n`，三个 MJS 文件 `node --check`。直接用 Node 检查 TS 时将类型注解当 JS 报错，改用内置 `stripTypeScriptTypes` 后送 `node --input-type=module --check`，两份语法均通过，有实验 API 提示。未执行文件、未改类型注解、不代表类型检查或加载成功。

### 同文、返回及保存时点

1. `observe.ts` 延续原末位事件记录，逐条留 `order.jsonl`，新增每次 `turn_end` 的来源文件、索引长度与正文清单及工具结束事件。无发送或续跑处理。仅在隔离 Pi 内创建同进程 Worker，`record.mjs` 通过 Node 自带 `Session.connectToMainThread()` 观察自己的主线程，不开监听端口、不连接别的进程、不需要宿主调试权限。按原 `extension/team-reply.ts:19–30` 的依赖内嵌方式重算预期文本，只比对、不导入。必须唯一匹配已加载脚本文本及四处准确行号；预期文本 SHA-256 `50d2174bc386c58cc4b190ef9f3e88c1723b7036ed2a0dadeba05362281bd2a8`，三文件运行指纹 `fe4b443a282be8db506905afff4c63c18d85e7febf484ecaa43fbdb1d551bab4`。启动无标记答复后先核记录器已就绪、有首次结束、运行状态正常和空存储，才提交问题。
2. `writer.jsonl` 取 `scripts/reply-capture.mjs` 的原执行帧，每次只读取列明字段，启用 `throwOnSideEffect`，记完恢复运行。537 行是实际调用点，记录来源五元组、标题正文；324 行已启动原子进程且即将交付正文，记录同一来源、子进程 PID、实际 argv 与正文；540 行在解析前读取该来源、尝试令牌和原始结果（含 stdout、退出、信号、管道状态）。各点附独立读取的当时来源记录。核每个真实条目各一次调用、启动及返回，逐个对照当时和最终的尝试令牌、原始返回号、索引对应的 4096 字节记录、正文和摘要。按来源关联，不用顺序、时间或正文猜；不把调用等同于成功。调试观察会短暂停顿，故不作性能判断。
3. 启动后取 `initial.json`，收到 A 的下一次请求但尚未发送响应时留 `held-after-A.json`，核唯一 A 待定、无尝试/编号/结束位置、索引和正文均空。末次 `turn_end` 再核全部来源仍待定；第 460 行是产品已收到最终通知、尚未授予资格处，直接记取消位、当前位置、来源及存储，核在该点之前没有调用，不能要求产品晚于后加载观察器的结束日志才写。等每条确认及活动结束，正常停私有 Pi，核退出、记录器关闭与原件完整。缺观察点、无法关联、活动另起或隔离不符即停，不能用退出 0 代替逐项审阅。

### 输入与运行范围

各从空存储、未标记的启动响应 `Ready` 开始。独立读请求、响应、事件、会话父子关系、原工具结果、下一次请求与最终取消位；核 A/C 标记只从终稿去掉，正文均为 `41 2e 0a`，标题均为 `Answer A`。

- `busy`：A 被扣住时私有待命开 G1，真实到期提醒提交，人工关再开 G2 后放行；A → 提醒 → 普通 B，仅 A 保存一次。
- `tools`：相同提交与放行；A → 提醒 → 同条带标记说明及 `team_remind list all:true` 的 M → 工具结果 → C。仅 A、C 各一次。两组分别对 `bound.json`、`before-release.json`、队列、`inbox-watch.log`、提醒状态与会话，核批次、随机值、有序成员、提交时尚未进入、实际进入和观察各一次、仅消费一次且 G2 仍开。
- `plain`：不设提醒、不切待命，沿用 `tests/fixtures/reply-capture-provider.ts:13–17,70–73`，仅第二次活动的 A 后追加一次普通用户输入并续跑；M 带同条标记和只读测试工具 `p396-tool`，结果须出现在下一请求，随后 C。核没有提醒提交、排队或进入，A/C 各保存一次、M 与结果不发。不是无输入自动续答。

### 复查入口（均待授权）

D 另交 PM，H 为下表首行。每行单独一次，从本人工作树调用，先检查，实测另等安排。各项输出独占 `<项>-out/{run.log,status,work/}`；实测另留 `work/evidence/entry.status`、`work/evidence/<项>/`、`work/projects/<项>/`。检查仅核环境与输入，不启动 Pi 或执行调试操作。

```sh
/usr/bin/bash "$D/run.sh" check "$H"
/usr/bin/bash "$D/run.sh" busy "$H"
/usr/bin/bash "$D/run.sh" tools "$H"
/usr/bin/bash "$D/run.sh" plain "$H"
```

413 项清单，3–408 项与配置补验清单逐字一致，首两项为新入口，末五项为本次私有输入和观察文件。尚无输出目录。

```text
77b2f73c5b2e86861c3af097e0cd2924b0689bc7cd11f9888a2d10904af177b4  inputs.sha256
1ca087f2492bf8c807c2447480e2bf27be88848be09a082b9ddee49d19ec8136  run.sh
d5bd393cb5118c40c1fb1323c87c9cc2e78e2aa09b0a7480ea8ad9382b40e29e  plan/inside.sh
7958585a652e15d95bace4eed18ccbb9e20bbc02d5a837508e729e8c78d6af36  plan/driver.mjs
f05d75e7b51898856865430b995d9b6257df7b668d6f1a15f683d259d9eca10d  plan/continue.ts
6a66f982dfe375e64fdc223f1d780f39c7aeafbce1193148c7ef32fc1a85d34b  plan/observe.ts
4775d4af5d22a2871bb1c8e41e712c599834fae6609cfea31c6d86292ece5143  plan/record.mjs
b3fde204dc39fb48ffa68dea68b277c1553dbe84a861ce87e87ff9c7a0e60be7  plan/snapshot.mjs
```

## 17:45 UTC 续项 · 三组共用环境检查

**检查通过，仅可继续 busy。** 按任务书 4914dad9 在上述 D、H 执行一次 `/usr/bin/bash "$D/run.sh" check "$H"`，后台 V243-pi-check，8.2 秒，外层和 status 均 0，尾行 `check exit=0`。前后核 413 项摘要通过；候选 `1b579edf`、树 `40e22931`、干净状态和副本内容/模式检查相符。记录中 17 项摘要均在清单中，含 Pi 1.10.0 入口、运行依赖、Node、原扩展及本次观察程序；本项未启动 Pi。

`check-out/run.log` 与 `plan/inside.sh` 对读：两处可写挂载对应不同私有目录（work、config-tmp，inode 446772191、446772193），后者为空；HOME 指向前者内可写的 home，三处均 0700；无宿主 home 和团队环境。源码、观察材料、依赖包、系统目录均只读，唯一网卡为已启用的 lo。日志含 `environment ready`。已留原件，SHA-256：

```text
0653f9335da2c16d33b3b6051c581ca040f419a5839d5fcf72e723315f32a84d  check-out/manifest
b70f89fdcf19463c490971e27492b45f76b2e11dd413a5bdd6b15250735d1dfc  check-out/run.log
9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa  check-out/status
f5cd82f826835002d3832cf95ea8e3281342b62d9c6ef2f78a83a40f7d766969  check-out/work/network.txt
```

## 17:45 UTC 续项 · busy 首次观察

**BLOCKED: 观察器在 Pi 启动时未就绪，尚未进入问题和提醒，无法判断产品保存行为。** 请求 PM 单独安排修订私有观察方法。按 4914dad9 执行一次 `/usr/bin/bash "$D/run.sh" busy "$H"`，后台 V243-pi-busy，96.0 秒，外层、`busy-out/status`、`work/evidence/entry.status` 均 1。未重试，未改材料，未运行 tools/plain。以下相对 busy-out。

- 环境记录前段与 check-out/run.log 逐字相同，网络记录相同，413 项核对仍一致。私有 `work/projects/busy/launch.sh` 指向本机回环、离线模式；`work/evidence/busy/launch.txt` 为原四个定向扩展、受控输入和末位观察器，私有 `p442-busy:pm`、`/var/tmp/mux/s`。会话启动和运行登记为同一 PID 333、会话 01a2851d-cf99-74f6-94e3-c6797afcdc28，登记为 ready，三文件指纹确为 `fe4b443a282be8db506905afff4c63c18d85e7febf484ecaa43fbdb1d551bab4`。未取得调试接口的实际脚本文本比对结果，不能据 ready 推断已通过。
- 首个可定位的异常在 `launch-stderr.txt`。观察线程在 record.mjs:19 等待开启调试时，Node 已报告顶层等待未完成；没有执行到 54–56 行的就绪记录和通知。observe.ts:12 只等待消息，未将线程提前退出转为启动失败；没有 observer-error.txt。外层 driver.mjs:263 等到 90 秒超时。这不是模型超时或回复漏存。建议仅在新私有材料中把线程消息监听提前到异步初始化前，使等待期间线程仍有活跃事件，并在主线程同时检查提前退出；具体原因及改法未经实测。
- events.jsonl 仅 1 行 session_start；无请求、响应、order、writer、正常退出 done 或提醒/答复存储。driver.mjs:273、277 的发问及待命操作均在失败点之后。未见提交、进入、切换、结束或写入，不作零次调用或保存正确的结论。

```text
Warning: Detected unsettled top-level await at file:///plan/record.mjs:19
await session.post('Debugger.enable')

Error: watchdog: startup settlement: condition stayed false
    at until (file:///plan/driver.mjs:61:33)
    at async file:///plan/driver.mjs:263:1

Node.js v24.22.1
busy exit=1
```

原件 SHA-256（manifest、work/network.txt 同上）：

```text
04df8ee334a9ca027be5f8ea4682daa01751f2602e1c391a4a198496395bdade  run.log
4355a46b19d348dc2f57c046f8ef63d4538ebb936000f3c9ee954a27460dd865  status 及 work/evidence/entry.status
a82d83c7fc7bdb96d6c53ad74ce4ac7612a6607e1b57a6d2aad623db77cb2be6  work/evidence/busy/launch-stderr.txt
1edb54e2c637ca1821686b9dd73847dfd66c88fa121af83ad8b0af54859e588c  work/evidence/busy/launch.txt
a7c1dc159328ac88f109037876b4d5a6dd72da4ad1da5e6bbbf878e4ee948b26  work/evidence/busy/events.jsonl
9f12002094860c1ff5b73b4a581acaa3e2cf7bf602683a6afcaec28dbdbff064  work/projects/busy/.pi/team/state/reply-capture/runtime.json
b9f29d0c1ad58a133595094294d55fa4e8b7d82c7a609939dd5429b190fb1ac7  work/projects/busy/.pi/team/state/inbox-watch.log
```

## 17:51 UTC 续项 · 仅修订私有观察线程的启动与失败处理

**新材料静态核对和语法检查通过，尚无运行结论。** 任务书 1b5eb6ad；在新建私有磁盘目录 D 准备，原输入和首次失败现场保留。没有启动隔离、观察线程、Pi、终端或测试。下列判断来自旧 stderr 及新旧代码差异，未证明提前监听一定足以保持线程运行，也未证明四处执行帧都可读取。

- 旧 stderr 在 `await session.post('Debugger.enable')` 报未完成的顶层等待；原线程在所有异步初始化之后才开始监听父端口。新 `record.mjs` 将已有的单次关闭消息监听移到连接及首次等待之前，使初始化期间有监听中的端口。仍只在脚本文本唯一匹配、四个位置全部确认、写完 ready 记录后发 ready；取证异常除原 error 记录外同步写 `observer-error.txt`，仍在 finally 恢复运行。
- `observe.ts` 在创建线程后立即登记退出事件。主线程仅以明确的 ready 消息完成启动等待；创建失败、异常、消息错误、非预期消息、未就绪或未要求关闭就退出（含退出 0）、非零退出均记录阶段及错误或退出码，未就绪则拒绝启动等待。关闭时对未创建或已经退出的线程直接返回，否则发关闭消息并等创建时已登记的退出结果，不在关闭时新等一次已发生的事件。正常关闭仍须有 closed 原件、正常退出和无错误文件。
- `driver.mjs` 仅新增两行：确定本场景的错误文件，已有 checkStop 发现它即报错。该调用在轮询捕获临时读失败的 try 之外，亦在执行命令前后及回环请求处理中；不依赖 Pi 如何处理扩展异常。未新增等待或改变原超时、场景、成功判据与实际操作。`run.sh` 只替换 D。四个差异保留为 `<文件名>.diff`，未改变候选、权限、调试范围和隔离方式。

复核候选 `1b579edf`、树 `40e22931` 和 291 份副本，git ls-tree、各文件内容和模式同前。两个 shell 文件 bash -n、三个 MJS 文件 node --check、两份 TS 用 stripTypeScriptTypes 后送 node --input-type=module --check，均退出 0，TS 仍有实验 API 提示。两份清单分别 `sha256sum --quiet -c` 通过，均 413 项；3–408 行逐字相同，按行对比共 409 项内容摘要不变，只有第 1、409、410、413 项变动。新目录无输出。后续如单独安排，仍分别用 `/usr/bin/bash "$D/run.sh" check "$H"` 和 `/usr/bin/bash "$D/run.sh" busy "$H"`，新 H 为首行：

```text
c7a313cc576b5b79115aa6a48baa76793e6065074b58178ac68e11b406c63412  inputs.sha256
c22d2e0f9c675cc7adc110f94a7ee3af6274a79801a40758740036c956c09d58  run.sh
0b1ee1de5b092fd1a9dcb619ee562628407397c8097a3bcfbeac38f5d9e373b4  plan/driver.mjs
7cb7c77128e10d30373dc1521f069f4dbd7bdd6bba523b146b423578cfc1472d  plan/record.mjs
485fdc3ad54336de77c757007ab1e713f9a7bc0ddcb08d1e5751fb847ca2dc0c  plan/observe.ts
```

## 17:53 UTC 续项 · 新目录环境检查

**通过，可以补验 busy。** 任务书 58457f9d，按 95e9f440 的 D、H 执行一次 `/usr/bin/bash "$D/run.sh" check "$H"`，后台 V243-observe-check，10.5 秒，尾行 `check exit=0`，外层及 status 均 0。候选仍为干净的 `1b579edf`、树 `40e22931`，413 项前后核对一致。与首次环境检查日志逐行比较，只有 driver.mjs、observe.ts、record.mjs 三行摘要按计划改变，日志内 17 项摘要均在新清单。两处私有可写目录不同（inode 446779580、446779582），独立 HOME 可写，三处均 0700；源、计划、依赖和系统只读，Pi 1.10.0，仅 lo 启用。未启动场景。新目录 check-out 原件 SHA-256：

```text
057cb2f4b6ba0f6dd0228390c47b337e2635fe6a67f0bc12f7471e1678f3685f  manifest
b9dffb48bd204c95486a5a1689a948fa173cbf22d43ad3194880b3fba544af73  run.log
9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa  status
f5cd82f826835002d3832cf95ea8e3281342b62d9c6ef2f78a83a40f7d766969  work/network.txt
```

## 17:53 UTC 续项 · busy 补验

**通过：忙时提交的提醒在 A 之后、普通 B 之前进入同一轮，A 在整轮正常结束后仅保存一次，编号 1；B 未发布，G2 仍开。** 仅此组。按 58457f9d 在新 D 用新 H 单次执行 `/usr/bin/bash "$D/run.sh" busy "$H"`，V243-observe-busy，8.1 秒。末尾 `busy requests 3 saved 1`、`busy exit=0`；外层、status、work/evidence/entry.status、私有 Pi 的 done 均 0。新 busy-out 与首次失败现场分离，未执行 tools/plain。

### 实际运行和提醒

- 环境日志前段与本次 check 逐字相同，413 项仍一致。私有项目 `/var/tmp/projects/busy`，终端 `/var/tmp/mux/s` 的 p442-busy:pm，PID 333、会话 `01a28524-1aa8-736a-8ef0-44d84263caf2`。launch.txt 是只读候选的原四个扩展、回环输入和末位 observe.ts；launch.sh 为离线、127.0.0.1:34491。启动登记 ready 断言通过，关闭登记原因为 session shutdown，三文件指纹 `fe4b443a…1bab4`。writer.jsonl 首行实际载入脚本 267，摘要 `50d2174b…bd2a8`，与预先计算的完整摘要相同，324/460/537/540 四处均就绪；末行为 closed，无 error 记录、无 observer-error.txt，launch-stderr.txt 空。这证明本次观察可用，未另行制造线程异常。
- 请求 1 启动得到 Ready，初始来源、正文为空，索引 0。请求 2 已发 V236 question、A 的回环响应尚未放行时，G1 开，CLI 提醒 V236 reminder 在 17:54:27.841Z 到期，27.910Z 入队（queueSeq 1），28.099Z 绑定 G1。原 `team-inbox-watch.ts:1372–1376` 在发送之后记 intent-sent；inbox-watch.log 仅一笔 28.111Z，驱动先等到该笔且确认无 custom_start，再执行 off、on G2，最后才放行。bound.json、before-release.json 的目标均为上述会话及 PID，均 intent、attempts 1、未观察、权利未用；待命分别为 G1、G2。
- 两份记录、实际 custom_start、会话及最终 reminders/state.json 的批次 `bat-8f8e02d8-d283-4ead-ba42-d93b665b1b32-1`、随机值 `cfcc58d4-79b0-4f5c-bef9-bd86c9e0bdea`、唯一成员（同后缀、前缀 rem）相符。一次进入，28.535Z 一次 remind-observed，日志一次 observed；最终仅一批、一次尝试、right=spent、rightSpentBy=wake、generation-ambiguous，G2 仍 on。第三次请求按 assistant、user 依次含清理后 A 与该批提醒原文，返回无标记 B。

### 顺序与保存

- order.jsonl 第 11 项结束启动活动，12–25 项只有一次开始和一次最终结束。父子链 Ready `b3d717a1` → 问题 `97a339d7` → A `79127e09` → team-reminder `566e6972` → B `2bfca7fc`；18、23 的 turn_end 编号分别对应 A、B，两条均 assistant、stop、无工具，中间仅 19–20 的自定义提醒及 B 消息，无新活动或最终结束。25 的 aborted=false。
- 两个 turn_end、第三次请求尚未返回时的 held-after-A.json、以及 writer.jsonl 第 3 行产品刚收到本轮结束通知时均仅 A pending，无尝试、无编号、无结束位置、索引 0、正文 0。第 3 行直接读到 aborted=false、当前位置 B；此前只有就绪和两次结束入口，尚无调用。
- writer.jsonl 第 4–6 行各一次 call、spawned、returned，实际来源五元组均指上述项目、状态、会话及其文件和 A。三次所见 A 均 attempting、结束位置 B、尝试标识 `f32086e6-6119-4c70-a82d-b65e603548cb`，与实际返回帧及最终来源记录相同。子进程 1244 的 argv 为 bash、原 scripts/team、该私有根、reply post --from pm --title 'Answer A' --stdin；交付正文为 A. 加换行。启动成功，退出 0，无信号或管道错误，stdout 为 saved、no 1、pm、Answer A、3 字节；此时存储已有一条，来源仍在等解析返回，最终只该来源 saved 1。
- 独立解读索引偏移 0 唯一 4096 字节，填充全零，末 32 字节校验相符，编号 1 指向 `fbc9ba228fc1613ccecce11a1bacd067.md`；唯一正文 `41 2e 0a`，与 A 原响应去掉末行标记、会话、请求 3、写入输入均一致，SHA-256 与返回及索引一致。

在新 busy-out 内按下式复核 32 份原件，合并摘要 `124a4431e0fd4c177a8fa25e79b55b11bdc73dfaea162ec3ede72a8bf4e05c68`：

```sh
e=work/evidence/busy; s=work/projects/busy/.pi/team/state
sha256sum manifest status run.log work/network.txt work/evidence/entry.status "$e"/* \
  "$s"/{pm.pid.spawn,inbox-watch.log,reply-capture/*.json,key-replies/index.v1,key-replies/bodies/*.md,reminders.log,reminders/state.json} \
  work/projects/busy/home/.pi/agent/sessions/*/*.jsonl | LC_ALL=C sort -k2 | sha256sum
```

```text
fb9b7a56db537f36613bdef3a2c9b893e5312492ee4f7228d2546c4c5ee7052f  writer.jsonl
70b31f881c3e010e27a81b635fb3d46eca070099c592139b5d431832fa660903  order.jsonl
4235a51755af7e6552fefec48d2b38e5585d8c0acc7f54b4bcf48218ce561b8d  index.v1
d3b98e5e16ad40a1ea05c1dd5c10ef0634950c0192cc5b152cc2b2db372d2f80  正文
```

## 17:57 UTC 续项 · tools

**通过：同一轮被提醒续上并真正查过提醒，A、C 两条同文同标题答复各保存一次。工具说明及结果均未保存，G2 仍开。** 任务书 06df7ad2，先核 95e9f440 的同一目录、413 项清单、干净候选 1b579edf 与副本、check-out 四份摘要不变、目标尚不存在，再单次执行 `/usr/bin/bash "$D/run.sh" tools "$H"`。V243-observe-tools 用时 8.3 秒，末尾 `tools requests 4 saved 2`、`tools exit=0`，外层、status、entry.status、done 均 0。

- tools-out 环境前段逐字同 check；私有 p442-tools:pm、PID 333、会话 `01a28526-cba8-70c1-91a5-2ee6a9a7361a`，离线回环 127.0.0.1:37419，原四扩展、受控输入、末位观察，无额外续跑。启动 ready，退出登记 session shutdown；运行指纹和实际脚本摘要与 17:38 两项预期逐字一致。writer 首行 267 号脚本四处就绪，末行 closed，无 error 或错误文件，启动 stderr 空。
- 请求 1 得 Ready，初始空。请求 2 发问题后扣住 A，G1 内到期入队一次，队序 1。发送后 17:57:24.386Z 仅一条 intent-sent；先确认尚无 custom_start，再关 G1、开 G2 后放行。bound、before-release 都是上述会话和进程，绑定 G1，intent、attempts 1、unspent；两份记录、实际进入、会话及最终记录均为批次 `bat-3a4643a7-3c6d-4c73-8f1a-300905b8eb93-1`、随机值 `71716c99-312e-4063-b0ef-a0ea6f2ad67d`、唯一成员同后缀的 rem。仅一次 custom_start、一次 remind-observed（24.833Z）、一次 observed 日志，spent by wake，generation-ambiguous，G2 仍 on。
- order 第 12–31 项仅一轮，父子链 Ready d2799d8e → 问题 57087e9b → A 55caf1e0 → 提醒 4e2d667c → M 2e97c755 → 结果 10148d2f → C 2a3bb4f0；第 18、26、29 项 turn_end 分别指 A、M（另列结果编号）、C。请求 3 携清理后 A 及完全一致的提醒原文；响应 M 同条有带标记的 Checking. 和 team_remind list all:true。落盘为清理后的说明及 toolCall p442-call-2，stopReason=toolUse；第 23 项真实执行成功，返回该私有项目唯一已观察提醒。执行结果文本与会话、turn_end、请求 4 的同号 tool 文本逐字一致。A/C 均 stop、无工具；会话及后续请求消息均无标记。
- A 后扣住 M 响应的 held-after-A 及前两次业务 turn_end 仅 A pending；最后 turn_end 与 writer 第 3 行收到 aborted=false、当前位置 C 时 A/C 均 pending，各点无尝试、编号或结束位置，索引和正文均空。第 31 项亦 aborted=false。writer 第 4–9 行仅以下两组，各一次调用、启动和原始返回；逐帧来源五元组与最终记录一致，按各自尝试标识核返回，非按次序配号：

| 来源 | writer 行（调用/启动/返回） | 尝试标识 | 子进程 | 返回和最终 saved 号 | 正文文件名（.md） |
|---|---|---|---|---|---|
| A 55caf1e0 | 4/5/8 | 56c923f5-de22-4df5-bed8-c627b2277b73 | 1361 | 1 | 06d8c5388fd04b64b25dd4a321303499 |
| C 2a3bb4f0 | 6/7/9 | 469ffa71-0311-4ac6-89d3-98812829f50d | 1412 | 2 | 72d82a02bba2ea02fe14e04815cd4162 |

两次均由原 scripts/team 在私有 tools 根执行 reply post --from pm --title 'Answer A' --stdin，实际启动、退出 0、无信号或管道错误。两次返回时各自来源仍为 attempting，最终同一活动第 1、3 条各 saved。独立解读偏移 0、4096 的两条 4096 字节索引，零填充、校验均正确；各自正文均为 `41 2e 0a`，同原响应去末行、输入、原始 stdout 和索引的 3 字节及摘要 `d3b98e5e16ad40a1ea05c1dd5c10ef0634950c0192cc5b152cc2b2db372d2f80`。

在 tools-out 内沿用 busy 的复核式，路径 busy 换 tools，33 份合并 SHA-256 `968f5e41877a45ea4a5b7cdc7b262c59e576c0e686a2c4258ddaff4de7cfdeab`；writer.jsonl `79e4fb7baa776019f27715c730cc010ec59e4bc25926e530f35f48b322ec4e8a`，order.jsonl `4277a37a961a3a9230b085eea9e3400306f1fde0bf3cd0978dab89a4a43dc52e`。

## 17:57 UTC 续项 · plain

**通过：无提醒时，A 后追加一次普通用户输入，真正调用测试工具再答 C；两条同文答复在同一轮结束后各保存一次。** tools 报告已提交 3dc2f0f8 才继续；复核候选 1b579edf、副本、413 项清单、check-out 四份原件和隔离不变、plain-out 尚不存在。按 06df7ad2 单次执行 `/usr/bin/bash "$D/run.sh" plain "$H"`，V243-observe-plain 9.9 秒，末尾 `plain requests 4 saved 2`、`plain exit=0`，外层、status、entry.status、done 均 0。未重跑环境检查或 busy。

- plain-out 环境日志前段与 check 一致，私有 p442-plain:pm、PID 333、会话 `01a28528-1fc7-7506-85ab-3744d0f49c49`，离线回环 127.0.0.1:43369。候选四扩展、受控输入、continue.ts 及末位 observe.ts；启动 ready，关闭登记 session shutdown，运行指纹、267 号实际脚本文本摘要均与 17:38 预期一致。writer 四个位置就绪、最后 closed，无 error 或错误文件，启动 stderr 空。
- 没有切换待命或设提醒。inbox-watch.log 有监听启停而无提交或观察，无提醒状态目录、队列日志、待命标志或待命操作回执；事件和会话无提醒进入。父子链 Ready 2298982a → 问题 242cf3ca → A b1936c34 → 普通 user b6ab038f → M 2bca0bc0 → 结果 1a0bfb57 → C 56e7f1a9。order 第 19、20 项确有 agent_end、agent_start，**不是另一次活动**：本轮仅第 12 项 before_agent_start、第 33 项 agent_settled，期间无第二次 before 或提前 settled；对应 `team-reply.ts:95,102`、设计第 17 行。来源实际共用活动 `ab516b7d-0dcf-4a45-8147-95edc223439f`，起点 Ready，序号 1、3。
- 第 1、2 次请求为启动和问题；第 3 次实含清理后 A 和普通用户输入 CASE continued-followup。M 的原响应同条含带标记的 Checking. 和 p396-tool 调用；会话 M 为 toolUse，保留清理后说明和调用 p442-call-2。第 25 项工具执行成功，controlled tool result 与会话、turn_end、请求 4 中对应的 tool 文本逐字相同，调用号一致。A/C 都是无工具 stop；会话及后续请求消息无标记。
- 启动后空存储。held-after-A 及第 18、28 项 turn_end 仅 A pending；第 28 项指向 M 且另列结果号。第 31 项 C 的 turn_end、writer 第 3 行最终通知入口均为 A/C pending，以上均无尝试、编号或结束位置，存储为空。入口和第 33 项均 aborted=false，当前位置 C。此前零调用。以下按每帧实际来源五元组、各自尝试标识、原始 stdout 及最终记录逐条核对，不按时间或顺序配号：

| 来源 | writer 行（调用/启动/返回） | 尝试标识 | 子进程 | 返回和最终 saved 号 | 正文文件名（.md） |
|---|---|---|---|---|---|
| A b1936c34 | 4/5/8 | 2031f42a-91a5-479a-b6af-1b1a213c2c61 | 919 | 1 | 99fb9423d9ad383162a717f95f9ae04a |
| C 56e7f1a9 | 6/7/9 | 97ea67db-0f08-4ed3-af93-63ebe798aa7b | 970 | 2 | b56a9734e9034ae63b23b7423fdfcb65 |

仅这两次原 scripts/team 在私有 plain 根执行 reply post --from pm --title 'Answer A' --stdin；均启动成功、退出 0、无信号或管道错误，原始返回时各自仍 attempting。M 和工具结果均无来源、无调用。独立解读偏移 0 和 4096 的两条 4096 字节索引，填充、校验均正确；各自指向独立正文 `41 2e 0a`，与原响应去标记、实际输入相同，均 3 字节，SHA-256 与各自返回、索引相符（同 tools 正文）。

在 plain-out 内沿用 busy 复核式，路径 busy 换 plain，移除不存在的 reminders.log 和 reminders/state.json，25 份原件合并 SHA-256 `e6b5aa15ffaee31018b2fb402f41a78214e946a293dcee303b57f2c805205b3a`；writer.jsonl `6bbc3fa0fe97cadba726e7a7f2ca7ed258df0cd43996e6916b899225a27e7a29`，order.jsonl `51b67934ecf981110c056e3e7adeb3752c98a0501ee69764e936f82716c7ee11`。

**三组候选观察结论：** 原版候选 1b579edf 在修订私有观察器后，busy、tools、plain 三组分别保存 1、2、2 条，均无提前、重复、误发或漏存。首次 busy 观察器启动失败的记录保留，不计作完成场景。这是隔离真实 Pi 加受控回环的结果，不代表外部模型、在用 PM 或合入版本。

## 18:00 UTC · 独立候选验收总判定（取代前文各阶段暂定结论）

**通过。候选 `1b579edf3b65407ba9a2f69b076fa5e591f40d96` 在 1.1–2.2 和三组指定观察内无剩余阻碍，建议 PM 接受候选证据。** 后续提醒、工具执行或单条失败不再挤掉此前已完成的答复；整轮未确认正常结束不会自动保存。每条合格答复获得的是一次尝试，不是所有写入必定成功。此结论不涉及合入或发布授权。

### 版本与判法

按任务书 d91d9641 只读复核：独立检出 `git status -sb --ignored` 仅 HEAD (no branch)，`rev-parse HEAD HEAD^{tree}` 为上述提交、树 `40e22931b0a00e56062c052294669f95337a6163`。相对 `d2fb901f768c227bc45528535afc53f342456c3b`，`git diff --raw --no-abbrev`、`--stat` 为 9 文件 +672/−103：仅捕获脚本 1、指引 3、测试及输入 3、变更 tasks.md 和 P565 报告；新增报告 100644，其余模式未变。未改提醒投递、扩展入口、存储、父级判定、配置或正式规格。按 D295，次数、字节、状态和反例取程序原件；由本人对照源码、会话、请求、执行帧和返回判断语义与来源，不以实施者自述或上层退出替代。此次汇总未执行任何新套件。

### 逐项结论与证据索引

以下为本报告各节已留 SHA-256 的原件，选组见 bfc23365 的 `run.log`、`capture-source.log`（S）、`capture-real-pi.log`（P）及各用例目录。所列六加三项是替换后实际执行的预期，不把原相反断言记为也已通过。

| 项 | 判定 | 独立依据 |
|---|---|---|
| 1.1 | 通过 | 8a9e49e5 复审、S:72–88。早先同文、错误编号、工具结果及缺失或矛盾的终态证据不能冒领或靠后来事件修复；另一条仍能保存。混合消息清除标记而保留工具，单独或夹在两条之间均不发。可选字段缺失与实质签名变化分别通过正反对照。 |
| 1.2 | 通过 | S:63–71。后接普通、工具、错误、长度、单条中止五项各只保存首条，双成功各一次；结束前无授权、尝试、调用或可读编号，结束后按来源核返回和原文。整轮取消、无结束或无取消位均零。三组下述结束入口实录另证未提前保存。 |
| 1.3 | 通过 | S:85–122。单轮与跨轮同文、重复事件、旧待定、缺失分支见证、切换、并发恢复、旧页和进程退出点保留。只恢复有资格且未尝试者。成功分别与未确认候选号、坏回执不确定配对，不混号、不重试；单条忙、故障和中断对照仍在。 |
| 1.4 | 通过 | 源码逐读及 run.log:42–97。三处指引一致：按读者标记、整轮后按来源尝试、手动命令只补录。标记与命令示例各真存一次；七组改坏并还原、五种发布结果下正常回复及账本不变均通过。 |
| 2.1 | 通过 | P:1–12,31–43 及 e70490f2。queued、continued、retry 各 2、2、3 次请求，仅首条获 1 号、各 4096 字节索引，按号原文一致。503 路径为 completed/error/completed，重试请求保留清理后首答。首条自带工具、整轮取消仍各零。终端、身份、切换、重复加载、诊断与配置对照有效。 |
| 2.2 | 通过 | 17:33 节至 8b8aa32c，四份 run.log 各同一 62 例，无跳过。仅存末条使 12 项失败（普通后续 0 而非 1、双条 1 而非 2）；提前授予资格使 18 项失败（绑定后中断，恢复才多调用 1 次）；忽略取消使 3 项失败（单、双条误调用 1、2 次）；原样还原 62/62。S:123–149 及 P 保留原解析、竞争、持久尝试、分支和属主等反证。 |

### 首次不符及补足

- **旧版产品和方法问题已修。** 9bb47f22 退回的 b23b614d 不作通过依据。8a9e49e5 核 C1 非文本块按落盘形式比对、C2 工具单例不再读不存在文件、W1–W3 逐来源返回、单条对照和 Pi 全序列均修订；上表和三组实测补足动态证据。原 C3 即 2.2，已实证；候选任务文件仍勾 5/6，本人未改勾选。
- **选组首次为验证环境有误。** 原 `guide,workflow,capture` 仍为 49 通过、1 失败、0 跳过、退出 1（S 147/0，P 24/1）。配置命令固定临时目录缺失，首次失败未触及目标，不计有效反证。仅在新隔离补该目录、同版补原配置两臂：改坏版在 `task-model edit leaves runtime ready` 得 stale 而非 ready；原版配置替换后 ready，保存 1 号、31 字节，配对检查 1/0。原失败已补足，非一次全绿。
- **首次 busy 为观察方法失败，未产生场景证据。** ab27b98e 仅 session_start，观察线程初始化未完成、无请求。95e9f440 只修私有观察器存活及失败处理并另设目录，未换产品或场景；1e122931 核环境。后三组均以相同候选和输入清单在独立空存储中运行，四个观察点就绪、实际加载文本和运行指纹相符、正常关闭，无观察异常。

| 已核原件（各节含重算方法） | 请求 / 实存 | 事实 |
|---|---|---|
| busy，1e88d777，32 份 | 3 / 1 | A → 提醒 → 普通 B；只有 A 79127e09 获 1 号。 |
| tools，3dc2f0f8，33 份 | 4 / 2 | A 55caf1e0、C 2a3bb4f0 各一次，子进程 1361、1412 分别返回 1、2。真实 team_remind 查询结果进入下一请求。 |
| plain，f124cfda，25 份 | 4 / 2 | 无提醒或待命切换；普通用户输入续跑。虽有中间 agent_end/start，但同一活动、一次最终结束。A b1936c34、C 56e7f1a9 各一次，子进程 919、970 分别返回 1、2，测试工具结果进入下一请求。 |

前两组均为 A 放行前已提交、尚未进入，G1 关再开 G2 后放行；各一次入队、提交、进入、观察和权利消耗，G2 仍开。三组均从暂扣续答、最后 turn_end 和最终通知入口看到已绑定来源仍待定，通知明确未取消，随后才出现调用。按实际来源和尝试标识关联进程、返回、最终编号及索引所指正文，不按返回先后推断。共 5 个合格来源、5 次调用、5 份正文，各 3 字节 `41 2e 0a`；无工具说明或结果被发布。

### 边界和合入后复用

本结论仅覆盖设计指定的选组、定点补验、反证及隔离 Pi 1.10.0 受控回环，不等同于完整 §62、全套 smoke、类型检查、在用 PM 或真实外部模型验证。既有 willRetry 类型诊断不作通过项；重试结论来自实际请求、条目及结束事件。未执行合入版复核或发布前实测。

合入后由本人在 PM 指定的独立干净检出记录两版提交及树，逐项比对差异、文件内容和模式、加载入口与扩展依赖、Pi/Node、测试脚本、私有输入和观察材料、隔离及运行前提。仅前提一致且原件完整可核的项目引用原记录并标为复用；差异影响或证据不足的项目单列补验，不默认重跑三组。发布前另行授权一次本地真实模型的私有 PM，先证启动和发送同一私有服务，从空存储只发一次，查本次终稿控制行消失、最新来源 saved 有号、存储增长及按号读回一致，不用旧成功代替。

## 18:03 UTC · 原验证者复核合入版

**合入版 `32675f9ee230ee770ad1829139e3f3cc76fc5a2a` 通过本次独立复核。** 1.1–2.2 及三组观察均可复用 78d50b5a 所引候选原件，没有因版本变化或证据缺失需要补验的项目。本次只比对版本、材料和原件，**不是在合入版上重新实测**。

### 版本、内容和模式

任务书 411df311 指定的独立检出前后 `git status -sb --ignored` 均仅 HEAD (no branch)。合入版树 `a5b6c4776578b7a600998ea4d6762a9785404648`，唯一父提交 `d91d96417e95f9fc485d9ea1e435b1961f06fc8a`。实测候选 `1b579edf3b65407ba9a2f69b076fa5e591f40d96`，树 `40e22931b0a00e56062c052294669f95337a6163`，基线 `d2fb901f768c227bc45528535afc53f342456c3b`。

- 用 `git diff --no-ext-diff --no-textconv --binary --full-index` 取完整差异，cmp 逐字节相同：基线→候选与父→合入版的 SHA-256 同为 `9eb1d7b1492115984a69a8777516fdbcf3831009e4ea6bdecfa6b5ff7b2304f9`。上节九文件逐一核两版 ls-tree 及合入检出实际文件 hash-object --no-filters，均为相同对象；Git 模式均 100644，检出文件均 0600、无执行位。
- 基线→父与候选→合入版的完整差异也逐字相同，SHA-256 `387515b6fe28f951d548a5ee5214fe70195b38602f0eb9fa0e9a32d697f1dbea`。仅 docs/team 的 BOARD.md 两项进度、OWNERSHIP.md 本人报告权限、新增 reviews/V243.md 和 tasks/V243-retain-complete-key-replies-verify.md（+90/−1）。它们不在测试挂入的 skills/teamsmith 源中，私有项目的看板和状态是独立创建的；不改变运行输入、规格或判据。

### 运行前提与原件

两版 skills/teamsmith 子树均 `12e987684faa6dfea9c0ae3af83625dc9c2bf0f2`。合入版与原只读副本的递归内容、ls-tree 清单、291 个实际文件对象及模式表分别以 diff / cmp 核对一致；Git 100644/100755 为 222/69，实际 0600/0700 同为 222/69，未将 Git 模式当作磁盘权限。包含四个 PM 扩展、捕获和存储依赖、提醒投递、命令入口、三份指引、原选组父子程序和测试输入。

五份原清单的摘要均与各节完整值一致，逐项 `sha256sum --quiet -c` 均退出 0：原选组 408、配置补验 408、反证 418、首次观察 413、修订观察 413。Pi 1.10.0 入口解析至原 cli.js；入口、cli-runtime.js、Node 二进制摘要分别仍为 e79626f2…、9be6705f…、e32e2d16…。各输出引用本次对应清单、网络记录同各自环境检查、内外退出文件逐项一致。原隔离使用独立 HOME、项目、锁、终端、仅回环和只读源码，配置补验及后续观察使用独立双临时根。两处首次失败仍保留，不用失败现场替代成功证据。

| 复核项 | 复用依据与结论 |
|---|---|
| 1.1 | 捕获、状态输入和实际条目判据未变。S 摘要 f12c7e67…，147/0；复用 S:72–88 的错绑排除、独立有效答复保留及同条工具清理不发布。 |
| 1.2 | 活动结束、身份及分支复核未变。复用 S:63–71 六项替换与整轮取消、缺结束对照，和三组最终通知前均未尝试的实录。 |
| 1.3 | 相同存储、恢复与并发写入路径。复用 S:85–122 重复、同文、切换、竞争、中断及异常回执配对，不以可见索引推定确认。 |
| 1.4 | 三处指引、原选组和示例均同文。复用 bfc23365 的 guide、workflow 有效部分，含实际保存、手动补录、七组改坏与还原、五种结果不阻断答复。 |
| 2.1 | 原 Pi 输入、依赖和父级统计未变。复用 P 摘要 f8087ebb… 中的 24 项通过，排队、续跑、503 重试均只保留首答。首次 49/1/0 不改写；固定临时目录缺失导致的唯一未完成项由 e70490f2 的配置两臂补足（094a73c6…、18336bb6…），目标反例命中，正常版 ready 且保存 1 号。 |
| 2.2 | 原测试、改坏副本、相邻依赖及还原原件摘要一致。复用 17:33 节四份日志 503119b2…、b4cdc981…、aace4f36…、dda00b7f…，同 62 例分别命中 12、18、3 项预期失败，还原 62/62。 |
| busy | 复核 1e88d777 的 32 份合并摘要 124a4431…，复用 G1 提交、G2 保留、普通 B 前的 A 仅存一次。首次观察器启动失败不作场景证据。 |
| tools | 复核 3dc2f0f8 的 33 份合并摘要 968f5e41…，复用提醒与实际查询结果、两来源各一次独立返回和两份正文。 |
| plain | 复核 f124cfda 的 25 份合并摘要 e6b5aa15…，复用无提醒、普通用户续跑、工具进入后续请求及两条分别保存的证据。 |

三组按前文复核式重算的完整摘要均相符，原运行指纹均为 `fe4b443a282be8db506905afff4c63c18d85e7febf484ecaa43fbdb1d551bab4`，实际加载脚本文本均为 `50d2174bc386c58cc4b190ef9f3e88c1723b7036ed2a0dadeba05362281bd2a8`。上述比较支持复用，不证明在用进程已加载新代码。未重跑产品、测试、容器或模型；不覆盖完整 smoke、类型检查及发布前另行授权的一次性真实 PM 实测。未勾任务或清理原件。
