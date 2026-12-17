# V235 · 普通安装包与维护工具分离

## 11:48 UTC 续项 · dev 实际合入版

**原验证者复核通过。** `2ee57ce69f88c93b3e18d4b19e175289e6e77d10` 与候选交付的完整改动一致；原生 P555 在合入版本实际核过身份、项目锁和 26/26 个文件。候选实包、安装及合入版 120 项文件的内容和模式一致，可沿用 1.1–3.4 证据。未发现合入引入的新问题。交 PM 核原件和完成条件，未勾清单、写中央记录、定稿或发布。

### 合入前提与实物核实

- PM 独立检出 `/var/tmp/p555-merged.DxWiHm`，唯一父 `5818636ae17be110ab2856b9b5d0bb9214f6dee0`，树 `ae6e3f95cbac5c096fc3695782c95f31415580be`，与候选 `/var/tmp/p555-review.cso7oR` 均干净。完整库 `git merge-base 120e5b49 2ee57ce6^` 为 e4b614c2；`git diff --check HEAD^ HEAD` 退出 0。分别对 e4b614c2→120e5b49 和 5818636a→2ee57ce6 执行 `git diff --binary`、`git diff --raw --no-abbrev`，两对 cmp 均相同，26 项 +3066/−1372，补丁 SHA256 `c0109afa66feff0983b7ddfd40b29dc7b8385185cdf49e2a2cb1be4cd254e93e`。两完整检出逐文件 cmp、stat 实际 23 份 0600、3 份 0700 一致。
- 两棵完整树不同。父线 49 次记录提交的合计补丁与 120e5b49→2ee57ce6 的二进制补丁逐字节相同：仅 docs/team 的 BOARD、OWNERSHIP、V235 报告、P553/P555/V235 reviews 和 P551/P555/V235 任务书。排除 docs/team 后 `git diff --exit-code` 空、0。两版 openspec 树同 `e22484e866b76b15b916c80540562955b87685dd`；候选 `b90cd7d4` 的 D226 普通校验 21/21、此前 strict 4/21 均按原样保留，未再执行规格校验。
- 只读重核 `dea85509` 的原包（11:17 节 T）。`pack.ok` baab277b…、`package.sha256` 均核过，原 tgz `1be66d4f882c7d3579c5e6c3e4fd4a59cc7a3baba771dd7c517a0b1e85180769`。Python tarfile 逐成员核普通文件、无重名；排序路径与两张清单 c0d293e4… 相同，逐项比较原包、原实装遍历、候选源和合入源，120/120 字节及模式完全相同（109 份 0600、11 份 0700）。按排序路径记录八进制模式、SHA256、路径，重建 `package.index` 与候选摘要一致。package.json、.npmignore、skills、bin、安装器及顶层说明/许可均未变，九处项目记录不在包内；不是新打包。

### 实际原生复核与交付原件

`team_bg_run` 一次，唤醒后 `team_bg_wait V235-merged`，10.8 秒、0。新 0700 私有根；仅从独立检出本地 file 取合入版单提交、无远端与借用对象。原件 **宿主 `/var/tmp/v235-merged-private.VZNFFH/evidence/merged`**（本环境加 /run/host）。`sha256sum -c merged.ok && sha256sum -c binding` 12+12 项 OK，路径、内容摘要、权限三对清单分别 cmp 相同。

```text
bash /var/tmp/v235-merged.MjkQgP/run.sh merged 1b62831cf740e68598f9bd5595ceea6878d84ce9c2a33f6a81457874515fdbd7
bash /work/skills/teamsmith/scripts/team review P555 --dir /work --branch 2ee57ce69f88c93b3e18d4b19e175289e6e77d10
python3 -I -B /e/observe.py 2ee57ce69f88c93b3e18d4b19e175289e6e77d10 ae6e3f95cbac5c096fc3695782c95f31415580be && sha256sum -c /e/candidate.sha256
review rc= 0
merged=ok
end=2026-12-17T11:50:38Z rc=0
1ee3e4ed76c06b1ac26e2258e1c5173863f9d10a65197524c716023d38fcad1d  merged.ok
61a0d423c540df135069f3e76d86912750f5486ad5341d3c7302f7470aedcfb1  a/docs/team/reviews/P555.md
690db4c406d8b51ee36a2b7ccb4c8e17ec583fd81dadffb6a091202e9cfe8ceb  a/docs/team/reviews/P555-verify.log
69067dcc4624bdeae6d80b10f0b5ddddc301dc8863e383210d67d0c3b7c5ac5c  candidate.paths = merged.paths
3b657be4b342433c2da1654fd49f047cc2e00250655517f1545ada05678eac59  candidate.sha256 = merged.sha256
d47a75a268b245d534c048840126087ee4b28c71e239fa2f519d42be5d0e23ce  candidate.mode = merged.mode
83ee6f6946f33e46616064cfeeaf26a29492cda0d1b4ba9c4dc6d71b17c5919d  package.index
```

- `merged.receipt`、`merged.image`、`merged.log:1–15` 及末段：同镜像 fb553021…，仅 lo、私有 PID、无继承团队和锁环境，四处挂载来源分别 32:446064273（只读 /work）及 32:446069676–678（/e、容器内两临时目录），实际值一致。/work 前后同版同树干净，收取后两份合入检出含忽略项也干净。
- `a/docs/team/reviews/P555.md:3–17` 实际 verify，ran/PASS，整秒用时 0s。对应日志上部为实际提交、树和 A 的私有项目锁，祖先 PID 61 / start 29333787 与持有记录相符，fd 6 FLOCK WRITE inode 446079459；未请求共享锁。其余 26 行均 OK，提取路径与 candidate.paths 逐字节相等。只在 A 内将原受跟踪文件另存 `m/meta/P555.original.md`，摘要 df1b99c9…，与独立检出、只读源的旧记录逐字节相同。新记录仅在 A。

### 合入版完成依据

| 项 | 本次相等性核实后沿用的独立证据 |
|---|---|
| 1.1 | cmd-review、common、锁实现及 Pi 入口未偏离候选；V234 及 `6da739d6` 实装普通项目原命令仅一次。 |
| 1.2 | 清理入口、维护助手、路径表及 smoke 同版；`a069136c`、`65a9ab49`、`3c79eb78` 证实归属、占用和源码专属操作。 |
| 1.3 | doctor、双语帮助、模板及指引同版；`caa0315c`、`6da739d6` 核安装与生成物，perf 只证参数与返回值转交。 |
| 2.1 | .npmignore、install.sh、install-shape 与实际清单相符；`ab57a114` 的正常准备只一次，`dea85509` 的最新实装及本轮四方比对成立。 |
| 3.1 | 见 11:35 表和 `b90cd7d4`：实包、链接/复制、入口、普通 PASS 和旧路径 FAIL 按修订影响复用，非新安装。 |
| 3.2 | `65a9ab49` 所列三批证据覆盖默认、旧目录、自定义与覆盖；旧自定义意外输出未即时停的偏差仍见 `f20e589c`，不用该组证明通过。 |
| 3.3 | `ab57a114` 原清单多余 179 路径、四处单缺项及两个真实故障包；共用判据与故障构造未变。 |
| 3.4 | `96b34031` 保留原 38/4/0，`a069136c` 补四处、3.2 重合项及 `3c79eb78` 补五项；未重跑整段或做性能测量。 |

本次只复核合入版本及可复用前提，未重做行为、打包、安装、清理或执行合并。以下为候选阶段历史记录。


**11:45 UTC · 候选 `120e5b49` 独立验收通过，交 PM 审核。** 按本仓 D226，原生 P555 实际执行 PASS，21/21 项通过。1.1–3.4 依据 11:35 表中分批证据，不是重跑全套。225 条既有警告仍在，11:41 strict FAIL 原件与结论保留。实际合入版仍须本人复核。以下时间段各自记录当时判断，最新证据见末节。

**11:43 UTC · 本仓现行验收依据是 D226 的全库普通校验，结果待取。** 下述 strict 失败保留，不据此要求返工或声称通过；末节仅准备独立的新阶段，未执行。

**11:41 UTC · BLOCKED: 候选 `120e5b49` 原生 P555 验收 FAIL，不建议合入。** 此次 change 通过，严格校验 21 项只通过 4 项。17 份现行规格因 225 条警告失败，包含 init-skill 和 verification；这些文件不在 26 项改动内。1.1–3.4 的分批行为证据仍有效，但不能代替全库严格校验。见末节原件。

**截至 11:33 UTC，候选 3.1–3.4 分批实测证据齐备，交 PM 审核。** 最新 `120e5b49` 普通包 120 个文件与实装一致，自定义目录清理只删获准对象，五项补验符合预期；未变部分沿用原件，见 `dea85509`、`65a9ab49` 及末节。不是新版全量重跑，未执行后续正式 review、规格工具或合入版复核。

## 第一轮 · 静态审查

**静态审查不通过。** 默认链接安装可能因尝试修改已可执行的只读来源而中断；安装检查在确认失败后还可能继续打包，另有两处反例不能证明目标错误。未打包、安装、运行产品、测试或清理；以下是源码可达路径，不是实测故障。

agent: verify · status: BLOCKED（第一轮，静态） · time: 2026-12-17
branch: `task/V235-lean-package-verify` · PR/MR: -

**BLOCKED: 请 PM 将以下四项交回 P555 实施者。** 仅涉及 `install.sh` 与 `skills/teamsmith/tests/install-shape.sh`（下称 I）。不需改 P551/P553，不宜先消耗唯一一次正常打包和安装。

## CRITICAL

1. **可用的链接来源反而装不完。** `README.md:93–102` 默认链接；`install.sh:10,63–71` 在创建链接后，只要目标是文件就 `chmod +x`。例如完整源码以只读方式挂载，或全局包由管理员安装、普通用户可执行但非所有者，用户自己的目标目录可写。`scripts/team` 已有执行位（Git 模式 100755），`chmod` 仍跟随链接改源，遇只读文件系统或无改权限即因 `set -e` 退出，后续 Skill 没装完。旧版同一命令失败不会中断。最小修正：只在文件存在且尚不可执行时补执行位；确需补而失败仍报错。两行都适用，普通包仍不要求存在 smoke。
2. **首次失败不能阻止后续安装和打包。** I:16,55–57,834–858 的 `bad` 只累加，返回成功，直到 :2041–2043 才失败。I:1574 声明失败仍走 :1575；:645–672 先安装才在 :1576 核清单。若实际包多了 `tests/smoke.sh`，两份清单都会报错，但 :1579–1582 继续正常检查，:1774 复用 `ready`，:1823、1832 仍可打两个坏包。更直接的是 :1800–1810 若旧清单意外通过或仅因缺新角色失败，两者都记错后继续 ⑤c；⑤c 意外通过也会继续 ⑥。与 tasks 末段冲突。`normal_state=failed` 只防准备失败重试，不能阻止这些路径。最小修正：在这条验收路径首个必需断言失败即从主进程退出，准备失败也立即停；先核声明、样包清单再安装，正常对照失败不得进入反例。保留失败步骤、原退出和日志（:622–624 的 `if ! npm install` 目前只回 1），不要靠拆成两次脚本调用规避。
3. **⑤b2 弱化了已验的源目录缺失对照。** `8d789b68` 的 I:1676–1686 删除私有源中整个 worker、用该源检查、再恢复。现 I:1779–1789 仅删私有清单，仍把完整 `$tree` 传给 :553–588。若去掉 `mandatory` 中的 worker，`:178–186` 仍从完整源补上，反例照样报缺，但源和包同时少 worker 就漏检。`:1947–1952` 是项目安装提示，不调用清单判据。当前固定列表本身有 worker/config，问题在反例。最小修正：复用私有源副本，同时移走角色目录和对应清单行，传该副本作源，再恢复核对；worker/config 分别点名，不另打包。对应 init-skill 变更条文的 “even if it was omitted from the source under test”。
4. **两份坏包没有证明因指定错误失败。** I:860–866 复制失败也返回 0；:1812–1833 未检查 Python 改写或 `rm/ln` 的结果。若 ⑤c 改写没落地，可能再打一次正常内容；若 ⑥ 只删成一项、建链接失败，仍会打包。:841–845 把 :690–695 的执行位、版本或帮助错误也算作信号入口反例成功，⑤c 甚至可因 :717 的包内缺失而不是 :727 的全局冲突变绿。最小修正：只在两处准备成功且已有四项预期改动时各打一次；沿用 :847 的按原因检查，分别要求全局冲突与包内缺失、点名四个入口，其他失败原样停下。保留两个独立安装位置，不用模拟清单替代。

## WARNING / SUGGESTION

无另列项。权限反例只针对只读或非本人所有且已经可执行的来源；未认定当前机器的挂载、进程读取、`lsof` 或套接字输出有故障。

## Deliverables / Verification evidence

仅 `docs/team/reports/V235-verify.md`。项目记录基准 `6732f959`，核对时 `git diff --name-only HEAD dev -- docs/team` 无差异。产品、三份实施报告及变更条文取 PM 的只读候选，以下省略其 `git -C` 位置参数。

```text
$ git rev-parse HEAD
90f1896d6a642d41cc7b88a40f66ee3490f5814d
$ git --no-optional-locks status --porcelain  # 审查前、后
（均无输出）
$ git diff --check e4b614c2 HEAD
（无输出，退出 0）
$ git diff --shortstat e4b614c2 HEAD
 26 files changed, 2667 insertions(+), 1313 deletions(-)
$ git diff --shortstat 8d789b68 HEAD
 4 files changed, 305 insertions(+), 47 deletions(-)
$ git diff --name-status 8d789b68 HEAD
A docs/team/reports/P555-dev3.md
M install.sh
A skills/teamsmith/.npmignore
M skills/teamsmith/tests/install-shape.sh
```

`git diff --stat` 分段：`e4b614c2 → a72d4fb2` 10 文件、`a72d4fb2 → 8d789b68` 13 文件，交集只有 `skills/teamsmith/tests/smoke.sh`，加上后四份共 26。两组各自的变更文件用 `git diff --name-only` 对 `3ee3b9f7`、`02027a8f` 和候选核对，均只余 smoke。再按 `git diff -U0 <起点> <终点> -- skills/teamsmith/tests/smoke.sh` 顺序逐行比较增删内容，去掉文件头和行号：

| 原始区间 | 候选区间 | 结果 |
|---|---|---|
| `f07f18bf 3ee3b9f7` | `02027a8f HEAD` | 121/121 行相同，§6b、34c、40 |
| `e13736d8 02027a8f` | `a72d4fb2 8d789b68` | 38/38 行相同，§19，前面 §6b 增加 10 行导致位置后移 |

## OpenSpec assessment

工作树与只读候选均无 `.pi/prompts/opsx-verify.md`、`.pi/skills/openspec-verify-change/SKILL.md`，按 `references/openspec.md` §6 作等价静态审查。D300 的 1A、2A 取代提案待决处；依据为已接受方案及 P552/P554 修订、设计、任务、init-skill 和 verification 现行条文及两份变更稿。

- **完整性：** 1.1–1.3 沿用 V234、V233 已审差异，不重复计为新验证。2.1 涉及四份授权文件，未动 `package.json`、Pi、项目复制、锁实现或规格。8 项清单仍未勾选，3.1–3.4 都无本轮运行证据。
- **正确性：** `package.json` 保留 `skills/`、`bin/`、`install.sh` 与一个 `team`，日常 Skill 下 `.npmignore:2–3` 排除 `tests/*` 后只放回 `tmp-hygiene.sh`。I:553–602 的正常包、安装目录与缺项反例共用判据，固定四页加源清单中的 handover，包含包装器、扩展、模板、Pulse、标签及清理入口，排除账本与其他同目录测试。⑤b4 汇总多种原因，明确要求多余维护文件及 smoke 路径，仅缺新页不能通过。未提供原件会 SKIP，不能算通过。未核实际 npm 选取、文件数、大小或哈希。
- **一致性：** `scripts/lib/cmd-review.sh:1131,1360–1373` 仅显式请求才取套件估计；`common.sh:4492–4545` 指向保留入口，`tests/tmp-hygiene.sh:80–95,1043` 的维护转交依赖同目录助手而普通清理加载运行库。`cmd-docs.sh:168–200` 与 `cmd-project.sh:792` 处理被排除的 smoke/perf，符合 V233 的来源区分。安装器和检查路径仍有上述四项，不能接受 2.1。

## 返修后可复用的安排（非执行授权）

1. **先证明隔离。** 由 PM 提供新冻结版和 V222 `package-files.txt` 原件，先核 297 行、SHA-256 `4a074402a7ba8705d6442cc5ec0259634154774562eab1fbc22ced3c8f9af2b7`。用完全私有的仓库与 Git 公共目录、空 HOME/Git/用户及系统 npm 配置、离线缓存、短套接字目录、进程与挂载空间；隔离空间内 `/tmp`、`/var/tmp` 分别映射独占磁盘目录，不能只设 TMPDIR。清掉继承的团队、Git、tmux 与锁持有标记，确认无宿主项目、用户文件、终端或共享锁可达。缺任一条件不开始。
2. **3.1 和 3.3 同一进程。** 返修后直接一次 `TEAM_INSTALL_KEEP=1 TEAM_INSTALL_OLD_PACKAGE_FILES=<原件> bash skills/teamsmith/tests/install-shape.sh pack flip`，不另跑 §39（`smoke.sh:22847–60` 会再调全脚本），也不把 pack 与 flip 分开。I:20–52,66–68,638–674,1575,1774：同一进程成功时正常实包和安装各 1 次，第二次准备只读 `ready`；分两次会重置 `new`。⑤c、⑥ 各 1 包 1 装，合计预期各 3 次，无 dry-run。两者各用自己的目录，:645,669 的局部缓存只覆盖正常包，坏包依靠外层私有 npm 缓存。保存完整输出、三个包与安装日志，正常包另存两份清单、SHA-256、字节数、安装路径和调用次数。I:1332–36,1418–1499 已创建 `starter/{linked,copied}`，会暂移再恢复标签；核恢复后的字节再复用这两个项目和同一含空格安装。不得以 `flip` 的其他源码检查代替实装。
3. **同一普通安装补齐 3.1–3.2。** 检查链接/副本、四页和 handover、`/team`、包装器、两种来源安装器及执行位、实际帮助/失败/doctor/生成说明。在私有 Git 项目按 §10 保留原命令、独立检出 SHA、执行一次的 cwd/状态和记录；普通 review 不传 `TEAM_SMOKE_LOCK`，否则会变成显式请求。另核旧路径失败与配置字节不变。按 §6b 私有读数取得并原样执行打印命令：关联工作树用自定义资料与临时目录，第二仓用默认和旧目录，再验证显式覆盖；比较清单、预览与执行前后目录、占用者、登记、记录、锁及模拟终端，只有归属明确且空闲合格项可删。普通包拒绝整机选项必须早于任何改动。
4. **3.4 先跑原 §40 一次。** 另在私有源码根，以 `TEAM_META=1`、`TEAM_SMOKE_NO_LOCK=1`、两项私有 `TEAM_SMOKE_LOCK`/`SMOKE_LOCK`、独占 TMPDIR 和 `TEAM_META_RECORD_DIR` 调用 `bash skills/teamsmith/scripts/team smoke --select 40 </dev/null`。核 `smoke.sh:1070–1091,22863–64` 实际执行而非 SKIP；`:23221–35,23258,23291` 三次子 §15 取消不取锁，各在自己的基目录用 `probe.lock`，连同伴生文件和日志都须在隔离范围内。复用 lint、文档、doctor、混合回收、外仓登记及默认不动 socket 结果；不能由此认定已验真实占用证据缺失、显式 tmux 或 ledgerrepo。仅补缺项，实际无占用证据须退出 3 且不删。若验 ledgerrepo，按 V234 和 `tmp-hygiene-checks.sh:966–984` 对照正常 3、foreign 和目录保留；改坏须见具体误列、内层 0 和异仓目录确实消失，:978 的未形成或总退出 1 不算。perf claims 只核转交与六项指纹，不是测量。

## Final assessment

CRITICAL 4 · WARNING 0 · SUGGESTION 0。**FAIL 限静态，退回后重新冻结。** 尚未证明隔离，本轮禁止实测；未执行 `team review`、OpenSpec 工具、`ledger-ban.sh`、任何行为检查或翻转，未复核合并版，不作通过、定稿或发布结论。首个必需失败即停，不重复准备，不在原件上改写。

## 第二轮 · aa786531 · FAIL（静态，未实测）

**BLOCKED: 首轮第 2 项还差两处子命令的失败处理，请 PM 只交回 P555 的 `skills/teamsmith/tests/install-shape.sh`（I）。** 第 1、3、4 项的修正成立。正常打包、清单、安装和进入⑤之前的停止路径已改好，但实装命令失败仍可能继续，或者只剩统一的准备错误码。以下是控制流反例，不是本机运行结果。

### CRITICAL 1 · 必要命令与外层判定之间仍会丢退出状态

- **可能继续打坏包。** I:1659、1891–1892、1918 的正常对照和 :904 的坏包都调用 `chk_installed_prefix`。:723–725 取两个 version 的文字，未取退出值；:726–728 的 `diff` 只收到两个 help 的输出，拿不到两个进程的退出。例：安装入口完整写出帮助后被信号中断，`bin/team.mjs` 末尾会返回 `128 + signo`，与直接入口仍可输出相同。此时 `diff` 为 0，:730 继续检查四个入口；在正常对照中可继续打包，在坏包中可把之后的指定故障当成首个失败。即使输出不同也只剩 1。`:885–890` 新加的立即退出只看得到内层函数最终返回。最小修正：在这个共用判定内按顺序分别保存两端 version/help 的输出和退出，首个非零直接带命令与原状态返回，只有均成功后才比较原始输出；保留现有四入口判定。
- **会停，但实际失败状态丢失。** I:1517 是正常实装第一次 `init --copy`。若返回 1，:1390–1396 已将输出写进 `copy-init.log`，但随即调用 :139–143 的 `fail_setup` 固定退出 3；:1661 的 `require_step` 无法再取得 1。:1545–1546 的隐藏标签后恢复命令同样如此。最小修正：在要求成功的 starter 命令调用处保留 `$?`，用已有 `required_fail` 传出步骤、原退出和日志位置；不改真正的准备错误 3，也不把 :1571–1575 等预期非零当失败。这里不要求改写其他检查组。

### 已解决与复用边界

1. **链接安装。** `install.sh:65–71` 仅对存在且尚不可执行的文件补权限。已可执行的链接来源不再被改，普通包缺 smoke 跳过，需要补却失败仍由 `set -e` 停止。
2. **顺序与停止。** 同一次 `pack flip` 先走 I:1652–1664，:879–883 在主进程调用准备函数；:658–704 声明 → 打包 → 清单与哈希 → 清单判定 → 安装 → 实装清单核对，最后才置 `ready`。:619–649 保留 npm 状态与日志。:1660–1662 只在 starter 期间启用 `bad` 立即退出（:56–61），:1415–1420 临时移走的文件通过退出处理恢复。:1775–1839 ①–④ 仍为原累计断言，未变成逐项立即退出；已有失败在⑤构造前终止，不会再打包。:1852 复用 `ready`。:1879–1888 已提供原件而不可读、意外通过或失败原因不符都会在⑤c 前停。未提供原件或缺 npm 仍是 SKIP，故沿用首轮开跑前提；不扩审其他既有检查。
3. **角色缺项。** :1857–1870 针对 worker/config 分别建私有副本，确认源文件存在、删除目录并核对不存在、从正常清单副本删对应行，再把缺项的两个输入同时传给同一判据。须点名该角色，恢复目录后用未改原清单复核；不再依靠完整源发现缺项，不另打包。
4. **坏包。** :917–949、1890–1923 先过同一正常安装对照，再分别核复制、四个普通可执行入口、全局映射回读或四个链接目标，各用独立源、包目录和安装目录。:745–760 产生的缺失与冲突行分别匹配 :902–915 的两种行首及四个名字，部分缺项、错误原因和意外通过均不接受。⑤c 未满足即停，不进入⑥。这里确认的是构造与错误归因，不能替代上面的 version/help 状态检查。

### Verification evidence / Final assessment

只读候选，省略 `git -C` 位置参数。对照首轮报告 `edf1af49` 及作者报告末节。

```text
$ git rev-parse HEAD
aa786531e5ba573fe2ddcbe0f6805cb004701233
$ git --no-optional-locks status --porcelain  # 前、后
（均无输出，退出 0）
$ git diff --check 90f1896d HEAD
（无输出，退出 0）
$ git diff --stat 90f1896d HEAD
docs/team/reports/P555-dev3.md          |  75 ++++++++
install.sh                              |   6 +-
skills/teamsmith/tests/install-shape.sh | 306 +++++++++++++++++++++-----------
3 files changed, 276 insertions(+), 111 deletions(-)
```

本轮 CRITICAL 1 · WARNING 0 · SUGGESTION 0。沿用 1.1–1.3、旧包原件判断和首轮验证安排，不重复走读。未运行产品、脚本、工具校验、ledger-ban、打包、安装、清理、容器或反例；尚未消耗正常包准备次数。修正后只需静态复核上述必要子命令与调用处，再由 PM 安排实测。

## 第三轮 · e3941c18 · PASS（仅静态）

**第二轮剩余两处已解决，可进入隔离准备，尚未实测。** 沿用前两轮已通过项及首轮的 3.1–3.4 安排。未证明环境隔离，不启动打包或安装。

- **正常包和两个坏包的 version/help。** `skills/teamsmith/tests/install-shape.sh:720–758` 每次检查单独建目录，依次保存安装入口和直接入口的 version，再以同样顺序保存 help；各自文件保留合并的标准输出和错误输出，含末尾换行。每次命令后即取状态，非零就点名入口、命令、退出值与输出文件并返回原值；同一命令两端均成功才比较，比较失败返回 1，不进后续检查。正常包 :1686、1918–1919、1945 通过 :909–915、63–69 在主进程按原值终止。⑤c、⑥ 的 :1943、1950 通过 :926–938 核对指定错误开头，前述命令失败不可能匹配。故即使帮助文字完全相同而安装入口非零，也会在 :740–742 结束该检查，⑤c 失败不再开始⑥。
- **初始化、恢复及预期失败。** :1414–1423 将必需命令的输出写进对应日志，直接将退出值、步骤和日志位置交给 `required_fail`。例如 :1543 的 `copy-init` 若退出 1，主进程也退出 1 而不是 3。:1441–1446、1571–1576 仍先在子进程临时移走标签文件，退出时移回；恢复成功保留命令状态，恢复动作自身失败仍退出 3。父进程立即读取状态，非零即停止并标明 `copy-restore.log`。成功时 `rc=0`，:1598–1609 的缺标签反例仍须实得 1、核日志和文件恢复；:1613–1620 的目录冲突另行清零再核 1。两者没有误走要求成功的分支。

### Verification evidence / Final assessment

只读候选，省略 `git -C` 位置参数，核对作者报告末节与 `026c7844` 的两个反例。

```text
$ git rev-parse HEAD
e3941c183e5b08387194dc1d92a411785f4055fd
$ git --no-optional-locks status --porcelain  # 前、后
（均无输出，退出 0）
$ git diff --check aa786531 HEAD
（无输出，退出 0）
$ git diff --stat aa786531 HEAD
docs/team/reports/P555-dev3.md          | 52 +++++++++++++++++++++++++++++++++
skills/teamsmith/tests/install-shape.sh | 45 ++++++++++++++++++++++------
2 files changed, 88 insertions(+), 9 deletions(-)
```

未决 CRITICAL 0 · WARNING 0 · SUGGESTION 0。未执行产品、脚本、工具校验、ledger-ban、打包安装、样例、容器、清理或行为反例；未勾选任务、未复验合入版。后续仍须先核 V222 原件与全部隔离条件，获书面派单后用一次 `pack flip` 留存同一正常安装和日志，不另跑 §39；源码 §40 实际启用一次后只补缺项。

## 09:39 UTC 授权 · 身份与隔离检查一次 · BLOCKED

**BLOCKED: 未证明容器内旧临时目录可用于本次验收。** `V235-identity` 在检查容器内 `/tmp` 时退出 1，已停，未重试。请 PM 核原件，另批一次区分原因的身份检查。前一节静态结论保留，不把这次环境检查失败判为产品故障。

- 本地驱动目录 `/var/tmp/v235.Ss2tHX`；宿主原件 E=`/var/tmp/p555-private.rAdvQk/evidence`，本环境以 `/run/host` 为前缀。`E/identity.receipt` 为完整命令，`identity.image` 为镜像与固定版本，`identity.log` 为容器输出。`run.sh` 的 `bash -n`、`inside.py` 的 Python `ast.parse` 退出 0。随后 `team_bg_run` → 唤醒 → `team_bg_wait V235-identity`，13.8s。原启动命令与输出尾部：

```text
bash /var/tmp/v235.Ss2tHX/run.sh identity 8b697a9f797ef9108e380d44e67dc8c1fa8b0fb9f70b47bd35ba3153d02be610
mount /work ro,relatime
mount /e rw,relatime
disk /e btrfs free_bytes 24934731776 available_inodes 0
identity mismatch: /tmp inherited residue
end=2026-12-17T09:43:25Z rc=1
```

- **已核。** 外层 `run.sh` 在本机独立检出和宿主单独准备的 source 各核 19 个文件摘要，均 OK，含忽略项的状态为空，均为 `e3941c183e5b08387194dc1d92a411785f4055fd`、树 `f8f9de21642709a372998524662acd8d08606b6d`。输入原件 297 行、SHA256 `4a074402a7ba8705d6442cc5ec0259634154774562eab1fbc22ced3c8f9af2b7`。`distrobox-host-exec podman image inspect` 读本机 `fb55302168c01d2e50308c69a69d55285b90b2e6fa2594ac6cc1a3290c7153ce`，用此 ID 禁拉取、断网启动一次。容器 PID 1、UID 1000、无终端、仅 lo，记录了独立命名空间编号；挂载清单除系统项仅有只读 `/work` 和可写 `/e`，没有独立挂载到 `/tmp` 或 `/var/tmp` 的宿主目录。`/e` 的 inode 读数为 0，不据此认定已用尽。
- **首错局限。** `inside.py:35–41` 已通过 `/tmp` 的原路径、可写可进入、非内存文件系统检查。第 39 行把“与 `/` 设备号一致”和“没有 `teamsmith-`、`.teamsmith-`、`review-`、`tmux-` 开头的条目”合为一个判断，打印前未记设备号、文件系统类型与命中条目。失败可能只因设备号不同，也可能是容器原有的同名前缀项，现有证据无法二选一。不能声称看到了真实残留或宿主目录，更不清除任何对象。
- **未核。** 后续 `/var/tmp`、占用取证、工具位置、容器内源与输入复核、空 HOME、Git、离线 npm 缓存与前缀、父子锁及套接字目录均没执行到。`E/` 仅有 `input`、三个绑定文件和 `binding`、`identity.{once,receipt,image,log}`，无 `identity.ok` 或 `i/p/s`，因此后续阶段不能启动。没有运行产品、样本、打包、安装、清理、自检、规格校验、`team review`、锁或 `ledger-ban`。

原件 SHA256：

```text
ba197669abb108b2c7bd6df6e3f5f93b7a26870f3ea144879a37f9bd6506e11c  run.sh
2abf6f330ce81716a13d723ca8e331406dfe875d91f5fce62f12af954acd0146  inside.py
7bea3c44b3b6d42b1133b0c82cd8cf2e8d4d6d0db1936912a0656dd174ea198f  source.sha256
8b697a9f797ef9108e380d44e67dc8c1fa8b0fb9f70b47bd35ba3153d02be610  binding
3eaa0e3536f1491e04c402c14ab00405c209191b8b3071ac27c5f385bffb1680  identity.log
1301526bc3a42895bf69c50b36fd91aef35b63a82afbd785dfaaac7fa5e0ada8  identity.receipt
7960de215ccabae9a3875644ce3e2d51fe1381ab5cca9d164435ba0f448570f4  identity.image
```

**后续待审，未执行。** 保留旧原件和一次性标记，在新授权目录先分开记录 `/`、`/tmp`、`/var/tmp` 的挂载来源、设备、文件系统及同名前缀项的名称与类型，再判定，不能仅删掉现有检查。拟 `bash <新目录>/run.sh identity <新绑定摘要>`。只有隔离证据经 PM 核准后，才分别考虑相同驱动的 `pack` 和 `section40`：前者一次 `bash skills/teamsmith/tests/install-shape.sh pack flip`，后者一次 `TEAM_META=1 bash skills/teamsmith/scripts/team smoke --select 40 </dev/null`，完整环境和前置条件沿用首轮安排；不得直接重用本轮失败入口。

## 09:45 UTC 续项 · 仅交修订差异，未启动

**BLOCKED: 新启动文件已备，等 PM 审查后另派身份检查。** 本轮未执行新旧驱动、启动容器、清理文件或运行任何产品与测试命令。首次退出 1 的证据保留。`ci/Containerfile:65–74` 写 `/tmp/tmux-build.log`，删除的是压缩包与源码目录；普通日志也满足旧 `startswith('tmux-')`。而 `tmp-hygiene.sh:703–709,726–739` 找的是 `tmux-<uid>` 目录内的套接字。首次日志既不能确认该文件存在，也不能证明设备号不同、宿主泄露或存在待清理对象；新方案覆盖两个旧视图，不据此反推旧现场。

本机 `B=/var/tmp/v235-isolated.qmA2VU`，`B/revision.diff` 是相对上节原件的两份 `diff -u`，共 173 行。仅在 B 准备了下列五个文件；`source.sha256` 与旧版比较无输出。宿主新根 `P=/var/tmp/p555-private.rAdvQk/isolated.00Zb7z`；只读 `stat -f -c '%n %T'` 和 `ls -a` 见 `evidence`、`legacy`、`default` 均在 btrfs 上，后两者为空，前者仅 `input`。未在 P 建阶段目录。

```text
8c17e94ef293afc0ad04223e062c4a24066288c9c595bb8a4214cef3a5fa1099  run.sh
a40355fe95c8beecad4cdcb19b56ba16115ae523e12e78b9eb6d4e8b03135fd5  inside.py
7bea3c44b3b6d42b1133b0c82cd8cf2e8d4d6d0db1936912a0656dd174ea198f  source.sha256
81f4fba4a98b8a93445c17a28ba745492498b8c021665d1625cefaea5cc2c71b  binding
876810a1599d3e23ac4e8c8609334d52bc15efb80a27207f9e420185bf37ef92  revision.diff
```

- `run.sh` 各阶段 M=`identity`、`pack`、`section40` 分别独占 `B/M.once` 和 P 下 `evidence/M`、`legacy/M`、`default/M`。必须新建且为空，前序成功记录在容器外校验。仅挂上节 source → `/work:ro` 与上述三个子目录 → `/e:rw`、`/tmp:rw`、`/var/tmp:rw`；只给本次 `/e` 放启动文件、输入副本和本阶段记录，不带入前序现场。保留固定镜像、禁拉取、断网、私有进程、清环境及每次入口的全部身份检查，未改两个实测命令、锁位置或执行顺序。
- `inside.py` 将四处宿主目录的设备号与 inode 一一对照容器视图，要求不同来源、各自单独挂载且没有嵌套、权限和属主一致。记录来源、类型、选项、预期与实际编号，分别核三个可写位置在指定磁盘、可进入、可写；两处临时目录逐项列名后要求完全为空，证据目录核精确内容。原来与 `/` 比设备号的要求不适用于显式挂载，改为与相应宿主私有目录比较，未放宽为空的要求。任一项不符即停，不删除、不重试。
- **工具与只读源。** 本机以 `type -P` 加 `-f`、`-x` 查外层所用 15 个命令，都在 `/usr/bin`，末三项 `date tail grep`。容器内另核 `shutil.which`、常规文件及执行位，含 `install-shape.sh:1579–1582` 精简 PATH 所需的 `cat rmdir` 等，允许 npm 等正常链接；`lsof` 仍非必需，进程占用信息检查保留。未把本机路径检查当成镜像内通过。宿主 source 中 `scripts/team`、`tests/smoke.sh` 及四个信号入口均为 700，候选 `git ls-files -s` 均为 100755，挂载后还要核可执行。`install.sh:70–71` 不再对已可执行来源 chmod；`install-shape.sh:622,638,945–946,1804,1895,2150` 在私有目录产包、安装和变异，真实树前后只查状态。加 `GIT_OPTIONAL_LOCKS=0` 避免状态查询尝试刷新只读索引。`cmd-docs.sh:182–189` 直接调源码 smoke；`smoke.sh:376,1016,1355–1359,2077–2083,23056–23057,23107–23109,23282–23284` 的选段、记录、临时仓库、变异副本和附加工作树在私有目录，不用 `--snapshot`。这是源码核对，未证明挂载后的兼容性。

待审唯一入口（未执行）：`bash /var/tmp/v235-isolated.qmA2VU/run.sh identity 81f4fba4a98b8a93445c17a28ba745492498b8c021665d1625cefaea5cc2c71b`。待核新 `P/evidence/identity/identity.{receipt,image,log,ok}`，不自动进入打包或 §40。

## 09:51 UTC 续项 · 新环境身份与隔离通过，仅此一项

**可交 PM 审核并另派一次 `pack flip`。** 新版 `identity` 首次启动，8.3 秒退出 0，未重试。原失败仍保留，未尝试重现或推断旧现场。未运行产品、打包、安装、§40、清理、自检、`team review` 或取得验收锁；未改驱动或候选。

在本人工作树核 `B/identity.once` 与 P 下三处 `identity` 均不存在、绑定摘要正确、两处候选干净且 19 文件摘要相符后，`team_bg_run` → 唤醒 → `team_bg_wait V235-isolated-identity`。上节 B、P 不变。完整外层记录 `.pi/team/state/bg/V235-isolated-identity.log`，容器原件 `I=P/evidence/identity`；`cd` 至 I 后 `sha256sum -c identity.ok && sha256sum -c binding` 6+3 项均 OK。

```text
bash /var/tmp/v235-isolated.qmA2VU/run.sh identity 81f4fba4a98b8a93445c17a28ba745492498b8c021665d1625cefaea5cc2c71b
source e3941c183e5b08387194dc1d92a411785f4055fd f8f9de21642709a372998524662acd8d08606b6d clean detached depth=1 no remotes/alternates
identity=ok
end=2026-12-17T09:51:57Z rc=0
3afef775f418c0eb9965286b93e8c25b8f18e68d105936508efae9110408bbae  identity.ok
60a9838d59ef016c2dba9fba12329873d11d72fe69c85eba6b97509b13145e07  identity.log
3809ea20b7c46b28a24e6991bab9f0c49682a62d060a5a85c7956272e96dbb31  identity.receipt
6a0a9251a766ce4e152dafd050afbdafe16ef69c7644914f787517b749ae1361  identity.image
5c270c3dd217d4792b459afa951c56de6c4c671809439ebd271b45fa576778f6  V235-isolated-identity.log
```

`identity.image` 的宿主来源与 `identity.log` 四组实际设备号、inode 逐一相同。`identity.receipt` 指定宿主 `/var/tmp` 下的私有子目录；日志的 `root /tmp/p555-private…` 是 btrfs 文件系统内的目录名，核对以实际编号为准。未映射宿主公共临时目录、用户目录或套接字。

| 宿主来源 | 容器目标 | 权限 | 预期 = 实际 | 启动内容 |
|---|---|---|---|---|
| `/var/tmp/p555-private.rAdvQk/source` | `/work` | ro | 32:445791916 | 上述只读独立检出，容器内再核 19 项 OK |
| `P/evidence/identity` | `/e` | rw | 32:445813710 | 仅 4 个绑定相关文件、input、3 个本次记录 |
| `P/legacy/identity` | `/tmp` | rw | 32:445813711 | `initial entries /tmp []` |
| `P/default/identity` | `/var/tmp` | rw | 32:445813712 | `initial entries /var/tmp []` |

- 镜像 `fb55302168c01d2e50308c69a69d55285b90b2e6fa2594ac6cc1a3290c7153ce`，禁拉取；仅 lo、PID 1、UID 1000、无终端，无继承项目、代理或锁变量。Git 仅 file、无系统配置，npm 离线。HOME、TMPDIR、缓存、前缀、套接字分别在 `/e/i/{h,t,cache/npm,prefix,u}`；退出后只读 `find` 见 `i` 下仅 10 个目录，无文件，两个私有临时目录仍空。V222 副本 297 行、SHA256 `4a074402a7ba8705d6442cc5ec0259634154774562eab1fbc22ced3c8f9af2b7`。
- `grep -c '^tool ' identity.log` 为 58，均核文件与执行权限，含 `ss`、`flock`、tmux、Node、npm、Pi 和 OpenSpec；Git 2.47.3、Python 3.13.5，`lsof` 不在，`/proc/self/{cwd,exe,fd/0}` 可读。源码两个入口和四个信号入口均可执行。工具存在不等于已调用其产品功能。
- 后续范围只按驱动和源码核对，不作为本次运行记录：`pack` 用 `/e/p/t`；§40 父进程指定 `/e/s/locks/suite.lock` 且不排队，子进程会清掉 `TEAM_SMOKE_NO_LOCK`，在 `/e/s/t/<run>/{p223-keep/{keep-base,nokeep-base},p314-nosrc-base}` 各用自己的 `probe.lock` 和 `.probe.lock.machine`（`smoke.sh:569,649–652,23220–23232,23290–23291`，`gate-lock.sh:194–197`）。每阶段重新核实新目录和挂载，不复用 `identity` 现场。

待审下一步仅 `bash /var/tmp/v235-isolated.qmA2VU/run.sh pack 81f4fba4a98b8a93445c17a28ba745492498b8c021665d1625cefaea5cc2c71b`；一次 `pack flip` 复用同一正常包和安装，不自动启动 §40。

## 09:53 UTC 续项 · 实包与反例通过，保留同一安装

**本轮获准的 3.1 部分与 3.3 通过：正常候选只打包一次、私有安装一次，两个故障包也各打包、安装一次。** 旧 297 项清单与新 120 项清单按相同包内路径比较，保留 118 项，减去 179 项全在 `skills/teamsmith/tests/` 下，新增 worker、config 两份 `SKILL.md`。正常包实际安装后 120 个文件逐一同名同内容；`tests/` 只保留 `tmp-hygiene.sh`。本轮未执行使用该安装的其余专项或 §40。

执行前核对 `identity.ok` 为 `3afef775…`、两份绑定与输入一致、两处 `e3941c18` 同树且干净，`pack` 四个一次性位置均不存在。原工作树 `team_bg_run` → 唤醒 → `team_bg_wait V235-pack`（58.4 秒）。外层作业日志因容量只保留后段；以下使用**完整**容器原件 `E=/var/tmp/p555-private.rAdvQk/isolated.00Zb7z/evidence/pack`（本机从 `/run/host` 读取），`pack.log` 30,953 字节，从 PID 1 到退出共 246 行。`pack.image`、`pack.receipt`、`pack.log:1–119` 记录同一镜像及候选，`/work` 只读来源 `32:445791916`，三个新可写目录 `/e`、`/tmp`、`/var/tmp` 分别 `32:445817168`、`32:445817169`、`32:445817170`，全部匹配；两个临时目录起初均空，断网、全部身份检查通过后才启动下列命令。`cd` 至 E 后 `sha256sum -c pack.ok && sha256sum -c binding` 九项 OK。

```text
bash /var/tmp/v235-isolated.qmA2VU/run.sh pack 81f4fba4a98b8a93445c17a28ba745492498b8c021665d1625cefaea5cc2c71b
start ['bash', 'skills/teamsmith/tests/install-shape.sh', 'pack', 'flip']
== 结果 ==  ✓ 113  ✗ 0  SKIP 0
保留夹具目录：/e/p/t/teamsmith-install-shape-work-0c9a453f.LSM4MB
exit 0 ['bash', 'skills/teamsmith/tests/install-shape.sh', 'pack', 'flip']
pack=ok
end=2026-12-17T09:54:36Z rc=0
ed877ea7f911ed9ae01033d4879c84d53da56b2bde6e14c3f3d0f55f6dbc1e6a  pack.ok
820759ec176a3cec8cc5d25ecbaa9e534cfea16f268bc80ab3746c01101835ab  pack.log
afa639fe23647a2dbf994f85e68aad11afb3df17461d99ea0c512ab50a0820df  pack.receipt
fe72120e4cb1074e283ce3e259ca6d7dfe6184894dc064855658b2f14c821336  pack.image
```

### 调用次数、体积和落盘位置

`T=E/p/t/teamsmith-install-shape-work-0c9a453f.LSM4MB`。下表包目录与安装目录均相对 T，包文件名均为 `teamsmith-0.5.0.tgz`。用 `find p -name '*-debug-*.log'` 查得恰好六份 npm 11.19.1 日志。读取各自 `verbose argv`、`cwd`、`exit`：三次 `pack` 分别取 `/work`、`T/f-pack-bin-global`、`T/f-pack-symlink`，没有 dry-run；三次 `install --global --prefix … --no-audit --no-fund …` 分别取本行的包，均为 0。正常两份在 `T/npm-cache/_logs`，其余四份在 `E/p/cache/npm/_logs`；文件名为 `2026-12-17T<下表时间>Z-debug-0.log`，时间用下划线分隔。三个包目录各有 `npm-pack.stderr` 和 `npm-i.log`，后者分别为 `added 1 package in 267ms`、`264ms`、`297ms`。

| 包目录 → 安装目录 | pack / install UTC | 文件数 | tgz 字节 | 解包文件字节之和 | 含头和填充的 tar 字节 |
|---|---|---:|---:|---:|---:|
| `normal package` → `normal prefix with spaces` | 09_53_43_547 / 09_53_44_184 | 120 | 1,496,491 | 4,449,781 | 4,542,976 |
| `f-pack-bin-global-prefix-pack` → `f-pack-bin-global-prefix` | 09_54_05_034 / 09_54_05_422 | 118 | 1,491,113 | 4,436,853 | 4,528,128 |
| `f-pack-symlink-prefix-pack` → `f-pack-symlink-prefix` | 09_54_08_545 / 09_54_09_014 | 114 | 1,490,805 | 4,433,946 | 4,521,984 |

只读 `python3 -I -B` 以 `tarfile` 逐成员读取三包，去掉 `package/` 后与各自 `lib/node_modules/teamsmith` 普通文件相对路径和字节比较，三组差异均为空；`gzip.decompress` 长度另列，未用 npm 的 MB 约数。三包 `sha1sum` 与各自 `npm-pack.stderr` 的 shasum 均相同；正常包目录 `sha256sum -c package.sha256` 返回 `teamsmith-0.5.0.tgz: OK`。正常包按路径排序重建的清单与 `package-files.txt`、`installed-files.txt` 逐字节相同（各 4,940 字节）。以下顺序与表相同：

```text
d5ff07b1fc26836b1fe484b8095909c76958f110599ccad2f01094a20a82f19a  normal package/teamsmith-0.5.0.tgz
fe4a667173592039292b310fc531c7282467b4c5969b4a1a3685d99226e04793  f-pack-bin-global-prefix-pack/teamsmith-0.5.0.tgz
fbb17744eaf45b83d8198f374158d43ceec9b7dc38493a00aada68685ab3de84  f-pack-symlink-prefix-pack/teamsmith-0.5.0.tgz
c0d293e46c5b08a07bfe1c516e981f3d592c9ca319850421dcb119218da6106c  normal package/package-files.txt = installed-files.txt
```

### 保留项与故障归因

- 正常 `bin/` 仅 `team → ../lib/node_modules/teamsmith/bin/team.mjs`。`install.sh`、`bin/team.mjs`、`scripts/team`、四个信号入口均可执行；五份 Skill、六个扩展文件含 `extension/team.ts`、`scripts/starter-task-labels.tsv` 及清理脚本均在；无 `docs/team/`、`.pi/`、`openspec/`、`node_modules`。`tmp-hygiene.sh` 由 `common.sh:4521` 用 bash 调用，本次未执行。五处 `T/installed-prefix-check.*` 各自的 version、help 直接与安装输出逐字节相同，版本均 `teamsmith 0.5.0`。最后一组 `T/prefix-signal-calls.log` 为五次拒绝、两次允许，`prefix-signal-witness.log` 两行。
- `pack.log:129–181` 和 `T/starter/{copy-init,link-bootstrap,missing-asset}.log`：两个私有项目分别写入 `work/ledger` 和 `work/linked-ledger`，普通查询读到八项；`copied/.pi/extensions/team.ts` 是文件，`linked` 对应链接指向本次正常安装。资产临时移走时报 `cannot read starter labels`，恢复后安装文件与 `starter/expected.tsv` 的 SHA256 同为 `d8955bb1…`。仅证明原 starter 流程，未据此声称扩展实际加载或其余安装路径通过。
- `pack.log:194–203` 与 T 下 `f-pack-{bin,teamsmith-worker,teamsmith-config,hygiene}.files`：四份各 119 项，分别仅缺 `bin/team.mjs`、worker 或 config 的 `SKILL.md`、`skills/teamsmith/tests/tmp-hygiene.sh`，逐项点名；两个角色连同私有源一起去掉也报错，恢复后原清单通过。V222 原件 `E/input/package-files.txt` 297 行、摘要仍为 `4a074402…`；比较时去掉旧路径的 `package/` 前缀，第 203 行除两份缺失 Skill 外，还逐一列出全部 179 个多余维护路径。
- `pack.log:204–209`：第一坏包 `package.json` 多注册 `pkill killall pgrep pidof`，其安装 `bin/` 真实多出四个链接；第二坏包仍只注册 team，包与安装中实际缺少这四个 `scripts/shim/` 文件。两份私有副本相对正常包均不带顶层 LICENSE、README.md（`install-shape.sh:945–946` 的复制范围），除前述变化外无其他内容差异。两次检查分别明确报全局冲突、包内缺失，不是因版本、帮助或文档失败。

**下一步仅复用 T 下原样包与 `normal prefix with spaces`。** 原 `pack` 现场和带容器绝对路径的链接均保留，后续挂载须维持原容器路径或核实实际指向。未重试、未增加安装、未执行 §39、§40、独立清理、普通 review、其它专项或共享锁；其余 3.1、3.2、3.4 等待 PM 分派。

## 09:58 UTC 续项 · §40 实际执行，FAIL

**BLOCKED: §40 通过 38、失败 4、跳过 0。** 第一处是文档检查把旧版锁文件的正确路径当成了临时目录默认值；另三处来自 P122：正常回收返回 3、两处合格目录未按要求全部删掉、关闭归属判断的对照也返回 3。PM 已交 P551 分析。另存的反例日志证明反例因占用查询失败而停止，也证明正常回收后两个合格目录都还在，但不能证明正常回收返回 3 的原因。上批实包结论不变，未重打、重装或动其现场。

运行前核 `identity.ok`、`pack.ok` 全摘要及各自 6+3 项、原始输入、绑定、两处候选版本/树/19 个文件/干净状态和未使用的四个阶段位置。原工作树 `team_bg_run` → 唤醒 → `team_bg_wait V235-section40`，一次 54.8 秒。原驱动只在身份检查通过后，以 `TEAM_META=1`、私有锁变量和空输入执行 `bash skills/teamsmith/scripts/team smoke --select 40 </dev/null`。`smoke.sh:1148–1154` 的 `bad` 计数不退出，**同一条命令**继续完成了段内其余项；外层收到 1 即停，不重试、不改环境、不补跑、不另清理。

原件 `S=/var/tmp/p555-private.rAdvQk/isolated.00Zb7z/evidence/section40`，`section40.log` 共 229 行、16,545 字节，无 `section40.ok`。摘录去掉颜色：

```text
bash /var/tmp/v235-isolated.qmA2VU/run.sh section40 81f4fba4a98b8a93445c17a28ba745492498b8c021665d1625cefaea5cc2c71b
171 ✗ 40 docs：真树的文档面不一致（rc=1）：✗ references/config.md:370：残留 token [${TMPDIR:-/tmp}] —— 旧基准写法（默认根不再是它）
194 ✗ 40 P122 sweep 退出 3（期望 0）
195 ✗ 40 P122 合格根没被回收（拒绝阻塞了其余候选）
198 ✗ 40 P122 红侧：退出或目录结果不符（rc=3）
212 #5 40 · 临时根纪律（P53：TMPDIR / owned 家族 / 泄漏断言 / lint） · 参考 用时 40s · ✓38 ✗4 SKIP0 · ticks 42
220 账本自查： 5 段收口 · 增量 ✓59 ✗4 SKIP5 ｜ 结果行 ✓59 ✗4 —— 一致
228 exit 1 ['bash', 'skills/teamsmith/scripts/team', 'smoke', '--select', '40']
229 end=2026-12-17T09:59:58Z rc=1
93f5c51ab20e4f88ff944fc8bac1e86a68d5c5918f36bb4583a4655d53b363a0  section40.log
08f0b30630fe150221bf4292ce51f6863440311f643b1c1811a9d4896f5b2b4f  section40.image
9681a69fc32bdb756a8cc536d75ce28f6e08277202daa98803b6aa3c4affec7a  section40.receipt
eac2b68980d80ea77fa9dee50ccca3cdf28bf2b5538fbffe24e164028dc8786b  .pi/team/state/bg/V235-section40.log
```

### 首错和另外三处的判定边界

1. `smoke.sh:22869,22898–22903` 首个失败命令为 `bash /work/skills/teamsmith/tests/tmp-hygiene-checks.sh --root /work --docs-check`。`git log -1 -L370,370:skills/teamsmith/references/config.md` 指向既有 `74447d25`（P545）。该行说的是 `${TMPDIR:-/tmp}/teamsmith-smoke.lock`，与 `scripts/lib/gate-lock.sh:74–75` 一致。`tmp-hygiene-checks.sh:208–220,245–252` 对 config.md 用固定字串逐行查，未区分完整锁路径。建议只在维护检查中排除此**完整锁路径**适用的字串，仍抓同一行或别处的错误默认根，不动锁值、配置说明或已打包文件。第 172–173 行两项故意改坏文档均被识别，不能抵消真树失败。
2. `smoke.sh:23083–23104,23149–23171` 以 `TMPDIR=$TMP/p122-fixture TMUX=$P122_TMDS/private,0 bash /work/skills/teamsmith/tests/tmp-hygiene.sh --root $TMP/p122-repo --sweep --age 0` 取 `P122_OUT`，只断言 H1、H2 同时消失。单看第 195 行仅证明至少一个还在；196–197 证明外仓 M8.2、不明 U6.6、缺记录 T5.5 未动且逐条给出理由。`:23174–23189` 随后只加 V6.6、R5.5 及记录，没有重建 H1/H2。PM 在结束前另存的 `p122-flip.log` 与本次 TMP、工具版本相符，列出 H1/H2 各 4 KB、2 个文件，且两者的路径、run 与调用项目都匹配，故正常回收后两者都还在。此处不是 `ledgerrepo`。
3. **反例失败原因已缩小，正常组未定。** `p122-flip.log` 显示采用 proc，关闭 Git 归属判断后 M8.2、R5.5 的记录均为 ok，却与 H1/H2 一同报“占用查询失败：无法证明就不删”；T5.5、U6.6、V6.6 缺记录。末行“占用证明不完整：整次停止，任何目录、socket 或进程都不处理。”对应 `tmp-hygiene.sh:313–328,1120–1128,1183–1185`，反例未形成预期删除。`section40.log:16` 仅证明当前进程自身可读、无 `lsof`；`:218–270` 任一进程的 cwd、exe、fd 读取不完整都可能影响整次扫描，没有记录具体失败 PID 或读取项。正常组输出只进变量，`:1233–1240` 无可处理对象且有拒绝也可返回 3；不能把反例原因移给正常组。建议在对应失败时留正常组原始输出和目录状态，查明进程是否仍存活及何项不可读，不取消占用保护或放宽退出断言。

另存原件 `.pi/team/state/evidence/P555/e3941c18/section40/observed/`：`p314-docs.log` 在 4 个文件 12 项规则中只报 config.md:370，`tmp-lint.log` 记录 30 处检查通过。只读核得 SHA256：

```text
477a6dc72994763969124e1accda9fedeec1bcbb78fcd264dc03f01974164349  p122-flip.log
224071a33eb207d6a16835d3ec473b953fe8331cc6ee4ffb891ac3c276cf78a7  p314-docs.log
fcaebd66956921d668477d83245141000a0c1ce592fd95089b9d6a6077a5e775  tmp-lint.log
```

### 隔离、覆盖与未执行范围

- `S/section40.log:5–16,117–128,150–153` 四个实际编号依次 `32:445791916`、`32:445842467`、`32:445842468`、`32:445842469` 与 source 只读及 S、`legacy/section40`、`default/section40` 三处私有可写来源一致，后两处初始为空。父进程 `no_lock=1`，指定 `/e/s/locks/suite.lock`；`TMP=/e/s/t/teamsmith-smoke-work-0c9a453f.TWbUsD`，实际 tmux 为 `/e/s/t/.t-1000.HhKLZf/tmux-1000/default`，`/e/s/u/tmux-1000/default` 无本轮会话。子 §15 按 `smoke.sh:23220–23236,23258,23290–23291` 取消父免锁设置，在 `$TMP/{p223-keep/{keep-base,nokeep-base},p314-nosrc-base}` 下分别指定 `probe.lock` 和对应 `.probe.lock.machine`；日志 201–209 证实前两次走了持锁重入、保留与不保留结果相反，第三次检出缺来源。完整子锁路径据代码与实际 TMP 推得，不声称另有子日志留存。
- 第 169–189 行：30 个位置的 lint、写死路径对照、doctor 三种来源与不写入检查通过。190–200 行：外仓和归属不明识别、无监听套接字计数与未传开关时仍存在通过；`:23204–23205` 未核该次 sweep 退出码，不能据此声称成功清理。第 211 行只证明台账内无遗留；只读 `find` 仍见 `S/s/t/.p-1000.DcZe8H/stale-a` 私有套接字，来自 `:23084,23193–23205` 的短目录，不在已收走的 `$TMP` 下，留原件不处置。
- 只选 40，自动前置 0、0b、0c、0d。第 137–142 行 0b 五项找不到 Pi 解析模块而跳过，不算加载通过。未选 136 项（第 226 行）：`0e 0f 0g 0h 0i 1 1b 1c 2 3 4 4b 4c 5 3b 6 6b 6c 6d 6e 6f 6g 6h 6i 6j 6k 7 7b 8 9 10 10b 10c 11 11b 11b2 11b3 11b4 11c 11d 11e 11e2 11f 11g 11h 11i 11j 14b 15b 15c 12 13 13b 13c 12b 12b-h0 12b-h0b 12b-h0c 12b-pi 12b-pi2 12b-pi3 14 14c 54 14d 17 18 18b 18c 19 20 21 22 23 24 25 26 27 28 29 30 31 31c 32 33 12e 12f 12g 12h 12i 12j 12k 34 34b 34c 34d 35 36 37 38 38m 39 41 42 43 44 45 46 47 48 49 50 51 51m 51b 51c 52 53 57 58 15 55 56 59 60 61 61b 62 63 64 65 66 68 69 67`。未另跑自检、review、其它清理或任何后续项。

### 后续最小安排，仅供审定

1. **先定位失败再确认可复用范围。** 仅维护检查变更时，核新固定版本对 `d5ff07b1…` 包内 120 文件、声明与选择规则、实际安装及两份清单的影响；若发布内容或运行前提改变，标明失效项交 PM 处理，禁止默用旧包证明新行为。只补文档正反例及 P122 失败场景，留原始退出、逐目录结果和拒绝原因，不重复整套。每步先核身份与隔离，首个必要失败即停。
2. **3.1。** 后续独占新证据、HOME、缓存、两个临时根和套接字，匹配源只读；把原 `E/p` 单独只读挂在 `/e/p`（新证据另挂，不能把旧 E 整体设为可写）。核 `T/normal prefix with spaces` 真身、`starter/{linked,copied}` 的绝对链接和文件，再在新证据目录用这一个安装补 `/team`、doctor、双语帮助与 smoke/test/perf 缺维护文件时的实际结果、日常说明/生成指引及迁移路径。安装器对包、源各核必要执行位与链接/复制，仅向新目标写。按 §10 私有项目独立检出跑原命令一次，保留 cwd、退出、SHA 与记录，不传 `TEAM_SMOKE_LOCK`；另核遗留直调报原错且配置和命令字节不变。无需另跑 §39 或安装。
3. **3.2。** 同一只读安装，按 §6b 的容量不足样本在两个私有项目取实际打印命令。关联工作树使用自定义临时目录和记录目录，仅主检出提交合格记录；另一个无覆盖，核项目默认与旧目录；同场再核显式覆盖。逐字取清单、预览、回收三行并原样执行，比较 doctor 来源、记录、前后清单；先证实普通包拒绝整机选项且无改动，再核仅合格空闲目录删除，已占用、无标记、同 ID 外仓、已登记和锁均保留。
4. **3.4 缺项。** §40 未覆盖无占用证据、明确已占用对象、本仓登记与锁、显式 tmux 维护动作、`ledgerrepo`。先复用 3.2 重合证据，仅在私有来源补缺；无占用机制按 `tmp-hygiene-checks.sh:597–610` 的空进程视图与无 lsof 条件，须有真实原因、退出 3 且全保留；显式动作只对私有非默认陈旧对象，核默认与监听对象不动。`ledgerrepo` 沿用首轮标准。`help-surface.sh claims` 仅比对转交与六项指纹，有同前提原证据则复用，不测性能。以上均未执行。

## 10:04 UTC 续项 · P122 正常组查因方法，未执行

**只准备了一次正常组预览，尚无新的进程或拒绝证据。** 原 §40 仍 BLOCKED。新文件均在 `/var/tmp/v235-p122.LxxcyF`，相对已审身份驱动的差异见 `revision.diff`。仅做源码阅读、目录查看、摘要和差异比对；未执行新脚本、启动容器、创建样本、清理、取锁或操作原安装。宿主 `/var/tmp/p555-private.rAdvQk/p122.PIhC9E/{evidence,legacy,default}` 只读查看仍为空。

```text
1e246791c0dfdf69a62741531918661579eed9bcb6fe60ac300710ab999c97e7  run.sh
32c0e4e36d0bd83f9228b3e2625235e46787bd92b43fe3ac358b09daa4c761ec  inside.py
2aec013b9b2fee8e2fbaac76787e470c813c263646f497771bd59f18d0795864  trace.bash
7bea3c44b3b6d42b1133b0c82cd8cf2e8d4d6d0db1936912a0656dd174ea198f  source.sha256
cdb9097ab4ab7cb7f66466035948cd6c60565cbc5c9df639600a7f5d0a86865d  binding
d66ee22cfe78d3493b02a7f485a86523c538627b1a1b8b52c2ae8a97c86217ff  revision.diff
```

待审命令：`bash /var/tmp/v235-p122.LxxcyF/run.sh p122 cdb9097ab4ab7cb7f66466035948cd6c60565cbc5c9df639600a7f5d0a86865d`。

1. **隔离。** `run.sh` 只接受 p122，保留本地一次标记、两处 e3941c18 同树和干净检查、19 项源摘要、原镜像 ID、断网及私有 PID/IPC。只读源 `/work` 与上述三个空根各自新建的 `p122` 子目录分别作 `/e`、`/tmp`、`/var/tmp`，逐项核设备号和 inode、挂载方式、属主及初始内容。V222 输入只从旧 `evidence/input` 复制并核摘要，旧现场不挂载。`inside.py` 复用 09:51 的身份、工具和空目录检查，运行环境在 `/e/q`，不启动 smoke、终端或锁。任何身份不符、目录已用、样本初始化或归属前提失败即停，不进预览。
2. **唯一观察。** 只在获准运行且身份通过后，从固定 `smoke.sh:23083–23090,23105–23124,23126–23127` 取原始私有初始化、`P122_HYG`、就绪检查和老化步骤，省去 `:23085` 中对未创建目录的 `rm -rf`。不取已过的 status、反例、tmux 和其它段。执行 `P122_HYG --sweep --age 0 --dry-run`，即带原 TMPDIR/TMUX 和前置 `--root` 的 Bash 脚本；相对 `:23149` 仅加预览选项和单独取证。`tmp-hygiene.sh:1277–1284,1010–1034` 确实在 `--sweep` 后解析 `--dry-run`，不是独立动词。`:1145–1146` 表头应含 dry-run；占用不完整或没有可处理项可在 `:1183–1185,1233–1239` 先返回 3。仅正常计划在 `:1248–1252` 打印不删除并返回 0，早于 `:1254` 后的删除循环。因此既核表头、原始计划和退出，也对比五个目录及下一级条目类型、inode、尺寸、时间和路径，不从选项名推定未删。
3. **进程信息。** `BASH_ENV` 仅给该次 Bash 入口加载 `trace.bash`，随即取消继承。用 Bash `DEBUG` 与函数跟踪，只观察执行 `_scan_proc` 的主 Bash，不替换 readlink、Git 或任何判断，也不转存整份命令跟踪。单独 fd 9 记录检查前、读取失败后复核（`:238,247,255,262`）、置不完整（`:239,248,256,263`）和扫描首尾。按实际访问的 `/proc/PID/{cwd,exe,fd,fd/N}`，用内建 read 取该 PID 的 stat 状态、父号、线程数及启动时刻；不记命令行、环境、链接目标或进程名。按相同启动时刻比对前后状态，单线程 Z 表明已退出、不能继续持有文件；多线程、不可读或 PID 变化不据此排除占用。已消失与仍存在但读不到分开，读取失败后若复核已消失且未置不完整，不计作整次拒绝原因。此为相邻采样，不能保证捕获两个采样之间的瞬时状态。
4. **原件与停止点。** `/e` 即新 `evidence/p122`：`fixture.sh`、`sweep.{stdout,stderr,rc}`、`before`、`after`、`scan.trace`、`p122.{receipt,image,log}`。返回非零只保存退出与后态，不发起第二条产品命令；0 还要核预览首尾、扫描记录和目录差异。按 H1/H2 原因、最终停止行、实际失败条目和状态联合判断。若计划正常、未复现，不能回推原 §40：独立运行没有前置各段、前一轮 status、哨兵或 tmux 现场，跟踪另有 fd 9 和采样时序差异。无论结果均不自动加场景或重试。

## 10:09 UTC 续项 · 正常预览复现拒绝；文档修正仅静态通过

**BLOCKED: 本次 H1、H2 被拒绝的原因已经确定。** 扫描时两个已退出、只等父进程收取状态的单线程进程已不能继续占用文件；读取它们的工作目录和可执行文件链接失败，却被当成有进程的使用情况无法确认，导致整次预览退出 3。不是 H1/H2 的归属、记录或年龄不合格。请 PM 将这条证据交 P551，修正时只消除已证实退出且无存活线程的误判；仍活跃、线程情况不清楚或确实无法判断的进程不能按空闲处理。

### 一次预览的直接证据

本次原件 `Q=/var/tmp/p555-private.rAdvQk/p122.PIhC9E/evidence/p122`（本机经 `/run/host` 读取）。预先核绑定、两处干净固定源、19 项摘要和三个新空目录。原工作树 `team_bg_run` → 唤醒 → `team_bg_wait V235-p122-preview`，一次 12.5 秒。`Q/p122.log:1–16,117–127`：断网、无终端；`/work` 只读 `32:445791916`，`/e`、`/tmp`、`/var/tmp` 分别 `32:445860538`、`32:445860539`、`32:445860540`，均匹配预定来源，两个临时目录全空，加载 e3941c18。未挂载 pack 现场。原命令及输出摘录（去颜色）：

```text
bash /var/tmp/v235-p122.LxxcyF/run.sh p122 cdb9097ab4ab7cb7f66466035948cd6c60565cbc5c9df639600a7f5d0a86865d
P122_HYG --sweep --age 0 --dry-run
临时根 /e/q/t/observe/p122-fixture · sweep（age=0 分钟 · 占用机制=proc · dry-run）
  [refuse] /e/q/t/observe/p122-fixture/teamsmith-good.H1
      4 KB · 2 文件 · 占用查询失败：无法证明就不删 · 归属：台账 /e/q/t/observe/p122-fixture/.teamsmith-tmp-ledger.p551-good-1 同时匹配精确路径、run 与调用项目
  [refuse] /e/q/t/observe/p122-fixture/teamsmith-good.H2
      4 KB · 2 文件 · 占用查询失败：无法证明就不删 · 归属：台账 /e/q/t/observe/p122-fixture/.teamsmith-tmp-ledger.p551-good-2 同时匹配精确路径、run 与调用项目
占用证明不完整：整次停止，任何目录、socket 或进程都不处理。
sweep rc=3
fixture paths unchanged
preview header True scan began True scan completed True
end=2026-12-17T10:10:25Z rc=3
```

- `sweep.stdout:7–21` 另列 M8.2 外仓、U6.6 归属不明、T5.5 缺本仓记录；`sweep.stderr` 0 字节，`sweep.rc` 为 3。`cmp before after` 返回 0，两个快照各 16 行、923 字节；五个候选和所记录的下一层条目未变，H1/H2 的 inode 始终为 445860682/445860683。没有实际删除；退出发生在预览计划正常返回之前。
- `scan.trace:36–53` 仅四次 `readlink-failed`，对应以下四次 `phase=incomplete`，均为 `tmp-hygiene.sh:238–239,247–248` 链接读取返回 1、再次判断链接存在后置位。`DEBUG` 在语句执行前采样，首次置位行 38 显示旧值 0，行 39 起为 1；行 64 扫描结束仍为 1。没有 fd 目录不可读、fd 链接失败或机制初始化失败记录。

| 容器 PID | 失败项 | 失败行 / 置位行（scan.trace） | 读取前、失败后、置位时状态 | 启动时刻 ticks |
|---|---|---|---|---:|
| 47 | `/proc/47/cwd`、`/proc/47/exe` | 37/38、40/41 | Z，父 1，线程数 1 | 28732655 |
| 56 | `/proc/56/cwd`、`/proc/56/exe` | 46/47、49/50 | Z，父 1，线程数 1 | 28732656 |

两者各自的启动时刻不变，并非刚好消失或换号。`tmp-hygiene.sh:321–328` 在没有命中占用者、扫描不完整且无 `lsof` 时无法判空，`:1120–1128,1183–1185` 逐项拒绝后整次退出，和原输出一致。这里是独立正常预览，不是原 §40 运行时逐进程记录；不能认定旧现场也是这两个 PID、推断进程来源或声称已验证实际删除。未追加 status、反例、§40 或重试。

```text
cb6f4d664a34635530728b73f0522d5ecc23a2f7ecd5008f802741b8ca7ad76a  p122.log
c65db1ad69386c5124e1a920d41b29cfb15cc5e644859fd158ad951b47fb1934  p122.receipt
dc661b568f00c2de1a74c188296638e5bcad8678169b018a9d2be3e124577597  p122.image
ca206fdb63a9dd7d1c4b3b1eff3e2c73e2ee86f9bc6b6602d68c5aca48dd25a8  fixture.sh
82e8842983065c2c18610438f02c11c41934b0316df774addda098db34fbdaf3  sweep.stdout
e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  sweep.stderr
1121cfccd5913f0a63fec40a6ffd44ea64f9dc135c66634ba001d10bcf4302a2  sweep.rc
3b5ac131746ca366af6a0d5cd2227e4d4ec33d6b85456952748b3113ed18c285  scan.trace
4a4e2c056ac964171b93272c93b86e73588b1cd7141c23a702cb151e2a4e5082  before = after
```

### 5d785356 仅只读复核

`/var/tmp/p555-candidate.xdevBg` 的 `git rev-parse HEAD 'HEAD^{tree}'` 为 `5d78535699f4a92ec4e5a7371ffeaf856f9e41cc`、`e1a3b2acde848b0923f2d7a96d0d48d25cb7fbac`。前后 `git --no-optional-locks status --porcelain`、`git diff --check e3941c18 HEAD` 均无输出。`git diff --name-status e3941c18 HEAD` 仅 `docs/team/reports/P551-dev2.md` 和 `skills/teamsmith/tests/tmp-hygiene-checks.sh`。

- **文档检查修正静态通过。** `tmp-hygiene-checks.sh:212–227,250–262` 保留四份文档 12 条规则，仍先按原字串查找，再拆行号与原文；仅在检查旧默认根时去掉 `${TMPDIR:-/tmp}/teamsmith-smoke.lock` 固定字串，继续检查该行其它 `${TMPDIR:-/tmp}`。`references/config.md:370` 仅出现该锁路径，原错误示例不含锁后缀，仍能命中。未改锁值、文档或删除条件。未运行此候选，不能计为文档实测通过。
- **实包可复用仅限此差异。** `package.json:24–27` 不含作者报告；`skills/teamsmith/.npmignore:2–3` 排除 `tests/*` 后只保留 `tests/tmp-hygiene.sh`，已验 120 文件清单无本次两处改动。对声明、安装器、bin、选择规则、清理运行文件的 `git diff --exit-code e3941c18 HEAD -- …` 返回 0。因此原包 `d5ff07b1…`、安装和清单 `c0d293e4…` 可沿用，不是由新候选重新构建。**若随后修改 `tests/tmp-hygiene.sh`，该文件实际随包发布，旧安装不能证明修正版的清理行为**；须重新固定、核差异并由 PM 决定受影响项的验证安排。

## 10:16 UTC 续项 · 8c558f9e 只读复审

**BLOCKED: 仅 `skills/teamsmith/tests/tmp-hygiene.sh:206` 仍须明确以空格拆列。** 正常 Bash 默认环境下，PID 47/56 的四处误拒和 918f0647 的列序错误均已从代码上修正。但项目配置在同一 Shell 内执行，能使新判断再次失效。请 PM 退 P551 只将这条读取改为 `IFS=' ' read -r -a f <<<"$stat" || return 1`；不用新增规则、命令、测试组或修改项目配置。

**可达反例，非实测。** 不是把外部环境变量传给新 Bash：新 Bash 通常重置 IFS，脚本内 `while IFS= read …` 也只临时改该次读取。问题是 `tmp-hygiene.sh:109–125` 先加载所选项目配置，`scripts/lib/common.sh:995–1019` 直接 `. "$TEAM_CONFIG"`，没有局部化或恢复 IFS。若 Bash 配置采用 `IFS=$'\n\t'` 以便按行处理带空格路径，`:205` 去掉进程名后，`:206` 就会把空格分开的状态、数值整串读成一列；`:207` 不足 20 列返回 1。于是同样的单线程 Z 不能被确认退出，镜像无 `lsof` 时仍会阻塞 H1/H2；已登记、仍存活的 S 进程也会因 `:222` 失败被 `:924` 显示成已退出。这里证实的是解析依赖，不是本次原预览用了该配置，也不是实际误删。默认生成配置未设置 IFS。只给解析内核字段的那次 read 指定分隔符，与 `:223,232–233` 已显式按制表符拆快照相同。

### 其余修订与影响

- 只读检出 `/var/tmp/p555-candidate.xdevBg`：`git rev-parse HEAD 'HEAD^{tree}'` → `8c558f9e5e8fcba68a0b0bf07f4f1a0764b4a340`、`cfbe190f0d1d2ed10934748ce09d1cbc04608e17`。前后 `git --no-optional-locks status --porcelain` 和 `git diff --check 5d785356 HEAD` 无输出。`git diff --stat 5d785356 HEAD` 仅运行脚本及 `docs/team/reports/P551-dev2.md`，共 +53/−11；`git diff --exit-code 626622f8 HEAD -- skills/teamsmith/tests/tmp-hygiene.sh docs/team/reports/P551-dev2.md` 返回 0。`git ls-tree` 两版脚本均为 100644 `f63e8e08…`、报告均为 100644 `140f3c6e…`。
- `:196–213` Bash 内建读整个 stat，从最后一个 `) ` 后取字段，进程名含空格、右括号或换行不把名字尾段当成状态；正常分列时第 3、20、22 字段对应数组 0、17、19。`:214–227` `_proc_start` 仍返回最后一列，维护助手 `tmp-hygiene-checks.sh:544` 仍用它登记。`git show 51e8834f` 核到 `_proc_alive` 从 `state st _` 改为 `state threads st`，故 `S / 1 / 28732655` 会拿 28732655 比较登记值，而非 1。启动时刻不符或 Z 仍返回非存活；该结果仅用于 `:924` 的标记说明，不作为清理许可。
- `:228–236,260–291` 只有两次取到 Z、线程数均为 1、非零启动时刻相同才跳过该进程。原 `scan.trace:36–53` 两组稳定读数符合，正常环境应在 cwd 首次失败时跳过，不再走到同一 PID 的 exe。单个 fd 失败用 `continue 2` 退出内层，其他三路 `continue` 进入下一 PID。不清空已记录的占用或先前不完整状态。多线程 Z、非 Z、两次启动值不同、字段不足、读不到、启动值非数字或零均不能凭这条路径判空。`:340–356,1142–1158,1211–1213` 保留已有占用，未命中且扫描不完整仍须备用查询，无法证明则整次退出 3。没把 `_proc_alive` 的非零当成已完全退出。

### 最短实测安排，未执行

1. 修正并固定后先复核仅多出上述分隔符改动及报告，重核独占环境。用原 P122 正常初始化及关闭归属判定的对照，分别留完整输出和目录前后状态。正常组用原预览再回收，核 H1/H2 计划和实际删除、三处拒绝不动；反例须退出 0 且 R5.5 真消失、V6.6 在。沿用本次取证思路，但按新源码行号核实真实 Z、线程和启动时刻，不能用没有 Z 的成功运行证明修好。原文档检查真树与已有两种错误输入在同版源码补验，不跑 §40 其余已过项。
2. 与 e3941c18 的差异中只有 `tests/tmp-hygiene.sh` 在上批 120 文件内。新冻结版用原 `install-shape.sh pack` 一次、保留同一次含空格安装（`:1679–1688` 连带原 starter，不另调用它）。核实包与实装清单、字节和哈希，和原 120 项逐一比较应仅此文件变；原 3.3 清单反例、两份故障包的目标和检查代码不变才沿用旧证据，不跑 `flip` 或 §39，不把旧包当新版本。
3. 其余 3.1、3.2、3.4 按 09:58 末节，**改用本次新装**的原路径。将 IFS、异名进程、记录启动值与活进程实际占用并入既需的私有项目清单、预览和回收；同场核已退主线程但仍有存活线程时不得按空闲处理。无法读取占用证据时仍须明确原因、退出 3、对象不变。只补此前未验的普通 review、遗留路径、安装器、帮助与维护入口、调用项目和记录选择、锁与登记保护、显式私有 tmux 等，不扩大至其它组。

本轮只读源码与 Git 比对；未运行脚本、产品、进程观察、测试、建样本、容器、打包、安装或清理。

## 10:20 UTC 续项 · 9efc6eee 单行复审与隔离通过

**上轮唯一静态阻塞已解除，新环境身份检查一次通过。** 本轮没有实测修正后的清理行为或文档检查，不把原 §40 四项失败改判为通过。

- `/var/tmp/p555-review.ul5Spi` 的 `git rev-parse HEAD 'HEAD^{tree}'` 与下列日志相同。前后 `git --no-optional-locks status --porcelain`、`git diff --check 8c558f9e HEAD` 无输出；`git diff --stat 8c558f9e HEAD` 仅 `skills/teamsmith/tests/tmp-hygiene.sh` 和 `docs/team/reports/P551-dev2.md`（+4/−3）。`git diff --exit-code 55d32159 HEAD -- docs/team/reports/P551-dev2.md skills/teamsmith/tests/tmp-hygiene.sh` 返回 0。唯一产品行 `:206` 改成 `IFS=' ' read -r -a f <<<"$stat" || return 1`，分隔符仅作用于该次字段读取；配置只留换行和制表符也不再影响这里。报告同步说明此行及提交，未改其它判断。
- `B=/var/tmp/v235-fixed.aRcTOs`，宿主 `P=/var/tmp/p555-fixed.GUhixj`，原件 `I=P/evidence/identity`。启动前核原 09:51 绑定、两处新源、V222 输入和专属位置未使用，写 `B/revision.diff` 并逐行核对：`run.sh` 仅四个路径变量、提交和树变动，`inside.py` 字节不变，19 项清单只换两个 hygiene 文件摘要，其余仅绑定摘要随之改变。`run.sh` 保留旧模式以便核差异，**这不授权调用其它模式**，尤其不能用原 `pack flip` 或原 §40 重跑替代定点补验。

原工作树 `team_bg_run` → 唤醒 → `team_bg_wait V235-fixed-identity`，13.7 秒。`I/identity.image` 与 `identity.log:1–31`：固定镜像 `fb55302168c01d2e50308c69a69d55285b90b2e6fa2594ac6cc1a3290c7153ce`，仅 lo、无终端，`/work:ro` 对应 `P/source`（32:445877246），`/e`、`/tmp`、`/var/tmp` 分别对应 `P/{evidence,legacy,default}/identity`（32:445884204、32:445884205、32:445884206），预期与实际完全相同。两个临时目录初始为空，仅新位置可写，未挂旧现场。私有 HOME、Git 和离线 npm 路径在 `/e/i` 下；58 个工具与 6 个源码入口可执行，`/proc/self` 可读，无 `lsof`。V222 副本 297 行、摘要 `4a074402…`。退出后 `I/i` 只见十个目录，锁目录空。`cd` 至 I 后 `sha256sum -c identity.ok && sha256sum -c binding` 九项 OK。

```text
bash /var/tmp/v235-fixed.aRcTOs/run.sh identity 9ecac20d19d40234bca5f04a41cf7f1477946c00e6b33aea95d1d0cb0a0d9a1c
source 9efc6eeeeaa8a6a280caf0c8e19e7a9346200905 ebb1ebd89c5eb93a2df3646bc4d5a6959d5edf48 clean detached depth=1 no remotes/alternates
identity=ok
end=2026-12-17T10:21:38Z rc=0
024a15b5efc23699e0e58a7c27e755be66b9def53b71f1b9245a899c40ba6d21  run.sh
a40355fe95c8beecad4cdcb19b56ba16115ae523e12e78b9eb6d4e8b03135fd5  inside.py
68d087975c3fb93e5eaa0cf7d6e943bdcfd0f09e9764d3a43894c71b7f95771e  source.sha256
9ecac20d19d40234bca5f04a41cf7f1477946c00e6b33aea95d1d0cb0a0d9a1c  binding
5b7fb517223c28daa7ccc394bcd23ce950495d97f500ffab8c30de24d5c5a6b8  B/revision.diff
59d25dbacc2e2d24698d6b8b2acd2326a404d81bd221f27c2395d4896f1539cf  identity.ok
b72225528937c86dd915c23371b4d3f4e27fb598275b6af8d3367c22d420e5d4  identity.log
830275aec11ce31501acdbf127dfe999c743ceafd237676515a331a898952bc4  identity.receipt
c058491ea378683c10179be801874aa6f7493a8553f50d063fd9882a2b68f9cf  identity.image
6496a6a510ad9eb6bbccdb53df3c8ce386f0b42ee035283e33991e9e17d34586  .pi/team/state/bg/V235-fixed-identity.log
```

**下步供审，不执行。** 同一冻结源和原隔离条件，分别用新专属阶段，先核身份和路径。第一处不符即停，保留内层 stdout、stderr、原退出、目录前后及未跑项。

1. 文档只取 `smoke.sh:22898–22926` 的 `tmp-hygiene-checks.sh --root /work --docs-check`：真树应 0；私有四文档副本按原例放回旧默认根，应 1 且点名文件行；再去掉迁移入口，须另点名 `migration.md` 缺 `TEAM_TMP_ROOT`，不能仅看同为 1。真树本身已含合法锁路径，保留原正反例不改。
2. P122 仅用 `:23083–23190` 相关初始化、正常路径与既有关闭归属判断的对照。保留原私有目录样本与默认配置，IFS 变化留给另审的实装专项。沿上次方法独立记录扫描，按新行号核实际遇到的单线程 Z、两次启动值相同及跳过分支；未看到对应进程不能算覆盖。先原正常预览，必须 0、仅计划 H1/H2、前后相同；再同场正常回收 0，仅 H1/H2 消失，M8.2、U6.6、T5.5 留存并点名。反例需独立记录内部 0、R5.5 消失且 V6.6 留存。不得触及宿主真实目录、重跑完整 §40 或用这一步替代活进程及无证据专项。本轮未执行上述步骤、产品、样本、打包安装、清理、自检、review 或取锁。

## 10:22 UTC 续项 · 文档与 P122 最小补验待审（未执行）

**原 §40 的反例会同时删掉私有 M8.2 和 R5.5，不能只授权 R5.5。** 正常组必须保留 M8.2。随后原 `smoke.sh:23092–23103,23173–23190` 在同一样本内把所有 review 都判成本项目；M8.2、R5.5 在样本项目均有已提交记录，仅在样本外仓登记为工作树。`tmp-hygiene.sh:563–594,1112–1139,1281–1290` 查的是本项目登记，故两者此时才会符合删除条件。U6.6、T5.5、V6.6 无记录，不准消失。所有名称仅指下述 `/e/q/t/observe/p122-fixture` 下新建的测试目录，不是宿主项目或旧检出。

预定只用一次 `team_bg_run`，**本轮没有启动**：

```text
bash /var/tmp/v235-targeted.7XKRWJ/run.sh targeted e5f1f3921d1a421e36e678e784fb9d0c997509765fd5f915b4c4ff7f391f70ae
```

审查原件均在该驱动目录。`revision.diff` 按顺序比对 10:20 的 `run.sh`、10:09 的 `inside.py` 及 `trace.bash`、`original.sections` → `targeted.sh`。原片段为只读源 `smoke.sh:22898–22926,23083–23127,23149–23190` 顺序拼接，不含 status、其余 §40 或末尾删除。保留原正反例生成和判据；去掉开头两处 `rm -rf`、Git 初始化日志丢弃和整段计分，改为遇错停，补预览、原退出和目录证据。`sha256sum -c binding` 五项 OK，`source.sha256` 与上一步相同。没有启动容器、建样本、执行驱动、清理、打包或安装。

```text
427fab7bc3d1b84b7c597ea8212ca652d9632d525f5e9206132e7201aa868b86  run.sh
accfe4ff5ca1a64ff4fd385fc44e6bb0ccb68c37d57dd4b927603267c26929e6  inside.py
bbad5a65da6325966ff16da8fd99642cc296741e5ee23c6f805a941a824947f5  targeted.sh
e77202e1d9a421259223b4183ef09347fdeded016dac70749a1c5c94ae5e4ec1  trace.bash
68d087975c3fb93e5eaa0cf7d6e943bdcfd0f09e9764d3a43894c71b7f95771e  source.sha256
e0b68fb84fb4ec042d8de7cb035ceaa3435ad2d81f0302e12fe12916418f8322  original.sections
ea11c475b1f2a1ba6fde1ccf7660cae3445dda5f7a6e2bbe576f938b24e2f9a8  revision.diff
```

1. 只认 `targeted`，先查 `identity.ok` 59d25dba… 和所列内容、原绑定与新绑定、两份 9efc6eee 及镜像。仍为上轮四项隔离，`P/source` 只读，其余三项只挂全新 `P/{evidence,legacy,default}/targeted`。只读核到 `targeted` 均未创建。容器内重核身份、空目录、工具和来源；不挂旧输入父目录，不取验收锁。任何偏差停止，不重试。
2. 原 `--docs-check` 真树 0；副本加入旧默认根后 1 且命中 troubleshooting 行号及旧串；再去掉迁移入口 1 且点名 migration 缺 TEAM_TMP_ROOT。只有这两个 1 是预期非零。留 `targeted.log` 与 `q/t/observe/p314-docs*.log`。
3. 样本用原私有初始化与 `--root /e/q/t/observe/p122-repo`。仅 `--sweep --age 0 --dry-run` 预览启用 Bash DEBUG，读取产品自身已取得的两次状态、线程数、启动值（`:236`），实际跳过分支（`:263,273,282,290`）和扫描结束值（`:299`），内建打印至独立 `scan.trace`，不改字段、不替代命令、不另读 `/proc` 或启动观察进程。预览须 0、快照相同、只计划 H1/H2、点名三处不动；没有同 PID 两次单线程 Z、相同正启动值、实际跳过及完整扫描证据就停在预览，不凭退出 0 认定已覆盖。跟踪多一个指向 `/e` 的描述符且影响时序，不能据此声称无跟踪时遇到相同 PID。
4. **两次实际操作均不带跟踪。** 原正常 `--sweep --age 0` 必须 0，仅 `teamsmith-good.H1/H2` 消失，三处不动和缺记录原因按原判据。随后原反例包装器同参数必须 0、`review-R5.5` 真消失、`review-V6.6` 在；额外按开头分析核 `review-M8.2` 同时消失，除此之外都保留。三次各留 `{preview,sweep,flip}.{before,after,stdout,stderr,rc}`，目录快照取两层名称、类型、inode、大小、修改时间；实际操作后扣除上述精确目标与其内容再逐字比较。任何原命令非预期失败、证据缺失或额外差异即停，不继续、不改现场。

## 10:27 UTC 续项 · 9efc6eee 文档及 P122 定点实测通过

**原 §40 四个失败点本次均通过。** 预览真实遇到两个已退出的单线程进程，均跳过，正常回收只删 H1、H2；故意关闭归属判断后才删 M8.2、R5.5。未重跑 §40，不能将旧版 38/4/0 记成新版整段通过。

一次 `team_bg_run` 执行上节原命令，唤醒后 `team_bg_wait V235-targeted`，10.5 秒、退出 0。原件 `E=/run/host/var/tmp/p555-fixed.GUhixj/evidence/targeted`。`targeted.image`、`targeted.receipt`、`targeted.log:1–16,118–143` 核到固定镜像 fb553021…、9efc6eee / ebb1ebd8、绑定 e5f1f392…，仅 lo，`/work` 只读和三个新阶段设备/inode 逐个匹配（32:445877246、32:445893583–585），两临时目录初始空，无 lsof。

- `q/t/observe/p314-docs*.log`：4 个文件 12 条规则通过，真树 0。故意放回旧写法退出 1 并只报 `troubleshooting.md:1576` 的 `${TMPDIR:-/tmp}`；再去掉迁移项退出 1，另报 `migration.md` 缺 `TEAM_TMP_ROOT`。不是仅凭非零接受。
- `preview.stdout` 仅计划 H1/H2，`preview.before`、`preview.after` 和 `sweep.before` 同 `f4bb9760…`。下列 `scan.trace` 是产品本身的两次读数及实际进入 `continue` 的记录。`skip` 末列 267 为多行 DEBUG 内打印时的 LINENO，不是命中产品第 267 行；`trace.bash:6–10` 先匹配主进程及四处 `continue`，四行后才打印。判据取同 PID 的 pair → skip 及结束值 0，不拿末列推断文件路径。
- `diff -u sweep.before sweep.after` 仅少 H1、H2 和各自标记文件，`sweep.stdout` 实收 2 根 8 KB；M8.2 指向别仓库，U6.6 无法确认，T5.5 缺记录，均点名保留。`diff -u flip.before flip.after` 仅少 M8.2、R5.5 及各自 `.git`、`README.md`，`flip.stdout` 明示测试关闭归属判断、实收 2 根 16 KB。最后核实 U6.6、T5.5、V6.6 均在。实际两次没有跟踪，三次 stderr 均空，内层 rc 均 0。

```text
pair 223 Z 1 28835070 Z 1 28835070
skip 223 267
pair 233 Z 1 28835072 Z 1 28835072
skip 233 267
incomplete 0

targeted exit 0
targeted=ok
end=2026-12-17T10:27:30Z rc=0
0df7a6d62c7146b18bd0606a60ed28ed474e91e9deb7e7c6d41cc36696a94904  targeted.ok
9a0c24896fdad80db4fc0c009d0bbc641544bc4f7a50fcfcd86211801851f796  targeted.log
348fe81071c9a7c9ccb01e06b4072b9bd834ea3908b953dd40e758f55eb50606  scan.trace
c9384b40e5240781f15246048d4bbb3fe09f780b3e6e08209311e1df0baef148  .pi/team/state/bg/V235-targeted.log
```

在 E 下 `sha256sum -c --quiet targeted.ok && sha256sum -c --quiet binding` 返回 0，25 份结果和输入、5 份驱动文件逐一相符。无重试、宿主清理或扩大执行。仍未验证修订版实包与同一次安装、3.1–3.2 余项、3.4 其余专项（包括活进程、多线程及无证据保护）；本轮也未跑 status、其它 §40 子项或其它组。

## 10:28 UTC 续项 · 新正常包方案待审（未执行）

**可按 9efc6eee 只准备一份实包、一次安装。** 上节 `a069136c` 已提交；`skip 267` 按 DEBUG 匹配条件和前后实际值判断，不作为产品源码行号。`git diff --name-only e3941c18 HEAD` 只有 P551 报告、维护助手和运行清理脚本。用已核旧版正常包清单交叉检查，仅 `skills/teamsmith/tests/tmp-hygiene.sh` 需要更新。未启动容器、执行产品、打包、安装、清理或改旧现场。

预定原工作树一次 `team_bg_run`，唤醒后收取：

```text
bash /var/tmp/v235-packonly.RaQJYH/run.sh pack 8393690de77c82678db86a1d7adb340a3a0b17a39ad057df614781a439a77e9d
7536956c72a50bc74e0ef5192a4422dca9e65113f65288fe9f1e55aa0e533f6a  run.sh
312fe84fa698171ba9978e4becd50686c3f993f4c886804f4c22cb5cab7975f7  inside.py
68d087975c3fb93e5eaa0cf7d6e943bdcfd0f09e9764d3a43894c71b7f95771e  source.sha256
b20b0a2ba632fdc09f371f10fa4b185c23f5ab3aba46dff92faf829b48851d59  revision.diff
```

- 同目录 `revision.diff` 对 10:20 的 `/var/tmp/v235-fixed.aRcTOs`：只认 `pack`；各次驱动不同，改为分别核固定 `identity.ok` 59d25dba…、`targeted.ok` 0df7a6d6…及所列输入、各自绑定和同一 19 文件清单。其余身份条件不变，固定镜像、无网络、只读源、空私有 HOME/Git/npm/套接字和临时目录。仅新 `P=/var/tmp/p555-fixed.GUhixj` 下的 `{evidence,legacy,default}/pack` 三子目录可写，准备时均不存在；旧包和旧安装不挂载。`sha256sum -c binding` 三项 OK。删无关入口及 `TEAM_INSTALL_OLD_PACKAGE_FILES` 传递，297 行原件仅保留身份核对。
- 内层仅 `TEAM_INSTALL_KEEP=1 bash skills/teamsmith/tests/install-shape.sh pack </dev/null`。`:658–704,1679–1692` 原顺序先查声明、打包、清单，再安装、核实装与命令、执行同一前缀的 starter。不单调 starter，不跑 flip、§39 或 §40。身份、必需项失败立即停；查看 `pack.log` 原退出和跳过，查两个私有缓存的 npm 日志 argv/cwd/exit，应仅一个真正 pack 和一次该包的 global 安装；缺证、跳过、额外调用或差异不符均不接受，不另跑。`pack.ok` 只覆盖运行输入和日志，不能代替下面的逐文件核对。
- **只读比较方案。** 本轮已核上文 09:53 的 `E`（e3941c18）：`pack.ok` ed877ea7…、`sha256sum -c pack.ok && sha256sum -c binding` 九项 OK；原 `T/normal package` 里 `sha256sum -c package.sha256` OK，包 d5ff07b1…，两份清单均为 `c0d293e46c5b08a07bfe1c516e981f3d592c9ca319850421dcb119218da6106c`、120 行。获准执行完成后从新日志的保留目录确定新 T。沿用上次只读 Python `tarfile`，不展开到磁盘，分别按去除 `package/` 后路径记录普通文件字节、模式和 SHA-256，检查重名、增减、模式变化及精确大小；两版清单均须与实包排序结果相同。预期 119 项字节不变，唯一差异从 `bbf45e05…` 变成 `86fe8e40…`，须与只读新源同字节。另遍历新 T 的 `normal prefix with spaces/lib/node_modules/teamsmith` 与新包逐项比较，120 项均须相同。保留新 tgz、两份清单、SHA、npm 原件、starter 两个项目及完整安装；后续另审时须保持容器内 `/e/p/t/<新 T 名>/…` 绝对路径，不能拿旧安装替代或再装一次。
- **复用条件。** 仅在上述实际差异符合时，沿用 09:53 `e3941c18` 的 3.3：V222 过量、四个缺项及恢复、两份坏包 `fe4a6671…` 和 `fbb17744…` 分别触发全局冲突和包内信号入口缺失。`install-shape.sh` 未变，这些检查针对路径、声明、链接、命令及信号入口，不跑清理逻辑，不受该脚本内部变化影响。上节定点通过只证源码；包内清理、普通项目与其余 3.1–3.2、3.4 专项不在此次命令内。

## 10:31 UTC 续项 · 新正常包与同一次安装通过

**9efc6eee 只打包一次、安装一次，60 通过、0 失败、0 跳过。** 两版实包 120 个路径和模式完全相同，119 项内容不变，唯一更新的 `skills/teamsmith/tests/tmp-hygiene.sh` 与两处冻结源码逐字节相同。新包与同次安装全部 120 项路径、字节和模式均相符。故可按上节的具体范围沿用 `e3941c18` 的 3.3 证据，未在新版重跑反例。

按上节原命令 `team_bg_run` 一次 → 唤醒后 `team_bg_wait V235-packonly`，15.9 秒。原件 `E=/run/host/var/tmp/p555-fixed.GUhixj/evidence/pack`，`T=E/p/t/teamsmith-install-shape-work-0c9a453f.tJEvLD`。`pack.image`、`pack.receipt`、`pack.log:1–16,116–126`：镜像 fb553021…，9efc6eee / ebb1ebd8，绑定 8393690d…，仅 lo；`/work:ro` 的 32:445877246、三个新可写来源的 32:445898951–953 全部相符，两处临时目录初始为空。E 下 `sha256sum -c pack.ok && sha256sum -c binding` 九项 OK；`pack.log` 187 行 9,976 字节，尾部：

```text
== 结果 ==  ✓ 60  ✗ 0  SKIP 0
保留夹具目录：/e/p/t/teamsmith-install-shape-work-0c9a453f.tJEvLD
exit 0 ['bash', 'skills/teamsmith/tests/install-shape.sh', 'pack']
pack=ok
end=2026-12-17T10:31:55Z rc=0
```

**实际调用。** `find p -name '*-debug-*.log'` 恰两份，均在 T 的 `npm-cache/_logs/`，npm 11.19.1。以容器内 `/e/p/t/teamsmith-install-shape-work-0c9a453f.tJEvLD` 记作 R：

- `2026-12-17T10_31_44_648Z-debug-0.log`：cwd `R/normal package`，argv `pack /work`，无 dry-run，退出 0；`npm-pack.stderr` 的 120 项、shasum `6fb1971135bef8fda93a28891996f67acc24ecb4` 与实包一致。
- `2026-12-17T10_31_45_254Z-debug-0.log`：cwd `/work`，argv `install --global --prefix "R/normal prefix with spaces" --no-audit --no-fund "R/normal package/teamsmith-0.5.0.tgz"`，退出 0；`npm-i.log` 为 `added 1 package in 277ms`。该前缀 `bin` 仅 `team → ../lib/node_modules/teamsmith/bin/team.mjs`，version/help、四个包内入口和同一命令内 starter 通过。`starter/{linked,copied}` 均在；linked 的五个 Skill 和 `team.ts` 是指向该安装的绝对链接，后续必须保持 R 不变。

**独立比对。** 在 `T/normal package` 执行 `sha256sum -c package.sha256` → `teamsmith-0.5.0.tgz: OK`。`python3 -I -B` 用 `tarfile` 逐成员确认两份包全为非重复普通文件，按去掉 `package/` 的路径比对，重建清单与各自 `package-files.txt`、`installed-files.txt` 完全一致。新包 1,496,956 字节（比旧包多 465），解包文件合计 4,451,226 字节（多 1,445），含头及填充 4,544,512 字节。唯一变化的脚本 63,381 → 64,826 字节，模式 0600 未变。新包与新安装的 109 项 0600、11 项 0700 逐一相同，无额外链接。复核索引按路径排序、每项 `八进制模式 空格 文件SHA256 空格 相对路径 LF` 拼接 UTF-8 后计算，模式不带前导零。

```text
48b867d1da38dcc759d924e365a00c2bbf8df529009f623d67775efca96619cd  pack.ok
1b9d47f2f39d02a25175dc9eead8433de64b2e786b3ce2edad9f8493933dd483  pack.log
1b97e23a666e5db838449c62333616b4b2dd2c002431eda2cec0a94080f0ba92  .pi/team/state/bg/V235-packonly.log
c574b6262e0ac3889bdf4990134b2c3b1506962ca804f2bcb2a5a0841b95d889  teamsmith-0.5.0.tgz
c0d293e46c5b08a07bfe1c516e981f3d592c9ca319850421dcb119218da6106c  package-files.txt = installed-files.txt
86fe8e404e46f544eea7b2a1758d3061d198a82dca1c8c36bfce6c5bf9dcf4e3  tmp-hygiene.sh
e1e16f5590aa30b627b61efdf4d11c0ad540c82fa082ed184e2f2cee5c0bc7fb  e3941c18 旧包索引
031c5469668c37319028a0e98f15c11a793ac1657bba019fa3c1d297ec148740  9efc6eee 新包索引 = 新安装索引
```

所有现场保留，不重打或重装。没有另跑 starter、flip、§39、§40、清理或其它专项，未访问远端或发布。剩余普通项目和包内清理等 3.1–3.2、3.4 待另审。

## 10:33 UTC 续项 · 3.1 余项待审，未执行

**不需要重装、再初始化链接和副本项目或另跑 starter。** 已交 `11871f1e`；本轮只读核已有产物，准备下列命令。余项是两种来源的安装器、普通包 doctor、帮助与缺套件时的实际命令、一次正常 review 和一次遗留路径失败。未启动容器、创建样本、执行工具产品或测试，未写旧现场。

### 已有证据逐项对照

- **包、包装器、入口**：上节同一包及同次安装，`pack.log:116–126` 和 `T/normal package`；`bin/team` 的目标、同版 version/help、包内信号入口和真实 120 项清单均已核。任务 3.1 不要求重跑 3.3 或源码壳环境组。
- **链接、复制、项目 CLI、`/team`**：`install-shape.sh:1541–1562` 分两项目调用实装入口，随后实际调用两份项目内脚本恢复标签（`pack.log:127–144`）。本轮只读 `T/starter`：linked 的五个技能和 `.pi/extensions/team.ts` 六个目标均是 R 下同一次安装的绝对路径；`diff -qr --no-dereference` 比较实装 `skills/` 与 `copied/.pi/skills/` 无差异，`cmp` 实装 `extension/team.ts` 与 `copied/.pi/extensions/team.ts` 相同，SHA-256 `0bab1072896cdcbf7582f45e909175fa0f1ebfa776bb72220cd4401fbd25d3a3`，`:421` 注册 `team`。证明项目入口的安装来源，不声称启动过 Pi 会话。源码项目安装复用 V229 报告 `:198,251–253` 的 `30fe1204` 实际安装和旧链接/副本对照，`git diff --exit-code 30fe1204 HEAD -- skills/teamsmith/scripts/lib/cmd-init.sh package.json skills/teamsmith/extension/team.ts` 为 0；不把 V229 的 §18b 当成 §18 的根安装器实测。
- **说明**：读同次实装 `skills/teamsmith/SKILL.md:81–98`、`references/protocol.md:771–783`、`references/migration.md:223–246`、`T/starter/{linked/work/linked-ledger,copied/work/ledger}/PROTOCOL.md:59–75`。项目照配置验收；匹配安装版本的源码根运行 `bash skills/teamsmith/scripts/team` 加 `smoke`、`perf --container` 或 `perf --host`，参考环境看实际结果，性能不判正确性。迁移明确先查项目命令、脚本、CI，旧直调会原样失败，不自动换命令。未取外网材料。

### 待审入口与隔离

```text
bash /var/tmp/v235-normal.EnGxgb/run.sh normal 7a3b075dea4cd96d1cf4ac33d1d280c5b83a6deca5209bb4225fce6af148e1d2
f90f7bf94595ce4d01805348994db565874c664dc136d8da1fa4988ab8f8c3b6  run.sh
9b93bef79eee17e0458dc7ce662277c9e08838d3091fa7d43d139a812a2a6daa  inside.py
82274644118cea9980b953318b46daa6123bbc81bfa6f500dca7403a0fbeeb79  normal.sh
68d087975c3fb93e5eaa0cf7d6e943bdcfd0f09e9764d3a43894c71b7f95771e  source.sha256
d0d536b4cda5f12e9f37cf1346ec5aaca28af2797900061b22ba95f466964b0a  revision.diff
```

`revision.diff` 对上轮 `v235-packonly.RaQJYH`，四份 `sha256sum -c binding` OK。去掉打包入口，只读核 `identity/targeted/pack` 三份既有结果、tgz c574b626…、原源及驱动摘要。`/work:ro` 仍是 9efc6eee；新增唯一只读来源 `T/normal prefix with spaces` 原位挂到 `R/normal prefix with spaces`，不挂原证据父目录、starter 项目或其它安装。新 `P/{evidence,legacy,default}/normal` 三处分别挂 `/n`、`/tmp`、`/var/tmp`，准备时均不存在。挂载表把 `\040` 还原为空格后逐项核五处来源、权限、无嵌套和独占，重算实装 031c5469… 及 bin 目标。固定镜像、断网、无 TTY、私有进程和空环境，`/n/r/{h,t,u}` 分别放 HOME、TMPDIR、tmux socket，Git、缓存及状态均在新目录，不能访问宿主真实项目或终端。

### 预定检查与停止条件

1. `/n/r` 下按 §18 的 `install.sh --target` 短路径，只读实际包、只读匹配源各做一次默认链接，源另做一次 `--copy`，目标全新。两方 `scripts/team` 已可执行，只有源码有可执行 `tests/smoke.sh`；旧版链接后无条件 chmod 会因来源只读退出。核安装器返回、实际目标、可执行位、自检提示和原件目录，不执行 smoke，也不人为破坏原权限。无 npm 操作。
2. 两个全新 Git 项目 `/n/r/{ordinary,legacy}` 用原实装 `bin/team init --no-skills` 写不同 `--gates`，不让项目副本替换正在验的入口。在 ordinary 的主工作树执行 doctor；为新项目准备 `openspec/specs`，保留 OpenSpec、Pi、JS 实际检查。私有空 HOME 没有用户插件，**仅此命令**按 `tests/install-shape.sh:216–218` 现有做法以 `TEAM_REQUIRE_MAGIC_CONTEXT=0` 将无关的插件缺失报为警告。不放假 Pi、不改项目配置；不是默认依赖全通过证明。期望退出 0，由原输出判断是否明确要求同版源码而非重装。随后 `smoke/test/perf` 各一次英文 `help <命令>`、中文 `<命令> --help` 应 0；各一次实际命令应 1 并给出版本来源。预先确认包内没有两套脚本，断网，不运行源码套件或测量。
3. 复用 §10 `smoke.sh:6505–6518,6559–6566,6704–6706` 的不同作者/验证者、独立检出、命令与判定原件，不用显式套件锁样例。各项目在 `.worktrees/dev` 提交候选，`.worktrees/verify` 从 main 分离，分别在后者真实 cwd 调用同一含空格的 `bin/team review T1.1 --dir /n/r/<项目>-checkout` **仅一次**，目标是从候选分离的第三处干净工作树。父进程不传锁参数，不设 `TEAM_SMOKE_LOCK` 或 `SMOKE_LOCK`；由 Git 公共目录得到各自 `/n/r/<项目>/.git/.teamsmith-review.lock` 及旁侧登记，运行状态在 `/n/r/t`，`cmd-review.sh:1126–1133,1437–1466` 子命令切至该 checkout、关闭 fd 6–9，不再调 review 或任何套件。默认套件锁即使被误用也在私有 TMPDIR，事后查记录与现场。
4. 正常配置 `bash project-check.sh` 真实检查候选 `feature.txt`，向 `/n/r/check.receipt` 追加 cwd、完整 SHA、实际退出，必须恰一行且退出 0。遗留配置直接 `bash '<实装 skills/teamsmith/tests/smoke.sh 绝对路径>'`，预期外层 1、记录 FAIL、原始日志点名该文件 `No such file or directory`，不用包装脚本替换原命令。两次分别留 `config.{before,after}`、实际 `command.{before,after}` 对照输入和主树、`docs/team/reviews/T1.1.md` 与 `T1.1-verify.log`、各 `*.out`、cwd/argv/rc，人工查执行者、SHA、命令、排队与实际结果。首个隔离、准备、退出、预期错误或回执不符即停；原件不符不予通过，不重试。未包含 3.2、3.4 或宿主清理。

## 10:41 UTC 续项 · 3.1 余项通过

**普通包实际执行项目原命令一次并通过；旧配置直接调用缺失文件，原错误与 FAIL 完整保留。** 两个项目的配置和命令均未改写。结合 `11871f1e` 的实包、同次安装与 `caa0315c` 所列项目产物、说明、未变范围，3.1 本次所需证据齐全。没有重装、重打、重试、共享验收、下载、清理或执行 3.2、3.4。

一次按上节命令 `team_bg_run`，唤醒后 `team_bg_wait V235-normal`，13.7 秒。原件 `N=/run/host/var/tmp/p555-fixed.GUhixj/evidence/normal`，对应 `/n`。`normal.image`、`normal.receipt`、`normal.log:1–28,118–120`：无 TTY、只有 lo，固定镜像 fb553021…、9efc6eee / ebb1ebd8、绑定 7a3b075d…，旧三阶段结果及 c574b626… 核对通过；`/work` 与原 R 下含空格前缀只读，分别 32:445877246、32:445899655，原位实装索引 031c5469…；`/n`、`/tmp`、`/var/tmp` 分别 32:445911732–734，五项实际来源全部相同于预期，两个临时目录初始为空。HOME、TMPDIR、TMUX_TMPDIR 分别 `/n/r/h`、`/n/r/t`、`/n/r/u`，未传锁覆盖。结束后只见各自的 `.git/.teamsmith-review.lock`（ordinary inode 445912472、legacy 445912706）；两份记录均只列项目锁，排队 0s，运行 0s，硬超时 1800s。私有 TMPDIR、两临时根和 npm 缓存无残留，套接字目录下仅空 `tmux-1000`。父子路径依据同上节，未另行跟踪进程。

- `normal.log:121–126`、`{package-link,source-link,source-copy}.out`：三次均 0，均有五项，无 CLI 自检失败。逐条核链接目标分别是原安装或 `/work/skills`；`diff -qr --no-dereference` 比较宿主只读源 `skills` 和 `N/r/source-copy` 无差异。包内 CLI、源码 CLI 与 smoke、复制后的两个脚本模式均为 0700。普通包无 smoke 仍能装完，两份可执行的只读链接来源都未因 chmod 中断。
- `doctor.out:1–22` 和末行：实装 0.5.0、主树 `/n/r/ordinary`、Pi 1.8.0、OpenSpec 1.16.0；退出 0，0 失败、8 警告。仅该命令将空 HOME 的记忆插件缺失降为警告，未据此证明默认依赖齐全。perf 行明确同版源码 `perf --container` 和 `perf --host`，没有把正常缺套件误报为安装损坏。
- `normal.log:131–148` 与 `{smoke,test,perf}-{en,zh,run}.out`：六份帮助均 0，英文 `help <命令>` 和中文 `<命令> --help` 说明普通包不带套件，smoke/test 指向同版源码 smoke，perf 区分指定镜像与非参考宿主。实际执行三次均 1，点名缺失脚本，打印 `git clone --branch v0.5.0` 与源码运行命令，未报告通过或测量。两个 init 日志中的 `skip` 是预定 `--no-skills` 不重复安装，不是跳过上述检查。
- `normal.log:149–158`、`{ordinary,legacy}-review.out` 和 `r/{ordinary,legacy}/docs/team/reviews/T1.1{.md,-verify.log}`：不同私有项目，调用者 cwd 各是本项目 `.worktrees/verify`，两份记录均为执行者 `verify`、分支 `task/T1.1-check`、独立检出干净、实际 ran，作者报告为 dev。正常执行 `bash project-check.sh`，记录 `ee06371d3`、PASS，外层 0；`r/check.receipt` 恰一行，独立日志 `project check rc=0`。旧路径在 `/n/r/legacy-checkout` 对应 `87805a351da8b961e73bd7400f6e2681759aabbc`，记录执行 `bash '<下列完整路径>'`、FAIL，外层 1，原始日志只有下列一行错误。两次 `config.before/after` 和 `command.before/after` 各自逐字节一致，正常摘要分别 ed19e9f0…、bbf1ae51…，旧项目 c7484377…、e4fc7ea4…。

```text
cwd=/n/r/ordinary-checkout sha=ee06371d3386da9fa2cf43d224f52d168d87c76f rc=0
bash: /e/p/t/teamsmith-install-shape-work-0c9a453f.tJEvLD/normal prefix with spaces/lib/node_modules/teamsmith/skills/teamsmith/tests/smoke.sh: No such file or directory
normal=ok
end=2026-12-17T10:41:32Z rc=0
19bb4547894ce256ef74d2293c90952e85dc0f3e96efb5a43aa2057e9704092f  normal.ok
f0d88db6cd99a342d9cc089ea6ce55a919d4e95b01bb57d52d5d973261303c07  normal.log
a7e40975e36a52e97320ab3db31bd6aef5979bf2051ecd5bfec5bc71d945be08  r/check.receipt
d1ab5ade3288b05f55190c474b77c055fbf5c5237f7e87d08afa935e1143eb03  r/ordinary/docs/team/reviews/T1.1.md
d2c3ed98bc8ccad4362f2c936dd30ac66cca4f858e1164b772d245cd1eb9cc51  r/legacy/docs/team/reviews/T1.1.md
9a4a1307fe3d3d9f63a28fe06cdd1aa13ddb40f1ba1ce746720ff42082472310  .pi/team/state/bg/V235-normal.log
```

`cd` 至 N 后 `sha256sum -c --quiet normal.ok && sha256sum -c --quiet binding` 返回 0，36 份结果与输入、4 份驱动相符。保留所有原件和原前缀。

## 10:43 UTC 续项 · 3.2 与重合占用检查待审，未执行

**计划在同一次安装、两个新项目内执行容量拒绝实际打印的 9 条命令及默认项目清单中的 2 条旧目录命令。** 仅四次正式回收各允许下表一项消失。另有普通安装拒绝整机选项、同一占用进程主线程退出后仅预览，各预期 3 且不得变更。全部是容器内新样本，不触及宿主实际清理或真实容量。本轮只读核源码与既有原件，在指定目录写方案和差异，未执行驱动、启动容器、建样本、观察进程、打包、安装或清理。

```text
bash /var/tmp/v235-usage.X0N9nC/run.sh usage 4c30d4fed3847067a3325d5c6d1f923be01be14ecba4603e9e23ced882ff88f8
bad7f6eb515e977860dca7731df935c2e0e778fe43a88e9f21c7acf454277950  run.sh
aad50940f558a31d2f3847a158be6e12eb0e4a764a8e3677b851d5287211bb01  inside.py
ade38e3abf365832d8c8e48cbbe172ec5a971d2902468bde1de9268e8d9f4087  usage.py
68d087975c3fb93e5eaa0cf7d6e943bdcfd0f09e9764d3a43894c71b7f95771e  source.sha256
7ee7676671ce83978e656f01a4896c8afcbef040f4b0049743692387cd0b681f  revision.diff
```

- `revision.diff` 前两段对 `/var/tmp/v235-normal.EnGxgb`，末段新增 `usage.py` 取代普通项目步骤，不带 `normal.sh`。`cmp` 19 文件清单相同，`sha256sum -c binding` 四项 OK。原 9efc6eee 和含空格前缀仍分别原位只读，原镜像无网络、私有 PID 和 IPC；另三处仅 `P/{evidence,legacy,default}/usage`（准备时均无）分别挂 `/n`、`/tmp`、`/var/tmp`。先核已有四份 ok、tgz、五处实际来源与权限、初始空目录、实装 031c5469…、无 lsof。未证明即停。下文路径全在此隔离环境内。
- Git、HOME、缓存、套接字、项目和输出均在 `/n/r`，撤掉上步 TMPDIR 后只给覆盖例显式传值。每项目用同一次实装 init `--no-skills`、board 和样本 T1.1 准备 `task/T1.1-smoke-task` 的 `.worktrees/dev`；只用 `dispatch --print`，无真实派单、模型、验收或源码套件。`smoke.sh:1971–1975,3796–3803,3847–3900,3952–3956` 的内存、swap 和磁盘表：临时目录 122880 KB / 40000 inode；工作树充足。三次拒绝须仅此原因并返回 1；同场同读数 doctor 为 0 且点名目录、来源及警告，沿用 3.1 只给 doctor 的 `TEAM_REQUIRE_MAGIC_CONTEXT=0`。
- 自定义项目 `/n/r/custom` 从 `.worktrees/verify` 调，显式主树配置，`work/records/reviews` 仅在主树提交记录，分出所有工作树后才提交。默认项目 `/n/r/plain` 从主树调，无配置或目录覆盖，记录 `docs/team/reviews`。按 `common.sh:70–105,4231–4247` 独立核 `printf /n/r/plain | sha256sum` 前八位 632f93dc，不得取安装路径。按 `:4493–4547` 和原 §6b 逐行核 `env -u`、空值、含空格路径转义、`--root`、有无显式 `--config` 和实际参数次序。执行只用原输出行 `bash -c`，不重建、不传模拟读数或补路径，旧目录两行保留缩进。只取默认项目清单的旧目录命令，不去运行清单中其他建议。

|次序、目录、来源|只有实际回收才允许消失|全程必须保留|
|---|---|---|
|自定义 `/n/r/shared scratch`，config|`review-T5.5` 与其中 `.git` 指针|有真实打开文件的 `teamsmith-busy`、未标记 `teamsmith-unmarked`、同 ID 外仓 `review-M8.2`、本项目仍登记 `review-W1.1`|
|同一自定义项目 `/n/r/override`，tmpdir 覆盖配置|`teamsmith-override` 与其标记|配置原目录、两个项目及其记录，输出须说明覆盖|
|默认 `/var/tmp/teamsmith-plain-632f93dc`，default|`teamsmith-default` 与其标记|旧目录不得提前变化|
|默认项目清单旧目录 `/tmp`，tmpdir|`teamsmith-old` 与其标记|`teamsmith-unmarked`、同 ID 外仓 `review-M8.2`、`teamsmith-smoke.lock`、`.teamsmith-smoke.lock.machine` 及其 `.holder`、`.runs/1.run`|

原 `smoke.sh:23104–23127` 的 T5.5 用本项目 Git 公共目录、未登记，改为只在主树非默认目录有已提交记录；须在预览和实际输出同时命中 `记录：ok` 及完整路径。M8.2 的两处外仓样本交叉用另一个项目真实 worktree，本地各有同名记录；W1.1 也有记录，不能靠缺记录保护。预先核顶层、Git 公共目录、登记清单、主树记录和关联工作树缺项。其余可回收目录按原例留匹配项目、精确路径和 run 的标记与独立台账。样本及内容置两小时前，不降低 30 分钟门槛。所有台账、两项目头提交与登记、配置及记录、锁文件、其他目录均不许删除或改写。锁只是私有旧目录内的原样对象，不取锁；默认锁路径只可能落在私有旧目录或覆盖目录。

**进程与前后比对。** `TMUX_TMPDIR=/n/r/u`，仅私有 `tmux -f /dev/null -L v235` 启一会话，另留无监听的 Unix socket `old`。先用实装脚本 `--sweep --tmux-sockets`，须 3、指向同版源码且合格目录也在。之后每步查原 server PID 与启动值、socket 路径与 inode、pane PID、会话可答，逐次比对目录和普通文件的名称、inode、模式、mtime、内容摘要及两项目登记；无信号命令，不执行源码整机动作。正常收尾只关闭本次占用子进程输入，私有终端随容器退出。

同一个 Python 子进程名含空格、右括号和换行，真实打开 `teamsmith-busy/held`，登记实际 PID 和启动时刻。自定义项目仅给清理器配置换行/制表符 IFS，留配置原件、`/proc` 实际状态/线程数/启动值、fd 目标，清单须判存活、命中 PID(fd)，预览和实收均须保留。最后让该进程主线程用 `pthread_exit` 退出，另一线程继续持有文件；必须直接核到同启动值、主线程 Z、线程数大于 1、工作线程非 Z 且 fd 仍在，才额外调用一次实装 `--sweep --dry-run`。前后同证，须明确占用证明不完整、拒绝该目录、无回收项、退出 3。不能形成现场不计通过，不代替 3.4 独立专项。

`usage.log` 记 cwd、实际命令、退出码和进程取值；`r/meta/` 留原始输出、表和逐步快照。每次正式回收前必须已有本次原预览 0、准确目录/项目/记录、唯一计划与不变快照，实际返回 0 后只扣表中目标再比对。任何非预期退出、对象变化或缺证立即停、保留原件，不重试；最终仍逐份看原输出，不仅凭外层返回码。

## 10:52 UTC 续项 · 3.2 原件复核未通过

**BLOCKED: 自定义项目每次清理都先报 `invalid variable name`，两次清单还误报 `df 失败`。** 首个意外在 `r/meta/machine:1`，早于第一次预览。我的临时驱动 `usage.py:9–16,122–139` 检查了返回码、必要提示和前后状态，没有拦下额外报错；作业已经跑完，收取后逐份读原件时才发现，**没有做到在首条意外输出处停止**。四次实收均在这条报错之后，实际只删除批准的四个私有目标，不能据此外推整项通过。发现后即通知 PM，未重试、未扩大、未新增任何执行。下列结果只陈述已发生的事实。

### 原因和最小建议

- `r/custom/.pi/team/config.sh:134–135` 只给 `tmp-hygiene.sh` 设 `IFS=$'\n\t'`。`r/meta/{machine,config.status,config.preview,config.sweep,override.status,override.preview,override.sweep,threads.preview}` 共 8 份都是首行报错。无此设置的 `plain.*`、`old.*` 没有同类错误。第一处原文（略同一安装路径）：

```text
scripts/lib/common.sh: line 964: TEAM_PULSE_INTERVAL NUDGE_GAP MAX_RESTARTS PENDING_BOARD REBUILD_TMUX WINDOW: invalid variable name
tmp-hygiene: --tmux-sockets 只属同版本维护源码；普通安装不执行目录或 tmux 清理。
  从同版本源码运行：bash skills/teamsmith/tests/tmp-hygiene-checks.sh --sweep --tmux-sockets
```

- `common.sh:979,1015–1016` 在本 Shell 加载配置，`:1102` 调 `team_pulse_legacy_vars` 时，`:951,962–964` 的空格列表没有分成六个名字，整串用于间接取值才报错。配置自身返回正常；`tmp-hygiene.sh:44,117–120` 没有因此退出，后续仍运行。`config.status:6`、`override.status:6` 分别称 `/n/r/shared scratch` 和 **没有空格** 的 `/n/r/override` 读不到余量；`tmp-hygiene.sh:862–868` 的 awk 输出两列间是空格，两个 `read` 仍用同一非默认 IFS，第二列会为空，无须 `df` 真失败即可触发。`plain.status:5` 同一设备显示可用 22.3 GB、总 930.2 GB。此处未单独执行 `df`，不将两条警告当作机器实际余量不足。
- 建议 P551 只在加载项目配置的边界隔离 IFS：配置内仍能按自己的方式拆分，返回后立即恢复调用方原值，保留配置退出码及其余配置作用；**不能只在 `team_load_config` 返回时恢复**，因为 `:1102` 在返回前。不要通过静音、改用默认配置样本或绕开真实调用来处理。下次临时驱动对独立清理器分存 stdout/stderr，正常命令 stderr 非空即停，预期拒绝只接受原规定错误，清单须有可用/总量；先看报错和前后状态，再允许下一步。若修订触及包内文件，须重新核冻结范围与实装，原安装不可当作修订版。未改产品、驱动或原件。

### 这次实际作用范围

上节精确命令仅一次 `team_bg_run` → 唤醒后 `team_bg_wait V235-usage`，17.4 秒，外层 0。`E=/run/host/var/tmp/p555-fixed.GUhixj/evidence/usage`，下列路径相对 E。`usage.image`、`usage.receipt`、`usage.log:1–16,118–145` 核镜像 fb553021…、9efc6eee / ebb1ebd8、4c30d4fe…、实装索引 031c5469…、仅 lo、原源及安装只读 32:445877246、32:445899655，三个独占写入来源 32:445925960–962 完全匹配；两个临时目录初始空，无 lsof。两次 init、board 各 0；仅三次 `dispatch --print`，模拟可用 120.0 MB、40000 inode，均以唯一容量原因退出 1。三次 doctor 同目录同来源，0 失败、8 警告，退出 0，仍仅 doctor 降级记忆插件要求。

收取后只读比对：Python `ast.literal_eval` 取 `usage.log:149–181` 实际 `bash -c` 的第三个参数，逐字比较 `r/meta/{config,override,plain}.refusal:5–7`、`plain.status:14–15`，11 行分别唯一相同，含旧目录行缩进。三份清单及四对预览/实收均返回 0。逐对读取 `r/meta/*.json`，14 次对比均无新增或存量变化，只有下表实收各少两项；每次预览与前一步相同。所有下列绝对路径只在容器内。

|来源|实收后快照条目数|唯一少的目录及其文件|
|---|---:|---|
|config，从 `/n/r/custom/.worktrees/verify`|60 → 58|`/n/r/shared scratch/review-T5.5` 和 `.git`；预览与执行均引用主树 `/n/r/custom/work/records/reviews/T5.5.md` 已提交，blob `a1bfd494…`，关联树和默认位置均无该记录|
|tmpdir 覆盖同项目配置|58 → 56|`/n/r/override/teamsmith-override` 和 `.teamsmith-tmp`，拒绝、doctor、清单和预览均点名覆盖|
|default，从 `/n/r/plain`|56 → 54|`/var/tmp/teamsmith-plain-632f93dc/teamsmith-default` 和 `.teamsmith-tmp`；旧目录未动|
|清单指定旧目录，仍是 `/n/r/plain`|54 → 52|`/tmp/teamsmith-old` 和 `.teamsmith-tmp`|

两处外仓 M8.2、两处未标记目录、登记 W1.1、占用目录、四份台账、锁及 `.holder`、`.runs/1.run` 全程未变；两项目 HEAD、注册列表、配置和记录与原件一致。`initial.json`、`machine.json`、`config.preview.json` 同 `80817123…`，普通包整机选项返回 3、给出同版源码入口；其后同样本 T5.5 确实可回收。每次可查询同一 server 3569、启动值 28984327、pane 3570，监听和陈旧 socket inode 分别 445926620、445926621。没有运行源码整机选项。

`usage.log:145,151–181` 名称含空格、右括号及换行的 PID 3571 状态 S、1 线程、启动值 28984327、fd 3 指向 `teamsmith-busy/held`，清单报存活并点名 `3571(fd)`，预览与实收均按占用保留。`:182–185` 同一 PID 和启动值，主线程 Z、2 线程，`/proc/3571/task/9064` 仍为 S 且 fd 3 指向原文件；最后只预览，返回 3，明确占用证明不完整、拒绝该目录，未列回收目标。`old.sweep.json`、`threads.json`、`threads.preview.json` 同 `4400b9a4…`。这是预览证据，不替代 3.4 独立专项。未运行其他测试、实派、宿主清理、打包或安装。

```text
usage=ok
end=2026-12-17T10:52:27Z rc=0
fe88ab3f2bc760102d5d6ab3ed8e8fd08ed6748b6f8388491ff5aa216b9bd0eb  usage.ok
f201ad995309e7c18830a39b6c02df4a5f20176e2c9f52e3ffb548c36ea46074  usage.log
4e193cb6a621356f7aef8a3767e8856d9406dd08eb085e07bc429e3f1f08cf53  .pi/team/state/bg/V235-usage.log
```

E 下 `sha256sum -c --quiet usage.ok && sha256sum -c --quiet binding` 返回 0，49 份输入/结果与 4 份驱动相符。后台日志只剩尾部，依据为 E 下 188 行 `usage.log` 与 `r/meta` 原件，不能将驱动末行当作验收结论。

## 10:55 UTC 续项 · c6b68875 配置加载边界只读复审

**静态通过。旧实装的 8 次报错与两次余量缺失有同一原因，新代码在两个使用点之前已恢复原分隔方式。** 这不是修订版实测，`f20e589c` 的 3.2 失败结论仍在；建议仅补自定义配置受影响路径，并将预览和真正回收分开交审。

**范围。** `/var/tmp/p555-review.4NGbYi` 的 `git rev-parse HEAD 'HEAD^{tree}'` 为 `c6b68875fae422e952d9259c9cddac13b0a9e0bb`、`40ff9b40c14983b0e4bdf2695480a6e379b516e6`。前后 `git --no-optional-locks status --porcelain`、`git diff --check 9efc6eee HEAD` 无输出。`git diff --name-status 9efc6eee HEAD` 只有 `scripts/lib/common.sh`（以下脚本相对 `skills/teamsmith/`，+4/−1）与 `docs/team/reports/P551-dev2.md`（+13/−1）。作者分支 `b17d644c` 改脚本、子提交 `e617830f` 改报告。仅限这两个文件，`git diff --exit-code e617830f HEAD -- …` 为 0，`git ls-tree` 均为 100644 `ca173f4c…`、`9e0714a7…`；不是说两分支整树相同。

**为什么能修复本次错误。**

- `common.sh:1005–1024` 在函数内保存调用时是否设置和完整值，`${IFS+x}` 不把空值当未设置；原先 unset 则执行 `unset IFS`，原先显式空字符串则恢复为空，常规值和尾部换行由带引号的直接赋值保留。配置仍在同一 Shell 内执行，期间可自行改变或取消 IFS；返回第一条赋值先接住 `$?`，才恢复，早于环境覆盖和 `:1105` 的旧变量遍历，也早于清单的 `tests/tmp-hygiene.sh:862–868`。未选中配置不进入该段。
- 不把“恢复原值”误读成“强制默认值”。若某个直接 source 库的调用者**本来**就传入空 IFS 或仅换行/制表符，`:962` 的空格列表仍无法按空格拆开。此处是原行为，不是本次修正承诺改变的输入。旧原件 `usage.log:146–185` 的真实入口是新 Bash；`r/custom/.pi/team/config.sh:134–135` 明确在清理器加载期间才改 IFS。恢复后按启动时正常空白分隔，`:964` 不再把六个名称当一个变量，清单也可分出可用量和总量。`r/plain/.pi/team/config.sh:68` 只有空临时目录配置，未改 IFS。
- `_env_pairs` 仍先存环境，加载后再按原顺序恢复，新增两个小写局部变量不属于 `TEAM_*`；不新开子 Shell，保留配置变量。`:1034–1046,1163` 的调用工作树、主树和其下资料路径不变，`:4245` 仍为 TMPDIR 优先于项目设置，再用默认；`:4495` 打印命令未变。`:1018` 保留的是整个配置返回码，不是文件内每条命令的返回码。`tests/tmp-hygiene.sh:109–121` 显式配置不可读、加载器失败或配置返回非零仍在解析基准和扫描前退出 3；配置非零时仍打印原码及路径。不能据此声称所有 CLI 都检查 `_TEAM_CONFIG_SOURCE_RC`：`scripts/team:111`、`scripts/lib/cmd-bootstrap.sh:315`、`scripts/panel/draft-send.sh:63` 共用加载器，未新加清理器的退出规则。帮助早于加载；此次未动 Pulse 行为、清理判据、锁、安装器或文档入口。

**最小补验建议，未准备或执行。**

1. 原 `9efc6eee` 包 `c574b626…` 清单第 51 行就是 `common.sh`，不能把原安装称为新版本。重新固定来源、身份与隔离后，沿用 `install-shape.sh pack` 一份新正常包和一次新含空格安装，留同一前缀；对照两版 120 路径、模式和字节，只应此文件改变。用新安装的 starter 覆盖普通配置入口；若实包差异超出预期先停。
2. **先不删，人工看原件。** 同一私有自定义项目关联工作树、主树非默认记录、含空格目录和原 `:135`，仍取实际容量拒绝与 doctor、config 和 override 清单及预览。正常清理命令 stdout/stderr 分开，stderr 应空；清单两列实际容量和 inode 都要有数（该设备 0/0 允许），目录/来源、记录、占用及唯一计划必须相符。预期拒绝（普通包整机、配置返回已知非零、主线程已退仍持有文件的预览）只认各自原输出与退出，不能只看关键词：例如 `machine` 只能有上节后两行，配置失败要点名原码和文件，多线程须明确整次停止。沿用原样本时保留初末状态；无需再造整组模拟进程。每项有额外错误或缺列就停。**到此先交实际命令、完整输出、状态和目录对照，不把正式回收接在同一自动作业后面。**
3. 若需闭合新版两个实际回收，由 PM 和验证者先核前段原件，再单独列入任务书。仅对新私有样本中再次核实的一致身份、记录、占用、唯一预览与命令，分别只准 `review-T5.5`、`teamsmith-override`；不能拿旧 PID 或先前容器快照当作下一次仍在占用。旧版 `usage.ok fe88ab3f…` 的 `plain` 与 `old` 五行没有该报错，默认配置不改 IFS，目录、命令生成和回收代码未变，可沿用其原始差异与锁保护证据。上节自定义组四次目录变化中的两次只能作旧行为对照，不可覆盖报错。3.1 普通项目及 3.3 既有证据依上列差异限定复用，§40 文档与 P122 不重复，仍缺的 3.4 独立项另计。

本轮只读 Git、源码、文档与旧原件，未运行任何配置、产品、样例、测试、容器、打包安装、进程观察或清理，未写临时驱动或改现场。

## 10:58 UTC 续项 · c6b68875 隔离身份一次通过

**新源码、镜像和四处目录来源相符。本次只核身份，3.2 仍未通过。** 仅在 `/var/tmp/v235-config.x9JRUW` 准备，先核 10:20 原绑定 9ecac20d… 和三份文件，逐行看 `revision.diff`：`run.sh` 只换 base、host、fixed、提交和树，`cmp` 核 `inside.py` 无变，19 项 `source.sha256` 只替换 `common.sh`（7d8f6b45… → 333b54c5…）。独立检出与宿主 source 均干净、19 项逐一相符。`identity` 在执行任何产品步骤之前直接退出；保留原驱动其它分支仅为核差异，不调用。

```text
bash /var/tmp/v235-config.x9JRUW/run.sh identity 304aef489373ae77c3817917fc642f2616eb6bb98fd35254a31e2808af4d2ab1
source c6b68875fae422e952d9259c9cddac13b0a9e0bb 40ff9b40c14983b0e4bdf2695480a6e379b516e6 clean detached depth=1 no remotes/alternates
identity=ok
end=2026-12-17T10:59:36Z rc=0
5485ee708fbb393704ac801b40a72a84ad8203e5f9c50e2c864658af28c54017  revision.diff
4b423c6d7c21bc936355b317d224df6aeffa2ad4dd627fb74fb6be5ba615e271  run.sh
a40355fe95c8beecad4cdcb19b56ba16115ae523e12e78b9eb6d4e8b03135fd5  inside.py
3becfd188db83cb43c397a45a9f2b59d49e9566c555d811aa13c0a465046d6c8  source.sha256
12bf2ca8ed96842b16ff070da62544a27d3e70c754ffcac45bb33ea6409f40f4  identity.ok
6b1ee4ad9f63c4fe03b4a1e42b83225e69ec893af88a5f914495461efe1e9915  identity.log
5ce605fccc7b9de75d4b2b0f342ea46540ac2aba2e9821f3acb6bd9847d810f9  identity.receipt
782d1d48cf319de4244fa7b18b7e88efd9972b67e5cfa27a3a2417266438a5e0  identity.image
50a337cd4e6c8484bcc0809edd2779cf409713f2450ac2c30b11d4f82674fb9c  .pi/team/state/bg/V235-config-identity.log
```

原工作树 `team_bg_run` 一次，唤醒后 `team_bg_wait V235-config-identity`，10.5 秒。原件 `/run/host/var/tmp/p555-config.YkaQsO/evidence/identity`，`identity.image`、`identity.log:1–31,116–120` 核固定镜像 fb553021…，无终端、只有 lo；`/work:ro` 是新 source（32:445937858），`/e`、`/tmp`、`/var/tmp` 仅新 `{evidence,legacy,default}/identity`（32:445944269–271），实测逐一符合，未挂原包或旧现场。两个临时目录开始和结束均空，HOME、Git、npm、tmux 在 `/e/i`，退出后 i 下只有十个目录，锁目录空。V222 输入副本 297 行、4a074402…，58 个工具和六个源码入口可执行，proc 可读，无 lsof。在原件目录 `sha256sum -c identity.ok && sha256sum -c binding` 九项 OK。

**下一步仅建议：** 以 `v235-packonly.RaQJYH` 的正常包单项为准，换本次路径、版本、19 项与本次 `identity.ok`，不带旧 targeted 前提，不用身份驱动里的 `pack flip`。一次打包、一次安装后按上节逐项核 120 文件；预览、人工核原件、正式回收拆开。未准备下一阶段，未运行产品或样例、取锁、打包安装、测试、清理或重试。

## 11:00 UTC 续项 · c6b68875 单次正常包方案待审（未执行）

**仅在 `/var/tmp/v235-repack.ufI0YU` 准备正常包单项。** 上节已提交 `9250c2e8`。拟在原工作树获准后仅一次 `team_bg_run`，收取后逐份核原始输出：

```text
bash /var/tmp/v235-repack.ufI0YU/run.sh pack c3a551ef14741834fee51c0a9e4627dde6ef040aa173a9ef99e7eb700286d7b9
de660cfe820ec9f6fc1a320dc20f808472b3ce0e195a557ae98c02206d2cf4dd  run.sh
312fe84fa698171ba9978e4becd50686c3f993f4c886804f4c22cb5cab7975f7  inside.py
3becfd188db83cb43c397a45a9f2b59d49e9566c555d811aa13c0a465046d6c8  source.sha256
6298bde6f36c49fe5aa20c2beda0e5142c71435e0739c69d22ab1d755f55f4f2  revision.diff
```

1. `revision.diff` 对 10:28 `v235-packonly.RaQJYH`：只改三个路径、提交和树、将前置换成新 `identity.ok` 12bf2ca8… 并去掉旧 targeted 输入；19 项仅 `common.sh` 摘要变更。`inside.py` 逐字相同，仍只允许 `pack`。旧绑定 8393690d… 与新绑定各三项、上节 identity 九项均核对相符；两处新源均 c6b68875 / 40ff9b40，干净，19 项相符。原镜像断网；仅 `/var/tmp/p555-config.YkaQsO/source` 只读挂 `/work` 和全新 `{evidence,legacy,default}/pack` 分别挂 `/e`、`/tmp`、`/var/tmp`。准备时三处均不存在。旧源、旧包和旧现场不挂、不传给验证命令。
2. 内层仅 `TEAM_INSTALL_KEEP=1 bash skills/teamsmith/tests/install-shape.sh pack </dev/null`。身份、来源、执行前空目录、摘要不符不启动产品；原必需步骤非零即停、保留日志，不重试。查 pack 原输出及 npm 两份 argv/cwd/exit，确认仅一次实际打包和一次对该 tgz 的含空格安装，starter 仅随本命令执行。任何跳过、额外调用、意外报错、缺证或下述差异越界均不接受，不能只认 `pack=ok`。留存 tgz、哈希、两个清单、实际前缀原路径、两个 starter 项目和完整日志，后续不得挪动或另装。
3. 旧包只作只读对照。重核 `11871f1e` 原 9efc6eee 实包 c574b626…，`sha256sum -c package.sha256` OK，两份清单各 120 行同 c0d293e4…，第 51 行 `skills/teamsmith/scripts/lib/common.sh`，旧安装该项 7d8f6b45…。新包产生后沿用 10:31 内存逐项比对，须无重复、额外链接、路径或模式变化，119 项同字节，只有这一项变为新源 333b54c5…；新包与同次安装 120 项全部相同。成立才按 `83c10cc3` 的前提沿用 3.1 其余普通路径、3.3 缺项/过量与坏包、3.2 默认和旧目录证据；旧 targeted 仅证未改的文档与 P122 既有场景，未在此版执行。不改判 3.2 自定义项目，预览及人工核对、实际删除分别另审。本轮未启动容器、运行产品、测试、打包安装或清理。

## 11:02 UTC 续项 · c6b68875 新包及同次安装通过

**正常包 60 通过、0 失败、0 跳过。只打包和安装各一次。** 两版 120 个文件路径和模式不变，119 个文件内容相同，唯一变化的 `skills/teamsmith/scripts/lib/common.sh` 与两份新冻结源码相同；实装 120 项与新包完全一致。新前缀保留原位，尚未用它验证 3.2 自定义项目，旧失败不改判。

一次按 `f81d237a` 上节原命令 `team_bg_run`，唤醒后 `team_bg_wait V235-repack`，17.9 秒，退出 0。原件 `E=/run/host/var/tmp/p555-config.YkaQsO/evidence/pack`，`T=E/p/t/teamsmith-install-shape-work-0c9a453f.lznysC`，容器内对应 `R=/e/p/t/teamsmith-install-shape-work-0c9a453f.lznysC`。`pack.image`、`pack.receipt`、`pack.log:1–30,116–126` 核到固定镜像 fb553021…、c6b68875 / 40ff9b40、绑定 c3a551ef…，仅 lo、无终端，`/work` 只读 32:445937858；`/e`、`/tmp`、`/var/tmp` 是本次独占目录 32:445963854–856，全部匹配、两处临时目录初始空。E 内 `sha256sum -c pack.ok && sha256sum -c binding` 九项 OK，日志 187 行 9,980 字节，尾部：

```text
== 结果 ==  ✓ 60  ✗ 0  SKIP 0
保留夹具目录：/e/p/t/teamsmith-install-shape-work-0c9a453f.lznysC
exit 0 ['bash', 'skills/teamsmith/tests/install-shape.sh', 'pack']
pack=ok
end=2026-12-17T11:03:10Z rc=0
```

- `find p -name '*-debug-*.log'` 仅 `T/npm-cache/_logs` 两份。npm 11.19.1：`2026-12-17T11_03_00_562Z-debug-0.log` 在 `R/normal package` 执行 `pack /work`，退出 0，非 dry-run；`npm-pack.stderr` 的 120 项与 shasum `b91f857ec558d408b2ed275e096601947b3cd2c6` 符合实包。`2026-12-17T11_03_01_122Z-debug-0.log` 在 `/work` 执行 `install --global --prefix "R/normal prefix with spaces" --no-audit --no-fund "R/normal package/teamsmith-0.5.0.tgz"`，退出 0，`npm-i.log` 为 `added 1 package in 253ms`。bin 仅 `team → ../lib/node_modules/teamsmith/bin/team.mjs`。
- 原始 `prefix-signal-calls.log` 是五次拒绝、两次放行；`prefix-signal-witness.log` 仅 pgrep 的 `--help` 与 `-P 12`。`starter` 25 份日志逐份与上轮比较，仅将两次工作目录随机尾名对齐后相同。复看错误原文：`missing-asset.log` 点名临时移走的标签文件、`docs-conflict.log` 点名 work/flag 与 work/env、两个 `race-*/` 的失败一方均点名已有文件不覆盖，和 `pack.log:146–179` 判定一致，无上轮 `invalid variable name`。核 copied 项目的 `common.sh` 与新包同字节，linked 项目的 Teamsmith 指向 R 下同一含空格前缀。
- `T/normal package` 下 `sha256sum -c package.sha256` OK。只读 `python3 -I -B` 按 10:31 同一方式用 tarfile 核两个 tgz 均仅含非重名普通文件，重新生成的路径清单与两版各自 package-files、installed-files 完全一致；实际遍历新安装无额外链接。新包 1,497,122 字节（+166），文件合计 4,451,558 字节（+332），含 tar 头和填充 4,545,024 字节。两版均 109 项 0600、11 项 0700；`common.sh` 为 0600，400,816 → 401,148 字节，7d8f6b45… → 333b54c5…。因此仅在上节所述未受影响部分沿用旧证据，并非本轮重新执行。

```text
951f3b7b374095d19acb2c895d4fbe94497a44869eb519fb4ff4557a769e9981  pack.ok
67e7dbb7a178a5cbc75f5a565a766bf46da7a2e21132e69f544029061628269b  pack.log
8e7724500449c75ffb20464a0260bb0b93e55679acba4156d36e73140c789f6a  .pi/team/state/bg/V235-repack.log
ab194bbbacb473220c09ed3f90ac0fd571f7d0e76303209d5b06ac99ce48d892  teamsmith-0.5.0.tgz
c0d293e46c5b08a07bfe1c516e981f3d592c9ca319850421dcb119218da6106c  package-files.txt = installed-files.txt
333b54c5f41e900a653778e6e0f6a79be9c38f9a82f4f0135b918f4427fcbba8  common.sh
031c5469668c37319028a0e98f15c11a793ac1657bba019fa3c1d297ec148740  9efc6eee 旧包索引
80be8a6fd56600e85650f274075fd8d58c38c201b68fb5984cb229264819aef4  c6b68875 新包索引 = 新安装索引
```

未重试、另跑 starter、坏包、3.2 预览或其他实测，未进行清理、远端访问或发布。后续只读挂回 R 下的新前缀，先审不删除的实际输出。

## 11:06 UTC 续项 · 仅自定义配置清单及预览，待审未执行

**没有任何允许消失的样本。** 只准备 `/var/tmp/v235-config-preview.6enRgK`。`usage.py` 去掉所有实际回收分支。容量拒绝的三条命令逐字核对后，只保留前两行给执行端：`--status`、`--sweep --dry-run`。另三次预期拒绝统一从 `preview()` 生成 `--sweep --dry-run`，普通包整机拒绝在后面附 `--tmux-sockets`；不会执行提示中的源码命令。结束后停在交原件，不能自动接实际删除。

```text
bash /var/tmp/v235-config-preview.6enRgK/run.sh preview b560387f8534efbc26ea22ad577fc0879a3218d48b1ce7e6508c3a5a36f3af85
f829e647d602a49e96696511cae018e3ca75a3c8069a199b1ed316b3c688bfd4  run.sh
af2afc42a70cfe74b24401dc798e141c478cb474b97d3d2d96499c942e55dafe  inside.py
e2c2c78a3520f6c08c338565d2522cc5a1af18c25b7b70f2a99d9eae5b2b766e  usage.py
3becfd188db83cb43c397a45a9f2b59d49e9566c555d811aa13c0a465046d6c8  source.sha256
3e2b7850b9bca50a6232cef258014eaa5c4ec8a07bce46e0ad8acd9e13fad918  revision.diff
```

- `revision.diff` 对 10:43 `v235-usage.X0N9nC`；旧、新绑定各四项核对一致。换用 c6b68875 / 40ff9b40、原镜像断网，前置仅本轮 identity 12bf2ca8…、pack 951f3b7b…，两份 ok 与其绑定、tgz ab194bbb… 已只读核实。五处来源分别为 `/var/tmp/p555-config.YkaQsO/source` → `/work:ro`、上节同次安装含空格前缀 → R 原位只读（索引 80be8a6f…）、新 `{evidence,legacy,default}/preview` → `/n`、`/tmp`、`/var/tmp`，准备时均未创建。无旧现场挂载，无 lsof，私有 HOME、Git、tmux 及其余隔离条件同前。
- 只初始化 `/n/r/custom`，从 `.worktrees/verify` 使用主树配置，保留 `work/records` 和旧 `:135` 仅在清理器内设换行/制表符 IFS。`foreign` 只用 Git 提供同名外仓样本，不加载它的项目配置。拿原 §6b 模拟读数分别在无 TMPDIR、显式覆盖两种情况下 `dispatch --print` 和 doctor，不实派。拒绝须 1、只报容量原因，按旧原件和 `cmd-agents.sh:738–751,763,1140` 分查输出：stdout 仅一行 dev 无在办记录，stderr 11 行含三条实际命令、既有两条提示和一个阻塞项。doctor 须 0、stderr 仅原 0 失败 8 警告总结（仅该命令沿用插件降级），stdout 的来源、目录、120.0 MB、40000 和三行命令相符，显式覆盖须点名。清单和预览直接执行拒绝的原行，不传容量表。
- `r/meta/<步骤>.{stdout,stderr,rc}` 分开保存。先查普通包整机预览：退出 3、stdout 空、stderr **恰为** `tmp-hygiene.sh:1070–1071` 两行，不接受旧 `machine:1` 混入。再选同配置加 `return 37` 的 `/n/r/custom/nonzero.sh` 预览，须 3、stdout 空、stderr 仅 `配置执行失败（rc=37）` 及准确路径。正常清单、预览均应 0、stderr 空；清单须有实际可用/总量和 inode 两数，不能有 `df 失败`。两次预览各只准计划 `shared scratch/review-T5.5`（主树非默认已提交记录）和 `override/teamsmith-override`，均须明示未删。占用进程的异名、启动值、fd、清单存活与预览占用相互核对；W1.1、M8.2、未标记目录分别因登记、外仓、无证明保留。
- 最后同进程主线程 Z、线程数大于 1、存活线程仍持有原文件时，仅用普通包预览。无备用查询，须 3、stderr 空，stdout 明示占用证明不完整且无可回收项。与旧轮不同，**T5.5 仍在**，这次它与占用目录都应拒绝。首个清理命令前、每次命令后及线程变化时比较快照，核文件与目录、两仓 HEAD 和登记、配置与记录、台账、私有锁样本、终端 PID/启动值、两 socket 与 fd；任一额外错误、缺证、状态或身份不符即停。验证者须逐份读原件并交 PM 复核，外层 0 不代替验收。

未启动驱动、容器、产品或测试，未创建样本、清理、打包安装。没有 plain/old 命令、3.4 独立项或实收操作。

## 11:11 UTC 续项 · 自定义配置只读实测，停在原件交审

**旧两类报错消失，两次预览各只选中指定目录，三次应拒绝均拒绝；九份快照一致，无目标删除。BLOCKED: 清单仍把已登记工作树算入「可回收」，显示 2，预览实际只有 1。** 这不是此次 IFS 修订引入的差异。交 PM 判定，未继续实收，不判 3.2 整项通过。

- 首处差异 `r/meta/config.status.stdout:20–21,41`：W1.1 无占用，末行「合计：3 个根（可回收 2 · 占用 1）」。`config.preview.stdout:14–21` 同样本明确 W1.1 已注册而保留，只选 T5.5。上一轮 `/run/host/var/tmp/p555-fixed.GUhixj/evidence/usage/r/meta/config.status:42`、`config.preview:15–22` 也是 2 对 1。`tests/tmp-hygiene.sh:931–943,1019` 只将无占用计入该数，`:1127–1134` 到预览才排除登记项。用户按清单会高估可删数量，未见预览误选；最小处理是将合计中的「可回收」改为「无占用」，不另造删除判断。已审驱动比较唯一计划而不比较清单末行，单次作业已完成，收取后核对原文发现；之后只读核证、未重试。
- 执行上节唯一命令，`team_bg_run` / `team_bg_wait V235-config-preview`，14.3 秒，外层 0。原件 `E=/run/host/var/tmp/p555-config.YkaQsO/evidence/preview`，`cd "$E" && sha256sum preview.ok && sha256sum -c --quiet preview.ok && sha256sum -c --quiet binding` 成功。`preview.ok` SHA256 `b673467188ba3f3418b9527fca437c475276834021c19f3b17bb07314519cb80`。以完整 `preview.log` 为准，后台摘要不含开头。`preview.receipt`、`preview.image`、`preview.log:1–18` 五源设备/目录号全符，源及原安装只读，网络仅 lo，两个临时目录初始为空，无 lsof；源 c6b68875 / 40ff9b40、实装索引 80be8a6f…，结尾 `preview=ok`、`end=2026-12-17T11:11:29Z rc=0`。
- 逐份核 `E/r/meta` 的 13 组 `.rc/.stdout/.stderr`（两路输出共 273 行）。`custom.init/board` 均 0、无错误输出。`config/override` 的 `refusal` 均 1，仅模拟余量不足一项，正常输出 1 行、错误输出各 11 行含原两提示；`doctor` 均 0，正常输出各 41 行，错误输出仅 0 失败 8 警告。两入口三条命令对应一致，分别 `source=config`、`source=tmpdir`，后者注明覆盖；120.0 MB 和 inode 40000 为模拟值，只执行前两条，不传模拟表。
- `config/override` 的 `status` 与 `preview` 均 0、stderr 空；两份 `status.stdout:5` 均为 `bytes: 可用 22.2 GB / 总 930.2 GB · inode: 可用 0 / 总 0`，与 `preview.log:11–16` 的 Btrfs 23811088384 字节、可用 inode 0 及原件所在设备 `df -i .` 总/可用 0/0 相符，不是 `df 失败`。所有原件无 `invalid variable name`。`config.preview.stdout:8–21` 仅计划 `shared scratch/review-T5.5`，主树 `work/records/reviews/T5.5.md` 已提交；占用、已登记 W1.1、外仓 M8.2 和未标记目录分别保留。`override.preview.stdout:8–11` 仅计划 `override/teamsmith-override`，路径、run、项目均匹配；两份末行均明确未删。
- `machine`、`bad-config` 均 3、stdout 空，前者 stderr 仅同版本源码提示两行，后者仅 `tmp-hygiene: 配置执行失败（rc=37）：/n/r/custom/nonzero.sh`。`preview.log` 中异名 PID 2138、启动值 29098808、S、单线程、fd 3 指向 `teamsmith-busy/held`，清单报存活、预览 `2138(fd)`；`:155–158` 同 PID 主线程 Z、2 线程，4161 仍 S 且持有同一文件。`threads.preview` 返回 3、stderr 空，stdout:14–21 同时拒绝 T5.5 和 busy，无回收项。
- `cd "$E/r/meta" && sha256sum *.json` 九份均 `a5f4f52eac6f36fad6e4c61d45e1acc5bfcab0184c39a2e35bd915f89f1c0993`。初始、七次命令后及线程切换时共 34 项一致，包括两仓 HEAD、登记 4+2、所有目标及保护目录、台账、锁与注册、两 socket、server 2136 启动值 29098808、窗格 PID 2137。配置和记录每步对 HEAD 无差异。未实派、实收、重装或执行其它专项。

## 11:15 UTC 续项 · 清单文字复审及独立环境检查

**单行修正静态通过，独立环境首次核对通过。** 新文字只说明有没有进程使用目录，不再把登记中的 W1.1 说成可以删除。未运行新版产品，3.2 仍待新安装下的清单和实际回收。

- `/var/tmp/p555-review.cso7oR` 干净，HEAD `120e5b49032932e56b976b103cb8dbd53c9d046a`，树 `2c20ef0fc3ff687b8b5354bee564eb41b3d74dae`。`git diff --check c6b68875 HEAD` 无输出。`git diff c6b68875 HEAD | git patch-id --stable` 与 `git diff e617830f ecb064fe | git patch-id --stable` 均 `418da94a6ed98d0c54f1bb0d00db1bccbf4c3d30`，两文件对 ecb064fe 字节相同：61502efd 仅改 `skills/teamsmith/tests/tmp-hygiene.sh:1019`，ecb064fe 仅作者报告。`:931–943` 按无占用、不可证明、占用分别计入前数、不计和后数；`:1127–1134` 预览另排除已登记项。`rg` 核 skills 及 openspec，未见解析旧合计的依赖；`tmp-hygiene-checks.sh:1063,1102` 解析的是进程数，不是目录数。
- `/var/tmp/v235-label.xeHxmY/revision.diff` SHA256 `fd976a0fb1740e358cb9973f8ff687e21515b658447b8e6d7da5fe65bfe68b55`，对 10:58 仅三处路径、提交、树、19 项中该脚本摘要及对应绑定，`inside.py` 原字节。一次 `team_bg_run` / `team_bg_wait V235-label-identity`，9.6 秒：

```text
bash /var/tmp/v235-label.xeHxmY/run.sh identity aaac748c02dd9ac5b1100de96d5627e4ddb4347218cd3b35b4e33966aba3e27c
identity=ok
end=2026-12-17T11:16:13Z rc=0
ab701bc411bfd409b6aa62fe63f555136a5c01be29687b8037e1090f2209a2cb  identity.ok
```

- `/run/host/var/tmp/p555-label.OgdGbK/evidence/identity` 内 `sha256sum -c identity.ok && sha256sum -c binding` 九项 OK。`identity.image` 对 `identity.log:1–23`：同镜像 fb553021…，仅 lo；设备 32，`/work` 只读 445984955，`/e`、`/tmp`、`/var/tmp` 各 445991227、445991228、445991229，均与来源相符，两临时目录起始空。独立单提交，无远端及外部对象；两检出及容器内 19 项全符，原 297 行副本 4a074402…，58 项工具可执行，`i/{locks,t,u}` 仍空。未重试、打包、安装、建样本、取锁或清理。
- **建议后续合并取证，不重复专场。** 包含脚本已变，旧安装不能证明新文字。另审一次正常包和同次安装，对 `985cb803` 逐项核 120 个文件及权限，预期唯该脚本 `86fe8e40…` → `39986e23f80ead188c45719507ad27dc2267e6da2fc11d2bdf68451d02ea720b`。符合才复用原 3.1 其它项目、3.3、3.2 默认/旧目录、上节三种拒绝及未改的专项证据。后续获准的两项自定义回收，沿用同款配置与保护样本，在各自删除前用对应打印原行查清单：config 必须「3 个根（无占用 2 · 占用 1）」而预览只回收 T5.5、登记 W1.1 仍保留；override 必须「1 个根（无占用 1 · 占用 0）」且只计划 teamsmith-override。分读两路输出、容量和快照，核清单新标签及预览唯一目标后才按批准范围分别实收，逐次核只消失该目录及内容。此为建议，本轮未准备或执行。

## 11:17 UTC 续项 · 120e5b49 正常打包、安装及原命令内 starter

**60 通过、0 失败、0 跳过。打包和安装各一次；120 项路径、模式及实装内容逐项相符。** 对 c6b68875 只有 `skills/teamsmith/tests/tmp-hygiene.sh` 变更，旧文件仅将 `可回收 %s` 替换为 `无占用 %s` 就与新包、新安装、新源逐字节相等。保留实装，尚未运行清单、预览或回收，3.2 未完成。

```text
bash /var/tmp/v235-label-pack.AfogZH/run.sh pack 70189785956f98ab53334cef475c89e1693bb9fdd29e5b0919146d54e1aef1cb
== 结果 ==  ✓ 60  ✗ 0  SKIP 0
保留夹具目录：/e/p/t/teamsmith-install-shape-work-0c9a453f.yHtIcC
exit 0 ['bash', 'skills/teamsmith/tests/install-shape.sh', 'pack']
pack=ok
end=2026-12-17T11:18:13Z rc=0
```

- 一次 `team_bg_run` / `team_bg_wait V235-label-pack`，14.6 秒。驱动目录 `revision.diff` 对 `v235-repack.ufI0YU` 仅路径、提交树、identity.ok、脚本摘要及绑定，`cmp inside.py` 无差异（312fe84f…）。开跑前验 `identity.ok` ab701bc4… 及绑定，原件 `E=/run/host/var/tmp/p555-label.OgdGbK/evidence/pack`，`T=E/p/t/teamsmith-install-shape-work-0c9a453f.yHtIcC`，容器内上列保留路径记 R。`pack.receipt`、`pack.image` 与 `pack.log:1–17,116–126` 同镜像 fb553021…、120e5b49 / 2c20ef0f、断网仅 lo、只读源 32:445984955；`/e`、`/tmp`、`/var/tmp` 新目录 32:445993480–482 均匹配，临时目录初始空。E 下 `sha256sum -c pack.ok && sha256sum -c binding` 九项 OK，日志 187 行 9976 字节。
- `find p -name '*-debug-*.log'` 只有 `T/npm-cache/_logs/2026-12-17T11_18_{03_564,04_137}Z-debug-0.log` 两份。npm 11.19.1 先在 `R/normal package` 真实 `pack /work`，再于 `/work` 执行 `install --global --prefix "R/normal prefix with spaces" --no-audit --no-fund "R/normal package/teamsmith-0.5.0.tgz"`，均退出 0。`npm-pack.stderr` 120 项、SHA1 `1e1e17083e0e9d968598b8e83f8ee620315518bd` 与实包相符，`npm-i.log` 为 `added 1 package in 268ms`，bin 只有 `team → ../lib/node_modules/teamsmith/bin/team.mjs`。
- `prefix-signal-calls.log` 五次拒绝，两次放行，`prefix-signal-witness.log` 仅 pgrep 的 `--help`、`-P 12`。starter 25 份日志将随机目录名统一后与 c6b68875 逐字相同，缺标签文件、目录冲突、两个并发写入反例均点名原因且不覆盖。`starter/copied` 内清理脚本摘要 39986e23…，`starter/linked` 指向 R 下同次安装。
- 两包 `normal package` 内 `sha256sum -c package.sha256` 均 OK。只读 `python3 -I -B` 用 tarfile 按 10:31 方法复建两份索引，成员均为不重复普通文件；两版各自 `package-files.txt`、`installed-files.txt` 和实际目录遍历均一致，无额外链接，均 109 项 0600、11 项 0700。新包 1,497,123 字节（+1），文件合计 4,451,558 字节，含 tar 头及填充 4,545,024 字节，后两数不变；唯一变更脚本仍 64,826 字节、0600。未重试、重装、跑其它专项或发布。

```text
751c1b8d289783e2e2e1e73a9191e27f29a4d8dc1be69e8794def2c58365eece  revision.diff
baab277b2be0ed1cd4165e56f17396b3417bd42b80640bb63c47542be479d5a4  pack.ok
3acf5454b64f3a4ac58a7a218d27b7c488512880e3003091b4bcc12758948053  pack.log
27b8f7c161cebf11f406e41ec93279b148bcbb26cacae33b81659aa0c2f154b7  .pi/team/state/bg/V235-label-pack.log
1be66d4f882c7d3579c5e6c3e4fd4a59cc7a3baba771dd7c517a0b1e85180769  teamsmith-0.5.0.tgz
c0d293e46c5b08a07bfe1c516e981f3d592c9ca319850421dcb119218da6106c  package-files.txt = installed-files.txt
39986e23f80ead188c45719507ad27dc2267e6da2fc11d2bdf68451d02ea720b  tmp-hygiene.sh
83ee6f6946f33e46616064cfeeaf26a29492cda0d1b4ba9c4dc6d71b17c5919d  120e5b49 新包索引 = 新安装索引
```

## 11:19 UTC 续项 · 仅两次自定义目录回收方案，待审未执行

**将新合计检查放在每次预览之前；两次各仅准一个隔离目录和其中一个普通文件消失。** 本轮只在 `/var/tmp/v235-label-sweep.RgZX6T` 准备驱动、差异及绑定，未启动容器、建样本、运行产品或执行删除。

```text
bash /var/tmp/v235-label-sweep.RgZX6T/run.sh sweep 5d1c908ae38e7f531e6bfc1b0ebde359c872d124aad38def88456be55f520ef1
f54f3bb3b5746de1895ef2efe4d51bf5d2c8b15ba88eac46a20c0a14397fc489  run.sh
449de388cca260b1f9e9af823d374011bf5559f2bd8083333800b425c99f1810  inside.py
de5a76ca82ec9e8483dd0edd21ea7db8a2851641b53eb363d32935cfb13ac9e2  usage.py
438206b66a5edb3f210cf75a0634224fb0df6a5fd9a1bc20754346ad8f86c01c  source.sha256
75080c887fa46f19e277ae8d62dbcfde48ab73a7c82880aaaa5318e23ef0cf41  revision.diff
```

- 对 `/var/tmp/v235-config-preview.6enRgK` 的差异：阶段改 `sweep`，换版本、路径与摘要，沿用五处隔离。旧、新驱动 `sha256sum -c binding` 分别四项 OK；新源同上节，已核本轮 `identity.ok` ab701bc4…、`pack.ok` baab277b…、各自绑定、19 项清单相同及 tgz 1be66d4f…。`/var/tmp/p555-label.OgdGbK` 的 source → `/work`、上节 T 的 `normal prefix with spaces` → R 原位均只读，索引须 83ee6f69…；`{evidence,legacy,default}/sweep` → `/n`、`/tmp`、`/var/tmp` 专属空目录，准备时尚未创建。保持原镜像、断网、私有 Git/HOME/进程及 tmux，无 lsof。旧现场不挂载。
- `usage.py` 仅一个 `/n/r/custom` 项目，从 `.worktrees/verify` 选主树配置（清理器中 IFS 仍为换行与制表），`work/records` 只在主树有已提交的三条评审记录。外仓仅 Git。按 11:11 同两张容量表由 `dispatch --print` 取得本次原文，不真实派单。各须 1、唯一容量阻塞、120.0 MB 与 40000、指定来源，逐字核三行后执行原行，不给清理器模拟表。删去 doctor、整机、坏配置、多线程、默认和旧目录测试。每步分存 `r/meta/<步骤>.{stdout,stderr,rc}`，下列六次均须 0、stderr 空且无失败信息。顺序 config 清单→预览→实收，再 override 同序；每次先核目录和唯一内部文件均非链接。

|来源与清单末行|预览、实际动作共同要求|实收唯一允许消失的两条路径（相对 `/n/r`）|
|---|---|---|
|config：3 个根（无占用 2 · 占用 1）|仅 T5.5，记录命中主树 `work/records/reviews/T5.5.md` 已提交；W1.1 登记保留，M8.2 外仓、未标记目录及真实 fd 占用均保留|`shared scratch/review-T5.5` 及其 `.git` 文件|
|tmpdir：1 个根（无占用 1 · 占用 0）|明确 TMPDIR 覆盖项目设置，清单报 999999 已退出，唯一候选的台账须匹配路径、run、项目|`override/teamsmith-override` 及其 `.teamsmith-tmp` 文件|

- `usage.py:104–153` 先核两仓 HEAD、注册列表、配置与记录无改，初始及每条原行后留快照。两清单均须真实容量与 inode 可用/总量，config 存活 PID 和 fd 吻合；预览须无删除、唯一 `[reclaim]` 且计划总数 1。清单、预览后快照全等才走下一条，实收后须点名已回收并完成 1 项，快照仅减去表中精确两项，其余文件、两台账、私有锁及注册、两 socket、终端及窗格、异名占用进程启动值和持有文件均不变。第一处额外错误、缺证、差异即停，留原件不重试。无独立专项、重装或其它清理。

## 11:22 UTC 续项 · 自定义两项实收通过，3.2 组合证据齐备

**新包已正确显示「无占用 2」而只删除一个合格目录；环境覆盖时也只删了指定目录。** 两组各一次，预览和清单均未改变样本，两次实际删除各少一个目录和其中一个普通文件。登记、占用、异仓、未标记对象、终端与锁保持原状。没有重试、重装、其它删除或专项执行。

一次 `team_bg_run` → 唤醒后 `team_bg_wait V235-label-sweep`，13.4 秒。以 `E=/run/host/var/tmp/p555-label.OgdGbK/evidence/sweep` 为准，后台日志不含开头。`cd "$E" && sha256sum -c --quiet sweep.ok && sha256sum -c --quiet binding` 返回 0。`sweep.image` 对 `sweep.log:1–17,118–119`：仅 lo，120e5b49 / 2c20ef0f 和含空格原位实装 83ee6f69… 只读，设备 32，目录号 445984955、445994104；三专属写入来源 446004256–258 均匹配，两个临时目录起始空。

```text
bash /var/tmp/v235-label-sweep.RgZX6T/run.sh sweep 5d1c908ae38e7f531e6bfc1b0ebde359c872d124aad38def88456be55f520ef1
sweep=ok
end=2026-12-17T11:23:05Z rc=0
d7b843af4af7521a4fd9021c625d7f68b7c2e52c28735c77ce43f39747e9a5d4  sweep.ok
a17613d8d4c45f63b6206422cc239a34595dbca25d1c2756c5093acc910ec9b5  sweep.log
```

- `E/r/meta` 十组 `.rc/.stdout/.stderr`，两路输出共 217 行。init、board 各 0，两次 `dispatch --print` 各 1、仅模拟容量不足（120.0 MB、40000 inode），未派单。只读用 `ast.literal_eval` 取 `sweep.log:133,136,139,142,145,148` 的命令，与两个 `*.refusal.stderr` 原文三行分别逐字相等。六次均从关联树执行，返回 0、stderr 空。两份 `status.stdout:5` 均为实读 22.0 GB / 930.2 GB、inode 0 / 0，与 Btrfs `:11` 空闲 23644303360 字节及 0 inode 相符。无变量名错误、无容量失败。除安装路径、进程号、可用量和合计标签，清单与预览同 11:11 原文。
- `config.status.stdout:41` 为「合计：3 个根（无占用 2 · 占用 1）」。`config.preview.stdout:14–21,31` 与 `config.sweep.stdout:14–21,30–32` 只选 `/n/r/shared scratch/review-T5.5`，命中 `/n/r/custom/work/records/reviews/T5.5.md` 已提交（blob a1bfd494…）；W1.1 给出取消登记命令但未动，M8.2 标外仓、未标记目录不收。`initial/config.status/config.preview` 三份 JSON 均 a9ca65f2…，实收后 39 → 37，仅该目录及 `.git` 消失，输出 1 个根、4 KB。
- `override.status.stdout:29` 为「合计：1 个根（无占用 1 · 占用 0）」。三步均明确 TMPDIR 覆盖配置。`override.preview.stdout:8–11,19` 与 `override.sweep.stdout:8–11,18–20` 只选 `/n/r/override/teamsmith-override`，台账匹配路径、run、项目。`config.sweep/override.status/override.preview` 三份 JSON 均 a917c70d…，实收后 62716982…，37 → 35，仅该目录及 `.teamsmith-tmp` 消失，输出 1 个根、4 KB。
- 独立逐键比较七份快照，除上述四条无增减或存量差异。两仓 HEAD 7b9ea8d2、13bc85c5 和 4+2 项登记、配置、主树记录、两台账、私有锁及 `.holder`、`.runs/1.run`、监听与过期 socket 不变。`sweep.log:132–150` 每步仍为 server 1006、pane 1007、进程 1008 状态 S、启动值 29168418、fd 3 持有 `teamsmith-busy/held`；清单、预览、实收均点名 `1008(fd)`。
- **复用范围**：重核 `usage.ok` fe88ab3f…（9efc6eee，安装 031c5469…，仅无自定义 IFS 的默认项目和旧目录）和 `preview.ok` b6734671…（c6b68875，安装 80be8a6f…，自定义 doctor、普通包拒绝整机、配置错误与主线程退出预览），`sha256sum -c --quiet` 均 0。依据 `83c10cc3`、`985cb803`、`dea85509` 两次逐文件差异，前次只恢复配置外 IFS，后次只改清单合计文字，不改变上述路径、拒绝和保护行为。不是在 120e5b49 重跑全部；旧版自定义报错结果未用于通过。

### 3.4 仍缺的证据（仅列项，未准备、未执行）

1. `tmp-hygiene-checks.sh:606–621`：真实缺少 `/proc` 证据且无 `lsof`，合格目录因机制不可用被点名、退出 3、全保留。主线程退出后读取不完整的预览不是两种机制均不可用。`:595–602` 另有登记者已死、只由活进程 cwd 占用的情形，本次活进程 fd 不证明这一种。
2. `:936–965`：源码显式 tmux 操作的选择性结果，包含陈旧非默认 socket、指定孤儿与默认、监听及无关对象的区分。包内拒绝和默认不动不能证明显式操作。
3. `:968–994`：`ledgerrepo` 路径和 run 正确而仅仓库不同，正常清单不列为本仓、`[foreign]`、3 且保留；如计反例，须有误列及内层 0 且异仓目录确实消失，不能以外层 1 代替。M8.2 是 Git 归属，不是台账归属。
4. `help-surface.sh claims`：V233 仅静态核过 `--host` 参数、调用目录、退出 23 与六项指纹；在已核材料中未见可沿用的同前提执行原件。非性能测量。

## 11:24 UTC 续项 · 3.4 剩余证据方案，待审未执行

**建议限一条 perf 转交正例和原维护助手的四个缺项。** 仅在 `/var/tmp/v235-remaining.8foVut` 准备，不启动容器或样本，不执行脚本、测试或清理。未重跑 §40、整套自检、安装、性能测量或已证的包内操作。

- 已核 `section40.log` 93f5c51a…（e3941c18，38/4/0，`:169–211`）中 lint、硬编码对照、doctor、归属不明和外仓 Git、默认不动 socket、子锁与用量，保留原失败。重核 `targeted.ok` 0df7a6d6…（9efc6eee）及绑定：文档原正反例、两个已退单线程进程、同仓 H1/H2 和误删 M8.2/R5.5 的原反例见 `a069136c`。后两轮只有配置外 IFS 恢复与状态合计文字，未改变这些判据。`fcaed472` 与 `65a9ab49` 另证普通包拒绝、配置失败、主线程退出但仍有活线程、fd 占用、登记工作树、锁、异仓 Git、台账匹配、自定义合计与默认不动终端，不重复。以下只补不同的前提。
- 按 PM 线索核主检出 `.pi/team/state/evidence/P483`，`sha256sum -c V183-raw.sha256` OK（ca2cd707…）。只读 `tar xOzf` 得 `healthy/fixture.log` 2/0/0、唯一 `23 …/fx/p-perf 1 --host`，见 V183:41–73。`git diff 282b9dc7 HEAD` 核 `help-surface.sh` 未改，`cmd-docs.sh:193–200` 新缺路径分支在记录器存在时不走，转交语句未变。但 `scripts/team:73–110` 必经的项目识别和配置加载、`common.sh:994–1020` 及项目初始化已变；旧回执不能单独证新调用前后项目文件未改。只计划 `TEAM_HELP_SURFACE_ONLY=perf TEAM_HELP_SURFACE_KEEP=1 bash -x skills/teamsmith/tests/help-surface.sh --select claims`，不做故障对照或真实测量。原 `:1045–1089,1212–1220` 只跑词表及 perf，临时 CLI 旁仅有记录器。须两项通过、无失败/跳过、初始化成功、唯一回执为物理目录及 `1 --host`、CLI 返回 23、六项指纹不变，留 `m/meta/claims.trace`、`m/t/.teamsmith-help-surface.*/{fx/p-perf,logs,perf-cli}`。

```text
bash /var/tmp/v235-remaining.8foVut/run.sh remaining b8e4c222aa205fbd2e00fdca34ae856609db274ed81ce809933f41e4d9b8cda3
f8433de9e4c2e201083d242c93ba59bb8bed6d52cc7f128ddc6cc6b782bb3e08  run.sh
8e947e80da67298ec36616bb0c991a97b6feba4920277cef291208a1871f0fb8  inside.py
df573451a444b81a6e30c6ee1898046b25de71f1017686bf3667457222366d7e  cases.py
438206b66a5edb3f210cf75a0634224fb0df6a5fd9a1bc20754346ad8f86c01c  source.sha256
74039259099b2943e60dec03c5a315e4083d31e1921e1b8a801300f38f3daa9c  revision.diff
```

- `revision.diff` 对 `v235-label-pack.AfogZH`：四处挂载和 `identity.ok` ab701bc4… 不变，只换工作目录及阶段、删除打包入口、加入 `cases.py` 和输出摘要；四项绑定已核。仍是固定 120e5b49 / 2c20ef0f、fb553021… 断网镜像，源只读 `/work`，`/var/tmp/p555-label.OgdGbK/{evidence,legacy,default}/remaining` 尚未创建，分别专用于 `/e`、`/tmp`、`/var/tmp`。私有 PID/IPC/终端目录，空 HOME、Git、临时目录和锁目录在 `/e/m`；只用此阶段空目录，既有安装、环境及锁不挂载。claims 用自己的 tmux 替身，不启动真实窗口。下列每组独占 `D=/e/m/<组名>`、`TMPDIR=D`，锁解析只在 D 内，项目为只读 `/work`，配置为每次独立的空文件。
- `C=skills/teamsmith/tests/tmp-hygiene-checks.sh` 的 `--self-test --break=…` 不是选段。拟在固定摘要核实后只取 C:360–504 的 `_hy` 原函数保存为 `m/meta/helper.bash`，逐次由它调用 C:502–503 的维护入口 `bash "$mut/tests/tmp-hygiene-checks.sh" --root /work --config "$mut/empty-config.sh" …`。其余自检、全套退出清理均不引入。用原函数自己的 `.hy-selftest-owner`、范围判定、独立 `hy-private.*` 副本和私有服务器名单；并不修改冻结源。`cases.py` 仅安排样本与逐次取证，以下 sweep 均 `--sweep --age 0`，依次为：

|独立组|原入口与预期|唯一允许的实际影响|
|---|---|---|
|unknown|C:606–621 的 `_hy noproc`。镜像无 lsof，私有副本按原助手把 `/proc/` 指向真实空目录。`teamsmith-unknown.D4` 已具完整正证，应点名 `[refuse]`、无机制及退出 3，不接受归属失败代替|无删除；不以 `unknown` 故障开关伪造不可用|
|orphan|C:595–602 的 `_hy ''`。登记 PID 999998 不存在，唯一在用证据是私有子进程的 cwd 在 `teamsmith-orph.C3`。应 0、`[occupied]`、实 PID 和 `(cwd)`|目录不动，子进程仍活着，验证后关闭其输入自然退出|
|ledger|C:968–993 对同一 `teamsmith-ledgerforeign.G9`，标记、路径及 fr9 均吻合，只有 repo 不同。正常 `--status` 0 不列为本仓、sweep 3 且 `[foreign]`，再 `_hy ledgerrepo` 复用原私有故障，清单须误列、内层 0 且点名已回收；以实输出和退出码交原 `:976–981,983–993` 判定，必须看到 `:978,985,993` 三处具名失败，而非 `:987` 场景未形成|只有故意改坏的这一次准删除 **D 内** `teamsmith-ledgerforeign.G9` 和普通 `.teamsmith-tmp`；台账保留，`/some/other/project` 只是字段值，不创建或操作该路径|
|tmux|C:936–961 的同样本开关对照。`D/tmux-sock` 真 socket，额外保留监听对照。以 `ss -xlH` 和活子进程核身份，未带开关须点名唯一模拟孤儿、两个陈旧 socket 且不动，才加 `--tmux-sockets`，两次均须 0|显式时才准删除 `stale-a`、`stale-b`，并仅 TERM `D/fake-servers` 登记的本轮占位子进程（须 -15）。`default`、监听 socket 和旁观进程不动。不是扫描或结束真实 tmux 服务；旁观进程由关闭输入自然退出|

每条原始命令、身份与结果保留在 `evidence/remaining/remaining.{receipt,image,log}`、`m/meta/*.{stdout,stderr,rc}`；每次 `_hy` 前后单独留 JSON，比目录条目、inode、模式、修改时间和文件内容，除 `_hy` 的新私有副本外只减表中指定项。任一缺证、额外错误、身份不符、预期失败未形成或意外差异即停，不重试，不另行清理。以上命令尚未执行。

## 11:31 UTC 续项 · 只修显式 tmux 删除后的父目录时间比较，待审未执行

**上节旧绑定作废。** 删除两个陈旧 socket 会更新父目录修改时间。`cases.py:33–49` 仍先写完整 `tmux.explicit.before.json` 和 `tmux.explicit.after.json`，仅在内存中比较 `tmux.explicit` 时让 `/e/m/tmux/tmux-sock` 的 `st_mtime_ns` 取后值。目录缺失仍直接失败，inode、模式、其它对象（含 default、listening）每一列及默认操作全量比较不变。对上节脚本仅新增上述三行；`run.sh`、`inside.py`、`source.sha256` 摘要不变。`sha256sum -c binding` 四项 OK。修订后的唯一预定命令：

```text
bash /var/tmp/v235-remaining.8foVut/run.sh remaining ffb78dd447de30dd7bb1b771333b58cfef93ffe1b4491f19742fb6d3e8ed5a39
053e2fa11cc3ee2968e5007495a0458798d6c3136479ee53c6c09070d439258f  cases.py
ffb78dd447de30dd7bb1b771333b58cfef93ffe1b4491f19742fb6d3e8ed5a39  binding
dbff7a38c2cd2c893663d673474cbf388fc289f017d2da01597351202c4c04ab  revision.diff
```

只读核 `cases.py:20–25,39–94` 对原入口：claims 外层 0、内层 23；`_hy` 的 `--sweep --age 0` 依次为 noproc 3、cwd 占用 0、异仓台账正常 3／故障 0（两次 `--status` 均 0，判词程序均返回 0，故障另须三条指定失败）；`ss -xlH`、默认 sweep、附 `--tmux-sockets` 的显式 sweep 均 0。后两次共用本轮 `base('tmux')` 新建的四个 socket；原助手 C:379–413、502–503 只读该组私有名单、选该组目录。名单只写本轮第二个 `Popen` 子进程的 PID，默认操作后两进程须仍活着，显式操作后只准名单进程 -15 和 `stale-a/b` 消失；监听状态、旁观进程及其它保护不变。本轮未启动容器、样本、脚本、测试或清理。

## 11:33 UTC 续项 · 3.4 五项实际结果

**五项符合预期。** 无法查占用、仍有进程在目录内和正常跨项目识别均没有删除。故意关掉仓库判断才删错私有样本且被原判据检出；终端维护只处理明确授权的两个过期 socket 和一个占位子进程。perf 仅验证转交，不是性能测量。

`team_bg_run` 一次，唤醒后 `team_bg_wait V235-remaining`，10.8 秒。原件 `E=/run/host/var/tmp/p555-label.OgdGbK/evidence/remaining`，下文各步骤文件在 `E/m/meta`。`cd "$E" && sha256sum -c --quiet remaining.ok && sha256sum -c --quiet binding` 返回 0（60+4 项）；逐一读取 12 组 stdout、stderr、rc，所有 stderr 均 0 字节。后台摘要不含开头，完整 `remaining.receipt`、`remaining.image`、`remaining.log:1–16,117–147` 证实镜像 fb553021…、120e5b49 / 2c20ef0f，私有进程、仅 lo、设备 32，源只读 445984955，新阶段三处 446015813–815 与预期一致、两个临时目录初始空。`m/locks`、`m/u` 空，`helper.bash` 内容逐行同冻结版 `tmp-hygiene-checks.sh:360–504`。

```text
bash /var/tmp/v235-remaining.8foVut/run.sh remaining ffb78dd447de30dd7bb1b771333b58cfef93ffe1b4491f19742fb6d3e8ed5a39
orphan 1867 -15 peer 1866 None listener 1
exit 0 ['python3', '-I', '-B', '-u', '/e/cases.py']
remaining=ok
end=2026-12-17T11:33:46Z rc=0
a1ee987cafdc5423b7295c32d72a7e3f6a18edc2aaea4e286ac8f4a700d718f6  remaining.ok
968f040a0066f39a7e2c8b1021fc75ca48f319628d2ecfff761977ecee1568de  remaining.log
```

1. **命令转交。** `claims.stdout` 2/0/0（词表 1、perf 1），退出 0。`claims.trace:2567,2702–2707,2721–2731,2829–2834` 初始化 0，CLI 23，前后 state、skills 均 absent，docs `819209e2ece90554`、config `9929626b1cd3ccdf`、worktree `1f68e1d6ddec5df1`、meetings `e3b0c44298fc1c14` 不变。`E/m/t/.teamsmith-help-surface.26/perf-cli/tests/perf.sh` 为记录器；同目录树 `logs/p-perf.receipt` 恰一行 `23 /e/m/t/.teamsmith-help-surface.26/fx/p-perf 1 --host`，SHA256 `1aec91a46b8522a2e6caf7dced9370feb1db3fdabf5d7d7eeb5ae9daab4064dc`。
2. **确实无机制。** `m/unknown/hy-private.fsHMfK/tests/tmp-hygiene.sh:244` 读真实空 `m/unknown/no-proc`，无 lsof。`unknown.stdout:1,8–11` 显示 none，D4 路径、run 与项目全匹配仍因无占用证明机制 `[refuse]`，退出 3。前后 6 项同 baed1aa2…。
3. **只剩工作目录占用。** `m/orphan/teamsmith-orph.C3/.teamsmith-tmp` 登记 999998 不存在，`orphan.stdout:8–9` 点名 `525(cwd)`、`[occupied]`，退出 0、实收 0，前后 5 项同 7554d48e…。子进程在核对后才关闭输入退出。
4. **归属反例。** `m/ledger/.teamsmith-tmp-ledger.fr9` 记录同一路径和 fr9，只有仓库为 `/some/other/project` 而非 `/work`。`ledger.status.stdout:15` 和 `ledger.sweep.stdout:8–9` 均点名 foreign，退出分别 0、3，四条原判据通过。正常清单至反例实收前七份快照同 c06d3b4a…。`ledgerrepo.status.stdout:13` 误列本仓；`ledgerrepo.sweep.stdout:8–15` 私有副本关闭归属比较，内层 0 且真的删除 G9。`ledgerrepo.verdict.stdout:2–4` 分别为误列、`rc=0 且异仓根被删`、缺 foreign，非场景未形成。判词脚本自身 0 不用于证明反例。快照 5 → 3（11845629…），只少 `/e/m/ledger/teamsmith-ledgerforeign.G9` 和其 `.teamsmith-tmp`，台账未动。
5. **默认与显式操作。** `listeners.stdout` 仅 listening，`m/tmux/fake-servers` 仅 1867。两次均 0，`tmux.default` 前后与 `tmux.explicit` 前三份同 11f8da83…。`tmux.explicit.stdout:15–17` 和 `remaining.log:137–144` 证实只向 1867 发 TERM（-15），1866 尚活、监听为 1；用原助手的指定占位进程，未对真实终端操作。逐键比原始快照 7 → 5（86c7d002…）：只少 stale-a、stale-b，父目录 inode 446016306、模式 16832 不变，仅 mtime 改变；default、listening 的 inode 446016308、446016311 和所有字段均未变。

本轮未重试或扩大。3.4 由上节列明的旧 §40 实际结果、`a069136c` 的四处补验、3.2 重合证据和此次五项共同支持；没有把旧 §40 的 38/4/0 改写成新版整段通过。

## 11:35 UTC 续项 · 候选组合结论及一次原生验收方案（未执行）

**1.1–3.4 的实现与规定行为已有对应证据，没有需重跑的行为项。候选正式结论仍缺原生 P555 记录与严格规格结果。** 本轮仅整理和准备。独立检出 `/var/tmp/p555-review.cso7oR`，H=`120e5b49032932e56b976b103cb8dbd53c9d046a`，树 `2c20ef0fc3ff687b8b5354bee564eb41b3d74dae`。对 `e4b614c2ea31571921ab440bb7ee46202d64d3ec`，`git diff --check e4b614c2 HEAD` 无输出，26 文件 +3066/−1372，`git diff e4b614c2 HEAD --binary | sha256sum` 为 `c0109afa66feff0983b7ddfd40b29dc7b8385185cdf49e2a2cb1be4cd254e93e`。其中三份作者报告，23 份实际改动；未改 change 清单、规格、发布版本。

| 步骤 | 结论与证据适用范围 |
|---|---|
| 1.1 | P545 `74447d25`、P546 `841a3729` 已是基线祖先。V234、首轮合成比对及 `cmd-review.sh:1127–34,1364–69`：仅显式请求套件才读维护预算。普通项目 3.1 在无套件实装下运行；锁实现、重入、等待及拒绝沿已审未变路径，不宣称重测并发。Pi、指纹范围、链接和复制未缩减，实物见 3.1。 |
| 1.2 | V234、`a069136c`、3.2/3.4：按调用项目先读配置，主树记录决定归属；根目录回收只有一套，测试、文档检查和终端操作留源码，原 §40、路径表与维护入口一致。实包拒绝、源码有选择地操作、活进程保护、无证明拒绝和故意误删都有实证。 |
| 1.3 | V233 加合成文件核对、`caa0315c`、`6da739d6`、`3c79eb78`：中英文帮助、doctor、安装后的 Skill/协议、生成指引及迁移说明均指同版源码，项目命令不代换。保留两种 perf 入口；实测 --host 参数转交而非性能或镜像运行实测。 |
| 2.1 | `6f2dca1d` 后首轮四项及二次发现的退出传播问题已修。现有 npm 选择规则排除维护文件，`install.sh` 不强求 smoke 或修改可执行只读来源。`ab57a114` 一次 pack+flip，六份 npm 日志仅正常和两个故障包各一包一装，无 dry-run。修订后每个冻结版各一次正常包及同次安装，未多制对照包。 |
| 3.1 | H 的 `dea85509`：60/0/0、120 文件、包 1,497,123 字节 SHA256 `1be66d4f882c7d3579c5e6c3e4fd4a59cc7a3baba771dd7c517a0b1e85180769`，清单/实装均 `c0d293e4…`，含空格前缀，包装器、信号和 starter 通过。沿用 9efc6eee 同次包 `c574b626…` 的项目链接/复制、扩展文件和指令注册、三次安装器、六份帮助、三次缺入口报错、doctor 0/8 警告（空 HOME 只降级记忆插件）、普通命令一次 PASS、旧路径原错误 FAIL 且配置和命令未改，见 `11871f1e/caa0315c/6da739d6`。非真实 Pi 会话。 |
| 3.2 | `65a9ab49` 分源：9efc6eee 无改分隔方式的默认与旧目录按原行只收 teamsmith-default、teamsmith-old；c6b68875 的 doctor、包内终端拒绝、配置返回 37、活线程保护来自 `fcaed472`。H 新清单与实收七快照，只少主树已提交记录证明的 T5.5 和 TMPDIR 覆盖的 teamsmith-override 各两项；登记、外仓、无标记、在用、锁及终端不动。旧自定义组意外输出未即时停的偏差见 `f20e589c`，该组不作通过依据。 |
| 3.3 | `ab57a114` 原 e3941c18（正常包 d5ff07b1…，113/0/0）：同判据对 V222 原件 4a074402… 点名 179 个多余项，另验缺包装器、清理脚本、worker/config 及源同步缺角色。真实坏包 fe4a6671… 全局四冲突、fbb17744… 缺包内四入口均有指定归因。后续未动清单函数、包选择、shim、全局声明或两种构造，120 项路径始终相同；不是 H 新制坏包。 |
| 3.4 | `96b34031` 原源码选段 40 仅一次，38/4/0；`a069136c` 定点补四处，3.2 覆盖重合项，`3c79eb78` 的 H 补无机制、仅 cwd 占用、异仓台账正反、显式终端、perf 唯一回执 23 和六项不变。保留首次失败，不说整段重跑通过。 |

**修订为何不要求再安装或重跑普通入口。** `git diff --name-status e3941c18 HEAD` 仅 P551 报告、维护助手、清理脚本和 common。先修文档误判、已退出单线程判断与进程字段分隔；`11871f1e` 实包只变清理脚本。再到 c6b68875 的 `985cb803`（包 ab194bbb…）只变 common。最后 H 只改清单合计「无占用」，实际统计和删除规则不变。每一跳实包与实装 120 项逐一核过，不能把旧版包摘要当新版。

- `scripts/team:82–111` 普通 version/help 在配置前返回；安装器的权限与复制、package.json、扩展和选择规则不经这次加载逻辑。init、doctor、实际命令和 review 经过它；`common.sh:1005–1024` 只在找到配置时保存设置状态及原 IFS，加载后先接原返回码，再恢复原值或 unset，之后环境覆盖顺序不变。生成配置和旧普通项目不改 IFS，原命令与故障路径未变；H 内 starter 与 perf 初始化另有成功执行。将要做的候选原生 review 也会经新版加载器，但不能冒充再从 npm 前缀运行旧项目。
- 配置主动改分隔方式的路径**不沿用**旧正常退出，按上表以配置修订后的预览、容量、拒绝和 H 实收取代。不是给所有入口新增配置失败拒绝，也不保证主动用特殊 IFS 直接 source 库的调用者恢复成默认值。产品命令失败即停还有静态传播依据，不把未注入的每种安装失败说成实测。

### 待审：一次原生 review 承载唯一缺项

仅在 `/var/tmp/v235-review.1xjkA8` 准备，未运行该驱动、容器、工具校验、任何候选命令、样本或清理。以下是**待授权命令**，只准原工作树一次 `team_bg_run`，唤醒后收取，不另跑 identity、规格命令、既有测试或 npm。

```text
bash /var/tmp/v235-review.1xjkA8/run.sh review 405129fd5c4a5d686c4f70b586e7e14ccb0e90d54da072be03c7740822a01302
b2e180e19aa39e6fb20dcd0ab116797278547cbc83d8e65af31760e95d812329  run.sh
d445dabea31ad1f35bce505f52b5fd42706de3235e58fa8de5e386e7a7898512  inside.py
34151af6dafb4d30196a865ec1c9a2bb79e5d15e1a002ed770d08719cc7115c3  review.py
3a0aaad111a5636bc2e422a2c159ea7d262315c955be38bb16ed52fad6d78a07  observe.py
438206b66a5edb3f210cf75a0634224fb0df6a5fd9a1bc20754346ad8f86c01c  source.sha256
15c23246ecccf8364a6c2fd13c0d38c9a87e6ba61e4fb4c937eea6f96408ab1e  revision.diff
```

1. 相对 `v235-remaining.8foVut` 复用同批启动与隔离，去掉 V222 输入和行为脚本，保留 19 项摘要、固定镜像 fb553021…、identity.ok ab701bc4… 与实际设备/目录确认。只读源为宿主 `/var/tmp/p555-label.OgdGbK/source` → `/work:ro`，与 PM 独立检出同 H 和树，前后核干净（含忽略项）。宿主同根新建独占的 `evidence/review` → `/e`、`legacy/review` → 容器 /tmp、`default/review` → 容器 /var/tmp。网络仅 lo，私有 PID/用户、空环境重建、独立 HOME/TMPDIR/XDG，`OPENSPEC_TELEMETRY=0 DO_NOT_TRACK=1 CI=true` 入场和实际命令前均检查；无代理、真实项目、外部锁或其他阶段可写挂载。
2. 参照 V231，只需要一个私有发起仓 A（/e/a，复制独立浅仓，无远端/借用对象），在其 `.worktrees/verify` 用 **/work 的候选脚本** 直接 `bash /work/skills/teamsmith/scripts/team review P555 --dir /work --branch "$H"`。被验目录直接用只读源，无须再建第三份。A 配置本地 dev，`TEAM_GATES='python3 -I -B /e/observe.py && openspec validate --all --strict'`。前半只观察私有锁、目录、环境和版本：必须在 /work，A 的 `.git/.teamsmith-review.lock.holder` 指向祖先 PID/启动时间，fd 6 同文件且 FLOCK WRITE，无套件锁变量；后半是唯一规格命令，由原生工具收取退出与原始输出。浅仓不含真实 dev 基线，原生差异栏不证明范围，使用本节独立完整差异。
3. 期望外层 0、实际运行、PASS、执行者 verify、完整分支 H 与对应 HEAD、干净、作者摘录、无跳过或锁异常；收取后人工核严格校验逐项结果及汇总，必须包含此次 change、init-skill、verification，不能只看外层状态。原件以宿主 `evidence/review` 为根：`a/docs/team/reviews/P555.md` 和 `P555-verify.log` 由工具生成，`m/meta/{candidate.cli,candidate.rc,project.observed}`、`review.{log,image,receipt,ok}` 留原命令、锁证据、输出和摘要。失败即停，保留已生成文件，不覆盖中央记录、不重试。
4. **合入后仍由本人**核实际 dev 合入 SHA、父版到落地版的差异对上表 26 文件及并行变动，特别查 smoke 两处、common、维护助手/入口、安装和帮助；核规格、原生工具、打包输入、120 项内容/模式、实包与实装摘要和各项复用前提。仅记录变化也须将独立原生验收绑定实际合入版、核必要运行路径；若产品、规格或打包输入发生未覆盖差异，停报具体影响，另订必要补验，不以候选 PASS 代替。不勾清单、不代 PM 接受或合入。

## 11:41 UTC 续项 · 候选独立验收 FAIL

**BLOCKED: 首次失败为 `openspec validate --all --strict`，不是锁或隔离故障。** 第一份未通过的是 `spec/agent-adapters`，原始日志第 1–5 行列 requirements[1–4] 每项超过 500 字符。逐行核全部 248 行：224 条长度警告，另 1 条 `seat-visibility` 的 Purpose 仍为占位说明（:195），未见其他诊断。此次变更本身通过，但两份所涉现行规格分别有 15 和 29 条长度警告。11:35 完整差异不含 openspec；说明这些文件在开发基线和候选内容相同，不把它写成另跑过基线。请 PM 单独处理现行规格与严格检查的冲突；不建议改包、重跑行为或把警告自行豁免。

- 原工作树按上节命令 `team_bg_run` 一次，唤醒后 `team_bg_wait V235-review`，11.3 秒，退出 1。原件 `E=/run/host/var/tmp/p555-label.OgdGbK/evidence/review`，以下相对 E。绑定 405129fd…；`review.image`、`review.receipt`、`review.log:1–19,117–131`：隔离镜像 fb553021…、仅 lo、空临时目录，四处挂载分别 32:445984955（只读 /work）、32:446029673–675，与宿主记录逐项一致。源和 A、发起工作树均为 H / 2c20ef0f 且入场干净；独立检出和宿主源各 19 项摘要相符。
- `m/meta/project.observed`：/work、/usr/local/bin/openspec、OPENSPEC_TELEMETRY=0、DO_NOT_TRACK=1、CI=true，H 与树均同。祖先 61 启动刻度 29279381 与持有记录一致，`/e/a/.git/.teamsmith-review.lock` 角色 project、设备及 inode 32:446039454，fd 6 同文件，FLOCK WRITE。无套件锁请求。观察成功才经 && 进入严格检查。
- `a/docs/team/reviews/P555.md:1–17` 与 `m/meta/candidate.cli`：实际执行者 verify，调用目录 /e/a/.worktrees/verify，作者摘录 P555-dev3.md，/work 干净且忽略项 0，queued=0s ran=1s，判定 FAIL。浅仓差异栏为空不作范围证据；范围见 11:35。下列为实际调用及原件摘录；1 是原生 review 与外层实录，未另存 OpenSpec 子进程的数字退出码。

```text
bash /work/skills/teamsmith/scripts/team review P555 --dir /work --branch 120e5b49032932e56b976b103cb8dbd53c9d046a
python3 -I -B /e/observe.py && openspec validate --all --strict
Totals: 4 passed, 17 failed (21 items)
Details: openspec validate agent-adapters --type spec
review rc= 1
end=2026-12-17T11:41:34Z rc=1
```

`a/docs/team/reviews/P555-verify.log` 全部判定（起始行，失败项后为长度警告数）：

- 通过：71 extension-slash、72 help-surface、200 **change/separate-maintenance-tests**、246 writing-discipline。
- 失败：1 agent-adapters 4；6 agent-self-reminder 6；13 background-jobs 3；17 board-and-status 7；25 boundary 12；38 delivery-guard 9；48 dispatch 22；73 **init-skill 15**；89 key-replies 12；102 meeting 5；108 memory-and-deps 17；126 notify-and-inbox 21；148 panel 37；186 pm-lifecycle 7；194 seat-visibility 4（另加上述占位 1）；201 **verification 29**；231 watchdog 14。

```text
868b15f9928e2aeebfe93aa3c98f292013e2f98eae6bd09ebfd430ad95174e54  review.log
a8c7a02c69e7ee1dbedfe27bd8e1164bfab7822472aac2da45819c3ee272f980  review.receipt
59729ea90ffed1ddab181ffaf138d7aabaa7a33d5ea64705370b5fc9f9a19f1f  m/meta/project.observed
92694c664ab50c5e6a7cb85bd4943861ed92ea375995daa97482e12315cc72f3  m/meta/candidate.cli
4355a46b19d348dc2f57c046f8ef63d4538ebb936000f3c9ee954a27460dd865  m/meta/candidate.rc
b7c5b9557c992c5885a760a03b22e02897db95fe60e34076848a6c2d88fff6d1  a/docs/team/reviews/P555.md
1c6e3281410a187b3eeadb0d1e985e2015661307f44a977088d0816ebc7b8ba7  a/docs/team/reviews/P555-verify.log
```

失败即停，未进入成功后的 /work 二次状态核对和 review.ok 生成。未执行工具建议的 Details 命令、降级校验、重试、额外测试、打包安装、清理、中央写入、合入或发布。原件全留；合入版无结论。

## 11:43 UTC 续项 · 本仓标准核对及独立阶段（仅准备）

**本仓在本次验收前已选用 `openspec validate --all`。** `docs/team/DECISIONS.md:2125–2131` D226 区分本仓与新项目默认，待既有长文处理完再恢复 strict。候选 `CONTRIBUTING.md:26,31–36`、`ci/Containerfile:120,187`（1.16.0）、`.github/workflows/gates.yml:5–11` 与主检出 `.pi/team/config.sh:22` 的规格命令一致。`docs/team/reports/A28-dev-bob.md:44` 已记录这两类警告，`openspec/specs/seat-visibility/spec.md:3–4` 的 Purpose 确为旧 TBD。不是失败后修改项目配置。

- `git rev-parse e4b614c2:openspec 120e5b49:openspec` 两行均为 `e22484e866b76b15b916c80540562955b87685dd`；`git diff --exit-code e4b614c2 120e5b49 -- openspec` 空、0。原 `P555-verify.log` 摘要仍 1c6e3281…；复核仅 224 条长文、1 条 Purpose 占位，:200 本次 change 严格通过，未发现其他问题。历史清单数不作本次计数。
- `revision.diff` 对 `/var/tmp/v235-review.1xjkA8`（原绑定 405129fd…）：只改准备目录、run.sh 与 inside.py 阶段名 review → project、review.py 规格命令去掉 `--strict`，更新绑定。observe.py、19 项源摘要及实际 P555 命令不变。新阶段尚未创建，宿主 `/var/tmp/p555-label.OgdGbK/{evidence,legacy,default}/project` 全部未用；只允许独占新建，不写旧 review。原生记录在新 `evidence/project/a/docs/team/reviews/P555{.md,-verify.log}`，另存 `m/meta` 与 `project.{receipt,image,log,ok}`。仍须逐项核只读 H、身份、私有锁、断网与遥测关闭、原始结果和退出；不从旧结果推断新结果。
- 待 PM 审核，以下命令未执行。本轮未运行容器、候选或校验，未改配置、规格或旧原件。不重复行为测试、安装或清理。

```text
bash /var/tmp/v235-project.fbmvCs/run.sh project 8e0e8b5787912492fcf99c3b9ea37cf7d167babb6b97c8b69daedc3e5101d027
2b84fc4e51af2669e4a8dbf52852244035db3b2b4cb9b03384b885b803eccf19  run.sh
983fb76f9650dfd8a6e4f6765da0993716b1af22953b7f6ff9a8896e381ed175  inside.py
50d61a31a4655fe0279e60cc3726f1a44a29158524ffc0b59628f68a840ec8fe  review.py
3a0aaad111a5636bc2e422a2c159ea7d262315c955be38bb16ed52fad6d78a07  observe.py
438206b66a5edb3f210cf75a0634224fb0df6a5fd9a1bc20754346ad8f86c01c  source.sha256
400b4d887616e305f0762cea97febe6d0c977a9bfb6d8fee512cf454de046d66  revision.diff
```

## 11:45 UTC · 现行项目标准下的候选独立结论

**PASS，限 `120e5b49032932e56b976b103cb8dbd53c9d046a`。** 普通安装保留项目验收和安全清理，不再随包安装维护套件；旧命令不改写，缺文件仍真实失败。未发现尚待修复的本次变更问题。交 PM 核实际候选、独立证据和开发合入条件，非已合入、已收尾或发布。

| 评估 | 结论 |
|---|---|
| 完整性 | 1.1–3.4 八项分别见 `1a046ab1` 11:35 表。正常包、同次实装、旧项目、实际打印的清理命令、缺项与坏包、源码维护操作均有对应证据；清单勾选仍留 PM，不代办。 |
| 正确性 | 以 `dea85509` 的 120 项及实装比对、`65a9ab49` 的前后快照、`3c79eb78` 的五项实测和表中注明的未变前提复用；原失败与已修部分分列。此次原生验收只承担实际身份、私有锁和规格，不把作者报告或 21/21 当作产品实测。 |
| 一致性 | 以完整检出相对 e4b614c2 的 26 文件和 c0109afa… 差异为准，非浅仓空差异。两版 openspec 同 e22484e8…，D226 依据见 `c821cf26`。严格模式未通过，未用本次结果覆盖它。 |

**实际执行。** 原工作树仅一次按上节命令 `team_bg_run`，唤醒后 `team_bg_wait V235-project`，10.7 秒。原件 `E=/run/host/var/tmp/p555-label.OgdGbK/evidence/project`，`cd "$E" && sha256sum -c project.ok && sha256sum -c binding` 共 11+5 项 OK。独立检出和宿主源各 19 项摘要相符。

- `project.image`、`project.receipt`、`project.log:1–15,117–133`：镜像 fb553021…，PID 私有、仅 lo、无继承锁与代理，/work 只读 32:445984955，另三处 32:446044864–866 与新阶段逐项相同，临时目录初始空。A、调用工作树、/work 均从同 H、同树开始，/work 前后均为 H、树 `2c20ef0fc3ff687b8b5354bee564eb41b3d74dae`，干净且无忽略项。
- `m/meta/project.observed`：/work、/usr/local/bin/openspec、OPENSPEC_TELEMETRY=0、DO_NOT_TRACK=1、CI=true。实际调用者 verify、/e/a/.worktrees/verify，持有项目锁的祖先 PID 61、启动刻度 29302629，fd 6 与 /e/a/.git/.teamsmith-review.lock 同 inode 446054712，FLOCK WRITE。未请求共享锁。`a/docs/team/reviews/P555.md:1–17` 记录完整 H、P555-dev3 报告、ran/PASS、排队与用时按整秒均记 0，非跳过；`m/meta/candidate.rc` 为 0，末条规格命令通过 && 实际执行且返回成功。
- `P555-verify.log:1–247` 逐项比对 11:41 清单，20 份现行规格及 1 个 change 全部通过，含 :73 init-skill、:200 separate-maintenance-tests、:201 verification。按原顺序取两份日志的全部 WARNING 行，225 行逐字相同（长度 224、Purpose 1），未出现其他诊断。旧 `../review/a/docs/team/reviews/P555{.md,-verify.log}` 仍为 b7c5b955…、1c6e3281…，4/21、FAIL。

```text
bash /work/skills/teamsmith/scripts/team review P555 --dir /work --branch 120e5b49032932e56b976b103cb8dbd53c9d046a
python3 -I -B /e/observe.py && openspec validate --all
Totals: 21 passed, 0 failed (21 items)
review rc= 0
project=ok
end=2026-12-17T11:45:26Z rc=0
2fee2159249a86592f75eae25fcfb7a19c6bf70a534a0ea5c945275a9df5c1d9  project.ok
e31f9bb330dc5f93f4a1723d599729e86f51c7a0c651f24c2004210cab018f99  a/docs/team/reviews/P555.md
397840292275cdb402b0cd492ec23ca6dd2bc0fdbea79f70d2229abaa25eadb7  a/docs/team/reviews/P555-verify.log
```

**合入版最小复核（未执行）：** 本人核实际 dev 合入前后完整差异、26 项内容与模式和候选之外的改动，核验收工具、规格、包选择及全部打包来源与留存实包哈希、清单、实装索引的对应关系。等价才沿用行为证据，在新独立检出上用实际合入版 CLI 作原生 P555 复核、绑定合入 SHA，核上述等价项和必要运行路径，不重复未变的打包安装与测试。若出现影响复用的差异则停报并单列补验。未执行额外测试、安装、清理、合并、推送或发布。
