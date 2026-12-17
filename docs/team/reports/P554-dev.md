# P554 · 一份验收记录不合格时的清理范围

agent: dev · status: 已提交，待独立审阅 · time: 2026-12-17T07:11Z

branch: `task/P554-cleanup-record-scope` · PR/MR: -

**只拒绝对应的本地检出。** 主工作树中配置的验收记录缺失、尚未提交或有未提交修改时，保留该目录，列出目录、记录路径和原因。只有这一项时不删除，返回 3；若另有两个目录分别证明合格，且整次清理的安全条件成立，则只删除那两个，返回 0。预览不删除。

## 交付与依据

- `36e83f90` 只改 `openspec/changes/separate-maintenance-tests/specs/verification/spec.md` 的 `The sweep proves occupancy…` 及原场景 `A review checkout without a committed record is refused`。原文把单项拒绝直接写成整次退出 3，未区分上述两例；现于原场景并列，未增检查组。
- `docs/team/tasks/P122-tmp-sweep-fix.md:26,37–38,52–53` 明确废止一处拒绝阻塞全部。`docs/team/reports/P122-dev-bob.md:104–111` 的记录缺失例由“两项均留、3”变成“两项均删、0”，被拒检出始终保留。`docs/team/reviews/P122.md` 第②项另证混合处理与全拒返回不同；该项混合例是外项目，不能代替前述本地记录例。
- `93d44427` 的 `skills/teamsmith/tests/tmp-hygiene.sh:463–476,1194–1205,1317–1348` 按三种状态逐项跳过，再决定整次返回值。`07d7742c:docs/team/reports/V234-dev-bob.md` W2 所指 `01ad2ea5` 的同脚本 `:885–894,1016–1042` 和同目录 `tmp-hygiene-checks.sh:725–754,810–825`、`smoke.sh:23093–23115` 也区分单项与混合结果；本次只读这些反例，未重跑。

## 实际回执

```text
$ git diff --check
（无输出）
diff_rc=0
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate separate-maintenance-tests --type change --strict --no-interactive
Change 'separate-maintenance-tests' is valid
exit 0
$ git diff --check 93d44427
docs/team/reports/P554-dev.md:3: trailing whitespace.
exit 2
```

含报告的首次差异检查发现上方时间行末尾两个空格，已改为空行；再执行 `git diff --check 93d44427` 无输出，`diff_rc=0`。

## 边界与下一步

仅 V234 W2 文字澄清。P122 只用于判定处理范围；按 D300 保留本项目归属和空闲证明，不恢复旧的同名、目录结构判据。不能核实占用时仍整体拒绝，外项目、归属不明、占用中、已登记目录和锁的保护不变。正式规格 `openspec/specs/verification/spec.md:957–958,984–988` 仍为原文，本次未同步。未改产品、测试或任务清单。

按任务书仅做上述静态检查；ledger-ban、行为验证、故意改坏再恢复、清理和 `team review` 均未执行。历史对照不是本次运行结果。请 PM 交非作者复核 `36e83f90`，不以此判定 P551 返修通过。
