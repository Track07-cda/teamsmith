#!/usr/bin/env bash
# checkout-shape-probe.sh — 产品面检出的形状与前提跳过：纯夹具（change: product-checkout-gate · verification#A gate that cannot judge says so）
#
# 由 smoke.sh 的 §36 驱动一次；自己的判断用 `ok:` / `bad:` 行 + 一行汇总报出（rc 非 0 = 有 bad）。
# 真实仓库只读：所有 scratch 树都建在 $TMPDIR 下的私有目录里；嵌套 smoke 用私有 TMPDIR、清掉继承身份、
# FAST、不排队（不起真进程、不碰调用者的 tmux / 项目）。退出一律清掉 scratch 树。
#
# 覆盖：
#   ① 形状判据：product-only / internal（六面全在）/ 混合（账本在、机器生成面与证据层不在）/ 空目录 /
#      类型不对 / 不可读 / 坏软链 / 缺产品面 / 混入一面；机器生成面的跳过边界（整棵不在才跳、面在位照判）
#   ② 继承身份（TEAM_ROOT / TEAM_MAIN_ROOT）与夹具自己造的账本（.pi/team/state）不改变分类
#   ③ 选段器 --check：产品面 → 6 条精确前提 SKIP + rc 0；混合形状 → 机器生成面的字面前提 SKIP + rc 0，
#      产品字面缺失照旧红（并有一个「字面判据恒跳过」的影子证明这条控制不是橡皮章）；混入一个内部面
#      → rc 1 点名；拼错的前提（openspec/changes/typo-planning-file.md）→ rc 1（不是前缀豁免）
#   ④ 产品面 scratch 树里跑 --select 18,19 → rc 0，11 条内部前提各自 SKIP、零红
#   ⑤ 内部部分树：删 SCOPE.md → --select 18 红并点名；删 opsx-apply.md → --select 19 红并点名（不许跳过）
#   P326：嵌套 run 29 → 24 —— 同一棵树、同一个状态的几条选段合成一次（hy 的 19/31/58、hyteeth 的
#      31/58、in2+证据层的 31/58、mix 的 18/19）；每条断言仍读自己那段的行，用例一条不删。
#   ⑤c 反向：机器生成面在位且十个相位文件齐全 → §19 的十条照旧判定（十个 ✓、零 SKIP）
#   ⑤d 空面不算缺席（P226）：机器生成面在位但是**空目录** → §19 的十条相位检查照旧判定并判红（§19 的
#      账本 ✓32 ✗10 SKIP0，不是 SKIP10）；同一棵树删掉这两个空面 → 回到 10 条 SKIP、绿（差别只在空目录）
#      （✓ 计数随 §19 的用例条数走：P404 加 4 条声明面翻转（16 → 20），P439 再加 12 条独立流程翻转
#      （20 → 32）；P451 没有改 §19。十条红与零 SKIP 仍由下面两条独立断言判定，不靠总数替代。）
#   ⑤b 混合形状（P222）：§19 的十条各自可见 SKIP 并点名；§31/§58 的豁免清单按「证据层缺席」跳过并点名，
#      而两份 lint 的判定照旧；产品文件里植入真问题（裸 tmux / pkill）照旧红并点名
#   ⑥ 覆盖守门：一条旧断言被换成前提跳过 → coverage-inventory.sh --compare 点名；还原后绿
#   ⑦ coverage-inventory.sh 自身的两向自检（合成清单：新增允许；丢标签/降计数/降通过数/丢段必红）
#   ⑨ §12k/§31 的内部依赖：产品面逐条跳过；内部树里 §12k 照旧执行；豁免清单文件**都在**时 §31 照旧
#      逐条核对（LEGACY 打印）——「都在」指**用例自己声明**的那一条：scratch 树显式剔除环境里的证据层
#      （P226），树的内容与本地账本归档有没有复原无关；牙齿一（植入裸 tmux 调用 → §31 判红并点名；前提：套件包装与
#      shim 共用分类器，且同目录另一个文件定义 tmux()）· 牙齿一的两个影子（一：把 lint 的归属规则改回「同目录互认」→ 牙齿一必须随之变红；
#      二：用 lint 自己的豁免机制把植入调用记绿 → 牙齿一必须失去牙）· 牙齿二（清单含产品路径 → 不享受
#      前提跳过）· 产品面正常时判**净** · 影子三（把生成面判据改成恒真 → 删掉的文件从红变跳过）
set -uo pipefail

SKILL_DIR="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REAL_ROOT="$(cd -P "$SKILL_DIR/../.." && pwd)"
SEL="$SKILL_DIR/tests/section-select.sh"
CINV="$SKILL_DIR/tests/coverage-inventory.sh"
# shellcheck source=tests/lib/checkout-shape.sh
. "$SKILL_DIR/tests/lib/checkout-shape.sh"
# P309：临时根走 product 的解析器（唯一实现），不自己写 ${TMPDIR:-/tmp}
. "$SKILL_DIR/tests/lib/tmp-root.sh"

T="$(team_tmp_root)/.teamsmith-p148-shape-probe.$$"
rm -rf "$T"; mkdir -p "$T"
trap '[ "${P148_SHAPE_KEEP:-0}" = "1" ] || rm -rf "$T"' EXIT

# 真实树指纹：所有夹具都只该动 scratch 树 —— 收尾时必须逐字节没变（P148 实测过穿软链写回真树的翻车，
# 这条守卫让同类事故当场红，而不是等 git status 才发现）。
real_fp() {
  ( cd "$REAL_ROOT" || return 0
    find skills/teamsmith/references skills/teamsmith/templates skills/teamsmith-init \
         skills/teamsmith/SKILL.md skills/teamsmith/scripts skills/teamsmith/extension \
         SCOPE.md AGENTS.md 2>/dev/null | sort | while IFS= read -r f; do
      [ -f "$f" ] || continue
      printf '%s ' "$f"; md5sum "$f" 2>/dev/null | cut -d' ' -f1
    done ) | md5sum | awk '{print $1}'
}
P_REAL_FP0="$(real_fp)"

P_OK=0; P_BAD=0; P_SKIP=0
pok()  { printf 'ok: %s\n' "$1"; P_OK=$((P_OK + 1)); }
pbad() { printf 'bad: %s\n' "$1"; P_BAD=$((P_BAD + 1)); }
# 控制项在这棵源树里不可执行（不是失败、不是通过）：打出来、计数、有人看得见。
pskip() { printf 'skip: %s\n' "$1"; P_SKIP=$((P_SKIP + 1)); }
peq()  { [ "$2" = "$3" ] && pok "$1" || pbad "$1（期望 [$3]，实际 [$2]）"; }
phas() { case "$2" in *"$3"*) pok "$1" ;; *) pbad "$1（[$2] 里找不到 [$3]）" ;; esac; }
pnot() { case "$2" in *"$3"*) pbad "$1（不该出现 [$3]）" ;; *) pok "$1" ;; esac; }

# ── scratch 树：产品面 +（可选）六个内部面 ───────────────────────────────────────────────
# **全真副本，不放软链**：夹具会 `cp -a` 复制 skill 树再就地改（例如 config-cli.sh 的 list/groups
# 翻转）—— 若 scratch 树里的 `scripts/` 是软链，`cp -a` 会把软链原样带进夹具沙箱，改写就穿回真实树
# （P148 实测两次：references/templates 一次、scripts/lib 一次）。副本很便宜（47M，~0.2s），所以一律真拷。
# ⑧ 的真树指纹把这条纪律钉在门禁里。
#
# P226：scratch 树**不许吃环境**。两份历史豁免清单（tmux-lint / signal-lint）按 sha256 冻结的证据包
# （`docs/team/reports/*/pkg/**`）刻意不进仓库，但本地检出可能刚从账本归档复原了它们（P225 的复验就是
# 这么做的）。P226 之前这里「源树里在就拷进来」→ ⑨/⑩ 的内部 scratch 树继承了环境里另外那些注册文件，
# 而用例合成的那份清单只登记自己声明的一条 → 嵌套 lint 按清单逐条核对时把继承来的文件判红（4 条假红）。
# 现在构造完**一律显式剔除证据层**：用例要证明「有一条注册文件在位 → 照旧判定」，就自己声明那一条
# （⑨b/⑩ 的做法），scratch 树的内容因此与环境无关。
scratch_prune_evidence_layer() { # <树根>：删掉冻结证据层的所有 pkg 目录（找不到就是空的）
  [ -d "$1/docs/team" ] || return 0
  find "$1/docs/team" -type d -name pkg -prune -exec rm -rf {} + 2>/dev/null || true
}

scratch_tree() { # <名字> <product-only|internal|mixed>
  local name="$1" mode="$2" d="$T/$1" x b
  rm -rf "$d"; mkdir -p "$d/skills" "$d/openspec"
  # 根：产品面文件/目录真拷
  for x in "$REAL_ROOT"/*; do
    b="$(basename "$x")"
    case "$b" in skills|docs|openspec|AGENTS.md|SCOPE.md) continue ;; esac
    cp -a "$x" "$d/$b"
  done
  for x in "$REAL_ROOT"/.[!.]*; do
    b="$(basename "$x")"
    case "$b" in .git|.pi|.worktrees) continue ;; esac
    [ -e "$x" ] || [ -L "$x" ] || continue
    cp -a "$x" "$d/$b"
  done
  cp -a "$REAL_ROOT/openspec/specs" "$d/openspec/specs"
  # P361：拷贝集合从源派生 —— 真实目录 + SKILL.md 的 name 与目录名一致（与产品 team_skill_inventory、
  # 夹具 skill_src_names 同一口径）。写死两个名字时，第三个技能缺席会让嵌套 run 的 §0b 判红（V93 实测
  # ok126/bad21），而那并不是被检树的问题，是探针自己的形状不合规。以后加技能不必再改这里。
  for x in "$REAL_ROOT"/skills/*/; do
    [ -d "$x" ] || continue
    [ -L "${x%/}" ] && continue
    b="$(basename "$x")"
    [ "$(sed -n 's/^name:[[:space:]]*//p' "$x/SKILL.md" 2>/dev/null | head -1)" = "$b" ] || continue
    cp -a "$x" "$d/skills/$b"
  done
  if [ "$mode" = "internal" ] || [ "$mode" = "mixed" ]; then
    # 公开导出树里没有 AGENTS.md / SCOPE.md / .pi / openspec/changes / docs/team/reports：有就拷，没有就
    # 建最小骨架（内部/混合树的控制会自己判断这棵树里有没有可判的内部材料，没有就可见 skip）。
    if [ -f "$REAL_ROOT/AGENTS.md" ]; then cp "$REAL_ROOT/AGENTS.md" "$d/AGENTS.md"; else printf '# fixture AGENTS\n' > "$d/AGENTS.md"; fi
    if [ -f "$REAL_ROOT/SCOPE.md" ]; then cp "$REAL_ROOT/SCOPE.md" "$d/SCOPE.md"; else printf '# fixture SCOPE\n' > "$d/SCOPE.md"; fi
    mkdir -p "$d/docs/team" "$d/.pi/prompts" "$d/.pi/skills"
    if [ -d "$REAL_ROOT/openspec/changes" ]; then cp -a "$REAL_ROOT/openspec/changes" "$d/openspec/changes"; fi
    for x in "$REAL_ROOT/.pi/prompts"/*; do [ -e "$x" ] || continue; cp -a "$x" "$d/.pi/prompts/$(basename "$x")"; done
    for x in "$REAL_ROOT/.pi/skills"/*; do [ -e "$x" ] || continue; cp -a "$x" "$d/.pi/skills/$(basename "$x")"; done
  fi
  if [ "$mode" = "mixed" ]; then
    # P222：公开仓/CI 检出的形状（与源树里有没有证据包无关，夹具必须确定性）—— 账本可读层、
    # openspec/changes、AGENTS.md、SCOPE.md 都在，而**机器生成面**（.pi/prompts、.pi/skills）与
    # **证据层**（docs/team/reports/*/pkg/**，被 .gitignore 刻意排除）都不在。
    rm -rf "$d/.pi/prompts" "$d/.pi/skills"
    mkdir -p "$d/openspec/changes/archive" "$d/docs/team/reports"
  fi
  # P226：所有形状共用同一个执行点 —— 构造完就剔除证据层（不能有第二条拷贝路径把它带进来）。
  scratch_prune_evidence_layer "$d"
  # 每棵 scratch 树自己是一个 git 仓库：嵌套 run 的 §0d（冲突标记守卫）要的是「受检的 git 工作树」——
  # 产品面检出的宿主树未必是仓库（PM 也可能直接在导出的目录里跑），不能让嵌套 run 因此假红。
  git -C "$d" init -q -b main 2>/dev/null || true
  git -C "$d" add -A >/dev/null 2>&1 || true
  git -C "$d" -c user.email=fixture@example.invalid -c user.name=fixture commit -q -m 'P148 shape fixture' >/dev/null 2>&1 || true
  printf '%s' "$d"
}

nest() { # <树根> <日志> <smoke 参数…>：私有 TMPDIR / 清身份 / FAST / 不排队
  local tree="$1" log="$2"; shift 2
  mkdir -p "$T/nest-tmp"
  env -u TEAM_ROOT -u TEAM_MAIN_ROOT -u TEAM_PROJECT -u TEAM_SESSION -u TEAM_DOCS_DIR \
      -u SMOKE_TMP_RUN_ID -u SMOKE_TMP_LEDGER -u TEAM_SMOKE_KEEP -u TEAM_TMP_KEEP \
      -u SMOKE_SEL_CHILD -u SMOKE_SEL_SKILL_DIR -u SMOKE_SEL_DECISION -u SMOKE_SEL_COPY \
      TMPDIR="$T/nest-tmp" TEAM_SMOKE_FAST=1 TEAM_SMOKE_NO_LOCK=1 TEAM_SMOKE_MARKER_ROOT="$tree" \
      bash "$tree/skills/teamsmith/tests/smoke.sh" "$@" >"$log" 2>&1
}

# ── ① 形状判据 ───────────────────────────────────────────────────────────────────────────
P_PO="$(scratch_tree po product-only)"
P_IN="$(scratch_tree in internal)"
peq "① 产品面树 → product-only" "$(checkout_shape "$P_PO")" "product-only"
peq "① 内部树（六面全在）→ internal" "$(checkout_shape "$P_IN")" "internal"

P_MIX="$T/mix"; rm -rf "$P_MIX"; cp -a "$P_PO" "$P_MIX"; mkdir -p "$P_MIX/docs/team"
peq "① 混入一个空目录（docs/team）→ internal（空目录算存在）" "$(checkout_shape "$P_MIX")" "internal"

P_TYPE="$T/type"; rm -rf "$P_TYPE"; cp -a "$P_PO" "$P_TYPE"; mkdir -p "$P_TYPE/.pi"; : > "$P_TYPE/.pi/skills"
peq "① 类型不对（.pi/skills 是普通文件）→ internal" "$(checkout_shape "$P_TYPE")" "internal"

P_UNREAD="$T/unread"; rm -rf "$P_UNREAD"; cp -a "$P_PO" "$P_UNREAD"; : > "$P_UNREAD/SCOPE.md"; chmod 000 "$P_UNREAD/SCOPE.md"
peq "① 不可读文件（SCOPE.md）→ internal（不可读算存在）" "$(checkout_shape "$P_UNREAD")" "internal"
chmod 644 "$P_UNREAD/SCOPE.md" 2>/dev/null || true

P_BROKEN="$T/broken"; rm -rf "$P_BROKEN"; cp -a "$P_PO" "$P_BROKEN"; ln -s "$T/no-such-target" "$P_BROKEN/AGENTS.md"
peq "① 坏软链（AGENTS.md → 不存在）→ internal" "$(checkout_shape "$P_BROKEN")" "internal"

P_NOPROD="$T/noprod"; rm -rf "$P_NOPROD"; cp -a "$P_PO" "$P_NOPROD"; rm -rf "$P_NOPROD/skills"
peq "① 缺产品面（删 skills/）→ internal（不产品面＝不跳过）" "$(checkout_shape "$P_NOPROD")" "internal"

peq "① 六面路径都算内部面（SCOPE.md）" "$(checkout_surface_path SCOPE.md && printf yes || printf no)" "yes"
peq "① 六面路径都算内部面（.pi/skills/openspec-apply-change/SKILL.md）" \
  "$(checkout_surface_path .pi/skills/openspec-apply-change/SKILL.md && printf yes || printf no)" "yes"
peq "① 产品路径不算内部面（skills/teamsmith/SKILL.md）" \
  "$(checkout_surface_path skills/teamsmith/SKILL.md && printf yes || printf no)" "no"
peq "① 产品路径不算内部面（openspec/specs/verification/spec.md）" \
  "$(checkout_surface_path openspec/specs/verification/spec.md && printf yes || printf no)" "no"
P_HY="$(scratch_tree hy mixed)"
peq "① 混合形状树（账本/AGENTS.md/SCOPE.md/openspec/changes 在，.pi/** 与证据层不在）→ internal" \
  "$(checkout_shape "$P_HY")" "internal"
peq "① 机器生成面整棵不在 → 可跳过（.pi/prompts/opsx-apply.md）" \
  "$(checkout_prereq_missing "$P_HY" internal .pi/prompts/opsx-apply.md && printf yes || printf no)" "yes"
peq "① 机器生成面整棵不在 → 可跳过（.pi/skills/openspec-apply-change/SKILL.md）" \
  "$(checkout_prereq_missing "$P_HY" internal .pi/skills/openspec-apply-change/SKILL.md && printf yes || printf no)" "yes"
peq "① 机器生成面判据：面里的路径成立、面外不成立（.pi/prompts）" \
  "$(checkout_generated_surface_absent "$P_HY" .pi/prompts/opsx-apply.md && printf yes || printf no)" "yes"
peq "① 机器生成面在位（空目录也算）→ 面里的文件缺失照旧判定" \
  "$(checkout_prereq_missing "$P_IN" internal .pi/prompts/opsx-apply.md && printf yes || printf no)" "no"
peq "① 机器生成面判据：面在位时不成立（$P_IN）" \
  "$(checkout_generated_surface_absent "$P_IN" .pi/prompts/opsx-apply.md && printf yes || printf no)" "no"
peq "① 机器生成面之外（SCOPE.md）→ 混合形状树不跳过" \
  "$(checkout_prereq_missing "$P_HY" internal SCOPE.md && printf yes || printf no)" "no"
peq "① 产品面 + 内部面前提 → 可跳过" "$(checkout_prereq_missing "$P_PO" product-only SCOPE.md && printf yes || printf no)" "yes"
peq "① 内部树 + 同一前提 → 不可跳过" "$(checkout_prereq_missing "$P_IN" internal SCOPE.md && printf yes || printf no)" "no"

# ── ② 继承身份与夹具账本不改变分类 ───────────────────────────────────────────────────────
P_SHAPE_ENV="$(env TEAM_ROOT="$P_IN" TEAM_MAIN_ROOT="$P_IN" TEAM_PROJECT=x TEAM_SESSION=y \
  bash -c '. "$1"; checkout_shape "$2"' _ "$SKILL_DIR/tests/lib/checkout-shape.sh" "$P_PO")"
peq "② 继承 TEAM_ROOT/TEAM_MAIN_ROOT（指向内部树）不改变产品面分类" "$P_SHAPE_ENV" "product-only"
mkdir -p "$P_PO/.pi/team/state"; : > "$P_PO/.pi/team/state/watchdog.log"
peq "② 夹具造的账本（.pi/team/state）不把产品面变成内部面" "$(checkout_shape "$P_PO")" "product-only"
rm -rf "$P_PO/.pi"

# ── ③ 选段器 --check：两种形状 ───────────────────────────────────────────────────────────
P_CK="$T/check-po.log"
if bash "$SEL" --check --root "$P_PO" >"$P_CK" 2>&1; then pok "③ 产品面树 --check 退出 0"; else pbad "③ 产品面树 --check 退出非 0：$(grep -m1 '^bad:' "$P_CK" | cut -c1-140)"; fi
phas "③ 产品面 --check 点名 SKIP（条件不满足）" "$(cat "$P_CK")" "SKIP（条件不满足）"
for lit in AGENTS.md SCOPE.md .pi/skills openspec/changes/archive; do
  phas "③ 产品面 --check 点名精确前提 $lit" "$(cat "$P_CK")" "$lit"
done
# 汇总里的 SKIP 数 = 逐条 SKIP 行的条数（分开计数的**不变量**，不写死数字：P150 的 18c 行又加了一条
# 内部面字面量，写死的 6 会随表长腐——探针要钉的是「分开计数」这件事本身）。
P_CK_SKIPS="$(grep -c 'SKIP（条件不满足）' "$P_CK" || true)"
phas "③ 产品面 --check 汇总把 SKIP 分开计数" "$(cat "$P_CK")" "SKIP $P_CK_SKIPS"
pnot "③ 产品面 --check 没有 bad" "$(cat "$P_CK")" "bad:"

P_MIXCK="$T/check-mix.log"
if bash "$SEL" --check --root "$P_MIX" >"$P_MIXCK" 2>&1; then
  pbad "③ 混入一个内部面（空 docs/team）后 --check 仍绿（部分树不许跳过）"
else
  if grep -q '^bad:.*AGENTS\.md' "$P_MIXCK"; then pok "③ 部分内部树 --check 红且点名 AGENTS.md（不按前缀豁免）"
  else pbad "③ 部分内部树红了但没点名 AGENTS.md：$(grep -m1 '^bad:' "$P_MIXCK" | cut -c1-140)"; fi
  peq "③ 部分内部树：只跳过机器生成面（.pi/skills）这一条" \
    "$(grep -c '^SKIP（条件不满足）' "$P_MIXCK" || true)" "1"
  phas "③ 部分内部树：那一条 SKIP 点名的就是 .pi/skills（机器生成面）" "$(cat "$P_MIXCK")" "机器生成面（工具在本机生成、不进仓库））：.pi/skills"
fi

awk -F'\t' 'BEGIN{OFS="\t"} $1=="0"{$3=$3" openspec/changes/typo-planning-file.md"} {print}' \
  "$SKILL_DIR/tests/section-paths.tsv" > "$T/table-typo.tsv"
P_TYPO="$T/check-typo.log"
if bash "$SEL" --check --root "$P_PO" --table "$T/table-typo.tsv" >"$P_TYPO" 2>&1; then
  pbad "③ 拼错的内部前提（openspec/changes/typo-planning-file.md）在产品面树里被放行"
else
  grep -q '^bad:.*openspec/changes/typo-planning-file\.md' "$P_TYPO" \
    && pok "③ 拼错的前提照旧红并点名（不是前缀豁免）" \
    || pbad "③ 拼错的前提红了但没点名：$(grep -m1 '^bad:' "$P_TYPO" | cut -c1-140)"
fi

awk -F'\t' 'BEGIN{OFS="\t"} $1=="0"{$3=$3" skills/teamsmith/tests/p148-no-such-literal.md"} {print}' \
  "$SKILL_DIR/tests/section-paths.tsv" > "$T/table-prod.tsv"
P_PROD="$T/check-prod.log"
if bash "$SEL" --check --root "$P_PO" --table "$T/table-prod.tsv" >"$P_PROD" 2>&1; then
  pbad "③ 缺产品字面量在产品面树里被放行"
else
  grep -q '^bad:.*p148-no-such-literal\.md' "$P_PROD" \
    && pok "③ 缺产品字面量照旧红并点名（与内部前提的 SKIP 并存）" \
    || pbad "③ 缺产品字面量红了但没点名：$(grep -m1 '^bad:' "$P_PROD" | cut -c1-140)"
fi
phas "③ 缺产品字面量的红与内部前提 SKIP 并存" "$(cat "$P_PROD")" "SKIP（条件不满足）"

# P222：混合形状树（账本在、机器生成面不在）—— `.pi/skills` 这条字面前提按缺失跳过、rc 0（朗读 SKIP
# 行点名）。产品字面（skills/teamsmith/SKILL.md）缺席照旧红：跳过不是「整表放行」。
P_HYCK="$T/check-hy.log"
if bash "$SEL" --check --root "$P_HY" >"$P_HYCK" 2>&1; then
  pok "③ 混合形状树 --check 退出 0（机器生成面的字面前提按缺失跳过）"
else
  pbad "③ 混合形状树 --check 退出非 0：$(grep -m1 '^bad:' "$P_HYCK" | cut -c1-160)"
fi
phas "③ 混合形状树 --check 点名 .pi/skills 的 SKIP 行" "$(cat "$P_HYCK")" "SKIP（条件不满足）: 行 19"
phas "③ 混合形状树 --check 的 SKIP 点名机器生成面与 .pi/skills" "$(cat "$P_HYCK")" "机器生成面（工具在本机生成、不进仓库））：.pi/skills"
phas "③ 混合形状树 --check 汇总把 SKIP 分开计数" "$(cat "$P_HYCK")" "SKIP 1"
pnot "③ 混合形状树 --check 没有 bad" "$(cat "$P_HYCK")" "bad:"
P_HYSKILL_BAK="$T/hy-SKILL.md.bak"; cp -a "$P_HY/skills/teamsmith/SKILL.md" "$P_HYSKILL_BAK"
rm -f "$P_HY/skills/teamsmith/SKILL.md"
if bash "$SEL" --check --root "$P_HY" >"$T/check-hyprod.log" 2>&1; then
  pbad "③ 混合形状树里缺**产品**字面（skills/teamsmith/SKILL.md）被放行"
else
  grep -q '^bad:.*skills/teamsmith/SKILL\.md' "$T/check-hyprod.log" \
    && pok "③ 混合形状树里缺产品字面照旧红并点名（机器生成面的跳过不是整表放行）" \
    || pbad "③ 混合形状树里缺产品字面红了但没点名：$(grep -m1 '^bad:' "$T/check-hyprod.log" | cut -c1-160)"
fi
# 影子（验收 3）：把一条不存在的**产品**字面量加进行 19 的表里（树不动）→ 干净判据下必红；再把字面
# 判据改成「永远跳过」（变异打在这棵树自己的 lib 上，用**这棵树自己的**选段器跑：它 source 的是自己的
# lib）→ 同一条从 bad 变成 SKIP、--check 判绿 —— 前面那条产品字面控制咬的就是它（跳过不是可以随手
# 放大到产品路径的口径）。跑完把 lib 原样换回。
awk -F'\t' 'BEGIN{OFS="\t"} $1=="19"{$3=$3" skills/teamsmith/P222-always-skip-shirt.md"} {print}' \
  "$SKILL_DIR/tests/section-paths.tsv" > "$T/table-alwaysskip.tsv"
if bash "$SEL" --check --root "$P_HY" --table "$T/table-alwaysskip.tsv" >"$T/check-whitemiss.log" 2>&1; then
  pbad "③ 行 19 里不存在的产品字面量（表里多一条）却 --check 判绿（字面存在性检查空转）"
else
  grep -q '^bad:.*行 19 .*P222-always-skip-shirt\.md' "$T/check-whitemiss.log" \
    && pok "③ 行 19 里不存在的产品字面量在干净判据下照旧红" \
    || pbad "③ 行 19 的产品字面量红了但没点名：$(grep -m1 '^bad:' "$T/check-whitemiss.log" | cut -c1-160)"
fi
cp -a "$P_HY/skills/teamsmith/tests/lib/checkout-shape.sh" "$T/hy-lib.bak"
printf '\n# P222 影子：字面前提恒跳过\ncheckout_literal_skippable() { return 0; }\n' \
  >> "$P_HY/skills/teamsmith/tests/lib/checkout-shape.sh"
if bash "$P_HY/skills/teamsmith/tests/section-select.sh" --check --root "$P_HY" --table "$T/table-alwaysskip.tsv" >"$T/check-skips.log" 2>&1; then
  phas "③ 影子：恒跳过时那条产品字面量被记成 SKIP" "$(cat "$T/check-skips.log")" "P222-always-skip-shirt.md"
  pok "③ 影子：把字面判据改成恒跳过 → 缺产品字面被吞、--check 判绿（上面那条控制就是冲它来的）"
else
  pbad "③ 影子：字面判据恒跳过后 --check 仍红（影子没打对地方）—— $(grep -m1 '^bad:' "$T/check-skips.log" | cut -c1-160)"
fi
mv -f "$T/hy-lib.bak" "$P_HY/skills/teamsmith/tests/lib/checkout-shape.sh"
mv -f "$P_HYSKILL_BAK" "$P_HY/skills/teamsmith/SKILL.md"

# 选段/副本照旧（产品面树也是同一套选择器）
P_RUN="$(bash "$SEL" --paths skills/teamsmith/scripts/lib/outbox.sh --root "$P_PO" 2>&1)"
phas "③ 产品面树 --paths 照旧 decision=RUN" "$P_RUN" "decision=RUN"
if bash "$SEL" --verify-copies --root "$P_PO" >"$T/verify-copies.log" 2>&1; then
  pok "③ 产品面树 --verify-copies 全键副本可解析"
else
  pbad "③ 产品面树 --verify-copies 有红：$(grep -m1 '^bad:' "$T/verify-copies.log" | cut -c1-140)"
fi

# ── ④ 产品面树里跑门禁选段：11 条内部前提各自 SKIP、零红 ─────────────────────────────────
nest "$P_PO" "$T/nest-po.log" --select 18,19
P_PO_RC=$?
peq "④ 产品面 scratch 树 --select 18,19 退出 0" "$P_PO_RC" "0"
peq "④ 产品面 --select 18,19 的前提 SKIP 恰好 11 条" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-po.log" | grep -c '^  SKIP（条件不满足）.*（跳过不是通过）')" "11"
peq "④ 产品面 --select 18,19 一条红都没有" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-po.log" | grep -c '^  ✗ ' || true)" "0"
for p in SCOPE.md .pi/prompts/opsx-apply.md .pi/skills/openspec-apply-change/SKILL.md; do
  phas "④ 前提 SKIP 点名 $p" "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-po.log")" "$p"
done

# ── ⑤ 内部部分树：删文件必须红并点名（不许跳过）────────────────────────────────────────
P_S1="$(scratch_tree s1 internal)"; rm -f "$P_S1/SCOPE.md"
if nest "$P_S1" "$T/nest-s1.log" --select 18; then
  pbad "⑤ 内部树删掉 SCOPE.md 后 --select 18 仍绿（部分内部树被跳过）"
else
  phas "⑤ 内部树删 SCOPE.md → 红并点名 SCOPE.md" "$(cat "$T/nest-s1.log")" "SCOPE.md"
  pnot "⑤ 内部树删 SCOPE.md → 不是前提 SKIP" "$(cat "$T/nest-s1.log")" "前提 SCOPE.md 在检出里不存在"
fi
P_S2="$(scratch_tree s2 internal)"; rm -f "$P_S2/.pi/prompts/opsx-apply.md"
if nest "$P_S2" "$T/nest-s2.log" --select 19; then
  pbad "⑤ 内部树删掉 opsx-apply.md 后 --select 19 仍绿（部分内部树被跳过）"
else
  phas "⑤ 内部树删 opsx-apply.md → 红并点名" "$(cat "$T/nest-s2.log")" "opsx-apply.md"
  pnot "⑤ 内部树删 opsx-apply.md → 不是前提 SKIP（面在位就不许跳）" "$(cat "$T/nest-s2.log")" "前提 .pi/prompts/opsx-apply.md 在检出里不存在"
fi

# ── ⑤c 反向（验收 2）：机器生成面**在位且文件齐全** → §19 的十条照旧判定（十个 ✓、零 SKIP）。夹具用
#      ② 里的空内部目录树（已是 internal），把十个相位文件摆上——这一条是「面在位就必须判」的正向对照，
#      与 ⑤（面在位而缺一个文件 → 红）一起把「整棵面不在才跳」夹在中间。 ─────────────────────────
mkdir -p "$P_MIX/.pi/prompts"
for p in explore propose apply verify archive; do
  printf '# %s\n' "$p" > "$P_MIX/.pi/prompts/opsx-$p.md"
done
for p in openspec-explore openspec-propose openspec-apply-change openspec-verify-change openspec-archive-change; do
  mkdir -p "$P_MIX/.pi/skills/$p"; printf '# %s\n' "$p" > "$P_MIX/.pi/skills/$p/SKILL.md"
done
# P326：这一次 run 同时喂两个用例 —— ⑤c（§19 在生成面齐全时照旧判定）与 ⑨（同一棵树的空内部目录让 §18 红）。
# 同一棵树、同一个状态、一次 --select 18,19；退出码是这一次的，每段仍按自己的行判。
lm="$T/nest-mix-18-19.log"
nest "$P_MIX" "$lm" --select 18,19 && P_MIX_RC=0 || P_MIX_RC=$?
peq "⑤c 机器生成面在位且文件齐全 → --select 18,19 退出非 0（这一次的红来自 §18 的缺失 SCOPE.md）" \
  "$([ "$P_MIX_RC" -ne 0 ] && printf red || printf green)" "red"
peq "⑤c §19 自己那一段的收口行是 ✗0（相位检查没有因为合跑变红）" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$lm" | grep -E '^#[0-9]+ 19 · ' | grep -c '✗0 ' || true)" "1"
peq "⑤c 十条相位前提全部照旧判定（十条 ✓）" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$lm" | grep -c '^  ✓ \(本仓库为 Pi 生成了相位命令\|相位 skill \)' || true)" "10"
peq "⑤c 一条机器生成面前提 SKIP 都没有" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$lm" | grep -c '^  SKIP（条件不满足）.*机器生成面' || true)" "0"

# ── ⑤d 空面不算缺席（P226 固化 P225 的实测）：机器生成面**在位但是空目录**时，「整棵面不在」这个跳过
#      前提不成立 —— 人在本机装了生成器却一个相位文件都没有，那是真问题：§19 的十条照旧判定并判红
#      （§19 自身的账本 = ✓32 ✗10 SKIP0，exit 1）。同一棵树删掉这两个空面 → 回到 10 条 SKIP、绿：
#      差别只在空目录，证明这条控制咬的正是「面在（哪怕是空目录）就不许跳」。
P_EMPTY="$(scratch_tree empty mixed)"
mkdir -p "$P_EMPTY/.pi/prompts" "$P_EMPTY/.pi/skills"
if nest "$P_EMPTY" "$T/nest-empty19.log" --select 19; then
  pbad "⑤d 空生成面（.pi/prompts、.pi/skills 都是空目录）→ §19 仍判绿（空面被当成了缺席）"
else
  peq "⑤d 空生成面的 §19 账本计数 = ✓32 ✗10 SKIP0（不是 SKIP10）" \
    "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-empty19.log" | grep -E '^#[0-9]+ 19 · ' | grep -o '✓32 ✗10 SKIP0' | head -1)" \
    "✓32 ✗10 SKIP0"
  peq "⑤d 十条相位检查照旧判定并判红（十条 ✗）" \
    "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-empty19.log" | grep -c '^  ✗ \(本仓库为 Pi 生成了相位命令\|相位 skill \)' || true)" "10"
  peq "⑤d 一条机器生成面前提 SKIP 都没有（空面不算缺席）" \
    "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-empty19.log" | grep -c '^  SKIP（条件不满足）.*机器生成面' || true)" "0"
fi
rm -rf "$P_EMPTY/.pi/prompts" "$P_EMPTY/.pi/skills"
nest "$P_EMPTY" "$T/nest-empty19-gone.log" --select 19 && P_EMPTY_GONE_RC=0 || P_EMPTY_GONE_RC=$?
peq "⑤d 同一棵树删掉两个空面 → §19 退出 0（回到可跳过形状）" "$P_EMPTY_GONE_RC" "0"
peq "⑤d 删掉空面后十条相位前提各自 SKIP（十个）" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-empty19-gone.log" | grep -c '^  SKIP（条件不满足）.*机器生成面' || true)" "10"
peq "⑤d 删掉空面后零红（差别只在空目录）" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-empty19-gone.log" | grep -c '^  ✗ ' || true)" "0"

# ── ⑤b 混合形状（P222）：公开仓 CI / 干净 clone 的形状 —— 账本、AGENTS.md、SCOPE.md、openspec/changes
#      都在，.**机器生成面**（.pi/prompts、.pi/skills）与**证据层**（docs/team/reports/*/pkg/**）不在。
#      要的是：⓪ 旧规则下同一棵树红十条（红→绿现场）；① §19 的十条从断言变成**可见 SKIP 且各自点名**；
#      ② §31/§58 的豁免清单按「证据层缺席」可见跳过并点名，而两份 lint 对**产品文件**的判定照旧；
#      ③ 植入真问题照旧红（跳过不是免判）。 ──

# ① 修之前：同一棵树、同一道选段，把判据换回 P222 之前的规则（机器生成面不单列，内部形状一律不跳）
#    —— §19 的十条从 SKIP 变回「判定并判红」（十条 ✗、零 SKIP、rc 非零）。这就是这次修复的红→绿现场，
#    钉在探针里当回归：以后谁把生成面重新塞回内部前提，这一段就跟着变红。
cp -a "$P_HY/skills/teamsmith/tests/lib/checkout-shape.sh" "$T/hy-lib2.bak"
cat >> "$P_HY/skills/teamsmith/tests/lib/checkout-shape.sh" <<'OLD_RULE'
# P222 对照：P222 之前的规则（机器生成面不单列，内部形状一律不跳）
checkout_prereq_missing() { [ "$2" = "product-only" ] || return 1; checkout_surface_path "$3"; }
OLD_RULE
nest "$P_HY" "$T/nest-hy-oldrule.log" --select 19 && P_HYOLD_RC=0 || P_HYOLD_RC=$?
mv -f "$T/hy-lib2.bak" "$P_HY/skills/teamsmith/tests/lib/checkout-shape.sh"
peq "⑤b 旧规则（P222 之前）下同一棵混合树 --select 19 判红（红→绿现场）" \
  "$([ "$P_HYOLD_RC" -ne 0 ] && printf red || printf green)" "red"
peq "⑤b 旧规则下十条相位检查都判红（零 SKIP）" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-hy-oldrule.log" | grep -c '^  ✗ ' || true)" "10"
peq "⑤b 旧规则下一条机器生成面前提 SKIP 都没有" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-hy-oldrule.log" | grep -c '^  SKIP（条件不满足）.*机器生成面' || true)" "0"

# ② §19 + §31 + §58：同一棵树、同一个状态，一次选段（P326：三条嵌套 run 合成一次）。
#     **一次真实 run 只留一条整体退出码断言**（P326 返修，按 V70 的审阅 + PM 裁定）：同一个 `$?` 不再被当成
#     §19/§31/§58 三段各自的结果；三段自己的判定继续读各自那几行，整次 run 的失败仍由下面这一条兜住。
lo="$T/nest-hy-19-31-58.log"
nest "$P_HY" "$lo" --select 19,31,58 && P_HY_RC=0 || P_HY_RC=$?
peq "⑤b 混合形状：这一次 --select 19,31,58 的整次 run 退出 0" "$P_HY_RC" "0"
peq "⑤b 豁免清单判据：真实清单的路径都不在这棵检出里 → 可跳过（0）" \
  "$(checkout_registered_paths_absent "$P_HY" "$P_HY/skills/teamsmith/tests/tmux-lint-legacy.txt" && printf yes || printf no)" "yes"
peq "⑤b 混合形状 --select 19：十条断言变成前提 SKIP" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$lo" | grep -c '^  SKIP（条件不满足）.*机器生成面')" "10"
peq "⑤b 混合形状 --select 19：§19 自己一条红都没有" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$lo" | grep -c '^  ✗ \(本仓库为 Pi 生成了相位命令\|相位 skill \)' || true)" "0"
for p in opsx-apply.md opsx-verify.md; do
  phas "⑤b 前提 SKIP 点名 .pi/prompts/$p" "$(sed 's/\x1b\[[0-9;]*m//g' "$lo")" ".pi/prompts/$p"
done
for p in openspec-apply-change openspec-verify-change; do
  phas "⑤b 前提 SKIP 点名 .pi/skills/$p/SKILL.md" "$(sed 's/\x1b\[[0-9;]*m//g' "$lo")" ".pi/skills/$p/SKILL.md"
done
phas "⑤b SKIP 文案点名这是机器生成面" "$(sed 's/\x1b\[[0-9;]*m//g' "$lo")" "机器生成面（由工具在本机生成、不进仓库）"
pnot "⑤b 相位文件没有被判成在位" "$(sed 's/\x1b\[[0-9;]*m//g' "$lo")" "✓ 本仓库为 Pi 生成了相位命令 opsx-apply"

# ② §31/§58：豁免清单按「证据层缺席」跳过并点名，空清单下 lint 的判定照旧（green）
phas "⑤b 混合形状：§31 的豁免清单按前提跳过" "$(sed 's/\x1b\[[0-9;]*m//g' "$lo")" "SKIP（条件不满足） M28 真树"
phas "⑤b 混合形状：跳过点名豁免清单的证据层 docs/team/reports/*/pkg/**" "$(sed 's/\x1b\[[0-9;]*m//g' "$lo")" "豁免清单注册的路径逐条不在（冻结的证据层） docs/team/reports/*/pkg/** 在检出里不存在"
phas "⑤b 混合形状：M28 判定照旧执行（空清单，lint 的牙全在）" "$(sed 's/\x1b\[[0-9;]*m//g' "$lo")" "✓ M28 真树：变更类 tmux 调用全部有隔离证据"
phas "⑤b 混合形状：§58 的豁免清单按前提跳过并点名证据层" "$(sed 's/\x1b\[[0-9;]*m//g' "$lo")" "豁免清单注册的路径逐条不在（冻结的证据层） docs/team/reports/*/pkg/** 在检出里不存在"
phas "⑤b 混合形状：signal-lint 判定照旧执行" "$(sed 's/\x1b\[[0-9;]*m//g' "$lo")" "✓ 58 lint 真树：仓库脚本/夹具没有按名字或模式选进程"

# ③ 牙齿：混合形状里往**产品面**文件植入真问题 → §31/§58 照旧红并点名（豁免清单的跳过只免那一册账）
P_HY_TEETH="$(scratch_tree hyteeth mixed)"
printf '\ntmux kill-server\n' >> "$P_HY_TEETH/skills/teamsmith/tests/tmp-hygiene.sh"
printf '\npkill -f p222-hybrid-planted\n' >> "$P_HY_TEETH/skills/teamsmith/tests/tmp-hygiene.sh"
# P326：两条植入在同一次选段里跑（同一棵树、同一个状态）；退出码是这一次 run 的，每条红仍按自己的行判。
lt="$T/nest-hyteeth-31-58.log"
nest "$P_HY_TEETH" "$lt" --select 31,58 && P_HY_TEETH_RC=0 || P_HY_TEETH_RC=$?
if [ "$P_HY_TEETH_RC" -eq 0 ]; then
  pbad "⑤b 混合形状：产品文件里的裸 tmux 调用 / pkill -f 被吞（--select 31,58 仍绿）"
fi
phas "⑤b 混合形状：产品文件里的裸 tmux 调用照旧判红并点名" "$(cat "$lt")" "tmp-hygiene.sh"
phas "⑤b 混合形状：那条红是 M28 判红（不是整条检查被跳过）" "$(cat "$lt")" "M28 真树有未隔离的 tmux 变更命令"
phas "⑤b 混合形状：产品文件里的 pkill -f 照旧判红并点名 file:line" "$(cat "$lt")" "tmp-hygiene.sh:"

# ── ⑥ 覆盖守门：旧断言被换成前提跳过 → 比对点名；还原后绿 ────────────────────────────────
P_C1="$(scratch_tree c1 internal)"
nest "$P_C1" "$T/nest-c1.log" --select 18 && pok "⑥ 覆盖基线：完整内部树 --select 18 绿" \
  || pbad "⑥ 覆盖基线：完整内部树 --select 18 红了"
bash "$CINV" --runtime "$T/nest-c1.log" > "$T/inv-c1.tsv" 2>/dev/null
sed -i 's|^if smoke_prereq_absent "SCOPE.md"; then$|if true; then  # P148 变异：把旧断言压进跳过分支\n|' \
  "$P_C1/skills/teamsmith/tests/smoke.sh"
grep -q 'P148 变异：把旧断言压进跳过分支' "$P_C1/skills/teamsmith/tests/smoke.sh" \
  && pok "⑥ 变异打上了（§18 的 SCOPE.md 断言被换成跳过）" \
  || pbad "⑥ 变异没打上（§18 的 if 形状变了？）"
nest "$P_C1" "$T/nest-c1-mut.log" --select 18
bash "$CINV" --runtime "$T/nest-c1-mut.log" > "$T/inv-c1-mut.tsv" 2>/dev/null
if bash "$CINV" --compare "$T/inv-c1.tsv" "$T/inv-c1-mut.tsv" > "$T/cmp-mut.log" 2>&1; then
  pbad "⑥ 旧断言被压成跳过，覆盖比对仍然绿（守门太弱）"
else
  grep -q '^bad:.*段 18' "$T/cmp-mut.log" && pok "⑥ 旧断言被压成跳过 → 覆盖比对点名第 18 段" \
    || pbad "⑥ 覆盖比对红了但没点名第 18 段：$(tail -2 "$T/cmp-mut.log" | tr '\n' ' ' | cut -c1-160)"
fi
sed -i 's|^if true; then  # P148 变异：把旧断言压进跳过分支$|if smoke_prereq_absent "SCOPE.md"; then|' \
  "$P_C1/skills/teamsmith/tests/smoke.sh"
grep -q 'P148 变异' "$P_C1/skills/teamsmith/tests/smoke.sh" \
  && pbad "⑥ 变异没还原" || pok "⑥ 变异已还原"
nest "$P_C1" "$T/nest-c1-rest.log" --select 18
bash "$CINV" --runtime "$T/nest-c1-rest.log" > "$T/inv-c1-rest.tsv" 2>/dev/null
bash "$CINV" --compare "$T/inv-c1.tsv" "$T/inv-c1-rest.tsv" > "$T/cmp-rest.log" 2>&1 \
  && pok "⑥ 还原后覆盖比对绿（同一基线）" \
  || pbad "⑥ 还原后覆盖比对仍红：$(tail -2 "$T/cmp-rest.log" | tr '\n' ' ' | cut -c1-160)"

# ── ⑦ coverage-inventory.sh 自身的两向自检（合成清单）────────────────────────────────────
cat > "$T/base.tsv" <<'EOF'
# 合成基线
C	18	assert=3	skip=0
L	18	assert	扫描根存在（SCOPE.md）
L	18	assert	英文正文不变量
R	18	pass=3	fail=0
EOF
cat > "$T/cur-add.tsv" <<'EOF'
C	18	assert=5	skip=1
L	18	assert	扫描根存在（SCOPE.md）
L	18	assert	英文正文不变量
L	18	assert	新增的断言
L	36	assert	新增段里的断言
R	18	pass=4	fail=0
R	36	pass=1	fail=0
EOF
bash "$CINV" --compare "$T/base.tsv" "$T/cur-add.tsv" >/dev/null 2>&1 \
  && pok "⑦ 合成：新增断言/新增段 → 比对绿" || pbad "⑦ 合成：新增断言/新增段被误判红"
cat > "$T/cur-lostlabel.tsv" <<'EOF'
C	18	assert=3	skip=1
L	18	assert	扫描根存在（SCOPE.md）
L	18	assert	换了个名字的断言
R	18	pass=3	fail=0
EOF
if bash "$CINV" --compare "$T/base.tsv" "$T/cur-lostlabel.tsv" > "$T/cmp-lost.log" 2>&1; then
  pbad "⑦ 合成：丢了一个断言标签（段总数不变）比对仍绿"
else
  grep -q '英文正文不变量' "$T/cmp-lost.log" && pok "⑦ 合成：丢标签 → 点名丢失的标签" \
    || pbad "⑦ 合成：丢标签红了但没点名：$(tail -2 "$T/cmp-lost.log" | tr '\n' ' ' | cut -c1-160)"
fi
cat > "$T/cur-sametotal.tsv" <<'EOF'
C	18	assert=3	skip=1
L	18	assert	扫描根存在（SCOPE.md）
L	18	assert	补位的新断言甲
L	18	assert	补位的新断言乙
R	18	pass=3	fail=0
EOF
bash "$CINV" --compare "$T/base.tsv" "$T/cur-sametotal.tsv" >/dev/null 2>&1 \
  && pbad "⑦ 合成：旧标签换成两个新断言、总数不变 → 比对仍绿（守门太弱）" \
  || pok "⑦ 合成：旧标签换成新断言（总数不变）→ 比对红"
cat > "$T/cur-lowcount.tsv" <<'EOF'
C	18	assert=2	skip=1
L	18	assert	扫描根存在（SCOPE.md）
L	18	assert	英文正文不变量
R	18	pass=3	fail=0
EOF
bash "$CINV" --compare "$T/base.tsv" "$T/cur-lowcount.tsv" >/dev/null 2>&1 \
  && pbad "⑦ 合成：断言调用点计数下降 → 比对仍绿" || pok "⑦ 合成：断言调用点计数下降 → 比对红"
cat > "$T/cur-lowpass.tsv" <<'EOF'
C	18	assert=3	skip=0
L	18	assert	扫描根存在（SCOPE.md）
L	18	assert	英文正文不变量
R	18	pass=2	fail=0
EOF
bash "$CINV" --compare "$T/base.tsv" "$T/cur-lowpass.tsv" >/dev/null 2>&1 \
  && pbad "⑦ 合成：段通过数下降 → 比对仍绿" || pok "⑦ 合成：段通过数下降 → 比对红"
cat > "$T/cur-dropsection.tsv" <<'EOF'
C	36	assert=1	skip=0
L	36	assert	别的段
R	36	pass=1	fail=0
EOF
bash "$CINV" --compare "$T/base.tsv" "$T/cur-dropsection.tsv" >/dev/null 2>&1 \
  && pbad "⑦ 合成：整段消失 → 比对仍绿" || pok "⑦ 合成：整段消失 → 比对红"

# 真实源码的静态清单能被自身比对（结构性自检：非空、含已知段）
bash "$CINV" --static "$REAL_ROOT" > "$T/static-self.tsv" 2>/dev/null
bash "$CINV" --compare "$T/static-self.tsv" "$T/static-self.tsv" >/dev/null 2>&1 \
  && pok "⑦ 真实源码静态清单自比绿（清单可解析、非空）" \
  || pbad "⑦ 真实源码静态清单自比红（提取器坏了）"
phas "⑦ 真实源码静态清单里有 18 段" "$(cat "$T/static-self.tsv")" "C	18	"

# ── ⑨ §12k/§31 的两条内部面依赖：产品面按前提跳过；牙齿（RED 命中 / 产品清单项）照旧 ────
# §12k 比对的被检对象是仓库根 AGENTS.md（内部面）；§31 的 M28 豁免清单冻的是 docs/team/reports/*/pkg/**（内部面）。
# 两条都只在产品面检出里、且前提**每一条都落在内部面**时跳过；红线（产品文件的隔离证据 / 清单里出现
# 产品路径）必须照旧判红。
P_PO2="$(scratch_tree po2 product-only)"
P_IN2="$(scratch_tree in2 internal)"
# P226 夹具自洽的直接守卫：构造完的 scratch 树**不含任何证据层文件**（不吃环境里的账本归档）——
# ⑨b/⑩ 的合成清单只登记下面自己声明的那一条。影子（报告里有）：把「源树里在就拷进来」加回去 →
# 在复原了 17 个注册文件的环境里这条立刻变红（期望 0、实际 17）。
peq "⑨ scratch 树自洽：构造后证据层为空（不吃环境里的注册文件）" \
  "$(find "$P_IN2/docs/team/reports" -path '*/pkg/*' -type f 2>/dev/null | wc -l | tr -d ' ')" "0"

nest "$P_PO2" "$T/nest-po2.log" --select 12k,31 && P_PO2_RC=0 || P_PO2_RC=$?
peq "⑨ 产品面树 --select 12k,31 退出 0" "$P_PO2_RC" "0"
phas "⑨ 产品面：§12k 的 AGENTS.md 比对按前提跳过并点名" "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-po2.log")" "SKIP（条件不满足） 7.4 repo AGENTS.md 与模板逐字一致（模板是源）"
phas "⑨ 产品面：§31 的豁免清单按前提跳过并点名证据层" "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-po2.log")" "豁免清单注册的路径逐条不在（冻结的证据层） docs/team/reports/*/pkg/** 在检出里不存在"
pnot "⑨ 产品面：§12k 的比对没被执行（没有它的 ok 行）" "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-po2.log")" "✓ 7.4 repo AGENTS.md 与模板逐字一致"
peq "⑨ 产品面：--select 12k,31 的红数为 0" "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-po2.log" | grep -c '^  ✗ ' || true)" "0"
# 反向控制（P173）：§31 里的 M28 判定必须**照常执行并判净** —— 不是被弄成恒红（牙齿一靠的就是它
# 真的会红），也不是恒跳过。判定行与前提跳过的行文本不同（多一段「另有 N 个历史豁免文件」）。
phas "⑨ 产品面：§31 的 M28 判定照常执行并判净（不是恒红、也不是被跳过）" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-po2.log")" "✓ M28 真树：变更类 tmux 调用全部有隔离证据（另有 0"

# 源检出本身是产品面（导出树）时，这棵树里没有 §12k 的被检对象（仓库 AGENTS.md）—— 不是失败也不是
# 通过：可见跳过，并点名为什么。内部检出里照旧执行。
if [ -f "$REAL_ROOT/AGENTS.md" ]; then
  nest "$P_IN2" "$T/nest-in2.log" --select 12k && P_IN2_RC=0 || P_IN2_RC=$?
  peq "⑨ 内部树 --select 12k 退出 0" "$P_IN2_RC" "0"
  phas "⑨ 内部树：§12k 的比对照旧执行" "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-in2.log")" "✓ 7.4 repo AGENTS.md 与模板逐字一致"
  pnot "⑨ 内部树：§12k 不出现检出前提跳过" "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-in2.log")" "前提 AGENTS.md 在检出里不存在"
else
  pskip "⑨ 内部树控制（§12k 照旧执行）：源检出没有 AGENTS.md（产品面），这条控制在内部检出里运行"
fi

# ⑨b §31 的证伪方向（P222）：清单里的文件**都在**时，这一册账是可裁决的 —— 照旧逐条核对、照旧把命中记成
# LEGACY，**不**按「证据层缺席」跳过。夹具用一份合成的内部证据文件 + 按它重写的清单（源树里历史证据包
# 不在也能跑；同一条管道在容器/CI 里确定性一致）。
P_IN2_LEG="$P_IN2/skills/teamsmith/tests/tmux-lint-legacy.txt"
mkdir -p "$P_IN2/docs/team/reports/P222-fixture/pkg"
printf '#!/usr/bin/env bash\ntmux kill-server\npkill -f p222-fixture-marker\n' > "$P_IN2/docs/team/reports/P222-fixture/pkg/legacy.sh"
_EV_SHA="$(sha256sum "$P_IN2/docs/team/reports/P222-fixture/pkg/legacy.sh" | cut -d' ' -f1)"
peq "⑨ 证据层只有用例自己声明的那一条注册文件（树自洽）" \
  "$(find "$P_IN2/docs/team/reports" -path '*/pkg/*' -type f 2>/dev/null | wc -l | tr -d ' ')" "1"
{ sed '/^[^#]/d' "$P_IN2_LEG"
  printf '%s  1  docs/team/reports/P222-fixture/pkg/legacy.sh  # P222 反向控制：证据层在位，这一册账照旧核对\n' "$_EV_SHA"; } \
  > "$P_IN2_LEG"
# P326：§58 的 signal 清单也按同一条合成证据文件重写（⑩ 的断言读同一次 run）—— 两册账都在位，
# 同一棵树、同一个状态，一次 --select 31,58 把两段的逐条核对都跑到。
{ sed '/^[^#]/d' "$P_IN2/skills/teamsmith/tests/signal-lint-legacy.txt"
  printf '%s  1  docs/team/reports/P222-fixture/pkg/legacy.sh  # P222 反向控制：证据层在位，这一册账照旧核对\n' "$_EV_SHA"; } \
  > "$P_IN2/skills/teamsmith/tests/signal-lint-legacy.txt"
lin="$T/nest-in2-ev-31-58.log"
nest "$P_IN2" "$lin" --select 31,58 && P_IN_EV_RC=0 || P_IN_EV_RC=$?
peq "⑨ 内部树 + 清单文件都在 → 这一次 --select 31,58 的整次 run 退出 0（照旧判定）" "$P_IN_EV_RC" "0"
peq "⑨ 豁免清单判据：有一条文件在位 → 不可跳过（1）" \
  "$(checkout_registered_paths_absent "$P_IN2" "$P_IN2_LEG" && printf yes || printf no)" "no"
peq "⑨ 内部树 + 清单文件都在 → 不以「证据层缺席」为由跳过" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$lin" | grep -c '^  SKIP（条件不满足） M28 真树' || true)" "0"
phas "⑨ 内部树 + 清单文件都在 → M28 照旧带清单跑（1 个历史豁免文件）" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$lin")" "另有 1 个历史豁免文件"

# ⑨c 影子（P222）：把「生成面**整棵不在**」改成恒真（=永远跳过）。用 ⑤ 已经建好的那棵内部树（`.pi/prompts`
# 在位、`opsx-apply.md` 已删）—— 影子打上后，同一条被删的文件从「红」变「跳过」，证明 ⑤ 的反向控制
# 不是橡皮章（它咬的就是「面在位就必须判」这一条）。
printf '\n# P222 影子：机器生成面恒缺席\ncheckout_generated_surface_absent() { return 0; }\n' \
  >> "$P_S2/skills/teamsmith/tests/lib/checkout-shape.sh"
if grep -q 'P222 影子：机器生成面恒缺席' "$P_S2/skills/teamsmith/tests/lib/checkout-shape.sh"; then
  if nest "$P_S2" "$T/nest-hyshadow.log" --select 19; then
    pok "⑨ 影子：把「生成面整棵不在」改成恒真 → 内部树里删掉的文件从红变跳过（反向控制咬的就是它）"
  else
    pbad "⑨ 影子：生成面判据改成恒真后 §19 仍红（影子没打对地方）"
  fi
else
  pbad "⑨ 影子：变异没打上（lib 的形状变了？）"
fi

# 假内部面（空目录 docs/team）不能让缺失的必需文件变成「跳过」或「通过」：§18 在混入树里照旧红。
# 假内部面（空目录 docs/team）不能让缺失的必需文件变成「跳过」或「通过」：§18 在混入树里照旧红。
# P326：与 ⑤c 共用那一次 --select 18,19（同树同状态），这里只读 §18 自己的行。
if [ "$P_MIX_RC" -eq 0 ]; then
  pbad "⑨ 混入一个空内部目录（docs/team）后 §18 仍绿（缺失文件被当成了免判）"
else
  phas "⑨ 空内部目录：§18 照旧红并点名 SCOPE.md" "$(cat "$lm")" "SCOPE.md"
  pnot "⑨ 空内部目录：不是前提跳过" "$(cat "$lm")" "内部开发面前提 SCOPE.md 在检出里不存在"
fi

# 继承身份（TEAM_ROOT/TEAM_MAIN_ROOT 指向内部树）不改变**门禁**的分类：同样的 11 条前提跳过。
P_ENV_TREE="$(scratch_tree envpo product-only)"
mkdir -p "$T/nest-tmp"
env -u SMOKE_TMP_RUN_ID -u SMOKE_TMP_LEDGER -u TEAM_SMOKE_KEEP -u TEAM_TMP_KEEP -u SMOKE_SEL_CHILD \
    TEAM_ROOT="$P_IN" TEAM_MAIN_ROOT="$P_IN" TEAM_PROJECT=inherited TEAM_SESSION=inherited \
    TMPDIR="$T/nest-tmp" TEAM_SMOKE_FAST=1 TEAM_SMOKE_NO_LOCK=1 TEAM_SMOKE_MARKER_ROOT="$REAL_ROOT" \
    bash "$P_ENV_TREE/skills/teamsmith/tests/smoke.sh" --select 18,19 >"$T/nest-env.log" 2>&1
P_ENV_RC=$?
peq "⑨ 继承 TEAM_ROOT/TEAM_MAIN_ROOT（指向内部树）不改变门禁分类（退出 0）" "$P_ENV_RC" "0"
peq "⑨ 继承身份下仍是同一组 11 条前提跳过" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-env.log" | grep -c '^  SKIP（条件不满足）.*（跳过不是通过）' || true)" "11"
peq "⑨ 继承身份下零红" "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-env.log" | grep -c '^  ✗ ' || true)" "0"

# 牙齿一：裸调用与 tmux() 定义位于同目录的不同文件。三个对照共用这份静态样本，
# 不依赖其他测试恰好定义同名函数。§31 只读取样本，不执行或 source 这两个文件。
P_TEETH_SIBLING=checkout-shape-tmux-sibling.sh
P_TEETH_WRAPPER='tmux() { command tmux -L checkout-shape-fixture "$@"; }'
shape_teeth_plant() {
  local tests="$1/skills/teamsmith/tests"
  if ! { [ -f "$tests/tmp-hygiene.sh" ] &&
         printf '%s\n' "$P_TEETH_WRAPPER" > "$tests/$P_TEETH_SIBLING" &&
         printf '\ntmux kill-server\n' >> "$tests/tmp-hygiene.sh"; }; then
    pbad "⑨ 无法在 ${1##*/} 副本准备同目录定义与裸调用（$tests）"
    exit 1
  fi
}

# 前提函数：<树根> → 打印不成立的原因（空 = 前提成立）。保留 P188 的运行时同源核对；
# 静态 lint 退回旧规则时，还需要在调用文件所在目录找到同名定义。
shape_teeth_premise() {
  local tree="$1"
  local shared="$tree/skills/teamsmith/scripts/lib/tmux-argv.sh"
  local sibling="$tree/skills/teamsmith/tests/$P_TEETH_SIBLING"
  grep -q 'tmux_iso_install_suite_guards' "$tree/skills/teamsmith/tests/smoke.sh" || {
    printf '%s' "那棵树里的 smoke.sh 没有安装套件壳（tmux_iso_install_suite_guards）"; return 0; }
  grep -q 'tmux_cls_scan' "$tree/skills/teamsmith/tests/lib/tmux-iso.sh" || {
    printf '%s' "那棵树里的套件前置没有引用共享分类器（tmux_cls_scan）"; return 0; }
  grep -q 'tmux_cls_scan' "$tree/skills/teamsmith/scripts/shim/tmux" || {
    printf '%s' "那棵树里的运行时闸门没有引用共享分类器（tmux_cls_scan）"; return 0; }
  [ -f "$sibling" ] && grep -Fxq -- "$P_TEETH_WRAPPER" "$sibling" || {
    printf '%s' "同目录样本 $P_TEETH_SIBLING 没有隔离的 tmux() 定义"; return 0; }
  [ -f "$shared" ] && grep -q 'tmux_cls_scan() {' "$shared" || {
    printf '%s' "那棵树里没有共享分类器（scripts/lib/tmux-argv.sh 缺失或没有本体）"; return 0; }
  return 0
}
P_TEETH="$(scratch_tree teeth product-only)"
shape_teeth_plant "$P_TEETH"
P_TEETH_PREMISE="$(shape_teeth_premise "$P_TEETH")"
if [ -z "$P_TEETH_PREMISE" ]; then
  pok "⑨ 牙齿一的前提：套件包装与运行时闸门共用分类器，裸调用所在目录的另一个文件定义了隔离的 tmux()"
else
  pbad "⑨ 牙齿一的前提不在：$P_TEETH_PREMISE，这条牙齿会因别的原因通过"
fi
# 前提本身的两向控制：保留同目录定义与裸调用，只移除共享分类器。
P_TEETH_CTRL="$(scratch_tree teethctrl product-only)"
shape_teeth_plant "$P_TEETH_CTRL"
rm -f "$P_TEETH_CTRL/skills/teamsmith/scripts/lib/tmux-argv.sh" || {
  pbad "⑨ 前提控制：无法从反向副本移除共享分类器"
  exit 1
}
P_TEETH_CTRL_WHY="$(shape_teeth_premise "$P_TEETH_CTRL")"
if [ -n "$P_TEETH_CTRL_WHY" ]; then
  pok "⑨ 前提控制：拿掉共享分类器 → 前提不成立并点名（$P_TEETH_CTRL_WHY）"
else
  pbad "⑨ 前提控制：拿掉共享分类器后前提仍成立（这条前提不读同源证据）"
fi
if nest "$P_TEETH" "$T/nest-teeth.log" --select 31; then
  pbad "⑨ 产品面树里出现裸 tmux 变更调用，§31 仍然绿（产品问题被吞了：判定没接在现场）"
else
  phas "⑨ 产品面树里的裸 tmux 调用照旧判红（RED 点名）" "$(cat "$T/nest-teeth.log")" "tmp-hygiene.sh"
  phas "⑨ 裸调用让 M28 判红（不是把整条检查记成跳过）" "$(cat "$T/nest-teeth.log")" "M28 真树有未隔离的 tmux 变更命令"
fi

# 牙齿一的**影子一**（P173，任务书更正里的要求）：把那棵树里的 lint 归属规则**改回「同目录互认」**
# （删掉 `return undef if $name eq 'tmux';` 那一行 = P173 之前的行为）→ 同一条植入又被记成「有隔离证据」、
# §31 判绿、**牙齿一随之变红**。它证明牙齿咬的是归属规则本身，而不是一条恒绿的装饰。
P_MUT="$(scratch_tree mutant product-only)"
shape_teeth_plant "$P_MUT"
MUT_LINT="$P_MUT/skills/teamsmith/tests/tmux-lint.pl"
# 变异 = 把 P173 那一改**整体退回去**：①删掉归属守卫那一行；②它自己的自检夹具也跟着退回旧期望
# （generic 跨文件包装在旧规则下就该是「净」）—— 这样变异体是一份**自洽**的旧实现，
# §31 的红只能来自归属规则本身，不会与「自检夹具红」搅在一起。
if ! { perl -0pi -e 's/\n    return undef if \$name eq '"'"'tmux'"'"';\n/\n/' "$MUT_LINT" &&
       perl -0pi -e 's/(\x27cross_file_generic_wrapper\x27,\s*"tmux kill-server\\n",\s*)1,/${1}0,/' "$MUT_LINT"; }; then
  pbad "⑨ 影子一：无法在私有副本退回归属规则及其自检期望"
  exit 1
fi
MUT_VERDICT="$(perl "$MUT_LINT" --root "$P_MUT/skills/teamsmith/tests" --list 2>/dev/null | grep 'tmp-hygiene.sh' | head -1)"
if grep -q "return undef if \$name eq 'tmux';" "$MUT_LINT"; then
  pbad "⑨ 影子一：归属规则没被改回去（守卫行还在）—— 这条控制空转了"
elif ! perl "$MUT_LINT" --selftest >/dev/null 2>&1; then
  pbad "⑨ 影子一：变异后的 lint 自检不绿（夹具没跟着退回去）—— §31 的红会来自自检而不是归属规则"
elif [ "${MUT_VERDICT%% *}" != "ok" ]; then
  pbad "⑨ 影子一：归属规则改回「同目录互认」后，植入的裸调用仍不是 ok（实际：${MUT_VERDICT:-无输出}）—— 变异没打对地方"
elif nest "$P_MUT" "$T/nest-mutant.log" --select 31; then
  pok "⑨ 影子一：归属规则改回「同目录互认」→ 同一条植入又被记成有隔离证据、§31 判绿 —— 牙齿一随之变红（牙齿真的咬在归属规则上）"
else
  pbad "⑨ 影子一：归属规则改回「同目录互认」后 §31 没有变回绿（$T/nest-mutant.log）—— 牙齿红的原因可能与归属规则无关"
fi

# 牙齿一的**影子二**（P173）：用 lint 自己的豁免机制（sha256 冻结 + 条数）把植入的调用记成豁免 → §31 的
# 判定必然变绿 —— 牙齿一必须**随之失去牙**（嵌套 run 退出 0）。这一条证明牙齿接在 §31 的判定上，
# 不是「嵌套 run 因为别的原因非零」；影子一证明的是「接在归属规则上」，两条合起来才把牙齿钉死。
# 清单里带一条**产品**路径，§31 就不走「豁免清单」前提跳过，而是带这份清单跑（同下面牙齿二的前提）。
P_SHADOW="$(scratch_tree shadow product-only)"
shape_teeth_plant "$P_SHADOW"
if ! P_SHADOW_SHA="$(sha256sum "$P_SHADOW/skills/teamsmith/tests/tmp-hygiene.sh" | cut -d' ' -f1)" ||
   ! { sed '/^[^#]/d' "$REAL_ROOT/skills/teamsmith/tests/tmux-lint-legacy.txt" &&
       printf '%s  1  skills/teamsmith/tests/tmp-hygiene.sh  # P173 影子：把植入的裸调用按 lint 自己的豁免机制记绿\n' \
         "$P_SHADOW_SHA"; } > "$P_SHADOW/skills/teamsmith/tests/tmux-lint-legacy.txt"; then
  pbad "⑨ 影子二：无法为私有副本写入植入调用的冻结哈希豁免"
  exit 1
fi
if nest "$P_SHADOW" "$T/nest-shadow.log" --select 31; then
  pok "⑨ 影子：lint 用豁免机制把植入的调用记绿 → 牙齿一随之失去牙（判定确实接在 §31 的 lint 上）"
else
  pbad "⑨ 影子：植入的调用已被 lint 豁免、§31 已判绿，牙齿却仍红（牙齿不是接在 §31 的判定上）"
fi

# 牙齿二：产品面树里的豁免清单若含**产品**路径，§31 不得享受「豁免清单」前提跳过（逐条检查的前提）
P_PRODENT="$(scratch_tree prodent product-only)"
{
  sed '/^[^#]/d' "$REAL_ROOT/skills/teamsmith/tests/tmux-lint-legacy.txt"
  printf '0000000000000000000000000000000000000000000000000000000000000000  1  skills/teamsmith/tests/tmp-hygiene.sh  # P148 控制：产品面路径不享受前提跳过\n'
} > "$P_PRODENT/skills/teamsmith/tests/tmux-lint-legacy.txt"
if nest "$P_PRODENT" "$T/nest-prodent.log" --select 31; then P_PRODENT_RC=0; else P_PRODENT_RC=$?; fi
peq "⑨ 清单含产品路径 → 不以「豁免清单」为由跳过（前提逐条成立才跳）" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-prodent.log" | grep -c '^  SKIP（条件不满足） M28 真树' || true)" "0"
peq "⑨ 清单含产品路径 → 那一轮 §31 的判定照旧（该条过时条目本身零命中，惰性、不判红）" "$P_PRODENT_RC" "0"
phas "⑨ 清单含产品路径 → M28 照旧带清单跑（不是跳过）" "$(cat "$T/nest-prodent.log")" "M28 真树：变更类 tmux 调用全部有隔离证据"

# ── ⑩ §58 signal-lint 的豁免清单：与 §31 同一契约（P176）────────────────────────────────
# P159 的 signal-lint 豁免清单（signal-lint-legacy.txt）冻结的同样是**内部面**历史包
# （docs/team/reports/*/pkg/**）：产品面检出里按前提跳过并点名，不再拿「清单里的文件不在了」判假红；
# 但清单里出现**产品**路径时不得跳过 —— 产品文件缺失照旧判红（影子：把逐条内部面判据删掉
# 就是「任何缺失即跳过」，同一条缺失必须被吞、§58 必须判绿 —— 牙齿随之失去牙）。
P_PO10="$(scratch_tree po10 product-only)"
nest "$P_PO10" "$T/nest-po10.log" --select 58 && P_PO10_RC=0 || P_PO10_RC=$?
peq "⑩ 产品面树 --select 58 退出 0（豁免清单不再假红）" "$P_PO10_RC" "0"
# P333：清单**零条**登记时这册账没有要裁决的条目（空集谈不上「注册的路径逐条不在」），§58 照旧带空清单跑
# lint（判的是完整扫描面），但不再打那条前提跳过、也不再声称证据层缺席。下面两条断言原先钉的正是那句被删的
# SKIP 与它点名的证据层 —— 期望翻成「不打这句话」，而跳过分支的正向影子见本节末尾的 po10shadow。
peq "⑩ 产品面：清单零条登记不算「无法裁决」——§58 不打那条前提跳过" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-po10.log" | grep -c '^  SKIP（条件不满足） 58 lint' || true)" "0"
pnot "⑩ 产品面：空清单不再说「豁免清单注册的路径逐条不在（冻结的证据层）」" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-po10.log")" "豁免清单注册的路径逐条不在（冻结的证据层）"
phas "⑩ 产品面：lint 照跑（不是把 58 整条记成跳过）" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-po10.log")" "✓ 58 lint 真树：仓库脚本/夹具没有按名字或模式选进程"
peq "⑩ 产品面：--select 58 的红数为 0" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-po10.log" | grep -c '^  ✗ ' || true)" "0"

# P333 影子（退役的是「空清单也算无法裁决」，不是「无法裁决」这条路）：上面那棵树是**零条**登记；这一棵给它
# 一条「落在内部面、且不在这棵树里」的登记 —— 那才是这一册账在检出里无法裁决，§58 必须照旧打那条 SKIP 并
# 点名证据层。清单里的历史条目全部剔除，只留用例自己声明的这一条（P226：scratch 树不吃环境里的账本归档）。
P_PO10SH="$(scratch_tree po10shadow internal)"
{ sed '/^[^#]/d' "$P_PO10SH/skills/teamsmith/tests/signal-lint-legacy.txt"
  printf '0000000000000000000000000000000000000000000000000000000000000000  1  docs/team/reports/P333-fixture/pkg/absent.sh  # fixture：内部面证据层里的历史包（不在检出里）\n'; } \
  > "$P_PO10SH/skills/teamsmith/tests/signal-lint-legacy.txt"
nest "$P_PO10SH" "$T/nest-po10shadow.log" --select 58 && P_PO10SH_RC=0 || P_PO10SH_RC=$?
peq "⑩ 影子：一条登记且都不在 → --select 58 退出 0" "$P_PO10SH_RC" "0"
phas "⑩ 影子：一条登记且都不在 → §58 照旧打那条前提跳过" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-po10shadow.log")" "SKIP（条件不满足） 58 lint 真树"
phas "⑩ 影子：跳过点名的前提是豁免清单的冻结对象（docs/team/reports/*/pkg/**）" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-po10shadow.log")" "豁免清单注册的路径逐条不在（冻结的证据层） docs/team/reports/*/pkg/** 在检出里不存在"

# ⑩ 内部树 + 清单里的文件都在（运行在 ⑨b：同一棵合成证据树、两册清单都按同一条文件重写）→ §58 照旧逐条
# 核对、打印 LEGACY，**不**按证据层缺席跳过（P222 的反向控制；产品面的跳过分支在上面）。P326：这一次
# run 与 §31 共用（`--select 31,58`），断言仍读 §58 自己的行。
# ⑩ 与 ⑨ 是同一次 run：整体退出码只在 ⑨ 那一行断言一次，这里不再重复（P326 返修）。
peq "⑩ 内部树 + 清单文件都在 → 不以「证据层缺席」为由跳过" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$lin" | grep -c '^  SKIP（条件不满足） 58 lint' || true)" "0"
phas "⑩ 内部树 + 清单文件都在 → signal-lint 照旧逐条核对（LEGACY 打印）" \
  "$(sed 's/\x1b\[[0-9;]*m//g' "$lin")" "LEGACY  docs/team/reports/P222-fixture/pkg/legacy.sh"

# 牙齿（P176）：清单里指向**产品面**的文件缺失（这里故意指向不存在的 skills/ 路径）→ 必须红并点名 ——
# 这是产品文件的问题，不是内部开发面前提；跳过只许发生在清单**每一条都落在内部面**上时。
P_TEETH10="$(scratch_tree teeth10 product-only)"
{
  sed '/^[^#]/d' "$REAL_ROOT/skills/teamsmith/tests/signal-lint-legacy.txt"
  printf '0000000000000000000000000000000000000000000000000000000000000000  1  skills/teamsmith/scripts/p176-no-such-product-file.sh  # P176 控制：清单指向缺失的产品面文件
'
} > "$P_TEETH10/skills/teamsmith/tests/signal-lint-legacy.txt"
if nest "$P_TEETH10" "$T/nest-teeth10.log" --select 58; then
  pbad "⑩ 清单指向缺失的产品面文件，§58 仍然绿（内面前提跳过被放宽成了「任何缺失即跳过」）"
else
  phas "⑩ 缺失的产品面条目照旧判红并点名该文件" "$(cat "$T/nest-teeth10.log")" "p176-no-such-product-file.sh"
  phas "⑩ 红的是 lint 的基线过期（清单里的文件不在了）" "$(cat "$T/nest-teeth10.log")" "清单里的文件不在了"
  peq "⑩ 缺失的产品面条目不得记成前提跳过" \
    "$(sed 's/\x1b\[[0-9;]*m//g' "$T/nest-teeth10.log" | grep -c '^  SKIP（条件不满足） 58 lint' || true)" "0"
fi

# 牙齿的影子（P176）：把「清单条目必须落在内部面」这一条删掉 = 放宽成「任何缺失即跳过」→ 同一棵树的
# 同一条产品面缺失被当成前提跳过、§58 判绿 —— 牙齿随之失去牙（证明红咬在逐条内部面判据上，不是别的）。
sed -i '/checkout_surface_path "\$_p159p"/d' "$P_TEETH10/skills/teamsmith/tests/smoke.sh"
if grep -q 'checkout_surface_path "\$_p159p"' "$P_TEETH10/skills/teamsmith/tests/smoke.sh"; then
  pbad "⑩ 影子：变异没打对地方（逐条内部面判据还在）"
elif nest "$P_TEETH10" "$T/nest-teeth10-shadow.log" --select 58; then
  pok "⑩ 影子：删掉逐条内部面判据（=「任何缺失即跳过」）→ 同一条产品面缺失被吞、§58 判绿（牙齿真咬在判据上）"
else
  pbad "⑩ 影子：放宽成「任何缺失即跳过」后 §58 仍红（$T/nest-teeth10-shadow.log）—— 红的原因可能不是逐条判据"
fi

# 反向「仍然有牙」（P176）：产品文件里种一条按名字选进程的调用 → 空清单下照旧判红并点名 file:line。
# 它证明「豁免清单按前提跳过」只免掉了那一册内部面账，lint 对**产品**文件的判定一条不少。
P_PLANT10="$(scratch_tree plant10 product-only)"
printf '\npkill -f p176-planted-marker\n' >> "$P_PLANT10/skills/teamsmith/tests/tmp-hygiene.sh"
if nest "$P_PLANT10" "$T/nest-plant10.log" --select 58; then
  pbad "⑩ 产品文件里种下的 pkill -f 没被抓到（空清单把 lint 的牙拔了）"
else
  phas "⑩ 产品文件里的 pkill -f 照旧判红并点名 file:line" "$(cat "$T/nest-plant10.log")" "tmp-hygiene.sh:"
fi

# ── ⑧ 真实树没有被任何夹具写过一个字节 ───────────────────────────────────────────────────
P_REAL_FP1="$(real_fp)"
if [ "$P_REAL_FP0" = "$P_REAL_FP1" ]; then
  pok "⑧ 真实树指纹前后一致（夹具只动 scratch 树）"
else
  pbad "⑧ 真实树被夹具改了（指纹 $P_REAL_FP0 → $P_REAL_FP1）—— 查穿软链的写入"
fi

printf '== 检出形状探针 == ok %d bad %d skip %d\n' "$P_OK" "$P_BAD" "$P_SKIP"
[ "$P_BAD" -eq 0 ] || exit 1
exit 0
