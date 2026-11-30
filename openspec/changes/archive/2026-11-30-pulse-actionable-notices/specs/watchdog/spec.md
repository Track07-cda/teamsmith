## REMOVED Requirements

### Requirement: Pending work is defined, and no work means no wake-up

**Reason**: A pending statistic does not establish a new action for a running PM.

**Migration**: Use `Ordinary patrol distinguishes running-PM actions from recovery`; keep the same capacity sample, guarded delivery and non-running recovery signals.

### Requirement: Repeated reminders for the same batch are rate limited

**Reason**: A changed category set can replay old items, and an unchanged set can hide a new review result.

**Migration**: Use `Ordinary reminders track individual facts and their delivery evidence`; the gap is a safe-retry interval, not a replay timer.

## ADDED Requirements

### Requirement: Ordinary patrol distinguishes running-PM actions from recovery

Each tick SHALL record capacity. For a running PM, only newly actionable PM items from the same current-action read as `team digest` qualify. A notice SHALL group only qualifying items, in plain English, naming each subject, change, next step and source. For a non-running PM, the existing pending-count decision, guarded startup and quota SHALL remain. Standby suppresses ordinary sending and startup; direct delivery, death knocks and scheduled self-Reminders remain separate.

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

#### Scenario: Non-running recovery does not use the running-PM action filter

- **GIVEN** a fixture PM that is not running and no old pending signals
- **WHEN** a tick runs
- **THEN** it records capacity but neither submits an ordinary notice nor starts the PM
- **AND WHEN** a legacy signal appears (unread notification, task report awaiting review, blocked board row, stopped worker with unfinished recorded work, unread peer meeting turn in a nonclosed meeting including an expired one, or board pending work admitted by `TEAM_PULSE_PENDING_BOARD`)
- **THEN** the existing startup, identity, Standby and quota decision and the original count summary still apply, even if the running-PM action read would find nothing
- **AND** a scheduled self-Reminder retains its separate admission and recovery behavior

### Requirement: Ordinary reminders track individual facts and their delivery evidence

For a running PM the patrol SHALL distinguish newly actionable facts from prior attempts, same-fact direct delivery and recipient processing. A fact already queued, held, submitted or of uncertain send outcome MUST NOT be submitted again by patrol. Retry is permitted only on positive evidence that the attempt never reached a delivery path, subject to `TEAM_PULSE_NUDGE_GAP` measured from that attempt. No notice record or delivery outcome is PM acceptance.

#### Scenario: A replacement at the same count is noticed without replay

- **GIVEN** an independent native review result for revision A was noticed, and a new independent run yields a result bound to materially different revision B with the same old counts
- **WHEN** a tick runs inside the old gap with that result current and no same-fact direct attempt precluding an ordinary notice
- **THEN** only the new result for B is named, with a next step to check the result, not to assign a verifier, assert a new handoff or approve a merge
- **AND** before the run for B, a changed branch and report with a clean `[auto]` turn and an old `review` row do not prove handoff or qualify; later count-only changes, removals, label edits, same-score reorder, report-only corrections, replayed receipts and expiry of the gap do not produce another notice

#### Scenario: Evidence, not silence in a log, controls another attempt

- **GIVEN** one qualifying current fact without a direct notice, another for which a same-fact direct notice is queued or submitted, and another with an ambiguous send outcome
- **WHEN** the patrol runs
- **THEN** only the first is eligible and its own attempt is recorded before handing it to the existing delivery path
- **AND** only an attempt positively refused for no eligible target before queueing or submission can be retried at the gap boundary without shifting it on silent ticks; a generic delivery failure or missing, rotated or ambiguous receipt does not give permission to retry
- **AND** another new fact is not suppressed by the first fact's gap

#### Scenario: Overlapping ordinary ticks decide once even with different temp roots

- **GIVEN** two ordinary ticks for the same project overlap with different temporary directories and the same new fact
- **WHEN** the running-PM ticks reach ordinary delivery
- **THEN** only one reserves that fact and hands off one ordinary notice; the other uses the latest project state and does not repeat it
- **AND** a tick that acquires its turn to decide after Standby was enabled, or cannot reliably read Standby at the decision, does not reserve or hand off a notice; a notice already queued by an earlier decision is not withdrawn
- **AND** existing independent delivery and non-running recovery are not serialized by this ordinary decision.

#### Scenario: Standby and observer reads do not spend an unsent reminder

- **GIVEN** Standby is on, a new fact remains actionable, and a previous fact was already noticed
- **WHEN** ticks and read-only digest or details views run, then Standby is turned off and a tick runs with the PM running
- **THEN** no ordinary notice or startup occurs in Standby, the backlog remains visible, the observer reads change no delivery, read or reminder state, and only the still-actionable previously unattempted fact is noticed after Standby

#### Scenario: An unavailable source is not an empty source, and a return needs evidence

- **GIVEN** a previously noticed action is hidden by a source read failure while another source proves a new action
- **WHEN** patrol and digest run, then the failed read recovers with the same action
- **THEN** the failure is named, the other action is noticed, and recovery does not replay the first one
- **AND** a reliably observed resolution or withdrawal can retire that action's current eligibility; a real return or reopening with a new PM step can qualify, but an empty result, edit to a timestamp, or return of a late receipt cannot alone establish a new occurrence

#### Scenario: Upgrade does not map old category signatures to delivery receipts

- **GIVEN** an old count or category reminder record, a still-current identifiable action with no matching attempted delivery and a second action demonstrably in the direct delivery path
- **WHEN** the first ordinary running-PM tick with the new reader runs
- **THEN** the first action can be noticed once and the second is not duplicated; old counts, stale traffic and unverifiable historic records are not imported as new actions or as proof an action was sent
