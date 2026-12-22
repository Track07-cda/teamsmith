---
id: P583
title: 核清 Agent 行为验收如何用容器隔离并独立审查结果
agent: dev
deps: P582
category: analysis
phase: explore
change: -
specs: verification#Review guidance separates evidence from merge authority and completion
deltas: -
branch: task/P583-container-agent-acceptance
---

只做静态探索，交 docs/team/reports/P583-dev.md。先读 AGENTS.md、同源 worker 页、本人线程、OWNERSHIP、D315–317，核对现行 verification、init-skill、现有角色指引与测试环境说明，以及 docs/team/reviews/V253.md 末段、P576 任务书、recommend-magic-context 的原验收要求。D317 已批准方向，不是重做决策。找出改动最少且各角色能看到的位置、现有规则能替代哪些旧步骤、是否需要新增或修改正式条款及交叉影响。不要写产品、测试或提案。

重点分辨一次性容器与真实隔离：只读也不能带入真实库、凭据、其他会话和标准答案；测试项目内允许正常读写、Git 操作及协作。核可复用的证据与缺口，说明如何在启动前证明进程、挂载、外联和权限边界，隔离不成立即停。普通安装和单元测试不新增容器要求。通用规则不要写死本机工具、模型或路径，不将容器当额外授权，不新增守护服务或逐命令审批框架。对照 P582 的临时物与证据保留。核四类结论和未证实的边界，不能改现有工具状态词或免除独立验收。

用原始记录已证明的现象做纸面对照：完成通知在请求期间到达，候选指令、实际执行、重复工作、排队与实收如何分别裁定；历史检索、集成、按最新决定作答分别如何取证，哪些复用，哪些仍无证据。不能已知答案还宣称盲测、不能为通过而取消原要求。给出下一步最小可复现实验建议和中止条件，不实跑。

仅本人工作树静态阅读、git diff --check、git diff --cached --check 与报告提交前后项目规定的 ledger-ban 检查。不得操作容器、启动产品、运行测试、调用模型、访问实际用户环境或私存证据，不动配置或其他项目。结论先行，引用仓库相对位置，列未验项；本地提交含 P583 和 Agent: dev 尾注，不推送不合并。
