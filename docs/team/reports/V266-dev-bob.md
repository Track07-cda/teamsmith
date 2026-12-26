# V266 · 交付规划保存方案的独立审阅

agent: dev-bob · phase: verify（仅提案） · status: 静态复审通过（见文末，取代首轮） · 2026-12-26
branch: `task/V266-preserve-plans-review` · PR/MR: —

**首轮退回一处，不进入实施；修订版结论见文末。** 这套指引能让接手人找到当前方案，也能区分方案、同意方向和开工许可；但方案实质修订后，现有指引不能保证接手人仍能准确找回**当时交付的那一版**。在已有索引或决定记录中指出原交付依据即可，不另建档案。其余方向可保留：只补一条现有磁盘接手要求，不加首单步骤，不另写一套规格。

## 必须修 · 原交付依据不能随正文一起变

**R1（阻碍）** · `preserve-project-plans/design.md:17,23–25,31–34` 允许写在路线图同一段、引用可继续维护的现有文档，并在改意时更新正文、保留可定位的旧决定依据；但未要求**无决定时的实质修订**也能定位修订前实际交付的正文。第 24 行的「适用版本」也不能解决目标版本未定或同一版本内多次交稿。现有变更规格第 11–13、48–55、65–74 行分别验当次可读、初次交付及决定历史；没有令下面的做法失败。

纸面对照：PM 第一次交付即时导出试用方案，图中「金额核对失败即停」，对夜间发送只有建议、不曾请用户决定；第二次交付在同一路线图段落改成「核对失败先显示差异再停」，也未形成决定。两次均可按设计把完整正文提交并给同一链接。接手者能读到最新内容，Git 留有不止一次编辑，但没有项目记录说明哪次编辑和图就是第一份交付的依据，不能靠猜提交时间、把工作稿当交付稿或查看私有会话来补。若用户只同意过第一版的试用范围，同一个变动的链接也不足以让人知道同意所指的内容。现有归档还会移动正式提案路径（`workflows.md:25`），因此只保留当前地址、不保留旧版可定位依据不可取；设计第 24 行已有移位更新要求，应保留。

**所需改动：** 在现有路线图入口、决定或评审记录中保留能够区分「当时实际交付」与「当前正文」的可读依据；可复用已有固定版本、提交与段落或可共享的原稿，不规定新表、编号、目录或每次小改留档。只对实际交付、实质改版和相关决定保留对应关系；无权保存或找不到原件照原方案注明缺口。把同一路径两次交付、未定版本且第二次没有新决定的对照并入原有阅读场景，核对旧图、关键分支和许可所指，不增测试或检查流程。

## 实际入口与反例

下表是对照候选设计和当前受控源文件的走读，不是实施结果。候选文档短路径相对 `openspec/changes/preserve-project-plans/`，指引路径相对 `skills/`。

| 对照 | 依据、结论与影响 |
|---|---|
| 首单只改导出标题 | `teamsmith-init/SKILL.md:52–79` 先列项目资料，再按原安装和首单步骤；交给新 PM 的独立提示走 `teamsmith-init/templates/bootstrap-prompt.md.tmpl:31–47`，也直接从填路线图到写首单。`design.md:45–47,63` 不加问题：目标「改导出标题」、具体核对命令及非目标可直接写在已有路线图。`teamsmith/templates/BOARD.md.tmpl:6–12` 已有人员、依赖和返回链接，删除 `ROADMAP.md.tmpl:17–21` 的空白任务表不会丢字段。不要把一行示例写成须先建阶段或交完整规划。 |
| 只交方案，不准开工 | 日常 `teamsmith/SKILL.md:113–115,175–176` 原来建模时只列里程碑和任务、收尾才记决定；候选 `design.md:17–19,42–44` 把保存动作提到交付当次。`templates/pm-prompt.md.tmpl:4–28,84–95` 原来在收件与状态之后只列路线图文件名，候选让接手人沿对应入口看图、失败分支、代价和原决定。只有聊天、本机预览或决定编号时，第 19 行判作不足；方案存下来仍不授予开工权（设计第 27 行；日常页第 183–194 行）。当前版回读通过；前版见 R1。 |
| 已否决夜间发送、试用延期未定 | `design.md:19,27,29–32,64` 要从原方案看两种代价与核对失败时的表现，从决定看只准即时试用、何时与为何否决，从结果记录看实际验到哪；原阶段留下未交付项和「去向未定」。可按方案判断不得启用夜间发送、推断下一版或宣称已经发布。阶段结束时仍须更新路线图状态并记有理由和影响的决定（现行 `references/workflows.md:644–650`），不能只留下交付当次写正文的提醒。 |
| 旧项目已有正文 | `design.md:21–27,69` 支持短方案留本页、已有详细正文只链接并补缺、独立维护才拆页；共用图不逐期重抄。`scripts/lib/cmd-project.sh:556` 与 `scripts/lib/common.sh:6307–6316` 显示常规渲染不会覆盖已有路线图；`init-skill/spec.md:856–870` 也区分新来源、旧副本和旧进程。旧项目获权后在原文补入口即可，不以重新初始化或刷新在用会话代替维护。正式要求、变更设计和验收场景仍归 OpenSpec（现行 `memory-and-deps/spec.md:66–85`），无第二套规格。 |
| 无记忆、无 OpenSpec | 无记忆仍能按 `design.md:19,27,44,56` 从正文、决定与报告往回查，不把资料可读当作依赖检查通过。没有 OpenSpec 的两种情形须分开：未来明确采用且已支持的普通流程用决定和任务书，不补假规格；现行 OpenSpec 项目缺 CLI 或根目录，不得靠本案转流程或豁免原约束（现行 `memory-and-deps/spec.md:11–30`；在途 `optional-openspec/specs/memory-and-deps/spec.md:13,28–40,87–91` 与 `specs/init-skill/spec.md:172–181`）。六个新增场景未明确对照这两种缺 OpenSpec 的情形；将条件带入原首单和接手走读即可，不新增场景或命令。不把在途产品当成已生效。 |
| 只能有限分享；事后恢复 | `design.md:31–34,65` 将写入、提交、对外分享和原件查阅分开；无写权不写、尚未保存就直说，受限图只留下可分享约束与缺口，不把不可访问的位置当交接。原稿缺发言人就标未知，后续评审只证明部分检查或排队就不能倒推当时已知、实收或已端到端验证（`V265-dev-bob.md:69–74`）。只用原有权限，不因恢复扩大资料访问。没有必要保存私人对话全文。 |

## 规格、共用文件及删减

- **一条现有要求足够。** 正式 `memory-and-deps/spec.md:87–118` 与变更 `specs/memory-and-deps/spec.md:3–10,15–38` 的标题、原正文和四场景逐字节相同；只插入交付规划的要求并增加六个阅读场景。现行 `init-skill/spec.md:10–26,87–95,620–642,856–870` 已说明首次入口、日常职责、启动时须保留的义务和旧项目处理。本案只是各处原职责内补具体动作，不需另写 `init-skill` 变更。`tasks.md:7–18` 对得上六个场景，但接手旧版的失败对照还需 R1。
- **写入先后没有冲突。** `design.md:53–57` 与 `optional-openspec/design.md:140–146` 的已选次序一致：保留本基线已含的隔离验收与清理文字（`e35ef7f36` 已是候选祖先，相关变更仍在活动目录），普通流程先定稿、记忆变更对前者正式条款修订并复审，再到本案。普通流程和记忆均改依赖/JS 等要求而未碰本案磁盘标题；记忆的无记忆接手场景有实际派单、接收、恢复职责（`recommend-magic-context/specs/memory-and-deps/spec.md:62–67`），本案的规划读回不能代替它。隔离变更保留日常、启动和工作员的本地停止/保存职责（`isolate-agent-acceptance/specs/init-skill/spec.md:5–17`）；本案只动指定段、不得移走这些义务。当前可审提案，尚无前序实际定稿和写权移交证据，不能把预计次序当作已可动共用文件。
- **六处是上限，不是六处都必须改。** 需要工作流 J 讲完整规则、日常页指出何时做、开场指出接手时去哪核，这三个入口目的不同。当前基线还有重复任务表，路线图模板值得删表换看板链接。两种首次入口独立可用，旧路线图又不会由模板刷新，所以在两处清单各用一句条件式提示是合理上限；届时若前序已明确复用旧资料，可删对应重复编辑。当前初始化页 99 行，原位改一句即可。删路线图的重复任务表和强暗示先做基础阶段的示例；不把完整办法再抄进首次清单、开场或收尾，不改阶段完成标准、收件次序和验收方法。

## 独立检查记录

固定副本为任务书指定的 PM 保管副本；以下用 `$candidate` 指代。比对基点 `c2c8f2d54`，候选 `70f69c58efc0bf7fd5a259e87610371c483d2217`，树 `56365c8feacbbd92464019200ea907a19d2a30bd`。本人不是该段五个提交的作者，`git log` 均为 `Agent: dev`。

| 实际命令 | 输出要点 |
|---|---|
| `stat -c '%d:%i:%a:%u' -- "$candidate"` | `61:479509286:700:1000`，退出 0 |
| `git --no-optional-locks -C "$candidate" rev-parse --show-toplevel HEAD 'HEAD^{tree}'`；末次同命令核 HEAD 与树 | 对应指定独立目录和上列对象，前后均退出 0 |
| `git --no-optional-locks -C "$candidate" status --porcelain=v1 --untracked-files=all` | 首末均无条目，退出 0 |
| `git -C "$candidate" diff --check c2c8f2d54 HEAD` | 无输出，退出 0 |
| `git -C "$candidate" diff --name-status c2c8f2d54 HEAD`；同范围 `--stat` | 6 项均新增，290 行：`.openspec.yaml`、提案、设计、单份 `memory-and-deps` 变更规格、任务清单和 `docs/team/reports/P592-dev.md`；均退出 0。无产品、正式规格或其他变更文件变化 |
| `git -C "$candidate" log --format='%h %s%n%b' c2c8f2d54..HEAD`；`git -C "$candidate" merge-base --is-ancestor e35ef7f36 HEAD` | 五个候选提交作者标记同上；隔离指引合入提交为祖先，均退出 0 |
| `wc -l "$candidate/skills/teamsmith-init/SKILL.md"` | `99`，退出 0，仅为当前源文件读数 |

原场景的直接比对（Bash，实跑无差异，退出 0）：

```bash
p=openspec/changes/preserve-project-plans/specs/memory-and-deps/spec.md
diff -u <(git -C "$candidate" show HEAD:openspec/specs/memory-and-deps/spec.md | awk 'NR>=87&&NR<=118') <(git -C "$candidate" show "HEAD:$p" | awk '(NR>=3&&NR<=10)||(NR>=15&&NR<=38)')
```

按任务书「无阻碍时」才进行单项严格校验：R1 尚未解决，本轮未运行。作者所报 `validate` 退出 0 是其本人结果，不代表独立执行，也不能判定能否识别旧版。未运行产品、`team review`、模型或套件，未联网，未读私人会话或配置。无实施、无缺陷翻转。未创建测试现场；固定副本由 PM 保管，审阅已结束，未删除或改动该副本。原候选的后续复审以固定 Git 对象为依据，由 PM 决定何时收回此副本。

提交前在本人任务分支实际检查：

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=… scope=published files=3647 hits=0 names=ok user=resolved
ledger-before-rc=0
```

## 交回

**首轮阻碍：** 原候选须先由提案作者 dev 补 R1，再交独立复看。此阻碍仅针对 `70f69c58e`；修订版结论如下。静态走读不代表首单、旧项目或实际接手已经运行通过。

## 修订版独立复审 · 2026-12-26 18:29 UTC 续审

**修订版通过静态审阅，R1 解除，无新增阻碍。** 接手人可从现有项目记录认出当时交付的是哪份正文和图，首稿的试用许可不会随当前正文更新。单项 OpenSpec 严格校验通过；这不是实施验收、前序方案验收或开工授权。

| 复核项 | 可核依据与结论 |
|---|---|
| R1：同一链接、未定版本、没有新决定 | 修订 `proposal.md:9`、`design.md:17,64` 要在现有路线图、决定或评审中指明两次实际交付的正文及图，可引用固定提交中的段落和对应图，也可复用可共享原稿。按 `specs/memory-and-deps/spec.md:11–14,51–63` 和 `tasks.md:8` 走读：若手头只有同一活动链接和未标明交付的编辑历史，仍判不足；若记录把两个已交付稿各自对应到正文和图，可分别读出「核对失败即停」和「先显示差异再停」，第一稿的试用许可不延及第二稿。缺原件或无权保存只记缺口，不猜时间、不加新表。原会移动的提案路径仍按 `design.md:24` 更新，固定的原稿依据不随当前入口变化。 |
| 两种流程 | `design.md:27,63`、变更规格第 41–49、61–63 行及 `tasks.md:18` 给出相反结论：明确选用且已受支持的普通流程，首单和接手沿已批准决定与任务书，不造规格；OpenSpec 项目只是缺 CLI 或缺根目录，仍保留原要求，不转普通流程。后者与现行 `openspec/specs/memory-and-deps/spec.md:11–30` 一致；普通流程例以在途 `optional-openspec/specs/memory-and-deps/spec.md:13,28–40,87–91` 为条件，不说成现行已交付。原接手、使用记忆和依赖检查相互独立。 |
| 未发现回退 | 五份差异仅涉及提案、设计、变更规格、任务及作者报告；相对 `c2c8f2d54` 仍只有原六项新增。原磁盘条款与四个原场景逐字节相同，首次审阅时的十个场景标题不变，只补原阅读场景。`design.md:31–57,65,69` 未变：现有授权、受限图、只查获权原件、按需复用、不重建旧项目、六处文字上限和共用文件的交接仍适用；没有新增首单步骤、运行功能或检查。 |

**实际检查：** `$candidate` 仍为任务书指定的 PM 独立副本，`stat -c '%d:%i:%a:%u' -- "$candidate"` 回 `61:479509286:700:1000`；`git --no-optional-locks -C "$candidate" rev-parse --show-toplevel HEAD 'HEAD^{tree}'` 对应指定目录、提交 `02b6b1ed1e085dc56cf43d64a997ecae754c9c7a`、树 `8dba1f862a8d64d2cb1f5a28485e7ec6507cf224`。校验前后 `git --no-optional-locks -C "$candidate" status --porcelain=v1 --untracked-files=all` 均无条目，后查提交和树不变，均退出 0。`git -C "$candidate" diff --check` 分别带 `70f69c58e HEAD`、`c2c8f2d54 HEAD` 均无输出、退出 0；同两范围的 `diff --name-status` 分别返回五项修改、六项新增，`git diff --unified=3 70f69c58e HEAD` 实读五项差异，退出 0。续修两提交均标 `Agent: dev`。

```text
$ p=openspec/changes/preserve-project-plans/specs/memory-and-deps/spec.md
$ diff -u <(git -C "$candidate" show HEAD:openspec/specs/memory-and-deps/spec.md | awk 'NR>=87&&NR<=118') <(git -C "$candidate" show "HEAD:$p" | awk '(NR>=3&&NR<=10)||(NR>=16&&NR<=39)')
unchanged-original-rc=0
$ diff -u <(git -C "$candidate" show "70f69c58e:$p" | grep '^#### Scenario:') <(git -C "$candidate" show "HEAD:$p" | grep '^#### Scenario:')
unchanged-scenario-titles-rc=0
$ (cd "$candidate" && OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH" openspec validate preserve-project-plans --strict)
Change 'preserve-project-plans' is valid
validate-rc=0
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=… scope=published files=3647 hits=0 names=ok user=resolved
ledger-before-rc=0
```

这轮只做静态复核和上述一次单项校验，未运行产品、模型、首单或全套测试，未读私有材料，未改候选。共用文件须待前序定稿、PM 核实交接后才能开始实施；该条件未在本轮核实。没有自建临时材料；两次审阅均已固定 Git 对象，本轮不再占用候选目录，由 PM 决定收回。

## 开发分支收录核对 · 2026-12-26 18:32 UTC 续审

**实际收录与独立审阅一致。** 同一 PM 独立副本的 `575cd6429fb6e682d23804c9bb51caebaee491c7`（树 `1f36951073fd328e6f567717fa063bb948fd722f`），五件提案和作者报告与 `02b6b1ed1` 文件对象、模式和路径完全相同，独立审阅报告与 `f19fcadeb` 也完全相同。PM 的 `docs/team/reviews/preserve-project-plans-proposal.md:3–7` 明确只接受方案，文件交接前不实施；同提交 `docs/team/reviews/P592.md:3`、`docs/team/reviews/V266.md:3` 的结论范围相同。

在指定副本执行以下检查。`stat` 返回 `61:479509286:700:1000`，首末 HEAD、树相同，工作区无条目，退出均为 0。相对 `443ef57ee`，`diff --check` 无输出、退出 0；`--name-status` 退出 0，共 10 项：新增五件提案、两份报告及 `reviews/P592.md`、`reviews/V266.md`，修改 `reviews/preserve-project-plans-proposal.md`。无产品或现行规格文件改动。

```bash
stat -c '%d:%i:%a:%u' -- "$candidate"
git --no-optional-locks -C "$candidate" rev-parse --show-toplevel HEAD 'HEAD^{tree}'
git --no-optional-locks -C "$candidate" status --porcelain=v1 --untracked-files=all
git -C "$candidate" diff --check 443ef57ee HEAD
git -C "$candidate" diff --name-status 443ef57ee HEAD
p=openspec/changes/preserve-project-plans
for f in "$p/.openspec.yaml" "$p/design.md" "$p/proposal.md" "$p/specs/memory-and-deps/spec.md" "$p/tasks.md" docs/team/reports/P592-dev.md docs/team/reports/V266-dev-bob.md; do
  source=02b6b1ed1
  if [[ "$f" == docs/team/reports/V266-dev-bob.md ]]; then source=f19fcadeb; fi
  want=$(git -C "$candidate" ls-tree "$source" -- "$f")
  actual=$(git -C "$candidate" ls-tree HEAD -- "$f")
  test -n "$want" && test "$want" = "$actual" || exit 1
done
```

七项对象逐项比较退出 0。只运行了一次指定提交上的单项严格校验：

```text
$ (cd "$candidate" && OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH" openspec validate preserve-project-plans --strict)
Change 'preserve-project-plans' is valid
validate-rc=0
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=… scope=published files=3647 hits=0 names=ok user=resolved
ledger-before-rc=0
```

未改提案、未实施、未运行产品或模型、未查远端。本轮副本已停止使用，可由 PM 收回；未删除副本或产生额外测试材料。
