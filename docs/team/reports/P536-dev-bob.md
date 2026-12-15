# P536 · 恢复 tmux 同目录误判的测试前提

agent: dev-bob   status: DELIVERED（作者静态核对）   time: 2026-12-14
branch: `task/P536-release-tmux-control`   PR/MR: -

V220 的这条失败来自样本缺少同目录的 `tmux()` 定义，并非现行规则放过了未隔离的调用。首版 `d8e83bd2` 补了样本却误删了 P188 要求保留的四处同源核对和移除分类器的反向对照。修订 `04ddfac981d916d10258a0c5e1eb84629607be39` 恢复原有覆盖，同时保留自带样本；三侧实际结果仍待非作者验证。

## Deliverables

| Path | What |
|---|---|
| `skills/teamsmith/tests/checkout-shape-probe.sh` | 现行、退回、按哈希豁免三棵私有副本及 P188 的反向副本均写入相同的裸调用与同目录脚本；只有 P188 的反向副本移除共享分类器。写样本、退回规则、生成豁免清单失败时点名退出，不带着缺失样本继续判定。 |

## OpenSpec assessment

锚定 `openspec/specs/verification/spec.md:1422`，无独立变更规格。

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | 静态齐全 | 与 `18a93f22` 对照，`shape_teeth_premise` 保留四处原核对：`smoke.sh` 安装包装，`lib/tmux-iso.sh` 与 `scripts/shim/tmux` 引用共享分类器，`scripts/lib/tmux-argv.sh` 有其本体。反向副本仍移除分类器，同目录定义和裸调用保留，不新增测试项。 |
| Correctness | 实测待独立验证 | `tmux-lint.pl:254–286` 按文件及其所在目录登记函数；现行规则对 `tmux` 不采用目录登记。各副本的 `checkout-shape-tmux-sibling.sh` 定义带明确的非默认 `-L`，与 `tmp-hygiene.sh` 的裸调用分文件。 |
| Coherence | 静态无越界 | 现行 lint、退回规则时的两处原替换和自检期望、按哈希与条数豁免的格式、三侧结果断言均保留；四份样本由同一函数写入且不被执行。 |

- CRITICAL / WARNING / SUGGESTION：静态核对未发现；不等于行为已通过。
- Readiness：可交非作者按任务书复验；未运行 §31、§36、完整自检或 lint 自检。

## Verification evidence

```text
$ git diff --check
git diff --check: rc=0
$ bash -n skills/teamsmith/tests/checkout-shape-probe.sh
bash -n skills/teamsmith/tests/checkout-shape-probe.sh: rc=0
$ git diff --exit-code 0ff89454 18a93f22 -- skills/teamsmith/tests/{checkout-shape-probe.sh,tmux-lint.pl,lib/tmux-iso.sh,pulse-nudge-key.sh,tmp-hygiene.sh,tmux-lint-legacy.txt}
release vs task base, six target files: diff rc=0
$ git diff --name-only 0ff89454 -- skills/teamsmith/tests/{checkout-shape-probe.sh,tmux-lint.pl,lib/tmux-iso.sh,pulse-nudge-key.sh,tmp-hygiene.sh,tmux-lint-legacy.txt}
skills/teamsmith/tests/checkout-shape-probe.sh
```

- Verdict：任务书要求的作者静态核对通过。未执行或 source 样本，未调用 tmux，未读写 V220 运行现场。
- Ledger ban：按本任务「作者只做静态核对，不启动其他门禁」的限制，`ledger-ban.sh` 未运行，无 `hits=` 或退出码。

## Flip evidence

旧结果来自 PM 在 P536 任务书引用的 V220 日志第 227–233 行：现行规则拒绝未隔离调用，但退回同目录互认后仍为 `RED`；没有把另外五条 6d 路径失败算作本任务证据。作者实际复核的版本内容如下：

```text
$ git grep -n -E '^\s*(function\s+)?tmux\s*\(\)' c34e1468 -- ':(glob)skills/teamsmith/tests/*' skills/teamsmith/tests/lib/tmux-iso.sh
c34e1468:skills/teamsmith/tests/lib/tmux-iso.sh:362:  tmux() {
c34e1468:skills/teamsmith/tests/pulse-nudge-key.sh:108:tmux() { printf 'ERROR: fixture touched tmux\n' >&2; exit 99; }
$ git grep -n -E '^\s*(function\s+)?tmux\s*\(\)' 0ff89454 -- ':(glob)skills/teamsmith/tests/*' skills/teamsmith/tests/lib/tmux-iso.sh
0ff89454:skills/teamsmith/tests/lib/tmux-iso.sh:362:  tmux() {
```

`27f3e14b^` 仍有 `pulse-nudge-key.sh:108` 的定义，`27f3e14b` 已无。P188 的同源核对与同目录静态样本是两件事：前者看运行时是否使用共享分类器，单独通过不能证明 `dirname(tmp-hygiene.sh)` 有同名定义；`tests/lib/` 下的定义不能满足 `tests/` 的查找。修订保留两项条件，原反向对照只移除分类器。

| 对照 | 候选预期，尚未执行 |
|---|---|
| 现行规则 | `RED` 指向 `tmp-hygiene.sh`，§31 非零；不同文件的定义不算该裸调用的隔离证据。 |
| 退回同目录互认 | 同目录登记使目标变成 `ok`，原变异后的 lint 自检仍须通过，§31 退出 0。 |
| 保持现行规则，仅豁免该调用 | 原冻结哈希与一条命中使其归为 `LEGACY`，§31 退出 0；不会被误认为目录归属判断改变。 |

## Decisions and deviations

- 同目录定义放在专用私有脚本；P188 对 `smoke.sh` 等运行时文件的原核对仍在。未改产品、lint、仓库中的豁免清单或任务清单。

## Suggested next steps

- 非作者核对 V220 原始失败、取得三侧静态结果，再读取一次完整原生自检的 §36 结果，不另跑一遍整段。此分支留在本地，未推送或发版。
