---
id: P530
title: 准备 Teamsmith 0.5.0 的发布候选
agent: dev
category: code
phase: opsx-apply
change: -
specs: init-skill#One version source, unchanged fingerprint scope
branch: task/P530-prepare-050-candidate
---

用户已授权开始 0.5.0 发布验收，**未授权对外发布**。产品范围冻结在 `e8518efa0ce7c3a56a7f8451292f4e48006668fe`；任务分支起点可另含 PM 的派工记录。读 AGENTS、本人线程、OWNERSHIP、D280 和 `docs/team/RELEASE-PUBLIC.md` 的版本落点，参考上版产品准备提交 `33c6e891` 以及 README 的 HTTPS 示例窄修 `4e44a459`。历史样例中的 /tmp、发布及直接 npm 操作不是授权。

只做六个文件：`package.json`、`README.md`、两份技能 `skills/{teamsmith,teamsmith-init}/SKILL.md` 的 metadata、`skills/teamsmith/scripts/lib/common.sh` 的 TEAM_VERSION、`skills/teamsmith/CHANGELOG.md` 的新首节。所有 README 安装链接（包括两种命令及 SSH、HTTPS 说明）指向 v0.5.0，保留历史日志不改；SKILL metadata 保留引号。写面向用户的结果：新项目可用 Pi 已存默认模型及三种任务类型；可管理、筛选并按权重排序标签，新项目自带八个，旧项目需主动添加且不覆盖；Pulse 相同待办数下的新验收结果仍会提醒，按权重排序；区分代理工作和会话状态、后台作业单独显示；待办计数只统计任务表；不主动升级其他项目、不承诺整套加速。版本号以 0.5.0 为准，不把候选写成已对外可用。

小步提交：一个不带 `[skip ci]` 的六文件准备提交；作者报告 `docs/team/reports/P530-dev.md` 单独提交。只做 `git diff --check`、`bash -n skills/teamsmith/scripts/lib/common.sh`、声明的六处逐项读取和 `bash skills/teamsmith/scripts/team version`。对照冻结产品基线，`common.sh` 除 TEAM_VERSION 一行外逐字节不变；其它源代码/测试/工作流/规格不改。不运行整套、自检、真实模型、构建或 npm 打包安装，这些由独立验证者在固定最终候选执行。不打标签、不 push、不暂存或发布 npm，不提交到主检出。报告准备提交和报告提交完整 SHA、实际检查退出码、范围及下一步。