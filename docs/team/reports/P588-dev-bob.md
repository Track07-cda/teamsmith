# P588 · 恢复原 MIT 开源许可并保留后续使用说明

agent: dev-bob   status: DELIVERED   time: 2026-12-24T10:09:26Z
branch: `task/P588-restore-mit`   PR/MR: -

八处许可文本与分发声明已在 `c4a50f4e933fd3893cbd188d531e550047d8d44a` 一笔提交。根 `LICENSE` 与 `f97ba04d0`、`v0.5.1` 的 MIT 文件逐字节相同并保留原署名；README 只还原 License 行，package.json 只恢复 `license: MIT`，五份 SKILL.md 只恢复 MIT 声明。后续指引正文、第三方声明和历史记录均未改。任务书指定的静态核对已执行，现交非作者独立离线核包。

## Deliverables

| Path | What |
|---|---|
| `LICENSE` | 逐字节恢复 `f97ba04d0` / `v0.5.1` 的 MIT 原文，保留 `Copyright (c) 2026 teamsmith contributors` |
| `README.md` | 仅将 License 行还原为 `MIT — see [LICENSE](LICENSE).` |
| `package.json` | 仅将 `license` 恢复为 `MIT`，其余 JSON 键不变 |
| `skills/handover/SKILL.md` | 仅将 license 恢复为 MIT |
| `skills/teamsmith/SKILL.md` | 仅将 license 恢复为 MIT，保留后续指引 |
| `skills/teamsmith-init/SKILL.md` | 仅将 license 恢复为 MIT |
| `skills/teamsmith-config/SKILL.md` | 仅将 license 恢复为 MIT |
| `skills/teamsmith-worker/SKILL.md` | 仅将 license 恢复为 MIT，保留后续指引 |
| `docs/team/reports/P588-dev-bob.md` | 作者静态核对证据，单独提交 |

产品提交：`c4a50f4e docs(P588): restore MIT license declarations`，正好八文件，25 insertions、92 deletions。没有测试、依赖、版本或功能改动。

## OpenSpec assessment

N/A — 本任务 `change: -`，`anchor: none (infra)`；只恢复法律文本及分发元数据，没有功能或规格变更。

## Verification evidence

### 原 MIT 文件与署名

实际执行：

```sh
git rev-parse 0260364b2^ 0260364b2 v0.5.1
git rev-parse f97ba04d0:LICENSE v0.5.1:LICENSE 0260364b2^:LICENSE
cmp <(git show f97ba04d0:LICENSE) LICENSE
cmp <(git show v0.5.1:LICENSE) LICENSE
rg -n '^Copyright \(c\) 2026 teamsmith contributors$' LICENSE
```

输出要点，两条 `cmp` 均为 rc=0：

```text
f97ba04d057cb323c1cbbbe8742a00f11f67296c
0260364b2bd029ada79e4b5be876587c62cc829e
a5ecd0ae530b75b60d6a602491fa762abef98768
41ae18673132bffc9131f4be8bb444a2290035c2
41ae18673132bffc9131f4be8bb444a2290035c2
41ae18673132bffc9131f4be8bb444a2290035c2
3:Copyright (c) 2026 teamsmith contributors
```

产品提交后再次核对，`HEAD:LICENSE`、`f97ba04d0:LICENSE`、`v0.5.1:LICENSE` 三个 blob 均为 `41ae18673132bffc9131f4be8bb444a2290035c2`。

### JSON、README、五份 Skill 与独立内容

实际执行以下静态断言；它只读 Git 对象和当前文本，没有运行产品或测试：

```sh
python3 - <<'PY'
import json
import subprocess
from pathlib import Path

base = '69180bca1'
original_license = subprocess.check_output(['git', 'show', 'f97ba04d0:LICENSE'])
tag_license = subprocess.check_output(['git', 'show', 'v0.5.1:LICENSE'])
current_license = Path('LICENSE').read_bytes()
assert current_license == original_license == tag_license
assert current_license.count(b'Copyright (c) 2026 teamsmith contributors\n') == 1
print('LICENSE: byte-identical to f97ba04d0 and v0.5.1; original attribution retained')

before = json.loads(subprocess.check_output(['git', 'show', f'{base}:package.json'], text=True))
after = json.loads(Path('package.json').read_text())
assert before['license'] == 'SEE LICENSE IN LICENSE'
assert after['license'] == 'MIT'
assert {k: v for k, v in before.items() if k != 'license'} == {k: v for k, v in after.items() if k != 'license'}
print('package.json: valid JSON; license=MIT; every other key unchanged')

old_readme = subprocess.check_output(['git', 'show', f'{base}:README.md'], text=True)
new_readme = Path('README.md').read_text()
restricted = 'MIT + NO CLAUDE License (MITNC-1.0) — see [LICENSE](LICENSE). Section 2 excludes Anthropic, PBC, its affiliates, and persons or automated systems acting for them as defined there. Independent third-party licensees may use the Work with their own chosen tools or services for their own non-Anthropic purposes.'
assert old_readme.replace(restricted, 'MIT — see [LICENSE](LICENSE).') == new_readme
print('README.md: only the License line changed; later guidance retained')

skills = [
    'skills/handover/SKILL.md',
    'skills/teamsmith/SKILL.md',
    'skills/teamsmith-init/SKILL.md',
    'skills/teamsmith-config/SKILL.md',
    'skills/teamsmith-worker/SKILL.md',
]
for name in skills:
    old = subprocess.check_output(['git', 'show', f'{base}:{name}'], text=True)
    new = Path(name).read_text()
    assert old.replace('license: MITNC-1.0', 'license: MIT') == new
    assert [line for line in new.splitlines() if line.startswith('license:')] == ['license: MIT']
    print(f'{name}: only license changed; all guidance retained')

expected = {'LICENSE', 'README.md', 'package.json', *skills}
changed = set(subprocess.check_output(['git', 'diff', '--name-only', base, 'HEAD'], text=True).splitlines())
assert changed == expected, (changed, expected)
print('scope: exactly the eight authorized product files; third-party and historical files unchanged')
PY
```

输出（rc=0）：

```text
LICENSE: byte-identical to f97ba04d0 and v0.5.1; original attribution retained
package.json: valid JSON; license=MIT; every other key unchanged
README.md: only the License line changed; later guidance retained
skills/handover/SKILL.md: only license changed; all guidance retained
skills/teamsmith/SKILL.md: only license changed; all guidance retained
skills/teamsmith-init/SKILL.md: only license changed; all guidance retained
skills/teamsmith-config/SKILL.md: only license changed; all guidance retained
skills/teamsmith-worker/SKILL.md: only license changed; all guidance retained
scope: exactly the eight authorized product files; third-party and historical files unchanged
```

### 与 0260364b2 精确相反的许可补丁

实际对八文件比较 `0260364b2 → 0260364b2^` 与本次基线 → 恢复树的补丁；只排除会随后续正文变化的 blob index 行，路径、hunk 和增删文本全部参与比较：

```sh
paths=(LICENSE README.md package.json skills/handover/SKILL.md skills/teamsmith/SKILL.md skills/teamsmith-worker/SKILL.md skills/teamsmith-init/SKILL.md skills/teamsmith-config/SKILL.md)
diff -u \
  <(git diff --no-ext-diff --unified=3 0260364b2 0260364b2^ -- "${paths[@]}" | rg -v '^index ') \
  <(git diff --no-ext-diff --unified=3 HEAD -- "${paths[@]}" | rg -v '^index ')
```

工作树比较及暂存后的同一比较都无输出，rc=0。七份非 LICENSE 文件的定点 diff 各只有一条声明行变化；`teamsmith` 与 `teamsmith-worker` 因保留后续指引，其新 blob 不冒充旧版整文件，但反向许可补丁逐字相同。

### 全量有效声明扫描

扫描当前项目，排除明确的历史账本和归档，不停在八文件清单：

```sh
rg -n --hidden --glob '!.git/**' --glob '!docs/team/**' \
  --glob '!openspec/changes/archive/**' --glob '!node_modules/**' \
  'MITNC|MITNC-1\.0|^license:|"license"[[:space:]]*:|SEE LICENSE IN LICENSE' .
rg -n --hidden --glob '!.git/**' --glob '!docs/team/**' \
  --glob '!openspec/changes/archive/**' --glob '!node_modules/**' \
  'MITNC|NO CLAUDE|SEE LICENSE IN LICENSE' .
```

第一条输出只含根 package 与五份 Skill 的 MIT 声明：

```text
./package.json:5:  "license": "MIT",
./skills/teamsmith-worker/SKILL.md:4:license: MIT
./skills/teamsmith-config/SKILL.md:4:license: MIT
./skills/handover/SKILL.md:4:license: MIT
./skills/teamsmith/SKILL.md:4:license: MIT
./skills/teamsmith-init/SKILL.md:4:license: MIT
```

第二条无匹配，预期的 rg no-match rc=1；当前有效面没有残留受限许可标记。README 与 LICENSE 的 MIT 原文另由上面的逐行及逐字节断言覆盖。

### Diff、范围与提交检查

八文件暂存前实际执行 `git diff --check`，暂存后实际执行 `git diff --check` 和 `git diff --cached --check`，均无输出、rc=0。产品提交后另执行 `git diff --check HEAD^ HEAD` 与 `git diff --cached --check`，同样均为 rc=0。

暂存路径恰好为授权的八份文件，计数断言为 8；产品提交后的 `git diff --name-only HEAD^ HEAD` 仍是同一清单，`git status --short --branch` 仅显示 `## task/P588-restore-mit`。

### 报告提交前 ledger-ban

在本任务分支自己的 worktree 执行固定验收行：

```sh
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```

输出省略本地根路径，数值与退出码原样保留：

```text
ledger-ban: root=<worktree> scope=published files=3623 hits=0 names=ok user=resolved
ledger-ban rc=0
```

报告提交后按同一固定验收行再跑一次；该次结果不预先记为通过。

## Flip evidence

N/A — 本任务是用户撤回许可切换后的文本恢复，不是缺陷修复；未伪造测试红绿。静态前后对照是受限许可标记从当前有效面消失、八处声明恢复 MIT。

## Final assessment

- Counts: CRITICAL 0 · WARNING 0 · SUGGESTION 0。
- 作者静态核对范围内，八处交付符合任务书；独立离线核包尚未完成，不宣称独立验收通过。
- 按任务书未执行产品、测试套件、OpenSpec validate、安装、打包、模型调用、联网、发布、推送或合并；这些项目均未验证，不记为通过。

## Decisions and deviations

- 无范围偏离。OWNERSHIP 顶部已明确 P588 对八处许可及本人报告的写权；与后续指引共用的文件只改 license 行，正文逐字保留。

## Suggested next steps

- 由非作者独立离线核对候选及实际分发包；PM 接收证据后按 D297、D322 决定合并与合并版复核。本分支保持本地，未推送。
