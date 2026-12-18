---
id: V252
title: 独立复核整包 Skill 目录和升级发现方案
agent: dev3
deps: V249
category: verify
phase: verify
change: install-global-skills
specs: init-skill
deltas: -
branch: task/V252-whole-skill-directory-review
---

仅方案复审。读 AGENTS、本人线程、OWNERSHIP、D311、P575、V249。独立只读检出 git worktree list 中 p575-whole @ 9010b57bb3eefba23f60fd828c6ad75b50891c66，核干净及身份。对照已审 0957f86f，按 references/openspec.md §4 逐项评估，1B、2B 已定，不沿用逐名方案结论。核 Pi 1.10.0 实际自动发现和同一会话 reload、旧直接路径及同名来源先后、旧过滤影响、手工 handover 与升级出现未知新名。查全包目录层次与 Pi 实际搜索、错包、唯一目标写入、失败后撤回、旧脚本和 version 自检；现有多项安装检查是否正确收窄到单一链接。看可执行验收能否否证，不做行为实测。比对 git show 527f8943 中 init-skill 变更和共用文档影响。

有阻碍先报，不跑检查。仅上述通过后在该独立检出由 team_bg_run 一次执行 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all --no-interactive，按 D226；不重验单项。安全保留完整输出和退出码在 mktemp -d -p /var/tmp 中，通知 PM 路径，不写进公开报告。结束当轮、完成通知后收取；失败即停，不重试。核变更、总数和警告归属。不运行产品、测试、安装、真实会话、共享锁，不接触用户设置或他人工作树。只交 docs/team/reports/V252-dev3.md，命令与结论、静态隐私检查、git diff --check。提交 V252 和 Agent: dev3，不推送合并。
