# P566 · Teamsmith 0.5.1 候选版本准备

agent: dev   status: DELIVERED（作者限定检查通过，未完成独立发布验收）   time: 2026-12-18
branch: `task/P566-prepare-051-candidate`   PR/MR: —

0.5.1 的八份版本文件已统一为 `0.5.1` 并提交到本地任务分支：准备提交 `79abc3fb4f8bbf9990a86d9e86cd379be37a6cc2`（不带 `[skip ci]`，消息含 P566 与 `Agent: dev`），本报告另行单独提交。未运行测试套件、真实模型验证、构建、安装、打包，未合并、打标签、推送或发布，也未改动配置、其它源码、测试、工作流或规格。

仓库最新标签仍是 `v0.5.0`，本地未打新标签（任务书禁止）。README 四处 `@v0.5.1` 是候选安装链接，尚未对应已发布标签；`team version --check` 只核对磁盘/SKILL/CHANGELOG 与运行中的 PM，不核对标签。

## 交付范围

| 路径 | 结果 |
|---|---|
| `package.json` | `version` 为 `0.5.1` |
| `README.md` | 两条 Pi 安装命令及 SSH、HTTPS 说明中的四处固定版本均为 `@v0.5.1`；其余字节与冻结基线一致 |
| `skills/teamsmith/SKILL.md` | `metadata.version` 为带引号的 `"0.5.1"` |
| `skills/teamsmith-init/SKILL.md` | `metadata.version` 为带引号的 `"0.5.1"` |
| `skills/teamsmith-worker/SKILL.md` | `metadata.version` 为带引号的 `"0.5.1"` |
| `skills/teamsmith-config/SKILL.md` | `metadata.version` 为带引号的 `"0.5.1"` |
| `skills/teamsmith/scripts/lib/common.sh` | `TEAM_VERSION="0.5.1"`；除该行外与冻结基线逐字节相同 |
| `skills/teamsmith/CHANGELOG.md` | 新增 `## v0.5.1 · 发布候选` 首节；头部与历史版本内容逐字节未动 |

`CHANGELOG.md` 新首节按任务书列出的七组变化简述面向使用者的结果：同仓验收排队、跨项目互不等待且大型测试仍互斥；四份职责入口与 PM 不制作产品改动；开发分支默认合并授权的适用边界；普通安装包不带维护测试、性能套件及旧项目迁移路径；临时目录清理与整机 tmux 清理边界；合并后补交记录只列清单、不再给覆盖命令；整轮正常结束后关键回复按条最多尝试保存一次。并写明此版本尚未对外发布、现有项目不会由 Teamsmith 主动升级。措辞对照实际合入变更与 `references/migration.md` 现有迁移指引，未引入其他功能，未承诺一定写入或自动升级。

按本版四份 Skill（而非旧清单的两份）核对 metadata 版本。冻结产品基线为 `efeb122fcb6e08ecd671f333851b5b8f832242a3`；分支起点 `2f6b5f1c` 另含 PM 账本改动。准备提交只改上述八个文件。

## OpenSpec assessment

N/A — `change: -`；锚定 `init-skill#One version source, unchanged fingerprint scope`。本单不改规格或行为：`TEAM_VERSION`、四份 `SKILL.md` 的 `metadata.version` 与唯一 CHANGELOG 顶部版本均为 `0.5.1`。按任务书只运行列出的作者检查，未运行指纹行为检查，留待独立验收。

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | N/A | 八份版本文件全部按任务书准备；四份 Skill 均更新 |
| Correctness | N/A | 六处版本字符串一致、四处 README 链接一致、基线范围与逐字节约束核对通过 |
| Coherence | N/A | 无规格或行为变更；历史说明与 0.5.0 引用未动 |

## CRITICAL

None

## WARNING

None

## SUGGESTION

None

## Final assessment

- Counts: CRITICAL 0 · WARNING 0 · SUGGESTION 0.
- Readiness: 作者限定范围内完成；独立发布验收（V244 及后续发布检查）未做。
- Unverified applicable checks and reasons: 测试套件、真实模型验证、构建、安装、打包、合并、打标签、推送和发布均未运行（任务书明确禁止）；`ledger-ban` 未运行（任务书只准列出的作者检查，留给独立验证）；新标签 `v0.5.1` 未创建（任务书禁止）。

## Verification evidence (must have actually been run)

```text
$ git diff --check
rc=0，无输出
$ git diff --check HEAD~1 HEAD
rc=0，无输出
$ bash -n skills/teamsmith/scripts/lib/common.sh
rc=0，无输出

$ python3 - <<'PY'  # 只读：读取六处版本，并与冻结基线 efeb122f 对照
package.json: 0.5.1
README pins @v0.5.1: 4 | @v0.5.0: 0
SKILL metadata: {'teamsmith': '0.5.1', 'teamsmith-init': '0.5.1', 'teamsmith-worker': '0.5.1', 'teamsmith-config': '0.5.1'}
common.sh TEAM_VERSION: 0.5.1
CHANGELOG top: 0.5.1
all six version strings equal: True 0.5.1
prepare commit files == 8 expected: True 8
common.sh beyond version line: byte-identical to frozen base
CHANGELOG history and header unchanged; added section only
README beyond four @v pins: byte-identical to frozen base
rc=0

$ bash skills/teamsmith/scripts/team version --check
teamsmith 版本自检 · pm-skills
  磁盘代码   0.5.1
  SKILL.md       0.5.1
  CHANGELOG      0.5.1
  指纹         244f4b3191cd
  最近改动   2026-12-18T03:03:29Z（SKILL.md）
  安装方式   git checkout（同步/拉取即更新）
  skill 目录   <worktree>/skills/teamsmith
  skill 仓库   79abc3fb chore(P566): prepare Teamsmith 0.5.1

! 磁盘上的 skill 在这台 PM 启动之后有改动（2026-12-18T03:03:29Z 起）：/reload 或重启 PM 生效
  …（最新变更列出 v0.5.1 首节与 v0.5.0 开头）
rc=0

$ git describe --tags --abbrev=0
v0.5.0
```

- 支持参数核对：先读 `scripts/team` 分发器与帮助字符串，确认 `version` 支持 `--check`（及 `check`，需要项目上下文）与无参快路径，帮助声明该命令不写任何东西；另执行无参 `team version` 输出 `teamsmith 0.5.1`（rc=0）。
- `team version --check` 的“磁盘上的 skill 在这台 PM 启动之后有改动”是运行中 PM 早于本次编辑启动的会话新旧提示，不是版本不一致；磁盘、SKILL.md、CHANGELOG 三处读数一致为 `0.5.1`。任务书禁止重启 PM，未重启。
- 旧标签区分：仓库最新标签仍为 `v0.5.0`，未创建 `v0.5.1` 标签（任务书禁止打标签）；`team version --check` 不比较标签。
- 基线范围：相对分支起点 `HEAD~1` 的准备提交只包含表内八个文件；相对冻结基线 `efeb122f`，`common.sh` 除版本行外逐字节一致，README 除四处 pin 外逐字节一致，CHANGELOG 头部与 `## v0.5.0` 及之后历史逐字节一致。
- Ledger ban：未执行；任务书只准列出的作者检查，留给独立验证（同 P530 先例）。

## Flip evidence (required for defect-fix tasks)

不适用：本单为版本与变更说明准备，无缺陷修复。

## Decisions and deviations

- 无偏离任务书范围的决定。

## Suggested next steps

- PM 复核准备提交 `79abc3fb` 与本报告，按 D308 继续 V244 隔离实测及后续独立发布检查。
- 本分支为 local 模式，提交留在 `task/P566-prepare-051-candidate`，未推送、未合并。

## 03:05 UTC 文案修订（追加，保留以上原记录）

- 原报告提交：`64565366`（以上原记录保留不变）。
- 最新文案提交：`974a415552533250ea1fbc02c448c39942c67d71`，只改 `skills/teamsmith/CHANGELOG.md` 新首节三处：标题改为 `## v0.5.1`；去掉“此版本尚未对外发布”，保留“现有项目不会由 Teamsmith 主动升级。”；“开合 PR/MR”改为“创建或合并 PR/MR”。未提前写已发布，新首节不再出现“发布候选”。
- 候选范围：版本仍统一 `0.5.1`；除本次 `CHANGELOG.md` 文案外，其余七份版本文件及 `## v0.5.0` 与更早历史均未改动。分支 `task/P566-prepare-051-candidate` 现含准备提交 `79abc3fb`、文案提交 `974a4155` 与本报告提交；未推送、未打标签、未发布。
- 本次核对：`git diff --check` rc=0；相对 `HEAD~1` 文案提交仅含 `skills/teamsmith/CHANGELOG.md`（3 行替换）；版本首节无“发布候选”“尚未对外发布”，旧历史逐字节未动。按 03:05 UTC 任务书只核本次差异、版本首节与 `git diff --check`，未重跑之前命令。
