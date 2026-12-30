---
id: V273
title: 独立核对 0.5.2 候选范围并准备本地真实 PM 验证
agent: verify
deps: P604
category: verify
phase: opsx-verify
change: -
specs: init-skill#One version source, unchanged fingerprint scope
branch: task/V273-release-052-candidate
---

07:50 UTC · 原件核对时请单独勘误：b27721d83 称“空系统记录”不准确，不改原文。PM 对原件第 4 行只读元数据，整行 22704 字节，空的是 content 字段；另有 sections 八项、toolsAdded 七项。请独立核实并说明这些分项与实际外发系统指引的关系，区分声明和真正调用，不输出正文。不要把整条记录写成空白或额外用户问答。若追加对照已完成则仅补这处，不重复其余部分。原有失败和材料均保留，不重发。

07:47 UTC · **只用本次留存原件补核，不再发请求。** 先把本次 run 退出 1 和首错按原任务完整留证、独立判因并提交；再另笔追加原件复核，已核过且有证据的部分不重复做。不得改原脚本、运行目录、请求响应、会话、判断结果或原清单，不重启容器、转发、PM、模型、工作站窗口或服务，不调用其他测试。不访问凭据，不在输出中展示请求/响应原文、私有地址或思考内容。

1. 核实际消息角色、编号与前后关系，逐条说明是否计入一问一答；如有系统记录，独立确认来源、位置和作用，与实际模型收到的内容对照，不许宽泛忽略非用户行。只允许明确证实的一条系统记录在前、一个合成提问和一个正常回答紧随其后，拒绝多余输入、工具动作及追加回答。若原件不支持，明确未验。以真实输入输出、会话与日志记录和按编号读取的正文为准，不能只看摘要。
2. 先冻结原件清单。在本人全新私有目录 `mktemp -d -p /var/tmp v273-readback.XXXXXXXX`（主机侧如需用独立的同名规则目录，均 umask 077）仅为离线对照准备更正的判断副本及输出，列与 verify_saved.py 的逐项差异，除上述明确角色核对外其余检查不得删除或放宽。使用同一次会话和原始未编辑证据；会话、传输和原始正文留在外侧私有目录，不复制到项目或工作树。用已有只读核对工具补核未执行的两端原始传输对应、目标模型和授权绑定、产品 117 件是否未变，禁止实际连接；原件不足或边界不清即停。可将本次 inner-events.jsonl 的逐字节副本放到本次新建的外部私有核对目录供只读比对，核摘要。严格使用指定路径、已核程序和本次目标；不得借用任何其他项目或旧请求。
3. 分开核实实际 Pi 及会话身份、唯一请求数、模型可见答复、标记去除、来源 saved 及编号、索引增长、正文读回、PM/私有 tmux/两端/容器退出。核实容器由异常收尾停止，不写成原程序正常通过。分别判测试程序、产品行为及剩余缺口。保留原失败，不以补查覆盖。将原件与追加证据目录、清单、命令、退出码交 PM；不写公开私有路径，不启动新一轮，按原纪律仅交本人报告。

07:42 UTC · **原人只做本次一条真实 PM 测试，按证据判定后停。** PM 已核 d46620b94、58 项清单及宿主两份原件，同一容器、通道启停和隔离有效。当前仅本仓本地 0.5.2、579ade5f5，保留原工作树、隔离环境和已核脚本。先核版本、材料、原件、进程和地址绑定条件未变，尤其是本实例保留目录及其身份、原外部记录、尚无运行尝试或驱动目录，主机已准备的脚本及合成输入与本地已核文件一致。与原范围、证据不符停报。只在本人任务工作树用 team_bg_run 一次执行下段，启动后结束回合，等完成唤醒再收取。

```bash
set -euo pipefail
umask 077
export TMPDIR=/var/tmp GIT_OPTIONAL_LOCKS=0
D=/var/tmp/rel052-kit.OtKg96Tg
SUM=af9a84e583cc45e6d7dfbc46a1589306a155c339663c9953b05453b671b9f3ac
NEXT_SUM=a3d15a9cec12e203ea1e3c9aab397c1bc79b5c923784a42ce7cf1fdb4c3fef62
test "$(git branch --show-current)" = task/V273-release-052-candidate
test "$(git rev-parse HEAD)" = d46620b94dd594349d03d1af52c4844b3a99ddfb
test -z "$(git status --porcelain)"
test "$(realpath -e "$D")" = "$D"
test "$(stat -c '%d:%i:%a:%u' "$D")" = 61:494157241:700:1000
test ! -e "$D/attempt-run"
test "$(sha256sum "$D/SHA256SUMS" | cut -d' ' -f1)" = "$SUM"
(cd "$D"; a=logs/stage-active-20261230T073729Z/ACTIVE-RECEIPTS.sha256; f=logs/stage-off-20261230T073252Z/OFF-RECEIPTS.sha256; test "$(sha256sum "$a"|cut -d' ' -f1)" = f78f4d93c3d43a53c4aec97e5f10b9c4e90c6c394f7671195b928d6499ab6d60; test "$(sha256sum "$f"|cut -d' ' -f1)" = 179b8d0e1769bf312f57c57cd1a05b20db76a97b529d32a0ae172da4b5c4cc02; sha256sum --quiet -c "$a" "$f" SHA256SUMS)
printf '%s  %s\n' "$NEXT_SUM" "$D/launch-next.sh" | sha256sum -c -
bash "$D/launch-next.sh" run "$SUM"
```

只允许已核脚本在同一指定实例重核隔离与通道后，按原始方案使用 117 件候选产品新建合成团队、真实内置 PM，向绑定的本地 Qwen4 发一条既定合成输入，至多一次实际模型请求。仅验证发布前的关键回复保存，不评判项目问答。不得重新执行独立 off/active，不切换服务、不重试、不补发。失败查首错、保留现场；按 07:17 判据逐项核对全部原件、实际发送、完整内容、保存、按号读回、全部进程和容器停止结果，区分模型、产品、环境和程序问题。看不到的环节明确未验。外部原件由本人保管，限制可见范围，通知位置、清单、结论，不公开输入输出、私有地址或账户信息，不触碰任何其他服务或工作区。只追加本人报告并按末段纪律提交；不清理、不启动其他检查、打包或发布。

07:36 UTC · **只执行同一容器的通道检查 active 一次，零模型请求。** PM 已核前一轮 43 份原件、11 个实际挂载及停止；更正后的脚本仅 685 行一字节变动。原任务原人，只在上一节更正报告提交之后执行；先核本人已提交报告、工作树、候选和身份记录与上次相符。按 07:32 同样纪律，检查原件后从本人工作树用 team_bg_run 执行下段一次并结束回合，完成后再收取，不能连带下一步。

```bash
set -euo pipefail
umask 077
export TMPDIR=/var/tmp GIT_OPTIONAL_LOCKS=0
D=/var/tmp/rel052-kit.OtKg96Tg
SUM=af9a84e583cc45e6d7dfbc46a1589306a155c339663c9953b05453b671b9f3ac
NEXT_SUM=a3d15a9cec12e203ea1e3c9aab397c1bc79b5c923784a42ce7cf1fdb4c3fef62
test "$(git branch --show-current)" = task/V273-release-052-candidate
test -z "$(git status --porcelain)"
test "$(realpath -e "$D")" = "$D"
test "$(stat -c '%d:%i:%a:%u' "$D")" = 61:494157241:700:1000
test ! -e "$D/attempt-active" && test ! -e "$D/attempt-run"
test "$(sha256sum "$D/SHA256SUMS" | cut -d' ' -f1)" = "$SUM"
(cd "$D"; f=logs/stage-off-20261230T073252Z/OFF-RECEIPTS.sha256; test "$(sha256sum "$f"|cut -d' ' -f1)" = 179b8d0e1769bf312f57c57cd1a05b20db76a97b529d32a0ae172da4b5c4cc02; sha256sum --quiet -c "$f"; sha256sum --quiet -c SHA256SUMS)
printf '%s  %s\n' "$NEXT_SUM" "$D/launch-next.sh" | sha256sum -c -
bash "$D/launch-next.sh" active "$SUM"
```

仅可用上述脚本按原绑定间接使用本地 Qwen4 目标，禁止显示地址、读取凭据、启动 Pi、提交任何业务请求或接入其他服务；不重新执行独立 off。核同一镜像和容器、挂载与身份、仅授权路径开闭前后、两端进程退出、零转发零尝试和最终停止证据；不以退出码代替检查。未满足即停报首错，保留原件，不试其他方法。固定记录、只追加本人报告与提交纪律不变；不清理、不发布。

07:34 UTC · **在 off 报告提交后，补一处测试程序自身的路径核对，仅静态修正。** 不重跑 off、不执行 active 或 run。PM 核原件发现 `launch.sh:616` 和 `seed_git_distrobox.py:10` 创建的是 v273-seed-git，后两步共用的 `launch.sh:685` 仍要求 v253-seed-git，合法目录会被拒。先自行核对本次实际保存的目录身份和这三处，证据不符停报。保留原目录中所有文件、139 项清单、off 现场和日志，勿改名。只可在同一私有根新增 `launch-next.sh`，与原 launch.sh 逐字比仅修 685 这一处前缀，其余不变，原清单仍必须校验。核静态语法、确切差异、同类旧引用和新文件摘要；连同后续调用前将如何核定新文件一并回复。如其他阻断另报；不运行脚本，不查看服务、绑定或容器，不修改产品。按本任务末段要求单独追加报告，后续由 PM 复核再安排。

07:32 UTC · **只执行断网隔离检查 off 一次**。原人原任务 c9d4fe411 之后仅追加本人报告。PM 已核清单及可见范围，材料另存。按下面固定命令先只读核对身份、版本、干净度、材料无变化、无先前状态。确认满足原文和 AGENTS 隔离纪律后，从原任务工作树用 team_bg_run 一次运行下段并结束本回合，完成唤醒后再收取。不可串入下一步。

```bash
set -euo pipefail
umask 077
export TMPDIR=/var/tmp GIT_OPTIONAL_LOCKS=0
D=/var/tmp/rel052-kit.OtKg96Tg
SUM=af9a84e583cc45e6d7dfbc46a1589306a155c339663c9953b05453b671b9f3ac
test "$(git branch --show-current)" = task/V273-release-052-candidate
test "$(git rev-parse HEAD)" = c9d4fe41171c5a4e6d81f82328c3f305e2b548cd
test -z "$(git status --porcelain)"
test "$(realpath -e "$D")" = "$D"
test "$(stat -c '%d:%i:%a:%u' "$D")" = 61:494157241:700:1000
test ! -e "$D/state" && test ! -e "$D/attempt-off"
test "$(sha256sum "$D/SHA256SUMS" | cut -d' ' -f1)" = "$SUM"
(cd "$D"; sha256sum --quiet -c SHA256SUMS)
bash "$D/launch.sh" off "$SUM"
```

仅允许通过 distrobox-host-exec 使用指定本地镜像，创建本轮合成项目、空目录和唯一断网容器，核实际挂载、可见文件、用户、进程、工具、网络和无模型通道，并停止该容器留存。先核实际结果再报，不以完成行代替证据。核固定源码、11 个挂载和 117 文件、断网、零业务请求、前后身份和停止证据；只凭镜像标识不能宣称实际运行版本。任何异常先停报首错，不改材料、不重跑。记录中不得包含凭据，不查绑定，不启动 Pi、模型、active/run、其他检查、清理、推送或发布。交回私有原件路径、清单与结果，公开报告只含可公开摘要。仍按末段本人报告和提交纪律。

07:17 UTC · **接受 82e7c7f63 的草案。原审阅人续交这一问的可执行材料，然后停。** 只作静态准备，不启动实例、通道或推理。PM 核过六份草案和 117 件来源，已另存清单和原件。原目录 `/var/tmp/rel052-live.LRoJMANW`（61:494134808:700:1000）与本任务最初指定的候选副本、身份、版本不变。下列是来源对照，不重做版本审查。

```bash
export TMPDIR=/var/tmp GIT_OPTIONAL_LOCKS=0
umask 077
git branch --show-current && git rev-parse HEAD # task/V273-release-052-candidate 82e7c7f63216ccd3729c723a7ca2716586611d66
draft=/var/tmp/rel052-live.LRoJMANW
(cd "$draft" && sha256sum SHA256SUMS && sha256sum -c SHA256SUMS) # 75939dad4c3e74faad80a9b70a140c21675c3f01161d60ce204327bcd22a3e21
kit=../../.pi/team/state/evidence/P576/301fe408/V253-D329-static/kit
sha256sum "$kit/SHA256SUMS" # fb76ee0f2b76bbc2362e1e8db0241a040927e269c13f8022cce4fe9f5f296f4f
```

- 只在 `mktemp -d -p /var/tmp rel052-kit.XXXXXXXX` 新建最小材料。沿用上面 kit 的已审核空环境、只读挂载、断网/通道/实测及退出核对实现，不造新框架。只读其脚本、清单和 source.json 的镜像编号，按清单核所取文件，不取其包、旧项目、提示、运行原件或其他材料。可将草案所列产品文件从候选固定 Git 对象导出到新私有目录供将来只读装入，逐项核全 117 件；按现有隔离方法选择容器内位置，禁止引入真实源码检出、用户配置、凭据、旧地址或项目历史。本人独立保管验收材料、判读与证据，PM 在容器外私存核收。产品、测试项目、通道套接字、证据与判读分开；容器不能看到测试答案、外部控制、验收脚本和原件。
- PM 限定使用现存镜像 `81b6caa977d046d202115178751b059ccd1696b4fa188084bb5287a63fc5466c`（Pi 1.10.0、Node 24.22.1，实际来源和工具版本在下一阶段核），本地 `Qwen4-35B-A3B-FP8`。不得拉取或更新。后续实际服务目标只允许沿用已核 D329 launch.sh:534–539 的摘要绑定和间接注入方式；现在不读、不复制绑定文件，不接触服务、不查宿主和容器。通道预检不运行 Pi、零推理；真实阶段发问前无请求，不允许启动自发请求、并发、自动重试、工具后续、跳转或改服务。由外侧实际限制同一轮至多一次，失败后不重发。证据不得记录认证内容，不公开内部地址。镜像、工具与服务条件无法确认则报缺口。
- 运行目标限原计划的一问一答，用候选产品新建项目和内置真实 PM。注意 `up --print` 包括提示原文，应对照最后渲染的实际参数与运行身份，不在整份输出搜索 @；不依赖抓住短暂进程标题，优先用既有启动记录、实际可执行文件、会话和加载登记交叉核实。核初始为空、实际请求与响应、会话字节、最新来源 saved 及编号、存储增加、按号读回和退出。使用同一私有 tmux，不调用真实工作站窗口；不要假设默认服务、时间或准备就绪。无需模型解释、推理正文或业务问答。对照 `replies.mjs`、`reply-capture.mjs` 实际格式。若草案与实现不符，保留草案原文，只改新副本并交差异。测试程序错误不能判断产品失败。
- 本次只准静态语法、来源、文件、清单检查和身份核对。交可供 PM 审核的完整固定材料、三阶段调用方式、改动范围与实际缺口。无共享锁、无宿主运行产品、不访问设备/容器、模型或网络，不清理现场，不运行发布测试。主检出只读；本人工作树只追加原报告并按末段纪律提交，通知固定版本、位置、身份、清单摘要。后续 PM 核材料后先安排 off，再核同一实例的 active，最后只发一次真实请求。异常按 D332 先查原因，绝不重跑已完成的业务项。

07:06 UTC · 不打断静态准备。原报告 dd5166d56:32 把两份报告称为产品合入提交。请在准备报告前独立追加一笔勘误，保留原文：用 `git diff-tree -r --no-commit-id --name-status 340b506ac` 及同命令 bc2daff61 明确这两笔仅为复核报告。用 `git ls-tree -r --name-only 579ade5f5 -- skills/teamsmith/{extension/team-chat-exchange.ts,scripts/chat-launch.mjs,extension/team-chat-launch.ts,scripts/chat-exchange.mjs}` 和已核起点/全部差异说明候选范围，不用非祖先关系断言不存在合并后的功能。无需重跑其他检查。其余范围不变。

**只核候选原文并准备，尚不启动任何测试。** 依据 D285、D289–290、D311、D317、D330、D332、D335、D337。先读主检出 AGENTS、本人线程、OWNERSHIP、P604、milestones/0.5.2、reviews/{release-0.5.2,V253} 的现行结论、RELEASE-PUBLIC 和原发布记录供比较。后续 0.6.0 不属于此版本，不能用当前 dev 作待验来源。P604 作者 dev，本人未实施。当前规则优先于旧示例，尤其不用旧测试模型、主机进程空间或共享锁。

在 PM 备好的只读副本核对本版和单独报告。前后各核路径、身份、HEAD 及树、干净度含忽略项。异常即停报。
```bash
export GIT_OPTIONAL_LOCKS=0 TMPDIR=/var/tmp
cd /var/tmp/p604-source.2n2QDfmO
realpath -e . && stat -c '%d:%i:%a:%u' .  # 61:494117584:700:1000
git status --porcelain --ignored
git rev-parse HEAD 'HEAD^{tree}' 'HEAD^' 'HEAD^^'
# 579ade5f5c36f0bac6415089fd746efa852a305d / efd8733bed109efb584b205427b240ff3ba0b1c8
# acfee96429c2d27112f99f890e3861473bc8526a / c7caef7a9e1fe8c6cfde8c1d28ddbb000762231d
git diff --check c7caef7a9 HEAD
git diff --name-status c7caef7a9 HEAD
git diff c7caef7a9 HEAD
git diff --exit-code acfee9642 HEAD -- ':!docs/team/reports/P604-dev.md'
git ls-files 'skills/*/CHANGELOG.md'
```
1. 核 P604 八件版本改动与作者报告、实际来源及用户能做什么，确认无后续代码；核 docs、正式规格与已合入变更记录的边界。重点看 memory-and-deps 正式规格 :746 与 recommend-magic-context 的替换项及 D335，区分待定稿、实际版本差异、发布检查要求和安装包影响。不代改规格、不能把旧答问题或历史检索列作通过。先交版本对照结论和依据，发现阻断则明确影响；只查事实，不额外重复功能测试。
2. 确认无版本错误再准备最小实测。只读 `skills/teamsmith/tests/live-capture-probe.sh`、V244 的目标及 V253 12-29 05:22–06:16 的隔离方法。需要时仅只读本项目 P576/301fe408/V253-D329-static 已核的隔离驱动源文件，不取真实对话、模型输入输出、凭据或其他测试答案。仅用 `umask 077; mktemp -d -p /var/tmp rel052-live.XXXXXXXX` 建个人空目录，准备临时材料、做静态语法检查。提交可供 PM 核的精确步骤和缺口，不执行。不得照抄旧服务、路径或旧日志。先定如何从固定候选装入产品、核每个实际来源与身份，再验证断网隔离和唯一模型通道；运行前由 PM 固定版本、材料与许可。

目标仅一个独立临时团队中的真实新 PM、**一条**合成请求、按真实保存和按号读取核关键答复、退出。只在一次性隔离容器内，独立 PID、tmux、项目和 Git，外部保管证据与判定，不给测试模型评分答案；只用本地 Qwen4 及已核实服务，任何不符停报。遵守 AGENTS 的隔离和清理要求。当前严禁启动或检查容器、运行产品、Pi、模型、联网、调用安装或打包、构建、完整检查、OpenSpec、team review、标签、远端、修改现有目录或清理原件。新一轮核实前不能复用旧环境，不在宿主试。未授权正式发布。

只在本人工作树新增和追加 docs/team/reports/V273-verify.md。版本审查与准备分笔提交，第一笔后立即告知 PM 可核 SHA 和未验项，不必等全部准备。留个人目录和证据清单，通知 PM 位置及后续需要，公开记录不含私有路径、真实地址或内容。命令、关键输出、退出码、结论、未验证范围如实列明。每笔核 pwd、git branch --show-current、git diff --cached --check 及暂存范围，含 V273 和 Agent: verify。提交前后各执行下行，后一次结果随通知。缺证据或问题写 BLOCKED: 报 PM，不盲试、不合并推送。
```bash
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
