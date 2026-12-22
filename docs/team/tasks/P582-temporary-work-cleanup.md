---
id: P582
title: 核清各角色清理临时文件的时点和责任
agent: dev
deps: -
category: analysis
phase: explore
change: -
specs: init-skill#Installed team instructions separate shared rules from role procedures without losing required duties
deltas: -
branch: task/P582-temporary-work-cleanup
---

先读 AGENTS.md、同源 worker 页、本人线程、OWNERSHIP 和本任务全部内容。仅在本人工作树及本任务分支。从 dev 的 D316 记录出发。涉及跨入口取舍，需核对实际源码并说明取舍。

仅探索。读 D316、本项目 AGENTS 末尾清理规则、角色分工及现行 verification 和 board-and-status 相关条款，查新旧项目实际加载的 PM 日常页、执行者页、生成提示和缺模板入口，以及 team close、临时目录工具与现有交付指示。确认在哪些最少位置能使其他项目升级后按职责主动收尾，是否需变更规格，列出依据和后续最小方案。只写本人报告，不创建变更、不写产品。

考虑执行人员用完即清、验证人员先保存证据、PM 关闭前处理临时 Git 工作目录及复核副本。明确已完成与失败现场、仍有人使用、无法确认归属、未提交内容、未存原件、跨项目、保留原因和清理条件。避免把本仓专用路径、工具或个人安装环境写成通用前提，不误称 close 自动删除；不加定时服务、扫描、强制检查、清理权限或新用户步骤。对照已安装项目、不同角色及未授权操作，仅静态核对，不接触临时目录现场、进程或用户项目；不执行清理、产品命令或测试。

交 docs/team/reports/P582-dev.md：结论、可定位证据、未验边界和下一步；不预填检查结果。仅本地静态阅读、上述指定命令、git diff --check、git diff --cached --check、范围和公开隐私检查；报告提交前后按项目约定核对 ledger-ban。禁止访问凭据、其他项目、其他工作树、实际会话、在用配置、网络或模型，不改环境，不合并推送。每步小提交，含 P582 与 Agent: dev 尾注。异常保留证据，清理自己的临时物，通知 PM 后停。
