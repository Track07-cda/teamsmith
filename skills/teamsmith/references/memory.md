# PM memory: what to remember, what to write down

> Magic Context is recommended for long-lived PM sessions. Project records must suffice for a new PM
> to take over even when history search is unavailable.

## 1. Why the PM is the role that needs memory

The PM is the only role that spans tasks, restarts and time: a worker agent is one short session with one brief,
while the PM holds the roadmap, the decision history and the constraints that were learned the hard way. When
the pulse raises the PM again — or a human opens a new session — someone has to know *why* the interface looks like
this, which option was already rejected, and which trap cost a day last time.

Memory is what stops three failure modes we have actually hit:

- **decisions get re-litigated**: the same question is answered twice, and answered differently;
- **constraints silently disappear**: "gates need a hard timeout", "never move the worktree" — nobody contradicts
  them, they are simply not there any more;
- **the context says X, the disk says Y**: a skill copy that the PM loaded days ago still lives inside a compacted
  context and describes behaviour that was replaced since; the PM reasons from the stale copy while the repository
  says something else. Disk wins — see [philosophy.md](philosophy.md) #6 and §4 below.

## 2. The three layers, and who trusts each one

| Layer | What it is | Who trusts it |
|---|---|---|
| **Session memory** | magic-context (`ctx_search`, `ctx_expand`, `ctx_memory`, `ctx_note`, memory ids) — recall across compaction and restarts for *this* session | the PM, as a shortcut |
| **Disk evidence** | `reports/`, `reviews/`, `BOARD.md`, `threads/`, `DECISIONS.md`, `ROADMAP.md`, the commits | the next PM, any human, any other tool |
| **Skill version state** | `team mark-loaded` / `team version --check` / `/reload` — memory *about the tool itself* | the PM, before trusting its own recollection of the skill |

The rule that ties them together: **conclusions and evidence land on disk; "I remember" is never evidence**
([philosophy.md](philosophy.md) #1 independently verifiable, #6 handover-ready). Project memory is the PM's
fast path back into a project, not a second copy of the record. If the two ever disagree, the disk is right.

## 3. What belongs in project memory

One **standalone fact per entry** — it has to make sense without this session's context, because that is exactly
who reads it later. Three families are worth the effort:

- **Project facts**: session/window names, roster, gates command, protected branch, worktree paths, branch mode.
  Each one is verifiable, and each one saves a fresh session a round of `team paths` / `git worktree list`.
- **Working rules**: the part of the creed that applies to this project — reports are claims, status is a promise,
  repeated problems must become mechanisms, skips must be declared. These are cross-project, so they are copied
  from the creed rather than invented per project.
- **Project-specific traps**: "the e2e gate needs a build first", "this test is flaky ~5%, re-run once before
  judging", "gates must carry `timeout`". Each of these cost real time once and will cost it again.

`templates/memory-seed.md.tmpl` is an optional reading checklist. Check its examples against the current project;
do not import placeholders or copy private material into public records.

**What does not belong:**

| Not in memory | Where it goes instead |
|---|---|
| current task state ("T3.2 is in review") | `BOARD.md` — it changes hourly and memory cannot be kept in sync |
| secrets, tokens, anything from a credential file | nowhere: token files stay on disk, injected for a command only (see [protocol.md](protocol.md) §7) |
| long logs, diffs, gate output | the report/review file, or the git history |
| anything that is evidence | the file that holds it — memory must not become the only copy |
| anything that will be stale tomorrow | the roadmap's leftovers and optionally a session note (`ctx_note`), not memory |

## 4. When to read, when to write

**On start or wake-up:** check `team pulse status` and `team digest`. Read `team inbox` without acknowledging. Follow `see=` to the original. For merged notices, read-only
`team inbox <agent> --detail` locates the log and checks counts, not message text. Read the matching entries in
`$TEAM_STATE_DIR/notify.log` or `notify.log.1`. If originals are missing, leave that inbox unread. Only after
handling all its unread messages run `team inbox <agent> --ack` separately for that inbox (`pm` for yours).
Check the output for later arrivals, read their originals and handle them too.

Use the selected source's main-root ledger. With no recall tools, or if a call fails, reconstruct the next
step from BOARD, unresolved ROADMAP items, DECISIONS, recent threads, briefs, reports, reviews and Git commits.
Use specs and changes for OpenSpec work, approved decisions and briefs for brief work. Flag gaps; never infer
authorization from memory, settings or old conversation. Do not repeat completed work.

If this session offers `ctx_search` or `ctx_expand`, use them to find earlier decisions and constraints,
then check the project records. **Before answering what applies now, re-read the latest relevant records
for that answer.** Earlier reads and history searches are not enough. Distinguish past from current decisions;
the formal record governs. Never claim nothing changed without checking.

`team resume --dry-run` shows candidates, not instructions to restart the roster. Check the actual assignment
and use `team resume --agent <agent>` only for a stopped worker with unfinished work. A matching complete record
keeps the model and session; otherwise stop and preserve the evidence for explicit fresh takeover.

**On wrap-up:** save decisions with rationale and impact, progress, pending work and evidence in the project
records first ([protocol.md](protocol.md) §10). Only then use available `ctx_memory` for durable facts and
`ctx_note` for follow-ups.

**When memory and disk disagree — disk wins, then fix the memory.** Do not "average" them and do not trust the
more recent-sounding one: read the file, correct the entry (or archive it), and record why the drift happened if
it is interesting. A memory entry that survived a rewrite of the thing it describes is worse than no entry.

## 5. Lifecycles: what survives what

| Event | What happens to memory | What to do |
|---|---|---|
| `/compact` (or automatic compaction) | history is summarised | use available recall tools or return to the records |
| Restart (`pi -c` or Pulse recovery) | session continuation does not require Magic Context | re-read `$TEAM_STATE_DIR/watchdog.log` and the newest thread entries; do not redo finished work |
| `/reload` (skill updated on disk) | the skill text in the *current context* may still be the old one | re-read the file you are about to rely on; `team version --check` tells you whether the loaded version is current |
| The worktree is moved or renamed | sessions are keyed by **cwd**, so the memory of that path can be orphaned | never move an agent worktree ([protocol.md](protocol.md) §3, [troubleshooting.md](troubleshooting.md) §2); if it already happened, treat it as a new session and rebuild from disk |
| A different machine | nothing is shared: memory is per session and per machine | anything that must travel goes to disk or a `team meeting` — see §7 |

What magic-context honestly does **not** do:

- it does not make the PM stateless-safe — disk is still the only durable record;
- it does not replace handover between machines, users or workers with their own sessions;
- it does not verify anything: an entry is a claim the PM wrote, exactly like a report is a claim an agent wrote;
- it does not guarantee recovery of unrecorded conversations.

## 6. What the diagnostic means

New projects save `TEAM_REQUIRE_MAGIC_CONTEXT=0`. Existing projects keep 0 or 1; an absent or empty key still
means 1. At 0, no detected package version means a warning in `team doctor` only. At 1 it fails that check,
and bootstrap and dispatch warn without blocking. The check uses `TEAM_PI_SETTINGS_FILE` and nearby package
metadata. Neither the inventory nor a version proves tools are loaded. The setting never starts or stops the
plugin or restores history. See [config.md](config.md) and [troubleshooting.md](troubleshooting.md) §13.

Without the extension you lose its history search, project memory and automatic note resurfacing. Use §4 and
keep follow-ups in the roadmap. Pi continuation, team notifications, reminders and files do not depend on it.

## 7. Keeping another PM (or a human) in sync

Hand over the records and commits, not a memory store. A peer PM in another project gets only the authorized
exchange via [team meeting](meeting.md); its transcript is the shared record.
