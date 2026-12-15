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
