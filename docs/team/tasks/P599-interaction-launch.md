---
id: P599
title: 独立对话的入口、首次选模和会话分离
agent: dev2
deps: P596,V268,V269
category: code
phase: apply
change: add-interaction-agent
specs: init-skill,pm-lifecycle,memory-and-deps
deltas: -
branch: task/P599-interaction-launch
---

12-30 19:21 UTC · **1.1 手输预览后又改了模型名，屏幕仍让人保存上一个值。** 原人原分支原会话，从 e7291fcc7400b3d17061004d57caa55ec8c53b8c 续，核本人工作树、HEAD、干净、AGENTS、主检出本段及 OWNERSHIP。沿 D341，10:57 指定的已审 design:52–54、tasks:7 和 memory-and-deps/spec.md:13。V272 在另一份固定源 2ce35aba7 实测，面板与本人提交一致，不动该源或现场。
- PM 对照手输真实终端：第一次 Enter 已预览 `vendor/typed:high`，光标左移后插入 x；one-14-edit-visible.txt:44 为 `vendor/typed:higxh`，:32–37 仍展示前者的范围，:40 新值仍是前者，:42 仍为 Enter 保存。此时没有按 Enter。本人源码 App.tsx:669–673,689–730 仅在当前输入与已预览的值一致时走保存，否则先校验；:2172–2206 的确认提示、状态和范围仍取旧记录。随后退格恢复原文，显示完整范围再确认仅写一次。问题是展示误导，不是已证明错写或越权。只按上述证据在本人树核源，不读现场。
- 只修 PM 手输的显示与当前输入、下一次实际操作不一致。改成不同值时不展示失效的新值、范围及保存提示，复用原继续操作；保留有效错误。只移光标、真正改回原文时仍按原规则，在本次有效范围显示后一次确认，不额外预检或多问。不要因隐藏旧画面而丢掉还原能力；保留防早到和迟到处理。中英文共用，不加说明、步骤或检查。只动 panel/src/App.tsx 的局部显示、原构建 panel.js、README.md 摘要和本人报告，写入、键位、其它设置、主列表及通用输出不动。若需越界即报。
- 按 10:57、18:18 既定构建、静态检查、名单和分笔提交，差异起点 e7291fcc7。源码有变才按原流程构建一次，不安装、不改锁或手改产物。报反例和正常确认的依据、摘要及待验项，不运行界面、产品、容器、套件或模型，不碰真实配置、他人工作树、0.5.2 或原证据。由原非作者另验。
- 19:24 UTC · **同轮另核一处 PM 设置提示，源码分笔。** V272 新窗只确认同模型资料范围，two-14-saved.txt:6,44 报“已保存PM模型 · 重新启动PM后生效 · team up --fresh-pm”；12-before、14-narrow-saved 与 17-after-stale 的模型和配置指纹始终相同，许可版本已变。不是实测运行中的 PM。核 App.tsx:687,1290、手输预览和两个入口的成功提示，依据原 panel/spec.md:1805–1808,2235，design:52–55 与 pm-model-scope.mjs:113–125,211–235。模型真正变化仍保留已有下次启动提示和命令，不得说已切换运行中的模型。仅在配置的 PM 模型明确没变、本次只确认或撤回资料范围时，准确指明保存或撤回的对象，不误导为须重启才采用新范围；不推断当前运行者或发送已发生。先核实反例，不涉及实际写入或授权语义。只追加 App.tsx 该处和必要的 src/strings/{zh,en,types}.ts 中英文短文案，不改通用设置、命令、状态读取或测试。若第一笔尚未构建则合用原构建一次，若已经开始，先报，不重复构建。
- 19:30 UTC · **行号更正。** 上条及 05d76e577 报告第 424 行所指 two-14-saved.txt 第 6 行是当前选中的模型，常驻重启提示实际为第 15 行，保存结果为第 44 行；one-27-saved.txt 英文对应第 14–15、43–44 行。原文保留，不改变修订范围。

12-30 18:53 UTC · **1.1 只处理手输改动后立即撤销时，新确认能认回旧输出的问题。** 原人、会话及分支从 21455bb92b88c78cb63028893c399f1928c51252 续。先核本人目录、分支、干净、AGENTS、主检出本段和 OWNERSHIP。读本人树 `git show ffb1930c27906e39f16dce1843f2c21c60dfdce6:docs/team/reports/V272-dev-bob.md` 第 920–929 行，依据仍是 D341、已审 design:52–54 与 tasks:7。第 911 行丢键已过源码复核，保留原结论，不重做窄窗或文案。
- 先核第 927 行前提在本版实际手输、输入分发和 Ink 的整屏分支能否成立。PM 核 App.tsx:513–519,669–673,2194–2206,2859–2875 虽换对象，main.tsx:95–107,946–957 仍在等待后取最后画面；Ink 7.1.1 ink.js:89–111,748–797 和 log-update.js:20–51 在中间变化没写出、文本和光标相同时可能不重写。若排除此例，交具体原始依据，不造修订。未证明出现越权或旧键重放。
- 若成立，只修 PM 确认与实际输出的对应关系：真改输再还原或真换项再回来，不拿变化前的输出或其迟到结果算作这一次；新范围实际完整写出后，新的正常确认能成功。同内容被合并未重写时不能变成一直无法保存。未移动、只移光标、原有效范围未变的刷新不丢确认。早到操作不补交，不加步骤、延时、全局重绘、留存画面历史或改变许可。若需扩大范围，先报证据与最小取舍。
- 限原 panel/src/{App.tsx,main.tsx} 的局部确认及写出接口、原 panel.js 与 README.md 摘要和本人报告，替换现有依据，不增加测试或检查组。按 18:18 既有清单及提交前后名单，差异从 21455bb92 起，只有源码改变才原构建一次，源码、构建、报告分笔。给出反例前后及正常确认仍可达的行号。仍不实测，不开程序、套件、容器或模型，不动其他工作树。

12-30 18:43 UTC · **1.1 定点退修：完整范围未变时，不能把用户刚按的确认丢掉。** 同人同会话同分支自 347e3a20edbffe6f2d0643837ccd0cd0bb3dcce6 续。先核本人工作树身份、干净、AGENTS、主检出本段、OWNERSHIP，读 `git show df7dca0fa4b8531499a907b3e59e05f1b5d4a3bd:docs/team/reports/V272-dev-bob.md` 904–918。沿已审 design:52–54、tasks:7，18:25 与 18:30 的正常显示、拒绝早到输入、窄窗动作已过静态复核，不重新设计、未实测。
- 只修第 911 行同一问题：列表首行已完整显示待确认的同模型资料范围，向上未移动却换掉已显示的选项，紧随的 Enter 被拒。核同一方案仅重绘、手输只移光标时的同类情形。只有实际展示仍有效且未发生实质变化时保留原确认依据。真切换、改输、取消、缩放、变更范围或显示位置不得借用旧结果；原本不完整或未写出、旧输出迟到均不得生效，早到输入不补交。不要靠多按一次、延时或另存历史画面解决。
- 限 panel/src/App.tsx 的原确认及选项处理，必要时才涉及 main.tsx 同一输出接口；沿用原构建及 README 摘要和本人报告。不改通用导航、其他菜单、窄窗布局、许可写入、依赖、测试或产品范围。替换现有处理，不加新检查组。按 18:18 静态检查、名单和原构建一次，起点换 347e3a20e，源码、产物、报告分笔。报告给出反例前后与真实变化仍失效的行号，分清静态与未验证。若不能在此范围解决即交回。不要运行界面、容器、测试或模型。

12-30 18:25 UTC · **退修 1.1：确认项目资料范围不得早于实际显示。** 原人原会话原分支从 a72efc153f1c69c3044d6af4abbb2389f1e81bb9 续，核本人目录、分支、干净、AGENTS、主检出本段和 OWNERSHIP。沿 10:57 的已审方案，重点 design:52–54、tasks:7；在本人树读 `git show f90d62c468cd5346ee753ae8021c13350c7aef0d:docs/team/reports/V272-dev-bob.md` 871–889。18:18 的动作提示改动和构建已收，独立复核并行，不重做或混改。上层菜单误改语言不等于授权出错，本次不修通用导航。
- 原验证人指出 App.tsx:659,1260,2176–2189,2839 把布局完成当作已经显示。PM 核本次锁定的 Ink 7.1.1：build/ink.js:193–237,617–653,793 的渲染、输出和清空等待分开；main.tsx:89–105 的转交在实际输出完成前就调用回调，且可能在写入报错后仍返回。先从本版实际调用核清两处的先后、错误与有效确认时点，若能排除报告所说前提则交具体源码反证，不为假设增加逻辑。
- 有该缺口时只替换 PM 列表/手输共用的“已显示”依据。只有该次完整范围已成功输出到本终端、仍是当前方案时，之后的确认动作才有效。此前的键或点击不延后自动提交；切项、取消、改输、尺寸变化与旧输出迟到不能把别的画面算成当前确认。区分布局、写入请求、实际写出，不能承诺人已读。正常选项一次、手输原步骤，保留写入方复核与未授权设置语义。不得靠延时、额外确认、关闭全局节流、控制台通用重写或测试专用逻辑。若现有路径不能可靠支持，在报告列明实证差距和最小取舍，暂停此项。
- 只授 skills/teamsmith/scripts/panel/src/{App.tsx,main.tsx} 的这一项及必要的局部类型，原构建 panel.js、README.md 摘要和本人报告。不得改依赖、其它操作、CLI、许可语义或验收原件。本次以更换旧判定为限，不加检查组。静态命令、分笔提交、构建与禁令按 18:18，差异起点 a72efc153；仅源码变更才执行一次原构建。分别交源码和产物摘要；报告说明怎样区分确认前的输入与显示后的新输入，未实测须明写。非作者另验。
- 18:30 UTC · **同轮另修 PM 选项底栏，不重启任务。** 见本人树 `git show 501a9ec4f6c1bb10d11b99d1f18692c247dadef7:docs/team/reports/V272-dev-bob.md` 891–902。a72efc153 正常宽度与处理中通过代码复核，不重改；但 29 列时原本可读的“保存”在唯一提示中消失，剩余文字仍可点击。仅追加 src/layout.ts 中 PM 选项底栏的布局：按实际列宽优先保留完整动作和相符点击区域，中英文相同原则，能放下时不改，不写死 29、不加提示行或恢复重复文字。不要改其它菜单、通用裁切或写入。与确认时机源码分笔，在本轮未构建时合用一次原构建；若已开始构建先短报，不重复启动。原检查与边界不变。

12-30 18:18 UTC · **仅修 PM 模型设置中会误导确认的两处提示。** 原人、会话、分支从 4df26aabc1918a3fe1146b92a295b59ffd78014c 续。先核本人树、分支与干净状态，读主检出本段、OWNERSHIP、AGENTS 的界面规则、本人线程。沿 10:57 指定的已审版本、D341 和原变更 1.1，不改产品决定。在本人树读 `git show 7510df3ffcb49a18928826029becae73456dcc95:docs/team/reports/V272-dev-bob.md` 855–869。现场组合 046a5786c 和本人 panel 树相同 db0af384a。PM 核原件：09-picker-scope.txt 第 8 行“Enter 保存 · Esc 取消”与第 38 行“Enter 打开”并存，39–44 为本次授权；实际一次 Enter 即确认保存。10-picker-confirm.txt:44 为“发送中…”，实际是本地设置，未向模型发消息。App.tsx:1254–1286,2884 与 layout.ts:2130,2564 供定位。
- 限 PM 设置的中英文动作和忙时措辞。实际保存选项与进入手输的含义分别和按键、点击一致，不能误导用户以为只打开；预览或保存不要显示成正在发消息。优先复用已有文字或删除重复提示，保留原按键、可点击区域、明确的保存提示、资料范围与时机。核手输而非只改列表。不改输入处理、写入/确认/许可规则、普通消息、其它菜单或快速连按问题；不加说明、步骤、限制或检查。只改 skills/teamsmith/scripts/panel/ 下 src/{App.tsx,layout.ts,strings/{zh,en,types}.ts} 中必要处、原构建的 panel.js 与原 README.md 摘要、本人报告。越界先报。
- 只按 10:57 既有依赖与构建方式，先核路径、锁、版本，team_bg_run 一次原 build.sh，回执再收；不得安装、改锁、手改产物。核 `git diff --check 4df26aabc HEAD`、原名单检查、提交前后文件清单；源码、产物、报告分笔，报告提交前后各扫一次。交固定提交、实际构建与摘要、各受影响显示及尚未实测项，原验证人另验。不得运行产品/套件/模型、读真实设置或验收目录、动其它工作树、0.5.2、合并、推送。

12-30 17:13 UTC · **只修 6i 的局部故障样本被误认作全套通用命令依赖。** 原人、工作树、会话与分支从 2e11492d5e4c80586d6420978d42c278599e9ecb 续。先核本人树干净、主检出本段及 OWNERSHIP。合成组合 4c6941606 与本人 smoke.sh 同一文件 1ca76b5a5；原人独立运行 936/1，读 `git show f0b3c6a8a8d5abd5ae7f455e1669559f96eca32b:docs/team/reports/V272-dev-bob.md` 697–730。任务依据与验收原意仍为本人 06:56 指定的 D340、方案 tasks:33。生产代码不动。
- 只动 skills/teamsmith/tests/ 下 smoke.sh 6i 的原失败注入样本（7091–7101），必要时把这一个现有样本原样移出到 tests/ 下专用短脚本并仅把该依赖登记在 section-paths.tsv 的 6i 行。可参照 smoke.sh:4136,4205。按原路径只对该子进程生效，保留实际命令报错、空行、三种启动、旧记录、停窗与所有断言。不得改检测器、加例外、防检查的拼写技巧或让所有段依赖 6i；不加测试、检查或新的判定，不碰 0.5.2。修改若超范围则只报告。
- 仅允许在本人工作树以相同命令在修前、修后各做一次只读静态扫描 `env -i PATH=/usr/local/bin:/usr/bin:/bin HOME=/nonexistent TMPDIR=/var/tmp LANG=C.UTF-8 bash skills/teamsmith/tests/section-select.sh --self-sufficient`，保存两次完整输出、退出码和失败名/数量到本人新建的 `mktemp -d -p /var/tmp p599-6i.XXXXXXXX`，不要读其它运行目录。对变更 shell 文件做 bash -n，另做 git diff --check 2e11492d5 HEAD、本人报告和原名单检查（提交前后均做），交静态前后差异、命令和原件位置。不执行选段、产品、会话、容器或模型；不做独立验收。测试/清单一笔、报告另笔，通知 PM 保留原件，原验证人另行实测。

12-30 11:55 UTC · **只对齐一条状态文案。** 原工作树、会话、分支从 c8303465a 续。PM 对照 P600 的 9467dcbc1 中 E:152–158、Q:186–208,270,566–582，问题已送达 PM，未发的是查证请求。L 即 scripts/chat-launch.mjs:121 中仅把“问题未发送。”换成“PM 未向模型发送查证请求。”，与 dev3 一致，不改变判断、显示时点或其它内容。命令及限制同 11:49，差异起点 c8303465a，产品单独提交；本人报告只补本次差异和静态结果，不重复旧检查。

12-30 11:49 UTC · **只修原窗普通输入与自动回告相撞。** 原任务、分支和会话自 3b81aaeb4cc5034ec1aa8b21a55fc15356b0b85f 续。先核本人目录、干净状态、主检出本段和 OWNERSHIP；在本人树读 `git show b911bbff98769edeb2cfecb5ff171f5d113bb163:docs/team/reports/V272-dev-bob.md` 第 578–599 行及 10:57 指定方案。两项设置源码复核已过，不再改或重测。仅原 scripts/chat-launch.mjs 输入、提示与输出衔接，及本人报告。用 8141f6961 作对应问答版本，不切目录或合并。

- 针对 599：普通输入提交到 Pi 起、明确处理完成前均不可插入自动答复。对照连续输入、已有长操作中提交、未启动模型轮的输入、失败、退出及启动前。按真实 RPC 事件证明哪一次已结束，不能按时间、任一响应或旧轮结束推断全部空闲。不改变草稿、手动查看或普通输入去向。
- 对 589 与 dev3 先对齐如何在原窗暂缓解除后只继续原题原次显示。单次通知，不重复投递给 Pi 或模型；不排正文，不循环空转、不让过期旧答阻新答。只在写前已证未输出才可自动继续，结果未知不重放。优先沿用原状态变化和现有交接；明确忙时如何拒绝交出并在恢复时重核。给 dev3 固定接口与提交。本人报告列对应行、反例、真实输出尚待验证点。
- 此轮仅 `git diff --check 3b81aaeb4 HEAD`、`node --check skills/teamsmith/scripts/chat-launch.mjs`、原名单和交付纪律。原例由 dev3 负责，与之交接，不另加测试组。限制同 11:32，勿执行产品、Pi、测试、服务、容器或改设置，别碰 0.5.2。跨范围只停相关点并报告。

12-30 11:32 UTC · **退修设置两项，接原窗自动显示。** 仅原人、分支、会话，起点 f04f525c29a2d34f918bbd1b361a3fd44abcb25f。先核自己目录、状态、主检出本段和 OWNERSHIP，设计和规格读 10:57 指定对象；在本人树 `git show 4c8a0993f4eb9254165e44b575d03717fd84ee84:docs/team/reports/V272-dev-bob.md` 518–521、545–576。只改 10:57 中涉及以下内容的文件，不动控制台源或产物、普通启动、诊断、其他授权或问答端。设置和原窗分别交，不相互等。先通知 dev3 对接方式。

1. V272:553–554 逐条修。撤回以真实适用对象为准，不可因同模型省略推理档与明写两种形式保留旧许可；对照真正的另一个模型仍在用且许可未撤回。命令行在原操作中将唯一一次确认与当时完整方案核对，不能先预览窄方案、同版用宽方案写入。覆盖首次与更换共用入口，不能要求用户再确认、手输标识或提供文件。保持预览不写。按原例替换正反对照，旧页面、手动迁移、仅设置模型不授权的原判据保留。与 dev3 交接实际写入格式，勿按旧样本放宽读取。
2. V272:519–521 与 dev3 协作：你只改 scripts/chat-launch.mjs 原窗一侧。沿用 /answers 同一同步显示路径。接到原交互会话必要的无正文提示后空闲自动显示该题有效答复，不需要用户另输命令；忙时只排引用，临显示前再核。只交 dev3 的 readAnswers 原接口及可选 {id,attempt}，确认需与输出结果和原尝试相符。不要把未核状态、编号或内部消息显示给人，不动草稿，不把写入称已读。区分明确未保存与无法确认，文字简短。不可把正文另送模型或把提示当实收。涉及产品取舍另报。
3. 静态检查、提交及禁止项同 10:57，差异起点改 f04f525c2。本轮不构建、不运行产品、套件或模型，不改在用配置、不联网。分笔交接新增提交及待实测点。仅在原工作树操作，不触碰 0.5.2。

12-30 10:57 UTC · **恢复 1.1，仅实现已审 PM 设置决定和原窗首次查看对接。** 起点 467190e494e6e1e2a94f0a7a208b7ca6342c701a。原人、原分支、原会话；先核本人目录、HEAD 和干净状态，读主检出本段、AGENTS、本人线程、OWNERSHIP。本人分支的旧方案不作准。用本人树 `git show 14bc6828a439c4d32d8f5405c441bded2598468f:<path>` 读 D339–341、reviews/add-interaction-agent-proposal.md:150 起、reports/V272-dev-bob.md:439–456,472–506（前三处在 docs/team）及 openspec/changes/add-interaction-agent 全部工件和对应正式规格；核 `git rev-parse 14bc6828a:openspec/changes/add-interaction-agent` 为 8de4b3e3d93a92202b4fcec742712c19f514cef4。只读固定 Git 对象，不切基、不合入对端或 dev。P605 方案与合入版均已接受。本轮只交代码与原例调整，不在此环境实际应用设置或发送资料。

- 按 design:52–55,72–75,87，tasks:7,41–42 及 init-skill、memory-and-deps。先让建队和改选沿用同一份决定与版本。你负责设置端及供 PM 使用的同源只读接口，先把接口、限制变更/失效判断与固定提交交 dev3 和 PM。对方从 85b16c629 续，负责问答端实际判断；不另造权限表。原窗 `/answers` 的首次输出与 dev3 交接：对方负责 Q 的资格和内容，你只接启动侧实际显示时点，不能先显示再确认；共核已交历史与尚未交出。
- 分笔处理命令行、原控制台选择/手输、建队预览与原有说明。以 V272:445–447,476–478 的正反例核提交的是哪一版、同模型缩小范围与迟交、读回失败和自动迁移。原操作内展示、确认，不增加问题、菜单、步骤或控制台设置行；遵守 AGENTS 界面文案。没有明确依据时不能从模型名、配置写入或私聊许可补出范围。保持原直接 PM 与交互模型选择不变。
- **本轮 Boundaries 取代早前暂停，仅以下路径。** skills/teamsmith/ 下 scripts/lib/{cmd-config,cmd-project,cmd-bootstrap}.sh，必要时同源 scripts/pm-model-scope.mjs 作该决定的共用读写（非新服务），scripts/chat-launch.mjs 仅接原窗输出。scripts/panel/src/{App.tsx,main.tsx,project-settings.ts,types.ts,strings/{zh,en,types}.ts} 仅 PM 设置动作，原构建生成的 scripts/panel/panel.js 与对应 README.md 摘要。references/config.md、skills/teamsmith-init/{SKILL.md,templates/bootstrap-prompt.md.tmpl} 和 skills/teamsmith-config/SKILL.md 仅本段，保留规划/记忆文字。原 tests/{config-cli,task-model-routing}.sh、tests/lib/model-routing-{roles,expansion,boundary}.sh 中相关样本和本人报告。用原 A 组同位置替换，不加组；原模型写入无法证明展示或授权版本，不能为简化自测跳过二者。其余路径先报。
- `git diff --check 467190e49 HEAD`、改动的 shell 各 `bash -n`、mjs 各 `node --check`。控制台有改动只用已有依赖，先核本工作树、锁及依赖版本，`team_bg_run` 启动一次 `bash skills/teamsmith/scripts/panel/build.sh` 后结束回合；收到完成通知才收取，报实际输出摘要，禁止安装、换锁或手改产物。按文末提交和名单纪律，产品、对照、说明与本人报告分笔提交，交接用固定 SHA，完成一处即报，勿等对端才交另一处。无关改动不带入。当前只做所列静态检查，不运行产品、套件、容器、Pi、联网、模型或真实项目，不读用户配置、凭据、会话或进程环境。非作者另做实测；原有结果仅复用于未受影响部分。不得操作在用服务、0.5.2、其他工作树、规格或进度，不推送。需扩大范围时停受影响部分，报告 BLOCKED: 和具体依据，不改成全停或放宽条件。

12-30 07:21 UTC · 按你 07:20 的同步交接，与 dev3 对齐 close(ctx?)。只在 session_tree 传变更后上下文，旧代尚有效时核身份并关闭，只有仍符合原条件、关闭成功且同会话才能重新接题，先使旧持有资格无效再创建新的问答身份。已关闭或不能确认时不能借事件重新启用，原回复所有权不变。先交入口及固定提交，不等模型部分。

12-30 07:19 UTC · **本地收发复核退修第 2 项，另接一条状态。** 原人原会话原分支从 556ade02f00ddae915eaa054b64b193737f7710c 续。先读主检出本任务与 OWNERSHIP；在本人工作树读固定对象 `git show 3c72f39bc:docs/team/reports/V272-dev-bob.md` 第 340–374 行、`git show b770972db:openspec/changes/add-interaction-agent/design.md` 第 63–83 行。对端用固定对象，禁止进入他人目录或改写别的分支。 配对版本 375a82548，dev3 的 E 在 8fc118578。仅改 R（team-reply.ts）问答接入和 chat-launch.mjs 原状态列表及本人报告。D340 及普通回复逻辑、启动参数不再动。

- PM 在同一会话用 /tree 换对话分支且模型、来源和授权均未变，不会收到新的 session_start。与 dev3 协调：你负责会话事件、原回复持有者及撤销和重新接入，dev3 负责 E/Q 的身份与旧尝试规则。撤销旧尝试，核实资格后能接全新题，切回也能接；不得让旧代继续收到题、重发旧题或叠加处理，不能用模型变更、切项目等不合格路径恢复。别以普通回复重启或改 Pi 代替。先交对端准确接口与职责，通知 PM；需要跨文件时先报。
- 接收“问题已排队。”一条状态，与 dev3 核对；不改无题、离线与 /answers 行为。原 S25d 归 dev3，你向其交可区分本次事件的最小对照；不为样本新增产品接口。若原样本不能覆盖真实事件，明示缺口待独立真实 Pi 对照。
- 按 06:56 与文末纪律分笔，仅查改过的 mjs、TS 语法、`git diff --check 556ade02f HEAD`、名单与提交。禁运行产品、测试、Pi、模型或容器；不扩大权限，不改测试、配置、正式规格或其他项目。报告只追加新事实，给固定提交和后续实测位置。

12-30 07:03 UTC · P600 对应首笔 `4b83efff233c02f709b2191359e94ebaf1c3a622`，具名接口见 E:151–194。补交接仅 `skills/teamsmith/scripts/chat-launch.mjs` 的 exchangeStatuses（原 119–124）：和 dev3 统一把“已连接 PM，仅可查询项目事实。”替换为“已连接 PM。”，另让“PM 已收题，尚未查证。”在该题确已接收但不能查证时可见。仅在原展示机制接这两句，不改授权等行为，不给未知收件宣称已收。对改动文件用 node --check；实际接收状态由 P600 负责。你发现的 cmd-watch.sh:430–440 启动覆盖失败退出码另记，不在 D340 内，勿改。本版 6i 实际启动的检查须非 FAST，另由非实施者安排。

12-30 06:59 UTC · PM 核对 `528bf0027:skills/teamsmith/scripts/lib/cmd-watch.sh` 415、427，额外交回这两处失败提示。不得再建议到原窗口运行或在没有证据时称已保存日志，能由下层准确提示时不要重复；不改其他行为或启动条件，按下段检查。P600 接口原话见主检出 `docs/team/inbox/pm.md:4167` 仅该行。具名 startPMQuestions 用法及撤销条件按该约定，先核现有时序，不能确认的连接不宣称可用。确认收到请通知 PM。

12-30 06:56 UTC · **P603 已合入并通过两位原审阅人复核。按 D339、D340 恢复 1.1 的接线和诊断实施**。从 528bf0027562e102d58714803d0680032b8ff4f3 续。本人的原分支原会话，不拉入或改写别的分支。先读主检出最新 OWNERSHIP、本人任务书；本人分支上的旧方案不作准，只在本人目录读取已合入固定版本、原审查和同行固定 Git 对象：
```bash
export TMPDIR=/var/tmp GIT_OPTIONAL_LOCKS=0
p=b770972db1f067ce6636d7160d44f5f5a721ffa9
git rev-parse HEAD "$p:openspec/changes/add-interaction-agent"  # 方案 b1bf7f83e578feaf92207aa1bf66329ae76acd1a
git show "$p:docs/team/DECISIONS.md" | tail -14
git show "$p:docs/team/reviews/add-interaction-agent-proposal.md" | tail -16
git diff 242e36766 "$p" -- openspec/changes/add-interaction-agent
```

- 单独修问答入口，对照 design:45–47,70、V272 报告 :242–289、`git show 780ec0f95:skills/teamsmith/extension/team-chat-exchange.ts`。由你负责 common.sh 默认参数和 team-reply.ts，撤销 B 的额外 PM 启动参数与问答专用豁免；普通逐条发布与普通启动比较不变。P600 本人负责问答模块具名入口与接题条件，先与 dev3 明确最小接口、调用时点与退场条件，给 PM 固定提交。不要以载入成功或回复登记代替实际身份，问答不可用不得破坏普通回复。对端尚未就绪时先做诊断，不猜接口或阻塞另一项。
- 另笔处理 D340，按 design:87–93、tasks:7–9,33、agent-adapters 增量及 V271 报告 :149–175。只动 `skills/teamsmith/scripts/lib/common.sh` 的两处诊断及必要的原错误传递与提示；同步 `references/{agent-adapters,config,troubleshooting}.md` 对应的旧排障说明。正常退出、失败退出、未确认或发布失败的路径分清。不得重放原项目命令、改在用文件或删旧日志。只换 tests/smoke.sh 原 6i 同一处依赖整屏的断言及样本，用能区分新旧结果的对照；保留原启动命令逐字比较、原失败处置及实际错误，不能增加一段检查。原 S25d 由 P600 维护，必要输入直接交接。
- 此轮只许上述路径和本人报告。按末段纪律分接线、诊断、文档、同组样本、报告提交；先交不依赖对端的部分。不改 Pi、普通回复引擎、交互权限、模型设置、进度或正式规格。不执行 A/B、产品、真实模型、容器或排障重现。仅做 `git diff --check 528bf0027 HEAD`、分别对变动的 shell 文件 `bash -n`、按 20:14 的 syntax_only 检查修改后的 team-reply.ts 和原提交/名单检查，原证据不重跑。受限缺口或跨文件需要先报 PM。

12-30 05:39 UTC · **只读核对启动诊断的最小改动范围**。用户 D338 选 B，P602 已经 V272 复审和 PM 接受，P600 并行恢复。保持原人原分支 3068272d8abacaae0a330c5639299c7eda630d67，**只追加本人报告**。本次不重复 20:26 已确认的 Pi 事件和历史复用路径。以 `git show 242e36766:docs/team/reviews/add-interaction-agent-proposal.md` 末段、该版 D338、design:55,63–67、tasks:38–39、V272 报告:157–179 为准。允许必要内容出现在原 PM 对话、该窗口和获准的后续请求；不允许进入共享诊断，不假定已发生泄露。

本轮只答一个未决问题：能否在不丢失原启动失败证据的前提下，把**启动故障输出**与**已经进入对话之后的窗口内容**分开？对照本人分支 common.sh:4224–4313,4443–4449,4553–4601、agent-adapters 正式规格:82–84,130–136、现有失败检查、实际调用者；分别核实正常退出、开始对话后异常退出、启动未完成即失败、续开会话出现旧内容、元数据公布失败时的窗口复抓。检查现有可核实的区分依据，而非按时间或文字猜测。指出是否必须改通用行为、影响哪几处、如何保留失败输出及最小可验证差异，优先复用现有机制。可有针对性地给出一处否定例，不重列旧风险，不另造流程。遇到需扩大改动范围时报给 PM，不动代码和正式规格、不碰真实窗口、会话、配置、模型或部署，不执行产品、容器或套件。保留已验 98/266，按本文原有的报告提交前后名单检查及 git diff --check，只在本人分支提交报告。

按 D333、D336、D337 做已审的 tasks.md 1.1，不是再做方案。先读 AGENTS、本人线程、主检出 OWNERSHIP、reviews/add-interaction-agent-proposal.md 最终 ACCEPTED、reports/P594-dev.md 的实际入口与分工。本人任务分支按同源 worker 和 opsx-apply 核目录、状态、指令、所有工件及对应正式规格。开发起点应含 fa6853eb9，交互提案树 b049288667e3d73b0c8de66989c8abade8f3d147；启动工作以 design §1–2、Migration 和 1.1 为准，四项取舍按 D336。先交独立选模和设置的可核小提交，不等待规划指引验收。再做启动、当次身份和连接所需的接线、入口说明、替换用例，逐步提交。把 1.2 需复用的最小接口、文件和实际提交尽早一次告知 PM，别等全组交付；不另建一套会话或消息系统。

12-29 20:25 UTC · V271 已核 R2 的取消路径，**只补 R1 剩余差异**。20:23 仅查 C1 不写代码的限制仍适用于 C1；先把该分析单独交完再做本项。根据验证人员 20:23 原始通知和 PM 核读的 3842e8ed4 `scripts/chat-launch.mjs:42–101,175–180,231–237,264–271`，完整问题已写而最初的答复写到半行时，尚没有把新会话确认为可续，但 `damaged` 不走 `unfinished`；首次只留半行、无旧对话时也可能反复报身份错。不要按中断落在哪一行逐个补例外。按已确认的可续记录与未确认的新开分开判断：新开未成功不能挡住此前有效的可续对话，已确认的历史损坏/缺失不能改选另一份，身份冲突仍停止。不存在先前历史、只有可确认的首次写入残片时，明确告知未完成且不发送残片；旧记录不明或有其他历史时不假设首次、不自动发起新会话。保留原文件，不修不删。

从 e9e3518f3 产品原文继续，只许 `skills/teamsmith/scripts/chat-launch.mjs` 和原 A 中的 `tests/{task-model-routing.sh,lib/model-routing-roles.sh}` 及本人报告。沿用同一组断言，纳入完整问题后半条答复、首次无可续历史的区别；不用新测试段。只做 20:11 对应静态检查与名单检查，差异基准 e9e3518f3。代码、原用例、报告分交，原件保留。配置 98 项由非作者已验，不再跑；启动检查交回同一验证人。不要顺带改其他问题、许可、问答或关键回复。

12-29 20:23 UTC · 启动 e9e3518f3 已交 V271；**此后不改代码，只追加本人报告**。按 [V272 第二轮](../reports/V272-dev-bob.md#L89) d9038cf5c:89–97 核对 C1，给 PM 可以采取的最小修正或须另议的边界。限 1.2 原来向你移交的内部答复与普通回复配合，读本分支 e9e3518f3 与 `git show 3b4e0ab2e:skills/teamsmith/extension/team-chat-exchange.ts` 及同版 scripts/chat-exchange.mjs。C2/C3 由 dev3 办，不改对方代码。

区分三者：私人谈话和无关理由不得到 PM；允许 PM 了解的事实问题与返回答复有定向用途；PM 本来就能读取的项目资料不当然是私话。对照 design:52–66、memory-and-deps 私人材料和 key-replies 正式规定，按实际 Pi 1.12.0 消息次序，逐处确认内部参数、查证结果、答复在哪些普通请求和可见位置会出现。追至工具实际执行、普通回复、保存、续开及整理；重点看 agent-session.js:857–876,989–1002,1041–1058 以及 agent-loop.js：修改结束消息可能同时影响实际工具执行，不能把替换过的内容当成仍会正确执行。报告具体事实、对已有约定的影响和最小可核做法；不默认任何复用都等于已泄露，也不放过原件或内部往来进入普通输出的可行路径。

只考虑已有定向机制，不允许修改 Pi、重写普通上下文、另起 PM、增加服务、改普通关键回复规则、删改历史或扩大模型许可；若不能在该范围内可靠做到，明确说明缺口，先不实现。只读公开程序代码，不读真实会话、凭据和模型设置，不运行产品、模型、容器或测试。原报告保留，只交本人报告增量，按下文提交及前后名单检查。给出可供 dev3 对接的具体限制或没有必要对接的依据。

12-29 20:14 UTC · D332 补充更正。20:12 命令在 Node 24.22.1 两份输入均报 Cannot use import statement outside a module，不再重复。按执行人建议，同一 Node 只在内存中去除类型、按 ES 模块检查语法，保留所有原件及两次错误，不运行被检文件、不改产品。此项仅为语法证据，不挡 R1、R2；若仍失败记录未验，不再尝试其他命令。
```bash
set -eo pipefail
syntax_only() {
  node -e "process.stdout.write(require('node:module').stripTypeScriptTypes(require('node:fs').readFileSync(0,'utf8')))" | node --check --input-type=module
}
git show 855590176:skills/teamsmith/extension/team-reply.ts | syntax_only
git show e7d23c2e0:skills/teamsmith/extension/team-reply.ts | syntax_only
```

12-29 20:12 UTC · D332 定点勘误。下文 20:07 的 `node --check skills/teamsmith/extension/team-reply.ts` 在该环境按 JavaScript 解析，原第 2 行就是 TypeScript 类型导入。原失败记录保留，不改类型。本处语法检查改用同一 Node 的 TS 模块输入，仅对原文件和当前修改各一次；禁止运行文件，其他已过检查不重复。
```bash
set -o pipefail
git show 855590176:skills/teamsmith/extension/team-reply.ts | node --check --input-type=module-typescript
node --check --input-type=module-typescript < skills/teamsmith/extension/team-reply.ts
```

12-29 20:11 UTC · [V271 续审](../reports/V271-verify.md) d1327299bca5671cb1ad6227a37fcad4198f7ed5:55–81 只退 R1、R2。原人原分支原会话，先把进行中的 20:07 F6 独立提交或写明阻碍，再接以下两处，不互相等待。对端本次配合点只读 `git show f5903e0f5ca2c1f86f42bf7b612c45d23c22c16d:skills/teamsmith/extension/team-chat-exchange.ts`，不用浮动分支。72bdfc528、855590176、原 A 和两份独立检出均保留，别重复改首轮已修项目。

- R1 对照 chat-launch.mjs 的启动选择、替换旧记录、正常及中断退出所有位置。只有新开后确有可续内容才能替换原有历史；残缺文件、只写到文件头不能顶掉已证可续记录。保留未写成的原件，不修不删，不按时间找别的文件。必须能说明选用哪份历史；身份、许可不匹配或已确认的历史缺失损坏仍须告知，不静默换会话、不发送残片。复用同一次 A 对照，不增段、保留真正历史丢失的断言。原替身只覆盖完整文件或无文件，不能区分首次写入被打断。
- R2 对照 Pi 1.12.0 的 agent-session.js:1621–1629,2396–2399,2711–2769 和 compaction.js:466–490,516–535。只在独立对话扩展复用现有授权核实，不能证明本次身份和范围时通过 Pi 已有回调明确取消这次整理，不能仅抛错或依赖普通请求检查。许可有效时保留 Pi 正常整理，不自行生成摘要、不全局关闭、不动 PM 或用户设置。顺查同入口携带旧内容的实际发送路径：缓存刷新参照 cache-warmer.js:147–184 和 pi-ai/cache-warming.js:48，尚无证据表明一定绕过原检查；仅按实能触发的差异处理，不能预设外发，不改 Pi 或通用权限。

这一步只交 skills/teamsmith/{scripts/chat-launch.mjs,extension/team-chat-launch.ts,tests/task-model-routing.sh,tests/lib/model-routing-roles.sh} 的对应修改和本人报告。R1/R2 按问题分别提交，测试与报告另交，原指引的静态命令、名单检查和提交规则照旧；核 `git diff --check 855590176 HEAD`，列举实际改动、未验和复核点。先不跑 A、Pi 或真实模型，具体行为一次在后续独立固定版核。不勾进度、不改普通问答、说明和其他模块。

12-29 20:07 UTC · V272 F6：原窗补查代码已分别交 855590176 和 09a82a193，后者 `git show 09a82a193:skills/teamsmith/scripts/chat-exchange.mjs` 可对照 readAnswers；留合成后实测。你从 855590176637b0cdbf3842a3248806188cc02d5e 继续，**仅接内置 PM 识别本次定向问答的配合点**。只交 skills/teamsmith/extension/team-reply.ts 的定向接入和本人报告，不改任何其他路径。依据 design §2–3、memory-and-deps 的私人内容、pm-lifecycle:246–267 和 key-replies:156–160,209–217,257–283。普通 PM 的关键回复识别、正文、清除标记、资格、保存和恢复保持原义。不是新发布规则。V271 续审不含本次，另行独立核验。

先对读 team-reply.ts:97–104、reply-capture.mjs:390–420 和 Pi 1.12 的 event-bus、message_start、context、message_end。若无法可靠分清或需变更普通发布规则，只报告反例和缺口，**不改普通规则**。边界：团队内部定向问答不是给用户的普通关键回复。不能用整轮开关或按文字判断。原产品只认消息及标记，不能辨别同一活动内另一入口的内部答复；沿用现有解析器和现有用例，不增加检查段、第二套解析或写入机制。

与 dev3 已定的配合：同一进程 pi.events 的 teamsmith.chat.protect，只交 {sessionId, attempt, accept}，不含正文。收发端在每次已核实的单一定向请求提供正文前申请，你这边仅当前有效 PM 会话本人、确有本次 team-chat-exchange 发给 pm 的专用通知且本次 attempt 对应、无混入普通输入时同步 accept()。通知是 message_start 实际出现的，不从旧历史、活动范围、邻近时间或下一条文本猜。每次只作用于该请求的一条对应助手消息，不为它暂存或发布，仍按原解析器清标记，不改其他消息。工具往返或重试后逐次重核；直接用户消息、其他通知、失败/取消、切换会话/分支、重载及结束不得遗留误伤下一条的状态。无对端、无 proof 或不能配对就不接受；未采用项目、旧版本、其他角色、已有普通待发记录均不受影响。若需最小改约，提交前先告知 PM 和证据，别擅改协议。不得要求读用户配置、真实会话或凭据。

只做 `git diff --check 855590176`、`node --check skills/teamsmith/extension/team-reply.ts` 及下文提交和名单检查；不跑行为、模型、套件、不勾进度。产品与报告分提交。报告注明何处能阻止误收、何处待核，普通 A、内部答复、普通 C 同活动时 A/C 能独立保存的对照留给非作者，不以静态审阅代替。

12-29 20:03 UTC · 72bdfc528 的 V271 修订已固定独立副本，原审阅人另核。可在其后单独提交 V272 F5 原窗找回接线。只动 scripts/chat-launch.mjs 和本任务报告；不要顺带改启动授权、收发、已交样本或共用说明。对端现有物理目录对照 e320b3e829e397d0c0c3f081d075c8741feca66f，`git show` 只读；下列为和 dev3 的交接，不表示对端已完成。W2 现有真实路径、选择和会话证明先沿用，若对方需更多值先报缺口。

- 只在已核本次会话、启用同源问答时，本地 `/answers` 用对端同源 scripts/chat-exchange.mjs 的同步 `readAnswers(proof)` 取 `{text, confirm}`。仅显示用户可读答复，不打印内部原件。输出完成后才调用该次 `confirm()`，失败保留待查，不算已读；状态、普通助手回答或工具返回一概不作为本次找回证明。不论是否就绪或已连接，这个操作都不送进 Pi 或模型。不抢输入、不覆盖草稿，不要求用户写编号。仅为补查，正常问答仍应直接返回。无模块仍能独立讨论。
- 现有状态键另接受「PM 已答复，输入 /answers 查看。」「问答来源已变，原记录待核。」「问答记录不可用，请核对后重新打开。」；未完成取回接口前不假报可用。其余按 19:40 静态检查，差异基准 72bdfc528；只交本侧，报告注明合成后待核，暂不实测、不勾进度、不改关键回复。

12-29 19:59 UTC · 问答接口交接。先独立交完原 V271 退修报告、固定提交，不等问答、不把 V272 混入本次交付。另只读主检出 [V272](../reports/V272-dev-bob.md) 9fe4a5bf:23–35，F2 已将物理路径交给 dev3。F5、F6、W2 在启动端只核现有状态显示、实际输出、问答来源/权限边界；与 dev3 对接事项请一次通知 PM，先不为尚未固定的对端新增改动。后续如需启动侧改动另按固定接口交接，不改普通 PM、关键回复或通用收件。

12-29 19:48 UTC · W2 按 design §2 和 D336 原范围：明确本次授权的是用户选定的 Pi 服务配置、完整模型及发送内容，区分含不含历史。不能把配置名说成已核实的最终网络地址，也不能靠模型名相同推断已授权。能核实的服务与选项不符或许可范围不清，不能发送。现有 Pi 接口下不能核的实际去向记为待实测，不能声称已通过；不绕开 Pi 查认证、不增加自有服务或解释器。实际验收仅在隔离且只通获准本地服务的测试环境另行核实。本次不授权真实运行。F1 沿用已交接的本次身份，单独判断可续历史，不要求问答作者改接口。W1 普查先留独立核对，不改通用逻辑。

12-29 19:46 UTC · 首轮退修。继续同分支、同会话，把正在做的启动接线独立提交后，按主检出 [V271 首轮原报告](../reports/V271-verify.md) 549df351c:21–31 依次核 F1–F5、W1–W3。替代 19:40 的三文件限制，只重新交回 OWNERSHIP 明列的启动范围、三处入口说明及 tasks.md 1.1 的进度；先撤 1.1 勾选，未解决或待核不勾。不要改 1.2、问答作者文件、普通项目行为或规格。旧检查原件保留，不重写此前结论。

- F1–F3：修原报告的反例。Pi 启动就绪与确有可续历史分开，不能让未发言的首次或新会话顶掉有效历史，也不能把丢失的真实历史当首次；不写假对话。兼顾 P600 的本次身份，若需交接立刻报固定接口，别让对端拿旧历史当本次身份。F2 已在接线，只核一次。按 Pi 实际完整 ID 及有效思考档核 F3，不用第一个冒号推断。
- F4–F5：预览、取消不改状态，但真正启动前不能跳过项目身份检查或既有许可。按 design §2、正式 memory-and-deps:130–144,332–339 用原来的 `team config set` 命令入口保存（含原配置指纹、来源、授权与读回），不赋予 chat 直接写配置的例外。已知不能续开时应在改设置前指出；不以一次报错为下一次选模成功的前提。保存与启动结果分开，审计失败仍按原规格报告。
- W1–W3：核私有目录实际位置后再建目录，正常指向正确位置的链接不能一概拒绝。只读分析现有诊断，不改普查、清理或其他角色。按已有 Pi 公开接口核许可对应服务、拒绝前不发送、启动未就绪可退出、首用命令可按实际来源运行。不得读用户设置或凭据，不猜实际去向；需要改变 Pi、普查或权限边界就列明缺口交 PM，不自行扩范围。
- 小步分开提交。修改原 A 样本以覆盖受影响反例，保留旧行为断言与原检查名，不增加段。按下文静态命令逐项检查，暂不跑 A、实际 Pi、模型或其他行为测试。报告逐项列位置、能否举证、未验和交接；原审阅人另核。P600 问答侧固定为 9d2fe5ab295e631950bd820691765c063fb0804a，只读对照。

12-29 19:40 UTC · 交接 1.2 的启动接线，替代下文暂缓接线一条。原分支原会话从 2e71b1821ee491805f4ea180850d10233683e15e 续办。该候选与 V271 的独立检出均保留；只追加提交，不改首轮记录。问答原作者已交接口，收发记录起版 9d16462222354067734ac1e61fc7767ff0fdea57（只读 git show 该提交的 skills/teamsmith/scripts/chat-exchange.mjs），不含两端扩展，不是实连依据。按设计 §1–3、tasks.md 1.2 和本次 OWNERSHIP 做下列定点工作，独立核对另行。

- 同源问答扩展发 extension_ui_request / setStatus，键 teamsmith.chat.exchange，statusText 只承载可见中文连接状态，不是许可、指令、原文或实收证明。当前 chat-launch.mjs:97–121 只认一次就绪并把未连接写死。保留原身份核实，成功后再显示实际状态、变化或错误；旧 PM 和不具备证明的情形不能显示已连。不要把状态混进回答或破坏正在输入的草稿。不能交办。回复由交互助手正常输出，不把内部往来打印给用户。
- 核 team-chat-launch.ts:10–29,43–61 与实际 Pi 的工具来源、系统上下文、输入及自定义消息触发的模型请求前检查。普通输入和 triggerTurn+followUp 都要符合权限，不能只靠 input。若需要问答扩展在主动投递前复用检查，请即时告知 PM 具体接口。不能扩大可用工具、放宽资料隔离或以部件存在代替匹配。只做启动侧；P600 不并写。无问答模块时保留原独立讨论路径。不先改入口说明或测试来迎合未证明的结果。

范围仅 skills/teamsmith/{scripts/chat-launch.mjs,extension/team-chat-launch.ts} 和本人报告。静态命令 `git diff --check 2e71b1821`、`node --check skills/teamsmith/scripts/chat-launch.mjs`、逐件读回、原账本检查和提交规则。产品与报告分开，报告只追加事实及未验，尚未拿到对端时明确列出合成后再核部分。当前不运行 A 或其他行为测试，待两侧新版本对齐再核受影响处，不自行合并分支。

12-29 19:25 UTC · P595 已在 b00b04843 通过合入复核，替代下文共用文件暂缓条款。原人原分支原会话，在当前独立检查结束且工作树干净后接入固定 dev 基准。PM 核 d452ff76c 与该提交无冲突；若你已有后续本任务提交，先核相对 d452ff76c 增量未碰下列三份说明、无额外路径，重算合并树。只在本人分支照下列命令，冲突/身份不符即停，不手调、不变基、不碰 dev。
```bash
test "$(git branch --show-current)" = task/P599-interaction-launch
git merge-base --is-ancestor d452ff76c6033078c3af91417c8f1ececffd7a77 HEAD
test -z "$(git status --porcelain)"
merged_tree=$(git merge-tree --write-tree HEAD b00b0484314093e5c25a60a72f89c8f5ee186d56)
git merge --no-ff -m 'chore(P599): use the verified planning guidance for the entry handoff' -m 'Agent: dev2' b00b0484314093e5c25a60a72f89c8f5ee186d56
test "$(git rev-parse 'HEAD^{tree}')" = "$merged_tree"
```
仅接 skills/teamsmith/SKILL.md 的命令表、skills/teamsmith-init/SKILL.md 的 Handoff 段及其 templates/bootstrap-prompt.md.tmpl 的交接说明。沿原语种和篇幅，首用页保持不超过 99 行。不复制设计，不动规划文字、PM 模板、工作流、路线图、工作者或设置页。按真实可用情况写，不宣传未验证的连接和交办。核 git diff、wc -l skills/teamsmith-init/SKILL.md 和原范围静态检查；A 通过且不受影响时复用，不重跑。不要提前结束问答部分的交接，若需状态显示或工具接线补改，等 PM 给固定 1.2 版本。仅 1.1 全部实施且核回原文后可勾 1.1；独立验收另行，1.2 不勾。

12-29 19:18 UTC · 同一任务接帮助和设置检查。原 A 样本允许用本次临时根内独立 HOME、TMUX_TMPDIR、去除继承的 TMUX/TMUX_PANE 等实现原要求；原用户环境不动。仅补 tests/help-surface.sh 既有命令表与检查内 chat 一项、tests/routes.sh 已有模型检查扩为 PM/交互对照。在这两处复用原来的假程序与现有样本，不能把 up 或只读预览当成真正的 chat 启动，不把普通 tmux 调用当作启动证据，不放松原声明、删命令或增测试段。help-surface.sh:434,972,1167 及 routes.sh:474–535 是现有逐命令声明对照，实际行为必须由外部观察，不能由产品自证。无可靠隔离时只停相应检查并报告。
- 正式跑带全部命令的 help-surface claims、routes promises 留给隔离后的非作者，不在本机跑。你负责静态 bash -n 和原 A；若查看原样本不能确认安全，留给独立核验。未跑不报通过。
- 已收 b755c78db/0849b0875 接口。保留问答未接通的实际提示；1.2 临时约定为同源扩展，交互侧仅 team_chat_ask 与 team_chat_pending，两端按实际加载结果核验，未加载须无工具。你负责启动侧和定向工具名单；问答作者另写 team-chat-exchange.ts，双方不要并写。特别核 session_start 与 input 两次检查，不能因合法问答工具存在而一律停用，也不允许其他工具；未证明身份时不得转发输入或宣称连接。交办不在本轮。

## Boundaries · 临时写权，仅限 1.1 对应段

- skills/teamsmith/scripts/team、scripts/lib/{cmd-config,cmd-project,cmd-bootstrap,cmd-watch,cmd-help,common}.sh、scripts/strings/{commands,help.zh,help.en}.tsv、templates/config.sh.tmpl、references/config.md（未写全路径的文件均在 skills/teamsmith/ 下）。按需新建 scripts/lib/cmd-chat.sh、scripts/chat-launch.mjs、extension/team-chat-launch.ts、templates/chat-prompt.md.tmpl 中确实需要的文件，只放启动、就绪与角色隔离，定向问答另交 1.2。能沿用现有实现就不另起模块。缺少必要接口时如实显示未接通，不能据窗口存活开放连接或让未限定工具的角色使用模型。不可凭指引假设已隔离。
- tests/config-cli.sh、tests/task-model-routing.sh、tests/lib/model-routing-{roles,expansion,boundary}.sh 的既有 A 样本。用双角色对照替代单角色检查，保留原语义，复用现有记录参数的替身，不加测试段、真实账号或产品自测。按实际差异写出可令断言失败的改坏方式，不在产品中放测试分支。新增独立入口的身份、权限检查是因为现有 PM 启动记录不能证明这是获准传送私人对话的独立实例。
- 仅本人 docs/team/reports/P599-dev2.md。**暂不改** P595 六份共用文件；等 PM 在本任务书追加交接后按实际合入版接剩余文字。openspec/changes/add-interaction-agent/tasks.md 仅在 1.1 全部完成时勾该项，回读原位并刷新进度。现在先交非重叠部分，未完成项留空。需要交接不阻止其余工作。
- 不碰正式规格、其他方案、现行配置、安装、真实项目或其他工作树；不改普通投递、派单、提醒、巡检、待命、控制台或 PM 既有续聊语义。不实现 1.2 及以后，绝不提前开放交办。超出文件、需改变现行行为或无法可靠区分身份时停受影响部分，告知 PM 具体反例。

本阶段检查替代全套。只在本人分支核静态、既有独立临时测试项目和记录型假程序，不运行真实 Pi/团队、容器、模型或网络，不读用户配置或凭据。先确认 A 实际只走测试用目录、私有 tmux 及假程序，否则停报，不转真实环境。命令按需要逐项，A 在完成相应部分后用 team_bg_run 串行各一次，保留输出；不得为重复确认再跑。
```bash
export OPENSPEC_TELEMETRY=0 TMPDIR=/var/tmp
openspec list --json
openspec status --change add-interaction-agent --json
openspec instructions apply --change add-interaction-agent --json
openspec validate add-interaction-agent --strict --no-interactive
git diff --check
git diff --cached --check
git diff --cached --name-only
# 改过的 shell 文件逐份 bash -n，新增 .mjs 用 node --check
bash skills/teamsmith/tests/config-cli.sh models shape completeness docs json
bash skills/teamsmith/tests/task-model-routing.sh --select init,config,pm,preview,machine
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
提交分开产品、测试、报告，含 P599、Agent: dev2。账本检查报告提交前和提交后各一次，后一次结果仅随通知。短报实际变更、接口、命令尾与退出码、尚未覆盖及移交条件，不能把替身说成实际连接；缺交接用 PARTIAL / BLOCKED: 留下一步。失败留原件，查明原因再交 PM，不盲重跑。功能实证非作者另验。仅本地，不合并、不推送。
