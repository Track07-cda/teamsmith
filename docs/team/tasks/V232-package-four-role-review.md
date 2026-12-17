---
id: V232
title: 独立核对精简安装包的四类指引要求及标题勘误
agent: verify
deps: V226,A28
category: verify
phase: verify
change: separate-maintenance-tests
specs: init-skill
deltas: -
branch: task/V232-package-four-role-review
---

你是原 V226 审阅人。只做方案勘误的独立审阅，不是产品验收。先读 AGENTS、本人线程、OWNERSHIP、D300/D301、P552 含 06:10 修订、A28、V226、已审变更设计第 4 节与相关规格。PM 准备的只读检出 /var/tmp/p552-review.qO8XLn，HEAD 672d998f0cdb25776906bd5a0b24124795c28878，相对 8028a3f0；任务书与补充见本人工作树。仅在该检出静态审查原件和 Git 差异，确认正式规格除标题一行以外未变、两边标题同一、场景未丢未重复、四份指引和缺页反例未被精简覆盖、实包单次安装及原登记/实际缺文件分辨未退回。核对原报错和新组合两份结果证据，不以作者结论代替独立判断。不重做 V226，也不重跑已有结果相同的命令。

只可静态阅读，git --no-optional-locks status --porcelain 前后核对、git diff --check 8028a3f0 HEAD、Git 内容及范围比对。不运行产品或测试、校验程序、安装打包、清理、容器、模型、team review 或共享锁。只在本人工作树写 docs/team/reports/V232-verify.md，给 PASS/FAIL、具体依据、首错及未验证范围。只做带 V232 和 Agent: verify 的本地提交，不改候选或中央记录，不推送合并，不含私人路径。
