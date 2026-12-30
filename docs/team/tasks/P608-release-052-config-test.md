---
id: P608
title: 修正 0.5.2 新项目配置版本号的测试
agent: dev
category: code
phase: opsx-apply
change: -
specs: init-skill#Retired model keys migrate on the startup path with their values unchanged
branch: task/P608-release-052-config-test
---

依 D289、D330、D332，仅修正 0.5.2 独立工具自检最后一组已证实的测试错误。先读主检出 AGENTS、本人线程、OWNERSHIP、本任务、[发布记录:230](../reviews/release-0.5.2.md#L230)，本人树 [init-skill:535,564–567](../../../openspec/specs/init-skill/spec.md#L535)。从 P607 的 0e66a4502ad6134954bd3db511a5a12efd9f8622 开新分支，保留两表及报告，不带入 dev 后续内容。仅写本人工作树 `skills/teamsmith/tests/lib/model-routing-flips.py` 原 `no-shape-number` 一例和 `docs/team/reports/P608-dev.md`。

旧自检 9fe6c485a 原始 p238-routing-flip.log:390–414,491，改写目标命中 0，未改坏的 heal 仍为 73 过 0 失败，最终 flip 报五项失败；主日志:347,352–357 计一项。两个版本的相关文件相同。独立核原测试 143–147、唯一命中规则、tests/task-model-routing.sh:1314–1321,1639–1645,1697–1699、scripts/lib/cmd-project.sh:450–487,540–559,833,852，及 cmd-bootstrap.sh:387，查清新项目两入口共用路径与已有配置重建的区别。

仅使原测试在专用副本的**首次创建**路径准确撤去写版本号的输入，保留原写入目的、语法、其它参数、唯一命中要求与原两条点名断言；不碰强制重建或迁移。不得改产品、版本、两表、其它测试、匹配工具、验收标准、断言或跳过条件，不加兜底或新检查。若需超范围，停报。只静态审查自己源码及 Git；不运行改写、产品、测试、容器、模型或网络，不查验收目录、活动会话或真实配置，不改其它分支、不合入、不推送、不发布。

```bash
export TMPDIR=/var/tmp GIT_OPTIONAL_LOCKS=0
pwd && git branch --show-current && git status --short
git rev-parse HEAD 'HEAD^{tree}'  # 首次必须为 0e66a4502ad6134954bd3db511a5a12efd9f8622 / 324373a0c88f5c114228d5e35500e8d786d6f731
git diff --exit-code 9fe6c485a 0e66a4502 -- skills/teamsmith/scripts skills/teamsmith/templates skills/teamsmith/tests/{task-model-routing.sh,lib/model-routing-flips.py}
python3 -I -B -c 'import ast,pathlib; ast.parse(pathlib.Path("skills/teamsmith/tests/lib/model-routing-flips.py").read_text())'
git diff --check 0e66a4502
git diff --stat 0e66a4502
git diff --cached --check
git diff --cached --name-only
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```

先测试文件一笔，报告另笔。Conventional Commits + P608 + Agent: dev。每次提交前确认本席、分支、暂存路径和名单，报告提交后再核名单。报告先给结论、变动与原因的代码依据、执行命令/结果及未验事项。V274 原验证人在固定新版本的独立副本做实测，核基准、唯一命中、两入口均确实检出、恢复与整套工具自检。本席不代验。
