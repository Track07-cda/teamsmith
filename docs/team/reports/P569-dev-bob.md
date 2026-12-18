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
