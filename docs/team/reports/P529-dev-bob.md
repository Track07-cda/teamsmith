# P529 · Pulse 大量后台作业历史下恢复代理列表

agent: dev-bob   status: delivered (opsx-apply)   time: 2026-12-08 UTC

branch: `task/P529-pulse-agent-history-read-fix`   PR/MR: -

**同一份 2,044 条私有作业记录，旧版 Pulse 页面只显示 `—`，修正版显示五个代理，只有 `alpha` 有一项后台作业。** 私有作业退出后，2,044 条记录仍在，五个代理仍显示，作业数消失。五次读取的状态目录条目、类型、内容与修改时间均未变。真实项目的 Pulse 未动，待独立复验。

## Deliverables

| Path | What |
|---|---|
| `skills/teamsmith/scripts/lib/cmd-watch.sh` | 对每个状态根只核验一次打开的 `bg` 目录，遍历其平坦记录；再次指向同一目录不重读，路径后来换指也不改变这一轮的读取对象。 |
| `skills/teamsmith/scripts/lib/cmd-bg.sh` | 共用平坦名称和正规文件检查；Pulse 在已核验的目录内跳过每条记录的重复路径解析。仍用原来的一次文件读取及同一份 PID、启动指纹、实时进程组核对；`bg list/stop` 未传入目录描述符，照旧完整解析，提示、退出码和发信号代码不改。 |

产品提交 `7c669df6dff7ada35ff6bda953f088418888544e`。普通已结束记录不再各自启动四次 `realpath` 和一次 `dirname`；仍保留一次 `cat`，以保留原读取失败判断。不开新索引、不删历史、不调整刷新或超时。

## Verification evidence / Flip

```sh
bash -n skills/teamsmith/scripts/lib/cmd-bg.sh
bash -n skills/teamsmith/scripts/lib/cmd-watch.sh
git diff --check
# 三条命令以 && 串联执行，全部无输出，退出码 0。
ROOT=/var/tmp/p529-dev-bob.h09Njk
/usr/bin/python3 "$ROOT/run.py" "$ROOT" >"$ROOT/run.log" 2>&1
# 后台作业 p529-p528-sample，退出码 0。
```

`run.py` 改自 P528 的已保存脚本，保持五个注册工作树、2,043 份合成结束记录和一份由原 §41 助手生成的活作业记录。旧版 `d7d8b866` 与修正版用同一个私有仓库、同一组记录和同一个活进程；两侧均调用原有 bundle 的 `--print`。作业发起于 `alpha`，实际在项目根执行，无 Pi 窗口；读取器不启动 tmux 或巡检。退出后保留所有输入记录。原计时只供参考，未改产品时限或设置测试通过时限。

```text
END before-frame ... rc=0 elapsed=15.111s bytes=779 state_unchanged=True
END fixed-agents-live ... rc=0 elapsed=5.676s bytes=1044 state_unchanged=True
END fixed-frame-live ... rc=0 elapsed=5.834s bytes=1158 state_unchanged=True
ENDED 9525 rc=-15 record_still_present=True records=2044
END fixed-agents-ended ... rc=0 elapsed=6.180s bytes=1022 state_unchanged=True
END fixed-frame-ended ... rc=0 elapsed=6.132s bytes=1153 state_unchanged=True
FRAME before-frame rows= jobs={}
FRAME fixed-frame-live rows=alpha,beta,gamma,delta,epsilon jobs={'alpha': 1}
FRAME fixed-frame-ended rows=alpha,beta,gamma,delta,epsilon jobs={}
P529 isolated sample: PASS; no time used as a pass criterion
```

旧页面 `before-frame.stdout` 第 9 行为 `—`；`fixed-frame-live.stdout` 的 `alpha` 行显示 `无窗口 · 后台作业 1`，另四行不带计数；`fixed-frame-ended.stdout` 五行均不带计数。五份标准错误均为空。完整命令、原始标准输出、标准错误与进程采样保留于 `/var/tmp/p529-dev-bob.h09Njk/`，待 PM 收存。`run.log` SHA-256 `68966a00a1b29535b55cc3d72931d0f393df0378207cc9d3df194e732dfc0ecd`；`run.py` SHA-256 `80fd6840aed8893268951e1b8aaaecb3a908af33f2dab0d6b2166c5b95563be0`。回放时为脚本另建空的 `mktemp -d -p /var/tmp p529-dev-bob.XXXXXX` 根并从本任务工作树运行；不要重用已有现场。

## Decisions and verification boundary

- 保留 §41 的原有用例。它验证代理块和窗口退出等情况，但不渲染整页，单把 2,044 份历史加进去不能复现旧页面只显示 `—`。按任务书允许的替代路径，独立者复用 P528 私有样本做整页对照，不为此扩展 §41。
- 本单挂靠 `openspec/specs/panel/spec.md#Frame assembly is asynchronous, cached and never blocks input`；不新增或修改 OpenSpec，不给独立验收评分。真实页面、§41、`bg list/stop` 及完整套件未由作者运行。上述回放不单独覆盖错误目录、软链、非正规文件、冲突归属等反例；时长也不外推至真实项目。
- Ledger ban：**未运行**。P529 任务书限定作者运行 `bash -n`、`git diff --check` 和一次私有样本，不将账本扫描记为已通过。

## Suggested next steps

独立者核验固定产品提交的真实页面前后、§41 与相应 `stop/list`，重点检查错误目录与记录不能借用，以及当窗口退出但作业仍活时仍显示。独立复验后由 PM 决定合并和重启真实 Pulse。
