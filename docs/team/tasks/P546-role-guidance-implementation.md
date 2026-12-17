---
id: P546
title: 分开 PM、执行、已有项目配置与首次初始化四类指引
agent: dev
deps: P540,V225,P547,V228
category: code
phase: apply
change: split-guidance-by-role
specs: dispatch,init-skill,writing-discipline
deltas: -
branch: task/P546-role-guidance-implementation
---

# P546 · 分开 PM、执行、已有项目配置与首次初始化四类指引

**本轮仅写代码、文档和测试文件，不运行任何行为测试。** 禁止运行 smoke.sh（含 --select）、flip、review、安装、部署、任何 tests/ 脚本或另起真实模型；不要执行工件里的示例命令。只允许末段静态命令、下列两项 OpenSpec 读取及本任务分支的读写与 Git。D294：从此次派单干净基线和已审方案独立实施；不得读取、导入、拣选或复用已撤销的 P542 实现或测试草稿。不使用其他工作树。不自行扩展授权。独立验收另派。

用户授权按总计划开工（D293）。先核本任务分支、AGENTS、自己的线程、OWNERSHIP 和所涉规格。按 openspec-apply-change 读取 openspec/changes/split-guidance-by-role/ 的 proposal、design、specs、tasks 及 docs/team/reviews/split-guidance-by-role-proposal.md（ACCEPTED）；先执行 openspec status --change split-guidance-by-role --json 和 openspec instructions apply --change split-guidance-by-role --json。仅勾已完成的部分，不把待验证事项勾成通过。

以 P540 方案 22c4218e、V225 复审 558ef02d 及 P547 的打包反例勘误 d6154e3b（V228 复核 a1047e25）为准，选用同一列表下四个可发现入口。只执行 tasks.md 1.1–2.3 的产品和现有测试修订；3.1、实际会话与行为验收留给独立验证。阶段字段使用 task.md.tmpl 规定的短名，与 /opsx-* 命令分开，保持缺失或未知时的既有规则，不改派单判定。按分发、启动指引、现有测试与使用说明拆提交。不要借本次引入交互席位、改变依赖要求或默认模型。不要改本仓根 AGENTS、现用项目设置、用户安装、运行中的会话或第三方 Skill。只改供应给新项目及明确采用的来源；不可把项目自写指令搬来搬去。

只写四类 Skill 正文（skills/{teamsmith,teamsmith-worker,teamsmith-config,teamsmith-init}/SKILL.md），install.sh、README.md、skills/teamsmith-init/references/bootstrap.md:30 的安装清单一行（08:46 PM 补列，保留 handover）、skills/teamsmith/ 下同方案指向的 templates 与 references（不动 protocol.md §9b 及 config.md 的锁段）、scripts/lib/{cmd-init,cmd-agents,common}.sh 中声明及启动提示、tests/install-shape.sh 和 tests/smoke.sh 的 §0b/18b/13c/19/12i 中现需调整的既有断言、本变更 tasks.md 和本人报告。不要另建测试、重复配置参考或重排共享文件。若需其他路径先交回证据。交代新旧项目各自如何采用、原 6 个指纹输入、尚未实测部分和独立三例入口。

本次仅静态核对、人工逐条走读和现有测试必要修订；不触发用户环境安装或真实模型调用。独立验证者按 1–3 复用原入口与原件。

本任务的接受命令替代默认全套：所有改动 shell 用 bash -n，git diff --check "$(git merge-base HEAD main)" HEAD，OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate split-guidance-by-role --type change --strict --no-interactive。报告列实跑命令、原始结果与未验范围。不占、不试取、不删除共享锁；不跑全量或其他任务检查。只在本人工作树本任务分支小步提交，附 P546 和 Agent: dev；报告 docs/team/reports/P546-dev.md。公开账本不用真实用户名、其他项目名、绝对家目录或凭据。不改看板、项目运行状态、其他项目，不推送合并。

## 2026-12-17 · 仅处理本地开发基准变化

原任务按 D293 继续。V229 对真实 PM 的部分观察保持原判，不是本次返工理由，不重跑。P545 与 P550 已在 dev 完成，旧候选与当前基准有重叠，见主检出 reviews/V229.md 末段、D297–D299 和已定稿 authorize-development-merges/design.md 第 4 节。以本段为本轮范围。只在本人干净任务工作树、原分支 HEAD 30fe12046b8385560fec1fe80c94df6074d3eb46，确认后仅准将固定开发基准 de7cea4e371570df8af423f1d72b0e6070784409 同步进本人任务分支（git merge --no-commit --no-ff 该 SHA，正常冲突按下述处理，核后单独提交，带 P546 和 Agent: dev）。不可反向合入 dev、切换他人分支、改写历史或推送。旧候选保留可追。若工作树不净、出现范围外冲突或新产品取舍，停并交回，不以整页选边覆盖。

仅手动调整本来允许的重叠指引。预览冲突在 skills/teamsmith/ 下 SKILL.md、references/{protocol,troubleshooting,workflows}.md、templates/{AGENTS.section.md.tmpl,PROTOCOL.md.tmpl,pm-prompt.md.tmpl}。同时核自动合成的 teamsmith-init/SKILL.md、references/migration.md 和 tests/smoke.sh，保留完整 P545 排队改动、P550 的专用开发分支授权、远端操作分开、禁止 PM 自改产品、原验证者复核等。保持角色分工与指路，不另造规则、不改检测逻辑，不借机改写非重叠区域。相对固定 dev 只可落原 20 条路径内；原 task 已有修复不可丢。仅另更新本人报告，列明逐处取舍、未变证据、尚需独立核查内容。

本轮只准静态文本与 Git 差异核查，git diff --cached --check、git diff --check de7cea4e HEAD、git diff --name-status de7cea4e HEAD，核无遗留冲突标记及越界。仅确需动到已授权 shell 时 bash -n。禁止行为测试、安装、team review、运行示例、额外模型、锁操作或修改任何现用项目状态。不要改已定稿规格、其他项目记录或清单。独立验收另行安排。

05:23 UTC · 基准同步已完成，勿重复。仅在本人分支 4aa98a19 上修正 skills/teamsmith/templates/PROTOCOL.md.tmpl 第 5 步（31–39 行）和本人报告。V229 eaa7f448 经 PM 核实：平台先合时不能又做本地 squash。按 workflows.md:255–265 与原基准，两条路明确互斥或简洁转引，不丢独立授权、产品冲突移交、合入版复核和关闭条件。只读对照、git diff --check，提交后停。勿改其它文件，不动旧排队问题，不执行示例、模型、安装、测试或其它实测。

05:32 UTC · 380f7e50 已获独立结论，但 PM 最终核差异发现两处新增静默处理违反仓库规则，见主检出 reviews/V229.md 05:32 末段。原任务仅修 scripts/lib/cmd-agents.sh 的新增 daily_real 和 tests/smoke.sh 新增字面检查及其调用（都在 skills/teamsmith 下），另更新本人报告。复用已解析的本次来源，不能改变缺页行为或改用同名副本；字面检查只把确实没有匹配当成功，缺失、读错应失败，不隐藏错误。不扩展到其他历史函数，不改指引，不加测试或检查项。不再合并基准。只准静态走读、bash -n 两个文件、git diff --check 和本人分支提交。严禁执行测试、示例、安装、模型或容器。
