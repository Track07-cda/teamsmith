# V219 · 0.5.0 独立产品检查

agent: verify · status: BLOCKED · time: 2026-12-09T02:09:29Z（第二次作业记录）

branch: `task/V219-release-050-product` · PR/MR: —

**完整产品检查仍未运行。** 第二次已构建专用镜像，并在容器内读回候选提交和 Git 树。原生 `team review` 取得机器锁，启动驱动后立即返回 FAIL；驱动未留下容器内开跑记录，OpenSpec 和完整 smoke 均未运行。这是验收启动失败，不是产品断言失败。

## 第一次：构建准备失败（保留）

宿主 Podman 返回 125，报固定检出的路径不是构建目录。席位侧 Git 同时能读取这份干净检出。按 D280 停在构建，没有在旧路径重试、换镜像或进入 `team review`。

| 步骤 | 结果与证据 |
|---|---|
| 固定源核对 | 通过。`release/0.5.0-candidate` 与独立检出的 HEAD 都是 `a3490000b11601f6ea35753e6d7baffb72d3955b`，树为 `fae51a6f4e002c64cf661fdfbc5542c8e64a7b19`，含忽略项在内的 `git status` 无输出。相对 `e8518efa0ce7c3a56a7f8451292f4e48006668fe` 只多六个规定产品文件与此前四个 PM 派工文件；将原 `common.sh` 的 `TEAM_VERSION="0.4.8"` 替换一次所得字节与候选全文完全一致。`preflight.log` 与 `frozen.status` 保留实测。 |
| 专用镜像准备 | 失败，真实 rc=125。`build.stdout` 确认使用指定 Pi 1.8.0；该行不是镜像内版本读回。本轮未取得镜像 ID 或镜像内工具版本。 |
| 私有克隆、正式记录与产品检查 | 未到达。没有建立私有克隆、取得正式 review 的宿主锁或启动运行容器；未写 `docs/team/reviews/P530.md`、`docs/team/reviews/P530-verify.log`。没有运行 OpenSpec 或 smoke，因此没有 `sections.tsv`、断言或跳过统计。 |

```text
$ bash /var/tmp/rel050-product.VjmWwa/run.sh
2026-12-09T01:32:43Z stage=preflight
2026-12-09T01:32:43Z stage=build
build_rc=125
finished=2026-12-09T01:32:43Z stage=build rc=125

$ PI_VERSION=1.8.0 CONTAINER_ENGINE='distrobox-host-exec podman' bash /var/tmp/rel050-product-a349.gkF0Ox/ci/build-image.sh -t localhost/teamsmith-gates:rel-050-a3490000
stdout: build-image: pi 1.8.0（调用者显式指定 PI_VERSION）
stderr: Error: context must be a directory: "/var/tmp/rel050-product-a349.gkF0Ox"
rc=125
```

作业 `v219-product` 收取结果同为 125。原始资料在 `/var/tmp/rel050-product.VjmWwa/`；`SHA256SUMS` 覆盖两份构建输出、核对记录、时间记录及驱动。`sha256sum -c SHA256SUMS` 九份全部 `OK`，其中 `build.stderr` 为 `33e06a9d9b4f744723249d35febb5e91d089380168c2409a774592333211742f`。不删除原件。

## 适用范围

- OpenSpec 变更评估：不适用。本单 `change: -`，不验证新规格变更；发布用 `openspec validate --all` 未运行，不声称通过普通或严格校验。
- Ledger ban：未单独执行。本单仅授权完整产品检查，构建失败后停止；没有 `hits` 或退出码可报。
- 反例对照：不适用。本单不修缺陷、不改测试。发布自检、真实外部模型、安装包和性能不在本单范围。未打标签、推送或发布。

## 第二次：同一镜像构建与读回通过，正式执行未进入容器脚本

| 步骤 | 实际结果 |
|---|---|
| 准备源 | 02:08:48Z 开始。原固定检出与宿主路径对应的独立完整 Git 克隆均干净，HEAD、树与第一次一致；克隆不是浅克隆，不依赖外部 Git 对象库。见 `source-check.log`。 |
| 构建镜像 | 02:08:49Z–02:09:24Z，rc=0。专用镜像 ID `fb55302168c01d2e50308c69a69d55285b90b2e6fa2594ac6cc1a3290c7153ce`，构建脚本在镜像中实读 `pi 1.8.0 (resolved for this run: 1.8.0)`。 |
| 容器读回 | 02:09:24Z–02:09:27Z；`container-identity.log` 实读 HEAD `a3490000b11601f6ea35753e6d7baffb72d3955b`、树 `fae51a6f4e002c64cf661fdfbc5542c8e64a7b19`，驱动成功返回后才进入 review。两份 Podman 回执的数值栏为空：本轮驱动的 `printf` 漏传 `$rc`。原始回执未改，不填写缺失的原生数值。 |
| 原生 `team review` | 02:09:27Z–02:09:29Z，外层 rc=1，原生记录 `queued=1s ran=0s`、FAIL，绑定 `a3490000b`，机器锁 `/var/tmp/teamsmith-smoke.lock`。正式驱动在 02:09:29Z 记下同一秒起止；`container.log` 为 0 字节，容器脚本入口应写的 `stages` 不存在，`t/` 为空，没有 OpenSpec 或 smoke 结果、工具版本前后记录、原生选段清单或跳过统计。原生的 `ran` 指驱动已被调用，不代表测试开始。 |

```text
$ distrobox-host-exec /usr/bin/env PI_VERSION=1.8.0 CONTAINER_ENGINE=podman /usr/bin/bash /var/tmp/rel050-a349.72j6GO/source/ci/build-image.sh -t localhost/teamsmith-gates:rel-050-a3490000
pi 1.8.0 (resolved for this run: 1.8.0)
rc=0

$ TEAM_GATES='bash /run/host/var/tmp/rel050-a349.72j6GO/evidence/v219-gate.sh' TEAM_REVIEW_TIMEOUT=14400 bash skills/teamsmith/scripts/team review P530 --dir /var/tmp/rel050-product-a349.gkF0Ox --branch a3490000b11601f6ea35753e6d7baffb72d3955b
✓ 门禁输出：docs/team/reviews/P530-verify.log（FAIL，0s）
✓ 复验记录：docs/team/reviews/P530.md（FAIL）
rc=1
```

宿主原件目录 `/var/tmp/rel050-a349.72j6GO/evidence/`，席位经 `/run/host` 读取；构建的两路完整输出、容器命令、正式记录与日志副本、驱动均在。两份正式副本各经 `cmp` 与主检出原件核对；`sha256sum -c SHA256SUMS` 的十八份均为 `OK`。保留镜像、两次原件与 FAIL 记录；没有再启动容器、重建、执行后续检查或清理。

## 下一步

**BLOCKED:** 正式执行与通过的容器读回之间，已知差异是调用目录：`cmd-review.sh` 先切到原固定检出，再调用驱动；短读回则从席位工作树调用，而驱动未切换目录。宿主跨目录调用是待验证方向，不是已证实根因。由 PM 决定是否授权单独诊断；应先确认宿主可见的启动目录并补齐退出码原样记录，再决定是否另开一次完整检查。
