---
id: P568
title: 在专用终端准备后定义测试窗口清理
agent: dev2
category: code
phase: apply
change: -
anchor: none (infra) — 修复 P561 伸入测试终端隔离检查的定义顺序，不改产品
specs: verification
deltas: -
branch: task/P568-private-cleanup-order
---

03:51 UTC · 已核 622cf70a，保留修订不动。仅在原分支更正本人报告 523886d4：原失败部分误用了修订后行号。逐一核 v0.5.0、dee1e969 和 622cf70a，原冻结版定义 336，私有目录 343–344，包装 347–348，核验 349，首次 dispatch 辅助调用 449；不要混用三版。推荐精简多余行号，仅保留能核对的关键位置。任务书所指检查器确为 tmux-lint.pl，不是 .sh。仅静态核对并提交报告，不改代码、不跑测试，交回独立验收。

读 AGENTS、自己的线程、OWNERSHIP、D294/295/308、P561 与 V238、tests/task-model-routing.sh 和 tests/lib/model-routing-roles.sh 调用顺序、tests/tmux-lint.sh 的源码。V245 冻结版 dee1e969 的第 31 节原件 m28-lint.log 首错为 task-model-routing.sh:333 tmux kill-window -t routing-fixture:$1 缺隔离证据，扫描 84 份脚本、196 个变更命令，仅此一条。真实定义在 336 行，不能假定报告行号准确。P561 把定义提到专用终端环境建立之前，运行时 8 次调用有 V238 实证，不等于静态检查也会接受。

只可修改 skills/teamsmith/tests/task-model-routing.sh 内原 stop_fixture_seat 定义位置及紧邻说明。优先移至首次设好并验证私有终端之后、任何实际调用之前；先确认独立选择各分组时均已定义且处于正确环境，尤其 dispatch、resume、limits、transaction、boundary、角色辅助调用。若单纯移动不足以保证，请明确 BLOCKED 并交还。保留 P561 的清理语义和所有既有检查，不新增命令、判断、豁免、错误吞没，不动检查器、产品、配置、规格、其它路径。仅在本人工作树、本人分支工作，目标文件与 dee1e969 对照。交 docs/team/reports/P568-dev2.md，解释原失败、所有调用先后关系、变更边界与待验证项。

本轮只允许静态阅读、rg、只读 Git、bash -n 目标文件、git diff --check 与 git diff --cached --check。禁止产品或测试命令、终端操作、容器、锁、清理、触碰 V245 运行现场。后续独立验收。修订与报告分开本地提交，含 P568、Agent: dev2，不推送合并。
