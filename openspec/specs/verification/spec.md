# verification Specification

## Purpose

The assigned non-implementer verifier's independent check of an agent's claim: the PM prepares a clean checkout,
the verifier runs the gates and records the actual executor and reviewed revision, and the PM separately accepts
that evidence. A report is only a claim; verification is executed by the verifier, never attributed to the PM merely
because the PM prepared the checkout or accepted the result. See `references/philosophy.md` (principle 1) and
`references/protocol.md`.

## Requirements

### Requirement: Reviewing needs an independent checkout

`team review <ID> --dir <path>` SHALL run only against a checkout the PM prepared and SHALL refuse when `--dir` is
missing. The command MUST NOT run git operations itself, and it MUST write its verdict record to
`docs/team/reviews/<ID>.md`.

#### Scenario: A review without a checkout is refused

- **WHEN** `team review T1.1` runs without `--dir`
- **THEN** it exits non-zero and the message states that the PM must prepare an independent checkout

#### Scenario: The record lands in the ledger

- **WHEN** `team review T1.1 --dir /tmp/review-T1.1` finishes (any verdict)
- **THEN** `docs/team/reviews/T1.1.md` exists in the main worktree
- **AND** the main worktree has no new changes outside `docs/team/` and `.pi/team/`

### Requirement: A dirty or mismatched checkout is refused

The checkout MUST be clean and MUST be at the branch under review. A checkout with uncommitted changes MUST be
refused unless `TEAM_REVIEW_ALLOW_DIRTY=1`; a checkout whose HEAD is not the reviewed branch MUST be refused unless
`TEAM_REVIEW_ANY_DIR=1` (together with `--branch <rev>`), and the message MUST say which of the two it is.

#### Scenario: Uncommitted changes block the review

- **GIVEN** a review checkout with one uncommitted file
- **WHEN** `team review T1.1 --dir <checkout>` runs
- **THEN** it exits non-zero, the message names the uncommitted changes, and it prints the
  `TEAM_REVIEW_ALLOW_DIRTY=1` override
- **AND** the same command with `TEAM_REVIEW_ALLOW_DIRTY=1` proceeds

#### Scenario: A detached checkout of the wrong revision is refused

- **GIVEN** a detached checkout whose HEAD is not the tip of the task branch
- **WHEN** `team review T1.1 --dir <checkout>` runs
- **THEN** it exits non-zero and states that the checkout and the branch do not match
- **AND** `TEAM_REVIEW_ANY_DIR=1 team review T1.1 --dir <checkout> --branch <sha>` proceeds

### Requirement: Gates run under a hard timeout

The verdict SHALL come from running `$TEAM_GATES` inside the checkout under a hard timeout
(`TEAM_REVIEW_TIMEOUT`, default 1800 s; `timeout` and `lsof` are optional helpers). On timeout the verdict MUST be
`TIMEOUT`, the record MUST say the run was killed by the hard timeout, and the command MUST exit non-zero (a timeout
is never a pass).

#### Scenario: A hanging gate becomes TIMEOUT, not a hang

- **GIVEN** `TEAM_GATES='sleep 60'` and `TEAM_REVIEW_TIMEOUT=2`
- **WHEN** `team review T1.1 --dir <checkout>` runs
- **THEN** the command returns within a few seconds, exits non-zero, and `docs/team/reviews/T1.1.md` records the
  verdict `TIMEOUT` with the hard-timeout explanation

#### Scenario: A failing gate fails the review

- **GIVEN** `TEAM_GATES='bash -c "echo boom; exit 7"'`
- **WHEN** `team review T1.1 --dir <checkout>` runs
- **THEN** the verdict is `FAIL`, the tail of the gate output (including `boom`) is in the record, and the command
  exits non-zero

### Requirement: The record states what was verified

`docs/team/reviews/<ID>.md` SHALL name the verified revision (the checkout's HEAD), the branch, the gate command and
its timeout, the diffstat against the protected branch, the commits and the file list, the tail of the gate output
and the verdict. When the agent's report is missing from the branch, the record MUST say so explicitly instead of
omitting the section.

For self-Reminder verification the record SHALL separately name the real Pi/private-tmux controlled-model integration evidence, the fault/race and identity evidence, and any authorized real-model autonomy evidence. A controlled response or a script calling the tool MUST NOT be reported as proof that a real model autonomously created or re-created a Reminder. An unrun real-model check SHALL be reported as not run, not passed.

#### Scenario: The record pins the revision and the evidence

- **GIVEN** a task branch with two commits and a report committed on it
- **WHEN** `team review T1.1 --dir <checkout>` runs
- **THEN** the record contains the checkout's HEAD sha, the gate command string, both commit subjects, the changed
  file list and the gate output tail

#### Scenario: A missing report is recorded as a problem

- **GIVEN** a task branch with no `docs/team/reports/T1.1-<agent>.md`
- **WHEN** `team review T1.1 --dir <checkout>` runs
- **THEN** the record states that the agent report is missing

#### Scenario: Controlled Pi transport does not claim model autonomy

- **GIVEN** a real Pi integration passed with a controlled model and no authorized real-model autonomy test was run
- **WHEN** the verification record is written
- **THEN** it identifies the controlled-model scope and explicitly marks autonomous creation and repeat wake as not run

### Requirement: Strong review records flip and independent evidence

With `--strong`, the review SHALL check the agent's report for defect-fix flip evidence ("red before → green after",
or "break the implementation → the guard must fail") and for an independent verification package, and SHALL record
both findings in the record. Missing evidence MUST be reported as missing and warned about; it MUST NOT be silently
presented as satisfying the strong review.

#### Scenario: Flip evidence is found

- **GIVEN** a report containing "red before → green after" and a note that the guard test fails when the fix is
  reverted
- **WHEN** `team review T1.1 --dir <checkout> --strong` runs
- **THEN** the record's strong-review section reports the destructive evidence as present

#### Scenario: Missing evidence is not a false pass

- **GIVEN** a report that only describes the implementation
- **WHEN** `team review T1.1 --dir <checkout> --strong` runs
- **THEN** the record marks the flip evidence as missing, the command warns, and the warning names the strong-review
  checklist

### Requirement: Verdicts are explicit, including the "not run" cases

The review SHALL distinguish `PASS`, `FAIL`, `SKIPPED` (`--no-gates`) and `UNKNOWN` (no `TEAM_GATES` configured),
and only a `PASS` MUST be treated as evidence that the gates were green; `SKIPPED` and `UNKNOWN` MUST NOT be
presented as a passing gate run.

#### Scenario: Skipping the gates is visible in the record

- **WHEN** `team review T1.1 --dir <checkout> --no-gates` runs
- **THEN** the verdict line says `SKIPPED` and the record does not claim that the gate suite ran

### Requirement: The hard timeout covers the gate run, not the queue

When gates are configured and will run, `team review` SHALL serialize independent invocations from the same
repository's Git common directory, regardless of worktree, checkout under review, temporary directory or project
name. Ordinary reviews from different repositories SHALL NOT queue on each other or on the Teamsmith suite lock.
A nonempty `TEAM_SMOKE_LOCK` received at entry SHALL preserve a request for its published path and companion in
addition to the repository lock, including when inherited from an old or external caller. New review and suite
entries MUST NOT synthesize that request for descendants. The repository lock MUST NOT be passed to the gate as a
suite lock; `SMOKE_LOCK` alone MUST NOT request a suite lock from review. Inspection-only reviews and reviews with
no gate to run SHALL NOT take an acceptance lock.

Any top-level wait SHALL finish **before** the hard-timeout clock starts. When more than one lock is known to be
needed before launch, the waiter MUST release partial claims before sleeping. While waiting it MUST print the holder
of the resource it is waiting for, as recorded by that resource. The wait MUST be bounded by
`TEAM_SMOKE_LOCK_WAIT` (default 1800 s), extended to `4 ×` only by usable heartbeat evidence from the blocking
queue. The elapsed wait is not restarted when the blocking resource changes. When that cap is exceeded the verdict
MUST be `FAIL`, naming the holder and stating the gate did not run — the queue MUST NOT produce a `TIMEOUT` verdict.
With no queue mechanism (no `flock`), the review MUST print that the queue is not enforced instead of degrading
silently.

An entry inside a process tree with a proved live holder of the same resource SHALL reuse that claim without
waiting. If the tree holds a different acceptance lock and this entry needs an additional one, the new claim MUST
be attempted without waiting; a busy resource MUST be named and the inner step MUST NOT start. The entry MUST release
any new partial claim and MUST NOT replay a gate command. A review refused before launch MUST record `FAIL`, no run
duration and no judgement of the code. A supported inner refusal SHALL be attributed to every still-running review
in the same visible ancestry through a current-run event, independent of the shell environment or exit handling.
An already running outer review MUST keep its real run duration and command result. If an attributable refusal is
present, it MUST mark the review incomplete (`FAIL`, CLI nonzero, no merge-ready checklist), even for a shell result
of zero, without calling the refusal a failed test assertion. Once a supported entry has updated the current run's
pre-existing refusal state, failure to publish its event details MUST NOT erase the refusal or permit `PASS`.
Evidence of a genuine hard timeout takes precedence and the refusal is noted separately. Text, shell status alone
and earlier runs are not events. This does not certify execution across detached processes, unobservable ancestry,
entries that do not report events, or filesystem failures that prevent updating the pre-existing state itself.

The record SHALL account for the two intervals separately (`queued Ns / ran Ns / limit Ns`) and SHALL name the
outcome distinguishably: `PASS` (gates ran, exit 0, no verified incomplete entry or broken lock), `FAIL` (gates
failed, entry was refused including the queue cap, or required evidence is incomplete), `TIMEOUT` (the run was
killed by the hard timeout, whose record MUST carry `ran=Ns`). The verdict line MUST keep the closed token
(`PASS|FAIL|TIMEOUT|SKIPPED|UNKNOWN`), so `team_review_verdict` still parses the record.

The queue cap SHALL follow the running gate's heartbeat instead of a projection of the record's expected
duration. The waiter SHALL read the heartbeat from **any** live record of that lock — the holder record or a run
registration — because a run whose holder record carries no heartbeat (a review whose gate is a child process, or
a top-level suite whose holder record names the locking wrapper) is only visible through the registration that
does move. A published heartbeat file counts as **usable** only while its last movement is less than
`TEAM_SMOKE_LOCK_WAIT` ago; a heartbeat whose last movement is at least `TEAM_SMOKE_LOCK_WAIT` ago counts as no
usable heartbeat, so the boundary belongs to “not usable” and every value of the silence is classified. While a
usable heartbeat moves, the waiter SHALL keep waiting and its cap SHALL be `4 × TEAM_SMOKE_LOCK_WAIT`; when no
usable heartbeat exists — an older writer, a record whose `heartbeat=` is `-`, a published path whose file is
gone, or a silence of at least `TEAM_SMOKE_LOCK_WAIT` — the cap SHALL be `TEAM_SMOKE_LOCK_WAIT` exactly as
before, so a stalled holder is waited out for at most `TEAM_SMOKE_LOCK_WAIT`. The waiter SHALL re-evaluate this on
every round of its poll and SHALL print both bounds together with the heartbeat's state; when the cap is exceeded
the failure SHALL name the holder and say whether the heartbeat had been silent or had never been published.
Whenever the cap is exceeded, the failure text SHALL also say in one line which kind of run holds the lock (`top`
or `nested`), which seat and worktree it belongs to, how long it has run, and its `expected` bound — so that a
nested fixture run reads as a nesting artefact rather than as a broken gate. `expected` and `bound` SHALL stay in
the record and be printed, and they MUST NOT decide patience. A moving heartbeat MUST NOT extend the wait past
`4 × TEAM_SMOKE_LOCK_WAIT`, so no cap can make a waiter wait without a bound.

#### Scenario: A long queue does not consume the run budget

- **GIVEN** a fixture holding the caller's repository lock, a gate that reports its actual entry and completion,
  and an independently configured run timeout
- **WHEN** `team review T1.1 --dir <checkout>` reports that it is waiting, then the holder releases the lock
- **THEN** the gate starts only after release, exits successfully, and the record accounts for
  `queued` / `ran` / `limit` separately; the queue is outside the timeout-wrapped command

#### Scenario: A queue beyond its cap fails loudly and names the holder

- **GIVEN** the gate lock held by a fixture whose holder record names it, and `TEAM_SMOKE_LOCK_WAIT=2`
- **WHEN** `team review T1.1 --dir <checkout>` runs
- **THEN** it exits non-zero, the verdict is `FAIL` (not `TIMEOUT`), and the record states that the gate never
  ran and names the fixture holding the lock

#### Scenario: A gate that really runs past the limit is still TIMEOUT

- **GIVEN** `TEAM_GATES='sleep 60'` and `TEAM_REVIEW_TIMEOUT=2`
- **WHEN** `team review T1.1 --dir <checkout>` runs
- **THEN** the verdict is `TIMEOUT`, the record carries the run duration (`ran=2s`), and `team_review_verdict
  T1.1` returns exactly `TIMEOUT` — the added accounting does not break the verdict parser

#### Scenario: A gate that already holds the lock does not queue again

- **GIVEN** a review invoked inside a gate whose live ancestor already holds the same requested lock,
  with or without the old wrapped marker in its environment
- **WHEN** `team review T1.1 --dir <checkout>` runs and any other required resource is free
- **THEN** it does not wait on the ancestor's lock, records it as already held, and proceeds without
  granting any project-lock reuse on the strength of a suite-lock record

#### Scenario: Without a queue mechanism the degradation is printed

- **GIVEN** the same review with no `flock` on `PATH`
- **WHEN** `team review T1.1 --dir <checkout>` runs
- **THEN** the run proceeds without a queue and prints that the gate queue is not enforced

#### Scenario: The cap follows the holder's published remaining time

- **GIVEN** a fixture holding the gate lock whose live run publishes `started` 10 s ago and `expected=400 s`, a
  heartbeat that has not moved for longer than the wait, and a waiter whose `TEAM_SMOKE_LOCK_WAIT=2`
- **WHEN** the waiter runs
- **THEN** it fails once its own wait reaches `TEAM_SMOKE_LOCK_WAIT` instead of waiting out the published remaining
  time, its queue line still prints the record's `expected` and `bound`, the failure line names the holder and the
  silent heartbeat, and the cap no longer follows the published remaining time — the scenario name records the
  field that is still printed, not a bound that still decides

#### Scenario: The queue waits while the holder's heartbeat keeps moving

- **GIVEN** a fixture holding the gate lock whose live run publishes a heartbeat file that keeps moving, and a
  waiter whose `TEAM_SMOKE_LOCK_WAIT=2`
- **WHEN** the waiter runs
- **THEN** it is still waiting after its own `TEAM_SMOKE_LOCK_WAIT` has elapsed, its queue line prints the
  heartbeat's state together with both bounds, and it takes the lock as soon as the holder releases it — a cap that
  ignores the heartbeat fails that waiter at `TEAM_SMOKE_LOCK_WAIT`, which is the failure this requirement removes

#### Scenario: A heartbeat that stops moving ends the wait at the flat cap

- **GIVEN** a fixture holding the gate lock whose live run published a heartbeat that has not moved since,
  `TEAM_SMOKE_LOCK_WAIT=2`, and a waiter that starts after the heartbeat went silent
- **WHEN** the waiter runs
- **THEN** it fails once its own wait reaches `TEAM_SMOKE_LOCK_WAIT`, naming the holder and the silent heartbeat,
  and it does not wait out a bound projected from the record

#### Scenario: A moving heartbeat cannot buy an unbounded wait

- **GIVEN** a fixture holding the gate lock whose heartbeat keeps moving for longer than
  `4 × TEAM_SMOKE_LOCK_WAIT`, and a waiter
- **WHEN** the waiter runs
- **THEN** it does not fail before its own wait reaches `4 × TEAM_SMOKE_LOCK_WAIT`, fails once it does and names
  the holder, and never waits beyond that ceiling however long the heartbeat keeps moving

#### Scenario: An older record with no heartbeat keeps today's patience

- **GIVEN** a holder record that publishes no heartbeat field, and a waiter whose `TEAM_SMOKE_LOCK_WAIT=2`
- **WHEN** the waiter runs
- **THEN** it fails once its own wait reaches `TEAM_SMOKE_LOCK_WAIT` exactly as before, its failure line names the
  holder and prints `?` for the fields the record does not carry, and its output does not claim a moving or stalled
  heartbeat — “no heartbeat was ever published” is an observable fact, not an invented state

#### Scenario: A review's holder record without a heartbeat follows the run it spawned

- **GIVEN** a `team review` holding an explicitly requested suite lock whose record on that lock publishes
  `heartbeat=-` and whose gate spawned a
  suite that registered itself with a heartbeat that keeps moving, and a waiter whose
  `TEAM_SMOKE_LOCK_WAIT=2`
- **WHEN** the waiter runs
- **THEN** the waiter is still waiting after its own `TEAM_SMOKE_LOCK_WAIT` has elapsed because the live
  registration's heartbeat is moving, it names that state in its queue line, and it takes the lock when the review
  releases it

#### Scenario: An ordinary review does not wait on another repository or on the suite

- **GIVEN** repository A has entered an ordinary gate, its linked worktree has a different temporary directory
  and review checkout, repository B has the same project name, and the suite lock is separately held
- **WHEN** A's linked worktree and B each start an ordinary review without a suite lock override
- **THEN** B can enter and complete while both holders remain active; A's second review reports the wait on
  A's holder without entering the gate, then enters after A releases; no ordinary review claims the suite lock

#### Scenario: A busy second resource does not keep a partial claim queued

- **GIVEN** a top-level review requesting both its project lock and an explicit suite lock held by another run
- **WHEN** the review reports that it is waiting for the suite
- **THEN** neither its command nor its run timeout has started; an ordinary review from its project can enter
  and finish before the suite holder releases; the dual claim enters only after it can hold both resources

#### Scenario: Opposite nested requests return without waiting for each other

- **GIVEN** an ordinary review already running its command in A and a separate suite holding the suite lock
- **WHEN** that review's command reaches a nested suite and that suite calls a nested review in A while both
  original holders are still active
- **THEN** neither nested body enters; both requests name the busy resource and return before either holder
  releases; the inner review records no gate execution and the outer review retains its actual shell execution
  with the refused suite separately identified, not as a business test failure or a timeout
- **AND** after release the relevant entry can obtain its missing resource and actually execute once

#### Scenario: Reported entry conflicts and real command results stay distinct

- **GIVEN** a supported inner entry refuses a busy resource and the outer command has already executed work
- **WHEN** the outer review completes
- **THEN** its record includes the linked refusal and actual command result and marks the review incomplete
  (`FAIL`, CLI nonzero, no merge-ready checklist), even if two command shells handle the refusal and return zero
- **AND** if the refusal updated the current run's state but its detail could not be published, a readable but
  empty set of event details still gives `FAIL` and identifies missing detail rather than clearing the refusal
- **AND** a genuine hard timeout is still `TIMEOUT`, and retains the linked refusal as a separate fact
- **AND** an otherwise successful command printing similar text or returning the same shell status without a current
  refusal can pass, even after a previous review of the same task recorded a real refusal

### Requirement: The gate refuses tracked files that still hold conflict markers

The gate SHALL search the tree under test for conflict-marker lines — `<<<<<<<` with or without a label,
`=======` (seven or more `=`), and `>>>>>>>` — at the start of a line, in every **tracked** file, in the working
tree **and** in the index, and it MUST turn red when it finds any, naming each hit as `<file>:<line>`. It MUST look
only at tracked line-oriented text: an untracked file, a copy under another worktree (`.worktrees/**`) or a binary
file containing a NUL byte MUST NOT produce a hit, so a documentation example or a third party's worktree cannot
fail the gate. A tree without markers MUST stay green.

#### Scenario: A committed or uncommitted marker block is found

- **GIVEN** a fixture repository whose tracked file carries a `<<<<<<<` / `=======` / `>>>>>>>` block (the shape a
  `git merge --squash` leaves behind when a commit is made without resolving it)
- **WHEN** the gate's marker check runs
- **THEN** it reports red and prints `tracked.txt:2` (the file and the line of the first marker); the same check on
  a clean checkout reports green instead of printing anything

#### Scenario: A staged marker block that the working tree no longer shows is found

- **GIVEN** a file whose marker block was `git add`-ed and whose working tree copy was then rewritten clean
- **WHEN** the gate's marker check runs
- **THEN** it reports red and names that `file:line`, because the next commit would still carry the marker

#### Scenario: Untracked, worktree and binary files are out of scope

- **GIVEN** marker text in an untracked file, in a force-tracked file under `.worktrees/other/`, and after a NUL
  byte in a tracked binary file
- **WHEN** the gate's marker check runs
- **THEN** all three produce no hit and the check stays green

### Requirement: CI runs the two gates separately and performance does not block

The CI workflow SHALL run the correctness gate and the performance suite as separate steps or jobs with
independent conclusions and logs, and a failing performance run MUST NOT turn the correctness conclusion red or
block a merge. The correctness step SHALL run the **product floor** — every section the table does not declare a
gate self-check (`verification#A changed-path list selects the sections to run, or the full suite`) — together
with the sections the push's own changed paths claim, so what the project delivers is judged on every run while a
heavy or structural self-check runs when its own sources change or in a full run — including a fixture
meta-mutation (the routing flip matrix) whose subject is the fixture's teeth rather than delivered behaviour, and
whose recorded cost is 4946 s, which is why it may not sit in the ordinary entry. The workflow SHALL obtain the
changed paths from the push's base and tip as a **NUL-separated listing** (`git diff --name-only -z`, read into a
bash array) and pass them as arguments to the suite (the existing `--paths`), never through a per-line file and
never re-derived inside the container: a path may itself contain a newline, and git's default listing C-escapes
quotes and backslashes. The workspace mount is read-only, so the paths travel as arguments rather than as a file
written into the checkout. An unclaimed path or an unresolvable base SHALL give the full suite rather than a
narrower run. The performance suite SHALL be run once before a release, in the pinned image, and the reference
numbers it prints SHALL be recorded in that release's record.

#### Scenario: The workflow carries two independent conclusions

- **WHEN** `.github/workflows/gates.yml` is read
- **THEN** the correctness step runs `openspec validate --all --strict && bash skills/teamsmith/tests/smoke.sh
  --floor --keep </dev/null --paths "$@"` inside the pinned image with the push's changed paths as that command's
  own arguments, with no FAST and no `continue-on-error`, the performance command is a separate step inside the
  same pinned image, and that step is tolerated (`continue-on-error: true`) so its failure is visible in the log
  without failing the correctness conclusion

#### Scenario: A path with a newline, a quote or a backslash survives the hand-in

- **GIVEN** a scratch checkout with a tracked file whose name contains a double quote and a backslash, and a tree
  with a file whose name contains a newline
- **WHEN** the workflow's changed-path step is run against a push that touched it, and the selector is asked for
  that path
- **THEN** the path arrives byte-for-byte (the selector answers `RUN` or `FULL` for the path the tree really has,
  not a quoted or escaped variant), the section that declares it is selected, and a shape that read the paths
  line-by-line instead loses the newline case and breaks on the escaped one

#### Scenario: The correctness step says what it ran and what it left out

- **GIVEN** a push whose changed paths claim one product row and no gate self-check, and the run of the previous
  scenario
- **WHEN** the last 25 lines of its output are read
- **THEN** they carry the selection header (`decision=`, the number of sections run and the keys it did not run),
  the selected-run token `== 选段结果 ==`, and no `smoke 全绿` — the floor run is disclosed as a selection and is
  never presented as the full gate

#### Scenario: The pre-release run is named

- **WHEN** the project's release checklist and the release records it requires are read
- **THEN** the checklist names the performance reading command to run before a release (the pinned image) and
  the release record is where its printed numbers are pasted

### Requirement: The two gates are discoverable, and the doctor names the next step

The shipped daily Skill and protocol SHALL give runnable commands for project checks, source smoke, pinned-container reference readings and non-reference host readings. `team doctor` SHALL distinguish normal maintenance-suite absence from installation damage. From the ordinary package, help for `smoke`, `test` and `perf` SHALL explain the matching source route; execution SHALL fail explicitly without a suite, not download or run a substitute.

#### Scenario: The docs name both gates and their division
- **WHEN** the shipped daily Skill and protocol, and the generated project instructions, are read
- **THEN** they distinguish `team review` and the project's checks from maintenance and give the runnable source commands: `bash skills/teamsmith/scripts/team smoke`, `bash skills/teamsmith/scripts/team perf --container` for pinned-image reference readings and `bash skills/teamsmith/scripts/team perf --host` for non-reference readings
- **AND** the instructions do not depend on opening a file omitted from the package; performance readings are separate and never a correctness verdict

#### Scenario: A missing performance suite is a next step, not silence
- **GIVEN** a complete ordinary package without the Teamsmith test suites and no unrelated doctor failures
- **WHEN** `team doctor` is run from it
- **THEN** it exits 0, describes the absent suite as source-only and names the route for maintenance, without a damaged-install or reinstall warning

#### Scenario: Help is available without running a suite
- **GIVEN** that ordinary package with no maintenance script available to the running CLI
- **WHEN** the smoke, test and perf help routes are called and each command is also invoked for execution
- **THEN** help exits 0 and shows the maintenance checkout and command, while execution exits nonzero and names the same next step
- **AND** no suite or measurement is started, no checkout is fetched and no check is reported as passed

#### Scenario: A source CLI still invokes its own suite
- **GIVEN** a matching maintenance checkout with the existing smoke and perf targets present
- **WHEN** the source CLI is invoked through the existing maintenance routes
- **THEN** the original arguments reach the matching target and its exit status is returned, while the dedicated help routes do not start smoke or take a measurement

### Requirement: The container self-test's host fingerprint is stable state, and only a real host change moves it

`bash skills/teamsmith/tests/container-tmux.sh --selftest` SHALL decide that the container touched nothing on the
host by comparing a fingerprint of the host's tmux state taken before and after the container run, and that
fingerprint MUST be built only from facts that a real host change moves: for each socket in scope — the caller's
socket and the host's default socket paths — the socket's on-disk identity, the server's own session table for
that socket, and, when a server answers there, that server's process id. No other process may be able to move the
value: running `tmux` clients, the gate shim, a `team` command, or any process whose command line merely mentions
tmux SHALL leave the value byte-identical, and servers, sessions and processes outside the sockets in scope (for
instance another project's private fixture server on this host) MUST NOT enter it. Reading the fingerprint MUST
be read-only — it MUST NOT start a server — and the self-test SHALL print both values and MUST exit non-zero when
they differ.

`container-tmux.sh --fingerprint` SHALL print the fingerprint for the current environment (honouring `TMUX` and
`TMUX_TMPDIR`) without starting a container, and `container-tmux.sh --fingerprint-check` SHALL run the fixture of
the scenarios below and exit 0 only when the client storm left the value byte-identical **and** killing a server
on an in-scope socket changed it.

#### Scenario: A client storm is not a false red

- **GIVEN** a live private server on an in-scope socket (`TMUX_TMPDIR` and `TMUX` pinned to a private directory)
- **WHEN** `container-tmux.sh --fingerprint` runs, a bounded storm of `tmux list-sessions`/`display-message`
  clients and shells whose command line names the tmux binary runs, and the command runs again
- **THEN** the two values are byte-identical and `container-tmux.sh --fingerprint-check` exits 0 — on the
  pre-change fingerprint the same storm moves the value (that red side is in the delivery report)

#### Scenario: Killing a server on an in-scope socket is red

- **GIVEN** the same fixture with the server alive and the first fingerprint recorded
- **WHEN** the server is killed and `container-tmux.sh --fingerprint` runs again
- **THEN** the two values differ, and `container-tmux.sh --fingerprint-check` exits non-zero naming both values
  while the same fixture with the server left alive exits 0

#### Scenario: A real session change is red by contract

- **GIVEN** a live server on an in-scope socket and the first fingerprint recorded
- **WHEN** a session is created on that server and the fingerprint is read again
- **THEN** the two values differ — the premise is host tmux state, so a genuine host-side change is a change

#### Scenario: The read never starts a server

- **GIVEN** a private `TMUX_TMPDIR` with no server running
- **WHEN** `container-tmux.sh --fingerprint` runs twice
- **THEN** both runs exit 0, print the same value, and no socket file appears under that directory

### Requirement: A fixture's input-box judgement distinguishes an unexpected overlay

Fixtures that judge a TUI pane's input box from a captured frame — the real-pane fixture
`skills/teamsmith/tests/pm-box-real.sh` and the frame-level judgement it shares with the correctness gate — SHALL
distinguish an **unexpected overlay** from a non-empty input box. An overlay is a whole-pane modal that has
replaced the TUI's normal input state; the measured case is Pi's project-trust prompt (`Trust project folder?` …
`Do not trust`), drawn for a project whose `.pi/skills/` the fixture's own `team init` installed. A fixture MUST
NOT report an overlay as `idle-read=NOT-EMPTY`: that token asserts that the input box holds text, and the measured
prompt holds none — the frame made the judgement locate no box below the pane's cursor (so the fixture's
`EMPTY`-only check called it a draft), and with the cursor inside the prompt it paired the prompt's own rule rows
and read the question and options as box content.

The fixture's readiness wait SHALL release only on the TUI's real input state — an input box the judgement
locates whose text is empty — and not on the first full-rule row in the pane, because the prompt's frame carries
rule rows that satisfy a bare rule-row wait. When the wait expires with an overlay present, the fixture MUST name
the overlay in its output, keep the last frame for the report, and exit non-zero **without typing anything into
the overlay**: the payload steps MUST NOT run on a pane whose input box was never located.

The real-pane fixture SHALL reach that empty input box in a project `team init` provisioned with `.pi/skills/`
installed, with no interactive trust decision and with no trust decision written to Pi's store. It MUST NOT remove
the project-local install to dodge the prompt (that would drop the shape the fixture exists to exercise), and it
MUST NOT answer the prompt by hand; the trust override it starts Pi with applies to the single run and leaves Pi's
trust store untouched. The overlay classification SHALL be exercised by a stored real frame (the
`skills/teamsmith/tests/frames/` convention) with a visible red side: with the overlay predicate disabled, the
same frame MUST be judged a draft (never `EMPTY`), so the classification is falsifiable rather than vacuous.

#### Scenario: The stored trust-prompt frame is an overlay, not a draft

- **GIVEN** the real frame `skills/teamsmith/tests/frames/pi-0.87.0-project-trust-prompt.txt` (Pi 0.87.0, private
  tmux socket, 120×30 pane, `--no-session`; provenance and cursor row recorded in that directory's README) and the
  fixture's frame-level judgement
- **WHEN** `bash skills/teamsmith/tests/pm-box-real.sh --frame
  skills/teamsmith/tests/frames/pi-0.87.0-project-trust-prompt.txt --cursor <row>` runs
- **THEN** it exits 0, prints `overlay=trust-prompt`, and does not print `idle-read=NOT-EMPTY`
- **AND** with the overlay predicate disabled (`M24_OVERLAY_DETECT=0` in the same command) it exits non-zero and
  prints `idle-read=NOT-EMPTY` — the red side proving the predicate is what changes the verdict, not the frame

#### Scenario: A real pane reaches the empty box in a provisioned project

- **GIVEN** a project provisioned by `team init` (`<main worktree>/.pi/skills/teamsmith` installed) and a real Pi
  in a private tmux socket, with Pi's trust store not carrying a decision for the project
- **WHEN** `bash skills/teamsmith/tests/pm-box-real.sh --idle-secs 3` runs, and `bash
  skills/teamsmith/tests/container-tmux.sh --with-pi --cmd "bash skills/teamsmith/tests/pm-box-real.sh --idle-secs 3"`
  runs it again in the pinned image whose HOME carries no trust store
- **THEN** both runs exit 0, both print `M45 idle-read=EMPTY ok` and `RETRACT=ok`, and neither frame carries the
  `Trust project folder?` overlay
- **AND** the project-local `.pi/skills/teamsmith` entry is still installed after the run, and the container run
  created no `trust.json` under its HOME — the prompt was neither dodged by removing the install nor answered

#### Scenario: An overlay stops the fixture before it types

- **GIVEN** the same fixture in its documented overlay mode, which starts Pi without the single-run trust override
  so the project-trust prompt is on screen
- **WHEN** `bash skills/teamsmith/tests/pm-box-real.sh --idle-secs 3 --expect-overlay` runs
- **THEN** it exits 0 after printing `overlay=trust-prompt`, and its output carries no payload step
  (`deliver_text_lines=` does not appear) and no `idle-read=NOT-EMPTY` — nothing was typed into the prompt

### Requirement: The verification seat does not implement

The independence of verification has two sides: the agent that authored a change's work does not verify it, and the
seat a project reserves for verification does not implement at all. A project SHALL identify that seat by name with
`TEAM_VERIFY_SEAT`; unset or empty resolves to `verify`, so the default protects the conventional verification seat
and blanking the value cannot switch the boundary off. `team dispatch` MUST refuse implementation work for that
seat, under the refusal, `--print` and `--force`-with-one-audit-line contract specified by
`dispatch#A verification seat is never dispatched implementation work`. Verification work itself MUST stay allowed
for the seat: the `explore`, `propose`, `verify` and `archive` phases, and undeclared-phase briefs whose `grant:`
names only `docs/team/` or `openspec/` paths — the seat writes proposal reviews and reconnaissance there. The
verification seat's row in `docs/team/OWNERSHIP.md` MUST state the boundary and point at the guard, so the roster
table and the tool agree.

#### Scenario: The ownership row states the boundary and points at the guard

- **WHEN** `docs/team/OWNERSHIP.md` is read
- **THEN** the verification seat's row states that the seat does not implement and names the `team dispatch`
  refusal, so a reader learns the rule from the table itself

#### Scenario: The configured seat replaces the default, and a blank value does not switch it off

- **GIVEN** a project whose roster carries a `checker` seat as well as the conventional `verify`
- **WHEN** `TEAM_VERIFY_SEAT=checker` is configured and an apply brief is dispatched to `checker`
- **THEN** it is refused, while the same brief dispatched to `verify` proceeds
- **AND** with `TEAM_VERIFY_SEAT` unset or empty, an apply brief dispatched to `verify` is refused

#### Scenario: Verification work stays allowed for the seat

- **GIVEN** a brief with `agent: verify`, `phase: verify` and `grant: docs/team/reports/V1-verify.md ·
  openspec/changes/alpha/specs/`
- **WHEN** `team dispatch verify V1 <brief> --print` runs
- **THEN** it proceeds, so the guard never blocks the seat's reviews and reconnaissance

### Requirement: The verifier of a change is not one of its authors

When `team dispatch` starts a task whose `phase:` is `verify` for change `C`, it SHALL refuse when that task's
`agent:` is also the `agent:` of a task mapped to `C` whose `phase:` is `apply` or undeclared, excluding mapped
tasks whose board status is `dropped`. The refusal MUST name the change, the agent and the apply tasks it found,
MUST NOT change any board status, and MUST come before any window is opened (and for `--print` as well). `--force`
MUST proceed with a warning and append exactly one audit line naming the agent, the change and the authored tasks.
When a mapped task has no resolvable brief, or its header records no `agent:`, the guard MUST print which signal is
missing and proceed — an unknowable author is never reported as a clean one.

#### Scenario: One agent's apply task blocks its own verification

- **GIVEN** a change `alpha` with an apply task `M1` whose `agent:` is `dev`, and a verify task `V1` for `alpha`
  whose `agent:` is also `dev`
- **WHEN** `team dispatch dev V1 <verify-brief>` runs
- **THEN** it exits non-zero and names `alpha`, `dev` and `M1`, and opens no window

#### Scenario: A different agent verifies

- **GIVEN** the same change and a verify brief whose `agent:` is `verify`
- **WHEN** `team dispatch verify V1 <verify-brief> --print` runs
- **THEN** it is not refused and prints the prompt

#### Scenario: A dropped apply task does not block

- **GIVEN** the same change, with `M1`'s board status `dropped`
- **WHEN** `team dispatch dev V1 <verify-brief>` runs
- **THEN** it is not refused, and the message names the dropped task as excluded

#### Scenario: A missing signal is loud, not silent

- **GIVEN** a change whose apply task's brief cannot be resolved (or whose header carries no `agent:`)
- **WHEN** the verify dispatch runs
- **THEN** it proceeds and prints which signal was missing

#### Scenario: `--force` records the override

- **GIVEN** the first scenario's pair
- **WHEN** `team dispatch dev V1 <verify-brief> --force` runs
- **THEN** it proceeds, warns that the verification is no longer independent, and appends exactly one line to
  `state/watchdog.log` naming `dev`, `alpha` and `M1`

### Requirement: A fixture observes a data-derived state before it asserts it

A fixture under `skills/teamsmith/tests/**`, and the fixtures those sources drive, that asserts a state the
console derives from an **asynchronous read** — the project-settings view's entry read, a contract re-read, the
panel's first frame, a log the tool writes — SHALL, before that assertion, observe **the state it is about to
assert**, on a settled frame and with a bounded wait: the value itself (for example the settings row already
showing the hand-edited value), not a proxy for it. A skeleton marker (a group heading, a loading or placeholder
line, an empty frame) MUST NOT be accepted as evidence that the data landed. An unconditional fixed delay followed
by a single sample (`sleep N` and one `capture-pane`/capture) MUST NOT be the evidence a data-derived assertion
rests on.

The wait SHALL be bounded and SHALL follow the counted-wait discipline of the gate's pty fixtures
(`skills/teamsmith/tests/lib/pty-wait.sh` is the model): it polls in counted rounds, carries a cap, and names
**which data-derived state** was expected in its attribution — not only that a wait expired — alongside the wait
itself and the rounds it used. When the wait runs out the fixture MUST NOT make the assertion and MUST NOT report
that scenario green: the exhaustion is a **failure** that names the wait and the state it waited for — never a
machine-attributed skip (`verification#The correctness gate judges correctness only, and a duration is a reading`), so a busy machine cannot
turn a regression into a skip.

The bound MUST NOT be a wall-clock or CPU-share performance red line
(`verification#The correctness gate judges correctness only, and a duration is a reading`, D33's rule): a read that lands slowly but inside the
bound MUST stay green, and no assertion in the fixture may fail because a correct read was slow. The bound SHALL
be recorded where the fixture lives together with the measured latency band it is derived from.

A fixed delay that only paces input (the interval between keystrokes) is not evidence and is not what this
requirement governs. What it governs is a fixed delay, or a skeleton frame, used as the evidence that data the
fixture is about to assert has landed.

#### Scenario: A read that lands later is observed, and the old shape is its red side

- **GIVEN** a scratch copy of `skills/teamsmith/tests/panel-p21.sh` whose CLI wrapper delays the settings block
  read (`__panel-data --block settings`) by a fixed delay that is inside the bounded wait (the attribution
  recipe: 0 s green, 6 s red, 6 s plus five times the horizon still red)
- **WHEN** the hand-edited-value scenario runs (the contract is edited by hand to `TEAM_NOTIFY_TMUX=true`, the
  view is reopened, the row is filtered to, and the picker is opened)
- **THEN** the fixture observes the derived state (the hand-edited value is in the picker's current entry) and the
  scenario is green, while the same run against the pre-change shape — a skeleton wait plus an unconditional
  `sleep` before Enter — is red with `非规范拼写的手改值原样显示成当前条目` unmet, the 2-core CI shape
  `✓ 108 ✗ 3`

#### Scenario: Data that never lands exhausts the wait instead of passing

- **GIVEN** the same scratch fixture with the settings read delayed past the wait's cap, or never completing
- **WHEN** the scenario runs
- **THEN** one attribution line names the wait and the state it waited for, the derived state is not asserted,
  the scenario is not green, and the exit status is not 0 — an exhausted wait is a failure however busy the machine
  is, never a skip and never a timeout reported as a pass

#### Scenario: The collapse scene's single sample becomes a bounded observation

- **GIVEN** `bash skills/teamsmith/tests/panel-b3.sh collapse` and a console whose first frame lands later than
  the fixed window the scene samples today — a delayed bundle injected through the fixture's own `TEAM_B3_PANEL`
  hook, or the loaded host on which 4 of 6 runs were red- **WHEN** the scene runs
- **THEN** it observes the console's own title (`teamsmith pulse`) on a settled frame by polling inside a bound
  and is green, while the pre-change shape — `sleep 5` then one `capture-pane`, and `sleep 6` then one capture for
  the restore — is red with `pulse 窗口里是控制台` and `恢复后同一窗口里又是控制台` unmet; the scene's other
  evidence waits (`pulse up`'s log naming the window, `capacity.log` gaining rows) follow the same rule, and a
  title that never appears is attributed at the cap by the previous scenario's rule

#### Scenario: No duration judgement enters the fixture

- **GIVEN** the fixtures' sources after this change
- **WHEN** `TEAM_SMOKE_FAST=1 bash skills/teamsmith/tests/smoke.sh </dev/null` and the gate's guard
  (`verification#The correctness gate judges correctness only, and a duration is a reading`) run
- **THEN** no assertion in these fixtures compares an elapsed time or a CPU share to a threshold — the waits'
  caps are liveness bounds recorded with their measured band — and a run in which the read landed slowly inside
  the bound is green; a fixture that turned such a bound into a duration verdict is the red side of that flip

### Requirement: A measuring fixture measures a fixed tree, not the caller's worktree

A fixture whose number is a reference reading — `skills/teamsmith/tests/panel-cpu.sh`, which the performance suite
drives — SHALL measure a **fixed measurement target**: a neutral
reference project the fixture fixes itself, not the caller's current worktree. The tree under test, whose console
bundle the run reports as the revision under test, SHALL stay the tree the fixture was invoked against, so that
the code being judged and the data being measured are two separate, named things.

The output SHALL name both: the project root that was measured and the console bundle that was run. This is
separate from the performance suite's environment self-description
(`verification#The performance suite is separate, self-describing, and its numbers are reference-only`), which names the environment
and the revision under test; this requirement fixes and names the **measurement target**. Invoking the same
command from two different worktrees SHALL measure the same project root — the
caller's working directory MUST NOT change what is measured, and a checkout's own accumulated data (its
`state/`, its worktrees, its reports) MUST NOT be what the number describes. What the numbers do is unchanged:
they are readings of a fixed target, and two runs of the same bundle are not promised to print identical values.

#### Scenario: Two worktrees, one measured target

- **GIVEN** a large checkout (this repository's worktree, with its accumulated state) and a fresh project with
  almost no data, and the same console bundle under test
- **WHEN** `bash skills/teamsmith/tests/panel-cpu.sh` runs with default arguments from each
- **THEN** both runs measure the fixture's fixed project root and name it in their output, so the same bundle is
  measured against the same data; the pre-change shape measures the caller's tree instead — measured as 3683 ms
  from a large checkout against 391 ms from a fresh project — which is the flip, and the number is a reading either
  way, never a verdict

#### Scenario: The measured root and the revision under test are named

- **WHEN** `bash skills/teamsmith/tests/panel-cpu.sh` runs
- **THEN** its output carries the project root it measured and the console bundle it ran, neither implicit, so a
  reader can tell what the number describes without reading the fixture's source; the printed root is the
  fixture's own fixed project, and a caller that names another tree explicitly for diagnostics sees that tree
  named in the output instead of it being measured silently

### Requirement: The fixture-trace scan reads ledger state, not traffic records

The gate's fixture-trace scan — the shared assertion behind every isolation claim that the fixtures wrote nothing
into the caller's real project — SHALL search the caller's ledger state only: the files under the invoking project's
`docs/team/inbox/**` and `.pi/team/state/**`, resolved from the invoking checkout's git common directory so that a
gate run inside a task worktree still scans the project's main roots, and it SHALL report each hit by path so the
failing assertion can name it.

Exactly three paths SHALL be out of scope, because they are **traffic records** — their content is what some caller
did or printed, so a fixture's own name appearing there is their intended function, not state written into the
project:

- `.pi/team/state/bg/**` — the gate's own background-job logs;
- `.pi/team/state/tmux-calls.log` — the tmux call audit log, whose own contract is
  `boundary#The gate's actions are logged, and no window carries a destructive-call grant`;
- `.pi/team/state/tmux-calls.log.forensics` — the long-retention copy of the gate's destructive-call records,
  whose own contract is `boundary#A destructive call's record outlives the call log's rotation`.

All three exclusions MUST be by exact path. Every other file under the two roots MUST stay in scope, including a
file in a subdirectory, a file that merely shares the audit log's name, and a directory that merely shares the
excluded job-log directory's name, and a trace planted in any of them MUST be reported.

The scan MUST stay falsifiable: a fixture trace planted in the ledger — `docs/team/inbox/**` or any file under
`.pi/team/state/**` other than the three excluded paths — MUST be found and reported by the same scan. The positive
and negative controls of the isolation sections are part of this requirement, so a green isolation assertion can
never come from a scan that stopped scanning.

#### Scenario: A trace in the audit log is not a leak

- **GIVEN** a scratch project root whose `.pi/team/state/tmux-calls.log` holds a line carrying a fixture's session
  name and argv, in the shape the gate records a private-socket `new-window`/`kill-session` call
- **WHEN** the fixture-trace scan runs over that root
- **THEN** it reports no hit and the isolation assertion stays green — on the pre-change scope the same line is
  reported, which is the sticky red this change removes (that red side is in the delivery report)

#### Scenario: A trace in the retention file is not a leak

- **GIVEN** a scratch project root whose `.pi/team/state/tmux-calls.log.forensics` holds the gate's record of a
  refused call — a line carrying the caller's own session name and argv
- **WHEN** the fixture-trace scan runs over that root
- **THEN** it reports no hit and the isolation assertion stays green — the file is the gate's traffic record, the
  same way the audit log is

#### Scenario: A trace in ledger state is still a leak

- **GIVEN** the same scratch root, with the trace planted in `docs/team/inbox/leak.md` and in
  `.pi/team/state/phantom.log`
- **WHEN** the scan runs
- **THEN** both files are reported by path — the negative control still turns red, so the exclusion above cannot
  be mistaken for a scan that went quiet

#### Scenario: The exclusion is an exact path, not a name

- **GIVEN** the same trace planted in `.pi/team/state/tmux-calls.log.1` and in
  `.pi/team/state/nested/tmux-calls.log`
- **WHEN** the scan runs
- **THEN** both files are reported, because the exclusion covers `.pi/team/state/tmux-calls.log` only

#### Scenario: The retention exclusion is an exact path too

- **GIVEN** the same trace planted in `.pi/team/state/tmux-calls.log.forensics.1` and in
  `.pi/team/state/nested/tmux-calls.log.forensics`
- **WHEN** the scan runs
- **THEN** both files are reported by path, because the exclusion covers `.pi/team/state/tmux-calls.log.forensics`
  only

#### Scenario: The background-job logs stay out of scope

- **GIVEN** the same trace planted in `.pi/team/state/bg/gate.log`
- **WHEN** the scan runs
- **THEN** the file is not reported (the job logs record what a caller asked a background job to print), while the
  positive control planted beside it is still reported

#### Scenario: The background-job exclusion is exact too

- **GIVEN** the same trace planted in `docs/team/inbox/bg/leak.md`, in `.pi/team/state/nested/bg/leak.md` and in
  `.pi/team/state/bg/gate.log`
- **WHEN** the scan runs
- **THEN** the first two are reported by path — a directory named `bg` anywhere but the exact excluded path is
  ledger state — and only `.pi/team/state/bg/gate.log` is not reported

### Requirement: A fixture's temp root resolves TMPDIR, carries an owned name, and is reclaimed

Every fixture under `skills/teamsmith/tests/**` that creates a temp root SHALL create it as a directory directly
under **the one resolved temp root** — the path the product library's single resolver returns (see
`One resolution decides every temp path, and it says how it decided`), with no fixture and no product call site
computing a base of its own — and SHALL
name it inside the one owned family **and** carry the project it belongs to: `teamsmith-<kind>-<ns>.XXXXXX` for a
fixture's own root, `review-<ID>` for the PM's independent checkout. The namespace token SHALL be derived from the
repository the skill lives in, resolved to its **main** checkout, so that every worktree of one project shares one
namespace and two projects installed on the same machine cannot collide; it SHALL be stable across runs and
readable to a human reading the shared temp root, and the owner marker and the run ledger SHALL both carry it
(`ns=<token>`), beside the repository identity they already carry. The owned family is declared in exactly one place
(`skills/teamsmith/tests/lib/tmp-root.sh`), and that helper is the only creator: it writes the owner marker inside
the root (the creating pid, that process's start time, the kind, the run id and the namespace) and appends the root
to the run ledger. Nothing a run creates for itself SHALL land directly under the resolved temp root under a name
another project's cleanup would plausibly claim: every per-run artifact created directly there is either
dot-prefixed (the run ledger, the pid file, the incident diagnostics) or carries this project's namespace (roots,
the queue markers, the section-filter copy). The root SHALL be reclaimed on normal exit **and** on `INT`/`TERM`; it
SHALL survive only when the caller asked for it (`TEAM_TMP_KEEP=1`, which prints the path). A fixture that spawns a
process outliving its own step (an anchor tmux session, a `sleep`) SHALL record that pid at spawn time and, in
cleanup, signal only recorded pids — never a process matched by name or command line (why:
`references/protocol.md` on the safety model, and D37 in `docs/team/DECISIONS.md`).

The resolved root's own directory in the resolver's default leg belongs to the project: the creator makes it
(mode `0700`) when it is absent, and it is the only directory the creator MAY make. A root selected explicitly
(`TEAM_TMP_ROOT` in the project contract, or `TMPDIR` in the environment) MUST already exist and be a writable
directory; when it does not, the failure SHALL name that path, the reason it is unusable and the `修法：` line that
fixes it, and MUST NOT fall back to any other root — a silent fall back to the platform default is the failure this
requirement forbids, not the failure it tolerates.

Every surface that prints the resolved root SHALL print how it was resolved (`source=tmpdir`, `source=config`,
`source=default`), and when both `TMPDIR` and `TEAM_TMP_ROOT` are set to different paths it SHALL say once which one
won and that the other was not used: a divergence between a project's pin and the invoking process's own choice is
allowed, being silent about it is not.

#### Scenario: The root resolves TMPDIR and is gone after the run

- **GIVEN** an empty private directory `D` and the inventory `bash skills/teamsmith/tests/tmp-hygiene.sh --status` taken before the run
- **WHEN** `TMPDIR=D bash skills/teamsmith/tests/config-cli.sh` finishes
- **THEN** the run's root existed under `D` while it ran, `D` holds no `teamsmith-config-cli.*` directory after it, and the `/tmp` inventory gained no new root

#### Scenario: SIGTERM reclaims the root and the fixture's own processes

- **GIVEN** a fixture started with `TMPDIR=D` whose root exists and that has recorded an anchor pid
- **WHEN** the fixture is sent `TERM` mid-run
- **THEN** the root is gone within the fixture's grace period and the recorded anchor pid no longer exists

#### Scenario: A kept root is printed, never silently kept

- **WHEN** `TEAM_TMP_KEEP=1 TMPDIR=D bash skills/teamsmith/tests/config-cli.sh` finishes
- **THEN** the root is still under `D`, the run printed its path, and `--status` lists it as kept rather than as a leak

#### Scenario: Only recorded pids are signalled

- **GIVEN** a fixture whose anchor `sleep` pid is recorded, and an unrelated `sleep` started by the caller whose command line carries the same argument
- **WHEN** the fixture's cleanup runs
- **THEN** the recorded pid was signalled, and the caller's unrelated `sleep` is still alive — the cleanup matched no command line

#### Scenario: The root carries the project's namespace, and no artifact of the run is inside the flat family's reach

- **GIVEN** a run on a machine where another installed project's cleanup is written against the pre-change flat
  family — a name-prefix pattern of the resolved temp root, the shape that deleted a live run's root and lock
- **WHEN** the run creates its root and its per-run markers, and a fixture lists the entries it created directly
  under the resolved temp root
- **THEN** the root's name carries this project's namespace beside its kind, the marker and the run ledger carry
  the same namespace, every other entry the run creates for itself directly there — its queue marker, its
  section-filter copy, its ledger and its diagnostics — is dot-prefixed or namespaced, and none of them matches
  that flat-family pattern
- **AND** the one entry the run still creates under the published family name, the gate's published lock path, is
  the exception the lock requirement governs: its loss is reported and recorded rather than silent, and the mutex
  the run rests on is the dot-prefixed companion instead
- **AND** with the fixture-mode shadow that creates the root under the pre-change flat name, that pattern matches
  the run's own working root and the assertion fails naming the path; restoring the namespaced template makes it
  pass again, so the check judges the naming rule rather than a hardcoded string

#### Scenario: One project's namespace is not another's, and a worktree shares its project's

- **GIVEN** the same skill checked out twice — two worktrees of one repository, and a second repository beside them
- **WHEN** each of the three computes its namespace and creates one root
- **THEN** the two worktrees produce the same namespace and the second repository a different one, each root's
  marker carries the namespace it was created with, and `--status` attributes the second repository's root to a
  foreign repository rather than to this project's candidates

#### Scenario: With nothing set, the default root is on disk and not on the memory-backed filesystem

- **GIVEN** a host whose `/tmp` is memory-backed and whose `/var/tmp` is a writable directory on disk, and an
  environment and a contract that set neither `TMPDIR` nor `TEAM_TMP_ROOT`
- **WHEN** a fixture creates its root and its cleanup runs
- **THEN** the root lay under `/var/tmp/teamsmith-<ns>` while it ran, it is gone afterwards, and every surface that
  printed it said `source=default`
- **AND** nothing of the run was created under `/tmp`

#### Scenario: The process's own TMPDIR wins, and the pin's loss is printed rather than silent

- **GIVEN** a contract carrying `TEAM_TMP_ROOT=P` and an environment carrying `TMPDIR=D` with `P` and `D` two
  different directories
- **WHEN** a fixture creates its root and the surface prints the resolution
- **THEN** the root is under `D` and the line says `source=tmpdir` while naming `P` as configured but not used
- **AND** with `TMPDIR` unset, the same contract puts the root under `P` with `source=config`

#### Scenario: An unusable selected root fails by name, and nothing falls back

- **GIVEN** `TEAM_TMP_ROOT` naming a path that does not exist, and then a path that exists but is not writable
- **WHEN** a fixture creates its root
- **THEN** each run fails naming that path, the reason it is unusable and a `修法：` line, nothing was created under
  `/tmp` or under the platform default, and no line claims the run used a different root

### Requirement: Killed-run residue is identifiable and reclaimable through one entry

`bash skills/teamsmith/tests/tmp-hygiene.sh` SHALL be the single operational temp-root entry: `--status` (a read-only
inventory: the resolved root **with its resolution source**, per root the path, size, file count, age, recorded
owner and occupancy, plus the resolved root's
free and total bytes and inodes, or a statement that a figure cannot be read, plus — when the resolved root is not
the previous default `${TMPDIR:-/tmp}` — how many family directories remain directly under that previous default and
the one command that reclaims them, printed and never executed), and `--sweep`
(the reclaim). `--status` SHALL also list the owned family's entries that are not directories — the product's own
`teamsmith-inotify-probe.*` and `teamsmith-review-queue.*` leftovers, and the gate's dot-prefixed incident
diagnostics — as *not a root*, so no entry in the family is invisible; none of them is ever a `--sweep` candidate.
Residue that outlives a killed run SHALL be identifiable without guessing: the root's base name is
in the owned family, and a root created through the shared helper carries the owner marker inside it.
`--sweep` SHALL reclaim a root only when it is older than the age threshold (`--age <minutes>`, default 30,
`TEAM_TMP_SWEEP_AGE`) **and** no process holds it (see the next requirement); `--dry-run` SHALL print the same
inventory and delete nothing. Exit status: `0` — every candidate reclaimed or skipped by a printed rule; `3` —
refused, nothing deleted, because a safety precondition could not be established. Dot-prefixed diagnostics (the
smoke's incident files) are evidence: `--status` lists them with their age and `--sweep` never deletes them.
One invocation of `--sweep` SHALL work on exactly one base — the resolved root it prints — so reclaiming the
residue of a previous default is that same command with the previous default selected explicitly, never a second
candidate rule and never a second sweep implementation.

#### Scenario: A SIGKILLed run's residue is listed and reclaimed

- **GIVEN** a fixture run with `TMPDIR=D`, killed with `KILL` after creation, so its root and run ownership evidence survive
- **WHEN** `TMPDIR=D bash skills/teamsmith/tests/tmp-hygiene.sh --status` and then `--sweep --age 0` run
- **THEN** `--status` lists that root with its size, file count and recorded owner and does not count it as occupied, and `--sweep --age 0` removes it, printing the reclaimed total

#### Scenario: A young root is skipped, not deleted

- **GIVEN** a proved local root under `D` created a minute ago, with the default age
- **WHEN** `--sweep` runs
- **THEN** the root is intact and printed as skipped for its age

#### Scenario: A proof that cannot be established deletes nothing

- **GIVEN** a private environment with otherwise eligible roots but no actual access to the process occupancy evidence from `/proc` or `lsof`
- **WHEN** `--sweep --age 0` runs
- **THEN** it exits 3, every candidate is intact, and the message names the mechanism that could not be used

#### Scenario: Family entries that are not roots are visible and never swept

- **GIVEN** a `teamsmith-inotify-probe.*` file, a `teamsmith-review-queue.*` file and a dot-prefixed
  `.teamsmith-smoke-diag.*` file beside a proved local stale `teamsmith-smoke.*` directory in the resolved temp root
- **WHEN** `--status` and then `--sweep --age 0` run
- **THEN** `--status` lists all four, naming the three files as not a root, the sweep removes only the stale
  directory, and the three files are still there afterwards

#### Scenario: Residue under the previous default is visible and one command away

- **GIVEN** a proved local stale `teamsmith-smoke.*` directory directly under `${TMPDIR:-/tmp}` while the resolved root is the
  disk-backed default, so the sweep's base is not that directory's base
- **WHEN** `--status` runs, and then `--sweep --age 0` runs against the resolved base
- **THEN** `--status` counts that directory, names the previous default and prints the exact command that reclaims it
  (`TMPDIR=/tmp bash skills/teamsmith/tests/tmp-hygiene.sh --sweep …`), the sweep against the resolved base does
  not touch it, and the printed command reclaims it when run

### Requirement: The sweep proves occupancy and touches this project's own roots only

`--sweep` SHALL consider only directories whose base name starts with `teamsmith-` or `review-`; any other path,
and any dot-prefixed name, MUST NOT be a candidate. Positive ownership evidence SHALL bind the exact path to
the calling project's repository: a matching run marker and path/run ledger entry for a Teamsmith root, or
matching Git linkage or worktree registration for a review checkout. A name, a matching task ID, a record by
itself or directory layout MUST NOT authorize deletion. Foreign and unproved entries SHALL be named and left
intact without preventing removal of a separately proved eligible root. For every candidate it SHALL first prove that no process holds
the root — no live process whose current directory, an open file or its executable lies inside it, established by
scanning the running processes (`/proc` on Linux; `lsof` as an available cross-check) — and a root that is held
MUST be skipped and printed as occupied whatever its age. A candidate that is a git worktree registered with the
main repository MUST NOT be removed with `rm -rf`: the sweep SHALL print the exact
`git -C <root> worktree remove --force <path>` command instead — the skill runs no git write operations
(`references/protocol.md`) — and for a registration whose directory no longer exists it SHALL print the
`git -C <root> worktree prune` remedy. A `review-<ID>` root is a checkout, not evidence: before reclaiming it the
sweep SHALL print the configured `reviews/<ID>.md` path and its committed state in the main worktree. If that
record is missing, absent from `HEAD` or has uncommitted changes, the sweep MUST refuse reclamation of that
local checkout, naming the checkout, record path and reason. If this refusal leaves nothing to do, the sweep
SHALL exit 3 without deleting anything. If other roots independently qualify for removal and all sweep-wide
safety checks succeed, the sweep SHALL reclaim those roots and exit 0 despite the refusal. `--dry-run` SHALL
report the same decisions without deleting anything. The inventory of everything the sweep will reclaim — path,
size, file count, with the total — SHALL be printed before the first deletion. The gate's lock
paths MUST never be candidates or deletions: the published lock path (what `TEAM_SMOKE_LOCK` names, by default
`${TMPDIR:-/tmp}/teamsmith-smoke.lock`), the machine lock the run actually holds (the dot-prefixed companion of
that path), and the run records beside the companion. `--status` SHALL list them with the role each one plays, so
that an operator reading the shared temp root can tell the run's mutex from its compatibility claim, and a root
attributed to another repository SHALL stay visible and untouched rather than being mistaken for this project's.

#### Scenario: An occupied root is skipped, whatever its age

- **GIVEN** a fixture started with `TMPDIR=D` whose root exists and whose process is alive
- **WHEN** `TMPDIR=D bash skills/teamsmith/tests/tmp-hygiene.sh --sweep --age 0` runs
- **THEN** the root is intact, printed as occupied with the holder's pid, and the exit status is 0

#### Scenario: A live orphan is occupancy, not a free root

- **GIVEN** a root whose recorded owner pid is dead and whose only holder is a process with its current directory inside the root (the shape a killed run leaves)
- **WHEN** `--sweep --age 0` runs
- **THEN** the root is skipped and printed as occupied, and it is not deleted

#### Scenario: A registered worktree is never removed by the sweep

- **GIVEN** a scratch repository with a worktree registered at `D/review-T1.1` whose directory exists
- **WHEN** `--sweep --age 0` runs
- **THEN** the directory is still there, its registration is unchanged, and the output carries the `git -C … worktree remove --force …` line

#### Scenario: A review checkout without a committed record is refused

- **GIVEN** an otherwise eligible `D/review-T1.1` checkout proved local by its Git linkage, with the configured `reviews/T1.1.md` missing, not yet committed or modified but uncommitted in the main worktree
- **WHEN** `--sweep --age 0` runs with just that checkout
- **THEN** it exits 3, deletes nothing and names the checkout, record path and record state
- **WHEN** the same sweep runs with two additional stale `teamsmith-` roots, each independently proved local and unoccupied, with all other safety conditions met
- **THEN** it again names and preserves the refused checkout, reports the record path and state, removes both eligible roots and exits 0

#### Scenario: The gate lock is reported, never swept

- **GIVEN** the published lock path, its machine-lock companion and the companion's run records, alongside a stale
  `teamsmith-smoke.*` directory proved local by its run ledger
- **WHEN** `--status` and `--sweep --age 0` run
- **THEN** all three still exist, each printed as not being a root and with its role (published claim, run mutex,
  run records), and only the stale directory is reclaimed

#### Scenario: A mixed shared base never grants ownership by resemblance

- **GIVEN** a shared scratch base with a proved local stale root, an unmarked stale family directory and a checkout linked to another repository with the same review ID and a local same-ID record
- **WHEN** the calling project's sweep previews and then reclaims eligible roots
- **THEN** only the proved local stale root is removed, and the unproved directory and foreign checkout are named with the reason each is left intact

### Requirement: The gate reports its own temp-root usage and asserts nothing it created outlives it

`bash skills/teamsmith/tests/smoke.sh` SHALL print, at its start and again with its result summary — also when the
run fails — one line carrying its own root's path, its size and its file count, and it SHALL assert that every root
the run created is gone: the fixtures' roots are recorded in a run ledger outside the roots, and at the end of the
run (FAST mode included) a surviving root that the run did not declare kept SHALL be a failing assertion naming
that path and its size. A root kept on purpose (`TEAM_TMP_KEEP=1`) SHALL be printed as kept and MUST NOT be
presented as reclaimed. The assertion SHALL be falsifiable: with the fixture-mode knob set, a nested fixture skips
its own cleanup, and the gate MUST then report that root as a failure — the same knob is a red side in
`tmp-hygiene-checks.sh --self-test`.

#### Scenario: A clean round prints its usage and leaves nothing behind

- **GIVEN** the inventory taken before the run
- **WHEN** `TMPDIR=D TEAM_SMOKE_FAST=1 bash skills/teamsmith/tests/smoke.sh </dev/null` finishes green
- **THEN** the start and end lines name the run's root with its size and file count, and the inventory taken after the run holds no root that the run created

#### Scenario: A leaked nested root is a red assertion

- **GIVEN** the fixture-mode knob that makes a nested fixture skip its cleanup
- **WHEN** the gate runs
- **THEN** it fails, and the failure names the surviving root's path and its size instead of reporting a clean round

#### Scenario: A kept root is declared, not claimed as reclaimed

- **WHEN** the gate runs with `TEAM_TMP_KEEP=1`
- **THEN** the output prints the root as kept, and no line claims the round left nothing behind

### Requirement: The fixtures' temp-root ownership rule is enforced by a static check

`bash skills/teamsmith/tests/tmp-hygiene-checks.sh --lint` SHALL check every temp-root template under `skills/teamsmith/**`
that resolves directly under the resolved temp root (the path the one resolver returns) and exit `1` naming
`<file>:<line>` when a
template hardcodes an absolute directory other than the resolved temp root, when a root template names its root
outside the owned family or without this project's namespace, or when a per-run template creates an entry directly
under the resolved temp root whose name is neither dot-prefixed nor namespaced. It SHALL also exit `1`, naming
`<file>:<line>`, when a template or a path expression derives the temp root itself instead of calling the one
resolver — `${TMPDIR:-/tmp}`, `${TMPDIR}`, a JS runtime's equivalent of the same fallback, or a `mktemp` template
built from a literal `/tmp/…` — because a second derivation is a second answer, and two answers is how a cleaner and
a gate come to disagree about the base. The resolver's own definition and the creator's delegation to it are the
only exemptions; the check SHALL skip its own source and any nested root
created inside an existing root (`$TMP/…`). The rule the check enforces is the
one that keeps a foreign project's cleanup from matching a live run, so it covers the fixtures **and** the
product's own temp templates, not only the fixtures; the check SHALL run inside the correctness gate, and the gate
SHALL go red when a hardcoded, foreign-named, namespace-free or self-computed template reappears: the red sides are
a fixture-mode copy of a
source with one template rewritten to a literal `/tmp/…` path, a second copy whose template keeps the family
name but drops the namespace, and a third copy that computes the base inline beside the resolver.

#### Scenario: A hardcoded root is a finding, at its line

- **GIVEN** a copy of a fixture whose root template was rewritten to `mktemp -d /tmp/whatever.XXXXXX`
- **WHEN** `--lint` runs against that copy
- **THEN** it exits 1 and the finding names the file and the line of the template

#### Scenario: A template that cannot be attributed to a project is a finding

- **GIVEN** a copy of a source whose template keeps the owned family's prefix but carries no namespace, and a copy
  of a source whose per-run template sits directly under the resolved temp root with neither a namespace nor a
  leading dot
- **WHEN** `--lint` runs against each copy
- **THEN** both exit 1, and each finding names the file and the line and says whether the name is outside the
  family or not attributable to a project

#### Scenario: A second derivation of the base is a finding

- **GIVEN** a copy of the tree in which one product call site resolves its own base with `${TMPDIR:-/tmp}` while the
  resolver answers the disk-backed default
- **WHEN** `--lint` runs against that copy
- **THEN** it exits 1 and the finding names that file and line as a self-computed temp root, and the untouched tree
  exits 0

#### Scenario: The migrated tree is clean

- **WHEN** `bash skills/teamsmith/tests/tmp-hygiene-checks.sh --lint` runs on the tree this change lands in
- **THEN** it exits 0 and prints how many templates it checked

### Requirement: Every wait in the gate is bounded and attributes at its cap

A wait in the gate's sources (`skills/teamsmith/tests/**` and the fixtures those sources drive) that waits for a
real process or state to arrive SHALL carry a round count and a cap, SHALL poll in counted rounds, and SHALL
refresh the running section's progress reading on every round, so that a section that is legitimately waiting is
distinguishable from a section that is stuck. At its cap the wait SHALL print one attribution line — the wait's
own name, the rounds it used as `<n>/<cap>`, and what it observed (the state it was waiting for and the last
reading it got) — before it returns a non-green status; a wait MUST NOT return quietly having observed nothing.
An unbounded `while` loop that sleeps SHALL NOT exist in the gate's sources.

The gate SHALL carry a static check over its own sources: the `while`+`sleep` loops are inventoried in one place
with the cap each one carries or the structure that bounds it (a stop file, a deadline, the owner's lifetime), and
an uninventoried loop, or an inventoried loop that lost its cap, turns the check red. `tests/lib/pty-wait.sh`'s
settled-frame discipline and its attribution-at-the-cap semantics are the model for a bounded wait and are unchanged
by this requirement.

#### Scenario: An unbounded poll loop cannot appear unnoticed

- **GIVEN** the gate's sources and the static check running inside the gate (a pure-logic FAST section)
- **WHEN** the check runs on the clean tree, and then in a scratch tree that adds a new
  `while :; do sleep 1; done` loop to a fixture
- **THEN** the clean tree is green, the scratch tree is red and names the file and line of the new loop, and
  restoring the file makes it green again

#### Scenario: A wait that exhausts its cap says what it was waiting for

- **GIVEN** a fixture whose probe never reaches the waited-for state and whose cap is three rounds
- **WHEN** its wait runs
- **THEN** one line names the wait, prints `3/3`, and carries the last observed reading, the wait returns a
  non-green status, and the section's timing record shows its progress ticks advanced during the wait (the wait
  was polling, not stuck)

#### Scenario: The pty fixture's settled-frame waits are unchanged

- **WHEN** `bash skills/teamsmith/tests/lib/pty-wait.sh --self-test` and the gate's pty sections run
- **THEN** their existing semantics — settled frames, the bounded extension, and the attribution at the ceiling —
  are unchanged, and the new inventory names their loops rather than replacing them

### Requirement: The run reports each section's outcome counts and its slowest sections

A run of `skills/teamsmith/tests/smoke.sh` SHALL report, once per started section and no later than the
line that closes it, the section's elapsed time in seconds and the outcome counts accumulated while it ran:
the number of `✓` assertions, the number of `✗` assertions, and the number of `SKIP` attributions, in a
form the section's own line carries (for example `12b · … · 41.2s · ✓37 ✗0 SKIP1`). It SHALL print the
closing line for the last started section before the run's result line, so every started section is
accounted for. At the end of the run it SHALL print one summary of the **slowest N sections** (N = 5, a
fixture-only knob may change it), each with its id, its seconds and its counts.

The counts SHALL be deltas of the run's own counters: summed over the closing lines they SHALL equal the
totals the run's result line prints, so the accounting can be checked against the run itself.

This accounting SHALL be a **report and never a verdict**: no line it adds may carry the colour-red mark the
gate's red-line counting matches (`  \033[31m✗\033[0m`), no duration it reports may be compared to a
threshold by it, a section that is merely slow MUST stay green, and neither the closing lines nor the
summary may change the run's exit status or suppress a subsequent section. A run that selects sections
(`verification#A changed-path list selects the sections to run, or the full suite`) numbers the sections it
actually starts from 1 and obeys the same rule.

#### Scenario: A green run accounts for every section and closes with the slowest ones

- **WHEN** `TEAM_SMOKE_FAST=1 bash skills/teamsmith/tests/smoke.sh </dev/null` runs on a clean tree
- **THEN** it exits 0, every started section has exactly one closing line carrying its `✓`/`✗`/`SKIP` counts
  and its seconds (including the last section, whose closing line precedes `== 结果 ==`), the sums of the
  per-section counts equal the totals in `== 结果 ==`, and a slowest-N summary naming at most five sections
  with their seconds is printed before the run ends

#### Scenario: The accounting is not a red line and does not disturb the existing red-line counters

- **GIVEN** the gate's sources with one section made slower on purpose under the fixture switch (no
  assertion, threshold or skip rule changed)
- **WHEN** the run finishes and `bash skills/teamsmith/tests/flip-m33.sh` runs
- **THEN** the slower section's line carries its measured seconds, no closing line carries the red mark
  `  \033[31m✗\033[0m` (a count of `✗` assertions is plain text, not the marker), the run stays green, and
  `flip-m33.sh` reports the same red-mark counts and the same full-run token expectations as before

#### Scenario: A failing section is described, not decided, by the counts

- **GIVEN** a run in which one section's assertion fails
- **WHEN** that section closes and the run ends
- **THEN** its closing line reports at least one `✗`, the run's exit status is the same as it was before the
  accounting existed, and the sections after it still run

### Requirement: A changed-path list selects the sections to run, or the full suite

`skills/teamsmith/tests/section-paths.tsv` SHALL be the one place a path→section claim lives, with comment
header lines documenting the exempt path class, the prologue keys, the matcher's semantics and the **gate
self-checks** (one `# gate-self-check:` line naming the keys of the sections whose subject is the gate's own
machinery — including a fixture meta-mutation whose purpose is to prove another section's assertions bite: that
is a statement about the fixture, not about what the project delivers),
and one row
per section carrying the section's key, its id as the sources spell it, the repo-relative patterns it
covers, the keys of the sections that must run before it, and the basis of the claim. Every section that line
does not name is part of the **product floor** — the sections that judge what the project delivers — and the
floor is the default, so a section nobody declared is in it. `bash
skills/teamsmith/tests/section-select.sh --paths <path>…` SHALL answer with `decision=FULL|NONE|RUN` and
exit 0 without running the suite and without calling git (the caller supplies the paths, for example from
`git diff --name-only <base>...HEAD`):

- **`NONE`** — every given path is in the declared exempt class (`docs/**`, the team ledger) and no row
  claims it: no gate section needs to run, and the output says so.
- **`RUN`** — every given path is claimed: the answer lists the keys whose patterns match, always including
  the prologue keys and the transitive closure of the rows' `needs` keys, and names the paths behind each
  key.
- **`FULL`** — at least one given path is claimed by no row and is not exempt: the answer names those paths
  and prescribes the full suite (running more is always safe; running too little is not).

`bash skills/teamsmith/tests/section-select.sh --floor [--paths <path>…]` SHALL answer the
same way with one addition: the selection always carries the prologue, every floor section and the closure of
their `needs` keys, with the path-claimed keys added when paths are given — so a client can ask for “the product
plus whatever this change touches” in one decision. The paths are the existing `--paths` interface and nothing
else: there is no per-line file reader, because a path may itself contain a newline, and the caller still
supplies them (the selector calls no git). A floor with no product section SHALL exit non-zero naming the empty
floor rather than running the prologue alone.

With `--check` the selector SHALL verify its own basis in pure logic: every section in the gate's sources
has exactly one row and every row's key resolves to exactly one section; a literal pattern (one without a
wildcard) exists in the tree, except for a specifically attributed absent internal prerequisite in a product-only
checkout under `verification#A gate that cannot judge says so`; the exempt class is claimed by no row; every `needs` key exists and
refers to a section that appears earlier in the sources; the `gate-self-check` header names keys that each
resolve to exactly one row, repeats none, and names no prologue key (a key the line does not name is a floor
section, so a misspelt or stale key would quietly move a self-check into CI or a product section out of it); and a real-tree path token named inside a section's
own text (under the documented normalizer for the suite's path variables) is covered by that row's
patterns — a section that reads a path it does not declare is red and names the token and its line. An
unknown key, a path outside the repository, or a malformed row SHALL exit non-zero with the reason and run
nothing.

A skipped internal literal's existence check MUST print `SKIP（条件不满足）` with its row key and exact path,
and the selector's summary MUST count it separately from `ok` and `bad`. A `--check` with only such skips and
no failed integrity check SHALL exit 0; any missing product literal, unknown or misspelled internal path,
corrupt mapping, or missing internal literal in an internal/partial checkout MUST still fail. The exception MUST
NOT remove mapping rows, narrow their patterns, exempt product paths, skip token coverage or alter
`FULL|NONE|RUN`, the needs closure, coupling, or copy syntax checks. Embedded invocations in smoke MUST relay
the skip attributions and account for them rather than converting their exit 0 into evidence that the missing
files were checked successfully.

`bash skills/teamsmith/tests/smoke.sh --paths <path>…`, `bash skills/teamsmith/tests/smoke.sh --floor
[--paths <path>…]` and `bash skills/teamsmith/tests/smoke.sh --select
<key>[,<key>…]` SHALL run the selection: the prologue, the selected sections and their `needs` closure, in
source order, with the unselected sections not executed; an unknown key exits non-zero and runs nothing. A
run without any of these flags SHALL behave exactly as before (every section runs) — the full suite stays the
default and the delivery/review/archive gate, and a selection is a batch filter that never changes what a
selected section asserts. Checkout-prerequisite attributions obey the same rules in selected and full runs;
the selected-run disclosure and result-token rules remain unchanged.

#### Scenario: A docs-only diff needs no section, and a run that selects says so

- **WHEN** `bash skills/teamsmith/tests/section-select.sh --paths docs/team/BOARD.md
  docs/team/reports/P97-dev3.md` runs, and then `bash skills/teamsmith/tests/smoke.sh --paths
  docs/team/BOARD.md` runs
- **THEN** the selector prints `decision=NONE` and states that no section needs to run, and the suite run
  prints that no section was affected, starts no section (no `== <id> ==` header appears), prints no result
  line, prints no `smoke 全绿`, and exits 0

#### Scenario: A product path selects the sections that cover it, and their prerequisites

- **WHEN** `bash skills/teamsmith/tests/section-select.sh --paths skills/teamsmith/scripts/lib/outbox.sh`
  runs, and the resulting selection is run with `--select`
- **THEN** the decision is `RUN`, the listed keys include every key whose row declares that path (the data
  file is the authority) plus the prologue and the closure of their `needs` keys, and the selected run's
  output contains their section headers and none of the unselected sections'

#### Scenario: A section's prerequisites run with it instead of being assumed

- **GIVEN** the selector's data declares that section `17` needs `15b` (the gate's own comment says `17`
  reuses the fake settings/spec tree `15b` builds)
- **WHEN** `bash skills/teamsmith/tests/smoke.sh --select 17` runs
- **THEN** the output carries `15b`'s header before `17`'s, and `17`'s closing line reports the same counts
  as in a full run of the same tree (a selection must not turn its assertions into a vacuous pass)

#### Scenario: A path no row claims falls back to the full suite

- **WHEN** `bash skills/teamsmith/tests/section-select.sh --paths ci/some-new-thing` runs
- **THEN** the decision is `FULL`, the output names that path as unclaimed, and the run it prescribes is the
  full suite — the fallback cannot be reached by claiming too little

#### Scenario: A weakened or incomplete table is red, not silently narrow

- **GIVEN** the clean tree, then a scratch tree whose table loses one section's row, then a scratch tree
  whose row for one section no longer covers a path that section's own text names
- **WHEN** `bash skills/teamsmith/tests/section-select.sh --check` runs in each
- **THEN** the clean tree is green, both scratch trees exit non-zero and name the offending section (and, in
  the second, the token and its line), and restoring either makes it green again

#### Scenario: Missing planning literals are visible but product literals still fail

- **GIVEN** a clean product-only export and a scratch copy whose mapping also claims the nonexistent product
  literal `skills/teamsmith/tests/p98-no-such-literal.md`
- **WHEN** `bash skills/teamsmith/tests/section-select.sh --check` runs on each
- **THEN** the export exits 0 with separate skip counts and row/path attributions for `AGENTS.md`, `SCOPE.md`,
  `.pi/skills` and `openspec/changes/archive`, but the mutated copy exits 1 and names the missing product literal
- **AND** an internal checkout missing one of those internal literals exits 1, and a product-only table naming
  the nonexistent `openspec/changes/typo-planning-file.md` exits 1 rather than getting a blanket prefix exemption

#### Scenario: Public selector integrity and selection stay live

- **GIVEN** a product-only export and separate scratch copies with a missing row, narrowed pattern, unknown
  needs key, claimed exempt path, or undeclared product token
- **WHEN** `section-select.sh --check` runs against each copy, and the clean export runs the existing
  `--paths`, `--select` and `--verify-copies` checks
- **THEN** each corruption exits non-zero and names its original reason despite internal-literal skips;
  the clean export retains the same selection decisions/closure as the corresponding internal tree and all
  generated copies pass `bash -n`

#### Scenario: The floor is every section nobody declared a gate self-check

- **GIVEN** the clean tree, then a scratch copy of the table whose `gate-self-check` line loses one key, and a
  second copy whose line gains a key that no row carries
- **WHEN** `bash skills/teamsmith/tests/section-select.sh --floor` runs in the clean tree and in each copy, and
  `--check` runs on both copies
- **THEN** the clean tree's floor lists every section except the ones the line names, the first copy's floor gains
  exactly that section (the declaration is the only way out of the floor), and the second copy's `--check` exits
  non-zero naming the unknown key — restoring the line makes each green again

#### Scenario: A floor and a changed path answer in one decision

- **WHEN** `bash skills/teamsmith/tests/section-select.sh --floor --paths
  skills/teamsmith/tests/section-select.sh` runs, and then `--floor --paths ci/some-new-thing`
- **THEN** the first decision is `RUN` and its keys are the floor plus the `36` row and its `needs` closure, the
  second is `FULL` (an unclaimed path still prescribes the whole suite, floor or not), and neither invocation runs
  a section

### Requirement: A selected run says what it did not run

A run that selects sections SHALL NOT be mistakable for a full run: before its first section it SHALL print
one header naming the decision, how many of the gate's sections it will run and which keys it will not, its
result line SHALL use a distinct token (`== 选段结果 ==`, never `== 结果 ==`) and the run MUST NOT print the
full-run token `smoke 全绿` in any selection mode. The not-run list SHALL appear within the last lines of
the run's output, so the output tail that `team review` records
(`verification#The record states what was verified`) carries it without a rerun. A report whose evidence is
a selected run SHALL name the sections that did not run and MUST NOT present the run as a full-suite run;
`PASS` for a selected run means the sections it ran were green, never that the gate ran.

#### Scenario: The selection is visible in the run and in the recorded tail

- **WHEN** `bash skills/teamsmith/tests/smoke.sh --select 12b` runs and the last 25 lines of its output are
  read
- **THEN** the header names the decision and the unselected keys, the last 25 lines contain the not-run list,
  the result line reads `== 选段结果 ==`, `smoke 全绿` appears nowhere in the output, and the exit status
  reports only the sections that ran

#### Scenario: A run with no affected section runs nothing and claims nothing

- **WHEN** `bash skills/teamsmith/tests/smoke.sh --paths docs/team/BOARD.md` runs
- **THEN** it prints that no section is affected, prints no result line at all, prints no `smoke 全绿`, runs
  no section, and exits 0 — the message is a decision, not a green gate

#### Scenario: An unknown selection is refused before anything runs

- **WHEN** `bash skills/teamsmith/tests/smoke.sh --select no-such-section` runs
- **THEN** it exits non-zero, names the unknown key, and starts no section

### Requirement: A gate that cannot judge says so

The correctness gate SHALL distinguish a product-only checkout, which deliberately contains the published product and `openspec/specs/` but none of this development repository's internal surfaces (`docs/team/`, `openspec/changes/`, `AGENTS.md`, `SCOPE.md`, `.pi/prompts/`, `.pi/skills/`), from an internal or partially populated checkout. Classification MUST inspect the checkout under test before creating fixture data; inherited project identity, CI environment, and a fixture-created ledger MUST NOT decide it. An empty, unreadable, malformed or partially populated internal surface MUST NOT be treated as absent. No production environment override SHALL turn a missing product or internal-checkout file into a prerequisite skip.

Only a check whose named prerequisite is one of those deliberately absent internal surfaces SHALL skip on a product-only checkout. Each such attribution MUST print `SKIP（条件不满足）`, the affected check and missing prerequisite, be counted as a skip rather than a pass, and reach the gate's output and per-section/run accounting. Missing product files, unavailable required tools, a failed executed assertion, and corruption of a present internal surface MUST retain their existing failure/degradation rules; the checkout classification MUST NOT swallow them. An executed check's verdict MUST rest on evidence the subject itself carries: when the call's command word is the wrapped command itself (`tmux`), an isolation wrapper defined in one file MUST NOT certify a mutation call made by another file, while a dedicated wrapper name defined alongside the caller MAY keep its directory-level meaning; a check MUST NOT be reported as satisfied on evidence the subject does not have. A run with prerequisite skips and no failures SHALL exit 0, without claiming the skipped checks passed; a real failure alongside skips MUST still exit non-zero.

The same correctness command SHALL run on both shapes, with no second public suite. The product's static checks, skill loading, published-spec validation, container-build checks and every ledger-independent fixture MUST remain eligible exactly as before (including the existing FAST/full and tool-premise rules). A fixture that provisions its own ledger MUST still run in the product-only checkout. For an internal checkout, except for the three route-page control replacements, the reply-observer duplicate-execution retirement, the routing-argv repeat replacements, the routing-parameter replacements, the selected-settings display replacements, the perf help claim replacement, the late-record recipe replacements and the marker-reply supersession replacements specified below, every pre-existing assertion MUST still execute with its original verdict and at least its pre-change per-section pass count under identical run settings; replacing an existing assertion with a new one MUST NOT satisfy that coverage comparison. CI's correctness step MUST retain its blocking failure semantics, and it SHALL run the product floor the way `verification#CI runs the two gates separately and performance does not block` states: a failing applicable product assertion in that step fails the job, and the selection it makes is disclosed in the output tail rather than presented as the full gate.

The route-page replacement exception is the three complete nested walks in the route-page controls for a column-zero
command line, an undeclared command-page usage and an unread group level, as specified by
`dispatch#The printed route is a route that works`. Their shared file judgement and the two single-page
damaged/normal renderer experiments SHALL replace those executions, not skip their content obligations.
The delivery evidence SHALL map each retired control to its replacement's intended-rule finding and no-finding
normal result. Its counted objects SHALL be routes.sh's own `✓/✗` totals and per-case named result inventory,
not smoke's single successful-child section count; nested-walk log lines MUST NOT be added to parent counts.
Pre-change evidence SHALL identify each old parent assertion and count from source, retain the existing non-FAST
51m record and manually reproduce only the undeclared-usage control once with unchanged test source. The other
two old controls SHALL be labelled source-attributed, not rerun; no modified baseline test or selector is allowed.
Post-change evidence SHALL come from non-FAST `bash skills/teamsmith/tests/routes.sh pages`, including actual
`替代④`, `替代⑪`, `替代⑬` results and its own totals. FAST/default smoke does not produce this sample evidence.
Old parent, nested-walk, new sample and any retained full-flips totals MUST retain their separate provenance,
not be summed or presented as comparable measurements of identical execution scope.

Only counts attributable to these named replacements MAY differ; the real route walk and all other controls
MUST retain their original assertions/count obligations, with the unchanged normal real-walk command compared
under identical settings. Replacement assertions SHALL count only when executed; neither an assumed old count,
duplicate success lines nor a retired assertion reported as passed SHALL make the new total resemble the old one.
This exception permits no new prerequisite skip or permanent deletion-policing guard.

The separate reply-observer exception SHALL retire only the forced-missing-observer replay of complete
bounded/flip groups, its failure-only trace replay, the bounded notice predicting a later full_scan skip, and
the seven old skip-path checks replaced by focused diagnostic/outcome checks and their negative controls.
Only those retired executions SHALL be removed from the comparison inventory; no other assertion, normal
bounded run or original mutation arm SHALL be retired under that exception. Child replay counters MUST NOT
be subtracted from parent counters that never included them. The replacement SHALL report its actual checks
and distinct skipped observation identities, never pad passes to preserve an obsolete raw total. This exception
does not modify the route-page obligations above or permit a new prerequisite skip.

The routing-argv exception SHALL retire only the complete boundary executions for
`worker-literal-resplit` and `pm-literal-resplit`, replacing them with actual-shell argv checks, and the
second complete CORE executed on the unmutated source tree at the end of `--flip`. It SHALL retain the
first complete normal CORE, including the normal worker/PM literal-argv launch and continuation checks,
and all other mutation arms. The replacement SHALL preserve the three existing intended-failure identities:
`worker-expansion-literal-argv:extra`, `pm-expansion-literal-argv:extra` and
`pm-resume-literal-argv:builtin`. Each modified arm SHALL obtain healthy, mutated and byte-restored results
on its own copy, with real PM identity validation and legal private configuration/continuation metadata.
Expected argument values SHALL be fixed independently of the product tokenizer; the observation SHALL be
arguments actually formed by Bash, not product tokens compared with themselves. An unmet setup or renderer
error MUST NOT count as the intended argv failure.

This exception deliberately drops unrelated template/role/refusal/PM-transaction observations on those two
mutated trees and a second independent normal-tree repeatability sample; it does not claim equivalent
preservation of those incidental observations. Their normal coverage remains in the first CORE and original
groups. The retired full executions SHALL have no alternate slow entry and no prerequisite skip. Existing
parent failure accounting SHALL consume child exit codes, intended-failure names and healthy/restored outcomes;
a sample failure MUST NOT disappear in a helper-only result. Actual replacement assertions SHALL be counted
where executed, separately from child totals; a retired pass MUST NOT be reported as executed, and no fixed
global total or net elapsed saving is promised. This exception changes neither the route-page/reply-observer
exceptions nor normal first-order routing coverage.

The routing-parameter exception SHALL replace repeated negative CLI permutations in normal boundary
verification with shared direct parameter judgements and named real-call refusal witnesses. It SHALL also
replace complete boundary execution in exactly five original mutation arms: `extra-shadow`,
`template-shadow`, `template-unbound`, `template-roles` and `literal-shell-expansion`. Their direct
judgements SHALL be the same assertions executed by normal boundary verification, with fixed expectations
independent of the product algorithm. A separate test-only parameter selection SHALL perform no project
initialization, configuration-writer calls, dispatch/up, tmux launch or PM transaction replay.

This exception permits retirement of per-string preview/launch/fresh CLI permutations and their per-attempt
captures, not of parameter rules or the named real-call witnesses. It deliberately abandons rejection-purity
observations for every removed permutation and unrelated live-launch/metadata/rollback observations on those
five mutated trees. Normal legal-selector, literal-argv, continuation, fresh identity and PM metadata/rollback
checks SHALL remain real; other groups and original mutations, including the prior two argv replacements,
SHALL remain unchanged. The retired calls SHALL not survive in a slow entry or become skips or passes.

Each of the five arms SHALL obtain healthy, original-mutated and byte-restored parameter outcomes on the same
disposable copy. The existing parent SHALL consume child status, required failure identities and both healthy
and restored results; a setup error, missing intended name or timeout MUST NOT satisfy a mutation.
A functioning pure judgement SHALL NOT substitute for evidence that worker and PM callers use it before
effects, that the launch renderers still reject bad inputs, or that actual shell argv matches committed
identity. No product predicate, launch authorization, timeout or observation window changes under this exception.

For this batch, source-attributed old inventories and already accepted unchanged-group evidence SHALL be
reused. One non-author verification on a frozen independent checkout SHALL supply the changed normal boundary,
the five original faults/restorations, targeted caller-bypass evidence and existing-parent failure propagation.
It SHALL NOT require another complete CORE, 61b or full suite merely to pay the prior routing-argv batch's
already completed acceptance again. Post-merge verification SHALL check byte identity and necessary short
integration only, unless an evidence premise changed. Old child, new direct, real-call and parent totals SHALL
remain separate; no fixed pass total, elapsed saving or whole-suite success follows from this replacement.

The selected-settings display exception SHALL retire or replace only obsolete presentation assertions
superseded by `panel#Project settings expose selected user operations rather than the complete configuration table`,
`panel#Selected settings editors preserve owning-command choices and writes` and
`panel#Settings groups follow user purposes and keep visible action state`. Its scope is the full-key/unknown-key
and automatic new-key display, fixture-marker removal restoring a row, schema-group/order and full-schema label
binding, raw-key-led prompts/confirmation and repetitive class/default badges, mandatory schema-kind/no-choice explanatory text for retained editors and its display-dependent waits, mandatory disk/inode setting rows,
the duplicate whole-map jump, running-process claims from model records and UI-only editors for excluded
enum/path keys. Their replacements SHALL observe selected operations, current-view row counts, two secondary
entries/return routes, user labels, retained editors opening with the original value editable and original validation/confirmation intact, and accurately named records, using the existing
settings/groups/wheel/choices/choices-schema/categories/policy fixtures and string checks.

Only that explicit old-to-new display inventory SHALL leave the pre-change assertion/count comparison.
Full CLI reads/group metadata, choices/validation, writer/CAS/actor/danger/cancel/conflict/failure, model/SID and
provenance, missing-versus-unreadable records, real errors, and keyboard/mouse/navigation/window behavior SHALL
retain coverage. No generic UI exemption, new prerequisite skip, fabricated old pass count or new policing
check is permitted. Old source inventory, actually executed replacement assertions and unchanged-coverage
evidence SHALL keep distinct provenance; replacing an obsolete display assertion does not prove the old
assertion executed.

For this selected-settings batch, the implementer SHALL provide static evidence only. A non-author SHALL run
the affected existing project-settings scenarios once on a frozen independent checkout; short/long rows, counts
and fill are observed in settings/wheel, not in the unrelated preference-overlay snapshot suite. The existing
`scn_flip` SHALL retain its category-write-route and policy-as-record-model product mutations plus its normal
policy finish; only product touchpoints required by the display change are adjusted. Its normal finish SHALL
supply the ordinary policy result, with no separate normal policy invocation in that batch. Schema-input
witnesses are not product mutations. Unchanged complete CLI coverage is cited with its original revision/scope,
not rerun or claimed as new. No new FAST/full/61b run, screenshot matrix or wait budget is required to accept
this narrow replacement; post-merge evidence uses same-verifier identity and necessary short integration unless
the evidence premise changed. All unrelated coverage obligations and prior exceptions above remain intact.

The perf help claim exception SHALL replace only the bounded measurement attempt for `team perf --host` in
§51's `help-surface.sh` `claims` group, keeping the original initialized calling-project fixture and its six
fingerprints: state, documents, configuration, worktrees/local branches, installed skills and meetings.
The check SHALL execute the real CLI from that project and SHALL substitute only the measurement target
in private source. Evidence of the handoff SHALL be one complete, test-owned record outside the calling
project containing the actual argument vector (exactly `--host`), the actual working directory (the scratch
calling project) and a distinguishable recorder exit status that the CLI returns. A missing, incomplete,
duplicate or mismatched record, an early return without handoff, a timeout, an unexpected status or a
changed fingerprint MUST NOT pass. The replacement SHALL count its one executed verdict, not claim the
old attempt ran or add an alternate execution or skip.

This check observes the handoff and the six faces for that one invocation, as required for the applicable
effect by `help-surface#Every behaviour a help page states is declared and probed`. It SHALL NOT run the
real performance program, invent readings, or claim that the real measurement's setup and execution are
covered by the calling-project observations. The existing independent real measurement remains unchanged
under `verification#The performance suite is separate, self-describing, and its numbers are reference-only`;
it does not establish the dropped observation about the real measurement's effect on the calling project.
`team smoke --select 0`, all other help claims and formal timeout settings SHALL remain unchanged.
One non-author verification SHALL record the normal sample and two faults below without an author repeat
or another run of the real measurement. The replaced attempt is source-attributed; no historical per-call
duration, fixed time saving or whole-suite result SHALL be inferred from the focused samples.

The late-record recipe exception SHALL cover only the post-merge checkout-line expectation in §48
and the printed chain, execution of that chain and simulated checkout-only printer checks in §50.
Their replacements SHALL observe actual guidance, including paths and deletion marks, the absence
of write recipes and preservation of existing work. Evidence for committed versus merely staged
records, unrelated staged work, the comparison basis and separate conflict reporting MUST remain;
fixture-prepared states are not execution of a suggested command. No other assertion, negative control
or prerequisite may be dropped. Report actual replacement results separately from the retired inventory.

The marker-reply supersession exception applies only to the following expectations inside §62 capture:
in `reply-capture.mjs`, the zero calls and earlier pending status after queued ordinary, tool, error,
length or message-level aborted continuations with non-aborted settlement, and the single call,
pending/saved pair and final-only body at number 1 for two marked stops in retry/before-settle continuation;
in `reply-capture-real.mjs`, zero stored replies for `queued`, `continued` and `retry`. These same cases
SHALL instead prove one save of the earlier complete reply, or one per entry for the two marked stops,
checking each body's own receipt number. Evidence SHALL map the old expectations from source to the
executed replacements, not count the old ones as passes. No case, unrelated assertion, whole-activity
abort, mixed-tool exclusion, negative control, prerequisite, section count or parent verdict is waived.
The existing capture entry's focused results suffice for this replacement, not as a complete run.

#### Scenario: The release export skips only unavailable internal checks

- **GIVEN** a clean product-only tree exported from committed HEAD by `bash docs/team/tools/publish-public.sh`, with the gate's required tools available
- **WHEN** `openspec validate --all --strict && TEAM_SMOKE_FAST=1 bash skills/teamsmith/tests/smoke.sh </dev/null` runs there
- **THEN** it exits 0 with no failing assertions, missing internal prerequisites are named on counted `SKIP（条件不满足）` lines, and all FAST-eligible product sections execute
- **AND** the section counts sum to the run totals and no skipped prerequisite is counted as a pass

#### Scenario: A public checkout still exercises the product checks and their negative controls

- **GIVEN** the same exported tree, then independent scratch copies with a missing product literal `skills/teamsmith/tests/skill-load.mjs` and with CJK prose injected into `skills/teamsmith/references/protocol.md`
- **WHEN** the first copy runs `bash skills/teamsmith/tests/section-select.sh --check` and the second runs the gate's English-prose check
- **THEN** both fail and name the damaged product path, despite their other internal prerequisites being skipped
- **AND** the unmodified export executes skill loading, reference scanning, installer tests, five-phase product-document contract checks and their sandbox negative controls, rather than skipping §18, §19 or §36 wholesale

#### Scenario: A sibling file's wrapper does not certify a planted product mutation

- **GIVEN** a product-only scratch tree (whose sibling fixture `smoke.sh` defines the same-named `tmux()` wrapper) with a bare `tmux kill-server` appended to a product file (`skills/teamsmith/tests/tmp-hygiene.sh`), a second copy of that tree whose lint has the same-directory rule restored, and a third copy where the same call is instead exempted through the lint's own frozen-hash exemption list
- **WHEN** §31's tmux-isolation lint runs in each tree (the internal-only exemption list attributed as a prerequisite skip in the first)
- **THEN** the first tree is red and names the planted file — a wrapper defined in another file is not evidence of isolation for that call — and the second and third trees are green, so the red judgment is demonstrably attached to §31's lint verdict and to the attribution rule itself rather than to an unrelated failure
- **AND** the unmodified product-only tree keeps the lint's green verdict, so the product check is not made red unconditionally

#### Scenario: The signal lint's frozen ledger is an internal prerequisite, not a product one

- **GIVEN** a product-only scratch tree whose P159 signal lint carries its frozen exemption ledger for `docs/team/reports/**`, a copy whose ledger also names an absent product file (`skills/teamsmith/scripts/p176-no-such-product-file.sh`), and a third copy whose per-entry attribution is relaxed so that any absent ledger entry is skipped
- **WHEN** §58's signal-discipline lint runs in each tree (the internal-only ledger attributed as a prerequisite skip in the first)
- **THEN** the first tree exits 0 with the ledger's absence printed as a counted `SKIP（条件不满足）` naming `docs/team/reports/**` while the lint's own verdict still executes, the second is red and names the missing product path, and the third is green — the skip is attributed to the internal surface, not to absence as such
- **AND** a name-selected signal call planted in a product file still makes the same check red in the product-only tree, so attributing the ledger as a prerequisite does not disarm the lint

#### Scenario: The internal checkout loses no existing coverage

- **GIVEN** pre-change and post-change independent internal checkouts with identical tools and FAST settings
- **WHEN** `TEAM_SMOKE_FAST=1 bash skills/teamsmith/tests/smoke.sh </dev/null` runs in each
- **THEN** every pre-existing assertion outside the three named route-page replacements, the identified reply-observer retired executions, the named routing-argv retired executions, the routing-parameter retired executions, the explicit selected-settings display inventory, the single perf help claim replacement, the late-record recipe replacements and the marker-reply supersession replacements is present in the post-change executed assertion inventory with its original verdict, each unaffected section's pass count is at least its baseline, and no new checkout-prerequisite skip appears
- **AND** this FAST run does not produce the route-page replacement evidence; that separate source-attributed baseline, retained non-FAST record/manual undeclared-usage receipt and explicit non-FAST `routes.sh pages` inventory are judged by the named scenario below, without relaxing any retained assertion or count obligation
- **AND** reply-observer replacement evidence comes from its focused absence sample and normal §62 run, with only the named duplicate executions retired and with parent/child counts kept separate
- **AND** evidence for the preceding routing-argv replacement batch comes from its short actual-shell samples and its already accepted final complete 61b integration run, with only that batch's named repeats retired; its first CORE's normal real callers remain exercised and no first-order speedup is inferred. A later routing-parameter batch supplies its newly affected evidence under the scenarios below and cites that accepted record for unchanged coverage, not a new complete 61b run
- **AND** the selected-settings batch excludes only its named obsolete display inventory, retains the required behavior through its mapped focused UI/flip evidence and unchanged-coverage sources, and does not pad replacement passes or require another FAST/full run as payment for that narrow exception
- **AND** the perf help claim exception excludes just the old bounded `perf` assertion from comparison; its replacement is judged by the three focused samples below, with neither another complete run nor a fabricated old pass
- **AND** for the late-record exception, only the named recipe observations leave the comparison; the affected sections supply focused evidence, not an assumed prior count or a claim of a new complete run
- **AND** a scratch mutation that replaces any retained internal assertion with a prerequisite skip still fails the inventory/count comparison, even if new assertions keep the aggregate pass total unchanged

#### Scenario: Partial internal trees and broken installs remain red

- **GIVEN** scratch internal trees with, respectively, `SCOPE.md` removed, one `opsx-apply.md` removed, one phase `SKILL.md` removed, or the archive directory removed while other internal surfaces remain
- **WHEN** their relevant smoke assertions and `section-select.sh --check` run
- **THEN** each damaged tree exits non-zero and names the missing path, not a product-checkout skip
- **AND** creating an empty internal directory in an otherwise product-only scratch checkout cannot turn its missing required files into successful assertions or absence-based skips

#### Scenario: A synthetic ledger does not change the subject's classification

- **GIVEN** a product-only checkout invoked with inherited `TEAM_ROOT`/`TEAM_MAIN_ROOT` pointing at an internal checkout
- **WHEN** its smoke gate runs and `team init` creates ledger and OpenSpec data in the gate's private fixture repository
- **THEN** the source checkout still gets the same prerequisite skips as without those inherited variables, while the fixture's ledger-dependent CLI assertions actually execute

#### Scenario: A real failure is not hidden by prerequisite skips

- **GIVEN** an exported scratch checkout with a failing product assertion and deliberately absent internal prerequisites
- **WHEN** the correctness gate runs
- **THEN** its summary carries both failure and skip counts, the failure names its assertion, and the gate exits non-zero

#### Scenario: Missing tooling is not attributed to the checkout shape

- **GIVEN** a product-only scratch checkout with `perl` unavailable
- **WHEN** its English-prose check runs
- **THEN** it retains the existing missing-perl failure and does not relabel it an internal-file prerequisite skip

#### Scenario: The public workflow remains a blocking correctness check

- **WHEN** `.github/workflows/gates.yml` is read and its correctness container command is run on an independent product-only checkout
- **THEN** the command is `openspec validate --all --strict && bash skills/teamsmith/tests/smoke.sh --floor --keep </dev/null --paths "$@"` with the changed paths as its own arguments, without FAST or correctness `continue-on-error`, and it succeeds when all applicable checks succeed
- **AND** a failing applicable product assertion makes that same command fail; performance remains a separate non-blocking conclusion
- **AND** a changed-path list naming a fixture meta-mutation's own sources adds that self-check, one naming only product routing sources adds §61 and not the matrix, and the same command with no resolvable base runs the full suite instead of a narrower selection

#### Scenario: Route-page replacement evidence does not manufacture the old pass total

- **GIVEN** pre-change source identities/counts for all three old parent controls, a retained non-FAST 51m
  record and one actual undeclared-usage receipt without test-source edits, followed by the candidate's explicit
  non-FAST `routes.sh pages` run and identical-setting normal real-walk inventories before/after extraction
- **WHEN** the delivery evidence is read
- **THEN** ④/⑬ are marked source-attributed and not rerun; each replacement has a successful named `替代④`,
  `替代⑪` or `替代⑬` result grounded in its intended-rule finding and no-finding normal/restored result;
  both damaged-renderer experiments retain rc=0/nonempty outputs and unmutated-tree normal renderers
- **AND** actual routes `✓/✗` totals and per-case outcomes retain their execution scope and provenance;
  smoke's one-pass section total, FAST output or nested log counts cannot substitute or pad them. Unchanged
  real-walk assertions/counts are retained; any changed sample total is explained only by this exact mapping,
  and the partial old baseline is not reported as three measured runs or an elapsed saving

#### Scenario: The named replacement cannot hide a lost CLI or renderer assertion

- **GIVEN** delivery evidence that substitutes hand-written files for a required damaged-renderer experiment,
  accepts only the special-literal diagnosis instead of the required multiset difference, omits a retained real
  CLI claim, counts FAST/smoke output as the sample evidence, or labels a retired nested walk as an executed pass
- **WHEN** that evidence is compared with the named replacement scope and executed assertion inventory
- **THEN** it fails the coverage comparison even if the reported total equals or exceeds the baseline;
  only the three specified route-page complete-walk replacements, the separately named reply-observer retirement, the routing-argv retirement, the routing-parameter retirement, the selected-settings display replacement inventory, the single perf help claim replacement, only the §48 and §50 checks named in the late-record recipe exception above and only the marker-reply supersession expectations named above are allowed

#### Scenario: Routing argv replacements detect the original resplitting errors

- **GIVEN** healthy private source copies and copies carrying the original `worker-literal-resplit` or
  `pm-literal-resplit` mutation, legal fixed model policy and PM continuation metadata
- **WHEN** their replacement samples form arguments through the product command renderer and real Bash
- **THEN** healthy samples exit 0 with one complete provider/model and the fixed literal extra values
  `two words`, `--mod*`, `{safe,words}`, `~/routing-note` and a literal backslash value;
  PM continuation delivers the single session value `fixture-literal-session`
- **AND** the original worker mutation exits 1 naming `worker-expansion-literal-argv:extra`, and the
  original PM mutation exits 1 naming both `pm-expansion-literal-argv:extra` and
  `pm-resume-literal-argv:builtin`; PM continuation actually uses the explicit resume-arguments path,
  not a fresh launch or a higher-priority session-id path that bypasses the mutation
- **AND** PM identity validation is real and succeeds on these legal premises; a renderer/setup failure,
  a tokenizer self-comparison or hand-authored argv cannot substitute for that red side

#### Scenario: Routing restoration observes the same mutated copy

- **GIVEN** each of the two changed arms has passed its short healthy check on its own disposable copy
- **WHEN** the original mutation fails that check, its changed script bytes are restored on that same copy,
  and the identical short check is run there again
- **THEN** both the restored script-byte comparison and the short behavioural check pass with exit 0,
  without substituting the original tree or running complete boundary/CORE for that restoration
- **AND** the other mutation arms retain their existing actual restoration obligations, without claiming
  that an unmutated-tree run proves every other copy's behaviour was restored

#### Scenario: Routing short outcomes reach the existing flip parent

- **GIVEN** a disposable run through the existing flip parent for the two changed arms
- **WHEN** a short child has an unexpected exit code, lacks its required intended-failure name, or fails its
  healthy/restored check
- **THEN** the parent emits the corresponding named `FAIL flip-...`, increments its own failure total and
  exits non-zero; timeout/setup errors are not accepted as the intended mutation red
- **AND** with original healthy/mutated/restored outcomes the same parent accepts both arms; a bounded
  parent-wiring sample is labelled as such, never as a complete matrix run

#### Scenario: Only the two routing boundary repeats and original-tree second CORE retire

- **WHEN** the preceding routing-argv batch's source-attributed old execution inventory and its accepted candidate's complete 61b log are compared
- **THEN** the old final unmutated-tree CORE and its success assertion are absent, the first normal CORE
  remains complete, the two resplit arms use their short samples, and the other 29 arms retain their
  original groups, assertions and verdicts except for the five routing-parameter replacements specified below
- **AND** the two replacements no longer execute the seven unrelated boundary subfixtures or their PM
  transaction tail, while the original normal real-call coverage remains in the first CORE; no retired
  full execution is moved to a slow/optional entry, counted as passed or relabelled as a prerequisite skip
- **AND** that completed batch's accepted log remains the evidence for these retirements; later routing-parameter
  changes obtain their affected evidence below and reuse unchanged facts, without supplying another complete 61b log

#### Scenario: Routing evidence reports actual scope instead of padding totals

- **WHEN** delivery and independent verification evidence for the preceding routing-argv replacement batch are read
- **THEN** old normal-tree, old boundary-child, new short-child and flip-parent inventories/counters remain
  separately attributed; only the removed final parent success and actually executed new parent checks
  explain that parent's count difference
- **AND** that routing-argv batch's final non-FAST complete 61b integration run supplies its first normal CORE
  and all retained mutation evidence; its already accepted record satisfies that batch's completed obligation.
  Later routing-parameter replacements supply only their affected evidence below and cite the accepted record
  for unchanged facts, without repeating complete 61b; short samples do not claim that complete run, full smoke,
  or faster normal §61
- **AND** historical costs and new elapsed readings remain references, not correctness thresholds or a
  claim that old retired seconds equal net savings
#### Scenario: Normal parameter rules do not replay every CLI permutation

- **GIVEN** a private legal routing fixture with fixed expected parameter outcomes
- **WHEN** normal boundary verification executes its shared parameter assertions and retained real callers
- **THEN** separate/equals/short/attached selectors, placeholder binding, tool scalar and argv-list roles,
  literal versus shell expansion, extra ownership and PM resume ownership are judged against independent expectations
- **AND** hard-coded and unbound identity, selectors consumed by tool data, unquoted model globs in both
  template/extra callers, and malformed PM continuation retain one named real-launch refusal per selected tag;
  the existing PM fresh hard-coded-provider template additionally exercises PM's separate preview entry.
  No rule multiplies all tags by preview/launch, and this arrangement is not a permanent invocation/pass quota
- **AND** the worker/PM argv-list witnesses use the existing unknown-before-model/resume inputs: standalone
  extra `--unknown harmless` is acceptable, but the surrounding template rejects unknown arity before a protected
  model or resume group with the intended role diagnostic; an earlier standalone missing-tool-value refusal
  cannot satisfy those witnesses
- **AND** each retained refusal requires the intended diagnostic, no new argv and unchanged observable project state
- **AND** removed per-string CLI attempts and their captures are absent, not counted as successful or skipped

#### Scenario: Five original parameter faults still fail shared assertions

- **GIVEN** five private copies with each original product mutation and unchanged test assertions
- **WHEN** the same direct parameter selection used by normal boundary verification runs on each copy
- **THEN** every child exits 1 with its required rule failures: extra model ownership; worker and PM hard-coded
  identity; worker positional/data identity and PM fresh/continued unbound identity; worker/PM tool-role and
  PM resume-role consumption; and worker/PM template plus shared-extra unquoted model-glob refusal, respectively
- **AND** no complete boundary, metadata matrix or launch transaction supplies that red; healthy and
  byte-restored executions on each same copy exit 0 with the original fixed expectations

#### Scenario: Correct helpers cannot hide a disconnected real caller

- **GIVEN** a private candidate whose direct parameter selection passes, and disposable copies bypassing
  only the relevant worker early-refusal boundary, worker final-renderer, PM real-up early-refusal boundary
  or PM final-renderer checks
- **WHEN** retained real-call refusal witnesses and direct product launch-renderer refusal witnesses run
- **THEN** a lost early refusal fails the diagnostic/purity observation even if a later check refuses,
  and a lost final-renderer refusal fails its own witness despite correct helpers
- **AND** with a stopped PM and legal policy, the real-up sample bypasses both identity checks before prompt
  creation together, retaining real
  guard functions and the final renderer, and observes prompt/diagnostic changes with the existing bad custom
  template through real up; it does not add a second direct-start experiment
- **AND** removing one redundant check while another preserves the same early refusal is not falsely
  required to fail; the observation concerns the effective caller boundary, not textual call presence
- **AND** caller wiring is not certified by a replacement helper, a success stub or self-comparison of product tokens

#### Scenario: Actual wrong-model and lost-binding observations remain grounded

- **GIVEN** the normal private recording CLI and cwd decoy `--model=wrong:low`
- **WHEN** retained legal worker/PM template and builtin launches and PM explicit continuation execute
- **THEN** real Bash argv preserves quoted spaces, wildcard/brace/tilde/backslash data, unique selected
  provider/model and worker SID or PM explicit continuation value; assignment/PM records agree with delivered identity
- **AND** continued/fresh controls, trusted/untrusted PM metadata and publication-failure rollback remain
  actual interface/state/process checks, not direct parameter-return assertions

#### Scenario: Parameter failures reach the real parent verdict

- **GIVEN** the existing flip parent's actual result-consumption path for these five arms
- **WHEN** a child unexpectedly exits 0, times out, has a setup error or lacks a required rule failure,
  or its healthy/restored result fails
- **THEN** the parent emits a named failure, increases its own failure count and exits non-zero
- **AND** restoring the real outcomes restores parent success; a bounded parent sample proves only this
  consumption path, not execution of the complete mutation matrix

#### Scenario: Only this batch's repeated executions and incidental observations retire

- **WHEN** source-attributed old and candidate execution inventories are reconciled with focused verification
- **THEN** normal boundary replaces the old potential 562 negative CLI attempts, conditional on writer
  acceptance, with the design's named real witnesses and shared direct assertions; each of the five arms has
  no complete boundary call, while other arms/groups and normal legal/transaction checks remain
- **AND** retirement of per-attempt captures and unrelated observations on the five mutant trees is explicit,
  not described as equivalent preservation of every old assertion or as a fixed number of seconds saved
- **AND** author static evidence, non-author executed results and post-merge byte checks are distinguished;
  focused evidence cannot be presented as a complete normal suite, complete 61b or measured §61 speedup

#### Scenario: The perf help claim observes a handoff, not a measurement

- **GIVEN** the existing initialized scratch calling project and a private entry source with its measurement target replaced by a short recorder
- **WHEN** the focused help claim invokes `team perf --host` from that project
- **THEN** one receipt records exactly one argument, `--host`, the actual scratch project's working directory and the recorder's expected nonzero status, which the CLI returns
- **AND** the six fingerprints are unchanged, the help claim passes by naming the handoff and unchanged project, and no measurement is run or printed

#### Scenario: The perf help claim rejects a success that never hands off

- **GIVEN** a disposable copy of the same entry source whose `perf` route returns 0 before invoking the target without changing the calling project
- **WHEN** the same focused help claim runs
- **THEN** the help fixture exits nonzero and names the missing `perf` handoff; unchanged project fingerprints and CLI exit 0 do not make it pass

#### Scenario: The perf help claim rejects a handoff that changes the calling project

- **GIVEN** another disposable copy whose `perf` route writes a state file in the scratch calling project before invoking the same recorder
- **WHEN** the same focused help claim runs
- **THEN** the receipt and CLI status still establish a valid handoff, but the help fixture exits nonzero and names the calling project's changed state face

### Requirement: The gate lock's holder record names its kind, its owner, its elapsed time and its bound

The record a waiter reads while an acceptance lock is held SHALL identify the resource (repository or suite)
and the run that holds it instead of naming the suite alone. The lock's holder record and one record per live run
(a top-level run and every nested run registered on it) SHALL carry the same fields: the run kind
(`top` or `nested`), the seat and the worktree the run
belongs to, the run's start time, its expected duration and its bound (the sum of the section table's measured
band and of its per-section budgets over the sections the run will execute), the number of sections counted, and
whether the run took the lock or opted out of it. A nested run's record SHALL additionally name its ancestor.
The seat and the worktree SHALL be derived from the runtime directory by the same rule that resolves the sender
of `team notify`, never from a tmux window name; when the runtime directory cannot be resolved the record SHALL
say so instead of guessing. Only the process that actually holds the lock SHALL write and remove the lock's
holder record: a run that merely inherited the wrapped marker MUST NOT overwrite it and MUST NOT remove it, so a
waiter never reads a process that does not hold the lock and never reads `holder unknown` while the real holder
is alive. A waiter SHALL print this record when it starts queueing and again when it hits its cap, and SHALL
derive `elapsed` from the recorded start time. Records whose process is gone SHALL be reported as stale and
ignored; the gate MUST NOT remove records it did not write. A run registration can supply activity but cannot
confer ownership of this or another resource. Repository holder records SHALL NOT be written at suite lock paths,
and a repository's lock and records SHALL NOT be discovered by scanning other repositories.

A repository gate MUST identify the file it actually locked. Before launching another command, a live prior holder
with a different recorded file identity MUST prevent entry and MUST NOT be overwritten. A review whose original
lock is gone or replaced before its final evidence check MUST NOT pass. The detected overlap risk MUST name the
resource and observed identities without claiming that two different files still provide mutual exclusion.

#### Scenario: A nested run holding the lock is named as nested, with its seat and its elapsed time

- **GIVEN** a scene where the shared lock is held and a nested run is registered inside the holder, with its own
  seat, worktree, start time and expected bound
- **WHEN** a second gate run queues and prints the holder
- **THEN** its line names the run as `nested`, names the seat and the worktree, prints how long that run has been
  going and its expected bound, and never prints `holder unknown`
- **AND** removing the nested registration makes the same line lose the `nested` fields and the assertion fails
  naming the missing field, and restoring it makes the line complete again

#### Scenario: A nested run does not overwrite or delete the real holder's record

- **GIVEN** a fixture that holds the lock and writes its own holder record, and a run that starts inside it with
  the wrapped marker in its environment
- **WHEN** that inner run finishes while the fixture is still holding the lock
- **THEN** the holder record still names the fixture, and it is still present after the inner run exits

#### Scenario: Replacing a live project's lock does not produce valid review evidence

- **GIVEN** a review has entered its gate, and a second review uses the same repository from another worktree
- **WHEN** the project lock is replaced and the second review actually attempts to enter while the first live holder
  still records its original file identity
- **THEN** the second gate does not enter and reports the live holder and mismatch; its command marker is absent
- **AND** the original review cannot pass after observing the replacement, even if its gate exits zero

### Requirement: A nested run does not queue on the machine lock, and its work stays inside the section that spawned it

The machine lock SHALL serialize independent lock-taking suite runs that use the same published path and
companion; merely running an ordinary review SHALL NOT acquire it. The default suite path, explicit private
paths, old published-path compatibility and lock order remain as defined for the machine lock. A run nested
under a live holder of the **same machine lock** SHALL NOT queue on it. Proof SHALL bind the requested
resource and actual held object to a live ancestor with matching start time, not a bare environment marker or
a nested or opted-out registration. Queueing on the same lock would wait on its own ancestor. It SHALL instead register itself in the
lock's run records with its kind, its owner, its start, its expected duration, its bound and its ancestor, so a
waiter can attribute what it is waiting for. A run that cannot prove a live holder of that lock MUST NOT borrow it. If it can prove that its process tree
already holds another acceptance lock, it MUST try the missing resource without waiting and report a busy
resource before executing a section; otherwise it waits as a top-level run. A nested
run SHALL be bounded by the section that spawned it: its own section guard SHALL be armed with a deadline taken
from the ancestor's currently armed section (the holder record publishes the section guard's heartbeat, and the
nested run reads the ancestor's armed budget from it), falling back to its own table budget when that heartbeat
is unavailable. When the deadline passes, the nested run's own watchdog SHALL name the section and the bound,
stop the run and leave its scene — it MUST NOT keep occupying anything silently — and its registration SHALL be
gone afterwards. A fixture that leaves a registered nested run alive after its spawning section has closed SHALL
be reported in one visible line naming that run, and only pids the fixture registered may be signalled. The
residual window in which two seats' nested runs could overlap is the explicit opt-out (`TEAM_SMOKE_NO_LOCK=1`,
no `flock`, or the fast mode, which runs no real-process section); the record SHALL mark that window, and the
documented discipline SHALL state it, so it is observable rather than assumed away. Without `/proc` the
ancestry cannot be proved and a run without proof SHALL NOT claim that it reused an ancestor's lock; the old
top-level fallback remains outside the nested no-wait guarantee.

#### Scenario: A nested run skips the queue and registers itself

- **GIVEN** a top-level run that holds the lock, and a second run started inside its process tree
- **WHEN** the inner run reaches the lock block
- **THEN** it does not queue, it prints and records that it is nested with its ancestor, and a third run arriving
  meanwhile still queues on the lock and names the holder

#### Scenario: A run that cannot prove its ancestor queues like a top-level run

- **GIVEN** a run whose environment carries the wrapped marker but whose process ancestry contains no live
  recorded holder of either acceptance resource
- **WHEN** it reaches the lock block
- **THEN** it queues on the lock and is recorded as `top`, so clearing the marker cannot be used to skip the queue

#### Scenario: A nested run past its bound is named and stopped instead of occupying silently

- **GIVEN** a nested run armed with a short deadline derived from the section that spawned it, and a fixture
  section that never returns
- **WHEN** the deadline passes
- **THEN** one line names the section and the bound, the run is stopped at the suite's own safe point, its scene
  is kept, its registration is gone, and the lock it may have taken is free again
- **AND** removing the deadline leaves the run occupying silently and the same assertions fail

#### Scenario: A nested run that outlives its section is reported, not hidden

- **GIVEN** a fixture that starts a registered nested run in the background and closes its section before that
  run ends
- **WHEN** the section closes
- **THEN** the gate prints one visible line naming the surviving nested run, and only the pids the fixture
  registered are signalled

### Requirement: The gate's lock is identified, and losing it stops the run loudly

The run SHALL be able to recognise the lock it holds, and it SHALL notice when the file at that path is no longer
that lock. The mutex is the **machine lock**: a companion derived from the published lock path — the
same directory, a leading dot, the published base name plus `.machine`, so the default published
`…/teamsmith-smoke.lock` gives `…/.teamsmith-smoke.lock.machine` — which puts the mutex out of reach of a cleanup
written against the published family. The claim SHALL take the published path first and the companion second, in that order and in every
implementation, so that a writer predating this rule, which takes only the published path, still serialises with
the run and the run with it. The claim SHALL record the identity of the file it holds — the `dev:ino` of the
descriptor it locked when it can read it from the process that holds it, and otherwise the identity of the path it
resolved, saying which of the two it used — SHALL refresh the companion's modification time, and MUST NOT remove or
rename a lock file it holds: a waiter blocked on an inode that is unlinked goes on to "acquire" a lock nobody else
can see, which is the failure this requirement exists to prevent. Lock files therefore persist, and the
compatibility claim on the published path is re-established by the next claim rather than cleaned up.

While it runs, the run SHALL verify the two premises it stands on — its working root is alive, and the companion is
still the file at its path — on the same bounded cadence and through the same one-named-line-and-stop path the
fixture-root sentinel already uses. When the companion is gone it SHALL say the lock is gone; when the path holds a
different file it SHALL say the lock was replaced and name both identities. Either way it SHALL write the evidence
outside the working root (the moment, the expected and the observed identity, the last section reached, and the
observed holders of the lock paths), keep the scene, and stop the run at a safe point with the documented "the gate
stopped itself" status — the run MUST NOT go on to print a judgement on the code, and a lost lock MUST NOT be
reported as a pass. Losing the published path costs only the pre-change compatibility: it SHALL be named and
recorded without stopping the run, because the mutex is the companion.

Before it starts work, a run that acquired the lock SHALL check the live top-level registrations for that lock: a
live run recording a different identity for the same companion means mutual exclusion is already broken, and the
acquiring run SHALL name that run and both identities and MUST NOT run its suite. A waiter SHALL re-resolve the path
while it queues and SHALL print, with both identities, when the file it is waiting on is unlinked or replaced,
before it continues to wait; the holder record it prints is read from the companion's registrations, and a record
left by a pre-change writer — which names neither kind, seat, bound nor identity — SHALL be printed with the fields
it does carry, marked as an older version's, and `?` for what it does not. Every machine-level lock the suite takes
SHALL be claimed and watched this way, the performance suite's own lock included. None of this SHALL add a verdict
token or an exit status: the stop uses the status the queue and the fixture-root sentinel already use, and a review
whose gate run loses its lock SHALL record that the gate did not complete and MUST NOT report `PASS`.

#### Scenario: A deleted lock stops its holder loudly, and the shadow keeps it running

- **GIVEN** a run holding the companion lock with a fixture section that stays alive long enough to be observed
- **WHEN** the companion file is unlinked from outside the run
- **THEN** within the guard's bounded cadence the run prints one line naming the lock and saying it is gone, writes
  the evidence outside its working root carrying the expected and the observed identity, stops at a safe point with
  the "the gate stopped itself" status, and prints no line judging the code
- **AND** with the fixture-mode shadow that disables the guard the same run keeps going and prints no such line, so
  the assertions fail — restoring the guard makes them pass, which is what makes them evidence rather than a claim

#### Scenario: A replacement is caught as a replacement, with both identities

- **GIVEN** the same scene, and a lock file recreated at the companion's path — both by unlinking and recreating,
  and by renaming a fresh file over it
- **WHEN** the run's guard observes the path
- **THEN** the run names the lock as replaced, prints the identity it holds and the identity now at the path, and
  stops exactly as in the deletion case, distinguishable from it in the printed line and in the evidence
- **AND** the shadow without the guard keeps the run going, so the replacement assertion has a red side too

#### Scenario: A clean run claims no broken lock, and never unlinks the lock it holds

- **GIVEN** two runs in sequence on a private lock, with the second starting after the first has exited
- **WHEN** both finish normally
- **THEN** neither prints a lock-identity line, both carry their normal result line and exit status, the companion's
  file is the same file before and after each run (no holder removed or renamed the lock it held), and the
  published path still exists for a pre-change writer to take

#### Scenario: A second run refuses to start while a live run records a different identity

- **GIVEN** a run holding the companion whose registration records identity A, and the companion at that path
  replaced so the path now holds identity B
- **WHEN** a second run acquires the lock at the path
- **THEN** it names the live run, its seat and worktree, and both identities, states that mutual exclusion is
  broken, and does not run its suite — the "the gate stopped itself" status with no result line
- **AND** with the fixture-mode shadow that skips the registration check the second run runs its suite, so the
  refusal is the check's doing and not a coincidence

#### Scenario: A waiter whose lock path changes says so instead of waiting on a dead inode

- **GIVEN** a second run queued on a companion held by a first run
- **WHEN** the companion at that path is unlinked and replaced while the second run waits
- **THEN** the waiter prints both identities and that the file it was waiting on changed, then re-resolves and
  continues under the same bounded cap, and a record left only by a pre-change writer is printed as an older
  version's with `?` for the fields it does not carry rather than `holder unknown`

#### Scenario: A review whose gate loses its lock does not pass

- **GIVEN** `team review` running its gates while the companion it holds is removed from outside
- **WHEN** the run ends
- **THEN** its record states that the gate did not complete, naming the lost lock, the verdict is not `PASS`, and
  the queue accounting keys and the closed verdict token set are unchanged

### Requirement: One resolution decides every temp path, and it says how it decided

The order that decides the temp root SHALL be implemented once, in the product library
(`skills/teamsmith/scripts/lib/common.sh`), and every surface that needs the root SHALL call it: the fixtures'
creator, the gate's own work root and its incident diagnostics, the cleaner's base, the dispatch floor's judged path
and that path's label and remedy line, `team doctor`'s headroom row, the console's data read, and every per-run
template that lands directly under the root. The order SHALL be: `TMPDIR` when the invoking process sets it to a
non-empty value, else `TEAM_TMP_ROOT` when the project's contract sets one, else the platform's persistent default —
`/var/tmp/teamsmith-<ns>` where `/var/tmp` is a writable directory, `/tmp` otherwise — and no second implementation
of that order MAY exist. The platform default SHALL be a directory on a filesystem that survives the run's memory
pressure: on the maintainer host `/tmp` is a 15 GB memory-backed filesystem (78 % full: 3.3 GB and the inode table
itself were what ran out during the incident behind the `test-tmp-hygiene` change) while `/var/tmp` sits on the disk
with 228 GB free, so a fixture writing under `/tmp` spends the same pool the OOM killer reads. A surface that prints
the root SHALL print its source, and a read-only surface that meets a not-yet-created default SHALL judge the
nearest existing ancestor, name it, and create nothing; the creator and the dispatch floor, which write, SHALL
refuse by name instead (why: `skills/teamsmith/references/troubleshooting.md`, and the `test-tmp-hygiene` change's
`design.md` for the measured incident).

#### Scenario: Every surface reports the same base and the same source

- **GIVEN** one contract and environment, and a run that creates a root
- **WHEN** the creator, the cleaner's `--status`, the gate's start line and `team doctor` each report the root
- **THEN** all four name the same path and the same source, and the run ledger, pid file, queue marker,
  section-filter copy and incident diagnostics all lie directly under that path

#### Scenario: A surface that composed its own base is caught by the disagreement

- **GIVEN** the fixture-mode shadow in which one of those surfaces derives `${TMPDIR:-/tmp}` itself while the
  resolver answers the disk-backed default
- **WHEN** the check compares the reported bases
- **THEN** it fails naming both paths and the surface that disagreed, and with the shadow reverted it passes — so the
  check judges agreement between surfaces, not a hardcoded path

#### Scenario: A not-yet-created default is judged through its ancestor and never created by a read

- **GIVEN** a resolved default root that does not exist yet
- **WHEN** `team doctor`, `--status` and the console's data read report it
- **THEN** each names the resolved path, says the directory does not exist yet and which existing ancestor's
  filesystem was judged, invents no figure, creates nothing, and no dispatch is refused for it

### Requirement: The correctness gate judges correctness only, and a duration is a reading

The project's correctness gate — `openspec validate --all --strict && bash skills/teamsmith/tests/smoke.sh`, the
pair configured in `TEAM_GATES` and run by `team review` — SHALL contain no wall-clock or CPU-share performance
red line. No assertion in it may fail because a correct operation took longer than a threshold, and no fixture it
runs (transitively) may make such a judgment; slower-but-correct behaviour MUST stay green. The gate's sources
SHALL carry a pure-logic guard that fails when a duration comparison against a threshold reappears in the gate's
sources, when the gate names a measuring fixture, or when a reading script gains a judging exit code (`2`/`4`). Acceptance queue scope and nesting are specified under `verification#The hard timeout covers the gate run, not the queue`;
the queue and run accounting remains separate. The gate keeps the time-independent knob-integrity check of
`panel#Frame assembly is asynchronous, cached and never blocks input`.

A fixture that waits for a real process to reach a state SHALL treat its wait horizon as a **failure detector,
never as a judgment**: when the horizon runs out, the verdict MUST be attributed from evidence collected at that
moment — whether the scene is still changing — and an exhausted wait is a **failure** that names the wait and the
state it waited for. There is no load premise and no machine-attributed `SKIP` exit: a busy machine cannot turn a
red into a skip, so a skip cannot hide a regression, and a scene whose wait runs out is never reported as a pass.
While the scene is still changing the fixture SHALL be allowed to extend its polling beyond the base horizon (a
bounded factor) so a merely slow machine is still judged. A knob that paces or injects a wait is honoured only
under the fixture switch, and the injected values are printed as ignored; the numbers behind a horizon are
recorded as documentation next to the fixture. Nothing here adds a wall-clock or CPU-share red line: no assertion
may fail because a correct operation was slow.

A section's per-section hang cap (`verification#Every gate section accounts for itself, and a section that stops
making progress is named`) is a **liveness detector, not a performance judgment**, and the promise above holds
inside it: the cap is
one constant with a stated default, it trips on the absence of progress rather than on elapsed time, a section
that finishes inside its cap MUST stay green however slow the machine is, and the only thing its clock can decide
is that the section stopped making progress — a trip names the section and is always a red, never a skip and
never a silent pass. The timing record the gate writes is not a verdict: no other assertion in the gate may
compare a measured duration to a threshold, and the pure-logic guard SHALL keep that true (a duration comparison
reappearing in the gate's sources, beside the markers above, turns it red).
#### Scenario: A duration judgment cannot come back unnoticed

- **GIVEN** the correctness gate's sources and a scratch copy of the tree whose `smoke.sh` gains a wall-clock
  comparison (`[ "$elapsed" -gt 5 ] && bad …`), then a second copy whose section body names
  `skills/teamsmith/tests/perf.sh`
- **WHEN** `bash skills/teamsmith/tests/gate-guard.sh` runs in the clean tree and in each copy
- **THEN** the clean tree is green, and each copy is red naming the file it found the marker in — restoring the
  file makes that copy green again

#### Scenario: A reading script cannot gain a judging exit code

- **GIVEN** the clean tree and a scratch copy of `skills/teamsmith/tests/perf.sh` that exits `2` when a reading
  comes out high
- **WHEN** `bash skills/teamsmith/tests/gate-guard.sh` runs in each
- **THEN** the clean tree is green and the copy is red naming the judging exit code — the reference readings
  cannot turn into a failure

#### Scenario: A correct operation that takes longer is recorded, not judged

- **GIVEN** a scratch copy of the tree whose §0c body gains `sleep 25` before its existing assertions (a non-zero
  cost that is still a correct operation), the section running under the constant default hang cap
- **WHEN** `TEAM_SMOKE_FAST=1 bash skills/teamsmith/tests/smoke.sh --select 0c` runs there
- **THEN** it exits 0 with no failing assertion, the section's closing line records the elapsed time as a
  reference reading, and no timeout line appears

#### Scenario: The fixture knobs are ignored outside the fixture switch

- **GIVEN** `TEAM_SMOKE_SECTION_HANG_CAP` (and the other section-guard knobs) set with the fixture switch **off**
- **WHEN** `TEAM_SMOKE_FAST=1 bash skills/teamsmith/tests/smoke.sh --select 0e` runs
- **THEN** every injected knob has an ignore line printed, the section runs under the constant default cap, and
  the run's accounting shows the default source rather than the injected value

### Requirement: The performance suite is separate, self-describing, and its numbers are reference-only

`bash skills/teamsmith/tests/perf.sh` (fronted by `team perf`) SHALL **measure and print reference readings** —
the interactive first frame (median of three independent spawns), the uncached frame assembly line (median of five
fixture-repo runs) and the steady-state pane CPU (median of a three-way split of one sampling window) — and it
SHALL NOT judge them: no threshold, no load premise, no `SKIP` conclusion, and no exit status that a measured
number can move. It SHALL print an **environment self-description** before its readings: whether it runs on the
host or in the pinned image (a host run is labelled "not the reference environment"), the visible logical cores,
the CPU quota when one is set, the load average, the JS runtime and tmux versions, and the revision under test.
Each reading line SHALL carry the numbers it rests on.

Its exit status SHALL carry only setup outcomes: **0** the readings were printed, **3** a setup failure (a
required tool or the panel bundle is missing, or a `--in-container` run cannot prove it runs in the pinned image)
or the performance lock could not be taken. There is no `2` and no `4`: a slow reading, a busy machine or a missing
engine never turns the suite red and never blocks anything. It SHALL be runnable on the host and inside the pinned
`ci/Containerfile` image (`team perf --container`, or the equivalent documented container invocation), and it SHALL
take its own lock (`TEAM_PERF_LOCK`) so two readings do not overlap, printing one line when exclusivity was broken
rather than changing the exit status. It MUST NOT take the correctness gate's lock and MUST NOT be invoked by the
correctness gate or by `team review`: a performance reading never changes a review verdict.

#### Scenario: A slow reading is printed, not failed

- **GIVEN** `TEAM_PERF_LOADAVG` and `TEAM_PERF_CORES` injected to describe a machine that would once have been
  judged over the premise (`TEAM_PANEL_CPU_LOADAVG` / `TEAM_PANEL_CPU_CORES` are stripped, as retired knobs)
- **WHEN** `bash skills/teamsmith/tests/perf.sh --host` runs
- **THEN** it exits 0, every reading line carries its measured number, and the environment block names the injected
  load and core count — no `SKIP`, no red verdict and no `2`/`4` exit

#### Scenario: The environment self-description is printed with the readings

- **WHEN** the suite runs, on the host and (once) in the pinned image
- **THEN** the output names the environment (host/container or the explicit "not the reference environment" label),
  the visible cores, the CPU quota or its absence, the load average, the runtime and tmux versions, and the
  revision, and each reading line carries its measured numbers

#### Scenario: The suite is not part of a review

- **GIVEN** a checkout whose performance readings would be far above the reference numbers
- **WHEN** `team review <ID> --dir <checkout>` runs the gates
- **THEN** the verdict comes from the correctness gate alone, and `docs/team/reviews/<ID>.md` contains no
  performance reading

#### Scenario: Two performance runs serialize instead of measuring each other

- **GIVEN** one performance run holding `TEAM_PERF_LOCK`
- **WHEN** a second `bash skills/teamsmith/tests/perf.sh` starts with `flock` available
- **THEN** it prints the holder and queues (bounded by a wait cap) instead of measuring concurrently, and the
  correctness gate's lock was never taken by either run

### Requirement: Every gate section accounts for itself, and a section that stops making progress is named

A run of `skills/teamsmith/tests/smoke.sh` SHALL account for itself section by section. Before a section's body
runs, the run SHALL print one start line carrying, in this order, the token `#<N>` with the run's monotone section
number (the first section is `#1`, one number per section, no gaps), the section's id as the sources spell it, and
an ISO-8601 start timestamp (for example `== #7 4c · 看板重复 ID（M48）… == 2026-09-22T12:34:56+00:00`). When a
section finishes, the run SHALL print a closing line carrying the same `#<N>`, its elapsed time in seconds
tokenised as a reference reading (`· 参考 用时 <n>s`) rather than a verdict, and the section's pass/fail/skip
counts; it SHALL also append the section to a machine-readable timing record (a header line and one row per
started section: number, id, ISO-8601 start, elapsed seconds, progress ticks) in the run's temp root.

Every section SHALL run under a **hang cap**, and the run SHALL stop at the first section that stops making
progress under it. The cap is **one constant** with a stated default (1800 s) — a liveness bound, not a budget
derived from a measured band, because time decides nothing in the gate (`verification#The correctness gate judges
correctness only`) — and it trips when a section's progress ticks have not moved for the cap, not when a
section's elapsed time passes it. The run SHALL self-report while it runs, so that a run an outer clock kills is
still attributable: while a section is in progress, one bounded progress line SHALL be printed every
`SMOKE_PROGRESS_INTERVAL` seconds (default 60) carrying that section's `#<N>`, its id, how long it has been
running, the cap and the slowest sections so far. The progress report MUST NOT stop a run or turn a section red —
the hang cap is the only clock that can — and the outer timeouts (`TEAM_REVIEW_TIMEOUT`, the CI job's) remain the
outermost backstops.

When a section stops making progress under its cap the run MUST stop and report it as a **red that names the
section**: the line SHALL carry `#<N>`, the section's id, its cap, the stalled time and its elapsed time, the run
SHALL write the section's scene (below), and the run SHALL exit non-zero with status 2. No later section may run,
no result line may be printed, and the trip MUST NOT be reported as a skip, as a pass, or as a run that continued —
a trip is never an attribution that turns the machine into a green.

The watchdog that enforces the cap SHALL be a child that is not in the suite's job table (a bare `wait` in the
suite MUST return without waiting for it), SHALL be reclaimed when the run ends normally, SHALL poll with a
bounded interval, and MUST NOT signal a process group: it stops the stuck section's descendants and the suite
itself, escalating `TERM` to `KILL`, so that a caller that shares the suite's process group (`team review`, the CI
step, the session that started the gate) is never signalled. The suite SHALL also check the trip at its own safe
points (a section boundary and every assertion), so that a section whose child was killed cannot quietly continue.
The fixture knobs (`TEAM_SMOKE_STUCK_SECTION`, `TEAM_SMOKE_SECTION_HANG_CAP`, `TEAM_SMOKE_PROGRESS_INTERVAL`,
`TEAM_SMOKE_GUARD_POLL`) SHALL be honoured only under the fixture switch (`TEAM_SMOKE_FIXTURE=1`) and SHALL be
printed as ignored otherwise (naming the injected value and the `override=[]` that took effect), so an inherited
environment cannot weaken the bound.

The scene SHALL be written **before** the stop signals and SHALL outlive the run: it SHALL be a dot-prefixed
directory under the **resolved temp root** — the one `scripts/lib/common.sh`'s `team_tmp_root` answers (`TMPDIR`
first, then `TEAM_TMP_ROOT`, then the on-disk default) — and outside the run's own temp root, so the suite's
normal cleanup (and its failure path, which deletes the temp root) cannot take it. Getting it out of a container
is the collection step's contract, not the suite's: the CI names the scene as one of its families to
`ci/collect-scene.sh`, which stages it out of the stopped container and fails the step when no family arrived
(the step's prefix table and staging path own the mechanics, so a change to the temp root or to the collector
does not need a second copy of that rule here). It SHALL hold, bounded in lines and bytes: the section's
number, id, cap and elapsed time; the last progress reading; the suite's descendant process tree and a bounded
process-table snapshot; the tail of every fixture log the run wrote under its temp root during that section; the
last lines of every pane on the run's private tmux server when one exists; and the partial timing record. A normal
run SHALL NOT create it.

#### Scenario: A section that never returns is named, stops the run, and leaves a scene

- **GIVEN** a nested `TEAM_SMOKE_FAST=1 bash skills/teamsmith/tests/smoke.sh </dev/null` whose fixture switch is on,
  whose stuck-section knob names an early section, and whose hang-cap override is a few seconds
- **WHEN** that run executes the named section, which does not return
- **THEN** the run exits 2, its output carries one line naming that section's `#<N>`, its id, its cap and its
  elapsed time, no result line and no later section appear, and the line is within the last lines of the output
  (the tail `team review` records)
- **AND** a timeout line is not accompanied by any `SKIP` attribution for that section, and the run's exit status
  is not 0

#### Scenario: The scene survives the run and carries the section's evidence

- **GIVEN** the timed-out run of the previous scenario, whose stuck command is a sleeping process that ignores
  `TERM`
- **WHEN** the run has ended and its temp root is gone (the default, no `--keep`)
- **THEN** the scene directory still exists under the resolved temp root, its summary names the section and the
  cap, and its process evidence names the stuck command (the watchdog's `KILL` escalation is recorded)
- **AND** the scene carries the last progress reading and the tail of the fixture log the section had written, so
  the incident can be read without a rerun

#### Scenario: A normal run is unaffected, and every section is accounted for

- **GIVEN** a clean tree and `TEAM_SMOKE_FAST=1 bash skills/teamsmith/tests/smoke.sh </dev/null` (no fixture knob)
- **WHEN** it runs
- **THEN** it exits 0, no trip line and no scene directory appear, each section printed exactly one start line
  with a strictly increasing `#<N>` and one closing line with its elapsed time and counts, and the timing record
  has exactly one row per section that started

#### Scenario: The cap is a constant, and a knob cannot weaken it outside the fixture switch

- **GIVEN** `TEAM_SMOKE_STUCK_SECTION=0c TEAM_SMOKE_SECTION_HANG_CAP=3` set with the fixture switch **off**, then
  the same pair with `TEAM_SMOKE_FIXTURE=1`
- **WHEN** `TEAM_SMOKE_FAST=1 bash skills/teamsmith/tests/smoke.sh --select 0e` runs in each setting
- **THEN** the first run prints the ignore line for each injected knob and reports `stuck-cap=1800
  source=default`, while the second reports `stuck-cap=3 source=fixture` for the named section and
  `other-cap=1800 source=default` for another one — there is no committed budget table to weaken

#### Scenario: A run that an outer clock kills can still say where it was

- **GIVEN** the fixture switch on, a small progress interval, and a section that runs longer than that interval
- **WHEN** the run is in that section
- **THEN** progress lines carry the section's `#<N>`, its id, its running elapsed time, its cap and the slowest
  sections so far, and none of them stops the run or turns anything red — the cap remains the only clock that can
- **AND** a section that finishes inside the interval prints no progress line for itself

### Requirement: Marker reply evidence exercises product capture and real Pi boundaries

Marker-capture verification SHALL use the product parser and existing real writer for syntax, complete content/offset equality, raw-body fidelity, source identity and writer outcomes. A copied regex, fake receipt or document-presence check MUST NOT stand in for those behaviours. The existing reply guide judgement SHALL be replaced to exercise marked default replies and manual/backfill compatibility through the same reply gate entry; this change MUST NOT add an independent process/health guard. Existing UI/pty, paging, atomic visibility, receipt and read-only coverage SHALL remain effective. Any new test drivers and fault scaffolding MUST live in tests, not product conditionals.

A private real Pi with a controlled loopback model SHALL independently demonstrate end/binding/settled ordering, final transcript/print/history replacement, actual loading/reload and duplicate copies, a queued continuation, terminal-state cleanup and interrupted prefixes. Raw pty matching MUST use the marker actually emitted by each case with a positive selector control; sampled frames MAY supplement but MUST NOT replace raw evidence or claim no flash from a negative sample. No fixed flash deadline or real-model compliance claim SHALL be inferred. Fake-host tests MAY exercise state transitions/fault permutations but MUST NOT be presented as real rendering, persistence or provider-history proof. Neither planning nor automated evidence authorizes live-team init/reload/restart/testing.

The evidence SHALL include real busy and unconfirmed writer paths; crash/fault boundaries at staging, Pi append, binding, eligibility, attempting, spawn, writer commit/receipt and outcome recording; duplicate events and copies; same-body distinct sources; saved sources outside the newest page; uncertain outcomes with no automatic reattempt; session/branch/fork switching; foreign cwd plus inherited root/config/state; disk-versus-loaded diagnostics; and private project snapshots showing no publication-created BOARD/inbox/outbox/pending/wake effects. Review SHALL remain by a different agent than implementation. Targeted mutations MUST demonstrably break their behavioural assertions and restoration MUST recover green.

#### Scenario: Escaped suffix parsing has a real red side
- **WHEN** product-parser tests run the escaped-first-tick inline-only and inline-plus-real-control cases, adjacent odd/even-backslash controls and an in-span backslash-before-closer case
- **THEN** exact content and real-writer count/raw-body assertions pass for the correct parser
- **AND** ignoring an entire physical tick run because its first tick is escaped turns the suffix cases red; ignoring parity or in-span closer rules turns their controls red; restoring code restores green

#### Scenario: The evidence cannot be replaced by stubs
- **WHEN** verification reports busy, unconfirmed, final rendering/history or duplicate-load success
- **THEN** busy came from holding the real writer lock, unconfirmed from the existing real-writer fault path, and rendering/history/loading came from private real Pi artifacts
- **AND** replacing those observations by fake receipts/hosts is explicitly insufficient, with no live-team state used as a test fixture

#### Scenario: Source ownership and settlement assertions are falsifiable
- **WHEN** disposable mutations defeat source-attempt serialization/owner checks, restore last-message-only selection, or bypass the wait for non-aborted final settlement
- **THEN** duplicate-load/concurrent-source, retention across queued or continued work, or no-early-publication/cancellation assertions respectively fail, and a pre-attempt crash record cannot be silently promoted from pending
- **AND** restored product code passes, with journal/raw-store evidence and no hash/current-page reconciliation

#### Scenario: Marker selection and no-work effects are independently inspected
- **WHEN** private Pi emits the actual complete marker in pieces, a protected example, an aborted prefix and a final eligible answer
- **THEN** raw logs show the known streamed-marker positive and the cleaned final states or documented literal-prefix boundary, without a timing threshold
- **AND** private task/inbox/outbox/notification/pending snapshots remain unchanged by publication, while legitimate runtime/journal/reply artifacts are identified separately

### Requirement: Reply observer absence is proved without replaying unrelated checks

The reply fixture SHALL prove observer absence through the same diagnostic, bounded-observation, full_scan and result-consumption paths used normally. It MUST replace the complete forced-absence bounded/flip replay and failure trace replay with a focused sample. The sample MUST require named absence evidence and completion status, not a total SKIP threshold, and its failures MUST reach the invoking fixture's non-zero exit.

#### Scenario: A focused sample actually takes the normal absence paths
- **GIVEN** the existing test-only observer-absence input makes the real process-I/O capability check unavailable
- **WHEN** the focused sample invokes the normal driver notice, bounded-observation entry and full_scan probe with its normal skip-result consumer
- **THEN** its output names all three facts: unavailable `/proc/<pid>/io` with the reason, skipped bounded read-volume assertions with the reason, and skipped `flip/full_scan` with the reason and no conclusion
- **AND** those paths run before observer-specific large-store preparation, without executing the complete bounded/flip groups, unrelated mutations, or a second trace run
- **AND** the sample uses its own result-line identity, never the parent's `== P234 key-replies 结果 ==` prefix; smoke's parent-summary reader still selects only the real parent result

#### Scenario: Observer-specific preparation is absent, not merely unused
- **GIVEN** the absence sample's own empty projects and private temporary root contain no reply indexes
- **WHEN** the bounded observation entry and full_scan probe return, before any sample cleanup
- **THEN** neither project's `.pi/team/state/key-replies/index.v1` exists and no second prepared index exists elsewhere in that owned root, including a 60-slot or 100000-slot store
- **AND** a subshell control that moves capability handling after preparation is rejected for the unexpected index and its restoration is accepted; a tiny real index suffices for this damaged-order control, while the healthy sample calls the real unoverridden functions

#### Scenario: Skipped observations remain distinct from passed or failed observations
- **WHEN** that unmodified focused sample completes
- **THEN** it has exactly two skipped observation identities, bounded read-volume and full_scan, neither earns a pass or product failure, and its real process exits 0 with a complete zero-failure result
- **AND** the driver's capability notice is not a third skipped observation, the bounded prediction of a later full_scan skip is absent, and the enclosing fixture reports verification of that classification rather than successful read-volume measurement

#### Scenario: Unrelated skips cannot substitute for a missing diagnosis
- **GIVEN** subshell-only function overrides remove respectively the driver, bounded, or full_scan absence diagnosis, including a variant that emits unrelated skips instead
- **WHEN** the same short sample and its normal evidence judgement run for each mutation and restoration
- **THEN** every mutated case is rejected naming the missing fact even if total SKIP is three or more, and each restoration is accepted
- **AND** matching a phrase in a hand-authored expected log cannot satisfy the judgement; each negative control calls only the sample collector and shared judgement in its subshell, never launches `--select skip-path` or recursively enters the group, and the healthy/restored sample uses the real functions

#### Scenario: A missing observer cannot earn a success
- **GIVEN** subshell-only function overrides respectively turn bounded absence and full_scan absence into successful observation results
- **WHEN** the same short sample and evidence judgement run for each mutation and restoration
- **THEN** each mutated case is rejected for its wrong result classification, even if the capability notice remains, and each restoration is accepted
- **AND** no normal success line or increment can count the unobserved read bound as verified

#### Scenario: A missing observer cannot become a product failure
- **GIVEN** subshell-only function overrides respectively turn bounded absence and full_scan absence into a failing result
- **WHEN** the same short sample and evidence judgement run for each mutation and restoration
- **THEN** the unmodified requirement for non-failing absence rejects both mutations and accepts each restoration
- **AND** a real unrelated product failure still retains its existing failing status; absence handling does not convert failures to skips

#### Scenario: The actual caller cannot discard an observation outcome
- **GIVEN** an external one-off scratch copy with broken shared bounded or full_scan absence handling and a second copy with that same damage which also discards the failed sample judgement
- **WHEN** each copy is invoked once through the existing `key-replies.sh --select skip-path` entry, without an internal negative control relaunching that entry
- **THEN** the first parent exits 1 and its ordinary sample-consumption branch emits a named `✗ skip-path` assertion identifying the missing diagnosis or wrong classification; the discard copy still exits 1 from negative controls' failed restoration sides but that specific parent assertion is absent, and internal controls cannot emit that parent-only assertion
- **AND** restoration completes successfully; non-zero exit alone, or a helper-only red result, cannot prove parent consumption

#### Scenario: Normal coverage stays in the ordinary reply section
- **GIVEN** an available process-I/O observer and the normal reply section selection
- **WHEN** §62 invokes the reply fixture's ordinary all-groups entry once
- **THEN** normal bounded checks and the nine original bad-source/restored-source mutation controls run once each, including real kernel full_scan evidence, while only the focused sample simulates observer absence
- **AND** real storage, concurrency, receipts, interruption, paging, FIFO, permissions, read-only behavior, Pi capture and UI coverage retain their existing locations and verdicts; none is transferred to a nightly or alternative mode

#### Scenario: Accounting retires only the identified repeat
- **WHEN** the before/after execution inventories and parent/child summaries for the affected reply fixture are compared under identical settings
- **THEN** the only retired whole-group runs are the forced-absence bounded/flip replay and its failure-only trace replay, alongside the replaced skip-path checks and redundant predictive notice; all normal assertions remain
- **AND** the focused child's two skipped observations are not counted as product successes or merged twice into parent totals, new negative controls are identified as such, and no fixed global pass total or elapsed-time saving is claimed
- **AND** PM-only trial integration of the two complete verification modifications in route-page-then-reply order preserves both reply retirement exceptions once each; reverse-order copies lose both exceptions even though the added reply requirement remains, so checking only the added requirement is insufficient

### Requirement: Verification and archive are delegated phases

Teamsmith's default guidance SHALL assign `opsx-verify` and `opsx-archive` to non-PM workers who did not implement the change. The verifier MAY also archive. The PM SHALL dispatch, independently review evidence/revisions/diffs, communicate and merge; it MUST NOT execute either phase or its gates, including through PM-owned background jobs.

#### Scenario: The default covers all shipped entry points

- **WHEN** AGENTS, PM-prompt, PROTOCOL, OWNERSHIP and memory-seed templates, the daily skill, workflow/OpenSpec/protocol/troubleshooting references, README and the init skill are read
- **THEN** operative role rows, hard rules, command tables, daily loops, background examples and delivery promises consistently assign verify/archive execution to workers and acceptance/merge to PM
- **AND** refreshing the managed AGENTS section uses this default while preserving outside project rules byte for byte

#### Scenario: A nonempty PM owner is still the wrong owner

- **GIVEN** clean shipped guidance passing smoke section `19`
- **WHEN** a verify/archive phase owner or operative template instruction is changed to PM while unrelated independent-review words remain
- **THEN** the existing section identifies the changed file/role rather than accepting a nonempty cell or unrelated keyword; restoring the worker owner removes that finding

#### Scenario: Delegation needs no permanent extra seat

- **GIVEN** a dev implemented a change and another worker verified it
- **WHEN** PM assigns archive to that verifier or another eligible non-implementer worker
- **THEN** the default needs no new roster role, category, configuration key or workflow state; PM or implementer execution does not satisfy it

### Requirement: Delegated reviews record their actual executor and narrow ledger authority

The PM SHALL prepare the independent checkout and the assigned verifier SHALL execute `team review`. The verify brief and OWNERSHIP MUST authorize the tool's named main-checkout review record and companion gate log as a narrow ledger exception. The record MUST identify the actual executor separately from checkout preparation and PM acceptance. This MUST NOT grant general worker access to main.

#### Scenario: A verifier produces truthful centralized evidence

- **GIVEN** PM prepared a clean detached checkout and a non-implementer verifier has a brief naming the reviewed task ID, revision, `docs/team/reviews/<ID>.md` and `<ID>-verify.log`
- **WHEN** that verifier runs `team review <ID> --dir <checkout>` with the target revision explicitly bound where needed
- **THEN** the named main-checkout record/log contain the real verifier identity, reviewed SHA, actual commands/results and evidence; the title/body do not falsely attribute execution to PM or the implementation task's author
- **AND** only the tool writes the named central record/log and its existing runtime bookkeeping; the worker's report remains on its branch and the grant excludes manual main edits, unrelated records, code/spec changes, merges and protected-branch pushes
- **AND** when verify and implementation task IDs differ, PM writes the verify task's own done-evidence record as explicitly titled PM acceptance, linking the implementation-ID tool record, verifier report and verified merged SHA without claiming execution; archive reads the execution record and completed assessment rather than substituting this acceptance record

#### Scenario: Gate evidence does not invent a completed assessment

- **GIVEN** a generated review records shell-gate PASS
- **WHEN** archive evidence is inspected
- **THEN** PASS alone does not assert zero CRITICAL findings or completed OpenSpec verification; the worker's completed assessment report is required and PM acceptance remains a separate decision
- **AND** replacing actual-executor attribution with hard-coded PM in the review generator makes the existing review evidence test fail; restoring attribution makes it pass

### Requirement: The same verifier checks the merged revision before done and archive

After the PM merges the candidate, the same verifier MUST resume verification on the merged revision, recording its identity, revision, applicable gate commands/results and applicable assessment (OpenSpec for changes, approved scope and actual outcomes for brief projects). The PM MUST accept passing post-merge evidence before marking the work done or proceeding to archive. Pre-merge evidence or the inspection-only `team review --post-merge` MUST NOT substitute for that run.

#### Scenario: A merge creates a new verification target

- **GIVEN** a verifier completed the candidate review and PM merged the implementation
- **WHEN** the merged revision is ready for final verification
- **THEN** PM supplies a clean detached checkout of that revision and the same verifier resumes its assignment, runs the applicable gates and assessment, and retains both candidate and merged revision receipts in its report
- **AND** the latest centralized review identifies the verified merged SHA; a failed or incomplete result keeps the work pending and prevents archive authorization

#### Scenario: Execution ownership is consistent at each merged-tree instruction

- **WHEN** the merged-tree instructions in `references/workflows.md` phase 4 and `references/openspec.md` phase 4 and PM verify-checklist row are followed
- **THEN** all three name the same verifier as executor and PM as acceptance/done owner, without a PM-run gate or a missing post-merge check
- **AND** local/forge examples place done/close after accepted evidence; selected/full/milestone coverage semantics are preserved, and the two currently authorized changes require no retrospective rerun

#### Scenario: Two reviews of the implementation, not a review of the reviewer

- **GIVEN** the PM has pinned the implementation candidate and committed report and assigned an eligible non-author in a brief project
- **WHEN** the verifier evaluates the candidate and, after authorized integration, resumes on the actual merged commit
- **THEN** both runs use clean PM-prepared independent checkouts and the implementation ID with an explicit revision, identifying the actual worker, full commit, checkout, applicable brief version, checks, outputs, missing checks and scope findings
- **AND** before any replacement the original implementation review and log are retained separately; both receipts remain accessible from the verifier's committed report, and the latest central execution record identifies the merged version
- **AND** the PM checks original results and actual differences at each decision; a missing implementation report, wrong worker, missing applicable result, changed scope or unverified revision cannot be accepted on a passing summary alone
- **AND** the OpenSpec assessment is marked inapplicable with a reason; neither worker nor PM runs a substitute archive

### Requirement: Archive uses completed OpenSpec assessment and valid confirmation

Before archive the owner MUST check independent verification for the accepted merged baseline, zero unresolved CRITICAL findings, recorded WARNING/unverified checks, completed sibling/checklist evidence and valid confirmation. The assessment MUST follow `openspec-verify-change` definitions and fixed CRITICAL/WARNING/SUGGESTION/Final assessment sections. User confirmation or the existing narrowly qualified, recorded PM-proxy confirmation SHALL remain valid.

#### Scenario: Verification is not structural validation or prompt availability

- **GIVEN** an implementation passed `openspec validate` but has no completed independent OpenSpec verification
- **WHEN** the archive worker checks prerequisites
- **THEN** archive stops despite board completion or a successful trial; verification must assess completeness, requirement/scenario correctness and design coherence with revision/command evidence
- **AND** a missing generated `/opsx-verify` prompt or `openspec-verify-change` skill requires the documented equivalent review with the limitation disclosed, not a waiver or invalid `openspec instructions verify` command

#### Scenario: Findings retain the upstream meanings and report sections

- **WHEN** the verifier writes its report using the report template
- **THEN** CRITICAL covers incomplete tasks, missing implementations, removed behavior still implemented and renamed behavior lost; WARNING covers spec/design divergence and missing scenario coverage; SUGGESTION covers pattern/minor improvements, following the existing workflow rather than a local classifier
- **AND** the report contains CRITICAL, WARNING, SUGGESTION and Final assessment sections, its completeness/correctness/coherence scorecard and every unverified applicable check/reason; final assessment retains the upstream counts/readiness rules and does not call skipped checks passing

#### Scenario: Limited PM-proxy confirmation is retained

- **GIVEN** completed merged-revision verification, zero unresolved CRITICAL findings and reconciled sibling/checklist evidence
- **WHEN** confirmation is inspected
- **THEN** the worker accepts user confirmation or explicit PM-proxy confirmation only for a small, reversible change already covered by the approved approach, with confirmer and reason recorded; an unexplained proxy claim or PM evidence acceptance alone is insufficient
- **AND** WARNING findings and unverified checks/reasons are disclosed before confirmation and remain recorded afterwards, never converted to passes; unresolved CRITICAL findings always stop archive

#### Scenario: Guidance permitting missing verification or CRITICAL findings is red

- **GIVEN** shipped guidance passing smoke `19`
- **WHEN** its operative archive prerequisite is changed to allow absent completed verification or unresolved CRITICAL findings
- **THEN** the existing section identifies that file/prerequisite despite unrelated verification words elsewhere, and restoring the prerequisite removes the finding

### Requirement: Archive writes only the assigned worktree and task branch

The archive brief MUST temporarily grant only its selected change/archive destination, enumerated affected capability specs and worker report in the worker's own worktree/branch. The worker MUST trial archive in a private disk-backed copy, then commit native archive and its evidence without writing main, merging or pushing the protected branch. The PM SHALL inspect and integrate the result. Native synchronization MUST preserve existing capability Purpose text.

#### Scenario: Archive and Purpose follow-up are separately reviewable

- **GIVEN** prerequisites and the archive path grant are met on the accepted baseline
- **WHEN** the worker trials a private disk-backed copy and performs native archive on its own branch
- **THEN** the archive commit includes updated specs, archived change and baseline/command evidence while existing Purpose remains unchanged; main is untouched until PM accepts/integrates
- **AND** the stale verification Purpose is updated only afterwards in a separately authorized Purpose-only documentation commit with its explicit before/after diff, separately reviewed and kept distinct on integration, not silently altered by native archive

#### Scenario: The archive task recognizes only its exact self blocker

- **GIVEN** an active archive task whose brief explicitly declares the literal header `phase: archive` and output from `team change status <change>`, which prints the brief's phase verbatim
- **WHEN** readiness is checked before archive
- **THEN** the only permitted self blocker is the row whose literal phase is `archive` and whose task ID equals this brief's ID; `opsx-archive` (the command name) or `-` is not the required header value, and a nonzero result with only the exact self row does not block archive or require an exit-zero workaround
- **AND** any other task/checklist blocker still stops archive; archive is not an unchecked implementation item that can only be completed after itself, and PM closes the task after accepted integration

### Requirement: Dependent archives use the predecessor's merged baseline

When one change depends on another, the predecessor's archive MUST be accepted and merged before the successor archive starts. The successor MUST use that baseline and reconcile complete `MODIFIED` blocks against it. An obsolete block or change invalidating verification MUST return to its authorized owner for correction and independent re-verification instead of overwriting accepted behavior.

#### Scenario: The successor preserves predecessor behavior and scenarios

- **GIVEN** alpha and beta modify one requirement and beta depends on alpha
- **WHEN** alpha's worker archive is accepted/merged, then beta is prepared and archived from that updated baseline
- **THEN** the final requirement retains accepted alpha behavior/scenarios plus beta's additions, and beta's report identifies the merged predecessor and reconciliation evidence
- **AND** successful trial archive on an older baseline is not evidence of the required order

#### Scenario: An old complete block cannot silently undo an earlier archive

- **GIVEN** beta's complete block omits an accepted alpha scenario or alpha's archive remains unmerged
- **WHEN** beta's archive worker checks its baseline/delta
- **THEN** it stops, reports the missing merged predecessor or stale block and leaves main unchanged; authorized delta correction and necessary independent re-verification precede a new archive attempt

### Requirement: Normal configuration checks have one execution site

In a normal complete smoke run, section `33` SHALL execute the complete no-argument `config-cli.sh` entry once; `51` SHALL not repeat it. In a selected run, this entry SHALL execute only when `33` is selected, not be added to `51` or `12e`–`12k` by this rule. The standalone entry SHALL remain complete. Different product-tree mutation/restoration runs and the routes roster-promise check SHALL NOT count as this duplicate.

#### Scenario: The two affected sections retain the real checks without replay

- **WHEN** a normal complete non-FAST smoke run executes sections `33` and `51`
- **THEN** `33` runs the unchanged complete no-argument configuration entry, including its real CLI, configuration bytes, validation failures, registration/removal, CAS and audit checks; `51` runs its existing routes and help checks, including the separate roster promise, but starts no second configuration entry
- **AND** configuration child failure makes `33` and the containing smoke run fail rather than becoming a successful assertion count

#### Scenario: Independent entries keep their own execution scope

- **WHEN** `bash skills/teamsmith/tests/config-cli.sh` runs without group arguments, or smoke is independently invoked selecting `33`, `51`, or one of `12e` through `12k`
- **THEN** the standalone configuration entry and a selected `33` retain the complete default group set and existing success, assertion-failure and setup-failure exit semantics; selecting `51` or one of `12e` through `12k` does not add `33` or configuration execution merely to satisfy this rule
- **AND** real writes/refusals remain real checks, not recorded-output substitutes

#### Scenario: Changed paths still select the checks that consume them

- **WHEN** selection is requested for `skills/teamsmith/tests/config-cli.sh` or `skills/teamsmith/scripts/lib/cmd-config.sh`
- **THEN** it includes `33`; the configuration test path no longer selects `51` for the removed call, while the product configuration path still includes `51` for its separate routes promise
- **AND** a path claimed by no row still yields `FULL`

### Requirement: Change-workflow preparation does not schedule configuration execution

Each of sections `12e` through `12k` SHALL run independently with its existing real prerequisites and assertions, without executing section `33` merely to obtain preparation definitions. Each run SHALL prepare its own disposable projects; no result or writable project from another selected section SHALL supply its prerequisites. Real data dependencies SHALL remain explicit.

#### Scenario: Every affected key starts from its own preparation

- **GIVEN** no projects or preparation results from an earlier smoke run
- **WHEN** each key from `12e` through `12k` is selected in a separate smoke invocation
- **THEN** its existing CLI, git/worktree, status, refusal and applicable live-process checks execute under the existing availability rules, using fresh private projects; its selection and runtime headers contain no `33` or configuration-child execution solely for preparation
- **AND** neither a combined selection nor a normal complete run relies on a preceding configuration result to prepare these sections

#### Scenario: Missing preparation is a failure, not a vacuous pass

- **GIVEN** an isolated scratch copy in which a preparation definition required by `12e` has been removed
- **WHEN** `12e` is selected alone
- **THEN** the existing self-sufficiency check or runtime assertions fail non-zero and identify the missing preparation, and restoring the definition recovers the original result; selecting `33` is not the repair

### Requirement: Normal help entry verification renders its canonical page once
For each manifest command, normal help-route verification SHALL render `help <command>` once and compare its raw stdout bytes with both real `--help` and `-h` entries. Reuse SHALL be limited to that command's current check and environment. Byte differences or a non-zero entry status MUST produce a command/entry-named finding and fail the existing fixture result through the same judgement used by short controls.

#### Scenario: Three real entries retain both byte comparisons
- **GIVEN** a fixed manifest with N command rows and a fixed language, locale and width
- **WHEN** its normal command-entry comparison loop runs
- **THEN** it makes 3N real CLI calls, one per entry per command, instead of 4N, and compares both alias outputs with that command's single canonical output including every trailing newline
- **AND** equal successful entries preserve the existing normal success assertion; reuse does not cross commands, invocations, languages, locales or widths, and all other route checks and help groups keep their existing inputs, assertions and result paths

#### Scenario: Either alias returning different bytes fails by name
- **GIVEN** successful canonical output and either `--help` or `-h` returning another page, or differing only by one trailing newline
- **WHEN** the short control invokes the same command-entry judgement that the normal loop uses
- **THEN** each damaged alias is rejected with a finding naming its command and entry; the other alias is still checked and unchanged equal-byte controls have no finding
- **AND** restoring the damaged bytes on the same control restores the successful outcome without a complete help run for each control

#### Scenario: Matching output cannot hide an entry execution failure
- **GIVEN** canonical, `--help` and `-h` outputs whose bytes match, including an all-empty case, and each entry independently returning a non-zero status
- **WHEN** the same command-entry judgement checks each failure and its successful restoration
- **THEN** each failure produces a finding naming the command, failed entry and status even though bytes match, all three entries are attempted once, and each restored control passes

#### Scenario: Findings reach the real route result rather than a helper-only log
- **GIVEN** an isolated short driver using the candidate's actual command-entry function, normal loop call site, finding accumulator and final result code
- **WHEN** an alias differs or fails, and then is restored on the same copy
- **THEN** the damaged run emits the intended command/entry-named finding, withholds the all-equal success assertion and exits 1 through the existing result; the restored run has no such finding and exits 0
- **AND** a disposable change that discards findings at the loop call site fails this wiring check; short drivers provide controlled input only, never their own comparison or expected-log verdict, and do not claim complete route or smoke execution

### Requirement: Clipboard condition changes reuse the panel without replacing live evidence

The clipboard fixture SHALL share one live panel across its first five input conditions, replacing four preparation-only relaunches with real draft editing. It SHALL retain all original behavioural assertions, eight subcases and four distinct panel starts. Seven active-paste subcases SHALL use real C-v and fresh tool/file/draft evidence; the unpressed-key subcase SHALL use zero C-v. Cached outcomes, model-only results or disk-only live-draft resets MUST NOT substitute.

#### Scenario: Changed tool input is observed by the same live panel

- **GIVEN** the clipboard fixture starts a panel with fake tools whose outputs are controlled by ordinary files inside its own temporary root
- **WHEN** it completes the Wayland-image condition and switches to Wayland-failure/X11-image after the first probe and subsequent typing have completed
- **THEN** the two conditions use the same panel process and separate real C-v presses, the first writes PNGDATA8 with no X11 invocation, and the second writes XCLIPDATA with Wayland logged before X11
- **AND** each condition's own path is inserted between a and d; the first condition's subsequent Z lands after that path, and no prior image or call log substitutes for the next result

#### Scenario: A reused panel receives its next seed through real keys

- **GIVEN** the live panel contains the preceding condition's draft and insertion point
- **WHEN** the fixture prepares the next of the first five conditions
- **THEN** real compose editing replaces the preceding text with the next seed and the fixture observes that exact draft before applying the original insertion-point and C-v actions
- **AND** writing only the on-disk draft cannot satisfy the preparation; an exhausted preparation wait names the expected state and fails the scenario rather than continuing as green

#### Scenario: All original clipboard outcomes still execute

- **WHEN** the ordinary `bash skills/teamsmith/tests/panel-b2.sh clipboard` entry executes on the project's normal default long disk path, with TMPDIR and TEAM_TMP_ROOT unset only for that child after confirming the resolved root remains under /var/tmp
- **THEN** Wayland image, X11 image fallback, text fallback, no data, a hanging tool, standby reason, the alternate team-cli interface and unpressed C-v observations all retain their original real interactions, assertions and verdicts
- **AND** the text case produces afrom the clipboardd without an image file or X11 call, no-data and hanging-tool cases preserve the draft and allow subsequent typing, and the hanging-tool observation remains five seconds
- **AND** the three existing image waits observe the actual image and corresponding message-draft or reason state through the existing wait engine, not an unbroken screen filename token; default-path wrapping cannot turn a completed paste into a false timeout, and missing state still fails
- **AND** those three local observation replacements precede the four preparation replacements in the same apply; the single complete clipboard run covers both without a separate short-path run or changes to the wait library, timing, width or path layout
- **AND** the first five conditions share one panel; the reason, alternate team-cli and unpressed-key preparations retain separate starts, for four panel starts in total without changing project/server/PM setup or other scenarios

#### Scenario: Idle observation and recovery coverage do not become setup savings

- **WHEN** the clipboard execution inventory and surrounding fixture sources are reviewed
- **THEN** both original five-second unpressed-key observations remain, one with compose closed and one open, alongside the original no-tool/hanging-tool interactions and Esc behaviour
- **AND** the existing draft persistence, send-settlement recovery, other scenarios, key pacing, wait-engine settling and limits, and invocation/section-selection interfaces are unchanged; no retained behaviour moves to an optional or nightly entry

#### Scenario: A broken C-v and its failed child cannot look successful

- **GIVEN** a disposable bundle whose real C-v handler is a no-op and the existing first image condition driven through the real terminal
- **WHEN** that condition is observed and its actual failed log and status are consumed by the existing section verdict function
- **THEN** the original image-file or file-content assertion fails, the clipboard child exits non-zero, and the consuming section records failure rather than success
- **AND** a setup error or timeout alone does not substitute for the named intended assertion, and byte restoration plus the necessary short restored check is recorded separately from the single normal complete clipboard run

#### Scenario: Evidence distinguishes preparation reduction from runtime improvement

- **WHEN** delivery evidence for this change is read
- **THEN** it separately states actual launches, real seed-reset actions, tool-input writes, assertions and wait errors; eight-to-four is not claimed as a measured elapsed saving
- **AND** a non-author supplies one ordinary complete clipboard run and the necessary focused bad-leg/failure-consumption evidence; the implementer does not repeat the full entry, and merged-byte identity with necessary short checks does not masquerade as another complete clipboard or b2/section-38 run

### Requirement: Reminder test evidence is distinct from disposable work

The real-Pi test SHALL preserve scene files written to a nonempty `P442_EVIDENCE` on success, failure
or interruption. Only with nonempty `P442_KEEP` SHALL it also preserve and report the original
`run-*` layout there. With no named evidence path, scene files belong to the managed work.
Nonempty `P444_KEEP` SHALL preserve and report the fault run's records in its work directory;
`P442_EVIDENCE` does not select that directory.

#### Scenario: Caller-owned real-Pi evidence stays at the named path

- **GIVEN** a named `P442_EVIDENCE` and a real-Pi scene that writes a record
- **WHEN** the run succeeds, fails or is interrupted after the record is written
- **THEN** the scene record remains in the named directory
- **AND** a nonempty `P442_KEEP` leaves and reports the private project files in the original `run-*` child,
  while a run without it does not leave private project files there

#### Scenario: Default scene output follows the real-Pi work

- **GIVEN** no named evidence directory
- **WHEN** a real-Pi scene writes its record
- **THEN** that record stays with the managed work, disappearing with unkept work or remaining with kept work

#### Scenario: Requested fault evidence names the retained work

- **GIVEN** nonempty `P444_KEEP` and a nonempty `P442_EVIDENCE` pointing elsewhere
- **WHEN** the fault run writes records and fails
- **THEN** it still reports failure and names the retained work directory containing the fault records,
  without using the real-Pi evidence path

### Requirement: Review guidance separates evidence from merge authority and completion

Generated review checklists and follow-up instructions SHALL distinguish the result for the reviewed revision from PM acceptance, applicable merge and remote permissions, and completion. They SHALL apply the daily development-merge rule without inferring permission from PASS or inviting PM product edits. This guidance MUST NOT change verdicts, execution, delivery requirements or prior records. Post-merge guidance SHALL list records classified as `late` by the existing comparison without changing classifications or exit codes. No post-merge output SHALL suggest record write commands.

#### Scenario: A passing run still needs a decision about this candidate

- **WHEN** a PM follows the PASS checklist for a candidate
- **THEN** it calls for checking the brief against the actual change, revision and original independent evidence, including the applicable assessment, and checking authority before integration, not automatic merge, push or closure
- **AND** the PM can use standing authority for a qualifying local development merge; missing evidence, self-review, or a different candidate requires independent verification of the intended revision before merging
- **AND** guidance settles task records before pinning the candidate, limits any authorized record commit to reviewed record paths without including other staged work, and leaves product changes to the authorized worker
- **AND** if late records move reviewed A to B, even a clean `--pre-merge` result does not clear B: inspect the actual A-to-B diff, have a non-author verify B for the affected scope with unchanged evidence reused, and reassess B before merging

#### Scenario: A failed or incomplete run grants nothing

- **WHEN** the result is failure, timeout, skipped, incomplete or a refusal before checks ran
- **THEN** the work remains pending, without a go-ahead or PM self-repair instruction; distinguish absent evidence from a product failure and arrange appropriate independent verification or return product corrections to an authorized worker
- **AND** on a product conflict the PM stops integration rather than choosing a side or regenerating files; an authorized worker reconciles on the task branch and the new candidate needs independent verification, or the PM records the blocker if no eligible worker has scope

#### Scenario: The same evidence is not used twice

- **WHEN** an authorized merge has occurred or a late product change is found by `team review --post-merge`
- **THEN** the original verifier checks the actual merged revision; neither inspection nor candidate PASS substitutes for that verification, and any new candidate needs fresh independent review and applicable authority before another merge
- **AND** PM acceptance of passing merged-revision evidence remains necessary before done, close as done or archive; outstanding required delivery, including any required but unauthorized push, remains pending, and archive confirmation is still separate

#### Scenario: A one-sided report still needs review

- **GIVEN** only a task-side addition or edit classified as `late` since the identified squash, with task content different from the fork and never present at that path in target history, with or without unrelated paths requiring a content check after conflict resolution
- **WHEN** `team review <ID> --post-merge` runs
- **THEN** it exits 0, names the late records, keeps unrelated resolutions separate without reporting them as late code or overlap on the records, and offers no record write command, not even for a subset
- **AND** it directs an authorized person to check each difference against the landed version, current target, task version and local work, include only approved record changes, check the actual commit and re-inspect; zero does not prove incorporation, approval or completion
- **AND** a new merged revision still requires the original verifier's check, PM acceptance and required delivery before completion
- **AND** usage and follow-up documentation describe inspection and reconciliation by authorized people, not a shortcut to take files

#### Scenario: Target history is not overwrite permission

- **GIVEN** a path unchanged from fork to squash, then independently edited on both sides, removed on the target and edited on the task, or newly created with different contents on each side; the task version differs from the fork and has never appeared at that path in target history
- **WHEN** the existing comparison classifies the path as `late` and the inspection reports only late records
- **THEN** it exits 0 and lists the affected paths and any existing overlap diagnostics, with no instruction to overwrite, resurrect, stage or commit whole files, even without a warning
- **AND** for a single task-only record addition classified as `late` with no identifiable squash, a common ancestor and a path absent at the fork and untouched throughout target history, it identifies the fallback to the current target, lists the record and exits 0 without a write recipe or treating the comparison as proof of a merge

#### Scenario: Deletion is visible, not an instruction

- **GIVEN** the task deletes a record present at the fork and unchanged at the squash, alone or alongside a new report absent at the fork and throughout target history, and the target still has the record, possibly with later edits; the existing comparison classifies the deletion and any such report as `late`
- **WHEN** the inspection finds no late non-record or indeterminate changes
- **THEN** it exits 0, marks the deleted path, lists any report and prints neither a partial command nor a removal, replacement or commit recipe for any of the batch

#### Scenario: Inspection preserves local work and existing decisions

- **GIVEN** staged and unstaged edits to a listed record or an untracked file at a listed addition, plus unrelated staged product work
- **WHEN** post-merge inspection runs
- **THEN** both revisions, indexes, working files and existing review records remain unchanged; no gates run and the record list neither certifies a clean target nor advises a write command
- **AND** with only late records the result remains 0; late code, other late non-record files or indeterminate differences still yield 1 with their diagnostics and any late records listed, never a records-only shortcut
- **AND** failure to resolve the task branch still yields 2, not a successful inspection

### Requirement: Ordinary project reviews do not require Teamsmith maintenance files

From a runtime-only installation, `team review` SHALL run the project's unchanged `TEAM_GATES` in its independent checkout, with the existing review identity, timeout, verdict and record rules. A project command that fails because it calls an unavailable maintenance file SHALL still produce a failed review. Reviews MUST NOT rewrite, skip or replay project commands to adapt to the installation.

#### Scenario: The installed CLI runs the project's test once
- **GIVEN** a runtime-only package with no maintenance files and an independent checkout with a project test that records its working directory and an invocation receipt
- **WHEN** an eligible non-author runs `team review <ID> --dir <checkout>` with that test configured
- **THEN** the receipt shows one invocation in the independent checkout, and the review names that checkout's revision and configured command and reports its actual passing result
- **AND** it does not need Teamsmith smoke or section data to perform or report the review

#### Scenario: A legacy direct reference still fails if its file is gone
- **GIVEN** the same installation and a project's configured command that directly invokes the former installed `tests/smoke.sh`
- **WHEN** an eligible non-author reviews an independent checkout
- **THEN** the command's missing-file failure is recorded as `FAIL` with a nonzero review exit, and project settings and review command bytes are unchanged

#### Scenario: Matching workflows do not prove the right check ran

- **GIVEN** two projects using the same workflow and distinct checks in the intended project's main, approved external and worker-local command files
- **WHEN** the verifier runs the candidate and merged reviews from its own working directory using the approved external source
- **THEN** each independent checkout records exactly the agreed check once for its own revision; the verifier identifies the calling project, actual source, effective command and invocation evidence in each round, not just the workflow or settings listing
- **AND** checks from the main, worker-local or foreign source do not run. If a different invocation or environment would substitute another check, the PM and verifier reconcile the source and effective command before proceeding; even a passing substitute is not accepted

#### Scenario: The project itself can require OpenSpec even in a brief workflow

- **GIVEN** a configured project check which invokes a missing OpenSpec CLI directly or through a project script
- **WHEN** the independent verifier runs the project review
- **THEN** the original check runs once in the independent checkout and its failure is recorded, without stripping, bypassing or retrying it
- **AND** an empty check does not count as passing; the PM must arrange an agreed executable check before accepting delivery

### Requirement: Cleanup uses the same project context as its disk remedy

The disk remedy and its inventory and sweep commands SHALL use the same calling worktree, project config,
main-worktree records and resolved temporary base. The install directory MUST NOT stand for project identity.
Printed commands SHALL be directly executable with spaced paths. Legacy-root commands SHALL explicitly select
only the old base with that same project context, with no change to deletion rules.

#### Scenario: The printed commands work from projects using an external install

- **GIVEN** a private installed prefix containing spaces, a calling project with a configured temp root and records directory but no `TMPDIR`, and a second project without overrides
- **WHEN** the commands printed by each disk refusal are executed for inventory, preview and sweep
- **THEN** each uses the base and resolution source of its refusal, including the calling project's default rather than the install location, and removes only separately proved eligible roots
- **AND** the configured records path is read in the main worktree, even from a linked worktree and without a copy at the default path

#### Scenario: The old-base directions are executable too

- **GIVEN** the same external install and an inventory with old-default residue
- **WHEN** both printed old-base commands are executed without path edits
- **THEN** each selects the old base only and keeps the caller's identity; preview deletes nothing, and actual sweep leaves unproved and foreign roots intact

### Requirement: Machine-wide tmux cleanup is a source maintenance action

An ordinary package SHALL reject `--sweep --tmux-sockets` before any root deletion, socket unlink or process signal
and point to the same-version source command. That source invocation SHALL retain the existing explicit operator
action. Default sweep MUST NOT modify tmux sockets or signal a tmux server.

#### Scenario: The option is not authority for an installed cleaner

- **GIVEN** an ordinary install, an eligible root and a private socket and server sample
- **WHEN** its cleaner is run with `--sweep --tmux-sockets`
- **THEN** it exits nonzero with the matching source directions, and all sampled objects stay intact
- **AND** the existing source maintenance sample still distinguishes default no-touch from explicit opt-in

### Requirement: An ordinary verification assignment identifies one independent subject

For a brief project's `phase: verify`, dispatch, preview and stopped-worker recovery SHALL require one distinct implementation task as the sole dependency, consistent task and board identities, a unique verification link and a different actual recipient. Missing, ambiguous or conflicting evidence MUST stop that launch before a window, assignment or board change, even with force. The PM MUST also exclude all actual authors including contributors to corrections.

#### Scenario: A delivered task can be reviewed before it is done

- **GIVEN** one ordinary implementation in review and a verification task created for a different worker with the implementation as its sole dependency
- **WHEN** the PM assigns that worker with the verification role in the header
- **THEN** the worker can start before implementation closure; neither completion of the dependency nor a Pulse suggestion is required
- **AND** the PM checks actual contributors against history and returns an assignment to a contributor for reassignment even when the recorded owner differs

#### Scenario: Conflict is not independence

- **WHEN** preview or launch encounters a missing, repeated, multiple, self or verification dependency, missing or duplicate task records, conflicting IDs, an unknown owner, a board/brief owner or target mismatch, an actual recipient other than the named verifier, or a verifier who owns the implementation
- **THEN** it refuses nonzero, identifies the conflicting task or field and leaves evidence intact
- **AND** a second matching verification task for the same verifier and subject, even an old done row still eligible for linking, does not establish a unique link

#### Scenario: Recovery checks the original assignment as well as the current pair

- **GIVEN** a stopped verifier with a valid prior assignment
- **WHEN** the PM previews recovery or attempts continuation after the verification role has disappeared, its dependency and board row have both moved to another otherwise valid implementation, or ownership now conflicts
- **THEN** no continuation starts; the PM must reconcile the records and assign different work separately; even `dispatch --fresh` cannot rebind a known subject or role on that task
- **AND** keeping the same subject while supplying the authorized merged revision permits the original verifier to continue; the PM and verifier separately check that revision against the intended delivery

#### Scenario: An unusable record is not a known change of subject

- **GIVEN** a legacy, incomplete or malformed assignment, including a missing subject on a brief-project assignment
- **WHEN** ordinary continuation is attempted
- **THEN** it stops without guessing an identity; after reconciling disk evidence for the original work the PM can still use explicit fresh takeover with full current validation, current policy or explicit model selection, a new SID and preserved evidence
- **AND** unresolved or known reassignment is not permission for the PM to use that remedy

#### Scenario: The delivered prompt and saved subject come from one checked decision

- **WHEN** a role, owner or dependency changes after the initial locked check during prompt or launch preparation but before the last comparison preceding publication
- **THEN** the changed inputs stop launch before a new prompt, assignment, window or board update is published
- **AND** a successful launch uses the same checked role and subject for the actual prompt and committed assignment; an edit after that comparison cannot splice a new subject into either, and a worker finding a later mismatch stops before work
