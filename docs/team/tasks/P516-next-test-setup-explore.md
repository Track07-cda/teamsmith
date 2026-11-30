---
id: P516
title: 用已有计时找下一处可省的测试准备
agent: dev3
deps: P483
category: analysis
phase: opsx-explore
change: -
specs: verification#A gate that cannot judge says so
deltas: -
branch: task/P516-next-test-setup-explore
---

# P516 · 只读旧日志，不用整套测试找慢项

最近一次完整产品计时是 V174，6704 秒，5139 通过、2 失败、19 跳过，不改其结论。先读 `docs/team/reports/V174-verify.md` 的最慢十段、`docs/team/reports/P477-dev3.md` 与 `docs/team/reviews/P{479,480,481,483}.md` 各自的取舍。本单寻找此前没有处理、今天的代码里仍在重复的一项准备/启动/无效等待；找不到也是有效结论。优先对照之前未深查的 §34d（206 秒，文件锁/等待者）和 §39（127 秒，安装；P514 后已变）。两段若都没有明确且可保留覆盖的候选就报告证据和缺口，不扩大成全仓排查。不要把故意观察不同启动条件、并发/独立进程或坏源再恢复的必要操作当重复。

从 `$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/state/evidence/V174/raw/{V174-verify.log,summary.json}` 只读取原件；§39 可对照较新的 P514 / V208 原日志和现行 `skills/teamsmith/tests/install-shape.sh`，不要将标签新增检查算成重复。不重开 P479 的 FIFO 等待、P480 的已删除终端、P483 的帮助性能调用或其他已交批次。用当前源码点名具体脚本/调用、现在为何多做、若去掉还能观察哪些真实结果、什么证据能证伪建议。没有单项用时就写未知，不能用整段时间代替预计节省，也不设秒数通过线。

唯一交付 `docs/team/reports/P516-dev3.md`：给一个最小可动项及建议的定点验证；或说明两处为什么不能可靠删除。列出可重放的只读命令、日志行号、计时对应版本与当前版本的差异。不运行产品、安装、性能、选段或整套测试，不起终端或模型来做实验，不动真实项目/临时根/代码/规格/原证据，不复做计时。只在本人工作树提交报告，先 `git diff --cached --check` 与 `TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"`，提交带 P516 / `Agent: dev3`，不推送不合并。
