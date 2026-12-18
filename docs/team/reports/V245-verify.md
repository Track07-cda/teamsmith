# V245 · 0.5.1 产品检查与定点补验

**RC2 `5ed9bb6c` 一次完整产品检查 PASS。** `V245-rc2-product` 跑完 140 段，5,489 项通过、0 项失败、23 项跳过。第 62 段真实 Pi 子组 25/25，未跳过；包括之前缺临时目录的配置对照。普通 OpenSpec 20/20。结论仅适用于此修订候选的完整产品检查，不含独立自检、安装、打包或发布。

## 06:53 UTC · RC2 性能参考已取得（一次）

`V245-rc2-perf` 使用 `5ed9bb6c78cff0cf04dd011a4f80eb44d7c34dda`、树 `f770d79db1262c5747f74e147fb9929741469ece`。`reading.log` 明确为参考镜像，没有阈值或合格判定。按原采样值排序复核三项中位数：

| 项目 | 原始读数 | 中位数 |
|---|---|---:|
| 交互首帧，3 次独立启动 | 1976、1981、1976 ms | 1976 ms |
| 帧装配，5 次 | 652、574、593、520、555 ms | 574 ms |
| 稳态窗格 CPU，6 秒三等分 | 0.50%、0.00%、0.50% | 0.50% |

窗格整窗 0.330%；进程树为另一口径：GNU time 给出 user 6.24 s、sys 3.10 s、elapsed 16.08 s，(6.24+3.10)/16.08 = 58.085%。该文件另有被测控制台退出 143，与 `panel-cpu.sh:271–280` 采样后向窗格进程发 TERM 取汇总相符，不是性能命令退出码。环境自述为 32 逻辑核、CPU 配额 `max 100000`，1 分钟负载最初 6.63，面板采样前后 7.38 / 7.52，Node v24.22.1、tmux 3.7b。

```text
$ bash "$P/launch.sh"
$ bash skills/teamsmith/tests/perf.sh --in-container --tree /work </dev/null
2026-12-18T06:53:48Z stage=identity
2026-12-18T06:53:49Z stage=performance
2026-12-18T06:54:17Z performance_rc=0
2026-12-18T06:54:17Z stage=post
2026-12-18T06:54:17Z post_rc=0
2026-12-18T06:54:17Z stage=post container_rc=0
finished=2026-12-18T06:54:17Z podman_rc=0
source_after_rc=0
```

`perf.receipt`、`container.log`：已审五份输入未变；固定镜像 `81b6caa977d046d202115178751b059ccd1696b4fa188084bb5287a63fc5466c`，自带身份信号与镜像标志前后均确认，私有 PID、仅 lo、只读源码和两处私有磁盘临时目录不变。`reading.log:1` 报使用私有性能锁；结束后两文件保留、无 holder、无套件锁文件、无额外存活进程。前后两份检出均干净，后台作业退出 0。未回退宿主、重试、运行其他测试、安装或发布。

原件位置私信 PM。`sha256sum --quiet -c perf.sha256` 11 份一致；清单 SHA-256 `3fbcbf32177b442fd62f55761a8f47d25f92dec525999c614c28fb4a617f1a48`，`reading.log` `2187a394abf3c125388f5ebd6e1b03d77dbac0788ceac8e2dc39b8347bf41dc3`，`container.log` `cacfdc6ec5c05cacd9836f1af6c17db8038f8fb0b5955cda9a324daffaf0c9a3`。

## 06:47 UTC 续项 · 历史有效，三个命令报错均不改变判定

**P410：本项目最近的 GREEN 满足候选的历史条件，不是 RC2 自检实跑。** 按 `smoke.sh:1005–1016,1035–1041,27489–27569` 只读比对：Git 公共目录的父级就是记录第 3 列，`history.tsv` 末条本项目 GREEN 在第 13 行，按时间和 verdict 再取首条也是同一行。实际代码要 **7 列**（旧注释仍写 6），第 4 列准确指向本项目原生 `2026-12-15T01-37-50Z.log`。UTC 12 月 18 日 06:50:03 距记录 3 天 5:12:13，整除 86400 为 3，满足 ≤7；恰满七天为 12 月 22 日 01:37:50，实际整天算法自 12 月 23 日 01:37:50 起为 8。判据 `c715864b` 与 `git log -1 --format=%h <版本> -- skills/teamsmith/tests/meta-suite.sh` 在旧快照、dev 和 RC2 一致；代码检查出处可读，并不要求相等。

- `history.tsv` SHA-256 `3a455f57f8a0453304913dbf854e07c0634e40aef4828fb8a686d34017be331f`，日志 `9ed2c1307a4eef7826790bf79dcea98d2ba60187ff737d8919ac8dd256e1857d`，与 V220 已存副本逐字节相同。`REL-0.5.0/meta-node-rc4/SHA256SUMS` 摘要 `9af1d0a4686c7bdb613924c8ad0fc8a69b87dc7e9486d3b0435ed4b8321efd56`，11 项 `sha256sum --quiet -c` 全部匹配，原始后台回执及保留根 7 份原件也按名核对一致。
- 原生日志 L1、10、21、334、342、344：实际快照 **`e4173995`**、`no_lock=1`、退出 0、GREEN，2470 秒，去颜色后按 L27561 的收口规则正好 10 行，与第 5、6 列相符。前置 0/0b/0c/0d 加 0e/36/38m/40/51m/61b 共 217 过、0 败、3 跳；L90/92/104 均为 36 的真树、表副本、变体树缺本机生成的 `.pi/skills`。51m 仍按 V220 的页面样本替代说明理解，不把旧版直接走查计入；L323 是当时的 31 个变异按名检出及还原。RC2 的 `product.log:6537` 仍记跳过，未改写历史、未自检。

**三处均因反引号被 Bash 当成命令替换。** `dee1e969` 日志 L1338、1756、2691 也有同样的诊断。没有据此删除错误或修改代码。

| RC2 `product.log` / `smoke.sh` | 实际影响 |
|---|---|
| 1342 / 4804 | 未引用结束符的 here-document 展开了注释中的 `--session-id`。保留的 `fake-bin/fake-agent.sh:4,8` 仅注释缺词，实际 `case` 仍解析该参数。L1343–1357 会话号、提交、报告及通知皆通过。 |
| 1760 / 6457 | `dev:` 仅从断言名称消失。`assert_eq` L1164 比第 2、3 参数；匹配式仍为 `^    · dev: `，重新统计 `m31-wt-mut.log` 为 0 条，符合期望。L1758–1762 仍检出主记录，变异后工作树记录为零。 |
| 2695 / 10208 | `Changelog:` 仅从说明末尾消失。L1162 `assert_has_echo` 比前两参；`m45-frames/draft-top.txt:4` 保留 `Changelog: https://x`，L10208 的独立期望仍含 `Changelog:https://x` 和边框。L2694–2696 实际框内容通过。 |

### 参考性能 · 只准备，未启动容器

独立新目录 `$P` 的 `scripts.sha256` 摘要 `784910dec98aca5af709ffad1c30314aa33bcbe4c48ce70566e8429a3f48f872`，五份文件核对一致，仅静态解析脚本。待审命令：从 verify 工作树一次 `bash "$P/launch.sh"`。同一 `5ed9bb6c` 两份源码、同一镜像 `81b6caa977d046d202115178751b059ccd1696b4fa188084bb5287a63fc5466c`，仅挂只读 `/work` 和全新私有盘目录 `/e`、`/tmp`、`/var/tmp`，不挂原现场。`--pull=never --rm --pid=private --network=none --http-proxy=false --userns=keep-id --cgroups=enabled`，不分配终端，私有 HOME、XDG、`TMUX_TMPDIR=/e/m`。`TEAM_PERF_LOCK=/e/t/teamsmith-perf.lock` 与 `/e/t/teamsmith-smoke.lock` 分开，后者仅供原脚本检查本地是否占用；不传已持锁、禁用锁或镜像身份变量。

`ci/Containerfile:45,59,181–182` 安装 GNU time 并由镜像自带标志及环境信号。运行时须复核信号、标志内容且不是挂载点、实际 Git 身份及私有进程空间后，才执行 `bash skills/teamsmith/tests/perf.sh --in-container --tree /work </dev/null`，不允许宿主回退。保留 `reading.log`、`container.log`、`perf.receipt`、`perf.stages` 和前后源码记录；原始退出码与收尾分开。按 `perf.sh:436–472` 即使退出 0 也要逐项看首帧、帧装配、稳态 CPU 数字与环境，缺项不补造，退出 3 不给读数结论。此步未实际读数、未运行其他测试或 ledger ban。

## 05:22–06:43 UTC · 本次实际执行

`release/0.5.1-rc2`、两处源码及原生 `docs/team/reviews/P566.md` 均指 `5ed9bb6c78cff0cf04dd011a4f80eb44d7c34dda`，树 `f770d79db1262c5747f74e147fb9929741469ece`。同一已核 `$D` 清单、入口、镜像及设备不变，起跑前可用 17,878,294,528 B；原生两输出位置事前均空。`source-{before,after}-review.log:3,6,263–264` 两份检出含忽略项均干净；对 `efeb122f` 实际 26 文件，15 份产品内容及 11 份账本。原生概览的 20 文件来自 `cmd-review.sh:1609` 的 `dev...HEAD`，该检出共同基点 `2f6b5f1c` 已含其中 6 份账本；两者产品清单一致。相对首轮 `dee1e969` 为 7 份修订与 4 份作者报告。

```text
$ bash "$D/run.sh"  # 仅一次，实际展开：
$ TMPDIR="$D/outer" TEAM_SMOKE_LOCK="$D/outer/teamsmith-smoke.lock" TEAM_GATES="bash $D/gate.sh full" TEAM_REVIEW_TIMEOUT=14400 bash "$fixed/skills/teamsmith/scripts/team" review P566 --dir "$fixed" --branch 5ed9bb6c78cff0cf04dd011a4f80eb44d7c34dda </dev/null
$ openspec validate --all
Totals: 20 passed, 0 failed (20 items)
$ TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep </dev/null
账本自查： 140 段收口 · 增量 ✓5489 ✗0 SKIP23 ｜ 结果行 ✓5489 ✗0 —— 一致
== 结果 ==  ✓ 5489  ✗ 0
2026-12-18T06:43:27Z smoke_rc=0
2026-12-18T06:43:27Z raw_rc=0
2026-12-18T06:43:27Z post_rc=0
2026-12-18T06:43:27Z stage=post container_rc=0
finished=2026-12-18T06:43:27Z podman_rc=0
finished=2026-12-18T06:43:28Z review_rc=0
source_after_rc=0
```

- `P566.md:3–17`：verify，queued=0s、ran=4847s、PASS。`review.receipt` 05:22:39–06:43:28；`full.stages` 05:22:40 环境及 OpenSpec，05:22:41 `openspec_rc=0`（223 条 WARNING，未跑 strict），产品 05:22:41–06:43:27，共 4,846 秒。后台任务退出 0，耗时 4,889.6 秒，含前后准备，不作性能判断。
- `product.log:1–33,284,6559–6598`：镜像 `81b6caa977d0…`、私有 PID 与网络仅 lo，命名空间前后相同，`/work` 只读，工具版本及 Pi 散列与准备记录一致。外层专用 `outer`，内层 PID 90 持本次 `/e/t/.teamsmith-smoke.lock.machine`，结束后内外锁文件保留，未留持有记录。容器起始仅 1、8，结束 1 与检查进程 3139370、3139374，`live extras requiring review []`；`review.stderr` 空，未重跑或清理。
- 原 5 项本轮实际通过：`product.log:2382,2384,4103,4496–4497,5302`。33 子计数 331/0/0；34 P545⑤ 四条见 4979–4982。第 62 段 587 秒，6301、6331 与 `p234-key-replies.log:297–299,448–474,483`：十二组 217/0/0，解析与来源子项 147/0，真实 Pi 25/0，两份子日志逐字节包含于父日志。`h/.cache/P396/pi-1797575611239/` 保留真实 Pi 与本地模拟模型的记录：排队、续答、重试、工具、整轮取消均执行；`config-flip.log` 正好在 `reply-capture-real.mjs:326` 报 `stale !== ready`，`config-control.log` 正常版 1/0。不是漏跑，也不是新的一次外部真实模型调用。

### 23 项跳过与原件

- `TEAM_META=0` 跳过 6 个自检段 0e、36、38m、40、51m、61b（329、5306、5367、5378、5950、6287）。
- 2819–2820 非交互 tmux 外层不测两次敲门；3333–3342 一次性检出没有本机生成的 5 个 OpenSpec 命令和 5 个技能。
- 3664 断网下载 `chalk@5.6.2` 被拒，未重建面板包；4102 无历史报告包豁免路径；4111 无嵌套容器运行时；6272 缺私有禁令名单；6537 不含本地团队自检通过记录。Ledger ban 未单独执行，60 段 18 过、1 跳，不将名单跳过算通过。

`product-index.txt` 列出本次实际行号；140 段逐段增量独立求和与总数一致，序号、进度与 `sections.tsv` 一致。生成索引时严格 UTF-8 读取在 3319–3320 的不完整行尾字节失败，改用保留原字节的读取；最初将 ticks 等同断言数也不成立（`section-guard.sh:233` 等待也计），因此核对两份进度相等而独立汇总断言。仅解析原件，未修改日志或重跑测试。`(cd "$D" && sha256sum --quiet -c product.sha256)` 23 份全部匹配。SHA-256：

```text
29c047c1b91da183cefac6902e90c12742d2a4e1d2242de28d831b7936c0ede7  product.sha256
4031bee335c436004efc19dd1adb344230ddd317a4a6398094eaf8371cb529ee  product-index.txt
618e9f194ca0785ceb2c3504a5d48b0cae5d61516c55e424afd01947bb7763f9  product.log
6380c90382eab3e7264d10ff219533da32befdbe4b8d6041a2e67e5cfd26116b  p234-key-replies.log
19fe326596e26d8b098aa6d3ac480b298ff36a01f3349034e59af9b5d6f39a03  P566.md
7ea895f73205d5d7661eabccd3c8188195a8332b5a1a8673c4238a9e06fd2f61  P566-verify.log
```

## 此前各轮记录（保留当时结论）

**05:18 UTC · RC2 完整检查环境已就绪，未启动正式检查。** `release/0.5.1-rc2` 与已补验版本同为 `5ed9bb6c78cff0cf04dd011a4f80eb44d7c34dda`，树 `f770d79db1262c5747f74e147fb9929741469ece`。待 PM 保留原 P566 记录并腾出两个输出路径、核定命令后才可启动。原失败与四项补验原件均未改动。

### 本次仅核环境

新专用目录 `$D` 及固定独立检出 `$fixed` 私信 PM。执行 `bash "$D/source.sh"`、`bash "$D/outer.sh" prepare`、五份脚本 `bash -n`、清单核对和一次 `V245-rc2-identity`：

```text
$ (cd "$fixed" && bash "$D/gate.sh" identity)
visible pid numbers [1, 8] shell pid 1
git clean including ignored=yes
P396_PI=/usr/local/bin/pi executable=yes resolved=/usr/local/lib/node_modules/@earendil-works/pi-coding-agent/dist/bundle/cli.js
pi_rc=0 actual=1.10.0
suite=/e/t/teamsmith-smoke.lock companion=/e/t/.teamsmith-smoke.lock.machine
2026-12-18T05:20:12Z stage=identity container_rc=0
finished=2026-12-18T05:20:12Z podman_rc=0
```

- `source.log`：两份 detached 源码干净，基准 `1aa63294`，从 `efeb122f` 起的 26 文件逐个等于候选（8 份原发布内容、7 份修订、11 份账本）。`outer.log` 仅解析本仓项目锁和 `$D/outer` 私有双锁，未取锁；启动环境核对前后分别可用 17,896,906,752 / 17,893,363,712 B。
- `identity.receipt`、`identity.log`：从 verify 工作树启动，调用目录为固定独立检出，宿主调用回到 verify 的同一物理地址；镜像 `81b6caa977d046d202115178751b059ccd1696b4fa188084bb5287a63fc5466c` 不拉取，私有 PID，仅 lo。容器工作目录 `/work` 只读，inode 447747434，独立 `/e` 447796273。临时 HOME、XDG、终端目录和内层锁均在 `/e`。tmux 3.7b、Node 24.22.1、npm 11.19.1、Bun 1.3.14、OpenSpec 1.16.0、Python 3.13.5、flock 2.41.5。
- `smoke.sh:27064` 调 `key-replies.sh --all`，后者 1608–1615 默认找私有 HOME 下的 `.bun/bin/pi`，缺失会跳过。现显式传 `P396_PI=/usr/local/bin/pi`，与 PATH 命令同一可执行文件，SHA-256 `e79626f2dd6f94aa45d30f3fa63cd84319a6eefcd150b353cfaf274366926774`。V243 的配置对照曾因 `cmd-config.sh:972` 直接向 `/tmp` 写诊断而失败；现 `/tmp`、`/var/tmp` 为独立私有磁盘挂载 447796274、447796275，均可写可进入，环境核对后两目录仍空。只是满足运行前提，正式结果需核第 62 段子日志 `p234-key-replies.log`，不能据版本号算真实 Pi 项已跑。
- `driver.diff` 对比最初驱动：更换候选、地址、inode 与增量断言；补 Pi 与两个临时目录核对；环境与正式容器分别写 `identity.namespaces`、`full.namespaces`，不共用一次性文件；产品返回无论成败均先留 `raw_rc`，再核环境、额外进程和锁记录并单列 `post_rc`，优先返回原始失败。外层再核两处源码，单列 `review_rc`、`source_after_rc`。`identity` 在产品命令前退出；`full.namespaces`、`full.stages`、`product.log`、`product.receipt`、`review.receipt` 均未创建。

SHA-256：`driver.diff` `cf63092fcfa92c802ef3013a56f32b1fc4c650474b284cf261a3116db625a554`；`scripts.sha256` `fca52a00ea83a91ca78400703c1c6c722c37fc2cfcd433a4f1d1eebe3eea4c3d`（7 份前后核对通过）；`identity.log` `b66c04f40f1284d3521f918d9ded1ecc5864e43045eba59d7930228083a0dc68`；`identity.receipt` `a4d99fd8b7c7b3fa3404322bb42aa428bb52641f92c1a32c1f322941cc0a2ae3`。

### 待审命令（未执行）

只从 verify 工作树一次 `bash "$D/run.sh"`。其 `outer.sh` 正式模式检查 `P566.md`、`P566-verify.log` 路径未占用，否则在 review 前停止。`TEAM_REVIEW_TIMEOUT=14400`、`TMPDIR=$D/outer`、`TEAM_SMOKE_LOCK=$D/outer/teamsmith-smoke.lock`、`TEAM_GATES="bash $D/gate.sh full"`，调用 `bash "$fixed/skills/teamsmith/scripts/team" review P566 --dir "$fixed" --branch 5ed9bb6c78cff0cf04dd011a4f80eb44d7c34dda </dev/null`。容器内 `openspec validate --all` 成功才执行 `TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep </dev/null`，无选段或切片。本步未跑上述命令、ledger ban、其他测试或发布。

## 以下为 RC2 完整检查之前的修订验证

**独立结论：P567–570 在 `5ed9bb6c` 上的定点补验全部通过。** 首轮 `dee1e969` 的 5 项失败均已逐条转为通过；另外发现的性能记录错认也已用真实的原版、修订版脚本分别复现和排除。**这不是修订版的完整发布检查通过。**

| 修订 | 验收依据 |
|---|---|
| P567 通过 | 14b 三份指引只明确容器选项归属，原文、合法对照与违规反例共 26 项通过。 |
| P568 通过 | 31 仍扫描全部 196 条命令；另跑 dispatch，7 个实际目标逐次关闭、最后一次确实无目标，PM 窗口未动，89 项通过。 |
| P569 通过 | 33 子结果 331/0/0，123 个键双向相符，三个环境变量保留。两次更正与真实新旧取锁、继承和识别一致；34 的旧版命令和独立单文件占用对照已实际运行。 |
| P570 通过 | 35 三项检查与 34 的 P545⑤ 四条均通过；下表实际写入从 `suite` 变为 `perf`，同一读取代码不再把性能锁当成套件锁。 |

范围：修订版只跑下列 9 段（257 过、2 跳，未跑 132 段详列于下）、单独 dispatch 和两次记录对照。原完整 FAIL 与跳过项仍按原件记录。没有在修订版重跑完整产品套件、OpenSpec、ledger ban、真实 PM、团队自检、打包安装或发布检查；未验证合入后的版本、推送、打标签或发布。未进行性能测量。后续交 PM 核定，不把两次运行拼成同一版本的全量结果。

## 05:14 UTC · 真实 perf 记录对照

`$plan` 指本次私有对照目录。两次均先核清单 `c74266db…` 及七份文件、绑定 `f5fa3c39…`、对应两份干净源码、输出路径未占用及磁盘（原/新可用 17,930,547,200 / 17,931,632,640 B）。分别用 `team_bg_run` 启动 `bash "$plan/launch.sh" perf-old` 与 `bash "$plan/launch.sh" perf-new`，收取并审完前者才启动后者。原件在 `$plan/outputs/`，两次独立 `podman run --rm --pid=private --network=none`，镜像 `81b6caa977d0…`，只读挂载对应源码。两次容器内部均执行：

```text
BASH_ENV=/e/perf-env.bash TEAM_PERF_LOCK=/e/t/role.lock bash /work/skills/teamsmith/tests/perf.sh --host --tree /e/empty </dev/null
writer=70 reentry=123 claimed=70 BASH_ENV=unset
  · 性能锁：互斥在伴生锁 /e/t/.role.lock.machine（发布路径 /e/t/role.lock 是兼容声明；两把都永不 unlink）
perf: 搭建失败 —— 树里没有面板 bundle（/e/empty/skills/teamsmith/scripts/panel/panel.js）（exit 3）
```

| 原件及字段 | `perf-old/evidence.zcrluw` | `perf-new/evidence.qiX57K` |
|---|---|---|
| `stages` UTC，源码 | 05:15:13–15，`dee1e969` | 05:15:38–39，`5ed9bb6c` |
| 私有 `/e` / 空树 inode | 447789666 / 447789677 | 447790298 / 447790309 |
| `output/holder`，`cmd=perf.sh pid=70` | `start=35601591 role=suite` | `start=35604014 role=perf` |
| `output/observation` 父 FD 8 / 9 均为 FLOCK WRITE | `32:447789833` / `32:447789834` | `32:447790461` / `32:447790462` |
| `role` / `managed` / `proof` / `proof.rc` | `suite`；后两份均为 `suite 70 9 /e/t/.role.lock.machine 32:447789834`；0 | `perf`；后两份均空；1 |
| `sha256.txt` 的 SHA-256 | `ddc936077e5f3d53b97c57bd365bdc72fa7c744c0355f2996a4877fb667a919f` | `a9df2bfbe66d5233be9d5ddc034f52f25e31d9c88420497830df9fa7afe53a28` |
| `output/holder` 的 SHA-256 | `d7c44c274f891d4dd33e9a41e1f2255c08692c97bebf3a7bb5c5d865c8999297` | `aff6ee041a3e05ed8915de03daeb78f8997d0857841e796eacbd5c1ef53374b0` |

两个 PID 数字相同，但启动刻度、文件身份与执行时段不同。`perf-env.bash` 在脚本二次进入时立即清除 `BASH_ENV`；实际 PPID、父进程声明和首入 PID 三者一致，启动刻度与 `/proc` 一致、子进程无 8/9、FD 9 与记录和声明的文件身份相同、读取前后记录不变才会得到 `observer complete` 和 `observation.rc=0`。原库 `gate-lock.sh` 两次都是 `0d94e4a1…`，上述结果来自原库直接读取父脚本真记录，而非手造样本。`perf.out` 各只有一行性能锁提示，`perf.err` 仅具名缺包，子脚本认领后未报认领失败。按 `perf.sh:486–495` 两次都在实际测量及套件锁探测前停止。

两次 `raw_rc=3` 是设计的空树搭建失败，**不是脚本退出 0**。`pre_rc/post_rc/assessment_rc/container_rc/podman_rc/source_after_rc/launcher_rc` 各为 0。两次前后工具、只读源码与命名空间未变，网络仅 lo；`after` 均无额外存活进程。各自空树仍空，私有性能锁文件均按原 inode 留存、原位置不再有 holder，未产生套件锁文件；无共享锁及旧证据挂载。

**05:11 UTC 单独 dispatch 通过。** `5ed9bb6c` 的 8 次清理均按预期：7 次只关目标窗口，末次本来没有目标。私有 PM 窗口始终相同，后续 45 项 `publication-*` 全过。未执行两版 perf、其他分组或发布。

## 独立 dispatch · V245-dispatch051

计划清单 `c74266db…`、7 个文件、绑定 `f5fa3c39…` 核对一致；启动前磁盘可用 17,890,037,760 B，新建 `outputs/dispatch/evidence.9U88xK`。两处独立副本执行前后均为 `5ed9bb6c78cff0cf04dd011a4f80eb44d7c34dda` / `f770d79db1262c5747f74e147fb9929741469ece`，干净。命令及回执：

```text
$ bash "$plan/launch.sh" dispatch
$ BASH_ENV=/e/dispatch-env.bash TEAM_ROUTING_EVIDENCE=/e/routing bash skills/teamsmith/tests/task-model-routing.sh --select dispatch </dev/null
PASS publication-continuation-refused
PASS publication-continuation-named
PASS publication-policy-restored
RESULT pass=89 fail=0 selected=dispatch
2026-12-18T05:11:56Z stage=pre pre_rc=0
2026-12-18T05:12:28Z stage=command raw_rc=0
2026-12-18T05:12:29Z post_rc=0
2026-12-18T05:12:29Z assessment_rc=0
2026-12-18T05:12:29Z stage=complete container_rc=0
```

逐项读 `output/order`、`call.<编号>.*`、`dispatch.out`、`routing/.../bin/tmux` 和 `argv-jsonl`。原包装走 `/usr/local/bin/tmux -L routing-69-19832`，8 次都是 `kill-window -t routing-fixture:dev`，同一私有 socket、服务 PID 5182。调用栈均从入口 452 经下列 `model-routing-roles.sh` 行到清理函数 352，位于专用终端准备与核验 338–344 之后。16 次列窗退出均为 0，pm 始终是窗口 0、窗格 0、PID 5183；每次操作后只剩 pm。

| 调用编号 / 来源行 | `dispatch.out` 启动行 | dev 窗口/窗格 / PID | 返回 / 实收参数 |
|---|---:|---|---|
| 5543 / 245 | 440 | 1/1 / 5245 | 0，完整，strong:high |
| 6887 / 250 | 461 | 2/2 / 6746 | 0，完整，deep/model:high |
| 8597 / 291 | 547 | 3/3 / 8454 | 0，builtin 完整 |
| 10644 / 291 | 632 | 4/4 / 10501 | 0，all-bound 完整 |
| 12674 / 291 | 718 | 5/5 / 12530 | 0，仅 model |
| 14695 / 291 | 805 | 6/6 / 14551 | 0，只有 --ask，无身份参数 |
| 16113 / 298 | 821 | 7/7 / 15948 | 0，只有 --ask，无身份参数 |
| 16707 / 304 | 无 | 操作前后均无目标 | 1，`can't find window: dev`，无第 8 次启动 |

7 个 PID 逐个对应 `proof=spawn`，前 7 次关闭 stderr 均空。录参中实际交付的 provider、model、会话号或其缺失均与启动声明一致。L449–843 共 45 个 `publication-*` 通过，L832 给出的拒绝原因是未绑定 provider，不是窗口占用；主脚本 stderr 为空。收尾时地址返回 `111 ECONNREFUSED`，socket 文件残留，`after` 仅见 1 与检查进程 17105、17109，无额外存活进程。前后私有 PID/网络命名空间、仅 lo、只读挂载和工具一致。`podman_rc=0 source_after_rc=0`。SHA-256：`dispatch.out` 为 `94a0e505aa7ccb98805c59a07e7a56d79c6a60824049c0df30660e0f518858f4`；`argv-jsonl` 为 `89faf8d49a30b426dd4ea6686c6de2ecc202e54f0f42d971cae2b661634bd35a`；`sha256.txt` 为 `77f0f38cfe8fde25041cd5e501c0120fb8acd190ae84c9b8d525f72458a74719`。本次未运行 ledger ban。

**05:03 UTC 授权的五段补验通过。** `5ed9bb6c` 上原 5 个失败项现均通过，合计 9 段 257 过、0 败、2 跳过。原 `dee1e969` 的完整 FAIL 不变；本次不是新版本全量结果。独立 dispatch 和两版真实性能记录未运行。

## P569 两次更正与副本绑定

- `9721a20c`、`cf6dfbf8`：对照 `1aa63294` 的两份入口与锁实现，config、protocol 现已把 0.5.0 正常取双锁、伴随文件旁记录、向子进程导出路径与独立单文件模拟者分开，也说明了旧 FAST 的私有路径。新版仅显式或继承非空值时 review 才另取套件锁。
- `fc9f55a8`、`982e6a0c`：按 `cmd-review.sh:1048–1055`、`gate-lock.sh:510–517,624–683` 复核，发起仓库决定项目锁；有效角色优先，缺失时按命令区分性能与套件，并非一律拒绝。fd 6、9 要求记录身份精确相等，fd 8 核当前路径与实际锁、允许记录缺身份但拒绝不一致。前次指出的问题已消除。
- `git diff -U0 efed825b 5ed9bb6c` 仅三份文件，与 `755e64d4..982e6a0c` 逐份比较变更块相同；config 和作者报告完全一致，protocol 仅多保留 P567 的 `team perf --container`。其余 8 份与 `efed825b` 的 Git 对象和模式相同。两份磁盘副本逐份比对全部 11 文件均与提交一致。两处 HEAD `5ed9bb6c78cff0cf04dd011a4f80eb44d7c34dda`，树 `f770d79db1262c5747f74e147fb9929741469ece`，均非浅克隆、含忽略项干净，宿主副本无 alternates。计划清单 SHA-256 `c74266db54a814dd96e6ae5afbfd9d2526203e6be918faeba7338fd8a7970c00`，7 份文件逐项核对通过，原先不存在的单行四列 `candidate.tsv` SHA-256 `f5fa3c39d6e59b184f6fa399488fb0d4d3039790952196a438e478adabfdbea2`。

## 一次 selected · 任务 V245-selected051

```text
$ bash "$plan/launch.sh" selected
$ TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep --select 14b,31,33,34,35 </dev/null
账本自查： 9 段收口 · 增量 ✓257 ✗0 SKIP2 ｜ 结果行 ✓257 ✗0 —— 一致
== 选段结果 ==  ✓ 257  ✗ 0
2026-12-18T05:04:15Z stage=pre pre_rc=0
2026-12-18T05:08:46Z stage=command raw_rc=0
2026-12-18T05:08:46Z post_rc=0
2026-12-18T05:08:46Z assessment_rc=0
2026-12-18T05:08:46Z stage=complete container_rc=0
finished=2026-12-18T05:08:46Z podman_rc=0
source_after_rc=0
```

原件 `outputs/selected/evidence.AGeruZ`。启动可用 17,924,087,808 B，原镜像 ID `81b6caa977d0…`，前后均只读 `/work`、私有 PID、仅 lo、相同挂载与命名空间、Pi 1.10.0、Node 24.22.1、OpenSpec 1.16.0、tmux 3.7b、两份目标脚本散列正确。日志 L5 实际持有本轮私有伴随锁，结束后两道锁文件仍在、无持有记录，`after` 为 `live extras requiring review []`；`source.after` 两处版本和干净度不变。主日志 `output/selected.log` SHA-256 `388c9ba074d7da2066c6ccf69d8b00001229329bcd66dd13a5de1f6201400954`，清单 `sha256.txt` SHA-256 `330e208ff4d894b827a45ca4d88f345c0d44952aa8146f36f1190c10cde935da`。

| 已运行 | 依据 |
|---|---|
| 自动前置 0、0b、0c、0d | L15–47 分别 3、5、9、9 项通过。 |
| 14b | L62–76 原树、合法容器说明和违规对照均通过，24/2 → 26/0。 |
| 31 | L81–91，`m28-lint.log:1` 仍扫描 84 份脚本、196 条命令，全部有隔离证据，违规反例仍被识别。9 过、2 跳：无历史报告包豁免路径、无嵌套容器运行时。 |
| 33 | L96–99 通过。以 `config-cli.log:388–390,441` 为准，123 个键双向相符，删除键仍能报错，330/1 → 331/0；不把外层按勾号统计的 349 当成子套件结果。 |
| 34 | L260–299 共 194 过。P545⑤ 四条均过，`p34/p545-perf.out` 为 `not-proved`、`not-suite`；⑥ 提取固定 0.5.0，单文件占用时旧 review 返回 1、新 review 实际进入一次并返回 0，新旧 smoke 均等到上限返回 2。仅为组内对照，不代替真实 perf 记录。 |
| 35 | L302 与 `p35-guard.log` 三向均过，包括不调用测量脚本。 |

未运行 132 段（L319–320）：`0e 0f 0g 0h 0i 1 1b 1c 2 3 4 4b 4c 5 3b 6 6b 6c 6d 6e 6f 6g 6h 6i 6j 6k 7 7b 8 9 10 10b 10c 11 11b 11b2 11b3 11b4 11c 11d 11e 11e2 11f 11g 11h 11i 11j 15b 15c 12 13 13b 13c 12b 12b-h0 12b-h0b 12b-h0d 12b-h0c 12b-pi 12b-pi2 12b-pi3 14 14c 54 14d 17 18 18b 18c 19 20 21 22 23 24 25 26 27 28 29 30 31c 32 12e 12f 12g 12h 12i 12j 12k 34b 34c 34d 36 37 38 38m 39 40 41 42 43 44 45 46 47 48 49 50 51 51m 51b 51c 52 53 57 58 15 55 56 59 60 61 61b 62 63 64 65 66 68 69 67`。未另跑 OpenSpec、ledger ban、原生 review、自检或发布。

## 首次修订副本的历史结论（P569 已按上节更正）

agent: verify · branch: `task/V245-release-051-product` · 2026-12-18 UTC · local

**04:46 UTC 后续静态复核 · BLOCKED: 验收排队的两份说明把 v0.5.0 与模拟的更早单文件持有者混为一谈。** PM 已交回 P569 更正 `references/config.md:375–379` 与 `references/protocol.md:888–900`，待重新固定补验版本。原正式 FAIL 保留，未启动容器、检查命令或测试。

## 验证副本 `efed825b` · 仅静态

`git rev-list -1 --parents efed825b` 为 `efed825b25f73bc31f71aa53eb4e1ce4fb05f2db dee1e969080cb32ead5d0f06c66daaadffbe2311`。两处 `git --no-optional-locks -C "$d" rev-parse HEAD 'HEAD^{tree}' 'v0.5.0^{}' --is-shallow-repository` 均为该新提交、`cdfedc22c8cc479c1cbe508c04c288574ae17090`、`1aa63294752f93c1c65d4f5b228ea5ee2a8ab903`、`false`；含忽略项及全部未跟踪文件的 `status --porcelain=v1` 均空。宿主独立 `.git` 无 alternates 文件。`git diff --name-status dee1e969 efed825b` 为 7 改、4 新增；逐项比较 `git ls-tree` 模式和对象、两处磁盘字节与 `git show <任务提交>:<路径>`，11 项一致，无余项。下表路径以 `skills/teamsmith/` 为根，报告在 `docs/team/reports/`。

| 来源与对应报告 | 对应原失败及复核 |
|---|---|
| `0f5544b4` / `P567-dev3.md` | 14b 两条。`references/{migration.md:244,protocol.md:1005,workflows.md:253}` 各仅将孤立选项写成 `team perf --container`。原文和复制的正对照共用同一批行，不能只修首个命中。`tests/perf.sh:512–530` 证实请求容器不保证最终环境，回退带 `no`，性能不是验收结论。其余同类行如 `SKILL.md:79,93`、`references/troubleshooting.md:712`、`templates/PROTOCOL.md.tmpl:75` 已有 perf、ci/Containerfile、reference environment 或 suites 字样。未改变 14b 的逐行检查和正反例。 |
| `341f41af` / `P568-dev2.md` | 31 一条。原日志指 333，冻结源码实际定义在 `tests/task-model-routing.sh:336`，早于 343–349 私有准备；新定义在 352，晚于 338–344 的目录、`-L` 包装及隔离核验，早于 452 首次 dispatch 辅助调用。顶层 332 条件含 preview、dispatch、resume、transaction、limits、boundary，非子 shell；后续 boundary 467 起、limits 532/542、transaction 546/622 均可见，resume 直接关窗也在准备后。`lib/model-routing-roles.sh:235–304` 可在单独 dispatch 中调用。函数体、目标、原有错误处理及 lint 均未改。 |
| `755e64d4` / `P569-dev-bob.md` | 33 一条。仅改 `references/config.md` 的排队段。三个名字均保留，按紧邻环境变量体例不加反引号；`tests/config-cli.sh:1371–1391` 只提取标记为配置的名字，反向仍要求每个真实键都有文档；模板和 schema 均无这三键，`TEAM_SMOKE_FAST` 仍是 `refuse`。`cmd-review.sh:1048–1055,1099–1118,1147–1152` 与 `smoke.sh:562–569,649–657` 支持新版同仓按 Git 公共目录排队、显式非空 TEAM_SMOKE_LOCK 另请求套件锁、FAST/NO_LOCK 不豁免 review、无 flock 另行降级。**旧版本的描述仍错，见下。** |
| `a6124571` / `P570-dev2.md` | 35 一条。`tests/smoke.sh:20030,20042` 仅改私有脚本名和同值字面量引号，`tests/gate-guard.sh` 本身、真实持锁、父子关系与 P545⑤ 四项断言未改。`tests/perf.sh:199` 仅补末参 `perf`，修的是原测试没覆盖的真实写入错误；不是只让扫描通过。 |

**阻塞依据。** `git grep -n` 和 `git show 1aa63294:<文件>`：该版 `scripts/lib/gate-lock.sh:147–158` 已经对 fd 8、9 先后加锁；`cmd-review.sh:1168,1223`、`tests/smoke.sh:691,760` 调用双文件取锁，向伴随文件旁写 holder，不是仅锁发布路径且只写 `teamsmith-smoke.lock.holder`。旧版 `cmd-review.sh:1207–1209`、`smoke.sh:796` 还向子进程导出计算出的 `TEAM_SMOKE_LOCK`，后者 553/910 有快速模式合成路径；`protocol.md:898` 的新旧都不合成也不实。`efed825b` 的 `smoke.sh:20155–20191` 中真正只取单文件的是另起的 `flock --close -x`，它挡住旧版入口不等于旧版本身只取一个文件。该问题在原文已有，33 的双向清单检查不验证这段历史事实。建议两处明确区分三个主体，不改当前排队行为。

**性能记录读取链。** `gate-lock.sh:431–434` 将记录参数转给 `gate_lock_record_write`，403–417 行第 16 参数默认 `suite`；510–517 行优先读有效角色，仅缺失或无效才按命令名回退。所以原 `cmd=perf.sh` 仍会写出并读成 `suite`。624–683 行凭活着的祖先、启动刻度、fd 上的实际锁及文件身份、角色证明可否借用。修订的 `perf` 不应出现在可借用名单中；性能子进程自身认领走 `perf.sh:211–231`，不是借用套件锁。原正式日志 4986–4989 早已通过的是手动传 `perf` 的样本，不能证明真实脚本正确。

## 当时提出的最小补验计划（执行结果见上）

1. 在 PM 新固定的两份干净源码上重核 SHA、树和相对 `efed825b` 增量。仍用 `81b6caa977d0…` 不可变完整 ID、`--pull=never --pid=private --network=none --userns=keep-id`，源码只读；每次新证据目录、私有 HOME/XDG、终端及磁盘临时目录，外层与内层各用不同的私有套件锁和伴随文件。不开共享锁，不覆盖 P566 中央原件；若经原生 review，须先有 PM 指定的空白记录位置。
2. 原失败沿用 `product.log` 2378、2380、4099、4492、5309 与子日志，不重跑旧全量。候选一次 `TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep --select 14b,31,33,34,35 </dev/null`，按原入口保留自动前置。核 14b 原文、对照与产品违规反例，31 真树及自测，33 `config-cli.log` 的真实双向检查，35 原三项检查及 `p35-guard.log`（反例在 0e，不属本次）；34 必须看到 P545⑤ 四条实际执行、场景退出 0、`not-proved`、`not-suite` 和锁文件没有结果文本，另核 P545⑥ 的原件与模拟者区别。选择及跳过据日志列明，不用退出码替代逐项证据。
3. 独立一次 `bash skills/teamsmith/tests/task-model-routing.sh --select dispatch`，不拼 resume。参照 V238 的父 shell 观察方式，只给测试父 shell 临时观察真实调用，保留原 `command tmux` 参数、退出码及原 stderr，不替代真实服务器。核准备、核验、定义、首次调用顺序，按 socket、服务 PID、窗口/窗格 ID 对比前后；8 次调用预期前 7 次关闭目标、末次原本无目标，核其他窗口不误关、后续 45 个 `publication-*` 均执行、服务关闭。保留 `TEAM_ROUTING_EVIDENCE`，不以主脚本退出 0 代替实际关窗证据。
4. 两版各一次原始 `bash <该版>/skills/teamsmith/tests/perf.sh --host --tree <专用空目录>`，各自传私有 `TEAM_PERF_LOCK` 和不同的私有 `TEAM_SMOKE_LOCK`，父持锁进程不得为 PID 1。空树无面板包，按 486–495 行须在测量和探测套件锁前以具名搭建失败 3 退出。用仅限该脚本二次进入、随即解除的 `BASH_ENV` 观察其真实持锁父进程；保存原始 holder、父 PID/启动刻度、8/9 的锁状态和文件身份、子进程未继承锁 fd 及实际库 `gate_lock_record_role`、`gate_lock_ancestor_managed_locks`、`gate_lock_prove_ancestor_locked "$TEAM_PERF_LOCK" suite` 的输出和退出码。预期命令名两版均 `perf.sh`，旧版 `suite` 且可证明，修订版 `perf` 且无可借用项、证明返回 1；还要有子进程实际认领、退出后 holder 消失且锁文件留存的证据。缺记录或两版都不能证明不能算通过。不得改脚本或以人工写出的记录替代。
5. 上轮 `smoke_rc=1` 后直接退出，没到 post。本轮在新驱动中先单独保存各项退出码，正常或异常返回都进入独立收尾步骤；比较同次 PID/网络命名空间、源码与工具、挂载、锁及临时目录，列明额外 PID/PPID/状态，区分消失、Z 和存活。留原始输出、阶段与散列；收尾失败单列且不能改写原始结果。未覆盖其余产品段、新一轮完整测试、真实模型、性能数字、自检及安装发布；本步也未运行 ledger ban。

## 以下为原正式检查结果

**BLOCKED: 正式检查失败，不可据此发布。** OpenSpec 20/20；产品套件走完 140 段，5,484 项通过、5 项失败、23 项显式跳过。5 项集中在 4 段，需 PM 分派文档、测试及检查规则的负责人处理。未重跑、修复、清理或发布。

## 03:26–04:43 UTC · 正式结果（背景任务 `V245-product051`）

`formal-preflight.log`：原件与驱动校验相符，专用目录 0700，余 19,721,117,696 B。`source-before-review.log`：固定检出和宿主克隆均为 `dee1e969080cb32ead5d0f06c66daaadffbe2311`，树 `c242ce2fb6ad4b316503c030ef90a507e8efc6ba`，含忽略项均干净；从 `efeb122f` 仍为 8 份产品文件与 7 份账本，7 份只改版本，另 1 份为 CHANGELOG。此次报错涉及的 `skills/teamsmith/tests/`、`skills/teamsmith/references/` 与 `efeb122f` 间无差异，不是 P566 改动的文件；不以此豁免。

```text
$ bash "$e/run.sh"   # 一次；下为脚本展开的实际入口
$ TMPDIR="$e/outer" TEAM_SMOKE_LOCK="$e/outer/teamsmith-smoke.lock" TEAM_GATES="bash $e/gate.sh full" TEAM_REVIEW_TIMEOUT=14400 bash "$fixed/skills/teamsmith/scripts/team" review P566 --dir "$fixed" --branch dee1e969080cb32ead5d0f06c66daaadffbe2311
$ openspec validate --all
Totals: 20 passed, 0 failed (20 items)
$ TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep </dev/null
账本自查： 140 段收口 · 增量 ✓5484 ✗5 SKIP23 ｜ 结果行 ✓5484 ✗5 —— 一致
== 结果 ==  ✓ 5484  ✗ 5
2026-12-18T03:26:17Z stage=identity
2026-12-18T03:26:18Z stage=openspec
2026-12-18T03:26:18Z openspec_rc=0
2026-12-18T03:26:18Z stage=smoke
2026-12-18T04:43:08Z smoke_rc=1
2026-12-18T04:43:08Z stage=smoke container_rc=1
finished=2026-12-18T04:43:08Z podman_rc=1
finished=2026-12-18T04:43:09Z review_rc=1
```

- 中央 `docs/team/reviews/P566.md:3–17`、`P566-verify.log:1–7`：执行者 verify，`ran / FAIL`，`queued=0s ran=4611s limit=14400s`，非超时。`review.receipt` 03:26:16–04:43:09，`review.stderr` 空。项目锁和外层私有套件锁均直接取得；`product.log:280–284` 记录实际持有 `/e/t/teamsmith-smoke.lock` 及其 `.machine` 文件和独立终端。未选段、未切片。
- `product.receipt` 使用上述 ID `81b6caa977d046d202115178751b059ccd1696b4fa188084bb5287a63fc5466c`，禁拉取、私有 PID、禁网。`product.log:1–29` 确认仅 lo、启动仅 1 和 8、工作目录 `/work` 只读，临时目录与准备时 inode 一致；容器 SHA/树与前述值相同。Pi 1.10.0、Node v24.22.1、OpenSpec 1.16.0、Bun 1.3.14、tmux 3.7b、Git 2.47.3、npm 11.19.1。`product.log:1902–1906` 原套件也证实后台裸读停止、重定向时读到 EOF 并完成。`smoke_rc=1` 后驱动按原流程退出，**未进入 post**，无结束时进程、工具和检出复核结论。

### 5 项失败（行号均指本次 `product.log`）

| 段 / 行 | 原件与影响 |
|---|---|
| 14b #52 / 2378、2380 | 原树与对照副本都指 `references/migration.md:244`。上下文 236–247 是性能参考镜像的说明；`smoke.sh:8755–8765` 按单行判断，带 `--container` 的该行没有它识别的主题字样。两条同源，不是两种产品依赖。 |
| 31 #84 / 4099–4100 | `m28-lint.log:1–3` 扫 84 脚本 196 条变更命令，唯一未识别隔离的是 `tests/task-model-routing.sh:333` 的 `stop_fixture_seat`。定义在私有 `LIVE_SOCKET`、`TMUX_TMPDIR` 设置前。需核对实际调用及隔离证据，不把静态报错说成已操作真实窗口。 |
| 33 #87 / 4492–4506 | `config-cli.log:388–395,447` 唯一真实失败为文档三键 `TEAM_SMOKE_LOCK`、`TEAM_SMOKE_LOCK_WAIT`、`TEAM_SMOKE_NO_LOCK` 不在 schema，子项 330 过、1 败。`references/config.md:363–373` 在说明运行时变量。外层摘录中的故意改坏样例不是本次真实失败原因。 |
| 35 #99 / 5309–5310 | `smoke.sh:20030,20042` 中 `p545-perf.sh` 文件名和持锁者标签 `perf.sh` 被判指向测量脚本；20034–20060 创建和运行的是临时锁角色对照，不是执行性能套件的证据。 |

### 跳过与未覆盖

`product-index.txt` 按行提取顶层失败、跳过，再按段结束记录求和，和 `sections.tsv` 对照 1–140 连续且一致。23 项为：

- 6 项（325、5314、5375、5386、5958、6295）：`TEAM_META=0`，未跑 0e、36、38m、40、51m、61b。
- 2 项（2815–2816）：非 tmux 调用者，未做假 PM 和 watchdog 收件箱敲门。
- 10 项（3329–3338）：克隆没有本机生成的五个相位命令与五份对应 skill。
- 5 项各一（3660、4098、4107、6280、6543）：离线下载 `strip-ansi@7.2.0` 被拒，未重建面板包；无登记的历史报告包路径；无嵌套容器运行时；没有私有禁令名单；没有团队元套件本地绿记录。Ledger ban 未独立运行，不能把第 60 段的名单跳过算通过。

不另加到 23 项：日志 813、2159、2801、4351 还注明调用者 tmux 断言、keep 窗口、真实 Pi 窗格体检和默认服务器探活未做。6308 对应 `p234-key-replies.log:298,448–458` 子套件 216 过 0 败 1 跳过，捕获测试查找 `/e/h/.bun/bin/pi`，而实装位置是 `/usr/local/bin/pi`，因此该真实 Pi 生命周期未跑，解析及源码部分有结果。未替代为 V244 的另一组实测。未另做自检、性能、安装、发布或正式版本复验。

### 证据保留

私有原件 `$e/product.log`（630,769 B，SHA-256 `3df7af3bc7018cf8ea290dda144fb2a19d191758dc3fff6c5346b72e87eddc96`）、`full.stages`、`product-index.txt`、`t/teamsmith-smoke-work-0c9a453f.xtGKyO/` 和运行记录均保留。`$e/product.sha256` 记录 21 份文件的校验值，含中央两份原件；清单自身 SHA-256 `a9420ab4fa3611892080935750459fdccefeec89bffe9a39d6fc9b8a2b13b7e3`。中央记录 SHA-256：`P566.md` 为 `ec1151c27a9af975aa946e4ff865c3e425c93c0e229ef81509ea919fbdb3c40c`，`P566-verify.log` 为 `a14e850630e94d1c69865fad0565442993fd8e0f26df5c67f8e18fb96bb6ff6c`。

## 以下为正式启动前的历史记录

**03:24 UTC 终端身份补验通过。** 私有 PID 下，实际执行脚本的进程 13 因后台读取控制终端停止；原版 `smoke.sh:7014` 同时选中 13 `T`，并非组长 11。上轮取证缺口已消除，保留上轮退出 1 的原件和结论。未启动正式 review。

## 03:24 UTC · 一次身份补验

```text
$ bash "$e/tty2.Mz58VE/terminal.sh"
interactive shell 5 himBHs /dev/pts/0
jobs -l: [1]+    11 Stopped (tty input)     cd /work && bash /e/m25-control-read.sh > /e/control.out 2>&1
bash pid state ppid pgrp sid tty_nr tpgid start 5 ('S', 4, 5, 5, 34816, 5, 34937814)
member 11 state ppid pgrp sid tty_nr tpgid start ('T', 5, 11, 5, 34816, 5, 34937820) argv [b'/bin/bash', b'--noprofile', b'--norc', b'-i'] fd0 /dev/pts/0
member 13 state ppid pgrp sid tty_nr tpgid start ('T', 11, 11, 5, 34816, 5, 34937820) argv [b'bash', b'/e/m25-control-read.sh'] fd0 /dev/pts/0
smoke 7014 matched pid stat 13 T
chain [13, 11, 5]
leader 11 actual reader 13 stable group [11, 13]
selector chose reader True leader False
bare read stopped by terminal input; no completion or EIO
control output at cleanup: b''
address connect_ex 111 ECONNREFUSED socket file remains True
finished=2026-12-18T03:24:36Z podman_rc=0
```

沿用首轮相同 `terminal.sh`、镜像 ID、私有 PID、断网、原样后台命令和脚本，另建目录及独立服务器，只改临时取证。以本作业组和会话筛出全部成员，检查 `argv`、父链、终端、状态，再从同次只读源码取第 7014 行原函数执行，未写出无关进程。组员、归属与启动刻度在匹配前后相同。前台组为 5，后台组为 11；两名后台成员都为 `T`，只有 13 的脚本参数吻合。未发送停止信号。只关闭本次服务器，4、5、11、13 均为 `Z`，原启动刻度一致，均已退出；地址拒绝连接，`m/tty.sock` 文件残留另存。`tty2.Mz58VE/terminal.log` SHA-256 `6870d06df27ef0ab8896d4be1b8ff7eefc49293b980042f0b5c0b948a9292ef3`。本次只核终端与选中进程，未运行产品检查或 ledger ban。

## 历史结论（由上方补验解除）

**BLOCKED: 03:20 UTC 终端对照中，后台作业确因终端输入停止，但未确认执行裸读的具体进程。一次运行退出 1，已停。** 需 PM 决定是否另准只修取证方式并重新取证，未启动正式检查。

## 03:20 UTC · 终端最小对照与结束检查修订

`bash "$e/tty.h1SMa9/terminal.sh"` 一次，原件在本轮独立的 `tty.h1SMa9/`。同一不可变镜像 ID，`--pull=never --pid=private --network=none --userns=keep-id`，独立 HOME、终端和临时目录。未重建、未重跑 identity、未改测试。直接从 `smoke.sh:6998` 提取原样脚本，交互 bash 以 `cd /work && bash /e/m25-control-read.sh > /e/control.out 2>&1 &` 启动，没有向作业发送停止信号。

```text
tmux server 4 pane %0 bash 5 tty /dev/pts/0
interactive shell 5 himBHs /dev/pts/0
job leader 11
jobs -l: [1]+    11 Stopped (tty input)     cd /work && bash /e/m25-control-read.sh > /e/control.out 2>&1
bash pid state ppid pgrp sid tty_nr tpgid start 5 ('S', 4, 5, 5, 34816, 5, 34920257)
reader pid state ppid pgrp sid tty_nr tpgid start 11 ('T', 5, 11, 5, 34816, 5, 34920263)
reader fd0 /dev/pts/0
control output at cleanup: b''
after kill-server pid state ppid pgrp sid tty_nr tpgid start 4 ('Z', 1, 4, 4, 0, -1, 34920257)
address connect_ex 111 ECONNREFUSED socket file remains True
File "/e/terminal.py", line 77, in <module>
    assert b'/e/m25-control-read.sh' in Path(f'/proc/{child}/cmdline').read_bytes().split(b'\0')
AssertionError
finished=2026-12-18T03:21:41Z podman_rc=1
```

- 首错在取证脚本：优先选 `$!` 对应进程组的第一个 `T` 成员，在证明身份前就给 11 标了 `reader`。11 的参数中没有独立的脚本路径；`cd … && bash … &` 的后台组长不保证就是读者。`jobs` 原件及 0 字节 `control.out` 证明后台作业因终端输入停止，未打印完成标记或 EIO；缺同组其余成员的命令参数与父子关系，不能把 11 认作读者，也不能据此判定产品失败。`terminal.py:53–58,68` 在组长为 `T` 时已返回；整个后台组可同时停止，`jobs` 所列命令不是 11 的 argv。`reader.pid` 只保存 `$!`，`pane.txt` 和 `jobs` 只出现作业号及组长，故**原件不能确认真正的脚本 PID 或其状态**。
- 补验方案（未执行）：同镜像及隔离参数、新私有目录与服务器、原样命令不变。由 `$!`、pane PID 和 SID 确认本作业组，采集全部组员而不是第一个 `T`，只对组员保留分隔的 argv、PID/PPID/PGID/SID/TTY/TPGID、状态、启动刻度及 fd 0。按独立脚本参数找唯一读者，验证父链至交互 shell、前后台组和读者实际 `T`，并核 `jobs -l` 停止原因与空输出。在同一专用容器里同期用 `smoke.sh:7014` 原版 `ps` 和 `awk` 匹配，原始流不落盘，只保留首个匹配的 PID/STAT；对照是否为同一读者、是否 `T`，若只匹配组长则如实分列，不把组长算成读者。复核采样前后启动刻度和归属，保留首错及同样的独立清理回执。
- 只对本次 `-S /e/m/tty.sock` 执行 `kill-server`。4、5、11 均为 `Z`（已退出待回收），连接返回 `ECONNREFUSED`，服务不在运行；目录中仍有 `m/tty.sock` 文件，保留未删。`terminal.log` SHA-256 `2f2ceae38c6bfaedfe33a0782c54fb892c0d4c65e065dff3c094b2bb665cd446`。未重试。
- 对照前已 `cp -p` 并 `cmp` 核对 `identity-v1/` 六份原件，散列在 `identity-v1.sha256`。只修了私有 `in-container.sh`：启动时保持严格进程集合并记录本容器 PID/网络命名空间；结束时先比对同次编号，再按 PID/PPID/状态列出额外进程，分列消失、Z 和其余存活者，仍存活则继续核对工具、源码、隔离及锁路径后单列退出 23，不覆盖 `smoke_rc`。`bash -n "$e/in-container.sh"` 退出 0；`diff -u --label identity-v1/in-container.sh --label in-container.sh "$e/identity-v1/in-container.sh" "$e/in-container.sh"` 退出 1（有差异），50 行原件 `post-check.diff` SHA-256 `97888eee3f543a1a43a9086fd7581f95483751fa8d4bf7e232b3d3fa538c6229`。修订后脚本 SHA-256 `2534ab7074fc2513d8416dfd89e2f8c9a924d59eaffae81bc9f25bc38e0d9beb`，未执行。Ledger ban 不在本次授权范围。

## 首轮记录（03:20 UTC 之前）

**首轮准备通过，产品结果未判定。** 两份检出及镜像内源码均匹配固定候选。构建一次、断网身份核对一次，均退出 0。未启动 `team review`、产品套件、终端对照或其他测试。下一步由 PM 核对准备结果后下令。

## 已完成及原件

分支只交付本报告。下文 `$fixed` 为 PM 固定检出，`$src` 为宿主独立克隆，`$host` 为本轮宿主证据目录，`$e` 为其 distrobox 映射。已将位置私信 PM。`source.sh`、`preflight.sh`、`build.sh`、`outer.sh`、`gate.sh`、`in-container.sh`、`run.sh` 和对应日志、回执在新建的 0700 目录内，未使用原有 evidence 目录。

- `release/0.5.1-candidate` = `dee1e969080cb32ead5d0f06c66daaadffbe2311`，树 `c242ce2fb6ad4b316503c030ef90a507e8efc6ba`。`main` 和 `v0.5.0^{commit}` 同为 `1aa63294752f93c1c65d4f5b228ea5ee2a8ab903`，是 `efeb122fcb6e08ecd671f333851b5b8f832242a3` 及候选的祖先。两处 `git --no-optional-locks status --branch --porcelain=v1 --ignored --untracked-files=all` 只有 `## HEAD (no branch)`。宿主有独立 `.git`，`--is-shallow-repository=false`，无 alternates 文件或外部对象目录变量。
- `git diff --name-status efeb122f release/0.5.1-candidate` 仅 7 份账本和 8 份产品文件。逐行看 `git diff -U0`，再对两处文件按基准字节核对：README 四处安装引用、package、四份 SKILL 和 common.sh 只把 0.5.0 改为 0.5.1；CHANGELOG 新增一节七项（验收排队、角色、合并授权、安装包、临时清理、补交记录、关键回复），移除新节即恢复原文，未宣称已发布。

```text
$ bash "$e/preflight.sh"
both trees: product=8 records=7 version_only=7 skills=4 pins=4 changelog=one section with 7 bullets; history unchanged
source_rc=0 at=2026-12-18T03:14:15Z
podman version 5.8.6
image exists localhost/teamsmith-gates:rel-051-dee1e969 rc=1 (1=absent)
preflight_rc=0 at=2026-12-18T03:14:16Z
```

`df -B1 --output=avail` 构建前 19,634,450,432 B（`preflight.log`），构建结束 19,418,517,504 B（`build.receipt`），身份核对前 19,478,806,528 B（`outer.log`）。原报告的核对后读数来自随后的交互命令，未另存独立回执，本版只列留在证据目录的记录。构建时从两侧可见且 inode 相同的本人工作树调用宿主。`ci/build-image.sh` 按自身物理位置计算路径，直接交宿主会带上 distrobox 的 `/run/host` 前缀；因此用其原生参数换成宿主绝对路径、空 registry 认证和不转发代理。用 PM 已解析的具体版本，不再查 latest。构建脚本末尾的版本比对合并到唯一一次断网身份核对，以不可变 ID 代替标签运行。基础层用了正常构建缓存，步骤 13 实际安装并打印 1.10.0，未以旧镜像替代。

```text
$ bash "$e/build.sh"
$ PI_VERSION=1.10.0 bash "$src/ci/resolve-pi-version.sh"  # 从 distrobox 经宿主映射读取
explicit_version=1.10.0 resolve_rc=0
$ distrobox-host-exec podman build --authfile "$host/empty-registry.json" --http-proxy=false -f "$src/ci/Containerfile" --build-arg PI_VERSION=1.10.0 -t localhost/teamsmith-gates:rel-051-dee1e969 "$src"
build_rc=0
$ distrobox-host-exec podman image inspect --format '{{.Id}}' localhost/teamsmith-gates:rel-051-dee1e969
inspect_rc=0 image=81b6caa977d046d202115178751b059ccd1696b4fa188084bb5287a63fc5466c
finished=2026-12-18T03:15:29Z stage=image-id rc=0
$ bash "$e/outer.sh"
outer_rc=0
$ (cd "$fixed" && bash "$e/gate.sh" identity)
cwd=/work uid=1000 gid=1000 bash=5.2.37(1)-release shell=/bin/bash
mount /e rw,relatime 0:31 447333761
mount /tmp rw,relatime 0:31 447381266
mount /work ro,relatime 0:31 447325005
mount /var/tmp rw,relatime 0:31 447381267
interfaces [(1, 'lo')] pid namespace pid:[4026533455] net namespace net:[4026533458]
visible pid numbers [1, 8] shell pid 1
git version 2.47.3
sha=dee1e969080cb32ead5d0f06c66daaadffbe2311 tree=c242ce2fb6ad4b316503c030ef90a507e8efc6ba
git clean including ignored=yes
tmux 3.7b
node v24.22.1
npm 11.19.1
bun 1.3.14
openspec 1.16.0
Python 3.13.5
flock from util-linux 2.41.5
pi path=/usr/local/bin/pi PI_DIST=/usr/local/lib/pi-skills.js
pi_rc=0 actual=1.10.0
pi 1.10.0 (resolved for this run: 1.10.0)
suite=/e/t/teamsmith-smoke.lock companion=/e/t/.teamsmith-smoke.lock.machine
2026-12-18T03:17:26Z stage=identity container_rc=0
finished=2026-12-18T03:17:26Z podman_rc=0
```

`identity.receipt` 记录 `distrobox-host-exec podman run --pull=never --rm --pid=private --network=none --http-proxy=false --userns=keep-id --cgroups=enabled`、全部挂载和 ID。`/work` 只读，`/e`、`/tmp`、`/var/tmp` 与 `outer.log` 的宿主 inode 一致；后两处分别为本轮 `/e/tmp`、`/e/vtmp`，不是宿主公共临时目录。实际可写 HOME、TMPDIR、TMUX_TMPDIR 依次为 `/e/h`、`/e/t`、`/e/m`，XDG 四目录也都在 `/e`。无用户家目录、活项目、凭据或终端挂载。`build.log` SHA-256 `fd9e52b4bd36c611ebb3657398f09b550184aa79be7b8eb8ff268bf77c35b1de`；`identity.log` SHA-256 `af841b7a688d79034a011a0f3a0ead7749908cf67b5139807176703e83b9096a`。

## 正式执行边界（未运行）

- 从本人工作树调用固定检出的 `scripts/team`，不使用已安装的同名命令。`common.sh:28,1005–1024` 按来源定位库、保留命令环境覆盖；`cmd-review.sh:1048–1104,1419–1440` 的项目锁是调用仓库 Git 公共目录的 `.teamsmith-review.lock`，不是由 `--dir` 或临时目录决定。外层 `TMPDIR=$e/outer`，显式套件锁和伴随文件为其中 `teamsmith-smoke.lock`、`.teamsmith-smoke.lock.machine`。本次只解析路径，未尝试取锁。review 在固定检出启动私有驱动前关闭 fd 6–9，容器不传外层锁和继承证明。`smoke.sh:569,1499–1506` 在 `/e/t` 使用已核实的另一对私有文件和独立终端目录，不关闭互斥、不请求跨项目锁。
- 中央 `docs/team/reviews/P566.md`、`P566-verify.log` 当前均不存在，未查到这两项历史提交。正式调用前重查，如已有文件则停止，不覆盖。容器完整输出留 `product.log` 和 `full.stages`，外层另存退出码及两路输出。
- 唯一正式计划：`TMPDIR="$e/outer" TEAM_SMOKE_LOCK="$e/outer/teamsmith-smoke.lock" TEAM_GATES="bash $e/gate.sh full" TEAM_REVIEW_TIMEOUT=14400 bash "$fixed/skills/teamsmith/scripts/team" review P566 --dir "$fixed" --branch dee1e969080cb32ead5d0f06c66daaadffbe2311`。同镜像同隔离，`openspec validate --all` 成功才执行 `TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep </dev/null`，不选段、不切片。

### 结束时的进程核对（仅方案，未改驱动）

现有 `in-container.sh` 的 `check` 前后复用同一 PID 集合断言。正式启动前应区分两次检查：启动时仍严格核对 PID 集合，同时记录本容器 PID、网络命名空间编号；结束时与本次启动值对比，复核仅 lo、挂载及读写、实际工具、源码、临时目录与锁路径，不能拿前一只身份容器的编号作基准。只在命名空间一致后，对额外 PID 读取容器内 `/proc/<pid>/stat` 的 PID、PPID、状态（不读命令行），逐条留在 `product.log`。已退出待回收的 `Z` 与采样间已消失者分列，不据数量报宿主进程泄漏；仍存活者独列并停止给出通过判定，交 PM 核查，不杀进程。另保留原始 smoke 退出码，不将结束检查失败冒充套件失败。先保留本轮身份核对脚本及其输出，待 PM 核定再改正式驱动。

### PM 所询终端行为最小对照（仅方案，未执行）

`.github/workflows/gates.yml:179–185` 记录旧环境私有 PID 下出现 EIO；不能据此判断本镜像。`smoke.sh:7014,7059–7063` 按可见命令行寻找后台读者并向匹配进程发信号，故不能共享真实宿主 PID。若单独获准，仅在同 ID、断网、私有 PID 内新建独立短路径 tmux 服务器。让前台交互 bash（非 PID 1）照 `smoke.sh:6997–7016` 原样后台启动裸 `IFS= read -r line || true` 脚本，保留完成标记与错误输出。由 pane 记录 `$!`、`jobs -l`，只查本次父子链、控制终端、fd 0、SID、PGID、TPGID、STAT。要求读者父进程非 1、同会话同终端、父组在前台且读者另组在后台，实际出现 `T` 和终端输入停止原因，无完成标记或 EIO。提前返回、身份不符或没看到停止都不算通过；不发送停止信号。结束只关闭本次专用服务器，核对其进程及 socket 消失。不改套件，不替代原检查。

OpenSpec assessment：N/A，`change: -`，本轮仅发布环境准备。Ledger ban：未运行，任务书首轮禁止其他验证。无产品修复，不适用翻转证据。
