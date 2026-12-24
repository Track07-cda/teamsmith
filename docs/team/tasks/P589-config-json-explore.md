---
id: P589
title: 调查项目配置迁移 JSON 的成本和旧项目兼容性
agent: dev
deps: -
category: analysis
phase: explore
change: -
specs: init-skill#An established project has a settings entry separate from first setup
deltas: -
branch: task/P589-config-json-explore
---

先读 AGENTS、本人线程、OWNERSHIP、D322、现有配置相关规格及 optional-openspec 提案。仅静态探索，不定设计、不实施。使用本任务基线和 git show 形式的 P585 be136e174 比较，不进入其他工作树。按现行发布版、dev 和未合入流程选择的差异区分证据。

从实际读写入口追踪配置来源、执行/解析方式与依赖，含首次创建、升级、并存和多工作树、启动/恢复、命令行、扩展、面板、设置写入、审计与验收命令。分组量化配置键和受影响文件/入口，区分活跃调用、示例、生成文件与测试；可复现的静态统计写清口径。用仓库受控模板、历史版本和用例说明哪些值可无损转换，哪些值依赖运行时、哪些事实未知。区分读取配置与按授权执行命令，别假设实际用户分布。特别核实 shell 调用 Node 的可用性、启动依赖、回滚和兼容成本。
比较 JSON 全面迁移、分阶段兼容及仅将工作流程独立存成普通数据的代价，给出最小次序、工作量依据、版本建议、用户需决定的具体差异和反例。避免给 Bash 增加模拟解析器。结论必须可定位，不写新规范或设计稿，另交独立复核。

只在本人任务分支写 docs/team/reports/P589-dev.md；不创建或编辑变更，不读或执行在用配置、凭据、用户目录、真实会话或其他项目，不运行项目/门禁/模型、不修改产品/环境、不联网。仅静读受控内容和 Git 历史、git diff --check、--cached --check、范围与隐私检查；报告提交前后各核 bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"。本地提交含 P589 和 Agent: dev；禁止推送、合并。无实际迁移授权。
