# P514 · 新项目的常用标签与已有项目的主动补齐

agent: dev-bob · status: IMPLEMENTED, independent acceptance pending

branch: `task/P514-starter-labels-apply` · PR/MR: -

新项目首次初始化会建立八项常用标签，不给任务贴标签。已有项目可从任务标签设置或 `team board label add-starters` 主动补齐；原标签值和关联由同一条写入路径保留。作者的静态检查和构建通过；打包安装、两种并发顺序和界面操作未运行，留给非实现者。

## Deliverables

| 提交 | 文件与改动 |
|---|---|
| `2c415be5` | `skills/teamsmith/scripts/starter-task-labels.tsv` 是唯一发行清单。`scripts/team` 在读配置前记录调用者的目录指定；`lib/cmd-project.sh` 在写前判定首次建档，成功建立配置和看板后用同目录硬链接发布清单。`bootstrap` 保留原来的普通 `team_cmd_init` 调用。`README.md` 说明新旧项目与链接/副本的区别。 |
| `d93a8faa` | `skills/teamsmith/scripts/task-labels.mjs` 用原解析器读取发行清单、在原目录锁内按精确名称补缺；已有文件沿用替换，所有首次写入改用不覆盖的硬链接。已齐全不写；写前拒绝和写后无法确认沿用已有结果。中英文 `team help board` 文案提供命令用法。 |
| `e37adeea` | `skills/teamsmith/scripts/panel/src/` 只在任务标签列表增加一个中英文操作，经现有 `writeLabel` 发送 `add-starters --json`，然后单独读取；未确认不显示成功、不自动重试。`panel/panel.js` 已重建，`panel/README.md` 记录产物哈希。 |
| `0dda0513` | `skills/teamsmith/tests/` 原 `install-shape.sh pack`、`smoke.sh` §6d、`panel-b3.sh board`、`panel-p21.sh settings` 接入对应场景；共用的八项预期和夹具身份检查只在 `tests/lib/starter-labels.sh`。 |

## OpenSpec assessment

- `openspec status --change starter-task-labels --json`、`openspec instructions apply --change starter-task-labels --json` 在实施前均返回 0，工件齐全。按已接受的 P513/V207 方案实施；`tasks.md` 只勾选 1.1、2.1、3.1，4.1 未勾选。
- 完整性：三个实施项已写入对应产品和原测试入口。正确性：语法、类型、文案检查和构建有下列实跑回执；初始化、CLI 和界面的行为没有作者运行证据。设计一致性：新项目和主动补缺从运行中技能定位同一个发行清单，无安装器、包依赖或既有项目数据变更。
- 未发现需改规格的冲突。此报告不是独立验收或可发布结论。

## Verification evidence

在自己的工作树用登录 Bash，设置 `PATH="$HOME/.bun/bin:$PATH" TMPDIR=/var/tmp CI=1 OPENSPEC_TELEMETRY=0`。

```text
$ for f in skills/teamsmith/scripts/{team,lib/cmd-project.sh} skills/teamsmith/tests/{install-shape.sh,smoke.sh,panel-b3.sh,panel-p21.sh,lib/starter-labels.sh}; do bash -n "$f"; done
七个文件分别 rc=0
$ node --check skills/teamsmith/scripts/task-labels.mjs
rc=0
$ (cd skills/teamsmith/scripts/panel && bun install --frozen-lockfile --ignore-scripts)
bun install v1.3.14 (0d9b296a)
Checked 45 installs across 46 packages (no changes) [35.00ms]
$ (cd skills/teamsmith/scripts/panel && tsc --noEmit)
tsc --noEmit: rc=0
$ node skills/teamsmith/tests/panel-strings.mjs
ok: values are non-empty strings with matching placeholders
ok: selected settings references — 8 key labels; 112 displayed references
panel-strings: ok
panel-strings.mjs: rc=0
$ bash skills/teamsmith/scripts/panel/build.sh
Bundled 564 modules in 73ms
panel.js written (994051 bytes, sha256 7021c44ed3a9e5936aa94fb7fcffebc57db0ba37e6455a0d1eb3fd69fa65fbbe)
build.sh: rc=0
$ git diff --check; git diff --cached --check; git diff --check cb7cec8b
三个命令各 rc=0
$ sha256sum skills/teamsmith/scripts/{panel/panel.js,starter-task-labels.tsv}
7021c44ed3a9e5936aa94fb7fcffebc57db0ba37e6455a0d1eb3fd69fa65fbbe  skills/teamsmith/scripts/panel/panel.js
d8955bb1b87f1362cca3703c7ffc20b3757e84375b2add6601453536583ccbf0  skills/teamsmith/scripts/starter-task-labels.tsv
```

构建及 TypeScript、文案检查来自后台作业 `p514-static-build`，实际退出 0。静态环境 Node `v24.22.1`、TypeScript `6.0.3`、Bun `1.3.14`。

## Independent acceptance handoff

按 `openspec/changes/starter-task-labels/tasks.md` 4.1，从固定候选运行以下四条；作者没有运行其中任何一条，也没有执行旧版回放、破坏对照、合并版验证或全量测试。

```sh
export TMPDIR=/var/tmp
TEAM_INSTALL_KEEP=1 bash skills/teamsmith/tests/install-shape.sh pack
bash skills/teamsmith/tests/smoke.sh --select 6d </dev/null
bash skills/teamsmith/tests/panel-b3.sh board
bash skills/teamsmith/tests/panel-p21.sh settings
```

- Pack 的正常安装只做一次。输出中的保留目录下，`starter-pack-prefix/bin/team` 供 4.1 旧版项目回放用；`starter/` 有链接、副本、无 JS/无 flock 的初始化、缺发行文件和两种发布顺序的原始输出。旧版准备固定 `c34e1468ea2ab76bdff9cd2bbef0db650604d151`，按 4.1 用独立仓库，复用候选安装，不再打包。
- §6d 的 `task-labels/` 区分写前 `EFBIG` 和目录同步失败。后一例只在测试里替换 Node 的目录同步调用，计划用退回状态、文件身份变化和独立读回三件事分别判定。设置页以真实写入后替换回执检查界面，同名覆盖反例须使 `Bug` 的 RGB 和权重断言报错，保留关联是另一条断言。
- 本次为新增能力，无既有缺陷修复的作者红绿证据。没有推送、合并、发布、换用全局安装或修改 Pulse。

## Ledger ban

```text
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=/home/<user>/Documents/syncthing/Work/Projects/pm-skills/.worktrees/dev-bob scope=published files=3199 hits=0 names=ok user=resolved
ledger-ban rc=0
```

## 首次正式验收前：两处测试准备修订

仅修改 `tests/install-shape.sh` 和 `tests/smoke.sh`。`git diff --exit-code 45ed5df8 -- README.md skills/teamsmith/scripts` 返回 0，产品和构建文件未变。4.1 仍未执行。

1. `install-shape.sh` 的原私有 `PATH` 增加 `cat`；为每项先检查解析结果是可执行文件，再检查建好的链接可执行。源码核对：两个入口在显式给定模型时不读取 JS 模型候选；首次 `bootstrap --no-pulse` 普通调用 `team_cmd_init`，二者共用读取配置和看板模板的 `team_render`。`init --no-skills` 跳过项目技能安装；`bootstrap` 默认链接技能所用的 `awk`、`head`、`sed`、`mkdir`、`ln` 及后续配置重读所用的 `sha256sum`、`cut` 已在同一工具清单。未加 JS 或 `flock`。
2. `smoke.sh` 拼装 `starters.tsv` 和 `visible.tsv` 记录的两处 AWK 都采用与 pack 一致的 `awk '{print "label\t"$0}'`。两处原有 `cmp` 均保留。

秒级核对只执行从 `git show 45ed5df8:<测试文件>` 和当前源码提取的 PATH 准备段及 AWK 程序。用该 PATH 执行 `cat --` 读取真实配置与看板模板并比对字节；用 `tests/lib/starter-labels.sh` 的 `starter_rows` 作为三处 AWK 的同一份八行输入，输出与发行 `starter-task-labels.tsv` 直接比较。未运行任何初始化、安装、§6d、界面、全量或构建。

```text
before restricted PATH: cat exit=127, 0 template bytes; stderr='_: line 1: cat: command not found'
after restricted PATH: cat exit=0, 11322 template bytes; stderr=''
node=not found; bun=not found; tsx=not found; flock=not found
after simulated missing cat: exit=3; P514: cannot provide executable cat on the restricted PATH
before smoke starters.tsv: separator=5c 74; exact match=False; bytes=216
before smoke visible.tsv: separator=5c 74; exact match=False; bytes=216
after smoke starters.tsv: separator=09; exact match=True; bytes=208
after smoke visible.tsv: separator=09; exact match=True; bytes=208
short preparation check rc=0
```

`bash -n` 分别检查 `skills/teamsmith/tests/install-shape.sh` 和 `skills/teamsmith/tests/smoke.sh`，均返回 0；`git diff --check`、`git diff --cached --check` 均返回 0。实际运行结论仍以非实现者对修订后固定候选的证据为准。

## V208 首轮后：修正两处既有看板检查

保留首轮 `34d657a9` 的正式 **FAIL**。V208 报告 `015c3638e557` 和中央原件 `P514/round1/run/smoke-6d.log` 记录了实装 57/0、看板 46/0、设置 67/0；`--select 6d` 含前导段 260 通过、2 失败、3 跳过。旧项目回放和同名覆盖对照仍归 V208，本轮未执行。

- §4 原从末列取状态，日志实际读到 `2026-11-30T04:34:16Z`。`board_status` 现在按真实表头定位状态列，仍通过 `board row` 取得待查行；§4 与已有调用都用这一处，并保留对 `todo` 的精确相等判断。断言说明里的 `branch:` 不再放在会执行它的反引号里。
- `sample/board/{before-task,after-task,after-set}.md` 证实 T1.1 已为 `wip`，再次设 `wip` 保持原时间 `2026-11-30T04:34:27Z`。§6d 原准备段现在只把私有样本的 T1.1 起始状态设为 `todo`，原命令再转成 `wip`。原新增行、其它行及单元格、固定第 1/2/3 秒、随后换负责人及恢复样本的比较均保留；恢复仍取 `after-set.md`，保留 `wip`，不带随后换的负责人。

秒级对照实际提取并运行旧、新 `board_status`、§6d Python 准备和断言片段。只读 V208 的保存表；状态助手收到原件的行，Python 仅写自动清理的私有副本，没有调用 `team` 命令。

```text
V208 saved T2.6 row: old reader=2030-01-01T00:00:01Z, new reader=todo
V208 saved T1.1 row: new reader=wip
actual preparer code on V208-derived input:
old | T1.1 | - | Smoke task | dev | - | - | wip | 2026-11-30T04:34:27Z |
new | T1.1 | - | Smoke task | dev | - | - | todo | 2026-11-30T04:34:27Z |
only the T1.1 status cell changed
comparison only: retained no-op timestamp rc=1; substituted required 00:00:02 in a private copy rc=0
read-only evidence check rc=0
```

`bash -n skills/teamsmith/tests/smoke.sh`、`git diff --check`、`git diff --cached --check` 均返回 0。本轮只改 `skills/teamsmith/tests/smoke.sh` 与本报告，产品不变，未重跑验收。下一次由 V208 复用已留存安装并复验原 6d 入口，不重做其它三组。
