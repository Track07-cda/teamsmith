# P533 · 修正卡住时的取证、帮助声明和关键回复检查

agent: dev-bob · status: DONE（作者静态交付，行为待独立复验） · time: 2026-12-14T05:38:53Z

branch: `task/P533-release-diagnostics-help-replies` · PR/MR: —

0.5.0 首轮完整检查分到本单的四条失败已逐条处理：挂住时按确切子进程取证，帮助走查按真实标签命令判定参数，`status` 和 `digest` 标为只读，关键回复按完整显示结果比对。静态检查退出 0；本席未运行行为测试，不据此判定发布检查通过。

## 交付与原始坐标

原始基准：V219 固定版本 `a3490000b116`，`8416f518:docs/team/reports/V219-verify.md`。下列行号来自 `failure-index.tsv`；子日志在同一私有根的 `t/teamsmith-smoke-work-0c9a453f.5qcW3r/`。原件未复制进仓库，挂住现场仅用脚本筛出目标的 PID、PPID、状态和命中布尔值。

| 原始坐标 | 原因与修正 |
|---|---|
| 第 6 段 §0f / L326；`p70-stuck.log`、`p70-stuck/.teamsmith-smoke-scene.*/summary.txt` | 私有摘要中，夹具启动的常驻子进程确实在子孙表里，PPID 等于套件 PID，状态 `S`；旧 `sleep 0.2` 文本未命中。轮换的短命 `sleep` 不是要确认的进程。`ba601973`：启动时记录 `$!`，不再用命令行认进程。PM 静态审阅 `7c8d5c67` 指出，缺命令短名无法事后辨认命令，而且把快照的 60 行上限用于树可能丢父进程行。`c10f1bad` 按 `verification/spec.md:2025,2043–47` 分开记录本次套件的子孙树和该树的有界快照；仅后者最多 60 条。两者仅有 PID、PPID、状态和命令短名（`comm`），不读取完整参数、环境或全机进程表。§0f 在树内核对确切 PID、直接父进程、存活状态和非空命令短名；只在快照中出现不算。挂住上限、停跑顺序、已有日志与未升级断言不变。 |
| 第 116 段 §51 / L5688；`routes.log` L5、30、89–93、180 | 用法走查只从 Bash 读取命令层级，没读 `board label` 实际委托的 JS 解析表，导致 `add\|remove` 无法归属；带旗标的叶命令也被归到笼统的 `board label`。日志中的未知参数已返回 2，但旧检查不认 JS 的具体诊断。`b634ce4b`、`c1a8176e`：从 JS 表识别叶命令，正反检查都识别明确点名的未知选项诊断和退出码 2；无旗标的 `add`、`remove` 也逐一验证未知选项，原有「必须从帮助走查得到旗标路径」的检查保留。未改变 CLI 解析或用法文字。 |
| 第 116 段 §51 / L5705；`help-surface.log` L59–64、80–85 | 两命令均退出 0、指纹无变化，旧声明却是 `writes-state`，并声称触碰 `state`。`b634ce4b`：只改 `commands.tsv` 的效应和触碰项为 `read-only`、`-`；保留现有只读指纹和第二次执行不变的检查，不改 `status`、`digest` 实现。依据 `openspec/specs/help-surface/spec.md` 的 `Every behaviour a help page states is declared and probed`。 |
| 第 131 段 §62 / L6067；`p234-key-replies.log` L57–58 | `panel/src/sanitize.ts` 已从 `text-sanitize.mjs` 导入净化，旧比较在 TS 里找正则拿到空输入哈希；紧邻的所谓两侧比对实际用的是测试中复制的正则和 `replies.mjs`。`41492f77`：移除哈希和测试里的净化实现，用同一输入及固定的完整可见正文核对面板实际导入的函数和真实 `reply show --json` 显示；保留原 CLI 文本检查，输入含 CR、OSC、CSI、C1 CSI、两字节 ESC 和零宽字符。任一侧保留控制字符、删除可见内容或双方同样输出错误，固定预期仍会报错。|

变更范围：`skills/teamsmith/tests/smoke.sh` 仅 §0f；`tests/lib/section-guard.sh` 仅夹具 PID 记录与现场；另改 `tests/routes.sh`、`tests/key-replies.sh` 和 `scripts/strings/commands.tsv` 两条声明。`change: -`，没有更改 OpenSpec、命令实现、发布版本或其他段；正式说明作为比对依据，不作为通过证明。

## 已执行的检查

```text
$ git diff --check 069c387d HEAD  # 执行时 HEAD=c1a8176e
rc=0（无诊断）
$ for f in skills/teamsmith/tests/{smoke,lib/section-guard,routes,key-replies}.sh; do bash -n "$f"; done
bash -n skills/teamsmith/tests/smoke.sh rc=0
bash -n skills/teamsmith/tests/lib/section-guard.sh rc=0
bash -n skills/teamsmith/tests/routes.sh rc=0
bash -n skills/teamsmith/tests/key-replies.sh rc=0
```

返修 `c10f1bad` 提交前：`git diff --check` 退出 0；`bash -n skills/teamsmith/tests/lib/section-guard.sh` 与 `bash -n skills/teamsmith/tests/smoke.sh` 各退出 0。读改动确认 `ps` 仅查询本次套件子孙的 PID，`tail -60` 只用于独立快照，§0f 只在树内找目标行。返修未读旧私有现场、未运行行为测试，其余三项未改。

静态字段检查：`status`、`digest` 每行 15 列，均为 `faces=- effect=read-only auth=none undo=idempotent`；`board label add|remove <ID> <name>...` 仍在帮助清单，`add`、`remove` 均在 `task-labels.mjs` 实际选项表。首次静态读取把 TSV 列下标写偏一列而退出 1；按 0 起始下标修正后退出 0，未运行 CLI。

Ledger ban: **未运行**（任务书把作者验收限定为静态检查，不授权此项；无 `hits` 或退出码）。未运行 OpenSpec、完整或选段 smoke、三份行为夹具、旧版反例、面板会话或安装。改前反例是上表 V219 原始读数；改后与故意破坏的对照由独立席位执行，截至本报告没有改后行为读数。

## 交给独立复验

在 PM 准备的固定独立检出、沿用 V219 已确立的安全容器和私有临时根；建议最短范围如下，本席未执行：

```bash
TEAM_META=0 bash skills/teamsmith/tests/smoke.sh --select 0f </dev/null
bash skills/teamsmith/tests/routes.sh walk control
TEAM_HELP_SURFACE_ONLY='status digest' bash skills/teamsmith/tests/help-surface.sh --select claims
bash skills/teamsmith/tests/key-replies.sh --select paths
```

同轮对照各失败：在私有副本故意让目标 PID 行从子孙树消失但留其在快照，或去掉树中该行的命令短名，§0f 须报错；不登记 `board label` 的 JS 叶命令时，走查须点名 `add|remove` 无法归属，让任一标签叶命令吞掉 `--frobnicate-probe` 时，对照须报该路径；将 `status`、`digest` 声明复原为 `writes-state` 时，须点名两者无状态变化；分别让净化漏掉一种控制字符时，关键回复比对须报错。只用夹具进程，现场证据不导出宿主命令行、环境或其他进程信息。

无范围偏离，提交仅留在本地任务分支；未推送、合并、重启或修改运行现场。
