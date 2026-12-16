# P543 · 普通安装、Pi 与项目依赖调查

agent: dev · status: DELIVERED（只读探索） · time: 2026-12-16T07:10Z

branch: `task/P543-runtime-and-package-dependencies-explore` · PR/MR: -

**结论：可以让普通安装不带 Teamsmith 的维护测试，但不能直接删掉包里的 `tests/`；也不能把 OpenSpec 的诊断降级当作项目已停用 OpenSpec。** `review` 会读测试预算，`doctor` 会检查性能脚本，派单磁盘不足时会给用户测试目录里的清理命令。Magic Context 没启用时，损失的是 PM 的跨会话检索，不是 Pi 启动、派单或收件箱。七个非 Pi 相关设置都是现行代码会读的设置；其中 `TEAM_PM_RESUME_ARGS` 也用于原生 Pi，不能跟着非 Pi 启动模板一并移除。

唯一交付物是 `docs/team/reports/P543-dev.md`。已发布标签目标 `1aa63294`、派单起点 `c90cb892`、验收比较起点 `47390459`。标签到派单起点的 `package.json`、安装器、入口、`skills/`、README、CI 和正式规格无差异；本报告源码行号两处通用。起点另有 P541/P542 的活动方案，引用它们只为标出分工。按[探索阶段](../../../skills/teamsmith/references/openspec.md#L36-L45)完成取证；跟踪树中无本项目生成的 explore 指引，本单不生成、不执行 OpenSpec 阶段命令，不属于实现/验证/归档评分。

## 1. 安装包：先搬开运行中的引用，再少带文件

**0.5.0 的测试目录为 180 个文件、5,631,500 字节，占解包字节 56.86%、文件数 60.61%。** [发布前实装记录](V222-verify.md#L16-L43)给出 297 文件、9,903,556 解包字节、3,126,175 下载包字节；[发布回执](../reviews/release-0.5.0.md#L3-L7)记录正式包与实装原包逐字节一致。[原有统计](../ROADMAP.md#L42)可用标签对象复算：`skills/` 的 293 文件，加 `bin/team.mjs`、`install.sh`、README、LICENSE 和 `package.json`，扣掉 `skills/teamsmith/scripts/panel/.gitignore` 一个 27 字节条目，得到与实际清单总数及总字节同时吻合的 297 / 9,903,556。只读重算，不打开旧私有包、不重新打包或下载；56.86% 不是可承诺的压缩包降幅，也不是最终排除量。

| 入口 | 实际读什么 / 普通用户会遇到什么 |
|---|---|
| npm / Pi 包 / 源码和项目内安装 | [包清单](../../../package.json#L24-L38)整体收录 `skills/`，Pi 由包声明发现 Skill，npm 仅提供 `team`；[Node 入口](../../../bin/team.mjs#L19-L52)转调 Bash，没有安装脚本去跑测试。源码 [install.sh](../../../install.sh#L31-L75)按 Skill 整目录链接/复制，`chmod` 提到 `tests/smoke.sh`，实际自检只跑 `team version`；[项目内安装](../../../skills/teamsmith/scripts/lib/cmd-init.sh#L131-L157)链接整目录，`--copy` 只排除 `.git/` 和 `node_modules/`。所以只改 npm 包清单不会让源码的复制安装变轻；链接本身不复制内容，也不应把维护者在源码树直接跑测试判为异常。 |
| 真正要随装的运行资料 | 保留 Bash/JS 实现与共用锁库、运行中的 [Pulse bundle](../../../skills/teamsmith/scripts/lib/cmd-watch.sh#L2169-L2209)、Pi 扩展、Skill/指引与初始化模板。[init](../../../skills/teamsmith/scripts/lib/cmd-project.sh#L349-L366)还从 `scripts/starter-task-labels.tsv` 建项目初始标签；[配置和项目文档](../../../skills/teamsmith/scripts/lib/cmd-project.sh#L518-L562)也确实由模板渲染。当前[发布规格](../../../openspec/specs/init-skill/spec.md#L364-L394)保护一个 CLI、必要 Skill/标签目录和不发布账本/OpenSpec 树；不能据此把运行资料一并归为测试。README 第 33 行把正式规格列入“产品”，不是 npm 已包含规格的证据。 |
| `team review` | 在独立检出执行项目给定的 `TEAM_GATES`，不是固定运行 Teamsmith smoke；接口在[执行和排队](../../../skills/teamsmith/scripts/lib/cmd-review.sh#L1068-L1109)。不过写等待/持有诊断时两次读工具自己的 `tests/smoke.sh`、`tests/section-budgets.tsv`，与实际项目命令无关；[缺文件时](../../../skills/teamsmith/scripts/lib/gate-lock.sh#L553-L569)预算/段数会回为 `0`，不会因为这两个文件缺失而直接拒绝执行项目命令。这是运行时诊断耦合，不是项目验收必须随装整套测试的理由。[两处调用和实际执行](../../../skills/teamsmith/scripts/lib/cmd-review.sh#L1211-L1255)均须对 P541 合并版重核。 |
| `team doctor` / 清理 | [`doctor`](../../../skills/teamsmith/scripts/lib/cmd-project.sh#L790-L815)只查 `perf.sh` 是否存在，缺失会误劝重新安装，不是性能实测也不是硬失败。真实派单会查[磁盘余量](../../../skills/teamsmith/scripts/lib/cmd-agents.sh#L1369-L1376)，[报错](../../../skills/teamsmith/scripts/lib/common.sh#L4482-L4526)指向 `tests/tmp-hygiene.sh --status` / `--sweep`。这两种用法是用户能实际用到的排查与安全回收，和同一脚本的 [`--lint` / `--self-test`](../../../skills/teamsmith/tests/tmp-hygiene.sh#L1924-L1934)不同；其[共用的根与锁解析](../../../skills/teamsmith/tests/tmp-hygiene.sh#L62-L89)已经在产品库。先保住唯一清理入口：普通安装仍需要时保留现有工具，或先迁出实际运行部分并改指向；只在维护检出需要时也必须给有对应入口的排查路径，不能留下一个不存在的命令。`team reap` 是[席位进程清理](../../../skills/teamsmith/scripts/lib/cmd-reap.sh#L162-L195)，不是回收测试临时目录的替代品。 |
| `team smoke` / `team test` / `team perf` | [命令分发](../../../skills/teamsmith/scripts/team#L168-L175)和[实际转发](../../../skills/teamsmith/scripts/lib/cmd-docs.sh#L168-L180)都要求安装源的测试脚本存在；只排除文件会把公开入口变成“缺文件”，连 `team perf --help` 也到不了脚本。整套 smoke、性能测量、选段/预算表、快照/模拟工具、发布自检都可留在同版本维护检出；[CI](../../../.github/workflows/gates.yml#L239-L247)本来就在源码检出调用 smoke，[性能](../../../.github/workflows/gates.yml#L319-L341)另跑，参考环境依赖源码里的 `ci/Containerfile`、结果不作正确性判定。`npm test` / `npm run gates` 是源码维护脚本，不是 npm 安装步骤。 |

推荐不另建测试安装器或第二个包：先让普通验收的记录和 `doctor` 不依赖测试存在，修好磁盘不足时的清理路径；再让既有 smoke/perf 入口在维护检出照旧、普通安装明示去哪里跑。现有 [`install-shape`](../../../skills/teamsmith/tests/install-shape.sh#L551-L576)已有包清单、实装入口；下一阶段复用一次固定候选包核对清单、普通安装的帮助/init/doctor/独立项目验收及一个清理回执，避免重复打包安装来证明同一件事。已配置 `TEAM_GATES` 直接引用旧安装目录的 `tests/`、或人员日常从副本跑 `team smoke` 的路径会失效；先提供同版本维护检出路线，不自动改项目门禁，不随包拆分撤销已有安装方式。

## 2. 七项非 Pi 相关设置：都有运行读点，但不是对外兼容保证

| 设置 | 配了之后实际改变什么 | 原生 Pi 边界 |
|---|---|---|
| `TEAM_AGENT_CMD` | worker 的自定义启动模板，走占位符检查、调用方可执行文件解析和窗口启动。[启动分支](../../../skills/teamsmith/scripts/lib/common.sh#L6633-L6669) | 空值使用 `TEAM_PI_BIN` 和已选模型、provider、SID，传 `--skill`，注入通知与后台扩展。[原生参数](../../../skills/teamsmith/scripts/lib/cmd-agents.sh#L54-L67) |
| `TEAM_AGENT_BIN` | worker 启动预检、就绪/存活身份和孤立席位判断使用它；顺序为显式值、模板首词、Pi，显式指另一个程序不改模板。[预检](../../../skills/teamsmith/scripts/lib/cmd-agents.sh#L995-L1015)、[进程识别](../../../skills/teamsmith/scripts/lib/common.sh#L2854-L2873)、[取值](../../../skills/teamsmith/scripts/lib/common.sh#L6732-L6741) | 单独设置可改变诊断/身份判定，却不替换上行原生 Pi 的启动二进制；不能据 `doctor` 的路径断定实际跑的是谁。 |
| `TEAM_AGENT_NOTIFY_CMD` | 只在自定义启动模板同时生效时，给 worker 一条手动执行的通知命令；摘要先落文件，配置坏则让 worker 写进报告。[提示词](../../../skills/teamsmith/scripts/lib/cmd-agents.sh#L101-L130) | 原生 Pi 的回合结束事件走 `team-notify.ts`，不会照跑该配置。若自定义命令调用通用 `team notify --from-file`，仍走原收件箱与投递，不是另一个收件箱。[通用发送](../../../skills/teamsmith/scripts/lib/cmd-agents.sh#L2244-L2325) |
| `TEAM_AGENT_LOG_GLOB` | 给 monitor/Pulse 活动流备用文本日志；读不到 Pi 会话时可显示匹配文件尾部，不等于恢复会话、理解事件或自动通知。[传参](../../../skills/teamsmith/scripts/lib/cmd-watch.sh#L1175-L1215)、[读取优先级](../../../skills/teamsmith/scripts/monitor.mjs#L520-L549) | 仍先读 Pi 会话数据，备用日志不应改变 Pi 活动流。 |
| `TEAM_PM_CMD` | `up` 和 Pulse 恢复有待办的 PM 共用启动函数；自定义模板共用 worker 的展开规则，并记录启动失败证据；不是另一个 PM 生命周期。[实际调用](../../../skills/teamsmith/scripts/lib/cmd-watch.sh#L404-L439)、[渲染](../../../skills/teamsmith/scripts/lib/common.sh#L3678-L3731) | 只有原生入口定向注入 PM 的 `team-bg`、`team-inbox-watch`、`team-reply`、`team-remind`；自定义启动不等于具备这些功能，Reminder 专用恢复还明确拒绝自定义命令。[原生参数](../../../skills/teamsmith/scripts/lib/common.sh#L3386-L3412)、[诊断](../../../skills/teamsmith/scripts/lib/cmd-project.sh#L960-L1010) |
| `TEAM_PM_BIN` | PM 启动校验及进程识别的独立二进制，顺序为显式值、PM 模板首词、Pi。[解析](../../../skills/teamsmith/scripts/lib/common.sh#L3430-L3477)、[存活识别](../../../skills/teamsmith/scripts/lib/common.sh#L2679-L2696) | 即使 `TEAM_PM_CMD` 为空，原生参数分支也使用它解析出的程序；另有 PM 收件箱监视与提醒诊断看该项。不是纯文档字段，不能无声删除或改解释。 |
| `TEAM_PM_RESUME_ARGS` | 自定义 PM 只有在模板有 `{resume_args}` 时才会带上；没有则明确提示不续历史，从项目记录交接。[续跑报告](../../../skills/teamsmith/scripts/lib/common.sh#L3735-L3759) | **也用于原生 Pi**：本次明确 fresh 优先，其次显式 `TEAM_PM_SESSION_ID`，再是本项，最后 `-c`；受现有会话身份检查，不能把原生续跑重置当作只删非 Pi。 |

共用且应保留的是：项目/窗口/进程身份、任务分支、会话选择和启动证据、项目记录及通用收件箱/投递。Pi 专用的是回合结束自动发信、收件箱唤醒、后台作业、关键回复和提醒注册；[回合结束实现](../../../skills/teamsmith/extension/team-notify.ts#L469-L488)与[发送到队列](../../../skills/teamsmith/extension/team-notify.ts#L729-L759)均来自随装扩展，而不是 Magic Context。自定义模板写 `{bg_ext}` 仅代表作者选择读该扩展，不证明别的 CLI 能加载。真正“预留”的是**非 Pi 对外支持**：worker 四键在新项目不提问，当前模板/配置及[规格](../../../openspec/specs/memory-and-deps/spec.md#L445-L490)仍声明为空的预留接口；PM 三键有[现行启动规格](../../../openspec/specs/agent-adapters/spec.md#L61-L85)。[历史文档](../../../skills/teamsmith/references/agent-adapters.md#L563-L606)记有两种非 Pi worker 当时跑通的记录，[维护测试](../../../skills/teamsmith/tests/smoke.sh#L5025-L5041)另有 PM 测试替身；两者都不能推断正在用的外部项目或当前兼容范围。若后续收束自定义分支，先定非空旧值的迁移/拒绝方式并点名影响，不在 `up` 或 `resume` 时悄悄换成 Pi；已有 Pi 模型、SID 和发布证据仍用原实现，不增一层适配管理。

## 3. Magic Context 推荐与 OpenSpec 项目选择不是同一个开关

| 路径 | Magic Context | OpenSpec |
|---|---|---|
| 首次初始化 | [README](../../../README.md#L117-L140)及[PM 启动指引](../../../skills/teamsmith/templates/pm-prompt.md.tmpl#L19-L24)已说推荐；[初始化 Skill](../../../skills/teamsmith-init/SKILL.md#L25-L66)仍按必需依赖说明。`team init` 渲染的[配置](../../../skills/teamsmith/templates/config.sh.tmpl#L116-L123)与[缺省值](../../../skills/teamsmith/scripts/lib/common.sh#L1075-L1092)都是 `1`；[bootstrap](../../../skills/teamsmith/scripts/lib/cmd-bootstrap.sh#L338-L347)缺失只告警，不安装扩展也不挡初始化。 | 同一配置/缺省值也是 `1`。初始化把说明和项目门禁写入文件，不代跑 `openspec init`；生成项目规格根及 Pi 阶段命令是在说明里另外执行的步骤。`team init`/`bootstrap` 的项目门禁沿用显式配置或项目自己的 `verify`/`test` 推断，不会自动前置 OpenSpec。[门禁推断](../../../skills/teamsmith/scripts/lib/cmd-project.sh#L171-L193) |
| 日常与诊断 | [`doctor`](../../../skills/teamsmith/scripts/lib/cmd-project.sh#L816-L847)默认判缺失失败，`=0` 时缺失只警告；[探测](../../../skills/teamsmith/scripts/lib/common.sh#L6748-L6781)只匹配选定的 Pi 用户 settings 文件并读相邻 npm 包的版本，不核项目 settings 的实际启用状态，也不问当前 PM 是否已加载工具；另有插件清单读项目和用户两级，这不是同一个可用性判定。没有扩展时照常打开看板、读项目记录、运行 PM；PM 要从 `DECISIONS.md`、线程及项目文件接手，不能用 `ctx_search` / `ctx_memory` / `ctx_note` 代替。 | `doctor` 分别查 CLI 能否解析（并尝试读版本）与规格目录是否存在；通过不保证有完整规格/阶段指引，也不保证门禁能跑。`=0` 也不阻止 Pulse 查询；[看板数据](../../../skills/teamsmith/scripts/lib/cmd-watch.sh#L1399-L1477)有目录会先尝试 CLI，失败退回扫描；没目录时规格/变更区无数据，不等于普通看板和任务记录失效。 |
| 派单与收尾 | [`team_required_dep_issues`](../../../skills/teamsmith/scripts/lib/common.sh#L6810-L6826)只在 `=1` 时列缺项；[派单](../../../skills/teamsmith/scripts/lib/cmd-agents.sh#L1402-L1413)通过主要判定后才打印，不阻断。`=0` 不安装、不开关 Pi 扩展、不补上下文，也不控制自动通知。 | 提醒同样不拦派单，但[派单独立判定](../../../skills/teamsmith/scripts/lib/cmd-agents.sh#L1310-L1321)仍检查任务关联：现行无 change 的任务必须有[磁盘上解析得到的 `specs:` 或带理由的 `anchor: none (infra)`](../../../skills/teamsmith/scripts/lib/common.sh#L5484-L5542)，否则通常在开窗前被拒。不能让没有规格的**普通业务任务**都谎称基础设施或一律 `--force`。有 change 的任务仍看并行修改范围/验证者；[变更完成](../../../skills/teamsmith/scripts/lib/common.sh#L5910-L5967)还会读本地清单，归档阶段有专属证据。装了 CLI 但没有项目规格，不会补齐这些磁盘输入；缺 CLI 但规格文件在，则并非所有关联任务都不能派。 |
| 独立验证 | `review` 没有 Magic Context 专用步骤；配置/源码可见不等于真实 Pi 已加载。跨会话检索和通知独立，应分别实测，不让插件缺失抹去已有的团队证据。 | `review` 照常跑该项目的 `TEAM_GATES`。写了 `openspec validate …` 的项目，即使 `TEAM_REQUIRE_OPENSPEC=0` 也会真的运行该命令；缺工具或校验失败照常记失败。五阶段原生校验、测试场景、合并版本实测和归档的责任由[现行指引](../../../skills/teamsmith/references/openspec.md#L36-L60)区分，没生成 verify 指引也不等于验证获免。[缺失处理](../../../skills/teamsmith/references/openspec.md#L201-L229) |

所以 Magic Context 推荐化可以只改缺失的解释与诊断策略，用现有探测和项目记录，不接管 Pi 插件安装或历史。OpenSpec 选择要前后一致：新项目不用时，让普通任务按任务书/独立验收/交付记录完成，不要求伪造规格关联，不宣称做过五阶段；选择继续用的项目保留当前约束。不用时应处理新项目生成的说明、派单和已经声明的门禁三个实际分岔；`TEAM_REQUIRE_OPENSPEC` 现意是诊断要求，[配置定义](../../../skills/teamsmith/scripts/lib/cmd-config.sh#L73-L79)亦不允许通过普通 `team config set` 写它。不能无声把老项目的 `=0` 解释为“不启用”，尤其是尚有 active change、原生阶段指引、含 OpenSpec 的门禁或自写 AGENTS 的项目。先核现有配置来源和项目是否已按 OpenSpec 工作，后续方案再定如何通过现有初始化/项目配置明确选择；不建替代规格系统，不变更本仓 OpenSpec。

## 4. 最小交付顺序与交叉点

1. **先解除正常使用对测试文件的引用，再调整安装内容。** 以 [P541](../tasks/P541-scope-review-queue-by-project-apply.md#L14-L22)合并后的普通 review 为准重核两处预算读点：它负责同仓排队、大套件及嵌套，不由拆包方案另写锁服务或猜门禁文本。用一次匹配的包证明普通验收不借测试文件、维护检出仍能跑原入口、旧 `TEAM_GATES` 不自动改。止损点是出现普通安装报缺文件或验收停跑，停止排除，不动项目配置。
2. **Magic Context 推荐化可独立交付。** 与 [P542](../tasks/P542-split-guidance-by-role-apply.md#L14-L22)同步哪份指引负责初始化、设置和 PM 接手；不复制说明、不抢改其入口、模板或检测指纹。后续要分别观察无插件的 Pi 仍能派单、通知、恢复，以及已启用的 PM 实际能查上下文；仅文件存在/版本字符串不能验收。常驻进程仍用旧启动参数，不因装了新包就算生效。
3. **OpenSpec 项目选择单独交付。** 基于 P542 完成后的四类指引更改新项目的选项与对应说明，然后在同一派单入口对照“从未初始化 OpenSpec 的普通业务任务”与“已有活动变更／门禁的项目”；后者既不应被自动降级，也不用重新初始化或改已有规则。验收要实际核执行命令和结果，不从 `doctor` 反推。
4. **非 Pi 收束最后动启动/恢复。** P542 明确保留 Pi `--skill`、自定义模板参数和旧项目显式采用；本调查不改变它。先核旧七键里的非空行为，再讨论哪些自定义功能不再提供；保留原生启动、续跑和通知证据。用一次独立真实 Pi PM 和 worker 的启动/续跑、实际收件箱与相关定向扩展记录核实；不把测试替身、一次 `--print` 或诊断行当成成功启动。

## 本次验证与未验范围

- `git diff --check 47390459 HEAD`：初次指出报告第 3 行有行尾空格（退出 2）；去掉后退出 0、无输出。
- `git diff --name-only 47390459 HEAD`：退出 0，8 个路径中 7 个已在派单起点（P541/P542/P543 任务书和 BOARD/DECISIONS/OWNERSHIP/ROADMAP）；`git diff --name-only c90cb892 HEAD` 只输出 `docs/team/reports/P543-dev.md`。
- 用 Python 逐个解析报告的相对链接，`git show c90cb892:<路径>` 读取并核对行号：68/68 有效。

标签统计实跑：`git ls-tree -rl v0.5.0 -- skills bin install.sh README.md LICENSE package.json`，按上述范围求和得到 `pack-reconstruction=297 9903556; tests=180 5631500 (60.61% paths, 56.86% bytes); rest=117 4272056`。

未跑产品、安装、初始化、验收套件、模型、网络、清理或共享锁；以上运行路线是源码结论，只有已注明的 0.5.0 取自先前发布实测。没有新增变更方案，不涉及故意改坏再恢复的证据。公开记录禁词扫描按任务书未执行：本单只核文档与 Git 差异，不读取本机名单、不运行其他任务检查；报告不含真实用户名、其他项目名、绝对家目录或凭据。未推送、未合并、未改项目状态。
