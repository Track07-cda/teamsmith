# P606 · 0.5.2 第 119 组：等中断命令结束后再核对拒绝结果

agent: dev · status: 静态检查完成，行为待 V274 独立核实 · time: 2026-12-30 UTC

branch: `task/P606-release-052-interrupt-test` · PR/MR: -

首轮失败保留。测试曾在命令结束前就能读取空日志，也可能在命令执行后才记录审计基数。已改为先记基数、登记目标，再调用一次命令，等它退出后核对退出码、原因和审计行数。没有修改中断命令，未运行修订版。

## 依据与改动

- 据 P606 任务书及 `docs/team/reviews/release-0.5.2.md` 10:36 UTC 记录，`579ade5f5` 的 `container.log:6821–6827`、`seat-interrupt.log:92–93,194–195`：51c 主脚本 167 过、1 失败，对照 20 过；取样时文本为空，审计为 3，保留的 `self.log:1` 最终却有「interrupt: pid 6664 是调用者自己或它的祖先 —— 拒发」。这是转引，不是本人重读原件。没有子命令退出码或运行时长，不能用最终文本补认首轮通过。
- `2bdd569f3` 的 `skills/teamsmith/tests/seat-interrupt.sh:592–610` 先在后台启动，再登记模拟窗口；0.8 秒后才取基数并读文件，未等进程退出。第 193 行的 `hold` 只等自己的子命令，不会让外层测试同步等待。空文本与最终文本的差异支持过早读取；没有证据表明首轮还发生了窗口登记过晚或审计漏判。
- 测试提交 `89ef1e799b2a0b49c69b800f1799606e621bbb69` 只改上述脚本。第 193–196、348 行：仅第⑤例使用的 `hold` 调用已有窗口登记函数，写入自身 PID 后才以子进程运行 CLI，原样传回退出码。第 595–613 行：先取审计基数，前台用 `timeout --signal=KILL 300` 执行；300 秒是异常上限，不是取样时刻。超时由 timeout 处理该进程组；不再登记待杀 PID 或结束后补发信号。
- `skills/teamsmith/scripts/lib/cmd-interrupt.sh:369–373` 的祖先拒绝返回 2。仍是两项判定：退出 2 且包含「是调用者自己或它的祖先 —— 拒发」；审计行数前后相等。登记失败不启动 CLI；未启动、超时、其他退出码、错误原因或审计增长均不能通过。没有增加样本、分组或重试。

## 静态检查记录

在本人 `.worktrees/dev`、上述任务分支执行，以下命令退出 0。首次 `git status --short` 为空；两版相关文件无差异。

```bash
export TMPDIR=/var/tmp GIT_OPTIONAL_LOCKS=0
pwd && git branch --show-current && git status --short
git rev-parse HEAD 'HEAD^{tree}'
# 2bdd569f38b0c3ed01160795a0080e36c0111dfe
# 79ab039494499b4b8aae74d9719c1dd64e87ff15
git diff --exit-code 579ade5f5 2bdd569f3 -- skills/teamsmith/tests/seat-interrupt.sh skills/teamsmith/scripts/lib/cmd-interrupt.sh
bash -n skills/teamsmith/tests/seat-interrupt.sh
git diff --check 2bdd569f3
git diff --stat 2bdd569f3
# 测试改完、报告写入前：1 file changed, 15 insertions(+), 12 deletions(-)
git diff --cached --check
git diff --cached --name-only
# 测试提交前：skills/teamsmith/tests/seat-interrupt.sh
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
# 测试提交前：scope=published files=3674 hits=0 names=ok user=resolved；rc=0
# 报告提交前复查：暂存仅 docs/team/reports/P606-dev.md，两个 diff --check 均无输出。
# scope=published files=3675 hits=0 names=ok user=resolved；rc=0
```

## 规格与独立核实

`change: -`，对照 `openspec/specs/boundary/spec.md:860–932` 中调用者及祖先不得被发信号、拒绝不写审计的要求，仅修既有测试。无范围偏离。`bash -n` 只检查外层脚本语法，不执行生成的 `hold` 或产品。任务禁止作者运行测试、实验、模型与容器，因此没有修后通过或故意改坏再恢复的运行证据。

交 V274 在获准的独立修订版检查中核对 51c 原始输出：第⑤例确实命中祖先拒绝并退出 2、审计不增长，核实主脚本与对照结果以及收尾情况；分开保留首轮失败与修订版记录。本报告不判定发布通过。
