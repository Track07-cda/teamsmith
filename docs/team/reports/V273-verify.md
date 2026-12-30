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

## 6. 07:17 续交：三阶段可执行材料已固定，未运行

**同一问的执行材料已就绪，当前只交静态证据。** `82e7c7f63` 的草案和固定源码未改。候选检查仍为 `579ade5f5` / `efd8733b`、目录身份 `61:494117584:700:1000`，`git status --porcelain --ignored` 无输出。新私有根身份 `61:494157241:700:1000`，位置另交 PM，原草案和 PM 副本不清理。

| 核对 | 命令与结果 |
|---|---|
| 旧方法可追溯 | `sha256sum` 核原 D329 清单 `fb76ee0f2b76bbc2362e1e8db0241a040927e269c13f8022cce4fe9f5f296f4f`；`sha256sum -c` 仅核八个复用脚本，八件 `OK`。旧 `source.json` 只提取镜像 ID，与 07:17 指定值相同；未取旧项目、包、提示、绑定文件或运行原件。 |
| 只从固定源码取产品 | 117 件逐项自候选 `git cat-file blob` 导出，逐件重核路径、文件模式、长度、SHA-256 和 Git 对象，无符号链接或多余文件。`installed.tsv` 摘要 `a753f9ffaa7be224ba1bb5b2bf701121079a0bf18f8eccaef72a969a65cae176`。不含真实 Git 历史、仓库设置、规格、验收材料或维护测试。没有安装或生成发布包。 |
| 新材料固定 | 私有根 `sha256sum --quiet -c SHA256SUMS`：139 条、rc=0；清单摘要 `af9a84e583cc45e6d7dfbc46a1589306a155c339663c9953b05453b671b9f3ac`。`bash -n` 两份 rc=0；Python 仅解析并编译语法，10 份文件和 15 段嵌入程序 rc=0，未执行。原六件草案清单仍为 §5 摘要。 |

**与旧方法的必要差异。** 保留原 11 个挂载位置和内外核对、同一容器身份、零推理检测、实际转发对应及退出记录。换成新生成的空白项目和 117 件只读源码，不复制真实检出。只核路由、接口和监听，不主动尝试对外连接。`relay.py` 外侧锁在收到同一合成输入后只允许获得一次转发机会；未放行、并发、重复、其他模型或地址均不能获取第二次机会，认证字段不进记录。`host_driver.py` 取 `up --print` 最后实际启动参数，不以整份提示原文猜测；用真实启动记录、进程身份、唯一私有窗口、会话和加载登记交叉核对。`verify_saved.py` 的新副本补上真实用户输入允许字符串的格式及实际模型/提供方核对；旧草案未覆盖。回复控制行和字节判据沿用候选 `reply-capture.mjs:120–153,162–164,221–230` 与 `replies.mjs:383–411,684–722`，按号读对照实际会话、来源、槽位和正文原件。`DRAFT-CHANGES.tsv` 记录新旧行范围，摘要 `302a4f40142172fa6e8145933689ac3bf1a473448c2f52b35fee0961d2ff4708`。

从 verify 原工作树逐阶段启动，每条需 PM 分别放行，后台完成后再收取。`D` 是私信交接的新根，`SUM` 是上表已核清单摘要。这是下一轮命令，**本轮均未执行**：

```bash
bash "$D/launch.sh" off "$SUM"     # 实际空环境无通道；停下交收
bash "$D/launch.sh" active "$SUM"  # 同一容器，仅启停通道；零推理后停下交收
bash "$D/launch.sh" run "$SUM"     # 同一容器再核后，启动新 PM，只提交一次，然后确认退出
```

**还缺实际证据，不缺静态材料。** 尚未验证镜像实际内容、Pi/Node 入口和工具版本、有效隔离、绑定的 Qwen4 能否响应、窗口就绪、保存和退出。未检查容器、宿主服务或设备，未读取私有绑定，未启动产品、通道或推理，未改主检出。外部运行证据由独立验证人保管、PM 容器外核收；首错停止，保留原件，不补发、不替换服务。材料可供核收，不作发布通过依据。

## 7. 07:32 续交：断网空容器核对通过，容器已停止

**0.5.2 的独立空容器符合本轮隔离要求。** 执行一次 `bash "$D/launch.sh" off "$SUM"`，实际 `team_bg_wait V273-off` 为 `exit=0 after 12.0s`。此时间为后台工具汇报的本次任务时长，不是单项容器检查耗时。没有开通模型路径，没有启动 Pi 或发出测试请求，未授权 `active` 或 `run`。

| 结果 | 独立复核的原件 |
|---|---|
| 固定候选及材料未变 | 前、后核候选身份 `61:494117584:700:1000`、`579ade5f5` / `efd8733b`、`git status --porcelain --ignored` 无输出。材料 `sha256sum --quiet -c SHA256SUMS` 139 项均匹配，运行前无 `state` 或 `attempt-off`。 |
| 同一指定镜像，11 处实际挂载 | 前后及结束三份 `inspect.full.*.json` 对应容器 `4ab48fe00aa6`、镜像 `81b6caa977d046d202115178751b059ccd1696b4fa188084bb5287a63fc5466c`。逐项比对源目录、容器路径、bind 类型与读写标志：5 处只读、6 处只供本次合成项目和临时状态写入；容器内挂载表一致，根目录只读、非特权，重启次数 0。`off-inner.out` 的 117 个产品路径、字节和模式无差异、无多余或缺失。 |
| 只见本次项目、空工具环境和两个检查进程 | `off-inner.out` 20/20：容器账号 UID/GID 1000；只见 PID 1 等待进程和 PID 2 检查程序，均为 Python；没有 Pi 或 tmux 进程。Git 仓库与其合成工作目录干净、无远端和外部对象。8 处不应存在的路径确认为无，`/root` 下 4 处只证实本账号不能访问，不推断其中没有文件。Pi、Node、tmux 等只核入口存在；`1.10.0` 是镜像文件标记，不是实跑 Pi 的版本。 |
| 断网，无模型通道或业务请求 | 实际网络模式为 `none`，容器内只见 `lo`，没有对外路由；TCP、UDP、Unix 套接字表均无记录，模型目录为空且无 socket。`modelsock-pre-count.txt` 为 0，无内外转发日志、无 `active` 或 `run` 尝试记录。此步未测服务可用性；没有访问私有服务绑定。 |
| 正常停止并保留 | `container-stop-steps-off.json` 的停止命令和两次检查均 rc=0，运行状态、PID、退出码为 `false 0 0`。停止后两份完整检查记录逐字节相同；`custody.json` 确认未补停，容器保留供下一轮重新核验。 |

36 份运行原件和 7 份状态记录按本次运行单列。`OFF-RECEIPTS.sha256` 共 43 项，`sha256sum --quiet -c` 返回 0，清单摘要 `179b8d0e1769bf312f57c57cd1a05b20db76a97b529d32a0ae172da4b5c4cc02`。原件位置及读回方法另交 PM。本轮未清理、未推送、未发布。下一轮若获授权，只对同一容器核模型通道启停和零推理，不把本轮通过当作真实 PM 答复保存通过。

## 8. 07:34 续交：修正后续检查误拒本轮目录的问题，未运行

原 `launch.sh:616` 创建 `v273-seed-git`，`seed_git_distrobox.py:10` 也要求这个前缀；原 `launch.sh:685` 却用 `v253-seed-git` 校验后两步的目录。用本轮 `state/G_SEED` 和断网检查的留存记录核实：目录实际身份 `61:494190739:700:1000` 与两处保存值一致，旧式匹配拒绝该真实目录，新式匹配接受。这是后两步共用测试程序的问题，不是候选产品缺陷，不影响已完成的断网检查。

只在原私有根新增 `launch-next.sh`。`diff -U0` 返回 1、只显示第 685 行 `v253-seed-git` → `v273-seed-git`；反向替换后逐字节等于原文件。新脚本和创建脚本的同类路径引用均为 `v273`，`bash -n` rc=0。新文件 SHA-256 为 `a3d15a9cec12e203ea1e3c9aab397c1bc79b5c923784a42ce7cf1fdb4c3fef62`。原启动文件、139 项材料及 43 项断网原件的清单未改，前后 `sha256sum --quiet -c` 均 rc=0。未运行新脚本或任何阶段、未访问容器、服务或绑定。

后续只有获得该阶段授权后，才从原工作树先核私有根和 Git 身份、原材料清单与断网留存，再独立核新脚本：`printf '%s  %s\n' "$NEXT_SUM" "$D/launch-next.sh" | sha256sum -c -`，`NEXT_SUM` 固定为上段摘要。仅把该阶段调用的文件换为 `launch-next.sh`，第二个参数仍是原清单摘要；不重跑 `off`，不改容器身份。`active` 通过也不自动启动 `run`。

## 9. 07:36 续交：仅开启和关闭模型通道，零请求，容器已停止

**同一容器的通道启停通过，实际请求、转发、拒绝均为 0。** 按 07:36 固定命令只执行一次 `bash "$D/launch-next.sh" active "$SUM"`；`team_bg_wait V273-active` 为 `exit=0 after 38.9s`。这不是模型响应或真实 PM 保存验收。没有启动 Pi、推理或 `run`。

| 独立核对 | 原件和实际结果 |
|---|---|
| 同一镜像、容器与挂载 | `inspect.full.after-start.json`、`inspect.full.post-active.json`、两份收尾检查与断网阶段原件逐项核对：容器 `4ab48fe00aa6`、原指定镜像与 11 个绑定挂载及读写标志相同。此次运行中开启通道前后容器主进程身份相同。主机临时目录和合成 Git 目录身份仍与断网阶段保存值相符。 |
| 只有授权通道出现 | `off-pre-relay.out`、`active-inner.out` 分别 20/20。两次都只见回环网络、无对外路由，117 件产品文件无差异；容器内进程由 2 增为 3，只增加了本次的内侧转发进程。模型目录和监听从 0 变为 1；结束后另在宿主侧核模型目录恢复为空，未看到其他目录或运行中的 Pi 会话。 |
| 零请求、零尝试 | `inner-events.jsonl` 与宿主侧 `connections.jsonl` 各仅有开始监听和停止两条，无请求、拒绝或中止。宿主转发目录没有请求或响应文件；`verify-relay-zero.json` 的完成请求、内外拒绝、配对和上游连接核对数量全为 0。这只能证明本轮没有发出请求，不能证明服务能响应。 |
| 两端退出，容器保留 | `relay-original-exit-codes.json` 为 0、0，内外记录均无未结束线程，宿主套接字已移除且 `host-process-gone.txt` 为 `true`。独立读回首次误把该布尔值写为 `gone`，对照 `launch-next.sh:160–170` 修正读法，只复查原件，未重跑。容器停止和检查均 rc=0，两份收尾检查相同，状态为 `false 0 0`，未补停。 |

`ACTIVE-RECEIPTS.sha256` 共 58 项（含外侧原件清单及完成记录），从原私有根 `sha256sum --quiet -c` 返回 0，摘要 `f78f4d93c3d43a53c4aec97e5f10b9c4e90c6c394f7671195b928d6499ab6d60`。`HOST-ACTIVE-RECEIPTS.sha256` 另列宿主侧两份原件，摘要 `af742a09cc7bf8a4a2346e932e6d993f8784d87c1b9d7272a5ac521a339eb3e3`；内侧日志副本与本轮原件摘要一致。原 139 件材料和 43 件断网原件仍校验通过，固定候选身份、提交、树与干净度不变。留存位置交 PM 私下核收，无清理、无推送。下一轮若获授权，才在同一容器发唯一一条真实测试请求。
