# V230 · 开发分支默认合并授权方案独立审阅

**复审 PASS。** `d86ad565` 已在方案中解决 R1、R2、W1，可交 PM 审阅提案；不是实施授权或产品验收。首轮 FAIL 及原证据保留在下方。

agent: dev-bob   status: PASS   time: 2026-12-17

## 复审 · 仅核 bf396e62 之后的三项修订

- **R1 PASS。** `cmd-review.sh:303–306,356–372` 只列项目记录，现有提示仅限定 add 路径。修订后的 `design.md:29–33`、`specs/verification/spec.md:14–15`、`tasks.md:10,16` 要先核完整暂存差异与记录内容，再固定候选；`add -A --` 和 `commit --only … --` 都限同一批获准记录。另有暂存产品或部分暂存与文件不符时不代交。即使只补报告把 A 变为 B，也要对照 A→B，由非作者在 B 上补验、说明复用依据，PM 重新核 B；只重查记录不能合。§45:24075–24080 能证 add 列表和检查只读，不能证明 commit 范围，已另列人工核对。
- **R2 PASS。** `help.zh.tsv:452,459`、`help.en.tsv:466,473` 指向两条旧命令；实际共用 `scripts/team:177–186`，迁移替代步骤在 `references/migration.md:130–131`。`proposal.md:26`、`design.md:25`、`specs/init-skill/spec.md:32`、`tasks.md:6` 已覆盖两处，保留拒绝和退出 2，按项目路线区分本地先合与平台先合，不赠予推送、开合 PR 或删除分支权限。`smoke.sh:3516–3519,4438–4443,7068` 的非零及示例文字检查允许在示例前加条件，不替代实际核对。
- **W1 PASS。** `cmd-review.sh:1799–1812` 直接写同一报告。`tasks.md:12` 的第一次复制位于 `smoke.sh:6694` 之后、`:6695–6696` 恢复及覆盖之前，第二次在 `:6697` 之后，能分别取得两份清单。只在获准临时副本留取并披露修改，或未安排该段时用获准独立样本，不重复运行，缺件不判过。

三项连读：B 经独立补验通过也只提供 B 的证据，旧入口不能据此扩大操作范围或直接报完成。`design.md:33,37–41` 同时处理 `--post-merge` 首次建议重合的诊断及修法（`:712,716,728`），点出角色候选仍含两条旧路线；后合者须保留修订，原验证者仍须复核实际合并版本，PM 接受且交付满足后才能完成。

仅静态复审，未运行产品、测试、模型或真实 Git 写操作示例。独立检出命令均退出 0：

```text
$ git rev-parse HEAD HEAD^{tree}
d86ad5657b6d7c230f33c2ec52f13b26b72d6f01
f465a802dcb222eb9a16a33ac4a148ccfe6f8fd2
$ git diff --stat bf396e62 HEAD
 6 files changed, 41 insertions(+), 7 deletions(-)
$ git diff --check bf396e62 HEAD
<无输出>
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate authorize-development-merges --type change --strict --no-interactive
Change 'authorize-development-merges' is valid
$ git status --short --branch
## HEAD (no branch)
```

差异仅为五份方案文件和 P549 报告；未重做首轮其余检查。

## 首轮 · bf396e62

**FAIL，建议修订后再实施。** 两条新增要求本身符合 D297，但按给出的改动清单做完，仍可能在验收后补交记录、换了提交就直接合并，或沿旧命令给出的步骤合远端 PR、删除分支并提前报完成。只需补齐这两条现有路径和取证说明，不需新设置、授权机制或测试组。

agent: dev-bob   status: FAIL   time: 2026-12-17
branch: `task/V230-development-merge-authorization-review`   PR/MR: -

## Deliverables

仅 `docs/team/reports/V230-dev-bob.md`（OWNERSHIP:44）。下文方案行号相对 `openspec/changes/authorize-development-merges/`，产品路径相对 `skills/teamsmith/`。独立检出基线 `f6c70374`，未把角色调整候选当作现行产品。

## OpenSpec assessment

| 维度 | 结论 | 证据与影响 |
|---|---|---|
| 完整性 | 不足 | `proposal.md:9–11,26` 要求旧项目采用与合并指引一致，实际遗漏 R1、R2。 |
| 正确性 | 授权判断通过 | 两个新增要求的 4+3 个场景可作出下表判断；既有实施许可不等于验收通过或远端许可。 |
| 一致性 | 需修订 | 两种顺序均可保留独立要求；实际操作指引仍有反例，§10 也不能在结束后读回失败清单。 |

## CRITICAL

**R1 · 验过 A，补记录后已是 B。** `SKILL.md:99–109` 先验，随后让 PM 把未提交的记录提交到任务分支并直接合并。角色候选 `30fe1204:skills/teamsmith/SKILL.md:121–123` 仍有这一步。`scripts/lib/cmd-review.sh:356–372` 的 `--pre-merge` 只查项目记录，列出路径的只有 `git add`，随后 `git commit` 未限定路径；再次检查只证明记录已提交。若作者还有已暂存产品文件，它也会进 B。即使只有报告，B 仍不是原记录所验的 A。`specs/verification/spec.md:11–13` 已要求换版独立核对，但 `design.md:21–27`、`tasks.md:10` 只点了结果清单与合并后提示，没消除这条直接操作指令。

最小修订：在原合并步骤、`references/protocol.md:520–525` 和合并前提示说明，先结清记录再固定候选；已有验收后出现补交，停止直接合并，检查实际差异并由非实施者对新提交补验，可复用未变事实。提示明确不能带入其他暂存改动，有产品改动交有权执行者。保留原检查、退出码和职责；`tasks.md:14` 的换版反例就用 A→B，不另加场景。

**R2 · 旧命令仍给出另一套可直接照做的路线。** `references/migration.md:123–132` 的 “What to run instead” 对 `team merge` 写着合入保护分支、提交、推送再设 done，对 `team pr` 直接推分支开 PR。`scripts/strings/help.zh.tsv:450–459` 仍引导读者运行这两个名字来看步骤；实际 `scripts/team:175–186` 虽拒绝执行，却指示有 PR 就 `gh pr merge --squash --delete-branch`，确认代码进入保护分支后即设 done。即便用户只允许本地开发合并，按此路线会越过远端和删分支许可，且没有原验证者复核。角色候选的 `references/migration.md:166` 仍有同一指示。`design.md:22–23` 只把迁移页当设置教程，`proposal.md:26` 的脚本范围不含这个使用入口。

最小修订：迁移表与这两条共用的拒绝提示就地转引 daily 的授权判断和 workflows §F，消除无条件远端、删分支和提前完成的指令。只改说明，不恢复命令、不改拒绝行为；把这条路线纳入现有旧项目走读。若不能改 `scripts/team` 的文字，先交 PM 裁定范围，不能称入口已一致。

## WARNING

**W1 · §10 能判断失败，不能在结束后读到当次失败清单。** `tasks.md:10` 要读实际记录。`tests/smoke.sh:6691–6697` 将 FAIL 写到 `reviews/T1.1.md`，只查判定，随后 PASS 覆盖同一文件。`review-fail.log` 是命令输出，清单写进另一文件（`cmd-review.sh:1799–1814`）；`--keep` 也不会恢复旧版。应写清在那次覆盖前留取原件，或用获准的独立小样本分别保留两份结果替代重复执行。未取到就标未验，不把段通过当作读过清单。

## SUGGESTION

无新增检查建议。现有检查的用途和限制如下：

- `bash -n skills/teamsmith/scripts/lib/cmd-review.sh` 只能查语法。`smoke.sh` §6d:4437–4444 检查旧命令拒绝及 403 备用步骤原串，不判断权限；§19:12654–12734 核阶段分工等，不证明 PM 实际遵守。原串前可就地限定条件，保留已有断言。
- §48:24698–24704、24771 会读取晚到产品提示，§50:24944,24967,24985 也依赖原短语；可保留原片段，在操作之前明确先验新版、再核授权，最后由原验证者复核。`cmd-review.sh:712,716` 的诊断先于 `:728` 的修法，走读时要连起来看。§§34、34d 的未运行与运行失效依据见 `:19884–19902,21577–21594`，不是授权判断；§10 本身还带排队对照 `:6699–6716`。不为改提示另跑整组排队检查，不另起模型。

## Final assessment

| 事实或只替换一项的反例 | 应采取的动作 |
|---|---|
| D296/D297 已明确本地 dev 只作开发；实施已批、范围相符、版本独立验过，PM 核原件与差异，无冲突、暂停和重大风险 | 在途任务也直接合，不再询问。相同用途改名 main 或 integration 不改变结论。推送若适用本仓 D296，依据是另授的同步，不是此次默认授权。 |
| 只知 dev 名字、保护标记或 VCS 类型；兼发；实际目标不符 | 不默认合。核清用途或另查授权，不改配置、不换目标猜测。`templates/config.sh.tmpl:73–78`、`scripts/lib/common.sh:3198–3209` 与 `cmd-project.sh:580` 说明配置和启动值、生成示例不能证明用途。 |
| 仅批方案、超范围、暂停、逐次审批、重大风险未决 | 停受限动作；不拿 PASS 代替许可，暂停范围内不推进。 |
| 自验、未运行、超时、失败、证据不全或换版；产品冲突 | 不合。区别缺证与产品问题；交独立者补验，产品修正由获权执行者处理。D297 对 P545/P546 的不同结论与 `docs/team/reviews/V229.md:149–153` 的未完成观察一致，不据此判产品有错。 |
| 明确要求先合 PR；平台拒绝；只准本地却需推送 | 不能先本地合绕过强制流程，403 不授权备用操作；允许先本地合时停在未获准的推送前，交付未满足不能报完成。 |
| 已获准并合入 | 原验证者在实际合并版本执行适用检查和评估，PM 接受后仍须满足交付要求才能完成；`--post-merge` 不是复验，定稿另需确认。 |

两种顺序：现行 `openspec/specs/init-skill/spec.md:618–626,658–666,679–687` 要求共享授权说明及转引；`split-guidance-by-role/specs/init-skill/spec.md:171–179,201–229,244–258` 改由 daily 负责。`design.md:31–34` 的独立 ADDED 标题不覆盖该 MODIFIED 条款。先落授权就暂保共享转引，角色后合须保留特例；先落角色就在 daily 原授权旁补解释。后合者必须对照实际文字，不能拿 `30fe1204` 的旧 `cmd-review.sh:1466–1467` 覆盖 `:1801–1802` 所在新版。两者均受 `openspec/specs/verification/spec.md:2162–2222,2268–2283` 的独立执行、合并后复核与前置依赖要求约束。

`design.md:17,39–43` 与 `templates/pm-prompt.md.tmpl:154–158`、`references/migration.md:48–68,221–225` 保留升级逐命令预览和许可，包括改配置、首次新启动和共享来源影响；既有副本、项目规则、任务分支、会话不自动变更。首次设置可在 `../teamsmith-init/SKILL.md:52–55` 现有项目规则处记用途，不需新增问题。`board-and-status/spec.md:27–45` 的完成要求不授予推送权限，本次不改它。

- CRITICAL 2 · WARNING 1 · SUGGESTION 0。建议原规划者只补上述说明，由独立者复看改动后再决定是否实施。
- 未验：本次为提案静态审阅，未执行产品、测试、安装、`team review`、真实合并、推送或实际会话。上述反例是依据指令和源码作出的推演，不是运行结果。

## Verification evidence

以下在 PM 指定只读检出，命令均退出 0：

```text
$ git status --short --branch
## HEAD (no branch)
$ git rev-parse HEAD HEAD^{tree} f6c70374
bf396e62564252de977b9135ac101ac842847561
bc58e0b4f074512dbcfc01391fa5d8b6a57b5006
f6c70374c4707ce9ce3cdec46206d5f10bb3cdb9
$ git diff --stat f6c70374 HEAD
 7 files changed, 218 insertions(+)
$ git diff --check f6c70374 HEAD
<无输出>
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate authorize-development-merges --type change --strict --no-interactive
Change 'authorize-development-merges' is valid
$ git status --short --branch
## HEAD (no branch)
```

`git diff --name-status f6c70374 HEAD` 仅新增本变更六份工件及 P549 本人报告；未改任何现行产品或正式规格。结构校验通过不改变上述内容判定。

- Ledger ban: NOT RUN — V230 明令只读走查、diff 检查和指定 OpenSpec 命令，不执行测试脚本。
- Flip evidence: 不适用，未修产品。无其他偏离。

## 02:54 UTC · d86ad565 整体读取补证

独立检出按 D226 执行一次，退出码 0。包含本变更，24 项全部通过。警告仅两类：要求正文超过 500 字符、Purpose 仍为占位文字。

```text
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all --no-interactive
✓ change/authorize-development-merges
Totals: 24 passed, 0 failed (24 items)
```
