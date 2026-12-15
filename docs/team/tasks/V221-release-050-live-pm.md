---
id: V221
title: 独立实测 0.5.0 临时真实 PM 的关键回复保存
agent: verify
category: verify
phase: opsx-verify
change: -
specs: key-replies
anchor: none (infra) — D280、D284 与项目 AGENTS 要求的发布前真实会话检查
branch: task/V221-release-050-live-pm
---

仅一次，用候选的 team 启动本机临时真实 Pi PM，验证真实回复保存，不用测试提供者或安装版。非实施者，你已完成自检，不重复。PM 的干净独立检出 /var/tmp/rel050-live.BCQ9tx，必须是 e4173995f5ee8d806d6d5fdcf7f6560f1aecb8f5，树 58e266b343442d8a9c91e6aaad480e2ce0416c15。先核版本与干净。只写自己的任务分支报告和自己新建的私有 /var/tmp 工作根，主检出按项目规程只读任务书，绝不提交本机路径中的个人名称、凭据或真实会话正文。

按 AGENTS.md 末段及候选 skills/teamsmith/tests/live-capture-probe.sh 的真实路径做一次等效隔离实测。先读脚本，不能直接在现用 tmux 下照跑：脚本第 26 行 up 用调用方服务器，第 36 行以后却另指定私有 socket。使用同一个私有 tmux 服务器贯穿 team up、现场核对、发出测试要求和关闭临时 PM；不要在现用服务器建 probe，不改脚本或候选。先证明所有实际命令都只会到同一私有服务器，必要时用单独的 TMUX_TMPDIR、解除继承的 TMUX/TMUX_PANE 及 TEAM_* 项目身份，在临时根按原脚本建立空项目、用候选 team init --no-skills 和 team up；如无法确保隔离，在起真实模型前 BLOCKED。仅使用脚本默认 deepseek/deepseek-flash，正常已配置的 Pi 认证，不能读凭据文件、不能写设置、不能改现有项目、不能发到用户 PM。只用当前进程内的本机可执行 Node。不得改用户信任设置或自动确认权限，无法运行则保留原始原因即停。

本次请求只索取一条含末行标记的简短回复，不让 PM 派发任务或做实际开发。以原脚本的请求、实际进程/版本、持久化消息与本次 journal 最新记录为准。先留准确的存储大小和已有编号，再查同一次回复：持久化正文无标记、最新来源 saved 且编号为新整数、回复存储字节确实增加，team reply show 读出同号正文。不得用此前回复、人工发帖或只凭屏幕/自述认定成功。首个失败即停，不二次发请求、重试或更换模型。无论成败都关闭且仅关闭本次私有服务器和临时 PM，核对已退出，保留隔离证据供 PM 查阅。

由本人 team_bg_run 一次启动，结束回合后回执收取；不使用 team review 或任何共享验收锁，不跑 smoke、自检、性能、安装、发布或远端操作。docs/team/reports/V221-verify.md 记录结论、命令、原始收据路径/哈希、隔离依据、运行与清理结果，不写秘密；本地提交，Agent: verify，不推送。