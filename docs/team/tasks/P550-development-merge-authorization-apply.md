---
id: P550
title: 落实已授权开发任务的默认本地合并指引
agent: dev3
deps: P549,V230
category: code
phase: apply
change: authorize-development-merges
specs: init-skill,verification
deltas: -
branch: task/P550-development-merge-authorization-apply
---

**只实施与静态自查；不运行产品、安装、示例、任何测试、team review、其他模型或锁操作。** 先核 AGENTS、本人线程和 OWNERSHIP、D295–D297，以及已接受的 docs/team/reviews/authorize-development-merges-proposal.md 和 P548、V230 报告。按 openspec-apply-change 读取完整方案及相关正式规格和现有指引；仅运行本任务文末列明的静态命令。任务分支起点以实际 dev 为准，未合的角色调整不作为产品基线，不从其他分支复制。

按 authorize-development-merges 的 design §§1–4、tasks 1.1–2.3 分步实施文字部分，3.1–3.2 及所有实际运行交独立验收者，未验证的不勾完成。用户明确授权开发分支默认合并，不能让合格任务变成仍需逐次请示，推送与发布不随之授权。把完整判断放 daily 一处，其他入口只纠正与之冲突的操作或指明入口。保留当前一般规则的位置与必要提醒，不借此重构角色。不要把本项目配置、分支名或远端写成普遍默认。检查是否有遗漏的无条件操作建议，包括记录补交、旧命令、403 和失败协助。不得通过 PM 自行改产品或绕过复核解决冲突。

写入限 skills/teamsmith/SKILL.md、skills/teamsmith-init/SKILL.md、skills/teamsmith/templates/{pm-prompt.md.tmpl,AGENTS.section.md.tmpl,PROTOCOL.md.tmpl}、skills/teamsmith/references/{workflows,protocol,troubleshooting,migration}.md 相关位置；scripts/team 的旧 merge/pr 共用提示、scripts/lib/cmd-review.sh 的合并前后及验收清单提示（两者在 skills/teamsmith 下）只改文字与必要格式参数，不改流程、判定、返回值、记录字段和历史记录。仅写本变更 tasks.md 中确有依据的状态和本人报告。不要改本项目 AGENTS、配置、其他工件、测试或增加检查，不做无关清理。若遇硬冲突，给位置和影响交回。

接受命令替代通用检查：OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" 分别执行 status --change authorize-development-merges --json、instructions apply --change authorize-development-merges --json、validate authorize-development-merges --type change --strict --no-interactive；bash -n 分别核上述两脚本；git diff --check 及相对任务起点的差异核对。仅静态读取已有测试依赖。提交前核本人工作树；分步本地提交 P550 和 Agent: dev3。报告 docs/team/reports/P550-dev3.md 说明改动、旧版反例、命令及输出、未验范围，供独立验收。禁用户名、密钥、其他项目路径，禁操作其他工作树、看板、推送、合并或升级。

首轮返修：主检出 docs/team/reviews/V231.md 及 git show 9c38cabcecd9:docs/team/reports/V231-dev-bob.md。逐项收 R1–R5、W1–W2，修的是现有操作指引与示例、提示顺序，不改逻辑或测试，不扩文件。能删错例就删，避免每处都重复完整规则；保留既有可验证行为。检查清单勾选是否有据，未验继续不勾。原静态权限不扩大，未变内容不重复检查，仍不运行产品或测试。原分支分步提交，报告列修订与影响。

第二轮仅修 W1 中晚到记录提示，见主检出 reviews/V231.md 末段与 git show 230523102a21:docs/team/reports/V231-dev-bob.md 第二轮。只改 cmd-review.sh 已有提示与 references/{troubleshooting,protocol}.md 相应指示和本人报告；把限制放在命令之前，短句，不再作无条件保证。命令生成、判断、返回值、测试不在此任务，已接受六项不重做。限对改动脚本 bash -n、git diff --check 和静态核对，不跑其他命令验证。
