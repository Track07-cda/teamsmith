---
id: V218
title: 独立实测有大量历史作业时 Pulse 代理列表正常显示
agent: dev3
deps: P528
category: verify
phase: opsx-verify
change: -
specs: panel#Frame assembly is asynchronous, cached and never blocks input
branch: task/V218-pulse-agent-history-read-verify
---

固定候选 `2a2634a16c05985850bdfe1719420d2a9fe1d547`、独立检出 `/var/tmp/p529-review-2a2634a1.esxBIC`。实现者 dev-bob；验证者 dev3 没有实现 P529。依序读 AGENTS、本席线程、OWNERSHIP、P528 报告、P529 任务书和作者报告。先核变更只有获准的两个脚本和报告、不更改正式规格、产品刷新时限、通知、停作业的发信号流程，不减原有检查；核作者原件 `.pi/team/state/evidence/P529/implementer/`，首轮回退参考 P528 原件 `.pi/team/state/evidence/P528/explore/`，不可代替本轮实测。

只执行一次原生 `team review P529 --dir /var/tmp/p529-review-2a2634a1.esxBIC --branch 2a2634a16c05985850bdfe1719420d2a9fe1d547`，自定义 `TEAM_GATES` 脚本继承已有机器锁，所有步骤各一次，首个失败即停，不调整输入、不重试、不扩展套件。隔离 HOME、真实 TMUX、项目环境变量；用自己的 `mktemp -d -p /var/tmp`，保存命令、退出码、逐步起止与完整标准输出/错误、真实画面和状态指纹。长任务后台运行，启动后结束回合，完成提醒再收割，不轮询。

1. 先复用作者 `run.py` 的已知 P528 样本，审阅后在新私有根固定旧产品 `d7d8b866` 和这次候选，同一份 2,044 记录、五工作树、唯一仍活的作业。旧版实际页面为 —；候选真实 bundle 的公开 `--print` 必须显示五行、只给发起工作树记一项，不错误归属执行目录；作业实际退出后历史仍在、数消失、五行还显示。底层 Agents 响应与真实页面互证，状态条目/类型、正文、mtime 不得被读取改写。记录实际时长，但不另加时间断言。
2. 候选仅多了批量读取已验证目录的路；用同一个私有样本或独立的现有夹具，实际确认软链记录、指到项目外的作业目录、FIFO 或其他非普通文件均不成为计数，也不改状态。不读取真实项目记录，非普通文件和目标都在私有目录。使用现有目录与记录规则，不额外扩展；若已经被实际命令证实，引用同一个证据而不重跑。
3. 一次 `env -u TMUX -u TMUX_PANE TMPDIR=/var/tmp TEAM_SMOKE_FAST=0 TEAM_SMOKE_KEEP=1 bash skills/teamsmith/tests/smoke.sh --select 41 </dev/null`（含必要前置），保留原输出并确认 §41 实跑，重复同源/冲突来源、退出后仍活、已结束与只读检查没跳过；随后一次 `env -u TMUX -u TMUX_PANE TMPDIR=/var/tmp bash skills/teamsmith/tests/team-bg-stop.sh </dev/null`，其既有 list 和 stop 判定、回执和其他作业不受影响。首个行为失败后未跑的另列。只做本单所列，不跑全套、真实 Pi 或发布检查。
4. 写 `docs/team/reports/V218-dev3.md`，保留不可变原件及可重放命令，标明正式评估结果、哪些行为已执行/未达到、范围和工作树后置。产品不修，真实 Pulse/PM/其他项目不操作，分支本地提交；合并后会另在固定版本核对，再由 PM 重启本项目。

## 仅补未执行的停止与列表检查

首轮 V218 `2194cd80` 的正式结果保留为 FAIL。候选与检出不变，已通过的 2,044 条原样对照、异常记录和 §41（121/0/0）沿用；`.pi/team/state/evidence/P529/verify-round1/` 的原始记录与脚本清单均已校验。用 `grep` 或同等已存在的工具只读确认上轮 §41 摘要，不重新生成。由原验证者一次运行原生 `team review P529`，只跑 `team-bg-stop.sh`，保持原候选、隔离 HOME/tmux 和同一工具锁，首个失败即停，不重试。写明实际模拟范围、通过/失败/跳过数，以及其他作业未被停止的原始依据；只给本轮所跑的检查计数，报告将两轮证据合看。保留单独的原生输出，不覆盖已存失败证据。产品与已有测试均不改，不跑大样本、§41、全套或真实项目。
