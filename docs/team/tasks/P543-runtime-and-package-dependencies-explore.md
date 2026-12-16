---
id: P543
title: 查清普通安装与维护测试、可选依赖和 Pi 启动的实际关系
agent: dev
deps: -
category: analysis
phase: opsx-explore
change: -
specs: init-skill#The CLI ships as one npm bin entry and the package carries what it runs
deltas: -
branch: task/P543-runtime-and-package-dependencies-explore
---

# P543 · 查清普通安装与维护测试、可选依赖和 Pi 启动的实际关系

用户授权按总计划开工（D293）。先核本任务分支、AGENTS、自己的线程、OWNERSHIP 和所涉规格。

按 openspec-explore 做只读调查，D292 已定四项方向。只写 docs/team/reports/P543-dev.md。以 v0.5.0 和当前派单基线为据，区别实际使用的代码、模板、诊断、测试或文档，给出文件行号和对普通用户的后果。按可独立交付的顺序建议最小拆分，指出升级风险、需要其他方案协调的地方和不能靠静态判断的部分。不要另写需求系统或立项。

1. 普通安装与维护测试：找出打包、安装、doctor、review、清理、smoke/perf 等实际引用。哪些需保留运行资料？哪些可只随维护检出提供？核现有测试打包统计，避免重装重下。2. 非 Pi 的七项适配与真实 Pi 启动、通知哪些是共用？哪些只预留？不要猜测外部用户使用情况。3. Magic Context 推荐和 OpenSpec 项目选择分别经过哪些初始化、日常、派单和验收路径？指出未启用时核心能力会在哪一步受影响，尤须区分诊断开关与真实可用。4. 与 P541/P542 交叉点只标注不动。优先消除重复，别建议另建一套管理层。

只用本仓已跟踪材料。只核 git diff --check、报告中链接和证据，不跑产品、初始化、安装、网络或模型。提交只含本人报告。

本任务的接受命令替代默认全套：git diff --check 47390459 HEAD 并核对 git diff --name-only 47390459 HEAD。不占、不试取、不删除共享锁；不跑全量或其他任务检查。只在本人工作树本任务分支小步提交，附 P543 和 Agent: dev；报告 docs/team/reports/P543-dev.md。公开账本不用真实用户名、其他项目名、绝对家目录或凭据。不改看板、项目运行状态、其他项目，不推送合并。
