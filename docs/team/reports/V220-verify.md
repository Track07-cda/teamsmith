# V220 · 0.5.0 候选测试自检

agent: verify · status: BLOCKED（人为中止，已观察到 5 项失败） · time: 2026-12-14 UTC
branch: `task/V220-release-050-meta-freshness` · PR/MR: -

**本轮自检未通过，且没有跑完。** 按用户要求在 §61b 尚未结束时停止；此前已结束的 9 段为 **211 通过、5 失败、3 跳过**，其中 §36 失败 4 项、§40 失败 1 项。没有新的原生 GREEN 或 RED 记录，上一条 GREEN 仍是 11 月 23 日，不能用于本次发布。V219 在同一候选的产品检查结论不变。

## Deliverables

| 位置 | 原件或交付 |
|---|---|
| `docs/team/reports/V220-verify.md` | 记录单次执行、中止、已观察到的失败及未完成范围。 |
| `.pi/team/state/meta-suite/2026-12-14T08-33-23Z.log` | 原生日志，324 行，SHA-256 `4cbe44aae57a43690963936fc24dcf9934f4267a6c3c3964704440572c2f4c16`。 |
| `.pi/team/state/bg/v220-meta-050.log` | 后台原件，SHA-256 `faa2318992cb3d256f58ab848ae3408c2e8b0f61971c8250272787dae90c37ec`；`bg.log` 记录启动、结束通知和收取。 |
| `/var/tmp/teamsmith-smoke-pm_skills-deb708fe.UpYwUl/` | 原生保留的测试现场。`p148-shape-probe.log` SHA-256 `f14751df58aad91e22b9e9cb6c1e316570a17dc1221f353ddc689044a3bc6fb2`，`tmp-lint.log` SHA-256 `34bcfdef75d965adc6749f19d9f2831693611191827111151f89158b90e11693`，`routes-flips.log` SHA-256 `0f9b4f119e7b61620f9b02268340fc80849153dd88e0615f383fbbb2d6a06667`。 |
| `/var/tmp/v220-meta.PGnm5m/routing/teamsmith-task-model-routing-pm_skills-deb708fe.ta4EoO/` | §61b 未完成的 `flip-baseline.log`，SHA-256 `352667294bd5c6ecaf363eb9ff0e49ae14f49efaee3a38533cf09841011fffca`。 |

## Verification evidence

启动前，独立检出 `/var/tmp/rel050-rc2-meta.lj4dY1` 为干净的 detached `0ff894545827606dc843080500f3737ae8f7139b`，文件树 `f6fdf2206fc42bd269a3f698606fa2b6daf9af4d`，与 `docs/team/reviews/V219.md` 登记的候选一致。`/var/tmp` 可写、`df -hP` 显示当时可用 18 GiB。前一条 GREEN 为 `2026-11-23T11:25:36Z`（距本次约 20 天 21 小时），原日志校验与 V186 最终记录相符。启动时无继承的 `TEAM_META*`、`TEAM_SMOKE*` 或 `TEAM_ROUTING*` 环境设置；使用候选的原生清单、判据 `c715864b` 和机器锁。

```bash
set -euo pipefail
cd /var/tmp/rel050-rc2-meta.lj4dY1
e=$(mktemp -d -p /var/tmp v220-meta.XXXXXX)
printf 'private=%s\n' "$e"
TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 TEAM_ROUTING_EVIDENCE="$e/routing" bash skills/teamsmith/tests/meta-suite.sh --keep --snapshot=0ff894545827606dc843080500f3737ae8f7139b </dev/null
```

`v220-meta-050` 启动于 `08:33:22.996Z`，原生日志头日期 `08:33:23Z`。09:04:55 UTC，PM 按用户指令停止本轮专属进程组；后台工具收取值为 `exit=null`，报告时长 1898.6 秒。该值不是退出码 0 或 1；只有内层快照明确记录 `rc=143`。没有整轮 `== 选段结果 ==` 或 `# meta-suite result`，故也没有原生整轮计时或判定。实际日志尾部：

```text
Terminated                 sleep 1
smoke --snapshot：中途收尾，先停快照里的运行（pid=766144）
快照运行结束：committed=0ff894545827606dc843080500f3737ae8f7139b rc=143
保留临时根：/var/tmp/teamsmith-smoke-pm_skills-deb708fe.UpYwUl（TEAM_TMP_KEEP=1）
保留 run 台账：/var/tmp/.teamsmith-tmp-ledger.smoke-765506-1797237203
```

| 段 | 实测秒数 | 通过 / 失败 / 跳过 |
|---|---:|---:|
| 0 / 0b / 0c / 0d（自动前导） | 0 / 0 / 3 / 1 | 3/0/0 · 3/0/0 · 9/0/0 · 9/0/0 |
| 0e · 运行看护及循环清单 | 50 | 26 / 0 / 0 |
| 36 · 选段、覆盖和检出形状 | 939 | 117 / 4 / 3 |
| 38m · 设置测试 | 87 | 2 / 0 / 0 |
| 40 · 临时目录检查 | 119 | 41 / 1 / 0 |
| 51m · 命令走查反例 | 359 | 1 / 0 / 0 |
| 61b · 模型路由测试 | 未结束；最后进度 300 秒 | 无段落结果；保留的正常对照日志没有最终 `RESULT`。 |

§36 的 3 次跳过分别是内部检出真树、表副本、变体树里的同一项：安装时生成的 `.pi/skills` 不在检出中。它们不抵消同段失败。§36⑧ 子结果 `140/6/0`、§36⑨ `21/0/0` 均已实际输出，不叠加到外层计数。§51m 主日志另称「1 条可见跳过」，其子日志记 `15/0/0`，并写明页面测试替代原走查的 ④/⑪/⑬；外层段计数 `SKIP0`，不把替代当作直接跑过原断言。

`history.tsv` 收取后仍是启动前同一份 11 行、2261 字节，SHA-256 `d01e0eea3e87e68130152dc02c72b19b636d9ac153c06edffbb8a1b6b86cdbd0`。没有手工补记或改写历史。

## OpenSpec assessment

N/A — `change: -`，本单执行已有发布测试自检，不更改规格或实现。

## CRITICAL

1. **§36 选段和覆盖检查失败。** 最早失败在原生日志第 89 行：`36① --check 红`，指出 §6d 在 `smoke.sh:4007` 读取 `skills/teamsmith/tests/lib/starter-labels.sh`，该路径不在该段声明中。表副本和变体树注入前也报红（第 91、102 行）。§36⑧ 失败 6 条（第 227–233 行）：其中 5 条重复指向该路径不匹配，另 1 条是故意恢复旧归属规则的变体仍把 `tmp-hygiene.sh:1918` 的 `tmux kill-server` 判成 RED，未得到预期结果。后者只证明受控测试未达预期，不说明真实清理操作有故障。两项都交 PM 留存，不将中止作为这些已发生失败的原因。
2. **§40 临时目录检查失败。** 原生日志第 248 行及 `tmp-lint.log` 指出 `skills/teamsmith/tests/install-shape.sh:1364` 的 `mv` 模板被分类为「相对/非临时根」，检查退出 1；同段其他 41 项通过。该原件只证明检查报错，不据此判断运行时曾移动真实文件。

## Final assessment

- CRITICAL 2 · WARNING 0 · SUGGESTION 0。只确认上述已观察结果；§61b 和全套最终判定未完成。没有重跑产品检查、真实外部模型、安装或发布。
- Ledger ban：未运行。收到停止指令后不得另起任何检查；不引用其它轮次扫描结果替代。
- Flip evidence：本单不改实现；候选测试自身执行的对照保留在原日志。
- **BLOCKED:** 本轮已按用户要求停止，只读取并原地保留现有证据；没有重启、重试、清理或抢锁。由 PM 保留 §36、§40 原件及 §61b 未完成状态，等用户另行允许再决定后续；本报告不授权新一轮。

## D286 · 第二轮：定点检查失败，未启动完整自检

**BLOCKED：修订版 `4b1837c5` 的第一条定点命令就失败。** §6d 的清单已补第 4007 行使用的标签文件，但检查器这次报第 4017 行的 `skills/teamsmith/scripts` 也不在 §6d 的声明内。完整自检没有启动，首轮报告 `459b62e2`、历史及现场未改。由 PM 决定下一次处理，不在本分支改候选或追加验证。

启动前确认 `/var/tmp/rel050-rc3-meta.fCxjLL` 是干净的 detached `4b1837c52b690f5796c7e7453dc3515222af0327`，文件树 `cb3ea1a0ec3fc4b75484314397675c3d88759f55`；`/var/tmp/mFD8Im6` 为当前用户所有、非符号链接、权限 `700`，`df -hP` 显示 17 GiB 可用。相较 `0ff89454` 正好三个路径不同，各与指定提交逐字节相同：

| 文件（`skills/teamsmith/tests/`） | 逐字节比对 |
|---|---|
| `section-paths.tsv` | `3960592b` |
| `checkout-shape-probe.sh` | `04ddfac9` |
| `tmp-hygiene.sh` | `395e2dd2` |

实际先将原版清单保存到私有 `p535/old-section-paths.tsv`，再执行：

```bash
cd /var/tmp/rel050-rc3-meta.fCxjLL
e=/var/tmp/mFD8Im6
unset SMOKE_LOCK_WRAPPED SMOKE_LOCK_QUEUED SMOKE_LOCK_MARKER TEAM_SMOKE_FAST TEAM_META_RECORD_DIR
export TMPDIR="$e" TEAM_SMOKE_NO_LOCK=1 TEAM_SMOKE_LOCK="$e/only.lock" SMOKE_LOCK="$e/only.lock" OPENSPEC_TELEMETRY=0 TEAM_ROUTING_EVIDENCE="$e/routing"
bash skills/teamsmith/tests/section-select.sh --check > "$e/p535/new-check.log" 2>&1
```

```text
bad: 段 6d 读了它没声明的路径：token skills/teamsmith/scripts（源码行 4017）—— 补进该行的 patterns
== 选段自检 ==  ok 12  bad 1  SKIP 1
exit 1
```

该次跳过仍是内部检出没有机器生成的 `.pi/skills`，与唯一失败无关。原件 `/var/tmp/mFD8Im6/p535/new-check.log` SHA-256 `bc6f86df2d172318085b4e7f85be74891f66482d864ba97944ef61ff865980fb`；同目录旧清单 `old-section-paths.tsv` SHA-256 `7631cf943f9bb2e0a5be2da9676bb64265b0b1ee417d1f3723bc454b161cc63f`，只保存未执行反例。

按出错即停：未执行 P535 的 `--paths` 和旧表 `--check`，未开始 P536 的前提对照或原生 §36⑧，未执行 P537 的新旧读取对照，未调用 `team review`、接触共享锁、启动后台任务、追加原生历史或重跑产品检查。未执行账本扫描等其他检查；新候选没有任何完整通过记录。

## D286 · 第三轮：三处修订验证通过，完整自检 RED

**发布测试自检仍未通过。** `e4173995` 的单次完整自检运行了 10 段，**216 通过、1 失败、3 跳过，退出 1**。前两轮发现的 §36 和 §40 问题已验证修正；本轮唯一失败在 §61b：测试的新项目没有从私有 Pi 设置得到预期的默认模型。正常对照已经失败，之后 31 个故意加入错误的对照未执行。该失败不是超时；没有新的 GREEN。

### 独立定点

独立检出 `/var/tmp/rel050-rc4-meta.nYo6Cr` 首尾均为干净的 detached `e4173995f5ee8d806d6d5fdcf7f6560f1aecb8f5`，文件树 `58e266b343442d8a9c91e6aaad480e2ce0416c15`。启动时 `/var/tmp/mv0eP7b` 为本人所有、非链接、权限 `700`，可用 17 GiB。相较 `0ff89454` 只改三个测试文件，分别与 `fe98a240` 的 `section-paths.tsv`、`04ddfac9` 的 `checkout-shape-probe.sh`、`395e2dd2` 的 `tmp-hygiene.sh` 逐字节一致；相较第二轮 `4b1837c5` 仅在 §6d 追加确切的目录 `skills/teamsmith/scripts`。

- **P535：** `bash skills/teamsmith/tests/section-select.sh --check` 退出 0，`ok 13 bad 0 SKIP 1`；对 `skills/teamsmith/tests/lib/starter-labels.sh`、`skills/teamsmith/scripts` 分别运行同一脚本的 `--paths`，均退出 0、`decision=RUN`，且 `reason=6d` 点名各自的输入。已校验项目 `state/evidence/REL-0.5.0/meta-paths/SHA256SUMS` 两份原件：`rc2.log` 原来同时列出第 4007、4017 行，`rc3.log` 仅列出第 4017 行；没有重新执行旧表。完整自检 §36① 的三个正侧也通过，故意漏登仍正确报错。
- **P536：** 静态比对保留原同源检查和移除共享分类器的反向对照；正常、退回旧规则、冻结豁免的三份副本共用一份样本准备。完整自检 `p148-shape-probe.log` 第 123–128 行实测：同源前提成立；只移除共享分类器时前提失败且点名；真实规则拒绝未隔离调用，退回旧规则则错误放行，冻结豁免对照按预期放行。§36⑧ `147/0/0`，§36⑨ `21/0/0`，均不叠加到外层计数。
- **P537：** 新旧 `tmp-hygiene.sh --lint --dir /var/tmp/mv0eP7b/p537/samples` 都只读同一份 `0400` 样本，均因实际违规退出 1。旧版报 4 条（含纯名单第 1364 行和混合行第 1367 行各一次 `mv` 假阳性），新版只报 2 条：第 1367 行分号后真实的固定绝对路径、第 1368 行列表内的命令替换缺少本项目标识。样本未执行。完整自检 §40 也以 `42/0/0` 收口，原生检查扫描 28 处且无问题。

### 实际命令和原生结果

```bash
set -euo pipefail
cd /var/tmp/rel050-rc4-meta.nYo6Cr
e=/var/tmp/mv0eP7b
test -O "$e" && test ! -L "$e" && test "$(realpath "$e")" = "$e" || exit 2
unset SMOKE_LOCK_WRAPPED SMOKE_LOCK_QUEUED SMOKE_LOCK_MARKER TEAM_SMOKE_FAST TEAM_META_RECORD_DIR
export TMPDIR="$e" TEAM_SMOKE_NO_LOCK=1 TEAM_SMOKE_LOCK="$e/only.lock" SMOKE_LOCK="$e/only.lock" OPENSPEC_TELEMETRY=0 TEAM_ROUTING_EVIDENCE="$e/routing"
printf 'private=%s TEAM_SMOKE_NO_LOCK=%s TEAM_SMOKE_LOCK=%s SMOKE_LOCK=%s start=%s\n' "$e" "$TEAM_SMOKE_NO_LOCK" "$TEAM_SMOKE_LOCK" "$SMOKE_LOCK" "$(date -u +%FT%TZ)"
bash skills/teamsmith/tests/meta-suite.sh --keep --snapshot=e4173995f5ee8d806d6d5fdcf7f6560f1aecb8f5 </dev/null
```

后台作业 `v220-meta-050-rc4` 与原生日志均始于 `2026-12-14T09:25:20Z`，墙钟 1878.8 秒，原生 1869 秒。原生日志开跑和登记均明示 `no_lock=1`，`TMPDIR` 和 socket 指向私有根，两项锁地址由后台原件证明同为 `/var/tmp/mv0eP7b/only.lock`。没有另取、试取或等待共享锁；快照入口自行打印了只读快照 `/var/tmp/teamsmith-snapshot.bGTso1/tree`，不是测试临时根或共享锁路径。

| 段 | 秒 | 通过 / 失败 / 跳过 |
|---|---:|---:|
| 0 / 0b / 0c / 0d（自动前导） | 0 / 0 / 3 / 1 | 3/0/0 · 3/0/0 · 9/0/0 · 9/0/0 |
| 0e · 运行看护及循环清单 | 50 | 26 / 0 / 0 |
| 36 · 选段、覆盖和检出形状 | 928 | 121 / 0 / 3 |
| 38m · 设置测试 | 85 | 2 / 0 / 0 |
| 40 · 临时目录检查 | 104 | 42 / 0 / 0 |
| 51m · 命令走查反例 | 347 | 1 / 0 / 0 |
| 61b · 模型路由测试 | 347 | 0 / 1 / 0 |

```text
✗ 61b 路由翻转变异有失败（rc=1；RESULT pass=2 fail=1 selected=flip）
    FAIL flip-baseline-green
== 选段结果 ==  ✓ 216  ✗ 1
快照运行结束：committed=e4173995f5ee8d806d6d5fdcf7f6560f1aecb8f5 rc=1
# meta-suite result verdict=RED total=1869s sections=10 … 判据=c715864b
```

§36 的三次外层跳过仍都是内部检出没有机器生成的 `.pi/skills`，分别发生在真树、表副本、变体树。§51m 外层 `SKIP0`，日志另写「1 条可见跳过」；子记录是 `15/0/0`，明示页面测试替代直接走查的 ④/⑪/⑬，未把旧断言计为直接实跑。其余 131 个不在自检选集的键由原件逐个列出，没有执行产品整套。

### 首个失败与原件

`p238-routing-flip.log` 的正常对照明示 `rc=1 elapsed=346s budget=1800s`；`flip-baseline.log` 第 9636 行第一个失败为 `init-fresh-pm-only-rc`，末尾是 `1590 通过 / 11 失败`。11 条均是 `init` 分组：只给 PM 模型、只给任务模型、首次启动的预览与正式命令、已保存模型优先级。`init-cmds.log:26–35` 证实两条只给一个选项的 `init` 都返回 4，报不能从 Pi 用户设置取得另一项；第 358–383 行显示启动预览缺两项默认值，正式 `bootstrap` 和使用已保存值的 `init` 也返回 4。随后的 JSON 异常和配置缺失发生在这些命令未得到预期值之后。脚本以私有 `PI_CODING_AGENT_DIR` 并用 `env -i` 启动（`task-model-routing.sh:760–775`）；证据不指向真实用户配置，也不足以确定测试为何未读到设置。显式传齐两项的对照通过；不是 31 个故意加入错误的对照失败，它们没有启动。

| 原件位置 | 内容或 SHA-256 |
|---|---|
| `.pi/team/state/meta-suite/2026-12-14T09-25-20Z.log` | 336 行，`a393c0878927c86d36b658f55a07b12155e42633b2a68c218a31307b76702984` |
| `.pi/team/state/meta-suite/history.tsv` | 原 11 行前缀逐字节不变，唯一新增 `2026-12-14T09:25:20Z RED … 1869 10 c715864b`；最后 GREEN 仍是 11 月 23 日。 |
| `.pi/team/state/bg/v220-meta-050-rc4.log` | 实际环境与原生结果尾部，`6a469ecfa295690f57acab09f4307e423ede753dc973aa7d29f929188125119d` |
| `/var/tmp/mv0eP7b/{preflight.log,p535/,p536/,p537/}` | 版本比对、原件校验、新旧输出和退出码；保留的 `p536/p148-shape-probe.log` 与原件字节相同，`6c3fd20c1b3f83564efd2174f86f5dd4830382a57aa17b1f8cdddcf11b2dc898`。 |
| `/var/tmp/mv0eP7b/teamsmith-smoke-pm_skills-deb708fe.JMEAc0/` | 原生保留根；`p238-routing-flip.log`：`aa16f76dd8f868692881b4f1dc99f4a51eec023e2eb423933452cae72ef48a2a`；`p98-check.log`：`9acd3198d0cb1ef020b90145fae4b1473c7ee78162a4494b8c90b3b98a42cf67`。 |
| `/var/tmp/mv0eP7b/routing/teamsmith-task-model-routing-pm_skills-deb708fe.WrBRdx/` | `flip-baseline.log`：`5aef3d7309dd7a14493073f0a75d8f9052cddf877fb6300b332013226bd35449`；下层 `flip-evidence/baseline/teamsmith-task-model-routing-pm_skills-deb708fe.VH0zZS/init-cmds.log`：`e85721f2be207908a4bf17bb2012232f2dec7c499bba7b4713955e75036fb885`。 |

**BLOCKED：** §61b 正常对照失败，后续对照未执行，原生记录 RED。PM 可按上述命令回执调查默认模型读取，不能引用本轮为发布自检通过。本轮未运行额外检查（含账本扫描）、没有重试和清理，没有运行真实外部模型、安装、推送或发布；P535–P537 的对照不是对 §61b 的修复。V219 的完整产品通过只对应原 `0ff89454`，不冒称在 `e4173995` 重跑。

## D287 · 第四轮：完整自检 GREEN

**0.5.0 候选 `e4173995` 已取得新的原生测试自检通过记录。** `2026-12-15T01:37:50Z`，10 段全部结束：**217 通过、0 失败、3 跳过，退出 0**。初始化单测 100/0，上轮失败的 11 项均逐条变为通过；完整运行中模型路由正常组为 1601/0，31 个故意加入错误的对照均被按名检出并恢复。此前 RED 原样保留。结论只覆盖这次发布自检，不是产品整套或发布放行。

### 运行环境和命令

`/var/tmp/rel050-rc4-meta.nYo6Cr` 开始前和收取后均为干净的 detached `e4173995f5ee8d806d6d5fdcf7f6560f1aecb8f5`，文件树 `58e266b343442d8a9c91e6aaad480e2ce0416c15`。私有目录 `/var/tmp/mlLSakm` 为本人所有、非链接、权限 `700`。两个作业均明确选中该目录的 `node-bin/node`，链接目标 `/usr/local/bin/node`，实际版本 `v24.22.1`。本次没有改候选字节、项目或用户设置。原生日志开跑与登记均明示 `no_lock=1`，测试根和 tmux socket 在私有目录；后台原件显示两个锁地址都指向私有 `only.lock`。未取、未试取、未等待共享锁。

```bash
cd /var/tmp/rel050-rc4-meta.nYo6Cr
e=/var/tmp/mlLSakm
# 仅在初始化作业建入口；完整作业复核链接目标和版本后复用。
mkdir -p "$e/node-bin"
ln -s /usr/local/bin/node "$e/node-bin/node"
test "$("$e/node-bin/node" --version)" = v24.22.1
# 两个独立作业都执行以下环境设置。
export PATH="$e/node-bin:$PATH"
test "$(command -v node)" = "$e/node-bin/node"
unset SMOKE_LOCK_WRAPPED SMOKE_LOCK_QUEUED SMOKE_LOCK_MARKER TEAM_SMOKE_FAST TEAM_META_RECORD_DIR
export TMPDIR="$e" TEAM_SMOKE_NO_LOCK=1 TEAM_SMOKE_LOCK="$e/only.lock" SMOKE_LOCK="$e/only.lock" OPENSPEC_TELEMETRY=0 TEAM_ROUTING_EVIDENCE="$e/routing"
# 第一个作业：
timeout 1800 bash skills/teamsmith/tests/task-model-routing.sh --select init >"$e/init-check.log" 2>&1 </dev/null
# 核对初始化实际通过，第二个作业才执行：
bash skills/teamsmith/tests/meta-suite.sh --keep --snapshot=e4173995f5ee8d806d6d5fdcf7f6560f1aecb8f5 </dev/null
```

`v220-node-init-d287` 实际退出 0，墙钟 14.2 秒，原件 `RESULT pass=100 fail=0 selected=init`。回读 `init-check.log` 和完整自检的 `flip-baseline.log`，两份均逐条包含 `PASS`：`init-fresh-pm-only-rc`、`init-fresh-pm-only-policy`、`init-fresh-map-only-rc`、`init-fresh-map-only-policy`、`init-print-map`、`init-print-pm`、`init-bootstrap-fresh-rc`、`init-bootstrap-fresh-map`、`init-bootstrap-fresh-pm`、`init-saved-rc`、`init-saved-machine`。对照前一轮同一提交的 11 项实际失败，这次仅换私有进程选用的 Node 后同批检查通过；不把结果外推到仍使用旧转发路径的环境。

### 完整自检原生结果

`v220-meta-050-d287` 实际退出 0，墙钟 **2477.9 秒**，原生 **2470 秒**。清单六段 `61b,51m,36,38m,40,0e` 及自动前导四段都实际执行。记录判据 `c715864b`，快照退出 0：

| 段 | 秒 | 通过 / 失败 / 跳过 |
|---|---:|---:|
| 0 / 0b / 0c / 0d（自动前导） | 0 / 0 / 4 / 0 | 3/0/0 · 3/0/0 · 9/0/0 · 9/0/0 |
| 0e · 运行看护及循环清单 | 51 | 26 / 0 / 0 |
| 36 · 选段、覆盖和检出形状 | 988 | 121 / 0 / 3 |
| 38m · 设置测试 | 87 | 2 / 0 / 0 |
| 40 · 临时目录检查 | 95 | 42 / 0 / 0 |
| 51m · 命令走查反例 | 351 | 1 / 0 / 0 |
| 61b · 模型路由测试 | 889 | 1 / 0 / 0 |

```text
CONTROL baseline rc=0 elapsed=369s budget=1800s
RESULT pass=1601 fail=0 selected=policy,machine,init,config,upgrade,dispatch,resume,transaction,limits,preview,sid-readers,pm,heal,adopt,updatecheck,boundary
✓ 61b 路由翻转变异：31 条臂按名变红并还原（RESULT pass=216 fail=0 selected=flip）
== 选段结果 ==  ✓ 217  ✗ 0
快照运行结束：committed=e4173995f5ee8d806d6d5fdcf7f6560f1aecb8f5 rc=0
# meta-suite result verdict=GREEN total=2470s sections=10 … 判据=c715864b
```

`p238-routing-flip.log` 实数 31 条 `named-assertion` 和 31 条 `source-restored`。§36⑧ `147/0/0`、§36⑨ `21/0/0`；其中 §36⑧ 再次验证真实规则拒绝、故意退回旧规则后错误放行、冻结豁免按预期放行，去掉共享分类器仍会令前提失败。§40 的静态检查再次无误报，28 处被扫描、人工制造的违规仍报错；P535–P537 的单独定点没有重跑。`p238-routing-flip.log` 和 §36 子计数均不叠加到外层 217 项。

三个外层跳过均在 §36，真树、表副本、变体树缺安装时生成的 `.pi/skills`，按条件跳过而非通过。§51m 外层 `SKIP0`，主日志称有一条可见跳过，子日志 `15/0/0` 记录用页面样本替代原直接走查的 ④/⑪/⑬，不把替代当作旧断言实跑。其余 131 个不在本轮自检范围的键完整列于原生日志；没有重跑 V219 产品测试、账本名单扫描、真实外部模型、安装、推送或发布。

### 原件和历史

| 位置 | 内容或 SHA-256 |
|---|---|
| `.pi/team/state/meta-suite/2026-12-15T01-37-50Z.log` | 原生完整日志 344 行，`9ed2c1307a4eef7826790bf79dcea98d2ba60187ff737d8919ac8dd256e1857d`。 |
| `.pi/team/state/meta-suite/history.tsv` | 13 行，`3a455f57f8a0453304913dbf854e07c0634e40aef4828fb8a686d34017be331f`；原 12 行逐字节不变，唯一追加 `2026-12-15T01:37:50Z GREEN … 2470 10 c715864b`。 |
| `.pi/team/state/bg/v220-node-init-d287.log`、`.pi/team/state/bg/v220-meta-050-d287.log` | 两个后台作业回执，分别 `545af4df9270c93b64f20826b6003b8c9f90d7ab9a29db740bbfee98faf57b88`、`4aca8bf2abe603393c927931a43f51d4d6e9237e7a5583abb4fc1077773eca54`。 |
| `/var/tmp/mlLSakm/{preflight.log,init-check.log,init-check.rc}` | 初始化原件及实际退出码；`init-check.log`：`457ea6677049ec38f6190e3b3b3472e1d2c500dde672d3b44ac4d91488653dcd`。命令回执在 `routing/teamsmith-task-model-routing-pm_skills-deb708fe.U2o1SE/init-cmds.log`。 |
| `/var/tmp/mlLSakm/teamsmith-smoke-pm_skills-deb708fe.0slb6r/` | 原生保留根。`p148-shape-probe.log`：`e21cc1966554bf4468bdb2571122b8c2d165e6df8023f1f3da8b8b749dd553cd`；`p238-routing-flip.log`：`2cafdc40df3eb961192c973ea0d566169f4ca13275c3e8f1ab1bb852f08fdcaa`。 |
| `/var/tmp/mlLSakm/routing/teamsmith-task-model-routing-pm_skills-deb708fe.dXCTY3/` | 完整正常组与 31 个对照原件；`flip-baseline.log`：`8cacc5f6cb486839a2764595da7cd883295dd56dedf5d52afd0db9cbd503d0a5`。总套登记原件为 `/var/tmp/mlLSakm/.teamsmith-tmp-ledger.smoke-2734524-1797298670`。 |

**交付结论：** D287 的初始化与一次完整原生自检均通过，原生 GREEN 为当前候选的新记录。没有再次尝试、清理现场或执行续单外的检查；早先失败记录仍有效地描述其各自运行。其余发布步骤由 PM 按现有授权另行核对。
