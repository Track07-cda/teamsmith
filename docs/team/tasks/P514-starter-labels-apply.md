---
id: P514
title: 为新项目提供常用任务标签并允许已有项目主动补齐
agent: dev-bob
deps: P513,V207
category: code
phase: opsx-apply
change: starter-task-labels
specs: board-and-status,panel,init-skill
deltas: -
branch: task/P514-starter-labels-apply
---

# P514 · 实施已接受的预置标签方案

使用变更 `starter-task-labels`（本分支无其它 change）。方案 `2f4a0fca93e9`、原非作者 V207 `67e194a162db` 及 PM 接受记录 `docs/team/reviews/starter-task-labels-proposal.md` 已合入 `ba66740ee00a`；不要照 P512 的初步建议另做 JS 初始化。先看本工作树 AGENTS、本人线程、OWNERSHIP、本任务。按 apply 流程取 `openspec status --change starter-task-labels --json` / `openspec instructions apply --change starter-task-labels --json` 列出的工件；以受审 design/specs/tasks 和 D272 为准。

**交付**：实施 1.1、2.1、3.1 的产品与原有测试改动，按实际完成勾选；其中实际安装、并发、设置操作等行为是否通过由非作者按 4.1 集中验收，留 4.1 未勾。不运行另一轮长测试以预演他人的验证，不把实现预期写成验收结果。尽早分开提交可检查的发行数据/初始化、标签命令、设置与构建、已有验收调整。请在编写各场景时静态对照现有命令的真实选项、读写路径、输出和工具的调用次数，防止准备失败或在错误项目上取证。

**仅授权下列写集**：

- `skills/teamsmith/scripts/starter-task-labels.tsv`（唯一发行清单）、`scripts/team`、`scripts/lib/{cmd-project,cmd-bootstrap,common,cmd-docs}.sh`、`scripts/task-labels.mjs`（这几项均在 `skills/teamsmith/` 下）：只改受审的首次建档、有效项目目录、主动补齐与明确的结果；可原样复用的调用不改。不要环绕整个 init 吞掉已有错误，不从正在工作的项目取清单，不复制八项到产品的第二处。
- `skills/teamsmith/scripts/{strings/help.en.tsv,strings/help.zh.tsv,panel/src/**,panel/panel.js}` 限新增这一个设置页操作、既有 CLI 及其刷新/反馈与中英文；用既有构建，保留手工增改删。安装与使用说明只在已有位置定点修改（`README.md`、`skills/teamsmith/scripts/panel/README.md` 或两份技能的既有安装指引），不写新的平行手册，不改包版本、依赖或安装器。
- 只扩展受审的四个现有测试入口：`skills/teamsmith/tests/{install-shape.sh,smoke.sh,panel-b3.sh,panel-p21.sh}` 对应 pack、6d、board、settings；局部测试所需可复用同目录已有工具，确需小段共享测试代码只放 tests 内。优先沿用现有有限等待与私有目录，避免另设循环；如已有清单要求登记本次新增等待，仅按实际调用补对应行。不增加测试组、产品侧测试开关、额外安装或独立守卫。不改已有信号对照、模型策略、排序、巡检、发布流程。验证所需的文件和记录须可保留，不对未确认身份的项目路径做删除。
- `openspec/changes/starter-task-labels/tasks.md` 仅勾实施项；本人报告 `docs/team/reports/P514-dev-bob.md`。不改其它方案、正式规格、主检出看板及标签、全局安装、用户项目或当前 Pulse。若实现必须改变受审行为，指出实际冲突及最小选择交 PM，不自改规格。

**作者验收命令（只做静态与构建，报告真实结果）：**

```sh
export PATH="$HOME/.bun/bin:$PATH" TMPDIR=/var/tmp CI=1 OPENSPEC_TELEMETRY=0
# 对实际修改的 shell 文件分别 bash -n（含无 .sh 后缀的 scripts/team）
node --check skills/teamsmith/scripts/task-labels.mjs
(cd skills/teamsmith/scripts/panel && tsc --noEmit)
node skills/teamsmith/tests/panel-strings.mjs
bash skills/teamsmith/scripts/panel/build.sh
git diff --check
git diff --cached --check
```

用本工作树的锁定依赖；长构建由本人后台发起。保留真实退出值、构建文件哈希、发行资源位置、关键代码/测试改动和 4.1 验证者可直接使用的入口。未执行的安装、界面、合并版和全量均不声称通过。首次 pack 的正常安装只做一次，链接/副本/旧项目复用它；本任务不执行 pack 或实际初始化。仅本人分支小步提交（P514，`Agent: dev-bob`），不推送、不合并，不发布。
