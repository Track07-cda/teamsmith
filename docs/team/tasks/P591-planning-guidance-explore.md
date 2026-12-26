---
id: P591
title: 调查通用规划指引和按需保存方案的最小调整
agent: dev
deps: V265
category: analysis
phase: explore
change: -
specs: init-skill#Initialization guidance lives in a dedicated teamsmith-init skill
deltas: -
branch: task/P591-planning-guidance-explore
---

先读 AGENTS、本人线程、OWNERSHIP、D326、V265 复审和现行 init-skill 等关联规格。依照 opsx-explore 仅静态调查，不建变更、不实施。问题：PM 曾在会话交付完整规划，却只提交了索引和决定。怎样让其他项目的下一任 PM 不读原会话也能接手，同时不增加小项目建队负担？

查实际 PM 日常指引、开场提示、初始化入口、路线图模板、维护与交接说明、测试约束、现有/在途 OpenSpec 关系；只查受控文件，不进入他人工作树。比较最小调整与确需独立页面的情形。说明项目方向、版本方案、索引、决定、任务和正式规格各自职责，怎样保留完整方案、图、场景、被否选项及理由、变更缘由与原决定依据；用户已定、PM 建议、待定及交付事实不得混淆。区分可公开规划与私有对话，考虑无 OpenSpec、无记忆插件、旧项目已有文件、版本未定、版本延期和事后恢复。不把本仓选项或某个固定版本强加给外部项目。用小项目首单和跨会话接手反例说明可验证性，不新增 CLI、服务、强制文件、检查流程、维护两套规格或另建档案系统。列最少触点、理由、避免重复和可删除的文字，以及需独立审阅的具体取舍。只出调查报告，不把建议写成已批准实现。

仅本任务分支写 docs/team/reports/P591-dev.md。只读 Git 与受控资料，不读用户会话、凭据、实际配置或其他项目，不改在用环境，不联网，不运行产品、模型测试或验收套件。检查：git diff --check、git diff --cached --check、暂存范围和提交前后各一次 bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"。报告按结论、证据和影响写，附实际命令和退出结果；本地提交含 P591 与 Agent: dev，不推送、不合并。
