#!/usr/bin/env node
// P442 private real Pi + private tmux + controlled loopback provider. No live team, credentials or model.
import assert from 'node:assert/strict'
import { createServer } from 'node:http'
import { spawn, spawnSync } from 'node:child_process'
import { once } from 'node:events'
import { appendFileSync, chmodSync, cpSync, existsSync, mkdirSync, readFileSync, readdirSync, renameSync, rmSync, writeFileSync } from 'node:fs'
import { constants } from 'node:os'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { setImmediate as immediate, setTimeout as delay } from 'node:timers/promises'

const tests = dirname(fileURLToPath(import.meta.url)), skill = dirname(tests)
// Direct Node calls (including the recovery entry) use the same owner as the shell.
if (!process.env._P442_WORK) {
  const owner = spawn('bash', [join(tests, 'remind-tool-real.sh'), ...process.argv.slice(2)], {
    env: { ...process.env, _P442_NODE: process.execPath }, stdio: 'inherit',
  })
  for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, () => owner.kill(signal))
  const [code, signal] = await once(owner, 'exit')
  process.exit(code ?? 128 + constants.signals[signal])
}

let stopSignal
for (const signal of ['SIGINT', 'SIGTERM']) process.on(signal, () => { stopSignal ??= signal })
function checkStop() {
  if (stopSignal) process.exit(128 + constants.signals[stopSignal])
}
async function stopPoint() {
  // Cross a poll turn even if the command returned in an I/O callback before this turn's check phase.
  await immediate()
  await immediate()
  checkStop()
}
async function runSync(bin, args, options) {
  checkStop()
  try { return spawnSync(bin, args, options) }
  finally { await stopPoint() }
}

const selection = (process.argv.find(a => a.startsWith('--select='))?.slice(9) ?? 'pm,large,identity,doctor').split(',')
const { _P442_WORK: temporary, _P442_EVIDENCE: evidence, _P442_SOCKET: socket, _P442_PATH: privatePath,
  _P442_PI: pi, _P442_SCENES: launchedScenes } = process.env
console.log(`remind-tool-real: pi=${pi}`)
mkdirSync(join(temporary, 'driver-home'))
const base = { HOME: join(temporary, 'driver-home'), PATH: privatePath, LANG: 'C.UTF-8',
  TERM: 'xterm-256color', USER: process.env.USER ?? 'fixture', LOGNAME: process.env.LOGNAME ?? 'fixture', TMPDIR: temporary }
const sh = value => `'${value.replaceAll("'", "'\\''")}'`
async function command(bin, args, options = {}) {
  const result = await runSync(bin, args, { encoding: 'utf8', env: base, ...options })
  assert.equal(result.error, undefined, `${bin}: ${result.error}`)
  assert.equal(result.status, 0, `${bin} ${args.join(' ')}: ${result.stderr}\n${result.stdout}`)
  return result.stdout
}
const tmux = (...args) => command('tmux', ['-S', socket, '-f', '/dev/null', ...args])
const json = path => JSON.parse(readFileSync(path, 'utf8'))
const jsonl = path => existsSync(path) ? readFileSync(path, 'utf8').trim().split('\n').filter(Boolean).map(line => JSON.parse(line)) : []
const snapshot = state => json(join(state, 'reminders/state.json'))
const events = info => jsonl(join(info.dir, 'events.jsonl'))
const requests = info => jsonl(join(info.dir, 'requests.jsonl'))
const plans = new Map()
let server, passed = 0, failed = 0
async function until(test, label) {
  const end = Date.now() + 90000 // Fixture watchdog, not a product latency claim.
  let last
  for (;;) {
    checkStop()
    try { if (test()) return } catch (e) { last = e } // A snapshot/process may not exist on the first poll.
    if (Date.now() > end) throw new Error(`watchdog: ${label}: ${last?.message ?? 'condition stayed false'}`)
    await delay(50)
  }
}
function sse(res, { text = '', tool = null, name }) {
  res.writeHead(200, { 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-cache', Connection: 'keep-alive' })
  const emit = (delta, finish = null) => res.write(`data: ${JSON.stringify({ id: `p442-${name}`, object: 'chat.completion.chunk',
    created: 1, model: 'controlled', choices: [{ index: 0, delta, finish_reason: finish }] })}\n\n`)
  emit({ role: 'assistant', content: '' })
  if (text) emit({ content: text })
  if (tool) {
    emit({ tool_calls: [{ index: 0, id: `p442-call-${tool.n}`, type: 'function',
      function: { name: tool.name ?? 'team_remind', arguments: JSON.stringify(tool.input) } }] }, 'tool_calls')
  } else emit({}, 'stop')
  res.end('data: [DONE]\n\n')
}
server = createServer(async (req, res) => {
  let raw = ''; for await (const chunk of req) raw += chunk
  const body = JSON.parse(raw), name = req.url.split('/')[1], plan = plans.get(name)
  if (!plan) { res.writeHead(404); res.end(); return }
  checkStop()
  const n = plan.requests++
  appendFileSync(join(plan.dir, 'requests.jsonl'), JSON.stringify(body) + '\n')
  if (n === (plan.gateN ?? 0) && plan.gate) await plan.gate
  checkStop()
  await plan.respond({ body, n, res, plan })
})
await new Promise(resolve => server.listen(0, '127.0.0.1', resolve))
checkStop()
const port = server.address().port
async function publishLaunch(info) {
  const source = `source ${sh(join(info.skill, 'scripts/lib/common.sh'))}; source ${sh(join(info.skill, 'scripts/lib/cmd-config.sh'))}; team_load_config; team_pm_metadata_publish p442-${info.name}`
  await command('bash', ['-c', source], { cwd: info.root, env: info.env })
}
async function startRegistered(info, omitReminder) {
  // As in recovery, respawn inherits the private tmux session environment, not the Bash caller's.
  for (const [key, value] of Object.entries(info.env)) await tmux('set-environment', '-t', info.session, key, value)
  // The no-entry control omits just the quoted -e argument; team_pm_start still owns the launch and all PID proof.
  const omitEntry = omitReminder ? `
    printf -v omit ' -e %q ' "$TEAM_SKILL_DIR/extension/team-remind.ts"
    [[ "$launch" == *"$omit"* ]] || { printf 'Reminder entry not found in PM launch\\n' >&2; return 1; }
    launch="\${launch/"$omit"/ }"
  ` : ''
  const source = `source ${sh(join(info.skill, 'scripts/lib/common.sh'))} && source ${sh(join(info.skill, 'scripts/lib/cmd-config.sh'))} && team_load_config || exit $?
    eval "$(declare -f team_pm_launch_cmd | sed '1s/team_pm_launch_cmd/render_pm_launch/')" || exit $?
    team_pm_launch_cmd() {
      local launch omit
      launch="$(render_pm_launch "$@")" || return
      ${omitEntry}
      printf '%s\\n' "$launch" > ${sh(join(info.dir, 'launch.txt'))} || return
      printf '%s' "$launch"
    }
    team_pm_start
    rc=$?
    printf 'outcome=%s rc=%s\\n' "$TEAM_PM_START_OUTCOME" "$rc"
    [ "$rc" -eq 0 ] || exit "$rc"
    [ "$TEAM_PM_START_OUTCOME" = started ]`
  const result = await runSync('bash', ['-c', source], { cwd: info.root,
    env: { ...info.env, TMUX: `${socket},${info.serverPid},0`, TMUX_PANE: info.pane }, encoding: 'utf8' })
  const output = (result.stdout ?? '') + (result.stderr ?? '')
  writeFileSync(join(info.dir, 'formal-start.txt'), output)
  const diag = join(info.state, 'pm-launch-failed.log')
  if (existsSync(diag)) cpSync(diag, join(info.dir, 'pm-launch-failed.log'))
  assert.equal(result.error, undefined, `${info.name}: ${result.error}`)
  assert.equal(result.status, 0, `${info.name} formal PM launch: ${output}`)
}
async function doctor(info) {
  const result = await runSync('bash', [join(info.skill, 'scripts/team'), '--root', info.root, 'doctor'],
    { cwd: info.root, env: { ...info.env, TMUX: `${socket},${info.serverPid},0`, TMUX_PANE: info.pane }, encoding: 'utf8' })
  const output = result.stdout + result.stderr
  writeFileSync(join(info.dir, `doctor-${Date.now()}.txt`), output)
  return output
}
async function start(name, respond, opts = {}) {
  checkStop()
  const dir = join(evidence, name), root = join(temporary, name), home = join(root, 'home'), state = join(root, '.pi/team/state'), config = join(root, '.pi/team/config.sh')
  for (const path of [dir, home, join(home, '.pi/agent')]) mkdirSync(path, { recursive: true })
  const runSkill = opts.skillCopy ? join(root, 'skill') : skill
  if (opts.skillCopy) cpSync(skill, runSkill, { recursive: true })
  if (opts.mutate) opts.mutate(runSkill)
  writeFileSync(join(home, '.pi/agent/settings.json'), JSON.stringify({ retry: { enabled: false }, compaction: { enabled: false } }))
  await command('git', ['init', '-q', '-b', 'main'], { cwd: root })
  const session = `p442-${name}`, fixture = join(tests, 'fixtures/remind-tool-provider.ts')
  const extra = `--offline --no-extensions --no-skills --no-context-files -e ${sh(fixture)}`
  await command('bash', [join(skill, 'scripts/team'), 'init', '--no-skills', '--session', session,
    '--agents', 'dev', '--vcs', 'local', '--gates', 'true', '--pm-model', 'p442/controlled',
    '--task-models', 'routine=p442/controlled analysis=p442/controlled verify=p442/controlled code=p442/controlled'], { cwd: root, env: base })
  writeFileSync(join(dir, 'config.generated.sh'), readFileSync(config))
  for (const path of [state, join(root, 'docs/team/tasks'), join(root, 'docs/team/inbox'), join(root, 'docs/team/outbox')]) mkdirSync(path, { recursive: true })
  const prompt = join(state, 'pm-prompt.md'); writeFileSync(prompt, `CASE ${name}\n`)
  const env = { ...base, HOME: home, PI_CODING_AGENT_DIR: join(home, '.pi/agent'), P442_EVIDENCE: dir,
    P442_ENDPOINT: `http://127.0.0.1:${port}/${name}/v1`, TEAM_REMIND_POLL_MS: '200',
    TEAM_PI_BIN: pi, TEAM_PM_EXTRA_PI_ARGS: extra, ...(opts.env ?? {}) }
  const manualLaunch = ['ordinary', 'worker'].includes(opts.invalid)
  const receiptPath = manualLaunch ? 'home/.fixture-pi.pid' : '.pi/team/state/pm.pid.spawn'
  const spawnReceipt = join(root, receiptPath)
  const info = { name, dir, root, home, state, config, session, env, skill: runSkill, pane: '', spawnReceipt, done: join(dir, 'done') }
  let launch
  if (manualLaunch) {
    let cwd = root
    if (opts.invalid === 'worker') {
      cwd = join(root, 'worker'); writeFileSync(join(root, 'README'), 'fixture'); await command('git', ['add', 'README'], { cwd: root })
      await command('git', ['-c', 'user.name=fixture', '-c', 'user.email=fixture@example.invalid', 'commit', '-qm', 'fixture'], { cwd: root })
      await command('git', ['worktree', 'add', '-q', '--detach', cwd, 'HEAD'], { cwd: root })
    }
    // These two cases bypass team_pm_launch_cmd; record the same pre-exec PID for cleanup.
    launch = `cd ${sh(cwd)} && printf '%s\\n' "$$" > ${sh(spawnReceipt)} && exec ${sh(pi)} --provider p442 --model controlled -e ${sh(join(runSkill, 'extension/team-remind.ts'))} ${extra} @${sh(prompt)}`
  } else if (!opts.formalStart) {
    const sourceScript = `source ${sh(join(runSkill, 'scripts/lib/common.sh'))}; source ${sh(join(runSkill, 'scripts/lib/cmd-config.sh'))}; team_load_config; team_pm_launch_cmd ${sh(prompt)} ${sh(spawnReceipt)}`
    launch = await command('bash', ['-c', sourceScript], { cwd: root, env })
  }
  // Mutate after computing the directed launch so its environment still belongs to the real pane.
  // The extension then rejects the changed file, matching a live config edit rather than a forged launch.
  if (opts.configure) opts.configure(config)
  if (opts.earlierHandler) {
    const watcher = join(runSkill, 'extension/team-inbox-watch.ts')
    const earlier = join(runSkill, 'tests/fixtures/remind-adversarial-delay.ts')
    assert(launch.includes(`-e ${watcher}`), 'the real PM launch names the production watcher')
    launch = launch.replace(`-e ${watcher}`, `-e ${earlier} -e ${watcher}`)
  }
  const checkLaunch = cmd => {
    if (!opts.invalid) assert.equal((cmd.match(/extension\/team-remind\.ts/g) ?? []).length, 1, 'one directed Reminder extension')
  }
  if (!opts.formalStart) {
    writeFileSync(join(dir, 'launch.txt'), launch + '\n')
    checkLaunch(launch)
  }
  let release
  const gate = opts.deferFirstResponse ? new Promise(resolve => { release = resolve }) : null
  plans.set(name, { requests: 0, dir, state, respond, gate })
  const window = opts.invalid === 'forged' ? 'not-pm' : 'pm'
  await tmux('new-session', '-d', '-s', session, '-n', window, '-c', root, 'sleep 600')
  await tmux('set-option', '-t', session, 'remain-on-exit', 'on')
  const pane = (await tmux('display-message', '-p', '-t', `${session}:${window}`, '#{pane_id}')).trim(); info.pane = pane
  info.serverPid = (await tmux('display-message', '-p', '-t', pane, '#{pid}')).trim()
  const launchError = join(dir, 'launch-stderr.txt')
  const trackLaunch = () => appendFileSync(launchedScenes, `${name}\t${receiptPath}\n`)
  let launchExited = () => existsSync(info.done)
  // Tell the owner before requesting either launch, even if Pi has not logged session_start.
  if (opts.formalStart) {
    trackLaunch()
    await startRegistered(info, opts.invalid === 'no-entry')
    checkLaunch(readFileSync(join(dir, 'launch.txt'), 'utf8'))
    // Formal launch has no launch.sh/done file. Detect early exit by the PID it actually registered.
    const pid = readFileSync(join(state, 'pm.pid'), 'utf8').trim()
    launchExited = () => !existsSync(`/proc/${pid}`)
  } else {
    const script = join(root, 'launch.sh')
    const assignments = Object.entries(env).map(([key, value]) => `export ${key}=${sh(value)};`).join('\n')
    writeFileSync(script, `#!/usr/bin/env bash\n${assignments}\nunset TEAM_ROOT TEAM_MAIN_ROOT TEAM_CONFIG_FILE TEAM_STATE_DIR\nbash -c ${sh(launch)} 2>${sh(launchError)}\nrc=$?; printf '%s\\n' "$rc" >${sh(info.done)}\nsleep 600\n`)
    trackLaunch()
    await tmux('respawn-pane', '-k', '-t', pane, `bash ${sh(script)}`)
  }
  await until(() => existsSync(join(dir, 'session-start')) || launchExited(), `${name} session_start`)
  if (launchExited() && !existsSync(join(dir, 'session-start'))) {
    const output = await tmux('capture-pane', '-p', '-t', pane, '-S', '-')
    writeFileSync(join(dir, 'launch-output.txt'), output)
    const rc = opts.formalStart ? await tmux('display-message', '-p', '-t', pane, '#{pane_dead_status}') : readFileSync(info.done, 'utf8')
    const stderr = opts.formalStart ? '' : readFileSync(launchError, 'utf8')
    throw new Error(`${name} Pi exited before session_start: rc=${rc.trim()}\n${stderr}${output}`)
  }
  if (!opts.formalStart && !['ordinary', 'worker', 'forged', 'no-entry'].includes(opts.invalid)) await publishLaunch(info)
  if (release) release()
  if (opts.invalid === 'no-entry' && release) release()
  const tick = async () => {
    if (['ordinary', 'worker', 'forged', 'no-entry'].includes(opts.invalid)) return
    await stopPoint()
    await runSync(process.execPath, [join(runSkill, 'scripts/remind-tick.mjs'), '--root', root, '--state-dir', state,
      '--pulse-started', new Date().toISOString(), '--json'], { cwd: root, env, stdio: 'ignore' })
  }
  const armTicker = () => setInterval(tick, 250)
  info.ticker = opts.pauseTicker ? null : armTicker()
  info.armTicker = () => { if (!info.ticker) info.ticker = armTicker() }
  return info
}
async function stopPi(info) {
  clearInterval(info.ticker)
  if (!existsSync(info.done)) {
    const pid = Number(readFileSync(join(info.dir, 'session-start'), 'utf8').trim())
    const alive = () => { try { process.kill(pid, 0); return true } catch { return false } }
    await tmux('send-keys', '-t', info.pane, '-l', '/p442-control stop'); await tmux('send-keys', '-t', info.pane, 'Enter')
    // team_pm_start does not use launch.sh, so it has no `done` receipt. Wait for either
    // that receipt or the actual process exit; a stuck private fixture is killed by its recorded pid.
    for (let n = 0; n < 200 && !existsSync(info.done) && alive(); n++) {
      await delay(50)
      checkStop()
    }
    if (!existsSync(info.done) && alive()) {
      console.error(`CLEANUP ${info.name}: graceful shutdown did not exit; killing private Pi pid ${pid}`)
      process.kill(pid, 'SIGKILL')
    }
    await until(() => existsSync(info.done) || !alive(), `${info.name} process reaped`)
  }
}
async function stop(info) {
  const alive = await runSync('tmux', ['-S', socket, '-f', '/dev/null', 'has-session', '-t', info.session], { env: base, encoding: 'utf8' })
  if (alive.status === 0) {
    await stopPi(info)
    await tmux('kill-session', '-t', info.session)
  } else clearInterval(info.ticker)
}
async function team(info, args, label = 'team') {
  const result = await runSync('bash', [join(info.skill, 'scripts/team'), '--root', info.root, ...args], {
    cwd: info.root, env: { ...info.env, TMUX: `${socket},${info.serverPid},0`, TMUX_PANE: info.pane }, encoding: 'utf8' })
  writeFileSync(join(info.dir, `${label}.txt`), (result.stdout ?? '') + (result.stderr ?? ''))
  return result
}
async function recover(info) {
  // tmux respawn inherits the private server's environment, not spawnSync's. Publish the same
  // controlled fixture environment the initial launch.sh supplied explicitly.
  for (const [key, value] of Object.entries(info.env)) await tmux('set-environment', '-t', info.session, key, String(value))
  const source = `source ${sh(join(info.skill, 'scripts/lib/common.sh'))}; source ${sh(join(info.skill, 'scripts/lib/cmd-config.sh'))}; source ${sh(join(info.skill, 'scripts/lib/cmd-remind.sh'))}; team_load_config; team_remind_recovery`
  const result = await runSync('bash', ['-c', source], { cwd: info.root,
    env: { ...info.env, TMUX: `${socket},${info.serverPid},0`, TMUX_PANE: info.pane }, encoding: 'utf8' })
  writeFileSync(join(info.dir, `recovery-${Date.now()}.txt`), (result.stdout ?? '') + (result.stderr ?? ''))
  return result
}
async function control(info, action) {
  await tmux('send-keys', '-t', info.pane, '-l', `/p442-control ${action}`)
  await tmux('send-keys', '-t', info.pane, 'Enter')
}
async function hardStop(info) {
  const pid = Number(readFileSync(join(info.dir, 'session-start'), 'utf8').trim())
  assert(Number.isSafeInteger(pid) && pid > 1, `real Pi pid in ${info.name}`)
  process.kill(pid, 'SIGKILL')
  await until(() => existsSync(info.done), `${info.name} hard death`)
}
async function restartDirect(info) {
  // An outstanding intent is deliberately not eligible for team_remind_recovery (that path never
  // resends). Restart the same stopped PM through the production prompt-free start primitive instead.
  rmSync(info.done, { force: true })
  delete info.env.P444_KILL_AT
  for (const [key, value] of Object.entries(info.env)) await tmux('set-environment', '-t', info.session, key, String(value))
  const script = join(info.root, 'launch.sh')
  writeFileSync(script, readFileSync(script, 'utf8').replace(/^export P444_KILL_AT=.*;$/m, 'unset P444_KILL_AT;'))
  const before = events(info).filter(e => e.type === 'session_start').length
  const source = `source ${sh(join(info.skill, 'scripts/lib/common.sh'))}; source ${sh(join(info.skill, 'scripts/lib/cmd-config.sh'))}; team_load_config; TEAM_REMINDER_ONLY_RECOVERY=1 team_pm_start`
  const result = await runSync('bash', ['-c', source], { cwd: info.root,
    env: { ...info.env, TMUX: `${socket},${info.serverPid},0`, TMUX_PANE: info.pane }, encoding: 'utf8' })
  writeFileSync(join(info.dir, `restart-${Date.now()}.txt`), (result.stdout ?? '') + (result.stderr ?? ''))
  assert.equal(result.status, 0, `prompt-free restart after death: ${result.stdout}${result.stderr}`)
  await until(() => events(info).filter(e => e.type === 'session_start').length > before && !existsSync(info.done),
    `${info.name} restart after death`)
}
async function restartForeign(info) {
  await hardStop(info)
  rmSync(info.done, { force: true })
  const before = events(info).filter(e => e.type === 'session_start').length
  const oldSession = events(info).filter(e => e.type === 'session_start').at(-1).sessionId
  const launch = readFileSync(join(info.dir, 'launch.txt'), 'utf8').trim()
    .replace(' -c --offline', ' --offline').replace(/ @\S*pm-prompt\.md\s*$/, '')
  const script = join(info.root, 'launch-foreign.sh')
  const assignments = Object.entries(info.env).map(([key, value]) => `export ${key}=${sh(value)};`).join('\n')
  writeFileSync(script, `#!/usr/bin/env bash\n${assignments}\nunset TEAM_ROOT TEAM_MAIN_ROOT TEAM_CONFIG_FILE TEAM_STATE_DIR\nbash -c ${sh(launch)} 2>${sh(join(info.dir, 'launch-stderr.txt'))}\nrc=$?; printf '%s\\n' "$rc" >${sh(info.done)}\nsleep 600\n`)
  // The old Pi has exited. Do not let its receipt stand in for a replacement still starting.
  rmSync(info.spawnReceipt, { force: true })
  await tmux('respawn-pane', '-k', '-t', info.pane, `bash ${sh(script)}`)
  await until(() => events(info).filter(e => e.type === 'session_start').length > before &&
    events(info).filter(e => e.type === 'session_start').at(-1).sessionId !== oldSession, 'actual foreign process/session')
}
async function addReal(info, message, key, label = 'add-adversarial') {
  const args = ['remind', 'add', '--after', '1s', '--message', message]
  if (key) args.push('--key', key)
  const result = await team(info, args, label)
  assert.equal(result.status, 0, `${label}: ${result.stdout}${result.stderr}`)
}
function lastBatch(info) { return snapshot(info.state).batches.at(-1) }
function replayPayload(info, name = 'replay') {
  const event = events(info).find(e => e.type === 'delay_enter' && e.message?.customType === 'team-reminder')
  assert(event?.message?.content && event.message.details?.members, 'a real earlier-handler event supplied the replay payload')
  const file = join(info.dir, `${name}.json`)
  writeFileSync(file, JSON.stringify(event.message))
  return file
}
async function replay(info, file, label) {
  const sends = events(info).filter(e => e.type === 'fixture_send').length
  await control(info, `send ${file}`)
  await until(() => events(info).filter(e => e.type === 'fixture_send').length > sends, `${label} actual Pi send`)
}
async function test(name, body) {
  try { await body(); await stopPoint(); console.log(`PASS real Pi ${name}`); passed++ }
  catch (e) { await stopPoint(); failed++; console.error(`FAIL real Pi ${name}: ${e.stack}`) }
}
async function workStatusReplay() {
  const name = 'work-status', root = join(temporary, name), dir = join(evidence, name)
  const home = join(root, 'home'), state = join(root, '.pi/team/state'), wt = join(root, '.worktrees/dev')
  const session = 'p442-work-status', sid = 'p527-assigned-session', cli = join(skill, 'scripts/team')
  const fixture = join(tests, 'fixtures/remind-tool-provider.ts'), releaseJob = join(root, 'release-job')
  for (const path of [dir, join(home, '.pi/agent')]) mkdirSync(path, { recursive: true })
  const env = { ...base, HOME: home, PI_CODING_AGENT_DIR: join(home, '.pi/agent'), P442_EVIDENCE: dir,
    P442_ENDPOINT: `http://127.0.0.1:${port}/${name}/v1`, P527_WORK_STATUS: '1', TEAM_PI_BIN: pi,
    TEAM_STATE_DIR: state, TEAM_EXTRA_PI_ARGS: `--offline --no-extensions --no-skills --no-context-files -e ${sh(fixture)}` }
  const here = { cwd: root, env }
  const git = (...args) => command('git', args, here)
  const timeline = (type, details = {}) => appendFileSync(join(dir, 'timeline.jsonl'), JSON.stringify({ type, at: Date.now(), ...details }) + '\n')
  writeFileSync(join(home, '.pi/agent/settings.json'), JSON.stringify({ retry: { enabled: false }, compaction: { enabled: false } }))
  await git('init', '-q', '-b', 'main')
  await command('bash', [cli, 'init', '--no-skills', '--session', session, '--agents', 'dev', '--vcs', 'local',
    '--gates', 'true', '--pm-model', 'p442/controlled', '--task-models', 'routine=p442/controlled analysis=p442/controlled verify=p442/controlled'], here)
  const clean = 'Private worker fixture\n'
  writeFileSync(join(root, 'README.md'), clean)
  appendFileSync(join(root, '.gitignore'), '\n.pi/\n')
  await git('add', 'README.md', '.gitignore')
  await git('-c', 'user.name=fixture', '-c', 'user.email=fixture@example.invalid', 'commit', '-qm', 'work-status fixture')
  await git('worktree', 'add', '-qb', 'wrk', wt, 'HEAD')
  mkdirSync(state, { recursive: true })
  writeFileSync(join(state, 'panel.conf'), 'lang=en\npage=1\nactivity=0\n')
  const prompt = join(root, 'docs/team/tasks/P527.md')
  writeFileSync(prompt, '# Private P527 work-status replay\n')
  const source = ['common', 'cmd-config', 'cmd-agents'].map(f => `source ${sh(join(skill, `scripts/lib/${f}.sh`))}`).join(' && ')
  const prepare = `${source} && team_load_config &&
    team_dispatch_prepare_record dev P527 ${sh(prompt)} ${sh(wt)} wrk p442/controlled explicit explicit routine ${sh(sid)} p527-launch 0 fresh provider,model,session_id`
  await command('bash', ['-c', prepare], here)
  assert(!existsSync(join(state, 'dev.env')) && existsSync(join(state, 'dev.pending')))
  cpSync(join(state, 'dev.pending'), join(dir, 'assignment-pending.txt'))

  const initialPrompt = 'P527_INITIAL_WORK', exitPrompt = 'P527_EXIT_WHILE_BUSY'
  const jobTool = { n: 0, name: 'team_bg_run', input: { name: 'p527-hold', cwd: root,
    command: `while [ ! -f ${sh(releaseJob)} ]; do sleep 0.1; done` } }
  const requestKind = body => {
    // History can contain both the first prompt and the reload notice, even
    // after /resume. Only the last message is this request's input.
    const last = body?.messages?.at(-1)
    if (last?.role === 'tool' && last.tool_call_id === `p442-call-${jobTool.n}`) return 'follow-up'
    if (last?.role !== 'user') return undefined
    const text = typeof last.content === 'string' ? last.content :
      (last.content ?? []).filter(block => block.type === 'text').map(block => block.text).join('\n')
    if (text === initialPrompt) return 'initial'
    if (text === exitPrompt) return 'exit'
    if (text.startsWith('[teamsmith] skill 已重载')) return 'reload'
    return undefined
  }
  const gates = Object.fromEntries(['initial', 'follow-up', 'exit'].map(kind => {
    let resolve
    const promise = new Promise(release => { resolve = release })
    return [kind, { promise, resolve }]
  }))
  plans.set(name, { requests: 0, dir, respond: async ({ body, n, res }) => {
    const kind = requestKind(body)
    if (kind !== 'reload') {
      if (!gates[kind]) { res.writeHead(409); res.end(`unexpected fixture request ${n + 1}`); return }
      await gates[kind].promise
    }
    if (res.destroyed) return // Escape or fixture termination closed the outstanding model request.
    const tool = kind === 'initial' ? jobTool : null
    sse(res, { name, tool, text: tool ? '' : kind === 'reload' ? 'private fixture acknowledged reload' : 'private fixture released' })
  } })
  const info = { name, root, dir, env, state, skill, session }
  const panelEnv = { ...env }
  delete panelEnv.P527_WORK_STATUS
  const exports = values => Object.entries(values).map(([key, value]) => `export ${key}=${sh(value)};`).join('\n')
  await tmux('new-session', '-d', '-s', session, '-n', 'dev', '-c', wt, '-x', '210', '-y', '34', 'sleep 600')
  await tmux('set-window-option', '-t', `${session}:dev`, 'remain-on-exit', 'on')
  const facts = async () => (await tmux('list-panes', '-t', `${session}:dev`, '-F', '#{pane_id} #{pane_pid} #{pane_dead} #{pid}')).trim().split(' ')
  const [pane, , , serverPid] = await facts()
  Object.assign(info, { pane, serverPid })
  const directEnv = { ...env, TMUX: `${socket},${serverPid},0`, TMUX_PANE: pane }
  const snap = join(wt, '.pi/team/state/panel-work')
  const starts = () => events(info).filter(e => e.type === 'session_start')
  const stat = pid => {
    const text = readFileSync(`/proc/${pid}/stat`, 'utf8')
    return text.slice(text.lastIndexOf(')') + 2).split(' ')
  }
  const alive = identity => {
    try { const fields = stat(identity.pid); return fields[19] === identity.start && !['Z', 'X', 'x'].includes(fields[0]) }
    catch (e) { if (e.code === 'ENOENT' || e.code === 'ESRCH') return false; throw e }
  }
  const capture = target => tmux('capture-pane', '-p', '-t', target)
  const frame = async (target, label, ...needles) => {
    const file = join(dir, `${label}.frame`)
    const prefix = `tmux -S ${sh(socket)} -f /dev/null`
    const script = `source ${sh(join(tests, 'lib/pty-wait.sh'))}
      pty_cap() { ${prefix} capture-pane -p -t ${sh(target)}; }
      pty_wait_frame "$@"`
    await command('bash', ['-c', script, '_', file, label, ...needles], { env: { ...base, PTY_SCENE_DIR: dir } })
    return readFileSync(file, 'utf8')
  }
  const typed = async (text, label) => {
    await tmux('send-keys', '-t', pane, '-l', text)
    await frame(pane, `${label}-input`, text)
    await tmux('send-keys', '-t', pane, 'Enter')
  }
  const launch = async (label, omitPublisher) => {
    const output = await command('bash', ['-c', `${source} && team_load_config &&
      team_identity_env_prefix ${sh(wt)} && printf '\\n' &&
      team_agent_launch_cmd dev ${sh(sid)} ${sh(wt)} ${sh(prompt)} p442/controlled`,], { cwd: root, env: directEnv })
    const split = output.indexOf('\n')
    const identity = output.slice(0, split), args = output.slice(split + 1).trim()
    assert(args.endsWith(' "$0"'), args)
    const publisher = ` -e ${join(skill, 'extension/team-bg.ts')} `
    assert(args.includes(publisher), args)
    const run = (omitPublisher ? args.replace(publisher, ' ') : args).slice(0, -5)
    const receipt = `.pi/team/state/${label}.pid`, script = join(root, `${label}.sh`), prior = starts().length
    const argvFile = join(dir, `${label}-argv.bin`), startFile = join(dir, `${label}-start.txt`)
    writeFileSync(join(dir, `${label}-launch.txt`), run + '\n')
    // Pi rewrites its process title. Record the expanded words in the same shell
    // that passes them to exec, without changing PID or recording its environment.
    writeFileSync(script, `${exports(env)}
${identity}
cd ${sh(wt)} || exit
p527_exec() {
  local proc_stat
  local -a fields
  IFS= read -r proc_stat < "/proc/$$/stat" || return
  IFS=' ' read -r -a fields <<< "\${proc_stat##*) }" || return
  printf '%s\\n' "\${fields[19]}" > ${sh(startFile)} || return
  printf '%s\\n' "$$" > ${sh(join(root, receipt))} || return
  printf '%s\\0' "$@" > ${sh(argvFile)} || return
  exec "$@"
}
${run.replace(/^(.*; )?([^;]+)$/, '$1p527_exec $2')}
`)
    appendFileSync(launchedScenes, `${name}\t${receipt}\n`)
    await tmux('respawn-pane', '-k', '-t', pane, 'bash', script)
    await until(() => starts().length > prior, `${label} actual Pi start`)
    const e = starts().at(-1), [nowPane, nowPid, dead] = await facts()
    const live = { pid: Number(readFileSync(join(root, receipt), 'utf8').trim()), start: readFileSync(startFile, 'utf8').trim() }
    assert.equal(e.sessionId, sid); assert.equal(e.pid, live.pid)
    assert.equal(stat(live.pid)[19], live.start)
    assert.equal(nowPane, pane); assert.equal(nowPid, String(live.pid)); assert.equal(dead, '0')
    const bytes = readFileSync(argvFile, 'utf8')
    assert(bytes.endsWith('\0'), `${label}: incomplete exec argv receipt`)
    const argv = bytes.slice(0, -1).split('\0')
    const sidAt = argv.indexOf('--session-id')
    assert(sidAt > 0 && argv[sidAt + 1] === e.sessionId, JSON.stringify(argv))
    const publisherPath = join(skill, 'extension/team-bg.ts')
    assert.equal(argv.filter((arg, index) => arg === '-e' && argv[index + 1] === publisherPath).length, omitPublisher ? 0 : 1)
    timeline(label, { ...live, pane, sid, argv, snapshot: existsSync(snap) ? readFileSync(snap, 'utf8') : null })
    return live
  }
  const row = (stdout) => JSON.parse(stdout).find(a => a.name === 'dev')
  const agents = async (label, value, jobs, stateName = 'running') => {
    const result = await team(info, ['__panel-data', '--block', 'agents'], label)
    assert.equal(result.status, 0, result.stderr)
    const a = row(result.stdout)
    assert.equal(a.state, stateName, JSON.stringify(a)); assert.equal(a.work_status, value, JSON.stringify(a))
    assert.equal(a.background_jobs, jobs, JSON.stringify(a))
    return a
  }
  const generation = () => /^instance=(.+)$/m.exec(readFileSync(snap, 'utf8'))?.[1]
  const reqDir = join(dir, 'agents-requests'), arm = join(dir, 'arm'), releaseA = join(dir, 'release-A')
  const releaseF = join(dir, 'release-F')
  mkdirSync(reqDir)
  const wrapper = join(root, 'panel-cli.mjs'), wrapperBin = join(root, 'panel-cli')
  // Save and delay *after* the real sample. All unarmed calls remain real CLI
  // responses; temporarily hold those after F to observe the failure before recovery.
  writeFileSync(wrapper, `import { spawnSync } from 'node:child_process';
    import { appendFileSync, mkdtempSync, readFileSync, renameSync, writeFileSync, existsSync } from 'node:fs';
    import { setTimeout as delay } from 'node:timers/promises';
    const args = process.argv.slice(2), cli = ${JSON.stringify(cli)}, requests = ${JSON.stringify(reqDir)};
    const block = args.indexOf('--block');
    if (!args.includes('__panel-data') || block < 0 || args[block + 1] !== 'agents') {
      const r = spawnSync('bash', [cli, ...args], { stdio: 'inherit' });
      if (r.error) throw r.error;
      process.exit(r.status ?? 1);
    }
    const req = mkdtempSync(requests + '/request-'), started = Date.now();
    const log = (type, extra = {}) => appendFileSync(requests + '/order.jsonl', JSON.stringify({ type, req, tag, at: Date.now(), ...extra }) + '\\n');
    let tag = '';
    try { renameSync(${JSON.stringify(arm)}, req + '/arm'); tag = readFileSync(req + '/arm', 'utf8'); }
    catch (e) { if (e.code !== 'ENOENT') throw e; }
    const holdAfterF = !tag && existsSync(requests + '/F') && !existsSync(${JSON.stringify(releaseF)});
    if (holdAfterF) {
      const proc = readFileSync('/proc/self/stat', 'utf8');
      log('start', { started, holdAfterF, pid: process.pid, start: proc.slice(proc.lastIndexOf(')') + 2).split(' ')[19] });
    } else log('start', { started });
    const r = spawnSync('bash', [cli, ...args]);
    if (r.error) throw r.error;
    writeFileSync(req + '/stdout', r.stdout); writeFileSync(req + '/stderr', r.stderr);
    writeFileSync(req + '/rc', String(r.status ?? 1));
    log('sampled');
    if (tag) writeFileSync(requests + '/' + tag, req);
    const release = tag === 'A' ? ${JSON.stringify(releaseA)} : holdAfterF ? ${JSON.stringify(releaseF)} : null;
    if (release) {
      while (!existsSync(release)) {
        if (Date.now() - started >= 15000) { log('hold-timeout'); process.exit(124); }
        await delay(20);
      }
    }
    process.stdout.write(r.stdout); process.stderr.write(r.stderr);
    process.exitCode = tag === 'F' ? 23 : r.status ?? 1;
    log('return', { rc: process.exitCode });
  `)
  writeFileSync(wrapperBin, `#!/bin/sh\nexec node ${sh(wrapper)} "$@"\n`); chmodSync(wrapperBin, 0o700)
  const allReads = () => jsonl(join(reqDir, 'order.jsonl'))
  const sample = async tag => {
    await until(() => existsSync(join(reqDir, tag)), `${tag}: actual agents response sampled`)
    const req = readFileSync(join(reqDir, tag), 'utf8')
    assert.equal(readFileSync(join(req, 'rc'), 'utf8'), '0', readFileSync(join(req, 'stderr'), 'utf8'))
    return { req, data: row(readFileSync(join(req, 'stdout'), 'utf8')) }
  }
  let panelPane, worker, job, ended = 0
  const key = async (target, input, label) => {
    const at = Date.now(); timeline('key', { input, target, label })
    await tmux('send-keys', '-t', target, input)
    return at
  }
  const panelRow = async (label, stateText, jobs = false, dirty = false) => {
    const file = join(dir, `${label}.frame`)
    const prefix = `tmux -S ${sh(socket)} -f /dev/null`
    // Use the existing settle window and save the full capture, but only let the
    // dev row in the left card satisfy the wait, not the title or adjacent card.
    const script = `source ${sh(join(tests, 'lib/pty-wait.sh'))}
      pty_cap() { ${prefix} capture-pane -p -t ${sh(panelPane)}; }
      _pty_condition_met() {
        local target='^│[[:space:]]+dev[[:space:]]' branch='\\bwrk\\b' mark='\\bwrk[[:space:]]+\\*'
        local one_job='Background jobs 1([^0-9]|$)' any_job='[Jj]obs [0-9]' text="$1" line
        shift
        _pty_has_all "$text" "$@" || return 1
        while IFS= read -r line; do
          [[ "$line" =~ $target ]] || continue
          line="\${line#│}"
          line="\${line%%│*}"
          [[ "$line" =~ $branch && "$line" == *${sh(stateText)}* ]] || return 1
          ${jobs ? '[[ "$line" =~ $one_job ]]' : '[[ ! "$line" =~ $any_job ]]'} || return 1
          [[ ${dirty ? '' : '! '}"$line" =~ $mark ]]
          return
        done <<< "$text"
        return 1
      }
      pty_wait_frame "$@"`
    const expected = `${label}: dev / ${stateText} / ${jobs ? 'Background jobs 1' : 'no jobs'} / ${dirty ? 'wrk *' : 'clean wrk'}`
    await command('bash', ['-c', script, '_', file, expected, 'agent'], { env: { ...base, PTY_SCENE_DIR: dir } })
    const text = readFileSync(file, 'utf8')
    const line = text.split('\n').find(r => /^│\s+dev\s/.test(r))?.split('│')[1]
    assert(line?.includes(stateText) && /\bwrk\b/.test(line), text)
    assert.equal(/\bwrk\s+\*/.test(line), dirty, line)
    assert.equal(line.includes('Background jobs 1'), jobs, line)
    return line
  }
  try {
    worker = await launch('original', false)
    await until(() => existsSync(snap), 'initial work snapshot')
    const first = generation()
    assert(first && readFileSync(snap, 'utf8').includes(`sid=${sid}\n`))
    const panelScript = join(root, 'panel.sh')
    writeFileSync(panelScript, `${exports(panelEnv)}\nexec node ${sh(join(skill, 'scripts/panel/panel.js'))} --root ${sh(root)} --state-dir ${sh(state)} --team-cli ${sh(wrapperBin)} --no-pulse --no-activity --page 1\n`)
    panelPane = (await tmux('new-window', '-d', '-P', '-F', '#{pane_id}', '-t', session, '-n', 'panel', '-c', root, 'bash', panelScript)).trim()
    await tmux('resize-window', '-t', `${session}:panel`, '-x', '210', '-y', '34')
    await agents('pending-open', undefined, undefined)
    await panelRow('pending-open', 'Session open')
    renameSync(join(state, 'dev.pending'), join(state, 'dev.env'))
    cpSync(join(state, 'dev.env'), join(dir, 'assignment-committed.txt'))
    await agents('committed-idle', 'idle', undefined)
    await key(panelPane, 'r', 'committed-idle'); await panelRow('committed-idle', 'Idle')
    await typed(initialPrompt, 'first-request')
    await until(() => events(info).some(e => e.type === 'agent_start') && requests(info).length === 1, 'actual run before first loopback response')
    await agents('busy-before-tool', 'busy', undefined)
    await key(panelPane, 'r', 'busy-before-tool'); await panelRow('busy-before-tool', 'Busy')
    gates.initial.resolve()
    await until(() => events(info).some(e => e.type === 'tool_end') && requests(info).length === 2, 'actual tool end and held follow-up')
    const tool = events(info).find(e => e.type === 'tool_end')
    assert.equal(tool.isError, false, JSON.stringify(tool))
    const detail = tool.result.details
    const record = readFileSync(join(state, 'bg', `${detail.id}.job`), 'utf8')
    assert(record.includes(`session_cwd=${wt}\n`) && record.includes(`cwd=${root}\n`), record)
    job = { pid: detail.pid, start: stat(detail.pid)[19] }
    assert(record.includes(`pid=${job.pid}\n`) && record.includes(`start=${job.start}\n`) && alive(job), record)
    writeFileSync(join(dir, 'job-record.txt'), record)
    await agents('busy-with-job', 'busy', 1)
    await key(panelPane, 'r', 'busy-with-job'); await panelRow('busy-with-job', 'Busy', true)
    await key(pane, 'Escape', 'cancel')
    await until(() => events(info).some(e => e.type === 'agent_settled' && e.aborted), 'actual aborted settlement')
    await agents('cancelled-idle', 'idle', 1)
    await key(panelPane, 'r', 'cancelled-idle'); await panelRow('cancelled-idle', 'Idle', true)

    let prior = generation()
    for (const [action, reason] of [['/reload', 'reload'], ['/new', 'new'], ['/resume', 'resume']]) {
      const count = starts().length, eventCount = events(info).length, requestCount = requests(info).length
      await typed(action, reason)
      if (reason === 'resume') {
        await frame(pane, 'resume-picker', initialPrompt)
        await key(pane, 'Enter', 'resume-selection')
      }
      await until(() => starts().length > count && existsSync(snap) && generation() !== prior, `${reason}: new generation after real Pi lifecycle`)
      const start = starts().at(-1), current = generation()
      const shutdown = events(info).filter(e => e.type === 'session_shutdown').at(-1)
      assert.equal(start.reason, reason); assert.equal(shutdown.reason, reason)
      assert.equal(start.pid, worker.pid); assert(alive(worker)); assert(current && current !== prior)
      assert.equal(start.sessionId === sid, reason !== 'new')
      assert.equal(shutdown.sessionId === sid, reason !== 'resume')
      timeline('rebind', { reason, prior, generation: current, sid: start.sessionId, ...worker })
      if (reason === 'reload') {
        await until(() => {
          const rebound = events(info).slice(eventCount).filter(e => e.pid === worker.pid && e.sessionId === sid &&
            e.snapshot?.includes(`\ninstance=${current}\n`))
          const began = rebound.findIndex(e => e.type === 'agent_start')
          return requests(info).slice(requestCount).some(r => requestKind(r) === 'reload') && began >= 0 &&
            rebound.slice(began + 1).some(e => e.type === 'agent_settled' && e.aborted === false)
        }, 'reload notice request settles in the new worker instance')
      }
      cpSync(snap, join(dir, `${reason}-snapshot`))
      await agents(reason, reason === 'new' ? undefined : 'idle', 1)
      await key(panelPane, 'r', reason); await panelRow(reason, reason === 'new' ? 'Session open' : 'Idle', true)
      prior = current
    }

    const exitRequestCount = requests(info).length
    await typed(exitPrompt, 'held-exit-request')
    await until(() => requests(info).slice(exitRequestCount).some(r => requestKind(r) === 'exit'), 'actual exit request, response held')
    await agents('held-exit-busy', 'busy', 1)
    await key(panelPane, 'r', 'held-exit-busy'); await panelRow('held-exit-busy', 'Busy', true)
    writeFileSync(join(wt, 'README.md'), `${clean}Private dirty witness\n`)
    writeFileSync(arm, 'A')
    const keyA = await key(panelPane, 'r', 'A')
    const a = await sample('A')
    assert.deepEqual([a.data.work_status, a.data.dirty, a.data.background_jobs], ['busy', true, 1], JSON.stringify(a.data))
    assert(allReads().some(r => r.req === a.req && r.type === 'start' && r.started >= keyA))
    const pending = await capture(panelPane)
    writeFileSync(join(dir, 'A-pending.frame'), pending)
    assert(/\bdev\s+.*Busy.*\bwrk\b(?!\s+\*)/.test(pending) && !pending.includes('wrk *'), pending)
    const oldBytes = readFileSync(snap)
    writeFileSync(join(dir, 'dead-original-snapshot'), oldBytes)
    assert(alive(worker) && (await facts()).slice(0, 3).join(' ') === `${pane} ${worker.pid} 0`)
    process.kill(worker.pid, 'SIGKILL')
    const startA = allReads().find(r => r.req === a.req && r.type === 'start').started
    const holdUntil = startA + 15000 // The existing A hold, measured from the wrapper's start.
    const expectedDeath = `${pane} ${worker.pid} 1`
    let originalAlive = true, death = [], paneError = ''
    await until(() => {
      const remaining = holdUntil - Date.now()
      if (remaining <= 0) return true // The assertion rejects expiry; finally still cleans up.
      originalAlive = alive(worker)
      if (originalAlive) return false
      const read = spawnSync('tmux', ['-S', socket, '-f', '/dev/null', 'list-panes', '-t', `${session}:dev`,
        '-F', '#{pane_id} #{pane_pid} #{pane_dead} #{pid}'], { env: base, encoding: 'utf8', timeout: remaining })
      paneError = read.error?.message || read.stderr || ''
      death = read.status === 0 ? read.stdout.trim().split(' ') : []
      return death.slice(0, 3).join(' ') === expectedDeath
    }, 'original process and same pane both exited before releasing A')
    assert(!originalAlive && death.slice(0, 3).join(' ') === expectedDeath && Date.now() < holdUntil,
      JSON.stringify({ originalAlive, expectedDeath, death, paneError, holdUntil }))
    ended = Date.now(); timeline('worker-exited', { ...worker, pane, originalAlive, facts: death })
    assert(oldBytes.equals(readFileSync(snap)))
    assert(Date.now() < holdUntil, 'A hold expired before release')
    writeFileSync(releaseA, '')
    await panelRow('A-adopted', 'Busy', true, true)
    assert(allReads().some(r => r.req === a.req && r.type === 'return' && r.at >= ended && r.rc === 0))
    writeFileSync(join(wt, 'README.md'), clean)
    writeFileSync(arm, 'B')
    const keyB = await key(panelPane, 'r', 'B')
    const b = await sample('B')
    const postExit = allReads().filter(r => r.type === 'start' && r.started >= ended)
    assert(postExit[0]?.req === b.req && postExit[0].started >= keyB, JSON.stringify(postExit))
    assert.deepEqual([b.data.state, b.data.work_status, b.data.dirty, b.data.background_jobs], ['exited', undefined, false, 1], JSON.stringify(b.data))
    const exited = await panelRow('B-adopted', 'exited', true)
    assert(!/Busy|Idle|Session open/.test(exited), exited)

    // Observe the tagged failure after B, before any later agents read can replace it.
    writeFileSync(arm, 'F'); await key(panelPane, 'r', 'degraded')
    const f = await sample('F')
    await until(() => allReads().some(r => r.req === f.req && r.type === 'return'), 'F: exit status sent to Pulse')
    const returnedF = allReads().find(r => r.req === f.req && r.type === 'return')
    assert.equal(returnedF.rc, 23, JSON.stringify(returnedF))
    const failedFrame = join(dir, 'F-degraded.frame')
    const failedFrameScript = `source ${sh(join(tests, 'lib/pty-wait.sh'))}
      pty_cap() { tmux -S ${sh(socket)} -f /dev/null capture-pane -p -t ${sh(panelPane)}; }
      _pty_condition_met() {
        local title='^╭─ agent[[:space:]]' unavailable='^│[[:space:]]+—[[:space:]]*│' bottom='^╰─+╯' line
        while IFS= read -r line; do
          [[ "$line" =~ $title ]] || continue
          IFS= read -r line && [[ "$line" =~ $unavailable ]] || return 1
          IFS= read -r line && [[ "$line" =~ $bottom ]]
          return
        done <<< "$1"
        return 1
      }
      pty_wait_frame "$@"`
    await command('bash', ['-c', failedFrameScript, '_', failedFrame, 'F-degraded: agent card contains only —'], { env: { ...base, PTY_SCENE_DIR: dir } })
    const order = allReads(), returnAt = order.findIndex(r => r.req === f.req && r.type === 'return')
    const later = order.slice(returnAt + 1)
    // A later request that already returned or timed out cannot witness F.
    assert(returnAt >= 0 && later.every(r => r.type !== 'return' && r.type !== 'hold-timeout' &&
      (r.type !== 'start' || (r.holdAfterF && alive(r)))), JSON.stringify(later))
    timeline('F-adopted', { req: f.req, returnedAt: returnedF.at, frame: failedFrame })
    writeFileSync(releaseF, '')
    const successor = await launch('replacement', true)
    assert.notEqual(successor.pid, worker.pid); assert(alive(successor) && oldBytes.equals(readFileSync(snap)))
    await agents('replacement-open', undefined, 1)
    await key(panelPane, 'r', 'replacement-open'); await panelRow('replacement-open', 'Session open', true)
    assert(oldBytes.equals(readFileSync(snap)))
    assert(alive(job)); writeFileSync(releaseJob, '')
    await until(() => !alive(job), 'owned job exits after its release')
    timeline('job-exited', job)
  } finally {
    writeFileSync(releaseA, ''); writeFileSync(releaseF, ''); writeFileSync(releaseJob, '')
    for (const gate of Object.values(gates)) gate.resolve()
    writeFileSync(join(dir, 'worker-final.frame'), await capture(pane))
    if (panelPane) writeFileSync(join(dir, 'panel-final.frame'), await capture(panelPane))
  }
}

const add = (after, message, key) => ({ action: 'add', after, message, ...(key ? { key } : {}) })
const final = text => ({ text })
const large = `${'x'.repeat(64 * 1024)}\n`
const hasExact = (value, target) => value === target || (Array.isArray(value) ? value.some(item => hasExact(item, target))
  : value && typeof value === 'object' ? Object.values(value).some(item => hasExact(item, target)) : false)
const mismatchGeneratedSession = config => {
  const source = readFileSync(config, 'utf8')
  const changed = source.replace(/^TEAM_SESSION=.*$/m, "TEAM_SESSION='p442-not-the-directed-session'")
  assert.notEqual(changed, source, 'change only the generated TEAM_SESSION line')
  writeFileSync(config, changed)
}
async function assertConfigMismatch(info) {
  const evidence = join(info.state, 'remind-tool/current.json')
  assert(existsSync(evidence), 'mismatched config leaves visible error evidence')
  const record = json(evidence)
  assert.equal(record.status, 'error', 'mismatched config records status=error')
  assert.equal(record.exposure, 'hidden', 'mismatched config never exposes the tool')
  assert.match(record.reason, /PM config TEAM_SESSION does not match the directed launch/, 'error evidence names the mismatched key')
  const started = events(info).filter(e => e.type === 'session_start').at(-1)
  assert.equal(started.reminderTools[0]?.exposure, 'hidden', 'real Pi registers only the hidden tool')
  assert(!started.activeTools.includes('team_remind'), 'real Pi active tools exclude team_remind')
  assert.match(await doctor(info), /PM 提醒工具\s+.*error PM config TEAM_SESSION does not match the directed launch/,
    'doctor reports the configuration error instead of unknown or ready')
  assert(!existsSync(join(info.state, 'reminders/state.json')), 'rejected config touches no Reminder state')
}

try {
  if (selection.includes('work-status')) await test('work-status: worker lifecycle, adopted A/B frames and stale PID evidence', workStatusReplay)
  if (selection.includes('pm')) await test('PM add/list/show/cancel, retry, observed same-key renewal and no-key IDs', async () => {
    let firstId = '', firstDue = ''
    const info = await start('pm', async ({ n, res, plan }) => {
      const ids = () => snapshot(plan.state).reminders.map(record => record.id)
      if (n === 0) return sse(res, { name: 'pm', tool: { n, input: add('1s', 'same body\n', 'cycle') } })
      if (n === 1) return sse(res, { name: 'pm', tool: { n, input: add('1s', 'same body\n', 'cycle') } })
      if (n === 2) return sse(res, { name: 'pm', ...final('active retry recorded') })
      if (n === 3) return sse(res, { name: 'pm', tool: { n, input: add('1s', 'same body\n', 'cycle') } })
      if (n === 4) return sse(res, { name: 'pm', tool: { n, input: add('1h', 'identical no key') } })
      if (n === 5) return sse(res, { name: 'pm', tool: { n, input: add('1h', 'identical no key') } })
      if (n === 6) return sse(res, { name: 'pm', tool: { n, input: { action: 'show', id: ids()[1] } } })
      if (n === 7) return sse(res, { name: 'pm', tool: { n, input: { action: 'cancel', id: ids()[1] } } })
      if (n === 8) return sse(res, { name: 'pm', tool: { n, input: { action: 'cancel', id: ids()[2] } } })
      if (n === 9) return sse(res, { name: 'pm', tool: { n, input: { action: 'cancel', id: ids()[3] } } })
      return sse(res, { name: 'pm', ...final('PM reminder tool sequence complete') })
    }, { formalStart: true, deferFirstResponse: true })
    const generated = readFileSync(info.config, 'utf8')
    assert.match(generated, /^TEAM_SESSION=.*\s+# tmux session name/m, 'fixture keeps the generated TEAM_SESSION trailing comment')
    assert.match(generated, /^TEAM_PM_WINDOW=.*\s+# window running the PM/m, 'fixture keeps the generated TEAM_PM_WINDOW trailing comment')
    try {
      await until(() => requests(info).length >= 3 && events(info).some(e => e.type === 'agent_settled'), 'initial add and retry settle')
      let snap = snapshot(info.state)
      assert.equal(snap.reminders.length, 1, 'active retry does not allocate another reminder')
      firstId = snap.reminders[0].id; firstDue = snap.reminders[0].dueAt
      assert.equal(snap.reminders[0].source, 'pm-tool')
      assert.equal(snap.reminders[0].message, 'same body\n')
      const toolEnds = events(info).filter(e => e.type === 'tool_end')
      assert(toolEnds.length >= 2 && toolEnds.every(e => !e.isError), 'real PM tool calls succeed')
      assert(events(info).some(e => e.type === 'before_agent_start' && e.activeTools.includes('team_remind') && e.reminderTools[0]?.exposure === 'direct'), 'PM tool is direct and active')
      await until(() => events(info).some(e => e.type === 'custom_start' && e.customType === 'team-reminder') && snapshot(info.state).reminders[0].phase === 'observed', 'first real Reminder wake observed')
      await until(() => requests(info).length >= 11 && snapshot(info.state).reminders.length === 4, 'post-wake same-key and no-key sequence')
      snap = snapshot(info.state)
      assert.equal(snap.reminders[0].id, firstId); assert.equal(snap.reminders[0].dueAt, firstDue)
      assert.equal(snap.reminders[0].phase, 'observed')
      assert.equal(snap.reminders[1].seq, 2); assert.notEqual(snap.reminders[1].id, firstId)
      assert.equal(snap.reminders[1].key, 'cycle'); assert.equal(snap.reminders[1].phase, 'cancelled')
      assert.equal(snap.reminders[2].message, 'identical no key'); assert.equal(snap.reminders[3].message, 'identical no key')
      assert.notEqual(snap.reminders[2].id, snap.reminders[3].id)
      assert(snap.reminders.every(record => record.source === 'pm-tool'))
      const output = await doctor(info); assert.match(output, /PM 提醒工具\s+.*ready extension reported registered\/active/)
      const capability = json(join(info.state, 'remind-tool/current.json'))
      assert(capability.launchNonce && capability.sessionId && capability.starttime && capability.extensionVersion)
      writeFileSync(join(info.dir, 'receipt.json'), JSON.stringify({ firstId, firstDue, final: snap, capability }, null, 2))
    } finally { await stop(info) }
    assert(!existsSync(join(info.state, 'remind-tool/current.json')), 'shutdown removes only its own capability evidence')
    assert.match(await doctor(info), /PM 提醒工具\s+.*not-running/)
  })

  if (selection.includes('large')) await test('64 KiB plus final newline through real PM tool add/show/list/cancel', async () => {
    const info = await start('large', async ({ n, res, plan }) => {
      if (n === 0) return sse(res, { name: 'large', tool: { n, input: add('1h', large) } })
      if (n === 1) return sse(res, { name: 'large', tool: { n, input: { action: 'show', id: snapshot(plan.state).reminders[0].id } } })
      if (n === 2) return sse(res, { name: 'large', tool: { n, input: { action: 'list', all: true } } })
      if (n === 3) return sse(res, { name: 'large', tool: { n, input: { action: 'cancel', id: snapshot(plan.state).reminders[0].id } } })
      return sse(res, { name: 'large', ...final('large complete') })
    }, { deferFirstResponse: true })
    // The server closure starts after info is assigned; its first response is gated by session_start.
    try {
      await until(() => requests(info).length >= 5 && events(info).some(e => e.type === 'agent_settled'), 'large add/show/list/cancel')
      const snap = snapshot(info.state)
      assert.equal(snap.reminders[0].message, large)
      assert.equal(Buffer.byteLength(snap.reminders[0].message, 'utf8'), 65537)
      assert.equal(snap.reminders[0].phase, 'cancelled')
      assert(requests(info).some(request => (request.messages ?? []).some(message => {
        if (message.role !== 'tool' || typeof message.content !== 'string') return false
        try { return hasExact(JSON.parse(message.content), large) } catch { return false }
      })), 'large full text is returned to the controlled provider, not truncated')
    } finally { await stop(info) }
  })

  if (selection.includes('identity')) {
    for (const invalid of ['ordinary', 'worker', 'forged']) await test(`${invalid}: globally loaded copy stays hidden with zero Reminder state`, async () => {
      const info = await start(invalid, async ({ n, res }) => sse(res, { name: invalid, ...final(`invalid ${invalid}`) }), { invalid })
      try {
        await until(() => events(info).some(e => e.type === 'agent_settled'), `${invalid} response`)
        assert(events(info).every(e => !e.activeTools?.includes('team_remind')))
        assert(requests(info).every(request => !(request.tools ?? []).some(tool => tool.function?.name === 'team_remind')))
        assert(!existsSync(join(info.state, 'reminders/state.json')))
      } finally { await stop(info) }
    })
    await test('reload into an invalid pane hides all actions without changing Reminder state', async () => {
      const info = await start('reload', async ({ n, res }) => {
        if (n === 0) return sse(res, { name: 'reload', tool: { n, input: add('1h', 'before invalid reload') } })
        return sse(res, { name: 'reload', ...final(`reload response ${n}`) })
      }, { deferFirstResponse: true })
      try {
        await until(() => snapshot(info.state).reminders.length === 1 && events(info).some(e => e.type === 'agent_settled'), 'pre-reload add')
        const before = readFileSync(join(info.state, 'reminders/state.json'), 'utf8')
        await tmux('rename-window', '-t', info.pane, 'not-pm')
        await tmux('send-keys', '-t', info.pane, '-l', '/p442-control reload'); await tmux('send-keys', '-t', info.pane, 'Enter')
        await until(() => events(info).filter(e => e.type === 'session_start').length >= 2 && requests(info).length >= 2, 'invalid reload response')
        const current = events(info).filter(e => e.type === 'session_start').at(-1)
        assert.equal(current.reminderTools[0]?.exposure, 'hidden'); assert.equal(current.activeTools.length, 0)
        assert.equal(readFileSync(join(info.state, 'reminders/state.json'), 'utf8'), before)
        assert.match(await doctor(info), /PM 提醒工具\s+.*not-running/) // configured PM pane is gone; no ready claim follows the stale evidence
      } finally { await stop(info) }
    })
  }

  if (selection.includes('recovery')) await test('stopped PM resumes without a generic prompt; Reminder arrives before ordinary backlog', async () => {
    const info = await start('recovery', async ({ n, res }) => sse(res, { name: 'recovery', ...final(`controlled response ${n}`) }), { deferFirstResponse: true })
    try {
      await until(() => requests(info).length === 1 && events(info).some(e => e.type === 'agent_settled'), 'seed PM response')
      const seedSession = events(info).find(e => e.type === 'session_start').sessionId
      await stopPi(info)
      const before = requests(info).length
      const promptBefore = readFileSync(join(info.state, 'pm-prompt.md'), 'utf8')
      const wrapper = join(info.dir, 'pi-argv-wrapper.sh'), argvBytes = join(info.dir, 'argv.bin')
      writeFileSync(wrapper, `#!/usr/bin/env bash\nprintf '%s\\0' "$@" >${sh(argvBytes)}\nexec ${sh(pi)} "$@"\n`)
      await command('chmod', ['+x', wrapper])
      writeFileSync(info.config, readFileSync(info.config, 'utf8').replace(/^TEAM_PI_BIN=.*$/m, `TEAM_PI_BIN=${sh(wrapper)}`))
      // team_load_config gives environment overrides precedence; recover() also publishes info.env to tmux.
      info.env.TEAM_PI_BIN = wrapper
      let result = await team(info, ['notify', 'pm', 'P443_ORDINARY_BACKLOG'], 'ordinary-backlog')
      assert.equal(result.status, 0, 'ordinary backlog is pending before recovery')
      result = await team(info, ['standby', 'on', '--reason', 'P443 stopped recovery'], 'standby-on')
      assert.equal(result.status, 0, 'Standby on succeeds')
      result = await team(info, ['remind', 'add', '--after', '1s', '--message', 'P443_RECOVERY_ONLY', '--key', 'recovery'], 'add-recovery')
      assert.equal(result.status, 0, 'recovery Reminder is created')
      await delay(1200)
      result = await recover(info)
      assert.equal(result.status, 0, `prompt-free recovery: ${result.stdout}${result.stderr}`)
      assert.match(result.stdout, /result=started/)
      await delay(500)
      const pane = await runSync('tmux', ['-S', socket, '-f', '/dev/null', 'capture-pane', '-p', '-t', `${info.session}:pm`, '-S', '-100'], { env: base, encoding: 'utf8' })
      writeFileSync(join(info.dir, 'recovery-pane.txt'), (pane.stdout ?? '') + (pane.stderr ?? ''))
      const pid = readFileSync(join(info.state, 'pm.pid'), 'utf8').trim()
      const argv = readFileSync(argvBytes).toString('utf8').split('\0').filter(Boolean)
      writeFileSync(join(info.dir, 'recovery-argv.json'), JSON.stringify(argv, null, 2))
      assert(!argv.some(arg => arg.startsWith('@') || arg.includes('pm-prompt')), 'actual PM argv has no generic or replacement initial prompt')
      assert((argv.includes('-c') || argv.includes('--continue')) && argv.some(arg => arg.endsWith('team-inbox-watch.ts')) && argv.some(arg => arg.endsWith('team-remind.ts')))
      assert.equal(readFileSync(join(info.state, 'pm-prompt.md'), 'utf8'), promptBefore, 'the previous prompt file is untouched')
      await until(() => snapshot(info.state).reminders[0]?.phase === 'observed' && requests(info).length === before + 1 &&
        events(info).filter(e => e.type === 'agent_settled').length >= 2, 'Reminder observation and one controlled response')
      assert.equal(snapshot(info.state).standby.on, false, 'only the correlated wake exits Standby')
      const newRequests = requests(info).slice(before)
      assert.equal(newRequests.length, 1, 'there is no generic startup model turn before the Reminder')
      assert(newRequests.every(request => JSON.stringify(request).includes('P443_RECOVERY_ONLY')))
      assert(newRequests.every(request => !JSON.stringify(request).includes('P443_ORDINARY_BACKLOG')), 'ordinary backlog did not run first')
      assert(events(info).filter(e => e.type === 'custom_start').every(e => e.customType === 'team-reminder'), 'no ordinary inbox wake preceded the Reminder')
      const recoveredSession = events(info).filter(e => e.type === 'session_start').at(-1).sessionId
      assert.equal(recoveredSession, seedSession, 'usual resume arguments preserve the PM session')

      // A second Reminder holds the controlled response open. Recovery during that busy turn must not respawn.
      const plan = plans.get('recovery')
      plan.gateN = plan.requests
      let releaseBusy
      plan.gate = new Promise(resolve => { releaseBusy = resolve; info.releaseBusy = resolve })
      result = await team(info, ['remind', 'add', '--after', '1s', '--message', 'P443_BUSY_FOLLOW_UP'], 'add-busy')
      assert.equal(result.status, 0)
      await delay(1200)
      result = await recover(info)
      assert.equal(result.status, 0)
      assert.match(result.stdout, /result=running/)
      await until(() => requests(info).length === plan.gateN + 1, 'busy controlled response is pending')
      const restartsBeforeBusyCheck = readFileSync(join(info.state, 'pm-restarts.log'), 'utf8')
      result = await recover(info)
      assert.equal(result.status, 0)
      assert.doesNotMatch(result.stdout, /result=started/, 'an in-flight Reminder never causes another PM start')
      assert.equal(readFileSync(join(info.state, 'pm-restarts.log'), 'utf8'), restartsBeforeBusyCheck)
      assert.equal(readFileSync(join(info.state, 'pm.pid'), 'utf8').trim(), pid, 'running/busy recovery keeps the same PM process')
      releaseBusy()
      await until(() => snapshot(info.state).reminders[1]?.phase === 'observed', 'busy follow-up observation')
      writeFileSync(join(info.dir, 'recovery-receipt.json'), JSON.stringify({ pid, argv, seedSession, recoveredSession,
        genericTurns: 0, ordinaryBacklogTurns: 0, final: snapshot(info.state) }, null, 2))
    } finally { info.releaseBusy?.(); await stop(info) }
  })

  if (selection.includes('adversarial') || selection.some(name => name.startsWith('adversarial-'))) {
    const adversarialCase = name => selection.includes('adversarial') || selection.includes(`adversarial-${name}`)
    if (adversarialCase('batch')) await test('A+B exact event, duplicate/member/foreign-session replay preserve a fresh generation', async () => {
      const info = await start('adversarial-batch', async ({ n, res }) => sse(res, { name: 'adversarial-batch', ...final(`batch response ${n}`) }),
        { deferFirstResponse: true, earlierHandler: true, pauseTicker: true, env: { P444_DELAY: '1' } })
      try {
        await until(() => requests(info).length === 1 && events(info).some(e => e.type === 'agent_settled'), 'batch initial response')
        assert.equal((await team(info, ['standby', 'on', '--reason', 'P444 G1'], 'batch-g1')).status, 0)
        await addReal(info, 'P444_A first line\nsecond line\n', 'batch-a', 'add-a')
        await addReal(info, 'P444_B full text', 'batch-b', 'add-b')
        await delay(1100) // Both one-second Reminders are actually due before admission is allowed to run.
        info.armTicker()
        await until(() => lastBatch(info)?.phase === 'intent' && events(info).some(e => e.type === 'delay_enter'), 'A+B real event paused in earlier handler')
        const frozen = lastBatch(info)
        assert.equal(frozen.generation, 1); assert.equal(frozen.members.length, 2)
        const delayed = events(info).find(e => e.type === 'delay_enter')
        assert(delayed.message.content.includes('P444_A first line\nsecond line\n'))
        assert(delayed.message.content.includes('P444_B full text'))
        assert.deepEqual(delayed.message.details.members, frozen.members)
        const original = replayPayload(info, 'original-batch')
        writeFileSync(join(info.dir, 'release-event'), 'release')
        await until(() => lastBatch(info)?.phase === 'observed', 'A+B observed')
        let snap = snapshot(info.state)
        assert.equal(snap.standby.on, false); assert.equal(lastBatch(info).outcome.standby, 'auto-off')
        assert.equal(lastBatch(info).rightSpentBy, 'wake')
        const audits = snap.audit.filter(a => a.op === 'remind-observed')
        assert.equal(audits.length, 1); assert.deepEqual(audits[0].ids, frozen.members)
        assert.deepEqual(audits[0].sources, ['cli', 'cli'])
        await until(() => requests(info).filter(r => JSON.stringify(r).includes('P444_A') && JSON.stringify(r).includes('P444_B')).length === 1,
          'the frozen A+B batch caused one controlled model request')
        assert.equal(requests(info).filter(r => JSON.stringify(r).includes('P444_A') && JSON.stringify(r).includes('P444_B')).length, 1)

        assert.equal((await team(info, ['standby', 'on', '--reason', 'P444 fresh G2'], 'batch-g2')).status, 0)
        const malformed = join(info.dir, 'wrong-members.json')
        writeFileSync(malformed, JSON.stringify({ ...delayed.message, details: { ...delayed.message.details, members: [] } }))
        await replay(info, malformed, 'wrong members')
        await until(() => readFileSync(join(info.state, 'inbox-watch.log'), 'utf8').includes('member-mismatch'), 'member mismatch is visible')
        assert.equal(snapshot(info.state).standby.generation, 2); assert.equal(snapshot(info.state).standby.on, true)
        await replay(info, original, 'duplicate')
        await until(() => readFileSync(join(info.state, 'inbox-watch.log'), 'utf8').includes('reminder duplicate event'), 'duplicate handled')
        snap = snapshot(info.state)
        assert.equal(snap.standby.on, true); assert.equal(snap.standby.generation, 2)
        assert.equal(snap.audit.filter(a => a.op === 'remind-observed').length, 1)

        await restartForeign(info)
        const foreignSession = events(info).filter(e => e.type === 'session_start').at(-1).sessionId
        assert.notEqual(foreignSession, frozen.target.session)
        await replay(info, original, 'foreign session')
        await until(() => readFileSync(join(info.state, 'inbox-watch.log'), 'utf8').includes('session-mismatch'), 'foreign session rejected')
        snap = snapshot(info.state)
        assert.equal(snap.standby.on, true); assert.equal(snap.standby.generation, 2)
        assert.equal(snap.audit.filter(a => a.op === 'remind-observed').length, 1)
        writeFileSync(join(info.dir, 'receipt.json'), JSON.stringify({ frozen, foreignSession, final: snap,
          sends: events(info).filter(e => e.type === 'fixture_send') }, null, 2))
      } finally { writeFileSync(join(info.dir, 'release-event'), 'release'); await stop(info) }
    })

    if (adversarialCase('event-first')) await test('event before manual off/on G2 stays ambiguous and Standby commands do not wait for Pi', async () => {
      const info = await start('adversarial-event-first', async ({ n, res }) => sse(res, { name: 'adversarial-event-first', ...final(`event first ${n}`) }),
        { deferFirstResponse: true, earlierHandler: true, env: { P444_DELAY: '1' } })
      try {
        await until(() => events(info).some(e => e.type === 'agent_settled'), 'event-first initial response')
        await team(info, ['standby', 'on', '--reason', 'G1'], 'event-first-g1')
        await addReal(info, 'P444_EVENT_BEFORE_G2', 'event-first')
        await until(() => events(info).some(e => e.type === 'delay_enter') && lastBatch(info)?.phase === 'intent', 'real event arrived before G2')
        assert.equal((await team(info, ['standby', 'off'], 'event-first-off')).status, 0)
        assert.equal((await team(info, ['standby', 'on', '--reason', 'G2'], 'event-first-g2')).status, 0)
        assert.equal(snapshot(info.state).standby.generation, 2)
        assert.equal(lastBatch(info).phase, 'intent', 'paused earlier handler has not committed observation')
        assert(!events(info).some(e => e.type === 'delay_exit'), 'both Standby commands completed while Pi handler was paused')
        writeFileSync(join(info.dir, 'release-event'), 'release')
        await until(() => lastBatch(info)?.phase === 'observed', 'event-first observation')
        assert.equal(lastBatch(info).outcome.standby, 'generation-ambiguous')
        assert.equal(snapshot(info.state).standby.on, true); assert.equal(snapshot(info.state).standby.generation, 2)
        writeFileSync(join(info.dir, 'receipt.json'), JSON.stringify({ final: snapshot(info.state),
          timeline: events(info).filter(e => ['delay_enter', 'delay_exit', 'custom_start'].includes(e.type)) }, null, 2))
      } finally { writeFileSync(join(info.dir, 'release-event'), 'release'); await stop(info) }
    })

    if (adversarialCase('event-after')) await test('busy follow-up emitted after manual G2 keeps the unprovable order boundary', async () => {
      const info = await start('adversarial-event-after', async ({ n, res }) => sse(res, { name: 'adversarial-event-after', ...final(`event after ${n}`) }),
        { deferFirstResponse: true })
      try {
        await until(() => events(info).some(e => e.type === 'agent_settled'), 'event-after initial response')
        const plan = plans.get('adversarial-event-after')
        plan.gateN = plan.requests
        let releaseBusy
        plan.gate = new Promise(resolve => { releaseBusy = resolve; info.releaseBusy = resolve })
        await control(info, 'busy')
        await until(() => requests(info).length === plan.gateN + 1, 'unrelated controlled turn is busy')
        await team(info, ['standby', 'on', '--reason', 'G1'], 'event-after-g1')
        await addReal(info, 'P444_EVENT_AFTER_G2', 'event-after')
        await until(() => lastBatch(info)?.phase === 'intent' && readFileSync(join(info.state, 'inbox-watch.log'), 'utf8').includes('intent-sent'),
          'busy follow-up call returned with durable intent')
        assert(!events(info).some(e => e.type === 'custom_start' && e.customType === 'team-reminder'), 'no message event before the busy turn ends')
        assert.equal(lastBatch(info).phase, 'intent', 'sendMessage returning is not a wake')
        assert.equal((await team(info, ['standby', 'off'], 'event-after-off')).status, 0)
        assert.equal((await team(info, ['standby', 'on', '--reason', 'G2'], 'event-after-g2')).status, 0)
        releaseBusy()
        await until(() => lastBatch(info)?.phase === 'observed', 'busy follow-up observed after G2')
        await until(() => events(info).some(e => e.type === 'custom_start' && e.customType === 'team-reminder'), 'busy follow-up event recorded after G2')
        assert.equal(lastBatch(info).outcome.standby, 'generation-ambiguous')
        assert.equal(snapshot(info.state).standby.on, true); assert.equal(snapshot(info.state).standby.generation, 2)
        writeFileSync(join(info.dir, 'receipt.json'), JSON.stringify({ final: snapshot(info.state),
          reminderRequests: requests(info).filter(r => JSON.stringify(r).includes('P444_EVENT_AFTER_G2')).length,
          timeline: events(info).filter(e => ['custom_start', 'fixture_send', 'agent_settled'].includes(e.type)) }, null, 2))
      } finally { info.releaseBusy?.(); await stop(info) }
    })

    if (adversarialCase('generations')) await test('G2 committed before intent exits once; manual off before the event is already-off', async () => {
      const bound = await start('adversarial-g2-bound', async ({ n, res }) => sse(res, { name: 'adversarial-g2-bound', ...final(`G2 bound ${n}`) }), { deferFirstResponse: true })
      try {
        await until(() => events(bound).some(e => e.type === 'agent_settled'), 'G2-bound initial response')
        await team(bound, ['standby', 'on', '--reason', 'G1'], 'bound-g1')
        await team(bound, ['standby', 'off'], 'bound-off1')
        await team(bound, ['standby', 'on', '--reason', 'G2'], 'bound-g2')
        await addReal(bound, 'P444_G2_BOUND', 'g2-bound')
        await until(() => lastBatch(bound)?.phase === 'observed', 'G2-bound observation')
        assert.equal(lastBatch(bound).generation, 2); assert.equal(lastBatch(bound).outcome.standby, 'auto-off')
        assert.equal(snapshot(bound.state).standby.on, false)
        writeFileSync(join(bound.dir, 'receipt.json'), JSON.stringify({ final: snapshot(bound.state) }, null, 2))
      } finally { await stop(bound) }

      const manual = await start('adversarial-manual-off', async ({ n, res }) => sse(res, { name: 'adversarial-manual-off', ...final(`manual off ${n}`) }),
        { deferFirstResponse: true, earlierHandler: true, env: { P444_DELAY: '1' } })
      try {
        await until(() => events(manual).some(e => e.type === 'agent_settled'), 'manual-off initial response')
        await team(manual, ['standby', 'on', '--reason', 'G1'], 'manual-g1')
        await addReal(manual, 'P444_MANUAL_OFF', 'manual-off')
        await until(() => events(manual).some(e => e.type === 'delay_enter'), 'manual-off real event paused')
        assert.equal((await team(manual, ['standby', 'off'], 'manual-off-command')).status, 0)
        writeFileSync(join(manual.dir, 'release-event'), 'release')
        await until(() => lastBatch(manual)?.phase === 'observed', 'manual-off observation')
        assert.equal(lastBatch(manual).outcome.standby, 'already-off')
        assert.equal(snapshot(manual.state).standby.on, false)
        writeFileSync(join(manual.dir, 'receipt.json'), JSON.stringify({ final: snapshot(manual.state) }, null, 2))
      } finally { writeFileSync(join(manual.dir, 'release-event'), 'release'); await stop(manual) }
    })

    if (adversarialCase('death-event')) await test('death after a real event becomes unknown without resend; late replay cannot clear fresh G2', async () => {
      const info = await start('adversarial-death-event', async ({ n, res }) => sse(res, { name: 'adversarial-death-event', ...final(`death event ${n}`) }),
        { deferFirstResponse: true, earlierHandler: true, env: { P444_KILL_AT: 'event' } })
      try {
        await until(() => events(info).some(e => e.type === 'agent_settled'), 'death-event initial response')
        await team(info, ['standby', 'on', '--reason', 'G1'], 'death-event-g1')
        await addReal(info, 'P444_DEATH_AFTER_EVENT', 'death-event')
        await until(() => existsSync(info.done) && events(info).some(e => e.type === 'delay_enter'), 'death inside earlier real event handler')
        const original = replayPayload(info, 'late-original-event')
        assert.equal(lastBatch(info).phase, 'intent'); assert.equal(snapshot(info.state).standby.on, true)
        await restartDirect(info)
        await delay(500)
        const ledger = () => readFileSync(join(info.state, 'inbox-watch.log'), 'utf8')
        assert.equal((ledger().match(/reminder intent-sent/g) ?? []).length, 1, 'restart did not resend the old intent')
        await until(() => lastBatch(info)?.phase === 'unknown', 'actual sixty-second deadline marks the old intent unknown')
        assert.equal(snapshot(info.state).standby.on, true)
        await team(info, ['standby', 'off'], 'death-event-off1')
        await team(info, ['standby', 'on', '--reason', 'fresh G2 after restart'], 'death-event-g2')
        await replay(info, original, 'late original event')
        await until(() => lastBatch(info)?.phase === 'observed', 'late real event observes unknown batch')
        assert.equal(lastBatch(info).outcome.standby, 'generation-ambiguous')
        assert.equal(snapshot(info.state).standby.on, true); assert.equal(snapshot(info.state).standby.generation, 2)
        assert.equal(snapshot(info.state).audit.filter(a => a.op === 'remind-observed').length, 1)
        assert.equal((ledger().match(/reminder intent-sent/g) ?? []).length, 1, 'late observation caused no automatic resend')
        writeFileSync(join(info.dir, 'receipt.json'), JSON.stringify({ final: snapshot(info.state),
          automaticSendCount: (ledger().match(/reminder intent-sent/g) ?? []).length,
          replaySends: events(info).filter(e => e.type === 'fixture_send'), requestCount: requests(info).length,
          timeline: events(info).filter(e => ['session_start', 'delay_enter', 'custom_start', 'fixture_send'].includes(e.type)) }, null, 2))
      } finally { await stop(info) }
    })
  }

  if (selection.includes('death')) {
    for (const point of ['before-call', 'after-call']) await test(`process death ${point} preserves intent and never blind-resends`, async () => {
      const name = `adversarial-death-${point}`
      const info = await start(name, async ({ n, res }) => sse(res, { name, ...final(`${point} ${n}`) }), {
        skillCopy: true, deferFirstResponse: true, env: { P444_KILL_AT: point },
        mutate: copied => {
          const path = join(copied, 'extension/team-inbox-watch.ts'), source = readFileSync(path, 'utf8')
          const before = '        pi.sendMessage({\n'
          const after = "        }, { triggerTurn: true, deliverAs: 'followUp' })\n"
          assert.equal(source.split(before).length, 2); assert.equal(source.split(after).length, 2)
          writeFileSync(path, source.replace(before, `        appendFileSync(join(process.env.P442_EVIDENCE, 'pi-calls.log'), 'before-invoke\\n')\n        if (process.env.P444_KILL_AT === 'before-call') process.kill(process.pid, 'SIGKILL')\n${before}`)
            .replace(after, `${after}        appendFileSync(join(process.env.P442_EVIDENCE, 'pi-calls.log'), 'after-invoke\\n')\n        if (process.env.P444_KILL_AT === 'after-call') process.kill(process.pid, 'SIGKILL')\n`))
        },
      })
      try {
        await until(() => events(info).some(e => e.type === 'agent_settled'), `${point} initial response`)
        const plan = plans.get(name)
        if (point === 'after-call') {
          plan.gateN = plan.requests
          plan.gate = new Promise(resolve => { info.releaseBusy = resolve })
          await control(info, 'busy')
          await until(() => requests(info).length === plan.gateN + 1, 'after-call busy turn')
        }
        await team(info, ['standby', 'on', '--reason', point], `${point}-g1`)
        await addReal(info, `P444_DEATH_${point}`, point)
        await until(() => existsSync(info.done), `${point} process death`)
        assert.equal(lastBatch(info).phase, 'intent'); assert.equal(snapshot(info.state).standby.on, true)
        assert(!events(info).some(e => e.type === 'custom_start' && e.customType === 'team-reminder'), 'no observation was manufactured')
        const ledgerBefore = readFileSync(join(info.state, 'inbox-watch.log'), 'utf8')
        assert.equal((ledgerBefore.match(/reminder intent-sent/g) ?? []).length, 0, 'death precedes the post-call ledger append')
        const callsBefore = readFileSync(join(info.dir, 'pi-calls.log'), 'utf8')
        assert.equal((callsBefore.match(/before-invoke/g) ?? []).length, 1)
        assert.equal((callsBefore.match(/after-invoke/g) ?? []).length, point === 'before-call' ? 0 : 1)
        await restartDirect(info)
        await delay(500)
        const ledgerAfter = readFileSync(join(info.state, 'inbox-watch.log'), 'utf8')
        assert.equal((ledgerAfter.match(/reminder intent-sent/g) ?? []).length, 0,
          'restart did not reach another post-call ledger append')
        const callsAfter = readFileSync(join(info.dir, 'pi-calls.log'), 'utf8')
        assert.equal((callsAfter.match(/before-invoke/g) ?? []).length, 1, 'restart did not issue another Pi call')
        assert.equal((callsAfter.match(/after-invoke/g) ?? []).length, point === 'before-call' ? 0 : 1)
        assert.equal(lastBatch(info).phase, 'intent'); assert.equal(snapshot(info.state).standby.on, true)
        writeFileSync(join(info.dir, 'receipt.json'), JSON.stringify({ point, final: snapshot(info.state),
          calls: callsAfter, automaticPostCallLedgerCount: (ledgerAfter.match(/reminder intent-sent/g) ?? []).length }, null, 2))
      } finally { info.releaseBusy?.(); await stop(info) }
    })
  }

  if (selection.includes('withdrawal')) {
    for (const action of ['new', 'fork']) await test(`${action}: invalid replacement session immediately loses ready evidence`, async () => {
      const name = `${action}-hide`
      const info = await start(name, async ({ n, res }) => sse(res, { name, ...final(`${action} response ${n}`) }), { deferFirstResponse: true })
      try {
        await until(() => requests(info).length === 1 && events(info).some(e => e.type === 'agent_settled'), `${action} initial response`)
        const added = await team(info, ['remind', 'add', '--after', '1h', '--message', `before ${action}`], `add-before-${action}`)
        assert.equal(added.status, 0)
        const before = readFileSync(join(info.state, 'reminders/state.json'), 'utf8')
        await tmux('rename-window', '-t', info.pane, 'not-pm')
        await tmux('send-keys', '-t', info.pane, '-l', `/p442-control ${action}`); await tmux('send-keys', '-t', info.pane, 'Enter')
        await until(() => events(info).filter(e => e.type === 'session_start').length >= 2, `${action} replacement session`)
        const current = events(info).filter(e => e.type === 'session_start').at(-1)
        assert.equal(current.reminderTools[0]?.exposure, 'hidden')
        assert.equal(current.activeTools.length, 0)
        const evidencePath = join(info.state, 'remind-tool/current.json')
        if (existsSync(evidencePath)) assert.equal(json(evidencePath).status, 'hidden')
        assert(!/PM 提醒工具\s+.*ready/.test(await doctor(info)), 'doctor is not ready in the same replacement, without a 20s wait')
        assert.equal(readFileSync(join(info.state, 'reminders/state.json'), 'utf8'), before)
      } finally { await stop(info) }
    })
  }

  if (selection.includes('doctor') || selection.includes('noentry')) {
    await test('running PM with no entry is unknown, not a load failure', async () => {
      const info = await start('noentry', async ({ n, res }) => sse(res, { name: 'noentry', ...final('no entry') }),
        { formalStart: true, invalid: 'no-entry', deferFirstResponse: true })
      try {
        await until(() => events(info).some(e => e.type === 'agent_settled'), 'no-entry response')
        assert.match(await doctor(info), /PM 提醒工具\s+.*unknown evidence:ENOENT/)
        assert(!existsSync(join(info.state, 'reminders/state.json')))
      } finally { await stop(info) }
    })
  }
  if (selection.includes('doctor')) {
    await test('generated config mismatch hides the tool and leaves a specific doctor error', async () => {
      const info = await start('config-mismatch', async ({ n, res }) => sse(res, { name: 'config-mismatch', ...final('config mismatch') }), {
        configure: mismatchGeneratedSession, deferFirstResponse: true,
      })
      try {
        await until(() => existsSync(join(info.state, 'remind-tool/current.json')) && events(info).some(e => e.type === 'agent_settled'), 'config mismatch settles')
        await assertConfigMismatch(info)
      } finally { await stop(info) }
    })
    await test('flip: deleting config-error evidence turns the named visibility assertion red', async () => {
      const info = await start('config-error-flip', async ({ n, res }) => sse(res, { name: 'config-error-flip', ...final('config error flip') }), {
        skillCopy: true, configure: mismatchGeneratedSession, deferFirstResponse: true,
        mutate: copied => {
          const path = join(copied, 'extension/team-remind.ts'), source = readFileSync(path, 'utf8')
          const anchor = "        publish('error', 'hidden', e?.message ?? String(e))"
          assert.equal(source.split(anchor).length, 2)
          writeFileSync(path, source.replace(anchor, '        // P450 flip: config-error evidence write removed'))
        },
      })
      try {
        await until(() => events(info).some(e => e.type === 'agent_settled'), 'config error flip settles')
        let failure
        try { await assertConfigMismatch(info) } catch (e) { failure = e }
        assert.match(failure?.message ?? '', /mismatched config leaves visible error evidence/,
          'removing the write must fail the named error-evidence assertion')
        console.log(`EXPECTED RED config-error evidence: ${failure.message.split('\n')[0]}`)
      } finally { await stop(info) }
    })
    await test('explicit bootstrap failure is error while fresh', async () => {
      const info = await start('loaderror', async ({ n, res }) => sse(res, { name: 'loaderror', ...final('load error') }), {
        skillCopy: true, deferFirstResponse: true,
        mutate: copied => {
          const path = join(copied, 'extension/team-remind.ts'), source = readFileSync(path, 'utf8')
          const anchor = "pi.registerTool(definition('direct') as any)"
          assert.equal(source.split(anchor).length, 2)
          writeFileSync(path, source.replace(anchor, "throw new Error('controlled direct registration failure')"))
        },
      })
      try {
        await until(() => existsSync(join(info.state, 'remind-tool/current.json')), 'bootstrap error evidence')
        const record = json(join(info.state, 'remind-tool/current.json'))
        assert.equal(record.status, 'error'); assert.equal(record.exposure, 'hidden')
        assert.match(await doctor(info), /PM 提醒工具\s+.*error controlled direct registration failure/)
        assert(!existsSync(join(info.state, 'reminders/state.json')))
      } finally { await stop(info) }
    })
  }
} finally {
  server.closeAllConnections(); await new Promise(resolve => server.close(resolve))
}
await stopPoint()
console.log(`remind-tool-real: passed=${passed} failed=${failed} evidence=${evidence}`)
if (failed) process.exitCode = 1
