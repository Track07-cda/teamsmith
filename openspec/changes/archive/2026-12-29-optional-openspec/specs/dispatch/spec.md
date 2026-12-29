## MODIFIED Requirements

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

## ADDED Requirements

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
