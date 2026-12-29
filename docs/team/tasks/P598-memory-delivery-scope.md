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
