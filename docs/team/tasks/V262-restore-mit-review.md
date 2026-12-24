---
id: V262
title: 独立核对恢复 MIT 的提交和实际离线分发包
agent: dev2
deps: -
category: verify
phase: verify
change: -
anchor: none (infra) — 仅复核项目许可还原与 npm 包实际内容，无产品行为变化
deltas: -
branch: task/V262-restore-mit-review
---

12-24 10:08 UTC · 仅一次离线核包已准。PM 提供独立检出 /var/tmp/p588-check.M3n8KFno，目录号 469434869，产品提交 c4a50f4e933fd3893cbd188d531e550047d8d44a，树 50b2be6360c2b1e3b61e6fbc2aa4365d25c559b7，基线 69180bca103f182706c79446967ce087053647de。作者报告另交，不在此检出，后续仅用 git 对比另交记录，不换候选。

先读 AGENTS、本人线程、OWNERSHIP、D322 与 P588 任务。V260 暂停，原任务分支、证据和完整身份另存，不续做。只读 PM 指定的独立检出，不自建、不切换候选。核独立、干净、版本和实际差异。逐文件核验自基线仅逆转 0260364b2 的八处产品许可，完整 LICENSE 及版权与 f97ba04d0 及 v0.5.1 原件相同、README 链接、npm MIT 标识及五份 Skill 许可正确；检查所有有效声明，第三方声明、版本和 P581/P586 后续内容原样保留，非整文件回退。不以历史记录中的原决定为现行许可。

仅产品分发核包，非 Agent 行为测试。获指定版本后，在独立检出用本人新建唯一 /var/tmp 私有目录、临时 HOME、清空环境、空白 npm 配置、本地临时缓存、禁联网和生命周期脚本，一次 npm pack --offline --ignore-scripts --json --pack-destination <私有临时目录>。不使用用户凭据，不安装、不运行产品或套件、模型。核实际压缩包路径、根 LICENSE、README、package.json 及五份 Skill 逐字节一致，保留打包原件、摘要、逐文件对照、第三方声明证据及检查前后版本。首错保留即停，不重试。本人仅写 docs/team/reports/V262-dev2.md，先报结论、范围和证据，脱敏。只做上述独立检查、差异及固定账本隐私检查；报告提交前后各核 bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"。私交原件位置，PM 核存后本人核无占用及时清理临时包目录，独立检出留 PM 释放。合并后由本人另核实际提交，不再次打包。仅本地提交含 V262 和 Agent: dev2；禁止推送、合并、发布或改其他文件。
