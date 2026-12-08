# Watchdog delta

## MODIFIED Requirements

### Requirement: Ordinary patrol distinguishes running-PM actions from recovery

Each tick SHALL record capacity. For a running PM, only newly actionable PM items from the same current-action read as `team digest` qualify. A notice SHALL group only qualifying items, in plain English, naming each subject, change, next step and source. For a non-running PM, the existing pending-count decision, guarded startup and quota SHALL remain. The board inputs to both decisions SHALL use the task table defined in `board-and-status`. Standby suppresses ordinary sending and startup; direct delivery, death knocks and scheduled self-Reminders remain separate.

#### Scenario: Counts and running-PM actions can disagree in either direction

- **GIVEN** unread traffic, an active worker with a running job, or stopped seats with no attributable action, and no current PM action
- **WHEN** `team watch --once` runs with a running PM
- **THEN** capacity is recorded and there is no ordinary notice
- **AND** a later distinct PM action backed by an actual independent review result is noticed even if the count reader returns zero

#### Scenario: A group contains only new PM items in task priority order

- **GIVEN** two new PM task actions, an older unresolved action already noticed, a task still owned by a verifier, and manual mail or a meeting turn
- **WHEN** the running-PM patrol runs
- **THEN** it submits one `[pulse]` notice naming only the two new actions, each with a source, in the task order defined by `board-and-status`
- **AND** the mail and meeting originals remain in their existing views, not in an ordinary notice; existing direct delivery is unchanged

#### Scenario: A draft continues to hold an ordinary notice

- **GIVEN** a new PM action and a running PM with a draft on the existing guarded terminal route
- **WHEN** `team watch --once` runs
- **THEN** the draft is unchanged, the ordinary notice is recorded and the existing Outbox holds the single payload naming the action; queued does not mean submitted or accepted

#### Scenario: A running PM does not lose a real action to another table

- **GIVEN** a running PM, board actions enabled, a new assignable task, a real task with no readable brief, and external rows using the assignable task's ID and an unrelated ID
- **WHEN** ordinary patrol reads the board
- **THEN** it records the real missing-brief diagnostic and attempts an ordinary notice naming the assignable task, without a diagnostic or notice from the external rows

#### Scenario: Non-running recovery does not use the running-PM action filter

- **GIVEN** a fixture PM that is not running and no old pending signals, with an empty task table and only `todo` and `blocked` rows in a separate table
- **WHEN** a tick runs with board pending counts enabled
- **THEN** it records capacity but neither submits an ordinary notice nor starts the PM
- **AND WHEN** a legacy signal appears (unread notification, task report awaiting review, blocked board row, stopped worker with unfinished recorded work, unread peer meeting turn in a nonclosed meeting including an expired one, or board pending work admitted by `TEAM_PULSE_PENDING_BOARD`)
- **THEN** the existing startup, identity, Standby and quota decision and the original count summary still apply, even if the running-PM action read would find nothing
- **AND** a scheduled self-Reminder retains its separate admission and recovery behavior
