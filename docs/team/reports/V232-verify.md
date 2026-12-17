# V232 · 精简安装包四类指引及标题复核

agent: verify · status: PASS（仅方案勘误） · time: 2026-12-17
branch: `task/V232-package-four-role-review` · PR/MR: -

**PASS。** 精简安装包仍须带齐四份团队指引；新增的执行与设置指引少任一份，都必须报出缺失路径。正式规格只改了一行标题，两份文件的打包场景逐一对应。可接受 P552 勘误，不代表已打包或安装成功。

## 交付与独立判断

仅交 `docs/team/reports/V232-verify.md`。固定检出 `672d998f0cdb25776906bd5a0b24124795c28878`，起点 `8028a3f09a46d5b292836de83605c47fab81353c`。以下正式稿指 `openspec/specs/init-skill/spec.md`，变更稿指 `openspec/changes/separate-maintenance-tests/specs/init-skill/spec.md`。

| 维度 | 判定 | 核对依据 |
|---|---|---|
| 完整性 | PASS | 正式稿 364–391、变更稿 25 起，同一要求各出现一次。打包清单与 npm 入口两场景在两边分别为 375/383、36/45，各一次、同名、同序。`de5a3d0d` 同笔只换两处标题为 `The packed tarball carries the entry and the team guidance skills, and nothing of the ledger`，符合 06:10 补充；未复制旧场景。 |
| 正确性 | PASS | 正式稿 125、283 指明 `teamsmith`、`teamsmith-init`、`teamsmith-worker`、`teamsmith-config`，另发的 `handover` 不占四项。变更稿 29、39、43 要求四份，后两项任一 `SKILL.md` 即使源码已漏也要报路径，不能仅拿源码现有文件作对照。41–42 分判 `files` 未列 `bin/` 但 npm 仍带入口，以及实包或私有清单真缺 `bin/team.mjs`。 |
| 一致性 | PASS | 正式稿 377 按授权仍为预演；变更稿 38、47 明确核对和安装用同一个实包。设计 §4、任务 2.1、3.1–3.3 要求正常包只打一次、留清单与哈希、只安装一次，反例不另装正常包。入口参数、状态、信号转交、`install.sh`、单一起始标签目录及四项排除路径未改；清理文件缺失和旧包多带测试仍单独判错。符合 D300/D301、A28 与 V226 最终稿。 |

## 首错与配对后的两项记录

读 `git show b3d4959e:docs/team/reports/P552-dev.md` 及 `git diff b3d4959e HEAD -- docs/team/reports/P552-dev.md`：原错误段保留。首次只改变更标题，严格校验退出 1，报 `omits scenario(s) the current spec still has`；两边虽各 2 个场景，旧名 `the two skills` 未匹配，另多出 `all four team-guidance skills`。仅恢复旧名后记录为 0。最终不是恢复旧名，而是两边一起改名；上表的实际标题和数量核对排除了靠重复场景通过的可能。

`672d998f` 报告记录新组合的 `validate separate-maintenance-tests --type change --strict --no-interactive` → `Change 'separate-maintenance-tests' is valid`，`validate init-skill --type spec --no-interactive` → `Specification 'init-skill' is valid`，均为 0。后者是普通校验，报告列既有长度警告 15 条、展示 `requirements[15]` 一条；非正式稿严格校验。以上是提交中保存的命令回执，不是本人重跑结果。

## 本人实际 Git 核对

以下省略 `git -C` 的固定检出路径。

```text
$ git --no-optional-locks status --porcelain
（审前、审后均无输出，审后 status_after=0）
$ git diff --check 8028a3f0 HEAD
（无输出）
diff_check=0
$ git diff --stat 8028a3f0 HEAD
 3 files changed, 61 insertions(+), 4 deletions(-)
$ git diff --numstat 498bedd0 HEAD -- openspec/specs/init-skill/spec.md
1  1  openspec/specs/init-skill/spec.md
$ git diff --numstat a4716322 HEAD -- openspec/changes/separate-maintenance-tests
4  3  openspec/changes/separate-maintenance-tests/specs/init-skill/spec.md
$ git diff -U0 38822ffb HEAD -- openspec
@@ -36 +36 @@ any subcommand.
@@ -375 +375 @@ any subcommand.
```

逐行读 `git diff 8028a3f0 HEAD -- openspec` 和 `git show --format=short de5a3d0d`，上述两处各只替换标题。第三份文件仅作者报告；历史定稿、其它变更和产品均无差异。

## Final assessment

CRITICAL 0 · WARNING 0 · SUGGESTION 0（仅本次勘误）。按 V232 静态范围作等效审阅，不重做 V226。未执行校验程序、产品、测试、打包安装、清理、容器、模型或 `team review`，未用共享锁；Ledger ban：未运行，任务书禁止测试脚本。未改产品，无行为翻转。下一步由 PM 判断是否接收本次文字修订；实际包的文件及安装结果留待实施后独立验证。
