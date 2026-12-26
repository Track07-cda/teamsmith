## MODIFIED Requirements

### Requirement: The disk is the source of truth, memory is a convenience

Project memory (magic-context) SHALL only accelerate recall: every decision, piece of evidence and piece of pending
work MUST be reconstructible from files on disk (BOARD, ROADMAP, DECISIONS, reports, reviews, threads, state) after
a restart or a compaction, without reading any memory store. Same-task recovery SHALL read the committed complete launch assignment from disk rather than re-resolve current model policy; legacy, malformed or identity-mismatched records SHALL refuse with a fresh takeover and disk handover route. Historical files SHALL NOT be rewritten to invent category provenance. The Chinese name the tool and its console use for the
correspondence records in `docs/team/threads/` SHALL be `往来记录` — `线程` reads as an operating-system thread —
while the directory path, the command `team thread` and the English term `thread` stay unchanged.

PM guidance SHALL require a delivered or materially revised project or milestone plan to be recoverable from the
roadmap at delivery, within existing write and disclosure authority. Existing records SHALL identify each actual delivery's
full shareable text and diagrams separately from later edits, even without a new decision, and tie any approval
to the material and scope it covers. Preservation grants no approval, access or proof of implementation.

#### Scenario: Pending work survives a memory-less start

- **GIVEN** a project with one unread notification and one report awaiting review, and no memory store available
- **WHEN** a fresh shell runs `team digest`
- **THEN** both items are listed as pending work

#### Scenario: Decisions are on disk, not only in memory

- **WHEN** a key decision was made in a task
- **THEN** its rationale and impact are written in `docs/team/DECISIONS.md` (or the task's review record) and are
  readable without any memory tooling

#### Scenario: The renamed label keeps the path and the command

- **GIVEN** a fixture project with an initialized docs skeleton and no `docs/team/threads/dev.md`
- **WHEN** `team thread dev` runs, and then `team thread dev "note" --from pm --re X1` runs
- **THEN** the first output names `往来记录` and the path `<docs>/threads/dev.md`, and the second appends one entry
  to that same file — the directory and the command name did not change with the label

#### Scenario: The rendered threads README carries the new label

- **GIVEN** a scratch project
- **WHEN** `team init --agents "dev verify" --force --task-models 'routine=vendor/light' --pm-model vendor/strong` renders the docs skeleton
- **THEN** `docs/team/threads/README.md` contains `往来记录`, contains no `线程`, and its path is unchanged

#### Scenario: First task without a plan

- **GIVEN** a new project whose first task is a single export title correction and whose only other discussion is brainstorming
- **WHEN** a non-author follows either first-setup guide through the roadmap template to the first task
- **THEN** the existing goal, executable exit criteria and exclusions suffice for the roadmap; neither route requires
  a planning interview, version, blank plan, diagram, second task table or extra command
- **AND** task ownership and dependencies remain reachable on the board; discussion alone does not require a plan
- **AND** only a project explicitly using a supported brief workflow relies on approved decisions and briefs in
  place of OpenSpec; missing tools or a missing spec root do not switch an OpenSpec project or waive its obligations

#### Scenario: A proposal survives before there is an implementation task

- **GIVEN** a PM may record a proposed direction and stages, including a diagram with an alternative failure path, but may not start work
- **WHEN** a non-author follows the daily guidance at delivery and the PM startup guidance on takeover without chat or memory
- **THEN** the guidance calls for saving the shareable plan and giving its roadmap location at delivery, not at kickoff or milestone end
- **AND** the reader can recover who benefits, intended experience, scope and exclusions, order and dependencies,
  alternatives and costs, the diagram with its meaning and failure path, success or stop conditions and open choices
- **AND** if the same link serves two material deliveries with no target release or intervening decision, existing
  records still identify both delivered texts and diagrams: stopping on mismatch versus first showing differences
  and then stopping. An editable link and unmarked edit history do not identify which drafts were delivered
- **AND** approval limited to the first trial cannot cover the second behavior; a missing original or restricted
  record is a stated gap, not grounds for guessing. A summary, decision number or personal preview alone is
  insufficient; preservation itself grants no approval or exemption from the project's workflow

#### Scenario: Reuse an established project's records

- **GIVEN** an existing project with a short next step, a detailed design already on disk and a direction spanning independently changing stages
- **WHEN** a reviewer follows the guidance for updating that project's roadmap
- **THEN** the short plan can stay inline, existing coverage is referenced rather than copied, and only material
  needing separate reading or upkeep calls for linked pages; the shared direction need not be repeated per stage
- **AND** no refresh, generated file, competing specification, prescribed naming scheme or rewrite of prior records is required

#### Scenario: A changed choice and a deferral do not authorize a fallback

- **GIVEN** a PM proposed nightly delivery, the user chose only an immediate export trial instead and rejected nightly
  delivery, and a failed reconciliation later postponed the trial without a new target
- **WHEN** a reader follows the revised roadmap through the decision history and actual review evidence
- **THEN** the guidance requires the prior choice and reasons to remain findable, each change to identify its basis,
  date, decision maker, scope, superseded choice and remaining limits, and the unfinished item to show why and where
  it moved or that its destination is undecided
- **AND** the reader can distinguish advice, a decision within PM authority, user approval, outstanding questions,
  actual checks and release; neither a fallback, a release date nor a successful rollout may be inferred

#### Scenario: Recording or sharing is restricted

- **GIVEN** the PM cannot write project records or parts of the rationale and illustration are private
- **WHEN** the PM delivers the plan under the guidance
- **THEN** only permitted material goes to authorized readers and locations, preserving safe constraints and
  conclusions; the PM identifies any missing record or support and who can resolve it without exposing private details
- **AND** the guidance permits neither an unauthorized write or publication nor claiming that an inaccessible copy completes handover

#### Scenario: Recovery cannot supply missing authority or evidence

- **GIVEN** a dated index attributes no speaker to an option, a private discussion is unavailable, and a later
  review proves only a partial check or that a message was queued
- **WHEN** a reviewer uses the guidance to reconstruct the earlier plan
- **THEN** the record distinguishes original and reconstruction dates, traceable sources, unknowns and later results;
  it does not invent the speaker, a user commitment, an end-to-end pass or receipt
- **AND** only already authorized roles may consult the underlying sources; resuming the discussion creates no new access
