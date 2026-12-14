# V219 · 0.5.0 独立产品检查

agent: verify · status: PASS · time: 2026-12-14T08:21:50Z（D282 修订候选）

PM 收件说明：独立报告原件 328cc5b0，末节 D282 为最终结果：0ff89454 完整产品检查 5235 通过、0 失败、23 跳过。下文按原记录保留各轮结论，不将旧候选改判。

## 原候选 a3490000 · BLOCKED · 2026-12-11T10:42:51Z（第三次作业结束）

branch: `task/V219-release-050-product` · PR/MR: —

**完整产品检查已运行，0.5.0 不放行。** 候选 `a3490000b11601f6ea35753e6d7baffb72d3955b` 的普通 OpenSpec 校验 20/20 通过；未选段的完整 smoke 执行到最后一节，140 段、5,207 条通过、20 条失败、23 条按条件跳过，退出码 1。首个失败在第 6 段 `0f`：挂住时保留的进程树没有测试预期的 `sleep 0.2`。这是第三次的实测失败，不是前两次的启动失败，也不证明六个版本文件引入了这些失败。

## 第三次：完整检查结果（2026-12-11）

- 08:59:51Z 开始。从正式验收使用的固定检出调用同一个启动器的 `identity`，切到宿主与 distrobox 均可访问的启动目录后再调用 Podman；08:59:52Z 返回 0。容器在本轮目录成功写入 `identity.from-container`，读回完整 HEAD 与 Git 树 `fae51a6f4e002c64cf661fdfbc5542c8e64a7b19`；固定检出和独立私有克隆均干净。未重建镜像；沿用第二次的完整镜像 ID，正式执行读回 Pi 1.8.0、OpenSpec 1.16.0、tmux 3.7b、Node 24.22.1、npm 11.19.1、Bun 1.3.14、Git 2.47.3、Bash 5.2.37。
- 原生验收持有 `/var/tmp/teamsmith-smoke.lock`，排队 1s，运行 6,177s，未超时；容器使用自己的 `/e/t/teamsmith-smoke.lock`。普通 OpenSpec 从 08:59:54Z 至 08:59:55Z，rc=0，原文 `Totals: 20 passed, 0 failed (20 items)`；没有执行严格校验。
- 完整 smoke 从 08:59:55Z 至 10:42:51Z，使用 `TEAM_META=0 TEAM_SMOKE_FAST=0`，未传选段、shard 或过滤参数。实测的 140 条开跑行与原生 `sections.tsv` 的序号、段名逐条相同，从 1 连续到 140，末段 `15 · 完成`；原生计数与逐条读取的 20 条失败、23 条跳过相符。smoke、容器脚本、Podman、`team review`、后台作业的退出码均为 1；没有改 smoke 原生的累计失败行为，退出后未执行后续工具检查或重跑。

```text
$ (cd /var/tmp/rel050-product-a349.gkF0Ox && bash /run/host/var/tmp/rel050-a349.72j6GO/v219-r3.cHM5XJ/gate.sh identity)
finished=2026-12-11T08:59:52Z podman_rc=0
$ TEAM_GATES='bash /run/host/var/tmp/rel050-a349.72j6GO/v219-r3.cHM5XJ/gate.sh full' TEAM_REVIEW_TIMEOUT=14400 bash skills/teamsmith/scripts/team review P530 --dir /var/tmp/rel050-product-a349.gkF0Ox --branch a3490000b11601f6ea35753e6d7baffb72d3955b
门禁输出：docs/team/reviews/P530-verify.log（FAIL，6177s）
08:59:55Z openspec_rc=0
140 段收口 · 增量 ✓5207 ✗20 SKIP23
10:42:51Z smoke_rc=1 container_shell_rc=1 podman_rc=1
review_rc=1
```

### 20 条失败的位置与实测结果

行号指 `container.log`；子日志位于同一轮 `sections.tsv` 所在目录。下表是现象归类，不把环境因素或产品根因视为已查明。

| 段与原始行 | 数量 | 现象与子日志 |
|---|---:|---|
| `#6 0f` L326 | 1 | 首个失败：挂住现场的子孙进程树未记录测试预期的 `sleep 0.2`。`p70-stuck.log`、`p70-stuck/.teamsmith-smoke-scene.1596054/summary.txt`。 |
| `#49 11h` L2250、`#50 11i` L2284、`#74 21` L3396/3406、`#76 23` L3495、`#78 25` L3594 | 6 | 待复验提示没有给出 `API-2`、`M43C`、`M94D`、`M94G`、`V95A`、`M98G1` 对应的 `review` 命令；相应输出把报告显示为已提交而非给出预期下一步。`f6-digest.log`、`m43c-committed.log`、`m94-d-digest.log`、`m94-g-digest.log`、`m95-b-digest.log`、`p109-digest.log`。 |
| `#80 27` L3804–3808/3812 | 6 | 看板文件被故意设为不可读后，原应仅影响待办块；实测 `--print` 与 `--block pm` 均返回 1，其余块也未显示。`p27-degraded.err`: `every block failed`，随后记录读取 `BOARD.md` 时 `Permission denied`。 |
| `#83 30` L4034/4036/4045 | 3 | 待复验和待收尾分别没有找到 `M16A`、`M16B` 的带名提示行，未知名称的 `M16D` 也未给出预期复验命令。`m16-digest.log`。 |
| `#102 38` L5142 | 1 | `panel-b3.sh` 的 59 列布局没有进入最小显示档。`p349-panel-b3.log`。 |
| `#116 51` L5688/5705 | 2 | 帮助用法走查不能归属 `board label add|remove`；另一项发现 `status`、`digest` 的帮助声明为写状态，但执行未改状态。`routes.log`、`help-surface.log`。 |
| `#131 62` L6067 | 1 | 关键回复路径净化比对得到空输入的 SHA-256，不等于预期指纹。`p234-key-replies.log`。 |

### 23 条跳过与账本禁令记录

- 6 条：明确关闭的测试自检，段 `0e`、`36`、`38m`、`40`、`51m`、`61b`。另 1 条：一次性克隆没有本机元套件记录，未验证绿记录的内容或时效。
- 2 条：当前入口不在 tmux 内，未执行假 PM 敲门和 watchdog 的敲门、排水。10 条：干净克隆没有本机生成的五份 OpenSpec 阶段命令及五个阶段 skill。
- 1 条：离线容器中 `bun` 下载固定依赖报 `ConnectionRefused`，跳过面板 bundle 重建。1 条：检出不含豁免登记的报告包冻结证据目录。1 条：容器内无可用的嵌套容器运行时，跳过 tmux 容器自检。
- Ledger ban：完整 smoke 的 `#128 60` 原文 `scope=published files=3306 hits=0 names=missing user=resolved`，该段 18 通过、0 失败、1 跳过。未配置他项目名名单，最后这 1 条跳过已计入总数，不能声称通过该项；没有另跑一次账本扫描。

### 原件与范围

宿主目录 `/var/tmp/rel050-a349.72j6GO/v219-r3.cHM5XJ/`，席位从 `/run/host` 读取。`container.log` 保留合并 stdout/stderr 的完整 6,294 行；原生清单 `t/teamsmith-smoke-work-0c9a453f.5qcW3r/sections.tsv`，同目录保留私有子日志及失败现场。`failure-index.tsv`、`skip-index.tsv` 给出原文坐标，`coverage-receipt.txt` 为逐条对账结果；`native-P530.md`、`native-P530-verify.log` 经 `cmp` 和主检出原件核对。`sha256sum -c SHA256SUMS` 校验 35 份全为 OK；`container.log` 为 `a35189512cab0f8bb716034dc390d9f4c3be1442c5978433a2fdde516acf6a51`。宿主进程模式下，挂住现场含宿主进程命令行，只保留在私有原件，不随报告提交或公开。

OpenSpec 变更评估、修复的反例对照不适用：本单 `change: -`，未改产品或测试。独立测试自检、外部模型、安装包、性能不在本次结论内。不推送、不打标签、不发布、不清理。

**BLOCKED:** 请 PM 按失败索引分派归因和修复，先从首败的进程树现场取证，再分别核对待复验提示、面板、帮助和关键回复。当前原生记录是 FAIL，不能用前两次的准备结果或未运行的检查抵消。

## 第一次：构建准备失败（保留）

宿主 Podman 返回 125，报固定检出的路径不是构建目录。席位侧 Git 同时能读取这份干净检出。按 D280 停在构建，没有在旧路径重试、换镜像或进入 `team review`。

| 步骤 | 结果与证据 |
|---|---|
| 固定源核对 | 通过。`release/0.5.0-candidate` 与独立检出的 HEAD 都是 `a3490000b11601f6ea35753e6d7baffb72d3955b`，树为 `fae51a6f4e002c64cf661fdfbc5542c8e64a7b19`，含忽略项在内的 `git status` 无输出。相对 `e8518efa0ce7c3a56a7f8451292f4e48006668fe` 只多六个规定产品文件与此前四个 PM 派工文件；将原 `common.sh` 的 `TEAM_VERSION="0.4.8"` 替换一次所得字节与候选全文完全一致。`preflight.log` 与 `frozen.status` 保留实测。 |
| 专用镜像准备 | 失败，真实 rc=125。`build.stdout` 确认使用指定 Pi 1.8.0；该行不是镜像内版本读回。本轮未取得镜像 ID 或镜像内工具版本。 |
| 私有克隆、正式记录与产品检查 | 未到达。没有建立私有克隆、取得正式 review 的宿主锁或启动运行容器；未写 `docs/team/reviews/P530.md`、`docs/team/reviews/P530-verify.log`。没有运行 OpenSpec 或 smoke，因此没有 `sections.tsv`、断言或跳过统计。 |

```text
$ bash /var/tmp/rel050-product.VjmWwa/run.sh
2026-12-09T01:32:43Z stage=preflight
2026-12-09T01:32:43Z stage=build
build_rc=125
finished=2026-12-09T01:32:43Z stage=build rc=125

$ PI_VERSION=1.8.0 CONTAINER_ENGINE='distrobox-host-exec podman' bash /var/tmp/rel050-product-a349.gkF0Ox/ci/build-image.sh -t localhost/teamsmith-gates:rel-050-a3490000
stdout: build-image: pi 1.8.0（调用者显式指定 PI_VERSION）
stderr: Error: context must be a directory: "/var/tmp/rel050-product-a349.gkF0Ox"
rc=125
```

作业 `v219-product` 收取结果同为 125。原始资料在 `/var/tmp/rel050-product.VjmWwa/`；`SHA256SUMS` 覆盖两份构建输出、核对记录、时间记录及驱动。`sha256sum -c SHA256SUMS` 九份全部 `OK`，其中 `build.stderr` 为 `33e06a9d9b4f744723249d35febb5e91d089380168c2409a774592333211742f`。不删除原件。

## 适用范围

- OpenSpec 变更评估：不适用。本单 `change: -`，不验证新规格变更；发布用 `openspec validate --all` 未运行，不声称通过普通或严格校验。
- Ledger ban：未单独执行。本单仅授权完整产品检查，构建失败后停止；没有 `hits` 或退出码可报。
- 反例对照：不适用。本单不修缺陷、不改测试。发布自检、真实外部模型、安装包和性能不在本单范围。未打标签、推送或发布。

## 第二次：同一镜像构建与读回通过，正式执行未进入容器脚本

| 步骤 | 实际结果 |
|---|---|
| 准备源 | 02:08:48Z 开始。原固定检出与宿主路径对应的独立完整 Git 克隆均干净，HEAD、树与第一次一致；克隆不是浅克隆，不依赖外部 Git 对象库。见 `source-check.log`。 |
| 构建镜像 | 02:08:49Z–02:09:24Z，rc=0。专用镜像 ID `fb55302168c01d2e50308c69a69d55285b90b2e6fa2594ac6cc1a3290c7153ce`，构建脚本在镜像中实读 `pi 1.8.0 (resolved for this run: 1.8.0)`。 |
| 容器读回 | 02:09:24Z–02:09:27Z；`container-identity.log` 实读 HEAD `a3490000b11601f6ea35753e6d7baffb72d3955b`、树 `fae51a6f4e002c64cf661fdfbc5542c8e64a7b19`，驱动成功返回后才进入 review。两份 Podman 回执的数值栏为空：本轮驱动的 `printf` 漏传 `$rc`。原始回执未改，不填写缺失的原生数值。 |
| 原生 `team review` | 02:09:27Z–02:09:29Z，外层 rc=1，原生记录 `queued=1s ran=0s`、FAIL，绑定 `a3490000b`，机器锁 `/var/tmp/teamsmith-smoke.lock`。正式驱动在 02:09:29Z 记下同一秒起止；`container.log` 为 0 字节，容器脚本入口应写的 `stages` 不存在，`t/` 为空，没有 OpenSpec 或 smoke 结果、工具版本前后记录、原生选段清单或跳过统计。原生的 `ran` 指驱动已被调用，不代表测试开始。 |

```text
$ distrobox-host-exec /usr/bin/env PI_VERSION=1.8.0 CONTAINER_ENGINE=podman /usr/bin/bash /var/tmp/rel050-a349.72j6GO/source/ci/build-image.sh -t localhost/teamsmith-gates:rel-050-a3490000
pi 1.8.0 (resolved for this run: 1.8.0)
rc=0

$ TEAM_GATES='bash /run/host/var/tmp/rel050-a349.72j6GO/evidence/v219-gate.sh' TEAM_REVIEW_TIMEOUT=14400 bash skills/teamsmith/scripts/team review P530 --dir /var/tmp/rel050-product-a349.gkF0Ox --branch a3490000b11601f6ea35753e6d7baffb72d3955b
✓ 门禁输出：docs/team/reviews/P530-verify.log（FAIL，0s）
✓ 复验记录：docs/team/reviews/P530.md（FAIL）
rc=1
```

宿主原件目录 `/var/tmp/rel050-a349.72j6GO/evidence/`，席位经 `/run/host` 读取；构建的两路完整输出、容器命令、正式记录与日志副本、驱动均在。两份正式副本各经 `cmp` 与主检出原件核对；`sha256sum -c SHA256SUMS` 的十八份均为 `OK`。保留镜像、两次原件与 FAIL 记录；没有再启动容器、重建、执行后续检查或清理。

当时定位到正式验收改变了调用目录。第三次先在正式检出调用同一入口，再切到宿主可见目录后启动，短核和正式执行都成功进入容器；证据见第三次的两个 `.receipt`。第二次缺失的 Podman 退出码不追填。

## D281 · P531 七项面板修复的独立复验（2026-12-14）

**六条原失败的断言已转为通过，第七条未运行；本组原生复验仍是 FAIL。** 原因是本席位的驱动在 §27 成功后找错原生清单目录，不是该段产品断言失败。旧版整帧 JSON 和实时窄屏均未启动。0.5.0 原完整 FAIL 不变。

- 固定独立检出 `/var/tmp/p531-review-2f0878ac.6rRvEP`，HEAD `2f0878ac1faf42b00f66702821ceaf5153029d80`，树 `48d8423ddf1ecfee6fb1fded3b10e0fb1815fe59`，相对 `069c387d` 仅改 `common.sh`、`cmd-watch.sh`、`panel-b3.sh`、作者报告四处。`smoke.sh`（含 §27）、面板显示代码及规格无变更；检出含忽略项均干净。
- 唯一一次原生复验于 05:38:44Z–05:39:09Z 执行，使用原生宿主锁 `/var/tmp/teamsmith-smoke.lock`（排队 1s，运行 23s）、私有 HOME、状态目录、临时目录和 tmux。子测试运行身份 UID 1000。保留实际执行清单：自动前置 `0`、`0b`、`0c`、`0d`，加目标 `27`；没有运行 §38 或全量。前置 `0b` 中 3 项因找不到 Pi 的 `dist/core/skills.js` 跳过，目标段 21 项通过、无失败或跳过。可读状态恢复后，快速与常规路径均返回 `0 4 0 0 0 0 1 0`（`p27-cmp.out`），不是把错误一律报零。

| 原失败坐标 | 修后单次实测 |
|---|---|
| §27 L3804：坏源下 `--print` 返回 1 | 通过：返回 0，输出 751 字节。 |
| §27 L3805：待办未显示不可用 | 通过：显示 `待办 —`；同轮 `--block pending` 返回 1。 |
| §27 L3806：容量标题也消失 | 通过：容量源独立不可用，仍显示 `容量` 标题；`--block capacity` 返回 1。 |
| §27 L3807：代理表消失 | 通过：仍显示代理表。 |
| §27 L3808：PM 行消失 | 通过：仍显示 `PM absent · 未在跑`；同一帧显示 `延后投递 0`，未把队列记为不可用。 |
| §27 L3812：PM 独立读取返回 1 | 通过：`--block pm` 返回 0。 |
| §38 L5142：旧断言拒绝 59 列 | **未运行修后检查。** 修前原件 `resize/w59.txt` 已显示 `dev`、`已打开`、`41k/272k` 在同一行，60 列同一行保有 `P14`；这说明旧断言误报，不替代修后真实缩放。 |

已观察到的 §27 结果符合 `openspec/specs/panel/spec.md` 的坏源局部不可用规则。原样 §27 在改权限后得到了预期的 `pending rc=1`，恢复权限后可正常计数；单独的 `cat` 拒读回执及可读空看板计数对照随旧版 JSON 步骤未启动，不能说已单独核实。窄屏规格的修后对照尚无运行结果。Ledger ban 未重跑：本轮只授权 §27 与窄屏，原完整记录不改。

```text
$ TEAM_GATES='bash /var/tmp/p531.Mysziw/gate.sh' bash skills/teamsmith/scripts/team review P531 --dir /var/tmp/p531-review-2f0878ac.6rRvEP --branch 2f0878ac1faf42b00f66702821ceaf5153029d80
$ TEAM_SMOKE_FAST=0 TEAM_SMOKE_KEEP=1 bash skills/teamsmith/tests/smoke.sh --select 27 </dev/null
27 · 面板异步数据层 … ✓21 ✗0 SKIP0
5 段收口 · 增量 ✓42 ✗0 SKIP3
2026-12-14T05:39:09Z smoke27_rc=0
2026-12-14T05:39:09Z end phase=smoke27 rc=1
review_rc=1
```

**BLOCKED:** `gate.sh:39` 只查 `t/teamsmith-smoke-work-*/sections.tsv`，该模式在本轮没有匹配；实际清单是 `t/teamsmith-smoke-pm_skills-deb708fe.c2Jx3k/sections.tsv`，因此脚本在核对证据时退出，未进入后两步。已按单次授权停止，不改驱动、不补跑。若 PM 另获授权补齐，只需执行未运行的坏源/恢复空看板旧版 JSON 对照与 `TEAM_B3_KEEP=1 bash skills/teamsmith/tests/panel-b3.sh resize </dev/null`，采用实际临时目录或查找私有根下唯一清单，不必重跑已成功段。原生记录 `docs/team/reviews/P531.md`、`docs/team/reviews/P531-verify.log` 保持 FAIL；完整 stdout/stderr、实际 `sections.tsv` 和坏源帧在 `/var/tmp/p531.Mysziw/`，`sha256sum -c SHA256SUMS` 的 17 份均为 `OK`。未改 P530、候选或实际 Pulse，未清理、推送或发布。

## D281 · P531 补齐剩余两步（2026-12-14）

**P531 七条原失败现已全部有独立通过证据：六条来自上一轮 §27，第七条来自本轮实际缩放；旧版整页数据对照也通过。** 本轮只补这两步，同一独立检出 `2f0878ac1faf42b00f66702821ceaf5153029d80` 仍干净；未重跑 §27。首轮验收脚本失败及其原件保留，0.5.0 原完整 FAIL 不变。

- **旧版整页 JSON（05:43:21Z–05:43:23Z）：** 私有项目中 UID 1000 对 `chmod 000` 的 `BOARD.md` 实际读取返回 1、`Permission denied`。`__panel-data --no-activity` 返回 0 和合法 JSON，仅 `pending=null`；PM 状态、`dev`／`verify`、固定的 4000 MB 容量历史点及空投递队列仍可读。读取错误仍写入 stderr，没有伪造空计数或隐藏错误。恢复 `0644` 后，同一空看板返回 0，`pending.total=0`、`pending.todo=0`，其他字段仍可读。对应坏源只影响依赖它的部分这一规格。
- **第七条（§38 L5142，05:43:23Z–05:43:31Z）：** `resize` 实际运行，6 项通过、0 失败、退出 0。独立读取本轮保存的两帧：59 列代理表只剩代理、状态、会话；`dev` 同一行显示简写 `已打开` 与完整 `41k/272k`。60 列同一个 `dev` 行保有 `P14` 与用量。原帧两行也相同，证实修的是误报的断言，未改变产品显示；本轮验证了 59／60 列宽度边界及会话状态，不代表其余 §38 场景通过。

```text
$ TEAM_GATES='bash /var/tmp/p531b.b9ifib/gate.sh' bash skills/teamsmith/scripts/team review P531 --dir /var/tmp/p531-review-2f0878ac.6rRvEP --branch 2f0878ac1faf42b00f66702821ceaf5153029d80
$ bash <固定检出>/skills/teamsmith/scripts/team __panel-data --no-activity  # 私有项目：不可读、恢复为可读空看板各一次
legacy_bad_rc=0 legacy_empty_rc=0 legacy_assert_rc=0
$ TEAM_B3_KEEP=1 bash skills/teamsmith/tests/panel-b3.sh resize </dev/null
== layout · resize 实时重排（5.2） ==
== 结果 ==  ✓ 6  ✗ 0
resize_rc=0 frames_assert_rc=0 review_rc=0
```

本轮原生 `team review` 05:43:20Z–05:43:32Z，机器锁排队 1s、运行 10s；`P531.md` 和 `P531-verify.log` 的当前 PASS 只覆盖本轮剩余两步。完整原件 `/var/tmp/p531b.b9ifib/`，两张实帧在 `t/teamsmith-panel-b3-pm_skills-deb708fe.3QZ86D/resize/`，`frames_assert.stdout` 保留两次同一代理行。原生记录副本经 `cmp` 一致，`sha256sum -c SHA256SUMS` 的 45 份均为 `OK`。不另跑账本扫描，不动 P530、其他两组、候选或实际 Pulse，不清理、不推送、不发布。

## D281 · P532 九项任务摘要独立复验（2026-12-14）

**九项修后行为均有通过证据，旧脚本反例也确实丢失两处名称；原生复验仍是 FAIL。** 本席位的反例核对脚本把 M16B 的来源正文写定成另一种状态，误拒了实际缺名的来源行。保留原生 FAIL 和原件；没有重跑或把它改记为 PASS。0.5.0 原完整 FAIL 不变。

- **账本先查：** 主检出 `adf72959475befee5991b79ef311e912b3dc12a1` 的任务书已改由 `git rev-parse --show-toplevel` 取得启动目录，扫描脚本与 `069c387d` 字节相同。唯一一次正式发布范围扫描返回 0：`scope=published files=3339 hits=0 names=ok user=resolved`；扫描前后主检出提交不变。回执未保存或输出本机路径、身份、名单或命中内容。
- **范围核对：** 固定检出 `beef27979a861208b14d925e2005fe50eca65471`，树 `18cc9e9daedaad748a497c968c5c5d57a27c40da`，含忽略项在内干净；相对 `069c387d` 只改摘要两脚本、`smoke.sh` 指定六段及作者报告。只读源码核对：仅 `digest` 的当前事项和来源加已有名称后缀；同一事项的事实、可复制命令、排序或提醒生成与记录未变。普通提醒不传 `--digest`，不走新增名称路径。
- **六段实际运行：** 目标 `11h/11i/21/23/25/30` 分别执行 42/15/38/21/66/41 条且全部通过。加前置 `0/0b/0c/0d/2` 共 11 段，282 通过、0 失败、3 跳过，退出 0。3 条跳过均为 `0b` 找不到 Pi 的 `dist/core/skills.js`；目标六段无跳过。§25 继承的计数反例在私有目录载入复制脚本时，两次报缺相邻 `pulse-actions.sh`（旧 `cmd-status.sh` 已用同一相对路径）；该小反例只能按实际计数输出理解，不证明复制脚本完整载入。原生总数照录；本次 P532 的 §30 缺名反例另用完整私有检出，不受该报错影响。另有两个非阻断的 Git 身份提示，原件保留，未读取或补入本机身份。

| 0.5.0 原失败坐标 | 本轮实测 |
|---|---|
| 11h L2250 / API-2 | 两份带连字符的报告都解析为 `API-2`，保留记录而不催复验；非任务 `P2-closure` 仍列在忽略说明。 |
| 11i L2284 / M43C | 草稿保留草稿标记；提交后显示报告和确切版本、不再标草稿。两种情况都没有独立交付证明，不进入 PM 当前事项。 |
| 21 L3396 / M94D | 有效的 wip 来源及报告可见，没有交付证明就不催复验；同段已裁决的报告仍被排除。 |
| 21 L3406 / M94G | wip 报告保留在报告区、不算已跳过、不成为 PM 事项；dropped 的 M94F 仍排除，并说明原因。 |
| 23 L3495 / V95A | 仍分别显示复验记录对应的版本和被验分支的新版本；有效任务书可见，单凭过期不催重验。原有未过期、分支删除及非 verify 对照通过。 |
| 25 L3594 / M98G1 | 己方已提交正本及版本可查，无额外交付证明不成为 PM 事项；草稿和 done 不计入，归属席位在跑时为 2、停跑时为 3。 |
| 30 L4034 / M16A | 修后所有 4 行均带名称，包括有前置完成证据的真实分派事项，不误写成复验。 |
| 30 L4036 / M16B | 修后所有 4 行均带名称，包括分派关系无法确认的来源行；收尾与后续建议保留。 |
| 30 L4045 / M16D | 无名任务保留代号、报告与来源，不编名；没有交付证明，不出现在 PM 当前事项也不催复验。 |

**名称反例及外层失败的区别：** 只在另一份私有 Git 副本将两份摘要脚本还原到 `069c387d`；修后 `smoke.sh` 不变，仅 `--select 30`（加自动前置）。原生输出 58 通过、4 失败、3 次同类 Pi 跳过，退出 1。L54/L56/L60/L61 全是 M16A 当前事项、M16B 来源丢名的两种断言；两行仍在，去掉名称后缀及私有路径差别，其余正文逐字一致。M16D 仍无名，报告、收尾等原有带名行正常。外层 `check.py:25` 却要求 M16B 正文为 `Board status is wip; no PM step is established`；旧、新两边实际均为 `Cannot bind the current assignment for dev`，只有名称后缀不同。失败来自这条额外核对，不是反例未触发；`evidence-comparison.txt` 只对已有日志作离线逐行对比，无重跑。

```text
$ TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --root "$MAIN" --names-file "$MAIN/.pi/team/forbidden-names.txt"
rc=0; scope=published files=3339 hits=0 names=ok user=resolved
$ TEAM_GATES='bash /var/tmp/p532.dMCnuB/gate.sh' bash skills/teamsmith/scripts/team review P532 --dir /var/tmp/p532-review-beef2797.jl73kc --branch beef27979a861208b14d925e2005fe50eca65471
$ TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --select 11h,11i,21,23,25,30 --keep </dev/null
05:50:49Z smoke_rc=0 checklist_rc=0
$ TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --select 30 --keep </dev/null  # 私有旧脚本副本
05:51:04Z smoke_rc=1 checklist_rc=1
review_rc=1
```

**BLOCKED：** P532 不凭本轮原生 FAIL 自动放行。请 PM 用固定版本的原始对比判断是否接受这份修后及反例证据；如必须取得原生 PASS，另授权只做反例外层判定补验，不需重跑六段。05:49:15Z–05:51:05Z，原生 review 持机器锁运行 105s；`P532.md`、`P532-verify.log` 与两侧原生 `sections.tsv`、stdout/stderr 及子日志均保留在 `/var/tmp/p532.dMCnuB/`。原生副本经 `cmp`，49 份 `sha256sum -c SHA256SUMS` 全为 `OK`。不做 OpenSpec 或其他段、不动面板、其他组、候选或真实 Pulse，不清理、不推送、不发布。

## D281 · P532 首轮原件离线判读（2026-12-14）

**离线判读未通过，P533 未开始。** 首轮 49 份原件的 SHA-256 全部匹配，固定检出的完整提交、Git 树和干净状态均与首轮一致。我的离线脚本在比对首轮原生记录时固定取了 8 位提交缩写 `beef2797`，原生记录实际使用 9 位 `beef27979`；两者都是同一完整提交的前缀。错误出在比较缩写长度，不是版本不同或原件校验失败。

```text
$ TEAM_GATES='<只运行 /var/tmp/p532o.pX4d06/offline.py>' bash skills/teamsmith/scripts/team review P532 --dir /var/tmp/p532-review-beef2797.jl73kc --branch beef27979a861208b14d925e2005fe50eca65471
Original evidence: 49/49 SHA-256 checks match
AssertionError: expected abbreviated HEAD beef2797; original receipt shows beef27979
05:57:13Z offline_check_rc=1; review_rc=1
```

`AssertionError` 行为首个失败的简述，逐字 traceback 在 `check.stderr`。05:57:11Z–05:57:13Z 使用原生机器锁（排队 1s、运行记为 0s）。按要求停在首个失败：本轮未读至六段清单、两份名称来源输出及 §25 限制的综合判定，未重跑账本扫描、产品检查或反例。首轮 FAIL 原件仍在 `/var/tmp/p532.dMCnuB/`；本轮新回执、副本及全部输出在 `/var/tmp/p532o.pX4d06/`，8 份校验通过。账本扫描与原完整验收结论不变。

**BLOCKED:** P532 尚无离线 PASS，按串行授权不启动 P533。若另行授权，离线核对应比较完整提交，并验证短编号为同一完整提交的前缀，不强制缩写长度。未修改原件、候选、实际 Pulse 或运行中的项目，未推送或发布。

## D281 · P532 离线核对通过（2026-12-14）

**只核已有原件，P532 九项证据完整，离线 `team review` PASS。** 从原生首轮记录取实际 `beef27979`，验证它是固定完整提交 `beef27979a861208b14d925e2005fe50eca65471` 的前缀，Git 树和 49 份原件的哈希均匹配。首轮产品复验及第一次离线失败原件全部保留；没有重跑产品、扫描或反例，也没有改变 0.5.0 的原完整 FAIL。

- 原修后清单确有六个目标段及五个前置，282 通过、0 失败、3 个 Pi 前置项跳过；旧侧只选了 §30（加四个前置），58 通过、4 失败、3 个同类跳过。四条失败只指向 M16A 当前事项和 M16B 来源两处缺名。
- 只对齐私有项目目录，M16A 的可分派事项和 M16B 的“无法确认 dev 分派关系”来源各只差名称后缀，M16B 来源尾部仍是 `.pi/team/state/dev.env`；M16D 不编名、不催复验，报告、收尾、标题兜底和跳过说明仍正常。§25 旧计数反例两次报缺相邻脚本的限制保留，不扩大证明范围。

```text
$ TEAM_GATES='<只运行 /var/tmp/p532p.DNa7tK/offline.py>' bash skills/teamsmith/scripts/team review P532 --dir /var/tmp/p532-review-beef2797.jl73kc --branch beef27979a861208b14d925e2005fe50eca65471
Original evidence: 49/49 SHA-256 checks match
Native original short HEAD beef27979 is a prefix of the verified full HEAD
PASS: saved P532 evidence only; no products, scanner or counterexample executed
offline_check_rc=0; review_rc=0
```

05:59:30Z–05:59:32Z；原生工具更新本次 `P532.md` 和 `P532-verify.log`，只代表离线核对通过。完整 stdout/stderr、命令和原生副本在 `/var/tmp/p532p.DNa7tK/`，8 份 SHA-256 校验均通过；两轮旧 FAIL 在各自目录保留。此记录单独提交后才启动 P533。不重复扫描、不清理、不推送、不发布。

## D281 · P533 四项定点复验（2026-12-14）

**已运行两项，两项原生测试均通过；正式复验 FAIL，另两项和四个反例未启动。** 我的外层核对脚本在读取已经成功的标签命令日志时假定整份文件都是有效 UTF-8；原件含无效字节序列，脚本在第 6622 字节处报 `UnicodeDecodeError` 后停下，未重试。不能据此放行 P533；0.5.0 原完整 FAIL 不变。

固定独立检出 `ed257bfa9efaa57422a264f49ab6b99796f73f89`，树 `c463a7a656d9b029acf4721aeedb0cccdecc9d49`，含忽略项在内干净；相对 `069c387d` 只改 `commands.tsv`、`key-replies.sh`、`lib/section-guard.sh`、`routes.sh`、`smoke.sh`（仅 §0f）及作者报告，未改对应规格。由非 root 执行，测试共用原生机器锁的外层顺序，使用各自的私有 HOME、tmux 和状态。

| 原完整失败 | 本轮实测与对应规则 |
|---|---|
| §0f L326：挂住记录没找到预期子进程 | **通过。** 外层 §0f 实跑 22/22，无跳过；加四个前置共 43 通过、0 失败、3 个 Pi 装载前置项跳过，退出 0。嵌套的故意卡住进程按预期退出 2；在树本身找到本轮记录的确切子 PID，直接父进程等于嵌套套件 PID，状态 `S`，命令短名 `bash`；独立快照 2 条且同一目标仍在。未记录宿主命令行、环境或无关进程。不证明树字段缺失时一定能被测试拦住，反例未运行。 |
| §51 L5688：标签叶命令帮助无法归属 | **原生测试通过，外层核对失败。** `walk control` 退出 0，219 通过、0 失败、0 跳过；走查覆盖 56 页、81 条用法、113 条旗标。保存的解析表分别含 `board label:add`、`board label:remove`；两条真命令各明确点名并拒绝未知 `--frobnicate-probe`，均返回 2（日志 L179、L182）。只读查看原件时允许替换无效显示字符以定位结果；原始字节未改。未知参数被吞的反例未运行。 |
| §51 L5705：`status`／`digest` 帮助声称写状态 | **未运行。** 没进入只读声明及两次状态变化比对。 |
| §62 L6067：关键回复净化检查退化为空输入对比 | **未运行。** 没进入面板净化与 CLI 的完整正文比对。 |

```text
$ TEAM_GATES='bash /var/tmp/p533.rPZgf7/gate.sh' bash skills/teamsmith/scripts/team review P533 --dir /var/tmp/p533-review-ed257bfa.wVGaSZ --branch ed257bfa9efaa57422a264f49ab6b99796f73f89
$ TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --select 0f --keep </dev/null
06:06:08Z fixed_tree probe_rc=0; check_rc=0
$ bash skills/teamsmith/tests/routes.sh walk control </dev/null
06:06:52Z fixed_routes probe_rc=0; check_rc=1
review_rc=1
```

**BLOCKED：** 原生记录保持 FAIL。若获新授权，已通过的正侧两项不需重跑：可从现有原始日志按字节核对路线标记，不要求整份日志可解码；之后才执行未运行的两个正侧和四个私有反例。06:05:53Z–06:06:52Z，原生执行计时 58s；`/var/tmp/p533.rPZgf7/` 保留未改的原始输出、进程证据、原生记录副本和 `result-index.txt`。30 份文件 SHA-256 校验均通过。未跑账本扫描、OpenSpec、全量或其他组选段，未改候选、真实 Pulse，未清理或发布。

## D281 · P533 首轮标签原件按字节核对（2026-12-14）

**标签原件核实无误，但本轮正式复验 FAIL，两个未跑正侧和四个反例仍未启动。** 本轮校验了首轮 30 份文件并确认原生 FAIL 绑定同一完整提交与 Git 树。直接按字节读取原标签日志的 24,059 字节：第 179、182 行确证 `add` 和 `remove` 分别返回 2、明确拒绝未知参数，结果为 219 通过、0 失败、0 跳过；原解析表也同时登记两条命令。没有改写或重新生成原标签日志。

本席位把多余的裸 `PY` 留在离线脚本第 38 行。证据核对和输出都已经完成，执行到最后这一行时遇到 `NameError` 并退出 1；不是标签命令或原件失败。按首失败停止，私有目录只建立了原件核对子目录，没有 `fixed/` 或 `variant/`，因此帮助声明、净化正侧及四个反例全未执行。

```text
$ TEAM_GATES='bash /var/tmp/p533b.oRxu3u/gate.sh' bash skills/teamsmith/scripts/team review P533 --dir /var/tmp/p533-review-ed257bfa.wVGaSZ --branch ed257bfa9efaa57422a264f49ab6b99796f73f89
30/30 original files verified without modification
original route stdout:179 … board label add … rc=2
original route stdout:182 … board label remove … rc=2
NameError: name 'PY' is not defined
06:12:35Z read_prior_routes check_rc=1 expected=0; review_rc=1
```

**BLOCKED：** 06:12:33Z–06:12:35Z 的原生记录保持 FAIL，首轮失败原件仍在 `/var/tmp/p533.rPZgf7/`。本轮 `/var/tmp/p533b.oRxu3u/` 保留实际命令、stdout/stderr 和原生记录副本，14 份 SHA-256 校验通过。后续另有授权才补未运行项，不必再跑 §0f 或标签正侧，也无需再执行已完成的标签原件比对。不重试，不改产品、测试或实际 Pulse，不扫账本或重跑全量，不推送或发布。

## D281 · P533 剩余两项与四个反例通过（2026-12-14）

**P533 四项修复均有实测通过证据，四个私有反例都被对应检查发现；本轮原生复验 PASS。** 本轮从 `fixed_help` 开始，只做两个未跑正侧和四个反例。卡住进程和标签正侧使用首轮已接收的原件，没有重跑；没有运行 `previous.py` 或再核旧标签。两轮正式失败原件以及 0.5.0 原完整 FAIL 均保留。

| 0.5.0 原失败 | 正侧实测 | 本轮独立私有反例 |
|---|---|---|
| §0f L326：卡住时的进程记录 | 首轮 §0f 22/22；按确切子 PID 验证父 PID、状态 `S` 与短名 `bash`。 | 只去掉目标在**进程树**中的短名，保留同一 PID、父 PID、`S`，快照仍有 `bash`。§0f 明确报树缺短名，合计 42 通过、1 项预期失败、3 个 Pi 前置项跳过，退出 1。只核本次自造进程，未保存宿主命令行或环境。 |
| §51 L5688：标签叶命令无法归属 | 首轮走查 219/219；`add` 和 `remove` 分别点名并拒绝未知参数，均为 rc=2。 | 只让 `remove` 忽略测试未知旗标。它因缺业务参数仍返回 2，但不再点名该旗标，检查明确报 `remove` 吞掉未知参数；`add` 照常拒绝。218 通过、1 项预期失败，退出 1。 |
| §51 L5705：帮助把只读命令声明为写状态 | 本轮 7/7，无跳过：`status` 和 `digest` 均返回 0，运行前后状态指纹不变，第二次仍返回 0 且逐字节不变。 | 仅把两条帮助声明还原为写状态并声称触及 `state`。两命令仍未改变状态，分别报这两项声明不符。5 通过、4 项预期失败，退出 1。 |
| §62 L6067：关键回复净化误测 | 本轮 31/31，无跳过：面板实际使用的净化函数和真实 CLI 使用同一输入，各自与预期的四行完整正文相等，控制字符去除，前后可见字样保留。 | 只从面板模块的去除规则漏掉 U+200B；报错显示它留在 `green` 和 `after-visible` 之间。CLI 的独立实现输出与正侧的完整预期正文相同。30 通过、1 项预期失败，退出 1。 |

固定独立检出 `ed257bfa9efaa57422a264f49ab6b99796f73f89` / 树 `c463a7a656d9b029acf4721aeedb0cccdecc9d49` 前后干净。四个反例在私有 Git 仓库的四个分立检出，每个相对同一固定提交仅一份文件不同：`lib/section-guard.sh`、`task-labels.mjs`、`commands.tsv`、`text-sanitize.mjs`。对应规格的进程关系、真实解析、只读声明与完整安全正文均有实测；未验证无关场景。

```text
$ TEAM_GATES='bash /var/tmp/p533c.6PRcjm/gate.sh' bash skills/teamsmith/scripts/team review P533 --dir /var/tmp/p533-review-ed257bfa.wVGaSZ --branch ed257bfa9efaa57422a264f49ab6b99796f73f89
$ TEAM_HELP_SURFACE_ONLY='status digest' bash skills/teamsmith/tests/help-surface.sh --select claims  # 正侧 rc=0；旧声明反例 rc=1
$ bash skills/teamsmith/tests/key-replies.sh --select paths  # 正侧 rc=0；只改面板净化反例 rc=1
$ TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --select 0f --keep  # 只跑缺短名反例 rc=1
$ bash skills/teamsmith/tests/routes.sh walk control  # 只跑吞旗标反例 rc=1
review_rc=0
```

06:15:28Z–06:16:50Z；机器锁下原生执行 80s。`/var/tmp/p533c.6PRcjm/` 保留完整命令、stdout/stderr、独立 Git 变异、原生记录副本与四份失败索引；正反面双方的 JSON 显示和私有进程树原件均可核回。原生副本经 `cmp` 一致，77 份 SHA-256 校验通过。`P533.md` 和 `P533-verify.log` 的当前 PASS 只覆盖本轮；两轮旧 FAIL 仍分别在原私有目录。没跑账本扫描、OpenSpec、完整验收、其他组或其他已有步骤；不改候选、不操作实际 Pulse、不清理、不推送或发布。

## D282 · 0.5.0 修订候选完整独立复验通过（2026-12-14）

**修订候选 `0ff894545827606dc843080500f3737ae8f7139b` 的一次完整产品复验通过。** OpenSpec 普通校验 20 项通过、0 项失败；产品检查跑完与首轮相同的 140 段，5,235 条通过、0 条失败、23 条按原规则跳过。首次候选 `a3490000` 的失败结论和原件不变；本结论只对修订候选及下述覆盖范围有效，不等同发布完成。

### 核对版本和范围

- 独立检出 `/var/tmp/rel050-review-rc2.1Z75hN` 与宿主私有完整克隆 `/var/tmp/rel050-rc2.H7zljx/source` 前后均干净，完整提交与树 `f6fdf2206fc42bd269a3f698606fa2b6daf9af4d` 一致。容器先从正式检出用同一启动器做一次仅核身份的短检查：日志可写、SHA/树匹配、Podman 退出 0，未执行产品检查。正式运行前后的工具与版本回执逐字一致。
- 在私有 Git 索引从 `a3490000` 依次套用 P531、P532、P533 相对 `069c387d` 的产品补丁，结果与候选 `skills/teamsmith` 逐字节一致。相对旧候选只动批准的 10 个产品文件及 `docs/team/`；`common.sh` 保留 0.5.0 和坏看板处理，`smoke.sh` 同时保留 §0f 与摘要六段修复，`ci/` 未变。未修改任何检出或冻结引用。

### 实际执行与结果

沿用专用镜像 `fb55302168c01d2e50308c69a69d55285b90b2e6fa2594ac6cc1a3290c7153ce`，实际 Pi 1.8.0、OpenSpec 1.16.0。未重建、未拉取。外层原生复验锁排队 1s、执行 5,993s，固定检出之外只挂只读私有源码和新的可写证据目录；无网络、无真实 HOME、会话或凭据。正式容器 06:41:57Z–08:21:49Z，原生复验于 08:21:50Z 收口。

```text
$ TEAM_GATES='bash /run/host/var/tmp/rel050-rc2.H7zljx/v219-rc2.0lwmUW/gate.sh full' TEAM_REVIEW_TIMEOUT=14400 bash skills/teamsmith/scripts/team review P530 --dir /var/tmp/rel050-review-rc2.1Z75hN --branch 0ff894545827606dc843080500f3737ae8f7139b
$ openspec validate --all
Totals: 20 passed, 0 failed (20 items)
openspec_rc=0 at=2026-12-14T06:41:57Z
$ TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep </dev/null
账本自查： 140 段收口 · 增量 ✓5235 ✗0 SKIP23 ｜ 结果行 ✓5235 ✗0 —— 一致
smoke_rc=0 at=2026-12-14T08:21:49Z
container_shell_rc=0; podman_rc=0; review_rc=0
```

实际 `sections.tsv` 的 140 个编号、名称和顺序均与旧候选完整运行一致，从 `0 · 临时仓库` 到 `15 · 完成`，不是选段、切片或 FAST。首轮 20 条失败所在的 §0f、§11h、§11i、§21、§23、§25、§27、§30、§38、§51、§62 均执行且无失败或跳过。

23 条跳过：6 条测试机制自检（§0e、§36、§38m、§40、§51m、§61b），2 条依赖调用方已在 tmux 内的敲门场景，10 条未安装到裸检出的 OpenSpec 命令或技能，1 条面板包重建因禁网无法取依赖，1 条内部打包证据路径缺失，1 条容器内无嵌套 Podman，1 条未装本地名称禁用表，1 条裸检出没有测试机制绿记录。**Ledger ban**：容器正式发布范围扫描 `files=3316 hits=0 names=missing user=resolved`，名称名单那一项不是通过；没有另跑主检出扫描。未运行 strict、测试机制专门套件、真实外部模型或 npm 安装与发布，不以性能读数作通过依据。

### 原件与交接

`/var/tmp/rel050-rc2.H7zljx/v219-rc2.0lwmUW/`（本席位经 `/run/host/var/tmp/...`）保留完整 6,311 行 `container.log`、身份和各阶段退出凭证、`t/teamsmith-smoke-work-0c9a453f.uSeNlW/sections.tsv` 和私有子日志、`skip-index.tsv` 以及仅有表头的 `failure-index.tsv`。原生 `P530.md`、`P530-verify.log` 副本经 `cmp` 一致；`sha256sum -c SHA256SUMS` 29 份全部通过。首轮及中间复验原件保留，未重跑或清理；未向远端写入、打标签、发布或操作真实 PM/Pulse。
