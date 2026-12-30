---
id: P604
title: 准备 0.5.2 本地发布候选版本
agent: dev
category: code
phase: opsx-apply
change: -
specs: init-skill#One version source, unchanged fingerprint scope
branch: task/P604-prepare-052-candidate
---

D330、D335、D337 的版本准备，不是正式发布授权。只在本人工作树 PM 已从本地 release/0.5.2 建好的分支操作，禁止从 dev 取文件或合入后续功能。本人线程、AGENTS、[目录归属](../OWNERSHIP.md)和本任务书以主检出的最新记录为准，仅读这些管理文件与 0.5.2 里程碑、发布记录。核对本版正式规格、D311、D323、D335、已交版本实际差异与上一版 P566。范围不对或工作树不干净即停报，勿自行修其他问题。
```bash
export TMPDIR=/var/tmp GIT_OPTIONAL_LOCKS=0
base=c7caef7a9e1fe8c6cfde8c1d28ddbb000762231d
pwd && git branch --show-current && git status --short
git rev-parse HEAD release/0.5.2 'HEAD^{tree}'  # 前两项同 base，树 7674f37e0ef546093933573b59c3513a613c28e5
git diff --stat v0.5.1 "$base" -- README.md package.json skills
```
只改八个文件：package.json 的 version，README.md:101–108 四处 @v0.5.1 安装引用，skills/{teamsmith,teamsmith-init,teamsmith-worker,teamsmith-config}/SKILL.md 的带引号 metadata.version，skills/teamsmith/scripts/lib/common.sh:6 的 TEAM_VERSION，及 skills/teamsmith/CHANGELOG.md 的新首节。统一 0.5.2；除指定处外字节不变。首节标题只写 `## v0.5.2`，简述全局技能安装与同路径升级、新项目可选普通任务模式、Magic Context 新项目推荐与旧设置保留、使用者实际受影响事项。按真实交付写，不宣称已发布、不留“候选”措辞，不承诺旧项目自动改变、检索可用或自动核实决定；不带下一版规划保存或交互 Agent。保留旧节和历史兼容说明，不改 handover 版本、脚本行为、测试或配置。
```bash
bash -n skills/teamsmith/scripts/lib/common.sh
rg -n '0\.5\.2' package.json README.md skills/{teamsmith,teamsmith-init,teamsmith-worker,teamsmith-config}/SKILL.md skills/teamsmith/scripts/lib/common.sh skills/teamsmith/CHANGELOG.md
git diff --cached --check
git diff --cached --name-only
git diff --check "$base" HEAD
git diff --stat "$base" HEAD
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
逐项核对暂存差异，八文件单独提交，消息不含跳过 CI 指令；版本与范围检查以版本提交相对 base 为准。另交 docs/team/reports/P604-dev.md，含实际命令、输出、退出码、准备提交和树、未验边界。两笔均含 P604 与 Agent: dev；报告提交前后各核一次名单，后一次结果随通知。仅上述本地准备，禁止运行产品、套件、模型、容器、构建打包、安装、联网、改版本分支、合并、打标签、推送或发布。由 PM 另派非作者独立验收。
