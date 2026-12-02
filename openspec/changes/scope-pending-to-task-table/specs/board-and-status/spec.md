# Board and status delta

## ADDED Requirements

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
