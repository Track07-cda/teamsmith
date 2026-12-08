---
id: V215
title: 独立实测摘要和巡检只统计任务表
agent: verify
deps: P523,V214
category: verify
phase: opsx-verify
change: scope-pending-to-task-table
specs: board-and-status,watchdog
deltas: -
branch: task/V215-scope-pending-to-task-table-verify
---

# V215 · 同一份看板，新旧代码分别读取

实现者 dev，本席未参与。PM 固定候选 `643a5a0ab582919c9535bab9501e0349e4ae89ea` 的干净独立检出 `/var/tmp/p524-review-643a5a0a.05T9ux`，受检产品提交 `e7338d96ef60`，相差仅作者报告。基线 `0e720133f5a253c67ee166ebd2887deecada87b3`，旧读法固定 `305166b7f381aaa07f8fa747aac33b6ee44e5df1`，不是历史摘要那份旧输入。读 AGENTS、本人线程、归属、P524 末段、固定的作者报告和已经接受的设计；用 OpenSpec status、instructions apply 读取工件指向。未勾 2.3 是本次独立验证，不编辑候选。

只执行已审的 2.1、2.2、2.3，由本人从席位工作树用一次原生 `team review P524`。新建 `e=$(mktemp -d -p /var/tmp v215.XXXXXX)`，证据根和脚本只属于本次；完整输出写磁盘，保留各命令 stdout/stderr、exit、时间和私有现场。runner 保持原生共用锁及超时、真实 PATH 与子进程父链，隔离 HOME、Git、TMUX、临时目录及所有 TEAM 根、Pi 身份和实际项目；不从外层真实 tmux 带 socket。不联网、不启动模型。传 `TEAM_TMP_KEEP=1`／`TEAM_SMOKE_KEEP=1` 保存实际证据；验证缺项记失败或未验证，不盲重试。

```bash
TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock \
 TEAM_GATES="bash $e/run.sh" bash skills/teamsmith/scripts/team review P524 \
 --dir /var/tmp/p524-review-643a5a0a.05T9ux \
 --branch 643a5a0ab582919c9535bab9501e0349e4ae89ea
```

1. 按 2.1/2.3 从固定检出的 `pulse-nudge-key.sh --observers` 运行一次。为在同一次测试的同一带 ID 输入时段读旧 CLI，允许只在证据目录复制候选脚本：将 `SELF_DIR` 定向固定检出的原 tests 路径以加载同一 helper、产品和输入，只在 `id-*` 比较结束、恢复 P912/确认已读之前插入一次旧 CLI 读取对照。保留原脚本与私有副本精确 diff。用 `git archive` 解包精确旧 `skills/teamsmith/scripts` 至本次私有 `$O/old-cli`，候选始终取固定检出；旧版只用 `pk_in` 同一 `$R`、HOME、tmux shim、未读、看板及状态调用真实 `digest` 与 `__panel-data --block pending`，覆盖缓存默认/关闭和待办开关开/关。读取前后核字节、时间与目录集合，留双方的同一份输入、数字、文本及退出值；旧版开启应为 2、候选 1，关闭两者不算 todo。对照完成即回到原执行，不改候选检出或降低原断言，不额外再跑一遍观察模式；不运行旧巡检。新纯中文无尾竖线的正例独立于旧版带 ID 对照。保存 P914 真表内重复的反例，实际生成的唯一 P914 提醒/来源、P913 真缺说明、无 Outbox 的只读证据、空/坏/缺表区分及原 [5] 输出。
2. 一次 `TEAM_SMOKE_KEEP=1 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --select 11b </dev/null`，含选择器必要前置；校验独立路径和私有 tmux socket 证据。空任务表只剩表外 todo/blocked 的 ② 必须实际停在同一个空闲 pane、无普通提醒、未启动、原容量/巡检记录写出。③ 的真任务普通提醒保留，④ 真实未读仍正常启动私有假 PM，保留新进程或参数痕迹、启动记录与原通知。只跑这一段，不重跑 §59 全部模式、27-b、面板或整套。旧启动未实测不能声称观察到；历史 P520 样本仅证明原摘要计数错误。

两项串行，保持任一失败非零；准备失败如实报告首个未达步骤，不用缺执行或历史材料算本次通过。长任务用 `team_bg_run` 启动后结束本轮，完成通知再收取。原生工具唯一可写主项目 `docs/team/reviews/P524.md` 与 `docs/team/reviews/P524-verify.log`；本人分支只写 `docs/team/reports/V215-verify.md`，按完整度、正确性、一致性和实际未测边界交回。无推送、合并、重启、归档或其他项目写入。候选与合并版是两阶段；等后续另给合并提交。

## 修正后的只读核对，不重跑行为

首轮候选 `643a5a0a` 正式 FAIL（报告 `efe77969`）保留，归档 `.pi/team/state/evidence/P524/round1/` 已逐项校验。本轮固定候选 `f1aa57611ef55fb41e261ea44048f073adef9d8b`，独立干净检出 `/var/tmp/p524-review-f1aa5761.Y36rCl`。沿用本人原任务、模型和会话。原生 `team review P524 --dir /var/tmp/p524-review-f1aa5761.Y36rCl --branch f1aa57611ef55fb41e261ea44048f073adef9d8b` 仅跑本人新的只读脚本，原生失败两份已有备份可替换，原件另存新根。不要再执行产品、任何读入口、终端、旧 CLI 或测试。

1. 对比两完整 SHA、固定 Git 树与干净工作区；确认每个产品文件同一字节，两份差异仅这条现有 `pk_observer_pending chinese` 的预期及作者报告。其他输入、断言、测试其余处不变。
2. 用候选实际修正行与首轮 `chinese.digest`、`chinese.json` 的原始字段、完整字符串核对，需精确确认 `inbox=4 reports=2 todo=1 wip=0 review=0 blocked=1 stopped=0 meetings=0 total=8`、摘要建议 P913、不报 P915、相同看板/状态前后快照。不得手写预期然后只测自己；检查实际候选测试行声明。日志文件可从原私有根取，与 `round1/V215-raw.tar.gz` 内同名原件字节对照。
3. 承接首轮同输入新旧对照、P914 提示及 §11b 通过事实，各保存来源和首轮失败边界；`id-readback-final.stdout` 修正比较已执行，不必再做。其余只保存前一轮证据，不将组合结果说成 86/0 或新版本实跑。原生结果与原报告追加结论后，在本人分支提交。通过即交 PM 评估组合证据，未授权合并版下一轮。

只读脚本保留真实退出值和输出，命令少、证据可从文件复读；无需独立构建/运行真实项目或申请更多测试。

## 合并版：只核字节，不运行产品

候选通过；合并 `ee54f78c0c25f6e94a2cff9355238614447e143c` 已同步 `dev`，独立干净检出 `/var/tmp/p524-merged-ee54f78c`。原验证者原分支，只读核：相对合并父提交，受影响的 4 个 `skills/teamsmith` 路径以及变更任务清单与固定候选 `f1aa57611ef5` 逐字节相同；合并未添加其他产品差异。确认已存首轮、第二轮原件校验值和候选第二轮正式 PASS；引用原始摘要、提醒和恢复的验收记录，不复跑。用一次原生 `team review P524`、本人最小只读脚本，绑合并 SHA；留存原始退出值、路径与报告，原失败记录不覆盖归档。不检查或操作在用的 Pulse、PM、看板或配置、不运行静态校验/产品/全套。最后只提交本席报告，供 PM 关单。
