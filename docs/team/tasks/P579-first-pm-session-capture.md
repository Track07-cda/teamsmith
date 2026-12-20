---
id: P579
title: 修复新项目首次显式新开 PM 时关键回复漏存与提醒工具缺失
agent: dev-bob
deps: -
category: code
phase: apply
change: -
specs: pm-lifecycle#Key reply capture loads only into a positively identified PM
deltas: -
branch: task/P579-first-pm-session-capture
---

D311 接手实测暴露的既有行为缺陷，限恢复已批准的 PM 能力，不新增功能。先读 AGENTS、本人线程、OWNERSHIP、本条规格、key-replies 的 Complete control lines 及 A marked source、agent-self-reminder 的 PM tool availability、reviews/V253.md；只读 git show 98b977b1:docs/team/reports/V253-verify.md 的 20:08 至末节。组合版 004db741 与本基线的相关扩展和身份判定文件应相同，先核实。只在本人新任务树操作，不读现用项目数据。

真实 Pi 1.10.0 同配置、受控答复：首次显式 --fresh-pm 没有会话父目录时，session_start 相邻复核 resolvePMIdentity 因缺 sessions 失败；首请求前目录、文件和身份已正常但回复未登记、107 字节原答复标记残留、无保存，首请求 tools 也无 team_remind。仅预置空目录的显式启动和没有目录的默认 -c 两例均在文件尚不存在时成功登记、首请求有该工具、1 号原文 80 字节。观察不是原调用异常栈。原三组均保留，不得靠更改启动方式、预建目录或等到下一轮回避。

20:43 UTC · 0917d4c1 第二次独立审查退修。读 git show 3426205d:docs/team/reports/V253-verify.md 末节。仍仅 team-remind.ts 和报告。取消对 before_provider_request/onPayload 的依赖；仅用 Pi 自身的生命周期，在无提醒调用、无 onPayload 的普通对话也能恢复严格复核、登记更新和原定时检查。先核事件顺序与开销，审阅建议的 context 只是选项，勿因监听导致每次请求额外复制整段历史，勿读写会话正文、改请求或工具清单内容；也核纯 custom 开场未建目录、随后首答写入、首轮取消或结束路径。避免引入多套兜底、重试或时序猜测，不固定必须在提供方请求前恢复检查；首请求工具可见、调用前严格拒绝和正常对话后持续复核分别证明。若需扩大范围先报。核报告 18–21 与 3426205d 其余纠错，尤其 settled 先清活动不复用。沿用 20:36 静态限制、提交前后隐私检查及新专用目录回执；旧回执 PM 已核。原分支小步提交，不跑实测。

20:36 UTC · 85e0c12f 独立审查退修。读 git show e6ace149:docs/team/reports/V253-verify.md 末节及主检出 reviews/P579.md。仅限 extension/team-remind.ts 的初次登记到首次输入期间的检查时机、本人报告；若不能在此范围解决，先报告最小增量。保留现有间隔、严格刷新、执行前身份校验和失效隐藏，不得延长等待、重复试、预建目录或让后续检查沿用首次例外；不改通过审查的回复逻辑和通用身份检查。不因首条输入慢而丢失工具，不让已有会话、重载、切换、已确认目录后来消失、无首条输入、会话关闭时遗留错误状态或多份定时检查。注意原 20 秒诊断有效期，核首轮何时严格复核和更新、空闲时如何诚实显示。按源证据区分可见与可用、理论与实测。报告纠正第 65 行两处不成立的反例及对回复再核时点的表述。

沿用静态限制，另明确授权报告提交前及最终提交后各一次在本人任务树执行 bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"。仅限这项文档隐私检查，不读取名单，不泄漏路径。最终提交后以本人新建 /var/tmp 专用目录私存执行前后 HEAD、UTC、命令、输出、退出码，告知 PM 位置，不将执行后记录提前写进报告，不为此再改报告。其余不运行产品、行为测试、终端控制、容器或模型；静态提交后由原验证者复核。

20:28 UTC · 83901ae6 PM 预审退修。下段单文件限制现仅为首稿边界。另授 skills/teamsmith/extension/team-reply.ts、extension/team-remind.ts、scripts/remind-capability.mjs 的首次登记与必要传参，和原 scripts/reply-capture.mjs 共享路径判断。先读主检出 reviews/P579.md。撤去三套目录集合、微任务和重复遍历，不再猜测首次调用或假定模块互相独立。用 Pi 1.10.0 实际 session_start 的明确启动原因区分首次登记和后续操作；只限首次登记允许尚不存在的合法会话父目录，不能传染到恢复、写入、其他回调或提醒调用。核目录尚不存在时首次 recover 是否应进入；不能因首次注册断言成功就在不确定身份下碰旧记录，已有会话仍须正常恢复。用同一共享实现，不改通用目录判定或写 Pi 的目录。不改注入、发送提醒、消息清理与保存规则。只改必要文件，新增触点说明原因。核现有测试是否依赖原函数形状，若需另改测试先报。仍仅静态，不运行产品/测试/会话/模型，保留首稿历史并修订报告，以真实检查结果为准，不预写通过。报告精简，删空评审自评。本人工作树及其余限制不变。

首稿仅改 skills/teamsmith/scripts/reply-capture.mjs 内共用的首次持久会话路径判断及必要局部辅助和本人报告。优先最小、只读、通用的修正，核清两个调用方及其它消费者。不得全局放宽 safeDirectory、引入固定等待、伪造或写入 Pi 的会话目录、忽略所有 ENOENT 或向未证实 PM 授权。保持对非持久、非规范、已有符号链接或非目录、文件类型和归属异常、错误项目或进程、配置/状态不符的拒绝，尤其说明如何避免在已激活后目录丢失时仍放行。保留既有身份再核、所有权、写入、重载和生命周期语义；若单文件不能安全实现先报告边界与最小增量，不擅改别处。复用 V253 留存的三组及现有反例，勿加新检查套件或产品测试分支。

本轮仅静态阅读和开发。命令：git diff --check、git diff --cached --check、/usr/local/bin/node --check skills/teamsmith/scripts/reply-capture.mjs。不能运行产品、行为测试、Pi、模型、容器、联网或操作终端，不触及用户安装、配置、提醒、真实会话和其它检出。实现和 docs/team/reports/P579-dev-bob.md 分步提交，含 P579 与 Agent: dev-bob；报告列影响和未验证边界、错误与反例、真实命令及退出码，不附真实身份或私人路径。仅本地分支，不推不合；非作者独立核验另派。
