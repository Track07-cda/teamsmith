---
id: A28
title: 定稿四类团队指引及职责说明
agent: dev-bob
deps: P546,V229
category: docs
phase: archive
change: split-guidance-by-role
specs: dispatch,init-skill,writing-discipline
deltas: -
branch: task/A28-archive-role-guidance
---

只做 D301 的说明定稿。先读 AGENTS、本人线程、OWNERSHIP、D241/D294/D301、P540 与 P547 的批准记录和本变更、P546 报告、V229 审阅和报告末节。核本人非实施者，合入 841a3729 原验证者 3131b59b 已获 PM 接受，team change status split-guidance-by-role 无前序未完成（P542 已撤回，不读旧稿）。按 openspec-archive-change 和本项目流程办理。仅在证据足够时勾 1.1–2.3 和 3.1 并加简短原件指针，保留实测边界及原错误，先单独提交。

核 98988eee 以来已审变更条文未改、现行目标仅 init-skill 有 A27 新增的不同要求。在 /var/tmp 新私有副本先试 openspec archive -y split-guidance-by-role，核三份正式规格仅按已审十条改动，保留 A27 与其它条文原文及顺序，清单之外的原工件原样移动。无歧义才在本人分支执行相同命令，核与演练结果的字节和范围；格式差异说明，正文或额外改动不符立即停报 BLOCKED。不动 separate-maintenance-tests 和产品，不触碰他人目录。

按 D226 固定 OpenSpec 1.16.0 与本机 Node。只做 openspec validate --all、bash skills/teamsmith/tests/spec-refs.sh --check、既有账本隐私检查、Git 差异与字节比对。不跑全仓 strict、产品/共享测试、team review、容器、安装、模型或发布。只写 OWNERSHIP 明示范围，报告 docs/team/reports/A28-dev-bob.md 给出判定、命令、原始证据及差异。小步本地提交 A28 与 Agent: dev-bob；不推送合并，不写中央记录或私人路径。
