# V217 · Pulse 会话忙闲与后台作业独立验收

**当前结论：第三轮仍未通过。** 本轮实测 Pulse 显示 `Busy · Background jobs 1`，取消后显示 `Idle · Background jobs 1`。重载后，现有通知确实启动了一个新请求；测试在请求尚未结束时要求读到 `Idle`，因此中止。后续切换会话、退出后画面与选段仍未验证。三轮各自的结果保留在下方。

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
