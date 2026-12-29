---
id: P597
title: 单独调查如何避免 PM 把旧决定当成现行决定
agent: dev
deps: P543
category: analysis
phase: explore
change: -
specs: memory-and-deps#The disk is the source of truth, memory is a convenience
deltas: -
branch: task/P597-current-decision-explore
---

D335 单列跟进，不阻塞 0.5.2。P596 已在 fa6853eb9 交付并复核，本任务独立进行。只作静态调查，不授权实施、改指引或重复实测。

先读 AGENTS、本人往来记录、OWNERSHIP、D331–332、D335、reviews/V253.md 和正式规格上述条款。只读本人分支的受控资料和已有 Git 对象。对照 301fe4080 与 d8a94055b 提供的说明，以及 577779167:docs/team/reports/V253-verify.md 中两次真实回答的可公开依据。区分已知旧决定、收到新问题、读取正式记录、采用当前决定、历史检索五件事；哪些已证、哪些是推断、哪些还无法证明。不要把两次沿用旧决定说成插件检索失败。

沿已存在的 Pi 与项目记录读取路径，分析只用指引的局限。给出最小可行处理和保留现状的影响，以一个真实反例说明何时仍可能答错、如何发现、如何告知用户。明确接口、成本、隐私和哪些选择须用户裁决；不预设增加自动加载、索引或新服务，不另造一份权威决定。不读取私存原件、真实会话、真实配置或凭据，不运行产品、模型、容器、验收，不访问网络或其他项目。

只写 docs/team/reports/P597-dev.md，结论、证据和取舍从简，固定提交及行号。不建提案或修改其他文件。检查 git diff --check、git diff --cached --check、git diff --cached --name-only；提交前与报告提交后各运行一次：
```bash
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
实际命令和结果随报告，提交后结果随通知。本地提交含 P597 和 Agent: dev，不合并、不推送。
