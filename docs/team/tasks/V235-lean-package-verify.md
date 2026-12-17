---
id: V235
title: 独立验收普通安装包与维护工具分离
agent: verify
deps: P544,V226,P552,V232,V233,V234,P554
category: verify
phase: verify
change: separate-maintenance-tests
specs: init-skill,verification
deltas: -
branch: task/V235-lean-package-verify
---

你未实施本变更，负责 P551/P553/P555 合成版本的独立验收和后续同人合入版复核。先读 AGENTS、本人线程、OWNERSHIP、D285/D294–297/D300–301、reviews/separate-maintenance-tests-proposal.md、V233/V234 及其报告、三份任务书和候选报告。按 openspec-verify-change 阅读本变更方案、设计、tasks.md、两份变更条文和现行规格。以主检出项目记录为准；只读独立检出 /var/tmp/p555-review.Sj5yta @ 90f1896d6a642d41cc7b88a40f66ee3490f5814d（基准 e4b614c2，8d789b68 后是 2.1）。不在本人的旧产品副本上作结论。

第一步只做独立静态审查与验证安排，不启动行为。核 26 个文件的范围、P551 3ee3b9f7 与 P553 02027a8f 合成的实际内容，尤其 smoke.sh 的两组改动；复用 V233、V234 已审事项，不重复同一走读。重点审 2.1 与 1.x 的实际衔接、npm 选择规则与安装脚本、正常包和实装在整个调用链中的真实次数、证据保留与失败即停、两个真实坏包与正常包隔离、缺项及多余文件判据、旧包不能仅因缺新 Skill 被当成成功检出多余测试。V222 原清单 297 行，SHA256 4a074402a7ba8705d6442cc5ec0259634154774562eab1fbc22ced3c8f9af2b7；仅在后续实测时由 PM 提供该原件，不用模拟清单替代。核 3.x 能否按原入口完成，尤其失败后是否还会自动进行其他打包、如何避免重复准备。每个阻塞指出行号、可达反例、影响和最小修法，不把未观察的环境现象当成产品失败。

如静态无阻塞，提出按 tasks 3.1–3.4 在全私有环境一次完成的实际顺序与哪些证据可复用；特别是 3.4 原 §40 要实际启用且只跑一次，父子锁、旧/默认根、HOME、Git、npm 缓存、套接字、全部清理目标须与在用环境隔离，不能使用宿主真实清理或终端。V234 末轮的 ledgerrepo 若涉及须按实际失败行和目录结果判断。未证明隔离不运行。本轮到此交付静态结论与安排；后续实测、team review、规格工具与合入版复核等 PM 另行书面列入本任务，不得提前执行，不勾选步骤。

本轮仅允许源码和文档阅读、只读 Git 范围比对、候选前后 git --no-optional-locks status --porcelain、git diff --check e4b614c2 HEAD。禁运行产品、测试、自检、清理、样例、提取执行、建样本、生成验证脚本、容器、npm、安装、打包、外部服务、模型或共享锁。仅本人工作树写 docs/team/reports/V235-verify.md；首句说明静态结论与未实测范围，有阻塞列 BLOCKED。小步提交 V235 与 Agent: verify，不推送合并，无私人路径，不改候选或主检出。
