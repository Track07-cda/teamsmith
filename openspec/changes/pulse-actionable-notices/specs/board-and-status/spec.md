## MODIFIED Requirements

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
