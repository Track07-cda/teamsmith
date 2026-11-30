---
id: A22
title: 同步常用任务标签的正式说明
agent: dev2
deps: P514,V208
category: docs
phase: archive
change: starter-task-labels
specs: board-and-status,init-skill,panel
deltas: -
branch: task/A22-archive-starter-task-labels
---

# A22 · 只同步已验收的常用标签说明

阅读 AGENTS、本人线程、归属、本任务、项目的归档说明。变更 `starter-task-labels` 来自 P513/V207 已审方案。P514 由 dev-bob 实施；V208 首轮失败保留，候选 `c9c127c877eb` 在后续定点验收通过。合并 `80d4077927f4` 后同一独立席位实测一次仅补七项，19 个交付文件一致，最终报告 `970033f996d5`。4/4 已勾，D272 按 D241 只确认文档同步；核 `team change status starter-task-labels` 除 A22 自己无未完任务。若不符返回 PM，不作无规格归档。

只对这一项走既有 OpenSpec 原生 `openspec archive -y starter-task-labels`。先用本人在 `/var/tmp` 下的全新私有副本试做，试做符合再在自己的 A22 分支执行。预期七个规划文件（含隐藏元数据、三份变更规格）原字节移入一个原生日目录；三份正式规格只按受审正文新增一个要求、修改四个同名要求。以三份变更文件的真实标题/场景比对目标段，保留原有 Purpose、非目标正文及顺序。仅原生格式带来的边界空行可按 D266 的既有口径逐处记下，不能借此清理长条款或手改正文；有其它差异即停。比较试做与正式结果，不手搬目录。

验收仅 `openspec validate --all`、`bash skills/teamsmith/tests/spec-refs.sh --check`、Git 差异/字节核对与项目账本隐私检查；不跑产品、全仓 strict、安装、UI 或全量，不再启动 Pulse。本人报告 `docs/team/reports/A22-dev2.md` 写结论、实际输出与原件位置；归档与报告本地小步提交（A22，`Agent: dev2`），不推送、合并、发布或改真实看板/标签。留本人试做根等待 PM 收证，再按点名路径清理。

05:08Z 首轮在 Kimi 五小时额度错误后中断，未改文件或交报告。恢复须保留同一分支、模型 `kimi-coding/k3.1-pro:high` 和 SID `teamsmith-dev2-1796015318-412628-21176-15959`；没有发布、改模型或补跑产品的授权。见 `docs/team/reviews/A22.md`。
