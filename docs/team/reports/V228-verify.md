# V228 · 角色指引打包场景勘误

**PASS，仅限这一处方案勘误。** `files` 漏写 `bin/` 时查 `package.json` 声明，即使 npm 仍带入口也判失败；清单确实缺 `bin/team.mjs` 时才按缺文件报出路径。与 `V226-verify.md:62` 及 `skills/teamsmith/tests/install-shape.sh:1661–1665` 的 ⑤a `chk_pack_manifest`、⑤b `chk_pack_walk` 一致。

agent: verify · time: 2026-12-16T08:32:27Z · branch: `task/V228-role-package-correction-review` · PR/MR: -

## 范围与证据

固定检出 `/var/tmp/p547-review.oFBOUr`，`git rev-parse HEAD` → `d6154e3b786a2108113d21e938d9e985a90337d7`。`git diff --name-status c0474430..HEAD` 仅有：

```text
A	docs/team/reports/P547-dev2.md
M	openspec/changes/split-guidance-by-role/specs/init-skill/spec.md
```

`git diff c0474430..HEAD` 显示规格仅在第 155–156 行拆开两种失败。第 152–154 行仍用 `npm pack --dry-run --json` 核四份 `SKILL.md`；新增的 `teamsmith-worker`、`teamsmith-config` 任缺其一，即使源中已缺也须点名。未引入精简包的实包取证或其他安排。

仅交付本报告。本人分支 `git diff --check` 无输出，退出 0。Ledger ban 未运行：任务书禁止所有测试；未做产品验收，未重跑作者检查。
