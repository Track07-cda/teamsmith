# V216 · Pulse 代理忙闲方案独立审阅

agent: dev-bob   status: DONE   time: 2026-12-08
branch: `task/V216-pulse-agent-work-status-proposal-review`   PR/MR: -（本地）

**NEEDS-CHANGES，不建议进入实施。** 保留 D275 选择：会话忙闲和后台作业分开显示，判断不了忙闲时只显示会话已打开。现方案可能在请求尚未开始就失败时留下「处理中」，也不能只凭自己写出的编号识别同进程重载后的旧读数；按原宽度算法直接拼接新文案还会挤掉当前任务。单项严格校验和全库常规校验通过，不代表这些行为已经成立。

## 交付与 OpenSpec 审阅

| 项目 | 证据 |
|---|---|
| 身份与范围 | 本人位于 `dev-bob` 工作树及 V216 任务分支。独立检出 `/var/tmp/p526-review-7ac9194c.Qap6SN` 为干净的 detached HEAD `7ac9194ca5c098a35633f49d4823f49194e2af60`。相对 `43aafc28` 的两提交均有 `Agent: dev3`；只新增五份 OpenSpec 文件和 P526 报告，没有产品或验收实现。 |
| 完整性 | 按 D275、P525 调查、P526 任务与报告逐项比对。`panel` 的两条原要求及五个原场景保留；新增场景方向正确，执行缺口见 R4、R5。固定检出无生成的 `.pi/skills/openspec-verify-change/SKILL.md`，按本仓 `references/openspec.md` 做等效方案审阅，不把未实施项判成实现完成。 |
| 正确性 | `work_status` 可以来自 Pi 事件；后台数可以来自已核身份的作业。两者当前均未实现；R1、R2 有具体反例。 |
| 一致性 | 正式 `panel` 规格的进程词表、退出/死因、窄幅、活动列保持；`background-jobs` 的续开不接管旧作业和发起/执行目录区分不变。R3 要补状态格与已有任务列的宽度优先级。 |

以下产品脚本路径相对 `skills/teamsmith/`；Pi 依据为本机安装的 1.8.0 正式 `docs/extensions.md` 与 `dist/` 源码，不是现场会话记录。

## CRITICAL

### R1 · 准备开始不保证有结束事件

`design.md` §1 把 `before_agent_start` 直接写成 busy。Pi `dist/core/agent-session.js:1509–1558,1566–1615` 先执行 `_prepareRun`：首次自动压缩在该事件之前；事件之后仍有图片处理和工具/提示词准备。若该段抛错，`_startRun` 的第一处 catch 会清除内部运行标记并抛回，**不发** `agent_settled`；`dist/modes/interactive/interactive-mode.js:1017–1026` 显示错误后继续等输入，进程和 SID 不变。新读数也会继续显示旧 busy，不是面板慢刷。最小修订：以 `agent_start` 为可承诺的 busy 起点，不从 `before_agent_start` 写 busy；规格明说提交后但实际运行开始前、手动压缩等不承诺更新。不要另设定时纠错。`agent_end` 后可以重试、继续或处理排队消息，取消也须等实际 `agent_settled`；照 Pi 已有边界保留，不改 `team-bg.ts:410–435` 现有通知时机。

### R2 · 同进程换代后，旧编号不能自己证明仍是当前值

真正可读的是 `ctx.cwd`、`ctx.sessionManager.getSessionId()`、`ctx.isIdle()`（Pi `extensions/runner.js:628–669`）、实际进程 PID 和派单工作的物理目录。`common.sh:766–787,2394–2402,2907–2930` 有定向环境与窗口识别；应对该窗口复用同一份 `list-panes` / 活进程证明并关联对应 pane，而非拿 shell 的 `pane_pid`、继承的座位名或会在目标缺失时回落的 `display-message` 当正证据。`team_assignment_load` 解析的是已提交的 `.env`，且要检查 `team_identity_delivered session_id`：自定义模板没交给 CLI 的 SID 字段即使填着值也不代表已交付（`common.sh:1785–1825,2077–2085`）。

`cmd-agents.sh:1480–1575` 先准备记录、再启动并观察窗口、末尾才提交 `.env`；因此允许已确认自己在登记工作树和 pane 中的 Pi 先写状态，不必等派单。首次无 `.env` 或旧记录 SID 不同，只显示会话已打开；同 SID 续开时，若新进程已发布且分别匹配现有已提交 SID 和活进程，可以显示**新**读数，但不能据此说新派单已提交。自定义未交付 SID、旧版无所需接口/发布证据、路径或 pane 不符，都只显示会话已打开；不得读 `.pending` 当已提交。

Pi 成功 reload 依次等待旧 `session_shutdown`、使旧 runner 失效、再发 `session_start`（`agent-session.js:3137–3174`）；正式文档 `Session lifecycle` / `session_before_switch` 区分成功切换和取消。不同 PID/启动身份的旧文件可被读侧直接排除；同 PID 同 SID 的 reload 则只能靠**撤销确实成功，或新实例成功替换**。`design.md` §2 已承认「替换和撤销都失败但旧字节还可读」，与规格「旧实例不能提供任何工作状态」不相容：该场景对现有读者而言与正常旧实例完全同形。最小修订：把场景限定为成功撤销/替换或可观察的身份变化；新实例确认绑定时即便暂无可发布的忙闲，也先令旧值失效；撤销和替换都失败时只承诺报告发布失败，不承诺外部读者能判断旧值。保留按实例锁内替换/撤销，退休实例不能覆盖新值，不加读侧修复、心跳或历史。

## WARNING

### R3 · 新状态不能把任务挤出原来放得下的行

`layout.ts:324–357,547–586,2832,2877–2881` 按最长状态为所有行预留，再决定是否保留任务。100 列时左栏 62、表格 58；英语 `● Session open · Background jobs 2` 占 34，加现有最小名称 10 和夹具会话值 `41k/272k` 8，剩 6，小于任务至少 7。一个会话行带作业就可能让另一条已退出的行丢任务；只把 `<60` 的档位改成紧凑字样不能修复。最小修订：同一格按**实际可用宽度**首选完整文案，有空间冲突先缩短新状态和作业文字，不降低既有退出、死因、任务的可见优先级；保留原有极窄档降级，不许靠色彩区分。英语紧凑用 `Jobs 2`，不用 `BG 2`。复用 §28 已有 59 与紧凑双栏快照，给 100/120 列对应的现有检查一个带后台数且相邻停止行有任务/死因的对照。

### R4 · 后台判定可复用，但现列验收不能发现跨目录重复或创建空目录

`team-bg.ts:73–101,190–200,295–323` 发起目录来自 `ctx.cwd`，执行目录可被工具参数覆盖；`TEAM_STATE_DIR` 优先，其次才是实际使用的工作树或项目根。`team-notify.ts:187–222` 用真实路径和明确发起目录，另有老记录按执行目录的兜底，不能拿来做面板归属。如果只接纳恰好等于登记工作树的路径，明确这不覆盖能进入子目录的自定义会话；读不到、同名文件覆盖或未映射的根都只可能少报，不能把缺失写成零。`cmd-bg.sh:35–52,87–186` 现经 `team_state_dir` 创建目录，现验身份会多次打开文件，`kill -0` 只探测、不投递信号且不能排除僵尸。沿已提议的一条共享判定：显式传已确认的状态根，取同一份记录的归属/身份；从同一活进程采样核启动、进程组与非终止态；先按 PID/启动身份聚合，再决定唯一归属，同一份身份的冲突不归任一行，不按文件名、根或 SID 计数。保留原 list/stop 判定输出和写入行为；新的查看路径不创建目录、不发控制信号、不取结果、不修记录。旧作业还在不等于当前 Pi 忙或新 Pi 接管作业。

`tasks.md` 2.1 只有逐个负例；§41 的 `state_fp`（`smoke.sh:1133–1137,22137–22146`）只比主状态目录内**普通文件名及内容**，新增空目录、工作树侧写入或单独改变 mtime 均可漏过。修改同一轮 §41/P55④ 对照：先查不存在的工作树状态根仍不存在，再在已知第二根放**同一活作业的同归属副本**，读数仍为 1，换成冲突归属后两行不认；保留发起与执行目录不同，以及已退出但未领取的对照。把现有只读比较扩至涉及根的目录存在性、文件内容和修改时间，不增加测试段或真实作业数。

### R5 · 单次真 Pi 可做；任务清单尚缺可执行的配对步骤

| 原任务 | 已核入口、差距和最小修订 |
|---|---|
| 2.1 / 2.2 | §13c 实际调用 `team-bg-harness.mjs`；S4 钉完成不插队，S7 钉清会话表但脱离作业活着；扩充同案例而不换掉原通知断言，假事件仅证我方状态转换。§41/P55④ 的 `p55-agents-check` 验 `state/pane/pane_exit` 并非分类死因；§52 的 `death-cause.sh` 不在选择内。把带 `cause` 的状态格和任务保留放进 §28 既有 `panel-snapshots.sh`/`panel-b3-stub.sh`，不加 §52；原 59 列会话值断言须留下。§26-h 已有 `--no-activity` 输出和 `activity == []` 断言，复用该读取核两项新值，不声称现有会话大小与死因也不读旧来源。`team-bg-stop.sh` 单独入口检验共享身份规则，不等同面板计数或隐私检查。未来运行仍限 `13c,26,28,41` 加该单独入口；§41 活进程腿需显式非 FAST、私有 tmux 和实际执行记录，不以 SKIP 作通过。 |
| 2.3 / 2.4 | `remind-tool-real.sh` 是现有入口，真正的一次性 loopback 服务、隔离 HOME/socket、响应放行在同名 `.mjs`；`tests/fixtures/remind-tool-provider.ts` 可记录真实 Pi 事件，但当前脚本明关 Pi retry、只记录 `team_remind` 工具结束且没有直接切回原 SID 的动作。`panel-b2-slow-stub.sh:5–20` 只是**先固定睡眠，再转发所有块**，不能保留已取样的旧 agents 响应，也不是 PTY 驱动。用 `panel-b2.sh` 已有 PTY 调用形状，计划里明确在测试侧用现有转发入口只截一个 agents 请求：先调用真实 CLI、保存实际输出/rc 并写已采样信号，收到放行文件后才吐回原字节。不要篡改业务 JSON。 |

**把这一次真实运行落成一条从候选检出可重放的命令及证据顺序，不另开套件。** 沿既有私有运行入口只选择本案例：生成并使用内置 worker 启动参数（去掉自动提交的 `"$0"` 提示；测试 provider 走 `TEAM_EXTRA_PI_ARGS`，不是 PM 参数），保留真实 `--session-id`、登记工作树、私有 socket/HOME 和 `--no-pulse --no-activity`。按事件/读数同步：先记录已初始化、未发请求的读数和已提交 SID 前后差别；模型首答由本地放行，驱动一次真实工具和后续请求，记录仍忙、取消后真实 settle、再 idle；保留一个真实 `team_bg_run` 作业，走一次同 PID reload 和实际切换/返回已分派 SID（使用 Pi 的实际会话切换而不是发假事件），记录每段 PID、SID、generation 与输出。重试若保留为检查，必须在私有设置打开且用一次可重试本地响应并观察后续请求，不能把提醒工具的重复动作算作 Pi 重试；未支持或未看到应据实标记。

最后在下一次真 busy 读数冻结后只结束已验身份的私有 Pi，保留脱离作业及旧记录，放行先前的读、确认它已结束，才按 `r` 取同页**新**请求、真实 JSON 与采纳后的终端帧。先让同 SID 的替代 Pi 在尚未发布新值时被取样，或显式让这轮不发布，证明旧记录不能供值；仅看替代进程已把旧文件覆盖后的 Idle 不能检验拒绝。单块读取失败被采纳时是 `—`，不是退出或空闲；仍在等读或非可采纳整帧可能保留前画面；成功的退出样本被采纳后才不得继续报忙（`data.ts:181,500–604`、`main.tsx:557–584`）。在此次私有转发或原有数据检查里区分这三者，不给时间上限，不改刷新周期。

## Final assessment

- CRITICAL 2 · WARNING 3 · SUGGESTION 0。由 P526 方案作者修订后交独立定点复审；通过方案审阅也不等于用户授权实施。
- 未运行 Pi、tmux、模型、容器、面板、构建、产品测试或翻转；没有证据声称真实画面出现过持续旧值。本轮未访问实际会话文件，未改产品、规格、任务板或运行状态。翻转不适用：本分支只交方案审阅。

## Verification evidence

在固定检出内使用 `export PATH="$HOME/.bun/bin:$PATH" TMPDIR=/var/tmp CI=1 OPENSPEC_TELEMETRY=0`，按 D226：

```text
$ openspec --version
1.16.0
$ openspec validate pulse-agent-work-status --type change --strict --no-interactive
Change 'pulse-agent-work-status' is valid
change_rc=0
$ openspec validate --all
✓ change/pulse-agent-work-status
Totals: 22 passed, 0 failed (22 items)
all_rc=0
```

全库常规校验仍报告既有正式规格的长条款和 Purpose 提示，未跑全库 strict。账本隐私检查在本人工作树执行：

```text
$ TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=…/.worktrees/dev-bob scope=published files=3279 hits=0 names=ok user=resolved
ledger_rc=0
```

## 二轮 · 2026-12-08 · NEEDS-CHANGES，仅余 R3 的极窄文案

同一审阅席位和分支，首轮记录原样保留。本轮在干净的独立检出 `/var/tmp/p526-review-08b49947.Sp1Jxx` 核对 `08b49947a65dbd47aaf9ad67246428d03498d59b`；`git diff 7ac9194ca5c0..08b49947a65d` 仅涉及 `design.md`、`specs/panel/spec.md`、`tasks.md` 与作者报告，两提交均为 `Agent: dev3`。只复看 R1–R5。

| 项目 | 二轮结论及证据 |
|---|---|
| R1 · 实际开始与结束 | **通过。** `design.md` §1 和规格都只在 `agent_start` 写忙，`agent_settled` 才清除；`before_agent_start` 后准备失败、工具结束、内部继续不分别写忙或清忙。对应 Pi `_startRun` 的准备异常分支和运行 `finally`，以及新任务 2.1 的既有 S4/S7 正反例。没有把未观测的准备时间承诺成实时读数。 |
| R2 · 启动与换代 | **通过。** `design.md` §2 从同一次定向 pane/进程证明绑定，从 Pi 上下文取实际 SID；只读已提交 `.env` 并要求 SID 已交付，自定义启动不能用历史默认冒充交付，`.pending` 不提供身份。成功撤销或替换才是同进程换代正证据；新实例无忙闲也先令旧值失效。若两种写法均失败且 PID、pane、SID 未变，正式规格只承诺报告失败；不再承诺读取方能识别旧字节。旧进程退出或替代进程 PID/启动身份不符仍可明确拒绝。 |
| R3 · 可见空间与文案 | **部分通过。** `design.md` §4 和 2.2 现在用代理表的实际宽度，在 100/120 列对照保护原任务及死因，59 列保留会话值并查 `Busy / Idle / Open` 与 `Jobs`。但 §4 仍要求在更窄时引入没有说明的 `B/I/O`，不是任务书要求的一般英文词；也并非几何上必须。按 `layout.ts:187,325–355,547–552,2875–2881`，27 列带边框时表内有 23 列，沿用原样例名称 10、会话值 8，状态尚有 5 列：带图标和空格的 `● Open` 要 6，单独的 `Open` 只要 4，`Busy`、`Idle` 亦然。**最小改动：窄到需要让位时先省掉活会话标签旁的图标/空格，保留短词；连短词都放不下时沿用现有超窄降级，不引入 `B/I/O`。** 不加档位、图例或新测试段。 |
| R4 · 后台作业的归属和只读 | **通过。** 新 §3 明确已知根、同份记录取发起目录/身份、同份进程采样取启动时间/组/终止态；同 `(pid,start)` 聚合，同归属副本只数一次，冲突无归属，不用执行目录或旧记录兜底，不改变 list/stop 输出和动作。2.1 把同一活作业的副本、改归属、退出未领结果及缺失根放入同一 §41 用例；比较路径/类型、内容和 mtime，能发现原 `state_fp` 漏掉的空目录及另一根写入。 |
| R5 · 一次独立真实回放 | **可实施，未执行。** `remind-tool-real.sh:120–159` 已把持久证据目录、私有运行环境与 `"$@"` 传给 `.mjs`；后者已有 `--select=` 分流与本地响应放行。选定 `work-status` 要在既有入口实际增加并检查确实执行，不能以空选择通过。实施时将 `.mjs:73–83` 只发 `team_remind` 的 SSE 工具名参数化或在这个用例发实际 `team_bg_run`，确认返回作业记录后才进入下一步；按现有 `res` 关闭/放行方式处理被取消的请求，不用伪造 settle。`cmd-agents.sh:1205–1219` 的准备函数可生成 `.pending` 和可独立提交的临时记录；现有 Pi PTY 支持 `/reload` 和 `/resume`，可查真实 SID。2.3–2.4 现在先保存真实 A 的旧响应，等退出后放行并查同一行的 `*`，再按 `r` 记录 B 的新请求、真实退出 JSON 和已去掉 `*` 的退出帧；B 未发/未采纳及单块失败分别判定。替代 Pi 用同 SID 但不发布，检查旧文件逐字节未变，拒绝证据不再依赖覆盖后的 Idle。主动 Pi 重试明确未覆盖，现有刷新周期不改。 |

二轮结论只剩一处文案修改；不要求重做已闭合的 R1、R2、R4、R5，也不要求新增真实运行或扩大选段。通过方案审阅仍不等于授权实施。

### 二轮实际命令

```text
$ cd /var/tmp/p526-review-08b49947.Sp1Jxx
$ export PATH="$HOME/.bun/bin:$PATH" TMPDIR=/var/tmp CI=1 OPENSPEC_TELEMETRY=0
$ openspec --version
1.16.0
$ openspec validate pulse-agent-work-status --type change --strict --no-interactive
Change 'pulse-agent-work-status' is valid
change_rc=0
$ openspec validate --all
✓ change/pulse-agent-work-status
✓ change/scope-pending-to-task-table
Totals: 22 passed, 0 failed (22 items)
all_rc=0
```

全库常规校验有 223 行 warning，未跑全库 strict。本人工作树复跑首轮同一账本隐私扫描：`scope=published files=3279 hits=0 names=ok user=resolved`，退出 0。未启动 Pi、Pulse、模型、tmux、容器或产品测试，未读实际会话文件，未修改固定检出。

## 三轮 · 2026-12-08 · ACCEPT（仅方案）

**R3 最后一项通过。** `design.md` §4 删除 `B/I/O` 等极窄缩写：图标和短词一起放不下时，先移掉图标及相邻空格，保留完整的 `Busy / Idle / Open` 及对应中文；连短词也放不下才沿用原来的超窄布局。按二轮 27 列的对照，状态格剩 5 列时仍保得住 4 列的英文短词；修订没有降低任务编号、退出或死因的可见优先级。

```text
$ git -C /var/tmp/p526-review-db63a223.aR3AWn status --short --branch
## HEAD (no branch)
$ git -C /var/tmp/p526-review-db63a223.aR3AWn rev-parse HEAD
db63a2233568b0691338813f5d5c0d96e98f8d00
$ git -C /var/tmp/p526-review-db63a223.aR3AWn diff 08b49947..HEAD
diff --git a/openspec/changes/pulse-agent-work-status/design.md b/openspec/changes/pulse-agent-work-status/design.md
@@ -121,11 +121,13 @@
```

差异只有上述一段，规格正文、任务清单及 R1/R2/R4/R5 未改。沿用二轮结构校验，不重跑校验或产品、真实验证；本结论不等于实施授权。
