---
id: P539
title: 查清按角色拆分指引时新旧项目各自会读到什么
agent: dev3
deps: -
category: analysis
phase: opsx-explore
change: -
specs: init-skill#Installed team instructions separate shared rules from role procedures without losing required duties
deltas: -
branch: task/P539-role-skill-guidance-explore
---

只读调查，供讨论。按 openspec-explore 指引先读本席线程、OWNERSHIP、init-skill 及相关规格、现有启动模板、分派与恢复、安装与升级路径。用户要求保持同一份 Skill 列表，只拆正文，减少每个角色的必读量。PM 不写代码（含小修），标准流程和日常 team 使用归 teamsmith，其他席位按当前任务看通用执行指引（暂名 teamsmith-worker），已有项目配置单列 teamsmith-config，teamsmith-init 仅初次建团队。角色专属流程不写入共享 AGENTS。名称及版本未定，不实施。

不要重抄讨论。查清一处核心问题：旧项目升级程序后未主动刷新共享文件，PM 与普通席位新启动、续跑各自实际读到什么，哪些旧指令会继续与新规则打架？区分链接与复制、工具附带与项目已装、当前会话与新会话。追到模板及命令路径，覆盖派单时传入的 Skill、任务角色切换、配置入口、旧目录默认归属和代码冲突处理。指出哪些说明可移出共享文件、哪些已有规格要求留在原位需要同步修改、怎样不动用户自写内容。用一例小修和一例改已有项目配置走读对比。优先复用现有显式更新途径，不设权限、不按角色过滤列表、不引入新配置或管理工具。报告只给必要的决定、建议及具体代价，区分代码能证明的加载路径与不能据此证明的模型实际遵守行为。

只写 docs/team/reports/P539-dev3.md。本仓静态取证和 git diff --check、账本隐私核对即可；不改产品、规格、AGENTS、模板或运行状态；不执行初始化、升级、模型调用、测试或共享锁操作，不读其他项目或用户私有文件。仅在本任务分支本地提交带 P539 与 Agent: dev3，不推送。
