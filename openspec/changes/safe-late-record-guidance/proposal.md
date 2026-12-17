# 合并后只列出待补记录，不再生成写入命令

## Why

`team review <ID> --post-merge` 会一面提醒不要覆盖，一面给出整份替换并提交的命令；只有删除时命令残缺，混合删除时又可能强删目标后来改过的记录。即使提交历史只显示任务侧新增，检查也没有证明目标工作区和暂存区没有同名草稿。

## What Changes

- 删除合并后补交记录的写命令示例，包括普通单侧新增或修改时的快捷方式。不另做一套判断哪些文件可以覆盖的检查。
- 仍逐项列出发现的记录和删除标记，分开报告重叠与待核内容。指引获权人员核对实际差异和本地改动，只补批准的内容，核实实际提交；保留只读重查和原验证者复核要求。
- 只替换现有两个测试段中依赖旧命令的检查。原命令不再执行，不把新检查算作旧检查通过。

## Capabilities

### New Capabilities

无。

### Modified Capabilities

- `verification`：在 `Review guidance separates evidence from merge authority and completion` 限定合并后提示；在 `A gate that cannot judge says so` 仅列明被淘汰的命令检查及替代证据，其他覆盖要求照旧。

## Impact

一个实施任务。范围限 `skills/teamsmith/` 下 `scripts/lib/cmd-review.sh` 的合并后提示及命令生成、`references/{protocol,troubleshooting}.md` 对应用法和 `tests/smoke.sh` 第 48、50 段相关样本。依赖提取旧命令的使用者改为查看清单；退出值和分类不变。无新依赖、选项、操作或交付步骤。

不改合并前检查、合入基准选择、版本比较、产品冲突处理、授权、验收或完成条件。不得改实际项目、历史记录或现行规格；提案不授权实施。实施者与调查、提案人分开，非实施者独立验证。
