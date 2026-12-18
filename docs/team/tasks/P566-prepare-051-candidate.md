---
id: P566
title: 准备 Teamsmith 0.5.1 发布版本
agent: dev
category: code
phase: opsx-apply
change: -
specs: init-skill#One version source, unchanged fingerprint scope
branch: task/P566-prepare-051-candidate
---

D308 已授权发布。读 AGENTS、本人线程、OWNERSHIP、D290、D296–D308、RELEASE-PUBLIC.md、P530 的版本准备及版本规格。产品冻结基准 efeb122fcb6e08ecd671f333851b5b8f832242a3；起点另含 PM 账本。按本版四份 Skill 而非旧清单的两份操作。只改八个文件：package.json 的 version、README.md 全部四处 @v 安装链接、skills/{teamsmith,teamsmith-init,teamsmith-worker,teamsmith-config}/SKILL.md 的带引号 metadata.version、skills/teamsmith/scripts/lib/common.sh 的 TEAM_VERSION、skills/teamsmith/CHANGELOG.md 的新首节。统一 0.5.1。历史说明和 0.5.0 兼容性引用不动。

面向使用者简短说明同项目排队与不同项目独立、大型测试仍互斥，四个入口与 PM 不自行开发、专用开发分支授权边界、普通安装包不带维护测试和旧项目迁移路径、当前项目清理、补交记录不再建议覆盖、整轮正常结束后按条保存关键回复。以实际差异和既有迁移指引为准，不承诺一定写入或自动升级，不把未发布写成已生效。对照实际交付审阅措辞，不引入其他功能。

先单独提交八份版本文件，消息不带 [skip ci]，含 P566 和 Agent: dev。仅 git diff --check、bash -n skills/teamsmith/scripts/lib/common.sh、逐项核对版本链接、bash skills/teamsmith/scripts/team version --check（先核支持参数，旧标签未更新如实区分）和基线范围。common.sh 除版本行外逐字不变。若发现工具或检查问题停报，不顺手修改。报告 docs/team/reports/P566-dev.md 写真实命令及结果、准备提交 SHA、版本与范围，另行提交。只在本人任务分支，禁止改配置、运行测试套件、真实模型验证、构建、安装、打包、合并、打标签、推送或发布。完成后通知 PM。

03:05 UTC · 79abc3fb 八份路径、版本及链接已核。仅修新 CHANGELOG 首节：同一文本将进入正式安装包，标题只用 ## v0.5.1，去掉“此版本尚未对外发布”，保留既有项目不会自动升级。不提前写已发布，也不要留下“发布候选”。“开合 PR/MR”改为“创建或合并 PR/MR”。其余七文件、旧历史均不动。先单独提交该文案（不带跳过 CI 标记），再单独追加本人报告，保留原记录并写明原报告提交号、最新文案提交号和候选范围。只核本次差异、版本首节与 git diff --check，不重复之前命令。不推送、不打标签。
