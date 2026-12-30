# P608 · 0.5.2 新项目配置版本号测试

agent: dev　status: 静态修正完成，待 V274 实测　time: 2026-12-30 14:44 UTC

branch: `task/P608-release-052-config-test`　PR/MR: -

原自检找错了写入位置，不能据此认定产品漏写版本号。`6f6eec1835b2aede3bb4bf03ad60bbc18f01e702` 仅改 `skills/teamsmith/tests/lib/model-routing-flips.py:146–147`：查找和替换两行中的输出目标都从 `$cfg` 改为 `$tmp_sh`。在测试专用副本中只撤去首次创建时的 `CONFIG_VERSION` 参数，保留重定向、`then`、其余参数和原标记。未改产品、强制重建、迁移、P607 两表或其它测试。

## 依据与故障前后证据

- 旧结果来自 PM 发布记录 `docs/team/reviews/release-0.5.2.md:230–236`，非本席重跑。`9fe6c485a` 的 `p238-routing-flip.log:390–414,491` 记载旧目标命中 0，未改坏的 `heal` 退出 0、73 过，外层五项失败，主日志 61b 计一项。下列 Git 比对确认 P607 起点未改变相关源码。
- `scripts/lib/cmd-project.sh:586,831–834` 与 `cmd-bootstrap.sh:378–387`：新项目两入口均经 `team_cmd_init_run` 调 `team_write_first_config_pair`。`cmd-project.sh:450–487,513` 先渲染到 `$tmp_sh` 再发布；另一个同名参数属于已有配置的 `--force`，见 `:540–559,846–853`。`:481` 以续行符结尾，撤去下一行参数后重定向仍属于原渲染命令。
- `model-routing-flips.py:10,15–24` 仍要求专用副本标识、原文和替换后文字各唯一、前后哈希不同。`task-model-routing.sh:1314–1321,1622–1627,1639–1645,1697–1699` 仍分别检查两个新项目的 `TEAM_CONFIG_VERSION` 为 2，并要求故意漏写时出现 `FAIL heal-init-shape-number` 和 `FAIL heal-bootstrap-shape-number`，不能用其它报错代替。

## OpenSpec 与未验事项

`openspec/specs/init-skill/spec.md:535,564–567` 要求新项目带当前配置版本号，`templates/config.sh.tmpl:31` 使用 `{{CONFIG_VERSION}}`。本次 `change: -`，只恢复该要求的既有测试，不改变要求。按任务书只做静态核对；未运行改写、产品、行为测试或整套自检，不作独立验收结论。由 V274 在固定新提交的独立副本核对基准、实际唯一命中、语法、上述两条失败、恢复后结果和整套工具自检。

## 实际检查

以下均在本人工作树，路径省略项目根前缀。无输出项退出 0。

```bash
export TMPDIR=/var/tmp GIT_OPTIONAL_LOCKS=0
pwd && git branch --show-current && git status --short
# .worktrees/dev；task/P608-release-052-config-test；起始干净
git rev-parse HEAD 'HEAD^{tree}'
# 0e66a4502ad6134954bd3db511a5a12efd9f8622
# 324373a0c88f5c114228d5e35500e8d786d6f731
git diff --exit-code 9fe6c485a 0e66a4502 -- skills/teamsmith/scripts skills/teamsmith/templates skills/teamsmith/tests/{task-model-routing.sh,lib/model-routing-flips.py}
git grep -n -F '"CONFIG_VERSION=$TEAM_CONFIG_SHAPE_CURRENT"' -- skills/teamsmith/scripts/lib/cmd-project.sh
# :482:      "CONFIG_VERSION=$TEAM_CONFIG_SHAPE_CURRENT" > "$tmp_sh"; then
# :555:      "CONFIG_VERSION=$TEAM_CONFIG_SHAPE_CURRENT" > "$ftmp"; then
python3 -I -B -c 'import ast,pathlib; ast.parse(pathlib.Path("skills/teamsmith/tests/lib/model-routing-flips.py").read_text())'
git diff --check 0e66a4502
git diff --stat 0e66a4502
# 1 file changed, 2 insertions(+), 2 deletions(-)（测试提交前）
# 初次加入报告后 diff --check 指出报告第 3 行末尾空格，rc=2；已删除空格后复查。
git diff --cached --check
git diff --cached --name-only
# 分两笔，分别仅 skills/teamsmith/tests/lib/model-routing-flips.py 和 docs/team/reports/P608-dev.md
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
# 测试提交前 ledger-ban: root=…/.worktrees/dev scope=published files=3676 hits=0 names=ok user=resolved；rc=0
# 含本报告 ledger-ban: root=…/.worktrees/dev scope=published files=3677 hits=0 names=ok user=resolved；rc=0
```

## 2026-12-30 14:54 UTC · 更正第 13 行，续修两入口判定

撤回第 13 行的“不能用其它报错代替”。在 `1ed38a3b4`，即使配置文件未生成，比较版本号时也能得到同名失败。`V274-verify.md:337–343` 给出源码反例：若 `cmd-project.sh:497–516` 在发布前同步失败，`common.sh:1025–1027,1062–1066` 读取失败，`task-model-routing.sh:1318,1321` 仍会把空输出与 2 比较。原外层只查两条失败名称，分不清未写出与已写错。这不是实测发生过的写盘故障。

`c6f14062cc6da3e741ad1362d64e874bb2607688` 只替换 `task-model-routing.sh:1697–1709` 的两项判断。保留每条原名失败，并分别从本轮导出的 `heal-init`、`heal-boot` 项目读回 `.pi/team/config.sh`（导出见 `:34–39,1595`）。每个入口须找到唯一文件、成功读取且值恰为 `{{CONFIG_VERSION}}`：模板 `config.sh.tmpl:31` 写的是这个占位符，`common.sh:7077–7083` 只替换传入的键。缺文件、读取失败、空值、其它错值或只有命令报错均不算命中。通过时外层分别打印 `CONTROL heal-init-shape-number`、`CONTROL heal-bootstrap-shape-number` 和读回的版本值，不输出配置全文。

基准仍读 2，未重建项目，未改变 Python 定位、产品或其它用例。临时副本只复制四个目录（`:1628–1633,1681–1686`），配置发布后仍有核对和安装步骤（`cmd-project.sh:839–840,911`），故既不以命令失败证明版本错，也不要求命令成功。以上为静态判断；未运行改写、产品或行为测试，两行实际输出、无文件反例及整套自检仍待 V274 独立实测。

```bash
export TMPDIR=/var/tmp GIT_OPTIONAL_LOCKS=0
pwd && git branch --show-current && git status --short
# .worktrees/dev；task/P608-release-052-config-test；续修起始干净
git rev-parse HEAD 'HEAD^{tree}'
# 1ed38a3b4de7116144a7aca1535664a6d810b798
# 2e6f22b40ca6048a8c7927a6d407f300fe8ee4e1
bash -n skills/teamsmith/tests/task-model-routing.sh
git diff --check 1ed38a3b4
git diff --stat 1ed38a3b4
# 1 file changed, 12 insertions(+), 2 deletions(-)（测试提交前）
git diff --cached --check
git diff --cached --name-only
# 两笔分别仅 skills/teamsmith/tests/task-model-routing.sh、docs/team/reports/P608-dev.md
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
# 测试及报告提交前均为 ledger-ban: root=…/.worktrees/dev scope=published files=3677 hits=0 names=ok user=resolved；rc=0
# bash -n 和 diff --check 均无输出，rc=0
```
