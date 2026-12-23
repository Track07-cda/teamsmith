# P587 · 将项目许可改为 MITNC-1.0

agent: dev   status: DELIVERED   time: 2026-12-23T08:03:29Z
branch: `task/P587-mitnc-license`   PR/MR: -

八处许可文本与分发声明已在 `dd47eec6403873536844862dd04b6a67d5584683` 一笔提交。LICENSE 与 PM 封存的上游原文仅署名一行不同；根 package.json 除 license 外其他键不变；五份 SKILL.md 均声明 MITNC-1.0；README 许可段包含全名、相对链接、排除范围及独立用户可选工具的边界。任务书指定的静态核对均已实际执行并通过，现交非作者独立核包。

## Deliverables

| Path | What |
|---|---|
| `LICENSE` | 采用 MIT + NO CLAUDE License (MITNC-1.0) 原文，仅将署名改为 teamsmith contributors |
| `README.md` | 仅改写 License 段，写明许可全名、相对链接与 Section 2 范围 |
| `package.json` | 仅将 license 改为 `SEE LICENSE IN LICENSE` |
| `skills/handover/SKILL.md` | license 改为 MITNC-1.0 |
| `skills/teamsmith/SKILL.md` | license 改为 MITNC-1.0 |
| `skills/teamsmith-init/SKILL.md` | license 改为 MITNC-1.0 |
| `skills/teamsmith-config/SKILL.md` | license 改为 MITNC-1.0 |
| `skills/teamsmith-worker/SKILL.md` | license 改为 MITNC-1.0 |
| `docs/team/reports/P587-dev.md` | 作者静态核对证据，单独提交 |

产品提交：`dd47eec6 docs(P587): adopt MITNC-1.0 license`，正好八文件，92 insertions、25 deletions。第三方声明、历史账本、发布版本和运行逻辑未改。

## OpenSpec assessment

N/A — 本任务 `change: -`，`anchor: none (infra)`；只修改法律文本及分发元数据，没有功能或规格变更。

## Verification evidence

### 上游原文、LICENSE、JSON、五份声明与 README

实际执行：

```sh
upstream="$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/state/evidence/P587/upstream-LICENSE"
sha256sum "$upstream" | awk '{print $1}'
UPSTREAM="$upstream" python3 - <<'PY'
import json
import os
import subprocess
from pathlib import Path

upstream = Path(os.environ['UPSTREAM']).read_bytes()
current = Path('LICENSE').read_bytes()
old = b'Copyright (c) 2026 The Shop'
new = b'Copyright (c) 2026 teamsmith contributors'
assert upstream.count(old) == 1
assert current.count(new) == 1
assert current.replace(new, old, 1) == upstream
print('LICENSE: only the attribution line differs from the upstream source')

before = json.loads(subprocess.check_output(['git', 'show', '76c9b3fd5:package.json'], text=True))
after = json.loads(Path('package.json').read_text())
assert before['license'] == 'MIT'
assert after['license'] == 'SEE LICENSE IN LICENSE'
assert {k: v for k, v in before.items() if k != 'license'} == {k: v for k, v in after.items() if k != 'license'}
print('package.json: valid JSON; license updated; all other keys unchanged')

skills = [
    'skills/handover/SKILL.md',
    'skills/teamsmith/SKILL.md',
    'skills/teamsmith-init/SKILL.md',
    'skills/teamsmith-config/SKILL.md',
    'skills/teamsmith-worker/SKILL.md',
]
for name in skills:
    lines = [line for line in Path(name).read_text().splitlines() if line.startswith('license:')]
    assert lines == ['license: MITNC-1.0'], (name, lines)
    print(f'{name}: license: MITNC-1.0')

readme = Path('README.md').read_text()
section = readme.split('## License\n', 1)[1]
for required in [
    'MIT + NO CLAUDE License (MITNC-1.0)',
    '[LICENSE](LICENSE)',
    'Section 2 excludes Anthropic, PBC',
    'own chosen tools or services for their own non-Anthropic purposes',
]:
    assert required in section, required
for forbidden in ['non-commercial', 'OSI']:
    assert forbidden not in section, forbidden
print('README.md: full license name, relative link, exclusion and independent-user scope verified')
PY
```

输出（rc=0）：

```text
2090f6c6012b88de074e5c60de0a0fcd54bccae4b6250be747ebe0e90c9dfb71
LICENSE: only the attribution line differs from the upstream source
package.json: valid JSON; license updated; all other keys unchanged
skills/handover/SKILL.md: license: MITNC-1.0
skills/teamsmith/SKILL.md: license: MITNC-1.0
skills/teamsmith-init/SKILL.md: license: MITNC-1.0
skills/teamsmith-config/SKILL.md: license: MITNC-1.0
skills/teamsmith-worker/SKILL.md: license: MITNC-1.0
README.md: full license name, relative link, exclusion and independent-user scope verified
```

### Diff 检查

`git diff --cached --check` 在八文件暂存后、产品提交前执行；两条命令均无输出，rc 均为 0：

```sh
git diff --check
git diff --cached --check
```

暂存路径恰好为任务书授权的八份文件；产品提交后 `git status --short --branch` 仅显示 `## task/P587-mitnc-license`。

### 报告提交前 ledger-ban

在本任务分支自己的 worktree 执行固定验收行：

```sh
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```

输出已省略本地根路径，数值与退出码原样保留：

```text
ledger-ban: root=<worktree> scope=published files=3614 hits=0 names=ok user=resolved
ledger-ban rc=0
```

报告提交后按同一固定验收行再跑一次；该次结果不预先记为通过。

## Flip evidence

N/A — 本任务是许可文本与元数据变更，不是缺陷修复。

## Final assessment

- 作者静态核对范围内，八处交付符合任务书；独立核包尚未完成，不宣称独立验收通过。
- 按任务书未执行实测、OpenSpec validate、smoke、安装、打包、模型调用、发布、推送或合并；这些项目均未验证，不记为通过。
- 未联网、未下载，未读取任务书许可之外的其他私有记录。

## Decisions and deviations

- 无范围偏离。OWNERSHIP 顶部已明确 P587 对八处许可声明及本人报告的写权，其他并行任务不改这些声明，因此未构成权属冲突。

## Suggested next steps

- 由 V261 非作者独立复核候选及包内文件；PM 在接收独立证据后决定后续合并。
