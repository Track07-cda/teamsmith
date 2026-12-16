---
id: P545
title: 让不同项目独立验收并保留同仓和大型测试排队
agent: dev-bob
deps: P538,V224
category: code
phase: apply
change: scope-review-queue-by-project
specs: verification
deltas: -
branch: task/P545-project-review-queue-implementation
---

# P545 · 让不同项目独立验收并保留同仓和大型测试排队

**本轮仅写代码、文档和测试文件，不运行任何行为测试。** 禁止运行 smoke.sh（含 --select）、flip、review、安装、部署、任何 tests/ 脚本或另起真实模型；不要执行工件里的示例命令。只允许末段静态命令、下列两项 OpenSpec 读取及本任务分支的读写与 Git。D294：从此次派单干净基线和已审方案独立实施；不得读取、导入、拣选或复用已撤销的 P541 实现或测试草稿。不使用其他工作树。不自行扩展授权。独立验收另派。

用户授权按总计划开工（D293）。先核本任务分支、AGENTS、自己的线程、OWNERSHIP 和所涉规格。按 openspec-apply-change 读取 openspec/changes/scope-review-queue-by-project/ 的 proposal、design、specs、tasks 及 docs/team/reviews/scope-review-queue-by-project-proposal.md（ACCEPTED）；先执行 openspec status --change scope-review-queue-by-project --json 和 openspec instructions apply --change scope-review-queue-by-project --json。仅勾已完成的部分，不把待验证事项勾成通过。

以 P538 方案 81e2fccf、V224 复审 8c900f01 为准。只实现 tasks.md 1.1–2.4（含“怎么跑原有四段及 §36⑤”）；3.1 留独立验证。先交付同仓识别与普通 review 的最小可查提交，再分步提交嵌套等待、未进场记录与测试迁移。忙时不重放已执行步骤，不得将任何漏跑当通过。不要另建锁服务或推断门禁命令。技术范围若不够先交回实际冲突。

只写 skills/teamsmith/scripts/lib/{cmd-review,gate-lock}.sh、skills/teamsmith/tests/{smoke.sh,flip-p310-lock.sh,section-paths.tsv} 的锁相关位置（§10/34/34b/34d/36⑤ 和必须的锁入口）、references/protocol.md §9b 及 references/config.md 的排队说明（两者相对该 skill）、本变更 tasks.md 和本人报告。其他人使用 smoke.sh 的不同段，勿重排或整文件改格式。用原行为对照替换旧等待或变量自述断言，不增段。测试中新临时路径遵循 TMPDIR 约定。报告提供独立复验者在私有环境执行改过的入口、选择方式及如何判断实际进场。

仅静态自查。独立验证者另按任务 3.1 在隔离仓跑真实嵌套和顺序检查；不自己启动套件、tmux 测试或 review。

本任务的接受命令替代默认全套：所有改动 shell 用 bash -n，git diff --check "$(git merge-base HEAD main)" HEAD，OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate scope-review-queue-by-project --type change --strict --no-interactive。报告列实跑命令、原始结果与未验范围。不占、不试取、不删除共享锁；不跑全量或其他任务检查。只在本人工作树本任务分支小步提交，附 P545 和 Agent: dev-bob；报告 docs/team/reports/P545-dev-bob.md。公开账本不用真实用户名、其他项目名、绝对家目录或凭据。不改看板、项目运行状态、其他项目，不推送合并。
