---
id: P538
title: 设计不同项目独立验收和大型测试排队规则
agent: dev2
deps: P534
category: analysis
phase: opsx-propose
change: scope-review-queue-by-project
specs: verification
deltas: verification
branch: task/P538-project-review-queue-proposal
---

仅为 0.5.1 写方案。先读 AGENTS、自己线程、OWNERSHIP、D283/D285/D290、P534 已接受的调查报告与审阅、verification 中超时、持有记录等相关条款。用户决定普通项目之间不再互等，同仓工作树仍串行，Teamsmith 大型测试仍互斥。不要把这次安排当作运行实际测试的许可。

依本项目 openspec-propose 指引，在本席检出执行 openspec list --json，检查根路径与现有变更；按工具实际输出创建 scope-review-queue-by-project 和所需工件。写入限 openspec/changes/scope-review-queue-by-project/ 和 docs/team/reports/P538-dev2.md。只写方案，不实施。不要复制整份旧要求，依 OpenSpec 修改相关条款必须保留原有场景；无关旧说明不顺手改。涉及 verification 之外的必改规格先报告。

重点解决 P534 复核未决处：用一条实际的普通调用及两条相反的嵌套调用说明各步谁会等待、何时开始计算测试用时、如何避免互等。比较最小可行方案，明确现有显式路径与新旧版本兼容性，不猜命令文本、不重放用户命令、不让等待超时误报为业务测试失败。不要新增用户设置或全局服务。把需用户裁定的可见差异及建议写在报告开头，其余保存在工件。验收计划复用或替换已有测试，在临时仓和私有路径以实际进入顺序举证，非时间阈值，不需要同时启动两套真实大型测试。

仅允许只读调查、上述工件生成、openspec validate scope-review-queue-by-project --type change --strict --no-interactive、bash skills/teamsmith/tests/spec-refs.sh --check、git diff --check 与账本隐私检查；遇 D226 已有长段警告如实区分。不运行 review、产品测试或并发实验，不占机器共享锁、不访问别的项目、不改真实配置。仅本地小步提交，带 P538 和 Agent: dev2，不推送。交付后由别人独立审阅。

## 首稿退回

见主检出 docs/team/reviews/scope-review-queue-by-project-proposal.md 和 git show 5caabe5b58d1:docs/team/reports/V224-verify.md。保持原范围，逐项处理 R1/R2、W1/W2 和 D290，不得靠信任外层退出 0、清掉持锁证据、另造固定超时或要求用户改配置来通过。确认当前套件若故意让一次内层未进入，怎样区分预期反例和真实未验，不能让常规套件因此必失败。优先简化。只改本方案和本人报告，只做受影响的静态检查，不动产品和共享锁。

## 第二轮退回

见主检出同一审阅记录第二轮和 git show c4920075a3f7:docs/team/reports/V224-verify.md 末节。只修 R1b/R2b/R3b 及 W2 剩余文字；保留第一轮已通过内容。按 D290 将未覆盖的整体验收接入留给合入提交实测，不重复已测操作。只改原方案和报告，限静态检查，不启动实际验收或占用共享锁。
