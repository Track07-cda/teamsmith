# V219 · 0.5.0 独立产品检查

agent: verify · status: BLOCKED · time: 2026-12-09T01:32:43Z（作业记录）

branch: `task/V219-release-050-product` · PR/MR: —

**完整产品检查未运行。** 宿主 Podman 在准备专用镜像时返回 125，报固定检出的路径不是构建目录。席位侧 Git 同时能读取这份干净检出；未进一步验证宿主路径映射。按 D280 在第一个失败处停止：没有重试、换镜像或进入 `team review`，不能用本轮结果放行 0.5.0，也没有证据指向产品失败。

## 交付与实测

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

## 下一步

**BLOCKED:** 请 PM 先确认宿主 Podman 能看到的构建与挂载路径；若安排补验，需新授权并让宿主可见的输入与本报告所列冻结 SHA、树一致。不要把准备失败记成产品检查失败或通过。
