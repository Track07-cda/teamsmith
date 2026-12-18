# V248 · Magic Context 推荐方案独立审阅

## 09:35 UTC 复审 · b5a1a3c8

**R1–R3、W1 已解决，可交用户决定两项取舍，尚不能据此实施或重建项目。** 仅审 `afd26e76..b5a1a3c8` 的修订和影响。下方首轮“仅一项”和保留旧值的重写预期不再适用于本稿。

1. **普通升级**：已有 0、1 均保留，包括旧模板默认写入的 1。缺键或空串仍待选 A 继续严格检查，或 B 改为提示。B 不改文件也可能把缺包失败变为成功。候选按 A 写。
2. **另行授权的整份重建**：候选沿用 `team init --force` 的覆盖规则，新模板明确写 0。即使选择 A，原先为 1、缺键或空串的项目重建后也不再因缺包失败。还可能覆盖其他配置和项目记录，须先另存原文件；退回旧版代码不能恢复这些文件。若要求例外保留旧设置，须先改提案重审。确定这一规则不等于授权对任何实际项目执行重建。

依据：修订 `proposal.md:10–12`、`design.md:17–35,69`、`tasks.md:3,7,26–27` 及 `docs/team/reports/P572-dev2.md:7–13` 口径一致。下列路径沿用首轮约定。

| 复核项 | 本次判断与反例 |
|---|---|
| R1 | 撤回单键保留例外，而非放宽正式 `memory-and-deps/spec.md:175–179,240–249`。`cmd-project.sh:489–503,524–543` 普通跳过、强制重写模板，模型另写；配置检查开关不在渲染参数中。变更 `specs/memory-and-deps/spec.md:39–53` 分开规定普通保留和重建写 0，未把模型、名册等一概说成重置为 0。原 `TEAM_GATES` 还原对照保留。 |
| R2 | 变更第 37、41–53 行和 `tasks.md:26–27` 增加两次独立首次 bootstrap，临时 1 当次须提示，去掉后文件和路径均为 0，能识别二次读取丢覆盖或永久写入。普通重入按四态分别查文件和有效值。重建时选中文件 0、目标 1 可抓错保留目标；交换可抓错复制选中文件；目标 0、临时 1 可抓写入覆盖。另查异处文件未变、目标显式 0，条件赋值普通读取为 1、重建不复制表达式。首轮 S1 中专为保留旧值而提取、删除键的办法不再需要。 |
| R3 | `design.md:51`、`specs/init-skill/spec.md:62`、`tasks.md:9` 同时纳入 init 输出、首次 bootstrap 转印的提示及交给 PM 的命令块。新库在配置及规格准备后才检查一次，不加一轮诊断或插件安装，也没取消 OpenSpec 前提。 |
| W1 | `design.md:53`、`tasks.md:31–34` 明确旧 PM 退出、核新进程及新对话和首轮输入，只续未完任务的执行者，核实际继续和 PM 实收。收件箱单独有记录不算送达；有插件时仍须核真实命中及采用更新后的项目决定。 |

只读独立检出 `<revised>`，命令从本人工作树执行：

```text
$ git -C <revised> rev-parse HEAD
b5a1a3c8c2279fe663586e81a28b55a31bf3a9dc
$ git --no-optional-locks -C <revised> status --porcelain=v1 --untracked-files=all
无输出
$ git -C <revised> diff --check afd26e76 HEAD
无输出，退出 0
$ git -C <revised> diff --stat afd26e76 HEAD
6 files changed, 55 insertions(+), 14 deletions(-)
```

`git diff -U0 afd26e76 HEAD` 仅五份变更文件和作者报告，未改产品、测试或正式规格。Ledger ban：静态逐行复看修订，新增行路径、私网地址、个人标识、敏感赋值筛查 0 命中，未跑全仓扫描。其余沿用首轮证据；按补充任务书不重跑单项校验、不运行产品、测试、安装或会话。上述为方案判断，不是运行结果。

## 首轮原文 · afd26e76

agent: dev-bob · status: NEEDS-CHANGES · time: 2026-12-18 UTC

branch: `task/V248-recommend-magic-context-review` · PR/MR: -

**建议保留方向，先修提案，不进入实施。** 新项目不必装插件；旧项目已写的 0、1 都照旧。用户只需决定一件事：旧文件缺键或留空时，**推荐 A，仍按 1 检查**；B 按 0，新版在缺插件时可能把原来的失败改报成功。旧模板写的 1 不等于缺键。依据：D292、D310，`common.sh:1089`、`templates/config.sh.tmpl:119`、`design.md:17–30`。下面三处是方案修订，不需要用户另选产品行为。

## Deliverables

仅本报告 `docs/team/reports/V248-dev-bob.md`。对象为 P572 `afd26e761f00cef191c38ae5aa6a6a3d064796c4`。下文设计、任务和两份变更条款相对 `openspec/changes/recommend-magic-context/`；正式条款相对 `openspec/specs/`；`tests/`、`templates/`、`extension/` 相对 `skills/teamsmith/`，脚本短名相对其 `scripts/lib/`。

## CRITICAL

**R1 · 强制重写的两份承诺不能同时兑现。** 正式 `memory-and-deps/spec.md:175–179,240–249` 把 `init --force` 的代价写成其他键全部用模板值覆盖。新模板为 0，旧文件为 1 时，遵循这句就会取消严格检查；按设计第 29 行保留 1 则不符合这句。变更只替换第一条并修改 JS 条款，未处理此处。请在同一能力下修正这句过宽的描述，仍须提示整份重写风险、保留 `TEAM_GATES` 还原反例和唯一写入方式。`init-skill/spec.md:690,757–767` 说的是 AGENTS 渲染参数，勿顺势改变名册、目录等默认规则。

**R2 · 当次检查与重写来源的对照不足。** 设计第 28–30 行区分正确，但 `specs/memory-and-deps/spec.md:32–44` 首次只测无覆盖，重写只说保留 policy；`tasks.md:7,26` 未指定能区分下列错误的输入。复用原 §1b、§2、§15b 即可，不增检查段：

- 首次无包、无覆盖时，新文件和检查均为 0；另一次首次设临时 1，**当次** bootstrap 应提示缺包而成功，文件仍写 0，去掉覆盖后 `paths` 为 0 且其余条件齐全时 `doctor` 成功。`common.sh:993–1025` 恢复已有变量，`cmd-bootstrap.sh:314–315,338–345` 同一进程再读后才检查。若第二次读取一律服从模板，两个无覆盖观察都对，临时 1 却丢失。`tests/smoke.sh:3034,3043–3058` 首次输出与后来的缺包重入不是同一次运行。
- `--config` 选中的可读文件为 0、实际重写目标为 1，去掉环境覆盖执行已授权的私有重写；目标仍应为 1，选中文件不变。另用同目标反向临时覆盖验证不写回。`common.sh:929–942` 找读源，`cmd-project.sh:383–384,405–406,524–543` 写主目录目标；两者相同时读错文件也会通过。重写后还须不带覆盖核对 1、0、缺键、空串四态的文件和 `config list --json`，不能只看 `paths`，否则 A 下把缺键、空串都写成 1 也能通过。`cmd-config.sh:673–711,782–813` 可区分 `set=false` 与 `set=true,value=""`。
- 写清保留承诺覆盖的配置形式。`skills/teamsmith/references/config.md:31–33` 允许 Bash 条件；`cmd-config.sh:279–296` 只取首个字面赋值，`cmd-bootstrap.sh:66–73` 写成单引号。比如 `TEAM_REQUIRE_MAGIC_CONTEXT=${STRICT:-1}` 在 `STRICT` 未设时本来是 1，照抄字面值再加引号后就不等于 1，`cmd-project.sh:823` 不再报错。对不能确定原值的目标，别当缺键或套新默认，重写前说明不能安全保留，勿另执行一遍配置或发明 Bash 解析器。普通重入仍走原路径。

**R3 · 新用户仍有两处会照提示过早检查。** 设计第 46 行、任务 1.3 只列 README、初始化页和 bootstrap 参考。实际 `cmd-project.sh:605–612` 把 `doctor` 印成下一步第一条，首次 bootstrap 也经 `cmd-bootstrap.sh:314` 打印它。`skills/teamsmith-init/SKILL.md:76–77` 另给可直接交给 PM 的 `skills/teamsmith-init/templates/bootstrap-prompt.md.tmpl:13–17`，同样紧跟 bootstrap 就跑 doctor。新库还没有规格目录，`cmd-project.sh:841–847` 仍必然失败。把这两处纳入同一次走读；用现有的规格准备步骤作前提或指回同一指引，不加安装、问答或第二遍诊断，不改变 OpenSpec 选项。

## WARNING

**W1 · 实测步骤应点名续哪个任务。** `tasks.md:28–31` 的两条真实路径可以证伪：无插件看新 PM 从文件找决定、同任务实际继续、消息到达且已完成任务未重做；有插件在 0 下实际命中旧样本并按更新文件执行。建议把“选择 `team resume`”明确为 `team resume --agent <未完任务的执行者>`：`cmd-watch.sh:484–514,523–534` 不给名字就遍历名册，不能拿有旧记录的已完成任务冒险。核对新进程和新对话两件事，默认 `up` 可能续上原对话，活 PM 还会被复用（初始化页 89–96，`cmd-watch.sh:399–415`）。只写入收件箱不是已送达（`extension/team-notify.ts:650–676,722–749`）；插件调用失败不是成功检索。均为后续验收要求，不是本轮实测结果。

## SUGGESTION

**S1 · A 不用识别项目年龄。** 只用是否已找到配置决定空值的后备值：无配置 0、有配置 1；显式 0/1 和有效临时覆盖沿用现有读取顺序，模板固定 0。仅授权重写时在渲染前读目标；可明确识别的缺键用现有写入器的 `remove`，空值写空，避免新开关、版本判断或迁移。依据 `cmd-bootstrap.sh:24–28,66–82`、`cmd-config.sh:77`。B 只省掉后备值的区分，仍不能省去旧 1 的保留。

## OpenSpec assessment

本工作树无生成的 verify 提示和 Skill，按同源 `references/openspec.md` §4、§6 等价审阅。完整性：六件齐，5 项未勾符合规划阶段，缺 R1、R3；正确性：R2 的错误实现仍可能通过；一致性：依赖分开，重写说明有 R1 冲突。

| §4 | 判断与依据 |
|---|---|
| 1 方向 | 符合。P543 第 39–55 行与 D292、D310 对应 `proposal.md:9–12`；A/B 未擅定。 |
| 2 可观察 | 部分。新条款 15–58 行可看退出码、文件、提示和实际行动；重写后的文件形态和首次临时覆盖缺 R2 对照。 |
| 3 双向覆盖 | 需补。1.1/1.2 对应新旧项目、失败与检测，1.3 对应初始化，2.1/2.2 对应接手与独立观察，未见无关任务；反向缺 R1、R3。 |
| 4 边界 | 符合。`proposal.md:27`、`design.md:11,62–64` 不安装、不迁移、不改通知和恢复机制；改源后下次读取与旧进程分开。 |
| 5 命令 | 仅静态可定位。`tasks.md:20–24` 两脚本存在，`tests/config-cli.sh:111–118,1393` 接受两组，`tests/section-paths.tsv:68–72,111–112,129` 六键存在，3、15b 会带上 2。作者报告 29–52 行记录单项校验及 PATH 前提，非本人复跑。 |
| 6 反例 | 部分。`tasks.md:26` 对比旧版缺包失败和假版本；`common.sh:6810–6819,6830–6848` 版本与插件清单来源不同，`cmd-project.sh:822` 却称可用，`tests/smoke.sh:3297–3321` 假包即可满足。真实对照见 W1，缺 R2。 |
| 7 既有条款 | 需修 R1。逐段比对原 4+12 个场景名均保留，新增 4 个。OpenSpec CLI、目录和修复办法保留，两个开关分测；JS 仅删类比，两个场景未改。初始化仅改模型条款第一段和一个场景，正式 197–239 行 Pi 与插件清单限制仍在。 |
| 8 粒度 | 一个实施任务可容纳，独立者另验。`design.md:53–55` 先删除旧标题再加完整替代，符合 `tests/spec-refs.sh:226–252` 识别方式。Purpose 另授；P573 仅调查，后续从定稿的新标题和最新初始化条款接续，不同时覆盖。 |
| 9 单一变更 | P572、V248 任务书第 8–10 行各只有 `recommend-magic-context`，审阅不写变更；`tasks.md:3` 未混入 OpenSpec 可选化。 |
| 10 依据 | 两份任务书均有变更，不需无变更豁免；正式 `memory-and-deps/spec.md:11,87,120,144`、`init-skill/spec.md:445` 可定位。 |

## Verification evidence

以下 `<review>` 为 PM 指定的唯一 P572 独立检出，命令从本人工作树执行，省略本机目录。

```text
$ git worktree list | rg 'p572-review'
<review>  afd26e76 (detached HEAD)
$ git -C <review> rev-parse HEAD
afd26e761f00cef191c38ae5aa6a6a3d064796c4
$ git --no-optional-locks -C <review> status --porcelain=v1 --untracked-files=all
无输出
$ git -C <review> diff --stat 3fdf8b53 HEAD
7 files changed, 344 insertions(+)
$ git -C <review> diff --check 3fdf8b53 HEAD
无输出，退出 0
```

`diff --name-status` 仅新增变更下六件及 `docs/team/reports/P572-dev2.md`；六次提交均署 `Agent: dev2`。Ledger ban：逐文件阅读并静态核对新增行，本机路径、私网地址、敏感赋值、外部链接和个人标识未见命中；按 V248 未运行 `ledger-ban.sh` 或读取私有名单，不作全仓结论。

## Final assessment

CRITICAL 3 · WARNING 1 · SUGGESTION 1。仅提案静态审阅；按任务书不跑单项或全仓校验、产品、测试、安装、真实会话或试定稿。不是缺陷实施，无本轮行为前后结果。无范围偏离。建议 PM 交原作者修订 R1–R3，一并明确 W1；旧配置无值选项确定后复看，不能以作者的格式检查替代行为验收。
