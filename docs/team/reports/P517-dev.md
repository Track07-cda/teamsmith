# P517 · 两项安装检查共用一次正常安装

agent: dev   status: DELIVERED — 作者静态检查通过，待独立实跑   time: 2026-11-30T09:53:30Z
branch: `task/P517-install-check-share-clean-package`   PR/MR: -

## 结论

`flip` 的 ⑤c、⑥ 现在共用本轮的一份正常安装物，两条具名对照仍分别执行版本、帮助、命令解析和安装入口行为检查。实现提交 `957d7dbf` 已通过 Bash 语法和差异检查；作者未运行安装或行为测试，实际调用次数和两次预期失败交独立验收确认。

## Deliverables

| Path | What |
|---|---|
| `skills/teamsmith/tests/install-shape.sh:572–616,1677–1690` | 分开打包安装与安装后检查。顺序仍是 ⑤c 正例、⑤c 坏包、⑥ 正例、⑥ 坏包。两坏源各自在空目录打包、各用自己的私有安装路径，不会覆盖正常安装或误用别的同名包。准备失败沿用原 npm 错误信息，并作为准备失败退出，不交给预期失败断言。 |
| `skills/teamsmith/tests/install-shape.sh:1464–1479` | `pack` 调用和标签检查未改：原封装仍在原打包目录依次安装、检查，继续以原参数和结果交付 `starter-pack-prefix`。没有 npm 的跳过条件及其它 `flip` 检查未改。 |
| `docs/team/reports/P517-dev.md` | 作者静态证据、未运行范围与独立验收判据。 |

## OpenSpec assessment

N/A — `change: -`，只调整测试准备方式。`init-skill#The CLI ships as one npm bin entry and the package carries what it runs` 仍由实际打包安装物提供行为证据；两条对照共用安装物，不共用结果。无规格或产品修改。

## Final assessment

CRITICAL 0 · WARNING 0 · SUGGESTION 0（限静态范围）。没运行 `flip`、`pack`、完整安装段或全量，也没有安装到真实账号、全局路径或现行项目。没有计时，不声称已取得提速实测。

## Verification evidence

在本席位工作树以 `bash -lc` 执行：

```text
$ bash -n skills/teamsmith/tests/install-shape.sh
bash_n_rc=0
$ git diff --check
diff_check_rc=0
$ git diff --cached --check
staged_diff_check_rc=0
$ git diff --cached --name-only
skills/teamsmith/tests/install-shape.sh
```

实现提交前读取了完整暂存差异。报告暂存后单独核对差异与账本隐私：

```text
$ git diff --cached --check
staged_diff_check_rc=0
$ git diff --cached --name-only
docs/team/reports/P517-dev.md
$ TMPDIR=/var/tmp bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=…/.worktrees/dev scope=published files=3214 hits=0 names=ok user=resolved
ledger_rc=0
```

## Flip evidence

作者按任务书未实跑。独立席位在 PM 固定检出、私有 TMPDIR 与 npm cache 下仅运行一次 `bash skills/teamsmith/tests/install-shape.sh flip </dev/null`。外部记录应能区分已有 `--dry-run`、正常源的一次实际打包安装、各坏源的一次实际打包安装，并记录两个正例确实各自读正常安装的 `version`、`help` 及入口行为。⑤c 坏包应在普通命令被遮蔽处失败，⑥ 坏包应在包缺少可执行入口处失败；安装准备出错不算翻转成立。

## Decisions and deviations

无。下一步为上述独立验收，不重跑 `pack`、完整安装段或全量。分支仅本地提交，不推送、不合并、不发布。
