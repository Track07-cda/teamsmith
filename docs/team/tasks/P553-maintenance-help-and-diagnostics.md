---
id: P553
title: 区分普通安装与源码维护的诊断、帮助和迁移说明
agent: dev3
deps: P544,V226,P552,V232
category: code
phase: apply
change: separate-maintenance-tests
specs: verification,init-skill
deltas: -
branch: task/P553-maintenance-help-and-diagnostics
---

只实施 separate-maintenance-tests/tasks.md 1.3。先读 AGENTS、本人线程、OWNERSHIP、D294/D295/D300、reviews/separate-maintenance-tests-proposal.md 的 ACCEPTED、P544/V226、P552/V232、设计 §3 与两项规格。按 openspec-apply-change 先读 openspec status --change separate-maintenance-tests --json 及 openspec instructions apply --change separate-maintenance-tests --json。D300 取代提案原待定处，基准是实际已合入的 P545 74447d25、P546 841a3729、P550 1ed65a60、P552 df747b7e。

仅可修改 skills/teamsmith/ 下 scripts/lib/cmd-project.sh 的 check "perf suite" 单个检查块、scripts/lib/cmd-docs.sh 的 smoke/test、perf 转交及缺失处理、scripts/strings/help.{en,zh}.tsv 对应条目、SKILL.md、references/{protocol,workflows,migration,troubleshooting}.md、templates/PROTOCOL.md.tmpl 和仓库根 CONTRIBUTING.md 与 1.3 直接有关的段落及本人报告。按设计保持入口、语言、参数和返回值，不让普通项目误把工具自身测试当成项目验收，保留已有项目原命令和同版本源码路线。先核现有帮助和 tests/help-surface.sh claims 实际约束，只读不运行。不要新增配置、脚本、测试或单独路由。若范围外必须改，给具体位置和后果，按 BLOCKED 交回。

P551 同时做 1.1–1.2，不动其目录、磁盘、锁或其它检查逻辑；包清单、安装、所有 tests、正式规格与变更工件（含 tasks.md）均另派。不要动已确定的角色、合并授权、验收排队、现用项目及配置。不要承诺精简包已发版或已验证。

本轮仅静态实施：改动 shell 逐一 bash -n、git diff --check、Git 范围核对，走读相关示例与中英文帮助。替代默认测试；严禁运行任何产品命令、样例或测试脚本，禁止 review、容器、安装打包、模型、清理及共享锁。行为由非实施者集中在私有环境验收，同一普通包只装一次。在本人工作树小步本地提交 P553、Agent: dev3，不推送合并，不改中央记录。只交 docs/team/reports/P553-dev3.md，列实际差异与静态结果、未验边界、后续接入点，不含私人路径。

06:53 UTC · V233 首轮退回，继续原分支。只增加 skills/teamsmith/tests/smoke.sh 第 19 段中原 TWO-GATES-MISSING 判定和对应删除样本的写权。原位保留同一分工检查与反例，不另加组或断言计数；现有真实指令能否找到交由脚本，说明含义交由独立人员判断（D295）。不要依赖固定英文句子，故意移除真实指引后才可判为反例生效，读取或删改失败不可当成功。不改其它测试或复原旧文案。第 6b、34c、40 段由 P551 处理，勿碰。另按 tests/perf.sh:518–531 实际行为修正 1.3 已授权范围内的帮助与指引：只有实际使用指定镜像的读数才是发布参考，容器不可用时可能改用宿主，即使成功也不是参考。只选 --container 不是证据，不改 perf 实现。对照 reviews/V233.md，保持本任务原有仅静态命令边界；严禁执行任何测试或测量，更新本人的报告后交回。

07:06 UTC · 09158005 仍需按 D295 收窄，见 reviews/V233.md。允许在同一第 19 段已有 os_flip_red 内最小调整复制、读取、修改结果判定以复用，保留其他检查语义、数量与目的。不运行任何测试。
