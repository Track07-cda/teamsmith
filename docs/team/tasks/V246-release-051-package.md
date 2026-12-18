---
id: V246
title: 独立核对 0.5.1 公开内容、三种安装及最终发布包
agent: verify
deps: V245
category: verify
phase: opsx-verify
change: -
specs: verification
anchor: none (infra) — D308 冻结版本的正式发布检查与同包实装
branch: task/V246-release-051-package
---

07:04 UTC · PM 已备同提交同树的全新独立完整历史克隆，私信路径取代原 worktree。私有父目录 0700，检出使用 umask 022，4428 个文件的实际权限逐一符合 Git；原检出不变。保留初查记录，核新身份、隔离、版本基准、权限与打包权限预期，继续原首步准备，不运行正式检查或安装。不自行 fetch；将来只由 PM 同步本次已核本地标签。

先读 AGENTS、本人线程、OWNERSHIP、D226/D285–290/D296/D308、RELEASE-PUBLIC.md、V222 最终报告、V244–245 与本次发布记录。只在本人任务分支提交 docs/team/reports/V246-verify.md。PM 给定独立检出，固定 release/0.5.1-rc2 = 5ed9bb6c78cff0cf04dd011a4f80eb44d7c34dda，树 f770d79db1262c5747f74e147fb9929741469ece，v0.5.0 基准 1aa63294。PM 之外无人可创建标签。只检查这一版，不重跑已完成的产品、自检、模型、性能。禁止改代码、配置、当前用户安装、团队、凭据、用户终端及远端，不取共享锁，不执行 team review 或额外测试。失败或范围不明留原件停报，不自动重试。

首步仅做只读核查与准备：核干净含忽略项、版本、路径身份、可用空间及工具来源，读当前安装和发布脚本，交具体命令/私有证据目录与清单给 PM。只用本人 mktemp -d -p /var/tmp 私有磁盘目录，专用 HOME、Git 临时身份、npm prefix/cache/config、TMPDIR、XDG、终端目录。确保实际 Node 不是转发器，断开真实用户环境、配置、联网安装和共享资源。真实名单只传主检出 .pi/team/forbidden-names.txt 路径，严禁打印或复制内容，不能因改变 HOME 或用户名而使扫描不生效。核清安装和自测的子命令、测试副本、输出及清理范围，若需容器仍限专用镜像、私有 PID、禁网、只读源码。此步不启动容器或检查、不安装打包。

后续按 PM 指令分段执行，每阶段只做获准命令，长作业用 team_bg_run 并在启动后结束回合，完成唤醒才收取。保留全部原件和退出码，报告用可公开相对路径，私信原件位置。接受标准：

1. 版本与发布前本地检查：候选 team version --check、bash docs/team/tools/release-check.sh --root <固定独立检出> --names-file <实际名单>，只允许未打本地标签导致的明确差异；逐项核公开内容和三种安装，核四份 Teamsmith Skill 的版本及 handover 实际分发范围，不仅看脚本旧的两份检查。再按原生 --self-test 核全部正反例，使用隔离 Git 身份，不碰真实配置。
2. 只保留一个最终发行 tgz。原生检查会清理自己的临时安装，以不改变其行为为前提；如不能保留其临时包，另一次 npm pack --json 输出到私有目录并把这个确切包实装到全新独立 prefix，核对 team help、版本、文件内容/权限、四类 Skill、handover、清理工具、维护测试排除情况、文件数、下载与解压字节数及 SHA-256、npm integrity。最终实装包与所有证据保留到 PM 收取，不以同版本另一个包替代发布。不得改动主检出或冻结源。
3. PM 确认标签后再做标签短核：同一检出、版本与原包一致，按 D226 普通 openspec validate --all、原生 release-check.sh --skip-install 带实际名单，复用同一安装证据。按本仓发布清单核对标签后自测要求。只提供证据，不自行推送、暂存或发布。
