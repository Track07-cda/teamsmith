---
id: V219
title: 独立执行 0.5.0 完整产品检查
agent: verify
category: verify
phase: opsx-verify
change: -
specs: verification
anchor: none (infra) — 已冻结候选的常规发布验收
branch: task/V219-release-050-product
---

用户 D280 只授权这一轮本地验收。独立候选 `a3490000b11601f6ea35753e6d7baffb72d3955b`，固定检出 `/var/tmp/rel050-product-a349.gkF0Ox`，本地引用 `release/0.5.0-candidate`；0.4.8 的产品记录不能代替本轮。你不是 P530 作者。读 AGENTS、线程、OWNERSHIP、P530 任务和报告、D226/D280、发布清单、`ci/build-image.sh` 及现行工作流的容器步骤。先核固定检出干净、候选比冻结产品基线只改规定六处，`common.sh` 只有版本行；不改任何测试或产品。

在本席位私有 `mktemp -d -p /var/tmp rel050-product.XXXXXX` 下保存完整原件。用已一次解析的公开 Pi `1.8.0`，从同一固定源通过 `PI_VERSION=1.8.0 CONTAINER_ENGINE='distrobox-host-exec podman' bash ci/build-image.sh -t localhost/teamsmith-gates:rel-050-a3490000` 准备本轮专用固定容器（走原生缓存，不覆盖现有共享镜像标签；保存构建 stdout/stderr、真实 rc、镜像 ID、实际 Pi 读回凭证）。构建失败即停，不换镜像或重试。容器无真实 HOME、凭据、会话或实际项目挂载。产品检查采用一份按固定 HEAD 建立且核对 Git SHA/树的**完整私有 Git 克隆**，因为直接挂载 detached worktree 的 .git 会指到容器外；冻结检出本身保持干净。

只做一次原生 `TEAM_GATES='bash <本轮驱动>' TEAM_REVIEW_TIMEOUT=14400 bash skills/teamsmith/scripts/team review P530 --dir /var/tmp/rel050-product-a349.gkF0Ox --branch a3490000b11601f6ea35753e6d7baffb72d3955b`，该入口持宿主机器锁。驱动用 host podman、镜像 ID、`--pull=never --rm --pid=host --cgroups=enabled --userns=keep-id`，私有源（优先 ro）与可写证据目录 bind mount；容器内 `HOME`、`TMPDIR`（短路径以免 tmux socket 超长）和相关临时目录都在绑定宿主的私有目录内。容器不共享真实项目的状态或锁文件；串行测试由外层 team review 持真实宿主锁，容器内部使用其私有临时锁。保存启动前后的 toolchain、Git SHA、原生检查和不精简的单份运行日志，避免仅剩工具日志尾或容器删除后丢失现场。

容器实际只运行 `openspec validate --all` 以及在它通过后 `TEAM_META=0 TEAM_SMOKE_FAST=0 bash skills/teamsmith/tests/smoke.sh --keep </dev/null`。按 D226 普通规格检查，不把继承的全仓 strict 警告说成通过。完整 smoke 不加选段、FAST、shard 或过滤，也不人为改它的内部失败退出方式；失败后不运行任何后续检查、重跑、改输入或重建镜像。保留候选 SHA、起止时间、smoke 原生 `sections.tsv`、所有失败的上下文及私有子日志，并用实际运行清单确认不是选段；正常跳过逐类点名。若锁/容器/准备失败而没运行，直说没运行。测试自检、真实外部模型、安装包和性能读数均不在此单。

用本席位后台工具启动、结束回合、完成通知后收取，不轮询。写 `docs/team/reports/V219-verify.md`，必要时 `team notify pm` 明确 BLOCKED/首个失败，附命令、起止时间、退出码、准备和执行区别、原始路径与校验。原生工具仅可写主检出 `docs/team/reviews/P530.md` 和 `P530-verify.log`，本人在本任务分支提交报告；不推送、不创建标签、不发布、不清理现场。