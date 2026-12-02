---
id: V213
title: 核对只复制一次、两种命令故障仍能分别发现
agent: verify
deps: P520
category: verify
phase: opsx-verify
change: -
specs: verification#A gate that cannot judge says so
deltas: -
branch: task/V213-reuse-diagnostic-test-directory-verify
---

# V213 · 一次独立执行两个相邻诊断

P521 作者 dev，本席未参与实施。先读相应说明、任务书、作者报告。本轮固定干净检出 `/var/tmp/p521-review-0c828c97.TtIx96`，完整 SHA `0c828c9780aad76aa378f0c4f59e6ab64f86fc9d`，基线 `463588793bb3456bf35a32e106b517d94cd835c4`。核对只有 `skills/teamsmith/tests/smoke.sh` 的 26-k 相邻两种 flock 诊断准备及作者报告；其它使用 `P10_NOJS` 的场景不改。只执行任务书限定的一次实际准备和诊断，不运行整段 26 或整套。

从本人工作树用项目正式 review 锁，runner 用 `mktemp -d -p /var/tmp v213.XXXXXX` 建私有证据目录。只在 runner 内从空环境传真实程序路径、私有 HOME/Git、短 tmux 目录及 `TMPDIR`；不能继承真实项目、Pi 身份或凭据；不启动终端或 PM。普通一次性 Git 测试项目用必要的现行配置、真正可用的 Node/Bun、Bash、flock 及测试前提；验证 `paths` 的源目录和实际运行入口是固定检出的 `skills/teamsmith/scripts/team`。不改候选、系统命令或链接指向的内容，不安装系统依赖。

```bash
TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock \
 TEAM_GATES="bash $e/run.sh" bash skills/teamsmith/scripts/team review P521 \
   --dir /var/tmp/p521-review-0c828c97.TtIx96 --branch 0c828c9780aad76aa378f0c4f59e6ab64f86fc9d
```

1. 从该候选原样取 `P10_NOJS` 准备、`p10nojs` 和 `P10_FLOCK_FIXTURE` 起的整个相邻场景（用源码标记定界、保存片段与完整脚本 SHA），不手抄产品调用、不另写一套准备来证明正例。不 source 整份 smoke。只搭执行这段需要的原有条件和轻量断言/留痕；把失败/意外跳过作为非零。用独立 trace FD 或透明记录层记真实调用次数、退出值及绝对目录，原 `paths`、`doctor` stdout/stderr 仍写原来的不同日志。trace 不混入断言消费的输出，不打印全环境。先准备原片段需要的健康 `paths` 输出一次，别循环测试。记录 `P10_NOJS` 原始目录项和原 flock 指向，试验后比一致；目录和两次诊断必须在同一私有项目、同一次执行中实际到达。
2. 先真实执行缺失场景：目录复制一次，私有目录里的 flock 无目录项，`paths` 退出 0、`flock_runner` 为空，`doctor` 非零且原因是找不到可执行 flock、提示 `util-linux`。后执行不可执行场景：同一副本上的 flock 为非链接、普通 `0644` 文件；`doctor` 非零且报该实际路径与 `chmod +x`，不是前一场景误通过。留两类输出、原始退出值、一次复制的 trace 及前后比对；不得把 bash 启动失败、假命令或超时当需求中的预期失败。不为了翻转再运行旧脚本，不做秒数断言、不推算整套耗时。前提不足或断言失败留原件，不自动重试或范围外排查。

原生记录仅写主检出 `docs/team/reviews/P521.md`、`docs/team/reviews/P521-verify.log`；脚本和输出只在自己的私有目录。报告 `docs/team/reports/V213-verify.md` 在本席分支提交，带 V213 与 `Agent: verify`，逐项点名证据、步骤实际到达范围和未测项。不改代码、规格、看板、Pulse、项目设置，不推送、不合并；合并后另外只比固定脚本，不再启动两个诊断。
