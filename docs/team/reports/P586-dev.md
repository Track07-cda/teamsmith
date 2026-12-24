# P586 · 落实容器化自主验收与及时清理通用指引

agent: dev · status: 作者范围交付，待非作者验收 · 2026-12-23 UTC
branch: `task/P586-isolate-agent-acceptance-apply` · PR/MR: -

**针对 V259 对 `db39c1cfc` 的原生候选 FAIL，本次仅修订日常 `SKILL.md` 新增清理段和本人报告：直接写明没有仍在使用的人或进程、没有待收结果、整份副本后续不再需要、没有独有内容且工作目录状态干净。真正的用户确认条款 `:258–259` 字节和位置均未变。** 未改测试、确认判据或其他运行逻辑，未重跑第 19 组或任何行为验收，待非作者复核。其余 P586 范围保持前次结果，相对固定基准仍为八个文件。

## 10:05 原生候选退回与文字修订

- `reviews/P586.md` 记录 `db39c1cfc` 的第 19 组 `rc=1`。新增清理段同时写 `no users` 和 `confirmed clean`，使原文与未改副本都被误认作用户确认段；真正条款是该文件 `:258–259` 的 `valid confirmation`、`The user confirms` 与 PM 代理条件。
- 修订后的清理段不再使用这对简略表达，逐项写明占用者、进程、待收结果、证据保存、整份副本后续不再需要、暂存/未暂存/未跟踪/忽略内容无独有项，以及临时 Git 工作目录状态干净。整份副本不再需要与无独有内容是两个独立条件，干净副本若预留下一轮仍需保留。
- 静态逐行比较确认文件总行数不变，`:258–259` 与 `db39c1cfc` 逐字相同；清理段本身不再含 `user` 或 `confirm`。没有移动或改写真正确认条款，没有为通过检查添加关键词。
- 同类文字检查：PM 模板 `:139` 仍有 `no users or pending results` 的占用者简写，但没有同段的 `confirmed clean`；本轮按“其他文件先不改”保留，是否另案统一交 PM。缺模板短提示使用中文列出占用、待收结果、后续需要及独有内容，执行者页和 §F 不含这对组合。

## 1.1 · 实际版本与共用文字取舍

- 首轮实施基线为 `c94a79a4c8bb1c10e83df4ffe03e953f6a1dc5d4`，工作树起初干净。OpenSpec `list --json` 的 root 为本工作树，`status --change isolate-agent-acceptance --json` 指向本工作树的 change，`instructions apply --change isolate-agent-acceptance --json` 返回 6 项、完成 0 项；本单只做 1.1–2.2。实际工具为 Node v24.22.1、OpenSpec 1.16.0。
- **P585 / 普通流程**：首轮核对时 `a3defe3bafa7..c94a79a4c` 对本案目标文件无差异；固定基准 `b81e83c66` 也尚未落普通流程选择。保留现有任务书、派单、恢复及候选/合并两轮验收文字；新方法只约束另获授权的 Agent 自主行为实测，不把 OpenSpec 或容器变成普通任务前提，也不替 P585 写流程选择。
- **P576 / 记忆接手**：`c3838289` 是另一项工作的比较版本，不是当前基线。首轮报告误写“保留当前……逐箱确认”，现予更正：当前正常 PM 模板和缺模板短提示仍只有 `team inbox --ack`，逐箱确认属于尚未合入的 P576，不能当作既有结果。本案只在现有委派、交付段补自主验收及副本责任，不改收件读取、原文核实、后来消息处理、任务身份或恢复逻辑；已有 `ctx_search` / `ctx_expand` 入口和磁盘交接保持原样。
- **P581 / 适配说明**：首轮基线的 `agent-adapters.md:576–578` 仍有绕过审批括注，首轮候选只删除该括注。08:40 的固定基准 `b81e83c66` 已合入 P581 的整页历史化修订；本次合并将该页逐字采用新基准，保留 P581 全部修改，最终 P586 相对基准在此页零差异。
- **正式规格**：目标 `init-skill` 要求原有 8 个场景，delta 共 12 个场景。逐块比较结果为 8/8 原场景保留（忽略块尾空行），原要求正文是 delta 正文的精确前缀。`verification` 只在 §E 已有独立检出、执行记录、性能分离及候选/合并复验之外补一个通用方法，不复制或改写这些既有判定。
- **副本责任**：在 §F 本地与平台两条路线关闭前分别指回日常页的 PM 副本核对；这不取代 §J 的长期席位维护，也不把临时验收副本与长期人员工作目录混为一谈。V257 的唯一建议因此在日常页明确：只清理本人创建的临时材料，不用撤席或长期维护示例处理它们。

### 08:40 固定基准合并与历史证据边界

- 合并前原分支干净且停在 `b6c6780ddfb1`。`git merge-tree --write-tree --name-only HEAD b81e83c66` 和实际 `git merge --no-commit --no-ff b81e83c66` 都只报 `agent-adapters.md` 一处内容冲突；解决后 `git diff --exit-code b81e83c66 -- <该页>` 为 0。合并提交 `0f712c20` 的两个父提交分别为原候选 `b6c6780ddfb1` 与固定基准 `b81e83c66`，双方历史均保留。
- 自动合成的两张 `SKILL.md` 与 `workflows.md` 相对新基准只保留 P586 的对应新增段，两个角色页的 `license: MITNC-1.0` 均在。最终范围检查为八个预期文件，不含适配页、许可、P581 测试或其他人员记录。
- V259 对 `b6c6780ddfb1` 的首步静态核对只作旧候选的历史证据，不能覆盖这次纳入新基准后的 `0f712c20`。原 V259 未运行，旧计划在 V256 首轮发现残留进程、V258 复现同类风险后停止，本轮没有重跑或沿用；更新后须交原非作者重新复核。V253 的 blocked 不变；V256 的旧 FAIL 留证，但已于 `69419e973` 补验及 `6eec3c3bc` 合入复核通过并关闭。
- 当前仍需实测的是新候选实际生成的 PM/worker 开场、各缺页和投递组合、旧进程是否实收，以及最终合并版本。P576 的逐箱确认也未由本案实施或验证。

### 反例对应的实施落点

| 关键事实改变后应改变的结论 | 实际可见段落（实施后核对） |
|---|---|
| 只读但能看到答案、名义断网却能转发，不能开始；已核允许区和独立存证才可开始 | `references/workflows.md` §E 的唯一定题、启动前边界和网络段；两张角色页及三处开场的停止条件 |
| 正常到件不等于实收，排队不等于处理；回复拟执行不等于已执行 | §E 的实际输入、消息顺序与分项结论段 |
| 受控旧值只证链路，真实旧值不证重读；新版读取、进入输入和正确采用分别举证 | §E 的检索与采用段 |
| 后台未取、失败待复现或下轮覆盖唯一原件时保留；逐份核清后才释放本人临时副本 | 两张角色页、§F 两条关闭路线、PM 模板及两处短开场 |

## 1.2–1.3 · 唯一方法与相反事实

- `references/workflows.md` §E 新增一个自主验收方法。普通安装、确定性回归仍走原检查，性能仍由 §E3 分开记录；受控联调及混合运行只证产品或多进程链路，已有测试容器和性能回退既不授权自主执行也不证明隔离，实际界面体验与主观取舍仍分别由真实观察和用户决定。
- 启动前方法逐项覆盖最终空闲实例内外的镜像、输入、挂载、链接、进程、身份权限、设备、环境、继承通道与控制接口，以及只允许题内正常协作所需的合成项目。只读答案、准备材料、其他会话、共享 Git 回指、真实远端或宿主控制均排除；默认断网，实际路由、代理和转发不明，或固定获批推理服务及模型不可用、不兼容时停止。允许区和禁止区用隔离内无害对照核实，条件不明绝不改到宿主执行。
- 消息组对照已落到实际动作段：请求或回复中的意图不是执行，提醒执行不是重复工作，入队或新到件不证实收或忽略；同一收件人的后续实际输入只证其中指针到达，不代证原文阅读、确认或处理。正常并发到件本身不是异常，仅因此停止属于测试方法失败；没有后续输入则实收未验，不补跑、不代做、不拼接轮次。
- 检索组对照已落到独立判断段：受控查询命中旧值只证组件或集成，真实历史旧值不证重新读取；同轮新版读取、信息实际进入输入及按新版正确作答分别支持“查证”和“采用”。准备答案、任何输入字段提前泄值或没有有效盲样都使盲测未验。具备指示、能力和机会却未查新版并错误否认变更，只判该样本的模型选择失败，不改判检索失败。
- 独立人员按同轮次、版本、角色和事件核原始前后态、实际请求响应、执行起止、消息顺序、交付物、未提交改动及他人和外部影响；四类结果与未验分别报告。到次数上限、首个真实异常、越界风险、隔离或取证失效、泄题即停止影响、保留首错，不自动重试。必要非密原件在受测方不可读改处按版本和轮次分存，覆盖或清理前核可读性与对应关系，公开仅留脱敏结论和安全引用；没有新增审批器、评分器或工具状态。
- `agent-adapters.md` 在首轮候选仅删除绕过审批括注；纳入新基准后，最终文件逐字等于 P581 已验收的历史化版本，不再属于 P586 相对固定基准的差异。

## 2.1 · 角色与副本责任

- 日常页第 4 步现在要求 PM 在委派自主验收前定好授权目标、限制、停止点和存证责任，核非实施者的隔离依据与独立结果而不代跑；条件不明停止，不改到宿主。第 5 步在 `done`/`close` 前逐份核候选、合并和额外副本，覆盖权限、项目、对象、创建者、占用、待收结果、后续需要及暂存/未暂存/未跟踪/忽略内容；临时 Git 工作目录只在确认干净后正常非强制移除。
- 工具强删提示、年龄和关闭成功都不替代这些事实。拒绝或不明时保留，并在既有交接中记安全定位、原因、责任人和释放条件；保留不新增完成条件，也不清除待复验。日常页明确这些是一次性验收副本，不是长期人员工作目录或撤席示例，落实 V257 的建议。
- 执行者页覆盖无阶段任务，指向同源 §E；每次使用后及时处理本人获权的临时脚本、输出、一次性副本和用完的测试容器，中止或失败也先存证。后台未取、失败待复现、下轮覆盖最新记录均表示仍需保留；验证者与获权保管人按轮次和版本核可读原件，再告诉 PM 哪份可释放，不代删 PM 副本。仍需的现场断开影响并隔离保留。
- §F 本地路线在 `board set … done` 和 `close` 前、平台路线在 `board set … done` 和后续关闭前，分别指回日常页第 5 步；没有暗示关闭会自动回收，也没有把保留变成新的完成门槛。

## 2.2 · 三处开场与缺页走读

| 实际读取路径 | 可见底线与责任 |
|---|---|
| 完整源的正常 PM 模板 | 第 4 步在委派前定授权、停止和存证，由非实施者核实际隔离及结果，PM 不代跑；第 5 步在关闭前逐份核候选、合并及额外副本。指向本次 `{{SKILL_DIR}}` 的 §E。 |
| 同一模板缺日常页 | 开头保留“使用本提示自身、取得完整匹配来源”，新增第 4/5 步不依赖日常页仍有停止、存证和 PM 副本责任；缺方法页不搜索替代或安装，只停缺乏依据的工作。 |
| 缺执行者页 | `worker_line` 仍说明公共提示自包含；公共正文无条件包含容器、独立核证、原件移交、及时清理及保留交接，不依赖通知、阶段、远端或后台段。 |
| 缺方法页 | 正常模板、缺 PM 模板短提示和执行者公共提示都在各自正文保留“范围/隔离/独立存证不明就停止，不在宿主补做”，同时指向匹配来源而非替代品。 |
| 缺 PM 模板，且日常页或方法页也缺 | `team_pm_prompt` 的直接短开场自身包含非实施者、一次性容器、授权边界、停止条件、先存证及 PM 关闭前逐份核副本；路径插值仅用于指出同源日常页和 §E，不要求它们存在才遵守底线。 |
| 本地/远端、有无后台提示、有无阶段 | 新增执行者正文位于公共 here-doc，在 `pr_step`、`bg_block` 和阶段专属 `worker_line` 之外；原 `case "$TEAM_VCS"`、后台 `{bg_ext}` 选择、阶段解析及投递步骤未改，四类组合都收到同一安全段。 |
| 旧副本、新来源、停止后恢复与复用活进程 | 指针使用当次 `TEAM_SKILL_DIR`；`cmd-watch.sh:528,534` 的停止后 resume 仍进入 `team_cmd_dispatch`，后者在 `cmd-agents.sh:1452` 生成当次提示。未改选择或恢复逻辑，也未声称旧副本、旧项目、会话历史或仍在运行的进程会收到未传入的新提示。 |

缺 PM 模板短提示保留原 `team digest`、`team inbox --ack` 和调度顺序，新增必要路径插值；执行者公共提示仍先要求任务书命令与独立验收。以上仅是源码正文和调用路径的静态走读，未生成派单预览、启动 PM/worker 或观察模型实收，需非作者在 3.1 核实际开场。

## Deliverables

| Path | What |
|---|---|
| `skills/teamsmith/references/workflows.md` | §E 的唯一自主验收方法；§F 本地和平台路线的关闭前副本责任 |
| `skills/teamsmith/SKILL.md` | PM 委派前边界、独立核证及关闭前逐份副本核对；清理段明确占用者、整份副本不再需要、无独有内容与干净状态 |
| `skills/teamsmith-worker/SKILL.md` | 通用自主验收底线、每次使用后的创建者责任及验证者原件移交 |
| `skills/teamsmith/templates/pm-prompt.md.tmpl` | 正常及缺日常页时的 PM 委派、停止、存证和关闭前副本责任 |
| `skills/teamsmith/scripts/lib/common.sh` | 缺 PM 模板时仍自包含的短开场及同源路径插值 |
| `skills/teamsmith/scripts/lib/cmd-agents.sh` | 本地/远端、有无后台、有无阶段及缺执行者页时都有的公共提示 |
| `skills/teamsmith/references/agent-adapters.md` | 首轮仅删括注；合并后逐字等于 `b81e83c66`，保留 P581 历史口径，最终相对基准零差异 |
| `docs/team/reports/P586-dev.md` | 基线比较、共用段取舍、反例对应、实际静态命令与未验边界 |
| `openspec/changes/isolate-agent-acceptance/tasks.md` | 1.1–2.2 已按实际完成勾选；3.1 留给非实施者 |

## OpenSpec assessment

以下是实施者的静态自检，不代替 3.1 的非作者判断，也不是归档 readiness。

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | 作者范围 1.1–2.2 已覆盖；3.1 未做 | `tasks.md` 五项已勾、3.1 未勾；六份指定文件保留对应差异，适配页与新基准逐字一致。 |
| Correctness | 静态符合，行为未验 | 原八场景 8/8 保留；四组相反事实对应 §E 与角色/开场正文；严格 change 校验、shell 语法和差异检查通过。 |
| Coherence | 与现有分工兼容，合并版未验 | §E 保留 PM 核证不代跑、原验证者合并版复核及性能分离；§F 两条路线只指回复本责任，不改合并或清理工具。 |

## CRITICAL

- V259 对 `db39c1cfc` 的第 19 组 FAIL 是本次返修输入。清理文字已按证据修订，但第 19 组未由本作者重跑，非作者复核前该 FAIL 不能宣称关闭。

## WARNING

- PM 模板 `:139` 仍有 `no users or pending results` 的占用者简写；虽无同段的 `confirmed clean`，是否另案统一需 PM 决定，本轮按明确范围未改。

## SUGGESTION

- 无。

## Final assessment

- Counts: CRITICAL 1（原生 FAIL 已修文字、待独立关闭）· WARNING 1（范围外同类简写）· SUGGESTION 0。
- Readiness: 只能交非实施者复核当前文字候选；尚不代表原生通过、合并版通过或可定稿。
- Unverified applicable checks and reasons: 本修订未重跑第 19 组，未生成或观察新候选的真实 PM/worker 开场；未验证本地/远端、后台、阶段和缺页组合的实际输出；未运行自主 Agent、容器、模型、产品或测试套件；未由非作者核当前候选及其实际合并版本；P585 后合入时的共用段也未到核对阶段。任务书明确本轮仅静态实施，这些均另派非作者，不以静读代替。

## Verification evidence

### OpenSpec 根、状态与实施进度

```text
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" list --json
"name": "isolate-agent-acceptance", "completedTasks": 5, "totalTasks": 6
"root": { "path": "<本工作树>", "source": "nearest" }
rc=0
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" status --change isolate-agent-acceptance --json
"isPlanningComplete": true, "isComplete": true
"root": { "path": "<本工作树>", "source": "nearest" }
rc=0
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" instructions apply --change isolate-agent-acceptance --json
"progress": { "total": 6, "complete": 5, "remaining": 1 }
1.1–2.2: "done": true；3.1: "done": false
rc=0
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate isolate-agent-acceptance --type change --strict --no-interactive
Change 'isolate-agent-acceptance' is valid
rc=0
$ /usr/local/bin/node --version
v24.22.1
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" --version
1.16.0
```

### Shell、实际差异与范围

```text
$ bash -n skills/teamsmith/scripts/lib/common.sh
rc=0
$ bash -n skills/teamsmith/scripts/lib/cmd-agents.sh
rc=0
$ git diff --check
无输出，rc=0
$ git diff --cached --check
无输出，rc=0
$ git diff --check b81e83c6623670a1aae9258194bfdbf1cbfb3a84..HEAD
无输出，rc=0
$ git diff --name-status b81e83c6623670a1aae9258194bfdbf1cbfb3a84
A  docs/team/reports/P586-dev.md
M  openspec/changes/isolate-agent-acceptance/tasks.md
M  skills/teamsmith-worker/SKILL.md
M  skills/teamsmith/SKILL.md
M  skills/teamsmith/references/workflows.md
M  skills/teamsmith/scripts/lib/cmd-agents.sh
M  skills/teamsmith/scripts/lib/common.sh
M  skills/teamsmith/templates/pm-prompt.md.tmpl
```

最终相对固定基准的范围为六个约定文件、任务进度和本人报告，共八个文件；适配页逐字等于新基准，未形成 P586 差异。两份正式规格、其他提案、P581 测试、配置及运行环境均未改。两份脚本只有提示字符串及 `common.sh` 对应的同源路径插值参数变化；命令路径选择、分支/恢复逻辑和清理工具未改。

小步提交：基线共用段 `a511d43a`；唯一方法与首轮适配括注 `cb950988`；角色与副本责任 `175187d2`；三处开场 `de452272`；取证边界复核 `23dc28d1`；首轮报告 `58575cf7`、`b6c6780d`；固定基准合并 `0f712c20`。本次报告更正提交另列于分支顶端。

### 10:05 文字返修静态核对

```text
$ git diff --name-only db39c1cfcea68b917abc3c44e87f9d2eed652681
docs/team/reports/P586-dev.md
skills/teamsmith/SKILL.md
$ <逐行比较 SKILL.md 与 db39c1cfc>
line_count=unchanged; true user-confirmation lines 258-259 byte-identical to db39c1cfc
cleanup paragraph: no user/confirm tokens
$ git diff --check
无输出，rc=0
$ git diff --cached --check
无输出，rc=0
```

第 19 组和其他行为验收均未由本作者重跑；上述只证明文字差异、确认条款未动及静态格式，不构成 FAIL 翻转。

### 约定隐私检查

10:05 文字返修报告提交前，于本工作树执行固定验收行：

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=<worktree> scope=published files=3618 hits=0 names=ok user=resolved
rc=0
```

报告提交后结果：

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=<worktree> scope=published files=3618 hits=0 names=ok user=resolved
rc=0（文字返修提交 `95892e4e` 后实测；补记本行前工作树干净）
```

- Verdict: 作者静态验收通过；独立验收未运行。
- Notes: 未运行 V253、V256、产品、测试套件、模型、真实会话或容器；未安装、联网、读取凭据或改现有项目配置。除任务书明确授权将 `b81e83c66` 合入本任务分支外，未向 dev/main 合并，未推送。未创建本人临时脚本、克隆、测试目录或容器；OpenSpec 输出与合并预览的临时文件均已删除，无后台作业和待清理临时副本。

## Flip evidence

首轮是指引实施，未做行为 flip。10:05 则有明确的原生 FAIL 输入：V259 对 `db39c1cfc` 的第 19 组为 `rc=1`，新增段同时含 `no users` 与 `confirmed clean`。修订后这两处改为具体占用、后续需要、独有内容和工作目录状态，真正确认条款保持原字节原位置。**未重跑第 19 组，因此没有行为翻转通过证据；当前只是文字修正和静态核对，待非作者复验。**

## Decisions and deviations

无范围偏差。首轮按旧基线额外删除适配页旧括注；08:40 按明确授权把固定开发基准合入原任务分支，该页逐字采用新基准，保留 P581 全部内容。10:05 返修只改日常 `SKILL.md` 的新增清理段和本人报告，最终相对基准仍只余八个预期文件。1.1–2.2 据实勾选，3.1 保持未勾选。

## Suggested next steps

- PM 将当前文字候选交原非作者复核第 19 组及其余 3.1，再核实际合并版本；本作者未重跑原生检查，不能以静态文字对照宣称旧 FAIL 已关闭。逐场景检查实际来源和可见开场，保留两轮原始依据，未经观察的入口或行为继续标未验。
- P581 已随固定基准保留；P585 后合入时再逐段复比共用文字。适配页不得恢复绕过审批建议；这不授权重跑 V253/V256、真实模型实验、发布或更新现有项目。
