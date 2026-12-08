# P527 · Pulse 代理忙闲与后台作业

**PARTIAL — BLOCKED：第六轮独立真实 Pi 回放完整通过；正式验收还差快照和停止作业两项。** 快照测试把上方最近交付记录误认成代理行，已修选行；在原六张实测画面上保留所有断言、六张均满足，尚未独立运行修正后的快照检查。停止作业检查上一轮未到达。PM 已在独立检出修正任务书隐私问题并验证通过；本席原始检查和任务书保持原样。没有修改正在运行的 Pulse、PM、项目配置或远端。

## 实现与边界

- `extension/team-bg.ts` 从真实开始事件发布「处理中」，不把准备事件当作开始；用结算及会话生命周期更新或撤回。`__panel-data --block agents` 只有在项目、登记工作树、窗口内活进程与已实际传入的会话编号吻合时采用 `work_status`。§13c 的扩展用例与 §41 的缺失、损坏、错项目、错 pane/PID/SID、未交付等反例通过；真实 Pi 的同类转换尚未执行。
- `background_jobs` 按发起工作树归属，不按实际执行目录或代理忙闲推断。§41 用同一作业确认：缺少工作树状态目录时不创建目录；同来源的副本只算一次；来源对不上的副本使该作业不计；代理退出后仍活的作业照计，运行结束但未收割的不计。读取前后的条目、文件类型、正文和修改时间相同。§26-h 的 `--json --no-activity` 同时读到 `work_status` 与 `background_jobs` 且活动列表为空。
- Pulse 在同一行分别显示会话状态与作业数量，无法证明忙闲的活会话只报已打开；任务、退出原因、会话用量仍由原列展示。这个界面结论是实现范围，不是首轮宽度检查通过的声明；没有更改刷新间隔。`ed56baa0` 仅改新增快照采样：`--print` 固定中文且不画边框，无法验证英文或实际卡片宽度；改走支持语言和边框的 `--snapshot` 并去掉颜色码。原宽度、状态、独立计数、任务及退出原因断言没有改。原选段只保留快照子检查总数和尾部，不能逐条归因五个失败。
- `41bb1300` 在原 `remind-tool-real.sh` 中接入 `--select=work-status`；默认选择仍为 `pm,large,identity,doctor`，新用例只显式选择时进入。本席只做语法和源码检查，后续独立实测分别列在下方。不声称真实重试或任何刷新时限。

## 已执行的检查

工具：Bun `1.3.14`、Node `v24.22.1`、Pi `1.8.0`、OpenSpec `1.16.0`。完整日志及退出值在 `/var/tmp/P527-dev.Edg1za/`。

| 命令 | 结果与原件 |
|---|---|
| `TMPDIR=/var/tmp bash skills/teamsmith/scripts/panel/build.sh` | 0；`build.log`：994871 bytes，SHA256 `aa5e79d8f1a6c963ead463d3e71c3f13714e3f34d8c0792c9c28229ab8b1c362`。§26-a 沙盒独立重建同一 bundle、逐字节相同。 |
| `(cd skills/teamsmith/scripts/panel && bunx --no-install tsc --noEmit)`；`node --check skills/teamsmith/scripts/panel/panel.js` | 均 0；`typecheck.log`、`bundle-syntax.log`、`build-rc.txt`。构建作业最后用于显示日志的 `tail` 选项有报错，不影响已落盘的三个退出码。 |
| `env -u TMUX -u TMUX_PANE TMPDIR=/var/tmp TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --select 13c,26,28,41 </dev/null` | **1**，在 `6df0f2da0e5c564c3633ee80ac0d59ff4de18e4f`；`selected.log`、`selected.sha`、`selected-rc.txt`。原前置共执行 17 段、通过 1011 项、失败 1 项、无跳过。13c 74/0、26 156/0、28 175/1、41 121/0，§41 实际执行。唯一失败 `28-c 快照：快照套件失败`，子套件 58 通过/5 失败。未执行的 124 段逐键列在同一原件结尾，含 §52、§58，不是全套检查。 |
| `env -u TMUX -u TMUX_PANE TMPDIR=/var/tmp bash skills/teamsmith/tests/team-bg-stop.sh </dev/null` | 单次、共用现有机器锁；0，76 通过/0 失败；`bg-stop.log`、`bg-stop-rc.txt`，被测版本同选段。日志末尾另有后台命令转发输出所用描述符未打开的提示，发生在脚本结果及退出码写入之后。 |
| `bash -n skills/teamsmith/tests/panel-snapshots.sh`；`git diff --check efd70d6b` | 均 0；修正快照入口后只检查语法、差异，无快照或选段重跑。 |
| `OPENSPEC_TELEMETRY=0 "$HOME/.bun/bin/bun" "$HOME/.bun/bin/openspec" validate pulse-agent-work-status --type change --strict --no-interactive` | 0，`openspec.log`：`Change 'pulse-agent-work-status' is valid`。只校验单变更。 |
| `TMPDIR=/var/tmp bash skills/teamsmith/tests/spec-refs.sh --check` | 0，`spec-refs.log`：117 引用、48 个不同引用，未声明 0、已停用 0。 |
| `TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"` | **1**，`ledger-ban.log`：`scope=published files=3291 hits=1 names=ok user=resolved`。唯一命中是派单基线 `efd70d6b` 内 `docs/team/tasks/P527-pulse-agent-work-status-apply.md:24`；日志已掩去名称。任务书由 PM 修改；本分支未改任务书、隐私名单或扫描。 |

§13c / §41 的反例是在完整实现上运行的正常测试，不等同于故意改坏代码并看用例报错。没有在私有副本重跑变异版本：任务仅授权各一次选段和停止作业夹具，PM 在首轮失败后也明确不重跑；`tasks.md` 的 2.1 与 2.2 保持未勾。1.3 的构建已完成，实际界面核对仍缺，因此也未勾。2.3 只指脚本已实现，不包括独立运行 2.4。

## V217 首轮后的启动参数修订

独立报告 `docs/team/reports/V217-verify.md` 和 `.pi/team/state/evidence/P527/verify-round1/real-pi.stderr` 证明：原回放已观察同一 PID 和 pane、Pi 实际会话编号及 `idle`，但 Pi 启动后 `/proc/<pid>/cmdline` 只剩 `pi` 和空字段，因此未看到 Pulse 第一帧，未开始请求。不能把这次停止判成产品显示缺陷，也不能把初始空闲当作完整通过。

`5e955166` 只改 `skills/teamsmith/tests/remind-tool-real.mjs` 的启动段：同一个私有 Bash 先记 PID 和 `/proc/$$/stat` 启动刻度，再把已展开的实参以 NUL 分隔写入 `original-argv.bin` / `replacement-argv.bin`，马上用同一 `"$@"` 执行 `exec`。不另拼预期参数，不读取进程环境。仍把实参中的会话编号与 Pi `session_start` 实际编号互证，并比较执行前后的 PID、启动刻度和当前 pane；原进程必须有一个 `-e team-bg.ts`，替代进程必须没有。启动模板、测试后续阶段和产品均未改。

`node --check skills/teamsmith/tests/remind-tool-real.mjs`、由原启动材料生成两份脚本后仅执行 `bash -n`、`git diff --check` 均退出 0，见 `/var/tmp/P527-dev.Edg1za/exec-receipt-syntax.log`。没有执行生成的脚本，没有重跑快照、选段或真实 Pi。独立席位需把新回执与实际事件及画面配对，首轮失败原件不覆盖。

## V217 二轮后的画面等待修订

`docs/team/reports/V217-verify.md` 第二轮及 `.pi/team/state/evidence/P527/verify-round2/V217-r2-raw.tar.gz`：`a7340c48` 观察到 `Session open → Idle → Busy`，真实工具调用结束后，后台作业仍在运行，独立数据读到 `busy` 和作业数 1。出错时 `busy-before-tool.frame` 与 `busy-with-job.frame` 逐字节相同；旧读取已返回无作业数，新读取已开始但未返回。原测试先按整张图里的 `Busy` 放行，再立即断言作业数，因而在旧画面上失败；本轮未到达取消、重载或 A/B/F。

`3c16d399` 只改 `panelRow`：仍用原终端等待、时限和稳定画面检查，且保存整帧；等待条件要求左侧代理表中 `dev` 行本身同时符合状态、作业数和 `wrk` 脏标记，排除标题、别的代理行及同一终端行右侧卡片。全部 10 个调用点和原断言保留：初始三步等待无作业的干净行，其余按传入状态等作业数 1；A 还要 `wrk *`，B 要干净 `wrk`。A/B/F 的读数、操作顺序、返回和采用条件均未改。差异外的测试源码逐字节相同。

`node --check skills/teamsmith/tests/remind-tool-real.mjs`、生成的等待脚本 `bash -n`、`git diff --check` 均 0。只读比对原二轮材料：新条件接受三张初始画面，拒绝让同一张只有 `Busy` 的旧画面满足「Busy 且后台 1」，也拒绝把它判为有脏标记或已退出。原件中没有显示后台 1 的成功帧，本次不声明正例已实测。记录 `/var/tmp/P527-dev.Edg1za/panelrow-readonly.log`；未重跑真实 Pi、快照或选段。

## V217 三轮后的重载答复修订

`docs/team/reports/V217-verify.md` 第三轮及 `.pi/team/state/evidence/P527/verify-round3/V217-r3-raw.tar.gz`：`1edc6776` 实测作业运行中显示 Busy，Escape 后显示 Idle，两张对应画面都显示 `Background jobs 1`。重载后同 PID、同 SID 已绑定新实例，通知产生新请求及 `busy`，读数仍是作业 1；此时假模型把正在发生的第三条请求当作尚未发生的退出请求，不答复，测试立即要求 `idle`。档案里的非取消结算出现在失败清理中，不算重载后通过。

`0fadae84` 只改私有回放的答复安排：按请求最后一条消息匹配初始输入、同一工具调用的结果、重载通知或退出输入，不按请求序号给答复。原件 R2 最后一条是 `p442-call-0` 的工具结果，R3 最后一条是 `[teamsmith] skill 已重载` 的用户消息；两条历史里都有 `P527_INITIAL_WORK`，因此不能按全文搜索。原通知只在 `session_start(reason=reload)` 触发，`/new`、`/resume` 的按键和会话核对未改；恢复历史也不会把旧通知当成本次退出输入。真正输入 `P527_EXIT_WHILE_BUSY` 才扣住退出答复。重载继续使用原时限，在同 PID、同 SID 的新实例收到通知请求并记录开始、正常结算后，才检查空闲及作业数。没有禁用通知或改产品。

`node --check skills/teamsmith/tests/remind-tool-real.mjs` 和 `git diff --check` 均 0；只读核对原件的请求角色、末条输入、PID/SID/实例相符的事件，确认 A/B/F、替代进程、作业释放段逐字节不变。记录 `/var/tmp/P527-dev.Edg1za/reload-request-static.log`；未重跑真实 Pi、选段或其它行为。第三轮未到达 `/new`、`/resume` 或退出，因此没有这三步的实跑回执。

## V217 四轮后的代理区不可用取证修订

`docs/team/reports/V217-verify.md` 第四轮及 `.pi/team/state/evidence/P527/verify-round4/V217-r4-raw.tar.gz`：`bd0fbc27` 上重载、切新会话及恢复都有实际画面；旧回应 A 被采用时为 `Busy`、作业 1、`wrk *`，实际退出后的新回应 B 被采用时为 `exited`、作业 1、干净 `wrk`。F 的真实读取退出 0，转发器按计划返回 23；其后两次正常读取返回 0。F 留存画面的 `dev` 行仍是退出状态，其他块虽有 `—`，并不能证明代理卡曾采用失败结果；也不能据此认定产品不处理失败。`data.ts` 的非零退出既有路径把该区标为不可用，`layout.ts` 在代理卡内画单独的 `—`。

`9cc2d8c3` 只修同一真实回放的 F：先确认该请求返回 23，用原画面等待从左侧 `agent` 卡标题定位，要求卡内只显示 `—`，不接受其他卡的同形字符。测试转发器把 F 之后的代理区回应暂留到该帧取证完毕，沿用原等待时限，不改产品轮询；判据同时查请求顺序，拒绝以随后已经返回或超时的请求冒充 F。保存完整帧及请求编号和返回时间，成功或清理时都释放普通回应。A/B、替代进程及作业收尾步骤没改。

`node --check skills/teamsmith/tests/remind-tool-real.mjs`、转发器 Node 与等待 Bash 的语法检查、`git diff --check` 均 0。只读比对拒绝将原 `B-adopted.frame`、`F-degraded.frame`、`panel-final.frame` 中的其他卡 `—` 判为代理不可用，并核实先后顺序为 F 23、两次普通返回 0。记录 `/var/tmp/P527-dev.Edg1za/F-adoption-static.log`。没有重新开终端、运行真 Pi 或选段；仍没有 F 单独被实际画出的证据，不能补勾。已通过的重载及 A/B 原件保留，后续按独立验收单续验 F、替代进程和未跑的检查。

## V217 五轮后的原进程和终端退出核对

`docs/team/reports/V217-verify.md` 第五轮及 `.pi/team/state/evidence/P527/verify-round5/`：`0a8b1aef` 实测 A 读取仍为忙、分支有星号、作业 1，画面却仍无星号，符合回应未放行时的预期。进程检查先发现原 PID 已不活，紧接着的一次终端查询仍返回 `%0 951412 0 951286`：窗口和 PID 正确，退出标志仍为 0。没有 `worker-exited` 事件或 A 采用画面；失败后清理使 A 返回 0，不是采用的证据。第四轮实际确认退出的原件则为 `%0 1722496 1 1722286`，对应其原窗口与 PID。

`258d5a6b` 只改发出终止信号后、放行 A 之前的同一片段：沿用有界等待和 A 从开始读取算起的 15 秒，不加固定等待；原 PID/启动刻度已不活且同一窗口、同一 PID 报退出 1，才保存进程读数和窗口原字段，再核旧记录字节并放行。到限不能走成功路径，原失败清理不变。语法与差异检查均 0，片段外源码逐字节相同；只读原件及输出见 `/var/tmp/P527-dev.Edg1za/worker-exit-static.log`。未改产品、F、时限或其它阶段，未重跑任何行为。

## V217 六轮已通过真实回放；仅修快照选行

`docs/team/reports/V217-verify.md` 第六轮及 `.pi/team/state/evidence/P527/verify-round6/`：`8bdb8255` 的真实 Pi `work-status` 为 1/0。确认进程与窗口均退出后放行，看到旧忙画面被采用、成功新读取清掉忙态、失败读取让代理卡只显示 `—`；同一会话编号的替代进程拒用旧快照且仍显示同一后台作业，随后实际释放该作业。选段 1008/1/3，§13c、§26、§41 已通过，§13c 在私有副本故意改坏后确实报错并还原；§28-c 子检查 59/4，独立停止作业检查未执行。三个跳过均来自前置技能加载检查找不到文件，不是 §41 跳过。

`f6ec6944` 只改 `panel-snapshots.sh` 新增矩阵的 `row(name)`：从 zh/en 代理卡标题进入，到卡片底边停止，按数据行起点及完整名称匹配，只返回该卡内容。其余脚本逐字节不变。对 `verify-round6/widths/` 六张原始留存帧只读执行选行及原断言，59 列中英文旧新都通过，100/120 列旧选择四次都命中 `V13 · verify · 09:00:00` 并失败，新选择四次都通过：`verify` 的 `P77` 和 `quota` 保留，`ws-open` 的独立作业 1 和 `P16` 保留，英文 100 为 `Jobs 1`、120 为 `Background jobs 1`。未更改 59 列的 `41k/272k`、宽度或其它断言。

`bash -n skills/teamsmith/tests/panel-snapshots.sh`、`git diff --check` 均 0；原件比对记录 `/var/tmp/P527-dev.Edg1za/width-row-readonly.log`。没有重新渲染 Pulse、跑选段、真实 Pi 或停止作业；六帧离线结果不替代修订后独立快照和停止作业的回执。

## 交接

本地分支 `task/P527-pulse-agent-work-status-apply`，候选代码到 `f6ec6944`：`b1c9eeb7` 读数、`3640b143` 共用作业记录读法、`84a152c7` 定向用例、`41bb1300` 私有实跑脚本、`6df0f2da` 面板与 bundle、`ed56baa0` 快照入口修正、`5e955166` 实参取证修正、`3c16d399` 同行画面等待修正、`0fadae84` 重载答复安排修正、`9cc2d8c3` 失败结果取证修正、`258d5a6b` 原进程与终端退出核对修正、`f6ec6944` 快照选行修正。按主检出任务书末节，后续独立席位固定新候选，只续验修订后的快照及尚未执行的停止作业；保留第六轮真实 Pi、§13c、§26、§41 及其他已通过项，不重跑。整体验收尚未通过，不先合并或重启。
