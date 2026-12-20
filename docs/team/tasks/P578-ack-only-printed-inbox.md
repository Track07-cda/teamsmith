---
id: P578
title: 修复确认消息时把未显示的新消息也标为已读
agent: dev-bob
deps: -
category: code
phase: apply
change: -
specs: notify-and-inbox#Reading the inbox is explicit and reversible
deltas: -
branch: task/P578-ack-only-printed-inbox
---

D311 交接验收发现违反既有规格的缺陷，不增加功能。按 AGENTS、本人线程、OWNERSHIP、上述规格及 git show 0d51dba4:docs/team/reports/V253-verify.md 最后两节。只改 skills/teamsmith/scripts/lib/cmd-status.sh 收件读取与确认相关段及本人报告。基于独立复现：命令只打印第 1 条，打印后确认前真实追加第 2 条，结果确认到 2，未读为空，--all 仍有两条。任务是让现有命令符合已批准规格；处理无参、指定、--all 的同一问题，核过滤掉的本席记录、旧行数、文件重建、读/输出失败、并发追加时的影响，不凭筛选后显示数获得物理位置，不改变流量定义。不要新增参数、状态文件、后台机制或更改选择收件箱的规则。不同收件箱及两次命令间到达另有既有行为，不改它们。发现需要扩面先报告。最小可读改动；不加容错吞错、测试功能或额外守卫。

该步仅静态：git diff --check、git diff --cached --check、bash -n skills/teamsmith/scripts/lib/cmd-status.sh。复用现有场景和 V253 已形成的可重复独立对照，不另建测试套件；不运行产品、测试、容器、终端控制，不读写真实收件箱和已读状态，不调用模型，不碰用户配置。不更改指引、P576/P577 或其他席位。只在本任务树小步提交，含 P578 与 Agent: dev-bob。交付 docs/team/reports/P578-dev-bob.md，先结论、再改动范围和依据、静态结果、未实测部分。任务分支本地交付，不推不合。另派非实施者在独立副本复验。
