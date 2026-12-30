---
id: V271
title: 独立核对对话入口、选模及私有会话启动
agent: verify
deps: P596,V268,V269
category: verify
phase: verify
change: add-interaction-agent
specs: init-skill,pm-lifecycle,memory-and-deps
deltas: -
branch: task/V271-interaction-launch-verify
---

12-30 07:00 UTC · **本轮到此留审，不判产品完成**。原报告 340b506ac 与两次方案复核已由 PM 接受。V271 原分支、模型与会话交接记录保留在 P603/b770972d/handover。原配置和启动样本已核，不覆盖真实 Pi、真实权限、6i 及 D339/D340 的改后代码。P599、P600 正在新提交上实施；按新版本安排非作者合验，不遗失旧缺口。现无 V271 在执行事项，由原审阅人以另一个新任务独立审查 P604，不将本轮记作产品通过。

12-30 06:50 UTC · **P603 合入后核对原文**。原审阅人从 651a0e8d0 在本人分支续办。PM 独立副本 `/var/tmp/p603-merged-v271.U2nrC3GP`，前后均核 `realpath -e .`、`stat -c '%d:%i:%a:%u' .` 为 61:494089825:700:1000、`git status --porcelain --ignored` 为空。核 D340：三处重现指引和停止复制混合画面的两处要求未变。 对照合入提交不得有产品或正式规格差异。
```bash
export GIT_OPTIONAL_LOCKS=0 TMPDIR=/var/tmp
cd /var/tmp/p603-merged-v271.U2nrC3GP
git rev-parse HEAD 'HEAD^{tree}' HEAD:openspec/changes/add-interaction-agent
# b770972db1f067ce6636d7160d44f5f5a721ffa9 / 33f7c11aeb92be92aefa9e810941b5eeb39f4bef / b1bf7f83e578feaf92207aa1bf66329ae76acd1a
git diff --check c6ba57ce3 HEAD && git diff --name-status c6ba57ce3 HEAD
git diff --exit-code d6960d081 HEAD -- openspec docs/team/reports/P603-dev.md
git diff --exit-code 651a0e8d0 HEAD -- docs/team/reports/V271-verify.md
```
只核本次合入，按原格式在本人报告末尾追加一段结论、命令和结果，提交及前后名单检查，通知副本已用毕。无须再跑 OpenSpec、产品、容器或模型，不改副本。其余事项等 PM 通知。

12-30 06:44 UTC · 原人原分支，从 7d5a0aea7 只复核 :153 的排障复现反例。副本 `/var/tmp/p603-d340.84q5nMZb`（61:494079521:700:1000）前后沿下段查 realpath、stat、无本地或忽略改动和三个 Git 值，应为 d6960d081d7a6322d759ace61dc7d84adf524b14、7cec0a15135981d10d1e4f3768ab1828d3400f44、b1bf7f83e578feaf92207aa1bf66329ae76acd1a。只核 `git diff --check 9adf73ada HEAD` 及 `git diff 9adf73ada HEAD` 的三处文字和报告，是否不再引导用户换窗照抄、明确原命令仅核对，获准重现须一次性项目、独立状态和会话，不能重现则如实说明。仅对改过的方案执行一次 `openspec validate add-interaction-agent --strict --no-interactive`，记录版本、命令、输出和退出码。其余沿下段及末段：只追加本人报告、前后名单，说明用毕，不重审未改部分、不执行操作指引或产品、模型、容器。

12-30 06:34 UTC · **原 V271 仅复审 P603 的 D340 启动诊断修订。** 依据副本 DECISIONS D340、P603 报告和提案审查末段、本人报告 :133–147。问答改选 A 与方案严格校验交 V272；本项不依赖问答。只在原分支 ca9996f29 后追加本人报告。
本次仅用 PM 准备的只读副本。前后确认路径、身份、提交及树相符、无本地或忽略改动：
```bash
export GIT_OPTIONAL_LOCKS=0 TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"
cd /var/tmp/p603-v271.LR5nj98M
realpath -e . && stat -c '%d:%i:%a:%u' .  # 61:494063621:700:1000
git rev-parse HEAD 'HEAD^{tree}' HEAD:openspec/changes/add-interaction-agent
# 9adf73ada9183d3baa01e13e0c2435f3c1d2e1fa
# 120629c13d3933c82b1fd8a5fac895686b2821ec / f858fa62b12ae413b6814ef0c963e235b191c578
git status --porcelain --ignored
b=a4d77fb1665e0133e3fb43890c751acf9a82c0ad
c=494a6033847858ab3c5cc048e85d061bdd2913b0
git diff --check "$b" HEAD
git diff --name-status "$b" HEAD
d=openspec/changes/add-interaction-agent
git diff "$b" HEAD -- "$d"/{proposal,design,tasks}.md "$d/specs/agent-adapters/spec.md"
git show "$c:skills/teamsmith/scripts/lib/common.sh" | nl -ba | awk 'NR>=4067&&NR<=4098||NR>=4270&&NR<=4314||NR>=4397&&NR<=4450||NR>=4568&&NR<=4608'
git show "$c:skills/teamsmith/tests/smoke.sh" | nl -ba | awk 'NR>=7031&&NR<=7057'
```
核正式 agent-adapters 的原要求和 pm-lifecycle:156–158。能否保留可确认报错、失败阶段原因、命令、程序及可得退出码，又不从混合输出误收旧对话。原退出 7 的样本和启动资料写入失败分别能证明什么，两个诊断文件、退出及失败重抓是否覆盖；是否改动启动/续开/提醒恢复、未确认 PM 处置或仅删去原保障。只报影响接受的具体反例、依据和未验项，不重审问答和旧版 98/266，不把方案当实测。按文末报告和名单检查纪律，附实际命令、退出码、必要输出和副本用毕情况。只读，不运行产品、OpenSpec、Pi、模型、容器、联网、测试或中央 review，不处置副本、不读真实配置或会话。

12-30 05:43 UTC · **只读裁定本次问答涉及的启动诊断范围，不跑测试。** 原人原分支从 6d265ddd6 只追加报告。新方案 D338 已合入 242e36766。用下面 20:31 的独立副本，前后只核同一路径、身份、HEAD、树、无本地或额外文件，不重复执行下文测试。读以下材料：
```bash
git diff --exit-code 528bf0027 HEAD -- skills/teamsmith/scripts/lib/common.sh skills/teamsmith/extension/team-reply.ts openspec/specs/agent-adapters
git show 528bf0027:docs/team/reports/P599-dev2.md | tail -20
git show 242e36766:docs/team/reviews/add-interaction-agent-proposal.md | tail -23
git show 242e36766:openspec/changes/add-interaction-agent/design.md | head -82
```
只判断新报告:175–193 对本轮的真实影响，特别是哪些入口确实可能看见已采用问答的 PM 对话，哪些是原有的其他功能。查内置 Pi、仅提醒恢复、自定义命令是否都能收到或续显相同问答；区分自抓与失败复抓、实际打印启动报错与已显示历史后的失败。若有反例，列位置、前提、结果；若能保留旧有自定义失败报错而不碰无关启动流程，给最小范围，否则说明究竟哪条已承诺的用户体验需另作取舍。不靠模型推测、按时间猜或清空诊断；不重审无关功能。按原报告/名单纪律交简短结论、命令和退出码，分清可达性与实证。不得改产品或方案、读真实窗口、会话、配置及凭据、运行产品、Pi、模型、容器、中央 review、套件或重跑 98/266。不得处置副本。P600 开发并行。

12-29 20:31 UTC · 同一验证人，只补 R1 两个反例和 A 的启动项。配置 98 项原件已收存，不重跑；R2 原判保留。下列新副本、命令取代 20:21 的旧路径与两项执行顺序。另有独立副本交 V272 看问答，不接触，不等其结论。前后核实：
```bash
export GIT_OPTIONAL_LOCKS=0 TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0
cd /var/tmp/p599-r4.tVIUL3GX
realpath -e . && stat -c '%d:%i:%a:%u' .  # 61:493415385:700:1000
git rev-parse HEAD 'HEAD^{tree}'  # a792a00fafc9ea94713e8191937a8a56734032bf / bb9e252b1aa4303dedfc5da652b999524c2416e9
git status --porcelain --ignored  # 空
git diff --check 3842e8ed4 HEAD
git diff 3842e8ed4 HEAD^1  # 启动一件、原样本两件、报告一件
git diff --exit-code 3842e8ed4 HEAD -- openspec skills/teamsmith/tests/config-cli.sh skills/teamsmith/scripts/lib/cmd-config.sh
```
核本人报告 85–93、P599 20:25 及 3068272d8 的修订：完整首问后半条答复、无可续历史的首次残片、历史不明和已确认历史损坏分别如何处理；不能把新旧对象认错或改写原件。C1 报告不属于此次启动核验。按 20:21 的隔离条件先确认不碰真实程序或环境；没有确定阻碍时仅运行下列原启动项一次，实际长命令用 team_bg_run，当轮结束。遇错保留、查因，不重跑。命令退出码和原始输出在新目录，保留给 PM：
```bash
set -euo pipefail
umask 077
cd /var/tmp/p599-r4.tVIUL3GX
test "$(git rev-parse HEAD)" = a792a00fafc9ea94713e8191937a8a56734032bf
out=$(mktemp -d -p /var/tmp v271-start.XXXXXXXX)
echo "$out"
git rev-parse HEAD 'HEAD^{tree}' > "$out/version"
env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$out" TMPDIR=/var/tmp TMP_ROOT_SOCKET_FALLBACK=/var/tmp OPENSPEC_TELEMETRY=0 LANG=C.UTF-8 TEAM_ROUTING_EVIDENCE="$out" bash skills/teamsmith/tests/task-model-routing.sh --select init,config,pm,preview,machine > "$out/routing.log" 2>&1
```
沿用下文原报告追加、提交及取证规则，给出参数与输出的可核位置、哪些确实执行和未覆盖哪些。禁止真实 Pi、模型、容器、中央 review 或其他套件，不勾清单，不自行清理副本。

12-29 20:21 UTC · 原人续办。旧报告保留，本次只核 [P599 20:11](P599-interaction-launch.md) 两处影响和原 A；下文较早的“禁跑 A”仅对旧候选有效。取新独立副本，前后检查：
```bash
export GIT_OPTIONAL_LOCKS=0 TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0
cd /var/tmp/p599-r3.Kg7RkZEw
realpath -e . && stat -c '%d:%i:%a:%u' .  # 61:493398481:700:1000
git rev-parse HEAD 'HEAD^{tree}'  # 3842e8ed4b0f19482fecf22f31a3e32d21e3962f / 8acfec3816893936b7c95ad5814c5707dafa5588
git status --porcelain --ignored  # 空
git diff --check HEAD^1 HEAD
git diff HEAD^1 HEAD
git diff --exit-code 72bdfc528 HEAD -- openspec
```
PM 对照过 HEAD^1 为 V272 正在审的 de81929ed，HEAD^2 为启动 e9e3518f3。差异仅启动与扩展各一件、两个原样本、一份报告。问答代码 3b4e0ab2e 已在副本中；该模块和关键回复配合归 V272，不重复评。对照自己 V271:71–72、Pi 1.12.0 首写和发请求顺序，判断 R1、R2 原反例及前后正常行为。先查是否仍有确定阻碍；若有就只停受影响处，告知 PM，不运行有问题的检查。不要把对端存在当作已联通。

首次独立跑 A，非自主行为实测。仅可在确认两个原样本不继承环境、使用临时仓库和 HOME、私有 tmux、记录参数的假程序且不调用实际 Pi、模型、网络、在用服务、账户或凭据后执行。目录或命令有疑义先停；不改测试、产品或原安装。只读候选不落测试产物。长命令走 team_bg_run 后结束当轮，收到完成通知再取结果。两项串行各一次，记录每项真实退出码、版本、开始结束时间与输出。遇错保留并查因，不盲重跑。
```bash
set -euo pipefail
umask 077
cd /var/tmp/p599-r3.Kg7RkZEw
test "$(git rev-parse HEAD)" = 3842e8ed4b0f19482fecf22f31a3e32d21e3962f
out=$(mktemp -d -p /var/tmp v271-A.XXXXXXXX)
echo "$out"
git rev-parse HEAD 'HEAD^{tree}' > "$out/version"
isolated=(env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$out" TMPDIR=/var/tmp TMP_ROOT_SOCKET_FALLBACK=/var/tmp OPENSPEC_TELEMETRY=0 LANG=C.UTF-8)
"${isolated[@]}" bash skills/teamsmith/tests/config-cli.sh models shape completeness docs json > "$out/config.log" 2>&1
"${isolated[@]}" TEAM_ROUTING_EVIDENCE="$out" bash skills/teamsmith/tests/task-model-routing.sh --select init,config,pm,preview,machine > "$out/routing.log" 2>&1
```
独立核对实际选择、跳过、成功/失败、pm-and-private-terminal 的参数和记录，尤其已保存会话与首次只写头、半行、损坏及无内容退出分别用了哪个编号，查错是否真能使该项失败。给原始输出与证据目录、校验值和未验边界，不把假程序当实际整理或服务许可。首次命令报错则剩下未执行的写未验。沿用下文分支、本人报告与提交规则；不运行其他检查组、改坏副本、真实 Pi、容器、模型或中央 review，不勾清单。保留证据供 PM 收存，副本由 PM 处置。

12-29 20:03 UTC · 原人、原分支、原会话续审，首轮原文保留。以下新候选取代旧检出的使用位置，旧检出保留不动。**只读静态核对**，不得运行 Pi、A、其他套件、容器、模型或正式 review。先读主检出的 P599 19:46、19:48、19:59 及 OWNERSHIP 和 V272 的 F2、F5–F6、W2 归属；本次固定提交止于启动修订，后续原窗补显和 P600 问答未合成，另行核验。检查旧版五项反例和三项风险，重点复核真实 Pi 的消息、工具来源、系统段、启动时机、配置和模型选择；已确认不受影响的内容不重复。指出仍可阻碍实测的确定反例、实测才可核的部分和是否能进入 A，不能以存在代码判通过。只在自己的 V271 报告追加增量，命令、提交、范围和记录扫描同下。前后核：
```bash
cd /var/tmp/p599-r2.cj1ZVXTL
realpath -e . && stat -c '%d:%i:%a:%u' .   # 61:493369208:700:1000
git rev-parse HEAD 'HEAD^{tree}'  # 72bdfc52835a6048b986f4a51b5e6cfc38cd435f / e533bb299f63f43eb99a247fc956a90f8e997a3d
git status --porcelain --ignored  # 空
git diff --name-status 2e71b1821 HEAD  # 11 件，含报告
git diff 2e71b1821 HEAD
git diff --check 2e71b1821 HEAD
```
原范围的规格命令仍在这个独立检出运行。勿读取浮动分支，勿核验新的交办功能。

独立验 P599 的 1.1，不验自己的工作。本轮先在独立检出做源码和证据审阅，发现阻碍合入的反例一次交齐，避免先搭环境再返工。按主检出任务书 P599 最新交接、设计 §1–2、迁移段和正式规格衡量，不把尚未实施的 1.2 收发或交办当成已经可用。看原始行为，不以作者报告或清单勾选作证。

候选 /var/tmp/p599-review.zxwg1c0N，61:493328616:700:1000。前后均核 realpath、stat、HEAD 为 2e71b1821ee491805f4ea180850d10233683e15e、树 8cd765111faa68ed0e9629dd778624cf515b9178、git status --porcelain --ignored 为空。基准 b00b0484314093e5c25a60a72f89c8f5ee186d56，差异 25 件含作者报告。只读检查从此候选执行。
先读 AGENTS.md、本人线程、主检出最新 OWNERSHIP、D333/D336/D337 及 reviews/add-interaction-agent-proposal.md 的 ACCEPTED 结论。按同源 worker 和对应阶段指引，核项目、状态、指令、全部工件及相关正式条款：
```bash
export TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"
openspec list --json
openspec status --change add-interaction-agent --json
openspec instructions apply --change add-interaction-agent --json
```

```bash
git rev-parse HEAD 'HEAD^{tree}'
git diff --name-status b00b04843 HEAD
git diff b00b04843 HEAD
git diff --check b00b04843 HEAD
wc -l skills/teamsmith-init/SKILL.md
```
对照实际可用 Pi 包的公开接口、实现及本仓已知可工作的调用，给版本与位置，不运行 Pi、不读用户目录里的会话或设置。重点找记录参数的假程序看不见的差异：扩展实际拿到的事件与上下文、RPC 首次/续开、模型和后缀、无工具及将来挂入同源工具的边界、失败或未发言即退出后能否继续，选择/预览/取消后实际写了什么。按 1.1 逐项看两种首次流程、旧配置和选模、两终端同开、同名窗口、换服务和私人历史、就绪与未连接提示、共用模板及普通入口有无退化。区分可定位的错误、仅推测的风险、已测、需实测。看 A、help-surface claims、routes promises 能证伪什么，哪几项仍需在隔离后对照。不可因助理模拟值符合产品的预期就当成真实运行。

本轮只做上述核对。在本人任务分支交 docs/team/reports/V271-verify.md，含 V271 与 Agent: verify，按完整性、正确性、一致性列 1.1 是否可进入执行检查、每个实际反例的触发方式与代码位置，以及后续取证所需的最小范围。静态审阅不替代独立实测，不判整项通过。当前不运行产品、测试、容器、真实模型、联网或 team review；执行检查及合入复核由 PM 按本轮结论在本任务另给固定版本、隔离边界及命令，不另造验收项目。不要改候选、进度、其他报告或清理副本。
只在本人工作树、小步提交，提交前核 `pwd`、`git branch --show-current`、`git diff --cached --check` 和 `git diff --cached --name-only`。报告提交前后分别执行：
```bash
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
后一次结果只随通知，不预写。短报结论先行，附实际命令、版本、行号、退出码、关键输出和未验事项。失败保留原件，查因，缺权限或证据写 BLOCKED: 并通知 PM，别默跳或盲重跑。长命令用 team_bg_run 后结束当轮。只在本地，不推送、不改在用项目配置、安装或会话，不接触凭据或其他人的工作树。
