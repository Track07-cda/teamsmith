# Troubleshooting (hard-won lessons)

Run `team doctor` first; then look at the extension log with `tail -f $(grep TEAM_NOTIFY_LOG .pi/team/config.sh)`.

---

## 1. The PM never receives an agent's "turn ended" notification
> On a real TUI, delivery is confirmed by the payload leaving the input box **and** appearing as an echo bubble in the conversation area (V10-F1): a cleared-but-unsent draft never counts as delivered, and an unconfirmed entry is never deleted (it moves to `held/` with a durable copy).


Check in order of likelihood:

1. **The extension is not loaded**: in a linked worktree Pi does **not** auto-discover the project-local
   `.pi/extensions/`. `team dispatch` must pass `-e <skill>/extension/team-notify.ts`. When you start an agent by
   hand you have to add it yourself.
2. **cwd is not under the worktree**: the extension only fires inside `<root>/<TEAM_WORKTREES_DIR>/...`. If you change
   `TEAM_WORKTREES_DIR` you must update the configuration too (the extension reads the same `config.sh`).
3. **The window name equals the PM window name**: it is skipped (to prevent self-triggering loops). An agent window
   must be named after the agent — `team dispatch` already guarantees that.
4. **tmux session mismatch**: the extension compares `#{session_name}` with `TEAM_SESSION`. The PM session must live
   in the session of the same name.
5. **Deduplication**: an identical briefing within `TEAM_NOTIFY_DEDUP_SEC` (default 20s) is only sent once. Set it to
   0 while debugging.
6. **The PM window does not exist**: the message only lands in the inbox, nothing is typed into a window.
   `team doctor` warns about this.
7. **Not inside tmux**: `TMUX_PANE` is empty → the extension cannot determine the window name and skips. Either run
   inside tmux, or set `TEAM_NOTIFY_TMUX=0` and set the window name for the agent explicitly (not supported today,
   a known limitation).
8. **The turn never ended**: a notification means exactly one thing — *this agent's turn ended and it is waiting for
   the PM*. A settle triggered by an internal lifecycle event (compaction, session restart, reload) while the agent
   is still working on the same task is **not** emitted at all (it is only written to `TEAM_NOTIFY_LOG`), and a run
   that was interrupted (Esc, provider error) is emitted with an explicit `interrupted` tag and **never** carries the
   unfinished turn's text as its summary. So a line without a summary is deliberate: there was no completed turn to
   quote, and the old behaviour (reporting the turn's opening line as if it were a conclusion) is what made a busy
   agent look stopped.

## 2. An agent session "cannot be found again" / its memory broke

A Pi session belongs to a **cwd**: `--session-id` can only be reused under the same project path.

- Never move or rename an agent's worktree; never `rm -rf .worktrees/<agent>` and recreate it at a different path.
- If you already did, use `team dispatch <agent> ... --fresh` (a new session) and note in the agent's thread why it
  had to start over.
- Session id rule: `<TEAM_SESSION>-<agent>` (`--fresh` appends a timestamp).

## 3. Notification text used to get glued to what the PM is typing

**There are two delivery channels (M30), and only one of them can touch a box.** A **built-in Pi session**
(worker or PM) that loaded `extension/team-inbox-watch.ts` receives team messages through the **inbox-watch
channel**: the sender writes the durable inbox line and appends one pointer line to
`state/inbox-watch/<key>.wake`; the session's own extension reads it and calls
`pi.sendMessage({customType:'team-inbox'}, …, {triggerTurn:true, deliverAs:'followUp'})`, which enters the
conversation like a queued follow-up. The input box is never read and never typed into. Every other target —
a custom adapter, a Pi session started without the extension, a registration whose pid is dead or whose cwd
is another project — takes the **delivery guard** below, which is the only code allowed to type into a pane.

**Two senders are direct-attempt exceptions, and they are named, not hidden.** `team say` prefers a valid live
watcher (durable inbox line plus wake spool, zero keys, draft untouched). With **no usable watcher** it attempts the
old direct send immediately — after its existing recipient/`--any`, window, dead-pane and empty-shell checks — even
when the box holds a draft, and appends exactly one line to `state/outbox/forced.log`. That line, a zero exit and a
pane snapshot are an **attempt**, never proof that the model received the message; the retired `say --now` is
rejected as an unknown flag before any side effect. The other exception is the human's explicit override
`team draft send --now` / `team outbox flush --now`.

The Pi channel exists because five draft-race incidents (2026-09, all on real Pi 0.85.1) showed that the box
heuristic cannot be made reliable enough: D20 is where the guard came from (an automated message glued onto a
human's draft); in M17 a payload was judged to have raced a draft while the PM had in fact just finished a long
gate and its box was empty; in M24 a knock sat in an idle PM's box overnight while the 28 pulse nudges that
followed were held behind it; and the same class of failure came back after each fix — the fifth incident, with
a plain 460-code-point payload, is what triggered the channel change (M30). The user's call was to stop patching
the detector for the Pi path and change the channel instead. The guard stays for every target that has no
extension API to watch a file.

Readiness is **evidence, not configuration**: the extension writes `state/inbox-watch/<key>.reg`
(`target=<session>:<window>`, `inbox=<name>`, `pid`, `cwd`, `heartbeat`). A sender routes to the watch channel
only when a registration matches that exact target, its pid is alive and its `cwd` is inside this project — a
fresh `heartbeat` is only the fallback when `cwd` is missing (bounded by `TEAM_INBOX_WATCH_STALE`, default
300 s), because a heartbeat is not an identity. So "this is a Pi session with a watcher" is proven by the
session itself instead of guessed from `TEAM_AGENT_CMD` (an internal seam (frozen): reserved for a possible future
non-Pi adapter, no compatibility promise).

Honest edges of the Pi channel (visible, never silent):

- **A wake is not "read".** The wake is queued into the session; if the session dies before it reaches the
  model, nobody is woken — the durable inbox line and its unread count are what the pulse picks up on its next
  tick, exactly as before. The channel never claims a delivery it cannot see: `team say` reports
  `pi 监视通道` (`watched`), never `已确认送达`.
- **A session restart re-baselines the wake spool.** Lines written *before* `session_start` never wake anybody
  (otherwise every restart would replay history), and a line written during a reload gap is not woken either;
  both fall back to the pulse.
- **The wake carries a pointer, not the payload**: kind, sender, inbox file and a truncated preview
  (`TEAM_INBOX_WATCH_PREVIEW`, default 160 chars). The full text stays in the inbox; a burst merges into one
  message and at most five lines are listed (`… and N more`).
- **The follow-up is delivered at a safe point.** `deliverAs:'followUp'` waits until the agent has no pending
  tool calls, so a wake never interrupts a running tool call; that is pi's own queue, not a new polling loop.
  The extension's ledger (`state/inbox-watch.log`) records `started` / `wake n=…` / `stopped` lines.

**The delivery guard** (the paste path) locates the target pane's input box before typing and reads **every content row
of the box** — including rows below the cursor, because a draft typed after a leading newline or recalled with `Up`
sits below the cursor row. If the box already holds text, a **protected sender** (a `team notify` knock, the
watchdog wake line, the notify extension's knock, the meeting knock, an ordinary `team draft send`, or ordinary
queued pane delivery) writes **no key at all**: the message goes
into `state/outbox/` as one immutable entry and is delivered when the box is free (`team outbox list` shows what is
waiting, `team outbox flush` drains it, and every watchdog tick drives one drain as well). A message deferred behind a
**trusted** non-empty box is reported as **`queued`** (exit 0), never as delivered. The two impediment outcomes below —
`geometry-untrusted` and `queue-stalled` — are instead reported as **`held`** with the machine reason and a **non-zero
exit**, because no trustworthy read exists to say "you have a draft" and there is nothing to promise about clearing it.

What this means for you:

- On a built-in Pi session the box question does not arise: messages land in the inbox and wake the session.
  The queue below is what a non-Pi target, a Pi session without the watcher, or the explicit escape hatch uses.
- Keep typing. Your draft stays in the box; the notice waits outside it.
- If the queue bothers you: `team outbox drop <n|all>` discards entries, and `team status` / `team digest` print one
  `outbox …` line as long as anything is waiting (nothing when it is empty).
- `team say <agent> "…"` with no usable watcher types into a non-empty box on purpose — that is the default direct
  attempt now, and it appends one line to `state/outbox/forced.log`. `team outbox flush --now` and
  `team draft send --now` stay the human's explicit overrides for queued messages. Use them only when you really
  want the text glued.
- The human entry point is `team draft pm`: an editor window on `state/draft-pm.md` (nothing automated ever types
  into it); saving and quitting enqueues the file through the same guarded path and prints the acknowledgement in
  that window. `team draft send <file>` is the headless form of the same thing.

Honest edges (documented, not hidden):

- **A whitespace-only draft is one known miss, and it is not the only one.** The guard reads the pane, and
  `tmux capture-pane` trims trailing blanks, so a box holding only spaces looks empty and the message is
  delivered (i.e. glued to your spaces). The same class of hole — a dirty box read as empty — has these members,
  so this list, not any absolute claim, is the boundary: equal-width draft rule rows (a pasted separator clipped
  to the pane width, or a table border) and spinner-shaped draft rows are **fixed** (the top border is the
  highest qualifying row, so such a row is content and the box reads busy; V9-A4/A5/A8), a cursor resting on the
  draft's own equal-width rule row is **fixed** (the bottom border is searched strictly below the cursor row;
  V9-A10), and a lower candidate whose paired top border lies entirely below the cursor is **fixed** (P86: such a
  candidate is skipped and the search continues with the nearer candidates, so the located box always contains the
  cursor row); **still open** are the whitespace-only draft, the two shape-based members named in the
  status-row bullet below (a draft whose only row is a verbatim clone of the status-row shape with the cursor
  parked on another row — reads as chrome → empty; and an unrecognised future status-row spelling — reads busy,
  never empty), and the P86 residual: on a clipping TUI whose frame holds, below the box, a second pair of
  full-rule rows of a **different** width (so that pair cannot pair with anything above the cursor), the nearest
  admitted candidate can still be a rule row the draft itself drew, and that frame reads empty. The measured shape
  is `rule(A) / blank (cursor) / rule(A) / blank / rule(B) / text / rule(B) / footer` with A≠B (P86 report); it is
  the same mixed-width clipping class as the P74/P84 shapes and the fix's stated promise is only "the located box
  contains the cursor row", not "no frame reads empty".
- **Confirmation means the payload left the box AND the conversation shows a new copy of it (V9-B5).** After the
  `Enter` the drain reads the box back AND counts the payload's signature in the conversation area above the box
  (first non-blank line, whitespace-stripped, compared byte-wise, or a `[paste #N +K lines]` bubble whose `+K`
  matches the payload's line count): more copies than before typing = delivered. **An empty box alone is not
  proof** — a TUI can swallow the `Enter` (overlay, escape handling, redraw), clearing the box while the message
  never reaches the conversation; an older version of this guard reported exactly that shape as delivered and
  deleted the entry (zero submissions, no inbox row — the message was silently lost). Now such a send is
  reported **unconfirmed** and the entry goes to `held/` **immediately** (not after the TTL) and is **terminal** —
  never pasted a second time, `flush --now` included. A TUI that never echoes submissions (static footer)
  degrades honestly the same way: the `Enter` did land once, the tool just cannot prove it — the held entry and
  its durable inbox copy are there for you to verify and `team outbox drop`.
- **The row above the bottom border is read as content unless it is provably the box's own status row.** Pi
  0.85.1 drew its model/provider/thinking status row (the ` k3  Kimi Coding  max` shape) **inside** the box, on
  exactly that row; Pi 0.87.0 moved it to a line **below** the box, so a **single-line draft** now lives there.
  The row is excluded only when **both** tests pass: the cursor is not resting on it AND its text matches the
  measured status-row shape (one leading space, a model token without spaces, two spaces, the provider display
  name, two spaces, a thinking level from Pi's set — the two measured samples are
  ` deepseek-flash  Deepseek  max` and ` k3  Kimi Coding  max`). Everything else is content and the box reads
  **busy**: a row the cursor rests on is content whatever its text (Pi's cursor never rests on the box's own
  status row, and a human's text can be shaped like anything), and so is a border-adjacent row whose spelling is
  not recognised — an unknown future status-row spelling reads busy (a conservative hold), never empty (V9-C1).
  Two members of this class stay open and are named here rather than implied away: the **whitespace-only draft**
  (the capture trims trailing blanks — see the bullet above) and a draft whose **only** row is a verbatim
  status-row clone with the cursor parked on another row (by shape it is indistinguishable from the box's own
  chrome). The 0.87.0 layout (status row below the box) is supported, and the 0.85.1 sample stays excluded by
  shape — the old exclusion by slot is gone, so every draft that used to be invisible is either now visible or
  requires that exact clone.
- **Giving up the `Enter` never leaves our text in your box (M17).** When the pre-`Enter` re-check cannot
  confirm that the box holds only our payload, the drain first asks one more question: does the box hold *only*
  what we typed? Verbatim, a single `[paste #N +K lines]` placeholder whose `+K` matches, the prefix/suffix
  display window, an empty box, or the whole box being our own half-rendered placeholder frame all count as
  ours — then the drain clears it with Pi's own editor keys (`ctrl+a` line start + `ctrl+k` delete-to-line-end /
  join-next-line, repeated; independent of where the cursor sits, and an idempotent no-op on an empty box) and
  verifies the box ended up empty before holding the entry. The outcome is recorded in the hold reason:
  `draft-raced-retracted` means nothing of ours is left in the box. If anything else is in the box — your draft,
  a second folded paste, an unreadable box — **not one key is sent** (leave it, never delete it) and the hold reason is
  `draft-raced-left`: our payload may sit in the box next to your text, exactly as before, and the log line says
  `框里已有人的内容，未动`. Both are **terminal**: the payload reached the box once and may have ridden your own
  `Enter` to the agent, so no automatic path, `flush --now` included, ever pastes it again; the entry stays in
  `held/` until you drop it or re-send the content yourself. `team status` / `team digest` show the split on their
  `outbox …` line (`held N：已收回 X · 留在框里 Y`), and `team outbox list` plus the panel's queue page show the
  per-entry reason.
- **The retraction keys are Pi's bindings, and the retraction is verified.** The clear uses the editor's own
  `ctrl+a`/`ctrl+k` semantics (Pi 0.85.1). On a TUI that binds them differently the clear may not take effect;
  the drain reads the box back and, if anything is still there, reports the hold as `draft-raced-left` (residue
  in the box) rather than claiming a retraction it cannot see. The window between the “box holds only ours”
  read and the clear keys is one command wide — same class of residual window as check → type, documented here
  rather than hidden.
- **Rule-looking rows inside your own draft are not borders.** A pasted markdown separator or table border is a
  `─` row; the guard takes the **highest** qualifying row above the cursor as the top border and the **lowest**
  qualifying row below it as the bottom border, and it admits that bottom border only when the top border it pairs
  with sits **strictly above the cursor row** (so the located box always contains the cursor row; a candidate whose
  pairing lies entirely below the cursor is skipped and the search continues with the nearer candidates — P86). The
  bottom border is a full-rule row of equal width, or the E3-era spinner shape where a
  spinner-shaped top border is admissible; the bottom search is strictly below the cursor, V9-A10), so a short draft
  rule row — and also an equal-width or wider one (V9-A4/A5/A8/A10) — counts as box content and the box reads
  busy. Three documented costs: on a TUI that **clips** long lines to the pane width, an over-long draft line can
  read as an equal-width rule row and enlarge the located box (the verdict errs to busy, never to gluing; real Pi
  0.85.1 wraps one column short of the border width, so the shape is unreachable there); the `── ␣…`-plus-long-trailing-rule
  shape is accepted as a top-border candidate on purpose (it was measured on the E3 Pi), so a draft line with that
  exact shape reads as box content and the box reads busy — never as a border; and a full-rule row **below** the
  located box that still pairs with a top border above the cursor (a rule the conversation draws, or any chrome rule
  row under the box — `p78-conversation-rule-below-box.txt`) enlarges the box over that row
  and the rows between it and the box's own bottom border, so the box reads busy and delivery waits — the mirror of
  the top border's cost, on the same conservative side. That last cost is **not reachable in either measured
  layout**: on every stored real capture (Pi 0.85.1 and 0.87.0, `tests/frames/`) the pane's lowest full-rule row is
  the box's own bottom border and no full-rule row sits below it (the rows below it are the box's own footer/status
  rows; the trust-prompt frame is an overlay with no box at all, and the overlay path takes precedence). It is also
  not separable in principle: a frame whose draft is exactly one rule row and a frame whose conversation draws a
  rule row immediately below an empty box are the **same bytes** (sha256 `e463c80c…f5053a6`), so one rule must
  serve both readings, and the conservative one (a rule row below the cursor is content → busy) is the one that
  cannot glue. The working row of Pi 0.85.1 is a different shape altogether
  (` ⠋ Blanching… · 0s`, braille glyph plus text, drawn on its own row **above** the box, top border still a full
  rule): it is not a border candidate, tier1 keeps locating the box, and if a future TUI ever moved that row into
  the border position the pairing would find no box and the pane would be typed as today with one warning
  (V9-D2) — never a silent hold.
- **Folded pastes are checked by shape, not by stripping.** The box counts as "only ours" when it holds exactly
  ONE `[paste #N +K lines]` placeholder whose `+K` equals the payload's line count. Two folded pastes (yours and
  ours) always count as a race (V8-N4). Residue: if your own paste folded with the same line count as ours, the
  two are geometrically indistinguishable — but then your payload is visible in the box, and you are holding the
  pane.
- **Half-rendered frames are waited out.** While the TUI is still drawing a folded paste (`[paste #N +1` without
  the completed placeholder, occupying a whole line), the guard neither settles nor calls it a race — it waits
  (about a second, bounded) for the render to finish (V8-N3). The test matches a whole line, never a substring,
  and the payload itself is checked verbatim first — so a message whose own text contains `[paste #` delivers
  normally (V8-N2/V9-B1). If the wait is exhausted while the frame is still half-drawn, the payload is
  **retracted** (the whole box is our own half-frame, so the clear keys are safe) and the entry is held as
  `draft-raced-retracted`; if anything else appeared in the box by then, not one key is sent and the hold is
  `draft-raced-left`.
- **Two narrow acceptance windows, on purpose.** (a) When the visible box holds only a prefix/suffix of the
  payload, the re-check accepts it (scrolling and truncated display windows look exactly like that; V8-N6). If
  an `Enter` lands in that window while the paste is still arriving — yours or the drain's own — a partial paste
  can be submitted; the submission is not credited as confirmed (no new conversation copy), so the entry is held
  as `unconfirmed` and never re-pasted, with the full payload in its durable inbox copy — nothing is silently
  deleted, the affected entry is visible and can be re-sent (V8-N6/V9-B3; V9-C5 measured the drain's-own-`Enter`
  branch: the entry is held, not deleted).
  (b) Notification-shaped text inside the conversation transcript could in principle be misread as
  box content if the borders were mis-paired (V8-N5) — measured: when a spinner-shaped row stands in as the top
  border, conversation text below it IS read as box content and the verdict is **busy** (a conservative hold,
  not `UNKNOWN`; V9-C2), while a transcript without any rule-looking row simply pairs no box and fails safe to
  `UNKNOWN`.
- **A pane whose input box cannot be located** (a non-Pi TUI, a theme that breaks the geometry) is treated as
  "deliver as today" plus one warning line — never as a permanent hold, and nothing is queued for it. Because no
  box can be read there, no submission proof can be collected either: such a delivery is reported as
  **unknown-shape, unconfirmed** (`输入框形状未知：按旧行为投递`), never as `已确认送达` (V9-C3).
- **Check → type is not atomic.** The guard re-checks immediately before typing and again (by fingerprint) before
  pressing Enter, and holds the message when a draft appeared in between; the residual window is one command wide
  (no retry loop).
- **A stalled render is retracted, not left in the box (M17; this supersedes the V9-B6 recovery).** When the TUI
  draws a folded paste slower than the bounded wait, the drain sends no `Enter`, clears our half-drawn placeholder
  back out of the box, and holds the entry with reason `draft-raced-retracted` — terminal, because the payload was
  in the box once and any later automatic paste could double-send. An entry an **older** teamsmith already held
  with reason `stall-timeout` (the payload still in the box as a completed `[paste #N +K lines]` placeholder) is
  still finished by the next drain: it presses the single missing `Enter` while the box holds only that payload
  and never pastes it again; if the box no longer holds only the payload, the entry stays in `held/` for you to
  verify and drop or re-send.
- **Expiry holds, it never types:** after `TEAM_DEFER_TTL` (default 300 s) an undeliverable entry moves to
  `state/outbox/held/` with a line in `state/outbox/HOLDING.log`, and a later drain still delivers it once the box
  clears (unless its reason is `draft-raced-left`, `draft-raced-retracted` or `unconfirmed`, which are terminal). The payload is always already durable in the
  recipient's inbox (or `state/nudges.log` for a wake) by the time the hold completes, so an expired hold can
  never lose a message — and a delivery the drain confirmed never appears in the inbox at all.
- **The real Pi editor suffix is located from a closed layout shape, not from the highest rule (delivery-truth,
  2026-10).** Pi 0.99.2 draws the editor as *bottom rule / cwd line (with the measured optional `(branch)`
  decoration) / context status line* (`1.2%/128k (auto) …`), and the conversation area above it can carry a
  full-width rule row of its own — the P138/P147 real capture has one at row 21. The legacy highest-rule pairing
  took that transcript rule as the editor's top border, read the conversation as box content and reported BUSY
  on an **idle, empty editor**: `team say` exited 0 with "clear the box and it will be delivered automatically"
  while nothing would ever deliver it (the P147 red). The guard now admits a narrower candidate domain only when
  the frame is a supported Pi layout: the last two rows are the cwd line and the measured status grammar; the
  equal-width rule directly above them is the bottom border; and exactly one equal-width rule above the cursor
  bounds an editor whose content rows fit the renderer's measured width and height (a full-width rule inside a
  candidate rectangle disqualifies it, which is what rejects the transcript rule and admits the editor top).
  The footer directory must agree with the target pane's runtime cwd. Zero or several surviving rectangles, a
  missing/short bottom rule, or a content row wider than the pane (a clipping or scrolled TUI, a draft whose own
  rule row makes the rectangle ambiguous) are **`geometry-untrusted`**: no key is sent, the payload is moved to
  `state/outbox/held/` with that reason plus its durable inbox copy, the sender exits non-zero and names the
  entry and the recovery command, and the protected sender asserts no draft and promises no automatic delivery.
  (A default `team say` with no watcher never takes this path: it attempts the direct send instead, which reads no
  geometry at all.) Recovery
  is `team outbox flush` once the layout is supported again (the entry is never-typed, so it may be retried; a
  terminal `draft-raced*`/`unconfirmed` entry never is). Real captures and the red side (`admission shadowed
  off` → the same bytes read `[21 30]`/BUSY) are pinned in `tests/frames/` and
  `tests/delivery-truth.sh --section frames --mutations`.
- **A trusted empty box that keeps not progressing becomes a visible stall (delivery-truth, 2026-10).** A
  never-typed entry that reads a **trusted empty** box but makes no progress (the paste fails, or a delivery
  attempt returns it to the queue) records one observation in an atomic sidecar under
  `state/outbox/diagnostics/<entry>.json` — schema, target, verdict, trust, `consecutive_empty`, first/last
  observation time, impediment reason and the durable full-text path. The **third consecutive eligible
  evaluation** (the evaluation owns the entry's claim, the target is alive and the entry is FIFO-eligible)
  moves it to `held/` with reason **`queue-stalled`**; the sidecar and `team outbox list` / `team status` /
  `team digest` show the count and reason, and the command exits non-zero. Counting is deliberately narrow: a
  BUSY/working read resets the count to zero (a real draft or a working target is not this defect), queueing
  during work, offline targets and lock contention are never counted, and observers (`outbox list`, `status`,
  `digest`, the panel) never advance a count, capture a pane or touch the queue. `queue-stalled` is a
  never-typed hold: unlike the terminal `draft-raced*`/`unconfirmed` holds it is retried, but only by an
  explicit `team outbox flush` (the pulse tick leaves the visible hold alone instead of hammering it), and the
  entry's payload and immutable header are never rewritten. `TEAM_DEFER_TTL` remains a backstop, not the first
  signal of this defect.
- **Manual `notify`'s three pointers name one file (delivery-truth, 2026-10).** `team notify <recipient>` writes
  the durable line to `docs/team/inbox/<recipient>.md`; the queue entry's declaration and the wake pointer now
  carry **that same recipient** (the old code declared and woke `pm`, the knock target, so a notify to `dev`
  woke a PM session that pointed at a nonexistent `pm.md`). The PM is still the **knock destination** — the wake
  reaches the PM; the durable message lives in the recipient's inbox. A durable append that fails exits
  non-zero, emits no wake and writes no "inbox written" declaration (the `--inbox-written` contract).
- **The console shows impediments read-only.** `panel.outbox.impeded` and `panel.outbox.impediments` (JSON),
  the status band and the messages page (TUI and `team monitor --print`) name the count and reasons
  (`geometry-untrusted`, `queue-stalled`), each item's entry id, target and last observation time. A missing or
  unreadable diagnostic renders as `unavailable` — never as zero impediments — and none of these observers
  captures a pane, advances a drain observation or retries a delivery.

If a notification really did get glued (e.g. the whitespace-only case), the mitigations from before still apply:
answer with a short sentence right after reading it, set `TEAM_NOTIFY_TMUX=0` and read `team digest` yourself — or
run that session on a built-in Pi launch path, where the box is not part of the delivery channel at all.

`TEAM_INBOX_MAX_CHARS` is **not** one of them: it only shortens the preview a knock quotes. The record line in
`docs/team/inbox/<seat>.md` and the detail in `state/notify.log` keep the whole message, so lowering it removes no
text from the inbox and no text from the disk — read what is already there and `team inbox <seat> --ack` it away,
and the volume that matters (events per day) is bounded by `TEAM_NOTIFY_DETAIL_MAX`, not by this key.

## 4. `team dispatch` refuses to dispatch

Beyond the table below, the three refusals that cost the most retries — a worktree on another task's branch, a
brief header line that does not parse, and a review without `--dir` — have their own section with paste-ready
fixes: §27.

| Error | Cause | What to do |
|---|---|---|
| only X MB of swap left | the `TEAM_MIN_FREE_SWAP_MB` floor (default 1024) | wait for a seat to finish (`team ps` shows who is running) — or paste the refusal's own `修法：TEAM_MIN_FREE_SWAP_MB=0 team dispatch …` line; that override trades the safety net away for this launch and is printed as a real risk, not a formality |
| the temp root (or the worktree filesystem) is below the disk floor | the disk/inode leg: `TEAM_TMP_MIN_FREE_MB` (default 1024) / `TEAM_TMP_MIN_FREE_INODES` (default 100000) over the filesystems a worker will write to (the temp root and the agent's worktree) | the refusal names the path, the measured bytes/inodes, the threshold and the remedy (temp root: `bash skills/teamsmith/tests/tmp-hygiene.sh --status`, then `--sweep`; worktree: free that path); a leg is turned off with `TEAM_TMP_MIN_FREE_MB=0` / `TEAM_TMP_MIN_FREE_INODES=0`, or permanently through the audited writer `team config set <KEY> 0 --allow-danger --yes` — see §25 |
| available memory X MB < 2048 | a warning only (RAM is tight) | you may continue; lower concurrency if it feels sluggish. To silence it completely: `TEAM_WARN_AVAIL_MB=0` |
| available memory + free swap only X MB | the hard `TEAM_MIN_TOTAL_MB` floor | the machine really is out of resources: stop an agent first; the refusal prints the matching `TEAM_MIN_TOTAL_MB=0 …` route if you accept the risk |
| MemAvailable down to X MB | the hard `TEAM_MIN_AVAIL_MB` floor (default 1024) | stop or wait for a seat first; the printed `修法：TEAM_MIN_AVAIL_MB=0 team dispatch …` line is the explicit override |
| model X concurrency limit N | `TEAM_MODEL_LIMITS` | wait, or temporarily `TEAM_MODEL_LIMITS="" team dispatch ...` |
| unknown agent | not in the roster | grow the roster through its one audited entry: `team add-agent <a> --register` (or hand-edit `TEAM_AGENTS` in `.pi/team/config.sh`) |
| worktree does not exist | `add-agent` was never run | dispatch creates it automatically, but an explicit `team add-agent <a> --register` is preferable (for a seat already in the roster the flag is a visible no-op) |
| window exists → replacing | the previous turn is still running | dispatch only after checking: replacing interrupts it (ask for progress with `team say` first) |
| the session does not fit the model window | the resume guard: session size (JSONL bytes ÷ 4) exceeds the selected model's window, or the conservative `TEAM_SESSION_WARN_TOKENS` when the window cannot be resolved | `--fresh` for a new session, or `--allow-overflow` if you really mean to reuse it (it warns loudly) |
| the agent still carries another unfinished task | the stacking guard: `state/<agent>.env` records task X, X has no non-`FAIL` review record, its branch tip is not in the protected branch and the board is not `done`/`closed`/`dropped`, while the worktree sits on a task branch | finish X first (`team resume --agent <a>`, then verify/merge) — or take the window over on purpose with `--force`; see 4e below |
| the task id matches more than one brief | two files `docs/team/tasks/<ID>-*.md` (a title change created a second slug); the branch name would come from the stale one | rename/remove the stale brief or give it its own id: dispatch refuses instead of picking one by glob order |
| the launch could not be confirmed | the pane never wrote the per-attempt launch proof, so tmux/the pane swallowed the command | see 4b below |
| the harness started but the agent exited immediately (`exit=…`) | a **custom adapter** CLI that could not start (missing binary/flag/auth, or a first word the window's login shell cannot resolve) | the CLI's own output, the rendered command and the resolved binary are in `state/dispatch-<agent>-launch-failed.log`; see 4d below |

### 4a. An agent loops on `Context full` / connection errors right after a resume

Symptom: the dispatch succeeds, the pane immediately prints `Context full — /ctx-flush or /clear to continue.` and
then a stream of `Connection error.` with `↑0 ↓0` tokens, while `team roster` still reports the agent as running —
the process is alive, it just cannot do anything.

Cause: the session was resumed with a model whose context window is smaller than the history it carries. Observed
live: ~361k tokens of history (a 1.6 MB session JSONL) resumed with a 272k-window model.

What the tool does now: dispatch estimates the session size (JSONL bytes ÷ 4 — crude on purpose) and refuses when it
exceeds the window it resolved for the selected model, naming both ways out. `team roster`/`team ps` show the same
numbers next to the model, so the mismatch is visible before dispatching.

What to do:

- usual case: `team dispatch <agent> <ID> <brief> --fresh` (new session; the old history stays in its own file);
- you really want the history (e.g. you also moved to a bigger-window model): add `--allow-overflow`;
- already wedged: kill the window (`tmux kill-window -t <session>:<agent>`) and dispatch again with `--fresh`; the
  pane is the truth, `roster`'s "running" only proves the process exists.

### 4b. `team dispatch` says the launch could not be confirmed

A dispatch no longer reports success just because tmux accepted the command. The pane harness writes a per-attempt
nonce immediately before it execs the agent, and only that proof counts. Without it the tool kills the window,
retries once, and — if the retry also fails — reports the failure, kills the window again and says what to check.
The window is left in a known state: it does not exist (`roster` shows "no window").

Observed shape (live incident): a dispatch into a wedged pane printed "window exists → replacing" and reported
success, but the command only landed in the stuck process's input buffer — the new session id never appeared and
nothing ever ran.

What to do:

- reproduce it by hand: `team dispatch … --print` prints the exact command; run it in the pane and read the output;
- usual causes: the binary, provider or model is unavailable, the old session is wedged (`--fresh`), the machine is
  out of memory or disk;
- with a custom `TEAM_PI_BIN`: make sure it is an absolute path and executable from the pane;
- if the launch proof arrives but the agent has **already exited** (the dispatch prints a warning carrying the
  agent's exit code, and `roster` shows "pi exited"), that is the honest `pi exited` state: `team resume --agent <a>`
  continues the task. That exit code is written by the window harness itself when the agent process returns, so the
  warning does not depend on how long the pane takes to come back to a shell (and `TEAM_DISPATCH_ALIVE_SEC` is the
  time the dispatch waits for that record, not a sleep before a single look at the pane).

### 4c. `digest` says a report is "not committed yet"

The report exists only in the agent's working tree, and the reviewer reads the report from a checkout of the task
branch — so the signal would arrive before it is actionable. The tool therefore lists it as "report not committed
(spelling out that review is not the next step)" instead of pointing at `team review <ID>`; nothing is dropped. Ask
the agent to commit it, and the normal "awaiting review" line plus the review command come back.

The same restraint applies to a **committed** report whose task is still `todo`/`wip` on the board while the seat that owns it is running: it is not counted as an actionable "awaiting review" item (the author may still commit to the branch), although `digest [3]` still lists it — the count comes back as soon as the seat stops or the board moves on.

### 4d. A worker adapter's CLI never started (`exit=…`)

The worker adapter below is the internal seam (frozen) — reserved for a possible future non-Pi adapter, with no
compatibility promise — so this section is a maintenance diagnostic, not a support offer.

A dispatch proves two different things, and it now reports them separately: the **harness** started (the per-attempt
spawn proof) and the **agent** started (the exit event `state/dispatch-<agent>.exit`). With `TEAM_AGENT_CMD` set, an
immediate **non-zero** exit is a failed dispatch — it prints `派单失败：harness 起来了，但 agent 立刻退出了（exit=<code>）`,
leaves the window in place (the CLI's own error stays on screen) and writes
`state/dispatch-<agent>-launch-failed.log`: the rendered command, the resolved executable, the exit code and the
window's last non-blank lines (captured by the harness the moment the CLI exited, so a shell that clears the screen
does not erase it). Nothing is recorded against the task — `roster` will not show it as running the task.

Common causes: the template's first word is a bare name that does not resolve on the caller's `PATH` either (dispatch
refuses that earlier), `TEAM_AGENT_BIN` names a different binary than the template runs, the CLI's flags/auth are
wrong, or a wrapper script is missing. Reproduce by hand with the `render :` line in the diagnostic. `exit=127`
means "command not found" *inside the window's login shell*; `exit=1`/`exit=2` are usually the CLI rejecting its
arguments. An adapter that exits **0** right away is not a failure: script-style CLIs finish and exit, and dispatch
says so.

### 4e. `team dispatch` refuses because the agent still has an unfinished task

This is the guard for the D16 accident shape: one agent carried M9.2 while the PM dispatched P2 to the same agent,
which replaced the window/session and forced a hand-over. The tool knew the agent's task and branch the whole time.
Now, before starting anything, dispatch reads `state/<agent>.env` (the task the agent was dispatched for), the board
row for that task and the branch the worktree is on. If that task is another id and it is not finished — no non-`FAIL`
review record, its branch tip is not an ancestor of the protected branch, and the board is not `done`/`closed`/
`dropped` — the dispatch is refused (before any window is touched) and the refusal prints the task, its board status,
the branch the worktree is on, why the task still counts as unfinished, and the two ways forward:

```bash
bash <skill>/scripts/team resume --agent dev            # finish what is already there (then review/merge)
bash <skill>/scripts/team dispatch dev T2.1 <brief> --force   # take the window over on purpose
```

`--force` is the explicit override: the dispatch output states what it covers (which task gives way) and
`state/watchdog.log` gets an audit line, so an intentional takeover is never silent. It covers **only** this refusal —
a worktree still parked on the old task's branch is refused by the branch-identity guard (F16), which is a different
problem: move the worktree to the new task's branch with git first. Two paths are deliberately not refused:
re-dispatching the agent's **own** task (that is `resume`, not stacking) and any previous task that is reviewed,
merged or decided by the board. When the state cannot be determined — no `state/<agent>.env`, an empty `task=`, no
worktree, a detached/unreadable branch — dispatch proceeds and prints one line naming the missing signal; it does not
guess. A dispatch whose id matches two briefs is refused for the same reason (`docs/team/tasks/<ID>-*.md`), with both
paths listed: clean up the briefs instead of letting glob order choose the scope.

### 4f. Dispatch warns that this seat burned its last round (or produced nothing)

Before a launch — `--print` included — dispatch prints a visible, non-blocking `⚠` line when either leg of the
seat's last round is judgeable and bad, and prints **nothing** when it cannot judge (silence, never a guess):

- **death leg**: the seat's latest record in `state/deaths.log` is classified `quota` or `balance` by the death
  reader; the warning names the classification, the source, the time and the raw evidence line (for example
  `weekly usage limit exceeded (403)`). Check the quota/balance, or move the seat to another model, before
  re-dispatching;
- **zero-output leg**: `state/<agent>.env` records the previous round's `sid` and the session file's size **at
  launch**; if that same file is still exactly that size, the round wrote nothing and the warning says so in the
  tool's own coarse vocabulary (`0 bytes ≈ 0 tokens`), naming the session file.

Both are hints: they never change the exit status, never block and never open a window by themselves. The size is
recorded *before* the worker can run, so bytes written during that round are never counted as the previous round's
output; a missing record, an unreadable file or an unparsable value keeps the leg silent. Read the line before
re-dispatching: a `quota` death usually means the next launch dies the same way, and a zero-output round usually
means the previous dispatch never got going — the same refusal repeats until its fix is applied.

## 5. git worktree errors

- `fatal: '<branch>' is already checked out`: that branch lives in another worktree. Find it with `git worktree list`,
  or use a detached checkout for verification (which is what `team review` does).
- A stale worktree lock: `git worktree prune`.
- Cannot remove it (dirty): run `git -C <wt> status` first, and only use `team teardown --purge --force` once you are
  sure nothing is worth keeping.

## 6. Merging and deciding "is it merged?"

- Before any merge, follow the daily skill's **Development merge authority**: a qualifying local development merge is
  covered by the implementation approval; remote push, PR/MR operations, closure and branch deletion each need their
  own authorization, and a project requiring forge-first delivery cannot be bypassed. Missing verification means have
  the same candidate independently verified; missing authorization stops before the operation. After the merge the
  original verifier checks the actual merged revision, the PM accepts, and required delivery conditions are met
  before `done`; the checks in this section only report what happened and prove neither a pass nor an authorization.
- After `git merge --squash` the task branch is **not** an ancestor of the protected branch, so `git branch --merged`
  cannot tell you anything. Trust the `BOARD.md` status plus the `reviews/<ID>.md` record, not ancestry. `roster` and
  `digest` go one step further for the **usual** squash case: when the branch tip's tree equals the tree of one of the
  last `TEAM_SQUASH_LOOKBACK` commits on the protected branch, they report "already merged (squash, same content)"
  and stop suggesting a push. It is a heuristic — an older squash, or one that also changed something else, shows up
  as `ahead N` again (the safe direction: the signal comes back, it is never suppressed silently).
- Product conflicts are not the PM's to resolve: a conflict in product files stops integration — do not narrow
  this to conflicts that need a further product or design decision. `git merge --squash` can leave conflict state
  behind; record every unmerged path with `git -C <root> diff --name-only --diff-filter=U`, stop integration, leave
  the candidate branches alone and record the blocker. The PM does not pick a side, regenerate files, reinstall
  dependencies, commit a partial resolution or patch product code, stage/commit conflict resolutions, regenerate a
  lockfile, or retry/abort as a workaround. An authorized worker reconciles on the task branch against the intended
  base, commits there, and the new candidate returns to independent review before authorized integration (record a
  blocker if no eligible worker has scope). The clean integration commit remains only for a conflict-free,
  independently verified branch.
- Before merging, the main worktree must be clean and on the protected branch — deliberately so: it stops an agent's
  dirty state from slipping into the merge commit.

## 7. forge (github / gitlab)

- `gh` 401/403: the PAT file path/permissions/scope. Merging needs `pull-requests: write`, which many PATs do not
  have. The 403 fallback (see `workflows.md` F) is a substitute route, not an authorization: use it only where the
  project permits it and separate authority covers each required step (local squash/commit, push, one comment,
  closing the PR); deleting the branch needs its own basis.
- GitLab 403: the token needs the `api` scope and at least the Developer role; if the MR target branch is protected,
  the Developer role may be unable to merge. Follow the same authorization boundary before any fallback.
- In every case the original verifier still checks the actual merged revision, the PM accepts, and required delivery
  conditions must be met before `done`.
- When using a real tool, inject on demand (`GH_TOKEN="$(< .gh-pat)" gh …`); do not `export GH_TOKEN` permanently and
  do not `cat` a token onto the screen or into a log.

## 8. A report does not match reality

- Symptom: the report says "tests pass", verification fails.
- Action: paste the failing output into the thread → send it back → add "you must reproduce the failing test first" to
  the brief.
- At the process level: `team review` must actually run the gates (do not fall into always passing `--no-gates`).
- The same agent making the same kind of mistake repeatedly: switch to a different model family for the independent
  verification, or make the acceptance commands copy-pasteable.

## 9. An agent crossed the boundary and edited someone else's directory

- Immediately `team say <agent> "stop: <path> is not yours, roll your change back (git checkout -- <path>)"`.
- Add an explicit ownership line to `OWNERSHIP.md`/the brief — most crossings come from a brief that did not say.
- If the crossing was already committed: reject it during verification and have the agent `git revert` it, or redo the
  branch.

## 11. Other known traps

- **The skill was not injected into the system prompt**: pi only writes skills into the system prompt when a tool that
  can read files (`read` or `bash`) is available. Running with `--no-tools` means not seeing the skill is normal, not
  a failed installation. How to verify: `bash tests/smoke.sh` or `bun tests/skill-load.mjs` (loads this skill through
  pi's own parser, zero model calls).
- **Where the inbox is really written**: the notify extension prefers the git main worktree (an agent's worktree has
  its own copy of `config.sh`), so inboxes always end up in the main worktree's `<docs>/inbox/`; if a log shows the
  root pointing at a worktree path, the extension is too old.
- **Suspect paths or a mismatched config**: run `team paths` first (it prints main_root / worktree / docs / session /
  pm_window).
- **`TEAM_PI_BIN`**: point it at an absolute path when pi is not on PATH (or when you want a fake pi for self-tests).
- **A live fixture sleeps instead of waiting for the state it asserts**: the same class has now cost M7.2, M7.5 and
  M9.7. A fixed `sleep` followed by one sample of `team_pm_state` (or of a log file) turns a nondeterministic
  transition into a fake red: §11b3's `attempts 行带决策证据` failed because a freshly recreated window was still
  `unknown:zsh` when the watch sampled it (the old `make_pm_idle` polled `pane_current_command` and then slept
  0.5 s), and §11i-D's squash heuristic lost one run in ~8. `tests/smoke.sh` waits with a deadline for the real
  condition instead (`pm_state_until`, `pm_state_until_not`, `wait_session_gone`, `wait_window_gone`,
  `d43_digest_until`) and names the last state seen on timeout. Two rules: when the condition involves a freshly
  created tmux pane, require it to **hold** (two samples ~0.5 s apart) — the instant right after `new-window` can
  report a false `idle:*` before the pane has exec'd its command; and never let the wait replace the assertion's
  failure path — a persistent regression must still be red, just later and with better evidence.

## 11. Keep-alive and liveness decisions

- **How "the PM is running" is decided**: only a **proof** counts (M6.5). The PM is running when either
  ① this tool started it and `state/pm.pid` still points at a live process whose cwd is inside the project, or
  ② the process in the PM window is the configured agent binary (resolved the same way `dispatch` resolves it:
  `TEAM_AGENT_BIN` > first word of `TEAM_AGENT_CMD` > `TEAM_PI_BIN`) and its cwd is in the project.
  Everything else is reported as `foreign:<cmd>` (the occupant's cwd is not this project: `team up` refuses to
  overwrite it unless `TEAM_REPLACE_FOREIGN_PM=1`) or `unknown:<cmd>` (cwd is inside the project but it is not the
  agent: a just-created pane, a `sleep`, an editor). `unknown` is **not** a PM, so it never suppresses starting one —
  `team up` replaces it and says so. `pulse status`, `ps`, `digest` and the monitor panel use the same proof, so
  no surface prints "the PM is running" without it.
  Why this is strict: the old rule ("the window exists and its foreground process is not a shell") reported a
  *just-created* pane — where `pane_current_command` is still `tmux` — as `running:tmux`. `team up` then printed
  "PM is running" without starting anything, `pulse status` repeated it, and the project's own smoke suite went
  from green to 7 failures after the machine restarted. Status is a promise: a liveness signal that is inferred
  instead of proven hides the exact failure the tool exists to surface.
- **A shell wrapper still counts as the PM**: `team_pm_state` looks at the pane's own process *and* its direct
  children and matches any word of the command line against the agent binary, so `bash /path/to/pi …`
  (or a Pi started through a login shell) is recognised as the agent. A child that is *not* the agent does not make
  the window a PM.
- **team up respawns the PM window's pane**: only when no PM is running there — an empty prompt (`idle`) or a
  non-PM process whose cwd is inside the project (`unknown`). Do not treat the PM window as a normal terminal; to
  start working manually, re-run the agent in that window or simply let the pulse bring it up.
  Note: the agent is the pane's own process (we `exec` it), so when it exits the pane closes and the window
  disappears — exactly the `missing` case the pulse reports (corresponding to the `TEAM_PULSE_REBUILD_TMUX`
  switch). After a successful start the pid is written to `state/pm.pid`, which is what makes a later
  "is it still alive?" question a fact rather than a guess (the read-only commands only read it).
- **Typing only happens when something is really running**: `say`/`notify`/the extension refuse when the target window
  sits at an empty prompt (otherwise the text would be executed by the shell as a command) and only write the inbox
  for the PM to read later.
- **What the pulse actually manages**: it recomputes the pending work on a timer (unread notifications / reports
  awaiting verification / board todo·wip / blocked / agents with an unfinished task that stopped), and **only wakes the
  PM when there is pending work** (nudge it while running; `pi -c` when it is not). With nothing pending it does
  nothing at all.
  It will not resume agents for you, does not create tmux sessions/windows (unless `TEAM_PULSE_REBUILD_TMUX=1`), and
  does not merge code.
- **The PM keeps being woken / does not want to be woken**: see [Standby](workflows.md#standby) for pausing ordinary
  Pulse wake-ups without losing the backlog.
- **Wake-up frequency**: every 15 minutes by default (`TEAM_PULSE_INTERVAL=900`, 300~3600 recommended); repeated
  reminders for the same pending work are limited by `TEAM_PULSE_NUDGE_GAP`. To go slower or faster, change these two
  values.
- **The PM was "woken twice"**: the instant notification at the end of an agent's turn (the notify extension) and the
  pulse's timed reminder are two different things — the latter is a fallback for unprocessed pending work. Handle
  or ack the pending work and it stops.
- **The pulse says "PM not found (missing) … run team up manually"**: the tmux session/window is gone (you closed
  the window, the machine rebooted) and by default it does not touch tmux. Fix it with `team up`; to have it handle
  this itself, set `TEAM_PULSE_REBUILD_TMUX=1`.
- **A stopped agent is not resumed automatically** (by design): the PM looks with `team resume --dry-run` and then
  resumes with `team resume`; a human can also do `team up --agents` to bring them along in one go.
- **The PM was starting and the pulse stayed quiet**: that is deliberate (M7.2). Between `respawn-pane` and the
  start's evidence, the PM pane is a shell running the start command, not a PM. `state/pm.pid.starting` marks that
  attempt and every surface reports `starting:<age>`; a tick that sees it logs `PM 正在启动 → 不重复拉起` and neither
  starts a second PM nor counts a restart (a second `respawn-pane` would kill the PM that was coming up, and the
  quota would count one start twice). If the window stays in `starting` for longer than `TEAM_PM_START_WAIT + 5s` the
  marker has expired — run `team up` again; `team pulse status` names the evidence (`pm.pid.starting` age and
  starter, or the recorded pid with its `proof`). The same applies to manual starts: `team up` refuses to respawn
  over a start that is still in flight and says so.
- **"PM restarted N times" but I only saw one restart**: `state/pm-restarts.log` has one line per **real** start
  (epoch, timestamp, evidence). Every attempt (successful or not) is recorded in `state/pm-start-attempts.log`; a
  failed or timed-out attempt is also logged in `state/watchdog.log` with `未计入配额` and consumes no *restart*
  quota, so the restart count is a fact and not a count of attempts. The hourly limit (`TEAM_PULSE_MAX_RESTARTS`)
  applies to the attempts file too — a loop that keeps respawning without ever confirming is refused, and the warning
  names both numbers. Read `watchdog.log` for the decisions and `state/pm.pid.starting` for an attempt that is still
  in flight.
- **The PM keeps crashing**: the automatic-restart quota (`TEAM_PULSE_MAX_RESTARTS`, default 5/hour) stops it and
  warns, so a crash loop cannot drag the machine down; look in `state/watchdog.log` and the PM window output for the
  cause first (common: model quota exhausted, a config typo, a missing dependency).
- **The pulse window of the tmux backend was closed**: reopen it with `team pulse up`; `team pulse logs`
  shows a screen snapshot; when the lower half of the monitor says "no node/bun/tsx on this machine: skipping the agent
  activity stream" → install node or bun (the team status part is unaffected).
- **The pulse itself stopped**: `team pulse status` shows whether the window is still there; `team pulse up`
  rebuilds it (there is only one backend, so there is no container to inspect).
- **Everything is silent after a machine reboot**: the tmux server and its windows are gone → `team up` restores both
  (PM window + pulse window) in one shot; `team pulse up` can start the pulse alone as well.
- **`ExecStart`/script permissions**: this skill is always invoked as `bash <path>` and does not depend on the
  executable bit (but `scripts/team` is still +x, and `team smoke` checks it).

## 11b. A seat window is a corpse (the pane died, the window stayed)

Since P55, `dispatch`/`resume` windows keep their pane after the process in it exits — including a SIGKILL — so the
seat's last screen and tmux's exit evidence survive the death. Reading such a seat:

- **The four seat conditions** (`team roster`, `team status <ID>`, and the machine agents block):
  `running` (an agent is proven alive in the pane — the M6.5/M37 proof rule, unchanged), `exited` (window and pane
  alive, no agent — `team resume --agent` continues it), `dead` (the pane is dead, the window is its corpse; roster
  shows `▲ 已死 signal=9`-style with the evidence inline), `absent` (no window). A dead pane is **never** reported as
  running, and `team say` to it does not press a single key — the message lands in `docs/team/inbox/<agent>.md` and
  the output says the seat is dead.
- **Since P210 the proof rule itself (not only this reader) refuses the two shapes that used to read as "running"**
  (they are the same verdict everywhere: `team resume`, the "stopped agent" pending count, the P109 "the seat is
  still working" suppression): a **corpse** pane (its `pane_pid` is a stale number the kernel hands to some other
  process — this host wraps its 4M pid space in hours, so that number can well belong to a live `pi`), and a pane
  whose **foreground command is a bare shell** (then only a *direct child* counts as the agent — the dispatch harness
  shape `bash ─ kind:pi` still proves a live seat). The 2026-10-03→04 P103 was missed for 26 hours exactly because a
  corpse pane read as `running` and the patrol therefore kept saying "nothing to do".
- **Where the scene comes from** (`team status <ID>` prints it labelled with its source and time): the retained corpse
  pane read with its scrollback (`capture-pane -p -S -` — the visible screen alone can lose the last line), then
  `state/dispatch-<agent>-pane-dead.txt` (captured when a later dispatch replaced the corpse), then
  `state/dispatch-<agent>-tail.txt` (captured by the harness when the agent exited; read as the last
  `TEAM_AGENT_SCENE_LINES` lines **after trailing blank lines are trimmed** — a capture ends with the pane's empty
  lower half — and a file with no non-blank line says `来源里没有可读内容` instead of printing an empty block). Bounded by
  `TEAM_AGENT_SCENE_LINES` (default 40); `0` means no scene block by configuration (the section says so in one line —
  `按 TEAM_AGENT_SCENE_LINES=0：不打印画面` — and reads none of the three sources, instead of letting `tail -n 0`'s
  immediate exit give the writer SIGPIPE and abort `team status` at rc=141, P88's F1).
- **`signal=9` vs `status=<n>`**: tmux's evidence tells you *how* the pane died — `signal=<n>` means the process was
  killed by that signal (9 = SIGKILL, typically the OOM killer or an operator), `status=<n>` means it exited with that
  code on its own. One of the two is always empty; whichever tmux knows is the one shown.
- **A kept window is not an anomaly**: after `team close <ID> --keep-window` the seat's recorded task is cleared, so
  digest/doctor/pending stop naming it as an abnormal exit while roster still shows its honest condition.
  `team teardown --agent <agent>` removes the corpse like any other window.
- **Why the seat died** (`team status <ID>`, `team digest` [1] and the panel agents block also carry this): the same
  scene reader's bounded tail plus the newest pi session JSONL for the seat's worktree is classified into a closed
  set — `quota`, `balance`, `rate_limit`, `window`, `auth`, `normal`, `unknown` — with the source (`pane`/`session`/
  `recorded`) and the raw evidence line. A category needs both an error frame and the category's wording (prose does
  not classify); missing evidence is `unknown` (reported, never invented); a clean exit is `normal` (silent); the
  cause belongs to the **current** launch only (a restart never inherits the old one); and the patrol records the
  death in `state/deaths.log` and knocks exactly once per abnormal death (standby defers instead of losing it).
  `TEAM_DEATH_SCAN_LINES` (default 40) bounds the pane-side tail.
- **Why the PM window has no retention**: the PM/pulse windows deliberately do **not** get `remain-on-exit` — if the
  PM pane dies, its window disappears and the pulse's liveness check restarts it fresh, instead of leaving a corpse
  that the auto-restart would mistake for a live PM. Retention is for seats a human has to read; supervision is for
  seats the machine has to restart.

## 12. General Pi traps

- **A test conclusion must come from a real run of this round**: put the command and the tail of its output into the
  report, and the assigned non-implementer verifier re-runs it; the PM reviews that evidence.
- Type-only imports (`import type`) are mandatory in projects with `verbatimModuleSyntax` and the like — such project
  rules belong in `AGENTS.md`, otherwise weaker models trip over them again and again.
- Screen scraping is unreliable (TUI refreshes/line wraps), so never treat tmux scrollback as evidence; reports and
  logs are.
- A long task with no progress: have the agent drop a status line into the report every 30 minutes, or ask for
  progress with `team say`.
- Strong models are slow and quota-limited: run one at a time (`TEAM_MODEL_LIMITS`), and do not dispatch two at once.
- **The `/team` slash command does not appear** (the project-local `/team` extension): run `team doctor` and read its
  `/team 扩展安装` row — `team init` repairs a missing entry, `team init --force` a drifted one (a symlink to another
  source, or a copy whose bytes differ) — then type `/reload` in Pi. It is installed in the main worktree only, so a
  worker worktree legitimately has no `/team`; `--no-skills` also leaves it out on purpose.

## 13. team doctor fails on a required dependency

New projects recommend Magic Context in both workflows. An existing configuration with an absent or empty
memory key still requires it. Missing requirements fail `doctor`; bootstrap and dispatch warn without blocking.
OpenSpec projects require the CLI and spec root by default. Under a saved `brief` workflow OpenSpec is not required and its rows report that choice without repair
warnings; a temporary `TEAM_REQUIRE_OPENSPEC=1` runs both OpenSpec checks once for that command.

| Symptom (check label) | Fix |
|---|---|
| PM memory: Magic Context not detected | With `require_magic_context` at 0 in `team paths`, continue from [project records](memory.md). At 1, check `TEAM_PI_SETTINGS_FILE`, install with `pi install npm:@cortexkit/pi-magic-context` if authorized, or use `TEAM_REQUIRE_MAGIC_CONTEXT=0` for one command. This only changes the diagnostic |
| A version appears but recall fails | The check reads package metadata, not running tools. Use the project records; neither a version nor the installed-plugins list proves access to history |
| the OpenSpec CLI check cannot resolve the binary | install the OpenSpec CLI and put it on `PATH`, or set `TEAM_OPENSPEC_BIN` to its absolute path; `TEAM_REQUIRE_OPENSPEC=0` downgrades it to a warning |
| the OpenSpec spec-directory check reports a missing `openspec/` | run `openspec init --tools none` in the project (the spec root is `TEAM_SPEC_DIR`, relative to the main worktree). For an `openspec` project with `TEAM_REQUIRE_OPENSPEC=0`, warnings do not exempt change-less briefs from spec anchors or changes from archive checks |
| setup, dispatch, resume, Pulse or lists stop on a `config.json` pair/format error (missing pair file, stray JSON beside a legacy main, malformed/escaped/extra-key JSON) | the tool refuses before running commands or windows; do not create, rewrite or delete `config.json` to switch workflow and do not use `--force`. PM checks the original pair and provenance, restores the verified original files (and unsets any inherited `TEAM_CONFIG_FILE` pointing to another Git project) and re-runs |
| commands stop on a `TEAM_SPEC_WORKFLOW` assignment inside `config.sh` | `TEAM_SPEC_WORKFLOW` is not a configuration key (removed from schema and template; `team config set` refuses it as an unregistered key) and is ignored for workflow. Workflow comes only from the main `.pi/team/config.json` pair — remove stale hand-added lines only if authorized for general cleanup, never to switch workflow |

## 13a. Smoke, test or perf points to source instead of running

An ordinary npm installation does not carry Teamsmith's maintenance suite. The doctor's `perf suite` row therefore
shows the source route as a normal result, not a reinstall instruction. Project verification is unchanged:
`team review` runs the project's own configured checks.

To maintain Teamsmith, use the source matching the installed version and run from its root:

```bash
bash skills/teamsmith/scripts/team smoke
bash skills/teamsmith/scripts/team perf --container   # request the reference container; check the reported environment
bash skills/teamsmith/scripts/team perf --host        # non-reference host readings
```

`--container` requests the reference environment; if it is unavailable, even a successful host fallback is
non-reference. Use the environment named in the output, not the option alone (§24).

The smoke, test and perf commands return nonzero without downloading or substituting a suite when their target is
absent. An old project script that calls a removed installed test path still fails as written; its owner migrates
that reference by following [migration.md](migration.md) §5a. Do not replace the project's checks with Teamsmith
smoke.

## 14. The PM does not come up with my CLI

`team up` — and the pulse's restart path — starts the PM with `TEAM_PM_CMD`, or with the built-in Pi command
when that key is empty. That key is part of the same internal seam (frozen) — reserved for a possible future
non-Pi adapter, no compatibility promise — so the rows below are maintenance diagnostics, not a support offer.
A custom PM CLI that refuses to start almost always fails in one of these places:

| Symptom | Cause / fix |
|---|---|
| `TEAM_PM_CMD` is rejected with an unknown-placeholder error *before* anything is started | the template uses a token that is not a PM placeholder, or a near-miss such as `{ cwd }`. The PM set is `{cwd}` `{session_id}` `{model}` `{provider}` `{prompt_file}` `{prompt}` `{skill_dir}` `{extra_args}` `{resume_args}`; `{notify_ext}` and `{summary}` are **worker** placeholders and are rejected here |
| the error says the template is blank or multi-line | an adapter template is exactly one non-blank line — the second line would be executed as its own command by the window shell |
| `找不到 PM 可执行文件：<word>` ("cannot find the PM executable") | `TEAM_PM_BIN`, or the template's **first word**, does not resolve on *this* shell's `PATH`. The first word must be a bare executable name: no quotes, no `VAR=…` prefix, no `cd … &&`. A bare name that *does* resolve is fine — teamsmith renders the absolute path into the window command (see the next row) |
| `team up` says `PM 已启动` but the window shows the CLI's own error and `state/pm.pid` stays empty / dies | the CLI started and exited (unknown flag, missing auth, model not available). Read `state/pm-launch-failed.log`: the tool writes the window's last output, the rendered command, the resolved executable and the CLI's exit code (e.g. `exit : 7`) on the failure path, and `team up` then exits non-zero. The window is **not** killed any more, so the CLI's own error stays visible in `tmux attach -t <session>`; the briefing that was passed is `state/pm-prompt.md`. Reproduce the command by hand: `bash -c '. <skill>/scripts/lib/common.sh; team_load_config; team_pm_launch_cmd <main>/.pi/team/state/pm-prompt.md <main>/.pi/team/state/pm.pid.spawn'` in the project root, then run it in a shell |
| `team pulse status` reports `unknown:<cmd>` for the PM window right after a manual start | the foreground process is neither a shell nor the PM binary. Check that `TEAM_PM_BIN` names the CLI you actually ran; a wrapper that starts the CLI as a **child** (no `exec`) is reported this way — see the wrapper caveat in `references/agent-adapters.md` §2. A wrapper that `exec`s the CLI is fine: `team up` then reports `proof=spawn` |
| `team up` cannot find the CLI even though it works in your shell | it is a bare name that resolves on **your** `PATH`, so the tool renders the absolute path it resolved to and the window uses that — nothing to do. If it renders nothing absolute (the name is unresolvable here), set `TEAM_PM_BIN` to an absolute path |
| `team up` exits non-zero and `state/pm-launch-failed.log` says the CLI exited immediately | that is the honest report of a failed start (the window's login shell `PATH` is not your interactive `PATH`; an unknown flag/auth error is the CLI's own). The file also holds the first non-blank lines of the window, so `state/pm-launch-tail.txt` and the pane stay readable |

## 15. A restart lost the PM's context

The PM only continues its previous conversation if its CLI is told to; teamsmith never guesses on the PM's behalf.

| Case | What happens | Fix |
|---|---|---|
| built-in Pi, `TEAM_PM_SESSION_ID` empty | `pi -c` continues the previous session in the main worktree — history kept | nothing (this is the default) |
| built-in Pi, `TEAM_PM_SESSION_ID=<id>` | that session id is continued (`--session-id <id>`) | keep the id stable per project |
| custom `TEAM_PM_CMD`, `TEAM_PM_RESUME_ARGS` empty | the restart is a **fresh** session; `team up` says `这次启动**不延续** PM 的历史上下文` and points at `docs/team/**` + `team inbox` | accept it — the durable record *is* the handoff, and the briefing starts with `team digest` — or configure the resume arguments (next row) |
| custom `TEAM_PM_CMD`, `TEAM_PM_RESUME_ARGS` set but the template has no `{resume_args}` | the arguments are **not** passed; `team up` reports `lost:… 没有 {resume_args}` | reference the placeholder where the CLI expects it, e.g. `TEAM_PM_CMD='codex {resume_args} {prompt}'` (for codex: `TEAM_PM_RESUME_ARGS='resume --last'`) |
| the CLI has its own session store and you restored that instead | teamsmith's `{session_id}` is *teamsmith's* dispatch id, not the vendor's session id | keep using the vendor's own resume flag as above; `team thread <agent> "…"` and `docs/team/**` stay the portable handoff |
| you want a **new** conversation this once (e.g. to leave the init session behind as the kickoff record) | `team up --fresh-pm` skips every continuity path for this launch: built-in Pi drops `-c` **and** `--session-id`, a custom template renders `{resume_args}` empty. It is the highest priority for that launch (`TEAM_PM_SESSION_ID` / `TEAM_PM_RESUME_ARGS` do not apply), it is never written into the config, and the old session file stays in history | run `team up --fresh-pm`; `team up --print` shows `会话判定：fresh:--fresh-pm（…）` and the exact command (no `-c`) before you commit to it |
| `team up` prints `检测到同目录（…）还有 N 个活着的 pi 会话：pid …` | a session whose cwd is the main worktree is still running — most often the `teamsmith-init` conversation, which lives in exactly that directory. The default `-c` would continue *its* session file from a second process (two writers, history can overwrite itself). The probe is read-only and does **not** block the start | exit that session first, or start the PM with `team up --fresh-pm`; the warning is advisory, so `team up` still starts the PM |

`team up --print` never starts anything: it prints the briefing, then `会话判定：<fresh:…|continued:…|lost:…>` and the fully rendered launch command, so "will this continue the old conversation, and with which flags?" is answerable without touching tmux.

## 16. The panel (`team monitor`) does not start, or looks wrong

The panel is a committed Ink bundle (`scripts/panel/panel.js`) run by a JavaScript runtime. Four things explain
almost every report:

| Symptom | Cause / fix |
|---|---|
| `team monitor` exits non-zero with `缺少 JS 运行时` / `JS 运行时版本过低`, and `team pulse up` refuses to create a window | **No runtime is a hard failure, not a degraded panel** (an empty panel reported as success is the false green this project refuses). Install `node` ≥ 20 or `bun` ≥ 1.3, or point `TEAM_JS_BIN` at an absolute path. `TEAM_REQUIRE_JS=0` only downgrades the `team doctor` row — the panel still needs a runtime in every mode |
| `team doctor` fails with `JS 运行时` but `node --version` works in your shell | the window/shell `PATH` is not your interactive one (a runtime installed under `~/.bun/bin` is the usual case). Set `TEAM_JS_BIN=/absolute/path/to/node` (or to bun); `team paths` prints the resolved `js_runner` |
| the activity column appeared and the layout looks more crowded than before | this is the one deliberate default change of the panel rewrite (v1.38.0): `TEAM_MONITOR_ACTIVITY` now defaults to `1`. `team monitor --no-activity` switches it off for one run in either mode. Exported `TEAM_MONITOR_ACTIVITY=0` changes the text/JSON default; without an explicit flag the interactive console uses `activity` in `state/panel.conf` instead. Turning the column off restores the pre-v1.38.0 layout exactly |
| the panel renders nothing useful in a plain terminal, a pipe or a `less` session | `TEAM_MONITOR_UI=text` forces the plain-text frame (no escape sequences, no screen clear); stdout not being a TTY already selects it automatically. `team monitor --print` is the same frame as a one-shot observer, and `team monitor --json` is the machine-readable form |
| you edited something under `scripts/panel/src/` and the panel did not change | the sources are never on the runtime path — `panel.js` is what runs. A maintainer rebuilds it with `bun install --frozen-lockfile && bash skills/teamsmith/scripts/panel/build.sh` (needs the network and Bun ≥ 1.3), then commits the regenerated bundle. `node skills/teamsmith/scripts/panel/panel.js --version` and the bundle header name the pinned versions and the build command, so a stale artifact is visible without rebuilding |

## 17. A long task (a gate, a build) has nobody to tell when it finishes

`TEAM_GATES` on a real project can take tens of minutes. Run it inside the agent's turn and the turn is occupied;
walk away and nobody knows it finished. A run **selected** for a known diff is much cheaper: `bash
skills/teamsmith/tests/smoke.sh --paths <path…>` runs the sections that path affects and lists the ones it did not run
(see [protocol.md](protocol.md) §9b-2) — the *full* suite is still the delivery/review gate.

**Lane 0 · the team's own lane (default on the built-in Pi paths, nothing to install).** Both the worker and the PM
Pi commands load `extension/team-bg.ts`, which gives the session `team_bg_run` / `team_bg_wait`: a detached job
with a bounded `state/bg/<id>.log`, exactly one merged wake-up per batch of finished jobs, silence for harvested
jobs, and one `settled-with-unharvested=<n>` line per turn end in `state/bg.log`. Runbook:
[workflows.md](workflows.md) §E2. There are two lanes, and both ship with teamsmith — the skill never asks anyone to install a third-party plugin.
When the team lane is not available (a custom adapter without `{bg_ext}`), use the tmux-window lane:

| | Lane A · the team's own background lane (`team-bg`) | Lane B · a background tmux window |
|---|---|---|
| What runs | the **agent** starts the job, ends its turn, and is woken when the job exits | the PM starts the command in a dedicated tmux window and reads the tail — or the runner writes one inbox line (`team notify pm --from <agent> --from-file <file>`) when it is done |
| Who gets woken | the bundled extension wakes the agent session that started the job | the PM looks at the window / reads the inbox |
| Cost | none — the extension ships with the skill | one window, no dependency |
| Watch out | the four rules below are what the extension enforces | a stray window is easy to lose: name it, and make it print a one-line verdict at the end (`echo "GATES rc=$? <ID>"`) |

`team doctor` reports which harness this project runs (`harness`) and which plugins the project already carries —
that second row is labelled `已装插件 packages` and is **information, never a recommendation**. The separate PM
memory check follows the project's own policy.

Four rules the background lane has to enforce. They come from the failure modes the ecosystem's background-job
extensions wrote down in their issue trackers:

1. **The agent must start the job.** A job a human starts directly does not wake a model turn when it finishes; only
   an agent-side start wakes the agent that is waiting for the result.
2. **Merge the notifications.** Several jobs finishing together must arrive as one notice; one notice per job means
   one extra turn per job.
3. **Deliver when idle.** The completion notice must land when the agent has no tool call in flight (a
   `followUp`-style delivery), not in the middle of one.
4. **Already harvested → say nothing.** If the agent waited for the job, it already has the result; notifying again
   spends a turn on information it has.

That is why the lane is implemented in-house (no third-party package on the team’s critical path), with an
explicit harvest ledger under `state/` (`state/bg.log` + `state/bg/<id>.log`): the rules have to be enforced by the
code that owns the jobs, not by convention.

## 18. tmux isolation: the gate, the "fake isolation" shapes, and the container rule

Every PM/worker window puts `scripts/shim/tmux` first on `PATH` (M36; the grant model was rebuilt in M67). The
shim logs every call to `state/tmux-calls.log` (time, resolved socket, `TMUX`/`TMUX_TMPDIR`, argv, pid/ppid/cwd,
action) and **decides a destructive call by the object it targets**: on the **default socket**
(`/tmp/tmux-<uid>/default` — the server every project on the machine shares) `kill-server` and `kill-session -a`
are always refused (exit 64), and `kill-session`/`kill-window`/`kill-pane` run only when the effective `-t` (last
one wins; `-t x` and `-tx`) names a session that is literally the caller's own `TEAM_SESSION` **and** that identity
is bound to the caller (`TEAM_ROOT` or `TEAM_MAIN_ROOT` resolves to the caller's cwd or an ancestor of it).
Everything unprovable is refused. **No environment variable grants anything**: `TEAM_ALLOW_DESTRUCTIVE_TMUX` is
retired — the shim does not read it, the CLI no longer exports it, it stays in the settings schema as a
non-writable tombstone, and `team doctor` names the residue when a running server's global environment still
carries it. The single in-band escape is the argv token `--teamsmith-allow-destructive`, placed **before** the
subcommand: it is consumed and stripped before the exec, never exported, and logged `act=explicit-flag` (after the
subcommand the same word is data, e.g. a `send-keys` payload). The actions are exactly `pass`, `allowed-owned`,
`refused` and `explicit-flag`. Read-only commands are never refused.

That log is a **traffic record**, not project ledger state: its content is the caller's own argv and resolved
socket, so the gate's fixture-trace scan (`real_ledger_hits` in `tests/smoke.sh`) excludes exactly that path — a
fixture's session name recorded there is the log doing its job, while every other file under `state/` (and every
name-sharing sibling, e.g. `state/tmux-calls.log.1`) stays in scope. The scan's second exclusion is the gate's
background-job logs, and it is exact too: only **`.pi/team/state/bg/**`** is out — a `bg/` directory anywhere else
(`docs/team/inbox/bg/`, `state/nested/bg/`) is ledger state and is named. The log is bounded: past 2000
call lines the oldest are dropped and the newest 1000 stay, and when that happens the surviving file's **first
line** is a rotation marker `<ISO time> · rotation · dropped=<N>` — the cumulative number of call lines no longer
in the file, counted from the last marker whose `N` was readable — so a call missing from the log can be told
apart from one that never happened. The marker is not a call line (it carries no `act=`), it does not count toward
the 2000-line bound and it never survives the next rotation; when a marker's `N` cannot be read (empty,
non-numeric, or too large to parse back without overflow) the count restarts at zero — the gate never writes a
number it did not read back.

The gate models tmux's **real** resolution, fallbacks included (tmux 3.7: the socket template is the path list
`$TMUX_TMPDIR:/tmp/`, each item env-expanded and `realpath()`-ed, the first usable item wins — M41 measured the
whole matrix). So "I set `TMUX_TMPDIR`" is *not* isolation by itself:

| what the command says | what tmux really does | verdict |
|---|---|---|
| `TMUX_TMPDIR=<dir that does not exist>` with `kill-server` | silently falls back to `/tmp/tmux-<uid>/default` | **fake isolation** — this kills the shared server; the gate refuses (`exit 64`) and names the reason (6th death, 2026-09-19) |
| `TMUX_TMPDIR=<a regular file>` (or a dir with no room to `mkdir`) | errors out before creating a server (never falls back) | no private server either; the gate conservatively refuses — `mkdir -p` the directory |
| `TMUX_TMPDIR=<existing directory>` | `<dir>/tmux-<uid>/default` | real private server; the gate passes it (`act=pass`) |

The safe incantation for destructive tmux work on the host is exactly:

```sh
env -u TMUX -u TMUX_PANE TMUX_TMPDIR=<a directory you already mkdir -p'ed> tmux …
```

Two hard rules follow (2026-09-19: the 6th and the 8th default-server deaths):

1. **Destructive fixtures and probes go into the container**:
   `bash skills/teamsmith/tests/container-tmux.sh -- <cmd>`. The host socket directory is not mounted inside, so an
   unisolated `kill-server` cannot reach the host by construction. On the host only the "private directory already
   `mkdir -p`ed" shape above is allowed, and it must go through the shim's `PATH`; a fixture that probes a
   **refusal or an allowed-owned verdict** against the default socket pins `TEAM_TMUX_REAL` to an argv-recording
   stub, so a wrong verdict executes a shell script and never a server (M67).
2. **Never call tmux by absolute path for anything destructive.** The gate is a `PATH` executable: `/usr/bin/tmux
   kill-server` bypasses both the log and the refusal (the 8th death was exactly that, with an uncreated
   `TMUX_TMPDIR`). `tests/tmux-lint.pl` reds any literal absolute-path mutating call, even when it carries `-L/-S`
   evidence. `command tmux` / `env tmux` are **not** bypasses (they still resolve through `PATH`); a variable holding
   the resolved real binary (`"$REAL_TMUX"`, `${TMUX_BIN}`) is the intended exception and is judged by the normal
   isolation rules.

### 18.1 The gate's own precondition (P162): prove isolation before any destructive call

The rules above are the *product's* gate (the shim). The suite had the same hole in its own fixtures: on
2026-10-02 the shared server died four times, each death overlapping a gate run, while our tmux audit showed zero
kill-class calls — the shape of a fixture whose private socket silently did not take effect. So the suite now
proves before it acts.

`tests/lib/tmux-iso.sh` decides exactly three conditions:

1. **The target path exists and belongs to this run** — `TMUX_TMPDIR` is an existing directory (or the `-L` name
   makes the socket private while the directory is `/tmp`), the socket path is within the AF_UNIX limit of 107
   bytes, and with `--own-root` the path is under that root; a live server's socket file must be present.
2. **The socket tmux itself resolves is that one** — observed with `display-message -p '#{socket_path}'`; when no
   server is up, the path the real tmux names in its own `error connecting to …` / `no server running on …`
   message. The proof is about the path a kill would hit, not about server liveness (a teardown often runs after
   the last session is gone).
3. **It is not the shared default** (`/tmp/tmux-<uid>/default`) and not the caller's own default socket.

Any failure is a **hard stop**: one loud line, one audit line (section, which condition, the actual socket), the
section recorded as `SKIP（前置不成立：…）`, `exit 2` — and the destructive call never runs. There is no bypass:
`--force` and every `TEAM_*` variable are ignored (`TEAM_TMUX_ISO_LOG` only moves the audit line). In
`tests/smoke.sh` a `tmux()` wrapper routes every in-process `kill-server`/`kill-session`/`kill-window`/`kill-pane`
through it (non-destructive calls pass through unchanged), `0c`'s isolation self-check became a precondition, the
`EXIT` trap's teardown uses the soft form (loud refusal, never `exit` inside a trap), and the fixtures
(`pm-box-real.sh`, `flip-*`, `panel-*`, `death-cause.sh`, `lib/tmux-cap.sh`) use the same library.

Section `0h` pins the falsifiable sides: `TMUX_TMPDIR` pointing at a nonexistent directory (the #1250 fallback
shape), a socket path over 107 bytes, the reverse leg (normal isolation → a real private `kill-server`), a shadow
mutation that forces the predicate true (the red sides must stop firing), no-bypass probes, and a nested smoke on
a deep `TMPDIR` that hard-stops in `0c` and records that section as `SKIP`. `tests/container-tmux.sh` is
deliberately untouched: its destructive calls run inside the disposable container, which is isolation by
construction.

What to do when you hit it: read the audit line (it names the actual socket), `mkdir -p` the directory you meant,
and pass `--own-root`/`--caller-tmpdir`; never work around the stop by exporting a variable — that path does not
exist.

## 19. A command refuses because of an inherited identity ("the directory owns the identity")

`team` derives the project from the directory it runs in (`--root <dir>` if given, otherwise the cwd): root = the git
worktree, main worktree = its git common dir, project name/session = that project's config. Inherited `TEAM_*`
identity variables (`TEAM_ROOT`, `TEAM_MAIN_ROOT`, `TEAM_PROJECT`, `TEAM_SESSION`) never win over that silently.

Two real incidents on 2026-09-19, same shape: a shell carried **this** project's identity while sitting in another
project's directory. `team up` was refused after resolving the wrong project (the guard held, but the user had to
clean their environment), and a pulse started that way rendered **this** project's board inside the other project —
no guard, no warning, silently the wrong project.

What you see today, and what to do:

| Symptom | Cause / fix |
|---|---|
| `身份冲突被拒：当前目录属于 'X'，而继承的环境指向别的项目` and a refusal to run | the inherited identity names another project. `env -u TEAM_ROOT -u TEAM_MAIN_ROOT -u TEAM_PROJECT -u TEAM_SESSION team <cmd>` — or `cd` to the project you actually mean. Read-only forms (`team paths`, `--print`, `--dry-run`, `status`, `inbox`, …) always resolve by the directory and print the mismatch instead of refusing; `TEAM_ALLOW_FOREIGN_IDENTITY=1 team <cmd>` runs anyway and records it in `state/watchdog.log` |
| an agent inside its worktree was refused, or `team notify` stopped working in a worker window | it should not: a **sibling worktree of the same project** (the PM's main-worktree `TEAM_ROOT` with a cwd inside `.worktrees/<agent>`) is not a mismatch — the check compares projects (git common dir), not paths |
| a panel/pulse renders another project's board, or `team pulse up` puts the window in the wrong session | fixed by the same rule: windows started by the CLI carry the **destination** directory's identity, and the panel strips inherited identity variables from every child it spawns. If you still see a foreign board, read the panel's own one-line warning (stderr of the pulse window, plus `state/panel.log`) — it names the ignored value |

## 20. The same inbox wake arrives twice (replayed messages)

**Symptom**: an agent (usually the PM) gets the same “N new team message(s)” wake more than once within
seconds, and `state/inbox-watch.log` shows consecutive `wake n=42 …` lines with identical `kinds=` while
`total=` jumps by the whole batch each time.

**What happened**: the watcher's spool (`state/inbox-watch/<key>.wake`) **shrank** underneath it — something
outside the repo truncated/rewrote/replaced the file (an editor save, a sync tool, a manual cleanup). Every
in-repo writer appends (`>>`), so a smaller file is always external. Before M43 the watcher answered a shrink
with a silent `offset = 0` and re-read the whole file: one external rewrite = one full replay.

**Since M43/P81** this is bounded and auditable, and repeats are impossible: the shrink itself gets a ledger
line, a rescan from 0 drops anything the **delivery journal** (`state/inbox-watch/<key>.deliver`) already
covers (that journal, not `<key>.seen`, is the durable memory — recorded *before* every send and surviving
restarts), genuinely-new lines are capped to the last `TEAM_INBOX_WATCH_REPLAY_MAX` (default 20) with the
skip counts stated in the wake text, and an all-replay rescan sends **no wake** at all. `total=` counts
real deliveries only. Semantics, journal format and the full counter list:
`references/agent-adapters.md` §4a.1 / §4a.1c.

**If you still see duplicates**: check the ledger for `spool shrink` / `rescan` / `replay suppressed` lines —
they tell you exactly what was re-read, suppressed, and delivered. No such lines + duplicates = a second
watcher is registered for the same target (look for two `started target=…` lines without an intervening
`stopped`, i.e. a zombie session that never logged its shutdown) — or the duplicate came from the session
side (a queued `followUp` copy presented late). **The wake text tells them apart**: each wake prints its own
`#<seq>` and every row carries the source line's absolute time and its identity. Two rows with identical
payload text but different ids/source times are two distinct lines (the pulse's re-nudge shape); an
identity seen twice in the wake texts is a replay you can name and prove from the journal file.

**“Was it actually delivered?” is now a file question (P81).** Read
`state/inbox-watch/<key>.deliver` next to the wake's `seq=`: `sent seq=<n>` means the session API accepted
that wake, `failed seq=<n>` means the message never entered the session (it is retried once per tick, until
the freshness horizon), and `intent seq=<n>` with neither means the outcome is unknown — the line is **never**
re-sent (ledger `inflight assumed n=`), so if you see no `sent`, treat the wake as unconfirmed and re-read
the durable inbox line instead of waiting for a second doorbell. The other journal counters an operator may
meet: `deliver blocked` (the journal could not be written → nothing was sent, by design), `torn tail` (a
crash in the middle of a record → unknown outcome, never re-sent), `recovery n=` (a previous session read the
line and died before sending → exactly one recovery wake), `unprovable n=` (the identity is older than the
journal's compaction floor → never woken again), `replay suppressed n= reason=<normal|rescan>`,
`retry stale=<n>`, `baseline swallowed n=` and `journal compacted … floor=`. Anchor docs and the exact record
shapes: `references/agent-adapters.md` §4a.1c.

**A repeated shrink with nothing delivered is a defect, not a busy spool.** When the ledger shows
`spool shrink …` again and again while `rescan … deliver=0`, the offset is not converging — that is the
2026-09-19 shape (a byte-wise preview cut writing an invalid line, plus a decode→re-encode offset that
overshot the file size by one byte). The invariants that make it impossible are in
`references/agent-adapters.md` §4a.1b; if you see the pattern again, treat it as a bug in the watcher's offset
arithmetic, not as "the spool is being rewritten".

**Lines that are too old do not wake you — on any path.** The durable inbox file keeps them; the wake is
skipped (`classify stale=<n> …`, and a *recovered* line that has since gone stale is counted `stale=1`, not
`recovery=`). `TEAM_INBOX_WATCH_STALE_SEC` (default 900) sets that horizon.

## 21. pi announces a new version → the input box reads as BUSY

**Symptom**: a PM/worker Pi pane is idle with an empty box, yet `team notify` (or a drained `team draft send` /
ordinary queued message) reports **`queued`**
(the message lands in `state/outbox/` instead of the box), and the real-pi fixture says so:

```
✗ M28 容器里跑真 pi 体检：输入框判据 + 收回在真实现场成立（找不到 [RETRACT=ok]）
✗ M28 容器里跑真 pi 体检：空闲空框被判 EMPTY（没被误判成忙）（找不到 [verdict=EMPTY]）
```

The fixture's frame shows why — three lines of chat chrome sit **above** the box:

```
────────────────────────────────────────────────────────────   ← banner DynamicBorder
 Update Available
 New version 0.86.0 is available. Run pi update
 Changelog: https://pi.dev/changelog
────────────────────────────────────────────────────────────   ← banner DynamicBorder
────────────────────────────────────────────────────────────   ← the real box top border
 deepseek-flash  Deepseek  max                                  ← hint row (inside the box)
────────────────────────────────────────────────────────────   ← box bottom border
```

**Cause** (real, not a fixture flake): pi's update banner is drawn into the chat container with
`DynamicBorder`, which renders **the same thing as the box borders: one full-width row of `─`, equal in
width to the pane**. The reader anchors the box by taking the **highest** equal-width `─` row above the
cursor (deliberately conservative: a draft may draw an equal-width rule *inside* the box, and treating that
as the top border would exclude the draft → empty → paste into a non-empty box). With a banner present the
highest row is the banner's opening border, so the box becomes everything down to the bottom border: its
content is the banner text plus the box's own top border → `BUSY` → queued.

**Since M45** the two measured banners are recognized and excluded from the geometry (and from the transcript
the delivery confirmation searches): the block is only accepted when the opening `─` row is followed by the
paired header lines (`Update Available` + `New version … is available. Run pi update`, or
`Package Updates Available` + `Package updates are available. Run pi update --extensions`), the row directly
above the closing equal-width `─` row is the matching tail (`Changelog: …` / a `- <package>` item preceded by
`Packages:`), and the block lies entirely above the cursor. The release note inside the block is arbitrary
markdown and is never matched by content. If skipping the marked rows leaves **no box at all**, the geometry
falls back to the unmarked (conservative) behaviour — never to `NONE`, because `NONE` means the guard is off
and the next paste would land in a human's draft.

**What to do** (none of this is required for the guard to work — since M45 it tolerates the banner):

- Nothing. The banner is cosmetic: the box reader skips the recognized banner blocks, so an idle box keeps
  reading as `EMPTY` while the notice is on screen. The real-pi fixture proves it on the live thing:
  `bash tests/pm-box-real.sh` runs pi **with its update checks on** (the user's call: never suppress the
  notice) and prints `banner=present|absent`, `banner_rows=[…]` (which block rows were recognized) and
  `M45 idle-read=EMPTY`; it exits non-zero when the idle box is not read as empty. `M45_REQUIRE_BANNER=1`
  additionally demands that this run really had a banner, so an evidence run cannot silently degrade into a
  banner-free frame.
- `pi update` if you simply want the notice gone (it is only shown while a newer release exists).
- If you *choose* to silence the checks (nothing in the gate does): **`PI_SKIP_VERSION_CHECK=1`** disables the
  Pi version check (`docs/settings.md`); `--offline` / `PI_OFFLINE=1` additionally disables the extension
  **package** update check (`Package Updates Available`), which `PI_SKIP_VERSION_CHECK` does not cover.
  Neither is used by the fixture — the banner shape is part of what is being tested.

**Honest edge (not covered)**: only these two banner shapes are recognized. Other chrome built from the same
`DynamicBorder` primitive — pi's own post-update **`What's New`** block (a rule, the header, arbitrary
changelog markdown, a rule), extension "custom message" boxes — still enlarges the box and therefore still
reads as `BUSY` (queued, never glued). It cannot be resolved by shape alone: a rule pair with text in between
is indistinguishable from a draft that draws rule lines itself, and the conservative direction is to treat it
as content. The failure mode is a **bounded queue**, not a glued message: messages wait in `state/outbox/`
(`team status` / `team digest` show the line) and go out once the block leaves the frame (it is chat history,
so it scrolls away as the session talks; `What's New` only appears on the first start after an update).
Report such a frame (`bash skills/teamsmith/tests/pm-box-real.sh --keep`) so the shape can be added as a
measured case next to these two.

## 22. Messages are not sent automatically: check the watcher registration first

**Symptom**: `team say`, a web knock or a worker's turn-end notification never reaches the PM (the PM
"looks alive"), and messages pile up in the PM's box or in `state/outbox/`.

**Why this shape exists**: a Pi session receives automated messages through the inbox-watch extension
(`extension/team-inbox-watch.ts`; §3 and `references/agent-adapters.md` §4a). At `session_start` the
extension writes a readiness registration (`state/inbox-watch/<key>.reg`); senders route through the watch
channel only while that registration is alive. Without it, delivery silently falls back to the paste path —
which defers while the box holds a draft and can end in a `draft-raced-left` hold. The fallback itself is by
design; a **silent** fallback is not (M46).

**First three commands**:

| Command | What to look for |
|---|---|
| `team doctor` | the `投递通道 inbox-watch` line — `pass` means the PM's registration is alive, a `!` line names the reason and the restart |
| `team status` / `team digest` | one `投递通道降级: …` line, same reason |
| `team outbox list` | what is waiting; held entries whose target window no longer exists are marked `target=gone` |

The pulse panel shows the same warning as a line under the status band (the `delivery_warning` field).

**Where the reason is recorded**: when the extension skips setup it writes `state/inbox-watch/<key>.skip`
(`target`, `session`, `window`, `expect`, `reason`, `detail`, `pid`, `cwd`, `heartbeat`) and a
`skip setup: …` line in `state/inbox-watch.log`. A record is believed only while the process that wrote it
is alive and its `cwd` is inside this project (cwd missing → fresh heartbeat); a leftover from a dead
process is ignored, and a successful registration deletes the records for its target.

**The two reasons you will actually see**:

- `会话名不符`: the project's `TEAM_SESSION` does not match the real tmux session name (the project was
  copied/renamed, or the PM was started inside a differently named session). The extension refuses to serve
  a session this project does not own; fix the name (rename the session or correct `TEAM_SESSION`) and the
  registration appears on the next `team up` / `team resume`.
- `PM 进程在跑但没有注册（扩展未加载 / 进程启动早于扩展安装）`: the PM's pi process never loaded the
  extension (started without `-e <skill>/extension/team-inbox-watch.ts`, or with an older skill). Restart
  the process (`team up` for the PM, `team resume <agent>` for a worker).

This is not `/reload` work. Pi hot-reloads extensions from its auto-discovery locations
(`~/.pi/agent/extensions/`, `.pi/extensions/`); `pi -e` is a startup argument ("used for quick tests" in
Pi's own extension docs). The teamsmith launch paths pass all extensions with `-e`, so after an extension is
added — or after its startup-time behaviour changes — the session must be restarted. `/reload` still
refreshes the *skill text* (`SKILL.md` / `references/**`); it does not make a missing `-e` extension appear.
An earlier revision of this skill told the reader to wait for `/reload`, which is what kept a worker in a neighbouring project
PM waiting while its messages silently took the paste path.

**The watcher never treats another project's state as home**: its state directory is anchored to the
project derived from the process's cwd (the git main worktree). An inherited `TEAM_STATE_DIR` that points at
another teamsmith project's state is refused, and the refusal is recorded in the derived project's ledger
(`TEAM_IDENTITY_CONFLICT inherited TEAM_STATE_DIR=…`).

**The slow path is not a dead end**: while no watcher is registered, queued entries are retried by the next
drain (every guarded send, every pulse tick, and `team outbox flush`), so a busy box delays messages instead
of stranding them. Two cleanup exits exist for the leftovers: a held entry whose payload is no longer in the
target box is recorded as `residue-clear … why=box-clear|target-gone` in `outbox/HOLDING.log` by the next
drain (the status line stops claiming a residue that is gone), and held entries whose target window no
longer exists are dropped by the explicit `team outbox drop gone` (it names every file it drops). Nothing
ever re-pastes a `draft-raced`/`unconfirmed` entry — that is terminal by spec; if its payload is still
sitting in a human's box, the human submits or clears it, or drops the entry.

---

### 22b. The watcher registered *unsuccessfully*: the degraded record and the inotify quota (M53)

Registration can fail for a reason outside the project: the host's per-user inotify watch budget is
exhausted (on this box Syncthing and `codium` hold most of `fs.inotify.max_user_watches`), so a **new**
process's `fs.watch` throws `ENOSPC` while already-registered processes keep working. That asymmetry is what
"some sessions receive, some do not" looks like.

**What the failure now leaves behind** (all of it auditable):

| Trace | Where | Fields |
|---|---|---|
| ledger line | `state/inbox-watch.log` | `errno=…`, `watches=<used|unknown>/<max>`, `poll_ms=…`, `fallback=polling`, and `forced=1` when a fixture produced it |
| durable record | `state/inbox-watch/<key>.degraded` | `reason=watch-unavailable`, `errno`, `watches`, `poll_ms`, `forced`, `since`, `pid`, `cwd`, `heartbeat` |

A record is believed only while the writing process is alive and its `cwd` is inside this project — **a stale
record is not evidence**, and a successful registration (or a clean exit) deletes it.

**Delivery continues**: the poll timer stays installed on the failure path, so a new spool line still wakes
the session once per poll interval, with the **same message shape** as the watch path. The fallback is a
proven guarantee, not an accident — the harness forces the failure and asserts the wake within one interval
(S22/S23), and removing the poll timer in a throwaway copy turns that assertion red.

**Where to look, and what to do**:

| Command | What you get |
|---|---|
| `team doctor` | the degraded-channel warning (only for a *live* record) **and** the `inotify 额度` headroom line: quota, used, and a probe verdict |
| `team status` / `team digest` | the same sentence, one line |
| fix | raise the budget — `sudo sysctl -w fs.inotify.max_user_watches=524288` (persist it), or stop the watcher that holds tens of thousands of watches (e.g. Syncthing's "Watch for Changes" on large trees) |

Without a runtime the doctor line says `unavailable` and **never** `ok`. The gate follows the same rule: an
unavailable watcher premise prints a **visible SKIP** with the measured quota, and
`TEAM_IW_REQUIRE_WATCH=1` turns that same premise into a red — so CI can be strict while a developer's box
stays honest.

## 23. Two BOARD.md rows share one id (or the kanban cursor froze on one of them)

**What you see**: the console's board page (and the work page's board block) highlights two rows at once and
`↑`/`↓` stops on the first of them; `board ls`, `digest` and `doctor` print
`BOARD 有重复 ID：M4.3 ×2、M6.3 ×2、V1.1 ×2`; `team board add <ID> …` refuses with
`BOARD 里已经有 <ID>（状态 todo · 「…」）：没有改动`.

**Why it happens**: the places that matter address a BOARD.md row by its **id** — the pending-report
heuristic, `reviews/<ID>.md`, `team board set <ID> <status>` — and historical boards really do share ids
(different tasks under one milestone id: this project's own board carries `M4.3`, `M6.3` and `V1.1` twice).
The console used to key its focus by the bare id too, so two such rows lit up together and the walk never
left the first one (M48; the brief that built the board row could also be created and then `board add`ed a
second time).

**What the tool does now** (nothing to do to keep working):

- the console's focus is a `{lane, id, nth}` **row** reference: `↑`/`↓` walks every drawn row — two rows
  with one id are two stops — only the focused row carries the `›` cursor, and a row that left the board
  falls back to the first row with that id, then its lane's first card, then the first lane;
- `team board add <ID> …` refuses a second row for an existing id, names that row's status and title, and
  leaves the file byte-identical (the same "a refusal writes nothing" rule as `board set` with an unknown id);
  its refusal names the right entry for the common intent — `team board assign <ID> <agent>` gives a row an agent
  **in place** (no second row, no other column touched; the old way to "assign" was to add a row, which is how
  these duplicates appeared);
- `--allow-dup` is the explicit escape hatch: the row is written and `state/watchdog.log` gets an audit line;
- `board ls`, `team digest` and `team doctor` report the duplicates they find (doctor warns, it does not fail).

**How to handle a duplicate**:

- **one task, two rows** → fix the id (rename the row, or fold the duplicate into one): `board add` refuses the
  next attempt, and both `board set <ID> <status>` and `board assign <ID> <agent>` address by id — they write
  **every** row carrying that id, so a status or an agent you set lands on both rows;
- **a row needs an agent** → `team board assign <ID> <agent>` (not another `board add`; that one is refused);
- **two tasks that genuinely share a milestone id** → leave the data alone (that is what this project does) and
  pass `--allow-dup` for new rows; remember that `reviews/<ID>.md` and the pending-report heuristic are keyed by
  the id too, so both rows share one review namespace, and the detail view opens the same document for both.

The gate pins this in `tests/smoke.sh` §4c (`bash skills/teamsmith/tests/smoke.sh --select 4c`):
`M48：重复 ID 被拒（非 0）`, `M48：被拒时 BOARD 逐字节未变`, `M48：--allow-dup 显式允许写入`,
`M48：assign 后行数不变（不是又加一行）`, `M48：assign 后 T1.1 仍是两行（没有顺手改历史数据）`, and the three visible
reports (`board ls`, `team digest`, `team doctor`); each goes red when the row identity or the check is
removed. The console half — two rows with one id sharing one cursor, both reachable, both walks — is pinned
only by `tests/panel-b3.sh board`, which the gate does not run: no gate section carries it.

## 24. The performance suite refuses to call itself the "reference environment" — the trust boundary (M66 → M69 → M73)

`bash skills/teamsmith/tests/perf.sh --in-container` records its verdicts under the name "reference
environment" only when the pinned image itself proves that is where it runs. Three pieces of evidence, all
baked into the `ci/Containerfile` image and required by `perf.sh`, each named when missing or wrong (exit 3,
before the lock or any measurement — a host mistake never even touches the lock):

1. the env signal `TEAM_PERF_PINNED_CONTAINER=1` (the image's `ENV`) — necessary but never sufficient: an
   exported variable is forgeable from the host (M64 F2, verified: the host exported the signal and the
   suite described the host's node as the "reference environment");
2. the marker file `/etc/teamsmith-gate-image`, byte-for-byte equal to the closed token (the image's `RUN`
   drops it in the rootfs; `/run/.containerenv` cannot play this role — the dev host is itself a distrobox
   and carries that file too);
3. the marker file must **not be a mount point** (`perf.sh` parses `/proc/self/mounts`): the token is
   public — it sits in `ci/Containerfile`, and `perf.sh` can only trust content that arrived with the image,
   so anyone can `-v`-mount a byte-identical file and matching content proves the file, not the rootfs
   (M64 F2 round three: foreign image + mounted token + ENV=1 ran the whole suite green under the reference
   name). In the real image the marker lives on the overlayfs root and has no mounts-table entry; the
   suite's own wrapper mounts only `/work` (and the main repo for worktree `.git` resolution), never the
   marker.

**In scope (visibly refused)** — every *accidental* shape: a bare host run (M66), host-exported variables
(M69), a stale image without the marker (M69, told to rebuild), tampered marker content (M69), and a mounted
marker (M73).

**Out of scope (cannot and need not be defended)** — a caller who *controls the container runtime and
deliberately* bakes the public token into a self-built image (or forges the mounts table to hide one). An
in-container self-check has a hard ceiling: this is "self-describing, trustworthy against accidents", not a
proof against someone who owns the runtime. Every verdict still carries the full environment
self-description (mode, cores, quota, load, JS/tmux versions, revision), so a suspicious conclusion can
always be re-checked against the source it came from.

Seeing exit 3 with one of these named → rebuild the image
(`<engine> build -f ci/Containerfile -t teamsmith-gate:local .`, the command `perf.sh` itself prints) or
re-run `perf.sh --host` instead (non-reference: the verdict is not acceptance evidence). Host numbers are
never recorded under the reference name.

## 25. The gate goes red for a reason that is not the code: the temp root is full

The fixtures' or gates' temp root is a **shared** directory per project, and it is a *resolved* one: exactly one
resolver decides it (`team_tmp_root`: a non-empty `TMPDIR`, else the project's `TEAM_TMP_ROOT`, else the platform
default `/var/tmp/teamsmith-<project-ns>`), and every surface that names a root also prints how it decided —
`source=tmpdir|config|default`, plus the value that lost when `TMPDIR` overrode it (`team status`, the dispatch
capacity line, the gate's start line and `tmp-hygiene.sh --status` all read the same resolver). The default is on
**disk**, not on the memory-backed `/tmp`, so a fixture's writes do not compete with the OOM killer for RAM;
`/var/tmp` not being writable falls back to `/tmp`, and `TEAM_TMP_ROOT=/tmp` is the working rollback to the old
behaviour. On 2026-09-22 09:50 the old default (`/tmp`, a memory-backed tmpfs on this host) was 100 % full (0 bytes
free **and** the inode table full), and
`tests/panel-p21.sh choices` produced an ENOSPC red whose verdict was about the code while the cause was the
filesystem. Measure before believing a red whose failure text mentions "No space left on device",
`mktemp: failed to create directory`, or a fixture dying while writing its own scene.

```sh
bash skills/teamsmith/tests/tmp-hygiene.sh --status   # roots + size/files/age/owner + occupancy + headroom
bash skills/teamsmith/tests/tmp-hygiene.sh --sweep    # reclaim stale, unoccupied roots (--dry-run first)
```

`--status` lists only the family entries whose **ownership is proven** (directories named `teamsmith-*`/`review-*`;
a bare `review-<ID>` name is not evidence — it needs this repo's git trace, or — only when the directory carries no
git trace at all — a board/`docs/team/reviews` record; a `.git`/`gitdir` pointing at another repo **or an
unreadable one is a rebuttal**, so an ID that also exists here cannot claim it; for `teamsmith-*` the run ledger's
`repo=` attributes it), plus the family's files and the gate's dot-prefixed diagnostics marked as *not a root*, and
the temp root's free/total bytes and inodes. Foreign/unproven family directories are **named line by line** with
their reason (`[foreign] <path> —— the git trace points elsewhere`, `[unproven] …`), and every run prints which
copy of the tool it is (`工具：<path> · rev <hash>`) — an unmerged copy in another worktree is visible at a glance.
`--sweep` proves a candidate is unoccupied (`/proc` scan of cwd/fd/exe, `lsof` as fallback) before deleting anything,
skips occupied roots whatever their age (`--age N`, default 30 minutes via `TEAM_TMP_SWEEP_AGE`), never `rm -rf`s a
registered git worktree, **skips and names** a candidate whose safe precondition fails (a `review-<ID>` whose
verification record is missing or uncommitted) while reclaiming the rest, and prints the whole inventory before the
first deletion (exit 0 when something was done — skips are listed; exit 3 when every candidate was blocked and
nothing was done). `--status` also counts tmux-side residue — orphan private servers whose socket is gone and stale
non-`default` sockets with no listener older than the age threshold; `--sweep --tmux-sockets` clears them, the
default never touches them, and `default` is never a candidate. `team doctor` carries the same headroom as one row per judged filesystem (the temp root and the worktrees root — one row when they share a filesystem; free/total bytes and inodes, warning only, thresholds `TEAM_TMP_MIN_FREE_MB` / `TEAM_TMP_MIN_FREE_INODES`), so a filling filesystem is visible *before* it turns into a red. The same floor is a **dispatch refusal** (P144): the refusal names the path, the figures, the threshold, the `tmp-hygiene.sh` remedy and the explicit override, and `TEAM_TMP_MIN_FREE_MB=0` / `TEAM_TMP_MIN_FREE_INODES=0` (or the audited `team config set <KEY> 0 --allow-danger --yes`) turn that leg off while the other keeps judging.

**Why the roots exist at all**: every fixture creates its temp root through the single owner helper
`tests/lib/tmp-root.sh` (`<the resolved root>/teamsmith-<kind>-<ns>.XXXXXX`; the resolver is called, never
re-implemented), which writes an owner marker inside and a run ledger outside, reclaims on normal exit **and**
`INT`/`TERM`, and keeps only when asked (`TEAM_TMP_KEEP=1`, which prints the path). Pointing a fixture elsewhere is
`TMPDIR=/var/tmp bash tests/config-cli.sh` (an explicit root must already exist and be writable — it is never
created for you; only the default leg is created, 0700, on the first write); a fixture template
that hardcodes `/tmp` is a gate finding (`tests/tmp-hygiene.sh --lint` runs inside the gate), the docs that still
teach the old default are a gate finding too (`tests/tmp-hygiene.sh --docs-check`), and the gate itself
asserts that no root its run created survives it.

**What to do when a gate dies mid-run** (`SIGKILL` cannot be caught, so a root survives): run the sweep above; the
marker inside each root names the creating pid, its start time and the kind, and any process still holding the root
(cwd/fd/exe) is printed and skipped — do not delete a root another agent is using. The root of the leak was 607
`config-cli.*` roots (3.2 GB) that kept being created and never reclaimed; the fix is the ownership rule above,
not a periodic cleanup daemon.

**A red that is not the code, part 2: the tree moved while the gate ran (P158).** On 2026-10-02 a
`fast-full-capture` run reported 138 reds because a merge (P147) landed in the same checkout while it was
running; every red fell in the sections whose files the merge touched, and the diagnosis first blamed the
fixtures, then the product. The gate now fingerprints the tree (`HEAD` + the sha256 of
`git status --porcelain --untracked-files=all`, untracked included) in `<run tmp>/run-fingerprint.txt` when it
starts and compares it after the last section. A changed tree prints the one-line verdict
`本次运行无效：树在跑动中被改动（HEAD A→B / 脏文件 N→M）` next to the result line, keeps every ✓/✗ it already printed, and exits **4** — that is not
a verdict on the code, so wait for the tree to be stable and rerun once; do not start bisecting the reds. The
fingerprint covers the whole worktree on purpose (not just the files the suite read), so a record under
`docs/team/**` committed mid-run invalidates the run too. A tree that is not a git checkout prints one visible
note instead. The flip fixture is `tests/flip-p158.sh` (section `0i` runs it).

## 26. `team review <ID> --post-merge` says both sides touched — read the content first

**Symptom**: after a squash merge the post-merge check exits non-zero and names paths, for example

```console
$ bash skills/teamsmith/scripts/team review <ID> --post-merge
review P82 --post-merge：分支 task/P82-sender-apply（tip a4fb5a3f）vs main（tip 43a731c6）
✗ 两边都动过、版本对不上（main 那一版不来自这条分支，分支这一版 main 也没有过）—— 自己看一眼，按实际差异处理：
      docs/team/threads/dev-bob.md
      skills/teamsmith/tests/smoke.sh
  说明：这里只报告核对结果，不证明该版本通过；重新合并前须按 daily 开发合并规则核清目标与授权，新版本由非作者独立验收。
  修法：重新合并这条分支（squash 或新 PR）+ 重跑门禁；合并后仍由原验证者复核实际合并版本，PM 接受且交付条件满足后才 board set P82 done
```

**Why this is expected**: when a conflict was resolved during the squash merge, those files legitimately
differ from the branch. `docs/team/threads/dev-bob.md` had entries merged in time order and `smoke.sh` had the
branch's section renumbered.

**Since P95 the comparison basis is the task's own squash commit, not the protected branch's tip.** The check
first locates that commit on the protected branch — the convention is the subject starting with `<ID>:` / `<ID> `
(the squash commit's usual shape) or, failing that, a commit carrying an `Agent:` trailer whose subject names the
task — and then diffs the branch against *it*. Later tasks merged into the protected branch and the PM's own
conflict resolution therefore stop counting as "the branch moved on". The same P82 run now reads:

```console
review P82 --post-merge：分支 task/P82-sender-apply（tip a4fb5a3f）vs main 的合并提交 0af22bcc0c（P82: apply notify-sender-identity — …）
  基准 = 这个任务的 squash 提交（main 的 tip 是 1ab75e28）：后来者合进 main 的内容不再计入
  解冲突形状（4 个路径）：合并提交那一版与分支这一版互不来自对方 —— 这不是「代码没合并」：
      docs/team/threads/dev-bob.md
      …
  按内容核对（`git diff 0af22bcc0c..task/P82-sender-apply -- <路径>` / grep 关键符号）确认分支的改动确实进了合并提交；先查授权。
  记录差异由有提交权限的人逐项核对合入版、目标最新版、任务版与本地改动（含暂存、未暂存与同名未跟踪文件）；依据或权限不足就停下交还。
  只补经核准的记录差异，不整份覆盖；产品/技能差异不能由 PM 自行补，须按 daily 合并规则确认目标与授权并由非作者验收新版。
  形成新提交仍由原验证者复核实际合并版本，PM 接受且交付条件满足后才恢复收尾。
```
and exits 0. What the command says now:

| Output | Exit | Meaning / what to do |
|---|---|---|
| late records list — paths and `[删除]` marks, no write command | 0 | the branch committed paths under `<docs>/` that the squash commit never saw → the list is for a person with commit permission, not a command to copy: check each difference against the landed version, the current target, the task version and local work (staged, unstaged and untracked), include only approved record changes, and stop and hand back if the basis or permission is insufficient; product differences cannot be fixed by the PM. Avoid whole-file replacement or restoring a deleted record, check the actual commit and re-inspect. Late records change the merged revision: the original verifier must check the actual merged revision and the PM accept before the task is finished; exit 0 and a recheck returning 0 do not prove incorporation, approval or completion |
| `代码有未合并的改动 —— 不能只取记录，必须重新合并并重跑门禁` | ≠ 0 | the branch carries *code* the squash commit does not → check the daily merge authority and have the new candidate independently verified first, then re-merge (squash or a new PR) and re-run the gates (D49); after the merge the original verifier checks the actual merged revision and the PM accepts before `done` |
| `解冲突形状` + a list of paths | 0 | both sides changed the path and neither version comes from the other's history — the normal shape when a conflict was resolved during the squash. It is **not** "the code was not merged", but neither side is a superset of the other: first check authority and what changed, then verify by content (`git diff <squash>..<branch> -- <path>`, `grep` the symbol) before deciding anything. A whole-file replacement would overwrite the merged version — in the P82 case the protected branch's `docs/team/threads/<agent>.md` carries PM entries the branch never had; if both sides changed the same path, hand the actual differences to an authorized person. Any record change forms a new merged revision: the original verifier still checks the actual merged revision and the PM accepts before `done`; the exit code and a recheck returning 0 are not proof of success |
| `未找到这个任务的合并提交` | old behaviour | no commit matches either convention, so the tool could not identify this task's squash commit (the merge may have another shape, or the branch may still be unmerged) → it says so on the spot and falls back to comparing against the protected branch's tip. That comparison is not proof of a merge; it reports the differences it finds, with records listed (exit 0) and code-like paths non-zero |

**What to do**: read the verdict first. `解冲突形状` is a content question (`grep` the symbol, read
`git diff <squash>..<branch> -- <path>`), not a re-merge instruction. For records, the check prints only the list
and deletion marks — there is no write command to copy, even for a subset. A person with commit permission checks
each difference against the landed version, the current target, the task version and local work (staged, unstaged
and untracked), includes only approved record changes, and stops and hands back if the basis or permission is
insufficient; product differences cannot be fixed by the PM. Avoid whole-file replacement or restoring a deleted
record, check the actual commit and re-inspect. When the tool does report `代码有未合并的改动`, first check the daily
merge authority and have the new candidate independently verified by a non-author (a failed or unrun review stops);
then re-merge the branch and re-run the gates (D49). After any merge the original verifier checks the actual merged
revision, the PM accepts, and required delivery conditions are met before `done`. Late records after a merge also
create a new merged revision, so the same merged-revision check, PM acceptance and required delivery still apply;
the command's output itself proves neither a pass nor an authorization, and checking the actual commit is required
before relying on it. The `--pre-merge` counterpart (P76/D45) covers the other half of the same trap: records that
were never committed at all.

**When a task landed on the protected branch in several commits** (a propose commit, a partial merge and a
final one, say), the check first narrows by the `Agent:` trailer and then takes the **newest** candidate as the
basis — in a linear history that commit contains the earlier ones, so it can only make the comparison stricter,
never laxer — and it prints `注：这个任务在 <branch> 上有 N 个候选合并提交 … 取最新的那个` naming the commit
it used in the header line.


**When the whole suite runs red inside a container but green on the host** — a run of several hundred
environment-shaped failures (no `flock --close`, no `perl`, nobody can resolve the git common dir) is the
container, not the deliverable. The suite needs a full environment: the skill's own tmux fixture image
(`teamsmith-tmux-test:alpine`) carries tmux and little else, so it is for tmux probes only. The pinned gate
image (`ci/Containerfile`) is the one built for the suite: `tests/smoke.sh` and `tests/perf.sh` are what run inside it, and `tests/container-tmux.sh` is the helper for the few probes that need a disposable server. A `git worktree` cannot be mounted for a container
run either: its `.git` is a pointer file to the main checkout, so every git-dependent fixture fails. Mount an
independent `git clone` instead, and give the container `--pid=host` as the CI workflow does.

## 27. Common rejections and how to fix them

Three refusals cause most of the friction for a project that is still learning teamsmith from the briefs alone: a
worktree sitting on the wrong task branch, a task-brief header line that does not parse, and a review run without
the checkout it refuses to prepare itself. Each one is decided **before** a window opens or any git command runs,
so a refusal leaves the worktree, the board and `state/<agent>.env` exactly as they were. §4 covers the other
dispatch refusals; this section names the shape, the reason and the exact command that clears it.

**Every blocker found in the same pre-launch pass is reported in one refusal.** Each item names its artifact and
reason and carries a paste-able `修法：<command>` or `改行：<exact line>`, and the last line counts the blockers. The
command is the **whole** line — there is no trailing explanation to strip, and nothing after it may be typed along
with it.

### 27a. The worktree is on a branch that does not belong to this task

Task mode refuses a dispatch whose worktree sits on another task's branch (the check also runs for `--print`, so
the printed plan can never describe a wrong target):

```console
$ bash <skill>/scripts/team dispatch dev P137 docs/team/tasks/P137-references.md
✗ /path/to/project/.worktrees/dev 停在不属于本任务（P137）的分支上：
✗   现在的分支：task/P136-propose ｜ 本任务要的分支：task/P137-references
  切过去：git -C /path/to/project/.worktrees/dev switch task/P137-references
  （拒绝的理由：复验/交付记录会以工作树的分支为证据，不能张冠李戴）
```

**How the expected name is derived.** In the default task mode the branch is `task/<ID>-<slug>` (protocol.md
§8b). The slug comes from the **task title** — the `任务` column of `BOARD.md` when the row exists, otherwise the
first `# <ID> · …` heading of `docs/team/tasks/<ID>-*.md`:

1. lowercase;
2. every run of characters outside `[a-z0-9]` collapses into one `-`;
3. leading/trailing `-` are trimmed and the result is cut to 28 characters;
4. if nothing survives (a title with no ASCII letters or digits — an all-CJK one, for example), the slug falls
   back to the ID: `task/P134-p134`.

Because the title can change (a phase word added, say), one task can legitimately have had two names over its
life — `task/P134-p134` → `task/P134-propose`. Resuming the **same** task (`state/<agent>.env` still records it)
accepts any `task/<ID>-*`; a **new** task must sit on exactly the name computed for it. That mismatch is what the
refusal above reports.

**When the name comes from `--branch` or the brief.** `dispatch --branch <name>` wins over the brief's `branch:`
line, which wins over the title derivation; `team task` writes the derived name into the brief as its `branch:`
line, so the target is fixed before any worktree exists. Without `--branch`, a worktree on **this task's own**
branch is accepted even when its slug differs (`task/P134-p134` vs `task/P134-propose` — the same task, a title
that changed), and both names are printed; with `--branch`, only the declared name is accepted, because the
explicit declaration wins. The printed plan states the resolved name and its source, and the launch prompt names
the branch the guard actually accepted — read it before assuming the worker was told the wrong branch.

**The fix.** The refusal prints one of the two commands below with the real worktree and branch; the skill never
runs git itself:

```bash
git -C <worktree> switch <expected-name>                        # the branch already exists
git -C <worktree> switch -c <expected-name> <protected-branch>  # cut it off the protected branch
```

**Why it has to refuse.** The verification record and the delivery ledger cite the worktree's branch as the thing
they describe. On the wrong branch a review stamps another task's commits and merge/`close` sees the wrong diff
(`M6.3 F16`); the refusal states it in one line: the record must not name the wrong head.

### 27b. A task-brief header line is refused

`team dispatch` reads four header lines before it opens a window (rules collected in protocol.md §5b). The
accepted/refused contrast, including the two shapes real users hit first — a parenthetical `change:` and a
middle-dot `deltas:` list:

| Line | Accepted | Refused | How it clears |
|---|---|---|---|
| `change:` | exactly one token — `change: panel`, `change: -`; a note needs whitespace before `#`: `change: panel  # it owns that capability` | `change: panel（说明）` (a parenthetical explanation is outside the token shape `[A-Za-z0-9][A-Za-z0-9._-]*`), `change: alpha, beta`, two `change:` lines | edit the line to one id (or `-`). **No `--force`** here: one task implementing two changes is a mis-dispatch |
| `deltas:` | a comma list of tokens — `deltas: capability-a, capability-b`; `deltas: -` for "writes no delta" | `deltas: capability-a · capability-b` (the middle dot is neither a separator nor a token character), `deltas: capability-a,` (a trailing comma is an empty item), two `deltas:` lines | edit to a comma list or `-`. An **absent** line is read as the whole change's delta set, never as "none" |
| `specs:` (with `change: -`) | a capability that resolves — `specs: verification`; with a requirement — `specs: verification#Gates run under a hard timeout` (the file must carry `### Requirement: Gates run under a hard timeout`) | a capability that does not resolve, or a requirement name that is not a `### Requirement:` heading in the file; the refusal prints the path it looked in | fix the name, or declare `anchor:` instead |
| `anchor:` (with `change: -`) | `anchor: none (infra) — <non-empty reason>` (an em dash; `–`, `--`, `-` also parse as the separator) | `anchor: none`, `anchor: none (infra)` with no reason, any other value | write the full form with a real reason, or a resolving `specs:` entry |

Two details worth knowing: a present-but-invalid `anchor:` takes precedence and a valid `specs:` line next to it
is never tried, so remove the bad anchor instead of hoping the other line wins; and only ` #` (a `#` preceded by
whitespace) starts a comment, which is why `specs: capability#Requirement` keeps its `#` as the separator.
`--force` does not cover all of them: the `change:` rule and a **malformed** `deltas:` line have no escape (the
latter decides the single-writer check, so it is never read as an empty set); `anchor:` is overridden with a
warning plus one audit line, and so is a **valid** `deltas:` list that collides with an unfinished sibling's —
that overlap is the single-writer rule of protocol.md §5b, not a parse error. Every one of them names the
offending line, so the fix stays local to the brief.

### 27c. `team review` refuses without `--dir`: the one-command independent review

The PM prepares the checkout; the assigned non-implementer verifier runs `team review` from its own worktree, and
the tool writes the verdict record/log. The command does not create the checkout and does not run git. Preparation
and verifier execution are separate steps:

```bash
git -C <root> worktree add --detach /tmp/review-<ID> <task-branch>        # PM
# Assigned verifier, from its own worktree:
bash <skill>/scripts/team review <ID> --dir /tmp/review-<ID>              # add --strong for structural checks
```

The verify brief explicitly authorizes only the tool-written main-checkout `docs/team/reviews/<ID>.md` and
`<ID>-verify.log` exception. The record carries the actual executor, HEAD, diffstat, commit list, gate tail and
verdict checklist; the verifier's own report stays on its task branch. This grants no other manual main-checkout
writes. After merging, the same verifier checks the merged revision and the PM accepts that passing evidence before
`team board set <ID> done`. The details that bite:

- `--dir` is the **root** of the checkout; a subdirectory is refused with the path it resolved.
- The checkout must be clean and sit at the branch under review; a dirty or mismatched one is refused, and the
  refusal names the matching `TEAM_REVIEW_ALLOW_DIRTY=1` / `TEAM_REVIEW_ANY_DIR=1` override.
- `--no-gates` records `SKIPPED` and is **not** evidence — `digest` keeps listing the task as awaiting
  verification.
- `--pre-merge` / `--post-merge` are different checks (they inspect the task worktree and the protected branch
  directly) and do not take `--dir`; the recipe above is for the full review.
- A container run cannot mount a `git worktree` — its `.git` is a pointer file to the main checkout, so every
  git-dependent fixture fails. Check the branch out with `git clone -b <task-branch> <root> /tmp/review-<ID>`
  instead and pass that clone's root to `--dir` (see the note at the end of §26; give the run `--pid=host`).

## 28. Orphan seat processes: the agent still runs, its pane is gone

**Symptom**: `team ps` and `team status` end with a block that starts `孤儿席位进程（主机侧 /proc 普查；…）` and
names pids, each with a `team reap <pid> --yes` command; `team digest`'s capacity line carries a
`｜ 孤儿席位进程合计 ≥ …` hint once the host-wide total reaches `TEAM_ORPHAN_WARN_MB`; `team up` prints one line
`孤儿席位进程：N 个本项目孤儿（合计 XMB）→ team reap --orphans --yes`.

**What it is**: a process whose command line names this project's configured agent (or PM) executable *and* whose own
environment carries this project's identity (`TEAM_MAIN_ROOT` / `TEAM_ROOT`), but whose pane is gone. It appears when
the tmux server — or just that window — died while the agent process kept running: a tmux crash, a killed session, or
a corpse window whose pane died under a live process (§11b). The process keeps holding its memory and its model
session, which is why it is worth cleaning up.

The judgement is made on the process's **own** tmux server (the socket named in its `TMUX`) — never on the default
server, never on "is this the current window": no `TMUX_PANE` means orphan, and a pane id that is absent from that
server's pane list means orphan. If that server cannot be queried the process is **unjudged**: counted, never called
an orphan, never reaped.

**How to clean it** — plan first, then execute:

```bash
team reap --orphans            # the plan: names every target and the signal it would send, sends nothing (exit 0)
team reap --orphans --yes      # execute; or one pid at a time: team reap <pid> --yes
```

Each target is re-verified immediately before its signal — still this project's seat, still no live pane, the same
process start time the plan recorded (a pid the kernel reused in between is refused) — then `SIGTERM`, a bounded 5 s
wait, and only then `SIGKILL`. Every signal appends one line to `state/reap.log`; a target that is not clean makes the
command exit non-zero. `--yes` is the only authorization: no configuration key, environment variable or inherited
value turns it on.

**Why nothing is cleaned up automatically** — three reasons, and each of them has bitten:

- The reading is **read-only**: it is appended to `team ps`/`team status`, and nobody expects those to signal
  anything.
- Another project's orphans and identity-less same-shaped processes are only **counted**, never named — the reading
  is meant to be pasted into the ledger, so printing their pids, seats or paths would leak another project's state;
  and a sweep acting on that count would kill another project's seats.
- An unqueryable tmux server leaves a process **unjudged**: "I cannot tell" must never become "kill it".

So the decision stays with a human (or the PM) in front of a named list. `TEAM_ORPHAN_SCAN=0` turns the whole reading
off — `team ps`/`team status`/`team up` then print one named skip line, `team digest` adds no hint, and
`team reap --orphans` refuses (cleanup still works with an explicit pid) — for hosts where reading another process's
environment is refused.

**Not to be confused with**: the orphan tmux **server** of §25 — a private server whose socket is gone and whose temp
root never got swept. That is temp-root hygiene (`bash <skill>/tests/tmp-hygiene.sh --status`, then `--sweep`), not a
seat process.

## 29. A seat is stuck in one very long turn (its message is never read)

**Symptom**: a message handed to a seat (`team say`, `notify`, a reply to its question) is never read. Its window
shows `Working` with a growing `Elapsed`; its own session file and its worktree stop changing; `team ps` still calls
it running. The wake-up loop delivers at **turn end**, so a turn that never ends swallows every message — this is
the shape behind D188 (two seats stuck 18 h and 16 h with two unread messages).

**First read the evidence** — the plan prints it, and it is the evidence the decision rests on. `team interrupt
<seat> --reason <one line>` reads (and prints) the seat's last session-file write `session_last`, the number of
uncommitted files in its worktree `uncommitted`, and the **newer** of the two as the newest disk evidence with its
age. Fresh evidence (newer than the freshness window, default 3600 s) means the seat **is writing**: the interrupt
refuses and names the file and its age, because ending a seat mid-write is how a half-written file happens.
`TEAM_INTERRUPT_FRESH_SEC` is the knob for that bounded default (non-numeric falls back to it).

**How to use it**:

```bash
team interrupt dev --reason "18h without a commit; the queued root cause is unread"  # plan: zero signals, zero writes, exit 0
team interrupt dev --reason "…" --yes                                               # execute
team resume --agent dev                                                             # the way back into the same session
```

`--yes` is the only authorization: it is read from this command line alone, and no configuration key, environment
variable or inherited value turns a signal on. The reason is required, and it is written into the seat's thread (the
second step of its reading order on resume) and its inbox **before** the signal; if either cannot be written the
interrupt is refused and nothing is signalled. An authorized interrupt appends exactly one line to
`state/interrupt.log` carrying the readings taken *before* the signal (`session_last`, `uncommitted`, `guard`,
`signal`, `outcome`).

**What a refusal means**: nothing was signalled and nothing was written — plan mode and every refusal leave the
seat's worktree, thread, inbox and audit byte-identical. The message names the reason (window gone, the pane no
longer holds that pid, the start time changed, identity gone, not in the roster, another project, yourself or an
ancestor, or fresh evidence) and the route for it (`team resume --agent <seat>`, or `team reap --orphans` when the
pane is gone but the process lives). A refusal is **not** a verdict on the seat's work.

**Known boundaries**:

- Only the one **proven pid** is signalled — never by name, pattern, process tree or process group. The proof chain
  is the assignment record's window → that window's pane → this project's identity and the recorded start time, and
  the same facts are re-verified immediately before the signal; any change refuses.
- The window is left as a **live shell**: nothing is respawned, no session is created, and nothing but the seat
  process is signalled. The seat's **background jobs are detached and survive** — that is `long-job-suspend`'s lane;
  run `team bg list` before resuming.
- The worktree, the session file and the assignment record are untouched, so an interrupted turn loses no state.
- The panel's death-reason reading may say `unknown` afterwards: this entry is not a death-cause word. `team resume
  --agent <seat>` continues the same session (`mode=continued`).
- `--force` crosses exactly **one** refusal — the freshness window — and the audit line records `guard=forced`. It
  never crosses identity, liveness, the roster, cross-project refusal, or "this is yourself/an ancestor".
- `--reason` and the refusal wording are not gated (D170); the behaviour is (fixture `tests/seat-interrupt.sh`,
  gate section `51c`).

**Not to be confused with**: §28 (`reap` = the pane is gone and the process is an orphan), a seat that has
*stopped* (that is `team resume`), and `team teardown` (which removes the window, the state and the worktree).
