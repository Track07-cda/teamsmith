---
id: V261
title: 独立核对 MITNC-1.0 项目声明和实际分发包
agent: dev2
deps: -
category: verify
phase: verify
change: -
anchor: none (infra) — 用户指定许可及 npm 包内容核验，无产品行为改动
deltas: -
branch: task/V261-mitnc-license-review
---

先读 AGENTS、本人线程、OWNERSHIP、D319 与 P587 任务。08:11 UTC · PM 指定独立只读检出 p587-check.pTP9p80Z，固定 37eaeb5eec3b2c0acda457654c6bc97520a9db3c，树 53b3e6bac24f6195516afbcc9fbe9dcbbccfb369，基线 76c9b3fd5971d4983d88b892a56e068ecd1edc19。已准本轮一次离线核包。上游原件仅可读 git 公共目录的父目录下 .pi/team/state/evidence/P587/upstream-LICENSE，核 D319 摘要。本人不得自建或切换待验版本。核其独立、干净、版本及实际差异。按 D319 对上游固定原件核 SHA、仅署名一行不同、完整原条款、原项目版权、README 链接和准确含义、npm 非标准许可写法、五份 Skill、第三方原声明和版本不变；查实际项目声明遗漏或冲突。核仅八处许可声明及作者报告，无其他改动。不改候选，不作追溯授权结论。

仅对产品分发核包，不是 Agent 行为验收。可从指定独立检出用本人唯一 /var/tmp 目录、临时 HOME、空白 npm 配置、本地临时缓存、禁联网、禁生命周期脚本，执行一次 npm pack --offline --ignore-scripts --json --pack-destination <私有临时目录>；不得用用户凭据或网络，不安装，不运行项目、模型或套件。直接检查实际压缩包根 LICENSE、README、package.json 及五份 Skill 与版本库字节一致，记录包摘要与按路径的原始证据，不在本机项目生成产物。失败保留首错即停，不重试。本人仅写 docs/team/reports/V261-dev2.md，证据摘要、局限、建议在前；只做上述独立检查、差异及固定账本隐私检查，报告前后各跑 ledger-ban。原件路径私交 PM，收到核存后及时清理临时产物，独立检出留 PM 释放。合并后由本人另核实际 SHA。禁止推送、发布、改其他文件。
