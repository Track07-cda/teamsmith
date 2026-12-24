# P590 · 首次工作流程选择改用项目共用 JSON

agent: dev · phase: propose · status: 待独立审阅 · time: 2026-12-24

branch: `task/P590-workflow-json-proposal` · base: `7d720e6d8` · PR/MR: -

**新项目只选一次流程，换命令文件不换流程。** 按 D311、D323 修订原 `optional-openspec`，建议主工作树 `.pi/team/config.json` 只存 `{"workflow":"openspec"}` 或 `{"workflow":"brief"}`。其他 123 项不迁移。A、B 两份文件可以有相同流程却运行不同检查；批准 B 后，候选和合并版都要由同一非作者在各自独立检出证明 B 实际运行一次，A 通过不能替代。仅完成方案，单项严格校验通过，未实施或实测。

## V264 首轮后修订 · 交原人复核

原判 `5fcb141e4919:docs/team/reports/V264-dev2.md` 的两项阻碍和一项恢复问题均已修订方案，**尚未复审通过**。与首版 `a9a47c290` 相比，除本报告外仅改 proposal、design、tasks 和 init-skill 变更。没有新增能力或修改通知正式规格。后续恢复实施前，PM 须另授收发两份扩展的窄写权。

- **99a8824a，design §2.1**：旧注释或多行示例含完整保留行，旁边又有合法示例 JSON，程序会像新项目一样读出该值，不能证明旧项目已批准。没有 JSON 才会报缺件。旧项目首次采用新版前，由 PM 用旧版本记录与原件先核实，未确认不切换工具或运行新版。顶部增加普通注释的新项目仍可用。未增加另一份记录或 Bash 语法推断。
- **9a770cf2，design §2.4**：两版扩展 `git diff --name-status be136e174 HEAD -- skills/teamsmith/extension/team-{notify,inbox-watch}.ts` 无输出。同仓外置副件会被收件端按目录判外来，嵌套外库却可能被放行（`team-inbox-watch.ts:117–168,193–255`）；发送端直接取继承文件，读不到还可能用默认（`team-notify.ts:261–289,482–514`）。后续最小写权为这两份扩展的配置来源判断、登记与发送前核对，复用现有 CLI 传递和收发样例；若另提共享文件需先列具体路径获权。两端均不读流程 JSON。按 Git 公共目录、原位置与链接落点判断，不扩大到状态目录与发送者认定；保留 `tests/team-inbox-watch-harness.mjs:703–731` 单独启动时拒绝外项目污染并记录的旧行为，不能把回到本地的登记当作指定来源成功。
- **验收差别**：只改会话可见未登记，只改资料目录可能登记成功却读错文件。结束通知入队目标见 `team-notify.ts:701,740–756`；`team-inbox-watch.ts:1044–1084` 区分发件方日志指针与持久正文。因此另用有持久正文的消息，对照登记、队列、目标会话原始输入、实际读取路径与正文末尾，不以 `sent` 或模型自述替代。外置工作树只供配置，发送者仍从获准工作目录认定（正式 `notify-and-inbox:958–980,1038–1049`）。若要改变该规则，超出本案，须先由 PM 另判。
- **3eb71782，design 恢复表**：`be136e174` 的 `cmd-bootstrap.sh:310–317` 跳过已有配置的 init；`cmd-project.sh:649–693` 先写说明再安装最后写标签，`common.sh:6774–6794` 已存在即跳过。故缺失新文档可核准后普通 init，已有残件先保留并另授修复；安装、标签和巡检逐步核实，不用重建覆盖。正式 `init-skill:774–780,794–812` 还要求直接 Bash 首次可不用 JS、重入不补标签；补标签另需明确请求，现有入口见 `scripts/task-labels.mjs:171–176`。

```text
$ openspec list --json / openspec context --json / openspec instructions <proposal|specs|design|tasks> --change optional-openspec --json
本工作树，规划基线 0/10，四项 instructions 均 rc=0
$ openspec status --change optional-openspec
Progress: 4/4 artifacts complete
$ openspec validate optional-openspec --strict
初次 rc=1：init-skill 首次选择条款 >500 characters；a6fe53bf 精简总句，保留各场景后重查：
Change 'optional-openspec' is valid
$ git diff --check && git diff --cached --check && git diff --check a9a47c290
无输出，rc=0
$ git diff --stat a9a47c290
4 files changed, 61 insertions(+), 11 deletions(-)（报告更新前）
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=… scope=published files=3632 hits=0 names=ok user=resolved
rc=0（本轮报告暂存后）
```

## 首版交付和待裁定事项

相对 `openspec/changes/optional-openspec/`：`proposal.md`（38c8cb7c0）、`specs/{init-skill,memory-and-deps,verification}/spec.md`（70dbb0028）、`design.md`（e42eea06a）、`tasks.md`（586d12097）；002641633 调整注释位置及格式取舍，ff4307a8e5 明确缺件和并发首次。另三份变更规格保留原文。路径、字段与以下两项是**设计建议**，交非作者审阅和 PM 裁定：

1. **怎样识别丢失？** 真旧项目也能有诊断值 0。建议在新生成的 Bash 文件留一条两种流程完全相同的注释，只表明须有配套 JSON，不能由它推导流程。按完整独立行识别，不限定首行；顶部加注释仍能工作，随后删 JSON 仍须停止。旧正文恰有同一保留行或已有同名 JSON 时须由 PM 停下核实，不能假设程序能辨认两件都相同的旧示例。若不用任何关联信息，丢 JSON 后只剩旧式 Bash 就无法区分。两件和标识都丢了，或文件被换成另一个完整合法值，也无法从单一现件还原批准历史。见 design §2.1、Migration Plan。
2. **本期支持哪些 JSON？** 建议仅认工具生成的单成员对象，允许标准缩进换行，不接受合法等价转义或额外成员，遇到它们停止并保留原件。这样直接 Bash 首次读取不用先找 JS。标准读取能支持转义和更多字段，但 `JSON.parse` 单用无法辨认重复成员，若 JS 路径只存在于所选 Bash，也不能在执行脚本前用它判定坏 JSON；面板每块另起 CLI。目前未测启动成本。若要求本期就通读扩展文件，需先重审读法和依赖。后续先升级读者，再在同一文件内按版本核对、保留其他成员写入，不延伸本期的最小格式识别。见 §2.1 对照表。

## 静态依据及其影响

以下均为 Git 对象，短脚本名相对 `be136e174:skills/teamsmith/scripts/lib/`。`git grep -lE 'TEAM_SPEC_WORKFLOW|SPEC_WORKFLOW|team_config_workflow_of_file|TEAM_LOADED_WF|配置工作流冲突|spec_workflow' be136e174 -- skills README.md` 命中 24 份：7 份脚本、4 份模板、10 份说明、3 份测试。是定位清单，不是授权修改 24 份文件。

| 证据 | 修订后怎样核 |
|---|---|
| P589/V263 子进程赋值，`257258501:docs/team/reports/V260-dev2.md:150–159,184–190` 的条件、正文、执行后值和链接反例；`common.sh:1028–1176,1304–1409,1484–1486` | 不再扫描 Bash 推断流程、逐文件比较或用执行结果当声明。保留选中脚本失败语义、来源和版本核对；未选主脚本不执行。通用设置取值函数仍有其他调用，不能随流程读法整段删除，见 `reviews/P585.md` 06:17–06:19。 |
| `cmd-project.sh:481–499,616–643`，`cmd-bootstrap.sh:162–180,314–355`，`templates/config.sh.tmpl:121–124` | 首次计划、重读、重建不再从模板赋值取流程。先完整发布 JSON 再发布 Bash，两次之间失败保留现场并停。两件齐后即使启动巡检失败也不重选；缺 JS 退出并不等于没写文件，见 V263「启动依赖勘误」。 |
| `cmd-config.sh:77,769,854`，`cmd-docs.sh:34`，`cmd-agents.sh:1358–1390`，`cmd-watch.sh:1409,1455,2175,2223–2235`，`panel/src/{data.ts:43–48,main.tsx:624–627}` | 撤下新增 Bash 键和两张表的特例，三处显示项目选择和所选路径；保留模板、派单、恢复及面板按项目分流。指定命令文件仍需传给实际窗口与子命令，不向共享终端传播。按 `verification` 新场景查命令和调用目录，不只核设置列表。 |
| `tests/config-cli.sh:928–931`、`tests/lib/model-policy.sh:24–26`、`tests/smoke.sh:3422–3626,3926–3938,4740–4806,10511–10753,11025–11314,11396` | 用两件读写、旧项目、损坏与恢复、同流程异命令替换旧登记拒写、模板模拟赋值、双向冲突、语法猜测、旧取值时点和单文件自选流程的预期。不另加检查段。保留实际窗口、链接、导入失败、实收及两轮分存要求；V260 第四轮 161–176 的准备、身份、清理和证据缺口仍须独立复核。 |

正式 `memory-and-deps:144–165,664–669` 仍约束 Bash 写入与模型来源，`panel:348–367,1799–1815` 保留 JS 依赖与设置入口，`verification:2616–2635` 的清理位置也依赖调用项目。故不改这些正式规则，不把模型、面板设置或清理配置迁进 JSON。`45e3f48fc` 在 P585 仅勾顺序核对 1.1，`be136e174` 仍为 1/10；本分支原为 0/10，现仍有十个空框，历史与接回办法见 tasks 开头。旧 `reviews/optional-openspec-proposal.md` 已标 REVIEW REQUIRED，V260 四轮未通过，不以本次规划替代。

## 首版实际检查

裸 `openspec list --json` 首次报 `command not found`，改用已安装的 `OPENSPEC_TELEMETRY=0 "$HOME/.bun/bin/openspec"`，下列简写。未安装或更改环境配置。

```text
$ openspec list --json
optional-openspec: completedTasks=0 totalTasks=10，nearest 为本工作树
$ openspec context --json
root.role=openspec_root members=[] status=[]；本地 config.yaml 为 spec-driven
$ openspec status --change optional-openspec
Progress: 4/4 artifacts complete
All planning artifacts complete!
$ openspec validate optional-openspec --strict
Change 'optional-openspec' is valid
$ git diff --check
$ git diff --cached --check
$ git diff --check 7d720e6d8..ff4307a8e5
无输出，以上最终命令 rc=0
$ git diff --stat 7d720e6d8..ff4307a8e5
6 files changed, 127 insertions(+), 47 deletions(-)
$ git diff --cached --name-status
A       docs/team/reports/P590-dev.md
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=… scope=published files=3632 hits=0 names=ok user=resolved
rc=0（报告暂存后）
```

另读 status JSON、四类 instructions、六项正式规格及场景；对上述方案目录检索 `TEAM_SPEC_WORKFLOW|team_config_workflow_of_file|TEAM_LOADED_WF|配置工作流冲突` 无命中（grep rc=1）。4/4 只表示规划文件齐备。未跑全套检查、产品、模型或自主验收；非缺陷修复，无前后行为实测。下一步仅交独立方案审阅，未授权恢复 P585、合入、重启或发布。
