---
id: V209
title: 实测两项正常安装检查只打包安装一次
agent: verify
deps: P516
category: verify
phase: opsx-verify
change: -
specs: init-skill#The CLI ships as one npm bin entry and the package carries what it runs
deltas: -
branch: task/V209-install-check-share-clean-package-verify
---

# V209 · 一次真实 flip，核对少一次准备、没有少查

实现者 dev，固定源 `/var/tmp/p517-review-f2cba636.SjREMF`，HEAD `f2cba636e8114846871088db105f614346ffc92b`，其中脚本提交 `957d7dbf`，基线 `55ad3103`。读 P516 的结论、P517 任务与作者报告。先核固定检出干净，候选只改一份安装测试和作者报告；与基线比对原 ⑤c/⑥ 正反例和正常 `pack` 及常用标签调用点。不是重新验证标签或测整套耗时。

从本人工作树按原生方式验证 P517，外层保留项目正式锁、席位身份和默认超时；**只在 runner 内**从空环境传实际工具 PATH、本人新建的私有 HOME/npm cache、`TMPDIR`（`mktemp -d -p /var/tmp v209.XXXXXX` 下）和输出路径。预先核实真正的 npm、Node、Bash、tar 等所需工具及测试所用的模板读取能力可用，取用实际二进制路径，不继承本项目或 tmux 环境，不读取凭据、不安装到在用或全局位置。独立检出只读，输出另存。外部脚本启动前准备记录，不能装完后才猜测调用次数。原生示例（把证据根替换成自己的）：

```bash
TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock \
  TEAM_GATES='bash /var/tmp/<本人证据根>/run.sh' \
  bash skills/teamsmith/scripts/team review P517 \
    --dir /var/tmp/p517-review-f2cba636.SjREMF \
    --branch f2cba636e8114846871088db105f614346ffc92b
```

唯一行为调用：在上述独立源运行一次 `bash skills/teamsmith/tests/install-shape.sh flip </dev/null`。可在该次 Bash 用私有单独 trace FD，或外部透明记录并转发真实 npm；不要将 trace 混进断言消费的 stdout/stderr，不修改被验脚本/产品，不把凭据或全环境写入日志。完整 stdout、退出码、观察到的调用来源/目标/次数及证据留在本人目录；失败现场也保留，不因辅助解析器失败重新运行测试。运行长作业务必用后台，收割后再判断。

据同一次实际记录核对：(1) 排除既有 `--dry-run`，正常源码只真实 pack 一次、install 一次；(2) 两个具名正例在同一份当轮正常安装上实际分别执行版本、帮助和原有入口检查，而非复制结果；(3) 两种已知坏源各自成功打包并私有安装，⑤c 实际因普通命令被遮蔽而失败，⑥ 实际因安装物缺少可执行入口而失败，不能把安装没成功或跳过当成发现问题；(4) 保留其它 `flip` 用例结果并列出实际通过/失败/跳过。正常 `pack` 调用点/参数及标签路径只做源码比对，不另外跑。时间仅记本次实测，不推算全量。缺证据即如实报缺，本轮其它组不执行、不自行重试。

原生工具只准写中央 `docs/team/reviews/P517.md`、`docs/team/reviews/P517-verify.log`；除此只在本人工作树提交 `docs/team/reports/V209-verify.md`，带 V209 / `Agent: verify`。不改代码、看板、运行中的 Pulse、真实标签或 npm 发布状态。候选和实际环境记录留给 PM 收存；合并后由同一验证者在另给的固定合并版只比对脚本字节和语法，不重跑 flip。

## 已接受候选后的合并版核对

候选报告 `5a68555f3a0f`、正式两份记录、实测 48/0/0、实际 npm 调用和额外原件均已另存；46 秒仅是本次读数。合并提交 `a371c16cd8a910d83e4d299f617685d25cd25d7a`，PM 的固定干净检出 `/var/tmp/p517-merged-a371c16c.9GLrHK`。同一验证者、工作树、模型和 SID 只执行一次下面短核；先确认两固定检出 HEAD 与干净状态。无需重建环境、安装 npm 或再次跑 flip。原中央记录允许由这一次新的原生核对替换；另存本次原生输出及 rc，更新本人原报告并提交，具体私有根留待 PM 收存后再清理。

```bash
TMPDIR=/var/tmp TEAM_SMOKE_LOCK=/var/tmp/teamsmith-smoke.lock \
 TEAM_GATES='cmp /var/tmp/p517-review-f2cba636.SjREMF/skills/teamsmith/tests/install-shape.sh skills/teamsmith/tests/install-shape.sh && bash -n skills/teamsmith/tests/install-shape.sh && sha256sum skills/teamsmith/tests/install-shape.sh' \
 bash skills/teamsmith/scripts/team review P517 --dir /var/tmp/p517-merged-a371c16c.9GLrHK --branch a371c16cd8a910d83e4d299f617685d25cd25d7a
```
