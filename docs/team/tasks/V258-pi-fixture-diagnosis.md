---
id: V258
title: 独立定位模拟 PM 退出后子进程是否仍在运行
agent: dev
deps: V250
category: verify
phase: verify
change: -
specs: agent-adapters#The PM is an adapter too
deltas: -
branch: task/V258-pi-fixture-diagnosis
---

PM 指定只读独立检出为 git worktree list 中 p581-diagnosis.J5rOEnOB，提交 79fc3b8d89f3922f41034c2f348d364e7b298979，树 b178a982c7aceaca0743fda109a224375c49241d，先核干净、无额外内容及身份；另读 git show 1b0b75f60:docs/team/reports/P581-dev-bob.md 的 239 行起。第 32 组不在本单。

本单只诊断 P581，不替代原验证者 V256。先读 AGENTS、本人线程、OWNERSHIP、D317–318、reviews/V256.md、git show b22e42cb871a:docs/team/reports/V256-dev3.md 第 192 行起和 P581 的提交。用 git show 对照 12f587f06 与 79fc3b8d89f3922f41034c2f348d364e7b298979 的 tests/smoke.sh 和 scripts/lib/common.sh（均在 skills/teamsmith 下）。只读 PM 指定的独立检出，未指定先停。仅写本人 docs/team/reports/V258-dev.md 与本次独有磁盘临时材料，禁止改产品、测试、正式评审记录或原件，禁止在宿主机或工作树执行测试。提交前后按项目固定 ledger-ban，git diff --check 与 git diff --cached --check；小提交含 V258、Agent: dev，禁止合并、推送。

第一步只交一份最小离线对照设计和可核命令，PM 核准后才分步启动。仅准静态检查及本地准备，不启动容器或实测。准备以已缓存的相同镜像（V256 报告）为准，不安装、不联网、不访问凭据。仅经 distrobox-host-exec 使用宿主容器工具，私有进程、断网、只读根和必要的固定输入，全新私有测试身份与临时磁盘，无实际仓库/远端/用户配置/模型/宿主控制接口，实际容器内先自检，隔离不明即停。禁止重放整套、六组、其他 PM 窗口或接触真实进程。独立检出不直接挂入容器。

仅考虑 6i 直接后台 fake-pm-name 这一对照。原脚本形状、启动参数、身份正反判断、结束方式不变；区分 /bin/sh 自身与可能的子进程，观察启动、身份判断前后、原 kill 返回及父退出后各自状态。按容器内 PID、父链、进程组、参数、启动时刻和退出记录判断；不能只看进程名或靠额外等待消除现象。若提 exec 对照，须区分它是否破坏原来依赖脚本名的两次判断，不能作为直接修法。新观察能说明本次来源，不倒推原 40172。未复现如实停报，不扩大实验。只保留最小可复核证据，失败不修改条件或重试；不要等于授权后续运行。

另在同一份准备报告列两个临时库的最小新旧对照计划：无用户 Git 配置、旧版未建首提交和修订版确有空提交、合成身份无持久化、准备失败不再继续。两类证据分开，独立授权，不改原正式 FAIL。说明原始输出、首次异常和安全清理的移交办法。PM 接受前只准备。
