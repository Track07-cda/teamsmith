---
id: P558
title: 核查测试选择遗漏和清理命令报错
agent: dev2
deps: -
category: analysis
phase: explore
change: -
specs: verification#A changed-path list selects the sections to run, or the full suite
deltas: -
branch: task/P558-maintenance-test-gaps-explore
---

读本分支 AGENTS.md、本人线程、OWNERSHIP、D294/295 和上述现行规格。基于 29acc2cb 的产品内容，严格用本人工作树及任务分支。

只读核实 0.5.1 两项遗留，不纠缠已解决的标签问题。查 P535 报告末尾、当前 tests/smoke.sh 的 6d 通过引号拼接取 common.sh、当前选择器与清单：按最新声明和传递依赖，是否真会漏选，区分静态结论与尚需谁执行的最小命令。查 V220 在 e4173995 的 flip-baseline.log 曾 8 次 stop_fixture_seat: command not found（PM 已知线索），从 tests/lib/model-routing-roles.sh:291,298,304、task-model-routing.sh 定义与调用时序追到自检入口，区分原测试、变异副本和真实终端风险；不可从报错直接断言残留。另核 verification#A gate that cannot judge says so。仅基于仓内源码、报告与历史 Git，不读现有团队状态或外部原件。各给必要性、最小改法、可否复用已有验证，未知就明确指出；不要实施或增加检查。

仅写 docs/team/reports/P558-dev2.md。结论先行，有路径和行号。验收限静态阅读、rg、只读 Git、git diff --check 与 git diff --cached --check，报告不含私人路径、用户或会话信息。禁执行产品、测试、选择器、自检、容器、共享锁、终端操作、清理或安装；不改配置、运行现场和中央文件。按步骤提交，带 P558 与 Agent: dev2，本地交付，不推送不合并。
