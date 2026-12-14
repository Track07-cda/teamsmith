---
id: P533
title: 修正卡住时的取证、帮助声明和关键回复检查
agent: dev-bob
category: code
phase: opsx-apply
change: -
specs: verification#Every gate section accounts for itself, and a section that stops making progress is named
branch: task/P533-release-diagnostics-help-replies
---

用户已批准修复 0.5.0 首轮完整实测中的失败，不加新功能。基于本次派单 main 在自己的独立工作树和指定分支提交；不要切换或更改冻结候选 a3490000。main 对候选仅差发布版本准备和账本，不能把候选版本号带回来。见 docs/team/reviews/V219.md 及 git show 8416f518:docs/team/reports/V219-verify.md。私有只读证据根 /run/host/var/tmp/rel050-a349.72j6GO/v219-r3.cHM5XJ，索引 failure-index.tsv，子日志 t/teamsmith-smoke-work-0c9a453f.5qcW3r/；只看本单所需，原始材料不得提交。

负责第 6/116/131 段四条，按根因分小提交。首败 §0f：比对 section-guard.sh:537,569 和 smoke.sh:2395，短命 sleep 轮换、命令行内容不是可靠的子孙身份。以确定存在的挂住子进程及真实父子关系作可证伪证据，不能改成任意进程出现即过、加等待或扩大宿主快照。私有现场只允许脚本筛出目标 PID、PPID、状态和是否命中预期的布尔值，严禁打印/提交宿主命令行、环境、其他进程信息；不得用真实宿主进程当试验对象。§51 依据 help-surface 正式说明和 routes.log、help-surface.log，逐项处理 board label add/remove 的用法归属和未知参数、status/digest 实际只读与帮助声明不符，保留拒绝未知参数和只读检查，不让命令恢复写状态，不扩命令语法。§62 p234-key-replies.log：sanitize.ts 已导入共享 text-sanitize.mjs；检查实际调用，删除或替换对旧源码形状的哈希比较，确保既有真实输入输出比对能抓到行为差异，不复制净化实现。独立复验计划：§0f 和对应 routes、help-surface、key-replies 行为，逐一查原失败及相应对照。

只修已定义行为，不改规格、不扩功能、不放宽断言、不新增测试段。仅在本工作树修改下面指明的范围；smoke.sh 的其他段有人并行负责，不合入他人分支。作者交付限读取原始证据、git diff --check、对改动的 .sh 逐份 bash -n、静态检查所改声明；不执行完整或选段测试、不重试，行为和旧版反例由 PM 另派独立者一次验收。报告写明逐条原始坐标、原因、变更和未实测范围、建议最短验证命令，不能自报通过。遇超范围问题写 BLOCKED 交回 PM。不得改真实项目状态、重启 PM/Pulse、推送、发布、清理或写其他工作树。

归属：skills/teamsmith 下的 `tests/smoke.sh` 仅 §0f，`tests/lib/section-guard.sh` 仅对应取证，`tests/{routes,help-surface,key-replies}.sh` 及其专属解析文件，`scripts/strings/commands.tsv` 对应声明；报告 docs/team/reports/P533-dev-bob.md。

## 2026-12-14 · 交付前复核

7c8d5c67 静态审阅退回一处，未运行测试。verification/spec.md:2025、2043–47 要求保留下级进程关系且能认出卡住的命令；section-guard.sh 现只留 PID/PPID/STAT，运行结束后不能看出是什么命令，且新套用 60 行上限会让子孙树丢父行。请保留本次套件进程关系和可辨认的命令短名（如 comm，绝不采集 argv、环境或全机进程）；区分原有有界快照和本次运行的树，不把原全机快照的 60 行上限移给树。§0f 仍核准确切 PID、PPID、状态和非空短名，不依赖 sleep 字样。维持原私有旧证据读取限制，其余三项不改。仅静态检查后更新原报告提交，勿运行测试。
