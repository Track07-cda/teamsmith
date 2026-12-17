# verification delta

## ADDED Requirements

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

## MODIFIED Requirements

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
