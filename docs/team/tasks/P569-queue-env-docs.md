---
id: P569
title: 区分验收排队环境变量和项目配置
agent: dev-bob
category: docs
phase: apply
change: -
specs: verification#The hard timeout covers the gate run, not the queue
deltas: -
branch: task/P569-queue-env-docs
---

04:58 UTC · 接受 cf6dfbf8 的兼容两段更正。继续在原分支，仅补 protocol.md 同一 §9b-2 的 Two resources 与 Proved reuse 两段中下列事实及本人报告，原范围外 WARNING 本次解决。① 860–863 的同一 Git common dir 不因项目名/TMPDIR/--dir 改变，独立克隆才不同，明确是发起仓库而非被验目录，保留显式/继承另取套件锁的规则。② 875–876 “A record without role … never proves” 与 gate-lock.sh:510–517、624–683 不符。按源码区分有效角色优先、旧记录缺角色时如何识别 perf 或 suite、仍需满足的进程和已加锁文件身份，不能说角色缺失就一概禁止，也不能说仅凭记录能证明。核 fd8 兼容路径与 fd9 的身份条件，避免新的绝对说法。仅修改有事实错误的句子，勿改 P567 或其他内容。文档与追加报告分开本地提交，仅静态，不跑产品或测试，沿用所有限制。

04:49 UTC · V245 退回兼容说明。以本任务 755e64d4 继续，仅改 config.md 的同一段、protocol.md 第 9b-2 节中 Compatibility with published-side writers 段和本人报告，不触碰 P567 修改的性能说明。静态核对真实 v0.5.0（1aa63294）gate-lock.sh:74–96、147–163、296–303，cmd-review.sh:1168、1209、1223，smoke.sh:691、760、796 及降级路径，和当前入口、smoke.sh:20155–20204 的实际样本。正常取锁时 0.5.0 已使用两份文件，记录在伴随文件旁；仅用第一份文件的是独立模拟样本，不能当作 0.5.0 实现。旧版确有主动导出 TEAM_SMOKE_LOCK 的路径，protocol.md:898 的新旧概括也不实；新版传入与不传入的区别要准确。用短句澄清两处，不新增与证据无关的版本推断，保留 33 的环境变量处理。只读排查同类错述，范围外只报。仍仅静态，先提交两处文档，再追加报告写清前次误沿用旧说明，提交后通知；不合并其他分支，PM 在审阅副本机械组装无重叠差异。

先读 AGENTS、自己的线程、OWNERSHIP、D294/295/308、verification 132 起相关现行要求与 V227。核对固定候选 dee1e969。V245 第 33 节子日志 config-cli.log 的真实结果 330/1/0；completeness 单一失败，三项文档名不在 schema：TEAM_SMOKE_LOCK、TEAM_SMOKE_LOCK_WAIT、TEAM_SMOKE_NO_LOCK。其他故意破坏样本的红侧不是实际失败。读 tests/config-cli.sh:1366–1410、references/config.md:350–380、templates/config.sh.tmpl、cmd-config.sh 定义与相应命令实际读取处，核清边界。

只允许修 skills/teamsmith/references/config.md 的 Acceptance queues (no config keys) 段。按紧邻仅环境变量指引的现有体例，说明三个名字是环境变量而非可写项目配置。明确实际行为，保留准确的配置项、排队、继承、兼容、超时、锁范围和性能等已有事实，不把变量伪装成可写键；若同段文字与当前规格直接矛盾，一并指出并最小澄清。禁止靠删掉变量名绕过检查，禁止修改测试、配置表、模板、代码、其它指引、规格或配置。报告 docs/team/reports/P569-dev-bob.md，逐项解释原因、事实依据、修改范围及未验证项。

仅本人工作树与本任务分支，静态阅读、rg、只读 Git、git diff --check 与 git diff --cached --check。严禁执行测试、产品命令、容器、终端操作、锁和清理，不碰 V245 现场。后续另由非作者独立补验。修订与报告分开本地提交，含 P569 和 Agent: dev-bob，不推送不合并。
