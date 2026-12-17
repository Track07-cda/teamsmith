---
id: P551
title: 解除普通验收与临时目录清理对维护测试的依赖
agent: dev2
deps: P544,V226,P545,P546,V229
category: code
phase: apply
change: separate-maintenance-tests
specs: verification,init-skill
deltas: -
branch: task/P551-separate-maintenance-runtime
---

仅实施已审 separate-maintenance-tests/tasks.md 1.1–1.2。先读 AGENTS、本人线程、OWNERSHIP、D293/D294/D300/D301、P543、P544、V226 报告和 reviews/separate-maintenance-tests-proposal.md 的 ACCEPTED，按 openspec-apply-change 阅读本变更和涉及的现行规格。先做 openspec status --change separate-maintenance-tests --json 和 openspec instructions apply --change separate-maintenance-tests --json。用户已明确两项均 A；设计中的待定状态以 D300 为准。先在本人报告记实际合入版本、剩余读取点和调用路径（设计第 4 节），以 dev 上 P545 74447d25、P546 841a3729、P550 1ed65a60 为准，不读撤销草稿。核准后直接小步实施。普通项目与维护源码严格按本变更设计和条文，复用既有入口，不另建一套清理工具。遇需改变锁行为、未定的产品取舍或范围外写入，明确 BLOCKED 附位置交回。

只改 skills/teamsmith/ 下 scripts/lib/{common,cmd-review,cmd-status,cmd-watch,cmd-agents,cmd-project}.sh 中 1.1–1.2 涉及的运行、目录和提示调用点，以及 tests/tmp-hygiene.sh、设计所列源码维护助手 tests/tmp-hygiene-checks.sh、tests/{smoke.sh,section-paths.tsv,lib/tmp-root.sh} 中原 §40 及其直接调用。仅更新已有检查与调用，不增加检查组。先解除运行依赖，再拆维护部分。严禁改 gate-lock.sh 或锁行为、项目命令、清理权限以外的运行逻辑。1.3 文档和帮助、2.1 包清单、3 独立验证另派。A28 同期处理另一变更，禁止改 specs、变更工件（含 tasks.md）、其它文档或安装包。不要把未验证的事项勾成完成。

本轮验收命令替代默认全套，仅静态走读、改动 shell 的 bash -n、git diff --check 和 Git 范围核查。所有行为验收均另交非实施人集中在私有环境，正常样包只装一次。禁止运行测试或脚本样例、review、清理、tmux 操作、删除目录、容器、打包、安装、模型或获取共享锁；不操作任何现用项目或真实数据。在本人工作树小步提交 P551 与 Agent: dev2；仅交 docs/team/reports/P551-dev2.md，列真实改动、原始静态结果、未验证范围、后续接入点，禁本机用户名/其他项目/凭据。不得推送、合并或改中央记录。

06:03 UTC · 已核 00df0283。原分支继续 1.2，不重做 e96e8cdb。补授权 skills/teamsmith/tests/loop-inventory.tsv 仅原 66–69 行 tmp-hygiene.sh 的四条登记，随自检移至 tmp-hygiene-checks.sh 对应文件和行号。保留四条原顺序、原循环上限、逐字锚点和双向检查，不增删项、不改检查器。报告保留发现和解决依据；原其余限制不变，仍只静态，不执行清理、测试或样本。

07:07 UTC · 续原任务，仅 1.2 返修。读 07d7742c:docs/team/reports/V234-dev-bob.md 与 PM reviews/V234.md 的完整处置。明确 smoke.sh 原 §6b:3893、§34c:21166 两处直接调用属于原范围，仅随清理入口改动保留原强度，不触碰 §19。W2 保留 P122 逐条跳过的已有行为，文字由 P554 处理。按 R1–R8/W1/W3/W4 反馈逐一给处理依据和最小修改，不扩到其他场景。仍仅静态，任何运行验证均另派。

07:44 UTC · 续 P551，仅 1.2。完整读 ed083339:docs/team/reports/V234-dev-bob.md 末两节及主检出 reviews/V234.md。以 2219f0a8 为起点，先隔离所有维护自检（独立空配置、物理目录及模拟终端在任何可能产生副作用前须确认，准备失败即停，尤其 foreign 和 tmuxtouch），再修复复审剩余的占用、配置与命令重放、归属、年龄、监听路径、测试调用及收养条件。依据实际可观察证据区分无匹配与查询失败，不允许把所有非零或空结果当空闲，不得扩大删除范围。优先简化/替换原实现，不增加检查组、产品测试开关或另建清理器。共用配置加载如需改其他入口语义，先报告 BLOCKED，不自行扩大范围。保留 1.1、P554/W2、已修项及第 19 段。仅原分支、原文件权限及静态检查，绝不运行清理、自检、样例或其他测试，无真实数据操作。原报告追加逐项依据和剩余限制，分步提交。

08:16 UTC · 续原 P551 1.2，从 e7b97414 起。先读 3638ceb0:docs/team/reports/V234-dev-bob.md 第三轮末节及主检出 reviews/V234.md。只修该轮已证实的两处运行问题及三组原检查误判：同一进程的描述符可读性与枚举失败、单次归属清单与打印/执行一致（先分归属再统计，不按路径内空白拆字段），以及 §6b、仅异仓/缺失证据的结果对照、PID 1 与其他收养情形。优先删除冗余扫描和不可靠的自查，保留实际保护；仅有 PID 时不虚构占用类型。按原规则处理故障未形成的情况；不要把本机 ss/lsof 格式等未观察的假设改成新功能或再加检查。保留 1.1、W2 及已解决项，禁止改第 19 段或接触真实现场。仍仅原文件授权与原静态命令，绝不执行产品、样例、测试、自检、清理、打包或建样本。按运行修正与测试修正分别提交，原报告逐项写明证据与待实测边界。

10:00 UTC · 续原 P551，自 3ee3b9f7 起，V235 首轮源码 §40 失败。先读主检出 reviews/V235.md 和 .pi/team/state/evidence/P555/e3941c18/section40/{section40.log,observed/p122-flip.log,observed/p314-docs.log}，只读，不查看其它项目或真实进程。e3941c18 的两个 tmp-hygiene 脚本与本分支逐字相同。范围：（1）仅在 tests/tmp-hygiene-checks.sh 修文档检查误报，原 config.md:370 是冻结锁的历史兼容说明，不是默认临时根；勿改正确文档、不得删掉原检测或用行号/整份文件豁免，保留原错误示例可检出。（2）仅从源码和本批记录分析 P122 的三处失败。区分实际观测与推测：反例日志明确 proc 路径未证明空闲，环境没有 lsof；不能仅据此假定真实进程类型、正常组同因或认定产品有错。请指出哪些分支会产生此结果、最小还缺什么事实、能否复用旧包、如何不重跑整段补证。此轮不改运行逻辑、主测试、样例或产品；不能把不可读判为空闲，不能放宽删除条件。只允许本人报告、上述文档检查脚本；仅原静态命令，不执行产品、测试、样例、清理、自检、容器、打包、安装、取锁或建样本。修正单独提交，原报告追加结论。

10:04 UTC · 6d328e4b 的 P122 分析已收，不需要重复。仅精简 edc7f0fe 中为删一个固定字符串写的 while : 循环，用 Bash 内建的全量字面串替换即可；保留同行其他错误路径检查，不改其它规则、不改正确的文档或运行逻辑、不扩大文件范围。同步修正文中“未改测试”的不准确表述（改了维护检查，未改清理行为），仅原静态检查，不运行测试/样本/清理。交付后由 PM 整合。

10:11 UTC · 原 P551 从 88d99c04 续办 1.2，仅 skills/teamsmith/tests/tmp-hygiene.sh 占用扫描及本人报告。先读主检出 reviews/V235.md 末节和 .pi/team/state/evidence/P555/e3941c18/p122-preview/ 的 scan.trace、sweep.stdout、sweep.rc、before/after。复现的两个单线程 Z 进程已退出，不持有目录，但 cwd/exe 读取失败把整次扫描判成不完整。按 verification 变更条文 “no live process” 最小修正，限能确证已完全退出的对象；不能凭 PID、PPID、单一 Z（主线程已退但仍有存活线程）、读取失败、解析不完整或读不到启动时刻就豁免，也不能将 _proc_alive 的任意非零当作退出证明。保持现有真实占用、活进程不可读和不确定时的保护及备用查询，避免新增逐进程外部命令、生产测试开关或第二套扫描；复用已有解析和原 P122 验收，不加测试组。注意进程名有空格、括号或换行时不得误判，原有自查与一致性不得减弱。不改维护助手、测试、规格或其他逻辑。仅 bash -n 该脚本、Git 只读范围/差异检查，严禁观察真实进程、运行脚本或样本、清理、打包、安装或自检。分步提交、报告说明已证情形、仍保留的拒绝、版本影响与最小复核建议。

10:18 UTC · 626622f8 复审仅余 _proc_stat_snapshot 读取分隔符问题（reviews/V235.md 末节）。仅在该次 read 明确按空格分列，避免受项目 IFS 影响，不改全局、配置或其它产品行；同步本人报告。沿用 10:11 静态检查与禁止执行范围，不新增测试。

10:53 UTC · 55d32159 续办。先读主检出 reviews/V235.md 末节及 .pi/team/state/evidence/P555/9efc6eee/usage/ 下 r/meta/{machine,config.status,override.status,plain.status}、r/custom/.pi/team/config.sh。实装中配置修改 IFS 后既在 common.sh:962–964/1102 把多个变量名读成一个，又使 tmp-hygiene.sh:862–863 无法按空格读 df 列。本次只处理两者共因：将项目配置内的分隔符变化限于配置执行期间，配置返回后恢复调用方原有状态，保持 TEAM_* 赋值、原始配置退出码和环境覆盖顺序。优先只改 skills/teamsmith/scripts/lib/common.sh 的 team_load_config 加载边界，检查 Bash 作用域、不在多个调用点打补丁，不把自定义配置改回默认，不吞错、不改 Pulse 自身或锁。若需扩大到其他逻辑或文件先 BLOCKED。只读追踪同类调用，报告列影响、最小复核与证据局限。只允许该文件及本人报告，沿用 10:11 的静态限制，仅 bash -n 所改文件、Git 范围与差异；禁实测、命令样例、清理、改配置、打包重装等。

11:13 UTC · e617830f 续办。读 fcaed472:docs/team/reports/V235-verify.md 末节与主检出 reviews/V235.md。配置修正保留。仅改 skills/teamsmith/tests/tmp-hygiene.sh:1019 清单合计标签「可回收」为「无占用」，与 :938–942 实际统计一致。不要改变计数、判断、变量或其他文案，不加测试。静态查同类显示与现有检查是否依赖旧标签，有阻塞只报告。仅 bash -n 所改文件、Git 差异与范围；不执行产品、测试、预览、清理、打包安装或修改配置。本人报告简述原件与改动边界，原任务分支小步提交。
