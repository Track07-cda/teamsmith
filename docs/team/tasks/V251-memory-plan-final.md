---
id: V251
title: 核对 Magic Context 定稿及项目规格
agent: dev-bob
deps: V248
category: verify
phase: verify
change: recommend-magic-context
specs: memory-and-deps,init-skill
deltas: -
branch: task/V251-memory-plan-final
---

只审定稿，不实施。读 AGENTS、本人线程、OWNERSHIP、D226、D311、P572、V248 原报告及复审。PM 备独立检出 git worktree list 的 p572-final 目录 @ 527f894377803ba9a1577e879ea1bb07fa64efef，先核身份和干净。相对已审 b5a1a3c8 只应改 proposal、design、tasks、报告，两个变更规格逐字不动；对照用户 3A/4A/5A 与 §4 核原结论仍适用，旧项目、另行授权重置和后续首次选择不混淆，核原验收办法未弱化。发现冲突即停报，不改稿。

仅上述通过后，在该独立检出由 team_bg_run 一次执行 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all --no-interactive，按 D226，不加 strict，不重复单项检查。安全保存完整输出和退出码到独立 mktemp -d -p /var/tmp 目录，任务末尾给 PM 原件位置（仅通知，不写公开报告）。结束当轮，完成通知后收取，失败即停不重试。核变更、总数和既有警告归属。不运行产品、测试、安装、真实会话、共享锁，不修改任何候选或已用配置。只写本人分支 docs/team/reports/V251-dev-bob.md，附审查依据、实际命令和结果，静态隐私与范围核对、git diff --check。提交 V251 和 Agent: dev-bob，不推送合并。
