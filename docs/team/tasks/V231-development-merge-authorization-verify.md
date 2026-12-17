---
id: V231
title: 独立核对默认开发合并授权及实际验收提示
agent: dev-bob
deps: P550
category: verify
phase: verify
change: authorize-development-merges
specs: init-skill,verification
deltas: -
branch: task/V231-development-merge-authorization-verify
---

仅独立验收。本人未实施，V230 审过提案不等于验过产品。读 AGENTS、本人线程、OWNERSHIP、D294–D297、P550、已接受的 proposal review、完整变更及现行两份规格。按 openspec-verify-change 和 D295，验证任务 3.1 用原件和反例逐项判，不用匹配关键词代替判断。3.2 合入后再由本人接手。

第一步仅静态审查，PM 准备的只读干净检出 /var/tmp/p550-review.EIw2xc，HEAD 39f5dbfee6087e948792180d97d2449da1351c9e，树 530e34f69ec146fbb4be58952efa10c527fbe3fc，任务基线 1536f2a0。核验身份、13 个文件实际差异和是否越界。以候选文件而非作者自评为依据，逐项核两份增量的七个场景、各入口实际操作顺序、现有测试和模板依赖。核新旧项目/远端必经/403/兼发、暂存产品和补交后换版、不得 PM 自修或提前报完成。找出只读完最短操作步骤就可能被引向错误动作的反例，尤其完整规则与简例、前后顺序、旧入口、失败及提示位置。不要为未要求情形扩项。区分实证、推演、未验。允许静态读取、git diff --check、bash -n 两个脚本和固定检出 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all --no-interactive（D226）。不重复候选单项严格校验。

若有阻断只报定位和最小修正建议；若无阻断，附下一步隔离取证的最短方案：原生 team review P550 实际加载候选、隔离小样本一次分开留存任务 2.3 的真实 FAIL/PASS 清单并覆盖受影响入口，保留实际合并版一项未证事实。优先沿用 V227 隔离方法或等效可证明的私有路径，不因文字重跑整组。列明运行环境、锁、记录归属与复用边界，等 PM 核准才执行。**本步不运行任何产品、示例或测试、team review、安装、模型、容器或锁，不写现场记录，不执行真实 Git 示例或远端操作。**

仅本人任务分支写 docs/team/reports/V231-dev-bob.md，结论在前，原始依据、未验范围和具体下一步，禁真实用户/其他项目/凭据。带 V231 与 Agent: dev-bob 提交，仅本地，不改候选或任务清单，不合并。未实际验收不得报产品 PASS。

第二轮：固定只读检出 /var/tmp/p550-review-r2.ZqZKNX，HEAD 3bd93cb18f238dbcf5d2cfdbf76ff850edc156cc，树 edd66e537846d9607555820ef79b539b3cec9a1e。只核 39f5dbfe 后 R1–R5、W1–W2 修订及相关影响。方案和规格未变，沿用已验部分及整体校验，不重新执行；不要照实施报告的建议跑全仓 strict。对照实际调用检查晚到记录的长提示、操作前提和实际提交命令是否一致，区分易读性建议与会误导执行的具体问题。沿用原静态限制，不执行产品、测试或锁操作，无阻断则附原任务要求的最短独立运行方案。

第三轮：固定独立检出 /var/tmp/p550-review-r3.BH0fL1，HEAD 74afbd4d0d90174d8a954368f04f13402b85fdde，树 9a865db000105dc8ee2f280c05bf2fc70460f111。仅看 3bd93cb1 以后 W1 的 3 处文字及其影响。已接受六项不重复；核两边都改同一文件、纯删除和安全整份替换三种情形，区别命令本身未修与本次文字要求。仍只静态读和差异检查，不跑产品、测试或接触锁。若无阻断，务必给任务 2.3 最小实际取证方案、隔离前提和合入后留验项。

03:24 UTC · 33be2243 文字审阅接受。现在仅准准备该报告第 1–3 步的临时运行文件并用 team_bg_run 做一次身份和隔离检查（identity only），禁止实际 review、样本、测试或取锁，等 PM 读原件。PM 已备本机 /var/tmp/v231.A9YULC 供 V231 临时驱动，宿主 /var/tmp/p550-private.3PvBlX（经 /run/host 同路径读取）下 source 为无远端 depth=1 干净 detached 的 74afbd4d，与 r3 及树一致；只写该根 evidence 子目录，不改源。只用 V227 固定本机镜像及相同隔离参数，distrobox-host-exec podman、禁拉取、断网，除 source:/work:ro 和 evidence:/e:rw 不挂其他主机路径；不连接宿主 tmux、Git 或共享锁，不加载现用项目配置、凭据或用户环境。核路径和挂载、镜像、CLI 及相关脚本摘要、可用环境，身份不符即停。

按 33be2243 设计最小独立样本，勿复制整套 smoke 或造文字评分器。正式阶段才允许在隔离容器私有 A/B 中写入临时项目及原生记录，PM 保管原件；不写本仓中央记录。避免内外 review 环境相互污染；保留运行身份、SHA、真实退出值与未改动依据，使用独立样本，不修改候选和打印出的命令、不执行这些命令。任何非预期出错即停。此次仅交本人报告、例证路径、摘要和下一步待审命令，未跑不得判通过；不重复前述审查。

03:30 UTC · 已核原件并批准且仅批准一次正式运行。在原 V231 工作树，源、环境及三份驱动与 E/identity.ok、binding 完全一致且未运行过的前提下，用 team_bg_run 启动 bash /var/tmp/v231.A9YULC/run.sh review，结束本轮等唤醒再收。不再跑 identity；不符或非预期失败即停，保留可用原件及首个失败，不重试。只准该固定驱动在原容器内用私有 A 的 dev-bob 工作树运行候选原生 team review P550，B 的 T1 预期 1/0，旧命令各 2，其他提示按样本指定状态码；不执行示例，不写现有项目验收文件或取共享锁。先读真实记录和输出，再按实判断，完整列明预期与实际及缺口，不把样本退出码当作整体验收。以主机 E 下原件来源及摘要交 PM，含隔离/实际身份、P550/FAIL/PASS 原始清单日志与提示、状态；深度一不作范围依据。合入版 3.2 尚未授权，保留本次环境和原件。
