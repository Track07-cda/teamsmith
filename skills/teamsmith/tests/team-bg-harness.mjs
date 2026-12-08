#!/usr/bin/env node
/**
 * teamsmith · team-bg 扩展的确定性夹具（M27）
 *
 *   <node|bun> team-bg-harness.mjs <skill>/extension/team-bg.ts [--keep]
 *
 * 为什么用「假 Pi 宿主」而不是真模型：本夹具要证的是**扩展自己的契约**——job 表、收割/未收割、
 * 合并成一条、账本行格式、日志有界、结果文本点名命令（P33：单行化 + 100 码点缩略）。这些都被接口
 * （registerTool / agent_settled / sendMessage）完全
 * 决定，用真模型只会把判据换成「模型有没有照着做」。真实的「唤醒一个空闲 pi 会话」由 E8 的 RPC 探针
 * 实证过（docs/team/reports/E8-verify/probes/），本夹具不重复付那份成本（模型调用 + 波动）。
 *
 * 隔离纪律（M7.2 的教训）：继承来的团队身份先清掉，TEAM_ROOT 显式指向临时仓库；每条断言都要求
 * 产物落在临时仓库里；跑完再对比**真实仓库** state/ 的前后快照（反向守卫）。
 *
 * 每个用例打印一行 `TEAM-BG-CASE PASS|FAIL <name> [:: detail]`，任一 FAIL → 退出码 1。
 */
import { execFileSync } from 'node:child_process'
import { copyFileSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'
import { tmpdir } from 'node:os'
import { join, resolve, basename } from 'node:path'

const args = process.argv.slice(2)
const keep = args.includes('--keep') || process.env.TEAM_BG_KEEP === '1'
// P159：--record-only 只跑「作业身份记录」用例，并**故意留着作业**（sleep 300）把 id/root 交给
// 调用方（门禁段接着跑 `team bg stop <id>`）——那是「记录 → 按记录停」的端到端衔接点。
const recordOnly = args.includes('--record-only')
const ext = args.find(a => !a.startsWith('--'))
if (!ext) {
  console.error('usage: team-bg-harness.mjs <path/to/team-bg.ts> [--keep]')
  process.exit(2)
}
const EXT = resolve(ext)

// ── 身份隔离：绝不继承调用者的团队身份与 tmux 身份 ──────────────────────────────
for (const key of Object.keys(process.env)) {
  if (/^(TEAM_|SMOKE_)/.test(key) || key === 'TMUX' || key === 'TMUX_PANE') delete process.env[key]
}

const sleep = (ms) => new Promise(r => setTimeout(r, ms))
const waitFor = async (fn, ms = 3000) => { const t = Date.now(); for (;;) { if (fn()) return true; if (Date.now() - t > ms) return false; await sleep(25) } }
let failures = 0
const check = (name, ok, detail = '') => {
  console.log(`TEAM-BG-CASE ${ok ? 'PASS' : 'FAIL'} ${name}${detail ? ` :: ${detail}` : ''}`)
  if (!ok) failures++
}

// ── 夹具仓库（有 .pi/team/config.sh 的 git 仓库；findRoot 走 git 主工作树那一支）────────
const TMP = mkdtempSync(join(tmpdir(), 'teamsmith-bg-'))
const ROOT = join(TMP, 'repo')
mkdirSync(ROOT, { recursive: true })
process.env.TEAM_ROOT = ROOT
if (!keep && !recordOnly) process.on('exit', () => { try { rmSync(TMP, { recursive: true, force: true }) } catch {} })
try { execFileSync('git', ['init', '-q', '-b', 'main', ROOT], { stdio: 'ignore' }) } catch {}
mkdirSync(join(ROOT, '.pi/team'), { recursive: true })
writeFileSync(join(ROOT, '.pi/team/config.sh'), 'TEAM_PROJECT="bg-harness"\n')
const STATE = join(ROOT, '.pi/team/state')

// ── 反向守卫：真实仓库 state/ 前后快照 ────────────────────────────────────────
const REAL_REPO = resolve(EXT, '../../..') // <repo>/skills/teamsmith/extension/team-bg.ts
const snapshot = (dir) => {
  if (!existsSync(dir)) return 'absent'
  const walk = (d) => readdirSync(d, { withFileTypes: true }).sort((a, b) => a.name.localeCompare(b.name)).flatMap(e =>
    e.isDirectory() ? walk(join(d, e.name)) : [`${join(d, e.name)}:${statSync(join(d, e.name)).size}:${statSync(join(d, e.name)).mtimeMs}`])
  return walk(dir).join('\n')
}
const REAL_STATE = join(REAL_REPO, '.pi/team/state')
const REAL_BEFORE = snapshot(REAL_STATE)

// ── 假 Pi 宿主 ────────────────────────────────────────────────────────────────
const sent = []
const tools = {}
const handlers = {}
const api = {
  on: (name, fn) => { (handlers[name] ||= []).push(fn) },
  registerTool: (def) => { tools[def.name] = def },
  registerCommand: () => {},
  sendMessage: (msg, opts) => { sent.push({ msg, opts }) },
  getAllTools: () => Object.keys(tools),
}
const emit = async (name, ...rest) => { for (const fn of handlers[name] ?? []) await fn(...rest) }
let sessionIdle = true
const ctx = { cwd: ROOT, isIdle: () => sessionIdle, sessionManager: { getSessionId: () => 's4-session' } }
const turnStart = () => emit('agent_start', {}, ctx)
const turnEnd = () => emit('agent_settled', {}, ctx)

if (!existsSync(EXT)) {
  check('import', false, `extension missing: ${EXT}`)
  console.log('TEAM-BG-HARNESS FAIL (extension missing — this is the pre-M27 shape)')
  process.exit(1)
}
let factory
try {
  // Isolate the writer from tmux here; §41 checks the real tmux/process proof.
  const fixture = join(TMP, 'publisher'), copy = join(fixture, 'extension/team-bg.ts')
  mkdirSync(join(fixture, 'extension'), { recursive: true })
  mkdirSync(join(fixture, 'scripts'))
  copyFileSync(EXT, copy)
  const socket = join(TMP, 'fake-socket')
  if (!recordOnly) {
    process.env.TMUX = `${socket},12345,0`
    process.env.TMUX_PANE = '%1'
  }
  writeFileSync(join(fixture, 'scripts/team'), `printf '%s\\n' 'project=${ROOT}' 'worktree=${ROOT}' 'seat=dev' 'pid=${process.pid}' 'pane=%1' 'session=$1' 'server=12345' 'socket=${socket}' 'boot=test' 'start=1'\n`)
  factory = (await import(pathToFileURL(copy).href)).default
} catch (error) {
  check('import', false, String(error?.stack ?? error))
  console.log('TEAM-BG-HARNESS FAIL (import)')
  process.exit(1)
}
factory(api)
check('factory registers team_bg_run', typeof tools.team_bg_run?.execute === 'function')
check('factory registers team_bg_wait', typeof tools.team_bg_wait?.execute === 'function')
check('factory starts no session resource (no ledger before any job)', !existsSync(join(STATE, 'bg.log')))
check('session_start / session_shutdown hooks registered',
  (handlers.session_start ?? []).length > 0 && (handlers.session_shutdown ?? []).length > 0)
await emit('session_start', { reason: 'startup' }, ctx)

const run = async (command, name) => {
  const res = await tools.team_bg_run.execute('call-run', { command, name }, null, null, ctx)
  const text = String(res?.content?.[0]?.text ?? '')
  const id = /job ([^ ]+) started/.exec(text)?.[1]
  check(`run ${name} returns id+pid inside the fixture root`,
    !!id && /pid \d+/.test(text) && String(res?.details?.log ?? '').startsWith(ROOT), `id=${id}`)
  return { id, log: String(res?.details?.log ?? ''), pid: Number(res?.details?.pid ?? 0), text }
}
const wait = async (id, timeout_ms) => String((await tools.team_bg_wait.execute('call-wait', { id, timeout_ms }, null)).content[0].text)
const ledger = () => existsSync(join(STATE, 'bg.log')) ? readFileSync(join(STATE, 'bg.log'), 'utf8').trim().split('\n') : []
const settledCounts = () => ledger().map(l => Number(/ settled-with-unharvested=(\d+)/.exec(l)?.[1] ?? -1))

// ── P159 · 作业身份记录（state/bg/<id>.job）的读取与断言 ───────────────────────────
// 契约：扩展在**返回 job id 之前**落盘 id/pid/pgid/start/cwd/log/cmd；`team bg stop` 只按这份
// 记录里的 (pid, 启动时间指纹) 停作业。判据全部从**真文件**与 **/proc** 读回，不看扩展内部变量。
const recordOf = (id) => join(STATE, 'bg', `${id}.job`)
const readRecord = (id) => {
  const f = recordOf(id)
  if (!existsSync(f)) return {}
  return Object.fromEntries(readFileSync(f, 'utf8').trim().split('\n').filter(Boolean).map(l => {
    const i = l.indexOf('=')
    return [l.slice(0, i), l.slice(i + 1)]
  }))
}
const procStatFields = (pid) => {
  let stat = ''
  try { stat = readFileSync(`/proc/${pid}/stat`, 'utf8') } catch { return {} }
  const rest = stat.slice(stat.lastIndexOf(')') + 1).trim().split(/\s+/)
  return { pgid: rest[2] ?? '', start: rest[19] ?? '' }
}
const checkJobRecord = (id, pid, expectedCmd, tag) => {
  const rec = recordOf(id)
  check(`${tag} the job record exists`, existsSync(rec), rec)
  const f = readRecord(id)
  const st = procStatFields(pid)
  const live = existsSync(`/proc/${pid}`)
  check(`${tag} record id/pid match the live process`, f.id === id && Number(f.pid) === pid && live,
    JSON.stringify({ id: f.id, pid: f.pid, live }))
  check(`${tag} record pgid is the live pid's process group (detached spawn ⇒ pgid == pid)`,
    f.pgid !== '' && f.pgid === st.pgid, `record=${f.pgid} proc=${st.pgid} pid=${pid}`)
  check(`${tag} record start is the /proc/<pid>/stat start-time fingerprint`,
    f.start !== '' && f.start === st.start, `record=${f.start} proc=${st.start}`)
  check(`${tag} record carries cwd/log/cmd`, f.cwd === ROOT && String(f.log).startsWith(`${STATE}/bg/`) && f.cmd === expectedCmd,
    JSON.stringify({ cwd: f.cwd, log: f.log, cmd: f.cmd }))
  return f
}

// --record-only：起一个**真作业**（sleep 300，真扩展真 spawn），断言记录，然后把 id/根交给调用方，
// 自己**不退临时根、不杀作业**。调用方按 `team bg stop` 停它 —— 记录与停止两头都用真东西。
if (recordOnly) {
  const { id, pid } = await run('sleep 300', 'p159-record')
  checkJobRecord(id, pid, 'sleep 300', 'S13')
  console.log(`TEAM-BG-RECORD id=${id} pid=${pid} root=${ROOT} record=${recordOf(id)} state=${STATE}`)
  console.log(failures === 0 ? 'TEAM-BG-HARNESS OK' : `TEAM-BG-HARNESS FAIL (${failures})`)
  console.log(`fixture: ${TMP}`)
  process.exit(failures === 0 ? 0 : 1)
}

// ── S1：未收割 → 空闲时被唤醒（合并窗口后一条消息） ─────────────────────────────
{
  const { id } = await run('sleep 0.4; echo S1-DONE', 's1')
  await turnStart(); await turnEnd() // 回合在作业还在跑时结束
  check('S1 no wake before the job exits', sent.length === 0, `sent=${sent.length}`)
  await sleep(1500)
  const wake = sent[0]
  check('S1 unharvested job wakes the idle agent exactly once', sent.length === 1, `sent=${sent.length}`)
  check('S1 wake is a followUp with triggerTurn', wake?.opts?.triggerTurn === true && wake?.opts?.deliverAs === 'followUp',
    JSON.stringify(wake?.opts ?? {}))
  check('S1 wake names the job and its exit code',
    String(wake?.msg?.content ?? '').includes(id) && String(wake?.msg?.content ?? '').includes('exit=0'))
  const waited = await wait(id)
  check('S1 harvest returns the result inline', waited.includes('exit=0') && waited.includes('S1-DONE'))
  await sleep(500)
  check('S1 harvested job stays silent afterwards', sent.length === 1, `sent=${sent.length}`)
}

// ── S2：已收割 → 静默（#689 第 1 条） ─────────────────────────────────────────
{
  const { id } = await run('sleep 0.2; echo S2-DONE', 's2')
  const waited = await wait(id) // 阻塞等到结束并收割
  check('S2 wait harvests a running job', waited.includes('exit=0') && waited.includes('S2-DONE'))
  const before = sent.length
  await turnStart(); await turnEnd()
  await sleep(800)
  check('S2 harvested job never wakes the agent',
    sent.length === before && !sent.slice(before).some(m => String(m?.msg?.content ?? '').includes(id)),
    `sent ${before} -> ${sent.length}`)
}

// ── S3：空闲时多条同时完成 → 合并成一条 ───────────────────────────────────────
{
  const before = sent.length
  const { id: a } = await run('sleep 0.15; echo M1', 'm1')
  const { id: b } = await run('sleep 0.2; echo M2', 'm2')
  await sleep(1500)
  const merged = sent.slice(before)
  check('S3 two jobs finishing together produce exactly one message', merged.length === 1, `messages=${merged.length}`)
  const body = String(merged[0]?.msg?.content ?? '')
  check('S3 the merged message names both jobs', body.includes(a) && body.includes(b) && /2 background job/.test(body))
  check('S3 merged wake is followUp+triggerTurn',
    merged[0]?.opts?.triggerTurn === true && merged[0]?.opts?.deliverAs === 'followUp')
  // 礼貌的 agent 被唤醒后会把结果收割掉（也证明「先通知后收割」这条路通）
  check('S3 both notified jobs can still be harvested inline',
    (await wait(a)).includes('M1') && (await wait(b)).includes('M2'))
}

// ── S4：agent 跑着时完成 → 等 settled 再合并投递（不插队） ─────────────────────
const workFile = join(STATE, 'panel-work')
const work = () => existsSync(workFile) ? readFileSync(workFile, 'utf8') : ''
const value = () => /^value=(.*)$/m.exec(work())?.[1]
function instanceHost(implementation) {
  const hooks = {}
  implementation({ ...api, on: (name, fn) => { (hooks[name] ||= []).push(fn) }, registerTool: () => {} })
  return async (name, event = {}) => { for (const fn of hooks[name] ?? []) await fn(event, ctx) }
}
async function intermediate(host) {
  await host('tool_execution_end', {}, ctx)
  await host('agent_end', {}, ctx)
  return value() === 'busy'
}
{
  const before = sent.length
  check('S4 initialized worker publishes idle', value() === 'idle')
  const opening = work()
  await emit('before_agent_start', {}, ctx)
  await emit('before_agent_start', {}, ctx) // Failed preparation: no start or settle follows.
  check('S4 preparation including failure without settlement stays idle', value() === 'idle' && work() === opening)
  await turnStart()
  check('S4 actual start publishes busy', value() === 'busy')
  check('S4 intermediate end keeps busy', await intermediate(emit))
  const busy = work()
  await turnStart()
  check('S4 continuation does not replace busy evidence', value() === 'busy' && work() === busy)
  const { id: a } = await run('sleep 0.15; echo N1', 'n1')
  const { id: b } = await run('sleep 0.2; echo N2', 'n2')
  await sleep(800) // 两条都在回合内结束
  check('S4 nothing is delivered while the agent is running', sent.length === before, `sent=${sent.length}`)
  await turnEnd()
  const merged = sent.slice(before)
  check('S4 settle delivers one merged message', merged.length === 1, `messages=${merged.length}`)
  const body = String(merged[0]?.msg?.content ?? '')
  check('S4 merged message names both jobs', body.includes(a) && body.includes(b))
  await wait(a); await wait(b) // 收尾：清掉未收割状态
  check('S4 final settlement publishes idle', value() === 'idle')
  await turnStart()
  check('S4 abort is not inferred from intermediate end', await intermediate(emit))
  await emit('agent_settled', { aborted: true }, ctx)
  check('S4 aborted settlement publishes idle', value() === 'idle')

  // Change only the display's boundary in a private copy. Run the same assertion
  // against that copy, then restore the original implementation and assert again.
  const copy = join(TMP, 'publisher/extension/team-bg.ts')
  const original = readFileSync(copy, 'utf8')
  const changed = original.replace("    publishWork('update', 'idle')\n", '')
    .replace("  pi.on('agent_settled'", "  pi.on('agent_end', () => publishWork('update', 'idle'))\n\n  pi.on('agent_settled'")
  const mutant = join(TMP, 'publisher/extension/intermediate.ts')
  try {
    writeFileSync(mutant, changed)
    const shadow = instanceHost((await import(pathToFileURL(mutant).href)).default)
    await shadow('session_start'); await shadow('agent_start')
    const busyBefore = value()
    const staysBusy = await intermediate(shadow)
    check('S4 private source flip makes “intermediate end keeps busy” FAIL', changed !== original && busyBefore === 'busy' && !staysBusy && value() === 'idle',
      `start=${busyBefore} intermediate=${value()}`)
    await shadow('session_shutdown')
  } finally { rmSync(mutant, { force: true }) }
  await emit('session_start', {}, ctx); await turnStart()
  check('S4 restored source: intermediate end keeps busy', await intermediate(emit))
  await turnEnd()
}

// ── S5：账本格式（state/bg.log：每回合一行 settled-with-unharvested=<n>） ───────
{
  const lines = ledger()
  const iso = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z /
  check('S5 every ledger line starts with an ISO timestamp', lines.length > 0 && lines.every(l => iso.test(l)),
    `${lines.length} lines`)
  const settled = lines.filter(l => / settled-with-unharvested=\d+( |$)/.test(l))
  const counts = settledCounts().filter(n => n >= 0)
  check('S5 settled lines report the unharvested count', counts.includes(1), `counts=${counts.join(',')}`)
  check('S5 settled line 0 after the harvested job', counts.includes(0), `counts=${counts.join(',')}`)
  check('S5 settled-with-unharvested=2 while two jobs wait', counts.includes(2), `counts=${counts.join(',')}`)
  check('S5 job detail is appended for unharvested jobs',
    settled.some(l => /jobs=[^ ]+:(running|exit-?\d+)/.test(l)), settled.find(l => l.includes('jobs=')) ?? '(none)')
  check('S5 wake lines carry count+ids', lines.some(l => / wake count=2 ids=[^ ]+,[^ ]+/.test(l)))
}

// ── S6：日志有界（截断留尾段）+ 收割结果内联 ──────────────────────────────────
{
  process.env.TEAM_BG_LOG_MAX_BYTES = '4096'
  const { id, log } = await run("head -c 60000 /dev/zero | tr '\\0' x; echo TAIL-MARKER-S6", 'big')
  const waited = await wait(id)
  const size = existsSync(log) ? statSync(log).size : -1
  check('S6 log stays under the cap', size > 0 && size <= 4096, `bytes=${size}`)
  const body = existsSync(log) ? readFileSync(log, 'utf8') : ''
  check('S6 truncation keeps the tail', body.includes('TAIL-MARKER-S6') && body.includes('[team-bg] truncated'))
  check('S6 harvest reports the truncation and the tail', waited.includes('exit=0') && waited.includes('TAIL-MARKER-S6') && waited.includes('[team-bg] truncated'))
}

// ── S12：结果里点名命令（P33：单行化 + 100 码点缩略；details.cmd 原样） ────────
// 用户反馈（P33）：结果里只有 job id/pid/log，看不出「我到底跑的是什么命令」。契约（P33 任务书）：
// ① 文本里有 `cmd: <命令>`；② **单行化**（换行/连串空白 → 一格），多行命令也要一眼能读；
// ③ 超过 100 个**码点**缩略加 `…`，按码点切（不许把 CJK/代理对劈成半个 —— P28 的字节切会造非法
//    UTF-8）；④ `details.cmd` 原样、不缩略；⑤ 收割回执（running / finished 两种形状）同样点名。
{
  const cmdLine = (text) => text.split('\n').find(l => l.startsWith('  cmd:')) ?? '(no cmd line)'
  const utf8RoundTrip = (s) => new TextDecoder().decode(new TextEncoder().encode(s))

  // ① 短命令：文本点名 + details 原样（且作业照常跑）
  const shortCmd = 'echo P33-SHORT'
  const r1 = await tools.team_bg_run.execute('call-p33-short', { command: shortCmd, name: 'p33-short' }, null, null, ctx)
  const t1 = String(r1?.content?.[0]?.text ?? '')
  check('S12 short command is named in the result text', t1.includes(`cmd: ${shortCmd}`), cmdLine(t1))
  check('S12 details.cmd is the short command verbatim', r1?.details?.cmd === shortCmd, JSON.stringify(r1?.details?.cmd ?? null))
  check('S12 the named short command still runs', (await wait(String(r1?.details?.id ?? ''))).includes('P33-SHORT'))

  // ② 长命令（>100 码点、含 CJK 与代理对）：前 100 码点 + …，末字完整，尾部被丢弃，details 原样
  const longCmd = `${'命令'.repeat(45)}🚀${'令'.repeat(20)} DROP-ME-TAIL` // 124 码点（125 UTF-16 单元）
  const expected100 = `${'命令'.repeat(45)}🚀${'令'.repeat(9)}` // 恰好 100 码点
  const r2 = await tools.team_bg_run.execute('call-p33-long', { command: longCmd, name: 'p33-long' }, null, null, ctx)
  const t2 = String(r2?.content?.[0]?.text ?? '')
  const shown = cmdLine(t2).slice('  cmd: '.length)
  check('S12 long command is truncated at the 100th code point + ellipsis',
    shown === `${expected100}…`,
    `codepoints=${Array.from(shown).length} tail=${JSON.stringify(Array.from(shown).slice(-3).join(''))}`)
  check('S12 truncation drops the tail and never splits a code point (valid UTF-8)',
    !shown.includes('DROP-ME-TAIL') && Array.from(shown).length === 101 && utf8RoundTrip(t2) === t2,
    `tail-leak=${shown.includes('DROP-ME-TAIL')} roundtrip=${utf8RoundTrip(t2) === t2}`)
  check('S12 details.cmd stays verbatim (untruncated) for the long command',
    r2?.details?.cmd === longCmd, `codepoints=${Array.from(String(r2?.details?.cmd ?? '')).length}`)
  await wait(String(r2?.details?.id ?? ''))

  // ③ 带换行的命令：文本里是单行（无换行），details 仍原样，作业仍按原文跑
  const multiCmd = 'echo P33-MULTI-A\necho P33-MULTI-B\t   \n    echo P33-MULTI-C'
  const r3 = await tools.team_bg_run.execute('call-p33-multi', { command: multiCmd, name: 'p33-multi' }, null, null, ctx)
  const t3 = String(r3?.content?.[0]?.text ?? '')
  check('S12 multiline command is single-lined in the result text',
    multiCmd.includes('\n') && cmdLine(t3) === '  cmd: echo P33-MULTI-A echo P33-MULTI-B echo P33-MULTI-C',
    JSON.stringify(cmdLine(t3)))
  check('S12 details.cmd keeps the multiline command verbatim', r3?.details?.cmd === multiCmd)
  check('S12 the multiline job still runs as written (all three echoes)', (await wait(String(r3?.details?.id ?? ''))).includes('P33-MULTI-C'))

  // ④ 收割回执的两种形状（finished / still running）也同样点名命令
  const r4 = await tools.team_bg_run.execute('call-p33-receipt', { command: 'echo P33-RECEIPT', name: 'p33-receipt' }, null, null, ctx)
  const finished = await wait(String(r4?.details?.id ?? ''))
  check('S12 the harvest receipt (finished) names the command too',
    finished.includes(`  cmd: echo P33-RECEIPT`), cmdLine(finished))
  const r5 = await tools.team_bg_run.execute('call-p33-running', { command: 'sleep 2; echo P33-RUNNING-DONE', name: 'p33-running' }, null, null, ctx)
  const running = await wait(String(r5?.details?.id ?? ''), 0) // timeout_ms=0 → 立刻回 running 形状
  check('S12 the harvest receipt (still running) names the command too',
    running.includes('still running') && running.includes('  cmd: sleep 2; echo P33-RUNNING-DONE'), cmdLine(running))
  await wait(String(r5?.details?.id ?? '')) // 收尾：收割，别再叫
}

// ── S11：worktree 会话的产物落在**自己的 worktree**（M30 修正：不得用 git-common-dir）──
// 现场（M30）：worker 在 worktree 里把门禁放后台跑，日志却写进了主工作树的 .pi/team/state/bg/ ——
// 门禁自己的 stdout 里带着各段夹具的名字，于是下一次 M16 隔离断言把它当成「夹具泄漏进真实账本」。
// 判据：工具返回的 log 路径 + 真实文件 + 账本行 + 唤醒消息里的路径，全部落在 worktree 侧；
// 共享根（主工作树）不得收到这个作业的任何痕迹。
{
  try { execFileSync('git', ['-C', ROOT, 'add', '-A'], { stdio: 'ignore' }) } catch {}
  // M47: a runner/container has no global git identity — pass one explicitly, or the commit
  // (and with it the linked worktree below) silently never happens and S11 goes red.
  try {
    execFileSync('git', ['-C', ROOT, '-c', 'user.email=harness@teamsmith', '-c', 'user.name=harness', 'commit', '-qm', 'fixture'], { stdio: 'ignore' })
  } catch {}
  const WT = join(TMP, 'wt')
  let wtOk = true
  try { execFileSync('git', ['-C', ROOT, 'worktree', 'add', '-b', 'wt-branch', WT], { stdio: 'ignore' }) } catch { wtOk = false }
  const ctxWt = { cwd: WT }
  check('S11 fixture: linked worktree with its own .pi/team/config.sh',
    wtOk && existsSync(join(WT, '.pi/team/config.sh')), `wt=${WT}`)

  // ① 立刻能看出日志落在哪：工具返回的路径必须是 worktree 侧
  const res = await tools.team_bg_run.execute('call-wt', { command: 'echo WT-JOB-DONE', name: 'wt' }, null, null, ctxWt)
  const log = String(res?.details?.log ?? '')
  const id = String(res?.details?.id ?? '')
  check('S11 a worktree session writes its job log inside the worktree', log.startsWith(`${WT}/.pi/team/state/bg/`), `log=${log}`)
  check('S11 the shared root does not receive that job log', !!log && !existsSync(join(ROOT, '.pi/team/state/bg', basename(log))))
  check('S11 worktree job can still be harvested inline', (await wait(id)).includes('WT-JOB-DONE'))

  // ② 账本 + 唤醒消息里的路径同样在 worktree 侧（回合在 worktree 里结束）
  const before = sent.length
  const un = await tools.team_bg_run.execute('call-wt2', { command: 'sleep 0.3; echo WT-UNHARVESTED', name: 'wt2' }, null, null, ctxWt)
  const id2 = String(un?.details?.id ?? '')
  const log2 = String(un?.details?.log ?? '')
  await emit('agent_settled', {}, ctxWt)
  const woke = await waitFor(() => sent.length > before, 4000)
  check('S11 unharvested worktree job still wakes the session', woke, `messages=${sent.length - before}`)
  const wakeBody = String(sent.at(-1)?.msg?.content ?? '')
  check('S11 the wake names the worktree-side log', wakeBody.includes(log2) && log2.startsWith(WT),
    wakeBody.split('\n').filter(l => l.includes('log=')).join(' | '))
  const ledgerWt = existsSync(join(WT, '.pi/team/state/bg.log')) ? readFileSync(join(WT, '.pi/team/state/bg.log'), 'utf8') : ''
  const ledgerShared = existsSync(join(ROOT, '.pi/team/state/bg.log')) ? readFileSync(join(ROOT, '.pi/team/state/bg.log'), 'utf8') : ''
  check('S11 the session ledger line lands in the worktree', ledgerWt.includes(`jobs=${id2}:`), `ledger lines=${ledgerWt.split('\n').filter(Boolean).length}`)
  check('S11 the shared root ledger has no line for that job', !ledgerShared.includes(id2), `shared lines=${ledgerShared.split('\n').filter(Boolean).length}`)
  await wait(id2)   // 收尾：收割，别再叫
}

// ── S7：session 级 job 表（shutdown 清空；detached 作业不被杀） ────────────────
{
  const t0 = Date.now()
  const { id, pid } = await run('sleep 5; echo NEVER-HARVESTED', 's7')
  const elapsed = Date.now() - t0
  check('S7 team_bg_run returns immediately while the job runs', elapsed < 1500, `${elapsed}ms`)
  const status = await wait(id, 0)
  check('S7 timeout_ms=0 just reports that it is still running', /still running/.test(status))
  const oldOwner = work()
  const successor = instanceHost(factory)
  sessionIdle = false
  await successor('session_start', { reason: 'reload' })
  const newOwner = work()
  check('S7 proven new owner invalidates the previous value even without idle evidence', newOwner !== oldOwner && value() === '')
  await turnStart()
  check('S7 replaced owner cannot publish', work() === newOwner)
  await emit('session_shutdown', { reason: 'quit' }, ctx)
  check('S7 replaced owner cannot revoke its successor', work() === newOwner)
  await successor('session_shutdown')
  check('S7 current owner revokes on shutdown', !existsSync(workFile))
  let threw = false
  try { await wait(id) } catch { threw = true }
  check('S7 session_shutdown clears the job table (old ids are unknown)', threw)
  let alive = false
  try { process.kill(pid, 0); alive = true } catch { alive = false }
  check('S7 the detached job survives session_shutdown', alive, `pid=${pid}`)
  try { process.kill(pid, 'SIGKILL') } catch {}
}

// ── S13：作业身份记录在返回 id 之前落盘（P159：pid + 启动时间指纹 + 组）────────────────
// 为什么：`team bg stop` 的全部依据就是这份记录（pid 会被复用，所以还要启动时间指纹）。
{
  const { id, pid } = await run('sleep 2; echo S13-DONE', 's13')
  checkJobRecord(id, pid, 'sleep 2; echo S13-DONE', 'S13')
  check('S13 the recorded job can still be harvested inline', (await wait(id)).includes('S13-DONE'))
}

// ── 反向守卫：真实仓库 state/ 未被触碰 ───────────────────────────────────────
{
  const after = snapshot(REAL_STATE)
  check('reverse guard: the real repo state/ is untouched', after === REAL_BEFORE,
    after === REAL_BEFORE ? '' : 'real state/ changed during the harness')
}

console.log(failures === 0 ? 'TEAM-BG-HARNESS OK' : `TEAM-BG-HARNESS FAIL (${failures})`)
console.log(`fixture: ${keep || process.env.TEAM_BG_KEEP === '1' ? TMP : '(removed)'}`)
process.exit(failures === 0 ? 0 : 1)
