# P569 · 区分验收排队环境变量和项目配置

agent: dev-bob   status: DELIVERED（静态范围）   time: 2026-12-18 UTC
branch: `task/P569-queue-env-docs`   PR/MR: -

**结论：已只修改 `references/config.md` 的 Acceptance queues 段，明确 TEAM_SMOKE_LOCK、TEAM_SMOKE_LOCK_WAIT、TEAM_SMOKE_NO_LOCK 是环境变量，不是可写项目配置键。** 三个名字全部保留，改为紧邻的 environment-only 指引所用的不带反引号体例；同时按 PM 对 `b575ef04` 的复核，在 `471652ec` 修正同段三处既有行为表述：同仓锁不受项目名、TMPDIR 或 `--dir` 影响，普通异仓验收与显式套件锁分开，套件自身的 no_lock 不绕过 review 的仓库排队。其余继承、兼容、超时和锁范围事实保留。未运行测试、产品命令或 V245 现场，后续仍需非作者独立补验。

## Deliverables

| Path | What |
|---|---|
| `skills/teamsmith/references/config.md` | 仅修订 Acceptance queues 段：段首明确三个名字只有环境变量身份、无 schema 行、不能作为项目配置写入；另按规格最小澄清三处同段既有行为表述。 |
| `docs/team/reports/P569-dev-bob.md` | 本报告，记录固定候选、失败归因、静态依据、修改边界和未验证项。 |

## 原因与事实依据

1. **V245 的实际失败是文档分类，不是缺少三个项目配置。** `docs/team/reviews/release-0.5.1.md:27` 记录固定候选完整检查的第 33 节子日志 `config-cli.log` 为 **330/1/0**；唯一失败是 completeness 将三个排队环境变量当作文档配置键。故意变异产生的红侧不计为额外产品故障。
2. **固定候选已核对。** `dee1e969080cb32ead5d0f06c66daaadffbe2311` 存在，树为 `c242ce2fb6ad4b316503c030ef90a507e8efc6ba`。从该候选到本任务基线，目标文档、`tests/config-cli.sh`、`cmd-config.sh` 和配置模板四者无差异，因此下面的静态阅读对应同一失败形状。
3. **检查器把反引号中的 `TEAM_…` 名字收集为文档配置键。** `tests/config-cli.sh:1373–1391` 的 `check_completeness` 从 `references/config.md` 提取 `` `TEAM_[A-Z0-9_]+ ``，再要求每个名字存在于 `team_config_schema`。旧段虽然标题写了 “no config keys”，三个名字仍逐一放在反引号中，所以标题不能改变提取结果。
4. **三个名字没有 schema 或模板定义，实际读取发生在运行环境。** 对 `cmd-config.sh` 与 `templates/config.sh.tmpl` 的定点 `rg` 无命中；实际读取点包括：
   - `scripts/lib/gate-lock.sh:75`：由 TEAM_SMOKE_LOCK 解析发布锁路径；
   - `scripts/lib/cmd-review.sh:1103–1116`：非空 TEAM_SMOKE_LOCK 请求显式套件锁，TEAM_SMOKE_LOCK_WAIT 提供等待上限；
   - `tests/smoke.sh:562–569,649–652`：读取等待上限、锁路径及 TEAM_SMOKE_NO_LOCK 的无锁选择。
   因此修复不是把它们注册成新配置，也不是删除文档中的名字。
5. **原段另有三处与现行规格直接矛盾，已在 PM 复核后最小澄清。** `verification#The hard timeout covers the gate run, not the queue` 与 `cmd-review.sh:1094–1160` 给出以下边界，V227 的合入版真实接入也分别观察到项目锁与套件锁：
   - 仓库锁由 Git 公共目录决定；同仓更换项目名、TMPDIR 或 `--dir` 仍共享它，只有另一份具有不同 Git 公共目录的独立仓库才不共享。
   - 不同仓库互不排队只限普通 review；入口收到相同的非空 TEAM_SMOKE_LOCK（包括继承值）时，仍会在各自仓库锁之外共同请求该套件锁。
   - TEAM_SMOKE_NO_LOCK 与 FAST 的 `no_lock=1` 分支位于 `tests/smoke.sh:649–657`，是套件自身行为，不能绕开 review 的仓库锁。review 不读取这两个开关；没有 `flock` 时由 review 另行打印并记录排队未启用（`cmd-review.sh:1147–1152,1699–1702`）。
   顶层等待默认 1800 秒、可因可用心跳延至 4 倍、超限为 FAIL 且门禁未运行而非 TIMEOUT，以及新旧发布路径兼容说明均保留。

## 修改范围

- 段标题改为 “Acceptance queues (environment variables, not config keys)”。
- 段首直接列出三个名字，并说明它们只有环境变量身份、无 schema 行、不属于可写项目配置面。
- 三个名字在该段不再使用反引号，体例与紧随其后的 environment-only temp-root 指引一致；名字本身一个不少。
- 同仓共享仓库锁的判据只写 Git 公共目录，不再把项目名、TMPDIR 或 `--dir` 错列为分锁条件。
- “不同仓库不互排”限定为普通 review，并写明相同非空 TEAM_SMOKE_LOCK 仍让不同仓库共用套件锁。
- `no_lock=1` 明确归属于套件自身；TEAM_SMOKE_NO_LOCK 与 FAST 不影响 review 的仓库排队，review 的无 `flock` 降级另写。
- `TEAM_SMOKE_FAST` 是现有 schema 的 `refuse` 行，不在三项失败中，原配置分类不变。
- 未修改测试、schema、模板、代码、其他指引、规格或项目配置；未把三个名字加入 `.pi/team/config.sh`。

## OpenSpec assessment

N/A — 本任务 `change: -`，仅使现有参考文档的分类与 `verification` 现行要求一致；未新增、修改或归档规格工件。

## CRITICAL

None。

## WARNING

None。

## SUGGESTION

None。

## Final assessment

- Counts: CRITICAL 0 · WARNING 0 · SUGGESTION 0。
- Readiness: 指定静态文档范围已交付，可由非作者独立补验；不据此宣称 `config-cli`、完整门禁或发布检查已经通过。
- Unverified applicable checks and reasons: 按任务书禁令，未运行 `config-cli`、smoke、OpenSpec validate、ledger-ban、产品命令、容器、终端或任何锁操作；未读取、修改或清理 V245 现场。三个名字不再进入文档配置键提取集合是静态结论，实际检查结果留给后续独立验证。

## Verification evidence (must have actually been run)

固定候选及四份相关文件同一性：

```text
$ git show --no-patch --format='%H%n%T%n%s' dee1e969
dee1e969080cb32ead5d0f06c66daaadffbe2311
c242ce2fb6ad4b316503c030ef90a507e8efc6ba
docs(P566): append the 0.5.1 wording update to the report [skip ci]
$ git diff --exit-code dee1e969..6219326 -- skills/teamsmith/references/config.md skills/teamsmith/tests/config-cli.sh skills/teamsmith/scripts/lib/cmd-config.sh skills/teamsmith/templates/config.sh.tmpl
# 无 diff 输出
diff_rc=0
```

schema 与模板边界（该段命令无输出）：

```text
$ rg -n 'TEAM_SMOKE_(LOCK|LOCK_WAIT|NO_LOCK)' skills/teamsmith/scripts/lib/cmd-config.sh skills/teamsmith/templates/config.sh.tmpl
# 无命中
```

修订后的静态提取对照：

```text
$ rg -n 'TEAM_SMOKE_(LOCK|LOCK_WAIT|NO_LOCK)' skills/teamsmith/references/config.md
359:**Acceptance queues (environment variables, not config keys).** TEAM_SMOKE_LOCK, TEAM_SMOKE_LOCK_WAIT and
360:TEAM_SMOKE_NO_LOCK are environment variables only and are deliberately **not** part of the config surface (no
366:TEAM_SMOKE_LOCK (nonempty, including inherited) still requests the published suite lock pair for that path in
369:`review`/`smoke` entries (including `TEAM_SMOKE_FAST=1`) no longer synthesize TEAM_SMOKE_LOCK for children.
370:TEAM_SMOKE_LOCK_WAIT (default 1800 s, 4× with a moving usable heartbeat) bounds the single top-level wait; a cap
372:TEAM_SMOKE_NO_LOCK=1, absent `flock` and fast mode still print and record the degraded `no_lock=1` window.
373:TEAM_SMOKE_NO_LOCK=1 and fast mode do not bypass review's repository queue. Without `flock`, review separately
379:without TEAM_SMOKE_LOCK only uses `<git-common-dir>/.teamsmith-review.lock` and passes no new value to children.
$ rg -n '`TEAM_SMOKE_(LOCK|LOCK_WAIT|NO_LOCK)' skills/teamsmith/references/config.md
backticked_queue_env_names=none
```

实现提交前的实际验收命令：

```text
$ git diff --check && git diff --cached --check && git status --short
 M skills/teamsmith/references/config.md
$ git add -- skills/teamsmith/references/config.md && git diff --cached --check && git diff --cached --stat
 skills/teamsmith/references/config.md | 22 ++++++++++++----------
 1 file changed, 12 insertions(+), 10 deletions(-)
$ git commit -m "docs(P569): distinguish queue environment variables" -m "Agent: dev-bob"
[task/P569-queue-env-docs b575ef04] docs(P569): distinguish queue environment variables
 1 file changed, 12 insertions(+), 10 deletions(-)
$ git diff --check && git add -- skills/teamsmith/references/config.md && git diff --cached --check && git diff --cached --stat
 skills/teamsmith/references/config.md | 24 ++++++++++++++----------
 1 file changed, 14 insertions(+), 10 deletions(-)
$ git commit -m "docs(P569): correct acceptance queue scope" -m "Agent: dev-bob"
[task/P569-queue-env-docs 471652ec] docs(P569): correct acceptance queue scope
 1 file changed, 14 insertions(+), 10 deletions(-)
```

- Verdict: 静态检查通过；行为测试 not run。
- Ledger ban: 未运行；任务书明确禁止测试，只允许静态阅读、`rg`、只读 Git 与两项 diff check。

## Flip evidence（静态前后对照，非测试重跑）

```text
# 前：V245 原始结论（release-0.5.1.md:27）
config-cli.log = 330/1/0
唯一 completeness 失败：TEAM_SMOKE_LOCK、TEAM_SMOKE_LOCK_WAIT、TEAM_SMOKE_NO_LOCK 被当作文档配置键

# 后：本分支文档仍保留三个名字，但不再以配置键提取形式出现
backticked_queue_env_names=none
```

没有把这组静态对照表述为 `config-cli` 已转绿；独立补验前的原始结果仍是 330/1/0。

## Decisions and deviations

无路径或验证范围偏差。采用与紧邻 environment-only 段落相同的纯文本名字体例，是为满足现有文档分类方式，不是删名绕过检查。初稿 `b575ef04` 后收到 PM 对同段三处事实的复核，按原任务“与当前规格直接矛盾时最小澄清”的要求追加 `471652ec`，未改产品或扩大检查范围。

## Suggested next steps

由 PM 安排非作者按后续任务书独立核对本次差异，并在获准环境中补验 `config-cli` 的真实结果；本任务不推送、不合并。

## 04:49 UTC 返修：真实 0.5.0 的双锁与导出兼容说明

**本轮结论：`9721a20c` 已纠正两处兼容说明。** 固定旧版正常取锁时就是发布锁与伴生锁双锁，持有记录写在伴生锁旁，并会主动导出解析后的 TEAM_SMOKE_LOCK；只持发布锁的是测试另造的兼容样本，不是旧版实现。新版保留入口收到的值，不为子调用合成 TEAM_SMOKE_LOCK；review 收到非空值才另外请求套件双锁，未收到时只取仓库锁。本段取代前次报告沿用旧兼容概括的结论。

### 前次错误

前次截至 `755e64d4` 的修订只核对了排队边界，没有独立打开固定旧版实现便保留了两句旧说明：一是“0.5.0 只取发布锁、在发布锁旁写记录”，二是“旧版与新版都不会传递或合成调用者未给的值”。前者把独立模拟样本当成旧版形状，后者漏掉旧版正常取锁后的导出及 FAST 的私有路径合成。本轮以真实 `1aa63294` 源码逐项纠正，未把该样本当成版本事实。

### 静态事实依据

| 证据 | 核对结果 |
|---|---|
| 旧版 `gate-lock.sh:74–96,147–163` | 默认发布路径可推导同目录伴生路径；`gate_lock_acquire_pair` 依次在 fd 8、fd 9 取发布锁和伴生锁。 |
| 旧版 `gate-lock.sh:296–303` | `gate_lock_write_holder <lock>` 写入 `<lock>.holder`；传入伴生锁时记录就在伴生锁旁。 |
| 旧版 `cmd-review.sh:1168,1209,1223` | review 取双锁，导出解析后的 TEAM_SMOKE_LOCK，并把持有记录写给伴生锁。 |
| 旧版 `smoke.sh:691,760,796` | smoke 取双锁、在伴生锁旁写持有记录，再导出 TEAM_SMOKE_LOCK 给子套件。 |
| 旧版 `smoke.sh:552–553,636–648,703–707` | FAST 在入口未给值时会合成并导出私有路径；FAST、NO_LOCK、无 `flock` 或建锁失败属于不取双锁的降级路径，因此文档用“正常取锁时”限定。 |
| 当前 `cmd-review.sh:1099–1105` 与 `smoke.sh:564–571` | 新 review 只在入口收到非空 TEAM_SMOKE_LOCK 时请求套件双锁；新 review/smoke 不合成该变量，smoke 的内部路径另走 `SMOKE_LOCK`。 |
| 当前 `smoke.sh:20155–20204` | 兼容样本先提取固定旧版，再独立用 `flock --close -x "$PUB"` 造只持发布锁的持有者；该持有者是夹具，不是旧版自身的取锁实现。 |

### 本轮修改范围

- `references/config.md`：只改 Acceptance queues 段末尾的兼容说明，保留三个环境变量的纯文本体例及第 33 节相关边界。
- `references/protocol.md`：只改 §9b-2 的 **Compatibility with published-side writers** 段，写清旧版双锁、伴生记录、主动导出、FAST 合成、新版传入/不传入的区别及样本角色。
- 未修改 P567 的性能说明、测试、产品代码、规格、配置或其他章节；未合并其他分支。

### 范围外只报

**WARNING（既有文档错述，未修改）：** `references/protocol.md:860–863` 仍写“同仓的 worktree/path alias 共用仓库锁，而另一项目名、另一 TMPDIR 或另一 `--dir` 不共用”。这与现行规格及本任务已修正的 `config.md` 相矛盾：同一 Git 公共目录下改变这些值仍共用仓库锁，只有不同 Git 公共目录的独立仓库才不共用。本轮只获准修改该文件的兼容段，因此留交 PM 另案处理。

本轮追加后的总计数：**CRITICAL 0 · WARNING 1（仅上述范围外既有文字） · SUGGESTION 0**。指定两处兼容段已交付；这不表示整个 §9b-2 的同类错述都已修完。

### 本轮实际验收

```text
$ git diff --check && git diff --cached --check && git status --short
 M skills/teamsmith/references/config.md
 M skills/teamsmith/references/protocol.md
$ rg -n -o 'lock only the published|know nothing about the companion|neither old nor new|another project name|independent published-only|separate fixture|normal locked run|synthesize and export' skills/teamsmith/references/config.md skills/teamsmith/references/protocol.md
skills/teamsmith/references/protocol.md:862:another project name
skills/teamsmith/references/protocol.md:889:normal locked run
skills/teamsmith/references/protocol.md:893:synthesize and export
skills/teamsmith/references/protocol.md:895:independent published-only
skills/teamsmith/references/config.md:375:normal locked run
skills/teamsmith/references/config.md:378:synthesize and export
$ rg -n '`TEAM_SMOKE_(LOCK|LOCK_WAIT|NO_LOCK)' skills/teamsmith/references/config.md
backticked_queue_env_names=none
$ git add -- skills/teamsmith/references/config.md skills/teamsmith/references/protocol.md && git diff --cached --check && git diff --cached --stat
 skills/teamsmith/references/config.md   | 15 +++++++++------
 skills/teamsmith/references/protocol.md | 27 ++++++++++++++-------------
 2 files changed, 23 insertions(+), 19 deletions(-)
$ git commit -m "docs(P569): correct legacy lock compatibility" -m "Agent: dev-bob"
[task/P569-queue-env-docs 9721a20c] docs(P569): correct legacy lock compatibility
 2 files changed, 23 insertions(+), 19 deletions(-)
```

- Verdict: 指定静态检查通过；范围外 WARNING 已单独保留，未混入本轮修改。
- Unverified: 仍按任务书未运行测试、产品命令、容器、终端、锁或清理，未触碰 V245 现场；实际行为测试留待非作者按后续授权补验。
- Ledger ban: 未运行，理由同前；本报告追加单独提交，不推送、不合并。

## 04:58 UTC 返修：仓库锁归属与旧记录角色识别

**本轮结论：`fc9f55a8` 已解决前次范围外 WARNING，并修正同节另一处旧记录判断。** `protocol.md` 现在明确仓库锁属于发起仓库的 Git 公共目录，项目名、TMPDIR 或被验 `--dir` 不改变同仓排队；旧记录缺少有效角色时并非一概不能证明套件持有，但也绝不是只凭记录即可复用。当前计数恢复为 **CRITICAL 0 · WARNING 0 · SUGGESTION 0**。

### 事实依据与修改

1. **仓库锁看发起仓库，不看被验目录。** `cmd-review.sh:1046–1055` 从 `TEAM_MAIN_ROOT` 解析 Git 公共目录并生成 `repo_lock_path`，明确不取 `--dir` 的仓库、不按 TMPDIR 或项目名选项目；规格 `verification` 第 134–140 行同样覆盖 worktree、被验 checkout、临时目录和项目名。Two resources 段已改为：同一发起仓库在这些变化下仍共用锁，只有不同 Git 公共目录的独立克隆不共用。显式或继承非空 TEAM_SMOKE_LOCK 另取套件锁的原文未改。
2. **有效角色优先，旧记录有回退分类。** `gate-lock.sh:510–517` 先接受有效的 `project|suite|perf`；没有有效角色时，`cmd=perf.sh` 或 `cmd=team perf…` 归为 perf，其余归为 suite。因此缺角色本身不排除旧套件记录，但该回退不能满足 fd 6 所需的 project 角色。Proved reuse 段已按此替换“缺角色一律不证明”的错句。
3. **记录只是必要条件之一。** `gate-lock.sh:520–532,624–683` 还要求活祖辈、相邻活记录与祖辈 pid/starttime 相符，以及描述符 `fdinfo` 中真实 `FLOCK`。fd 6 另核 `.teamsmith-review.lock` 基名，fd 6 与 fd 9 都要求记录 `lock_dev_ino` 精确等于已加锁描述符身份；fd 8 兼容路径要求请求中的发布路径当前身份等于描述符身份，允许相邻 suite 记录的 `lock_dev_ino` 缺失或为 `-`，但已填的不一致值仍拒绝。文档分别写出三种条件，没有再合成一条绝对规则。

本轮只修改上述两段中有事实错误的句子及本报告，未改 `config.md`、P567、产品、测试、规格或配置。

### 本轮实际验收

```text
$ rg -n -o 'initiating repository|different Git common directory|Without a valid role|fallback cannot satisfy|On fd 6|On fd 9|fd 8 compatibility|record without role|another project name' skills/teamsmith/references/protocol.md
861:initiating repository
863:different Git common directory
876:Without a valid role
878:fallback cannot satisfy
879:On fd 6
880:On fd 9
881:fd 8 compatibility
$ git diff --check && git diff --cached --check
# 无输出，rc=0
$ git add -- skills/teamsmith/references/protocol.md && git diff --cached --check && git diff --cached --stat
 skills/teamsmith/references/protocol.md | 26 +++++++++++++++++---------
 1 file changed, 17 insertions(+), 9 deletions(-)
$ git commit -m "docs(P569): correct repository lock and role proof rules" -m "Agent: dev-bob"
[task/P569-queue-env-docs fc9f55a8] docs(P569): correct repository lock and role proof rules
 1 file changed, 17 insertions(+), 9 deletions(-)
```

- Verdict: 指定静态检查通过；前次 WARNING 已在授权段落内解决，无新增范围外发现。
- Unverified: 仍仅静态，未运行测试、产品命令、容器、终端、锁或清理，未触碰 V245 现场。
- Ledger ban: 未运行，理由同前；本报告追加单独提交，不推送、不合并。
