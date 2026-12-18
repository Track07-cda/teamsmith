---
id: V249
title: 独立审阅 team install 全局安装和升级方案
agent: dev3
deps: P571
category: verify
phase: verify
change: install-global-skills
specs: init-skill
deltas: -
branch: task/V249-install-global-skills-review
---

09:39 UTC 复审：核 p575-revised 独立检出 0957f86f 相对 7e6b1413 五份差异，限 R1–R3、W1/W2 与直接影响，保留首轮报告；按取舍未决作静态判断，不以提案代替实测，不重复已查单项。原限制不变。

仅独立审阅方案。读 AGENTS、同源指引、本人线程、OWNERSHIP、D309–310、P571 报告和当前 dev 中的 P571 审阅更正、P575 任务。PM 已备独立只读检出（git worktree list 中 p575-review 开头且固定于 7e6b14139648231c3602124eda4e1e1847453978），核身份及干净度。相对 a06391ff 应只有本变更及报告。对照 references/openspec.md 提案审阅清单、正式 init-skill、help-surface、README、脚本和已有证据。用 git show afd26e76:openspec/changes/recommend-magic-context/specs/init-skill/spec.md 对照是否改同一条款；不进入他人工作树。

从普通用户路径核 Pi 包先安装再刷新与 npm CLI、项目目录同名优先级的影响。重点反证任意目录会否加载项目或错包，最小改动能否实现四项链接且不覆盖异源、误动 handover、改变旧 init 或旧脚本。检查部分写入、重复、相对/失效链接、临时来源、并发和撤回；对照升级后新名称会否自动出现、升级提示与既有约定。只针对真实误操作，不增设假想攻击条件。明确更省事的等效选择，区分需要修订、可接受局限与用户取舍，指出实测如何否证。

仅静态阅读、git diff --check、隐私及范围核对。只写 docs/team/reports/V249-dev3.md。禁止重复单项校验、执行测试、安装、使用真实设置或会话、改变候选、产品、配置或规格。报告不含私人路径，提交 V249 和 Agent: dev3，不推送合并。
