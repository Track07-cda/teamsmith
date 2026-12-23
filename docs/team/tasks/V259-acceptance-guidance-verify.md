---
id: V259
title: 独立核对容器验收和临时清理指引及实际开场
agent: verify
deps: P584,V257
category: verify
phase: verify
change: isolate-agent-acceptance
specs: verification,init-skill
deltas: -
branch: task/V259-acceptance-guidance-verify
---

08:58 UTC · 恢复原任务。以下新基准与限制取代旧版本、路径及旧计划。唯一独立检出为 git worktree list 中 p586-r2.xGdFUWGm，db39c1cfcea68b917abc3c44e87f9d2eed652681，树 34432a691e2b56c3fd279e2da81a62f914848c38。与 b81e83c66 比，六处指引、tasks 及作者报告共八份；适配页与基准一致。先按下文重做静态审查，核旧指引差异、新许可与 P581 是否保留，重新保存真实输出。无阻碍则继续准备新材料，原 13c,19 和自动前置不减，八场景不减。只做静审和准备，既有准备授权限于新的本人临时目录。不得直接运行旧计划，不启动容器、review、产品、实际开场、测试或模型，不写中央记录。交新材料及逐项摘要后停，执行另令。

须解决旧方案两点：按新提交的测试仓库身份和实际提交结果核验；原始输出和日志留私有目录，原生 review 的输出、参数、目录名、报错均要能安全公开，列明如何避免复制私有内容和保留真实失败码。按 V256 的只读结论，只有宿主调用子进程先切回本人的共享工作树，检查与实际验收仍以独立检出为准；不在宿主直接跑测试，不挂真实目录。仅用新候选和确需的固定对照，旧 V256 首次失败留证、补验已过且已关闭，V253 仍暂停。沿用本人原分支、工作会话与报告，不重复已完成的 P581 专项实验。

06:24 UTC · PM 核 dbdcdb1bb，先完成原静态检查，补实测前报告；如检查无异常且无阻碍，才续做以下准备，不等再次催办。只准准备材料，不运行 review、样本、产品、验收套件或容器，不执行任何推理或真实项目操作。指定检出与基线不变，按原报告 §3.1 做最小受控生成计划：用同一固定来源及必要旧版对照，区分入参、提示原文、复用未启动和停止后重启；保证每个缺页分支有可读原文和来源，不把所有无关维度做笛卡尔积，按代表组说明覆盖，避免新建通用框架。模板缺失降级及阶段/后台差异不能靠同名替代或假设。只用受控记录程序，隔离 Git/设置/身份/进程、无真实远端、无外部网络。可在本人新建 /var/tmp 私有目录准备输入和命令、校验清单；限 distrobox-host-exec 访问宿主本人精确临时目录、只读核对 V256 同一缓存镜像 ID；不联网安装，不挂原工作树或 .git 指针。

13c 的依赖含 6i、2，与尚未排查完的 V256 重合。按原计划保留 13c,19 与自动前置的范围，但先分清定向生成与选组；准备时说明如何核首提交与进程来源，不能靠删段、忽略残留或更改候选规避。独立诊断结论前不得启动选组。PM 将另行移开已有 P586.md 并授权原生命令写入；现在不得覆盖。交单次运行的具体输入/命令/预期与停止条件，不只给建议；报告注明旧项目当前提示无 P576 逐箱确认，静读不等同实测。交私有材料位置与摘要后停。

PM 指定只读独立检出为 git worktree list 中 p586-review.2Wo9Djqq，提交 b6c6780ddfb1488e908fb2bbe57f950b422a4c70，树 08479655be2ee9a86154ef128cfd2c51792f3a9b，先核身份、完整干净和额外文件。按本单 PM 指定的候选及独立检出，非作者核对 P586。先读 AGENTS、本人线程、OWNERSHIP、同源 worker 页、D226/295/317–318、P586 任务书、提案审定、V257、完整方案及其中关联的正式规格。按 openspec-verify-change（缺页按 references/openspec.md），逐项核 tasks 1.1–3.1 及设计 §4 的四组反例，报告 docs/team/reports/V259-verify.md，含完整性、正确性、一致性、分级结论、实际证据及未验边界。本人工作树只写该报告，不改候选、规格、tasks、产品、测试、原始记录。分步提交 V259、Agent: verify，仅本地；报告提交前后固定 ledger-ban、git diff --check、git diff --cached --check。

首步仅独立静态审查和后续准备。核独立检出基于 c94a79a4c 的范围、六处及有条件的第七处，逐项比对模板、备用提示、来源、缺页、恢复、现有审批和两轮交付条件，核实际路径/命令、在用副本与旧版本差异；不因文字出现即判行为成立。明确是否有矛盾、是否会使已有检查误报；反例要说明哪项事实改变判断。静态依据包括独立检出中 git diff --check c94a79a4c HEAD、bash -n skills/teamsmith/scripts/lib/common.sh、bash -n skills/teamsmith/scripts/lib/cmd-agents.sh；用 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" 做 status --change isolate-agent-acceptance --json、instructions apply --change isolate-agent-acceptance --json、validate isolate-agent-acceptance --strict --no-interactive。保留真实输出；不要在此步勾 3.1 或宣称实际开场通过。

若无阻碍，交最小可复核的原生 team review P586 计划，列出已有实际入口或等效受控生成办法、实际最小分组与前置、身份/临时数据/独立 Git 与断网、证据位置、原始记录不覆盖、收尾清理和两轮分别验证的方法，覆盖 tasks 2.2 及 3.1，不以匹配关键词、模拟输出或模型自述替代原文。项目全库校验依 D226。此步不实际运行 review、生成提示、测试套件、产品、模型、容器或真实会话，不安装联网，不访问凭据及当前项目运行数据，不重跑 V253/V256。后续实测与合入版复验须 PM 核材料后另发指令。长命令用 team_bg_run 后结束当轮，完成通知后收取。只用本人在 /var/tmp 新建的私有临时目录，原件地址单独交 PM，原件核存后及时清本人临时材料，PM 的检出由 PM 清。遇异常保留首次证据并停报，不重试、不扩范围。
