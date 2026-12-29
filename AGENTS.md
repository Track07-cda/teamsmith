<!-- teamsmith:begin -->
## Team protocol (teamsmith)

A **PM (orchestrator)** in tmux `teamsmith:pm` owns tasks and merge authority; **worker agents**
implement in parallel inside their own git worktrees. Tooling: `bash skills/teamsmith/scripts/team help`.
Roster: dev verify dev2 dev3 dev-bob (editable in `.pi/team/config.sh`).

**Project rules belong outside this block.** Everything between `<!-- teamsmith:begin -->` and
`<!-- teamsmith:end -->` is generated and `team init` replaces it on refresh, so a rule written inside is lost at
the next upgrade: the managed block is not a customization surface. Rules already inside the pair must be
inventoried and preserved outside first -- the PM's job, recipe in `skills/teamsmith/references/migration.md`.

### Roles and reading order

| Role | Owns | Must not |
|---|---|---|
| PM | Briefs / roadmap / decision log, dispatch, evidence acceptance, merging, wrap-up | Treat "the agent says it passed" as evidence; execute verification or archive gates |
| agent:<name> | Exactly the brief, tests and reports, opening PR/MRs | push `main`, force-push, merge PR/MRs, touch other people's directories |

Before starting, in this order: this file (especially this section), your own thread
`docs/team/threads/<agent>.md` (the PM may have added instructions), and the task brief
`docs/team/tasks/<ID>-<slug>.md` -- the brief is the single source of scope and acceptance commands.
`docs/team/OWNERSHIP.md` decides whose directory is whose.

### Specs (OpenSpec)

Specs and change proposals live in `openspec/` -- a **required dependency** (`openspec init --tools none` creates
the spec root). Read the change's proposal in `openspec/changes/<id>/` and the capability spec it touches
(`openspec/specs/<capability>/spec.md`; finished changes move to `openspec/changes/archive/`).
`openspec validate --all --strict` is part of the gate. **Do not create a parallel spec system**: no requirement
lists, spec copies or design sections in task briefs or docs -- if it must hold, it goes into a spec.

A change runs as **five phases, one brief and one owner each**: `opsx-explore`, then `opsx-propose` (planning only);
a dev runs `opsx-apply`; a **different** agent runs `opsx-verify`; a non-implementer worker (possibly that verifier) runs
`opsx-archive`. Two hard rules: **no `apply` brief before the PM's proposal review
(`docs/team/reviews/<change>-proposal.md`) is ACCEPTED**, and no agent verifies its own work. The PM dispatches and
accepts archive only after the same verifier's merged-revision evidence passes and the user confirms, or the PM records
a narrowly qualified proxy confirmation (small, reversible and already covered by the approved approach).
Phase names go in the brief's `phase:` line; flags, phase-command source and pinned-toolchain caveat are in
`skills/teamsmith/references/openspec.md`.

**The change is the assignment unit** (`1 change : N tasks`, `1 task : 0..1 change`): the brief's header is the
foreign key — `change:` (exactly one id, or `-`), `specs:`/`anchor:` (a change-less brief must resolve
`openspec/specs/<capability>/spec.md#<requirement>` or declare `anchor: none (infra) — <reason>`) and `deltas:`
(the change's delta files this task writes; an absent line means the whole set). `team dispatch` refuses **before it
opens a window**: more than one `change:` id (no override), an unresolvable anchor, two unfinished tasks of one
change writing the same delta file, and a `verify` task whose agent authored an `apply` task of that change (the
last three take `--force` + one audited line). `team change status <id>` shows the tasks/deltas/blockers and exits
0 only when every mapped task is finished; an `archive` task cannot be set `done` while a sibling is unfinished.

### Non-negotiable discipline

- **Only change directories you own** (`docs/team/OWNERSHIP.md`); for cross-directory work write `BLOCKED:` in
  the report and hand it back to the PM.
- **Never stop mid-task to ask for confirmation**: end the turn in exactly three states -- **delivered** (gates run
  + report written + branch settled), **hard-blocked** (notify the PM + `BLOCKED:` in the report), or
  **suspended on background jobs** (this session's jobs still running, every step that does not depend on them
  done; the turn's last line names every awaited job id). The lane rule is the suspend default: `team_bg_run`
  starts a long job and the turn ends; the completion wake-up is the normal harvest point. Do not wait inside the
  turn (`sleep`, `team wait`, a blocking harvest): the user cannot type while the PM waits. A previous session's wake-ups died with its process: find its jobs on disk
  (`state/bg.log`, `team bg list`) before awaiting or re-running them (`skills/teamsmith/references/workflows.md` §E2).
- **Never claim tests passed without having run them.** The assigned non-implementer verifier runs the gates on the
  PM-prepared independent checkout; the PM accepts that evidence rather than executing the gates. A false report fails the task.
- Never write tokens/secrets into code, config, logs or commit messages; never read credential files
  (e.g. `~/.pi/agent/auth.json`).
- **A brief declares one task category; models belong to the project, not to your seat.** The `category:` line
  selects the model the PM dispatches with (`routine` ordinary bounded work, `analysis` planning/judgment,
  `verify` independent adversarial review -- or the project's own names). A same-task recovery keeps its committed
  model/SID: do not re-select, and never treat model strength as a substitute for a self-contained brief.
  **Independent verification cannot be waived by a strong model.**
- **Scope, report and disk handover survive a fresh takeover**: keep exactly the brief's scope, commit in small
  steps, write `docs/team/reports/<ID>-<agent>.md`, and leave the next step and evidence on disk -- a new
  session (or a verifier) must be able to continue from the files alone, never from your conversation.
- **A report is read for its answer first, and every sentence carries its evidence**: state what the brief's
  question resolves to before the account of how you got there. A caution, a limitation or a boundary earns its
  place by what it cites -- a measurement, a counterexample, a gap in the reasoning, or a boundary you did not
  observe -- and a sentence that names none is deleted; one that carries its evidence stays. Every finding states
  what it changed: the implementation, the next step, the conclusion, or nothing; an observation that changed
  nothing stays out of the body. See `skills/teamsmith/references/protocol.md` §11b.
- Never push `main`, never `git push --force`, never merge PR/MRs or rebase/delete other branches.
- Commit in small steps: every verifiable step gets a commit (Conventional Commits + task ID + `Agent: <name>` trailer).

### Delivering

Gates are `openspec validate --all && bash skills/teamsmith/tests/smoke.sh </dev/null`; a brief may require stricter commands and then the brief wins. One gate at a time -- the full
suite is the machine's shared resource, and `TEAM_SMOKE_FAST=1` runs a bounded batch. A selected run covers only
the sections it executed and names the ones it did not run; a full run stays a milestone/delivery check, not a
claim attached to a selected run. Review queues on the gate lock before its own timeout starts.

Implement in scope, small commits, run the brief's acceptance commands, then write
`docs/team/reports/<ID>-<agent>.md` with the real commands and output tails (plus flip evidence for a defect
fix) and settle the branch: a local branch stays local, and a remote push/PR follows only the PM's authorized
route. A non-implementer verifier runs `team review` on the PM-prepared independent checkout and, after the PM merges,
resumes on the merged SHA. The PM accepts that evidence, merges, and only then sets the board and closes the task.
Messages are not deliverables -- evidence lives in `docs/team/reports/`, `docs/team/reviews/` and the commits (recipes:
`skills/teamsmith/references/workflows.md` §B dispatch, §E verification, §F merge). `docs/team/inbox/<agent>.md`
and the knock on `teamsmith:pm` happen at turn end automatically. Blocked, or someone else's bug:
`bash skills/teamsmith/scripts/team notify <agent> "<one line>"` and a report that says `BLOCKED:`.

### The rest of the machine (read on demand)

- New project, first step: `bash skills/teamsmith/scripts/team bootstrap` (idempotent); recipe in
  `skills/teamsmith/references/workflows.md` §A.
- The pulse is the PM's metronome, not a daemon: `team pulse up|status|logs|down` every `TEAM_PULSE_INTERVAL`
  seconds (default 900), waking the PM only when work is pending. It never manages tmux layout, agents or quota,
  and a stopped worker is pending work for the PM to `resume`, not an automatic dispatch; `team standby on|off` is
  a human's call. Mechanism: `skills/teamsmith/references/protocol.md` §8; patrol: `references/workflows.md` §D/§I.
- Capacity floor (`team ps`): neither RAM nor disk swap may bottom out; model quotas are a separate limit
  (`skills/teamsmith/references/protocol.md` §9).
- Cross-project meetings are PM-to-PM only: workers do not attend, and no agent touches another project's
  repository or session (`skills/teamsmith/references/meeting.md`).
- The ledger is `docs/team/` (`tasks/ reports/ reviews/ threads/ inbox/` and `BOARD·ROADMAP·OWNERSHIP·DECISIONS.md`);
  seats are `.worktrees/<agent>/` and sessions are keyed by cwd, so keep that directory stable.
<!-- teamsmith:end -->

### Code discipline: no non-stick code (user rule, 2026-10-19)

- **Fixtures live in `tests/`.** Product code does not carry test scaffolding, self-checks or "just in case"
  branches for its own tests.
- **Do not swallow an error you cannot name.** `|| true`, `2>/dev/null` and `if fail then :` are allowed only where
  the failure is *expected and named in a comment*; everywhere else they are deleted — a silent failure is what makes
  the next debugging session expensive.
- **A test must be behavioural and falsifiable**: it asserts what the product does, and breaking the product turns it
  red. Performance numbers are **reference only** (printed, never blocking). A test that needs a quiet machine, or
  that guards a restatement of the code rather than a behaviour, is deleted rather than tuned.
- The scale is visible: 74.7k lines of tests against 105k of product, and 23.7k `|| true` in the product.

### Complexity discipline: this is a control plane, not a system to manage the control plane

An outside review named the real risk in one line: *"it is building a complex software system to manage
agents."* Measured the same day: 105k lines of product against 75k of tests, 164 gate sections, 23.7k `|| true`,
and 20 archived changes of which most are **guards about our own process** rather than product behaviour.

Two rules, both checkable:

- **Net-zero for guards.** A new guard (a check, a gate section, a fixture, a refusal) must **replace or retire an
  existing one in the same change**, or the brief says in one sentence why the product cannot carry that behaviour
  itself. "Add a guard" alone is not a complete task.
- **One task in ten minutes.** A newcomer must be able to install, create a project and land one task by following
  the shortest path, without reading the incident history. If a change lengthens that path, it needs a ruling.

The rule is subtractive on purpose: the failure mode is not "too few guards", it is a tool that needs its own team.


## 项目模型额度切换

仅在明确确认 `clinepass` 额度耗尽时，PM 可将受影响任务切换到 `opencode-go/deepseek-v4.1-flash:max`，无需再次申请换模授权；不提前改变当前配置或运行席位，普通连接失败、超时或限流不等同额度耗尽。切换须记录原因，保留任务分支和已有证据，显式选择新模型并创建新 SID，不把旧模型会话续到新模型上。此条是项目规则，保留在 Teamsmith 受管标记之外。

## 分支约定（dev 开发，版本分支验证与修复，main 发布）

唯一远端为 `public`。本地与 GitHub 的同名分支职责一致，本条取代原 dev 镜像约定。Teamsmith 的 `TEAM_PROTECTED_BRANCH=dev` 是本仓日常集成目标；通用模板中的日常集成示例以本项目配置为准。此条是项目规则，保留在 Teamsmith 受管标记之外。

- **开发用 `dev`**。日常项目记录在本地 dev 提交；日常开发任务从 dev 建任务分支。执行人员只交付任务分支，不得向 dev 或 main 推送。用户已授权实施且未超出批准范围的任务，经非实施者独立验收通过、PM 核对实际改动和证据后，**默认授权 PM 合入 dev，无需逐次请示**。原验证者复核合并版本。用户暂停或另有限制时以用户要求为准；超范围、未通过、存在未解决的重大风险，均不适用默认授权。
- **每次 dev 前进立即同步**：`git push public dev:dev`，核对本地 dev 与 public/dev 相同。GitHub dev 公开可见，含未发布的中间状态。不再从 main 覆盖 dev。
- **验收不冻结开发**。按固定提交在独立目录验收。无依赖的后续任务可同时在各自分支开发；选定本次发布起点前，后续版本专属改动先留在任务分支，不混入本次范围。共用文件协调交接，共用的大型测试排队，不让无关开发排队。
- **发布准备使用本地 `release/<版本>`**。从本版范围齐全、已通过独立验收和合入后复核的 `dev` 提交建立，在发布记录中写明起点。此后 `dev` 继续集成下一版。发布分支只接本版发布准备和必要修复，不再合入最新 `dev`。修复从发布分支另开任务，经非作者验收，按实际修订提交复核；适用的修复也要合回 `dev` 并复核，不能覆盖后续开发。冲突交实施者处理。发布分支不随 `dev` 推送。
- **发布用 `main`**。本地 main 跟踪 public/main，不接日常提交。只在获得正式发布授权、发布检查全部通过后，将发布分支实际通过检查的提交纳入 main，单独推送 main 和本次标签。不得改用届时的 `dev`。同步 dev 不等于授权发布。禁止强推。

## 界面文案（UI copy）

界面上的文字是**说明书和控件标签**，不是对话。写文案时遵守：

- **只陈述或指示**，不解释。不写反问句（「这条回复是写给谁的？」）、不写旁白（「——PM 写给用户的回复都在这里」）、不写括注补充。
- **能删就删**：一行说明如果删掉后用户仍能操作，就删掉，不要缩成小字。
- **不用内部行话**：不出现「槽位」「夹具」「受管块」「一阶/二阶」这类实现词；用用户能直接对照屏幕词。
- 一条文案只表达一件事；不要在一句话里塞进提示、免责声明和用法三样东西。

此条是项目规则，保留在 Teamsmith 受管标记之外。

## 安全判据：防事故，不防假想的攻击者

teamsmith 是本地单用户工具，组即本人、没有其他用户。写校验时按这条判：

- **要防的**：读错项目/窗口/进程；两个写入者并发；崩溃写半个文件。对应手段是身份判定、`flock`、原子 rename + `fsync`、符号链接与属主检查。
- **不要防的**：假想的敌对用户替换文件。`组可写`、`他人可写`、`nlink===1`、sticky 位这类权限位分析在本环境没有对象，却会把 775 目录、664 文件这种标准布局判死（一天内两次打掉核心功能）。
- 一条判据说不出"挡的是谁、在什么场景"，就删掉它。

此条是项目规则，保留在 Teamsmith 受管标记之外。

## Pulse 改动合并后必须重启

凡是改变 Pulse 的界面、操作或巡检行为，验收并合并后，PM 都要用本仓库的 `bash skills/teamsmith/scripts/team pulse restart` 重启本项目正在运行的 Pulse，不再逐次请示。汇报前确认进程已更换、受影响的页面或行为已加载。只重启本项目的 Pulse，不重启 PM、不改待命状态或项目配置，也不更新其他项目。仅文档或测试的改动不重启；本项目的 Pulse 未运行时不擅自启动，汇报实际状态。

此条是项目规则，保留在 Teamsmith 受管标记之外。

## 常规补测和小修正默认放行

在用户已批准的目标和影响范围内，常规补测、验收准备修正和其他小幅可逆调整由 PM 直接安排，不逐项请示。异常先停，保留失败记录，查明原因后只补缺失部分，不原样反复重跑。验收和无依赖的开发并行，不占用对方的工作目录。

不降低验收标准、不免除非实施者独立核对。新增产品或重大架构取舍、超出原授权的资源或环境影响、不可逆操作、正式发布仍按原有授权办理。用户明确要求暂停或另有限制时优先遵守。

此条是项目规则，保留在 Teamsmith 受管标记之外。

## Agent 行为验收：容器内运行，独立核对结果

验证 Agent 自主行为前，使用一次性容器和独立测试项目、仓库、会话。先核对实际挂载、进程、凭据和网络范围：不接入真实项目、用户配置、宿主控制接口或验收答案；默认断网，确需推理时仅通往下述已授权模型服务。隔离无法确认就停，不改在宿主机执行。普通单元测试不因此新增容器依赖。

隔离的是测试团队与外部真实环境，不要求同一测试团队成员之间再做操作系统级权限隔离。允许共享本次测试所需的项目、Git 和 tmux；各自使用独立测试会话。正确答案、预设答复库和验收记录由容器外的独立验证人员保管，不作为测试资料挂入。核对各角色实际读取、写入和收到的内容；误读其他会话、提前获知答案或缺少关键记录时，不能判通过。不依赖 Landlock，不为测试改变宿主机权限。

目标与允许的影响范围事先写清，范围内不逐条审批命令、不限定等效操作写法。由非实施者事后核实实际输入、动作、交付物和副作用，区分请求、执行、排队与实收；正常并发到达的消息不是测试异常。产品功能、多进程协作、模型判断和用户体验分别举证；区分通过、产品失败、模型失败、测试失败。缺证据保留未验，不因测试失败追认通过。保留原有独立验收和授权范围，容器不赋予额外权限。

此条是项目规则，保留在 Teamsmith 受管标记之外。

## 本项目测试用模型

需要真实模型推理的测试只用用户本地部署的 Qwen4，按已核实的本地服务和模型 ID 执行。不可用或不兼容时停止并报告，不换模型，不转外部服务。此要求仅指测试请求，不改变 PM 和执行人员的工作模型或项目配置。

## 本项目临时文件及时清理

每次使用后及时清理本项目的临时文件，不等到磁盘不足。先保存验收所需原件，核对归属、占用和后续复核需要；在用、归属不明或仍有未保存内容的保留。普通测试目录走本项目的 `tmp-hygiene.sh`，临时 Git 工作目录确认干净后用 `git worktree remove`，不强制、不删分支、不按名称批量删除，不碰其他项目。

此条是项目规则，保留在 Teamsmith 受管标记之外。

## 发布前必须本地实测

改到扩展或会话内行为的改动，**先在本地用本仓库的 `team` 起一个一次性的真实 PM 验证，再谈发版**。不要靠发布新版本、去别的项目里试、等用户发现来验证。

- 用法：`bash skills/teamsmith/tests/live-capture-probe.sh`（成本是一次真实模型回复，不进任何门禁）。
- 判据是事实，不是自述：标记从落盘正文里消失、journal 里最新来源是 `saved` 且有编号、回复存储变大。
- 重启 PM 时注意：`team up` 见到活着的进程会直接复用，**旧进程带着旧代码**；要验证新代码必须先按 pane 的 pid 结束它。

此条是项目规则，保留在 Teamsmith 受管标记之外。
