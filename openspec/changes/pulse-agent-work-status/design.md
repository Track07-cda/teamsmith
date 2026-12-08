## Context

The roster's process claim comes from `team_seat_condition` / `team_agent_alive_in_pane` and becomes
`agents[].state` in `team_panel_agents_json`. A proven Pi PID may be a pane's direct child, not the shell PID.
The panel's event column uses session/log observations; the task field is an assignment. Neither describes work now.
The background extension already observes Pi's run and settlement events, but its in-memory flag lives outside the
panel. The background lane already has on-disk job evidence with different semantics.

## Decisions

### 1. Publish one current value from the extension that already sees the work

Use the existing `team-bg.ts` extension on the built-in worker path. The custom Pi template can use its
existing `{bg_ext}` opt-in only when the same positive identity and events are available; there is no
non-Pi protocol. Although PM launch also injects the extension, the new writer runs only for a matching
worker row, not for the PM banner. Do not attach a publisher to the inbox watcher or make work status
part of a settle delivery. Keep the extension's existing notification flag, job table, timers and
completion logic unchanged; share lifecycle subscriptions, not business decisions.

| Pi evidence | Display publisher action |
|---|---|
| `session_start` with a bound worker, Pi context and positive `ctx.isIdle()` | Create a new generation with idle. No value before initialization; if the initial context cannot establish idle, start without a value. |
| `agent_start` for that generation | Publish busy once per change. Repeated starts during retry/continuation leave busy in place. Neither submitting input nor `before_agent_start` changes the display. |
| Message end, tool return, inner turn/run end, retry or compaction inside an already observed run | No change. Waiting for a model, retry or continuation is still work. |
| `agent_settled` for that generation | Publish idle on the final idle boundary, including an aborted run that actually settles. A cancellation key, message stop reason or first inner run end is not that boundary. A deferred action that starts a new run publishes busy again at its own start. |
| `session_shutdown` on ordinary exit, reload or a successful switch/fork | Revoke only that instance's value; rebind from the next `session_start`. A cancelled switch is not shutdown. A new or resumed SID outside the committed assignment leaves the row at Session open. |
| No hooks (including old extension, unproved adapter, before load or failed rebind) | No new claim. In an abnormal process exit, the reader's live identity check invalidates what remains on disk. |

Pi 1.8.0's `dist/core/agent-session.js` separates `agent_end` from `agent_settled` and allows
new work after settle. Its `_prepareRun` can fail after `before_agent_start` and before `agent_start`,
without emitting `agent_settled`; publishing busy there could leave a live, idle Pi reported as busy.
The measurement starts with the actual Pi run. It does not promise an update during preparation
before that event, manual compaction or other uninstrumented extension work. This is source evidence,
not a run across Pi versions; the private check measures the events its real runtime actually emits.

### 2. Bind the value to the current worker, not the task, PID alone or a session file

Use a single replaceable snapshot at `<registered-worktree>/.pi/team/state/panel-work`. This is
display-only state local to the worker, deliberately not the shared assignment file or a new
background-job root. The worker binds once per `session_start` using the existing directed window and
physical checkout identity: the configured project main checkout, the registered worktree and
worker window in the current project's tmux session, and its own PID proven to be the agent in
that pane. Use the existing targeted `list-panes` and agent process proof with pane identity from
that sample, not the shell's PID, inherited seat name, or `display-message`'s fallback target.
A start may publish before dispatch commits its assignment; it must neither amend nor wait for it.
The record contains the physical project and worktree, seat and tmux target identity (server/session
and pane), PID with boot and process start identity, actual context SID from
`ctx.sessionManager.getSessionId()`, fresh extension instance ID on every load/rebind, and the
current value, if known. It contains no task, prompt, message, job contents or session path and no history.

Keep one writer per instance. Serialize the short claim/replace/revoke of a worktree's one snapshot
with the existing file-lock and atomic-write conventions (same-directory temporary, fsync and rename).
On a proven new binding, first invalidate the previous value under the lock, even if the new
instance cannot yet publish busy or idle. The new owner may hold the slot without a work value.
Later updates and shutdown must match the owning instance ID inside that lock; retire the old
handler even if its revocation fails. No reader lock or reader repair. If publication fails, try
revoking any still-owned old value and report the specific failure in extension diagnostics, without
interrupting work or sending a notice. When both operations fail and the old bytes remain readable
with the same PID, pane and SID, the reader has no independent way to recognize that the generation
has changed: it may show the last published value. No heartbeat, periodic rewrite or history to
hide that limit. Use normal same-user paths and permissions; prove ownership, not permission modes.

Expose the PID and corresponding pane of the existing live-seat proof without changing its default
outputs or decisions or adding another search. On the read side use `team_assignment_load` for the
committed assignment and require `team_identity_delivered session_id`. For a custom launch, use the
explicit `identity_via` from the same assignment snapshot; neither a recorded SID alone nor the
historical built-in default proves a custom launch delivered it. Compare the exact SID/worktree
with the Pi snapshot, and compare its project/worktree, seat, pane and PID/start/boot to the
current live observation. No pending
assignment, pane title or session history supplies identity. Before commit, a missing or different
committed SID gives Session open; if a continuation reuses a committed and delivered SID, a matching
new process can provide *its own* value without proving a new assignment was committed.
Successful revocation or replacement supplies the generation boundary for a same-process reload;
the generation number in the file is not independent evidence of that boundary. A new process, a
broken identity match, an unreadable value or a non-running seat cannot borrow the old `work_status`.
The exit/death data remains intact. This is a sample, not an instantaneous guarantee after reading.

### 3. Reuse positive background evidence at worktree granularity

Have the agents reader use the same job identity check as `team bg list` rather than parsing its
rendered output or implementing another PID rule. It needs an explicit already-resolved state root
for the observer path; `team_bg_dir_resolve` currently calls the creating `team_state_dir`, so separate
that read path from directory creation. Reuse the record-path, PID/start and process-group verdict
from `team_bg_check_record`: read job identity and origin from the same record snapshot, then use
one live process sample for start time, process group and terminal state. `holds` verifies identity,
not execution: a terminal job leader does not count. Keep the list/stop outputs, exit codes,
recording and signal decisions unchanged. The panel does not create even empty directories, send
control signals, or harvest, adopt, repair or prune job records.

Check only the resolved current project state and known registered worker lane roots (the
worktree's own default where the lane actually uses it). Normalize and visit each known root once.
No filesystem search, no following arbitrary locations supplied by a record, and no new index.
For this display, require absolute `session_cwd` resolving to exactly one registered worktree in
this project, with the same positive origin rule used by `team-notify.ts` for explicit
`session_cwd`. Do not use that consumer's pre-`session_cwd` compatibility based on execution
`cwd`: it does not prove an initiator for this count. Use the worktree even without a live Pi.
A command that runs in a separate checkout does not change its owner. Aggregate by verified live
`(pid, start)` before counting, not by filename, state directory or SID. Copies naming the same
confirmed origin count once. If records with the same live identity assert different physical
origins, credit neither seat; a legacy record without an origin is not positive origin evidence.

This answers “which seat has recorded background work”, not “which Pi process or request started
it”. Records lack that parent identity and a same-name job can overwrite an earlier record.
Manual runs sharing a known worktree are not distinguishable by current records. Missing or older
records, a source outside the known project lane roots (including an unmapped state override),
a leader no longer verifiable, or an origin that cannot be linked to a unique worktree can reduce
the displayed count. That includes a custom session reporting a subdirectory instead of the exact
registered worktree. An absent count does not mean there is no background work. The label is
“后台作业” because the lane records general commands, not only checks.

### 4. Render in the existing cell and use the existing refresh

Keep `state`, `pane`, `pane_exit`, all cause keys and all existing row fields intact. Add
`work_status` and `background_jobs` only as optional display data to the agents block shared by
the TUI, `--print` and `--json`. Full cell: `处理中 / Busy`, `空闲 / Idle`, or
`会话已打开 / Session open` for a live row; existing exit wording and full death cause when not live.
Append a separate `后台作业 2 / Background jobs 2` segment only for a positive count. In the
minimal tier use `处理 / Busy`, `空闲 / Idle`, `已打开 / Open` and `后台 2 / Jobs 2`
alongside the existing abbreviated exit states. Use the actual width of the agents card, not just
terminal width. The widest cell sets the shared state-column width: at 100 columns the agents table
can have 58 columns, so a 34-column English full state and job count plus 10 for name and 8 for
session leaves 6 for task, below the existing minimum of 7. Reserve the original task and full exit/
death visibility when the old plan would fit them, then fit the new text into that budget; try the
short variants before dropping a new job suffix that cannot fit. If the available width still cannot
hold the short live label with its state icon, omit the icon and adjacent space, keeping the whole
localized short word (`处理 / Busy`, `空闲 / Idle`, `已打开 / Open`). If even that word does not fit,
use the existing very-narrow layout fallback rather than abbreviating the word. Do not take space
from the existing exit or death token or turn a previously visible task into an omitted column to
fit the new text. Keep the existing minimal-tier column degradation, color semantics and zh/en
tables; no extra row, menu, or toggle.

Publish on events, read only at existing agents-block refreshes (`data.ts`: 15-second successful-read
cache; `r` forces a refresh but may reuse an existing in-flight read). Publishing does not schedule
a read. A frame awaiting the next successful sample may still show its preceding value. When a
successful new sample observes the exit and that result is adopted, the busy label cannot remain.
If a read fails and the panel adopts a degraded block it shows its existing unavailable state.
Record the prior in-flight completion, the post-exit request/result and the adopted frame in a
single private run. If there is reproducible stale display after success, report it separately; no
refresh interval, new polling or throttle change is approved here.

## Alternatives and cost

Renaming live rows alone is cheaper and accurate about their process but does not answer who is
working. Deriving busy from last output, notifications, pane captures, task ID or a job would
produce incorrect idle or busy readings; reading history would not give a current lifecycle.
A new event stream, heartbeat or combined job/session registry adds a second authority and
changes recovery or delivery behavior. The chosen split costs one event-written current file per
worker and small reads in the existing agents sample. Neither source owns any team operation.
