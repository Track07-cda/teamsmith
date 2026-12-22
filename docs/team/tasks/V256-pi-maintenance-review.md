---
id: V256
title: 独立核验 Pi 兼容说明和三处测试文字修订
agent: dev3
deps: V247,V250
category: verify
phase: verify
change: -
specs: verification#The hard timeout covers the gate run, not the queue
deltas: -
branch: task/V256-pi-maintenance-review
---

先读 AGENTS、同源 worker 页、本人线程、OWNERSHIP、D226/295/317、P581 任务和评审、P574/V247/V250 报告。仅审查固定独立检出 git worktree list 中 p581-review.HszXCEVz，先核干净、独立、提交 a86ee244e2fd61008970f807c25662a3b8958b90、树 49342cc543f729932150d5bb9aaa722fb813e5bb。与 52e8b678 对照实际七份差异及原始上下文，不根据开发报告打分。按 agent-adapters、panel、verification 等现行条款给出有源码依据的判断。无 OpenSpec 变更，不伪填评估。

第一步只读审查说明、测试修订和报告。七项旧设置和实际默认/自定义路径、必要声明、参考表、失效示例、通知参数来源；核活动、巡检、模板与偏好、三种排队分支和例外。检查旧说明和新增说明有无矛盾、引用是否正确、原始行为不变、测试是否仅三处共删六个反引号且未弱化。阻碍列实例和影响。静态通过则列最小独立实测安排：核 6f、6g、6i、7b、12b-h0b、19 的实际选择方式、依赖、不能用快速模式漏掉的项、未过滤标准错误与原始分组结果及前后对照、风险、可复用证据；另核复用已验证隔离方法所需材料。不得以手写替代脚本或字符串检查声称行为通过。

此轮只允许静态阅读、只读 Git、git diff --check、git diff --cached --check 和报告提交前后 ledger-ban 检查。禁止运行产品、测试、容器、模型、Pi、联网、安装、读真实项目设置或凭据、写入独立检出或他人工作树。未启动实测，不提前写结果。实际验证和合并复核待 PM 另行安排。仅在自己的任务分支写 docs/team/reports/V256-dev3.md，记录可核证据、范围与未验内容，不写机器路径、敏感信息。小步提交 V256、Agent: dev3，不推送合并。
