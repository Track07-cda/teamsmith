---
id: V220
title: 独立执行 0.5.0 候选测试自检
agent: verify
category: verify
phase: opsx-verify
change: -
specs: verification
anchor: none (infra) — D280 常规发布前测试自检
branch: task/V220-release-050-meta-freshness
---

## 续单（D286，第三轮，第二轮 a96f363f 仅执行清单核对即停，保留原件）

用户授权只在不占用共享锁的情况下继续自检。只读主检出本单、D285–286、reviews/V220.md 和 P535–P537 任务书；本席位原 SID 和分支续作。旧结果 459b62e2、原日志与现场保留。只能写本分支 docs/team/reports/V220-verify.md（追加第三轮，保留前两轮），原生工具追加日志与 history，临时结果都放 PM 已建的 /var/tmp/mv0eP7b。**不调用 team review，不使用、试取、删除、清理或排队等待任何共享锁，不改配置，不运行产品整套，不重复启动。**

PM 独立检出 /var/tmp/rel050-rc4-meta.nYo6Cr，固定 e4173995f5ee8d806d6d5fdcf7f6560f1aecb8f5，树 58e266b343442d8a9c91e6aaad480e2ce0416c15。先核身份、干净、空间，与 0ff89454 差异仅三份 tests 文件，逐一与 fe98a240 的 section-paths.tsv、04ddfac9 的 checkout-shape-probe.sh、395e2dd2 的 tmp-hygiene.sh 比对。只做以下定点验证后立即起一次完整自检。所有命令继承以下同一组私有环境，不得共享 TMPDIR、SMOKE_LOCK 或采用 FAST。出错即停，不重试。

```bash
set -euo pipefail
cd /var/tmp/rel050-rc4-meta.nYo6Cr
e=/var/tmp/mv0eP7b
test -O "$e" && test ! -L "$e" && test "$(realpath "$e")" = "$e" || exit 2
unset SMOKE_LOCK_WRAPPED SMOKE_LOCK_QUEUED SMOKE_LOCK_MARKER TEAM_SMOKE_FAST TEAM_META_RECORD_DIR
export TMPDIR="$e" TEAM_SMOKE_NO_LOCK=1 TEAM_SMOKE_LOCK="$e/only.lock" SMOKE_LOCK="$e/only.lock" OPENSPEC_TELEMETRY=0 TEAM_ROUTING_EVIDENCE="$e/routing"
```

1. P535：确认相较 4b1837c5 只增加精确目录；section-select.sh --check，再分别 --paths skills/teamsmith/tests/lib/starter-labels.sh 和 --paths skills/teamsmith/scripts，两次均须选到 6d。保存全部输出；旧表反例直接核对主检出 .pi/team/state/evidence/REL-0.5.0/meta-paths 的 SHA256SUMS 和 rc2.log（两处遗漏）、rc3.log（只剩目录），不重复执行旧版。P537：新旧 tmp-hygiene.sh --lint --dir 对照同一私有样本，用原安装工具清单、其后同一行的违规调用及列表内命令替换，保留文件行号；样本只读不执行。P536：静态核原同源/反向项仍在、三侧准备相同，利用完整自检中的原生 36⑧ 检查三侧，不重复执行该段；保存 p148-shape-probe.log。任何定点验证失败立即报原因，不起大套。
2. 仅以上通过后，在本席位 team_bg_run 中重设上面完整环境，打印本轮私有路径、NO_LOCK 值、开始时间后执行一次：

```bash
bash skills/teamsmith/tests/meta-suite.sh --keep --snapshot=e4173995f5ee8d806d6d5fdcf7f6560f1aecb8f5 </dev/null
```

使用原生完整清单、历史及判定。不得指定共享锁；测试内部排队实验只能在私有临时目录进行。启动后结束回合，PM 会查 no_lock=1 和登记文件；如有任何共享锁占用立刻停并通知。完成后收取并核证同首轮要求，另需三处修复实际证据及未覆盖项；不得推送或发布，不执行其他检查。

## 第一轮（已中止，仅作历史，以下命令不得再执行）

D280 已授权本地发布检查，D282 仅改变产品完整检查方式。V219 的产品测试不含自检，不要重跑产品检查。上次自检 GREEN 为 2026-11-23，超过 7 天；本次只在通过产品检查的同一候选上运行一次完整原生测试自检，不重试。你不是 P530–P533 作者。读本单、AGENTS、线程、OWNERSHIP、D280–282、V186 最终记录及候选版本的 skills/teamsmith/tests/meta-suite.sh。

PM 已备干净独立检出 /var/tmp/rel050-rc2-meta.lj4dY1，必须精确为 0ff894545827606dc843080500f3737ae8f7139b，树 f6fdf2206fc42bd269a3f698606fa2b6daf9af4d。先只读查身份、空间及前轮历史；独立检出不改动，任何一步失败即停，保留原件，通知 PM。按上一版实际做法从该目录以本席位 team_bg_run 执行一次：

```bash
set -euo pipefail
cd /var/tmp/rel050-rc2-meta.lj4dY1
e=$(mktemp -d -p /var/tmp v220-meta.XXXXXX)
printf 'private=%s\n' "$e"
TMPDIR=/var/tmp OPENSPEC_TELEMETRY=0 TEAM_ROUTING_EVIDENCE="$e/routing" bash skills/teamsmith/tests/meta-suite.sh --keep --snapshot=0ff894545827606dc843080500f3737ae8f7139b </dev/null
```

沿用原生锁和候选实际清单，不指定选段、FAST、私有历史或临时阈值。原生工具可追加本项目 .pi/team/state/meta-suite/ 日志和 history.tsv，不手改记录。启动后结束回合，完成时收取，勿轮询。读日志、真实结果和原生历史，比对日期、SHA、前导与清单各段、数量、跳过原因、总时长、真实退出码、是否 GREEN、保留路径与校验；RED 点名首个失败及证据，不做修复、重测或其他检查。不得改实际项目配置、PM/Pulse、待命，禁止真实外部模型、安装、远端、发布和清理。仅在本任务分支写 docs/team/reports/V220-verify.md 并提交，留本地，通知 PM。
