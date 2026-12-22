---
id: P584
title: 设计容器内自主验收和临时材料清理的通用指引
agent: dev
deps: P582,P583
category: analysis
phase: propose
change: isolate-agent-acceptance
specs: verification,init-skill
deltas: verification,init-skill
branch: task/P584-isolate-agent-acceptance
---

09:31 UTC · 仅对 214754e04283 做一次共用段同步。用 git show 5206fb392a83:skills/teamsmith/references/agent-adapters.md 对照 P581 旧候选。按已定先后顺序，新候选已删该绕过审批括注，不能安排重复删、以不必要的碰文件作验收或据此认为 P581 已合入。仅调整本方案 proposal、design、tasks 和本人报告相关文字、数量与验收范围，若先后倒置则仍需核实并删去旧括注。不改两份变更规格与运行逻辑，不扩范围；其余检查、交付照旧。

仅方案。先读 AGENTS、同源 worker 页、本人线程、OWNERSHIP、D295/316/317、P582/P583 报告与评审、现行 verification、init-skill，按 openspec-propose 先以 openspec list --json 和 openspec context --json 确认本人工作树根并读配置、指示。在 openspec/changes/isolate-agent-acceptance/ 交 proposal、design、必要的 specs、tasks，另交 docs/team/reports/P584-dev.md。不得改正式规格、其他提案、任何产品、测试、配置或其他记录。

以 D317 为已定方法，两项调查合并成一次最小指引变更，识别已有说明可删减或替换处。对照完整与缺页入口、升级来源、旧进程和临时材料职责，方法只详写一次。核 P580 候选 89f0ade300a9、P581 候选 a86ee244e2fd 和记忆方案的共用段（用只读 git show，不访问其他工作树）；不假定已合入，明确落地先后及重比要求。通用页不写本仓模型、工具、路径、特定运行环境或历史任务编号，不引入服务、检查系统、命令改造或新人步骤。清理与授权边界不因工具提示改变，不修工具本身。

将行为验收与普通安装、确定性测试、性能测量分清。核实容器能接触什么而非只看启动参数；必须事前隔离，失败不能改宿主机执行；让正常操作、并发与模型判断自由发生，独立人员核实际输入、动作与影响。结合 P583 正反例设计能否证的审阅方式，区分未证、产品、模型与测试问题，不能借方法变更降标、改验收状态或覆盖先前要求。证据最小必要、在授权位置安全留存，避免验收材料泄题或泄密。交叉审阅另派非作者。

只准静态阅读、上述工件命令、openspec status --change isolate-agent-acceptance、openspec validate isolate-agent-acceptance --strict、范围与隐私检查、git diff --check、git diff --cached --check，报告提交前后核 ledger-ban。禁运行产品、测试、容器、真实模型、安装、网络或接触用户配置与凭据、私有现场。仅本人工作树分支小步提交，含 P584 和 Agent: dev 尾注，不推送合并。原件与结论相符，异常保留首错，安全清理本人临时物。待独立复核及 PM 接受，不得实施。
