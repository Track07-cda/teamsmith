# V241 · 合并后补交记录提示独立审查

**NEEDS-CHANGES。快捷写入命令已删，分类和退出路径未变；普通新增时提示漏了谁有权补交，测试会把读日志失败或此前已启动验收判作通过，作者还把中间稿当成了原检查。建议先退 P563 修正，不启动实测。**

agent: dev-bob · phase: verify · 2026-12-17 · branch: `task/V241-safe-late-record-guidance-review` · PR/MR: -

仅交 `docs/team/reports/V241-dev-bob.md`。下文旧行号取 `04c9a695`，新行号取独立检出 `4b0b3c54`；脚本和用法相对 `skills/teamsmith/`，变更稿相对 `openspec/changes/safe-late-record-guidance/`。只读源码推演，不是运行结果。

## CRITICAL

1. **C1 · 核准内容不等于授权提交。** `scripts/lib/cmd-review.sh:711–720` 只有“只补经核准的实际差异”。反例：任务只加报告，内容已认可，读清单的人无权往目标提交。不会经过 677 的“先查授权”或 698 的“交获权人员”，旧版 740 的确认授权也已删。找不到合入依据时 623 只说不证明合并，仍接同一操作提示。与修订条文 429、设计 25、`references/protocol.md:561–563` 不一致。把 716–717 改为由有提交权限的人逐项核对，依据或权限不足就停下交还，只补批准差异。679 的“只补”也应明确限定记录：只有产品解冲突路径时 682 会直接返回，不能把核对产品内容读成 PM 可自行补差异；同步 `references/troubleshooting.md:1318–1320` 的示例。无须新增判断。
2. **C2 · 两段都会把日志读错记成通过。** `tests/smoke.sh:24838–24844,25089–25095` 的 `grep -qE` 除命中外一律 `ok`；文件消失或 I/O 错误返回 2，也会报“旧写入行及残句消失”。别的正向断言不代替这一项。且单独留下 `git -C <根>`、独立 `git checkout …` 或 `git commit …` 行均漏过。保留能识别原链与纯删残句的判据，按整行识别写命令及空首段，别误伤 677 的只读 diff；只让真正未命中通过，读错报错。无需解释任意 shell，仍须独立阅读完整原文。
3. **C3 · 验收启动过也可全程显示“未变”。** `smoke.sh:25072–25079` 主仓确实经 `init --gates` 传入 `touch …; exit 7`，并非仍为 `true`；`cmd-project.sh:512–530`、`templates/config.sh.tmpl:59` 写入双引号值，`cmd-config.sh:450–451` 允许该命令，普通验收在 `cmd-review.sh:1408` 才交 Bash。问题在观察端：`25139–25150` 仅比相等，首次快照在 25331。若 25188 已意外调用并忽略返回，标记一直存在，⑥五次都是 `ran == ran`。`reviews/*` 也没预置已有验收正文：`cmd-project.sh:554–567` 只建目录及隐藏文件，无法发现“仅在原件存在时覆盖”。至少在主仓首次检查前放一份已知的私有旧记录并核原文，要求标记确实不存在而非两次相同。`--gates` 中路径应作为一个参数引用，避免带空格的临时根使 `touch` 写错地方。其他仓的 `true` 不能拿来证明未运行。
4. **C4 · 原检查清单失实，且第三份报告少了准备前的参照。** `docs/team/reports/P563-dev3.md:22–27,61–62` 称原 48①、50①、50③ 分别已有 3、3、3+2 个反向检查和 `p95_commit_only`。这些见中间稿 `c65e87b3:24862–24864,25159–25161,25230–25232,25245–25246,25082`，不在基线；纯删和混删也是新增。旧 25296–25297 核的是上次提交仍为目标最新提交。新 25421–25426 先取文件、暂存才首次记 HEAD；若准备阶段多提交了别的路径，第三份仍为 `A ` 且检查前后 SHA 相同，也会通过。按设计 38 在准备暂存前记目标 SHA，重查后与该值比；不要恢复旧标题依赖。按下表重写作者清单，不能以新增检查数抵消缺口。

## 两段完整对照

按源码正常成功路线计数，非实测：48 原 45 处 `assert_*` 加 3 处准备成功，两个断言各随 3 个选项执行，合计 52；新 53。50 原 37+5 项准备与①–⑤、⑥ 20 项，合计 62；新 ①–⑤及准备 45+5+3，⑥ 33+5 次状态比较+5 次命令检查，合计 96。未把函数定义另算一次。**只允许撤掉 1+8 个旧命令断言**，不把它们记为执行通过。

| 基线 `smoke.sh` | 新位置与核对 |
|---|---|
| 48 原 24803–24861、24865–24971 | 准备、刚合入、追加与新增两路径、0、代码反例、主 HEAD、隐藏比较的反向对照、陈旧分支与收敛、碰撞、互斥、分支缺失均保留。24862–24863 是一条**要求**完整 checkout 的断言，现换 24869；24870 是新增。旧 24864 重查换 24871–24872，限定后续指引，不再由标题冒充。 |
| 50 原 25062–25158、25183–25221 | ① 分列冲突和报告、隐藏合入依据得 1 的反例、①b 收敛、② 代码、④ trailer、⑤ 多候选均在；25114、25209 只换说明，仍查“记录有更新”。25198 另查无写命令。 |
| 50 原 25159–25182 | ③ 原为代码单项，现 25257–25267 先测单增报告，再带报告加代码；原 5 个判断在 25273–25277，新增 25278–25280。不是两次原样重跑。 |
| 50 原 25234–25256 | 仅 25236–25239 的行数、checkout、链、commit 和 25245 执行结果退休。25335–25357 保留前后 0、第二份正文、只含该路径、无关产品仍暂存、无更新、无关冲突与原合入 SHA；另点名报告及不再列它。自行准备的提交不证明执行过产品建议。 |
| 50 原 25258–25300 | 仅 25286–25287、25290 的模拟打印与执行结果退休，原两处 `bash -c` 均已删除。25294–25295、25298–25300 在 25431–25436 保留更新、精确路径、仍暂存；25296–25297 见 C4。纯删、混删与同名草稿插在第二、三份之间，不是原对照。 |

## WARNING

- **W1 · 原件不足以逐次复查。** `smoke.sh:25147–25150` 五次写同一个 `p95-state-after.txt`，保留目录也只剩最后一次；两次 `cat` 的返回值不参与判断，两个读取都失败可得到两个空串。用每次已有的 before 文件名派生 after，直接比较文件且读取失败即失败。25165 新增的分叉前准备还调用 `25084–25087` 静默全量提交，失败会让三个“原已存在”前提失效。改用已有按路径提交助手列三项即可；不要扩大到不相关的老准备。
- **W2 · 同名行可在错误位置满足断言。** 25367–25369 只排除 OLD-TWO，多列第二份已提交报告仍过；25405–25408 在全日志找行，OLD-THREE、NEW-FOUR 若只出现在重叠提示而漏出待核清单也会过。按已有标题分开看清单与重叠两组，核纯删只有 OLD-ONE、混合清单五项、重叠恰为 OLD-THREE 与 NEW-FOUR。原始快照仍须读正文，不能由 `MM` 或 `??` 推出内容正确。

## SUGGESTION

- 两个无写入检查逐字相同，但 50 可单独选择，不能直接借 48 的定义。若写权仍限两段，保留段内独立性；删 25243–25244 重复标题，⑥ 的五次重复 `cd`、`env`、调用可沿用 25083 的 `p95`，不另造命令解析或运行入口。

## OpenSpec assessment

两处检出均无生成的 verify 提示和技能，按 `references/openspec.md` §6 等效核对。已读完整变更、现行 `verification/spec.md:1346–1733,2527–2550`、D295/297/304、批准记录、P559 与 V239 W1/S1。修订稿 9、145–151、185、191、247 只放行上述旧命令检查；402–452 保留原三种决策并追加四种行为。

| 维度 | 静态判断及依据 |
|---|---|
| 完整性 | 六文件符合明授，`tasks.md` 仅勾 1.1–1.3，C1–C4 使其不能全收；2.1、2.2 未勾、未执行。 |
| 正确性 | `cmd-review.sh:445–482,498–583` 比较不变。单侧新增或修改仍须不同于分叉、目标历史未用过才按原规则列出；退回分叉版或已取过不算。无可识别合入提交且有共同祖先、目标未动该路径时 564–566、623 回落到目标最新提交、明说不证明合并，纯记录 0。两端同名草稿、暂存和未暂存均不参与提交比较，不能由此推断可覆盖。 |
| 一致性 | 585–605、659–720、937–947：祖先或无新增 0，解冲突另列，只有记录仍 0；代码、其他非记录或不确定差异 1，记录和删除标记照列；分支无法定位 2。只读入口直接返回，未进入普通验收。无写命令；只读 diff 和带任务号重查保留。授权缺口见 C1。 |

- 纯删：分叉与合入均有 OLD-ONE，任务缺失，547 不把缺失当作已取，552–554 归入晚到，640、714 标删除；第二份已在目标，第三份尚不存在。混删时目标另改 ONE、删 TWO；491 在任一侧不存在时不报重叠，但并不删清单。双方追加 THREE、同名新建 FOUR 各有不同内容，493–495、698–699 分列重叠。另增报告与未跟踪同名草稿不应互相替换。
- 25339–25347、25378–25391 的 `add -A --` 与 `commit --` 限指定路径；两组 C 排序应为 NEW、THREE、TWO、reports 及 NEW、ONE、THREE、TWO。后续目标准备提交标题均不以 `P95:` 或 `P95 ` 起头，也无 `Agent:`，不会替换 25184 的依据。第三份仅暂存不进目标历史，仍应按路径列出。以上均非实际 Git 结果。
- 原 PASS、失败与未完成决策见 1782–1794，合并前同批路径与 A→B 补验见 367–378，均未改。`protocol.md:544–575`、`troubleshooting.md:1326–1343` 已撤补交捷径，保留原人复核、PM 接受和交付；检查不是补交、独立验收或远端许可。`protocol.md:557–559` 仍把比较简写为 `main..task`，不应据此认定始终用最新目标；建议按 1306–1310 的说明先写合入版、找不到才用目标最新版。

## Verification evidence

```text
$ git -C <固定检出> rev-parse HEAD HEAD^{tree} --is-shallow-repository
4b0b3c54d5c87287fea6c0220d09ddb1de9512c8
2bb3821510f65125cec6333f35747e5057e8299c
false
$ git -C <固定检出> --no-optional-locks status --porcelain=v1 --branch --ignored
## HEAD (no branch)   # 审查前后无文件
$ git rev-parse task/P563-safe-late-record-guidance-apply
4b0b3c54d5c87287fea6c0220d09ddb1de9512c8
$ git merge-base 04c9a695 4b0b3c54
04c9a695d059f02922e2cb176a84ef025e034e21
$ git diff --numstat 04c9a695 4b0b3c54
66  0  docs/team/reports/P563-dev3.md
3   3  openspec/changes/safe-late-record-guidance/tasks.md
13 13  skills/teamsmith/references/protocol.md
19 20  skills/teamsmith/references/troubleshooting.md
20 49  skills/teamsmith/scripts/lib/cmd-review.sh
215 79 skills/teamsmith/tests/smoke.sh
$ git diff --check 04c9a695 4b0b3c54
rc=0，无输出
$ git diff --cached --check
rc=0，无输出；暂存仅本人报告
```

## Final assessment

CRITICAL 4 · WARNING 2 · SUGGESTION 1。静态审查已交付，候选不通过。请 PM 交原实施者修正，保留本轮结论，复核新差异后再决定是否实测。未写中央记录或改候选。

- Flip evidence：本轮未跑。`V231-dev-bob.md:118–124` 是旧 T3–T6 的 0/0/0/1 及两端不动；旧候选至本基线 `cmd-review.sh` 差异仅在 1363 附近。仅相同输入可沿用旧 T4、T5 原文；单项重叠不能冒充混删，同名草稿及部分暂存没有旧实测。绝不执行旧输出或会执行它的旧 50。
- `section-select.sh:388–428,800–810` 与 `section-paths.tsv:15,71,120,168–176` 静态推得 0、0b、0c、0d、2、12b-h0d、42、43、45、46、48、50，非实际运行清单。50 无对 48 的依赖。将来须另授并核实专用磁盘临时根、私有终端连接、私有主锁及同目录隐藏伴随锁；`smoke.sh:183,569–571,882–930,1499–1508` 表明只跳排队仍登记运行。
- 本轮任务书只准静态阅读与 Git 差异检查。产品、示例、任何测试、选段、校验、容器、终端、锁、实际补交、合入版本均未运行或验证。Ledger ban: NOT RUN（同一限制，无 hits 或退出码）。

## 第二轮 · `801ca420` · 2026-12-17

**NEEDS-CHANGES：提示和原检查清单已修正，第三份报告应列六项。仍有一处测试错误：提取日志失败也能把“没有重叠”记为通过。建议只修第 50 段的结果读取，再决定实测；无需重改产品。** 上轮 `486b895a` 结论仅针对 `4b0b3c54`，原文保留。以下行号均指新候选，除非注明基线。

### 必修 · R2-1（W2 的新增读取路径）

`tests/smoke.sh:25173–25178` 用 `awk | sort` 取两组，25397、25399、25439、25441、25473 把命令替换直接当 `assert_eq` 的字符串参数。第 16 行虽有 `pipefail`，1164 只比较字符串，拿不到提取的退出码。具体反例：只在 25399 这次 `awk` 读取失败，未产生任何行，排序输出为空；实际与预期都是空串，仍记通过。25398 的 `assert_not`（1160）本身也不区分未命中与读取失败。若整份日志持续丢失，25395、25400 等会报错，**不是**所有读错都能让整段通过。非空组通常会因缺行不等而报错，但输出完期望行后再出错仍会漏判；25432–25442、25472–25474 的预期排序也没核返回值。

最小修法：在第 50 段当前 shell 先用带状态判断的赋值取各组，失败直接 `bad`，成功才比较；不能在命令替换内累加 `FAIL`。纯删无重叠标题与空组查一次即可，读取错误与无标题分开判。固定预期可按 C 顺序直接列出，或保留排序并检查其返回值。无需改全局断言或再建测试段。

### 逐项复核

| 上轮 | 本轮证据和结论 |
|---|---|
| C1 已修 | `scripts/lib/cmd-review.sh:679–681,717–720` 两处均指定有提交权限的人，依据或权限不足停下交还；只补核准的记录，PM 不自行修产品。`references/protocol.md:557–573` 先合入版后回落，`references/troubleshooting.md:1318–1321,1327–1343` 同步。相较上轮产品仅改这两处提示，没有改分支选择、路径判定、退出值或授予远端权限。 |
| C2 原错误已修 | `smoke.sh:24838–24848,25094–25104` 只让 grep 返回 1 通过；0 与错误均记失败。旧整行、空首段、独立 checkout/commit/rm 能被匹配，现有正文中的只读 diff 不会命中。新引入的两组提取另见 R2-1。 |
| C3 已修 | 25076–25084 通过 `init --gates` 传含单引号路径的命令，核私有配置；114–116 清除继承的 `TEAM_GATES`。`cmd-config.sh:104,270,355,450` 该键可含单引号；`cmd-project.sh:512–530`、`templates/config.sh.tmpl:59` 写到双引号值内，`scripts/team:111` 经 `common.sh:1000–1025` 读取，普通验收才到 `cmd-review.sh:1409` 的 Bash，合并后检查在 939–948 先返回。25184–25194 分叉前写入并提交真实验收路径 `reviews/P95.md`（对照 1626），25358–25361 在⑥首次检查前要求旧正文正确且标记不存在，因此①或②留下的启动标记也会失败。25130–25150 五次前后均记录两端验收正文和标记。仅为静态结果，未证明实际加载或启动情况。 |
| C4 已修 | `docs/team/reports/P563-dev3.md` 已明确更正中间稿。逐条核 `04c9a695`：仅退休 24862–24863 的 1 条、25236–25239 与 25245 的 5 条、25286–25287 与 25290 的 3 条。旧 24864 后续重查在 24875；旧 25234、25246–25256 的两次返回值、正文、提交范围、无关暂存、收敛、冲突与合入依据在 25365–25386；旧 25294–25298 的四项在 25471–25479，目标 SHA 于 25461 取自暂存前。其余原对照未删；按上轮同口径静态计数 48 为 53、50 为 53+46，非实测通过数。 |
| W1 已修 | 25105–25110、25192–25194 只提交三份旧记录和原验收正文；25155–25171 按每个 before 派生独立 after，分别检查两次读取结果。五组不会只剩最后一份 after。 |
| W2 内容已修，读错仍待修 | 25173–25178 分别从两空格标题开始，遇下一条同级说明停止，只收六空格路径。25396–25399 纯删只列 ONE 并标删除；25432–25442 混合清单与重叠分开比较，25445–25456 核工作区、暂存与同名草稿正文。读失败见 R2-1。 |

**第三份报告不是唯一待补项。** 25404–25426 之后未再处理这五项。目标另改 ONE 而任务已删；目标删 TWO 而任务改；双方分别改 THREE、新建 FOUR；另增报告仍只有同名本地草稿。按 `cmd-review.sh:491–495,525–554` 仅 FOUR、THREE 报重叠，五项都列出。25459–25468 又在任务提交 `P95-dev-extra2.md`，目标只暂存，目标提交历史里没有，第二份报告则已在目标。故 25472–25474 的固定五项加第三份正确：C 顺序 FOUR、ONE `[删除]`、THREE、TWO、`P95-dev-extra2.md`、`P95-new-report.md`。依据不是从实际输出反推。

**可简化，非缺陷：** 25162–25171 可直接比较两份快照并区分不同与读错，当前两次显式读取已有失败处理，不要求为此返修。两段仍各自独立，⑥ 已复用 `p95`；未改变选段或隔离设置。

### 第二轮只读证据

```text
$ git -C <新固定检出> rev-parse HEAD HEAD^{tree} --is-shallow-repository
801ca4206329bbefd2a9b0464ff484984af8134b
7048c76082dea47f552c93f9be22eb970716f85e
false
$ git -C <新固定检出> --no-optional-locks status --porcelain=v1 --branch --ignored
## HEAD (no branch)   # 前后均无文件，任务分支 tip 同上
$ git merge-base 04c9a695 801ca420
04c9a695d059f02922e2cb176a84ef025e034e21
$ git diff --check 04c9a695 801ca420 && git diff --check 4b0b3c54 801ca420
rc=0，无输出
```

已读 `git diff 4b0b3c54 801ca420` 全文，5 个后续提交仅动提示、两份用法、测试和 P563 报告；`git diff --numstat 04c9a695 801ca420` 仍为原六文件，任务清单不变。第二轮仅追加本人报告。未运行产品、示例、选段、测试、校验、容器、终端、锁或旧输出，未准备运行材料；Ledger ban: NOT RUN（本轮限制）。两条需求的行为验收与合入版复核仍未执行。

## 第三轮 · `afd4af03` · 2026-12-17

**静态复核通过，R2-1 已修。可另行安排私有实测；尚未证明实际行为通过，也不是合并许可。** 保留 `486b895a`、`0a51e06c` 各自对应版本的结论。仅复核 `801ca420..afd4af03`：`75b455f5` 改 `tests/smoke.sh` 第 50 段三处，`afd4af03` 补 P563 作者报告，两者相符；此前产品、用法、其他检查及隔离范围未变，沿用前两轮审查。

- **读取失败能传回。** `smoke.sh:16,25173–25178` 的 `pipefail` 使 `awk` 读错或 `sort` 失败都能让函数返回非零。25396、25454、25461、25497 均单独赋值并立即取退出码，在当前 shell 非零记 `bad`，仅成功才比内容。即使失败前已输出正确路径也不通过。
- **没有重叠不再由空串证明。** 25403–25410 用一次非静默 `grep -E` 读完整日志：1 才表示没有标题，0 表示误报重叠，其他值报告读错。原来重复的空组断言撤掉，正常成功路线比第二轮少一次计数，不涉及基线 1+8 之外的退休。
- **五项与六项顺序正确。** 25443–25453 固定预期不再经排序生成。按 C 顺序，前四项 NEW-FOUR、OLD-ONE `[删除]`、OLD-THREE、OLD-TWO；五项末尾是 `reports/P95-new-report.md`，六项在它之前加 `reports/P95-dev-extra2.md`，因为 `dev` 在 `new` 前。重叠组仅 NEW-FOUR、OLD-THREE。25497–25503 比较全部六项，不能由旧五项代过。

```text
$ git -C <新固定检出> rev-parse HEAD HEAD^{tree} --is-shallow-repository
afd4af03233fae50965c25df006a53493ab74f66
af7866efe77b578734d425aafc4a0edfde74afbd
false
$ git -C <新固定检出> --no-optional-locks status --porcelain=v1 --branch --ignored
## HEAD (no branch)   # 前后均无文件，任务分支 tip 相同
$ git merge-base 801ca420 afd4af03
801ca4206329bbefd2a9b0464ff484984af8134b
$ git diff --numstat 801ca420 afd4af03
2  1  docs/team/reports/P563-dev3.md
47 18 skills/teamsmith/tests/smoke.sh
$ git diff --check 801ca420 afd4af03
rc=0，无输出
```

**下一步建议：** 另授后先核固定版本和专用磁盘临时目录、私有终端连接、主锁及同目录伴随锁均与在用项目隔离，再按任务 2.1 只选 48、50 并保留结果。按首轮列出的依赖核实际展开；读纯删、混合、第三份的完整原文和退出值，对五对快照、原验收正文、实际配置与无调用标记逐项核对。旧 T4、T5 限相同输入，只对照输出，不执行旧写入行；不把旧单项当混合实测。本轮仅追加本人报告，未准备实测材料，未运行产品、测试、选段、样本、校验、容器、终端或锁；Ledger ban: NOT RUN（任务限制）。

## 15:17 UTC 追加 · 2.1 仅准备

**已准备两份私有文件并核清旧样本来源；尚未查当前机器环境，未启动任何验证。下一步仅可在 PM 提供宿主独立源、批准后核身份。** 沿用上轮 `afd4af03`。本次 `git -C <固定检出> rev-parse HEAD HEAD^{tree}` 仍为 `afd4af03233fae50965c25df006a53493ab74f66` / `af7866efe77b578734d425aafc4a0edfde74afbd`，含忽略项的 `--no-optional-locks status --porcelain=v1 --branch --ignored` 前后仅 `## HEAD (no branch)`。

### 启动材料和边界

| 私有材料 | SHA-256 | 本轮实际核对 |
|---|---|---|
| `run.py` | `24f0101d442bd938c5407d78c7296d896bd279b691acf2611a0ec2b9f9ca2623` | `python3 -I -B -c '…ast.parse(p.read_bytes())…' <文件>` → `syntax OK`；未导入或执行驱动 |
| `source.sha256` | `ae24f8eb30bd8d8af69db33028b7d3fc98ad666d4d895d41087b52bef052e4b2` | 固定检出 `sha256sum -c <清单>` → 14/14 OK，末两项 `tests/lib/tmux-iso.sh: OK`、`tests/lib/tmux-cap.sh: OK`。覆盖 CLI、四份库、配置模板、smoke、选择器与表、Pi 加载器、四份测试库。 |

1. **仅身份。** 拟 `python3 -I -B -u <驱动> identity <宿主私有根> <驱动摘要>`。宿主根下 `source` 须是同版、同树、无远端、无外部对象的干净独立克隆。复用 V227、V231、V235 已用的固定镜像 `fb55302168c01d2e50308c69a69d55285b90b2e6fa2594ac6cc1a3290c7153ce`，这只证明此前有该镜像；本轮禁止检查环境。将经 `distrobox-host-exec podman` 查本地 ID，禁拉取、禁网、关闭代理继承、私有 PID/IPC/UTS，空环境。只挂源只读和本阶段新建的证据、两处系统临时目录可写；按设备及 inode、权限、空目录、仅 lo、PID 1、源码摘要复核，工具只查路径与可执行性。依赖 Python 3、Git、Bash、tmux、flock、Node/Bun、Pi 解析器、Perl、系统文本和进程工具等；真实用户目录、在用项目、终端及其锁均不挂入。身份阶段不运行选择器或测试。
2. **另批一次选测。** 要求本次 `identity.ok` 摘要及原绑定相符；`selected` 用同参数追加该摘要，另建三处空目录重核。为在启动测试前拒绝范围偏离，拟在本次授权中明确包含一次只读 `bash skills/teamsmith/tests/section-select.sh --select 48,50` 范围预览（无 `--out`，不执行段），仅 `decision=RUN` 且顺序恰为 `0 0b 0c 0d 2 12b-h0d 42 43 45 46 48 50` 才运行一次 `bash skills/teamsmith/tests/smoke.sh --select 48,50 --keep </dev/null`。若未批准预览也不启用该入口。`section-paths.tsv:15,71,120,168–176` 的前导与依赖、`section-select.sh:521–542` 的打印内容为依据，不是本次实测结果。没有其他样本或产品调用。
3. **证据。** 私有 HOME、TMPDIR、终端目录和锁目录各自新建；只在选测时将两项锁变量指向同一私有 `suite.lock`，伴随文件为同目录 `.suite.lock.machine`，不传 FAST、NO_LOCK 或持有标记。按 `smoke.sh:318,569–571,1499–1508,1958–1967` 核私有终端与持锁原文、两文件身份、实际 `sections.tsv` 和保留目录。驱动保留阶段命令、完整输出、退出码、原生逐项日志、五对 `p95-state-*`、私有配置和原验收正文；逐项退出值以原脚本实际捕获及断言为限，不从总数倒推未记录的值。任何失败留证停止，不重试。不会由身份成功自动接续选测。

### 旧输出对照方案

`sha256sum SHA256SUMS` → `55a796cb69ece08cf10bee69f7c3f978f69cacf6fca54f139bac11328d390df5` 与 PM 指定值一致；`sha256sum -c SHA256SUMS` 九份均 OK，末项 `sample.py: OK`。仅阅读脚本、两份原文、两份历史和四份状态；未执行脚本或输出。`sample.py:24–31,73–81,100–111` 显示每项期望 0，实际 0 沿用 V231:120–121，九份中无独立退出码文件。两组前后摘要各自相同：T4 `ca51a431…`，T5 `ddc85dc5…`。

- T4：合入后两侧分别追加 `target only` / `task only`，同一记录位于重叠组与清单；`overlap.cli:8` 仍给整份替换加提交。对应新版混合场景 OLD-THREE 的提交关系；新版另有多条记录、其他冲突、同路径暂存与未暂存正文和草稿。仅该路径的两侧追加可对照，不是同一整批输入。
- T5：合入时未改旧记录，任务删、目标保留；`delete.cli:4,6` 有删除标记及无子命令的首段。对应新版纯删 OLD-ONE，均只有一个待核删除；新版另有未提交产品、已处理冲突和原验收正文。任务号、路径、分支及历史不相同。
- **最小办法**：获准取证后，对旧两份原文和本次 `p95-mixed.log`、`p95-pure-delete.log` 全文仅作离线文本比较，同用候选 `smoke.sh:25096` 的整行判据：命中写入行或残句为失败，未命中才通过，读取错误单列为未证实。结合完整原文核对路径、删除标记、单独重叠说明与退出值。旧两行按源码预期均失败，新版结果待取。无旧混合整批、同名草稿或部分暂存原件；若要求完全相同的仓库输入，这四份不足，不能宣称同输入翻转，也不自行追加运行。

仅准备，未查当前镜像、工具、宿主源或挂载。未启动容器、选段、产品、旧命令、锁、终端、清理或其他测试；Ledger ban: NOT RUN（本轮限制）。

## 15:23 UTC 追加 · 单次身份与隔离检查

**身份、隔离及依赖检查通过，仅此一步。未运行选段预览或任何测试。** 启动前 `sha256sum -c -` 核前节两项完整摘要，`run.py: OK`、`source.sha256: OK`。经 `team_bg_run` 一次执行前节 `python3 -I -B -u <驱动> identity <宿主私有根> 24f0101d442bd938c5407d78c7296d896bd279b691acf2611a0ec2b9f9ca2623`；完成通知后 `team_bg_wait V241-identity` 返回 `exit=0 after 10.9s`，容器退出 0，无重试。

- 外层日志显示固定检出与宿主源码在运行前后均同为 `afd4af03` / `af7866ef`、干净、14 项摘要相符。`identity.image` 与 `identity.receipt` 对应前节完整镜像 ID；`distrobox-host-exec podman` 禁止拉取、禁网、不继承代理，私有 PID/IPC/UTS，以 `env -i` 启动。`identity.log:1–5` 仅 lo、容器 PID 1，四处来源实测各自匹配、彼此不同：源码只读，证据目录和两处系统临时目录独立可写、磁盘文件系统。`mountinfo` 除系统项外仅这四处，无现用项目、用户目录或宿主终端挂载。
- `identity.log:6–55` 列出 50 个工具的可执行位置；Pi 解析文件和 CLI 执行位检查已到达并通过。日志 56、58 行为 `source /work afd4af03233fae50965c25df006a53493ab74f66 af7866efe77b578734d425aafc4a0edfde74afbd clean, 14 file digests OK`、`identity only; no selection or suite`。只读清点三个可写目录：仅驱动与清单副本、挂载记录和六个空目录；副本 SHA-256 与准备时一致。锁和终端目录为空，只核隔离，未取锁或启动终端，实际持锁与终端连接仍待获准实测。

原件 SHA-256（`sha256sum`）：

```text
be24aa014728a0572dedf00e0b6bce1f36a13e67b7aa467489949bfd49cea492  identity.receipt
6664bfe4685fee4a323e6414303d367b8ecee856efc027791c2a1b17acaf8e43  identity.image
6df3646686cc5f4f22d9c44dddee0a2dbb00aff1be6122a6cf1e1ecab619734c  identity.log
9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa  identity.rc
d9d86397e0362ee2bc532c06cda6e32fd7dd0ceb1e484947e5e6bdc7d5437515  identity.ok
0709210f5892db855d8c2ad58ba5cb2556bbb09615405de77a78381761118707  mountinfo
```

未进入 `selected`，未执行产品、旧输出、范围预览、测试或其他校验；Ledger ban: NOT RUN（本次授权仅身份检查）。下一阶段仍需单独批准。

## 15:25 UTC 追加 · 单次 selected 启动

**BLOCKED: 我的私有启动脚本把同一摘要的元组与列表作比较，在启动容器前即失败。范围预览 0 次、测试 0 次，不能据此判定产品。** 已按授权停止，未改驱动、重试或清理。请 PM 另行安排启动脚本的一行修正及重新核准。

启动前 `sha256sum` 复核驱动、清单、上节六份原件，逐项与上文相同；`identity.ok` 内的宿主根、原驱动摘要、提交、树、镜像与日志摘要均对应本次参数。固定检出与宿主源各自 `git --no-optional-locks status --porcelain=v1 --branch --ignored` 均仅 `## HEAD (no branch)`，均为 `afd4af03` / `af7866ef`，各自 `sha256sum -c <清单>` 14 项 OK。

```text
$ python3 -I -B -u <原驱动> selected <同一宿主根> 24f0101d442bd938c5407d78c7296d896bd279b691acf2611a0ec2b9f9ca2623 d9d86397e0362ee2bc532c06cda6e32fd7dd0ceb1e484947e5e6bdc7d5437515
team_bg_run → team_bg_wait V241-selected: exit=1 after 10.2s
run.py:164  else: launch(*sys.argv[1:])
run.py:52   assert approval == [digest(ok)] and json.loads(ok.read_text()) == [base,driver,H,TREE,IMAGE,digest(HERE/'identity.log')]
AssertionError
SHA-256 d05dbd85855430f7a647f743ba1b5aff5b38a6882d80d65da91bf50aec15f160  V241-selected.log
```

`run.py:43` 的 `*approval` 接到一个参数时是单元素元组，第 52 行却以列表为预期，二者即便内容相同也不等，右侧绑定比较未执行。只读核对原目录：没有第 53 行的 `selected.once`，也没有本阶段命令回执或容器日志；宿主三个父目录下都只有 `identity`。因此本次没有新锁、终端、原文、五对状态或实际配置可复核，未做旧新输出对照，未执行旧代码、其他测试或 `ledger-ban`。

建议只把左半条件的预期改为 `(digest(ok),)`，不删除任何身份校验。驱动字节变化会使右半条件中的驱动摘要不再等于旧 `identity.ok`，应保留失败现场，在新私有位置按新摘要先核身份，再单独批准选测；两步均未做。

## 15:27 UTC 追加 · 仅修正私有启动材料

**新副本只修正第 52 行。离线值比较中，单个正确摘要由拒绝变为接受，缺失、错误及重复提供仍拒绝。未运行驱动或重试。** 新私有目录只复制 `run.py` 和 `source.sha256`。`diff -U0` 仅 `@@ -52 +52 @@`：`approval == [digest(ok)]` → `approval == (digest(ok),)`；右侧对宿主根、驱动、提交、树、镜像和日志摘要的检查未变。`cmp` 两份源码清单退出 0。

`python3 -I -B -` 读取新旧字节，断言新内容等于旧内容仅替换该表达式一次，`ast.parse` 检查语法。未导入驱动。另用纯值函数 `compare(*approval)` 返回 `approval == [expected], approval == (expected,)`，以 64 个 a 为预期，分别传单个预期、零参数、64 个 b、两次预期。退出 0，原输出：

```text
syntax OK; single replacement only
correct old False new True
missing old False new False
wrong old False new False
extra old False new False
```

`sha256sum`：新 `run.py` 为 `1ea90abf818652ee02eae7009b69a96a8fef22ee819d19050a25e63247a9fafa`，清单仍为 `ae24f8eb30bd8d8af69db33028b7d3fc98ad666d4d895d41087b52bef052e4b2`。旧驱动 `24f0101d…`、旧 `identity.ok` `d9d86397…`、首错日志 `d05dbd85…` 与原件一致。旧身份凭据未复制、未改写、不适用于新驱动。待 PM 安排新身份检查；本轮未运行容器、预览、产品、测试或 `ledger-ban`。

## 15:28 UTC 追加 · 新驱动独立身份检查

**新身份检查通过，未使用旧凭据，也没有启动范围预览或测试。** `sha256sum` 先核 `run.py` 和 `source.sha256` 为上节两项完整值。`team_bg_run` 一次 `python3 -I -B -u <新驱动> identity <新宿主根> 1ea90abf818652ee02eae7009b69a96a8fef22ee819d19050a25e63247a9fafa`，通知后 `team_bg_wait V241-new-identity` → `exit=0 after 17.5s`，容器返回 0。

外层日志中固定检出和新宿主源前后均为 `afd4af03` / `af7866ef`、干净、14 项相符。新 `identity.receipt` 与 `identity.image` 使用前述同一固定镜像、禁拉取和断网、空环境、私有进程；新 `identity.log:1–5` 仅 lo，四处来源逐个相符、互不相同，源只读，证据和两个临时目录为独立可写磁盘目录。`mountinfo` 未挂用户或在用项目。第 6–55 行列 50 项工具，末三行核容器内同版同树、`clean, 14 file digests OK`，列私有目录后 `identity only; no selection or suite`。只读清点仅三份文件和六个空目录，副本摘要与新驱动、原清单相符，未启动终端或取锁。新 `identity.ok` 中的驱动和日志摘要均为本轮值。原件 `sha256sum`：

```text
88b2bcb7c8c04bf6f23c6e08d6e847eeefbcb8089b5579af9874ed6208472b62  identity.receipt
6664bfe4685fee4a323e6414303d367b8ecee856efc027791c2a1b17acaf8e43  identity.image
752ad05f93202949c35dbca4ee84b37647400918b04561be1fceab16ed10d552  identity.log
9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa  identity.rc
7361c5b8f7cbbcac5cdf03e3bbba5330514c7536d448e89c3fcf9af6f56dc413  identity.ok
d4a26246dbfc7a709bca289e262498262c845fdb676e04501359799e50c4afb0  mountinfo
```

本轮未进 `selected` 或执行产品、旧输出、`ledger-ban`；第 52 行实参检查及 2.1 行为证据仍须另批。

## 15:30 UTC 追加 · 候选 afd4af03，2.1 指定选测

**本次获准的候选检查通过。** 实跑 12/141 段，440 项通过、0 失败、0 跳过；48 为 53，50 为 98。只读检查列出了删除与冲突，未再给出补交命令；五次检查的两端状态逐字节不变。按同一判据，旧提示两份均未通过，新提示两份均通过。对照成立于对应变更类型，不是旧新整仓同输入重放。尚未复核实际合入版。

### 运行边界和回执

- 已提交新身份报告 `14fa358e` 后，复核新驱动 `1ea90abf…`、清单 `ae24f8eb…`、新 `identity.ok` `7361c5b8…` 的完整摘要和内含六项绑定，与上节一致。仅一次 `team_bg_run` 执行 `python3 -I -B -u <新驱动> selected <新宿主根> <新驱动摘要> <新 identity.ok 摘要>`，通知后 `team_bg_wait V241-new-selected` → `exit=0 after 48.7s`，未重试。前次参数失败保留，不并作本次成功。
- `selected.receipt`、`selected.log:1–5,56–77`、`mountinfo`：同一离线镜像，私有进程、仅 lo；源码只读，证据及两处临时目录均为独立新目录，四处身份逐一对应，未挂用户目录或在用项目。固定检出、宿主源及容器内运行前后均为 `afd4af03233fae50965c25df006a53493ab74f66` / `af7866efe77b578734d425aafc4a0edfde74afbd`、干净、各 14 项摘要相符。
- `smoke.log:5–9,524–527`：主锁 `suite.lock` 和同目录 `.suite.lock.machine` 均在当次独占目录，实际输出为持有、两条登记均为 `role=suite`，不是禁用排队。收取后两文件身份不同且分别与 `selected.log:63–64` 一致。终端地址在本次专用临时目录下、37 字节；42 自建仅供测试的会话。未接入外部锁或用户终端，未另启进程重演。现场保留。

```text
$ bash skills/teamsmith/tests/section-select.sh --select 48,50 </dev/null
decision=RUN   sections=141   keys=12   plan.rc=0
$ bash skills/teamsmith/tests/smoke.sh --select 48,50 --keep </dev/null
#11 48 … 参考 用时 3s · ✓53 ✗0 SKIP0 · ticks 53
#12 50 … 参考 用时 4s · ✓98 ✗0 SKIP0 · ticks 98
账本自查：12 段收口 · 增量 ✓440 ✗0 SKIP0 ｜ 结果行 ✓440 ✗0 —— 一致
== 选段结果 ==  ✓ 440  ✗ 0
smoke.rc=0   selected.rc=0
```

预览 `plan.log:16–27` 和实际 `sections.tsv:2–13` 顺序相同：`0 0b 0c 0d 2 12b-h0d 42 43 45 46 48 50`。未跑 129 段，原清单见 `smoke.log:530`：

```text
0e 0f 0g 0h 0i 1 1b 1c 3 4 4b 4c 5 3b 6 6b 6c 6d 6e 6f 6g 6h 6i 6j 6k 7 7b 8 9 10 10b 10c 11 11b 11b2 11b3 11b4 11c 11d 11e 11e2 11f 11g 11h 11i 11j 14b 15b 15c 12 13 13b 13c 12b 12b-h0 12b-h0b 12b-h0c 12b-pi 12b-pi2 12b-pi3 14 14c 54 14d 17 18 18b 18c 19 20 21 22 23 24 25 26 27 28 29 30 31 31c 32 33 12e 12f 12g 12h 12i 12j 12k 34 34b 34c 34d 35 36 37 38 38m 39 40 41 44 47 49 51 51m 51b 51c 52 53 57 58 15 55 56 59 60 61 61b 62 63 64 65 66 68 69 67
```

### 原文与退出值

逐份读取 29 份 `p91-*.log`、`p95-*.log` 检查原文（不含 init），退出值以 `smoke.log:358–513` 的对应断言为据。

| 组 | 实际结果与含义 |
|---|---|
| 48 ①–③ | 刚合入 0；`p91-records.log` 0 同列 DECISIONS 和 P91-dev，不再显示取回命令。先由有提交权限者逐项核对，缺依据或权限停下，只补批准的记录、不夹带暂存内容，核实际提交后重查。重查 0 不证明补交、核准或完成，仍需原人复核、PM 接受与交付。增加 x.sh 后 1，仍列两份记录；正常对照 1，隐藏比较后 0。 |
| 48 ④–⑧ | 旧分支只报 P92-dev，0；取过后不再报，0。双方产品冲突 1，要求先核权限并由非作者验收新版。六种参数混用与分支失效均为 2；失效原文明示未核对。 |
| 50 ①–② | `p95-confl.log` 0 将 NOTES 和 a.sh 单列为已处理冲突，P95-dev 另列；不准 PM 自修产品。保留比较依据 0，隐藏后 1，误报两路径版本冲突；首份报告已提交后 0，仅保留冲突。晚到 late.sh 得 1。 |
| 50 ③–⑤ | `p95-unmerged-records.log` 明说找不到合入版，改与目标比较不证明已合入，只加报告 0，加代码后 1 且报告仍在。带 Agent 署名的合入版识别为 fc4e047，0。多候选原文列 2 个并取最新 c9819a9；原套件未单记这次返回值，不由总结果推断。 |

旧检查按首轮对照表和第二轮 C4 清单计：基线 48 的 52 项剔除 1 项，50 的 62 项剔除 8 项；其余 51 和 54 项判据分别由本次原文、准备和对照结果覆盖。实际 53、98 不是旧命令执行通过的数量；旧 9 项不运行，未执行任何输出行。

### 50 ⑥：五对状态

五份 `p95-state-<名称>.txt` 与对应 `.after.txt` 逐对 `cmp` 均为 identical，另核 SHA-256 与 `selected.log:66–75` 对应。每次退出 0，合入依据均是 `5ef5ad4425`，NOTES 和 a.sh 始终另列。下表提交号为私有样本目标 / 任务，摘要为每对共有前缀。

| 名称；两端提交；摘要 | 实际原文及保留状态 |
|---|---|
| take；3e0d43d / 4836544；c5b91b01 | `p95-take-cmd.log` 仅点名第二份 P95-dev-extra，目标尚无该文件。 |
| converged；3ad28e2 / 4836544；215808c1 | 测试准备后 `p95-take-converged.log` 不再列记录。只读 `git log --name-status` 与 `git show` 核 3ad28e2 只增该报告，正文为 `# P95 late report 2`，未带入产品。 |
| delete；3ad28e2 / 0bd2b26；fd50dad9 | `p95-pure-delete.log:10–15` 仅 OLD-ONE 标删除，无重叠。目标仍有 old-one-v1，任务已无此文件。 |
| mixed；ab8e6b2 / 2f9de6d；d809d6ed | `p95-mixed.log:10–22` 清单五项：NEW-FOUR、OLD-ONE 标删除、OLD-THREE、OLD-TWO、P95-new-report。仅 FOUR、THREE 另报重叠。ONE 目标另改，TWO 目标删而任务改，均无恢复命令。两侧本轮各提交恰四个指定路径。 |
| third；ab8e6b2 / 31354a2；7b469335 | `p95-third-staged.log:13–23` 在原五项上加 P95-dev-extra2，仍保留删除标记。目标该报告为 `A `，正文 `# P95 late report 3`，暂存前到重查后目标版本未动。 |

混合与第三份两组均保留 OLD-THREE 的 `target-staged` 和另加的 `target-unstaged`，未跟踪同名报告仍为 `# untracked draft`，不同于任务的 `# P95 new report`。五组无关产品的 `decoy` 均只暂存，任务侧无本地差异。实际配置第 59 行是向私有标记写入后退出 7，目标为 main；五对均为 `not-run`，收取时标记不存在，两端 `reviews/P95.md` 一直保留 `old-review-body-v1`。这些样本未启动该配置的验收命令，未由检查代提交。

### 旧新对照与结论

在四份原文分别只读执行 `grep -qE`，表达式逐字取自候选 `tests/smoke.sh:25096`。以下是 **grep** 返回值，不是产品退出值：

```text
overlap.cli grep_rc=0
delete.cli grep_rc=0
p95-mixed.log grep_rc=1
p95-pure-delete.log grep_rc=1
```

旧 T4 第 8 行整份取回并提交、旧 T5 第 6 行缺首个子命令又接强删和提交，均命中，故均不符合新要求。新两份全文均未命中且无读取错误；逐行确认只给差异核对及重查，不给补交快捷命令。T4 对应本次 THREE 的两侧独立追加，T5 对应 ONE 的任务单删，**不能**把旧单项当成整批混合、同名草稿、部分暂存的同输入旧结果。旧材料未执行；不声称已用完全相同仓库重跑新旧两版。

原件 SHA-256：
```text
0d18714ff4252b6868b069b3f4d95b272293509906f459a6016c17f84fe5989b  selected.receipt
cefc858739654086758d79e039dbed0983bb0ffe5afaa6093c7c5bb827c52a63  selected.log
5ab2a0da1dc724c0a209e8232bc5128f80594343cfe7680dbcde2818700e6181  selected.ok
51e728413f507cd5038a7fc253ac8c80fe53fb8dab3d2fc32dd1cbedd469b4d0  mountinfo
5f57a4745d55fe96152c4fbeaa8b9b061ec94e7ca8a563ac620d9028e0fcf846  plan.log
d3f035e047746cec22202bb7a05b376002452e70bb6421ca649815301d2caa61  smoke.log
c7affe5f6b6b5ee83a303a3d55b0fcf2de0c61eff6ce5026cbfc5eb4536a9547  sections.tsv
324898779feeaa772f6595c5bea637708b7ce085180bfd0c42d4e859ef7ed9ac  p95-mixed.log
4624258de432514d927931b5d5159606a982d265acad049f444d3fafa3b6d607  p95-pure-delete.log
aaf73cf7c3b7257165b43af4255aaeabda259f85e77bc6a659f8ad88e21aa315  p95-third-staged.log
dfb03d375f32c1ab6f1e8b1650af8afb4813aafb2554fd6a2f57025891d90c87  p95repo/.pi/team/config.sh
cb27c5b4e68f11c1d2205de94498695d021200b265eb55ab2a8cf303d135cd42  p95repo/docs/team/reviews/P95.md
```

**OpenSpec assessment：** 对“提示不代替授权与完成”，上述原文、五组状态和前轮静态审查支持候选通过；对“无法判断须明说”，限定的 9 项替换与其它原判据已分开核实，未用新通过数抵旧执行。2.1 在获准范围内无新增阻断；完全同输入的旧混合对照没有证据，如另需须另授。未跑全套、普通验收入口、规格或 `ledger-ban`，不涉及实际项目补交、合入、推送或清理。2.2 须在实际合入后另行复核。

## 15:34 UTC 追加 · 同输入旧输出，仅准备

**可复用已保留的两个输入，不必重跑新版。实际能否逐字节还原，须在独立副本上确认；旧原文尚未取得。** 依据 `design.md:43`，保留上节 440 项及 T4/T5 证据，不以它们代替这次对照。

- `git --no-optional-locks rev-parse main^ task/P95-confl^^ task/P95-confl^` 输出 `3ad28e2… 0bd2b26… 2f9de6d…`；原 `main` 为 `ab8e6b2…`。因此从保留仓取对象即可定位 delete、mixed 各自两端，无需重新提交。两组共同祖先同为 `17fb2c7…`，原 `main~3` 为合入依据 `5ef5ad4425…`。配置在 `main^` 与当前工作树摘要都为 `dfb03d37…`；状态文件仍指向唯一的 `task/P95-confl`。`git show :docs/team/OLD-THREE.md` 末行为 `target-staged`，正文另有 `target-unstaged`，同名草稿及无关暂存产品仍在。第三份仅暂存的报告不应带进这两个输入。
- 仅准备一份私有 `p95.sh`，SHA-256 `833c118559546f6c9c8bf9fa450c4354e13dfc5784f7e2704ab03aba603f3b04`。`bash -n <文件>` 退出 0。逐行静态对照：35–75 与候选 `smoke.sh:25111–25151` 的两端状态读取完全相同，114 与 25096 的提示判据完全相同；未加载整份测试。旧基线 `04c9a695d059f02922e2cb176a84ef025e034e21`，树 `027708868e2d7e6a1865401eab3aa073e16f8498`，从 Git 原文核得 CLI 和 `cmd-review.sh` 摘要分别为 `a1710c6b…`、`c6bd4b35…`。

**所需挂载与两步顺序**：请 PM 另备上述旧版干净独立源。沿用上轮固定镜像、禁拉取、禁网、空环境及私有进程，宿主仅经 `distrobox-host-exec podman`。旧源只读挂 `/work`，上轮保留的那一个临时根只读挂 `/ref`，新磁盘目录 `/e` 仅放脚本副本，另两处系统临时目录独立可写。两步均核脚本、源、挂载和原件；各自只启动一次，失败留证停止，不自动接续。

1. 先单独批准 `bash /e/p95.sh stage <摘要>`：仅在新目录本地取历史对象，分别新建两套目标与任务树，按原路径取已保留的本地版本，不写原件。配置中的标记仍落在新可写空间的相同容器路径。分别核分支、共同祖先、合入版、配置与任务定位，按原格式输出两侧状态，必须与相应新版前、后两份都 `cmp` 相等才可结束准备。此步不调用产品。
2. 另批 `bash /e/p95.sh compare <摘要>`：再核两套输入后才各调用一次旧版 `bash /work/skills/teamsmith/scripts/team review P95 --post-merge`。每项保留完整原文、退出值、前后状态；与新版前两行核双方版本和比较依据。旧原文应命中写入行或残句，新原文不命中，读错不通过。人工再核整份清单、删除与重叠；不执行任何输出。绝对工作目录不同，只比真实输入与状态，不宣称两次运行共用同一目录。

本轮未执行驱动、环境检查、容器、样本、产品、旧输出、测试或 `ledger-ban`。未改变既有材料、配置或提交。

## 15:38 UTC 追加 · 启动前停止

**BLOCKED: 查询固定镜像时返回 127，无输出。未启动容器，stage 0 次，compare 0 次。** 已按首错即停处理，未重试。`git --no-optional-locks rev-parse HEAD HEAD^{tree}` 及含忽略项的 `status` 对应上节旧版、旧树，只有 `## HEAD (no branch)`。`sha256sum` 两脚本、两处 `p95.sh`、任务定位、两对原状态及新版两份输出均与前节材料一致。`stat` 五个目录身份不同，写入目录仅脚本，两临时目录为空。

```text
$ distrobox-host-exec podman image inspect --format '{{.Id}}' fb55302168c01d2e50308c69a69d55285b90b2e6fa2594ac6cc1a3290c7153ce
(no output)
exit=127
```

上面是只读核对命令组的最后一条。执行时我先切到了通过容器访问宿主专用根的路径，与上轮从本人工作树启动不同。`command -v` 能定位 `distrobox-host-exec`，其末尾转交 `host-spawn`；没有错误正文，工作目录是否导致 127 未证实，不能据此说镜像缺失。私有 `stage.preflight` 是结果摘录而非容器回执，SHA-256 `d332f4cf265d5b0d3535339a48a5effde17e4373e3d3e5e7fde0fbd3748efa65`。事后 `find` 仍只有 `p95.sh`，没有 `stage.once`。未运行后台任务、产品、测试或清理，原件不变；建议另批后仅从本人工作树发起宿主调用，不切换工作目录。

## 15:40 UTC 追加 · 独立副本还原成功

**两组输入均已还原，与候选检查前后四份原件逐字节相同。仅此一步，尚无旧版原文。** 从本人工作树以绝对路径传参，上节镜像查询命令另获批准一次，退出 0，标准错误空，标准输出与固定镜像 ID 加换行 `cmp` 相同。没有复做先前 127 所在目录的调用。启动前五个目录身份、旧源提交及树、两脚本、两份 `p95.sh`、状态及原文摘要均与原件一致。

一次 `team_bg_run`，通知后 `team_bg_wait V241-pair-stage` → `exit=0 after 11.1s`。`stage.receipt` 记录 `distrobox-host-exec podman run --rm --pull=never --network=none --http-proxy=false --pid=private --ipc=private --uts=private --userns=keep-id`，空环境仅设指定项，禁用 Git 系统及全局配置、仅本机文件协议、关闭可选写锁。`stage.mounts` 核实 `/work` 和 `/ref` 只读，`/e` 和两处系统临时目录均为各自私有可写目录；无在用项目或用户目录。容器内实际命令和输出末段：

```text
$ bash /e/p95.sh stage 833c118559546f6c9c8bf9fa450c4354e13dfc5784f7e2704ab03aba603f3b04 </dev/null
/e/delete/p95repo/.pi/team/config.sh: OK
fd50dad9f790d615314a192a81920b7daa333a70c7fd89e1e2d22edc4af9fdbb  delete.stage
/e/mixed/p95repo/.pi/team/config.sh: OK
d809d6ed851d0aca9f1d115f01722f794e9cacd90142402bf5587eab03e32580  mixed.stage
stage rc=0
```

收取后逐一 `cmp` 两份 `.stage` 对应的新版前后文件，四次均为 0。`git --no-optional-locks show-ref` 和 `status -sb` 核实 delete 为 `3ad28e2 / 0bd2b26`，仅暂存产品；mixed 为 `ab8e6b2 / 2f9de6d`，另有 OLD-THREE 暂存后又改、同名未跟踪报告，没有后来第三份报告。脚本 100–110 核过共同祖先、合入依据、分支和任务定位；两端原验收记录和未调用标记在字节比较内。旧源仍干净，两份新版输出摘要未变。

原件 SHA-256：

```text
6664bfe4685fee4a323e6414303d367b8ecee856efc027791c2a1b17acaf8e43  stage.image.out
63ede5ad2111d62259066aafee9d85d7a913a0d7c56794e0c301399d24bc46b5  stage.receipt
33e646dcb29557f102e5d5df8619229956b317248c11e72051e3f9b8b64d881e  stage.out
62296fba988788afee4250a2632229454141c89f204c3c9b3c4b4384d469417a  stage.mounts
4a44a8dfeb5628f283dfe058d8dcdda9149e5b7b6353599a75606b0f40e49e2e  stage.source
a695acf26f745689e3eaca9e04820b791e811e4d9a6f1dacaa7b51df2d90eafb  stage.ok
e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  stage.image.err, stage.err, stage.status（各自为空）
9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa  stage.image.rc, stage.rc（各自为 0 加换行）
```

未运行 `compare`、产品、旧输出、测试、`ledger-ban` 或清理；待单独批准旧版两次检查。

## 15:42 UTC 追加 · 同输入旧新对照与候选结论

**候选 `afd4af03` 在 2.1 范围内通过。`design.md:43` 缺的两组同输入对照已补齐：旧版纯删除给出残缺命令，混合修改给出整份取回与强删命令；新版两处都不再给写入命令，原比较依据、分类、退出值与两端本地状态不变。** 本结论结合 `ac1490ce` 的 12 段 440 项，不是全套通过，也不代替实际合入版的 2.2。

`85c6371d` 后核原件、脚本、目录、配置和版本与上节一致。从本人工作树 `team_bg_run` 一次，通知后 `team_bg_wait V241-pair-compare` → `exit=0 after 12.9s`。两份启动回执逐字比较，仅 `bash /e/p95.sh stage <摘要>` 的阶段变为 `compare`。`compare.mounts` 的源、原件仍只读，另外三处仍为专用可写目录。`compare.source` 为 `04c9a695d059f02922e2cb176a84ef025e034e21` / `027708868e2d7e6a1865401eab3aa073e16f8498`，工作树前后干净。`compare.out:1–12` 先核完两组，再在各自副本执行一次旧版 `bash /work/skills/teamsmith/scripts/team review P95 --post-merge`，29–36 再核脚本、源文件和原件。复用 15:30 的候选输出，未重跑。

**产品退出与提示判定分开。** `delete.rc`、`mixed.rc` 均为 0，候选两次也为 0（`smoke.log` 第 50 段对应 `smoke.sh:25392–25394,25439–25441` 的实际结果）。同一判据 `smoke.sh:25096` 读取旧、新原文，`compare.out:17–18,25–26`：

```text
delete.old grep_rc=0
/ref/p95-pure-delete.log grep_rc=1
mixed.old grep_rc=0
/ref/p95-mixed.log grep_rc=1
```

0 为找到写入行或残句，旧版两项均不符合要求；1 为未找到，新版两项均通过。没有读取错误。逐行审阅四份全文：

- **共同部分**：各对 1–2 行完全一致。目标 / 任务为纯删 `3ad28e2 / 0bd2b26`、混合 `ab8e6b2 / 2f9de6d`；均比较 `5ef5ad4425`，并非与目标最新提交直接比较。第 3–5 行都将 NOTES、a.sh 另列为已解冲突。旧 6–7 行仍谈整份取回；新 6–9 行要求按内容核对，有提交权限者只补核准差异，依据不足交还，PM 不自行改产品，形成新提交后原验证者仍须复核。
- **纯删**：`delete.old:8–12` 和 `p95-pure-delete.log:10–15` 都只列 OLD-ONE `[删除]`，都不报重叠。旧版虽提示不是纯删才可用，第 11 行仍输出缺第一个子命令、后接强删和提交的示例。新版 12–15 行只给核对与重查，明确不整份恢复、不夹带其他暂存，返回 0 不证明补交或完成。
- **混合**：`mixed.old:8–16` 与 `p95-mixed.log:10–18` 都只另报 NEW-FOUR、OLD-THREE 重叠，清单依次为 NEW-FOUR、OLD-ONE `[删除]`、OLD-THREE、OLD-TWO、P95-new-report。旧 17–19 行在警告后仍让人能复制四份整取、一份强删及五份提交；覆盖范围包含两边新增、同一记录暂存后又改和同名草稿。新 19–22 行明确逐项核对这些本地改动，不再给快捷写入命令。没有执行旧示例，不以此推断实际发生过覆盖或删除。

**状态证据**：收取后两组 `.compare`、`.before`、`.after` 各对新版前、后原件 `cmp`，12 次均相同；SHA-256 分别与上节 `delete.stage`、`mixed.stage` 完整相同。目标和任务提交、暂存及未暂存差异、草稿、验收正文、未调用标记均一致。`compare.out:9–24` 六次配置摘要相符。上节旧 T4/T5 只支持历史旁证，直接对照用的是本次两份 P95，不再有旧混合输入缺口。

```text
SHA-256
82deca64c44c3bb29f99d13765991d231f378cca2e8c3310d88ef1f3cfa0709c  compare.receipt
e5b89db470fa8561d553ecf8bcba6e51563d056a7e4deae413943b27bd6ef91d  compare.out
423b1bdd6f3f83224f38dc834a264e3315553cfd9157f1b46f55241cdaf46454  compare.mounts
8f8c322e026a6070cd1b61a34a2cd5fcf940b4b2d64ce85019c81a78c53726a5  delete.old
4624258de432514d927931b5d5159606a982d265acad049f444d3fafa3b6d607  p95-pure-delete.log
4cad1e105fefba4b329f9aeb6aaa750bee31c1c4801c1e5d129ae97f5014d59f  mixed.old
324898779feeaa772f6595c5bea637708b7ce085180bfd0c42d4e859ef7ed9ac  p95-mixed.log
9a271f2a916b0b6ee6cecb2426f0b3206ef074578be55d9bc94f6f3fe3ab86aa  compare.rc, delete.rc, mixed.rc（各自为 0 加换行）
e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855  compare.err, compare.status（各自为空）
```

未重复镜像查询、还原或选测；未执行任何输出、旧测试、其他测试、`ledger-ban`、合并或清理。下一步交 PM 审核候选证据。

## 15:45 UTC 追加 · 2.2 实际合入版 `f55fa817`

**两条要求在本次变更范围内分别通过。** 原验证者在独立检出核实了实际合入版本。六份文件的内容、权限和相对父版本的改动都与验收版本相同。其余十份文件只涉及团队工作记录，不影响两组输入或检查行为；未发现需要补测的差异。交 PM 核对交付条件。

1. **Review guidance separates evidence from merge authority and completion：通过。** 合入版 `verification` 变更稿 400–452、`cmd-review.sh`、使用说明和两份文档均与候选同版。`ac1490ce` 的实际输出覆盖单侧记录、无合入依据、已解冲突、产品变化及分支失效；`89f0cd22` 同输入对照补齐纯删和混合。新旧均保留原分类、删除标记与比较依据；新版不再给写入命令，要求有权者核准差异并查实际提交，检查返回 0 不替代授权、原人复核、PM 接受或交付。五对状态保留本地改动与验收正文。原有合入授权、失败处置、远端权限和完成条件没有改动，不将通过认作授权。
2. **A gate that cannot judge says so：通过。** 同一变更稿 145–151 所限的旧检查仅 48 的 1 项和 50 的 8 项，不计为本次执行。合入版 `smoke.sh` 与原审查、实测版完全相同；第三轮确认读取错误不会当成无重叠，`ac1490ce` 实跑 48 的 53 项和 50 的 98 项，原判据与替换结果分列。`89f0cd22` 的两次对照均为旧提示命中、新提示不命中，已提交与仅暂存、无关暂存、基准与冲突单列均有对应证据。未用总通过数抵旧检查，未执行打印行。

### 独立检出与差异

```text
$ git --no-optional-locks status --branch --porcelain=v1 --ignored --untracked-files=all
## HEAD (no branch)    # 前后相同，工作树与暂存差异均空
$ git show --format='%H %P %T' -s HEAD
f55fa817b77c0efc76861b3553da3903147de001 cffbae10f49629285ccbfa259dd2382d63672276 2f0364e15d6670c72875a9c83ce5fad81e21316b
$ git merge-base afd4af03 HEAD
04c9a695d059f02922e2cb176a84ef025e034e21
$ git diff --check HEAD^ HEAD
$ git diff --check afd4af03 HEAD
# 均退出 0，无输出
```

`git diff --raw --no-abbrev` 分别核 `04c9a695..afd4af03` 和 `HEAD^..HEAD`，六行完全相同；两份 `git diff --binary` 经 `git hash-object --stdin` 都为 `709f9fc18385aeacb0c7a632bd7be53386475031`。下列为合入结果对象短号：

| 路径 | 方式与模式 | 对象 |
|---|---|---|
| `docs/team/reports/P563-dev3.md` | 新增 100644 | `ecaa1014` |
| `openspec/changes/safe-late-record-guidance/tasks.md` | 修改，仍 100644 | `0176eee0` |
| `skills/teamsmith/references/protocol.md` | 修改，仍 100644 | `13f37a0b` |
| `skills/teamsmith/references/troubleshooting.md` | 修改，仍 100644 | `5eb85c21` |
| `skills/teamsmith/scripts/lib/cmd-review.sh` | 修改，仍 100644 | `7edff782` |
| `skills/teamsmith/tests/smoke.sh` | 修改，仍 100755 | `4e418f29` |

`04c9a695..cffbae10` 和 `afd4af03..f55fa817` 的差异散列也相同：`fd104c16b45c18e504cd8d28ba1174381df6d0d8`。后者仅 `docs/team/` 下 BOARD、OWNERSHIP、P562/V240 两份报告、P562/P563/V240/V241 四份评审与 V240/V241 两份任务书，均 100644，264 行新增、3 行删除。`git ls-tree` 两版本的 `skills`、`openspec`、`.github` 依次同为 `03007967…`、`6c126a7d…`、`e8045191…`。排除 `docs/team` 的 `git diff --exit-code` 和单查 P563 报告均退出 0。

**适用性与边界。** 48、50 分别从临时目录新建仓库（`smoke.sh:24815,25075`），不读取这十份真实项目记录；选择器、镜像使用依据、配置模板、运行脚本和样本准备均未变。前导 0d 会读全仓已跟踪文本，故另查这十份文件的新增行：`git diff --unified=0 afd4af03 HEAD -- docs/team` 264 行新增中无行首 `<`、`=`、`>`，没有引入 2213 行所查标记。文件数有变，未把候选的 0d 文件数当成本版实跑。复核 `plan.log`、`smoke.log`、`sections.tsv`、新版三份原文、旧版两份原文及 `compare.out` 的 SHA-256，九份均与 15:30、15:42 所列相同。

本次只读复核，没有在 `f55fa817` 运行产品、容器、选测、全套、规格校验或 `ledger-ban`；440 项仅属已接受的候选证据，129 个未跑段见 15:30 清单。未改 `tasks.md`、合并、推送或清理。
