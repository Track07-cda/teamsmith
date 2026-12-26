# P592 · 交付方案时留下能读回的正文

agent: dev · phase: propose · 2026-12-26 · 本地分支 `task/P592-preserve-plans-proposal` · PR/MR: —

**建议只补一条现有交接要求。** PM 交付或实质修订方案时就保存有权共享的正文，让接手人从路线图找到图、取舍和后续决定。短方案直接写，已有正文就引用，只有阅读或分别维护确有需要才拆页。不要求为第一项小任务建规划，也不把记录方案当成开工许可。提案单项严格校验通过，未实施，待非作者审阅。

## 交付与取舍

基线 `c2c8f2d54a0f6d576ab2d77ae10439c7011928d3`，规划提交截至 `178c5a2a243945ff7be3a7240d54f7522d3f4f92`。以下相对 `openspec/changes/preserve-project-plans/`：

| 提交 | 文件和核查位置 |
|---|---|
| `916e8da95` | `.openspec.yaml`、`proposal.md`：补的是交付方案到保存正文之间的缺口，不新增规划系统。见 [P591 审查](../reviews/P591.md) |
| `69f3d420a` | `specs/memory-and-deps/spec.md:3–91`：与正式第 87–118 行逐段比对，原标题、正文和四个场景保留；第 40 行起新增六个阅读场景。`init-skill:10–26,620–642,856–864` 已有首次清单、各角色职责与旧项目边界，不改分工，不另交一份同义变更 |
| `681947ee1` | `design.md:15–49`：最多六处文字，只在工作流 J 讲完整做法。两条首次路径可独立使用，故各保留一句；路线图模板第 17–21 行的重复任务表可换成看板链接，`BOARD.md.tmpl:6–12` 已有负责人、依赖和返回入口 |
| `178c5a2a2` | `tasks.md:5–18`：一次文字实施及另派复核。六项均未执行。`design.md:59–65` 用首单、延期和旧项目三种读法核查，另有缺正文、只读和敏感材料的相反例子 |

[独立复审](V265-dev-bob.md#L65-L76)表明，仅凭候选专项、排队、未署名建议和恢复讨论，分别不能推出全程通过、实收、用户确认和新增访问权。故要求读到实际依据而不数链接；本次没有重查私人讨论或运行产品。

**未决的是实施时点。** [看板](../BOARD.md#L985-L1004) 与 [已合入指引的复核](V259-verify.md) 分开看：隔离验收及清理文字已合入，普通流程和记忆两项仍在审。`optional-openspec/design.md:140–146` 要求先定前后、前案定稿后复审后案共用条款。按本案设计第 53–57 行，保留已合入文字，普通流程在先，记忆其次，本案最后。两案改依赖条款，均未改本次磁盘条款。先独立审本方案；共用文件未交接不编排并行写入。顺序变化由 PM 重新核定。

## 实际命令与结果

本工作树无生成的 `.pi/skills/openspec-propose` 页面；按仓内 `spec-driven` 和已安装 CLI 的逐件指引生成，未另找技能、安装或联网。默认 PATH 未找到 `openspec`，以下仅对命令进程设置环境。初查裸 `openspec status` 提示 `Missing required option --change (or --all for every active change)`，改用 `--all`。概览输出筛选器 `python` 不存在，换 `python3` 重读两项。

```text
$ export OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"
$ openspec status --all
isolate-agent-acceptance / optional-openspec / recommend-magic-context: 各 4/4 artifacts complete
$ openspec list --json
optional-openspec 0/10; isolate-agent-acceptance 6/6; recommend-magic-context 0/5
$ openspec context --json
root.source=nearest root.role=openspec_root members=[] status=[]
$ openspec new change preserve-project-plans
Created change 'preserve-project-plans' at openspec/changes/preserve-project-plans/
$ openspec status --change preserve-project-plans --json
proposal ready; specs/design require proposal; tasks requires specs and design
$ openspec instructions proposal --change preserve-project-plans --json
$ openspec list --specs
init-skill              requirements 25
memory-and-deps         requirements 19
$ openspec show memory-and-deps --type spec --json --no-scenarios
$ openspec show memory-and-deps --type spec
$ openspec show init-skill --type spec --json --no-scenarios
$ openspec show init-skill --type spec
完整输出按行、要求、场景计：757 19 72 / 980 25 100
$ openspec instructions specs --change preserve-project-plans --json
$ openspec instructions design --change preserve-project-plans --json
$ openspec instructions tasks --change preserve-project-plans --json
$ openspec status --change preserve-project-plans
Progress: 4/4 artifacts complete
[x] proposal
[x] specs
[x] design
[x] tasks
All planning artifacts complete!
status-rc=0
$ openspec validate preserve-project-plans --strict
Change 'preserve-project-plans' is valid
validate-rc=0
$ git diff --check
diff-rc=0
$ git diff --cached --check
cached-rc=0
$ git diff --check c2c8f2d54 HEAD
committed-rc=0
$ git diff --name-status c2c8f2d54 HEAD
A	openspec/changes/preserve-project-plans/.openspec.yaml
A	openspec/changes/preserve-project-plans/design.md
A	openspec/changes/preserve-project-plans/proposal.md
A	openspec/changes/preserve-project-plans/specs/memory-and-deps/spec.md
A	openspec/changes/preserve-project-plans/tasks.md
```

以上范围截至规划提交；其后只加本报告。按任务书不跑全套检查或模型测试，不作实施验收或缺陷修复前后对照。未生成临时材料。报告提交前实测如下，省略本机路径；提交后同一命令复扫，结果连同提交号交 PM。

```text
$ git diff --cached --name-status
A	docs/team/reports/P592-dev.md
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=… scope=published files=3646 hits=0 names=ok user=resolved
ledger-before-rc=0
```

## 18:25 续修 · 交付过的稿件和许可范围

**R1 已修订，交 V266 原审阅者复核，未进入实施。** 首轮 `70f69c58e` 提交后同一账本扫描 `files=3646 hits=0`、退出 0；`git show 15e6558d7:docs/team/reports/V266-dev-bob.md` 第 7–13 行指出，能打开当前链接，不等于能从多次编辑中辨认此前实际交付的稿件。

修订 `e5195b3159243026f2bcf0599c942770bcdd1421`，下列行号均指该提交：

- `design.md:17,64`、`specs/memory-and-deps/spec.md:11–14,51–63`、`tasks.md:8`：同一路径、版本未定、未形成新决定也要从已有路线图、决定或评审找到两次交付各自的正文和图，例如固定提交的段落与对应图。仅有当前链接与未注明交付的编辑历史不能通过。若只批准第一稿“核对失败即停”，不含第二稿“先显示差异再停”。原件缺失或受限须说明，不靠时间猜，不给每次编辑建档。
- `design.md:27,63`、同一规格第 41–49 行、`tasks.md:18`：首单和接手都区分已明确选用受支持的普通流程与 OpenSpec 项目缺依赖；后者不转流程、不免原要求。复用原场景，不新增检查。依据为在途 `optional-openspec/specs/memory-and-deps/spec.md:87–91` 与现行 `memory-and-deps/spec.md:11–30`，未把前者当现行。

沿用上文关闭遥测的环境；下列检查均在本人原任务工作树，报告之前仅修改四份提案工件，之后仅补本报告。无临时文件。独立结论及共用文件交接仍待确认。

```text
$ openspec status --change preserve-project-plans
Progress: 4/4 artifacts complete
All planning artifacts complete!
status-rc=0
$ openspec validate preserve-project-plans --strict
Change 'preserve-project-plans' is valid
validate-rc=0
$ git diff --check
diff-rc=0
$ git diff --cached --check
cached-rc=0
$ git diff --check 70f69c58e HEAD
committed-rc=0
$ git diff --name-status 70f69c58e HEAD
M	openspec/changes/preserve-project-plans/design.md
M	openspec/changes/preserve-project-plans/proposal.md
M	openspec/changes/preserve-project-plans/specs/memory-and-deps/spec.md
M	openspec/changes/preserve-project-plans/tasks.md
$ git diff 70f69c58e HEAD -G '^#### Scenario:' --stat
无输出，原场景标题不变。
$ git diff --cached --name-status
M	docs/team/reports/P592-dev.md
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=… scope=published files=3646 hits=0 names=ok user=resolved
ledger-before-rc=0
```
