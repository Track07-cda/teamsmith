---
id: V212
title: 用原看板和旧格式看板独立核对摘要计数
agent: verify
deps: A23
category: verify
phase: opsx-verify
change: -
specs: board-and-status#Delivered-but-unverified work is detected
deltas: -
branch: task/V212-digest-board-count-verify
---

# V212 · 两份看板各读一次，不跑巡检

实现者 dev3。本席未写 P520。先读 AGENTS、自己的线程和归属、P520 任务书与作者报告。PM 已固定独立干净检出 `/var/tmp/p520-review-a4a451a6.roFi3L`，候选 `a4a451a6a8fcdb93a05a2bdf9f393dc1f98518d6`，基线 `fce259e1`。相对基线只有作者报告、`cmd-status.sh` 的 [5] 和 `pulse-nudge-key.sh` 的一处既有断言。独立确认差异和实际文件，不凭实现者结论或仅比源码判通过。

在自己的工作树，用 `mktemp -d -p /var/tmp v212.XXXXXX` 留本轮现场；从外层正常项目身份进原生 review，锁/超时不改。以现有 V211 的 `.pi/team/state/evidence/P519/cold-pass/run.sh` 作环境隔离和快照参考，不执行含旧路径的脚本。runner 从干净环境传必要 PATH、私有 HOME/Git、私有 tmux socket 基址/会议目录、`TMPDIR=/var/tmp` 及实际 review 锁上下文，内部只用普通私有 Git 项目，不传真实的 TEAM 根、TMUX、Pi 环境或凭据。建立私有 tmux 用户目录但不启动服务器；从每个项目先核 `bash "$cli" paths` 确认根是自己的、`cli` 是固定候选的 `skills/teamsmith/scripts/team`。完整脚本、两次原始输出与真实退出值保留在证据根。

```bash
TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock \
 TEAM_GATES="bash $e/run.sh" bash skills/teamsmith/scripts/team review P520 \
   --dir /var/tmp/p520-review-a4a451a6.roFi3L --branch a4a451a6a8fcdb93a05a2bdf9f393dc1f98518d6
```

1. 核对主检出 `.pi/team/state/evidence/P520/baseline/SHA256SUMS`；从 `baseline/inputs/` 拷贝已验过的四个普通文件至空的私有项目，逐份比对；不复制主项目、旧队列或 .git。由该目录执行一次 `TEAM_PULSE_PENDING_BOARD=1 bash "$cli" digest`。旧 PASS 仅指以前只读行为，不给本次 [5] 背书：保留的 `baseline/original-digest.log` 实际写 `todo=9`。新输出应当待办计数 `todo 1`、可派行仅 P914，且 [5] 只有 `todo=1 wip=0 review=0 blocked=0 done=0` 和带原始时间的 P914 行；比较整段而非只找出现次数。撤销的 P913 不可派也无错误。用**已经留存**的旧/新输出核对这次修改的断言能区分二者，不再运行 CLI 造旧读数。
2. 另建普通私有项目，使用无更新时间列的旧格式看板；六种实际状态各一条，交错排列，未完成任务的非状态单元格中放字面 `done`。留一张任务表以外的表以辨别边界。用同一入口再执行一次摘要；[5] 五项各为 1，四个未完成任务的原行按表内顺序显示，已完成只计不列、已放弃不计不列，旧看板未迁移。
3. 两次各自比较读取前后项目配置、看板、任务、通知和队列等的目录/内容（缺失也记录；不在项目根写日志），并核无新消息。只跑这两个独立项目各一次；不跑 `watch`、`--observers`、全段、整套、过往辅助任务或真实项目的 digest。前提失败或行为不符如实保留原件，不自行重试。

只允许原生工具写主检出的 `docs/team/reviews/P520.md`、`docs/team/reviews/P520-verify.log`；本人报告 `docs/team/reports/V212-verify.md` 在自己分支提交，有 V212 和 `Agent: verify`。报告先写两个可核对的结论、实跑指令、退出值、原件和未覆盖面。不改产品、规格、看板、Pulse 或项目设置，不推送、不合并。合并后只按 PM 固定的新 SHA 定点核对，不重复以上两个样本。

## 候选通过；现在只核对合并版文件

候选报告 `b7020dd68e390df549f78df4e738dd92c3a6e8b4` 已接受，两份实测原件已保存在项目私有 `.pi/team/state/evidence/P520/candidate/`，22 项 SHA-256 校验通过。合并 SHA `6fd46814b21d27b1487fc5266bef5c9295a7b32e`，PM 固定干净检出 `/var/tmp/p520-merged-6fd46814.tMal8e`。同一验证者、原分支和会话，从本人工作树用同一原生锁执行一次 `team review P520 --dir /var/tmp/p520-merged-6fd46814.tMal8e --branch 6fd46814b21d27b1487fc5266bef5c9295a7b32e`。

runner 只做三件事：确认候选和合并两个固定 SHA、工作树无未跟踪或忽略产物；比对 `skills/teamsmith` Git 树和两份已验文件（`scripts/lib/cmd-status.sh`、`tests/pulse-nudge-key.sh`）的实际字节；核对留存的候选原生 PASS、两份读前后快照和哈希清单。可对这两份脚本做语法检查，不再运行 digest、巡检或测试段。若不同，列差异即止，不扩大范围。不处理旧格式样本的 [1] 和 [3] 附带发现。留本轮脚本、原始输出与退出值；中央两份候选原件已保存，本轮可按原路径生成新的原生记录。补到原报告并提交，等待 PM 收存；不得改产品或主检出。

### 第一次合并核对失败已保存；只补读没读到的原件

`6ae9c5d07d27` 的正式 FAIL 和脚本已保存于 `.pi/team/state/evidence/P520/merged-first/`，5 项 SHA-256 已核。该轮已经确认两个检出干净、整棵技能树和两份实测文件完全相同、两份脚本语法通过、22 个候选证据文件哈希相符。别重复这些步骤。没有读完的原因是脚本把 Git 短提交号写死成 8 位，实际原生报告用 9 位。另核原件：旧看板快照只记录项目内的 `legacy/project/.pi/team/state/notify.log`，没有单独的相对名 `notify.log`；不要按后者要求旧看板。

授权同一验证者只对漏读的原件补一次原生记录：两个完整 SHA 分别使用本任务书给定值，候选原生记录核完整分支 SHA、候选短号是该 SHA 的前缀、执行者和 PASS；再读两份候选样本的原退出值、前后快照、看板预期/实际结果，以及样本专属的看板外通知、state、outbox、inbox 缺失行（通知只按各样本实际记录的项目下命名）。保留上述原 FAIL，补读和原 PASS/失败前已完成的文件比对合起来才构成合并版证据。保留现有复验入口、固定检出和原生锁；不启动摘要、巡检或任何产品命令，不重复第一次已经成功的文件/语法检查，不重新运行当时的脚本。不核查 P522。将实际补读输出和退出值另存，补本人报告并提交。
