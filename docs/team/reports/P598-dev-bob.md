# P598 · 记忆插件交付范围修订

agent: dev-bob · status: 待独立复核 · time: 2026-12-29 UTC
branch: `task/P598-memory-delivery-scope` · PR/MR: -

本版保留无插件接手与完成通知实收的独立检查。有工具时核指引，不把指引当成自主查找或按最新决定回答的证据。仅修订方案，未运行产品、容器或模型。

## 修改与保留

- `4a3deeb554ba9a16071c1d35753498502605669e`，`openspec/changes/recommend-magic-context/`：`proposal.md:9–10`、`design.md:46,57`、`specs/memory-and-deps/spec.md:76–77`、`tasks.md:14,31,34`。项目文件优先不变；与 `301fe4080` 的 `skills/teamsmith/templates/pm-prompt.md.tmpl:34–47,214–218` 和 `references/memory.md:68–86` 对照，查证指引已在原候选中，不引入 `d8a94055b` 的两处改写。
- 对照 `fee5745b8`，两种首次流程、原设置与重建检查、接手和收件判据未改（`tasks.md:7–9,13,26–29,33`）。`git diff fee5745b8 301fe4080 -- openspec/changes/recommend-magic-context` 仅第 7–9、13 行四个勾选不同。本分支保持 0/5；第 13 行与本次第 14 行相邻，交 PM 组合时保留候选进度，2.2 不勾。
- `fee5745b8:docs/team/reviews/V253.md:3–11,31–39,87–100,151`：两次现行决定回答失败仍为失败，交 P597；历史检索未验，自动通知一条未读全，已有未覆盖条件不改判。由原 V253 分别核对组合版本和实际合入版本。

## 本工作树命令与结果

报告初稿另做 `git diff --cached --check` 时 rc=2，`P598-dev-bob.md:3: trailing whitespace`。已停报 PM，原因是报告日期后用两个空格换行，已去掉行末空格。方案提交不受影响。

```bash
export PATH="$HOME/.bun/bin:$PATH" OPENSPEC_TELEMETRY=0
openspec list --json  # rc=0，root.source=nearest，recommend-magic-context 0/5
openspec status --change recommend-magic-context  # rc=0，Progress: 4/4 artifacts complete
openspec validate recommend-magic-context --strict --no-interactive  # rc=0，Change 'recommend-magic-context' is valid
git diff --check  # rc=0，无输出
git diff --cached --check  # rc=0，无输出
git diff --cached --name-only  # rc=0，仅上述四份方案文件
git diff --cached -U0  # rc=0，逐处核对，新增 9 行、删除 7 行
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
# 方案提交前 rc=0，scope=published files=3670 hits=0 names=ok user=resolved
# 报告修正后暂存检查 rc=0，仅本报告；报告提交前 rc=0，scope=published files=3671 hits=0 names=ok user=resolved
```
