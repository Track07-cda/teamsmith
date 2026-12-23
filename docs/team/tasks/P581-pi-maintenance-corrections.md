---
id: P581
title: 精简 Pi 兼容说明并勘误测试文字与运行说明
agent: dev-bob
deps: P574,V247,V250
category: docs
phase: apply
change: -
specs: agent-adapters#The adapter template contract is enforced, not guessed
deltas: -
branch: task/P581-pi-maintenance-corrections
---

12-23 06:32 UTC · 复现后 PM 明确返修，原作者原会话继续。先读 git show 9c5cff3aa:docs/team/reports/V258-dev.md 前 36 行：6i 模拟 PM 的脚本退出后仍留活子进程，不能追认原 40172 来源。仅修 79fc3b8d 的 smoke.sh:5320–5327 直接后台 fake-pm-name 场景及本人报告，保持同一真实进程、配置脚本名为真/另一名为假的两项正反证据。优先用不产生长时子进程的最简现有机制，保留脚本身份，不把命令行换成只有 sleep，不假造 ps；确保准备失败即停、非预期退出报错、仅收回本次对象并核实。不能增加等待掩盖残留、批量杀进程、吞错或放宽检查。不动其它进程、Git 或第 32 组。本轮仅前次允许的静态命令、报告及本地小提交，禁止运行实验/套件，修后由非作者单独对照。

2026-12-23 D318 · 仅本段取代下方旧轮次范围；仍由本人从 12f587f06eb4 原分支按原会话继续。先读主检出最新任务书、OWNERSHIP、reviews/V256.md 与 git show b22e42cb871a:docs/team/reports/V256-dev3.md 第 192 行起。只改 skills/teamsmith/tests/smoke.sh 第 2 组两处临时 Git 准备和本人报告。原三处勘误保留。复用已有准备方式，显式给 foreign、probe-repo 各自的空提交提供合成身份，不能依赖或写入用户 Git 配置；原有建库及首次提交命令的失败必须明确报错、停止依赖该准备的步骤并使测试失败，不加新组或新检查器。保持无 tmux 时原有断言适用范围。静态查同类问题，超范围只报告。

并行只读梳理 15 个已跑分组启动长时进程和回收方式，特别是 6i 的 fake-pm-name 等。仅 40172、sleep、S 不能归因；列最小隔离对照和取证建议，交非作者独立验证。取得实际来源证据并由 PM 明确返修前不改进程相关行，不加等待、放宽后检、批量杀进程或改产品。不得接触原始私存现场。准许静读源码与记录、bash -n skills/teamsmith/tests/smoke.sh、git diff --check、git diff --cached --check、约定隐私检查（报告提交前后 ledger-ban）。本轮不跑产品、套件、容器、模型或真实 Git 实验，不动用户设置和其他目录，不推送、合并。每个可核点小提交含 P581 与 Agent: dev-bob，报告补范围、证据、后续与未验边界；先交 Git 修订，不等定位结果。只读交接后停。

09:39 UTC · 5206fb392a83 二审退回。仅在原分支改参考页与本人报告，静态阅读 git show ba5138e47e66:docs/team/reports/V256-dev3.md 的第二轮全部四点、实际执行代码与同页关联表述。只读活动核查不要触发巡检；两路通知并存要分别核实际送达内容，不能把收件行与摘要文件逐字节比较；正确区分脚本正文、Bash 的 $0、程序实际收到的参数或文件路径；PM 预览的迁移分支与入口副作用、自定义 PM 对 session_id 的约束。不要照抄旧注释；用最短可操作表述替换，删掉没必要或无法保证的绝对说法，不再扩展教程。保留已核通过部分和历史事实。更正本人报告中已失效的描述，按下文静态检查及交付，勿跑产品、套件或容器。

09:10 UTC · a86ee244e2fd 经非作者静态核对退回。原任务原分支，只许改 skills/teamsmith/references/agent-adapters.md 和本人报告。用 git show a67bcca5ed86:docs/team/reports/V256-dev3.md 逐项核四处与同页同类文字（含表格、现用清单、历史示例前后）：内置和自定义通知路径、预览无文件与真派单的区别、PM/worker 启动扩展和新旧身份选择、日志未匹配与读取失败的区别。删矛盾和不适用指令，保留有用信息和历史事实，勿扩大承诺或更改测试。兼顾 P584 尚未实施，别写绕过审批的操作提示。报告更正通知与排队行号，标明依据的提交，复核原测试要求和本轮实际差异。按下文既有静态检查和交付纪律，不执行产品、套件、模型或容器；交回原验证人。此前其余修订保留。

08:13 UTC · PM 对 85ea9d81508b 源码复核退回，原任务原分支。只修 SKILL.md 原适配段里 “not a public extension point” 在 not a 后换行，smoke.sh:12694–12703,12820–12827 是逐字查整段，不会合并空白。写成自然短句，保留全套要求，顺手改同段 “all seven empty keeps” 的语法。另核 references/agent-adapters.md:265–273 两种接收方式实际重复同一个命令，第二个注释与命令不符；在原说明范围内删重复，保留可用的推荐方式与既有兼容说明，不新造示例。只静态复读原有检查，其余文件、测试、行为不改。补报告，按原定检查交付，上一版未实际跑产品测试，不声称已实测失败。

先读 AGENTS.md、同源 worker 页、本人线程、OWNERSHIP 和本任务全部内容。仅在本人工作树及本任务分支。从 dev 的 D316 记录出发。按已审结论做有限文字修正。

仅按现有规格作勘误。先读 D311、D316、P574、V247 后半及 V250，核现行 agent-adapters 的 The contract promises Pi; the launch and notify seam is an internal frozen seam、panel 的活动列和 verification 的验收排队条款。不要改运行逻辑。按下面三步分别提交，写清减掉什么、保留什么及依据。

1. 仅 skills/teamsmith/SKILL.md 的适配说明及 references/agent-adapters.md：按 V247 保留七项旧设置、三张参数表、Pi 承诺与冻结边界、入口与能力差异，消除重复步骤。两段与当前解析矛盾的旧示例只作历史参考，别教用户照抄；不许诺自定义命令一定不是 Pi、通知模型必等于本次启动模型等。保留旧项目可用信息，不能改帮助或脚本。
2. 按 V250 仅 SKILL.md 活动说明、references/{protocol,workflows,troubleshooting}.md 中活动和排队误述。对照实际初始化、交互和文本设置优先级，区分活动与巡检、记录与实际持锁；以正确详段为准删重，别改默认值、模板、协议其他内容、配置键或旧版本事实。注意 P576 另有未合入的 SKILL、workflows 等段，不带入、不动接手指示。
3. 仅 tests/smoke.sh 原 6g、7b、12b-h0b 三处说明的六个反引号，依 V250 的原文定位，不动变量展开、判断、样本、排序、分组或输出过滤。不得新增检查或跳过。报告列实际行号、每处前后及非作者隔离补验范围。

准许 git diff --check、bash -n skills/teamsmith/tests/smoke.sh 及源文件逐段核对，核 smoke.sh 仅三处各删除两个反引号。禁止运行产品、测试套件、容器和真实项目检查，非作者另在独立环境核原分组、原始错误及说明。只写上述路径及本人报告，不替 P576 改动或绕过现有断言。

交 docs/team/reports/P581-dev-bob.md：结论、可定位证据、未验边界和下一步；不预填检查结果。仅本地静态阅读、上述指定命令、git diff --check、git diff --cached --check、范围和公开隐私检查；报告提交前后按项目约定核对 ledger-ban。禁止访问凭据、其他项目、其他工作树、实际会话、在用配置、网络或模型，不改环境，不合并推送。每步小提交，含 P581 与 Agent: dev-bob 尾注。异常保留证据，清理自己的临时物，通知 PM 后停。
