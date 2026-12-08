---
id: A24
title: 同步任务表待办判定的正式说明
agent: dev2
deps: P524,V215
category: docs
phase: archive
change: scope-pending-to-task-table
specs: board-and-status,watchdog,panel
deltas: -
branch: task/A24-archive-scope-pending-to-task-table
---

# A24 · 同步已核实的两份说明

读 AGENTS、线程、OWNERSHIP、D241/D276 及 `docs/team/reviews/V215.md`。实施 dev，验证 verify；合并 `ee54f78c` 的产品与候选完全相同，原验证者 `8d9087bf` 的合并证据已接受。只补正式说明，不碰产品、测试、当前 Pulse、看板或发布。

在本人干净任务工作树执行 `team change status scope-pending-to-task-table`；只有本单可待完成，实施清单须 5/5（以实际计数为准）。按已固定 OpenSpec 工具，用 `mktemp -d -p /var/tmp a24-board-pending-archive.XXXXXX` 的私有副本先试原生 `openspec archive -y scope-pending-to-task-table`；核对内容再在本人分支执行。不手搬、不跳过同步或改待同步文字。若出现冲突、新条款取舍或意外写集，留原件并回报。

只允许原生日期目录中的原件原字节移动，以及 `board-and-status` 新增已审一条、`watchdog` 修改同名一条；`panel` 正式说明不改。比较试做与正式结果，保留其余要求、内容、顺序。仅按本仓 D226 运行 `openspec validate --all`、`bash skills/teamsmith/tests/spec-refs.sh --check` 和账本隐私、字节、Git 范围核对。不重跑全库 strict、产品、终端、发布。本人报告 `docs/team/reports/A24-dev2.md` 带真实命令、退出值、私有证据路径。原生同步和本人报告小步提交（A24 / `Agent: dev2`）；不推送、不中途清理试做根。
