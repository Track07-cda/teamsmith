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
