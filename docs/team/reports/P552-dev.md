# P552 · 精简安装包的四类指引

agent: dev · status: DELIVERED · time: 2026-12-17T06:11Z

branch: `task/P552-maintenance-package-alignment` · PR/MR: -

**四类指引及缺页反例已对齐，正式规格和变更稿的打包场景标题已同步，两项校验均通过。** 按 `df06bdec` 任务书 06:10 UTC 补充，`de5a3d0d` 同时将正式规格第 375 行与变更稿第 36 行改为 `The packed tarball carries the entry and the team guidance skills, and nothing of the ledger`。两份正文仍明确要求四份指引。历史定稿未改。

## 交付与依据

`38822ffb` 只改 `openspec/changes/separate-maintenance-tests/specs/init-skill/spec.md` 的 CLI 打包要求，新增 3 行、删除 2 行。本报告单独提交。

- 按 D300、D301、A28 和 `design.md` 第 4 节，对照正式规格第 364–391 行，把要求正文和实包文件清单里的两份指引改为四份。按第 125、283 行确认四项是 `teamsmith`、`teamsmith-init`、`teamsmith-worker`、`teamsmith-config`，不把独立的 `handover` 算入四项。
- 补回正式规格第 381 行的反例，明确缺 `skills/teamsmith-worker/SKILL.md` 或 `skills/teamsmith-config/SKILL.md` 时分别报告缺失路径，即使打包源码本身已漏掉该文件。
- 保留 P544/V226 已审稿 `a4716322` 的取证方式：清单与私有安装使用同一实包，不改回预演；声明少 `bin/` 与实际包或私有清单少 `bin/team.mjs` 分判。单一入口、参数与退出状态转交、npm 命令、安装脚本、起始标签清单和 `docs/team/`、`.pi/`、`openspec/`、`node_modules/` 排除项未变。清理入口和多带测试的反例仍在原新增要求中。

## 同步标题后的实际核对

```text
$ git diff --check
（无输出）
$ git diff -U0 38822ffb -- openspec
（只有变更稿 @@ -36 +36 @@ 和正式规格 @@ -375 +375 @@ 两处标题，正文未变）
$ git diff -U0 498bedd0 -- openspec/specs/init-skill/spec.md
@@ -375 +375 @@ any subcommand.
-#### Scenario: The packed tarball carries the entry and the two skills, and nothing of the ledger
+#### Scenario: The packed tarball carries the entry and the team guidance skills, and nothing of the ledger
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate separate-maintenance-tests --type change --strict --no-interactive
Change 'separate-maintenance-tests' is valid
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate init-skill --type spec --no-interactive
Specification 'init-skill' is valid
⚠ [WARNING] requirements[15]: Requirement text is very long (>500 characters). Move examples and edge cases into scenarios, or split it into separate requirements that each state one behavior.
```

上述各命令退出 0。正式规格按 D226 普通校验，共 15 条既有正文长度警告，索引 0–2、4–15；未为消除警告改写正文。

## 首次单改标题的失败记录

当时正式规格仍写 `the two skills`。只在变更里改名，OpenSpec 认定删除了原场景并新增了另一场景，退出 1。`b3d4959e` 记录这一阻塞；随后按补充授权两边一起修改，未新增重复场景。

```text
$ git diff 498bedd0 HEAD -- openspec/specs/init-skill/spec.md
$ git diff a4716322 HEAD -- openspec/changes/separate-maintenance-tests
（编辑前均无输出）
$ git diff --check
（改标题版无输出，退出 0）
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate separate-maintenance-tests --type change --strict --no-interactive
Change 'separate-maintenance-tests' has issues
✗ [ERROR] init-skill/spec.md: MODIFIED "The CLI ships as one npm bin entry and the package carries what it runs" omits scenario(s) the current spec still has: "The packed tarball carries the entry and the two skills, and nothing of the ledger". The modified block has 2 scenarios; the current spec has 2 scenarios. It adds 1 scenario not in the current spec: "The packed tarball carries the entry and all four team-guidance skills, and nothing of the ledger". Copy the omitted scenarios into the MODIFIED block (a MODIFIED requirement replaces the whole block, so archive refuses to drop them).
（退出 1）
$ git diff --check && OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate separate-maintenance-tests --type change --strict --no-interactive
Change 'separate-maintenance-tests' is valid
（仅恢复历史标题后，退出 0）
```

结论仅限方案正文与单项校验，待非作者复核，不代表安装或产品通过。按 P552 限制未运行 ledger-ban、全仓校验、行为测试、打包安装、清理、模型、容器、team review 或使用共享锁；无产品修复翻转。未修改其它要求、P551、产品或已审记录，未推送或合并。
