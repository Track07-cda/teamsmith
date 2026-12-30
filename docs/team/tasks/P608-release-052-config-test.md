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

14:52 UTC · **原人原分支续修，取代下面“仅改 Python”范围，不改产品。** 从 `1ed38a3b4de7116144a7aca1535664a6d810b798` / 树 `2e6f22b40ca6048a8c7927a6d407f300fe8ee4e1` 继续。本轮仅写本人工作树 `skills/teamsmith/tests/task-model-routing.sh` 内原 no-shape-number 对两入口的判定及 `docs/team/reports/P608-dev.md` 末尾更正。保留原文及已修正的 Python，不动清单、其它例、公共测试机制、版本和产品。先读主检出 [独立复核:337–343](../reports/V274-verify.md#L337) 和 OWNERSHIP。

反例是源码推断，并非发生过的写盘故障。两个新项目即使没生成文件也能报同名 FAIL；只凭名字和外层退出 1 会误判。**替换**原两个判据，不增例、不加组：保留原两条点名失败、读回正确值 2 的基准，只有在各自确实写出可读配置、有撤去版本号输入所致的实际错值证据时才认可该项命中。没有文件、读失败或无关失败不能代替这份证据。沿用原测试已产生的结果，避免另起命令重做建队；留简短可读的两条证据供原生外层日志保存，不输出整份配置。理解临时副本与完整树不同，先查 `task-model-routing.sh:32–44,1151–1168,1314–1321,1593–1600,1628–1644,1681–1686,1697–1699`、`config.sh.tmpl:31`、`common.sh:7069`、`cmd-project.sh:482,497–516,839,911`。不得用“命令非零”推论版本不对，也不能假定故意改坏后整条命令必成功。优先收紧原翻转分支的两项，不改正常产品测试的执行范围；需要超范围则停报。

静态核对限定如原任务，起点换为 1ed38a3b4，执行 `bash -n skills/teamsmith/tests/task-model-routing.sh`、`git diff --check 1ed38a3b4` 和 `git diff --stat 1ed38a3b4`，保留分支/暂存/名单纪律。修正测试和报告分两笔。更正原报告第 13 行对“不能用其它报错代替”的说法，说明新旧差别与未实测部分。仍不跑产品或行为检查，由原验证人在新独立检出复核并实测。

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
