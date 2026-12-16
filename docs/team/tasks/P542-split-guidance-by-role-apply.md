---
id: P542
title: 分开 PM、执行、已有项目配置与首次初始化四类指引
agent: dev3
deps: P540,V225
category: code
phase: opsx-apply
change: split-guidance-by-role
specs: dispatch,init-skill,writing-discipline
deltas: -
branch: task/P542-split-guidance-by-role-apply
---

# P542 · 分开 PM、执行、已有项目配置与首次初始化四类指引

用户授权按总计划开工（D293）。先核本任务分支、AGENTS、自己的线程、OWNERSHIP 和所涉规格。按 openspec-apply-change 读取 openspec/changes/split-guidance-by-role/ 的 proposal、design、specs、tasks 及 docs/team/reviews/split-guidance-by-role-proposal.md（ACCEPTED）；先执行 openspec status --change split-guidance-by-role --json 和 openspec instructions apply --change split-guidance-by-role --json。仅勾已完成的部分，不把待验证事项勾成通过。

以 P540 方案 22c4218e、V225 复审 558ef02d 为准，选用同一列表下四个可发现入口。只执行 tasks.md 1.1–2.3 的产品和现有测试修订；3.1、实际会话与行为验收留给独立验证。按分发、启动指引、现有测试与使用说明拆提交。不要借本次引入交互席位、改变依赖要求或默认模型。不要改本仓根 AGENTS、现用项目设置、用户安装、运行中的会话或第三方 Skill。只改供应给新项目及明确采用的来源；不可把项目自写指令搬来搬去。

只写四类 Skill 正文（skills/{teamsmith,teamsmith-worker,teamsmith-config,teamsmith-init}/SKILL.md），install.sh、README.md、skills/teamsmith/ 下同方案指向的 templates 与 references（不动 protocol.md §9b 及 config.md 的锁段）、scripts/lib/{cmd-init,cmd-agents,common}.sh 中声明及启动提示、tests/install-shape.sh 和 tests/smoke.sh 的 §0b/18b/13c/19/12i 中现需调整的既有断言、本变更 tasks.md 和本人报告。不要另建测试、重复配置参考或重排共享文件。若需其他路径先交回证据。交代新旧项目各自如何采用、原 6 个指纹输入、尚未实测部分和独立三例入口。

本次仅静态核对、人工逐条走读和现有测试必要修订；不触发用户环境安装或真实模型调用。独立验证者按 1–3 复用原入口与原件。

本任务的接受命令替代默认全套：所有改动 shell 用 bash -n，git diff --check 47390459 HEAD，OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate split-guidance-by-role --type change --strict --no-interactive。报告列实跑命令、原始结果与未验范围。不占、不试取、不删除共享锁；不跑全量或其他任务检查。只在本人工作树本任务分支小步提交，附 P542 和 Agent: dev3；报告 docs/team/reports/P542-dev3.md。公开账本不用真实用户名、其他项目名、绝对家目录或凭据。不改看板、项目运行状态、其他项目，不推送合并。
