# V222 · 0.5.0 公开内容、安装与发布包

agent: verify · status: VERIFIED（未发布；性能无读数） · time: 2026-12-15T05:58:54Z

branch: `task/V222-release-050-package` · PR/MR: -

**最终结论：`v0.5.0` 标签、固定源码和已实际安装的唯一发布包一致，发布验证通过。** 标签后的发布检查 18 通过、0 失败、1 项按约定跳过，普通 OpenSpec 校验 20/20；发布脚本自测 A、B 各 4/4。性能无读数，不作为通过条件。未推送、暂存或发布。

**首轮 BLOCKED（已解除的是自测）：** 固定候选的公开文件扫描零命中，三条安装路线均通过；保留的唯一 `0.5.0` 包逐项核对了 297 个文件，并把这一个包实际装进新目录，帮助和版本输出正常。发布脚本自测的四个反例均检出，但标签对照组未能建立临时仓历史，脚本退出 3。该失败不属于尚未创建发布标签的两条预期结果。

## 交付物与固定来源

| 路径 | 用途 |
|---|---|
| `docs/team/reports/V222-verify.md` | 本轮结论、执行范围与剩余工作 |
| `/run/host/var/tmp/v222.dZGadb/` | 宿主 `/var/tmp/v222.dZGadb/` 可见；保留运行器、各命令、完整 stdout/stderr 和逐命令 `.rc` |
| `/run/host/var/tmp/v222.dZGadb/package/teamsmith-0.5.0.tgz` | 唯一保留且已实际安装的包；不是发布脚本删除的那个临时包 |
| 同目录根下的 `npm-pack.log`、`package-files.txt`、`package-files.tsv`、`package-receipt.json` | npm 原始清单、tar 实际路径、逐文件模式/大小/SHA-256、原件收据 |

固定检出 `/var/tmp/rel050-package.NltUzd/source` 的 HEAD `1aa63294752f93c1c65d4f5b228ea5ee2a8ab903`、树 `ae3a3f896ff80c48603c9fd29c2f8cef1c42446d`，均与任务分支起点及 PM 的 `frozen.txt` 一致。固定检出首尾状态清单均为空，含未跟踪和忽略文件。`git diff --exit-code e4173995… 1aa63294… -- . ':(exclude)docs/team'` 退出 0、无差异。包含 **P530–P533、P535–P537**：与 V219 实测 `0ff89454` 相比，公开团队记录之外只有 `checkout-shape-probe.sh`、`section-paths.tsv`、`tmp-hygiene.sh` 三个测试文件不同；版本和其余产品文件承接 V219，三个测试文件与 V220 实测 `e4173995` 一致。本轮未重跑 V219、V220、V221。

```text
teamsmith-0.5.0.tgz
SHA-256       a33aff5e20b2fe6a448475e2a4c404e0c9a8724b9231bd02c363ba12ce02ca2f
npm integrity sha512-i2orcjY6p+aBIBcynHXENjmD+fiJmrRfnavWYWCvJkRNgyEdOflGaQy35UgIyc3FPhKqs+VYPbI9rLAQWn8BxQ==
npm shasum    d30f2bb84a2198e580267705eb6a9655768d5f52
大小          3,126,175 bytes；解包 9,903,556 bytes；297 文件
```

## 验证证据

后台作业 `v222-package-r1` 实际执行 23.6 秒、退出 3。运行器以 `env -i PATH=/usr/local/bin:/usr/bin:/bin LANG=C.UTF-8 TERM=xterm-256color` 启动，用真实 Node `v24.22.1`、npm `11.19.1`；实际账户身份未改，HOME、XDG、TMPDIR、npm 配置、缓存和安装目录为本轮私有，npm 离线。现有禁止名称名单只传路径；扫描输出仅保留条目数与解析状态。下表 `$E` 是证据目录，`$SRC` 是固定检出，`$NAMES` 是 PM 主检出中的现有名单路径，`$TGZ` 是上述保留原件。

| 实际命令 | 退出 | 输出或影响 |
|---|---:|---|
| `bash "$SRC/skills/teamsmith/scripts/team" --config "$E/empty-team.sh" version --check` | 0 | 磁盘、SKILL、CHANGELOG 都是 `0.5.0`，源码 `1aa63294`；命令还显示会话重载提示，不把它当作运行中会话已升级的证据 |
| `git show-ref --verify --quiet refs/tags/v0.5.0` | 1 | 本地尚无该标签 |
| `bash "$SRC/docs/team/tools/release-check.sh" --root "$SRC" --names-file "$NAMES"` | 1 | 28 通过、2 失败、0 跳过。六处版本一致、README 四个引用一致；公开面 4,212 文件、名单 8 项、零命中；团队记录面 3,332 文件、`hits=0 names=ok user=resolved` |
| 从 V221 原始记录校验 SHA-256 后取五处，再在固定 `HEAD` 全树 `git grep -n -F` 查三种原路径 | 1（grep）；0（核对） | V220 任务一处、`dev3` 线程一处、`verify` 线程三处都不再命中；搜索输出 0 行 |
| `npm pack --json --pack-destination "$E/package"` | 0 | 生成留存包和完整 JSON |
| `python3 "$E/package-verify.py" "$TGZ" "$E/npm-pack.log" "$SRC"` | 0 | 297 个普通文件，路径无重复或额外条目；字节与固定源和 Git blob 一致，模式与 Git、磁盘和 npm 清单一致；SHA-1、SHA-256 和 npm integrity 核对通过 |
| `npm install -g --prefix "$E/exact-prefix" "$TGZ"` | 0 | 新目录，`added 1 package in 415ms` |
| `"$E/exact-prefix/bin/team" help`；`"$E/exact-prefix/bin/team" version`；`sha256sum "$TGZ"` | 各 0 | 打印完整帮助；`teamsmith 0.5.0`；实装后 SHA-256 不变 |
| `bash "$SRC/docs/team/tools/release-check.sh" --root "$SRC" --self-test` | **3** | A 组 4/4；B 组 0/1，标签历史样本未建立，未跑到两个标签断言 |

`release-check.log` 的三条安装原始结果保留：全局安装与帮助正常；仓库 `install.sh` 安装的两份技能说明和源文件逐字节相同；新项目 `team init` 的两份技能说明与源相同，项目内 `team help` 退出 0，两个模型设置与传入值一致，无退休设置项。主检查的两条预期失败是“最新可达标签 `v0.4.8` 与 `0.5.0` 不符”和“HEAD 领先该标签 377 个提交”。29 个不可达旧标签只是提示，不计失败。发布脚本自测的实测输出另存：

```text
== 自测结果 ==
  A 四条变异  抓住 4 · 漏掉 0
  B tag 判据  0/1
✗ 自测失败：有检查拦不住变异
```

`release-check.sh:116–120` 给初始提交和标签用了临时 Git 身份，却没给当中的 `git commit-tree` 设置身份，且整个临时仓初始化的 stderr 被脚本丢弃。同一私有环境只读执行 `git var GIT_AUTHOR_IDENT`，实际退出 128、报 `Author identity unknown`；加与脚本相同的占位身份 `git -c user.email=a@b -c user.name=a var GIT_AUTHOR_IDENT` 后退出 0。这说明隔离环境确实没有默认 Git 身份，源码中的无身份调用可以解释本次失败；原始运行没有留下单条内部 Git 命令的 stderr，不把定位推断写成原脚本的错误回执。

## 最终判断与下一步

- OpenSpec 实施评估：不适用，本单是固定版本发布检查，无 OpenSpec 变更。标签存在后仍须按 D226 运行普通 `openspec validate --all`。
- CRITICAL 1：自测的标签反例未执行。WARNING 0；SUGGESTION 0。**BLOCKED:** 请 PM 决定是否仅用该子进程的临时合成 Git 身份补跑自测；无需更改用户 Git 设置、产品、候选或重打包。未自行重试。
- 性能参考未执行：运行器在发布自测退出 3 后停止，尚未启动 Podman、没有读数，不把缺少参考读数算作性能失败。若续单，只用任务书的本地固定镜像、只读固定源和私有锁。标签短核未执行，等待 PM 提供本地标签；同一个包可复用。未创建真实标签、未推送、未暂存、未发布，未改用户安装、项目状态或设置，未取共享验收锁。
- 故意改坏产品再恢复的证据：不适用，本单没有修产品；本轮自测 A 四个反例的原输出保留。

## 本任务分支的公开记录扫描

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=<verify-worktree> scope=published files=3333 hits=0 names=ok user=resolved
$ echo $?
0
```

## D289 补验：自测通过；性能查询未能进入容器

后台作业 `v222-self-test-perf` 已收取，18.8 秒、退出 127；单项自测退出 **0**。仍在固定 `1aa63294` / `ae3a3f89` 上运行，原有私有环境不变。唯一新增变量是自测子进程四个合成 Git 身份，不读取或改写用户 Git 设置：

```bash
env GIT_AUTHOR_NAME=a GIT_AUTHOR_EMAIL=a@b GIT_COMMITTER_NAME=a GIT_COMMITTER_EMAIL=a@b \
  bash "$SRC/docs/team/tools/release-check.sh" --root "$SRC" --self-test
```

```text
A 四条变异  抓住 4 · 漏掉 0
B tag 判据  4/4
✓ 自测通过：四条变异全部被抓住（tag 判据红侧 4/4）
```

临时仓的 B1 可达标签优先、标签段零误报、不可达标签提示三项均命中预期；B2 领先一提交恰好触发一条失败。首轮 `rc=3` 及本轮 `rc=0` 分别保留。`resume-self-test.log` 的 SHA-256 为 `df3beae468e0d39a4670da1ec99b0bb354b7ac0b9841f38c45d67da81a1d8bb1`。

宿主私有目录内的候选克隆成功，读回 SHA 与树等于 `frozen.txt`。随后从与 V219 相同的双方可见目录调用 `distrobox-host-exec podman image inspect --format '{{.Id}}' fb55302168c01d2e50308c69a69d55285b90b2e6fa2594ac6cc1a3290c7153ce`，返回 **127**，stdout/stderr 都为 0 字节；`podman run` 未执行。宿主启动器会重映射继承的 `XDG_RUNTIME_DIR`，本次私有环境对应的重映射路径实际不存在；启动器没有给出更具体错误，不能断定镜像缺失。保留 `perf-image.{command,log,stderr,rc}`；未重试、未拉取或重建镜像、未使用其它机器或版本、未取共享锁。性能无读数，不可声称实测完成，不作为必须通过的条件。

补验结束后固定检出仍干净，SHA/树与首轮相同；唯一保留包复算 SHA-256 仍为 `a33aff5e20b2fe6a448475e2a4c404e0c9a8724b9231bd02c363ba12ce02ca2f`。未重装或重打包、未改源码、真实标签或用户配置，未推送或发布。

## 标签后的最终核对

后台作业 `v222-tag-final` 已收取，15.7 秒、退出 0。全部命令、完整输出和逐项退出码位于 `/run/host/var/tmp/v222.dZGadb/tag/`，宿主 `/var/tmp/v222.dZGadb/tag/`。只使用 PM 创建的本地标签和第一轮的唯一包。

| 实际命令或核对 | 退出 | 原始结果 |
|---|---:|---|
| `git rev-parse --verify 'refs/tags/v0.5.0^{tag}'`；`git rev-parse 'refs/tags/v0.5.0^{commit}' 'refs/tags/v0.5.0^{tree}'` | 各 0 | 注释标签对象 `0b7a79eb9884ddfcb8ac66fc6c9d65e3a85fa31c`、提交 `1aa63294752f93c1c65d4f5b228ea5ee2a8ab903`、树 `ae3a3f896ff80c48603c9fd29c2f8cef1c42446d`，首尾相同 |
| 固定检出前后 `git rev-parse HEAD HEAD^{tree}`、`git status --porcelain=v1 --untracked-files=all --ignored`；`git ls-tree --full-tree -r -z` 分别取标签目标与固定 HEAD 后 `cmp` | 各 0 | 固定检出前后干净，提交和树均与标签相同，Git 路径、对象和模式完整清单逐字节相同 |
| `python3 "$E/tag/package-verify.py" "$TGZ" "$E/npm-pack.log" "$SRC" "$E/tag"`；`cmp` 对照第一轮的实际包路径清单、逐文件哈希/模式清单及 JSON 收据 | 各 0 | 原包 297 个文件的字节和模式均与标签目标一致；三份新核对产物均与首轮逐字节相同；npm 原始清单、文件校验清单及 `.tgz` 的 SHA-256 首尾不变 |
| `bash "$SRC/docs/team/tools/release-check.sh" --root "$SRC" --names-file "$NAMES" --skip-install` | 0 | 18 通过、0 失败、1 跳过；公开面 4,212 文件零命中，团队记录 3,332 文件 `hits=0 names=ok user=resolved` |
| `openspec --version`；`openspec validate --all` | 各 0 | 1.16.0；`Totals: 20 passed, 0 failed (20 items)` |

发布检查确认最新可达标签为 `v0.5.0`、且标签指向固定 HEAD。它跳过安装是为了复用上文已经通过的三条安装路线和确切 `.tgz` 实装，不再生成另一个同版本包。29 个不可达旧标签仍是提示。OpenSpec 按 D226 不加 `--strict`：stderr 保留 224 条提示，其中 223 条是需求文字过长、1 条是 Purpose 占位；未声称严格校验通过。自测与既有完整产品检查、测试自检、真实 PM 证据均不重跑。唯一发布原件及完整记录已交 PM 路径，本席位未修改正式标签或向远端执行任何写入。
