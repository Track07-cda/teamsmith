---
id: V222
title: 独立检查 0.5.0 公开内容、安装与最终发布包
agent: verify
category: verify
phase: verify
change: -
specs: verification
anchor: none (infra) — D284、D289 版本发布准备与精确安装包验证
branch: task/V222-release-050-package
---

按 PM 最新 V222 线程给出的独立检出、固定 SHA 与树执行。你不是版本或修复的作者。只写自己分支的 docs/team/reports/V222-verify.md 和本人在 /var/tmp 的全新私有根；证据、唯一 tgz、包清单留存至 PM 收取。参考 docs/team/RELEASE-PUBLIC.md、V189 报告。既有完整测试 V219、自检 V220、真实 PM V221 不重跑。绝不占跨项目验收锁，不用 team review，不改用户安装、项目、设置或凭据，禁止 push、暂存、发布、打标签与远端 CI。用本席位 team_bg_run 启动并结束回合，完成后收取；保留完整日志与每个退出码。失败记录原件和原因交 PM 决定修正，不自行扩大范围。

1. 核对检出干净，版本 0.5.0，除 docs/team 外与实测 e4173995 逐文件相同，明确本轮包含 P530–533、P535–537。用候选的 team version --check、bash docs/team/tools/release-check.sh --root <冻结源> --names-file <PM主检出>/.pi/team/forbidden-names.txt。只将既有名单路径传给检查，不打印名单。复查之前 V220 任务及 dev3、verify 留言的五处路径在当前公开文件中无命中。预期尚无本地标签的失败可单列，其他失败不可放过。私有 HOME/npm prefix/cache/TMPDIR，使用本机真实 Node，不能令用户名扫描因换 HOME 或换用户名而失效。三条安装路径保留原始证据。
2. 实际 npm pack --json 保留最终完整包（若可直接留用上步实际验过的同一包则不重复），核每个成员和固定源的内容/权限、版本与清单，记录 SHA-256、npm integrity、大小、文件数、完整路径。这个确切 tgz 必须实际装到全新隔离 prefix，核对 team help 与版本；不是用同版本另一个文件代替。执行 release-check.sh --self-test，保留反例结果。不得修改产品文件。出现错误不掩盖，保留已完成项。
3. 仅按清单补性能参考读数，不作为通过阈值：使用本次 V219 的本地固定镜像 fb55302168c01d2e50308c69a69d55285b90b2e6fa2594ac6cc1a3290c7153ce，禁止拉取与重建。按 V219 实测启动路径，从双方可见目录用 distrobox-host-exec podman -- 方式调用宿主（命令按实际语法），使用 --pull=never 及只读固定源。宿主 /var/tmp 新建唯一工作根，容器内经 /run/host/var/tmp 访问；宿主持久化日志及现场。用隔离 TMPDIR 和独立锁路径，不能占用任何共享测试锁；无读数则记实际原因，不替换成别的机器或版本。
4. 先交上述结果，再等 PM 线程给定本地标签进行短核；不自行创建或修改标签。后续只核标签和固定源、清单与同一 tgz 一致，按 D226 执行普通 openspec validate --all、带实际名单的 release-check.sh --skip-install，复用已通过的安装，不重跑整套。每次只本地提交，Agent: verify，报告写明实测事实与未完成项。
