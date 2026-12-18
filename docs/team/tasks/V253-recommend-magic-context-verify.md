---
id: V253
title: 独立验收新项目可选记忆插件及旧配置保留
agent: verify
deps: P572,V251
category: verify
phase: verify
change: recommend-magic-context
specs: memory-and-deps,init-skill
deltas: -
branch: task/V253-recommend-magic-context-verify
---

先读 AGENTS、本人线程、OWNERSHIP、D226/295/311、P576 任务、方案审阅与 V251、reviews/P576.md。按 openspec-verify-change 核 PM 准备的只读独立检出 /var/tmp/p576-review.LtW6ez，95f410672e0296664dc17db5d94033e7a15ec750，树 4f8ddf8156a5ffc5509313edba2df14484734af8，基线 a622510f。确认身份、干净度、17 文件范围，读全套工件、正式规格对应条款、完整差异及开发报告。不得以作者判断代替事实。

首轮只做独立源码审阅。按设计和 tasks.md 挑战默认值/临时覆盖/普通重入/强制重建、选中与写入目标、未写键与空串、二次加载、诊断与实际能力、首次操作顺序、无插件能否依记录接手。关注原有行为测试被换掉是否留下缺口，核脚本退出码和单行 JSON 各字段真实语义、旧配置四态的文件恢复、依赖隔离、是否引用未准备或已污染的样例、选段是否覆盖原先断言与 §2、其它未改检查会否因默认值或文案改变失败。检查移交独立实测的矩阵与两个真实路径，给可复用证据及最小隔离建议。不把真实接手或检索当成本阶段已验。不勾 2.2。

本轮仅许可静态阅读、只读 Git、git diff --check、在固定检出下 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" 的 list --json、status --change recommend-magic-context --json、instructions apply --change recommend-magic-context --json。禁止运行产品、测试、安装、容器、锁、终端、模型、真实会话及接触在用设置，不准备执行材料、不改候选和中央记录。阻碍列证据、反例、影响和最小修法，通知 PM。本人分支仅交 docs/team/reports/V253-verify.md，首句结论，逐项依据与未验范围，不含个人身份、私人路径、会话内容；小步提交含 V253 与 Agent: verify，禁止推送合并。实测与合入后复核另行安排。

10:30 UTC · 第二轮只读源码复审。沿用上述全部限制，改读 PM 新独立检出 /var/tmp/p576-review.xL2RtP @ f955b0f241ba390a4702e7af82583478441755ea，树 ae347c6761f60c1bf3584f7cf48f963e1b81a1b8。先核相对 95f41067 的 9 文件与 6 笔提交、相对原基线的总范围。对照本人 3a2bcf09 首轮逐项核修订及测试可执行性，特别看命令输出真实格式、无配置默认路径、首次读数、四态测试的样例副作用与备份失败、日志/收件顺序、原有脚本检查是否受影响；未运行与实际缺陷分开。仅追加原报告，留原结论；不启动测试、准备隔离或改候选。

10:39 UTC · 第三轮，沿用原命令与全部限制。只读独立检出 /var/tmp/p576-review.89KtyH @ 15a3e0fb5c424032fd227115a10d07c958c3fff2，树 06f41e2d73126716c00d9883dba152c3b433027c。核对 f955b0f2 后仅测试和报告，聚焦二轮样例处理和普通重入，区分原检查失败后停止范围与真实未恢复会影响的后续范围。注意大量缩进可用 git diff -w 辅助核对，保留原始差异。仅追加报告，仍不实测、不准备环境。

10:43 UTC · 第四轮限只读复审 PM 新独立检出 /var/tmp/p576-review.TCec4H @ 98d409d31c4eabc8abda16c1c74cdf4b4caffbbc，树 e4d0abd3cc8624bac0e23db95e1041778d0cf4b7。相对 15a3e0fb 仅核两行最终恢复失败处理、报告和原退出清理，确认原结论可否沿用。原只读命令限制不变，先单独提交源码复审结论；如通过可在报告中同时提出最小隔离方案，指明复用办法、实际检查边界及预计空间。不运行脚本、容器、测试、产品或真实会话，不创建执行材料，等 PM 安排。

10:45 UTC · 接受 95ca29f4 的 SOURCE REVIEW PASS。仅静态准备 tasks.md 2.2 首批三条命令的隔离材料，不执行。PM 已从只读 98d409d3 导出 4482 份文件及基线 a622510f 的 skills/ 297 份，宿主私有根由 PM 另告，source/ 与 base/ 只读；本人仅可在该根下新建专用子目录写准备材料。复核来源与权限，不挂真实工作树、Git 私有记录、凭据或其他目录。仅参考主检出 .pi/team/state/evidence/REL-0.5.1/rc2-identity 内成功安排，镜像完整 ID 81b6caa977d046d202115178751b059ccd1696b4fa188084bb5287a63fc5466c，后续仅允许 distrobox-host-exec podman 从本人工作树使用，禁止拉取和构建。本轮不调用宿主/容器或产品。限读 Git、复制/文件核对、脚本编写/语法和摘要、空间检查，报告另补材料与命令，不改候选。

分开准备一次身份检查和后续三条命令，互不自动触发。网络关闭、私有 PID/IPC/终端、无现用 HOME/配置/会话、私有锁和临时根，禁用遥测和继承身份、插件、模型与依赖覆盖；所有持久化材料仅在本次 /var/tmp 私有根下。确定脚本真正需要的 git 前提、环境、选段及其依赖、实际子日志和退出码，任一命令失败保留现场不续跑、不重试。只做既定定点范围，不扩全量；新旧输入对照和重建、真实会话、模型调用另行安排。若缺镜像、权限、隔离条件或须改原命令先停报。使用公开报告时不写绝对私人路径，材料位置单独通知。

10:52 UTC · 已核 882c1b1d 和四份输入，kit.sha256 的 SHA-256 为 8f12addffb7b01d78657852369c9be4544a75cc10dcd6d9c2f46e8460f6a378e。仅原验证人在本人工作树用 team_bg_run 执行一次 bash "$D/launch.sh" identity（D 为已报告的 verify.bniFQ5 完整私有路径）。先核摘要、空输出和空独立索引，镜像固定、禁止构建或拉取。仅 identity：准许在私有 index 内产生独立临时提交，核 4482 项、完整树、只读挂载、环境、进程、网络和工具版本；不执行 validate/config/smoke 或真实会话。首错保留退出码及原件，停止不重试。提交报告后告知。
