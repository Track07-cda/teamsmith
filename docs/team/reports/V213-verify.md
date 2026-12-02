# V213 · 两种 flock 故障仍能分别发现

agent: verify   status: PASS（候选实跑证据与合并版字节核对）   time: 2026-12-02T02:04:32Z
branch: `task/V213-reuse-diagnostic-test-directory-verify`   PR/MR: -

## 结论

候选 `0c828c9780aad76aa378f0c4f59e6ab64f86fc9d` 的一次实际执行只复制了一次目录。原片段 11 项均通过；缺失和不可执行两种状态用同一个副本、在同一个私有项目中先后运行。两次 `doctor` 都退出 `1`，但分别提示安装 `util-linux` 和给实际文件执行 `chmod +x`。原始目录和它指向的真实 `flock` 前后不变。

**合并版 `c85cee7e8729ce0d7d7cbd79d70370b4c9e473d3` 的整套技能文件与实测候选一致，`smoke.sh` 逐字节相同，合并版核对退出 `0`。**

**02:01 候选只读补核 PASS，退出 `0`；01:55 首轮 FAIL 原样留存，退出 `1`。** 首轮原片段结束后，本席的取证代码把输出末尾的 `✗ doctor: 1 项失败` 汇总也计为一条详情，误数成两条。两种诊断已在报错前完成，退出值及日志都已落盘。第二轮只读原件，确认两份日志各只有一条失败详情和一条汇总；没有重新执行候选。

## Deliverables

| Path | What |
|---|---|
| `docs/team/reviews/P521.md`、`docs/team/reviews/P521-verify.log` | `verify` 的合并版原生核对 PASS；前两轮候选记录独立留存。首轮 FAIL、11 条原断言和实跑材料在私有 `.pi/team/state/evidence/P521/round1/` 保留。 |
| `/var/tmp/v213.zcfXxd/{run.sh,source.log,nojs-prepare.sh,flock-scenes.sh,calls.tsv}` | 原始 runner、完整脚本摘要、按标记取出的两段原字节和专用 FD 记录。 |
| `/var/tmp/v213.zcfXxd/tmp/p10-{paths,paths-noflock,doctor-noflock,doctor-badflock}.log` | 一次正常对照，两种故障的实际输出；未把记录混入候选断言消费的输出。 |
| `/var/tmp/v213.zcfXxd/{nojs.before.tsv,nojs.after.tsv,inspect-saved.py,inspect-saved.log}` | 原始目录前后记录和只读复读命令及其输出。 |

## OpenSpec assessment

`change: -`，按 `verification#A gate that cannot judge says so` 核对现有断言、依赖条件与结果呈现，不涉及规范修改或归档。

| Dimension | Evidence |
|---|---|
| Completeness | 相对 `463588793bb3456bf35a32e106b517d94cd835c4`，仅 `skills/teamsmith/tests/smoke.sh` 的 26-k 两个相邻场景及作者报告有变化；原 `P10_NOJS` 准备、后续使用点和缺依赖跳过未改。 |
| Correctness | 11 项候选断言全到达，无跳过。实际状态、同一目录、退出值、不同原因与修复提示由 `calls.tsv` 和四份独立输出共同证明。 |
| Coherence | `source.log` 绑定固定检出脚本；调用记录含 CLI 和实际解析的 skill 路径。只复用原有私有副本，不改产品入口、正式测试断言和系统文件。 |

- CRITICAL 0（本轮已执行的候选范围）。
- WARNING 0（首轮本席 runner 的汇总误计经只读补核澄清，原始 FAIL 仍保存；非候选缺陷）。
- SUGGESTION 0。候选定点行为和合并版字节一致均已确认；不声明对合并版重新执行行为或整套检查。

## Verification evidence — 首轮实际执行（历史）

```bash
e=/var/tmp/v213.zcfXxd
TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock \
  TEAM_GATES="bash $e/run.sh" bash skills/teamsmith/scripts/team review P521 \
  --dir /var/tmp/p521-review-0c828c97.TtIx96 --branch 0c828c9780aad76aa378f0c4f59e6ab64f86fc9d
```

后台实际退出 `1`，原生记录 `FAIL`。日志包含 `nojs-prepare: lines 14295-14303`、`flock-scenes: lines 14365-14403` 和全部 11 个 `PASS`；尾段为 `FAIL stage=independent-evidence line=155 rc=1`、`original directory and flock target unchanged`。首轮失败行列出的是同一问题的详情与汇总，不是两个不同失败。

运行使用原片段所需的一次性 Git 项目、本地 `env -i`、私有 HOME/Git/短终端目录及临时目录；实际工具是 Bash 5.3.9、Node 24.22.1、util-linux flock 2.42.2、OpenSpec 1.16.0。`$FAKE/openspec` 仅把参数转交给真实 OpenSpec CLI，确保原片段去掉 PATH 中的 `node` 后仍可查版本。未启动终端或 PM；私有终端目录无 socket。`smoke.sh` SHA-256：`1212278ef3488a9536538fbd21e733e0497d7d8c8f443d9de0bd581c37e693c1`。候选检出执行前后均干净；两版差异 `git diff --check` 退出 `0`。

以下命令实际退出 `0`，只读取首轮证据，不调用 `team` 或 `flock`：

```text
$ /usr/bin/python3 -I /var/tmp/v213.zcfXxd/inspect-saved.py
trace: copy=1 rc=0, paths=2 (healthy=0 missing=0), doctor=2 (missing=1 nonexec=1)
p10-paths.log: flock_runner='/usr/bin/flock'
p10-paths-noflock.log: flock_runner=''
p10-doctor-noflock.log: 状态锁 flock          ✗ PATH 里没有可执行 flock：安装 util-linux…
p10-doctor-noflock.log: ✗ doctor: 1 项失败 / 10 项警告
p10-doctor-badflock.log: 状态锁 flock          ✗ /var/tmp/v213.zcfXxd/tmp/p10-noflock-bin/flock 存在但不可执行…chmod +x /var/tmp/v213.zcfXxd/tmp/p10-noflock-bin/flock…
p10-doctor-badflock.log: ✗ doctor: 1 项失败 / 10 项警告
original dir snapshot: 1040 rows byte-identical (including real flock); private flock regular 0644; private tmux sockets=0
```

`calls.tsv` 记录两个缺失调用之前 `flock` 连目录项都没有、随后在相同绝对路径出现非链接 `0644` 普通文件。原目录快照的 1040 行包含全部目录项、链接原指向 `/usr/bin/flock` 和真实目标的模式、inode 与 SHA-256；`cmp` 实测退出 `0`。

账本隐私检查在本人分支报告已暂存时执行：

```text
$ TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=…/.worktrees/verify scope=published files=3258 hits=0 names=ok user=resolved
ledger_rc=0
```

## Flip evidence / decisions and deviations

并非产品缺陷修复；没有对旧版重跑。两种真实故障本身为本次保留的对照。按任务范围未跑其它无 JS 场景、整段 26、整套检查、单独规范校验或计时；不从运行记录推算速度。本轮唯一偏差是执行结束后的取证误计，已保存其失败原件并只读复核，未自动重试。

## 02:01 · 第二轮原生只读补核

```bash
e=/var/tmp/v213.zcfXxd
root=$(git rev-parse --path-format=absolute --git-common-dir)/..
printf -v gate 'bash %q %q %q' "$e/review-saved.sh" "$root/.pi/team/state/evidence/P521/round1" "$PWD"
TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock \
  TEAM_GATES="$gate" bash skills/teamsmith/scripts/team review P521 \
  --dir /var/tmp/p521-review-0c828c97.TtIx96 --branch 0c828c9780aad76aa378f0c4f59e6ab64f86fc9d
```

原生记录实际执行者 `verify`，候选完整 SHA 不变，退出 `0`。报告首轮提交 `5bee99a7a714359557eb805f2256448b3fe7ff4d` 提到的命令、完整 SHA、实际入口和源码哈希均与原件相符；归档 16 文件逐份哈希通过，8 个本地输入（含只读核对脚本）与归档逐字节相同。随后只读四份日志、调用输入/退出记录和原目录快照；两次 `doctor` 均退出 `1`，各有不同错误详情和各自独立的汇总。不是再次诊断：未执行原片段、`paths`、`doctor`、其它测试或安装，未改归档。

```text
round1: 16 original files hash OK; 11 candidate assertions completed; 8 checker inputs match archive
trace: copy=1 rc=0, paths=2 (healthy=0 missing=0), doctor=2 (missing=1 nonexec=1)
original dir snapshot: 1040 rows byte-identical (including real flock); private flock regular 0644; private tmux sockets=0
read-only evidence PASS; no diagnosis, candidate fragment, installation, or suite was executed
```

本轮原样证据：`/var/tmp/v213.zcfXxd/{P521-round2.md,P521-round2-verify.log,review-saved-command.log,review-saved-command.rc,review-saved.sh}`。

## 02:04 · 合并版只比对固定脚本

```bash
e=/var/tmp/v213.zcfXxd
TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock \
  TEAM_GATES="bash $e/review-merged.sh" bash skills/teamsmith/scripts/team review P521 \
  --dir /var/tmp/p521-merged-c85cee7e.Zj2mlV --branch c85cee7e8729ce0d7d7cbd79d70370b4c9e473d3
```

实际退出 `0`，原生记录为 PASS，执行者 `verify`。固定候选 `0c828c9780aad76aa378f0c4f59e6ab64f86fc9d` 与合并版 `c85cee7e8729ce0d7d7cbd79d70370b4c9e473d3` 均为干净检出；`skills/teamsmith` 的 Git 树对象相同。

```text
skills/teamsmith tree candidate=5f79676eadc2ccac1f5868480064e3d39f1fadc9 merged=5f79676eadc2ccac1f5868480064e3d39f1fadc9 (identical)
cmp skills/teamsmith/tests/smoke.sh rc=0
bash -n skills/teamsmith/tests/smoke.sh rc=0 (syntax only)
merged comparison only; no product command, fragment, diagnosis, or test executed
```

两份脚本的 SHA-256 都是 `1212278ef3488a9536538fbd21e733e0497d7d8c8f443d9de0bd581c37e693c1`，与候选实际执行时一致。本轮未执行诊断、原测试片段、其它入口或测试，也未复读旧诊断材料。本轮原样证据：`/var/tmp/v213.zcfXxd/{review-merged.sh,review-merged-command.log,review-merged-command.rc,P521-merged.md,P521-merged-verify.log}`。

## Suggested next steps

交 PM 接收合并版核对并结案；无需再次执行诊断。
