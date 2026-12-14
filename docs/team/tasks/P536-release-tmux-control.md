---
id: P536
title: 恢复 0.5.0 测试中同目录脚本误判的对照条件
agent: dev-bob
deps: -
category: code
phase: opsx-apply
change: -
specs: verification#A gate that cannot judge says so
deltas: -
branch: task/P536-release-tmux-control
---

D284 的 0.5.0 发布自检，现有 verification/spec.md:1422 场景。仅修现有测试的样本，替换失效前提，不加检查项，不修改产品或判定逻辑。V220 原始日志第 227–233 行：36⑧ 中五条跟 6d 缺路径有关（P535 已独立处理，不碰清单）；第六条是 ⑨ 原规则正确拦下未隔离的 tmux 调用，但故意退回“同目录互认”后仍判 RED，未证明这条保护确实有效。PM 比较 c34e1468 和 0ff89454：tests/lib/tmux-iso.sh 里的 tmux() 在子目录，旧 tests/pulse-nudge-key.sh:108 同目录定义已随 27f3e14b 消失。查 tests/tmux-lint.pl:253–286 和 tests/checkout-shape-probe.sh:649–730，核实因果再动；若不是这个问题，先报告 BLOCKED。

仅修改 skills/teamsmith/tests/checkout-shape-probe.sh，令该场景在其私有测试目录里自己提供规格描述的同目录定义，三份对照条件一致，不再依赖无关测试文件。用现有流程验证真正的隔离规则、退回后错误放行、既有豁免三者差异，保留原自检、原有隔离与故意改坏的检测能力。不得借调整预期、豁免或删断言求绿；不改 tmux-lint、运行时、产品、真实测试根、其他项目、任务标签或清单。未隔离的命令只作为静态文本，绝不执行；不要真操作 tmux，不读写正在运行的自检，不启动 smoke、其他门禁或任何共享检查。

作者只做 git diff --check、bash -n skills/teamsmith/tests/checkout-shape-probe.sh 和只读对照，确认目标与 0ff89454 的相应文件。修复和 docs/team/reports/P536-dev-bob.md 分两次本地提交，Agent: dev-bob。报告指出实际证据和未测范围。PM 将另派非作者在修订候选中核对原始失败及三侧静态结果，并以完整原生自检的第 36 段检验，避免重复运行整段。不推送、不发版。
