# P544 · 普通安装与维护测试分离

agent: dev · status: DELIVERED（修订方案，待独立复审）

branch: `task/P544-separate-maintenance-tests-proposal` · PR/MR: -

**建议普通 npm 包只保留项目日常运行和可证明属于本项目的目录清理；维护套件和机器范围的 tmux 清理留在同版本源码。** 直接依赖旧包维护文件的项目可能失效，兼容取舍未获用户授权。项目自身测试仍按原命令在独立检出运行。原稿 `0b0acf25` 的独立审阅是方案 FAIL，修订 `0748e6c5` 补齐首轮四点；`84303376` 二轮复审剩一处打包反例表述，本次定点修订后回交复审，不是实施或验收结果。

## V226 退回事项逐项对应

审阅依据：`git show cc094972:docs/team/reports/V226-verify.md`；方案位于 `openspec/changes/separate-maintenance-tests/`。

| V226 | 修订与取证路径 |
|---|---|
| 1. 调用方仓库、设置、记录、临时根和真实提示 | `design.md` §2、`verification` 的 Cleanup context、`tasks.md` 3.2：CLI 先认工作树再载配置（`team_identity_resolve`、`team_find_config`、`team_load_config`）；旧清理先算 `BASE`、从脚本目录找仓库，现有公共默认根也从库位置推导。方案统一从调用项目取实际配置及主工作树，按 `TMPDIR` → `TEAM_TMP_ROOT` → 默认的既有规则求得地址，用 `TEAM_DOCS_ABS` 定位实际验收记录。核真实派单、doctor、两条旧默认根指令和工作树提示；同一空格前缀用自定义和默认两个私有项目跑打印命令，不手补路径。 |
| 2. 归属不清不动，分开 tmux 权限 | `design.md` §2、`verification` 的 Sweep ownership 和 Machine-wide tmux 两段、任务 3.2/3.4：旧 `teamsmith-*` 缺标记/台账仍可能进入清扫，旧 `review-*` 能靠同名记录或结构认领。修订要求准确路径与仓库的正证，不用前缀、项目名或同名记录作授权；未知和外仓逐项说明、保持原样，不拦另一个合格目录。占用证据确实不可用时仍验退出 3 且零删除，不借产品内测试开关。显式 tmux 旧选项会删 socket 或给孤儿 server 发信号，却不证明项目归属；建议普通包在任何动作前拒绝并指向同版本源码。保留源码显式入口、默认不动的原检查，待用户接受此兼容取舍。 |
| 3. 一个实包、一次正常安装，两种缺入口的反例 | `init-skill` 原 npm 条款改以使用中的实际 tarball 取清单，保留 wrapper 和不带账本场景；任务 2.1、3.1–3.4 把原 pack 与 flip 共用一次正常包和前缀。用 V222 记录的 `package-files.txt` 作包含维护套件的反例，缺 `bin/team.mjs`、缺清理入口各自验证；P546 角色文件和既有需真坏包的场景不得代删。§40 首先只跑一次，之后只补它未覆盖的受影响反例。 |
| 4. 从包里能找到说明，两种性能用法 | `design.md` §3、`verification` 的 discoverability 条款、任务 1.3/3.4：保留随包日常 Skill 和 `references/protocol.md` 及生成说明可直接使用的命令，源码 CONTRIBUTING 补充两种读数；不靠包内不存在的相对链接。`perf --container` 是固定镜像参考环境，`--host` 是非参考运行，两者都不是正确性判定。原帮助检查可复用参数、退出和六处未变证据，不新增性能实测；不借本单修 `panel` 的旧阈值措辞或减少其覆盖。 |

**兼容性待裁定。** P543、V222 证明旧包有这些文件、本仓维护确实用源码测试，旧安装说明也曾暴露文件路径；没有外部项目使用数量或 tmux 实际使用的证据。推荐发布说明告知旧路径风险，发现引用的项目用同版本源码处理维护运行或暂留旧安装；若用户不接受停供旧路径，则先只解除普通运行依赖，延后排除维护文件。另建议 tmux 只在源码保留显式选项，比给普通包增设机器清理权限或删除全部源码能力改动更小。方案和任务已注明两条都不视为批准。实现以 P545、P546 实际合入版本为准，记录 SHA，先解除普通运行依赖再收小包；旧成果只按已验证范围复用。

## 二轮定点修订

`5f3b1eda:docs/team/reports/V226-verify.md` 只退回 `init-skill` 这一个判据。现已按 `tests/install-shape.sh:1661–1665` 分清：⑤a 只去掉 `package.json` 的 `files` 中 `bin/` 时，由声明检查拒绝，npm 仍可能包含已声明的入口；⑤b 只有实际包或私有文件清单缺 `bin/team.mjs` 时，才由文件清单检查点名路径。保留缺清理入口的反例和原定的一份正常包、一次正常安装，不增跑。

`openspec/changes/split-guidance-by-role/specs/init-skill/spec.md:155` 有相同的反例表述错误。该变更本次不修改；合入后的规格对齐时，须保留四份 Skill 及缺新增角色入口时点名的反例，同时保留上述两种独立判据。

本次只跑单项 strict 和 `git diff --check 84303376`，均退出 0；strict 输出 `Change 'separate-maintenance-tests' is valid`，Git 无输出。未打包、安装、运行产品或测试，未使用共享锁。仅改本变更规格和本报告。

## 上一轮核对回执

```text
$ OPENSPEC_TELEMETRY=0 /usr/local/bin/node "$HOME/.bun/bin/openspec" validate separate-maintenance-tests --type change --strict --no-interactive
Change 'separate-maintenance-tests' is valid
$ git diff --check 0b0acf25 HEAD
$ git diff --check f7c2b0ab HEAD
```

以上退出 0，Git 无输出。D226 静态核对：修改的条款保留旧 21 个场景标题。既有长描述按标题后至首场景前的 Unicode 字符计：npm 入口 793→793（改实际包取证，不改主体）；清理入口 2,013→1,952（移出维护 lint）；清扫归属 1,872→2,336（限定可删对象、配置记录路径）；清理结果 813→820 和静态检查 1,761→1,768（自检入口名）。未改正式规格，也不据单项 strict 推断全仓通过。

Ledger ban、spec-refs：本轮未执行，按 PM 本轮限制只做静态差异和单项 strict；原轮实跑回执保留在 `0b0acf25:docs/team/reports/P544-dev.md`，不代表修订版重新跑过。未打包、安装、删除、发信号、运行产品或测试、使用共享锁或推送。未改其余项目与账本；无缺陷修复翻转实测。回交独立方案复审。
