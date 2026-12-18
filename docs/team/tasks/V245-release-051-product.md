---
id: V245
title: 独立执行 0.5.1 完整产品检查
agent: verify
deps: V244
category: verify
phase: opsx-verify
change: -
specs: verification
anchor: none (infra) — D308 固定候选的常规发布检查
branch: task/V245-release-051-product
---

03:24 UTC · 已核 ed4326f0 与原件，同意按该报告补验方案仅补一次终端身份取证。首轮 rc=1 保留。沿用原样命令、同镜像及私有 PID/禁网，另建私有目录和终端；完整核本作业组和实际脚本进程、父链、tty、停止原因、归属和启动刻度，并对照 smoke.sh:7014 的同次原版首个匹配，不记录无关进程；不能通过主动停进程模拟。结束核对仅本次服务器及组员退出、地址失效、残留另记。首错留证停，不重试，不做其他检查。team_bg_run 后结束回合，收取后追加报告提交。正式 review 仍未启动。

03:23 UTC · 首轮终端对照退出 1，保留原件。只交报告和修订方案，不自动重跑。核对后台作业组长是否被当成实际读者，区分现有事实与尚无依据的假设；说明怎样在私有 PID 内对照同一作业组中脚本、父子关系、实际状态和 smoke.sh:7014 的选择，不得因 jobs 显示已停就判脚本已核。正式检查未启动，继续暂停。

03:20 UTC · 接受 2697a048 的准备与两项方案。本步仅由原验证人按报告最后两节做一次终端最小对照，准备结束检查修订。用已有专用镜像 ID 和相同隔离设置，不重建，不重跑 identity，不复用正式测试的临时服务器。真实交互 bash、控制终端、前后台组与读者身份、终端输入导致停止的证据缺一不可，保留失败或提前返回原件，不能主动停进程模拟。只关闭本次临时服务器；确认服务不再运行和地址失效，残留连接文件另列，不将残留与存活混为一谈。首个异常停，交报告，不重试、不启动正式检查。允许按报告保留原件后仅修临时驱动结束时的进程核对，提交差异与命令；保留套件本身退出码、工具、独立锁和隔离核对，禁止改测试。核对报告磁盘读数出处：outer.log 是身份核对前，19,478,806,528 B，若另有核对后读数列其出处，否则只列有据者。长作业用 team_bg_run，回执后提交报告。

03:14 UTC · 禁止 --pid=host，包括准备、正式测试及后续自检，全部在私有 PID 空间。smoke.sh:7014、7817 的扫描和清理不能接触其他项目进程。CI 第 179–185 行的背景见 M47；在私有空间准备原样 tmux 后台裸读对照方案，须有控制终端及前后台进程组、真实停止、私有清理依据，不强制停止伪造结果、不改测试。准备阶段仍只运行镜像与 identity，交 PM 核下一步。

先读 AGENTS、本人线程、OWNERSHIP、D226/D285–290/D296/D308、RELEASE-PUBLIC.md、P566 任务及报告、V244、V219 最后 D282 与现行 ci/build-image.sh、ci/Containerfile、.github/workflows/gates.yml、review 和 smoke 实际入口。不执行旧任务命令，不重做真实 PM。固定独立检出、宿主根由 PM 私信，release/0.5.1-candidate = dee1e969080cb32ead5d0f06c66daaadffbe2311 树 c242ce2fb6ad4b316503c030ef90a507e8efc6ba。宿主根/source 是无 alternates 非浅完整独立 Git 克隆，禁止改写。先核两处身份、Git 干净含忽略项、v0.5.0 基准、efeb122f 以来仅 P566 八个产品文件与账本，核对实际内容和版本，检查磁盘可用空间与本轮专用标签未占用。

首轮仅准准备专用镜像和隔离材料并做一次 identity，不运行产品检查。PM 已用 ci/resolve-pi-version.sh 一次取得上游 Pi 1.10.0（主检出私存 REL-0.5.1/pi-version）。只从上述宿主私有 source 按真实构建入口构建一次，PI_VERSION=1.10.0，专用标签 localhost/teamsmith-gates:rel-051-dee1e969，绝不用旧镜像代替。宿主进程从双方可见目录调用 distrobox-host-exec podman，使用绝对宿主 Containerfile 和 context 路径；若脚本直接运行会传入错误容器内路径，核清后采用等效的原生参数，记录差异。镜像只用本轮标签及不可变 ID，不碰其他标签、共享环境或用户设置。保留所有步骤实际输出、退出码、镜像 ID。网络仅允许正常构建依赖下载，不带用户凭据；身份核对和正式检查禁网。长作业逐个 team_bg_run，启动即结束回合，收到完成通知后收取。

在该宿主根下 mktemp -d 新建个人证据目录，不改已有 evidence。参考主检出 .pi/team/state/evidence/REL-0.5.0/product-rc2 的 gate.sh、in-container.sh、run.sh（旧路径/版本/锁不可照搬）。只读挂载宿主 source 及本次独立可写证据目录；独立 HOME、TMPDIR、配置缓存、私有终端，禁止挂入真实项目、用户家、凭据或终端。按原生 CI 及项目实测要求核 PID 可见范围，不得读取无关进程内容或作用于真实用户进程。容器内临时目录只能映射到本轮磁盘目录，不用宿主 /tmp。以镜像 ID、--pull=never 验证实际 Pi、Node、OpenSpec、工具版本、SHA/树、读写范围、网络及锁位置。不关闭测试自身互斥，原生 review 外层和内部只用各自独立私有锁及伴随路径，禁止获取、试取、排队或删除跨项目共享锁。核现版锁解析、容器工作目录、计划中的原生 review 输出路径和历史保留；注意不同安装来源、项目锁、锁继承和真实临时路径。任何命令、隔离、范围或身份不符即停，保留首错并报 PM，不重试。

提交 docs/team/reports/V245-verify.md，列实际命令、摘要和下一步执行计划，不带个人路径或秘密。计划只含一次原生 team review P566 --dir 固定检出 --branch 完整SHA、TEAM_REVIEW_TIMEOUT=14400、私有驱动内 openspec validate --all 成功后 TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep </dev/null，全量不选段不切片。此步待 PM 核实准备后再发指令。当前不启动 review、产品测试、自检、安装、性能或其他验证，不修改产品、配置或正式分支，不推送、打标签或发布。只在本人任务分支提交报告并通知 PM 私有证据位置。
