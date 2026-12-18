---
id: V244
title: 独立实测 0.5.1 一次性真实 PM 的关键答复保存
agent: verify
category: verify
phase: opsx-verify
change: -
specs: key-replies
anchor: none (infra) — D308 发布前一次性真实 PM 核对
branch: task/V244-release-051-live-pm
---

D308。非实施者，先读 AGENTS、本人线程、OWNERSHIP、D285–D290、D306–308、V221 任务及报告最后 D289 成功段、V243 与本版 design 末段、skills/teamsmith/tests/live-capture-probe.sh。首轮仅准备，待 PM 提供 P566 固定独立检出和 SHA 再运行。先在 mktemp -d -p /var/tmp rel051-live.XXXXXX 私有根准备，不运行 PM 或测试。复用 V221 最后成功的等效隔离方法和已有临时程序（如可用，先核来源，不复用旧目录、会话、存储、回执），不写入产品。仅用本机实际 Node，Pi 正常认证，模型 deepseek/deepseek-flash；严禁读取或复制凭据、写用户设置、信任或自动确认权限。

原脚本 up 使用调用方 tmux，发送却指另一个地址，不能在现有服务器照跑。仅预备一套同服方案：取消继承 TMUX/TMUX_PANE 和项目身份，私有 TMUX_TMPDIR、显式地址与默认地址一致，先证唯一私有服务器、pane、项目、候选 team 路径、Pi 实际启动和扩展指纹，再从空存储发一条指令，严格输出首行 Release check 051 和末行 [[team-reply]]，不得派工。等本条保存结果完整后再核持久化正文控制行消失、最新来源为 saved 有新编号、索引增长、按编号读回同一正文。收尾仅关闭本次隔离进程并证实退出。异常立即留证停止，禁止重发、换模型、手工 post、占用共享锁或误触现用 PM。准备阶段仅静态核验、准备材料与语法检查，不启动终端、会话、产品、真实请求、容器、门禁或发布。列最小差异、运行前身份核对和命令待 PM 固定版本。本人仅提交 docs/team/reports/V244-verify.md，保留私有原件，公开报告不带私人路径、真实内容或凭据；不合并推送。

03:07 UTC · 已核 f9d0500d 与三份材料。原验证人在自己 V244 工作树按报告命令一次 team_bg_run，启动后结束回合，完成通知后收取。D 和 C 使用 PM 私信原路径，SHA=dee1e969080cb32ead5d0f06c66daaadffbe2311 TREE=c242ce2fb6ad4b316503c030ef90a507e8efc6ba。先确认独立检出干净、相对 efeb122f 产品差异限 P566 八文件，四个版本、包、链接和 common.sh 仅版本变化，新首节中不再写尚未发布；再核原三份私有材料摘要不变、无旧输入。D308 准此次真实 PM，一次启动、一条请求，按报告核对同服、身份、存储及退出。原件保留，失败即停留证，不重试，不启动其他检查。仅提交本人报告。
