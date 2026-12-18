# P575 · 全局指引安装与升级提案

agent: dev · status: delivered (proposal only) · time: 2026-12-18 09:48 UTC

branch: `task/P575-install-global-skills` · PR/MR: -

**按 D311 已定的 1B、2B，`team install` 只建一个目录链接，包含 `handover`。** 建议使用 `~/.agents/skills/teamsmith.bundle` 指向所选 CLI 包的整个 `skills/`。同一路径换包后，Pi 重新加载即可发现新增的有效名称，不再重跑安装命令。已通过 Pi 包获得所需指引的人无需再装。旧项目不用重做，不替换共享父目录，也不改旧的直接入口。

**文件没被改，不代表 Pi 选中的版本不变。** 用户手写的 `handover` 仍在原处；同名时旧入口可能先被选中，也可能是新目录里的版本。若当前入口已能满足需要，不增加共享来源最稳妥。以上为修订后的方案和验收目标，未改变在用环境。

## 09:44 UTC 补充后的交付 · 交非作者重新审阅

依据 `74f83529` 的任务书及 D311，`f5da7ebc` 更新提案与 `specs/init-skill/spec.md`，`20e28325` 更新设计与实施清单。共 4 条新增、1 条完整修改、14 个场景，8 个实施及验证事项均未执行。`openspec/changes/install-global-skills/` 下四份正文为当前方案；下方历史记录不是待决项或本版通过证据。

**Pi 1.10.0 静态依据**（发行物 `dist/core/`，未读取用户设置或会话）：

- `package-manager.js:93,127–142,222–286,2190–2244`：用户共享目录按层扫描，跟随有效目录链接，跳过失效链接、隐藏名称和 `node_modules`。遇到未忽略的 `SKILL.md` 在该层停止下探。因此用可见的子目录名，不在包的 `skills/` 顶层放指引页。旧断链不阻塞新入口；整包链接断开则这一来源的所有页都可能消失。
- `package-manager.js:65–85,565–581,2281–2311`、`resource-loader.js:403–416,447–451`、`source-info.js:24–27`、`skills.js:328–357`：路径过滤、真实文件去重与同名选择是三回事。不同文件通常按可信项目、用户、包的顺序，前两类各自显式路径先于自动发现。同一共享目录内先发现者先用，不保证旧直接路径一定胜出。针对旧路径的过滤不一定涵盖新路径，不能以页数证明来源。
- `agent-session.js:2127,3159–3177`、`resource-loader.js:321,651–671`：后续用同一个隔离会话的 `session.reload()` 和 `session.resourceLoader.getSkills()` 比较同路径替换前后清单、实际文件与描述。`tasks.md:22–28` 要求五页变六页、缺页、过滤和失效对照，并分别核旧链接与可信项目叠加 Pi 包的现场；不拿新进程或单文件解析当同一会话重载证据。

**此前审阅意见如何接续：** R1 保留启动和版本自检两处修订及旧卸载警告，提示只在首次采用共享目录时安装。R2 保留从 A 调用而日常目录误指完整 B 的反例，缺页包括 `handover`。R3 不再有第二条链接和半批补装；在唯一一次真实创建前放入目录或异源目录链接，原参数交给真实 `ln`，验证不会写入其内部。源名与目标名已不同，不能沿用把源放进父目录的办法。W1 保留同一现场加入整个目录前后逐页比对；W2 仅撤销本次确认创建且未变的链接，跳过、已改指、另一终端添加或无法确认的都保留。详见 `design.md:20–43` 和 `tasks.md:5–28`。

```text
$ os status --change install-global-skills
Progress: 4/4 artifacts complete
All planning artifacts complete!
$ os validate install-global-skills --strict
Change 'install-global-skills' is valid
validate rc=0
$ git diff --check 0957f86f
无输出，退出 0
```

`os` 定义见下方首版证据。与 `0957f86f` 相比只改四份 Markdown 工件和本报告；修订行隐私检索无个人路径、具体临时位置、网络地址或凭据赋值。仅静态核对和本项校验，未运行安装、Pi、行为测试或全仓检查。下一步由非作者复看整目录方案，不能沿用逐页方案的审阅结论。

---

## 历史记录 · 09:27 首版及 09:38 修订，以下取舍已由 D311 取代

**已经通过 Pi 包用上所需指引，就不必再运行 `team install`。** 用户确认先执行过 `pi install …`，然后才 `/reload`，原参数未知。当前日常、初始化来自项目，配置、执行来自 Pi 用户包（PM 补充及 `docs/team/reviews/P571.md`）。这不是只有 npm CLI 的环境，不能把新增两页归因于重新加载，也不能倒推刷新前的清单。

**要从 npm CLI 提供全局指引时，建议只补缺少的 Teamsmith 链接。** 已有稳定 CLI 时只需从任意目录运行所选的 `team install`，无需初始化项目。下一次加载后按页核实 Pi 的实际选择；同名的项目副本可能仍优先，新全局入口也可能改变其他项目读取的版本。这是方案，不是已可用命令。

### 当时待定的两项选择（已取代）

1. **建议只装四份团队指引，不装独立的 `handover`。** 整包方案会额外添加一个名字，或因已有手工版本而阻止团队指引安装。旧脚本和项目安装仍按原范围工作。见 `package.json:24–32`、`install.sh:33–76`、`skills/teamsmith/scripts/lib/cmd-init.sh:45–99`。
2. **建议保留逐名链接，新名字出现时再运行一次。** 同路径升级后原链接已能读到新版正文。把整个目录挂到一个新名字下，Pi 递归扫描时可省去补新名这一步，但也会带出独立指引，补不了旧路径，且会与已有来源竞争。需要整包发现时已有 Pi 包可选。依据 `docs/team/reports/P571-dev.md` 的 Pi 1.10.0 来源核对，非所有版本保证。

## 09:38 UTC 修订 · 待独立复看

按 `git show d5940219:docs/team/reports/V249-dev3.md` 的五项意见修订，提案提交 `db0ffff1`。未改变上述两项待定选择。以下是未来要验证的结果，不是本轮实测。

- **R1** `scripts/lib/cmd-update.sh:44–50,165–180` 把不在 Git 仓库里的 npm 安装也说成必须重跑旧脚本的副本。新增第 14 个场景，清单 2.2 要求在隔离的项目里用仓库外的 CLI 查 `version --check`，保留来源、磁盘版本和会话判断，两处版本提示均不得改动共享链接。清单 2.1 同时修正 README:102：旧卸载按名字删除，还会删同名真实目录和旧别名，不能用来撤回。
- **R2** `bin/team.mjs:21–22,52` 传入 A 的脚本路径；若 A 的日常目录指向完整 B，`scripts/team:24–26` 得到的实际路径已经属于 B。设计改为先从传入路径保留 A，再与实际目录比较。清单 1.1 要求误链拒绝且不创建目标，恢复后普通 npm 命令链接与前缀别名都应落到 A。
- **R3** `scripts/lib/cmd-init.sh:156` 的旧写法可能往刚出现的同名目录里多写一层。清单 1.2 在第二次创建前放入真实目录或异源目录链接，原参数交给真实 `ln` 并取其退出码。旧写法要能被判错，正确结果应是新增、跳过、失败、未尝试各一项，移走障碍后只补两项。
- **W1** 清单 3.2 固定同一个 Pi 用户包和项目，对照只加入四条共享链接前后，再仅换到无项目目录。逐页核对来源，不用定向加载；可用清单不证明有冲突记录。
- **W2** 清单 2.1 只撤回有本次成功创建证据且仍匹配的链接。前后清单差异不能区分另一终端新增的同源链接；该项及已改指项都保留，原件只恢复到空名。

复核：沿用下文 `os` 调用方式，`os status --change install-global-skills` 返回 `Progress: 4/4 artifacts complete`，`os validate install-global-skills --strict` 返回 `Change 'install-global-skills' is valid`，均退出 0。`git diff --check 7e6b1413` 无输出、退出 0；相对首版仅四份 Markdown 工件与本报告变化，修订行隐私检索未命中。未运行安装、产品或行为测试。

## 首版交付与复核入口（7e6b1413）

| 路径 | 内容 |
|---|---|
| `openspec/changes/install-global-skills/{.openspec.yaml,proposal.md,design.md}` | 两条路径、两项取舍、复用现有安装步骤、升级和按本次新增清单撤回 |
| `openspec/changes/install-global-skills/specs/init-skill/spec.md` | 3 条新增、1 条完整修改，共 13 个场景；未改正式规格 |
| `openspec/changes/install-global-skills/tasks.md` | 一个实施任务的建议范围，8 项未勾选；独立核对用已有安装、帮助、升级检查及 Pi 实际列表 |

以下路径以 `skills/teamsmith/` 为起点。

- `scripts/team:73–111`、`scripts/lib/common.sh:28–36`、`scripts/lib/cmd-init.sh:146–162,281–374`：帮助之后、读取项目配置之前分派。复用现有来源清单、同源判断和创建链接的步骤，不直接运行会安装项目扩展的整个初始化过程。另一套 npm 不参与选源。`tests/install-shape.sh:2071–2086` 按原文改写清单来验证少声明一个名字，拆分清单时需同步这个检查。
- `scripts/strings/commands.tsv:9–25,43`、`scripts/strings/help.en.tsv:75`、`help.zh.tsv:61`、`tests/help-surface.sh:344,1177–1192`：当前帮助把技能写成项目副本，检查也只看项目目录。建议沿用原分类，明确全局路径，用隔离的用户目录验证实际新增及重复运行，遵循 `help-surface`，无需改它的规格。
- `scripts/lib/cmd-watch.sh:293`、`references/migration.md:307–322`、仓库根 `install.sh:49–94`：原升级提示把安装包和旧脚本串在一起，照做可能替换别处的链接。仅改 `init-skill:587–619` 已有版本提示条款，保留 npm 命令，把共享链接改成可选操作。旧版本已打印的命令不会随提案改变。旧脚本卸载也会删真实目录，不能拿来撤回。`tests/upgrade-recipe.sh:280–287` 目前只核一条链接与模拟脚本，不能代证真实来源。
- 本分支 `docs/team/tasks/P572-recommend-magic-context.md` 指向依赖选择和初始检查。这里不改问卷、插件检查、项目安装、启动迁移或 `memory-and-deps`；仅现行版本提示条款有修改。未读取其他工作树；独立审阅时按实际两份提案标题再对照。

## 核对证据

本工作树没有生成的 `.pi/skills/openspec-propose` 或对应提示文件。按同源 worker 页、阶段表及本机 OpenSpec 逐份生成指示执行；`openspec/config.yaml` 仅启用 `spec-driven`，无额外规则。CLI 不在 PATH，复用已安装入口。根目录以下用相对位置表示。

```text
$ os(){ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" "$@"; }
$ os list --json; os context --json
changes=[]; root.source=nearest; role=openspec_root; members=[]; status=[]
两次 root.path 均等于 pwd -P 和 git rev-parse --show-toplevel，末级 .worktrees/dev
$ os new change install-global-skills
Created change 'install-global-skills' at openspec/changes/install-global-skills/
$ os list --specs
  help-surface            requirements 5
  init-skill              requirements 21
$ os show init-skill --type spec | wc -l
889
$ os show help-surface --type spec | wc -l
230
$ os instructions proposal --change install-global-skills --json
$ os instructions specs --change install-global-skills --json
$ os instructions design --change install-global-skills --json
$ os instructions tasks --change install-global-skills --json
outputPath: proposal.md, specs/**/*.md, design.md, tasks.md
$ os status --change install-global-skills
Progress: 4/4 artifacts complete
All planning artifacts complete!
$ os validate install-global-skills --strict
Change 'install-global-skills' is valid
validate rc=0
```

首次用 `jq` 筛选规格标题时命令不存在，改用 Python 读取同一 `show --type spec --json --no-scenarios` 输出，得到 21、5 个标题。工件核对通过不代表行为通过。任务书限定仅静态检查，未运行产品、测试、安装、全仓校验或 `ledger-ban.sh`，没有缺陷修复前后实测。后续隔离验收可沿用 `docs/team/reports/V229-verify.md:312–326` 的无提示词 Pi 名单检查，不能拿其旧结果代替本次证据。

范围与隐私：`git diff --name-only a06391ff` 仅上述五个工件和本报告。`git diff --check a06391ff` 初次发现报告时间行末尾两个空格，去掉后无输出，退出 0。对这六个文件用 `rg --hidden` 搜索个人绝对路径、具体临时位置、网络地址及凭据赋值，仅命中原版本提示要求保留的 npm 官方 registry 地址。未读取个人设置、凭据或会话。

### 当时的下一步（已取代）

交 PM 和独立审阅者核对两项待定选择及共享来源影响；选择改变时先改方案及对应场景。本次未修改在用环境、项目文件或正式规格，未推送或合并。
