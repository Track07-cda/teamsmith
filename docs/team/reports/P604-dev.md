# P604 · Teamsmith 0.5.2 本地版本准备

agent: dev   status: DELIVERED（仅作者静态检查）   time: 2026-12-30 UTC

branch: `task/P604-prepare-052-candidate`   PR/MR: —

八份文件已统一为 0.5.2。独立验收对象是准备提交 `acfee96429c2d27112f99f890e3861473bc8526a`，树 `1c1fb95683258517b4ae821e142d7beb6d4f59b3`。本报告单独提交。未改版本分支，未合并、打标签、推送或发布，README 安装引用不代表标签已经可用。

## Deliverables

| 路径 | 逐项核对暂存差异 `git diff --cached -U1`（rc=0） |
|---|---|
| `package.json:3` | 仅 version |
| `README.md:101–102,107–108` | 仅两条安装命令和 SSH、HTTPS 示例的四处 `@v0.5.2` |
| `skills/{teamsmith,teamsmith-init,teamsmith-worker,teamsmith-config}/SKILL.md:6` | 各仅 `version: "0.5.2"`，未改 handover |
| `skills/teamsmith/scripts/lib/common.sh:6` | 仅 `TEAM_VERSION="0.5.2"` |
| `skills/teamsmith/CHANGELOG.md:8–15` | 只插入 `## v0.5.2` 首节，保留旧节及历史兼容说明 |

新首节对照 D311、D323、D324、D335 与本版实际文件：`cmd-init.sh:478,554` 的全局目录链接及 README:58–63 的同路径升级和同名来源选择；`cmd-project.sh:458,635–638` 与 README:65–73、157–162 的首次设置、普通任务、独立验收和合入后复核。`common.sh:1752–1756`、`templates/config.sh.tmpl:117–119` 区分新项目推荐与旧项目原检查，普通升级不等于授权重建。

## OpenSpec assessment

`change: -`，本单不改变行为。按 `openspec/specs/init-skill/spec.md:176–187`，四个技能、TEAM_VERSION 与唯一变更史首节六处一致；`git ls-files 'skills/*/CHANGELOG.md'` 仅列 `skills/teamsmith/CHANGELOG.md`。未改指纹计算逻辑，未实测运行中会话。

Magic Context 的新项目默认值在本版起点仍见 `openspec/changes/recommend-magic-context/specs/memory-and-deps/spec.md`，正式 `openspec/specs/memory-and-deps/spec.md:746` 尚写默认要求安装。说明按已合入的模板、旧设置兼容逻辑和 D335 写，未改规格；请 PM 在发布检查中核对两者。按本版里程碑，使用最新决定的两次回答仍失败、历史检索未验，不列为本版能力。

## Verification evidence

命令均在本人工作树执行。以下各命令 rc=0，路径省略工作树前缀，长输出列关键行；`HEAD` 指相应步骤当时的提交。

```text
$ export TMPDIR=/var/tmp GIT_OPTIONAL_LOCKS=0
$ base=c7caef7a9e1fe8c6cfde8c1d28ddbb000762231d
$ pwd && git branch --show-current && git status --short
…/.worktrees/dev
task/P604-prepare-052-candidate
（无改动）
$ git rev-parse HEAD release/0.5.2 'HEAD^{tree}'
c7caef7a9e1fe8c6cfde8c1d28ddbb000762231d
c7caef7a9e1fe8c6cfde8c1d28ddbb000762231d
7674f37e0ef546093933573b59c3513a613c28e5
$ git diff --stat v0.5.1 "$base" -- README.md package.json skills
 63 files changed, 10319 insertions(+), 1444 deletions(-)
$ bash -n skills/teamsmith/scripts/lib/common.sh
（无输出）
$ rg -n '0\.5\.2' package.json README.md skills/{teamsmith,teamsmith-init,teamsmith-worker,teamsmith-config}/SKILL.md skills/teamsmith/scripts/lib/common.sh skills/teamsmith/CHANGELOG.md
skills/teamsmith/CHANGELOG.md:8:## v0.5.2
skills/teamsmith-init/SKILL.md:6:  version: "0.5.2"
skills/teamsmith/SKILL.md:6:  version: "0.5.2"
skills/teamsmith/scripts/lib/common.sh:6:TEAM_VERSION="0.5.2"
README.md:101:pi install git:git@github.com:Track07-cda/teamsmith@v0.5.2      # user level: every project
README.md:102:pi install -l git:git@github.com:Track07-cda/teamsmith@v0.5.2   # project level: recorded in .pi/settings.json
README.md:107:- The `git@github.com:` form (or `ssh://git@github.com/Track07-cda/teamsmith@v0.5.2`) uses your SSH key and works
README.md:108:  whether or not you have a token; the shorthand `git:github.com/Track07-cda/teamsmith@v0.5.2` takes the HTTPS
package.json:3:  "version": "0.5.2",
skills/teamsmith-config/SKILL.md:6:  version: "0.5.2"
skills/teamsmith-worker/SKILL.md:6:  version: "0.5.2"
$ git diff --cached --check
（无输出）
$ git diff --cached --name-only
README.md
package.json
skills/teamsmith-config/SKILL.md
skills/teamsmith-init/SKILL.md
skills/teamsmith-worker/SKILL.md
skills/teamsmith/CHANGELOG.md
skills/teamsmith/SKILL.md
skills/teamsmith/scripts/lib/common.sh
$ git rev-parse HEAD 'HEAD^{tree}'
acfee96429c2d27112f99f890e3861473bc8526a
1c1fb95683258517b4ae821e142d7beb6d4f59b3
$ git diff --check "$base" HEAD
（无输出）
$ git diff --stat "$base" HEAD
 8 files changed, 18 insertions(+), 10 deletions(-)
```

报告单独暂存时，`git diff --cached --check` 首次报第 3 行尾随空格（rc=2），已删除并复查。报告提交前名单检查，提交后同命令结果随交付通知：

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=…/.worktrees/dev scope=published files=3674 hits=0 names=ok user=resolved
rc=0
```

## Final assessment / Suggested next steps

版本准备的限定静态检查通过。无偏离，非缺陷修复，不适用故意改坏的对照。按 P604 未运行产品、套件、模型、容器、构建打包或安装，未联网。由 PM 另派非作者对上述固定提交独立验收，发布检查另行安排。

## 2026-12-30 09:13 UTC 退修 · 6e 配置读回

**原检查在另一个仓库读配置。** 测试修订 `16be008596da4d7679bf3e60fdcddf0c6632661f`，树 `c23ffb03871793caf6be16c2c209dbff6195e0d5`，仅改 `skills/teamsmith/tests/smoke.sh:5875–5904`，增加 28 行、删除 6 行。原八份版本文件与产品的跨仓库拒绝不变。以下是静态结论，不是补验通过。

### 原失败与修订依据

- 据 PM 发布记录 09:13 UTC 所引 V274 `container.log:1536–1552`，`579ade5f5` 的 6e 为 11 通过、1 失败、0 跳过。配置原文和无占位符检查通过，随后拒绝从 `repo` 读取 `renderer-repo` 的配置，实际为空而非 `pnpm test && pnpm lint`。下一条特殊字符检查通过。本人未读取私存原件或运行现场。
- 独立读首版源码：`smoke.sh:4335,5875–5882` 外层在 `$REPO`，首次初始化的 `cd` 只在子进程生效；首次读回只设 `TEAM_ROOT`，第二次则在同一命令替换中先 `cd`。`common.sh:963–988` 据入口找文件，`:1481,1544–1562` 据工作目录推导 Git 主根，`:1595–1606,1416–1446` 比对 Git 公共目录，首条由此触发拒绝。不是写入时丢了 `&&`。
- `smoke.sh:16,1154–1170` 未启用遇错即退，`assert_eq` 只比较字符串。原首次初始化忽略失败，第二次重建与读取用分号相隔，两处加载后都无条件 `printf`，最后一次成功可能掩盖前面的失败。修订让建库和首次初始化失败即报错退出；重建成功才读回。两次都在子进程进入 `$BRENDER`，以同一 `$PWD` 设置 `TEAM_ROOT`、`TEAM_CWD`，新 Bash 用 `-e` 依次加载库、执行 `team_load_config`、输出值。外层先判断赋值命令状态，只有成功才比较，否则该条记 `bad`。初始化标准输出分别留在本轮 `brender-init.log`、`brender-force.log`，错误不隐藏。
- 两条文件检查原样保留，两次真实加载各计一次，未新增样本。请原验证人独立补验 6e 全部 12 条，尤其核对前次失败的 `pnpm test && pnpm lint`，以及前次通过的 ``a && echo PWNED `id` $HOME`` 仍按字面读回，且后续检查仍在原仓库。未执行测试、产品、构建或任何故意改坏的对照。

### 同脚本静态排查（行号均为 579ade5f5）

按 `rg -n 'team_load_config|TEAM_ROOT=|TEAM_CWD=' skills/teamsmith/tests/smoke.sh` 并查看前后调用，未见另一处直接指向不同仓库而未进入该仓库的相同错误。4056–4058 进入指定目录并检查状态；18690–18712、26159–26171 的两个脚本由调用者先进入对应仓库，但加载失败后仍可能继续统计。以下直接指定 `$REPO` 的调用也未单独判断加载状态，列为潜在误判而非已复现的失败，未改：

- 5483–5484、5506、5508、5909：模型上限、看板字段或占位符结果可能来自未完整加载的配置。
- 8372：预期本就是空串，其他原因导致的空输出也可能通过。9119：准备巡检记录时未核加载成功，无法仅由后续结果确认准备生效。
- 10008、10016、10020、10115、10119、10138–10139：发送限制、目标判断及会议操作的结果可能只反映后一步命令，不能证明配置加载成功。

### 本轮检查

以下命令均 rc=0。两笔提交各自核对目录、分支、暂存清单和名单；报告提交后同一名单检查的结果随交付通知。

```text
$ pwd && git branch --show-current && git status --short && git rev-parse HEAD
…/.worktrees/dev
task/P604-prepare-052-candidate
579ade5f5c36f0bac6415089fd746efa852a305d
$ bash -n skills/teamsmith/tests/smoke.sh
（无输出）
$ git diff --check 579ade5f5
（无输出）
$ git diff --cached --check
（无输出）
$ git diff --cached --name-only
skills/teamsmith/tests/smoke.sh
$ git rev-parse HEAD 'HEAD^{tree}'
16be008596da4d7679bf3e60fdcddf0c6632661f
c23ffb03871793caf6be16c2c209dbff6195e0d5
$ git diff --cached --name-only
docs/team/reports/P604-dev.md
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=…/.worktrees/dev scope=published files=3674 hits=0 names=ok user=resolved
```

## 2026-12-30 09:59 UTC 退修 · 第 101 组查看单条任务

**重复查询来自读取配置时的三次归属核对，不是查错了任务。** 产品修订 `8b23531db1ad242306c6709d44087c7f32f6e350`，树 `2d319039addf27fa25816f813830e672ca128d9b`。相对 `5e6a19753` 仅改 `skills/teamsmith/scripts/lib/common.sh` 的共用读取逻辑，新增 25 行、删除 7 行；未改版本号、6e、计数标准或其他测试。仅静态检查通过，修后实际次数和来源对照待独立验收。

### 原失败与影响

- PM 发布记录 09:59 UTC 引用 `579ade5f5` 的 `container.log:6146–6186`：第 37 段 21 通过、2 失败。根与 `docs/team` 各查一行均调用 Git 16 次，要求各不超过 1 次；根读到预期行，开关缓存输出一致，digest 为 37 / 277。这里计调用次数，不计耗时。本人未读私存原件。
- `git diff --stat 579ade5f5 5e6a19753` 只有报告与 6e 修正。对照 `git diff v0.5.1 5e6a19753 -- skills/teamsmith/scripts/lib/common.sh`，入口原已一次取得工作树和公共目录，但只保留工作树和主根用于后续查找。新增的来源核对在旧行 1601–1606 分别检查主 Bash、主 JSON 和选中的 Bash，即使选中的就是主 Bash 也会再查。旧行 1412–1432 每组先查主根公共目录一次，再沿原路径和实际落点分别查公共目录一次、工作树一次，合计 `1 + 3 × (1 + 2 × 2) = 16`。同类重复不局限于看板命令。
- 修订后 `common.sh:132,500–503,538–539,1489–1495`：只传递本次入口从 Git 实际取得的工作树和公共目录，限常规主工作树，首次读取时核当前目录、主根和目录形态，随即清空。重新定位、后续加载及写前核对不沿用；禁用扫描缓存仍走原查询。不是由主根拼出一个目录作为 Git 证明。
- `:1418–1446,1619–1624`：三个来源仍逐个查，原路径和链接落点仍各自向上找最近的仓库。只在精确命中已核工作树时免去重复询问；先遇嵌套仓库或其他目录仍查 Git 并比实际公共目录，查询失败不当作无仓库。写前 `:1463` 不传读取结果。由此推算普通主工作树两处读行均只需入口一次查询，**不是实测值**。

### 本轮命令与复核建议

以下各命令 rc=0，提交前各核对本人目录、任务分支、暂存清单和名单，报告提交后再查名单并随交付通知。

```text
$ pwd && git branch --show-current && git status --short && git rev-parse HEAD
…/.worktrees/dev
task/P604-prepare-052-candidate
5e6a19753611c253b55a1deef4320ff3dde406c6
$ bash -n skills/teamsmith/scripts/lib/common.sh
（无输出）
$ git diff --check 5e6a19753
（无输出）
$ git diff --cached --check
（无输出）
$ git diff --cached --name-only
skills/teamsmith/scripts/lib/common.sh
$ git rev-parse HEAD 'HEAD^{tree}'
8b23531db1ad242306c6709d44087c7f32f6e350
2d319039addf27fa25816f813830e672ca128d9b
$ git diff --cached --name-only
docs/team/reports/P604-dev.md
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=…/.worktrees/dev scope=published files=3674 hits=0 names=ok user=resolved
```

按本轮任务书未运行产品、测试、脚本试验、容器或模型。请非作者按 `board-and-status/spec.md:284–305` 与原 `smoke.sh:26207–26235` 核根及子目录各自的调用记录、实际行、digest 两种次数和输出一致性；按 `init-skill/spec.md:1064–1069` 对照主配置、显式及继承来源、同项目外置工作树、合法链接、非 Git 文件、异项目和嵌套库、链接改向、Git 查询失败及切换目录、写后重读。前次 6e 补验仍需在包含两轮修正的提交上独立完成。
