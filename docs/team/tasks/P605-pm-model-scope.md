---
id: P605
title: 项目问答沿用配置 PM 模型时确认的范围
agent: dev
deps: P603
category: analysis
phase: propose
change: add-interaction-agent
specs: init-skill,memory-and-deps,notify-and-inbox
deltas: init-skill,memory-and-deps,notify-and-inbox
branch: task/P605-pm-model-scope
---

12-30 10:26 UTC · **仅补两处设计依据，不增加确认。** 本人原会话、原分支，从 `5440bff036442cb41b4c2d2938d1d0514ac45769` 续。先核目录、分支、干净状态，读主检出本段、OWNERSHIP、[D341](../DECISIONS.md)、[V272:439–470](../reports/V272-dev-bob.md#L439)、[PM 审查末段](../reviews/add-interaction-agent-proposal.md) 和本人树 P605 实际六件差异。可用 `git show 11dcaef7d:docs/team/reports/V272-dev-bob.md`。只补原设计和对应既有例，限原六件确需变动的位置及本人报告追加段；不修改旧报告。

1. 给出在原设置中用户看到的范围如何与这次确认对应、何处复核、谁负责维护。区分同名模型收窄、旧页面提交、非交互与自动迁移；旧页面不能覆盖已收窄的决定。只用一个有效出处，界面与命令沿用同一次决定，不增加问题、额外设置步骤或通用审批系统；没改变模型不等于范围没有变化。
2. 追一条可实际成立的正向路径，说明原授权怎样随实际 PM 请求使用，利用哪些现有非敏感信息判明服务和适用的账户范围，首发、后续和重试何时核对。由已确认范围决定需要区分什么，不能把审批同一资料变成每题授权、也不以推测换账户而要求所有服务新造身份体系。分清用户授权的服务本身与其后台，对确实限制到具体账户的情形，同名同地址不足以代证。用原有两问、同名换账户和限制收窄反例，自动送达与原窗首次查看都要受当前限制约束，不能只写一律不发。只读可核源码与既有报告，若现有依据确不支持，指出明确缺口与最小影响，不虚构证明、不擅自缩减功能或改换服务。

仅方案，沿用文末检查、提交纪律与全部禁令。基线改为 `git diff --check 5440bff03`、`git diff --stat 5440bff03`，不再要求头部旧方案相同。保留原六件以外不变；方案与报告分笔提交。不可读取真实配置、账户、凭据或会话，不实测，不发请求，不碰验收副本。另由原人复审。

按 [D341](../DECISIONS.md) 续修 [原方案](../../../openspec/changes/add-interaction-agent/) 中涉及的最少文字，不新建变更，不实施。先读 AGENTS、本人线程、OWNERSHIP、D291、D336、D339、D341、原[方案审查](../reviews/add-interaction-agent-proposal.md)、[V272:324–339](../reports/V272-dev-bob.md#L324) 及相应正式规格。任务分支从含本任务书的 dev 建立，不以发布任务为起点，不改 P604。仅在本人工作树用 Git 读固定版本，不进其他目录。
```bash
export TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"
pwd && git branch --show-current && git status --short
git rev-parse HEAD HEAD:openspec/changes/add-interaction-agent
# 原方案树 b1bf7f83e578feaf92207aa1bf66329ae76acd1a
git diff --exit-code b770972db HEAD -- openspec/changes/add-interaction-agent
git show 467190e49:skills/teamsmith/scripts/lib/cmd-chat.sh | head -90
git show 85b16c629:skills/teamsmith/extension/team-chat-exchange.ts | rg -n 'model|permission|allow|permitted'
openspec list --json
openspec context --json
openspec status --change add-interaction-agent --json
```

依现有设置路径核清 PM 模型首次配置、改选与已有设置如何适用 D341，检查常用入口、非交互配置和保存值与实际服务不一致的情形。沿用原授权动作，不把确认放到首次提问或每次查询；区分用户确认与执行前核实，不把独立交互端的私聊许可当作 PM 许可。用原场景对照同范围、范围改变、无法证明旧范围三种情况；保留直达、待命、取消、答复前核查和费用边界。不要增加通用授权系统、单独审批、凭据读取、平台适配或额外首单步骤。不代用户批准旧资料外发。需要新增产品选择或改变已有约定时，报告具体冲突和最小取舍。

范围只限原变更 proposal.md、design.md、tasks.md 和 specs/{init-skill,memory-and-deps,notify-and-inbox}/spec.md 确需修改之处，另交本人报告。沿用原验收例，不勾已完成，不动正式规格、产品、测试、其它项目或配置。不运行产品、Pi、实验、容器或模型，不联网，不读实际账户、密钥或会话。
```bash
openspec validate add-interaction-agent --strict --no-interactive
git diff --check
git diff --cached --check
git diff --cached --name-only
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
每次先核目录、分支、暂存差异和名单，报告提交后复查名单。提交方案、再单独提交 docs/team/reports/P605-dev.md，含 P605 与 Agent: dev。报告注明变更行号、实际命令、退出码、未验边界。仅本地交付，不合入、不推送。由非作者复审后交 PM 评定。
