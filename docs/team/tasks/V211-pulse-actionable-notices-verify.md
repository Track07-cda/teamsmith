---
id: V211
title: 独立实测普通巡检何时提醒 PM、先报哪项
agent: verify
deps: P518,V210
category: verify
phase: opsx-verify
change: pulse-actionable-notices
specs: watchdog,board-and-status,init-skill,notify-and-inbox,panel
deltas: -
branch: task/V211-pulse-actionable-notices-verify
---

# V211 · 对实际巡检、任务摘要与原有通知做一次独立核对

实现者 dev；本席未参与本变更的方案或实施。PM 已固定干净独立检出 `/var/tmp/p519-review-a5dc3a7d.2lmBCe`，完整 `a5dc3a7d321abea27b9562257e1cb99a68a38151`，最后产品提交 `a0d48508`，实施起点 `005dea56`；`417e642f` 是验收前退回的首稿，不是已验版本。先读 AGENTS、本人线程与归属、P519 任务末段、固定检出的作者报告、已接受方案 `82372e77`。按 verify skill 在固定检出读取原生 `openspec status --change pulse-actionable-notices --json`、`openspec instructions apply --change pulse-actionable-notices --json` 及所指工件。工件 3.1、3.2 是范围；不因 1.1 未勾就推断缺陷或擅自勾上。区分设计明知不能证明的交回与本来应可证明的结果。

从本人工作树执行原生 `team review P519`，保留真实外层身份、共用锁和默认超时；外层允许仅写主项目的 `docs/team/reviews/P519.md` 和 `docs/team/reviews/P519-verify.log`。先核对固定检出 HEAD、无工作树/忽略文件，确认前述作者提交与候选之间只改了报告。本人用 `mktemp -d -p /var/tmp v211.XXXXXX` 建证据根。runner 内从空环境传所需的真实程序 PATH、私有 HOME/Git、私有 tmux socket 基址、`TMPDIR=/var/tmp`（短 socket 回退也在 `/var/tmp`），以及外层已经取得的原生锁上下文；不得把真实 TEAM 根、TMUX、Pi 身份、凭据或现网收件箱传给试验，不伪造持锁/跳锁。内部测试自有的小审核用其独立锁，不向外层锁再排一次。写前确认私有路径/终端与在用项目不相交。不能确认就保留原因并停，不向在用 PM 发测试消息。只保留本轮现场；不得清理他人目录。

```bash
TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock \
 TEAM_GATES='bash /var/tmp/<本人证据根>/run.sh' \
 bash skills/teamsmith/scripts/team review P519 \
   --dir /var/tmp/p519-review-a5dc3a7d.2lmBCe \
   --branch a5dc3a7d321abea27b9562257e1cb99a68a38151
```

1. 按 3.1 在独立源一次运行 `TMPDIR=/var/tmp TEAM_SMOKE_KEEP=1 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --select 59,11b,12b,55 </dev/null`。沿用选择器自动带入的前置段，不另跑四遍。完整输出写磁盘，不用 `tail` 代替日志。记录各段和 §59 五种模式实际到达的位置、失败、跳过、耗时与退出值。结论引用同次真实证据：两个提交的旧计数相同但 B 的审核结果有新通知；只有新提交并没有交回时不催派单；同目录旧作业不顶替本次、完成与收取分开、接手与专用停工通知不重复；关闭清理。并发巡检与待命、草稿/实际排队/排水、中英文原消息与会议、标签精确权重及同分顺序等以原 2.1–2.6 对应记录判定，不另加场景。区分真实 CLI、小范围可控结果、实际私有终端，模拟的投递不算终端实收。
2. 按 3.2，仅当上一步的正常 `--transitions` 已实际走到且通过 **B 同计数的新结果** 对照，才在一次性副本只恢复旧的普通巡检按计数/类别决定发送这一处，使用同一候选、同样的输入与原 `--transitions` 入口跑一次 `TMPDIR=/var/tmp TEAM_TMP_KEEP=1 bash skills/teamsmith/tests/pulse-nudge-key.sh --transitions </dev/null`。保留改动的 diff、真实 A/B 输出与命名断言、退出值；不能用身份/准备失败或较早的失败代替 B 的对照。恢复副本并比对字节，不再跑相同正常模式。若正例没走到、运行记录不完整或不能分辨来源，记未验证和具体缺口，不自动重试、不以失败的准备冒充通过。

两步在一个本席后台批次内串行；`team_bg_run` 后结束回合，完成通知再收，最终原生退出反映真实结果。留 runner、完整输出、原生记录、测试临时根和可复查的原始日志/队列内容/画面。报告先给结论、各项证据路径和边界，再按 verify skill 给完整度/正确性/一致性；只在本人分支提交 `docs/team/reports/V211-verify.md`，带 V211 和 `Agent: verify`。不改候选、规格或现行看板，不运行全套、不重启在用 Pulse/PM、不调整待命或标签、不发版、不推送。合并后由同一人按另给的固定合并版做短核，本轮不做。
