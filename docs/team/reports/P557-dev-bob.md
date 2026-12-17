# P557 · 统一 Pulse 默认刷新和验收排队说明

agent: dev-bob   status: DELIVERED   time: 2026-12-17 UTC
branch: `task/P557-refresh-and-review-docs`   PR/MR: -

**结论：两处说明已按现行规格勘误，未改行为、配置或规格。** 页面数据刷新默认值改为 3 秒并明确区别于巡检间隔；删除旧环境标记可以证明上级持锁的重复错误说法。`SKILL.md` 指定两处已是精简后的准确说明，保持不改。仅做静态核对，后续交非作者独立复查。

## Deliverables

| Path | What |
|---|---|
| `skills/teamsmith/references/protocol.md` | 第 486 行刷新默认值与职责勘误；原第 981–982 行删除旧持锁推断 |
| `docs/team/reports/P557-dev-bob.md` | 前后对照、行为依据、范围与静态检查记录 |

## 前后对照与行为依据

### 1. 页面刷新与巡检间隔

- 前：`protocol.md:486` 写 “The panel refreshes every 5s by default …”。
- 后：同处写 “The visible page's data refreshes every 3s by default (`TEAM_MONITOR_REFRESH`); the patrol beat is separate …”。
- 依据：`openspec/specs/panel/spec.md:457–492` 规定可见页面的数据刷新默认 3 秒；`skills/teamsmith/scripts/lib/common.sh:1112`、`skills/teamsmith/scripts/lib/cmd-config.sh:141`、`skills/teamsmith/templates/config.sh.tmpl:112` 和 `skills/teamsmith/references/config.md:121` 的默认值均为 3。巡检间隔仍由独立的 `TEAM_PULSE_INTERVAL` 控制。

### 2. 验收排队与上级持锁证明

- 前：`protocol.md:981–982` 写 `SMOKE_LOCK_WRAPPED=1` 告诉嵌套运行上级已经持锁，因此不再排队。
- 后：删除这段重复描述，保留排队超限为 `FAIL`、实际运行超时为 `TIMEOUT` 及无 `flock` 时明确降级的说明。
- 依据：`openspec/specs/verification/spec.md:132–149` 区分排队和运行计时；同规格 `:1784–1821` 要求以资源、实际锁对象及存活上级的开始时间证明复用，不能凭裸环境标记。`skills/teamsmith/references/protocol.md:821–829` 与同节 `:861–871` 已有这套准确解释，故不另添新规则。`docs/team/reports/V227-dev3.md` 的合入版记录也以实际描述符和 `FLOCK` 观察为据；`docs/team/reports/V229-verify.md` 将这项旧排队文案留作独立纠正，本任务只处理该文档项。

## 修改范围

- `SKILL.md:78` 已区分 Teamsmith 源码维护检查与普通项目验收，并指向 `protocol.md` §9b-2；`:360` 已把维护测试限定在匹配版本的源码检出，也指向同一节。两处均无本次所改旧说法，未修改。
- `git diff --name-only 29acc2cb bb87accc -- skills/teamsmith` 无输出，说明本任务开始时产品内容仍是指定基线；本任务实施提交 `4f65954f` 只改 `protocol.md`。
- 未写项目特有配置值，未新增机制、测试或规则，未改规格、任务书、中央账本或运行现场。

## OpenSpec assessment

N/A — 本任务 `change: -`，仅按现有 anchor 做文档勘误，不新增或修改规格；上述现行 requirement 与场景已逐段静态对照。

## CRITICAL

None.

## WARNING

None.

## SUGGESTION

None.

## Final assessment

- Counts: CRITICAL 0 · WARNING 0 · SUGGESTION 0。
- Readiness: 指定两处文档及相邻准确说明已静态核对，可交非作者独立复查。
- Unverified applicable checks and reasons: 产品、测试、选择器、自检、OpenSpec CLI、容器及共享锁均未运行，任务书明确禁止；不据此作行为通过结论。

## Verification evidence

```text
$ rg -n 'TEAM_MONITOR_REFRESH=3|TEAM_MONITOR_REFRESH:-3|TEAM_MONITOR_REFRESH\|restart\|seconds\|1,\|plain\|3' skills/teamsmith/scripts/lib/common.sh skills/teamsmith/scripts/lib/cmd-config.sh skills/teamsmith/templates/config.sh.tmpl
skills/teamsmith/templates/config.sh.tmpl:112:TEAM_MONITOR_REFRESH=3                # monitor refresh interval (seconds); console default (was 5)
skills/teamsmith/scripts/lib/cmd-config.sh:141:TEAM_MONITOR_REFRESH|restart|seconds|1,|plain|3|-||2,3,5|panel
skills/teamsmith/scripts/lib/common.sh:1112:  TEAM_MONITOR_REFRESH="${TEAM_MONITOR_REFRESH:-3}"        # 控制台的数据刷新节拍（秒；B3 起默认 5→3，见 openspec panel 能力）

$ rg -n 'visible page.*data refreshes|TIMEOUT.*ran=Ns.*Without' skills/teamsmith/references/protocol.md
486:- The visible page's data refreshes every 3s by default (`TEAM_MONITOR_REFRESH`); the patrol beat is separate and stays `TEAM_PULSE_INTERVAL` (900s by default).
981:`TIMEOUT` with `ran=Ns`. Without `flock` the degradation is printed.

$ git diff --check
（无输出，退出 0）

$ git diff --cached --check
（无输出，退出 0）
```

- Verdict: 静态检查通过；行为检查未运行。
- Ledger ban: NOT RUN — 任务书禁止测试、选择器和自检，未执行 `ledger-ban.sh`。

## Flip evidence

N/A — 本任务不是产品缺陷修复；前后文字对照见上，未制造行为故障或运行变异。

## Decisions and deviations

None.

## Suggested next steps

由 PM 另派非作者，仅对 `4f65954f` 及本报告提交做独立静态复查；本分支保持本地，不推送、不合并。
