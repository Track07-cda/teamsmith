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

12-20 18:43 UTC · 仅报告纠正。读 b49e84e0 末节；第 53 行 control 只有 P 一条，初始残尾不计与数到两行后短读不同，区分正文打印失败与最后成功提示输出失败，不将静态推断当作实测。修订报告相关结论和预期，不改命令、测试或其他文件，不执行产品或行为测试。仅静态核对、git diff --check、git diff --cached --check 并提交报告。

12-20 18:33 UTC · 首轮退修。读 git show d17610cb:docs/team/reports/V253-verify.md 最后 24 行。仅原文件和报告。消除异步传送只读到一部分仍能整批确认的路径，读取或输出失败不得推进该箱已读位置。避免普通查看时把全部已读历史装入变量再逐行循环，复用已有未读范围和过滤逻辑，--all 也不重复驻留整箱，不依赖失败会退为零的计数。不改原收件范围、通知定义、存储或 CLI，不加新锁、文件、额外守卫或另造测试。较短重建后有可见新行仍须可见；原无流量空箱/纯记录的既有边界只记录，不扩到改变空箱写入规则。保持原静态限制和私密信息要求。按实际实现更新错误传播结论，未实跑处写明，报告不保留个人目录结构。小步提交，修订后交原验证者。

D311 交接验收发现违反既有规格的缺陷，不增加功能。按 AGENTS、本人线程、OWNERSHIP、上述规格及 git show 0d51dba4:docs/team/reports/V253-verify.md 最后两节。只改 skills/teamsmith/scripts/lib/cmd-status.sh 收件读取与确认相关段及本人报告。基于独立复现：命令只打印第 1 条，打印后确认前真实追加第 2 条，结果确认到 2，未读为空，--all 仍有两条。任务是让现有命令符合已批准规格；处理无参、指定、--all 的同一问题，核过滤掉的本席记录、旧行数、文件重建、读/输出失败、并发追加时的影响，不凭筛选后显示数获得物理位置，不改变流量定义。不要新增参数、状态文件、后台机制或更改选择收件箱的规则。不同收件箱及两次命令间到达另有既有行为，不改它们。发现需要扩面先报告。最小可读改动；不加容错吞错、测试功能或额外守卫。

该步仅静态：git diff --check、git diff --cached --check、bash -n skills/teamsmith/scripts/lib/cmd-status.sh。复用现有场景和 V253 已形成的可重复独立对照，不另建测试套件；不运行产品、测试、容器、终端控制，不读写真实收件箱和已读状态，不调用模型，不碰用户配置。不更改指引、P576/P577 或其他席位。只在本任务树小步提交，含 P578 与 Agent: dev-bob。交付 docs/team/reports/P578-dev-bob.md，先结论、再改动范围和依据、静态结果、未实测部分。任务分支本地交付，不推不合。另派非实施者在独立副本复验。
