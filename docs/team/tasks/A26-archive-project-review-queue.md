---
id: A26
title: 定稿按项目排队的验收说明
agent: dev3
deps: P545,V227
category: docs
phase: archive
change: scope-review-queue-by-project
specs: verification
deltas: -
branch: task/A26-archive-project-review-queue
---

仅非实施者收尾。读 AGENTS、本人线程、OWNERSHIP、D241/D298、P538 方案、P545 与 V227 报告及 reviews/V227.md，按 openspec-archive-change 和项目 OpenSpec 规程执行。PM 已接受原验证者在实际合入版本 74447d25 的证据。D298 仅确认已审文字定稿，不准改产品或补测。

在本人干净任务分支检查 team change status scope-review-queue-by-project，区分清单的 3.1 与未完成任务；A26 外不得有未完成任务。核实际清单和证据，P541 为撤回草稿，不复用。任务 3.1 有完整证据才勾选并附简短指针，保留限定范围和观察限制，不宣称全量，单独提交。核对原四条及正式规格基准从 81e2fccf 起未漂移。按原生工作流先在自己的 /var/tmp 私有副本试做 openspec archive -y scope-review-queue-by-project，确认只把经审的 verification 四条说明同步，其他段落及次序不变、变更目录原件按原样移动，声明格式差异，再在本任务分支执行同一命令。内容偏差、额外写入、前序未完成或无法确认即 BLOCKED，禁强行跳过。不要编辑其他提案、活项目配置和现有中央记录。

使用本项目固定 OpenSpec 版本和本机可执行 Node，按 D226 仅 openspec validate --all、bash skills/teamsmith/tests/spec-refs.sh --check、既有账本隐私与 Git 字节核对及 git diff --check；不跑全仓 strict、产品测试、team review、共享锁、安装或发布。只写分配的规格、变更及对应移档目录、docs/team/reports/A26-dev3.md。报告给真实命令、证据与范围，保留异常。带 A26 和 Agent: dev3 分步本地提交，不推送、合并或清理其他工作位置。
