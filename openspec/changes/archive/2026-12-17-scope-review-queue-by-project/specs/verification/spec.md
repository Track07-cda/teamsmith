# 变更说明：验收排队范围

## MODIFIED Requirements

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
