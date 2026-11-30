---
id: P517
title: 两项安装检查共用一次正常打包安装
agent: dev
deps: P516
category: code
phase: opsx-apply
change: -
specs: init-skill#The CLI ships as one npm bin entry and the package carries what it runs
deltas: -
branch: task/P517-install-check-share-clean-package
---

# P517 · 只消去同一正常源码的一次重复打包安装

先读 AGENTS、本席位线程、OWNERSHIP、`docs/team/reports/P516-dev3.md` 及 `docs/team/reviews/P516.md` 的取舍。单文件整理，只可改 `skills/teamsmith/tests/install-shape.sh` 与自己的报告 `docs/team/reports/P517-dev.md`。现有公开安装约定不变，不加门禁、配置、永久计数器、测试专用产品分支或新的子命令。

`flip` ⑤c、⑥ 当前各自对同一个正常源执行 `chk_prefix_install "$tree"`。两次具名正例都要真实检查版本、帮助及原有入口/命令行为，但可以对同一次本轮实际 npm pack、同一次本轮私有真实安装所得的产物分别执行。不要复用先前通过的状态或文字输出；准备失败不得用陈旧目录报绿。两个坏源分别从自己的改动树实际打包、安装并让原检查因预期的不同原因失败；坏包不能清掉或污染在两次正例间保留的正常安装。共用准备不等于合并断言、改变运行顺序或对所有测试加缓存。保留没有 npm 时原有跳过与其它组的行为，尤其是 `pack` 原来的调用参数、返回状态和安装产物继续供常用标签检查使用；不编辑 `starter_pack_checks`、标签场景或打包清单。保持原有真实 npm 入口及失败记录，不在实际账号、全局 prefix 或现行项目安装软件。

作者只做 `bash -n skills/teamsmith/tests/install-shape.sh`、`git diff --check`、暂存差异及账本隐私检查，按可检查步骤本地提交 P517 / `Agent: dev`。作者不跑行为测试。独立验收只在 PM 固定的单独检出、私有 TMPDIR 和 npm cache 下单跑一次现有 `bash skills/teamsmith/tests/install-shape.sh flip </dev/null`；外部记录真实 npm 及两次正常检查的执行，能区分正常树一次、两份坏源各一次与既有 `--dry-run`，且红点确为遮蔽普通命令／安装物缺少入口，而非准备出错。其余原 `flip` 检查保留。不重跑 `pack`、安装整段或全量；若实际改动牵涉其它行为，不扩大测试，说明差异交回 PM。不改规格、当前 Pulse 或标签，不推送、不合并、不发布。
