---
id: V238
title: 独立核对单文件选测与测试窗口清理
agent: dev2
deps: -
category: verify
phase: verify
change: -
specs: verification#A changed-path list selects the sections to run, or the full suite
deltas: -
branch: task/V238-maintenance-selection-and-cleanup
---

读 AGENTS、本人线程、OWNERSHIP、D294/295/303、P561 任务与报告、P558 评审和 verification/spec.md:1177–1219,1346–1352。你曾调查 P558，不是实施者；独立挑战原推断，不拿调查或作者报告当运行证据。PM 独立检出原版 /var/tmp/p561-review.ocD228 @ 48f481ab、候选 /var/tmp/p561-review.T9Vr7H @ 88da5ea5，均只读。核 git rev-parse HEAD、git status --porcelain、git diff --name-status 和 git diff --check 两版，实际文字、定义位置、窗口与隔离风险。尤其核前移后清理的真实执行是否影响后续检查。若有阻塞先报。

本轮只静态复核并准备最小私有验证，不运行。计划只比较两个版本 section-select.sh --paths skills/teamsmith/scripts/lib/common.sh 的结果和原因，候选 --check；若原已选 6d，先报反证。清理报错原版复用 PM 已核两份历史日志，见 reviews/P558.md，不重跑历史。确认哪一组既有 task-model-routing.sh --select dispatch 或 dispatch,resume 可一次覆盖 8 次调用和相关检查，保留真实执行、stderr 和窗口变化依据，不能从退出 0 推断清理成功。不执行整套、flip 或真实模型。优先复用既有隔离方式；必须保证父子私有项目、临时目录、测试终端、进程和锁、无外网，不触及真实终端或团队。当前脚本会清除 TEAM_*，不要依赖只设环境变量。

仅允许准备 mktemp -d -p /var/tmp v238.XXXXXX 下个人最小启动材料，列路径、摘要、隔离与停止条件，运行另行书面安排。禁止启动容器、任何测试或校验、选择器、产品、终端或清理，不改仓内测试和产品。只提交本人分支 docs/team/reports/V238-dev2.md，不带私有路径或会话；git diff --check 和 git diff --cached --check，带 V238 与 Agent: dev2；不推送合并。合入版等另行安排。

12:52 UTC · PM 已备宿主两份独立源码。现仅允许原验证人核启动材料 SHA-256 07b874338259264d8b80f7eb47c8777ecdde3fdd6cd641bb2fdbea1a1d2edf2c 后 team_bg_run 一次 identity，参数用 PM 私信的本次宿主目录；不进入 paths、dispatch。仅通过 distrobox-host-exec podman 使用原固定镜像、只读源码、私有可写证据、断网隔离；启动后结束本轮，完成唤醒后收取。异常留证即停，不重试、不改材料、不清理、不退回宿主运行。只提交本人报告，原件位置单独交 PM。

12:54 UTC · PM 已核 identity 原件；本人先收取并核实上一轮无异常，再仅在相同绑定原私有目录下 team_bg_run 一次 paths，命令除了 identity 改 paths 外不变。首个异常即停，不重做，不跑 dispatch，不执行任何选中段。比对全部键与原因，区分 6d 直接命中和依赖理由变化；报告保留原件摘要、未运行范围。其余限制同上。

12:58 UTC · 只做源码复审和最小补验准备。新独立只读检出 /var/tmp/p561-review.fdboa9 @ a102fbe14f3639a76b48b8a881d0f142a57f8966。核对从 88da5ea5 起的四处修正、与原版的全部差异及范围、8 处报错和新声明对单文件选择的实际影响。保留原件及失败，不重复已有对照。提出只检查新版 --check、确有必要时再比较新版单文件输出、之后单独做窗口验证的最小隔离安排。可在新私有目录准备启动材料，不改旧材料、源码、测试或现有项目，禁止启动容器、选择器、终端、测试或清理，运行另授。只交本人报告。

13:01 UTC · 已核四处差异和材料。仅在确认新版 run.sh 摘要 5811b3a195e1484983a8c9b9e4c80948d4b02a2cf7546368062f71ad75252b26 后，按私信新宿主目录运行一次 identity，保持原固定镜像及私有隔离要求。team_bg_run 启动后结束本轮，完成唤醒后收取；异常保留原件即停。禁止 check、dispatch、重跑选测、改材料、清理、重试或回退宿主。只提交本人报告。

13:03 UTC · 19859867 与原件核对通过。仅授权同一新版环境、材料和目录，核绑定后按前一步方式一次 check，只运行 section-select.sh --check。核清原 8 处、所有错误与跳过项、退出值及原件摘要，失败留证即停。禁止重试、paths、dispatch、运行任何所选测试、清理或更改环境。只提交本人报告。

13:07 UTC · 已核 ed2f7f33 与两轮原件。仅同一新版私有根、固定镜像及 5811b3a1… 未改材料，核绑定和 check.ok 后 team_bg_run 一次 dispatch，完成唤醒后收取。仅允许测试自身管理其私有终端和测试目录，不得操作现有终端、项目、共享锁、真实模型或其他环境。逐一核首轮计划中 8 次实际窗口前后与原始错误、录参、45 项关联检查以及最终服务和进程状态。只报告实际执行范围；失败、跳过、缺记录或影响不明即保留原件停止，不重试、不补跑其他组、不清理原件。只提交本人报告；合入版另授。

13:11 UTC · 候选范围已接受。仅原验证人对 PM 新备的实际合入版独立检出 /var/tmp/p561-merged.LOclLJ @ 73b7848df91916ad3ca62e97873242f9969d3295 做一次只读 Git 复核。核身份和干净度、父版 cc4fdcb5 到合入版的四个实际文件、与 a102fbe1 的内容和模式、两基线期间其余差异是否影响原证据。沿用已通过的指定范围，不执行测试、容器、清理或改其他文件。若出现不一致先报告；只提交本人报告。
