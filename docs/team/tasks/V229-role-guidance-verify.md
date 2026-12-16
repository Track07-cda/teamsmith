---
id: V229
title: 独立核对四类指引、安装来源与真实使用路径
agent: verify
deps: P546
category: verify
phase: verify
change: split-guidance-by-role
specs: init-skill
deltas: -
branch: task/V229-role-guidance-verify
---

**首轮只允许静态审阅。不得运行测试、构建、安装、示例、容器、真实模型、team review 或接触共享锁；后续实测必须另获 PM 明确通知。** 不写临时程序。本轮验收命令仅 git diff --check 98988eee..6b54c45b 和本人报告 git diff --check，其他只读。本人未参与调研、提案、实施或已撤回草稿；V228 只复核单处规格勘误，不重审该结论。

先读项目规则、本人线程、OWNERSHIP、P546 任务书与对应方案审查、变更 proposal/design/specs/tasks、现行规格。使用 PM 独立只读检出 /var/tmp/p546-review.m2yIFD，固定 6b54c45b299475c3b8a6607a75c3e4f63a634b64，树 3002ccb1719e0dca7326520a175ef222fc96c695。读候选报告、原文及相对 98988eee 的全部差异。排除 P546 自行运行的三次测试，不采用摘要证明；勿查看已撤回草稿。不要向主检出、他人工作树写入。

按变更 tasks 1–3 走读实际生产路径与反例。核职责和正文拆分是否彻底、旧项目与缺失来源、打包/采用/信任/指纹、独立性、冲突处理、会话恢复、配置实际入口，特别核原判据是否被改弱、角色说明是否互相矛盾，未验证事项是否误勾。查出的问题合并一次交回，附具体文件、行号、用户后果和最小复现依据。无阻塞时仅给出复用原路径的最小独立实测计划，先说明如何隔离及哪些必须真实会话；不用模拟结果代替实际。未实测不得给产品 PASS。后续依 tasks.md 严格复用证据、不重复已证实项。

仅提交 docs/team/reports/V229-verify.md（V229 和 Agent: verify），本地分支，公开文档不出现本机用户名、其他项目名称、凭据。交回 PM 即停，不改看板、项目配置、产品、用户安装和运行中的会话。不推送。

后续授权以 PM 明确通知和 docs/team/reviews/V229.md 当轮范围为准。第四轮固定 30fe12046b8385560fec1fe80c94df6074d3eb46，已准准备独立启动器；09:45 UTC 仅准执行一次经核准的 identity 取得独立环境记录，核摘要有差异或首次失败即停。实际验收、正式记录、模型与安装均不在此次授权内。

09:47 UTC 追加：环境核准后仅授权 reviews/V229.md 同时间段所列单次独立验收。允许 team review 工具写 P546.md 和 P546-verify.log，其他中央记录不写。禁止重试、扩大范围及访问宿主共享验收锁。
