---
id: P529
title: 修复后台作业历史过多时 Pulse 读不到代理列表
agent: dev-bob
deps: P528
category: code
phase: opsx-apply
change: -
specs: panel#Frame assembly is asynchronous, cached and never blocks input
branch: task/P529-pulse-agent-history-read-fix
---

P528 已在同一私有项目证明：2,044 份记录下旧版 0.465 秒，合入版 28.436 秒，真实 Pulse 代理卡超过原 15 秒后为 —；小样本仍正常。保留的命令、记录形状和全部关键输出在 `.pi/team/state/evidence/P528/explore/`，报告 `docs/team/reports/P528-dev2.md`，现场 `.pi/team/state/operations/p527-pulse.mSVZm4/`。这是 P527 既定功能的回归修复，不另加功能。

只缩减 `team_panel_job_counts` 在读历史时按份重复跑的目录解析和读取。可在已解析的每目录内保持平坦记录名称、正规文件与目录边界，复用 `team_bg_check_record` 的原有身份判断；普通历史记录不能反复启外部命令用于已经验证过的目录。优先用原 Bash 程序与现有读取路径，没有新索引、缓存、分页、删记录、取前 N 个、调整刷新或延长超时。不复制身份判定；保持默认 `team bg list/stop` 的目录和进程判断、出错提示、退出值与实际停止范围不变。仍按登记的发起工作树归属，活 PID/start/进程组要一致；缺/坏/歧义不计，同源重复只计一次；Pi 窗口退出而作业仍活照计，作业退出后记录保留且不再计。坏目录、记录软链/非正规文件、错项目都不能借用；不新建设计外的拒绝规则。

把已有 §41 的作业读数用例扩为同一形状含 2,044 份历史记录（能复现的旧路径和修正版用同一份输入），替换原小样本行为检查，不加段，不引入时间门槛。测试判据是大样本下真实代理块和页面显示应有的代理行与唯一有效作业、作业结束后不再显示、目录类型/内容/mtime 不变；时长只写实测参考。若选段结构不便，把大样本对照留给独立验证者复用 P528 脚本，不另扩套件。开发侧仅 `bash -n`、`git diff --check` 及一次 P528 隔离样本定点行为（不调时间、不重试，保留原输出）。独立者另按验收单做真实页面对照、§41 和相应 stop/list 回归。所有样本、日志都在本人 `/var/tmp` 私有工作根；跑长步骤用后台作业、回合结束、不自行重跑。不得改真实 Pulse/配置/历史/其它项目、不得用真实 job 正文当夹具。只提交 `cmd-bg.sh`、`cmd-watch.sh` 对应读取段，必要时已有 §41 测试文件，以及自己的报告；不推送或合并。