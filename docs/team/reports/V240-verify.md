# V240 · 提醒和工具调用之后，哪条答复保存了

**两组可行性实验通过。提醒仍在同一次活动内送达。原版漏掉的第一条答复这次保存一次；接着调用工具、再给出同文同标题的答复时，两条各保存一次。普通进度、带工具的说明和工具结果均未发布。** 实验在整次活动正常结束时才安排写入，不是答完一条就立即可见。产品未改。

agent: verify · status: 独立实测完成 · 2026-12-17 14:53 UTC · branch: `task/V240-key-reply-per-message-study` · PR/MR: -

## 从原始响应到已保存正文

编号为私有 `out/evidence/<组>/order.jsonl` 的事件序号；请求、响应、写入记录均按文件行号。两组 `responses.jsonl` 第 1 行均为无标记启动答复，事件 9 正常完成、11 结束，12 普通问题启动。第 2 行为末行带标记的 A；16–18 独立 `stop`、`completed`、无工具，18 已有完整排队提醒，19 收到，21 下一条助手消息开始。中间没有 `agent_settled` 或新的 `before_agent_start`。第 3 次请求均保留 A 的 3 字节正文和完整提醒，不含控制行。

| 组 | 后续事件与私有会话父子关系 | 实际写入 |
|---|---|---|
| `busy` | A → 提醒 → 无标记 B；22–23 B 正常结束，24–25 才结束活动，未取消 | 仅序号 1 的 A 有来源，结束位置指向 B；`writer.jsonl` 第 1–2 行一次调用、一次 `saved`，编号 1。索引 4096 字节，一份正文 |
| `tools` | A → 提醒 → 混合说明 M → 工具结果 → C；22 为文本和工具同条的 `toolUse`，23–24 为结果，25 分别给出 M 与结果编号；26–28 C 独立无工具 `stop`，29–30 才结束活动，未取消 | 同一活动序号 1 和 3，来源分别是 18 与 28 的助手条目，结束位置均为 C；写入第 7–8 行调用 A、C，第 9–10 行分别返回 `saved` 编号 1、2。索引 8192 字节，指向两个不同正文文件 |

- M 在响应第 3 行原有标记，落盘和第 4 次请求只去掉该行，保留说明及 `team_remind list`、`all:true`。原 `extension/team-remind.ts:153–161` 调用提醒服务；`events.jsonl` 第 6 行 `tool_end` 无错误，返回本组已观察的那条提醒。第 4 次请求的调用编号对应，工具正文与事件 24、25 和会话中的结果逐字相同。证明结果进入下一请求，不以预设的 C 推断模型理解。C 在响应第 4 行再次明确标记，落盘已清除；没有第 5 次请求。
- 逐项核过 `work/<组>/` 内会话文件和 `.pi/team/state/reply-capture/`：每个 `turn_end` 的助手编号对应实际消息，启动末条为活动起点。项目根、状态目录、会话 UUID、会话文件和消息编号在来源、调用和返回中对应。每条来源一个尝试，进程及代次与本组运行记录相符，无未绑定意图。三次真实子进程均 `started:true`、退出 0、无信号或管道错误；按各自回执编号核 `key-replies/index.v1` 的标题、作者、时间、长度、摘要及 `bodies/` 文件。三份均为 `41 2e 0a`，与清理后 A、C 一致。区分 A、C 的是条目编号，不是文字或时间。
- `tools` 写入记录前 6 行是实验扩展把事件 9、11、18、25、28、30 的参数分别再处理一次，编号和取消位与原事件一致。Pi 只发出了 4 次 `turn_end`、2 次 `agent_settled`，不是 Pi 重发。重复处理没有追加调用。`busy` 未注入重复。

## 提醒没有改到下一次活动

两组 `bound.json` 均在 A 尚未放行时绑定 G1；`before-release.json` 已人为关再开到 G2，批次未变，仍为 `intent`、一次尝试、未观察、权利未用。逐组对过 `inbox-watch.log`、事件 18 队列与 19 正文、`events.jsonl` 第 5 行、会话、后续请求及 `reminders/state.json` 的目标会话、批次、随机值、成员顺序和测试内容。各一次 `intent-sent`、一次匹配进入、一次 `remind-observed`，均 `spent`、`rightSpentBy=wake`、`generation-ambiguous`，G2 保持开启。符合 `agent-self-reminder:98–141` 的忙时投递和保护新待命情形。

[原版 V236](V236-verify.md) 的 `busy` 同样在 18 排队、19 进入、21 开始 B、25 才结束，A 停在 `pending`，零尝试、无编号；本次同顺序变为一次保存。原版 `after` 在 20 先结束、21 才另起活动处理提醒，A 也保存一次；本次不需要另起活动。没有重跑原版或据此追认现场原因。

## 来源、隔离与执行证据

唯一交付 `docs/team/reports/V240-verify.md`。固定检出 `62e40d4eb0b0eb81e2ea7ea6e738402cac6d7e1f`，前后状态为空，相对 `04c9a695` 仅新增 `docs/team/reports/P562-dev2.md`。`b0f91a54` 至固定版仅 `references/protocol.md` 及三个无关测试文件不同，相关扩展、脚本、测试驱动和两份规格相同。

- `git ls-tree -r` 对 `base.tree` 一致，清单路径、数量及逐文件 `git hash-object --stdin-paths` 对照 291 份，仅 `scripts/reply-capture.mjs` 从 `030ee3a1` 到 `b705243d`，`extension/team-reply.ts` 从 `ae214fdb` 到 `ed60a302`。三份 `git diff --no-index` 与 `capture.diff`、`observe.diff`、`plan.diff` 逐字节相同。相对 V236 成功清单 `730de98a…`，12 项系统及 Pi 依赖摘要相同，原 `inside.sh` 未变。原提醒到期、`followUp` 提交与观察未改；记录器调用原 `runReplyWriter`，沿用真实 `team reply post` 和 `scripts/replies.mjs:505–588`，不伪造回执。
- 运行前无 `out`，入口独占新建。清空继承环境，系统、包、技能和计划只读，输出只挂本次目录，独立进程和网络，私有 HOME、项目、终端地址和锁。`network.txt` 只有 `lo`；`driver.mjs` 和两份 `launch.txt` 对应离线 Pi、禁遥测、原 PM 扩展、回环受控响应和末位事件记录；未接入现用团队、真实模型或用户凭据。两组启动错误输出为空，`done` 均为 0，观察程序已停，回复扩展退出原因为 `session shutdown`。

```text
$ sha256sum "$D/inputs.sha256"
7263038fdbb07c996d92dfbb282c1f82a278770379a4f0cee0353dec5296ae46  <清单>
$ sha256sum --quiet -c "$D/inputs.sha256" && (cd "$D" && sha256sum --quiet -c skill.sha256)
21 项和 291 份文件，运行前后均无不符输出
$ bash "$D/plan/run.sh" 7263038fdbb07c996d92dfbb282c1f82a278770379a4f0cee0353dec5296ae46
team_bg_wait V240-pair: exit=0 after 12.9s（仅一次）
run.log 末行：remind-tool-real: pi=/opt/bin/pi
$ git diff --check && git diff --cached --check
无输出，退出 0
```

私有原件保留，以下为 SHA-256 前 16 位，按文件内容复核，不公开路径或会话身份。

| 组 | order | requests | 会话 | writer | 来源文件 | index.v1 | 提醒状态 |
|---|---|---|---|---|---|---|---|
| busy | efea4f3575fe33b4 | 584de62e45ff6fb8 | 74a8c46f04184722 | b929c3a63c093f0c | 3adf93d923968e27 | 4df0c83d07a04ef7 | 45d2f6dc94a25abc |
| tools | 95e02e213ccaf15b | 4db3a8fd90e3a532 | a42eff1ddfbdd1ec | 1610efa5b9b9c176 | b5641a83c33265a5 | f14a1c6d631d0cf3 | 03aa45a00a5399f0 |

## Final assessment

`change: -`，无生成的 verify 工作流，按两份现行规格和 D304 复核。完整性：授权两组均完成。正确性：两组各 3、4 次请求，无额外请求；三条合格来源各一次保存。连贯性：保留清理、真实投递、来源与单次尝试，**有意改变** `key-replies:257–268` 仅允许最后一条的规则。CRITICAL 0 · WARNING 1（现行规格不允许直接采用）· SUGGESTION 0。仅判实验可行，不是产品修复验收。按任务书未跑 `team review`、`ledger-ban` 或其他测试。

- 私有 `reply-capture.mjs:376–450,461–509` 在每轮绑定已完成条目，未取消的最终通知才核对分支及资格，先记录尝试再异步写入。两组结束位置均不是第一条；若持续续跑，第一条仍要等。两次调用先于两次返回，不能承诺编号总按答复顺序。
- 两组都有提醒，**没有单独验证无提醒的纯工具续跑**。未测取消、重试、重载、崩溃、分支切换、锁竞争或回执不明。结束前关联只在内存，取消或关联丢失不能靠旧 `pending` 补发；已尝试也不自动重来。不能把本次成功扩大为故障时必达。
- 建议 PM 先说明等待到活动结束的影响及旧规则差异，再决定是否另行提案；如需对无提醒场景作承诺，须另取该场景证据。本次不改产品、规格、真实待命或历史记录。
