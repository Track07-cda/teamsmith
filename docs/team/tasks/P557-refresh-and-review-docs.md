---
id: P557
title: 统一 Pulse 默认刷新和验收排队说明
agent: dev-bob
deps: -
category: routine
phase: apply
change: -
specs: verification#The hard timeout covers the gate run, not the queue
deltas: -
branch: task/P557-refresh-and-review-docs
---

读本分支 AGENTS.md、本人线程、OWNERSHIP、D294/295 和上述现行规格。基于 29acc2cb 的产品内容，严格用本人工作树及任务分支。

仅按现行规格勘误，不改行为。另核 openspec/specs/panel/spec.md:457–492 与 verification/spec.md:132–145、1764、1784，V227 及 V229 记录。只改 skills/teamsmith/references/protocol.md：第486行与实际默认值对齐，区分巡检间隔与页面刷新；第981行去掉旧环境标记可证明上级持锁的说法，优先删除重复描述或指向同节已有准确解释。核 SKILL.md:78,360 和本文件相近文字是否已经被安装精简修好，已修处不要改，范围外另报。不要写入本项目特有的配置值，不新增机制、测试或规则，不改规格。交简洁前后对照、行为依据及修改范围，后续另派非作者独立核对。

除指定文档外仅写 docs/team/reports/P557-dev-bob.md。结论先行，有路径和行号。验收限静态阅读、rg、只读 Git、git diff --check 与 git diff --cached --check，报告不含私人路径、用户或会话信息。禁执行产品、测试、选择器、自检、容器、共享锁、终端操作、清理或安装；不改配置、运行现场和中央文件。按步骤提交，带 P557 与 Agent: dev-bob，本地交付，不推送不合并。
