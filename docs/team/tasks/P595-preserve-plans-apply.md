---
id: P595
title: 实施完整规划保存指引与路线图模板
agent: dev3
deps: P592,V266
category: docs
phase: apply
change: preserve-project-plans
specs: memory-and-deps
deltas: -
branch: task/P595-preserve-plans-apply
---

12-29 19:12 UTC · V270 首轮退修。原人原会话从 7d3b9ac38 续办，只改 skills/teamsmith/references/workflows.md 的 J:831–843 对应段与本人报告。先用 git show 78e6da78fc5be11955a5220496b83990cc872d29:docs/team/reports/V270-verify.md 读 35–41 行，核变更规格 11–14、51–63、73–82。两处都用简短指令替换笼统说法：在既有记录中记清每次许可对应的实际交付正文、适用图和范围；改意、延期时指明所据证据。无法核实时标出缺口，不猜、不新增表、文件、额外流程或私有引用。其余规则、五件指引、规格、tasks.md 进度均不改。

按两个反例回读：两稿内容不同、后交第二稿但只批准第一稿；两份评审中只有一份支持延期。报告只追加本次行号、差异、读法及未验边界。本次不运行产品、模型或规格校验，后者由原验证者按 V270 完成；git diff --check、git diff --cached --check、git diff --cached --name-only，按下文固定命令在报告提交前后各检查一次，后一次随通知。文字和报告分两笔本地提交；保留旧稿与勘误，不清理、不推送。

12-29 18:55 UTC · D337 续办，前序共用文件已释放。原人原分支原会话从 f742e5393 继续；先读主检出本条、OWNERSHIP 和 reviews/preserve-project-plans-proposal.md 最新条。原报告 241 行起的勘误保留，未执行不能写已通过；原 2.1 模板不重做。仅在自己的干净工作树，用 Git 把固定基准 fa6853eb98caeab3a0fe7f1e522dd950e79bd095 接入原任务，不切换分支、不变基、不合入 dev、不推送。PM 已预查无冲突；有冲突或身份不符就停报，不手调。检查命令：
```bash
test "$(git branch --show-current)" = task/P595-preserve-plans-apply
test "$(git rev-parse HEAD)" = f742e5393b93d920a824d3a367cf2a11dfc1c328
test -z "$(git status --porcelain)"
git merge --no-ff -m 'chore(P595): bring in reviewed project guidance before the handover' -m 'Agent: dev3' fa6853eb98caeab3a0fe7f1e522dd950e79bd095
test "$(git rev-parse 'HEAD^{tree}')" = 12fd69b8b4031b7ce03fccafe5eba9ee550f18d5
```
以上仅衔接起点。按原检查命令和 opsx-apply 先取实际进度，再按设计 3 与新交接的五段做 1.1、1.2、1.3、2.2；每项做完只勾对应进度并读回。五处是上限，已有同义指示就保留，不扩大工作流章节、修改命令或安装顺序。用 wc -l skills/teamsmith-init/SKILL.md 核对原 99 行限制。3.1、正式规格和其他提案不改；不改本仓项目资料、既有项目、测试或配置。不跑产品、实验或模型。按原要求分笔提交，报告只追加本轮简明结论、位置、实际命令与结果、未验项。固定账本检查提交前及报告提交后各一次，提交后数据只放通知。失败停报，不自行追加纠错测试或循环提交报告。独立验收另派。

12-29 09:37 UTC · 97ebf5604 仅报告勘误。保留原文，末尾单独追加简短更正，不改产品和进度。报告第 65 行所称四版本相同 74–105 行均一致、rc=0 不成立：c2c8f2d54 中该标题在 87，至下条 120；另三版在 74，至下条 107。PM 按同一标题边界比对正文和原四场景相同，但同一行号的内容不同。请核实原证据，撤回错误对照和无依据的返回码，区分这次只读核对与当时真正做过的检查。第 81 行 OWNERSHIP 在 262b8f170 的授予行是 9，不是 4。第 168、219 行分清勾选前后及写报告时尚不可能知道的提交后结果；无原件不追认。只需 git 只读对照、git diff --check、固定账本检查前后各一次；不得另加报告来证明最后一次报告提交后检查，用通知报实际结果即可。原任务分支单笔后停，五处共用文字仍未交接。

12-29 09:32 UTC · aababe325 首笔复核。原 2.1 范围内修正一处：模板的 “Write a short plan inline … or link …” 没有条件。对照变更规格 First task without a plan：只修导出标题且没有现成方案，按这句仍须写或链接方案。请把保存指引明确限于确有方案时；无方案直接填原有阶段目标、可核结果等即可。不要新增步骤、长说明或其他文件，也不改已勾进度。核对模板前后两种读法及已有规划的入口，模板修订单独提交；原报告未交的一并写进首份报告，已提交的追加修正。其余写权与检查不变。

先读 AGENTS、本人往来记录、OWNERSHIP、D326/D330/D333、reviews/preserve-project-plans-proposal.md（ACCEPTED，含 12-29 交接）、reports/V266-dev-bob.md 修订结论、正式 memory-and-deps 磁盘条款。按 opsx-apply 阅读 preserve-project-plans 的 proposal、design、specs、tasks 四件。只在自己的任务分支实施；不参与 0.5.2 或 V253。以下为同一实施任务的首笔交付。

现仅释放设计第 3 节路线图模板一项，做 tasks.md 2.1。先核 1.1 已知部分：对比本分支起点、已定稿普通流程和 301fe4080 记忆候选（只读 git diff / git show，不去其他工作树），列出后续需要交接的段落和风险。只改 skills/teamsmith/templates/ROADMAP.md.tmpl，按原模板语言与设计精简；用设计中首单和旧项目案例读实际相对入口，核已有看板能返回，不另写看板或要求旧项目重建。完成该项才可只勾 openspec/changes/preserve-project-plans/tasks.md 的 2.1。兼顾现有引用与既有测试要求；发现冲突保留现场交 PM，不扩改。

首次、日常和 PM 接手五处共用文字仍由 P576 占用。只读，不抄候选、不提前改、不勾 1.1 或其他项；等 PM 交接实际合入版本再在同一任务继续。不改正式规格、其他提案或进度、测试、产品逻辑、现有项目文件或配置。不要运行产品、模型、容器、联网或新增任何检查。此次为部分交付，不宣称全部完成。

在本人工作树按以下静态范围检查（关闭遥测）；报告写明固定版本、段落依据、实际命令和退出结果、未验及接续条件。另记录模板改前改后、从首单和旧项目走读到的实际区别，不能只靠关键字判断。非实施者的整体验收由 PM 另派。
```bash
export OPENSPEC_TELEMETRY=0
openspec list --json
openspec status --change preserve-project-plans --json
openspec instructions apply --change preserve-project-plans --json
# 2.1 勾选后复查进度
openspec instructions apply --change preserve-project-plans --json
openspec validate preserve-project-plans --strict
git diff --check
git diff --cached --check
git diff --cached --name-only
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
模板与相应进度小提交，另笔 docs/team/reports/P595-dev3.md；检查暂存范围，隐私检查提交前和报告提交后均执行。含 P595 和 Agent: dev3，仅本地不推送、不合并。报告注明 PARTIAL 及 BLOCKED: 五处共用文字待 PM 交接，不重派、不自行切换基准。
