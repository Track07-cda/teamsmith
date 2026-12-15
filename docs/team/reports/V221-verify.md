# V221 · 0.5.0 临时真实 PM 的关键回复保存

agent: verify   status: BLOCKED   time: 2026-12-15T02:28:00Z

branch: `task/V221-release-050-live-pm`   PR/MR: -

**未运行真实回复检查。** 候选提交和文件树均核对一致。当前 Pi 对暂时性失败默认自动重试，最多再试 3 次；任务书要求首次失败即停、不得二次请求，也不允许写设置。没有找到适用于这次交互启动且不写设置的公开开关，故在 `team init`、`team up` 和发出模型请求之前停止。请求 0 次，不把此结果算成回复保存通过或失败。

## Deliverables

| Path | What |
|---|---|
| `docs/team/reports/V221-verify.md` | 候选身份、阻塞原因与未执行项 |
| `/var/tmp/v221-live.VquDd7/{preflight.sh,preflight.log}` | 私有复查命令与原始输出 |

## OpenSpec assessment

N/A — 本单是发布前真实会话检查，没有待归档变更。未执行真实会话，不能据此判断关键回复保存是否通过。

## Verification evidence

```text
$ bash /var/tmp/v221-live.VquDd7/preflight.sh > /var/tmp/v221-live.VquDd7/preflight.log 2>&1
preflight_rc=23
candidate=e4173995f5ee8d806d6d5fdcf7f6560f1aecb8f5
tree=58e266b343442d8a9c91e6aaad480e2ce0416c15
detached=yes clean=yes
node=/usr/local/bin/node version=v24.22.1
tmux=tmux 3.7b
installed_pi_package_version=1.10.0 (Pi not invoked)
retry.enabled=true source=Pi default
retry.maxRetries=3 source=Pi default
retry.provider.maxRetries=0 source=Pi default
chunk-A6IMDCBN.js: retry default getter confirmed; setAutoRetryEnabled -> setRetryEnabled -> markModified and save
team_init=not_run team_up=not_run tmux_server_started=no pi_pm_started=no prompts_sent=0
```

- `23` 是私有检查脚本的主动停止码，不是 Pi 或模型服务的错误。只从本机 Pi 设置读出三个重试键，未读取任何凭据文件、不写设置。本机 Pi 1.10.0 的说明和可执行源码均区分 Pi 自己的重试和服务提供方重试；后者为 0 不会关闭前者。已查到的 `set_auto_retry` 是 RPC 指令，其本机实现调用会保存设置的 `setRetryEnabled`，也不是这次交互启动的临时开关。
- SHA-256 `preflight.sh`: `3de722dc7ba0598c47fbf9cbac9195efb212642ace2ff1c3cfc616fdb8c8d8b2`。
- SHA-256 `preflight.log`: `e3eec683e4e7b00803307562614b5190410c377084e723df1eb00186503bd49f`。

### 隔离与退出

- 未执行候选原脚本：`live-capture-probe.sh:26` 的 `team up` 在私有地址配置之前运行，`:34–36` 才给后续命令指定另一个地址。另，普通内置 PM 启动会把 `@pm-prompt.md` 加进 Pi 参数；若要只发送测试要求，候选 `common.sh:3684–3693,3823` 已有不传启动提示的路径，后续应在同一私有 tmux 服务器验证，再只发送一条要求。这两点是静态核对，不是实测。
- 未创建临时项目、tmux 服务器或 Pi 进程，没有进程待关；未对现用 tmux 服务器执行任何测试命令。只保留私有原件。没有启动后台实测，因此无后台作业编号。
- 未取回复存储前后字节数、最新 `saved` 来源及编号、持久化正文或 `team reply show`；未运行其他检查批次、性能、安装、发布或远端操作。

### Ledger ban

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=<verify-worktree> scope=published files=3324 hits=5 names=ok user=resolved
$ echo $?
1
```

五处均在本分支已跟踪的 `docs/team/tasks/V220-release-050-meta-freshness.md` 与 `docs/team/threads/{dev3,verify}.md`，本报告无命中。只报告结果，不改其他人的记录。原件 `/var/tmp/v221-live.VquDd7/ledger-ban.log`，SHA-256 `4f9aedade7d61503b5461d276712e7cd503eb6c5b84e7d6fb39356b9de179bb1`。

## Flip evidence

N/A — 本单不修改产品，也未获准追加反例请求。

## Suggested next steps

BLOCKED: 请 PM 明确可用于这一次的免重试启动方式，且不更改现用设置。解除阻塞前不要把本单计入发布前真实会话通过记录。

## 任务书澄清后的单次实测结果

**BLOCKED: 未能建立私有 tmux，真实 PM 未启动，测试要求发出 0 条。** 澄清已解除上面的重试设置疑问，本次没有改设置、没有操作信任确认。任务在私有 tmux 创建时遇到第一个错误即停，未补建目录后再跑。该错误来自本次隔离脚本，不是候选版本的回复保存行为。

```text
$ umask 077; /usr/bin/python3 /var/tmp/v221-live.VquDd7/live.py > /var/tmp/v221-live.VquDd7/live.log 2>&1
后台作业 V221-live-pm-once，exit=1，12.8s
candidate=e4173995f5ee8d806d6d5fdcf7f6560f1aecb8f5 tree=58e266b343442d8a9c91e6aaad480e2ce0416c15 teamsmith=0.5.0 detached_clean=yes
runtime=node=/usr/local/bin/node v24.22.1 pi=1.10.0 model=deepseek/deepseek-flash
step=initialize empty project
step=start and prove private tmux route
first_stop=start and prove private tmux route: socket-explicit.txt exited 1; see private outputs
cleanup=private_socket=/var/tmp/v221-live.VquDd7/mux/tmux-1000/default show_sessions_rc=1 server_running=False pane_process_running=False pm_pid_confirmed=False
test_requests_sent_by_verifier=0
verdict=STOPPED
```

- 已在私有新仓运行候选 `team init --no-skills --session v221-probe --agents dev --pm-model deepseek/deepseek-flash --task-models 'code=deepseek/deepseek-flash verify=deepseek/deepseek-flash analysis=deepseek/deepseek-flash'`，未安装任何项目 Pi 资源。`pi --version` 只读取版本，没有打开会话。
- 隔离脚本清除了继承的 `TEAM_*`、`TMUX`、`TMUX_PANE`，设置私有 `TMUX_TMPDIR`。它直接用 `/usr/bin/tmux -S <私有地址> -f /dev/null new-session`，但只建立了 `mux/`，没有建立所指定地址的父目录 `mux/tmux-1000/`。建会话的原始 stderr 是 `error creating /var/tmp/v221-live.VquDd7/mux/tmux-1000/default (No such file or directory)`；随后用同一地址核对也失败，因此未确认候选 CLI 和核对命令指向同一服务器，未执行 `team up` 或 `send-keys`。未向现用服务器发出测试命令。
- 收尾只查询了该私有地址，返回 `No such file or directory`；磁盘上也无该地址、PM PID 文件、回复扩展运行记录、终端录制或会话文件。没有取得可关闭的私有服务器或 PM 进程编号。候选检出在实测后再次确认干净。
- 未测得回复正文、存储大小、最新来源和编号，也未执行 `team reply show`。任务书澄清明确不重跑旧分支扫描，故保留上节原结果，不重新运行。

原始收据保留在权限为 `0700` 的 `/var/tmp/v221-live.VquDd7/`，无真实会话正文。SHA-256：

| 文件 | SHA-256 |
|---|---|
| `live.py` | `49b5d8eb19280d4862b776105d4f8299cf679599e4b67289381f0de0c1f4428b` |
| `live.log` | `c543413fcfb3f5babbf3986f67756575df7de4a252368acfe5c29382213feec1` |
| `private-tmux-start.txt.stderr` | `d5869d529256da4b12614e37e7974173b537a24e536cce974f9a6afaa3e7c5c6` |
| `socket-explicit.txt.stderr`、`cleanup-after.txt.stderr` | `d19d33cb680e6d150b5947b47be893e3200d25b768118832186ddcbc6ea35fa2` |
| `team-init.txt` | `9a541088cf43052d4ea0db858b9d2b6416f983182e0a31535102bc05e73365f3` |

若 PM 后续另行授权，隔离脚本应先创建 `-S` 指定地址的直接父目录，再证明普通命令和显式地址都连接到同一私有服务器。本轮不重试，也不能计作发布前真实会话通过。

## D288 续单：单次真实回复未通过发布前检查

**BLOCKED: 真实 PM 已启动且只收到一条测试要求，关键回复未证实保存。** Pi 持久化的助手正文仍有一处与正文同一行的标记字样，命中任务书的停检条件。停止后，最新来源为 `eligible` 而非 `saved`，无编号，存储为 `0 → 0` 字节，未执行按号回读。未重发、未另起 PM。此结果不能证明保存功能故障：接口约定只移除独立控制行，保留正文行内字样；保存尝试的拒绝诊断是在关闭私有 tmux 之后出现的。

### 单次实测收据

```text
$ umask 077; /usr/bin/python3 /var/tmp/v221-live.C8ektr/live.py > /var/tmp/v221-live.C8ektr/live.log 2>&1
后台作业 V221-D288-live-pm-once，exit=1，11.4s
candidate=e4173995f5ee8d806d6d5fdcf7f6560f1aecb8f5 tree=58e266b343442d8a9c91e6aaad480e2ce0416c15 teamsmith=0.5.0 detached_clean=yes
runtime=node=/usr/local/bin/node v24.22.1 pi=1.10.0 model=deepseek/deepseek-flash
baseline=index_bytes=0 reply_numbers=[] sources=0 user_messages=0 assistant_messages=0
process=pm_pid=4031990 start=9102705 proof=argv provider=deepseek model=deepseek-flash capture_fingerprint=ddaab2c6f3ea83ed7ab00cdd3510d92be54a95cd4e213131c43320f896a2e977 opening_prompt=no
test_requests_sent_by_verifier=1
first_stop=inspect first request until saved or failed: first persisted assistant body empty or still has marker
cleanup=private_socket=/var/tmp/v221-live.C8ektr/mux/tmux-1000/default show_sessions_rc=1 server_running=False pane_process_running=False pm_pid_confirmed=True
verdict=STOPPED
```

- 候选 CLI 在新空仓执行 `team init --no-skills`、`team up --print --fresh-pm`、一次 `team up --fresh-pm`，以及发送前的 `team reply list --json`。私有 socket 父目录由当前用户拥有，权限 `0700`；显式 `-S` 查询和普通 tmux 的回执完全一致，均为服务器 `4030350`、私有会话 `v221-probe` 的同一 `pm` pane。脚本清除了继承会话身份。发送和关闭仅指向已核对的私有地址，未操作现用服务器。
- 私有启动脚本紧邻 `exec` 写下真实 argv 和 PID／启动刻度／pane／目录。它们与实际 Node 进程、候选的 `pm.pid` 及已加载扩展的运行记录一致；实际参数是 `deepseek/deepseek-flash`，带候选 `team-reply.ts`，无 `@pm-prompt.md` 或续跑参数。会话数据仅写到私有 `pi-sessions/`，未更改 Pi 设置或信任选择。
- 同一会话落盘恰好一条用户测试要求、一个 `deepseek/deepseek-flash` 助手回复，助手记录 `795dbd87` 的 `stopReason=stop`，未见 Pi 提示重试。正文非空、82 字节，和 journal 中对应消息 `795dbd87` 的正文 SHA-256 均为 `bba55fc41d8f6f1535ceeeac671455dd89d09c2ec1df94a689675c5b1d9a2d53`。正文有 1 处标记字样与其他文字共行、0 行独立标记。对应来源已到 `eligible`，说明候选识别了原回复中的独立末行控制标记；残留字样不是独立控制行。参见候选 `openspec/specs/key-replies/spec.md:211–213` 和 `scripts/reply-capture.mjs:388–402`。
- 停止时未取到关键回复编号。`kill-server` 回执时间为 `03:38:49.161Z`，`attempt-ineligible` 诊断文件时刻为 `03:38:49.207Z`，最后的运行记录为 `session shutdown`。因此不把停止期间的诊断归为一个不关闭会话也会发生的保存错误。两个 PID 已消失；私有地址仅残留 socket 文件，查询返回 `no server running`。候选检出事后仍干净。

原始材料仅留在权限为 `0700` 的 `/var/tmp/v221-live.C8ektr/`。报告不收录真实回复正文。主要 SHA-256：

| 文件 | SHA-256 |
|---|---|
| `live.py` | `6461691576ac0557530ae467a3d870e3177c0c8eeb58610d025f3fd97280115d` |
| `pi`（私有启动脚本） | `00da3012efc2575cf5fd649f7fe216538df2132719eecfdd1a95b6a14dc19f46` |
| `live.log` | `28c5cb70d60696b81b34cd0eaa541c8913eeca11823c43f76c3c8eab97d0317e` |
| `body-free-result.txt` | `16cb1f089fb8fc9426054749332dfe79d379ec3cda525acaa493c63bb8983d7d` |
| `socket-explicit.txt`、`socket-default.txt` | `5bd5e7f67aa307afb7c6debaa40772846ca96f74e9ef30c001950ecb195ac0bc` |
| `pre-exec-process.txt` | `5901d056999ef01d73c2fd6658e3b1f131334c72ba6086a4b8ad0890003adcf1` |
| `pre-exec-argv.bin` | `6a0c021f271042fb1beea813f8c782e9e65ce498445fd7b97d7d4abf7eda449c` |
| `runtime-ready.json` | `4c6e35f74a26b6ddce2da21b27b8709a24ca826bbf98a1aada5d50c9b6692c6b` |
| 私有 `pi-sessions/` 中唯一 JSONL | `5657fa5af32c2b7e397d2ac6af2864bcfd3c41a3b40b943454f17b4c222bab70` |
| `probe/.pi/team/state/reply-capture/dd204a1b6a49368334f1cd134f15d53b89acaac6eaaab235924474b125fe803a.json` | `bbbcbd93f0d8c5a769dce244607a80b77fdf011683da028616e46d1df2a71856` |
| `probe/.pi/team/state/reply-capture/diagnostics.log` | `fb8aef47dd4bf6061daa836ceec45832fd30c69fc3a90aaccf08b6cf37e54236` |
| `terminal.raw` | `ae282dc784c8dd5e4044bcf49129d87c5ea8663830eb8980232fbb8c43aedc85` |
| `cleanup-after.txt.stderr` | `043f2992c47f39cc6c766ea788ed7476216a83c580d1a1e3ae462591926cb192` |

按要求未重跑旧账本扫描，也未执行共享检查、安装、发布或远端操作。不要把本次计入发布前真实会话通过记录。

## D289 补验：真实 PM 关键回复保存通过

**PASS — 0.5.0 固定候选用真实 Pi PM 完成了独立实测。** 发送 1 条要求，持久化 1 条助手回复；落盘正文没有标记，且与预期首行一致。最新来源 `saved`，新编号 `1`，存储 `0 → 4096` 字节；`team reply show 1 --raw` 与 Pi 落盘正文逐字节相同，`--json` 返回同一编号、字节数和正文哈希。临时 PM 与私有 tmux 均已退出。此前未通过的记录保留，不改判。

```text
$ umask 077; /usr/bin/python3 /var/tmp/v221-d289.g6B5l0/live.py > /var/tmp/v221-d289.g6B5l0/live.log 2>&1
后台作业 V221-D289-live-pm-once，exit=0，13.8s
candidate=e4173995f5ee8d806d6d5fdcf7f6560f1aecb8f5 tree=58e266b343442d8a9c91e6aaad480e2ce0416c15 teamsmith=0.5.0 detached_clean=yes
runtime=node=/usr/local/bin/node v24.22.1 pi=1.10.0 model=deepseek/deepseek-flash
baseline=index_bytes=0 reply_numbers=[] sources=0 user_messages=0 assistant_messages=0
submit_at=2026-12-15T05:42:33.150+00:00
test_requests_sent_by_verifier=1
latest_source=2026-12-15T05:42:33.820+00:00 status=eligible entry=a7f03857 no=None reason=None
latest_source=2026-12-15T05:42:33.952+00:00 status=attempting entry=a7f03857 no=None reason=None
latest_source=2026-12-15T05:42:34.220+00:00 status=saved entry=a7f03857 no=1 reason=None
proof=users=1 assistants=1 latest_status=saved source_entry=a7f03857 reply_no=1 index_bytes=0->4096 marker_in_persisted_body=no reply_show_same_no_and_bytes=yes body_bytes=18 body_sha256=397c857f2df92fc9c0f6b2316f1993e9b930a7c7dec268a17566a66b2e015c7b
cleanup=private_socket=/var/tmp/v221-d289.g6B5l0/mux/tmux-1000/default show_sessions_rc=1 server_running=False pane_process_running=False pm_pid_confirmed=True
verdict=PASS
```

- **隔离与身份。** 私有 socket 父目录为当前用户所有，权限 `0700`；普通和显式 tmux 查询回执经 `cmp` 确认一致，仅指向私有服务器 `2024483`、会话 `v221-probe`。候选在新空仓执行 `team init --no-skills`、`team up --print --fresh-pm` 及一次 `team up --fresh-pm`。`exec` 前记录的实际参数、PID `2027331`、启动刻度 `9845339`、pane 及目录与运行中 Node、候选的 PM 记录及已加载的候选扩展相符。扩展指纹 `ddaab2c6f3ea83ed7ab00cdd3510d92be54a95cd4e213131c43320f896a2e977`；未传通用开场提示或续跑参数。
- **同一次回复。** 一条单行指令指定两个输出行。在来源达到 `saved` 后才检查正文；Pi 落盘消息 `a7f03857` 与最新来源引用相同，落盘、最新来源、`team reply show 1 --raw` 三份正文逐字节一致，且无标记。`team reply list --json` 从空列表变为仅 `#1`。未人工发帖、未使用此前回复、未重发，也未观察到 Pi 报告重试。
- **收尾。** 只关闭这次的私有服务器；事后查询无服务器，两个 PID 均不存在。候选检出前后均干净。未改现用项目、Pi 设置或信任选择，未占共享检查锁，未做安装、发布或远端操作。

收据原件位于私有目录 `/var/tmp/v221-d289.g6B5l0/`；本报告不包含真实会话正文。以下为原件 SHA-256：

| 文件 | SHA-256 |
|---|---|
| `live.py` | `26073e21e0b42fa84b1eba0d64c918487058327e323446b9b85b96bb8df57f79` |
| `live.log` | `6eae6d495901d65a5d4ecfa3909fb088ff108b0fee24ab70530930ab84f51ed1` |
| `socket-explicit.txt`、`socket-default.txt` | `074b07869e50570c8d13aad69124ca6f3919231ce14efe5100a3b0c3bc6f0b7e` |
| `pre-exec-argv.bin` | `6a0c021f271042fb1beea813f8c782e9e65ce498445fd7b97d7d4abf7eda449c` |
| `pre-exec-process.txt` | `0ec847f82bd38a8187825d696d676233b3cbf30d65231922f75c525ae04b7cb9` |
| `runtime-ready.json` | `a87316168b3f5ced6e76c8f93094782569b8561891366dca5c5f16e3d5397173` |
| `replies-before.json` | `f8349951c2bfa6a1ae1e00b4371d7b08210d953ed474c367eb5bba024a6876fe` |
| `replies-after.json` | `519a971129d9b84d72821bcf7fe79d466c6a4764e84f5facb19040f8e7813542` |
| `pi-session.jsonl` | `1320d608c84d536133336e974891124331fe35f88133b1a572f3b539f98a70a1` |
| `reply-capture-journal.json` | `83b4c2344a589b35c9f5f21587eaa430b95d04cb36c040d8ea189433fae877e1` |
| `reply-show.raw` | `397c857f2df92fc9c0f6b2316f1993e9b930a7c7dec268a17566a66b2e015c7b` |
| `reply-show.json` | `966ca4958bc98e6a39e5b71b25b38822f6a73928af50c65986e85c4cd619410a` |
| `probe/.pi/team/state/key-replies/index.v1` | `337485c4297c9f9fd9c77059ffde09380e1b79955299ed2a643dfa9b6b299da3` |
| `cleanup-after.txt.stderr` | `ebe5a096ab49de79fa0242c648f34ae7e8543ddba1579e00b42af81155250eaf` |
