---
id: V266
title: 独立审阅交付规划时保存完整方案的提案
agent: dev-bob
deps: P591
category: verify
phase: verify
change: preserve-project-plans
specs: memory-and-deps
deltas: -
branch: task/V266-preserve-plans-review
---

12-26 18:29 UTC · R1 复审，PM 已将同一独立副本切到 02b6b1ed1e085dc56cf43d64a997ecae754c9c7a，树 8dba1f862a8d64d2cb1f5a28485e7ec6507cf224，目录身份不变。先核干净与 70f69c58e 后五份差异。仅对照本人 15e6558d7 的 R1、两种流程边界及有无新回退，复用首轮其余结论；无阻碍按下文做一次单项严格校验。本人原分支追加报告，原限制照旧。

先读 AGENTS、本人线程、OWNERSHIP、D326 和 P591。仅方案独立审阅，不是实施验收。PM 准备的候选独立检出 /var/tmp/p592-review.utwUTHDS（目录 61:479509286:700:1000；HEAD 70f69c58efc0bf7fd5a259e87610371c483d2217，树 56365c8feacbbd92464019200ea907a19d2a30bd）。在该独立副本核对身份、干净状态及相对 c2c8f2d54 的六份增量；读全提案、设计、变更规格、任务、报告，核正式规格和关联在途变更，勿进入开发者目录。

判断下一任能否只靠项目文档找回交付给用户的方案且不误认授权。按设计从实际两种首次入口、日常交付和接手入口走读，拿首单小修、只交方案未准实施、延期未定及拒绝选项、旧项目已有材料、无记忆或无 OpenSpec、受限分享和事后恢复作反例。核对有无丢掉图与取舍、重复造第二套规格、忽视旧依据或给首单加步骤。指出必须改与能删除的部分。判断是否仅改现有磁盘条款足够、是否保留原有场景及相邻职责、实际写入先后约束有无矛盾；不要借此扩展运行功能或新检查。独立判断六处上限是否必要。区分通过、阻碍及证据不足，引用行号与影响。

仅静态审阅；在独立副本核 git diff --check c2c8f2d54 HEAD、范围与前后干净状态，无阻碍时以关闭遥测的本机 CLI 执行一次 openspec validate preserve-project-plans --strict。只在本人工作树写 docs/team/reports/V266-dev-bob.md。按真实检查留命令、退出码、反例与结论。提交前后各核 bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"。本地提交含 V266、Agent: dev-bob。不得写候选、改方案、实现、读私有会话和配置、运行产品、模型测试或套件、联网或推送。独立副本由 PM 收回。
