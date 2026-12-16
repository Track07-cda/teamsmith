---
id: V228
title: 复核角色指引打包场景的一处勘误
agent: verify
deps: P540,V226
category: verify
phase: verify
change: split-guidance-by-role
specs: init-skill
deltas: -
branch: task/V228-role-package-correction-review
---

仅审查已审方案的一句勘误，不是产品验收。读本项目指令、本人线程、OWNERSHIP 与对应规格。独立只读检出 /var/tmp/p547-review.oFBOUr 固定 d6154e3b786a2108113d21e938d9e985a90337d7，核对 c0474430..HEAD 只有 P547 报告及 init-skill 打包场景勘误，和 V226 的结论兼容，保留四份指引、两新增入口反例、原 dry-run 检查，不引入精简包的其他安排。只看原文、差异与原检查入口；已证事实直接引用，不重新执行作者已做过的检查或重审其他场景。只写本人分支 docs/team/reports/V228-verify.md，简短给出 PASS/FAIL 和证据，git diff --check、带 V228 和 Agent: verify 本地提交。不得执行任何测试、构建、安装、容器、模型调用、review 或接触共享锁。不改候选、主检出和他人工作树，不推送。
