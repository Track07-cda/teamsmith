# Teamsmith 0.5.0 · 2026-12-15

GitHub 和 npm 已正式发布，官方 latest 为 0.5.0，公开下载包与发布前实装原包逐字节一致。 D284、D288、D289 授权。发布依据见 reviews/V219.md、V220.md、V221.md、V222.md；已实装原件 297 个文件，SHA-256 `a33aff5e20b2fe6a448475e2a4c404e0c9a8724b9231bd02c363ba12ce02ca2f`。完整检查 5235/0/23、自检 217/0/3、真实 PM 自动保存与按号读取通过、标签短核 18/0/1。性能仅参考，宿主镜像查询退出 127，未取得读数。

仅推送 public main 与本次 v0.5.0。远端读回 `main` 和 `v0.5.0^{commit}` 同为 `1aa63294752f93c1c65d4f5b228ea5ee2a8ab903`，标签对象 `0b7a79eb9884ddfcb8ac66fc6c9d65e3a85fa31c`。GitHub 公开检查 https://github.com/Track07-cda/teamsmith/actions/runs/49475744861 已通过。GitHub API 核对 head_sha=1aa63294，06:01:28Z–06:35:50Z，四组测试和覆盖检查均 success；夜间自检按条件未运行，本地自检见 V220。npm 初次直接使用默认环境退出 1 ENEEDAUTH；随后对同一原包按既有方式仅向发布进程注入认证，官方 npm 暂存退出 0。回执 01aefa54-16d3-40fa-b834-8d725fc94f64，shasum d30f2bb84a2198e580267705eb6a9655768d5f52 与实装原件一致；用户确认网页批准。npm 记录发布时间 07:04:42.766Z，07:08:09Z 从官方 registry 核对 latest 和指定版本均为 0.5.0。实际从 https://registry.npmjs.org/teamsmith/-/teamsmith-0.5.0.tgz 下载的 3,126,175 字节与实装原件完全相同，SHA-1、SHA-256、SHA-512 integrity 均相符。见 .pi/team/state/evidence/REL-0.5.0/registry-verified.json。 原始回执在本机 .pi/team/state/evidence/REL-0.5.0/publish/。

V223 发布后安装与公开 CI 是两项独立检查。外部 HTTPS 克隆及官方标签下载均超时，未拿到完整源码，未执行发布后本地安装；见 a4ad2745、f07191e9。SSH 完整下载中断，后续按用户要求停止下载并取消 V223，临时下载进程已退出；没有再次安装，也不将该项记作通过。三种安装采用 V222 的发布前实测。按 D290，批准后只核对了官方版本与正式包，未重装。
