# P603 · 项目单题查证与 PM 启动诊断

agent: dev · status: PROPOSED · 2026-12-30 UTC · `task/P603-independent-pm-questions` · local

**方案已改为当前 PM 单独查证，普通启动沿用原有入口。启动诊断另行收窄到可确认来源的报错。** 单项严格校验通过；未实施，交 PM 另派非作者复审。问答 `11e91c01`，诊断 `ba8d45a8`，精简两条问答正文 `f5fde313ce5185624727c8913b3a155ae57fa7e9`。下表方案行号相对该提交 `openspec/changes/add-interaction-agent/`，产品行号相对 `494a60338` 的 `skills/teamsmith/`。

| 修改位置 | 反例与未验项 |
|---|---|
| `proposal.md:10,31`、`design.md:57,65–77`、`specs/notify-and-inbox/spec.md:3–22`、`specs/memory-and-deps/spec.md:15–31`、`tasks.md:9,41–42` | 竖版只在聊天里时，能核实的是记录写横版；另问时记录已改，才可答已选竖版。两次都没有成品证据。直达指令不因此失效。`V272-dev-bob.md:140–152` 的同进程、同名模型与忙时直达反例仍需实测：本题实际接入、服务实收、许可、并发与取消、私话隔离及前后普通回复均未验。 |
| `design.md:45–47,70`、`tasks.md:7,24` | `scripts/lib/common.sh:4113–4117` 多一处 `-e`，与 `tests/smoke.sh:6602–6604` 和正式 `agent-adapters:188–193` 不符。仅删参数会在 `extension/team-chat-exchange.ts:140–145` 返回。可改由已有 `extension/team-reply.ts:73–106,165–178` 的唯一当前持有者调用同源模块，交互端仍单独定向。来源、重载不重复和旧命令逐字一致待核；不改原比较。 |
| `design.md:79–83`、`tasks.md:9,42` | `scripts/chat-exchange.mjs:115–164,333–357,508–536` 的普通分支不能证明单题查完。保留成功读数逐项匹配与原号写入，另核 :76–89 改名前中断能否独立确认同次结果；只剩临时文件、摘要或内存结论都不够。三类中断、实际回告、原窗输出和不重查未验。 |
| `proposal.md:27`、`design.md:87–93`、`specs/agent-adapters/spec.md:3–22,67–87`、`tasks.md:8,33` | 仅 MODIFIED `The PM is an adapter too`。自定义续开退出可自抓，普通、仅提醒和自定义在启动资料发布失败时可重抓旧答，见 `common.sh:4270–4314,4397–4450,4568–4608`；不证明已泄露。`smoke.sh:7031–7057` 退出 7 的样本只向终端 stderr 打印，程序外知道答案不等于启动方能认定来源。分核混合输出重现指引及可独立取得的发布错误原文，保留非零、停未确认进程与旧资料不变。两文件实际内容未验。 |

## 复核命令与输出

```bash
export TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"
pwd && git branch --show-current && git status --short
base=a4d77fb1665e0133e3fb43890c751acf9a82c0ad
c=494a6033847858ab3c5cc048e85d061bdd2913b0
d=openspec/changes/add-interaction-agent
git rev-parse "$base" "$base:$d" "$c^{tree}" "HEAD:$d"
git diff --exit-code "$base" "$c" -- "$d"
git show "$c:docs/team/reports/P600-dev3.md" | nl -ba | tail -59
git diff --stat 52c0e32be "$c" -- skills/teamsmith/extension/team-chat-exchange.ts skills/teamsmith/scripts/chat-exchange.mjs
git show "$c:docs/team/reports/P599-dev2.md" | nl -ba | awk 'NR>=175&&NR<=193'
openspec list --json
openspec status --change add-interaction-agent --json
openspec validate add-interaction-agent --strict --no-interactive
git diff --check "$base" HEAD
git diff --check
git diff --cached --check
git diff --cached --name-only
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```

- 基线与固定对象核对均退出 0：本仓 `.worktrees/dev`、上列任务分支、初始状态空。原目录 `3982f635584e39851eab11d5720c7825194f7119`，候选树 `60c317a4c2c9caa35dd381cf0a31950ba56bbcf3`，目录比较无差异。两份报告取 128–186、175–193；`2 files changed, 191 insertions(+), 52 deletions(-)`。修订目录 `f858fa62b12ae413b6814ef0c963e235b191c578`。
- 初始 list、status 各退出 0：`completedTasks: 0, totalTasks: 7`，四件规划材料均 `done`。严格校验首轮 `ba8d45a8` 退出 1：`memory-and-deps` 和 `notify-and-inbox` 各报 `Requirement text is very long (>500 characters)`；仅精简两段后退出 0：`Change 'add-interaction-agent' is valid`。未勾实施项，按任务书未运行产品、Pi、模型、容器或行为测试，未联网。
- 差异空白检查均退出 0，无输出；三次方案提交前暂存路径分别为五件问答、四件诊断、两件问答条文，名单均退出 0：`scope=published files=3697 hits=0 names=ok user=resolved`。报告提交前仅暂存 `docs/team/reports/P603-dev.md`，名单退出 0：`scope=published files=3698 hits=0 names=ok user=resolved`。提交后结果随通知。

## 12-30 06:41 UTC 退修 · 仅 D340 排障复现边界

撤回 `9adf73ada` 方案中另开窗口按 `render` 重现的指引。`git show 7d5a0aea7:docs/team/reports/V271-verify.md` 第 153 行指出的反例成立：`git show 494a60338:skills/teamsmith/scripts/lib/common.sh` 第 4397–4416、4442–4450、4543–4553 行将原工作目录与启动证明路径写进命令，自定义程序退出还写原退出码文件。换窗照抄仍可能覆盖下一次启动的证明；这是源码对照，未实际执行。

`2b3bc95079acd7f6f7375622f8d9db273a0e3fd7` 仅改 `design.md:92`、`specs/agent-adapters/spec.md:74–78`、`tasks.md:33`：原命令只供核对程序和参数。获准后仅用一次性测试项目、独立状态和会话；无法隔离或保留必要条件就说明不能重现，不在原项目执行。问答、发布失败处置和产品未改，未运行模型或复现实验。

- `openspec validate add-interaction-agent --strict --no-interactive` 仅一次，退出 0：`Change 'add-interaction-agent' is valid`。
- `git diff --check`、`git diff --cached --check`、`git diff --check 9adf73ada HEAD` 退出 0，无输出。`git diff --cached --name-only`、`git diff --cached --stat` 退出 0，仅上述三件，`3 files changed, 6 insertions(+), 3 deletions(-)`。`git diff --unified=0 9adf73ada 2b3bc950 | rg '^@@'` 仅 `-92 +92`、`-75 +75,4`、`-33 +33`，退出 0。
- 上文名单命令报告前退出 0：`scope=published files=3698 hits=0 names=ok user=resolved`。提交后结果随通知。
