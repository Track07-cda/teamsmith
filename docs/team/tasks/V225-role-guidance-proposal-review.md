---
id: V225
title: 独立审阅四类 Teamsmith 指引及已有项目的使用方式
agent: dev-bob
deps: P539
category: verify
phase: opsx-verify
change: split-guidance-by-role
specs: init-skill,dispatch,writing-discipline
deltas: -
branch: task/V225-role-guidance-proposal-review
---

只审 P540 方案，不做实现或产品验收。dev3 的固定稿 b3c219298c8ea0a95dfd413e59b3e77574262c03，起点 d8760a5b；PM 准备的独立只读检出 /var/tmp/p540-review-b3c21929.MhH6ng。先核 HEAD 和干净状态，读本席线程、任务、目录分工，独立读 P539、P540 与相关正式规格和四项方案工件。不要以作者结论、标题总数代替逐条审阅。

1. 按角色追一遍首次启动、续跑、换任务。用户要求列表不筛选，只读所需最小正文，共享 AGENTS 不再要求所有人读 PM 管理过程。查旧版与新版、安装副本与链接、独立与合并入口、同名 Skill、项目 /team 和工作树下新正文实际可达性。哪些能证、哪些不能以文件存在代替模型实际行为。
2. 以用户只要讨论、PM 审阅发现小修、冲突或无人可派、已有项目换模型、原席接独立验证逐条核。PM 只可直接改自己的项目管理记录，不得借小修、目录归属、冲突处理、指导文件或模型的名义亲自改产品。找出旧例外仍可能生效的具体入口及适用版本。已有配置不走 init，首次初始化不接管日常设置；不改变权限、用户自写规则、待命、模型、在途任务或第三方 Skill。
3. 七条原要求的场景实义与关联规格有无遗漏、过度承诺；验收能否沿用已有检查而不加程式化文字判断、不重复实测。四个入口是提议；不预设将来增加独立交互角色，不为它扩项。

仅允许静态阅读、独立检出内 openspec validate split-guidance-by-role --type change --strict --no-interactive、差异检查；不跑 team review、产品、安装、会话、测试、共享锁。仅在本人任务分支写 docs/team/reports/V225-dev-bob.md，给 PASS/FAIL、定位和最小修改建议；git diff --check，提交带 V225 和 Agent: dev-bob。不得改主检出、固定稿或推送。

## 原审阅者复核

仅核 b3c219298c8e..22c4218eeae80e256684966acf3bfec0929c4232，独立检出 /var/tmp/p540-review-22c4218e.4Iqo69。逐项复核首轮 R1–R5，尤其各处 PM 小修例外、实际列表与能打开文件的区别、同一旧项目修改配置的核对路径。不要扩大检查，旧项目规则需显式采用，不要求覆盖用户文件。本轮未授权实施或决定版本；原分支只增补本人报告，仍限静态审阅，不运行测试、安装或共享锁。
