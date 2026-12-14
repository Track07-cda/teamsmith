---
id: V219
title: 独立执行 0.5.0 完整产品检查
agent: verify
category: verify
phase: opsx-verify
change: -
specs: verification
anchor: none (infra) — 已冻结候选的常规发布验收
branch: task/V219-release-050-product
---

用户 D280 只授权这一轮本地验收。独立候选 `a3490000b11601f6ea35753e6d7baffb72d3955b`，固定检出 `/var/tmp/rel050-product-a349.gkF0Ox`，本地引用 `release/0.5.0-candidate`；0.4.8 的产品记录不能代替本轮。你不是 P530 作者。读 AGENTS、线程、OWNERSHIP、P530 任务和报告、D226/D280、发布清单、`ci/build-image.sh` 及现行工作流的容器步骤。先核固定检出干净、候选比冻结产品基线只改规定六处，`common.sh` 只有版本行；不改任何测试或产品。

在本席位私有 `mktemp -d -p /var/tmp rel050-product.XXXXXX` 下保存完整原件。用已一次解析的公开 Pi `1.8.0`，从同一固定源通过 `PI_VERSION=1.8.0 CONTAINER_ENGINE='distrobox-host-exec podman' bash ci/build-image.sh -t localhost/teamsmith-gates:rel-050-a3490000` 准备本轮专用固定容器（走原生缓存，不覆盖现有共享镜像标签；保存构建 stdout/stderr、真实 rc、镜像 ID、实际 Pi 读回凭证）。构建失败即停，不换镜像或重试。容器无真实 HOME、凭据、会话或实际项目挂载。产品检查采用一份按固定 HEAD 建立且核对 Git SHA/树的**完整私有 Git 克隆**，因为直接挂载 detached worktree 的 .git 会指到容器外；冻结检出本身保持干净。

只做一次原生 `TEAM_GATES='bash <本轮驱动>' TEAM_REVIEW_TIMEOUT=14400 bash skills/teamsmith/scripts/team review P530 --dir /var/tmp/rel050-product-a349.gkF0Ox --branch a3490000b11601f6ea35753e6d7baffb72d3955b`，该入口持宿主机器锁。驱动用 host podman、镜像 ID、`--pull=never --rm --pid=host --cgroups=enabled --userns=keep-id`，私有源（优先 ro）与可写证据目录 bind mount；容器内 `HOME`、`TMPDIR`（短路径以免 tmux socket 超长）和相关临时目录都在绑定宿主的私有目录内。容器不共享真实项目的状态或锁文件；串行测试由外层 team review 持真实宿主锁，容器内部使用其私有临时锁。保存启动前后的 toolchain、Git SHA、原生检查和不精简的单份运行日志，避免仅剩工具日志尾或容器删除后丢失现场。

容器实际只运行 `openspec validate --all` 以及在它通过后 `TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep </dev/null`。按 D226 普通规格检查，不把继承的全仓 strict 警告说成通过。完整 smoke 不加选段、FAST、shard 或过滤，也不人为改它的内部失败退出方式；失败后不运行任何后续检查、重跑、改输入或重建镜像。保留候选 SHA、起止时间、smoke 原生 `sections.tsv`、所有失败的上下文及私有子日志，并用实际运行清单确认不是选段；正常跳过逐类点名。若锁/容器/准备失败而没运行，直说没运行。测试自检、真实外部模型、安装包和性能读数均不在此单。

用本席位后台工具启动、结束回合、完成通知后收取，不轮询。写 `docs/team/reports/V219-verify.md`，必要时 `team notify pm` 明确 BLOCKED/首个失败，附命令、起止时间、退出码、准备和执行区别、原始路径与校验。原生工具仅可写主检出 `docs/team/reviews/P530.md` 和 `P530-verify.log`，本人在本任务分支提交报告；不推送、不创建标签、不发布、不清理现场。

## 第二次启动，用户已单独批准

第一轮构建 rc125，产品检查未运行；原件已封存，不复用第一轮驱动的错误路径。候选、版本、原生复验检出和运行范围不变，原验证者在同一会话只做一次。PM 已创建独立 Git 克隆：**传给宿主的路径** `/var/tmp/rel050-a349.72j6GO/source`，distrobox 里访问同一目录为 `/run/host/var/tmp/rel050-a349.72j6GO/source`。当前候选和 Git 树正是原固定值；宿主读取到同一 `.git/HEAD`，Containerfile inode 和内容已对照。`evidence/pm-source-identity.txt` 保存读回，不要改源码或覆盖旧证据。

构建脚本本身在宿主执行，让脚本算出的 context 是宿主路径：`distrobox-host-exec /usr/bin/env PI_VERSION=1.8.0 CONTAINER_ENGINE=podman /usr/bin/bash /var/tmp/rel050-a349.72j6GO/source/ci/build-image.sh -t localhost/teamsmith-gates:rel-050-a3490000`。不得从 distrobox 直接跑 podman，也不得把 `/run/host/...` 或原固定检出当作传给宿主的构建上下文。短预检已用主机解析器读回 1.8.0；同名专用镜像当前不存在。核对镜像后，容器只挂载宿主 `source` 为 `/work:ro`、宿主 `evidence` 为 `/e` 可写（宿主启用 SELinux 时只对这两个私有挂载使用 `:Z`，不要重标项目目录）。容器内 `HOME=/e/h TMPDIR=/e/t`，挂载文件和驱动只从宿主 `evidence/` 读取，distrobox 通过 `/run/host` 写脚本及收取完整日志。先由容器 Git 读回 `/work` 精确 SHA/树；再走同一原生验收入口及整套检查。即便启动或容器准备失败也停，只记录原件，不重试或转用共享镜像、宿主直接跑。

## 第三次启动，2026-12-11 用户批准继续

本段覆盖旧构建与启动位置说明。沿用候选 `a3490000b116` 和已建镜像 `fb55302168c01d2e50308c69a69d55285b90b2e6fa2594ac6cc1a3290c7153ce`；不重建、不拉镜像、不清理。PM 读回宿主与 distrobox 同一源码 inode，`/var/tmp` 从 2.5 GB 恢复至约 33 GiB，无需清理。两次旧原件不覆盖。用宿主 `/var/tmp/rel050-a349.72j6GO` 下新的私有子目录（从 distrobox 经 `/run/host/var/tmp` 创建和收取），继续只挂同一冻结私有源与本轮证据目录；镜像、容器隔离参数、产品检查范围与外层机器锁不变。第二轮原件的 `v219-gate.sh` 可作为对照，不原样执行。

启动器必须在调用 `distrobox-host-exec` **之前**，切到已确认容器与宿主都能访问的本项目主检出。由 PM 在主检出运行 `git rev-parse --show-toplevel`，将结果作为绝对路径传给启动器，不能从独立检出重新推断；仅用这里作为宿主启动目录，不在此运行测试或把该目录挂入容器。路径、驱动、日志一律用绝对路径；保留真实 `podman_rc`（`printf` 显式传 `"$rc"`）及 stderr。先从 `team review` 会进入的固定检出 `/var/tmp/rel050-product-a349.gkF0Ox` 调用同一个最终启动器的 identity 模式一次，使用与完整运行相同的镜像和挂载，核对能进入容器、可写私有日志、Git SHA/树相同，identity 不得运行 OpenSpec 或 smoke。短核过后，用同一启动器 full 模式走上文的原生 `team review` 一次；任何失败即停，不重试或推进其余发布动作。保留原会话、原分支，证据留本轮宿主目录；真实项目 PM/Pulse、待命与其他项目不动。

## 2026-12-14 D281 · 只复验七个面板失败（P531）

原验收和三次原件保留，完整候选 a3490000 仍 FAIL。用户已授权修复，沿用本任务原验证者独立查原失败，不重跑全量、不写 P530 记录。只看主检出最新任务书末节与 P531 任务书、作者报告、panel 规格坏源及代理宽度场景。dev2 实现，verify 未参与；独立检出 /var/tmp/p531-review-2f0878ac.6rRvEP 固定 2f0878ac1faf42b00f66702821ceaf5153029d80，基线 069c387d。先核干净、只动授权四文件含报告，§27 未改。以第三次原始 L3804–3808/3812、L5142 和原 59/60 帧作修前对照，不重跑旧版。

在 verify 工作树用独立私有驱动经一次原生 `TEAM_GATES='bash <绝对路径>' bash skills/teamsmith/scripts/team review P531 --dir /var/tmp/p531-review-2f0878ac.6rRvEP --branch 2f0878ac1faf42b00f66702821ceaf5153029d80`，仅复验本组，使用原生锁，非 root，私有短路径 mktemp -d -p /var/tmp；隔离 TMUX/TMUX_PANE、真实会话、状态和项目，保留完整 stdout/stderr、退出码、实际段名、独立画面与校验值。长命令用本人后台作业，结束回合，收到通知再收取。任何一项失败即停止，列明未运行项，不修、不重试。
1. 仅 `TEAM_SMOKE_FAST=0 TEAM_SMOKE_KEEP=1 bash skills/teamsmith/tests/smoke.sh --select 27 </dev/null`（保留自动前置）；实证 chmod 000 在该身份下确实不可读、--print 成功，待办不可用而非零，代理、PM、容量标题及队列正常，pending 非零退出、pm 成功，恢复可读仍正常。只对本段没覆盖的 legacy 整帧 JSON 补一次私有坏源检查（pending 为 null 且其他字段可读），对照可读空看板待办为 0；若无需新增命令就能从同轮输出核实，直接用证据。
2. 仅 `TEAM_B3_KEEP=1 bash skills/teamsmith/tests/panel-b3.sh resize </dev/null`，必须有真实 resize 断言而非空跑。复核 59 列真实帧同一 dev 行简短打开状态与 41k/272k，60 列保留 P14。拒绝只查字样不查本人行。其余 §38 不跑。
3. 在原分支报告追加本组逐条处置及规格判断；原 FAIL 保持，不改历史结论。只写原报告及原生工具产生的 P531.md 和 P531-verify.log；不要触碰其他两组、发布候选或实际 Pulse，不清理，不推送。

## 2026-12-14 D281 · P531 只收剩余两步；后两组待 PM 分别通知

现在只执行本段。原生首轮 FAIL 及 17 个校验条目的副本由 PM 留存，无需重跑 §27。先从 /var/tmp/p531.Mysziw/t/teamsmith-smoke-pm_skills-deb708fe.c2Jx3k/sections.tsv 核实已跑段，再用全新私有根及上节同一原生 review 指令和固定独立检出，仅各一次执行原脚本未达到的 legacy 与 resize。保持非 root、机器锁、私有 TMUX 和干净环境，先检查脚本及数据字段。按本次私有根的实际输出找到唯一 resize/w59.txt 和同目录 w60.txt，不假定项目名为 work。保留坏源/可读空任务表对照、真实帧及完整原始日志。首失败停，不重试；新报告只追加，不以本轮取代前一轮失败或整体验收，提交后通知 PM。不再执行最初三次发布检查或其他两组。

排队（未派发）：P532 独立检出 /var/tmp/p532-review-beef2797.jl73kc 固定 beef27979a861208b14d925e2005fe50eca65471；P533 独立检出 /var/tmp/p533-review-ed257bfa.wVGaSZ 固定 ed257bfa9efaa57422a264f49ab6b99796f73f89。都未运行。P532 报告所述先前任务书家目录命中，PM 已在主检出改为启动前解析路径；旧分支原样保留，以修订后的主检出为准单独核对。

## 2026-12-14 D281 · 只复验 P532 摘要九项

收到 PM 这组专门通知再开始。前述 P531 不重跑，P533 仍排队。验证者 verify 未参与 dev3 的实现。使用 /var/tmp/p532-review-beef2797.jl73kc 独立检出 beef27979a861208b14d925e2005fe50eca65471；与 069c387d 比对只动摘要两脚本、smoke.sh 的 11h、11i、21、23、25、30 和作者报告。读 P532 任务书、作者报告及 board-and-status 相关条款。原完整执行、P531 和 V219 历史记录不动。私有短根 mktemp -d -p /var/tmp，隔离 HOME、TMUX、状态、身份，不操作真实 PM/Pulse。保留原始命令、输出、退出码、全部原件和校验值；用实际私有根下唯一 sections.tsv 核对段，勿猜目录名前缀。用本人的后台作业执行，完工唤醒再收取。按原生锁顺序，任何失败即停、不重跑、不扩测试、不修；按顺序仅以下三步：

1. 独立确认账本修订：从自己的工作树定位主检出，先确认主检出当前 V219 的启动目录从项目根取得，未改扫描规则。仅一次 `TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --root "$MAIN" --names-file "$MAIN/.pi/team/forbidden-names.txt"`，要求正式发布范围、names=ok、零命中，留主检出版本。只读，不打印本机路径、姓名、名单或任何命中原文。历史 P532 检出含原版任务书，切勿拿旧分支代替主检出扫描。
2. 自己工作树用 `TEAM_GATES='bash <私有驱动绝对路径>' bash skills/teamsmith/scripts/team review P532 --dir /var/tmp/p532-review-beef2797.jl73kc --branch beef27979a861208b14d925e2005fe50eca65471` 一次。驱动内 `TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --select 11h,11i,21,23,25,30 --keep </dev/null` 一次。核实六段均实际执行，按原始九个坐标逐一对应。报告和来源可见但不能凭提交催复验；确认草稿和确切版本、连字符编号、过期、done/dropped、M16A/B 所有行名称和无名 M16D、原有收尾/计数。明确区分无交付与有证据可执行的事项。只读源码核实提醒和排序未被改变。
3. 同一驱动中仅在修后六段通过后做一次 §30 反例：另建独立私有副本，保留修后检查，只将 cmd-status.sh、pulse-actions.sh 复原到 069c387d，执行同样命令仅选 30，须明确识别 M16A/B 行缺名，不接受别的失败。既有原件可证明其余问题，不重跑其他旧段。报告在 V219 原分支追加，写清是否放行本组、原件、未测范围；不得声称完整候选已通过。

## D281 · P532 仅核原件，其后才做 P533 四项

2026-12-14 PM 已保留 P532 首轮原生 FAIL，原件 49 份私有双份已校验。继续原 V219 身份、分支、报告；不改修复、不重跑已执行的任何产品操作、扫描、选段、反例或全量。不要覆盖首轮原件。以下两步分开记录、串行；前一步失败即停交回，不能把结果互抵。

1. **只用已有 P532 原件作离线判读**。同一固定检出、同一 review P532 命令，TEAM_GATES 换成只读私有核对脚本，不运行产品。先验 /var/tmp/p532.dMCnuB/SHA256SUMS、固定版本和原生回执。用原两份 m16-digest.log、sections.tsv 和原 stdout/stderr 核实：六段覆盖及成功、旧侧仅 4 条丢名失败、M16A 当前事项和 M16B 来源各恰好差名称后缀（只对齐各自私有根，不改来源文字或路径尾部），M16D 及原有具名行仍符合原要求。不可把“有任意来源”当通过，也不要假设必须走 wip 兜底；固定样本两侧均为 dev 分派关系无法确认。留新回执及校验，注明只核旧输出，单独提交本步报告。保留 §25 旧计数反例相邻脚本缺失的限制，不扩大其证明范围。
2. **只在 1 通过后独立复验 P533**。读主检出 P533 任务书、候选作者报告及对应规格。独立检出 /var/tmp/p533-review-ed257bfa.wVGaSZ，固定 ed257bfa9efaa57422a264f49ab6b99796f73f89，核对 069c387d 起的五处声明/测试文件与报告；本工作树调用同样的 team review P533 --dir <上述路径> --branch <完整提交号>，私有驱动按作者报告四条最小命令依次各一次：smoke.sh --select 0f、routes.sh walk control、TEAM_HELP_SURFACE_ONLY='status digest' 的 help-surface.sh --select claims、key-replies.sh --select paths。沿用前述隔离、长作业和机器锁要求，真正运行 0f（非嵌套跳过）、只对自造进程核 PID、父子关系、状态、非空命令短名，绝不保存或输出宿主命令行、环境、无关进程信息。核对 add 和 remove 各自被识别及拒绝未知参数、两个命令确实只读、面板与 CLI 都保留指定可见正文且去控制字符。原完整失败作为旧侧对照；在独立私有副本各做一个最小反例：树中仅目标短名丢失、标签叶命令吞未知选项、两条帮助声明还原、净化漏控制字符；须分别报对应错误，意外失败即停，不执行整套或额外组。只保留私有原件及结果索引，报告逐项对照四个原失败并单独提交，不能推送/合并/发布、重启或操作真实项目。

## P532 · 只纠正离线核对中的版本号比较

先提交第一次离线 FAIL 的报告再做本步。PM 已保存两轮失败记录。只在新的私有目录用同一批原件补一次离线判读：核对完整版本和树，首轮原生抬头取实际 HEAD 短号，按 cmd-review.sh:182,1380 验它是已固定完整提交的有效前缀；不要写死短号长度。其余证据按上一节实质要求逐一核实，不对无关显示格式另加条件。先对照原文确认判读与证据一致。仍由原验证者执行 team review P532，保存原件及单独提交。严禁重新运行任何 P532 产品、扫描或反例。通过并提交后按上一节第 2 步原授权执行 P533 一次；不通过即停。

## D281 · P533 首轮留证后只做余项

f6fdf8a0 已提交。PM 已核首轮 FAIL、30 份原始记录和两条标签拒绝提示。继续同一验证者、版本、独立检出、机器锁、原生 team review P533、隔离与安全要求；新私有目录，一次，失败即停。不得重跑通过的 §0f 正侧或 walk control 正侧，不重复 P531、P532 或全量，不改产品或仓内测试。

1. 对原 30 份 SHA256SUMS、固定身份和旧回执只读核对；从原标签日志按字节匹配，证明 add/remove 均被识别且拒绝未知参数（rc=2），保留全部失败检查、原始字节和结果计数。七条无关命令的首行摘要在行末留下半个汉字（routes.sh:226,424），不能要求整份日志都能解码，也不能忽略确切的报错；后续反例日志同理。
2. 只做尚未执行的 help-surface claims（仅 status、digest）和 key-replies paths 两个正侧，再做既定四个独立私有反例各一次。先读实际输出语句与变异范围：帮助反例的两条用语分别是“声明 writes-state”和“声明触碰 state”（help-surface.sh:1157,1162）；若只改 text-sanitize.mjs，面板应漏掉 U+200B 并触发失败，CLI 用 replies.mjs:98,801 独立实现，JSON 仍应符合原预期，不得反要求两侧一起坏。对照各自实际输出，正文完整和不漏控制字符的产品要求不变。核实各阶段用了正确的私有副本，记录首个非预期现象、退出码及每项覆盖，另提交报告。

## D281 · P533 路线证据已核完，不再写程序复核该步

已核对本次 read_prior_routes 原件：前 37 行已完成 30 份校验及两条标签拒绝、219 项统计，末尾多写一行 PY 导致整体 FAIL；原件及失败记录照存，先提交该轮报告。接下来**跳过已完成的原日志判读**，不要再次运行 previous.py，不要再套一层检查。原验证者用同一独立检出、同一身份和原生 review、隔离与私有新目录，从 fixed_help 开始，只允许尚未执行的两项正侧和四个私有反例各一次。保留原始输出并逐项读实际结果，按上一节既定行为判定，别把附带格式、异常文本是否转义等当作产品要求。首个非预期失败即停，记录未测项；严禁重跑其它步骤、发布或改真实项目。

## D282 · 2026-12-14 选择 A：只执行以下一次完整复验

用户已授权一次完整重测。你是原独立验证者，保持当前身份、SID、任务分支，从 d01635bf 续写报告。主检出最新任务书**只执行本节**。所有旧 FAIL 原件均保留，P530 两份原生记录已由 PM 另存。只允许工具重写 P530.md 和 P530-verify.log。候选 release/0.5.0-rc2 固定 0ff894545827606dc843080500f3737ae8f7139b，树 f6fdf2206fc42bd269a3f698606fa2b6daf9af4d，独立检出 /var/tmp/rel050-review-rc2.1Z75hN。用你本席位的仓库/独立检出读历史，不切主检出分支。

1. 核对独立检出、克隆干净，SHA/树一致。相对 a3490000，仅 docs/team 记录以及从 069c387d 出发的 2f0878ac、beef2797、ed257bfa 所改十个 skills 文件；common.sh 要保留第 6 行版本 0.5.0 和 P531 看板改动，smoke.sh 要同时保留 P533 §0f、P532 摘要六段。可在单独私有临时索引依次套用三个 skills 补丁后与候选比较，不改检出；核对其余文件无额外变化。无需重做旧反例。
2. PM 备好的宿主目录 /var/tmp/rel050-rc2.H7zljx，distrobox 通过 /run/host/var/tmp/rel050-rc2.H7zljx 访问；其中 source 是完整 Git 克隆，evidence 下有 PM 身份记录。证据在该宿主根下新建一个私有子目录，别覆盖旧件。旧成功启动范本 /run/host/var/tmp/rel050-a349.72j6GO/v219-r3.cHM5XJ/{gate.sh,in-container.sh,run.sh} 只读参考，复制到新位置后调整所有源、证据路径、SHA、树、review 目标及输出，不要原样运行。宿主没有 git，容器内有。保留同一镜像 ID fb55302168c01d2e50308c69a69d55285b90b2e6fa2594ac6cc1a3290c7153ce（Pi 1.8.0，ci 文件未变），不重建、不拉取。通过 git -C <主检出> rev-parse --show-toplevel 取得双方可见启动目录，调用 distrobox-host-exec podman 前先切到那里。只挂宿主私有 source 只读及新证据目录可写，不挂实际项目、HOME 或凭据，沿用上次隔离、禁网、锁及退出码处理。先从固定复验检出调用同一个启动器 identity 一次核对容器可写日志和实际 SHA/树，不运行产品测试。
3. 通过后原生 TEAM_GATES='bash <新驱动绝对路径> full' TEAM_REVIEW_TIMEOUT=14400 bash skills/teamsmith/scripts/team review P530 --dir /var/tmp/rel050-review-rc2.1Z75hN --branch 0ff894545827606dc843080500f3737ae8f7139b 一次。持宿主机器锁，使用 team_bg_run 后结束回合，通知时收结果。不轮询。容器依 D226 先 openspec validate --all，通过才 TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep </dev/null，不选段、切片或过滤，不改变内部执行方式。保留完整宿主日志、起止、各阶段实际退出码、sections.tsv、跳过/失败索引与上下文、原生记录、校验。报告实际覆盖与未测项。首个准备或执行失败即停，完整 smoke 按原生方式跑到退出。不得重跑、更换环境、执行其他检查、接触实际 PM/Pulse、改配置、推送、发布或清理。通知 PM 运行目录和后台 ID，结束时提交报告及原件位置。
