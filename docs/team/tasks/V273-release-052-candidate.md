---
id: V273
title: 独立核对 0.5.2 候选范围并准备本地真实 PM 验证
agent: verify
deps: P604
category: verify
phase: opsx-verify
change: -
specs: init-skill#One version source, unchanged fingerprint scope
branch: task/V273-release-052-candidate
---

07:06 UTC · 不打断静态准备。原报告 dd5166d56:32 把两份报告称为产品合入提交。请在准备报告前独立追加一笔勘误，保留原文：用 `git diff-tree -r --no-commit-id --name-status 340b506ac` 及同命令 bc2daff61 明确这两笔仅为复核报告。用 `git ls-tree -r --name-only 579ade5f5 -- skills/teamsmith/{extension/team-chat-exchange.ts,scripts/chat-launch.mjs,extension/team-chat-launch.ts,scripts/chat-exchange.mjs}` 和已核起点/全部差异说明候选范围，不用非祖先关系断言不存在合并后的功能。无需重跑其他检查。其余范围不变。

**只核候选原文并准备，尚不启动任何测试。** 依据 D285、D289–290、D311、D317、D330、D332、D335、D337。先读主检出 AGENTS、本人线程、OWNERSHIP、P604、milestones/0.5.2、reviews/{release-0.5.2,V253} 的现行结论、RELEASE-PUBLIC 和原发布记录供比较。后续 0.6.0 不属于此版本，不能用当前 dev 作待验来源。P604 作者 dev，本人未实施。当前规则优先于旧示例，尤其不用旧测试模型、主机进程空间或共享锁。

在 PM 备好的只读副本核对本版和单独报告。前后各核路径、身份、HEAD 及树、干净度含忽略项。异常即停报。
```bash
export GIT_OPTIONAL_LOCKS=0 TMPDIR=/var/tmp
cd /var/tmp/p604-source.2n2QDfmO
realpath -e . && stat -c '%d:%i:%a:%u' .  # 61:494117584:700:1000
git status --porcelain --ignored
git rev-parse HEAD 'HEAD^{tree}' 'HEAD^' 'HEAD^^'
# 579ade5f5c36f0bac6415089fd746efa852a305d / efd8733bed109efb584b205427b240ff3ba0b1c8
# acfee96429c2d27112f99f890e3861473bc8526a / c7caef7a9e1fe8c6cfde8c1d28ddbb000762231d
git diff --check c7caef7a9 HEAD
git diff --name-status c7caef7a9 HEAD
git diff c7caef7a9 HEAD
git diff --exit-code acfee9642 HEAD -- ':!docs/team/reports/P604-dev.md'
git ls-files 'skills/*/CHANGELOG.md'
```
1. 核 P604 八件版本改动与作者报告、实际来源及用户能做什么，确认无后续代码；核 docs、正式规格与已合入变更记录的边界。重点看 memory-and-deps 正式规格 :746 与 recommend-magic-context 的替换项及 D335，区分待定稿、实际版本差异、发布检查要求和安装包影响。不代改规格、不能把旧答问题或历史检索列作通过。先交版本对照结论和依据，发现阻断则明确影响；只查事实，不额外重复功能测试。
2. 确认无版本错误再准备最小实测。只读 `skills/teamsmith/tests/live-capture-probe.sh`、V244 的目标及 V253 12-29 05:22–06:16 的隔离方法。需要时仅只读本项目 P576/301fe408/V253-D329-static 已核的隔离驱动源文件，不取真实对话、模型输入输出、凭据或其他测试答案。仅用 `umask 077; mktemp -d -p /var/tmp rel052-live.XXXXXXXX` 建个人空目录，准备临时材料、做静态语法检查。提交可供 PM 核的精确步骤和缺口，不执行。不得照抄旧服务、路径或旧日志。先定如何从固定候选装入产品、核每个实际来源与身份，再验证断网隔离和唯一模型通道；运行前由 PM 固定版本、材料与许可。

目标仅一个独立临时团队中的真实新 PM、**一条**合成请求、按真实保存和按号读取核关键答复、退出。只在一次性隔离容器内，独立 PID、tmux、项目和 Git，外部保管证据与判定，不给测试模型评分答案；只用本地 Qwen4 及已核实服务，任何不符停报。遵守 AGENTS 的隔离和清理要求。当前严禁启动或检查容器、运行产品、Pi、模型、联网、调用安装或打包、构建、完整检查、OpenSpec、team review、标签、远端、修改现有目录或清理原件。新一轮核实前不能复用旧环境，不在宿主试。未授权正式发布。

只在本人工作树新增和追加 docs/team/reports/V273-verify.md。版本审查与准备分笔提交，第一笔后立即告知 PM 可核 SHA 和未验项，不必等全部准备。留个人目录和证据清单，通知 PM 位置及后续需要，公开记录不含私有路径、真实地址或内容。命令、关键输出、退出码、结论、未验证范围如实列明。每笔核 pwd、git branch --show-current、git diff --cached --check 及暂存范围，含 V273 和 Agent: verify。提交前后各执行下行，后一次结果随通知。缺证据或问题写 BLOCKED: 报 PM，不盲试、不合并推送。
```bash
bash skills/teamsmith/tests/ledger-ban.sh --names-file "$(git rev-parse --path-format=absolute --git-common-dir)/../.pi/team/forbidden-names.txt"
```
