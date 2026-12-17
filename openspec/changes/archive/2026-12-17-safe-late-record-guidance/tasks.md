# Tasks

仅 `safe-late-record-guidance`。以下均为待办；独立审阅、PM 接受方案后另派一个实施任务，再由非实施者独立验证。路径相对仓库根。对应 `verification` 的 **Review guidance separates evidence from merge authority and completion**（提示）与 **A gate that cannot judge says so**（原检查替换）。

## 1. 缩减提示，同批调整用法和原检查

- [x] 1.1 提示：在 `skills/teamsmith/scripts/lib/cmd-review.sh` 删合并后补交命令及其专用准备，更新用法、记录、重叠和冲突提示。逐分支核对单侧、目标变化、删除及本地改动四个新场景；差异中无新增写入、分类、基准选择、验收或退出路径变动。
- [x] 1.2 提示：同步 `skills/teamsmith/references/protocol.md` 和 `skills/teamsmith/references/troubleshooting.md` 的合并后示例及处置说明。对照原三个场景核无取整份捷径、无授权扩大，仍要求核实际提交、原人复核、PM 接受及完成交付。
- [x] 1.3 原检查替换及提示：按设计第 3 节在 `skills/teamsmith/tests/smoke.sh` 原 §48、§50 替换命令断言及执行，保留其余判断和反例；列出旧检查到新证据的对应关系，核不执行输出、不新增测试段。实施者仅做静态检查：`bash -n skills/teamsmith/scripts/lib/cmd-review.sh && bash -n skills/teamsmith/tests/smoke.sh && git diff --check`，交固定版本及差异。

## 2. 独立验收

- [x] 2.1 两条需求：获准后非作者在固定独立检出、已核实私有环境中执行 `bash skills/teamsmith/tests/smoke.sh --select 48,50 --keep </dev/null`，不用共享锁。按设计第 3 节核两段实际结果、原文、退出值和检查前后状态。用同一替代判据对照私有旧版的两侧改动、纯删除输出与新版，旧版因写命令失败、新版通过；只比提示，不执行旧命令或原版执行命令的测试。分别报告旧源码清单、实际替代结果和未跑范围，不冒充全量。证据：`89f0cd22`（指定选测 440 项与两组同输入旧新对照）。
- [x] 2.2 提示及原检查替换：原验证者在获准合入后核实实际合入版本、变更范围、候选证据适用性及必要复验结果，记录两条需求的独立结论。合并后只读检查不代替这一步；交 PM 核对证据与交付条件。证据：`30de8058`（实际合入版 `f55fa817` 的两条需求复核）。
