---
id: V233
title: 独立审查普通安装与维护源码的命令、诊断和迁移指引
agent: verify
deps: P544,V226,P552,V232
category: verify
phase: verify
change: separate-maintenance-tests
specs: verification,init-skill
deltas: -
branch: task/V233-maintenance-help-review
---

仅做 P553（1.3）独立静态审查，不是实包行为验收。先读 AGENTS、本人线程、OWNERSHIP、P553、D295/D300、reviews/P553.md、方案审阅及变更设计 §3、任务与相应规格。候选只读检出 /var/tmp/p553-review.0feV4m，3ecc1181cf4239d8f282b7d7160d4717bba3e86a，基准 e13736d8。不得改候选。以实际差异、源码调用与读者可执行的操作为依据，不复述开发报告。

核范围和命令入口、帮助语言及示例、doctor、生成指引和旧项目迁移。特别查调用项目和源码维护是否混淆、普通包缺维护脚本时给出的路线是否可行、是否会误报成功或掩盖真实运行错误、声明与现有帮助入口及 tests/help-surface.sh claims 的实际关系；核 10502d71 是否解决日常指引和排队说法的两处矛盾。检查会影响实际交付的反例和最小改动，不查无关历史文案、不重审 P552 或代评 P551。区分能静态确认的事实与需用同一普通包实装一次查明的事项，不建议重复安装。

仅允许静态读取、git --no-optional-locks status --porcelain 前后核对、git diff --check e13736d8 HEAD 和 Git 内容、范围比较。不执行产品、脚本、样例、校验、team review、测试、打包、安装、容器、清理、模型或共享锁。行为按 3.1/3.4 在整合后另行派发。本轮只在本人分支写 docs/team/reports/V233-verify.md，结论 PASS/FAIL 限静态审查，列实际依据、未核范围。小步本地提交 V233 与 Agent: verify，不推送合并或改中央记录，不含私人路径。

07:12 UTC · 第二轮仅 3ecc1181→02027a8f4094f0e6df62d2c7bf46f5bd592da3d7；新固定检出 /var/tmp/p553-review.m2TQr1。首轮两个问题与直接影响：6d42756b 性能指引按实际环境，e016d460 的第 19 段正常/反例、命令与语义分工、共用 os_flip_red 的既有调用是否会新增误判。判断以最终差异为准，不判已撤中间稿，不重复已过审内容。git diff --check 3ecc1181 HEAD 代替首轮起点。仍只读静态，更新本人原报告并保留首轮证据，禁止实测或安装。
