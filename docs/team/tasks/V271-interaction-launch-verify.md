---
id: V271
title: 独立核对对话入口、选模及私有会话启动
agent: verify
deps: P596,V268,V269
category: verify
phase: verify
change: add-interaction-agent
specs: init-skill,pm-lifecycle,memory-and-deps
deltas: -
branch: task/V271-interaction-launch-verify
---

12-29 20:03 UTC · 原人、原分支、原会话续审，首轮原文保留。以下新候选取代旧检出的使用位置，旧检出保留不动。**只读静态核对**，不得运行 Pi、A、其他套件、容器、模型或正式 review。先读主检出的 P599 19:46、19:48、19:59 及 OWNERSHIP 和 V272 的 F2、F5–F6、W2 归属；本次固定提交止于启动修订，后续原窗补显和 P600 问答未合成，另行核验。检查旧版五项反例和三项风险，重点复核真实 Pi 的消息、工具来源、系统段、启动时机、配置和模型选择；已确认不受影响的内容不重复。指出仍可阻碍实测的确定反例、实测才可核的部分和是否能进入 A，不能以存在代码判通过。只在自己的 V271 报告追加增量，命令、提交、范围和记录扫描同下。前后核：
```bash
cd /var/tmp/p599-r2.cj1ZVXTL
realpath -e . && stat -c '%d:%i:%a:%u' .   # 61:493369208:700:1000
git rev-parse HEAD 'HEAD^{tree}'  # 72bdfc52835a6048b986f4a51b5e6cfc38cd435f / e533bb299f63f43eb99a247fc956a90f8e997a3d
git status --porcelain --ignored  # 空
git diff --name-status 2e71b1821 HEAD  # 11 件，含报告
git diff 2e71b1821 HEAD
git diff --check 2e71b1821 HEAD
```
原范围的规格命令仍在这个独立检出运行。勿读取浮动分支，勿核验新的交办功能。

独立验 P599 的 1.1，不验自己的工作。本轮先在独立检出做源码和证据审阅，发现阻碍合入的反例一次交齐，避免先搭环境再返工。按主检出任务书 P599 最新交接、设计 §1–2、迁移段和正式规格衡量，不把尚未实施的 1.2 收发或交办当成已经可用。看原始行为，不以作者报告或清单勾选作证。

候选 /var/tmp/p599-review.zxwg1c0N，61:493328616:700:1000。前后均核 realpath、stat、HEAD 为 2e71b1821ee491805f4ea180850d10233683e15e、树 8cd765111faa68ed0e9629dd778624cf515b9178、git status --porcelain --ignored 为空。基准 b00b0484314093e5c25a60a72f89c8f5ee186d56，差异 25 件含作者报告。只读检查从此候选执行。
先读 AGENTS.md、本人线程、主检出最新 OWNERSHIP、D333/D336/D337 及 reviews/add-interaction-agent-proposal.md 的 ACCEPTED 结论。按同源 worker 和对应阶段指引，核项目、状态、指令、全部工件及相关正式条款：
```bash
export TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"
openspec list --json
openspec status --change add-interaction-agent --json
openspec instructions apply --change add-interaction-agent --json
```

```bash
git rev-parse HEAD 'HEAD^{tree}'
git diff --name-status b00b04843 HEAD
git diff b00b04843 HEAD
git diff --check b00b04843 HEAD
wc -l skills/teamsmith-init/SKILL.md
```
对照实际可用 Pi 包的公开接口、实现及本仓已知可工作的调用，给版本与位置，不运行 Pi、不读用户目录里的会话或设置。重点找记录参数的假程序看不见的差异：扩展实际拿到的事件与上下文、RPC 首次/续开、模型和后缀、无工具及将来挂入同源工具的边界、失败或未发言即退出后能否继续，选择/预览/取消后实际写了什么。按 1.1 逐项看两种首次流程、旧配置和选模、两终端同开、同名窗口、换服务和私人历史、就绪与未连接提示、共用模板及普通入口有无退化。区分可定位的错误、仅推测的风险、已测、需实测。看 A、help-surface claims、routes promises 能证伪什么，哪几项仍需在隔离后对照。不可因助理模拟值符合产品的预期就当成真实运行。

本轮只做上述核对。在本人任务分支交 docs/team/reports/V271-verify.md，含 V271 与 Agent: verify，按完整性、正确性、一致性列 1.1 是否可进入执行检查、每个实际反例的触发方式与代码位置，以及后续取证所需的最小范围。静态审阅不替代独立实测，不判整项通过。当前不运行产品、测试、容器、真实模型、联网或 team review；执行检查及合入复核由 PM 按本轮结论在本任务另给固定版本、隔离边界及命令，不另造验收项目。不要改候选、进度、其他报告或清理副本。
只在本人工作树、小步提交，提交前核 `pwd`、`git branch --show-current`、`git diff --cached --check` 和 `git diff --cached --name-only`。报告提交前后分别执行：
```bash
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
后一次结果只随通知，不预写。短报结论先行，附实际命令、版本、行号、退出码、关键输出和未验事项。失败保留原件，查因，缺权限或证据写 BLOCKED: 并通知 PM，别默跳或盲重跑。长命令用 team_bg_run 后结束当轮。只在本地，不推送、不改在用项目配置、安装或会话，不接触凭据或其他人的工作树。
