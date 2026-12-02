# P521 · 两种命令异常共用一次测试目录复制

agent: dev   status: DELIVERED — 作者静态检查完成，待独立实跑   time: 2026-12-02T01:48:23Z
branch: `task/P521-reuse-diagnostic-test-directory`   PR/MR: -

## 结论

`a708db32` 只去掉第二次整目录复制。两种故障仍先后准备、分别运行、分别留日志；未改产品命令或原始目录 `P10_NOJS`。作者未实跑诊断，不声明退出码实测或耗时改善。

## Deliverables

| Path | What |
|---|---|
| `skills/teamsmith/tests/smoke.sh:14368–14380` | **缺失**：用 `cp -a` 从 `P10_NOJS` 建一份私有副本，仅移除副本中的 `flock` 目录项。保留 `paths` 的空 `flock_runner` 断言与 `doctor` 的非零、缺失原因和 `util-linux` 修复提示，分别写 `p10-paths-noflock.log` 和 `p10-doctor-noflock.log`。 |
| `skills/teamsmith/tests/smoke.sh:14381–14403` | **不可执行**：第一组检查结束后，同一私有目录内确认 `flock` 不存在且不是断链，再新建普通文件并设为 `0644`。准备失败会明确报错，不交给预期失败的诊断判定。保留命令查找、不可执行、`doctor` 非零、实际路径和 `chmod +x` 修复提示，诊断写 `p10-doctor-badflock.log`。依赖缺失仍走原跳过分支。 |
| `docs/team/reports/P521-dev.md` | 作者检查记录和独立验收边界。 |

## OpenSpec assessment

`change: -`。沿用 `verification#A gate that cannot judge says so`：现有断言、依赖条件、跳过提示和调用次数均保留；报告未把未执行的诊断算作通过。无规格变更。

## Verification evidence

在本席位工作树运行：

```text
$ bash -n skills/teamsmith/tests/smoke.sh
bash_n_rc=0
$ git diff --check
diff_check_rc=0
```

实现提交前读取了完整脚本差异，改动仅在 26-k 的两个 `flock` 场景；调用者环境仍由原 `p10nojs` 和各次 `env PATH=…` 限定。报告暂存后一并检查账本隐私：

```text
$ TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=…/.worktrees/dev scope=published files=3253 hits=0 names=ok user=resolved
ledger_rc=0
```

## Final assessment

作者仅做上述静态检查，未运行两个诊断场景、面板选段、整套检查或计时，也未操作真实 Pulse。此次不是产品缺陷修复，不另造翻转脚本。

## Decisions and next steps

无偏离。独立席位只执行候选中这两种实际准备和原有 `paths`、`doctor` 调用，保留真实退出值、两类诊断及修复提示、`P10_NOJS` 前后不变和候选只有一次整目录复制的证据。不将 `26-k` 作为单独选择项，不跑完整面板检查。分支仅本地提交，不推送、不合并、不发布。
