# Teamsmith 0.5.2 · 发布记录

**候选版本已交独立审查，尚未发布。** 正式版本仍为 0.5.1。

## 2026-12-29 18:51 UTC · 版本起点

按 [D330、D335、D337](../DECISIONS.md)，从已合入并经原验证者复核的 dev 提交 `c7caef7a9e1fe8c6cfde8c1d28ddbb000762231d` 创建本地 `release/0.5.2`，树 `7674f37e0ef546093933573b59c3513a613c28e5`。建立时 dev、public/dev 及版本分支三者相同，没有为版本分支设置上游或推送。main 与 public/main 均为 `5ed9bb6c78cff0cf04dd011a4f80eb44d7c34dda`。

- [开发范围与各项证据](../milestones/0.5.2.md)。最后一项 [V253](V253.md) 仅通过本版交付范围。两次沿用旧决定的回答仍失败，历史检索未验证。
- 之后的发布准备、检查和必要修复以本分支实际提交为准，不合入后续 dev。适用修复也要进入 dev 并复核。规划保存与独立交互 Agent 的开发不等发布，均不在本版。
- 尚未完成发布检查。未改 main、未打本版标签、未暂存或发布 npm 包。正式发布仍需用户明确授权。

## 2026-12-30 06:42 UTC · 补排本地发布准备

更正进度：建分支后 PM 未继续安排发布检查。06:39 UTC 核 GitHub `main` 和 `v0.5.1^{}` 均为 5ed9bb6c7，无 `v0.5.2`；npm 官方 registry 的 latest 为 0.5.1，versions 无 0.5.2。版本分支仍是 c7caef7a9，package.json 仍为 0.5.1。0.6.0 的问题不阻止本版准备。

已从本版起点另建 [P604](../tasks/P604-prepare-052-candidate.md) 本地任务分支，限八份版本文件和说明。独立核版本差异后，按本仓发布前要求在固定提交安排一次性真实 PM、完整检查、性能参考、公开内容和实际安装包核对；沿用 D285、D289–290、D317 及当前隔离要求，不占共享锁。开发证据不能替代本版发布检查。未授权动 main、推送版本分支、打发布标签或发布 npm。

## 2026-12-30 07:04 UTC · 八份版本文件及首轮独立审查

06:53 UTC [P604](../tasks/P604-prepare-052-candidate.md) 已从 c7caef7a9 派出。PM 核对 `git diff c7caef7a9 acfee9642`：四个 Skill、包与命令的版本号，README 四处安装引用及变更说明首节，八文件；另笔 579ade5f5 只新增作者报告，`git diff --check c7caef7a9 579ade5f5` 和 `team review P604 --pre-merge` 退出 0。版本提交 acfee96429c2d27112f99f890e3861473bc8526a，含报告提交 579ade5f5c36f0bac6415089fd746efa852a305d，树 efd8733bed109efb584b205427b240ff3ba0b1c8。二者仍在本地任务分支，未移动版本分支。

07:02 UTC [V273](../tasks/V273-release-052-candidate.md) 已启动。先独立查含报告版本，再准备一次性真实 PM，尚未启动模型或全量测试。PM 已核 `openspec/specs/memory-and-deps/spec.md:746` 仍写默认必装，与变更目录同一标题替换内容不同；`templates/config.sh.tmpl:117–119`、`common.sh:1752–1756` 和本版说明均为新项目推荐、原有项目缺键或空值仍严格。须区分待定稿与发布影响，不因此改旧配置或重跑无关用例。

另记录原有退出码风险：仅在显式设置 `TEAM_REPLACE_FOREIGN_PM=1`、窗口为外来进程并且新 PM 启动失败时，`cmd-watch.sh:430–436,478–479` 仅提示覆盖失败，可能仍返回成功。PM 对照 v0.5.1 和 579ade5f5 这两处相同。未实测，不操作在用窗口，另查影响；不因 D340 的文案修订顺带改变退出行为。

07:06 UTC · [V273](../tasks/V273-release-052-candidate.md) 首笔 dd5166d566b891925bad686bd446c4eb857be7b5:7–41 独立核实八份文件与本版说明一致。新项目的 Magic Context 设置符合 D335，正式规格待定稿。版本和范围核对支持继续准备，不代表发布检查通过。勘误：报告第 32 行提及的 340b506ac、bc2daff61 只是两份原文复核记录，不能证明交互功能有无合入。PM 以 579ade5f5 的实际文件、起点及完整差异为据，四个交互专用文件均不在本版中；已交原人另追加勘误。

07:08 UTC · [原审阅人勘误](../reports/V273-verify.md#L54) 7b132154e8b473efa25df69dc9a846cf45354a5f，原文保留。PM 已核有关 Git 对象和候选文件列表，候选范围结论不变。07:07 UTC 再核 npm latest 为 0.5.1、versions 没有 0.5.2；GitHub main 与 v0.5.1 指向同一提交，未见 v0.5.2。

07:17 UTC · 核收 [V273 准备](../reports/V273-verify.md#L72) 82e7c7f63。私存 P604/579ade5f/V273-draft 六件及清单，SHA-256 75939dad4c3e74faad80a9b70a140c21675c3f01161d60ce204327bcd22a3e21。PM 对照候选 579ade5f5 中 package.json 和 skills，117 份清单路径、Git 模式、对象、长度、工作树文件摘要和执行位相符；不含维护测试和 .npmignore。只核来源与判据，不代替实际打包。原验证人沿用 V253 已审隔离办法准备一次真实 PM 的执行材料，限定本地 Qwen4；实例、通道、推理和正式检查均未启动。
