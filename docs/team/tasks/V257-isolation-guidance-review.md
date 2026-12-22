---
id: V257
title: 独立审阅容器内自主验收与临时材料清理方案
agent: dev3
deps: P582,P583
category: verify
phase: verify
change: isolate-agent-acceptance
specs: verification,init-skill
deltas: -
branch: task/V257-isolation-guidance-review
---

仅审方案。先读 AGENTS、线程、OWNERSHIP、D295/316/317、P584 任务书与 P582/P583 调查和评审，按 references/openspec.md 对照正式规格和候选全套文件。候选 4c6b5f93504e56d2d31924439d2f89abf85573c6，先核 214754e04283 后的共用段修订及按实际顺序收窄为六个文件的条件；核相对 990df82cd 仅六份方案文件和作者报告；仅用 PM 指定的独立只读检出 git worktree list 中的 p584-review.NjaR0wZ3，先核独立、干净、版本；不符停。P581 12f587f06eb4 正式验收失败，尚未合入；必须同时检查本案先行的实际情况。

从首次使用者和验收者两面检查文字能否执行。走读 design §4 四组相反事实，另找反例：名义隔离与实际访问、项目资料与答案、原件与公开记录、授权与无逐条审批、正常并发和确实失败，受控验证与真实模型判断、证据缺口与已有未验结论；清理的归属、占用、权限、证据与失败现场。覆盖三处启动提示缺页、升级和旧会话；核正式原条款与示例未丢、入口不膨胀。用 git show 核 P580、P581 最新进度与记忆案共用段，不能引入本项目限定、工具改造或放宽既有授权。指出结论对应依据，不能把走读当作实测。

有阻碍先停并报告，不执行校验；无阻碍才按 D226 在独立副本用 team_bg_run 一次运行 OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all --no-interactive，结束当轮，完成通知后收取。原件（含警告、退出码、版本及前后状态）在 mktemp -d -p /var/tmp 私存，通知 PM 核验留存后再清理本人临时物。禁止重跑单项、任何产品或套件、容器、真实模型、联网、安装、凭据、其他项目及私有现场。只写 docs/team/reports/V257-dev3.md，按要求核 git diff --check、git diff --cached --check 及提交前后 ledger-ban。仅本人工作树和分支提交，含 V257 与 Agent: dev3；不改候选、不实施、不合并推送，不接手 V253。
