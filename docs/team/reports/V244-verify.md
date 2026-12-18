# V244 · 0.5.1 一次性真实 PM 的关键答复保存

**通过。** 0.5.1 候选 `dee1e969` 的真实 PM 在空项目收到一条请求，唯一答复自动保存为 1 号。会话正文无控制行，按编号读回与会话正文逐字节相同。临时 PM 与服务器均已退出。

agent: verify · status: PASS · 2026-12-18 UTC

branch: `task/V244-release-051-live-pm` · PR/MR: -

## 单次实测结果

依据 `b7c3b8f5` 的 V244 任务书 03:07 UTC 补充。独立检出 C 的 `git rev-parse HEAD HEAD^{tree}` 与指定值一致，`git --no-optional-locks status --porcelain=v1 --branch --ignored` 仅 `## HEAD (no branch)`。`git diff --name-status efeb122f "$SHA"` 只有 8 个产品文件和 7 份团队记录。`git diff -U0 efeb122f "$SHA" -- . ':!docs/team/'` 逐处核对，另用 Python 将原文件只替换版本后与 C 比字节：四份 SKILL.md、package.json、common.sh 和 README 四处链接均相同。CHANGELOG.md 只新增 `## v0.5.1` 首节，无“尚未发布”。运行前核私有目录与原件输出：

```text
product=8 version_only=7 skill=4 install_links=4 changelog=one_new_section
private_root=0700 inputs=3 hashes_match=3 old_state=0
candidate_team=match
```

`team_bg_run` 仅执行下文命令一次，`team_bg_wait V244-live051` 返回 `exit=0 after 9.2s`。2026-12-18 UTC，Node v24.22.1、Pi 1.10.0、`deepseek/deepseek-flash`。默认和显式地址均指向独立服务器 PID 1301137，唯一目标 `v244-probe:pm` 的 `%0`；启动前参数、PID、启动刻度、工作目录及扩展登记一致。实际加载指纹与准备时计算结果相同。以下为 `live.log` 摘录，隐去私有地址：

```text
candidate=dee1e969080cb32ead5d0f06c66daaadffbe2311 tree=c242ce2fb6ad4b316503c030ef90a507e8efc6ba teamsmith=0.5.1 detached_clean=yes
baseline=index_bytes=0 reply_numbers=[] sources=0 user_messages=0 assistant_messages=0
process=pm_pid=1301870 start=34838835 proof=argv provider=deepseek model=deepseek-flash capture_fingerprint=fe4b443a282be8db506905afff4c63c18d85e7febf484ecaa43fbdb1d551bab4 opening_prompt=no
submit_at=2026-12-18T03:08:08.740+00:00
latest_source=2026-12-18T03:08:09.548+00:00 status=pending entry=9f12ff17 no=None reason=None
latest_source=2026-12-18T03:08:09.682+00:00 status=attempting entry=9f12ff17 no=None reason=None
latest_source=2026-12-18T03:08:09.950+00:00 status=saved entry=9f12ff17 no=1 reason=None
proof=users=1 assistants=1 latest_status=saved source_entry=9f12ff17 reply_no=1 index_bytes=0->4096 marker_in_persisted_body=no reply_show_same_no_and_bytes=yes body_bytes=18 body_sha256=5941886f687f4c30ae323502229bb5a84ffa1ed0ed15a3756b825eb1cc7a5ebf
cleanup=private_socket=<private> show_sessions_rc=1 server_running=False pane_process_running=False pm_pid_confirmed=True
test_requests_sent_by_verifier=1
verdict=PASS
```

退出后只读核原件：1 份会话，1 条用户消息、1 条答复，`stopReason=stop`、工具调用 0；唯一来源记录与取证副本逐字节一致。原件保留于 D，`sha256sum` 摘要如下，正文、会话和终端原始输出不入仓。

```text
e674db21f2bb182e6048bf1fb40be733b8346d2c5fd5973b828f9eb6e1650cb2  live.log
9a1dc123af16f939fee9e30c2fd0921f7bd594723c233cc19416f7361e58caa5  socket-explicit.txt 与 socket-default.txt
3d2419092a4e28425942eadc00912af7b2507e62f0df314e2656d1034b0e7fe9  runtime-ready.json
b57e07257d7bbae0508fbee75349d4bba334c0ddea270107b71928412164651d  pi-session.jsonl
23672f81c145256cc92d3e78b8907cefda1189c8818702a81845a0153c0b35fa  reply-capture-journal.json
5941886f687f4c30ae323502229bb5a84ffa1ed0ed15a3756b825eb1cc7a5ebf  reply-show.raw
```

## 首轮准备与静态证据（f9d0500d）

仅提交本报告。新建的私有目录记作 D，权限 0700，仅有下列三件材料。先按 V221 报告核对 D289 的 `live.py`（SHA-256 `26073e21e0b42fa84b1eba0d64c918487058327e323446b9b85b96bb8df57f79`）和同目录下的 `pi`（与 V221 D288 表的摘要一致），只取两份程序，不取旧项目、会话或回执。

```text
$ sha256sum -c -  # 输入为上述两份已登记的摘要与对应文件名
live.py: OK
pi: OK
$ cmp "$S/pi" "$D/pi" && /usr/bin/bash -n "$D/pi"
exit=0
$ /usr/bin/python3 -I - "$D/live.py"  # 只用 compile(p.read_bytes(),str(p),'exec') 检查语法，另按三文件计算指纹
syntax: pi, live.py OK
expected fingerprint fe4b443a282be8db506905afff4c63c18d85e7febf484ecaa43fbdb1d551bab4
$ sha256sum "$D/live.py" "$D/pi" "$D/prep.diff"
973f9b5d5b2404c2cc1af8dc432ebce399738aeefcf94a200679b57dc01e85fa  live.py
00da3012efc2575cf5fd649f7fe216538df2132719eecfdd1a95b6a14dc19f46  pi
598b6ed3c366a8226c9b525eb811e03dab9e0004c04a9981ee14681555a08889  prep.diff
```

`pi` 未改。`prep.diff` 记录相对 D289 的差异：去掉旧检出和版本常量，改由命令传入检出、提交与树；改为本次分支、会话及指定两行，明令不派工；核检出根、忽略文件、版本和 `team` 内容；发前再核同一服务器与唯一窗口分区；保存时核诊断、完整来源和空库第一条的编号与大小。未改产品。实际 Node 文件摘要 `e32e2d16081cf644f88392934288086e7662529d0d43277c34f7aad2207cfafb`，Pi 1.10.0 入口 `e79626f2dd6f94aa45d30f3fa63cd84319a6eefcd150b353cfaf274366926774`，均为读文件所得，未启动二者。

## 本次命令及核对方法（已运行一次）

```sh
umask 077
/usr/bin/python3 "$D/live.py" "$C" "$SHA" "$TREE" > "$D/live.log" 2>&1
```

1. 先复核材料摘要、无启动记录及 PM 指定的 C、SHA 和该提交的树 TREE。独立检出须干净、不在分支上，包与命令版本均为 0.5.1。`scripts/team` 须为候选原路径，摘要与 efeb122f 的 `a1710c6b8a2537157397081b87bfb61f2dff190914a04f8a31075503ba4e872e` 相同。上方为待核的扩展指纹，按 `extension/team-reply.ts:20–30` 和两个实际依赖计算，不以磁盘值代替运行记录。
2. `tests/live-capture-probe.sh:26,36–40` 启动与发送未共用显式地址，不能直接运行。沿用 D289：移除继承的 tmux 与项目身份，私有 `TMUX_TMPDIR`，仅在空项目用候选 `team init --no-skills`。显式地址就是默认地址，先对照地址、服务器 PID、唯一会话、窗口分区和工作目录。核 `up --print --fresh-pm` 无开场要求，再 `up --fresh-pm` 一次。用启动前参数和进程启动刻度对照实际 Node、PM 登记、私有会话文件、扩展路径与运行指纹。只用 `deepseek/deepseek-flash` 正常认证，不读凭据、不改设置、不代答权限。
3. 确认无历史对话、来源、编号和索引字节，重核唯一发送目标，只提交一次指定的两行输出要求。等本条来源保存完成，再按 `key-replies` 的控制行和来源条款核唯一落盘消息、最新 `saved` 记录及新编号、索引从 0 增至 4096 字节、`reply show` 同号正文逐字节相符。遇错误、重试提示或身份不符即停并保留原件，不重发或手工补录。只关闭本次私有服务器，按原 PID 与启动刻度核 PM、服务器退出及地址失效。

OpenSpec：`change: -`，仅对应已定稿 `retain-complete-key-replies/design.md` 末段的发布前实测；未重新验收变更。非缺陷修复，无改坏对照。任务书只准一次真实 PM，ledger-ban、完整套件及其他发布检查未运行；未占共享锁，未做发布操作。交 PM 核收本项，不代替发布结论。
