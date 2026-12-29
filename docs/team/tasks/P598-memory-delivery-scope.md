---
id: P598
title: 按拆分决定限定本版记忆插件交付范围
agent: dev-bob
deps: P593,V267
category: analysis
phase: propose
change: recommend-magic-context
specs: memory-and-deps,init-skill
deltas: memory-and-deps
branch: task/P598-memory-delivery-scope
---

12-29 18:32 UTC · 仅处理待定稿清单的相邻行冲突。PM 用 git merge-tree --write-tree 301fe4080 4a3deeb55 预查，仅 openspec/changes/recommend-magic-context/tasks.md 冲突，尚未尝试合入 dev。由你在本人干净任务分支从 f815f99e221aec4d42a2b19a9f3f1c9c6ed585da 继续。以下是仅限本人本地任务分支的衔接授权，取代下文不并入候选和不带进度的限制；不是改动产品、验收、合入开发分支或合并 PR/MR 的授权。

先核分支、干净状态与基线。只在 task/P598-memory-delivery-scope 使用 git merge --no-ff --no-commit 301fe4080c53e4d586acb3fc55473cc876180546 引入固定底本，预期退出 1 且 git diff --name-only --diff-filter=U 仅为上述清单。核对唯一冲突，原进度与新验收文字均须原样保留：1.1–1.3、2.1 按 301fe4080，2.2 按 f815f99e2 未勾。仅手工编辑并暂存这一个清单。其余均须是 Git 自动带入的未改原件。不得选择任一侧整份覆盖、修改其他路径，或改变任何已提交的文字、进度、模式。

提交前后核 git diff --check、暂存差异和路径；与 301fe4080 比较整个 skills、README.md 和 P576 原报告须无差异；与 f815f99e2 比较整个 openspec 唯一差异须恰好是原四个勾选。相对 f815f99e2 仅 P576 原来的 20 个路径，另用 git diff --check 和原固定 ledger-ban 在提交前后核对。在本人任务分支创建保留两个父提交的本地衔接提交，含 P598 和 Agent: dev-bob。无需新增报告提交，直接随通知交回命令、实际退出码、结果和两个父提交编号。首个非预期差异或错误停在现场交 PM，不放宽检查。不重跑产品、模型或原静态检查，不改其他目录，不推送。由 PM 另备固定副本给原 V253 复核。

这是对在途方案的范围修订，不是重做方案、实施或验收。先读 AGENTS、本人的往来记录、OWNERSHIP、DECISIONS 的 D311、D328–329、D331–332、D335，reviews/recommend-magic-context-proposal.md、reviews/V253.md 最新记录，现行两份正式规格相应要求以及本变更全部工件。按 openspec-propose 修订，核原案与产品候选 301fe4080 的差异；后者仅用 git show / diff 读取，不切换、不合并。

只按 D335 修订 openspec/changes/recommend-magic-context 下 proposal.md、design.md、tasks.md 和 specs/memory-and-deps/spec.md 的有关文字。原有“项目文件优先”要求和工具可用时的指引仍保留，区分指引和经实测可保证的效果；已有设置、无插件接手、完成通知、初次两种路线及其余全部验收标准不变。核对各处查证、检索和两条实测路径的对应关系，不把范围外的行为算通过，也不要把旧案、失败记录、未验事实写成产品要求。不要改动原任务勾选状态或改写 1.1–1.3、2.1 已有进度行；由 PM 组合核对。涉及不可避免的冲突交 PM，不私自改 301fe4080。禁改正式规格、其他变更、既有报告、产品、测试、在用配置或指引，不使用任何私存原件/真实会话，不联网、启动产品、容器或模型。

仅本地分支，检查使用已安装的 1.16，长检查 team_bg_run。按顺序执行：
```bash
export PATH="$HOME/.bun/bin:$PATH" OPENSPEC_TELEMETRY=0
openspec list --json
openspec status --change recommend-magic-context
# 修订后
openspec validate recommend-magic-context --strict --no-interactive
git diff --check
git diff --cached --check
git diff --cached --name-only
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
审阅暂存实际差异。方案与 docs/team/reports/P598-dev-bob.md 分开提交，含 P598 和 Agent: dev-bob。简报只列改动与保留边界、固定版本行号、命令和结果，不复制需求；报告提交前、后均做固定账本检查，末次结果随通知。异常停报，禁止忽略错误，不合并推送。交 PM 由原 V253 独立复核，不宣称已通过。
