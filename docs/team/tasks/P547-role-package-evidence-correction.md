---
id: P547
title: 勘误角色指引方案中的 npm 声明与实包缺项
agent: dev2
deps: P540,V225,V226
category: analysis
phase: propose
change: split-guidance-by-role
specs: init-skill
deltas: init-skill
branch: task/P547-role-package-evidence-correction
---

仅已审方案的单句勘误，不是新方案、实现或测试。原作者正在独立核对另一事项，你接手此次文字核对，不能参与本项实施。先读 AGENTS、本人线程、OWNERSHIP、该变更及 init-skill 正式规格。按 V226 报告最后一节、原 install-shape.sh:1661–1665 核对 split-guidance-by-role/specs/init-skill/spec.md:155。只改该场景矛盾一处，保留本变更四个入口及新增入口缺失的原有反例，别改取证方式或其他场景。对照 separate-maintenance-tests 的相同判据但不带入后续精简。只在本人分支改上述一处和本人报告 docs/team/reports/P547-dev2.md。
只允许静态阅读及 git diff --check、OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate split-guidance-by-role --type change --strict --no-interactive。禁止全部测试、打包、安装、模型调用、容器、review、共享锁。不改其他项目或主检出。报告给出准确差异、依据和未运行范围，原分支小步本地提交带 P547 和 Agent: dev2，不推送。交 PM 安排非作者只核此处。
