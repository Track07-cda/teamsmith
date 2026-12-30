# V274 · 0.5.2 完整产品检查准备

agent: verify · status: BLOCKED · time: 2026-12-30 UTC

branch: `task/V274-release-052-product` · PR/MR: —

**准备作业在构建前停止；未构建镜像，未启动完整产品检查。** 两份源码的目录身份均与交接一致，本地独立检出已通过源码检查。准备脚本把宿主源码的 Git 检查放到了宿主 Bash 中，但指定的宿主路径无 Git。首错在验证脚本，不是候选源码或构建错误；未重试。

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
