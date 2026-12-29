# V267 · 普通任务定稿后的记忆方案独立复核

agent: dev   status: review   time: 2026-12-29T03:17Z

branch: `task/V267-memory-workflow-review`   PR/MR: -

**建议 PM 重新接受组合文档。A33 的引用错误已消除，不靠放宽检查。** 新项目无须装记忆插件即可开始；已有项目不被悄悄放宽，也不会换工作流程。这是方案复核，不是产品验收。组合版本没有产品或测试变更；记忆方案仍是 0/5，不授权实施、重建项目、恢复实测或发布。

## 交付与独立性

- 本报告是唯一交付。本人参与过 P590 原方案，不复审自己的方案，也不重判前案两轮产品证据。A33 的 `73d67ba4b`、`5b26c35db`、`57ed81a31` 均为 dev-bob；P593 的 `9334056e5`、`a895a2f53`、`587232655` 均为 dev2。P576 的本地任务记录和 Git 提交未见本人参与实施。只读 Git 对象，未进入两位作者的目录。
- 独立检出 `01a6060bd2e9debd0342c0c65cd621a4e0c6df47`，树 `3e793e018a713fd1d6545167274a2cd4ad689e54`。核实目录身份 `61:492029871:700:1000`、独立检出和索引、分离 HEAD、无暂存/未暂存/未跟踪或忽略项。检查前后相同。相对 `71add6e28800512d5e20f922d290fa3baa73d1f9` 恰有 23 行文件差异：A33 的 10 个移动、六份正式规格及一份报告，P593 的五份方案及一份报告。以两份原件各自与共同祖先的差异比对，33 个增删改路径条目的模式和对象均一致，改动互不覆盖，没有其他差异；引用检查器及声明表字节不变。
- 按前案 `design.md:142–148` 和 D327：十份移动后的文件与定稿前 `73d67ba4b` 一致；相对已审原案，只有 `tasks.md` 将九项从未完成改为完成并加证据指针。六份正式规格按已审变更逐条同步：`board-and-status` 增 1 改 1，`dispatch` 增 1 改 2，`init-skill` 增 1 改 2，`memory-and-deps` 增 1 改 3 删 1，`panel` 增 1，`verification` 增 1 改 2。合计增 6、改 10、删 1；六份 Purpose、未点名条款正文和顺序照旧，被修改条款原有场景未丢。见私存 `objects.log:1–8`。
- A33 原报告 `:69–78,220–232` 的单独失败照留。前案 V260 `reviews/V260.md:7–11` 只覆盖 29/141 组，112 组未选、10 项检查跳过，临时放宽文件监视上限的结果不适用于恢复后的默认上限；合入版未重跑同一行为。K63 正常交付不能证明合入后验收失败时 PM 一定停办。停掉 7 个容器前未核实空闲，仍不认定清理合规；只接受用户已同意的 15 份本地副本清理，其余交原保管人。本复核不把任何一项改判为通过。

## OpenSpec 复核：只评方案

| 场景 | 复核结论及对实施的约束 |
| --- | --- |
| 两项依赖分别缺失 | `recommend-magic-context/specs/memory-and-deps/spec.md:3–35` 保留前案四个场景：前两个明确了缺包失败要处于严格模式，并分别关闭记忆、OpenSpec 及同时关闭做对照；后两个正文原样保留。比如已有 OpenSpec 项目把检查写成 0，缺目录仅为警告，但未完成变更仍须按 OpenSpec 推进；普通任务项目为 0 时两项不适用，临时 1 才检查且不改流程。JS 条款与两场景已经由前案同步到和原记忆方案相同的正文，后案不重复改。 |
| 新项目与两条创建路径 | 同一规格 `:37–46` 与后案 `design.md:15–25,41–43`：未建配置时两项读数为记忆 0 / OpenSpec 1。无选项首次写入 `openspec`，显示 0/1；首次明确选 `brief` 则写 0/0。先 `init` 再 `bootstrap` 时不重复传 `--workflow`；直接创建普通项目时预览与实写都带该选项，只有实写作数。首次 bootstrap 临时要求记忆，必须这一次提示缺包但成功，文件仍写 0，不准用重入输出冒充。`common.sh:1262–1322,1647–1664` 确实会同进程重读主配置；`cmd-bootstrap.sh:387–395,452–459` 在回读后才汇总依赖，故后续实现不能把当次缺省值当入口覆盖。 |
| 旧项目重入与另获准重建 | 依赖规格 `:48–63`，正式 `init-skill/spec.md:996–1025`，后案 `tasks.md:27`：原有 1、0、缺键、空值均原样不动，有效值分别为 1、0、1、1；临时覆盖撤掉后恢复。旧 OpenSpec 诊断 0 不选择普通流程，不补 JSON。单独授权的 `init --force` 才整份重建主 Bash，包括记忆 0 和按流程的 OpenSpec 1/0；原 JSON 不动，旧项目无 JSON 还是没有。`--config` 选另一份可读文件不改重建目标；例如外置 0、主文件 1 或反向，内外不能混写。临时 1 不能保存，普通 Bash 条件赋值不能改作静态文本。`common.sh:1262–1331` 已区分同一来源重读和外置来源只核对；按原语义推进，不再执行外置配置。配置列表说的是文件是否显式设置，`paths` 才是当次有效值，重建后总退出码也不能说明这两项中哪项失败。 |
| 包版本与真实接手 | 依赖规格 `:65–76`、后案 `design.md:28–46` 和 `tasks.md:31–34`：`common.sh:7665–7676` 只看所选 Pi 设置和相邻清单，项目插件列表、单有包名或能读到版本都不能证明当前工具能检索。新的 PM 必须从实际项目资料认出决定、未完成任务及下一步，收件要核原文和实收，不重复办已完成工作。`cmd-watch.sh:484–543` 的预览仍走派单预检；真续跑只给已核实的那一人。`cmd-watch.sh:403` 表明活进程会被复用，因而后续实测必须验证新进程、新对话和首轮输入，不用 `--fresh-pm` 参数本身当证据。 |
| 初始化说明与后续选测 | 后案 `specs/init-skill/spec.md:3–63` 保留全部 12 场景，11 段原样，只补一条指引场景与条款首段的独立记忆例外；首次选择、Pi 版本、模型来源、插件清单与独立验收保持。当前 `cmd-project.sh:918–932` 的 OpenSpec 路线直接叫人诊断；`teamsmith-init/SKILL.md:29–31,46–51,60–65` 对准备规格目录和记忆是否必需仍不够清楚。这是待做的说明，不是后案已改变的产品行为。后案 `tasks.md:7–14,21–29` 已要求对齐四处初次指引和 init/首次 bootstrap 输出；点名的 smoke 命令虽然没显式列 2，但 `tests/section-paths.tsv:72` 的第 3 段依赖 2，`tests/section-select.sh:392–423` 会带入该前置段。无需加检查，只按实际运行段记录结果。 |

**实施时必须保留的反例，不是本轮方案失败：** 只改 `templates/pm-prompt.md.tmpl` 会漏掉缺模板的启动分支。现行 `common.sh:3909–3915` 与 `references/workflows.md:120,778` 仍会让 PM 一开始直接 `team inbox --ack`；`cmd-status.sh:1291–1333` 会先推进已读，合并提示原文另在日志里（`:1208–1287`）。有汇总但原文找不到时，这会把尚未读到的消息当作已处理。恢复 P576 时保留其原有获准范围和已经写明的改法（`f0be21d08`；P576 任务书第 26 行和 OWNERSHIP）：两种提示和缺模板备用文案都先读原文、再逐个确认，缺原文不确认；共用日常说明同步，沿用现有入口核对，不改收件实现、不新增检查。后案 2.1 要求的正是这个顺序，本次不恢复任何旧实现文件。

## 实际检查与未验项

独立检出中按 D226 仅运行一轮；本机 OpenSpec 1.16.0，`OPENSPEC_TELEMETRY=0`、`TMPDIR=/var/tmp`。未在候选找到生成的 verify 指引；依任务书做等效的人工比对，不运行产品验收。

```text
$ git diff --check 71add6e28 HEAD
rc=0（无输出）
$ openspec validate recommend-magic-context --strict --no-interactive
Change 'recommend-magic-context' is valid
rc=0
$ openspec validate --all --no-interactive
✓ change/recommend-magic-context
Totals: 23 passed, 0 failed (23 items)
rc=0
$ bash skills/teamsmith/tests/spec-refs.sh --check
spec-refs: judged 115 reference(s) (48 distinct) in 15766 effective line(s); retired 0; undeclared 0; id families used [D,E,F,M,P,V] named [D,E,F,M,P,V]
rc=0
```

按原输出逐份核实：严格校验日志第 1 行；全库日志第 196、250 行，225 条篇幅警告及 1 条 Purpose 占位警告；引用日志第 1 行。三份输出均无旧标题缺失、`Archive would refuse`、`pending-dependency`。这是全库普通校验，不是全库严格校验。A33 原报告 `:224` 的 `REMOVED ... 在基线里不存在`，与 P593 单独分支报告 `:34–45` 虽退出 0 仍缺正式标题的两条提示，都是原件事实。组合版本直接修改已经存在于正式规格第 744 行的 `Dependency checks respect the project workflow`，不再删除旧标题，不留并列条款，也不再依赖未定稿变更。不是靠退出码或替换检查器得到结论。

未运行原生定稿试验、烟雾测试、容器、真实 PM/模型、联网或安装。后案五项仍未实施；D320 的两种真实接手路径不以此次静态结果替代。正式 `memory-and-deps/spec.md:5–7` 仍用旧的环境要求概括，这是 D327 特意不改的 Purpose；到记忆方案定稿前另获权限修过时措辞，不能把组合校验成功当作已修。

本人工作树提交前检查（提交后同一命令及 `git diff --check HEAD^ HEAD` 的原件随交付回报）：

```text
$ git diff --check
rc=0（无输出）
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=…/.worktrees/dev scope=published files=3657 hits=0 names=ok user=resolved
rc=0
```

## 下一步与原件

PM 可依 D328 接受组合文档；另行安排实施时保留上面的接手反例及原有定点范围。正式定稿前另做原生副本试验。候选检查的脚本、完整输出、逐命令退出码、前后身份和对象比对原件存于 V267 私存材料，准确位置单独交 PM。第一次自写对象比较错误地用组合基线直接比较两个较早任务顶端，把其间 PM 的账本提交算进差异，断言退出 1；核共同祖先后修正比较并保留前一次脚本和错误原件，未重跑 OpenSpec 或引用检查。独立检出由 PM 持有；此轮无待跑检查，PM 核收原件、确认不需复核后可正常释放该检出。私存材料在 PM 核收和确认副本前保留，由本人负责，不清除 PM 或历史验收副本。
