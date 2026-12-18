---
id: P575
title: 设计 team install 全局安装和升级
agent: dev
deps: P571
category: analysis
phase: propose
change: install-global-skills
specs: init-skill
deltas: init-skill
branch: task/P575-install-global-skills
---

09:36 UTC 补充：读 git show d5940219:docs/team/reports/V249-dev3.md，仅修本提案 R1–R3 及 W1/W2。把 version --check 的误导和旧卸载代价纳入；用包 A 中日常目录误链完整 B 核来源，区别正常 npm 入口链接；让实际创建遇到中途出现的同名目录，不能模拟直接失败；明确多来源同一现场前后对照与撤回归属。保留选择未决，沿用原限制，仅复核修订后的本变更、改动和隐私，保留首版证据。不得改用户安装或产品。

09:44 UTC · 用户选择 D311 的 1B、2B，取代此前逐名安装。仅改原提案及报告，完整同步四种工件和验证办法，保留历史。整个包的 skills/ 目录单一入口，包括 handover，同路径升级后新增名称能被 Pi 重新发现，不能要求再次执行安装命令。查 Pi 实际目录发现、过滤、重复名胜出、旧入口优先和损坏链接的影响。用最小方案保留用户维护的独立入口，不更换共享父目录、不动旧直接路径、不自动清理；分清整包可发现与某一页实际被选中。保持无需项目、重复执行、安装来源核对与故障撤回。复用先前 R1–R3/W1–W2，有些多项写入情形已不适用须明示替换，勿引入第二套机制。对照有旧链接、没旧链接、Pi 包、同路径换包新名称和缺页。只在本分支做单项严格校验及静态核对，未实施、不实装。后续交非作者复核。

仅方案。先读 AGENTS、同源 worker 页、本人线程、OWNERSHIP、D309–310、P571 报告及审阅。按 openspec-propose 在本人工作树核实 list/context 指向当前根、读 config 和生成指示，再在 openspec/changes/install-global-skills/ 交必需工件。核现行 init-skill、帮助及来源约定，检查 P572 同时涉及的初始化条款，避免两份提案改同条；确需其他领域先报告。

沿 D309 核清两条最短用户路径：已有 Pi 包能用时不需要重复安装；从 npm CLI 全局安装时不依赖项目。重点对照当前 CLI 来源与另一套 npm、同名异源、存在手工维护的 handover、失效链接、重复执行、失败后部分写入、实际撤回。比较独立四页与整包，说明哪个行为要用户选择；用旧项目能继续用作基线，不默认改旧脚本默认语义或引入另一份安装实现。专门比较升级时现有页自动更新与新增名称如何出现，评估整个目录的链接能否少一步，以及多来源选择和兼容风险。不能宣称重新加载就是安装。只列有决策价值的分歧和推荐，标为待定而非已批准。

工件用可观测结果说明最小独立验收、隔离与回退，复用原有验证，不增加一套管理机制。只写本变更及 docs/team/reports/P575-dev.md。只准静态核对、上述工件命令、openspec status 和 openspec validate install-global-skills --strict、git diff --check、范围与隐私检查。禁止执行产品或测试、安装、读用户设置、会话或其他工作树，禁止修改正式规格、代码、环境、配置。提交含 P575、Agent: dev，不推送合并。
