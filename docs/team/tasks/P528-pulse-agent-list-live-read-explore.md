---
id: P528
title: 定位 Pulse 重启后代理列表读不到的问题
agent: dev2
deps: P526,V216
category: analysis
phase: opsx-explore
change: -
specs: panel
anchor: openspec/specs/panel/spec.md#Frame assembly is asynchronous, cached and never blocks input
branch: task/P528-pulse-agent-list-live-read-explore
---

用户可见问题：P527 已验合并 `d7d8b866`、与独立候选一致；本项目 Pulse 按规则换了进程，总览其它卡可画，代理卡只有 —。一次 PM 直接读取 agents 在 12 秒内还没有返回；面板该块现行超时 15 秒。这只能定位到读取未及时返回，不能单独证明为什么、或是新版本首次引入。现场 `.pi/team/state/operations/p527-pulse.mSVZm4/` 的前后身份、原画面、原有主记录目录 2044 份 `.job` 数量可读；用户配置、待命及 PM 未动，已返回此前看板页。独立通过的真 Pi 是小型隔离项目，未覆盖长寿项目的记录规模。

只定位根因。读 AGENTS、线程、OWNERSHIP、P527 变更工件以及 `cmd-watch.sh` 的 `team_panel_job_counts`、`team_bg_check_record` 和代理块其余读取，不先假定记录数量必是原因。按一次可重复的私有项目 A/B：只用项目已有版本构造小规模与机械生成的约 2044 份普通历史作业记录，尽量用同一输入切换合入前 `b6793752` 与 `d7d8b866`，并含一个可判活的私有作业（只在需要并使用已有测试入口时）。只采样读数、命令实际返回及进程观察，性能时间参考不作通过门槛；区分记录遍历、旧路径本有开销和已经开始的其它块影响。用开始/结束、返回值、记录规模与简要调用数量交代成本来源。任何临时现场只用你自己的 `mktemp -d -p /var/tmp`，长步骤作为一次后台作业后结束回合，先落完整输出。别读取/复制实际作业正文、用户会话或凭据、别触发正式工作或改当前项目/其它项目，不操作真实 tmux/PM/Pulse，不改产品、规格或测试，不扩大到全套。若没有可重复证据就报告缺口。报告先写结论，给同样保留运行中作业、既有只读保证、无历史清理和不更改刷新时间的最小方案及建议（包括是否应先回退）、原件及命令；只提交 `docs/team/reports/P528-dev2.md`，不推送。
