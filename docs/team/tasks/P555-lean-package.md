---
id: P555
title: 精简普通安装包并复用同一份样包和安装结果
agent: dev3
deps: P544,V226,P552,V232,V233,V234,P554
category: code
phase: apply
change: separate-maintenance-tests
specs: init-skill,verification
deltas: -
branch: task/P555-lean-package
---

只实施已审 separate-maintenance-tests/tasks.md 2.1。先读 AGENTS.md、本人线程、OWNERSHIP、D294–295/D300–301、reviews/separate-maintenance-tests-proposal.md 的 ACCEPTED、V233/V234、P551/P553 报告，按 openspec-apply-change 读取已审设计、条文与现行规格，执行 openspec status --change separate-maintenance-tests --json 与 openspec instructions apply --change separate-maintenance-tests --json。PM 已在本人任务分支预合入 3ee3b9f7 和 02027a8f 的静态审阅版本；记录开始时的 HEAD、Git 范围与实际依赖。P551、P553 均在待实包验收，勿自行补改或重新合并。P545、P546 的真实合入版为 74447d25、841a3729，打包判据按 df747b7e 修订版。

仅改 skills/teamsmith/.npmignore、install.sh、skills/teamsmith/tests/install-shape.sh 及本人报告 docs/team/reports/P555-dev3.md。按设计收紧 npm 选择范围，不迁移源码安装与复制路径，不改 package.json、版本号、发布流程、其他命令、其它测试或规格。复用原实包和反例检查，替换原重复打包安装路径；核原正常包、负例各路径和上层调用次数，清楚交代如何一次留存同一实际样包、清单、哈希与含空格的安装位置供 3.1–3.3 后续复用。保留四类 Skill、handover、运行入口、旧反例及其真实失败能力，不另起测试组，不为测试加产品开关或自动下载。若需跨范围改其他入口，BLOCKED 指明文件、证据、最小需要，不擅自扩大。3.x 由非实施者另做；不勾选未验证步骤。

验收替代默认命令：仅静态走读及 git diff --check、Git 范围核查、bash -n install.sh、bash -n skills/teamsmith/tests/install-shape.sh。禁止任何测试、自检、生成样本、清理、实跑产品/示例、npm 操作（包括 dry-run）、打包、安装、容器、访问外部服务或获取共享锁。按独立步骤小步提交 P555 + Agent: dev3；原分支本地交付，报告列真实命令和结果、未验证项、后续复用入口；勿提交真实用户名、临时私有路径或凭据，不推送、不合并、不改主检出。
