---
id: V241
title: 独立验收合并后补交记录的提示和只读行为
agent: dev-bob
deps: P560,V239
category: verify
phase: verify
change: safe-late-record-guidance
specs: verification
deltas: -
branch: task/V241-safe-late-record-guidance-review
---

先读 AGENTS、本人线程、OWNERSHIP、D295/297/304、P563 任务、批准的 proposal review、P559 与 V239 报告（W1/S1）、V231 旧证据。你非本次实施者；按 openspec-verify-change 及相关指引做本轮静态审查。PM 独立只读检出 /var/tmp/p563-review.eRqUkx @ 4b0b3c54d5c87287fea6c0220d09ddb1de9512c8，基线 04c9a695。核版本、干净度及六文件范围。读完整变更与现行 verification 对应要求。逐场景看实际用户输出、说明、比较与返回路径，覆盖一侧新增、同名草稿、无合入依据、冲突、删除与混删，不能靠关键词判断授权或把检查当实际补交。核分类、退出码、其他入口、复核与权限不变。

完整对比原 48、50 与实际修订，逐条指出误删、原断言被替代或被新增数字遮蔽之处，P563 报告中的“旧”必须来自任务基线而非中间稿。挑战误报、吞错、前置假设、提交范围、两端状态、跨组独立性、临时目录及终端/锁隔离，特别留意日志读取出错和内容未命中的区别、P95 真实验收命令配置及写入标记、纯删除与已暂存报告的实际判断、路径排序、准备提交是否改变比较基准。对可删冗余给最小建议，不另造测试系统。发现问题写出原文位置、反例、后果与最小修法。若无阻塞，静态列 48、50 实际展开组与隔离、旧证据复用建议，另等执行安排。

本轮仅允许静态阅读、只读 Git、git diff --check、本人报告 git diff --cached --check。禁止运行任何产品、示例、验收、测试、选段、校验、容器、终端、锁或执行旧输出，禁止修改候选、在用项目或准备运行材料。本人分支只交 docs/team/reports/V241-dev-bob.md，列实际检查依据、未实测范围，首句结论，勿含私有路径或标识。提交含 V241 和 Agent: dev-bob，不合并不推送。
