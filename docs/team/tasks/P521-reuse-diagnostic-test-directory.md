---
id: P521
title: 两种命令异常共用一次测试目录复制
agent: dev
deps: P520
category: code
phase: opsx-apply
change: -
specs: verification#A gate that cannot judge says so
deltas: -
branch: task/P521-reuse-diagnostic-test-directory
---

# P521 · 保留两个故障，只去掉第二次整目录复制

排在 P520 之后。V174 的旧记录（`docs/team/reports/V174-verify.md` 和私有 `V174/raw/V174-verify.log:3372–3383,3450`）中，面板检查整段 113 秒，两种 flock 诊断都实际执行。没有这次目录复制的单独用时。现行 `skills/teamsmith/tests/smoke.sh` 的 26-k 把模拟命令目录从 `P10_NOJS` 复制到 `P10_NOFLOCK`，去掉里面的 flock，运行 paths 与 doctor；又复制整个目录到 `P10_BADFLOCK`，只为多放一个普通、不可执行的 flock 文件。同一场景结束后才开始下一场景，且两组输出分开保留。只去掉**第二次**整目录复制；后面两个无 JS 场景还会用到原始 `P10_NOJS`，不要修改它。

只可改该脚本 26-k 两个 flock 场景的准备与自己的报告 `docs/team/reports/P521-dev.md`。第一种的真实缺失和第二种的真实非可执行文件及其各自的诊断都要保留。使用同一个本轮私有副本，创建第二种状态前确认该名字已经不存在（含断链）；不向符号链接的目标写入，不改变系统命令、原目录或调用者环境。保留现有成功与失败条件、修复说明、准备条件及无依赖时的跳过。不加测试段、启动次数、产品参数或时间限制。不改 P520、产品、规格或真实 Pulse。找不到不影响原目录及两组独立判定的简短做法则给出证据，不扩大范围。

作者仅做 `bash -n skills/teamsmith/tests/smoke.sh`、`git diff --check` 与账本隐私检查，按任务号和 `Agent: dev` 本地提交，在自己的报告中给出两个实际使用点与未跑事项。独立验证另人只执行候选的实际两种测试准备和现有 `bash "$cli" paths`、`bash "$cli" doctor` 调用，保留缺失和不可执行两种不同原因、真实退出值、原目录未改变及第二次复制已消失的依据。不要把 `26-k` 当作可单选段号、复制一套假命令或为此跑完整面板测试；不做速度承诺。不推送、不合并、不发布。
