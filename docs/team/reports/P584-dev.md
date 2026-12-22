# P584 · 自主验收和临时材料收尾指引方案

agent: dev · phase: propose · status: 待非作者审阅 · 2026-12-22

branch: `task/P584-isolate-agent-acceptance` · PR/MR: -

**按既定顺序只改六个文件，验收方法只在验证工作流写一遍。** 两张角色页和三处开场各自保留停止、存证和收尾责任，旧适配示例只核实不再建议绕过审批。没有运行或授权新的实验。`reviews/V253.md` 06:36、06:38 的结论不变：通知已排队不等于新 PM 已收到，旧记录能取回不等于按新版决定作答。

## 交付与依据

仅新增 `openspec/changes/isolate-agent-acceptance/` 六份文件及本报告，授权见 `OWNERSHIP.md:13`。`4b9ca686` 范围与元数据；`13bbf6f2`、`b3651122` 自主验收一条六场景；`fa0eb49f` 角色条款保留原八场景并增四场景；`60149689` 设计；`9b74d438` 六项实施待办，均未勾选。

- 据 D295、D316–317、P582/P583 报告与评审，设计 §1–3 分开普通检查、性能测量和自主实测。`common.sh:3209–3220` 缺模板直接返回，`cmd-agents.sh:89–100` 缺页仍发正文，故不能只改角色页。`tmp-hygiene.sh:1126–1146` 先提示强删才到占用检查，不能据此处置任何目录；不改工具。
- 只读 `git show` 比较 P580 `89f0ade300a9` 设计 §3–5、任务与两项规格及基线已接受的 `a3defe3bafa7`，P581 `a86ee244e2fd` 日常页、工作流和旧例，记忆案设计 §3、任务 2.1/2.2 和 `c3838289` 实际两种 PM 开场。`design.md` 的 Migration Plan 给出先后与反向复比要求。尤其不能拿旧短开场覆盖记忆候选的逐箱处理，也不能把接受方案当成产品合入。
- `init-skill` 原 620–681 行与提案去掉新增段落及四场景后相同。`verification` 不改已有执行记录和合入要求。`design.md` §4 给出四组相反事实供独立审阅，不把纸面对照当实测。

## 09:31 UTC 补充范围

`3210e28f` 仅调整 proposal、design、tasks。`git show a86ee244e2fd:skills/teamsmith/references/agent-adapters.md` 第 590–592 行有绕过审批括注；`git show 5206fb392a83:skills/teamsmith/references/agent-adapters.md` 第 610–611 行仅留历史写权限和输出说明。新候选不代表已合入。按先 P581 后本案，不要求该文件发生变化；若本案先行且旧括注仍在，只删括注。两份变更规格不动。

相对 `214754e04283`，本次只改上述三份方案文字与本报告。首次对照用 `head` 缩短差异输出，管道退出 141；改读完整差异并定位同段，退出 0。重新执行下列 status、单项严格校验及差异检查，仍为 4/4、valid 和无空白错误，复查账本结果同下。

## 实际检查

首次裸命令 `openspec list --json` 报 `openspec: command not found`，退出 127。本人工作树无生成的 propose 页；按已安装 OpenSpec 的 `dist/core/templates/workflows/propose.js` 执行，仅在命令进程补入已有工具路径并关闭遥测，不安装、不改设置。`list` 与 `context` 都指向本人 `.worktrees/dev`。两份完整 `show` 与磁盘比对仅多末尾空行；一次只读 `git show` 长输出经 `head` 提早关管道返回 141，改用完整读取核同段。

```text
$ export PATH="$HOME/.bun/bin:$PATH" OPENSPEC_TELEMETRY=0
$ openspec list --json
optional-openspec 0/10; recommend-magic-context 0/5; source: nearest
$ openspec context --json
role: openspec_root; members: []; status: []
$ openspec new change isolate-agent-acceptance
Created change 'isolate-agent-acceptance' at openspec/changes/isolate-agent-acceptance/
$ openspec list --specs
init-skill              requirements 25
verification            requirements 51
$ openspec status --change isolate-agent-acceptance
Progress: 4/4 artifacts complete
All planning artifacts complete!
$ openspec validate isolate-agent-acceptance --strict
Change 'isolate-agent-acceptance' is valid
$ git diff --check && git diff --cached --check && git diff --check 990df82cd HEAD
无输出，rc=0
$ bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
ledger-ban: root=… scope=published files=3597 hits=0 names=ok user=resolved
rc=0
```

首次暂存报告后 `git diff --cached --check` 指出第 3 行末有两个空格，已删除并重查。按 `status --json` 的依赖顺序读四类 `instructions`。单项严格检查退出 0，只说明方案格式有效。非实施验收、非缺陷修复，不填实施评分或修复前后结果。按任务书未跑全库检查、产品、测试、容器或模型，未查私有现场。请 PM 另派非作者交叉审阅，接受前不实施。
