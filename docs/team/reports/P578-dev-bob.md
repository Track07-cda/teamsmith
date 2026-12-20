# P578 · 修复确认消息时把未显示的新消息也标为已读

agent: dev-bob   status: DELIVERED（仅静态；报告纠正后待原验证者复验）   time: 2026-12-20 18:43 UTC
branch: `task/P578-ack-only-printed-inbox`   PR/MR: -

**结论：`team inbox` 的打印和 `--ack` 现在都基于同一次有界读取：先固定本次完整物理行上界，再只读取生效起点之后的区间；读取链同步检查返回值和实际完整行数。按静态代码路径，计数、取区间或正文打印失败会在该箱写入已读位置之前非零退出；初始就缺末尾换行的残尾不是短读，写入后的成功提示输出失败也不撤销确认。** 无参、指定收件人、`--all` 三个入口都按这一上界处理；确认位置永远是该次读取快照的物理总行数，不是过滤后的显示条数。普通查看只用外部工具跳过已读前缀，仅保存过滤后的未读部分；`--all` 直接从文件流式输出，不把整箱装入 Bash 变量。按任务书仅静态检查，未运行产品、测试、容器、终端控制，未读写真实收件箱或已读状态；报告纠正后交原验证者复验。

## Deliverables

| Path | What |
|---|---|
| `skills/teamsmith/scripts/lib/cmd-status.sh` | 收件读取与确认：去掉异步进程替换、失败回退为零的计数和整箱变量；共享生效起点、有界区间读取、过滤逻辑；确认只在该箱读取和正文打印成功后写入同一快照上界。 |
| `docs/team/reports/P578-dev-bob.md` | 本报告：结论、改动范围与依据、静态结果、未实测部分。 |

## 改动范围和依据

- **规格与退修依据**：`openspec/specs/notify-and-inbox/spec.md:607-616` 的 `Reading the inbox is explicit and reversible` 要求 `team inbox [<agent>] [--ack] [--all]` 打印未读行，并在 `--ack` 时只把这些行标为已读。首轮独立复核 `d17610cb`（`docs/team/reports/V253-verify.md` 最后 24 行）指出两处需修：`done < <(printf ...)` 异步传送只读到一部分时没有管道失败检查，仍可能整批确认；普通查看把整箱历史装入变量后逐行循环，`--all` 也从直接输出变成整箱驻留，并把起点归零、切片、筛选、计数重复写了一遍。18:33 任务书要求只改原文件与报告，消除上述路径。
- **有界读取，去掉异步部分读**：`team_inbox_raw_range`（`cmd-status.sh:61-67`）用同步管道 `sed -n "<start+1>,<total>p" | awk ...` 读取固定区间。末尾哨兵 `\001\002` 区分完整行与无换行残行：在保留末尾缺换行的 `sed` 下，先数到两行而实际只读到最后一行缺换行时，它会和哨兵拼成一条而不是单独的哨兵，`awk` 判非零退出；`awk` 同时核对完整物理行数等于 `total - start`。这是对读取链返回值和行数的静态核对，不是对同长度替换的检测，也未证明所有平台的 `sed` 都保留缺换行。没有进程替换、外部异步生产者或未检查的子进程；`sed`、`awk` 等读取失败都会由 `set -o pipefail` 传到 `team_cmd_inbox`。
- **不再依赖失败退为零的计数**：`team_inbox_total`（第 6-7 行）只在文件不存在时回 0；文件存在时 `wc -l` 失败不再被 `|| printf 0` 吞掉，而是非零退出。`team_inbox_new` 里原先重复计算起点、重置 `acked` 的死代码已删除（第 95-100 行），直接复用 `team_inbox_since`。
- **共用起点、区间和过滤逻辑**：`team_inbox_start`（第 51-57 行）是 `acked > total` 时归零的唯一实现，`team_inbox_raw_since`、`team_inbox_since`、`team_cmd_inbox` 共用；`team_inbox_raw_range` 是唯一的未读区间切片；`team_inbox_filter`（第 82-88 行）抽出原 `team_inbox_since` 的本席记录过滤循环，`team_inbox_since` 与 `team_cmd_inbox` 共用。`team_inbox_since` 接受可选的 `start total`（第 90-93 行），不传时与原调用方式一致；四处的旧调用方和流量定义未改。
- **普通查看不再载入已读历史**：`team_cmd_inbox` 先用 `team_inbox_total` 固定本次上界，再由 `team_inbox_start` 取生效起点，随后只调用 `team_inbox_since <agent> <start> <total>` 读取起点之后的区间并过滤（第 1321-1327 行）。已读前缀由 `sed` 的行范围跳过，Bash 只遍历未读部分；过滤后的未读行存入 `shown` 并用哨兵保住尾随换行，不再有 `snap` 整箱变量或 `idx++` 全历史循环。`--all` 走 `team_inbox_raw_since "$a" 0 "$total" | sed`（第 1319 行）直接流式输出，不驻留整箱变量。
- **确认与失败边界**：三个入口都在 `team_inbox_ack_set "$a" "$total"` 写入同一份上界（第 1329-1331 行）；确认发生在该箱正文打印之后。普通查看先取得过滤结果并统计 `shown` 行数，`n=0` 时继续沿用原有跳过确认行为。按静态代码路径，普通与 `--all` 的计数命令、取区间（含完整行数或标记不符）、标题或最终正文管道实际报错，都会在该箱写位置之前使命令非零退出；`--all` 可能已输出一部分正文，不能仅凭已见输出认定已确认。`team_inbox_ack_set` 的失败也没有被吞掉。最后成功提示 `team_ok`（第 1333 行）在写入之后，若仅这行输出失败不撤销确认；之前已成功确认的其它收件箱也不会因后续失败而回滚（既有逐箱行为）。
- **只读入口不继承确认路径的失败保证**：共享 `team_inbox_new` 在赋值后仍有格式化分支（第 97-99 行），`cmd-status.sh` 第 130、172 行的只读摘要仍用进程替换，面板 `cmd-watch.sh:1534` 仍有零值回退。读不全时这些只读入口可能显示部分数或零，不能据此认定无事；它们不按部分数写已读位置，本次不改只读界面，也不能把确认路径的失败传播推广到所有只读入口。
- **过滤记录、旧行数与重建**：普通模式仍用唯一的 `team_inbox_line_is_record` 判据过滤本席 auto 记录（第 82-88 行），标题的 `（新 N 条）` 只数过滤后的可见行，确认写的是物理行数 `total`；过滤行不会被误当成物理位置。基线失效规则保持 `acked > total` 时起点归零，因此文件重建得更短且包含可见新行时这些行仍会显示并按新快照总量确认。既有边界只记录不扩展：旧位置 2、重建后只有一条本席记录时，普通 `--ack` 因无可见项跳过确认，旧位置仍留在 2；之后追加到第 2 行的手工消息仍可能被旧位置遮住，这属于既有的空箱/纯记录边界，本次不改空箱写入规则或新增文件身份机制。
- **未改动**：未新增参数、状态文件、锁、后台机制、测试或额外守卫；未改收件人选择规则、通知/流量定义、`--detail` 只读分支、存储格式或其它命令；未改指引、P576/P577 或其他席位的文件。

## 静态结果

按任务书仅执行静态验收（在本人任务工作树 `task/P578-ack-only-printed-inbox`，提交 `711b31ac` 之后）：

```text
$ git diff --check
# 无输出，rc=0
$ git diff --cached --check
# 无输出，rc=0
$ bash -n skills/teamsmith/scripts/lib/cmd-status.sh
# 无输出，rc=0
```

- 代码提交：`711b31ac fix(P578): bound inbox reads and verify complete line counts before ack`（仅 `skills/teamsmith/scripts/lib/cmd-status.sh`，47 insertions / 39 deletions）。此前首轮提交 `ebc73cf6` 保留在分支历史中。
- 18:43 UTC 按 b49e84e0 末节和任务书 18:43 仅纠正报告中的对照预期与错误传播范围；产品代码与测试未改动。本轮报告修订后实际执行 `git diff --check`、`git diff --cached --check` 均 rc=0（见下方验证记录）。
- 报告提交前的固定账本禁止名扫描（在本任务工作树、本分支树上执行，输出省略本机根路径）：

  ```text
  $ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
  ledger-ban: root=… scope=published files=3570 hits=0 names=ok user=resolved
  $ echo $?
  0
  ```

## 未实测部分

- 按任务书仅静态限制，未运行产品命令、测试、容器、终端控制、模型、真实收件箱或已读状态；上面的正确性与失败路径是静态代码路径判断，未实跑。未测量耗时，不报告秒数或性能阈值。
- 待原验证者在独立副本复验的最小范围（作者未准备、未执行）：
  - V253 既有 `control` / `during` 时序对照：`control` 只有 P 一条，预期打印 P、确认到 1、复读无未读、`--all` **仅显示 P**（不是两条）；`during` 在 P 已完整输出、尚未写位置时追加 S 再继续，预期只打印并确认到 P（已读 1），随后未读列出 S，`--all` 显示 P 与 S 两条。另分别覆盖无参数、指定收件人、`--all --ack` 的同一追加边界；若输出形态影响暂停点，按实际输出取证，不以退出码单独判通过。以上为预期，作者未运行。
  - 初始残尾不是短读：若输入一开始就是 `P\nS` 且末尾无换行，`wc -l` 只认 1，普通与 `--all` 均只取 P 且不报错；旧 `--all` 直接 `sed` 会多显示残尾 S，新版不显示，S 未被确认，补齐换行后才成为第 2 条。此情况与“先数到 2 行、实际读取只剩 P 或第二条缺换行”的短读分别核。
  - 混合输入：本席记录夹手工行、PM 指针行、合并 `×N` 行、旧 `inbox_lines` 回退、较短重建后有可见新行；对照普通列表、`digest`、物理已读位置与 `--all`。既有 `tests/smoke.sh` 的收件箱段落可复用，不另建套件。
  - 故障隔离限定为：先数到两条完整行后实际读取只剩一条或第二条缺换行，以及标题成功但正文输出失败，覆盖普通与 `--all`；按静态代码路径，这些情况应以非零状态退出、该箱已读位置不变、正常复读仍可见。初始已有残尾另按上条预期，不拿它代替短读；若修订已消去中间异步生产者，不按原写法另造故障，改核实际读取链的返回值与行数校验。

## OpenSpec assessment

N/A — 本任务 `change: -`，只按现行 `openspec/specs/notify-and-inbox/spec.md:607-616` 的 `Reading the inbox is explicit and reversible` 修复实现缺陷，不新增、修改或归档规格、设计、任务工件；行为验证由后续非实施者独立完成。

## CRITICAL

None。

## WARNING

None。

## SUGGESTION

None。

## Final assessment

- Counts: CRITICAL 0 · WARNING 0 · SUGGESTION 0。
- Readiness: 修订后的静态范围已交付，待原验证者独立复验；在独立行为证据出现前，不宣称运行时行为已通过。
- Unverified applicable checks and reasons: 按任务书静态限制，未运行产品命令、测试、容器、终端控制、真实收件箱或已读状态；未运行 V253 `control` / `during` 对照、混合输入与故障注入；详见“未实测部分”。

## Verification evidence (must have actually been run)

```text
$ git diff --check && git diff --cached --check && echo rc=$?
rc=0
$ git diff --check && git diff --cached --check && bash -n skills/teamsmith/scripts/lib/cmd-status.sh && echo rc=$?
rc=0
$ git show --stat --oneline 711b31ac
711b31ac fix(P578): bound inbox reads and verify complete line counts before ack
 skills/teamsmith/scripts/lib/cmd-status.sh | 86 +++++++++++++++++++++++++++++-------------------------------
 1 file changed, 47 insertions(+), 39 deletions(-)
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=… scope=published files=3570 hits=0 names=ok user=resolved
$ echo $?
0
```

- Verdict: 静态检查通过；运行时行为 not run。
- Notes: 未验证运行时 `during` / `control` 对照、混合输入、故障注入或性能；这些留给原验证者。未改动任何测试、真实收件箱或已读状态。
- Ledger ban: 上面粘贴的是本任务工作树中报告提交前实际执行的固定验收行（本机根路径已省略），`hits=0`、`rc=0`。

## Flip evidence (required for defect-fix tasks)

按任务书仅静态，作者未运行，以下均为静态推断的预期而非实测。既有失败侧来自 `d17610cb` 复核：① 原 `done < <(printf ...)` 生产者只送出一条完整行时，读取循环遇到 EOF 结束，仍可能打印已收到的行并按快照总数确认；② 普通查看对 N 行已读历史逐行 `idx++`，`--all` 把整箱先放入变量。修复后的独立复验预期：`control` 的 `--all` 仅 P；`during` 只确认到打印的 P（已读 1），随后未读列出 S，`--all` 为 P 与 S 两条；反向变异（例如把 `team_inbox_raw_range` 的 `awk` 行数校验去掉，或把 `team_inbox_since` 改回整箱进程替换）应使对应的行数不符或异步截断对照失败。作者未运行这些对照或变异。

## Decisions and deviations

- 未偏离任务书和 18:33、18:43 要求：此前只改 `cmd-status.sh` 收件读取与确认相关段及本人报告；18:43 本轮只修订报告中的对照预期和错误传播范围，产品代码与测试未改；未新增参数、状态文件、锁、额外守卫、测试或其它文档。
- 在 `cmd-status.sh` 内收敛了共享辅助函数（`team_inbox_start`、`team_inbox_raw_range`、`team_inbox_filter`），并删除 `team_inbox_new` 中原先未被使用的重复起点计算；这是复用已有未读范围和过滤逻辑的最小收敛。
- 18:43 按 `b49e84e0` 末节修正报告：`control` 的 `--all` 仅 P；初始残尾与数到两行后的短读分开；正文打印失败与写入后的成功提示输出失败分开；只读入口的失败回退不混同确认路径。
- 报告中不保留本机目录结构，命令与输出仅保留相对路径及 `hits=`、`rc=` 等可核对字段。

## Suggested next steps

- PM 派原非实施验证者在独立副本复验修订后的收件读取段，按“未实测部分”列出的范围取证；本轮作者只改报告，未运行任何产品、测试或真实收件操作。
