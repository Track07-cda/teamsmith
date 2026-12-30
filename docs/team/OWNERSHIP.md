# teamsmith · 目录归属（Ownership）

> **只改属于你的目录。** 需要跨目录改动 → 在报告里写 `BLOCKED:` 说明谁该改什么，交回 PM 协调。
> 未列出的目录由 PM 安排负责人。产品路径标为 PM 时只表示由 PM 协调分配，不授予 PM 实施权。

| 路径 | Owner | 说明 |
|---|---|---|
| 仅 0.5.2 `skills/teamsmith/tests/task-model-routing.sh` 原 no-shape-number 两入口判断及 `docs/team/reports/P608-dev.md` | PM 保管 | [P608](tasks/P608-release-052-config-test.md) 已交 5159fb799，仅换两项判据和报告末尾勘误，留审不写 |
| 仅 0.5.2 `skills/teamsmith/tests/{loop-inventory,section-paths}.tsv` 及 `docs/team/reports/P607-dev.md` | PM 保管 | [P607](tasks/P607-release-052-test-inventories.md) 14:08 从 c20eb5f42 交回补两处 common.sh；0e66a4502 已交，留审不写 |
| `openspec/changes/add-interaction-agent/` 中 proposal、design、tasks 和 specs/{init-skill,memory-and-deps,notify-and-inbox}/spec.md 的 D341 相关文字、`docs/team/reports/P605-dev.md` | PM 保管 | [P605](tasks/P605-pm-model-scope.md) b11ca3b4f 方案合入 792b2a853，原文复核通过。保留原分支 |
| `docs/team/reports/V274-verify.md` | verify | [V274](tasks/V274-release-052-product.md) 15:04 的 5159fb799 自检及通过并停止后的单次性能参考不变。15:39 并行只更新本版安装及打包的独立静态材料，不得安装、打包或发布 |
| 仅 0.5.2 的 `skills/teamsmith/tests/seat-interrupt.sh` 中 refuse 第⑤例、`docs/team/reports/P606-dev.md` | PM 保管 | [P606](tasks/P606-release-052-interrupt-test.md) 9fe6c485a 已交，留审不写。保留 P604，未动产品与验收环境 |
| `docs/team/reports/V273-verify.md` | PM 保管 | [V273](reviews/V273.md) 5b11f837f 已核收，原程序退出 1 保留，实际一条回复保存和读回已证实，不重发 |
| 仅 0.5.2 任务分支 `skills/teamsmith/scripts/lib/common.sh` 的配置来源 Git 归属读取、`docs/team/reports/P604-dev.md` | PM 保管 | [P604](tasks/P604-prepare-052-candidate.md) 2bdd569f3 已交，原分支保留，留审不写。P599 为不同分支的启动改动，留审不写。均不碰 V274 独立副本 |
| `docs/team/reports/P601-dev.md` | PM 保管 | [P601](tasks/P601-interaction-question-recovery.md) f470ec165 静态调查已复核，仅收录报告 |
| `docs/team/reports/V272-dev-bob.md` | PM 保管 | [V272](tasks/V272-interaction-questions-verify.md#L14) e89b4e9a5 的目录变量冲突已在 6ddd75546 更正。4c6941606 断网检查只收准备件，留原人另排；不执行、不碰发布现场 |
| `skills/teamsmith/extension/team-chat-exchange.ts`、必要时同目录 `pm-question.ts`、`skills/teamsmith/scripts/chat-exchange.mjs`、`skills/teamsmith/tests/team-inbox-watch-harness.mjs` 的原消息样本、`docs/team/reports/P600-dev3.md` | PM 保管 | [P600](tasks/P600-interaction-questions.md#L14) d40c1019d 已交，留审不写 |
| [P599 11:55](tasks/P599-interaction-launch.md#L14) chat-launch.mjs 原窗输入输出衔接、本人报告 | PM 保管 | 2e11492d5 已交，留审不写 |
| `skills/teamsmith/{scripts/lib/{common,cmd-watch}.sh,scripts/chat-launch.mjs,extension/team-reply.ts,references/{agent-adapters,config,troubleshooting}.md,tests/smoke.sh}`、`docs/team/reports/P599-dev2.md` | dev2 | [P599](tasks/P599-interaction-launch.md) 467190e49 已交同会话接题、排队状态，留审不写 |
| `docs/team/reports/V271-verify.md` | verify | [V271](tasks/V271-interaction-launch-verify.md) 340b506ac 已核合入原文；留审不写，保留原分支及未验事项 |
| `openspec/changes/recommend-magic-context/{proposal,design,tasks}.md`、其 `specs/memory-and-deps/spec.md`、`docs/team/reports/P598-dev-bob.md` | PM 保管（P598 已交） | 3330025e8 只处理 tasks.md 相邻行冲突，沿用原四处进度，其余原件由 Git 自动带入。P576 不再并写 |
| `skills/teamsmith/` 下 `scripts/team`、`scripts/lib/{cmd-config,cmd-project,cmd-bootstrap,cmd-watch,cmd-help,common,cmd-chat}.sh`、`scripts/strings/{commands,help.zh,help.en}.tsv`、`templates/{config.sh,chat-prompt.md}.tmpl`、`references/config.md`、`scripts/chat-launch.mjs`、`extension/team-chat-launch.ts`、`tests/{config-cli,task-model-routing}.sh`、`tests/lib/model-routing-{roles,expansion,boundary}.sh` 及 `tests/{help-surface,routes}.sh` 中 chat 对照；`docs/team/reports/P599-dev2.md` | dev2 | [P599](tasks/P599-interaction-launch.md) 3068272d8 已交，R1 替身复核通过，暂停写入 |
| `docs/team/reports/V270-verify.md` | PM 保管 | 9fe737ba9，P595 合入复核完成，原件收存 |
| `docs/team/reports/P597-dev.md` | PM 保管 | af29818b5 仅静态调查，未授权实现或新增资料读取 |
| `docs/team/reports/V269-dev-bob.md` | PM 保管 | 6fd554989 已交，fa6853eb9 经原人复核 |
| `docs/team/reports/V268-dev-bob.md` | PM 保管 | 4a55200d7 已交，D336 后另核 P596 增量，不授权实施 |
| `docs/team/reports/P602-dev.md` | PM 保管 | [P602](tasks/P602-current-pm-questions.md) 68a451539 原 B 审阅记录保留 |
| `openspec/changes/add-interaction-agent/` 下 `proposal.md`、`design.md`、`tasks.md`、`specs/{notify-and-inbox,memory-and-deps,agent-adapters}/spec.md` 及 `docs/team/reports/P603-dev.md` | PM 保管 | [P603](tasks/P603-independent-pm-questions.md) 已合入 b770972db，原两人均复核通过 |
| 该变更其余文件、`docs/team/reports/P596-dev.md` | PM 保管（P596 已接受） | fa6853eb9；1.1 已撤勾，P602 已关，未交接前不并写 |
| `docs/team/reports/P594-dev.md` | PM（调查已接受） | a441f48bc，独立交互 Agent 静态调查 |
| `skills/teamsmith/{references/workflows.md,SKILL.md,templates/pm-prompt.md.tmpl,templates/ROADMAP.md.tmpl}`、`skills/teamsmith-init/{SKILL.md,templates/bootstrap-prompt.md.tmpl}`、`openspec/changes/preserve-project-plans/tasks.md` 实施项、`docs/team/reports/P595-dev3.md` | PM 保管（P595 已交） | b00b04843 合入已复核，收回原写权。3.1 证据见 V270。下行只交入口说明，不交规划文字 |
| `skills/teamsmith/SKILL.md`、`skills/teamsmith-init/{SKILL.md,templates/bootstrap-prompt.md.tmpl}` | dev2 | P599 首轮退修仅日常命令和两处首次说明，不改规划文字 |
| `docs/team/reports/V266-dev-bob.md` | PM（V266 已接受） | 规划保存提案独立审阅 |
| `openspec/changes/preserve-project-plans/**`、`docs/team/reports/P592-dev.md` | PM（P592 已接受） | 提案临时写权收回，任务进度以上方 P595 为准 |
| `docs/team/reports/P591-dev.md` | PM（调查已接受） | 034587750，后续独立审阅正式方案 |
| `docs/team/reports/V265-dev-bob.md` | PM（V265 已接受） | 818bb4de8，规划复审报告 |
| docs/team/reports/P588-dev-bob.md、docs/team/reports/V262-dev2.md | PM（D322 已完成） | c969654d3 原 MIT 恢复已复核；撤回许可临时写权 |
| docs/team/reports/V264-dev2.md | PM（V264 已结束） | D323 独立方案复核 82d255674 |
| docs/team/reports/P589-dev.md、docs/team/reports/V263-dev2.md | PM（D322 调查已完成） | 只读调查及独立复核，不含实施 |
| docs/team/reports/P587-dev.md、docs/team/reports/V261-dev2.md | PM（D319 已完成） | 0260364b2 合入版已复核；撤回许可变更临时写权 |
| `openspec/changes/optional-openspec/**`、`docs/team/reports/P590-dev.md` | PM（P590 方案已接受） | D323 49cecab211f1、D324 808e68ef8、00a5fe5b8、cb20e08b9 已接受。实施与合入版复核已接受，A33 已定稿 |
| `openspec/changes/optional-openspec/**` 及其日期定稿目录，`openspec/specs/{memory-and-deps,init-skill,dispatch,verification,board-and-status,panel}/spec.md` 已审条款、`docs/team/reports/A33-dev-bob.md` | PM（A33 已接受） | D328，b21e6a106 定稿，不改 Purpose，临时写权已收回 |
| `docs/team/reports/P580-dev3.md` | PM | a3defe3bafa7 原方案记录 |
| `docs/team/reports/P585-dev3.md`、`openspec/changes/optional-openspec/tasks.md` | PM（P585 已接受） | 14586a7af 合入版通过原验证者复核；实施临时写权已收回，不影响 P576 原范围 |
| `docs/team/reports/P586-dev.md` | PM（P586 已接受） | e35ef7f36 合入复核完成，六处指引及实施进度临时写权收回 |
| `docs/team/reports/P581-dev-bob.md` | PM（P581 已接受） | b81e83c66 完成复核，说明及测试临时写权收回 |
| `docs/team/reports/P582-dev.md` | PM（P582 探索已接受） | 0ee8f8aaa4af，未改工具行为 |
| `docs/team/reports/P583-dev.md` | PM（P583 探索已接受） | 6144bf9cdce9，未运行实测 |
| `docs/team/reports/V255-dev.md` | PM（V255 已接受） | 025637b3e295，独立复审通过 |
| `openspec/changes/isolate-agent-acceptance/**`、`docs/team/reports/P584-dev.md` | PM（P584 方案及 3.1 验收已接受） | 4c6b5f93504e |
| `docs/team/reports/V256-dev3.md` | PM（V256 已接受） | 69419e973 专项验收及 6eec3c3bc 合入复核 |
| `docs/team/reports/V260-dev2.md`、`docs/team/reviews/P585.md`、`docs/team/reviews/P585-verify.log` | PM（V260 已接受） | ec04fafc3 原报告留本地；公开结论见 `reviews/V260.md`。余下副本由 PM 保管，不得进一步清理 |
| `docs/team/reports/V259-verify.md` | PM（V259 已接受） | ba16b760a 候选、6b0dec96f 合并版、7b6292489 清理回执 |
| `docs/team/reports/V258-dev.md` | agent:dev（仅 V258） | P581 两项测试准备问题的独立诊断，不替代 V256，不改候选 |
| `docs/team/reports/V257-dev3.md` | PM（V257 已接受） | f18ae2ea9acc，独立审阅通过 |
| `skills/teamsmith/scripts/{reply-capture,remind-capability}.mjs`、`skills/teamsmith/extension/{team-reply,team-remind}.ts` 首次登记与共用会话路径判断、`docs/team/reports/P579-dev-bob.md` | PM（P579 已验收） | 首次启动登记修正已合入，临时写权收回 |
| `skills/teamsmith/scripts/lib/cmd-status.sh` 收件读取与确认、`docs/team/reports/P578-dev-bob.md` | PM（P578 已验收） | 未显示新消息的已读问题已解决，临时写权收回 |
| `docs/team/reports/P571-dev.md` | PM（P571 已接受） | 全局来源静态调查，ffe90cc4 |
| `docs/team/reports/{P575-dev,P577-dev}.md` | PM（P575、P577 已接受） | 整包方案 9010b57b，合入 8e4f09ff，开发临时写权结束 |
| `openspec/changes/install-global-skills/**` 及对应日期目录、`openspec/specs/init-skill/spec.md` 五条目标要求、`docs/team/reports/A32-dev3.md` | agent:dev3（仅 A32） | D312 仅定稿已验全局安装方案 |
| `docs/team/reports/P572-dev2.md` | PM（P572 已接受） | 原方案 527f8943 |
| `docs/team/reports/V267-dev.md` | PM（V267 已接受） | D328，57f77b73a，见 reviews/V267.md，保留临时副本由 dev 保管 |
| `openspec/changes/recommend-magic-context/{proposal,design,tasks}.md`、其 `specs/{memory-and-deps,init-skill}/spec.md`、`docs/team/reports/P593-dev2.md` | PM（P593 已接受） | D328，b21e6a106；D335 拆分文字仅按上方 P598，进度保持候选原状 |
| `README.md`；`skills/teamsmith-init/{SKILL.md,references/bootstrap.md,templates/bootstrap-prompt.md.tmpl}`；`skills/teamsmith/` 下 `SKILL.md`、`scripts/lib/{common,cmd-project}.sh`、`templates/{config.sh,pm-prompt.md,memory-seed.md}.tmpl`、`references/{config,migration,memory,troubleshooting}.md`、`tests/smoke.sh`；`openspec/changes/recommend-magic-context/tasks.md` 已完成项及 `docs/team/reports/P576-dev2.md` | PM 保管（P576 已验，原人 dev2） | D335 实合 c7caef7a9，写权收回，P595 仅接上表范围。原分支保留 d8a94055b。原范围仅已审记忆、诊断及初次设置相关段，含 references/workflows.md 的接手收件顺序。12-29 退修限任务书列明的首次建单示例和同类提示文字，含 workflows.md §B、scripts/lib/{cmd-bootstrap,cmd-docs}.sh 对应提示；不改 CLI 行为，2.2 另验 |
| `docs/team/reports/P573-dev3.md`、`docs/team/reports/P574-dev-bob.md` | PM（探索已接受） | 763265c2、bf838beb，交叉审阅另交报告 |
| `docs/team/reports/V247-verify.md` | PM（V247 已接受） | dd30cb94，普通任务与 Pi 兼容范围 |
| `docs/team/reports/V248-dev-bob.md` | PM（V248 已接受） | 6d2b54bb，方案复审，不授权实施 |
| `docs/team/reports/V251-dev-bob.md` | PM（V251 已接受） | ba8fd7a9，D311 定稿与规格核对 |
| `docs/team/reports/V249-dev3.md` | PM（V249 已接受） | 0ac87364，旧逐名方案审阅 |
| `docs/team/reports/V254-dev3.md` | PM（V254 已接受） | 1d169d65，实际合入版复核 |
| `docs/team/reports/V253-verify.md` | PM 保管（V253 已验） | 350bd719d，候选、合入两次原生 review 及独立报告原文均单独保管 |
| `docs/team/reports/V252-dev3.md` | PM（V252 已接受） | e19e8031，整包方案和升级发现 |
| `docs/team/reports/V250-verify.md` | PM（V250 已接受） | 2be609e6，维护范围静态核对 |
| `package.json`、`README.md`、`skills/{teamsmith,teamsmith-init,teamsmith-worker,teamsmith-config}/SKILL.md`、`skills/teamsmith/{CHANGELOG.md,scripts/lib/common.sh}` 版本与发布说明，`docs/team/reports/P566-dev.md` | agent:dev（仅 P566） | 0.5.1 版本准备，不改行为 |
| `skills/teamsmith/references/{migration,protocol,workflows}.md` 各一处性能命令说明及 `docs/team/reports/P567-dev3.md` | agent:dev3（仅 P567） | 0.5.1 完整检查 14b 文档勘误；严禁改运行中候选或测试 |
| `skills/teamsmith/tests/task-model-routing.sh` 清理定义位置及 `docs/team/reports/P568-dev2.md` | agent:dev2（仅 P568） | 保留 P561，窗口清理置于终端隔离准备后、首个调用前 |
| `skills/teamsmith/references/config.md` 排队环境变量说明、`protocol.md` §9b-2 仓库排队、持有证明及旧版兼容三段及 `docs/team/reports/P569-dev-bob.md` | agent:dev-bob（仅 P569） | 不增配置、不改规则 |
| `skills/teamsmith/tests/{smoke.sh,perf.sh}` 的 P545⑤ 样本及性能持有记录角色，`docs/team/reports/P570-dev2.md` | agent:dev2（仅 P570） | 既有角色勘误，不改共享库、扫描或测量机制 |
| `docs/team/reports/V244-verify.md` | PM（V244 已接受） | a2219d07，真实 PM 一次实测通过 |
| `docs/team/reports/V245-verify.md`；`docs/team/reviews/P566.md`、`docs/team/reviews/P566-verify.log` | PM（V245 已接受） | 6e92be54，固定版完整产品检查及性能材料已核，原生记录私存 |
| `docs/team/reports/V246-verify.md` | PM（V246 已接受） | 4ff52a22，三种安装、实装包、标签和 dev 合并版均已核 |
| `docs/team/reports/V213-verify.md`、`docs/team/reviews/P521.md` 与 `docs/team/reviews/P521-verify.log` | PM（V213 已接受） | 实际两种诊断及合并版文件核对通过；保留首轮 FAIL，收回临时写权 |
| `docs/team/reports/V214-dev3.md`、`docs/team/reviews/V214.md` | PM（V214 已接受） | 保留固定方案两轮独立审阅记录 |
| `docs/team/reports/P523-dev2.md`、`docs/team/reports/P524-dev.md` | PM（P523/P524 已接受） | 原方案及实施记录保留；实施临时写权结束 |
| `docs/team/reports/V215-verify.md`；原生工具 `docs/team/reviews/P524.md`、`docs/team/reviews/P524-verify.log` | PM（V215 已接受） | 保留首轮、修正后的核对及合并核对记录 |
| `openspec/changes/archive/2026-12-08-scope-pending-to-task-table/**`、`openspec/specs/{board-and-status,watchdog}/spec.md` 的两条目标需求、`docs/team/reports/A24-dev2.md` | PM（A24 已接受） | 六份文件原字节同步，仅两份正式说明改变；临时写权结束 |
| `docs/team/reports/P525-dev3.md`、`docs/team/reviews/P525.md` | PM（P525 已接受） | 固定只读调查 |
| `openspec/changes/pulse-agent-work-status/**`（`tasks.md` 的实施勾选除外）、`docs/team/reports/P526-dev3.md`、`docs/team/reports/V216-dev-bob.md` | PM（P526/V216 已接受） | 固定方案 `db63a223` 只读 |
| `skills/teamsmith/extension/team-bg.ts`、`skills/teamsmith/scripts/lib/{common,cmd-watch,cmd-bg,cmd-status}.sh` 的相关读取、`skills/teamsmith/scripts/panel/{src/**,panel.js}` 的代理状态读取与展示、`skills/teamsmith/tests/{team-bg-harness.mjs,smoke.sh,panel-snapshots.sh,panel-b3-stub.sh,remind-tool-real.sh,remind-tool-real.mjs,fixtures/remind-tool-provider.ts}` 的现有相关场景、`openspec/changes/pulse-agent-work-status/tasks.md` 实施勾选、`docs/team/reports/P527-dev.md` | agent:dev（仅 P527） | 只实施已审的代理工作状态和后台作业显示，测试沿用原入口；不改调度、恢复、通知、项目配置及现行规格 |
| `docs/team/reports/V217-verify.md`；原生工具只写 `docs/team/reviews/P527.md`、`docs/team/reviews/P527-verify.log` | agent:verify（仅 V217） | 固定候选独立验证；不写候选产品或真实项目 |
| `docs/team/reports/P528-dev2.md` | agent:dev2（仅 P528） | 只读调查重启后代理卡无读数，使用私有样本；不改产品和真实状态 |
| `skills/teamsmith/scripts/lib/{cmd-bg,cmd-watch}.sh` 的相关读取、`skills/teamsmith/tests/smoke.sh` 现有 §41 作业读取、`docs/team/reports/P529-dev-bob.md` | agent:dev-bob（仅 P529） | 减少读取普通历史记录的重复工作，不改作业停止行为、超时或运行现场 |
| `docs/team/reports/V218-dev3.md`；原生工具只写 `docs/team/reviews/P529.md`、`docs/team/reviews/P529-verify.log` | agent:dev3（仅 V218） | 独立大样本页面与相关回归复验；不写产品或真实环境 |
| `openspec/changes/{pulse-agent-work-status,archive/*-pulse-agent-work-status}/**`、`openspec/specs/panel/spec.md` 的原批准条款、`docs/team/reports/A25-dev2.md` | agent:dev2（仅 A25） | 核对证据、同步原说明和移档，不改产品或运行现场 |
| `package.json`、`README.md`、`skills/{teamsmith,teamsmith-init}/SKILL.md`、`skills/teamsmith/{CHANGELOG.md,scripts/lib/common.sh}` 的 0.5.0 版本条目，`docs/team/reports/P530-dev.md` | agent:dev（仅 P530） | 准备固定发布版本，只改版本和说明，不改行为、测试、远端或当前项目 |
| skills/teamsmith 下 `scripts/lib/{common,cmd-watch}.sh` 看板预读及面板分块读取，`tests/panel-b3.sh` 窄屏段；`docs/team/reports/P531-dev2.md` | agent:dev2（仅 P531） | 看板不可读时保留 Pulse 其他信息并修正窄屏检查，不改其他段或现场 |
| skills/teamsmith 下 `scripts/lib/{cmd-status,pulse-actions}.sh` 摘要展示；`tests/smoke.sh` 仅 §11h/11i/21/23/25/30；`docs/team/reports/P532-dev3.md` | agent:dev3（仅 P532） | 修正任务摘要的交付提示检查和缺失的任务名称，不改其他段或现场 |
| skills/teamsmith 下 `tests/smoke.sh` 仅 §0f，`tests/lib/section-guard.sh` 仅对应取证，`tests/{routes,help-surface,key-replies}.sh` 及其专属解析文件，`scripts/strings/commands.tsv` 对应声明；`docs/team/reports/P533-dev-bob.md` | agent:dev-bob（仅 P533） | 修正卡住时的取证、帮助声明和关键回复检查，不改其他段或现场 |
| `docs/team/reports/V219-verify.md`；D282 原生工具只写 `docs/team/reviews/P530.md`、`docs/team/reviews/P530-verify.log` | agent:verify（仅 V219） | 旧 P530 失败记录及 P531–P533 定点检查均已保存；仅核 0ff89454 合并范围及完整检查一次，报告在任务分支追加，不改源码和实际项目 |
| `docs/team/reports/V223-verify.md` 和本轮私有安装目录 | agent:verify（仅 V223） | 安装公开版本，不改真实用户环境或发布状态 |
| `docs/team/reports/V222-verify.md` 和本轮私有安装与包检查目录 | agent:verify（仅 V222） | 只核固定检出，留存待暂存包；不发布、不改标签或用户安装 |
| `docs/team/reports/V221-verify.md` 和本人私有临时项目 | agent:verify（仅 V221） | 仅一次临时真实 PM 验证，不操作现有项目、共享锁或用户配置 |
| `docs/team/reports/V220-verify.md` 及原生测试自检追加的日志与历史 | agent:verify（仅 V220） | 首轮中止；D286 第二轮第一步停止；e4173995 的第三轮不占共享锁自检记录保留，D287 批准先单独核对初始化（本机 Node 入口），通过后完整自检一次，仍不占共享锁，不改候选、现用配置或既有历史 |
| `docs/team/reports/P534-dev2.md` | agent:dev2（仅 P534） | 0.5.1 验收锁范围只读调查 |
| `openspec/changes/scope-review-queue-by-project/**`、`docs/team/reports/P538-dev2.md` | PM（P538 已接受） | 固定方案 81e2fccf，只读 |
| `docs/team/reports/P539-dev3.md` | PM（已接受） | 只读调查 |
| `openspec/changes/split-guidance-by-role/**`、`docs/team/reports/P540-dev3.md` | PM（P540 已接受） | 固定方案 22c4218e，只读，不实施 |
| `docs/team/reports/V224-verify.md` | PM（V224 已接受） | 复核 8c900f01，只读 |
| `docs/team/reports/V225-dev-bob.md` | PM（V225 已接受） | 复审 558ef02d，只读 |
| P545 排队实现、对应测试和说明、本人报告 | PM（已接受） | 74447d25；实现临时授权结束 |
| P546 四份指引、分发与启动及本人报告 | PM（已接受） | 已合入 841a3729，原验证者复核完成 |
| `docs/team/reports/P543-dev.md` | PM（P543 已接受） | 调查 11274f9d，只读 |
| `openspec/changes/separate-maintenance-tests/**`、`docs/team/reports/P544-dev.md`、`docs/team/reports/V226-verify.md` | PM（P544、V226 已接受） | 规划稿 a4716322，D300 两项已确认；除下列实施任务明授外只读 |
| `docs/team/reports/P547-dev2.md` | PM（已接受） | d6154e3b 勘误并入 P540 只读规划稿 |
| `docs/team/reports/P548-dev2.md` | PM（已接受） | 开发分支默认合并授权只读调查 81c7962d |
| `openspec/changes/authorize-development-merges/**`、`docs/team/reports/P549-dev2.md` | PM（P549 已接受） | 已审提案，除下列 P550 例外仅只读 |
| P550 指引、提示及本人报告 | PM（已接受） | 已合入 1ed65a60，临时权限结束 |
| `docs/team/reports/V227-dev3.md` | PM（已接受） | f5da1a75；复验权限结束 |
| `docs/team/reports/V230-dev-bob.md`、`docs/team/reports/A26-dev3.md` | PM（已接受） | V230、A26 的临时写入权均结束 |
| `docs/team/reports/V231-dev-bob.md` | PM（已接受） | 1a47f0fd；临时写权结束 |
| `docs/team/reports/A27-dev-bob.md`、`openspec/changes/archive/2026-12-17-authorize-development-merges/` | PM（已接受） | 05725123 已定稿，A27 临时写权结束 |
| `docs/team/reports/V228-verify.md` | PM（已接受） | a1047e25 只读 |
| `docs/team/reports/V229-verify.md` 及 P546 原件 | PM（已接受） | 3131b59b，临时授权收回 |
| `openspec/changes/archive/2026-12-17-split-guidance-by-role/**`、`docs/team/reports/A28-dev-bob.md` | PM（A28 已接受） | 498bedd0 已定稿，A28 临时写权收回 |
| P552 规格勘误和 P552、V232 报告 | PM（已接受） | df747b7e，收回临时写权 |
| P554 勘误和 `docs/team/reports/P554-dev.md` | PM（P554 已接受） | ffd12290，仅 P122 既有处理范围 |
| `docs/team/reports/V234-dev-bob.md` | PM（V234 已接受） | bcc8c8e3，限静态复审 |
| `docs/team/reports/P556-dev2.md` | PM（P556 已接受） | 调查结论 b0f91a54，取证方法以 V236 为准 |
| `docs/team/reports/V236-verify.md` | PM（V236 已接受） | 5c660295 两组实测，仅调查，非修复验收 |
| `docs/team/reports/{P557-dev-bob,V237-verify}.md` | PM（P557、V237 已接受） | d1c4f6b2 合入版核对完成，文档临时写权结束 |
| `docs/team/reports/{V238-dev2,V239-verify}.md` | PM（已接受） | ad6ba959、f30cda13；临时授权结束 |
| `docs/team/reports/{P565-dev3,V243-verify}.md` | PM（已接受） | 32675f9e 合入版与 3bad54d5 复核通过，P565、V243 临时写权结束 |
| `docs/team/reports/{P562-dev2,V240-verify}.md` | PM（已接受） | 62e40d4e、a3c29f3c；仅为实验依据 |
| `docs/team/reports/{P564-dev2,V242-verify}.md` | PM（已接受） | 26286887、6620303c；方案定稿 |
| `openspec/changes/archive/2026-12-17-retain-complete-key-replies/**`、`docs/team/reports/A31-verify.md` | PM（A31 已接受） | ecfb2df0 已定稿，key-replies、verification 临时写权结束 |
| `docs/team/reports/{P563-dev3,V241-dev-bob}.md` | PM（已接受） | f55fa817 合入版及 30de8058 复核通过，P563、V241 临时写权结束 |
| `docs/team/reports/{P558-dev2,P559-dev}.md` | PM（调查已接受） | e813e41b、798e0614，无实施 |
| `docs/team/reports/{P560-dev,P561-dev3}.md` | PM（已接受） | P560、P561 结束 |
| `openspec/changes/archive/2026-12-17-safe-late-record-guidance/**`、`docs/team/reports/A30-dev-bob.md` | PM（A30 已接受） | 70816c59 已定稿，含 verification 的临时写权结束 |
| `docs/team/reports/{P551-dev2,P553-dev3,P555-dev3,V233-verify,V235-verify}.md` | PM（验收完成） | 2ee57ce6、b175ac20，原临时写权收回 |
| `openspec/changes/archive/2026-12-17-separate-maintenance-tests/**`、`docs/team/reports/A29-dev-bob.md` | PM（A29 已接受） | e9381439 已定稿，临时写权收回 |
| `skills/teamsmith/tests/tmp-hygiene.sh` 的命令清单识别及原自检样本、`docs/team/reports/P537-dev2.md` | agent:dev2（仅 P537） | 0.5.0 测试误判修正，不改清理和锁 |
| `skills/teamsmith/tests/section-paths.tsv` 仅 6d 行、`docs/team/reports/P535-dev3.md` | agent:dev3（仅 P535） | 0.5.0 测试清单补漏，不动产品或执行门禁 |
| `skills/teamsmith/tests/checkout-shape-probe.sh` 仅 ⑨ 现有三侧样本、`docs/team/reports/P536-dev-bob.md` | agent:dev-bob（仅 P536） | 0.5.0 测试同目录归属前提，不改 lint 或产品 |
| `docs/team/reports/V212-verify.md`、`docs/team/reviews/P520.md` 与 `docs/team/reviews/P520-verify.log` | PM（V212 已接受） | 候选实测和合并版定点核对已接受；三份原生记录分别保留，收回临时写权 |
| `skills/teamsmith/scripts/lib/cmd-status.sh`、`skills/teamsmith/tests/pulse-nudge-key.sh`、`docs/team/reports/P520-dev3.md` | 默认归属（P520 已完成） | `6fd46814` 已合入、只变更摘要的任务板与原验收断言；收回临时写权 |
| `docs/team/reports/P515-dev2.md`、`docs/team/reviews/P515.md` | PM（P515 已接受） | 十种巡检状态的来源、现行行为和跨规格旧前提 |
| `docs/team/reports/{P518-dev2,V210-dev3}.md` | PM（P518/V210 方案已接受） | 固定 `6e8cbe8d3fd2`，三轮独立结论止于 `2543943e6c68`；原提案与规格只读 |
| `openspec/changes/archive/2026-11-30-pulse-actionable-notices/**`、五份正式规格对应条款与 `docs/team/reports/A23-dev2.md` | PM（A23 已接受） | 九份原件相同，五份正式说明按受审文字定稿；合并 `c8fca93af4ce`，收回临时写权 |
| `skills/teamsmith/scripts/lib/{cmd-status,cmd-watch,common,outbox,cmd-config}.sh`、`scripts/task-labels.mjs` 及必要的同目录私有实现；`tests/{pulse-nudge-key,smoke}.sh`、已有清单的相关行、`references/{workflows,protocol,config}.md`、`templates/config.sh.tmpl`（后列均在 `skills/teamsmith/`）；本变更 `tasks.md` 实施勾选及 `docs/team/reports/P519-dev.md` | agent:dev（P519 读取修正已合入，收回临时写权） | `562469b0a440` 经独立首次摘要核对合入 `22c48eca57e4` |
| `docs/team/reports/V211-verify.md`、原生工具写 `docs/team/reviews/P519.md` 与 `docs/team/reviews/P519-verify.log` | PM（V211 已接受） | `7d562c5c49ea` 对 `22c48eca57e4` 的比对通过；既有实测原件和失败记录保留，不再授验收写权 |
| `docs/team/reports/P516-dev3.md`、`docs/team/reviews/P516.md` | PM（P516 已接受） | 保留 `88c38bc91b7b`，只取安装检查的一次重复准备；不改锁检查 |
| `skills/teamsmith/tests/install-shape.sh`、`docs/team/reports/P517-dev.md` | agent:dev（P517 结束，恢复默认维护） | `a371c16c` 已合入并独立核对，没有额外实施范围 |
| `docs/team/reports/V209-verify.md`、`docs/team/reviews/P517.md`、`docs/team/reviews/P517-verify.log` | PM（V209 已接受） | 候选 48/0/0 与合并版文件、语法核对均接受，原生记录另存 |
| `skills/teamsmith/tests/remind-tool-real.mjs` | agent:dev（默认维护权恢复） | P486 实施临时写权已收回，合并版 `191e8097` 接受；其余受影响测试文件回到默认归属 |
| `docs/team/reviews/P486.md`、`docs/team/reviews/P486-verify.log` | PM（V185已接受） | 合并版 191e8097 已核字节、语法及接入，收回临时写权 |
| `skills/teamsmith/tests/**` | agent:dev | 本轮P471仅现有panel-p21.sh/panel-strings.mjs的设置相关断言替换；P473上述单文件除外，其它范围未授 |
| `.github/workflows/gates.yml` | agent:dev（P326 临时） | 仅任务书明授的CI入口，不提高60分钟上限；冻结交付后归还PM |
| `ci/collect-scene.sh` | PM | P324已合入，临时写权收回；当前无实现任务改此文件 |
| `docs/team/reports/**`、`docs/team/threads/**` | agent:* | 报告与线程（只写自己的报告文件） |
| `docs/team/reports/P495-dev2.md`、`docs/team/reviews/P495.md` | PM（P495 已接受） | 保留探索记录，无后续写权 |
| `openspec/changes/task-labels/**`（除实施任务勾选）、`docs/team/reports/{P496-dev2,V195-dev3,V205-dev3}.md` | PM（原范围和兼容修订均已接受） | 保留原方案、修订 `f36d1e51` 和独立回执，规划只读 |
| `docs/team/reports/{P497-dev,V196-verify}.md`、`docs/team/reviews/P497.md` 与 `P497-verify.log` | PM（P497/V196 已接受） | 候选和合并记录已分别保全，临时写权收回 |
| `openspec/changes/archive/2026-11-26-task-labels/**`、正式 `board-and-status`、`panel` 的五个目标条款及 `docs/team/reports/A20-dev2.md` | PM（A20 已接受） | 六个原件与目标正文一致；收回临时写权，不影响设置实施 |
| `docs/team/reports/P498-dev2.md`、`docs/team/reviews/P498.md` | PM（探索接受） | 仅保留探索及接入裁定 |
| `docs/team/reports/{P499-dev2,V197-dev3}.md` | PM（方案接受） | 已接受的初始化方案审阅记录，收回原写权 |
| `docs/team/reports/P500-dev-bob.md`、`docs/team/reports/V198-dev3.md`、`docs/team/reviews/P500.md` 与 `P500-verify.log` | PM（候选与合并证据接受） | P500/V198 已完成，收回产品与中央记录暂时写权 |
| `openspec/changes/archive/2026-11-25-quick-init-model-defaults/**`、`openspec/specs/init-skill/spec.md`、`docs/team/reports/A17-dev2.md` | PM（A17 已接受） | 四条要求已核同步，五份工件原样移动；归档临时写权收回 |
| `docs/team/reports/P501-dev2.md` | PM（P501 探索已接受） | 核实逐行时间来源的报告 |
| `docs/team/reports/{P502-dev2,V199-dev3,P503-dev-bob,V200-dev3}.md`、`docs/team/reviews/{P503.md,P503-verify.log}` | PM（实施及合并短核已接受） | 方案、产品与验证临时写权撤回，不混入暂停的标签候选 |
| `openspec/changes/archive/2026-11-25-pulse-board-recent-first/**`、`openspec/specs/{panel,board-and-status}/spec.md`、`docs/team/reports/A18-dev2.md` | PM（A18 已接受） | 三条要求与实际五份工件已核对，收回归档临时写权 |
| `docs/team/reports/P504-dev-bob.md` | PM（P504 已接受） | PM 待命指令冲突与采用边界 |
| `openspec/changes/clarify-pm-standby-guidance/**`、`docs/team/reports/P508-dev-bob.md`、`docs/team/reports/V201-verify.md` | PM（已审方案与原报告） | 保持 `defb5f1b` 和 `a95ac8be` 的接受证据，原 V196 会话和证据不动 |
| `docs/team/reports/{P510-dev-bob,V204-verify}.md`、`docs/team/reviews/{P510,V204}.md` | PM（候选及合并文字比对已接受） | 十个产品文件与经审方案范围已核，临时产品和验收写权收回 |
| `openspec/changes/archive/2026-11-26-clarify-pm-standby-guidance/**`、`openspec/specs/init-skill/spec.md` 的目标要求、`docs/team/reports/A19-dev2.md` | PM（A19 已接受） | 原件 5/5 一致，现行说明只同步单个目标；收回临时写权 |
| `docs/team/reports/P505-dev3.md` | PM（P505 已接受） | 现行及标签候选的连续键读数 |
| `docs/team/reports/{P509-dev3,V202-verify}.md`、`docs/team/reviews/{P509.md,P509-verify.log}` | PM（P509/V202 已接受） | 候选与合并的实际帧结论已核，产品/测试和中央验证临时写权撤回 |
| `docs/team/reports/P506-dev2.md` | PM（P506 已接受） | 项目设置的标签操作与唯一写入入口探索 |
| `docs/team/reports/P512-dev2.md`、`docs/team/reviews/P512.md` | PM（P512 已接受） | 只读接入调查，不作安装验证 |
| `docs/team/reports/{P513-dev2,V207-dev3}.md`、`docs/team/reviews/starter-task-labels-proposal.md` | PM（P513/V207 方案已接受） | 保留 `2f4a0fca93e9` / `67e194a162db` 与首轮退回记录 |
| `docs/team/reports/{P514-dev-bob,V208-verify}.md`、`docs/team/reviews/{P514,V208}.md` 与 `P514-verify.log` | PM（P514/V208 已接受） | `970033f996d5` 合并版通过，收回产品、测试、报告及原生记录临时写权 |
| `openspec/changes/archive/2026-11-30-starter-task-labels/**`、正式 `board-and-status`、`init-skill`、`panel` 五个目标条款与 `docs/team/reports/A22-dev2.md` | PM（A22 已接受） | 七份原件和五处目标正文已核，合并 `88d38cb380b0`；收回归档临时写权 |
| `docs/team/reports/{P507-dev2,V203-dev3}.md`、`openspec/changes/project-label-management/` 方案及需求正文 | PM（受审方案） | 项目设置原方案已独立接受，不改受审范围 |
| `docs/team/reports/{P511-dev-bob,V206-dev3}.md`、`docs/team/reviews/{V206,P511}.md` 与 `P511-verify.log` | PM（P511/V206 已接受） | 合并后 284 文件一致与入口实测通过；候选/合并原件分存，收回临时写权 |
| `openspec/changes/archive/2026-11-26-project-label-management/**`、正式 `board-and-status`、`panel` 五个目标条款及 `docs/team/reports/A21-dev2.md` | PM（A21 已接受） | 六份工件及现有标签定义不变，收回临时写权 |
| `docs/team/reviews/P461.md`、`docs/team/reviews/P461-verify.log` | PM（V167已接受关闭） | verifier实际记录已收存；仅PM接受与结案，不再授权新执行 |
| `docs/team/reviews/P465.md`、`docs/team/reviews/P465-verify.log` | PM（V170已接受关闭） | 两阶段实际记录由dev3执行，已接受merged证据；临时工具写权收回 |
| `docs/team/reviews/P466.md`、`docs/team/reviews/P466-verify.log` | PM（V171已接受关闭） | 两阶段实际记录由verify执行，已接受merged证据；临时工具写权收回 |
| `docs/team/reviews/P468.md`、`docs/team/reviews/P468-verify.log` | PM（V173已接受） | 实际两阶段由verify执行，merged28621c57通过；工具临时写权收回，不再授权新执行 |
| `docs/team/reviews/V174.md`、`docs/team/reviews/V174-verify.log` | PM（计时交付接受；检查FAIL保留） | 原件已收存，P472已只读归因并关闭，历史结果不改 |
| `docs/team/reviews/P473.md`、`docs/team/reviews/P473-verify.log` | PM（V176最终证据已接受） | 候选三臂及merged cea2b7f2同一性/语法rc0已接受，临时中央写权收回；旧完整FAIL不改，原件待中央保存后清理 |
| `docs/team/reviews/P471.md`、`docs/team/reviews/P471-verify.log` | PM（V177已接受） | merged967da984正式PASS与c03a2705报告已接收；非作者临时中央写权收回，旧FAIL和D261边界保留 |
| `docs/team/reviews/P474.md`、`docs/team/reviews/P474-verify.log` | PM（V179已接受） | 合并版 0e6677e2 定点复核通过，临时写权收回；P474 实现写权收回 |
| `docs/team/reviews/P475.md`、`docs/team/reviews/P475-verify.log` | PM（V178已接受） | 合并版 ec0ad970 定点核对通过，临时写权收回 |
| `docs/team/reviews/P478.md`、`docs/team/reviews/P478-verify.log` | PM（V180已接受） | 合并版 24ea698b 定点通过，临时写权及 P478 实现写权收回 |
| `docs/team/reviews/P480.md`、`docs/team/reviews/P480-verify.log` | PM（V181已接受） | 合并版 3b44b960 文件核对、语法检查通过，收回临时及 P480 实现写权 |
| `docs/team/reviews/P483.md`、`docs/team/reviews/P483-verify.log` | PM（V183已接受） | 合并版 282b9dc7 定点核对通过，收回 V183 写权及 P483 实施写权 |
| `openspec/changes/archive/2026-11-20-help-perf-entry-without-measurement/**`、`openspec/specs/verification/spec.md` | PM（A14已接受） | 五份工件原样移动且仅目标需求同步，收回归档临时写权 |
| `openspec/changes/archive/2026-11-20-reminder-test-temp-root-ownership/**`、`openspec/specs/verification/spec.md` | PM（A15 已接受） | 一条已验证要求同步，五份工件原样移动，收回临时写权 |
| `openspec/changes/archive/2026-11-23-pm-autonomy-guidance/**`、`openspec/specs/init-skill/spec.md` | PM（A16 已接受） | 一条已验证的文字要求同步，收回临时写权 |
| `skills/teamsmith/templates/AGENTS.section.md.tmpl`、`skills/teamsmith/templates/pm-prompt.md.tmpl`、`skills/teamsmith/SKILL.md` | PM（P488、P490 已接受） | 自主规则与原授权已核；一行升级措辞在 c34e1468 的自检通过 |
| `skills/teamsmith/tests/loop-inventory.tsv` | PM（P489、P551 已接受） | 维护脚本迁移完成，临时写权结束 |
| `skills/teamsmith/tests/smoke.sh` §10 的 P440 路径断言 | PM（P491 已验收） | 候选 47/0、合并版字节一致，收回临时写权 |
| `skills/teamsmith/tests/smoke.sh` §28/§38 的设置检查、`skills/teamsmith/tests/panel-p21.sh` | PM（P492 已验收） | 原操作与单行补验、合并文件均已独立核对，收回临时写权 |
| `skills/teamsmith/tests/remind-tool-real.mjs` 中两例诊断启动 | PM（P494 已验收） | 两例实际 2/0、合并版与运行文件一致，收回临时写权 |
| 其余 `skills/teamsmith/scripts/panel/src/**` 及对应README/config/SKILL设置说明 | agent:dev（默认维护权） | P471/V177已完成，P474不授写 |
| `openspec/changes/archive/2026-11-17-pulse-project-settings-simplify/**` | PM（A13已接受） | 已验9/9七工件原样归档，临时写权收回，不再授实现写入 |
| `openspec/changes/archive/2026-11-16-routing-parameter-check-dedup/**` | PM（A12已接受） | 已验6/6的五工件原样归档，临时写权收回 |
| `openspec/changes/archive/2026-11-16-config-check-execution-dedup/**` | PM（A9已接受） | 已验证7/7原样归档，不再授实现写入 |
| `openspec/specs/panel/spec.md`、`openspec/specs/memory-and-deps/spec.md`、`openspec/specs/verification/spec.md` | PM（A13已接受） | 原生同步已验delta，Purpose/未点名正文与全部可执行字节不变，临时写权收回 |
| `openspec/changes/archive/2026-11-16-clipboard-test-session-reuse/**` | PM（A11已接受） | 五工件原样归档，不再授实现写入 |
| `openspec/changes/archive/2026-11-16-help-route-render-once/**` | PM（A10已接受） | 已验4/4的五文件原样归档，不再授实现写入 |
| `docs/team/tasks/**`、`docs/team/BOARD.md`、`docs/team/ROADMAP.md`、`docs/team/VISION.md`、`docs/team/milestones/**`、`docs/team/DECISIONS.md`、`docs/team/OWNERSHIP.md` | PM | 规划、任务书与看板；产品行为仍以 OpenSpec 为准 |
| `skills/teamsmith/scripts/**`、`extension/**`、`panel/**`、`SKILL.md`、`references/**`、`templates/**` | apply 阶段任务书**明授**的 agent（未分配时不得修改） | 实现；未获授权 → `BLOCKED:` 交回 PM |
| `.pi/**`、`AGENTS.md`、`README.md`、`docs/**`（除上面列出的） | PM | 团队协议与配置 |

## 名册

| Agent | 模型 | 长期 worktree | 负责范围 |
|---|---|---|---|
| dev | `kimi-coding/k3-256k` | `.worktrees/dev` | 任务书授权的实现路径 + `skills/teamsmith/tests/**` |
| dev2 | 默认 | `.worktrees/dev2` | 任务书授权的实现路径 + 报告 |
| dev3 | 默认 | `.worktrees/dev3` | 任务书授权的实现路径 + 报告 |
| dev-bob | 默认 | `.worktrees/dev-bob` | 任务书授权的实现路径 + 报告 |
| verify | `openai-codex/gpt-5.6-terra:xhigh` | `.worktrees/verify` | **对抗性复验：只写报告与复验证据，不改实现**（2026-09-21 起恢复严格执行） |

> **实现路径的授权方式（2026-09-21 明确，取代早期"实现一律 PM 独占"的写法）**：
> apply 阶段的 agent 可以改**它的任务书在 `deps:`/`Boundaries` 里逐条列出的实现路径**；
> 任务书没列的路径 = 不能碰 → 在报告里写 `BLOCKED:` 交回 PM。
> `verify` 席位例外：**无论任务书怎么写，都不改实现**（它的价值在于独立）。

## 变更流程

1. 需要新目录归属 → PM 改本文件（并在任务书里引用）。
2. 临时借用 → 必须在任务书里写明 **临时** 与移交条件。
3. 复验发现实现问题，PM 记录证据并派回有对应写入范围的执行人员。PM 不自行改实现。
| `openspec/specs/**` · `openspec/config.yaml` | PM | 规格与配置是账本的一部分 |
| `openspec/changes/<change>/**` | 该 change 当前阶段的 owner（任务书明授） | propose 归提案者；apply 归实现者；archive 由非实现者worker执行，PM接受并合并 |
