---
id: P607
title: 补齐 0.5.2 测试的等待和文件对应清单
agent: dev
category: code
phase: opsx-apply
change: -
specs: verification#A changed-path list selects the sections to run, or the full suite
branch: task/P607-release-052-test-inventories
---

## 14:08 UTC · 原人原分支续修，仅补同两行的共用库

以本人干净的 `c20eb5f4260b26b157c0e420458916ae803b2403` 为起点，原模型与会话不换。先读主检出本段、OWNERSHIP、[V274:292–309](../reports/V274-verify.md#L292)。原先仅疑似的遗漏已经实测：只改 common.sh 选出 53 组，不含实际用它的 15b 和 12k；另七项已实测入选。这是同一缺陷的最后两处已证实遗漏，不开展额外检查机制开发。

仅在本人树 `skills/teamsmith/tests/section-paths.tsv` 的 **15b、12k** 两行各补 `skills/teamsmith/scripts/lib/common.sh` 精确路径和相应读取依据。对照 smoke.sh:11273,11924,12361 及 2103–2105,22793,22806。不得删改旧匹配、前置、表头、顺序或其它行，不改 loop-inventory、脚本、规则、版本及产品。另笔仅追加本人报告，保留此前未验原文。沿用下文命令及限制，但起点与 git diff 比较改用 c20eb5f42。只做静态核查，报相对起点的实际变化和未验项；V274 用新独立副本核对原 53 组保留且新增两组，原自检另收。不得自行跑选择器或任何测试、碰验收现场或推送。

## 原任务

D289、D330、D332 的本版必要修正。依主检出 AGENTS、本人线程、OWNERSHIP、本任务书及 [发布记录](../reviews/release-0.5.2.md#L180)，本人树 [verification:1095](../../../openspec/specs/verification/spec.md#L1095) 和 [1177](../../../openspec/specs/verification/spec.md#L1177)。已从 P606 完整检查通过的 9fe6c485a71ee4c7d77f266211caa96049186907 独立建分支；不得带入 dev 新内容。仅改本人树 `skills/teamsmith/tests/loop-inventory.tsv`、`skills/teamsmith/tests/section-paths.tsv` 和 `docs/team/reports/P607-dev.md`。

自检原件 2026-12-30T13-38-50Z.log:63,66,69,88,90,102。独立读源码核实两类原因再修：

- p70-loop-green.log:1–3,70–72：清单 88 行、扫描 91 处。核 flip-p310-lock.sh:257–269 与 smoke.sh:9966–9974 的真实上限、退出条件和表内顺序，分清首处错位和末尾连带报错，只补实际缺项。按原规则用可核实的约束，不得空泛写有界。若发现本身无上限或需修改脚本，停报。
- p98-check.log:8–18：15b、12k 共 11 处引用未声明。逐一核对 smoke.sh:11436–11463、11801–11865、12388、22772 及两行原依据，按实际文件最小补齐，核是否还有同类遗漏。保留全部旧匹配、依赖、顺序、检查范围和跳过条件；不扩大通配、不塞进全跑、不把条件跳过当作成功。确认按文件选测试会否影响原有断言或应选范围，不能为对齐旧预期漏列真实依赖。若超出这两行或另有问题只报证据。

不改产品、版本、测试脚本、样本或规则，不运行测试、实验、产品、容器、模型或网络，不访问运行现场、真实会话、配置或验收原件。只读本人源码、Git 和上列管理文件，限静态核查及如下命令。禁止合入、推送、切到其它分支或发布。

```bash
export TMPDIR=/var/tmp GIT_OPTIONAL_LOCKS=0
pwd && git branch --show-current && git status --short
git rev-parse HEAD 'HEAD^{tree}'  # 首次应为 9fe6c485a71ee4c7d77f266211caa96049186907 / 1376a9d7af0cb9be6f9e20ba215dc0e9ecdb3e3b
git diff --check 9fe6c485a
git diff --stat 9fe6c485a
git diff --cached --check
git diff --cached --name-only
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```

两表按问题各一笔，报告另交，Conventional Commits + P607 + Agent: dev。每次提交前核目录、分支、暂存清单及名单，报告提交后再查名单。报告附来源、定位、实际变动、未验事项与原验证人复核建议，明确静态证据不代替运行。V274 原人独立复核，既有失败原件保留。
