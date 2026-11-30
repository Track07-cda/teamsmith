---
id: V208
title: 独立实测常用标签的新装初始化和旧项目升级
agent: verify
deps: P513,V207
category: verify
phase: opsx-verify
change: starter-task-labels
specs: board-and-status,panel,init-skill
deltas: -
branch: task/V208-starter-labels-behaviour-verify
---

# V208 · 一次安装，验证新项目和已有项目

实现者 dev-bob；本席未实施本变更。PM 固定干净源 `/var/tmp/p514-review-34d657a9.viDdEk`，完整提交 `34d657a996d7facb6537a88131a799ab6014ffe7`，实施基线 `cb7cec8b`。读 AGENTS、本人线程、归属、P514 作者报告、verify skill 与本变更原生 status/apply instructions 所列工件。已接受方案 `2f4a0fca93e9`、V207 `67e194a162db`；4.1 未勾正是本次任务。前一交付 `45ed5df89b3d` 未运行行为验收，修正只动两份测试与作者报告。发行清单与面板哈希分别 `d8955bb1b87f1362cca3703c7ffc20b3757e84375b2add6601453536583ccbf0`、`7021c44ed3a9e5936aa94fb7fcffebc57db0ba37e6455a0d1eb3fd69fa65fbbe`。原构建/类型/两项测试输入的静态证据复用；不重建或重复作者检查代替实装。

**执行边界。** 从自己的工作树调用原生 `team review P514`；不要用默认全量。先确认两端 HEAD、固定源干净，旧对象 `v0.4.8^{commit}=c34e1468ea2ab76bdff9cd2bbef0db650604d151` 以及 6d 参照 `d8968556689623e90231896340543d6ef45aa888` 可读。用 `mktemp -d -p /var/tmp` 建自己的证据根和私有 tmux 目录，在 runner 内清继承的项目/会话身份、隔离 npm prefix/cache 与 Pi 用户设置；真实团队仅由原生 review 写下列两份回执。运行前确认实际写入只在一次性项目里，若不能确认就停；不改变共享安装、任何在用项目、本项目看板/标签或 Pulse。不清他人的目录，不读取凭据、不发布。

```sh
TEAM_GATES='bash /var/tmp/<本人证据根>/run.sh' \
  bash skills/teamsmith/scripts/team review P514 \
  --dir /var/tmp/p514-review-34d657a9.viDdEk \
  --branch 34d657a996d7facb6537a88131a799ab6014ffe7
```

一次后台批次内按原生 4.1 串行执行以下四个选择项，每项一次；保留原生共用锁，别设跳锁、FAST 或自行加时。长任务后台发出即结束回合，收到完成通知再收。四项分别保存完整输出、实际退出值、耗时、原始目录与运行到哪一项；最后退出码必须反映所有失败。不因某个非依赖场景失败就将其他已运行项记作没运行；依赖的准备失败则不冒充实测，不在原地重试。若发现环境会写到真实项目，立即停止整个批次。

```sh
export TMPDIR=/var/tmp
TEAM_INSTALL_KEEP=1 bash skills/teamsmith/tests/install-shape.sh pack </dev/null
TEAM_SMOKE_KEEP=1 bash skills/teamsmith/tests/smoke.sh --select 6d </dev/null
TEAM_B3_KEEP=1 bash skills/teamsmith/tests/panel-b3.sh board </dev/null
TEAM_P21_KEEP=1 bash skills/teamsmith/tests/panel-p21.sh settings </dev/null
```

- **真实安装与旧版项目**：保留正常 pack 首次安装的 tarball/清单、该次 `starter-pack-prefix/bin/team` 的真实位置和版本来源，不再次 npm 安装。按 4.1 查看新项目实际八行名称、RGB、权重（六项 0、Urgent 20、Blocks users 40），无任务关联，预览无写入；非默认目录的普通读回、链接/副本实际补回一个，副本上游资源隐藏。无 JS 的 Bash 初建、缺文件时不宣称成功、并发两种先后需看各自输出和胜出文件，不凭汇总计数。保存候选包哈希或已安装清单与源码的一致性。
- 同一私有安装完成后，按 4.1 第 4 点从上述旧发行提交用 `git archive` 导出旧工具到独立目录（不用浅历史猜测、不全局安装旧 npm）。用旧 Bash 的 `init --no-skills --docs work/old-ledger --task-models 'routine=example/light' --pm-model example/strong` 在单独 Git 项目建旧样本，记录原配置、看板和确无标签；再用该次已安的新版 entry 逐步读、非强制 init、按原目录 force 和已有 bootstrap --no-pulse，记录标签仍缺；最后一次显式 `board label add-starters --json` 补出八项、关联为空，且这一次补齐前后的配置与看板未改。私有源/路径错误不重装绕过。说明这是用旧发行创建的项目配同一新安装，不是更新全局 npm 或用户的项目副本。
- **命令与界面**：以 6d 的真实结构化结果、换档前后字节与文件身份，区分写前失败、写后未确认和已齐不重写。设置的同名自定义 `Bug`、不同大小写 `bug`、额外标签和现有任务只来自该次隔离数据；对照点按钮前后实际 CLI、色值、完整权重、关联和配置/看板。确认只加七项、一次按钮只发一次写入，未确认读回不是成功、不自动重试；保留中英文实际画面及读取失败不提供添加的记录。看板原缺文件/选择行为仍实际可达。不要安排其它模型、页面或全套 smoke。
- **一份反例**：按 4.1 末段，只在自己的临时副本让同名定义被覆盖，对同一设置场景留下的添加前数据使用同一精确颜色/权重判据做正常、改坏、恢复对照。可复用已验的正常结果；不必重开整页或重跑安装。错误必须实际来自该同名覆盖，不拿准备失败或未到达当作反例通过。无有效前提则明记未跑，不杜撰设置画面、不改固定检出。

本人只本地提交 `docs/team/reports/V208-verify.md`（V208 / `Agent: verify`），原生工具可写主检出 `docs/team/reviews/P514.md` 与 `P514-verify.log`，其它不得写。报告先给结论、实测数据和每项原件路径，再给 Completeness/Correctness/Coherence 与未验证边界；只报告实际观察，不自行修复、重跑、勾选 4.1、合并、发布或动真实 Pulse。保留原件待 PM 接收。合并后由同一人另做绑定合并提交的短核，当前不做。
