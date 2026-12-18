---
id: P570
title: 区分性能测量与正确性测试的占用记录
agent: dev2
category: code
phase: apply
change: -
specs: verification#The performance suite is separate, self-describing, and its numbers are reference-only
deltas: -
branch: task/P570-perf-holder-identity
---

读 AGENTS、本人线程、OWNERSHIP、D294/295/308、verification 132–165、1988–2000、2051–2099 和已批准 openspec/changes/archive/2026-12-17-scope-review-queue-by-project/design.md §2 第 1 点、P545、V227。此为既有规则实现勘误，仅限维护源码，不增功能。本任务基于 dev；与 dee1e969 核对目标文件相同。不碰 V245 现场。

V245 第 35 节的 p35-guard.log 只有两处命中：tests/smoke.sh:20030 的临时脚本名和 20042 记录中的命令名被视为调用测量。第 34 节 P545⑤ 四条为绿，但它显式写了 perf；实际 tests/perf.sh:199 调用 gate_lock_write_holder 末尾看似缺角色，scripts/lib/gate-lock.sh:402–432 默认 suite，510–515 新字段优先于命令名，642–659 读者据此判断祖先。先沿实际路径核实，不能只改到扫描绿。若与事实不符、需改生产或共享脚本、改变锁文件或队列规则，立即 BLOCKED 报 PM。

只允许修改 skills/teamsmith/tests/ 下两文件：① smoke.sh 的 P545⑤ 部分给独立模拟脚本明确的持有者名称，不以测量脚本名结尾；记录的命令名必须保留与真实 perf.sh 相同的值，按现有常量体例使用单引号字面量。勿拆词、改检查器或豁免，不执行测量，不改用例数、原有父子证明、私有隔离、真实持锁与断言。② 若证实真实持有记录遗漏角色，perf.sh 仅在上述调用补显式 perf 角色，与样本一致；绝不修改锁机制、命令文本、文件位置、输出、计时或退出码。核其它同类调用点，范围外只报。无需新增检查；独立验收必须另用真实记录写入路径对比原版与修订版，不能靠合成样本通过代替。

本轮只静态阅读、rg、只读 Git、bash -n 两个目标文件、git diff --check 与 git diff --cached --check。不跑测试、产品命令、性能测量、容器、锁、终端或清理，不改其它路径。仅在本人分支小步提交，附 P570 与 Agent: dev2；报告 docs/team/reports/P570-dev2.md 单独提交，说明命中原因、角色参数传递与读取、最小差异、未验项及独立定点验证建议。严禁推送合并或操作现有项目。
