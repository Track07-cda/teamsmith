/** Directed PM reply capture: lexical cleanup and source operations (not a reply store). */
import { TITLE_FORBIDDEN_RE, validateTitle, validateBody } from './replies.mjs'
import { closeSync, constants as C, fstatSync, fsyncSync, lstatSync, mkdirSync, openSync, readFileSync, realpathSync, renameSync, unlinkSync, writeFileSync } from 'node:fs'
import { spawn, spawnSync } from 'node:child_process'
import { createHash, randomUUID } from 'node:crypto'
import { basename, dirname, isAbsolute, join, resolve, sep } from 'node:path'
import { isDeepStrictEqual } from 'node:util'

function logicalLines(text) {
  const lines = []
  let start = 0
  while (start < text.length) {
    const lf = text.indexOf('\n', start)
    const end = lf < 0 ? text.length : lf + 1
    const textEnd = lf < 0 ? end : lf > start && text[lf - 1] === '\r' ? lf - 1 : lf
    lines.push({ start, end, text: text.slice(start, textEnd) })
    start = end
  }
  return lines
}

function fences(lines, length) {
  const ranges = []
  let open = null
  for (const line of lines) {
    if (open) {
      const close = /^ {0,3}(`+|~+)([ \t]*)$/.exec(line.text)
      if (close && close[1][0] === open.type && close[1].length >= open.length) {
        ranges.push([open.start, line.end])
        open = null
      }
    } else {
      const match = /^ {0,3}(`{3,}|~{3,})(.*)$/.exec(line.text)
      if (match && !(match[1][0] === '`' && match[2].includes('`'))) {
        open = { start: line.start, type: match[1][0], length: match[1].length }
      }
    }
  }
  if (open) ranges.push([open.start, length])
  return ranges
}

function inlineSpans(text, start, end) {
  // Physical runs are the closer index: backslashes inside a span never escape a closer.
  const runs = []
  const byLength = new Map()
  for (let pos = start; pos < end;) {
    if (text[pos] !== '`') { pos++; continue }
    const from = pos
    while (pos < end && text[pos] === '`') pos++
    let slashes = 0
    for (let p = from - 1; p >= start && text[p] === '\\'; p--) slashes++
    const index = runs.length
    runs.push({ start: from, end: pos, escaped: slashes % 2 })
    const length = pos - from
    if (!byLength.has(length)) byLength.set(length, [])
    byLength.get(length).push(index)
  }
  const ranges = []
  for (let i = 0; i < runs.length; i++) {
    const run = runs[i]
    // An odd escape consumes ONLY the first tick, leaving its unescaped suffix.
    const opener = run.start + run.escaped
    const length = run.end - opener
    if (!length) continue
    const closers = byLength.get(length) ?? []
    let lo = 0, hi = closers.length
    while (lo < hi) {
      const mid = (lo + hi) >>> 1
      if (closers[mid] <= i) lo = mid + 1
      else hi = mid
    }
    if (lo === closers.length) continue // Unmatched opener is literal, not protection to EOF.
    const next = closers[lo]
    ranges.push([opener, runs[next].end])
    i = next
  }
  return ranges
}

function protectedRanges(text, lines) {
  const fenced = fences(lines, text.length)
  const ranges = []
  let start = 0
  for (const fence of fenced) {
    ranges.push(...inlineSpans(text, start, fence[0]), fence)
    start = fence[1]
  }
  ranges.push(...inlineSpans(text, start, text.length))
  return ranges
}

function removeRanges(text, offset, ranges) {
  const parts = []
  let at = 0
  for (const [start, end] of ranges) {
    const lo = Math.max(0, start - offset), hi = Math.min(text.length, end - offset)
    if (lo >= hi) continue
    parts.push(text.slice(at, lo))
    at = hi
  }
  parts.push(text.slice(at))
  return parts.join('')
}

function derivedTitle(body) {
  for (const line of logicalLines(body)) {
    const view = line.text.trim().replace(/^§[0-9]+§[ \t]*/, '').trim()
    if (!view) continue
    const title = Array.from(view.replace(new RegExp(TITLE_FORBIDDEN_RE.source, 'g'), '')).slice(0, 160).join('')
    if (title.trim()) return title
  }
  return '关键回复'
}

/** No mutation outside exact original control ranges; character offsets are NOT UTF-8 byte offsets. */
const TAG_PREFIX = /^\u00a7\d+\u00a7\s*/
/** What a host may legitimately change about a reply we just produced: the leading tag it asked for,
 *  and trailing whitespace left behind by removing the control line. Nothing else is compared. */
const normalizeReplyText = text => String(text).replace(TAG_PREFIX, '').replace(/\s+$/, '')

export function parseReply(message) {
  const blocks = Array.isArray(message.content) ? message.content : []
  const original = blocks.filter(b => b.type === 'text').map(b => b.text).join('')
  const unchanged = { message, ranges: [], body: original, candidate: false, reason: 'unmarked' }
  if (message.role !== 'assistant') return unchanged
  const lines = logicalLines(original)
  const protectedCode = protectedRanges(original, lines)
  const controls = []
  for (const line of lines) {
    const match = /^\[\[team-reply(?::((?:(?!\]\]).)*))?\]\]$/.exec(line.text)
    if (!match || protectedCode.some(([lo, hi]) => lo < line.end && hi > line.start)) continue
    controls.push({ ...line, explicit: match[1] })
  }
  if (!controls.length) return unchanged
  const ranges = controls.map(line => [line.start, line.end])
  let offset = 0
  const content = blocks.map(block => {
    if (block.type !== 'text') return block
    const text = removeRanges(block.text, offset, ranges)
    offset += block.text.length
    return text === block.text ? block : { ...block, text }
  })
  const body = content.filter(b => b.type === 'text').map(b => b.text).join('')
  const result = { message: { ...message, content }, ranges, body, candidate: false, reason: '' }
  if (controls.length !== 1) return { ...result, reason: 'ambiguous' }
  const control = controls[0]
  if (!/^(?:[ \t]*\r?\n)*[ \t]*$/.test(original.slice(control.end))) return { ...result, reason: 'misplaced' }
  if (!/\S/.test(body)) return { ...result, reason: 'empty-body' }
  const title = control.explicit === undefined ? derivedTitle(body) : control.explicit
  try { validateTitle(title) } catch { return { ...result, title, reason: 'invalid-title' } }
  try {
    // Buffer.from replaces lone surrogates; reject rather than silently change those bytes.
    const bytes = Buffer.from(body, 'utf8')
    if (bytes.toString('utf8') !== body) throw new Error('invalid UTF-8 source')
    validateBody(bytes)
  } catch { return { ...result, title, reason: 'invalid-body' } }
  return { ...result, title, candidate: true, reason: 'candidate' }
}

const digest = value => createHash('sha256').update(value).digest('hex')
const tupleOf = identity => [identity.root, identity.state, identity.sessionId, identity.sessionFile]
export const sessionKey = identity => digest(JSON.stringify(tupleOf(identity)))
export const sourceKey = (identity, entryId) => digest(JSON.stringify([...tupleOf(identity), entryId]))
const sameIdentity = (a, b) => isDeepStrictEqual(tupleOf(a), tupleOf(b))
const statuses = new Set(['pending', 'eligible', 'attempting', 'saved', 'unconfirmed', 'not-written', 'uncertain'])

export function processIdentity(pid) {
  if (!Number.isSafeInteger(pid) || pid < 1) return {}
  try {
    const stat = readFileSync(`/proc/${pid}/stat`, 'utf8')
    const fields = stat.slice(stat.lastIndexOf(')') + 2).trim().split(/\s+/)
    return { pid, starttime: fields[19], ppid: Number(fields[1]), zombie: fields[0] === 'Z' }
  } catch (e) {
    if (e.code === 'ENOENT') return { dead: true }
    return {} // /proc inaccessible is unknown, never proof that an attempt did not run.
  }
}

/** Canonical, nonsymlink ancestry of plain directories. Mode bits are not a judgement (D232). */
export function safeDirectory(path, create = false) {
  if (!isAbsolute(path) || resolve(path) !== path) throw new Error('noncanonical directory')
  let at = sep
  for (const part of path.split(sep).filter(Boolean)) {
    at = join(at, part)
    let st
    try { st = lstatSync(at) } catch (e) {
      if (e.code !== 'ENOENT' || !create) throw e
      mkdirSync(at, { mode: 0o700 })
      st = lstatSync(at)
    }
    if (!st.isDirectory() || st.isSymbolicLink()) throw new Error(`unsafe directory ancestry: ${at} is not a plain directory`)
  }
  if (realpathSync(path) !== path) throw new Error('directory identity changed')
  return path
}

/** A plain file this process owns, opened without following a symlink; mode and link count are not a judgement (D232). */
function regular(path, flags, mode = 0o600) {
  const fd = openSync(path, flags | C.O_NOFOLLOW | C.O_NONBLOCK, mode)
  const st = fstatSync(fd)
  const unsafe = !st.isFile() ? 'is not a regular file' : st.uid !== process.getuid() ? 'is not owned by this process' : ''
  if (unsafe) {
    closeSync(fd)
    throw new Error(`unsafe regular file: ${path} ${unsafe}`)
  }
  return fd
}

/** Fixed flock + anchored snapshot transaction; the lock is never unlinked. */
export class CaptureJournal {
  constructor(identity) {
    this.identity = { ...identity }
    this.directory = join(identity.state, 'reply-capture')
    this.name = `${sessionKey(identity)}.json`
    this.path = join(this.directory, this.name)
    this.failed = false
  }

  validate(snapshot) {
    if (snapshot.version !== 1 || !isDeepStrictEqual(snapshot.tuple, tupleOf(this.identity)) ||
        !snapshot.intents || !snapshot.sources || typeof snapshot.intents !== 'object' || typeof snapshot.sources !== 'object') throw new Error('invalid capture journal')
    for (const [key, record] of Object.entries(snapshot.sources)) {
      if (!record || !statuses.has(record.status) || typeof record.entryId !== 'string' || !record.entryId ||
          key !== sourceKey(this.identity, record.entryId) || !isDeepStrictEqual(record.source, [...snapshot.tuple, record.entryId])) throw new Error('invalid source record')
      if (!successful(record.message) || record.body !== record.message.content.filter(b => b.type === 'text').map(b => b.text).join('')) throw new Error('inconsistent source content')
      validateTitle(record.title)
      validateBody(Buffer.from(record.body, 'utf8'))
      if (['eligible', 'attempting', 'saved', 'unconfirmed', 'not-written', 'uncertain'].includes(record.status) && !record.settledLeaf) throw new Error('missing settlement witness')
      if (['attempting', 'saved', 'unconfirmed', 'not-written', 'uncertain'].includes(record.status) && !record.attempt?.token) throw new Error('missing attempt evidence')
    }
    return snapshot
  }

  transact(change, { create = false } = {}) {
    if (this.failed) throw new Error('capture journal disabled after transaction failure')
    safeDirectory(this.identity.root)
    safeDirectory(this.identity.state, create)
    safeDirectory(this.directory, create)
    const directory = openSync(this.directory, C.O_RDONLY | C.O_DIRECTORY | C.O_NOFOLLOW)
    const dirStat = fstatSync(directory)
    const anchored = name => `/proc/self/fd/${directory}/${name}`
    let lock, temp
    try {
      lock = regular(anchored(`${this.name}.lock`), C.O_RDWR | (create ? C.O_CREAT : 0))
      const held = spawnSync('flock', ['-x', '3'], { stdio: ['ignore', 'ignore', 'ignore', lock] })
      if (held.error || held.status !== 0) throw new Error('capture flock unavailable')
      this.checkDirectory(dirStat)
      let snapshot
      try {
        const fd = regular(anchored(this.name), C.O_RDONLY)
        try { snapshot = this.validate(JSON.parse(readFileSync(fd, 'utf8'))) } finally { closeSync(fd) }
      } catch (e) {
        if (e.code !== 'ENOENT' || !create) throw e
        snapshot = { version: 1, tuple: tupleOf(this.identity), intents: {}, sources: {} }
      }
      const before = JSON.stringify(snapshot)
      const result = change(snapshot)
      this.validate(snapshot)
      if (JSON.stringify(snapshot) !== before) {
        temp = `.capture-${randomUUID()}`
        const fd = regular(anchored(temp), C.O_WRONLY | C.O_CREAT | C.O_EXCL)
        try { writeFileSync(fd, JSON.stringify(snapshot) + '\n'); fsyncSync(fd) } finally { closeSync(fd) }
        this.checkDirectory(dirStat)
        // Refuse substitution of the target, even when rename itself would safely replace it.
        try { const fd = regular(anchored(this.name), C.O_RDONLY); closeSync(fd) } catch (e) { if (e.code !== 'ENOENT') throw e }
        renameSync(anchored(temp), anchored(this.name))
        temp = null
        fsyncSync(directory)
        this.checkDirectory(dirStat)
      }
      return result
    } catch (e) {
      // A missing initial journal has no recovery work; other failures disable this runtime's journal.
      if (e.code !== 'ENOENT') this.failed = true
      throw e
    } finally {
      if (temp) unlinkSync(anchored(temp))
      if (lock !== undefined) closeSync(lock)
      closeSync(directory)
    }
  }

  checkDirectory(expected) {
    safeDirectory(this.identity.state)
    const actual = lstatSync(this.directory)
    if (!actual.isDirectory() || actual.dev !== expected.dev || actual.ino !== expected.ino) throw new Error('capture directory replaced')
  }
}

function branchWitness(view, startLeaf, source, settledLeaf = view.leaf) {
  const ids = view.branch.map(entry => entry.id)
  const start = startLeaf === null ? -1 : ids.indexOf(startLeaf)
  const at = ids.indexOf(source), end = ids.indexOf(settledLeaf)
  return (startLeaf === null || start >= 0) && at > start && end >= at && view.leaf === ids.at(-1)
}
/** A turn event may bind only the entry actually appended after the branch position recorded before this message. */
function appendedAfter(view, beforeLeaf, entryId) {
  const ids = view.branch.map(entry => entry.id)
  const before = beforeLeaf === null ? -1 : ids.indexOf(beforeLeaf)
  const at = ids.indexOf(entryId)
  return (beforeLeaf === null || before >= 0) && at > before
}
const successful = m => m?.role === 'assistant' && m.stopReason === 'stop' && Array.isArray(m.content) && !m.content.some(b => b.type === 'toolCall')

/** The real command, argv-only. No shell interpolation, fake receipt, or second writer. */
export function runReplyWriter({ team, identity, env }, record) {
  return new Promise(resolveResult => {
    let child
    try {
      child = spawn('bash', [team, '--root', identity.root, 'reply', 'post', '--from', 'pm', '--title', record.title, '--stdin'], {
        cwd: identity.root,
        env: { ...env, TEAM_ROOT: identity.root, TEAM_MAIN_ROOT: identity.root, TEAM_STATE_DIR: identity.state, TEAM_CONFIG_FILE: identity.config },
        stdio: ['pipe', 'pipe', 'pipe'],
      })
    } catch (e) { resolveResult({ error: e.code, started: false }); return }
    let stdout = '', pipeError = false, startError
    child.stdout.setEncoding('utf8')
    child.stdout.on('data', data => { stdout += data })
    child.stderr.resume() // Writer diagnostics can include a title; capture reports only source/status/evidence.
    child.stdin.on('error', () => { pipeError = true })
    child.on('error', e => { startError = e.code })
    child.on('close', (status, signal) => resolveResult({ status, signal, stdout, pipeError, error: startError, started: child.pid !== undefined }))
    child.stdin.end(record.body, 'utf8')
  })
}

function writerOutcome(result, record) {
  const number = n => Number.isSafeInteger(n) && n > 0
  if (result.error === 'ENOENT' && result.started === false) return { status: 'not-written', reason: 'not-started' }
  if (result.signal || result.error || result.pipeError) return { status: 'uncertain', reason: 'process-outcome' }
  if ([2, 5].includes(result.status)) return { status: 'not-written', reason: result.status === 5 ? 'busy' : 'input' }
  let receipt
  try { receipt = JSON.parse(result.stdout) } catch { return { status: 'uncertain', reason: 'missing-or-bad-receipt' } }
  const bytes = Buffer.from(record.body)
  if (receipt.from !== 'pm' || receipt.title !== record.title || receipt.bytes !== bytes.length || receipt.sha256 !== digest(bytes) ||
      typeof receipt.at !== 'string' || !/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d+)?Z$/.test(receipt.at)) return { status: 'uncertain', reason: 'inconsistent-receipt' }
  if (result.status === 0 && receipt.outcome === 'saved' && number(receipt.no) && receipt.candidate_no === undefined) return { status: 'saved', no: receipt.no }
  if (result.status === 6 && receipt.outcome === 'unconfirmed' && number(receipt.candidate_no) && receipt.no === undefined) return { status: 'unconfirmed', candidate_no: receipt.candidate_no }
  return { status: 'uncertain', reason: 'inconsistent-outcome' }
}

/**
 * Another extension may rewrite the finalized message after ours returns -- magic-context, for one,
 * removes the leading `§N§` tag it asked for. Compare the reply text with that tag normalized away,
 * because the entry id already names the message; requiring byte equality bound nothing and dropped
 * every reply on a machine that runs a second message_end transform.
 */
function sameReplyMessage(a, b) {
  if (!a || !b || a.role !== b.role || !Array.isArray(a.content) || !Array.isArray(b.content)) return false
  if (a.content.length !== b.content.length) return false
  return a.content.every((item, i) => {
    const other = b.content[i]
    if (!item || !other || item.type !== other.type) return false
    if (item.type !== 'text') return samePersistedBlock(item, other)
    return normalizeReplyText(item.text) === normalizeReplyText(other.text)
  })
}
// Pi persists messages as JSON, so an explicit optional `undefined` property disappears from the
// journal and transcript copy. Compare non-text blocks in that persisted form so an unchanged
// block still matches after settlement, while any present field change remains a mismatch.
function samePersistedBlock(a, b) {
  try { return isDeepStrictEqual(JSON.parse(JSON.stringify(a)), JSON.parse(JSON.stringify(b))) }
  catch { return false } // A nonserializable value cannot be a persisted transcript block.
}

/** Pi event state, deliberately independent of the host. Only view.entry/branch of the actual current session bind a source. */
export class ReplyCapture {
  constructor({ identity, journal = new CaptureJournal(identity), current, verify, writer, owner, diagnostic }) {
    Object.assign(this, { identity, journal, current, verify, writer, owner, diagnostic })
    this.activity = null
    this.running = new Set()
  }
  memoryHost(view) { return this.current() && sameIdentity(this.identity, view.identity) }
  // Re-proving identity costs a git/tmux/getconf round trip; doing it on every event made a transient
  // shell failure look like a refused host, which dropped the reply. Prove once per turn and reuse it.
  eligibleHost(view) {
    if (!this.memoryHost(view)) return false
    const a = this.activity
    if (a && typeof a.verified === 'boolean') return a.verified
    let ok = false
    try { ok = !!this.verify() } catch { ok = false }
    if (a) a.verified = ok
    return ok
  }
  report(reason, entryId = '') {
    try { this.diagnostic({ reason, entryId, path: this.journal.path }) }
    catch { /* An unavailable diagnostic sink must not block final message cleanup. */ }
  }
  before(view) {
    this.activity = this.memoryHost(view) ? { id: randomUUID(), startLeaf: view.leaf, ordinal: 0, latest: null, bound: [] } : null
  }
  start(message, view) {
    if (message.role !== 'assistant' || !this.activity) return
    if (!this.memoryHost(view)) { this.activity = null; return }
    const a = this.activity
    a.latest = { ordinal: ++a.ordinal, ended: false }
  }
  end(message, view) {
    if (!this.current()) return message
    // This transform must finish even when identity, staging, locking, or disk writes fail.
    const parsed = parseReply(message)
    if (message.role !== 'assistant') return message
    const a = this.activity, latest = a?.latest
    if (!latest || latest.ended) return parsed.message
    latest.ended = true
    latest.message = parsed.message
    latest.beforeLeaf = view.leaf
    if (!parsed.candidate || !successful(parsed.message)) return parsed.message
    try {
      if (!this.eligibleHost(view)) return parsed.message
      const intent = `${a.id}:${latest.ordinal}`
      this.journal.transact(snapshot => {
        snapshot.intents[intent] = { status: 'unbound', activity: a.id, ordinal: latest.ordinal, startLeaf: a.startLeaf, title: parsed.title, body: parsed.body, message: parsed.message }
      }, { create: true })
      latest.intent = intent
    } catch (e) { this.report(`stage:${e.code ?? e.name}`) }
    return parsed.message
  }
  turn(event, view) {
    const a = this.activity, latest = a?.latest
    if (!latest?.intent || latest.entryId) return
    const id = event?.messageEntryId
    // A duplicate notification for an already bound source must not consume a newer staged intent.
    if (id && a.bound.some(entry => entry.entryId === id)) return
    // A refused host used to drop the pending intent without a word; the only symptom was a reply page
    // that never grew. Name it, with the same diagnostic sink that records a mismatched binding.
    if (!this.eligibleHost(view)) { this.report('ineligible-at-turn'); return }
    const entry = id ? view.entry(id) : undefined
    const valid = typeof id === 'string' && id.length > 0 && entry?.type === 'message' && entry.id === id &&
      successful(event.message) && successful(entry.message) && event.outcome === 'completed' &&
      Array.isArray(event.toolResults) && event.toolResults.length === 0 &&
      Array.isArray(event.toolResultEntryIds) && event.toolResultEntryIds.length === 0 &&
      sameReplyMessage(event.message, latest.message) && sameReplyMessage(entry.message, latest.message) &&
      appendedAfter(view, latest.beforeLeaf, id) && branchWitness(view, a.startLeaf, id)
    if (!valid) {
      latest.intent = null // A bad binding cannot be repaired by another event or current-leaf inference.
      this.report('binding-mismatch', id ?? '')
      return
    }
    try {
      const key = sourceKey(this.identity, id)
      const bound = this.journal.transact(snapshot => {
        const intent = snapshot.intents[latest.intent]
        if (!intent || intent.status !== 'unbound' || intent.activity !== a.id || intent.ordinal !== latest.ordinal ||
            !isDeepStrictEqual(intent.startLeaf, a.startLeaf) || snapshot.sources[key]) return false
        snapshot.sources[key] = { ...intent, status: 'pending', entryId: id, source: [...tupleOf(this.identity), id] }
        delete snapshot.intents[latest.intent]
        return true
      })
      if (bound) {
        a.bound.push({ ordinal: latest.ordinal, entryId: id })
        latest.entryId = id
      }
    } catch (e) { latest.intent = null; this.report(`binding:${e.code ?? e.name}`, id ?? '') }
  }
  settled(event, view) {
    const a = this.activity
    this.activity = null
    const settled = event?.aborted === false
    if (a && settled && a.bound.length && this.eligibleHost(view)) {
      try {
        this.journal.transact(snapshot => {
          for (const bound of a.bound) {
            const record = snapshot.sources[sourceKey(this.identity, bound.entryId)]
            const actual = view.entry(bound.entryId)?.message
            if (record?.status !== 'pending' || record.activity !== a.id || record.ordinal !== bound.ordinal ||
                !isDeepStrictEqual(record.startLeaf, a.startLeaf) ||
                !isDeepStrictEqual(record.source, [...tupleOf(this.identity), bound.entryId]) ||
                !successful(record.message) || !successful(actual) || !sameReplyMessage(actual, record.message) ||
                !branchWitness(view, record.startLeaf, bound.entryId)) continue
            record.status = 'eligible'
            record.settledLeaf = view.leaf
          }
        })
      } catch (e) {
        for (const bound of a.bound) this.report(`eligibility:${e.code ?? e.name}`, bound.entryId)
        return
      }
    }
    if (settled) this.recover(view)
  }
  reset() { this.activity = null }
  recover(view) {
    if (this.activity) { this.report('recover-skip:busy'); return }
    if (!this.eligibleHost(view)) { this.report('recover-skip:ineligible'); return }
    let records
    try {
      records = this.journal.transact(snapshot => {
        for (const record of Object.values(snapshot.sources)) {
          if (record.status !== 'attempting') continue
          const life = processIdentity(record.attempt.pid)
          if (life.dead || life.zombie || (life.starttime && life.starttime !== record.attempt.starttime)) {
            record.status = 'uncertain'
            record.reason = 'attempt-owner-exited'
          }
        }
        const all = Object.values(snapshot.sources)
        const keep = all.filter(record => record.status === 'eligible' &&
          branchWitness(view, record.startLeaf, record.entryId, record.settledLeaf) &&
          sameReplyMessage(view.entry(record.entryId)?.message, record.message))
        for (const record of all) {
          if (record.status !== 'eligible' || keep.includes(record)) continue
          const why = !branchWitness(view, record.startLeaf, record.entryId, record.settledLeaf) ? 'not-on-branch'
            : 'text-differs'
          this.report(`recover-skipped:${why}`, record.entryId)
        }
        return keep
      })
    } catch (e) {
      if (e.code !== 'ENOENT') this.report(`recovery:${e.code ?? e.name}`)
      return // Missing journal is not a reason to reconstruct entries from history.
    }
    for (const record of records) this.attempt(record, view)
  }
  attempt(record, view) {
    if (this.activity || !this.eligibleHost(view)) {
      this.report(this.activity ? 'attempt-busy' : 'attempt-ineligible', record.entryId)
      return
    }
    const token = randomUUID()
    const key = sourceKey(this.identity, record.entryId)
    try {
      const acquired = this.journal.transact(snapshot => {
        const stored = snapshot.sources[key]
        if (stored?.status !== 'eligible') return false
        stored.status = 'attempting'
        stored.attempt = { token, ...this.owner, at: new Date().toISOString() }
        return true
      })
      if (!acquired) { this.report('attempt-cas-lost', record.entryId); return }
      if (!this.eligibleHost(view)) { this.report('attempt-ineligible', record.entryId); return }
    } catch (e) { this.report(`attempting:${e.code ?? e.name}`, record.entryId); return }
    // Durable CAS above is the barrier, including a crash right before this invocation.
    const work = Promise.resolve().then(() => {
      if (this.activity || !this.eligibleHost(view)) return { started: false, error: 'STALE_OWNER' }
      return this.writer(record)
    }).then(result => {
      if (!this.current()) return // A stale callback cannot replace a newer generation's evidence.
      const outcome = writerOutcome(result, record)
      try {
        this.journal.transact(snapshot => {
          const stored = snapshot.sources[key]
          if (stored?.status !== 'attempting' || stored.attempt.token !== token) return
          Object.assign(stored, outcome)
        })
        if (outcome.status !== 'saved') this.report(outcome.reason ?? outcome.status, record.entryId)
      } catch (e) { this.report(`result:${e.code ?? e.name}`, record.entryId) }
    }).catch(e => this.report(`writer:${e.code ?? e.name}`, record.entryId)).finally(() => this.running.delete(work))
    this.running.add(work)
  }
  async drain() { await Promise.all([...this.running]) }
}

function command(bin, args, cwd) {
  const result = spawnSync(bin, args, { cwd, encoding: 'utf8' })
  if (result.error || result.status !== 0) throw new Error(`${basename(bin)} evidence unavailable`)
  return result.stdout.trim()
}
export function readRegular(path) {
  safeDirectory(dirname(path))
  const fd = regular(path, C.O_RDONLY)
  try { return readFileSync(fd, 'utf8') } finally { closeSync(fd) }
}
export function ancestor(older, younger) {
  const seen = new Set()
  while (younger > 0 && !seen.has(younger)) {
    if (older === younger) return true
    seen.add(younger)
    younger = processIdentity(younger).ppid
  }
  return false
}
export function proofPid(path, pid, root) {
  try {
    const raw = readRegular(path).trim()
    if (!/^\d+$/.test(raw) || !ancestor(Number(raw), pid)) return false
    const owner = processIdentity(Number(raw))
    if (!owner.starttime || owner.zombie || realpathSync(`/proc/${raw}/cwd`) !== root) return false
    const btime = /^btime (\d+)$/m.exec(readFileSync('/proc/stat', 'utf8'))?.[1]
    const ticks = Number(command('getconf', ['CLK_TCK']))
    const started = (Number(btime) + Number(owner.starttime) / ticks) * 1000
    return lstatSync(path).mtimeMs >= Math.floor(started / 1000) * 1000
  } catch (e) {
    if (['ENOENT', 'ELOOP', 'ENOTDIR'].includes(e.code)) return false // A vanished/replaced proof is not evidence.
    throw e
  }
}
export function tmuxEvidence(socket, pane) {
  const fields = command('tmux', ['-S', socket, 'display-message', '-p', '-t', pane,
    '#{socket_path}\t#{pid}\t#{pane_id}\t#{pane_pid}\t#{session_name}\t#{window_name}\t#{pane_current_path}']).split('\t')
  if (fields.length !== 7) throw new Error('incomplete tmux evidence')
  return { socket: realpathSync(fields[0]), serverPid: Number(fields[1]), pane: fields[2], panePid: Number(fields[3]), session: fields[4], window: fields[5], cwd: realpathSync(fields[6]) }
}

/** Session path proof. Missing parents are accepted only when the first-registration caller explicitly
 * passes allowMissingSessionDirectory; every other caller keeps the strict existing-directory rule. */
function sessionFileFor(context, allowMissingSessionDirectory) {
  if (!context.sessionId || !context.sessionFile || !isAbsolute(context.sessionFile)) throw new Error('no persistent session identity')
  const directory = dirname(context.sessionFile)
  if (allowMissingSessionDirectory) {
    // Reuse safeDirectory on the nearest existing ancestor; a symlink or non-directory at any
    // existing component still fails that shared rule, and nothing is created.
    let existing = directory
    for (;;) {
      try { safeDirectory(existing); break } catch (e) {
        if (e.code !== 'ENOENT') throw e
        const parent = dirname(existing)
        if (parent === existing) throw e
        existing = parent
      }
    }
  } else {
    safeDirectory(directory)
  }
  const sessionFile = join(directory, basename(context.sessionFile))
  if (sessionFile !== context.sessionFile) throw new Error('noncanonical session path')
  try { const fd = regular(sessionFile, C.O_RDONLY); closeSync(fd) } catch (e) {
    if (e.code !== 'ENOENT') throw e // Pi may name its persistent file before the first append.
  }
  return sessionFile
}

/** Only a directed builtin PM with current local process/pane/launch evidence can own capture. */
export function resolvePMIdentity(context, env = process.env, { allowMissingSessionDirectory = false } = {}) {
  const cwd = realpathSync(context.cwd), actualCwd = realpathSync(process.cwd())
  if (cwd !== actualCwd) throw new Error('context/process cwd mismatch')
  const root = realpathSync(command('git', ['-C', cwd, 'rev-parse', '--show-toplevel']))
  const common = realpathSync(command('git', ['-C', cwd, 'rev-parse', '--path-format=absolute', '--git-common-dir']))
  if (cwd !== root || dirname(common) !== root) throw new Error('not the main checkout')
  safeDirectory(root)
  for (const key of ['TEAM_ROOT', 'TEAM_MAIN_ROOT']) if (env[key] && realpathSync(env[key]) !== root) throw new Error('inherited root mismatch')
  if (!env.TEAM_STATE_DIR || !env.TEAM_CONFIG_FILE || !env.TEAM_PM_WINDOW || !env.TEAM_SESSION) throw new Error('missing directed PM launch environment')
  const state = safeDirectory(env.TEAM_STATE_DIR), config = resolve(env.TEAM_CONFIG_FILE)
  if (config !== env.TEAM_CONFIG_FILE || realpathSync(config) !== config) throw new Error('noncanonical PM config')
  readRegular(config) // The path, type and owner remain capture boundaries; its contents do not.
  const sessionFile = sessionFileFor(context, allowMissingSessionDirectory)
  const [socketPath, serverPid] = (env.TMUX ?? '').split(',')
  if (!socketPath || !env.TMUX_PANE) throw new Error('no actual tmux pane')
  const tmux = tmuxEvidence(realpathSync(socketPath), env.TMUX_PANE)
  const life = processIdentity(process.pid)
  if (!life.starttime || life.zombie || tmux.serverPid !== Number(serverPid) || tmux.session !== env.TEAM_SESSION ||
      tmux.window !== env.TEAM_PM_WINDOW || tmux.cwd !== root || !ancestor(tmux.panePid, process.pid)) throw new Error('foreign tmux/process identity')
  let proof = proofPid(join(state, 'pm.pid.spawn'), process.pid, root) ? 'spawn' : ''
  if (!proof && proofPid(join(state, 'pm.pid'), process.pid, root) && /^(argv|spawn)$/.test(readRegular(join(state, 'pm.pid.proof')).trim())) proof = 'final'
  if (!proof) throw new Error('no current PM launch proof')
  return { root, state, config, sessionId: context.sessionId, sessionFile, pid: process.pid, starttime: life.starttime, cwd, tmux }
}

/** Registry is process evidence, not a second source index. Fixed lock and atomic replacement match journal discipline. */
export function updateRuntime(identity, change) {
  const directory = join(safeDirectory(identity.state), 'reply-capture')
  safeDirectory(directory, true)
  const dir = openSync(directory, C.O_RDONLY | C.O_DIRECTORY | C.O_NOFOLLOW), expected = fstatSync(dir)
  const at = name => `/proc/self/fd/${dir}/${name}`
  let lock, temp
  try {
    lock = regular(at('runtime.lock'), C.O_RDWR | C.O_CREAT)
    const held = spawnSync('flock', ['-x', '3'], { stdio: ['ignore', 'ignore', 'ignore', lock] })
    if (held.error || held.status !== 0) throw new Error('runtime flock unavailable')
    let current = null
    try { const fd = regular(at('runtime.json'), C.O_RDONLY); try { current = JSON.parse(readFileSync(fd, 'utf8')) } finally { closeSync(fd) } }
    catch (e) { if (e.code !== 'ENOENT') throw e }
    const next = change(current)
    if (next === undefined) return
    temp = `.runtime-${randomUUID()}`
    const fd = regular(at(temp), C.O_WRONLY | C.O_CREAT | C.O_EXCL)
    try { writeFileSync(fd, JSON.stringify(next) + '\n'); fsyncSync(fd) } finally { closeSync(fd) }
    safeDirectory(directory)
    const actual = lstatSync(directory)
    if (actual.dev !== expected.dev || actual.ino !== expected.ino) throw new Error('runtime directory replaced')
    try { const fd = regular(at('runtime.json'), C.O_RDONLY); closeSync(fd) } catch (e) { if (e.code !== 'ENOENT') throw e }
    renameSync(at(temp), at('runtime.json')); temp = null; fsyncSync(dir)
  } finally {
    if (temp) unlinkSync(at(temp))
    if (lock !== undefined) closeSync(lock)
    closeSync(dir)
  }
}

export const captureSourceFiles = ['extension/team-reply.ts', 'scripts/reply-capture.mjs', 'scripts/replies.mjs']
export const captureFingerprint = hashes => digest(JSON.stringify(captureSourceFiles.map(file => [file, hashes[file]])))
export function captureDiskFingerprint(skill) {
  const hashes = Object.fromEntries(captureSourceFiles.map(file => [file, digest(readFileSync(join(skill, file)))]))
  return captureFingerprint(hashes)
}
export function inspectRuntime({ root, state, config, session, window, skill }) {
  let disk
  try { disk = captureDiskFingerprint(skill) } catch (e) { return { state: 'unknown', reason: `disk:${e.code ?? e.name}` } }
  // A refused ancestry is the reason registration never happened, so name the directory and the rule.
  try { safeDirectory(root); safeDirectory(state) } catch (e) {
    if (e.code !== 'ENOENT') return { disk, state: 'unknown', reason: `not registered: ${e.message}` }
  }
  let runtime
  try { runtime = JSON.parse(readRegular(join(state, 'reply-capture/runtime.json'))) }
  catch (e) { return { disk, state: 'unknown', reason: `registration:${e.code ?? e.name}` } }
  const base = { disk, loaded: runtime.fingerprint, generation: runtime.generation, extension: runtime.extension, sessionId: runtime.sessionId }
  try {
    if (runtime.root !== realpathSync(root) || runtime.state !== realpathSync(state) || runtime.config !== realpathSync(config)) throw new Error('identity/config changed')
    readRegular(config) // Keep the doctor's symlink and ownership checks without comparing configuration contents.
    const life = processIdentity(runtime.pid)
    if (life.dead || life.zombie || !life.starttime || life.starttime !== runtime.starttime || realpathSync(`/proc/${runtime.pid}/cwd`) !== runtime.cwd) throw new Error('dead/reused/foreign process')
    const actual = tmuxEvidence(runtime.tmux.socket, runtime.tmux.pane)
    if (!isDeepStrictEqual(actual, runtime.tmux) || actual.session !== session || actual.window !== window || !ancestor(actual.panePid, runtime.pid)) throw new Error('pane/session changed')
    if (runtime.status !== 'ready') return { ...base, state: 'degraded', reason: runtime.reason ?? runtime.status }
    if (runtime.fingerprint !== disk) return { ...base, state: 'stale', reason: 'disk differs from loaded source' }
    return { ...base, state: 'ready', reason: 'live PM registered actual loaded source' }
  } catch (e) { return { ...base, state: 'stale', reason: e.message } }
}
