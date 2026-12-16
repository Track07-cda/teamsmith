---
id: P544
title: 设计普通安装与 Teamsmith 维护测试分离
agent: dev
deps: P543
category: analysis
phase: opsx-propose
change: separate-maintenance-tests
specs: init-skill,verification
deltas: init-skill,verification
branch: task/P544-separate-maintenance-tests-proposal
---

D292、D293；接 P543 只写方案。读本席线程、AGENTS、OWNERSHIP、调查及审阅、相关两份规格和 P541/P542 方案。按 openspec-propose 先核 openspec list --json 的根，沿现有工具创建 separate-maintenance-tests，仅写 openspec/changes/separate-maintenance-tests/ 工件及 docs/team/reports/P544-dev.md。不要用本单重写已有方案。只改真正涉及的规格；若还需触碰其他规格先列具体冲突。

普通包不承担维护测试，源码维护方式照旧，不增第二个包或下载器。以 P543 的实际引用和现有用户路径为据，提出最少改动，交代三种安装路径、现有项目直接引用测试文件的升级风险、清理命令去向、普通验收和诊断、维护者入口及帮助。注意 P541 移动了预算逻辑，P542 调整安装清单；两项都未合入，定稿时列明需复核的接口，别照搬旧行号。避免重复打包和重复验证；复用已有实装、破坏样本与维护入口，写明哪些结果可复用，失败如何停止。方案必须保留项目自身测试及独立验收，不动现行锁、角色、模型、OpenSpec 或记忆设置，不确定版本。说明是否留最少的运行文件及取舍，不能靠目录大小推断安装提速。不要生成新规范体系或复制整份旧规格。

仅单项文档检查：OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate separate-maintenance-tests --type change --strict --no-interactive、bash skills/teamsmith/tests/spec-refs.sh --check、git diff --check 及账本隐私核对。旧长段影响按 D226 留证。不安装、不跑产品测试、无共享锁操作、不动其他项目和主检出；分步本地提交，带 P544 和 Agent: dev，不推送。交回独立审阅，不实施。
