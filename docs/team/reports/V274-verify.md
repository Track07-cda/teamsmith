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
