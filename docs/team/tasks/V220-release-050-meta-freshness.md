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

## 续单（D287，第四轮：只把本轮测试的 Node 指向本机可执行文件）

用户批准按上一轮建议执行：“那你跑啊”。只读主检出本单、D285–D287、reviews/V220.md，沿用原席位、SID、分支。只允许写本分支 docs/team/reports/V220-verify.md（追加第四轮）、原生工具追加日志与 history，临时结果只放 PM 新建的 /var/tmp/mlLSakm。**D286 的共享锁禁令继续有效：不调用 team review，不取、不试取、不排队、不删除共享锁，不改配置或用户设置，不跑产品全套，不重试。** 独立检出仍是 /var/tmp/rel050-rc4-meta.nYo6Cr，固定 e4173995f5ee8d806d6d5fdcf7f6560f1aecb8f5，保持干净（运行前核对）；旧证据保留。第三轮的三项定点验证已通过，本轮不重跑。

第三轮的唯一失败是 61b 正常组：初始化测试的 team_js_runner 在继承 PATH 中选中了 /home/yikdata/.local/bin/node（用户目录下的 Distrobox 转发脚本）。测试随后用 env -i 清掉环境，转发脚本要调用 /usr/bin/distrobox，本机无此文件，Node 没启动；初始化的默认模型读取返回空并退出 4，后面 31 个对照没跑。PM 已确认 /usr/local/bin/node 是实际可执行文件（v24.22.1），V198 的验收曾用它通过初始化。本轮只在测试进程的 PATH 最前放入仅含 node 的私有目录，不改产品、测试或用户设置。

使用同一组私有环境，保留以下顺序并核对 command -v node 的输出确实是新路径：

```bash
set -euo pipefail
cd /var/tmp/rel050-rc4-meta.nYo6Cr
e=/var/tmp/mlLSakm
test -O "$e" && test ! -L "$e" && test "$(realpath "$e")" = "$e" || exit 2
mkdir -p "$e/node-bin"
ln -s /usr/local/bin/node "$e/node-bin/node"
test "$("$e/node-bin/node" --version)" = v24.22.1
export PATH="$e/node-bin:$PATH"
command -v node
test "$(command -v node)" = "$e/node-bin/node" || exit 2
unset SMOKE_LOCK_WRAPPED SMOKE_LOCK_QUEUED SMOKE_LOCK_MARKER TEAM_SMOKE_FAST TEAM_META_RECORD_DIR
export TMPDIR="$e" TEAM_SMOKE_NO_LOCK=1 TEAM_SMOKE_LOCK="$e/only.lock" SMOKE_LOCK="$e/only.lock" OPENSPEC_TELEMETRY=0 TEAM_ROUTING_EVIDENCE="$e/routing"
```

1. 定点先查初始化：执行一次 `timeout 1800 bash skills/teamsmith/tests/task-model-routing.sh --select init`，把输出保存到私有目录（例如 "$e/init-check.log"），核对退出值与末尾 RESULT：目标初始化分组全过。上一轮失败的 init-fresh-pm-only-rc、init-fresh-pm-only-policy、init-fresh-map-only-rc、init-fresh-map-only-policy、init-print-map、init-print-pm、init-bootstrap-fresh-rc、init-bootstrap-fresh-map、init-bootstrap-fresh-pm、init-saved-rc、init-saved-machine 均须实际通过；失败就停并报告，不跑完整自检。
2. 仅初始化分组通过后，在本席位 team_bg_run 中重新声明同一 PATH 与全部私有环境（包括 TEAM_SMOKE_NO_LOCK=1、两项私有锁路径、TMPDIR、TEAM_ROUTING_EVIDENCE），打印本轮私有路径、command -v node、NO_LOCK 值与开始时间，执行一次：

```bash
bash skills/teamsmith/tests/meta-suite.sh --keep --snapshot=e4173995f5ee8d806d6d5fdcf7f6560f1aecb8f5 </dev/null
```

使用原生完整清单、历史和判定，不能 FAST，不得指定共享锁。启动后结束回合，PM 核对 no_lock=1、PATH 选中的 Node 与无共享锁占用。结束后按前几轮要求核证原生日志、历史与所有失败/跳过明细，明确本轮结果；不改候选，不推送或发布。若初始化分组仍失败，只报原因，不重试。

## 续单（D286，第三轮，第二轮 a96f363f 仅执行清单核对即停，保留原件；命令已过时）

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
