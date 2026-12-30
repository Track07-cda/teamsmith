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
