# P577 · install-global-skills apply report

## 结论

- 已按任务书完成 `tasks.md` 1.1–1.4、2.1–2.2 的编写部分，并更新为已勾选；2.3 的 Pi 实际列表/同会话 reload 实测与 3.1 的非作者独立验收保持未勾选。
- 未运行任何产品、测试、安装、升级、真实 Pi、容器、共享锁或额外模型；下列结果全部来自任务书允许的静态命令。行为验证与合并版验收留给独立验证者。
- 代码提交停在 `5c1d23ba` 之后按 V254 三轮返修提交 `bbb45bc6`、`9944c9dd`、`45a74b4a`、`d87a6be6`、`c1d4a0d6`、`d8ed09d5`，并按 12-20 合入前 PM 要求提交 `fafa6b9b`，本报告另笔提交；任务分支仍为本地 `task/P577-install-global-skills-apply`，未推送、未合并。

## 最新预审后的修正

- `team_skill_install_one` 恢复项目 `init` 原行为：3 参数调用仍走原来的 `ln -s "$src" "$dest" 2>/dev/null`；只有全局 `team install` 以第 4 参数 `1` 打开精确目标分支 `ln -sT -- "$src" "$dest"`，并复用同一写入函数，不建立第二套安装器。
- `team_cmd_install` 使用 `team_skill_install_one link "$src" "$dest" 1`；失败时继承真实 `ln` 的错误输出，并由命令层报 `install: link failed ...`，不再隐藏 stderr。
- `gs_manifest` 不再比较目录大小（目录的 `%s` 归一为 `-`），仍比较路径/类型/权限/属主/链接文本与普通文件 sha256；父目录身份继续由 `gs_parent_identity` 单独前后比较。
- 收敛重复检查：`chk_prefix_bundle_flow` 只在恢复后的 A 副本上验证正常 bin 与前缀别名，不再先重复安装两遍；仍保留失败样本在建目标前失败、npm 零调用、恢复后双入口与目标验证。

## V254 返修（C1–C3、W1–W5）

- **C1 恢复凭据**：`references/migration.md` §6 的记录/核对对象加入链接自身身份（`stat -c '%d:%i'` 不跟随目标），撤回必须同时匹配链接文本、`readlink -f` 目标与链接身份；无凭证、同源替换、改指或归属存疑一律保留并报告目标。`upgrade-recipe.sh` 的恢复演练覆盖无凭证保留、完整信息未确认保留、同源替换（旧回执身份不匹配新链接）、改指保留、晚失败在实际 `late_home` 中保留障碍且基线不动、确认创建撤回，以及撤回后由安装前 `base_shared` 加已知外部 `handover` 复核快照，并保留旧直接入口、外部 `handover` 与更新内容。
- **C2 隔离与私有安装**：`upgrade-recipe.sh` 准备段加 `set -e` + `ERR` 明停，复制完整私有包（含 `skills/teamsmith` 全部脚本/`replies.mjs`、`bin/team.mjs`、`install.sh`），验证私有 `npm`/`team` 包装器可执行、内容正确、PATH 首位，`npm i -g`/`team install`/`version --check` 一律走私有命令与私有 HOME/PATH；私有 tmux 终端在首次演练前建立并核对隔离前置，失败即 setup 失败。`task-model-routing.sh` 的 npm 替身写入后核对可执行、内容标记与 PATH 首位才调用，启动配置/记录程序/终端包装器与隔离前置均失败即停；版本自检只在 `upgrade-recipe.sh` 保留一次，`task-model-routing.sh` 删除第二份拼装包；`install-shape.sh` 增加脚本级私有 HOME、npm cache/userconfig，打包/安装不再继承调用方配置。
- **C3 红侧定因**：P577 ⑯a–⑯h 全部改用 `require_step` 准备、`require_holds` 正对照、`require_breaks_match` 指定红因；改坏副本先核 CLI 可执行与变异落地，再只接受指定错因/误写（源检查接受非法源、冲突覆盖、旧入口被删、晚到障碍误报成功等）。`gs_chk_late_obstacle` 先核包装器触发标记、逐次真实 `ln` 调用的参数/次数/障碍 inode、无嵌套写，再判失败；移开障碍重试只新增一个链接，恢复 `-T` 后目录与目录链接两臂都重验。`gs_chk_existing_link` 只接受指向本次目标与预期源的同源误拒诊断，其他非零失败不算预期红因；通用 `check_breaks` 也拒绝 setup/环境类失败充当红。
- **W1 比较对象**：`gs_manifest` 记录根自身与每个条目的链接/文件身份（不跟随链接），并继续比对权限、属主、链接文本、普通文件哈希；`gs_chk_old_entries` 精确排除唯一 `teamsmith.bundle` 行，独立前后比源树（元数据+mtime）与外部直接入口目录，保留手写页字节/模式；`gs_chk_conflict foreign` 改用完整 B 副本并核对诊断报出的实际目标；同源 skip 与二次安装同时核链接身份与共享父目录身份；升级清单读取失败返回非零。
- **W2 帮助验证**：`help-surface.sh` 的分组页在两种语言下复用已渲染文件核清单，命令三入口保留原英文逐字节比较与项目内检查；中文补验仅限 `install` 命令三入口与 `start` 组帮助，不把全部主命令扩成两语言两轮。`install` 的两次真实调用已合并进 `run_probe install` 的同一对调用（唯一目标、两次 rc=0、创建/跳过、项目不变），`check_install_surface` 只保留帮助验证与一处完整拒绝参数的项目/HOME/目标比较；`TEAM_HELP_SURFACE_ONLY` 的 `install` 与 `say` 改为两个独立选择。修掉语言 usage 比较的恒真变量，非项目清单补齐 `help install`。
- **W3 提示与版本检查**：`task-model-routing.sh` 升级提示核“恰好一行”与完整预期行，并在完整输出上核无 `&&`/`install.sh`/旧链式与重复建议（`team install` 只出现一次）；异源 `handover` 先核链接目标与页面真实在指定位置，再核共享链接前后不变。`upgrade-recipe.sh` 同样先证异源 `handover` 的位置并比实际目录/页面；版本自检只在 `upgrade-recipe.sh` 的私有非 Git 包上跑一次，`task-model-routing.sh` 的检出树重复文案断言移除，保留配置、缓存、链接与全部启动分支。
- **W4 私有 HOME/可见页/原安装链接**：`install-shape.sh` 页面夹具补 `description`（含新增未登记页与升级最小包页），`chk_prefix_bundle_flow` 保留 npm 生成的 `bin/team` 相对链接并核对解析到包内 `bin/team.mjs`，不重建链接；`upgrade-recipe.sh` 私有包其余技能页均带 `description`；`task-model-routing.sh` 不再拼第二份私有包。
- **W5 共享父目录**：按 PM 10:34 指示复用既有 `realpath -m --` 用法（不另写逐层解析）：`cmd-init.sh` 的 `team_install_real_parent` 只接受绝对路径并对不存在的尾段按 `realpath -m` 解析，解析失败即报源检查失败；共享父目录直接解析到源 `skills/` 根时输出 `skip`、不建目标也不报新建；落在源树子目录时在创建父目录前报 `source check failed` 拒绝；普通外部父目录别名与既有目标冲突规则不变。`install-shape.sh` 增加 `gs_chk_parent_alias` 的 same/sub/outside 三例（复用 `scratch_tree`、源树元数据与旧入口检查体系）。

## V254 二轮返修（276e14cd）

- **只动四份测试与报告**：相对 `d87a6be6` 仅改 `skills/teamsmith/tests/{install-shape,help-surface,task-model-routing,upgrade-recipe}.sh`（提交 `c1d4a0d6`）与本报告；不再改产品或说明。
- **启动测试的失败即停与隔离（C2 剩余路径）**：`task-model-routing.sh` 增加 `setup_fail`，全局仓库初始化、配置写入与末行 `TEAM_PI_BIN`、`recording-pi` 写入/可执行/内容、`s_new_repo`/`s_brief` 及 heal/adopt/updatecheck 配置均逐项检查；私有 tmux 包装器检查写入、授权、可执行、内容、`PATH` 首位和 `tmux_iso_require`；`npm_stub` 统一校验写入、`chmod`、替换、内容标记与 `PATH` 首位，超时分支共用同一准备并重新产生 `SLEEP30` 替身；updatecheck 的替换缓存写入也检查返回。`upgrade-recipe.sh` 的恢复身份、私有包与终端隔离沿用上一轮。
- **三处确定误判**：`install-shape.sh` 的 `missing|broken)` 改坏字面恢复双分号并保留回读断言；`help-surface.sh` 的英文/中文关键词按语言选一个后只查一次；`upgrade-recipe.sh` 的异源 `handover` 行按四列（名称、类型 `l`、目标、身份）核对。
- **帮助面收缩回原覆盖**：`help-surface.sh` 的普通路由恢复为英文 3N 调用加项目内每命令一次 `--help`（不再对全部主命令做两种语言两轮），中文补验只保留 `install` 三入口与 `start` 组帮助；分组页复用已渲染文件（两种语言覆盖检查仍保留），非项目目录清单补 `help install`，别名恢复为原英文输入；`lang` 参数仍支持 `install` 中文逐字节比较。
- **恢复归属与真实基线（C1 闭合）**：`upgrade-recipe.sh` 从成功创建日志中的 `link` 行、目标与解析路径推导 `receipt_confirmed`，撤回只把它作为确认值；另用完整文本/目标/身份但未确认值 `0` 验证保留，无凭证样本改为空身份加 `0`；晚失败前后比较实际 `late_home` 的障碍与目录树；撤回后的预期改由安装前 `base_shared` 加唯一已知外部 `handover` 行生成，并核对同路径更新内容仍在包页面中。
- **反例定因（C3 剩余）**：`gs_chk_late_obstacle` 记录首轮和重试的真实 `ln` 调用，核对每轮恰好一次、四次调用参数与预期 `-sT --`（或改坏后的 `-s --`）一致、障碍自身 inode 不变；`gs_chk_existing_link` 只把拒绝诊断指向本次目标与预期源的失败算作预期红因，其他非零返回归为未预期失败；⑯d/⑯e 的回读改为检查目标分支原诊断消失且变异块落地，不再只看库中原本已有的 `rm` 字样。
- **原安装链接与缺口（W4）**：`install-shape.sh` 的 `chk_prefix_bundle_flow` 删除复制后重建 `bin/team` 链接的步骤，改为核对副本保留 npm 生成的链接并解析到包内 `bin/team.mjs`；真实完整包、同源坏源和真正项目副本的独立实测仍未完成，报告中明确列为缺口，不把带模拟兄弟页的私有包称作真实完整包。
- **完整提示（W3）**：`task-model-routing.sh` 在完整 `$OUT` 上检查没有 `install.sh`/`&&`/旧链式指令，且 `team install` 只出现一次；保留恰好一行与完整预期行的精确比较，删去只对筛选行重复检查的子串断言；版本自检只在 `upgrade-recipe.sh` 的私有包保留一次，`task-model-routing.sh` 删除第二份拼装包与重复文案断言，同时保留启动配置、缓存、链接不变的断言。

## V254 三轮返修（8c7ae109）

- **只动三处测试与报告**：相对 `da990563` 仅改 `skills/teamsmith/tests/{task-model-routing,help-surface,install-shape}.sh`（提交 `d8ed09d5`）与本报告；未改产品、说明或其他测试。
- **升级提示正例不再被宽匹配误杀**：`task-model-routing.sh` 去掉对完整输出使用 `;\s*(bash|npm)` 的宽匹配（它会命中正确提示行里的 `...registry https://registry.npmjs.org Optional ...` 中 `;` 与 `npm` 前的自然语言分隔），改为检查完整输出没有 `install.sh` 或 `&&` 后接 `bash`/`npm`/`team` 的旧链式；保留完整预期行、恰好一行、`team install` 只一次，并增加具体 `npm i -g teamsmith@` 指令只出现一次的对照。
- **帮助 route 恢复单选能力**：`help-surface.sh` 的组页检查在预生成文件存在时复用 `page_text`；不存在时（如仅 `--select route`）只对所需组页调用 `page <lang> help <group>` 生成并检查退出码，缺失或无命令时保留真实 finding；不生成命令页清单，不改变预生成条件。
- **障碍身份取证时点前移**：`install-shape.sh` 的 `gs_chk_late_obstacle` 包装器在创建障碍后、调用真实 `ln` 前把 `stat -c '%d:%i' "$dest"` 写入既有 `race-done`；安装返回后先核对障碍类型与 inode 仍等于 `race-done` 记录，再继续失败形态、嵌套写和 B 目录检查；删除原来移动障碍后的 inode 比较。

## 12-20 合入前退修（可粘贴升级命令）

- **只改两文件与报告**：提交 `fafa6b9b` 仅改 `skills/teamsmith/scripts/lib/cmd-watch.sh` 的升级提示一行与 `skills/teamsmith/tests/task-model-routing.sh` 的 updatecheck 提示断言，另改本报告；未改版本查询、缓存、启动/运行逻辑、其他测试或说明。
- **提示格式**：升级提示改为一行 `i teamsmith <本地版本> is installed; npm has <线上版本> (this tool never installs itself). Optional first-time shared discovery: team install. Upgrade: npm i -g teamsmith@<线上版本> --registry https://registry.npmjs.org`；首次可选 `team install` 说明放在前面，`npm i -g` 到行尾完整止于原 registry URL，没有尾随文字或标点，也没有串联执行命令或旧脚本。
- **断言替换**：删除逐字复刻整句的 `updatecheck-notice-line-exact`，改为分别断言恰好一条提示、本地/线上版本、不自动安装、首次可选说明及 `team install` 位于命令前、`npm i -g` 到行尾的完整命令后缀逐字相等；保留完整输出无旧脚本、`npm i -g teamsmith@` 只一次、`team install` 只一次、共享链接不变，以及原有缓存、禁用、超时、预览与启动判断覆盖；未执行、eval 或联网尝试提示内容。
- **静态检查**：两文件逐一 `bash -n`、`git diff --check`、`git diff --cached --check` 通过；未运行提示或测试。

## 每步实际改动

### 1.1 全局命令与源检查
- `skills/teamsmith/scripts/team`：保存未解析的 `BASH_SOURCE[0]` 到 `TEAM_INVOKED_SCRIPT`；在加载项目契约前把 `install` 路由到 `team_cmd_install`。
- `skills/teamsmith/scripts/lib/cmd-init.sh`：新增 `team_install_invoked_root`（按字面后缀从调用脚本路径恢复包根，不读 cwd/继承的 `TEAM_SKILL_DIR`）；新增 `team_cmd_install`（空 HOME、无项目也可运行，校验 A 的 `skills/`、`skills/teamsmith`、解析后的 CLI、包根 `package.json`、声明目录及 `SKILL.md` 的物理归属，拒绝缺页/错名/重定向页与 `handover` 等已声明项，不借用项目副本）；复用 `team_skill_inventory`、`team_skill_declared`、`team_skill_own_tree`、`team_skill_install_one`。
- `skills/teamsmith/tests/install-shape.sh`：在既有 `pack` 段加入 `chk_prefix_bundle_flow`（私有 pack 前缀 A 的副本、npm 指向完整 B；A 内日常目录误指 B 时在建目标前失败且不咨询 npm；恢复后正常 bin 与前缀别名均链到 A 的 `skills/`）；在既有 `install` 段加入缺失目录/缺失 `SKILL.md`/错名 `handover`/错名 `teamsmith-worker`/误链目录/误链页面/误链 `teamsmith` 目录/误链 `skills/` 树/误链 CLI/不完整包/项目副本不参与等源检查样本。

### 1.2 精确单链与冲突表
- `cmd-init.sh` 的 `team_cmd_install`：只检查 `~/.agents/skills/teamsmith.bundle`；解析到 A 的链接（绝对或相对）报 `skip`；断链、外源链、普通文件、目录、FIFO 均在写入前拒绝并保留原条目；只创建必要父目录，不触碰旧直接入口或共享父目录。
- `skills/teamsmith/tests/install-shape.sh`：在既有 `install` 段加入 `gs_chk_ok`、`gs_chk_extra`、`gs_chk_ignores_project`、`gs_chk_old_entries`、`gs_chk_conflict`、`gs_chk_existing_link`、`gs_chk_option`：
  - 空 HOME/非项目目录：唯一整包链接、源/目标/结果、二次同源 skip 且逐项不变；
  - 额外未登记有效 Skill 也不改清单并可经整包链接访问；
  - 继承的 `TEAM_*` 与 cwd 旧项目不参与，项目资源逐字节逐权限不变；
  - 旧直接入口、断链、手写 `handover`、无关条目、设置、旧项目资源全部保留，旧项目配置（含 `--config`）未 source（marker 不存在），仅新增 bundle；
  - 冲突名逐形状（file/dir/foreign/broken/fifo）拒绝且保留既有条目，重跑仍拒绝；父目录身份不变；
  - 既有同源链接（绝对/相对）skip 且文本与目录不变；不支持参数 `--target`/`--copy`/`--uninstall`/`--force` 均 exit 2 且不写 HOME。
  - 既有项目安装、直接安装器与未声明页检查未删除、未改语义。

### 1.3 创建前障碍与翻转
- `skills/teamsmith/tests/install-shape.sh` 既有 `install`/`flip` 段内加入 `gs_chk_late_obstacle` 及翻转 ⑯–⑯h：
  - 真实 `ln` 包装器在唯一创建前放入真实目录或指向 B 的目录链接，原参数调用真实 `ln` 与实际退出码；要求非零、不替换、不嵌套写 `skills`、不写 B、不报告 link 行；移开障碍重试成功；
  - 在临时副本上把精确建链改成 `ln -s -- "$src" "$dest"`，目录/目录链接障碍下出现误报成功或嵌套写，判据必须红；恢复精确分支后同一副本重新通过；
  - 同形翻转覆盖 missing/broken、目录/页面误链、软链冲突、既有占用、同源 skip、旧入口保留。

### 1.4 帮助面、清单与 README
- `skills/teamsmith/scripts/strings/commands.tsv`：加入 start 组 `install` 行，沿用 `skills` / `writes-skills` / `none` / `idempotent`，探针 `install`。
- `skills/teamsmith/scripts/strings/help.en.tsv` / `help.zh.tsv`：新增 `cmd.install.*` 说明并在两种语言把 `face.skills` 改为用户/项目技能目录的中性描述。
- `skills/teamsmith/tests/help-surface.sh`：探针配方加 `install`；新增 `check_install_surface`（中英文页面点名 bundle、`skills/`、独立 `handover`；私有 HOME 下唯一链接目标正确、项目不变、重跑 skip 逐项不变、不支持参数 exit 2 无写入）；`fp_face skills` 纳入私有 HOME 的共享目录；脚本顶层固定私有 HOME。
- `README.md`：仅安装与旧卸载段；明确可用 Pi 包无需再执行任何步骤，CLI 路线的 `team install` 不需项目且链接整包 `skills/`（含独立 `handover`），同路径升级无需重复安装；补充 legacy `install.sh --uninstall` 的真实删除范围与禁止拿它撤销 `team install`。

### 2.1 迁移与升级配方
- `skills/teamsmith/references/migration.md` §6：拆分同路径升级与首次共享发现；把旧单日链接/脚本回执改为 `teamsmith.bundle` 目标、包清单与逐名页面比较；补充恢复与创建凭证、skip/晚失败/失去凭证/重定向保留、基线加外部变更复核，以及 Pi 发现顺序与旧入口/过滤/嵌套路径的说明。
- `skills/teamsmith/tests/upgrade-recipe.sh`：新增文档字面与 legacy 卸载范围检查、首次采用后 bundle 目标/清单哈希/同路径更新/重跑 skip、`team version --check` 在无 Git 包与异源 `handover` 下的路径/磁盘/会话结果且无 copy/install.sh 建议、共享链接前后不变；保留原有迁移/模板/回滚样本。
- `README.md` legacy 卸载段与 §6 的 `install.sh --uninstall` 范围一致（真实目录、同名链接、`pi-team` 别名），且不得用于撤销 `team install`。

### 2.2 升级提示与版本自检
- `cmd-watch.sh` 的升级提示改为 npm 命令加可选首次 `team install`，不再串联 `install.sh`，不再要求重复安装。
- `cmd-update.sh` 的 `version --check` 删除 `安装方式`/copy 安装判断与 `install.sh` 建议，仅保留磁盘版本、SKILL/CHANGELOG、指纹、最近改动、skill 目录（Git 树时保留 `skill 仓库`）及会话自检。
- `skills/teamsmith/tests/task-model-routing.sh` 更新 `updatecheck` 文案断言并在版本自检与首次 `up` 提示处加入异源 `handover` 与共享链接 unchanged 快照；原有缓存、其他版本、opt-out、预览、启动结果测试未改逻辑。

## 验证替换与原样本保留

- 没有新增常驻测试段：最终把 P577 样本并入既有 `install-shape.sh` 的 `install`、`pack`、`flip` 段，取消独立的 `globalskills` 选段；`help-surface.sh` 复用原有 `claims` 探针体系与词表。
- 原有 `install-shape.sh`/`help-surface.sh`/`upgrade-recipe.sh`/`task-model-routing.sh` 样本全部保留；未改 `bin/team.mjs`、`install.sh`、项目安装选项、设置或 Pi 逻辑；未增加产品测试分支。
- 新测试均使用私有 HOME（`help-surface` 顶层私有 HOME；`install-shape` 顶层私有 HOME + 每个 `gs_*` 临时 HOME + 私有 npm cache/userconfig；`upgrade-recipe`/`task-model-routing` 既有私有 HOME），不指向真实安装。
- 提交拆分：
  - `5f290941` CLI/清单/帮助源码
  - `e0d4f16f` 文档与升级提示
  - `33e3ecda` install-shape/help-surface 测试
  - `76d0613d` upgrade-recipe/task-model-routing 测试
  - `df096fc0` 移除新增吞错、清理测试辅助
  - `5c1d23ba` 恢复项目 init 原写入行为、精确目标仅限全局入口、修正目录大小比较并收敛前缀重复检查
  - `bbb45bc6` V254：恢复身份指引、共享父目录解析与 `realpath -m` 复用、升级提示分隔符
  - `9944c9dd` V254：私有 HOME/安装包隔离、帮助双语言与合并调用、红侧定因、W1/W5 夹具
  - `45a74b4a` V254：版本检查私有包补齐 `bin`/`install.sh`
  - `d87a6be6` V254 报告：记录首轮返修与静态证据
  - `c1d4a0d6` V254 二轮：四份测试失败即停、收缩帮助重复调用、恢复归属真实基线与反例定因
  - `d8ed09d5` V254 三轮：升级提示宽匹配、route 单选组页与障碍身份取证时点
  - `fafa6b9b` 12-20 退修：把可复制的 npm 升级命令移到提示行尾
  - 本报告另笔提交（见 `git log`）

## 静态验收命令与结果

以下命令在任务工作树内执行；环境 `OPENSPEC_TELEMETRY=0`，使用 `/usr/local/bin/node "$HOME/.bun/bin/openspec"`：

- `openspec list --json`：`install-global-skills` 为 `completedTasks=6, totalTasks=8, status="in-progress"`（2.3、3.1 留空）。
- `openspec status --change install-global-skills --json`：`isPlanningComplete=true`，`isComplete=true`；四份工件均为 `done`。
- `openspec instructions apply --change install-global-skills --json`：`progress={"total":8,"complete":6,"remaining":2}`，`state="ready"`。
- `openspec validate install-global-skills --type change --strict --no-interactive`：输出 `Change 'install-global-skills' is valid`，rc=0。
- 改过的 Shell 文件逐份 `bash -n`（`scripts/team`、`cmd-init.sh`、`cmd-update.sh`、`cmd-watch.sh`、`help-surface.sh`、`install-shape.sh`、`task-model-routing.sh`、`upgrade-recipe.sh`）：全部通过。
- `git diff --check 07331be4` 与工作树 `git diff --check`：通过，无输出。
- 暂存/基线范围：基线 `07331be4`，相对基线改动 13 个既有文件加 `tasks.md`（含本报告；见 `git diff --stat`）；二轮相对 `d87a6be6` 只改四份测试与报告；无越界文件（未改 P576 区域、未改 `bin/`、`install.sh`、设置/Pi 逻辑）。
- 报告中不写私人路径或身份；对新增行做静态隐私扫描（个人目录前缀、用户名、常见凭据形式）零命中。
- 嵌入式 Python 测试片段按任务书只做静态计数、不执行也不编译：`install-shape.sh` 29、`help-surface.sh` 3、`task-model-routing.sh` 1、`upgrade-recipe.sh` 0，合计 33 段（基线 24 段；净增 9 段，已合并 ⑯a/⑯b 的重复改坏块；本轮未增减 Python 块）。此前“34 段且 py_compile”记录按实际静态计数与任务书更正。
- 二轮静态检查：四份测试 `bash -n` 全部通过；`git diff --check` 通过；OpenSpec list/status/instructions/validate 输出与上节相同（6/8、四项 done、ready、valid）。
- 三轮静态检查：三份改动测试 `bash -n` 全部通过；`git diff --check` 通过；相对 `da990563` 只改三份测试与报告。
- 12-20 退修静态检查：`cmd-watch.sh` 与 `task-model-routing.sh` 逐一 `bash -n` 通过；`git diff --check`、`git diff --cached --check` 通过；相对 `a4c0522f` 只改两文件与报告。

## 未验项与后续核对点

- **2.3 未完成（留空）**：未用现有私有包和 Pi 实际列表做发现对比，未记录同会话 reload 对内容变化、新名称、缺页和过滤的实际证据；独立验证需在 Pi 1.10.0 等真实环境核对每名页面文件/来源与清单，而不只看名称或数量。
- **3.1 未完成（留空）**：需非作者在独立干净私有根对候选与合并版本验证；需运行完整门禁或指定选段（`install-shape.sh` 全量或相关 `install`/`pack`/`flip`、`help-surface.sh`、`upgrade-recipe.sh`、`task-model-routing.sh` 的 updatecheck、smoke 等），并检查旧 `install.sh` 在含外源链接的一次性目标上的行为、项目 setup 与原脚本行为未回归。
- 本次未运行任何新测试或原测试；因此新样本本身尚未被机器执行验证，包括真实 `ln` 包装器、私有 pack 前缀别名、私有 HOME 下无私家写入、更新提示完整输出、以及 `team_skill_install_one` 第 4 参数行为。独立验证者若发现样本夹具或断言问题，应记录首因后再定点修。
- **真实完整包与真正项目副本仍有明确缺口**：`upgrade-recipe.sh` 用的私有包虽复制了 `skills/teamsmith` 全部脚本和 `bin`/`install.sh`，其余四个兄弟技能页和 `package.json` 是带 `description` 的模拟内容，不是 npm 真实安装出来的完整包，不能把该预览称作真实完整包实测；`task-model-routing.sh` 的 `up` 启动检查走检出树 CLI，不是包外安装后的命令。同源坏源、真正项目副本的拒绝，以及真实完整包的安装/升级/发现行为，留给非作者独立验收。
- 未执行任何安装、升级、真实 Pi、容器、共享锁或额外模型调用；未触碰在用安装或项目，未推送、未合并，也未改动运行中的 Pulse 或设置。
