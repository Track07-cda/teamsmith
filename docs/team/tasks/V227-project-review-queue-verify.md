---
id: V227
title: 在隔离环境独立验证不同项目的验收顺序
agent: dev3
deps: P545
category: verify
phase: verify
change: scope-review-queue-by-project
specs: verification
deltas: -
branch: task/V227-project-review-queue-verify
---

**第一步只准备和核实隔离；停在 identity 交回 PM 审查。禁止在本机或容器执行任何测试、team review、smoke、flip 或接触任何共享验收锁。** 不沿用 P542 会话/产物；你不是 P545 实施者。按 AGENTS、线程、OWNERSHIP、P545 任务书、该 change 工件及 opsx-verify 读法独立核对；PM 已审方案。候选 3d0802bcf72d6e586c5a698bfe9ef0c507ede208，树 75b91f953c2d5a6afde19f1083055a4c5571545f；PM 独立只读检出 /var/tmp/p545-review.sSeLRl；相对 94f4a531 仅九份预期文件。用实际 diff 审查，尤其查看新增用例是否可达及能识别未知/未进场；发现阻塞错误先举证停止，不修源码。

准备：PM 已备 distrobox 内 /var/tmp/v227.XuqnM8 仅你用于私有启动器和本轮私有锁，宿主 /var/tmp/p545-private.DaMiEF（经 /run/host/var/tmp/p545-private.DaMiEF 访问）下 source 为无远端、无硬链接、带 1aa63294752f93c1c65d4f5b228ea5ee2a8ab903 对照对象的完整冻结克隆。仅宿主本轮目录下新建 evidence 和容器内可写副本；源只读。沿用 V219 任务书第 85 行指名的三个成功脚本作只读参考，不能直接执行，禁止原共享锁做法。使用镜像 fb55302168c01d2e50308c69a69d55285b90b2e6fa2594ac6cc1a3290c7153ce，通过 distrobox-host-exec podman、--pull=never、--network none、独立 PID/挂载环境、只挂上述 source 只读与本轮 evidence 可写；不挂实际项目、宿主临时根、用户目录、凭据或套接字。不改配置、不重建或拉取镜像。启动前在本项目主检出定位宿主可见 cwd；不写主检出。容器内临时根设在挂载的本轮证据子目录，避免长 socket 路径。勿用 /tmp。不得把宿主锁变量、tmux、TEAM_* 带入容器。只允许启动一次 identity（检查路径、挂载、SHA、树、旧版对象、干净状态、所需工具与证据可写性，不运行被测命令）。失败停下。

待批的运行方式要写进本次交接供 PM 核对，不运行：将来从自己工作树用主检出原生 team review P545 --dir /var/tmp/p545-review.sSeLRl --branch 上述完整 SHA，外层必须显式将 TMPDIR 和 TEAM_SMOKE_LOCK 固定至 /var/tmp/v227.XuqnM8 的私有位置并确认有效路径；TEAM_GATES 只启动上述容器。容器内按 D226 只做本变更 strict、非 FAST 一次选段 10,34,34b,34d（只含必要前置，不单跑已含的 flip），再只补 §36⑤，不能跑全 §36 或其他自检。提交 §36⑤ 单独运行方案，如只能隔离提取须标明依据及一致性。保留 3.1 合并后真实接入链，当前不做。提交驱动绝对路径及校验、容器内外锁路径与不共享的证据。不要提交临时脚本进仓库。

本步只在本人 V227 分支写 docs/team/reports/V227-dev3.md，记录静态审查、identity 结果和原件位置、明确 BLOCKED: 待 PM 审查隔离后启动，未做行为测试。不得泄漏本机用户名、其他项目、凭据。git diff --check，带 V227 和 Agent: dev3 本地提交。不得改候选、产品、其他工作树，不合并、不推送。不要自行启动后续检查。

第七轮追加 09:53 UTC：ae75f761 记录的 identity 已核准。按 PM 通知及 reviews/V227.md 09:51、09:53 两段，仅准同一入口同一参数将 identity 改为 review，固定 cd377c91，原生工具只写 P545.md 及 P545-verify.log。必要私有目录、禁用共享锁与失败即停条件不变；不重复此前通过的四段、strict 和自检。

2026-12-17 合入后第 3.1 步准备：最新指令优先。P545 已按 D297 合入 dev，合并 SHA、树见主检出 reviews/V227.md 02:25 段。原验证者按本人报告 389 行起合入后方案准备。对照最终候选 cd377c91 和任务九个路径，核 PM 独立检出 /var/tmp/p545-merged.yjFwXv。宿主 /var/tmp/p545-merged-private.rIHCmi 下 source 为只含真实合入提交的独立浅克隆，无远端；evidence 为空。distrobox 私有根 /var/tmp/v227-merged.fPHd0H 仅你使用。仅一次 identity：确认独立环境、私有默认锁路径、输入、准备及执行方案，记录实际命令与校验值后停交，禁跑 review、smoke、其他测试或尝试取锁。不得再沿用显式传锁的旧入口或在容器外执行被验命令。禁网、无需安装、禁改真实项目和候选。先前通过的指定检查不重跑，仅写本人报告和本轮指定私有位置。

2026-12-17 02:33 UTC：69eb00bc8b70 的 identity 已核。按主检出 reviews/V227.md 02:33 段，准本次同一冻结输入、脚本及运行位置仅一次 review，从原工作树 team_bg_run 本人报告末节的准确命令。禁旧入口、宿主 review、其他检查或重试，不写真实项目中央记录。独立判读原始记录，披露未验证项与影响；仅追加本人报告，小步本地提交。
