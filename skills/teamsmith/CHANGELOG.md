# teamsmith 变更史（旧名 pi-team）

> 版本号单一来源：`scripts/lib/common.sh` 的 `TEAM_VERSION`（`SKILL.md` 的 `metadata.version` 必须一致，
> `team version --check` 会检查）。**更新怎么拿到**：`scripts/**` 每次调用现读盘（零操作）；
> `SKILL.md`/`references/**`/`templates/**`/`extension/**` 在 Pi 里输入 `/reload`（或 `/pi-team-reload`）即生效；
> 判断自己是不是旧的：`team version --check`（按 PM 启动时刻与 skill 文件时间推导）。

## v0.5.2

- **全局安装**：用 npm 全局安装 Teamsmith 后，可运行 `team install` 一次链接四个团队技能和独立的 `handover`。Pi 已提供所需技能时无需再装。安装位置有冲突时保留原有内容。
- **同路径升级**：通过 `team install` 链接的包在原路径升级后，重新加载 Pi 即可发现新增技能，无需逐个补装。若有同名入口或筛选规则，请核对 Pi 实际使用的文件。
- **普通任务**：新项目默认使用 OpenSpec。首次运行 `team init` 或直接用 `team bootstrap` 建立项目时，可加 `--workflow brief`，按任务书和决定记录开展工作，无需安装 OpenSpec。仍须由非实施者独立验收，合入后由原验收人复核。
- **首次设置**：创建配置需要 `flock`。工作流程保存在 `.pi/team/config.json`，已有项目不切换流程。
- **Magic Context**：新项目推荐使用，未安装时可按项目记录接手。普通升级保留旧设置，未指定或留空的旧项目仍要求安装。另行授权执行 `team init --force` 会重建整份配置，改用新模板的推荐值。

## v0.5.1

- **项目验收排队**：普通 `team review` 只在同一 Git 仓库内排队，同仓多个工作树共用一条队列，不同项目互不等待；Teamsmith 自己的大型测试仍互斥。排队等待时间不计入执行时限。
- **四个入口与分工**：指引按职责分为四份：`teamsmith`（PM 日常）、`teamsmith-worker`（执行当前任务）、`teamsmith-config`（已有项目设置）、`teamsmith-init`（首次组建）。PM 不在任何分支或工作树制作产品改动，审阅时也不再顺手改代码。已有项目不会自动换成这四份指引，采用前按[迁移说明](references/migration.md#adopting-the-updated-role-pages-in-an-existing-project)主动刷新。
- **开发分支合并授权**：实施授权默认涵盖把已独立验收、范围明确且无未决风险的改动合入只作日常开发集成的目标分支，不必每次请示；按目标实际用途判断，不看分支名。推送、创建或合并 PR/MR、发布和生产操作仍各按原授权；检查通过不等于已授权或已完成。
- **普通安装包**：npm 安装不再携带 Teamsmith 的维护测试与性能套件，只保留临时目录清理入口；`team review` 仍运行项目自己的验收命令。维护测试改从与安装版本相同的源码检出运行；依赖已安装测试文件的旧项目需按[迁移说明](references/migration.md#5a-moving-teamsmith-maintenance-calls-to-matching-source)调整，Teamsmith 不代改项目配置。
- **临时目录清理**：清理按调用项目自己的配置与记录目录判断，只回收有归属证据、确认未占用且符合条件的临时目录，归属不明的只报告不删除。整机 tmux 清理只在同版本维护源码中显式运行，普通安装会拒绝该选项。
- **合并后补交记录**：只列出待核对的记录和删除标记，不再给出覆盖替换或删除命令；由获授权人员核对实际差异与本地改动，只补批准的内容。
- **关键回复**：整轮工作正常结束后，每条带标记且独立完成的答复各自最多尝试保存一次，之后的提醒或工具调用不会让它被覆盖或遗漏；带工具调用的消息、普通进度和未标记答复不发布，整轮被取消时不保存。

现有项目不会由 Teamsmith 主动升级。

## v0.5.0 · 发布候选

- **新项目设置**：可用 Pi 已保存的默认模型为项目负责人和三种任务类型设置模型：常规、分析、复验。也可分别指定负责人模型和各类任务的模型。
- **任务标签**：在项目设置中管理标签和权重；在看板按标签筛选任务，或按任务的标签总权重排序。新项目自带八个常用标签，不会自动给任务贴标签。旧项目可在项目设置中主动添加常用标签，只补缺少的名称，不覆盖现有设置。
- **Pulse 提醒**：待办数量不变，新一轮独立验收的结果也能提醒项目负责人。需要处理的任务按标签总权重从高到低排列。
- **代理状态**：分别显示代理是否正在处理工作、会话是否打开。后台作业单独显示，不与会话忙闲混为一项。
- **待办计数**：只统计任务表中的任务，不计入看板上其他表格的条目。

此版本尚未对外发布。现有项目不会由 Teamsmith 主动升级。

## v0.4.8（2026-11-23）

PM 在已授权范围内自行推进；Pulse 项目设置和消息页更容易使用；测试减少重复工作。

- 默认 `AGENTS.md` 明确 PM 可自行查证、派工、返修和安排独立复核，不为小事反复请示。只要求方案时不实施；现有合并、发布和生产操作授权要求不变。
- Pulse 项目设置优先显示常用项，名称与说明改用用户能直接理解的用语。消息页显示延后队列的受阻数量、原因和最近发现时间，普通待发消息不误报。
- `team board add` 帮助补上必填标题；复验记录区分检查未启动、确实排队超时和检查执行后失败。
- 配置、帮助、粘贴、模型参数和关键回复等检查减少重复准备、执行或等待；两份提醒测试会清理默认临时文件，保留明确指定的记录。没有新的整套耗时读数。

升级：`npm i -g teamsmith@0.4.8`。已有项目的 `AGENTS.md` 不会自动刷新；采用新规则前按 [现有项目刷新说明](references/migration.md#1b-the-agents-managed-block-what-an-explicit-refresh-does-and-what-it-does-not) 操作。

## v0.4.7（2026-11-13）

PM 可以用自然语言创建提醒，到点后继续处理；通知、关键回复与只读诊断完成一轮修复。

### 提醒

- PM 可通过 `team_remind` 创建、查看和取消提醒；到点后由巡检送入会话并触发新的模型回合。
- 周期检查由 PM 在醒后自行续排；同一 key 在前一条确认后释放，新提醒使用新的 ID。停止指令会取消尚未到点的提醒。
- PM 或巡检停止后，到点未处理的提醒会恢复投递。待命期间仍允许提醒叫醒；确认进入会话后才退出待命，失败或结果未知不会提前退出。
- `team init` 生成的配置可直接加载提醒工具；配置不匹配会在 `team doctor` 显示具体原因。`team paths` 显示 `flock_runner`，缺失、不可执行或文件系统不支持锁时明确失败，不无锁写入。

### 通知与关键回复

- 后台作业按发起会话归属，即使在独立检出执行也不会丢失；新的最终交付提交会再次叫醒 PM，同一提交的重复通知仍合并。
- PM 收不到新通知时，按看板、报告和提交记录核对实际状态，不把旧提交或合并通知当成未完成。
- 关键回复时间统一按本地时区显示；修改模型配置不再停止捕获；内部诊断只写日志，不再出现在 Pi 会话中。

### 流程与诊断

- OpenSpec 验证与归档由非实现者席位执行，PM 负责审阅、合并与关闭；合并后由同一验证者复核最终提交。
- `team doctor` 只读检查不再创建调用方指定的临时目录。

升级方式：`npm i -g teamsmith@0.4.7`，重启 PM。

## v0.4.6（2026-11-06）

提醒到点会真的叫醒 PM；`team say` 插在对方下一次调用模型之前；详情页不再拒绝项目内的软链。

- **提醒**：`team remind add 20m "…"` 到点后由巡检送入 PM 会话。待命期间照样叫；只有确认消息进了会话才退出待命，且一次只退一次。送达失败不自动重发，记成「未知」由人确认（`team remind resolve <批次> --ack-unknown`）。PM 正忙时消息会等它这一轮结束，可能超过 60 秒确认窗而先记成「未知」，迟到的回执会补正。
- **待命开关**：不再单独一个文件，读写与提醒同一份状态、同一把锁；旧标记用 `team standby migrate` 一次性并入，原因与时间保留，重复执行不再写。
- **指令投递**：`team say` 改用 `steer`，插在对方下一次调用模型之前；通知与巡检唤醒保持原节奏。只能在两次工具调用之间落地，对方正卡在长工具调用里仍要等它返回。
- **详情页**：按落点判软链——项目根内正常打开（含跨 change、指向 archive 的别名），项目根外、FIFO、设备仍拒绝并点名。
- 提示词统一为「长命令后台跑，不要在回合内等」；状态目录按项目解析，显式指定别的项目的状态根会被拒绝。

升级方式：`npm i -g teamsmith@0.4.6`，重启 PM。

## v0.4.5（2026-11-05）

修复编号回复页始终不增长。

- 捕获在发布前要确认"这条落盘的消息就是我刚写的那条"。原按消息逐字节比较；装了会在回复开头加 `§N§` 标签的扩展（例如 magic-context）时，落盘消息必然与捕获时不同，判定失败，待发布条目被静默丢弃。
- 现在只比较回复正文，忽略行首标签与结尾空白；消息 id 本身已经指明是哪条。
- 判定被跳过时不再无声：原因写入 `.pi/team/state/reply-capture/diagnostics.log`。
- 已被卡住的待发布回复会在下一个回合结束时补发。

升级方式：`npm i -g teamsmith@0.4.5`，重启 PM。

## v0.4.4（2026-11-05）

修复编号回复页始终不增长：捕获认不出自己那条消息，于是永远停在“待发布”。

- 判定一条回复是否就是刚产出的那条时，原先要求消息逐字节相同。装了第二个会改写回复的扩展（例如在回复开头加时间标签的 magic-context）时，落盘的消息与捕获时的消息必然差一点点，判定失败，待发布条目被静默丢弃。
- 现在按回复正文比较，忽略行首那种 `§N§` 标签；条目本身已由消息 id 指定，逐字节相等并不会带来额外保护。

升级方式：`npm i -g teamsmith@0.4.4`，重启 PM。已被卡住的待发布回复会在下一个回合结束时补发。

## v0.4.3（2026-11-05）

让"回复没进编号回复页"这件事留下可查的原因。

- 扩展的诊断行不再只写 stderr（TUI 里看不见）：同时追加到 `.pi/team/state/reply-capture/diagnostics.log`，超过 256 KB 保留最近 400 行。
- 收束时若判定当前会话不合格，会记一条 `ineligible-at-turn`，不再无声丢弃待发布的条目。

行为未变，只是把失败原因写下来。

## v0.4.2（2026-11-05）

修复续用旧会话的 PM 无法捕获关键回复：会话文件被过度严格的权限判据拒绝注册。

- 目录与文件的检查不再看组可写、他人可写、硬链接数：那是为“别的用户替换我的文件”设计的，而这是本地单用户工具。标准布局（775 目录、664 文件）不再被判不安全。
- 保留真正防事故的检查：路径规范化、必须是主检出、tmux 会话/窗口与进程证据、启动凭证、不跟随符号链接、属主必须是运行者本人、写入用 `flock` 加原子替换。

升级方式：`npm i -g teamsmith@0.4.2`，在 Pi 中 `/reload` 或重启 PM。无需修改任何目录或文件权限。

## v0.4.1（2026-11-05）

修复 0.4.0 的一处功能失效：关键回复在组可写的项目目录下从不注册。

- 目录安全检查原先拒绝任何“组可写且无 sticky 位”的祖先目录。个人项目常见的 775 布局（组就是本人）因此被判不安全，`[[team-reply]]` 标记不会被剥离、也不会进编号回复。
- 现在只拒绝“他人可写”，以及“组可写但该组不在本进程的有效组内”；sticky 位仍然放行。
- `team doctor` 的“关键回复运行”在未注册时给出目录与原因，不再只显示 `unknown`。

升级方式：在 Pi 中执行 `/reload`，或运行 `npm i -g teamsmith@0.4.1`。无需修改目录权限。

## v0.4.0（2026-11-04）

升级方式：在 Pi 中执行 `/reload`，或运行 `npm i -g teamsmith@0.4.0`。无配置迁移。

### 行为变更

- `team say` 默认直接投递到目标窗口，失败时才进队列。`--now` 已移除，传入该参数会报错并提示替代用法。
- 关键回复：在回答末行写 `[[team-reply]]`（可带标题），由扩展捕获为编号回复；`team reply post` 仅用于手工补录。该标记在流式输出中短暂可见，最终正文、后续对话、回复页与历史中均不包含。

### 初始化

- `team init` 只替换 Teamsmith 标记之间的内容，标记外保持不变，包括项目规则、CRLF 与文件末尾换行；标记不明确时报错退出，不做猜测性修改。
- 会话名与席位名单优先读取项目已有配置，不再回落到目录名与默认名单。

### 文档体积

- PM 启动时读取的三份说明合计减少 16%；`SKILL.md` 334 → 251 行；AGENTS 托管段 167 → 112 行。
- 删除内容为重复表述、失效的文件引用与与实现不符的描述；规则集合未变。

### 新增

- `team remind add|list|show|cancel`：支持绝对时间与 `30s`/`5m`/`2h` 相对写法，可为提醒设置去重键。本版本不投递，不会自动唤醒。
- 项目状态由命令行、巡检与 Pi 共用一份记录与一把锁；记录损坏或锁不可用时直接报错。

### 测试与工具链

- CI 使用当前最新 Pi 版本，不再钉住旧版本。
- 修正五处测试缺陷：数字 UID 下误判为失败、面板把临时窗口计入基线、滚动判定早于输入完成、隔离检查范围过宽、段落之间残留工作目录。
- OpenSpec 升级至 1.16；仓库规格校验暂未启用 strict 模式，原因与清理计划见 `docs/team/reviews/release-0.4.0-prep.md`。

## v0.3.4（2026-10-26）

补丁版：**没有破坏性配置迁移、没有新依赖**。这一版主要修通知可靠性，以及三处会让使用者误判状态的缺陷。

### 安装面：npm 不再遮蔽系统命令

- **`package.json` 的 `bin` 只剩 `team`**：0.3.2 曾把 `pkill` / `killall` / `pgrep` / `pidof` 也列进 `bin`，
  想让 npm 安装的人也有信号闸门；代价是 `npm i -g` 在用户的全局 `prefix/bin` 里建了这四个链接 ——
  **Teamsmith 之外的普通终端**敲 `pgrep -f …` 或 `pkill …` 也会落进闸门并以 64 退出。
  现在这四条全局链接撤掉：安装后 `prefix/bin` 里只有 `team`，普通 shell 解析到系统的同名可执行文件。
- **闸门本身没变，也没有变弱**：四个 shim 文件仍随包发布（`files` 仍含 `skills/`），PM / worker 窗口的启动命令
  照旧由 `team_tmux_shim_exports` 把 `scripts/shim` 放到 `PATH` 最前，所以**窗口里**这四个名字仍然是闸门。
  安装面夹具（`tests/install-shape.sh`）现在正向钉住「`prefix/bin` 只有 `team`、普通 shell 不遮蔽、包内 shim 仍在、
  窗口前缀解析回包内 shim」，并用一个翻转（把四个名字加回 `bin`）证明这条判据会红。
- **升级**：`npm i -g teamsmith@<新版>` 会把旧版留下的四条链接删掉（npm 11 实测：装完 `prefix/bin` 只剩 `team`）；
  用 Git 检出或 `install.sh` 的人本来就没有这些链接，无需动作。

### 通知与交付

- **通知不再依赖一次敲门是否成功**：每次回合结算同时给 PM 的收件箱写一条指针行，包含任务、状态、
  `knock=` 结果和 `see=` 明细位置；发送者自己的记录保持原样，同一条通知只计一次待办。即使 PM 窗口当时
  不在或暂时不能接收键入，通知仍留在 PM 会读的地方。
- **没有叫醒 PM 的原因可以追查**：新增项目内的 `state/notify-knock.log`，记录挂起、去重、窗口不可用、
  指针写失败等结果；`team digest` 会显示「未敲门 N 条（按原因分类）」以及最近一次指针失败。
  这些行只展示事实，不会因此把 PM 反复叫醒。
- **完成消息保存全文**：收件箱和 `state/notify.log` 不再只保留前 150 字。只有预览会截断，并标明
  `truncated=preview:<显示>/<原文>B full=<位置>`；硬上限 64 KiB 只用于防畸形输出，超限时具名且不伪造全文位置。
- **待 PM 回答的问题可以计数**：完成消息末尾 400 字内出现闭集的「请裁决 / 待你确认 / 需要你回答」等标记时，
  记录 `asks=<n>`，由 `team digest` 汇总，避免问题藏在交付消息末尾而被忽略。
- `TEAM_INBOX_MAX_CHARS` 现在表示**预览长度**，不再截断持久记录；配置 schema、模板、说明和中英文面板标签已同步。

### 状态与诊断修复

- **PM 窗口创建失败不再假报成功**：`team up` 在 tmux 创建窗口失败时返回非零、保留 tmux 诊断并点名失败目标，
  不再打印「✓ 创建 PM 窗口」后继续按窗口存在处理。成功路径不变。
- **容器中的进程身份读取不再污染正常输出**：`/proc/<pid>/environ` 读不到时按「身份未知」处理，
  不再把 shell 的 `Permission denied` 写进 digest 等输出，避免缓存开关等逐字节比较被无关报错打乱。

### 门禁与测试

- 等待耐心的「缓存一次就不再重算」错误有定点反例；默认锁与私有锁的伴生锁断言都按真实输入推导，
  默认锁名在普通运行中确实被检查。
- 选段声明补齐新通知断言读取的文件；`bg-ledger` 改按新契约统计通知流量，并把 `merge` / `detail` 纳入对应选段。
- 测试用技能树从源目录派生；翻转夹具不再沿软链把补丁写回真实工作树。

**升级后注意**：CLI 下次调用即读取新代码；已经运行的 PM / 席位需要 `/reload` 或重开会话，才会加载新的通知扩展。

## v0.3.3（2026-10-22）

小版本：**新增一个技能**，已有项目跑一次 `team init`（或 `team bootstrap`）就会把它装进 `.pi/skills/`。

- **新技能 `handover`**：长会话的**形状**会退化（有的模型在长上下文里不再输出思考，开始照着对话的表面作答），
  压上下文治不了，只能换新会话。这个技能规定怎么换：先把只存在于对话里的状态落到磁盘，再写一份 ≤60 行的
  指针式 `docs/team/HANDOVER.md`（不复制规格、不总结对话），自检三个问题，然后旧会话**停手**；接手的会话先
  重算几个数、磁盘优先，再开工。
- **`team init` 的技能安装改成「发现驱动 + 声明面」**：包内 `skills/` 下每个「真实目录 + `SKILL.md` 的
  `name:` 与目录名一致」都是源，以后再加技能不用改代码；另有一份很小的声明面（`team_skill_declared`）专门
  回答「少了谁」—— 源里少一个技能时安装**不会崩**，但会打出 `miss` 行点名它；源里有技能没登记时照装并打
  `note`；源的 `name:` 与目录名不符时**判红并点名**（目录与错名字）。三个方向都有夹具的红侧
  （`tests/install-shape.sh` 的 ⑩/⑪）。
- 夹具不再写死「两个技能」：`install-shape.sh` 与 `smoke.sh` 的数量、名字断言都改成与源清单比对
  （`src_skill_names` / `skill_src_names`），`npm pack` 清单也逐个核对每个源的 `SKILL.md`。
- `tests/skill-load.mjs` 的路由判据从「命中 teamsmith 的固定关键词表」改成「description 里必须点名技能自己」
  —— 固定词表会把兄弟技能判死，改名忘改描述仍会红。

## v0.3.2（2026-10-22）

**npm 安装的人必须升级（0.3.0 与 0.3.1 都受影响）。**

0.3.1 修好了「四个信号入口随包发布」这件事，但 `package.json` 的 `bin` 字段仍然只列了 `team`——
而 `npm install -g` 只给 `bin` 里列出的名字建链接。于是**装完之后 `pkill` / `killall` / `pgrep` / `pidof`
仍然解析到 `/usr/bin`，防误杀的信号闸门在 npm 路线上等于不存在**（包里的 shim 文件在，但没人指向它们）。
用 Git 检出安装或跑 `install.sh` 的人不受影响。

这一版把四个名字加进 `bin`（都指向包内的 shim），并在安装面夹具里补上那个缺失的证伪者：
`npm i -g --prefix …` 之后，`prefix/bin/{pkill,killall,pgrep,pidof}` 必须**解析到安装包内部**，
否则判红。这一条以前没有，所以两次独立复验都漏过去了——它们只检查了「包内文件在不在」。

除此之外与 0.3.1 完全相同。`0.3.1` 已在 npm 上标记为 deprecated。

## v0.3.1（2026-10-21）

补丁版：**没有破坏性变化、没有默认行为切换、没有新依赖**。这一版修的是 0.3.0 发出后才暴露的六件事。

### ⚠️ 用 npm 装的人必须重装

`npm i -g teamsmith` 装出来的 0.3.0 **缺少 `pkill` / `killall` / `pgrep` / `pidof` 四个命令入口** —— npm 的 tarball 不携带软链接，
四个名字装完全部落到 `/usr/bin` 的系统命令上，也就是说**防误杀的信号闸门在 npm 路线上等于不存在**（用 Git 检出安装的人不受影响）。
这一版把四个入口改成普通文件，随包一起装；装完用 `command -v pkill` 应指向 teamsmith 的 shim。

### 修好的行为

- **图片粘贴真的落盘**：新建项目没有容量历史时，容量块降级会连带丢掉临时根信息，`Ctrl-V` 插入的是空路径、文件没写。
- **已 squash 合并的分支不再被报「领先 N」**：那条判定把命令输出管进 `grep -q`，`pipefail` 下左端吃 SIGPIPE、整条管道判失败 ——
  它今天只靠 8 字节余量活着（本仓 8200 字节的树列表 vs 8192 字节管道缓冲），把 `TEAM_SQUASH_LOOKBACK` 上调即必错。
- **长标题流时不再误判「没有接受记录」**：同一类管道判定，explore 阶段的证据检查在标题流多 1 KB 时 30/30 误判。
- **合法的长门禁不再让等待者超时失败**：等待上限原来看一个从没人公布的数字（恒为 0 → 固定 30 分钟），一次 80 分钟的全量门禁会让
  所有等待者红。现在跟随持有者心跳：心跳新鲜就继续等（硬顶 4×W），停跳满一个窗口才判卡死并点名持有者；旧记录（无心跳字段）行为不变。
- **PM 起不来时诊断说得清**：诊断里原来会冒出 shell 自己的「文件不存在」报错和一个空数字；现在具名说明「谁还没写出什么」。

### 门禁与 CI（写给仓库使用者）

- 普通推送**不再跑整套**：`--floor` 跑产品地板，改动路径只加相关段；**未知路径仍退回全量**。
- 门禁的私有 tmux 锚点不再泄漏：外部 `kill -9` 之后它 2 秒内自己消失（此前会带着 `sleep 100000` 留到天荒地老）；
  socket 目录的回收形状修对（此前每轮漏一个空目录，本机曾积到 1233 个）。
- 两处时红时绿修根：运行登记的 EXIT trap 武装得太晚（前七百行落一个 TERM 就没人删记录，等满 300 秒再红）；
  `§34b` 里最后两处墙钟窗口换成确定性条件。
- 三条发布门禁自身的缺陷修掉：`--keep` 不再泄进夹具自己发起的嵌套运行（保留开关属于发起它的那一层）；
  `seat-interrupt` 的一个组自 P309 起其实从未跑过（隔离前置只认一个自有目录，而私有 socket 目录早已搬出临时根）——
  它现在恢复执行；路由变异矩阵给最慢那条臂的预算从 900 s 提到 1 800 s（实测 844 s），撞上限时点名「哪条臂、用满多少秒」。
- 一条**死了两个版本**的断言被救活：`§36③` 的红标检查拿带 ANSI 的串去比对已去色的文本，永不命中；现在匹配串同样去色，
  并配一条正向对照 —— 仪表坏了自己报红，不许绿。

### 内部卫生（不改变行为）

- 门禁瘦身一轮（−196 条断言：逐字节快照与文案定位针退场，渲染正确性与一致性不变量保留）。
- 测试精简三轮：`signal-gate` 223→143、`team-bg-stop` 81→76、`config-cli` 350→331、`key-replies` 212→203、`panel-b2` 13→11 场景。
- 死夹具清理：删掉从不被调用的夹具，其中 7 个在修复落地后结构上就跑不起来（红树取 `merge-base HEAD main`）。
- 两个「写好了却没人跑」的夹具接线；其中一个已经红了两个星期没人知道。
- `common.sh` 的吞错清理：251 处 `|| true` / `2>/dev/null` 逐条判（改 66、留 181 并说明理由）。

## v0.3.0（2026-10-18）

### ⚠️ 默认变化：临时根落到磁盘（tmp-root-on-disk）

夹具、门禁、评审与清扫用的临时根，默认从 `/tmp` 搬到**磁盘**上的 `/var/tmp/teamsmith-<项目 ns>`
（`/var/tmp` 不可写时退回 `/tmp`）。理由：本机 `/tmp` 是 tmpfs —— 夹具写盘吃的是 RAM，与 OOM killer
读同一个池（现场读数见 `openspec/changes/tmp-root-on-disk/design.md`）。

- **一个解析函数**：`team_tmp_root`（`TMPDIR` → `TEAM_TMP_ROOT` → 平台默认）是唯一实现；清扫器、门禁、
  派单地板、doctor、面板与夹具都调它。谁怎么解析的会被打印出来：`team status`、派单的余量行、
  `tmp-hygiene --status` 都在根旁边写 `source=tmpdir|config|default`；环境里的 `TMPDIR` 盖过项目钉的
  `TEAM_TMP_ROOT` 时，输出**点名**这件事。
- **升级须知**（老项目不用做任何事，但有三件事会变）：
  1. 第一次写盘时创建 `/var/tmp/teamsmith-<ns>`（0700）；显式指定的根（`TMPDIR` / `TEAM_TMP_ROOT`）**不会**
     被代建 —— 不可用就具名失败（点名路径 + 修法）并拒绝派单，绝不静默换一个根。
  2. 旧默认根 `/tmp` 里的残留不会自己搬家：`tmp-hygiene --status` 会报旧根下的家族目录数量，并给出
     `TMPDIR=/tmp … --sweep` 这一条（同一条清扫命令，把旧基准显式选出来）；清扫器一次只作用于一个基准
     （混着判会把新根里的东西判成「别家」）。
  3. `tmp-hygiene --lint` 多一条规则：任何自己算临时根的地方（`${TMPDIR:-/tmp}`、`${TMPDIR}`、面板源码里的
     `process.env.TMPDIR` / 无参 `tmpdir()`）都是 finding。豁免只有两处：解析函数自己、以及**冻结的**门禁锁
     发布路径 `/tmp/teamsmith-smoke.lock`（P287：搬它会在升级窗口里新开一条静默并发窗口）。
- **回滚**：在项目配置 `.pi/team/config.sh` 里写 `TEAM_TMP_ROOT="/tmp"`（旧行为；`team config set` 按
  `refuse` 类拒绝改它 —— 搬家是操作者动作）。门禁锁的位置不受这个键影响，它仍是 `/tmp/teamsmith-smoke.lock`。
- **锁不搬**：项目锁与门禁锁的位置仍按环境里的 `TMPDIR`（未设则 `/tmp`），**不**跟着临时根走 ——
  锁是跨版本串行用的共享状态，跟着搬会在升级窗口里让新旧两版各取各的锁（与 P287 冻结门禁锁发布路径同一条纪律）。
- **地板**：派单的字节/inode 余量判的是**选定的**那个根（不再硬编码 `/tmp`），拒绝文案点名它；
  doctor 多一行「锁文件系统」只警告行 —— 锁所在的文件系统可能没被别的行覆盖，但它不拒绝派单。

## v0.2.0 · 2026-10-14

功能版：**按任务类别分配模型**（含破坏式配置迁移）、**Pulse 关键回复页**，以及长作业车道的提示词侧。

### ⚠️ 破坏性变化：项目的模型配置换形状

旧的 `TEAM_AGENT_MODELS`（按席位）与 `TEAM_DEFAULT_MODEL` **不再被接受**：旧项目在任何写入之前就被拒绝，
并指向升级命令。新形状是「**任务类别 → 模型**的映射 + PM 自己的模型」：

```bash
team config upgrade-models --task-models 'code=provider/model verify=… analysis=…' --pm-model 'provider/model'
```

语义上也变了：**一个任务固定一个模型与会话**——续跑复用该任务记录里的模型与会话（不再回落到席位配置），
**换模型必须新会话**（因为闭源模型的推理状态不能跨模型接续；这条是 Pi 的边界，Teamsmith 只约束自己的调用）。

- **任务类别模型路由**（task-model-routing）：派单按任务书的 `category:` 解析模型（`--model` 仍可显式覆盖）；
  类别词汇是**项目数据**（`routine/analysis/verify` 只是示例，不是引擎的固定集合，映射为空才非法）；
  派单预览与 `team ps` 显示类别、最终模型与来源；面板新增类别编辑与「策略 vs 实际」分离的读面。
- **Pulse 关键回复页**（pulse-key-replies）：`team reply post` 显式发布一份要保留的正文（只从 stdin 读），
  固定槽位索引 + 不可变原文 + 文件锁；面板第五页按时间列出并能看全文——**PM 的关键答复不再被聊天流埋掉**。
- **长作业车道：工人提示词侧**（long-job-suspend B 刀）：开场简报把「挂起等作业」写成**第三种合法回合结束
  状态**（交付 / 硬阻塞 / 挂起），并要求点名在等哪个作业；「必须回合结束前收割」的旧措辞清零。
  配套：`state/bg.log` 的 `start`/`wait` 记录让「起了就等」可数，收件箱标签把挂起与中断分开（A 刀在 0.1.2）。

### 门禁与工具面

- **路由前门进闸门**（P238）：13 组路由测试以前只能手工跑，现在 `§61`（FAST 12 组 / live 13 组）承接；
  `§61b` 是 22 臂变异自检（live 专跑、FAST 里可见跳过）；**每一组单独可跑**（此前 `pm` 组单独跑会因缺前置
  连锁红 29 条）；选段归属不再把新测试文件归到无关段。
- **账本禁令对报告类改动开火**（P239）：账本文本的任何改动都会选中 `§60`，归属于承载检查的那一段；
  扫描面从「只读 `.md`」扩到 `docs/team` 下**每个会被提交的文件**（`ledger/*.tsv` 从前是盲区，植入泄漏会假绿）。
- **归档前置判据认 squash 合并**（P244）：`team change status` 的「分支是否已并入」改用内容等价判定
  （`-z` 逐字节读路径，非 ASCII / 含引号 / 含反斜杠的路径名不再造成**假阳**）。
- **发布检查跟上改写后的形状**（P247）：取「HEAD 可达的最新 tag」并提示不在历史里的旧 tag
  （本仓那 29 个已删）；`team init` 路线按新配置合同传参。
- **临时根与容量**（P141/P144）：派单前的容量地板增加磁盘/inode 两腿；陈旧夹具根的清扫有安全下限。
- 本版另修了预算表两行的 band 规则、以及 PM 记错合并选段的流程问题（见 `docs/team/DECISIONS.md`）。

## v0.1.2 · 2026-10-13

补丁版：把「长作业车道」的工具侧修复和发布机器一起发出去。

- **长作业车道：起完就结束回合**（long-job-suspend A 刀 + P236 返工）：工具说明不再要求「回合结束前
  必须收割」——完成叫醒会把结果带回来，原地等只限「作业很短」或「结果卡住下一步且确实没别的可做」。
  后台作业的 `start`/`wait` 两类记录写进 `state/bg.log`，`waited_s` 只量本次调用等待的时间。
- **挂起与中断分得开**：回合结束且确实在等自己的作业时，收件箱标 `[auto·suspended]` 并带 `awaiting=<id>`；
  判据按 `.job` 记录的 `cwd` 归属到本会话自己的工作树（缺字段/相对路径/解析失败一律不判挂起）。
  修前形状：只要项目里任何一个席位在做长作业，其他席位每次结束回合都会被误标（真实运行中出现四次）。
- **发布机器进仓并跟上改写后的形状**（P229/P233）：`docs/team/tools/release-check.sh` 与
  `publish-public.sh` 从仓外搬回仓库跟踪（此前被 ignore，坏了两周无人知），检查对象改为
  「本仓即公开仓」：六处版本落点、最新 tag 必须等于版本且 HEAD 就在 tag 上、公开面泄漏扫描（产品面
  查全部形状、账本面查凭据形状）、公开面不变量、三条安装路线；`--self-test` 跑真检查对四棵变异树。
  发布清单 `docs/team/RELEASE-PUBLIC.md` 按新模型重写。

## v0.1.1 · 2026-10-04

首个发布（v0.1.0）之后当天合并的修复 —— 其中两条直接影响使用者：

- **席位存活判据**（P217）：pane 的前台就是一个以 shell 跑的 agent 时，过去会被判成"停了"；
  而"停了"会让 `team resume` 的 respawn **杀掉一个正在干活的 agent**。判据现在区分「**正在执行**它」
  与「只是**提到**它」（harness / 启动壳的形状），P103 那条假活的洞仍然堵着。
- **`team digest` 的假待办**（P211）：看板已裁决为 `dropped` 的任务，其报告不再被算作"待复验"，
  巡逻不会为它反复叫醒 PM。
- **账本禁令门禁**（P212/P216，新增）：扫仓库内账本文本里的家目录、私有网段、本机用户名与他人项目名；
  命中即点名 `file:line`，且**输出里遮蔽全部命中**（混合形状、超量、超长行都不漏原文）。
- **`install-shape` 夹具的版本锚点**（P218）：不再写死版本号，改成从被检树的 `TEAM_VERSION` 读；
  版本号变化不会再让这条夹具悄悄失效（其中一条红侧曾因此变成橡皮章）。
- **选段 `needs`**（P218）：第 41 段声明了它依赖第 2 段，单独选它不再级联出大量假红。
- **恢复 `AGENTS.md` 与 `SCOPE.md`**：发布改写时被白名单漏掉，已从改写前的镜像复原并遮蔽。

## v0.1.0 · 2026-10-04

**首次公开发布**（此前是内部迭代，版本号 1.x；对外从 0.1.0 起，因为契约仍在收敛）。

teamsmith 让一个 agent 真正拥有一个项目：它自己规划、写自包含的任务书、把 worker agent 派进各自的
tmux 窗口与 git worktree、在**独立检出**上复验、合并，并留下一份可审计的账本。

这一版包含（近两日落地的主要部分）：

- **投递守卫**：几何判据按**闭集形状**定位输入框（不靠"看到忙就等"），真实草稿一律保护，队列里的
  阻塞**如实报告**且可恢复；Pi 0.85/0.87 两版真帧进夹具。
- **会议机制**：跨项目 PM 对 PM 的往来（提案/同意/收尾），身份按**记录名并集**判定，敲门载荷带轮次，
  未读会议进巡逻待办；过期可 `close --stale`。
- **信号纪律**：只对**记录过的 pid** 发信号；`pkill`/`killall`/`pgrep` 的选择形态被闸门拒绝并留证；
  lint 双向可证伪。
- **隔离前置硬停**：任何会 kill server/session/window 的段落，动手前必须证明**本轮私有 socket 生效**，
  否则硬停并可见跳过；分类器**一份实现**（运行时 shim 与套件包装器同源）。
- **派单摩擦**：一次拒绝列出**全部**阻塞项，每条给出**可粘贴**的修法；分支身份显式；配额预提示。
- **门禁卫生**：段账本自检、树在跑动中被改动就报"本次运行无效"、跳过与通过分开计。
- **公开树**：产品面检出可独立跑门禁，缺失的内部前提按名字**可见跳过**（跳过不是通过）。

## v1.42.0 · 2026-09-19

**M35 · smoke 抖动清查（三条断言改条件轮询）**

- 「attempts 行 state=idle」「M25-② 对照组起来了」「pulse 面板首帧（wd-logs）」三条假红全部改成**等真实条件**
  的有界轮询；`ps | grep` 的自匹配（`$0` + `[.]` 构造）与「只看 `$3`」两种错法都钉住。
- 11b3⑤ 的 PM 窗口夹具改确定性空提示符（`bash --noprofile --norc`）。
- 验收：注入 profile 抖动 + CPU 加压下 10 连跑 0 红，附逐条翻转证据。

**M36 · tmux 破坏性调用闸门（PATH shim）**

- PM 与 worker 会话的 PATH 最前面注入 `tmux` 包装器：**记录**每次调用的 socket/TMUX 变量/argv/调用者 pid+cwd
  （`state/tmux-calls.log`，默认 server 死亡后可倒查），**拒绝**打默认 socket 的
  kill-server/kill-session/kill-window/kill-pane（`exit 64`）。**M67 起放行改为按目标判定**（只有绑定到
  调用者的 `TEAM_SESSION` 命名对象放行，记 `act=allowed-owned`）+ **argv token**
  `--teamsmith-allow-destructive`（记 `act=explicit-flag`）；`TEAM_ALLOW_DESTRUCTIVE_TMUX` 退役、零授权
  （见 `references/troubleshooting.md` §18）。
- 边界参数容错：无子命令 / 缺值 `-L`/`-S`/`-c` 不再空转（dev 实测死循环 100 分钟的事故），`-V/--version`
  透传；FIFO 日志目标跳过记录。冒烟含 11 条不挂绊线 + 9 条 argv 逐字节保真。

**M37 · worker 存活判据与 PM 同源（看 pane 进程树）**

- 判据 = pane_pid 本身或其直接子进程命令行命中配置的 agent 可执行文件且 cwd 在本项目内；
  `pane_current_command` 只作旁证。修掉两次「停了的 agent」假告警（`bash -lc` 起 pi 时 pane_current_command
  报 bash）。

**M38 · 公开发布准备（只准备，未发布）**

- 根 `package.json`：pi 清单 `pi.skills: ["./skills"]`（**不含** `pi.extensions`——扩展按会话 `-e` 注入）；
  README 增 Install / Requirements / Quickstart；`docs/team/PUBLISH.md` 发布清单（谁做·在哪做·怎么验证·怎么回滚）；
  `.github/workflows/gates.yml`（未经真实 CI 验证）；npm 名 `teamsmith` 未被占用。
- 版本一致性门禁从四处扩到**五处**（含 `package.json`）；`doctor` 的 pi 版本探针改读 stderr（0.76.0–0.79.0
  的 `--help` 走 stderr，旧探针会假报「版本过旧」）。

**M39 · 6k④ 夹具竞态 + 判据单次快照（exec 落在两次读之间）**

- 机制：`tmux new-window` 返回瞬间 pane 的 cmdline 还是 tmux server 的 argv；判据在一次判定里读两次命令行，
  `execve` 落在中间就误判成 alive（实测修前 23/175 ≈ 13% 假红）。
- 夹具侧：断言前有界等窗口成型（pane_pid + 夹具标记），红时自带现场；实现侧：一次判定只读一次命令行快照。

**M34 · work 页看板卡活跃置顶（用户拍板）**

- 活跃态（todo/wip/review/blocked）保持文件序置顶，随后是 keep 的 done/dropped 历史；看板页（按车道分组）不动。

## v1.41.0 · 2026-09-19

**控制台第四页：看板 + markdown 详情 + 有界帧（openspec change `console-board-page` 归档；P18/P18.1）**

- 新增 kanban 看板页：六状态车道（todo/wip/review/blocked/done/dropped）、空列、焦点与点击导航、底部计数。
- 只读 markdown 详情：任务书 / 报告 / 复验三族文件，128 KiB 上限 + 路径边界拒绝，`Esc`/`q` 返回。
- 有界帧：页脚钉在视口最后一行、内容吃满剩余高度（旧三页一并修）；`--snapshot`/`--print` 行为一致。
- **P18.1（用户实机发现）**：board 折叠展开把两栏**共享**的高度预算吃光 → 右栏（变更/规格/决策）整块消失；
  改为按列独立记账，历史行仍随可用高度放宽。回归夹具改用**大折叠池**板子（done ≥ 90），覆盖 270×66 与 120×40。

**投递换道：worker 回合结束通知不再碰输入框（M30）**

- PM 会话内起收件箱观察器（`-e team-inbox-watch`）：worker 交付/敲门经**文件收件箱**直达（`fs.watch` +
  `pi.sendMessage(triggerTurn)`），零按键；pulse 仍是兜底，非 Pi adapter 保留 tmux 投递。
- 输入框内容检测 + retraction 那一代实现随之下线（M24 的两条真机根因不再有暴露面）。

**team-bg：自带后台长任务车道（M27）**

- 零依赖 pi 扩展（`-e team-bg`，只注入 teamsmith 管理的会话）：命名空间工具 + 自管作业表，日志落 `state/bg/`；
  不接管用户自装的后台任务插件，也不产生 attribution 副作用。

**初始化与 doctor（M26/M29）**

- `team doctor` / `teamsmith-init` 探测 harness（pi / oh-my-pi / 自定义 adapter）与已装插件，如实报告，
  **不再主动推荐第三方包**（用户拍板）；只推荐 teamsmith 必需的或自己会用到的。
- 名册改为「最小起点 + 随时用 `add-agent` 增减」；空名册是 warn（不再 fail）。

**门禁与测试加固**

- M23：全量 smoke 走私有 tmux server（`TMUX_TMPDIR`）+ flock 互斥，并发跑不再互相踩。
- M28：接触 tmux 的测试进 podman 容器；新增「裸 tmux 调用」lint（未隔离的破坏性调用直接红）。
- M31：容器镜像补 `procps`；digest 对未入账的复验/报告记录预警（squash 合并只带分支内容的老毛病）。
- M32：tty 敏感探针自 detach stdin（在 tmux 窗口里直接跑门禁不再假红；stdin=pty 与 stdin=/dev/null 同判）。
- M33：`$TMP` 存活哨兵——中途消失时 0.2s 内记下时刻/inode/现场进程/ps 快照，证据落在 `$TMP` 之外。
- M25：`team review` 门禁逐个 `env -u TEAM_REVIEW_*` + stdin 固定 `/dev/null`（后台进程组读 tty 会被 SIGTTIN 停住）。

**M22 · 移除 `skills/pi-team` 兼容软链（用户拍板提前结束别名期）**

- `skills/pi-team`（指向 `teamsmith` 的软链）**已删除**。老项目若在 `settings.json` 或配置里硬编码了
  `skills/pi-team` 绝对路径，把它改成 `skills/teamsmith`；已安装的 `~/.agents/skills/<name>` 链接不受影响。
- 迁移指引新增 §2c（`references/migration.md`）：旧路径可能还写在哪里、各自怎么改；README 与 SKILL.md 的
  兼容段同步改写。
- **保留**：`/pi-team-reload` 命令别名（命令名与路径是两回事）与 `<!-- pi-team:begin -->` 标记的就地改写。
- 门禁：smoke 的「兼容软链必须在位」断言翻成「旧路径必须不在（M22）」；安装器「跳过 `skills/` 下软链」的守卫
  仍在（仓库不再有软链样本，改由 smoke 的 M22 夹具守着，否则它就成了死代码）。

**M3.2 · adapter 加固（V3.0 的 F1、F4–F8 + 两条 nit）**

- **F1（blocker）worker 的摘要不再可能是 shell 代码**：新增 notify 占位符 `{summary_file}`（teamsmith 指定路径并
  加引号），worker 先把摘要写进 `state/summary-<agent>-<ID>.md`，再**原样**跑渲染好的固定命令；
  `team notify <agent> --from-file <路径>` 从文件读摘要（不经过 shell）。提示词里不再出现任何 worker 文本。
  归一化：去掉 `\r`、换行→空格、去尾部空白，其余字节**逐字节保留**（引号/`$`/反引号/`{agent}` 原样进收件箱）；
  摘要文件缺失或为空 → 非 0 退出且不写收件箱（不会假报「已通知」）。
- `{summary}` 保留可用，但**永不作文本插值**：渲染成对同一文件的「带引号读取」（`"$(cat '…')"`；在 `'{summary}'`
  里用单引号安全形态），所以旧模板既能继续工作，也不会把摘要变成代码。文档与模板示例改用文件通道。
- **F4**：畸形占位符（`{ cwd }` / `{cwd }` / `{{cwd}}` / `{cwd'}'`）不再默默进命令行 —— 带空格、双花括号、引号的
  近似写法一律判错并列出支持集（JSON body、awk `{print $1}`、`${HOME}` 不受影响）。
- **F5/F6**：纯空白的 `TEAM_AGENT_CMD` 被拒（不再默默渲染 `cd … &&`）、含换行被拒（第二行会被窗口 shell 当命令执行）。
- **F7**：提示词里「不是 Pi、没有自动通知」的说法改按 `TEAM_AGENT_CMD` 判定 —— 内置 Pi 路径不再诳 worker。
- **F8**：notify 模板不可用时，提示词整段换成「写进报告」，不再给一条半截命令。
- nit：dispatch 的分支提示改成 `%q` 引用（可安全复制粘贴）；文档明确「首词必须是裸可执行名」；
  模板展开改为**单趟从左到右**，`{extra_args}` 里的 `{cwd}` 不再被二次展开。

## v1.40.0 · 2026-09-18

**拆分：初始化指引独立成 `teamsmith-init` skill（openspec change `split-teamsmith-init-skill`）**

新项目的路走自己的 skill，日常运转的 skill 变瘦；**CLI 不分叉**，存量项目零改动：

- **新 skill `skills/teamsmith-init/`**：三拍的 `SKILL.md`（有序问答清单 → `team bootstrap` → 交接句「日常运转读
  teamsmith」）+ 从日常 skill 迁入的 `references/bootstrap.md`、`templates/bootstrap-prompt.md.tmpl`（移动，不复制）。
  问答清单收编了原来散在五处的「要问用户什么」（bootstrap-prompt 模板 / config.sh.tmpl 注释 / bootstrap.md /
  SKILL.md / workflows.md §A）。
- **日常 skill 瘦身**：删 `## New project` 与 `## 30-second start` 两节（原位留一行指路），description 去掉 3 个
  init 短语（977 → 912 字符）并加一句指向 teamsmith-init；`workflows.md` §A 缩成指路（同一套初始化步骤不再留两份）。
- **单一 CLI / 单一版本来源 / 指纹范围不变**：`scripts/`、`extension/`、`tests/` 全部留在日常 skill，init skill
  不含任何代码；两个 `metadata.version` 都跟随 `TEAM_VERSION`（smoke 断言四处相等）；`team_skill_hash` 仍然只含
  日常 `SKILL.md` + extension —— 改 init 文本不会吵醒在跑的 PM 会话。
- **发现入口**：安装多一条并排软链（`~/.agents/skills/teamsmith-init`）；`install.sh` 按目录自动装上，两条
  description 的路由词汇不重叠（各自有断言钉住）；存量项目的 config / AGENTS 协议段 / 启动命令一字未改。

## v1.39.0 · 2026-09-17

**pulse-console 归档（规格合流 +9/改5/删1）+ 一天四修的运维硬化**

- **M17 投递守卫**：已扣下的 Enter 现在会把我们自己的 payload 从输入框收回（留字即收回，收不回宁留不删——框里混了人的字就一个键都不碰）。
- **M18**：digest 的 pulse 状态行修复（P8 改名漏网 `team_watchdog_state_text`）。
- **M19**：启动清单明说「pulse 没在跑且未待命 → `team pulse up`」（SKILL.md + AGENTS 模板）。
- **M20**：门禁计时硬化——27-d 取多次中位，26-m 裸等转条件轮询（负载假红家族）。
- **M21**：控制台视觉收尾——设置浮层双语列计划（用户实测抓到键值粘连）、三页两列底边齐平、看板折叠随空闲放宽、F-V16-4/5 实然写进规格、升级条目补齐。
- **V16/V16.1**：pulse-console 终验（run7 ok=266 bad=0）+ flip 包补丁器落空即红、破环脱离 minify 标识符。
- **运维事故**：默认 tmux server 死亡事故（M23 实验期）→ 私有 socket 隔离与门禁互斥在 M23 立项。

## v1.38.0 · 2026-09-16

**巡检窗口变成 Ink 面板（pulse-tui-panel）**

TTY 下渲染新的 Ink 前端：PM 状态、待办、延后投递队列、容量火花线同屏。数据层一字未动
（monitor.mjs --json 逐字节兼容）；`--print`/非 TTY 保持机读；无 Node/Bun 按 TEAM_REQUIRE_JS 降级。
面板是提交进仓库的单文件 bundle（832KB），build.sh + bun.lock 可复现构建，离线零安装。

## v1.37.0 · 2026-09-16

**巡检改名：watchdog → pulse（openspec change `rename-watchdog-to-pulse`，P7/P8）**

「watchdog」像一个长活 daemon 的名字，而它从来不是——它是个节拍器：有活才叫 PM，没活安静。改成 pulse
是把这个事实写进名字。别名期到 v2.0.0，**现有项目零操作可继续跑**：

- **命令**：`team pulse up|down|restart|status|logs`（裸 `team pulse` = `status`）；`paths`/`doctor`/`help`/
  `bootstrap --print`、monitor 的 nudge 文案（`[pulse] pending: …`）与面板标题同步改名。
- **旧命令名是别名**：`team watchdog …`、`watchdog-status`、`install-watchdog`、`uninstall-watchdog` 照常工作——
  先往 stdout 印一行 `[deprecated]`，然后逐字执行 pulse 实现（tooling 内部路径直调实现，不印提示）。
- **窗口名**：`TEAM_PULSE_WINDOW` 默认 `pulse`；还在跑的 `watchdog` 窗口被识别为后端（status/doctor 点名并指向
  `team pulse restart`——restart 把它换成 `pulse` 窗口；`up` 绝不在旧窗口旁边再开一个巡检；`down` 两个名字都收）。
- **变量**：每个巡检键的生效值为 `TEAM_PULSE_<NAME>` ＞ `TEAM_WATCH_<NAME>` ＞ 默认（单点解析在
  `team_load_config`）；新模板写新名并留一行旧名注释；旧配置原样生效，`team pulse status`/`team doctor`
  点名仍在生效的旧变量。
- **state 文件名不动**：`state/watchdog.pid/.log/.last/.nudge/.tick.log` 在别名期保持原名——两个巡检并存
  （双重 nudge、双重拉起）是改名期唯一不能发生的事；同一把 `watchdog.pid` 锁照常拒绝第二个 watch 循环。

迁移（想彻底改名时）：把 `.pi/team/config.sh` 里的六个 `TEAM_WATCH_*` 键改成 `TEAM_PULSE_*`（值不动），
再 `team pulse restart` 换窗口名。详见 references/migration.md §2b。

## v1.36.0 · 2026-09-16

**延后投递 + 人类草稿入口（D20——用户亲历的事故）**

自动消息（通知/叫醒/敲门）不再往正在打字的输入框里打：检测到非空就进持久队列，等框空了再投递；
超时滞留的消息有持久副本、永不静默删除；投递确认 = 消息离开输入框**且**在对话区出现回显（清空草稿不算送达）；
`team draft pm` 给人类一个不被打扰的草稿窗口（编辑器写完保存即转发）；扩展通知改为入队（带去重键）。

四轮独立对抗验证（V7–V10）把检测器从"光标行以上"一路打到收敛：空行开头的草稿、含框线的草稿、占位符字样、
竞态粘贴、清空未提交——每族都真实复现再修掉。收敛裁决：真实终端上事故不可复现、消息不丢、文档无谎。

## v1.35.0 · 2026-09-16

**移除自研的 spec-lint 检查器（用户决定）**

- 规格的管理归 OpenSpec；门禁回归两件套：`openspec validate --all --strict` + 冒烟测试。
- "写作约定"（每条承诺必须可证伪）保留为 references/openspec.md 里的散文指引——是约定，不再是门禁。
- 被删场景改写成实测过的真话：丢场景的 delta 会被 validate 当场拒、被试归档拒（两条都实测）。
- 注意一个流程现象（记录在复验记录里）：改门禁字符串本身的分支没法用旧门禁验——复验时显式用环境变量覆盖，
  并在记录里写明。
## v1.34.0 · 2026-09-15

**闹钟只在"真有活"时响（M9.8）**

- 唤醒判定改为复用 digest 的可行动清单（同一个函数、同一套过滤）——修前它自己另数一遍报告文件，
  把已了结/草稿也算进去（真账本实测：唤醒理由"6 份待验收" vs 可行动清单"无"）。
- 长命巡检进程每圈比对 `scripts/lib/**` 的内容指纹，漂移就 `exec` 自己换新代码——修前运行中的窗口
  还按 v1.19.0 的旧规则判定（M9.2–M9.7 的修复只活在磁盘上）。自检开销实测 ~3ms/圈，可忽略。

## v1.33.0 · 2026-09-15

**任务标完成必须有一份"已提交的报告"（M9.6）**

- 修前：任务分支刚建出来（零提交）就能通过"已合并"证据被标成 done——分支 tip 是 main 的祖先这条规则分不出
  "合并过"和"从没干过活"。
- 修后：走"分支已合并"这条证据时还必须有一份**已提交**的报告（草稿不算）；走"复验记录"的路不变；
  声明了流水线阶段的任务不变（它们的阶段证据零提交分支伪造不出来）。

## v1.32.0 · 2026-09-15

**复验任务的"过期"判据修正（M9.5）**

- 真实假信号：`V4-verify [stale: verified 0a01735, branch now 2e4c0b4]`——`0a01735` 是它验的修订（记录抬头显式绑定），
  `2e4c0b4` 只是验证者自己报告分支的提交。
- 现在：`phase: verify` 的过期判据 = **记录绑定的被验 revision**；验证者自己随后落的提交永远不算过期；
  被验分支在记录之后真的前进了 → 仍然列出并点名两个 revision。
- 未声明 phase 的任务行为逐字不变（M6.2/F3，控制夹具守护）；翻转包 18/0。

## v1.31.0 · 2026-09-15

**修掉两个 smoke timing flake（M9.7）**——都是"固定 sleep 采样非确定性过渡"（M7.2/M7.5 同族）：

- `make_pm_idle` 等 PM 窗口稳定在空提示符改为**有界轮询**（B：`state=idle` 断言曾因此 FAIL 一次，16 次带载全量实测复现 1 次）；
- i-D 的 squash 识别不再赌一拍（A：自然 21 次未复现、与 V3 的 ~1/8 一致 → 报告如实改用注入复现；修复后 digest 会在第 2 次认出 squash 时打 `ℹ` 说明而不是挂）。
- PM 独立翻转：transient 全绿；persistent 红且红在目标断言上（4 + 9）。§11 邻近固定 sleep 一并清扫，每处一个提交。

## v1.30.0 · 2026-09-15

**`dispatch` 不再静默叠单（M9.3，D16 的工具侧）**

- 派单前检查该 agent 记着的任务：未完成（判据与 done 闸门同源）→ 拒绝，点名任务/看板状态/分支/为什么没结束/两条出路
  （收尾或 `--force`）；**同一个任务仍可重派**（那是恢复路径）；状态判不出 → 放行并说明缺了哪个信号；
  `--force` 放行且覆盖写进输出与审计。
- **任务 ID 歧义**（同一 ID 匹配多份任务书）→ 拒绝并列出全部路径，不再按 glob 顺序猜第一份（那会派错 scope）。
- `up`/`resume` 走同一道守卫；它们派的永远是 agent 记着的任务 → 同一任务短路，语义不变。

## v1.29.0 · 2026-09-14

**待复验清单不再越过看板的决定（M9.4）**

- 真实假信号：P1（propose 阶段）已被审（`reviews/spec-delta-gate-proposal.md` ACCEPTED）并 `done`，却**每一拍**仍被列为"待复验"——
  检测器把"已复验"等同于 `reviews/<任务ID>.md` 存在，且**不看板状态**。危害是**麻木**：永远清不空的清单会训练 PM 忽略它。
- 现在：看板为 `done/closed` 的任务**永不列出**；阶段任务的证据已就绪时，提示改成"**等 PM 把看板移入 done**"（指向真正该做的动作，
  而不是要求再做一次 `team review`）；**跳过会被点名**（`已按看板跳过 N 份报告（任务已 done/closed）…`）——静默跳过就是假阴性。
- PM 复验：一次夹具里四个任务（done+propose+证据 / done+无阶段 / **未裁决+阶段** / **未裁决+无阶段**），[3] 恰好只列两个未裁决的，
  并点名阶段证据就绪、点名被跳过的两份——四条要求一次跑齐。

## v1.28.0 · 2026-09-14

**`done` 的证据按 pipeline 阶段判定（M9.2）**

- 起因：F1 守卫只认"代码任务"的证据，而 M9.1 的流水线里 explore/propose 阶段**本来就不产出代码**——E1 只能靠
  `TEAM_BOARD_DONE_FORCE` 加一句自由文本理由（那正是会侵蚀守卫的习惯）。
- 现在按阶段给证据：`explore` → `DECISIONS.md` 里**标题条目**点名任务（正文提一句不算——老条目会提到别的任务，那样等于放宽守卫）
  或复验记录；`propose` → `docs/team/reviews/<change>-proposal.md` 判定 **ACCEPTED**（NEEDS-CHANGES 拒绝，且拒绝信息点名文件并说明原因）；
  `verify` → 该任务的复验记录；`archive` → change 出现在 `openspec/changes/archive/` 下；**未声明 phase → 与原样完全一致**（这条控制我亲自验了）。
- PM 复验：独立 checkout 门禁 PASS；逐条探针（无证据拒绝 / 标题点名通过 / NEEDS-CHANGES 拒绝 / ACCEPTED 通过 / 未声明阶段不变）
  全绿；并再次确认"夹具本身要先验"——我自己的探针因**同一任务 ID 的重复 stub 任务书**读错文件两次。

## v1.27.0 · 2026-09-14

**OpenSpec 指引重写为"流程管理"（M9.1）**

- `references/openspec.md` 从"复述 OpenSpec 手册"改为"**谁在什么时候跑哪个阶段、门在哪里**"：五阶段
  （`opsx-explore → propose → apply → verify → archive`）各带 owner / 输入 / 产出 / 门；一个阶段 = 一个任务 = 一个 owner；
  与 teamsmith 的简报/看板/账本如何对应；PM 在每个门的清单；前置条件（必须为 agent 的 CLI 生成这些命令）；以及"不值得做就停"的升级路径。
- **propose 与 apply 之间加了记录式 PM 产物审查**：判定写在 `docs/team/reviews/<change>-proposal.md`
  （ACCEPTED / NEEDS-CHANGES + 逐条 findings + PM 实际跑过的命令），**未 ACCEPTED 不得派 apply**；附八条审查清单。
- 两条硬规则写进 agent 最先读的模板（AGENTS.section / PROTOCOL）：**验证必须独立**（不许自验），**归档需用户确认**
  （PM 只有在明确声明并记录理由时才能以用户角度代为确认）。
- 本仓库跑 `openspec update --tools pi`，生成 `.pi/prompts/opsx-*.md` 与 `.pi/skills/openspec-*`；smoke 新增 §19
  逐条断言五阶段契约（翻转时点名被破坏的那条规则）。

## v1.26.0 · 2026-09-14

**worker 侧的两个"静默失败"修掉（M8.2）**

- **裸可执行名会被解析**：窗口 harness 走 `bash -lc`，本机登录 shell 的 PATH 不含 `~/.bun/bin`，于是 `TEAM_AGENT_CMD`
  首词写裸名字（文档示例写法）时 CLI **从未运行**，而 dispatch 仍打印 `✓ dispatched … proof=spawn`。现在首词替换为解析出的
  绝对路径（复用 M8.1 的通用 helper）；PM 实测：只在 caller PATH 里可见的 CLI 真的跑起来了（它自己的日志记下了收到的 argv）。
- **"harness 起来了"与"agent 真起来了"分开**：CLI 立刻退出时如实报
  `✗ 派单失败：harness 起来了，但 agent 立刻退出了（exit=N）—— agent 没跑起来`，退出码非 0，
  并把诊断（窗口尾屏 + 渲染命令 + 解析到的可执行文件）落盘 `state/dispatch-<agent>-launch-failed.log`。
- 发布流程按 D13 走链式顺序（门禁 → bump → 提交 → tag/release），本次是第一次在顺序上真的做到。

## v1.25.0 · 2026-09-14

**PM 侧也成了一个 adapter：`TEAM_PM_CMD` / `TEAM_PM_BIN` / `TEAM_PM_RESUME_ARGS`（M8.1）**

- 三键默认全空 = Pi 行为**逐字节不变**（PM 用 old/new 两条 CLI 在同一夹具里 diff 了渲染出的窗口命令，除夹具路径外完全相同）。
- 非 Pi PM 可真跑：用 `codex` 当 PM，`team up` 启动后 codex 真的收到简报并开始当 PM 干活；`TEAM_PM_RESUME_ARGS` 为空时
  工具**如实说明"这次不延续历史"**并给出接手路径（`docs/team/**` + `team inbox`）。
- **退回返工修掉的真缺陷**：窗口 harness 用 `bash -lc`，而本机登录 shell 的 PATH 不含 `~/.bun/bin`，于是文档示例里的
  **裸可执行名**（`codex exec {prompt}`）必然启动失败、且失败清理会把窗口连诊断一起杀掉。现在：模板首词替换为解析出的
  绝对路径；启动失败保留诊断（窗口末尾 + 渲染命令 + 解析到的可执行文件）到 `state/pm-launch-failed.log`，错误行给出退出码。
- **worker 侧同洞已被测量**（裸名字时 CLI 从未运行却打印 `✓ dispatched … proof=spawn`）→ 触发下一任务 M8.2。

## v1.24.0 · 2026-09-14

**派单退出通知改为"事件证据"（M7.5）+ 修掉 v1.23.0 遗留的 main 红**

- **根因（检测侧，非夹具）**：旧实现是"睡 `TEAM_DISPATCH_ALIVE_SEC` 后**采样一次** `team_pane_busy`"。本容器里
  "agent 退出 → 窗口回到 shell"是**非确定性过程**（`bash -lc` → 交互 bash 读 rc → `exec zsh -l` 的登录期 churn），
  采样点落进去就会把"已退出"误判为"还在跑"，于是**退出通知与续跑提示整条消失**——同一提交时而 `904/2` 时而 `906/0`。
- **修法**：agent 的**父 shell**在进程返回后把 `<nonce> <退出码>` 写进 `state/dispatch-<agent>.exit`（事件，不是采样），
  派单路径**有界轮询**该证据；同区域的固定 sleep 一并改成有界轮询；守卫连跑 5 次并要求事件证据。
- **翻数据**：作者给出 red-before `965/12`、break-the-fix `966/11`、修复后全绿；PM 亲自复跑其 30 次复现器（0 次漏报）。
- **修复 main 红**：M7.2 的 troubleshooting 段落引用了中文 CLI 输出但没放进 code span → M7.3 的英文不变量在 main 上失败。
  修好后 PM 在**合并树**上亲自复跑门禁：`✓ 977 ✗ 0`。发布流程加了检查清单（DECISIONS D13）。

## v1.23.0 · 2026-09-14

**迁移指南 + 看门狗"启动中"状态 + 英文不变量机制（M7 批）**

- **迁移/升级指南**（`references/migration.md`）：哪些契约永不需要迁移（`team`/`.pi/team`/`TEAM_*`/`docs/team`）；
  `pi-team → teamsmith` 的自动/手工项；v1.11 删除的命令与替代；v1.19 新增的两个必需依赖与逃生口；
  会咬人的行为变更（分支比对、`done` 需证据、空 tmux 目标、`TEAM_SESSION` 必须匹配真实 session）；升级配方与回滚。
  `team doctor` 只在真需要时（陈旧会话，或项目里还只有 `<!-- pi-team:begin -->` 旧标记）打印一行指向它。
- **看门狗抖动根因**（M7.2）：不是"存活闪一下"，而是**"启动中"这个状态根本不存在**——respawn 后 agent 尚未可辨识时
  被当成"PM 没在跑"，下一拍于是又拉起一个（配额算两次、刚起来的可能被杀）。现在有 `starting/running/busy/idle/foreign/unknown`
  六态、以及"用哪条证据判定"的如实输出；单拍内不会再自相矛盾。
- **英文正文不变量变成机制**（M7.3）：`references/**` + `SCOPE.md` 的**散文**不得含 CJK（反引号/围栏里的 CLI 原文豁免），
  缺 `perl` 报红而非静默跳过，双向翻转自测在套件内；`install.sh` 不再把兼容软链装成第二个 skill。
- **测试隔离硬规则（DECISIONS D12）**：夹具/翻转包/smoke 新段凡调用写盘命令，必须沙箱化 + 先断言 `team paths`
  指向临时仓库 + 反向守卫真实账本未被改动（起因：M7.2 的翻转脚本往真实收件箱写了 9 条幻影通知，把 PM 叫醒 9 次）。

## v1.22.0 · 2026-09-14

**V4.0 收口：信号诚实（M4.3 A–E）+ 规格可证伪不变量（M5.3）** —— 至此 V4.0 的 29 条 finding 全部落地。

- **A 长会话 × 小窗口**：派单前检查"会话规模 vs 模型窗口"，必要时拒绝/告警并指向 `--fresh`；`ps`/`roster`
  在模型旁显示 `已用/窗口`（此前会把 361k 会话塞进 272k 窗口 → Context full 循环、`roster` 仍说"pi 在跑"）。
- **B 卡死 pane 的假成功**：派单改为 respawn + 启动校验（`含启动校验：proof=spawn pid=…`），失败则重试一次、
  清掉残留窗口并留下已知终态；不再把命令打进卡死进程的输入缓冲还报成功。
- **C 草稿 vs 交付**：还没提交到任务分支的报告草稿标注"report 未提交：先等 agent 交付"，不再指向一个跑不了的 review。
- **D squash 噪音**：内容已在保护分支里的分支显示 `已合并（squash，内容一致）· 无需 push`（tree 相等启发式；
  若 squash 提交里还夹带了别的改动则落回诚实的"领先 N"）。
- **E 假"回合结束"**：扩展不再把回合内部的压缩/重载/续跑（生命周期事件）播报成交付；未完成且无生命周期事件时
  仍会通知，但**绝不**用未完成回合的文本编造摘要。
- **M5.3 规格 lint**：`openspec validate --strict` 看不见"场景缺 THEN"这类问题，新增 `tests/spec-lint.sh`
  （每条需求至少一个场景、每个场景必须有 WHEN+THEN、空规格拒绝）并置于门禁中。

## v1.21.0 · 2026-09-14

**V4.0 修复批收口：派单/通知/边界（M6.3）+ digest/版本/会议（M6.4）**

- 派单：工作树分支必须与该任务的分支一致（错分支直接拒绝并给出 `git switch` 命令）；项目外的任务书被拒；
  未知收件人 **rc=1** 并列出名册（`--any` 越权需显式且留痕）。
- 通知：**PM 自己的收件箱成为一等待办来源**（digest §[2]、`team inbox`、watchdog 都会看 `inbox/pm.md`）——
  此前 `team notify pm --from-file`（文档推荐的通道）在 PM 没跑时等于失踪；去重键能区分前缀相同的不同简报。
- 边界：空/空白 tmux 目标在**所有**包装里集中拒绝（此前 `send_text('')` 会把文字打进当前 pane —— 两次打死 PM 的那类事故）；
  wrapper 脚本型 agent 的启动改用 `proof=spawn`（实测 pid 活着 + cwd 在本项目内），不再误报"启动失败"。
- digest：`未 push` 改按 `@{upstream}` 判定（此前拿分支与保护分支比，squash 合并后永久误报）；含 `-` 的任务 ID
  （如 `API-2`）的报告不再被当成"忽略的非任务报告"。
- 版本：`version --check` 在"本会话是旧版本"时**退出码 0**（此前经 `| head` 在 pipefail 下 141/SIGPIPE，`&&` 链会当成崩溃）。
- 会议：`--ttl` 必须是正整数小时（`0`/负数/`abc` 以前会让会议永不超时），`read` 显示的有效 TTL 与实际一致。
- OpenSpec 指引进入协议模板（`AGENTS.section` / `PROTOCOL`），bootstrap 出来的项目第一眼就能看到"规格在 openspec/，门禁跑 validate"。

## v1.20.0 · 2026-09-14

**诚实三连：状态不丢、证据不假、存活不猜（V4.0 对抗验证的修复批）**

- **状态诚实（M6.1）**：只读命令不再破坏 durable 任务记录（`team ps` 曾把崩溃 agent 的 task/branch 抹掉，导致 digest
  报"无待办"、`resume` 说"没有需要续跑的 agent"）；`board set` 未知 ID 不再伪报成功；标 `done` 需要证据（分支已并入保护分支
  或存在复验记录），或显式 `TEAM_BOARD_DONE_FORCE=1` + 理由（写进看板行）；`close` 不再声称不存在的复验记录；
  `TEAM_TASK_BRANCH_RESET` 从死配置变成真行为。
- **复验证据（M6.2）**：`--branch` 解析不到时**默认拒绝**（fail-closed，另有显式 `--allow-unresolved-branch` 并留痕）；
  dirty 覆盖、ignored 构建产物、超时判定、`--no-gates`、`--strong` 全部改为"如实记录 + 结构化判定"；
  复验记录绑定 revision（分支再动一格，digest 会重新列为待复验）。
- **存活证明（M6.5）**：PM 存活改为**正向证据**（`state/pm.pid` 活着且 cwd 在本项目内；手工启动场景要求前台进程就是本项目
  解析出的 agent 可执行文件）。此前"窗口前台不是 shell"就会被判 `running:*` —— 新 tmux 环境里空窗口的前台进程是 `tmux`，
  于是 `team up` 跳过启动 PM 却报"PM 在运行"，连带项目自己的 7 条门禁断言失败。TIMEOUT 判定也改为"包装器真的到点杀进程"
  才算（不再被门禁自身退出码 124 误导）。

## v1.19.0 · 2026-09-14

**必需依赖 + OpenSpec 规格层（"不重复造轮子"）**

- **BREAKING**：`TEAM_REQUIRE_MAGIC_CONTEXT` 默认从 `0` 变 `1`；新增 `TEAM_REQUIRE_OPENSPEC=1`、
  `TEAM_OPENSPEC_BIN=openspec`、`TEAM_SPEC_DIR=openspec`。缺任一项 `team doctor` **失败**并给出安装/初始化命令
  （`openspec init --tools none`）；`team paths` 暴露解析结果；`dispatch` 缺依赖时明确警告（不阻断）。
- **OpenSpec 接管规格与变更流程**：本仓库 `openspec/` 落地，`config.yaml` 的 context/rules/operations 写入
  我们的工作规则（验收命令必须可复制可跑、需求必须有可证伪场景、缺陷修复必须写翻转证据、边界必写）；
  8 个 capability 规格（dispatch / verification / board-and-status / watchdog / notify-and-inbox / meeting /
  memory-and-deps / boundary）共 45 条需求 / 77 个场景；`openspec validate --all --strict` 已加入 `TEAM_GATES`
  （在 smoke 之前）。
- 新文档 `references/openspec.md`（分工：规格=必须成立什么，简报=一个工作切片，报告/复验=证据，archive=关闭变更）
  + `workflows.md` runbook 的规格步骤 + 简报/PM 提示词接上变更 id 与场景。
- 顺手修掉一个真实 flake：11b 的"超过配额拒绝拉起"断言依赖"此刻有待办"，会偶发假红；现在先造一条未读通知。

## v1.18.0 · 2026-09-14

**新增 `references/memory.md`：长期 PM 的记忆手册**

- 说清三层记忆的分工：**会话记忆**（magic-context，PM 的快捷方式）/ **落盘证据**（reports、reviews、BOARD、
  threads、DECISIONS —— 唯一被他人和别的工具信任的东西）/ **技能版本状态**（`mark-loaded`、`version --check`、`/reload`）。
- 明确规则：结论必须落盘，"我记得"永远不是证据；**记忆与磁盘冲突时磁盘赢，然后修记忆**。
- 讲清什么该进项目记忆（项目事实、信条里的工作规则、本项目特有的坑）与什么不该（当天的任务状态、秘密、长日志、
  本来就在磁盘上的证据），并指向 `templates/memory-seed.md.tmpl`。
- 讲清生命周期：`/compact`、重启（`pi -c`）、`/reload`、移动 worktree 各会怎样；以及没有 magic-context 时的替代流程。
- SKILL.md 阅读表与 memory-seed 模板头部都加了指向。

## v1.17.0 · 2026-09-14

**文档面全英文收口**（`references/**` + `SCOPE.md`）

- 翻译：`protocol.md`（规则的理由，最长一篇）、`workflows.md`（端到端 runbook）、`troubleshooting.md`、
  `config.md`、`meeting.md`（跨项目会议）、`bootstrap.md`、`SCOPE.md`，以及 `agent-adapters.md` 里残留的中文。
- 结构保真：每篇的标题 / 代码块 / 表格行数与原文一致，行数只随英文变长而增加；规则**理由**逐条保留
  （PM 抽查了 zram 分账、worktree 长期制、forge 403 三处）。
- 同步了 2 条检查中文内容的断言（`不执行`→`does not perform`、`直接用`→`real tools`），语义不变。
- 可机器校验的不变量：`grep -rP '[\x{4e00}-\x{9fff}]' skills/teamsmith/references SCOPE.md` 必须为空。
- 边界（DECISIONS D8）：CLI 输出、`team help`、smoke 断言**标签**仍为中文，属有意保留（要做就是独立的 M4.2）。

## v1.16.0 · 2026-09-14

**安全加固：worker 摘要不再是 shell 代码（V3.0 对抗性复核的 F1–F8）+ monitor 内存/显示安全（F2/F3）**

- **BREAKING（行为）**：通知通道改为**数据通道**——`{summary_file}` 占位符（teamsmith 生成、`%q` 引用）
  与 `team notify <agent> --from-file <path>`；渲染出的提示词里**不再有 worker 可替换的摘要槽位**
  （旧写法让 worker 把摘要写进双引号里，摘要里的 `$(...)`/反引号/引号破出会**真的执行**）。
  旧配置的 `{summary}` 仍可用，但文档与示例默认给出安全写法。
- 模板校验变严：畸形占位符（`{ cwd }` / `{cwd }` / `{{cwd}}` / 未闭合）、纯空白模板、多行模板
  一律**让派单失败**（多行模板此前会把第二行当命令执行）。
- 提示词不再说谎：只有配了 `TEAM_AGENT_CMD` 才提"非 Pi 无自动通知"；notify 模板不可用时不再给 worker 一条空命令。
- monitor（F2/F3）：日志只读**尾窗**（默认 64KiB、硬上限 1MiB，`TEAM_AGENT_LOG_TAIL_BYTES`），
  只认普通文件（FIFO/设备不再可能挂死看门狗），读不到就 `available:false` + 原因；
  渲染前剥掉 OSC/CSI/C0·C1/双向控制字符（此前会把窗口标题、清屏、剪贴板序列喷进 PM 终端）。
- 实测数字：256MB 日志 **584MB → 59.7MB RSS**；64MB 堆上限下 **exit 134 → exit 0**；敌意日志 ESC 字节 **6 → 0**。
- 门禁：smoke 425 断言全绿；新增 M3.2/M3.3 两个 PM 可复跑的独立验证包（`docs/team/reports/M3.{2,3}-*/pkg/run.sh`）。

## v1.15.0 · 2026-09-14

**agent adapter：worker 可以是任意 TUI agent（Pi 仍是默认）**

- 新增四个配置键，**全留空时行为与之前逐字节一致**（Pi 命令、报错文案、断言都不变）：
  `TEAM_AGENT_CMD`（启动模板）、`TEAM_AGENT_NOTIFY_CMD`（回合结束通知）、
  `TEAM_AGENT_LOG_GLOB`（`monitor --activity` 的日志来源）、`TEAM_AGENT_BIN`（就绪/存在性检查）。
- 提示词里的「回合结束通知 PM」示例走 English-first（v1.14.0 之后提示词是英文），示例摘要也给成
  具体的 `T1.1 done: <one-line summary>`（不是字面 `{summary}`：弱模型会把占位符原样执行）。
- 启动模板占位符：`{cwd}` `{session_id}` `{model}` `{provider}` `{prompt_file}` `{prompt}` `{skill_dir}`
  `{notify_ext}` `{extra_args}`；未知占位符 → 派单**直接失败**并列出支持集（不静默）。
  提示词落盘到 `state/prompt-<agent>-<ID>.md`（`{prompt_file}` 指向它，也方便排查“派了什么”）。
- `team doctor` / `team paths` 新增 adapter 行（`built-in (Pi)` 或 `custom: …`）；只有「配了但解析不到
  可执行文件」才 fail，默认路径仍由 `pi` 检查负责。`roster`/`say` 的存活文案也跟着换 CLI 名。
- `team monitor --activity` 配了 `TEAM_AGENT_LOG_GLOB` 就显示最新匹配文件的尾部（无依赖的 `*` `?` `**`、
  `~`、`{agent}`）；没匹配到/没 Pi 会话/没配 glob 都只降级成「无会话」并说明原因，面板不受影响；
  `--json` 多一个 `source: pi|log|none` 字段。
- 新文档 `references/agent-adapters.md`：契约、占位符表、**codex 与 opencode 实测例子**、新 adapter 验证清单、
  以及明确不支持的事（不模拟各家内部回合事件、不从共享日志里分流转、PM 自己仍然是 Pi）。

## v1.14.0 · 2026-09-14

**English-first prompt surface** (README, skill description, every prompt, every template)

- README rewritten in English (capability table + compatibility notes) — this is the public face of the repo.
- `SKILL.md` fully English, including the frontmatter `description` (the trigger text).
- All templates English: PM prompt (with the 5-line creed), bootstrap prompt, task brief, report, AGENTS section,
  PROTOCOL, ROADMAP, OWNERSHIP, memory seed, config.
- The dispatch prompt generated by `scripts/lib/cmd-agents.sh` is now English (identity, reading order, scope
  discipline, red lines, cross-project boundary, delivery process, flip evidence).
- `references/philosophy.md` (the creed) in English; this repo's own `AGENTS.md` section and `docs/team/PROTOCOL.md`
  re-rendered in English.
- Still Chinese (follow-up batch): the remaining `references/*.md` (protocol/workflows/config/meeting/troubleshooting/bootstrap),
  CLI output strings and `team help`, script comments, and the smoke assertion labels.

## v1.13.0 · 2026-09-14

**改名：pi-team → teamsmith**（仓库名同；命令与路径契约不变）

- 为什么：这个 skill 定义的其实是**一个真正负责项目的 agent**（排期/派活/独立复验/合并/留账），
  而不是"更会聊天的 agent 群"；`teamsmith` = 造队伍的人，且不绑任何 agent/TUI 生态。
- **零迁移成本**：命令仍是 `team`；`.pi/team/config.sh`、`TEAM_*`、`docs/team/**` 全部不变；
  `skills/pi-team` 保留为兼容软链 → `skills/teamsmith`；Pi 里 `/pi-team-reload` 仍注册（新名 `/teamsmith-reload`）。
- 旧项目 `AGENTS.md` 的 `<!-- pi-team:begin -->` 标记会在下次 `team init/bootstrap` **就地迁移**（幂等，不重复注入）。
- smoke 新增**名字一致性不变量**：文档/脚本里出现旧名就报红（历史 CHANGELOG 与显式兼容说明除外），
  并带翻转自测（注入旧名必须被抓到）。

## v1.12.0 · 2026-09-14

**依赖收窄（BREAKING）+ PM 信条落盘 + 可选记忆依赖（magic-context）**

### BREAKING
- **看门狗只剩一个后端**：同 session 的 `watchdog` 窗口（`team watchdog up`）。
  容器形态（podman/镜像/socket/`--container`/`TEAM_WATCH_*` 容器键）**整体删除**，`container/` 目录也删了。
  `team watchdog up --container` 会明确拒绝并说明原因（不是静默忽略）。
  理由（信条第 3 条"少管等于可靠"）：容器换来的那点"脱离 tmux 也能活"的存活能力，
  要靠多一层运行时/权限/socket 去换；而 tmux server 没了 PM 也没了，`team up` 一起重建即可。
- **skill 与 forge 完全解耦**：`team doctor` 不再探测 `gh`/`glab`/PAT/host（以前 `TEAM_VCS=github` 缺 `gh` 会 **fail**）；
  派单提示词不再教已删的 `team pr`（**这就是一处真 drift**：v1.11 删了命令，提示词还在教）；
  `TEAM_VCS` 降级为**纯措辞标签**；token 文件键保留但标注"仅供 PM 手动调用工具，skill 不读"。

### 新增
- **`references/philosophy.md`：PM 的信条（8 条）**——交付物必须能被独立验证 / 状态即承诺 / 少管等于可靠 /
  失败是信息（假绿比没做更危险）/ 重复的问题必须变成机制 / 一切可交接 / 长期主义与预算意识 /
  权威来自证据与授权。每条都带"推论"与"反面"。SKILL.md 与 protocol.md 都指向它（冲突时以信条为准），
  `templates/pm-prompt.md.tmpl` 顶部加了 5 行 credo（PM 每次启动都会读到）。
- **magic-context 作为"可选但推荐"依赖**（PM 长期会话的跨会话记忆）：`team doctor` 新增「PM 记忆（可选）」
  三态检查（装了报版本 / 没装只警告 / `TEAM_REQUIRE_MAGIC_CONTEXT=1` 时失败）；
  新键 `TEAM_PI_SETTINGS_FILE`（探测位置，测试用）；`templates/memory-seed.md.tmpl`（项目记忆种子：把跨任务规则写进项目记忆）；
  PM 提示词加"开局先检索既有决策、收尾把跨任务规则记进项目记忆"两条；文档写清边界：**记忆是 PM 的快捷方式，证据仍以落盘文件为准**。
- 环境要求收紧为四项硬依赖（bash ≥4 / git / tmux / pi），可选只剩 `timeout`、`lsof`（+ 推荐的 magic-context）。

### 测试
- smoke：336 断言全绿。新增：容器后端被明确拒绝、`up --print` 指明窗口与周期、
  文档不得再把容器/forge CLI 当依赖、派单提示词不得出现 `team pr`、信条与记忆种子存在、
  doctor 的 PM 记忆三态（用假 settings.json，不依赖真装）。

## v1.11.8 · 2026-09-14

**强复验的假阴性（SIGPIPE）+ 门禁测试场地**

- **修一个静默假阴性**：`team review --strong` 判定「有没有翻转证据」用的是
  `printf '%s' "$报告正文" | grep -q …`。在 `set -o pipefail` 下，grep 命中后提前退出会让 printf 收到 SIGPIPE（141），
  于是**报告越长、证据写得越靠后，越被判成"缺"**（实测：V1.1 报告 7 处「翻转」被判 flip=0）。
  现在改成写入临时文件再 grep。独立包的关键词也放宽到任务书的说法（独立验证包/对抗性包/不复用被测夹具）。
  新增回归断言：300+ 行报告、关键词在结尾 → 必须判「有」。
- smoke 的 tmux 场地显式 `-c "$REPO"`：新加的「进程 cwd 归属」校验本来会把测试自己的 PM 判成 foreign。
- 看门狗断言容忍单拍抖动（最多重跑 3 拍）——消掉一个偶发 flake。

## v1.11.7 · 2026-09-14

**smoke 快慢分层：门禁有 60 秒内的快模式（`TEAM_SMOKE_FAST=1`）**

- 起因：全量门禁要建真实 tmux 场地、拉起假 pi 进程、跑看门狗/容器 dry-run，跑一次几十秒；
  派单/复验时嫌慢就想跳过门禁。
- 新增快模式：`TEAM_SMOKE_FAST=1 bash skills/pi-team/tests/smoke.sh`（或 `TEAM_SMOKE_FAST=1 team smoke`）
  只跑不依赖真进程的段落。需要真进程的 7 段 —— 派单真拉起、close 后窗口、巡检/watchdog、agent 续跑、
  跨 session 打字守卫、say 离线投递、敲门 session 探测 —— 每段都打印 `SKIP（FAST 模式）` + 原因，不静默少跑。
  **身份隔离自检（第 2 节）与文档一致性自检（14b）是纯逻辑，快模式照跑不跳**（安全断言不能被快模式绕过）。
- 新增「快模式自检」（14c 节，只在快模式跑）：①一次真进程段都没执行（假 pi 参数文件 / PM 参数文件 /
  容量日志都不该存在）；②预期跳过的 7 段都在 SKIP 名单里。把分层改坏（FAST 仍跑全量、或把跳过改成静默）时，
  这一节必红 —— 它按“用户要没要快模式”（`FAST_REQ`）判定，所以把内部开关 `FAST` 改成 0 也关不掉它。
- 默认行为不变：不设 `TEAM_SMOKE_FAST` 时断言数量、顺序、退出码与改造前一致（断言标签集合逐条相同）。
  `TEAM_SMOKE_FAST` 只认 1/0（或 yes/no/true/false/on/off），别的值直接退出码 2，不静默掉回全量。

## v1.11.6 · 2026-09-14

**PM 身份归属校验 + 复验的干净度校验（实测踩到才发现的）**

- `team_pm_state` 以前只看「PM 窗口在 + 前台不是 shell」→ **任何** pi 都算本项目的 PM。
  实测现场：smoke 残留的一个 dummy PM（cwd 是已删除的 `/tmp/pi-team-smoke.*/repo`）挂在我
  session 的 `pi` 窗口里，团队工具一直拿它当 PM（叫醒、digest、看门狗判活全打到它身上）。
  现在：读该窗口进程的 cwd（Linux `/proc/<pid>/cwd`，macOS 退 `lsof`），不在本项目（含其 worktree）
  就判 `foreign:<cmd>`；`team_pm_alive` 为假。
- `team up` / `team_pm_start`：PM 窗口被外来进程占用时**不覆盖、也不新开第二个 `pi` 窗口**
  （这正是双窗口/双 PM 的来源），要显式 `TEAM_REPLACE_FOREIGN_PM=1` 才覆盖。
- `team review <ID> --dir`：checkout **脏**（有未提交改动）时拒绝盖章 —— 复验证据必须能复现；
  要跑脏树得显式 `TEAM_REVIEW_ALLOW_DIRTY=1`（这条来自那个 dummy PM 的独立观察）。
- smoke 新增 4 条断言：foreign 判定、`cwd` 归属判定、`team up` 拒绝 + 不新开窗口、显式覆盖生效；
  另加「脏 checkout 被拒」。全量 ✓ 320 / ✗ 0。

## v1.11.5 · 2026-09-14

**按 V1.1 对抗性复验（agent:verify）的 finding 修**

- **复验判定可信度**（最严重的一条）：`team review <ID> --dir <checkout>` 以前只校验"是个 git worktree"，
  拿 **main 的 checkout / 别的任务分支 / checkout 的子目录** 都能拿到 `判定: PASS`，而记录抬头照样写着任务分支。
  现在：必须传 checkout **根目录**；`--dir` 的 HEAD 必须等于任务分支的 HEAD，否则拒绝并给重新准备 checkout 的命令
  （确要复验历史提交：`TEAM_REVIEW_ANY_DIR=1` + `--branch <sha>`）。
- **文档一致性不变量重写**：改用**词边界**（`team[[:space:]]+(merge|pr|gh|gl)`）而不是尾随空格，
  扫描范围补上 `README.md` 与 `scripts/**`；豁免只对"删除词 + 反引号包裹"的说明句生效（不再整行豁免）。
  并新增**翻转自测**：往 skill 沙箱副本里注入 5 类变体（双空格/制表符/反引号紧贴/行尾裸命令/
  同行既有删除词又有真用法），断言检查器必须报红 —— 防止"无残留 ✓"其实是检查器太弱（真树假绿）。
  这条新口径当场又抓出 3 处真残留：`references/protocol.md`、`references/troubleshooting.md`、
  `templates/PROTOCOL.md.tmpl`（都在教已删的 `team gh/gl/pr`）。
- **用法级不变量**：文档里出现 `team review <ID>` 就必须带 `--dir`（`references/workflows.md`
  与仓库 `README.md` 之前还在教旧签名 + 已删的 `team merge`）。
- 复验记录里 PASS 清单不再教已删命令（改为「squash 到保护分支并 push 之后再 `board set done`」）。
- `pi` 不在 PATH 时 smoke 不再级联 14 条红：改用统一的假 pi（对 `--version/--help` 给出像样回答），
  无 pi 环境实测 ✓ 311 / ✗ 0（原来 ✓ 280 / ✗ 14）。

## v1.11.4 · 2026-09-14

**修一个会把 PM 自己打死的 bug：测试隔离 + 破坏性 tmux 守卫**

- 事故：V1.1 复验的门禁（全量 smoke）从 PM 的 Pi 会话里跑，继承了 `TEAM_ROOT` →
  `team` 读到**真实项目**的配置（session=`this-project`、pm_window=`pi`）→ smoke 里的
  tmux/watchdog 段落作用到真实 session 上：空目标的 `tmux respawn-pane -k -t ""`
  （tmux 里等于"当前 pane"）杀掉了 PM 自己的 pi 进程，真实 session 的 dev/verify/watchdog 窗口一并消失。
- 修复：`team_assert_own_session`（cwd 仓库 == TEAM_ROOT 仓库 + session 显式/等于项目名）、
  四个安全 tmux 包装（拒绝空目标）、`init/bootstrap` 的 session 探测守卫（pane 目录必须在项目内）、
  `tests/smoke.sh` 身份隔离自检 + 危险助手防空目标。
- 新增 4 条断言（继承 TEAM_ROOT 不改根解析 / 别的项目里的 up 被拒 / 空目标被拒 / 探测守卫生效）。

## v1.11.3 · 2026-09-14

**文档与代码对齐（把 v1.10/v1.11 的残留清干净）**
- 起因：一份会话里加载的 SKILL.md（v1.10 era）仍写着 `team merge` / `team pr` / `team gh` / `team gl` /
  `review <ID> [--branch]` / "token 只由 wrapper 注入" / bootstrap "建每个 agent 的 worktree"。
  核查后发现**磁盘上也有同类残留**（SKILL.md 7 处、references 4 处、templates 3 处），已全部改为
  "PM 直接用 git/gh"的说法。
- 新增 smoke 不变量：**文档/模板里不得再出现已删除的命令**（`team merge`/`team pr `/`team gh `/`team gl `/`forge.sh`），
  否则用例失败 —— 防止"代码删了、文档还在"这类漂移再次发生。
- `team watch`：每次 tick 都打印一行结论（`watchdog: 无待办（PM 在跑：不打扰）` / `有待办 … 已提醒` / `已拉起`），
  日志仍保持去重（不刷屏）；便于人看与脚本断言。
- smoke 的 `make_pm_idle` 改为**轮询** pane 落回 shell（不再靠固定 sleep），消除偶发 flake；连跑 3 次全绿。

## v1.11.2 · 2026-09-12

**`/reload` 的语义说清 + 自动重读**
- 事实（读 Pi 实现确认）：`/reload` 会重新发现 skills、重建 system prompt（清单与描述）并清扩展缓存，
  **但不会改写对话历史里已经 `read` 过的 `SKILL.md` 正文** —— 那段旧文本仍在 context 里。
- 因此：reload 后需要**重新读一遍** `SKILL.md`。扩展现在会在 `session_start(reason="reload")` 时
  自动发一条 follow-up（`triggerTurn`）提示 agent 重读，并顺手清掉 `state/reload-requested` 标记
  → 不需要人提醒、也不需要 agent 自己记得。
- `team version --check` 仍是发现"我是旧的"的入口；`mark-loaded` 记录新版本。

## v1.11.1 · 2026-09-12

- **自解释的破坏性变更**：已删除的命令在最需要的地方给出替代做法 ——
  `team merge` / `team pr` 提示用 git/gh 的完整步骤（含 forge-first 顺序与 `board set done` 前提），
  `team gh` / `team gl` 提示直接用真实工具并给出带 token 注入的示例；
  未知子命令提示 `team help` 与 `team version --check`
- 若本会话加载的版本早于磁盘，上面这些提示会附带一句「输入 /reload 刷新 skill 描述」
  → **别的项目不需要人额外通知，也不需要专门迁移说明**：`/reload` 一次即可，漏了也会在报错处得到指引

## v1.11.0 · 2026-09-11

**收窄到"不包装已有工具"（用户原则）**
- **删除** `team merge` / `team pr`（连"打印食谱"也算包装）：合并与开 PR 由 PM 直接用 git/gh/glab/tea/网页；
  步骤写进 `SKILL.md`、`references/workflows.md`、`references/protocol.md §8h`
- **删除** `team gh` / `team gl` 透传与 `scripts/lib/forge.sh`（token 只作为项目配置；PM 自己注入）
- `team review <ID>` 现在**要求 `--dir <PM 准备的独立 checkout>`**：skill 只跑门禁 + 写证据，不碰 git
- `team add-agent` / `bootstrap` 默认**只打印** `git worktree add` 命令（git 归 PM）；
  想让它代建加 `--create` / `--create-worktrees`；`dispatch` 不再代建 worktree
- `team close <ID>` 也彻底不碰 git（不再 `--delete-branch`；只在输出里提示 PM 自己跑 switch/删分支）
- 保留（这些不是已有工具的包装）：任务书/看板/线程/报告/收件箱/digest、派单与提示词、
  看门狗与巡检、容量守卫、监视器、跨项目会议、版本与更新

## v1.10.0 · 2026-09-11

**分工变更：git 与 forge 写操作归 PM，skill 不再代做**
- `team merge <ID>` / `team pr <ID>` 由"执行合并/建 PR"改成**打印可复制粘贴的食谱**：
  - `merge`：在主工作树 squash 合并（含 lockfile 用 `--theirs` 的处理提示）→ push → `board set done`
    → 删分支（可选）；给了 `--pr N` 时按 **forge-first** 排序（先合 PR，再 `fetch + merge --ff-only`）
  - `pr`：push 分支 + 建 PR/MR 的命令
- `team dispatch` 不再自动建/切分支：只**检查**工作树（不在保护分支上、不脏），否则拒绝并给出该跑的 git 命令
- `team close` 只动 BOARD/窗口/状态，不再切/删分支（只提示）
- 删除 forge 写操作（`forge_open_pr` / `forge_merge_pr` / `forge_pr_record_and_close`）；
  `team gh` / `team gl` 变成**只读透传**，写命令直接拒绝并指路食谱
- **forge 无关**：`TEAM_VCS=local|github|gitlab|other`；非 GitHub/GitLab 可用 `TEAM_PR_CMD` /
  `TEAM_MERGE_PR_CMD` 写命令模板（占位符 `{branch} {base} {title} {pr} {body}`），skill 只负责渲染
- 任务书文件名：非 ASCII（中文）标题的 slug 退化为 `task`，不再出现 `T1.1-.md`

## v1.9.0 · 2026-09-11

**更新分发与版本自检（新）**
- `team mark-loaded`：把本会话加载的 skill 版本 + 指纹（SKILL.md+extension 哈希）记进 `.pi/team/state/pm-loaded.env`
- `team version [--check]`：磁盘代码版本 / SKILL.md 版本 / CHANGELOG 版本 / 本会话加载版本 + 结论与生效方式
- `team changelog [--since X]`、`team reload [--done]`
- 扩展新增命令 `/pi-team-reload` 与工具 `reload_skills`：PM/agent 可自助刷新 skill（等价 `/reload`）
- `digest` / `doctor` 增加"skill 版本 vs 本会话"提示行
- 依据（读 Pi 实现确认）：`/reload` 会重新发现 skills 并重建 system prompt（`available_skills`），
  同时清扩展模块缓存并重新解析 CLI 传入的 `--skill`/`-e` 路径 → 文档与扩展都能热更新；
  `scripts/**` 本来就每次现读盘

**合并顺序修正（CEP 实测，重要）**
- `team merge --pr N` 改为 **forge-first**：先让 forge 合 PR/MR（历史保留真合并提交与 PR 链接），
  成功后 `git fetch && merge --ff-only` 快进本地保护分支；失败才回落到本地 squash+push+留言+关 PR
- 失败提示不再甩锅权限：打印 forge 的真实错误，并按内容区分「不可合并（冲突/已被推进）」与「权限」

**`team say` 投递校验（CEP 实测）**
- 发送后比对 pane 内容指纹确认送达；没动静就补发 Enter、再整条重发一次；仍未确认 → 明确报"投递未确认"
  并写明消息已落收件箱 + 手工兜底命令（不再假报成功）
- agent 没在跑（窗口不在 / pi 已退出）时不再硬失败：消息落收件箱 + 提示 `team resume --agent`
- 新增 `--no-verify` 跳过校验

**跨项目会议**
- 新增 `meeting peer <slug> <项目>:<session>`（事后登记 session）与 `meeting knock <slug>`（重敲最后一条）
- 敲门失败输出五步排查清单（全局开关 / 对方 session / session 是否存在 / PM 窗口是否在跑 pi / 边界守卫）

## v1.8.0 · 2026-09-11

- **跨项目会议模式**（peer 交流，不是指令通道）：`meeting open/say/read/list/inbox/propose/agree/close`
  - 共享区 `~/.pi/team/meetings/<slug>/`（两个项目之外）；transcript 是唯一真相，先落盘再（可选）敲门
  - `intent` 白名单 `info|question|report|proposal|request` —— 机制里没有 command/order
  - `--as-user` 仅人类终端可用；共识需双方各自 `agree`；TTL 72h、每边 20 条上限；close 后冻结
  - 跨 session 打字默认一律拒绝，唯一例外＝已登记会议的敲门
- 修复：新建 tmux 窗口瞬间 `pane_pid` 可能是 tmux 自己（`[tmux: server]`）→ 窗口被误判"忙"、PM 拉不起来

## v1.7.3 · 2026-09-11

- `forge_gitlab_api` 按调用自动选 Content-Type（`--data-urlencode` → 表单头），修 GitLab 开不出 MR
- 派单解析 `pi` 绝对路径 + 校验存在性（修 `pi: command not found` 竞态）
- `team_render` 不再走 sed 并关掉 bash 5.2+ 的 `patsub_replacement`（修 `TEAM_GATES="a && b"` 被写成 `{{GATES}}{{GATES}}`）
- 非任务交付物不再被当待复验；`team resume` 支持位置参数

## v1.7.2 · 2026-09-11

- **BOARD 的 done 只在「merge + push 都成功」后写**；任何失败都还原状态并给恢复步骤
- `--pr` 自动带 `--push`；`--prefer-theirs <path>` 解决 lockfile 冲突；merge 前校验分支存在

## v1.7.1 · 2026-09-11

- merge 失败列出未合并文件（UU/AA/…）+ `--no-renames`
- BOARD 解析按表头名定位（容忍手工加列）；`board set` 只改状态列
- 「待复验」收紧为真任务报告；结项报告进「忽略的非任务报告」
- 翻转证据（修复前红→修复后绿 / 破坏实现→守门测试失败）写进任务书/报告模板与派单提示词

## v1.7.0 · 2026-09-11

- 容量口径：zram 不当额度（硬线＝MemAvailable + 磁盘 swap 空闲；zram 只警告）
- 分支模型：`TEAM_BRANCH_MODE=task`（默认，一任务一分支）
- 门禁硬超时 `TEAM_REVIEW_TIMEOUT`（超时判 `TIMEOUT`→FAIL）；`review --strong`
- 模型并发限额支持通配（默认 `kimi-coding/k3=2 openai-codex/*=1`）
