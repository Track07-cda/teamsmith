#!/usr/bin/env node
/** Product parser/source evidence. All fixtures and mutations stay here, never in product code. */
import assert from 'node:assert/strict'
import { mkdtempSync, mkdirSync, readFileSync, writeFileSync, rmSync, copyFileSync, existsSync, symlinkSync, linkSync, openSync, closeSync, appendFileSync, chmodSync, lstatSync, realpathSync, constants as C } from 'node:fs'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'
import { spawn, spawnSync } from 'node:child_process'

const here = dirname(fileURLToPath(import.meta.url))
const modulePath = process.env.TEST_CAPTURE_MODULE ?? resolve(here, '../scripts/reply-capture.mjs')
const product = await import(pathToFileURL(modulePath).href)
const { parseReply, CaptureJournal, ReplyCapture, runReplyWriter, processIdentity, sourceKey, safeDirectory, inspectRuntime, resolvePMIdentity, updateRuntime } = product
const tests = []
const test = (name, run) => tests.push({ name, run })
const message = (text, extra = {}) => ({ role: 'assistant', content: [{ type: 'text', text }], stopReason: 'stop', timestamp: 1, ...extra })
const textOf = m => m.content.filter(b => b.type === 'text').map(b => b.text).join('')
const marker = '[[team-reply]]'
const turnEvent = (id, message, extra = {}) => {
  const toolCalls = Array.isArray(message.content) ? message.content.filter(b => b.type === 'toolCall') : []
  const toolResults = toolCalls.map(call => ({ role: 'toolResult', toolCallId: call.id, content: [{ type: 'text', text: 'controlled tool result' }], timestamp: 1 }))
  const toolResultEntryIds = toolCalls.map((_, i) => `${id}-result-${i + 1}`)
  return {
    type: 'turn_end', message, messageEntryId: id, toolResults, toolResultEntryIds,
    outcome: message.stopReason === 'aborted' ? 'aborted' : message.stopReason === 'error' ? 'error' : 'completed',
    ...extra,
  }
}
const settledEvent = (aborted = false) => ({ type: 'agent_settled', aborted })
function expect(input, body, candidate, reason) {
  const m = typeof input === 'string' ? message(input) : input
  const parsed = parseReply(m)
  assert.equal(textOf(parsed.message), body)
  assert.equal(parsed.body, body)
  assert.equal(parsed.candidate, candidate)
  if (reason) assert.equal(parsed.reason, reason)
  const original = textOf(m)
  let rebuilt = '', at = 0
  for (const [lo, hi] of parsed.ranges) { rebuilt += original.slice(at, lo); at = hi }
  rebuilt += original.slice(at)
  assert.deepEqual(Buffer.from(parsed.body), Buffer.from(rebuilt), 'original ranges / UTF-8 bytes')
  assert.equal(parsed.message.stopReason, m.stopReason)
  assert.equal(parsed.message.timestamp, m.timestamp)
  return parsed
}

for (const literal of [marker + ' ', ' ' + marker, '\t' + marker, '> ' + marker, '- ' + marker, '\\' + marker,
  '[[Team-reply]]', '[[team-', '[[team-reply:abc]]def]]', '[[team-reply', '[[team-reply:a]]b]]']) {
  test(`literal grammar ${JSON.stringify(literal)}`, () => {
    const m = message(`正文\n${literal}`)
    assert.deepEqual(parseReply(m).message, m)
    assert.equal(parseReply(m).candidate, false)
  })
}
test('exact final marker / own LF only / trailing blanks retained', () => {
  const p = expect(`正文\n${marker}\n \t\n\t`, '正文\n \t\n\t', true)
  assert.deepEqual(p.ranges, [[3, 18]])
  assert.equal(p.title, '正文')
})
test('explicit raw title retained', () => assert.equal(expect('正文\n[[team-reply: 标题 ]]', '正文\n', true).title, ' 标题 '))
for (const title of ['', ' ', 'x'.repeat(161), '\u001b[31m标题', 'a\u202eb', 'a\u200bb', '\ud800']) {
  test(`invalid explicit title ${JSON.stringify(title)}`, () => expect(`正文\n[[team-reply:${title}]]`, '正文\n', false, 'invalid-title'))
}
test('multiple complete lines cleaned / ambiguous', () => expect(`${marker}\n正文\n[[team-reply:标题]]\n`, '正文\n', false, 'ambiguous'))
test('single misplaced complete line cleaned', () => expect(`${marker}\n正文`, '正文', false, 'misplaced'))
test('empty body cleanup', () => expect(` \t\n${marker}`, ' \t\n', false, 'empty-body'))
test('bare CR after marker is not a blank logical line', () => expect(`正文\n${marker}\n\r`, '正文\n\r', false, 'misplaced'))
test('prose introduction does not protect bare reserved line', () => expect(`下面是标记\n${marker}`, '下面是标记\n', true))

const suffix = '示例：\\``\n[[team-reply]]\n`'
test('escaped-first-tick suffix inline-only exact content', () => {
  const m = message(suffix)
  assert.deepEqual(parseReply(m).message, m)
  expect(m, suffix, false, 'unmarked')
})
test('escaped-first-tick suffix inline+real only deletes real final', () => {
  const original = `${suffix}\n答复。\n${marker}`
  const p = expect(original, `${suffix}\n答复。\n`, true)
  assert.equal(p.ranges.length, 1)
})
for (const n of [1, 2, 3, 4]) {
  const input = `${'\\'.repeat(n)}\`\`\n${marker}\n\`\n答复\n${marker}`
  test(`backslash parity ${n} maximal suffix`, () => {
    const odd = n % 2 === 1
    expect(input, odd ? input.slice(0, -marker.length) : input.replace(`${marker}\n`, '').slice(0, -marker.length), odd, odd ? 'candidate' : 'ambiguous')
  })
}
test('in-span backslash does not escape exact closer', () => {
  const input = `\`\`\n${marker}\n\\\`\`\n答复\n${marker}`
  expect(input, input.slice(0, -marker.length), true)
})
test('paired inline spans cross logical lines', () => {
  const input = `\`\`\n${marker}\n\`\`\n正文\n${marker}`
  expect(input, input.slice(0, -marker.length), true)
})
test('maximal runs close only equal lengths not 1 or 3', () => {
  const input = `\`\`\n\`\n${marker}\nx\`\`\`\n${marker}\n\`\`\n正文\n${marker}`
  expect(input, input.slice(0, -marker.length), true)
})
test('unmatched opener literal and later shorter pair still considered', () => {
  const input = `\`\`\n${marker}\n\`\n${marker}\n\`\n正文\n${marker}`
  expect(input, input.replace(`${marker}\n`, '').slice(0, -marker.length), false, 'ambiguous')
})
test('unmatched opener does not swallow real final marker to EOF', () => expect(`\`\` unmatched\n正文\n${marker}`, '`` unmatched\n正文\n', true))
for (const open of ['```js', '~~~text', '   ````']) {
  test(`fence protection ${open}`, () => {
    const close = open.includes('~') ? '~~~~' : '`````'
    const input = `${open}\n${marker}\n${close}\n正文\n${marker}`
    expect(input, input.slice(0, -marker.length), true)
  })
}
test('unclosed fence protects to EOF', () => {
  const input = `~~~\n${marker}\n
tail\n${marker}`
  expect(input, input, false)
})
test('fence closer wrong kind/short/nonblank suffix stays protected', () => {
  const input = `\`\`\`\`\n${marker}\n~~~\n\`\`\`\n\`\`\`\` bad\n${marker}\n\`\`\`\`\n正文\n${marker}`
  expect(input, input.slice(0, -marker.length), true)
})
test('backtick info containing tick is not a fence', () => expect(`\`\`\` info\`\n正文\n${marker}`, '``` info`\n正文\n', true))
test('inline pairs never cross fence boundary', () => {
  const input = `\`\`\n~~~\nexample\n~~~\n${marker}\n\`\`\n正文\n${marker}`
  expect(input, input.replace(`${marker}\n`, '').slice(0, -marker.length), false, 'ambiguous')
})
test('CRLF/Unicode/cross-block offset projection preserves every field', () => {
  const m = message('', { content: [
    { type: 'thinking', thinking: 'hidden [[team-reply]]', signature: 'sig' },
    { type: 'text', text: '😀甲\r\n[[team-', signature: 'a' },
    { type: 'text', text: '', other: { keep: 1 } },
    { type: 'image', data: 'abc', mimeType: 'image/png' },
    { type: 'text', text: 'reply]]\r\n\r\n', signature: 'b' },
    { type: 'toolCall', id: 't1', name: 'read', arguments: { path: 'literal' } },
  ], usage: { output: 12 }, extra: { untouched: true } })
  const p = expect(m, '😀甲\r\n\r\n', true)
  assert.deepEqual(p.ranges, [[5, 21]])
  assert.deepEqual(p.message, { ...m, content: m.content.map((b, i) => i === 1 ? { ...b, text: '😀甲\r\n' } : i === 4 ? { ...b, text: '\r\n' } : b) })
})
test('cross-block inline protection and raw bytes', () => {
  const input = `${suffix}\n答复。\r\n${marker}\r\n\r\n`
  for (let i = 0; i <= input.length; i++) {
    const m = message('', { content: [{ type: 'text', text: input.slice(0, i), signature: '1' }, { type: 'text', text: '' }, { type: 'text', text: input.slice(i), signature: '2' }] })
    expect(m, `${suffix}\n答复。\r\n\r\n`, true)
  }
})
test('derived title ignores Magic Context in title view only', () => {
  const body = '§123§  \n \t§456§  答复😀\n'
  const p = expect(body + marker, body, true)
  assert.equal(p.title, '答复😀')
})
test('derived title removes controls and clips complete codepoints', () => {
  const body = '§7§ \u001b😀'.repeat(200) + '\n'
  const p = expect(body + marker, body, true)
  assert.equal(Array.from(p.title).length, 160)
  assert.ok(!p.title.includes('\u001b'))
})
test('derived title fallback', () => assert.equal(expect(`§7§\n${marker}`, '§7§\n', true).title, '关键回复'))
for (const [name, body, valid] of [['limit exact', 'x'.repeat(131071) + '\n', true], ['limit overflow', 'x'.repeat(131072) + '\n', false], ['NUL', 'x\0\n', false], ['lone surrogate', '\ud800\n', false]]) {
  test(`body ${name}`, () => expect(body + '[[team-reply:标题]]', body, valid, valid ? 'candidate' : 'invalid-body'))
}
for (const stopReason of ['stop', 'toolUse', 'length', 'error', 'aborted']) {
  test(`terminal ${stopReason} always cleans`, () => expect(message(`正文\n${marker}`, { stopReason }), '正文\n', true))
}
for (const role of ['user', 'custom', 'toolResult']) {
  test(`not scanned ${role}`, () => {
    const m = message(`正文\n${marker}`, { role })
    assert.equal(parseReply(m).message, m)
    assert.equal(parseReply(m).candidate, false)
  })
}

async function mutations() {
  const root = mkdtempSync('/var/tmp/p396-parser-flips.')
  const source = readFileSync(modulePath, 'utf8')
  const arms = [
    ['inline-protection', 'ranges.push(...inlineSpans(text, start, text.length))', '// removed inline protection', 'paired inline spans'],
    ['escaped-whole-run', 'const opener = run.start + run.escaped', 'if (run.escaped) continue; const opener = run.start', 'escaped-first-tick suffix inline-only'],
    ['ignore-parity', 'const opener = run.start + run.escaped', 'const opener = run.start', 'backslash parity 1'],
    ['arbitrary-run', 'const closers = byLength.get(length) ?? []', 'const closers = runs.map((_, i) => i)', 'maximal runs close only equal'],
    ['unmatched-EOF', "if (lo === closers.length) continue // Unmatched opener is literal, not protection to EOF.", 'if (lo === closers.length) { ranges.push([opener, end]); break }', 'unmatched opener does not swallow'],
    ['offset-bytes', 'offset += block.text.length', "offset += Buffer.byteLength(block.text, 'utf8')", 'CRLF/Unicode/cross-block offset'],
    ['in-span-escape', 'byLength.get(length).push(index)', 'if (!slashes) byLength.get(length).push(index)', 'in-span backslash'],
  ]
  try {
    const scripts = join(root, 'scripts'); mkdirSync(scripts)
    copyFileSync(resolve(here, '../scripts/replies.mjs'), join(scripts, 'replies.mjs'))
    for (const [name, old, replacement, named] of arms) {
      assert.equal(source.split(old).length, 2, `${name}: unique mutation target`)
      const target = join(scripts, 'reply-capture.mjs')
      writeFileSync(target, source.replace(old, replacement))
      const r = spawnSync(process.execPath, [fileURLToPath(import.meta.url), '--select', 'parser'], { env: { ...process.env, TEST_CAPTURE_MODULE: target }, encoding: 'utf8' })
      const output = `${r.stdout}${r.stderr}`
      if (process.env.TEAM_REPLY_EVIDENCE) {
        mkdirSync(process.env.TEAM_REPLY_EVIDENCE, { recursive: true })
        writeFileSync(join(process.env.TEAM_REPLY_EVIDENCE, `parser-flip-${name}.log`), output)
      }
      assert.equal(r.status, 1, `${name}: product mutation must fail`)
      assert.ok(output.split('\n').some(line => line.startsWith('FAIL ') && line.includes(named)), `${name}: named assertion must fail: ${named}`)
      console.log(`PASS mutation ${name}: named assertion red (${named})`)
    }
    writeFileSync(join(scripts, 'reply-capture.mjs'), source)
    const restored = spawnSync(process.execPath, [fileURLToPath(import.meta.url), '--select', 'parser'], { env: { ...process.env, TEST_CAPTURE_MODULE: join(scripts, 'reply-capture.mjs') }, encoding: 'utf8' })
    assert.equal(restored.status, 0, restored.stdout + restored.stderr)
    console.log('PASS mutation restoration: parser green')
  } finally { rmSync(root, { recursive: true, force: true }) }
}

const sourceTests = []
const state = (name, run) => sourceTests.push({ name, run })
const team = resolve(here, '../scripts/team')
const cleanEnv = Object.fromEntries(Object.entries(process.env).filter(([key]) => !key.startsWith('TEAM_')))
async function fixture(run) {
  const root = mkdtempSync('/var/tmp/p396-source.')
  try {
    const init = spawnSync('git', ['init', '-q', '-b', 'main', root], { encoding: 'utf8' })
    assert.equal(init.status, 0, init.stderr)
    mkdirSync(join(root, '.pi/team/state'), { recursive: true })
    writeFileSync(join(root, '.pi/team/config.sh'), '# private fixture\n')
    writeFileSync(join(root, 'session.jsonl'), '')
    const identity = { root, state: join(root, '.pi/team/state'), config: join(root, '.pi/team/config.sh'), sessionId: 'private-session', sessionFile: join(root, 'session.jsonl') }
    const branch = [], diagnostics = [], writes = []
    let current = true, verified = true, calls = 0
    const view = () => ({ identity: { ...identity }, leaf: branch.at(-1)?.id ?? null, branch: [...branch], entry: id => branch.find(entry => entry.id === id) })
    const invokeWriter = async (record, env = cleanEnv) => {
      const input = { entryId: record.entryId, title: record.title, body: record.body }
      const result = await runReplyWriter({ team, identity, env }, record)
      writes.push({ ...input, result: { ...result } })
      return result
    }
    const writer = async record => { calls++; return invokeWriter(record) }
    const journal = new CaptureJournal(identity)
    const options = { identity, journal, current: () => current, verify: () => verified, writer, owner: { ...processIdentity(process.pid), generation: 'test-owner' }, diagnostic: d => diagnostics.push(d) }
    const engine = new ReplyCapture(options)
    const snapshot = () => JSON.parse(readFileSync(journal.path, 'utf8'))
    const cli = (args, input, env = cleanEnv) => spawnSync('bash', [team, '--root', root, 'reply', ...args], { cwd: root, input, env, encoding: 'utf8' })
    const list = () => { const r = cli(['list', '--json']); assert.equal(r.status, 0, r.stderr); return JSON.parse(r.stdout) }
    const emit = (input, id = `entry-${branch.length + 1}`, { bind = true, settle = true, aborted = false, begin = true, event = {}, engine: target = engine } = {}) => {
      if (begin) target.before(view())
      target.start(input, view())
      const cleaned = target.end(input, view())
      branch.push({ type: 'message', id, parentId: branch.at(-1)?.id ?? null, message: cleaned })
      const turn = turnEvent(id, cleaned, event)
      for (const [index, result] of turn.toolResults.entries()) branch.push({ type: 'message', id: turn.toolResultEntryIds[index], parentId: id, message: result })
      if (bind) target.turn(turn, view())
      if (settle) target.settled(settledEvent(aborted), view())
      return cleaned
    }
    await run({ root, identity, branch, view, engine, journal, options, emit, snapshot, cli, list, diagnostics,
      calls: () => calls, writes: () => writes, invokeWriter, revoke: () => { current = false }, degrade: () => { verified = false } })
  } finally { rmSync(root, { recursive: true, force: true }) }
}
const records = f => Object.values(f.snapshot().sources)
const writesById = (f, expectedIds) => {
  const writes = f.writes()
  assert.deepEqual(writes.map(write => write.entryId).sort(), [...expectedIds].sort(), 'one checked write per expected source')
  return new Map(writes.map(write => [write.entryId, write]))
}
const assertSavedWrite = (write, record) => {
  assert.equal(record.status, 'saved')
  assert.ok(record.attempt?.token, 'saved record carries its attempt token')
  assert.equal(write.entryId, record.entryId)
  assert.equal(write.title, record.title)
  assert.equal(write.body, record.body)
  assert.equal(write.result.status, 0)
  assert.equal(write.result.error, undefined)
  assert.equal(write.result.signal, null)
  const receipt = JSON.parse(write.result.stdout)
  assert.equal(receipt.from, 'pm')
  assert.equal(receipt.outcome, 'saved')
  assert.equal(receipt.no, record.no)
  assert.equal(receipt.title, record.title)
  assert.equal(receipt.bytes, Buffer.byteLength(record.body))
  assert.match(receipt.sha256, /^[0-9a-f]{64}$/)
}
state('null first leaf stages unbound then actual binding pending then settled saved/raw', () => fixture(async f => {
  f.engine.before(f.view()); assert.equal(f.view().leaf, null)
  const input = message('§123§ 完整😀正文\r\n[[team-reply:真实标题]]\r\n\r\n')
  f.engine.start(input, f.view())
  const cleaned = f.engine.end(input, f.view())
  assert.equal(textOf(cleaned), '§123§ 完整😀正文\r\n\r\n')
  assert.equal(Object.values(f.snapshot().intents)[0].status, 'unbound')
  assert.equal(records(f).length, 0); assert.equal(f.calls(), 0)
  f.branch.push({ type: 'message', id: 'actual-entry', message: cleaned })
  f.engine.turn(turnEvent('actual-entry', cleaned), f.view())
  assert.equal(records(f)[0].status, 'pending'); assert.equal(f.calls(), 0)
  f.engine.settled(settledEvent(false), f.view()); await f.engine.drain()
  const record = records(f)[0]
  assert.equal(record.status, 'saved'); assert.equal(record.no, 1); assert.equal(f.calls(), 1)
  assert.deepEqual(record.source, [f.identity.root, f.identity.state, f.identity.sessionId, f.identity.sessionFile, 'actual-entry'])
  const raw = f.cli(['show', '1', '--raw']); assert.equal(raw.status, 0, raw.stderr)
  assert.deepEqual(Buffer.from(raw.stdout), Buffer.from(textOf(cleaned)))
}))
state('escaped suffix inline-only no journal and inline+real one real writer/raw', () => fixture(async f => {
  f.emit(message(suffix)); await f.engine.drain()
  assert.equal(f.calls(), 0); assert.ok(!existsSync(f.journal.path))
  const body = `${suffix}\n答复。\n`
  f.emit(message(body + marker)); await f.engine.drain()
  assert.equal(f.calls(), 1); assert.equal(records(f)[0].status, 'saved')
  assert.equal(f.cli(['show', '1', '--raw']).stdout, body)
}))
for (const [name, input] of [['queued ordinary', message('普通最终回答')], ['tool', message(`tool\n${marker}`, { stopReason: 'toolUse', content: [{ type: 'text', text: `tool\n${marker}` }, { type: 'toolCall', id: 'c1', name: 'read', arguments: {} }] })], ['error', message(`error\n${marker}`, { stopReason: 'error' })], ['length', message(`length\n${marker}`, { stopReason: 'length' })], ['aborted', message(`aborted\n${marker}`, { stopReason: 'aborted' })]]) {
  state(`later ${name} message does not supersede an earlier marked stop`, () => fixture(async f => {
    const earlier = `earlier ${name}\n`
    f.emit(message(earlier + marker), 'early', { settle: false })
    const cleaned = f.emit(input, 'latest', { begin: false, settle: false })
    assert.ok(!textOf(cleaned).includes(marker))
    assert.equal(f.calls(), 0); assert.equal(f.writes().length, 0)
    assert.equal(records(f).length, 1); assert.equal(records(f)[0].status, 'pending')
    assert.equal(records(f)[0].settledLeaf, undefined)
    assert.equal(records(f)[0].no, undefined); assert.equal(records(f)[0].attempt, undefined)
    assert.equal(f.list().entries.length, 0)
    f.engine.settled(settledEvent(false), f.view()); await f.engine.drain()
    assert.equal(f.calls(), 1)
    const saved = records(f).find(record => record.entryId === 'early')
    assert.equal(saved.status, 'saved'); assert.equal(saved.no, 1)
    assert.equal(saved.body, earlier)
    assertSavedWrite(f.writes()[0], saved)
    const raw = f.cli(['show', '1', '--raw']); assert.equal(raw.status, 0, raw.stderr)
    assert.equal(raw.stdout, earlier)
    assert.equal(f.list().entries.length, 1)
    assert.equal(f.list().entries[0].no, 1)
  }))
}
state('retry/before-settle continuation preserves both marked stops', () => fixture(async f => {
  const earlierMessage = message('', { content: [
    { type: 'thinking', thinking: 'hidden', thinkingSignature: undefined },
    { type: 'text', text: `earlier\n${marker}` },
  ] })
  f.emit(earlierMessage, 'early', { settle: false })
  f.emit(message(`final\n${marker}`), 'final', { begin: false, settle: false })
  assert.equal(f.calls(), 0); assert.equal(f.writes().length, 0)
  const pending = records(f)
  assert.deepEqual(pending.map(record => record.status), ['pending', 'pending'])
  assert.ok(pending.every(record => record.settledLeaf === undefined && record.no === undefined && record.attempt === undefined))
  assert.equal('thinkingSignature' in pending.find(record => record.entryId === 'early').message.content[0], false, 'journal persistence drops the explicit undefined property')
  assert.equal(f.list().entries.length, 0)
  f.engine.settled(settledEvent(false), f.view()); await f.engine.drain()
  assert.equal(f.calls(), 2)
  const writeMap = writesById(f, ['early', 'final'])
  const saved = records(f).filter(record => record.status === 'saved')
  assert.equal(saved.length, 2)
  assert.deepEqual(saved.map(record => record.no).sort(), [1, 2])
  assert.deepEqual(saved.map(record => record.body).sort(), ['earlier\n', 'final\n'])
  assert.deepEqual(saved.map(record => record.title), ['earlier', 'final'])
  for (const record of saved) {
    assertSavedWrite(writeMap.get(record.entryId), record)
    const raw = f.cli(['show', String(record.no), '--raw'])
    assert.equal(raw.status, 0, raw.stderr)
    assert.equal(raw.stdout, record.body)
  }
  assert.equal(f.list().entries.length, 2)
}))
state('overall abort after successful stop denies eligibility', () => fixture(async f => {
  f.emit(message(`answer\n${marker}`), 'e1', { aborted: true })
  await f.engine.drain(); assert.equal(f.calls(), 0); assert.equal(f.writes().length, 0)
  const [record] = records(f)
  assert.equal(record.status, 'pending'); assert.equal(record.settledLeaf, undefined)
  assert.equal(record.no, undefined); assert.equal(record.attempt, undefined)
  assert.equal(f.list().entries.length, 0)
  const resumed = new ReplyCapture(f.options); resumed.recover(f.view()); await resumed.drain()
  assert.equal(f.calls(), 0); assert.equal(f.writes().length, 0)
}))
state('overall abort after successful stops denies eligibility for every entry', () => fixture(async f => {
  f.emit(message(`first\n${marker}`), 'e1', { settle: false })
  f.emit(message(`second\n${marker}`), 'e2', { begin: false, settle: false })
  assert.equal(f.calls(), 0); assert.equal(f.writes().length, 0)
  const before = records(f); assert.equal(before.length, 2)
  assert.ok(before.every(record => record.status === 'pending' && record.settledLeaf === undefined && record.no === undefined && record.attempt === undefined))
  f.engine.settled(settledEvent(true), f.view())
  await f.engine.drain(); assert.equal(f.calls(), 0); assert.equal(f.writes().length, 0)
  assert.deepEqual(records(f).map(record => record.status), ['pending', 'pending'])
  assert.ok(records(f).every(record => record.settledLeaf === undefined))
  assert.equal(f.list().entries.length, 0)
  const resumed = new ReplyCapture(f.options); resumed.recover(f.view()); await resumed.drain(); assert.equal(f.calls(), 0); assert.equal(f.writes().length, 0)
}))
state('missing final settlement or aborted field denies eligibility even with two stops', () => fixture(async f => {
  f.emit(message(`first\n${marker}`), 'e1', { settle: false })
  f.emit(message(`second\n${marker}`), 'e2', { begin: false, settle: false })
  assert.equal(f.calls(), 0); assert.equal(f.writes().length, 0)
  assert.ok(records(f).every(record => record.status === 'pending' && record.settledLeaf === undefined))
  const resumed = new ReplyCapture(f.options); resumed.recover(f.view()); await resumed.drain(); assert.equal(f.calls(), 0); assert.equal(f.writes().length, 0)
  f.engine.settled({ type: 'agent_settled' }, f.view())
  await f.engine.drain(); assert.equal(f.calls(), 0); assert.equal(f.writes().length, 0)
  assert.deepEqual(records(f).map(record => record.status), ['pending', 'pending'])
  assert.ok(records(f).every(record => record.settledLeaf === undefined))
  assert.equal(f.list().entries.length, 0)
}))
state('no binding never substitutes current leaf or same body', () => fixture(async f => {
  f.emit(message(`answer\n${marker}`), 'e1', { bind: false })
  await f.engine.drain(); assert.equal(f.calls(), 0); assert.equal(records(f).length, 0)
  const resumed = new ReplyCapture(f.options); resumed.recover(f.view()); await resumed.drain(); assert.equal(f.calls(), 0)
}))
state('mismatched entry binding is invalidated not repaired', () => fixture(async f => {
  f.emit(message(`answer\n${marker}`), 'e1', { bind: false, settle: false })
  const good = f.branch[0].message
  f.engine.turn(turnEvent('wrong', good), f.view())
  f.engine.turn(turnEvent('e1', good), f.view())
  f.engine.settled(settledEvent(false), f.view()); await f.engine.drain()
  assert.equal(f.calls(), 0); assert.equal(records(f).length, 0)
}))
state('earlier identical entry cannot claim a binding and is not repaired by a later event', () => fixture(async f => {
  f.emit(message('same body\n'), 'old', { settle: false })
  const cleaned = f.emit(message(`same body\n${marker}`), 'new', { begin: false, bind: false, settle: false })
  assert.equal(textOf(cleaned), 'same body\n')
  f.engine.turn(turnEvent('old', cleaned), f.view())
  f.engine.turn(turnEvent('new', cleaned), f.view())
  f.engine.settled(settledEvent(false), f.view()); await f.engine.drain()
  assert.equal(f.calls(), 0); assert.equal(records(f).length, 0)
  assert.ok(f.diagnostics.some(d => d.reason === 'binding-mismatch' && d.entryId === 'old'))
}))
state('tool result entry cannot be bound as the marked assistant entry', () => fixture(async f => {
  const cleaned = f.emit(message(`answer\n${marker}`), 'e1', { bind: false, settle: false })
  const resultMessage = { role: 'toolResult', toolCallId: 'c1', content: [{ type: 'text', text: 'controlled tool result' }], timestamp: 1 }
  f.branch.push({ type: 'message', id: 'r1', parentId: 'e1', message: resultMessage })
  f.engine.turn(turnEvent('r1', cleaned), f.view())
  f.engine.settled(settledEvent(false), f.view()); await f.engine.drain()
  assert.equal(f.calls(), 0); assert.equal(records(f).length, 0)
}))
for (const [name, patch] of [
  ['missing entry id', event => ({ ...event, messageEntryId: undefined })],
  ['missing outcome', event => { const copy = { ...event }; delete copy.outcome; return copy }],
  ['aborted outcome', event => ({ ...event, outcome: 'aborted' })],
  ['missing tool results', event => { const copy = { ...event }; delete copy.toolResults; return copy }],
  ['missing tool result entries', event => { const copy = { ...event }; delete copy.toolResultEntryIds; return copy }],
  ['tool results present', event => ({ ...event, toolResults: [{ role: 'toolResult', toolCallId: 'c1', content: [], timestamp: 1 }], toolResultEntryIds: ['r1'] })],
  ['tool result entries without results', event => ({ ...event, toolResultEntryIds: ['r1'] })],
]) {
  state(`contradictory turn evidence (${name}) is invalidated and never repaired`, () => fixture(async f => {
    f.emit(message(`answer\n${marker}`), 'e1', { bind: false, settle: false })
    const good = f.branch[0].message
    f.engine.turn(patch(turnEvent('e1', good)), f.view())
    f.engine.turn(turnEvent('e1', good), f.view())
    f.engine.settled(settledEvent(false), f.view()); await f.engine.drain()
    assert.equal(f.calls(), 0); assert.equal(records(f).length, 0)
    assert.ok(f.diagnostics.some(d => d.reason === 'binding-mismatch' && (d.entryId === 'e1' || d.entryId === '')))
  }))
}
state('bad sibling binding leaves the independently valid entry in the same activity', () => fixture(async f => {
  f.emit(message(`good answer\n${marker}`), 'good-1', { settle: false })
  const cleanBad = f.emit(message(`bad answer\n${marker}`), 'bad-1', { begin: false, bind: false, settle: false })
  f.engine.turn(turnEvent('bad-1', cleanBad, { outcome: 'aborted' }), f.view())
  f.engine.settled(settledEvent(false), f.view()); await f.engine.drain()
  assert.equal(f.calls(), 1)
  const recs = records(f)
  assert.equal(recs.length, 1)
  assert.equal(recs[0].entryId, 'good-1'); assert.equal(recs[0].status, 'saved'); assert.equal(recs[0].no, 1)
  assert.equal(f.cli(['show', '1', '--raw']).stdout, 'good answer\n')
  assert.equal(f.list().entries.length, 1)
}))
state('marked mixed tool message is cleaned but never published while valid siblings each save', () => fixture(async f => {
  const body = 'same answer\n'
  f.emit(message(body + marker), 'e1', { settle: false })
  const mixed = message(`说明\n${marker}`, { stopReason: 'toolUse', content: [{ type: 'text', text: `说明\n${marker}` }, { type: 'toolCall', id: 'call-1', name: 'read', arguments: {} }] })
  const cleanMixed = f.emit(mixed, 'e2', { begin: false, settle: false })
  assert.ok(!textOf(cleanMixed).includes(marker))
  assert.deepEqual(cleanMixed.content.map(block => block.type), ['text', 'toolCall'])
  f.emit(message(body + marker), 'e3', { begin: false, settle: false })
  const before = records(f)
  assert.deepEqual(before.map(record => record.entryId), ['e1', 'e3'])
  assert.ok(before.every(record => record.status === 'pending' && record.settledLeaf === undefined && record.no === undefined && record.attempt === undefined))
  assert.equal(f.calls(), 0); assert.equal(f.writes().length, 0); assert.equal(f.list().entries.length, 0)
  f.engine.settled(settledEvent(false), f.view()); await f.engine.drain()
  assert.equal(f.calls(), 2)
  const writeMap = writesById(f, ['e1', 'e3'])
  const saved = records(f).filter(record => record.status === 'saved')
  assert.equal(saved.length, 2)
  assert.deepEqual(saved.map(record => record.no).sort(), [1, 2])
  assert.deepEqual(saved.map(record => record.body), [body, body])
  assert.deepEqual(saved.map(record => record.title), ['same answer', 'same answer'])
  assert.ok(saved.every(record => record.entryId !== 'e2'))
  assert.equal(f.list().entries.length, 2)
  for (const record of saved) {
    assertSavedWrite(writeMap.get(record.entryId), record)
    const raw = f.cli(['show', String(record.no), '--raw'])
    assert.equal(raw.status, 0, raw.stderr); assert.equal(raw.stdout, body)
  }
  assert.ok(!f.cli(['list', '--json']).stdout.includes('说明'))
}))
state('marked mixed tool message alone is cleaned but never published', () => fixture(async f => {
  const mixed = message(`说明\n${marker}`, { stopReason: 'toolUse', content: [{ type: 'text', text: `说明\n${marker}` }, { type: 'toolCall', id: 'call-1', name: 'read', arguments: {} }] })
  const clean = f.emit(mixed, 'm1')
  assert.ok(!textOf(clean).includes(marker)); assert.deepEqual(clean.content.map(block => block.type), ['text', 'toolCall'])
  await f.engine.drain()
  assert.equal(f.calls(), 0); assert.ok(!existsSync(f.journal.path)); assert.equal(f.list().entries.length, 0)
}))
state('same-body distinct entries each save while duplicate events do not', () => fixture(async f => {
  const input = message(`identical\n${marker}`)
  for (const id of ['e1', 'e2']) {
    const cleaned = f.emit(input, id, { settle: false })
    f.engine.end(input, f.view())
    f.engine.turn(turnEvent(id, cleaned), f.view())
    f.engine.settled(settledEvent(false), f.view()); f.engine.settled(settledEvent(false), f.view())
    await f.engine.drain()
    const resumed = new ReplyCapture(f.options); resumed.recover(f.view()); await resumed.drain()
  }
  assert.equal(f.calls(), 2)
  assert.deepEqual(f.writes().map(write => write.entryId), ['e1', 'e2'])
  assert.deepEqual(records(f).map(record => record.no), [1, 2])
  const writeMap = writesById(f, ['e1', 'e2'])
  for (const record of records(f)) {
    assertSavedWrite(writeMap.get(record.entryId), record)
    const raw = f.cli(['show', String(record.no), '--raw'])
    assert.equal(raw.status, 0, raw.stderr); assert.equal(raw.stdout, 'identical\n')
  }
}))
state('same-activity equal marked entries each save while duplicate events do not', () => fixture(async f => {
  const input = message(`identical\n${marker}`)
  f.engine.before(f.view())
  f.engine.start(input, f.view())
  const firstClean = f.engine.end(input, f.view())
  f.branch.push({ type: 'message', id: 'e1', parentId: null, message: firstClean })
  f.engine.turn(turnEvent('e1', firstClean), f.view())
  f.engine.turn(turnEvent('e1', firstClean), f.view())
  f.engine.start(input, f.view())
  const secondClean = f.engine.end(input, f.view())
  f.engine.turn(turnEvent('e1', firstClean), f.view())
  f.branch.push({ type: 'message', id: 'e2', parentId: 'e1', message: secondClean })
  f.engine.turn(turnEvent('e2', secondClean), f.view())
  f.engine.end(input, f.view())
  f.engine.turn(turnEvent('e2', secondClean), f.view())
  const before = records(f)
  assert.equal(before.length, 2)
  assert.ok(before.every(record => record.status === 'pending' && record.settledLeaf === undefined && record.no === undefined && record.attempt === undefined))
  assert.equal(f.calls(), 0); assert.equal(f.writes().length, 0); assert.equal(f.list().entries.length, 0)
  f.engine.settled(settledEvent(false), f.view())
  f.engine.settled(settledEvent(false), f.view())
  await f.engine.drain()
  assert.equal(f.calls(), 2)
  const writeMap = writesById(f, ['e1', 'e2'])
  const saved = records(f).filter(record => record.status === 'saved')
  assert.equal(saved.length, 2)
  assert.deepEqual(saved.map(record => record.no).sort(), [1, 2])
  assert.deepEqual(saved.map(record => record.title), ['identical', 'identical'])
  assert.deepEqual(saved.map(record => record.body), ['identical\n', 'identical\n'])
  for (const record of saved) {
    assertSavedWrite(writeMap.get(record.entryId), record)
    const raw = f.cli(['show', String(record.no), '--raw'])
    assert.equal(raw.status, 0, raw.stderr); assert.equal(raw.stdout, 'identical\n')
  }
  const resumed = new ReplyCapture(f.options); resumed.recover(f.view()); await resumed.drain()
  assert.equal(f.calls(), 2); assert.equal(f.writes().length, 2)
  f.emit(input, 'e3'); await f.engine.drain()
  assert.equal(f.calls(), 3)
  const last = records(f).find(record => record.entryId === 'e3')
  assert.equal(last.no, 3)
  assertSavedWrite(f.writes().find(write => write.entryId === 'e3'), last)
}))
state('non-text field change after binding denies eligibility while absent optional fields match persistence', () => fixture(async f => {
  const thinking = thinkingSignature => ({ type: 'thinking', thinking: 'hidden', thinkingSignature })
  const input = message('', { content: [thinking('sig-a'), { type: 'text', text: `answer\n${marker}` }] })
  const cleaned = f.emit(input, 'e1', { bind: false, settle: false })
  f.engine.turn(turnEvent('e1', cleaned), f.view())
  assert.equal(records(f)[0].status, 'pending')
  f.branch[0].message = { ...cleaned, content: [thinking('sig-b'), cleaned.content[1]] }
  f.engine.settled(settledEvent(false), f.view()); await f.engine.drain()
  assert.equal(f.calls(), 0); assert.equal(f.writes().length, 0)
  assert.equal(records(f)[0].status, 'pending'); assert.equal(records(f)[0].settledLeaf, undefined)
  assert.equal(f.list().entries.length, 0)
  const resumed = new ReplyCapture(f.options); resumed.recover(f.view()); await resumed.drain()
  assert.equal(f.calls(), 0); assert.equal(f.writes().length, 0)
}))
state('old pending records are not promoted by a later activity on the same branch', () => fixture(async f => {
  f.emit(message(`old pending\n${marker}`), 'e1', { aborted: true })
  assert.equal(records(f)[0].status, 'pending')
  f.emit(message(`new answer\n${marker}`), 'e2', { begin: true })
  await f.engine.drain()
  assert.equal(f.calls(), 1)
  const recs = records(f)
  const old = recs.find(record => record.entryId === 'e1'), fresh = recs.find(record => record.entryId === 'e2')
  assert.equal(old.status, 'pending'); assert.equal(old.no, undefined); assert.equal(old.attempt, undefined)
  assert.equal(fresh.status, 'saved'); assert.equal(fresh.no, 1)
  assert.equal(f.cli(['show', '1', '--raw']).stdout, 'new answer\n')
  const resumed = new ReplyCapture(f.options); resumed.recover(f.view()); await resumed.drain()
  assert.equal(f.calls(), 1)
}))
state('settled witness beyond the source cannot recover on a truncated branch', () => fixture(async f => {
  const originalAttempt = f.engine.attempt
  f.engine.attempt = () => {}
  f.emit(message(`first\n${marker}`), 'e1', { settle: false })
  f.emit(message('ordinary tail'), 'e2', { begin: false })
  assert.equal(records(f)[0].status, 'eligible')
  assert.equal(records(f)[0].settledLeaf, 'e2')
  f.engine.attempt = originalAttempt
  const truncated = { ...f.view(), branch: f.view().branch.filter(entry => entry.id === 'e1'), leaf: 'e1' }
  f.engine.recover(truncated); await f.engine.drain()
  assert.equal(f.calls(), 0)
  f.engine.recover(f.view()); await f.engine.drain()
  assert.equal(f.calls(), 1); assert.equal(records(f)[0].status, 'saved')
}))
state('successful and unconfirmed writers in one activity keep separate records without retry', () => fixture(async f => {
  const okBody = 'confirmed answer\n', unconfirmedBody = 'unconfirmed answer\n'
  let attempts = 0
  const engine = new ReplyCapture({ ...f.options, writer: async record => {
    attempts++
    const env = record.body === unconfirmedBody ? { ...cleanEnv, TEAM_REPLY_FAULT: 'fail:index-fsync' } : cleanEnv
    return f.invokeWriter(record, env)
  } })
  f.emit(message(okBody + marker), 'e1', { engine, settle: false })
  f.emit(message(unconfirmedBody + marker), 'e2', { engine, begin: false, settle: false })
  const before = records(f)
  assert.equal(before.length, 2)
  assert.ok(before.every(record => record.status === 'pending' && record.settledLeaf === undefined && record.no === undefined && record.attempt === undefined))
  assert.equal(attempts, 0); assert.equal(f.writes().length, 0); assert.equal(f.list().entries.length, 0)
  engine.settled(settledEvent(false), f.view()); await engine.drain()
  assert.equal(attempts, 2)
  const recs = records(f)
  assert.equal(recs.length, 2)
  const ok = recs.find(record => record.entryId === 'e1'), bad = recs.find(record => record.entryId === 'e2')
  assert.equal(ok.status, 'saved'); assert.ok(Number.isSafeInteger(ok.no) && ok.no > 0); assert.equal(ok.candidate_no, undefined)
  assert.equal(bad.status, 'unconfirmed'); assert.ok(Number.isSafeInteger(bad.candidate_no) && bad.candidate_no > 0); assert.equal(bad.no, undefined)
  assert.notEqual(ok.no, bad.candidate_no)
  assert.equal(ok.body, okBody); assert.equal(bad.body, unconfirmedBody)
  const writeMap = writesById(f, ['e1', 'e2'])
  assertSavedWrite(writeMap.get('e1'), ok)
  const badWrite = writeMap.get('e2')
  assert.equal(badWrite.title, bad.title); assert.equal(badWrite.body, bad.body)
  assert.equal(badWrite.result.status, 6)
  const badReceipt = JSON.parse(badWrite.result.stdout)
  assert.equal(badReceipt.outcome, 'unconfirmed'); assert.equal(badReceipt.candidate_no, bad.candidate_no)
  assert.equal(badReceipt.title, bad.title)
  assert.equal(f.list().entries.length, 2)
  assert.equal(f.cli(['show', String(ok.no), '--raw']).stdout, okBody)
  assert.equal(f.cli(['show', String(bad.candidate_no), '--raw']).stdout, unconfirmedBody)
  const resumed = new ReplyCapture({ ...f.options, journal: new CaptureJournal(f.identity), writer: async record => { attempts++; return f.options.writer(record) } })
  resumed.recover(f.view()); await resumed.drain()
  assert.equal(attempts, 2); assert.equal(f.writes().length, 2); assert.equal(f.list().entries.length, 2)
  assert.equal(records(f).find(record => record.entryId === 'e2').status, 'unconfirmed')
}))
state('successful save paired with an invalid writer receipt keeps both records separate without retry', () => fixture(async f => {
  const okBody = 'saved answer\n', badBody = 'invalid receipt answer\n'
  let attempts = 0
  const engine = new ReplyCapture({ ...f.options, writer: async record => {
    attempts++
    const result = await f.invokeWriter(record)
    if (record.body === badBody) { assert.equal(result.status, 0); result.stdout = 'not json' }
    return result
  } })
  f.emit(message(okBody + marker), 'e1', { engine, settle: false })
  f.emit(message(badBody + marker), 'e2', { engine, begin: false, settle: false })
  const before = records(f)
  assert.equal(before.length, 2)
  assert.ok(before.every(record => record.status === 'pending' && record.settledLeaf === undefined && record.no === undefined && record.attempt === undefined))
  assert.equal(attempts, 0); assert.equal(f.writes().length, 0); assert.equal(f.list().entries.length, 0)
  engine.settled(settledEvent(false), f.view()); await engine.drain()
  assert.equal(attempts, 2)
  const recs = records(f)
  assert.equal(recs.length, 2)
  const ok = recs.find(record => record.entryId === 'e1'), bad = recs.find(record => record.entryId === 'e2')
  assert.equal(ok.status, 'saved'); assert.ok(Number.isSafeInteger(ok.no) && ok.no > 0)
  assert.equal(bad.status, 'uncertain'); assert.equal(bad.no, undefined); assert.equal(bad.candidate_no, undefined)
  assert.equal(ok.body, okBody); assert.equal(bad.body, badBody)
  const entries = f.list().entries
  assert.equal(entries.length, 2)
  const otherNo = entries.map(row => row.no).find(no => no !== ok.no)
  assert.ok(Number.isSafeInteger(otherNo))
  const writeMap = writesById(f, ['e1', 'e2'])
  assertSavedWrite(writeMap.get('e1'), ok)
  const badWrite = writeMap.get('e2')
  assert.equal(badWrite.title, bad.title); assert.equal(badWrite.body, bad.body)
  assert.equal(badWrite.result.status, 0)
  const rawReceipt = JSON.parse(badWrite.result.stdout)
  assert.equal(rawReceipt.outcome, 'saved'); assert.equal(rawReceipt.no, otherNo); assert.equal(rawReceipt.title, bad.title)
  assert.equal(f.cli(['show', String(ok.no), '--raw']).stdout, okBody)
  assert.equal(f.cli(['show', String(otherNo), '--raw']).stdout, badBody)
  assert.ok(f.diagnostics.some(d => d.entryId === 'e2' && d.reason === 'missing-or-bad-receipt'))
  const resumed = new ReplyCapture({ ...f.options, journal: new CaptureJournal(f.identity), writer: async record => { attempts++; return f.options.writer(record) } })
  resumed.recover(f.view()); await resumed.drain()
  assert.equal(attempts, 2); assert.equal(f.writes().length, 2); assert.equal(f.list().entries.length, 2)
}))
state('source barrier survives saved beyond newest page', () => fixture(async f => {
  f.emit(message(`old\n${marker}`), 'old'); await f.engine.drain()
  for (let n = 0; n < 51; n++) {
    const post = f.cli(['post', '--from', 'manual', '--title', 'newer', '--stdin'], `newer ${n}`)
    assert.equal(post.status, 0, post.stderr)
  }
  const engine = new ReplyCapture(f.options); engine.recover(f.view()); await engine.drain()
  assert.equal(f.calls(), 1); assert.equal(records(f)[0].no, 1)
  const page = f.list(); assert.equal(page.entries.length, 50); assert.ok(page.entries.every(row => row.no > 1))
}))
state('new activity prevents recovery; session/branch witness cannot import', () => fixture(async f => {
  const originalAttempt = f.engine.attempt
  f.engine.attempt = () => {}
  f.emit(message(`eligible\n${marker}`), 'e1')
  assert.equal(records(f)[0].status, 'eligible')
  f.engine.attempt = originalAttempt
  f.engine.before(f.view()); f.engine.recover(f.view()); assert.equal(f.calls(), 0)
  f.engine.reset()
  const other = { ...f.view(), identity: { ...f.identity, sessionId: 'fork' } }
  f.engine.recover(other); assert.equal(f.calls(), 0)
  f.engine.recover({ ...f.view(), branch: [], leaf: null }); await f.engine.drain(); assert.equal(f.calls(), 0)
  f.engine.recover(f.view()); await f.engine.drain(); assert.equal(f.calls(), 1)
}))
state('CAS two engines recover one eligible source once', () => fixture(async f => {
  f.engine.attempt = () => {}
  f.emit(message(`eligible\n${marker}`), 'e1')
  const a = new ReplyCapture(f.options), b = new ReplyCapture(f.options)
  a.recover(f.view()); b.recover(f.view()); await Promise.all([a.drain(), b.drain()])
  assert.equal(f.calls(), 1); assert.equal(records(f)[0].status, 'saved')
}))
state('CAS stale discoveries cannot both attempt the same eligible source', () => fixture(async f => {
  f.engine.attempt = () => {}; f.emit(message(`eligible\n${marker}`), 'e1')
  const discovered = structuredClone(records(f)[0])
  const a = new ReplyCapture(f.options), b = new ReplyCapture(f.options)
  a.attempt(discovered, f.view()); b.attempt(discovered, f.view())
  await Promise.all([a.drain(), b.drain()])
  assert.equal(f.calls(), 1); assert.equal(records(f)[0].status, 'saved')
}))
state('two processes recover one eligible source with one real writer', () => fixture(async f => {
  f.engine.attempt = () => {}; f.emit(message(`eligible\n${marker}`), 'e1')
  writeFileSync(join(f.root, 'crash-identity.json'), JSON.stringify(f.identity))
  writeFileSync(join(f.root, 'crash-branch.json'), JSON.stringify(f.branch))
  const children = [1, 2].map(() => {
    const child = spawn(process.execPath, [fileURLToPath(import.meta.url), '--recover-child', f.root], { env: cleanEnv, stdio: ['pipe', 'pipe', 'pipe'] })
    let stdout = '', stderr = ''
    const ready = new Promise((resolve, reject) => {
      child.stdout.on('data', data => { stdout += data; if (stdout.includes('READY\n')) resolve() })
      child.on('error', reject); child.on('exit', () => { if (!stdout.includes('READY\n')) reject(new Error(`child died before ready: ${stderr}`)) })
    })
    child.stderr.on('data', data => { stderr += data })
    const closed = new Promise(resolve => child.on('close', code => resolve({ code, stderr })))
    return { child, ready, closed }
  })
  try {
    await Promise.all(children.map(c => c.ready))
    for (const c of children) c.child.stdin.end('go')
    for (const c of children) { const result = await c.closed; assert.equal(result.code, 0, result.stderr) }
    assert.equal(readFileSync(join(f.root, 'attempt.log'), 'utf8').trim().split('\n').length, 1)
    assert.equal(records(f)[0].status, 'saved'); assert.equal(f.list().entries.length, 1)
  } finally { for (const c of children) if (c.child.exitCode === null) c.child.kill('SIGKILL') }
}))
state('degraded identity and staging exception still return cleaned message', () => fixture(async f => {
  f.engine.before(f.view()); f.engine.start(message(''), f.view()); f.degrade()
  const clean = f.engine.end(message(`answer\n${marker}`), f.view())
  assert.equal(textOf(clean), 'answer\n'); assert.equal(f.calls(), 0); assert.ok(!existsSync(f.journal.path))
}))
state('staging disk failure never leaves marker or guesses binding', () => fixture(async f => {
  f.journal.transact = () => { throw Object.assign(new Error('disk full'), { code: 'ENOSPC' }) }
  const clean = f.emit(message(`answer\n${marker}`))
  await f.engine.drain(); assert.equal(textOf(clean), 'answer\n'); assert.equal(f.calls(), 0)
  assert.ok(f.diagnostics.some(d => d.reason === 'stage:ENOSPC'))
}))
state('symlink journal/lock/unsafe ancestor refused with normal cleanup', () => fixture(async f => {
  mkdirSync(f.journal.directory)
  writeFileSync(join(f.root, 'outside'), 'do not change')
  symlinkSync(join(f.root, 'outside'), `${f.journal.path}.lock`)
  const clean = f.emit(message(`answer\n${marker}`)); await f.engine.drain()
  assert.equal(textOf(clean), 'answer\n'); assert.equal(f.calls(), 0)
  assert.equal(readFileSync(join(f.root, 'outside'), 'utf8'), 'do not change')
}))
state('old owner callback cannot record result after generation replacement', () => fixture(async f => {
  let release
  const engine = new ReplyCapture({ ...f.options, writer: record => new Promise(resolve => { release = async () => resolve(await f.options.writer(record)) }) })
  engine.before(f.view()); const input = message(`answer\n${marker}`)
  engine.start(input, f.view()); const cleaned = engine.end(input, f.view())
  f.branch.push({ type: 'message', id: 'e1', message: cleaned }); engine.turn(turnEvent('e1', cleaned), f.view())
  engine.settled(settledEvent(false), f.view()); await Promise.resolve()
  assert.equal(records(f)[0].status, 'attempting'); f.revoke(); await release(); await engine.drain()
  assert.equal(records(f)[0].status, 'attempting'); assert.equal(f.calls(), 1)
}))

state('real writer busy 5 never retries', () => fixture(async f => {
  const directory = join(f.identity.state, 'key-replies'); mkdirSync(directory)
  const lock = openSync(join(directory, 'writer.lock'), C.O_RDWR | C.O_CREAT, 0o600)
  try {
    const acquired = spawnSync('flock', ['-x', '3'], { stdio: ['ignore', 'ignore', 'ignore', lock] }); assert.equal(acquired.status, 0)
    let actual
    const engine = new ReplyCapture({ ...f.options, writer: async record => { actual = await f.options.writer(record); return actual } })
    const input = message(`busy answer\n${marker}`)
    engine.before(f.view()); engine.start(input, f.view()); const clean = engine.end(input, f.view())
    f.branch.push({ type: 'message', id: 'e1', message: clean }); engine.turn(turnEvent('e1', clean), f.view())
    engine.settled(settledEvent(false), f.view()); await engine.drain()
    assert.equal(actual.status, 5); assert.equal(textOf(clean), 'busy answer\n')
    assert.equal(records(f)[0].status, 'not-written'); assert.equal(records(f)[0].reason, 'busy')
  } finally { closeSync(lock) }
  const resumed = new ReplyCapture(f.options); resumed.recover(f.view()); await resumed.drain()
  assert.equal(f.calls(), 1); assert.equal(f.list().entries.length, 0)
}))
state('real fail:index-fsync unconfirmed 6 candidate never relabelled or retried', () => fixture(async f => {
  let actual
  const engine = new ReplyCapture({ ...f.options, writer: async record => {
    actual = await f.invokeWriter(record, { ...cleanEnv, TEAM_REPLY_FAULT: 'fail:index-fsync' })
    return actual
  } })
  const input = message(`unconfirmed answer\n${marker}`)
  engine.before(f.view()); engine.start(input, f.view()); const clean = engine.end(input, f.view())
  f.branch.push({ type: 'message', id: 'e1', message: clean }); engine.turn(turnEvent('e1', clean), f.view())
  engine.settled(settledEvent(false), f.view()); await engine.drain()
  assert.equal(actual.status, 6); assert.equal(records(f)[0].status, 'unconfirmed')
  assert.equal(records(f)[0].candidate_no, 1); assert.equal(records(f)[0].no, undefined)
  const writes = f.writes(); assert.equal(writes.length, 1)
  assert.equal(writes[0].entryId, 'e1'); assert.equal(writes[0].result.status, 6)
  const receipt = JSON.parse(writes[0].result.stdout)
  assert.equal(receipt.outcome, 'unconfirmed'); assert.equal(receipt.candidate_no, records(f)[0].candidate_no)
  const resumed = new ReplyCapture(f.options); resumed.recover(f.view()); await resumed.drain()
  assert.equal(f.calls(), 0); assert.equal(f.writes().length, 1); assert.equal(f.list().entries.length, 1)
  assert.equal(f.cli(['show', '1', '--raw']).stdout, textOf(clean))
}))
for (const fault of ['missing', 'malformed', 'inconsistent', 'result-journal']) {
  state(`real committed writer ${fault} never retries`, () => fixture(async f => {
    const transact = f.journal.transact.bind(f.journal)
    if (fault === 'result-journal') f.journal.transact = (change, opts) => transact(snapshot => {
      const result = change(snapshot)
      if (Object.values(snapshot.sources).some(record => record.status === 'saved')) throw Object.assign(new Error('result disk failure'), { code: 'ENOSPC' })
      return result
    }, opts)
    const engine = new ReplyCapture({ ...f.options, writer: async record => {
      const result = await f.options.writer(record)
      assert.equal(result.status, 0)
      if (fault === 'missing') result.stdout = ''
      if (fault === 'malformed') result.stdout = 'not json'
      if (fault === 'inconsistent') { const receipt = JSON.parse(result.stdout); receipt.sha256 = '0'.repeat(64); result.stdout = JSON.stringify(receipt) }
      return result
    } })
    const input = message(`complete answer ${fault}\n${marker}`)
    engine.before(f.view()); engine.start(input, f.view()); const clean = engine.end(input, f.view())
    f.branch.push({ type: 'message', id: 'e1', message: clean }); engine.turn(turnEvent('e1', clean), f.view())
    engine.settled(settledEvent(false), f.view()); await engine.drain()
    assert.equal(records(f)[0].status, fault === 'result-journal' ? 'attempting' : 'uncertain')
    const resumed = new ReplyCapture({ ...f.options, journal: new CaptureJournal(f.identity) }); resumed.recover(f.view()); await resumed.drain()
    assert.equal(f.calls(), 1); assert.equal(f.list().entries.length, 1)
    assert.equal(f.cli(['show', '1', '--raw']).stdout, textOf(clean))
  }))
}
state('diagnostic sink failure still cleans terminal answer', () => fixture(async f => {
  const engine = new ReplyCapture({ ...f.options, diagnostic: () => { throw new Error('closed diagnostic sink') }, journal: { path: f.journal.path, transact: () => { throw new Error('disk unavailable') } } })
  engine.before(f.view()); engine.start(message(''), f.view())
  const clean = engine.end(message(`answer\n${marker}`), f.view()); assert.equal(textOf(clean), 'answer\n')
}))

function crashChild(point, root) {
  const identity = JSON.parse(readFileSync(join(root, 'crash-identity.json'), 'utf8'))
  const journal = new CaptureJournal(identity)
  const branch = []
  const view = () => ({ identity, branch, leaf: branch.at(-1)?.id ?? null, entry: id => branch.find(entry => entry.id === id) })
  const engine = new ReplyCapture({ identity, journal, current: () => true, verify: () => true,
    writer: record => runReplyWriter({ team, identity, env: cleanEnv }, record),
    owner: processIdentity(process.pid), diagnostic: d => console.error(d.reason) })
  const exitAt = boundary => { if (point === boundary) process.exit(74) }
  const transact = journal.transact.bind(journal)
  journal.transact = (change, opts) => {
    const result = transact(snapshot => {
      const result = change(snapshot)
      if (Object.values(snapshot.sources).some(r => r.status === 'eligible')) exitAt('during-eligible')
      if (Object.values(snapshot.sources).some(r => r.status === 'attempting')) exitAt('during-attempting')
      return result
    }, opts)
    const snapshot = JSON.parse(readFileSync(journal.path, 'utf8'))
    if (Object.values(snapshot.sources).some(r => r.status === 'attempting')) exitAt('after-attempting')
    return result
  }
  engine.before(view()); const input = message(`crash answer\n${marker}`); engine.start(input, view())
  exitAt('before-stage')
  const cleaned = engine.end(input, view()); exitAt('after-stage'); exitAt('before-append')
  branch.push({ type: 'message', id: 'crash-entry', message: cleaned })
  writeFileSync(join(root, 'crash-branch.json'), JSON.stringify(branch)); exitAt('after-append'); exitAt('before-binding')
  engine.turn(turnEvent('crash-entry', cleaned), view()); exitAt('after-binding')
  if (point === 'after-eligible') engine.attempt = () => process.exit(74)
  engine.settled(settledEvent(false), view())
  throw new Error(`crash boundary not reached: ${point}`)
}
for (const point of ['before-stage', 'after-stage', 'before-append', 'after-append', 'before-binding', 'after-binding', 'during-eligible', 'after-eligible', 'during-attempting', 'after-attempting']) {
  state(`external process death ${point}: only durable eligible can recover`, () => fixture(async f => {
    writeFileSync(join(f.root, 'crash-identity.json'), JSON.stringify(f.identity))
    const child = spawnSync(process.execPath, [fileURLToPath(import.meta.url), '--crash-child', point, f.root], { env: cleanEnv, encoding: 'utf8' })
    assert.equal(child.status, 74, child.stderr)
    if (existsSync(join(f.root, 'crash-branch.json'))) f.branch.push(...JSON.parse(readFileSync(join(f.root, 'crash-branch.json'), 'utf8')))
    const resumed = new ReplyCapture({ ...f.options, journal: new CaptureJournal(f.identity) })
    resumed.recover(f.view()); await resumed.drain()
    const allowed = ['after-eligible', 'during-attempting'].includes(point)
    assert.equal(f.calls(), allowed ? 1 : 0)
    if (allowed) assert.equal(records(f)[0].status, 'saved')
    if (point === 'after-attempting') assert.equal(records(f)[0].status, 'uncertain')
    resumed.recover(f.view()); await resumed.drain(); assert.equal(f.calls(), allowed ? 1 : 0)
  }))
}
for (const fault of ['kill:body-staged', 'kill:index-written', 'kill:index-durable', 'fail:index-write']) {
  state(`real writer interruption ${fault} remains uncertain/no automatic retry`, () => fixture(async f => {
    let calls = 0, actual
    const engine = new ReplyCapture({ ...f.options, writer: async record => {
      calls++; actual = await runReplyWriter({ team, identity: f.identity, env: { ...cleanEnv, TEAM_REPLY_FAULT: fault } }, record); return actual
    } })
    const input = message(`fault answer\n${marker}`)
    engine.before(f.view()); engine.start(input, f.view()); const clean = engine.end(input, f.view())
    f.branch.push({ type: 'message', id: 'e1', message: clean }); engine.turn(turnEvent('e1', clean), f.view())
    engine.settled(settledEvent(false), f.view()); await engine.drain()
    assert.notEqual(actual.status, 0); assert.equal(records(f)[0].status, 'uncertain'); assert.equal(textOf(clean), 'fault answer\n')
    const resumed = new ReplyCapture({ ...f.options, journal: new CaptureJournal(f.identity) }); resumed.recover(f.view()); await resumed.drain()
    assert.equal(calls, 1); assert.equal(f.calls(), 0)
  }))
}

// D232 · The criteria defend against real failures, not imagined attackers: no permission-mode policing.
// A file must be a plain non-symlink file this process owns; a directory must be a plain non-symlink on a
// canonical path. 664 files and 775 (even 777) directories are normal layouts and must work — the old
// mode/nlink rule is what disabled capture everywhere (P415, P418).
const ownershipTests = []
const ownership = (name, run) => ownershipTests.push({ name, run })
const ownershipTemp = () => realpathSync(mkdtempSync('/var/tmp/p418-owner.'))
/** Simulate "this file is not mine" without root: the rule compares st.uid with process.getuid(). */
const foreignUid = () => {
  const saved = process.getuid
  process.getuid = () => 0
  return () => { process.getuid = saved }
}
const refusal = (run, ...fragments) => {
  try { run() } catch (e) {
    assert.ok(e.message.startsWith('unsafe directory ancestry'), `expected an ancestry refusal, got: ${e.message}`)
    for (const fragment of fragments) assert.ok(e.message.includes(fragment), `${fragment} missing from: ${e.message}`)
    return e
  }
  return assert.fail('expected an ancestry refusal, the directory was accepted')
}
function ownershipProject(root) {
  const state = join(root, '.pi/team/state'), config = join(root, '.pi/team/config.sh'), session = join(root, 'session.jsonl')
  assert.equal(spawnSync('git', ['init', '-q', '-b', 'main', root]).status, 0)
  mkdirSync(state, { recursive: true })
  writeFileSync(config, "TEAM_PROJECT='p418'\n")
  writeFileSync(session, '')
  return { state, config, session }
}
/** The real entry point, in a real git project, with the fixture files' modes chosen by the caller. */
function register(root, files, modes) {
  for (const [key, mode] of Object.entries(modes)) chmodSync(files[key], mode)
  const context = { cwd: root, sessionId: 'p418', sessionFile: files.session }
  const env = { TEAM_STATE_DIR: files.state, TEAM_CONFIG_FILE: files.config, TEAM_PM_WINDOW: 'pm', TEAM_SESSION: 'p418' }
  const cwd = process.cwd()
  process.chdir(root)
  try { return { identity: resolvePMIdentity(context, env) } }
  catch (e) { return { error: e } }
  finally { process.chdir(cwd) }
}
ownership('0755 / 0775 / 0777 / 1777 directories are accepted: mode is not a judgement', () => {
  const root = ownershipTemp()
  try {
    for (const [name, mode] of [['plain', 0o755], ['own-group', 0o775], ['open', 0o777], ['sticky', 0o1777]]) {
      const dir = join(root, name)
      mkdirSync(dir); chmodSync(dir, mode)
      assert.equal(safeDirectory(dir), dir, `${name} (${mode.toString(8)}) must be accepted`)
    }
  } finally { rmSync(root, { recursive: true, force: true }) }
})
ownership('symlinked directory is refused by path', () => {
  const root = ownershipTemp()
  try {
    const real = join(root, 'real'), link = join(root, 'link')
    mkdirSync(real); symlinkSync(real, link)
    refusal(() => safeDirectory(link), link, 'is not a plain directory')
  } finally { rmSync(root, { recursive: true, force: true }) }
})
ownership('noncanonical directory path is refused', () => {
  const root = ownershipTemp()
  try {
    assert.throws(() => safeDirectory(`${root}/./nested`), e => e.message === 'noncanonical directory')
    assert.throws(() => safeDirectory('relative/dir'), e => e.message === 'noncanonical directory')
  } finally { rmSync(root, { recursive: true, force: true }) }
})
ownership('real git project: a 0775 root and 0775 state register (this machine layout)', () => {
  const root = ownershipTemp()
  try {
    const files = ownershipProject(root)
    chmodSync(root, 0o775); chmodSync(files.state, 0o775)
    const { error } = register(root, files, { session: 0o664, config: 0o664 })
    // Reaching the tmux fact proves the directory and file checks accepted; a refusal would stop earlier.
    assert.equal(error?.message, 'no actual tmux pane', `a 0775 layout must not be refused: ${error?.message ?? 'accepted'}`)
  } finally { rmSync(root, { recursive: true, force: true }) }
})
ownership('doctor reason names the refused directory and the rule, not an errno class', () => {
  const root = ownershipTemp()
  try {
    const files = ownershipProject(root), link = join(root, 'state-link')
    symlinkSync(files.state, link)
    const seen = inspectRuntime({ root, state: link, config: files.config, session: 'p418', window: 'pm', skill: resolve(here, '..') })
    assert.equal(seen.state, 'unknown')
    assert.ok(seen.reason.startsWith('not registered: unsafe directory ancestry: '), `unexpected reason: ${seen.reason}`)
    assert.ok(seen.reason.includes(link) && seen.reason.includes('is not a plain directory'), `the refused directory is missing: ${seen.reason}`)
  } finally { rmSync(root, { recursive: true, force: true }) }
})
ownership('664 session file and 664 config register (this machine layout)', () => {
  const root = ownershipTemp()
  try {
    const files = ownershipProject(root)
    const { error } = register(root, files, { session: 0o664, config: 0o664 })
    assert.equal(lstatSync(files.session).uid, process.getuid(), 'fixture premise: the session file belongs to this process')
    assert.equal(error?.message, 'no actual tmux pane', `a 664 session file must not be refused: ${error?.message ?? 'accepted'}`)
  } finally { rmSync(root, { recursive: true, force: true }) }
})
ownership('666 session file also registers: mode is not a judgement', () => {
  const root = ownershipTemp()
  try {
    const files = ownershipProject(root)
    const { error } = register(root, files, { session: 0o666, config: 0o664 })
    assert.equal(error?.message, 'no actual tmux pane', `mode bits must not refuse a file we own: ${error?.message ?? 'accepted'}`)
  } finally { rmSync(root, { recursive: true, force: true }) }
})
ownership('hardlinked session file (nlink 2) registers: link count is not a judgement', () => {
  const root = ownershipTemp()
  try {
    const files = ownershipProject(root)
    chmodSync(files.session, 0o664)
    linkSync(files.session, join(root, 'session-alias.jsonl'))
    assert.equal(lstatSync(files.session).nlink, 2, 'fixture premise: a hardlinked session file')
    const { error } = register(root, files, { config: 0o664 })
    assert.equal(error?.message, 'no actual tmux pane', `nlink alone must not refuse a file we own: ${error?.message ?? 'accepted'}`)
  } finally { rmSync(root, { recursive: true, force: true }) }
})
ownership('symlinked session file is refused, never followed', () => {
  const root = ownershipTemp()
  try {
    const files = ownershipProject(root)
    const target = join(root, 'real-session.jsonl')
    writeFileSync(target, ''); chmodSync(target, 0o664); rmSync(files.session); symlinkSync(target, files.session)
    const { error } = register(root, files, { config: 0o644 })
    assert.equal(error?.code, 'ELOOP', `a symlink must be refused without following it: ${error?.message ?? 'accepted'}`)
  } finally { rmSync(root, { recursive: true, force: true }) }
})
ownership('project config owned by another user is refused and names the file', () => {
  const root = ownershipTemp()
  try {
    const files = ownershipProject(root)
    const restore = foreignUid()
    try {
      const { error } = register(root, files, { session: 0o644, config: 0o664 })
      assert.ok(error && error.message.startsWith('unsafe regular file: ') && error.message.includes(files.config) &&
        error.message.includes('is not owned by this process'), `a foreign owner must be refused by path: ${error?.message ?? 'accepted'}`)
    } finally { restore() }
  } finally { rmSync(root, { recursive: true, force: true }) }
})
ownership('our own runtime.json: 664 is written (mode is not a judgement)', () => {
  const root = ownershipTemp()
  try {
    const files = ownershipProject(root)
    const directory = join(files.state, 'reply-capture'); mkdirSync(directory)
    const path = join(directory, 'runtime.json')
    writeFileSync(path, '{"owner":"us"}\n'); chmodSync(path, 0o664)
    updateRuntime({ state: files.state }, () => ({ reason: 'probe' }))
    assert.equal(readFileSync(path, 'utf8'), '{"reason":"probe"}\n', 'a 664 registry we own must be replaced, not refused')
  } finally { rmSync(root, { recursive: true, force: true }) }
})
ownership('a runtime lock owned by another user is refused and names the file', () => {
  const root = ownershipTemp()
  try {
    const files = ownershipProject(root)
    const directory = join(files.state, 'reply-capture'); mkdirSync(directory)
    const restore = foreignUid()
    let error
    try { updateRuntime({ state: files.state }, () => ({ reason: 'probe' })) } catch (e) { error = e }
    finally { restore() }
    assert.ok(error && error.message.includes('runtime.lock') && error.message.includes('is not owned by this process'),
      `the ownership check must cover our own write surface: ${error?.message ?? 'written'}`)
    assert.equal(existsSync(join(directory, 'runtime.json')), false, 'a refused transaction must not write the registry')
  } finally { rmSync(root, { recursive: true, force: true }) }
})
async function ownershipFlip() {
  const root = mkdtempSync('/var/tmp/p418-owner-flip.')
  try {
    const scripts = join(root, 'scripts'); mkdirSync(scripts)
    copyFileSync(resolve(here, '../scripts/replies.mjs'), join(scripts, 'replies.mjs'))
    const source = readFileSync(modulePath, 'utf8')
    const rule = "  const unsafe = !st.isFile() ? 'is not a regular file' : st.uid !== process.getuid() ? 'is not owned by this process' : ''"
    const owner = "st.uid !== process.getuid() ? 'is not owned by this process' : ''"
    assert.equal(source.split(rule).length, 2, 'flip: unique target for the file rule')
    assert.equal(source.split(owner).length, 2, 'flip: unique target for the owner clause')
    const arms = [
      ['mode-policing', rule,
        "  const unsafe = !st.isFile() || st.nlink !== 1 || (st.mode & 0o022) ? 'is not an exclusively owned regular file' : ''",
        '664 session file and 664 config register', ['symlinked session file is refused, never followed']],
      ['no-owner-check', owner, "''",
        'project config owned by another user is refused', ['664 session file and 664 config register (this machine layout)']],
    ]
    for (const [name, old, replacement, red, kept] of arms) {
      const target = join(scripts, 'reply-capture.mjs')
      writeFileSync(target, source.replace(old, replacement))
      const result = spawnSync(process.execPath, [fileURLToPath(import.meta.url), '--select', 'ownership'],
        { env: { ...cleanEnv, TEST_CAPTURE_MODULE: target }, encoding: 'utf8' })
      const lines = `${result.stdout}${result.stderr}`.split('\n')
      assert.equal(result.status, 1, `${name}: the mutated rule must fail the acceptance: ${lines.join(' | ')}`)
      const flipped = lines.find(line => line.startsWith('FAIL ') && line.includes(red))
      assert.ok(flipped, `${name}: named assertion must go red: ${red}`)
      for (const stay of kept) {
        assert.ok(lines.includes(`PASS ${stay}`), `${name}: the flip must not change the ${stay} verdict`)
        assert.ok(!lines.some(line => line.startsWith('FAIL ') && line.includes(stay)), `${name}: the flip changed the ${stay} verdict`)
      }
      console.log(`PASS flip ${name}: named assertion red (${flipped})`)
    }
  } finally { rmSync(root, { recursive: true, force: true }) }
}
async function shippedExample() {
  const file = process.env.TEST_EXAMPLE_FILE
  assert.ok(file, 'TEST_EXAMPLE_FILE must name the shipped marker example')
  const text = readFileSync(file, 'utf8')
  const parsed = parseReply(message(text))
  assert.equal(parsed.reason, 'candidate', `shipped marker example is not a publishable candidate (${parsed.reason})`)
  assert.equal(parsed.candidate, true)
  const control = /^\[\[team-reply(?::[^\]]*)?\]\]$/m.exec(text)
  assert.ok(control, 'shipped marker example must contain a final control line')
  assert.equal(parsed.body, text.slice(0, control.index), 'published body is the example minus only the control line')
  await fixture(async f => {
    const cleaned = f.emit(message(text))
    await f.engine.drain()
    assert.equal(f.calls(), 1, 'one real writer attempt')
    assert.deepEqual(records(f).map(r => r.status), ['saved'])
    const page = f.list()
    assert.equal(page.total_slots, 1, 'exactly one published reply')
    const raw = f.cli(['show', '1', '--raw'])
    assert.equal(raw.status, 0, raw.stderr)
    assert.deepEqual(Buffer.from(raw.stdout), Buffer.from(textOf(cleaned)))
    assert.deepEqual(Buffer.from(raw.stdout), Buffer.from(parsed.body))
    assert.equal(records(f)[0].title, parsed.title)
  })
  console.log('PASS shipped marker example: product parser candidate, one real writer save, raw body equals the answer minus the control line')
}

async function stateMutations() {
  const source = readFileSync(modulePath, 'utf8'), root = mkdtempSync('/var/tmp/p396-source-flips.')
  try {
    copyFileSync(resolve(here, '../scripts/replies.mjs'), join(root, 'replies.mjs'))
    const arms = [
      ['source-cas', "if (stored?.status !== 'eligible') return false", 'if (!stored) return false', 'CAS stale discoveries'],
      ['durable-attempt', "stored.status = 'attempting'", "stored.status = 'eligible'", 'external process death after-attempting'],
      ['current-branch', 'return (startLeaf === null || start >= 0) && at > start && end >= at && view.leaf === ids.at(-1)', 'return true', 'new activity prevents recovery'],
    ]
    for (const [name, old, replacement, named] of arms) {
      assert.equal(source.split(old).length, 2, `${name}: unique mutation target`)
      const target = join(root, 'reply-capture.mjs'); writeFileSync(target, source.replace(old, replacement))
      const result = spawnSync(process.execPath, [fileURLToPath(import.meta.url), '--select', 'state'], { env: { ...cleanEnv, TEST_CAPTURE_MODULE: target }, encoding: 'utf8' })
      const output = result.stdout + result.stderr
      if (process.env.TEAM_REPLY_EVIDENCE) { mkdirSync(process.env.TEAM_REPLY_EVIDENCE, { recursive: true }); writeFileSync(join(process.env.TEAM_REPLY_EVIDENCE, `source-flip-${name}.log`), output) }
      assert.equal(result.status, 1, `${name}: red`)
      assert(output.split('\n').some(line => line.startsWith('FAIL ') && line.includes(named)), `${name}: named red ${named}`)
      console.log(`PASS mutation ${name}: named assertion red (${named})`)
    }
    const target = join(root, 'reply-capture.mjs'); writeFileSync(target, source)
    const restored = spawnSync(process.execPath, [fileURLToPath(import.meta.url), '--select', 'state'], { env: { ...cleanEnv, TEST_CAPTURE_MODULE: target }, encoding: 'utf8' })
    assert.equal(restored.status, 0, restored.stdout + restored.stderr)
    console.log('PASS mutation restoration: source green')
  } finally { rmSync(root, { recursive: true, force: true }) }
}
async function recoverChild(root) {
  const identity = JSON.parse(readFileSync(join(root, 'crash-identity.json'), 'utf8'))
  const branch = JSON.parse(readFileSync(join(root, 'crash-branch.json'), 'utf8'))
  const view = { identity, branch, leaf: branch.at(-1)?.id ?? null, entry: id => branch.find(e => e.id === id) }
  console.log('READY')
  await new Promise(resolve => process.stdin.once('data', resolve))
  const engine = new ReplyCapture({ identity, current: () => true, verify: () => true, owner: processIdentity(process.pid), writer: record => {
    appendFileSync(join(root, 'attempt.log'), `${process.pid}\n`)
    return runReplyWriter({ team, identity, env: cleanEnv }, record)
  } })
  engine.recover(view); await engine.drain()
}
const args = process.argv.slice(2)
if (args[0] === '--recover-child') { await recoverChild(args[1]); process.exit(0) }
if (args[0] === '--crash-child') crashChild(args[1], args[2])
let groups = ['parser']
if (args.length && args[0] !== '--all') {
  if (args[0] !== '--select' || args.length !== 2) throw new Error('usage: reply-capture.mjs --all | --select parser,state,mutations,state-mutations,ownership  (or --select example with TEST_EXAMPLE_FILE)')
  groups = args[1].split(',')
} else if (args[0] === '--all') groups = ['parser', 'state', 'mutations', 'state-mutations', 'ownership']
if (groups.some(g => !['parser', 'state', 'mutations', 'state-mutations', 'ownership', 'example'].includes(g))) throw new Error('unknown test group')
let passed = 0, failed = 0
if (groups.includes('parser')) for (const { name, run } of tests) {
  try { await run(); passed++; console.log(`PASS ${name}`) }
  catch (e) { failed++; console.log(`FAIL ${name}: ${e.message}`) }
}
if (groups.includes('state')) for (const { name, run } of sourceTests) {
  try { await run(); passed++; console.log(`PASS ${name}`) }
  catch (e) { failed++; console.log(`FAIL ${name}: ${e.stack}`) }
}
if (groups.includes('mutations')) {
  try { await mutations(); passed += 8 }
  catch (e) { failed++; console.log(`FAIL mutations: ${e.stack}`) }
}
if (groups.includes('state-mutations')) {
  try { await stateMutations(); passed += 4 }
  catch (e) { failed++; console.log(`FAIL state mutations: ${e.stack}`) }
}
if (groups.includes('ownership')) {
  for (const { name, run } of ownershipTests) {
    try { await run(); passed++; console.log(`PASS ${name}`) }
    catch (e) { failed++; console.log(`FAIL ${name}: ${e.message}`) }
  }
  // The flip mutates the module under test, so it is meaningless again inside its own child run.
  if (!process.env.TEST_CAPTURE_MODULE) {
    try { await ownershipFlip(); passed++ }
    catch (e) { failed++; console.log(`FAIL ownership flip: ${e.stack}`) }
  }
}
if (groups.includes('example')) {
  try { await shippedExample(); passed += 1 }
  catch (e) { failed++; console.log(`FAIL example: ${e.stack}`) }
}
console.log(`reply-capture: passed=${passed} failed=${failed}`)
process.exitCode = failed ? 1 : 0
