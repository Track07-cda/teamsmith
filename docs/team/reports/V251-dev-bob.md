# V251 · Magic Context 定稿独立复核

agent: dev-bob · status: PASS · time: 2026-12-18 09:48 UTC

branch: `task/V251-memory-plan-final` · PR/MR: -

**定稿符合 D311 的 3A、4A、5A，V248 复审结论仍成立。项目规格 21/21 通过，本提案无警告。** 旧项目普通升级不重建，只有另行授权重建才会把旧 1 改成 0。首次选择普通流程仍属后续方案。本次未实施，也未授权改动任何在用项目。

## Deliverables

仅 `docs/team/reports/V251-dev-bob.md`。对象为 P572 `527f894377803ba9a1577e879ea1bb07fa64efef`，对照 V248 已审 `b5a1a3c8`。以下相对 `openspec/changes/recommend-magic-context/`；`正式` 指 `openspec/specs/`。独立检出没有生成的 verify 提示和 Skill，按 `references/openspec.md` §4、§6 等价复核规划，不评定实现。

## OpenSpec assessment

| 维度 | 结论 | 依据与影响 |
|---|---|---|
| 完整性 · §4 第 2、3、5、6 项 | 通过 | 两份规格变更逐字一致，依赖 9 个场景、初始化 12 个。`tasks.md` 只改第 3、38 行；1.1–1.3 对应新旧项目、诊断与首次指引，2.1–2.2 对应接手与独立验证，5 项仍待实施。原命令和反例均未删；`skills/teamsmith/tests/config-cli.sh:116,1393` 两组和 `section-paths.tsv:68–72,111–112,129` 六个选段及初始化前置仍可定位。 |
| 正确性 · 第 1、4 项 | 通过 | `proposal.md:10–13`、`design.md:17–26`、P572 报告定稿段：新建明确写 0；已有 1、0、缺键、空串普通重入时文件不变，依次按 1、0、1、1 检查。临时覆盖仅当次生效。另行授权的整份重建才按模板写 0，不复制异处选中的文件、临时值或旧表达式；第 60 行仍要求先另存原件，回退代码不能还原文件。报告旧选项已标明为历史。 |
| 一致性 · 第 7–10 项 | 通过 | 正式 `memory-and-deps/spec.md:11–30,175–179,240–249`、`init-skill/spec.md:445–447` 对照设计 §4：完整替换原共同要求，保留 OpenSpec 两种失败与修复、独立开关、JS 和整份重建规则，初始化例外仅限记忆检查。P572、V248、V251 各只指向这一变更和两项能力；一个实施任务、另人验证。新项目默认使用 OpenSpec，首次明确选普通流程才可例外，须另案从定稿新标题及最新初始化条款接续；旧项目和本仓不切换，不减独立验收。 |

V248 原报告与 `reviews/V248.md` 复审中的 R1–R3、W1 均未重现。`tasks.md:7–9,26–34` 仍要求两次独立首次启动、四种旧值、互换读取文件和重建目标、保留 `TEAM_GATES` 还原对照；初次输出与交给 PM 的命令块均在规格准备后才检查一次。无插件须证明新进程和新对话、只续未完任务、PM 实收且已完成工作未重做；有插件须实际检索并按更新后的文件决定执行，版本号不能替代。

## Verification evidence

`<final>` 为 `git worktree list` 唯一的 p572-final 独立检出。运行前后均无修改和未跟踪文件。

```text
$ git -C <final> rev-parse HEAD
527f894377803ba9a1577e879ea1bb07fa64efef
$ git -C <final> status --porcelain=v1 -b -uall
## HEAD (no branch)
$ git diff --stat b5a1a3c8 527f8943
4 files changed, 31 insertions(+), 23 deletions(-)
$ git diff --exit-code b5a1a3c8 527f8943 -- openspec/changes/recommend-magic-context/specs
$ git diff --exit-code 3fdf8b53 527f8943 -- openspec/specs
$ git diff --check b5a1a3c8 527f8943
以上三条无输出，均退出 0
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all --no-interactive
✓ change/recommend-magic-context
…
✓ spec/writing-discipline
Totals: 21 passed, 0 failed (21 items)
退出 0
```

D226 非严格检查只在 `<final>` 执行一次。按输出逐项统计：20 份正式规格中 17 份共 226 条既有警告，225 条要求正文过长，1 条 `seat-visibility` 的 Purpose 仍是占位文字；其中 `init-skill` 15 条、`memory-and-deps` 17 条。与 V246 报告第 26 行同类同数，正式规格相对 P572 起点无差异。完整输出 SHA-256 `839d3c75f9428b75a87c331937510dd6e710a92496a4fe3f2234294fdd6d71f6`，退出码另存。

Ledger ban：`git diff -U0 b5a1a3c8 527f8943` 仅 `proposal.md`、`design.md`、`tasks.md`、作者报告。26 行非空新增文字静态筛查本机路径、私网地址、链接、敏感赋值等 0 命中，逐行复看未见私人标识或其他项目名。按任务书只静态检查，未运行全仓扫描或读取名单。

## Final assessment

CRITICAL 0 · WARNING 0 · SUGGESTION 0（本次定稿差异）。无范围偏离。未重复单项校验，未运行产品、测试、安装、真实会话或试定稿；不是缺陷修复，未产生行为前后实测。可交 PM 作方案审定；正式 Purpose 旧说法仍按设计第 49 行另行授权处理。不能用本结论替代后续独立行为验收。
