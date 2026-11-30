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

## `45ed5df89b3d` 交付核对：正式验收前只修两处测试准备

五笔提交、作者报告、类型/词条/构建实录已收到，原行为批次尚未运行；不是独立验收 FAIL。原任务、分支、会话及模型继续，产品代码及 bundle 保持不动。

1. `tests/install-shape.sh:1347–1353` 的私有 PATH 少了 `cat`；实际 `scripts/lib/common.sh:6198` 的 `team_render` 用它读取配置和看板模板，然后 `team_render_to` 写入文件。当前测的不是“普通系统工具齐、只有 JS 与 flock 不可用”。补全这个已确认的依赖，并按原两个初建入口静态追踪同一组系统工具，不引入第二份通用白名单、不把真实运行时或 flock 加回。没有工具就不能靠软链创建成功来证明该工具可执行。
2. `tests/smoke.sh:4083,4170` 两个 AWK 拼标签记录的程序，在 `label` 后是**两个**反斜杠再接 `t`，输出字面量反斜杠和 t，不是 TSV 的制表符。两处都修，沿用 `tests/install-shape.sh:1307` 的正确制表符/同一测试预期；保留两次原本逐字节的 `cmp`，不要改成模糊匹配、调整产品输出或跳过空/缺文件和写后读回。

只更改 `skills/teamsmith/tests/{install-shape.sh,smoke.sh}` 及本人报告。用原/修后的**测试输入本身**做秒级核对：受限 PATH 内 `cat` 能读模板、`node`/`bun`/`tsx`/`flock` 均不解析；从真实的八行测试预期拼记录，与发行 TSV 做逐字节比较，指出旧、新分隔字节及两处调用。可运行两文件 `bash -n` 和 Git 差异核对。不要执行任何 `init`、`bootstrap`、pack、6d、看板/设置行为、全量或重新构建。报告补充实际回执，保留原报告与实际产品的未验证状态；正式验收只对改好的固定候选做一次。

## V208 首轮后：只修原看板检查的两个前提

`34d657a996d7` 实装 57/0、看板 46/0、设置 67/0，原生整批 FAIL。见 `git show 015c3638e557:docs/team/reports/V208-verify.md`、私有保留件 `.pi/team/state/evidence/P514/round1`（从主检出只读）。`--select 6d` 连同前导段 260/2/3；两条失败的原断言及看板产品代码相对于 `cb7cec8b` 没变，未另跑基线。旧项目回放/覆盖反例的准备错误归原验证者，不在你的文件里修。

本轮写集仅 `skills/teamsmith/tests/smoke.sh` 及本人报告；不改标签、看板产品、目录、包、规格或其它检查。原任务、分支、会话、模型续作。

- §4 第 3188 行取倒数一格，得到 `2026-11-30T04:34:16Z` 而不是任务状态。现有 `board_status` 第 1138 行复制了同一假设：改这一个 helper 按实际表头取任务状态，让 §4 使用它，已有调用共享，不另一个硬编码位置。断言仍须真核新任务为 `todo`；不能只看该词存在于整行，或把日期当成功。在同一段把第 3186 行断言说明里的反引号改为普通文本，避免测试把 `branch:` 当作命令。
- §6d `before-task.md`、`after-task.md` 和 `after-set.md` 证明 `T1.1` 原已是 `wip`，再次设 `wip` 时间按设计不变。这里原意是验**真实变更**只改目标状态和更新时间。让原私有样本明确从不同状态开始，或对刚创建而确为 `todo` 的任务做一次真正转换，保持下游样本和恢复方式正确。保留对新增行、全部其它格/行、随后换负责人及原固定时刻的严格比较，不放宽原断言，不让产品给重复写入改时间。写清原、目标状态，不能靠前一段偶然留下的状态。

只跑修改文件 `bash -n`、`git diff --check`；可读取本轮真实表和日志，对状态读法或样本转换做短对照，不启动 6d、打包、看板、设置、旧版回放或全量。交付报告在原报告后补两个证据及改动范围，保留此前 FAIL。后续独立验收将复用同一实际安装，重跑一次受影响的原 6d 入口（含 §4），不重做其他三组。

第二轮交付已固定为 `c9c127c877eb5e0283f8548046f38c2828655514`：相对首轮仅 `tests/smoke.sh` 与本人报告变化，开发树干净。交原 V208 在独立检出做上述补验；作者不再修改候选。
