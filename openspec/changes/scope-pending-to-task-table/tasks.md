# Tasks

## 1. 共用任务表读取

- [x] 1.1 在 `common.sh` 拆出 `label_task` 已有的认表和起止判断，用选中表头的布局及行替换 `team_board_counts_direct` 的全文件扫列；把范围内的行接入已有看板缓存，保留旧读者。完成以 2.1 的摘要、面板待办直读/缓存对照和原 `[5]` 输出为准。
- [x] 1.2 改 `pulse-actions.sh` 的 `team_pulse_actions`，用范围内的行读编号、状态和业务列，保留已有判重、终态和核对复验结果的路径。完成以 2.1 的真任务派单建议、实际巡检提醒和真缺说明为准。不改 `cmd-watch.sh` 的恢复条件。

## 2. 在两处现有验收替换输入与断言

- [x] 2.1 复用 `bash skills/teamsmith/tests/pulse-nudge-key.sh --observers` 的 `pk_mode_observers`。在以下位置替换输入或断言，不加模式或测试段，保留现有四条未读、两份报告、一条阻塞、延后投递、容量、待命、坏来源和恢复后不重发的检查。

  - `:425–436`（清理旧行至 `tick-action.log`）：保留 P913 真实说明、坏后台来源时不派单、来源恢复后首拍确实生成 P913 提醒，不用诊断替代提醒。
  - `:442–459`（原 `pk_observer_state` 比对，先于 `ack.log`）：完成原四条未读检查后暂改临时看板，使用确实没有 `ID` 的换序六列表头 `编号 / 状态 / Agent / 分支 / 依赖 / 任务`，不设更新时间列。P913 是唯一真 `todo`，恢复临时测试行 P912 为真 `blocked`，另表 P915 的 `todo` 落在同一状态格。先用候选 `digest` 和 `__panel-data --block pending`、开关 `1` 查到 `todo=1`、`blocked=1`、`inbox=4`，摘要明确建议派 P913、无 P915 事项或诊断。这一版**不查旧 `[5]`**。随后只换表头的 `编号` 为 `ID`，在同一份带 ID 输入上执行下列计数对照；从这里起用带 ID 布局核对旧 `[5]`。对照完成后恢复 P912 为 `dropped`，沿用原 `inbox --ack` 和 `zero.log` 对 `todo 1`、P913 派单建议的检查，P915 仍不得成为事项或诊断。
  - **带 ID 的计数对照**：同一份看板、说明、私有 PM、未读四条通知及状态，开关 `TEAM_PULSE_PENDING_BOARD=1/0` 各比缓存默认（不设 `TEAM_SCAN_CACHE`）和 `TEAM_SCAN_CACHE=0`。在 `pk_in` 清理继承环境之后传开关，实际调用 `pk_in "$R" env "TEAM_PULSE_PENDING_BOARD=$pending" [TEAM_SCAN_CACHE=0] bash "$cli" digest` 及同一入口的 `__panel-data --block pending`（方括号处只在直读时传）。两命令每次都须 `rc=0`。两种缓存下，开关为 `1` 时旧版 `todo=2`、候选 `todo=1`，两版都明确派 P913，旧版误报 P915 缺说明、候选不报；开关为 `0` 时两版 `todo=0` 且都不建议派 P913。两版在开关两侧均保留 `blocked=1`、`inbox=4`，其余计数为零。比较 `[1]` 的待办正文与面板 `text`、数值和 `total`：`未读通知 4 · todo N · blocked 1 · 需 PM 处理`（`N=2/1`，总数 `7/6`），关闭时省略 `todo`，总数 `5`；不以读数相等代替精确值。候选的正式脚本继续只跑候选；旧版仅在 2.3 的独立对照里用同一现场读取。
  - `:461–472`（`digest-failed-source.log` / `tick-failed-source.log`）：维持原 P913 坏简报。在带 ID 的看板加入 P914 真行和在目标任务表**之前**的同编号表外行，以非管道行分开。P914 的说明、owner、分支和依赖与真行相符，P912 置为 `closed` 作为前置；表外行用 `blocked`、另一责任人、无关分支和未满足的依赖。先用 `pk_ready_cli digest`（开关 `1`）确认 `todo=2`（P913/P914）、有 P914 派单；临时在真表内复制 P914 的 `todo` 行，用同一命令确认 `todo=3`、有 `P914: More than one task row` 且无 P914 派单。复原单一真行后才跑原来的失败来源巡检拍；摘要和本拍新增 `watchdog.log` 仍报 P913 真缺说明、不报 P915 或 P914 表外重复/字段不一致。摘要、这一拍新增的唯一 `nudges.log` 记录与 `[pulse]` 正文均须有 P914 派单，实际提醒只点名 P914。保留恢复来源后不重发的原断言，不增巡检拍。
  - `:474–487`（撤回后的原无 Outbox 读取）：带 ID 布局的 `[5]` 仍只列 P914 真行、计 `todo=1`，期望行用固定文本或范围内的唯一行，不从整份文件取同编号。复用这一只读时段临时换两份板文：拆成两个候选表头（例如 `ID / Task / Owner / Ref / Notes / Phase` 和 `ID / Item / Owner / Ref / Notes / Status`，后者下面放 P915、末格为 `todo`）与有效六列任务表头加分隔行但无任务。用 `digest` / `__panel-data --block pending`、开关 `1`，两版型均 `rc=0`、四态为零且无派单；只有拆开的表头在事项来源有 `Cannot read task rows`。复原夹具再进入原待命检查。缺看板仍不产生事项，坏看板另引用现有 27-b `smoke.sh:14800–14816` 的待办降级 `—` / pending 退出 `1`，不拿坏任务说明或坏后台来源代替，也不加跑 27-b。
  - **只读证据**：沿用 `:442–446` 的 `pk_observer_state` 比对，给每种输入（包含旧版对照、真重复、无 Outbox 的读取）记录读前后看板、通知和状态的字节、修改时间及文件/目录集合；临时换板、确认未读或执行巡检全在比对之外。保留「无 Outbox 仍无 Outbox」。换布局需改输入时只写现有私有夹具的板文，不改看板写入口或新增测试模式。

- [x] 2.2 复用 `bash skills/teamsmith/tests/smoke.sh --select 11b </dev/null` 的私有 PM 恢复 ②/④。`smoke.sh:7030–7042` 的 ② 保存并临时替换夹具看板：任务表空，只有另一张表的两行在状态格有 `todo` / `blocked`；保留清空未读，排除其他真实待办。在使用替换输入前沿用 ③ 的私有项目路径/会话/socket 检查，不碰在用的 PM。用 `TEAM_PULSE_PENDING_BOARD=1` 在同一场景检查 `pulse status` 和 `watch --once`，复用已有容量日志、时间戳、`无待办`、无 `已拉起`、假 PM 参数记录不增长的断言，并确认 PM 仍在空闲 shell；恢复夹具看板再进入 ③。`smoke.sh:7082–7096` 的 ④ 保留真实未读通知让同一私有假 PM 进程启动的对照、参数记录或活进程、启动计数和通知原件，不改受保护启动或配额。③ 原有真任务提醒也不改。

- [ ] 2.3 独立验收执行 2.1 和 2.2 两条命令。旧版固定在 P523 起点 `305166b7f381aaa07f8fa747aac33b6ee44e5df1`；候选固定在 PM 交给验收的准确提交。在 2.1 带 ID 的读取时段，由验收者在同一私有夹具现有临时根内，从候选检出执行 `git archive <旧提交> skills/teamsmith/scripts | tar -x -C "$O/old-cli"`（先在夹具内创建此解包目录），临时以 `$O/old-cli/skills/teamsmith/scripts/team` 替换 `pk_in` 实际调用的 CLI 路径，候选则用 `$SKILL_DIR/scripts/team`。只换读取程序，不换 `$R`、HOME、私有 shim 或状态，不切分支、不另起旧夹具、不把取旧提交写成常驻测试依赖。两个 `scripts/team` 分别从自身目录加载实现；不能从旧目录执行新版脚本、也不能用旧测试自己的输入顶替。保存两个实际 SHA、同一带 ID 看板的摘要值、调用环境、退出值、`[1]`、面板 pending、P913 派单和读前读后比对结果。

  并列引用 P520 留存旧样本的 `[1] todo 2`、`[3]` 多报 P977、`[5] todo=1`，但把这份历史输出、R2 的实际新旧读取对照以及候选的两种巡检证明分开。旧样本不证明同号误压或误启动；候选用 P914 实际生成的提醒和 11b 私有 PM 的启动记录/进程证明各自的结果，不加旧版巡检拍，不将未运行的旧恢复写成实测。不加整套检查、面板视觉验收、性能判分或产品入口。

## Workflow follow-up

- 独立验收与合并后的 Pulse 重启见 `design.md` 的部署步骤。
