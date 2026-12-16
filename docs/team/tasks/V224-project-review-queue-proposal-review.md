---
id: V224
title: 独立审阅不同项目验收互不阻塞的方案
agent: verify
deps: P534
category: verify
phase: opsx-verify
change: scope-review-queue-by-project
specs: verification
deltas: -
branch: task/V224-project-review-queue-proposal-review
---

只审方案，绝非实施验证。作者 dev2；固定独立检出 /var/tmp/p538-review-a8b0698c.e1dzXj 的 a8b0698c4076ae62aaeb35077eb33e03a72b899b，基线 9b4d1c9c，核对 HEAD 和干净状态。先读自己工作树的线程、任务与授权目录、D283/D285/D290，再在固定检出核 P534/P538 报告、四项工件、现行 verification、实际调用者和既有测试。

审阅要回答：普通验收是否因父进程留有路径又进入全机排队？真正的大型测试在同路径是否仍互斥？以实际项目命令和相反调用顺序分别推演同仓工作树、不同仓、顶层与内层、旧版本、私有目录。确认内层未运行不会给出可接受的假通过，不重放命令、不把等待算业务失败；尤其检查外层忽略失败、子进程隔离环境及 §34 在套件内执行时，预期是否可证明。区别需要阻止实施的矛盾与明示的兼容取舍。检查是否把本可局部解决的事变成了进程树扫描和新回执协议；有更简单等效方案给出具体入口与反例，否则说明限制。核对原场景保留、检查真实可达，D290 仅对变动部分复验，不重复已验证行为，不另加测试系统。

限只读审阅，不运行 team review、套件、实验、模型、安装或共享锁。允许在独立检出只读 openspec validate scope-review-queue-by-project --type change --strict --no-interactive，核已保存结果与差异；仅在自己任务分支写 docs/team/reports/V224-verify.md，按结论、阻塞依据和最小修正建议给出 PASS 或 FAIL，区分文本与未实测行为。git diff --check；本地提交带 V224 和 Agent: verify，不推送、不修改固定检出或主检出。

## 原审阅者复核修订稿

仅查 a8b0698c4076 至 af2fc77f7be598a2b810bdd9b3f83e0640179556，新的独立干净检出 /var/tmp/p538-review-af2fc77f.GkW86r。逐项判 R1/R2/W1/W2、D290。沿真实启动路径核对嵌套拒绝与预期反例是否有可兼容的边界；现有私有 tmux 启动是否真的脱离持锁进程，正常运行/无 tmux 时能否按方案取证。核 6/7/8/9 等约定是否冲突，哪些新增机制确有必要，是否可用更简单的现有机制实现相同效果，不要为任意第三方 shell 创造新的运行协议。静态审阅，无产品、测试或共享锁操作，仅增补本人报告。

## 第三轮 · 仅剩余事项

独立检出 /var/tmp/p538-review-81e2fccf.27yPW9，固定 af2fc77f..81e2fccf277f1be412439f79c4659f9db6262302。原审阅者按上轮 R1b/R2b/R3b、W2 复核差异，区分可观察的事件详情写入失败与整个文件系统不可用；不另加假想防护。只增补本人审阅结论，不重审已过项，不跑产品测试或使用共享锁。
