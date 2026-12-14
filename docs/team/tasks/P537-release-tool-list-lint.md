---
id: P537
title: 修复安装测试的命令清单被当成临时文件操作
agent: dev2
deps: -
category: code
phase: opsx-apply
change: -
specs: verification#The fixtures' temp-root ownership rule is enforced by a static check
deltas: -
branch: task/P537-release-tool-list-lint
---

0.5.0 V220 第 40 段原始错误为 install-shape.sh:1364 相对/非临时根的模板（mv）。该处是 for tool in ... mkdir mktemp mv ...; do 的工具名列表，不执行 mktemp。对照 0ff89454 和任务基线在 tests/tmp-hygiene.sh 的 cmd_lint、_lint_first_arg 及 install-shape.sh 原行，确认后仅修误判。不调整安装脚本来躲检查，不改其他产品或规则，不扩成通用 shell 解析器。

只改 skills/teamsmith/tests/tmp-hygiene.sh：仅排除能确定是 for 纯字面量列表里的工具名，不按文件名、工具名组合或行号放行。不能跳过整行：分号后真实调用、列表中的命令替换、普通模板及其他两条检查须照常检测。复用现有合规/不合规样本，以替换已有例子或补入原样本的方式覆盖这个边界，不增加检查项，不损失原验证，不新增豁免。若影响超出以上范围先报 BLOCKED。

作者只做 bash -n skills/teamsmith/tests/tmp-hygiene.sh、git diff --check 和静态对照；不运行任何套件、自检、清扫、共享检查，不接触 V220 现场，不改环境、锁或其他项目。修复和 docs/team/reports/P537-dev2.md 分两次本地提交，Agent: dev2；说明原因、证据及未测部分，不推送。

独立验证由 PM 另派：使用同一份只读样本对比新旧 --lint --dir，原安装列表不再误报、同一行后面的真实违规和命令替换仍报文件行；测试脚本内容只用于静态扫描不执行。修订候选另须通过完整自检。
