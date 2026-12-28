/**
 * teamsmith · 两端扩展共用的配置来源归属与简单字面读取。
 *
 * 纯函数模块：无副作用、无默认扩展入口、不经 `-e` 加载、不读项目流程 JSON、不改通知协议或投递状态。
 */
import { execFileSync } from 'node:child_process'
import { lstatSync, readFileSync, realpathSync, statSync } from 'node:fs'
import { basename, dirname, resolve } from 'node:path'

export type SrcVerdict = { ok: true; path: string } | { ok: false; reason: string }

type PathStat = { state: 'dir' | 'file' | 'other' | 'missing' | 'broken' | 'error'; real: string }

function inspectPath(p: string): PathStat {
  let st
  try { st = lstatSync(p) } catch (err: unknown) {
    const code = (err as { code?: string })?.code
    if (code === 'ENOENT') return { state: 'missing', real: '' }
    if (code === 'ENOTDIR' || code === 'ELOOP') return { state: 'broken', real: '' }
    return { state: 'error', real: '' }
  }
  if (st.isSymbolicLink()) {
    try {
      const r = realpathSync(p)
      const stReal = statSync(r)
      return { state: stReal.isDirectory() ? 'dir' : (stReal.isFile() ? 'file' : 'other'), real: r }
    } catch (err: unknown) {
      const code = (err as { code?: string })?.code
      if (code === 'ENOENT' || code === 'ENOTDIR' || code === 'ELOOP') return { state: 'broken', real: '' }
      return { state: 'error', real: '' }
    }
  }
  if (st.isDirectory()) {
    try { return { state: 'dir', real: realpathSync(p) } } catch { return { state: 'error', real: '' } }
  }
  try {
    const stR = statSync(p)
    if (stR.isFile()) return { state: 'file', real: realpathSync(p) }
  } catch { return { state: 'error', real: '' } }
  return { state: 'other', real: '' }
}

function realpathOrEmpty(p: string): string {
  return inspectPath(p).real
}
export { realpathOrEmpty }

type GitInfo = { gcd: string | null; failed: boolean }

/**
 * 两端共用的 Git 子进程环境副本：返回拷贝并去掉三项仓库定位覆盖变量（GIT_DIR、GIT_COMMON_DIR、GIT_WORK_TREE），
 * 绝不修改 Pi 的 process.env 或传入的原对象（非 git 子进程由调用方自行沿用原环境）。
 */
export function gitSubprocessEnv(base: Record<string, string | undefined> = process.env): Record<string, string | undefined> {
  const copy: Record<string, string | undefined> = { ...base }
  delete copy.GIT_DIR
  delete copy.GIT_COMMON_DIR
  delete copy.GIT_WORK_TREE
  return copy
}

/** 向上找最近的 .git 标记；区分真正不存在（ENOENT）与其它错误（权限/循环链接/IO → failed）。 */
export function gitCommonDirOf(startDir: string): GitInfo {
  let d = startDir
  for (;;) {
    const info = inspectPath(d)
    if (info.state === 'error') return { gcd: null, failed: true }
    if (info.state === 'dir') {
      const gitInfo = inspectPath(`${d.endsWith('/') ? d.slice(0, -1) : d}/.git`)
      if (gitInfo.state === 'error') return { gcd: null, failed: true }
      if (gitInfo.state !== 'missing') {
        // 发现 .git（正常文件/目录或指向有效目标的链接）：rev-parse 必须成功，失败一律按查询失败处理
        let out = ''
        try {
          out = execFileSync('git', ['-C', d, 'rev-parse', '--path-format=absolute', '--git-common-dir'],
            { encoding: 'utf8', timeout: 3000, stdio: ['ignore', 'pipe', 'pipe'], env: gitSubprocessEnv() }).trim()
        } catch {
          return { gcd: null, failed: true }
        }
        if (!out) return { gcd: null, failed: true }
        const gReal = realpathOrEmpty(out)
        return gReal ? { gcd: gReal, failed: false } : { gcd: null, failed: true }
      }
    } else if (info.state === 'missing') {
      // 该层目录确实不存在，继续向上查父目录
    }
    const p = dirname(d)
    if (p === d) break
    d = p
  }
  return { gcd: null, failed: false }
}

/** 归属判定：同时检查原位置（词法路径）与真实落点；任一属于另一 Git 公共目录或另一团队目录标准入口即拒。 */
export function sourceOwnership(root: string, candidate: string): SrcVerdict {
  const abs = resolve(candidate)
  let real = ''
  try {
    const st = statSync(abs)
    if (!st.isFile()) return { ok: false, reason: 'not-regular-file' }
    real = realpathSync(abs)
  } catch {
    return { ok: false, reason: 'missing-or-unreadable-or-broken-link' }
  }
  const selfG = gitCommonDirOf(root)
  if (selfG.failed || !selfG.gcd) return { ok: false, reason: 'self-git-identity-unavailable' }
  const selfGcd = selfG.gcd
  const rootReal = realpathOrEmpty(root)
  if (!rootReal) return { ok: false, reason: 'root-unresolvable' }

  for (const q of [abs, real]) {
    const tdir = dirname(q)
    const pdir = dirname(tdir)
    const g = gitCommonDirOf(tdir)
    if (g.failed) return { ok: false, reason: 'git-identity-query-failed' }
    if (g.gcd) {
      if (g.gcd !== selfGcd) return { ok: false, reason: 'foreign-git-repo' }
    } else {
      // 无 Git：若处于标准 <目录>/.pi/team/config.sh 位置且非本项目，判另一团队项目来源
      if (basename(tdir) === 'team' && basename(pdir) === '.pi' && basename(q) === 'config.sh') {
        const candRootDir = dirname(pdir)
        if (realpathOrEmpty(candRootDir) !== rootReal) return { ok: false, reason: 'foreign-teamsmith-dir' }
      }
    }
  }
  return { ok: true, path: abs }
}

/** 两端统一的简单字面 KEY=value 读取（不展开 $、不执行代码）：同一键重复出现或值非简单字面即失败。 */
export function readFlatLiterals(file: string, keys: string[]): { ok: true; values: Record<string, string> } | { ok: false; error: string } {
  const wanted = new Set(keys)
  const counts: Record<string, number> = {}
  const values: Record<string, string> = {}
  let text = ''
  try { text = readFileSync(file, 'utf8') } catch { return { ok: false, error: 'read-failed' } }
  for (const rawLine of text.split(/\r?\n/)) {
    const m = /^[ \t]*(TEAM_[A-Z0-9_]+)[ \t]*=[ \t]*(.*)$/.exec(rawLine)
    if (!m || !wanted.has(m[1])) continue
    const key = m[1]
    const rhs = m[2]
    let val: string | null = null
    let mm: RegExpExecArray | null = null
    if ((mm = /^'([^']*)'[ \t]*(#.*)?$/.exec(rhs))) val = mm[1]
    else if ((mm = /^"([^"`$]*)"[ \t]*(#.*)?$/.exec(rhs))) val = mm[1]
    else if ((mm = /^([^\s'"#$`]+)[ \t]*(#.*)?$/.exec(rhs))) val = mm[1]
    else if (/^([ \t]+#.*)?$/.test(rhs)) val = ''
    if (val === null) return { ok: false, error: `non-simple-literal:${key}` }
    counts[key] = (counts[key] ?? 0) + 1
    values[key] = val
  }
  for (const k of keys) {
    if ((counts[k] ?? 0) > 1) return { ok: false, error: `duplicate-literal:${k}` }
  }
  return { ok: true, values }
}

/** 启动窗口经环境前缀交付的来源标记（加载时写入）。 */
export type LaunchMarks = { main: string; file: string; real: string; session: string; docs: string; pm: string }

export function readLaunchMarks(env: Record<string, string | undefined> = process.env): LaunchMarks {
  return {
    main: env.TEAM_LAUNCH_CFG_MAIN ?? '',
    file: env.TEAM_LAUNCH_CFG_FILE ?? '',
    real: env.TEAM_LAUNCH_CFG_REAL ?? '',
    session: env.TEAM_LAUNCH_CFG_SESSION ?? '',
    docs: env.TEAM_LAUNCH_CFG_DOCS ?? '',
    pm: env.TEAM_LAUNCH_CFG_PM ?? '',
  }
}

export function hasLaunchMarks(m: LaunchMarks): boolean {
  return Boolean(m.main || m.file || m.real)
}

export type ResolvedSrc =
  | { ok: true; file: string; session: string; docsDir: string; pmWindow: string; via: 'launch' | 'pointer' | 'default' | 'inherited-fallback'; fallbackReason?: string }
  | { ok: false; refuseDefaultFallback: boolean; reason: string }

/** 两端共用的唯一选源函数（CLI team_load_config 同源判定，不读 config.json）：
 *  1) 有启动标记：核启动文件属于本主根、其原路径 realpath 仍为记录落点（删除/断链/改向一律拒绝，不回落），
 *     归属通过后用共用字面读三值并核与加载时记录的三值一致；任一项不符返回 refuseDefaultFallback=true。
 *  2) 无启动标记、仅环境 TEAM_CONFIG_FILE 指针：归属通过读该文件（外置读扁平字面值；主配置或其别名同样读扁平值缺省补齐）；
 *     归属不符 → refuseDefaultFallback=false（调用方按原 M46 忽略无关继承污染，不当作指定来源成功）。
 *  3) 两者都无：默认主配置（调用方沿用主配置原读取规则）。 */
export function resolveSelectedSource(root: string, envConfigFile: string, marks: LaunchMarks): ResolvedSrc {
  const rootReal = realpathOrEmpty(root)
  if (!rootReal) return { ok: false, refuseDefaultFallback: true, reason: 'project main root unresolvable' }

  if (hasLaunchMarks(marks)) {
    const mReal = realpathOrEmpty(marks.main)
    if (mReal !== rootReal) {
      return { ok: false, refuseDefaultFallback: true, reason: `launch marks belong to another main root (${marks.main}) != ${root}` }
    }
    const origReal = realpathOrEmpty(marks.file)
    if (!origReal || origReal !== marks.real) {
      return { ok: false, refuseDefaultFallback: true, reason: `launch config original path missing or retargeted (${marks.file} realpath=${origReal || 'none'} != recorded ${marks.real})` }
    }
    if (envConfigFile && resolve(envConfigFile) !== resolve(marks.file)) {
      const curEnvReal = realpathOrEmpty(envConfigFile)
      if (curEnvReal !== marks.real) {
        return { ok: false, refuseDefaultFallback: true, reason: `current TEAM_CONFIG_FILE (${envConfigFile}) differs from launch-delivered config (${marks.file})` }
      }
    }
    const own = sourceOwnership(root, marks.file)
    if (!own.ok) return { ok: false, refuseDefaultFallback: true, reason: `launch config ownership refused (${own.reason}): ${marks.file}` }
    const lit = readFlatLiterals(marks.file, ['TEAM_SESSION', 'TEAM_DOCS_DIR', 'TEAM_PM_WINDOW'])
    if (!lit.ok) return { ok: false, refuseDefaultFallback: true, reason: `${lit.error} in launch config ${marks.file}` }
    const s = lit.values.TEAM_SESSION ?? '', d = lit.values.TEAM_DOCS_DIR ?? '', p = lit.values.TEAM_PM_WINDOW ?? ''
    if (!s || !d || !p) return { ok: false, refuseDefaultFallback: true, reason: `launch config missing session/docs/pm literal in ${marks.file}` }
    if (s !== marks.session || d !== marks.docs || p !== marks.pm) {
      return { ok: false, refuseDefaultFallback: true, reason: `launch config values changed since load (${s}/${d}/${p} != recorded ${marks.session}/${marks.docs}/${marks.pm}): ${marks.file}` }
    }
    return { ok: true, file: marks.file, session: s, docsDir: resolve(root, d), pmWindow: p, via: 'launch' }
  }

  if (envConfigFile && envConfigFile.trim()) {
    const abs = resolve(envConfigFile.trim())
    const own = sourceOwnership(root, abs)
    if (!own.ok) {
      const confirmedForeign = own.reason === 'foreign-git-repo' || own.reason === 'foreign-teamsmith-dir'
      if (confirmedForeign) return defaultMain(root, 'inherited-fallback', `foreign pointer ${abs} (${own.reason})`)
      return { ok: false, refuseDefaultFallback: true, reason: `inherited pointer unavailable/unsafe (${own.reason}): ${abs}` }
    }
    const lit = readFlatLiterals(abs, ['TEAM_SESSION', 'TEAM_DOCS_DIR', 'TEAM_PM_WINDOW'])
    if (!lit.ok) return { ok: false, refuseDefaultFallback: true, reason: `${lit.error} in selected config ${abs}` }
    const s = lit.values.TEAM_SESSION ?? 'team', d = lit.values.TEAM_DOCS_DIR ?? 'docs/team', p = lit.values.TEAM_PM_WINDOW ?? 'pm'
    if (!s || !d || !p) return { ok: false, refuseDefaultFallback: true, reason: `selected config empty session/docs/pm literal in ${abs}` }
    return { ok: true, file: abs, session: s, docsDir: resolve(root, d), pmWindow: p, via: 'pointer' }
  }

  return defaultMain(root, 'default', '')
}

/** 默认主配置读取前统一核归属（普通默认与无关继承回退都走这里，不在扩展内各自直读）。 */
function defaultMain(root: string, via: 'default' | 'inherited-fallback', fallbackReason: string): ResolvedSrc {
  const defFile = resolve(root, '.pi/team/config.sh')
  const ownDef = sourceOwnership(root, defFile)
  if (!ownDef.ok) return { ok: false, refuseDefaultFallback: true, reason: `default main config ownership refused (${ownDef.reason}): ${defFile}` }
  return { ok: true, file: defFile, session: '', docsDir: '', pmWindow: '', via, ...(fallbackReason ? { fallbackReason } : {}) }
}

export type RootVerdict = { root: string; warning?: string; refusal?: string }

/** 主配置路径的文件状态：file（存在可读普通文件）/ absent（确实不存在且父链正常）/ broken（断链、目录、权限或非普通文件） */
function mainCfgState(p: string): { state: 'file' | 'absent' | 'broken'; reason: string } {
  const st = inspectPath(p)
  if (st.state === 'file') return { state: 'file', reason: 'ok' }
  if (st.state !== 'missing') return { state: 'broken', reason: `target-${st.state}` }
  // 目标路径报 missing：用同一个 inspectPath 逐层查父路径（父链上断链在直接查询父目录路径时会被 inspectPath 判 broken）
  let d = dirname(p)
  for (;;) {
    const ds = inspectPath(d)
    if (ds.state === 'broken' || ds.state === 'error') return { state: 'broken', reason: 'parent-link-broken' }
    if (ds.state !== 'missing') return { state: 'absent', reason: 'absent' }
    const par = dirname(d)
    if (par === d) return { state: 'absent', reason: 'absent' }
    d = par
  }
}

/**
 * 两端共用的项目根推导（design §2.4、M40、M46）：
 *  - 复用 gitCommonDirOf（其 gcd 已是验证过 realpath 的路径，failed 表示发现 .git 但查询失败或 IO/链接异常）：
 *    failed=true 一律明确拒绝（refusal 非空、root 为空），绝不因环境里有继承的 TEAM_ROOT 而转去另一项目。
 *  - gcd 非空：主工作树根取 dirname(gcd)（gcd 已 canonical，不再对 dirname 后路径做带回落的二次 realpath）。
 *    主 config.sh 存在时核归属且默认主件可由根归属承接（M46 外置继承指针交给 initConfigSource/readCfg 按原规则处理）；
 *    主 config.sh **真实缺失**（非断链/权限坏件）时，必须存在经 resolveSelectedSource 核实通过的外置所选来源
 *    （launch 或 pointer，不能是 inherited-fallback）才认该 Git 主根；坏主件与好主件明确区分，报明异常不静默。
 *  - 非 Git cwd（gcd=null 且 failed=false）：只有 TEAM_ROOT 自身就是真实 Git 主工作树根且来源可用时才采用，不向上借用父目录配置。
 */
export function resolveProjectRoot(cwd: string, env: Record<string, string | undefined> = process.env): RootVerdict {
  const envRootRaw = (env.TEAM_ROOT ?? '').trim()
  const envRoot = envRootRaw ? resolve(envRootRaw) : ''
  const marks = readLaunchMarks(env)
  const envCfg = env.TEAM_CONFIG_FILE || ''

  const main = gitCommonDirOf(cwd)
  if (main.failed) {
    return { root: '', refusal: `git identity query failed for cwd ${cwd} (corrupt or unreadable .git); refusing instead of falling back to another TEAM_ROOT` }
  }

  const usableSourceAtRoot = (root: string): { ok: boolean; silentEmpty?: boolean; refusal?: string } => {
    const defCfg = `${root.endsWith('/') ? root.slice(0, -1) : root}/.pi/team/config.sh`
    const ms = mainCfgState(defCfg)
    if (ms.state === 'broken') {
      return { ok: false, refusal: `main config.sh at ${defCfg} is broken (${ms.reason}), not absent; refusing project root` }
    }
    if (ms.state === 'file') {
      const own = sourceOwnership(root, defCfg)
      if (!own.ok) return { ok: false, refusal: `default main config.sh ownership refused (${own.reason}) at ${defCfg}` }
      return { ok: true }
    }
    const sel = resolveSelectedSource(root, envCfg, marks)
    if (sel.ok && sel.via !== 'inherited-fallback') return { ok: true }
    // 空普通 Git 仓库（未指定配置、无启动交付标记）：无团队项目特征 → 静默空根（不写日志、不建 state、不打 stderr）
    const hasExplicitSelection = Boolean(envCfg && envCfg.trim()) || Boolean(marks.main || marks.file)
    if (!hasExplicitSelection) return { ok: false, silentEmpty: true }
    return { ok: false, refusal: `configured/launched external source is not usable for ${root} (${sel.ok ? `via=${sel.via}` : sel.reason})` }
  }

  if (main.gcd) {
    const root = dirname(main.gcd)
    const chk = usableSourceAtRoot(root)
    if (!chk.ok) return chk.silentEmpty ? { root: '' } : { root: '', refusal: chk.refusal || 'root not a usable team project' }
    if (envRoot) {
      const envCanon = realpathOrEmpty(envRoot) || resolve(envRoot)
      const rootCanon = realpathOrEmpty(root) || resolve(root)
      if (envCanon !== rootCanon) {
        return { root, warning: `TEAM_IDENTITY_CONFLICT inherited TEAM_ROOT=${envRoot} != cwd-derived Git main root=${root}; using cwd-derived root` }
      }
    }
    return { root }
  }

  if (envRoot) {
    const erG = gitCommonDirOf(envRoot)
    if (erG.failed) return { root: '', refusal: `TEAM_ROOT git identity query failed: ${envRoot}` }
    if (erG.gcd) {
      const envRootCanon = realpathOrEmpty(envRoot) || resolve(envRoot)
      const envMainRoot = realpathOrEmpty(dirname(erG.gcd)) || dirname(erG.gcd)
      if (envRootCanon === envMainRoot) {
        const chk = usableSourceAtRoot(envMainRoot)
        if (chk.ok) return { root: envMainRoot }
        return chk.silentEmpty ? { root: '' } : { root: '', refusal: chk.refusal || 'TEAM_ROOT source not usable' }
      }
    }
  }
  return { root: '', refusal: `cwd ${cwd} is not inside a Git repository with a usable team config source and no verified TEAM_ROOT main root available` }
}
