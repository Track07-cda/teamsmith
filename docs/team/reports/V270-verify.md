# V270 · 从首次使用和接手入口独立核对规划保存指引

agent: verify · status: NEEDS-CHANGES · time: 2026-12-29T19:10:02Z
branch: `task/V270-preserve-plans-verify` · PR/MR: —

**不建议合入，也不能定稿。** 候选要求分开保存两次交付的正文和图，却没有要求在许可记录里指明批准的是哪一次交付和哪些内容。两个稿件都保存完整，接手人仍可能无法判断能否实施第二稿。原提案正是为排除这种情况而修订；按任务书停止，未启动正式 `team review`。

## 核对对象与范围

候选 `/var/tmp/p595-review.WHF8pYo6`，`stat` 为 `61:493253624:700:1000`，提交 `7d3b9ac3840484f616cd1b30e6b3212935ae2a2b`，树 `530b7bc1caa0ab9d8f150fb3f4247b3f40c76e6d`，基准 `fa6853eb98caeab3a0fe7f1e522dd950e79bd095`。候选新增提交的 `Agent:` 均为 dev3；本人未参与实施或修正。按 V270 任务书、D326/D333/D337、`reviews/preserve-project-plans-proposal.md:25–31` 及 `OWNERSHIP.md:10,16,48` 核对移交。候选与本人检出未生成 `/opsx-verify` 命令和技能；按主检出已有的同项目生成指引和 `references/openspec.md` §6 核对，不在候选生成新文件。

独立读完八份变更、方案四件和 `.openspec.yaml`。P595 报告 `241–271` 是历史勘误，撤回的固定行号比较、`OWNERSHIP` 错行号、勾选前后比较和预写的提交后结果均不采信；`275` 行起是接续陈述，不替代本报告的检查。验收只交付本报告，未改候选或中央记录。

## OpenSpec assessment

| 维度 | 结论 | 证据 |
|---|---|---|
| 完整性 | 工件齐；进度 5/6；1.2 的勾选不能当作符合要求的证据 | 四工件 `done`；`tasks.md:7–9,13–14` 已勾，`:18` 的 3.1 未勾。3.1 要求候选及实际合入版均核对；本轮还有下列内容缺口。 |
| 正确性 | 六个规划场景已独立走读，许可对应稿件这一场景不通过；改意与延期的证据指向需补 | 下表对照实际入口、总规则和反例。 |
| 一致性 | 六处文字均在约定位置，未扩大职责；工作流 J 的许可和决定记录说明仍少两项设计要求 | 见下表及 CRITICAL/WARNING；正式 `memory-and-deps`、`init-skill` 无差异，本次保留的原四场景逐字对照相同。 |

以下 `J` 为 `skills/teamsmith/references/workflows.md`；`PM` 为 `skills/teamsmith/templates/pm-prompt.md.tmpl`；`路线图`、`看板` 为同目录 `ROADMAP.md.tmpl`、`BOARD.md.tmpl`；规格行号为本变更的 `specs/memory-and-deps/spec.md`。

| 场景 / 规格 | 从入口逐段走读与判定 |
|---|---|
| 首单没有方案，`:41–49` | 首次技能 `:51–55` 仅在有方案时引用；保留 `:56–75` 的初始化、检查、交接和首单。独立建队提示 `:38–53` 无方案不写单页，`:55–70` 接原首单；两路到路线图 `:12–24`，填改标题、可执行命令和实际表头、状态及非目标即可。路线图 `:20` 到看板 `:6–12` 找负责人、依赖及返回，`cmd-project.sh:870–871` 两文件落在同一目录。闲聊不强制存档（J `:819–826`）。首单按 J `:46–64`：明确采用受支持的普通流程才使用已批决定和任务书；OpenSpec 项目既有要求或新要求走相应规格流程，缺工具或根目录按首次技能 `:56–63` / 建队提示 `:48–53` 补齐，不改为普通流程。没有为小修另立规划、版本、图、表、命令或问题。 |
| 尚未立项的两次交付，`:51–63` | 日常技能 `:145–150` 在交付时指向 J `:819–835`，保存授权可共享的正文、图、取舍和路线图入口；不能拿摘要、决定号、个人预览或未标明交付的编辑历史替代。PM `:135–138` 能顺路线图找两份固定正文和图、在 `DECISIONS.md` 及报告中看实际结果，即使没有任务、版本号、聊天或记忆。**但已有两份交付材料仍不能推出许可对应哪份**，见 CRITICAL。 |
| 旧项目复用，`:65–71` | 从 PM `:135–138` 到旧路线图，依 J `:829–831` 短方案原地放、现成正文带版本引用、仅独立维护部分另页，共同方向写一次，移位更新、缺源明说；路线图 `:12–14` 同法，不要求旧项目套新模板或重写旧记录。接手时 PM `:112–133` 按已保存流程区分规格与已批决定/任务书，J `:827–828` 不允许用缺依赖改流程，PM `:35–50` 仍先核原件，打不开报缺口。 |
| 改意及未决延期，`:73–82` | J `:836–843` 与 PM `:135–138` 能追查旧决定、取代关系、有效限制和阶段结果；原阶段记未交付项、原因、去向或 `undecided`，有新安排再两端互查。即时试用延期不恢复夜间发送、不推出发布日期或上线成功。若只记录“核对失败”而未指向支撑该决定的评审，接手仍须猜是哪次结果，见 WARNING。 |
| 受限写入或分享，`:84–90` | J `:844–847` 命无权时不写，仅向获准者交可共享部分，写明缺项与处理人；私有图只提安全约束、结论和待核项，不引用私有地址。不把个人预览或打不开的副本算作交接；PM `:138` 将缺源留为缺口。 |
| 补写只有排队证据，`:92–98` | J `:848–851` 把当时和补写日期、来源、未知及后来结果分开。无署名索引不产生发言人或用户承诺；局部检查不证明全程通过，排队不证明收件；获准角色才能查原件，接手不新增读权。 |

相邻职责：差异只含六处指引、任务勾选与作者报告。日常技能 `:124–143` 与 PM `:35–50` 收件原顺序、PM `:112–133` 两种流程、J `:818,852–854` 看板/归档/工作树职责及工作流 E/F 的隔离验收与清理无变动。正式磁盘条款 `openspec/specs/memory-and-deps/spec.md:74–106` 保留磁盘重建、续跑身份和往来记录用词；原四场景 `:82–105` 分别是无记忆待办、决定落盘、往来命令和路径、生成 README 标签。变更规格 `:3–10,16–39` 与正式 `:74–105` 对照无差异；仅静态保留性核对，未运行四场景的命令。

## CRITICAL

- **实际许可没有被要求指向具体交付稿。** 规格 `:11–14,57–63` 要求将许可指向获准正文、图及范围；`design.md:15–17,63` 和提案复审 `:9–14` 给同链接反例。J `:831–835` 要求固定两次交付，随后只说 “Approval covers only the approved material and scope”；`:836–837` 允许把决定记为“用户确认即时导出试用”，没有要求记明指向哪份稿。纸面对照：两次交付均叫即时导出试用，分别固定带“核对失败即停”和“先显示差异再停”的图，均无目标版本；第二次交付后用户只准第一稿。即使路线图保留两份、决定记录有日期、决定人、试用范围和理由，若只写“同意即时导出试用”，PM `:135–138` 重读所有记录仍不能判哪条失败路径获准。**BLOCKED:** 由 PM 交回 dev3，仅在 J `:831–837` 明定在已有决定或评审中把每次许可指到实际获准的交付正文、相应图和具体范围，不能确定就声明缺口，不从链接当前内容或交付顺序补猜。无需新表、文件或流程。

## WARNING

- **记录了改意理由，未明确留下该决定所据证据。** J `:836–843` 要记录理由并保留旧依据，要求从报告查已验范围，却未要求新决定注明其依据；规格 `:77–80` 与设计 `:29–31` 分列依据与理由。两个评审分别检查了失败路径和导出结果，“核对失败，试用延期，去向未定”并不能定位哪份评审支撑延期；PM `:135–138` 检查实际结果也不能替记录作归因。由 dev3 随上述同一段补明在已有记录指出该次决定所依据的证据；证据缺失则标明，保持阶段末核对及不推定替代方案的规则不变。

## SUGGESTION

无。

## 实际执行与证据

在本人工作树发起，`c=/var/tmp/p595-review.WHF8pYo6`；只读命令使用固定候选。实际输出摘录：

```text
$ realpath "$c"; stat -c '%d:%i:%a:%u' "$c"; git -C "$c" rev-parse HEAD 'HEAD^{tree}'; git --no-optional-locks -C "$c" status --porcelain --ignored
/var/tmp/p595-review.WHF8pYo6
61:493253624:700:1000
7d3b9ac3840484f616cd1b30e6b3212935ae2a2b
530b7bc1caa0ab9d8f150fb3f4247b3f40c76e6d
status 为空；前、后相同，rc=0
$ git -C "$c" diff --name-status fa6853eb9 HEAD; git -C "$c" diff fa6853eb9 HEAD
八件：六份指引/模板、tasks.md、P595-dev3.md；完整 diff 473 行，rc=0
$ wc -l "$c/skills/teamsmith-init/SKILL.md"
99，rc=0
$ git -C "$c" diff --exit-code fa6853eb9 HEAD -- openspec/specs/memory-and-deps/spec.md openspec/specs/init-skill/spec.md
无差异，rc=0；候选与获准提案 02b6b1ed1 的元数据、proposal、design、变更规格亦无差异，rc=0
$ cd "$c" # 仅子 shell
$ export OPENSPEC_TELEMETRY=0; export PATH="$HOME/.bun/bin:$PATH"
$ openspec list --json
root=nearest；preserve-project-plans in-progress, 5/6，rc=0
$ openspec status --change preserve-project-plans --json
schema=spec-driven；isPlanningComplete=true；四件 done，rc=0
$ openspec instructions apply --change preserve-project-plans --json
progress={total:6,complete:5,remaining:1}；仅 3.1 done=false，rc=0
```

`common.sh:1495–1511,1647–1667` 读取入口环境并在选定配置后恢复，`TEAM_GATES` 在该覆盖范围。中央 `docs/team/reviews/P595.md`、`P595-verify.log` 均不存在；因内容阻碍未运行原生 review，故其串联的 `git diff --check`、单项严格校验和全库普通校验也没有本轮结果。未运行产品、模板渲染、套件、模型、容器或联网命令；上述反例是文字走读，不是运行证据。

## 最终评估与交接

- CRITICAL 1 · WARNING 1 · SUGGESTION 0。候选不合入；修正后由非实施者复核，按任务书再执行正式检查。3.1 留空，实际合入版和定稿均未验；本报告不代替中央原生记录或 PM 接受记录。
- 固定候选仍用于复查本轮反例，保留原址，由 PM 保管至修正版复核及候选证据收存；未创建额外验收副本或删除材料。
- 提交前在本人工作树执行 `bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"`：`scope=published files=3682 hits=0 names=ok user=resolved`，rc=0；提交后账本扫描结果只随通知，不回填报告。

## 2026-12-29 19:15 UTC · 修订候选复核：通过，可交 PM 审核合入，尚不能定稿

仅复核 `7d3b9ac38..66159332a` 的两个文件。`git -C "$c" diff --name-status 7d3b9ac38 HEAD`、`git -C "$c" diff 7d3b9ac38 HEAD` rc=0：作者报告 `P595-dev3.md:317–341` 增补一节，工作流 J 只改两条；其余五处指引、规格、进度和相邻职责未变，沿用首轮走读。复核前后 `realpath` 均为 `/var/tmp/p595-recheck.75iH2GfE`（下称 `$c`），`stat -c '%d:%i:%a:%u'` 为 `61:493272705:700:1000`，`git rev-parse HEAD 'HEAD^{tree}'` 分别为 `66159332aaa982dad9b4d4bd2a9915ce3bd66e97`、`3b44088a67cd3f16b7ae644a938e1a97245f2b89`，`git --no-optional-locks -C "$c" status --porcelain --ignored` 均空，rc=0。

- **许可缺口已补**（J `:831–836`）：第一稿“核对失败即停”和第二稿“先展示差异再停”虽共用链接，决定或评审必须指向获准稿的正文、图和范围。用户明确只准第一稿试用时，不含第二稿的差异展示；单写“同意即时导出试用”而无从确定稿件，本规则判为缺口，不能按现链接或交付顺序归给第二稿。
- **决定依据缺口已补**（J `:837–845`）：两个评审分别覆盖核对失败和导出结果，延期记录须指明前者，不可把后者混称延期依据；无来源或来源不能证实时要明确写缺口。旧限制、`undecided`、不推定新日期/替代方案、阶段末分列已验和未验照旧。J 的看板、流程分流、受限写入和补写规则未改，首轮其余判断不变。

唯一正式检查在本人工作树用 `team_bg_run` 执行，`v270-p595-candidate` 完成后已收取，rc=0：

```bash
TEAM_GATES='git diff --check fa6853eb98caeab3a0fe7f1e522dd950e79bd095 HEAD && OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate preserve-project-plans --strict --no-interactive && OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all --no-interactive' bash skills/teamsmith/scripts/team review P595 --dir /var/tmp/p595-recheck.75iH2GfE --branch 66159332aaa982dad9b4d4bd2a9915ce3bd66e97
```

中央两件启动前不存在；`docs/team/reviews/P595.md:3,7,10–16` 为实际验证人、固定提交和通过结果。`P595-verify.log:1` 为 `Change 'preserve-project-plans' is valid`，`:252` 为 `Totals: 24 passed, 0 failed (24 items)`；全库有条文过长警告，按 D226 本轮是全库普通校验，不是全库严格。三个检查由 `&&` 顺序串联并整体通过，故每项 rc=0；正式检查耗时 1s，后台任务总耗时 8.9s，两者不是同一口径。

**完整性**仍为 5/6，3.1 未勾；**正确性**两条不符合项均修正；**一致性**只收窄工作流现有位置且保持其余职责。可交 PM 核对后合入；须由本人核实际合入版，并按原流程确认后方可定稿。未运行产品、渲染、套件、模型、容器或联网。首轮及修订候选本阶段不再执行，仍由 PM 保管并留原址；请先收存候选记录、原始日志和与这两个版本的对应关系，再决定何时释放副本。本人未清理任何原件。

## 2026-12-29 19:22 UTC · 实际合入版复核通过

**本任务 3.1 的独立核对证据齐全。** 实际合入提交 `b00b0484314093e5c25a60a72f89c8f5ee186d56`，树 `e3ccde4f49d90e014bf8232f0f3f6405d77b2bc6`。开跑前本地 `dev` 和已同步的 `public/dev` 跟踪引用同为该提交；未联网另查。`realpath` 前后均为 `/var/tmp/p595-merged.CEdwUqrT`，`stat -c '%d:%i:%a:%u'` 前后均为 `61:493283578:700:1000`，`git rev-parse HEAD 'HEAD^{tree}'` 同上，`git --no-optional-locks -C "$c" status --porcelain --ignored` 前后空，rc=0（`$c` 为上述独立目录）。

- `git -C "$c" diff --name-status 66159332a HEAD` 列出 16 份账本文件；`git -C "$c" diff --exit-code 66159332a HEAD -- skills openspec docs/team/reports/P595-dev3.md` rc=0，无差异。相较候选，提案评审只补 D337 交接，实施任务书只补续办与两项修订要求，不改变批准的设计；合入的验证报告与本分支 `1eaeeae05` 逐字相同（`git -C "$c" show HEAD:docs/team/reports/V270-verify.md | cmp - docs/team/reports/V270-verify.md` rc=0）。因此沿用本报告 `:26–33,86–87` 的六场景、两种流程及原四场景保留性证据，不重跑首轮走读。合入版 J `:834–836` 仍要求在记录中指出批准稿及范围，第一稿试用不授权第二稿展示差异；`:838–839` 仍要求指出延期所据的那一份评审，没有依据就标缺口。`tasks.md:18` 仍未勾，本席位不代勾。
- 候选收存证据已读到：项目证据目录 `P595/66159332/V270-central-originals` 的 `P595.md`、`P595-verify.log` 可读，各自与 `V270-candidate` 同名副本 `cmp -s` 均 rc=0，原件记录 `:3` 绑定 `66159332a`、日志 `:252` 为 24/24。合入检查前中央两件均不存在，未覆盖候选原件。

唯一正式复核由本人在任务工作树用 `team_bg_run` 执行，`v270-p595-merged` 完成后收取，rc=0：

```bash
TEAM_GATES='git diff --quiet 66159332aaa982dad9b4d4bd2a9915ce3bd66e97 HEAD -- skills openspec docs/team/reports/P595-dev3.md && git diff --check e907adc5c3614c35633e0c9265b21c3346e15a1e HEAD && OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate preserve-project-plans --strict --no-interactive && OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all --no-interactive' bash skills/teamsmith/scripts/team review P595 --dir /var/tmp/p595-merged.CEdwUqrT --branch b00b0484314093e5c25a60a72f89c8f5ee186d56
```

`docs/team/reviews/P595.md:3,7,10–16` 绑定实际合入版本和本人执行，正式检查耗时 1s，后台任务总耗时 11.8s。`P595-verify.log:1` 为单项严格检查通过，`:252` 为全库普通检查 `24 passed, 0 failed`；四项以 `&&` 串联、整体 rc=0，故分别 rc=0。未运行产品、模板渲染、真实首次使用、套件、模型或容器，不据此宣称运行行为实测。候选与合入版独立核对均完成，交 PM 接受，未自行定稿或发布。

三份独立检出本任务均用毕：首轮 `/var/tmp/p595-review.WHF8pYo6`、修订 `/var/tmp/p595-recheck.75iH2GfE`、合入 `/var/tmp/p595-merged.CEdwUqrT`。前两轮报告已固化且修订候选两原件已收存；合入版两原件待 PM 收存，之后三份检出可按项目流程释放。本席位未清理。
