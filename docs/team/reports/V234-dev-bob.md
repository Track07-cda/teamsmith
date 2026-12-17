# V234 · P551 普通验收和清理独立静态审查

agent: dev-bob · status: FAIL（静态） · time: 2026-12-17T07:03Z
branch: `task/V234-cleanup-runtime-review` · PR/MR: -

**1.1 未发现新增问题；1.2 退回。** 从 A 指定 B 做磁盘检查，打印的清理命令却会选 A；用软链接指定临时目录，可能把仍登记、仍在使用的检出当成可删除目录。维护自检也不能据此放行。以下为源码反例，不是已经发生的删除或实测结果。

## Deliverables / 原件

仅 `docs/team/reports/V234-dev-bob.md`。依据为本任务树 `e2b99130` 的 P551、V234、P551-scope、D294/295/300、已接受方案及 `openspec/changes/separate-maintenance-tests/`；产品及作者报告单独取 PM 固定检出 `01ad2ea5e57fae58cebf4f9d16155db6890cf15a`，相对 `f07f18bf`。下称 `H` = `skills/teamsmith/tests/tmp-hygiene.sh`，`C` = 同目录 `tmp-hygiene-checks.sh`，其他脚本相对 `skills/teamsmith/{scripts/lib,tests}/`。

## OpenSpec assessment

- **Completeness**：1.1 的前置提交、估计读取和范围见作者报告及差异；1.2 已拆出助手，但调用项目、删除边界和原检查未完整保留。未找到生成的 `.pi/prompts/opsx-verify.md` 和 `.pi/skills/openspec-verify-change/SKILL.md`，按 `references/openspec.md` §6 作等价的限定静态审查。
- **Correctness**：`cmd-review.sh:1130–33,1360–73` 仅非空 `TEAM_SMOKE_LOCK` 才查原两文件，普通项目记录 `0/0/0`；`gate-lock.sh:783–96` 缺套件亦返回这组值，`:726–39` 等待由心跳而非估值决定。`cmd-review.sh:1185–1355,1374–1429,1437–68` 的复用、排队、内层拒绝、计时和在 `revdir` 唯一执行 `bash -c "$TEAM_GATES"` 的路径没改，未加旧命令替换或失败重跑。不代验 P545。
- **Coherence**：`cmd-agents.sh:716–28,1380–91` 的命令替换沿用当前上下文；`cmd-status.sh:1497,1510–45,1583–92` 和 `cmd-watch.sh:878–96` 也调用同一解析器。`common.sh:85–105` 有项目时按主树和项目名命名；`tests/lib/tmp-root.sh:165–85` 无项目上下文仍用源码仓库。H:65–103 正常只需运行库；H:1061–77 未带助手时，正常的 `--sweep --tmux-sockets` 在 :859–64 先拒绝，实际 TERM/unlink 在 C:29–48。没有据此认定实际包内容或所有错误路径合格。

## CRITICAL · 运行路径

**R1｜新命令可能清理另一项目。** `scripts/team:60–77` 把 `--root B` 交给身份解析，不会切换目录；`common.sh:980,1027–30` 的 `TEAM_CWD` 仍是 A，`TEAM_ROOT` 才是 B。`:4495–4507` 却优先打印 `--root A`，同时可能把 B 的临时目录带过去。两项目共享一个目录时，H:71–95 会按 A 证明并删除 A 的残留；旧根两条命令也复用该生成器。改用已解析工作树；显式相对配置在原调用目录解析为绝对路径再传，不能进 B 后重新解释。`TEAM_CONFIG_FILE` 环境选项也须验证：H:76–83 只检查命令行值，`common.sh:929–33,993,1014–19` 找不到或加载失败仍可用默认值；在这组入口点名停止。另一个新差异是 `--sweep --root B` 或 `--sweep --config …` 被 H:52–63,848–56 静默忽略；不支持后置就拒绝，不能按当前目录删。

**R2｜登记与占用比对不是同一条物理路径（旧问题未消除）。** 临时目录用软链接 L 指向 D，实际登记 `D/review-T1`，记录已提交。H:94 用逻辑 `pwd` 留下 L；:514–21 的公共 Git 目录仍相同，但 :435–40 拿 `L/review-T1` 精确匹配 D 的登记行，:185–202 又用 L 过滤 `/proc` 的物理路径。达到年龄就可能走 :1042 的递归删除。`4e5bf43b` 确实把 Git 非零退出分成第三态，并在 :463–70 保留空格，但 :439 的 `printf | grep -q` 在 `pipefail` 下遇大清单提前命中、上游 SIGPIPE，或 grep 本身失败，都仍当成无登记。统一按物理路径比对，完整读取成功的登记结果，在 shell 内逐行匹配；不确定不得给出无登记结论。

**R3｜Git 成功不等于该目录就是检出（旧判据残留）。** `4e5bf43b` 已去掉残损 gitdir 的文本回退，但 H:510–21 只要求 `.git` 存在且公共目录相同。项目内临时基准下的 `review-T1/.git/` 是空目录时，Git 可向上找到项目本身；有本地同名已提交记录就可能删除无关联目录。另如父进程导出指向 A 的 `GIT_DIR`，`git -C` 也不能保证查到 B 检出自己的归属。限定 Git 查询到目标本身、核对物理顶层等于该候选并排除外部 Git 定位变量；主仓库查询失败也不能按 :478–80 猜 `.git`。有登记但 `.git` 丢失时，:510–12,673–74 在查登记前便跳过，至少应按明确登记给保留与处理提示，不能递归删除。

**R4｜查不清占用仍可删（旧扫描保留）。** H:179–211 只要 `/proc/1` 存在便可返回成功；例如扫描环境没有 `readlink`，所有 cwd、exe、fd 查询都变空，仍不走 lsof，:919–33 会把已占用目录列作可回收。`lsof` 失败无输出则 :217–19,920–23 当普通占用，可能返回 0 而非无法核实。至少先证明所选机制可实际读取；区分已退出、确有占用及无法读取，不能把扫描失效当空结果，无法建立证明时保留并报 3。

**R5｜预览和维护选项可被吃掉。** H:848–57 的旧 `--age` 分支无条件吞掉下一参数，非法值恢复 30。`--sweep --age --dry-run` 能真删；普通包 `--sweep --age --tmux-sockets` 则绕过新 :860 拒绝。拒绝缺值、非法值和未知参数，进入计划前完成解析。另 H:1067–69 转交源码助手前已消费 `--config`，重新起 Bash 时非导出的配置选择丢失，可能扫默认配置的目录；保留原选择并避免重复加载。`--status` 的旧 `prune` 命令 :820 仍用 `%s`，项目名含空格不可照用，和 :982 一并使用独立的 `%q` 命令行。

**R6｜维护自检可能脱离私有样本（新增）。** `4e5bf43b` 的 C:331–41 每次 `mktemp -d`，解决了复用同一链接目录的问题。但 :424–29 把路径直接拼成 `. "路径"`，不核对插入是否命中，也不要求载入成功；新 Bash 在 :5 只有 `-uo pipefail`。比如临时路径里有字面 `$HOME`，生成的源码会再次展开它，找不到私有文件仍能继续。:345–55 的私有 socket 和假 server 替代因此可能都没装上，:860 的显式清理就使用 H:578–661 的真实环境，C:34,41 能发信号和删 socket。改为传路径参数或固定相对副本位置，加载不成功立即退出，启用显式操作前必须证实只指向本次私有样本。不要在当前版本运行该自检。

**R7｜原自检必经的默认目录检查已不能调用助手（新增）。** C:331 的 `_hy` 是 shell 函数，:663,666 却用外部 `env … _hy` 寻找可执行文件；正常环境连正例也拿不到 status 首行，反例不再证明计算错了目录。基线 H:1608,1611 是 `env … bash "$me"`。在子 shell 内 unset 后直接调函数，先检查实际退出及首行，再比对同一私有项目的预期；不要让自动读取的项目配置改变默认场景。

**R8｜源码显式清理可能误删仍监听的 socket（原有识别逻辑迁入新分工）。** H:587–607 的 `ss -xlH` 按空格只取第 5 列，含空格的监听路径与完整路径永远不等。非 default、满足年龄时，C:40–42 可把它当残留解除链接。用可完整比较的监听地址，无法解析时保留。这与正常无开关路径不调用 C 的动作是两件事。

## WARNING

- **W1 · 复制命令不能完全重放选择。** `common.sh:4495–4507` 只保留非空的 `TMPDIR` 或 `TEAM_TMP_ROOT`，未带上本次 `TEAM_DOCS_DIR` 覆盖。操作者临时去掉通常已导出的 `TMPDIR` 做诊断，随后在原 shell 粘贴配置或默认路线，`:4240–43` 会重新选回环境目录；记录目录同理。保留有效覆盖和必要的 unset，旧基准只替换本次 `TMPDIR`。H:936–38 的 sweep 也缺 `source=` 和项目，:886–93,932–33 丢掉已提交记录的路径和状态，:665–78 丢掉正向归属理由。打印实际所用的来源、项目和逐条证据，才能在删除前复核。H:807 沿用 `$BASE` 推测锁位置，与 `gate-lock.sh:74–75` 无 `TMPDIR` 时的冻结路径不同；读已有函数，不搬锁。
- **W2 · 现行混合清理和文字要求冲突，交 PM 处理。** 变更 `specs/verification/spec.md` 的 `The sweep proves occupancy…` 对未提交记录写的是 exit 3、nothing deleted。H:885–94,1016–42 与基线一样只拒该条；`smoke.sh:23093–23115`、C:810–25 明确要求记录缺失的本地检出旁边两个合格目录仍删、返回 0。保留外仓库和无证目录不妨碍其它目录这一已决规则；不要把它当作已决定了本地记录失败的混合情形，也不要自行删掉原断言。
- **W3 · 三个测试反例不能单独证明目标。** `smoke.sh:3893` 的 §6b 从核对脚本、清单和回收降成只找 `--sweep --dry-run`，移除脚本名、清单和真正回收行仍可过；在原判断中逐行比对三条命令。§40 `:23119–29` 新建外仓库 worktree 失败后继续，`touch` 可创建普通文件，`! -d` 也算“被删”，而 `P122_FLIP_RC` 只用于失败消息；先确认创建、归属和记录均成功，再判预期退出及目录消失。C:875–87 的外仓库台账只有头没有条目，删除仓库比较后仍可因缺条目跳过；`:374–75` 又一次绕过全部台账判断。用路径/run 均匹配而仅仓库不同的对照，明确要求 `[foreign]`。C:542–44 无占用证据也只看 3 和目录在，归属失败即可误过，应核真实拒绝原因。均可替换原判断，不增组。
- **W4 · 自检替换了本应核验的扫描范围。** C:356–59 总是覆写 `_ho_roots`，:930–36 即使 H:267–82 漏掉旧根也可通过；仅在 :939 后需要限制计数时才覆盖。当前 C:909–25 还依赖孤儿由 PID 1 收养，不能把有其它收养进程的环境直接当作等价场景。

## SUGGESTION / 后续验证入口

- §34c `smoke.sh:21093–21106,21147–77` 两仓库仍分开写 run，`--root` 选第一仓库后仍要求第二个点名 foreign、第一个进候选；与 `tmp-root.sh:178–85` 六列记录相符。循环清单 66–69 改指 C:761,864,916,923，同序同上限；`section-paths.tsv` 的 40 行已加助手。
- `cmd-docs.sh:168–72` 只转交参数。`section-paths.tsv:57`、`smoke.sh:984–88,1070–91,22819` 表明 `--select 40` 本身不够；以后获准时须在私有环境另设 `TEAM_META=1` 并核对段内输出。`:23159–71` 还会另起 §15，显式使用子目录 `probe.lock`；父锁、默认/旧根、配置和 `tmp_root_socket_dir` 的短路径回退（`tmp-root.sh:75–85`）也需先证实隔离。§40 调用助手的 lint/docs，不调用整个 `--self-test`，不能据它认定 C:531–44 不可读取占用、:725–54 登记与记录、:860 显式 tmux 已跑。

## Verification evidence

以下 Git 命令以 `git -C <固定检出>` 执行，省略机器路径。另静态逐段读取了上述文件、基线原文和 `4e5bf43b` 两份差异。

```text
$ git --no-optional-locks status --porcelain   # 审阅前
（无输出）
$ git rev-parse HEAD
01ad2ea5e57fae58cebf4f9d16155db6890cf15a
$ git diff --check f07f18bf HEAD
（无输出）
diff_rc=0
$ git diff --shortstat f07f18bf HEAD
 10 files changed, 1440 insertions(+), 1105 deletions(-)
$ git diff --name-only f07f18bf HEAD
docs/team/reports/P551-dev2.md
skills/teamsmith/scripts/lib/cmd-review.sh
skills/teamsmith/scripts/lib/cmd-status.sh
skills/teamsmith/scripts/lib/common.sh
skills/teamsmith/tests/lib/tmp-root.sh
skills/teamsmith/tests/loop-inventory.tsv
skills/teamsmith/tests/section-paths.tsv
skills/teamsmith/tests/smoke.sh
skills/teamsmith/tests/tmp-hygiene-checks.sh
skills/teamsmith/tests/tmp-hygiene.sh
$ git --no-optional-locks status --porcelain   # 审阅后
（无输出）
status_rc=0
```

## Final assessment / Decisions and deviations

**FAIL，仅静态。** CRITICAL 8 · WARNING 4 · SUGGESTION 0。范围符合 P551 及四行补授权，未改锁文件实现。V234 禁止运行校验和行为命令；ledger-ban、OpenSpec 校验、team review、脚本、打包安装、清理、实际进程/终端操作、正反例及翻转均未执行，无通过声明；未审 P552、P553 和整包。未偏离任务书。

BLOCKED: 请 PM 将上述运行与自检问题交回 P551 实施人，先解决可能跨项目删除及自检越界的问题，明确 W2 后再安排固定版本的静态复核与私有行为验证；不据本报告执行任何清理。

## P554 / W2 专项复核 · PASS（仅文字，首轮 P551 整体仍为 FAIL）

**W2 的两种结果已写清，符合 P122 已定范围。** `openspec/changes/separate-maintenance-tests/specs/verification/spec.md:152–158,183–189` 保留原场景名：已证实属于本项目的检出，若配置的验收记录缺失、不在 HEAD 或有未提交修改，均保留该检出，列明检出、记录路径和原因。只有该项时不删、返回 3；整次安全检查通过且另有两个独立合格目录时，仅删那两个、返回 0。`:94–96,114–118,139–151,156–163` 仍要求预览不删，无法核实占用时全部保留并返回 3；其他项目、归属未证实、已占用、已登记的目录和锁仍受保护。没有恢复以同名记录证明归属的做法。

依据：`docs/team/tasks/P122-tmp-sweep-fix.md:26,37–38,52–53` 明确废止一项拒绝阻止全部清理；`docs/team/reports/P122-dev-bob.md:104–111` 的对照正是本地记录缺失、另两项合格，不只涉及其他项目。候选旧脚本 `skills/teamsmith/tests/tmp-hygiene.sh:463–476,1194–1205,1315–1343,1745–1759` 也分别处理记录状态和整次结果；只作历史对照，不是本次行为验收。正式规格 `openspec/specs/verification/spec.md:957–958,984–988` 仍是原文，本次仅澄清变更稿。

固定检出 `93d44427 → aa0826b1423987ff6b48e317f4bbc1291cd3a878`：前后 `git --no-optional-locks status --porcelain`、`git diff --check 93d44427 HEAD` 均无输出、退出 0。`git diff --name-only 93d44427 HEAD` 仅上述变更稿和 `docs/team/reports/P554-dev.md`；逐段对照差异，符合 `docs/team/tasks/P554-cleanup-record-scope.md:14–18`。未重跑作者校验，未运行产品、测试或清理，未复审 P551 返修。
