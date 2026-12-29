---
id: V272
title: 独立核对项目问答、实收与隐私边界
agent: dev-bob
deps: P596,V268,V269
category: verify
phase: verify
change: add-interaction-agent
specs: pm-lifecycle,notify-and-inbox,memory-and-deps
deltas: -
branch: task/V272-interaction-questions-verify
---

只验 P600 的 1.2，先独立读固定问答代码，再等合成版本。你曾复核提案，未参与本变更实施。V271 只审启动，本轮不重复其五项退修，不因接线尚未合成误判收发代码已经可用。先读 AGENTS.md、自己线程、主检出 OWNERSHIP、P600 任务书、D333/D336/D337、提案 ACCEPTED、V271 首轮报告及启动交接。按同源 worker、opsx-verify、workflows §E 操作，读本变更所有方案材料和对应正式规格。主检出的文字仅用于分工；独立代码检出如下。

`/var/tmp/p600-review.UDQV2YPn`，身份 `61:493350535:700:1000`。仅从该干净检出读候选，前后均核 realpath、身份、HEAD、树、无改动（含忽略文件）。预期提交 9d2fe5ab295e631950bd820691765c063fb0804a、树 5f5642d08b2e065d97c5b85dcb34f83f9a2ec6d4，相对 c40d6d622 四件；不运行或合入。启动作者另交的 be0faa95a 仅作接口对照，不是合成版。
```bash
export TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"
cd /var/tmp/p600-review.UDQV2YPn
realpath -e . && stat -c '%d:%i:%a:%u' .
git rev-parse HEAD 'HEAD^{tree}'
git status --porcelain --ignored
openspec list --json
openspec status --change add-interaction-agent --json
openspec instructions apply --change add-interaction-agent --json
git diff --check c40d6d622 HEAD
git diff c40d6d622 HEAD
git show be0faa95a40d4055388fcecfeeba122f2c525319:skills/teamsmith/extension/team-chat-launch.ts
git show be0faa95a40d4055388fcecfeeba122f2c525319:skills/teamsmith/scripts/chat-launch.mjs
```

已知启动方 W1 交接：新启动将用已核实位于项目外的物理目录，当前问答侧按 HOME 文本拼路径（team-chat-exchange.ts:22,57,119,122）。核该差异对两端实际加载和未采用项目的影响，列入同一轮交接；不要改共享 reply-capture.mjs。

对照已装 Pi 的公开接口和实现，记录版本与行号，不运行 Pi。看两端各自何时注册、实际可见哪些工具；忙闲、离线、换会话、换来源、待命、投递后缺实收、已实收但未处理、已答未显示时，问题、答复和必要证据能否到正确对象。追到真实事件和屏幕边界，不以工具返回或预览为实收。核定向内容能否进入普通收件、项目记录、共享诊断、关键回复或无关会话，是否会自动触发工作、重复问答或改动草稿。核并发、失败及中断的可见后果和恢复路径，不做假想攻击推演。核 B 的实际选择与 S25d 断言能否证伪真实差异，特别是替代事件和实际 Pi 的区别。不要重审未实施的后续项。

本轮只做以上静态复核。只交 `docs/team/reports/V272-dev-bob.md`，以是否可进入合成核验开头，按完整性、正确性和一致性列真实反例、位置、影响、最小修正归属及尚需实测处，一次列齐，不把源码推导说成实测。缺口写 BLOCKED: 并通知 PM。不得写候选、修改清单或其他工作树、读真实会话、配置或凭据。不得执行产品、套件、容器、模型、联网或中央 review，不处置副本。后续合成版及合入复核在本任务另给固定版本与隔离边界。
只在本人工作树以 V272 和 Agent: dev-bob 提交报告，先核 `pwd`、`git branch --show-current`、`git diff --cached --check`、`git diff --cached --name-only`。报告提交前后各一次：
```bash
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
附实际命令、退出码和必要输出，后一次名单结果只随通知。遇错停止查因，不盲重跑。长命令用 team_bg_run 后结束当轮；本地交付，不推送。
