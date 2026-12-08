# watchdog Specification

## Purpose

Wake the PM only when there is work: one patrol loop in a tmux window of the same session, a precise definition of
"pending", a stand-down switch, and limits so a broken PM cannot be restarted forever. Why this shape (and why the
watchdog is not a heartbeat): `references/workflows.md` §I and `references/philosophy.md` (govern less).

## Requirements

### Requirement: One backend, inside the team's tmux session

`team pulse up` SHALL run the patrol in a window named `TEAM_PULSE_WINDOW` (default `pulse`) of the session
`TEAM_SESSION`, and that window MUST also serve as the status monitor (`team monitor`). The window has two
shapes — the console, whose process owns the tick, and the headless tick loop the same window is rebuilt into
when the human collapses the console — and both shapes are the same one window and the same one backend: the
pulse MUST NOT depend on a container, a systemd unit or any second backend, and `status`, `logs`, `restart` and
`down` SHALL act on that one window in either shape. `team pulse up` against the headless shape SHALL restore
the console in place, and `status` SHALL report which shape the window is in.

Both shapes SHALL also own the lightweight Reminder due check in `agent-self-reminder`; it is not a second backend or a full patrol. A long full patrol SHALL NOT prevent due admission, and overlapping recovery requests SHALL coalesce to one recheck after the in-flight patrol/recovery ends.

#### Scenario: Up creates exactly one patrol window

- **WHEN** `team pulse up` runs in a project whose session exists
- **THEN** `tmux list-windows -t <session>` contains exactly one `pulse` window
- **AND** `team pulse status` reports the tmux backend, the interval and that window

#### Scenario: Down removes it

- **WHEN** `team pulse down` runs
- **THEN** the `pulse` window is gone and `team pulse status` reports that the pulse is not running

#### Scenario: Collapse and restore keep one window

- **GIVEN** a fixture session with the console up in the patrol window
- **WHEN** the console is collapsed and `team pulse up` runs again two intervals later
- **THEN** `tmux list-windows -t <session>` holds exactly one `pulse` window throughout, the tick kept logging
  through the collapse, and `team pulse status` reported the headless shape and reports the console shape after
  the restore

### Requirement: Standby stops the wake-ups but keeps the backlog visible

With `team standby on --reason "…"`, ordinary pending work MUST NOT make patrol ticks nudge or start the PM; the pending work MUST still be
written to `state/watchdog.log`, and `team standby status` SHALL report that standby is on together with the reason.
`team standby off` restores ordinary wake-ups. A due PM self-Reminder MAY invoke the guarded Reminder-only recovery path in `agent-self-reminder`; queueing, starting or an unobserved send alone MUST NOT switch Standby off. An actual correlated Reminder wake switches off only its provably bound current generation, once per batch; a newer ambiguous generation stays on and is reported. Explicit ordinary Outbox drain remains independently authorized as before. For the whole alias period the patrol keeps its historical state file
names (`state/watchdog.log`, `state/watchdog.pid`, `state/watchdog.last`, `state/watchdog.nudge`,
`state/watchdog.tick.log`) and creates no `state/pulse.*` file.

#### Scenario: Standby suppresses the nudge

- **GIVEN** `team standby on --reason "waiting for the user"` and a pending batch
- **WHEN** `team watch --once` runs
- **THEN** the PM window receives no nudge, the tick is logged in `state/watchdog.log`, and
  `team standby status` reports standby on with that reason

#### Scenario: The alias period keeps the historical state file names

- **WHEN** `team watch --once` runs
- **THEN** `state/watchdog.last` is updated and no `state/pulse.*` file exists

#### Scenario: The quota refuses further restarts

- **GIVEN** the PM is not running and the restart log already shows `TEAM_WATCH_MAX_RESTARTS` starts in the last hour
- **WHEN** a tick with pending work runs
- **THEN** it does not start a PM process and logs a warning about the exceeded quota

#### Scenario: Capacity is recorded per tick

- **WHEN** two patrol ticks run
- **THEN** `state/capacity.log` has two new lines, each with a timestamp and the memory/swap figures

#### Scenario: A due self-Reminder does not release ordinary backlog prematurely

- **GIVEN** Standby is on, the PM is stopped, ordinary inbox work is pending and a self-Reminder is due
- **WHEN** the Reminder-only recovery starts the PM but its correlated Pi wake has not been observed
- **THEN** Standby stays on, no ordinary pending nudge or generic startup prompt is sent, and separately authorized ordinary Outbox handling remains unchanged

### Requirement: Restart quota and capacity logging

The pulse SHALL start the PM at most `TEAM_PULSE_MAX_RESTARTS` times per hour (default 5). Beyond that it MUST
stop starting the PM and warn instead. Each tick MUST append one line to `.pi/team/state/capacity.log` carrying the
timestamp and the measured capacity readings — the RAM/swap figures and the agent estimate plus, for the temp root
and the worktrees root, the available bytes and free inodes — so capacity has a trend across the filesystem
dimension too, not just a current value.

A PM start for an eligible self-Reminder SHALL use this same quota and the existing capacity and starting/identity guards; it SHALL NOT gain a separate restart allowance.

#### Scenario: The quota refuses further restarts

- **GIVEN** the PM is not running and the restart log already shows `TEAM_PULSE_MAX_RESTARTS` starts in the last hour
- **WHEN** a tick with pending work runs
- **THEN** it does not start a PM process and logs a warning about the exceeded quota

#### Scenario: Capacity is recorded per tick

- **GIVEN** `TEAM_DISK_STATS_FILE` holds figures for the temp root and the worktrees root
- **WHEN** two patrol ticks run
- **THEN** `state/capacity.log` has two new lines, each carrying the timestamp, the memory/swap figures and both
  filesystems' available bytes and free inodes

### Requirement: The pulse never manages tmux layout, agents or quota

The pulse SHALL NOT rebuild a missing session or window while `TEAM_PULSE_REBUILD_TMUX=0` (the default) — it
reports the state instead; it MUST NOT resume stopped agents; and it MUST NOT merge, change the board or directly
select a model or spend model quota itself. A correlated PM self-Reminder can trigger a Pi model turn under the
existing PM model; it gives Pulse no authority to change model policy. A stopped worker retains its assignment; patrol SHALL NOT reselect category policy or launch a fresh worker. A PM continuity/config refusal SHALL be reported with its explicit correction/fresh route, no PM launch and no consumed restart slot. Those are the PM's calls (`team up`, `team resume`).

#### Scenario: A missing window is reported, not rebuilt

- **GIVEN** `TEAM_PULSE_REBUILD_TMUX=0` and no PM window in the session
- **WHEN** a tick runs
- **THEN** the tick output reports the missing window and creates no new tmux window

#### Scenario: A stopped agent is not resumed

- **GIVEN** an agent with a recorded unfinished task whose window does not exist
- **WHEN** a tick runs with pending work
- **THEN** the agent is listed as pending work for the PM, and no agent window is started

#### Scenario: A Reminder does not override a missing PM-window guard

- **GIVEN** a queued self-Reminder, no PM window and `TEAM_PULSE_REBUILD_TMUX=0`
- **WHEN** Reminder-only recovery is considered
- **THEN** it reports the missing window and does not create one or select a fresh model

### Requirement: The old command names keep working during the alias period

Until the first major release after the rename (v2.0.0), `team watchdog up|down|restart|status|logs`,
`team watchdog-status`, `team install-watchdog`, `team uninstall-watchdog` and the `--no-watchdog` flags of
`team monitor` and `team bootstrap` MUST keep working, and every alias command SHALL print the deprecation line
`[deprecated] team watchdog 已改名 team pulse（别名保留到 v2.0.0）` as the first line of its output.

#### Scenario: The alias reports itself as deprecated

- **WHEN** `team watchdog status` runs
- **THEN** the first line of stdout is `[deprecated] team watchdog 已改名 team pulse（别名保留到 v2.0.0）`
- **AND** the remaining output reports the resolved window and the interval, as `team pulse status` does

### Requirement: Legacy environment variable names are read during the alias period

`TEAM_WATCH_INTERVAL`, `TEAM_WATCH_NUDGE_GAP`, `TEAM_WATCH_MAX_RESTARTS`, `TEAM_WATCH_PENDING_BOARD`,
`TEAM_WATCH_REBUILD_TMUX` and `TEAM_WATCH_WINDOW` MUST keep taking effect until v2.0.0. The effective value is
`TEAM_PULSE_<NAME>` when it is set, else `TEAM_WATCH_<NAME>`, else the default; `team pulse status` SHALL name every
legacy variable it fell back to.

#### Scenario: A legacy interval is honoured and named

- **GIVEN** `TEAM_PULSE_INTERVAL` is unset and `TEAM_WATCH_INTERVAL=17`
- **WHEN** `team pulse status` runs
- **THEN** the output reports the interval as `17s` and names `TEAM_WATCH_INTERVAL` as the legacy source

#### Scenario: The new name wins over the legacy name

- **GIVEN** `TEAM_PULSE_INTERVAL=11` and `TEAM_WATCH_INTERVAL=17`
- **WHEN** `team pulse status` runs
- **THEN** the output reports the interval as `11s` and names no legacy variable

### Requirement: A running legacy window is migrated explicitly

While the resolved pulse window does not exist but a window named `watchdog` exists in `TEAM_SESSION`, `team pulse`
SHALL treat the `watchdog` window as the running backend; `team pulse status` and `team doctor` SHALL name it as
legacy and name `team pulse restart` as the migration. `team pulse up` in that state MUST create no window. `team
pulse restart` SHALL remove both window names and leave exactly one patrol window, named `TEAM_PULSE_WINDOW`.

#### Scenario: A legacy window is recognized, not doubled

- **GIVEN** a session whose only patrol window is named `watchdog` and the resolved window name is `pulse`
- **WHEN** `team pulse up` runs
- **THEN** no window named `pulse` is created
- **AND** the output names the legacy `watchdog` window and `team pulse restart`

#### Scenario: Restart leaves one window under the new name

- **GIVEN** a running `watchdog` window and no `pulse` window
- **WHEN** `team pulse restart` runs
- **THEN** `tmux list-windows -t <session>` contains exactly one patrol window, named `pulse`

### Requirement: The read-only commands report the pulse surface

`team paths` SHALL include the resolved window name and the effective interval under the keys `pulse_window` and
`pulse_interval`; `team doctor` SHALL name the backend `pulse` and SHALL name a legacy `TEAM_WATCH_*` variable when
one is the effective source.

#### Scenario: paths exposes the resolved pulse settings

- **WHEN** `team paths` runs
- **THEN** the JSON object has `pulse_window` equal to the resolved window name and `pulse_interval` equal to the
  effective interval in seconds

#### Scenario: doctor names the backend and the legacy source

- **GIVEN** `TEAM_WATCH_INTERVAL` is the effective interval source
- **WHEN** `team doctor` runs
- **THEN** the pulse check line contains `pulse` and names `TEAM_WATCH_INTERVAL`

### Requirement: A live degraded channel is reported by `team doctor` and `team status`

When a live `state/inbox-watch/<key>.degraded` record exists for the project's PM target — its `pid` is alive and its
`cwd` is inside the project, the same evidence rule `.reg` and `.skip` use — `team doctor` and `team status` SHALL
print one degradation line for the wake channel carrying the token `投递通道降级`, the recorded `errno`, the recorded
quota (`watches <used>/<max>`), the fact that the channel fell back to polling (`轮询`), and the remedy
(`fs.inotify.max_user_watches=524288`). While the target has a live registration and no live degraded record, the
degradation line MUST NOT appear — the channel check may report the registration as healthy. A record whose `pid` is
dead or whose `cwd` is outside the project MUST NOT produce the line. A degraded-but-registered target MUST NOT be
reported with the missing-registration wording (`没有 inbox-watch 注册`) or with the "no registration" remedy
(restart the PM process): the registration exists and only the wake mechanism degraded.

#### Scenario: A dry host is named, not reported as healthy

- **GIVEN** a fixture project whose PM target has a live registration and a live `.degraded` record with
  `errno=ENOSPC` and `watches=65312/65536`
- **WHEN** `team doctor` and `team status` run
- **THEN** both outputs contain `投递通道降级`, `ENOSPC`, `65312/65536` and `524288`
- **AND** neither output contains `没有 inbox-watch 注册`, and the doctor check line is a warning, not a pass

#### Scenario: A stale record is not evidence

- **GIVEN** the same record whose `pid` no longer exists
- **WHEN** `team doctor` and `team status` run
- **THEN** neither output contains `投递通道降级`

#### Scenario: A healthy channel stays quiet

- **GIVEN** a fixture project whose PM target has a live registration and no `.degraded` record
- **WHEN** `team status` runs
- **THEN** the output contains no `投递通道降级` line

### Requirement: `team doctor` reports the inotify headroom of the wake channel

`team doctor` SHALL print one inotify headroom line for the wake channel carrying: the value of
`/proc/sys/fs/inotify/max_user_watches` (or that it cannot be read), the current user's counted inotify watch usage
only when a complete same-UID scope can be established (otherwise `unknown` — a partial count MUST NOT be presented
as the total), and a one-shot registration probe verdict — `ok`, the errno, or `unavailable` when no JS runtime
resolves.
The probe registers one watch on a private temporary directory and removes it; its verdict, not the counted usage,
is what decides the warning. The line MUST warn — without making `team doctor` exit non-zero — when the probe is not
`ok` or when the known headroom is below `TEAM_INOTIFY_MIN_FREE` (default 1024, non-numeric falls back), and the
warning MUST name the remedy `fs.inotify.max_user_watches=524288` together with Syncthing and VSCode as common
consumers of the quota. Raising the quota is an operator action: no command of this tool may attempt it.

#### Scenario: A working host reports the quota and the probe verdict

- **GIVEN** an environment where a watch registers and the default threshold
- **WHEN** `team doctor` runs
- **THEN** exactly one line names the inotify headroom, carries the `max_user_watches` value and the verdict `ok`
- **AND** `team doctor`'s exit status is unchanged by this check

#### Scenario: A low headroom warns with the fix

- **GIVEN** `TEAM_INOTIFY_MIN_FREE` set above the known free headroom
- **WHEN** `team doctor` runs
- **THEN** the line is a warning naming `524288`, `Syncthing` and `VSCode`
- **AND** `team doctor` does not fail on this check

#### Scenario: A probe that cannot register is a visible warning

- **GIVEN** a fixture whose resolved JS runtime makes the probe report `errno=ENOSPC`
- **WHEN** `team doctor` runs
- **THEN** the line names `ENOSPC` and the remedy, and the check is a warning rather than a pass

#### Scenario: Without a runtime the probe says unavailable, never ok

- **GIVEN** an environment where no JS runtime resolves
- **WHEN** `team doctor` runs
- **THEN** the line reports the probe as `unavailable` and warns, and it does not claim the headroom is fine

### Requirement: A dead pane is a seat condition with a readable scene, and never a running seat

The condition the read-only surfaces report for a seat SHALL distinguish four observable cases:
`running` (an agent is proven alive in the pane), `exited` (the window and its pane are alive, no
agent is alive in it), `dead` (the pane is dead, its window retained), and `absent` (no window). The
`running` case MUST keep the proof rule unchanged — a dead pane, a dead recorded pid, or a merely
existing window MUST NOT be reported as running. `team roster` SHALL print the three window-bearing
conditions distinguishably, the dead one carrying the pane's exit evidence (`status=<n>` or
`signal=<n>`), and its legend SHALL name what each of them means. `team status <ID>` SHALL print the
condition of the seat recorded for that task, the exit evidence when it is known, and the last
`TEAM_AGENT_SCENE_LINES` lines (default 40; a non-numeric value falls back to the default) of the
seat's most recent death or agent-exit record, labelled with the source it read and that record's
time. The sources are ordered by recency — a retained dead pane's screen read with its scrollback
(`capture-pane -S -`, bounded afterwards; the visible screen alone can lose the last line, measured),
then `state/dispatch-<agent>-pane-dead.txt`, then `state/dispatch-<agent>-tail.txt` — and a seat with
none of them MUST be described without any scene block.

The machine-readable agents block (`team __panel-data --block agents`, and through it the `agents`
block of `team monitor --json`) SHALL make every seat's condition readable without a human rendering:
the existing `state` key keeps its vocabulary (`running`/`exited`/`absent`) so no consumer is told
something false, a `pane` key carries `live`/`dead` whenever a window exists, and a `pane_exit` key
carries `status=<n>` or `signal=<n>` when that evidence is known. A dead pane MUST NOT be reported in
that block as `running`. `team doctor` SHALL name a dead-pane seat in one warning line carrying the
exit evidence and the scene command (`team status <ID>`), and MUST print no such line when no pane is
dead; `team digest` SHALL name a dead-pane seat together with its recorded task.

A retained window is an anomaly only while its seat has an unfinished recorded task: after
`team close <ID> --keep-window` (which clears the seat's recorded task) or `team teardown`,
`team digest`, `team doctor` and the pending counts (the pulse's stopped-agent signal, visible as the
`stopped` field of `team __panel-data --block pending`) MUST NOT report that window as an abnormal
exit or a stopped agent, while `team roster` still prints its honest condition. All of these readers
SHALL be read-only: no file under `.pi/team/state/` may change contents or timestamps because of them.

#### Scenario: The four conditions are distinguishable and the proof rule is untouched

- **GIVEN** a fixture project with one agent proven alive in its window, one window whose agent has
  exited (a live pane, no agent), one window whose pane was killed (`pane_dead=1`,
  `pane_dead_signal=9`), and one seat with no window
- **WHEN** `team roster` runs and `team __panel-data --block agents` (equivalently the `agents` block
  of `team monitor --json`) is read
- **THEN** the four rows carry four distinct conditions — the dead one naming `signal=9` — and no row
  is reported as running except the one whose agent was proven alive
- **AND** the machine block carries `pane=live` for the running and exited seats, `pane=dead` with
  `pane_exit=signal=9` for the dead one, and `state=absent` with no `pane` key for the seat without a
  window, while no entry carries `state=running` on weaker evidence than the proof rule
- **AND** no file under `.pi/team/state/` differs in contents from the fingerprint taken before the
  reads

#### Scenario: `team status` shows the evidence and a bounded scene from the newest record

- **GIVEN** the dead-pane seat of the previous scenario, its retained screen holding at least five
  marker lines, and `TEAM_AGENT_SCENE_LINES=2`
- **WHEN** `team status <ID>` runs for the task recorded on that seat, and then for a task whose seat
  is proven alive and has no death or exit record
- **THEN** the first output names the seat, its condition, `signal=9`, the scene source and that
  record's time, and shows exactly the two last scene lines including the marker line
- **AND** the second output shows the seat's condition and prints no scene block

#### Scenario: `doctor` names the dead seat with the way to the scene, and stays quiet otherwise

- **GIVEN** the fixture of the first scenario
- **WHEN** `team doctor` runs, and then runs again against a fixture whose every pane is alive
- **THEN** the first run prints one warning line naming the dead seat, `signal=9` and
  `team status <ID>`, and the command's exit status is unchanged by that check
- **AND** the second run prints no such line and no `signal=` warning

#### Scenario: A deliberately kept window is not an abnormal exit

- **GIVEN** a seat whose task `<ID>` was closed with `team close <ID> --keep-window` (the window is
  still there, the seat's recorded task is cleared, its pane dead from the fixture's kill), and a
  second seat that still has an unfinished recorded task and a dead pane
- **WHEN** `team roster`, `team digest`, `team doctor` and `team __panel-data --block pending` are
  read
- **THEN** the closed seat's window is not reported as an abnormal exit, is not counted in the
  block's `stopped` field, and `team digest` names it with no task — while the second seat IS named
  as an anomaly with its task and its exit evidence
- **AND** `team teardown --agent` on the closed seat removes the window, after which the surfaces
  report it as having no window

### Requirement: `team doctor` reports the temp root's headroom

`team doctor` SHALL print one row for each filesystem a worker will write to — the temp root (**the path the one
resolver returns**, with the source it resolved it from, not a default computed here) and the worktrees root
(`TEAM_WORKTREES_DIR`; one row when both resolve to the same filesystem) — carrying the
resolved path, the free and total bytes **and** the free and total inodes of its filesystem, or a statement that a
figure (or the filesystem's inode table) cannot be read, and a verdict. A row MUST warn — without making
`team doctor` exit non-zero — when the free bytes are below `TEAM_TMP_MIN_FREE_MB` (default 1024) or the free
inodes are below `TEAM_TMP_MIN_FREE_INODES` (default 100000; a non-numeric value falls back to the default), and
the warning MUST name the figures it measured, the threshold it crossed, that the next dispatch will be refused
and the remedy (`bash skills/teamsmith/tests/tmp-hygiene.sh --status`, then `--sweep`, for the temp root). When
the path or a figure cannot be read the row SHALL say so and MUST NOT report the headroom as fine. The rows MUST
read nothing inside the paths and MUST NOT delete anything; raising the headroom is an operator action (as with
the inotify quota, the sibling host-resource row). Why a full filesystem is a gate risk, and the measured floor
behind the defaults: the `test-tmp-hygiene` change's `design.md`, the `capacity-floor-disk` change's `design.md`
and `references/troubleshooting.md`.

The temp root's row SHALL name its resolution source. A resolved default that does not exist yet SHALL NOT be
reported as unreadable: the row SHALL say the directory does not exist yet, name the nearest existing ancestor it
measured, and MUST NOT create anything. When the gate's published lock path lies on a filesystem no judged row
already covers, the doctor SHALL add one **warning-only** row for that filesystem, naming the lock path and its
figures — a full lock filesystem stops a gate from taking its lock, and it MUST NOT refuse a dispatch, so that row
is a warning and never a dispatch floor.

#### Scenario: A healthy temp root is reported with its numbers

- **WHEN** `team doctor` runs with both figures above their thresholds
- **THEN** its temp root row names the resolved path, the free/total bytes and the free/total inodes, and the
  check passes — and the doctor's exit status is unchanged by this check

#### Scenario: A low temp root warns with its remedy and does not fail the doctor

- **GIVEN** `TEAM_TMP_MIN_FREE_MB` set above the free bytes actually measured
- **WHEN** `team doctor` runs
- **THEN** the row is a warning naming the measured figures, the threshold it crossed, that the next dispatch will
  be refused and the `tmp-hygiene.sh` remedy, and `team doctor` still exits 0

#### Scenario: A low worktrees filesystem warns with the same floor

- **GIVEN** `TEAM_DISK_STATS_FILE` holds a worktrees root row below `TEAM_TMP_MIN_FREE_INODES`
- **WHEN** `team doctor` runs
- **THEN** the worktrees root's row warns, names that path and the inode figure it measured, and `team doctor`
  still exits 0

#### Scenario: An unreadable temp root is never reported as healthy

- **GIVEN** a resolved temp root that does not exist
- **WHEN** `team doctor` runs
- **THEN** its row states that the figures could not be read and the check is a warning, not a pass, and it does
  not invent a number

#### Scenario: A filesystem without an inode table reports no inode verdict

- **GIVEN** the worktrees root's filesystem reports a zero inode table
- **WHEN** `team doctor` runs
- **THEN** its row says no inode figure is available for it and does not warn or pass on an inode number

#### Scenario: The temp root's row says how the path was resolved

- **GIVEN** a run with the project's pin selected and another with the platform default selected
- **WHEN** `team doctor` prints its temp root row in each
- **THEN** each row names the resolved path and its source, and the two rows differ exactly in path and source

#### Scenario: A not-yet-created default is reported through its ancestor, not as unreadable

- **GIVEN** the resolved default directory absent, its parent writable
- **WHEN** `team doctor` runs
- **THEN** the row names the resolved path, says it does not exist yet and names the ancestor it measured, creates
  nothing, and is not reported as "cannot read" and not as healthy — it carries the ancestor's verdict

#### Scenario: A full lock filesystem warns and refuses no dispatch

- **GIVEN** a resolved temp root and a worktrees root above both floors, and a `TEAM_DISK_STATS_FILE` whose row for
  the published lock path's filesystem is far below the floor
- **WHEN** `team doctor` runs and then `team dispatch dev T1.1 <brief> --print` runs
- **THEN** the doctor prints a warning row naming that filesystem and the lock path, still exits 0, and the dispatch
  is not refused for it

### Requirement: A seat death has a classified cause from a closed set, and an unknown death is never given one

When a seat with an unfinished recorded task is not running (its window is gone, its agent has exited, or
a dead pane is retained), the classification SHALL answer with one category from the closed set `quota`
(quota / usage limit), `balance` (insufficient balance), `rate_limit`, `window` (context overflow),
`auth`, `normal` (clean exit) or `unknown`, and the read-only surfaces SHALL report it whenever it is an
abnormal death (any category except `normal`). A category other than `normal` and `unknown` SHALL require the
vendor error's shape on the evidence line — an error frame (a line framed as `Error:`/`error:`, an HTTP
status beside a provider error code such as `403 permission_error`, or a JSON error object) together with
that category's wording. A line that merely mentions a term (`quota`, `额度`, `rate limit`) without that
shape MUST NOT produce that category. The classification SHALL read only a bounded tail: at most
`TEAM_DEATH_SCAN_LINES` lines of the pane-side scene (default 40; a non-numeric value falls back to the
default) and a bounded tail of the pi session file.

The cause SHALL be derived from two evidence sources, naming the one it read: ① the tmux corpse scene, in
the recency order the seat's scene block already uses (a retained dead pane's screen read with its
scrollback, then `state/dispatch-<agent>-pane-dead.txt`, then `state/dispatch-<agent>-tail.txt`), and ②
the last error of the pi session file named by the current complete assignment SID and worktree. When both sources yield a cause,
the more specific one SHALL win — a category other than `unknown` over `unknown`, then the newer record
time, then the session source — and the reported source SHALL name which one was read. When neither
source is readable or no shape matches, the cause SHALL be `unknown`: the surfaces MUST NOT guess a
category. The raw evidence line SHALL be kept beside the category on every surface that reports it.

`normal` SHALL require positive clean-exit evidence — the current launch's exit evidence exists with
status `0`, or the retained pane is dead with `pane_dead_status=0` — and MUST NOT be treated as an
abnormal death: it produces no cause line, no death record and no knock. A death showing a non-zero or
signal exit without a recognized error frame is `unknown`, not `normal`.

#### Scenario: A synthetic quota frame classifies as quota with its raw line

- **GIVEN** a fixture seat whose corpse scene ends with
  `Error: 403 permission_error: reached your weekly (7-day) usage limit` and whose recorded task is
  unfinished
- **WHEN** the seat surfaces run (`team status <ID>` and `team __panel-data --block agents`)
- **THEN** the cause is `quota`, the reported source is the pane, and the raw line above appears beside it

#### Scenario: A provider frame that also looks like an auth error stays quota

- **GIVEN** the fixture of the previous scenario (a `403 permission_error` carrying `usage limit`)
- **WHEN** the surfaces report the cause
- **THEN** the category is `quota` and not `auth`

#### Scenario: Prose that merely mentions a term is not a classification

- **GIVEN** a fixture seat whose corpse scene's last lines are prose containing `quota` with no error
  frame and no provider error shape
- **WHEN** the patrol classifies that death
- **THEN** the cause is `unknown`, no category is claimed, and the prose line is kept as the raw line

#### Scenario: No readable evidence is an unknown death, never a guess

- **GIVEN** a fixture seat with a recorded unfinished task, no window and no readable session file
- **WHEN** its death is read
- **THEN** the cause is `unknown`, the output states that no source could be read, and no category wording
  appears

#### Scenario: A clean exit is not an abnormal death

- **GIVEN** a fixture seat whose latest launch wrote exit evidence with status `0` and whose scene has no
  error frame, with a recorded unfinished task
- **WHEN** a patrol tick and the seat surfaces run
- **THEN** no cause line appears, `state/deaths.log` gains no record for it, and no knock is sent

### Requirement: A cause belongs to the current launch of a seat, never to a previous one

Every reported cause SHALL carry an identity of `(seat, category, anchor)`, where the anchor is the seat's
current launch nonce when the evidence belongs to that launch, else the dead pane's `pane_dead_time`, else
its pane id, else a hash of the raw line. Evidence whose record time is older than the seat's recorded
`started` — or whose exit-evidence nonce is not the current launch's — MUST NOT be attributed to the
current launch. Session evidence SHALL match the committed SID/worktree as well as current launch time; missing assignment/session identity is unavailable, not a reason to choose the base or latest session. After a restart (`team dispatch`, `team resume`) the seat SHALL show no cause until a
death of the new launch has its own evidence, and a death of the same category after a restart SHALL be a
new identity (a new record and a new knock).

#### Scenario: A restart does not inherit the old cause

- **GIVEN** a fixture seat whose current launch died with a classified `quota` cause
- **WHEN** the seat is re-dispatched (a new launch nonce and `started`) and its surfaces run
- **THEN** no cause from the previous launch is shown on `team status`, `team digest` or the agents block

#### Scenario: One death keeps one identity across ticks

- **GIVEN** the quota death of the first scenario and its record in `state/deaths.log`
- **WHEN** the patrol runs three ticks without new evidence
- **THEN** the death keeps one identity and the record file gains no second line for it

#### Scenario: A second death after a restart is a new death

- **GIVEN** the same seat, restarted, whose new launch dies with the same category and the same wording
- **WHEN** its cause is read
- **THEN** the identity differs from the previous death's (the anchor is the new launch) and the surfaces
  report the new death

### Requirement: The seat surfaces name the cause, its source and the raw evidence line

`team status <ID>` SHALL print, for the seat that records that task, the seat's condition and — when the
seat has an abnormal death — one cause line carrying the category, the source it was read from
(`pane`, `session` or `recorded`), the record time when known, and the raw evidence line. `team digest`
[1] SHALL name each stopped seat's category beside the `停了的 agent` count instead of the bare count.

These readers SHALL remain read-only — no file under `.pi/team/state/` may change contents or timestamps
because of them — and a running seat, or a seat whose task was finished (`team close --keep-window`),
SHALL show no cause. When the live evidence is no longer readable, a surface SHALL fall back to the newest
`state/deaths.log` record whose anchor belongs to the seat's current launch, labelled as recorded;
without such a record it SHALL print no cause rather than a guess.

#### Scenario: status prints the cause, its source and the raw line

- **GIVEN** the quota corpse fixture with the dead pane retained and an unfinished recorded task
- **WHEN** `team status <ID>` runs
- **THEN** the output names the seat, its condition, the cause `quota`, the source `pane` and the raw
  `403 permission_error` line

#### Scenario: digest names the category beside the count

- **GIVEN** the same fixture and one more stopped seat with no readable evidence
- **WHEN** `team digest` runs
- **THEN** the `停了的 agent` count in [1] names the first seat as `quota` and the second as `unknown`

#### Scenario: A finished or running seat shows no cause

- **GIVEN** a fixture seat whose task was closed with `team close <ID> --keep-window`, and a seat proven
  alive, both beside a corpse scene holding an error frame
- **WHEN** `team status <ID>` and `team digest` run
- **THEN** neither the closed seat nor the running seat carries a cause line

#### Scenario: The recorded fallback covers a vanished scene

- **GIVEN** a seat whose death was recorded in `state/deaths.log`, whose corpse scene was then removed
  and whose window is gone
- **WHEN** `team status <ID>` runs
- **THEN** the cause is reported with source `recorded` and the raw line from the record, and no newer
  death is invented

### Requirement: The patrol reports each abnormal death exactly once, and never a normal one

On each tick the patrol SHALL classify the current launch's death of every seat with an unfinished
recorded task that is not running. When the category is not `normal` **and at least one source is
readable** (a pane-side scene, tail or exit evidence, or a session-side error), it SHALL append one
record to `state/deaths.log` for the death's identity and enqueue exactly one knock for it, writing the record
before the knock so that a crash cannot produce a second one. A repeated tick for the same identity MUST
send nothing new; `normal` MUST produce no record and no knock; `unknown` SHALL be reported as unknown and
the knock MUST NOT name a cause. A stopped seat with no readable source SHALL still be classified and
surfaced as `unknown` and named by the pending summary, but MUST NOT produce a dedicated knock (there is
nothing to carry beyond the standing wake line). Under `team standby on` no knock is sent (the standing
rule) and the death stays unreported until a tick can deliver it, after which it is sent exactly once.
The pending summary the patrol already computes SHALL name the stopped seats with their categories, so
the existing PM start path still carries the reason.

#### Scenario: Three ticks on one death produce exactly one knock and one record

- **GIVEN** the quota corpse fixture and a PM window that is running (or absent, with the outbox draining
  later)
- **WHEN** `team watch --once` runs three times
- **THEN** `state/deaths.log` holds one record line for that identity and the delivery queue holds one
  knock for it, with no second entry after the second and third ticks

#### Scenario: A garbage frame knocks once as unknown

- **GIVEN** a fixture seat whose corpse scene's last frame is an unrecognized error line
- **WHEN** the patrol runs
- **THEN** exactly one knock is sent, it names the seat and the category `unknown`, and it names no other
  category and makes no cause claim

#### Scenario: A normal exit is silent

- **GIVEN** the clean-exit fixture of the first requirement (exit status `0`, no error frame)
- **WHEN** the patrol runs
- **THEN** no record and no knock are produced for it

#### Scenario: Standby defers the knock instead of losing it

- **GIVEN** `team standby on --reason "…"` and an unrecorded abnormal death
- **WHEN** a tick runs under standby and a later tick runs after `team standby off`
- **THEN** the standby tick sends nothing, the later tick sends exactly one knock for that death, and a
  further tick sends nothing more

#### Scenario: A death with no readable source is named, not knocked twice

- **GIVEN** a stopped seat with an unfinished task, no window, no corpse and no readable session file
- **WHEN** the patrol runs
- **THEN** the pending summary names it as `unknown`, no dedicated death knock and no `state/deaths.log`
  record are produced for it, and no category is claimed

### Requirement: SID-linked evidence follows the committed launch rather than a neighboring session

Session-side size/activity/death readers SHALL identify the complete current assignment's SID and worktree and retain their existing bounded-read and nonce/time attribution rules. A newer neighboring session, oversized base SID, or another task's error SHALL not be attributed to the current launch. Missing identity/file is unavailable (size may be zero only for a known fresh SID not yet created); pane/recorded evidence remains available under its own rules. Dead/exited/absent workers do not consume running model concurrency, and patrol never chooses another worker model or resumes it. Synthetic fixture HOME/session files are allowed; tests SHALL NOT read real user history.

#### Scenario: Neighboring and base sessions cannot contaminate evidence
- **GIVEN** current SID A, larger base SID and newer neighboring SID B with quota error, under fixture HOME
- **WHEN** roster/ps, activity and death surfaces run
- **THEN** size/activity/errors come only from A; B/base cannot cause an overflow/death claim for A, and all reads stay bounded/read-only

#### Scenario: Live size is not the launch snapshot
- **GIVEN** fresh SID A with recorded sid_bytes=0
- **WHEN** A's synthetic file grows after launch and reads run twice
- **THEN** displayed current byte/token estimate grows, snapshot stays 0 and resume retains A; deleting A yields unavailable rather than choosing B

#### Scenario: Missing metadata and stopped workers stay honest
- **WHEN** assignment/SID is missing or malformed and a stopped seat retains an unfinished task
- **THEN** readers state unavailable identity, preserve task/evidence, count no running-model slot and patrol only notifies PM; explicit PM resume uses normal assignment guards

### Requirement: Ordinary patrol distinguishes running-PM actions from recovery

Each tick SHALL record capacity. For a running PM, only newly actionable PM items from the same current-action read as `team digest` qualify. A notice SHALL group only qualifying items, in plain English, naming each subject, change, next step and source. For a non-running PM, the existing pending-count decision, guarded startup and quota SHALL remain. The board inputs to both decisions SHALL use the task table defined in `board-and-status`. Standby suppresses ordinary sending and startup; direct delivery, death knocks and scheduled self-Reminders remain separate.

#### Scenario: Counts and running-PM actions can disagree in either direction

- **GIVEN** unread traffic, an active worker with a running job, or stopped seats with no attributable action, and no current PM action
- **WHEN** `team watch --once` runs with a running PM
- **THEN** capacity is recorded and there is no ordinary notice
- **AND** a later distinct PM action backed by an actual independent review result is noticed even if the count reader returns zero

#### Scenario: A group contains only new PM items in task priority order

- **GIVEN** two new PM task actions, an older unresolved action already noticed, a task still owned by a verifier, and manual mail or a meeting turn
- **WHEN** the running-PM patrol runs
- **THEN** it submits one `[pulse]` notice naming only the two new actions, each with a source, in the task order defined by `board-and-status`
- **AND** the mail and meeting originals remain in their existing views, not in an ordinary notice; existing direct delivery is unchanged

#### Scenario: A draft continues to hold an ordinary notice

- **GIVEN** a new PM action and a running PM with a draft on the existing guarded terminal route
- **WHEN** `team watch --once` runs
- **THEN** the draft is unchanged, the ordinary notice is recorded and the existing Outbox holds the single payload naming the action; queued does not mean submitted or accepted

#### Scenario: A running PM does not lose a real action to another table

- **GIVEN** a running PM, board actions enabled, a new assignable task, a real task with no readable brief, and external rows using the assignable task's ID and an unrelated ID
- **WHEN** ordinary patrol reads the board
- **THEN** it records the real missing-brief diagnostic and attempts an ordinary notice naming the assignable task, without a diagnostic or notice from the external rows

#### Scenario: Non-running recovery does not use the running-PM action filter

- **GIVEN** a fixture PM that is not running and no old pending signals, with an empty task table and only `todo` and `blocked` rows in a separate table
- **WHEN** a tick runs with board pending counts enabled
- **THEN** it records capacity but neither submits an ordinary notice nor starts the PM
- **AND WHEN** a legacy signal appears (unread notification, task report awaiting review, blocked board row, stopped worker with unfinished recorded work, unread peer meeting turn in a nonclosed meeting including an expired one, or board pending work admitted by `TEAM_PULSE_PENDING_BOARD`)
- **THEN** the existing startup, identity, Standby and quota decision and the original count summary still apply, even if the running-PM action read would find nothing
- **AND** a scheduled self-Reminder retains its separate admission and recovery behavior

### Requirement: Ordinary reminders track individual facts and their delivery evidence

For a running PM the patrol SHALL distinguish newly actionable facts from prior attempts, same-fact direct delivery and recipient processing. A fact already queued, held, submitted or of uncertain send outcome MUST NOT be submitted again by patrol. Retry is permitted only on positive evidence that the attempt never reached a delivery path, subject to `TEAM_PULSE_NUDGE_GAP` measured from that attempt. No notice record or delivery outcome is PM acceptance.

#### Scenario: A replacement at the same count is noticed without replay

- **GIVEN** an independent native review result for revision A was noticed, and a new independent run yields a result bound to materially different revision B with the same old counts
- **WHEN** a tick runs inside the old gap with that result current and no same-fact direct attempt precluding an ordinary notice
- **THEN** only the new result for B is named, with a next step to check the result, not to assign a verifier, assert a new handoff or approve a merge
- **AND** before the run for B, a changed branch and report with a clean `[auto]` turn and an old `review` row do not prove handoff or qualify; later count-only changes, removals, label edits, same-score reorder, report-only corrections, replayed receipts and expiry of the gap do not produce another notice

#### Scenario: Evidence, not silence in a log, controls another attempt

- **GIVEN** one qualifying current fact without a direct notice, another for which a same-fact direct notice is queued or submitted, and another with an ambiguous send outcome
- **WHEN** the patrol runs
- **THEN** only the first is eligible and its own attempt is recorded before handing it to the existing delivery path
- **AND** only an attempt positively refused for no eligible target before queueing or submission can be retried at the gap boundary without shifting it on silent ticks; a generic delivery failure or missing, rotated or ambiguous receipt does not give permission to retry
- **AND** another new fact is not suppressed by the first fact's gap

#### Scenario: Overlapping ordinary ticks decide once even with different temp roots

- **GIVEN** two ordinary ticks for the same project overlap with different temporary directories and the same new fact
- **WHEN** the running-PM ticks reach ordinary delivery
- **THEN** only one reserves that fact and hands off one ordinary notice; the other uses the latest project state and does not repeat it
- **AND** a tick that acquires its turn to decide after Standby was enabled, or cannot reliably read Standby at the decision, does not reserve or hand off a notice; a notice already queued by an earlier decision is not withdrawn
- **AND** existing independent delivery and non-running recovery are not serialized by this ordinary decision.

#### Scenario: Standby and observer reads do not spend an unsent reminder

- **GIVEN** Standby is on, a new fact remains actionable, and a previous fact was already noticed
- **WHEN** ticks and read-only digest or details views run, then Standby is turned off and a tick runs with the PM running
- **THEN** no ordinary notice or startup occurs in Standby, the backlog remains visible, the observer reads change no delivery, read or reminder state, and only the still-actionable previously unattempted fact is noticed after Standby

#### Scenario: An unavailable source is not an empty source, and a return needs evidence

- **GIVEN** a previously noticed action is hidden by a source read failure while another source proves a new action
- **WHEN** patrol and digest run, then the failed read recovers with the same action
- **THEN** the failure is named, the other action is noticed, and recovery does not replay the first one
- **AND** a reliably observed resolution or withdrawal can retire that action's current eligibility; a real return or reopening with a new PM step can qualify, but an empty result, edit to a timestamp, or return of a late receipt cannot alone establish a new occurrence

#### Scenario: Upgrade does not map old category signatures to delivery receipts

- **GIVEN** an old count or category reminder record, a still-current identifiable action with no matching attempted delivery and a second action demonstrably in the direct delivery path
- **WHEN** the first ordinary running-PM tick with the new reader runs
- **THEN** the first action can be noticed once and the second is not duplicated; old counts, stale traffic and unverifiable historic records are not imported as new actions or as proof an action was sent
