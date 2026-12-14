---
id: P531
title: 看板不可读时保留 Pulse 其他信息并修正窄屏检查
agent: dev2
category: code
phase: opsx-apply
change: -
specs: panel#Frame assembly is asynchronous, cached and never blocks input
branch: task/P531-release-panel-isolation
---

用户已批准修复 0.5.0 首轮完整实测中的失败，不加新功能。基于本次派单 main 在自己的独立工作树和指定分支提交；不要切换或更改冻结候选 a3490000。main 对候选仅差发布版本准备和账本，不能把候选版本号带回来。见 docs/team/reviews/V219.md 及 git show 8416f518:docs/team/reports/V219-verify.md。私有只读证据根 /run/host/var/tmp/rel050-a349.72j6GO/v219-r3.cHM5XJ，索引 failure-index.tsv，子日志 t/teamsmith-smoke-work-0c9a453f.5qcW3r/；只看本单所需，原始材料不得提交。

负责第 80 段 §27 的六条和第 102 段 §38 的一条。读 panel 正式说明（特别是行 562 的坏源情形和当前代理状态规则）、p27-degraded.err、p349-panel-b3.log。看板 chmod 后 --print 和 --block pm 实际都 rc1；common.sh:190 的重定向报错是线索，沿真实入口查整页失败的原因，不能全局压 stderr、默认成功或把待读失败说成零。读不到看板时只让依赖它的部分显示不可用；也保留正常读取和空看板行为。既有 §27 断言原样保留。另核 59 列原始帧与 panel-b3.sh:953、现行真实状态和任务编号规则；若旧测试仍找旧文案，改为识别真实代理行和布局且保持英文/中文语义、宽度及识别能力，不恢复误导性的“在跑”，不改刷新时间。若实为显示代码缺陷超出归属，先交已完成部分和实际帧，不改生成包。独立复验计划：§27、直接跑 panel-b3.sh 对应场景，证明同样故障输入下其他数据仍能用。

只修已定义行为，不改规格、不扩功能、不放宽断言、不新增测试段。仅在本工作树修改下面指明的范围；smoke.sh 的其他段有人并行负责，不合入他人分支。作者交付限读取原始证据、git diff --check、对改动的 .sh 逐份 bash -n、静态检查所改声明；不执行完整或选段测试、不重试，行为和旧版反例由 PM 另派独立者一次验收。报告写明逐条原始坐标、原因、变更和未实测范围、建议最短验证命令，不能自报通过。遇超范围问题写 BLOCKED 交回 PM。不得改真实项目状态、重启 PM/Pulse、推送、发布、清理或写其他工作树。

归属：skills/teamsmith 下的 `scripts/lib/{common,cmd-watch}.sh` 看板预读及面板分块读取，`tests/panel-b3.sh` 窄屏段；报告 docs/team/reports/P531-dev2.md。
