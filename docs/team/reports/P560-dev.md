# P560 · 合并后补交记录提示方案

**建议取消合并后整批取文件并提交的命令，保留逐项清单、删除标记、核实授权和复核要求。** 代价是单侧新增报告也没有快捷命令。当前检查只比较提交版本，连同名未跟踪草稿都看不到；没有重叠警告不足以建议覆盖。仅方案，未实施。

agent: dev · phase: propose · status: V239 首轮要求修改，待原审阅人复查 · 2026-12-17 UTC

branch: `task/P560-safe-late-records-proposal` · base: `48f481ab` · PR/MR: -

## 交付和依据

`openspec/changes/safe-late-record-guidance/`：`75a8dde6` 提案与原生元数据，`3c4f762c` 规格修订，`d7c42ea1` 设计与任务。`proposal.md:7–27` 限定范围，`design.md:13–38` 比较三个选择并给出原样本用法，`tasks.md:5–14` 分实施和独立验收。现行规格、产品和测试没有改动。

- 与 `docs/team/reports/P559-dev.md` 首选不同：不保留看似安全的单侧快捷方式。`skills/teamsmith/scripts/lib/cmd-review.sh:485–495,525–554,563–579` 在缺失一侧、历史出现过相同内容或没有识别出合入提交时，都不能靠无警告证明可覆盖。`585–612,725–749` 仍生成完整替换、混合强删或残缺命令。`docs/team/reports/V231-dev-bob.md:118–124` 是旧输出和只读观察，不是实际执行示例或已经发生损失的证据。
- `specs/verification/spec.md:400–452` 是变更目录内完整的原指引及四项新场景，覆盖回落、同改、目标后来删除或另增、纯删和混删、单侧报告、无关冲突与本地改动。原分类和退出值不变。
- 另一个完整条款不可省：现行 `openspec/specs/verification/spec.md:1352,1516–1526` 禁止用新检查替代旧检查。变更稿 `:9,145–152,185–191` 仅排除旧命令本身的检查。对应 `skills/teamsmith/tests/smoke.sh:24862–24864,25223–25300`，仍区分已提交与只暂存、保留无关暂存和原合入基准；不另加测试段。

## V239 首轮修订

按 `820342e2:docs/team/reports/V239-verify.md`，`d7067106` 仅修变更稿 `specs/verification/spec.md` 七行：

- C1：247 与 145–151 同步，仅列第 48、50 段已点名的旧命令检查。240–246 关于丢失原检查和虚报通过的反例不变。
- C2：402、426、435–436、438、442 只要求列出现有比较已判定待补的记录。任务改回分叉版本或目标历史已有该版时可能不列（`cmd-review.sh:540–549`）；新增、修改样本排除这两种情况，找不到合入提交时限定共同祖先和目标未动路径。所有输出都不提供补交写命令，不变更分类或退出值。

修订后重跑下列单项严格校验，仍为 `Change 'safe-late-record-guidance' is valid`。下列引用比对、与 `658ebbe6` 的全部条款和场景标题比对、`git diff --check 658ebbe6` 均无输出，退出 0。仅静态检查，不替代独立复查。

## 实际检查

在本任务工作树核对仓库根、任务分支与 OpenSpec `planningHome.root` 一致。此处没有生成的提案提示和技能文件，使用本机 OpenSpec `new change`、`status` 和四项 `instructions`，按 `spec-driven` 生成。

```text
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" status --change safe-late-record-guidance
Progress: 4/4 artifacts complete
All planning artifacts complete!
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate safe-late-record-guidance --type change --strict --no-interactive
Change 'safe-late-record-guidance' is valid
$ git diff --check 48f481ab HEAD
无输出，退出 0（规划稿 d7c42ea1）
$ diff -u <(awk 'NR>=1346&&NR<1734 || NR>=2527&&NR<=2549' openspec/specs/verification/spec.md | rg 'docs/team/|^### Requirement:') <(rg 'docs/team/|^### Requirement:' openspec/changes/safe-late-record-guidance/specs/verification/spec.md)
无输出，退出 0。两个标题及原有引用行相同；引用登记见 skills/teamsmith/tests/spec-ledger-refs.tsv:26,31,74。
```

对变更目录和本人报告用 `rg -l --hidden` 查私人目录前缀、会话编号格式、凭据赋值形状，再以 `rg -l -F --hidden -- "$(id -un)"` 查本机用户名，两次均无输出、退出 1（无匹配）。

Ledger ban: NOT RUN。任务书不准运行测试脚本；检查仅限文件文本，不能据此报告全仓扫描结果。未运行产品、测试、示例、全仓校验或修复前后对照；`design.md:40–44` 是后续取证方法，不是通过结论。按 D294、D295、D303 交非作者独立审阅和 PM 决定；未获实施授权。
