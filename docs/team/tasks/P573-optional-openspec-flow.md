---
id: P573
title: 核清 OpenSpec 可选时普通任务如何派发和独立验收
agent: dev3
deps: P543
category: analysis
phase: explore
change: -
specs: memory-and-deps#Spec management belongs to OpenSpec
deltas: -
branch: task/P573-optional-openspec-flow
---

0.5.2 只做方案，不实施。先读 AGENTS、同源 worker 指引、本人线程、OWNERSHIP、D310、对应阶段 Skill 及任务关联正式规格。本步仅静态分析，交方案作者参考，不写变更工件。

接 P543 §3/4 和 D292，不重做依赖清单。用当前 0.5.1 一条普通任务逐步追踪从首次设置、任务依据、派单、范围变化、验证、合并复核至关闭，查每一步读什么、哪里依赖 openspec、如何用现有项目记录替代；对照已采用且有在办变更、明确不采用、工具暂缺或旧项目无设置的差异，不能因缺工具而绕过已有约束。查命令与提示、模板及正式规格的冲突、启用和退出的实际后果、兼容选择及止损点。本仓保留 OpenSpec，不另建规格系统。指出与 P572 共用条款如何顺序衔接，提出最小独立验证和需用户裁决的分歧。

仅写本人任务分支 docs/team/reports/P573-dev3.md。先写结论，附可以复核的路径与行号、未验证边界及影响；公开文字不含本机信息。除上述明确允许的检查外只做静态阅读、git diff --check、改动范围和隐私核对。不开其它模型、安装、产品命令、运行测试或容器，不读用户配置、凭据、会话、其他项目及其他工作树；不改产品、正式规格或运行环境。分步提交含 P573 和 Agent: dev3，不推送合并。
