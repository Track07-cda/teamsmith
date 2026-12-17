---
id: A27
title: 定稿开发分支合并授权说明
agent: dev-bob
deps: P550,V231
category: docs
phase: archive
change: authorize-development-merges
specs: init-skill,verification
deltas: -
branch: task/A27-archive-development-merge-authorization
---

仅非实施者收尾。读 AGENTS、本人线程、OWNERSHIP、D241/D299、提案审阅、P550 与 V231 的报告和原始记录指针，按 openspec-archive-change 与本项目规程做。核清本人未实施、PM 已接受 1ed65a60 原验证人合入版记录、前序完结。用 team change status authorize-development-merges 检查，不把自己和清单未完成当作前序阻塞。确认 2ec5a789 至今两项正式规格及提案条文未漂移。只依据已接受证据补勾 2.3、3.1、3.2，留简短指针，保留限定范围，单独提交。

在本人 /var/tmp 私有副本先试 openspec archive -y authorize-development-merges，检查仅新增已审的两条，核其它内容、次序及原始工件，说明格式差异。无歧义才在本人任务分支执行相同命令，核对试做结果及实际字节。保留前序 A26 规格，不改其它变更或规则。遇额外写入或不一致立即停并报 BLOCKED，不跳过。目录归属以 OWNERSHIP 为限，不写中央记录，禁改产品及旧项目。

按 D226 用固定 1.16.0 与本机 Node，检查仅 openspec validate --all、bash skills/teamsmith/tests/spec-refs.sh --check、既有账本隐私检查、Git 差异和字节比对；不跑全仓 strict、产品测试、team review、容器、共享锁、安装或发布。本人 docs/team/reports/A27-dev-bob.md 给出结论、真实命令、范围、证据和异常。分步本地提交 A27 与 Agent: dev-bob，禁用户名/其他项目/凭据。不推送、不合并、不清理他人目录。
