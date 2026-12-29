# board-and-status Specification

## Purpose

The ledger the PM runs on: what the board statuses mean, when a task may become `done`, and how `digest`/`status`
surface work that was delivered but not verified or not wrapped up. Why status is a promise:
`references/philosophy.md` (principle 2) and `references/protocol.md`.

## Requirements

### Requirement: The board status vocabulary is closed

`team board set <ID> <status>` SHALL accept only `todo`, `wip`, `review`, `done`, `blocked` and `dropped`; any other
word MUST be rejected with the allowed set and MUST leave the row unchanged.

#### Scenario: A typo cannot invent a status

- **GIVEN** a board row `| T1.1 | first task | dev | - | - | todo |`
- **WHEN** `team board set T1.1 shipped` runs
- **THEN** the command exits non-zero, prints the allowed statuses, and `team board row T1.1` still reports `todo`

#### Scenario: A legal status is written to the row

- **WHEN** `team board set T1.1 review` runs
- **THEN** `team board row T1.1` reports `review` and the rest of the columns are unchanged

### Requirement: `done` means landed and pushed

In the OpenSpec workflow a task SHALL be marked `done` only after the review record says `PASS` **and** the task branch is an ancestor of the
protected branch **and** the protected branch is pushed. The PM verifies this with git (`git merge-base
--is-ancestor <branch> <protected>` must exit 0; `git status -sb` must not be ahead of the upstream) — status is not
evidence by itself.

#### Scenario: An unmerged branch cannot be done

- **GIVEN** task branch `task/T1.1-*` whose commits are not in the protected branch
- **WHEN** `git merge-base --is-ancestor task/T1.1-* <protected-branch>` runs
- **THEN** it exits 1, so the task must stay `review` (or `wip`) and must not be closed as `done`

#### Scenario: A merged and pushed branch may be done

- **GIVEN** the same branch after `merge --squash` + commit + push to the protected branch, and a review record with
  `PASS`
- **WHEN** `git merge-base --is-ancestor <the squash commit> <protected-branch>` runs and the branch is pushed
- **THEN** it exits 0 and `team board set <ID> done` may be used

### Requirement: Delivered-but-unverified work is detected

`team digest` SHALL list current, evidence-backed next steps for the PM, including committed task deliveries that need review, a check of which version is being reviewed, or phase-specific acceptance. It SHALL use the same current-action read as ordinary patrol, but SHALL include unresolved items regardless of notice attempts. It MUST distinguish these actions from counts, uncommitted or non-task reports, work owned by someone else and source-only records. It MUST NOT promise ordinary silence based on zero counts. If evidence proves a handoff or result but not its exact next disposition, it SHALL offer the applicable verification check, not a guessed assignment or acceptance. Existing status, count and diagnostic views SHALL remain available; these reads MUST NOT mark a notice read, accepted or attempted, or write any task or delivery state.

#### Scenario: A task report without a review is pending

- **GIVEN** an open task `T1.1` with `reports/T1.1-dev.md` committed to its own identified task branch, a separate existing record explicitly binding that revision to its handoff, and evidence of no corresponding review arrangement
- **WHEN** `team digest` runs
- **THEN** it names `T1.1`, its current candidate, the phase-appropriate next step and the source even if its ordinary notice was already attempted
- **AND** a draft, another task's copied report or a committed report without the required handoff evidence is not an assign-review action; the applicable diagnostic or source remains visible

#### Scenario: A milestone note is not pending work

- **GIVEN** `reports/P2-closure.md` exists with no matching board task
- **WHEN** `team digest` runs
- **THEN** it is not counted as a current PM action or as pending verification

#### Scenario: A task can be ready, in progress or waiting on someone else

- **GIVEN** with `TEAM_PULSE_PENDING_BOARD=1` a uniquely identified `todo` task has all required prerequisites proved complete, no current assignee at work, no outstanding delivery or job and any required phase authorization; a second task has an owned live job; and a third has only a `blocked` status or an unbound prose request
- **WHEN** digest reads the current records
- **THEN** it offers assignment for the first, leaves the second with its current owner, and only shows the known state and source for the third
- **AND** the first is not offered with the setting off; a dropped prerequisite or unknown evidence does not qualify
- **AND** a structured request with verifiable PM responsibility can be a PM action; a wait for a human or another worker is not. After resolution the current evidence, not the old blocked row or its timestamp, determines the next owner and action

#### Scenario: A verification result or follow-up binds to the assessed content

- **GIVEN** an old candidate was reviewed, later commits change both relevant content and the author's report, the author's turn ended cleanly at that revision, and the board still says `review` without an existing independent record of the new handoff
- **WHEN** digest and ordinary patrol read the records
- **THEN** digest presents the changed revision, report and last reviewed revision as source material; it does not call the update a delivery or recommend assignment and patrol does not issue a new-delivery notice
- **AND** only if existing evidence explicitly establishes the exact handoff can an unresolved related arrangement prompt a check of which version is under review; an established current arrangement keeps work with the verifier and only confirmed absence permits assignment. A report-only or ledger-only edit is not changed verified material.
- **AND** a new, clean and actually-run native result bound to a subject and exact reviewed object can prompt PM to check the result (`PASS`, `FAIL` or `TIMEOUT`), not assert a handoff, candidate vs merged stage or PM acceptance without separate proof; a dirty, skipped or unbound run is shown as source only, and failure never grants approval.

#### Scenario: Job and interruption records do not turn receipts into PM actions

- **GIVEN** an exact job owner and run identity, a current task assignment, and readable completion, harvest or abnormal exit evidence as applicable
- **WHEN** digest reads the tasks
- **THEN** live or harvestable work stays with the owner while they can handle it; a confirmed unharvested result left without a current owner or an ended handoff proved to lack a required report can be a PM recovery action
- **AND** a current abnormal interruption without delivery or a job continuing may require PM action; a missing pane alone, normal exit, old launch or ambiguous run identity is not that action
- **AND** accepted, closed or abandoned work stays out of current actions when a cleanup receipt returns; a real reopening only qualifies when the current recorded step belongs to the PM

#### Scenario: An independent message is an original to read, not a task decision

- **GIVEN** manual mail for the PM or a peer meeting request, including one still in a sender's queue with no shared receipt
- **WHEN** digest and ordinary patrol read the records
- **THEN** the original stays available through the existing inbox, meeting and digest views, and neither source creates an additional ordinary notice or a PM task decision
- **AND** missing task stamps, receipt or current meeting registration do not prove a new action or absence of direct delivery. Direct delivery, meeting expiry and explicit reads do not change.

#### Scenario: Rank task actions, not counts or message traffic

- **GIVEN** several tasks with current PM actions, signed exact label totals including a tie and a task with no labels, plus manual mail or a valid peer request
- **WHEN** digest displays them
- **THEN** task actions sort by descending exact total with unlabelled tasks at zero and ties in board row order; original messages stay in their existing source views with no inferred task priority
- **AND** missing labels do not hide a task and an unreadable or invalid label source leaves the actions available in board order with a diagnostic
- **AND** unread counts remain distinct from that list, and browsing digest or the original task details leaves the read baselines, reminder history and delivery state unchanged

### Requirement: Unfinished work is visible as pending wrap-up

`team status` (and the same data in `team digest`) SHALL report an agent's work that is not wrapped up — a dirty
worktree, commits not pushed, or a task whose report is missing — instead of reporting the agent as idle and done.

`team digest` SHALL additionally report records that are on disk but in no commit, for the main checkout **and**
for every worktree under `$TEAM_MAIN_ROOT/$TEAM_WORKTREES_DIR`: each untracked file under the configured
`<docs>/reports` or `<docs>/reviews` path SHALL be named individually as `<agent>: <record path>` — the worktree
directory's name attributes it, and a file inside a report package is named by its own path — carrying the same
task-name suffix rule as the other ledger lines. The check SHALL be a reminder only: it MUST NOT change any
command's exit status and MUST NOT block a merge, and it MUST NOT report a dirty file outside those two record
paths (a stray file, a build scratch directory or a gate temporary artifact inside a worktree is silent). The
worktree dimension extends the one warning rather than adding a second section: one count and one list, capped for
display as today.

#### Scenario: A dirty worktree is pending wrap-up

- **GIVEN** an agent worktree with uncommitted changes and a recorded task
- **WHEN** `team status` runs
- **THEN** the agent appears in the pending-wrap-up section naming the worktree state

#### Scenario: An uncommitted record inside an agent worktree is named with its agent

- **GIVEN** an untracked `docs/team/reviews/T9.md` and an untracked `docs/team/reports/T9-dev.md` (plus one file
  in its package directory) inside `.worktrees/dev`, and no untracked record in the main checkout
- **WHEN** `team digest` runs
- **THEN** the `记录未入账` line reports the total number of those files and names each one with its agent prefix:
  `dev: docs/team/reviews/T9.md`, `dev: docs/team/reports/T9-dev.md`, and the package file's own
  `dev: docs/team/reports/…` path

#### Scenario: A dirty non-record inside a worktree is silent

- **GIVEN** an untracked `junk.txt` and an untracked build scratch directory inside `.worktrees/dev`, and no
  untracked record anywhere
- **WHEN** `team digest` runs
- **THEN** no `记录未入账` line is printed and neither path is named

#### Scenario: The reminder blocks nothing

- **GIVEN** the worktree fixture of the scenario above
- **WHEN** `team digest` runs
- **THEN** it exits 0 and the records are named only in the pending-wrap-up section

### Requirement: A failed step does not leave a false status

A dispatch that is refused (guards, capacity, model limit, template contract) MUST NOT set the task to `wip`, and a
review whose verdict is not `PASS` MUST NOT lead to `done`; the status a task had before the failed step MUST remain
observable on the board.

#### Scenario: A refused dispatch leaves the board alone

- **GIVEN** board row `| T1.1 | … | todo |` and a dispatch that the model-concurrency guard refuses
- **WHEN** `team board row T1.1` runs afterwards
- **THEN** the status is still `todo`

#### Scenario: A failing review is not a pass

- **GIVEN** a review whose gate output exits non-zero
- **WHEN** `team review T1.1 --dir <checkout>` has finished
- **THEN** the record's verdict is `FAIL`, the command exited non-zero, and the board row is not `done`

### Requirement: Closing a task hands the git step back to the PM

`team close <ID> [--status <s>] [--keep-window]` SHALL close the agent's window (unless `--keep-window`), clear the
recorded task for that id, write the requested status through the same closed vocabulary, and, when the worktree is
still on a task branch, MUST print the exact `git switch --detach <protected>` command for the PM instead of
touching git itself.

#### Scenario: Close releases the window and keeps the evidence

- **GIVEN** a dispatched agent window `dev` and `docs/team/reviews/T1.1.md`
- **WHEN** `team close T1.1` runs
- **THEN** the window `dev` is gone, the review record still exists, and the board row is `done`

#### Scenario: The leftover branch is reported, not switched

- **GIVEN** the agent worktree is still on `task/T1.1-*`
- **WHEN** `team close T1.1` runs
- **THEN** the output contains a `git ... switch --detach <protected-branch>` command to run, and the worktree's
  branch is unchanged by the command

### Requirement: A duplicate board id is refused by default and visible wherever the board is read

`team board add <ID> <title> …` MUST refuse an id that already names a row: it exits non-zero, names the existing
row's status and title, and names the two ways forward — a different id, or the explicit `--allow-dup` flag — plus
`board assign` as the entry for fixing an existing row's agent. A refused add MUST write nothing: the board file
MUST be byte-identical afterwards. With `--allow-dup` the row SHALL be appended and one audit line naming the id
and the flag SHALL be appended to `state/watchdog.log`.

The existing task table MAY have one dedicated rightmost column named `Teamsmith Updated UTC` (exact
match after trimming the header cell, regardless of locale). Its value uses UTC to whole seconds,
`YYYY-MM-DDTHH:MM:SSZ`, with a valid calendar date and time. Only a row in the identifiable task table
can supply this value. The existing insertion SHALL record it for a new row, including an explicitly
permitted duplicate and a new row created by `team task`, only if the original writer's actual insertion
point and business cells align with that task table. That write may also append the header and separator
cell in the same replacement without rewriting existing rows, reinterpreting undeclared cells, or altering
another table. If the layout is ambiguous or the original write does not align, the original business write
SHALL keep its destination and column positions without recording a time. Time recognition MUST NOT change
the existing duplicate decision, business-field addressing or diagnostics. Missing, blank or invalid cells,
a non-rightmost or non-unique reserved header, dates in other columns or tables, file timestamps, and inferred
history MUST NOT supply a task time. Manual edits do not trigger recording.

Wherever the board is read, a duplicate MUST be visible: `team board ls`, `team digest` and `team doctor` SHALL
name the duplicated id with its row count (`×N`), and `doctor` SHALL keep checking for duplicates (reporting none)
on a board without them. The `init` template's placeholder rows and the risk table are not task rows and MUST NOT
be counted as duplicates.

#### Scenario: The refusal names the existing row and writes nothing

- **GIVEN** a board row `| T1.1 | Smoke task | dev | - | - | todo |`
- **WHEN** `team board add T1.1 "重复的一条" dev -` runs
- **THEN** it exits non-zero, prints the existing status `todo`, its title, `--allow-dup` and `board assign`, and
  the board file's checksum and its number of `T1.1` rows are unchanged

#### Scenario: The explicit flag writes a second row and an audit line

- **GIVEN** the same legacy task table with no dedicated time column
- **WHEN** the same command runs with `--allow-dup`
- **THEN** the board holds two `T1.1` rows, the new task row has the insertion time in the dedicated
  column without assigning a time to the old row, and `state/watchdog.log` gained a line naming
  `T1.1` and `allow-dup`

#### Scenario: All three readers surface the duplicate, and only while it exists

- **GIVEN** a board holding two `T1.1` rows
- **WHEN** `team board ls`, `team digest` and `team doctor` run, and then the duplicate row is removed and they run
  again
- **THEN** the first three outputs name `T1.1 ×2` (doctor in its `BOARD 重复 ID` check), and the second three no
  longer report a duplicate while `doctor` still reports having checked it

#### Scenario: A freshly initialised board is not a duplicate report

- **WHEN** a project is initialised and `team board ls` runs on the empty board
- **THEN** no duplicate line appears (the template's placeholders and the risk table are not task rows)

### Requirement: The board addresses rows by id, and the agent column has its own entry

`team board assign <ID> <agent>` SHALL set only the agent and the applicable update time of each existing
matching row, keep the row count and order and every other column unchanged, and MUST refuse an id that names
no row or a missing agent without writing. `team board set <ID> <status>` keeps addressing by id: every row
carrying that id takes the new status — historical duplicates included — so the two commands agree on what an
id addresses. Any change of status made through the existing board writer, including dispatch's move to `wip`
and close's status write, follows the same rule as `board set`.

For an identifiable task row whose business cell aligns with the original writer's actual destination, the
writer SHALL compare the old cell and the value the original writer would place in that cell, trimming both.
Only a real change records the current time in the same replacement as the business value, including the
header and separator cells when first needed; if only the time cell is absent, it is added only to the row
actually changed. Rows with the same id are compared independently. An unaligned write keeps the original
business write without adding time; a matching row outside the task table does not gain or lend a time.
A repeated effective value does not add the column or change a time and is not a new refusal; a refused
operation or one that merely writes a brief, report, audit or associated data MUST NOT change the row time.

The two existing board write paths, insertion and field change, SHALL serialize the read–modify–replace
of a shared board within the project's writer lock scope, reading the current board under the lock. On
lock or write failure the board writer SHALL return failure and MUST NOT record a successful write audit.
Successful writes SHALL invalidate the original caller's board cache. The existing status checks, success
audits, and dispatch and close handling of the board writer's result remain in place. The lock does not
cover external editors, old writers that do not take it, or writers using a different lock directory.

#### Scenario: Assigning changes the agent column and nothing else

- **GIVEN** an identifiable task table with two `T1.1` rows, one already assigned to `reviewer`, and a
  separate table carrying the same id and its own date column
- **WHEN** `team board assign T1.1 reviewer` runs, and succeeds again later with the same arguments
- **THEN** both task rows carry `reviewer`, but only the task row whose agent changed gets the new time, the
  second operation leaves both times alone, and no time is recorded in or taken from the separate table
- **AND** the row count, row order and every column other than the agent and the dedicated time remain
  byte-identical

#### Scenario: An unknown id or a missing argument writes nothing

- **WHEN** `team board assign NOSUCH dev` and `team board assign T1.1` run
- **THEN** both exit non-zero naming the unknown id (or the missing argument) and the board file is unchanged

#### Scenario: Set still addresses every row with the id

- **GIVEN** the same two-row board
- **WHEN** `team board set T1.1 blocked` runs
- **THEN** both `T1.1` rows report `blocked`, and only those whose status changed record the operation time

### Requirement: The ledger read path stays inside a git-call budget and its cache is an equivalence-checked view

On the gate's counting fixture — a repository with 12 board rows in the main worktree, two agent worktrees of 12
tasks each, three review records, and one untracked record inside one of the worktrees — `team board row <ID>`
MUST invoke `git` at most once (also when called from a subdirectory of the repository), and `team digest` MUST
invoke it at most 50 times; the same fixture with the cache disabled (`TEAM_SCAN_CACHE=0`) MUST invoke it more
than 50 times, so a passing count cannot come from a fixture too small to exercise the old shape. The
per-worktree record scan's `git status` calls are part of that count, and the scan MUST stay inside the same
budget. These budgets are asserted as call counts, not as a wall-clock threshold.

A cached or derived read MUST be a view over the same data, never a second source of truth: with the cache on and
off, `digest`, `status` and `__panel-data` MUST produce byte-identical output apart from live fields — the
timestamps, the capacity line and the orphan seat-process census that
`seat-visibility#The reading is additive, bounded and read-only` defines — and the gate SHALL assert that
equality by filtering exactly those fields. The census is a host reading, never a cached view: it is read
directly in both runs and MUST NOT enter the scan cache. Any future derived index MUST keep both properties — the
call budget and the equality with the direct parse.

#### Scenario: Board row makes at most one git call and really reads the row

- **WHEN** `team board row M50P1` runs from the repository root and again from `docs/team`
- **THEN** the counting wrapper records at most one `git` invocation in each run, and the output names `M50P1`

#### Scenario: Digest stays inside the budget and the fixture is not vacuous

- **GIVEN** the counting fixture, whose report set includes one untracked record inside an agent worktree
- **WHEN** `team digest` runs, and then the same command with `TEAM_SCAN_CACHE=0`
- **THEN** the cached run records at most 50 `git` invocations, really lists a report that exists only in a
  worktree, and names the untracked worktree record with its agent prefix; the direct run records more than 50,
  so the fixture would catch the old shape

#### Scenario: The cache is a view, not a source of truth

- **WHEN** `team digest`, `team status` and `team __panel-data --no-activity` run with the cache and with
  `TEAM_SCAN_CACHE=0`
- **THEN** each pair's outputs are identical after filtering their live fields (timestamp, capacity)

#### Scenario: The census is filtered as a live field, and is never cached

- **GIVEN** a `team status` run whose output carries the orphan seat-process census, and a counting wrapper around
  the census's `/proc` reads
- **WHEN** the same command runs with the cache and with `TEAM_SCAN_CACHE=0`
- **THEN** the two outputs are identical once the timestamps, the capacity line and the census block are filtered,
  and both runs read the census directly (the census did not come from, and did not write to, the scan cache)

### Requirement: `team change status <id>` reports a change's readiness

`team change status <id>` SHALL print every task whose brief declares `change: <id>`, each with its phase, agent,
board status and evidence (the review record's verdict, the phase-specific evidence, or what is missing), the
change's delta files with the tasks that declared each and the tasks whose branch touched it, and one readiness
line. It MUST exit 0 when at least one task is mapped and every mapped task is finished, and MUST exit non-zero
otherwise, naming each blocking task and its missing evidence. The command MUST NOT write any file and MUST NOT
change any board status. `--json` MUST print the same data as one JSON object carrying `id`, `ready`, `tasks`,
`deltas` and `blockers`. A verify task whose agent also authored an apply task of the same change MUST be marked
`self-verify: <agent>`. An id that matches neither a brief nor a change directory MUST exit non-zero and say both
facts.

#### Scenario: A change whose tasks are all finished is ready

- **GIVEN** a fixture project whose briefs map an apply task (board `done`, review record `PASS`) and a verify task
  (board `done`, review record `PASS`) to change `alpha`, and whose `openspec/changes/alpha/` exists
- **WHEN** `team change status alpha` runs
- **THEN** it exits 0, prints both tasks with their verdicts and the readiness line says ready

#### Scenario: One unfinished sibling blocks the readiness

- **GIVEN** the same project with an additional mapped task whose board status is `wip`
- **WHEN** `team change status alpha` runs
- **THEN** it exits non-zero, the blockers section names that task, its `wip` status and its missing evidence, and
  no file or board status changed (`git status --porcelain` in the fixture is unchanged)

#### Scenario: An unknown id says so

- **WHEN** `team change status no-such-change` runs
- **THEN** it exits non-zero and names both the missing briefs and the missing change directory

#### Scenario: The JSON view carries the same facts

- **WHEN** `team change status alpha --json` runs in the not-ready fixture
- **THEN** the output parses as one JSON object with `ready: false`, a `tasks` entry per mapped task, and the
  unfinished task in `blockers`

#### Scenario: A self-verifying assignment is visible

- **GIVEN** a change whose verify task's `agent:` is also the agent of one of its apply tasks
- **WHEN** `team change status <id>` runs
- **THEN** the verify task's line carries `self-verify: <agent>` and names the apply task it authored

### Requirement: A change's tasks are grouped in the digest and the panel

`team digest` SHALL carry one section that groups tasks by change: one line per non-archived change with its task
tokens (`<ID> <board-status>`), a ready/not-ready mark, and a bounded list (`+N` beyond the bound). A change
directory with no task pointing at it and a task pointing at a missing change directory MUST each be visible rather
than silent. The console's changes block SHALL carry the same grouping per change, bounded to a fixed number of
task tokens, and the `--print`/`--json` machine exits MUST be unchanged by that block. The new section MUST NOT
renumber the existing digest sections.

#### Scenario: The tokens agree with the change status command

- **GIVEN** a fixture project with change `alpha` mapped to one `done` apply task and one `wip` apply task
- **WHEN** `team digest` runs
- **THEN** the change section contains a line naming `alpha`, both task ids with their board statuses, and the
  not-ready mark, matching `team change status alpha`'s task list

#### Scenario: The list is bounded

- **GIVEN** a change mapped to more tasks than the section's bound
- **WHEN** `team digest` runs
- **THEN** the section prints the bound and a `+N` tail, and the existing sections `[1]`–`[5]` keep their numbers

#### Scenario: Nothing to show collapses

- **GIVEN** a fixture project whose briefs declare no change
- **WHEN** `team digest` runs
- **THEN** the change section prints its single empty marker and no task token

#### Scenario: The panel block is console-only

- **GIVEN** the same fixture project
- **WHEN** `team monitor --print` and `team monitor --json` run, and `team __panel-data --block changes` runs
- **THEN** the two machine exits are byte-identical to their output before this change (apart from the timestamp)
  while the changes block's JSON carries the per-change task tokens

### Requirement: An archive waits for every task of the change

A task whose `phase:` is `archive` SHALL NOT be set to `done` while any other task mapped to the same change is
unfinished: `team board set <ID> done` MUST refuse and name the unfinished task(s) with their board status and
missing evidence, using the same readiness predicate as `team change status`. The refusal MUST leave the board row
unchanged. The existing explicit override (`TEAM_BOARD_DONE_FORCE=1` together with a written reason) and its audit
record MUST keep working.

#### Scenario: An unfinished sibling blocks the archive task's done

- **GIVEN** a fixture project with an archive-phase task `A1` for change `alpha` whose archived directory exists,
  and another mapped task whose board status is `wip`
- **WHEN** `team board set A1 done` runs
- **THEN** it exits non-zero, names the `wip` task and its missing evidence, and `team board row A1` still reports
  its previous status

#### Scenario: All finished, the archive task may be done

- **GIVEN** the same project with every mapped task finished
- **WHEN** `team board set A1 done` runs
- **THEN** it succeeds and appends the evidence line to `docs/team/reviews/A1-done.md`

#### Scenario: The override still records itself

- **GIVEN** the unfinished sibling of the first scenario
- **WHEN** `TEAM_BOARD_DONE_FORCE=1 TEAM_BOARD_DONE_REASON="sibling accepted by the user" team board set A1 done`
  runs
- **THEN** the command succeeds, the audit line says `FORCED`, and the reason is recorded

#### Scenario: One predicate, two consumers

- **GIVEN** the not-ready fixture of the first scenario
- **WHEN** `team change status alpha` and `team board set A1 done` both run
- **THEN** both name the same unfinished task as the blocker, and after that task's evidence lands both flip to
  ready/`done` without any other change

### Requirement: Project labels are managed by name beside the board

`team board label` SHALL manage definitions by name, with name, RGB color and integer weight (zero by default). Definitions and associations MUST live in one `task-labels.tsv` beside the configured project's board, replaced as one change. Reads, unsuccessful pre-publication operations and no-ops MUST NOT create or rewrite it. A missing file is an empty catalog; a broken file is not.

#### Scenario: A project starts with no labels and defines its first by name

- **GIVEN** an already initialized board project without a label file (for example, one created before starter labels shipped) and a normally writable ledger
- **WHEN** `team board label ls` and `team board ls --sort priority` run, then `team board label define '用户反馈' --color '#0969da'` runs
- **THEN** the initial reads list no definitions and create no file; the write creates only `task-labels.tsv`; `label ls` lists the new name, RGB color and zero weight; board and configuration bytes do not change

#### Scenario: Names are literal and a signed weight is allowed

- **WHEN** two names differing only in case, or names with internal spaces or non-ASCII text, are defined using `team board label define <name> --color <#RRGGBB> [--weight <n>]`, one with a negative decimal weight
- **THEN** `label ls` shows the exact distinct names and supplied weights, and `--label` uses the full exact name, not its case-folded, split or shortened form; the shipped starter names and weights do not restrict user-defined names or integer weights

#### Scenario: Invalid definitions and rename collisions do not replace the catalog

- **GIVEN** a ledger with a 664 label file in a 775 directory, containing two distinct names
- **WHEN** `team board label edit <name> --color '#1a7f37'` runs, then a duplicate `define`, a rename to the other name, a blank name or a name with surrounding whitespace, tabs, line breaks or characters removed by the panel's terminal sanitization (for example `Bug` with U+200B between `B` and `u`), a color not in `#RRGGBB` form and a non-integer decimal weight are tried individually
- **THEN** the color edit succeeds without changing associations; each rejected command exits nonzero naming the problem and its before/after file bytes are identical

#### Scenario: Rename moves associations and deletion requires explicit detach

- **GIVEN** a label applied to a task with two board rows and to an ID whose last row was removed by hand
- **WHEN** `team board label edit <name> --name <new>` renames the label, `team board label delete <new>` is attempted, both IDs are detached by the new name and deletion is tried again
- **THEN** both board rows list only the new name after the rename, with their previous score; the first deletion fails naming each of the two IDs once and writes nothing; detaching the absent ID is possible and the final deletion succeeds without editing the board

#### Scenario: A second writer or an interrupted write cannot lose the catalog

- **GIVEN** an existing valid catalog and two commands writing unrelated names
- **WHEN** they overlap, and on a separate attempt writing the replacement fails before publication
- **THEN** readers see only complete catalogs, successful writes are not lost and any refused writer reports its failure; the pre-publication failure leaves exactly the previously published bytes

#### Scenario: A failure after replacement is not claimed as a rollback

- **WHEN** replacement succeeds but persistence cannot be confirmed
- **THEN** the writer reports a nonzero result, says which new file may already be visible and does not claim success or that the old bytes were restored

#### Scenario: Explicit addition fills only missing exact names

- **GIVEN** an existing project with a custom `Bug` at `#123456` and weight `-9007199254740993`, attached to a task, and additional project names including `bug`
- **WHEN** `team board label add-starters` runs
- **THEN** one catalog update adds the other seven shipped names at their shipped colors and weights; `Bug`, `bug`, all other existing definitions and every attachment keep their values; the board and project configuration are unchanged
- **AND** running the command again when every exact name exists succeeds without replacing or rewriting the catalog

#### Scenario: Missing, valid empty and broken catalogs are distinct

- **WHEN** `team board label add-starters` runs separately with a missing catalog, a valid empty catalog and a malformed or unreadable catalog in initialized projects
- **THEN** it creates all eight definitions and no attachments in the first two cases; in the last case it reports the read failure and does not change the catalog

### Requirement: Board tasks share labels by id and priority is the distinct weight sum

`team board label add|remove <ID> <name>...` SHALL edit the set of defined labels attached to one task ID as one operation, regardless of whether a brief exists. Task-table rows sharing an ID SHALL share labels and score, but stay separate. Priority MUST be the exact sum of the distinct labels' weights, zero if none; color has no effect. Explicit CLI and Pulse views SHALL use the same score. No operation changes task status, dependencies, dispatch, patrol or remote records.

#### Scenario: Two labels add up without counting an attachment twice

- **GIVEN** board task `T2` with no task brief and project labels `Bug` at 3 and `Urgent` at 5
- **WHEN** both labels are attached in one command and `Bug` is attached again
- **THEN** updated listing and task detail show each name once and score 8, and the last attachment does not rewrite the file
- **AND** editing `Bug` with `--weight 6` gives both readers 11 without changing any association or board row
- **AND** removing an already detached, defined name for a real task is also a successful no-op

#### Scenario: Historical or explicitly duplicated IDs are not new identities

- **GIVEN** a task with labels whose last board row was removed by hand
- **WHEN** both views are read, then that ID is reused and an explicit duplicate row is appended
- **THEN** the initial views show no phantom row; afterwards there are two separate rows with the original labels and score
- **AND** if the rows are removed again, `label remove` can still detach saved associations, but adding to an absent ID or removing from one with no saved associations is refused

#### Scenario: Only real tasks and wholly valid batches can be labeled

- **GIVEN** a board whose task columns use recognized English headings in changed order, a placeholder and a separate risk table, plus an existing definition `Bug`
- **WHEN** `Bug` is added to a real row without a task brief, then a missing ID, a risk row, the placeholder and a batch containing an undefined name are tried
- **THEN** only the first operation writes, names resolve by the actual task columns, every refusal exits nonzero with its cause, and the board and the last valid label bytes remain unchanged after each refusal

### Requirement: Filtering and sorting a board list are explicit read-only views

`team board` and `team board ls` with no options SHALL retain their Markdown, order, warnings and exit behavior without reading labels. `team board ls --label <name>` SHALL match the exact label name; `--sort priority` SHALL order task rows across states by descending score and then file order. These options can combine. Opted-in lists MUST show ID, state, title, score and label names, preserve the duplicate-ID warning and write nothing.

#### Scenario: The old inspection and writing paths do not depend on labels

- **GIVEN** a board with an extra `Issue` column, a placeholder, a separate risk table and a historical duplicate ID, and the pre-label outputs for plain `board ls` and `board row`
- **WHEN** the same reads run with no label file, then with a label file that is invalid, and the ordinary task, status and assignment writes run on the old supported layout
- **THEN** the reads still produce their prior rows and warnings; the added row and edits preserve the existing business column positions, including a blank Issue cell, and use the existing optional task-time rules; untargeted rows stay unchanged and none of the commands writes the label file

#### Scenario: Files provide the tie-break, not id or selected label order

- **GIVEN** file order `T9:Bug(3), T8:Security(8), T5:Docs(0), T2:Bug+Urgent(8), T1:unlabeled(0), T6:Urgent(5)`
- **WHEN** the list runs by priority, then with just `--label Bug`, then with both options, and finally priority alone after raising `Bug` to 6
- **THEN** the respective ID sequences are `T8 T2 T6 T9 T5 T1`, `T9 T2`, `T2 T9`, and `T2 T8 T9 T6 T5 T1`; the first list explicitly prints score 8 for `T2`, and the Markdown row sequence is unchanged throughout

#### Scenario: A separate table with the same ID cannot match a task label

- **GIVEN** two real task-table rows sharing ID `T2` and its `Bug` label, and a later table with a distinct-titled `T2` in the same column position and a valid `todo` state
- **WHEN** plain `team board ls` and `team board ls --label Bug` run
- **THEN** the plain inspection still shows the unrelated row, while the filtered listing shows both real rows with their shared label and score and does not show the unrelated title

#### Scenario: No matches and broken input are distinct

- **GIVEN** a defined but unused name, an unknown name, and a second project with malformed or unreadable label records
- **WHEN** those inputs are used in explicit label listing or filtering, and `board ls --sort title` is tried
- **THEN** the unused filter succeeds with no matching rows; the unknown name, label read failure or invalid sort each return nonzero naming the cause; no invocation changes any file

### Requirement: Project label definition commands can report a structured outcome

The `team board label define|edit|delete|add-starters` commands SHALL offer an opt-in `--json` result from the same command and write path as their default output. The result MUST distinguish confirmed success, definite refusal and an unconfirmed write. This does not redefine `Project labels are managed by name beside the board`; default output, exit status and `label ls` remain unchanged.

#### Scenario: Opting into a result does not opt into a different write

- **GIVEN** an accepted project-label catalog and a task that uses one of its definitions
- **WHEN** a definition is saved, a duplicate name or invalid field is submitted, an edit names a now absent label, or an in-use definition is deleted, each with `--json`
- **THEN** stdout yields one UTF-8 object with `result` equal to `ok` on confirmed success or `rejected` on a definite refusal, with `reason` equal to `duplicate`, `invalid_field`, `not_found`, `in_use`, `read_failed` or `not_written` as applicable; `invalid_field` supplies `field` (`name`, `color` or `weight`), and `in_use` supplies a `task_ids` array of blocking task IDs as strings
- **AND** the existing exit status still agrees with success or failure, and the bytes resulting from each operation agree with the same operation without `--json`; consumers need not parse a diagnostic sentence or split a list of IDs from that sentence

#### Scenario: Unconfirmed publication is not a definite refusal

- **WHEN** a write using `--json` has replaced the catalog but cannot confirm persistence
- **THEN** it gives a nonzero status and `result: "unconfirmed"` without claiming that the prior bytes were restored; a separate `label ls` can report what is currently visible without converting the earlier attempt into a confirmed success

#### Scenario: The batch uses the existing structured outcome

- **WHEN** `team board label add-starters --json` runs with missing names, with every name present, with an unreadable catalog, and in separate attempts when publication fails before replacement or cannot be confirmed after replacement
- **THEN** the first two return zero and `result: "ok"`; the read failure and definite write refusal return nonzero and `result: "rejected"` with `read_failed` or `not_written` respectively and no project catalog change; the unconfirmed publication returns nonzero and `result: "unconfirmed"`
- **AND** a separate catalog read reports what is currently visible, without reclassifying an unconfirmed write as a success

### Requirement: Board-derived pending work comes only from the task table

The board portion of pending counts and current PM actions SHALL use the same first task table identified by its existing ID, task and status headings, with columns located by name. Rows outside that table MUST NOT affect those counts or supply fields, duplicates or diagnostics for those actions. Read-only observers MUST NOT create files or directories or send messages.

#### Scenario: An old table contributes only its real pending rows

- **GIVEN** the first task table has supported English or Chinese headings in any column order and no update-time column, and a separate table has a different ID with `todo` in the same field position
- **WHEN** `team digest` and the panel pending read run with board pending counts enabled, with or without the scan cache
- **THEN** their board counts come only from the task table's physical `todo`, `wip`, `review` and `blocked` rows, with the same values in direct and cached reads
- **AND** disabling `TEAM_PULSE_PENDING_BOARD` still excludes `todo`, `wip` and `review` and retains `blocked`; other pending sources do not change
- **AND** the separate row does not appear as a task or a missing-brief diagnostic in digest's current-action read, and the observer reads leave the board, notices and state unchanged, including absent directories or queues

#### Scenario: A same-ID row outside the table cannot shadow a task

- **GIVEN** a separate table above the task table contains the same ID as an otherwise assignable task, with different status, owner, branch and prerequisites, and another real task has no readable brief
- **WHEN** digest reads current PM actions
- **THEN** it offers assignment using the assignable task's own row and diagnoses only the real missing brief, without reporting the external same-ID row as a duplicate
- **AND** recognized duplicate rows inside the task table still count as separate rows in their respective pending states and produce the existing duplicate diagnostic instead of choosing one for an action

#### Scenario: An unrecognized task table is not inferred from state-like cells

- **GIVEN** a readable board has no recognized task heading, but it has pipe rows with pending-state words
- **WHEN** the pending and current-action observers read it
- **THEN** those rows add no board pending counts and no action, and the existing missing-layout source diagnostic remains available in the current-action read
- **AND** a valid empty task table contributes zero without a source failure, a missing board contributes no work, and an unreadable source keeps its existing failure handling

#### Scenario: Scope does not replace other board readers

- **GIVEN** separate tables are displayed with the board
- **WHEN** the user lists the board without options, opens a task card, requests a row or status by ID, or reads pending reports
- **THEN** the existing display, lookup and report rules apply, including display of external rows where previously shown; only the panel pending numbers use the narrowed board counts, not the panel's board cards
- **AND** digest's `[5]` task list, label matching, sort order and board writes remain unchanged

#### Scenario: Terminal tasks keep their current action boundaries

- **GIVEN** real tasks with `closed`, `dropped` or `done` status and a completed verification task that can link an exact independent result to an open subject
- **WHEN** digest reads current PM actions
- **THEN** the terminal tasks are not offered as new work merely because they appear in the task table; `closed` still satisfies prerequisites and `dropped` does not
- **AND** the `done` verification task can still supply the existing linkage for an otherwise eligible result check; it does not reopen the completed task or grant approval

### Requirement: Brief-project completion requires accepted implementation and verification evidence

The PM SHALL mark or close ordinary implementation and verification tasks as done only after accepting both passing independent runs and confirming actual delivery under the project's existing authority. The implementation record documents execution; the verification task record documents PM acceptance. A successful board operation or Pulse notice MUST NOT be treated as that decision.

#### Scenario: A local delivery can close both tasks normally

- **GIVEN** both reviews passed, the authorized local target contains the reviewed work, the two reports are committed and the project's delivery requirements are met
- **WHEN** the PM accepts the merged evidence
- **THEN** the implementation ID has its latest native PASS and log, and the verification ID has a distinct PM acceptance record with `判定: **PASS**` linking the execution record, verifier report, both receipts and verified merged commit
- **AND** the PM can close both IDs directly without a prior board edit, force, a fabricated verification run against the verifier, a push or an archive; the PM confirms both rows read done, both workers are released and both records survive closure rather than relying on a success message

#### Scenario: Completion is not implied by a tool result

- **WHEN** a result is absent, failed, timed out, skipped, unknown, stale or incomplete, including a merged failure after candidate success
- **THEN** the PM keeps both tasks pending, preserves the results and arranges correction or independent verification even if a status command would accept a committed report plus ancestry or a zero exit
- **AND** an ambiguous or source-only Pulse entry neither prevents manual inspection of the native records nor proves acceptance

#### Scenario: Landing and remote obligations are checked separately

- **WHEN** the project uses a regular merge, a squash or required remote delivery
- **THEN** the PM checks inclusion in the intended target by ancestry for a normal merge or the actual integrated commit and content for a squash, not merely a matching title
- **AND** a required push must be authorized and confirmed against the remote before completion; neither PASS nor a local merge authorizes any additional action
