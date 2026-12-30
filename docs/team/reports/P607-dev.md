# P607 · 补齐 0.5.2 的等待和文件对应清单

agent: dev   status: 静态核查完成，待 V274 实测   time: 2026-12-30 UTC

branch: `task/P607-release-052-test-inventories`   PR/MR: -

补了 3 处已有退出条件的等待，给 15b、12k 补了 7 个文件的 11 处引用。未改产品、测试程序、检查范围或跳过条件。**未运行自检，不能据此判定失败已消除。**

## 交付与来源

| 提交 | 路径 | 变动 |
|---|---|---|
| `ba4769ff` | `skills/teamsmith/tests/loop-inventory.tsv:44–45,94` | 仅插入三行；88 + 3 = 91，均用 `cap=` 对照源码 |
| `4b9a0c69` | `skills/teamsmith/tests/section-paths.tsv:111,155` | 原匹配后追加 6 + 1 个精确路径，依据列用实际读取内容替换旧计数；行序、前置组和表头不变 |

依据 PM 的 P607 任务书、`reviews/release-0.5.2.md:180–185` 及本分支 `openspec/specs/verification/spec.md:1095–1117,1177–1239`。无新 change，以下仅核对这两项已有要求。源码行号相对 `skills/teamsmith/tests/`，起点 `9fe6c485a71ee4c7d77f266211caa96049186907`，两表提交 `4b9a0c69eaa1b44c071ca486a189f2346e29724c`，树 `22a6d6bc155f1b4edde9624ae73993a8f9a380b6`。

## 等待顺序与上限

- `section-guard.sh:44–105` 按文件内次序配对，不按历史行号；`lib/loop-scan.awk:102–112` 提供循环全文供上限比对。`flip-p310-lock.sh:257–269,289–295` 在退出码文件出现时结束等待，否则每次比较当前秒数减 `t0` 与 `tmo`，到限记 timeout、返回 4。默认 120 秒，允许传参，379 行传 600；表中核对实际比较式，不把默认值当固定上限。
- `smoke.sh:9687` 的 `R_WAIT` 与 `10508` 的 `ticks` 之间漏了两处。`9965–9971` 最多 150 轮，窗口 ID 消失即退出，查询失败或到限仍在则报错；`9972–9977` 最多 100 轮，旧 PID 不再可探测即退出，仍可探测且状态不是 Z 则报错。两次均从 0 单独计数，分别每轮休眠 0.2、0.1 秒，不等同于固定墙钟时长。
- 因此首处错配在 9966，末尾 `27344` 的 `P55_W` 和 `30656` 的 `P238_FLIP_PID` 在旧表 64–65 行已有对应项，现为 66–67。`section-guard.sh:85–91` 只把超出旧行数的尾项列作未登记，不能重复补尾项。

## 文件对应与选测影响

`section-select.sh:851–897,979–1010` 按段逐行核对识别出的真实路径。两段范围为 `smoke.sh:10887–12392,22763–22857`。下表除根 README 外均相对 `skills/teamsmith/`，七项均在本分支 Git 清单中。

| 组 | 路径 | smoke.sh 引用与用途 |
|---|---|---|
| 15b | `scripts/panel/draft-send.sh` | 11436、11444、11457：导入失败、空草稿、同名变量 |
| 15b | `tests/tmp-hygiene.sh` | 11463：错误配置下查询状态 |
| 15b | `scripts/panel/panel.js` | 11801、11802、11865：存在性、运行和文件内容 |
| 15b | `scripts/panel/src/data.ts`、`scripts/panel/src/main.tsx` | 11865 各一次，11867–11875 核对配置参数传递 |
| 15b | 根 `README.md` | 12388 点名，12389–12390 实际核存在及 review 用法；不是 `skills/README.md` |
| 12k | `templates/task.md.tmpl` | 22772：核对带理由的 infra 锚示例 |

- 按表静态推导：前六个文件原已有其它组承接（如第 140 行的面板目录、第 63 行的清理脚本、第 59 行的 README），现在还直接选 15b。它仍要求 `2,3b,5`，3b 另需 4、5（第 71、73、76–77 行）。任务模板原有 6d、15b 等承接（81、111 行），现在还选 12k，后者无额外前置。七项均不是从全跑变为少跑；与已有选择重合时不重复计算。`--floor` 原本含这两组，`--select` 的前置关系未改。依据 `section-select.sh:392–431,672–745`，未测实际组合。
- `smoke.sh:25602–25654` 的故意删行、改窄路径、插入未声明文件及 docs、outbox、未知路径样例不以这七个文件为输入；`checkout-shape-probe.sh:561–580` 显式选择 12k，未改其 AGENTS 条件。`smoke.sh:11862–11865` 仅面板运行分支可条件跳过，随后仍读源码与运行包。跳过不计通过。
- 另报 PM：这 11 处以外，15b 还通过别名 `W1_SKILL` 直接读 `scripts/lib/common.sh`（11273、11924、12361），12k 通过公共 `p24_read` 调用其中的 `team_task_anchor`（2103–2105、22793、22806；`scripts/lib/common.sh:6322`）。两行未直接声明该文件，别名和公共函数不在上述逐行识别内。未据此扩大本次七项修正；建议另核只改该文件时是否应直接选这两组，不把未运行的选测说成已漏跑。

## 实际命令与结果

```text
$ export TMPDIR=/var/tmp GIT_OPTIONAL_LOCKS=0
$ pwd && git branch --show-current && git status --short
…/.worktrees/dev
task/P607-release-052-test-inventories
$ git rev-parse HEAD 'HEAD^{tree}'
9fe6c485a71ee4c7d77f266211caa96049186907
1376a9d7af0cb9be6f9e20ba215dc0e9ecdb3e3b
$ git diff --check 9fe6c485a
$ git diff --stat 9fe6c485a
 2 files changed, 5 insertions(+), 2 deletions(-)
$ git diff --cached --check
$ git diff --cached --name-only
skills/teamsmith/tests/section-paths.tsv
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=…/.worktrees/dev scope=published files=3675 hits=0 names=ok user=resolved
rc=0
```

以上为首次定位与第二笔提交前的输出；第一笔仅暂存 `skills/teamsmith/tests/loop-inventory.tsv`，`1 file changed, 3 insertions(+)`。两次目录和分支一致，差异检查无输出且退出 0，名单均为 3675 文件、0 命中、退出 0。

报告加入后，暂存清单只有 `docs/team/reports/P607-dev.md`，同一名单命令输出 `scope=published files=3676 hits=0 names=ok user=resolved`，退出 0。

## 失败证据与下一步

失败基线仅引发布记录：`2026-12-30T13-38-50Z.log:63,66,69,88,90,102`，`p70-loop-green.log:1–4,70–72` 为 88 对 91，`p98-check.log:8–18` 为 11 处未声明。未接触验收原件，未执行测试、翻转、OpenSpec 验证或发布操作。按任务书只交静态证据，不作独立验收结论。

请 V274 保留旧失败记录，按 PM 授权复核 0e 的干净副本、故意新增等待及恢复（`smoke.sh:2503–2525`），36 的原表、副本、改坏前后对照（25573–25634），并核七个单文件选择、原有前置组及各项跳过原因。其余自检、性能及发布状态以独立记录为准。

## 14:08 UTC 续修 · 只改 common.sh 时补选 15b、12k

前文提出的漏选已由 V274 在 `c20eb5f42` 证实。按 `docs/team/reports/V274-verify.md:292–309` 的查询 01，只改 `skills/teamsmith/scripts/lib/common.sh` 选出 53 组，已有 2、3b、4、5，却没有 15b、12k；02–08 的七项均选中目标组。该记录只证明修前选择结果，不是测试通过。

`8ae8a1768ab8453556caff046da2251ab62c2a52` 仅改 `skills/teamsmith/tests/section-paths.tsv` 两行，各在原路径末尾追加上述精确文件名及读取依据。第 111 行 15b 通过 `W1_SKILL` 直接加载该库并调用 `team_load_config`（`smoke.sh:11273,11924–11925,12361`）；第 155 行 12k 通过 `p24_read` 加载该库并调用 `team_task_anchor`（`2103–2105,22793,22806`）。原匹配顺序、前置、表头及其它行不变，未动等待清单和脚本。

```text
$ export TMPDIR=/var/tmp GIT_OPTIONAL_LOCKS=0
$ pwd && git branch --show-current && git status --short
…/.worktrees/dev
task/P607-release-052-test-inventories
$ git rev-parse HEAD 'HEAD^{tree}'
c20eb5f4260b26b157c0e420458916ae803b2403
48bcba5eaa7c86a88286348e36c30627052274af
$ git diff --check c20eb5f42
$ git diff --stat c20eb5f42
 1 file changed, 2 insertions(+), 2 deletions(-)
$ git diff --cached --check
$ git diff --cached --name-only
skills/teamsmith/tests/section-paths.tsv
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=…/.worktrees/dev scope=published files=3676 hits=0 names=ok user=resolved
```

以上为续修起点与清单提交前结果，均退出 0。本人未运行选择器或测试。请 V274 在新独立副本对比查询 01 的完整列表，核原 53 组逐项保留且仅新增 15b、12k，两组均直接匹配该文件。原自检另收，不以预期 55 组代替实测。
