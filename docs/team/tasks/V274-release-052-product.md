---
id: V274
title: 独立执行 0.5.2 完整产品检查
agent: verify
deps: V273
category: verify
phase: opsx-verify
change: -
specs: verification
anchor: none (infra) — D289、D330 指定版本的发布前产品检查
branch: task/V274-release-052-product
---

08:16 UTC · **核收 60c4c47b6、cb7363a63，原验证人继续未做的准备，不另起任务。** PM 用第一次运行后即已独立生成、保存的清单在原件处复比，六份全符。`build-continued.sh:21` 抄错的是六行中的第四行 build.sh，不是第六行；下一次报告附一句更正，保留原文。直接使用主检出 `.pi/team/state/evidence/REL-0.5.2/product-preflight1/SHA256SUMS`（六项相对路径，在原证据目录以 `sha256sum --strict --check` 核），不要重新手抄校验值或以现在的文件重建基准。第二次脚本及回执亦已另存 product-preflight2。不要覆盖两次原件。先静态核对续办脚本与已提交版本、实际命令和使用环境；只补尚未做的第二份源码检查、首次构建与后续隔离准备，保持下列边界。准备中纯录入/调用问题，若有新的明确首错，先停并保留原件、定位核实、单独记录后可在同范围修正接续未执行部分；不得重复已经发出的构建、容器启动或测试，不得跳过检查。对身份、权限、范围、隔离、依赖、空间或构建结果的疑问均停报。完整测试仍未启动。

08:11 UTC · **原人核准续办，只补未做的准备。** PM 核 `build.receipt` 在 preflight 退出 1；`source-local.log` 完成，`source-host.log` 第 2 行在 source.sh:12 报 `git: command not found`。这是对第二份副本选错执行环境，未到镜像构建。先按原要求交付本次失败记录、原因和证据，不改写原件；如原件一致，无须再等。沿用 V245 的 `product-identity/source.sh:19–30`：宿主与本侧目录设备号和 inode 仍须对应，只从开发环境用现成 Git 只读核同一宿主副本的 /run/host 映射，保留原全部判据。不要在宿主安装或配置工具，不重复本地源码已通过的完整检查；核本地绑定及原件没变即可。另用新文件记录补查和后续步骤，核分支、原件和本轮目录后仅继续第 2–5 项未执行部分，包括首次构建和断网身份核验，不启动完整测试。其余范围、首错停及私有环境要求不变。

**首轮只准备本版完整检查：专用镜像和隔离环境核实。未允许启动完整测试。** 本人工作树仅用于调度和报告。PM 已将两处独立源码的交接单放在主检出私有 `.pi/team/state/evidence/REL-0.5.2/product-prep/`：`local`、`host` 每份一行，第一列为设备号:inode:权限:属主，第二列为各自所在环境的专用父目录，检出均在父目录下的 `source/`；`source-check` 为目录交叉核对记录。只读这两处源码，不在其中写入驱动或证据。先读本仓 AGENTS、本人线程、OWNERSHIP、D226/D285/D289–290/D330/D332、RELEASE-PUBLIC、任务 P604、[本版发布记录](../reviews/release-0.5.2.md)、[V273](../reviews/V273.md)，以及 V245 的修订版方法和现版入口。不照抄旧任务命令或旧地址、不重做真实 PM。当前本仓明确禁止宿主 PID 和共享锁，优先于旧发布示例。

1. 只读核验固定源码的两处路径与身份、本版 SHA 和树、完整历史、仅前版正式标签及所需版本引用，无偏移、无真实项目未提交内容、无共享对象/远端、无忽略项或其他新文件。以 `579ade5f5c36f0bac6415089fd746efa852a305d`、树 `efd8733bed109efb584b205427b240ff3ba0b1c8` 为唯一源码；`v0.5.1^{}` 为 `5ed9bb6c78cff0cf04dd011a4f80eb44d7c34dda`，相差 998 提交。核磁盘余量、工具、构建范围和本轮标签未占用。PM 用该版 ci/resolve-pi-version.sh 向官方源解析一次为 **1.12.0**，原件在主检出私有证据 REL-0.5.2/pi-version；不再请求版本号，不用 V273 的旧镜像替代。
2. 仅从本轮宿主 source 的 ci/Containerfile、ci/build-image.sh 与 .github/workflows/gates.yml 核实正常依赖，按 V245 第 398–427 行等效原生方式一次构建专用 `localhost/teamsmith-gates:rel-052-579ade5f5`，显式 PI_VERSION=1.12.0，独立空认证文件，禁止继承代理、配置或凭据；只许常规构建依赖下载，不改旧标签、镜像、项目或系统配置。只从双方可见的本人工作目录经 distrobox-host-exec 使用宿主 podman。镜像须以完整 ID 核实实际 Pi 版本与既有版本比对，不以缓存命中代替。不得读取其它项目资料、用户设置、主机进程环境或联系模型服务。遇版本、空间、隔离、构建或身份异常先停，保存失败与证据，报告 PM；不自动重试。
3. 在本轮专用宿主根另建证据目录，只取上版私存 REL-0.5.1 的相关驱动源码作对照，不取产品、用户资料或答案。使用私有 PID、私有终端、断网、禁止拉取、无特权和宿主控制接口，源码只读、HOME 与临时目录全部独立，磁盘在 /var/tmp，内外原生锁及伴随路径均指向本次私有目录。不得取、排队、试取、关闭或清理跨项目共享锁，不改真实环境。仅一次启动本轮身份检查，实核提交、树、测试项目可见范围、镜像 ID、实际 Pi、Node、OpenSpec 1.16.0、tmux、临时目录和锁，P396_PI 需指到核实过的镜像可执行文件。不得执行产品检查、启动真实团队或模型。对照 V245 已解决的终端条件，不重复已证实且未变的部分。
4. 提交后续一次完整检查的可复现命令与证据计划，暂不运行。按本项目 D226 及前版做法，原生 team review P604 指定独立检出和完整候选 SHA，外层超时 14400 秒，内层先 openspec validate --all，成功才运行 TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep </dev/null。无选段、无切片；保留原退出码、全部跳过和异常原件。核旧自检记录是否在有效期内，但不启动自检、性能测试、打包、安装或任何发布操作。后续先交 PM 核准备与独立记录位置再启动。
5. 只在本人工作树创建 `docs/team/reports/V274-verify.md`，其余仅独立准备目录写证据。先交镜像来源和构建结果，再交隔离检查与准备结果。长任务用 team_bg_run，启动后即结束回合，完成唤醒再收取。保留镜像、目录和原件供核，不清理、不推送；不动任何在用项目、真实团队、候选、主检出或既有记录。报告含真实命令、退出码、摘要、首错、未验范围，路径用变量，不公开私有信息；私信 PM 证据位置、身份和摘要。每次提交核 pwd、分支、暂存清单与 git diff --cached --check，含 V274、Agent: verify，提交前后均执行：
```bash
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
