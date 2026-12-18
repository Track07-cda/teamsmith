# V246 · 0.5.1 公开内容、安装与发布包

agent: verify · status: PASS · time: 2026-12-18T07:24Z

branch: `task/V246-release-051-package` · PR/MR: -

**V246 通过。附注标签 `v0.5.1`、冻结提交和实装的唯一发行包一致，120 个文件的内容、大小和权限全部匹配。** 标签后发布检查 18 项通过、0 失败，仅安装复用同版实测。未推送、暂存或发布。 PM 更换检出后，`5ed9bb6c78cff0cf04dd011a4f80eb44d7c34dda`、树 `f770d79db1262c5747f74e147fb9929741469ece` 与 V245 一致。新检出 4,428 个文件的内容、属主和权限已逐个核对。以下 `S` 为新检出，`D` 为本轮私有证据目录，`P` 为各步骤独立子目录，`N` 仅指 PM 指定的名单路径。仅提交本报告。

**07:28 UTC · D297 合并后只读复核通过。** 独立检出 `2fbc6e8d60205246b60f12b9041af2df96e49905` 是 dev 合并提交，不是发布目标。`git rev-list --parents -1 HEAD` 两父依次为 `136dc73d63bd082f71612d206ceac819e1c0933b` 和上述发布提交。`git diff --no-renames --raw --no-abbrev HEAD^1 HEAD` 列出 15 改、5 增；逐个比对 `git ls-tree`、磁盘字节和权限，20/20 与发布提交一致。两版 `git ls-tree -rz` 排除 `docs/team/` 后各 919 项，清单 SHA-256 同为 `be6a10c475467e244a5898a09d8dad99f0b28ca84fefb000afcbe8cd2b07e0c8`；全部 15 项版本间差异仅在该目录。含忽略项的状态为空。见 `merged/{parents,ids,diff.raw,comparison.tsv,merge.outside.z,tag.outside.z,status}`。沿用下列原件，未重跑测试、打包或安装。

## 3 · 本地标签后独立核对

`V246-3` 单次执行。附注标签对象 `a5ecd0ae530b75b60d6a602491fa762abef98768` 是相比步骤 2 唯一新增的引用，指向上述提交及树。`git ls-tree -rz` 核对标签、HEAD 与最初的清单逐字节相等。检查前后再核步骤 2 的 45 份原件，原包文件身份、SHA-256 和 120 份成员记录均不变。前后状态（含忽略项）均为空。见 `3/{before,after}.{check,id,tags,status}`。

```text
/usr/local/bin/node "$O" validate --all
Totals: 20 passed, 0 failed (20 items)  rc=0
bash "$S/docs/team/tools/release-check.sh" --root "$S" --names-file "$N" --skip-install
  ✓ 最新 tag v0.5.1 = package.json（0.5.1）
  ✓ HEAD 就在 v0.5.1 上（发布对象唯一）
  ledger-ban: root=… scope=published files=3509 hits=0 names=ok user=resolved
  通过 18 · 失败 0 · 跳过 1
✓ 发布前检查全部通过  rc=0
```

- O 为 OpenSpec 1.16.0 实际 JS 入口。按 D226 执行普通校验，不是严格模式；`3/openspec.err` 的 226 条警告为 225 条需求文字过长和 1 条 Purpose 占位，`3/openspec.out` 20 项无失败。
- `3/release.out`：标签前两条差异均消失；4,428 个文件公开检查零命中，真实名单及用户均参与。只跳过 `安装路线（--skip-install）`，安装见 1a 和 2。按 D290、V222 及 PM 07:07、07:21 指示，因树未变，复用 1b 的同版自测，不声称标签后重跑。未另跑打包或安装。
- `3/SHA256SUMS` 摘要 `a7a496eb10c6df927a789992d79b65760e44e2b09f3afe7fa36d2da6b4ae91bd`，`sha256sum -c SHA256SUMS` 21/21 OK。PM 可直接核收步骤 2 的原包，不以再打同版本包替换。

## 2 · 唯一发行包与实装

`V246-2` 单次执行。`P=D/2`，`T=$P/package/teamsmith-0.5.1.tgz`。`2/preflight.json` 与 `2/before.*` 记录全新步骤目录、空输出与空安装目录、原冻结提交及树。从 S 打包，先核 npm 清单、压缩包和源文件，再从私有空目录安装该文件并调用安装后的 CLI：

```text
npm pack --json --pack-destination "$P/package"     rc=0  teamsmith@0.5.1
npm install -g --prefix "$P/exact" "$T"            rc=0  added 1 package in 320ms
"$P/exact/bin/team" help                            rc=0  Groups: start, observe, ledger, seats, patrol …
"$P/exact/bin/team" version                         rc=0  teamsmith 0.5.1
```

`2/pack.out`、`2/archive.json`、`2/verified.json`：下载 **1,499,322 字节**，解压文件共 **4,458,120 字节**，无捆绑依赖。npm 提供的 shasum 和 integrity 与原件独立计算相同。安装前后及命令结束时核对同一文件、字节不变，证据根内仅此一份 tgz。

```text
SHA-256    0967b88e5f374dcc36d46e91a4667d307f4853cce6d0e31b50890837f42dba15
shasum     6a785a0be7abf34c3e556d3ec9a331c9faa540a7
integrity  sha512-lvwnszxmRDaK9DuNFQp6FMJaaDBirWWPurPm9g79UzJGMIBnMYmPj3rgA4D2fY5QUdrt2o+nfJhJX2ckEoRyDw==
```

- `2/{expected,source,tar,installed}.json` 均为 SHA-256 `5b52cc66aea1af4e505802dbe2d3bc33073749483d228ea393ba1fb1ee8e3fa9`；按 Git 文件内容和权限推导的预期、源文件、tar 成员、实装目录四份清单逐项相同，109 份 0644、11 份 0755。`2/bin.json` 显示命令链接指向本次安装的 `bin/team.mjs`。CLI、扩展、标签初始表、Pulse、面板、模板均在。四份 Teamsmith Skill 版本为 0.5.1，另含 `handover` 0.1.0。
- `2/excluded.json` 列出 180 份维护测试及两份忽略规则文件，均未装入。`tests/` 下仅 `skills/teamsmith/tests/tmp-hygiene.sh`，没有运行清理动作。四条命令标准错误和三次含忽略项的 Git 状态均为 0 字节。`2/SHA256SUMS` 摘要 `be30d2f53679d83a9637cf4faa1eb2facc115509f6e6b740e0527a152050714d`，`sha256sum -c SHA256SUMS` 45/45 OK。原包和实装目录留供 PM 核收，不重新打包。

## 1a · 版本、公开内容和三路安装

`V246-1a` 仅运行一次，外层核对退出 0；以下两条为实际子命令，不把未打标签的结果写成发布检查全通过。

```text
bash "$S/skills/teamsmith/scripts/team" --config "$P/empty-team.sh" version --check
rc=0  磁盘代码、SKILL.md、CHANGELOG 均为 0.5.1；指纹 244f4b3191cd
bash "$S/docs/team/tools/release-check.sh" --root "$S" --names-file "$N"
rc=1  最新 tag（v0.5.0）≠ package.json（0.5.1）
      HEAD 领先最新 tag v0.5.0 323 个提交
      通过 28 · 失败 2 · 跳过 0
```

- `1a/release.out` 第 1、3、3b、4 节：六处版本一致，4,428 个文件扫描零命中，实际外置名单已加载。ledger-ban: `scope=published files=3509 hits=0 names=ok user=resolved`。内部目录、原始证据层和编译缓存未被跟踪，发布工具、安装入口和账本文件齐备。扫描对象是冻结源，不是后来追加的本报告。
- 第 5 节：原生临时包 `teamsmith-0.5.1.tgz` 安装成功，全局和项目内 `team help` 均退出 0，项目配置两项模型值与传入相同且没有旧键。在原生安装输出成功行时只读核对临时目录：npm 为五个真实目录，`install.sh` 为五个指向 S 内源目录的链接，`team init` 为五个指向这份 npm 安装的链接。三处均为 teamsmith、teamsmith-init、teamsmith-worker、teamsmith-config 及 handover，最后一份版本为 0.1.0，其余四份均为 0.5.1。每处五份 `SKILL.md` 共 75,762 字节，15/15 指向和内容匹配；见 `1a/{npm,global,init}.jsonl` 逐个目标、大小和双侧 SHA-256。此处仅证明技能入口，发行包全文件比对另做。
- 原生脚本已删除安装目录及临时压缩包，未见 `names.clean`，临时根仅有本次 Node 编译缓存。前后 Git 身份相同，含忽略项的状态、两条命令的标准错误均为 0 字节。`1a/SHA256SUMS` 摘要 `c0332b59213b39ff937b6f20fab69b91b2c1a31dbefa66af6392b0259f11b2bb`，`sha256sum -c SHA256SUMS` 22/22 OK。

## 1b · 原生自测

`V246-1b` 单次在独立步骤目录、离线 npm 和临时 Git 身份下运行，未传名单或 `--skip-install`。原生脚本退出 0，标准错误为空：

```text
bash "$S/docs/team/tools/release-check.sh" --root "$S" --self-test
  A 四条变异  抓住 4 · 漏掉 0
  B tag 判据  4/4
✓ 自测通过：四条变异全部被抓住（tag 判据红侧 4/4）
```

`1b/selftest.out`：内网地址、编译缓存、安装同名和版本错配四项各退出 1，分别命中 `[net]`、`[file]`、`install.sh`、`不一致`。测试仓中存在不可达 `v9.9.9` 时仍选中 `v0.5.1` 并仅提示一条不可达标签，版本标签检查零失败，退出 0；领先一提交时仅该条失败，退出 1。这不是对真实 `v0.5.1` 标签的检查。

`1b/SHA256SUMS` 摘要 `09f4537bd983f674f68948c4011b0a2fd472d840cc67a33f45be56b684bf5932`，`sha256sum -c SHA256SUMS` 15/15 OK。前后 HEAD、树和 19 条标签引用一致（两份标签清单 SHA-256 均为 `262407be150182a5513a6addc980763ae8a15e1a5efe4c045bec2364c38d38f1`），含忽略项的状态均为空。临时测试仓、样本与安装包由原生脚本删除，临时根仅余 Node 编译缓存。

## 首步实测与原件

- `git --no-optional-locks -C "$S" rev-parse --show-toplevel --absolute-git-dir --path-format=absolute --git-common-dir --is-shallow-repository HEAD HEAD^{tree} 'v0.5.0^{commit}'`：Git 目录及公共目录都是本副本的 `.git`，非浅克隆，无对象借用文件。`release/0.5.1-rc2` 与 HEAD 相同。`git merge-base --is-ancestor v0.5.0 HEAD` 退出 0，`git rev-list --count v0.5.0..HEAD` 为 323；最新可达标签为 `v0.5.0`，提交 `1aa63294752f93c1c65d4f5b228ea5ee2a8ab903`。无 `v0.5.1`，本副本无不可达标签。
- `git --no-optional-locks -C "$S" status --porcelain=v1 --untracked-files=all --ignored`：退出 0，`source2/status` 0 字节。`git ls-tree -rz HEAD` 与 Python `lstat`、逐文件 Git blob 摘要核对：`git/disk: mode, uid, blob 4428 Counter({'0o100644': 4351, '0o100755': 77})`。`source2/{identity.log,tree.z,actual.tsv,modes.log,inputs.git}` 保留结果。`df -B1` 可用 16,040,460,288 字节。
- 初次指定的关联检出共用 Git 目录，筛掉 180 份维护测试后，其余 122 份打包输入中，111 份普通文件、11 份可执行文件的实际权限分别为 0600、0700。npm 的 `pacote/lib/util/tar-create-options.js` 只为 bin 加执行位，`tar/dist/commonjs/mode-fix.js` 的 portable 处理不补齐读权限；不能假定打包能恢复 Git 权限。已通知 PM，07:04 换用私有父目录 0700 下按 022 检出的独立副本，`cmp` 两份 `inputs.git` 返回 0；不改旧检出。上述是输入数，不是包文件数。旧记录在 `preflight.log`、`sources.log`、`inputs.git`、`status`。
- `rg` 读 `package.json`、`common.sh`、CHANGELOG 首节、四份 Teamsmith Skill 及 README 四处引用均为 0.5.1；`handover` 自有版本为 0.1.0。`file -L /usr/local/bin/node` 为 x86-64 ELF，`node -p 'process.version+" "+process.execPath'` 用该绝对路径返回 `v24.22.1 /usr/local/bin/node`。按实际入口追溯 npm、OpenSpec 的包声明分别为 11.19.1、1.16.0；不从默认命令搜索路径调用用户的 Node 转发器。

## 隔离与验收范围

`D/plan.txt` 为准备时的命令草案，各步骤的 `env.json` 和 `*.argv` 记录实际参数。子进程只传明确列出的环境变量，PATH 仅含系统工具目录；专用 HOME、TMPDIR、XDG、TMUX_TMPDIR、npm 用户/全局配置、缓存与安装目录，禁止 npm 联网、审计、升级通知和生命周期脚本。Git 不用系统或用户配置，作者和提交者均给临时身份，覆盖 `release-check.sh:119` 没单独指定身份的 `commit-tree`。系统实际用户名未改；已核 `id -un`、原 USER、LOGNAME 和家目录尾段相同。名单只核路径可读且非空，不读取、打印或另存名单。`ledger-ban.sh:116–125,299–302` 自身会在私有临时根生成 `names.clean`，由退出清理删除，不留作证据。各步骤保存命令、标准输出、错误、退出码和前后身份；失败停报。

公开扫描使用 S 自带的发布工具，`publish-public.sh` 按工具所在仓库确定对象。Ledger ban：上述 1a、3 两次均核冻结版本；按任务书只准原生指定命令，未另跑报告分支的扫描，不把冻结源的结果算作本报告的结果。自测临时仓不传正式名单，不替代两次公开扫描。

OpenSpec 变更评估及缺陷修复对照：N/A，`change: -`，只验本地发行物。未运行 `--remote`、其他产品测试、容器或 `team review`。本报告不判定远端或 npm 上线状态。唯一提交文件为 `docs/team/reports/V246-verify.md`，本地交付。
