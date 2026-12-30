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

12-30 09:59 UTC · **原人原分支修第 101 组查看单条任务重复调用 Git 的产品问题。** 依据 D289、D330、D332，限满足已有 [board-and-status:284–305](../../../openspec/specs/board-and-status/spec.md#L284) 与 [init-skill:1064–1069](../../../openspec/specs/init-skill/spec.md#L1064)，不改需求、预算或测试。以主检出本段、OWNERSHIP 与 [发布记录末段](../reviews/release-0.5.2.md) 为准，先核本人树干净、分支 task/P604-prepare-052-candidate、HEAD 5e6a19753611c253b55a1deef4320ff3dde406c6。只在此基础上修 `skills/teamsmith/scripts/lib/common.sh` 读配置时识别 Git 归属的共用逻辑，另在本人报告末尾追加。此前版本文件和 6e 测试修订不动；这次不动 TEAM_VERSION。

579ade5f5 完整运行的 container.log:6146–6186，根及 docs/team 各调用 16 次，规定各不超过 1；查到正确行，digest 对照 37 / 277。根记录首行一次取两项，随后同一目录三组，每组先问 common dir，再两次各问 common dir 及 top。独立核 5e6a19753 的 common.sh:480–551、1397–1446、1542–1606、测试 37 和实际差异，查清三组的来源。恢复普通目录同一调用内对已核实身份的复用，不为 board、特定路径或计数程序开例外。不以字符串前缀、继承来的环境、自报目录或 main 的父路径替代 Git 证明。保留原始路径和实际落点各找最近 Git 仓库、嵌套仓库和异项目拒绝、同项目外置工作树与合法链接、非 Git 备选、Git 查失败与未发现的区别。切换位置、重新加载或写入时不错误沿用旧信息。不改启动、配置格式、CLI 或其他行为，不增加长期缓存和额外限制；不能在此范围满足两项旧要求时停报。

仅静态读本人树源码与 Git，`bash -n skills/teamsmith/scripts/lib/common.sh`、`git diff --check 5e6a19753`、`git diff --cached --check`、`git diff --cached --name-only` 和下方名单检查。产品和追加报告分笔本地提交（P604、Agent: dev），交付报告含原因、影响、实际命令和退出码、未验项、复核建议。不得运行产品、脚本试验、模型或容器，不访问 V274 现场、在用配置或其它工作树，不改测试、规格、版本分支，不合并、推送或发布。非作者另核实际调用次数及跨项目来源对照。以下保留历史，不叠加写权。

12-30 09:13 UTC · **原人原分支退修本版第 6e 组测试的工作目录错误。** 首版 579ade5f5c36f0bac6415089fd746efa852a305d 已独立固定，V274 在隔离副本做的完整检查不读取本分支新提交。D289、D330、D332：本轮只改 `skills/teamsmith/tests/smoke.sh` 第 6e 组里 BRENDER 对应的两次读回及其紧邻的准备调用，另在本人 `docs/team/reports/P604-dev.md` 后追加，原文保留。前一轮八份版本文件一律不再改动。先读主检出本段、OWNERSHIP、[发布记录](../reviews/release-0.5.2.md)及 579ade5f5 的 tests/smoke.sh:5873–5883、scripts/lib/common.sh:963–988,1416–1446,1481,1544–1562,1595–1606。

V274 的 container.log:1536–1552 中，先确认配置已写入原文、占位符消失；读回却判 renderer-repo 不属于 repo，实际值为空，预期为 `pnpm test && pnpm lint`；后一条特殊字符检查通过。先独立核实原因，再让两次检查都在它们实际创建配置的仓库里加载，工作目录和配置来源一致，不污染外层目录。防止准备或加载失败后继续取空值、旧值或输出成功；核现有断言是否检查命令返回值。保留输入、原期望、真实加载、现有失败判定和检查数，不用直接读文件代替加载，不改产品的跨项目拒绝，不以屏蔽输出、放行失败、删除或跳过用例解决。不新加检查组或样本。静态搜索同一脚本其它直接指定 TEAM_ROOT 并调用 team_load_config 的类似用法；如有其它疑点仅报具体位置与影响。若确需产品改动或超出本段，停报，不自行扩大。

本人工作树先核 `git branch --show-current`、`git status --short`、`git rev-parse HEAD`，必须为原分支、干净、579ade5f5。仅只读源码、Git、`bash -n skills/teamsmith/tests/smoke.sh`、`git diff --check 579ade5f5`、`git diff --cached --check`、`git diff --cached --name-only` 及下方名单检查。测试修正与报告分开两笔本地提交，均含 P604 和 Agent: dev，逐笔核目录、分支、暂存清单及名单检查，报告提交后再查。报告含差异、静态依据与待独立验证的原失败、另一条特殊字符检查。禁止执行产品、测试或构建；不操作 tmux、容器、模型、真实环境、V274 现场或私有证据，不动其他分支，不合入、不推送、不发布。后续由原验证人独立补验。

以下为首版范围，仅作历史对照。D330、D335、D337 的版本准备，不是正式发布授权。只在本人工作树 PM 已从本地 release/0.5.2 建好的分支操作，禁止从 dev 取文件或合入后续功能。本人线程、AGENTS、[目录归属](../OWNERSHIP.md)和本任务书以主检出的最新记录为准，仅读这些管理文件与 0.5.2 里程碑、发布记录。核对本版正式规格、D311、D323、D335、已交版本实际差异与上一版 P566。范围不对或工作树不干净即停报，勿自行修其他问题。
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
