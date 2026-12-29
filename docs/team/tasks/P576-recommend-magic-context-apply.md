---
id: P576
title: 新项目无需强制安装 Magic Context，保留旧项目检查与接手路径
agent: dev2
deps: P572,V251,P593,V267
category: code
phase: apply
change: recommend-magic-context
specs: memory-and-deps,init-skill
deltas: -
branch: task/P576-memory-after-workflow
---

12-29 09:39 UTC · D332 退修 2.1。原 dev2、原任务会话、原工作树分支从 301fe4080 继续。先读 git show 7be734679:docs/team/reports/V253-verify.md 第 4697 行起、主检出 reviews/V253.md 本时刻记录及 design §3。两处指引实际均进了最后的请求，PM 却未核实就引用旧版说是现状。不能称提示未送达或确认某一措辞导致错误；不复测原版。

仅限 skills/teamsmith/templates/pm-prompt.md.tmpl 与 skills/teamsmith/SKILL.md 现有查证和答复段落、本人报告。将“回答当前有效决定”与启动时查历史分开。压缩或挪动原句，不再叠提醒；在实际组织答案处明确以**收到这次问题后**核过的现行正式依据作答，前文即使已给全文也仅供定位，未能核实则说明未知而非拿旧内容作现行引用。原有用于找回历史的工具及用后核实要求、无插件路径、正式记录优先不变。只限现行决定，不要求普通闲聊读文件，不指定工具、文件名、字样、样本、固定答题格式或某个模型。核是否与已有规则冲突，有实据且确须超出此范围先报。禁止为验收写特例、改逻辑、加机制或测试；不得接触任何真实测试资料或改变会话。

只作相邻指引与现有断言的静态对照、git diff --check、git diff --cached --check、git diff --stat 301fe4080 HEAD 与固定账本隐私检查（提交前和报告后）。产品文字一笔、报告一笔，追加短结论，指明改前改后、证据与未验证处；2.2 仍不勾。不要启动模型、程序、验收、容器，不改配置、安装或其它文件。仅本地交付。未由独立验证人核准前，不能称行为已修好。

12-29 04:03 UTC · 在本任务分支 b16625258 上定点退修 1.3。先读主检出 reviews/P576.md 末节、OWNERSHIP 和 git show 6b0513056:docs/team/reports/V253-verify.md 的末节。第一次派单必须能从两种流程的原说明走通。只改下列示例、输出文字、单条重复断言与本人报告，不改命令行为、权限、记忆或通知实现。原静态限制不变。

- README Quickstart 与 skills/teamsmith/references/workflows.md §B 补必填任务类别（示例用默认已配置类别，定制项目据实际替换），在派单前交代填写并提交任务依据、准备任务书指明的分支和干净工作树。按当前逻辑区分普通任务与 OpenSpec 的依据；没有正式规格的新项目不要照抄无效占位符，不把基础设施例外当通用捷径。默认本地路径不要求创建远程 issue。启动、预览及由非作者独立验收的角色和先后别写反。用一处简洁示例，其他入口尽量引用或等长替换，不另写一套教程。
- 对齐同一首次路径：skills/teamsmith-init 已授权三处有同类缺漏才改；skills/teamsmith 的 SKILL.md 命令表、scripts/lib/cmd-project.sh、cmd-bootstrap.sh 的 OpenSpec 下一步、cmd-docs.sh 的 task 用法和建单后提示、common.sh 的未知任务建单提示只修相同的缺项或顺序。不改变命令执行、模板和校验，不动未相关段，不新增提问或检查。
- tests/smoke.sh 只删 10990 附近重复查 os-nodir.log 的后一条，保留首次严格检查和降级检查。不动 M29 等其他内容。按示例与文案、重复断言、报告分别小提交。沿用原静态命令及隐私要求，git diff --check b16625258 HEAD，追加报告点明实际位置和未验范围；不执行产品、测试、真实团队或模型，不碰环境和配置，2.2 不勾。交原人复核。

12-29 · D311、D318、D328。原实施者 dev2 在普通流程合入后接续本任务，**新分支从当前 dev 出发**，旧分支 task/P576-recommend-magic-context-apply 留在 68cc214cbcd6815c789b03d097f0beea0408fa9a 供逐段参考，不改写、不合入、不整份复制。两个分支各自改过 15 个相同文件，按当前实际内容处理，保留前案已经落地的流程选择、重读、诊断与通知规则。本段优先于下方旧轮次的定点范围。

读重新接受的 reviews/recommend-magic-context-proposal.md、reports/V267-dev.md、b21e6a106 的完整方案和已定稿正式规格，核实际 dev 与之相符。依文末原实施流程与静态检查限制，在 OWNERSHIP 原范围落实修订后的 1.1–1.3 和 2.1；按旧报告与退修记录逐段取舍。保留四态、两条首次路径、授权重建和来源差异的既有对照；注意启动模板缺失时的备用提示和 workflows 也要先核原文再确认，回答现行决定时重读最新依据。只替换现有测试，不加测试组或额外机制。原有证据不得算新版通过。新报告逐项说明相对现行基线的修改与保留，2.2 不勾、仍由非作者另验。不得运行套件、模型、团队、容器或更改配置、安装、实际收件、发布。旧候选提交后原席位已被其他任务复用，原任务分支与证据保留；本次为修订方案重新派单，按本任务交付小提交。

12-22 01:48 UTC · 只按 c73d8e94 修 PM 提示模板 24 行附近及实施报告。保留从历史找决定和约束后仍核项目记录的一般要求，当下核最新记录另起一句；不要把核实限制为只问现状时，不增加流程。原静态限制不变，SKILL、参考页、测试等不再改。无临时环境需求，保留分支和证据。

12-22 01:43 UTC · 2.1 指引退修。先读主检出 reviews/V253.md 01:43 及 design §3。真实 PM 能找回已移出输入的历史口头决定，但只在开场读过项目决定；文件之后已更新，回答现状前未重读而声称无变更。测试未误拦，现有笼统的 still check the project records 未能提醒当次重新取证。仅在本人 ff527329 分支将 skills/teamsmith/templates/pm-prompt.md.tmpl 和 skills/teamsmith/SKILL.md 两处原有指示精简改写：回答当前有效决定时，当次核实相关记录的最新内容，不能只靠先前读过的版本或历史检索；区分原来与现行，项目正式记录为准，未核实不声称没有变更。不是每次闲聊都读一遍，勿要求固定工具、固定文件、固定顺序，禁止出现测试情节、样本、答案、特殊关键词或按模型定制。尽量等长替换，不新增机制、流程或测试。不改其它产品文件、规格、测试或环境。必要超范围先报。只静态核同类文案、既有断言、git diff --check 与 git diff --cached --check，补本人报告，分步提交。不得启动测试、模型、会话、容器或改动收件。交原验证者另审。

12-20 18:34 UTC · d2d14ee3 仅退修合并通知的原文读取。六份指引中保留原有简短逐箱流程，明确指针按 see= 查原文；合并时只读 --detail 定位日志、核数量，实际读其中对应记录，缺原文不确认该箱。不能说 --detail 本身已展示原文或只核数字即可确认；后来看到的新消息须处理。先按当前实现修正，不改 CLI、测试或其他功能。本人报告和原静态限制不变。

12-20 18:27 UTC · 2.1 接手指引返修。读 git show 2a76bb6d:docs/team/reports/V253-verify.md 与 70fd3a3d 对照，核 design §3。原 98d409d3 之后只改接手指引：SKILL.md、PM 模板、memory 参考与 seed、workflows.md 的两处同类提示、common.sh 缺模板的开场文本及本人报告。统一先只读查看、核指针原文、按实际收件箱分别确认，不能暗示按发送者或单条确认，不要求一概全箱标读；未处理完不确认该箱。确认时输出也须检查后来消息，指针要读原文。保留 --detail 只读与分离确认，不承诺原命令能只确认上一次查看的内容。用简洁同义用语，不新增指令、配置或行为。收件实现由 P578 独立负责，勿碰。核相关现有断言有无矛盾，有则列证据，不顺手改测试。原静态限制不变：仅静读与 git diff --check、git diff --cached --check、bash -n skills/teamsmith/scripts/lib/common.sh，禁止测试、启动、真实收件或配置操作。小步提交并更新报告。

10:42 UTC · 第三轮只改 15a3e0fb 的 smoke.sh:9032、9037 两行和本人报告。见 git show 003055fe:docs/team/reports/V253-verify.md 末节。最终恢复复制失败或比较失败，已有断言记错后，以 exit 1 代替这两处 P576_CFG_OK=0；其余不动。原静态命令限制不变，严禁执行测试。报告给出两行实际差异和未运行范围。

10:35 UTC · V253 二轮仅剩测试：读 git show 265cfa4f:docs/team/reports/V253-verify.md 第二轮。只改 tests/smoke.sh 相关段及本人报告。用原有失败路径替换四态样例的只记错继续：先确认原件与成功备份一致，备份/逐态复制/改写/恢复或核对失败立即记录并停止依赖该样例的后续操作，不能让半份文件成为原件；不吞错误，不新建测试段。把 3084 普通重入命令的成功纳入原幂等判断。保持原静态检查限制，产品、指引、OpenSpec 和其他段不动。独立验收时另清外层覆盖。

10:22 UTC · V253 首轮未通过。在本人分支用 git show 3a2bcf09:docs/team/reports/V253-verify.md 读全文并对照主检出 reviews/V253.md。只修范围内指引、模板、相应测试和报告：CRITICAL 1、WARNING 1–4、四态备份/恢复和设置样例保护、SUGGESTION 1。落实先读原文再单独确认、准确日志路径、只做一次初次诊断；保留原有 Pi 要求和初始化页行数上限。测试用既有入口做最少调整，首次取证早于任何重入、核实际失败项，防其他失败误过；不新建检查段，不改已符合 D311 的产品行为。CRITICAL 2 即 2.2 是按计划待独立实测，不勾选、不代跑。保持原静态命令限制，逐项写明证据。

10:06 UTC · 依主检出 reviews/P576.md 对 7d1f735e 的复核修订新增测试及报告，保持原命令限制，保留首轮证据。只纠正直接相关的测试与证据问题；不得扩改其它测试段或引入新段。

先读 AGENTS、本人线程、OWNERSHIP、D226/295/311、reviews/recommend-magic-context-proposal.md（93b1020a 已 ACCEPTED）、V248 复审与 V251 报告。按同源 worker 页、openspec-apply-change 在本人工作树确认根、status、instructions apply，逐份阅读全部工件及相应现行条款。没有阶段页时按 references/openspec.md 对应做法。不在主检出编辑。

仅实施已审 tasks.md 1.1–1.3、2.1，按完成事实勾选，2.2 由非作者另验，未验项不得称通过。仅限 OWNERSHIP 指定文件的相应段；先做配置和诊断，再改指引及替换旧样例。与整包方案共用 README、migration、smoke 等，只动记忆和首次检查，不做全局安装或 OpenSpec 选择。复用原机制，不新建安装/开关/解析器，不增加测试段、关键词检查、无理由的容错。尤其注意旧项目四态、首次 bootstrap 的再次读取、真实诊断与提示不可混淆。使用设计 §1–§4 取舍，有必要超范围或改变既定行为先报 BLOCKED。

本阶段验收命令替代通用命令，仅 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" 的 list --json、status --change recommend-magic-context --json、instructions apply --change recommend-magic-context --json、validate recommend-magic-context --type change --strict --no-interactive；改过的 .sh 逐份 bash -n、git diff --check、暂存/基线范围及报告静态隐私检查。禁止运行产品、测试、真实会话、容器、共享锁、额外模型或安装，不碰实际配置、插件、待命、进程或现有项目。独立验收另派，不改正式规格，不对外发布。

每步小提交含 P576 与 Agent: dev2，只交 docs/team/reports/P576-dev2.md。给出实际命令、替换前后断言和未验范围、后续独立检查可复核的对应位置。不写私人路径或身份，不推送合并。
