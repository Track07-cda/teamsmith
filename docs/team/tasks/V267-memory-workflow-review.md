---
id: V267
title: 独立复核普通任务定稿后的记忆插件方案
agent: dev
deps: P572,V251,P585,V260
category: verify
phase: verify
change: recommend-magic-context
specs: memory-and-deps,init-skill
deltas: -
branch: task/V267-memory-workflow-review
---

仅非作者方案复审。先读 AGENTS、本人线程、OWNERSHIP、D226/311/320/327/328、P593 与原案评审。本人是 P590 参与者，不能自证原方案；本次只审 dev-bob 定稿操作与 dev2 修订的组合，原产品两轮验收已有非作者结论。若本人曾参与这两笔交付或 P576 实施即停报。唯一可写是本人分支 docs/team/reports/V267-dev.md。

PM 准备的只读独立检出 /var/tmp/p593-combined.V3ngyc7x（61:492029871:700:1000），提交 01a6060bd2e9debd0342c0c65cd621a4e0c6df47，树 3e793e018a713fd1d6545167274a2cd4ad689e54。核身份、独立、干净和相对 71add6e28800512d5e20f922d290fa3baa73d1f9 的 23 份差异；只以 Git 对象核定稿 57ed81a31 和后案 587232655 原件均未改写，无其它改动。阅两份交付报告及完整后案，依前案 design §6 复核前案六份同步与已审要求一致，未掩盖其单独引用失败、清理违规或选测边界。不得进作者目录。

核组合版本中依赖与初始化条款逐场景差异，特别是新旧项目、两个流程、普通重入与单独获准重建、外置配置与临时覆盖、诊断值和实际能否接手、保留范围与后续实施是否自洽。结合实际源码及现行说明找具体反例，区分必须改和未实施；不扩功能或要求新增检查。结论应说明 A33 的引用错误是否真正消除、记忆提案能否重新接受，不得宣布产品已实施或测试通过。

在独立检出 git diff --check 71add6e28 HEAD；按 D226 只执行一轮 OPENSPEC_TELEMETRY=0 的本机 1.16：openspec validate recommend-magic-context --strict --no-interactive、openspec validate --all --no-interactive、bash skills/teamsmith/tests/spec-refs.sh --check。核实输出不再有该标题缺失、Archive would refuse 或依赖未定稿提示，不能只看退出码。长检查用 team_bg_run；保留实际命令、输出、退出码及前后版本与干净状态，首错停报，原件在本人 mktemp -d -p /var/tmp 私存定位交 PM 核收，不放公开资料。独立检出留 PM 释放。禁改候选、提案或配置，不定稿、不跑产品、容器、模型或测试套件、不读私有会话与凭据、不联网、不推送。报告含实际影响、出处和边界，git diff --check 与固定 ledger-ban 行在本人工作树提交前后核，独立本地提交含 V267 和 Agent: dev。
