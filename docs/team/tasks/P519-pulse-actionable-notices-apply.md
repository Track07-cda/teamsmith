---
id: P519
title: 让普通巡检按实际变化和标签优先级提醒 PM
agent: dev
deps: P518,V210
category: code
phase: opsx-apply
change: pulse-actionable-notices
specs: watchdog,board-and-status,init-skill,notify-and-inbox,panel
deltas: -
branch: task/P519-pulse-actionable-notices-apply
---

# P519 · 实施接受的普通巡检方案

D273；PM 方案审阅 `docs/team/reviews/pulse-actionable-notices-proposal.md` 为 ACCEPTED，原件 `6e8cbe8d3fd2`、独立审阅 `2543943e6c68` 已合入 `82372e77`。这是一个实施任务，不是新一轮探索。先读本工作树 AGENTS、本人线程与 OWNERSHIP。用 `openspec status --change pulse-actionable-notices --json` 及 `openspec instructions apply --change pulse-actionable-notices --json` 读实际工件：以这份 design、五份 delta 和 tasks 为准，不照首版或初步探索重新实施。

交付工件 1.1–2.6 所列的产品、原有测试及使用说明，小步提交：先打通同一来源的 digest/事项读取，再接普通发送与已有投递结果，随后替换原检查及过时的说明。只勾实际完成的实施项；3.1–3.2 需要独立执行，在作者分支留空。不要用代码里声称“可判定”或一组手写 PASS 代替真实来源。没有明确交回依据的普通提交（即使报告也改了）只供查看；会议与普通手工来信不补发；不另设登记来填补缺口。版本确定的独立结果与可派任务分别验证自己的行为。所有新普通提醒用通俗英文；原错误、任务标题、消息和来源原样保留。

**写入范围**（均相对本工作树）：
- `skills/teamsmith/scripts/lib/{cmd-status,cmd-watch,common}.sh`：共享现有读数、正常运行时的普通巡检决定及其调用；`lib/outbox.sh` 只在确有必要时向调用者暴露已存在的入队前拒绝分支，原有发送、草稿保护、入队、排水、直接通知及其结果不改。`scripts/task-labels.mjs` 只准复用既有精确权重排序，不复制计分规则或改标签数据。若内聚的读取/状态写入确需拆小文件，限 `skills/teamsmith/scripts/` 或 `scripts/lib/` 下的私有实现并从原入口引用；不另建公开命令、项目配置、服务、任务或投递记录系统。保持本项目正常目录/权限可用，不动现有待命写入、PM 生命周期、定时提醒或席位/会议直达通道。
- `skills/teamsmith/tests/{pulse-nudge-key.sh,smoke.sh}`，仅原 §59、§11b、§12b-h、§55 中已审的替换。确需共享的测试准备只在 tests 内，已有等待/选段清单若因真实改动需要同步，只更对应条目。不加测试组、产品测试开关、真实模型调用或直接写 PASS。使用真实 `team review` 的测试须像 §P440 那样从私有非作者目录发起、用本组自己的小检查和 `TEAM_SMOKE_LOCK`，不能等自己所在的外层锁。对照原生审核记录的实际字段、读/发两边的来源、现有入口及参数；到不了目标的准备失败不算行为对照。
- `skills/teamsmith/references/{workflows,protocol,config}.md`、`skills/teamsmith/templates/config.sh.tmpl` 只换原有说明；如实际旧配置说明在 `lib/cmd-config.sh` 中，限同一现有键的描述。保留原默认值、别名和功能，不改本项目配置。只在相关改动使旧文字失实时顺带理顺，不进行批量文档改写。
- `openspec/changes/pulse-actionable-notices/tasks.md` 仅实施项勾选；本人报告 `docs/team/reports/P519-dev.md`。不改已接受的规格、主检出、UI、发布包版本或其他项目。若真实入口和已审行为有实质冲突，写清具体记录、影响和最小修正交 PM；不默默取消行为、不用临时替身伪装实测。

**作者检查**：仅在本人工作树做下列静态核对，保留真实命令、输出和退出值；不提前运行选段、反例、完整测试或实际巡检。下列 Git 检查在本任务分步提交后、最后报告之前执行；若有未加入 Git 的产品文件，先按范围纳入该提交，避免漏检。

```bash
export PATH="$HOME/.bun/bin:$PATH" TMPDIR=/var/tmp CI=1 OPENSPEC_TELEMETRY=0
set -o pipefail
base=82372e77124201e05f415f8bedfa46f90dda502e
git diff --name-only --diff-filter=ACMR -z "$base" HEAD -- skills/teamsmith/scripts skills/teamsmith/tests | (
  set -e
  while IFS= read -r -d '' f; do
    case "$f" in *.sh|skills/teamsmith/scripts/team) bash -n "$f";; *.mjs|*.js) node --check "$f";; esac
  done
)
git diff --check "$base" HEAD
git diff --cached --check
openspec validate pulse-actionable-notices --type change --strict --no-interactive
```

报告先答：新代码从何处确定下一步，哪些只展示、哪些会发、哪些无法从现有记录自动判定。列明分步提交、实际写集和替换掉的旧判断/旧断言、私有实测的入口、未跑的项目。独立验证将按工件 3.1–3.2 在 PM 准备的独立检出运行原四个选段及一个定点旧规则对照，不重复正常全批；如需失败材料，务必能保留完整输出。仅本地提交，带 P519 及 `Agent: dev`。不推送、不合并，不更改本项目/其他项目的 Pulse、待命、消息、标签或全局安装。
