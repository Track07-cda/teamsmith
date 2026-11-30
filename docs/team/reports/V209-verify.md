# V209 · 两项正常检查共用一次打包安装

agent: verify   status: PASS（候选实测与合并版核对）   time: 2026-11-30T10:10:09Z

branch: `task/V209-install-check-share-clean-package-verify`   PR/MR: -

## 结论

**合并版 `a371c16cd8a910d83e4d299f617685d25cd25d7a` 的安装测试脚本与已通过的候选逐字节一致，Bash 语法通过。** 候选 `f2cba636e8114846871088db105f614346ffc92b` 唯一一次 `flip` 得到 **48 通过、0 失败、0 跳过**。两项正常对照分别执行了版本、帮助和安装入口检查，共用本轮同一份实际打包安装物。两种坏包也都打包、安装成功，随后分别因普通命令名被占用、包内缺少四个可执行入口被判失败。`pack` 和常用标签入口只核了源码，没有重跑；46 秒是本次 `flip` 实测，不用于估算全量节省。

## Deliverables

| 路径 | 证据 |
|---|---|
| `docs/team/reviews/P517.md`、`docs/team/reviews/P517-verify.log` | 当前为合并版正式回执，绑定合并 SHA 和实际执行者 `verify`；候选两份原始记录已由 PM 另存于 `.pi/team/state/evidence/P517/candidate/`。 |
| `/var/tmp/v209.2zVRP7/` | `preflight.log`、`review.stdout` / `review.stderr` / `review.rc`、`flip.stdout` / `flip.stderr` / `flip.rc` / `flip.start` / `flip.end`、`npm.jsonl`、`flip.trace`、`receipt.py` / `receipt.log`，以及本次三个 tarball、私有安装目录和运行脚本。原件保留给 PM。 |
| `docs/team/reports/V209-verify.md` | 独立验收结论，唯一提交路径。 |

## Verification evidence

固定检出为 `/var/tmp/p517-review-f2cba636.SjREMF`，运行前后均为干净的 detached HEAD。对照基线 `55ad3103`，`git diff --name-status` 只有 `M skills/teamsmith/tests/install-shape.sh`、`A docs/team/reports/P517-dev.md`；`git diff --check` 与候选 Bash 语法均通过。源码对比：基线在 ⑤c、⑥ 分别用 `chk_prefix_install "$tree"` 准备再检查；候选保留四次检查的顺序，只将正常准备移到 ⑤c 之前，在 ⑥ 复用。`receipt.py` 核对原安装后检查、`starter_pack_checks` 和整个 `pack` 调用段逐字节相同。`pack` 仍以相同私有 cache 和 `$tmp/starter-pack-prefix` 调用 `chk_prefix_install`，仍从 `$tmp` 打包、清空同一安装目录、以相同 npm 参数安装；安装失败仍返回非零，且只有安装并检查通过才把该路径传给标签检查。候选脚本 SHA-256：`50c53a9799d4c0e8c9c28659a032410f037a620bffe5700915d1cdfa95cfaec4`。

本人工作树执行（`r=/var/tmp/v209.2zVRP7`，`src=/var/tmp/p517-review-f2cba636.SjREMF`）：

```bash
/usr/bin/bash -n "$src/skills/teamsmith/tests/install-shape.sh"
git -C "$src" diff --check 55ad3103 f2cba636
/usr/bin/env -i PATH="$r/bin:/usr/local/bin:/usr/bin:/bin" LC_ALL=C.UTF-8 \
  HOME="$r/home" TMPDIR="$r/tmp" NPM_CONFIG_CACHE="$r/npm-cache" \
  NPM_CONFIG_GLOBALCONFIG="$r/npm-global.conf" GIT_CONFIG_NOSYSTEM=1 \
  /usr/bin/bash "$r/preflight.sh"
TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock \
  TEAM_GATES="bash $r/run.sh" bash skills/teamsmith/scripts/team review P517 \
  --dir "$src" --branch f2cba636e8114846871088db105f614346ffc92b
```

```text
GNU bash, version 5.3.9(1)-release (x86_64-pc-linux-gnu)
v24.22.1
11.19.1
tar (GNU tar) 1.35
git version 2.53.0
Python 3.13.12
TEAM_SESSION="v209-preflight" …
template_read_and_render_rc=0
✓ 门禁输出：docs/team/reviews/P517-verify.log（PASS，46s）
✓ 复验记录：docs/team/reviews/P517.md（PASS）
== 结果 ==  ✓ 48  ✗ 0  SKIP 0
flip_rc=0；review_rc=0；flip.stderr 为 0 字节
```

正式锁等待 0 秒，默认硬超时 1800 秒。仅在 runner 内使用 `env -i`，由指定 PATH、私有 HOME、npm cache 和临时目录启动 `/usr/bin/bash skills/teamsmith/tests/install-shape.sh flip </dev/null` 一次。npm 离线设置来自私有配置；记录器向 `/usr/local/bin/npm` 原样转发参数、标准输入输出和退出码，仅另存来源目录、参数、进程和退出码。Bash 执行记录走单独 FD 19，不进入测试的 stdout/stderr。测试自带的 `TEAM_INSTALL_KEEP=1` 保留安装物供只读核对。执行区间 10:00:57Z–10:01:43Z。

## Flip evidence

| 当轮来源 | npm 实际调用 | 安装后检查 |
|---|---|---|
| 固定正常源 | `pack` 一次生成 `flip-clean-prefix-pack/teamsmith-0.4.8.tgz`；从该包向 `flip-clean-prefix` 安装一次，两步 rc=0。 | ⑤c 和 ⑥ 各自以该目录的 `bin/team version`、`bin/team help` 和源码入口比较，再检查命令解析和四个包内入口；两次 rc=0。执行记录分别为 `flip.trace:1158–1377` 与 `1472–1691`。两段分别解析到 `/usr/bin/pkill`、`/usr/bin/pgrep`，并各自实跑 5 条预期拒绝和 2 条透传用例。 |
| ⑤c · `f-pack-bin-global` | 该副本打包一次、从自己的 tarball 安装至 `f-pack-bin-global-prefix` 一次，两步 rc=0。 | 安装目录的 `bin/` 除 `team` 外实际多出 `pkill`、`killall`、`pgrep`、`pidof` 四条指向包内的链接；放在 PATH 最前会占用普通命令名。判据在发现这四条链接时返回 1（`flip.trace:1396–1447`），不是安装出错。 |
| ⑥ · `f-pack-symlink` | 该副本打包一次、从自己的 tarball 安装至 `f-pack-symlink-prefix` 一次，两步 rc=0。 | 改成符号链接的四个入口均未进入 tarball，安装包里也没有；`bin/team` 仍可执行。判据在查包内可执行入口时返回 1（`flip.trace:1710–1747`），不是安装出错。 |

`npm.jsonl` 共 8 次真实 npm 进程，每次起止成对、退出码均为 0。前两次是 ⑤b 的 `pack --dry-run --json`（正常源与缺 `bin/team.mjs` 的副本各一次），不计为生成 tarball；后六次才是表中三组 `pack` / 私有 `install`。同一输出的其余 44 条全部通过，包括包装器退出码、未知文件保护、doctor 提示、bootstrap、包清单、信任提示、扩展、技能来源、AGENTS.md 更新、既有配置和运行前后源状态。没有失败或跳过。

只读复核原件，不再启动 `flip` 或 npm：

```bash
r=/var/tmp/v209.2zVRP7
/usr/bin/env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$r/home" LC_ALL=C.UTF-8 \
  TMPDIR="$r/tmp" GIT_CONFIG_NOSYSTEM=1 /usr/bin/python3 "$r/receipt.py"
```

```text
⑤c 对照: prefix=flip-clean-prefix; fresh version/help+bin-scope; installed_check_rc=0; trace_lines=1158..1377
⑤c 翻转: prefix=f-pack-bin-global-prefix; fresh version/help+bin-scope; installed_check_rc=1; trace_lines=1396..1447
⑥ 对照: prefix=flip-clean-prefix; fresh version/help+bin-scope; installed_check_rc=0; trace_lines=1472..1691
⑥ 翻转: prefix=f-pack-symlink-prefix; fresh version/help+bin-scope; installed_check_rc=1; trace_lines=1710..1747
flip: pass=48 fail=0 skip=0; remaining checks=44 passed; review_rc=0; receipt_rc=0
```

### Ledger ban

```text
$ TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=…/.worktrees/verify scope=published files=3220 hits=0 names=ok user=resolved
ledger_rc=0
```

## OpenSpec assessment

N/A — `change: -`，无变更工件可评估。锚点 `init-skill#The CLI ships as one npm bin entry and the package carries what it runs` 未改，原安装物仍由两条实际检查消费；没有修改产品、规格或包装清单。

## Final assessment

CRITICAL 0 · WARNING 0 · SUGGESTION 0，限本轮候选范围。未执行独立 `pack` 组、其它安装组或全量；常用标签只做源码对比，未运行标签操作。没有性能对比、本地以外的安装、推送或发布。没有偏离任务书范围。

## 合并版核对 · 2026-11-30T10:10:09Z

只核对独立合并检出 `/var/tmp/p517-merged-a371c16c.9GLrHK` 的 `skills/teamsmith/tests/install-shape.sh`；候选和合并检出的 HEAD 均与下列固定输入一致，运行前后 `git status --porcelain --ignored=matching` 无输出。仍由 `verify` 从原任务工作树执行一次：

```bash
TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock \
 TEAM_GATES='cmp /var/tmp/p517-review-f2cba636.SjREMF/skills/teamsmith/tests/install-shape.sh skills/teamsmith/tests/install-shape.sh && bash -n skills/teamsmith/tests/install-shape.sh && sha256sum skills/teamsmith/tests/install-shape.sh' \
 bash skills/teamsmith/scripts/team review P517 --dir /var/tmp/p517-merged-a371c16c.9GLrHK --branch a371c16cd8a910d83e4d299f617685d25cd25d7a
```

```text
✓ review checkout: /var/tmp/p517-merged-a371c16c.9GLrHK @ a371c16cd（分支 a371c16cd8a910d83e4d299f617685d25cd25d7a，干净）
✓ 门禁输出：docs/team/reviews/P517-verify.log（PASS，0s）
✓ 复验记录：docs/team/reviews/P517.md（PASS）
50c53a9799d4c0e8c9c28659a032410f037a620bffe5700915d1cdfa95cfaec4  skills/teamsmith/tests/install-shape.sh
review_rc=0；review.stderr 为 0 字节
```

三个命令以 `&&` 串联，出现 SHA-256 输出且返回 0 证明 `cmp` 和 `bash -n` 均通过；该值等于候选的脚本哈希。只做这一文件的字节和语法核对，未打包、未安装、未重跑 `flip`。本轮 `checkouts.log`、正式记录副本、stdout、stderr、rc 和 `SHA256SUMS` 保留在 `/var/tmp/v209-merged.qbJmzT/`，待 PM 收存。
