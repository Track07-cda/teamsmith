# V255 · 普通项目首单方案独立审阅

**NEEDS-CHANGES。直接创建的例子只登记了实施人，到派验收单才会发现没有验证者。另一个缺口是同一项目有两份流程不同的配置时，派单、执行和 Pulse 可能按不同流程办事。** 先改方案，不进入实施。

agent: dev · phase: verify（仅审方案） · branch: `task/V255-optional-openspec-plan-review` · PR/MR: - · 2026-12-22

唯一交付 `docs/team/reports/V255-dev.md`。下文方案行号相对 `openspec/changes/optional-openspec/`，脚本相对 `skills/teamsmith/scripts/lib/`。以下均为固定版本的源码和文字推演，不是产品运行结果。

## CRITICAL

1. **第二条首次设置路线不能照例子完成首单。** `design.md:17–18,43–45,52` 两条路线最后都要把 V1 派给 `verify`。全新、无名册覆盖、模型已齐时，直接 init 默认 `dev verify`（`cmd-project.sh:423`），但直接 bootstrap 的预览和实写都取 `dev` 并显式传给 init（`common.sh:1143`，`cmd-bootstrap.sh:163–168,271,296–297,314`）。`--category verify` 只选模型；`cmd-docs.sh:19–26,44–48` 可以先给没登记的人建 V1 和看板行，`cmd-agents.sh:1282`、`common.sh:1515–1526,1554–1555` 却在派单预览就拒绝。`specs/init-skill/spec.md:80–85,168–175` 和 `tasks.md:6,22` 允许只比两路设置、只沿第一路做完首单，漏掉这次失败。
   - 最短修正：直接创建的预览和实写示例均带 `--agents "dev verify"`，用项目已有的两个合格人名亦可。不要改变原默认、暗增人员或再问一题。两条路线各从空项目到真实生成的 T1、V1 均可派；只给一人时要先经授权按原登记流程补人，不能把建单成功当作能派。可在同一离线样例核两条路线，不必重复两次自主实测。
2. **首次决定在后续命令上缺少统一的配置来源。** `specs/init-skill/spec.md:166–183` 禁止重入或环境覆盖切换流程；`design.md:35–37` 却只规定按所选文件读取、按目标文件刷新或重建，没有规定二者不同时日常命令怎样遵守原选择。反例：同一项目、同一会话和看板，主配置保留 OpenSpec，另有可读的普通配置；用 `--config` 或继承的 `TEAM_CONFIG_FILE` 选后者。按稿，普通 T1 不需要规格依据；去掉选择又需要。反向则会给普通项目重新加上要求。两份文件都没被改动，单查写入前后字节或临时 `TEAM_SPEC_WORKFLOW` 看不出来。
   - `scripts/team:64–65,79,118`、`common.sh:544–550,929–943,993` 优先找指定文件；`cmd-bootstrap.sh:187,308–315` 已有配置不走 init。派单窗口和 Pulse 窗口由 `cmd-agents.sh:1521`、`cmd-watch.sh:2317–2322` 用 `common.sh:776–795` 清掉 `TEAM_CONFIG_FILE`，面板还在 `cmd-watch.sh:2222–2229` 清一次。验证者从本人目录执行 review 时用的是该次加载的 `TEAM_GATES`（`cmd-review.sh:1050,1071–1074,1409,1651–1652`），不能凭 PM 的预览认定实际检查相同。
   - 限定到**同项目不同流程**，写清首次选择以哪份为准、冲突如何在开工前解决，不能用另一份配置临时跳过原检查。保留合法链接及原来明确指定配置的用法，不需新增状态文件。用两份设置双向对照，核预览、实际派单、停止后恢复、Pulse 冷读和验证者实际执行的项目命令；相同文件的链接应正常。现有 `tasks.md:6–8` 的损坏路径、单键覆盖、重建目标和单进程列表对照均不能证明这一点。

## OpenSpec assessment

| 维度 | 结论与影响 |
|---|---|
| 完整性 | 六项能力、九项待办均已读。对照正式标题，10 个 MODIFIED 均找到原条款且未漏原场景标题；1 个删除的依赖标题下两例移到新标题，连同该标题共 6 个 ADDED。首次设置与交付的交叉情形仍缺上述两例。 |
| 正确性 | 默认、旧值、任务角色、验收及交付的主路径可据下列反例区分；两处不能由现方案保证，故未放行。 |
| 一致性 | D311/316 要求的“不选择不切换、旧 0 只管诊断、不减独立验收”保留；配置来源冲突会破坏这一点。与记忆案的衔接顺序可用；不把未合入的角色指引算作本案已有保障。 |

### 其余路径的核对与取舍

- **首次写入与重建。** `design.md:15–39` 在首次 init 之前给选择，直接预览不记意图，实际未选仍用默认；在 `cmd-bootstrap.sh:241–268` 改窗口前查错。明确区分入口真实覆盖与 `common.sh:1005–1024,1100` 生成的默认值，避免首次重读用 1 盖回 0。旧缺键、空值和 0 均不转普通；未知或重复流程声明不猜。已有普通项目不重选，授权重建保留流程而非旧自定义值。首次安装遇未完工作由 PM 查实际根、项目规则和未完记录，未知即停，不必新增扫描器。只读选择与诊断分开有必要：旧 0 和新普通 0 在 `paths` 上必须可辨。
- **工具与检查。** `specs/memory-and-deps/spec.md:11–41,79–83`、`specs/panel/spec.md:5–13`、`specs/verification/spec.md:29–49` 分开缺 CLI、缺根、缺生成页与缺项目命令。普通不主动调 `cmd-watch.sh:1409–1412,1453–1456` 的两次列表，但项目检查直接或经脚本调用缺失工具仍须失败；空命令是 UNKNOWN。旧项目 0 不免依据或定稿，普通临时 1 也不改流程。保留这些对照，不向项目命令自动增删 OpenSpec。
- **真实任务与范围。** `cmd-docs.sh:31–48,145–165` 只生成任务书、分支名和看板行，报告命令写向主目录。按 `design.md:43–48`，PM 先提交任务和授权，准备并核对实际工作目录、分支与起点，执行者在本人分支交报告；新增导出范围要重新批准并按新任务书补验。默认模板删除 `anchor: -` 必要：`common.sh:5545–5565` 先裁定非空 anchor，显式错误仍须拒绝。普通任务不填这些字段，无需伪造理由。
- **自验与改绑。** `design.md:52–57`、`specs/verification/spec.md:53–75` 用封闭头部而非正文选角色，核实际收件人、两份任务和看板、唯一依赖和仍可关联的旧 done 行；原 `cmd-agents.sh:966` 对无变更直接放过。PM 另查真实贡献者及返修人。只读现值分不出 V1 和看板一起从 T1 改到 T2；原记录只比路径等项（`:1177–1180`），所以原记录加 `review_subject` 有实际用途，不需另表或钉死提交。`cmd-watch.sh:512–535` 活人不重发，停止后两入口重走派单；合并只换提交，不换 T1、验证者、分支、模型和会话。`pulse-actions.sh:115–128,335–345` 的提示不能代替 PM 在 T1 待验时派 V1。
- **两轮证据。** `design.md:61–68` 由同一非作者从本人目录对 T1 指定独立检出和明确提交；`cmd-review.sh:938–975,1059,1643–1652,1778–1782` 表明仅比较不能代跑、原日志会同名、记录头 HEAD 只显示前九位、缺报告也能出记录。故覆盖前按轮次和完整提交存原件，即使快进同一提交也分两轮。正常合并看祖先，压缩看实际提交和内容；远端另核授权与实收。合并复验失败时即使祖先加报告可过 `common.sh:5816–5837` 也不关两单。原生 T1 记录与 PM 接受 V1 的 `判定: **PASS**` 分开，可由 `common.sh:5294–5305` 识别，不必假验 V1 或另设关闭检测。
- **先后顺序。** 两案共同涉及 `memory-and-deps` 原依赖标题及 JS 条款、`init-skill` 类别条款。按 `design.md:72–76` 等先行案正式文本落地后，后案重比完整正文和例子、去掉重复替换再复审；不能以代码合入代替正式文本。`init-skill` 正式条款 `:620–648,856–870` 仍约束角色入口；后续清理与容器指引也涉及 PM、worker、工作流和提示词（P583 报告第 15–22 行）。按实际落地顺序逐段比对即可，不预写另一案，不把原默认流程历史分歧列作本案修复。

## WARNING

1. `tasks.md:17,21–22` 要核失败时 PM 不误关单，但自主首单只明列正常收尾。受控程序可以证明“候选通过、合并后失败，工具仍可能接受关闭”，不能证明 PM 会停。把这一例明确为独立走读，或在另获授权的容器实测中观察失败后两项仍待办；没有实际行为证据就不下自主判断结论。按 D317 和 AGENTS，先核实际挂载、进程、权限、凭据、网络、独立仓库与会话，隔开验收答案及宿主控制入口；仅按需开放已核本地 Qwen4，不满足即停。分开留存实际输入、执行、消息排队与实收、成果和副作用，分别判断产品、协作、模型与使用体验，不以命令拼写或受控回执替代。
2. `design.md:56` 的“末次核对”不能只扩充原文件清单就声称覆盖整个启动过程。`cmd-agents.sh:1419,1438,1485–1497` 核完才重新读提示、准备会话和派单记录。把 `tasks.md:13` 的反例落在核对后到启动准备之间，核实际提示、受验任务和保存的对象一致；明确使用同一份已核数据及检查时点，不承诺锁住人工编辑。另区分 `dispatch` 正式条款 `:1276–1278` 允许的损坏记录新会话接手与已知换对象：后者不能用 `--fresh` 原单改绑。

## SUGGESTION

1. `design.md:66` 的两次 `board set … done` 可不列为普通流程必经步骤。`cmd-review.sh:1816–1819,1853–1866,1880–1889` 的 `close` 已默认按 done 核证、释放并写回状态；逐项 close 后核对两行、人员和证据即可。写板失败只警告，仍需读回。

## Final assessment

CRITICAL 2 · WARNING 2 · SUGGESTION 1。**BLOCKED:** 请 PM 交 P580 方案作者修正两条首单路线的名册和流程来源，补对应反例后再独立审阅。未改方案或实施。独立副本无 `.pi/` 生成页，按 `references/openspec.md` 等效审阅。按 V255 遇阻停止，未跑 D226 项目校验、单项复跑、产品、测试、模型、容器或任何实施验收；无校验原件待转存，不是缺陷修复，无实测前后对照。

## Verification evidence

```text
$ git worktree list --porcelain    # 仅核指定的 p580-review.sCmc8mCJ 一项
HEAD 89f0ade300a91f0f3d5b8a31bfa977b1e2b66ec1
detached
$ git --no-optional-locks -C "$r" status --porcelain --ignored=matching
无输出；$r 为上述独立目录，非本人的任务工作树
$ git merge-base 52e8b678 89f0ade3
52e8b678123a508d2ba56eb449fbac5f6cb5515b
$ git diff --stat 52e8b678 89f0ade3
11 files changed, 763 insertions(+)
$ git diff --name-status 52e8b678 89f0ade3
仅 A：optional-openspec 下 10 个文件及 P580-dev3.md；未改正式文本或产品
$ git diff --stat 52e8b678 HEAD -- openspec skills
无输出（本次审阅分支起点 57382a530）
$ git diff --check && git diff --cached --check
均无输出，退出 0
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=… scope=published files=3590 hits=0 names=ok user=resolved
rc=0（本人分支，报告已暂存）
```

## 2026-12-22 · 第二轮独立审阅（取代首轮结论）

**方案可交 PM 审定。** `a3defe3bafa7ca3fa5f52db37d4dd6d49e91c5a4` 已解决首轮两项阻碍、两项警告，采纳简化建议。按 D226 一次校验 22 项通过、0 失败，有 226 条警告。仅审方案；不代表功能已实现、项目间隔离已经实测或 PM 已批准实施。

### 五项复核

| 首轮问题 | 第二轮反例及结论 |
|---|---|
| CRITICAL 1 · 两路首单 | `design.md:17–20`、`specs/init-skill/spec.md:87–93`、`tasks.md:6`：init 默认两人，直接 bootstrap 在预览和实写都带 `--agents "dev verify"`。省略后者仍只有 dev（`cmd-project.sh:423`、`cmd-bootstrap.sh:271,282,296–297,314`）；单人先停，经授权登记读回再开工（`cmd-agents.sh:202–247`）。改为两路分别核 T1、V1 真实受派者，不靠任务创建成功推断。解除。 |
| CRITICAL 2 · 配置来源 | `design.md:39–45`、`specs/init-skill/spec.md:193–205`、`tasks.md:7`：有主配置按首次决定，旧缺键与空值仍算默认。另一文件双向异流程均停，含显式、继承、工作目录发现；重建也不替换决定。合法同源链接、同流程获准选择继续用选中命令；原本仅有显式文件者按原文件使用，不视作新建。主配置丢失不是此例，PM 先恢复。跨进程边界见下。解除。 |
| WARNING 1 · 失败与自主行为 | `design.md:90–91`、`tasks.md:18,23`：候选通过、合并失败反例仅独立走读应保留两项待办；离线只判工具。正常首单另获授权后只选一路，在隔离和本地模型均核实的容器内观察输入、实际执行、消息实收、结果和副作用，不能据此声称 PM 会正确应对失败。符合 D317。 |
| WARNING 2 · 接手与发布 | `design.md:64–65`、`specs/verification/spec.md:73–88`、`tasks.md:14`：先识别已知角色和对象，V1 连同看板一起改指 T2 也不能以新会话绕过。损坏记录不自动续办；核清原工作后才显式重新接手，按当次有效选择分配新 SID，不猜旧模型。有效身份无覆盖的新会话保留模型与来源，符合正式 `dispatch:1276–1278`。生成提示和启动参数后、写提示和准备窗口前比对，变动不发布，成功用同一份输入；之后人工编辑由执行者重读发现并停工，没有承诺锁住外部编辑。 |
| SUGGESTION · 关闭 | `design.md:75`、`specs/board-and-status/spec.md:34`、`tasks.md:18` 删除两次预改看板。两轮接受且实际交付后逐项 close，读回状态、人员与证据。覆盖 `cmd-review.sh:1880–1889` 写板失败仍可能只收到警告的情形。 |

### 配置来源的实施验收边界

- **同流程不证明同项目。** `design.md:41–45` 先限定由目录确定的同一项目、已核实且获准的来源，再比较流程。不能反过来只比流程就传文件。两个旧项目都没写流程，另一个项目的路径若只从环境继承，`common.sh:518–525,562–565,929–943` 的四项身份对照并不检查该指针。`extension/team-inbox-watch.ts:193–217` 排除其他项目，而 `extension/team-notify.ts:261–281` 会直接读环境指定文件的会话和资料目录。因此保留清理、只向本项目定向传递是实质条件，不能全局导出或仅凭能读就转发。实施复验应在私有测试项目并列两套同流程配置，核另一项目的会话、通知、命令和共用 tmux 环境不沾前者配置（正式 `pm-lifecycle:160–197`，`common.sh:2241–2269`）。不借此禁止项目合法链接、指定单文件或新增归属登记。
- **同项目不证明检查可替换。** `design.md:43,45,47` 要求 PM 核对获准来源和实际检查，不允许把旧工作目录与主配置的差别本身当换命令或身份的授权。对照旧项目无新选择、明确指定同流程不同命令两例：前者保留原约定检查和实际执行人，来源冲突先核清；后者只执行已获准的指定命令一次。应观察清理后的执行窗口、恢复和验证者目录，不能只看 PM 输入。Pulse 不仅有 `data.ts:288–292` 两类摘要，还在 `:672–674` 另起 `watch --once`；`cmd-watch.sh:2222–2229,2317–2322` 清理前后都要遵守同一来源。若实作仅传给摘要、恢复外来环境或静默替换旧检查，不符合本次审定范围。

### 第二轮原始依据与限制

```text
$ git worktree list --porcelain   # 核 p580-r2.6gSiSMP6，以下 $r 指该独立检出
HEAD a3defe3bafa7ca3fa5f52db37d4dd6d49e91c5a4
detached
$ git merge-base 89f0ade300a9 a3defe3bafa7
89f0ade300a91f0f3d5b8a31bfa977b1e2b66ec1
$ git -C "$r" diff --shortstat 89f0ade300a9 HEAD
7 files changed, 98 insertions(+), 24 deletions(-)
$ git -C "$r" diff --name-status 89f0ade300a9 HEAD
仅 M：P580-dev3.md、proposal、design、tasks 及 init-skill、verification、board-and-status 三份变更条款
$ git -C "$r" diff --stat 52e8b678 HEAD
11 files changed, 837 insertions(+)
$ git diff --check 89f0ade300a9 a3defe3bafa7
无输出，退出 0
$ git --no-optional-locks -C "$r" status --porcelain --ignored=matching
校验前后均无输出（pre、post 均 0 字节）
$ cd "$r"
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all --no-interactive
✓ change/optional-openspec
✓ change/recommend-magic-context
…
✓ spec/writing-discipline
Totals: 22 passed, 0 failed (22 items)
rc=0 · v255-r2-d226 · validate.log 249 行，45156 字节
sha256 a6a9dbca8bd47d71d343f0bfda8f380d8fab9c9cffbd090b16f404740bb09f70
# 回本人任务工作树
$ git diff --check && git diff --cached --check
清除报告末尾多余空行后均退出 0
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=… scope=published files=3590 hits=0 names=ok user=resolved
rc=0（第二轮报告已暂存）
```

逐项按日志 `✓` 标题统计：17 份正式规格计 225 条正文超过 500 字符、1 条 `seat-visibility` Purpose 占位提示；两项变更下无警告。以上为非严格校验，不外推全库严格通过。PM 于 08:48 UTC 确认完整输出、退出码、版本和前后状态五份原件均已私存比对一致。复核归属、摘要和占用后只移除本人五份临时文件和空目录，独立检出留 PM 处理。首轮结果仍见 `c6e5c99973b5`。没有复跑单项、运行产品、套件、模型或容器。后续按 `design.md:79–85` 由 PM 决定与记忆方案顺序；后落地者按届时正式文本重比、复审，不直接拼接两份替换。
