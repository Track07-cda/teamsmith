---
id: P602
title: 由当前 PM 结合对话和项目记录回答项目问题
agent: dev
deps: P601
category: analysis
phase: propose
change: add-interaction-agent
specs: notify-and-inbox,memory-and-deps,pm-lifecycle
deltas: notify-and-inbox,memory-and-deps
branch: task/P602-current-pm-questions
---

原提案作者只按用户已定的 [D338](../DECISIONS.md) 修订原变更的项目问答部分。是 B，不是另起一轮独立查证，不重选 D336 的四项；[调查](../reviews/P601.md)中的 A 建议未采用。先读 AGENTS、本人线程、OWNERSHIP、D291/D336–338、[提案审查](../reviews/add-interaction-agent-proposal.md)、[V272](../reports/V272-dev-bob.md) 89–97、117–155，现有提案、各条相关正式规格与增量。对照以下固定候选，不读其他席位工作树：
```bash
export TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"
pwd && git branch --show-current && git status --short
git rev-parse HEAD HEAD:openspec/changes/add-interaction-agent
# 启动基线为本任务书所在的 dev 提交；变更目录 b049288667e3d73b0c8de66989c8abade8f3d147
c=a792a00fafc9ea94713e8191937a8a56734032bf
git rev-parse "$c^{tree}"  # bb9e252b1aa4303dedfc5da652b999524c2416e9
git diff --exit-code HEAD "$c" -- openspec/changes/add-interaction-agent
git show "$c:docs/team/reports/P599-dev2.md" | nl -ba | tail -30
git show "$c:docs/team/reports/P600-dev3.md" | nl -ba | tail -25
openspec list --json
openspec status --change add-interaction-agent --json
```

按现有 propose 指引定点修订，既有工件齐全，不另建或归档。用一个普通 PM 已收到新决定、项目记录仍旧、交互端不知道新决定的反例澄清 1.2。核现有收发、普通回复和诊断的实际界线；区分用户接受的上下文占用和未授权分享，不把原先对普通对话完全不可见的假设继续当作 B 的验收条件，也不能把原问题整体判成解决。对照 P601 的三种中断，交代有何种证据才可补答及无法确定时的行为。保留方案原有实收、资料范围、交接与启动边界，不默认能从任意历史恢复事实。只改受影响的现有文字和场景；把能删的额外处理和仍需实测处说清楚，不指定新服务、改 Pi、改写普通历史、复制私聊、另建题库或增加测试段。若须扩大资料、授权或产品边界，报具体差异，勿擅改。

写入上限：`openspec/changes/add-interaction-agent/` 下 proposal.md、design.md、tasks.md、specs/{notify-and-inbox,memory-and-deps}/spec.md 按需，及本人报告 `docs/team/reports/P602-dev.md`。不勾完成，不写正式规格、产品、测试、配置、共享记录或其他目录；不执行产品、Pi、模型、容器、联网或实验，不接触真实会话和凭据。对照原文只给受影响处，不重做旧审查。
```bash
openspec validate add-interaction-agent --strict --no-interactive
git diff --check
git diff --cached --check
git diff --cached --name-only
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
用改前 HEAD 固定基线，交付时另核 `git diff --check <基线> HEAD`；报告前后分别跑名单检查，后一次只随通知。留实际命令、退出码、差异行号、可核反例和未验范围。方案、报告分笔本地提交，含 P602 与 Agent: dev，不合并、不推送。交 PM 由原非作者复核，不自行实施。
