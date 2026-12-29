# dispatch Specification

## Purpose

Hand one work slice to one worker agent: a self-contained brief, its own git worktree and tmux window, and the
guards that stop a dispatch from corrupting another task's work or the machine. Why each guard exists:
`references/protocol.md` (safety model) and `references/philosophy.md` (verifiability, capacity awareness).

## Requirements

### Requirement: A brief is self-contained and names its evidence

`team task <ID> --title <title> --agent <a> --category <category>` SHALL render `templates/task.md.tmpl` into
`docs/team/tasks/<ID>-<slug>.md` carrying the task id, the agent, exactly one `category:` header naming a project-mapped category, deliverables, explicit boundaries, copy-pasteable
acceptance commands and the report path; `team dispatch` SHALL reference that file in the prompt instead of
inlining the work. The prompt SHALL name category, complete model, original selection source, current launch source, SID and fresh/continued mode. A fresh takeover SHALL point at disk handover materials (goal, branch/code status, evidence and unresolved work), never reconstructed Pi history.

#### Scenario: A generated brief carries the contract

- **WHEN** `team task T1.1 --title "first task" --agent dev --category routine` runs in an initialised project
- **THEN** `docs/team/tasks/T1.1-*.md` exists and contains the acceptance section and the report path
  `docs/team/reports/T1.1-dev.md`

#### Scenario: The prompt points at the brief

- **GIVEN** a brief at `docs/team/tasks/T1.1-first-task.md`
- **WHEN** `team dispatch dev T1.1 docs/team/tasks/T1.1-first-task.md --print` runs
- **THEN** the rendered prompt contains that path as the single source of scope

#### Scenario: A brief outside the project is refused, `--print` included

- **GIVEN** a brief at `/tmp/outside-brief.md` and the project's main worktree at `<root>`
- **WHEN** `team dispatch dev T1.1 /tmp/outside-brief.md --print` runs
- **THEN** it exits non-zero, names `<root>`, and does not describe the path as repo-relative
- **AND** the same command without `--print` exits non-zero before any window is opened

#### Scenario: A generated business task is usable without invented fields

- **GIVEN** a new brief project using only the installed runtime
- **WHEN** the PM creates a task with a mapped category, fills in its approved request, owner, boundaries, observable cases, checks and delivery, and prepares the named branch and worktree
- **THEN** the generated header includes the task, agent, category, branch, dependencies, `change: -` and `phase: -`, without spec, anchor or delta fields; the task and board identify the same owner
- **AND** the PM can preview and dispatch the task without a spec directory, fabricated infrastructure exception, change name or override
- **AND** the project instructions, PM and worker prompts, task and report templates and rendered report direct that work to the project's checks and worker-branch report, not five phases, PM-run verification or an installed maintenance suite

#### Scenario: Approved scope changes have a new acceptance basis

- **GIVEN** an approved list-only filter, explicitly excluding export
- **WHEN** export is subsequently requested
- **THEN** the worker stops at the boundary; without approval export remains excluded
- **AND** after approval the PM records the decision, updates scope, examples, ownership and checks and identifies the new committed brief to the workers; the independent assessment addresses the new conditions even if product bytes are unchanged

### Requirement: A dispatch never mixes two tasks in one worktree

`team dispatch` SHALL refuse to start when the agent's worktree contains uncommitted changes whose recorded task is
a different task; it SHALL proceed when those changes belong to the task being dispatched (resume). The refusal
MUST name the worktree, the number of dirty files and the previous task id.

The guard covers the unfinished-task leg of the same rule too: when teamsmith's recorded task for the agent is a
different task that has not finished, and the worktree is still on that task's branch, `team dispatch` SHALL
refuse to start, naming the previous task, its board status, why it is unfinished, the worktree and the branch.

Both legs SHALL be judged before any window is opened and SHALL join the single pre-launch refusal
(`dispatch#A refused dispatch hands over every blocker, once, with a fix that runs`): each prints both of its
routes — `team resume --agent <agent>` and `team dispatch … --force` — as pasteable commands, and when other
blockers exist they are items of the same one refusal rather than a second round-trip.

#### Scenario: Dirty worktree from another task is refused

- **GIVEN** agent `dev`'s worktree has one uncommitted file and teamsmith recorded `dev`'s current task as `T1.0`
- **WHEN** `team dispatch dev T1.1 <brief>` runs
- **THEN** the command exits non-zero, prints the dirty file count and `T1.0`, and starts no window

#### Scenario: The same task resumes with uncommitted work

- **GIVEN** the same dirty worktree, but teamsmith recorded `dev`'s current task as `T1.1`
- **WHEN** `team dispatch dev T1.1 <brief>` runs
- **THEN** it proceeds and reports that the uncommitted changes belong to the current task

#### Scenario: The unfinished-task leg joins the one refusal with its routes

- **GIVEN** a brief whose `change:` line is malformed and an unfinished recorded task `T1.0` whose branch the
  worktree is still on
- **WHEN** `team dispatch dev T1.1 <brief>` runs
- **THEN** the one invocation prints both blockers; the unfinished-task item names `T1.0`, its board status, the
  reason it is unfinished and the worktree branch
- **AND** the output carries `team resume --agent dev` and a `dispatch … --force` command as its printed routes

### Requirement: A dispatch reads its own project's state, never an inherited state directory

`team dispatch` SHALL judge the seat records and write its own state from the project it runs in
(`<root>/.pi/team/state`), not from a `TEAM_STATE_DIR` inherited from the caller's environment. When the inherited
value has the shape of another project's state directory — `<some root>/.pi/team/state` whose root is not this
project — teamsmith SHALL ignore it, use this project's own state directory, and say so in one line that names the
ignored value and this project's path. Adopting it silently is forbidden: the guards would read another project's
seat records, and the launch would write its prompt and its assignment record into that project.

A directory without that shape (a temporary or fixture directory such as `/tmp/x/altstate`) SHALL remain effective:
`TEAM_STATE_DIR` may be pointed anywhere on purpose, and only the shape of *another project's* state directory is an
inheritance accident. `team reload`, whose entire effect is a write into that directory, keeps the stricter rule: it
refuses and names both directories instead of ignoring the value.

#### Scenario: An inherited state directory of another project does not decide the guards

- **GIVEN** a project whose seat record says `dev` has the unfinished task `T1.0` in flight, and an environment
  `TEAM_STATE_DIR=/elsewhere/other/.pi/team/state` whose records say `dev` has the unfinished task `T9.9`
- **WHEN** `team dispatch dev T1.1 <brief>` runs in that project
- **THEN** the refusal names `T1.0` and never mentions `T9.9`
- **AND** one line says the inherited `TEAM_STATE_DIR` was ignored, naming it and the project's own state path

#### Scenario: The launch writes into its own project

- **GIVEN** the same inherited `TEAM_STATE_DIR` of another project
- **WHEN** a dispatch, or a queue write (`team outbox enqueue`), runs in this project
- **THEN** the files it writes appear under this project's state directory
- **AND** the other project's state directory gains no file

#### Scenario: A temporary state directory stays effective

- **GIVEN** `TEAM_STATE_DIR=<tmp>/altstate`, a directory without the `<root>/.pi/team/state` shape
- **WHEN** a command that uses the queue runs
- **THEN** the queue is written under `<tmp>/altstate` and no "ignored" line is printed

### Requirement: The capacity floor protects the host

`team dispatch` SHALL refuse to start a worker when the host is below a capacity floor: RAM+swap
(`TEAM_MIN_TOTAL_MB`, default 512 MB), MemAvailable (`TEAM_MIN_AVAIL_MB`, default 1024 MB), **disk** swap free
(`TEAM_MIN_FREE_SWAP_MB`, default 1024 MB), or the disk/inode leg below. zram MUST be excluded from the swap floor
(its pages live in RAM); zram occupancy above `TEAM_ZRAM_WARN_PCT` (default 85) is a warning only.

The disk/inode leg SHALL judge, before any window is opened and for `--print` as well, the free bytes and the free
inodes of the filesystems the worker will write to: the temp root — **the path the one resolver returns**, not a
default computed here (`verification`'s requirement `One resolution decides every temp path, and it says how it
decided`) — and the worktree filesystem
(the agent's worktree for a dispatch; the worktrees root `TEAM_WORKTREES_DIR` where no target is resolved). It
SHALL refuse when the free bytes are below `TEAM_TMP_MIN_FREE_MB` (default 1024) or — only when the filesystem
reports an inode table — when the free inodes are below `TEAM_TMP_MIN_FREE_INODES` (default 100000); a
non-numeric threshold falls back to its default, and `0` disables that leg, the same escape shape as
`TEAM_MIN_AVAIL_MB=0`. The refusal MUST name the path, the resolution source the resolver reported for it, the
measured figures, the threshold crossed and a
`修法：<command>` line — for the temp root the ownership-proven
`bash skills/teamsmith/tests/tmp-hygiene.sh --status`, then `--sweep`; for the worktree filesystem, freeing that
path — and MUST print the explicit override (`TEAM_TMP_MIN_FREE_MB=0` / `TEAM_TMP_MIN_FREE_INODES=0`).

Before the headroom is judged, the leg SHALL refuse a dispatch whose temp root cannot be used: an explicitly
selected root (`TEAM_TMP_ROOT` from the contract, or `TMPDIR`) that does not exist, is not a directory, or is not
writable is a blocking finding that names that path, its source and the `修法：` line (create the directory, fix its
mode, or select a usable root) — the dispatch MUST NOT proceed and MUST NOT silently use another root. A resolved
**default** root that does not exist yet is not a refusal: the leg SHALL judge its nearest existing ancestor, and
the capacity line SHALL name both the resolved path and the ancestor it measured. The lock's filesystem is
deliberately not judged here: a full `/tmp` can stop a gate from taking its lock, but it MUST NOT refuse a
dispatch, so that leg is a warning on `team doctor`, not a dispatch floor.

A figure that cannot be read (`df` fails, a column is missing or non-numeric) and a filesystem that does not
report an inode table SHALL NOT refuse and SHALL NOT warn: that leg is not judged, no number is invented for it,
and the visible reading says the figure could not be read. When both paths resolve to one filesystem it SHALL be
judged once. The measurement MAY be replaced by a fixture (the `TEAM_MEMINFO_FILE` idiom) through
`TEAM_DISK_STATS_FILE` — rows `path<TAB>total_kb<TAB>avail_kb<TAB>itotal<TAB>ifree`, longest matching path prefix
wins, a path with no row is unreadable — so the leg is testable without a second filesystem.

The two thresholds and the fixture seam SHALL be rows of the project contract's schema (the `memory-and-deps`
`team_config_schema()` table): `TEAM_TMP_MIN_FREE_MB` class `apply`, kind `mb`, default `1024`;
`TEAM_TMP_MIN_FREE_INODES` class `apply`, kind `int`, default `100000`; both in the `delivery` group carrying the
`0` danger note their sibling floors carry, and `TEAM_DISK_STATS_FILE` a `refuse` test-knob row. The escape MUST be
reachable through the audited writer — `team config set <KEY> 0 --allow-danger` writes the contract, leaves its one
`result=ok` audit line and needs no hand-edit — and the `0` behind it SHALL keep the meaning the environment form
has today (that leg off, the other still judged).

When the floor passes, `team dispatch` SHALL print one capacity line carrying the measured readings — the RAM/swap
figures it judges plus, for each judged filesystem, its path, its resolution source where it is the temp root, and
its available bytes and free inodes — in the
pre-launch phase and in `--print`.

#### Scenario: Low free disk swap refuses the dispatch

- **GIVEN** `TEAM_MEMINFO_FILE` points at a fixture with 8000 MB MemAvailable and 300 MB free disk swap
- **WHEN** `team dispatch dev T1.1 <brief>` runs
- **THEN** it exits non-zero and the reason names the free disk swap
- **AND** the same command with `TEAM_MIN_FREE_SWAP_MB=0` no longer refuses for that reason

#### Scenario: zram pages are not counted as headroom

- **GIVEN** `TEAM_SWAPFILE_PATH` points at a fixture whose free swap comes from `/dev/zram0` only
- **WHEN** `team ps` prints the capacity line
- **THEN** the disk-swap figure it uses for the floor is 0, and zram is reported separately as a warning

#### Scenario: A full temp root refuses the dispatch with its figures and its fix

- **GIVEN** `TEAM_DISK_STATS_FILE` gives the temp root 120 MB free of 15 GB with 40000 free inodes, and its row for
  the worktree is above both floors
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** it exits non-zero, names the temp root path, the free bytes and free inodes the fixture holds, and the
  thresholds they crossed, and prints a `修法：` line carrying `tmp-hygiene.sh --sweep`
- **AND** the same command with `TEAM_TMP_MIN_FREE_MB=0 TEAM_TMP_MIN_FREE_INODES=0` no longer refuses for that
  reason

#### Scenario: Plenty of disk allows the dispatch and prints the readings

- **GIVEN** the fixture holds 5 GB free and 2900000 free inodes for both the temp root and the worktree
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** it exits 0 and its capacity line names both paths with those measured availabilities and inode figures

#### Scenario: An unreadable filesystem is silent and never refuses

- **GIVEN** the fixture holds no row for the temp root while the worktree row is above both floors
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** it exits 0, no refusal or warning names a disk shortfall, and the capacity line does not print a number
  for the temp root (it says the figure could not be read)

#### Scenario: A filesystem without an inode table is judged on bytes only

- **GIVEN** the worktree row reports `itotal=0` with 5 GB free
- **WHEN** the dispatch runs
- **THEN** it exits 0 and the capacity line prints no inode figure for that filesystem
- **AND** with the same row's free bytes below the floor, the refusal names the bytes threshold and not the inode
  threshold

#### Scenario: The floor's escape hatch is reachable through the audited writer

- **GIVEN** a fixture contract that does not carry `TEAM_TMP_MIN_FREE_MB`, and a `TEAM_DISK_STATS_FILE` whose
  temp-root row is below the 1024 MB floor while its inode figure is above the inode floor
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs, then
  `team config set TEAM_TMP_MIN_FREE_MB 0 --allow-danger --yes` runs, then the same dispatch runs again
- **THEN** the first dispatch exits non-zero for the free-bytes floor, the write exits 0 and leaves the contract
  parseable with exactly one `result=ok` line in the config audit log, and the second dispatch exits 0 with that
  leg off while the inode leg is still judged

#### Scenario: The floor judges the resolved root, never a path it computed itself

- **GIVEN** a resolved temp root on a roomy filesystem and a `TEAM_DISK_STATS_FILE` whose row for the platform's
  `/tmp` is far below the floor
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** it exits 0, the capacity line names the resolved root and its source, and no refusal names `/tmp`
- **AND** with the fixture-mode shadow that points the floor back at the fixed `/tmp`, the same input refuses and
  names `/tmp` — so the check judges which path the floor read

#### Scenario: An unusable selected root is refused by name

- **GIVEN** a contract whose `TEAM_TMP_ROOT` names a path that does not exist, and then one that exists without
  write permission
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** it exits non-zero, names that path and its source, says why it is unusable and prints the `修法：` line,
  and it did not substitute the platform default

#### Scenario: A default root that does not exist yet is judged through its ancestor

- **GIVEN** the resolver's disk-backed default, with the directory absent and its parent's filesystem above the
  floors
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** it exits 0, the capacity line names the resolved default path, says it does not exist yet, and names the
  ancestor whose filesystem was measured

### Requirement: Model concurrency limits are enforced before dispatch

`team dispatch` SHALL refuse to start a worker when the number of running agents on the same model has reached the
limit set in `TEAM_MODEL_LIMITS` (`<provider>/<model>=<n>`, `*` wildcards supported, `0` = unlimited) and MUST name
the model, the limit and the current count when judgeable. The input SHALL be the actual resolved launch model, including an explicit override or a recovered assignment. Only proven-live worker seats count; PM, dead/exited/absent panes do not. Replacing the target seat counts it once after replacement, not both the old and new launch. Exact rules precede wildcard rules; wildcard groups count their other matching workers, and the strictest matching positive wildcard limit applies. Unmatched models and 0 remain unlimited. For a target with an applicable positive limit, a proven-live peer in this project whose complete committed model identity is missing, legacy, incomplete or malformed SHALL make admission unjudgeable and refuse, in preview and real calls even with `--force`. Such a peer cannot be excluded from an exact/wildcard group or counted as zero by guessing from a partial model field, future category policy or retired seat presets. The diagnostic SHALL name target model/rule/limit, the unknown peer and record defect, distinguish known occupancy from unknown occupancy, and print a project-local correction route: explicitly fresh-dispatch that peer with a valid brief, or explicitly stop only that named project's worker through the existing lifecycle command before retrying. No automatic cleanup, record fabrication or other-project operation is allowed. A target being replaced is excluded from the old peer set and counted once at its known planned model. A positive clean dead/exited/absent determination excludes a peer regardless of missing model identity; PM never enters this set. If the actual target has no positive limit under the existing exact/wildcard/0 rules, unknown peers do not create a model-budget refusal. No automatic downgrade or cross-model retry is permitted. Final worker admission counts and launch-to-proof publication SHALL be serialized across seats so concurrent accepted previews cannot oversubscribe a limit.

#### Scenario: The limit is reached

- **GIVEN** `TEAM_MODEL_LIMITS='kimi-coding/k3=1'` and one running agent already on `kimi-coding/k3`
- **WHEN** a second dispatch on the same model runs
- **THEN** it exits non-zero and prints the model, the limit and the running count

#### Scenario: Zero means unlimited

- **GIVEN** `TEAM_MODEL_LIMITS='kimi-coding/k3=0'` and one running agent on that model
- **WHEN** another dispatch on the same model runs
- **THEN** the model guard does not refuse the dispatch

#### Scenario: Actual model, wildcard group and replacement determine the count
- **GIVEN** a category policy different from the assigned/explicit model, an exact rule and overlapping wildcard rules, one proven-live peer, stopped/dead/absent peers and a live PM
- **WHEN** overrides, assignment recovery and same-seat replacement are checked at their applicable limit
- **THEN** count/diagnostic use actual model, exact priority or strictest shared wildcard positive limit, count a replaced target only once, exclude stopped peers and PM, and refuse a full group before state changes

#### Scenario: Two seats cannot claim the same final slot
- **GIVEN** an applicable worker limit of one and two concurrent dispatch attempts on different seats
- **WHEN** both pass their initial reads with zero live workers
- **THEN** final admission/proof is serialized; one proven-live launch succeeds, the other reports the new count and refuses without window/assignment/board changes

#### Scenario: A live unknown-model peer blocks limited admission
- **GIVEN** target strong model limit 1 and another worker proven live by current PID/nonce evidence, but with missing, legacy, incomplete or malformed model assignment in equivalent fixtures
- **WHEN** exact-rule and positive-wildcard target admission run as preview and real dispatch, with and without force
- **THEN** each refuses before effects, names that peer and record defect plus target rule/limit, reports model occupancy unjudgeable rather than count 0/pass, gives a concrete project-local fresh takeover or named-worker teardown route, and does not infer a model from partial/retired/future policy

#### Scenario: Unknown peer identity does not make dead workers or PM occupy slots
- **GIVEN** the preceding fixture, then equivalent fixtures where the peer is positively stopped/dead/exited/absent or is the PM
- **WHEN** limited admission is checked
- **THEN** the live unknown worker blocks, while each non-worker/non-live control occupies no slot; an explicitly authorized local stop of the named worker followed by retry clears the unknown-occupancy blocker without deleting its worktree/branch/history or changing other projects
- **AND** an exact 0 or unmatched unlimited target does not fabricate an occupancy count or acquire a budget blocker merely because a live peer's model is unknown

### Requirement: One task branch per task

With the default `TEAM_BRANCH_MODE=task`, each task SHALL run on `<TEAM_TASK_BRANCH_PREFIX>/<ID>-<slug>` cut from the
protected branch; the PM creates the worktree and branch with git, and `dispatch` only checks the state (it never
switches or rebases anything itself).

The branch a task must run on SHALL have one declared name, resolved in this order: `dispatch`'s `--branch <name>`
argument, else the brief's `branch:` line when present, else the derivation from the task's title. `team dispatch`
SHALL print the resolved name and the source it came from (`--branch`, the brief's `branch:` line, or the title)
before the launch — for `--print` as well — together with the exact `git -C <worktree> switch …` command when the
worktree is not already on it. `team task` SHALL write the task's derived name into the brief as its `branch:`
line, so the name is visible before any worktree exists and a later title change does not move it.

`--branch <name>` SHALL be accepted (the help line prints it), and a name that does not belong to this task —
anything other than `<prefix>/<ID>-<slug>` in task-branch mode, or `agent/<agent>` in agent mode — SHALL be
refused before any window is opened. When `--branch` is given, the worktree MUST be on exactly that name: another
branch — even one of the same task — is refused naming both and the fixing command, because the explicit
declaration wins. Without `--branch`, the worktree check stays a check: it refuses a worktree parked on **another
task's** branch (naming that branch, the required one and the fixing command) and SHALL proceed when the worktree
is on **this task's** branch even if its slug differs from the resolved name, printing both names — the branch
still belongs to the task, and the slug is a display detail, not the identity of the work.

#### Scenario: The branch identity is visible

- **GIVEN** a dispatched task `T1.2` in task-branch mode
- **WHEN** `team roster` runs
- **THEN** the agent's row shows the branch its worktree is on (`task/T1.2-*`) next to the task recorded for it
- **AND** `team status T1.2` prints that same row together with the task's board row and its report path

#### Scenario: A dirty worktree blocks a branch switch

- **GIVEN** `dev`'s worktree has uncommitted changes from `T1.0` and the next task is `T1.1`
- **WHEN** `team dispatch dev T1.1 <brief>` runs
- **THEN** the dispatch is refused rather than silently switching to the new task's branch

#### Scenario: A worktree parked on another task's branch is refused

- **GIVEN** `dev`'s worktree is checked out on `task/T8.8-other` and the dispatch is for `T1.1`
- **WHEN** `team dispatch dev T1.1 <brief>` runs
- **THEN** it exits non-zero, names that branch and the required `task/T1.1-*`, and prints the
  `git -C <worktree> switch <branch>` command that fixes it
- **AND** no dispatch happens, and the same task resumed on an earlier slug of its own branch stays allowed

#### Scenario: A same-task branch with another slug is accepted, not refused

- **GIVEN** `dev`'s worktree is checked out on `task/T1.1-legacy`, which belongs to `T1.1`, while the resolved
  name would be `task/T1.1-first`, and no unfinished task is recorded for `dev`
- **WHEN** `team dispatch dev T1.1 <brief>` runs
- **THEN** it proceeds and prints both names (the checked-out one and the resolved one)
- **AND** the pre-change shape is its red side: the same fixture was refused with
  `✗ … 停在不属于本任务（T1.1）的分支上` (measured)

#### Scenario: The resolved name and its source are printed

- **GIVEN** a brief whose header carries `branch: task/T1.1-first` while the title would derive
  `task/T1.1-second`
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** the output names `task/T1.1-first` and states it came from the brief's `branch:` line
- **AND** with the `branch:` line removed, the output names the title-derived name and states it came from the
  title

#### Scenario: A generated brief carries its branch

- **WHEN** `team task T1.1 --title "first task" --agent dev` runs in an initialised project
- **THEN** the brief header carries a `branch:` line equal to the name `team dispatch` derives for that title
- **AND** renaming the task's title afterwards leaves that line and the dispatch's expectation unchanged

#### Scenario: `--branch` names the expected branch for this task

- **GIVEN** `dev`'s worktree is checked out on `task/T1.1-pm-named`
- **WHEN** `team dispatch dev T1.1 <brief> --branch task/T1.1-pm-named --print` runs
- **THEN** it is not refused, and the printed plan names that branch and its `--branch` source

#### Scenario: A declared `--branch` is not silently swapped for another same-task branch

- **GIVEN** `dev`'s worktree is checked out on `task/T1.1-legacy` while the dispatch declares
  `--branch task/T1.1-pm-named`
- **WHEN** `team dispatch dev T1.1 <brief> --branch task/T1.1-pm-named` runs
- **THEN** it exits non-zero, names both branches and prints the `git -C <worktree> switch task/T1.1-pm-named`
  command that fixes it, and opens no window

#### Scenario: `--branch` from another task is refused

- **GIVEN** `--branch task/T9.9-other` for a dispatch of `T1.1`
- **WHEN** `team dispatch dev T1.1 <brief> --branch task/T9.9-other` runs
- **THEN** it exits non-zero, names the branch, the task and the accepted shape (`task/T1.1-*`), and opens no
  window

### Requirement: A dispatch proves the agent started, or fails loudly

`team dispatch` SHALL report success only when the window harness recorded **this round's** launch proof: the file
`state/dispatch-<agent>.spawn` MUST begin with the nonce minted for this attempt and the pane shell's pid, so a
record left behind by an earlier round never counts. "The harness came up" MUST NOT be reported as "the agent is
running": the agent's exit MUST be read from the event file `state/dispatch-<agent>.exit`, written by the harness
after the agent returns and carrying the same nonce, never from sampling the pane. When no proof arrives the
dispatch SHALL retry once, kill the leftover window (no half-started window may outlive the failure) and exit
non-zero naming the missing evidence. On the custom-adapter path an agent that exits non-zero within
`TEAM_DISPATCH_ALIVE_SEC` (default 1 s) SHALL fail the dispatch with the real `exit=<code>` and MUST leave
`state/dispatch-<agent>-launch-failed.log` holding the rendered command, the resolved binary, the exit code and the
window tail, without writing a task record; the built-in Pi path keeps its older contract, where a short-lived
`TEAM_PI_BIN` is reported honestly instead of failing the dispatch. A successful launch SHALL atomically publish the complete versioned assignment described by this capability; a failed attempt leaves the previous assignment byte-identical and cannot advertise success. Launch evidence and failed diagnostics remain separate from committed assignment state. Why each piece is evidence and not inference:
`references/agent-adapters.md` §3 and `references/troubleshooting.md`.

#### Scenario: A wedged window is a failure, not a success

- **GIVEN** a tmux whose `new-window` returns success but never runs the command (the process wedges before reading
  its input)
- **WHEN** `team dispatch dev T1.1 <brief>` runs
- **THEN** it exits non-zero, states that the start could not be confirmed instead of printing a success line, and
  retries exactly once
- **AND** the leftover window is really killed, so the window's final state is "does not exist"

#### Scenario: A stale exit record is not this round's evidence

- **GIVEN** `state/dispatch-dev.exit` holds a record from an earlier dispatch whose nonce is not this round's
- **WHEN** the agent of this round is still running
- **THEN** the dispatch does not report that the agent already exited, and only an exit record carrying this
  round's nonce yields `exit=<code>`

#### Scenario: The exit code comes from the event file, not from the pane

- **GIVEN** a built-in Pi fixture whose CLI exits 3 right after the launch proof
- **WHEN** `team dispatch dev T1.1 <brief>` runs
- **THEN** the dispatch still reports success (the launch proof is real) and states the observed exit code 3 and
  that the agent has already exited
- **AND** `state/dispatch-dev.exit` exists and carries this round's nonce and that code

#### Scenario: An adapter that exits non-zero fails the dispatch with diagnostics

- **GIVEN** a `TEAM_AGENT_CMD` whose CLI prints an error and exits 7
- **WHEN** `team dispatch dev T1.1 <brief>` runs
- **THEN** it exits non-zero, prints `exit=7`, and names `state/dispatch-<agent>-launch-failed.log`
- **AND** that file holds the rendered command, the resolved binary, the exit code and the CLI's own error text
- **AND** no task record is written for the failed dispatch

### Requirement: A dispatch refuses a session the model's window cannot hold

When a dispatch would resume an existing session, `team dispatch` SHALL compare the session's estimated size
(JSONL bytes ÷ 4 — a deliberately coarse estimate) against the actual resolved launch model's context window and MUST refuse to
start when the estimate exceeds it, naming the session file, the estimate and the window. `--fresh` (a new,
uniquely identified session id) and `--allow-overflow` (an explicit, loud override) SHALL be the two ways through, and the
guard MUST also run for `--print` so no window is planned around a session that cannot fit. The window SHALL be
resolved from `TEAM_MODEL_WINDOWS` (`<provider>/<model>=<tokens>`, matching either the full name or the bare model
name) first and from the model catalogue second; when neither resolves it, the guard MUST use the conservative
threshold `TEAM_SESSION_WARN_TOKENS` (default 200000) and say that the window could not be resolved. `team roster`
and `team ps` SHALL show the estimate next to the model as `used/window`. The measured file SHALL match the committed assignment SID and worktree, not the seat base SID or latest neighboring session. Displays SHALL stat that file on each read; `sid_bytes` is only a launch snapshot. A known fresh SID with no file yet reads 0; missing/untrusted assignment identity reads unavailable, not a fabricated 0. Model-change restrictions still apply even for a wider window and cannot be bypassed by `--allow-overflow`. Why reuse is the dangerous case (a
361k-token session under a 272k window wedges while `roster` still shows a running agent): `references/protocol.md`.

#### Scenario: A big session with a small-window model is refused

- **GIVEN** a session whose file size estimates ~400k tokens and a model `sub2api/gpt-5.6-sol` with a 272000-token
  window
- **WHEN** `team dispatch dev T1.1 <brief> --model sub2api/gpt-5.6-sol` runs
- **THEN** it exits non-zero, names the estimate and `272000`, explains the estimate (`JSONL bytes ÷ 4`) and offers
  both `--fresh` and `--allow-overflow`
- **AND** the same command with `--print` is refused by the same guard before printing a plan

#### Scenario: A wider window may reuse the same session

- **GIVEN** the same session and the committed assignment model whose window is larger than the estimate
- **WHEN** the dispatch resumes that same assigned model
- **THEN** it proceeds and reuses the same session id

#### Scenario: An unresolvable window falls back to the conservative threshold, and says so

- **GIVEN** a model that neither `TEAM_MODEL_WINDOWS` nor the model catalogue resolves, and a session larger than
  `TEAM_SESSION_WARN_TOKENS`
- **WHEN** the dispatch runs
- **THEN** it exits non-zero and says the window could not be resolved, printing the conservative threshold it used

#### Scenario: `--fresh` and `--allow-overflow` are the two explicit ways out

- **GIVEN** the over-large session of the first scenario
- **WHEN** the dispatch runs with `--fresh`
- **THEN** it proceeds with a new, uniquely identified session id, so the reused history is not what the agent loads
- **AND** with `--allow-overflow` it proceeds under a loud warning that the over-large session was explicitly
  allowed, instead of passing silently

#### Scenario: `TEAM_MODEL_WINDOWS` overrides the catalogue

- **GIVEN** `TEAM_MODEL_WINDOWS` that gives the selected model a window larger than the estimate
- **WHEN** the dispatch runs
- **THEN** the guard accepts the session even though the catalogue would have refused it

#### Scenario: roster and ps show the estimate against the window

- **GIVEN** the same over-large session and a configured window of 272000
- **WHEN** `team roster` and `team ps` run
- **THEN** both show the agent's estimate as `400k/272k`, and `roster` explains that the figure is
  "estimated tokens / model window"

### Requirement: A verification seat is never dispatched implementation work

`team dispatch` SHALL refuse to start implementation work for the project's verification seat — the agent named by
`TEAM_VERIFY_SEAT`, so a project that reserves a differently named seat is covered instead of being silently
unprotected. The brief runs implementation when its `phase:` is `apply`, or when its `phase:` is undeclared (no
line, `-`, or a value outside `explore|propose|apply|verify|archive`) and its `grant:` names at least one
implementation path. A `grant:` entry counts as an implementation path unless it is `docs/team`, `openspec`, or lies
under `docs/team/` or `openspec/`; the refusal MUST print the entries it read that way, so a false positive is
visible instead of silent. The declared phases `explore`, `propose`, `verify` and `archive`, and an undeclared phase
whose `grant:` names only `docs/team/`/`openspec/` paths (or has no `grant:` line), MUST proceed.

The refusal MUST name the seat, the verification row of `docs/team/OWNERSHIP.md` (the boundary the seat may not
cross) and two ways out — dispatch the work to a seat that may implement, or keep the seat and make the task
verification-only (`phase: verify`) — MUST come before any window is opened and for `--print` as well, and MUST NOT
change the task's board status. `--force` MUST proceed with a warning and append exactly one audit line to
`state/watchdog.log` naming the task, the seat and the signal that triggered the guard (an `apply` phase or the
implementation paths); `--print` writes no audit line. Why the seat's independence includes not implementing, and
which work stays allowed: `verification#The verification seat does not implement` and `references/protocol.md` §5b.

#### Scenario: Apply work for the verification seat is refused

- **GIVEN** a brief with `agent: verify` and `phase: apply`, and a board row for its task
- **WHEN** `team dispatch verify T1.1 <brief>` runs
- **THEN** it exits non-zero, names `docs/team/OWNERSHIP.md`, the seat and both ways out
- **AND** it requests no tmux window and leaves the task's board row unchanged

#### Scenario: `--print` refuses the same brief

- **WHEN** `team dispatch verify T1.1 <brief> --print` runs on the same brief
- **THEN** it exits non-zero and prints no prompt

#### Scenario: An undeclared phase with implementation grants is refused, and says why

- **GIVEN** a brief with `agent: verify`, no usable `phase:` value and
  `grant: skills/teamsmith/scripts/lib/cmd-agents.sh · scripts/lib/common.sh · extension/team-bg.ts`
- **WHEN** `team dispatch verify T1.1 <brief>` runs
- **THEN** it exits non-zero, prints those three entries as the implementation paths it read, and states that the
  phase was undeclared

#### Scenario: Ledger and reconnaissance work proceeds without a phase

- **GIVEN** a brief with `agent: verify`, no usable `phase:` value and
  `grant: docs/team/reports/V1-verify.md · openspec/changes/alpha/`
- **WHEN** `team dispatch verify V1 <brief> --print` runs
- **THEN** it proceeds and reports no implementation path

#### Scenario: A seat that may implement is not affected

- **GIVEN** the apply brief of the first scenario with `agent: dev` instead
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** it proceeds — the guard is about the seat, not about the `apply` phase

#### Scenario: `--force` proceeds with exactly one audit line

- **GIVEN** the apply brief of the first scenario
- **WHEN** `team dispatch verify T1.1 <brief> --force` really starts the worker (the record-only tmux shim the
  smoke suite uses)
- **THEN** it proceeds with a warning naming the seat and the task, and `state/watchdog.log` gains exactly one line
  naming them
- **AND** the same command with `--print` writes no audit line

### Requirement: An agent window outlives its pane and keeps a bounded scene

`team dispatch` and `team resume` SHALL create the window they dispatch into with tmux's
`remain-on-exit` enabled **before** that window's command can exit: the window is created holding a
placeholder command, the option is set and read back, and only then does the real harness take the
pane. The option SHALL be enabled for the windows `dispatch`/`resume` create and MUST NOT be added to
the PM window or to the pulse window — their shape is unchanged — while the draft window keeps the
setting it already has. When the pane's process exits for any reason, a signal included, the window
SHALL remain with `pane_dead=1`, its last output SHALL stay readable through `tmux capture-pane` on
that window read **with its scrollback** (`-S -`; the visible screen alone can lose the last line —
measured), and tmux's exit evidence (`pane_dead_status`, `pane_dead_signal`, `pane_dead_time`)
SHALL be readable from it. Retention SHALL be bounded without a timer: at most one retained pane per
seat window (the seat's next `dispatch`/`resume` replaces it, after capturing its scene), the retained
scrollback stays bounded by the host's `history-limit` (a session-wide option this change neither
raises nor narrows), and the copy the tool captures or prints is bounded by `TEAM_AGENT_SCENE_LINES`
(default 40; a non-numeric value falls back to the default). A live seat SHALL be unaffected by the
option: the launch proof, the exit-event file and the recorded-task semantics stay exactly as
`dispatch` defines them. Reading a retained pane — the four seat conditions, where the scene comes
from, what `status=`/`signal=` mean, and why the PM window deliberately has no retention — is
documented in `skills/teamsmith/references/troubleshooting.md` §11b.

#### Scenario: A killed pane leaves a readable corpse instead of an empty window list

- **GIVEN** a dispatched seat `<agent>` whose window was created by `team dispatch`, holding a fixture
  agent that printed a marker line which has appeared in the pane (polled for, not assumed)
- **WHEN** the pane's process group is killed with SIGKILL and then
  `tmux list-panes -t <session>:<agent> -F '#{pane_dead} #{pane_dead_signal}'` and
  `tmux capture-pane -p -S - -t <session>:<agent>` are read
- **THEN** the window still exists, `pane_dead` is `1`, `pane_dead_signal` is `9`, and the capture
  still contains the fixture agent's marker line
- **AND** `tmux kill-window -t <session>:<agent>` still removes it (the retained window is not a
  window that cannot be cleaned up)

#### Scenario: The option is on for agent windows only, and a normal exit keeps its meaning

- **GIVEN** a project whose PM window exists (started with `team up`) and one dispatched seat
- **WHEN** the option is read from both windows and the fixture agent of a second seat exits `0`
- **THEN** the agent window's `remain-on-exit` reads `on`, while the PM window carries no
  window-level setting for it (its effective value stays tmux's default, `off`)
- **AND** the exited agent's window still exists with a live pane (no `pane_dead`), `team roster`
  reports it as the exited condition rather than the dead one, and `team resume --agent <agent>`
  starts the same recorded task again leaving exactly one window for that seat

### Requirement: A dead pane is never a live seat, and reuse keeps its evidence

A pane whose `pane_dead` is `1` MUST NOT be treated as a live seat or as a message delivery target.
The fallback itself is `notify-and-inbox`'s (*Messages to a stopped agent fall back to the inbox*);
what this requirement fixes is the evidence that decides it, because with a retained corpse the
foreground command name can still look like a running CLI and tmux's `send-keys` returns success into
a dead pane while the text reaches nothing. The key-sending paths (`team say`, and a `team notify`
knock against that seat) SHALL therefore decide on the pane being dead, MUST NOT report delivery to
it, and SHALL leave the recipient's message durable in `docs/team/inbox/<agent>.md` while the output
names the seat as dead together with its exit evidence when that evidence is known. Before `dispatch`,
`dispatch --fresh` or `resume` replaces a dead pane's retained window, the tool SHALL capture the pane
into `state/dispatch-<agent>-pane-dead.txt`, holding the seat, the window, the timestamp, the exit
evidence and the last `TEAM_AGENT_SCENE_LINES` lines of the scene, and the dispatch output SHALL say
the previous pane is dead instead of the wording used when a live round is being interrupted. Reuse
SHALL remain a reuse: those three commands over a dead-pane seat leave exactly one window for the
seat, and the ordinary launch-proof rules are unchanged (this round's nonce decides; a record left by
a previous round is not evidence for this round). `teardown --agent` SHALL remove the retained window
like any other.

#### Scenario: A message to a dead seat is queued durably, never reported as delivered

- **GIVEN** a seat with an unfinished recorded task whose pane is dead (`pane_dead=1`,
  `pane_dead_signal=9`) and whose last screen holds a marker line
- **WHEN** `team say <agent> "P49 dead-pane probe"` runs
- **THEN** the output contains no delivered confirmation and names the seat as dead with `signal=9`
- **AND** `docs/team/inbox/<agent>.md` gained the `P49 dead-pane probe` line, and the dead pane's
  screen is byte-identical to what it was before the command

#### Scenario: Reuse captures the scene before it replaces the corpse, and stays one window

- **GIVEN** the dead-pane seat of the previous scenario with at least three marker lines on its
  retained screen and `TEAM_AGENT_SCENE_LINES=3`
- **WHEN** `team dispatch <agent> <ID> <brief>` (and then, in an equivalent fixture,
  `dispatch <ID> --fresh` and `resume --agent <agent>`) runs
- **THEN** `state/dispatch-<agent>-pane-dead.txt` exists before the window is replaced, carries the
  exit evidence and at most three scene lines including the fixture's marker line
- **AND** the output states that the previous pane was dead, exactly one window exists for that seat
  afterwards, its `remain-on-exit` is `on`, and the normal launch proof for the new round holds
- **AND** `team teardown --agent <agent>` removes that window, after which `team roster` reports the
  seat as having no window

### Requirement: A brief names at most one change id

The brief header's `change:` line SHALL carry exactly one change id — a single token matching
`[A-Za-z0-9][A-Za-z0-9._-]*` — or `-` for a task that belongs to no change. A brief with more than one `change:`
line, or a value that is not a single token (a comma list, two whitespace-separated ids, an id plus `-`, an id with
trailing text), MUST be refused by `team dispatch` before any window is opened, and by `--print` as well, so no
printed plan looks right while the brief is wrong. The refusal MUST print the offending line and both accepted
forms, and MUST NOT change the task's board status.

The refusal's first line — the line that opens this field's diagnosis — SHALL carry both a legal example
(`change: <one id>`, or `change: -`) and the specific reason the value was refused, so one line, not two reads, is
enough: a comma or whitespace list is "more than one id"; trailing text after an id names the characters outside
the id; a second line is "two `change:` lines". When this is the only blocker, that line is the first line of the
refusal's output.

#### Scenario: Two change ids in one brief are refused

- **GIVEN** a brief whose header reads `change: alpha, beta` (and a second one reading `change: alpha beta`)
- **WHEN** `team dispatch dev T1.1 <brief>` runs
- **THEN** it exits non-zero, prints the offending line and the accepted forms (`one id` or `-`), and requests no
  tmux window

#### Scenario: A second `change:` line is refused

- **GIVEN** a brief with two `change:` lines (`alpha` and `beta`)
- **WHEN** `team dispatch dev T1.1 <brief>` runs
- **THEN** it exits non-zero and names both lines, instead of silently using the first one

#### Scenario: `--print` refuses the same brief

- **WHEN** `team dispatch dev T1.1 <brief> --print` runs on the two-id brief
- **THEN** it exits non-zero and prints no prompt

#### Scenario: One id, and `-`, are allowed

- **GIVEN** a brief whose header reads `change: alpha` and one whose header reads `change: -` (with a declared anchor)
- **WHEN** each dispatch runs with `--print`
- **THEN** neither is refused for its `change:` value and the printed prompt names the brief path

#### Scenario: A refused dispatch leaves the board alone

- **GIVEN** a board row `| T1.1 | … | todo |`
- **WHEN** the dispatch of the two-id brief is refused
- **THEN** `team board row T1.1` still reports `todo`

#### Scenario: Trailing text is named with an example on the first line

- **GIVEN** a brief whose header reads `change: panel（说明）` and a seat whose only blocker is this line
- **WHEN** `team dispatch dev P1 <brief>` runs
- **THEN** the first line of the output carries a legal example (`change: panel` or `change: -`) and names
  `（说明）` as text outside the change id
- **AND** the pre-change shape is its red side: the same fixture's first line was
  `拒绝派单：P1 的任务书 change: 行不合法（一个任务最多属于一个 change）`, which shows no example and blames the
  wrong reason (measured)

#### Scenario: A list's first line carries the example and the reason

- **GIVEN** a brief whose header reads `change: alpha, beta`
- **WHEN** `team dispatch dev P1 <brief>` runs
- **THEN** the first line of the output names `alpha, beta` as more than one id and carries `change: alpha` as the
  legal example

### Requirement: A change-less brief declares its spec anchor

In an OpenSpec project, a brief whose `change:` value is `-` (or whose header has no `change:` line) SHALL declare its anchor in one of two
forms: a non-empty `specs:` value naming a capability that resolves to `openspec/specs/<capability>/spec.md` — and,
when a `#<requirement>` name is given, a requirement heading in that file — or `anchor: none (infra)` followed by a
non-empty reason. `team dispatch` MUST refuse — before any window is opened, and for `--print` as well — when
neither form is present or malformed, or when a named capability or requirement does not resolve, MUST name both
accepted forms and the path it looked for, and MUST NOT change the task's board status. `--force` MUST proceed with
a warning and one audit line naming the task and the missing anchor.

#### Scenario: Neither form is refused

- **GIVEN** a brief with `change: -`, `specs: -` and no `anchor:` line
- **WHEN** `team dispatch dev T1.1 <brief>` runs
- **THEN** it exits non-zero, prints both accepted forms (`specs: <capability>#<requirement>` and
  `anchor: none (infra) — <reason>`), and opens no window

#### Scenario: `anchor: none` without a reason is refused

- **GIVEN** a brief with `change: -` and `anchor: none (infra)`
- **WHEN** the dispatch runs
- **THEN** it exits non-zero and says the reason after the marker is required

#### Scenario: An honest infra anchor proceeds

- **GIVEN** a brief with `change: -` and `anchor: none (infra) — CI runner environment and test portability`
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** it is not refused for this reason and prints no anchor warning

#### Scenario: A resolving requirement anchor proceeds

- **GIVEN** a brief with `change: -` and
  `specs: panel#The board page is a kanban over the board's states`
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** it is not refused and the printed prompt keeps the anchor line

#### Scenario: An unresolvable anchor is refused

- **GIVEN** a brief with `change: -` and `specs: no-such-capability#…`, and another with
  `specs: panel#A requirement that does not exist`
- **WHEN** each dispatch runs
- **THEN** it exits non-zero and names the `openspec/specs/…` path it looked in

#### Scenario: `--force` records the override

- **GIVEN** the anchor-less brief of the first scenario
- **WHEN** `team dispatch dev T1.1 <brief> --force` runs
- **THEN** it proceeds, warns that the anchor is missing, and appends exactly one line to `state/watchdog.log`
  naming the task and the missing anchor

#### Scenario: A generated OpenSpec task needs no placeholder repair

- **WHEN** the PM fills a resolving spec reference in a generated change-less OpenSpec brief
- **THEN** it reaches dispatch without also editing an unused anchor placeholder; a deliberately supplied `anchor: -` remains invalid even next to the reference

### Requirement: Two unfinished tasks of one change do not write the same delta file

`team dispatch` SHALL refuse to start a task whose delta targets intersect those of another unfinished task of the
same change. A brief's `deltas:` value SHALL be a comma-separated list of the change's capabilities whose delta
file the task will write, or `-` for a task that writes none; **when the `deltas:` line is absent, the task MUST be
treated as targeting every delta file of its change**. The refusal MUST name the sibling task, its board status, the
shared delta file(s) and both declarations, MUST NOT change any board status, and MUST come before any window is
opened (and for `--print` as well). `--force` MUST proceed with a warning and append exactly one audit line naming
both tasks and the shared file.

A malformed `deltas:` value MUST be refused before any window is opened, for `--print` as well. The refusal's
first line SHALL carry both a legal example (`deltas: <capability>, <capability>`, or `deltas: -`) and the reason
the value was refused: a separator the syntax does not accept (`·`, `;`, whitespace) MUST be named as such — and
not read as one long capability token — and a trailing comma MUST be named as an empty item.

#### Scenario: Two tasks declaring the same delta are refused

- **GIVEN** an unfinished sibling task `M1` of change `alpha` whose brief declares `deltas: panel`, and a new brief
  for `alpha` declaring `deltas: panel`
- **WHEN** `team dispatch dev M2 <brief>` runs
- **THEN** it exits non-zero and names `M1`, its board status, `openspec/changes/alpha/specs/panel/spec.md` and both
  declarations

#### Scenario: A task that writes no delta proceeds

- **GIVEN** the same sibling `M1` and a new brief for `alpha` declaring `deltas: -`
- **WHEN** `team dispatch dev M2 <brief> --print` runs
- **THEN** it is not refused, and the output states which declarations were compared

#### Scenario: A missing declaration is treated as the whole delta set

- **GIVEN** a sibling task of the same change whose brief has no `deltas:` line
- **WHEN** a new brief for that change declares `deltas: panel` (or has no `deltas:` line either)
- **THEN** the dispatch is refused, and the message says the missing line was read as "every delta file of the
  change"

#### Scenario: Different changes are never compared

- **GIVEN** an unfinished task of change `alpha` declaring `deltas: panel` and a brief for change `beta` declaring
  `deltas: panel`
- **WHEN** `team dispatch dev B1 <brief> --print` runs
- **THEN** it is not refused, because the two delta files live in different change directories

#### Scenario: A finished sibling does not block

- **GIVEN** a sibling task of the same change whose board status is `done`
- **WHEN** a new brief declaring the same delta is dispatched
- **THEN** it is not refused

#### Scenario: `--force` proceeds with one audit line

- **GIVEN** the conflicting pair of the first scenario
- **WHEN** `team dispatch dev M2 <brief> --force` runs
- **THEN** it proceeds, prints the shared file as a warning, and appends exactly one line to `state/watchdog.log`
  naming `M1`, `M2` and that file

#### Scenario: A malformed list's first line teaches the comma syntax

- **GIVEN** a brief whose header reads `deltas: panel · verification` and a seat whose only blocker is this line
- **WHEN** `team dispatch dev P1 <brief>` runs
- **THEN** the first line of the output carries a legal example (`deltas: panel, verification` or `deltas: -`) and
  names `·` as a separator the syntax does not accept
- **AND** the pre-change shape is its red side: the same fixture was refused with the whole value reported as one
  token (`deltas: 的值是 `panel · verification` —— `panel · verification` 不是 capability token`) and no example
  (measured)

#### Scenario: A trailing comma and a space list are named

- **GIVEN** a brief whose header reads `deltas: panel,` and one reading `deltas: panel verification`
- **WHEN** each dispatch runs
- **THEN** the first line of each refusal carries the legal example and names the trailing empty item / the
  whitespace separator as the reason

#### Scenario: The example shape really works

- **GIVEN** a brief whose header reads `deltas: panel, verification` and no conflicting unfinished sibling
- **WHEN** `team dispatch dev P1 <brief> --print` runs
- **THEN** it is not refused for its `deltas:` value

### Requirement: The roster changes only through an explicitly authorized registration

`team add-agent <agent> [--register] [--create|--no-install|--print]` SHALL be the
only CLI route that grows `TEAM_AGENTS`, and `team teardown --agent <agent> --register` the only one that shrinks
it. Both SHALL write through the project contract's one writer, with the roster key's value rule, its fingerprint
CAS and its audit (`memory-and-deps`: "The project contract has exactly one writer, and it preserves what it does
not change"), and `TEAM_AGENTS` SHALL keep class `refuse`. `team add-agent <agent>` for a seat the roster does not
carry and without `--register` SHALL exit 5, name the two routes that really work (hand-editing
`.pi/team/config.sh`, or re-running with `--register`), and MUST NOT open a window, create a worktree, write state
or touch the contract. `--register` for a seat the roster already carries SHALL be a visible no-op (exit 0, no
write, no audit line) — and, because the value rule is not waived by the no-op path, a roster whose current value
violates that rule (a hand-edited duplicate or an illegal token) SHALL instead exit 4 naming the offending token
before any worktree or state is touched. `team teardown --register` SHALL require `--agent` (`--all --register` is a usage error,
exit 2) and SHALL refuse a seat the roster does not carry (exit 5 naming the roster, nothing written). Both
entries SHALL accept `--fingerprint <sha256>` with `team config set`'s semantics, and their own read-modify-write
SHALL pass the fingerprint of the bytes they read. A seat name the roster's value rule refuses (whitespace, `/`,
`pm`) SHALL exit 4 **before any write** — the roster byte-identical and no `result=ok` line — never a written
roster with a later worktree failure. Seat registration SHALL NOT choose a model, pre-write a model/source/SID or overwrite an existing assignment. The retired `add-agent --model` flag SHALL exit 2 with a category-policy editing route before any write, even with `--register`. `team help`'s `add-agent` line SHALL print `--register`, `--create`, `--no-install` and `--print`, not `--model`, and `teardown`'s line SHALL print `--register`.

#### Scenario: `--register` grows the roster as one audited write

- **GIVEN** a fixture project whose roster line is `TEAM_AGENTS="dev verify"` among comments and other keys
- **WHEN** `team add-agent api --register --no-install` runs
- **THEN** it exits 0, `diff` shows exactly one changed line reading `TEAM_AGENTS='dev verify api'` (the
  writer's canonical single-quoted form), `bash -n`
  exits 0, and `<state>/config.log` gained exactly one `result=ok actor=cli` line naming `TEAM_AGENTS`
- **AND** the printed worktree step is the one `add-agent api --no-install` prints for a seat already in the roster

#### Scenario: The flagless refusal names two routes, and both work

- **GIVEN** the same contract and the sha256 recorded
- **WHEN** `team add-agent api` runs
- **THEN** it exits 5, the message carries `--register` and `.pi/team/config.sh`, the sha256 is unchanged, and no
  window, worktree or state record for `api` exists
- **AND** hand-editing the roster line to `TEAM_AGENTS="dev verify api"` makes `team add-agent api --no-install`
  print the worktree step instead of refusing — the hand edit is the second route, not a fallback that also fails

#### Scenario: Re-registering is a no-op and a stale fingerprint refuses

- **GIVEN** the contract of the first scenario after `api` joined, and its sha256
- **WHEN** `team add-agent api --register` runs again
- **THEN** it exits 0, prints that `api` is already in the roster, the sha256 is unchanged and `config.log` gained
  no line
- **AND** GIVEN a fingerprint read before another writer changed the file, `team add-agent api2 --register
  --fingerprint <stale>` exits 3, names the changed file, writes nothing and appends one `result=conflict` line

#### Scenario: Teardown removes a seat through the writer, and only on request

- **GIVEN** the same contract with `api` in the roster and `api`'s window and state present
- **WHEN** `team teardown --agent api --register` runs
- **THEN** the roster line reads `TEAM_AGENTS='dev verify'` with every other byte unchanged, one `result=ok`
  `actor=cli` line names `TEAM_AGENTS`, and the window/state cleanup of a plain `teardown --agent api` happened too
- **AND** `team teardown --agent api` (no flag) leaves the roster byte-identical (today's behaviour is the default),
  `team teardown --all --register` exits 2 without touching anything, and `team teardown --agent nosuch --register`
  exits 5 naming the roster with the sha256 unchanged; a name that is only a concatenation of two roster tokens
  (`api 1` where the roster carries `api` and `1`) is not a seat either — exit 5, byte-identical, no `result=ok`
  line (the pre-change membership test matched it across tokens and reported a successful removal of nothing)

#### Scenario: `--model` is the seat's configured model, not a per-run choice

- **WHEN** the retired `team add-agent dev --model vendor/m2 --no-install` runs
- **THEN** it exits 2, names `team config set-task-model` as the replacement policy route, writes no model or assignment, and opens no window

#### Scenario: A predictable model error writes nothing, and a retry completes

- **GIVEN** a recorded contract fingerprint and roster `dev verify`
- **WHEN** `team add-agent api --register --model vendor/m2` runs
- **THEN** it exits 2 before registration with contract/state/roster unchanged
- **AND** retrying without `--model` registers api with one roster audit and no model assignment

#### Scenario: The help lines print the register route

- **WHEN** `team help` runs
- **THEN** the `add-agent` line carries `--register`, `--create`, `--no-install` and `--print`, and the
  `teardown` line carries `--register`
- **AND** the pre-change lines are this check's red side: `add-agent` printed `[--model m]` (a flag the parser
  refused) and neither line mentioned registration at all

### Requirement: The printed route is a route that works

The project's correctness gate SHALL carry a route-sincerity walk (`bash skills/teamsmith/tests/routes.sh`, run by
the correctness gate's `smoke.sh` and runnable standalone) that judges the CLI's printed surface against the CLI's
real one:

- For every usage line of the help surface — the level-0 menu (`team help`), every level-1 group page and every
  level-2 command page (`help-surface#The help surface is a level-0 menu, a page per group and a page per command`
  defines the levels) — every `--flag` the line prints MUST be accepted by that command's own
  parser: the walk runs the command with that flag in a fixture project and fails, naming the command and the
  flag, when the parser answers with the tool's unknown-parameter refusal (for a command that only execs another
  program, the walk reads that program's own argument table instead — declared with the file and the reason). A
  flag only a sibling command accepts MUST NOT satisfy the line. A usage line the walk cannot attribute to a
  command and its flags MUST fail naming the line — an unparsable line is never skipped.
- The walk's working set SHALL come from the same command manifest the renderer reads (the single source
  `help-surface#The help surface is a level-0 menu, a page per group and a page per command` names), not from
  whatever text a rendered page happens to yield: for every command the manifest carries, every usage line it
  declares MUST be printed on that command's page and probed, and a command the CLI accepts while the manifest
  omits it MUST fail naming that command. Coverage is therefore "every command × every usage line it prints",
  and the walk SHALL print the number of commands and usage lines it judged. The pre-change walk read one prose
  block (`team help`) and judged 42 of the CLI's commands; a page's own usage line was not judged at all.
- For every command whose line prints at least one flag, an unknown flag (`--frobnicate-probe`) MUST be refused:
  a command that swallows unknown arguments fails naming the command. This is the walk's non-vacuity control —
  without it, a printed flag that is quietly ignored reads as accepted.
- For every schema note that names a `team` command, that command MUST resolve in the CLI, and the sentence's
  promise MUST really happen in the fixture through a declared promise probe; the set of keys needing a probe is
  derived from the schema, not from a hand-kept list, so a note naming a command with no probe fails naming the
  key, and a named command the CLI does not carry fails naming the key and the command. The probes assert
  effects, not exit codes: the roster's probe changes `TEAM_AGENTS` and writes its audit line, a category's probe
  writes the category token, the pulse window's probe makes the backend's recorded window call carry the key's value,
  and the model keys' probes make the next new task's rendered command carry the new model while same-task recovery keeps its assignment.
- For every refusal route the CLI prints (`修法：<command>` and `改行：<exact line>`), the walk SHALL apply the
  printed route in a fixture and re-run the command that refused. A clearing route — a `改行：` line, or a command
  that removes the condition (a `git switch`, a `git worktree add`) — MUST make that blocker disappear; an
  override route (`--force`, `--fresh`, a configuration knob) MUST be honored: the re-run proceeds under that
  route's own contract (its warning, and for a real launch its audit line), so a printed route can never be a
  line the tool itself refuses. A route that no longer clears its blocker, or is no longer honored, fails naming
  the family and the route. The families the walk exercises are declared in the walk itself (fixture → expected
  blocker → printed route kind → expected effect); a `修法：`/`改行：` family with no entry fails naming the
  family, so no printed route can go quietly unexercised. A `改行：` route is applied by writing that exact line
  into the brief header; a `修法：` route is applied by running it, inside the fixture, under the walk's recording
  `tmux` shim and its hard timeout.

The walk MUST NOT touch anything outside its own scratch fixtures: every command it runs runs in a fresh git
repository under `$TMPDIR` with a recording `tmux` shim first on `PATH`, `TEAM_MEETINGS_DIR` inside that fixture,
`stdin` from `/dev/null` and a hard timeout; it removes every directory it creates; it prints one line per usage
line, per probe and per refusal route (never a silent skip) and exits 0 only when every line, control, probe and
route is green. It prints one line per level and per page it judged, so a level that was never read is visible
as a missing group of lines rather than as silence.

The page-content controls for a column-zero command line, an undeclared command-page usage and an unread group
level SHALL use the same complete file judgement as this real walk: usage parser, continuation rules,
menu/group/command comparisons, attribution, page/level read state, `ok`/`finding` accounting and failure status.
The shared operations SHALL emit the findings and update the executing harness's `FIND`, not just return a value
for a caller to translate. The real walk SHALL invoke them in the current shell, preserve failure propagation at
its page/level call sites, and still render/read every real-manifest page before finishing level judgement.
A planned render job or empty file MUST NOT count as a page read. CLI claims, controls, promise probes and refusal
routes SHALL remain unchanged.

For exactly those three controls, the gate SHALL replace, not supplement or defer, each control's complete
nested `walk`. The column-zero and undeclared-usage controls SHALL each render the relevant single page with
the real damaged renderer and with the unmutated-tree renderer, then use that shared judgement. Each render
MUST exit 0 and produce a nonempty file. The negative result MUST carry the intended rule's finding, not another
rule's matching literal; each normal result MUST exit 0 without findings. The unread-group control SHALL judge
valid menu/command pages with no group read record, then with a valid group page restored; missing group MUST be
its sole negative finding. Real manifest-to-page wiring remains in the unshortened real walk. Missing files,
syntax errors, renderer failure or timeouts MUST NOT stand in for the expected named content failure.

These replacements SHALL run through the same script's explicit `bash skills/teamsmith/tests/routes.sh pages`
section. Executing non-FAST `mr_flips` SHALL unconditionally call that entry once, require child exit 0 and at
least the three distinct successful case-result lines `替代④`, `替代⑪`, `替代⑬`; a missing command, helper or
named case MUST fail, never skip. The sample itself SHALL fail if one of those named results is absent or failed.
Acceptance SHALL use that identical entry and environment scaffold; no independent runner, second parser,
product test mode, new smoke section or deletion-policing guard SHALL be introduced. Default/FAST/meta section
selection remains unchanged.

#### Scenario: The committed tree is green

- **WHEN** `bash skills/teamsmith/tests/routes.sh` runs on this tree, and the correctness gate runs
  `TEAM_SMOKE_FAST=1 bash skills/teamsmith/tests/smoke.sh </dev/null`
- **THEN** both exit 0, the walk prints one `ok` line per usage line it parsed, one per probe and one per refusal
  route (never a silent skip), and no `bad` line

#### Scenario: The field defect is caught, with the command and the flag named

- **GIVEN** a scratch tree whose `add-agent` help line incorrectly prints retired `[--model m]` while its parser refuses it with exit 2
- **WHEN** the walk runs against it
- **THEN** it exits non-zero and names `add-agent` and `--model`, and the other usage lines stay green

#### Scenario: A sibling command's flag does not satisfy the line

- **GIVEN** a scratch tree whose `add-agent` help line prints `[--fresh]` — a flag `dispatch` really accepts,
  `add-agent` does not
- **WHEN** the walk runs against it
- **THEN** it exits non-zero naming `add-agent` and `--fresh`

#### Scenario: A command that swallows unknown flags fails the control

- **GIVEN** a scratch tree whose `ps` parser no longer refuses unknown arguments (today's measured shapes are
  `version` and `meeting list`, which accept them and run)
- **WHEN** the walk runs against it
- **THEN** it exits non-zero naming `ps`

#### Scenario: A command-block line the walk cannot attribute is a failure

- **GIVEN** a scratch tree whose command block carries a line at column 0 that no command owns while it prints a
  flag (the pre-fix `board add|assign|set|row|ls … [--allow-dup]` shape — measured: `cmd-project.sh:32` is not
  indented, so an indentation-based parse would skip it and leave `--allow-dup` unjudged)
- **WHEN** the walk runs against it
- **THEN** it exits non-zero naming that line instead of skipping it

#### Scenario: A schema route naming a command that does not exist fails

- **GIVEN** a scratch tree whose `TEAM_GATES` note names `team frob off`
- **WHEN** the walk runs against it
- **THEN** it exits non-zero naming `TEAM_GATES` and `team frob`

#### Scenario: A schema note naming a command without a promise probe fails

- **GIVEN** a scratch tree whose schema gains a key whose note names `team config set-task-model` while no probe
  entry covers that key
- **WHEN** the walk runs against it
- **THEN** it exits non-zero naming the added key as a note that names a command without a promise probe, naming
  no other key

#### Scenario: A broken promise is a failure, not a warning

- **GIVEN** a scratch tree whose roster registration no longer changes `TEAM_AGENTS` (the write path is broken
  while the command still exits 0)
- **WHEN** the walk runs against it
- **THEN** it exits non-zero naming `TEAM_AGENTS`'s probe — the probes assert the effect, so a command that
  reports success without doing the sentence's work cannot pass

#### Scenario: The walk leaves the caller alone

- **WHEN** the walk finishes
- **THEN** no directory it created remains under `$TMPDIR`, the caller's project (`docs/team`, `.pi/team/state`,
  `git status`) is unchanged, and the real tmux session was never its target (every tmux call came from its shim)

#### Scenario: The new flag is a printed route like any other

- **GIVEN** the committed tree's `dispatch` usage line prints `--branch <name>` (the pre-change line did not, and
  the pre-change parser answered `✗ dispatch: 未知参数 --branch`, measured)
- **WHEN** the walk runs
- **THEN** the `dispatch` line's `--branch` claim is probed against the dispatch parser and stays green, and the
  sibling-flag and unknown-flag controls still hold

#### Scenario: A printed fix that stops clearing its blocker fails the walk

- **GIVEN** a scratch tree whose branch-refusal route prints a `git switch` to a branch that belongs to another
  task (the fixed command no longer clears the branch blocker)
- **WHEN** the walk runs against it
- **THEN** it exits non-zero naming the refusal family and that route, while the other families stay green

#### Scenario: Applying every printed route clears the composite refusal

- **GIVEN** the committed tree's composite clearing fixture (a malformed `change:` line, a malformed `deltas:`
  line and a worktree on another task's branch)
- **WHEN** the walk applies every `改行：` line and every clearing `修法：` command the refusal printed
- **THEN** the re-run of the same dispatch no longer reports any of those blockers

#### Scenario: An override route is honored, not just printed

- **GIVEN** the unfinished-previous-task family, whose printed route is the re-dispatch with `--force`
- **WHEN** the walk applies that printed route
- **THEN** the re-run proceeds under the override's own contract (the warning naming the task it overrides), and
  the walk records the family as honored instead of as cleared

#### Scenario: A printed route family with no walk entry fails

- **GIVEN** a scratch tree whose refusal prints a `修法：` route for a family the walk has no entry for
- **WHEN** the walk runs against it
- **THEN** it exits non-zero naming that family instead of skipping it

#### Scenario: A level-2 page's bad usage line is caught

- **GIVEN** a scratch tree whose level-2 `dispatch` page prints `--ghost-probe` (a flag `dispatch` refuses)
  while the menu's own `dispatch` line is clean
- **WHEN** the walk runs against it
- **THEN** it exits non-zero naming that page and `--ghost-probe` — the pre-change walk read only `team help` and
  stayed green here

#### Scenario: A command the manifest omits fails the coverage arm

- **GIVEN** a scratch tree whose command manifest drops `bg` while the CLI still accepts it
- **WHEN** the walk runs against it
- **THEN** it exits non-zero naming `bg`, and the other commands' lines stay green

#### Scenario: Every level is judged, not just the menu

- **WHEN** the walk runs on the committed tree
- **THEN** it prints an `ok` line for the menu, for each group page and for each command page it judged, its
  summary carries the number of commands and usage lines it judged, and the level-0 menu's own scale check runs

#### Scenario: The replacement controls still catch real renderer defects

- **GIVEN** separate scratch renderer copies with the original column-zero `board add <ID> [--allow-dup]`
  defect and undeclared `dispatch --ghost-probe` usage, and normal renderers from the unmutated tree
- **WHEN** each renders only its corresponding `help board` or `help dispatch` page and the shared complete
  file judgement used by the real walk reads it
- **THEN** all four render commands exit 0 with nonempty output; the damaged board's shared attribution finding
  contains `列 0 的行`, `无法归属` and that complete board line; the damaged dispatch's shared multiset-difference
  finding contains `dispatch`, `页与清单不一致`, `页上多出` and complete `dispatch --ghost-probe`
- **AND** the special `ghost-probe` literal finding alone cannot satisfy the dispatch case; both normal pages
  exit 0 without findings, and successful `替代④`/`替代⑪` results identify the retired controls without CLI probes;
  the real walk continues to probe every manifest claim separately

#### Scenario: The unread-level replacement judges pages read rather than pages planned

- **GIVEN** valid menu and command files but no actual group read record, even if a group file is planned
- **WHEN** each supplied nonempty file passes the shared per-page judgement and level judgement finishes,
  and then the otherwise identical input is judged with a valid group file/read record restored
- **THEN** the menu and command pages emit no findings; the first level finish emits exactly one finding,
  `group 这一级一条都没被判到`, while the restored input exits 0 without findings and yields `替代⑬`
- **AND** a separately supplied empty page emits the original `帮助面缺一页` finding and does not register as
  read; this cannot substitute for the sole-missing-group witness. This control runs no renderer or complete
  walk; the real walk still derives all pages from the real manifest and judges the files it actually reads

#### Scenario: A damaged shared judgement makes its own negative control fail

- **GIVEN** a scratch copy that silently skips the shared column-zero attribution failure, and another that
  removes the shared command-page multiset-difference finding while leaving the special-literal check intact,
  without a load, syntax or renderer error
- **WHEN** `bash skills/teamsmith/tests/routes.sh pages` runs against each copy
- **THEN** the first run fails `替代④` for the missing attribution diagnosis, and the second fails `替代⑪`
  for the missing difference diagnosis even if a different finding still names `ghost-probe`; normal inputs
  still pass without findings
- **AND** restoring the shared judgement makes the identical sample command succeed again

#### Scenario: Three redundant complete walks are retired rather than rescheduled

- **WHEN** the explicit `routes.sh pages` controls run and their commands are inspected, and the non-FAST
  `mr_flips` call site is reviewed
- **THEN** the gate unconditionally invokes the identical sample entry with checks of exit and all three
  successful named results; the column-zero and undeclared-usage cases execute their single-page renderer
  experiments and shared judgement, and the unread-group case executes only its file judgement
- **AND** none of these three controls performs a complete nested walk, fixture-project initialization or
  whole-manifest CLI claim loop, through either the old call site or a replacement helper or later schedule;
  the real walk and every other route control retain their previous execution scope

### Requirement: A refused dispatch hands over every blocker, once, with a fix that runs

Before any window is opened — and for `--print` as well — `team dispatch` SHALL judge every pre-launch guard it can
decide without side effects in one pass, and it SHALL report **one** refusal listing every blocker it found. A
refused dispatch MUST NOT open a window, switch a branch, write state or change any board status.

The set judged this way is the guards that today refuse one after another: the brief's header rules (`change:`
shape, unique legal `category:` with mapping membership required for new selection rather than trusted same-task recovery, the change-less anchor, `deltas:` shape and single-writer, verification independence), the task and
worktree state (more than one brief for the id, an unfinished previous task, a missing worktree, a dirty worktree,
the branch identity), and the launch preconditions (the capacity floor, model concurrency, the session-vs-window
check, the agent executable, routing-config validity, assignment identity, required fresh takeover and conflicting extra arguments). Routing and identity blockers are non-overridable; `--force`/`--allow-overflow` never waive them. A proven-live peer with unjudgeable model identity makes positive-limit admission unjudgeable as specified by the concurrency requirement; this is a blocker, not a passed zero-count guard. Resolution-dependent guards SHALL report unjudgeable when category/model/SID cannot resolve, while independent branch/capacity guards still run. A guard that cannot be judged because its precondition is missing SHALL say so in
the report and MUST NOT be reported as passed. A guard that returns non-zero without stating a reason SHALL still
produce one blocker item naming it and its exit code (`✗ <guard>：判不了（rc=N），没有任何具体原因`): the count
line and the blocking items MUST agree, and a refusal MUST never carry a count its items cannot account for.

The refusal opens with the first blocker's own first line (there is no separate banner) and ends with a line
stating how many blockers were found. Each blocker is one item that names the artifact it is about (brief path,
worktree, seat, model or session), the reason, and at least one fix printed on its own line:

- `修法：<command>` — a command the PM can paste and run, with concrete values (a worktree path, a branch name, a
  task id), never a placeholder;
- `改行：<exact line>` — the exact brief header line to write, for blockers whose fix is a header value.

`--force` keeps each guard's own semantics: with `--force`, a blocker that guard allows to be overridden is
printed as a warning and yields exactly one audit line in `state/watchdog.log` — written only after a launch
really happened, and never for `--print`; a blocker with no override still refuses. Without `--force`, an
overridable blocker is a refusal item like any other. Runtime failures after the preflight (no launch proof, an
adapter exiting non-zero) stay governed by `dispatch#A dispatch proves the agent started, or fails loudly`.

#### Scenario: Every known blocker is handed over in one refusal

- **GIVEN** a brief whose `deltas:` value is malformed, a worktree parked on another task's branch, an unfinished
  previous task recorded for the seat, and a board row for the task
- **WHEN** `team dispatch dev P200 <brief>` runs
- **THEN** the single invocation exits non-zero and its output names all three blockers, each with its artifact
  and reason, ends with a line counting 3, and carries at least one `修法：` or `改行：` line per blocker
- **AND** no window was requested, `state/<agent>.env` is unchanged and the board row is unchanged

#### Scenario: Applying the printed fixes in one pass clears the refusal

- **GIVEN** a fixture whose blockers are all clearing routes: a malformed `change:` line, a malformed `deltas:`
  line and a worktree parked on another task's branch
- **WHEN** every printed `改行：` line is written into the brief and the printed `git switch` command is run inside
  the fixture
- **THEN** the next `team dispatch dev P200 <brief>` exits 0 and none of those blockers is reported

#### Scenario: `--print` prints the same refusal and no prompt

- **GIVEN** the same three-blocker fixture
- **WHEN** `team dispatch dev P200 <brief> --print` runs
- **THEN** it exits non-zero, prints the same three blockers and no `=== 提示词 ===` section

#### Scenario: `--force` keeps the audit contract under several blockers
- **GIVEN** a fixture whose only blockers are overridable (a change-less brief with no anchor, a delta
  single-writer conflict and an unfinished previous task)
- **WHEN** `team dispatch dev P200 <brief> --force` really starts the worker (the record-only tmux shim the smoke
  suite uses)
- **THEN** it proceeds with one warning per overridden blocker and `state/watchdog.log` gains exactly one line
  per overridden blocker
- **AND** the same command with `--print --force` writes no audit line

#### Scenario: A guard that blocks without a reason still names itself

- **GIVEN** a pre-launch guard that emits only a warning and returns non-zero
- **WHEN** `team dispatch dev P200 <brief> --print` reaches that guard
- **THEN** the refusal carries one item `✗ <guard>：判不了（rc=<N>），没有任何具体原因`
- **AND** the count line equals the number of blocking items
- **AND** a guard that returns zero, or one that already printed its own blocker line, adds no such item

#### Scenario: An unjudgeable guard is named, not reported as passed

- **GIVEN** the same fixture with the worktree directory removed while an unfinished previous task is recorded
- **WHEN** the dispatch runs
- **THEN** the refusal carries the missing-worktree blocker with its `git worktree add` fix and says the branch
  identity could not be judged, instead of claiming the branch was checked

### Requirement: A dispatch warns before a seat that burned its last round

Whenever `team dispatch` reaches its pre-launch phase for a resolved seat — `--print` included — it SHALL print a
visible, non-blocking warning when either leg of the seat's last round is judgeable and bad:

- the seat's latest death record, read through `agent-death-reason`'s reader, is classified `quota` or `balance`:
  the warning names the category, its source and its time, and the raw evidence line when one is readable;
- the seat's recorded previous round produced no session content: the warning names that round and its session
  file, and uses the tool's own coarse vocabulary (`0 bytes ≈ 0 tokens`).

The zero-output leg is judged from a record the previous launch wrote: the seat's session id and the session
file's size at launch, recorded in `state/<agent>.env`. On the next dispatch for that seat, the same session
file's current size equal to the recorded size is the evidence; a missing record, a missing or unreadable file,
or a value that cannot be parsed means the leg is not judged.

The warning MUST NOT change the exit status, block the dispatch, open a window by itself or be repeated as a
refusal, and when neither leg can be judged the dispatch SHALL print nothing about the seat's last round — silence,
never a guess. The dispatch proceeds to its normal preflight and launch in every case.

#### Scenario: A quota death is named before the launch

- **GIVEN** `state/deaths.log` holds a `quota` record for `dev` (pane source, raw line
  `weekly usage limit exceeded (403)`) and the fixture is otherwise dispatchable
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** the output names `quota` and the raw line, and still prints the prompt (the warning did not refuse)

#### Scenario: A round that produced nothing is named

- **GIVEN** `state/dev.env` records the previous round's session id and `sid_bytes=N`, and that session file is
  exactly N bytes
- **WHEN** the dispatch runs
- **THEN** the output says the previous round produced 0 bytes (≈ 0 tokens) and names the session file
- **AND** appending one byte to the file before the dispatch makes that warning disappear

#### Scenario: Silence when the evidence is missing

- **GIVEN** no `quota`/`balance` death record and no parseable round record (and, in a second fixture, a recorded
  session file that no longer exists)
- **WHEN** the dispatch runs
- **THEN** the output carries neither the death warning nor the zero-output warning

#### Scenario: The warning never blocks the launch

- **GIVEN** the quota record of the first scenario
- **WHEN** `team dispatch dev T1.1 <brief>` really starts the worker (the record-only tmux shim)
- **THEN** the window is requested, the launch proof path is unchanged and the command exits 0

#### Scenario: A normal death and a productive round do not warn

- **GIVEN** a death record classified `window` and, in a second fixture, a session file larger than the recorded
  `sid_bytes`
- **WHEN** the dispatch runs
- **THEN** neither warning is printed

### Requirement: A task declares one project category and new dispatch selects its model explicitly

A brief SHALL declare exactly one `category:` header token matching `[a-z][a-z0-9-]*`. For first selection, a new task or a fresh takeover that must reselect from changed/untrusted identity, its category SHALL be present in the current project mapping even with an explicit model. Missing, duplicate (even identical), empty or malformed declarations always refuse before any side effect and in preview as well; an unmapped declaration refuses new selection but does not invalidate trusted unchanged same-task recovery as defined below. Phase and seat SHALL NOT infer category; dispatch has no category override flag. `team task --category <token>` SHALL validate and render that header; omission refuses generation. Initial examples routine/analysis/verify do not close the engine vocabulary.

A new task SHALL resolve a complete model token from explicit `--model` when present, otherwise its mapped category, and SHALL mint a new unique SID even if the previous task used the same model. Explicit model selection does not waive category/configuration validation or other dispatch guards. Model syntax is the shared provider/model shape; thinking suffix is preserved verbatim, not interpreted for compatibility. No classifier, automatic fallback, downgrade or cross-model launch retry is permitted. Preview SHALL display category, policy model, actual complete model, original selection source (`policy` or `explicit`), current launch source and fresh/continued identity.

#### Scenario: Category faults refuse without launching
- **WHEN** missing, duplicate and malformed category briefs, and new-selection briefs with unmapped categories, are dispatched, with and without `--print --force`
- **THEN** each names the offending header and accepted mapped category correction, exits non-zero, writes no prompt/assignment/board/window and still reports independent preflight blockers

#### Scenario: Categories are project-defined and not seat-defined
- **GIVEN** mapping `maintenance=vendor/light analysis=vendor/strong:high` and legal briefs
- **WHEN** maintenance is dispatched on two different seats and analysis later on either seat
- **THEN** maintenance selects vendor/light on both seats, analysis selects vendor/strong:high, with new SID per new task and no seat preset lookup

#### Scenario: An override retains category and original provenance
- **WHEN** a routine brief is dispatched with `--model other/vendor/model:custom`
- **THEN** captured argv and assignment carry the whole override, category routine, selected_via explicit and launch_via explicit; no thinking vocabulary judgement or compatibility claim occurs

#### Scenario: Generated tasks require a mapped category
- **WHEN** `team task T1 --title first --agent dev --category maintenance` runs with maintenance mapped, then generation is tried without category and with an unknown one
- **THEN** the first writes exactly one category header; the others refuse with no new brief/board row

### Requirement: Same-task recovery preserves the full committed launch identity

Same-task dispatch, `resume --agent`, `resume --all` and `up --agents` SHALL use the complete committed assignment's category/model/SID rather than new policy resolution. Required identity SHALL include version, task, canonical brief path and category, actual branch, canonical worktree, seat/window, complete model, original selection source, launch source, SID, current launch nonce/time and launch-time byte snapshot (empty if unreadable). Brief path, category, task, branch and worktree must still match. Description/acceptance edits do not invalidate identity. Original selection source stays distinguishable from launch_via `assignment`. The overall current routing configuration must remain complete and valid, but membership of a recorded category in its future mapping is not a recovery identity check. Changing or removing that category's mapping SHALL leave trusted unchanged same-task recovery's category, complete model, SID and original selection provenance intact. This includes same-assigned-model fresh takeover without a new override (with a new SID); explicit same-model continuation retains model/SID while recording explicit selection as specified below. It does not turn a new task or changed/untrusted identity into a mapped selection. A different explicit model remains subject to fresh and current mapped-declaration validation. Legacy/incomplete/malformed/mismatched records refuse with an actionable same-task `dispatch ... --fresh` handover route; no partial record is upgraded by guessing.

Same-task `--fresh` without `--model` retains assigned model and original selection provenance. An explicit `--model` records explicit provenance even when selecting the same complete token; it may continue that token's SID without fresh, while fresh allocates a new SID. Any complete-model change, thinking suffix included, SHALL require `--fresh`; `--force`/`--allow-overflow` do not waive it. Fresh takeover of a legacy/incomplete/malformed or changed identity revalidates the current brief/config and guards, selects explicit override or current category policy (never guesses from the unusable record), uses a different unique SID and points to disk handover; old history/code/evidence is preserved. No message or reasoning block is replayed or transformed. Plain resume has no model/fresh selection side channel. Dry-run SHALL resolve the same guards/plan as resume without launching or writing even missing-brief notifications.

#### Scenario: Override and fresh survive every recovery entry
- **GIVEN** an explicit override plus fresh launch, a stopped worker and a subsequently changed category mapping
- **WHEN** same-task dispatch, resume --agent, resume --all and up --agents are tested in equivalent fixtures
- **THEN** captured launch argv retains the identical full model and SID, selected_via explicit and launch_via assignment, with a new launch nonce only; a later new task uses the new mapping

#### Scenario: Removing a future category preserves a trusted same-task assignment
- **GIVEN** a complete routine task assignment selected explicitly as vendor/strong:high with SID A and unchanged task/brief/category/branch/worktree, then a valid nonempty project mapping containing only analysis/verify and a valid independent PM model
- **WHEN** same-task dispatch, resume --agent, resume --all and up --agents run in equivalent stopped-worker fixtures, with preview counterparts
- **THEN** recovery uses category routine, vendor/strong:high, SID A and original selected_via explicit with launch_via assignment, no forced fresh/header edit/reselection; current-policy display reports routine unmapped without fabricating a policy model
- **AND** another new routine task, even with explicit override or force, refuses as unmapped before effects; same-model fresh on the complete original identity retains model/category/origin but allocates a different SID

#### Scenario: Legal category deletion is not a waiver for invalid overall config or changed identity
- **GIVEN** the complete assignment of the preceding scenario
- **WHEN** the entire mapping becomes empty/missing/invalid, independent PM policy is missing/invalid or retired routing keys are present
- **THEN** ordinary recovery and preview refuse before effects; they do not treat malformed configuration as the legal deletion case
- **AND** changing the original brief category/task/path, branch or worktree still fails identity checks; explicit model/suffix changes require fresh plus a currently mapped declaration rather than old-seat/default inference

#### Scenario: A model or suffix change needs explicit fresh
- **WHEN** a same-task model/provider change or only a thinking-suffix change is tried without fresh, including with force/allow-overflow
- **THEN** it refuses before writes/launch; adding fresh succeeds with a different SID and later resume preserves that new identity

#### Scenario: Same-model fresh is unique even within a second
- **WHEN** two successful same-model fresh takeovers occur within one timestamp second
- **THEN** their SIDs differ from each other and the old SID; captured prompts name disk handover and do not contain copied session history

#### Scenario: Untrusted identity refuses rather than silently reselecting
- **WHEN** records are legacy, truncated, unknown-version or mismatch task/brief/category/branch/worktree
- **THEN** normal recovery refuses with the specific mismatch and concrete correction/fresh route; explicitly correcting the brief and taking fresh permits launch without rewriting old materials

#### Scenario: Dry recovery is genuinely read-only and fails honestly
- **WHEN** resume --dry-run is run for valid, missing-brief, broken-assignment and changed-model policy fixtures
- **THEN** output carries the exact recoverable model/SID or refusal, no state/prompt/thread/inbox/config/board timestamps change and a requested blocked recovery exits non-zero

### Requirement: Launch assignments are complete transactions and previews cannot mutate launch state

Dispatch SHALL serialize the target seat's launch decision through proof and assignment publication and serialize final worker admission across seats. It SHALL recheck the pinned assignment and routing fingerprint before any window replacement; a concurrent change refuses or recomputes before launch, never launches a stale plan. After this round's nonce proof and the existing launch-success judgement, the complete assignment SHALL replace its predecessor atomically. A failed proof/launch/publication SHALL exit non-zero without publishing partial identity, leave the old assignment byte-identical, stop any uncommitted new worker and retain diagnostic launch evidence. Interruption before publication leaves no usable new assignment; recovery SHALL detect nonce disagreement or outstanding interrupted-launch evidence and require fresh takeover rather than inherit the old identity. Board wip follows committed identity; a failed board write is reported as committed launch plus board failure, not a fictitious rollback. A complete committed identity remains recoverable after caller interruption.

`dispatch --print`, resume dry-run and refused preflight SHALL NOT create/modify prompt files, assignments, launch markers, board, config/audit or tmux windows. Fresh preview SHALL show an explicitly non-reserved candidate SID and warn that actual launch allocates its own SID; continued preview's SID/model SHALL equal actual recovery argv. Teamsmith-owned model/provider/session/continue arguments in worker or PM extra Pi arguments SHALL be refused, including separate/equals/short forms and bare session paths; arbitrary non-identity extras remain allowed. Frozen custom templates must consume the resolved identity placeholders to claim Pi continuity; a command with unverifiable hard-coded identity SHALL refuse guarded continuation with a template correction, not claim exact recovery.

#### Scenario: Proof and publication failures cannot create half an assignment
- **GIVEN** a previous complete record
- **WHEN** proof never arrives, an adapter exits non-zero, or publication fails before replacement
- **THEN** the command fails, previous bytes remain, no new task/model/SID is advertised, uncommitted worker is stopped and diagnostic evidence names the attempt

#### Scenario: Crash boundaries are distinguishable
- **WHEN** dispatch is interrupted before proof, after proof before replacement, and after complete replacement in separate fixtures
- **THEN** the first two cannot be recovered as a successful new assignment and require fresh after detecting interrupted evidence; the last resumes the complete committed model/SID without mixing fields

#### Scenario: Overlapping dispatch cannot overwrite a newer decision
- **WHEN** two launches target the same seat and another writer changes policy or the assignment while the first waits
- **THEN** at most one launch decision proceeds at a time, the stale plan does not replace the window, and every visible assignment is one complete version

#### Scenario: Preview and refusal leave all observable state unchanged
- **WHEN** a valid fresh preview, valid continued preview and a composite refused dispatch run
- **THEN** hashes and timestamps of state/config/board/prompt/worktree and recording-tmux call counts remain unchanged; preview renders the same model argument resolver used by recorded launches and identifies fresh SID as non-reserved

#### Scenario: Extra identity arguments cannot contradict records
- **WHEN** worker/PM extra args contain --model, --provider, --session-id, --session, --continue/-c or --resume/-r in supported separate/equals/short forms, or a bare session file
- **THEN** preview and launch refuse before side effects with the conflicting key/argument and correction; a harmless extra such as --no-tools survives rendering without changing assignment identity

#### Scenario: Board failure does not erase a committed launch
- **WHEN** assignment commits but the board wip update fails
- **THEN** output distinguishes the running committed launch from the failed board update, exposes the repair and preserves the complete identity for resume

### Requirement: The worker prompt makes suspension on background jobs a third legal turn end and teaches the lane by purpose

The dispatch prompt SHALL present the background lane by its purpose: start a long job with `team_bg_run`,
end the turn, and let the job's completion wake-up bring the result back for harvesting in the woken turn. It
MUST NOT instruct the worker to wait inside the turn (including `sleep`, `team wait` or a blocking harvest) or demand a harvest before the turn ends. It MUST NOT frame the wake-up as a cost, a penalty or a loss.

The prompt SHALL name exactly three legal turn-end states: **delivered** (the acceptance commands ran, the
report is written and the branch is settled), **hard-blocked** (the PM is notified and the report states
`BLOCKED:`), and **suspended on background jobs** — jobs this session started are still running and every
step that does not depend on their results is done. A suspension SHALL require the turn's last line to name
every awaited job id; it is not a delivery and not a blockage, so the worker SHALL NOT write the report's
final verdict and SHALL NOT notify `BLOCKED:` for it. The prompt SHALL tell a resumed or restarted session
that a previous session's wake-ups died with its process, so jobs it left running are checked on disk —
`state/bg.log` and `team bg list` — before their results are awaited or re-run.

The lane block SHALL be injected only where the lane exists: the built-in Pi path or a custom adapter
template carrying `{bg_ext}`, under the same condition that governs it today. The worker Skill and `references/protocol.md` SHALL state the same endings and point to the complete procedure in `references/workflows.md` §E2. Where a surface teaches the lane, it SHALL tell the worker to end the turn and harvest on completion wake-up, not to wait in the turn. The PM prompt's own rule (`templates/pm-prompt.md.tmpl`) SHALL NOT be weakened. The shared AGENTS managed section need not carry this worker procedure.

#### Scenario: The built-in Pi prompt carries the three states and the suspend default

- **GIVEN** a fixture project with every adapter key empty
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** the printed prompt contains the lane block stating the end-the-turn default, the completion
  wake-up as the normal harvest point and no in-turn waiting; it names all three turn-end states and requires a
  suspension's last line to name the awaited job ids; it does not frame the wake-up as a cost

#### Scenario: A template without the lane placeholder gets no lane block

- **GIVEN** `TEAM_AGENT_CMD='myagent run --ask {prompt}'` (no `{bg_ext}`)
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** the printed prompt carries the three-state contract but no lane block, and with
  `{bg_ext}` present in the template the lane block appears

#### Scenario: One contract across the shipped surfaces

- **WHEN** the built-in worker prompt, worker Skill, `references/protocol.md`, `references/workflows.md` §E2 and `templates/pm-prompt.md.tmpl` are read
- **THEN** each names the same three turn-end states; where the lane is taught, the worker ends the turn and takes the result on completion wake-up, without an inline waiting allowance; the PM template's existing rule is unchanged
- **AND** dropping a state from the worker Skill fails the coverage review; restoring in-turn waiting or harvest-before-ending in the prompt fails the existing background check

#### Scenario: The resume guidance points at the on-disk evidence

- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** the printed prompt's resume guidance names `state/bg.log` and `team bg list` as the way to find
  jobs a previous session left running, and states that the previous session's wake-ups died with its
  process

### Requirement: Worker guidance follows the active brief, not the seat name or previous task

Built-in dispatch and stopped-seat recovery, and custom commands consuming that briefing, SHALL point to the worker instructions in the invoked source and the present brief's applicable phase or task. A single entry covers all eligible workers without changing Pi launch arguments, routing or identity rules. An absent page does not remove self-contained obligations or cause automatic installation.

#### Scenario: A former implementer takes an independent verification assignment

- **GIVEN** a worker has settled an implementation on one change and is eligible to verify a different change it did not implement
- **WHEN** the worker is dispatched on the new verification brief
- **THEN** the briefing points to the worker entry and the present brief, from which the worker finds verification instructions, and the new assignment uses its own route and session; it does not imply write authority over the candidate
- **AND** when the same seat is instead assigned to verify its own change, normal dispatch still refuses; the existing `--force` warning and audit remain and an override does not make the seat independent

#### Scenario: Stopped-seat recovery does not adopt a new branch or route

- **GIVEN** an unfinished assignment on an old branch and a newer launch source that includes the worker page
- **WHEN** the matching stopped assignment is resumed
- **THEN** the rendered prompt can point to the current worker page, while the recorded branch, worktree, task, full model and session ID stay the same; the branch's instructions and evidence remain unchanged
- **AND** the guidance does not claim a live skipped seat got a new prompt or that a continued conversation forgot old instructions

### Requirement: Brief projects dispatch tasks without OpenSpec declarations

In a brief project dispatch and stopped-task recovery SHALL use the current unambiguous task header. No spec anchor is required. Only no change and an ordinary task or explicit verification role are eligible. Conflicting declarations MUST stop launch and preview before opening a window or changing assignment or board, even with force. All unrelated eligibility and identity rules remain in effect.

#### Scenario: The project choice is not a per-task escape

- **WHEN** an otherwise eligible ordinary brief carries a real change, multiple changes, specs, anchor, deltas, a phase other than `-` or `verify`, or repeated role fields
- **THEN** preview and execution report the conflict and require a corrected brief, not an override; no worker starts
- **AND** fixing that conflict does not clear a different blocker such as a wrong worktree branch

#### Scenario: Verification is a role, not a model

- **GIVEN** valid task and verification assignments in a brief project
- **WHEN** the PM previews, dispatches and later resumes a stopped verification assignment
- **THEN** only a single header `phase: verify` selects verification, never a category name or quoted body text; each prompt points to the worker and independent review steps, not the OpenSpec phase table
- **AND** with the same eligible assignment the actual resumed worker retains the full recorded model, session, task, branch and worktree; a changed subject does not continue as that assignment
