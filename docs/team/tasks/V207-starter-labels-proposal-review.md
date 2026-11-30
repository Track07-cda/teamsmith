---
id: V207
title: 独立审阅安装包预置任务标签的方案
agent: dev3
deps: P512
category: verify
phase: opsx-verify
change: starter-task-labels
specs: board-and-status,panel,init-skill
deltas: -
branch: task/V207-starter-labels-proposal-review
---

# V207 · 预置标签提案审阅，不是产品验收

固定候选 `7872217496112f2f67dd184fdddf40b18dac0b0b`，独立检出 `/var/tmp/p513-review-78722174.LwRQ2t`，基线 `1440cbc470c07d40f2dc6272cecd7a7b51f3ec5f`。作者 dev2，本席只写 `docs/team/reports/V207-dev3.md`，不改候选。读 D272、P512 接受记录、P513 任务、固定方案和三份正式规格；判断能否按该方案实施，给出结论和必要修订，不重新选择标签。关注：

- 新项目和已有项目的实际结果、首次两入口、非默认文档位置、复制和链接安装是否能从**正在用的已打包技能**取到同一份八项；空/曾删除/已有自定义的旧项目不能被当成新项目。预览、升级、只读、重开不补写；真实首次初始化不新增 Node 或让失败被后续 bootstrap 步骤掩盖。核对包内八项与 D272，不从研发仓取数据。
- 用正常的并发时序核对设计的“只建一次、不会丢另一条写入”和原标签目录锁是否相容，尤其 init 与显式写入是否必然看见相同的工具/PATH；说明是否影响使用、最小修正，不为假想敌手造新机制。确认同名自定义 RGB、完整整数及原任务关联不变、重复主动添加不重写。检查损坏时不写、结果未确认不报成功，以及原设置分组、手工编辑和按需按钮。
- 检查实际验收命令和取证路径：包检查用一次真实安装；旧发行版只用来建立无标签旧项目；已使用自定义标签的样本注明真实来源。特别看 `chk_prefix_install` 的普通与故障对照调用点，按提案写会不会把同一套新增初始化和升级步骤带入每个调用；要以真正触达的行为作证，不把与标签无关的整组操作重复执行。对照 `6d` / 看板 / 设置原场景是否保留约定及适用范围。未要求新增守卫或额外跑完整验证。

候选中只运行一次 `PATH="$HOME/.bun/bin:$PATH" TMPDIR=/var/tmp CI=1 OPENSPEC_TELEMETRY=0 openspec validate starter-task-labels --type change --strict --no-interactive`，核 Git 差异，保留实际输出；其它核对用源码。报告按提案审阅清单给出每个影响结论的依据和最少改动。本地提交报告，不改正式规格、不执行打包、安装、业务命令或 UI 验证，不推送或合并。
