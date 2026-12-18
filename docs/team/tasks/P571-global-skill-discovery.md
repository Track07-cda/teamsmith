---
id: P571
title: 核清全局 Skill 安装与重新加载后的实际来源
agent: dev
deps: -
category: analysis
phase: explore
change: -
specs: init-skill#team init installs the project skills
deltas: -
branch: task/P571-global-skill-discovery
---

0.5.2 只做方案，不实施。先读 AGENTS、同源 worker 指引、本人线程、OWNERSHIP、D310、对应阶段 Skill 及任务关联正式规格。本步仅静态分析，交方案作者参考，不写变更工件。

读 D309、0.5.1 的 README、package.json、install.sh、cmd-init.sh、命令入口、现有安装及 Pi 发现测试、V246 报告。另查本机已装 Pi 的公开 docs/skills.md、packages.md 和发现/同名处理源码。用户观察：旧全局和项目目录各只有两项 Teamsmith 链接，重新加载后能看到新增指引；npm 包实际已有四项。区别能解释与已经证明的来源，不能把 /reload 说成安装，不读取真实用户设置。列出如需取证的最小脱敏观察和未来隔离对照。
比较让 team install 复用既有安装逻辑的最短路径，涵盖项目之外运行、同一来源、handover、已有 Pi 包或目录冲突、重复执行、换版本新增或移除名称、npm 路径变化、如何撤回。查明项目 init/扩展/规则仍需哪些步骤，不自动改其他来源、不承诺逐项软链自动发现新品。给出首选、反例及需用户决定的真实取舍。

仅写本人任务分支 docs/team/reports/P571-dev.md。先写结论，附可以复核的路径与行号、未验证边界及影响；公开文字不含本机信息。除上述明确允许的检查外只做静态阅读、git diff --check、改动范围和隐私核对。不开其它模型、安装、产品命令、运行测试或容器，不读用户配置、凭据、会话、其他项目及其他工作树；不改产品、正式规格或运行环境。分步提交含 P571 和 Agent: dev，不推送合并。
