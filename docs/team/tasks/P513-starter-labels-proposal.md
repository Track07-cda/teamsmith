---
id: P513
title: 编写安装包预置任务标签的方案
agent: dev2
deps: P512
category: analysis
phase: opsx-propose
change: starter-task-labels
specs: board-and-status,panel,init-skill
deltas: board-and-status,panel,init-skill
branch: task/P513-starter-labels-proposal
---

# P513 · 一份随工具交付的初始标签清单

P512 `605d4a60356a` 已接受。读 `docs/team/reports/P512-dev2.md`、`docs/team/reviews/P512.md` 和 D272；八个名称、颜色与权重已决定，不再征集分类。用本项目 OpenSpec 工作流生成 `openspec/changes/starter-task-labels/` 的 proposal、design、三份规格变更和实施任务。在设计中给出一个可实施的最小路线，不写产品或另做一套标签配置。按这几处实际问题收口：

- 预置数据只在可发布技能里维护一份；从 npm 包、链接和项目独立副本都能按自己的位置取得。普通已支持的安装方式不新增前置条件：尤其核对在不调用 JS 的情况下显式给齐模型参数的 Bash 初始化。优先考虑让同一份数据既是新项目可原样建立的标签内容，也是已有标签命令补缺的来源；不要另写 shell 合并器或让多条命令分别写八次。若选不同做法，说明它如何保留原可用路线。区分更新全局包与更新项目独立副本；勿把升级变成扫描或自动改其他仓库。
- 说明两个入口怎样共用首次初始化，以及从哪个写入前的事实识别首次创建。已有配置、已有看板/标签、重复初始化和预览不借缺文件、空表或已删除标签来自动补写。匹配实际配置的文档目录；区分只读与主动添加。初始写入失败不得被 `bootstrap` 后续步骤当成成功，不承诺整项目回滚。不改其它初始化、模型或巡检规则。
- 在现有「项目设置 → 任务标签」中用一个简短中英文操作主动补齐，仍可编辑删除。沿用原标签命令的项目身份、精确名称、锁与成功/拒绝/未确认读回；全齐不改写，同名保留自定义 RGB、任意精度权重及所有原关联，不贴任务。损坏不当作空；不在顶层设置页增加八行。将现有“无预置”的要求改到正确范围，保留缺文件的老项目能只读、用户命名和权重不限等原有行为。
- 验收写成简短的可执行路径：一次私有 prefix 用真正打包安装的 tgz 核新项目和旧项目升级，包括副本确实从自身读到预置值；复用一处现有标签设置场景查主动操作与保留已有值。旧版无标签的项目与已使用自定义标签的项目分别使用诚实来源，不能声称旧 npm 版已有尚未发布的标签命令。指出应调整的旧“刚 init 必为空”准备步骤；现有选段可用就不加套件或重复长场景，不把安装/初始化检查套进每个故障对照反复执行。不要在本阶段运行它们。

只写本 change 及 `docs/team/reports/P513-dev2.md`。用原生 OpenSpec 建立，不手造元数据，按就绪依赖写完后停在方案；报告记录实际 `openspec validate starter-task-labels --type change --strict --no-interactive`、`bash skills/teamsmith/tests/spec-refs.sh --check`、Git 差异及账本隐私检查命令和结果。其他全仓遗留问题不改判。不运行打包、安装、UI 或产品测试，不改当前 Pulse，不推送或合并。独立审阅在方案提交后另派。
