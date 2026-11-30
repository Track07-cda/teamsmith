# V208 · 常用任务标签独立验收

agent: verify · 最终判定: **合并版 PASS** · time: 2026-11-30T05:01:59Z（正式记录）

**合并版 `80d4077927f4` 通过两项独立短核。** 19 个交付文件与已接受候选相同；在一次性项目中，直接运行合并版命令补出七项常用标签，原 `Bug` 的颜色、完整权重、两条任务关联及看板和配置保持不变。

## 合并版证据

- **19/19 字节一致。** `git diff --name-only cb7cec8b..c9c127c8 -- README.md skills/teamsmith/` 列出的 19 个文件，在候选 `c9c127c877eb5e0283f8548046f38c2828655514` 与合并版 `80d4077927f44f3c18484e61f95af2657a4470d0` 的 Git blob 编号逐一相同，含发行清单、面板和测试脚本。逐项证据 `/var/tmp/v208-merged.ACWaYA/blobs.tsv`。首轮包仍只与候选的运行文件一致；包内测试 `smoke.sh` 是上一个版本，不声称本轮重装。
- **实际运行合并版命令。** 私有 Git 根和命令解析的 `main_root` / `docs` 一致（`git-root.txt`、`paths.json`）。从已验设置样本复制配置、看板和补齐前的清单，用合并版 Bash 入口执行一次 `board label add-starters --json`（rc 0、`{"result":"ok"}`），再独立 `board label ls` 一次（rc 0）。读回与首轮 `starters-added.tsv` 逐字节相同：3 项变 10 项，`Bug` 仍为 `#123456 / -9007199254740993`，`bug` 仍为 `#abcdef / 7`。两条原任务关联、配置和看板用 `cmp` 核对不变；原样本四文件哈希复核通过。原始输出由 `/var/tmp/v208-merged.ACWaYA/{run.log,add.out,read.out,before.sha256,after.sha256}` 保留。

```text
$ export TMPDIR=/var/tmp
$ TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock TEAM_GATES='bash /var/tmp/v208-merged.ACWaYA/run.sh' bash skills/teamsmith/scripts/team review P514 --dir /var/tmp/p514-merged-80d40779.h1Xmp7 --branch 80d4077927f44f3c18484e61f95af2657a4470d0
✓ 门禁输出：docs/team/reviews/P514-verify.log（PASS，1s）
✓ 复验记录：docs/team/reviews/P514.md（PASS）
后台作业退出 0；原共用锁排队 1s。
```

两份原生记录按原字节另存于 `/var/tmp/v208-merged.ACWaYA/`，与完整输出、文件比对表一起通过 `record.sha256` 校验。**完整性**：合并后两项约定检查完成。**正确性**：真实写入和独立读回通过。**一致性**：合并件与候选 19/19 相同，原任务关联及其他文件未改。未重跑实装、6d、旧版回放、故意覆盖、界面或全量；没有发布或操作真实 Pulse。首轮和第二轮判定保留如下。

---

## 候选复验记录（历史）

agent: verify · 判定: **候选 PASS** · time: 2026-11-30T04:54:42Z（第二轮正式记录）

**建议接收固定候选 `c9c127c877eb5`。** 两条旧看板检查已通过。用真正的 `v0.4.8` 源码建立的旧项目，换用首轮安装的新工具后，读取、再次初始化与 bootstrap 均未添加标签；仅显式添加才补出八项，不改配置、看板或任务关联。同输入故意覆盖 `Bug` 时，颜色及权重两项均按预期失败，恢复实现后两项通过。此结论由首轮已通过的安装、看板和设置操作与本轮三项补验共同支持，不是一次整套通过，也不是发布批准。

## 第二轮：仅补三项，各一次

| 项目 | 实际结果 | 证据 |
|---|---|---|
| `TEAM_SMOKE_KEEP=1 bash skills/teamsmith/tests/smoke.sh --select 6d </dev/null` | rc 0 / 35s，261 通过、0 失败、3 跳过；6d 自身 77 通过、0 失败 | `/var/tmp/v208-r2.vCSEU2/smoke-6d.log`，现场 `/var/tmp/teamsmith-smoke-pm_skills-deb708fe.OrqEcZ`、私有 socket `/var/tmp/.t-1000.9oOveY` |
| 旧发行项目回放 | rc 0 / 2s；从真实旧初始化到补齐后的读回，七个命令均为 0 | `/var/tmp/v208-r2.vCSEU2/old-replay.log`、`old-replay/` |
| 原设置数据：正常、同名覆盖、恢复 | rc 0 / 2s；三次 CLI 写入均为 0，颜色和权重断言分别为 0 → 1 → 0 | `/var/tmp/v208-r2.vCSEU2/flip.log`、`flip/{normal,broken,restored}-{add.rc,ls.tsv,assert.log,assert.rc}` |

- **两处原失败已闭合。** §4 从状态列读到真实 `todo`，原 `branch:: command not found` 未出现。6d 的 `task-labels/after-task.md` 中 T1.1 仍是 `dev / todo / 2026-11-30T04:54:22Z`，`after-set.md` 是 `dev / wip / 2030-01-01T00:00:02Z`；`assign.log` 显示随后换为 `reviewer`，同步执行的原断言确认仅改负责人和时间 `2030-01-01T00:00:03Z`，其他列与其他行不变。测试保留新增任务的空 Issue 列和正确时间判断。首轮两个失败与改正后的通过均有原件。
- **原安装不变，测试取新源码。** `install-vs-fixed.log` 比较了 npm 清单的 294 条路径，293 条逐字节相同，唯一差异 `skills/teamsmith/tests/smoke.sh`；它从 `c9c127c8` 的固定源运行，不从旧包运行。运行文件全部相同。原 tarball 校验通过，SHA-256 `5ee4fe83a98c90d177e2e460cf2d06b405e13f1efdc10d94dd4a7cd5260f485f`，本轮没有安装、改装或重打包。
- **旧版项目。** 在另建 Git 项目调用从 `c34e1468ea2ab76bdff9cd2bbef0db650604d151` 导出的 Bash，`init --no-skills --docs work/old-ledger --task-models 'routine=example/light' --pm-model example/strong` 真实创建原配置和看板。再用首轮安装的 `starter-pack-prefix/bin/team` 依次执行 `board label ls`、`init --no-skills`、按原目录且带相同模型参数的 `init --force --no-skills`、`bootstrap --no-pulse`；每一步都检查 `work/old-ledger` 及 `docs/team` 无标签文件（`absence.tsv` 共 10 条，含旧初始化），首次读取为空。唯一一次 `board label add-starters --json` 返回 `{"result":"ok"}`，只在 `work/old-ledger` 生成八项、没有 `task` 行；`07-final-read.out` 可核八项名称、RGB 和权重，补齐前后配置/看板 SHA-256 相同，并逐文件 `cmp`。本次没有升级全局 npm，也不是复制用户项目。
- **同名反例。** 三次都使用首轮设置里的实际 `before-starters.tsv`。正常与恢复时为 `#123456 / -9007199254740993`，匹配首轮面板的实际 CLI 读回，原两条任务关联也相同；只在另建副本把同名跳过改成覆盖，实际写入成功，但读回 `#cf222e / 0`，原颜色和权重断言均失败。恢复源文件后，两项重获通过；原设置前后样本的 SHA-256 复核相同，没有重开面板。
- **执行隔离。** `env-names.txt` 显示私有子进程只传入所需环境，无 `TEAM_ROOT`、`TEAM_MAIN_ROOT`、`TEAM_PROJECT`、`TEAM_SESSION`、`TMUX` 或真实会话变量；外层保留共用锁。私有真实 Git 根和 `team paths` 对照记录在 `old-replay/*paths.json`、`flip/*paths.json`，没有身份冲突。固定源前后干净。

```text
$ TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock TEAM_GATES='bash /var/tmp/v208-r2.vCSEU2/run.sh /var/tmp/p514-review-c9c127c8.I8JFxg c9c127c877eb5e0283f8548046f38c2828655514' bash skills/teamsmith/scripts/team review P514 --dir /var/tmp/p514-review-c9c127c8.I8JFxg --branch c9c127c877eb5e0283f8548046f38c2828655514
✓ 门禁输出：docs/team/reviews/P514-verify.log（PASS，40s）
✓ 复验记录：docs/team/reviews/P514.md（PASS）
后台作业退出 0；原共用锁 /var/tmp/teamsmith-smoke.lock；排队 1s。
```

### 当前 OpenSpec 判定

| Dimension | Evidence |
|---|---|
| Completeness | 4.1 的候选行为证据已齐：首轮实装、看板及设置，第二轮看板断言、真实旧发行回放及反例。验收者未编辑原生任务清单。 |
| Correctness | 首轮未通过的两条旧断言现在通过；原回放和反例的驱动问题分别由本轮真实 `01-old-init rc=0` 和 0 → 1 → 0 替代为有效证据。 |
| Coherence | 两轮候选只改既有 `smoke.sh` 和作者报告；发行文件和面板运行文件一致，设置仍用同一 CLI，不靠新版重装来证明兼容性。 |

当前 CRITICAL 0 · WARNING 0 · SUGGESTION 0；首轮失败作为历史原样保留。两个候选期间均未运行全量；第二轮只选 `6d` 和其自动带出的依赖段，`0b` 的三项 Pi 技能加载仍跳过，未跑的 131 个键见本轮日志末尾。未重跑首轮的安装、看板和设置，没有合并版证据。下一步由 PM 接受候选及安排合并版短核，非发布授权。

---

## 首轮记录（历史，不改原判定）

agent: verify · status: BLOCKED · time: 2026-11-30T04:38:17Z（正式记录）

branch: `task/V208-starter-labels-behaviour-verify` · PR/MR: —

**不建议接收本轮。** 一次真实安装通过，新项目确实建立八项常用标签；旧式无标签文件的看板仍可操作，设置页确实只补七项并保留自定义 `Bug`。但选跑的 6d 连同依赖段有两条失败，旧发行项目的升级回放和同名覆盖反例均在测试准备处结束，没有完成。正式记录为 **FAIL**，保留，不重跑。

## Deliverables

| 实际执行 | 退出 / 用时 / 结果 | 原始记录 |
|---|---|---|
| `TEAM_INSTALL_KEEP=1 bash skills/teamsmith/tests/install-shape.sh pack </dev/null` | 0 / 8s / 57 通过、0 失败、0 跳过 | `/var/tmp/v208.aIwvFb/pack.log`；目录 `/var/tmp/teamsmith-install-shape-pm_skills-deb708fe.tkiY4W` |
| `TEAM_SMOKE_KEEP=1 bash skills/teamsmith/tests/smoke.sh --select 6d </dev/null` | 1 / 35s / 260 通过、2 失败、3 跳过；6d 自身 76 通过、1 失败 | `/var/tmp/v208.aIwvFb/smoke-6d.log`；目录 `/var/tmp/teamsmith-smoke-pm_skills-deb708fe.lbcSxk`，私有 socket 根 `/var/tmp/.t-1000.4b7aFF` |
| `TEAM_B3_KEEP=1 bash skills/teamsmith/tests/panel-b3.sh board </dev/null` | 0 / 97s / 46 通过、0 失败 | `/var/tmp/v208.aIwvFb/board.log`；目录 `/var/tmp/teamsmith-panel-b3-pm_skills-deb708fe.CYWXG9` |
| `TEAM_P21_KEEP=1 bash skills/teamsmith/tests/panel-p21.sh settings </dev/null` | 0 / 116s / 67 通过、0 失败 | `/var/tmp/v208.aIwvFb/settings.log`；目录 `/var/tmp/teamsmith-panel-p21-pm_skills-deb708fe.83EpUw` |
| 同一安装的旧发行回放 | 1 / <1s / 未创建旧项目配置和看板 | `/var/tmp/v208.aIwvFb/old-replay.log`、`old-replay/` |
| 同一设置数据的改坏对照 | 1 / 1s / 正常对照的产品写入尚未开始；改坏、恢复未执行 | `/var/tmp/v208.aIwvFb/flip.log`、`flip/normal-add.err`、`flip/paths.json` |

### 实际行为与原件

- **真实安装。** `pack-walk.json` 有 294 个文件，包含运行所用清单，不含项目账本；`npm-i.log` 和 `starter-pack-prefix/bin/team` 来自仅有的一次私有安装。该入口解析到 `starter-pack-prefix/lib/node_modules/teamsmith/bin/team.mjs`，报告 `teamsmith 0.4.8`；候选与旧发行版本文本相同，区分它们的是候选 tarball SHA-256 `5ee4fe83a98c90d177e2e460cf2d06b405e13f1efdc10d94dd4a7cd5260f485f` 和旧发行 Git 提交 `c34e1468ea2ab76bdff9cd2bbef0db650604d151`。已安装清单与候选源码 `cmp` 退出 0；清单和已安装面板 SHA-256 分别为 `d8955bb1b87f1362cca3703c7ffc20b3757e84375b2add6601453536583ccbf0`、`7021c44ed3a9e5936aa94fb7fcffebc57db0ba37e6455a0d1eb3fd69fa65fbbe`。
- **新项目。** `starter/{copy-entry,link-entry,link-override}.log` 的普通读回与目标目录实文件一致：`Feature`、`Improvement` 为 `#1a7f37 / 0`，`Documentation`、`Testing`、`Maintenance` 为 `#0969da / 0`，`Bug` 为 `#cf222e / 0`，`Urgent`、`Blocks users` 为 `#cf222e / 20, 40`。无任务关联，无默认目录副本。首次 bootstrap 预览没有创建配置、看板或清单；已有项目预览保持原字节和原缺文件状态。链接和独立副本均先删 `Feature` 再主动补回，后者在私有安装来源隐藏期间仍返回 `{"result":"ok"}`；原件为 `link-add.log`、`copy-restore.log`、两份 `*-ls.log`。限制 PATH 时无 Node、Bun、tsx 或 flock，两条 Bash 初始化仍产生相同清单；隐藏发行文件时 `missing-asset.log` 明报 `cannot read starter labels`，没有最终清单、标签成功回执或后续工作树指引。已有看板、已有清单、非默认目录和空清单样本由 `prior-board.log`、`prior-catalog.log`、`empty-force.log`、`existing-bootstrap.log` 及该次实文件佐证，不替代真正旧发行回放。
- **两种并发顺序。** `starter/race-init-first/{init,writer}.log` 显示 init 先完成，`define` 报 `appeared during the write; catalog not replaced`；`starter/init-first/work/race/task-labels.tsv` 仍是八项。`starter/race-writer-first/{init,writer}.log` 显示 `define` 先完成，init 报 `File exists` 和 `an existing catalog was not replaced`，无标签成功回执；`starter/writer-first/work/race/task-labels.tsv` 只有 `Race #123456 0`。两次均检查胜出文件的字节和设备/文件编号未被后到命令改变。
- **命令回执。** 6d 的 `task-labels/` 中，缺文件及有效空文件分别补八项，无任务关联。`io.log` 是非零、`EFBIG` 和 `{"result":"rejected","reason":"not_written"}`，写前文件字节和设备/文件编号不变；`sync-fault.{rc,out,err}` 是 `1`、`{"result":"unconfirmed"}` 和“可能已经可见”，确实出现新文件编号，独立 `visible.tsv` 的读回没有把原写入改判为成功。`all-present.{rc,out}` 是 `0`、`{"result":"ok"}`，文件字节和设备/文件编号均不变；`malformed.{rc,out}` 是 `1`、`{"result":"rejected","reason":"read_failed"}`，标签、看板和配置没有被补写。
- **真实终端画面。** 设置样本的 `settings/before-starters.tsv` 为 `Bug #123456 -9007199254740993`、`bug #abcdef 7`、额外标签 `-用户 反馈 #123456 -9007199254740993`，已有 `T21` 的两条关联。`starters-added.tsv` 三项原值不变并新增七项，关联仍为原两条；复核了新增前后看板、配置字节未改。`starter-read.argv` 只有标签读取；`starters-added.argv` 与 `starters-unconfirmed.argv` 各有一次向该私有项目发出的 `board label add-starters --json`，接一次 `board label ls`。`starters-unconfirmed.txt` 显示“保存结果未确认”且能看到实际写入的 `Feature`，没有成功文案；`real-add.json` 保留实际写入成功结果，故这里只验证面板处理替换后回执，不冒充真实磁盘故障。`starter-read-failed.{txt,argv}` 显示“无法读取任务标签”，不呈现空清单或添加入口，也没发写命令。中英文入口原帧是 `starter-read.txt` 与 `en-labels.txt`。看板样本真实缺文件时返回空标签，后续排序、刷新、选中及打开行为仍到达，见 `board.log` 的 `real file reply is empty`、`weight-only refresh changes lane order` 和 `board choices leave catalog and panel preferences alone`。

## OpenSpec assessment

两个检出均不带生成的 `.pi/skills/openspec-verify-change/SKILL.md`，按 `skills/teamsmith/references/openspec.md` §6 做等价审阅。候选用 `PATH="$HOME/.bun/bin:$HOME/.local/bin:$PATH" OPENSPEC_TELEMETRY=0` 执行 `openspec status --change starter-task-labels --json` 与 `openspec instructions apply --change starter-task-labels --json`，两条返回 0：规划工件齐全，`completed=3/4`、`state=ready`，待办仅 4.1。起初当前非登录 PATH 找不到 `openspec`，退出 127；显式加入已安装位置后才取得上述结果。未勾选清单。

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | 3/4；4.1 未完成 | 1.1、2.1、3.1 的产品入口和原检查已见；4.1 的旧版回放及同名覆盖对照都没到验证点。 |
| Correctness | 部分有实测；本轮 FAIL | 实装、两种并发顺序、结构化回执、看板和设置有上述证据；6d 父批失败 2 条；不能据此断言真实旧发行项目的新版行为。 |
| Coherence | 已观察范围一致 | 安装内的 Bash 和 Node 读取同一清单；与源码同字节。设置调用实际 CLI 并单独读回；不另写看板、配置或关联。`45ed5df8..34d657a9` 除作者报告外仅 `install-shape.sh` 和 `smoke.sh`，没改产品或重建产物。 |

## CRITICAL

- **4.1 尚未完成。** 旧版源码已从固定 Git 对象导出，新旧入口都能报版本，但我的回放驱动把 Git 参数写成 `-c user.name 'V208 fixture'`，Git 报 `git: 'V208 fixture' is not a git command`，在旧 `init` 前结束。未观察旧样本配置或看板，不以 pack 的模拟已有项目代替。
- **整改后才可计同名覆盖反例。** 我的驱动把 Bash 前缀枚举写成 `${!TEAM_}` 而不是 `${!TEAM_@}`；中央日志第一行即 `TEAM_: invalid indirect expansion`，循环未清掉调用者身份。独立副本的 `paths` 仍解析到私有路径，但首次正常 `board` 调用明确拒绝 `TEAM_IDENTITY_CONFLICT`，没有写入、没有改坏产品、没有恢复腿。设置页的正常读回仍是有效的原始场景记录，不把这一拒绝当作颜色或权重断言失败。

## WARNING

- **保留 6d 父批两条失败。** §4 用倒数第二个竖线字段判 `todo`，候选实际输出该字段是时间 `2026-11-30T04:34:16Z`；并另见 `branch:: command not found`，因为断言说明在双引号中直接用了反引号。§6d 的既有 P497 用 `board set T1.1 wip` 期望新时间，原件 `after-task.md` 与 `after-set.md` 证实该行在操作前后都是 `wip`，时间同为 `2026-11-30T04:34:27Z`；`common.sh:5158–5168` 仅给业务字段变动的行取新时间。两处失败检查和 `common.sh` 相对实施基线 `cb7cec8b` 未改；未另跑基线，所以不称已在旧版重现，也不改判为绿。所有新增 P514 标签检查走到并通过。
- **私有环境约束有缺口。** pack、设置脚本自己清掉 `TEAM_*`；smoke 自己清项目、窗口和调用记录身份；看板样本使用私有 socket，实际 CLI 同一私有目录在 `board.log` 首行断言通过。我的外层清理误写不能称作有效；同名反例实际被身份检查拦住。原始路径和终端记录不显示把改变写到真实看板/标签或 Pulse；不是逐文件检查共享状态的证明。

## SUGGESTION

无；本轮不增加测试或测试开关。

## Final assessment

- CRITICAL 2 · WARNING 2 · SUGGESTION 0。不可完成 4.1，不提供合并或归档就绪结论。
- 本次只运行 `0, 0b, 0c, 0d, 2, 4, 5, 3b, 6, 6d`，未跑的 131 个键逐项见 `/var/tmp/v208.aIwvFb/smoke-6d.log` 末尾。`0b` 的三项 Pi 技能加载因私有执行环境未提供 `PI_DIST` 而跳过。未重建面板、重做类型检查、跑整套或执行合并版核对；旧发行真正初始化及后续操作、覆盖反例及恢复均无结论。

## Verification evidence

```text
$ export TMPDIR=/var/tmp
$ TEAM_GATES='bash /var/tmp/v208.aIwvFb/run.sh' bash skills/teamsmith/scripts/team review P514 --dir /var/tmp/p514-review-34d657a9.viDdEk --branch 34d657a996d7facb6537a88131a799ab6014ffe7
✓ review checkout: /var/tmp/p514-review-34d657a9.viDdEk @ 34d657a99（…干净）
跑门禁：bash /var/tmp/v208.aIwvFb/run.sh（硬超时 1800s；可调 TEAM_REVIEW_TIMEOUT）
✓ 门禁输出：docs/team/reviews/P514-verify.log（FAIL，257s）
✓ 复验记录：docs/team/reviews/P514.md（FAIL）
后台作业退出 1；原共用锁 /var/tmp/teamsmith-smoke.lock；排队 1s。
```

完整分项输出和实际状态表留在 `/var/tmp/v208.aIwvFb/`，固定检出前后无未提交文件。只正式执行一次，不使用 FAST、免锁或延长时限。除工具按任务书写入两份中央记录外，本席只提交此报告。

## Ledger ban

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=/home/<user>/Documents/syncthing/Work/Projects/pm-skills/.worktrees/verify scope=published files=3200 hits=0 names=ok user=resolved
ledger-ban exit=0
```

## Flip evidence

未取得反例。实际 `normal-add.err` 是 `TEAM_IDENTITY_CONFLICT`，没有产品数据输出。正常设置场景实际为 `Bug #123456 -9007199254740993`，但没有同输入的覆盖读数与恢复读数。

## Decisions and deviations

保持首轮中央 FAIL 与所有原件；未重试失败项或修改候选、项目数据、规格清单、共享安装或真实巡检。没有推送、合并或发布。

## Suggested next steps

**BLOCKED:** PM 先复核两条选段失败的既有断言，并决定是否给测试维护者定点修正；本席的旧项目回放及改坏对照需在新的明确授权下修正私有驱动，再复用留存安装包和设置数据。现有正常 pack、看板、设置和新增标签检查不必作为这两项准备错误的重跑前置。
