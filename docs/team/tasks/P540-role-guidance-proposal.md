---
id: P540
title: 设计按职责分开的日常、执行、配置与初始化指引
agent: dev3
deps: P539
category: analysis
phase: opsx-propose
change: split-guidance-by-role
specs: init-skill,dispatch,writing-discipline
deltas: init-skill,dispatch,writing-discipline
branch: task/P540-role-guidance-proposal
---

只写供讨论的方案，不实施、不确定版本。读 AGENTS、线程、OWNERSHIP、P539 调查及审阅、涉及的现有能力条款，使用 openspec-propose，先 openspec list --json 核对本工作树的根，在 openspec/changes/split-guidance-by-role/ 中按工具实际提示形成最小的一套工件。仅写该变更与 docs/team/reports/P540-dev3.md。实际需要的规格文件才动，其他规格如有必改冲突按路径反馈，别为凑数改写。

用户确定：同一份 Skill 列表，只拆正文。不靠 AGENTS 规定 PM 禁令或传授角色流程。PM 日常只含标准开发流程、职责和 team 使用，连审阅时小修也必须派单。其他执行人员按当前任务读取必要指引，已有项目配置与初次组建彻底分开。以 teamsmith、teamsmith-worker、teamsmith-config、teamsmith-init 四个入口为建议。不要为名册中每人建手册。角色指令引用须有唯一权威来源；解释如何保留共用义务、授权与项目自行制定的限制，处理遗留小修例外、默认目录归属和合并冲突。不要扩大到未来新增的对话角色。

从 P539 可证明的安装、启动和续跑路径出发，写清用户实际体验：新项目及未刷新旧项目能否找到正确指引，已有配置如何调整，旧分支在途工作如何保持原状。沿用现有机制，避免新设置、新命令、自动写入旧项目、替用户升级、干预第三方 Skill / Pi 发现机制或新增文案检查。用一例小修、一例原席改做验证、一例原项目改配置规划端到端验收，复用已有测试，区分指令可达与实际遵守。只收缩相关条款，不丢原场景，不重抄无关长规格。列出确需用户决定的差异及建议，不把草案当作同意开发。

只运行工件相关的只读检查、openspec validate split-guidance-by-role --type change --strict --no-interactive、bash skills/teamsmith/tests/spec-refs.sh --check、git diff --check 与账本隐私检查。D226 历史长段若影响验证留证。不得执行产品测试、启动项目或共享锁、访问其他项目、改动 AGENTS/模板/配置、推送或合并。仅本地小步提交带 P540 和 Agent: dev3，待独立审阅。

## 初审退回

读主检出 docs/team/reviews/split-guidance-by-role-proposal.md 和 git show 6748db11511c:docs/team/reports/V225-dev-bob.md。仅修改本方案及本人报告，按 R1–R5 核对后返还。保留四个入口建议，不按角色分列表；不承诺未更新副本出现新入口，现有启动、识别和任务恢复机制不变。PM 不得自行产生任何产品改动，不能只查主分支。对本仓未生成的 OWNERSHIP 冲突单列引用，不代改。不要为无关旧规格扩项，不执行测试、更新、安装、模型或共享锁操作。只做受影响的静态检查，后交原审阅者复核。
