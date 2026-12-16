---
id: V226
title: 独立审阅精简安装与维护测试分离方案
agent: verify
deps: P543
category: verify
phase: verify
change: separate-maintenance-tests
specs: init-skill,verification
deltas: -
branch: task/V226-separate-maintenance-tests-proposal-review
---

仅方案审阅，不是产品验收。独立只读检出 /var/tmp/p544-review-0b0acf25.5bXOz3，版本 0b0acf25930f38478826c67a33c51bda46f9c74d，起点 f7c2b0ab。读本人线程、任务书、OWNERSHIP、P543、P544、两份正式规格及本次全部工件。结合现有源码判断，不采信作者自述。P541/P542 已撤回，P545/P546 按原方案继续，交界以集成时实际版本为准。

查普通安装与维护检出是否真能分离，特别是 npm 与 Git 来源、复制和链接、诊断与项目自身验收、旧测试路径、清理命令如何判归属且不会误清、帮助/性能入口、真实安装与现有反例能否只做一次、场景保留和是否无意放宽已有规格。检查交叉改动能否独立交付。只报会改变决策的具体证据、缺口和最小修改。不要替用户决定兼容取舍。

只允许静态阅读、独立检出前后 git --no-optional-locks status --porcelain、git diff --check f7c2b0ab HEAD、OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate separate-maintenance-tests --type change --strict --no-interactive。不得运行产品、清理、安装、模型、team review、smoke 或任何测试脚本，不得占用或试取共享锁；不改候选、不动主检出和其他项目。只写本人任务分支 docs/team/reports/V226-verify.md，给 PASS/FAIL 和覆盖边界，git diff --check 后本地提交，带 V226 和 Agent: verify，不推送。
