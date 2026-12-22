---
id: V255
title: 独立审阅普通项目从首次设置到完成首单的方案
agent: dev
deps: V247
category: verify
phase: verify
change: optional-openspec
specs: memory-and-deps,init-skill,dispatch,verification,board-and-status,panel
deltas: -
branch: task/V255-optional-openspec-plan-review
---

08:36 UTC · 第二轮，由原审阅者在原任务继续。只读 git worktree list 中 p580-r2.6gSiSMP6 @ a3defe3bafa7ca3fa5f52db37d4dd6d49e91c5a4，替代已清理的首轮副本。核对 89f0ade300a9 起七份差异，按本人 c6e5c99973b5 逐项复审两项阻碍、两项警告及一项简化；校对两路名册、同项目配置冲突、显式单文件和跨进程实际来源，尤其不能向其他项目泄露配置、不能让旧项目仅因配置来源不同改变检查或身份。核新会话与已知改绑、核对至发布的适用范围、走读和自主实测的边界。仅在内容无阻碍后按下文 D226 指定命令执行一次项目校验并保留完整证据，失败停。只追加本人原报告，新旧结果分存；其余范围与限制不变。

仅审方案，不执行产品验收。先读 AGENTS、线程、OWNERSHIP、D311/316/317、P580 及 V247。独立只读副本为 git worktree list 中唯一 p580-review.sCmc8mCJ，提交 89f0ade300a91f0f3d5b8a31bfa977b1e2b66ec1。核对干净、独立、版本和相对 52e8b678 的差异。对照现行正式文本、运行入口、全部工件及 recommend-magic-context；按 references/openspec.md 审查完整性、正确性、一致性和可否证性。只核本方案及适用冲突，不将现有默认流程的历史差异强加进本案。

实际推演首单及故意出错情形。重点检查：选择晚于写入或被重读覆盖、错误配置与重建、已有普通或有未结工作项目、诊断与流程混淆；真实模板与命令能否生成可派发的任务、恢复不换人不换对象、Pulse 与工具缺失、同一人的自验与改绑、两次证据、实际分支与两项关闭。核默认路径是否误改、现有检查是否被跳过、需不需要新增状态或拒绝、能删的复杂性、初次步骤能否再短。注意相同角色条款后续还会涉及清理和容器指引，不预设其他改动已合入。评估 D317 约束下验证计划，尤其区分真实 Agent 与受控执行。不改方案，不实施，不把审查当运行通过。

先审内容，有阻碍即报告暂停，不跑项目校验。仅无阻碍时由你在该独立检出按 D226 用 team_bg_run 一次运行 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all --no-interactive，结束当轮，通知后收取；不重复已跑单项，保留原输出、退出码及警告于 mktemp -d -p /var/tmp，私下通知 PM，确认存证后清理本人产物。禁止其他套件、运行产品、安装、启动测试进程或容器、真实模型调用、访问其他工作树、在用项目设置与凭据。不接手 P576/V253。唯一交付 docs/team/reports/V255-dev.md，指出可复核依据、每项结论影响和未验内容；git diff --check、git diff --cached --check，报告提交前后按项目要求检查 ledger-ban。仅在本人任务分支小提交，含 V255 与 Agent: dev，禁止合并推送。
