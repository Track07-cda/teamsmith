---
id: A23
title: 同步普通巡检和任务摘要的正式说明
agent: dev2
deps: P519,V211
category: docs
phase: archive
change: pulse-actionable-notices
specs: watchdog,board-and-status,init-skill,notify-and-inbox,panel
deltas: -
branch: task/A23-archive-pulse-actionable-notices
---

# A23 · 只同步已验收的说明

先读 AGENTS、自己的线程、OWNERSHIP、D273、`docs/team/reviews/V211.md`、验证者报告和项目的归档流程。实施 dev，验证 verify。原方案 `6e8cbe8d3fd2` 的五份 delta 在最终合并 `22c48eca57e4` 未变。原验证者 `7d562c5c49ea` 的最终证据已由 PM 接受。首轮及两次首次摘要失败仍是历史 FAIL；未审核提交缺乏正式交回依据、同文通知回放、0b 三项、真实模型和未选段不算已测；摘要旧统计错列待办已另记 ROADMAP，不属于本次文档写集。按 D241、D273 仅确认既定文字同步，不能另作产品决定。

在自己的干净 A23 工作树/任务分支运行 `bash skills/teamsmith/scripts/team change status pulse-actionable-notices`；只允许本单精确 ID 且 phase=archive 的自阻塞，另外五项已完成、实施清单 10/10。按固定工具链先在 `mktemp -d -p /var/tmp a23-pulse-notices-archive.XXXXXX` 的私有副本试做原生 `openspec archive -y pulse-actionable-notices`。比对试做结果符合后才在自己的 A23 分支原生执行；不手搬、不跳过同步、不改待同步源文。若出现额外冲突、条款或警告需要新裁定，保留原件并交回。

核对九份原件（含隐藏元数据、五份 delta）原字节进入同一原生日期目录。正式规格只同步该五份 delta 点名的目标：watchdog 移除两条旧要求、新增两条已审要求；其他四份规格共修改五个同名要求。按块核正文及场景，保留既有 Purpose 和其余正文与顺序；比较完整试做与正式结果。若仅原生排版产生边界空行，按 D266 逐处记录，不借机重写长条款。

验收限于 `openspec validate --all`、`bash skills/teamsmith/tests/spec-refs.sh --check`、Git 差异/字节核对及项目既有账本隐私检查。不跑产品、全仓 strict、实机或发布；不改配置、看板、提醒、任务总数或运行中的 Pulse。交付报告 `docs/team/reports/A23-dev2.md` 列实际命令、退出值、差异与私有证据路径；原生归档、本人报告小步提交，A23 / `Agent: dev2`，不推送不合并。本人试做根等 PM 收证后再清理。
