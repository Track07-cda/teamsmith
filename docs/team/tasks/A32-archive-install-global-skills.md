---
id: A32
title: 定稿全局安装和升级说明
agent: dev3
deps: P577,V254
category: docs
phase: archive
change: install-global-skills
specs: init-skill
deltas: -
branch: task/A32-archive-install-global-skills
---

按 D312 仅定稿 install-global-skills。先读 AGENTS、本人线程、OWNERSHIP、D226/D241/D311/D312、reviews/install-global-skills-proposal.md、reviews/V254.md、reports/V254-dev3.md 的 Pi 对照和最后两节、全部变更工件与正式 init-skill。确认非实施者、独立任务分支、前序均完成，按 openspec-archive-change 和 A31 方式执行。先核本地 OpenSpec 根，依据 94d48cba、d63c713a、7d733702、121f4564、47382ae5、1d169d65 仅勾 tasks.md 的 2.3、3.1，留简短证据指针，单独提交。不得把 1 项跳过或未跑的检查计为通过。

核 68ff56a4 至合入版 8e4f09ff 和当前分支除进度外无工件与正式规格差异，清单 8/8。核 status、archive 和 specs 指引，先在 mktemp -d -p /var/tmp 本人专用副本预演 openspec archive -y install-global-skills。仅同步 init-skill 已审的四条新增、一条修改原文。逐条核其余 20 条内容和顺序及原工件不变，确认无歧义才在任务分支同法执行并与预演对照。缺证、冲突、其他变化或需新取舍即停报 BLOCKED。仅清本人本次预演目录。

按 D226 使用 OpenSpec 1.16.0、本机 Node、禁遥测。按 A31 做 openspec validate --all、bash skills/teamsmith/tests/spec-refs.sh --check、既有账本隐私检查（提交报告前后均核）与 Git 范围及字节对比；长检查用 team_bg_run。勿并跑共享测试，不运行全仓 strict、产品、team review、安装、容器、模型或发布。仅本人任务分支小步提交 A32、Agent: dev3，报告 docs/team/reports/A32-dev3.md 列结论、命令、实际结果与边界，不含私人路径。不改中央记录、不合并推送。

12-20 19:13 UTC · PM 已比对五份原件、25 条规格、两条后台检查输出，均相符，不重跑。只核对报告末尾“报告提交后实际命令和结果”的时间依据：90178496 是首笔报告提交，已含该段。请说明该段是否预填、各次实际执行的时点和留存证据。若有现成可核对的提交后回执请指出，不重复运行；无回执只在本人任务树对已提交报告按原命令补一次隐私检查，留可独立读取的外部回执，使用 team_bg_run（命令前后带 HEAD、时间和退出码），不把未来结果写入报告。仅纠正报告不实处，若须改报告，按既定规则提交前、后分别验证并保留提交后回执。不改其它文件、不重做规格检查或定稿。
