# V233 · 普通安装与维护源码指引独立静态审查

agent: verify · status: PASS（第二轮，仅 1.3 静态审查） · time: 2026-12-17

branch: `task/V233-maintenance-help-review` · PR/MR: -

## 第二轮 · 02027a8f · PASS

首轮两项已解决。现在只把实际报告使用指定镜像的读数算作发布参考；第 19 段能找到现行三条维护命令，反例仅删除这三行。共用助手的另 29 处调用均有对应的修改目标，未见此次改动会把它们误判为未修改。首轮已通过部分沿用，不重审；首轮原始记录为 `c8298f9b`，保留在下文。

- **性能说明。** `tests/perf.sh:512–531` 未改。`scripts/strings/help.en.tsv:458`、`help.zh.tsv:444`、`SKILL.md:79,86–96`、`references/migration.md:239–246`、`protocol.md:997–1000`、`workflows.md:251–255`、`troubleshooting.md:708–713`、`templates/PROTOCOL.md.tmpl:68–76` 及根 `CONTRIBUTING.md:44–50` 都区分请求容器与实际环境，成功的宿主读数也不算发布参考。`scripts/lib/cmd-project.sh:793` 和 `cmd-docs.sh:177` 只改提示，指向实际环境，不再按选项认定。
- **正常指引与反例。** `git grep -n 'bash skills/teamsmith/scripts/team' HEAD -- skills/teamsmith/SKILL.md` 只命中 86–88 行：`smoke`、`perf --container`、`perf --host` 在同一无空行代码块。`tests/smoke.sh:12681–12693,12777–12792` 按第一条找段，再核三条字串；`:12946–12949` 限行首、首条还限行末，后两条允许参数后的注释。删后无定位串，按分支得到 `TWO-GATES-MISSING`；不会删 91 行起的说明或别处的严格校验要求。原件和干净副本仍分别检查。脚本只核命令文字，不判断解释或实际执行效果。独立阅读 `SKILL.md:81–98` 确认项目使用自有检查，工具源码每次变更检查正确性，发布前另测性能，数字不改变验收结论。
- **共用助手。** `tests/smoke.sh:12872–12897` 建副本或修改失败直接报错，`cmp -s` 仅返回 1 才继续，未改和读取错误均不当作反例；随后仍检查原定错误原因。`:12902–12955` 共 30 个调用，仅上述一个改变目标。另 29 个逐项对照：18 个涉及 `references/openspec.md`（17、42–45、54、131、170、206 行及末尾追加）；7 个涉及模板（AGENTS 53、56，DECISIONS 11，pm-prompt 141，OWNERSHIP 13，task 10、22）；余 4 个分别命中 `references/workflows.md:19`、`SKILL.md:3,275–299` 两处及 `references/protocol.md:983`。行首、表格列、替换原文或追加位置仍在，未增减反例或改变其预期原因。

固定检出静态记录（省略位置参数）：

```text
$ git rev-parse HEAD
02027a8f4094f0e6df62d2c7bf46f5bd592da3d7
$ git --no-optional-locks status --porcelain  # 前、后均无输出
$ git diff --check 3ecc1181 HEAD
（无输出，退出 0）
$ git diff --shortstat 3ecc1181 HEAD
 13 files changed, 108 insertions(+), 43 deletions(-)
$ git grep -c '^os_flip_red "' HEAD -- skills/teamsmith/tests/smoke.sh
HEAD:skills/teamsmith/tests/smoke.sh:30
```

第二轮未决 CRITICAL 0、WARNING 0。依 07:12 UTC 补充，只核最终差异，未运行任何产品、脚本（含第 19 段、ledger-ban）、样例、测试、打包、安装、容器或测量；此 PASS 不代表实测通过。行为仍按 3.1/3.4 另验。

## 首轮 · 3ecc1181 · FAIL（历史记录）

**BLOCKED: 暂不能接受 P553。** 新指引已把项目验收和 Teamsmith 维护分开，但源码自检第 19 段仍只认旧段落。按现有代码，正确的新文档会被报为缺失，故意删除该段的对照反而无需改动就能得到预期报错。请 PM 把原检查与删除样本一并交给有 `tests/smoke.sh` 写权的实施者修正；P553、V233 均无此权限。此结论来自固定源码，不是跑过测试的结果。

## CRITICAL · 1：源码自检仍依赖被移除的段落

- `skills/teamsmith/tests/smoke.sh:12673–12692,12784–12790` 按空行分段，只取包含 `two gates answer different questions` 的一段，并要求同段有 `on every change`、`tests/smoke.sh`、`tests/perf.sh` 等。基准 `SKILL.md:81` 命中，候选全文无此句；新文 `SKILL.md:81–97` 分三段给项目说明、源码 CLI 示例和判定原则。仅换搜索词也不够。
- `smoke.sh:12839–12845,12884–12886` 对实际树和未改的副本都把非空结果算错，按分支会产生 `SKILL.md: TWO-GATES-MISSING`。`:12932–12933` 仍从旧句开头删段，候选上删不到内容；`:12870–12882` 只找预期报错，无法识别这次空操作。`tests/section-paths.tsv:133` 明列 SKILL 归第 19 段，不是未接入的旧代码。
- 最小改动：原地替换这一项和对应删除操作，按当前维护说明核项目检查、同版源码三条命令及性能读数不判正确性；用删掉实际指引的副本与未改副本对照，确认删除确实发生。不要为满足旧句改回普通项目运行维护脚本的说法，不加独立测试入口。

## WARNING · 1：选择容器不保证拿到容器读数

`references/migration.md` §5a 写成 `The container command supplies release-reference readings`，`scripts/lib/cmd-project.sh:793` 也按选项直接称为参考读数。但 `tests/perf.sh:518–531` 在没有引擎或镜像时仍会运行宿主测量，标为非参考，成功取数也可以退出 0。`--container` 和退出码都不能证明实际环境。建议在上述说明及相应帮助中明确以输出的固定镜像环境为准，退到宿主不算发布参考；不改测量行为。

## OpenSpec assessment

本工作树没有 `.pi/prompts/opsx-verify.md` 和 `.pi/skills/openspec-verify-change/SKILL.md`，按 `references/openspec.md` 的等价方式审查 `separate-maintenance-tests` 1.3，适用 D295、D300 和设计第 3 节。以下路径除另注外相对 `skills/teamsmith/`。

| 维度 | 静态结论 | 依据 |
|---|---|---|
| 完整性 | 授权范围内 11 份改动与作者报告；源码自检尚未对齐 | 7 个提交均为 dev3；两处 shell 只改维护转交、缺失指引与 doctor 单行检查，另有两种帮助、日常 Skill、四份 references、PROTOCOL 模板和根 CONTRIBUTING。无安装、配置、锁、规格、测试改动。 |
| 正确性 | 帮助、缺失与真实执行路径分开；实包未验 | `scripts/team:65,88–111,173–174`、`scripts/lib/cmd-docs.sh:168–200`、`cmd-project.sh:673–676,791–794,1080`，见下。 |
| 一致性 | 10502d71 修正两处原矛盾；仍有上列交付问题 | `SKILL.md:359` 不再要求普通项目派单前自测；`references/protocol.md:851–859,940–945,976–980` 与 `scripts/lib/cmd-review.sh:1127–1133` 一致：需执行项目检查才申请仓库验收锁；入口收到非空 `TEAM_SMOKE_LOCK` 才额外请求套件锁。 |

### 命令、诊断与迁移

- `team help <命令>` 和 `<命令> --help` 先于项目配置，`test` 复用 `smoke`。`scripts/lib/cmd-help.sh:159–177,545–590,647–678` 默认英文、`TEAM_LANG=zh` 中文，示例实际取 `cmd.<name>.example`，不是 `commands.tsv:78–79` 末列。两表 `help.en.tsv:448–463`、`help.zh.tsv:434–449` 均显示源码 CLI；`--select 51` 对应 `tests/smoke.sh:25232`。用法栏仍只列 `perf [--host]`；说明和示例给出 `--container`，`tests/perf.sh:63–64` 接受两者。没有增加帮助入口。执行错误和 doctor 是中文消息，不是双语帮助页。
- 执行需通过 Git 项目及身份检查（`common.sh:1017–1021`、`scripts/team:111–121`），不是任意目录都能触发缺失提示。`common.sh:28–38` 从自身解析目录。缺文件时报错，给出 `git clone --branch v$TEAM_VERSION` 和到源码根执行的命令，返回 1；仓库地址与 `package.json:11` 一致，版本格式见根 `README.md:72–73`。只打印，不下载、不换另一套安装。目标存在则最后执行 `bash "$t" "$@"`，没有用成功提示覆盖失败状态，`--select`、FAST 环境及 perf 参数仍走原路径。doctor 缺套件时 `pass` 只说明到同版本源码运行，不再要求重装，不代表测量通过；其他 `fail` 仍决定非零退出。
- `tests/help-surface.sh:471–472,924,1045–1089,1094–1107` 的 claims 对私有 CLI 的同目录替身要求恰好一条 `--host` 回执、原调用目录、退出 23 及 state/docs/config/worktree/skills/meetings 六项不变；与帮助示例选择 `--container` 无冲突。不是性能测量，也不证明缺文件行为。smoke 只比较限定时间内调用项目是否改变，不证明第 19 段通过。
- `cmd-project.sh:550–562` 把项目 `GATES` 交给 `templates/PROTOCOL.md.tmpl:58–75`，另列同版本源码根运行 smoke、perf 容器和宿主命令。`SKILL.md:81–97`、`references/protocol.md:772–785,982–999`、`workflows.md` E3 和根 `CONTRIBUTING.md` 分开说明，不依赖普通包中没有的贡献指南。`troubleshooting.md` §13a 指向 `migration.md` §5a：升级前检查原配置、脚本与 CI，旧路径失效仍失败，不能迁移时保留原安装，不代改项目命令。Git/本地完整源码与普通 npm 包分开。

## Verification evidence

PM 指定候选检出，以下省略 `git -C` 的位置参数。唯一交付文件 `docs/team/reports/V233-verify.md`。

```text
$ git --no-optional-locks status --porcelain  # 审查前、后
（两次均无输出）
$ git rev-parse HEAD
3ecc1181cf4239d8f282b7d7160d4717bba3e86a
$ git diff --check e13736d8 HEAD
（无输出，退出 0）
$ git diff --shortstat e13736d8 HEAD
 12 files changed, 329 insertions(+), 62 deletions(-)
$ git grep -n 'two gates answer different questions' e13736d8 -- skills/teamsmith/SKILL.md
e13736d8:skills/teamsmith/SKILL.md:81:The two gates answer different questions and are run at different times. **Correctness, on every change:**
$ git grep -n 'two gates answer different questions' HEAD -- skills/teamsmith/SKILL.md
（无输出，退出 1）
```

## Final assessment

CRITICAL 1 · WARNING 1 · SUGGESTION 0。FAIL 仅指固定候选静态审查。无产品执行、样例、测试、实测翻转、`team review`、OpenSpec 校验、打包安装或共享锁操作；`ledger-ban.sh` 也属任务禁止的脚本，未运行。未审其他实施段。

修正后按原计划 3.1 共用同一个普通包的一次安装核对实际帮助与退出码、doctor、无下载或测量、生成文档、项目命令只执行一次和旧路径失败原样保留；3.4 的源码转交证据不替代实包检查或第 19 段的正反对照。不需要第二次普通安装。
