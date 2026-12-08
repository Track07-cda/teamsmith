# V217 · Pulse 会话忙闲与后台作业独立验收

**当前结论：合并版 `d7d8b866` 核对通过。** 合并的 19 个文件都在任务范围内；其中 18 个 Teamsmith/OpenSpec 文件与已通过验收的候选逐字节一致，另一个是作者报告。候选实测与保留原件校验通过，可用于合并版；本轮没重新运行产品，也没操作当前 Pulse。

## 第一轮 · `bfcb4617`

**BLOCKED: 首项实测止于测试脚本的启动参数断言，尚未打开 Pulse。** 固定候选的 Pi 1.8.0 已启动，实际会话 ID 正确，扩展写出了初始 `idle`。测试却在 Pi 启动后再从 `/proc/<pid>/cmdline` 取启动参数；当时只读到 `pi` 和空字段，断言失败。这个结果阻止验收，不是已证实的 Pulse 显示缺陷。按任务书首败即停，未重试，未执行选段及停止作业检查；不能据此合并或重启 Pulse。

agent: verify · status: BLOCKED · time: 2026-12-08T08:13:11Z（正式复验结束）

branch: `task/V217-pulse-agent-work-status-verify` · PR/MR: —

## 交付与身份

| 交付 | 证据 |
|---|---|
| 固定候选 | `/var/tmp/p527-review.jAoOpp`，`bfcb4617f1bb98f818480d1c61cb263d56459171`；开始、结束均无未提交或忽略文件，独立检出未改。调用者为 `.worktrees/verify` 的 V217 分支；实施者为 `dev`，不是本席。 |
| 正式复验 | `docs/team/reviews/P527.md`、`docs/team/reviews/P527-verify.log`，原生工具记录 `verify` 执行、固定 HEAD、FAIL；共用 `/var/tmp/teamsmith-smoke.lock`，排队 1 秒、实际运行 5 秒，非超时。 |
| 可重放入口及原件 | `/var/tmp/v217.tnur8h/review.sh`、`gates.sh`，同目录 `preflight.txt`、`gate-identity.txt`、`steps.tsv` 及各步的 `.command`、`.stdout`、`.stderr`；主要原件的校验值见 `used-originals.sha256`。本次原件保留，不以再跑替代。 |
| 写入范围 | 本席只提交本报告；正式复验仅通过原生工具写上述两份 P527 记录。未改候选、正式规格、正在运行的 Pulse 或项目设置；未推送、合并。 |

范围核对以 `efd70d6b..bfcb4617` 为准：产品与测试文件都在 `OWNERSHIP.md` 明授的 P527 路径内；变更工件仅 `tasks.md` 勾选，另有作者报告及 PM 的任务书文字修正。`c84ff44cf3cd..bfcb4617` 只差一份任务书；`6df0f2da..ed56baa0` 只改 `panel-snapshots.sh` 新增快照的采样入口及去色，首轮结果不因这次修改变成通过。`git diff --check efd70d6b..bfcb4617` 退出 0；文件清单见 `candidate-paths.txt`、`report-tip-paths.txt`、`sampling-diff.txt`。

## 实际结果

从本席执行 `TMPDIR=/var/tmp TEAM_GATES='bash /var/tmp/v217.tnur8h/gates.sh /var/tmp/v217.tnur8h' bash skills/teamsmith/scripts/team review P527 --dir /var/tmp/p527-review.jAoOpp --branch bfcb4617f1bb98f818480d1c61cb263d56459171` 一次，退出 1。原生工具在固定检出执行下表命令；行为子进程经 `env -i` 使用私有 HOME、配置及工具路径，不继承真实团队终端和环境。真实 Pi 使用脚本自身的私有 tmux、项目和 loopback 假模型。原件中的 worker 启动行包含 `--offline`，且 `agents-requests/` 为空；本次未到达发送模型请求或启动作业的步骤。

| 步骤 | 结果与原件 |
|---|---|
| 原 `ledger-ban.sh --names-file <项目已有名单路径>`，扫描固定候选 | 0。`ledger-candidate.stdout`：`scope=published files=3291 hits=0 names=ok user=resolved`。路径从本席 Git common-dir 定位，只把名单路径传给扫描，不读取、输出或修改名单内容。第一轮隐私失败仍保留在 `P527-dev.md`：1 处、`docs/team/tasks/P527-pulse-agent-work-status-apply.md:24`。 |
| `OPENSPEC_TELEMETRY=0 bun "$V217_TOOLS/openspec" validate pulse-agent-work-status --type change --strict --no-interactive` | 0。`openspec.stdout`：`Change 'pulse-agent-work-status' is valid`。只检查这一项变更。 |
| `bash skills/teamsmith/tests/spec-refs.sh --check` | 0。`spec-refs.stdout`：117 处、48 种引用，未声明 0、已停用 0。 |
| `env -u TMUX -u TMUX_PANE TMPDIR=/var/tmp P442_EVIDENCE=/var/tmp/v217.tnur8h/pi P442_KEEP=1 bash skills/teamsmith/tests/remind-tool-real.sh --select=work-status` | **1**，08:13:07–08:13:10 UTC，`passed=0 failed=1`；确实进入 `work-status`。`real-pi.stdout`、`real-pi.stderr`、`pi/work-status/` 以及保留的私有项目 `pi/run-8J6vIx/`。 |
| `TEAM_SMOKE_FAST=0 TEAM_SMOKE_KEEP=1 bash skills/teamsmith/tests/smoke.sh --select 13c,26,28,41 </dev/null` | **未执行**，首败后未到达。没有本轮 `bg-harness.log`、S4 改坏/还原、`p28-snapshots.log`、59/100/120 列中英文实际快照、§26 无活动列读数或 §41 非跳过与只读对照。作者首轮 `1011/1` 保留，本轮没有证据替代它。 |
| `bash skills/teamsmith/tests/team-bg-stop.sh </dev/null` | **未执行**，首败后未到达。作者旧版 `76/0` 不是本轮复验。 |

### 第一处失败：真实 Pi 的启动参数取证

`remind-tool-real.mjs:447–456` 先等待真实 `session_start`，再核对会话、PID、pane，然后读 `/proc/<pid>/cmdline`。实际失败在第 454 行的 `--session-id` 断言；完整 stderr 中的数组只有一个非空字段 `pi`，其余 516 项为空。按该断言的写法，未找到 `--session-id` 时取到数组第一个字段，于是报 `actual 'pi' / expected 'p527-assigned-session'`。下一条检查 `-e team-bg.ts` 的断言也没有执行。

同一运行保留了独立的正向身份材料：`pi/work-status/original-launch.txt` 明列 `--session-id p527-assigned-session` 和 `-e …/team-bg.ts`；`original.pid` 与 `events.jsonl` 同为 PID `3835439`，`session_start` 的实际 ID 为 `p527-assigned-session`，附同一 PID、pane `%0`、进程启动刻度 `129033961` 和 `value=idle` 的真实快照；`worker-final.frame` 显示 Pi v1.8.0 及已载入的 `team-bg.ts`。收尾的 `session_shutdown` 记录 `reason=quit`、`snapshot=null`，私有 socket 已不存在。这是首败后的清理，不是设计要求的忙时退出实验。

| 2.4 关键阶段 | 本轮边界 |
|---|---|
| 启动、初始 idle、仅 pending 的状态 | 真 Pi 启动和写入 idle 已观察；`assignment-pending.txt` 已保存，未提交该派单；`panel.sh` 未产生，没有观察到 pending 时的 `Session open` 或提交后的 `Idle` 画面。 |
| 真实请求开始、工具后继续、Escape 取消到 idle | 未到达；事件原件只有 startup 和退出清理的 quit，未出现 `agent_start`、工具结束或 aborted settlement。 |
| 重载、切到新会话、恢复原会话 | 未到达；没有代际或会话切换画面。 |
| 旧请求 A 返回并被采用；退出及按 `r` 后的 B；作业继续 | 未到达；没有 A/B 请求、回复、采用画面或作业记录。`release-A` 和 `release-job` 是 `finally` 创建的空释放文件，不是发生 A 或开过作业的证据。 |
| 等待新读数、失败后显示不可用、同 SID 替代进程拒用旧值 | 未到达；没有失败读数 F、替代进程或相应画面。 |

## OpenSpec assessment

本席及候选均未安装生成的 `openspec-verify-change` 技能，按报告模板用受审四工件、`panel` 正式说明及候选源码与实际回执做等价审阅；结构通过不替代行为验收。

| 维度 | 结果 | 证据 |
|---|---|---|
| Completeness | 3/8 项已勾，未达验收 | `tasks.md` 已勾 1.1、1.2、2.3；1.3、2.1、2.2、2.4 和 3.1 中的其余验收证据未齐。选段没跑、2.4 没走完，不能补勾。 |
| Correctness | 启动只获部分证据，其余未验 | `events.jsonl` 与真实 Pi 画面证实初始发布；没有实际 Pulse 画面。§13c 内置 S4 改坏后报错与还原未到达，不能声称变异已命中。 |
| Coherence | 静态边界符合，原行为未完全实测 | `team-bg.ts` 将 `work` 与原 `active`、作业表及通知判断分开：只从 Pi 的现有生命周期写状态文件，没有反向用它启动进程、触发通知或控制作业。`cmd-watch.sh` 在现有运行状态判断之后才读会话忙闲，作业数量另按经验证的发起工作树统计；`cmd-status.sh` / `common.sh` 增加可选的活动窗口及进程证据；`cmd-bg.sh` 共用记录核验，未把显示值接入 `list/stop` 的操作决定。这是差异审阅结论，未把它等同于 §41 / `team-bg-stop.sh` 实跑。 |

- CRITICAL 1：真实 Pi 回放用 Pi 启动后的进程标题区证明原始参数，导致唯一回放在第一帧前中止。由 PM 交回 `dev`，只修测试取证：在同一私有启动路径紧邻 `exec` 保存实际展开的参数与进程收据，再用现有的运行时 PID/启动刻度、pane 和 Pi 上下文 SID 做交叉核对。原启动和替代启动仍要分别核实是否传入发布扩展，不要删除身份核对，不要改产品。修正后由独立席位按授权重新验收。
- WARNING 0；SUGGESTION 0。未验证：上表所有未到达阶段、选段及停止作业，合并版待另行指令。真实重试、刷新用时、全库严格校验和全套均不在本轮范围；无结论。
- 结论：当前不具备接受或归档条件。按首败即停执行，无其他偏离；没有单独故意改坏产品或重跑。

本席公开文件检查在报告草稿进入本席工作树后执行：

```bash
TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```

`ledger-ban: root=<verify-worktree> scope=published files=3292 hits=0 names=ok user=resolved`；退出 0，08:18:52 UTC，原件 `ledger-seat.stdout`、`ledger-seat.stderr`、`ledger-seat.tsv`。本轮固定候选的 0 命中与历史首轮的 1 命中均保留，互不替代。

## 第二轮 · `a7340c48` · 2026-12-08T08:39:19Z

**BLOCKED: 真 Pi 和 Pulse 已实际运行，作业计数的界面检查在新答复回来前停止。** 这次修复解决了第一轮的启动参数问题；这次失败不能证明产品在成功读取新值后漏显示作业数。需要修正测试等待的画面，而不是借本次失败修改产品刷新或放宽作业数断言。

- 同一 `verify` 席位和 V217 分支，独立检出 `/var/tmp/p527-review-2831b7df.TrA55Z`，完整 SHA `a7340c481a414dc4e820809eb2e19d7b07494f71`，运行前后干净。与 `bfcb4617` 比较只改 `skills/teamsmith/tests/remind-tool-real.mjs` 的启动取证及 `docs/team/reports/P527-dev.md`；与作者交付 `2831b7df` 比较仅 PM 修正的一份任务书。`git diff --check bfcb4617..a7340c48` 退出 0，产品、规格、扫描器均未改。首轮中央 FAIL 和原件已另存于 `.pi/team/state/evidence/P527/verify-round1/`；下面所有实测证据都来自第二轮，不拼接首轮结果。
- 正式复验执行一次：`TMPDIR=/var/tmp TEAM_GATES='bash /var/tmp/v217-r2.BmqEen/gates.sh /var/tmp/v217-r2.BmqEen' bash skills/teamsmith/scripts/team review P527 --dir /var/tmp/p527-review-2831b7df.TrA55Z --branch a7340c481a414dc4e820809eb2e19d7b07494f71`。共用锁 `/var/tmp/teamsmith-smoke.lock`，排队 1 秒、执行 35 秒，退出 **1**。记录 `docs/team/reviews/P527.md` 与 `P527-verify.log`。实际入口、分步时刻/退出码、完整 stdout/stderr 在 `/var/tmp/v217-r2.BmqEen/`；`review.sh`、`gates.sh` 可供重放，主要原件校验值见 `used-originals.sha256`。本轮没有再次执行 OpenSpec 严格校验和引用检查；两项沿用上一轮，并以本次文件差异确认相应输入未变。
- 候选 `ledger-ban.sh --names-file <项目已有名单路径>` 退出 0，`ledger-candidate.stdout`：`scope=published files=3291 hits=0 names=ok user=resolved`；沿用原名单，不读取、输出或修改名单内容。
- 唯一行为入口执行一次：`env -u TMUX -u TMUX_PANE TMPDIR=/var/tmp P442_EVIDENCE=/var/tmp/v217-r2.BmqEen/pi P442_KEEP=1 bash skills/teamsmith/tests/remind-tool-real.sh --select=work-status`；环境、HOME、终端及模型 loopback 隔离方式同第一轮，08:38:44–08:39:18 UTC，退出 **1**，`passed=0 failed=1`。原始回执 `real-pi.stdout` / `real-pi.stderr`；原始运行目录 `pi/run-w2ToA6/`，实测帧和读取记录 `pi/work-status/`。

| 阶段 | 第二轮实测 |
|---|---|
| 真实启动及身份 | `original-argv.bin` 为同一个 Bash 即将交给 `exec` 的 21 个以 NUL 分隔的参数，包含 `--session-id p527-assigned-session` 与一个 `-e …/team-bg.ts`；`original-start.txt`、`timeline.jsonl`、`events.jsonl` 和私有项目 `original.pid` 同证 PID `3996633`、启动刻度 `129187611`、pane `%0`、相同实际 SID，启动快照是 `idle`。原进程的参数取证通过；替代 Pi 未启动，未观察到其取证。 |
| 未提交派单、提交后、实际开始 | `pending-open.{txt,frame}` 同时记录无 `work_status` / `Session open`；`committed-idle.{txt,frame}` 记录 `idle` / `Idle`；`events.jsonl` 的 `agent_start` 在 08:39:06.959 写出 `busy`，`busy-before-tool.{txt,frame}` 记录 `busy` / `Busy`。`requests.jsonl` 保留两次发给私有假模型的真实请求。 |
| 真工具结束且作业继续 | 08:39:17.613 的 `tool_end` 无错、快照仍为 `busy`。`job-record.txt` 的作业 PID `4117852`、启动刻度 `129190839` 已获活进程核对，发起目录是代理工作树、执行目录是其上级项目。随后独立真实读取 `busy-with-job.txt` 得 `work_status=busy, background_jobs=1`。这一条验证了读数，不等于验证 Pulse 采用了该读数。 |
| 第一个失败 | `remind-tool-real.mjs:544–547,580` 在按 `r` 后只等待能在旧画面找到的 `Busy`，而 `Background jobs 1` 是等完才检查。两张原始图 `busy-before-tool.frame` 和 `busy-with-job.frame` 经 `cmp` 退出 0、逐字节相同。`agents-requests/order.jsonl` 显示旧 `request-F312Hl` 在 08:39:07.644 返回 0，只含 Busy、无作业数；按键在 08:39:17.956，新 `request-diqepk` 于 08:39:18.009 启动，未留下 sampled/return 或 stdout/rc。故界面检查拿到未更新的图后报 `false !== true`；没有成功返回却没有显示的证据。 |
| 首败后未到达 | 未发送 Escape；只见清理产生 `agent_settled(aborted=false)` 和 `session_shutdown(reason=quit)`，不计取消或忙时退出。未执行重载、会话切换及恢复；未采样或采用 A/B/F、未测试失败后显示不可用、未测试退出时作业仍继续或同 SID 替代 Pi 拒用旧值。其余选段 `13c,26,28,41` 与 `team-bg-stop.sh` 仍未执行；无本轮 S4 改坏/恢复、59/100/120 列画面、§26/§41 或停止作业证据。 |

CRITICAL 1：由 PM 交回 `dev`，在真实终端回放中，等待指定代理行同时满足新的状态与作业数再取帧，不要让上一张只有 `Busy` 的稳定画面满足下一步条件；保留真实读数、对应返回和实际采用的画面。继续保留 A/B 的脏分支标记和先后顺序，不能用独立 JSON 代替画面。当前只能接受启动取证修复、前三张画面和继续时的真实读数，不能接受 2.4 或准备合并。按任务书首败即停，未加跑其他行为、未改候选或重启 Pulse。

本席账本扫描：在含第二轮报告的本席树重复原 `ledger-ban.sh` 命令，`scope=published files=3292 hits=0 names=ok user=resolved`，退出 0，08:43:44 UTC；原件 `ledger-seat.stdout`、`ledger-seat.stderr`、`ledger-seat.tsv`。

## 第三轮 · `1edc6776` · 2026-12-08T08:59:17Z

**BLOCKED: 作业数和取消阶段实测已通过；首败在重载后对新请求的预期。** 实际重载撤回旧值，在同一 Pi 进程绑定新记录；原有重载通知随即发起新的真实请求，新记录变成 `busy`。测试在私有假模型尚未答复时就要求 `idle`，实际读到 `busy` 和作业数 1。这是本轮“新工作一开始就显示忙”的正向读数，不是旧忙状态残留，也没有核实重载后新请求结算并更新画面。

- 固定独立干净检出 `/var/tmp/p527-review-b07a4aeb.Trvo5V`，完整 SHA `1edc6776401fca296e26f29c4572266d710488f2`，原 `verify` 席位和 V217 分支。`a7340c48..1edc6776` 仅测试 `panelRow` 和作者报告，`b07a4aeb..1edc6776` 仅任务书去名；`git diff --check a7340c48..1edc6776` 退出 0，产品、规格未变。新等待把状态、作业数及分支脏标记都放进同一代理行的判定，继续保存稳定后的完整终端帧。第二轮旧帧仅作只读对照，未重跑旧版；两轮原生 FAIL 及原件均在 `.pi/team/state/evidence/P527/verify-round{1,2}/`。
- 原生复验一次：`TMPDIR=/var/tmp TEAM_GATES='bash /var/tmp/v217-r3.4ClX0t/gates.sh /var/tmp/v217-r3.4ClX0t' bash skills/teamsmith/scripts/team review P527 --dir /var/tmp/p527-review-b07a4aeb.Trvo5V --branch 1edc6776401fca296e26f29c4572266d710488f2`。`docs/team/reviews/P527.md` 与 `P527-verify.log` 为第三轮 FAIL；共用机器锁，排队 0 秒、执行 60 秒、退出 **1**，非超时。本轮实际入口、分步时刻/退出码、完整 stdout/stderr 及校验值在 `/var/tmp/v217-r3.4ClX0t/`，其中 `review.sh` / `gates.sh` 是重放入口。候选隐私检查退出 0（3291 文件、0 命中、名单和用户名检查均执行）；沿用最初通过的单变更及引用检查，没有重跑。
- 仅运行一次 `env -u TMUX -u TMUX_PANE TMPDIR=/var/tmp P442_EVIDENCE=/var/tmp/v217-r3.4ClX0t/pi P442_KEEP=1 bash skills/teamsmith/tests/remind-tool-real.sh --select=work-status`，使用私有 HOME、tmux、项目和 loopback，08:58:18–08:59:17 UTC，退出 **1**，`passed=0 failed=1`；`real-pi.stdout` / `.stderr`、私有项目 `pi/run-l1qpBi/` 及 `pi/work-status/` 原件保留。以下证据全部来自这一次连续运行。

| 阶段 | 第三轮实测 |
|---|---|
| 真实启动到 Busy | `original-argv.bin`、`original-start.txt`、`timeline.jsonl` 与 `events.jsonl` 对齐 PID `3171600`、启动刻度 `129304986`、pane `%0`、实际 SID `p527-assigned-session`，发给 `exec` 的参数含指定 SID 和 `-e …/team-bg.ts`。`pending-open.frame`、`committed-idle.frame`、`busy-before-tool.frame` 再次分别看到 `Session open`、`Idle`、`Busy`。 |
| 作业 1 及取消 | 08:58:54.132 工具成功结束，Pi 仍忙，真正的作业 PID `3320976`、启动刻度 `129308472` 见 `job-record.txt`，发起工作树和执行目录不同；新请求 `request-6hrWSj` 于 08:58:54.891 成功返回 `busy, background_jobs=1`，`busy-with-job.frame` 是新画面，同一行出现 `Busy · Background jobs 1`。08:59:04.119 按 Escape，08:59:05.162 实际 `agent_settled(aborted=true)` 写 `idle`；`request-23DdMV` 成功返回 `idle, background_jobs=1`，`cancelled-idle.frame` 显示 `Idle · Background jobs 1`。这更正了第二轮的旧画面问题。 |
| 重载时确有新工作 | `events.jsonl`：08:59:16.037 `session_shutdown(reload)` 时无旧快照，08:59:16.236 同 PID、同 SID 以新实例绑定时记录无读数，08:59:16.245 新 `agent_start` 写 `busy`。`worker-final.frame` 有重载通知与 `Working`；`requests.jsonl` 的第三条 loopback 请求携带该通知；`reload-snapshot` 明示是新实例的 `busy`，`reload.txt` 由实际 agents 入口成功读得 `busy, background_jobs=1`。第 628 行立即预期 `idle`，在此报错。没有 `reload.frame`，不能把 `panel-final.frame` 中仍显示的取消后的 `Idle` 算成重载的结果。清理释放第三条请求后才产生非取消的 `agent_settled` 和正常退出，不是按顺序完成的重载后观察或忙时退出。 |
| 未到达 | 未完成 `/reload` 新请求结算后的重新读取和终端帧，未到 `/new`、`/resume`、忙时退出仍有作业、A 旧回包实际采用、退出且按 `r` 后的 B、F 不可用或同 SID 替代 Pi。没有运行 `13c,26,28,41` 或 `team-bg-stop.sh`，不补勾，不声称已完成 S4 改坏/恢复、只读对照、宽度或停止作业验收。 |

CRITICAL 1：交 `dev` 只修私有 `work-status` 回放。候选未改的 `team-notify.ts:790–813` 在 `session_start(reason=reload)` 用 `triggerTurn: true` 发送 `[teamsmith-reloaded]`；实际请求和 Pi 事件证明原有通知启动了这次工作。测试现在只按请求序号安排答复，把第 3 条留给以后故意保持忙碌的退出场景（`remind-tool-real.mjs:384–396,632–635`），但重载通知先用掉这一条。应在私有 loopback 分辨重载通知和后来的退出请求，观察通知请求实际完成并结算后再验 `Idle` 与作业数，另把退出请求按其实际内容保持住。保留新实例、真实事件、按键和画面断言；不移除正常通知、不改产品、不把清理阶段当作通过。按任务书首败即停，未重试、不合并、不重启 Pulse。

第三轮本席账本扫描：在含第三轮报告的本席树执行原 `ledger-ban.sh` 命令，`scope=published files=3292 hits=0 names=ok user=resolved`，退出 0，09:03:43 UTC；原件 `ledger-seat.stdout`、`ledger-seat.stderr`、`ledger-seat.tsv`。

## 第四轮 · `bd0fbc27` · 2026-12-08T09:16:25Z

**BLOCKED: 重载和实际退出后的成功读数均已到达终端，故意失败的 F 未观察到代理区不可用的画面。** F 后还发生了两次成功读取；留下的是退出行，不足以判断 Pulse 在这两次成功读取之前曾否采用不可用画面。不能据此认定产品没处理失败，也不能把 F 算通过。

- 固定检出 `/var/tmp/p527-review-8a81044a.DO0vjP`，完整 SHA `bd0fbc271fc863db9a33f5b379cc2cf47b9444a6`；原 `verify`、原 V217 分支。检出前后干净，`git diff --check 1edc6776..bd0fbc27` 退出 0。与第三轮只有 `remind-tool-real.mjs` 的实际输入识别、重载结算等待及作者报告变更；与作者交付 `8a81044a` 只差任务书去名。规格和产品文件未变，未重复严格校验或引用检查；前三轮原生 FAIL 分别保留在 `.pi/team/state/evidence/P527/verify-round{1,2,3}/`。
- 正式复验一次：`TMPDIR=/var/tmp TEAM_GATES='bash /var/tmp/v217-r4.Tl4v4r/gates.sh /var/tmp/v217-r4.Tl4v4r' bash skills/teamsmith/scripts/team review P527 --dir /var/tmp/p527-review-8a81044a.DO0vjP --branch bd0fbc271fc863db9a33f5b379cc2cf47b9444a6`。共用锁排队 1 秒、实际执行 145 秒、退出 **1**，`docs/team/reviews/P527.md` 和 `P527-verify.log` 记录第四轮 FAIL。原件根 `/var/tmp/v217-r4.Tl4v4r/`，`review.sh`、`gates.sh` 为重放命令，另有 `steps.tsv`、各步完整 stdout/stderr 与 `used-originals.sha256`。候选隐私扫描退出 0，3291 文件、0 命中，沿用项目原名单。
- 行为只运行一次 `env -u TMUX -u TMUX_PANE TMPDIR=/var/tmp P442_EVIDENCE=/var/tmp/v217-r4.Tl4v4r/pi P442_KEEP=1 bash skills/teamsmith/tests/remind-tool-real.sh --select=work-status`；私有 HOME/终端/项目及 loopback，09:14:01–09:16:24 UTC，退出 **1**，`passed=0 failed=1`。保存的私有项目 `pi/run-OFGJb0/`、帧和真实读数 `pi/work-status/`，以下均为此次连续运行所得，时刻均为 UTC。

| 阶段 | 第四轮实测 |
|---|---|
| 启动、作业和取消 | `original-argv.bin`、`events.jsonl`、`timeline.jsonl` 对齐 PID `1722496`、启动刻度 `129399330`、pane `%0`、SID `p527-assigned-session` 与已传入的发布扩展。工作开始前和开始后有 `Session open`、`Idle`、`Busy` 实际帧；工具启动作业 PID `1839542`、启动刻度 `129402459`，发起工作树和执行目录不同；`busy-with-job.frame`、`cancelled-idle.frame` 分别显示忙、空闲和同一作业数 1，实际取消结算为 `aborted=true`。 |
| 重载、切换、恢复 | 同一 PID/SID 在 09:14:55.099 撤旧快照、09:14:55.314 新实例绑定、09:14:55.323 通知引发实际 `agent_start`、09:14:55.719 正常结算。`requests.jsonl` 第 3 条是重载通知，第 4 条才是后来输入的 `P527_EXIT_WHILE_BUSY`。`reload.frame` 为 `Idle`，`new.frame` 是另一 SID 的 `Session open`，`resume.frame` 回到原 SID 的 `Idle`；三帧均有 `Background jobs 1`，对应 `.txt` 读数与 `.jsonl` 时序一致。 |
| A 等待中及采用旧回应 | 按 `r` 09:15:27.698，A `request-7jhfia` 于 09:15:28.125 采得 `busy, dirty=true, background_jobs=1`，暂不返回；`A-pending.frame` 仍是 `Busy` 和干净分支 `wrk`。09:15:28.218 证实原 Pi 进程退出、pane 已死，旧快照原字节留下。A 于 09:15:28.227 退出 0 后，`A-adopted.frame` 真的出现 `Busy`、作业 1 和 `wrk *`，证明旧回应被采用，不是跳过 A 直接拍到 B。 |
| B 退出后成功读取及采用 | 09:15:37.913 再按 `r`；B `request-4cb58x` 09:15:37.948 开始，是 A 之后第一条在退出后发起的读取，09:15:38.570 返回 0，`exited, dirty=false, pane_exit=signal=9, background_jobs=1`，没有 `work_status`。`B-adopted.frame` 的 `wrk` 无星号、显示 `exited · unknown · Background jobs 1`，没有 `Busy`、`Idle` 或 `Session open` 字样。成功新读数去除旧忙态这一项已实测通过。 |
| F 首败：没有取得不可用画面 | 09:15:48.313 按 `r`；F `request-j1mLpw` 实际 CLI 返回 0，测试转发器在 09:15:48.980 记录其回给面板的退出码 23，两个退出值不是同一层。`F-degraded.frame` 及 `pty-scene-091624-2165725.txt` 的代理区仍有 `dev … exited … wrk`；画面其他区的 `—` 不作证。等待耗尽退出 1（`real-pi.stderr` 第 699 行的调用），不是总门禁超时。F 之后普通请求 `request-AH8e60`、`request-GH16Gp` 又在 09:15:54.852、09:16:12.792 成功返回；原件没有证明 F 的失败结果曾被采用。因此只证实“F 已送出失败、未捕捉到代理区不可用”，没有证实产品收到失败后仍长期停在旧行。终端辅助脚本对缺 `pty_pane_state` 的调用也会打印“窗口已经不在”，而其后有完整 `panel-final.frame`；不将该诊断当作窗口退出证据。 |
| 未到达 | 未启动同 SID、不发新值的替代 Pi；`dead-original-snapshot` 与清理后的原记录逐字节相同，但这不是替代进程拒用旧记录的证据。未执行选段 `13c,26,28,41` 或 `team-bg-stop.sh`，无本轮 S4 改坏/恢复、59/100/120 列、§26/§41 或停止作业回执。 |

CRITICAL 1：请 PM 将 F 的取证问题交回 `dev`。`data.ts` 自实施前至候选逐字节相同，现有失败路径按非零退出把该区记为不可用，并没有“失败照用旧值”的规则；`layout.ts:570–576` 为不可用代理区画 `—`。同次回放应为 F 单独确认代理区的实际采用过程，区别于随后恢复的成功回复；可在现有测试转发器隔离后续返回并保存确切采用的目标区画面，或按工件用现有数据检查做失败对照。若仍失败，先查明失败结果是否被采用，不放宽为看见任意 `—`、不改产品刷新节奏、不将末帧当中间帧。沿用已过的重载及 A/B 判断；完整 2.4、合并版及归档条件未满足。首败即停，未重试、不合并或重启 Pulse。

第四轮本席账本扫描：在含第四轮报告的本席树执行原 `ledger-ban.sh` 命令，`scope=published files=3292 hits=0 names=ok user=resolved`，退出 0，09:20:32 UTC；原件 `ledger-seat.stdout`、`ledger-seat.stderr`、`ledger-seat.tsv`。

## 第五轮 · `0a8b1aef` · 2026-12-08T09:34:34Z

**BLOCKED: 私有回放在确认窗口退出的早一步断言先失败；修订后的 F 未执行。** 同一次回放走过重载、切换、恢复和 A 等待，但 `remind-tool-real.mjs:683–686` 先等待原进程不再活跃，再只查询一次 tmux 窗格状态，立即要求 `pane_dead=1`。实际返回 `%0 951412 0 951286`，`0 !== 1`。内核进程检测先达成，不等于 tmux 已更新窗口状态；本轮没有观察到这个更新或采用 A 的画面，不应称 Pulse 误报。第四轮对 A/B 采用的成功证据仍有效。

- 同一 `verify`、同一 V217 分支；固定独立检出 `/var/tmp/p527-review-2b6d2c16.Mvzs94`，完整 SHA `0a8b1aef4c29920e64a902c81a0fb531a8ea08d9`，前后干净。`bd0fbc27..0a8b1aef` 仅私有回放 F 及作者报告，`2b6d2c16..0a8b1aef` 仅任务书去名；`git diff --check bd0fbc27..0a8b1aef` 退出 0。原 A/B 测试、产品、结构及引用输入均未变；结构和引用不重跑。前四轮 FAIL 和原件保留在 `.pi/team/state/evidence/P527/verify-round{1,2,3,4}/`。
- 原生复验一次：`TMPDIR=/var/tmp TEAM_GATES='bash /var/tmp/v217-r5.8ZJ1cb/gates.sh /var/tmp/v217-r5.8ZJ1cb' bash skills/teamsmith/scripts/team review P527 --dir /var/tmp/p527-review-2b6d2c16.Mvzs94 --branch 0a8b1aef4c29920e64a902c81a0fb531a8ea08d9`。`docs/team/reviews/P527.md` 与 `P527-verify.log` 为第五轮 FAIL：共用锁排队 1 秒、执行 85 秒、退出 **1**。候选隐私扫描退出 0，3291 文件、0 命中，名单和用户名检查均实际执行。入口 `review.sh`、`gates.sh`、完整 `.stdout`/`.stderr`、`steps.tsv` 和 `used-originals.sha256` 均在 `/var/tmp/v217-r5.8ZJ1cb/`。
- 单次行为入口 `env -u TMUX -u TMUX_PANE TMPDIR=/var/tmp P442_EVIDENCE=/var/tmp/v217-r5.8ZJ1cb/pi P442_KEEP=1 bash skills/teamsmith/tests/remind-tool-real.sh --select=work-status`，使用同样的私有 HOME/终端/项目及本地假模型。09:33:09–09:34:33 UTC，退出 **1**，`passed=0 failed=1`；原件 `real-pi.stdout` / `.stderr`、`pi/run-bkTw5s/` 及 `pi/work-status/`。

| 阶段 | 第五轮实测 |
|---|---|
| 启动、会话切换、作业 | `timeline.jsonl` 的实际 PID `951412`、启动刻度 `129514173`、pane `%0`、SID `p527-assigned-session`；`reload.frame`、`new.frame`、`resume.frame` 分别显示 `Idle`、`Session open`、`Idle`，均有作业数 1。作业 PID `1063517`、启动刻度 `129517178` 见 `job-record.txt`。 |
| A 等待及首败 | 09:34:33.203 按 `r`；A `request-46c2bV` 09:34:33.592 确认 `running, busy, dirty=true, background_jobs=1`，`A-pending.frame` 仍显示 Busy、作业 1、无星号。原 Pi 的进程退出判据先满足，但读取 pane 已退出的断言仍得到 0。未写 `worker-exited` 时序事件；A 于 09:34:33.634 返回 0，是失败后 `finally` 的释放，不是成对验收的采用证明。没有 `A-adopted.frame`，旧快照字节与清理后原记录仍相同。 |
| 未到达 | 无 B、F 请求或画面，无替代进程、无验证后的作业结束；`release-F` 是 `finally` 的空文件，不表示 F 已执行。未运行 `13c,26,28,41` 或 `team-bg-stop.sh`。原定顺序首败停止，未重试、未改任何测试、候选或真实 Pulse。 |

CRITICAL 1：由 PM 交 `dev` 修私有回放的退出观察。发出终止信号后继续用现有有界条件等待，既确认原 PID/启动刻度已不活跃，也确认同一 pane 的退出标志为 1，保存两项实际读数后再释放 A。不能用固定等待代替证据、移除 pane 断言、放宽响应时限或改产品。本轮 F 修改范围经静态核对未碰 A/B，但未实测；只保留第四轮 A/B 已达到的结论，不能宣布完整 2.4 通过。

第五轮本席账本扫描：在含第五轮报告的本席树执行原 `ledger-ban.sh` 命令，`scope=published files=3292 hits=0 names=ok user=resolved`，退出 0，09:36:32 UTC；原件 `ledger-seat.stdout`、`ledger-seat.stderr`、`ledger-seat.tsv`。

## 第六轮 · `8bdb8255` · 2026-12-08T09:52:29Z

**BLOCKED: 真 Pi 回放 1/0；选段 1008/1/3。** 第五轮的终端退出等待已修好；完整的实际生命周期、A/B、F、同 ID 替代和作业结束都在本轮观察到。唯一报红 `28-c` 来自测试选错 `verify` 行，而不是原图中缺少状态、作业数、任务或退出原因。下一条 `team-bg-stop.sh` 未运行，整体验收不能记通过。

- 同一 `verify`、同一 V217 分支；固定独立检出 `/var/tmp/p527-review-fd9ca896.heSF1X`，完整 SHA `8bdb8255116a17025696036ae857e5c2017404e5`，前后干净。`0a8b1aef..8bdb8255` 仅私有回放退出等待及作者报告；`fd9ca896..8bdb8255` 仅任务书去名。`git diff --check 0a8b1aef..8bdb8255` 退出 0，F、产品、正式说明和结构/引用输入未变。前五轮原生 FAIL 及原件仍在 `.pi/team/state/evidence/P527/verify-round{1,2,3,4,5}/`。
- 原生复验一次：`TMPDIR=/var/tmp TEAM_GATES='bash /var/tmp/v217-r6.rkMFV4/gates.sh /var/tmp/v217-r6.rkMFV4' bash skills/teamsmith/scripts/team review P527 --dir /var/tmp/p527-review-fd9ca896.heSF1X --branch 8bdb8255116a17025696036ae857e5c2017404e5`。`docs/team/reviews/P527.md` 和 `P527-verify.log` 为第六轮 FAIL；共用锁排队 1 秒，执行 552 秒，退出 **1**。候选隐私扫描退出 0，3291 个文件、0 命中，名单与用户名检查实际执行。OpenSpec 严格单变更及引用检查沿用已通过原件，本轮不重跑。
- 原始命令及结果根 `/var/tmp/v217-r6.rkMFV4/`，`review.sh`、`gates.sh` 可重放，`steps.tsv`、各 `.command/.stdout/.stderr`、`used-originals.sha256` 记录实际入口、时刻、退出值和证据。`env -u TMUX -u TMUX_PANE TMPDIR=/var/tmp P442_EVIDENCE=/var/tmp/v217-r6.rkMFV4/pi P442_KEEP=1 bash skills/teamsmith/tests/remind-tool-real.sh --select=work-status` 在私有 HOME、tmux、项目和 loopback 执行一次，09:43:17–09:45:19 UTC，退出 **0**，`PASS real Pi work-status`、`passed=1 failed=0`。下表都来自此次连续运行，原件 `pi/work-status/`、现场 `pi/run-GDVfrA/`。

| 真 Pi 阶段 | 第六轮证据（UTC） |
|---|---|
| 启动、继续、取消、重载和切回 | `original-argv.bin`、`events.jsonl`、`timeline.jsonl` 对齐原 PID `2775934`、启动刻度 `129574922`、pane `%0`、`p527-assigned-session`，启动参数含发布扩展。`pending-open.frame → committed-idle.frame → busy-before-tool.frame → busy-with-job.frame → cancelled-idle.frame` 分别见未确认、空闲、开始忙、工具后仍忙带作业 1、实际取消结算后空闲带作业 1。`reload.frame` 同 PID/SID 在通知实际完成后回到 Idle；`new.frame` 换 SID 成 Session open；`resume.frame` 恢复原 SID 成 Idle，三帧作业 1。实际模型重试不在范围内。 |
| A 待更新与退出后采用旧读数 | A `request-KUAExd` 09:44:41.508 开始，09:44:41.885 采得 `busy, dirty=true, jobs=1`。`A-pending.frame` 仍是没星号的旧 Busy 画面。09:44:41.991 实际 `originalAlive=false`、同 pane 和原 PID 报 1；09:44:42.008 A 才返回 0，未触及原 15 秒时限。`A-adopted.frame` 的 Busy / 作业 1 / `wrk *` 证明旧结果确被采用。 |
| B 退出后成功刷新 | 按 `r` 于 09:44:50.926，B `request-ay0kAq` 09:44:50.959 开始，是退出后首条新请求；09:44:51.532 返回 0，`exited, dirty=false, pane_exit=signal=9, jobs=1`，无 `work_status`。`B-adopted.frame` 同行无星号、显示退出和作业 1，不再显示任何会话工作字样。 |
| F 读取失败后采用不可用画面 | F `request-aIShCp` 09:45:00.800 由测试转发器返回 23；真实 CLI 原读取退出 0，二者是不同层。后续 `request-nrQZc6` 09:45:06.888 开始并等候。`F-adopted` 记录于 09:45:09.382，原 `F-degraded.frame` 的 `agent` 卡只显示 `—`、没有代理行；后续请求 09:45:09.402 才成功返回，无中途返回或等待超时。 |
| 同 ID 替代、旧快照不再采用、作业结束 | 新 PID `3211356`、启动刻度 `129586074`、同 pane 及实际 SID，无 `-e team-bg.ts`，其余原扩展仍加载；`replacement-argv.bin`、`timeline.jsonl`、`events.jsonl` 互证。老 `dead-original-snapshot` 与最终留存文件逐字节相同（`cmp` 退出 0）；实际 `replacement-open.txt` 无 `work_status` 但作业 1，`replacement-open.frame` 为 `Session open · Background jobs 1`。随后释放发起于工作树、在项目根执行的作业；`job-exited` 于 09:45:19.455 确认原作业 PID `2893338`/启动刻度 `129577975` 已结束。 |

### 选段：一个快照测试取错行，停止作业未到达

`TEAM_SMOKE_FAST=0 TEAM_SMOKE_KEEP=1 bash skills/teamsmith/tests/smoke.sh --select 13c,26,28,41 </dev/null` 实际一次，09:45:19–09:52:28 UTC，退出 **1**。`selected.stdout`、`selected.stderr` 为完整输出。共享锁沿用原生复验的祖先进程持有证明，没有再排第二把锁；私有 socket 在 `/var/tmp/.t-1000.LIYhmz/tmux-1000/default`。请求四段及其前置共 17 段，**1008 通过、1 失败、3 跳过**；三个跳过均是前置 `skill-load` 找不到 `dist/core/skills.js`，不是 §41 跳过。不是全套验收；以下 124 个段未跑，与 `selected.stdout` 的「选段：这次没跑的段」一致：

```text
0e 0f 0g 0h 0i 1 1b 1c 3 4b 4c 6b 6c 6d 6e 6g 6h 6j 6k 7 7b 8 9 10 10b 10c 11 11b 11b2 11b3 11b4 11c 11d 11e 11e2 11f 11g 11h 11i 11j 14b 15b 15c 12 13 13b 12b 12b-h0 12b-h0b 12b-h0d 12b-h0c 12b-pi 12b-pi2 12b-pi3 14 14c 54 14d 17 18b 18c 19 20 21 22 23 24 25 29 30 31 31c 32 33 12e 12f 12g 12h 12i 12j 12k 34 34b 34c 34d 35 36 37 38 38m 39 40 42 43 44 45 46 47 48 49 50 51 51m 51b 51c 52 53 57 58 15 55 56 59 60 61 61b 62 63 64 65 66 68 69 67
```

| 段 | 执行与原件 |
|---|---|
| §13c | 74/0/0。`/var/tmp/teamsmith-smoke-pm_skills-deb708fe.fhrusF/bg-harness.log:34–35`：现有 S4 在私有副本故意把中间结束也写成 Idle，实际 `start=busy intermediate=idle`，原「中间仍忙」断言不成立；回到候选实现同一行为又通过。无额外变异运行。 |
| §26 | 156/0/0。`selected.stdout` 中 §26-a 沙盒重建与提交的 994871 字节一致；§26-h 关闭活动列后 JSON `activity` 为空，仍有忙态和独立作业数。 |
| §41 | 121/0/0，实际完成。`selected.stdout:980–1034` 有原四态、`state/pane/pane_exit`，缺失/损坏/错身份、同源副本、冲突来源、退出后作业仍活、结束但未取结果不再计入；每个观察前后目录、条目类型、字节及修改时刻不变。 |
| §28 | 175/1/0。`/var/tmp/teamsmith-smoke-pm_skills-deb708fe.fhrusF/p28-snapshots.log` 保留子测试 **59/4**。59 列中英文全过且 `41k/272k` 完整；100/120 列中英文均通过宽度检查，但四帧的行内容断言都错读上方 `V13 · verify · 09:00:00`。六份实际快照和去色前原件在 `/var/tmp/teamsmith-panel-snapshots-pm_skills-deb708fe.5Ffq0p/`。 |
| 停止作业 | `bash skills/teamsmith/tests/team-bg-stop.sh </dev/null` **未执行**，选段退出 1 后停止。实际 Pi 回放的自身作业释放不替代这条检查。 |

**CRITICAL 1：§28 只修测试选行。** `panel-snapshots.sh:150–170` 的 `row('verify')` 在全帧找第一次包含 `verify` 的行，抓到最近交付记录而非代理卡。只读检查现存六帧（`saved-width-rows.txt`）确认代理行唯一：100 列英文 `Open · Jobs 1`、仍有 `P16`；120 列英文 `Session open · Background jobs 1`、仍有 `P16`；100/120 中文均有 `会话已打开 · 后台作业 1` 和 `P16`。四帧的实际 `verify` 行均带 `P77` 和 `quota`。这定位了测试自身的失败，不把正式结果改成通过；请 `dev` 按代理卡数据行的起点定位（不要把真任务或退出原因约束放宽），再由 PM 明授仅复验受影响快照与尚未到达的停止作业。无需改产品或重跑已通过的真 Pi。未重试，未合并，未重启 Pulse。

第六轮本席账本扫描：在含第六轮报告的本席树执行原 `ledger-ban.sh` 命令，`scope=published files=3292 hits=0 names=ok user=resolved`，退出 0，09:55:40 UTC；原件 `ledger-seat.stdout`、`ledger-seat.stderr`、`ledger-seat.tsv`。

## 第七轮 · `92a5c247` · 2026-12-08T10:02:13Z

**PASS（候选版，组合证据）：** 六张原始画面按新断言全过，旧断言相同输入仍是 2/4；一次停止作业为 76/0。第六轮真实 Pi 1/0 和 §13c／§26／§41 的原证据可适用于本候选，因为这几处产品、测试、回放和规格没有改变。旧选段总数仍是 1008/1/3，不改作全绿。

- 同一非实现席 `verify`、同一 V217 分支；候选 `/var/tmp/p527-review-6d264cd0.BXKT5t`，完整 SHA `92a5c247e3ac0916de437e809545f7eb9ebf88b6`，运行前后干净。`8bdb8255..92a5c247` 范围只有 `panel-snapshots.sh` 的新矩阵选行函数和作者报告；`6d264cd0..92a5c247` 只差 PM 的任务书去名修正。`git diff --check` 退出 0；`candidate-paths.txt`、`report-tip-paths.txt`、`snapshot-locator-diff.txt`、`unchanged-paths.txt` 分别记录范围及产品、OpenSpec、真实 Pi 脚本、停止作业脚本逐字节不变。首轮至第六轮的原生 FAIL 在 `.pi/team/state/evidence/P527/verify-round{1,2,3,4,5,6}/`，不被本轮 PASS 覆盖。
- 原生复验仅一次：`TMPDIR=/var/tmp TEAM_GATES='bash /var/tmp/v217-r7.NONuAT/gates.sh /var/tmp/v217-r7.NONuAT' bash skills/teamsmith/scripts/team review P527 --dir /var/tmp/p527-review-6d264cd0.BXKT5t --branch 92a5c247e3ac0916de437e809545f7eb9ebf88b6`。`docs/team/reviews/P527.md` 和 `P527-verify.log` 记录 PASS 及实际执行席位；原生已持有 `/var/tmp/teamsmith-smoke.lock`，排队 1 秒、执行 6 秒、退出 **0**，两步顺序执行，未重入第二把锁。`/var/tmp/v217-r7.NONuAT/` 保存 `review.sh`、`gates.sh`、`verify-frames.sh`、`steps.tsv`、各项 `.command/.stdout/.stderr` 和 `used-originals.sha256`。

| 本轮入口 | 退出值与原件 |
|---|---|
| `bash /var/tmp/v217-r7.NONuAT/verify-frames.sh /var/tmp/v217-r7.NONuAT` | 10:02:06 UTC，退出 **0**。原六张去色帧与第六轮 `used-originals.sha256` 里六个值全部相符；从原 `.ansi` 拷贝，用原 `LC_ALL=C sed -E` 去色，再与原 `.txt` 逐字节相同。本轮 `frames/` 保存两套 Git 原脚本及按唯一 here-doc 原样提取的 Python、原输入和每帧 `.command/.stdout/.stderr/.rc`。两版从 `if lang == 'zh'` 起的断言逐字节相同。`frame-results.tsv` 记录旧版 2/4、新版 6/0，旧版四条均按预期指出 `V13 · verify · 09:00:00`。 |
| `env -u TMUX -u TMUX_PANE TMPDIR=/var/tmp bash skills/teamsmith/tests/team-bg-stop.sh </dev/null` | 10:02:06–10:02:12 UTC，在私有 HOME、环境与测试自建项目内执行一次，退出 **0**。`bg-stop.stdout` 尾部 `✓ 76 ✗ 0`，实测正确作业停止、无关进程不受影响、`list` 和 `stop` 的身份拒绝理由一致及结束 leader 的情况。`bg-stop.stderr` 保留第 214 行第一次停止前尚无 `bg.log` 的提示；脚本把此时原行数算为 0，随后实测确新增 1 行，两项断言均通过。 |

### 六帧对照和覆盖范围

| 原始画面 | 旧 / 新退出值 | 保留的用户可见信息 |
|---|---|---|
| 59 列中英文 | 各 0 / 0 | 区分三种会话状态、独立作业数，`dev` 会话用量完整 `41k/272k`。 |
| 100 列中英文 | 各 1 / 0 | 英文 `Open · Jobs 1` 而不是 `Background jobs`；中文会话已打开与后台作业数，`P16` 未消失，真实 `verify` 行保存 `P77`、`quota`。 |
| 120 列中英文 | 各 1 / 0 | 英文 `Session open · Background jobs 1`，中文全称、作业数 1；`P16`、`P77` 和 `quota` 均保留。 |

覆盖结论：1.3 与 2.2 的画面问题由未改变产品输出的真实原帧验证；2.1 的 S4 故意改坏及恢复、§26 和实际执行的 §41，以及 2.4 的连续真实回放均引用第六轮；停止作业入口用本轮证据。3.1 的单变更严格及引用检查只引用第一轮，从未声称运行全库；隐私沿用第六轮候选 3291 文件 0 命中、当时本席报告 3292 文件 0 命中的原回执，本轮按限定仅做六帧与停止作业，未另运行隐私扫描。前置三条 `skill-load` 跳过、第六轮未跑的 124 段与真实模型重试仍未覆盖；没有重跑真实 Pi、选段、完整快照或全套。候选评估无未处置的本范围失败；这一轮只对候选负责，合并版核对另见下节。本席未改代码、正式说明、看板或运行中的 Pulse，未推送或合并。

## 合并版定点核对 · `d7d8b866` · 2026-12-08T10:08:17Z

**PASS（合并文件与既有证据同一性；不是又一次行为实测）。** 合并相对首父 `b67937525ce32cee16e79bed3fe9246426b0cc19` 恰改 19 个文件，逐项命中 `OWNERSHIP.md` 给 P527 的范围。18 个 Teamsmith/OpenSpec 路径的文件内容和 Git 模式逐项等于候选；唯一账本文件 `docs/team/reports/P527-dev.md` 也是候选原字节。候选到合并的其余差异仅有 `docs/team/` 下 9 个看板、任务与协作记录；P527、V217 任务书均与合并首父逐字节一致，采用主分支版本。没有丢失或带入其它产品改动。

- 实际执行席仍为 `verify`，工作树仍是 V217 分支，开始提交为 `8ad8b5da`。合并检出 `/var/tmp/p527-merged.FpoNOT`，完整 SHA `d7d8b866bcaf6c56693670b84b6b22abc98a957f`；独立候选 `/var/tmp/p527-review-6d264cd0.BXKT5t`，完整 SHA `92a5c247e3ac0916de437e809545f7eb9ebf88b6`。前后 `HEAD` 均未附分支、未移动，且无未提交、未跟踪或忽略文件；原件 `seat.txt`、`before.txt`、`after.txt`。
- 只执行一次 `TMPDIR=/var/tmp TEAM_GATES='bash /var/tmp/v217-merged.nnmtJk/compare.sh /var/tmp/v217-merged.nnmtJk' bash skills/teamsmith/scripts/team review P527 --dir /var/tmp/p527-merged.FpoNOT --branch d7d8b866bcaf6c56693670b84b6b22abc98a957f`。退出 **0**，`review.stderr` 为空；共用锁排队 1 秒、实际比对 1 秒。`docs/team/reviews/P527.md` 与 `P527-verify.log` 绑定合并 SHA，原生记录 PASS；仅脚本比较文件和验证证据。
- `/var/tmp/v217-merged.nnmtJk/merged-first-parent.txt` 保留全部 19 项及新增/修改类型，`affected-bytes.tsv` 列出逐文件候选/合并的 SHA-256 与模式，`candidate-to-merged.txt`、空的 `task-brief-diff.txt` 及 `task-briefs.sha256` 证明其余差异和任务书归属。核心文件两端相同：`skills/teamsmith/scripts/panel/panel.js` 为 `aa5e79d8f1a6c963ead463d3e71c3f13714e3f34d8c0792c9c28229ab8b1c362`；`skills/teamsmith/extension/team-bg.ts` 为 `d804ccf69cac3f81bf82309ac1e21db3921cd501653c02875511f5ae3fee938a`。
- 重新核验 `.pi/team/state/evidence/P527/{verify-round6,candidate,implementer-first,verify-round1}/` 的 51 项留存文件/归档 SHA，加上第六轮和候选的 36 项原件 SHA，均一致；候选归档六张画面的 SHA 也逐张等于第六轮留存原件。各 `*-checks.txt`、`shared-six-frames.sha256` 及 `prior-results.txt` 留证：第六轮真 Pi **1/0**，选段 **1008/1/3**（§28 子套件 **59/4** 原样），S4 故意改坏失败及恢复保留；候选旧断言 **2/4**、修订后 **6/0**、停止作业 **76/0**；实施首轮 **1011/1** 与独立首轮 **0/1** 的原失败不变。

可重放的仅是上述读取步骤：同席用 `review.sh` 调用 `compare.sh`，命令 `review.command`、退出值 `steps.tsv`、完整 stdout/stderr 和收据的 `used-originals.sha256` 都在同目录。本轮未重跑真 Pi、选段、快照、停止作业、隐私或规格检查，未启动私有项目，未查看或重启当前 Pulse，本席也未推送。当前进程加载情况及后续归档由 PM 按另行流程处理；本报告只接受这一个合并 SHA。
