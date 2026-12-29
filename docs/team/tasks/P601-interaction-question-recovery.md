---
id: P601
title: 查清 PM 如何单独处理项目问答并在中断后补答
agent: dev
deps: P596,V268,V269
category: analysis
phase: explore
change: add-interaction-agent
specs: pm-lifecycle,notify-and-inbox,memory-and-deps
deltas: -
branch: task/P601-interaction-question-recovery
---

只做 1.2 受阻部分的技术可行性调查，沿已接受的方案，不重开产品选择、不改提案。先读 AGENTS.md、本人线程、OWNERSHIP、D291/D333/D336/D337、提案审查最终结论、该变更现有材料和相应正式规格。核 `docs/team/reports/V272-dev-bob.md:89–97,117–139`；用以下固定 Git 对象，勿读他人工作树：
```bash
c=a792a00fafc9ea94713e8191937a8a56734032bf
git rev-parse "$c^{tree}" "$c:openspec/changes/add-interaction-agent" # bb9e252b1aa4303dedfc5da652b999524c2416e9 / b049288667e3d73b0c8de66989c8abade8f3d147
git show "$c:docs/team/reports/P599-dev2.md" | nl -ba | tail -30
git show "$c:docs/team/reports/P600-dev3.md" | nl -ba | tail -25
```

不重复三轮审阅。只回答一个问题：**在现有 PM 内，有没有比把内部问答插入普通聊天更简单、可核实、能补答的处理方式？** 以一个获准转交的事实问题为例，追到当前 Pi 的公开接口、实际实现和本案收发代码。对照现行方式，优先查同一 PM 利用已有能力按问题单独处理的可行性，不把第二个常驻角色、新服务、改 Pi、重写普通历史或额外的模型调用与授权当成既定条件。分清哪些内容按现行方案允许 PM 知道，哪些不能跟随普通请求、整理、显示、关键回复和诊断。明确项目资料本身与内部往来的区别，不把推论写成实测外传。

核一次正常查证和一次中断：已有何种可核结果才可只补答；若查完但结果从未保存，何时只能报未明。核普通 PM 忙时、换会话和停用后的影响。只给有出处的最小建议、可删掉的旧处理、权限/费用/连续性影响、还需用户决定或须改正式方案的边界，没证据就说清缺什么。不代做产品决定，不另立政策或增加测试。

只交 `docs/team/reports/P601-dev.md`，结论在前，给实际命令、退出码、提交、版本及行号，供 PM 和独立审阅人判断。不写产品或测试、指引、配置、OpenSpec 或其他目录，不看个人会话、凭据或真实配置，不联网、不运行 Pi、模型、容器、产品、实验或测试套件。先核 `pwd`、`git branch --show-current`、`git diff --check`，报告暂存后核 `git diff --cached --check`、`git diff --cached --name-only`，在本人工作树提交前后分别跑：
```bash
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
提交后结果随通知。仅本地小提交，含 P601 和 Agent: dev，不合并、不推送；无法定位相关实现时保留缺口并通知 PM。
