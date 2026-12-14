---
id: P535
title: 补齐 0.5.0 测试清单遗漏的默认标签脚本
agent: dev3
deps: -
category: code
phase: opsx-apply
change: -
specs: verification#A changed-path list selects the sections to run, or the full suite
deltas: -
branch: task/P535-release-label-test-path
---

## 返修（D286，优先于下方首轮）

首轮补了 starter-labels.sh 但独立核对 4b1837c5 时 --check 仍退出 1：smoke.sh:4017 的 git archive 还点名 skills/teamsmith/scripts。保留第一次补的路径，继续在同一行 6d 的 patterns 补确切目录 skills/teamsmith/scripts，不加通配，不扩大其他行。按该段首尾逐个核清全部现存字面路径，查清为何此前输出只列第一条（原始自检是摘要，勿将摘要当全量）；仅以证据作答。其他真实遗漏报告，不改扫描器或测试执行。原分支 066e77e2 基础上增量提交，不改原提交。只做静态核对、git diff --check，提交修订和补充报告各一次，严禁执行门禁、使用共享锁或操作原验证者的目录。独立验证改为对照两次遗漏和新清单，检查两处路径归属。

## 首轮

仅修现有 verification 约定下的测试清单，不新增规则。V220 的原生自检正在独立运行，首个失败在第 36 段：6d 从 smoke.sh 读取 tests/lib/starter-labels.sh，section-paths.tsv 未声明。PM 已核 0ff89454 第 4007 行与表中 6d，日志第 89、91、102 行。你的分支从任务书提交开始，非候选；与 0ff89454 对照确认遗漏相同。不要动运行中的检出或日志。

仅改 skills/teamsmith/tests/section-paths.tsv 第 6d 行：原模式保留，按表惯例补这一个确切路径。提交前核对本项目分支，git diff --check、只读检查改动确实仅此一行且两版都引用该脚本；发现其他遗漏仅报告，不顺手改。不改产品、测试执行方式、跳过规则或 0.5.1，不跑 smoke/测试自检，不占共享锁。修复提交与 docs/team/reports/P535-dev3.md 分开，注明原证据、静态结果及未跑项，本地提交带 P535 和 Agent: dev3，不推送。

独立验证由 PM 另交非作者：在隔离的修订候选用 bash skills/teamsmith/tests/section-select.sh --check 与 bash skills/teamsmith/tests/section-select.sh --paths skills/teamsmith/tests/lib/starter-labels.sh 核实原错误消失且能选到 6d；只用私有副本撤回一行应再次报错。原自检结束并核实所有失败前不再启动任何长检查。
