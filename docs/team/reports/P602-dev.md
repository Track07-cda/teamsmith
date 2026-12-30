# P602 · 由当前 PM 在原对话中回答项目问题

agent: dev · phase: propose · status: 修订待独立复审 · 2026-12-30 UTC

branch: `task/P602-current-pm-questions` · PR/MR: -

**按 D338 采用 B。** 不再要求获准的必要问答从 PM 后续对话中消失。仍须证明题目确实送到正在和用户交谈的 PM、私话没转交、内部往来没误发、中断后有据才补答。只交修订，未判问答可用，1.2 未勾。

## 交付与反例

`9377e944f74a8df6da8c39c256618af5fdf8d8cf`，相对 `afaf91f50962b78360af0bc2eb131e324dd0d985`，`openspec/changes/add-interaction-agent/` 五件 +36 −15。`616d1f65` 改提案及原场景，`1a88b4df` 改设计与验收，`9377e944` 缩短要求正文。未改正式规格、启动与交接流程、交办或暂停，未加检查段。

| 修订后路径和行 | 复审时能判错的差异 |
|---|---|
| `proposal.md:10`、`design.md:55`、`specs/notify-and-inbox/spec.md:5–12` | 只有普通 PM 对话知道本次预览刚选竖版。交互端不知，计划写横版，没有核实成品。应答新选择、旧记录、成品未核实。照旧文件答横版、声称竖版已生成、据此开工都错。例子不是实际指令。 |
| `design.md:59–72`、`specs/memory-and-deps/spec.md:17,22–30` | 不另开只查记录的对话，不改写普通历史或真实工具参数。允许必要上下文留在获准的 PM 会话，不允许读取对方历史、传私人理由或转存内部往来。同一事实可正常答用户；不因内部问答漏掉前后合格回复。 |
| `design.md:76–80`、`specs/notify-and-inbox/spec.md:14–20` | 沿原题和尝试核现状：已存只补缺失回告，回告不明先核原窗；未存但有本次实收、所查依据和可独立核实的确认结论，只补原号答复；仅有准备记录或结论已失则留未知，不自动重查。项目文件能证明决定内容，不能证明上次查完。 |
| `tasks.md:8,38–39` | 沿用 1.2 和第一、三组，分核投递、目标对话、服务实收、查证、保存、原窗输出与后续误发；未改首次选模、建队、直达 PM 和后续 3.1 接手分工。 |

## 固定候选的界线，非运行结论

以下路径相对 `a792a00fa:skills/teamsmith/`，对照 `docs/team/reports/V272-dev-bob.md:89–97,119–132,142–153`、`P601-dev.md:25–33` 和 D338。仅更正对 PM 上下文可见性的判断，不撤销其余待验项。

- **收发。** `scripts/chat-exchange.mjs:82–116,319–388,394–429`、`extension/team-chat-exchange.ts:50–127,287–294` 分别能见到未调用、提示进入、准备正文及会话条目；准备后仍有发送前复核，不能用它证明服务收到了题。未调用有据可接续与调用结果未知不自动重发的区别保留。`ask` 只核非空，项目内路径判定也不证明资料获准分享，须查实际请求与读取。
- **普通回复和诊断。** `extension/team-reply.ts:108–164` 只保护匹配的回应，挡不住后来复述。`scripts/lib/common.sh:4224–4226,4256–4267,4286–4313,4447–4449` 退出可抓取 `pm-launch-tail.txt`，启动失败可取它或重抓窗口写 `pm-launch-failed.log`。这是路径，不是泄露实证。须核实际正文、两份诊断及失败时应留的证据，不能整轮停存、清空诊断或用工具提示代替。若要改普通发布或启动规则，另报 PM，不在此授权。对照正式 `key-replies:156–168,257–285`、`agent-adapters:82–84,130–136`。
- **中断。** `scripts/chat-exchange.mjs:121–157,258–315`、`extension/team-chat-exchange.ts:252–259`：原端能查已存答复；PM 查询只给状态和引用，写答复仍需当轮通知。未证明中断后能按题核必要原文并只补交已确认结论。重开不能假定任意历史可用；正式 `memory-and-deps:74–92` 的落盘义务、`pm-lifecycle:125–129,246–252` 的启动和身份判断、`notify-and-inbox:1119–1136,1198–1214` 的普通唤醒规则不变。

## 检查记录

```bash
export TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 PATH="$HOME/.bun/bin:$PATH"
pwd && git branch --show-current && git status --short
# rc=0，.worktrees/dev，task/P602-current-pm-questions，起始干净
git rev-parse HEAD HEAD:openspec/changes/add-interaction-agent
# rc=0，afaf91f50962b78360af0bc2eb131e324dd0d985 / b049288667e3d73b0c8de66989c8abade8f3d147
c=a792a00fafc9ea94713e8191937a8a56734032bf
git rev-parse "$c^{tree}"  # rc=0，bb9e252b1aa4303dedfc5da652b999524c2416e9
git diff --exit-code HEAD "$c" -- openspec/changes/add-interaction-agent  # 改前 rc=0，无差异
git show "$c:docs/team/reports/P599-dev2.md" | nl -ba | tail -30  # rc=0，144–173
git show "$c:docs/team/reports/P600-dev3.md" | nl -ba | tail -25  # rc=0，103–127
openspec list --json  # rc=0，add-interaction-agent 0/7
openspec status --change add-interaction-agent --json  # rc=0，isPlanningComplete=true，四类 done
openspec validate add-interaction-agent --strict --no-interactive
# 首次 rc=1，两条 Requirement text is very long (>500 characters)；细节移到原场景后 rc=0：
# Change 'add-interaction-agent' is valid
git diff --check
git diff --cached --check
git diff --cached --name-only
# 方案三笔均 rc=0，检查无输出，文件依次为 proposal + 两份 spec、design + tasks、两份 spec
git diff --check afaf91f50962b78360af0bc2eb131e324dd0d985 HEAD  # 方案提交 rc=0，无输出
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
# 写报告前 rc=0，scope=published files=3695 hits=0 names=ok user=resolved
```

本工作树无 `.pi/prompts`、`.pi/skills`（列目录退出 2），按指定阶段页与已有 `spec-driven` 工件定点修订。仅单项严格检查，不是产品验收；未运行产品、Pi、模型、容器、实验或全套检查，不接触真实会话。无缺陷修复翻转。下一步由原非作者对照上述五件差异复审，PM 审定后另派实施；报告提交后的名单与最终差异检查随通知。
