# P596 · 独立交互 Agent 首轮提案

agent: dev · phase: propose · 2026-12-29 UTC · branch: `task/P596-interaction-agent-proposal` · PR/MR: -

**建议先审输入来源和暂停时点，再决定是否实施。** 同一段“继续”既能由用户提交，也能由工具打进窗口。现有代码没有证明忙时能区分两者。不能拿模型看到的先后当授权先后，也不能拿暂停通知当停工结果。只完成方案，单项严格检查通过；未验证产品行为。

## 建议与待定

- [用户实际经历与跨入口往返](../../../openspec/changes/add-interaction-agent/design.md#L3-L30)；[待裁决四项](../../../openspec/changes/add-interaction-agent/design.md#L98-L107)：默认入口何时启动、模型初值和私人历史、能否沿用普通提交、暂停从何时起拦下新动作。默认启用、明确指令直接交 PM、项目事实只问 PM 和直达 PM 均按 D291，不重开讨论。
- [出处反例与行动先后](../../../openspec/changes/add-interaction-agent/design.md#L66-L84)：`skills/teamsmith/scripts/lib/outbox.sh:601–604,769` 能模拟提交；`skills/teamsmith/extension/team-inbox-watch.ts:1395–1415` 只证明特定提醒实收；`skills/teamsmith/scripts/lib/cmd-agents.sh:1818–1845,1893–1897` 窗内启动先于派单和看板。因此输入证明、暂停两种先后和已启动未登记都交非作者分别核实。
- [三批分工和五组观察](../../../openspec/changes/add-interaction-agent/tasks.md#L5-L42)；[共用文件交接](../../../openspec/changes/add-interaction-agent/design.md#L92-L96)。请 PM 先安排非作者审阅与裁决，不派实施；问答能用也不能替代完整交办。

## 工件与证据

基线 `59ab4fcb6045fa08e95251cae964c362a98bfde5`，以下均在 `openspec/changes/add-interaction-agent/`。写前未找到本工作树生成的 `.pi/prompts/opsx-propose.md` 和 `.pi/skills/openspec-propose/SKILL.md`，按指定阶段页和本地 `spec-driven` 逐件指令办理。未安装或联网。

| 提交 | 暂存清单，相对变更目录 |
|---|---|
| `ca2ae334d` | `.openspec.yaml`、`proposal.md` |
| `6cde7fda2` | `specs/{dispatch,init-skill,memory-and-deps,notify-and-inbox,pm-lifecycle}/spec.md`，7 条新增要求、17 个场景 |
| `e4da8d1c6` | `design.md` |
| `1926a5cbd` | `tasks.md`，7 项均未实施 |

最初 `export OPENSPEC_TELEMETRY=0` 后两条裸命令 `openspec list --json`、`openspec context --json` 各退出 127，`openspec: command not found`。按本仓 P592 记录只为命令进程补已有路径。以下各行退出 0，输出摘录省略本机路径；五项 `show` 的编号为上表五个能力名，分别导出概览和含场景的正文，对照场景索引及有关条款。下方用循环简写重复命令。

```bash
export OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"
openspec list --json
# recommend-magic-context 0/5; preserve-project-plans 0/6; isolate-agent-acceptance 6/6
openspec context --json
# source=nearest role=openspec_root members=[] status=[]
openspec new change add-interaction-agent
# Created change 'add-interaction-agent' at openspec/changes/add-interaction-agent/
openspec status --change add-interaction-agent --json
# schemaName=spec-driven; proposal=ready
openspec instructions proposal --change add-interaction-agent --json
openspec list --specs
# 20 capabilities; 五项均已有正式规格
for id in pm-lifecycle init-skill memory-and-deps notify-and-inbox dispatch; do
  openspec show "$id" --type spec --json --no-scenarios
  openspec show "$id" --type spec
done
openspec instructions specs --change add-interaction-agent --json
openspec instructions design --change add-interaction-agent --json
openspec instructions tasks --change add-interaction-agent --json
# 依次取得 proposal.md、specs/**/*.md、design.md、tasks.md 指引
openspec status --change add-interaction-agent
# Progress: 4/4 artifacts complete
# All planning artifacts complete!
openspec validate add-interaction-agent --strict
# Change 'add-interaction-agent' is valid
```

四笔方案提交前各执行下列四行，均退出 0。前两项无输出，第三项分别仅上表文件，第四项尾部一致。本报告单独暂存时四行均退出 0，前两项无输出，清单只有 `docs/team/reports/P596-dev.md`，末行 `scope=published files=3667 hits=0 names=ok user=resolved`。报告提交后的结果随通知交回，不提前记为通过。

```bash
git diff --check
git diff --cached --check
git diff --cached --name-only
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
# scope=published files=3666 hits=0 names=ok user=resolved
```

## 未验边界

本次不是缺陷修复或独立验收，无翻转结果或实施评分。只做任务书限定的静态工作；没有启动产品、团队、模型、容器或运行行为测试。忙时来源识别、实际工具和上下文限制、两端送达、并发动作次数及恢复体验均未验。未改正式规格、其他方案、产品、安装和在用项目，分支仅本地交付。

## 10:14 UTC 退修后补记 · 交原审阅者复审

**首稿未获接受。** 上文的设计行号固定在 `fd0be3374`，不能用于修订稿。以下定位按 `02c9980a`，相对 `openspec/changes/add-interaction-agent/`。只改设计、原场景和原任务；仍未证明忙时能辨认用户、阻止重做或让旧程序遵守新限制。

| 项 | 首稿缺口 → 修改后的判断 | 定位 |
|---|---|---|
| 1 | 把恢复与提交混在一起 → 本人交出、仅恢复、补投、同文新提交分别核。原文件投递不变；两条命令都带 `human`，不能据此认定新授权。 | `747cd6e5`，design:71–84、notify-and-inbox:26–29、tasks:9；对照原代码 `skills/teamsmith/scripts/lib/{draft-entry.sh:24–48,cmd-draft.sh:70–94}` |
| 2 | 未区分收到和认出对象 → 两端均分别看未处理、同名待核、无任务号但明确登记和在途；旧问题的“继续”无权恢复。 | `747cd6e5`、`ec566b31`，design:86–98、notify-and-inbox:31–35、dispatch:7–11、tasks:13 |
| 3 | 只查换窗前会漏掉写提示 → 先做只读判断，准备、窗口操作、工作资格和结果分开核。 | `ec566b31`，design:100–111、dispatch:7–22、tasks:14；对照 `skills/teamsmith/scripts/lib/cmd-agents.sh:1370–1390,1706–1749,1787–1845,1893–1897` |
| 4 | 清待办或退回旧程序可能丢限制 → 保留已办及暂停依据，接手不明不启动关联步骤，直达 PM 和无关工作不受阻。 | `02c9980a`，design:42–50,67,123–127、pm-lifecycle:7–15、memory-and-deps:7–21、tasks:7,18–19,34 |

**仍待裁决**：design:129–138。包括按需打开时旧 PM 未连接如何使用，首次模型取保存值而非推断运行值及服务影响，普通输入不能区分时同入口一次提交的选择，以及暂停生效点。实际来源无法证明在 1.3 停；如须改变现行派单、重试或失败处理则在 2.2 停。未改原人工投递或普通派单规则。未实施、未做实验、未执行全套检查。

### 本轮检查原件定位

本轮命令在本人工作树执行，输出摘录如下，不另存临时目录。可按三笔提交各自 `git diff <提交>^ <提交>` 核对原差异；首稿独立检查另见 `336a9752d:docs/team/reports/V268-dev-bob.md` 末节，不充本轮证据。

```bash
export OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"
openspec status --change add-interaction-agent
# 0 · Progress: 4/4 artifacts complete
# All planning artifacts complete!
openspec validate add-interaction-agent --strict
# 0 · Change 'add-interaction-agent' is valid
git diff --check fd0be3374 HEAD
# 0 · 无输出，HEAD=02c9980a
git diff --name-only fd0be3374 HEAD
# 0 · design.md、tasks.md 和上述四个 specs/<能力>/spec.md
git diff --cached --stat
git diff --cached --check
git diff --cached --name-only
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```

末四行在三笔方案提交前分别执行，均退出 0；范围依次为设计与任务加 notify-and-inbox、加 dispatch、加 pm-lifecycle 与 memory-and-deps。差异依次 `3 files +24 -9`、`3 files +18 -5`、`4 files +24 -14`；空白检查均无输出，扫描尾部均为 `scope=published files=3667 hits=0 names=ok user=resolved`。补记单独提交，最终检查结果随通知交回。

## 18:25 UTC 续办 · 四项已定，交原非作者复核

D336 的 ABAA 取代上文“仍待裁决”和沿用 PM 模型的建议。对照 `4a55200d7:docs/team/reports/V268-dev-bob.md:76–89`，本次仅修订 `47bd33246..1b3a0105` 的六份提案文件：

- `design.md:5,42–51,97,130–137`、`proposal.md:9–12,30–32`：新项目按需启动、旧项目主动采用；范围明确且暂停已登记才阻止新步骤，已开始的另核。
- `specs/init-skill/spec.md:3–10`、`specs/memory-and-deps/spec.md:5–13`、`tasks.md:7–8,19`：建队、直达 PM 不问交互模型。首次使用交互 Agent 单独选，可选同款但不预选，不继承私人对话的服务许可。
- `design.md:74,85`、`specs/notify-and-inbox/spec.md:26–31`、`tasks.md:9`：普通提交无法区分新旧时，同入口一次专用发送已获准；仍要证明来源，已发送的普通提交不自动重发。

沿用上文关闭遥测和 PATH 的设置。方案提交前 `git diff --cached --stat`、`git diff --cached --check`、`git diff --cached --name-only` 和上文固定账本检查均退出 0，分别为六件 +35 −32、无输出、仅上述六件、`files=3667 hits=0 names=ok user=resolved`。在 `1b3a0105` 执行以下三行，均退出 0：

```bash
openspec status --change add-interaction-agent
# Progress: 4/4 artifacts complete
openspec validate add-interaction-agent --strict
# Change 'add-interaction-agent' is valid
git diff --check 47bd33246 HEAD
# 无输出
```

这些检查不证明能辨认忙时输入、限制私人内容外发或阻止重复动作。未实施、未实验，未接入运行环境。报告提交后的检查结果随通知交回。

## 18:43 UTC 补记 · 暂停与实际交出工作

按 `321f177b0:docs/team/reports/V269-dev-bob.md:15–21` 澄清一处顺序。`0e937cdb` 的 `proposal.md:12`、`design.md:107–108`、`specs/dispatch/spec.md:5–11,16`、`tasks.md:14`：暂停登记与实际交出共用短锁排序。已获准但暂停先登记，执行命令调用应为零；交出在先或无法确定是否交出，核实结果，不重发、不报已停。这是待验证的方案，不是已复现或已修复的故障。

`openspec validate add-interaction-agent --strict` 退出 0，`Change 'add-interaction-agent' is valid`；`git diff --check eaee70346 HEAD` 退出 0，无输出。方案暂存仅上述四件，+9 −7，空白检查退出 0；固定账本检查退出 0，`files=3667 hits=0`。未运行产品或实验，交原审阅人定点复核。
