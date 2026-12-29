---
id: P600
title: 在独立对话中向 PM 查询项目事实并接收答复
agent: dev3
deps: P596,V268,V269
category: code
phase: apply
change: add-interaction-agent
specs: pm-lifecycle,notify-and-inbox,memory-and-deps
deltas: -
branch: task/P600-interaction-questions
---

仅做 tasks.md **1.2** 的独立收发、定向指引和 B 的既有用例调整。1.1 正独立核验，未证明的能力不能当作已生效。先交可单独审阅的问答小提交，不等发布，不改 1.1，不启用交办。
先读 AGENTS.md、本人线程、主检出最新 OWNERSHIP、D333/D336/D337 及 reviews/add-interaction-agent-proposal.md 的 ACCEPTED 结论。按同源 worker 和对应阶段指引，核项目、状态、指令、全部工件及相关正式条款：
```bash
export TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"
openspec list --json
openspec status --change add-interaction-agent --json
openspec instructions apply --change add-interaction-agent --json
```

在本人从 dev 建立的分支开发。应含 b00b04843，原变更目录树 b049288667e3d73b0c8de66989c8abade8f3d147。按 design §1–3、Migration、P594 调查和下列**固定接口**核实，不读浮动分支、不合入 P599、不自行复制启动代码。PM 另备合成版本交接；没有该版本时可以先做独立实现，不能声称已接通。
```bash
c=2e71b1821ee491805f4ea180850d10233683e15e
git rev-parse "$c^{tree}" HEAD:openspec/changes/add-interaction-agent
git show "$c:docs/team/reports/P599-dev2.md"
git show "$c:skills/teamsmith/extension/team-chat-launch.ts"
git show "$c:skills/teamsmith/scripts/chat-launch.mjs"
git diff b00b04843 "$c" -- skills/teamsmith/scripts/lib/common.sh skills/teamsmith/templates/chat-prompt.md.tmpl
```
P599 树 8cd765111faa68ed0e9629dd778624cf515b9178。交互侧已有 resolveInteractionIdentity(pi, ctx)；启动方只认同源 team-chat-exchange.ts 的 team_chat_ask、team_chat_pending。PM 侧看 scripts/reply-capture.mjs:625 的 resolvePMIdentity 及调用处，按实际接口，不把 PM 在跑当作连接。普通 inbox、提醒、待命、关键回复和 worker 均不移作问答。与启动、状态显示、输入时重新核对、响应到屏幕有关的接线缺口，尽早把**固定提交、必要参数和反例**交 PM，由原启动作者补齐，不并写。

限 skills/teamsmith/extension/team-chat-exchange.ts，确需两端共用的纯收发逻辑可放 skills/teamsmith/scripts/chat-exchange.mjs。指引限本扩展定向作用的部分；若要改模板，先交具体位置。用现有 tests/team-inbox-watch-harness.mjs 的消息样本改做双向对照，保留原普通收件断言和外层可见的检查名；不增测试段、不改 smoke.sh、无新增产品自测。定向身份和实收判断不可省：普通收件预览不证明哪个实际会话收到这条问题或答复。若原样本不能兼顾，列出可替换样本和缺口给 PM，先交其余代码。不得动其他文件、正式规格、配置、派单、草稿、旧消息路径；不做 1.3 及以后。进度 1.2 待固定接线与实际核对后另行交接，本轮不写共用 tasks.md。

先在本人分支只做静态检查，替代全套。B 依赖启动作者的定向加载和完整测试副本，留合成后由 PM 安排；第一、三组由非作者隔离验收。不得在宿主启动团队、跑套件、真实 Pi、模型或联网。
```bash
git diff --check
openspec validate add-interaction-agent --strict --no-interactive
node --check skills/teamsmith/tests/team-inbox-watch-harness.mjs
# 若创建了下列共用文件
node --check skills/teamsmith/scripts/chat-exchange.mjs
```
报告 docs/team/reports/P600-dev3.md；产品、现有测试、报告分提交，含 P600 与 Agent: dev3。注明原反例怎么证伪、没有动哪些旧入口以及尚需接线处，未集成时只报部分完成。
只在本人工作树、小步提交，提交前核 `pwd`、`git branch --show-current`、`git diff --cached --check` 和 `git diff --cached --name-only`。报告提交前后分别执行：
```bash
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
后一次结果只随通知，不预写。短报结论先行，附实际命令、版本、行号、退出码、关键输出和未验事项。失败保留原件，查因，缺权限或证据写 BLOCKED: 并通知 PM，别默跳或盲重跑。长命令用 team_bg_run 后结束当轮。只在本地，不推送、不改在用项目配置、安装或会话，不接触凭据或其他人的工作树。
