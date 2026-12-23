---
id: P585
title: 实施新项目普通任务流程和独立验收
agent: dev3
deps: P580,V255
category: code
phase: apply
change: optional-openspec
specs: memory-and-deps,init-skill,dispatch,verification,board-and-status,panel
deltas: -
branch: task/P585-optional-openspec-apply
---

12-23 05:53 UTC · PM 审核 62c9aa777aea 后补明实施范围。恢复原分支，优先修报告 §0b 五项，补查加载失败及同一选择跨进程。规范命令表和中英帮助涉及 scripts/strings/{commands,help.en,help.zh}.tsv，仅限两命令首次选择，避免括注和误称普通升级恢复默认。Pulse 运行依赖 scripts/panel/panel.js，不能只交 data.ts。准在 scripts/panel/src/{main.tsx,data.ts} 仅传递本次明确选择的已核配置，统一清理后参数，不能用继承的 TEAM_CONFIG_FILE 或新增环境变量作备用。逐一核对数据读取、巡检、恢复以及 main.tsx 发起的同项目命令，不能看一份改另一份；不新增入口，不扩权限，不清除现行身份检查。不允许把未核路径传播给其他项目或整个会话。发现超出 design §2 的行为决定先报。

当前生成草稿不作为交付物。仅在相关源码稳定后，准在本人工作树、原有本地依赖与原 Bun 下用 team_bg_run 执行一次 bash skills/teamsmith/scripts/panel/build.sh 生成最终版本，结束回合等完成通知并收取。缺依赖或异常立即停报，不联网安装、不改构建器/依赖/锁文件、不手工改包、不运行产物；同步 panel/README.md 仅字节数与 SHA-256。单独提交这组可核对的相关源码和生成物，保留实际回执供独立检查，旧稿记录不抹除。此前报告 §0 命令 4 的 bash -n 多文件只会检查第一个脚本，纠正记录并分别对所有所改脚本逐个检查，未执行项不作已通过。后续再需其他写权或命令必须先报。

按 reviews/optional-openspec-proposal.md 与 V255 的已审版本实施 tasks.md 1.1–3.1，交 docs/team/reports/P585-dev3.md；4.1、4.2 及定稿不属本单。先按 design §6 核正式依赖和初始化条款，再依次提交首次选择与配置、诊断和列表、真实生成件、派单恢复、两轮证据与说明，以及各自替换的行为用例。每阶段注明覆盖哪个现有样例和待非作者独立验证的方法。按已审范围一次交付完整路径，不单发设置选项。以实际必要的最小改动为准，复用现有读写和派单检查，拒绝条件替换对应旧判断，不增一套校验器或新测试段。

仅 OWNERSHIP 对应工作流段。P576 未合不带入其修改；P586 负责开场中自主验收和清理，先做不重合内容，最后逐段核 §E/F、两张角色页和提示。不编辑 P581 两个临时库、模拟进程或三处勘误。后到者须按实际集成版本再对照，产品冲突由实施人处理并重新送审。不覆盖旧资料、不放宽默认项目检查。较长工作按阶段落盘并通知 PM 首笔及每个实际阻碍，保持持续推进。

先读 AGENTS.md、同源 worker 页、本人线程、OWNERSHIP、D295/311/316–318、对应 proposal 审定及非作者报告。按 openspec-apply-change（缺页按 references/openspec.md 等效程序），在本人工作树确认 list --json 的根、status、instructions apply，先读返回的全套工件和对应现行条款。每步核 tasks 原文，在本人分支小步提交，任务 ID、Agent 尾注齐全；按实际完成勾选，需非作者或实测方可成立的部分留空并说明，不更改要求。每个可核点都交提交，不等大包。首步共用段比对落本人报告后直接在范围内继续。缺授权、规格冲突或必须超范围时 BLOCKED 并通知 PM，不用折中做法绕过。

本轮以以下静态命令代替通用验收命令：OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" 的 list --json、status --change optional-openspec --json、instructions apply --change optional-openspec --json、validate optional-openspec --type change --strict --no-interactive；改过的 shell 逐份 bash -n、git diff --check、git diff --cached --check、基线范围及约定隐私检查（含报告提交前后 ledger-ban）。不启动产品、测试套件、模型、真实会话或容器，不安装、联网、读凭据、改现有项目配置或提交其他人的记录。功能实测、独立检查及合并版本复核均另派非作者；不得以静读代替结果。仅本人工作树，其他方案按 git show 读，不碰其他目录，不动正式规格、其他提案或运行环境，不推送、合并。临时物用完核清理。报告结论在前，含实际命令、证据、共用段、未验项和下一步。
