## MODIFIED Requirements

### Requirement: A marked source earns one automatic attempt only after final settlement

In one activity from prompt-start through final settlement, each independently completed, explicitly marked assistant entry SHALL be considered separately. Later assistant starts, queued messages, tool rounds, retries and before-settle continuations MUST NOT supersede an earlier qualifying entry or authorize early publication. A marked message MUST first stage sanitized intent, then bind to its actual persisted message entry, then receive durable final-settlement eligibility for that same current activity. Its final state MUST be successful stop with no tool call, with one valid final control line and valid body/title; the activity MUST have an explicit final non-aborted settlement. No source of that activity may become eligible or be attempted before that evidence. Missing/mismatched event identity or binding MUST NOT be inferred from the current leaf, time, body hash, earlier candidate or historical session scan. Source, activity start and settlement witness MUST remain on the current branch in valid ancestral order, with a null start leaf allowed for the first activity.

The stable source tuple SHALL be `(canonical project root, canonical state directory, Pi session UUID, canonical session file, messageEntryId)`. Each tuple SHALL have one operational record and at most one automatic writer attempt. Distinct entries with identical bodies SHALL remain distinct. Eligible and attempting transitions MUST be durable under shared source serialization; attempting MUST be persisted before spawning the existing writer. Duplicate events, duplicate loaded copies, concurrent processes, reload and later branch growth MUST NOT grant a second attempt. Automatic recovery SHALL consider only explicitly eligible, never-attempted records whose complete source and settlement witness still belong to the current session/branch; unbound/pending records, missing/corrupt journals, other branches/sessions and copied fork entries MUST NOT be promoted or reconstructed. Recovery SHALL not run old operations while a new activity is in progress.

Saved results MUST retain the real receipt number; unconfirmed results MUST retain only their candidate number and never be relabelled saved. Explicit input rejection, lock contention or proven process-not-started MAY be recorded as not-written, but still MUST NOT automatically retry. Missing/malformed/inconsistent receipts, signals, unknown process outcomes, journal-result failures and otherwise uncertain writes MUST NOT auto-republish, even if a page or body matches or does not match. An attempting record with a live owner SHALL not be stolen; a dead/unknown owner SHALL not re-earn execution rights. Old saved records beyond the newest page MUST remain attempt barriers. Local diagnostics SHALL identify the source and evidence path without body leakage; inability to write diagnostics MUST NOT block final cleanup or the normal answer. The operation record SHALL not be a second user-facing store, page, numbering or pending-work lifecycle. This is at-most-one automatic attempt per known source, not exactly-once delivery or guaranteed eventual saving.

#### Scenario: The final assistant supersedes earlier marked success
- **GIVEN** the failure named above is to be prevented: a complete marked stop A is correctly bound in a fresh store with otherwise valid publication conditions
- **WHEN** a reminder queued during A is delivered before final settlement and followed in that activity by ordinary unmarked B
- **THEN** A remains pending with no attempt, number or visible reply through B until final settlement; after non-aborted settlement only A is attempted once and saved as number 1 with its complete sanitized body
- **AND** a queued user follow-up, retry or before-settle continuation likewise preserves A; a second marked stop earns its own attempt rather than replacing A, and no history search supplies either source
- **AND** if the reminder instead starts a new activity after settlement it cannot revoke A, and separate marked activities may each publish once

#### Scenario: A later tool call is not part of the earlier answer
- **WHEN** a bound marked stop A is followed in the same activity by a separate message M containing marked text and a tool call, its tool result and another bound marked stop C, with or without a reminder
- **THEN** no publication occurs before non-aborted settlement; with successful writers A and C each get one attempt, a distinct number and their own complete sanitized body even with equal text and title, without a guaranteed numbering order
- **AND** M loses its complete control line but retains its other content and tool call; neither M nor its result publishes, and the same exclusion applies when there is no preceding A

#### Scenario: Message failure and activity cancellation have different effects
- **WHEN** a correctly bound marked stop is followed by a message ending in tool use, length, error or message-level abort and the activity explicitly settles without cancellation
- **THEN** only the earlier answer qualifies; the later message is cleaned but never published
- **AND** if the activity instead settles aborted or lacks final non-abort evidence, none of its entries qualifies, even with two bound stops; a low-level run ending does not suffice

#### Scenario: A bad binding neither borrows nor erases another entry
- **WHEN** one marked answer lacks a matching persisted assistant entry or its completion or tool evidence contradicts the entry, while another entry in the same activity is independently proven
- **THEN** only the latter can qualify after non-aborted settlement; an earlier same-text entry or a later event cannot repair the bad binding
- **AND** a new activity's settlement does not promote old pending records, even on the same branch

#### Scenario: Writer outcomes belong to individual sources
- **WHEN** two sources qualify together and, with the journal and host healthy, one writer returns an unconfirmed outcome or an invalid receipt while the other succeeds
- **THEN** each is attempted once; only the successful source records saved with its own number, and its body remains readable under that number
- **AND** the other retains only its own candidate number if unconfirmed, or remains uncertain for the invalid receipt; neither is retried on restart

#### Scenario: Crashes before durable settlement do not imply success
- **WHEN** execution stops around intent staging, Pi append, entry binding or the final eligibility transaction
- **THEN** only an actually durable eligible record can later recover; unbound/pending or failed eligibility writes cannot publish
- **AND** first-activity null start leaf is accepted, while mismatched entry, missing binding and changed branch/session are not guessed

#### Scenario: Attempt rights survive duplicate events and old pages
- **WHEN** the same source receives repeated end/turn/settled events, duplicate loaders, concurrent recovery or reload after more than 50 newer posts
- **THEN** at most one writer process is attempted for it regardless of newest-page contents
- **AND** two distinct eligible entries with equal full bodies/title each receive their own attempt and stable published number

#### Scenario: Uncertain outcomes are not automatic retries
- **WHEN** the real writer is busy, returns unconfirmed, is killed around commit/receipt, emits a missing or corrupt receipt, or a saved/unconfirmed result cannot be journaled
- **THEN** no automatic repeat occurs after reload/restart; saved retains no, unconfirmed retains candidate_no, and ambiguous cases remain uncertain without a saved claim
- **AND** an explicit later manual post is a new submission, not ownership reconciliation by content

#### Scenario: Branch and session changes do not import records
- **WHEN** the PM switches session, navigates to another branch, forks, reloads before eligibility, or has no persistent session file
- **THEN** incomplete activity associations are invalidated and only independently proven eligible sources of the exact current tuple and branch can recover
- **AND** historical/copy/hash inference never creates a new eligible record
