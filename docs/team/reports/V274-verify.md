# V274 · 0.5.2 完整产品检查准备

agent: verify · status: PREPARED（完整检查未运行） · time: 2026-12-30 UTC

branch: `task/V274-release-052-product` · PR/MR: —

**08:50 UTC 当前结论：两份源码、专用镜像和断网身份检查已通过；完整产品检查的独立执行材料已准备，未启动。** 旧自检超过 7 天，仍过期。下文保留各轮原判定及首错。

**首次准备作业在构建前停止；该次未构建镜像，未启动完整产品检查。** 两份源码的目录身份均与交接一致，本地独立检出已通过源码检查。准备脚本把宿主源码的 Git 检查放到了宿主 Bash 中，但指定的宿主路径无 Git。首错在验证脚本，不是候选源码或构建错误；未重试。

## 交付和实跑证据

| 原件 | 已证明的范围 |
|---|---|
| `$E/build.receipt:1–4`、后台作业 `v274-build` | 先核对本地和宿主父目录及 `source/` 的设备号、inode、权限、属主；相同宿主路径和 distrobox 映射相符。本地 `release/0.5.2` 为 `c7caef7a9e1fe8c6cfde8c1d28ddbb000762231d`，P604 任务分支为候选提交，本地 `v0.5.2` 不存在。随后在 `stage=preflight` 退出 1，没有到达 Podman build。 |
| `$E/source-local.log:1–8` | 本地独立检出为 `579ade5f5c36f0bac6415089fd746efa852a305d`、树 `efd8733bed109efb584b205427b240ff3ba0b1c8`，完整可达历史 4,346 次提交。唯一引用为 `refs/tags/v0.5.1`，解引用为 `5ed9bb6c78cff0cf04dd011a4f80eb44d7c34dda`，与候选相差 0/998。HEAD 分离，无远端、共享对象、浅克隆或延迟获取对象；没有工作区改动、未跟踪或忽略的文件；`git fsck --connectivity-only --no-reflogs --no-dangling` 成功。 |
| `$E/source-host.log:1–2` | 独立宿主源码路径已对应交接。准备前曾以 distrobox Git 只读看见其唯一标签、本地配置键和 `rev-list --count HEAD` 为 4,346；完整源码检验在首个 Git 命令处停止，不判宿主源码通过。 |

`$E` 为本轮专用宿主证据目录在 distrobox 中的路径，准确位置和目录身份单独交 PM。仅保留本轮原件，不触碰两份 `source/`、上轮证据或已有镜像。初查原始可用空间本地和宿主均为 24,319,074,304 字节；宿主 Podman 报 5.8.6。本轮专用镜像标签占用检查排在失败之后，未执行。

```text
$ bash "$E/build.sh"                         # 由 team_bg_run 启动，仅一次
parent and source identities match the handoff on both sides
local P604 and release refs verified; local v0.5.2 absent
finished=2026-12-30T08:09:54Z stage=preflight rc=1
$ team_bg_wait v274-build                     # 收到完成通知后收取
job v274-build finished exit=1 after 17.3s
```

`build.sh:35–36` 经 `distrobox-host-exec env -i PATH=/usr/bin:/bin` 调用 `source.sh`；`source.sh:12` 首错为 `git: command not found`，外层因目录身份断言不成立退出 1。失败后只核文件是否可执行：`/usr/bin/git`、`/bin/git`、`/usr/local/bin/git` 均不可执行，`/usr/bin/podman` 可执行。在已核实为同一目录的映射上从 distrobox 使用现有 Git 即可做只读核验；REL-0.5.1 的原 `product-identity/source.sh` 也是同一个 Git 读两个本地可见路径。本轮没有重跑这一步或安装宿主工具。

完整原件 SHA-256：`build.receipt` `4350f4b33305535ffc92f8b06b14842e6ee6f0c76bf41907711ac81b9c2bd325`；`source-local.log` `12b40df756f46243a6937ca87b84d2cc9d79fbe05e4ea027a24e31719bcc2188`；`source-host.log` `cbc4112d0ef6ad3e8cafe4294cd67e48fdb40d9024d7cbf10995f21215b906d8`。

## 尚未运行的步骤

- 构建依据已静态核对：固定宿主源码的 `ci/Containerfile`、`ci/build-image.sh` 和 `.github/workflows/gates.yml`。构建环境正常依赖为 Debian trixie、`apt` 包、tmux 3.7b、Node 24.22.1、Bun 1.3.14、Pi 和 OpenSpec 1.16.0；唯一复制的仓库内文件为 `ci/pi-skills-path.mjs`。PM 留存版本为 **1.12.0**，不再查询。待核镜像标签，按固定 Containerfile 用显式 `--build-arg PI_VERSION=1.12.0`、私有空认证文件及不继承代理的宿主 Podman 构建 `localhost/teamsmith-gates:rel-052-579ade5f5`，不替用旧镜像、不重用旧标签。无镜像 ID、镜像实际 Pi 版本或隔离实测结论。
- 镜像建成后，先以完整 ID 做一次独立身份检查。核 PID、终端、断网、禁止拉取、无特权、只读源码、只可见测试项目、独立 HOME 和 `/var/tmp`、无宿主控制接口；核内外两把私有锁及伴随路径，确认实际 Pi、Node、OpenSpec 与 tmux，`P396_PI` 取已验证的镜像内执行路径。对照 V245 已验证的终端条件，不重做旧终端实验。检查通过前不跑产品检查。
- 下列为后续原生入口，**未执行，不是可立即启动的交付脚本**。`$fixed` 为 PM 固定的本地独立检出 `source/`，`$R` 为全新私有运行目录，`$gate` 为尚未验证、待核定的容器入口。启动前由 PM 核对 P604 独立记录位置空白、确认源码与镜像身份，并批准一次全量运行。容器命令不分段或分片；外层 review、容器运行、OpenSpec 和 smoke 分开记录原退出码，保存完整输出、跳过项与 `--keep` 现场，失败不覆盖；将只读的证据副本及散列交 PM 核。旧自检有效期尚未核验，不启动新自检。

```bash
TMPDIR="$R/outer" TEAM_SMOKE_LOCK="$R/outer/teamsmith-smoke.lock" \
  TEAM_GATES="bash $gate full" TEAM_REVIEW_TIMEOUT=14400 \
  bash "$fixed/skills/teamsmith/scripts/team" review P604 --dir "$fixed" \
  --branch 579ade5f5c36f0bac6415089fd746efa852a305d </dev/null

# 容器内，第一条成功才执行第二条；分别留原退出码。
openspec validate --all && \
  TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep </dev/null
```

## 验收判定

- OpenSpec 变更评估不适用：本任务 `change: -`，只为预定发布提交准备独立检查环境；`openspec validate --all` 属于尚未启动的产品检查。
- 未运行完整产品检查、真实 PM、模型、团队自检、性能测试、打包、安装或发布。没有修改候选或产品代码，不适用缺陷修复的前后对照。
- `BLOCKED:` PM 核对首错原件。后续由验证人员把宿主源码的 Git 核验改用已核对身份的 distrobox 映射，只重做未完成的宿主源码核验和准备项，不安装工具、不更改宿主配置。镜像尚未开建；这不是重试镜像构建。准备齐全后另交 PM 核对，再启动完整测试。

## 账本公开内容检查

```bash
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: scope=published files=3704 hits=0 names=ok user=resolved
ledger-ban rc=0
```

## 08:14 UTC 续办记录

**第二次准备在核对原件时停止，仍未补验宿主源码或构建镜像。** 08:11 UTC PM 批准只补未做准备。`v274-build-continued` 收取退出 1；`$E/build-continued.receipt` 显示五项原件核对 `OK`，随后因第六项清单格式错误而退出，`source-host-continued.log`、`build-continued.log` 和 `image.id` 均未生成。

```text
$ bash "$E/build-continued.sh"             # 后台启动一次
sha256sum: WARNING: 1 line is improperly formatted
failure line=17 rc=1
finished=2026-12-30T08:14:39Z stage=preflight rc=1
$ team_bg_wait v274-build-continued
job v274-build-continued finished exit=1 after 17.9s
```

`build-continued.sh:21` 把 `build.sh` 的 SHA-256 手工抄成 53 位，`sha256sum --check --strict` 拒绝该行。这不是哈希不符。事后只读 `sha256sum "$E/build.sh"` 实得 `040e2aef74162bb493c77473e2af9d1be3b8da43ee2d8ed7e67bd5d8b8a6fb72`，与首次准备收取后独立核对的 64 位值一致。未编辑或重跑原脚本。第二次脚本和回执的哈希分别为 `839dfcbf886c8db8cd74fec2f49e6ca968933c47840e6a108fca50e169c19cec` 和 `c622cb663727245cf35c54f60685614da03212de6fbc1b235f560a7a7e578585`，仍放在 `$E`。

`BLOCKED:` 按首错停止，已交 PM。后续应在新文件中以已经核对的原件生成可验证清单，先单独通过清单核对，再继续未执行的宿主源码核验和首次构建。不重跑本地已通过项目，不启动完整产品检查。

## 08:19 UTC 续办结果

**两份源码均已核对通过；首次镜像构建失败，未开始断网容器身份核验和完整产品检查。**

**更正 08:14 记录：**“第六项”表述有误。抄错的 `build.sh` 是续办脚本清单的**第 4 项**（`build-continued.sh:21`）。PM 留存的原始清单未抄错；本轮直接使用该清单，第一次准备六份原件和第二次准备两份原件都报 `OK`（`$E/prep-0816-source.receipt:2–9`），不依据现存文件重建基准。

- `bash "$E/prep-0816.sh" source` 退出 0。两份源码目录仍与交接一致，保留本地原结果，未重跑。用开发环境 Git 只读检查宿主映射；`$E/source-host-0816.log:7–8` 记录候选 `579ade5f5c36f0bac6415089fd746efa852a305d`、树 `efd8733bed109efb584b205427b240ff3ba0b1c8`、4,346 次可达提交、唯一正式标签 `v0.5.1`、差 0/998，并通过分离、完整、无共享对象/远端、无忽略或未提交文件、可达对象检查。
- `bash "$E/prep-0816.sh" image` 由 `v274-image-first` 启动一次，收取退出 1；其展开的实际命令在 `$E/prep-0816-image.receipt:32`。Podman 5.8.6，以宿主非 root 用户运行，镜像与运行状态均在本轮私有目录，专用标签原未占用；开建前可用空间 24,301,457,408 字节。显式 Pi 1.12.0、私有空认证、`env -i` 和 `--http-proxy=false`，未查询版本或读用户凭据。固定 `Containerfile` SHA-256 是 `cffc1a69c0110341706b879420b6076e14ede218da060eae579508221ab12e58`（回执第 12 行）。
- `$E/build-0816.log:5–18`：Docker Hub 的 Debian 基础镜像已拉入本轮私有存储；第 3/23 步尚未运行 `apt-get`，`crun` 创建容器时收到 `sd-bus call: Access denied ... Permission denied`。Podman 前面打印当前无 systemd 用户会话并转为 cgroupfs，**该提示不证明第 3 步实际用了哪个管理方式**。此次不能据此判定依赖下载错误、源码问题，或断言改某个参数就能解决。没有 `image.id`，未启动容器身份检查。
- 同一日志第 6 行显示 Debian 短名解析仍使用了宿主系统的 `registries.conf.d/shortnames.conf`。这不是继承用户凭据的证据，但说明私有 `registries.conf` 不独占配置来源，不能宣称完全未使用宿主配置。没有另行打开该系统文件，也没有修改配置、登录设置或权限。

```text
$ team_bg_wait v274-image-first
job v274-image-first finished exit=1 after 62.6s
# 实际构建回执末尾
build_rc=1
finished=2026-12-30T08:19:38Z stage=build rc=1
```

`source-host-0816.log`：`46edec2b902a2ef3d5114b372c30b1d0d4aff98148340dc5376ea308b9cd8199`；`prep-0816-image.receipt`：`a34034290cbd1a4fe3820859a3fc5d1601c3bdd5a7f8e884888f93f9e483b6e8`；`build-0816.log`：`00c0ce53d802b4441f019347b03e1bd53e2c7ec9f3f969bd58dbf50d2352a963`。原件、私有存储和之前两次记录均保留。

`BLOCKED:` 首次构建已实际发出，未重复。PM 需核定既不改变宿主机权限/登录配置、也不使用宿主镜像别名片段的原生构建环境，再授权后续构建。独立容器身份、实际 Pi/OpenSpec 和旧自检有效期均未验；后续入口仍按上文计划，尚未形成可立即执行的完整测试驱动。

## 08:31 UTC 补建结果

**按 08:22 授权补建一次，镜像构建通过。** `localhost/teamsmith-gates:rel-052-579ade5f5` 对应完整 ID `dba00e998a3f8af4c543ab62cd2beecfcdbbe61ee954a0749256bfb848e0ef3a`。构建日志记录 Pi 1.12.0；还没有在该 ID 的断网容器里验证实际可执行文件，完整产品检查未启动。

- 执行前复核 PM 留存 `product-build1/SHA256SUMS` 五项和首轮回执所列五份构建输入；两份源码路径身份不变，未重做源码或版本解析。首个只读检查退出 125：本机 Podman 不识别格式模板字段 `Host.CgroupVersion`（`$E/build-0822-verify.receipt:17–20`），未进入构建。保留原件，另用 `stat` 核 `/sys/fs/cgroup` 为 `cgroup2fs`，Podman 单独报实际管理方式 `systemd`、以普通用户运行、镜像与运行存储仍在既有私有目录。两处证据均在续办回执中；不是关闭资源控制或切换权限。
- 宿主普通用户运行目录及总线属该用户，`systemctl --user --no-ask-password` 确认用户管理服务在运行。只有宿主 Podman 进程使用该运行目录；没有向构建步骤传入宿主 HOME、总线、运行目录、凭据或代理。没有更改权限、宿主配置或登录设置。首轮失败原因仍不从本次结果反推为单一参数。
- 从原 `$E/build-0816.log:10` 提取基础镜像配置摘要，等于私有存储中 `docker.io/library/debian:trixie` 的完整 ID `329938ef459e4c7ccaf8364ecc0ae8803253c31544bdf1396d22d2a188aecb2e`。本次命令 `--from docker.io/library/debian:trixie --pull=never`，构建首行直接用完整名称，不依赖短名别名及新的镜像拉取；目标标签创建前未占用（`$E/build-0822-cgroup-build.receipt`）。

```text
$ bash "$E/build-0822-cgroup.sh" verify
normal host user manager state=running
image_exists_rc=1 (1=target absent in dedicated store)
finished=2026-12-30T08:25:49Z stage=private-store rc=0
$ bash "$E/build-0822-cgroup.sh" build        # 后台启动一次
build_rc=0
inspect_rc=0 image=dba00e998a3f8af4c543ab62cd2beecfcdbbe61ee954a0749256bfb848e0ef3a
finished=2026-12-30T08:31:10Z stage=image-id rc=0
$ team_bg_wait v274-image-0822
job v274-image-0822 finished exit=0 after 335.9s
```

实际展开的原生命令在 `$E/build-0822-cgroup-build.receipt`，其中仍为 `--build-arg PI_VERSION=1.12.0` 和固定 Containerfile。镜像构建日志第 560 行打印 1.12.0，第 584 行记目标标签；本轮构建后盘余 23,189,348,352 字节。`build-0822.log` SHA-256 `20ac3fd106584ddffa9789451d076fe610293306a79ebbd9d4aea36ffd5c738d`，构建回执 SHA-256 `27e5e38df796fcb467ae08d1ac642a330bc5dd13263af17d632ca9da09a0ef5c`。镜像保留。

## 08:38 UTC 断网身份检查

**镜像和挂载已核实；本次身份检查未通过。** 检查程序把自己的 Python 源码送到标准输入，随后却要求同一个描述符必须是 `/dev/null`，在读取镜像中实际 Pi 版本前退出 1。只启动过这一个身份容器，未补跑或启动完整产品检查。

- `$I/inspection.log:1–6`（`$I` 是本轮独立身份检查目录）记录容器已停止、退出 1，实际镜像完整 ID 为 `dba00e998a3f8af4c543ab62cd2beecfcdbbe61ee954a0749256bfb848e0ef3a`，`network=none`、`PID=private`、`privileged=false`、`TTY=false`，只有四个外部挂载：只读 `/work`、私有可写的 `/e`、`/tmp`、`/var/tmp`。没有宿主运行目录挂载。`$I/identity.log:1–11` 还核实四处目录的 inode 与宿主专用目录对应，HOME、TMPDIR、tmux 与 XDG 路径在 `/e` 内。后来未到达容器内 PID/网络/终端实测，不能用 Podman 参数代替这些结果。
- `$I/exchange/identity.sh` 的 Python 正文第 25 行要求 `os.fstat(0)` 指向 `/dev/null`；同一脚本第 6 行 `python3 -I - <<'PY'` 已将 Python 源码占用该输入。日志第 12–16 行在该断言处报错，早于打开 `/dev/tty`、比较命名空间、核候选 SHA/树与检查工具版本。容器内源码版本、实际 Pi、Node、OpenSpec、tmux 与 `P396_PI` 运行判据不能据此判通过。后续应将检验程序存为只读文件，用 `python3 -I /e/check.py </dev/null`，保留真正的终端核验；不改镜像或产品。
- `$I/identity.receipt:4` 只解析私有外层套件锁、伴随路径及未来私有项目锁，没有获取任何锁。容器内路径在退出之前未解析。后续产品方案已写至 `$I/product-plan.md`：发起方需用第三处私有 Git 公共目录，不能从真实项目或任一固定源码获得项目锁；先交 PM 核对空白的 P604 记录位置，等身份条件通过后才可启动一次完整检查。该方案未执行，不能作为验收证明。

```text
$ bash "$I/launch.sh"                         # team_bg_run 启动一次
podman_run_rc=1
finished=2026-12-30T08:38:15Z stage=identity rc=1
$ team_bg_wait v274-identity-first
job v274-identity-first finished exit=1 after 19.5s
```

`identity.receipt` SHA-256 `4276236d1e2323dc066df395cdd0e76056d2f3b6774967ca0eb972df913874a4`；`identity.log` `4c851d9b83184735bcbb05ea1499481262934a1adf7263f6de7d7547bc3197d9`；`inspection.log` `0e0be2c523f82a9789b2be35337a70044c95d25696080e234a1034f436820f31`。停下的容器及原件留存，无清理、无推送。

**旧自检已过期。** 本项目 `meta-suite/history.tsv:13` 最近 GREEN 为 `2026-12-15T01:37:50Z`，当时取证距今 1,321,125 秒，按候选 `smoke.sh:1040,31121–31148` 的整天算法为 15 天，超过 7 天。七列、判据 `c715864b` 和日志 10 条总结相符，不改变过期结论。没有启动自检，也不把旧结果带入断网容器或当作本版通过。

`BLOCKED:` 断网容器已按任务书用掉一次启动，不自行重跑。请 PM 核对身份程序输入处的首错与独立记录位置；验收人员随后只修验证程序的输入接法，补完未验的身份条件。OpenSpec 检查、完整 smoke、性能、打包、安装、发布都未启动。

## 08:50 UTC 身份补验与独立执行材料

**08:41 授权的单次身份补验退出 0，独立执行材料准备退出 0。** `$J` 为第二次身份检查目录，`$R` 为独立控制目录的父级，`$P` 为未来产品容器自己的空运行目录。三处准确位置及目录身份另交 PM；没有写主检出、两份固定源码或第一轮身份容器。

- 首轮身份原件按 PM 独立清单 8 项逐项复核，无更改。第二次复用完整镜像 ID `dba00e998a3f8af4c543ab62cd2beecfcdbbe61ee954a0749256bfb848e0ef3a`、同样挂载边界和隔离选项；唯一检查逻辑改动是独立只读 Python 文件分开读入口和程序空输入，保留原有判据。`$J/identity.log:1–2` 实测入口 fd 0 已是字符设备 `/dev/null`、非终端、读取到 EOF；第 14 行另核程序用的 `</dev/null`。打开 `/dev/tty` 未得到控制终端；第 15–21 行核 PID/网络/IPC/UTS 与宿主不同，只有回环、只见本次 PID 1 和 3、有效能力为 0 且不可提权。`$J/inspection.log:1–6` 核容器停止退出 0、仅四处独立挂载；无宿主会话或控制接口。
- `$J/identity.log:22–32` 核候选提交、树和干净源码，只有前版正式标签；实际 Node 24.22.1、Bun 1.3.14、OpenSpec 1.16.0、tmux 3.7b、Pi 1.12.0，Pi 与 PM 解析值一致并运行退出 0。前版实际为 Pi 1.10.0（`docs/team/reports/V245-verify.md:110`），这次没有复用旧镜像。`P396_PI=/usr/local/bin/pi` 对应镜像内实际可执行文件，同一容器核了内层套件锁和伴随路径；外层路径也只解析，未尝试取锁。
- `$R/preparation.receipt:2–18`：核 PM 交接清单和空根，独立克隆 `control` 到候选完整 SHA，使用自己的 `.git`，无远端或共享对象；只有指定 P604 任务书复制进独立记录目录。实际执行候选 `team paths`，回读发起方和 Git 工作目录为 `$R/control`，独立配置为 `$R/control/.pi/team/config.sh`，记录目录为 `$R/control/review-ledger`。`reviews/P604.md` 和 `reviews/P604-verify.log` 均不存在，一个也未预填。私有 HOME 和 `outer` 未借用真实项目；`$P` 只放未来容器驱动、空临时目录和清单，没有容器 ID、产品日志或运行记录。
- 外层使用 `$R/control/.git/.teamsmith-review.lock` 和 `$R/outer/teamsmith-smoke.lock`，其伴随路径、持有与运行记录归本轮；内层使用映射到 `$P/exchange/t/` 的 `/e/t/teamsmith-smoke.lock`。两边不会打开真实项目锁。实际入口 `$R/review.sh` 以清洁环境使用固定源码中的 `team`，`TEAM_GATES` 为 `/usr/bin/bash $P/gate.sh full`，`TEAM_REVIEW_TIMEOUT=14400`，实际可用 `/usr/bin/timeout` 和 `/usr/bin/flock`。候选 `cmd-review.sh:1060,1085–1093,1409,1437` 在外层读超时，向产品命令移除 `TEAM_REVIEW_*`，从 `--dir` 调用并关闭外层锁描述符。驱动随后回到两侧可见的验证工作目录，通过隔离环境启动宿主 Podman，不把外层锁和会话带进容器。

```text
$ team_bg_wait v274-identity-0841
job v274-identity-0841 finished exit=0 after 29.2s
$ team_bg_wait v274-control-prep
job v274-control-prep finished exit=0 after 21.7s
```

**待 PM 核准的唯一后续入口：从 verify 工作树执行 `bash "$R/review.sh" run`。** 它使用 `review P604 --dir "$fixed" --branch 579ade5f5c36f0bac6415089fd746efa852a305d`，其中 `$fixed` 为本地固定检出 `source/`。完整模式不选段或分片；`$P/exchange/product.sh:14–20` 仅在 `openspec validate --all` 成功后运行 `TEAM_META=0 TEAM_SMOKE_FAST=0 /usr/bin/bash skills/teamsmith/tests/smoke.sh --keep </dev/null`。保留原始 OpenSpec、smoke、Podman 和 review 退出码，全部日志、跳过原因及保留现场。没有执行这个入口、OpenSpec 验证、smoke、自检、性能、打包、安装或发布。旧自检仍按历史记录过期，不计通过。

原件和校验：`$J/identity.log` SHA-256 `3caa25b3bfef7772cb0326adaeecfbfe782733825eee79c1d13cc99171c35954`；`$R/preparation.receipt` `bab1bcff072cdd284dbef5f8802069feb6f5fad652b78cee50f960340c59bbf1`；独立控制清单 `$R/INPUTS.sha256` `91247e929d343b2d8fe316a1caf52497a2105cf2c48b9a2ac2093bcfc0012920`；容器驱动清单 `$P/INPUTS.sha256` `31d05ec00a0b59c64bd66516b81c866aeb7ee1a58878c3733857590cb6e4a593`。两清单在准备后均已再次通过 `sha256sum --strict --check`。原件保留，无推送。

## 08:54 UTC 宿主转接补核

**发现并修正一个会让未来完整检查在宿主转接处提前退出的问题。** 在本人工作目录、用原生 review 的清洁环境，三次只调用宿主 `/usr/bin/id -u`：原样退出 127（`$R/bridge-minimal.receipt`）；只补 `XDG_RUNTIME_DIR` 仍退出 127（`$R/bridge-xdg.receipt`）；改为仅给转接命令指定已存在、同用户拥有的会话总线地址，返回 `1000`、退出 0，与开发环境 UID 一致（`$R/bridge-bus.receipt:2–4`）。没有调用 Podman、review 或产品。转接程序第 205–208 行只给未设置的变量赋值，没有将它们新导出；这与原失败及单项补正的观察一致。

`$P/gate.sh:27–38` 只给 `distrobox-host-exec` 那一个进程设置已验证的用户总线地址，不修改 review 环境。传给宿主 Podman 的 `/usr/bin/env -i` 仍清除转接变量，容器不收到该变量或套接字；没增加宿主权限、配置或挂载。准备时的 gate 和两份原清单保存在 `$P/before-bridge/` 与 `$R/before-bridge/`，前两次失败的原始回执也保留。补正后的两份清单重新通过 `sha256sum --strict --check`，当前摘要为 `$R/INPUTS.sha256` `6eae995cfcf6f16b5a4f6d1f3847e60dd586e2f48f88321b1950e14d5a1b59b3`、`$P/INPUTS.sha256` `b954363f7706503f47120dd8cfa36cdb05183f16efe852d31cab4f42e364b81f`。唯一待授权入口仍为 `bash "$R/review.sh" run`；正式复验和两份 P604 输出均没有启动或生成。

## 09:21 UTC 派单 · 6e 修订独立静态审查（非实测）

**修订针对首版 6e 在错误仓库读配置的问题；差异范围无异议，修订版未运行。** 首版 `579ade5f5` 的一次完整运行于 08:56 启动，作业 `v274-product-full` 保持不动；以下只引用 PM 已保存的第 24 组片段，不是首版完整验收结果。

- **独立副本。** 在私存 `REL-0.5.2/{product-full-6e,product-6e-recheck}` 分别执行 `sha256sum --strict --check SHA256SUMS`，全部通过。核 `local`、`source-check` 的设备号、inode、权限和属主；在其指定 `source/` 中以 `GIT_OPTIONAL_LOCKS=0` 核 `.git` 自有、非浅克隆、无远端/共享对象目录/部分克隆对象，工作树含忽略项均无改动；`git fsck --no-reflogs --no-dangling --connectivity-only` 与 `git diff --check 579ade5f5 HEAD` 均 rc=0。`git rev-parse HEAD 'HEAD^{tree}' v0.5.1 'v0.5.1^{}'` 前两行为 `5e6a19753611c253b55a1deef4320ff3dde406c6` / `fb6a4b24bcf950f09a3fae7031e89ae1a71c8711`，后两行与交接单 `source` 一致；`git rev-list --left-right --count v0.5.1...HEAD` 为 `0 1000`。副本没有写入。
- **首错证据。** `product-full-6e/container.log.L1536-1552:2–7,17`：配置原文保留 `&&`、无占位符，随后因 `renderer-repo` 的配置被当作从 `repo` 读取而拒绝，返回空字符串；本组 11 通过、1 失败、0 跳过。首版 `smoke.sh:4335,5875–5882` 的首次初始化在子进程内 `cd`，首次重新读取只设 `TEAM_ROOT`，没有切目录；`common.sh:1544–1562,1595–1606,1432–1437` 先按 `TEAM_CWD` 或实际工作目录取 Git 归属，再拒绝另一仓库的配置。第二次读回原本在同一命令替换里先切目录，首版该项也通过。证据指向测试调用目录错误，不是渲染丢了 `&&`，也不应放宽跨仓库拒绝。
- **修订和失败路径。** `git show --stat 16be00859` 只改 `skills/teamsmith/tests/smoke.sh:5875–5904`（+28/−6）；`5e6a19753` 只追加 `docs/team/reports/P604-dev.md`（+45）。建库和首次初始化失败直接退出 1；首次、`--force` 重建均在各自子进程里 `cd "$BRENDER"`，两次读回都由新的 `bash -ec` 在该仓设置 `TEAM_ROOT`、`TEAM_CWD`、实际调用 `team_load_config` 后才输出 `TEAM_GATES`。外层先看新调用的状态，再比较实际值；重建非零时短路，不读上次配置，加载返回非零时不能沿用旧值通过。原四条检查仍是原文保留 `&&`、无占位符、实际读回 `pnpm test && pnpm lint`、实际按字面读回含反引号及 `$HOME` 的第二组值。`smoke.sh:5906–5925` 的其余八条原样保留；新函数的 `cd` 不改外层目录，新增变量未导出。产品代码未变；此为源码结论，不以静态检查替代成功或失败路径运行证据。
- **最小实测范围（另行批准）。** `section-paths.tsv`、`section-select.sh`、片段入口及 CI 未变；`section-paths.tsv:15,71,73,76–78,82` 把 6e 直接连到 4、6，再带入 2、5、3b。按 `section-select.sh:328–365,392–434,800–811`，只用 `bash -n` 解析两版段落边界并由表求依赖，得到相同顺序 `0 0b 0c 0d 2 4 5 3b 6 6e`，这些段没有被语法结构绑到其他段。未运行选择器或任何测试。建议在另核的断网独立环境对固定修订版执行 `bash skills/teamsmith/tests/smoke.sh --select 6e </dev/null`，保留运行实际列出的选中/跳过项及退出码，核全段 12 条，特别是两次真实取值和余下八条仍在原仓库。未授权执行；其余产品段仍须等首版完整证据，不能由本段或这次静态审查推定。

## 09:35 UTC 修订候选材料已备（未启动）

**固定 `5e6a19753` 的完整检查材料已备，未启动修订版检查。** 按 09:30 派单及 `RELEASE-PUBLIC.md` 第 1 节，最终提交的完整检查会覆盖 6e，不另跑同版本单段；上节的选段是最小范围分析，不是另一次执行安排。当前材料不定版，首轮结果若还有需修正的项目，不能拿这套入口直接运行。

- 在本次新控制根 `$R` 执行 `bash "$R/prepare-static.sh"`，退出 0（`preparation.receipt:75`）。先核 PM 私存 `REL-0.5.2/product-revision-prep/SHA256SUMS` 七项及早先模板清单；交接单 `control` 指 `$R`，`local` 和 `host` 分别指开发、宿主独立源码父目录。`preparation.receipt:33–36` 记录两边各有约 22.1 GB 可用、双方目录身份相符，均为 `5e6a19753611c253b55a1deef4320ff3dde406c6` / `fb6a4b24bcf950f09a3fae7031e89ae1a71c8711`，仅 `v0.5.1` 标签、相差 `0/1000`、无远端/共享对象/未提交项，连通性检查退出 0。宿主源码用开发环境对其映射只读核对。新 `$R/control` 的 `.git` 独立；只向 `control/review-ledger/tasks/` 放本次 P604 副本。新 `$P` 与宿主 `source/` 平级（`preparation.receipt:46–48`），新的容器名、HOME、临时目录及锁路径不指向首轮。`paths-static.receipt` 仅预核路径并确认文件尚无，未调用 `team paths`，未打开或获取任何锁。
- 对比已核首轮模板：`$P/exchange/{product.sh,check.py}` 内容不变，`identity.sh` 只改候选提交和树；`$P/gate.sh:21,64–72` 把原专用引擎脚本改为按其已核绝对路径加载，换独立容器名及新挂载，仍用同一专用镜像完整 ID、固定 Pi 1.12.0、源码只读、无网络、无终端、私有 PID、不提权；未对修订版实测这些条件。`$R/review.sh:34–54` 将原先准备阶段的原生路径检查留到未来获准运行的入口之前：检查实际路径、单独保存 `paths-run.log`/`paths-run.json` 和退出码，不正确就不启动 review。正式调用仍为原生 `review P604 --dir "$fixed" --branch "$sha"`、外层 14400 秒；容器内仍先 `openspec validate --all`，通过后才 `TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep </dev/null`，不选段、不切片。只做脚本语法和清单复核，未启动容器、引擎、原生 CLI 或任何测试。首轮运行和原件未动。
- 两份新 `INPUTS.sha256` 均经 `sha256sum --strict --check INPUTS.sha256` 复核退出 0。`$R` 清单摘要 `54e09db188943ed1503301a03bbbaca1e04d7581862e79ad584863ca3d24c92f`；`$P` 清单摘要 `8048ac65ca911c1487663bbf863c38297e49dbb4b9508bf6fe98abed82d4c25f`。正式入口待另行批准：`bash "$R/review.sh" run`。原始结果位置：`$R/{review.receipt,review.stdout.log,paths-run.log,paths-run.json}` 与 `control/review-ledger/reviews/{P604.md,P604-verify.log}`；`$P/{gate.receipt,stage-exits.log,container.log,podman.raw.log,inspection.log,cid,exchange/product.stages}`。这些输出均未生成；修订版完整检查、自检、性能、安装和发布均未执行。

## 10:07 UTC 派单 · 第 101 组产品修订独立静态审查（非实测）

**常规路径的修订方向正确，不能据此接受为已通过；发现一处首次读取期间 Git 归属失效的未覆盖路径。** 入口已经成功查询后，若同路径的 `.git` 在首次加载前已不再是有效仓库但仍是目录，修订可能继续读配置，原版会再次询问 Git 并拒绝。请先裁定该边界并保留有区分力的对照；没有实跑过修订、更没有为发布通过背书。08:56 的首轮保持不动；`5e6a19753` 的旧材料不再执行。

- **身份与变更。** 主检出私存 `REL-0.5.2/{product-full-37,product-37-recheck}` 分别 `sha256sum --strict --check SHA256SUMS`，1 项和 3 项全通过。按交接单核 `local`、`source-check` 目录身份、独立 `.git`、非浅克隆、无远端、无共享或借用 Git 对象、状态含忽略项为空；`git fsck --no-reflogs --no-dangling --connectivity-only` 及 `git diff --check 5e6a19753 HEAD` 均 rc=0。`git rev-parse HEAD 'HEAD^{tree}'` 为 `2bdd569f38b0c3ed01160795a0080e36c0111dfe` / `79ab039494499b4b8aae74d9719c1dd64e87ff15`；仅 `v0.5.1`，`git rev-list --left-right --count v0.5.1...HEAD` 为 `0 1002`，`git rev-list --count HEAD` 为 `4350`。`git diff 5e6a19753 HEAD` 及逐提交统计：`8b23531db` 仅改共用 `common.sh`（+25/−7），`2bdd569f3` 仅追加作者报告（+39）；6e、发布版本和各测试判据未改。
- **首轮测到的是调用次数，不是速度。** 私存片段 `container.log.L6146-6186:8–30,41` 为第 101 组（源码 37 段）21 通过、2 失败、0 跳过：主目录和 `docs/team` 各 16 次 Git，要求各 ≤1；主目录读到了预期行，打开/关闭扫描缓存的该行一致；`digest` 分别 37 和 277 次，原对照通过。首版 `common.sh:1412–1432,1601–1606` 与回执一致：入口 1 次，加主 Bash、主 JSON、所选 Bash 各 1 次主根查询和两端各 2 次查询，即 `1+3×(1+2×2)=16`；同一路径作为主文件和所选文件也确实各查。修订的普通同仓路径预计只需入口一次，不能写作实测 1 次。
- **首次缓存的界限与常规反例。** `common.sh:132,482–505,522–548,1488–1495` 仅从真实 Git 查询结果、且主工作树为普通 `.git` 目录时得到三项记录；实际 CLI 从入口到加载未换目录（`scripts/team:77–121`），首次加载核 `$PWD` 和主根，随后立即清空，即使后面加载失败也清空。禁用缓存、直接 `source common.sh` 后只调用加载、两调用间换 `$PWD`、从外置链接工作树进入，均不直接使用这一记录；清除的是首载提速记录，不等于重选已固定的项目，调用者要换项目应重新走入口。显式、继承、本地发现仍走相同的主 Bash/主 JSON/所选 Bash 核对（`common.sh:969–994,1573–1625`）；最近的嵌套仓库先被找到，非同一 Git 公共目录不放行。合法链接和同仓外置工作树以实际归属通过，非 Git 的获准外部单文件仍是读、不是任意写；归属查询在非已核目录出错仍拒绝（`:1407–1454`）。先前所选文件消失或改向不改选；加载期间文件摘要或链接落点变化仍拒绝（`:1600–1611,1629–1636,1690–1695`）。重读不用首载记录；写前调用 `team_config_write_parent_check` 不传该记录，写后重读仍按原路径再核（`:1269–1325,1460–1485`，`cmd-project.sh:455–456,547`）。
- **会改变判断的具体路径，源码推演、未执行。** 若独立仓库不在另一仓库下，普通维护中入口完成 `rev-parse` 后 `.git` 目录保留、但迁移未完成使其中的 Git 元数据暂不可用，`common.sh:1491–1493` 只看同路径是否是目录且非链接；`:1418–1432` 对精确命中的主根跳过实时 Git 查询，`realpath` 仍能解析目录。若三个配置文件仍可读且未改，`:1231–1246,1690–1695` 的文件快照不核 Git 目录有效性。由此首次读取可继续到 `:1672`；首版同位置有新一次 `rev-parse`，非零则不读。首次 Git 查询本身失败或主 `.git` 已消失/变成链接不落进这一情形。普通布局的窄窗口不能用外库/坏链接用例代替，也不是已观察的运行事故。是否要求检测入口到首次读取之间的这种变化，会决定该修订能否直接作为最终复验候选。
- **现有整套能证什么、还缺什么。** `openspec/specs/board-and-status/spec.md:284–305` 要求两个目录各 ≤1 且读到同一任务；`smoke.sh:26207–26217` 已计两次、主目录断言 `M50P1` 并和禁用缓存比较，但子目录只计次数，未检查 `m50-row-sub.out` 的退出状态和真实行，不能仅凭计数宣称子目录读对。`smoke.sh:26219–26285` 保留 `digest` 的 ≤50 / >50、确实读取工作树报告和未入账记录、以及 `digest/status/__panel-data` 过滤实时字段后的等价对照。对 `openspec/specs/init-skill/spec.md:1064–1069`，整套第 15b 段已有显式/继承/发现、主 JSON、外置工作树、外库、断链/合法链接、嵌套入口和配置文件中途改动的正反例（`smoke.sh:11270–11296,11322–11350,11925–12076,12106–12176`）；第 6 段另有配置链接在派单预检查期间改向对照（`:5138–5176`）。它们不等同于在入口成功后令 Git 身份失效或同壳切目录/失败重读后验证未沿用首次记录；真实窗口、扩展与模型条件跳过的用例仍须按实际记录列出，不能用整套名称计为已证。建议最终完整运行保留两份行输出与调用日志、实际 `digest` 对照及相应来源结果；另只补确有区分力的未覆盖路径，不重复执行整组。
- **固定最终版本的办法（未准备、未执行）。** 后续另建无远端的控制检出，以新独立源码的候选对象为输入；控制仓 `git rev-parse '<完整 SHA>^{commit}'`、两份源码的 `HEAD`/树和只读宿主挂载均对同一完整值。由该版固定检出的 `scripts/team` 在私有控制仓执行 `review P604 --dir "$fixed" --branch "$sha"`；`cmd-review.sh:58–66,954–996,1434–1437` 按显式 SHA 在控制仓解析并比独立目录 HEAD，之后才从该目录跑命令，不读 dev 席位，不用当前分支名或允许未解析/错目录的开关。若冻结副本只留正式旧标签而无默认保护分支，`:1608–1611` 的可选差异摘要可能为空，可按固定提交和固定旧标签另附，不向在用 dev 工作树取值。P604 留在本地原分支；不启动新环境、CLI、测试、模型或容器，首轮等待完成通知。

## 10:20 UTC 两处修订的完整检查材料已备（未启动）

**`2bdd569f3` 的完整检查材料已备，等待首轮结论及另行授权。** 10:18 发布记录确认：同一命令在所在目录、主根及配置来源未改变时，可用已实际查询的 Git 归属做首次读取。上节所述同路径 Git 元数据在首次读取前恰好损坏，仍是未实测边界，不要求另做实时监测，也不据此承诺能识别所有迁移变化。实际查询失败、读错项目、链接改向或重读/写前误用仍属失败。旧 `5e6a19753` 材料保留但不执行。

- **准备证据。** 用主检出私存 `REL-0.5.2/product-37-prep` 的 7 项交接和已核存模板，`sha256sum --strict --check SHA256SUMS` 均 rc=0；交接清单本身 SHA-256 `d4715c4afb36bf1d7e5bbaf4e86850350b61e4c0f2fc3c89985035b3f94f89b1`。`bash "$R/prepare-static.sh"` 退出 0（`$R/preparation.receipt:93`）。该回执第 49–53、64–66 行记录双方约 16.65 GB 可用、两份独立源码及新控制仓均为 `2bdd569f38b0c3ed01160795a0080e36c0111dfe` / `79ab039494499b4b8aae74d9719c1dd64e87ff15`、相对旧版 `0/1002`、总 4350 提交、镜像构建输入未改。两份源码只保留前版正式标签且干净，无远端及共享对象；宿主源码经映射只读核对。`$P` 为新宿主根内与 `source/` 平级的独立目录；`$R/paths-static.receipt:1–6` 预核新内外锁位置、原生记录和输出均为空，没有打开锁。未从在用或旧运行目录复用配置、锁、结果或仓库。
- **入口与原件。** 两份新 `INPUTS.sha256` 均 `sha256sum --strict --check INPUTS.sha256` 退出 0；`$R` 清单摘要 `0362d512d9c245e17033cfcac4e8173b47d1e870319439597f8c56f2b398d909`，`$P` 清单摘要 `cdc10f171397581b1d0e36b366c64f23a37c15f081e17eff1ec5937b2a8dc37f`。与私存 `product-revision-static` 对比，`gate.sh`、`product.sh`、`check.py` 字节相同，`identity.sh` 仅替换提交与树，`review.sh` 仅替换私有项目/会话期待值；改用本次参数，不换已核同一镜像、引擎或隔离设置。待授权唯一入口 `bash "$R/review.sh" run`；先核原生路径，再在新控制仓以完整 SHA 跑 `review P604 --dir "$fixed" --branch "$sha"`，与当前 dev 席位无关。预计原件为 `$R/{paths-run.log,paths-run.json,review.receipt,review.stdout.log}`、`$R/control/review-ledger/reviews/{P604.md,P604-verify.log}`，以及 `$P/{gate.receipt,stage-exits.log,container.log,podman.raw.log,inspection.log,cid,exchange/product.stages}` 和 `--keep` 留下的测试目录。未调用 `team`、容器或引擎做准备验证，未执行任何新检查、构建或模型；旧现场不动。
- **用原件补足第 101 组，不再跑该组。** 最终完整运行结束后先保全整个原始输出，再从日志给出的本次 `--keep` 工作目录读取且记录路径、摘要与固定行号：对应 `smoke.sh:26207–26217` 的 `m50-row.out`、`m50-row-sub.out`、`m50-row-off.out` 及 `m50-row.log`、`m50-row-sub.log`。逐项核两份日志确实记录各自目录的调用且各不超过一次、两份行输出都含且确为同一条 `M50P1`、缓存关闭后仍是同一行；同时检查输出没有命令报错。子命令状态没有单独保存在现有产物时，只记录能核实的实际输出、次数和套件总退出码，子命令退出码写未记录；缺文件、错任务或报错不按通过。连同 37 段的 `digest`、输出等价结果和 15b 段来源对照，一次收齐；不修改正式测试，不重跑同组。
- **仅在原件未覆盖时补查两种情况，未制作或执行附加测试。** 一是在同一 shell 成功识别独立仓库后、还未加载配置，切到该仓子目录；核首次读取确实不用旧位置的快查、实际重新查询的目录和所选来源，且仍读到同一个项目，不把它当成新项目的入口。二是在同一 shell 首次加载因明确所选文件不可用而真实返回非零、未执行该文件，恢复可用的获准来源后重读；分别保留两次状态、Git 调用和实际来源，核失败的首次读取已清除入口结果，第二次不借旧结果通过。已有正反例可证明的外库、链接、常规首次或写后重读不重复执行；两种情况若原件已能区分也不补跑。

## 10:43 UTC 派单 · 第 119 组测试修正独立静态审查（非实测）

**修正解决了首轮读结果过早的问题，未见范围外改动；修后没有实测。** 首轮本例应继续记失败：测试取样时确实为空；原命令后来留下了正确拒绝原因，但没有原命令退出码或实际耗时，不能据此补判通过。未触碰仍在进行的首轮；`2bdd569f3` 的材料已存，不执行。

- **证据与身份。** 主检出私存 `REL-0.5.2/{product-full-51c,product-51c-recheck}` 分别 `sha256sum --strict --check SHA256SUMS`，5 项与 3 项全通过，清单摘要分别 `7ade3921fcbc7ccfe7e30fb9b14e59d284b03518e3f4d82534f9c20106c73ee6`、`af4ca6394677dd4a84837d1737815955444df0844823a3711d0e5d1fbfa97810`。按 `local`/`source-check` 核父目录和新 `source/` 身份：独立 `.git`、非浅克隆、无远端和共享 Git 对象、含忽略项无改动、仅 `v0.5.1`；`rev-list` 为 4352 提交、与上版 `0/1004`，`git fsck --connectivity-only --no-reflogs --no-dangling`、`git diff --check HEAD~2 HEAD` 均 rc=0。`git rev-parse HEAD 'HEAD^{tree}' HEAD~2` 依次为 `9fe6c485a71ee4c7d77f266211caa96049186907`、`1376a9d7af0cb9be6f9e20ba215dc0e9ecdb3e3b`、`2bdd569f38b0c3ed01160795a0080e36c0111dfe`。`git diff HEAD~2 HEAD` 与逐提交统计：`89ef1e799` 仅 `tests/seat-interrupt.sh` 的第⑤例及 stub 的 `hold`（+15/−12），`9fe6c485a` 只新增 `docs/team/reports/P606-dev.md`（44 行）。0.5.2 版本、产品、规格、6e、37、其它用例与调用入口字节未改；首轮 `579ade5f5` 和 `2bdd569f3` 的该测试与 `cmd-interrupt.sh` 差异为空。
- **首轮原件说明了什么。** `product-full-51c/seat-interrupt.log:92–93,194–195`：取到空文本，审计断言为 3 行，主脚本 167 过、1 失败；`origins:2,4` 与第 195 行关联同一保留目录，`self.log:1` 最终明确拒绝向调用者自己或其祖先进程发信号；`seat-interrupt-flip.log:24` 为 20 过、0 失败；外层 `container.6821-6827.log:3–7` 记第 119 组 rc=1。首版 `seat-interrupt.sh:592–610` 后台启动、事后登记、只固定等 0.8 秒就计日志和读文件，没有 `wait` 取原命令的状态；因此外层没有该命令的退出码。`smoke.sh:29290–29300` 只记录主测试脚本或对照脚本的状态：主脚本失败、对照成功时保留前者的 1；两者都失败时后者可覆盖。这次外层 1 不是中断命令的状态。原件支持取样时尚未写入拒绝文本，不证明窗口登记曾晚于发现，也不证明实际耗时。
- **新顺序、状态与收尾。** `seat-interrupt.sh:206–207,220–224,348–351` 已将 `oc_win_set`、`oc_pane_set` 及 `TMP`、`PANES` 导出；`:599–604` 的 `env -u` 不清这些值，独立 Bash stub 可用。`:193–196` 在 `shift` 后收到 `interrupt dev2 ...`，`$2` 是 `dev2`，登记窗口和自己的 `$$`，成功才调用一次 `team`。它不 `exec`，仍是该命令的父进程；外层 `timeout` 不是登记目标。`common.sh:3467–3487,3606–3608` 从该窗口表取进程，`cmd-interrupt.sh:369–373` 在信号发送和审计前按真实进程父链拒绝并返回 2；`scripts/team:144` 直接返回该处理结果，没有把 2 改成 1。修订外层在启动前取审计基数，前台执行完才保存 `$?`、再读文件并对照审计行数（测试脚本 `:595–613`）；正常退出经 `hold` 和 `timeout` 保留，须同时为 2、命中完整祖先拒绝措辞、审计行数不增。登记不成退出 1，未能启动、超时或其他错误不能冒充通过；300 秒是进程组的异常上限，不是取样等待。该例不再把已等到结束的 PID 交给清理补发信号，并删本例模拟 pane 条目。以上是执行路径推演，不声称已观察到超时或无进程残留。
- **按规格验什么。** `openspec/specs/boundary/spec.md:860–932` 要求仅操作被证明的当前项目席位、调用者及其祖先不得被发信号、拒绝不写审计。本修订只让原祖先用例在真实结果后判断，不扩大或减弱产品要求；没有独立新增一次杀进程或对照测试。`seat-interrupt.sh:887–1015` 的十组还原/故意改坏对照和结果判定不变；这些既有对照不包含单独移除祖先拒绝，不能写成已实测捕获本例缺陷。最终提交完整检查时，保留该段主、对照及祖先拒绝原件，分别核真实退出 2 连同拒绝措辞、审计同值，以及主/对照计数和收尾；没有原件则如实未验。没有运行新测试、CLI、模型或容器，没有写入独立副本或首轮现场。

## 10:52 UTC 三处修订的完整检查材料已备（未启动）

**`9fe6c485a` 的完整检查材料已备，等首轮完整结果和另行授权。** 按 10:50 发布记录，前两处修订的 `2bdd569f3` 材料不再执行；没有新开验收，没有读取或改动首轮运行目录。

- **身份和入口。** 对私存 `REL-0.5.2/product-51c-prep` 8 项按清单核验退出 0，清单 SHA-256 `80ad643cc59817b3f8846710254e56459c7aea53391f9fae7b03a01112258d33`。由已核存 `product-37-static` 的准备脚本定点替换至本次交接、提交/树、差异范围和私有名称；`bash "$R/prepare-static.sh"` 退出 0（`$R/preparation.receipt:94`）。同回执第 50–54、65–67 行核两份只读独立源码及新控制仓均为 `9fe6c485a71ee4c7d77f266211caa96049186907` / `1376a9d7af0cb9be6f9e20ba215dc0e9ecdb3e3b`，共 4352 提交、相对前版 `0/1004`。`ci/` 和发布前工具镜像的输入未改，准备后两边各约 14.60 GB 可用；获准启动前重新确认余量。控制仓只放本次 P604 任务书副本，对整个候选执行原生 `team review P604 --dir "$fixed" --branch "$sha"`，不跟踪活动分支；P606 副本只供核对 51c 依据，不重复执行。控制和宿主结果目录各自独立，锁及原始输出文件仍不存在。
- **核对值与原件。** `$R`、`$P` 的 `sha256sum --strict --check INPUTS.sha256` 均退出 0，清单摘要分别 `50bfae51d302cd2527c33cdca253e4e3a35f0b9736f9964376f3b9241faa052c`、`b789ecb4351c713e9c9e4eb634d82c9d11e0c66f7b25a8b97eb8f21f5ef83d49`（回执 91–92 行）。`gate.sh`、`product.sh`、`check.py` 与核存模板相同；身份检查固定本次提交，使用同一镜像、断网、私有 PID、源码只读、无终端/空输入、原有 14400 秒时限。唯一待授权入口 `bash "$R/review.sh" run`。预计留存 `$R/{paths-run.log,paths-run.json,review.receipt,review.stdout.log}`、`$R/control/review-ledger/reviews/{P604.md,P604-verify.log}`、`$P/{gate.receipt,stage-exits.log,container.log,podman.raw.log,inspection.log,cid,exchange/product.stages}` 及实际留存的测试工作目录。本次只做语法/文件核对，未调用产品 CLI、容器、引擎、测试或模型。
- **三处按同一轮原件分别采证。** 第 24 组保留完整分组输出，核原文 `&&`、无占位符、两次实际加载的字面值检查和余八条；第 101 组沿用 10:20 节的 `m50-row*.out`、两份调用日志与缓存关闭对照，两个目录必须读到同一条任务；第 119 组保存完整 `seat-interrupt.log`、`seat-interrupt-flip.log`，按主日志留下的本次临时根取得 `self.log` 的拒绝原文，并核主日志的 `rc=2` 判定和前后审计相等行。另保留外层组结果，不能用它替代子命令返回状态，不能用最终可能有后续写入的总审计行数补造本例前后值。保留原件身份、摘要和定位行；未记录就写未记录。所有检查随将来一次完整运行取得，不在本轮另跑单段或补做对照。

## 11:12 UTC 首轮完整产品检查跑完，未通过

**BLOCKED: `579ade5f5` 跑到第 140 组收尾；6,329 项通过、4 项失败、23 项跳过。** 只有先前记录的第 24、101、119 组三处有失败，之后没有新增失败。首轮不重跑；包含三处修订的 `9fe6c485a` 尚未运行，不能沿用首轮的通过项宣布新版通过。

- **实际命令和状态。** 唯一入口 `bash "$R/review.sh" run`，原生调用 `team --config "$R/control/.pi/team/config.sh" review P604 --dir "$fixed" --branch 579ade5f5c36f0bac6415089fd746efa852a305d`，`$fixed` 是首轮独立只读检出。`review.receipt:1–2` 记 08:56:36 开始、11:12:32 完成，`native_review_rc=1`；后台回执为 1、8163.9 秒。`P604.md:9–14` 记检查命令实跑 8,153 秒、排队 0 秒、上限 14,400 秒，判 FAIL 而非超时。`container.log:1–32` 核只读源码、断网、私有进程、无终端，实际 Pi 1.12.0 / OpenSpec 1.16.0，身份检查退出 0。`container.log:283–285` 和 `product.stages:1–5`：`openspec validate --all` 23 项通过、0 失败、退出 0；随后 `TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep </dev/null` 退出 1。`container.log:7412–7431` 核收尾和汇总；`stage-exits.log:1` 是 Podman 1、日志写入 0，`inspection.log:1` 核固定镜像 ID、容器已退出且码为 1；`gate.receipt:16–18` 检视退出 0、外层检查退出 1。不是准备、镜像或宿主启动失败。
- **第 24 组（6e）是首处失败。** `container.log:1539–1552`：从另一个仓库读取渲染后的配置被拒，导致测试拿到空值而不是 `pnpm test && pnpm lint`；该组 11 过 / 1 失败。原因是原测试选错执行仓库，不是渲染丢了 `&&`（修订和判据见 09:21 节）。
- **第 101 组（37）是产品读路径未达调用次数要求。** `container.log:6153,6171,6186`：在根目录和子目录各读一条任务，各调用 Git 16 次，要求各不超过 1 次；该组 21 过 / 2 失败。已保留两份调用日志、两处读取输出以及不使用缓存的对照输出；次数失败不等同于读错任务。
- **第 119 组（51c）是测试过早取结果。** `container.log:6823,6827`：外层 0 过 / 1 失败。`seat-interrupt.log:92–93,194–195`：测试取到空文本、审计仍为 3 行，脚本 167 过 / 1 失败；最终 `self.log:1` 留下了祖先拒绝原文，原命令退出码未记录。`seat-interrupt-flip.log:24` 为 20 过 / 0 失败；外层退出 1 不能代替原命令的状态。没有把测试失败改计成产品通过。
- **23 项跳过均按原结果列存。** `observations/skips.tsv` 每条带 `container.log` 物理行号：6 项测试自身的低频自检因 `TEAM_META=0` 未执行；2 项需要在 tmux 内敲门；10 项检查干净检出不含的本机生成文件；1 项面板重建依赖在断网容器里无法下载；2 项分别需要不随源码分发的证据文件和容器运行时；1 项缺私有账本禁令名单；1 项缺本机元套件绿记录。`container.log:7408–7409` 明载低频自检实跑 0 段，旧绿记录过期未补。本轮没有单独跑性能测试、打包、安装、真实模型或发布。
- **原始记录与署名边界。** `$R/first-run-evidence` 保留 31 项（`sha256sum --strict --check SHA256SUMS` 退出 0），清单 SHA-256 `254402cfd2940618f08c16f6fffc9637303552610801dbc3dcc20a9c91ebfab5`。`cmp host/container.log control/P604-verify.log` 退出 0，两者 SHA-256 `7768cecdaad191fb5dbc78dae7f6c26602534cafc0015bb86985a302c0dd4af2`；`host/podman.raw.log` SHA-256 `43790f85e3b5661ade36f2d42bd6ac81b23d14a31fb8d6dd3eff87622157f13c`。原生 `P604.md:7,18` 保留其 `pm` 署名和缺少作者报告的提示：实际由 verify 从本席启动，`review.sh` 在专用控制库主检出调用，候选的 `cmd-review.sh:1643` / `common.sh:836–843,860–868` 从该目录推导为 `pm`，并非 PM 执行；该控制库只放 P604 任务书，原生查找不包含本报告。原件未修改，首轮目录、专用镜像及容器均未清理。

## 修订版启动前核对：独立 verify 工作树与报告位置

**可按 11:18 派单对 `9fe6c485a` 启动一次完整检查；本节只记录启动前实测，不是产品结果。** 唯一入口 `bash "$R/review-verify.sh" run`，从本人项目工作树启动；`team paths` 和原生 `team review P604 --dir "$fixed" --branch "$sha"` 都由同一脚本在专用控制库的 `.worktrees/verify` 执行，不设执行者变量。

- **身份和材料。** `product-51c-prep`、`product-51c-static` 的 8/15 项及先前两侧 12/11 项清单，`sha256sum --strict --check` 均退出 0。两份只读源码、专用控制库主检出及其 verify 工作树，均核到 `9fe6c485a71ee4c7d77f266211caa96049186907` / `1376a9d7af0cb9be6f9e20ba215dc0e9ecdb3e3b`；verify 工作树干净、其 Git 公共目录是此私库的 `.git`。新配置只改 `TEAM_DOCS_DIR=docs/team`。在私库 `docs/team` 只新增同一 P604 任务书，两份原生结果均不存在。`reports/P604-dev.md`、`reports/P606-dev.md` 与候选 Git 对象逐字节一致，对象分别为 `3bf9f5b845cd57ee8b08693d8e4b9f2931e75e4a`、`07250b32d9c88afa343a9eab315d60834cb8753a`；P606 只留报告，不单跑。
- **实际位置。** `bash "$R/review-verify.sh" paths` 退出 0；`$R/paths-verify-pre.{log,json,receipt}` 留原件，JSON SHA-256 `e85802148e094a834b857b56589fef39beeae830b1ff43b244b295a0a2735829`。`worktree=$C/.worktrees/verify`、`main_root=$C`、`docs=$C/docs/team`、`config=$C/.pi/team/config.verify-052.sh`、`worktrees=$C/.worktrees`、`spec_dir=$C/openspec`，`C` 为 `$R/control`。控制结果仍为空：`$C/docs/team/reviews/{P604.md,P604-verify.log}`；实际输出另取 `$R/{paths-run.log,paths-run.json,review.receipt,review.stdout.log}` 和 `$P` 的容器及退出记录。启动入口会再次读 `team paths`，位置不符则不启动检查。
- **只改发起侧。** `$R/verify-control.diff`、`$R/verify-config.diff` 留下脚本和配置差异；`$R/VERIFY-INPUTS.sha256` 共 9 项，校验退出 0，清单 SHA-256 `e05d7e2b52eb97aa7a01bc1cdfe975e95d9399285fd4e50b9b394dad8322e82f`。原清单、配置和脚本未覆盖。宿主 `gate.sh`、容器入口、隔离脚本及固定镜像输入与核存模板逐件一致，仍是独立锁、断网、私有 PID、源码只读、无终端、空输入、14,400 秒；运行时还会核实际容器隔离。本次预检核两侧同一磁盘余量 14,374,961,152 字节，项目锁、测试锁、原生和容器结果均未生成。未触碰首轮、未运行中间候选、自检、其它测试或发布。

## 12:10 UTC 派单 · 原生自检与性能参考材料已备，均未执行

**`9fe6c485a` 的自检及性能参考各有一次可复查的入口；完整产品检查仍是唯一已启动的作业。** 收到产品检查完成通知并由 PM 收存后，另行安排两项串行执行，不与产品检查或彼此重叠。本轮没有查询在跑现场，也没有调用引擎、容器、自检、性能脚本、模型或网络。

- **固定输入。** `REL-0.5.2/meta-perf-prep` 两项核对通过，清单 SHA-256 `a1fb4b85f1f0a6b128d00f7da36ed127e3b400dbe49ffbe965afc34d36a23e59`。新独立 `source` 与原产品检查同为 `9fe6c485a71ee4c7d77f266211caa96049186907` / `1376a9d7af0cb9be6f9e20ba215dc0e9ecdb3e3b`，4352 提交、相对上版 `0/1004`，仅 `v0.5.1`，无远端、共享对象、其它工作树、未跟踪或忽略项；13 份相关源码与候选 Git 对象逐件一致。其宿主父目录下分别建 `$M` 和 `$F`，未写 `source`。`bash -n`、Python 语法解析、`sha256sum --strict --check INPUTS.sha256` 均退出 0；两份清单各 27 项，摘要分别为 `a3c06f49d5496ac814a9d9bd0a338c12242bb73729af8687072d5a84936b7fe9`、`b5da4d8011486b298b12b0f85e973c35922a02dfbdd91aadbeb6fa163b317160`。`preparation.receipt:3–6` 记录身份、余量和空输出；约 13.22 GB 是同一块磁盘，不能相加。
- **自检入口仅一次 `env -i PATH=/usr/bin:/bin /usr/bin/bash "$M/launch.sh" run`。** 按 `meta-suite.sh:36–65,160–204` 与候选 CI 原生入口，在 `/work:ro` 上执行 `TEAM_SMOKE_NO_LOCK=1 TEAM_SMOKE_FAST=0 TEAM_META_RECORD_DIR=/e/records bash skills/teamsmith/tests/meta-suite.sh --tree /work --keep --out /e/records </dev/null`。由脚本自己从清单开启 `TEAM_META=1`、展开依赖，未选段替代、不用 `--snapshot`，不生成假历史。`static-plan.txt:3–5` 静态对得 6 组 `61b,51m,36,38m,40,0e` 加自动前导 `0,0b,0c,0d`；真跑的组数与断言以原生日志为准。历史和原生日志只写 `$M/exchange/records/{history.tsv,<时间>.log}`，不写活动项目。原生无 `--snapshot` 时标题写「活树」，实际冻结以只读挂载和运行前后完整 SHA/树记录为准。正式结果要结合原生退出、日志收尾、六组实际执行、36⑧/36⑨、与日志组数一致的一条七列历史及判据 `c715864b` 核对；不把条件跳过算过，不以旧记录代替。原脚本历史所列 `/work` 保持原样，另以宿主回执绑定本次源码和日志。旧记录过期未补跑。
- **性能入口仅一次 `env -i PATH=/usr/bin:/bin /usr/bin/bash "$F/launch.sh" run`。** 按发布清单第 1 节和 V245 原生方法，镜像内只执行 `TEAM_PERF_LOCK=/e/t/teamsmith-perf.lock TEAM_TMP_KEEP=1 bash skills/teamsmith/tests/perf.sh --in-container --tree /work </dev/null`，不在宿主替跑，不注入镜像的身份证明。原始输出 `$F/exchange/runner.log`、临时样本 `$F/exchange/t`，保留环境及首帧、帧装配、稳态窗格 CPU 三类原始读数；退出 3 或缺读数就记录无结论，退出 0 也逐项核数字是否印出。性能数值不设阈值，不作通过或失败判定。
- **隔离和停条件。** 两项均固定已验证的完整镜像 ID `dba00e998a3f8af4c543ab62cd2beecfcdbbe61ee954a0749256bfb848e0ef3a`，不拉取，容器只见 `/work` 和该次 `/e`、`/tmp`、`/var/tmp`，断网、私有命名空间、无宿主控制接口、无终端空输入；实际镜像、工具、挂载、进程与网络要由本次运行原件再证。宿主不调用 `review`、不碰外层项目锁或机器共享锁。自检顶层不取锁，其私有套件路径为 `$M/exchange/t/{teamsmith-smoke.lock,.teamsmith-smoke.lock.machine}`；性能只持 `$F/exchange/t/{teamsmith-perf.lock,.teamsmith-perf.lock.machine}`，原生可能检查的套件路径也只在 `$F/exchange/t`，入口要求不存在；伴随持有者文件同目录。两侧不预写任何锁或身份结果。每侧保留 `launch.receipt`、`source-{before,after}.log`、`container.log`、`podman.raw.log`、`inspection.log`、`cid` 及 `exchange/{bindings,stages.log,runner.log,post.log,namespaces.before}`。输入、私有身份、镜像、输出空白或余量低于沿用的 10,000,000,000 字节前置要求即停；运行或收尾异常保留原码和原件，不重试、不清理，不把结果混入完整产品检查。

## 12:32 UTC 派单 · 三路安装与同包核对材料已备，均未执行

**固定候选 `9fe6c485a` 的公开内容、三路安装和同包实装已备好命令及比对清单；尚无安装结果或发行包。** 只读取了另备源码，未查看在跑现场，未运行产品、自检、性能、安装、打包、容器或网络，未创建标签。

- **独立源码实测。** `REL-0.5.2/package-prep` 两项校验退出 0，摘要 `7749eddb743839019d30d29f2e1db3ec60ffc465cce45c8767f191812c7e8d44`。`$D/identity.receipt:1–5` 核父目录私有、独立 022 检出，提交 `9fe6c485a71ee4c7d77f266211caa96049186907`、树 `1376a9d7af0cb9be6f9e20ba215dc0e9ecdb3e3b`，共 4352 提交，仅声明 `v0.5.1`、相对上版 `0/1004`；无关联工作树、远端、共享 Git 对象或现用项目配置，前后含忽略项的状态均为空。`git ls-tree -rz`、`git cat-file --batch` 与磁盘逐件比较，4,629 份均为相同内容和属主，4,550 份 `0644` / 79 份 `0755`。`tracked.jsonl` 留下路径、内容摘要、对象、字节数及模式，SHA-256 `a0708285153765879a7fe89624a07dba3794d31aa82389bdea99c16e01148ff2`。新目录当时可用 11,641,880,576 字节，实际运行前再核。
- **发行包预期，不是实包数字。** 从本版 `package.json` 和 `skills/teamsmith/.npmignore` 直接推导，`pack.expected.json` 为 121 个文件、4,698,985 解压字节，110 份 `0644` / 11 份 `0755`；SHA-256 `992c92d3b60c2c0ca7527bcb956f6283feeb89d3d771fae8fd67cbcea9d76620`。五份 `SKILL.md`：Teamsmith 四件均 0.5.2，handover 为 0.1.0；`versions.receipt` 另核六处版本及 README 四个引用。保留 CLI、安装入口、面板和 `skills/teamsmith/tests/tmp-hygiene.sh`，其余 182 个维护测试不得进包。实际包用 npm JSON、tar 成员和安装后目录逐件对照该清单；大小、压缩字节、SHA-256、npm shasum 与 integrity 均待实际生成并核对，不以静态预期替代。
- **后续顺序。** `$D/plan.txt` 的 1a 先运行候选 `team version --check`，再用原生 `release-check.sh --root "$S" --names-file "$N"` 实际检查名单和三路安装；无本地标签时只允许 `v0.5.1` 与 `0.5.2` 不同、HEAD 领先 1004 提交两条失败。复用 V246 在原生清理前只读取私有目录的办法，核 npm、仓库安装、项目初始化每路五件真实目录或链接，共 15 项，不拦截清理、不补跑。1b 在另一私有目录用原生 `--self-test`，核两组各 4/4；测试标签只在脚本自己的测试仓。2 仅新打一个正式 tgz，核原包内容、权限、大小及校验值，实装这一个文件，核 CLI、文件和链接，保存同一原包。3 由 PM 提供本地附注标签后才用同一源码做普通 `openspec validate --all` 及带实际名单的 `release-check.sh --skip-install`，核两条预期标签差异消失；按 D290 复用同版实装及自测，不重复。任何差异留原件停报，不改候选、不重试。
- **隔离及交接。** `$D/plan.txt` SHA-256 `cc2a2700ca03711b6bde017c0d600f6a9b8eb42eb252b4e84a41e1b900883ff0`，15 条拟用命令通过 `bash -n`，未执行。各阶段只用独立 HOME、Git 临时身份、XDG、终端目录、TMPDIR、npm 空配置/私有缓存及前缀、离线且禁安装脚本，实际用户名不变。名单只在未来执行时传路径，不读、不复制、不留为证据。工具来源见 `tools.receipt`，仅核 Node ELF 与 npm / OpenSpec 安装文件，实际版本调用留给执行。`$D/SHA256SUMS` 13 项逐件通过，摘要 `b6c37c0a8100bdf293bf470ef0e30dd1d14ff8547e02d676fd0c4de27812fad8`。无新增执行工具，无真实模型或发布动作。

## 13:29 UTC 修订版完整产品检查通过

**`9fe6c485a` 的单次独立完整产品检查通过：OpenSpec 23 项通过；产品检查 6,334 项通过、0 失败、23 跳过。** 第 24、101、119 组三处修订均实测通过。仅对该候选作出判断，首版失败原样保留；发布尚未完成。

- **执行身份、命令和退出。** `$R/review.receipt:1–4`：`bash "$R/review-verify.sh" run` 从独立控制库 `.worktrees/verify` 调 `team --config "$config" review P604 --dir "$fixed" --branch 9fe6c485a71ee4c7d77f266211caa96049186907`，11:22:22 启动原生检查，13:29:35 完毕、原生退出 0；后台退出 0 / 7645.0 秒。`P604.md:3,7–18` 记 PASS、执行者 `verify`、实跑 7,630 秒、计时记录排队 1 秒、上限 14,400 秒，候选无未提交与被忽略运行文件，找到 `P604-dev.md`。`P604.md:68` 起实际引用作者报告，其正文与独立候选的 Git 对象逐字节相同。`container.log:1–32` 实测只读 `/work`、四处挂载、私有进程、断网、无终端/空输入，实际 Pi 1.12.0、OpenSpec 1.16.0，身份检查退出 0。`container.log:283–285,7386–7405` 和 `product.stages:1–5`：`openspec validate --all` 退出 0，随后 `TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep </dev/null` 收齐 140 组并退出 0。`stage-exits.log:1`、`gate.receipt:14–16` 核 Podman、日志写入、容器检查、外层退出均为 0；`inspection.log:1` 记固定镜像 ID、容器 `exited 0`、网络 `none`、PID `private`、无特权/TTY。
- **第 24 组：回读配置通过。** `container.log:1536–1549`，12 过 / 0 失败。原样写入 `&&`、无占位符、首次加载字面值相等、强制重建后仍不执行特殊字符，余 8 项均过。`brender-init.log:2`、`brender-force.log:2` 证实两次写的是同一测试仓；候选 `smoke.sh:5882–5904` 的两个加载调用都在该仓，分别断言返回的字面值。留存重建后的实际配置；初版配置被重建覆盖，初版字面值以运行时断言为证，未重新生成。
- **第 101 组：读到同一条任务，调用次数也达标。** `container.log:6138–6162`，23 过 / 0 失败；在根目录及子目录各只调用 Git 1 次（首版各 16 次）。`m50-row.log:1` 与 `m50-row-sub.log:1` 分别来自根和 `docs/team`；`m50-row.out:1`、`m50-row-sub.out:1` 和关闭缓存的 `m50-row-off.out:1` 都是真实 `M50P1` 任务行，三份逐字节相同，两个 `cmp` 都退出 0。不以次数代替内容，不补写独立子命令退出码。
- **第 119 组：命令退出后取到正确拒绝。** `container.log:6796–6800` 外层 2 过 / 0 失败。`seat-interrupt.log:92–93` 实测拒绝退出 2、审计仍为 3 行；`:195` 指向同次保留目录，`self.log:1` 直接记明目标为调用者自己或其祖先，未发信号。主日志 `:194` 为 168 过、0 失败，对照 `seat-interrupt-flip.log:24` 为 20 过、0 失败。外层摘要显示 169 和 21，是 `smoke.sh:29294–29295` 把带 `✓` 的内层汇总行也数了一次，不另算一条断言。
- **23 项跳过，不计通过。** `observations/skips.tsv` 保存全部原文和 `container.log` 物理行号。六项低频自检 `331,6134,6197,6210,6787,7130` 因 `TEAM_META=0`；两项敲门 `3603–3604` 缺调用方 tmux；十项本地生成的相位命令与技能 `4144–4153` 不在干净检出；`4475` 断网环境无法下载面板重建依赖；`4919,4928` 分别缺私有证据和容器内套容器运行时；`7112` 无私有账本名单；`7382` 无本机自检绿记录。`7383` 明载自检实跑 0 段，须另做过期后的独立自检；真实名单安装检查也未执行。没有跑独立性能、打包实装、模型或发布。
- **原件。** `$R/product-results` 保全 35 项；`sha256sum --strict --check SHA256SUMS` 退出 0，清单摘要 `d4a7b7d0ee4130c8a5d7a2ec777e5e5092f802e431e105c12e0a9ca3459c1035`。`cmp host/container.log control/P604-verify.log` 退出 0，两件摘要 `3e5949236ccbe0d6e901e7a45416f740a2898b6a04498e3a63229e90bd55efc7`；原生 `control/P604.md` 为 `b433a98793594dc7cb9412781f420f79e097a596c31c50fea665020fb7d5d811`，`host/podman.raw.log` 为 `e6bb7165ef38b04eb407d06cb14982702d709cc82ca8519ec0a8bdcdd4d99e9c`。另存 `observations/sections.tsv` 及三处固定行号索引；原工作目录、镜像、容器及首版原件均未改或清理。

### 计时勘误

撤回第 271 行将“后台退出 0 / 7645.0 秒”并列为执行时长的写法：7645.0 秒是后台启动至取回结果的间隔（`team-bg.ts:481–487`），不是测试耗时；实跑 7,630 秒、排队 1 秒见 `P604.md:10–14`，原生检查起止 11:22:22–13:29:35 UTC 见 `review.receipt:3–4`。保留原文，未重测，退出 0 不变。

## 13:55 UTC 派单 · P607 两张清单独立静态复核

**`c20eb5f42` 补齐原始日志明确指出的三处等待与 11 处路径引用；未实测修订版，自检不能判通过。** 两张表并未声称修复只改 `common.sh` 时这两组可能漏选的问题；该问题需单文件实测，不能以默认产品组本来会跑来替代。

- **身份及基线。** 独立副本父目录和源码身份与交接单相符，Git 公共目录为副本内的 `.git`，私存 `REL-0.5.2/{meta-9fe6-inventory,meta-inventory-recheck}` 两份校验各 4/3 项退出 0，清单摘要 `540131c6421061b13ce91cd48f2dd603302291b6bbeaf205e8e048440671d2ac`、`bce6559138fcaed507a78177adfbe02844f31539dc6776b0456e4b33e5ca0453`。`git rev-parse HEAD 'HEAD^{tree}' HEAD~3` 得 `c20eb5f4260b26b157c0e420458916ae803b2403`、`48bcba5eaa7c86a88286348e36c30627052274af`、`9fe6c485a71ee4c7d77f266211caa96049186907`；4355 提交、仅 `v0.5.1`、相差 `0/1007`，无远端、共享对象、未跟踪或忽略项。`git diff --check HEAD~3 HEAD` 退出 0，完整差异仅两表和作者报告（75 增 / 2 删）。原三份 `p98-check*.log` 两次 `cmp` 均退出 0，是同一批次在原表、副本、注入前目录得到的同样结果，不是三个独立批次。
- **三处等待按原扫描规则定位。** `p70-loop-green.log:1–10,70–74`：88 表项 / 91 循环；首个错位是 `smoke.sh:9966`，`9973` 再错一位，最后 `27344/30656` 被报未登记只是按出现次序配对的连带结果，原表已列。`section-guard.sh:44–105` 用同一文件内顺序、原 `while` 字面行、闭合 `done` 与 `cap=` 字面片段对照。`loop-inventory.tsv:44–45,94` 恰为三条插入，旧 88 项字节及相对次序不变。`smoke.sh:9965–9977` 两个计数各自从 0 开始：窗口轮询最多 150 次、每次等待 0.2 秒，目标消失才继续，查询失败或到限仍在均拒绝；旧 PID 探测最多 100 次、每次等待 0.1 秒，到限仍有 PID 只在状态为 Z 时接受。两者是轮数上限，不是墙钟上限。`flip-p310-lock.sh:257–269,289–295,379` 结果文件出现即停止，否则以实参 `tmo` 与已经过秒数比较，到限记原因并返回 4；默认 120 秒，379 行传 600，表内核原比较式而非写死 120。效果只针对 `verification:1105–1117` 的列存和故意加坏再恢复要求；本补丁没改运行中的显示和诊断，不能借清单补齐证明三处都满足 `1097–1103` 所说的逐轮进度与 `<n>/<cap>` 文案（相应代码仍无这个格式）。
- **11 处引用逐项对应 7 个精确路径。** `p98-check.log:8–18` 与源码对上：15b 的 `scripts/panel/draft-send.sh`（11436/11444/11457），`tests/tmp-hygiene.sh`（11463），`scripts/panel/panel.js`（11801/11802/11865），`scripts/panel/src/{data.ts,main.tsx}`（各 11865），仓库根 `README.md`（12388 点名，12389–12390 实际读）；12k 的 `templates/task.md.tmpl`（22772）。均为真实文件，表 141 行、表头和次序不变；仅 15b 的 8 个旧匹配后加 6 项、12k 的 7 个旧匹配后加 1 项，无通配扩展、无删旧匹配。前置关系不变：15b 仍需 `2,3b,5`，3b 再含 4、5；12k 无额外前置；按 `section-select.sh:280–285,392–431,672–745`，逐文件静态核原来已各自命中其它组（如面板 26、清理 0e、根 README 15c、模板 6d 和 15b），现在分别直接命中 15b 或 12k，未把原本要求全跑的文件变成少跑。两组原在 `--floor` 内；`smoke.sh:11862–11875,22847–22856,25602–25654` 的现有断言、条件跳过和故意改坏样本未变，不等于它们已在新版执行。
- **另有 `common.sh` 路径未直接声明，两组不能靠其它组读同一库来算覆盖。** 15b 在 `smoke.sh:11273,11924,12361` 通过 `W1_SKILL` 直接加载该库，12k 在 `:22793,22806` 用 `p24_read`（`:2103–2105`）加载库并实际调用 `scripts/lib/common.sh:6322` 的 `team_task_anchor`。两行旧新匹配均不含该路径，上述 11 条原输出也没指出它；`verification:1215–1217` 的逐段文本和已知变量扫描不证明这两处间接引用被覆盖。离线逐表核算只改该文件有 43 个匹配组，前导和声明的前置展开后 53 组，其中没有 15b/12k；选测代码还会按 Bash 结构合并不可拆段（`section-select.sh:297–305,415–429`）。目视 `smoke.sh:10887–12392,22763–22857` 的边界没有发现跨入这两组的结构，仍须用真正的单文件 `--paths` 输出核最终结果；不以静态数字替代。默认产品组或完整检查会编入这两组，单文件选择若最终确不包含，应交 PM 决定补声明再核，不在本轮擅改。
- **版次与须重验项。** 新树只改测试清单和不进包的作者报告。完整产品检查曾在 9fe6c485a 按 `TEAM_META=0` 无选段跑，产品代码、用例、镜像输入与正式包输入均未改；证据仍注明旧提交，不称新树已实跑或已正式接受。两张表不在包内（`skills/teamsmith/.npmignore:2–3` 只留 `tests/tmp-hygiene.sh`），包和三路安装的静态预期仍可用，但名单需对新账本检查、实际安装、唯一正式包实装和标签核验仍未执行。须对获准的最终树独立完成原生自检，核 0e 干净、改坏及恢复；36 原表/副本/注入前后、⑧/⑨及各跳过、输出的历史；用七个单文件核直接选择及前置，再单查 `common.sh` 确定是否漏选。未跑选择器、测试或任何产品命令，未查看在跑现场，未启动性能、安装或发布。

## 14:02 UTC 派单 · 八个单文件选测实测，未运行入选测试

**已在 `c20eb5f42` 证实：只改 `common.sh` 时实际选出 53 组，漏选使用这个库的 15b、12k 两组。** P607 新列的七个文件都直接选中对应组；凡选中 15b，前置组均齐。此处只核选择结果，不是自检通过，也未改表。

- **唯一执行入口与证据。** 在已核独立源码根目录，依派单把八个路径逐一带入 `env -i PATH=/usr/bin:/bin HOME="$D/h" TMPDIR="$D/t" XDG_CONFIG_HOME="$D/config" XDG_CACHE_HOME="$D/cache" XDG_DATA_HOME="$D/data" XDG_RUNTIME_DIR="$D/run" /usr/bin/bash skills/teamsmith/tests/section-select.sh --paths "$p" </dev/null`。均仅执行一次，八个退出码都为 0、stderr 均空、`decision=RUN`、全表 `sections=141`（各 `queries/<编号>/stdout:1–3`），实际入选数以 `keys` 为准。`source-before.log` 与 `source-after.log` 逐字节一致，`c20eb5f4260b26b157c0e420458916ae803b2403` / `48bcba5eaa7c86a88286348e36c30627052274af`、独立 Git、无远端/共享对象、含忽略项仍干净。`$D/RAW-SHA256SUMS` 核 42 项原件（各命令、路径、stdout、stderr、rc 与两份源码状态），摘要 `02c36f149091b58b156f02a39b09c8c78598a4b1fde28f2ce6bf3fd7e7e0cdbf`；外层清单 `9b0c95b9fddb6d416ba98ad74333aaa55685f834f755b77e57bf11a8fca7ecc9`。两次整理摘要的断言未识别原输出的表格、同项多重理由，保留未完副本；只重新解析原件，未重新查询。

| 记录 | 单个变更路径 | 实际入选组数 | 与两组有关的实际结果 |
|---|---|---:|---|
| 01 | `skills/teamsmith/scripts/lib/common.sh` | 53 | 无 15b、无 12k（`stdout:4–56` 为 53 个键的完整理由） |
| 02 | `skills/teamsmith/scripts/panel/draft-send.sh` | 14 | 直接选中 15b（`stdout:15`） |
| 03 | `skills/teamsmith/tests/tmp-hygiene.sh` | 14 | 直接选中 15b（`stdout:14`） |
| 04 | `skills/teamsmith/scripts/panel/panel.js` | 27 | 直接选中 15b（`stdout:17`） |
| 05 | `skills/teamsmith/scripts/panel/src/data.ts` | 24 | 直接选中 15b（`stdout:17`） |
| 06 | `skills/teamsmith/scripts/panel/src/main.tsx` | 24 | 直接选中 15b（`stdout:17`） |
| 07 | 根 `README.md` | 36 | 直接选中 15b（`stdout:21`） |
| 08 | `skills/teamsmith/templates/task.md.tmpl` | 17 | 直接选中 12k 和原先已声明的 15b（`stdout:16,20`） |

- **直接匹配、前置与联选分开核。** 逐条解析正式 `reason=<key>` 后与最终制表符清单逐项比对，均相符，未按子串判断入选。02–08 每项都已有前导 `0,0b,0c,0d`，并有 `needs:15b` 引来的 `2,3b,5` 及 `needs:3b` 引来的 `4`；八组输出均无 `coupled:` 理由。01 虽然也包含 `2,3b,4,5`，却来自其它匹配及其前置，不能把它们算成 15b 已选；12k 也未入选。结合上一节直接加载和通过 `p24_read` 加载的源码证据，现可确认只改公共库的选择漏项，交 PM 处理。未执行 `--check`、`--out`、`smoke`、正式自检、性能、容器、模型、安装或发布；未查看原自检现场。

## 14:11 UTC 派单 · 公共库单文件漏选已复验证实修复

**`0e66a4502` 上只改 `common.sh` 会选中 55 组：原 53 组和次序全部保留，只新增直接使用该库的 15b、12k。** 仅查一次选单，没有运行入选测试，也未重查上轮七个文件。

- **仅两笔续修。** `REL-0.5.2/meta-common-recheck` 三件核对通过（清单 `67685775d15b1eca08d5af7de41561355a14e272c7b1d21ba2fe595c7f029d91`）；上轮 PM 收存 `meta-c20-single-path` 的外层及原件清单均校验退出 0。新独立父目录、源码和 `.git` 身份对交接单一致。前后 `git rev-parse HEAD 'HEAD^{tree}' HEAD~2 HEAD~5` 都是 `0e66a4502ad6134954bd3db511a5a12efd9f8622` / `324373a0c88f5c114228d5e35500e8d786d6f731` / `c20eb5f4260b26b157c0e420458916ae803b2403` / `9fe6c485a71ee4c7d77f266211caa96049186907`，4357 提交、只见 `v0.5.1`、相差 `0/1009`，无远端、共享对象、项目配置、未跟踪或忽略项。`git diff --check HEAD~2 HEAD` 退出 0；完整差异留在 `two-commits.diff`。`8ae8a1768` 只在 `section-paths.tsv:111,155` 各追加同一精确路径和读取说明，旧匹配、表头、行序、前置不变；`0e66a4502` 只追加作者报告。15b 从 `smoke.sh:11273,11924–11925,12361` 直接读库并加载配置；12k 从 `:22793,22806` 经 `p24_read`（`:2103–2105`）加载并调用 `team_task_anchor`。没有新的产品或发行包输入变动。
- **同命令、同输入，逐键对照。** 按上一节的空环境命令，唯一参数 `p=skills/teamsmith/scripts/lib/common.sh`。原件 `$D/{command,path,stdout,stderr,rc}`：退出 0、stderr 空、`stdout:1–3` 为 `RUN / sections=141 / keys=55`；`:24,33` 的 15b、12k 原因均为该精确路径，不是前置或结构联选。旧查询 01 保存的完整 53 组与本次 55 组逐键比较，确认新增 `15b,12k`、移除 0 组、原有理由全部保留。原来已有的 `2,3b,5` 此次各增加 `needs:15b` 理由（`stdout:8,11,10`）；`4` 照旧由 `3b` 带入（`:9`），12k 无前置。正式 `reason=` 和最终逐键输出相同，无 `coupled:` 理由。
- **原件及边界。** `$D/SHA256SUMS` 覆核 13 项退出 0，清单 SHA-256 `0b819dc1f7d8b4df6e0a26bf5817edeb6617d119c8c5703c248c3a927a34a2ba`；新 `stdout` 为 `0b62209bd107840556d423841f3c6d1dffbf556072936300a313617d6c0ec718`，`comparison.tsv` 为 `bab438d151165b8bac2d208a714d9328ac231435df383dfb1b693ab03c548170`，含每组新旧行号与理由。`source-before.log` 和 `source-after.log` 逐字节相同。未查询或改动仍待收证的原自检，不执行入选组、新自检、性能、安装或发布。

## 14:16 UTC 派单 · 0e66a4502 自检及性能参考材料已备，未启动

**新版 `0e66a4502` 的两项检查分别备好专用目录和一次执行入口；本轮均未启动。** 原自检结果须先按原派单收存、确认停止，新材料获准后才可另排；旧性能步骤不启动。不以这些准备材料或此前单文件选测替代自检结果。

- **固定源码与输入。** `REL-0.5.2/meta-0e66-prep` 2 项、`meta-perf-static` 18 项分别 `sha256sum --strict --check SHA256SUMS` 退出 0，清单摘要 `735a16cdd894ba4123d748e8ee9a60bdc23870efac29a0facc1eb5dd04e065c0` 与 `157af557a44a671e0ab754dc8b14bebb53a3cadbb65df508008d6d2b1c12ff0d`。新副本父目录及独立源码身份与交接单一致；`git rev-parse HEAD 'HEAD^{tree}' HEAD~5` 为 `0e66a4502ad6134954bd3db511a5a12efd9f8622` / `324373a0c88f5c114228d5e35500e8d786d6f731` / `9fe6c485a71ee4c7d77f266211caa96049186907`；4357 提交、与前版 `0/1009`、仅 `v0.5.1`，无远端、共享 Git 对象、在用配置或任何工作区差异。两版 `git diff --check` 退出 0，仅两表及作者报告有差异。14 份输入源码逐件与新 Git 对象一致；其中 `section-paths.tsv` SHA-256 `9af73b3a17ea093c87248f7c052987d73abaa1f8f52162521194daed0b54d621`、`loop-inventory.tsv` 为 `bac34c01b9b87ff616550961c35fa78aa45cae592bc4379ac4df28f895cd19d3`，均列入两份清单，余 12 份与原模板摘要一致。
- **只换本版输入。** 在新宿主父目录下新建 `$M`（自检）和 `$F`（性能）；两份 `INPUTS.sha256` 各 28 项、校验均退出 0，摘要分别 `1283b64902eead520746beecb23cdb58dfed21b7042e7bf267fcc75a193fe56e` 与 `9c7067d9364ed4c1f813007a27f820fd6977dc8fe4bba605d9aff2a1c6023af4`。启动器仅调整目录名称和历史计数，容器身份检查仅调整 SHA/树；`run.sh`、`check.py`、6 个指定镜像及引擎输入逐件与核存模板一致。`preparation.receipt:3–6` 记录身份、同一磁盘可用 12,525,944,832 字节、Bash/Python 语法通过、结果和临时子目录为空。未查询实际引擎、容器或旧运行目录。
- **以后只按原入口各一次。** 获准后从本席工作树执行 `env -i PATH=/usr/bin:/bin /usr/bin/bash "$M/launch.sh" run`：仍由原生自检选择六组及自动前导，保留完整原生日志和历史、一组一组核通过与跳过，尤其 0e 的干净/故意改坏/恢复及 36 的原表/副本/改坏对照、⑧/⑨；判据仍是 `c715864b`。自检实证通过且容器退出后，才可按后续安排执行 `env -i PATH=/usr/bin:/bin /usr/bin/bash "$F/launch.sh" run`，分别留首帧、帧装配和稳态空闲 CPU；缺读数即注明，数值不设验收阈值。计划和结果目录沿用 12:10 节，均不写在用项目。启动前再核 ≥10,000,000,000 字节、前项已停止、私有目录及输出为空、完整镜像 `dba00e998a3f8af4c543ab62cd2beecfcdbbe61ee954a0749256bfb848e0ef3a`；实际断网、只读源码、私有进程、无宿主控制接口、无终端/空输入以新运行原件为准。任何前置、执行或收尾异常都停并留原件，不重试、不接着测性能、不触共享锁。不重跑完整产品、安装、模型或发布。

## 14:39 UTC 原候选工具自检已结束，未通过

**BLOCKED: `9fe6c485a` 工具自检收齐 10 组，211 项通过、8 项失败、3 项跳过。** 第 0e、36 组的 7 项失败已有记录；最后第 61b 组新增 1 项失败：故意改坏配置版本号的脚本没有匹配到旧写法。该结果不能证明产品写错版本号，但 P607 只改两张表，不能修复这一处。旧性能未启动；`0e66a4502` 仅备材料，未启动新版检查。

- **命令、边界和实际停止。** 唯一入口 `env -i PATH=/usr/bin:/bin /usr/bin/bash "$M/launch.sh" run`，容器内 `TEAM_SMOKE_NO_LOCK=1 TEAM_SMOKE_FAST=0 TEAM_META_RECORD_DIR=/e/records bash skills/teamsmith/tests/meta-suite.sh --tree /work --keep --out /e/records </dev/null`。后台退出 1；3675.4 秒是启动到取回后台结果的间隔。`records/history.tsv:1` 实际自检用时 3664 秒，`exchange/stages.log:1–4` 原生起止 13:38:50–14:39:54 UTC、`meta_rc=1`、`post_rc=0`、容器退出 1；`host/launch.receipt:1,7–9` 确认 Podman 1、日志写入 0、检查和后置源码核验 0；`host/inspection.log:1` 确认固定镜像且 `exited 1 none private false false`。`host/container.log:1–32` 证空输入、无终端、私有进程、仅回环、只读源码、实际 Pi 1.12.0 / OpenSpec 1.16.0、私有临时目录和不取锁；`exchange/post.log:1–5` 证私有命名空间不变且未见其它活进程。前后源码回执逐字节一致，为 `9fe6c485a71ee4c7d77f266211caa96049186907` / `1376a9d7af0cb9be6f9e20ba215dc0e9ecdb3e3b`，独立干净；没有超时或隔离失败。
- **组与历史分开核算。** 原生日志 `records/2026-12-30T13-38-50Z.log`（下称 `meta.log`）第 24/32/44/56 行前导 `0,0b,0c,0d` 分别 3/5/9/9 项通过；`:85,246,258,304,327,357` 六组 `0e,36,38m,40,51m,61b` 依次为 23/3/0、117/4/3、2/0/0、42/0/0、1/0/0、0/1/0（过/败/跳）。`meta.log:365–371` 的 10 段、211/8/3 与组内增量一致。原生历史一行、七列：开始时间、`RED`、`/work`、容器内原生日志路径、3664 秒、10 组、`c715864b`；最后一个值与独立源 `git log -1 --format=%h -- skills/teamsmith/tests/meta-suite.sh` 相同。没有新绿记录。
- **0e 失败 3 项；36 失败 4 项、跳过 3 项。** `meta.log:63,66,69` 分别是干净回执、普通故意新增等待还原、盲区新增等待还原；原表 88 项对应 91 处循环（`checks/p70-loop-green.log:1–9,70–74`），三个结果仍记失败。`meta.log:88,90,102` 的 36① 分别是原表、表副本、注入前目录的检查，同样缺 11 处引用（`p98-check` 三份相同）。`:239–244` 的 36⑧ 计一条失败，内层 `p148-shape-probe.log:23,30,37,41,44,147` 为 141 过/5 败/0 跳：产品面和混合形状各两条非零/有 `bad`，修改字面跳过规则的对照一条仍红，均沿用同一未登记路径错误。`:245` 的 36⑨ 实测 CI 入口 21 过/0 败/0 跳（`p326-workflow-entry.log:22`）。`:89,91,103` 三次跳过均为各自检查找不到本地生成的 `.pi/skills`，未算通过。
- **61b 新增失败是测试脚本没有改到目标。** `meta.log:347–357` 对内层退出 1 计 1 项；`checks/p238-routing-flip.log:6` 的未改树对照 1616 项通过、0 失败；`:390–414,491` 记录 `no-shape-number` 匹配 0 处、对未改对象的 `heal` 检查退出 0、外层 211 过/5 败。这五条都是该次替换未发生的连带结果：目标未匹配、没有预期非零、没有点名预期断言、init 与 bootstrap 两条预期失败均未出现（`:402,409–412`）。`:104,126,143,308` 的其它 `FAIL` 行是故意改坏对象后的内层输出，不计入这 5 项。只读对照 `tests/lib/model-routing-flips.py:143–147` 与候选 `scripts/lib/cmd-project.sh:482,555`：旧脚本匹配直接写 `$cfg` 的完整行，本版两处实际写 `$tmp_sh` 和 `$ftmp`，仍传版本值。所以先交 PM 处理旧测试定位，再独立验证故意改坏能同时报出 init、bootstrap 两条及还原结果；不从这次结果判产品写错，也不把未成功的故意改坏算通过。内层临时日志路径已不存在，保留外层原文，不补造、不重跑。
- **原件。** `$M/meta-results` 保存并校对 43 项，`sha256sum --strict --check SHA256SUMS` 退出 0，清单摘要 `363101e93517d88dcfa60859f0443e2e98ca2b6e2cb3f438c4effa19e18f1618`。原生 `meta.log` SHA-256 `65b95b8d53236219a38da0c4218e36e43e06f365ddb64e6b38b742f22077bab2`、历史 `dc1fb914cd02db429459b582851fbc30fa72be9ba485822470aa911f9a554239`、`p238-routing-flip.log` `3ef52574bdee062591e3ba8f17c5d11daeef1303ca31d9da3bd5107c7fffa4d5`；两个旧证据子集 4+2 项逐件 `cmp` 与本轮保存原件一致。运行目录、容器、镜像、原件及新版准备材料均未清理。未运行性能、发布包、安装、标签或发布。

## 14:48 UTC 派单 · P608 命中位置已修，配置生成失败仍可能被误判为测试通过

**BLOCKED: `1ed38a3b4` 的新测试目标准确且唯一，但原判据仍允许 `init`、`bootstrap` 在配置尚未写出时因无关错误退出，而该次故意改坏检查通过。** 本派单要求排除这种通过方式，因此停在独立静态复核，没有准备新版执行目录或启动任何检查。这里是源码反例，不是已观察到新版运行误判。

- **来源、范围与准确命中。** 私存 `REL-0.5.2/meta-1ed3-prep` 2 项、`meta-0e66-static` 18 项均校验退出 0，清单摘要分别 `f6347d0f4665b5cebac5b5bc3ee3f3d7ec754c8cf902f782874f575385578c62`、`6f894f8ce6c71e46c65dabb0686117445ae42c6e4dacbb341c6afe713ef0e5b2`。按交接单核新副本及独立 `.git`，`git rev-parse HEAD 'HEAD^{tree}' HEAD~2 HEAD~7` 得 `1ed38a3b4de7116144a7aca1535664a6d810b798` / `2e6f22b40ca6048a8c7927a6d407f300fe8ee4e1` / `0e66a4502ad6134954bd3db511a5a12efd9f8622` / `9fe6c485a71ee4c7d77f266211caa96049186907`，4359 提交、相对前版 `0/1011`、仅 `v0.5.1`、无远端、共享对象、配置、工作区或忽略项差异。两段 `git diff --check` 均退出 0。续修只改 `model-routing-flips.py:146–147` 与新增 P608 报告；P607 报告和两表逐字节不变。`ast.parse` 通过，读字面串只在 `cmd-project.sh:482` 匹配 1 处，上一行有续行符，替换保留重定向和 `then`，但未实际运行改写或改后 shell。`cmd-project.sh:831–840`、`cmd-bootstrap.sh:378–387` 证明两入口共用首次创建，`:540–555,846–853` 的重建写 `$ftmp`，不受改写影响。原唯一命中、语法及两个点名断言均未删除。
- **反例与判据缺口。** `task-model-routing.sh:1151–1157` 仅将两次命令各自的退出码放进 `RC` 并打印；`:1314–1321` 不检查 `RC`，直接读目标文件的版本值，文件没生成和文件已生成但缺正确值都会比较失败（`common.sh:1025–1027,1062–1066`）。例如两个新目录在故意改坏那轮均于临时文件发布前遇到落盘同步失败，`cmd-project.sh:497–506` 使两个目标文件都未发布；`:833–837` 与 `cmd-bootstrap.sh:384–392` 均不能把该失败变成已成功写出配置。随后该组仍可打印同样的 `FAIL heal-init-shape-number` 和 `FAIL heal-bootstrap-shape-number`，整体退出 1（`task-model-routing.sh:43,1731–1732`）。外层 `:1639–1644,1697–1699` 只需改写成功、脚本语法正常、退出 1 和两条名字；恢复要求 `:1719–1727` 对此例只核源码摘要，不重新跑。未改树的原生基准先通过也不排除改坏这轮发生新的写盘错误。因此，两条名字不能独自证明两个命令确实写出了错版本号。建议让原判据先核两入口成功写出可读的配置，再区分版本值错误与未创建，保留两条点名检查；不扩大产品或其它自检范围。
- **可复用与仍缺。** `git diff --exit-code` 确认相对产品检查所用 `9fe6c485a` 的产品脚本、模板、镜像输入、CI、打包入口均未变；全 140 组的原通过证据仍只对应原提交，本次不重复。相对 `0e66a4502` 两张表不变，前次单文件选单证据可沿用原版次；这不等于新版自检通过，也不能替代实际名单、三路安装或同包实装。新副本及核存模板未改，不启用旧性能，不重跑旧自检，不安装、打包或发布。

## 14:57 UTC 派单 · 无配置反例复验通过，5159fb799 材料已备未启动

**`5159fb799` 拒绝了“只有两条同名失败、配置并未生成”的旧误判。** 复核通过只限这一个反例和本轮差异；两个入口实际写出的版本值、还原和完整自检尚未运行。新自检和性能材料已分别备好，未启动旧版或新版检查。

- **版次与续修。** 私存 `REL-0.5.2/meta-5159-prep` 两件校验通过，清单 SHA-256 `6f41483a181e71b6933e1e2108f77e149882e5213ac5d695625d54b5ae14c4c9`；已收 `meta-0e66-static` 的 18 项同样通过（`6f894f8ce6c71e46c65dabb0686117445ae42c6e4dacbb341c6afe713ef0e5b2`）。新独立父目录、源码和 Git 公共目录经核；`git rev-parse HEAD 'HEAD^{tree}' HEAD~2 HEAD~4 HEAD~9` 得 `5159fb799bcc26cb0e33585756ad48cfc5a48ff0` / `263f6a004d4cc7a89c47d0ae450065b17f04fc2f` / `1ed38a3b4` / `0e66a4502` / `9fe6c485a`（后三项实核完整 SHA）。4361 提交、相差 `0/1013`、仅 `v0.5.1`、无远端、共享对象、项目配置、工作区修改和忽略项。两处 `git diff --check` 退出 0；`c6f14062` 只替换两项判据，`5159fb799` 只追加 P608 报告第 47 行起勘误，撤回原第 13 行的说法。
- **新判据读实际文件，只影响 61b。** `task-model-routing.sh:11–12,34–41,1592–1600` 先在子运行保存导出位置，退出时在清理前复制到该次 `flip-evidence/no-shape-number`，父运行等子进程退出后才判定。`:128` 加载同树 `scripts/lib/common.sh`；`:1697–1709` 每入口同时要求原名失败、该次唯一普通配置文件、读回 `TEAM_CONFIG_VERSION` 字面值为 `{{CONFIG_VERSION}}`。该值来自 `config.sh.tmpl:31`，`common.sh:7069–7083` 只替换传入参数；不拿任意非零退出或别的错值作证。普通 61 用 `--select`，不进入 `if has flip`（`smoke.sh:30610–30623`、`task-model-routing.sh:13–18,1576`）；61b 才用 `--flip`（`smoke.sh:30637–30652`），其未改树基准和 `:1314–1321` 两条读回 2 的断言保留。产品文件、两表、Python 改写定位未动；原产品完整检查与单文件选测证据沿用原版次，不重跑 140 组，不当成新自检通过。
- **最小离线实测。** `$D/command` 记录唯一执行 `env -i ... /usr/bin/bash "$D/compare.sh" </dev/null`。假导出目录仅有两处项目目录、无任何配置；两边共用一份只含两条原名 `FAIL` 的输入。`origins.tsv` 绑定原 Git 对象、行范围和逐段 SHA-256：旧版 `task-model-routing.sh:1697–1699`，新版 `:1697–1709`，两版原 `check()`（`:43`）和配置读取依赖的五个函数（`common.sh:998–1067,7353–7358`）逐字节相同且由 Git 原取。只运行这两段原判断；`stdout:1–4` 旧版 2 过/0 败，`:5–8` 新版 0 过/2 败；后台未启动，载体退出 0，stderr 空（原判断结果是两条 `FAIL`，不是用载体退出冒充结果）。`$D/SHA256SUMS` 核 11 项通过，摘要 `47de97d94acbc1e2ac0a23e5aa7dff4946d91ad4046e1e5f831018ebe3ffb4b1`，`stdout` SHA-256 `ede9ea6a01d25d53bdd66aace7881e372f75d0895096befebe99df1ec134681f`。未调用产品、CLI 或整套测试。
- **新版材料。** 两个新目录 `$M`、`$F` 仍仅复制已核模板，启动器调整路径、身份、SHA/树与 4361 提交计数；隔离脚本逻辑、引擎/镜像输入及容器运行入口逐件相同。两侧 `INPUTS.sha256` 各 30 项（含两表及 `task-model-routing.sh`、`model-routing-flips.py`），校验退出 0，摘要分别 `7c9fbe357f25151b6daea8f7933c120eae1d1e5a777c9420426bd435c1db062c`、`60ee7c49192ec46ac2b0201aa26f99b1ee1e41dcd703d89e2310be95521854f6`。各 `PREP.sha256` 绑定 `template.delta` 与 `candidate.delta`，摘要分别 `b8f1bf644e6ebf8af75fbbfb284f2aa1db75700fcc816c5d7e6aa50464925b68`、`a703505d3ed250f584a7b3a944ced44a0c29424e55c3a1df6be5fb8953eb993f`。`preparation.receipt:4–6` 留两侧同盘余量 12,355,710,976 与 12,354,457,600 字节、语法通过、空输出。未访问旧工作根或改变镜像。
- **后续只各允许运行一次。** 等 PM 核准，仍从本席分别 `env -i PATH=/usr/bin:/bin /usr/bin/bash "$M/launch.sh" run` 和 `env -i PATH=/usr/bin:/bin /usr/bin/bash "$F/launch.sh" run`；自检证实通过且容器停止后才取性能参考，沿 14:16 节核空间（至少 10 GB）、固定镜像和实际隔离，异常保留原件、不重试、不接下项。完整自检原生日志要留 0e、36 全部原要求及 61b 的未改树基准、唯一匹配、语法、两条 `CONTROL` 读回值、两项以原名校验的结果和恢复前后摘要。两条原始内层 `FAIL` 在 `flip-no-shape-number.log`，应在同一次运行的私有目录被原生清理前随原件保存；若来不及保留，只注明缺失，不重跑、不用外层摘要冒充内层原文。性能只记录首帧、帧装配和稳定空闲 CPU，不设性能阈值。未启动容器、引擎、安装、打包、外部访问、模型或发布。

## 15:39 UTC 派单 · 5159fb799 三路安装与同包核对材料已更新，未执行

**本候选预期发行包仍是相同的 121 个文件；实际安装与打包尚未执行。** 两份新增报告不在包声明的范围内，四份修订维护文件都在排除清单内，预期包的逐文件路径、字节和权限没有变化（`tracked-delta.tsv:2–7` 与 `pack.expected.json`）；实际 tar 与安装目录仍须另验。15:04 自检未查看、等待或改动，本节不启动性能参考。

- **新独立源码。** 私存 `REL-0.5.2/package-5159-prep` 两项、`package-static` 13 项清单校验退出 0，清单摘要分别 `d104e34e1b55acbe302eadeaba05b77931ac3dfa434d57dfc20a6ba83181cb10`、`b6c37c0a8100bdf293bf470ef0e30dd1d14ff8547e02d676fd0c4de27812fad8`。新 `$D/identity.receipt:1–7` 核私有父目录及独立 Git 目录；`5159fb799bcc26cb0e33585756ad48cfc5a48ff0`、树 `263f6a004d4cc7a89c47d0ae450065b17f04fc2f`、4361 提交、相对唯一 `v0.5.1` 为 `0/1013`，前后均干净（含忽略项），没有远端、共享对象或项目配置，当时余 12,176,506,880 字节。第一段脚本在核完 4,631 件磁盘字节、模式和属主后退出 1：把有缩进且带引号的技能版本行当成顶格无引号（`prepare.stderr:1–5`、`prepare.py:55–97`）；五份技能的版本行实际均在第 6 行。保留首段五项原件于 `FIRST.sha256`，不重扫全部文件。续查比较旧清单与新树对象及权限、重新读取六份变化和五个版本值，退出 0；最终 4,552 件 `0644`、79 件 `0755`，`tracked.jsonl` SHA-256 `a10df61797587aa5390ae19f3d9c56d9668decd09881d2661bb6c1fee6843420`。
- **可复用与须重验。** `tracked-delta.tsv:2–3` 新增 P607/P608 报告在包声明目录之外；`:4–7` 两表、配置写入检查及其改写脚本在旧排除清单第 77、95、137、172 行。`package.json`、`.npmignore`、发布检查和公开内容扫描脚本均未变；`pack.expected.json`、排除清单、五技能及版本材料与旧准备逐字节相同（预期 121 件、4,698,985 解压字节、110 件 `0644` / 11 件 `0755`，只保留 `tests/tmp-hygiene.sh`）；工具静态文件摘要符合同一份收据。复用的是预期和隔离做法，不是安装、名单实测、包字节、自测或标签结果。
- **拟用命令未改，固定输入与提示已更新。** `$D/plan.diff` 只两处差异：固定提交、树、4361 提交及 `0/1013`；未建本版标签时只预期 `release-check.sh:227` 的 `v0.5.1` 与 `0.5.2` 不同和 `:235` 的领先 **1013** 提交，期望退出 1，两条原文字面预期在 `untagged.expected.txt:1–3`。15 行拟用命令逐字节未变，`bash -n` 退出 0；实际版本与三路安装、脚本自测、唯一原包装好再实装、PM 提供本地附注标签后的短核顺序仍如 12:32。`plan.txt` SHA-256 `5d0f17ed910c1406852eff4849184868891c49a9ae9e01d26a6f568624e0c011`，`plan.diff` `816ea0882ff9233d049ae51adaf984ee36693c132678b3ea64a62692606d88b8`；新 `$D/SHA256SUMS` 23 项通过，摘要 `69dfb294779aa310330ff996ed8ead60a2dc88062a69900cbe6ec49185b14e17`，首段清单摘要 `fcfa2b28c91f89a3f21d25cde58b97efd2578f02c1761484d1c03486806fa707`。未读取实际名单，未运行安装、打包、发布检查、模型或产品，未建标签或推送。

## 15:04 UTC 派单结果 · 5159fb799 独立工具自检通过，容器已退出

**`5159fb799` 的独立工具自检通过：10 组，219 项通过、0 项失败、3 项跳过。** 这次确实从初始化和引导安装两个入口各读到了故意留下的未替换版本值，两个原名失败均已在同一次运行原样保存。容器已退出 0；这不是新一轮完整产品检查、安装验证或发版。

- **同次执行与隔离。** `v274-meta-5159` 后台只执行一次已核 `env -i PATH=/usr/bin:/bin /usr/bin/bash "$M/launch.sh" run`，由私有 `$D/capture.py` 在原调用外只读取证，不改变入口、环境、原文件或退出码。`host/launch.receipt:1–7` 15:06:24 UTC 起、16:06:48 停，运行、日志、检查、后核均 0；`native/stages.log:1–4` 自检 15:06:26–16:06:47，原生 `native/history.tsv:1` 记 `GREEN`、3621 秒、10 组、`c715864b`，以此为自检耗时，不取后台回执时间。`host/inspection.log:1` 固定镜像 `dba00e998a3f8af4c543ab62cd2beecfcdbbe61ee954a0749256bfb848e0ef3a`、容器 `23a79dcbbf0214c10434050eced2bd2bbb33a3bd70ef83a72afbdc99ca40add2` 为 `exited 0 none private false false`；`host/container.log` 核四个实际挂载、只读 `/work`、空输入、仅回环、无终端、无有效能力、仅 1/2/4 三个可见进程，实测 Pi 1.12.0、OpenSpec 1.16.0。四个命名空间与宿主不同、内侧前后相同，`native/post.log:5` 无额外活进程；前后源码收据字节相同。私有锁只解析未取得，主日志第 14 行显示 `no_lock=1`；没有接入在用项目或模型。
- **覆盖与所有跳过。** 主原始 `native/2026-12-30T15-06-26Z.log:24,32,44,56,85,240,252,298,321,343` 依序为前导 `0/0b/0c/0d`（3/5/9/9 过）和 `0e/36/38m/40/51m/61b`（26/121/2/42/1/1 过），均 0 败。三条总计跳过皆在第 36 组 `:89,91,103`：真树、表副本、变体树都没有本机生成的 `.pi/skills`，未记作通过。第 51m 组在 `:310` 另有内部说明，不计入该组 `:321` 的 SKIP0。`:351,353,362` 收尾计数、结论和原生历史相符；`:358–360` 与 `observations/not-selected.tsv` 逐一保留 131 个未运行键，不把它们算成通过或这三条跳过。
- **上次失败的三组已验证。** 0e 在主原始 `:63–68,85` 实测 91 行清单与 91 个循环配平，新增未登记循环会被点名、撤销后恢复；36⑧ `checks/p148-shape-probe.log:148` 为 147/0/0，36⑨ `checks/p326-workflow-entry.log:22` 为 21/0/0。61b `checks/p238-routing-flip.log:3–8` 未改树基准 1616 过、0 败；`:390–392` 唯一命中、语法通过，故意改坏后内层退出 1；`capture/flip-no-shape-number.log:711,740` 原名 `FAIL heal-init-shape-number`、`FAIL heal-bootstrap-shape-number`，`:742–743` 71 过 2 个预期失败且导出位置和外层 `:395–396` 相同。外层 `:397–404` 两个入口各读回确为 `{{CONFIG_VERSION}}`、各自断言通过、还原前后源摘要一致；`:481` 为 216/0，主原始 `:342` 的 31 次故意改错均按名称失败并还原。外层打印的五条内层 `FAIL` 摘录均处在相应受控失败段，不是此次自检失败，另有同次完整的目标内层日志，不以摘录补证。
- **原件与采集。** `$D/command` 保存实际命令，`$D/capture.tsv:1–25` 保存时间、源路径与设备/节点号；`capture.py` 每 0.25 秒仅查本轮 `/e/t` 对应目录，以只读文件描述符按偏移复制字节，不更改清理。`:24` 在原路径仍存在时已保存完整 69,246 字节和两个失败名，`:25` 记录同长度摘要、启动器退出 0，未留驻进程。第 656 行有一处非 UTF-8 字节，首个阅读器因此停止，随后只按原字节核对两条完整目标行，原件未改；另一次证据阅读器将预期内层失败误当外层失败，修正读取后从各测试段的原始边界核实，未重跑自检。`$A/SHA256SUMS` 61 项校验通过，摘要 `288a1040bce4a0d555e56e036ebf3712a91faf46f0e3c12ea85e3282aa1a5de3`；内层 SHA-256 `daa21b7926f545828ea8b1888d737e323610a94576211f53739f739b7b22c956`，外层 `05b520148e9fa1f4631e114e03d2c00c5191162b9fcef041f62838f65ab58c8d`，主原始 `578d7e65110c7dfdbddeccf1daa2bb523140944a76a46400968ee7178af9b3d0`，出错及重读收据同存。
- **下一项。** 按 15:04 授权只在此报告单独交付、复核性能专用空目录、30 项输入清单、固定镜像和余量后执行一次性能参考。不重跑产品或工具自检，不安装、打包或发布。

## 15:04 UTC 派单结果 · 5159fb799 性能参考已取得，容器已退出

**同一候选的一次参考测量已完成：交互首帧中位 2832 ms，帧装配中位 1154 ms，稳态窗格 CPU 中位 0.00%。** 三类读数均有原始样本，无缺读；只作参考，不参与通过或失败判定。

| 读数 | 原始样本 | 本次中位 | 依据 |
|---|---|---:|---|
| 交互首帧 | 2835、2832、2720 ms，三次独立启动 | 2832 ms | `checks/panel-cpu.log:4`、`native/runner.log:14,22` |
| 帧装配 | 1185、954、1154、1126、1175 ms，五次打印 | 1154 ms | `native/runner.log:12,23` |
| 稳态窗格 CPU | 0.49%、0.00%、0.00%，同一 6 秒窗口三等分 | 0.00% | `checks/panel-cpu.log:5–13`、`native/runner.log:15,24` |

- **口径。** 稳态窗格 CPU 的全窗均值是 0.165%，中位 0.00% 不等于全程没用 CPU。另行打印的进程树 CPU 111.012% 是 GNU Time 同次进程树 `(10.27 秒 user + 8.48 秒 sys) / 16.89 秒 wall`，不等于稳态窗格或整机占用。`checks/p12cpu.time:1–2` 的 143 是采样后脚本主动向被测窗格发 `TERM` 收取进程树统计（固定源码 `panel-cpu.sh:271–292`）；性能脚本、容器和后置检查都退出 0，没有把被测进程退出误作套件失败。
- **执行与边界。** 原生 `env -i PATH=/usr/bin:/bin /usr/bin/bash "$F/launch.sh" run` 只执行一次，先前自检已退出并单独交付。实际为同一固定镜像 `dba00e998a3f8af4c543ab62cd2beecfcdbbe61ee954a0749256bfb848e0ef3a`、只读 `/work` 的 `5159fb799` / `263f6a004`，三个可写挂载各属本轮；镜像、挂载身份、私有命名空间、仅回环、空输入和退出均由 `host/container.log`、`host/inspection.log:1`、`native/bindings:1–9`、`native/post.log:1–5` 核实。`host/launch.receipt:1–7` 启动 16:12:56、停 16:13:32 UTC，余 12,160,528,384 字节，运行及后核全 0；`native/stages.log:1–4` 性能入口 16:12:57、收尾 16:13:32（35 秒）；后台取回用时 40.2 秒不作测量用时。仅用本轮 `/e/t` 的性能锁，不取共享锁；前后源码收据字节相同，后核无额外活进程。`native/runner.log:3–11,13,17` 记录 32 可见逻辑核、CPU 配额 `max 100000`、起始负载 7.32（采样日志另记 7.69/8.32）、Node 24.22.1、tmux 3.7b；Pi 1.12.0 和 OpenSpec 1.16.0 由容器入口确认。
- **交接。** `$A/SHA256SUMS` 29 项校验通过，摘要 `76df68da406a9a22469388e631d78fe1774f7f09a486777d923a5f58305d2486`；`native/runner.log` 摘要 `a49e3ea4821a313e662a155c35cdfde64282d46691b8bb6ed1c1aa66a91a4edc`，`checks/panel-cpu.log` `85af3d7905b88370129ab25a2b2f4a7e4cbbbc65d2526e9ee680b7e49ca514b2`，`checks/p12cpu.time` `8111b04bff12eab4bcef9cfa16e5f7cb091a5da2118da0743f784d6595393385`。30 项输入及 PREP 校验通过，镜像和运行目录及原始日志保留。无补跑、未测真实模型或在用项目，未执行安装、打包、名单实测、标签或发布。

## 16:15 UTC 派单结果 · 5159fb799 三路临时安装与公开内容已实测

**1a 的实际结果符合预期：本地版本检查退出 0；发布检查 28 项通过、2 项未建标签的预期差异、0 项跳过，退出 1。** 三路各五份技能均读到并核对，安装目录和试装包由原生脚本删除。外层取证程序在计数时重复计算了一条内层成功提示，因而退出 1；这不是第三项原生失败。原件保留，仅读原输出核实，未重跑。没有执行后续自测、生成最终发行包、建标签或发布。

- **一次执行，两条原命令。** 本席 `v274-release-5159-1a` 先执行 `/usr/bin/bash "$S/skills/teamsmith/scripts/team" --config "$P/empty-team.sh" version --check`，16:19:45.772–16:19:46.143 UTC，`version.rc:1` 为 0，`version.out:2–5` 为磁盘代码、SKILL.md、CHANGELOG 均 0.5.2、指纹 `ba596ecf4acd`。再执行 `/usr/bin/bash "$S/docs/team/tools/release-check.sh" --root "$S" --names-file "$N"`，不带跳过选项，16:19:46.144–16:19:52.470，`release.rc:1` 为 1。`*.argv`、`*.times`、`*.out/.err/.rc` 分别保存命令、时间、输出与真实退出码，两条 stderr 均空。`release.out:15,17,60` 原文为「最新 tag（v0.5.1）≠ package.json（0.5.2）」「HEAD 领先最新 tag v0.5.1 1013 个提交」和 28/2/0，两条逐字与 `untagged.expected.txt:1–2` 相同，`release.out:16` 上版是当前提交的祖先。
- **公开内容和名单已查。** `release.out:6–12` 六处版本一致；`:25–29` 扫描实际 4,631 个文件、8 条名单、0 命中且标注名单查过；`:33–34` 账本范围实际扫 3,677 件，`hits=0 names=ok user=resolved`；`:38–43` 公开面六项均通过。名单仅核路径可读非空、以路径传给原生脚本，未读、复制或记录其内容；临时目录未留下 `names.clean`。
- **三路各五份均从实际安装读取。** `release.out:46–57` 为 npm 本地试装、仓库 `install.sh` 和用已安装 `team` 初始化项目的原生结果；全局及项目内 `team help` 退出 0，项目模型映射与传入值一致，未出现废弃键；未启动模型。`observations.json:2–9` 记录三路在原两条命令结束前的取证时间与同一临时根。`npm.jsonl` 为五个实际目录；`global.jsonl` 为指向冻结源码的五个软链接；`init.jsonl` 为指向该次 npm 临时安装的五个软链接。五份都为 teamsmith、teamsmith-init、teamsmith-worker、teamsmith-config、handover，逐路核类型、实际指向、权限、大小及 SHA-256，各 83,719 字节、15/15 文件吻合，见 `route-verified.tsv:2–16`；`check-receipts.py` 仅读保存记录及独立源码，未再安装。原生临时根、试装包均已清除，不把这项当作最终发行包的全文件核对。
- **原退码和异常不改写。** `background.log:1–5`、`background.receipt:1–2` 保留外层退出 1。`run-1a.py:194–200` 把 `release.out:28` 的内层扫描成功提示也计作外层通过，读成 29；原生 `release-check.sh:249–252` 把内层输出加两格缩进后转印、本层只在第 252 行记一次通过。`release.out:28–29,60` 可对照，`native-verified.tsv:1–4` 和读证命令 `check-receipts.rc:1`（0）区分原生 28/2/0 与外层程序退出 1，未改来源或消费掉原异常。
- **隔离与交接。** `$S` 固定 `5159fb799bcc26cb0e33585756ad48cfc5a48ff0` / `263f6a004d4cc7a89c47d0ae450065b17f04fc2f`，4361 提交、唯一 `v0.5.1`、`0/1013`；前后身份、引用、工作树和空白状态字节相同（含忽略项），无远端、共享对象、真实项目配置。`env.json` 为独立 HOME、XDG、Git 身份、终端目录、临时根、npm 本地配置/缓存及离线、禁生命周期脚本；子进程 `022`，无容器和共享锁，启动前可用 12,155,318,272 字节。`$P/SHA256SUMS` 38 项通过，摘要 `2d020be54e6e845cdbf4daab9282422313091f6833f57701f8ed838d42c5f94f`，`release.out` `135e37a15698dbba75b4fb334ef985a4ddb46956bde411a0256dbc4e478d642d`，`background.log` `5645a8767a6ce8005e4a2c81ef716a89066dba13ac60d1e62fbb99847587c7e2`。1b、最终发行包、标签短核及发布不在本次授权内。

## 16:23 UTC 派单结果 · 5159fb799 发布脚本自测通过

**发布脚本自测退出 0：A 组四项都发现、没有遗漏；B 组四项都通过。** 只验证了脚本能发现故意制造的问题，以及如何判断标签。测试标签只在脚本的临时仓库，不能证明本候选已有发布标签或最终发行包已核验。

- **一次原生执行。** `v274-release-5159-1b` 在新私有 `$P` 内执行 `/usr/bin/bash "$S/docs/team/tools/release-check.sh" --root "$S" --self-test`，没有传正式名单或 `--skip-install`；`selftest.argv` 留实参，`selftest.times:1–3` 记录 16:25:42.915–16:26:00.615 UTC、实跑 17.700 秒，`selftest.rc:1` 和后台回执均为 0，stderr 为 0 字节。按原文字段及原生汇总核对，未数成功符号。
- **逐条结果。** `selftest.out:2–5` 四处故意改坏均以退出 1 命中预期：内网地址 `[net]`、编译缓存 `[file]`、装错技能 `install.sh`、版本不一致；`:14` 为抓住 4、漏掉 0。`:8–10` 临时仓的可达标签 `v0.5.2` 正常选中、标签段零失败，不可达的 `v9.9.9` 只点名提醒；`:11` 临时仓 HEAD 领先可达标签一个提交时，恰好这一条报错，退出 1。`:15–16` B 四项全过，原生给出自测通过。
- **隔离与清理。** `env.json` 为与 1a 设置相同、路径全部新建的离线环境，实际用户名不变，子进程 `022`，无正式名单、真实模型、容器或共享锁。`before/after` 的身份、引用、工作树列表和含忽略项的空白状态逐件一致，固定 `5159fb799bcc26cb0e33585756ad48cfc5a48ff0` / `263f6a004d4cc7a89c47d0ae450065b17f04fc2f`、仅 `v0.5.1`、4361 提交、`0/1013`，无远端或共享对象；前后余量 12,150,484,992 和 12,129,439,744 字节。`cleanup.json:2–5` 私有临时根仅剩 Node 编译缓存，未留原生自测仓、试装目录、临时包或 `names.clean`。`$P/SHA256SUMS` 25 项通过，摘要 `0d10052c512ab0527c2718c9d24a2705dba257b8eae1621347ff57df547e4541`，原始 `selftest.out` 摘要 `769b7cd648e1af71c38d4a783650cc49d12e208285db5cc81b63d7d4dc629414`。1a 未重跑，未另安装、打包、建候选标签、推送或发布。

### 更正第 393 行：三路安装取证只发生在第二条命令运行期间

第 393 行「在原两条命令结束前」改读为「在第二条发布检查命令运行期间，第一条版本命令已结束」。保留原文。1a 原件 `version.times:3`：第一条于 16:19:46.143 UTC 退出；`release.times:1,3`：第二条运行于 16:19:46.144–16:19:52.470。`observations.json:2–6`：npm 16:19:50.232、仓库安装 16:19:50.788、项目初始化 16:19:51.950，三次均在第二条命令内。互核见本轮 `1a-correction.tsv:1–7`，不改变 1a 读数或结论。

## 16:28 UTC 派单结果 · 唯一 0.5.2 发行包已生成并离线实装

**仅生成一个 `teamsmith-0.5.2.tgz`，同一个文件已离线实装，121 个文件的内容、大小和权限全部匹配。** 打包、安装、实装后的 `team help` 和 `team version` 均退出 0；版本输出 `teamsmith 0.5.2`。外层脚本误把帮助标题的冒号当成必需，退出 1。用原始输出和保留的包复核了这一处，未重打、重装或重跑命令；未建标签、未上传、未发布。

- **先核包，再安装同一件。** `pack.argv` 在独立冻结 `$S` 下唯一执行 `npm pack --json --pack-destination "$P/package"`，时间 16:31:30.410–16:31:31.012 UTC；`pack.out:3–10,618–619` 记录 `teamsmith@0.5.2`、一个 1,580,269 字节的文件、解压 4,698,985 字节、121 件、无捆绑依赖。npm 文件列表逐件核路径、大小和模式；按 tar 成员直接读 121 份文件，不解开到项目里。`expected.json`、`source.json`、`tar.json`、`installed.json` 逐字节相同，SHA-256 `992c92d3b60c2c0ca7527bcb956f6283feeb89d3d771fae8fd67cbcea9d76620`；110 件 `0644`、11 件 `0755`，五份 `SKILL.md` 在包中，维护测试目录只保留 `tmp-hygiene.sh`。
- **实装与命令。** 核完上述包内容后，`install.argv` 在独立空目录执行 `npm install -g --prefix "$P/exact" "$T"`，16:31:31.039–16:31:31.392 UTC，`install.out:2` 为添加 1 个包。`bin.json:2–10` 证实 `exact/bin/team` 指向本次实装的可执行 `lib/node_modules/teamsmith/bin/team.mjs`（`0755`）。`help.out:5–13` 实际标题 `Groups` 及其八组命令，`version.out:1` 为 `teamsmith 0.5.2`；真实四条 `*.rc:1` 均为 0，四份 stderr 均空。事后只读查实装目录的全部文件和目录，无多项或漏项（`installed-post-completion.json` 与 `installed.json` 相同），未再次调用已装命令。
- **异常原件与处理。** `background.log`、`failure.json:2` 保留外层退出 1：`run-2.py:204` 写的是 `Groups:`，而固定源码 `skills/teamsmith/scripts/strings/help.en.tsv:17` 本来就是 `Groups`，与实装输出一致。原运行因此没有形成 `archive-final.json`；`check-receipts.rc:1` 为 0，只读已保存的输出与实际包，用 `archive-post-completion.json` 补证，不改原运行脚本、回执或输出。`verified-from-originals.json:3–20` 区分四条原命令与外层退出。
- **保留的唯一原包。** `archive.json`、`archive-before-install.json`、`archive-after-install.json`、`archive-post-completion.json` 一致：同一设备和节点、同一大小、同一三种校验值，npm 返回值吻合。SHA-256 `bdccd561fcda70ac36cc1ddc7dc343740c000c45f77db98d7c268b4314f559b8`；SHA-1 `17e19148322f72fea4516df931c17636382be9ce`；integrity `sha512-3rHdGkyHK6yA+sVHBu3e3sGCU8lWggzuIWAzRMexNRDnykp+OvKTBtphG5FDAtXbmr4XwpEbAXFMrG9foBXzAA==`。不重建、不替换，下一步只可核对此文件。
- **隔离与交接。** `$S` 仍为 `5159fb799bcc26cb0e33585756ad48cfc5a48ff0` / `263f6a004d4cc7a89c47d0ae450065b17f04fc2f`，前后引用、工作树、Git 身份及含忽略项的空白状态一致，唯一引用标签为 `v0.5.1`；启动前余 12,144,676,864 字节。`env.json` 为新离线 npm、禁生命周期脚本、独立 HOME/临时目录/终端/Git 身份，子进程 `022`。`$P/SHA256SUMS` 56 项通过，摘要 `a83aaf3a4450936f44198cff3ac01be26eefe035f96ea0d8191ed2e996d41f45`；含唯一原包、四条命令输出、外层失败及只读取证原件。未查真实名单、未启动模型，未建候选标签、推送、上传或发布。

## 16:38 UTC 派单结果 · 本地附注标签、同一原包、规格及公开内容复核通过

**独立检出的本地 `v0.5.2` 指向已验的 `5159fb799`，离线实装过的原包未变。** 普通规格检查 23 项通过、0 失败；发布前检查 18 项通过、0 失败，唯一跳过的是已实测的安装。未建或改标签，未重新打包、安装或自测，未发布。

- **本地标签与源码。** PM 私存 `REL-0.5.2/tag-5159-prep` 5 项校验通过，清单摘要 `18e3e2fc45fb630e48bb985a041691cfab47fea4e46210fccda042e4f69e8e68`。`before.tag:1–7` 和 `after.tag:1–7` 字节一致：类型为 `tag`，对象 `850ba9591b354b1c6d4084c46c56dbee118ef7e3` 指提交 `5159fb799bcc26cb0e33585756ad48cfc5a48ff0` 和树 `263f6a004d4cc7a89c47d0ae450065b17f04fc2f`。实际标签原文与 PM 提供件逐字节相同（只保存原文摘要，不输出作者），`git ls-tree -rz` 结果与 HEAD 及 `$D/tree.z` 一致。相比第 2 步的引用清单只增加该标签；本轮前后引用、Git 目录身份、关联工作树与空白状态（含忽略项）一致，标签只在这份独立检出内核对，未写项目主仓标签。
- **同一原包。** 第 2 步 56 项原件校验通过；`before.package`、`after.package` 和第 2 步 `archive.json` 字节相同。唯一文件仍是 `package/teamsmith-0.5.2.tgz`，设备及节点 `61:496197424`、1,580,269 字节，SHA-256 `bdccd561fcda70ac36cc1ddc7dc343740c000c45f77db98d7c268b4314f559b8`，SHA-1 与 SHA-512 integrity 也一致；npm 原清单仍记录 121 件、4,698,985 解压字节。第 2 步的 tar 与实装清单摘要仍为 `992c92d3b60c2c0ca7527bcb956f6283feeb89d3d771fae8fd67cbcea9d76620`，无打包或替换原包动作。
- **规格，第一条命令。** 在 S 用实核的 OpenSpec 1.16.0 JS 入口执行 `/usr/local/bin/node "$O" validate --all`，不加 `--strict`；`openspec.times:1–3` 为 16:42:16.107–16:42:16.348 UTC，`openspec.rc:1` 为 0，`openspec.out:24` 23 项通过、0 失败。`openspec.err:1–226` 是 225 条需求文字过长提醒和 1 条 Purpose 提醒（第 178 行），不是规格失败；不把这次普通检查说成严格检查。
- **公开内容，第二条命令。** 规格退出 0 后才执行 `/usr/bin/bash "$S/docs/team/tools/release-check.sh" --root "$S" --names-file "$N" --skip-install`；`release.times:1–3` 为 16:42:16.349–16:42:19.578 UTC，`release.rc:1` 为 0，stderr 空。1a `release.out:15,17` 的版本不符、领先 1013 提交两条在这次消失；新 `release.out:15–17` 为版本相符、标签可达、HEAD 就在标签上。`:25–29,33–34` 公开 4,631 件与账本 3,677 件零命中，实际名单已查、`names=ok user=resolved`。`:46,49–50` 唯一跳过是明确的 `--skip-install`，复用同一候选的 1a 三路安装、1b 自测及第 2 步同包实装证据，未把跳过计为通过。
- **交接。** `v274-release-5159-tag` 后台退出 0；新私有 `$P` 的命令只承接已核的离线环境，子进程 `022`，启动前余 12,132,261,888 字节，未读或复制名单内容、未触及共享锁或在用配置。`$P/SHA256SUMS` 31 项校验通过，摘要 `20d6135928a30735ed486dd662bd5646a29dd8f3c72b16976ece7b7a5e92ff87`；`openspec.out` `c33266dc0ffa58254dc8bbb80e03d15bcdec237bc72b848561a24a75afd2a286`、`release.out` `a83d0c106d9ea615305d250ab9429584b25c457133f6632ffa9805af3427e5c7`。未联网、打包、安装、改标签、推送、上传或发布；合入后的复核不在本次范围。

## 16:50 UTC 派单结果 · dev 合入后只读复核通过

**实际合入 `f90e2cba7` 带入本版全部 18 件变更，没有覆盖后续开发。** 16 件与通过发布检查的 `5159fb799` 完全相同；另两份技能指引只更新第 6 行版本号，保留 dev 的规划说明。`f90e2cba7` 不是发布版本；0.5.2 仍对应 `5159fb799` 和已经实装的唯一原包。

- **复核对象。** `REL-0.5.2/merge-5159-prep/SHA256SUMS` 摘要 `0696b2728402fd184cf445f44b2d79b5bcfb18ddb3374cac816bd2bca50d2d48`，13 件实核通过。只用 `checkout` 指定的 X，身份 `61:496221019:755:1000`，不进同目录的 `prepared`。X 的工作树、HEAD 和索引单列，Git 对象库共用；首次准备因误设必须为独立克隆而退出 1，`first-preflight.txt` 已留。随后仅以 X 为 Git 读取入口，禁止可选锁和延迟拉取，不读共享仓库的运行状态。`before.parents:1` 和 `after.parents:1` 同为 `f90e2cba7aecf049b45e2695bed64113c8325e96 86d6478aef3fb70fd404d0262d3d8db7881318ef 5159fb799bcc26cb0e33585756ad48cfc5a48ff0`，`before.trees:1` 为 `3329637248314795d3c7718e20a86bca05567ef1`，`before.base:1` 为 `c7caef7a9e1fe8c6cfde8c1d28ddbb000762231d`；前后含忽略项状态均为空。
- **每件实际变更。** `parent1-to-merge.raw` 是 `git diff --no-renames --raw --no-abbrev HEAD^1 HEAD` 原始输出；与 `base-to-release.raw` 对照，18 个路径完全相同（新增 4、修改 14），其余 4,659 路径的 Git 对象、类型和权限均与合入前 dev 相同。`changed-files.tsv:2–19` 逐件对照 `git ls-tree -rz`、落盘字节、大小和实际权限（16 件 `0644`、2 件 `0755`）。16 件与发布提交完全相同；`skills/teamsmith-init/SKILL.md` 与 `skills/teamsmith/SKILL.md` 的落盘也与合入树一致，并经逐行字节核对，只将合入前 dev 的第 6 行由 `0.5.1` 改为 `0.5.2`。`skill-version-only.diff:1–14` 是完整差异，原规划说明一字未改。
- **差异的来源。** 合入提交相对发布提交差 67 个路径：`docs/team/` 50 个、其他 17 个。`non-ledger-provenance.tsv:2–18` 比对共同起点、两父和结果：15 个路径在发布侧未动，合入结果等于原 dev；余 2 个就是上述两份指引，非版本文字来自原 dev。17 个路径与共同起点到合入前 dev 的非账本变更集合完全相同。`dev-history.txt:1–5` 列出已有开发提交；本次不将互动 Agent 提案、规划留存说明等已有开发内容计入 0.5.2。
- **证据适用范围。** 采用 V246 报告第 9 行的只读复核方法。按 D297、D330，本段仅确认实际 dev 合入；`release-parent.tree.z` 与第 3 步已核 `tree.z` 字节一致，发布证据仍只覆盖 `5159fb799`，不覆盖合入提交中的后续开发。按 D226，前一段规格为 OpenSpec 1.16.0 的非 strict 检查；按 D290，不重跑产品、自检、安装或打包，也不把复核等同于发布授权或远端核实。
- **原件与保留。** 私有 D 下 `merge.bwcTIOmu`（`61:496230353:700:1000`）里，`verify-merge.command:1` 是实跑命令，`verify-merge.rc:1` 为 0，stderr 为空；`verified.tsv:1–9` 存结论，29 项 `SHA256SUMS` 校验通过，清单摘要 `f74f80b04e4df421162046514a3491df3562380cf266712bd78f16ba9e8e4ec9`。合入检出 X 已完成取证，仅留到 PM 接收并保全原件，不作为发布输入；第 3 步的发布检出 S 与唯一原包仍保留供正式发布和核对，不替换。X、S 以及未使用的 `prepared` 本轮均未清理，也未改标签、分支、远端、配置或发布。
