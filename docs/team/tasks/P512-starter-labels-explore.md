---
id: P512
title: 核实安装包怎样为新旧项目提供常用任务标签
agent: dev2
category: analysis
phase: opsx-explore
change: starter-task-labels
specs: board-and-status,panel,init-skill
deltas: -
branch: task/P512-starter-labels-explore
---

# P512 · 预置标签随工具安装，不替已有项目改数据

用户已同意 D272 的八个标签。交付面是其他项目实际安装的 Teamsmith，不是给本仓库的看板手填八条。只探索接入方式，不设计另一套标签系统，不改产品或任何项目标签。交一份短报告 `docs/team/reports/P512-dev2.md`，先答“新装和升级分别怎样拿到它”，再给源码路径和现有验收位置。

- 从 npm 包的 `files`、`bin/team.mjs`、安装脚本、项目技能的链接/复制走到实际执行的标签命令。核清让安装包和技能副本都能取得同一份预置定义的最小位置；不能引用开发仓的看板、文档或测试。区分安装工具、首次初始化该项目和更新已在运行的 Pulse。只查本仓，不能触及其他项目或全局安装。
- 对照 `cmd-project.sh`、`cmd-bootstrap.sh` 和当前初始化读写路径：首次成功的 `team init` 与 `team bootstrap` 如何共用初始化；现有/空/已删过标签的项目不能误作新项目，升级、重复初始化、预览或只打开页面不得替用户添加。指出需要改正的“新项目默认无标签”规格/测试，同时保留“缺文件的老项目读起来为空，读取不产生写入”。
- 指出现有 `task-labels.mjs` 和项目设置「任务标签」页怎样复用一次“只补缺少名称”的操作；重名时保留用户的颜色、精确权重和任务关系，已有自定义名称保持原样，不自动给任何任务贴标签。读失败不是空列表。使用已有锁与整份修改方式，不新增配置表、升级后台任务或第二份定义。
- 指出如何用**真正打包后安装的本地包**在一次性新项目与代表升级的旧项目定点验证，复用现有测试，不另设长套件：应能看出包里没带定义、新建时没用上、升级擅自写入、主动补齐覆盖了定制等问题。只列路径与最少操作，本单不执行安装、行为测试或门禁。后续实际安装验证也只准在私有目录，不能发 npm、操作其他项目或用当前项目代替。

仅本席位工作树提交上述一份报告；检查 `git diff --check`、`git diff --cached --check`、`TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"`。不改 OpenSpec、代码、打包配置、任务看板或 Pulse，不推送、不合并、不派其它任务。
