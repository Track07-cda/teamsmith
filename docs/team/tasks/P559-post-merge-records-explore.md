---
id: P559
title: 查清合并后补交项目记录时的误覆盖与纯删除问题
agent: dev
deps: -
category: analysis
phase: explore
change: -
specs: verification#Review guidance separates evidence from merge authority and completion
deltas: -
branch: task/P559-post-merge-records-explore
---

读本分支 AGENTS.md、本人线程、OWNERSHIP、D294/295 和上述现行规格。基于 29acc2cb 的产品内容，严格用本人工作树及任务分支。

仅调查 V231 第二轮遗留的实际命令风险。核报告、现行指引及 skills/teamsmith/scripts/lib/cmd-review.sh（此前 592–610、725–749 附近）：纯删除是否产生没有子命令的 git -C，双方改同一记录时整文件取回是否覆盖目标独有内容。查其它生成同类建议的入口；已有文案提醒不等于命令修复。区分仅打印与执行、是否会误纳未验产品，给最小删除或修正建议、受影响用户、规格边界和最小私有 Git 反例计划。此轮仅仓内源码、报告、只读 Git，不造样本或执行建议，不写代码、不改流程。

仅写 docs/team/reports/P559-dev.md。结论先行，有路径和行号。验收限静态阅读、rg、只读 Git、git diff --check 与 git diff --cached --check，报告不含私人路径、用户或会话信息。禁执行产品、测试、选择器、自检、容器、共享锁、终端操作、清理或安装；不改配置、运行现场和中央文件。按步骤提交，带 P559 与 Agent: dev，本地交付，不推送不合并。
