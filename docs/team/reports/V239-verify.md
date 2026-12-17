# V239 · 合并后补交记录提示方案独立审阅

**P560 修订稿 `8b096e55` 独立审阅通过。** 两处矛盾均已修正。建议取消全部补交快捷命令，保留原比较结果与退出值。此结论仅针对方案，不是实施授权或产品验收。

agent: verify · status: PASS（方案复查） · time: 2026-12-17 UTC

branch: `task/V239-safe-late-records-review` · PR/MR: -

## Deliverables

仅 `docs/team/reports/V239-verify.md`。下文变更稿行号相对 `openspec/changes/safe-late-record-guidance/`，脚本及参考页相对 `skills/teamsmith/`。核过 D295、D297、D303、P559 调查及接受记录、V231 报告与接受记录。D303 只准起草；本判断不授实施、合并、推送或代交权限。

## 13:01 UTC 补验 · D226 项目规格检查

**通过。本提案通过且无警告；全项目 21/21 通过，20 份现行规格中 17 份共 225 条既有警告。** 按 D226 运行非严格检查一次，不代表全项目严格检查通过。未重跑单项校验、审阅或产品测试。

同一独立检出 `8b096e55`，运行前后 `git --no-optional-locks status --porcelain=v1 --branch --ignored` 均仅 `## HEAD (no branch)`。后台 `V239-all` 退出 0，耗时 12.8 秒。原输出保留在本地 `state/bg/V239-all.log`，Git 内容散列 `77de1736bd1d09ca009b6a9e415b132c7e6e16c5`。取回提示只显示末段，逐行统计以磁盘原件为准；第 194–195、246–247 行摘录：

```text
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all --no-interactive
✓ change/safe-late-record-guidance
✓ spec/seat-visibility
…
✓ spec/writing-discipline
Totals: 21 passed, 0 failed (21 items)
```

224 条为需求正文超过 500 字符，另 1 条为 `seat-visibility` 的 Purpose 仍是占位文字（第 196 行）。全部位于现行规格下；`git diff --exit-code 48f481ab 8b096e55 -- openspec/specs/` 无输出、退出 0，两版目录对象均为 `c89a9240ca4dcca1076971ef5ed3ed6a965826db`，不是本提案引入。

## 12:58 UTC 续办 · C1、C2 复查

仅复查 `658ebbe6..8b096e55` 及受影响场景。独立检出、任务分支指向及共同基线均匹配，前后没有工作区变更。`d7067106` 只改变更稿 `specs/verification/spec.md` 七行，`8b096e55` 只更新提案人报告。设计、任务、现行规格、产品及测试均无差异，沿用首轮其余判断。

- **C1 已解决。** 247 现在只纳入 145–151 点名的第 48、50 段旧命令检查，与 9、185、191 一致。首轮反例中撤换 `smoke.sh:24862` 已有明确依据；撤掉 25250 的无关暂存检查则仍违反 148–151。240–246 未改，遗漏保留的 CLI 或渲染检查、虚报旧检查通过仍不合格，不能用新总数补齐。
- **C2 已解决。** 402 限于原比较判为 `late` 的记录，426、435–436 排除任务退回分叉版以及目标历史已有该版。按 `cmd-review.sh:540–549`，首轮 A→B→A 仍归 `behind`，目标曾用过任务版仍可归 `converged`，均不要求多列。双方同改、同名另增、目标删除而任务改动仍按原分类列项，无警告也不准建议覆盖。438 的回落例限定共同祖先、目标从未动过的单项新增，对应 564–566、650–654；442–444 的单删和混删仍保留删除标记，不给残缺命令。
- **边界未缩小。** 402 将“不提供补交写命令”独立适用于所有合并后输出，包括未列作 `late` 的情形。428–431、446–452 原文保留：只有晚到记录为 0，晚到代码、其他非记录或不确定差异为 1，无法定位任务分支为 2；本地改动不动，0 不是补交或验收证据，原人复核与 PM 接受仍必需。

```text
$ git rev-parse HEAD HEAD^{tree} task/P560-safe-late-records-proposal
8b096e5598e72f8b628ce1a275c901f3be4cfe11
591a334a385cff0ca3ddb9645c1970b83db8d129
8b096e5598e72f8b628ce1a275c901f3be4cfe11
$ git merge-base 658ebbe6 HEAD
658ebbe63fc81b369364dcbbf06e0b4e5a98185f
$ git diff --numstat 658ebbe6 HEAD
10  1  docs/team/reports/P560-dev.md
7   7  openspec/changes/safe-late-record-guidance/specs/verification/spec.md
$ git diff --check 658ebbe6 HEAD
无输出，退出 0
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate safe-late-record-guidance --type change --strict --no-interactive
Change 'safe-late-record-guidance' is valid
$ git --no-optional-locks status --porcelain=v1 --branch --ignored
## HEAD (no branch)
```

复查后 CRITICAL 0。W1、S1 仍用于后续执行授权与取证。Ledger ban: NOT RUN；本轮仅静态复查，未运行产品、示例、测试、容器、共享锁或实际补交。以下为首轮 `658ebbe6` 的原始判断。

## 首轮 OpenSpec assessment

固定检出与本人工作树根下均无生成的 verify 提示和技能，按 `references/openspec.md` 第 6 节作等效审阅。检查对象是方案，不是尚未派发的实施。

| 维度 | 结论 | 依据 |
|---|---|---|
| 完整性 | 五份变更文件齐全，原场景 29/29 保留 | 现行 `openspec/specs/verification/spec.md:1346–1733,2527–2550` 与变更稿 `specs/verification/spec.md:3–399,400–452` 逐行对照。前条 26→26，后条 3→7。五项任务均未勾选，符合提案阶段。 |
| 正确性 | 方向可行；两处必须改 | 前条除原 1352、1520 两行增列例外及新 145–151、191 外，非空行按原顺序一致，遗漏了原 1581 的封闭清单。后条只在原 2529 末追加禁写命令一句和四个新场景，未删既有要求；新场景的输入边界见 C2。 |
| 一致性 | 不扩大授权 | 变更稿 402–422 保留验 A 后补成 B 要重核、未完成不放行、产品冲突交还、原验证者检查实际合入版、PM 接受、交付及另行确认。与现行 2305–2319、D297 一致。`tasks.md:7–14` 区分作者静态检查、非作者实测和本人复核合入版；不能用检查记录代替验收。 |

## CRITICAL

1. **C1 · 同一批替换会同时被准许和拒绝。** 变更稿 9、145–151、185、191 允许替换第 48、50 段中旧示例本身的检查；240–247 的 `only … are allowed` 仍以 `single perf help claim replacement` 结束。即使只撤掉 `smoke.sh:24862` 对整行 checkout 的要求，仍不在后一份名单中。请在 247 同步指向 145–151 限定的例外，保留该反例对其余 CLI、渲染和虚报执行结果的禁止，不要删除反例或放宽到整段。
2. **C2 · 单侧改过不一定属于待补记录。** 变更稿 426–428 不限定实际分类。反例：分叉时记录为 A，合入时两边都为 B，之后仅任务改回 A，目标仍为 B。`scripts/lib/cmd-review.sh:540–544` 先把任务版等于分叉版的路径归为 `behind`，690–698 不列该记录；即使不是 A，目标历史用过任务版时 547–549 也会归为 `converged`。同理 435–438 中双方新内容不同也不足以证明该路径会进清单。把新场景限于原比较确认为 `late` 的路径，样本明确用未在目标历史出现、不同于分叉版的任务新内容；没有合入依据的一例仍要求共同祖先、目标未动该路径。保留对**所有**输出不提供写命令的要求，不让实施者靠改变分类来满足场景。

## 取舍与原行为核对

**保留普通新增快捷命令**的好处是报告较多时仍可复制一行，依赖该行的工具不必迁移。只隐藏删除、重叠和无合入依据的批次仍不够：目标提交中没有该文件，但目标目录已有同名草稿或暂存了同名新文件，检查给出的历史与干净目录完全一样。旧 `checkout` 取的是任务整份内容，连暂存版一起换掉；按路径提交只能排除无关路径。保留命令还需查本地、确认使用目录和版本，执行前仍须再核。只加提醒正是 V231 已验过的旧做法。**统一去掉**只需删 585–612、741–747 的拼装和调用，保留 744 的逐项输出、只读差异与重查；用户改为逐项核准后自行补交。没有比这更简单且仍能让检查保证可覆盖的选择。无需另造操作入口。

以下为源码推演，**未执行示例**。`docs/team/reports/V231-dev-bob.md:118–124` 和 `docs/team/reviews/V231.md` 记录 T3–T6 实际为 0/0/0/1，检查前后两端状态相同；T2 是合并前检查。`74afbd4d` 到本稿脚本差异仅在 1363 附近，故旧输出可支持问题存在，不能证明执行后真的丢失、已补交或新版已通过。

| 输入 | 现行 `cmd-review.sh` 的依据与影响 |
|---|---|
| 单侧新增或追加、另有解过冲突的路径 | 445–481 选合入提交，多个候选按约定收窄或取最新并说明；552–561、688–712 将 `resolved` 分列，不把它当晚到代码。只有待补记录仍为 0，旧版仍打印命令。 |
| 找不到合入提交 | 650–654 明说改与目标最新提交比。有共同祖先且目标未改该路径，564–566 可认定任务单增，仍为 0；不能据此称已合并。无共同祖先是另一回事：508–509 返回失败，676 未接收子进程状态，不能承诺报 1 或 2。此次不改它。 |
| 两方分别追加或同名另增；目标后来删除 | 485–495、681–685 的警告只覆盖两版都存在且互未用过的情形。警告不阻止 729–747；整份替换可丢目标独有条目，目标已删时即使无警告也可能重新建回。 |
| 任务只删或混删 | 538–554、668–669 保留删除标记。600–610 在纯删时首段只有 `git -C <根>`，后续不能按例执行；混入新增后前段可执行，后接强制删除，目标后改的记录也有风险。547 不把缺失版判为已取，不能承诺重查消失。 |
| 其他结果 | 662–675、713–736：晚到代码、其他非记录或 `unclear` 为 1，记录仍列出；`collide` 本身不决定退出值。616–634：分支不可定位为 2，已是祖先为 0。966–975 直接返回检查结果，不执行示例或普通复验。 |

## WARNING

- **W1 · 后续验收不能把选中两段说成只运行两段。** `tasks.md:13` 的参数在 `tests/smoke.sh:194,222–227` 有效，但 `tests/section-select.sh:388–428,800–810` 会附带前导和依赖。按 `tests/section-paths.tsv`，除 48、50 外至少有 0、0b、0c、0d 及 48→46→45→43→42→2、12b-h0d。后续任务书须按实际展开范围限定授权；明确私有临时目录和两项私有锁地址，不能裸跑或只禁排队，`smoke.sh:569,649–653,882–931` 不排队时仍登记运行。现有样本 24820、25068 设 `--gates true`，单凭状态不变不能证明没有执行验收；建议在原私有样本用可观察的调用标记并核入口，或将未启动的判断明确列为源码核对，不另开一段。

## SUGGESTION

- **S1 · 复用旧输入，按路径区分新证据。** 旧源码只需撤 24862–24863、25236–25239、25245、25286–25287、25290 对命令及执行的 9 个断言，不把这些记作通过。24864 重查须落在后续提示而非标题。保留 25234、25246–25256 第二份报告的实际提交范围、正文、无关暂存、原基准、冲突和不再提示，25294–25300 第三份只暂存时点名、状态和目标不动。设计第 3 节把混删插在两者之间可行：目标准备提交不能调用 25074–25076 的全量暂存助手，提交标题也不能被误认作新的合入依据；第三份要逐路径核。旧 T4/T5 原输出若与所选输入一致可用作旧侧对照，否则仅取缺失的同输入旧提示；混删、同名未跟踪、暂存后又改正文没有 V231 旧实测。不能拿旧 T4 单项冒充混合样本，不能运行会执行打印行的旧第 50 段。设计所述状态比较是测试自行准备的提交与暂存，不是用户照抄成功。

## Verification evidence

固定独立检出，检查前后均分离且干净；原任务分支与 HEAD 相同。只读命令及输出摘录：

```text
$ git rev-parse HEAD HEAD^{tree} 48f481ab task/P560-safe-late-records-proposal
658ebbe63fc81b369364dcbbf06e0b4e5a98185f
1d1341330dbc99b46eaeed6c0216b617eb928080
48f481ab2d55451cf4530d2185c5d8f6a73cca7a
658ebbe63fc81b369364dcbbf06e0b4e5a98185f
$ git merge-base 48f481ab HEAD
48f481ab2d55451cf4530d2185c5d8f6a73cca7a
$ git diff --stat 48f481ab..HEAD
6 files changed, 574 insertions(+)
$ git diff --check 48f481ab HEAD
无输出，退出 0
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate safe-late-record-guidance --type change --strict --no-interactive
Change 'safe-late-record-guidance' is valid
$ git --no-optional-locks status --porcelain=v1 --branch --ignored
## HEAD (no branch)
```

`git diff --name-status 48f481ab HEAD` 仅新增 `.openspec.yaml`、proposal、design、tasks、verification 修订及 `docs/team/reports/P560-dev.md`。基线到审阅起点 `dd5889da` 的现行规格与拟改四个产品/测试文件中仅 `references/protocol.md` 有差异：`d1c4f6b2` 的 486 页刷新和 981–982 排队说明，不与 558–571 重叠。实施从新基线局部改，不整页替换；同步 `references/troubleshooting.md:1313–1344`，尤其 1328 的“未匹配即从未合入”及 1342 仍可用示例的尾句。

## 首轮 Final assessment（已由上方复查结论更新）

CRITICAL 2 · WARNING 1 · SUGGESTION 1。单项结构校验通过，语义审阅不通过。建议 PM 交提案人仅修 C1、C2，再核改动与相关场景；不改现行规格或产品。W1 留作执行授权条件，S1 用于证据核对。

Ledger ban: NOT RUN（任务书禁止测试脚本，无 hits 或退出码）。Flip evidence: 未执行，本轮为方案审阅；未运行产品、示例、测试、容器、共享锁、全仓校验或实际补交，未验证实施及合入版本。无越出任务书的验收操作。
