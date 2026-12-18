---
id: P567
title: 明确发布性能读数的实际来源
agent: dev3
category: docs
phase: apply
change: -
specs: verification#The two gates are discoverable, and the doctor names the next step
deltas: -
branch: task/P567-clarify-performance-source
---

先读 AGENTS、自己的线程、OWNERSHIP、D294/295/308、上列规格、verification 348–409 行、V233 与 P553 任务书末段。本任务仅修已定稿要求下的说明，不改行为。当前 dev 仅作修订起点，与冻结候选 dee1e969 的三份目标文件字节相同，先复核。V245 正在独立环境执行，严禁接触测试现场。

完整检查 #52 14b 实际 24 通过 2 失败。原文与测试副本均首先报 migration.md:244 把容器当作产品依赖。阅读 tests/smoke.sh:8741–8798 的逐行判据、tests/perf.sh 实际回退行为，核对同类行。限 skills/teamsmith/references/ 的 migration.md:244、protocol.md:1005、workflows.md:253 三处性能说明，分别明确是哪一条性能测试命令请求指定镜像，保留真实环境决定读数能否作发布参考、宿主回退不是参考、性能不作正确性判定的语义。优先把孤立选项改为完整的 `team perf --container`，不加无意义话题词、不挪行规避检查。保留已有可运行示例与安装指引。其他位置只读，若另有问题单列报 PM。不得改测试、放宽检测、改产品功能、版本或规格。

仅在本人工作树、本任务分支改上述文档和 docs/team/reports/P567-dev3.md。验收限静态阅读、rg、只读 Git、git diff --check 与 git diff --cached --check。报告写明首个命中为何造成两项失败、同类范围与最小修订、实际对照及未验边界，不得声称已跑过测试。禁止运行任何产品命令、测试、选择器、模型、容器和清理，不碰锁、其它工作树、中央文件、环境或配置。修订与报告分开本地提交，含 P567 与 Agent: dev3，不推送不合并。另由非作者独立补验。
