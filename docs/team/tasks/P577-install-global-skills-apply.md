---
id: P577
title: team install 一次链接全包，升级后可发现新增 Skill
agent: dev
deps: P575,V252
category: code
phase: apply
change: install-global-skills
specs: init-skill
deltas: -
branch: task/P577-install-global-skills-apply
---

12-20 18:41 UTC · 合入前 PM 按 init-skill 的 pastable upgrade command 退修。见主检出 reviews/P577.md 18:41。仅改 skills/teamsmith/scripts/lib/cmd-watch.sh 的升级提示一行及同目录上两级 tests/task-model-routing.sh 现有 updatecheck 断言和本人报告。保持一行、本地/线上版本、无自动安装和首次可选 team install，简短可读；把 npm 升级命令单独放在行尾，从 npm i -g 到行尾应能直接复制，准确止于原 registry URL。不得串联执行命令、添加旧脚本或改变版本查询/缓存/运行逻辑。替换逐字复刻整句的测试，单独断言完整命令后缀及必要信息，保留首次、缓存、无写入与旧脚本等原覆盖；不得执行、eval 或联网尝试提示内容。仅静态 git diff --check、git diff --cached --check、两文件逐一 bash -n，分步提交，原禁令不变。无需重复实际安装或其它测试。

10:51 UTC · 三轮 8c7ae109。只改 tests/{task-model-routing,help-surface,install-shape}.sh 对应三处及本人报告；git show 8c7ae109:docs/team/reports/V254-dev3.md 读第三轮。保留正确升级行与完整输出的无旧脚本/无重复建议对照，去掉误杀正常文案的宽匹配；route 单选只补所需分组页，复用已预生成页面且保留真实失败；创建障碍后、调用真实 ln 前用原 race-done 记录对象身份，安装返回后比，不以移动后比较代替。替换而不叠加，不再调整其他测试、产品或说明。原静态检查限制不变，不实测、不编译测试片段。

10:43 UTC · 第二轮 276e14cd。先读 git show 276e14cd:docs/team/reports/V254-dev3.md 的第二轮与主检出 reviews/V254.md。只改本人四个测试文件及报告，产品和说明不再改。优先收口 updatecheck 的准备失败路径（含超时替身、终端及 pi 实际选择）；纠正三处确定误判。其余按第二轮逐项最小修正：恢复归属和真实基线、反例定因、原安装链接、帮助和完整提示。取消所有主命令额外两轮，保留原覆盖；不加通用黑名单或第二套包。需要真实完整安装包的操作、同源坏源和真正项目副本等可按报告留给非作者一次独立实测，明确缺口，不把模拟内容称实包。原静态命令限制不变，禁止运行或编译测试，不碰用户环境。分步提交。

10:26 UTC · 首轮未通过。先读主检出 reviews/V254.md 与 git show 2755f1ba:docs/team/reports/V254-dev3.md 全文。按 C1–3、W1–5 及逐项漏点修正；先消除 C2 误用真实命令、终端风险。W5 仅落实已审禁止改源要求：目标写回源树会造环，创建父目录前就要识别，保留正常别名与冲突规则；复用来源校验与旧入口样例，不另起保护体系。撤回按真实链接本身和连续归属，存疑不动。删减重复执行与重复改坏样例，不降低既有覆盖。不另加测试段/选项/持久记录。按实际情况纠正 tasks 勾选、Python 数量与检查证据。沿用原静态命令，不执行或编译测试片段，不运行安装、升级、测试或 Pi；原作者分步提交，原审阅者另行复审。无法在原范围解决先报具体阻碍。

先读 AGENTS、本人线程、OWNERSHIP、D226/295/311、reviews/install-global-skills-proposal.md（68ff56a4 已 ACCEPTED）及 V252 原报告，旧 V249 的逐名路线已作废。按同源 worker 页与 openspec-apply-change 在自己工作树核根、status、instructions apply，读全套工件、现行 init-skill 与 help-surface 对应条款。无阶段页则按 references/openspec.md 对应做法。

只实施已审的 CLI、帮助和升级提示、文档与既有测试替换，执行 tasks 1.1–1.4、2.1–2.3 的编写部分，不代验。逐步记录已实际完成项，有独立实测待做的留空，尤其 2.3 实测和 3.1。复用现有来源与链接操作，不实现第二套安装器，不动 bin 包装器、install.sh、项目安装语义、设置、Pi 逻辑。真正创建前出现障碍的样本须用原参数调用真实 ln，不伪造失败。样本仅限 tests，不新增常驻测试段、静默失败或产品测试分支。保障所有测试使用独立 HOME 且禁止指向真实安装。README 仅安装与旧卸载段，migration 仅 §6 安装与升级；P576 并行处理记忆与首次诊断，不得覆盖或自行解决重叠。范围冲突或需改约定立即报 BLOCKED。V252 的跨目录对照要求留独立验收。

本阶段验收命令替代通用命令，仅 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" 的 list --json、status --change install-global-skills --json、instructions apply --change install-global-skills --json、validate install-global-skills --type change --strict --no-interactive；改过的 Shell 文件逐份 bash -n、git diff --check、暂存/基线范围及报告静态隐私检查。不运行产品、测试、安装、升级、真实 Pi、容器、共享锁或额外模型，不读真实配置凭据或会话，不动任何在用安装或项目。独立验收另派。

每个可核对步骤提交 P577 和 Agent: dev。交 docs/team/reports/P577-dev.md，说明每步实际改动、验证替换与原样本保留情况、命令、结果、未验项和后续核对点。不写私人路径和身份，不合并推送。
