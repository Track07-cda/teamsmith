// The panel's only data path.
//
// Three subprocesses families, none of them blocking the event loop:
//   * one `team __panel-data --block <name>` child per block — the bash readers
//     (`team_pm_state`, `team_pending_*`, the queue directory, `team_git_cols`,
//     `team_session_tokens_est`, the capacity log) split so a broken or slow source takes only its
//     own block down. Each child has its own timeout; a block that fails, dies or overruns renders
//     as `—` and never delays the rest of the frame.
//   * the tick (`team watch --once`) — owned by the run, one async child per due tick.
//
// The renderer reads a snapshot of an in-memory cache; nothing on the render path waits for a
// child. `monitor.mjs` is spawned by the activity block, not here: it stays the data layer, its
// `--json` contract untouched, and the panel consumes its result as a value inside the same
// object.
//
// The cadence is the design's performance contract: the fast blocks rebuild every tick, the
// expensive ones (the report scan, the per-agent git reads) carry a longer TTL, so idle cost stays
// off the input path.

import { spawn } from 'node:child_process'
import { appendFileSync, existsSync, readFileSync, writeFileSync } from 'node:fs'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'
import { sanitizeDeep } from './sanitize.js'
import type { ActivityBlock, BoardBlock, DetailSource, PanelBlocks, PanelData } from './types.js'

/**
 * M40 — the panel's identity is its own root (`--root`, else cwd), never an inherited `TEAM_*`.
 *
 * The panel is a long-running process that spawns the CLI in many forms; every one of them is given
 * `--root` explicitly and runs with `cwd = root`, so an inherited identity can only ever *contradict*
 * the panel's own. It must not reach a child: the CLI derives the child's identity from its directory
 * and would then see a conflict (two real incidents on 2026-09-19: a pulse started from another
 * project's shell rendered the wrong board). Children therefore get a copy of the environment with
 * the identity locators removed.
 */
export const IDENTITY_ENV_VARS = [
  'TEAM_ROOT',
  'TEAM_MAIN_ROOT',
  'TEAM_PROJECT',
  'TEAM_SESSION',
  'TEAM_SESSION_FROM',
  'TEAM_CONFIG_FILE',
] as const


function panelConfigArgs(configFile?: string): string[] {
  return configFile ? ['--config', configFile] : []
}

export function cleanIdentityEnv(env: NodeJS.ProcessEnv = process.env): NodeJS.ProcessEnv {
  const out: NodeJS.ProcessEnv = { ...env }
  for (const name of IDENTITY_ENV_VARS) delete out[name]
  // `TEAM_IDENTITY_*` are the CLI's per-process decision inputs (lock + inherited snapshot); they
  // must never reach a child, or the child would judge its own identity from the parent's conflicts.
  for (const name of Object.keys(out)) if (name.startsWith('TEAM_IDENTITY')) delete out[name]
  return out
}

/** The blocks the bash data command serves, one child each. */
export const BLOCK_NAMES = [
  'frame',
  'pm',
  'pending',
  'outbox',
  'capacity',
  'agents',
  'recent',
  'activity',
  // pulse-console B3: the console-only readers (the machine exits never render them).
  'board',
  'changes',
  'specs',
  'decisions',
  'outbox_list',
  'inbox',
  'patrol',
  'health',
  // P18/B3: the detail view's on-demand reader. It is in the block set but **never wanted** unless
  // `opts.detailId` is set, so a parked console spawns no `detail` child (design §8).
  'detail',
  // P22/B2: the project-settings view's on-demand reader (`team config list --json`). Same rule:
  // never wanted unless the view is open.
  'settings',
  // pulse-key-replies: the three console-only reply readers over the bounded helper. The summary is
  // the one scheduled everywhere (the overview renders it); the list is wanted only on page 5 and
  // the body only while the reply viewer is open (`opts.replyBefore` / `opts.replyNo`), so a parked
  // console spawns no list/body child at all.
  'reply_summary',
  'reply_list',
  'reply_body',
] as const
export type BlockName = (typeof BLOCK_NAMES)[number]

/**
 * The blocks the **machine exits** (`--print` / `--json`) assemble: the original eight plus the
 * four the overview renders (progress, changes, specs, decisions). The page-2/3-only readers
 * (`outbox_list`, `inbox`, `patrol`, `health`) are console-only: `--print`/`--json` never render
 * them, so they are not spawned there — `--json`'s cost and keys stay exactly as before, and a
 * `doctor` run never sits on a machine exit's path.
 */
export const MACHINE_BLOCKS = [
  'frame',
  'pm',
  'pending',
  'outbox',
  'capacity',
  'agents',
  'recent',
  'activity',
  'board',
  'changes',
  'specs',
  'decisions',
] as const satisfies readonly BlockName[]

export interface DataOptions {
  boardLabels?: boolean
  root: string
  /** Verified config source selected by the parent `team` process; passed explicitly to CLI children. */
  configFile?: string
  /** Explicit path to the teamsmith CLI; resolved from panel.js's own location when omitted. */
  teamCli?: string
  activity: boolean
  events: number
  timeoutMs?: number
  /** Which blocks to assemble; default = every block (the console's set, minus `detail`). */
  blocks?: readonly BlockName[]
  /** The detail view's entry id; while set, `detail` joins the wanted set (null/absent = parked). */
  detailId?: string | null
  /**
   * The read-only preview source the open detail view addresses (change:
   * panel-preview-and-compose). Absent/`entry` keeps the original entry-id discovery; the other
   * three become an explicit `--source` on the reader's argv.
   */
  detailSource?: DetailSource | null
  /** True while the project-settings view is open; only then does `settings` join the wanted set. */
  settingsOpen?: boolean
  /** The detail file to serve with `--file` (must be one of the discovered paths). */
  detailFile?: string | null
  /** True while page 5's list is the surface in view (the demand flag, beside the cursor). */
  replyListOpen?: boolean
  /** Page 5's list cursor (`--before <no>`); null/absent = the newest page. */
  replyBefore?: number | null
  /** The open reply viewer's number (`--no <no>`); null/absent = the viewer is closed. */
  replyNo?: number | null
}

export interface DataResult {
  ok: boolean
  data?: PanelData
  activity?: ActivityBlock[]
  /** The console-only readers (`board`, `changes`, …), keyed by block name. */
  blocks?: PanelBlocks
  /** Blocks whose source failed, timed out or is unreadable in this snapshot (rendered as `—`). */
  degraded?: BlockName[]
  /**
   * P331: the paste's temp root — the `temp_root` the **capacity** block puts in its payload. It is
   * kept out of `data.capacity` on purpose: that block degrades to `—` while the project has no
   * `capacity.log` (a fresh `team init` project, and the log is history written by patrol ticks),
   * and the paste still needs the root there. Nothing renders it; no other block's payload is kept.
   */
  tempRoot?: string
  /** Why each degraded block is degraded (diagnostics; never rendered as data). */
  errors?: Partial<Record<BlockName, string>>
  boardLabelRefresh?: 'pending' | 'failed'
  error?: string
}

interface BlockSpec {
  /** How long a cached value stays fresh; the panel's tick rebuilds the expired ones. */
  ttlMs: number
  timeoutMs: number
  extraArgs?: (opts: DataOptions) => string[]
}

const BLOCK_SPECS: Record<BlockName, BlockSpec> = {
  // The banner and the queue — the console's "is there work" surface. The three actions invalidate
  // the cache explicitly (`refreshNow`), so the TTL only has to feel live, not be 3s.
  // The banner (project/interval/standby/clock): the cheapest block (~0.04s, one `date`) and the one
  // a human watches for the effect of an action. A TTL below the shortest cadence means every
  // cadence re-assembles it, so an outside change to the banner shows up within one cadence.
  frame: { ttlMs: 500, timeoutMs: 10000 },
  pm: { ttlMs: 9000, timeoutMs: 10000 },
  pending: { ttlMs: 15000, timeoutMs: 10000 },
  outbox: { ttlMs: 9000, timeoutMs: 10000 },
  capacity: { ttlMs: 9000, timeoutMs: 10000 },
  agents: { ttlMs: 15000, timeoutMs: 15000 },
  recent: { ttlMs: 9000, timeoutMs: 10000 },
  // The activity column is the design's 3s live view (the one block that must keep the cadence);
  // everything else trades freshness for the <1%-of-one-core red line. Measured on the reference
  // checkout: rebuilding every block on the 3s cadence put the pane process at ~1.2%, one Ink
  // `rerender` per cadence alone cost ~20ms, and the expensive readers (the report scan, the
  // per-agent git reads, `doctor`) each burn 0.2-0.5s of child CPU per rebuild.
  activity: {
    ttlMs: 3000,
    timeoutMs: 15000,
    extraArgs: (opts) => (opts.activity ? [] : ['--no-activity']),
  },
  // Console-only readers: the board parses every row of BOARD.md (73 rows on the reference
  // checkout), the patrol log grows every 15 minutes, and the OpenSpec-CLI blocks plus `doctor` are
  // the heaviest of all — they are far apart on purpose.
  board: { ttlMs: 15000, timeoutMs: 10000, extraArgs: (opts) => opts.boardLabels ? ['--with-labels'] : [] },
  changes: { ttlMs: 180000, timeoutMs: 20000 },
  specs: { ttlMs: 180000, timeoutMs: 20000 },
  decisions: { ttlMs: 60000, timeoutMs: 10000 },
  outbox_list: { ttlMs: 9000, timeoutMs: 10000 },
  inbox: { ttlMs: 60000, timeoutMs: 10000 },
  patrol: { ttlMs: 15000, timeoutMs: 10000 },
  health: { ttlMs: 600000, timeoutMs: 30000 },
  // The detail reader rides the open view: the App forces it on open and on a tab switch, so its TTL
  // only covers a stale refresh while the view stays open. The `--id`/`--source`/`--file` arguments
  // come from the live options; all are cleared when the view closes. The `entry` source stays
  // implicit so an existing caller's argv is byte-identical.
  detail: {
    ttlMs: 15000,
    timeoutMs: 10000,
    extraArgs: (opts) => {
      if (!opts.detailId) return []
      const args = ['--id', String(opts.detailId)]
      if (opts.detailSource && opts.detailSource !== 'entry') args.push('--source', opts.detailSource)
      if (opts.detailFile) args.push('--file', String(opts.detailFile))
      return args
    },
  },
  // The project-settings reader rides the open view exactly like `detail` (P22/B2).
  settings: { ttlMs: 15000, timeoutMs: 10000 },
  // Key replies (pulse-key-replies). The summary refreshes on the background cadence; the list is
  // a demand read whose TTL only covers a re-render (its request key changes with the cursor and
  // clears the cached value); the body is requested once per open number and only while the viewer
  // is up. Budgets (design §4): summary 16 KiB / list 512 KiB / body 1 MiB of child stdout — the
  // output cap below is the 32 MiB frame-wide backstop, the readers' own caps are the real bound.
  reply_summary: { ttlMs: 15000, timeoutMs: 10000 },
  reply_list: {
    ttlMs: 15000,
    timeoutMs: 10000,
    extraArgs: (opts) => (opts.replyBefore ? ['--before', String(opts.replyBefore)] : []),
  },
  reply_body: {
    ttlMs: 15000,
    timeoutMs: 10000,
    extraArgs: (opts) => (opts.replyNo ? ['--no', String(opts.replyNo)] : []),
  },
}



/**
 * Find `scripts/team` relative to the bundle. `panel.js` lives at `<skill>/scripts/panel/panel.js`;
 * running from source (`src/main.tsx`) is one directory deeper. `.js` and `.ts` sources share this.
 */
export function findTeamCli(here: string): string | null {
  for (const rel of ['../team', '../../team', '../../../team']) {
    const cand = resolve(join(here, rel))
    if (existsSync(cand)) return cand
  }
  return null
}

export function panelDirOf(importMetaUrl: string): string {
  return dirname(fileURLToPath(importMetaUrl))
}

interface BlockOutcome {
  ok: boolean
  value?: unknown
  error?: string
  /** P331: the `temp_root` a non-zero `capacity` exit nevertheless printed (see `DataResult.tempRoot`). */
  tempRoot?: string
}

/** The `temp_root` in the JSON a child printed before exiting non-zero, or undefined. */
function tempRootOf(raw: string): string | undefined {
  const text = raw.trim()
  if (!text) return undefined
  try {
    const root = (JSON.parse(text) as { temp_root?: unknown } | null)?.temp_root
    return typeof root === 'string' && root ? root : undefined
  } catch {
    return undefined
  }
}

/** One block, one child, one timeout. Never throws and never blocks the loop. */
function runBlock(
  spec: BlockSpec,
  name: BlockName,
  opts: DataOptions,
  cli: string,
  children?: Set<ReturnType<typeof spawn>>,
  onChild?: (child: ReturnType<typeof spawn>) => void,
): Promise<BlockOutcome> {
  const timeoutMs = opts.timeoutMs ?? spec.timeoutMs
  const extra = spec.extraArgs ? spec.extraArgs(opts) : []
  const args = [cli, '--root', opts.root, ...panelConfigArgs(opts.configFile), '__panel-data', '--block', name, '--events', String(opts.events), ...extra]
  return new Promise((resolve) => {
    let child: ReturnType<typeof spawn>
    try {
      child = spawn('bash', args, { cwd: opts.root, env: cleanIdentityEnv(), stdio: ['ignore', 'pipe', 'pipe'] })
      children?.add(child)
      onChild?.(child)
    } catch (e) {
      resolve({ ok: false, error: (e as Error).message })
      return
    }
    let out = ''
    let err = ''
    let settled = false
    const done = (outcome: BlockOutcome): void => {
      if (settled) return
      settled = true
      clearTimeout(timer)
      children?.delete(child)
      resolve(outcome)
    }
    const timer = setTimeout(() => {
      try {
        child.kill('SIGKILL')
      } catch {
        /* already gone */
      }
      done({ ok: false, error: `timed out after ${timeoutMs}ms` })
    }, timeoutMs)
    if (name === 'board' && opts.boardLabels) child.stdout?.setEncoding('utf8')
    child.stdout?.on('data', (d: Buffer | string) => {
      out += String(d)
      if (out.length > 32 * 1024 * 1024) {
        try {
          child.kill('SIGKILL')
        } catch {
          /* already gone */
        }
        done({ ok: false, error: 'block output exceeded 32MB' })
      }
    })
    child.stderr?.on('data', (d: Buffer) => {
      err += String(d)
    })
    child.on('error', (e) => done({ ok: false, error: e.message }))
    child.on('close', (code) => {
      if (settled) return
      const tail = err.trim().split('\n').filter(Boolean).slice(-2).join(' · ')
      if (code !== 0) {
        // P331: the capacity block prints its JSON and exits 1 while the project has no
        // `capacity.log` yet. The paste's temp root rides that payload and is not a capacity
        // figure, so it survives the failure — one string, and only from this block. `ok: false`
        // keeps the block itself degraded in the frame and in `--json`.
        done({
          ok: false,
          error: `rc=${code ?? '?'}${tail ? `: ${tail}` : ''}`,
          tempRoot: name === 'capacity' ? tempRootOf(out) : undefined,
        })
        return
      }
      const raw = out.trim()
      if (!raw) {
        done({ ok: false, error: 'no output' })
        return
      }
      try {
        done({ ok: true, value: sanitizeDeep(JSON.parse(raw)) })
      } catch (e) {
        done({ ok: false, error: `invalid JSON: ${(e as Error).message}` })
      }
    })
  })
}

/** Write one block's value into the panel object it owns. */
function applyBlock(data: PanelData, name: BlockName, value: unknown): void {
  const v = (value ?? {}) as Record<string, unknown>
  switch (name) {
    case 'frame': {
      if (typeof v.project === 'string') data.project = v.project
      if (typeof v.timestamp === 'string') data.timestamp = v.timestamp
      if (typeof v.interval === 'number') data.interval = v.interval
      if (v.standby && typeof v.standby === 'object') data.standby = v.standby as PanelData['standby']
      if (typeof v.activity_source === 'string') data.activity_source = v.activity_source
      return
    }
    case 'pm':
      data.pm = v as unknown as PanelData['pm']
      return
    case 'pending':
      data.pending = v as unknown as PanelData['pending']
      return
    case 'outbox':
      data.outbox = v as unknown as PanelData['outbox']
      return
    case 'capacity':
      data.capacity = v as unknown as PanelData['capacity']
      return
    case 'agents':
      data.agents = Array.isArray(v) ? (v as PanelData['agents']) : []
      return
    case 'recent':
      data.recent = Array.isArray(v) ? (v as string[]) : []
      return
    case 'activity':
      return // merged separately (it is the data layer's blocks, not a panel field)
  }
}

/**
 * `elapsed` / `idle` / the event count come from the data layer's block for the same agent. They
 * are JSON-only fields: the table never shows the uptime token (the requirement pins that), but
 * `team monitor --json` keeps them.
 */
export function mergeActivity(panel: PanelData, activity: ActivityBlock[]): void {
  const byName = new Map(activity.map((b) => [String(b?.name ?? ''), b]))
  for (const a of panel.agents ?? []) {
    const b = byName.get(String(a.name))
    if (!b) continue
    if (typeof b.elapsed === 'string') a.elapsed = b.elapsed
    if (typeof b.idle === 'string') a.idle = b.idle
    if (typeof b.count === 'number') a.events = b.count
  }
}

interface BlockState {
  value?: unknown
  /** Epoch ms of the last successful build (0 = never). */
  at: number
  error?: string
  /** The request key the cached value was built for (`reply_list` cursor / `reply_body` number). */
  key?: string
  /** P331: the temp root a degraded capacity build printed (see `DataResult.tempRoot`). */
  tempRoot?: string
}

const PANEL_BLOCK_NAMES: readonly BlockName[] = [
  'board',
  'changes',
  'specs',
  'decisions',
  'outbox_list',
  'inbox',
  'patrol',
  'health',
  'detail',
  'settings',
  'reply_summary',
  'reply_list',
  'reply_body',
]

function isPanelBlock(name: BlockName): boolean {
  return PANEL_BLOCK_NAMES.includes(name)
}

function emptyPanel(): PanelData {
  return { project: '', timestamp: '', interval: 0 }
}

export interface PanelCache {
  /** The current frame data. Pure: reads memory, never spawns anything. */
  snapshot(): DataResult
  /** Rebuild the expired blocks (or all of them with `force`), in parallel. */
  refresh(refreshOpts?: { force?: boolean; only?: readonly BlockName[] }): Promise<DataResult>
  /** Drop the pre-write board sample, drain its in-flight read, then read the board again. */
  refreshBoardAfterWrite(): Promise<DataResult>
  /** Kill anything still in flight (process exit, tests). */
  dispose(): void
}

export function createPanelCache(opts: DataOptions): PanelCache {
  const cli = opts.teamCli || findTeamCli(panelDirOf(import.meta.url))
  /**
   * The wanted set is read live: the `detail` and `settings` blocks join it only while their views
   * are open, so the idle cost of a parked console is exactly what it was before those views
   * existed (design §8).
   */
  const wantedSet = (): readonly BlockName[] => {
    if (opts.blocks) return opts.blocks
    const live = new Set<BlockName>()
    if (opts.detailId) live.add('detail')
    if (opts.settingsOpen) live.add('settings')
    if (opts.replyListOpen) live.add('reply_list')
    if (opts.replyNo) live.add('reply_body')
    const demand = new Set<BlockName>(['detail', 'settings', 'reply_list', 'reply_body'])
    return BLOCK_NAMES.filter((name) => (demand.has(name) ? live.has(name) : true))
  }

  /**
   * The **request key** of one block (`reply_list` = its cursor, `reply_body` = its number).
   * Changing it clears the cached value and the error, cancels the child still in flight and makes
   * any late response for the old key a no-op: a late page or body must never replace the selection
   * the user is looking at (design §4).
   */
  const requestKey = (name: BlockName): string => {
    switch (name) {
      case 'reply_list':
        return `open:${opts.replyListOpen ? 1 : 0}:before:${opts.replyBefore ?? 'newest'}`
      case 'reply_body':
        return `no:${opts.replyNo ?? 'none'}`
      default:
        return ''
    }
  }
  const blockChildren: Partial<Record<BlockName, ReturnType<typeof spawn>>> = {}
  const state: Record<string, BlockState> = {}
  for (const name of BLOCK_NAMES) state[name] = { at: 0 }
  const inFlight: Partial<Record<BlockName, Promise<void>>> = {}
  let boardAfterWrite = false
  const children = new Set<ReturnType<typeof spawn>>()

  function snapshot(): DataResult {
    if (!cli) {
      return { ok: false, error: 'panel: cannot locate the teamsmith CLI next to the bundle (scripts/team)' }
    }
    const data = emptyPanel()
    const blocks: PanelBlocks = {}
    const degraded: BlockName[] = []
    const errors: Partial<Record<BlockName, string>> = {}
    let activity: ActivityBlock[] = []
    for (const name of BLOCK_NAMES) {
      if (!wantedSet().includes(name)) continue
      const s = state[name]
      const fresh = s.at > 0 && !s.error
      if (!fresh) {
        degraded.push(name)
        if (s.error) errors[name] = s.error
        continue
      }
      if (name === 'activity') {
        activity = Array.isArray(s.value) ? (s.value as ActivityBlock[]) : []
        continue
      }
      if (isPanelBlock(name)) {
        ;(blocks as Record<string, unknown>)[name] = s.value
        continue
      }
      applyBlock(data, name, s.value)
    }
    mergeActivity(data, activity)
    // The paste's temp root: the live capacity block while it is fresh, else the string a degraded
    // capacity payload carried (fresh project: no capacity.log). A capacity block that is merely
    // not built yet leaves it undefined, and the paste writes nothing — never a guessed root.
    const tempRoot = (data.capacity as PanelData['capacity'] | undefined)?.temp_root ?? state.capacity?.tempRoot
    return { ok: true, data, activity, blocks, degraded, errors, ...(tempRoot ? { tempRoot } : {}),
      ...(boardAfterWrite ? { boardLabelRefresh: state.board.error ? 'failed' : 'pending' } : {}) }
  }

  function build(name: BlockName, key: string): Promise<void> {
    const s = state[name]
    return runBlock(BLOCK_SPECS[name], name, opts, cli as string, children, (child) => {
      blockChildren[name] = child
    }).then((outcome) => {
      if (requestKey(name) !== key || s !== state[name]) return // a response for a superseded read is dropped
      if (name === 'board' && boardAfterWrite) {
        const labels = (outcome.value as BoardBlock | undefined)?.labels
        if (!outcome.ok || !labels || labels.unavailable) {
          s.error = outcome.error || 'board label refresh failed'
          s.at = Date.now() // leave subsequent attempts to the normal board cadence or a manual refresh
          return
        }
        boardAfterWrite = false
      }
      if (outcome.ok) {
        s.value = outcome.value
        s.at = Date.now()
        s.error = undefined
        s.tempRoot = undefined
      } else {
        // A block that failed is not dressed in last week's number: it renders `—` until the
        // next successful build (the design's stale-data trade-off, made explicit).
        s.error = outcome.error || 'failed'
        // P331: the one fact that outlives the failure is the paste's temp root (capacity only).
        s.tempRoot = outcome.tempRoot
      }
    })
  }

  async function refresh(refreshOpts: { force?: boolean; only?: readonly BlockName[] } = {}): Promise<DataResult> {
    if (!cli) return snapshot()
    const only = refreshOpts.only ? new Set(refreshOpts.only) : null
    const wanted = wantedSet()
    const now = Date.now()
    for (const name of BLOCK_NAMES) {
      if (!wanted.includes(name)) continue
      if (only && !only.has(name)) continue
      const s = state[name]
      const key = requestKey(name)
      if (key !== s.key) {
        // The request key changed (page 5's cursor, the viewer's number): the cached value belongs
        // to the old key, the child that is still running does too — kill it, drop the cache and
        // rebuild against the new selection.
        const old = blockChildren[name]
        if (old) {
          try {
            old.kill('SIGKILL')
          } catch {
            /* already gone */
          }
          delete blockChildren[name]
        }
        s.key = key
        s.value = undefined
        s.at = 0
        s.error = undefined
      }
      const due = refreshOpts.force || s.at === 0 || now - s.at >= BLOCK_SPECS[name].ttlMs
      if (!due) continue
      if (inFlight[name]) continue
      inFlight[name] = build(name, key).finally(() => {
        delete inFlight[name]
        delete blockChildren[name]
      })
    }
    // Already-running builds count as this refresh's work: the caller wants a settled snapshot.
    await Promise.all(BLOCK_NAMES.filter((name) => (!only || only.has(name)) && inFlight[name]).map((name) => inFlight[name]))
    return snapshot()
  }

  return {
    snapshot,
    refresh,
    async refreshBoardAfterWrite(): Promise<DataResult> {
      boardAfterWrite = true
      state.board = { at: 0, key: state.board.key }
      await inFlight.board
      return refresh({ force: true, only: ['board'] })
    },
    dispose(): void {
      for (const child of children) {
        try {
          child.kill('SIGKILL')
        } catch {
          /* already gone */
        }
      }
      children.clear()
    },
  }
}

/**
 * One complete assembly: every block, in parallel, with each block's own timeout. This is the
 * one-shot path (`--print` / `--json` / the first TUI frame) and the entry the fixtures drive.
 */
export async function loadPanelData(opts: DataOptions): Promise<DataResult> {
  const cli = opts.teamCli || findTeamCli(panelDirOf(import.meta.url))
  if (!cli) {
    return { ok: false, error: 'panel: cannot locate the teamsmith CLI next to the bundle (scripts/team)' }
  }
  const cache = createPanelCache({ ...opts, teamCli: cli })
  const res = await cache.refresh({ force: true })
  cache.dispose()
  if (!res.ok) return res
  return res
}

/** Signal the child's own process group, so a timed-out/stopped patrol cannot orphan its sleep or helper. */
export function signalPulseChild(child: ReturnType<typeof spawn>, signal: NodeJS.Signals): void {
  try {
    if (child.pid) process.kill(-child.pid, signal)
    else child.kill(signal)
  } catch {
    try { child.kill(signal) } catch { /* already gone */ }
  }
}

/**
 * One patrol tick: `team watch --once`, output appended to the tick log and the log trimmed at
 * 200 lines — the same tick (and the same trim) the bash loop performed, now owned by the run
 * that draws the panel. Asynchronous for the same reason the readers are: a tick must not freeze
 * the input line.
 */
export function runTick(
  cli: string,
  root: string,
  tickLog: string,
  timeoutMs = 180000,
  children?: Set<ReturnType<typeof spawn>>,
  configFile?: string,
): Promise<{ ok: boolean; output: string }> {
  return new Promise((resolve) => {
    let child: ReturnType<typeof spawn>
    try {
      child = spawn('bash', [cli, '--root', root, ...panelConfigArgs(configFile), 'watch', '--once'], {
        cwd: root,
        env: cleanIdentityEnv(),
        stdio: ['ignore', 'pipe', 'pipe'],
        detached: true,
      })
      children?.add(child)
    } catch (e) {
      resolve({ ok: false, output: (e as Error).message })
      return
    }
    let out = ''
    let settled = false
    const done = (ok: boolean): void => {
      if (settled) return
      settled = true
      clearTimeout(timer)
      children?.delete(child)
      try {
        appendFileSync(tickLog, out)
        const lines = readFileSync(tickLog, 'utf8').split('\n')
        if (lines.length > 200) writeFileSync(tickLog, `${lines.slice(-201).join('\n')}`)
      } catch {
        // A tick that cannot write its log must not kill the panel; the tick's own state writes
        // are what the contract pins.
      }
      resolve({ ok, output: out })
    }
    const timer = setTimeout(() => {
      signalPulseChild(child, 'SIGKILL')
      // close is the reaping point; killing is not evidence that the child exited.
    }, timeoutMs)
    child.stdout?.on('data', (d: Buffer) => {
      out += String(d)
    })
    child.stderr?.on('data', (d: Buffer) => {
      out += String(d)
    })
    child.on('error', () => done(false))
    child.on('close', (code) => done(code === 0))
  })
}

/**
 * One lightweight Reminder due tick (agent-self-reminder 4.1). It is NOT a patrol: `remind-tick.mjs`
 * reads one bounded snapshot, commits due queue entries under the authority lock only when something is
 * actually due, and never runs the project scan. One child per interval, asynchronous for the same
 * reason the patrol tick is: a due tick must not freeze the console's input line.
 */
export function runRemindTick(
  script: string,
  root: string,
  stateDir: string,
  pulseStartedAt: string,
  tickLog: string,
  timeoutMs = 30000,
  children?: Set<ReturnType<typeof spawn>>,
): Promise<{ ok: boolean; output: string }> {
  return new Promise((resolve) => {
    let child: ReturnType<typeof spawn>
    try {
      child = spawn(process.execPath, [
        script, '--root', root, '--state-dir', stateDir, '--pulse-started', pulseStartedAt, '--quiet', '--json',
      ], { cwd: root, env: cleanIdentityEnv(), stdio: ['ignore', 'pipe', 'pipe'], detached: true })
      children?.add(child)
    } catch (e) {
      resolve({ ok: false, output: (e as Error).message })
      return
    }
    let out = ''
    let settled = false
    const done = (ok: boolean): void => {
      if (settled) return
      settled = true
      clearTimeout(timer)
      children?.delete(child)
      let meaningful = !ok
      if (ok && out.trim()) {
        try {
          const result = JSON.parse(out)
          meaningful = (result.admitted?.length ?? 0) > 0 || (result.swept?.length ?? 0) > 0
        } catch { meaningful = true }
      }
      if (meaningful && out.trim()) {
        try { appendFileSync(tickLog, `${new Date().toISOString()} remind-tick: ${out}`) } catch { /* a log that cannot be written must not kill the panel */ }
      }
      resolve({ ok, output: out })
    }
    const timer = setTimeout(() => {
      signalPulseChild(child, 'SIGKILL')
      // Reap on close, not on the timeout callback.
    }, timeoutMs)
    child.stdout?.on('data', (d: Buffer) => { out += String(d) })
    child.stderr?.on('data', (d: Buffer) => { out += String(d) })
    child.on('error', () => done(false))
    child.on('close', (code) => done(code === 0))
  })
}

/** One serialized Reminder-only recovery decision. It never runs the ordinary project patrol. */
export function runReminderRecovery(
  cli: string,
  root: string,
  tickLog: string,
  timeoutMs = 30000,
  children?: Set<ReturnType<typeof spawn>>,
  configFile?: string,
): Promise<{ ok: boolean; output: string }> {
  return new Promise((resolve) => {
    let child: ReturnType<typeof spawn>
    try {
      child = spawn('bash', [cli, '--root', root, ...panelConfigArgs(configFile), '__remind-recover'], {
        cwd: root, env: cleanIdentityEnv(), stdio: ['ignore', 'pipe', 'pipe'], detached: true,
      })
      children?.add(child)
    } catch (e) {
      resolve({ ok: false, output: (e as Error).message })
      return
    }
    let out = ''
    let settled = false
    const done = (ok: boolean): void => {
      if (settled) return
      settled = true
      clearTimeout(timer)
      children?.delete(child)
      if (out.trim()) {
        try { appendFileSync(tickLog, `${new Date().toISOString()} reminder-recovery: ${out}`) } catch { /* logging must not kill the panel */ }
      }
      resolve({ ok, output: out })
    }
    const timer = setTimeout(() => {
      signalPulseChild(child, 'SIGKILL')
    }, timeoutMs)
    child.stdout?.on('data', (d: Buffer) => { out += String(d) })
    child.stderr?.on('data', (d: Buffer) => { out += String(d) })
    child.on('error', () => done(false))
    child.on('close', (code) => done(code === 0))
  })
}
