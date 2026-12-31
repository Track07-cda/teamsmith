# teamsmith · 任务板

> **读这份账本之前**：仓库在 2026-10-04 被 `git filter-repo` 改写过一次（把审计证据层移出仓库，见 `DECISIONS.md` 的 D94）。
> 因此**记录里引用的提交哈希多数指向改写前的历史**，在当前仓库里解析不到；它们是历史文本，不是可核对的对象。
> 可核对的是：报告/复验记录里给出的**命令与数字**（重跑即可），以及改写之后新写的记录里的哈希。

> PM 维护；agent 只读。状态：`todo` / `wip` / `review`(已交付待复验) / `done` / `blocked` / `dropped`
> 工具：`team task <ID> --title ...` 建行 ｜ `team board set <ID> <状态>` 改状态 ｜ `team board ls`
> 每个 ID 只留一行：历史上一行两用的（V1.1 · M4.3 · M6.3）已把两行内容与依赖合并进一行并注明（D98）。

| ID | 任务 | Agent | 分支 | 依赖 | 状态 | Teamsmith Updated UTC |
|---|---|---|---|---|---|---|
| — | （还没有任务：`team task T1.1 --title "第一个任务" --agent dev`） | - | - | - | dropped |
| T1.1 | smoke 快慢分层：给门禁一个 60 秒内的快模式 | dev | - | - | done |
| V1.1 | 对抗性复核：文档一致性不变量与 review --dir 只读性（此 ID 曾被两用：另一行是 spec-delta-gate 的 re-verify，与 V2 重复，已合并，见 D98） | verify | - | P2.1 | dropped |
| M3.0 | Agent adapter layer: any TUI agent | dev | - | - | done |
| V3.0 | Adversarial verification: agent adapter layer | verify | - | - | done |
| M3.2 | Adapter hardening: V3.0 findings F1/F4/F5/F6/F7/F8 | dev | - | - | done |
| M3.3 | Monitor hardening: V3.0 findings F2 (OOM) / F3 (control chars) | dev2 | - | M3.0 | done |
| M3.4 | Flip stale expectations in the V3.0 verification package | dev2 | - | M3.2 | done |
| M4.1 | English for the remaining reference docs + SCOPE.md | dev | - | - | done |
| V4.0 | Adversarial verification: core lifecycle | verify | - | - | done |
| M2.5 | PM memory manual (references/memory.md) | dev | - | - | done |
| M4.3 | Make the two stuck-worker paths visible（queued until V4.0 lands）｜ Signal honesty: stuck agents, wedged panes, draft reports, squash noise, false settles（此 ID 曾被两用：两行都是 done，已合并，见 D98） | dev | - | M4.1, M6.3 | done |
| M5.1 | magic-context + OpenSpec as required dependencies (doctor fails without them) | dev | - | - | done |
| M5.2 | Adopt OpenSpec: specs + change workflow + gates | dev2 | - | - | done |
| M6.1 | State honesty: durable task record, board writes, close claims | dev | - | V4.0 | done |
| M6.2 | Review evidence integrity: branch guard, dirty/ignored/timeout/no-gates/--strong/revision | dev2 | - | V4.0 | done |
| M6.3 | Dispatch/notify/boundary: branch match, PM inbox, real recipients, empty-target guard ｜ + F30 wrapper proof + OpenSpec protocol guidance（此 ID 曾被两用：两行都是 done，已合并，见 D98） | dev | - | V4.0, M6.5 | done |
| M6.4 | Digest/version/meeting: upstream-aware, id parsing, SIGPIPE, reload claim, TTL | dev2 | - | V4.0 | done |
| M6.5 | False PM liveness (breaks up + own gate) and honest TIMEOUT attribution | dev | - | M6.2 | done |
| M5.3 | Spec falsifiability lint (openspec validate does not check scenarios) | dev2 | - | M5.2 | done |
| M7.1 | Migration and upgrade guide + doctor pointer | dev | - | v1.22.0 | done |
| M7.2 | Watchdog single-tick jitter root cause | dev2 | - | v1.22.0 | done |
| M7.3 | English-only invariant as a suite assertion + installer duplicate-symlink fix | dev | - | M7.1 | done |
| M7.5 | Dispatch startup-verification flake (B3): diagnose and make deterministic | dev | - | M7.3 | done |
| M8.1 | PM side adapts too: any TUI agent CLI (default Pi byte-identical) | dev | - | v1.24.0 | done |
| M8.2 | Worker-side bare-name resolution + exit evidence (silent failure with a success line) | dev2 | - | v1.25.0 | done |
| M9.1 | OpenSpec guidance = process management (explore→PM→propose→dev→verify→user→archive) | dev | - | v1.26.0 | done |
| E1 | explore: spec backfill (M6–M8 behaviors missing from openspec/specs) | dev2 | - | v1.27.0 | done |
| P1 | propose: spec-delta-gate (C0, gate-time MODIFIED-delta check) | dev2 | - | E1 | done |
| M9.2 | done evidence must understand pipeline phases (explore/propose/verify/archive) | dev2 | - | v1.27.0 | done |
| P2 | apply: spec-delta-gate (C0 checker in spec-lint + smoke + doc) | dev | - | spec-delta-gate | dropped |
| V1 | verify: spec-delta-gate — differential vs openspec archive (adversarial) | verify | - | P2 | done |
| M9.4 | pending verification must not outlive the board's decision | dev2 | - | M9.2 | done |
| P2.1 | apply rework: close V1 findings F1–F5 (differential parity) | dev | - | V1 | dropped |
| V2 | re-verify spec-delta-gate after F1–F5 rework (verifier's own matrix as the net) | verify | - | P2.1 | done |
| E2 | explore: scope and split for C1 launch-and-adapter-evidence | dev2 | - | E1 | done |
| P2.2 | apply rework 2: close F-V2-1 (symlinked delta spec.md invisible to the gate) | dev | - | V2 | dropped |
| P3 | propose: launch-and-adapter-evidence (C1) | dev2 | - | launch-and-adapter-evidence | done |
| P2.3 | apply rework 3: escaping symlink must be a named refusal (premise was measured false) | dev | - | P2.2 | dropped |
| V3 | re-verify spec-delta-gate after P2.2+P2.3 (links; judge the D17 dispute independently) | verify | - | P2.3 | dropped |
| M9.3 | dispatch must not stack a second task on one agent (D16 tool half) | dev2 | - | M9.4 | done |
| E3 | explore: human draft entry + deferred delivery while the PM is typing (D20) | dev2 | - | D20 | done |
| P2.4 | apply rework 4: close F-V3-1 (symlinked change dir) + realpath generalization | dev | - | V3 | dropped |
| P5 | propose: deferred-delivery-and-draft-entry (D20 option B) | dev2 | - | deferred-delivery-and-draft-entry | done |
| V4 | final verify: spec-delta-gate after P2.4 (exit criterion: zero reachable disagreements) | verify | - | P2.4 | dropped |
| M9.7 | kill the two smoke timing flakes (bounded polling) | dev2 | - | v1.30.0 | done |
| P2.5 | apply rework 5: contain walk roots + enumerate dot change dirs (F-V4-A/B) | dev | - | V4 | dropped |
| P7 | propose: rename-watchdog-to-pulse (D22; alias period; spec strategy a/b) | dev2 | - | rename-watchdog-to-pulse | done |
| V5 | final verify: spec-delta-gate after P2.5 (decides the archive question) | verify | - | P2.5 | done |
| M9.5 | verify-task record binds the reviewed revision, not the verifier branch | dev | - | v1.31.0 | done |
| M9.6 | done evidence requires a committed report (zero-commit hole) | dev2 | - | v1.31.0 | done |
| P4 | apply: launch-and-adapter-evidence (C1 补账：adapter 引擎 + PM 存活证据进规格库) | dev | - | launch-and-adapter-evidence | done |
| E4 | explore: pulse 面板的 TUI 重写（D19 第一步：选型/分发/布局/降级） | dev2 | - | D19 | done |
| V6 | verify: launch-and-adapter-evidence（补账三层验证 + 交付诚实性裁决） | verify | - | P4 | done |
| P9 | propose: pulse-tui-panel（Ink+TSX 单文件新前端，monitor.mjs 留作数据层） | dev2 | - | pulse-tui-panel | done |
| P6 | apply: deferred-delivery-and-draft-entry（输入框守卫 + 延后队列 + 草稿窗口） | dev | - | deferred-delivery-and-draft-entry | done |
| M9.8 | watchdog 的唤醒计数 = digest 的可行动列表（同源同过滤） | dev2 | - | v1.33.0 | done |
| V7 | verify: deferred-delivery-and-draft-entry（E3 七条攻击面 + 多行草稿投递） | verify | - | P6 | done |
| V8 | verify: P6 rework——六条 finding 关闭确认 + F3b 二值裁决 + 新表面攻击 | verify | - | P6 | done |
| V9 | verify: P6 rework 2 收口（N1 真实 Pi 确认 + 残余行裁决 + 新表面攻击） | verify | - | P6 | done |
| M10 | apply: drop-spec-lint（删除自研规格检查器，门禁回归 validate+smoke） | dev2 | - | drop-spec-lint | done |
| P8 | apply: rename watchdog → pulse（代码先行；规格增量归档前由 PM 刷新） | dev2 | - | rename-watchdog-to-pulse | done |
| V10 | verify: 收口裁决（残余行逐行判 + 收敛判据） | verify | - | P6 | done |
| P10 | apply: pulse-tui-panel（Ink 面板重写） | dev | - | pulse-tui-panel | done |
| M11 | bootstrap 把 PM 窗口名固定写成 pm + doctor 漂移报警 | dev | - | - | done |
| M12 | 修 smoke PM 适配器段抖动（V9-E1：量出来→修→翻转证据） | dev | - | - | done |
| E6 | explore: pulse 控制台化 + 输入框状态数据通道（Pi 扩展 API 可行性实测） | dev2 | - | - | done |
| P11 | propose: pulse-console 实施提案（设计已定稿，E6 可行性已接受） | dev2 | - | pulse-console | done |
| P12 | apply: pulse-console B1（数据装配异步化+缓存化） | dev | - | pulse-console | done |
| P13 | apply: pulse-console B2（消息入口+三个动作） | dev | - | pulse-console | done |
| P14 | apply: pulse-console B3（三页+设置+鼠标+i18n+响应式+q 收起） | dev | - | pulse-console | done |
| V15 | verify: pulse-console 整变更对照设计定稿 | verify | - | pulse-console | done |
| M14 | 派单模型解析：配置压过名册旧记录（用户的 k3-256k 规则实测没生效） | dev2 | - | - | done |
| M16 | 沟通纪律：代号必须随身带人话名字（PM 汇报/CLI 输出） | dev2 | - | - | done |
| V16 | verify: pulse-console 收尾（包钉更新 + 全量 0 bad + 新表面攻击） | verify | - | pulse-console | done |
| M17 | 打字未发送的收回纪律：不留字在用户框里（用户实测） | dev2 | - | - | done |
| M18 | cmd-status.sh:463 team_watchdog_state_text 未定义（P8 改名漏网） | dev3 | - | - | done |
| M19 | PM 启动指引缺口：pulse 没在跑要明说拉起来（SKILL.md + AGENTS 模板） | dev3 | - | - | done |
| M20 | 门禁计时断言假红：27-d 取多次中位 + 26-m 同族复查 | dev2 | - | - | done |
| M21 | 控制台收尾：英文设置浮层键列窄 + F-V16-4/5 写实然 + F-V16-6 升级条目 | dev3 | - | - | done |
| M22 | 移除 skills/pi-team 兼容软链（用户拍板提前结束别名期） | dev2 | - | - | done |
| E7 | explore: teamsmith 拆成日常 skill + 初始化 skill 的边界与代价 | dev | - | - | done |
| E8 | explore: harness 能力探测 + 后台任务完成通知插件（pi 扩展形态） | verify | - | - | done |
| M23 | smoke 并发互相卡死：夹具改私有 tmux socket 或全量门禁互斥 | dev2 | - | - | done |
| M24 | PM 空闲时空框仍 draft-race + 收回零成功：投递守卫误判调查 | dev2 | - | - | done |
| V16.1 | flip 包补丁静默落空：破环补丁必须落空即红 + 重钉到 M21 后的 bundle | verify | - | - | done |
| M25 | 复验基建：TEAM_REVIEW_* 覆盖项泄漏进门禁环境 + 后台窗口跑 review 必挂 6i | dev2 | - | - | done |
| P15 | propose: split-teamsmith-init-skill（E7 轻拆形态，用户拍板直接拆） | dev | - | - | done |
| P16 | apply: split-teamsmith-init-skill（提案已 ACCEPTED） | dev3 | - | - | done |
| V17 | verify: split-teamsmith-init-skill（P16 apply 的独立验证） | verify | - | - | done |
| M26 | doctor/init 探测 harness 与后台任务包 + 推荐文案（E8 P1） | dev3 | - | - | done |
| M27 | 自写 team-bg.ts：团队后台任务车道（E8 P2，用户拍板自写） | dev2 | - | - | done |
| M29 | init/doctor UX：插件只报已装+推荐只限必需；名册改最小起点 | dev3 | - | - | done |
| M30 | draft-race 误判第五起：chars 折叠精确匹配在真实 payload 上失手 + 守卫缺诊断日志 | dev2 | - | - | done |
| P17 | propose: pulse-console 条目详情查看器（board/条目 → 渲染 markdown 详情） | dev | - | - | done |
| P18 | apply: console-board-page（看板页+markdown 详情+有界帧；提案已 ACCEPTED） | dev3 | - | - | done |
| M28 | tmux 接触型测试进 podman 容器 + 裸 tmux 调用 lint | dev2 | - | - | done |
| V18 | verify: console-board-page（P18 三批 apply 的独立验证） | verify | - | - | done |
| M31 | 容器镜像补 procps + digest 警告未入账的复验/报告记录 | dev2 | - | - | done |
| M32 | smoke 的 tty 敏感探针自 detach stdin（PM 在 tmux 窗口直接跑门禁必绿） | dev2 | - | - | done |
| M33 | 调查：smoke 运行中 $TMP 写入瞬时 ENOENT（bg6 的 50 红，串行复跑不复现） | dev2 | - | - | done |
| P18.1 | --title | fix: 两栏排版共享预算饿死右栏（用户实机发现） | - | --agent | done |
| M34 | work 页看板卡：活跃态置顶（用户拍板） | dev3 | - | - | done |
| M35 | smoke 抖动清查：attempts state=idle（两连）与 M25-② 对照组（一见） | dev2 | - | - | done |
| M36 | tmux 破坏性调用闸门：PATH 包装器记录+拒绝打默认 server 的 kill（默认 server 死亡事故第 5 次） | dev | - | - | done |
| M38 | public-release-prep：打包与发布准备（准备工作，不发布） | dev-bob | - | - | done |
| M37 | worker 存活探测：看 pane 进程树而不是 pane_current_command（假「停了」告警） | verify | - | - | done |
| M39 | 6k④ 夹具竞态：断言前要有界等到窗口成型 + 失败信息带现场 | verify | - | - | done |
| M40 | 身份一律以运行时目录为准：TEAM_* 环境变量不许静默赢过 cwd | dev3 | - | - | done |
| M41 | shim socket 解析复刻 tmux 的 TMUX_TMPDIR 回退（第 6 次默认 server 死亡实证） | dev2 | - | - | done |
| P19 | propose: 写信光标+图片粘贴+线程改名 | dev-bob | - | - | done |
| P20 | apply: panel-ergonomics（六批） | dev2 | - | - | done |
| M43 | inbox 唤醒重放：42 条假新消息投递两次 | dev | - | - | done |
| M44 | 门禁守卫：跟踪文件不许有冲突标记 | verify | - | - | done |
| P21 | propose: 控制台配置项目设置 | dev-bob | - | - | done |
| M45 | pi 更新横幅把输入框判据读成 BUSY | dev2 | - | - | done |
| P22 | apply: console-project-settings（四批） | verify | - | - | done |
| M46 | 投递降级要可见（扩展 skip setup 静默丢快路径） | dev3 | - | - | done |
| M47 | CI 可移植性：48 条红分类与修复 | dev2 | - | - | done |
| M48 | 看板重复 ID：聚焦卡死 + board add 不设防 | dev3 | - | - | done |
| M49 | 项目设置 key 的 i18n 标签 | verify | - | - | done |
| M50 | 读操作性能：消灭每文件子进程扇出（digest 89s→） | dev | - | - | done |
| P23 | change 为中心：一任务一 change + B 锚点（propose） | dev-bob | - | - | done |
| P24 | change 纪律 apply（B1/B3-B7；B2 待 M48/49/50） | dev-bob | - | - | done |
| P25 | 收件箱投递韧性：假缩容/重扫收敛/过期不唤醒（propose） | dev2 | - | - | done |
| P26 | 门禁资源纪律：复验超时不含排队 + 性能断言负载前提（propose） | verify | - | - | done |
| P27 | 门禁资源纪律 apply（排队记账 + 负载前提） | verify | - | - | done |
| P28 | 收件箱投递韧性 apply（offset/证据/过期门/账本 + 生产者裁切） | dev2 | - | - | done |
| M51 | 门禁夹具环境假设：镜像缺 /usr/bin/time + 35e 核数依赖 | verify | - | - | done |
| M50a | M50 收尾：写报告与证据（实现已就绪） | dev2 | - | - | done |
| M50b | M50 合并 main：三处冲突按语义解决 + 合并结果跑门禁 | dev2 | - | - | done |
| M52 | inotify 配额耗尽：唤醒降级可见 + 轮询兜底 + 夹具可分辨（propose） | verify | - | - | done |
| M53 | watch-degradation apply（记录/兜底/doctor 余量/门禁前提） | dev2 | - | - | done |
| M54 | 设置视图：有选择就给选择（schema 驱动，bool/enum/model/数值） | dev-bob | - | - | done |
| M55 | 设置选项 apply（choices 字段 + 选择器 + suggest 列） | dev3 | - | - | done |
| M56 | watch-degradation 独立验证（含界面首帧红是否环境所致） | verify | - | - | done |
| M57 | 性能测试与全量门禁拆分（perf-suite-split，propose） | dev-bob | - | - | done |
| M58 | perf-suite-split apply（正确性门禁去性能判定 + 独立性能套件） | dev2 | - | - | done |
| M59 | pty 夹具健壮性：稳定帧等待 + 清理按键状态确认 + 失败自带现场 | dev3 | - | - | done |
| M60 | settings-choice-editors 独立验证（反硬编码 / 读=校验 / 模型词汇 / 写入路径） | dev | - | - | done |
| M61 | 规格回填 2026-09：六条已落地的跨任务规则写进契约 | dev-bob | - | - | done |
| M62 | spec-backfill 证据核对（apply：逐行核对 + 两条翻转） | dev-bob | - | - | done |
| M64 | perf-suite-split 独立验证（正确性门禁不判性能 / 套件自述 / 守卫双向 / CI 两结论） | verify | - | - | done |
| M63 | 授权模型重做：按目标归属判定 + argv 一次性授权（方案 2） | dev-bob | - | - | done |
| M65 | 设置选择重做：先测延迟根因再改交互（选中直写 / 其他才手动） | dev2 | - | - | done |
| M66 | perf.sh：--in-container 校验钉死信号，宿主直跑可见拒绝（M64 F2） | dev | - | - | done |
| M67 | 授权模型重做 apply（判定按目标 + argv token + 夹具/翻转） | dev-bob | - | - | done |
| M69 | perf.sh：--in-container 要求镜像自带标识文件（F2 复验逃逸） | dev | - | - | done |
| M70 | spec-backfill 独立验证（含 boundary 与 M67 后现实的逐字核对） | dev2 | - | - | done |
| M71 | 回填 delta 修订：移除 boundary 三行（归 tmux-gate-grant-redesign） | dev-bob | - | - | done |
| M73 | perf.sh：标识文件不得是挂载点 + 信任边界成文（M64 F2 第三轮） | dev | - | - | done |
| M68 | 设置选择重做 apply（直写交互 + 交互路径不等读 + 读一遍） | dev2 | - | - | done |
| M74 | settings-choice-editors 重做独立验证（直写 argv / 零读取 / 危险值例外 / 读一遍等价） | dev | - | - | done |
| P29 | 设置视图：按功能分组 + 重启类颜色 + 滚轮（propose） | dev-bob | - | - | done |
| M75 | tmux 闸门重做独立验证（按目标判定 / 环境零授权 / token 两态 / 夹具纪律） | dev3 | - | - | done |
| P30 | 设置视图 apply（第 10 列 group + 功能域分组 + 行级 class + 滚轮） | dev-bob | - | - | done |
| P31 | 设置视图分组独立验证（单一真源/功能域/词+tone/滚轮/基线未动） | dev2 | - | - | done |
| P32 | 设置视图修订：标题可辨识 + 用满窗口高度 | dev-bob | - | - | done |
| P33 | team_bg_run 结果带原始命令（超长缩略，按码点切） | dev2 | - | - | done |
| P34 | scope 收窄为 Pi-only（契约 + init 检测 + 接缝标注，propose） | dev3 | - | - | done |
| P35 | README 示例 pin 对齐 + 纳入版本一致性检查 | dev | - | - | done |
| P36 | PM 会话交接：--fresh-pm + init 交接段 + 同 cwd 活会话提示 | dev2 | - | - | done |
| P37 | 安装形态对齐 openspec：npm 全局 CLI + 项目内 init 装 skill（propose） | dev2 | - | - | done |
| P38 | dispatch 守卫：apply 任务不得派给 verify 席位（propose） | dev3 | - | - | done |
| P39 | pi-only-scope apply（宣称面 Pi-only + 接缝 frozen 标注） | dev3 | - | - | done |
| P40 | npm CLI + team init 装 .pi/skills（apply，等 P39） | dev2 | - | - | done |
| P41 | pi-only-scope 独立验证（禁语/措辞/问卷/四键/两版渲染） | dev | - | - | done |
| P42 | settings-view-groups 独立验证（含 P32 修订面） | dev | - | - | done |
| P43 | 门禁指纹假红 + 记录可见性 + --json 空 override（propose） | dev-bob | - | - | done |
| P44 | pty 夹具负载前提（忙机不许假红）propose | dev3 | - | - | done |
| P45 | change-centric-discipline B2 apply（digest 归组 + 面板 token） | dev2 | - | - | done |
| P46 | 名册写入路径 + 路线真诚性检查（propose，等席位） | dev | - | - | done |
| P47 | ledger-and-gate-noise apply（指纹/记录可见性/JSON） | dev-bob | - | - | done |
| P48 | pty 负载前提 apply（前提行/延长/归因/实验守卫） | dev3 | - | - | done |
| P49 | 席位窗口无声消失：死 pane 留现场（propose，等席位） | verify | - | - | done |
| P50 | 测试不许漏 /tmp（夹具回收 + 占用可见）propose | - | - | - | done |
| P51 | npm 变更独立验证 | dev | - | - | done |
| P52 | pty 负载前提独立验证 | dev2 | - | - | done |
| P53 | test-tmp-hygiene apply（临时根拥有者/回收/sweep/doctor） | dev3 | - | - | done |
| P54 | ledger-and-gate-noise 独立验证 | verify | - | - | done |
| P55 | agent-pane-survivability apply（pane 现场 + 四态） | dev | - | - | done |
| P56 | 门禁段落自述/超时/现场（propose） | dev-bob | - | - | done |
| P57 | 信任弹窗不许把夹具判红（propose） | - | - | - | done |
| P58 | F1 尾单：pm 行同源 + R5 文字 | dev-bob | - | - | done |
| P59 | trust-prompt apply（覆盖层判定 + 信任提示行） | dev-bob | - | - | done |
| P60 | test-tmp-hygiene 独立验证 | verify | - | - | done |
| P61 | trust-prompt 独立验证 | dev3 | - | - | done |
| P62 | 夹具等数据态（propose） | dev-bob | - | - | done |
| P63 | 单行草稿被读成空框（高优先级 propose） | dev3 | - | - | done |
| P64 | container-tmux 临时根合规（小） | - | - | - | done |
| P66 | 排队超时要大声失败（小） | dev-bob | - | - | done |
| P67 | 单行草稿 apply（高优先级） | dev3 | - | - | done |
| P68 | 夹具等数据态 apply（含 CI 红的修法） | dev-bob | - | - | done |
| P69 | change-centric 独立验证 | verify | - | - | done |
| P65 | agent-pane 独立验证 | dev2 | - | - | done |
| P70 | 门禁段落自述 apply | dev2 | - | - | done |
| P71 | 唤醒重复投递：投递要幂等（propose） | verify | - | - | done |
| P72 | 手工 notify 的 sender 记成 pm（propose） | verify | - | - | done |
| P73 | 审计日志毒化隔离扫描（propose） | dev | - | - | done |
| P74 | 单行草稿独立验证 | dev2 | - | - | done |
| P75 | 尾部现场尾空行裁剪（小） | dev3 | - | - | done |
| P76 | 合并前查未入账记录 | dev-bob | - | - | done |
| P77 | 审计日志排除 apply | dev2 | - | - | done |
| P78 | 下边框候选选择（propose） | verify | - | - | done |
| P79 | digest 段号重复修正（小） | dev | - | - | done |
| P80 | 下边框最低候选 apply | dev3 | - | - | done |
| P81 | 唤醒幂等 apply | dev2 | - | - | done |
| P82 | sender 归属 apply | dev-bob | - | - | done |
| P83 | 审计排除独立验证 | dev3 | - | - | done |
| P84 | 下边框独立验证 | dev | - | - | done |
| P85 | 夹具等数据态独立验证 | verify | - | - | done |
| P86 | F1 修复：框必须含光标 | dev3 | - | - | done |
| P87 | bg 排除改确切路径 | dev3 | - | - | done |
| P88 | infra 修正确认（P75/P79） | verify | - | - | done |
| P89 | 唤醒幂等独立验证 | dev | - | - | done |
| P90 | 下边框重验（换人） | dev2 | - | - | done |
| P91 | 合并后核对（D49） | dev-bob | - | - | done |
| P92 | 审计排除重验（换人） | verify | - | - | done |
| P93 | sender 归属独立验证 | dev3 | - | - | done |
| P94 | SCENE_LINES=0 边界（极小） | dev2 | - | - | done |
| P95 | post-merge 基准细化（低） | dev-bob | - | - | done |
| P96 | 合并流程两检查复核 | verify | - | - | done |
| P97 | 门禁分段预算（propose） | dev3 | - | - | done |
| P98 | 门禁分段预算 apply（优先） | dev3 | - | - | done |
| P99 | 名册写入 apply | dev | - | - | done |
| P100 | infra 两件确认（P66/P94） | verify | - | - | done |
| P101 | 席位死因分类 + 通报（propose） | verify | - | - | done |
| P102 | 模型 id 形状（model 段可含 /）propose | dev | - | - | done |
| P103 | CI 镜像 ETXTBSY（infra apply） | dev-bob | - | - | done |
| P104 | 名册写入/用法诚实性 独立验证 | dev-bob | - | - | done |
| P105 | 名册返工（空白名/记录同源） | dev | - | - | done |
| P106 | 夹具尊重 TEAM_TMP_KEEP（infra apply） | dev-bob | - | - | done |
| P107 | 名册返工后的换人重验 | verify | - | - | done |
| P108 | 门禁段落账目 独立验证 | dev-bob | - | - | done |
| P109 | 巡逻误报：wip 报告不唤醒 PM | dev-bob | - | - | done |
| P110 | 门禁段落账目返工（F2/F1） | dev2 | - | - | done |
| P111 | 门禁段落账目 复验（P110 后） | dev3 | - | - | done |
| P112 | 门禁分段预算 独立验证 | dev2 | - | - | done |
| P113 | 席位死因分类 + 通报 apply | dev3 | - | - | done |
| P114 | 模型 id 形状 apply | dev | - | - | done |
| P115 | §36 嵌套跑断言假红（infra apply） | dev-bob | - | - | done |
| P116 | 模型 id 形状 独立验证 | verify | - | - | done |
| P117 | 选段返工（副本可解析 + needs 闭包） | dev | - | - | done |
| P118 | 席位死因 独立验证 | dev2 | - | - | done |
| P119 | 门禁分段预算 复验（P117 后） | verify | - | - | done |
| P120 | §36⑦ 深 TMPDIR 环境假红（infra apply） | dev-bob | - | - | done |
| P121 | 看板显示层（卡片标题 + 车道折叠）propose | dev2 | - | - | done |
| P122 | tmp-hygiene：归属证据 + 拒绝不阻塞 + tmux 残留可见 | dev-bob | - | - | done |
| P123 | 看板显示层 apply（卡片标题 + 车道折叠） | dev3 | - | - | done |
| P124 | 看板显示层 独立验证 | verify | - | - | done |
| P125 | 看板折叠 宽度自适应（宽屏省列/窄屏省行） | dev3 | - | - | done |
| P126 | 模型窗口解析认 :思考档 后缀（修 09-21 痛点） | dev-bob | - | - | done |
| P127 | 等待引擎长帧假缺（pipefail + grep -q SIGPIPE） | dev | - | - | done |
| P128 | 窄档折叠行左对齐卡片列 | dev2 | - | - | done |
| P129 | P127 独立复验（含 26 处守卫语义） | dev3 | - | - | done |
| P130 | CI 省额度：paths-ignore + 只构建一次镜像 | dev | - | - | done |
| P131 | 破坏性调用记录长保留（propose） | dev3 | - | - | done |
| P132 | 破坏性记录长保留（apply） | dev2 | - | - | done |
| P133 | 破坏性记录长保留 独立验证 | verify | - | - | done |
| P134 | 会议机制：发现性+收尾+投递安全+规格（propose） | dev3 | - | - | done |
| P135 | infra tidy：镜像确定性 + close 清分支 + iproute2 + 一行 fallback | dev | - | - | done |
| P136 | 派单摩擦与幂等（propose） | dev2 | - | - | done |
| P137 | references 反面清单（常见被拒与修法） | dev-bob | - | - | done |
| P138 | <peer-c> 报告复现：team say 脏工作树投递 | verify | - | - | done |
| P139 | meeting-liveness apply（发现性/收尾/投递安全/身份/标识） | dev3 | - | - | done |
| P140 | dispatch-friction apply | dev2 | - | - | done |
| P141 | 容量地板补磁盘腿（propose） | dev-bob | - | - | done |
| P142 | 14b 判据按主题判（harness 语境豁免） | dev | - | - | done |
| P143 | 投递真相：几何假 BUSY 卡消息 + notify 命名一致（propose） | verify | - | - | done |
| P144 | capacity-floor-disk apply（磁盘腿 + schema 注册） | dev-bob | - | - | done |
| P145 | spec 理据自洽（公开可读，先量后议） | dev2 | - | - | done |
| P146 | 公开树也要能诚实跑门禁（propose） | - | - | - | done |
| P147 | delivery-truth apply（真帧几何 + 阻碍如实 + notify 同名） | - | - | - | done |
| P148 | product-checkout-gate apply（公开树可见 SKIP + 两向有牙） | - | - | - | done |
| P149 | dispatch-friction 独立验证 | verify | - | - | done |
| P150 | spec 理据自洽 apply（四处重写 + id 键 + 走查） | - | - | - | done |
| P151 | dispatch-friction 返工（修法可粘贴 + 一次列全 + 产出时点） | dev3 | - | - | done |
| P152 | 公开发布面独立验证（证伪我自己的脚本） | verify | - | - | done |
| P153 | meeting-liveness 独立验证 | verify | - | - | done |
| P154 | 只杀自己的 PID：pkill/killall 闸门 + 停作业入口 + lint | - | - | - | done |
| P155 | notify 身份：工作树外目录会不会记成 pm | dev2 | - | - | done |
| P156 | 26-c 纯文本对比要归一实时读数（假红） | - | - | - | done |
| P157 | delivery-truth 独立验证 | - | - | - | done |
| P158 | 门禁自证：树在跑动中被改 → 报无效而不是报红 | dev3 | - | - | done |
| P159 | safe-signal-discipline apply（模式拒 / pid 放行 / 记录保留 / lint） | - | - | - | done |
| P160 | meeting-liveness 返工（F1 账本 / F2 标识宽度 / F3 不许造 task） | - | - | - | done |
| P161 | 文档更正：巡检会自动续跑停了的席位 | - | - | - | done |
| P162 | 隔离前置：破坏性段开跑前必须证明私有 socket 生效，否则硬停 | - | - | - | done |
| P163 | delivery-truth 两条 finding：配方重置现场 + 钉版本与 1.0.0 真帧 | dev-bob | - | - | done |
| P164 | pgrep/pidof 要不要纳入信号闸门（propose） | verify | - | - | done |
| P165 | capacity-floor-disk 独立验证（补派） | - | - | - | done |
| P166 | safe-signal-discipline 独立验证 | - | - | - | done |
| P167 | signal-gate-pgrep apply（窄规则 + 真身路由 + 逐形态红侧） | dev-bob | - | - | done |
| P168 | 夹具排除后台作业账本 bg.log（假红） | - | - | - | done |
| P169 | safe-signal-discipline 返工：bg stop 边界 + 一致 fail-closed + 勾选 | - | - | - | done |
| P170 | product-checkout-gate 独立验证 | - | - | - | done |
| P171 | 夹具 state 守卫收窄到夹具自己的路径（活运行时下不可满足） | - | - | - | done |
| P172 | 巡检叫醒的去重键按类别而非计数（15 分钟噪声） | verify | - | - | done |
| P173 | 产品面检出里 §31 lint 被跳过（探针牙齿一红） | dev2 | - | - | done |
| P174 | pulse-nudge-key apply（类别集合去重 + 三条红侧） | dev | - | - | done |
| P175 | safe-signal-discipline 换人复验（P169 之后） | dev3 | - | - | done |
| P176 | signal-lint 豁免清单里的内部面（产品面假红） | dev | - | - | done |
| P177 | product-checkout-gate 换人复验 | verify | - | - | done |
| P178 | P162 隔离前置硬停的独立验证 | verify | - | - | done |
| P179 | dispatch-friction 换人复验（P151 之后） | - | - | - | done |
| P180 | P162 返工：隔离前置只看首参（-S/-L/命令链可绕过） | dev | - | - | done |
| P182 | meeting-liveness 换人复验（P160 之后） | dev | - | - | done |
| P183 | pulse-nudge-key 独立验证 | dev2 | - | - | done |
| P184 | spec-rationale-self-contained 独立验证 | - | - | - | done |
| P185 | spec-refs 返工：确切相等 + 畸形行不许丢弃 | dev | - | - | done |
| P186 | P180 隔离前置的独立验证（换人） | verify | - | - | done |
| P187 | safe-signal 返工：state/bg 目录自身也必须在项目内 | dev3 | - | - | done |
| P188 | 隔离前置返工：一份分类器 + 命令链 + 别名 + builtin command | dev3 | - | - | done |
| P189 | safe-signal-discipline 第三轮复验 | verify | - | - | done |
| P190 | P188 一份分类器的独立验证（换人） | dev2 | - | - | done |
| P192 | P192 · 重写 `pulse-nudge-key` 的 delta（归档基线已前进） | dev | - | - | done |
| P193 | P193 · 重写 `meeting-liveness` 的 delta（归档基线已前进） | dev | - | - | done |
| P191 | P191 · `spec-rationale-self-contained` 换人复验（P185 修了 F1/F2 之后） | verify | - | - | done |
| P194 | delivery-truth 独立验证（P163 之后） | verify | - | - | done |
| P195 | bg list 与 bg stop 同一条规则（读面不许说谎） | dev-bob | - | - | done |
| P196 | safe-signal-discipline 第四轮复验（P195 之后） | verify | - | - | done |
| P197 | 判据要数标记条数（同 ID 重复不许蒙混） | dev | - | - | done |
| P198 | delivery-truth delta 重写（MODIFIED 少基线场景） | dev | - | - | done |
| P199 | delivery-truth 再复验（P197 之后） | verify | - | - | done |
| P200 | 18c 退场引用断言钉在临时状态（归档后必红） | dev | - | - | done |
| P201 | 主检出里的席位线索不许静默记成 pm | dev2 | - | - | done |
| P202 | routes.sh 翻转②未兑现（变异可能没落地） | dev | - | - | done |
| P203 | 独立验证 P201（发送者身份） | verify | - | - | done |
| P204 | spec 同步：发送者身份的拒绝规则 | dev2 | - | - | done |
| P205 | sender-identity-refusal apply（实现与规范对齐） | dev | - | - | done |
| P206 | sender-identity-refusal 独立验证 | verify | - | - | done |
| P207 | 公开面加设计记录（导出+遮蔽+扫描+过滤历史） | - | - | - | done |
| P208 | sender-identity-refusal 收尾：按事实勾选 16 项清单（归档前置） | - | - | - | done |
| P209 | 归档前置要看清单：tasks.md 有未勾项时拒绝就绪 | dev2 | - | - | done |
| P210 | 席位存活判据：裸 shell 不算在跑 | dev3 | - | - | done |
| P211 | P211 · 看板裁决 `dropped` 的报告不该再算「待复验」 | - | - | - | done |
| P212 | P212 · 账本禁令检查进 FAST 门禁（D94 的机制） | - | - | - | done |
| P213 | P211 的换人独立验证（dropped 不再算待复验） | verify | - | - | done |
| P214 | 公开仓 CI 20 条红的定性（只读） | dev | - | - | done |
| P215 | P212 的换人独立验证（账本禁令门禁） | verify | - | - | done |
| P216 | 账本禁令的日志遮蔽泄漏（混合形状/超量） | dev2 | - | - | done |
| P217 | P217 · P210 的判据与 §41 的夹具互相矛盾（真缺陷） | dev | - | - | done |
| P218 | P218 · 版本号改成 0.1.0 之后 `install-shape.sh` 的 sed 空转（含一条变成橡皮章的红侧）+ §41 的 `needs` 缺项 | dev3 | - | - | done |
| P219 | P216 的换人独立验证（遮蔽返工） | verify | - | - | done |
| P220 | P218 的换人独立验证（版本锚点） | verify | - | - | done |
| P221 | P217 的换人独立验证（执行 vs 提到） | verify | - | - | done |
| P222 | P222 · 公开检出 CI 转绿：把"机器生成面"单列一类 + 扩展现有救生通道 + 更正一句假文档 | dev | - | - | done |
| P223 | P223 · CI 的失败现场要真的带得出来（现在工件里只有一个锁文件） | dev2 | - | - | done |
| P224 | P223 的换人独立验证（--keep 与现场收集） | verify | - | - | done |
| P225 | P222 的换人独立验证（形状分类与跳过） | verify | - | - | done |
| P226 | 形状探针的 scratch 树不许吃环境（完整内部树 4 条假红） | dev | - | - | done |
| P227 | P226 的换人独立验证（探针夹具自洽） | verify | - | - | done |
| E9 | 平级产品探索角色：需求来源、直接异议通道与最小诚实试点（只读探索） | verify | - | - | done |
| E10 | 产品探索能力试跑：自主研究项目负责人目标并提出候选需求（只读） | dev-bob | - | - | done |
| E11 | Product discovery from a concrete usage workflow | dev2 | - | - | done |
| E12 | Product opportunity exploration in a real business project | dev3 | - | - | done |
| E13 | Task-model routing impact exploration | verify | task/E13-task-model-routing-explore | - | done |
| E14 | Task-model routing proposal | verify | task/E14-task-model-routing-propose | E13 | done |
| P228 | Task-model routing core: private implementation | dev | task/P228-task-model-routing-core | E14 | done |
| E15 | Pulse key replies: entrypoint exploration | dev2 | task/E15-pulse-key-replies-explore | - | done |
| E16 | Pulse key replies: formal proposal | dev2 | task/E16-pulse-key-replies-propose | E15 | done |
| V19 | Task-model routing S1: independent private verification | dev3 | task/V19-task-model-routing-s1-verify | P228 | done |
| E17 | Long-job lane: start then end the turn, the completion wake brings the result (proposal) | dev2 | - | - | done |
| P229 | Release readiness: repair the release tooling and runbook for the post-rewrite shape | dev-bob | - | - | done |
| P230 | long-job-suspend A knife: lane side (extension + independent entry) | dev2 | - | - | done |
| V20 | long-job-suspend A knife: independent verification | verify | - | - | done |
| P231 | Scrub the residual peer name from the tracked tree (13 lines) | dev | - | - | done |
| P232 | Task-model routing S2: panel category editing (private integration) | dev2 | - | - | done |
| P233 | Independent verification of the release tooling (P229) | dev3 | - | - | done |
| P234 | pulse-key-replies apply: CLI publish path, storage, and the fifth panel page | dev | - | - | done |
| V21 | task-model-routing S2: independent verification | verify | - | - | done |
| P235 | Task-model routing S3: init, templates, guidance, gate registration | dev | - | - | done |
| P236 | long-job-suspend rework: suspend detection must be scoped to the owning session | dev-bob | - | - | done |
| V22 | Suspend owner-scope rework: independent verification | verify | - | - | done |
| V23 | task-model-routing S3: independent verification | verify | - | - | done |
| P237 | long-job-suspend B knife: the worker prompt's three-state contract | dev | - | - | done |
| V24 | long-job-suspend B knife: independent verification | verify | - | - | done |
| P238 | Routing suite into the gate: per-group self-sufficiency, a gate section, selector attribution | dev-bob | - | - | done |
| P239 | Ledger ban must fire on report-only changes (+ template line) | dev3 | - | - | done |
| P240 | Restore the crashed-agent/resume path broken by the routing merge | dev | - | - | done |
| V25 | Full red inventory and classification after the routing merge (read-only diagnosis) | verify | - | - | done |
| V26 | P239: independent verification (ledger claim + report template line) | dev | - | - | done |
| P241 | Fix the 12 product regressions from the routing merge (inbox bookkeeping, common.sh self-sufficiency) | dev | - | - | done |
| P242 | Turn the 210 class-A reds green under the new contract (fixtures, not assertions weakened) | dev | - | - | done |
| V27 | pulse-key-replies: independent verification (tasks 5.1/5.2 evidence) | verify | - | - | done |
| V28 | P238: independent verification (routing suite in the gate, self-sufficiency, selector) | dev3 | - | - | done |
| P243 | Select the routing section when product-side routing logic changes | dev3 | - | - | done |
| P244 | change status must recognise squash merges (archive precondition) | dev3 | - | - | done |
| V29 | P242: independent verification (class-A clearance, full gate, no weakened assertions) | verify | - | - | done |
| P245 | Routing checklist: tick S1 (1-5) and S3 (7) | dev | - | - | done |
| P246 | Routing checklist: tick S2 (6) | dev2 | - | - | done |
| V30 | P244: independent verification (squash-aware merge check) | verify | - | - | done |
| V31 | P231: independent verification (peer-name scrub + ledger scan coverage) | verify | - | - | done |
| P247 | Release check: ancestor-aware tag selection + the post-routing init args | dev | - | - | done |
| V32 | Release check: independent verification (tag selection, init route) | dev-bob | - | - | done |
| P248 | Pulse: compose-slot lifecycle + read-only previews (spec/changes/decisions) — propose | dev2 | - | - | done |
| P249 | Pulse compose slot + read-only previews: apply | dev2 | - | - | done |
| P250 | Turn-notice merge (C-1): propose | dev3 | - | - | done |
| P251 | Turn-notice merge: apply | dev3 | - | - | done |
| P252 | CLI help: default English, per-command pages, plain-language concepts | dev | - | - | done |
| P253 | Old-config refusal must print a derived, paste-able migration command | dev-bob | - | - | dropped |
| P254 | Refusals in plain language: team up identity + the scope header | dev | - | - | dropped |
| V33 | Pulse compose/previews: independent verification | verify | - | - | done |
| P255 | Upgrade guide for 0.2.0 (npm route, config migration, PM identity) | dev-bob | - | - | done |
| P256 | Startup self-heal: team up migrates a stale project automatically | dev2 | - | - | done |
| P257 | PM reply discipline: put the rule into the skill (prompt + protocol + gate) | dev2 | - | - | done |
| P258 | Panel settings in plain language (no jargon, no audit, no test knobs) | dev | - | - | dropped |
| P259 | Key replies: trust the publisher label (drop "self-declared") | dev | - | - | dropped |
| P260 | CLI help: apply (tiered menu, language layer, manifest-driven renderer) | dev | - | - | done |
| P261 | Startup self-heal: apply (config shape migration, PM identity, version notice) | dev-bob | - | - | done |
| P262 | Panel plain language: no jargon, no audit/test knobs, trusted publisher labels | dev2 | - | - | done |
| P263 | Gate: refuse suspicious new paths (whitespace / shell metacharacters) in a delivery | dev | - | - | dropped |
| P264 | Gate slimming: classify and remove text-class assertions | dev | - | - | done |
| V34 | turn-notice-merge: independent verification (merge + suspend-no-knock) | dev2 | - | - | done |
| P265 | Slash /team in Pi (user commands + status reads) | dev | - | - | done |
| P266 | Panel plain language: apply | dev3 | - | - | done |
| V35 | startup self-heal: independent verification | verify | - | - | done |
| V36 | panel plain language: independent verification | verify | - | - | done |
| P267 | Reply discipline into the skill: apply | dev2 | - | - | done |
| V37 | Reply discipline: independent verification | verify | - | - | done |
| V38 | cli-help surface: independent verification | dev2 | - | - | done |
| P268 | Do not leak this project's identity into tmux's global environment | dev2 | - | - | done |
| P269 | Detect and report orphaned seat processes (dead window, live Pi, wasted memory) | dev3 | - | - | done |
| P270 | Slash /team: apply (extension, whitelist table, install surface) | dev | - | - | done |
| P271 | Tick the startup-self-heal checklist by fact (archive prerequisite) | dev-bob | - | - | done |
| P272 | Help surface: locale-independent layout, accurate contract text, reachability assertion | verify | - | - | done |
| P273 | Tick the panel-plain-language checklist by fact (archive prerequisite) | dev3 | - | - | done |
| P274 | tmux identity scope: apply-1 (write side + audit) | dev2 | - | - | done |
| P275 | Startup self-heal: the docs stop claiming the manual route is the only one | dev-bob | - | - | done |
| V39 | Gate slimming: independent verification of the deletion round | verify | - | - | done |
| P276 | Orphan-process visibility: apply (census, reap by pid, no pattern) | dev3 | - | - | done |
| P277 | Tick the four merged changes' checklists by evidence (archive prerequisite) | verify | - | - | done |
| P278 | Help surface robustness: locale-independent width, entry list, reachability, placeholder red | verify | - | - | done |
| V40 | Migration recipe: independent verification (walk it from zero) | verify | - | - | done |
| P280 | Gate lock hygiene: a nested fixture run must not starve the team | dev-bob | - | - | done |
| P281 | Gate lock hygiene: apply (nested runs skip the machine lock, holder records) | dev-bob | - | - | done |
| P282 | Writing discipline: answer the reader first, hedge only with evidence | dev-bob | - | - | done |
| V41 | Help surface robustness: independent verification | verify | - | - | done |
| V42 | Orphan visibility: independent verification (fake orphan + four false-positive families) | dev-bob | - | - | done |
| V43 | Gate lock hygiene: independent verification (nested holder, forged marker, budget) | verify | - | - | done |
| P284 | Tick the orphan-visibility checklist by evidence (archive prerequisite) | dev-bob | - | - | done |
| P285 | Close the three orphan-visibility gaps (census reading, flip arm, docs) | dev-bob | - | - | done |
| V44 | Orphan visibility: verify the three closed gaps (own ps shim, own byte-equality mutation, docs vs behaviour) | dev3 | - | - | done |
| P286 | Writing discipline: apply (three surfaces, review reading, AGENTS re-render) | dev-bob | - | - | done |
| P287 | Gate tmp/lock must survive another project's pattern cleanup | dev3 | - | - | done |
| P288 | Gate lock vs outside deletion: apply (companion lock, ownership, entry check) | dev-bob | - | - | done |
| P289 | Tick the help-robustness checklist by evidence | dev-bob | - | - | done |
| V45 | Third-party targeted re-verification (seat-identity defect remedy) | dev-bob | - | - | done |
| P290 | De-flake the claims idempotence probe (clock-dependent) and make the mark-loaded claim true | dev3 | - | - | done |
| V46 | Verify the claims probe de-flaking and the mark-loaded idempotence fix | dev-bob | - | - | done |
| V47 | Verify writing-discipline and build the human-read blind package | verify | - | - | done |
| P291 | A formal way for the PM to end a seat's runaway turn (with audit and a reason it can read) | dev-bob | - | - | done |
| P292 | Seat turn interrupt: apply (proof chain, audit, reason delivery) | dev3 | - | - | done |
| P293 | Tick the writing-discipline checklist by evidence | verify | - | - | done |
| V48 | Verify the tmux identity write side (own leak scene, both sides) | verify | - | - | done |
| P294 | Rewrite the gate lock record when a new holder takes over | dev3 | - | - | done |
| V49 | Verify the seat-interrupt entry with an own runaway-turn stand-in | verify | - | - | done |
| P295 | Tick the seat-interrupt-entry checklist by evidence | dev2 | - | - | done |
| V50 | Verify the /team slash command (whitelist, env stripping, install, three-layer flips) | verify | - | - | done |
| P297 | The production-path probes pin Pi 0.87.0 frames while the box runs 1.2.0 | dev3 | - | - | done |
| P298 | Tick the slash-team checklist by evidence | dev2 | - | - | done |
| P299 | Falsifiers for the init trust-line contracts (slash-team 3.3) | dev | - | - | done |
| V51 | Spot-check the init trust-line falsifiers | verify | - | - | done |
| V52 | Spot-check the seat-interrupt finish-up (probe teeth, declaration, docs) | dev2 | - | - | done |
| P300 | Proposal: answering the user must be published as a key reply | dev | - | - | done |
| P301 | Apply the audience-based publishing rule (three surfaces + page legend + two gate classes) | dev | - | - | done |
| V53 | Verify the gate lock against an outside rm -rf (own deletion scene) | verify | - | - | done |
| V54 | Verify the audience-based publishing rule (three surfaces, page line, two gate classes) | dev3 | - | - | done |
| P302 | Tick the audience-rule checklist (author side) | dev | - | - | done |
| P303 | Tick the gate-lock-external-deletion checklist (author side) | dev-bob | - | - | done |
| P304 | tmux identity scope: apply-2 (reader attribution and self-heal) | dev2 | - | - | done |
| P305 | Close the 8 gate-lock gaps and fix the vacuous pre-change leg | dev-bob | - | - | done |
| V55 | Verify the gate-lock gap closures, especially that the pre-change leg is not vacuous | verify | - | - | done |
| V56 | Verify the tmux identity read side (own leak scene, three red sides, doctor read-only) | dev3 | - | - | done |
| P306 | Temp root default: move off the RAM-backed /tmp to a per-project disk root | dev2 | - | - | done |
| P307 | Tick the tmux-identity-scope checklist (author side) | dev2 | - | - | done |
| P308 | Fix the skip-is-not-pass hole in the leak fixture; wire §32 after P297 | dev2 | - | - | done |
| P309 | Apply the disk temp-root default (one resolver, floor bound, rollback) | dev2 | - | - | done |
| P310 | Two gate regressions from the lock change (socket length, nested review queueing) | dev3 | - | - | done |
| P311 | Finish tmux-identity-scope: baseline plus the section-32 wiring | dev-bob | - | - | done |
| V57 | Verify the disk temp-root default (three scenes, three red sides, socket decoupling) | dev3 | - | - | done |
| P312 | Tick the temp-root checklist (author side) | dev2 | - | - | done |
| P313 | The heartbeat loop never exits (12 GB of RAM-disk held by deleted files) | dev3 | - | - | done |
| P314 | Close the four temp-root gaps (doctor side effect, stale band, missing source line, stale docs) | dev2 | - | - | done |
| V58 | Verify the heartbeat lifecycle and the deleted-but-open visibility | dev-bob | - | - | done |
| V59 | Spot-check the four temp-root gaps (doctor must be read-only) | dev3 | - | - | done |
| P315 | Attribute the release gate reds (introduced now or pre-existing) | dev | - | - | done |
| P316 | Delete the tests that only pass on an idle machine | dev | - | - | done |
| P317 | Clear unnamed error swallowing, starting with common.sh | dev2 | - | - | done |
| P318 | Review existing tests in rounds and remove over-testing (round 1) | dev3 | - | - | done |
| V60 | Independent review of the common.sh error-handling cleanup | verify | - | P317 | done |
| P319 | Diagnose only the five failing release behavior groups | dev3 | - | - | done |
| V61 | Independently review performance as reference and necessary behavior coverage | verify | - | P316 | done |
| P320 | Repair the three proven release-harness preconditions | dev3 | - | P319 | done |
| V62 | Independently review release-fixture repairs and complete the routing mutations | verify | - | P320 | done |
| V63 | Recheck the performance-reference repairs without restoring load-sensitive thresholds | dev-bob | - | P316 | done |
| V64 | Recheck only the latest grace-coverage and progress-baseline repair | dev-bob | - | P316 | done |
| P321 | Repair npm command entries and restore existing signal contract | dev3 | - | - | done |
| P322 | Explore behavior-focused CI without repeated nested gates | dev-bob | - | - | done |
| P323 | Diagnose CI cleanup and missing failure scene from existing evidence | verify | - | - | done |
| P324 | Repair keep-mode reclaim probe and collect actual CI scenes | dev2 | - | P323 | done |
| P325 | Propose smaller CI execution without losing behavior coverage | dev-bob | - | P322 | done |
| V65 | Independently verify packaged npm entries and selector contract | verify | - | P321 | done |
| V66 | Independently verify keep reclaim and actual container scene collection | dev | - | P324 | done |
| P326 | Apply behavior-focused-ci: floor declaration, NUL path chain, probe de-duplication, docs and spec alignment | dev | - | P325 | done |
| P327 | Make panel-b2 real: replace fixed sleeps with bounded waits, wire it into a gate section | dev3 | - | P318 | done |
| P328 | Guard inventory (read-only): classify archived changes and name <=5 retirements | dev-bob | - | - | done |
| P330 | Delete the never-invoked fixtures (P328 action 3), four hard constraints | dev-bob | - | P328 | done |
| P329 | Three subtractions: §58 inline flips, the cap comment lie, duplicate seat-dir derivation (P328 actions 1/2/4) | dev-bob | - | P330 | done |
| V67 | Independently re-scan whether every fixture P330 deleted is truly unreachable | verify | - | P330 | done |
| P331 | Panel paste: does the file actually land on a fresh project (product vs fixture) | dev2 | - | P318 | done |
| V68 | Independent static review of waiter-heartbeat proposal and minimal verification plan | verify | - | P332 | done |
| V69 | Independent paste repair review: actual file bytes, degraded capacity and wrapped full path | dev-bob | - | P331 | done |
| V70 | CI减重复的独立静态审阅与已有失败归因 | dev2 | - | - | done |
| V71 | CI减重复返修的独立行为复核 | dev2 | - | - | done |
| P333 | 空豁免清单不该打印「无法裁决」那次 SKIP | dev3 | - | - | done |
| P334 | 门禁的私有 tmux 锚点不许活过本轮 | dev3 | - | - | done |
| P335 | PM启动失败诊断里两个空答案 | dev-bob | - | - | done |
| V72 | P335独立定点验收：诊断行读数 | verify | - | - | done |
| V73 | P334独立验收：外部kill -9后锚点必须消失 | dev2 | - | - | done |
| P336 | 写信面夹具：固定sleep换成状态等待 | dev | - | - | done |
| V74 | P333独立验收：空清单与影子 | verify | - | - | done |
| V75 | P336独立验收：等待改造与断言完整性 | dev2 | - | - | done |
| V76 | P329独立验收：三处减法 | verify | - | - | done |
| P337 | 循环清单漂红：11c轮询改写后没登记 | dev3 | - | - | done |
| V77 | P337独立验收：循环清单一行 | dev | - | - | done |
| P338 | 锁等待实现：耐心跟随持有者心跳 | dev-bob | - | - | done |
| P339 | 查明§34b⑫时红时绿的根因 | dev3 | - | - | done |
| V78 | P338独立验收：耐心规则 | verify | - | - | done |
| V79 | P339独立验收：登记生命周期 | verify | - | - | done |
| P340 | §34b⑨的5秒墙钟预算换成确定性条件 | dev2 | - | - | done |
| V80 | P340独立验收：确定性等待 | verify | - | - | done |
| P341 | 同段剩下的两处起跑时刻假设 | dev3 | - | - | done |
| V81 | P341独立验收：两处窗口 | verify | - | - | done |
| P342 | 账本泄漏判据把发布证据误判 | dev-bob | - | - | done |
| P343 | §51 routes 与 §41 窗格留存两条红归因 | dev3 | - | done | done |
| V82 | P327独立验收：夹具接线 | verify | - | - | done |
| P344 | 两处夹具缺陷与grep -q同族清扫 | dev3 | - | - | done |
| P345 | CI时长方案：切片并行 vs 地板瘦身 | dev2 | - | - | done |
| P346 | CI地板切片并行（排队） | dev2 | - | - | done |
| V83 | P342独立验收：取样范围收窄 | verify | - | - | done |
| P347 | 给豁免配证伪者（V83 F1） | dev-bob | - | - | done |
| P348 | 测试精简第3轮 | dev-bob | - | - | done |
| V84 | P344独立验收：夹具缺陷与同族判定 | verify | - | - | done |
| V85 | P348独立验收：第3轮精简 | dev | - | - | done |
| P349 | 接线 panel-b3 | dev2 | - | - | done |
| P350 | 产品侧两处grep -q与pipefail | dev-bob | - | - | done |
| V86 | P346独立验收：切片无损 | dev | - | - | done |
| V87 | P350独立验收：产品两处管道 | dev | - | - | done |
| P351 | panel-b3那8条红归因（接线前） | dev | - | - | done |
| P352 | 修 panel-b3 的8条夹具假设 | dev | - | - | done |
| V88 | P352独立验收：改后的8条 | dev-bob | - | - | done |
| P353 | 普查：还有哪些夹具没人跑 | dev3 | - | - | done |
| P354 | 处置11个死夹具+5个人工工具 | dev3 | - | - | done |
| V89 | P354独立验收：13个真跑不到吗 | dev | - | - | done |
| P355 | 收尾9行假指针 | dev3 | - | - | done |
| V90 | §61b进度接线验收（发布阻塞） | verify | - | - | done |
| V91 | P349独立验收：接线 | dev | - | - | done |
| P357 | 发布门禁4条红归因 | dev3 | - | - | done |
| P358 | §61b臂预算1800s | dev3 | - | - | done |
| P359 | lint把/logs/整段跳过 | dev2 | - | - | done |
| V92 | P359独立验收：扫描盲区 | dev | - | - | done |
| P360 | npm bin 漏列四个入口（0.3.2） | dev3 | - | - | done |
| P361 | handover技能打进包并由init安装 | dev3 | - | - | done |
| V93 | P361独立验收：技能打包 | verify | - | - | done |
| P362 | 按证据勾两份change任务清单 | dev3 | - | - | done |
| P363 | 通知落进PM收件箱（提案） | dev2 | - | - | done |
| P364 | A1：指针行与一份计数 | dev2 | - | - | done |
| V94 | P362独立验收：勾得对不对 | verify | - | - | done |
| P366 | 容器里的3红1挂（含/proc噪声） | dev3 | - | - | done |
| P367 | panel-choices缺SKILL.md + 选段表13行缺needs | dev3 | - | - | done |
| V95 | P366独立验收：噪声关闭与归因 | verify | - | - | done |
| V96 | P364独立验收：指针行与一份计数 | verify | - | - | done |
| V97 | P367独立验收：flip树与写穿缺陷 | dev | - | - | done |
| P365 | A2：敲门结果账与digest点名 | dev2 | - | - | done |
| P368 | bg-ledger两条断言假设旧计数 | dev3 | - | - | done |
| V98 | P365独立验收：结果账与digest | verify | - | - | done |
| V99 | P368独立验收：夹具按新契约 | dev | - | - | done |
| P369 | 通知存全文（提案） | dev-bob | - | - | done |
| P370 | 通知存全文 apply | dev2 | - | - | done |
| V100 | P370独立验收：全文与asks | verify | - | - | done |
| P371 | 勾两份通知类清单 | dev3 | - | - | done |
| V101 | bfc独立复验（6.1-6.4） | verify | - | - | done |
| P372 | gwp 3.8：缓存反例 | dev2 | - | - | done |
| P373 | 补六条没被改坏过的红侧 | dev | - | - | done |
| V102 | turn-notice独立复验（5.1-5.4） | dev-bob | - | - | done |
| V103 | gwp独立复验（7.1-7.4） | dev3 | - | - | done |
| V104 | 定点补验P368（同席位纪律缺口） | dev-bob | - | - | done |
| P374 | 34d伴生锁期望值写死 | dev | - | - | done |
| V105 | 34d伴生锁夹具独立复核 | verify | - | - | done |
| P376 | PM窗口创建失败不再假报成功 | dev | - | - | done |
| V106 | PM窗口真假独立复核 | verify | - | - | done |
| P377 | 61b唯一失败臂定点诊断 | dev | - | - | done |
| P378 | npm全局信号入口污染 | dev-bob | - | - | done |
| V107 | 61b单臂修复独立复核 | verify | - | - | done |
| V108 | npm命令范围独立复核 | dev | - | - | done |
| P379 | 门禁耗时拆解与精简方案 | dev2 | - | - | done |
| P380 | 真实测试运行时使用最新pi | dev3 | - | - | done |
| P381 | 通知的git探测不污染Pi输入框 | dev-bob | - | - | done |
| V109 | 最新pi运行时独立复核 | verify | - | - | done |
| P382 | 公开CI账本夹具数字UID失败 | dev | - | - | done |
| P383 | Key-replies mouse scroll clamp failure | dev-bob | - | - | done |
| P384 | README三Skill安装表述 | dev3 | - | - | done |
| P385 | Agent Self-Reminder探索 | dev2 | - | - | done |
| V110 | P383 pty修复独立复核 | verify | - | - | done |
| V111 | Self-Reminder架构独立复核 | dev3 | - | - | done |
| P386 | 63嵌套摘要计数修正 | dev | - | - | done |
| P387 | Agent Self-Reminder OpenSpec提案 | dev2 | - | - | done |
| V112 | Self-Reminder提案独立评审 | dev3 | - | - | done |
| P388 | Agent Self-Reminder MVP实现 | dev-bob | - | - | dropped |
| P389 | 指令上下文与AGENTS瘦身 | dev3 | - | - | done |
| P390 | team say默认立即投递并移除now | dev2 | - | - | done |
| P391 | 指令上下文瘦身OpenSpec提案 | dev3 | - | - | done |
| P392 | team say默认直投OpenSpec提案 | dev2 | - | - | done |
| V113 | 指令瘦身提案独立评审 | verify | - | - | done |
| V114 | team say提案独立评审 | dev3 | - | - | done |
| P393 | team say默认直投实现 | dev | - | - | done |
| P394 | Pi插件标记式关键回复探索 | dev2 | - | - | done |
| V115 | 标记式关键回复独立架构复核 | dev3 | - | - | done |
| V116 | team say实现独立复验 | dev2 | - | - | done |
| P395 | 标记式关键回复OpenSpec提案 | dev2 | - | - | done |
| V117 | 标记式关键回复提案独立评审 | dev3 | - | - | done |
| P396 | 标记式关键回复MVP实现 | dev | - | - | done |
| P397 | Gate execution slimming proposal | dev2 | - | P379 | done |
| V118 | 测试瘦身提案独立审查 | verify | - | P397 | done |
| V119 | 指令瘦身与AGENTS边界提案定点复审 | dev2 | - | P391 | done |
| V120 | P391 final S1-S4 diff independent review | verify | - | - | done |
| P398 | 61b 变异测试执行瘦身（首片） | dev3 | - | P397 | dropped |
| P399 | 关键回复隔离守卫的比对范围（夹具假红） | dev | - | - | done |
| V121 | 标记式关键回复独立复验 | dev | - | - | done |
| P400 | 指令瘦身 Apply 第一片：受管块与 init 边界 | dev | - | - | done |
| V122 | 指令瘦身第一片独立复验 | dev | - | - | done |
| P401 | 指令瘦身 Apply 第二片：两份提示词 | dev | - | - | done |
| P402 | init 渲染受管块要用契约值 | dev | - | - | done |
| V123 | 指令瘦身第二片独立复验 | dev | - | - | done |
| V124 | P402 独立复验 | dev | - | - | done |
| P403 | 指令瘦身 Apply 第三片：SKILL 与参考手册 | dev | - | - | done |
| V125 | 指令瘦身第三片独立复验 | dev | - | - | done |
| P404 | 声明面的可证伪断言 | dev | - | - | done |
| V126 | 声明面断言独立复验 | dev | - | - | done |
| V127 | 指令瘦身整体独立复验 | dev | - | - | done |
| P405 | §2 init 段自带 cwd | dev | - | - | done |
| P406 | 自我提醒 1.1-1.2 共享权威 | dev | - | - | done |
| P407 | CI 钉 OpenSpec 1.16 + 非 strict 门禁 | dev | - | - | done |
| P408 | 长需求拆分试点（3 份小规格） | dev | - | - | done |
| V128 | P406 独立复验 | dev | - | - | done |
| P409 | team remind CLI 与视图 | dev | - | - | done |
| P410 | 一阶/二阶测试分层 | dev | - | - | done |
| V129 | P409 独立复验 | dev | - | - | done |
| P411 | 隔离白名单补 meta-suite 形状 | dev | - | - | done |
| P412 | 隔离扫描两处假红 | dev | - | - | done |
| REL-0.4.0 | 0.4.0 发布 | dev | - | - | done |
| P413 | 按段裁剪的脚本要自足 | dev | - | - | done |
| P414 | lib 里的裸 tmux | dev | - | - | done |
| P415 | 捕获扩展 775 拒绝注册 | dev | - | - | done |
| P416 | UI 文案两处 | dev | - | - | done |
| P417 | team up 写版本记录 | dev | - | - | done |
| P418 | 会话文件 664 被拒 | dev | - | - | done |
| P419 | say 用 steer 投递 | dev | - | - | done |
| P420 | 派单身份与只警告的阻塞 | dev | - | - | done |
| P421 | 门禁 8 条红的归因修正 | dev | - | - | done |
| P422 | 待命开关迁移到统一状态 | dev | - | - | done |
| P423 | 提醒到点叫醒 | dev2 | - | - | done |
| P424 | 详情面软链判据 | dev | - | - | done |
| P425 | 过度防御审计 | dev3 | - | - | done |
| P426 | 两条隔离红 | dev2 | - | - | done |
| REL-0.4.6 | 0.4.6 发布 | dev | - | - | done |
| P427 | doctor 只读与夜间检查 | dev | - | - | done |
| P428 | 确定性测试替代探索 | dev2 | - | - | done |
| P429 | 页面判定替代提案 | dev2 | - | - | done |
| V130 | 页面判定提案独立审阅 | dev3 | - | - | done |
| V131 | 页面判定提案返修复审 | dev3 | - | - | done |
| P430 | 页面判定替代实施 | dev | - | - | done |
| V132 | 页面判定实现独立复验 | dev3 | - | - | done |
| P431 | 下一步展示走查 | dev2 | - | - | done |
| P432 | 全仓测试改造研究 | dev | - | - | done |
| P433 | 缺观测器重复检查提案 | dev | - | - | done |
| V133 | 缺观测器提案独立审阅 | dev | - | - | done |
| V134 | 缺观测器提案返修复核 | dev | - | - | done |
| P434 | 缺观测器检查替代实施 | dev | - | - | done |
| V135 | 缺观测器实现独立复验 | dev | - | - | done |
| V136 | 帮助页变更最终验证 | dev | - | - | done |
| P435 | 归档委派默认规则提案 | dev2 | - | - | done |
| V138 | 归档委派提案独立审阅 | dev | - | - | done |
| V137 | 缺观测器变更最终验证 | dev | - | - | done |
| P436 | 关键回复本地时间 | dev | - | - | done |
| P437 | 关键回复诊断输出 | dev | - | - | done |
| P438 | 配置变化与回复捕获 | dev | - | - | done |
| V139 | 归档委派返修复核 | dev | - | - | done |
| V140 | 关键回复时间独立复验 | dev | - | - | done |
| V141 | 回复诊断输出独立复验 | dev | - | - | done |
| V142 | 归档委派最终差异复核 | dev | - | - | done |
| P439 | 归档委派默认规则实施 | dev | - | - | done |
| V143 | 配置变化捕获独立复验 | dev | - | - | done |
| V144 | 归档委派实现独立验证 | dev | - | - | done |
| V145 | 软链变更最终验证 | dev | - | - | done |
| A1 | 归档帮助页变更 | dev | - | - | done |
| A2 | 归档缺观测器变更 | dev | - | - | done |
| A3 | 归档委派默认规则 | dev | - | - | done |
| A4 | 归档软链详情变更 | dev | - | - | done |
| P440 | 账本路径生成源修复 | dev | - | - | done |
| V146 | 账本路径生成独立复验 | dev | - | - | done |
| V147 | 账本路径返修复核 | dev | - | - | done |
| P441 | 提醒工具提案取消额度 | dev | - | - | done |
| V148 | 路径边界简化复核 | dev | - | - | done |
| V149 | 提醒无额度提案审阅 | dev | - | - | done |
| P442 | 无额度提醒工具实施 | dev | - | - | done |
| V150 | 无额度提醒工具复验 | dev | - | - | done |
| P443 | 提醒恢复与生命周期收尾 | dev | - | - | done |
| V151 | 提醒恢复生命周期复验 | dev | - | - | done |
| P444 | 提醒受控对抗验收 | dev | - | - | done |
| V152 | 提醒对抗与全量验证 | dev | - | - | done |
| P445 | 帮助与初始化继承红修复 | dev | - | - | done |
| P446 | 关键回复重载超时修复 | dev | - | - | done |
| V153 | 帮助初始化修复复验 | dev | - | - | done |
| V154 | 关键回复重载修复复验 | dev | - | - | done |
| P447 | 交付通知与等待引导排查 | dev | - | - | done |
| P448 | 最终交付唤醒提案 | dev | - | - | done |
| V155 | 最终唤醒提案独立审阅 | dev | - | - | done |
| P449 | 最终交付唤醒实施 | dev | - | - | done |
| V156 | 最终唤醒实现独立复验 | dev | - | - | done |
| A5 | 归档最终唤醒变更 | dev | - | - | done |
| V157 | 规格长需求试点复验 | dev | - | - | done |
| A6 | 归档规格长需求试点 | dev | - | - | done |
| V158 | 提醒真实模型自主性验收 | dev | - | - | done |
| P450 | 提醒默认配置注入修复 | dev | - | - | done |
| P451 | 提醒 flock 诊断与迁移收尾 | dev | - | - | done |
| A7 | 归档自我提醒完整变更 | dev | - | - | done |
| REL-0.4.7 | 0.4.7已发布，跟进公开CI结果 | pm | - | - | done |
| P452 | 停止PM恢复发布红修复 | dev | - | - | done |
| P453 | 元套件三处红修复 | dev | - | - | done |
| V159 | 停止PM恢复修复复验 | dev | - | - | done |
| V160 | 元套件三处修复复验 | dev | - | - | done |
| V161 | 0.4.7冻结版本最终发布验证 | verify | - | - | done |
| P454 | 完整测试减重：模型路由 | dev2 | - | - | done |
| P455 | 模型路由三处精简提案 | dev2 | - | - | done |
| V162 | 模型路由精简提案独立审阅 | dev3 | - | - | done |
| P456 | 公开文件脱敏与误入库日志清理 | dev | - | - | done |
| P457 | 删除模型路由三处重复执行 | dev-bob | - | - | done |
| V163 | 模型路由三处精简独立复验 | dev3 | - | - | done |
| A8 | 归档模型路由测试精简 | dev3 | - | - | done |
| P458 | 查明本机到期提醒未投递 | dev2 | - | - | done |
| V164 | 独立查0.4.7公开CI三类失败 | verify | - | - | done |
| P459 | 修复CI路径显示及安装/Pi测试错误 | dev | - | - | done |
| V165 | 独立复验CI三项修复及运行记录分类 | verify | - | - | done |
| P460 | 配置检查重复执行精简提案 | dev2 | - | - | done |
| V166 | 配置去重方案独立审阅与验收成本核对 | verify | - | - | done |
| P461 | 实现配置检查去重；真实验收留给非作者一次执行 | dev | - | - | done |
| V167 | 配置测试去重独立验收：真实受影响检查仅跑一轮 | verify | - | - | done |
| A9 | 同步规格并归档已验收的配置测试去重 | dev3 | - | - | done |
| P462 | 帮助页相同入口只生成一次的最小提案 | dev2 | - | - | done |
| P463 | 只读定位正常全量中设置检查的重复成本 | dev-bob | - | - | done |
| P464 | 核剪贴板复用准备代价后决定最小提案 | dev-bob | - | - | done |
| V168 | 独立审阅帮助单次生成方案与验收成本 | verify | - | - | done |
| P465 | 帮助入口比较只生成一份原页面 | dev | - | - | done |
| V169 | 审剪贴板复用方案与两次无效等待证据 | verify | - | - | done |
| V170 | 帮助去重仅一次独立行为验收及短合并复核 | dev3 | - | - | done |
| A10 | 归档已验证的帮助入口去重 | dev2 | - | - | done |
| P466 | 修三处图片观察并减少四次面板重启 | dev | - | - | done |
| V171 | 粘贴场景一次独立验收及短合并复核 | verify | - | - | done |
| A11 | 归档已验证的剪贴板准备复用 | dev2 | - | - | done |
| P467 | 模型参数检查同时减少正常及故障检查重复的提案 | dev2 | - | - | done |
| V172 | 独立审模型参数检查去重的方案及验收成本 | verify | - | - | done |
| P468 | 模型参数检查删除正常及五项故障重复执行 | dev | - | - | done |
| V173 | 独立验收正常及五项参数检查并最小复核合并结果 | verify | - | - | done |
| A12 | 同步规格并收尾已验参数检查去重 | dev2 | - | - | done |
| V174 | 后台计时精简后的一次完整产品测试 | verify | - | - | done |
| P469 | 精简Pulse项目设置和用户文案 | dev2 | - | - | done |
| P470 | 提出精简后的Pulse项目设置方案 | dev2 | - | - | done |
| V175 | 独立审阅项目设置精简和用户文案 | dev3 | - | - | done |
| P472 | 只读归因完整计时的设置和提醒两失败 | verify | - | - | done |
| P471 | 精简Pulse项目设置与用户文案 | dev | - | - | done |
| P473 | 修正提醒场景等待测试记录的时序 | dev2 | - | - | done |
| V176 | 独立验证提醒测试记录等待的一行修复 | verify | - | - | done |
| V177 | 独立验证Pulse项目设置精简的实际操作 | dev3 | - | - | done |
| A13 | 同步规格并收尾项目设置精简 | dev2 | - | - | done |
| P474 | 修复 Pulse 消息页读取发送受阻信息的类型错误 | dev | - | - | done |
| P475 | 修正看板新增命令帮助漏写必填标题 | dev2 | - | - | done |
| P476 | 查明复验工具把已执行的检查记成未运行的原因 | verify | - | - | done |
| P477 | 用上次完整计时查剩余最慢测试的重复工作 | dev3 | - | - | done |
| V178 | 独立验证看板新增帮助与实际命令一致 | dev-bob | - | P475 | done |
| V179 | 独立验证消息页受阻提示及完整类型检查 | verify | - | P474 | done |
| P478 | 修复复验报告把已运行的检查记成排队超限 | dev2 | - | P476 | done |
| P479 | 判断关键回复 FIFO 故障检查能否不等五分钟 | dev3 | - | P477 | done |
| P480 | 删除关键回复只读检查中三次无用终端启动 | dev3 | - | P477 | done |
| V180 | 独立验证复验准备、真实排队和报告结果 | dev-bob | - | P478 | done |
| V181 | 独立验证只读检查不启动终端且真实回复页不受影响 | verify | - | P480 | done |
| P481 | 查清用法与实际入口测试中的两处长等待 | dev2 | - | P477 | done |
| P482 | 制定帮助测试不再尝试性能测量的最小方案 | dev2 | - | P481 | done |
| V182 | 独立审阅帮助测试与性能测量分开的方案 | verify | - | P482 | done |
| P483 | 去掉帮助检查中的无效性能测量并验证命令交接 | dev-bob | - | P482 | done |
| V183 | 独立验证性能命令交接和两种失败 | verify | - | P483 | done |
| A14 | 同步正式规格并收尾帮助测试精简 | dev3 | - | V183 | done |
| P484 | 查清两份提醒测试的临时目录及证据保留方式 | dev | - | A14 | done |
| P485 | 制定提醒测试共用现有临时目录的最小方案 | dev | - | P484 | done |
| V184 | 独立审阅提醒测试临时目录方案 | verify | - | P485 | done |
| P486 | 让两份提醒测试用现有临时目录管理 | dev-bob | - | V184 | done |
| V185 | 独立验证两份提醒测试的清理、保留和中断 | verify | - | P486 | done |
| A15 | 同步两份提醒测试的管理要求并收尾 | dev3 | - | V185 | done |
| P487 | 默认团队规则明确 PM 在授权范围内自行推进 | dev2 | - | - | done |
| V186 | 独立刷新 0.4.8 发布所需测试自检记录 | verify | - | - | done |
| REL-0.4.8 | 0.4.8 发布准备与安装检查 | pm | - | - | done |
| V187 | 独立审阅 PM 自行推进规则和授权边界 | dev3 | - | P487 | done |
| P488 | 落地默认 PM 自行推进规则 | dev-bob | - | V187 | done |
| V188 | 独立核对三份 PM 说明的最终文字 | dev3 | - | P488 | done |
| A16 | 同步 PM 自行推进的说明要求并收尾 | dev2 | - | V188 | done |
| V189 | 独立核对 0.4.8 版本、公开文件和安装包 | dev3 | - | - | done |
| P489 | 补齐提醒测试既有等待的两处清单记录 | dev-bob | - | - | done |
| P490 | 恢复 PM 升级说明与既有检查一致的用语 | dev2 | - | - | done |
| V190 | 0.4.8 最后补验一个提醒事件场景 | verify | - | - | done |
| V191 | 按公开原始记录查清 0.4.8 五个失败作业 | verify | - | - | done |
| P491 | 恢复复验记录检查的路径边界 | dev2 | - | - | done |
| P492 | 让公开设置检查按新版页面操作 | dev | - | - | done |
| P493 | 确认提醒诊断为何看不到仍运行的PM | dev-bob | - | - | done |
| V192 | 独立复验 CI 短家目录与复验记录路径 | verify | - | - | done |
| P494 | 让两项提醒诊断测试走正式 PM 启动登记 | dev-bob | - | - | done |
| V193 | 独立验证新版设置页的双语、保存与读屏检查 | dev2 | - | - | done |
| V194 | 独立验证两项提醒诊断的正式启动方式 | dev3 | - | - | done |
| P495 | 任务标签与优先级排序探索 | dev2 | - | - | done |
| P496 | 任务多标签与优先级排序方案 | dev2 | - | P495 | done |
| V195 | 独立审阅任务标签与优先级排序方案 | dev3 | - | - | done |
| P497 | 实施任务标签、看板筛选和优先级排序 | dev | - | P496,V195 | done | 2026-11-26T03:10:02Z |
| V196 | 独立验证多标签权重和 Pulse 看板操作 | verify | - | - | done | 2026-11-26T03:10:02Z |
| P498 | 新项目沿用 Pi 默认模型并自动建立任务类型 | dev2 | - | - | done |
| P499 | 新项目默认模型与预置任务类型方案 | dev2 | - | P498 | done |
| V197 | 独立审阅新项目默认模型和任务类型方案 | dev3 | - | - | done |
| P500 | 实施新项目默认模型与预置任务类型 | dev-bob | - | P499,V197 | done |
| V198 | 独立验证新项目默认模型、任务类型及只读预览 | dev3 | - | - | done |
| A17 | 同步已验证的新项目初始化要求并收尾 | dev2 | - | P500,V198 | done |
| P501 | 核实 Pulse 看板按更新日期倒序的最小实现 | dev2 | - | - | done |
| P502 | 编写 Pulse 看板按最近更新排序方案 | dev2 | - | P501 | done |
| V199 | 独立审阅 Pulse 看板更新时间倒序方案 | dev3 | - | P501 | done |
| P503 | 实施 Pulse 看板按更新时间倒序 | dev-bob | - | P502,V199 | done | 2026-11-25T11:34:14Z |
| V200 | 独立验收 Pulse 看板按更新时间倒序 | dev3 | - | P502,V199 | done | 2026-11-25T11:34:15Z |
| A18 | 同步已验证的 Pulse 看板更新时间排序要求 | dev2 | - | P503,V200 | done | 2026-11-25T11:46:40Z |
| P504 | 核对 PM 待命指令冲突及最小修订范围 | dev-bob | - | - | done | 2026-11-26T01:32:32Z |
| P505 | 定位任务标签看板连续按键只移动一行 | dev3 | - | - | done | 2026-11-26T01:35:41Z |
| P506 | 核实项目设置中直接管理任务标签的最小界面 | dev2 | - | - | done | 2026-11-26T01:30:56Z |
| P507 | 编写项目设置直接管理标签的方案 | dev2 | - | P506 | done | 2026-11-26T02:09:52Z |
| P508 | 编写消除 PM 待命指令矛盾的方案 | dev-bob | - | P504 | done | 2026-11-26T01:52:10Z |
| P509 | 修复 Pulse 看板连续方向键漏步 | dev3 | - | P505 | done | 2026-11-26T02:04:42Z |
| V201 | 独立审阅 PM 待命指令修订方案 | verify | - | P504 | done | 2026-11-26T01:52:11Z |
| V202 | 独立验证看板连续方向键逐步移动 | verify | - | P505 | done | 2026-11-26T02:04:43Z |
| V203 | 独立审阅项目设置直接管理任务标签的方案 | dev3 | - | P506 | done | 2026-11-26T02:09:52Z |
| P510 | 统一默认 PM 待命指令并删掉巡检的相反提示 | dev-bob | - | P508,V201 | done | 2026-11-26T02:17:08Z |
| V204 | 独立核对实施后的待命指令与巡检文案 | verify | - | P508,V201 | done | 2026-11-26T02:17:08Z |
| V205 | 只复核任务标签接入最近更新看板的修订 | dev3 | - | P496,V195,P509,V202 | done | 2026-11-26T02:19:41Z |
| A19 | 同步已核对的 PM 待命文字要求并收尾 | dev2 | - | P510,V204 | done | 2026-11-26T02:29:09Z |
| A20 | 同步已验收的任务标签和优先级规则 | dev2 | - | P497,V196 | done | 2026-11-26T03:23:45Z |
| P511 | 在 Pulse 项目设置添加任务标签管理 | dev-bob | - | P507,V203,P497,V196 | done | 2026-11-26T04:01:59Z |
| V206 | 独立实测项目设置中的任务标签管理 | dev3 | - | P507,V203,P497,V196 | done | 2026-11-26T04:02:15Z |
| A21 | 同步项目设置管理任务标签的正式说明 | dev2 | - | P511,V206,A20 | done | 2026-11-26T04:12:26Z |
| P512 | 核实安装包怎样为新旧项目提供常用任务标签 | dev2 | - | A21 | done | 2026-11-30T03:34:07Z |
| P513 | 编写安装包预置任务标签的方案 | dev2 | - | P512 | done | 2026-11-30T04:06:48Z |
| V207 | 独立审阅安装包预置任务标签的方案 | dev3 | - | P512 | done | 2026-11-30T04:06:48Z |
| P514 | 为新项目提供常用任务标签并允许已有项目主动补齐 | dev-bob | - | P513,V207 | done | 2026-11-30T05:07:45Z |
| V208 | 独立实测常用标签的新装初始化和旧项目升级 | verify | - | P513,V207 | done | 2026-11-30T05:07:45Z |
| A22 | 同步常用任务标签的正式说明 | dev2 | - | P514,V208 | done | 2026-11-30T06:20:32Z |
| P515 | 查明哪些任务变化值得 Pulse 提醒 PM | dev2 | - | A22 | done | 2026-11-30T09:55:41Z |
| P516 | 用已有计时找下一处可省的测试准备 | dev3 | - | P483 | done | 2026-11-30T09:49:34Z |
| P517 | 两项安装检查共用一次正常打包安装 | dev | - | P516 | done | 2026-11-30T10:13:36Z |
| P518 | 制定按任务实际变化提醒 PM 的巡检方案 | dev2 | - | P515 | done | 2026-11-30T10:49:36Z |
| V209 | 实测两项正常安装检查只打包安装一次 | verify | - | P516 | done | 2026-11-30T10:13:36Z |
| V210 | 独立审阅按任务实际变化提醒 PM 的方案 | dev3 | - | P515 | done | 2026-11-30T10:49:35Z |
| P519 | 让普通巡检按实际变化和标签优先级提醒 PM | dev | - | P518,V210 | done | 2026-11-30T13:15:24Z |
| V211 | 独立实测普通巡检何时提醒 PM、先报哪项 | verify | - | P518,V210 | done | 2026-11-30T13:15:24Z |
| A23 | 同步普通巡检和任务摘要的正式说明 | dev2 | - | P519,V211 | done | 2026-11-30T13:33:04Z |
| P520 | 修正任务摘要把一个待办显示成九个 | dev3 | - | A23 | done | 2026-12-02T01:46:20Z |
| P521 | 两种命令异常共用一次测试目录复制 | dev | - | P520 | done | 2026-12-02T02:06:13Z |
| V212 | 用原看板和旧格式看板独立核对摘要计数 | verify | - | A23 | done | 2026-12-02T01:46:19Z |
| P522 | 查清摘要和巡检哪里把别的表当成任务 | dev2 | - | A23 | done | 2026-12-02T01:49:30Z |
| P523 | 设计让摘要与巡检只从任务表判断待办 | dev2 | - | P522 | done | 2026-12-02T02:19:21Z |
| V213 | 核对只复制一次、两种命令故障仍能分别发现 | verify | - | P520 | done | 2026-12-02T02:06:13Z |
| V214 | 独立审阅只从任务表判断待办的方案 | dev3 | - | P522 | done | 2026-12-02T02:18:45Z |
| P524 | 修正摘要和巡检把其他表格的行当成待办 | dev | - | P523,V214 | done | 2026-12-08T06:32:52Z |
| P525 | 查清 Pulse 为什么把已结束一轮的代理显示为在跑 | dev3 | - | - | done | 2026-12-08T05:48:13Z |
| P526 | 设计 Pulse 显示代理真实忙闲和后台检查 | dev3 | - | P525 | done | 2026-12-08T06:46:21Z |
| V215 | 独立实测摘要和巡检只统计任务表 | verify | - | P523,V214 | done | 2026-12-08T06:32:52Z |
| V216 | 独立审阅 Pulse 真实忙闲与后台检查方案 | dev-bob | - | P525 | done | 2026-12-08T06:46:21Z |
| A24 | 同步任务表待办判定的正式说明 | dev2 | - | P524,V215 | done | 2026-12-08T06:41:23Z |
| P527 | 实现 Pulse 代理忙闲与后台作业分开显示 | dev | - | P526,V216 | done | 2026-12-08T10:51:29Z |
| V217 | 独立实测 Pulse 忙闲、后台作业和退出后的画面 | verify | - | P526,V216 | done | 2026-12-08T10:14:28Z |
| P528 | 定位 Pulse 重启后代理列表读不到的问题 | dev2 | - | P526,V216 | done | 2026-12-08T10:24:30Z |
| P529 | 修复后台作业历史过多时 Pulse 读不到代理列表 | dev-bob | - | P528 | done | 2026-12-08T10:51:28Z |
| V218 | 独立实测有大量历史作业时 Pulse 代理列表正常显示 | dev3 | - | P528 | done | 2026-12-08T10:51:28Z |
| A25 | 同步 Pulse 代理忙闲和后台作业的正式说明 | dev2 | - | P527,V217,P528,P529,V218 | done | 2026-12-08T11:03:33Z |
| P530 | 准备 Teamsmith 0.5.0 的发布候选 | dev | - | A25 | done | 2026-12-15T07:09:30Z |
| V219 | 独立执行 0.5.0 完整产品检查 | verify | - | - | done | 2026-12-14T08:30:04Z |
| P531 | 看板不可读时保留 Pulse 其他信息并修正窄屏检查 | dev2 | - | - | done | 2026-12-14T08:44:48Z |
| P532 | 修正任务摘要的交付提示检查和缺失的任务名称 | dev3 | - | - | done | 2026-12-14T08:44:48Z |
| P533 | 修正卡住时的取证、帮助声明和关键回复检查 | dev-bob | - | - | done | 2026-12-14T08:44:49Z |
| V220 | 独立执行 0.5.0 候选测试自检 | verify | - | V219 | done | 2026-12-15T02:24:21Z |
| P534 | 查明不同项目验收互相等待的范围与最小调整办法 | dev2 | - | - | done | 2026-12-14T08:56:25Z |
| P535 | 补齐 0.5.0 测试清单遗漏的默认标签脚本 | dev3 | - | - | done | 2026-12-15T06:13:35Z |
| P536 | 恢复 0.5.0 测试中同目录脚本误判的对照条件 | dev-bob | - | - | done | 2026-12-15T06:13:36Z |
| P537 | 修复安装测试的命令清单被当成临时文件操作 | dev2 | - | - | done | 2026-12-15T06:13:37Z |
| V221 | 独立实测 0.5.0 临时真实 PM 的关键回复保存 | verify | - | V220 | done | 2026-12-15T05:45:09Z |
| V222 | 独立检查 0.5.0 公开内容、安装与最终发布包 | verify | - | V221 | done | 2026-12-15T06:00:56Z |
| V223 | 0.5.0 发布后核对 GitHub 及 npm 真实安装 | verify | - | V222 | dropped | 2026-12-15T07:04:33Z |
| P538 | 设计不同项目独立验收和大型测试排队规则 | dev2 | - | P534 | done | 2026-12-16T02:33:57Z |
| P539 | 查清按角色拆分指引时新旧项目各自会读到什么 | dev3 | - | - | done | 2026-12-16T02:05:23Z |
| P540 | 设计按职责分开的日常、执行、配置与初始化指引 | dev3 | - | P539 | done | 2026-12-16T02:32:58Z |
| V224 | 独立审阅不同项目验收互不阻塞的方案 | verify | - | P534 | done | 2026-12-16T02:33:57Z |
| V225 | 独立审阅四类 Teamsmith 指引及已有项目的使用方式 | dev-bob | - | P539 | done | 2026-12-16T02:32:57Z |
| P541 | 让不同项目独立验收并保留同仓和大型测试排队 | dev2 | - | P538,V224 | dropped | 2026-12-16T07:33:03Z |
| P542 | 分开 PM、执行、已有项目配置与首次初始化四类指引 | dev3 | - | P540,V225 | dropped | 2026-12-16T07:33:04Z |
| P543 | 查清普通安装与维护测试、可选依赖和 Pi 启动的实际关系 | dev | - | - | done | 2026-12-16T07:17:56Z |
| P544 | 设计普通安装与 Teamsmith 维护测试分离 | dev | - | P543 | done | 2026-12-16T08:24:57Z |
| P545 | 让不同项目独立验收并保留同仓和大型测试排队 | dev-bob | - | P538,V224 | done | 2026-12-17T02:40:43Z |
| P546 | 分开 PM、执行、已有项目配置与首次初始化四类指引 | dev | - | P540,V225,P547,V228 | done | 2026-12-17T05:48:15Z |
| V226 | 独立审阅精简安装与维护测试分离方案 | verify | - | P543 | done | 2026-12-16T08:24:56Z |
| V227 | 在隔离环境独立验证不同项目的验收顺序 | dev3 | - | P545 | done | 2026-12-17T02:40:43Z |
| P547 | 勘误角色指引方案中的 npm 声明与实包缺项 | dev2 | - | P540,V225,V226 | done | 2026-12-16T08:37:09Z |
| V228 | 复核角色指引打包场景的一处勘误 | verify | - | P540,V226 | done | 2026-12-16T08:37:08Z |
| V229 | 独立核对四类指引、安装来源与真实使用路径 | verify | - | P546 | done | 2026-12-17T05:48:16Z |
| P548 | 查清 Teamsmith 如何区分开发分支与发布分支的合并授权 | dev2 | - | - | done | 2026-12-17T02:29:26Z |
| P549 | 设计 Teamsmith 开发分支合并默认授权 | dev2 | - | P548 | done | 2026-12-17T02:56:14Z |
| V230 | 独立审阅开发分支默认合并授权方案 | dev-bob | - | P548 | done | 2026-12-17T02:56:14Z |
| A26 | 定稿按项目排队的验收说明 | dev3 | - | P545,V227 | done | 2026-12-17T02:56:13Z |
| P550 | 落实已授权开发任务的默认本地合并指引 | dev3 | - | P549,V230 | done | 2026-12-17T03:45:54Z |
| V231 | 独立核对默认开发合并授权及实际验收提示 | dev-bob | - | P550 | done | 2026-12-17T03:45:55Z |
| A27 | 定稿开发分支合并授权说明 | dev-bob | - | P550,V231 | done | 2026-12-17T03:58:32Z |
| A28 | 定稿四类团队指引及职责说明 | dev-bob | - | P546,V229 | done | 2026-12-17T06:06:56Z |
| P551 | 解除普通验收与临时目录清理对维护测试的依赖 | dev2 | - | P544,V226,P545,P546,V229 | done | 2026-12-17T11:53:08Z |
| P552 | 将精简安装包方案与已定稿的四类指引对齐 | dev | - | P544,V226,A28 | done | 2026-12-17T06:17:02Z |
| V232 | 独立核对精简安装包的四类指引要求及标题勘误 | verify | - | V226,A28 | done | 2026-12-17T06:17:01Z |
| P553 | 区分普通安装与源码维护的诊断、帮助和迁移说明 | dev3 | - | P544,V226,P552,V232 | done | 2026-12-17T11:53:08Z |
| V233 | 独立审查普通安装与维护源码的命令、诊断和迁移指引 | verify | - | P544,V226,P552,V232 | done | 2026-12-17T07:17:52Z |
| V234 | 独立审查普通验收和清理是否只作用于调用项目 | dev-bob | - | P544,V226,P552,V232 | done | 2026-12-17T08:31:18Z |
| P554 | 澄清一份验收记录不合格时其余目录的处理 | dev | - | P544,V226,P552,V232 | done | 2026-12-17T07:17:51Z |
| P555 | 精简普通安装包并复用同一份样包和安装结果 | dev3 | - | P544,V226,P552,V232,V233,V234,P554 | done | 2026-12-17T11:53:09Z |
| V235 | 独立验收普通安装包与维护工具分离 | verify | - | P544,V226,P552,V232,V233,V234,P554 | done | 2026-12-17T11:53:10Z |
| A29 | 定稿普通安装与维护测试分离说明 | dev-bob | - | P551,P553,P555,V235 | done | 2026-12-17T12:09:40Z |
| P556 | 查明团队提醒紧随回复时关键回复漏存的原因 | dev2 | - | - | done | 2026-12-17T12:14:27Z |
| V236 | 独立核对定时提醒与关键回复漏存的关系 | verify | - | - | done | 2026-12-17T12:28:20Z |
| P557 | 统一 Pulse 默认刷新和验收排队说明 | dev-bob | - | - | done | 2026-12-17T12:49:07Z |
| P558 | 核查测试选择遗漏和清理命令报错 | dev2 | - | - | done | 2026-12-17T12:41:51Z |
| P559 | 查清合并后补交项目记录时的误覆盖与纯删除问题 | dev | - | - | done | 2026-12-17T12:41:51Z |
| P560 | 设计合并后补交记录时的安全提示 | dev | - | P559 | done | 2026-12-17T13:05:26Z |
| P561 | 纠正按文件选测试和测试窗口清理顺序 | dev3 | - | P558 | done | 2026-12-17T13:14:12Z |
| V237 | 独立核对 Pulse 刷新和验收排队说明 | verify | - | - | done | 2026-12-17T12:49:07Z |
| V238 | 独立核对单文件选测与测试窗口清理 | dev2 | - | - | done | 2026-12-17T13:14:11Z |
| V239 | 独立审阅合并后补交记录的提示方案 | verify | - | P559 | done | 2026-12-17T13:05:26Z |
| P562 | 验证按单条消息保存关键回复是否可行 | dev2 | - | P556,V236 | done | 2026-12-17T14:58:50Z |
| P563 | 移除合并后补交记录的快捷写入命令 | dev3 | - | P560,V239 | done | 2026-12-17T15:48:49Z |
| V240 | 独立验证工具调用和定时提醒之后关键回复是否只保存一次 | verify | - | V236 | done | 2026-12-17T14:58:49Z |
| V241 | 独立验收合并后补交记录的提示和只读行为 | dev-bob | - | P560,V239 | done | 2026-12-17T15:48:50Z |
| A30 | 定稿合并后补交记录的核对说明 | dev-bob | - | P563,V241 | done | 2026-12-17T16:04:36Z |
| P564 | 按每条完整答复修复关键回复漏存的方案 | dev2 | - | P562,V240 | done | 2026-12-17T16:45:03Z |
| V242 | 独立审阅逐条保留关键回复方案 | verify | - | P562,V240 | done | 2026-12-17T16:45:03Z |
| P565 | 修复后续工具调用和提醒导致已完成关键答复漏存 | dev3 | - | P564,V242 | done | 2026-12-17T18:06:34Z |
| V243 | 独立验收后续提醒和工具调用不再挤掉已完成的关键答复 | verify | - | P564,V242 | done | 2026-12-17T18:06:35Z |
| A31 | 定稿关键答复逐条保存说明 | verify | - | P565,V243 | done | 2026-12-17T18:19:43Z |
| P566 | 准备 Teamsmith 0.5.1 发布版本 | dev | - | - | done | 2026-12-18T07:33:55Z |
| V244 | 独立实测 0.5.1 一次性真实 PM 的关键答复保存 | verify | - | - | done | 2026-12-18T03:11:46Z |
| V245 | 独立执行 0.5.1 完整产品检查 | verify | - | V244 | done | 2026-12-18T06:59:39Z |
| P567 | 明确发布性能读数的实际来源 | dev3 | - | - | done | 2026-12-18T07:33:54Z |
| P568 | 在专用终端准备后定义测试窗口清理 | dev2 | - | - | done | 2026-12-18T07:33:53Z |
| P569 | 区分验收排队环境变量和项目配置 | dev-bob | - | - | done | 2026-12-18T07:33:53Z |
| P570 | 区分性能测量与正确性测试的占用记录 | dev2 | - | - | done | 2026-12-18T07:33:52Z |
| V246 | 独立核对 0.5.1 公开内容、三种安装及最终发布包 | verify | - | V245 | done | 2026-12-18T07:33:51Z |
| P571 | 核清全局 Skill 安装与重新加载后的实际来源 | dev | - | - | done | 2026-12-18T09:19:08Z |
| P572 | 设计未安装 Magic Context 时的使用和接手流程 | dev2 | - | P543 | done | 2026-12-18T09:51:18Z |
| P573 | 核清 OpenSpec 可选时普通任务如何派发和独立验收 | dev3 | - | P543 | done | 2026-12-18T09:21:07Z |
| P574 | 划清专注 Pi 后可精简的启动逻辑和旧项目兼容范围 | dev-bob | - | P543 | done | 2026-12-18T09:21:08Z |
| P575 | 设计 team install 全局安装和升级 | dev | - | P571 | done | 2026-12-18T09:55:57Z |
| V247 | 独立审阅普通项目的派单验收和 Pi 兼容范围 | verify | - | P573,P574 | done | 2026-12-18T09:31:40Z |
| V248 | 独立审阅 Magic Context 推荐化与旧项目兼容方案 | dev-bob | - | P543 | done | 2026-12-18T09:38:52Z |
| V249 | 独立审阅 team install 全局安装和升级方案 | dev3 | - | P571 | done | 2026-12-18T09:41:20Z |
| V250 | 核清三处测试报错和 Pulse 及验收排队说明的修订范围 | verify | - | V237,V245 | done | 2026-12-18T09:38:53Z |
| V251 | 核对 Magic Context 定稿及项目规格 | dev-bob | - | V248 | done | 2026-12-18T09:51:19Z |
| V252 | 独立复核整包 Skill 目录和升级发现方案 | dev3 | - | V249 | done | 2026-12-18T09:55:58Z |
| P576 | 新项目无需强制安装 Magic Context，保留旧项目检查与接手路径 | dev2 | - | P572,V251,P593,V267 | done | 2026-12-29T18:59:10Z |
| P577 | team install 一次链接全包，升级后可发现新增 Skill | dev | - | P575,V252 | done | 2026-12-20T18:58:36Z |
| V253 | 独立验收新项目可选记忆插件及旧配置保留 | verify | - | P572,V251 | done | 2026-12-29T18:59:10Z |
| V254 | 独立验收全局 Skill 安装及同路径升级 | dev3 | - | P575,V252 | done | 2026-12-20T18:58:37Z |
| P578 | 修复确认消息时把未显示的新消息也标为已读 | dev-bob | - | - | done | 2026-12-20T19:09:06Z |
| A32 | 定稿全局安装和升级说明 | dev3 | - | P577,V254 | done | 2026-12-20T19:18:53Z |
| P579 | 修复新项目首次显式新开 PM 时关键回复漏存与提醒工具缺失 | dev-bob | - | - | done | 2026-12-20T21:44:19Z |
| P580 | 新项目可选普通任务流程的完整方案 | dev3 | - | P573,V247 | done | 2026-12-22T08:53:38Z |
| P581 | 精简 Pi 兼容说明并勘误测试文字与运行说明 | dev-bob | - | P574,V247,V250 | done | 2026-12-23T08:43:44Z |
| P582 | 核清各角色清理临时文件的时点和责任 | dev | - | - | done | 2026-12-22T07:59:43Z |
| P583 | 核清 Agent 行为验收如何用容器隔离并独立审查结果 | dev | - | P582 | done | 2026-12-22T08:09:12Z |
| V255 | 独立审阅普通项目从首次设置到完成首单的方案 | dev | - | V247 | done | 2026-12-22T08:53:39Z |
| V256 | 独立核验 Pi 兼容说明和三处测试文字修订 | dev3 | - | V247,V250 | done | 2026-12-23T08:43:45Z |
| P584 | 设计容器内自主验收和临时材料清理的通用指引 | dev | - | P582,P583 | done | 2026-12-22T10:24:41Z |
| V257 | 独立审阅容器内自主验收与临时材料清理方案 | dev3 | - | P582,P583 | done | 2026-12-22T10:24:42Z |
| P585 | 实施新项目普通任务流程和独立验收 | dev3 | - | P580,V255,P590,V264 | done | 2026-12-29T02:48:52Z |
| P586 | 落实容器化自主验收与及时清理通用指引 | dev | - | P584,V257 | done | 2026-12-24T02:10:50Z |
| V258 | 独立定位模拟 PM 退出后子进程是否仍在运行 | dev | - | V250 | blocked | 2026-12-23T06:59:55Z |
| V259 | 独立核对容器验收和临时清理指引及实际开场 | verify | - | P584,V257 | done | 2026-12-24T02:10:51Z |
| V260 | 独立验收首次选择普通流程与两轮交付 | dev2 | - | P580,V255 | done | 2026-12-29T02:48:53Z |
| P587 | 将项目许可改为 MITNC-1.0 | dev | - | - | done | 2026-12-23T08:23:28Z |
| V261 | 独立核对 MITNC-1.0 项目声明和实际分发包 | dev2 | - | - | done | 2026-12-23T08:23:28Z |
| P588 | 恢复原 MIT 开源许可并保留后续使用说明 | dev-bob | - | - | done | 2026-12-24T10:18:17Z |
| P589 | 调查项目配置迁移 JSON 的成本和旧项目兼容性 | dev | - | - | done | 2026-12-24T10:29:27Z |
| V262 | 独立核对恢复 MIT 的提交和实际离线分发包 | dev2 | - | - | done | 2026-12-24T10:18:17Z |
| V263 | 独立复核 JSON 迁移调查及旧项目兼容风险 | dev2 | - | - | done | 2026-12-24T10:29:26Z |
| P590 | 修订首次工作流程选择方案，沿用统一 JSON 配置 | dev | - | P589,V263 | done | 2026-12-24T13:12:29Z |
| V264 | 独立审阅项目统一 JSON 首次流程选择 | dev2 | - | P589,V263 | done | 2026-12-24T13:12:28Z |
| V265 | 独立核对长期规划与三个版本方案 | dev-bob | - | - | done | 2026-12-26T18:03:37Z |
| P591 | 调查通用规划指引和按需保存方案的最小调整 | dev | - | V265 | done | 2026-12-26T18:11:27Z |
| P592 | 提出交付规划时保存完整方案的通用指引 | dev | - | P591 | done | 2026-12-26T18:36:11Z |
| V266 | 独立审阅交付规划时保存完整方案的提案 | dev-bob | - | P591 | done | 2026-12-26T18:36:10Z |
| A33 | 定稿普通任务流程和两轮验收说明 | dev-bob | - | P585,V260 | done | 2026-12-29T03:24:07Z |
| P593 | 按普通任务定稿修订记忆插件依赖和首次使用方案 | dev2 | - | P572,V251,P585,V260 | done | 2026-12-29T03:24:08Z |
| V267 | 独立复核普通任务定稿后的记忆插件方案 | dev | - | P572,V251,P585,V260 | done | 2026-12-29T03:26:34Z |
| P594 | 调查独立交互 Agent 的消息往返和决定变更 | dev | - | V265 | done | 2026-12-29T09:46:59Z |
| P595 | 实施完整规划保存指引与路线图模板 | dev3 | - | P592,V266 | done | 2026-12-29T19:26:27Z |
| P596 | 设计独立交互 Agent 与 PM 协作的首轮方案 | dev | - | P594 | done | 2026-12-29T19:00:43Z |
| V268 | 独立审阅两种对话入口的交办与改意方案 | dev-bob | - | P594 | done | 2026-12-29T19:00:41Z |
| P597 | 单独调查如何避免 PM 把旧决定当成现行决定 | dev | - | P543 | done | 2026-12-29T19:12:50Z |
| P598 | 按拆分决定限定本版记忆插件交付范围 | dev-bob | - | P593,V267 | done | 2026-12-29T18:59:09Z |
| V269 | 独立核对四项选择写入交互方案后的变化 | dev-bob | - | P594 | done | 2026-12-29T19:00:42Z |
| P599 | 独立对话的入口、首次选模和会话分离 | dev2 | - | P596,V268,V269 | wip | 2026-12-30T20:38:00Z |
| V270 | 从首次使用和接手入口独立核对规划保存指引 | verify | - | P592,V266 | done | 2026-12-29T19:26:28Z |
| V271 | 独立核对对话入口、选模及私有会话启动 | verify | - | P596,V268,V269 | review | 2026-12-30T06:53:27Z |
| P600 | 在独立对话中向 PM 查询项目事实并接收答复 | dev3 | - | P596,V268,V269 | review | 2026-12-30T11:59:11Z |
| V272 | 独立核对项目问答、实收与隐私边界 | dev-bob | - | P596,V268,V269 | wip | 2026-12-30T20:55:00Z |
| P601 | 查清 PM 如何单独处理项目问答并在中断后补答 | dev | - | P596,V268,V269 | done | 2026-12-29T20:52:58Z |
| P602 | 由当前 PM 结合对话和项目记录回答项目问题 | dev | - | P601 | done | 2026-12-30T05:41:03Z |
| P603 | 修订项目独立查证和 PM 启动诊断方案 | dev | - | P601,P602 | done | 2026-12-30T06:53:28Z |
| P604 | 准备 0.5.2 本地发布候选版本 | dev | - | - | done | 2026-12-30T17:02:28Z |
| V273 | 独立核对 0.5.2 候选范围并准备本地真实 PM 验证 | verify | - | P604 | done | 2026-12-30T08:02:24Z |
| V274 | 独立执行 0.5.2 完整产品检查 | verify | - | V273 | done | 2026-12-30T17:02:30Z |
| P605 | 项目问答沿用配置 PM 模型时确认的范围 | dev | - | P603 | done | 2026-12-30T10:51:15Z |
| P606 | 修正 0.5.2 中断上级进程测试过早取结果 | dev | - | - | done | 2026-12-30T17:02:28Z |
| P607 | 补齐 0.5.2 测试的等待和文件对应清单 | dev | - | - | done | 2026-12-30T17:02:29Z |
| P608 | 修正 0.5.2 新项目配置版本号的测试 | dev | - | - | done | 2026-12-30T17:02:29Z |

## 当前里程碑

2026-12-31 07:31 UTC · **[0.5.2 发布暂停：GitHub 第 2 组超时，npm 未暂存](reviews/release-0.5.2.md#L370)。** 第 1、3、4 组通过。第 2 组完成 52/54 段，第 53 段执行中被取消，第 54 段未启动，未交完整清单，覆盖核对未通过。未重试，未改已公开的 main 或标签。

2026-12-31 06:25 UTC · **[0.5.2 已推送 GitHub，自动检查正在运行](reviews/release-0.5.2.md#L364)。** 远端 main 与 v0.5.2 都指向 `5159fb799`。npm 仍是 0.5.1，尚未暂存新版。

2026-12-31 06:22 UTC · **[0.5.2 正式发布已获授权](reviews/release-0.5.2.md#L357)。** 只发 `5159fb799` 和 `v0.5.2`。GitHub 检查通过后才暂存已验原包，npm 最后由用户批准。

2026-12-30 20:55 UTC · **[项目问答的本地资料清单已备，未启动实测](milestones/0.6.0.md#L155)。** 验收按配置模型时确认资料范围的新版方案。旧测试只允许一次请求，不能验证 PM 查阅记录后继续作答。

2026-12-30 20:38 UTC · **[29 列窗口换模型实测通过](milestones/0.6.0.md#L150)。** 英文切换到中文后完整显示资料范围。一次确认只保存一次，许可与预览一致，结果提示重启后生效。实际问答尚未验证。

2026-12-30 20:32 UTC · **[只补验 29 列窗口换模型](milestones/0.6.0.md#L148)。** 已核对新的测试资料。手动输入不重跑，列表结果待核。

2026-12-30 20:24 UTC · **[手输保存与撤回实测通过，列表测试未启动](milestones/0.6.0.md#L143)。** 测试项目缺少存放语言偏好的目录，只准备补做窄窗列表。另记录英文错误提示混入中文。

2026-12-30 20:15 UTC · **[断网设置补验已启动](milestones/0.6.0.md#L138)。** 已核实新容器、五处挂载和断网。手动输入、同模型撤回许可和窄窗更换模型待实际结果，不含保存未完成时退出重开。

2026-12-30 20:04 UTC · **[中英文切换后的三处保存提示通过代码复核，准备实际界面补验](milestones/0.6.0.md#L134)。** 仅在独立副本准备受影响的操作，不重跑前批；尚未启动。

2026-12-30 19:57 UTC · **[切换语言后的 PM 保存提示已修订，交独立复核](milestones/0.6.0.md#L131)。** 手输、列表和上次保存结果共用同一判断。修订版未实测。

2026-12-30 19:52 UTC · **[上次保存不再关闭新编辑，通过源码复核；切换语言后的保存提示交回修正](milestones/0.6.0.md#L128)。** 模型已写入但资料许可未确认时可能误报普通失败。仅代码结论，实际屏幕与设置仍待核实。

2026-12-30 19:48 UTC · **[上次保存结果与新编辑分开显示，交独立复核](milestones/0.6.0.md#L125)。** 手输与列表同查，含切换语言后能否分清模型已保存但资料权限未确认。未实测。

2026-12-30 19:43 UTC · **[旧校验结果修订通过独立代码复核](milestones/0.6.0.md#L121)。** 上次保存完成后干扰新编辑的问题，手输与列表两处已交源码，待复核与实测。

2026-12-30 19:39 UTC · **[旧校验结果修订交独立复核](milestones/0.6.0.md#L118)。** 另发现上次保存完成后可能关闭新编辑，已交原作者核实修正。未实测复现。

2026-12-30 19:35 UTC · **[同模型资料范围提示通过代码复核](milestones/0.6.0.md#L116)。** 手输时退出后重开，可能显示上次校验错误。已交回修正，尚未实测复现。

2026-12-30 19:30 UTC · **[四项设置操作及 327 份原始记录已核](milestones/0.6.0.md#L112)。** 窄窗口中英文编辑均能打开，英文保存一次成功。两处提示修订交原验证人复核，实际问答尚未验收。0.5.2 仍待正式发布授权。

2026-12-30 19:24 UTC · **[旧窗口提交被拒绝，新窗口确认的资料范围未被扩大](milestones/0.6.0.md#L108)。** 仅改范围仍提示重启，已交回核实修正。列表操作待核。

2026-12-30 19:21 UTC · **[手输改回原文后保存、取消均通过](milestones/0.6.0.md#L103)。** 改输时仍显示上一模型和“保存”，已交回修正。旧窗与列表继续在独立版本验证。

2026-12-30 19:14 UTC · **[新版设置界面已交独立实测](milestones/0.6.0.md#L101)。** 已核断网测试材料，待核手输、取消、旧窗与列表的实际显示和保存结果。

2026-12-30 19:06 UTC · **[撤销和切回的显示修订已通过独立代码复核](milestones/0.6.0.md#L98)。** 新版独立源码已核对，准备断网设置界面验证，尚未运行。

2026-12-30 18:59 UTC · **[修改后撤销或切回原项的显示修订已交独立复核](milestones/0.6.0.md#L95)。** 已核构建和报告更正，实际界面待验证。

2026-12-30 18:53 UTC · **[选项未变时确认无反应已通过代码复核](milestones/0.6.0.md#L92)。** 手输后立即撤销时，仍可能把之前的画面当成本次显示，已交回核实修正。尚未实测。

2026-12-30 18:47 UTC · **[选项未变时确认无反应的修订已交原验证人复核](milestones/0.6.0.md#L89)。** 源码只改 App.tsx，已核构建原件，尚未实测。

2026-12-30 18:43 UTC · **[PM 设置：选项没变，确认仍可能无反应](milestones/0.6.0.md#L86)。** 独立代码复核发现，已交回修正。窄窗提示与防止提前确认通过代码复核，仍待实测。

2026-12-30 18:35 UTC · **[PM 资料范围的确认时机与窄窗提示修订已交独立复核](milestones/0.6.0.md#L83)。** 两笔源码共用一次构建，实际界面尚未验证。

2026-12-30 18:30 UTC · **[PM 设置提示独立复核：窄窗看不全“保存”仍可点击](milestones/0.6.0.md#L80)。** 已交回修正。处理中用语通过代码审阅，实际界面和确认时机待验。

2026-12-30 18:25 UTC · **[0.6.0 设置提示已提交，资料范围显示时机退修](milestones/0.6.0.md#L76)。** 独立审阅发现界面可能在资料范围显示前接受确认，尚未实测。仅合成界面的语言变化已证实，不是权限变更。

2026-12-30 18:18 UTC · **[0.6.0 设置实测：列表保存正确，手输前中止](milestones/0.6.0.md#L72)。** 列表同时提示打开和保存，保存时显示正在发送，交回修正。验证人员连续发键误改测试界面语言，已停。手输、取消和旧页未验，先核按键影响。

2026-12-30 18:08 UTC · **[0.6.0 设置界面的独立终端准备已核对](milestones/0.6.0.md#L70)。** 交原验证人在断网测试项目操作列表、手输、取消和旧窗口提交。尚无实测结论，不使用真实设置或模型。

2026-12-30 18:00 UTC · **[0.6.0 手工升级与自动迁移断网检查 114 项通过](milestones/0.6.0.md#L65)。** 手工确认后保存预览范围，自动转换旧设置不新增许可。两条拒绝迁移的提示有乱码，单独记录。原验证人继续准备设置界面的独立终端，实际操作及模型问答未验。

2026-12-30 17:56 UTC · **[0.6.0 手工升级与自动迁移待断网实测](milestones/0.6.0.md#L61)。** 沿用原验证人，只安排升级两组。实际设置界面另备独立终端，真实问答未验。

2026-12-30 17:45 UTC · **[0.6.0 断网报告的更正已核对](milestones/0.6.0.md#L59)。** 131 组未执行清单与原件一致。未重跑，实测结论不变。继续准备升级、自动迁移和实际设置界面检查。

2026-12-30 17:43 UTC · **[0.6.0 三项断网实测结果已核对](milestones/0.6.0.md#L57)。** 原报告少列一组未执行的测试，交原验证人追加更正，不影响实测结果。另准备升级、自动迁移和实际设置界面验证，未启动。真实会话和模型问答尚未验。

2026-12-30 17:37 UTC · **[0.6.0 断网补验的三条命令已结束](milestones/0.6.0.md#L49)。** 启动和相关检查 659 项、设置 98 项、首次设置与模型选择等 273 项，均无失败，容器已退出。原始记录已保存，待独立报告。自动迁移、实际界面与真实问答未验。

2026-12-30 17:30 UTC · **[0.6.0 断网补验已启动，上次失败的依赖检查已通过](milestones/0.6.0.md#L47)。** 独立核对 141 组无误报，实际启动及设置检查尚未出结果。普通消息不重复测试。

2026-12-30 17:18 UTC · **[0.6.0 测试脚本已修订，交原验证人复核](milestones/0.6.0.md#L41)。** 只变更测试，作者静态检查已无误报。另行准备两项设置检查，不重跑消息。原测试失败保留，未判问答通过。0.5.2 仍待正式发布授权。

2026-12-30 17:13 UTC · **[0.6.0 断网检查 936 项通过、1 项失败](milestones/0.6.0.md#L39)。** 启动和消息三组通过。测试把局部模拟的改名命令误认成其他组的依赖，交原作者修正。未启用模型，未验原窗口答复。

2026-12-30 17:03 UTC · **[0.5.2 的合入复核通过，待正式发布授权](reviews/release-0.5.2.md#L347)。** 原验证人核对 18 份文件，未覆盖后续开发。发布只用 5159fb799 和已安装核对的原包；未推 main、标签或提交 npm。0.6.0 [普通消息和启动检查](milestones/0.6.0.md#L37)已在断网容器启动，待结果。

2026-12-30 16:50 UTC · **[0.5.2 的修复已合入并同步 GitHub dev](reviews/release-0.5.2.md#L339)**，提交 f90e2cba7，已交原验证人复核。本项目 Pulse 已重启并读到 0.5.2。正式发布只取 5159fb799，未推送 main 或标签，尚未发布。

2026-12-30 16:47 UTC · **[0.5.2 本地发布检查通过](reviews/release-0.5.2.md#L331)。** 版本标签和实装包一致，23 项规格检查、18 项发布检查通过，安装使用同版实测结果。准备把本版修复合回 dev 并交原验证人复核。尚未发布，未获正式发布授权。

2026-12-30 16:38 UTC · **[0.5.2 正式包已离线安装，121 个文件全部一致](reviews/release-0.5.2.md#L323)。** 打包、安装、帮助和版本命令均成功。验收程序误要求帮助标题带冒号，已按原始输出复核。已交原验证人核对独立副本中的版本标签和原包。GitHub 与 npm 仍为 0.5.1。

2026-12-30 16:28 UTC · **[0.5.2 发布脚本自测通过](reviews/release-0.5.2.md#L316)。** 四种故意引入的问题全部检出，四项标签检查通过。已安排原验证人生成唯一正式包并用它离线安装，尚未发布。

2026-12-30 16:23 UTC · **[0.5.2 公开内容检查与三种安装通过](reviews/release-0.5.2.md#L309)。** 15 份技能文件全部吻合。整套检查仍有两条预期的标签差异。接下来自测发布检查脚本，正式发布包及标签待验，未发布。

2026-12-30 16:16 UTC · **[0.5.2 自检 8 项修正全部复测通过，性能已记录](reviews/release-0.5.2.md#L300)。** 已核 61 件自检材料和 29 件性能记录。公开内容和三种安装已交原验证人，尚未取得结果，未发布。

2026-12-30 16:09 UTC · **[0.5.2 测试工具自检完成](reviews/release-0.5.2.md#L292)。** 219 项通过、0 失败、3 跳过。上次失败的八项全部复测通过，测试容器已停止。待收完整报告及性能参考，安装与发布包待验，未发布。

2026-12-30 15:49 UTC · **[0.5.2 安装准备已核对，自检进入最后一组](reviews/release-0.5.2.md#L284)。** 前 9 组 218 项通过、0 失败、3 跳过。三种安装和发布包尚未实测，未发布。

2026-12-30 15:39 UTC · **[0.5.2 自检八项旧失败已有七项复测通过](reviews/release-0.5.2.md#L278)。** 已完成 8/10 组，217 项通过、0 失败、3 跳过，正在第 9 组。同步更新安装准备。两入口版本检查、性能、安装和发布包待验，未发布。

2026-12-30 15:14 UTC · **[0.5.2 修订版自检已启动](reviews/release-0.5.2.md#L270)。** 上次失败的八项中六项已复测通过。当前第 6/10 组，152 项通过、0 失败、3 跳过。性能、安装、发布包待验，未发布。

2026-12-30 15:04 UTC · **[无配置文件的对照通过](reviews/release-0.5.2.md#L264)。** 旧测试两项均误判通过，修订版两项均拒绝。两份准备清单各 30 项已核。核准 5159fb799 完整自检，启动与结果待核，未发布。

2026-12-30 14:57 UTC · **[两处测试判定已修订](reviews/release-0.5.2.md#L258)。** 5159fb799 已交付，独立核对配置未写出时能否识别。修订版完整自检、性能、安装与发布包尚未执行，未发布。

2026-12-30 14:53 UTC · **[新项目配置测试退修](reviews/release-0.5.2.md#L252)。** 独立审阅发现，没写出配置也可能被当成已查出版本号错误。尚未实测该情形，不判产品故障。原自检失败记录保留，修订版尚未复测，未发布。

2026-12-30 14:48 UTC · [新项目配置测试已修正](reviews/release-0.5.2.md#L244)。只改原测试两行。已交原验证人复核 1ed38a3b4 并准备新版自检。尚未启动复测，不重复已通过的产品检查，未发布。

2026-12-30 14:44 UTC · [原验证人交付 43 件记录](reviews/release-0.5.2.md#L238)，已核收本轮失败。P608 于 14:43 启动，待其交付后再验。未启动有已知问题的中间版。

2026-12-30 14:41 UTC · **[0.5.2 首轮测试工具自检未通过](reviews/release-0.5.2.md#L230)。** 211 项通过、8 项失败、3 项跳过，旧容器已停止。最后一组未能按预期改坏副本，不能证明检查能发现新项目漏写配置版本号。[P608](tasks/P608-release-052-config-test.md) 只修这一例。0e66a4502 尚未包含该修正，不启动该版自检、性能或发布。

2026-12-30 14:20 UTC · **[0.5.2 修订版自检和性能检查材料已备齐](reviews/release-0.5.2.md#L224)。** 两份清单各 28 项均已核对，尚未启动。原自检第 9 组仍在运行，累计 7 项失败。未发布。

2026-12-30 14:16 UTC · **[共用文件漏选复测通过](reviews/release-0.5.2.md#L218)。** 原 53 组保留，只新增应选的 2 组。旧版工具自检已进入第 9 组，累计 7 项失败。14:17 已安排准备修订版自检和性能检查，尚未执行，未发布。

2026-12-30 14:11 UTC · **[两处对应关系已补交](reviews/release-0.5.2.md#L212)。** 0e66a4502 已交原验证人对照原 53 组，验证是否只新增两组。旧版工具自检仍在运行，修订版完整自检未开始，未发布。

2026-12-30 14:08 UTC · **[实测确认只改共用库时漏选两组测试](reviews/release-0.5.2.md#L204)。** 另外七个文件均正确选中相关测试。[P607](tasks/P607-release-052-test-inventories.md) 只补这两行。原自检已进入第 7 组，累计 7 项失败，修订版未复测。未发布。

2026-12-30 14:02 UTC · **[两张测试清单通过独立源码复核](reviews/release-0.5.2.md#L196)。** 已交原验证人分别查询八个文件会选中哪些测试。原自检已有失败，修订版自检未运行，未发布。

2026-12-30 13:56 UTC · **[两表与报告已交原验证人独立复核](reviews/release-0.5.2.md#L190)。** 另核只改共用文件时是否会漏选测试。原自检已出现六项失败，未重跑、未发布。

2026-12-30 13:45 UTC · **[0.5.2 测试工具自检已出现失败](reviews/release-0.5.2.md#L180)，暂不能发布。** 三处有上限的等待、两组测试引用的七个文件未列入清单。[P607](tasks/P607-release-052-test-inventories.md) 只补两表。原自检继续保留证据，不启动性能测试；已通过的产品检查另计。

2026-12-30 13:38 UTC · **[0.5.2 修订版完整产品检查通过](reviews/release-0.5.2.md#L171)。** 140 组，6334 过、0 失败、23 跳过。35 件原始记录已收。[原验证人](tasks/V274-release-052-product.md)已启动测试工具自检，完成后再取性能读数。真实名单、三种安装及正式包实装另验，尚未发布。

2026-12-30 13:14 UTC · **[0.5.2 修订版已完成 130/140 组](reviews/release-0.5.2.md#L167)，6292 过、0 失败、22 跳过。** 第 131 组运行中。跳过项的分组和数量与首轮同期一致。实际名单检查和工具自检另验；下一项启动前须再核磁盘余量。尚未发布。

2026-12-30 12:54 UTC · **[0.5.2 首轮失败的三组均已在修订版通过](reviews/release-0.5.2.md#L161)。** 第 119 组已确认拒绝中断上级进程，执行记录未增加。前 127/140 组 6273 过、0 失败、20 跳过。测试工具自检、性能记录、发布包及安装验证待执行，未发布。

2026-12-30 12:42 UTC · **[0.5.2 修订版已完成 115/140 组](reviews/release-0.5.2.md#L157)，6011 过、0 失败、19 跳过。** 第 116 组运行中，第 119 组未到。安装用独立副本的 4629 份文件已核对，三路安装、同包实装、自检和性能读数均只完成准备，尚未发布。

2026-12-30 12:33 UTC · **[0.5.2 修订版前 103/140 组](reviews/release-0.5.2.md#L153) 5484 过、0 失败、18 跳过。** 第 104 组运行中，第 119 组未到。另备独立源码，交原验证人同步准备三种安装与同一发布包的核对，尚未安装或发布。[0.6.0 断网验证准备](milestones/0.6.0.md#L33) 已更正，待本次发布检查用毕再安排实测。

2026-12-30 12:21 UTC · **[0.5.2 修订版第 101 组 23 项通过](reviews/release-0.5.2.md#L149)。** 根目录、子目录各读到同一任务，各调 Git 16 次降至 1 次。101/140 组汇总 5475 过、0 失败、17 跳过，首轮失败组只剩第 119 组未到。自检、性能材料已核，未运行，未发布。[0.6.0](milestones/0.6.0.md#L33) 断网检查准备仍需对齐镜像调用，不与本版并跑。

2026-12-30 12:11 UTC · **[0.5.2 修订版完成 97/140 组](reviews/release-0.5.2.md#L147)，5316 过、0 失败、16 跳过，未发布。** 原验证人另备自检和性能材料。[0.6.0 问答四处修正通过源码复核](reports/V272-dev-bob.md#L615)，已安排独立断网检查准备，尚未实测。

2026-12-30 11:59 UTC · **[0.5.2 修订版完成 87/140 组](reviews/release-0.5.2.md#L145)，4675 过、0 失败、16 跳过，尚未发布。** [0.6.0 问答恢复及原窗显示](milestones/0.6.0.md#L33) 四处修正已交原审阅人独立复核，未实测。

2026-12-30 11:50 UTC · **[0.5.2 修订版前 77/140 组汇总未见失败](reviews/release-0.5.2.md#L143)，未发布。** [0.6.0 设置两项通过代码复核](reports/V272-dev-bob.md#L592)，问答中断恢复和原窗自动显示交回两端修正，尚未实测。

2026-12-30 11:41 UTC · **[0.5.2 修订版完成 55/140 组](reviews/release-0.5.2.md#L141)，暂未见失败。** [0.6.0 设置与问答](milestones/0.6.0.md#L33) 七项修订交回原审阅人复核，尚未实测。

2026-12-30 11:34 UTC · **[0.5.2 修订版完成 40/140 组](reviews/release-0.5.2.md#L139)，第 24 组已通过，未发布。** [0.6.0 设置与问答两侧退修](milestones/0.6.0.md#L33)，设置撤回、确认内容和原窗自动显示分别由原作者修正，未动在用配置。

2026-12-30 11:29 UTC · **[0.5.2 修订版第 24 组通过](reviews/release-0.5.2.md#L137)。** 原 12 项均通过。测试继续，原第 101、119 组待验证。未发布。

**[0.6.0 问答退修](reports/V272-dev-bob.md#L518)。** 四项源码问题交回 [P600](tasks/P600-interaction-questions.md#L14)。V272 继续独立核对 P599 设置，未实测问答。

2026-12-30 11:24 UTC · **[0.5.2 修订版完整测试已启动](reviews/release-0.5.2.md#L135)。** 9fe6c485a，规格 23 项通过。11:22:26 进入产品检查，三处修订仍待结果。未启动其它检查，未发布。

**0.6.0** · [P599](milestones/0.6.0.md) 设置改动 f04f525c2 已交，和 P600 1bbd307e1 组合为 dda195ad9。由 [V272](tasks/V272-interaction-questions-verify.md#L14) 接续独立审阅，未改在用设置，尚未实测。

2026-12-30 11:20 UTC · **[0.5.2 首轮未通过](reviews/release-0.5.2.md#L129)。** 140 组，6329 通过、4 失败、23 跳过。失败都在已修的三组。[V274](tasks/V274-release-052-product.md#L14) 先核发起人和报告路径，再一次完整检查 9fe6c485a。工具自检、性能记录、发布包与安装仍待办，未发布。

**0.6.0** · 问答 1bbd307e1 已交，与设置端 000b03874 组合为 e02f543e7，交 [V272](tasks/V272-interaction-questions-verify.md#L14) 独立审阅。只核代码，真实问答未验，设置端仍在开发。

2026-12-30 11:09 UTC · **[0.5.2](reviews/release-0.5.2.md#L127) 首轮进入第 137 组，共 140 组。** 第 24、101、119 组共四项失败，三处修订已审、未实测。等待首轮完整结果，未发布。

**0.6.0** · [P599](tasks/P599-interaction-launch.md#L14) 已交原设置与建队入口 3487ad98b、267225c62，[P600](tasks/P600-interaction-questions.md#L14) 已交首次显示前复核、发送前核对 76c94717b、acfbca0d2。均为任务分支进度，尚未完成独立实测。

2026-12-30 10:58 UTC · **[0.6.0](milestones/0.6.0.md) 按已复核方案恢复两端开发。** [P599](tasks/P599-interaction-launch.md#L14) 接原 PM 设置和原窗首次显示，[P600](tasks/P600-interaction-questions.md#L14) 接单题查证、交出前再核和中断补答。只开发，未授权实际发送或修改在用设置，不开放交办。

**0.5.2** · [V274](reports/V274-verify.md#L222) 修订版 9fe6c485a 的运行材料已核存。首轮 579ade5f5 第 131 组用时 901 秒，1 过、0 失败、0 跳过，10:59:52 进入第 132 组。累计三组四项失败。未开始第二轮或发布。

2026-12-30 10:50 UTC · **[0.5.2](reviews/release-0.5.2.md) 未发布，首轮第 131 组，三组四项失败。** 第 24、101、119 组三处修正均经独立源码审查，未实测。[V274](reports/V274-verify.md#L213) 先保留 579ade5f5 首轮结果，另准备 9fe6c485a，不启动第二轮。发布包和安装仍待验证。

0.6.0 · [原审阅人](reports/V272-dev-bob.md#L498)核实 792b2a853 合入的 P605 方案原文无差异，非产品实测。

2026-12-30 10:46 UTC · **[P605](reports/P605-dev.md#L59) 方案已合入 dev 792b2a853，交[原审阅人](tasks/V272-interaction-questions-verify.md)复核合入原文。** PM 核六件方案与作者报告同 b11ca3b4f，复审报告同 046423ad8；产品与正式规格未改。尚未验证设置、发送与回告行为。

0.5.2 首轮 10:44:51 进入第 131 组，仍有三组四项失败，已保留的三段输出和第 119 组三份原始日志与首轮一致。9fe6c485a 只送独立源码复核，不启动第二轮，不发布。

2026-12-30 10:43 UTC · **0.5.2 第 119 组测试已修订，交 [V274](tasks/V274-release-052-product.md) 独立审阅，未实测。** [P606](tasks/P606-release-052-interrupt-test.md) 89ef1e799 只改测试，9fe6c485a 只交报告。首轮 10:42 核至第 129 组，仍为三组四项失败。未开始第二轮或发布。

2026-12-30 10:40 UTC · **0.5.2 首轮第 129 组，三组四项失败。** [P606](tasks/P606-release-052-interrupt-test.md) 已于 10:38 由 dev 从 2bdd569f3 开始修第 119 组的测试。不改产品，不重跑旧版本。发布包、安装验证仍待执行。[发布记录](reviews/release-0.5.2.md)

0.6.0 · [P605 修订](reports/P605-dev.md#L59) b11ca3b4f 经[独立复核](reports/V272-dev-bob.md#L472)与 [PM 审查](reviews/add-interaction-agent-proposal.md)接受，按 D341 在配置或更换 PM 模型时确认资料范围，不额外询问。待原人复核合入版本，未实施或发送资料。

2026-12-30 10:36 UTC · **0.5.2 另列 [P606](tasks/P606-release-052-interrupt-test.md) 修第 119 组测试，产品不变。** 从两处修订版 2bdd569f3 单独建任务分支，保留 P604、P605 分支和报告。首轮 10:34:41 进入第 127 组，三组四项失败；只收首轮，不执行两处修订的旧材料。0.6.0 两处方案修订已交原审阅人，独立复审启动。

2026-12-30 10:33 UTC · **0.5.2 首轮 579ade5f5 在第 119 组新增一项失败，三组共四项。** 10:31 进入第 123 组。第 119 组当时读到空文本，保留的同次命令结果明确拒绝中断上级进程；需修测试读取时机，不放宽产品拒绝。两处修订的旧材料不启动。[发布记录](reviews/release-0.5.2.md)

0.6.0 · [P605](tasks/P605-pm-model-scope.md) 对设置范围版本和实际发送依据两处修订 d8cc16e2d、报告 b11ca3b4f，交 [V272](tasks/V272-interaction-questions-verify.md) 原人用新独立副本复核。保持配置时确认、同范围不逐题问。未实施、未发送资料。

2026-12-30 10:26 UTC · **0.5.2 修订版 2bdd569f3 的 15 件材料已核对收存，尚未实测。** [V274](reports/V274-verify.md#L204) 保持首轮，10:24 正在第 116 组，已知两组共三项失败。先收齐首轮，未发布。[发布记录](reviews/release-0.5.2.md)

0.6.0 · [P605](tasks/P605-pm-model-scope.md) 5440bff03 的[独立复审](reports/V272-dev-bob.md#L439)要求补两点：原设置中确认的是哪一版范围，实际发送怎样核实所用服务和受限账户。已交原作者修订；[D341](DECISIONS.md) 继续有效，不逐题确认，不启动实际发送。

2026-12-30 10:18 UTC · **0.5.2 首轮进入第 112 组，已见两组共三项失败。** [V274 审阅](reports/V274-verify.md#L193) 记录了同一次读取过程中仓库恰好损坏的推演，未观察到读错项目。按[本次裁定](reviews/release-0.5.2.md) 只准备 2bdd569f3；修订后还须核两处读到的任务和调用次数。未开始第二轮，未发布。

0.6.0 · [P605](tasks/P605-pm-model-scope.md) 方案 5ed7bb4a7、报告 5440bff03 已提交，交 [V272](tasks/V272-interaction-questions-verify.md) 原审阅人复审。只调整配置 PM 模型时统一确认范围的方案，未改在用配置或启用项目资料发送。

2026-12-30 10:09 UTC · **[P605](tasks/P605-pm-model-scope.md) 原作者已按 D341 开始方案修订。** 从 dev 的 bdee423d0 建独立分支，按 analysis 新会话启动。P604 已交付并由他人独立审阅，不作完成；原分支、提交、任务书及原模型和会话记录单独保留。预览唯一冲突是 P604 尚在审核，10:09:22 仅为切换已交付的工作使用显式接管，未放宽写入范围或独立复核。发布检查未切换版本。

2026-12-30 10:07 UTC · **0.5.2 两处修订均已提交，尚未实测。** 第 101 组产品修订 8b23531db、报告 2bdd569f3 交 [V274](tasks/V274-release-052-product.md) 独立审阅。首轮第 102 组继续运行，已知两组共三项失败，不重复启动。保留 [P604 分支与原记录](reviews/release-0.5.2.md)，原作者转做 0.6.0 方案。

2026-12-30 10:00 UTC · **0.6.0 项目问答不再另问许可。** [D341](DECISIONS.md) 确定在配置或更换 PM 模型时统一确认；范围未变直接复用。[P605](tasks/P605-pm-model-scope.md) 已排定，原作者交付手中第 101 组修订后接续，不等发布验收。未改现用配置，未启用问答发送。

2026-12-30 09:59 UTC · **0.5.2 首轮两组共三项失败，未发布。** 第 101 组从两个目录查询一条任务，Git 各调用 16 次，要求各不超过 1 次。交 [P604](tasks/P604-prepare-052-candidate.md) 修复配置读取，保留跨项目检查和第 24 组测试修订。[V274](tasks/V274-release-052-product.md) 已进入第 102 组，先收齐首轮记录；不执行只有第 24 组修订的副本。[原件与差异](reviews/release-0.5.2.md)

2026-12-30 09:38 UTC · **0.5.2 第 24 组修正后的检查材料已核对，未运行。** [V274](reports/V274-verify.md#L185) 的两份修订源码与独立检查目录均为 5e6a19753，执行前还会核实实际项目和记录目录。首轮原版 579ade5f5 已完成 89 组、进入第 90 组，已报失败仍仅第 24 组一项。先收齐本轮结果，不并发启动测试。[发布记录](reviews/release-0.5.2.md)

2026-12-30 09:30 UTC · **0.5.2 第 24 组的修正通过独立代码审阅，尚未实测。** [审阅记录](reports/V274-verify.md#L176)确认只改测试调用，四项原检查保留，另八项未改。首版 579ade5f5 已执行到第 81 组，已报的失败仍只有第 24 组一项。另备两份 5e6a19753 源码，交原验证人仅准备修订版检查。先收齐首版结果，确定最终版本再执行，不并发运行两套检查。[发布记录](reviews/release-0.5.2.md)

2026-12-30 09:21 UTC · **0.5.2 第 24 组测试修订已提交，未补验。** 16be00859 只改测试脚本，5e6a19753 只追加作者报告。PM 已备独立副本，交[原验证人](tasks/V274-release-052-product.md)核对。首轮仍在原提交 579ade5f5 运行，保留已发现的失败，不在运行中换代码或另开测试。[发布记录](reviews/release-0.5.2.md)

2026-12-30 09:13 UTC · **0.5.2 完整测试已出现一项失败，暂不能发布。** 第 24 组测试在一个项目写入配置，却从另一个项目读回，程序拒绝读取。已将此项交 [原作者](tasks/P604-prepare-052-candidate.md) 修正测试，不放宽产品限制。原验证人继续在 579ade5f5 的独立副本收集整套结果，不重复启动。[原始记录位置与原因](reviews/release-0.5.2.md)

2026-12-30 08:56 UTC · **0.5.2 完整产品测试已实际启动。** 原验证人对 579ade5f5 启动 v274-product-full。规格检查 23 项均通过，08:56:40 起执行全部产品测试，结果未出。测试工具自检、性能记录、发布包与安装核对尚未完成，正式版仍为 0.5.1。[准备报告](reports/V274-verify.md#L150) · [发布记录](reviews/release-0.5.2.md)

2026-12-30 08:55 UTC · **0.5.2 尚未发布，已核准[完整测试](tasks/V274-release-052-product.md)。** npm 和 GitHub 正式版仍为 0.5.1。独立测试环境已备好，验证人员已查清并修正启动测试时无法连接宿主的问题。待确认实际启动和检查结果，之后还要完成测试工具自检、性能记录及发布包和安装核对。[发布记录](reviews/release-0.5.2.md)

2026-12-30 08:46 UTC · **0.5.2 断网环境补验通过。** [V274](tasks/V274-release-052-product.md) 实测 Pi 1.12.0，源码与候选一致，只有测试进程和本机回环网络，容器正常退出。正在准备完整测试所需的独立目录和执行脚本；完整测试尚未启动，未发布。[核对记录](reviews/release-0.5.2.md)

2026-12-30 08:41 UTC · **0.5.2 的断网检查在核实终端输入时停止。** [检查程序](reports/V274-verify.md#L126)把自身代码当成了待查输入，原容器已停。已安排只修正检查方式，补完未验项目并准备独立执行目录；完整测试未启动。上次测试工具自检距今 15 天，超过 7 天有效期，本版仍须另做一次。[发布记录](reviews/release-0.5.2.md)

2026-12-30 08:34 UTC · **0.5.2 测试镜像已建成，完整测试尚未启动。** [V274](reports/V274-verify.md#L103) 复用同一基础镜像，构建与标识核对均成功；先在断网环境核实际工具及可见范围，再启动完整检查。[发布记录](reviews/release-0.5.2.md) · 未发布。0.6.0 [启动诊断源码审阅](reports/V272-dev-bob.md#L406)未发现新问题；窗口和消息实测待隔离安排，与本版分开。

2026-12-30 08:24 UTC · 0.6.0 [V272](tasks/V272-interaction-questions-verify.md) 在同一版 5eb20953a 上并行核对启动诊断的六份改动，先审阅代码和测试覆盖，不运行产品。快速模式会跳过自定义 PM 实际窗口，须单独核对本版非快速运行结果。项目问答的许可与实测仍待解决。

2026-12-30 08:22 UTC · **0.5.2 两份源码已核实相同，首次构建测试环境失败。** 宿主系统拒绝创建构建容器，依赖安装和完整产品测试均未开始。已安排[原验证人员](tasks/V274-release-052-product.md)核实普通用户的运行环境，仅在无需提权或修改系统设置时补一次，沿用同一份基础镜像。[发布记录](reviews/release-0.5.2.md)

2026-12-30 08:16 UTC · **0.5.2 验证人员手抄文件校验值时漏了 11 位，第二份源码尚未补查。** PM 用首次保存的清单逐份核对，六份原件均未变。[原验证人员](tasks/V274-release-052-product.md)改用现成清单继续准备；没有构建镜像或启动完整测试。

2026-12-30 08:11 UTC · **0.5.2 准备测试环境时，第二份源码检查未执行完。** 验证程序在宿主的指定路径找不到 Git。第一份已核实，尚未构建镜像或运行产品。按[上版使用的方法](tasks/V274-release-052-product.md)改从开发环境读取同一份宿主源码，先保留失败记录，只补未做部分。不安装宿主软件。

2026-12-30 08:04 UTC · **[0.5.2 完整测试环境准备](tasks/V274-release-052-product.md)已交独立验证人员。** 两份独立源码均为 579ade5f5，先核对 Pi 1.12.0 专用镜像、断网设置和测试目录。未启动完整测试，未发布。

2026-12-30 07:57 UTC · **0.5.2 真实 PM 的关键回复保存与读回已证实，未发布。** [V273 结论](reviews/V273.md)：同一次请求返回 HTTP 200，保存编号 1，按号读回的 18 字节与原文一致。保留验收程序退出 1 的记录；已查明它漏算提问前的系统指引，没有重发。已登记 [V274](tasks/V274-release-052-product.md)，准备本版完整测试所需的独立源码及 Pi 1.12.0 环境，尚未启动完整测试。详见[发布记录](reviews/release-0.5.2.md)。

2026-12-30 07:47 UTC · **0.5.2 真实 PM 已跑一次，核对程序未通过。** 本地模型完成一次请求，验收程序未考虑提问前的系统消息；已有保存编号和读回记录，但不足以判整项通过。容器已停。[V273](tasks/V273-release-052-candidate.md) 只复查本次原件，不重跑、不再发请求。[发布记录](reviews/release-0.5.2.md)

2026-12-30 07:42 UTC · **0.5.2 模型通道启停核对通过，已安排一次真实 PM 验证，尚未发布。** [V273](reports/V273-verify.md#L128) 启停时未发送请求，两端均正常退出。下一步只验证合成项目内一条关键回复能否自动保存、按编号读回；不代替完整测试和安装验证。[发布记录](reviews/release-0.5.2.md)

2026-12-30 07:36 UTC · **0.5.2 断网隔离检查 20/20，未发布。** 43 份原件已核收，容器正常停止；发现后续测试程序会把本次目录误认为旧目录，已更正，未改产品。原验证人继续核对本地模型通道启停，此步不发模型请求。真实 PM、完整测试及安装尚未验证。[发布记录](reviews/release-0.5.2.md) · [独立报告](reports/V273-verify.md#L106)。

07:35 UTC · 0.6.0 [V272](reports/V272-dev-bob.md#L375) 两项源码复核通过。单选也会运行未选中的状态查询，可能访问在用窗口，已在测试启动前暂停。留待独立进程环境一并检查；未实测问答，不影响 0.5.2。

2026-12-30 07:32 UTC · **0.5.2 已安排断网环境检查，未发布。** [V273](reports/V273-verify.md#L84) 执行材料 c9d4fe411 的 139 项清单已另存并核对，与本版 117 个产品文件一致。原验证人先查实际隔离范围并停止测试容器，本轮不启用模型。真实 PM、完整测试、安装与其余发布检查尚未完成。07:31 核对 npm latest 仍为 0.5.1，GitHub main 在 5ed9bb6c7，无本版标签。见[发布记录](reviews/release-0.5.2.md)。

2026-12-30 07:29 UTC · 0.6.0 [两处修订](milestones/0.6.0.md#项目问题由当前-pm-单独查证)已交原审阅人 [V272](tasks/V272-interaction-questions-verify.md) 独立核对。P599 467190e49、P600 85b16c629 合成只读版本 5eb20953a；独立的 301 件副本只用于现有 S25d 普通测试。核新旧题状态和同会话切换后继续接题，不以单元检查代替真实切换。P600 保留第 3 项和模型使用许可问题，未实测问答。0.5.2 发布准备继续，不使用该组合版本。

2026-12-30 07:20 UTC · **0.5.2 真实 PM 验证材料准备中，尚未发布。** [V273](reports/V273-verify.md#L72) 首批六份材料已另存核验，清单 117 个文件与本版候选 579ade5f5 相符。07:17 已交原验证人继续准备隔离环境的执行材料，尚未启动容器、模型或完整测试。见[发布记录](reviews/release-0.5.2.md)。

0.6.0 · [V272](reports/V272-dev-bob.md#L340) 审阅 375a82548 的本地收发未通过，合成版本与两个父提交关系已另存，证据清单 95191f92…。已将新题状态、同会话分支切换后接题、旧答回告前的适用性核对分别交还 [P599](tasks/P599-interaction-launch.md) 和 [P600](tasks/P600-interaction-questions.md)。07:21 核对答复送出在交互端、实际查证须由 PM 完成；前两项先修，第三项保留未解决，待 PM 核对入口。[发给模型查证](milestones/0.6.0.md#项目问题由当前-pm-单独查证)仍待用户决定，不涉及现用项目、0.5.2 或正式发布。

2026-12-30 07:12 UTC · **0.5.2 范围核对完成，真实 PM 验证准备中。** [V273](reports/V273-verify.md#L54) 7b132154e 已保留原文并纠正两份报告的引用，发布范围不变。未开始发布测试，尚未发布。

0.6.0 · P599 556ade02f 交启动与诊断修订，P600 8fc118578 只交本地接收和补答接口。[V272](tasks/V272-interaction-questions-verify.md) 从 3380523f8 继续，在独立副本 375a82548 审本地收发。按[许可调查](reports/V272-dev-bob.md#L324)，选定模型、同意交互窗口发送不等于允许 PM 另发项目资料。[问答](milestones/0.6.0.md#项目问题由当前-pm-单独查证)待定使用时如何取得许可，未接入实际查证，未发送模型请求。P599 留审，P600 只暂停缺少许可的部分，不影响 0.5.2。

2026-12-30 07:04 UTC · **0.5.2 候选版本已交独立审查，未发布。** [P604](tasks/P604-prepare-052-candidate.md) 版本提交 acfee9642，仅八个版本文件，报告另交 579ade5f5。[V273](tasks/V273-release-052-candidate.md) 07:05 独立核对版本号与交付说明一致，正在准备一次性真实 PM 验证，尚未实测。复审报告一处引用误称为产品提交，已要求追加勘误。[发布记录](reviews/release-0.5.2.md) 保留版本起点与已知问题；没有打标签或发布 npm。

0.6.0 · [P603](reviews/add-interaction-agent-proposal.md) 已合入 b770972db，两人复核合入原文通过，任务关闭。[P599](tasks/P599-interaction-launch.md) 和 [P600](tasks/P600-interaction-questions.md) 并行恢复，接线首笔分别 1a096295d、4b83efff2。现有许可是否覆盖 PM 另行查证交 [V272](tasks/V272-interaction-questions-verify.md) 独立核对，未确认不发。V271 在 340b506ac 留审，分支、模型、会话交接和已验范围均保留，0.6.0 改后验收未完成。未将旧版试验或连接状态当成实际问答通过。

2026-12-30 06:47 UTC · [P603 方案审查](reviews/add-interaction-agent-proposal.md) 接受 d6960d081。[V272](reports/V272-dev-bob.md#L279) 已核 D339 问答及原启动兼容方案；[V271](reports/V271-verify.md#L163) 已确认 D340 反例修订，不再建议在其他窗口照抄原项目命令。只合入方案和记录，合入后由两位原审阅人分别核原文。P604 从 0.5.2 独立起点准备，不等 0.6.0 实施或实测。

2026-12-30 06:44 UTC · **0.5.2 仍未发布。** 06:39 核 npm latest 与 GitHub main 均为 0.5.1。PM 建立版本分支后漏排发布检查，已在 [发布记录](reviews/release-0.5.2.md) 补正。从 c7caef7a9 单独建 [P604](tasks/P604-prepare-052-candidate.md) 任务分支，准备八份版本文件，待派；本版不取后续 dev，未启动发布检查或授权正式发布。

0.6.0 · [V272](reports/V272-dev-bob.md#L279) 通过 D339 问答方案复审，原命令比较保留。[V271](reports/V271-verify.md#L149) 指出换窗重放原命令可能覆盖原项目进程记录，原作者以 d6960d081 交修订稿，已请原审阅人仅核 D340 该处。未实施这两项修订。

2026-12-30 06:35 UTC · [P603](tasks/P603-independent-pm-questions.md) 9adf73ada 仅修订方案。PM 核四次提交、六件方案和作者报告，已把同一版本分给两位原审阅人：[V272](tasks/V272-interaction-questions-verify.md) 复审 D339 单题查证、沿用原启动命令与单项规格校验；[V271](tasks/V271-interaction-launch-verify.md) 只复审 D340 启动诊断。两项独立进行。复审及 PM 接受前不恢复相关实施，未启动真实问答。

06:36 UTC · 上次清理预览超时后，第二次预览拒绝两个临时目录，未执行删除。另核两者的占用查询各有 5 条文件系统警告，结果不完整。原 B 的 11 份原件已复核；三个仅用于联合检查的提交另存为 P600/494a6033/V272-B-source 增量备份，清单 2ddef85a…，需保留四个前置提交。两个审阅人仍需读取 494a60338 对象；保留待用和未能证明空闲的副本。

2026-12-30 06:25 UTC · [P603](tasks/P603-independent-pm-questions.md) 已于 06:23 从 a4d77fb16 交原作者修订两项，未实施。[V272](reports/V272-dev-bob.md#L242) dc6981846 的 B 测试记录已收：补答等 14 条通过，普通启动命令比较失败，结果不变。PM 核存 11 份原件，见 P600/494a6033/V272-B，清单 06e0c805…；未验真实问答。报告所说临时团队未指向在用项目，指 6、9、641 行的实际目标；第 10 行另列历史测试的锁记录，包含主检出路径，不能说整份日志无此路径。仅本次测试临时目录清理预览超时，未执行删除。

2026-12-30 06:21 UTC · [D339、D340](DECISIONS.md) 分别确认改选 A 以及启动诊断新范围。当前 PM 用自己的模型逐题核实最新项目记录，内部问答不进入日常对话；诊断不保存混有历史对话的画面。[P603](tasks/P603-independent-pm-questions.md) 修订原方案，待独立复审后再恢复 P599、P600。0.5.2 未变。

[V272](tasks/V272-interaction-questions-verify.md) 06:13–06:19 对原 B 组合 494a60338 仅运行一次 12b-pi，原始日志:565,923–944：消息组 176 项通过，连同附带检查共 858 通过、1 失败、8 跳过，退出 1。普通 PM 启动多了问答扩展参数，与原有逐字相同要求冲突，见[审查](reviews/add-interaction-agent-proposal.md)。原件待核收，不重跑 B，不据此验收 A。

2026-12-30 06:12 UTC · [V272](reports/V272-dev-bob.md#L216) 3a01f73dd 复核确认两处源码修订成立。PM 准备的工作目录与在用项目共用 Git 目录，12b-pi 附带的 12b 会读取真实收件箱和状态，执行前停下，测试未读取、未运行。已换用同一提交 494a60338 的[独立仓库](tasks/V272-interaction-questions-verify.md)，4667 个跟踪文件，无远端、共享对象或在用团队资料，原人仅接续这一次检查；未验真实问答。启动诊断仅解释现状，未获改动授权。

2026-12-30 06:06 UTC · [P600](tasks/P600-interaction-questions.md) 两处修订已交 780ec0f95，产品 3b3c136fe，原用例 123fb3237。结合旧候选组成 494a60338，仅上述三件与开发报告有变化。已交[原审阅人](tasks/V272-interaction-questions-verify.md)独立复核相似文件名和先读错后读对两项，并在满足条件后首次运行 12b-pi。未合入产品、未启动真实问答，诊断范围待定。

2026-12-30 06:01 UTC · [V272 复核](reports/V272-dev-bob.md#L181) eac065296 发现两处中断补答问题：只读 plan.md 也可能把未读的 release-plan.md 当作依据；先读失败再读成功，即使结论已经确认也无法补答。已交[P600 原作者](tasks/P600-interaction-questions.md)定点修正。12b-pi 未启动，真实问答未验。按题查看原问题已核代码，不当作实际收到。保留另一种待实测情况：允许补发后、送达前用户改变决定，旧答不得说成当前结果。启动诊断仍待决定。

2026-12-30 05:55 UTC · [P600](tasks/P600-interaction-questions.md) 1ecfb6a72 修订已交。PM 在 1f92519af 上组合 P599 528bf0027 与该版，25 + 4 件均与对应原文一致，仅供[原非作者复核](tasks/V272-interaction-questions-verify.md)。已交独立副本 4cd0b2c91，先核原会话和补答，再按条件执行原 12b-pi 一次。产品未合入、真实问答未验；启动诊断范围仍待定。

2026-12-30 05:48 UTC · [V271 只读复核](reports/V271-verify.md#L133) ca9996f29 已交，影响自定义命令退出保存和启动失败时取窗口内容。旧规定要求保留窗口末尾原文，可能混有内部问答；[建议](reviews/add-interaction-agent-proposal.md#L99)只保留能确认来源的启动报错。改变既有排障信息须用户决定，未改通用诊断，未实证发生泄露。[P600](tasks/P600-interaction-questions.md) 不等此项：51d225d31、f9e098ab9 已交中断补答和重开后回告检查，正在调整原用例，尚未独立验收。

2026-12-30 05:43 UTC · [P600](tasks/P600-interaction-questions.md) 首笔 cf096ddef 已交当前 PM 在原对话接题和按题查询，须核新会话未交接时是否会读到旧问题。补答继续。P599 只读报告 528bf0027:175–193 澄清：正常内置 Pi 退出不走自定义命令的自动抓屏；启动失败时可能另抓已显示的历史消息。此为代码路径，没有实际泄露证据。[V271](tasks/V271-interaction-launch-verify.md) 并行核适用范围，不改通用诊断，不重跑已过测试。

2026-12-30 05:41 UTC · P602 已关闭。[问答修订](reviews/add-interaction-agent-proposal.md#L84) 242e36766 合入 dev，原非作者确认五件方案与两份报告原样合入。[P600](tasks/P600-interaction-questions.md) 从 52c0e32be 恢复原对话接题、核实和中断补答；[P599](tasks/P599-interaction-launch.md) 从 3068272d8 并行核实如何把启动故障输出和对话内容分开，只查范围。V272 待修订版代码，尚未实测或开放交办。发布分支不变。

2026-12-30 05:36 UTC · [P602 问答修订](reviews/add-interaction-agent-proposal.md) 68a451539 经[独立复审](reports/V272-dev-bob.md#L157) c97987375 和 PM 核对后接受。按 D338 采用 B，未采用独立查证。待原审阅人核合入原文，原开发人员接续问答与必要的启动端配合；中断补答、误发及诊断仍待处理，未实测、未开放交办。

2026-12-30 05:31 UTC · [P602](tasks/P602-current-pm-questions.md) 已交 68a451539。PM 核对相对 afaf91f50 只改 5 份方案文件和报告；[V272](tasks/V272-interaction-questions-verify.md) 原审阅人已获独立副本，复核当前 PM 对话中的新决定、可分享范围及中断后如何补答。只审方案，未恢复 P600 实施，未实测或开通交办。

2026-12-30 05:20 UTC · [D338](DECISIONS.md) 用户已选 B：交互 Agent 的项目问题由当前 PM 在原对话回答，兼顾尚未写入项目记录的最新决定。[P602](tasks/P602-current-pm-questions.md) 只修订问答部分，随后交原审阅人。P600、V272 等待修订与复审，不再等待用户选择；必要问答进入原对话不等于准许外传。已通过的配置与启动检查不重跑，真实问答和交办未开。

2026-12-29 20:52 UTC · [P601 调查](reviews/P601.md)与 [V272 第四轮复核](reports/V272-dev-bob.md#L140)确认单题处理接口存在，不等于普通 PM 会话实收，也不会自动看到只在该会话说过的新决定。待定：项目事实问题由当前 PM 单独查证，还是仍由普通对话接题。两者均不扩大原有授权。P600、V272 暂停，真实问答与交办未开；配置和启动已过部分不重跑。不改 0.5.2。

2026-12-29 20:46 UTC · [P601](tasks/P601-interaction-question-recovery.md) 报告 f470ec165 建议由现有 PM 按单题查证，取代把内部问题插入普通对话的做法。PM 对照 Pi 1.12.0 的 agent-loop.js:48–62,184–189、sdk.js:216–276 与 model-runtime.js:543–571：接口存在，但直接使用不自动带上普通会话的发送前检查。已交 [V272](tasks/V272-interaction-questions-verify.md) 独立核对实收、许可、费用及中断后哪些结果可用。未作架构决定，不改代码，不运行模型，P600 仍暂停。

2026-12-29 20:38 UTC · [启动独立检查](reports/V271-verify.md#L110) 6d265ddd6，a792a00fa 使用记录参数的替身，启动项 266/0，沿用配置 98/0。PM 对照 routing.log:1016–1038,1208–1222,1524–1527、argv-jsonl:4–5,8,16–17 及两份中断文件；P599/a792a00f/V271-A-start 已核收，清单 4+9 件一致。真实 Pi、模型发送及问答未验。[问答第三轮](reports/V272-dev-bob.md#L117) ad56183e7 仅从源码确认明确未发可续、查状态不触发新调查。内部往来可能被普通会话再次使用，且缺必要原题核对与补答办法。交[原方案作者](tasks/P601-interaction-question-recovery.md)只调查可行性，不扩大权限、不接通真实问答，不改 0.5.2。

2026-12-29 20:32 UTC · 两个原验证人分别收到 [V271 启动](tasks/V271-interaction-launch-verify.md)和 [V272 问答](tasks/V272-interaction-questions-verify.md)续办。P599 3068272d8 与 P600 52c0e32be 合成独立核验版 a792a00fa，相对 3842e8ed4 各四件，逐份与原作者相同。入口仅补核两种首次中断和未跑的启动项；问答只读核对明确未发、结果未知、先核记录不重复调查。P600 仍受阻：普通对话可能再次带上内部答复，且查证后未保存答复时缺少单独核原题和补答的方式。依据 5f3520033 的 P599 报告:144–157、52c0e32be 的 P600 报告:103–127，非实测外传结论。暂不接通真实问答或交办，未改发布分支。

2026-12-29 20:26 UTC · [V271 独立报告](reports/V271-verify.md#L83) 8c634118c 对上以下原件。配置分项收存，不重跑；首次失败且从未保存过历史也可能误报项目不符，和首条答复只写一半同交 P599。问答明确未发初修 041782ab4，尚待独立核实，原件核对与内部答复分析续办。

2026-12-29 20:25 UTC · V271 配置分项 3842e8ed4 退出 0，config.log:119 外层 98/0/0；:99–110 为故意破坏 JSON 输出和还原对照，内层跳过嵌套重复测试。PM 核原件并收存 P599/3842e8ed/V271-A-config，清单 SHA-256 a1ccd9b3f5f52e9411cd78ea87b234c42ff0b7f583cc9f2269bdc3a792f4ec4c。启动分项未跑：新开时完整写入问题但首条答复只写半行仍可能挡住完好的旧对话，已交 [P599](tasks/P599-interaction-launch.md) 修正。长对话整理前取消路径仅作源码核对，未核实请求。

2026-12-29 20:23 UTC · [V272 复核](reports/V272-dev-bob.md#L66)退回 de81929ed。核对原始提交及 Pi 1.12.0 消息保存流程：通知不再带正文，但内部答复参数与查证结果可随普通请求再次进入模型，尚无实际外发或私人内容泄露的实测结论。[P599](tasks/P599-interaction-launch.md) 仅追加这项分析，不改启动交付；[P600](tasks/P600-interaction-questions.md) 修明确未发仍被记成结果不明、接手不能先核原件两处。V271 继续原版本，暂不做真实问答或交办。

2026-12-29 20:21 UTC · [独立对话入口](tasks/P599-interaction-launch.md) 已补首写中断 1c84d473c、自动整理许可 06a698fe9 和原用例 9fdc0326d，含报告 e9e3518f3。在问答审阅副本之外另备 3842e8ed4，确认仅增量 5 件、两端均为作者原文。[V271](tasks/V271-interaction-launch-verify.md) 先核这两处再用记录参数的测试程序检查配置和启动；V272 继续原副本，不重复审。实际服务发送、真实问答、原窗口显示均未验，不改发布分支。

2026-12-29 20:15 UTC · [项目问答修订](tasks/P600-interaction-questions.md) 3b4e0ab2e 与 [单条内部答复识别](tasks/P599-interaction-launch.md) e7d23c2e0 已齐；按 D332 修正语法检查方式，原版与改版均通过，只证明语法。PM 以 427646d2a 为底另备两端合成副本 de81929ed，29 件逐份与两方提交相同。[V272](tasks/V272-interaction-questions-verify.md) 在副本独立续审，和下列两处启动修正并行。未合入产品，未做实际问答，未开放交办。

2026-12-29 20:11 UTC · [V271 续审](reports/V271-verify.md#L55)核 72bdfc528，原五项常见情况均有修正，仍退两处：首次写入中断可挡住原来完整的对话；Pi 自动整理长对话可在普通请求复核前另发摘要请求。PM 复读 Pi 1.12.0 会话写入和整理顺序，未观察实际外发。按 [P599 20:11](tasks/P599-interaction-launch.md) 只补两处；项目问答并行，不重复首轮检查。

2026-12-29 20:07 UTC · [P599](tasks/P599-interaction-launch.md) 4c6dfdb5f 和 [P600](tasks/P600-interaction-questions.md) 09a82a193 分交原窗补查，未连测。V272 F6 对照 Pi 1.12.0 的事件次序和现有关键回复处理：两名原作者仅接当条定向问答识别，不能影响同一次对话前后的普通回复；若无法区分则不交出问答正文。实际隔离、正常保存和重开仍待非作者验证。

2026-12-29 20:03 UTC · P599 启动修订 72bdfc528 已交原验证人[只读续审](tasks/V271-interaction-launch-verify.md)，相对首版改 11 件。P600 已交目录及来源首笔 e320b3e82，两名作者分别处理原窗补查与答复记录。问答能否与普通关键回复可靠区分仍待核，不更改普通发布规则。未跑真实问答，未开放交办。

2026-12-29 19:59 UTC · [项目问答首轮审阅](reports/V272-dev-bob.md)退修 9d2fe5ab2：开始处理不能证明可找回或已显示；重开有重复提问风险，目录、来源及隐私还需修正。PM 对照 Pi 1.12.0 的消息保存顺序与历史界面，未运行或证明实际漏收、泄露。按[问答任务](tasks/P600-interaction-questions.md)分工，启动侧以 bfcd6dcfb 为接口对照，五项已有修订，原人复核另办。两端暂不合成验收。

2026-12-29 19:51 UTC · [V272](tasks/V272-interaction-questions-verify.md) 已独立启动。P599 在任务分支提交问答工具加载、续聊、模型名和预览取消四处修订（be0faa95a、e121c6426、9cefc9fb8、ad02b517d），1.1 已撤勾，非验收通过。帮助及设置测试的交接见 [P599 19:18](tasks/P599-interaction-launch.md)，原用例已调整，未运行 claims、promises。

2026-12-29 19:48 UTC · [项目问答首轮审阅](tasks/V272-interaction-questions-verify.md)已备独立检出，先按 9d2fe5ab2 核查，不等启动修订。交互端本次身份沿用原约定，可续历史由启动方另核。授权范围按 D336，不将 Pi 服务名当成最终网络地址的证明。实际去向与问答效果未验。

2026-12-29 19:46 UTC · [首轮代码审阅](reports/V271-verify.md)未通过，2e71b1821 不进实测。按[原任务](tasks/P599-interaction-launch.md)退回五处，另核三组风险，设置保存沿用 config set，不新增写入入口。原验证人等修订版。[问答收发](tasks/P600-interaction-questions.md) 9d2fe5ab2 可先单审，实际连通、实收和交办均未验。

2026-12-29 19:40 UTC · [项目问答](tasks/P600-interaction-questions.md) 已提交首笔收发记录 9d1646222，未完成两端扩展。按交接让[启动作者](tasks/P599-interaction-launch.md)接连接状态及权限复核，[独立审阅](tasks/V271-interaction-launch-verify.md)仍以 2e71b1821 为准。未验证实际问答，不开放交办。

2026-12-29 19:32 UTC · 交互入口 [P599](tasks/P599-interaction-launch.md) 已交 2e71b1821；作者用替代程序检查配置与启动参数，尚无真实会话结论。已备独立副本，安排 [V271](tasks/V271-interaction-launch-verify.md) 先核启动与选模，同时 [P600](tasks/P600-interaction-questions.md) 从 dev 单独开发项目问答。尚未接通，不可交办；不进 release/0.5.2。

2026-12-29 19:25 UTC · [规划保存指引](reviews/V270.md)在 b00b04843 通过合入复核。手册和模板的交接工作完成，清单 3.1 的证据齐，转正式规格另办。P599 可接首用与日常入口说明，不等发布。

2026-12-29 19:21 UTC · [规划保存指引](reviews/V270.md)已合入并同步 dev 的 b00b04843，原验证者核合入版本。未改 release/0.5.2，不涉及在用配置或程序重启。

2026-12-29 19:18 UTC · [V270 候选通过](reviews/V270.md)，规划保存指引 66159332a 可合入开发分支，待原验证人核合入版。P599 由同一作者接命令帮助与独立设置对照，未接通实际问答。

2026-12-29 19:14 UTC · [V270](tasks/V270-preserve-plans-verify.md)复核 66159332a：仅工作流 J 两处文字和报告更新。交互入口已交首版连接资料 b755c78db，还未证明可正常连接。

2026-12-29 19:12 UTC · [规划保存](tasks/P595-preserve-plans-apply.md)按 V270 首轮 78e6da78f:35–41 仅退回一段：应能查明批准的是哪一稿、哪些内容，以及改意依据。其余场景沿用独立阅读结果，尚未合入。P599 已提交 `11ec0075d`，区分设置缺项与读取失败，未验收。

2026-12-29 19:11 UTC · [现行决定调查](reviews/P597.md)完成，错误仍未修复，不重跑。独立对话首笔设置提交 `35472671a` 在开发分支以外，尚未验收。PM 请原作者核对重建设置时读取失败能否被误认为没有保存模型。

2026-12-29 19:05 UTC · [0.5.2 开发验收](reviews/V253.md)及[交互方案复核](reviews/V269.md)已结束。原审阅人核对方案合入版 12 件无差异。[独立对话入口](tasks/P599-interaction-launch.md)先做不共用的设置和启动；[规划保存](tasks/V270-preserve-plans-verify.md)候选 7d3b9ac38 待独立核对；[现行决定调查](tasks/P597-current-decision-explore.md)只看已有记录。互不等待，不改版本分支。

2026-12-29 18:55 UTC · [交互方案](reviews/add-interaction-agent-proposal.md)及两份审阅报告已合入 `dev`（fa6853eb9），与独立复核版本一致，不在 0.5.2 版本分支。[P595](tasks/P595-preserve-plans-apply.md) 已交接五处操作指引，原任务恢复。

2026-12-29 18:51 UTC · [发布记录](reviews/release-0.5.2.md)：已从 c7caef7a9 建立本地 `release/0.5.2`，不推送该分支，`dev` 继续后续开发。未发布。

2026-12-29 18:50 UTC · [0.5.2](reviews/V253.md) 原验证人员复核 c7caef7a9 通过，保留未通过与未验记录。按 D330 以该提交为发布准备起点。[0.6.0](reviews/add-interaction-agent-proposal.md) 暂停先后已澄清，提案复核与 PM 审查通过，待纳入开发分支后分步实施。

2026-12-29 18:48 UTC · [0.5.2](reviews/V253.md) 记忆插件相关改动按 D335 合入并同步 `dev`（c7caef7a9），原验证者独立复核合入版本。暂未建立版本分支，未发布。

2026-12-29 18:45 UTC · [0.6.0](reviews/add-interaction-agent-proposal.md) 第四项补充已交，V269 仅复核暂停登记和交出工作的先后。未实施。

2026-12-29 18:43 UTC · [0.5.2](reviews/V253.md) 组合版本 3330025e8 独立复核通过，按 D335 准备合入，非发布。[0.6.0](reviews/add-interaction-agent-proposal.md) 复核确认前三项，只退修第四项中获准后、实际交出前登记暂停的顺序。

2026-12-29 18:39 UTC · [V253 文件计数更正](reviews/V253.md)：PM 重复计算进度清单，实际 24 个文件，逐项相符。复核曾在执行检查前停止，现按原版本继续；未更改候选。V269 已启动。

2026-12-29 18:35 UTC · [0.5.2](milestones/0.5.2.md) 清单冲突已由原作者处理。3330025e8 的产品和测试与 301fe4080 一致，交原 [V253](tasks/V253-recommend-magic-context-verify.md) 独立复核，不重跑模型。原开发审查移到 [P576-static](reviews/P576-static.md)。[0.6.0](milestones/0.6.0.md) 由原审阅人另核用户选择后的改动。

2026-12-29 18:32 UTC · [V253](reviews/V253.md) 3c478852d 确认 301fe4080 的保留项均有证据，无须重复测试。P598 范围修订 4a3deeb55、报告 f815f99e2。组合预查只有进度清单相邻两行冲突，交 P598 原作者在本人分支处理后独立核验，不改产品，不直接合入。

2026-12-29 18:29 UTC · [P596](tasks/P596-interaction-agent-proposal.md) 按 ABAA 修订完成 1b3a01053，报告 eaee70346。独立检出已备，原审阅者完成 P598 后按 [V269](tasks/V269-interaction-agent-decisions.md) 核本轮变化，不重复前两轮。未实施。

2026-12-29 18:25 UTC · [0.6.0](milestones/0.6.0.md#已确认的四项使用方式) 已确认 ABAA，按 [D336](DECISIONS.md) 由 [P596](tasks/P596-interaction-agent-proposal.md) 修订。首次使用单独选模型，普通交办无法区分新旧时在原入口专门发送。待非作者核增量后审定，未实施。

2026-12-29 18:22 UTC · [D335](DECISIONS.md) 选择 A。[0.5.2](milestones/0.5.2.md) 以 301fe4080 为产品候选，V253 原验证者核已有证据，[P598](tasks/P598-memory-delivery-scope.md) 只调整待定稿范围。两次答错单列 [P597](tasks/P597-current-decision-explore.md)，不重测、不改判。P595 等合入复核后的五处交接。V268 报告 4a55200d7 与原会话定位已保留，释放审阅人员。

2026-12-29 10:26 UTC · [0.6.0 提案复审](reviews/add-interaction-agent-proposal.md) 4a55200d7：修订 47bd33246 已补齐四项。待用户决定[首次打开、模型、交办方式及暂停时点](milestones/0.6.0.md#待定的四项使用方式)，PM 再定稿；未实施、未实测。

2026-12-29 10:20 UTC · [交互提案](reviews/add-interaction-agent-proposal.md) 修订 47bd33246 交原审阅者[按四项复核](tasks/V268-interaction-agent-review.md)。只审方案；[0.5.2](milestones/0.5.2.md) 仍保留两版现行决定回答失败，不重复实测。

2026-12-29 10:14 UTC · [交互方案首次审阅](reviews/add-interaction-agent-proposal.md) 未通过。P596 按 V268 336a9752d 的四项意见修订：草稿与新授权、未建任务时叫停、已放行未开始、失联及重开。原人复审，不进入实施。

2026-12-29 10:03 UTC · [交互方案](tasks/P596-interaction-agent-proposal.md) fd0be3374 已交，已为 [独立审阅](tasks/V268-interaction-agent-review.md) 准备固定副本，不是实施授权。[记忆插件补测](reviews/V253.md) 新版仍引用旧决定，暂不合入，不重复调提示和实测。P595 只等共用文件交接；其余开发不等此项。

2026-12-29 09:55 UTC · [V253](reviews/V253.md) 新版模型通道检查通过，交回原验证者只补一次提问后核实新决定的场景。P596 已提交 5 份规格草稿 6cde7fda2，仍在起草方案，未审定。

2026-12-29 09:52 UTC · [独立交互 Agent 方案](tasks/P596-interaction-agent-proposal.md) 由原调查者起草，首笔 ca2ae334d 仅为范围草稿。V253 对 d8a94055b 的静态复核和断网检查通过，下一步仅检查模型通道，不推理。[记录](reviews/V253.md)

2026-12-29 09:45 UTC · P576 只改两处答复指引，候选 d8a94055b 交 V253 原验证者独立审查，通过后只准备原场景及新实例断网检查。旧版行为失败仍保留，新版未实测。

2026-12-29 09:41 UTC · [P594 调查](reviews/P594.md) 核收，下一步 [P596 提案](tasks/P596-interaction-agent-proposal.md)。P595 模板在独立分支，未合入。原报告把未做的比较和未发生的检查写成通过，本轮不采纳；[更正](reviews/P595-partial.md)已核，等五处共用文字交接后再由非作者独立核实。

2026-12-29 09:39 UTC · [实测复核](reviews/V253.md) 两处查证指引都已送达，测试 PM 仍引用旧决定。[P576](tasks/P576-recommend-magic-context-apply.md) 退回原作者，只修现行决定的答复指引。V253 等新候选，不重跑旧版。交互调查与规划工作不等验收。

2026-12-29 09:37 UTC · [V253](reviews/V253.md) 装有插件时，测试 PM 没有重新查证，答了旧决定。P576 暂不合入，原验证人员核对原因，不重复实测。P594 继续调查；P595 无方案时不要求写方案的修订已提交 89a84c6a7，先更正报告中的行号对照，五处共用文字仍待交接。

2026-12-29 09:32 UTC · P595 模板首笔 aababe325 已删除重复任务表；要求修正无方案时仍需写方案的表述。V253 新实例 09:30:46 UTC 已开始实测，不重做此前项目。

2026-12-29 09:30 UTC · [独立交互 Agent 调查](tasks/P594-interaction-agent-explore.md) 和 [规划保存实施](tasks/P595-preserve-plans-apply.md) 已从 262b8f170 分别启动。先改独立模板，五处共用文字待交接。[记忆插件补测](reviews/V253.md) 的隔离与模型通道检查通过，只安排尚未完成的查证场景。

2026-12-29 09:21 UTC · [D332、D333](DECISIONS.md) 常规补测默认放行。V253 只补验是否主动核实并采用新决定，保留原失败。独立交互 Agent 和完整保存项目规划并行推进，下一版产品改动先留任务分支。

2026-12-29 07:31 UTC · [V253](reviews/V253.md) 唯一一次 D331 实测在测试 PM 启动前停止。环境诊断期间已出现插件数据库，与验收程序要求不符。没有模型请求，未验证查证和采用新决定；未重试，等确认是否只补这项。P576 未合入，不影响无关开发。

2026-12-29 07:04 UTC · [D331](DECISIONS.md) 只补验已知旧决定时能否主动重读并采用最新决定，原验证人准备材料。历史检索仍未验，不作本版交付前提。按 D330，独立验收不冻结其他功能开发。

2026-12-29 06:20 UTC · [V253](reviews/V253.md) 无插件接手、交付和两条通知实收均已核实，一条自动通知未读全，未发现遗漏。带插件的历史检索无法按原要求准备样本，未启动。P576 尚未合入，不影响无依赖的开发。

2026-12-29 · 普通任务已合入并复核。按 D329 恢复[记忆插件两项实测](reviews/V253.md)，在无插件接手时核收件，不单独重复通知测试。[0.5.2](milestones/0.5.2.md) 尚未选定发布提交，独立的后续工作不等发版。

2026-12-26 · [0.5.2](milestones/0.5.2.md) 验收中。Pi 说明和容器验收指引已合入，普通任务端到端待验，记忆插件验收仍有未完成项。D326 单列[长期规划](VISION.md)与版本记录复核，之后再审通用指引；不启动 0.6.0 实施。

2026-12-23 · [0.5.2 计划](ROADMAP.md) 按 D318 推进。整包安装、未读消息与首次启动修复已合入 dev；普通任务流程、容器化验收与清理指引进入实施，Pi 专项验收失败另修。Magic Context 的两项真实验收仍暂停。未发布。

2026-12-18 · [0.5.1 已发布](reviews/release-0.5.1.md)。GitHub main 与 v0.5.1 一致，npm latest 已确认，正式包与实装包逐字节一致。

见 [ROADMAP.md](ROADMAP.md)。创建于 2026-09-14。

## 阻塞与风险

| # | 事项 | 影响 | 处理 |
|---|---|---|---|
| [V253](reviews/V253.md) | 原测试无法排除历史原文已在对话中 | 不能声称当前版本已证明主动检索 | D331 单列未验；不再阻止交付 |
| [P597](reviews/P597.md) | 两次提问均未重新读取已更新的项目决定 | 可能将旧决定当作现行答复 | D335 单列调查已完；未修复，不随 0.5.2 定稿 |
| P332 | A legitimate long gate run must not make waiters fail: waiter patience follows the holder heartbeat (propose) | dev3 | - | P326 | done |
