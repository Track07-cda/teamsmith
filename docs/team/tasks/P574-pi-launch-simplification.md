---
id: P574
title: 划清专注 Pi 后可精简的启动逻辑和旧项目兼容范围
agent: dev-bob
deps: P543
category: analysis
phase: explore
change: -
specs: agent-adapters#The contract promises Pi; the launch and notify seam is an internal frozen seam
deltas: -
branch: task/P574-pi-launch-simplification
---

0.5.2 只做方案，不实施。先读 AGENTS、同源 worker 指引、本人线程、OWNERSHIP、D310、对应阶段 Skill 及任务关联正式规格。本步仅静态分析，交方案作者参考，不写变更工件。

从 P543 §2/4 和 D292 出发，按 0.5.1 逐项核七个旧配置键和实际调用点，分清 Pi 自己也用的能力、旧项目显式自定义、仅供假设框架的扩展。重点查 PM、执行者启动、恢复、通知、终端输入和工作目录选择，不要据名称直接删。给出可不破坏兼容的最小收缩范围、保留/迁移/延期对照、反例和实际验证办法；缺用户用量证据须明示。不得替用户决定移除仍有行为的入口，不接手 Pi 请求、推理或模型适配。

仅写本人任务分支 docs/team/reports/P574-dev-bob.md。先写结论，附可以复核的路径与行号、未验证边界及影响；公开文字不含本机信息。除上述明确允许的检查外只做静态阅读、git diff --check、改动范围和隐私核对。不开其它模型、安装、产品命令、运行测试或容器，不读用户配置、凭据、会话、其他项目及其他工作树；不改产品、正式规格或运行环境。分步提交含 P574 和 Agent: dev-bob，不推送合并。
