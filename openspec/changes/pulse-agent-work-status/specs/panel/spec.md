## MODIFIED Requirements

### Requirement: The agent table keeps today's fields and adds the branch columns the PM asks for

The agent table SHALL keep one row per roster agent with the name, the window state in a closed vocabulary
(`running`, `exited`, `absent`), the recorded task id, the idle time and the event count (when the width allows), and
SHALL add the branch name, a dirty marker, the number of commits ahead of the protected branch and the estimated
session size; those four come from the same read-only subcommands (`team_git_cols`, `team_session_tokens_est`) that
`team status` already uses. The uptime (`elapsed`) SHALL leave the table and stay available in `--json`. A row whose
window is gone but whose recorded task is unfinished SHALL still name that task, because that row is how the PM sees
a stopped agent.

The agent row SHALL distinguish a proven open session from proven work in it. The agents block and
`team monitor --json` SHALL carry optional `work_status: "busy" | "idle"` only for a running seat
with matching project, seat, live process and committed, delivered Pi session identity. Busy SHALL
start on Pi's actual `agent_start`, not submission or preparation; there is no promised update for
preparation before actual start or standalone compaction. A tool, intermediate run or message end
MUST NOT clear busy while Pi will continue. Idle MAY be reported after confirmed initialization or
final settlement. The field SHALL be absent when evidence is missing, unreadable, demonstrably
invalidated or changed to a different process or session. A successfully bound new instance SHALL
invalidate its predecessor even when it has no work value yet. When both publication and revocation
fail and the old record remains readable under the same identity, the extension SHALL report the
failure; the panel cannot distinguish that old sample. For a running seat, the full state cell in
Pulse and `team monitor --print` SHALL show **处理中 / Busy** or **空闲 / Idle** when evidenced,
otherwise **会话已打开 / Session open**. The existing exit and death labels and fields SHALL retain
their meaning; a non-running row MUST NOT display session work.

The block SHALL carry an independent optional positive `background_jobs` count of recorded jobs
whose live identity and initiating seat worktree can be verified in this project. Copies of the
same live identity count once; conflicting origins for that identity count for neither seat. The
reader SHALL NOT infer the initiator from the job's execution directory or assign a job to a
particular turn or Pi process. There SHALL be no count or “none” claim where no job can be verified.
Render the count as an independent **后台作业 / Background jobs** indication, not as session work,
including when the seat is idle, has changed session, or no longer has a live session. Neither count
nor session work status SHALL influence the existing process state or any team operation. Both
additions are read-only from the panel and its observer commands, including when a state directory
is missing. Within the actual table width, shorten the new display text before consuming space
needed by a previously visible task or exit/death text. The existing minimal tier SHALL distinguish
the three open-session cases in text and use **后台 / Jobs** with the count when it fits the cell;
no added column, row or dependence on color.

#### Scenario: The added columns are real values

- **GIVEN** a fixture project with two agents, one of them in a worktree on a task branch with one uncommitted file
  and three commits ahead of the protected branch
- **WHEN** `team monitor --json` runs
- **THEN** that agent's entry carries its branch name, `dirty` true, `ahead` 3 and a non-empty `session_tokens`
  field, and `panel.agents` still carries `elapsed` while the printed table does not show the uptime token

#### Scenario: A stopped agent keeps its task visible

- **GIVEN** a fixture project whose `verify` window does not exist and whose recorded task is `P9`
- **WHEN** `team monitor --print` runs
- **THEN** the `verify` row reports the `absent` state and names `P9`

#### Scenario: A seat's verified session work is distinct from an open window

- **GIVEN** a running registered Pi worker ready for input, and another live worker with no current work evidence
- **WHEN** Pulse samples them before a request, during preparation before `agent_start`, after Pi starts the run,
  after a tool or message finishes while Pi will continue, and after Pi settles the whole request
- **THEN** the first row reports idle, still idle, busy, still busy, then idle; a preparation failure alone cannot
  leave it busy. The other row only reports an open session and carries no `work_status`; all these live rows
  retain `state: "running"`
- **AND** after cancellation the busy row does not become idle until Pi actually settles

#### Scenario: Work status follows verifiable session boundaries

- **GIVEN** a last successful busy record for a worker and an existing open agent row
- **WHEN** the record is unreadable, a reload or switch successfully invalidates the old instance's value,
  or the reader observes a different live process even with the same session ID
- **THEN** the old evidence does not supply work status; a live row shows only an open session until the
  current assigned instance supplies its own evidence
- **AND** when the panel adopts a fresh successful agents response that observes the worker's exit, the frame
  shows the existing exit state with no retained work label and keeps applicable exit or death evidence

#### Scenario: Background work follows verified initiating worktree, not session activity

- **GIVEN** one independently running recorded job initiated in a seat worktree but executed elsewhere
- **WHEN** Pulse samples the initiating seat while idle, after the initiating agent exits, and after a new Pi
  process takes over the seat
- **THEN** the initiating seat's row shows the same background count of one alongside its own session or exit
  status, and no row counts the job for its execution directory
- **AND** a same-origin copy in another known state root leaves the count unchanged; a copy naming a different
  origin for that live identity leaves neither seat with that count, and reading does not create any missing root
- **AND** after the job ends, its uncollected result does not keep the count visible

#### Scenario: The narrow row preserves both meanings

- **GIVEN** rows with verified busy, verified idle and an open session with no work evidence, including a row
  with verified background work and a neighboring stopped row with a task and a death cause
- **WHEN** the overview renders in Chinese and English in the minimal tier and at a compact two-column width
  where the original task and death text fit but the longest new state text plus them would not
- **THEN** the minimal sample distinguishes the three live states and the count within the row width, and
  the compact two-column sample shortens the new text and keeps the task and death cause readable

### Requirement: The activity column is part of the default layout and stays bounded and session-scoped

The panel SHALL show the activity column by default: `TEAM_MONITOR_ACTIVITY` changes its default from `0` to `1`,
and `--activity` / `--no-activity` keep overriding it in both directions. With the column off, `--json` SHALL carry
an empty `activity` array and the panel SHALL read no session or log file. The data layer's bounds SHALL survive the
rewrite: the activity covers only the windows of the current session, the tail read stays at the configured window
(default 64 KiB, hard cap 1 MiB) and the `truncated` / `tail_limit` markers are still reported. The built-in Pi source SHALL use the complete current assignment SID/worktree, never the latest neighboring/base session; a missing identity or missing recorded file yields unavailable with a reason. Explicit custom log-glob behavior remains frozen and unchanged. The last six lines of
the patrol's action log (`watchdog.log`, whose name the `watchdog` capability owns and
`rename-watchdog-to-pulse` renames) SHALL stay as the recent-actions column.

The activity column's timestamps, events and silence SHALL NOT supply the agent table's current work
status or background count. Turning the activity column off SHALL NOT turn off the two independent
readings or make their sources read session or log history.

#### Scenario: The column is on by default and off on request

- **GIVEN** a fixture project with `TEAM_AGENT_LOG_GLOB` pointing at a log holding the event `wrote the report`
- **WHEN** `team monitor --print` runs, and then `team monitor --print --no-activity`
- **THEN** the first output contains `wrote the report` and the second contains neither the event text nor the
  activity heading, and its `--json` counterpart carries an empty `activity` array

#### Scenario: The bounded read survives

- **GIVEN** a fixture log of 12 MiB
- **WHEN** `team monitor --json` runs
- **THEN** the activity entry reports `truncated` true and `tail_limit` 65536, and the recent-actions column in the
  printed frame has at most six lines

#### Scenario: Only this session's windows are watched

- **GIVEN** a fixture session with one agent window and one foreign window in another session
- **WHEN** `team monitor --print` runs in the fixture session
- **THEN** the activity column names the fixture session's agent and no window of the other session

#### Scenario: Hiding the activity column leaves verified work visible

- **GIVEN** a verified busy worker with no recent output and a verified background job
- **WHEN** `team monitor --json --no-activity` runs
- **THEN** the agents data still carries the worker's busy value and the separately verified job count,
  while `activity` stays empty
