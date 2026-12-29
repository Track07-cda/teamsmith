## ADDED Requirements

### Requirement: A changed instruction governs the next related action

For work linked to either conversation, Teamsmith SHALL check the current decision and prior attempts before admitting a related dispatch or continuation. PM and workers SHALL recheck applicable authority before further affected actions, including work outside Teamsmith. A hold SHALL block affected admissions and handoffs to execution from registration onward, even for approved work. Unrelated work continues. Requested cessation MUST NOT be reported as confirmed cessation without evidence.

#### Scenario: Stop wins before actual handoff
- **WHEN** a stop or unresolved conflict is recorded before a related step is handed to the command that can perform it
- **THEN** dispatch and continuation, including bulk, forced and fresh attempts, do not hand off that step even if already permitted and a window exists; no pending window replacement proceeds, and changing a task label or receiving an old wake cannot restore permission
- **AND** previews and refused preflights leave prompts, worktrees, assignments, audit, board, attempts and windows unchanged; a subsequent hold after preparation but before window replacement cancels the pending replacement
- **AND** unresolved candidates with concrete conflicting evidence cannot newly start, unrelated work continues, and a later narrower decision enables only remaining permitted steps

#### Scenario: Admission wins but the result is missing
- **WHEN** concurrent deliveries refer to the same allowed step and the caller disappears after admission, after launch or after assignment but before a board update
- **THEN** an unresolved attempt is reconciled with actual launch, receipt, process and outcome evidence before any further work; an absent acknowledgement or board row never suffices to repeat the effect
- **AND** if handoff preceded the hold but execution is unknown, or handoff itself is uncertain, neither a resend nor a claim of cessation follows from the uncertainty
- **AND** window launch alone cannot enable work; only one current attempt can acquire permission to start the step, a late superseded attempt cannot acquire it, and a retry cannot forget a prior acquisition or a proven completion
- **AND** the worker receives the current full restrictions before acting, and a distinct permitted step is not lost as a duplicate

#### Scenario: A stop reaches work already under way
- **WHEN** the user changes course from the other entry after an action was issued and a worker, verifier or background job may still act
- **THEN** the PM notifies affected parties, verifies actual receipt, stops what is still stoppable within existing authority and reports completed effects, confirmed stops, continuing or unknown actions and who is checking them to both entries
- **AND** a closed window, queued stop, interrupted parent or stale success alone cannot establish cessation; no unauthorized cancellation, rollback, retry, merge or publication follows
