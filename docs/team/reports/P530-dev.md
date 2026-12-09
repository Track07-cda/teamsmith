# P530 · Teamsmith 0.5.0 发布候选

agent: dev · status: DELIVERED（作者限定检查通过，未完成独立发布验收） · time: 2026-12-09
branch: `task/P530-prepare-050-candidate` · PR/MR: —

0.5.0 候选已提交到本地分支，六处版本一致，CLI 实际输出 `teamsmith 0.5.0`。未对外发布，也未改动运行中的项目。

- 冻结产品基线：`e8518efa0ce7c3a56a7f8451292f4e48006668fe`。
- 六文件准备提交：`a3490000b11601f6ea35753e6d7baffb72d3955b`，不带 `[skip ci]`。
- 本报告单独提交，完整 SHA 可用 `git log -1 --format=%H task/P530-prepare-050-candidate -- docs/team/reports/P530-dev.md` 读取。

## 交付范围

| 路径 | 结果 |
|---|---|
| `package.json` | 包版本 `0.5.0` |
| `README.md` | 两条 Pi 安装命令及 SSH、HTTPS 说明中的四处固定版本均为 `v0.5.0`；提示标签发布前用已发布版本 |
| `skills/teamsmith/SKILL.md` | `metadata.version` 为带引号的 `"0.5.0"` |
| `skills/teamsmith-init/SKILL.md` | `metadata.version` 为带引号的 `"0.5.0"` |
| `skills/teamsmith/scripts/lib/common.sh` | `TEAM_VERSION="0.5.0"`；其余字节与冻结基线一致 |
| `skills/teamsmith/CHANGELOG.md` | 新增候选首节：新项目模型、任务标签和已有项目的添加方式、Pulse 提醒、代理与后台作业的状态、待办计数；旧版历史未动 |

## 作者检查与结果

```text
$ git diff --check
rc=0，无输出
$ bash -n skills/teamsmith/scripts/lib/common.sh
rc=0，无输出
$ python3 - <<'PY'  # 一次性只读：读取六个版本文件，并用 git show / git diff 对照冻结提交
package.json: 0.5.0
README.md: 4 @v0.5.0 pins
skills/teamsmith/SKILL.md: metadata.version "0.5.0"
skills/teamsmith-init/SKILL.md: metadata.version "0.5.0"
skills/teamsmith/scripts/lib/common.sh: TEAM_VERSION="0.5.0"; all other bytes match frozen base
skills/teamsmith/CHANGELOG.md: first section v0.5.0; history unchanged; no init changelog
Scope: exactly six release files; only pre-existing PM ledger changes beyond the frozen base
Read-only six-version and frozen-base comparison: rc=0
$ bash skills/teamsmith/scripts/team version
teamsmith 0.5.0
rc=0
$ git diff --cached --check
rc=0，无输出
```

只读比对以 `git show <冻结基线>:<路径>` 取原字节：`common.sh` 的原版本行替换一次后与候选全文精确相等；从候选 CHANGELOG 去掉新首节后，与冻结历史精确相等。差异清单确认仅六个产品文件；分支起点已有四个 PM 派工文件差异。其他源码、测试、工作流和规格不变。

OpenSpec：本单不改规格或行为，锚定 `init-skill#One version source, unchanged fingerprint scope`。静态核对覆盖版本一致性与唯一 CHANGELOG；未运行指纹行为检查。无缺陷修复，不适用红绿翻转。

Ledger ban：未执行；本任务明确只准运行列出的作者检查，留给独立发布验收，不报 `hits` 或退出码。

## 下一步

由独立验证者按 D280 在固定候选上完成发布验收。作者未运行整套检查、发布自检、真实 Pi、构建或 npm 打包安装。未打标签、未推送、未暂存 npm；对外发布不在本次授权内。
