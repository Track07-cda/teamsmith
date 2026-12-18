---
id: V254
title: 独立验收全局 Skill 安装及同路径升级
agent: dev3
deps: P575,V252
category: verify
phase: verify
change: install-global-skills
specs: init-skill
deltas: -
branch: task/V254-install-global-skills-verify
---

读 AGENTS、本人线程、OWNERSHIP、D226/295/311、P577 任务、方案审阅与 V252 和 reviews/P577.md。请作为非实施者按 openspec-verify-change 审 PM 独立检出 /var/tmp/p577-review.Lsjvsv @ 9c14673ad7d59b9564667a51e84d2b7232dc5286，树 ec23ae8ec92cf2b84f0fccb96b7f7d26e38cefbe。核身份、干净度与相对 07331be4 的 15 文件，读全部变更工件、现行 init-skill、help-surface 对应条款、完整差异、开发报告及所需 Pi 安装与发现文档。不可用方案审阅或作者结论代替实际核验。

仅源码审查。按设计核用户两条安装路径、实际 bin 及别名调用来源、错连整树/单页、不读项目配置、唯一目标冲突和晚到障碍、旧直接入口、手写页、项目初始化等价、双语帮助/版本检查与恢复指引。核新增测试能否证明上述事实：特别检查私有 HOME 是否覆盖所有写入及故意改坏副本；命令失败、前置缺失、未触发预期改坏是否被误算通过；文件与父目录比较、帮助面的重复执行、旧项目保留。逐项核 1.1–2.2 已勾选范围与缺证，另列 2.3 和 3.1 应留独立实测的最小范围（同会话 reload、不换目录；非项目另起对照）。核报告所说“新增 34 个嵌入式 Python 测试片段”实际统计口径及静态检查范围。对重复测试提出可删减处，不降原覆盖。阻碍须有实例、影响和最小修法。

本轮仅允许静态阅读、只读 Git、git diff --check 和在固定副本中 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" 的 list --json、status --change install-global-skills --json、instructions apply --change install-global-skills --json。禁止运行产品、测试、模型、容器、终端、Pi、安装、联网、共享锁或准备执行材料，不读真实用户设置或凭据，不修改候选、中央记录或工件。本人分支仅交 docs/team/reports/V254-dev3.md，首句结论、逐项依据和未验范围，不含私人身份或绝对路径；小步提交 V254、Agent: dev3，不合并推送。实测和合并复核另行安排。

10:39 UTC · 第二轮独立源码复审，沿用上述全部限制。改读新独立检出 /var/tmp/p577-review.GnZ9mY @ d87a6be671e8bbdcddf9f749855d1e1c53289880，树 2e5767f853259a84648761900d539732f13f541b。相对 9c14673a 四笔九文件，原总基线不变。对照本人 2755f1ba、主检出 reviews/V254.md 逐项确认 C1–3、W1–5 与逐项缺口。优先核所有正反路径的私有命令、包内容、终端/路径隔离及准备失败是否真停，特别注意 shell 条件调用对 set -e 的影响；撤销确证和同文替换、晚到障碍实际错因、旧用例保留和父目录已共享时禁止写回源。未实测项独列，不将报告当作证据。只追加本人报告，不运行任何产品、安装或测试，不准备执行材料。

10:49 UTC · 第三轮限源码复审，读 PM 独立检出 /var/tmp/p577-review.x9eiMG @ da990563fa38230a785cd2c4822e999aef13f745，树 c1d5b78e1378be3bce2e6c23fcf18cebd95183ce。原只读命令及禁止执行限制全部沿用。对照 276e14cd 及 PM 10:43 要求，核相对 d87a6be6 仅四测试和报告；确认实际命令、配置与终端失败能停、三处错判和反例具体原因、恢复基线与帮助原覆盖。区分必须修的行为错误和原定由独立者在实装中补的证据，避免无关扩张。若通过，列最小隔离方案、可用已有镜像与空间需求；尚不编写或启动材料，不安装不运行。只追加本人报告。

10:53 UTC · 第四轮只读复审。独立检出 /var/tmp/p577-review.Ajfpyd @ a4c0522f6decf91f6d529cccf70840d5a93718d1，树 ffbed3ee8a2d82631e76906c61010e4591a5194b。仅核 da990563 之后三处测试及报告，逐项复核 8c7ae109。确认升级提示实际正例和旧指令反例、单独 route 和组合入口、两种安装冲突下比较同一对象。若通过给最小隔离与磁盘建议。原静读许可与禁止执行不变，不准备或执行任何实测。
