# P581 · Pi 兼容、活动与排队说明及三处测试文字勘误

agent: dev-bob · status: 静态交付，待非作者补验 · time: 2026-12-22T08:03:39Z
branch: `task/P581-pi-maintenance-corrections` · PR/MR: -

**授权的六份文件已按范围改完并分步提交；没有改运行逻辑、默认值、模板、配置或规格。** 日常页删去重复的适配参数和换 CLI 步骤，参考页保留七项旧设置、参数表、Pi 承诺、冻结边界及入口能力差异；两段失效旧例改标历史记录。活动说明按实际模式区分默认显示、环境覆盖和交互偏好，排队说明不再把记录当作持锁证明。`smoke.sh` 只在 6g、7b、12b-h0b 三处各删两个反引号。作者仅做静态检查；原分组及原始错误的消除必须由非作者在独立环境补验，本报告不宣称行为验收通过。

## Deliverables

| Path | What |
|---|---|
| `skills/teamsmith/SKILL.md` | 精简适配专节和索引；保留参考页入口；纠正活动列默认说明及章节引用 |
| `skills/teamsmith/references/agent-adapters.md` | 保留七项设置和参数表；补充 PM/worker 入口差异、模板与通知边界；旧 codex/opencode 示例仅作历史记录 |
| `skills/teamsmith/references/protocol.md` | 区分活动展示与巡检；用实际锁证明的详段取代“记录即可复用”的概括 |
| `skills/teamsmith/references/workflows.md` | 写清文本/JSON、交互界面的活动优先级及新模板未导出赋值的边界 |
| `skills/teamsmith/references/troubleshooting.md` | 将环境变量关闭活动的说明限定到文本/JSON，交互界面指向自身偏好 |
| `skills/teamsmith/tests/smoke.sh` | 4808、6457、10209 三行各删除一对反引号，其余字节不变 |

分步提交：

| Commit | Scope |
|---|---|
| `fdab65497` | Pi 适配说明精简与历史示例、通知身份勘误 |
| `47f082599` | 活动与验收排队说明勘误 |
| `a319e1cf2` | 三处测试说明的六个反引号 |
| `3400f06a7` | PM 定点返修：章节引用 §I、活动读取范围、新模板未导出赋值说明 |

## 保留、删减与依据

1. **适配说明**：删掉 `SKILL.md` 中重复的四键表、占位符清单和换 CLI 步骤，没有删掉参考页的四个 worker 设置、三个 PM 设置、worker/PM 参数表、`pm-side` 标记、通知占位符、后台能力差异或日志优先级。依据 V247 与 `agent-adapters#The contract promises Pi; the launch and notify seam is an internal frozen seam`，只承诺 Pi，旧项目入口继续可写、可诊断，不作其他 harness 的兼容承诺。
2. **模板与通知**：参考页 §§2–4 明确自定义命令也可启动 Pi、内置扩展不会自动补齐、`{prompt_file}` 不应包命令替换、通知模型/提供方可能为空或来自上一任务。§§6–7 两段旧例保留原配置和旧实测事实，但标题与前置说明禁止照抄或为此放宽当前解析；通知段的准确行号以 09:10 追加节的更正为准。
3. **活动与巡检**：`SKILL.md:73`、`protocol.md:483–491`、`workflows.md:445,479,485–491`、`troubleshooting.md:762` 统一为默认显示；文本/JSON 依次采用显式参数、导出的环境变量、默认开启，交互界面无显式参数时采用 `state/panel.conf`。新模板里未导出的 `TEAM_MONITOR_ACTIVITY=0` 本身不会传给面板。关闭活动只表示活动展示不读会话/日志，不泛指其他功能。默认 3 秒刷新、900 秒巡检、v1.38.0 历史事实及模板值未改。
4. **排队**：`protocol.md:828–833` 删除“或凭一条活记录即可证明持锁”的表述，保留并指向 `:866–894` 的同一资源复用、另一资源非阻塞尝试、无证明按顶层处理三种路径。记录仍用于说明持有者和心跳，不替代实际锁定的描述符与文件身份；未改 `verification#The hard timeout covers the gate run, not the queue`。
5. **P576 边界**：范围核对只有任务书授权的六份产品/测试文件和本报告；未带入 README、初始化模板、记忆指引或接手指示，未改 OpenSpec 文件。

## OpenSpec assessment

N/A — `change: -`，本任务按现有规格做文字勘误，不创建或修改规格工件。只读核对了 `agent-adapters` 的 Pi/冻结边界、`panel` 的默认活动列和 `verification` 的验收排队条款。

## 三处测试文字：实际行号与前后对照

以下摘自最终 `git diff --unified=0 52e8b6781..HEAD -- skills/teamsmith/tests/smoke.sh`，行号在改后文件中仍为 4808、6457、10209：

```diff
@@ -4808 +4808 @@
-# F5 起模板用 `--session-id {session_id}` 消费身份占位符（裸 {session_id} 不算绑定），
+# F5 起模板用 --session-id {session_id} 消费身份占位符（裸 {session_id} 不算绑定），
@@ -6457 +6457 @@
-  assert_eq "M31-WT 突变：工作树腿摘掉后 `dev: ` 行一条不剩（本段的红线就在这条腿上）" \
+  assert_eq "M31-WT 突变：工作树腿摘掉后 dev:  行一条不剩（本段的红线就在这条腿上）" \
@@ -10209 +10209 @@
-  "M45 对抗帧②：内容仍然读作框内容（BUSY）——被误标的块喂退了保守分支，没有白打字；P67 起边框邻行\n     （` Changelog: https://x`，非状态行形状）也是内容，所以期望串按帧的真实内容加长了这一段；P80：下边框改取最低合格候选后几何 [1 5]→[1 7]，框自带的上边框那一行（40 个 ─）现在也落在框内算内容，期望串据此再加这一段（更强，不是放宽）"
+  "M45 对抗帧②：内容仍然读作框内容（BUSY）——被误标的块喂退了保守分支，没有白打字；P67 起边框邻行\n     （ Changelog: https://x，非状态行形状）也是内容，所以期望串按帧的真实内容加长了这一段；P80：下边框改取最低合格候选后几何 [1 5]→[1 7]，框自带的上边框那一行（40 个 ─）现在也落在框内算内容，期望串据此再加这一段（更强，不是放宽）"
```

`git diff --numstat` 为 `3 3`，逐词差异只显示三对反引号消失。`<<EOF`、变量展开、参数解析、标题文字、输入样本、匹配式、期望串、排序、分组及输出过滤均未改；没有新增检查或跳过。

## Verification evidence（作者实际执行）

```text
$ git diff --check 52e8b6781..HEAD
rc=0
$ bash -n skills/teamsmith/tests/smoke.sh
rc=0
$ git diff --name-status 52e8b6781..HEAD
M skills/teamsmith/SKILL.md
M skills/teamsmith/references/agent-adapters.md
M skills/teamsmith/references/protocol.md
M skills/teamsmith/references/troubleshooting.md
M skills/teamsmith/references/workflows.md
M skills/teamsmith/tests/smoke.sh
$ git diff --stat 52e8b6781..HEAD
6 files changed, 71 insertions(+), 68 deletions(-)
$ git status --short --branch
## task/P581-pi-maintenance-corrections
```

源文件逐段核对：`common.sh` 的 literal argv 校验拒绝 `$` 与反引号；自定义启动仍走模板路径；`main.tsx` 对文本/JSON采用显式参数后环境值，交互界面采用显式参数后面板偏好；`settings.ts` 的活动偏好默认开启；`cmd-watch.sh` 不为 Pulse 另加活动参数；新模板的活动赋值没有 `export`。PM 指出的两处 §D 引用已改为实际标题所在的 §I，最终新增章节引用只有这两处 §I。

### 范围、公开内容与账本隐私（报告已写入并暂存）

```text
$ git diff --check
rc=0
$ git diff --cached --check
rc=0
$ git diff --cached --name-status 52e8b6781
A docs/team/reports/P581-dev-bob.md
M skills/teamsmith/SKILL.md
M skills/teamsmith/references/agent-adapters.md
M skills/teamsmith/references/protocol.md
M skills/teamsmith/references/troubleshooting.md
M skills/teamsmith/references/workflows.md
M skills/teamsmith/tests/smoke.sh
$ bash docs/team/tools/publish-public.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
扫描了 4513 个文件 · 禁用形状 13 条 · 名单 8 条
✓ 0 命中
✓ 公开面干净
rc=0
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=… scope=published files=3583 hits=0 names=ok user=resolved
rc=0
```

两个扫描器按各自公开范围计数；没有读取名单内容，名单路径只作为参数传入。报告提交后再按同一 `ledger-ban` 固定验收行复查。

## Flip evidence（静态证据，不冒充运行红绿）

V250 记录了旧版原分组仍有三条 `command not found`；本任务没有重跑或重新声称那段历史。当前修复的静态前后是：heredoc/双引号说明文字中的三对反引号会被 shell 当作命令替换，改后同一位置只剩字面文本。完整前后行见上节。原分组的实际错误消失、原断言继续通过及“改回任一对只重现对应诊断”的行为翻转，均留给非作者隔离补验。

## Decisions and deviations

- 按 PM 08:03 的定点返修追加 `3400f06a7`：两处章节引用改 §I；不读文件限定为活动展示；补充新模板未导出的 0 不等于默认关闭。范围未扩大。
- D317 不改变本任务：未执行实测，未扩写通用验收指引。
- 未改帮助、运行脚本、测试判断、配置键、默认值、模板、规格、P576 接手段或旧版本事实；未合并、未推送。

## 未验边界与下一步

作者未运行产品、任何测试套件、容器、真实项目检查、Pi 或模型，未访问网络、凭据、其他项目、其他工作树、实际会话或在用配置；未运行 `openspec validate`，因为任务书只允许静态检查并明确禁止测试套件。没有把 V250 的后续验法写成已经通过。

下一步由 PM 安排非作者在独立环境：

1. 按原分组运行 6g、7b、12b-h0b，保留未过滤的标准输出和标准错误，确认三条旧 `command not found` 均消失、原断言通过，且没有跳过原分组或过滤错误；需要翻转时逐对恢复反引号，只应重现对应诊断。
2. 对照最终说明复核活动优先级、未导出模板赋值、活动与巡检边界，以及“真实持锁”与“只打开未锁”不能同样复用。若行为复核超出验证任务授权，应停在静态核对并明确记录，不自行扩大范围。
3. 核对本报告的真实命令与范围后走本地验收、合并流程；本分支不向远端交付。

## 08:13 静态初审返修（追加）

**结论：`6ef399ea` 只改 `SKILL.md` 与 `references/agent-adapters.md`，测试及其他产品文件未动。** 这次退回依据是源码逐字匹配与文字重复，不是作者运行测试得到的失败；本任务仍未运行产品或测试。

1. `SKILL.md:278–280`：将 `all seven empty keeps` 改为 `with all seven empty, … stays`；把原来跨行的 `not a` / `public extension point` 改为同一行的 `not a public extension point`。同段仍保留 `internal seam (frozen)`、`reserved for a possible future`、`no compatibility promise`、七项设置为空时行为不变及新建项目不问该入口。
2. `references/agent-adapters.md:255–259` 的 `{summary}` 兼容说明原样保留；`:265–272` 只保留推荐的一条 `--from-file` 命令，删除完全相同的第二条命令及其与命令不符的注释，没有新增示例。历史章节中的原有命令记录不属于这段重复，未改。

### 返修静态证据

```text
$ git diff --check 85ea9d815..HEAD
rc=0
$ bash -n skills/teamsmith/tests/smoke.sh
rc=0
$ git diff --name-only 85ea9d815..HEAD
skills/teamsmith/SKILL.md
skills/teamsmith/references/agent-adapters.md
$ git diff --stat 85ea9d815..HEAD
2 files changed, 5 insertions(+), 7 deletions(-)
```

08:13 只核对了四个短语位于同一适配段落；08:17 复查发现 `no compatibility promise` 仍跨行，已在下节返修。没有运行该测试来制造红绿结论，原有非作者隔离补验范围不变。

### 返修范围与隐私（追加报告已暂存）

```text
$ git diff --check
rc=0
$ git diff --cached --check
rc=0
$ git diff --cached --name-only 85ea9d815
docs/team/reports/P581-dev-bob.md
skills/teamsmith/SKILL.md
skills/teamsmith/references/agent-adapters.md
$ bash docs/team/tools/publish-public.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
扫描了 4513 个文件 · 禁用形状 13 条 · 名单 8 条
✓ 0 命中
✓ 公开面干净
rc=0
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=… scope=published files=3583 hits=0 names=ok user=resolved
rc=0
```

追加报告提交后仍按原规则复查同一账本禁令与公开内容扫描。

## 08:17 连续短语复核（追加）

**结论：`8f8e1408` 只调整 `SKILL.md` 同一段的断行，四个必需短语现均以连续字面形式出现。** `internal seam (frozen)` 与 `reserved for a possible future` 在 `:279`，`no compatibility promise` 与 `not a public extension point` 在 `:280`。措辞、测试、其他产品文件及通知示例未再改。

```text
$ git diff --check b6612758..HEAD
rc=0
$ bash -n skills/teamsmith/tests/smoke.sh
rc=0
$ git diff --name-only b6612758..HEAD
skills/teamsmith/SKILL.md
$ rg -n -F -e 'internal seam (frozen)' -e 'reserved for a possible future' -e 'no compatibility promise' -e 'not a public extension point' skills/teamsmith/SKILL.md
279:settings are an **internal seam (frozen)**, reserved for a possible future non-Pi adapter. They carry
280:no compatibility promise, are not a public extension point, and are never part of the new-project questionnaire.
```

这次仍只按原样字符串静态核对，没有运行测试套件或宣称实测结果。上一节关于跨行的过早结论已更正，四个短语现已一次核全。

本追加报告暂存后实跑：`git diff --check` 与 `git diff --cached --check` 均 `rc=0`；同一 `publish-public.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"` 为 `扫描了 4513 个文件 / 0 命中 / rc=0`；同一 `ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"` 为 `scope=published files=3583 hits=0 names=ok user=resolved / rc=0`。提交后再复查。

## 09:10 V256 独立静态复核返修（追加）

**结论：`34e72dd2` 修正参考页四类误述及同页同类文字；本轮产品差异只有 `references/agent-adapters.md`。** 依据是指定复核报告 `a67bcca5ed86:docs/team/reports/V256-dev3.md` 与被审候选 `a86ee244e2fd`；实现源码未改，故行为依据仍是该候选中的 `cmd-agents.sh`、`common.sh`、`cmd-watch.sh` 与 `monitor.mjs` 的逐段静态阅读。

1. **通知路径**：参考页 `:324–332` 现在明确只有自定义启动且通知键非空才加入手动通知段；内置 Pi 使用自身扩展，单设通知键不会把手动命令交给执行者；自定义启动但通知键为空时，teamsmith 不补扩展也不给手动命令。自定义 Pi 自行加载 `{notify_ext}`，与手动通知并用可能重复。通知 `{model}` / `{provider}` 可来自已登记任务、为空或属于上一任务的说明保留。
2. **预览与真实启动**：§§1、2、8 区分预览标准输出与真实启动产生的新文件和实际入参。预览不写新提示词或摘要文件，已有文件可能属于旧任务，普通 shell 也没有窗口传入的 `$0`；删除“文件必须已存在”和“手工照跑预览命令”。新任务预览 SID 只是未保留候选，真实启动另分配。真实文件及实际模板选择的 Bash `$0`、CLI 参数或文件路径只在已授权的实际派单中核对，没有增加绕过审批或隔离要求的操作提示；09:39 追加节进一步区分这些传参路径。
3. **启动与续跑**：PM 表不再写过时的固定命令串，列出当前内置扩展与 `TEAM_PM_SESSION_ID` → 显式恢复参数 → `-c` 的顺序，显式新开不续；自定义 PM 不自动获得扩展，受保护续跑必须同时绑定 provider/model 并消费 `{resume_args}`。worker 表与模型说明补上同任务复用登记模型/SID、换任务另配唯一 SID、同任务换模型须 `--fresh`。两段历史示例保留旧实测事实，但删除现用恢复命令指示。
4. **日志来源**：`:544–552` 区分未匹配与读取失败。未匹配会继续按 worker 登记工作树/SID或 PM 目录寻找 Pi 会话，两者都无才是 `none`；已选最新日志但读取失败保留 `source: log`、不可用与原因，不改读 Pi。删除“未匹配就无会话”的两处概括。
5. **同页同类**：原写“`team up --print` 不写状态、不动 tmux”过宽，09:39 已收窄为“不启动 PM、不写开场文件”，并补迁移分支及入口查询/审计边界。历史 codex 的 PATH 描述归到 2026-09-14。删除绕过审批的旗标建议及“把恢复命令加入模板”的现行建议，不把 P584 尚未实施的能力写成可用操作。

### 报告定位更正

- 初稿 `:315–317` 的通知定位偏后；V256 候选 `a86ee244e2fd` 中，自定义 Pi 与手动通知并存说明实际在 `:313–315`。本轮新增条件说明后，该段位于 `:330–332`，完整通知条件在 `:324–332`。
- 排队详段的标题 `Proved reuse is by role, identity and a really locked descriptor` 从 `protocol.md:866` 开始，不是初稿写的 `:858`；上文已改为 `:866–894`。`:852–864` 是两种锁资源与身份的前置说明，未混入详段起点。

### 本轮静态证据

七项设置仍在，worker 参数表 10/10、PM 标记块 10/10、通知占位符 8/8 均逐一静态查中；`pm-side` 标记、历史配置与旧实测事实保留。`git diff --check a86ee244e..34e72dd2` 与 `bash -n skills/teamsmith/tests/smoke.sh` 均 `rc=0`；`git diff --name-only a86ee244e..34e72dd2` 只有 `skills/teamsmith/references/agent-adapters.md`，统计为 `1 file changed, 81 insertions(+), 55 deletions(-)`。另静态确认手工照跑、PM 才执行额外命令、历史恢复命令和绕过审批建议的旧文字均已移除。上述是文本与源码核对，不是测试套件结果。

追加报告暂存后实跑：`git diff --check`、`git diff --cached --check` 与定点 `git diff --check a86ee244e..34e72dd2` 均 `rc=0`；暂存范围相对 `a86ee244e` 只有参考页和本报告。固定 `publish-public.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"` 为 `扫描了 4513 个文件 / 0 命中 / rc=0`；固定 `ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"` 为 `scope=published files=3583 hits=0 names=ok user=resolved / rc=0`。提交后按同一命令复查。

### 未验范围与交回

本轮未执行产品、测试、OpenSpec、模型、容器或真实派单，未改测试、脚本、模板、配置或其他文件。V256 给出的后续原入口 `bash skills/teamsmith/tests/smoke.sh --select 6f,6g,6i,7b,12b-h0b,19 </dev/null` 只登记为原验证人的后续定位，不是本轮执行记录；隔离、原分组、未过滤输出和原始错误对照仍须按授权单独完成。

下一步请 PM 将本分支交回 **V256 原验证人 dev3**，先复读 `34e72dd2`、后续修正与最终报告并复核本轮实际差异；通过静态复核后再按另行授权处理行为验证，不把本报告当作运行通过证据。

## 09:39 V256 第二轮复核返修（追加）

**结论：`d85f1312` 只改参考页，修正第二轮四点；依据为 `ba5138e47e66:docs/team/reports/V256-dev3.md` 与被审候选 `5206fb392a83`。** 实现代码未改，本轮只读核对了面板 JSON 入口、手动/自动通知写入、worker/PM 窗口参数和 PM 预览入口。

1. **活动核查不触发巡检**：页末现用命令改为 `team monitor --json --activity`，读取对应窗口原始 `activity[]` 的 `source`、`available`、`reason` 与路径，不凭标题或事件有无判断。静态核对该 JSON 分支直接返回原始块，不进入 `--once` 的到期巡检路径；未实际运行该命令。
2. **两路通知分别核**：删除自动通道的 `instead`。有效手动指示核目标记录中的规范化摘要（去回车、换行合并、去尾空白，并考虑修订后缀），不再要求整个收件行与原摘要文件逐字节相等；模板加载的通知扩展另核自动记录，两路同时存在时分别核两路。
3. **正文、Bash `$0` 与 CLI 入参分开**：文件是正文加行尾换行；窗口脚本里的 Bash `$0` 是独立参数，不是进程 `argv[0]`。内置 worker 或使用 `{prompt}` 的模板才把正文交给 CLI，`{prompt_file}` 只给路径，两者都不用则不自动补；内置 PM 使用 `@文件`，自定义 PM 由窗口读文件设置 Bash `$0`。删去“正文不进入命令行/就是进程 argv[0]”这类绝对说法，按实际模板核参数。
4. **PM 预览与自定义会话号收窄**：正常完整 `team up --print` 才给开场内容和完整命令；需要迁移时可只给迁移与身份预告并返回 0。只承诺不启动 PM、不写开场文件，不再承诺不查询 tmux 或绝无审计写入。自定义 PM 直接使用 `{session_id}` 无论绑定会话选项还是裸放都会被拒绝；受保护续跑仍须 provider/model 与 `{resume_args}`。

上一节第 5 点的过宽 PM 预览描述已在原文更正，第 2 点也已改为按实际模板区分 Bash `$0`、CLI 参数与文件路径；没有保留相互矛盾的两版结论。

### 第二轮静态证据

`git diff --check 5206fb392..d85f1312` 与 `bash -n skills/teamsmith/tests/smoke.sh` 均 `rc=0`；`git diff --name-only 5206fb392..d85f1312` 只有 `skills/teamsmith/references/agent-adapters.md`，统计为 `1 file changed, 39 insertions(+), 27 deletions(-)`。worker 参数表 10/10、PM 标记块 10/10、通知占位符 8/8 继续静态查中；旧的 `--once` 核查、`instead`、整行逐字节比较及 PM 预览绝对表述均已移除。上述不是产品或测试运行结果。

追加报告暂存后实跑：`git diff --check`、`git diff --cached --check` 与 `git diff --check 5206fb392..d85f1312` 均 `rc=0`；暂存范围相对 `5206fb392` 只有参考页和本报告。固定公开内容扫描为 `扫描了 4513 个文件 / 0 命中 / rc=0`；固定 `ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"` 为 `scope=published files=3583 hits=0 names=ok user=resolved / rc=0`。提交后按同一命令复查。

本轮仍未执行产品、测试、OpenSpec、模型、容器、真实派单或活动查看命令，未改脚本、测试、模板与配置。V256 首轮登记的原生六组仍待另行授权，未把文档中的 JSON 检查命令在本轮运行。请 PM 再次交回 **V256 原验证人 dev3** 复读 `d85f1312` 与最终报告。

## 2026-12-23 D318 · Git 准备修订与进程只读交接

**结论：`2aa0129e` 与 `79fc3b8d` 完成第 2 组两个临时仓库的准备修订；进程来源仍未证实，未改任何进程相关行。** 依据为最新任务书、OWNERSHIP、`reviews/V256.md` 与 `b22e42cb871a:docs/team/reports/V256-dev3.md` 第 192 行起。此前正式 FAIL 不因本次静态修订变成通过。

### 第 2 组两个临时仓库

- V256 原件证明 `foreign` 与 `probe-repo` 都因缺少作者信息而未产生首次提交，套件未开 errexit 且未检查返回值，后续继续。这不是本轮重跑结果。
- 最终 `smoke.sh:3244–3250,3275–3279` 复用现有测试身份值，但改为仅在首次命令中传递：`git -c user.name=smoke -c user.email=smoke@teamsmith commit -q --allow-empty -m x`。不写仓库本地配置，更不读写用户全局配置；后续被测命令不会继承这次提交身份。
- 两处目录准备、建库或首次空提交失败均以简短“测试仓库 …”文本调用既有 `bad` 并 `exit 1`，明确计入失败且停止后续依赖步骤。`foreign` 紧随其后的测试配置写入也检查失败并立即停止，避免配置未写成却凭身份不符误过。未加组或新检查器，未改原断言及无 tmux 时适用范围。
- 原 6g、7b、12b-h0b 三处反引号勘误保留，本轮差异没有触碰它们。按 PM 05:47 复核意见，四处新报错均不含“夹具”。Git 修订已先于进程结论提交并通知 PM，没有等待归因结果。

同类静态扫描另见 `smoke.sh:18060`（第 32 组）仍是 `git init … && git commit …`，无测试身份且未检查返回值；紧随的配置写入也未检查。该段不在本次 15 组及授权修改范围，**未修改**，请 PM 另派核处。其余 `git init` 定位逐段复核后，未发现另一处同形的“无身份首次提交”；只有 `git init` 而无首次提交的用途不混作此问题。

### 已运行 15 组的长寿进程与回收路径（源码梳理）

全局路径：双重 fork 的哨兵以文件握手停止（`:1844–1859`），EXIT 先收哨兵，再按隔离证明收本轮 tmux session/server（`:1862–1880,:1917`）。下表“未见”指未见显式长寿夹具进程，不是对所有被测命令行为作保证。

| 组 | 显式进程与回收 |
|---|---|
| 0 | 断言全局哨兵活着且不在主 shell 作业表；自身无另起长寿进程， EXIT 走上述握手 |
| 0b | 未见；技能解析器为前台短命令 |
| 0c | `:2165` 在私有 tmux 建 `sleep 30` 探针，`:2194` 显式 kill-session，私有 server 另由全局收尾处理 |
| 0d | 未见；Git 与文本检查均为前台命令 |
| 2 | 未见应保留的长寿进程；`foreign-session` 只有防御性 kill-session，两个临时库准备不是进程清理对象 |
| 4 | 未见；任务与看板前台命令 |
| 5 | 未见；add-agent 准备与输出检查 |
| 3b | 未见；另以原断言确认记录中的真 tmux 调用数为零 |
| 6 | `:3752` 的 `pi-sleep` 在 dev 窗口执行 `sleep 600`；本段不单独收 dev 窗口，留给后续段及全局 session/server 收尾 |
| 6f | 未见；预览、通知命令与文档检查均为前台短命令 |
| 6g | 假 agent 完成文件、提交和通知后退出；`:4879` 另 kill adapter 窗口，最终仍有全局收尾 |
| 6i | 含直接后台 `fake-pm-name`、多个 PM 窗口的 `sleep 600` 与一个 `sleep 30`；详见下方候选与边界 |
| 7b | 未见；digest 与变异检查均为前台命令 |
| 12b-h0b | 未见；帧生成与判据检查均为前台命令 |
| 19 | 未见；声明读取与文档反例检查均为前台命令 |

### 40172 不能归因，6i 只有候选形状

公开复核材料只有容器内 PID 40172、名称 `sleep`、状态 S；没有参数、父进程、启动时刻或窗口，原容器已移除。未接触原始私存现场，也不能从相同进程名倒推来源。

- **直接后台候选**：`:5320–5327` 创建 `fake-pm-name`（脚本末行 `sleep 300`），以 `$!` 记录启动时的 shell PID，身份检查后只 `kill "$PM_IDP"`。这里没有 `wait`、子 PID、进程组、参数或启动时刻记录；它不属于 tmux 窗口，不能靠全局 window 收尾解释。该形状值得优先取证，但 `/bin/sh` 是否以及何时优化为同 PID 的 `exec` 不能靠阅读代替实测，故仍不是 40172 的来源证据。
- **PM 窗口候选**：`fake-pm.sh` 在 `:5390` 执行 `sleep 600`，后启动的 `pm-bare` 在 `:5558` 执行 `sleep 600`，`:5579` 另有 `sleep 30`。`pm_close_windows`（`:5436–5438`）kill PM 窗口并等待“登记的本项目 PM 已死”，并未记录每个后代的 PID/PPID/starttime。窗口路径也不能证明或排除某次残留。
- **其他候选**：6 的 `pi-sleep`、0c 的 `sleep 30` 和全局哨兵都有不同启动与回收路径。只有进程名和 S 状态不足以在这些路径与 6i 之间选择。

### 给非作者的最小隔离对照与取证建议（未执行）

1. **先复现直接后台形状，不跑整套**：在另行授权的一次性隔离环境中，分别启动当前 `#!/bin/sh` + 末行 `sleep 300` 与仅作对照的 `exec sleep 300` 小脚本。杀启动时记录的 PID 前后，各取一次进程树；当前形状必须有 `wait` 的实验观察点，但不据此修改产品。对照只用于判断 shell/子进程关系，不预设修复。
2. **再核 PM 窗口路径**：仅在私有 tmux 中启动同一假 PM，调用原 `pm_close_windows`，前后记录窗口、启动者及全部后代。与直接后台形状分开，避免把两类 sleep 混为一谈。未复现时不增加等待或反复跑到出现为止。
3. **必要时才做一次全 15 组基线**：外部观察器按 `sections.tsv` 的段落边界采样，不改候选、不拦截 kill。记录 PID、PPID、PGID、SID、args、exe、cwd、starttime、父链与 tmux 映射；现有 `:9698–9699` 的 PGID/start 字段可作取证格式参考，但该段不在 15 组且不是来源证据。进程检查失败仍保留 FAIL，同时完成其余只读检查，不放宽后检。收尾只处理已核实属于该实验的 PID/进程组，不批量按名称杀进程。

取得能把 PID、父链、参数和启动时刻对应到具体段落的实际证据，并由 PM 明确返修后，才可改进程相关行。当前没有该证据，因此未加等待、未放宽后检、未杀进程、未改产品或测试清理。

### 本轮实际静态检查与范围

```text
$ git diff --check 12f587f06..HEAD
rc=0
$ bash -n skills/teamsmith/tests/smoke.sh
rc=0
$ git diff --name-only 12f587f06..HEAD
skills/teamsmith/tests/smoke.sh
$ git diff --stat 12f587f06..HEAD
1 file changed, 12 insertions(+), 4 deletions(-)
```

相对 `12f587f06` 的产品差异只有 `smoke.sh` 第 2 组两处准备；本报告另记本次交接。未执行产品、测试套件、容器、模型或真实 Git 实验，未改用户设置、其他目录、进程相关行，未接触原始私存现场。

报告暂存后实跑：`git diff --check`、`git diff --cached --check`、`git diff --check 12f587f06..79fc3b8d` 均 `rc=0`；暂存范围相对 `12f587f06` 只有 `smoke.sh` 和本报告。固定公开内容扫描为 `扫描了 4513 个文件 / 0 命中 / rc=0`；固定 `ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"` 为 `scope=published files=3583 hits=0 names=ok user=resolved / rc=0`。提交后按同一命令复查。

下一步由 PM 将 Git 修订交非作者静态复核，并按另行授权的隔离环境执行上述最小对照；第 32 组同类准备另派。原六组及其前置的上次结果只属于 `12f587f06`，不是 `79fc3b8d` 的行为验收。

## 2026-12-23 06:32 · 6i 直接后台进程残留定点修订

**结论：`20fb7329` 只改 6i `fake-pm-name` 的直接后台场景，去掉了产生长时子进程的等待方式；原两项身份正反判断保持同一真实 PID。** 依据是 `9c5cff3aa:docs/team/reports/V258-dev.md` 前 36 行及 PM 的明确返修。V258 证明本次 `/bin/sh` 脚本被 TERM 后子 `sleep 300` 仍存活，且只补 `wait` 不能解决；该复现仍不能追认原 40172 的来源。

### 修订内容

- `smoke.sh:5320–5346` 改用 Bash 内建 `IFS= read -r -t 300`，在本场景私有 FIFO 上有界等待。父 shell 以动态 FD 打开 FIFO，避免占用套件既有描述符；脚本没有 `sleep` 或其他长时子进程，命令行仍含 `fake-pm-name`，没有伪造 `ps` 或把命令行改成只有 `sleep`。
- 原 `sleep 0.5` 未增加，`:5332–5335` 两项探针仍把同一个 `$PM_IDP` 分别配脚本名期望 `yes`、配另一名称期望 `no`。探针文本与调用未改，不凭设计推断它们已经实测通过。
- 脚本创建/chmod、FIFO 创建和打开失败均 `bad` 后 `exit 1`；身份检查前进程意外退出也明确失败。清理只向本次 `$PM_IDP` 发 TERM，随后 `wait` 要求状态 143，再以 `kill -0` 失败确认该 PID 已退出；最后关闭本次动态 FD 并只删除本次 FIFO。没有批量按名称或进程组杀进程，没有吞掉失败、增加等待或放宽原判断。
- 未改其他进程场景、两个 Git 准备、原三处反引号勘误或第 32 组。上一节 D318 的候选分析是修改前记录，本节是 V258 证据和 PM 授权后的新处理，不把原 40172 归因补写成事实。

### 实际静态检查与未验边界

```text
$ git diff --check 1b0b75f6..20fb7329
rc=0
$ bash -n skills/teamsmith/tests/smoke.sh
rc=0
$ git diff --name-only 1b0b75f6..20fb7329
skills/teamsmith/tests/smoke.sh
$ git diff --stat 1b0b75f6..20fb7329
1 file changed, 22 insertions(+), 3 deletions(-)
```

本轮未运行实验、产品或测试套件，未启动 FIFO/脚本/tmux/容器，未接触真实环境或原始私存现场。`bash -n` 只证明 shell 语法，不证明 FIFO 等待、身份正反判断或清理已经通过。

报告暂存后实跑：`git diff --check`、`git diff --cached --check`、`git diff --check 1b0b75f6..20fb7329` 均 `rc=0`；暂存范围相对 `1b0b75f6` 只有 `smoke.sh` 和本报告。固定公开内容扫描为 `扫描了 4513 个文件 / 0 命中 / rc=0`；固定 `ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"` 为 `scope=published files=3583 hits=0 names=ok user=resolved / rc=0`。提交后按同一命令复查。

下一步由非作者在独立隔离环境单独对照：同一 PID 的脚本名 `yes` / 另一名称 `no`、等待期间不存在长时子进程、提前退出与准备失败会报错、定向 TERM 后 `wait=143` 且本次 PID 不再存活、FIFO 已清理，并保留完整进程与退出证据。V256 正式 FAIL 仍需其后续独立复验，不由本次静态修订解除。

## 2026-12-23 07:38 · 6i 中断与提前失败的本次资源清理

**结论：`1191c6d1` 复用现有 PID+启动时刻回收，并在既有 EXIT 中只补本次 FD/FIFO 的所有权清理；正常身份判断和 `wait=143` 未改。** 依据为 `3a1620a27:docs/team/reports/V256-dev3.md` 第四轮及 PM 07:46 对草稿的两点复核。未运行中断反例或其他实验。

### 所有路径如何收尾

| 路径 | 静态控制流 |
|---|---|
| 未到 6i 或脚本准备失败 | `:1861–1865` 在任何 EXIT 前把路径、FD 和两个所有权标志初始化/清空，继承值不会触发误删或误关；此时尚未取得资源 |
| `mkfifo` 失败 | `PM_ID_FIFO_OWNED` 仍为 0，不能删除已有路径；原错误经 `bad` 保留并 `exit 1`，未启动进程 |
| FIFO 打开失败 | 仅 `mkfifo` 成功后才置 `PM_ID_FIFO_OWNED=1`，EXIT 只删本次管道；`PM_ID_FD_OPEN=0`，不会关闭继承或未知 FD |
| 启动后登记失败 | 紧邻启动调用 `tmp_root_track_pid`；失败时只对本次 `$PM_IDP` 发 TERM、`wait` 并检查，另报登记失败，不使用名称或进程组清理 |
| 登记成功后单独中断/提前失败 | 既有 `tmp_root_reap_all` 按登记的 PID+启动时刻处理活动进程；随后 EXIT 仅在本轮所有权标志为 1 时关闭 FD、删除 FIFO。首错不改，未新建看护或信号处理 |
| 原身份断言失败或正常结束 | 两项 `yes/no` 仍读同一 `$PM_IDP`；普通不匹配仍走原失败累计后清理。正常路径 TERM 本次 PID、`wait=143`、`kill -0` 核实，再关闭并删除，最后将所有权标志归零 |
| 关闭或删除失败 | 正常路径 `bad` 并 `exit 1`；EXIT 再尝试且把失败写到 stderr，不把首错吞掉。`--keep` 不跳过活动进程回收或本次管道删除 |

等待方式恢复为已静查的 `IFS= read -r -t 300` + 继承本次 FD，不再从路径重开读端，也不以 EOF 作为未经证明的兜底。进程回收依据是现有登记，不是管道形状。全局改动只有 `:1861–1865` 的所有权初始化及 `:1921–1938` 对本次 FD/FIFO 的清理，其他全局信号、库、测试场景、Git 准备和第 32 组未改。

### 实际静态检查与实测缺口

```text
$ git diff --check 188c4b62..1191c6d1
rc=0
$ bash -n skills/teamsmith/tests/smoke.sh
rc=0
$ git diff --name-only 188c4b62..1191c6d1
skills/teamsmith/tests/smoke.sh
$ git diff --stat 188c4b62..1191c6d1
1 file changed, 46 insertions(+), 1 deletion(-)
```

本轮未运行产品、实验、容器、模型或套件，未启动新进程/FIFO，未接触真实环境或原始私存现场。静态路径说明不证明单独 INT、提前死亡、登记失败、关闭失败、删除失败或 `--keep` 反例已经通过；V256 正式 FAIL 不因此解除。

报告暂存后实跑：`git diff --check`、`git diff --cached --check`、`git diff --check 188c4b62..1191c6d1` 均 `rc=0`；暂存范围相对 `188c4b62` 只有 `smoke.sh` 和本报告。固定公开内容扫描为 `扫描了 4513 个文件 / 0 命中 / rc=0`；固定 `ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"` 为 `scope=published files=3583 hits=0 names=ok user=resolved / rc=0`。提交后按同一命令复查。

请交回同一验证人 dev3，在独立环境分别核：6i 前放置继承值不会误删/误关、`mkfifo` 失败不删已有对象、打开失败只收本次 FIFO、登记成功后的 INT 与提前失败均只收本次进程和管道、原 `yes/no` 与正常 `wait=143` 保持、关闭/删除失败可见且首错保留、`--keep` 无活动进程及本次 FIFO。
