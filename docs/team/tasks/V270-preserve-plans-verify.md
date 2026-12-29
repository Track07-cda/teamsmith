---
id: V270
title: 从首次使用和接手入口独立核对规划保存指引
agent: verify
deps: P592,V266
category: verify
phase: verify
change: preserve-project-plans
specs: memory-and-deps
deltas: -
branch: task/V270-preserve-plans-verify
---

12-29 19:21 UTC · 只复核合入版。原人原任务原会话从 1eaeeae05 继续，PM 新独立检出 /var/tmp/p595-merged.CEdwUqrT（61:493283578:700:1000），实际 dev 和 public/dev 为 b00b0484314093e5c25a60a72f89c8f5ee186d56，树 e3ccde4f49d90e014bf8232f0f3f6405d77b2bc6。候选两件原件均移存、比对通过。核身份、前后干净含忽略项，检查相对 66159332a 的变更和评审依据。只在实际指引、模板及相关依据不变时沿用六场景阅读结果，说明两项反例是否仍成立。原任务工作树只执行一次以下正式复核：
```bash
TEAM_GATES='git diff --quiet 66159332aaa982dad9b4d4bd2a9915ce3bd66e97 HEAD -- skills openspec docs/team/reports/P595-dev3.md && git diff --check e907adc5c3614c35633e0c9265b21c3346e15a1e HEAD && OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate preserve-project-plans --strict --no-interactive && OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all --no-interactive' bash skills/teamsmith/scripts/team review P595 --dir /var/tmp/p595-merged.CEdwUqrT --branch b00b0484314093e5c25a60a72f89c8f5ee186d56
```
按原要求 team_bg_run、首异停、两件中央记录由命令生成，报告只追加实际命令和结果、3.1 范围与未验、三份副本是否用毕，原账本检查与交付要求不变。不勾清单、不改其他文件、不自行定稿或清理。

12-29 19:14 UTC · 首轮修订已交。原人原分支原会话从 78e6da78f 继续。首轮候选留原址，另用 PM 新检出 /var/tmp/p595-recheck.75iH2GfE（61:493272705:700:1000），HEAD 66159332aaa982dad9b4d4bd2a9915ce3bd66e97，树 3b44088a67cd3f16b7ae644a938e1a97245f2b89。核身份及前后干净含忽略项；仅看 git diff 7d3b9ac38 HEAD 两件和必要上下文，按本人首轮报告 35–41 行原反例复核许可与改意依据，核相邻职责。其余不变即复用首轮证据，不重读全部。首轮没有跑正式检查；如无阻碍仅执行此次命令，原中央件均应不存在：
```bash
TEAM_GATES='git diff --check fa6853eb98caeab3a0fe7f1e522dd950e79bd095 HEAD && OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate preserve-project-plans --strict --no-interactive && OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all --no-interactive' bash skills/teamsmith/scripts/team review P595 --dir /var/tmp/p595-recheck.75iH2GfE --branch 66159332aaa982dad9b4d4bd2a9915ce3bd66e97
```
沿原 team_bg_run、首异停、证据与提交要求，报告只追加定点结论和上述命令实际结果，交代两个副本是否用毕。不改进度、不清理、不跑产品。合入后另给固定提交。

独立验 P595 的文字实施，非自主行为实验。先读 AGENTS、本人往来、主检出 OWNERSHIP、D326/D333/D337、reviews/preserve-project-plans-proposal.md、P595 任务书最近交接。按同源 worker 与 opsx-verify 在下列独立候选只读核状态、任务、全部工件、正式磁盘条款、八份变更全文，区分报告 241 行起的勘误与 275 行起本轮陈述，不采信已撤回的检查。不去开发者工作树。

固定独立检出 /var/tmp/p595-review.WHF8pYo6（61:493253624:700:1000），提交 7d3b9ac3840484f616cd1b30e6b3212935ae2a2b，树 530b7bc1caa0ab9d8f150fb3f4247b3f40c76e6d，基准 fa6853eb98caeab3a0fe7f1e522dd950e79bd095。前后核 realpath、stat、git rev-parse HEAD 'HEAD^{tree}'、git status --porcelain --ignored 为空，核 git diff --name-status fa6853eb9 HEAD、git diff fa6853eb9 HEAD、wc -l skills/teamsmith-init/SKILL.md。独立副本中只读执行：
```bash
export OPENSPEC_TELEMETRY=0
openspec list --json
openspec status --change preserve-project-plans --json
openspec instructions apply --change preserve-project-plans --json
```
按 tasks.md 3.1、设计“独立审阅的读法”及变更规格六个规划场景逐一读到实际位置，重点试反例：没有方案的首单、同链接两次不同图与许可、未决延期、旧项目复用、只读或私有材料、补写时只有排队证明。分别从首次和接手看两种流程，核相邻职责及原四场景。记录与原文不符、实际影响和应改位置；不能用关键词、链接可达或规格命令代替。3.1 须待实际合入复核才完整；不勾选，不把候选通过当作定稿。列完整性、正确性、一致性及未验，分开是否可合入和是否可定稿。

无阻碍才从本人任务工作树核 common.sh 支持下列环境覆盖、中央两件不存在，使用 team_bg_run 一次执行以下原生 review（文字任务，按 3.1 限范围，D226 单项严格、全库普通）：
```bash
TEAM_GATES='git diff --check fa6853eb98caeab3a0fe7f1e522dd950e79bd095 HEAD && OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate preserve-project-plans --strict --no-interactive && OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all --no-interactive' bash skills/teamsmith/scripts/team review P595 --dir /var/tmp/p595-review.WHF8pYo6 --branch 7d3b9ac3840484f616cd1b30e6b3212935ae2a2b
```
仅原生 review 在主检出写 docs/team/reviews/P595.md 和 P595-verify.log；由 PM 收存，不手改。只在本人工作树提交 docs/team/reports/V270-verify.md，含 V270 与 Agent: verify，短报结论、版本、逐项行号、实际命令与退出码、证据位置、是否用毕。git diff --cached --check、git diff --cached --name-only；报告提交前和后各一次：
```bash
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
提交后结果仅随通知。不得跑产品、套件、模型或容器、联网、改候选或另做测试；失败保留原件停报，缺证不补猜，不清理、不推送。合入后由 PM 另给实际提交和副本，届时仅复核差异与相关处。
