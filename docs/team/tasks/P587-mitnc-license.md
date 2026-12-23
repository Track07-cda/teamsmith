---
id: P587
title: 将项目许可改为 MITNC-1.0
agent: dev
deps: -
category: docs
phase: apply
change: -
anchor: none (infra) — 仅修改项目法律文本及分发元数据，无功能或规格变更
deltas: -
branch: task/P587-mitnc-license
---

按 D319 用户决定执行。先读 AGENTS、本人线程、OWNERSHIP。本任务优先，原 V258 不重跑。仅本人本地分支，自派发的 dev 基线开始。PM 已只读核对上游固定提交与当前 LICENSE 一致，原件为主检出私有的 .pi/team/state/evidence/P587/upstream-LICENSE（从 git rev-parse --path-format=absolute --git-common-dir 的父目录定位，仅读此单文件），用 sha256sum 核 2090f6c6012b88de074e5c60de0a0fcd54bccae4b6250be747ebe0e90c9dfb71。不联网、不下载、不读取其他私有记录。

仅八处：LICENSE 用上述 MIT + NO CLAUDE License 原文，只把第 4 行 The Shop 换成原项目署名，保留 Copyright (c) 2026 teamsmith contributors；README.md 仅 License 段准确写全名 MITNC-1.0、相对链接及排除范围，不泛化为非商用、禁止独立用户选用工具或称 OSI 认证；根 package.json 仅 license 写 SEE LICENSE IN LICENSE；skills/{handover,teamsmith,teamsmith-init,teamsmith-config,teamsmith-worker}/SKILL.md 仅 license 字段写 MITNC-1.0。第三方声明、历史账本、发布版本、运行逻辑不动。无新检查器、依赖或测试。遇其他有效项目声明或权属冲突先报。

只执行静态核对：原文仅一处署名差异、JSON 解析及其他键不变、五份声明、README 链接、git diff --check 和 --cached --check；报告前后按项目固定 ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"。一笔八文件原子提交，单独提交 docs/team/reports/P587-dev.md，带 P587 和 Agent: dev，说明证据、范围、未执行项、无私有路径。禁止实测、安装、打包、模型、发布、推送、合并；交非作者独立核包。
