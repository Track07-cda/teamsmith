# P545 · 让不同项目独立验收并保留同仓和大型测试排队

agent: dev-bob   status: DONE   time: 2026-12-16 (UTC)
branch: `task/P545-project-review-queue-implementation`   PR/MR: -

## Deliverables

| Path | What |
|---|---|
| `skills/teamsmith/scripts/lib/gate-lock.sh` | 新增项目验收锁 P(A)（`<git-common-dir>/.teamsmith-review.lock`，fd 6）、角色/身份/真实 FLOCK 描述符的祖先证明（`gate_lock_ancestor_managed_locks`、`gate_lock_prove_ancestor_locked`、fdinfo 检查）、记录追加 `role=project\|suite\|perf`、本次运行拒绝回执（fd 7 状态目录、`not-refused` 预建、原子发布、读取）。 |
| `skills/teamsmith/scripts/lib/cmd-review.sh` | 门禁前按发起方 `TEAM_MAIN_ROOT` 的 Git 公共目录取 P(A)；显式非空 `TEAM_SMOKE_LOCK` 才请求 M 锁对并双锁轮询（每轮先 P 后 M，部分取得即释放，单一等待计时）；同锁祖先复用/它锁子树只试一次并具名拒绝；不再向子调用合成 `TEAM_SMOKE_LOCK`；fd 7 拒绝状态在 timeout 返回后、最终判定前读取，拒绝→`FAIL`/CLI 非零/无可合并清单（真 TIMEOUT 优先并另记拒绝）；运行后分别复核 P/M 失锁；记录按资源分别记账；入场检查冲突/读取故障显式区分（返回码 1/2 捕获，不受 `set -e` 提前退出影响），门禁未执行写入正式 FAIL 记录。 |
| `skills/teamsmith/tests/smoke.sh` | smoke 锁入口移除 FAST 合成 `TEAM_SMOKE_LOCK`/冒充持锁；祖辈证明改用角色+身份+真实持锁 fd；受管子树缺资源只试一次、忙即点名 `内层验收未进入` 并 exit 2，同时写祖先 review 拒绝状态；私有现场辅助（flip `--scene-*`）；§10/34/34b/34d/36⑤ 的顶层等待样本改由私有现场窗口运行，并新增同仓/跨仓、显式双锁让出 P、双向嵌套无互等、吞错/详情发布失败/无拒绝对照、项目锁被删换等断言；引用性能角色不作为套件证明的对照；V227 二轮后 0b 反向请求/顺序记录只截获真正 `skill-load.mjs` 调用，§34① 旧标记断言删除改真实进入顺序，§34d 门禁私有路径与 A2 发起修正。 |
| `skills/teamsmith/tests/flip-p310-lock.sh` | 增加私有 tmux 现场入口 `--scene-start/--scene-wait/--scene-kill/--scene-run`（现场核对套接字归属、窗口进程真实祖先链不含外层持锁者/外层 review、记录 pane pid/start/祖先/锁路径与退出证据，无私有 socket 时 exit 3 记缺覆盖）；默认三腿在外层有受管持锁者/外层 review 时自动放回私有现场重跑；红侧回退改为覆盖角色证明函数。 |
| `skills/teamsmith/tests/section-paths.tsv` | §34/34b/34d/36 模式补入 `flip-p310-lock.sh`（34d 另补 `cmd-review.sh`），§36 行说明 §36⑤ 已移到私有现场入口。 |
| `skills/teamsmith/references/protocol.md` | §9b-2 增加两种资源身份、角色/fd 证明与复用规则、只试一次嵌套拒绝、拒绝回执与判定规则。 |
| `skills/teamsmith/references/config.md` | §4 环境变量后补充验收排队说明（无新配置键；`TEAM_SMOKE_LOCK`/`TEAM_SMOKE_LOCK_WAIT`/`SMOKE_LOCK`/`TEAM_SMOKE_FAST` 语义）。 |
| `openspec/changes/scope-review-queue-by-project/tasks.md` | 勾选 1.1–2.4；3.1 保持未勾（独立验证另派）。 |

## OpenSpec assessment

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | partial | 1.1–2.4 的代码与测试文件已写入；3.1 独立验证未执行（按任务书禁止运行行为测试）。 |
| Correctness | not run | 只做静态检查（见下）；新增场景测试未运行，无法声称行为已通过。 |
| Coherence | static only | 与 P538 方案 / V224 复审方向一致：按 Git 公共目录分队列、显式 `TEAM_SMOKE_LOCK` 仍请求 M、同锁证明复用、另一把只试一次、拒绝回执使外层不能假通过。 |

## CRITICAL

- 行为测试一个都没有运行（任务书明确禁止：smoke/flip/review/安装/tmux/共享锁及任何 tests 行为脚本均未执行）。V227 静态审阅的 R1–R4 与 WARNING 已按原件在测试中修正，但所有新断言与迁移后的旧断言在独立验证前仍是未证实状态；独立验证者必须按任务 3.1 在隔离仓跑真实嵌套/顺序检查，若失败按缺陷返修。

## WARNING

- 新增场景与兼容对照依赖私有 tmux socket 和真实 tmux 环境；无私有 socket 时 `p545_scene_run` 会以退出码 3 / 条件 SKIP 记缺覆盖，不回落用户会话或同一持锁父链。独立验证必须在有 tmux 的隔离环境执行；不能把本轮静态检查当作行为已通过。
- 2.2 的定点发布失败用 PATH 里的 `mv` shim 拦截 `*.refusal`（仅在私有夹具路径生效，不加入产品开关）；若实现改动原子发布文件名规则需同步核对这个 shim。2.3 的 v0.5.0 兼容现场从固定提交 `1aa63294752f93c1c65d4f5b228ea5ee2a8ab903` 用 `git archive` 提取到私有目录，不依赖当前分支的旧文件。

## SUGGESTION

- 独立验证者在私有克隆里优先跑改过的入口：`bash skills/teamsmith/tests/flip-p310-lock.sh`（三条腿 + 自动私有现场），以及非 FAST 的 `bash skills/teamsmith/tests/smoke.sh --select 10,34,34b,34d` 与 `TEAM_META=1 bash skills/teamsmith/tests/smoke.sh --select 36`（§36⑤ 为二阶）。判断“实际进场”：看命令/段体写入的 marker 文件是否存在、日志是否有 `项目验收锁正被持有`/`门禁锁正被持有`/`内层验收未进入`/`排队等满上限`，以及 review 记录里的 `判定:`、`ran=`、`queued=`、`验收未完成`/`未能保存内层拒绝详情`；现场窗口的 `<rcfile>.out`、`<infofile>`（`status=finished`、`pane_pid`、`pane_ancestry`、`exit_rc`）可用于核对本轮窗口退出证据与独立祖先链。
- 私有现场入口用法：`bash skills/teamsmith/tests/flip-p310-lock.sh --scene-run <name> <workdir> <rcfile> <infofile> [<timeout>] -- <cmd…>`（同步，输出命令 stdout/rc）；异步用 `--scene-start ...` + `--scene-wait <infofile> <rcfile> [<timeout>]` + `--scene-kill <infofile>`；`<rcfile>.out` 是命令输出，info 文件记录会话/窗口/pane/祖先链/退出证据。

## Final assessment

- Counts: CRITICAL 1 · WARNING 2 · SUGGESTION 0（V227 二轮静态返修后仍需重新固定候选并独立验证）。
- Readiness: 静态交付完成，行为未验证，不可据此声称可归档；等待独立验证（3.1）与 PM 复验。
- Unverified applicable checks and reasons: 全部行为测试（smoke/flip/review/嵌套与顺序场景）未运行 —— 任务书本轮仅允许静态命令与 OpenSpec 读取；`ledger-ban.sh` 属于 tests 脚本，按同一禁令未运行；3.1 独立候选与合入链验证未执行（另派）。

## Verification evidence (must have actually been run)

```
$ bash -n skills/teamsmith/scripts/lib/gate-lock.sh
bash -n OK skills/teamsmith/scripts/lib/gate-lock.sh
$ bash -n skills/teamsmith/scripts/lib/cmd-review.sh
bash -n OK skills/teamsmith/scripts/lib/cmd-review.sh
$ bash -n skills/teamsmith/tests/smoke.sh
bash -n OK skills/teamsmith/tests/smoke.sh
$ bash -n skills/teamsmith/tests/flip-p310-lock.sh
bash -n OK skills/teamsmith/tests/flip-p310-lock.sh

$ git diff --check "$(git merge-base HEAD main)" HEAD
rc=0

$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate scope-review-queue-by-project --type change --strict --no-interactive
Change 'scope-review-queue-by-project' is valid
rc=0
```

- Verdict: static pass / behavioral not run
- Notes: 本轮没有启动任何套件、flip、review、安装、部署或真实模型；不占/不试取/不删除共享锁。OpenSpec 读取执行了 `status --change scope-review-queue-by-project --json` 与 `instructions apply --change scope-review-queue-by-project --json`（在实现开始前）。
- Ledger ban: 未运行（任务书禁止运行任何 tests/ 脚本；`ledger-ban.sh` 在 tests/ 下）。报告本身不含真实用户名/其他项目名/绝对家目录/凭据。
- Static helper check: `git diff --check` 覆盖 `94f4a531…HEAD`；提交见 `git log --oneline`（d446593a、521fa8a6、648ef60a、322322ed + 本报告提交）。

## Flip evidence (required for defect-fix tasks)

N/A —— 本任务是实现任务，不是缺陷修复；刻意破坏的翻转证据由独立验证者按任务 3.1 在隔离环境执行（本轮禁止运行 flip/tests）。

## 本轮修订（2026-12-16 UTC）

- **2.2 补齐（原有现场替换）**：`P545_SW` 现场改为外层 `team review` 先写开始（`outer.enter`）→ 门禁壳调用真实脚本 `inner.sh`（像当前入口一样清空所有 `TEAM_REVIEW_*`、锁环境并切换 `TMPDIR`，且吞掉非零）→ 再经真实 `team review` 入口从内层触发拒绝（B 的项目锁由活持有者持有）；核对拒绝回执经祖先 fd 7 仍可追溯、外层 CLI 非零/FAIL/无可合并清单且记录保留 `ran` 与退出 0；定点 `mv` shim 只让具名详情原子发布失败（模拟 ENOSPC），父目录可读、预建状态正常更新；父壳吞非零仍 FAIL 且写明无法保存详情；同任务同退出码无拒绝对照通过；真硬超时且内层已拒绝仍 `TIMEOUT` 并另记拒绝。
- **2.3 补齐（原有现场复用）**：新增同一私有默认机器锁上两次真实非 FAST `--select 0b` 受限套件的排队/不重叠对照；新增固定 `v0.5.0^{commit}` 原件（`git archive` 提取）与只拿发布侧旧写入者的新旧入口顺序对照（旧 review/旧 smoke 在同一发布侧锁上排队并点名旧写入者，新 review 不请求发布侧，新 smoke 仍兼容排队），实际命令进入与日志为证，不用旧记录代替。
- **产品与文档清理**：`cmd-review.sh` 拒绝详情合并改为可读多行（不再用 `tr` 做中文分号单字节替换），并把新增吞错改为具名故障/正常处理注释（状态目录、fd 7、清理、锁身份读取等）；`gate-lock.sh`、`flip-p310-lock.sh`、`smoke.sh` 新增路径同样写明预计故障/正常处理；`protocol.md` 与 `config.md` 补记 v0.5.0 兼容文件范围与新旧传值说明（不改配置）。
- **日期更正**：上一版报告日期写成了 2026-11-05，实际本轮 UTC 日期是 2026-12-16；报告已更正。以上均为“写完/静态检查”状态，行为仍待独立复验（仅修改了文件，未运行任何行为测试）。

## V227 静态返修（2026-12-16 UTC，R1–R4 + WARNING）

本轮只改 `skills/teamsmith/tests/smoke.sh`（本任务测试文件），未改产品、未新增独立测试段或复制现场；`openspec/changes/scope-review-queue-by-project/tasks.md` 的 1.1–2.4 仍为勾选（测试补齐后对应仍成立），3.1 保持未勾。以下均为写完/静态检查状态，行为未运行。

- **R1（同仓等待的实际启动点与 B 完成时持有者）**：`P545①`（`11.sh`）为 A2 安装私有 `timeout` 包装器垫片与目标命令标记，等待期间只记录队列行、`a2.queued` 与实际 `a2.order`/`a2.ran` 是否存在；放行前 `a2.pre=waiting-only`（timeout 包装器与目标均未启动），放行后断言 `a2.order` 依次只有 `timeout`、`target` 且 `a2.ran=a2`。B 完成时另写 `b.holders` 并断言 `a1_alive=yes m_alive=yes a1_entered=yes holder_same=yes`（A1 的 P(A) 持有记录 pid 仍活且未被覆盖、机器锁持有者仍活）。对应断言：34 P545①（`a2.order` 顺序、`a2.pre`、`b.holders`）。
- **R2（真实外层 review 与非 FAST 受限套件、双方已持有才相互请求）**：重写 `P545③` 同一现场，不再用 sourcing 锁库的 holder 脚本冒充外层：外层为真实原生 `team review T1.1` 持 P(A)（门禁脚本 `gate_p.sh` 写 `review.enter/ready` 并等信号），外层为真实非 FAST `smoke.sh --select 0b` 持私有默认 M（`node` 垫片在 0b 段体写 `suite.body.enter/ready` 并等信号）。驱动只有在两份持有记录均为 `role=project`/`role=suite` 且 pid 仍活时才写 `holders.info` 并同时触发两条请求：外层 review 门禁内再起非 FAST `smoke.sh --select 0b` 请求 M（内层退出码 2、段体不进入、拒绝详情经 fd 7 写入外层 review）；外层套件 0b 段体内起真实 `team review` 请求 P(A)（内层退出码 1、目标门禁命令不进入、点明 `资源=project`）。两个内层请求都返回并写 `returned.info`（原持有者仍活、持有记录未变）后才释放；随后断言外层 review CLI rc=1/FAIL/gate incomplete/拒绝详情点名为 `entry=smoke resource=suite`/`cmd=smoke.sh`/`退出码：0`/`ran=Ns`，外层套件 rc=0 且 0b 真执行（`suite.outer.log` 有 section 0b、`skill-load`、`== 选段结果 ==`），最后对象空闲时同一入口执行一次（`free.rc=0`、`free.enter=free`）。不再用等待耗尽推进。
- **R3（性能角色结果文件）**：`P545⑤` 脚本改为 `SKILL="$1"; LOCK="$2"; OUT="$3"`，两项结果写到第三参数 `$P34D/p545-perf.out`；并断言结果不出现在持锁文件 `p545-perf.lock`。
- **R4（退出码真实值及原因）**：新增全局夹具 `p545_rc`（缺失→`missing`、空→`empty`、非数字→`invalid:<值>`），所有 P545 结果断言改用精确期望：失败外层/内层 review=1、拒绝内层 suite=2、成功=0；逐条补原因与目标未进入断言（`nested-*.enter` 不存在、日志点名 `资源=project`/`cmd=holder-B`/`内层验收未进入`；超时路径 `nested-timeout.enter` 不存在且记录 `TIMEOUT` + `另记内层拒绝`；34d P545⑤ 第二工作树 rc=1、原 review rc=1 且门禁正常走完 `a1.gateend`）。
- **WARNING（两个 pid 不证明不重叠）**：`P545⑥` 不再以持有者 pid 个数判断；为两套真实 `smoke.sh --select 0b` 加 `node` 垫片，按同一私有现场记录每套 0b 段体实际的 `enter`/`exit` 顺序到 `pair/order.tsv`，由 `pair/order.check` 判定两块顺序连续且互不交叠，并断言两套各自 `enter`/`exit` 都存在、日志有 `0b · skill 可被 pi 解析器加载`、`skill-load` 与 `== 选段结果 ==`。

未验证范围（不变）：本轮仅运行 `bash -n`（四个脚本）、`git diff --check`、OpenSpec 严格校验；所有行为测试、smoke、flip、review、容器、tmux、共享锁操作均未运行，V227 返修后的行为仍待非实现者独立复验；R1–R4 与 WARNING 的断言在实跑前不构成通过证据。

## V227 二轮静态返修（2026-12-16 UTC）

本节修正上一节 R2/R3/WARNING 的实现与其余阻塞项，并记录产品入口 `set -e` 提前退出的修复。`gate-lock.sh`/`cmd-review.sh` 的产品修复单独提交 `90e0c089`；测试与报告另提交。所有条目仍只到“写完/静态检查”，未运行任何行为验证。

### 产品入口：冲突/读取故障与 `set -e`

- **路径与改动**：`scripts/lib/gate-lock.sh` 的 `gate_lock_entry_conflict <comp> <mine> <me> <chain>` 现显式返回 `0`=干净、`1`=已知互斥冲突（另一个活着的 top 登记记着不同 `dev:ino`）、`2`=读取故障（参数缺失、持有者记录不是普通文件、记录不可读）。`scripts/lib/cmd-review.sh` 在项目锁 P(A)（`gate_lock_entry_conflict "$repo_lock_path" "$p_dev_ino" "$$" "$entry_chain"`）与显式机器锁 M（`gate_lock_entry_conflict "$lock_comp" "$lock_dev_ino" "$$" "$entry_chain"`）两处都用 `pe_msg="$(...)" || pe_rc=$?` / `me_msg="$(...)" || me_rc=$?` 捕获，不再让 `set -e` 在普通赋值处提前退出。
- **谁写、谁读、先后**：`cmd-review.sh` 先取锁、写/核对自己的持有记录；入场检查前读活登记；`rc=1` 时置 `lock_broken`（`lock_broken_kind=conflict`），`rc=2` 时置读取故障（`lock_broken_kind=read`），两者都置 `gate_rc=2`、**不运行门禁**；随后进入正常记录路径，写 `reviews/<id>.md`：判定 `FAIL`、抬头 `gate mutex broken`、`- 门禁：**mutexbroken（入场检查未通过，门禁没有运行）** —— <点名/故障>。运行期间锁被破坏（`gate_did_run=1`）仍走运行后复核，记录 `互斥在运行期间被破坏`，不误报“门禁没有运行”。外层 `gates_out` 对冲突写“互斥已断”，对读取故障写“入场检查读取故障”，两者都含 **门禁没有运行**。读取方是 `team review` 调用者与后续复验/摘要（读取记录中的 FAIL、`gate mutex broken`、`门禁没有运行`、点名详情）。
- **同类调用清点**：全仓 `gate_lock_entry_conflict` 调用只有 `cmd-review.sh` 两处（P/M）与 `tests/smoke.sh` 顶层锁入口一处；`smoke.sh` 也已改为 `SMOKE_ENTRY_MSG="$(...)" || SMOKE_ENTRY_RC=$?`，`rc=1` 输出原“互斥已断/本套没有运行”并 exit 2，`rc=2` 输出“入场检查读取故障/本套没有运行”并 exit 2，不再只看输出非空。其余 `gate_lock_*` 取数调用在 `cmd-review.sh` 均已有 `||` 或只在条件判断中；本产品改动未新增配置键。

### 各测试路径的实际参数、写入者、读取者与先后

- **§10 `flip-p310-lock.sh` 自动现场**：外层有受管持锁者/外层 review 时，自动目录 `P545_AUTO_DIR="$(mktemp -d "${TMPDIR:-/var/tmp}/.p545-auto.XXXXXX")"`，子现场命令写 `$P545_AUTO_DIR/rc`（wrapper 先写 `.tmp` 再 `mv -f`）和 `.out`。**读者/先后**：`p545_scene_wait_core "$P545_AUTO_INFO" "$P545_AUTO_RC" 600` 等 rc 文件出现 → 先读 `$P545_AUTO_RC` 到 `P545_AUTO_CHILD_RC`（缺失/空/非数字按 1）→ 再 `p545_scene_kill_core`/`rm -rf "$P545_AUTO_DIR"` → `exit "$P545_AUTO_CHILD_RC"`。修复了原先先删目录再由 `cat`/`pipefail` 强制返回 1 导致 §10 绿腿也失败的问题。
- **§34①（原固定 3 秒/`SMOKE_LOCK_WRAPPED` 断言已删除）**：原 §34① 块整块删除，由下方 `34①` 真实进入顺序场景取代（同一段 34 内，避免重复现场）。私有现场 `p545_scene_run "p545-11"` 调 `11.sh A2 B TEAM ROOT SKILL`：`A=P34R`，`A2=$P545D/a2`（A 的 linked worktree，创建后复制 `$P34R/.pi/team` 到 `$A2/.pi/team` 供配置发现；报告写 A/A2），`B=$P545D/b`（克隆 A 后 init 并提交 init 产物与 T1.1 报告），`TD1=$ROOT/tmp-shared`（A1/B/机器持有者共用），`TD2=$ROOT/tmp-a2`（仅 A2）。机器持有者 `flock --close -x "$TD1/teamsmith-smoke.lock"` 写 `$ROOT/mready`；A1 从 A 发起 `team review T1.1 --dir "$A" --branch main`，门禁 `a1-gate.sh` 写 `$ROOT/a1.entered`，持有 P(A) 记录 `$A/.git/.teamsmith-review.lock.holder`（role=project）；A2 从 A2 发起 `team review T2.2 --dir "$A2" --branch main`，PATH 前置 `a2shim/timeout` 写 `$ROOT/a2.order`（仅第一次进入 timeout 写 `timeout`），门禁写 `target` 与 `$ROOT/a2.ran`；B 从 B 发起 `team review T1.1 --dir "$B" --branch main`，门禁写 `$ROOT/b.ran`；驱动写 `$ROOT/b.holders`（A1 持有者 pid 活、P(A) 持有记录未变、机器持有者活、A1 entered），`$ROOT/a2.pre`（放行前只有等待行，`a2.order`/`a2.ran` 不存在），读取方断言逐项核对：`b.rc=0`、`a2.early=not-early`、`a2.queued=yes`、`a2.log` 有 `项目验收锁正被持有` 与 `cmd=team review T1.1`、放行后 `a2.order` 首三行 `timeout/target/`、`a2.rc=0`、A2 记录有项目验收锁/`ran=`/PASS 且无 `门禁锁：`、A1 记录仍在。
- **§34 P545③ 嵌套（R2 重做）**：私有现场 `p545_scene_run "p545-nested"` 调 `drive.sh A TEAM ROOT SKILL REALJS`（`A=P34R`，`ROOT=$P545_N`）。外层 review 写 `review.enter`/`review.ready`，其门禁 `gate_p.sh` 在收到 `review.go` 后才调用内层 `smoke.sh --select 0b`（`TMPDIR=$ROOT/tmpM`、`TEAM_SMOKE_LOCK_WAIT=20`、PATH 前置 `inner-shim`，无 `TEAM_SMOKE_LOCK`）；外层非 FAST 套件 `smoke.sh --select 0b`（`TMPDIR=$ROOT/tmpM`，PATH 前置 `outer-shim`，`P545_PAIR_TAG` 无关）由顶层锁写 `$ROOT/tmpM/.teamsmith-smoke.lock.machine.holder`（role=suite）。`outer-shim/node` 只在 `$1` 匹配 `*/tests/skill-load.mjs` 时截获（其他 `node -e` 探测/辅助调用原样 `exec REAL`）：第一次真正 skill-load 调用写 `suite.body.enter=skill-load-enter`、`suite.ready`，等 `suite.go` 后从 `$P545_A` 发起内层 `team review T1.1 --dir "$P545_A" --branch main`（`TMPDIR=$ROOT/tmpMP`，`TEAM_GATES="printf 'mp\n' > $ROOT/m_to_p.enter"`，`TEAM_REVIEW_TIMEOUT=20`，清空身份/锁环境）；写 `m_to_p.rc`、`m_to_p.done` 后等 `suite.release`，再 `exec REAL` 继续真正 skill-load；后续其他技能 skill-load 原样透传。`inner-shim/node` 也只在 `*/tests/skill-load.mjs` 写 `inner_suite.body`，其余透传。驱动读 `$P*.holder` 到 `review.holder`/`suite.holder`，核 `role=project`/`role=suite` 且 pid 活着才写 `holders.info`（`held=yes`）并发 `review.go`/`suite.go`；未就绪则写 `driver.error=holders-not-ready` 并 `exit 2`（**不发 go**）。两个内层请求写 `p_to_m.done`/`m_to_p.done` 后驱动核原持有者仍活、持有记录未变写 `returned.info`，才写 `review.release`/`suite.release`；随后跑一次空闲 `free` review（`TEAM_GATES="printf free > $ROOT/free.enter"`）。断言读取 `holders.info`、`returned.info`、`p_to_m.rc=2` 且段体标记不存在、`m_to_p.rc=1` 且目标 marker 不存在、`rec-outer.md`（FAIL/gate incomplete/拒绝详情/退出码 0/ran/无可合并清单）、`suite.outer.log` 含 `0b · skill 可被 pi 解析器加载` 与 `skill-load teamsmith：✓ pi 解析器加载成功`/`teamsmith-init`/`handover` 三行真实成功（不是预检或 SKIP）、`p_to_m.log` 不含成功行、`free.rc=0`、`free.enter=free`、`rec-outer`/空闲记录核对。`suite.outer` 真正进入 0b 的 skill-load 才触发反向请求，`skill-load.mjs` 的解析成功由日志原句证明。
- **§34④ 拒绝详情匹配**：`gate_lock_refusal_record` 写 `entry=review\tresource=project\tholder=<gate_lock_describe 描述>\treason=...\tpid=...\tstart=...` 到祖先 review fd 7 的 `refused.*.refusal`；`gate_lock_state_read` 读出 `refused<TAB>n` + 行；`cmd-review.sh` 第 1565 行把制表符替换为空格后写入记录。`34 P545④` 不再固定 `holder=cmd=holder-B`，改为同一行正则 `entry=review[[:space:]]+resource=project[[:space:]]+holder=[^[:space:]]*cmd=holder-B`，并反向断言记录不含 `holder=cmd=holder-B`（持有者描述字段顺序不被假设）。
- **§34 P545⑤ 性能角色（R3 重做）**：脚本 `p545-perf.sh SKILL_DIR "$P34D/p545-perf.lock" "$P34D/p545-perf.out"` 由 `p545_scene_run "p545-perf"` 在独立现场启动（不在外层非 FAST 套件进程树内）；脚本自己 `gate_lock_acquire_pair "$LOCK"` 持私有 fd 8/9、写伴生锁旁 holder `role=perf`，读 `gate_lock_ancestor_managed_locks` 与 `gate_lock_prove_ancestor_locked "$LOCK" suite`，只把 `not-proved`/`not-suite` 写入 `$P545_PF_OUT`；断言结果文件只有这两项、`$P545_PF_LOCK` 不含结果文本。独立现场避免了外层套件 fd 9/`role=suite` 进入祖先链造成假 `leaked`。
- **§34 P545⑥ 两次受限套件（WARNING 重做）**：`compat.sh` 的 `pair-shim/node` 只对 `$1` 匹配 `*/tests/skill-load.mjs` 的调用记录 `$ROOT/pair/order.tsv` 的 `enter<TAB>tag`/`exit<TAB>tag`（其他 `node -e` 透传不记录）；`tag` 来自环境 `P545_PAIR_TAG=s1|s2`。两套真实 `smoke.sh --select 0b` 从 `$PAIR` 以 `TMPDIR=$PAIR/tmp` 发起，私有默认机器锁 `$PAIR/tmp/teamsmith-smoke.lock` + 伴生锁 `$PAIR/tmp/.teamsmith-smoke.lock.machine` 由 `PH` 先持并写 `.holder`；两套先各自出现排队行，释放后 `s1`/`s2` 依次跑完并写 `s1.rc`/`s2.rc`。`awk` 读者检查顺序：必须 enter/exit 严格交替、当前 tag 未退出时不得切换 tag、同一 tag 一旦离开不得再次出现（每个 tag 可有多次连续 skill-load 调用，但整体块不交叠）、两个 tag 各至少一次 enter 且 enter=exit；断言 `order.check=ok`、`s1/s2` 日志有 `0b · skill 可被 pi 解析器加载`、`skill-load teamsmith：✓ pi 解析器加载成功`、`skill-load handover：✓ pi 解析器加载成功`、`== 选段结果 ==`，并保留固定 `v0.5.0` 原件与只拿发布侧旧写入者的新旧入口顺序断言。
- **§34d P545⑤ 项目锁被删换**：`drive.sh A A2 TEAM ROOT P` 的 `ROOT=$P545_R`，`A=$P287R/repo`，`A2=$P545_R/a2`（其 `.pi/team` 与 `docs/team/reports` 从主项目复制），`P="$P287R/repo/.git/.teamsmith-review.lock"`；`gate.sh` 改为 `ROOT="$1"`，`TEAM_GATES="bash $ROOT/gate.sh $ROOT"`，所有 `a1.entered`/`a1.gateend` 只写 `$P545_R` 内；A1 从 A 发起写 P(A) holder，驱动复制 `$P/holder` 到 `holder.before`，unlink+重建 P；A2 改为 **`cd "$A2"`** 并从 A2 发起 `team review T7 --dir "$A2" --branch main`，写 `a2.rc`/`a2.state`/`holder.state`，立即复制 `$A/docs/team/reviews/T7.md` 到 `rec-a2-conflict.md`；再放行 A1，wait 后复制 `rec-after.md`。断言 A2 CLI rc=1、目标门禁 marker 不存在、点名两个身份、holder 未被覆盖、**A2 正式记录存在且 FAIL/gate mutex broken/门禁没有运行/项目验收锁入场检查/点名另一个身份/无“已读 diff”**（验证 `set -e` 修复）、原 review 私有目录 `a1.entered`+`a1.gateend` 都在、原 review rc=1/FAIL/互斥在运行期间被破坏/ran 记账；另直接以 `set -euo pipefail` 调 `gate_lock_entry_conflict "" "" "$$" ""` 断言返回码 2 且输出含“读取故障”。

### 仍未验证 / 静态边界

- 本节所有改动只做了 `bash -n`（`gate-lock.sh`、`cmd-review.sh`、`smoke.sh`、`flip-p310-lock.sh`）、`git diff --check` 和 OpenSpec 严格校验；未运行 smoke/flip/review、任何测试脚本、tmux/私有现场、容器或共享锁操作。
- 仍未证实的点：§10 自动现场真实退出码；§34① 新进入顺序（含 A2 配置发现）；R2 三技能真实 `skill-load.mjs` 解析成功与双向拒绝；§34④ 同记录匹配；R3 独立现场性能角色；§34d 冲突正式记录与读取故障路径；两次受限套件顺序检查。任何一条需由独立验证者按任务 3.1 在隔离环境实跑，失败按实际失败点返修；本报告不把静态检查当行为通过。
## V227 三轮静态返修（2026-12-16 UTC）

本轮只改两份运行库（`scripts/lib/cmd-review.sh`、`scripts/lib/gate-lock.sh`）、`tests/smoke.sh` 原有断言/夹具路径与报告；未新增重复样本，未改其他文件。仍只做静态检查，行为待独立验证。

- **闸门计时按“命令是否实际启动 + 真实排队用时”记账（`cmd-review.sh`）**：写入方：`queue_started` 在取锁前记录；排队循环每次阻塞/命中上限时更新 `queued_elapsed`（含 `lock_cap_hit=1` 的分支，此前只在未超限分支赋值）、无排队/已由祖辈持有/一次性取得/内层拒绝/角色冲突等未排队路径置 `queued_elapsed=0`；`gate_did_run=1` 只在门禁命令真正启动后设置，紧随其后的 `gate_elapsed` 记录实际用时。读取方：记录“闸门计时”块按 `gate_did_run` 与 `gates_marker` 分别输出：① 外层已启动但内层拒绝/详情丢失（`gates_marker=incomplete`，`gate_did_run=1`）→ `queued=<真实 q_acc> ran=<真实 r_acc>`，判定仍为 FAIL（`gate incomplete`），不再写成 `queued=0s ran=未跑`；② 真超时（`gate_did_run=1`，`verdict=TIMEOUT`，含另记内层拒绝）→ `queued=<真实> ran=<真实>` 并保留“超时证据：ran=… 包装器退出码…”；③ 排队超限（`queuecap`，命令未启动）→ `queued=<超限时真实值> ran=未跑（持锁者未释放）`；④ 入场冲突/读取故障/内层拒绝/状态目录失败（`gate_did_run=0`）→ `queued=<0 或真实排队用时> ran=未跑（门禁没有运行）`，不再落到 `ran=?s`；⑤ 祖先已持有 → `queued=0s ran=<真实>`；无 flock 的 `noqueue` 按是否实际启动分别给 `ran=<真实>` 或 `ran=未跑`。`mutexbroken` 记录行仍按 `gate_did_run` 区分“入场未跑”与“运行期间被破坏、已运行不可信”。
- **记录读取保留完整 `cmd=` 并兼容旧格式（`gate-lock.sh`）**：写入方 `gate_lock_record_write` 以制表符分隔字段（`cmd=team review T1.1` 含空格）；读取方 `gate_lock_record_get` 先判首行是否含制表符：含制表符按制表符整字段读取（值内空格保留），不含制表符（P287 前 `<ISO> pid=… cmd=…` 空格格式）退回原逐词读取。`gate_lock_describe_one`/`gate_lock_describe`/`gate_lock_describe_pair`/`gate_lock_patience*`、`gate_lock_entry_conflict`、`gate_lock_record_live` 均经该函数读取；`cmd-review.sh` 的排队等待行使用 `queue_holder`（`cmd=team review T1.1` 完整出现），`gate_lock_refusal_record` 仍按既有约定把空白替换为下划线写入拒绝详情。`smoke.sh:19400` 的 `cmd=team review T1.1` 断言保持原样，未放宽到只认 `team`；旧空格记录由新版 `gate_lock_record_get` 同样可读。
- **0b 进入标记去重（`smoke.sh`）**：`outer-shim/node` 只在 `*/tests/skill-load.mjs` 入口写 `suite.body.enter=skill-load-enter`；已删除旧的 `.body-enter` 断言，只保留读取该值 `skill-load-enter` 的一条断言（同一文件同一写入值不再要求两个相反值）。解析成功断言仍为 `skill-load teamsmith：✓ pi 解析器加载成功`、`skill-load teamsmith-init：✓ pi 解析器加载成功`、`skill-load handover：✓ pi 解析器加载成功`，与 `tests/skill-load.mjs:66` 原句一致。
- **跨仓对照 B 改为同名独立仓（`smoke.sh`）**：`A=$P34R` 为 `$P34D/repo`（末级目录名 `repo`）；`B` 改为 `$P545D/b/repo`（先 `mkdir -p "$P545D/b"` 再 clone），末级目录名同为 `repo`，父目录与 Git 公共目录各自独立。`P545_B` 变量供 `34①`/`P545④`/`P545⑥` 使用，所有断言仍经变量读取；按名称排队的错误实现不能通过该跨仓并行样本。
- **同类路径核对**：全仓 `gate_lock_record_get` 的调用点均走同一新解析；`gate_lock_entry_conflict` 的调用点仍只有 `cmd-review.sh` 的 P/M 两处与 `smoke.sh` 顶层一处；记录写入方只有 `gate_lock_record_write`/`gate_lock_write_holder`/`gate_lock_register_run`；未修改锁协议、未增配置键、未增加测试段。

### 仍未验证

- 本轮只有 `bash -n`（`gate-lock.sh`、`cmd-review.sh`、`smoke.sh`）、`git diff --check` 与 OpenSpec 严格校验通过；未运行 smoke/flip/review、任何测试脚本、容器、tmux 或共享锁操作。三轮四项修正的真实计时行、等待行完整 `cmd=`、0b 成功原句、同名 B 跨仓并行均待独立验证者按任务 3.1 实跑确认；静态完成不构成行为通过。
## 实测失败查因与修正（2026-12-16 UTC，只读证据）

只读本轮证据 `/run/host/var/tmp/p545-private.ZAEhLm/evidence/four.log` 与 `t/teamsmith-smoke-r-6b2691c8.G7aQYJ/p34/` 下对应文件；未改证据、未接触运行中进程、未运行测试。确认的失败与修正如下：

- **0c 静态陷阱（产品 `gate-lock.sh`）**：`four.log` 与 `p545-double/fast.log`、`p545-nested/suite.outer.log` 均点名 `gate_lock_state_dir_identity_ok(): [ -n "$now" ] && [ "$now" = "$start" ]`——函数最后一条是 `&&` 链，`0c` 判红；而 `--select 0b` 的受限子运行会带上 `0c` 检查，所以 `34 P545②` 的 FAST 子运行 rc=1、`P545③` 外层非 FAST 套件 rc=1、`P545⑥` 两套受限套件 rc=1/1 都由同一函数结尾触发。已将该函数改为显式 `if ...; then return 0; fi; return 1`，行为保持原判据（读不到 starttime 或不等都返回 1）。
- **smokeonly.ran 读写不一致（`smoke.sh`）**：证据 `p545-double/smokeonly.log` 显示门禁命令确实执行并写入 `sm.ran`（内容 `sm`），但断言读取 `$P545_S/smokeonly.ran`，因此报缺失。已将门禁命令改为写 `$ROOT/smokeonly.ran`，断言保持原读取路径与 `sm` 内容检查，未放宽判据。
- **p545-swallow 内层未真正到达拒绝（`smoke.sh` 夹具）**：证据 `p545-swallow/nested-no.log` 已真实走到项目锁拒绝，但紧随其后的 `nested-yes.log` 与 `nested-timeout.log` 都停在 checkout 前置：`checkout 有 1 处未提交改动 … ?? docs/team/reviews/T1.1.md`。原因是 `nested-no` 的 review 在 B 树写入未跟踪复验记录，而 `drive.sh` 只在开头清理一次 B；于是 `outer2`（nodetail）未触发内层拒绝而假 PASS（rc=0/PASS/无详情），`outer4`（timeout）也未写入内层拒绝详情（缺 `另记内层拒绝` 与具名文本），`nested-yes/timeout` 均未发生拒绝。修正：`run_outer` 在每轮外层 review 前都执行 `git -C "$B" reset -q --hard HEAD && git -C "$B" clean -q -fdx`，让每轮内层 review 都从已提交的干净 B 树出发，真正到达锁拒绝；断言原样保留，未改弱、未删除。`outer1`（refused）与 `outer2` 的详情发布失败分支、`outer4` 的超时另记分支按预期路径执行后，原判定与记录断言应分别生效。

静态边界（不变）：本轮只做 `bash -n`、`git diff --check`、OpenSpec 严格校验与静态读源码/证据；未运行任何 smoke、flip、review、容器、tmux 或共享锁操作。以上三项修正的真实效果仍待独立验证重跑确认；证据目录只读，未改动。

## 同一证据后续失败查因与修正（2026-12-16 UTC，只读证据）

继续只读 `/run/host/var/tmp/p545-private.ZAEhLm/evidence/four.log` 及对应 `p281-orphan2/`、`p338/`、`p287-id/` 原件；未改证据、未接触运行中进程、未运行测试。`four.log` 的全部 ✗ 行归因如下：

- **0c 及连带（已由 `f75fed13` 修复）**：`four.log` 的 `0c` 点名 `gate_lock_state_dir_identity_ok()` 函数结尾 `&&` 链；同一原因连带 `34 P545②` FAST 子运行 rc=1、`34 P545③` 外层非 FAST 套件 rc=1、`34 P545⑥` 两套受限套件 rc=1/1，以及 `34d` 全部四个 shadow 失败。核对 `p287-id/{del-shadow,swap-shadow-rm,swap-shadow-mv,entry-shadow}.log`：每个 shadow 都实际跑到了结果行且其余断言全绿，唯一 ✗ 是 `0c`（`✓68 ✗1` / `✓23 ✗1`），所以 `34d①/②/③` 的 shadow rc 期望 0 实际 1 **全部是原 0c 连带**，无需再改 34d 判据或夹具。
- **34b⑪(b) 等登记的 `ancestor=` 期望写错（`smoke.sh`）**：`p281-orphan2/out.log` 显示真实嵌套运行已在 0.1s 级登记并打印「祖辈 pid=623 持有 `/e/t/teamsmith-smoke.lock`；实际锁对象 fd=9 → 登记 `/e/t/.teamsmith-smoke.lock.machine.runs/106576.run`」，记录描述中同时存在 `kind=top pid=623 … 已跑 182s` 与 `kind=nested pid=106576 …`。实际持锁人是选段父子形状中的外层持锁进程 pid=623（`SMOKE_LOCK_HOLDER_PID`），当前选段副本进程是 `$$`（810）；测试却一直 `grep ancestor=$$`（810），所以 300s 等不到。已改为期望 `SMOKE_LOCK_HOLDER_PID`（仅当 `SMOKE_LOCK_TOP_CHILD=1` 且非空；否则退回 `$$`），断言仍要求该记录自述 `kind=nested`。
- **34b⑭ p338 三个样本被祖辈机器锁立即拒绝（`smoke.sh`）**：`p338/live.log`、`stale.log`、`none.log` 原文均为「全量门禁互斥：子树持有另一把受管锁，缺的 `…/p338/lock` 只试一次（不排队）」并「内层验收未进入：机器门禁锁正被持有（kind=top pid=… cmd=p338-holder … role=suite）」；新版 smoke 对「子树已持有另一把受管锁」按设计只试一次不排队，所以没走到等待/心跳耐心路径。**更正前文推断**：验证容器是 pid=1 私有进程环境，外层原生 review 在容器外，不能凭日志推定容器内祖先是外层 review 或它持有项目验收锁 P(A)；容器内实际可见的祖辈受管锁是本套 smoke 自己持有的机器锁（日志中 `kind=top`/`role=suite` 的机器持锁者即本套运行）。已复用同版本已有隔离路径 `p545_scene_run`（窗口进程真实祖先链经现场核对不含外层持锁者/外层 review；与 `p66_run`、`p281_waiter` 同形）来起三个 waiter；waiter 命令、私有锁 `$P338_LOCK`、`TEAM_SMOKE_LOCK_WAIT`、`SMOKE_LOCK_SELFTEST_CHILD`、日志路径与全部断言均保持原样，未放宽判据。这样它们成为真正顶层运行：live 在活心跳下越过 W 拿到锁（rc=0，输出排队行/心跳仍在动/上限 4×=8s/自检出口），stale 等满 2s 报排队超限+`cmd=p338-holder`+心跳已停（rc=2），none 报没有可用心跳（rc=2）。

### 所有实际失败清单（完整运行 09:03:47 UTC 结束：578 通过、34 失败 = 1+12+10+11）

- 四段失败数：`0c` 1 条 + `34` 12 条 + `34b` 10 条 + `34d` 11 条 = 34（此前报告只列 27 条，漏了 `34d` 后七项；已按完整 `four.log` 逐项补齐）。`34d` 11 条为：4 条 shadow rc（①/② rm/mv/③，0c 连带）、④ 第一套/第二套正常退出 rc=1（0c 连带）、⑤b 只删发布路径退出 rc=1（0c 连带）、⑥ 正常嵌套退出 rc=1（0c 连带）、⑥ 身份对 fd-ok rc=1（0c 连带）、⑥ 记录身份比对（`P287P_WANT` 读取 bug）、⑥ fd-bad 找不到「排队超限」（容器内本套 smoke 机器锁记录作为祖辈导致内层立即拒绝；原 hold.sh 样本整体移入独立现场后复用原顶层覆盖）。

静态边界（不变）：本轮仅修改 `skills/teamsmith/tests/smoke.sh` 与报告；只做 `bash -n`、`git diff --check`、OpenSpec 严格校验与只读查源/证据；未运行测试、review、容器、tmux 或共享锁操作。以上修正的行为仍待独立复验确认。

## 34d 后七项补查与修正（2026-12-16 UTC，只读证据）

逐项只读 `four.log` 第 621、622、642、648、657、660 行与最后 fd-bad 项，并对照 `p287-id/` 原件：

- **34d ④ clean-1/clean-2、⑤b pub、⑥ pair、⑥ fd-ok 的退出码 1（共 5 条，加上上文 4 条 shadow 共 9 条 0c 连带）**：`clean-1.log`、`clean-2.log` 均只显示 `0c` ✗1（`✓23 ✗1`），`pub.log`、`pair.log` 只显示 `0c` ✗1（`✓68 ✗1`），`fd-ok.log` 只显示 `0c` ✗1（`✓23 ✗1`）；这些子套件其余断言全绿。由 `f75fed13` 修复 0c 后应恢复 rc=0，无需改这些夹具或判据。
- **34d ⑥ 记录身份比对（`smoke.sh`）**：`p287-id/pair-holder.txt` 为制表符字段记录：`… lock_dev_ino=32:443958280	role=suite`。原 `sed -n 's/.*lock_dev_ino=//p'` 把同一行末尾的 `role=suite` 一并读进来，得到 `32:443958280	role=suite`，与路径 stat 的 `32:443958280` 不等。已改为用记录读取器 `gate_lock_record_get "$P287D/pair-holder.txt" lock_dev_ino` 按字段取完整身份值再与 `stat -c '%d:%i'` 比对，保留原断言语义。
- **34d ⑥ fd-bad（`smoke.sh`，收敛为原样本复用，不另造样本）**：`fd-bad.log` 原文为「全量门禁互斥：子树持有另一把受管锁，缺的 …/teamsmith-smoke.lock 只试一次（不排队）」+「内层验收未进入：机器门禁锁正被持有（持有者未知）→ 本套没有运行」。根因是容器内本套 smoke 自己持有的机器锁（`role=suite`）有真实匹配记录，作为可见祖辈被 `gate_lock_ancestor_managed_locks` 识别；`hold.sh` 明确不写记录，单凭握锁 fd 不触发内层规则。已把**原同一份 `hold.sh` 与子运行整体**移入已有 `p545_scene_run` 独立现场，让 `hold.sh` 仍是真实父进程/持锁者（不写记录）而外层 smoke 机器锁不在祖先链上；原断言保持：身份错（声明 `9999:9999`）→ rc=2、`排队超限`、`没有运行`、无 `== #`（套件未进入）。未保留另造的 `p287d_fd_bad_top`/兄弟进程样本；真实内层不等待的证据继续由已有 §34 P545③/P545④ 的 `内层验收未进入` 断言覆盖（如 P→M 内层 suite、嵌套 review 拒绝）。未用 `自检出口` 当作未进入证据。
- 本轮只改 `skills/teamsmith/tests/smoke.sh` 的上述两处与报告；未运行任何测试/容器/锁操作，只做静态检查。

## 双锁持有者与未运行显示修正（2026-12-16 UTC，按 V227-dev3 最后一节）

依据 `git show 9c1c663d:docs/team/reports/V227-dev3.md` 最后一节的两项记录错误，只改 `cmd-review.sh` 两处并在既有 §34 `p545-double` 同一现场（及未运行原例）补强断言；未读/改 `/run/host` 原件，未运行任何测试、容器、模型、tmux、review 或共享锁操作。

- **显式双锁按实际等待对象记持有者**：`cmd-review.sh` 在每轮阻塞时分别记录项目验收锁/门禁锁的阻塞持有者（`p_blocked_holder`/`m_blocked_holder`）；成功记录只在被实际阻塞的那一行写对应持有者（`本次等待后取得（持有者：…；整体排队见闸门计时）`），未阻塞的一行如实写 `本次直接取得（未阻塞；整体排队见闸门计时）`；成功/超限/交替阻塞都不会把另一把锁的持有者串过来；超限行仍用最终阻塞资源对应的持有者。显式双锁不再在两行各写 `本次排队 Ns`，整体排队只在 `闸门计时 queued=…` 记一次（不伪造各自等候时长）；普通单锁记录约定原样保留（`本次排队 Ns（上限 Ns，持有者：…）`）。等待机制、获取顺序与执行路径未改。
- **未执行时 CLI 不显示空秒数**：`cmd-review.sh` 的 `门禁输出` 行按 `gate_did_run` 分流：实际执行保持 `（verdict，Ns）`；未执行（入场拒绝/排队超限/内层拒绝/状态目录失败等）明确显示 `（FAIL，未运行）`，不再出现 `（FAIL，s）`。
- **测试替换（不扩段、不重排）**：在既有 §34 `p545-double` 把原弱断言 `exp.record`/`inherited.record` 仅查 `门禁锁` 换成按行断言：成功双锁的项目锁行不含 `cmd=p545-mholder` 且为未阻塞直接取得、门禁锁行含实际持有者 `cmd=p545-mholder`、两行均无各自 `本次排队 Ns`、`闸门计时` 仅一行 `queued=Ns`；普通单锁 `ord.record` 保留单锁格式；超限双锁只有门禁锁超限行且含 `排队等满上限` 与 `cmd=p545-mholder`、未阻塞的项目锁不生成串行记录。既有无锁祖辈继承 `TEAM_SMOKE_LOCK` 样本与 `m_to_p.log` 未运行原例新增 CLI `（FAIL，未运行）` 且不含 `（FAIL，s）` 断言；原有效覆盖（`exp.log`/`ord.record`/`smokeonly`/FAST/继承排队/嵌套拒绝等）保留。
- 静态检查：`bash -n skills/teamsmith/scripts/lib/cmd-review.sh`、`bash -n skills/teamsmith/tests/smoke.sh`、`git diff --check`；未运行行为测试，待独立复验。

## 第六轮静态退回修正（2026-12-16 UTC）

依据 `git show 925c42eb:docs/team/reports/V227-dev3.md` 第六轮：仅改 `skills/teamsmith/tests/smoke.sh` 的 §34② 中项目锁行断言（原第 19504 行），产品、其他断言与其他文件均未改动；未运行测试、容器、共享锁或触碰原件。

- 原断言无条件要求 `exp.p.line` 含 `未阻塞`；但同一现场并发发起的同项目 `ord`/`smokeonly` 恰好持有 P 时，显式双锁的 `exp` 可能先等 M、再等 P、再等 M，此时项目锁行应为 `本次等待后取得`。
- 现在读取真实 `exp.log`：出现 `项目验收锁正被持有`（grep rc=0）时断言项目锁行含 `本次等待后取得`；未出现（rc=1）时断言含 `未阻塞`；读取失败（rc 非 0/1，例如文件不可读）明确判 `bad`，不当成无匹配。两种情况下原有的 `exp.p.line` 不得含 `cmd=p545-mholder` 断言保持；M 行持有者、无各自排队秒数及整体 `闸门计时` 一次记账等既有断言均保持。未增加样本、延时或修改其他已过项。
- 静态检查：`bash -n skills/teamsmith/tests/smoke.sh`、`git diff --check`；未运行行为测试，待独立复验。

## Decisions and deviations

- 按任务书选择“只写代码、文档和测试文件、仅静态自查”，未运行行为测试；任务 1.1–2.4 勾选表示实现与测试文件已写入，不代表行为已通过。
- `flip-p310-lock.sh` 的原有三条腿保留原有入口与输出（§10 仍调用它），但外层已有受管持锁者或外层 review 时会自动放进私有 tmux 现场窗口重跑；没有私有 socket 时返回 3 并打印缺覆盖（不静默降级）。
- §36⑤ 的 `p98_locksel` 移入同一私有现场入口（真实 `--select 0b`），§36 行已补 `flip-p310-lock.sh` 并更新说明；其他自检未迁移、未重跑。
- 未修改看板、项目运行状态或其他项目；未推送/合并；提交留在任务分支。

## Suggested next steps

- 独立验证者按 `openspec/changes/scope-review-queue-by-project/tasks.md` 3.1 执行：非实现者、私有克隆、真实嵌套/顺序脚本、旧版只拿发布侧写入者与 v0.5.0 固定提交对照，以及合入 SHA 后从未覆盖的真实链（`team review` → 原样 `smoke.sh --select 0b`）。
- 若验证发现行为不符，优先按实际失败点修正产品三个文件与对应场景断言，再重新做独立验证；不要把本轮静态通过当作行为通过。
