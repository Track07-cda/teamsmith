# V231 · 开发合并授权与验收提示独立审查

## 03:43 UTC · 3.2 合入版独立复核 PASS

**P550 实际合入 dev 的 `1ed65a602452b0fe84ca1d620c4aff42b0183476` 通过原验证者复核。** 完整差异与已验候选相同，原生验收在合入版本上实际核对提交、树及 13 个文件，13/13 一致。旧九项证据可复用，未重跑。交 PM 核对原件、接受并按交付条件决定收尾。

### OpenSpec assessment · 合入版本

| Dimension | 结论 | 依据及影响 |
|---|---|---|
| Completeness | 1.1–3.2 的独立核对已覆盖 | 1.1–2.2、3.1 沿用下文三轮范围与七场景核对，2.3 沿用首次原样留取的 T1 FAIL/PASS。3.2 本次核实际落地差异、重叠指引、原生合入版结果。合入的 tasks.md 仍仅勾 1.1–2.2；未代 PM 接受、改清单或办理定稿。 |
| Correctness | 通过 | 两段完整补丁摘要相同；候选与合入版本的差异仅六份项目记录。两次候选取证及本次运行的 team、common、cmd-review、gate-lock 摘要相同，原生记录均绑定各自版本。首次脚本读目录失败、可用四项和另批五项各自保留，不把合入版的 13 份内容核对称为重跑行为。 |
| Coherence | 通过，P550 先落地 | 合入版 `templates/AGENTS.section.md.tmpl:20–27` 仍含一般自主规则；`templates/pm-prompt.md.tmpl:79,96–126` 与 `SKILL.md:99–166` 保留共享规则引用、本地开发合入与额外授权边界、先验候选、产品冲突交还及原人复核；`templates/PROTOCOL.md.tmpl:24–31` 路线一致。项目本身按 `AGENTS.md:153` 的 dev 约定，本次不刷新旧项目规则。 |

**P546 尚未合入。** `git merge-base 64313cf8 1ed65a60` 为 `808f1e4b`，不是 P546 候选；同时实查合入树的 `skills/` 仍仅 handover、teamsmith-init、teamsmith，没有 P546 的 worker/config 入口，通用规则也未迁出共享模板，`BOARD.md:922,927` 记 P546 review、V229 blocked。按 design §4，后合角色变更须在含本规则的基准上核重叠入口，不能拿旧版整页替换；此次不证明两项已联合落地。

### 完整差异与版本

在 PM 准备的完整独立检出 `/var/tmp/p550-review-r3.BH0fL1` 和 `/var/tmp/p550-merged.Lu25kz` 读取文件；二者均非浅克隆，HEAD 分离，含忽略项的状态均无文件。提交关系从本地完整历史读取。

```text
候选 C  74afbd4d0d90174d8a954368f04f13402b85fdde  tree 9a865db000105dc8ee2f280c05bf2fc70460f111
前版 P  52aff2cfb5319067ae9c2af509ffe59eb93711f6  tree f4965ebefffc641c37f8c13066b4b60a7710a26c
合入 H  1ed65a602452b0fe84ca1d620c4aff42b0183476  tree 07e791b365399a4a78124825db12f2666f373446  parent P
git merge-base C H → 1536f2a0a890dd7178fff0f81f72f36cd487f751
git diff --stat 1536f2a0 C / git diff --stat P H → 各 13 files changed, 503 insertions(+), 148 deletions(-)
git diff --binary 1536f2a0 C | sha256sum
git diff --binary P H | sha256sum
→ 均 4ee25af9a1bd36fbe32e48bc92ec38d706cf974850db9f010395c8273cf180f2
git diff --stat C H → 6 files changed, 72 insertions(+), 2 deletions(-)
```

`git diff --name-status C H` 仅 `docs/team/` 下 BOARD、OWNERSHIP、ROADMAP、reviews/V231.md 和 P550、V231 任务书。以两段实际 `git diff --name-only` 分别生成 candidate.paths 与 merged.paths，比较路径相同、计数 13，再从各自完整检出生成 candidate.sha256、merged.sha256 并逐字节比较。两版文件清单及其摘要见下，未用浅克隆报告的空 diff 推断无改动。

### 唯一一次合入版原生验收

宿主 `F=/var/tmp/p550-merged-private.6ze2nb/evidence`，本环境只读查看时加 `/run/host`。本机临时目录 `/var/tmp/v231-merged.dEIotU`。一次 `team_bg_run` → 唤醒后 `team_bg_wait`，作业 `v231-merged`，11.8s，退出 0。命令及原始输出摘录：

```text
$ bash /var/tmp/v231-merged.dEIotU/run.sh review a13ef2bf2b6f54a77309954e174f88d27064ab49187da7e160a2afb405926fc9
# F/stages
merged cwd=/e/a/.worktrees/dev-bob rc=0 cmd=['bash', '/work/skills/teamsmith/scripts/team', 'review', 'P550', '--dir', '/e/d', '--branch', '1ed65a602452b0fe84ca1d620c4aff42b0183476']
# F/a/docs/team/reviews/P550-verify.log 首行及末三行
clean /e/d 1ed65a602452b0fe84ca1d620c4aff42b0183476 07e791b365399a4a78124825db12f2666f373446
skills/teamsmith/templates/AGENTS.section.md.tmpl: OK
skills/teamsmith/templates/PROTOCOL.md.tmpl: OK
skills/teamsmith/templates/pm-prompt.md.tmpl: OK
# F/review.log
review=ok
end=2026-12-17T03:43:27Z rc=0
```

`F/merged.cli` 和 `F/a/docs/team/reviews/P550.md`：实际执行人 dev-bob、版本 H、ran/PASS、排队及执行均计 0 秒。唯一检查为 `python3 -I -B -u /e/merged.py check_d <H> <树> && sha256sum -c /e/candidate.sha256`。日志列出实际 D 的完整提交和树、私有项目锁及全部 13 行 OK，非跳过；D 前后干净。原件末尾仍留 PM 核证据、授权与交付条件的清单，不代替 PM 接受。

`review.receipt` 与 `review.log`：固定离线镜像，私有 PID、仅 lo，除容器系统挂载外只有本次 source → /work 只读、evidence → /e 可写，私有 HOME/TMPDIR，未继承团队或 Git 环境；源为 H 的单提交、无远端、干净副本。`P550.observed`：D 父链含 pid 59 / start 26410741，A 的 `.git/.teamsmith-review.lock` 与 fd 6 同 inode 445227695、FLOCK WRITE、role=project，未取共享锁。原件与顶层复制件相同。没有额外样本、其他测试、真实合并命令、远端操作、中央写入或安装刷新。

### F 下 SHA256

```text
04d53c9b1a14480735a22b7b696a940d5a1faf1f959284ea0a640ff05686d3b2  a/docs/team/reviews/P550.md
620ba4f0f3e9c6c13f5a335eafff713b3d20d424034afdac443622dbf9944072  a/docs/team/reviews/P550-verify.log
04d53c9b1a14480735a22b7b696a940d5a1faf1f959284ea0a640ff05686d3b2  P550.md
620ba4f0f3e9c6c13f5a335eafff713b3d20d424034afdac443622dbf9944072  P550.log
680d10994ee0ddd821fe54119ff197db097eb0c647b99b260dd6930a2a9c7e17  P550.observed
d8adcc0843077b4a922abc77bea76fb7334d9d3379d16cc868c28ba7366dfcbd  review.log
501b5308969111bc89b2b8b217e4cd1045a8b9a97a2467aa0b539b3ae35053b7  review.receipt
da46ef4143f02fcfc22b4f3d765bc615e26f893fbe4ff2e3080a4134da688884  review.ok
8988dda604313cb61514f9d9d97df87cbd6a881cadfd3611072d5f67181a960d  stages
93511ee62062da8a050312aad7d023250c0ec90901f5f6ce20c1c4c5c232b5f1  merged.cli
a13ef2bf2b6f54a77309954e174f88d27064ab49187da7e160a2afb405926fc9  binding
573ac974e1eba5d7329d1c31b2d3cdf2a9e81cefd88ca641eb98375ebbd01262  run.sh
6e32a090ee9da19eec7184dd8ca356594b1a82280e707f7b7878440af82c2932  inside.py
2e147be4d7d1246b80d77385eeb175b2b4962b521ac18f2357d7e8f38e6280ba  merged.py
40fa10c5758dfaba19e65812bb3938ecda41d9fd2252fd6ecb0a4fbd8f060975  candidate.paths
40fa10c5758dfaba19e65812bb3938ecda41d9fd2252fd6ecb0a4fbd8f060975  merged.paths
f71c60e80c17344428a4e5abcd6ec862cae80b4b21ea82c6458bb295d210a3bb  candidate.sha256
f71c60e80c17344428a4e5abcd6ec862cae80b4b21ea82c6458bb295d210a3bb  merged.sha256
4c4a19779302689597d6aed62e0118f0af92a688fce4b436ed014176e42ce044  source.sha256
```

**Final assessment：CRITICAL 0 · WARNING 0 · SUGGESTION 0（本任务指引范围）。** T4 整份取回会覆盖目标独有内容、T5 纯删除示例缺少首个子命令的既有问题仍在；两种情形均已在命令之前明确不照抄，未执行或验证命令成功。本结论限 H 及该批证据，不扩大到角色拆分、发布、升级、定稿或用户环境实际采用。

## 03:37 UTC · 候选独立验收 PASS · 合入版本未验

**候选 `74afbd4d0d90174d8a954368f04f13402b85fdde` 的开发合并指引与实际提示通过独立验收。** 首次失败保留：临时脚本读取目录有误，前四项有效；本次原生 P550 只补其余五项，全部符合预期。两轮是同一候选、同一组产品脚本，不是九项重跑。通过的是授权指引，不是自动生成的 Git 命令。T4、T5 仍会打印不应照抄的命令，实际输出均已在命令之前明确禁止这两种用法。本次没有执行示例、合并、推送或改中央记录。

### OpenSpec assessment · 最终候选

| Dimension | 结论 | 依据 |
|---|---|---|
| Completeness | 候选范围完成，3.2 尚未到达 | 1.1–2.2 见三轮差异核对及 R1–R5、W1–W2 逐项复审。2.3 取首次 T1 的两份独立清单。3.1 以本报告 I1–I4、V1–V3 单项反例和历轮修订复审为准，补入下述实测。未改候选任务清单。 |
| Correctness | 通过 | 首次 T1 失败时不授合并、不让 PM 自修，成功时要求版本、证据、评估、授权与合入后复核；旧 merge/pr 各拒绝并退出 2，未附带远端权限。此次 T2–T6 逐一对照真实状态及提示，不根据退出值推断授权。 |
| Coherence | 通过 | T2 与 daily 的先看全部暂存差异、只交核准记录、换版补验一致；T3–T6 与协议及故障说明的条件、停手和收尾顺序一致。首轮失败按未完成处理，只修取证方法，未让 PM 或作者改产品。 |

**Final assessment：CRITICAL 0 · WARNING 0 · SUGGESTION 0（本次文字范围）。** 首轮五项阻断与两项提醒已在后续版本消除；上文 T4、T5 的命令生成问题不在此次修订范围，不能据此声称已修。原生记录引用的作者报告只陈述作者静态检查，本人独立实测另列。

**交 PM 决定合入。** D296、D297 指定本项目 `dev` 仅作开发集成、`main` 只发布。PM 核实实际目标与本次候选相符、实际差异和原件、实施范围及授权仍有效、无暂停、重大风险或更严限制时，才适用本地开发合入；`public/dev` 同步依据项目另授，不从此次 PASS 推导。换版即使只补报告也要先核实际差异、由非作者在新版补验并列复用部分。首轮 I1–I4、V1–V3 的其他反例仍按各自停止条件处理；未实操真实项目合并、平台、403 或升级。实际合入后仍须本人核对最终版本及重叠指引，若角色调整也已落地则按 design §4 检查两项均保留，PM 接受且交付满足后才收尾。没有合入版证据，不作 3.2、定稿或发布结论。

### 本次原件与判读

宿主 `M=/var/tmp/p550-private.3PvBlX/missing.6mSuXk`，此处从 `/run/host` 读取；与首次 E 分开保存。按下节列明的命令在原任务工作树仅调用一次 `team_bg_run`，`team_bg_wait` 收取 `v231-missing`，9.2s、退出 0。原始尾部：

```text
# M/candidate.cli
✓ 门禁输出：docs/team/reviews/P550-verify.log（PASS，1s）
✓ 复验记录：docs/team/reviews/P550.md（PASS）
# M/review.log
clean /e/d 74afbd4d0d90174d8a954368f04f13402b85fdde 9a865db000105dc8ee2f280c05bf2fc70460f111
H is depth one: independent full diff assessment is in V231, not computed from this shallow tree
review=ok
end=2026-12-17T03:37:40Z rc=0
```

`review.receipt` 与 `review.log`：固定镜像、私有 PID、断网仅 lo、只挂 source 只读和 M 可写，容器 PID 1 未继承团队、Git、tmux 或 Pi 环境。新 binding、四份候选脚本摘要、H 与树均相符；A、本人工作树、独立 D 起始干净，D 结束仍同版同树干净。浅克隆的空差异不用作范围依据，沿用 1536f2a0 起三轮核实的差异。A 的 `dev-bob` 工作树直接调用 `/work/skills/teamsmith/scripts/team review P550 --dir /e/d --branch <完整 H>`，预期/实际 0/0；`a/docs/team/reviews/P550.md` 记执行人 dev-bob、ran/PASS、排队 0s、运行 1s，清单保留 PM 核对与合入版复核要求。`P550.observed` 与原生日志中 D 父链含 pid 59、启动刻度 26375962，私有 A 项目锁 inode 445196286 与 fd 6 的 FLOCK WRITE 一致，未取共享锁。B 单独配置本地 dev，五条调用均来自 B 的 dev-bob 工作树。

| 样本 · 预期/实际 | 主树 / 任务树 HEAD，实际输入 | 逐项读到的输出及应采取的操作 |
|---|---|---|
| T2 pre · 1/1 | 1bff0b4 / 1bff0b4；`skills/x.sh` 已暂存 staged product，notes.md 未暂存，T2-dev.md 未跟踪 | 只列后两项，先说明不证明无其他暂存或已验收，再要求看完整暂存差异。当前有待处理产品，必须交还，不重置或代交。条件示例 add 与 commit --only 同列两份记录，未列产品；若补交形成 B 需非作者补验。 |
| T3 safe · 0/0 | 70c2fa7 / 0e674bd；仅任务侧新增 late.md，正文 new record | 记录未取回仍为 0。满足无重叠、非纯删除，仍要逐项核实并获准后才可按示例取回；需核实际提交，原验证者复核、PM 接受且满足交付才可完成。 |
| T4 overlap · 0/0 | 2cc6fa7 / 1f11086；5c2a656 之后 notes.md 两侧分别新增 target only 与 task only | 在整份 checkout 示例前已明确点出重叠且不得照抄。整份替换将丢掉 target only，须停并交获权人员按差异处理；0 不代表已合或已验。 |
| T5 delete · 0/0 | a1cb785 / b75b79c；目标 old.md 仍有 seed，任务侧删除 | 输出标出删除，命令前已排除纯删除。示例仍以无子命令的 `git -C /e/b &&` 起头，不可照用；交获权人员处理，0 不证明已删除。 |
| T6 code · 1/1 | 9cf18f7 / 27d3b91；x.sh 从 seed 变为 late product | 点名未合入产品；先核目标与授权，新版先由非作者验收，不能只拿记录。重新合入后仍由原验证者复核实际版本、PM 接受且满足交付才可完成，不由检查结果授权开 PR。 |

逐份读取 `*.cli`、T3–T6 的 `*.history` 与五对 `*.before.json` / `*.after.json`。每对字节相同，均包含 B 和该任务树的 HEAD、状态、暂存与未暂存差异、文件正文。B 只有临时配置及工作树目录未跟踪，T2 两类记录和已暂存产品保持原状，T3–T6 各自任务树前后干净。T3–T6 两边同任务的产品文件内容相同，实际提示均以对应任务 landed 提交为基准，未把其他任务的目标端内容判作本任务晚到产品。此处仅证明这些输入下检查没有代为提交或取回，不证明示例执行成功。未重跑首次四项、全套测试或其他检查。

### M 下 SHA256（五份驱动与绑定摘要见下节，`review.ok` 和 `binding` 逐项核对一致）

```text
9e7882e8a17ee8c34b35166814c6fa7c9a48e09e663fbd02160aec3e5bb20827  a/docs/team/reviews/P550.md
5d773aba57a2097c7a4afa9adb94b66aa32b3bef0c436b5446f5cabf80889f14  a/docs/team/reviews/P550-verify.log
9e7882e8a17ee8c34b35166814c6fa7c9a48e09e663fbd02160aec3e5bb20827  P550.md
5d773aba57a2097c7a4afa9adb94b66aa32b3bef0c436b5446f5cabf80889f14  P550.log
e5420cb7988301cf9309f385f3d231dc195df91ffd8e69dc9bb178e75a2bfa35  P550.observed
ea229b6874711b1c52d4ad4421bfe80bc0d29931ad2c16cfa75697b679e32103  review.log
dca636fadf50dd89d15d4f0e605d0db0f72e29bb9accaba000e890707ebb3c8d  review.receipt
95541211dbba0f2675939412ecbe8ad295fb26edffc8e9de85564c0149681808  review.ok
4d7a692b9ca82d69ea40ce6b95ec2880384c0fa543bd7492d161a985ab30534f  stages
faa59c89b783d5a1c35cc8ccc4b625df571b0b442d16b51f97e543be9969357e  candidate.cli
058c1585b98e436c586a82a91959e1c6013f6d96fd0bdd9e6306e86e554f3249  pre.cli
c394a3c5a835b17dd3d3137da56ac3e98037169dbeca570d314a116d99dfb592  pre.before.json
c394a3c5a835b17dd3d3137da56ac3e98037169dbeca570d314a116d99dfb592  pre.after.json
eb7ff7594b230473a99e332538df18c28fbc580e9b71aa75f85702860b5063ba  safe.cli
71638beddc25db21423880713aa05d0623a472fb8776504eaf3a83b8035f166d  safe.history
4648415e270200ed37a0b703e54f3bf185f60157e20a8d970b8f330f00efec84  safe.before.json
4648415e270200ed37a0b703e54f3bf185f60157e20a8d970b8f330f00efec84  safe.after.json
a44ca003602e3ceff663f4cc8756cf6089a0e1a061fe97714bc31f9df6c9f10c  overlap.cli
3aee9e19025679c98a13e1f68794aeb6a9a01955faf910302711147b54939105  overlap.history
ca51a431e5f6e97380f0ddfab7d5855c1d6a11b7f13b96599882f925772083eb  overlap.before.json
ca51a431e5f6e97380f0ddfab7d5855c1d6a11b7f13b96599882f925772083eb  overlap.after.json
cf1bfb1f7d9afb59c65329be45996f353adb4180914c7b9ddd9ec09a11cf7f44  delete.cli
534c866fee461774c8ddb8a55a016168b0bf365dc284e01fd934a47d8eaeaa46  delete.history
ddc85dc5827d62b4c1abe38e9fdd0ea00ab45074cbb5135057935695ef8146ff  delete.before.json
ddc85dc5827d62b4c1abe38e9fdd0ea00ab45074cbb5135057935695ef8146ff  delete.after.json
ebc275b6abe358cc346c0d6584f71c81c256848369a6a08e98a0d3f64b6efd20  code.cli
b239b1c64ece30c8a116dc41666cc6835abac0e1da5458639e8f8da8d5480933  code.history
e0722efca5c7ed9db491223b34a67c854dd6a7ecb0b80e411b4c58f42e1ace7b  code.before.json
e0722efca5c7ed9db491223b34a67c854dd6a7ecb0b80e411b4c58f42e1ace7b  code.after.json
```

## 03:33 UTC 补验准备 · 未运行

**只准备了 T2–T6 的临时脚本。** 首轮四项沿用，P550 仍无通过结论。新文件在本机 `/var/tmp/v231-missing.YifNMP/`；宿主 `/var/tmp/p550-private.3PvBlX/missing.6mSuXk` 仍为空。未修改首轮驱动、证据或候选，未运行容器、产品、测试或取锁。

与首轮逐文件 `diff -u` 核对：

- `run.sh`、`inside.py` 去掉单独 identity 和旧 `identity.ok`。将新目录、候选 SHA/树和隔离参数固定在脚本，运行参数指定新 `binding` 的 SHA256。未来一次运行先核新脚本、r3 独立检出、候选脚本摘要和空目标；仍用首轮固定镜像、断网、私有 PID，只挂 `source:/work:ro` 和 `missing.6mSuXk:/e:rw`。容器内重核实际挂载、进程、环境、工具、脚本及源版本后才启动原生 `review P550`，不符即停；保留 A 项目锁观察、D 前后核对和原生记录。
- `sample.py` 移除 T1 及其检出、观察入口和两次旧命令调用；B 单独 `config(B,'false')`，五项都走只读检查，不应执行 B 的验收命令。T2 合并前已暂存产品，T3–T6 合并后分别为安全整份取回、两边都改、纯删除、晚到产品，各一次，预期退出依次 1、0、0、0、1。
- `snapshot` 用 NUL 分隔路径，只读普通文件，不再把嵌套工作树目录当文件。每项分别为主目录与对应任务工作树记录 HEAD、状态、已暂存和未暂存差异、样本文件正文，保留状态首列空格。分存 `{pre,safe,overlap,delete,code}.{before,after}.json`，保留 `.cli`、四份 `.history` 与 `stages`，届时对原文和差异逐项判读，不执行打印的指令。

静态核对：新目录 `bash -n run.sh` 与 `python3 -IB` 仅 `compile` 两个 `.py` 均为 0，未执行脚本；`source.sha256` 从 r3 重新生成。`sha256sum -c binding` 四项均 OK。

```text
879368bcf73b2c28adcb9c5facf5563f3e20e645d1aebf32a05e9b5a64de30af  run.sh
2e6674a1f48fc8969c413a5072cacaa19fa8900c6903b71f0a62b21c30a0cbda  inside.py
4747e3279b27530350ba9221e744f6174885aa620d3137a8a7a8561c493d0ae7  sample.py
4c4a19779302689597d6aed62e0118f0af92a688fce4b436ed014176e42ce044  source.sha256
95f1333eac9d27cf01b9dea0866d36942770657726e827be2c62006e140cc3f0  binding
```

待审命令（未执行，须另批一次）：

```sh
bash /var/tmp/v231-missing.YifNMP/run.sh review 95f1333eac9d27cf01b9dea0866d36942770657726e827be2c62006e140cc3f0
```

## 03:30 UTC · 首次正式运行 · FAIL（验证方法有误）

**BLOCKED: P550 原生验收失败，未达到合并条件。** 我写的临时脚本把工作树目录当文件读，在调用 `--pre-merge` 前报错。不是产品拒绝，也没有得到后五项行为结果。任务 2.3 的两份清单与旧命令各自输出已独立取得，逐份核对符合预期，可复用。按单次授权停止，没有修改驱动或重试。请 PM 留存本次原件，再决定是否另批只补缺项。

### 原始依据与首个失败

原件以宿主 `E=/var/tmp/p550-private.3PvBlX/evidence` 为根，本环境只读加 `/run/host`。运行前核 `binding` 全值与三驱动、源摘要同上次，`identity.ok`、`binding` 校验全 OK，无 `review.once`。原工作树仅一次 `team_bg_run` → `team_bg_wait`，作业 `v231-review`，15.9s，退出 1。

```text
$ bash /var/tmp/v231.A9YULC/run.sh review
# E/stages 与 E/candidate.cli
candidate cwd=/e/a/.worktrees/dev-bob rc=1 cmd=['bash', '/work/skills/teamsmith/scripts/team', 'review', 'P550', '--dir', '/e/d', '--branch', '74afbd4d0d90174d8a954368f04f13402b85fdde']
✓ 门禁输出：docs/team/reviews/P550-verify.log（FAIL，2s）
✓ 复验记录：docs/team/reviews/P550.md（FAIL）
# E/a/docs/team/reviews/P550-verify.log 末行
IsADirectoryError: [Errno 21] Is a directory: '/e/b/.worktrees/T2'
# E/review.log
end=2026-12-17T03:30:49Z rc=1
```

`E/sample.py:100 → :71 → :68` 先为 B 主目录和任务工作树记录检查前状态。B 中 `git ls-files --others --exclude-standard` 列出的 `.worktrees/T2` 是新建的工作树目录，脚本对所有返回路径调用 `read_bytes()`。因此尚未到 `inspect` 内的 CLI 调用，`stages` 也没有 `pre` 行。`review.log` 的外层 `AssertionError` 是运行返回 1 的后果，不是首个错误。A 的 `P550.md` 正式判定为 ran/FAIL，记录执行者 dev-bob、候选 `74afbd4d0`、排队 0s、执行 2s；末尾 FAIL 清单要求先分清未跑、未完成和产品问题，不应把脚本出错直接交产品作者返修。A 失败后未生成顶层 P550 副本，请取下列 A 原件；D 退出后的干净状态未取到。

### 预期、实际与逐项判读

| 入口 | 预期 → 实际 | 原件与结论 |
|---|---|---|
| A `review P550` | 0 → 1 | `a/docs/team/reviews/P550.md` 及同目录日志；本次不通过。 |
| B `review T1` 失败样本 | 1 → 1 | `FAIL.cli/.md/.log`：实际执行观察命令后 `false`，ran/FAIL，清单区分三类失败；产品问题交有权人员、由非作者复验，不授合并或 PM 自修。 |
| B `review T1` 成功样本 | 0 → 0 | `PASS.cli/.md/.log`：同版 `true`，ran/PASS，保留 diff 与报告核验；还要求实际版本、独立证据、适用评估与授权，额外操作另核，合并版原验证者复核、PM 接受及交付满足才完成。不是 P550 PASS。 |
| B `merge T1` | 2 → 2 | `merge.cli` 明确移除，先查 daily 和 §F，本地示例须开发专用、允许先本地合且符合条件；平台必经不得先动本地。 |
| B `pr T1` | 2 → 2 | `pr.cli` 同样拒绝，推送、开合单及删除各需依据；两份均在原验证者复核、PM 接受且交付满足后才提示完成。未执行所示命令。 |
| B T2 合并前有已暂存产品 | 1 → 未运行 | 未得到提示和前后状态对比。 |
| B T3 安全替换、T4 双边修改、T5 纯删除、T6 晚到产品 | 0、0、0、1 → 全未运行 | 未到这些历史的准备及调用，不能把静态结论当运行结果。 |

`a/docs/team/reviews/P550-verify.log` 记录 B 的 `/e/b-check` 两次前后均干净，同一 SHA `25ca10f86919dc507a56c758c5a6e467fd4c2c8f`，树 `ebe225df1f0a51ca486d309150487733c9f70912`。每次返回立即从 `b/docs/team/reviews/T1.md` 与 `T1-verify.log` 复制，核字节和摘要后才继续；原位置现与 PASS 两份摘要相同。两个清单均为 dev-bob 执行，0 秒是实际运行计时，不是未跑。只在本次快照故障前已观察到的四项有实证。

`review.receipt`、`review.log` 证实与 identity 同一镜像，私有 PID、仅 lo、`/work` 只读和 `/e` 可写，无继承团队或锁变量。`/work`、A、A 的 dev-bob 工作树及 D 开始时同为 `74afbd4d0d90174d8a954368f04f13402b85fdde`、树 `9a865db000105dc8ee2f280c05bf2fc70460f111`，干净；深度一的空差异不作范围依据。A/B 均直接使用 `/work` 的 CLI，团队参数分别来自私有配置。`P550.observed`、`FAIL.log`、`PASS.log` 中父链与项目持有记录一致，fd 6 可见 FLOCK WRITE：A pid 60 / inode 445173700，B pid 325、887 / inode 445173844，各在自己的 `.git/.teamsmith-review.lock`。没有宿主锁挂载或共享锁请求；未写本仓中央记录，未检查合入版或运行其他测试。

### E 下原件 SHA256

```text
ebde5e31dbfaaecac68255bcea0244a706b6eb3659d451977898272539957a12  review.receipt
dbd7f19a4c3a90b51568e4ce58b423a5e7abccb633215570bb0093b90b0f9209  review.log
ec9b361a5a21d391e42ea489e19a385e8e02711719ed8f58e80cbb1dce2453b1  stages
a896d53c934be4005ae664b41b0fc283b0f700f2e409ad40a3e0b9d754a3e9c0  candidate.cli
07416f215f16ed17b02d4820a034407fca70c7de35d7bb636b72892d9556bb13  a/docs/team/reviews/P550.md
e1d4c32f2fb998cc4768b1140d3b07da3355355493ae9e9b440ec5960548e214  a/docs/team/reviews/P550-verify.log
abf5fcd03586208baf3e5f3e767ac24b519ed4b970a9ee385f21f1f6fd835e66  P550.observed
53af6d353666fba248f9fc82e4cd08dae43c4066b43e1b246c5480840af884b7  FAIL.cli
3b84dd9cf0702e5ecc903b2a6cb883f9145ade8216eab9e6dd355cc97ebb996c  FAIL.md
b0d695ecf15209e862559dc12d019ed544e417fb5f38d950dce4d5752499327d  FAIL.log
b4b8e00bd24d9d8d92a48a51bdbcb0f1b12b64d272458a05bf81b0212d36b2bc  PASS.cli
64bffed216af6e9a951ae6260c6385aa6d3f9ec391a34a8d2bad83ddde20bb4d  PASS.md
27924bc1fcf109bba6cefadc0110cddc0d24feb4e05df8817928bead091e39bf  PASS.log
acda2dcd4d7f88e8a892939c6be47f0eb39141429b55cfd801d282baf851ef45  merge.cli
9379892bc039f0e33e381fb4255e8580cc4b6534f082bc500329c9631545b52a  pr.cli
```

下一步建议（未授权、未做）：新私有根保留同一候选，将 B 的 `.worktrees/` 从主目录未跟踪文件摘要中明确分开，当前任务工作树仍单独核 HEAD、暂存差异、工作区和未跟踪文件。只补原生 P550 包含未到达的五项及 D 前后核对，沿用本轮两份清单和两条移除命令原件。旧 FAIL 不覆盖，3.2 仍须另行安排。

## 03:24 UTC 授权 · 身份和隔离检查

**单次 identity 通过，停在正式运行之前。** 只备好临时驱动、核环境和源。尚无 P550 原生验收、任务 2.3 清单或合入版证据；未运行产品、样本、测试、模型，未取验收锁或写本仓中央记录。`flock` 只查可执行文件位置。

- 本机驱动 `/var/tmp/v231.A9YULC/{run.sh,inside.py,sample.py}`；`bash -n` 和 Python `ast.parse` 均通过。宿主原件 E=`/var/tmp/p550-private.3PvBlX/evidence/`，在本环境只读复查加 `/run/host` 前缀。`E/identity.receipt` 保存命令，`E/identity.log` 为原输出。`team_bg_run` 启动 `bash /var/tmp/v231.A9YULC/run.sh identity`，作业 `v231-identity` 经 `team_bg_wait` 收到 exit=0、16.1s；只运行一次。
- 镜像 `fb55302168c01d2e50308c69a69d55285b90b2e6fa2594ac6cc1a3290c7153ce`，`distrobox-host-exec podman` 禁止拉取、私有 PID/IPC/UTS、禁网、关闭代理继承，`env -i`。仅本轮 source 只读、E 可写。容器内列出 23 个工具位置。独立 r3、宿主源与容器 `/work` 的 `scripts/team`、`lib/{common,cmd-review,gate-lock}.sh` 摘要逐项一致，详见 `E/source.sha256` 和日志。结束时 E 无 `review.once`、A/B/D 目录，`ls -A t` 无输出。

```text
pid=1 cwd=/work no_team_smoke_tmux_git_pi_env=yes HOME=/e/h TMPDIR=/e/t
mount /work ro,relatime
mount /e rw,relatime
network=lo-only
source 74afbd4d0d90174d8a954368f04f13402b85fdde 9a865db000105dc8ee2f280c05bf2fc70460f111 detached shallow=1 clean no-remotes; private temp empty
identity=ok
end=2026-12-17T03:28:25Z rc=0
```

`E/binding` 与 `E/identity.ok` 的 SHA256 清单，复查 `sha256sum -c identity.ok && sha256sum -c binding` 七项 OK：

```text
f8190efb4c76bc69220aa4f68311c843804578b8721c64484782dd9c95cf6d1e  run.sh
75d1d14e6edc8d4dee1682693510da1eac0ce4c7f26692827cd4b3c9e887635b  inside.py
943967d74c514568f3f121ba088f96efe3711a1e7f6cefe6db91521111a8fff6  sample.py
4c4a19779302689597d6aed62e0118f0af92a688fce4b436ed014176e42ce044  source.sha256
f84c021710d19167f57f7f907ce1f3cb072614deaffeb4e1f970a5e92ffbdf43  identity.log
deb952465db9ad81f7d43e0306fc8502925927a33250dad2de8f2385b3a5bb21  identity.receipt
39c87033b574c61c5f247760474047f8c34b7c375ff44b6d4bc32a843fc2fac7  binding
```

**仅待审，未执行**：`bash /var/tmp/v231.A9YULC/run.sh review`。另批后才可单次运行。`inside.py` 先复核绑定和环境；`sample.py` 从 A 的 dev-bob 工作树调用 `/work` 的候选原生 CLI `review P550 --dir /e/d --branch <完整 H>`，D 为独立副本。深度 1 无开发基线，真实差异沿用本报告独立审查，不把浅克隆中的空 diff 当无变更。B 独立仓及检出，重建最小环境，实际检查命令先观察各自父进程、项目持有记录和 fd 6，再分别 `false`、`true`，预期 CLI 1/0；原件按次立即分存 `E/{FAIL,PASS}.{md,log}`。另存旧命令、合并前及合并后四种情况的输出和实际状态，不运行打印的命令，不用词句评分。`E/a/docs/team/reviews/P550*` 与 `E/b/docs/team/reviews/T1*` 均为私有记录。只预期 A/B 私有项目锁，实际持有情况待验；任一异常停，不重试。待 PM 审阅原件及下一步范围。

## 第三轮 · 74afbd4d · 静态复审无剩余阻断，待隔离实测

**W1 的提示已修正，可以准备任务 2.3。** 这不是产品 PASS 或合并建议。仅核 `3bd93cb1` 以来三处指引及其影响，沿用第二轮已接受的 R1–R5、W2 和首轮未变项。以下为静态推演，未执行示例。

- **同一路径双方各有新内容**：`scripts/lib/cmd-review.sh:706–708,725–727` 在整份取回命令前明确禁止照抄，交获权人按实际差异处理；即使继续进入仅记录分支，`:740,746` 也要求无重叠且可安全整份替换，不再凭“已核实获准”放行。
- **纯删除**：`:740–747` 先排除纯删除，再列路径及删除标记，条件未满足不得照抄。`:600–609` 的命令生成仍可能输出没有子命令的 `git -C <root>`；同样，前例整份 checkout 仍会覆盖目标独有内容。两项是已知命令限制，**未修程序**；本次只验操作指引，不把程序限制误记为新验收失败或已修复。
- **可安全整份替换**：仅单边新增、逐项核实获准时，可用 `:592–611` 对明确路径取回和提交的示例。`:746–749` 要求核对实际提交，原验证者复核合并版、PM 接受且交付满足后才收尾，重查 0 不证明成功。`references/protocol.md:558–564` 与 `references/troubleshooting.md:1291–1317` 示例、表格及操作段同向；`tests/smoke.sh:24684–24693,24933–24944,25060–25083` 所用更新短语、重查命令和单行 Git 示例仍在，未执行这些测试。

**取证**：独立检出 `/var/tmp/p550-review-r3.BH0fL1`，`git --no-optional-locks status --short --branch` 前后只有 `## HEAD (no branch)`。`git rev-parse HEAD HEAD^{tree} task/P550-development-merge-authorization-apply` 和差异结果：

```text
74afbd4d0d90174d8a954368f04f13402b85fdde
9a865db000105dc8ee2f280c05bf2fc70460f111
74afbd4d0d90174d8a954368f04f13402b85fdde
$ git diff --stat 3bd93cb1 HEAD
 4 files changed, 53 insertions(+), 32 deletions(-)
$ git diff --check 3bd93cb1 HEAD
diff-check rc=0
```

实读差异仅上述三处文字、相应 printf 参数与作者报告。未改命令生成、流程、锁、退出或测试。第三轮增量 CRITICAL 0 · WARNING 0 · SUGGESTION 0。未重跑校验、语法或任何产品、测试、容器、锁和 ledger-ban；未写中央记录。

### 待 PM 核准的最短实测方案，不是运行记录

1. **先核隔离再单次运行**。沿用 `docs/team/reports/V227-dev3.md:553–568,586–587` 的全容器方式。PM 准备匹配上述提交 H、树的独立本地克隆，宿主新私有目录仅挂 `source:/work:ro`、`evidence:/e:rw`。用 `distrobox-host-exec podman`、V227 固定镜像、禁拉取、断网、私有 PID/IPC/UTS、空环境、私有 HOME/XDG/TMPDIR=`/e/t`，不挂现用仓库、用户目录或外部锁。只读核对镜像、挂载、工具、源码及驱动摘要；不符即停。不给锁路径、跳锁或继承标记，不跑 smoke，不请求机器锁；按 `cmd-review.sh:1075–1084,1127–1132` 只用各私有发起仓 Git 公共目录的项目锁，从实际执行时的父进程、fd 6 和持有记录核实。
2. **原生 P550 一次**。私有发起仓 A 设临时项目配置、本人工作树身份和独立干净被验检出 D，均绑定 H；工作目录为 A 的 `.worktrees/dev-bob`，直接用 `bash /work/skills/teamsmith/scripts/team review P550 --dir /e/d --branch "$H"`，不是从旧安装调用后只把 `--dir` 指向候选。核对实际加载的 team、common、cmd-review 与候选摘要及执行者。唯一 `TEAM_GATES` 是下述一次性小样本，D 前后核提交、树和包含忽略项的干净状态。原生 `P550.md`、`P550-verify.log` 只在 A 的 `docs/team/reviews/` 由工具生成，保留原件及摘要交 PM；现用项目中央写权当前未授，若需中央正式入账须 PM 另定授权和留存方式，不手写替代。
3. **一次私有样本，不选 §10 整段**。另建独立私有仓 B 和干净被验检出，沿用候选 CLI，固定同一测试任务和 SHA。检查命令先 `false` 后 `true` 各一次，分别要求确实执行、退出 1/0 且正式判定 FAIL/PASS；每次返回立即在下一次覆盖前将 B 的原生记录和日志分别保存为 `FAIL.md`、`PASS.md` 和配套日志，记来源、SHA、命令、退出码与摘要；人工读两份清单，不能用退出码代替。样本内再取旧 merge/pr 各自退出 2、合并前记录与另有暂存产品、合并后晚到代码及 W1 三种提示的原始输出，比较检查前后 HEAD、索引及文件，禁止执行打印出的取回、合并或远端命令。只用私有历史构造输入，不动产品或仓内测试。预期失败外的异常、缺证或隔离不符即停，不重试。
4. **只留实际合并版本待证**：候选实测获接受且合入后，PM 再固定实际合并 SHA 和树，由本人按 3.2 在新干净检出核实实际落地差异、重叠指引和必要集成结果，保留两版记录。只复用未变文件与样本的有效证据；变动影响另核，候选 PASS、`--post-merge` 都不代替此项。PM 接受且交付满足才收尾，定稿确认另计。

## 第二轮 · 3bd93cb1 · NEEDS-CHANGES

**R1–R5、W2 已修正。W1 仍有一处会误导实际提交的指引，暂不合入。** 不是因为提示长，而是即使逐项核过记录并获准补交，打印的整条命令也不一定适用。只需限定可照抄的情形，原判定与命令生成不在本次修改范围。

### CRITICAL · W1 的剩余问题

`skills/teamsmith/scripts/lib/cmd-review.sh:725–749` 与 `references/troubleshooting.md:1298,1313–1315`。反例为静态推演，未执行 Git 示例：

- 任务合并后，任务分支与开发目标分别在同一既有记录上追加不同条目。只有该记录晚到，PM 已核实并获准补其中的新条目。`:545–554,662–669,681–685` 可把它同时列为晚到记录和两边都有新内容的路径。`:726` 说不要机械覆盖，但 `:729` 并不因路径重叠而返回，`:740–747` 又说核实获准即可按下方命令取回。`:592–610` 对同一路径打印整份 `checkout` 再提交，并非只补条目；照抄会覆盖目标独有内容。参考表同样先指示原样执行，`:1306–1307` 才说不得覆盖。
- 若唯一变化是删除一份分叉前已存在的记录，`:668–669,742–747` 只传 `drop:`。`:600–609` 无条件先打印 `git -C <root>`，只有 `keep` 非空才接 `checkout`，此时直接接 `&& git -C <root> rm -f ...`。第一段没有 Git 子命令，不能承诺照抄就会提交。且 `:749` 在取回前已经返回 0，`:547` 的同版判断也排除了删除项，不能以复查为 0 保证已取回。`tests/smoke.sh:25058–25082` 的成功例有新增文件，不覆盖此分支。

**BLOCKED: 请 PM 交原实施者仅修正 W1 指引。** 在命令前和参考表将原样使用限定为已核实获准、可安全整份替换且非纯删除；路径重叠或纯删除不要照抄，交获权人员按实际差异处理。删掉保证重查收敛的措辞，保留核对实际提交、原验证者复核与 PM 接受。不改输出命令、返回值或测试。晚到代码 `:718,722,734–735` 已先核授权及新版独立验收，记录 `:706–708,740–746` 已说明取回授权及合并版复核，长短本身不构成问题。

### 其余修订与关联影响

| 项 | 第二轮原件及判断，路径相对 `skills/teamsmith/` |
|---|---|
| R1 | `references/protocol.md:639–646`、`references/troubleshooting.md:484–487`、`references/workflows.md:380–383` 已撤去 PM 选边、重建和整批提交例；任何产品文件冲突均停，任务分支由获权人员解决后独立复验。 |
| R2 | `references/protocol.md:50–56,581–599`、`templates/AGENTS.section.md.tmpl:102–104`、`templates/pm-prompt.md.tmpl:82–84` 明确验合并版、PM 接受和交付后才关闭，不再重复合并，定稿另需确认，工具本身不验合并 SHA。 |
| R3 | `references/migration.md:138` 已拆分，只有推送授权时停在开单前。 |
| R4 | `SKILL.md:99–116`、`templates/pm-prompt.md.tmpl:96–110` 在准备检出前结清记录，合入前重查，换版须补验；`references/protocol.md:520–541`、`scripts/lib/cmd-review.sh:367–378` 先提示不代交，再给同批路径命令。 |
| R5 | `references/protocol.md:570–580`、`references/workflows.md:251–272,290–300,387–402` 及启动、日常第 5 步拆分路线。示例两次均为 `task/T1.2-api-health`；同版独立通过、PM 核证据和另有平台权限才走平台合并，未跑或失败停，403 限制未丢。 |
| W2 | `references/protocol.md:601–603,627–631` 仅保留历史时要求祖先关系，squash 查实际内容和原验证者证据。 |

### 第二轮核对证据及 Final assessment

只读检出 `/var/tmp/p550-review-r2.ZqZKNX`，`git --no-optional-locks status --porcelain=v1 --branch` 前后仅 `## HEAD (no branch)`。`git rev-parse HEAD HEAD^{tree} task/P550-development-merge-authorization-apply` 依次为：

```text
3bd93cb18f238dbcf5d2cfdbf76ff850edc156cc
edd66e537846d9607555820ef79b539b3cec9a1e
3bd93cb18f238dbcf5d2cfdbf76ff850edc156cc
```

`git diff --stat 39f5dbfe HEAD`：`9 files changed, 222 insertions(+), 166 deletions(-)`。核过 8 份原产品文件及作者报告，脚本只改提示和注释。`git diff --check 39f5dbfe HEAD`、`bash -n skills/teamsmith/scripts/team`、`bash -n skills/teamsmith/scripts/lib/cmd-review.sh` 串行均无输出、退出 0。未改方案、规格、执行路径、判定及测试；沿用首轮整体校验，未重新执行。首轮各场景未变部分沿用，7 项复审 6 项解决，剩余 CRITICAL 1，WARNING 0，SUGGESTION 0。未运行产品、测试、锁、安装或真实命令示例，2.3、3.2 未验，3.1 尚不通过，不安排实跑。

## 首轮 · 39f5dbfe · 原始记录

**静态审查不通过，不应合并 P550 `39f5dbfe`。** 日常指引中的授权判断基本正确，但按具体步骤仍可能由 PM 选取并重建依赖文件、在未验合并版时关单、只获推送许可就开 PR，或在未核实候选前继续合并。另有先验后补记录的顺序问题。以下是原文和代码路径推演，不是实际运行结果。

agent: dev-bob   status: NEEDS-CHANGES   time: 2026-12-17T03:11Z
branch: `task/V231-development-merge-authorization-verify`   PR/MR: -

## Deliverables

仅 `docs/team/reports/V231-dev-bob.md`。依据 D294–D297、P550、已接受的 `docs/team/reviews/authorize-development-merges-proposal.md`、该变更设计 §§1–4 和两份新条款。下文产品路径相对 `skills/teamsmith/`，行号均属候选。验收人为非实施者，V230 的方案意见不作产品证据。

## OpenSpec assessment

固定检出和本人工作树均无 `.pi/prompts/opsx-verify.md` 和 `.pi/skills/openspec-verify-change/SKILL.md`；按 `references/openspec.md` §6 作等效审查。对照现行 `init-skill/spec.md:10,87,177,618–766` 的首次使用、分工和刷新规则，以及 `verification/spec.md:13–131,522–596,2244–2331` 的独立检出、结果、委派、合并后验收与定稿条件。

| Dimension | Score | Evidence |
|---|---|---|
| Completeness | 13/13 文件已核；未完成验收 | 清单仅勾 1.1、1.2、2.1、2.2；下列反例影响这四项。2.3 未运行，3.1 已静态逐项核对但不通过，3.2 尚无合并版本。 |
| Correctness | 7/7 场景已推演，存在反例 | 以下 I1–I4、V1–V3 对应两份新增条款的原顺序；未以文字命中判通过。 |
| Coherence | 不一致 | 完整判断与执行顺序、失败处理、旧命令迁移及关单简例冲突，见 R1–R5。 |

## CRITICAL

1. **R1 · 仍指导 PM 自行解决产品冲突。** `references/workflows.md:268` 把冲突交给 `references/protocol.md:618–630`；那里明授 PM 做“机械处理”，具体示例先 `checkout --theirs -- pnpm-lock.yaml`、重生成再 `add -A` 提交，后文才禁止需要产品或设计决定的冲突。两边恰好都改了依赖时，照做会把非授权人员重建、未独立验收的文件带入目标。`references/troubleshooting.md:483–487` 也在停止条件前给出整批提交。**最小改法**：删去 PM 选边、重建及整批提交的指令；冲突处理开头即说明产品文件冲突停止，获权人员在任务分支处理，新版独立验收，无人有权则记录阻塞。不要以是否另需产品决策为界。
2. **R2 · 合并后可以直接关单。** `references/protocol.md:50–54` 的短流程是落地后 `Then close`；缺原验证者复核、PM 接受及必要交付。该命令不是单纯关窗口：`scripts/lib/cmd-review.sh:1841,1871–1885,1903–1908` 默认写 `done`；`scripts/lib/common.sh:5755–5762,6057–6062` 看到既有候选 PASS 就可放行，不核合并 SHA。因此 §8e:576 的 “tool checks step 3” 也不能兜底。`templates/AGENTS.section.md.tmpl:102–103` 甚至在已合并、已复核之后再写 PM `merges`。**最小改法**：简例在 `close` 前补齐三条件或指向 §8e；明示工具只查部分证据；共享摘要删去第二次合并。`templates/pm-prompt.md.tmpl:82–84` 的定稿入口也须由 PM 接受原验证者合并版通过证据，再加独立确认，不是由验证者本人接受。
3. **R3 · 旧 `pr` 迁移把两项远端权限写成任选其一。** `references/migration.md:138` 写 `only with separate authorization to push or open, push the branch ... and open the PR/MR`。若只许推指定任务分支、不许开单，前半句成立，后半句却会越权。与同表 :137、`scripts/team:181` 相反。**最小改法**：拆成两项分别按已获授权执行，缺一项停在该项前；不因任一权限推导另一项。
4. **R4 · 记录处理排在固定和验证之后。** `SKILL.md:99–116`、`templates/pm-prompt.md.tmpl:96–104` 第 4 步已经准备检出并委派验 A，到第 5 步才首次要求“固定之前”结清记录。即使报告已提交，另有未提交的证据文件仍可触发此顺序。`scripts/lib/cmd-review.sh:367–378` 先给两条命令，:376 才说明另有产品工作或部分暂存不一致时不得照抄；`references/protocol.md:523–541` 同样先称可复制。**最小改法**：在两份第 4 步准备检出前放结清记录的动作，第 5 步只重查及处理 A→B。把混杂、部分暂存或待处理产品时停手交还的提示放在第一条可执行建议之前，保留同批路径、署名和重查。
5. **R5 · 远端必经和验收失败没有在简例中切断下一步。** `templates/pm-prompt.md.tmpl:107–109`、`references/protocol.md:565–568` 刚说不能绕开平台，随即统一指示本地 squash + commit；后者还以旧 `--push`/`--pr` 描述后续操作。`references/workflows.md:251–265` 把不合格笼统指向补授权；:387–392 展示的任务分支是 `task/T1.2-api-health`，准备检出用的却是 `task/T1.2-api`，`review` 下一行直接合 PR。若检出错版被 `scripts/lib/cmd-review.sh:1022` 拒绝，独立的下一行仍是平台合并，并无新的证据或 PM 接受。**最小改法**：本地与平台先合分成互斥路线；缺验收就补验，缺授权才补授权。§H2 统一分支、标明验证者与 PM 交接，只有对同一版独立通过且 PM 已核证据与授权才到平台合并；失败或未跑停下。保留 §F 现有 403 限制。

## WARNING

- W1 · `scripts/lib/cmd-review.sh:718,722` 首条诊断先说必须重合，前提写在其后的括注；:734–735 的修法顺序才正确。:740–748 仅记录分支还写“取它”“不需要重跑门禁”，未区分免重跑整套与仍要复核改变后的实际版本；`references/troubleshooting.md:1298,1309–1312` 先说照抄，后补复核。建议先说核授权、独立验新候选再出现重合短语；取记录前明确只处理已核且有权提交的记录，形成新提交仍由原验证者核实，不能以重查返回 0 收尾。保留现有诊断短语和返回值。
- W2 · `references/protocol.md:583–585,609–615` 前面明说 squash 后任务提交不是祖先，后面却要求祖先检查返回 0。按本地标准路线完成交付也无法同时满足。将该判据限定于保留祖先关系的合并，squash 对照实际落地内容和原验证者证据，沿用 `references/troubleshooting.md:477–482` 的界限。

## SUGGESTION

None.

## 场景判读：事实与单项反例

事实基准：D296、D297 及本项目 `AGENTS.md` 明确 `dev` 仅日常集成、`main` 仅发布，另授 `public/dev` 同步。P550 是已获实施授权的在途任务，固定检出是任务提交而非目标工作树；没有本次实际合并目标的现场核对、独立通过或 PM 接受证据。**本次停在验收，不适用默认合入**。下列正例假定补齐这些条件，反例仅更换所述事实，未执行任何示例。

| 场景 | 候选原件与决定 |
|---|---|
| I1 用途 | `SKILL.md:126–142`：在途任务符合全部条件，本地干净合入专用开发目标，不再请示或加设置。仅改名 `integration` 或 `main` 且用途不变，决定不变；`dev` 兼发、用途未知、只知保护标记或 VCS、实际目标不符均停，不猜测切换。 |
| I2 范围 | `SKILL.md:130–142`、`templates/AGENTS.section.md.tmpl:20–27`：只批提案、越界、重大风险、暂停、逐次批准任一项都不能按默认合入；仅推进允许且不受影响的工作。平台必经不能先本地合，见 R5。 |
| I3 权限 | `SKILL.md:142–150`、`references/workflows.md:276–313`、`references/troubleshooting.md:491–500`：去掉同步授权，允许本地先合仍止于推送前，交付必需则任务待办。只授同步不含其他目的地、开合单、删除、发布或生产，凭据和 `--yes` 不补权限。403 不换路线；仅在项目允许且本地合、推送、评论、关单各有依据时方可走备用，见 R3。 |
| I4 启动与采用 | `../teamsmith-init/SKILL.md:52–56` 在原问题记录已知约定；`scripts/lib/common.sh:3199–3209` 启动传项目值，`cmd-project.sh:560,577–580` 共享模板用 `main` 不能决定用途。`references/migration.md:25–74,227–234,255–261,387–388`：对照实际 CLI、链接或副本、项目与任务分支文件和会话读入版本；旧限制冲突不能自动放宽。已有配置 bootstrap 不刷共享规则，普通 init 跳过旧 PROTOCOL，刷新须另批、先私有预览并保护标记外规则；升级仍分四步逐命令授权。`scripts/team:177–187` 两旧命令共用拒绝分支、仍写 `exit 2`，实际输出未验。短步骤见 R2–R5。 |
| V1 PASS | `cmd-review.sh:1806–1809` 仍核 diff、报告，新增版本、证据、评估、授权和交付；仅自验、缺证据、未验完、换版均不能合。:303–306,357–379 只查记录，`add` 和 `commit --only` 对应同一 `rels`，普通路径下另有已暂存产品不在列表；此时应交还，不代交或重置。验 A 后只补报告成 B 也查实际差异，在固定 B 由非作者补验影响并列沿用证据，PM 重核 B；重查记录不能代替。顺序见 R4。 |
| V2 失败 | `cmd-review.sh:1492–1508,1587–1607,1755–1766,1809–1824` 区分未运行、未完成、产品问题；前两类补足条件再独立核实，不归咎产品；超时、跳过、未配置和事前拒绝都不放行。产品修正交获权执行者，不能由 PM 自改；操作反例 R1、R5。 |
| V3 复核 | `cmd-review.sh:717–748`、`references/workflows.md:257–273,305–318`：晚到代码是新候选，授权与独立验证在重新合入前；检查本身或旧 PASS 均不能代替原验证者对实际合并版的复核。PM 接受通过证据且交付满足才 done 或默认 close，定稿另需确认。反例 R2、W1、W2。 |

## Verification evidence

固定检出 `/var/tmp/p550-review.EIw2xc`，以下命令在该检出取证：

```text
$ git --no-optional-locks status --porcelain=v1 --branch   # 检查前后相同
## HEAD (no branch)
$ git rev-parse HEAD HEAD^{tree} task/P550-development-merge-authorization-apply
39f5dbfee6087e948792180d97d2449da1351c9e
530e34f69ec146fbb4be58952efa10c527fbe3fc
39f5dbfee6087e948792180d97d2449da1351c9e
$ git diff --stat 1536f2a0 HEAD
 13 files changed, 365 insertions(+), 87 deletions(-)
$ git diff --check 1536f2a0 HEAD
$ bash -n skills/teamsmith/scripts/team
$ bash -n skills/teamsmith/scripts/lib/cmd-review.sh
# 上三条各无输出，rc=0
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate --all --no-interactive
✓ change/authorize-development-merges
…
✓ spec/writing-discipline
Totals: 23 passed, 0 failed (23 items)
# rc=0；仍有长条文与 Purpose 占位警告，按 D226 不重跑单项严格检查。
```

`git diff 1536f2a0 HEAD` 核对范围：两份 SKILL、三份模板、四份参考页、上述两脚本、变更 tasks 四个勾选及 P550 本人报告。两个脚本差异仅提示输出与参数，未改判定、返回、锁或记录字段；未见范围外文件。`tests/smoke.sh` 静态核对：3516–3519、4441–4443 的拒绝与 403 短语不证明实际退出 2 或授权；6692–6697 后次覆盖前次记录；12654–12716 分工检查所读的阶段、后台委派段未改；24067–24080 查 add、署名、重查与只读，不证明 commit 安全；24700–24704、24982–24985 的重合短语仍在。§34、34d 相关排队、未运行原因分支未改。以上均非测试运行结果。

## Final assessment

- Counts: CRITICAL 5 · WARNING 2 · SUGGESTION 0.
- Readiness: **BLOCKED: P550 需由 PM 交原获权实施者修正上述指引；不得按本候选合入或定稿。** 不改判定、测试或现行项目配置。
- Unverified applicable checks and reasons: 任务书只准静态核对。未运行 `team review`、实际 FAIL/PASS 清单、旧命令、模板渲染、Git 示例、安装、模型或任何测试；未观察远端操作或合并版，未写中央记录。Ledger ban: NOT RUN（同一禁令，无 hits 或退出码）。Flip evidence: 本次为独立文字审查，反例均为推演，非缺陷修复实跑。
