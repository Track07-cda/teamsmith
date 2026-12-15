---
id: V223
title: 0.5.0 发布后核对 GitHub 及 npm 真实安装
agent: verify
category: verify
phase: verify
change: -
specs: verification
anchor: none (infra) — docs/team/RELEASE-PUBLIC.md 第 6 节，公开版本安装检查
branch: task/V223-release-050-public-install
---

独立执行发布后真实安装。不占任何共享锁，不跑 smoke、不发布、不触发远端写入、不读凭据、不改现有项目或用户环境。只写自己分支 docs/team/reports/V223-verify.md 和自己在 /var/tmp 新建的私有目录。后台工具执行，结束回合、完成后收取，不等待或轮询。使用本机真实 Node，隔离 HOME、配置、Git 身份、prefix 和缓存，禁止自动确认任何权限、起实际 PM、改真实 tmux。只做本轮所需真实安装，不用本地检出或旧包冒充公开内容。

第一步现在执行：从 GitHub 公开仓 https://github.com/Track07-cda/teamsmith.git 匿名只读取得 v0.5.0，核对提交 1aa63294752f93c1c65d4f5b228ea5ee2a8ab903、树 ae3a3f896ff80c48603c9fd29c2f8cef1c42446d，确认与 PM 准备的 /var/tmp/rel050-package.NltUzd/source 一致，执行清单路线 A：在全新临时 HOME 运行公开源码 install.sh、核两份 Skill、team help 和版本。若 HTTPS 克隆因网络不可用，保留错误，可采用 GitHub 官方按标签下载源码并与上述提交逐文件核对，不能只用本地仓。记录实际命令、退出、原件和结论，提交后告知 PM。

第二步先查官方 https://registry.npmjs.org/teamsmith/latest。若仍非 0.5.0，只交第一步并等待 PM 来信，不能安装 0.4.8、不重复查询或干等。若已是 0.5.0，核官方版本、下载地址和实际下载 SHA-256 a33aff5e20b2fe6a448475e2a4c404e0c9a8724b9231bd02c363ba12ce02ca2f，与 V222 实装原包一致才能安装。路线 B、C：实际从官方 npm 全新临时 prefix 安装 teamsmith，核版本、两份 Skill 与 help；再用它初始化隔离空项目，核项目内两份 Skill、help、version --check。禁止动真实项目、启动模型、覆盖用户安装、打标签、推送、删除或撤销版本。任何非预期失败保留证据报 PM。报告不写用户名、私有项目名、凭据。每次只本地提交并带 Agent: verify。
