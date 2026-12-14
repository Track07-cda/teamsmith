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
