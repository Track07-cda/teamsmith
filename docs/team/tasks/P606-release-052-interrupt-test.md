---
id: P606
title: 修正 0.5.2 中断上级进程测试过早取结果
agent: dev
category: code
phase: opsx-apply
change: -
specs: boundary#A running seat's turn is ended only by an audited interrupt aimed at that seat's own process
branch: task/P606-release-052-interrupt-test
---

按 D289、D330、D332，处理 0.5.2 完整测试中独立发现的第 119 组（51c）测试问题。只在本人 0.5.2 专用分支，起点为已交两项修正的 P604 `2bdd569f38b0c3ed01160795a0080e36c0111dfe`，与首轮 579ade5f5 的相关测试和中断命令相同。当前主检出的 AGENTS、本人线程、OWNERSHIP、本任务书、[发布记录末段](../reviews/release-0.5.2.md)与本人树 [boundary:860–932](../../../openspec/specs/boundary/spec.md#L860) 为准，不从 dev 合入任何内容。

原始记录：579ade5f5 首轮 container.log:6821–6827，51c 主脚本 167 过、1 失败，对照 20 过。seat-interrupt.log:92–93 当时取到空文本、审计计数仍为 3；同文件:195 指向本次保留目录，其 self.log:1 最终为「interrupt: pid 6664 是调用者自己或它的祖先 —— 拒发（本入口只结束**别的**进程的回合）」。此记录不含子命令退出码。核源码 `skills/teamsmith/tests/seat-interrupt.sh:177–196,559–624` 与 `scripts/lib/cmd-interrupt.sh:369–373`，独立判断 0.8 秒后读文件与命令完成的先后；不要假定测得了具体耗时，不重跑。

只改 `skills/teamsmith/tests/seat-interrupt.sh` 的 refuse 第⑤例及其必须的局部准备/收尾，另写 `docs/team/reports/P606-dev.md`。用确定的顺序取代固定等待：目标在命令读取模拟窗口时已登记；记录审计基数须早于命令；在可判定的真实结束后再核拒绝、原有“祖先”原因及审计不增长。避免错误退出、超时或未启动也能通过，保留命令本身的真实父子关系；复用既有有界机制，不能挂死或遗留进程，不能盲发信号给已退的进程。不可延长固定等待、重试命令、匹配宽泛报错、伪造拒绝结果或删减断言。只替换原例，不新增检查组、样本、产品分支或扩大测试范围。若必须动产品、涉及别的例或无法满足就停报。

```bash
export TMPDIR=/var/tmp GIT_OPTIONAL_LOCKS=0
pwd && git branch --show-current && git status --short
git rev-parse HEAD 'HEAD^{tree}'  # 首次必须为 2bdd569f38b0c3ed01160795a0080e36c0111dfe / 79ab039494499b4b8aae74d9719c1dd64e87ff15
git diff --exit-code 579ade5f5 2bdd569f3 -- skills/teamsmith/tests/seat-interrupt.sh skills/teamsmith/scripts/lib/cmd-interrupt.sh
bash -n skills/teamsmith/tests/seat-interrupt.sh
git diff --check 2bdd569f3
git diff --stat 2bdd569f3
git diff --cached --check
git diff --cached --name-only
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```

仅静态查源码、以上检查与本人分支本地交付，语法检查与 Git 差异以修订后为准。每次提交前核工作树、分支、暂存清单及名单，报告提交后再查名单。测试和报告分两笔，Conventional Commits、P606、Agent: dev。报告给出证据、原因、修改范围、失败条件、命令结果、待原验证人员核实项。**禁止**运行测试、产品、脚本实验、模型或容器，操作真实窗口/进程，读实际会话、在用配置、其他目录或验收原件，改版本、P604 或 P605 分支，合入、推送或发布。V274 在独立环境核验；保留首轮失败，不把静态检查当成通过。
