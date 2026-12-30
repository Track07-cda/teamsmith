# V273 · 0.5.2 发布候选独立核对

agent: verify · 范围核对完成（只读） · 2026-12-30 UTC

branch: `task/V273-release-052-candidate` · PR/MR: —

**0.5.2 的版本号与交付说明相符，可准备本地真实 PM 验证，尚不能发布。** 固定候选 `579ade5f5c36f0bac6415089fd746efa852a305d` 从 D337 指定起点只增加八份版本文件的指定修改和一份作者报告。独立交互 Agent 和规划保存的实施不在候选里；Magic Context 的历史检索未验，采用最新决定的两次失败仍为失败。

## 1. 固定提交与版本内容

PM 提供的独立候选路径由任务书指定。开始和结束的 `realpath -e` 均回同一指定路径；`stat -c '%d:%i:%a:%u'` 均为 `61:494117584:700:1000`。下列命令从本人工作树通过 `git -C "$candidate"` 只读执行，`GIT_OPTIONAL_LOCKS=0`：

| 命令 | 结果 |
|---|---|
| `git status --porcelain --ignored`，前后各一次 | rc=0，两次均无输出，包括忽略项 |
| `git rev-parse HEAD 'HEAD^{tree}' 'HEAD^' 'HEAD^^'`，前后各一次 | rc=0，依次为 `579ade5f5c36f0bac6415089fd746efa852a305d`、`efd8733bed109efb584b205427b240ff3ba0b1c8`、`acfee96429c2d27112f99f890e3861473bc8526a`、`c7caef7a9e1fe8c6cfde8c1d28ddbb000762231d` |
| `git diff --check c7caef7a9 HEAD` | rc=0，无输出 |
| `git diff --name-status c7caef7a9 HEAD`、`git diff c7caef7a9 HEAD`、`git diff --numstat c7caef7a9 acfee9642` | rc=0，八改一增；产品 18 加、10 减；无模式变化，逐行如下 |
| `git diff --exit-code acfee9642 HEAD -- ':!docs/team/reports/P604-dev.md'` | rc=0，无输出，第二笔仅新增作者报告 |
| `git ls-files 'skills/*/CHANGELOG.md'` | rc=0，只列 `skills/teamsmith/CHANGELOG.md` |
| `git diff --exit-code c7caef7a9 HEAD -- openspec` | rc=0，无输出，P604 没有更改规格 |
| `git diff --exit-code 3330025e8 c7caef7a9 -- skills README.md openspec` | rc=0，无输出，D335 独立验收版与发布起点在所列范围一致 |

| 八份文件 | 实际差异与作者报告对照 |
|---|---|
| `package.json:3` | 仅 npm 版本由 0.5.1 改为 0.5.2 |
| `README.md:101–102,107–108` | 四个安装引用同改；上方仍明确标签未发时用已发布标签 |
| `skills/{teamsmith,teamsmith-init,teamsmith-worker,teamsmith-config}/SKILL.md:6` | 四份分别只改带引号的 `metadata.version`；独立 `handover` 未改 |
| `skills/teamsmith/scripts/lib/common.sh:6` | 仅 `TEAM_VERSION`；未更换计算运行来源摘要的输入清单 |
| `skills/teamsmith/CHANGELOG.md:8–15` | 只插入 0.5.2 首节；0.5.1 及以下原文、兼容说明保留 |

两笔提交均标明 P604、`Agent: dev`，无跳过 CI 指令。第一笔的树 `1c1fb95683258517b4ae821e142d7beb6d4f59b3` 与作者报告一致，本报告核对的是第二笔及其父提交，而不是后续 dev。`git diff --stat v0.5.1 c7caef7a9 -- README.md package.json skills` 为 63 件（10,319 加、1,444 减），是上一版到本版起点的变化，不是 P604 的改动。`git merge-base --is-ancestor <ref> 579ade5f5` 对规划保存实施 `b00b04843`、交互 Agent 首次启动及问答的后续合入 `340b506ac`、`bc2daff61` 均返回 1。候选中确有 `openspec/changes/preserve-project-plans/` 的未实施提案，任务仍未勾；不把公开仓里的提案当作版本功能。

## 2. 交付说明与正式规格的边界

- **全局安装与同路径升级**：`README.md:49–63` 与 `cmd-init.sh:478` 起指向调用的整份 `skills/`，包括五个入口。不同内容占用同名安装位置会保留；原路径升级后重载 Pi，仍须留意同名入口或过滤条件，不等同于改装旧项目。对应全局安装说明和 `openspec/changes/archive/2026-12-20-install-global-skills/`，已有 V254 合入复核；本轮未运行安装。
- **首次可选普通任务**：`README.md:65–73`、`cmd-project.sh:458–461,635–641` 分别支持首次建立项目可明确选 `brief`、首次写入需 `flock`、已建项目不接受用 `--workflow` 改选。默认仍为 OpenSpec；普通任务保留独立验收及合入后复核。对应已定稿 `openspec/changes/archive/2026-12-29-optional-openspec/` 和里程碑所列 P585 验收。没有把所有旧设置搬进 JSON。
- **记忆插件**：`common.sh:1752–1756` 和 `templates/config.sh.tmpl:117–119` 分开处理新项目的推荐值 `0` 和已选旧配置的缺键或空值（严格值 `1`）；已设 `0` 或 `1` 保持，普通升级不重建，另行授权的 `init --force` 才使用新模板。D335 与 V253 的实际交付允许无插件按项目记录接手，保留一条自动通知未读全、两次旧答失败、历史检索未验；检测到包不等于加载、能搜到历史或能查到最新决定。P604 的新说明没有把这些写成已交付。
- **规格还有一处待定稿，不是版本元数据错误**：`openspec/specs/memory-and-deps/spec.md:744–751` 的同名正式要求仍写 Magic Context 默认必需；`openspec/changes/recommend-magic-context/specs/memory-and-deps/spec.md:3–5` 是完整替换项，新项目改为推荐，严格反例改为明确设 `1`，还区分旧项目和授权重建。该变更在候选里未定稿，`tasks.md:13` 的 2.2 未勾；不能以旧正式文字否定已交付的新默认，也不能以变更已合入代替定稿或把指引当成实测。发布记录应保留正式要求与当前生效行为的说明，由 PM 按 D335 处理规格与定稿；此次不改，不拦准备专项测试。`package.json` 的 `files` 不含 `openspec/`（也不含 `docs/team/`），这个文字差异不随 npm 的产品入口安装；GitHub 源码仍可见两处，实际包内容仍待核。
- **版本规格静态通过**：`openspec/specs/init-skill/spec.md:176–188` 对应四份技能、`TEAM_VERSION`、唯一更新说明首节共六处一致；命令另外核了 npm 版本及四个 README 引用。没有运行指纹对照、OpenSpec 或完整检查，不能对这些判通过。

## 3. 未运行的发布检查

`docs/team/RELEASE-PUBLIC.md` 提供检查项目；§1 旧 `--pid=host`、共享环境示例和 §5 直接发包不是本轮可执行步骤。执行依据是现行 AGENTS、D285、D289–290、D317、D330、D332、D337 与 0.5.2 发布记录。上版记录显示未打标签时有两条应保留的失败：标签版本不等于包版本、HEAD 不在该标签；固定树一致时，打标签后只复核标签相关项，不重复安装。待安排：同一固定版本真实 PM、完整产品与规格检查、不影响判定的性能参考、公开内容检查、发布工具自测、三路临时安装及实际待提交的同一压缩包。开发验收不替代这些；未做打包、安装、容器运行、产品调用、联网、标签或推送，未获得正式发布授权。

提交前账本扫描命令：

```bash
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```

预查：`scope=published files=3699 hits=0 names=ok user=resolved`，rc=0。提交前暂存后重扫、提交后再扫，提交后结果随 PM 通知。无产品改动或缺陷修复，不适用故意改坏的对照。

## 4. 勘误：0.6.0 范围的证据

撤回首笔 `dd5166d566b8:32` 将 `340b506ac`、`bc2daff61` 称为 0.6.0 功能合入提交的表述，并撤回以“不是祖先”推断功能不在候选中的依据。两笔只收录复核报告：

```text
$ git diff-tree -r --no-commit-id --name-status 340b506ac
M	docs/team/reports/V271-verify.md
rc=0
$ git diff-tree -r --no-commit-id --name-status bc2daff61
M	docs/team/reports/V272-dev-bob.md
rc=0
$ git ls-tree -r --name-only 579ade5f5 -- skills/teamsmith/{extension/team-chat-exchange.ts,scripts/chat-launch.mjs,extension/team-chat-launch.ts,scripts/chat-exchange.mjs}
（无输出）
rc=0
```

候选没有上列四个交互实现文件。候选从 D337 固定起点只增加 §1 已逐行核对的八份版本调整和作者报告；`preserve-project-plans` 带入的是起点已有、实施项未勾的提案，不是后续交付。这是本版范围结论的依据。未重跑其他检查。

## 5. 一次性真实 PM 的静态准备已交，未启动

**判据：一次真实提交、一次真实答复、保存为第一条记录、按号读回、确认退出。** 在独立容器内用冻结源码启动新的真实 PM，不派工、不读历史、不改变在用团队。`live-capture-probe.sh:24–40` 的启动走默认 tmux 地址、发送却走另一个地址，且用固定等待，不能原样执行。本版草案沿用 V244 的关键答复判据和 V253 12-29 05:22–06:16 的隔离顺序，不沿用其模型、服务、镜像、项目或运行原件。

1. **先固定实际加载的产品。** 对 579ade5f5 的 `git ls-tree -r -z -l` 与逐项 `git cat-file blob` 比对工作树字节、长度、执行位及无路径别名，得到 117 份 `package.json` 和产品文件的路径、Git 模式、Git 对象、长度和 SHA-256；不含源仓 Git 数据、项目记录、规格和维护测试。还未复制到容器或打包。下一步不挂真实检出，只读装入逐件核过的副本；容器内 CLI、配置、窗口和会话的位置独立核，加载的回复捕获指纹比对 `expected-fingerprint.txt`，而不只看版本号。
2. **先断网核实，再核唯一模型通道。** 先只启动空容器，内外核对实际映像、进程、权限、挂载、独立 Git、设置、套接字及网络隔离，没有可达的真实项目、控制接口、凭据或验收答案。唯一拟用通道为容器内回环地址经本次 Unix socket 到容器外只认固定本地 Qwen4 的转发器；启停验证推理请求为零，真实阶段只放行一次。V253 的旧驱动是多轮且带旧绑定，不直接沿用；兼容性、绑定地址和模型 ID 待 PM 固定，不连接、不换服务。
3. **一问一答取原件。** 固定临时 HOME、Pi 设置及 tmux 默认地址；产品 `up --print --fresh-pm` 先核内置 Pi 参数及无开场请求，再一次 `up --fresh-pm`。候选 `common.sh:4392–4408,4533–4538` 有不带开场请求的内置 Pi 路径，待实测以实际参数、进程、窗口、会话和扩展登记共同确认。确认历史、来源和索引为空才向同一窗口发送一次合成输入；待该答复的保存状态明确后核唯一 `saved` 来源及新编号、会话正文的末行标记已去除、索引新增一个 4096 字节槽位、`reply show <编号> --raw` 与存储及会话正文同字节。同时核实际转发次数、没有工具调用、退出和外部影响。首错停并保留原件，不重发、不补录、不再用旧场景。

本人新建 0700 的私有临时目录，位置只交 PM。六份 0600 文件：`plan.md`（逐阶段步骤及命令）、`source.tsv`、`expected-fingerprint.txt`、`request.txt`、`expected-visible-line.txt`、`verify_saved.py`（容器外独立判读草案）。清单 `SHA256SUMS` 自身 SHA-256 为 `75939dad4c3e74faad80a9b70a140c21675c3f01161d60ce204327bcd22a3e21`。在目录内 `sha256sum -c SHA256SUMS` 六份均 `OK`，rc=0；对计划中唯一 Bash 命令块送入 `bash -n`、对草案只用 Python `compile(..., 'exec')` 作语法检查，两项 rc=0，**未执行**命令块或判读脚本。候选三份捕获文件静态内容指纹为 `0addeaa2ec35ed10e9a9e9f3abbcaf2e9a1687b2c95ece7dccc0526f91ba24b3`。检查后候选路径、目录身份、四个提交/树编号及忽略项干净度均与 §1 相同。材料保留给下一轮核收，未产生可清理的运行现场；待 PM 保存并核对原件、确认不再需要准备副本后，由 verify 定点处理本次目录，不动 PM 副本。

**下一轮开跑条件**：PM 确认最终固定版本与材料清单，指定独立证据接收人和私有位置，绑定本地已在场的镜像、Pi/Node/tmux 及实际 Qwen4 服务、模型和单请求转发；先独立核空容器及零推理收尾，再交一次真实 PM。上述条件未在本轮核实。工作树仅提交报告，不占共享锁、不安装、不运行容器或产品、不联网；本轮完成的是静态准备，不计为真实 PM 通过或发布许可。
