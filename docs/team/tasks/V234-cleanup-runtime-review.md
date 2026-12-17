---
id: V234
title: 独立审查普通验收和清理是否只作用于调用项目
agent: dev-bob
deps: P544,V226,P552,V232
category: verify
phase: verify
change: separate-maintenance-tests
specs: verification,init-skill
deltas: -
branch: task/V234-cleanup-runtime-review
---

只做 P551 1.1–1.2 独立静态审查，不运行产品、测试或任何清理。非本变更实施人；你曾实施 P545，限审 P551 新差异及其调用，不代验 P545 或本次整包。先读 AGENTS、本人线程、OWNERSHIP、P551 含补充、D294/D295/D300、reviews/P551-scope.md、方案审阅及已审设计、任务、规格。以本人任务工作树最新项目记录为准；产品与作者报告只读 PM 固定检出 /var/tmp/p551-review.onc7am，01ad2ea5e57fae58cebf4f9d16155db6890cf15a 相对 f07f18bf。候选分支早于 P552 四入口文字勘误，产品基准未变。禁止修改候选或其它工作树。

从真实调用和错误分支独立判断：普通 review 是否脱离维护文件、原项目命令及锁语义是否保留；打包只留 tmp-hygiene.sh 时有无运行依赖、错误的调用项目/配置/目录或不可照用的命令；带空格路径、不同仓库同名、占用或查不清、失效 Git、登记 worktree、存留记录、tmux 的删除边界。审 4e5bf43b 对 P551-scope 三项的实际效果。核维护助手、自检正反例、原 §40 和直接调用的改动有没有失效、越界、误通过或减弱判据，含 §6b、34c 及启用 §40 所需条件。指出真实反例的路径行号、后果、最小修法，区分已存在问题和本次引入，别把未实测说成通过。无需重审 P553、P552 或重做既有测试。

允许静态读取、候选 git --no-optional-locks status --porcelain 前后核对、git diff --check f07f18bf HEAD、Git 差异与范围比较。禁执行示例、测试脚本、代码抽取运行、建样本、校验程序、team review、容器、模型、安装、打包、清理或占用共享锁。实际行为安排在整合后独立验证，不在本任务。仅本人任务分支写 docs/team/reports/V234-dev-bob.md，给 PASS/FAIL 限静态、原件依据和未验证范围，小步提交 V234 与 Agent: dev-bob，不推送合并或改中央记录，不含私人路径。

07:13 UTC · 单独复核首轮 W2 的澄清稿，非 P551 返修复核。你不是 P554 作者。只读固定候选 /var/tmp/p554-review.HttFBC（aa0826b1423987ff6b48e317f4bbc1291cd3a878，起点 93d44427）。读其中 P554 任务书、报告和唯一规格差异，对照 V234 W2、P122 原任务 26/37/52–53、报告 104–111、现行正式规格及脚本。核是否只明确单个本地记录无效与混合清理的区别，未弱化全局错误、预览、登记与占用保护。原报告末新增 P554/W2 专项 PASS/FAIL 及证据，保留首轮整体 FAIL，勿把旧实现当本次验收。只允静态阅读、候选前后只读状态、git diff --check 93d44427 HEAD 与范围核对；不复跑作者的校验，不运行任何行为，仍仅交本人报告。
