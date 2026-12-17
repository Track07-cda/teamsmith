---
id: A29
title: 定稿普通安装与维护测试分离说明
agent: dev-bob
deps: P551,P553,P555,V235
category: docs
phase: archive
change: separate-maintenance-tests
specs: init-skill,verification
deltas: -
branch: task/A29-archive-separate-maintenance-tests
---

只做 D302 已批准的文档定稿。先读 AGENTS、本人线程、OWNERSHIP、D226/D241/D294/D300/D302、reviews/separate-maintenance-tests-proposal.md、P552/P554 对应审阅、本变更工件和两份正式规格。以 reviews/V235.md 及 reports/V235-verify.md 开头 b175ac20 合入版证据表为准，核 dev 的 2ee57ce6 已接受、本人非实施者。按 openspec-archive-change 及本仓 A28 方式办理。先核 team change status separate-maintenance-tests 前序 11 项均 done，仅清单未勾和 A29 自身未完；核本人项目与变更路径。仅据证勾 1.1–3.4 八项并加简短证据指针，保留分批实测范围和 strict 未通过事实，先单独提交。证据不足即停。

核 ffd12290 以来本变更条文和正式规格未改。/var/tmp 新建本人专用目录，先在私有副本试 openspec archive -y separate-maintenance-tests。逐条核 init-skill 一增一改、verification 三增五改均与获审原文相符，未涉及内容与顺序保留，除清单外只移动原工件。无歧义才在本人分支执行同命令并比对两次结果；格式差异说明，正文冲突、丢失现有要求、其他文件变化均立即停报 BLOCKED，不改产品或其它变更。只清理本人本轮创建的演练目录。

按 D226 用 OpenSpec 1.16.0、本机 Node、禁遥测。仅 openspec validate --all、bash skills/teamsmith/tests/spec-refs.sh --check、既有账本隐私检查、Git 范围与字节比对，沿用 A28 的实际入口。不跑全仓 strict 或任何产品和共享测试，不运行 team review、安装、容器、模型或发布。报告 docs/team/reports/A29-dev-bob.md 附判断、命令、原始结果及范围。小步本地提交 A29 与 Agent: dev-bob，不推送、不合并，不写中央记录或私人路径。
