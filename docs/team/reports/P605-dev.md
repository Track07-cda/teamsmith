# P605 · 配置 PM 模型时确认项目资料使用范围

agent: dev · status: PROPOSED · time: 2026-12-30 UTC

branch: `task/P605-pm-model-scope` · PR/MR: -

**在原建队或更换 PM 模型的决定中确认资料用途。** 已有授权覆盖本次使用，PM 就直接查证，不在启用、首问或后续请求时再问用户。原范围缺证或实际超出时，仅受影响的发送待核，回原设置途径确认缺失或改变的部分。D341 不是发出任何真实资料的许可。

## 交付与依据

方案 `5ed7bb4a77f01e48838f496db197ddea3e9e93b7`，目录树 `72e57415b092772014b1bd39d130c3db71e62e70`。以下行号相对 `openspec/changes/add-interaction-agent/`，对照 D291、D336、D339、D341 和原方案审查第 123–137 行。

| 修订处 | 核对结果及对方案的影响 |
|---|---|
| `proposal.md:9`、`design.md:52–54`、`specs/init-skill/spec.md:5,10` | 正式 `init-skill:223–225,462–470` 与 `skills/teamsmith-init/SKILL.md:38–41,56–70`：默认或显式选模均可建队；原有项目保留配置，不再读取默认值。故在原方案列明范围，不增加首次输入，保留或自动迁移不新增许可。 |
| `specs/memory-and-deps/spec.md:5,13–14,33`、`tasks.md:7` | `skills/teamsmith-config/SKILL.md:34–49,60–63`、正式 `memory-and-deps:674–676,701`、`panel:2466–2478`：沿用原预览与授权，选项一次选定、手输按原确认。`cmd-config.sh:1076–1094,1481–1487` 中 `set` 解析时跳过 `--yes`，显式升级用它决定是否写；两者都不能证明授权内容。非交互看事先依据。`cmd-project.sh:749–758`、`cmd-bootstrap.sh:234–242` 不把普通重入当改选；已获准重建若确实改选，同样核范围。 |
| `design.md:71–72`、`specs/notify-and-inbox/spec.md:11–15,21`、`tasks.md:41–42` | 正式 `pm-lifecycle:127–138` 与 `cmd-watch.sh:398–403`：保存 B 不切换当前 A。`467190e49` 的 `cmd-chat.sh:35–38,49–70` 只问本次交互对话；`85b16c629` 的 `team-chat-exchange.ts:129–156,207–209` 记录模型与地址摘要，`scripts/chat-exchange.mjs:490–494` 只核待命。均不能代替 PM 账户、资料、费用及并发依据。依 V272:324–339，首次、工具后续和重试均须核实际去向，不从地址推定账户；实际回告前再核是否可交出。 |

## OpenSpec 评估与验收记录

仅方案。保留七项未勾选、原五组往返。原版式问题两次查证必须都能完成；对照同名服务换到未获准账户、旧配置只有模型名或私聊许可，受影响发送必须为零。待命、直达优先、取消不保证在途已停或未收费，均见 `design.md:71–72`。没有发现需要改变既有确认次数或增设审批的冲突。

本人工作树执行，路径省略本机前缀。以下每条退出 0，首次严格检查及报告首次暂存检查除外。

```bash
export TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"
pwd && git branch --show-current && git status --short
# .worktrees/dev · task/P605-pm-model-scope · 起点干净
git rev-parse HEAD HEAD:openspec/changes/add-interaction-agent
# bdee423d0d4aac1099821e9b399fa57884482840
# b1bf7f83e578feaf92207aa1bf66329ae76acd1a
git diff --exit-code b770972db HEAD -- openspec/changes/add-interaction-agent
# 无差异
git show 467190e49:skills/teamsmith/scripts/lib/cmd-chat.sh | head -90
# 允许本次向所选服务发送上述对话内容 [y/N]：
git show 85b16c629:skills/teamsmith/extension/team-chat-exchange.ts | rg -n 'model|permission|allow|permitted'
# 350:  pi.on('model_select', (_event, ctx) => retire(ctx))
openspec list --json
# add-interaction-agent: completedTasks=0 totalTasks=7 in-progress
openspec context --json
# source=nearest members=[] status=[]
openspec status --change add-interaction-agent --json
# isPlanningComplete=true; proposal/specs/design/tasks: done（只说明规划文件齐全）
openspec validate add-interaction-agent --strict --no-interactive
# 首次 rc=1：init-skill、memory-and-deps 各一处 Requirement text is very long (>500 characters).
# 缩短新增总述，范围明细放在原场景，重跑同命令 rc=0：Change 'add-interaction-agent' is valid
git diff --check
git diff --cached --check
git diff --cached --name-only
# 方案两项差异检查无输出；暂存仅上表六件，+17/-10。报告另笔，仅 docs/team/reports/P605-dev.md。
# 报告首次 git diff --cached --check 退出 2，第 3 行 trailing whitespace，已去掉行末两空格。
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
# 方案提交前 scope=published files=3705 hits=0 names=ok user=resolved，rc=0
# 报告去掉行末空格后两项差异检查无输出，rc=0；报告入列 scope=published files=3706 hits=0 names=ok user=resolved，rc=0
```

未实施、未验证真实配置授权能否核实、服务实收及费用。未运行产品、Pi、模型、容器或实验，不读取实际账户、凭据或会话，未改正式规格、P604 或在用配置。无缺陷修复翻转。下一步由非作者复核方案交 PM 评定；实施时若无法从既有依据和非敏感信息核准实际账户或去向，不能用始终不发送代替问答验收。

## 12-30 10:30 UTC · 退修：同一次设置决定如何用到实际请求

**收窄上段“核准实际账户”的表述：只核原决定限制的对象。** 明确允许使用指定服务、不限其后台账户时，两次版式查询都应能实际查证。只许甲时，同名同址不能证明是甲；没有对应依据不发受影响的请求。未说明不等于不限。按 [V272:439–456](V272-dev-bob.md#L439) 和 [PM 审查:139–148](../reviews/add-interaction-agent-proposal.md#L139)，只修改原方案四件，提交 `d8cc16e2db8dbf30fe708f067d365d5d459e62f1`，变更目录树 `8de4b3e3d93a92202b4fcec742712c19f514cef4`。

1. **用户看到的版本。** `5440bff03` 的 `scripts/panel/src/App.tsx:1237–1268`、`main.tsx:701–720` 只传设置值及配置指纹等；`scripts/lib/cmd-config.sh:951–974` 比的是配置文件，不是用户所见授权。`design.md:52–55`、`specs/memory-and-deps/spec.md:13–14`、`tasks.md:7` 改为由 PM 设置写入方在项目本地维护单一出处，原操作带所见方案和所据版本，非交互引用事先决定。模型仍是 A，允许计划和报告的旧页面未关，用户已改为只许计划：旧提交即使配置指纹没变也不能重新放行报告。读回不符、留存失败或自动迁移也不增加许可。这是待实现的关联，不是现有审计已能证明。
2. **实际发送与首次交付。** `design.md:72–74,87`、`specs/memory-and-deps/spec.md:33`、`specs/notify-and-inbox/spec.md:21`、`tasks.md:41–42`。依据 V272:332–334 对 Pi 1.12.0 公开接口的核对，首发和读后续查共用 `streamSimple`，在非虚拟 `openai-completions` 的 `onPayload` 比有效模型和材料；在 HTTP `fetch` 转交前逐次比实际目标与现行决定，包括重试。`5440bff03:docs/team/reports/V273-verify.md:135,162` 有固定本地通道一次请求与回应的独立对照，不证明这两问、工具后续、账户身份或重试。`85b16c629:extension/team-chat-exchange.ts:128–131,202–210` 的地址摘要不能判同址换账户；只许甲又无可核的专用去向等依据时，这一路线不能证明甲，不能换服务或推测。`85b16c629:scripts/chat-exchange.mjs:167–205,490–514` 和 `467190e49:scripts/chat-launch.mjs:164,200–207` 有本地首次查看与自动交付两条路，限制先收窄到不可交出时两处都只显待核，不重查，不追称已撤回历史。

### 本轮检查

本人工作树，沿用上段环境和名单命令，以下各项退出 0。

```bash
pwd && git status --short --branch && git log --oneline -5
# .worktrees/dev，task/P605-pm-model-scope，5440bff03 起点干净
git rev-parse HEAD HEAD:openspec/changes/add-interaction-agent
# 5440bff036442cb41b4c2d2938d1d0514ac45769 / 72e57415b092772014b1bd39d130c3db71e62e70
git diff -U0 5440bff03~2 5440bff03 -- openspec/changes/add-interaction-agent | rg '^(diff |\+[^+])'
# 对照原六件变动及上述固定源码、报告
git diff --check 5440bff03
git diff --stat 5440bff03
# 方案 4 files changed, 15 insertions(+), 12 deletions(-)
openspec validate add-interaction-agent --strict --no-interactive
# Change 'add-interaction-agent' is valid
git diff --check
git diff --cached --check
git diff --cached --name-only
# 差异检查无输出，暂存仅上述四件；报告另笔追加
git diff --exit-code 5440bff03 HEAD -- skills openspec/specs
# 无差异
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
# 方案提交前 scope=published files=3706 hits=0 names=ok user=resolved
```

未实施、未勾选。未读实际配置、账户、凭据、会话或验收副本，未运行产品、Pi、实验、容器或模型，未联网或发送请求。未验证设置留存、两题实收、账户区分、原窗回告或 S25d，仍交原复审人核对方案。
