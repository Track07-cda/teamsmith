---
id: P525
title: 查清 Pulse 为什么把已结束一轮的代理显示为在跑
agent: dev3
deps: -
category: analysis
phase: opsx-explore
change: -
specs: seat-visibility#A seat process is identified from its own environment and executable
deltas: -
branch: task/P525-pulse-agent-activity-explore
---

# P525 · 区分会话开着与正在工作

用户反馈，代理结束工作或停止后，Pulse 的「代理」表仍显示「在跑」。PM 按用户指定只读查看了现场：首帧 9 行「在跑」，与此同时这 9 个窗口都还有 Pi 子进程。第二次枚举时，其中一个原 pane 已消失；不能用第一帧断定进程退出后仍误报，也不能用子进程存活证明它在处理任务。不得访问该现场或其它项目，以此匿名摘要和本仓代码为起点。

只做调查。沿 `cmd-status.sh:team_seat_condition`、`common.sh:team_agent_alive_in_pane`、`cmd-watch.sh:team_panel_agents_json`、面板刷新/合并数据与 `layout.ts:agentStateText` 追到显示。先区分三个问题：代理进程在不在、此刻是否执行、是否有尚未结束的任务或后台检查。进一步核实真正关闭进程或窗口之后是否仍显示旧状态，以及刷新失败时保留旧读数的规则。评估现有 Pi 事件、后台作业与分派记录，尤其是模型回复结束但后台还在跑、窗口仍开但无模型请求、短暂无输出、进程退出/换代、无可用证据的自定义代理。不要按日志静默、CPU、最近更新时间或看板状态直接推断忙闲。

先给最小而有用的两种选择：只更正显示词，或用可验证的既有信息区分确实在处理、空闲及后台检查。如果第二种需要新的运行记录，指出确切缺口及代价，不设计第二套流程。说明哪些原判定仍必须基于进程（续跑、死亡通知、投递、容量、恢复），这次不改它们。建议可复用的最小终端验收和可观察的正反例。若有证据表明「进程已退出仍显示」是独立刷新问题，单列来源与复现实验，不能只改文案当修好。证据只限本仓源码和现有留存资料；需要实测则给出私有、可重复的方案，不启动模型、不操作活项目、不跑全套。

只写 `docs/team/reports/P525-dev3.md`，证据区分现场已知、代码可证和仍需验证；不要将其他项目名称、任务信息、路径或进程号写进公开仓。用 `git diff --check` 与现有账本隐私检查核对报告，本地提交带 P525 与 `Agent: dev3`，不改产品、规格或运行状态，不推送、不合并。
