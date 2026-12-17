---
id: P563
title: 移除合并后补交记录的快捷写入命令
agent: dev3
deps: P560,V239
category: code
phase: apply
change: safe-late-record-guidance
specs: verification
deltas: -
branch: task/P563-safe-late-record-guidance-apply
---

只实施已审阅方案和静态自查。先读 AGENTS、本人线程、OWNERSHIP、D295/D297/D303/D304、docs/team/reviews/safe-late-record-guidance-proposal.md、P559、V239 报告特别是 W1/S1；按 openspec-apply-change 在本人任务工作树核 root、status、instructions apply 并读全套工件与现行 verification 对应条款。以当前 dev 起点为准，保留已合入的协议说明及 P561 测试修正。

仅 tasks 1.1–1.3，分步提交。修改限 skills/teamsmith 下 scripts/lib/cmd-review.sh、references/{protocol,troubleshooting}.md 和 tests/smoke.sh 的 48、50 原场景，以及该变更 tasks.md 本人确实完成的项和本人报告。合并后所有结果都不给补交记录的写入命令，包括单侧新增；保留逐项清单、差异核对、删除标记、只读重查和明确的授权及复核要求。不改合并前入口、比较分类、退出码、权责或验收。不要替换整个文档、另建入口、扩写无关说明或新增测试段。按 design 第 3 节、V239 S1 对照逐项替换，仅撤掉已明确点名的旧命令检查。保留无关暂存及原有证据，不能执行打印的写入命令；混删等样本准备仅提交指定路径，不要带入产品改动。2.1、2.2 由非作者另行实测及复核，不代勾。若需越界先报。

验收替代通用命令：仅 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" 的 list --json、status --change safe-late-record-guidance --json、instructions apply --change safe-late-record-guidance --json、validate safe-late-record-guidance --type change --strict --no-interactive；bash -n skills/teamsmith/scripts/lib/cmd-review.sh && bash -n skills/teamsmith/tests/smoke.sh && git diff --check，另核暂存与起点差异。禁运行产品、样本、终端、容器、测试、team review 或锁操作，禁操作其他项目、中央记录、他人目录、推送或合并。只交本地任务分支，提交 P563 和 Agent: dev3。docs/team/reports/P563-dev3.md 写明确切影响、原检查到替代项及保留项、静态命令输出和未验范围，不写私人路径或标识。
