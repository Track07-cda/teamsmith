---
id: P603
title: 修订项目独立查证和 PM 启动诊断方案
agent: dev
deps: P601,P602
category: analysis
phase: propose
change: add-interaction-agent
specs: notify-and-inbox,memory-and-deps,pm-lifecycle,agent-adapters
deltas: notify-and-inbox,memory-and-deps,agent-adapters
branch: task/P603-independent-pm-questions
---

12-30 06:41 UTC · **从 9adf73ada 只改一个问题**。见 `git show 7d5a0aea7:docs/team/reports/V271-verify.md` 第 149–161 行，PM 对照 494a60338 common.sh:4397–4416,4442–4450,4543–4553 确认：新开窗口照抄 render 仍写原项目。只修 design:92、specs/agent-adapters/spec.md:74–75，及 tasks:33 的对应检查说明；保留原命令供核对，先查程序和参数，获准重现时只能用一次性测试项目、独立状态及会话，不能隔离或保留必要条件须说明不能重现，不能在原项目执行。不新增通道、不改变现有发布失败处置。不改 D339，问答方案和沿用原启动入口已过独立审查。按末段只对修订版单次校验和差异检查，原分支另交改动和追加报告各一笔，报告提交后通知。无产品修改、实际复现、模型或发布。

只按 [D339、D340](../DECISIONS.md) 修订原变更 1.2 及必要的 1.1 衔接，问答改选 A 与诊断调整分笔提交。原调查和原提案作者按本项目 propose 指引续修，不新建变更、不实施。先读 AGENTS、本人线程、OWNERSHIP、D291、D336–340、[审查末段](../reviews/add-interaction-agent-proposal.md)、[P601](../reports/P601-dev.md)、[独立复核](../reports/V272-dev-bob.md#L140) 140–179、216–240、V271:133–147；对照现有工件和对应正式规格。只从本人工作树读固定 Git 对象，不进他人目录。
```bash
export TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"
pwd && git branch --show-current && git status --short
git rev-parse HEAD HEAD:openspec/changes/add-interaction-agent
# 基线为本任务书所在 dev 提交；原方案目录 3982f635584e39851eab11d5720c7825194f7119
c=494a6033847858ab3c5cc048e85d061bdd2913b0
git rev-parse "$c^{tree}"  # 60c317a4c2c9caa35dd381cf0a31950ba56bbcf3
git diff --exit-code HEAD "$c" -- openspec/changes/add-interaction-agent
git show "$c:docs/team/reports/P600-dev3.md" | nl -ba | tail -59
git diff --stat 52c0e32be "$c" -- skills/teamsmith/extension/team-chat-exchange.ts skills/teamsmith/scripts/chat-exchange.mjs
openspec list --json
openspec status --change add-interaction-agent --json
```

以 D339、P601 及复核中尚未证明之处为边界，把原来依赖普通 PM 对话收题的文字与验收例改为 A。用同一预览决定只在聊天中、更新到项目记录后两个时点对照，区分记录、实际结果与未知；核对普通 PM 直接指令、暂停和争议事项不被查证取代。交代如何判断本题实际接入、模型服务与资料许可、忙闲、取消、答复回传及中断补答，避免沿用普通 PM 历史作实收或查毕凭据。保留原问题、同次查证、不重复、普通回复、私话和诊断边界。方案须明确哪些实现与检查可复用、哪些 B 专用处理能去掉，不能仅改名。沿用原验收组，不改 Pi、不另起常驻角色、重复推理、另造历史或扩大权限。另核 494a60338 的 common.sh:4113–4117、tests/smoke.sh:6602–6604、agent-adapters:188–193 与现有 design:45：V272 实际普通启动多带问答扩展，原严格比较失败。查能否从现有同源入口接入而不改变普通命令、能力范围或重复加载；不得靠改期望、放松规格或移除检查解决，无法做到时报告具体冲突。

D340 另据 V271:133–147 及 P599:175–193，新增原变更内 agent-adapters 对应的最小 MODIFIED 条文，区分可确认的错误与来源未分的窗口文字，核两处诊断文件。对照 pm-lifecycle:156–158 和现行非零退出，保留其他行为。明确原命令只交混合输出时的排查方式、恢复旧对话的反例；不得仅凭 stderr、时序或程序名认定来源，不设新输出通道或擅定权限。保留能独立取得的错误，不要求还原无法确认的文字。仅改相关场景，不趁机突破默认命令的约束。

仅可改 `openspec/changes/add-interaction-agent/` 下 proposal.md、design.md、tasks.md、specs/{notify-and-inbox,memory-and-deps,agent-adapters}/spec.md 及本人报告 `docs/team/reports/P603-dev.md`。不勾完成，不动正式规格、产品、测试、配置、共享记录或其他目录。不得运行产品、Pi、模型、容器、实验或联网，不接触真实会话和凭据。
```bash
openspec validate add-interaction-agent --strict --no-interactive
git diff --check
git diff --cached --check
git diff --cached --name-only
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
报告前后各核名单，提交后结果随通知；另核 `git diff --check <基线> HEAD`。报告只写实际变更与行号、反例、未验项和可复核命令、输出、退出码。方案、报告分笔本地提交，含 P603 与 Agent: dev，不推送，不合并。交 PM 另派非作者复核。
