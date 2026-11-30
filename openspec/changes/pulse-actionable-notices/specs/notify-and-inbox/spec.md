## MODIFIED Requirements

### Requirement: A wake names its source line so a recipient can prove what it is

Every ordinary inbox-spool wake SHALL carry, in its text: a monotonically increasing wake sequence number and the absolute send
time of the wake; and for each line it lists, that line's own absolute timestamp and its identity. When the
line carries a sender record id, the identity shown MUST be that id; otherwise it MUST be the same string the
delivery journal uses for that line. The sender SHALL write that id into the spool line (the id of its own
durable record for the message, i.e. the outbox entry name recorded in `state/outbox/delivered.log`).

Timestamps MUST be absolute (ISO-8601 UTC) and MUST NOT be relative ages, and the preview MUST stay bounded,
folded to one line per listed line, and MUST NOT carry the payload dump. The wake text MUST name the delivery
journal file the listed identities were recorded in, so the recipient can resolve an identity without guessing
which state file holds it. The purpose is that a recipient can
decide from durable files alone whether two wake texts are two lines or one line twice: two byte-identical
payloads from two distinct lines MUST be distinguishable by identity and source time, and a wake text that
repeats an identity is a replay the recipient can name.

A direct PM self-Reminder is not a spool preview: its full text, IDs, scheduled and actual timestamps, source and overdue indication follow `agent-self-reminder` and SHALL NOT be clipped to this preview.

#### Scenario: Identical text, two lines — distinguishable, and neither replayed

- **GIVEN** two spool lines from two distinct existing-channel messages whose payload text is byte-identical and whose ids and timestamps differ
- **WHEN** both are woken about and then one of them is rewritten into the spool
- **THEN** the two wake texts differ by the identity and the source timestamp they print, and the rewrite
  produces no wake at all

#### Scenario: The identity cross-references the sender's own record

- **GIVEN** a line delivered by the real CLI on the pi route
- **WHEN** the wake text's id is looked up in `state/outbox/delivered.log`
- **THEN** exactly one record for that message carries that id, and the spool line for it names the durable
  inbox line the recipient can read

### Requirement: A completion whose tail asks for a decision is countable

A turn-end notification SHALL carry a counted field `asks=<n>` (n ≥ 1) in its record line's field block, and the PM's
pointer line for it (the pointer line `notify-and-inbox#A turn-end notification appends one inbox line and knocks
once` defines) SHALL carry the same field, when the tail of the message it quotes contains one of the closed markers
below. The judged region SHALL be the last 400 characters of the flattened message, counted over the whole
message even when the copy was hard-limited, and a marker SHALL count only when all of its characters fall inside
that region. The field MUST be absent — not `asks=0` — when no marker is present, so that a message which asks nothing
keeps the line byte-identical to what the rules without this requirement produce.

The markers are a closed set. They SHALL NOT be extended by a punctuation test: a question mark is not a marker, and
a message made of questions that contains none of these phrases MUST be counted as asking nothing. Markers SHALL be
matched longest-first, leftmost and non-overlapping, with ASCII case folded, so `请你确认` counts once and does not
also count its substring `请确认`, while `Please Confirm` counts. The set is:

- `请裁决`, `待你裁决`, `等你裁决`, `请你裁决`, `请裁定`, `请定夺`, `请示下`
- `请你确认`, `需要你确认`, `待你确认`, `等你确认`, `请确认一下`, `请确认`
- `请你决定`, `需要你决定`, `需要你定`, `待你拍板`, `等你拍板`, `请你拍板`
- `是否需要我`, `要我继续`, `要不要我`
- `please confirm`, `please decide`, `awaiting your decision`, `your call`, `need your approval`, `needs your call`,
  `do you want me to`

`asks=` is an event-scoped field: a merged run's line carries the value of the event at `last=`, like `branch=` and
`tip=`, and the merge key is unchanged. It SHALL be copied onto the PM's pointer line, because the pointer line is
what the PM reads.

`team digest` SHALL print one line in its pending-notice section naming how many unread pointer lines carry an `asks=`
value and which notices they are — sender, task and count, at most three named and the rest summarised — and MUST
print nothing when that count is zero. The count SHALL follow the section's unread rule (`team inbox --ack` on the
PM's inbox clears it) and SHALL count one pointer line per run, never one per event. This line is a display surface:
it MUST NOT establish a reason for ordinary running-PM patrol on its own. An `asks=` marker counts text, not PM ownership, approval or receipt. Existing unread counts for status and non-running recovery are unchanged.

#### Scenario: A delivery that ends in a decision request is countable

- **GIVEN** a settled turn whose message ends with `两点请裁决：① … ② …`
- **WHEN** its record line and the PM's pointer line are read
- **THEN** both carry `asks=1`
- **AND** `team digest` names one unread notice that asks the PM something, with the sender, the task and the count

#### Scenario: Two distinct markers count twice and one overlap counts once

- **GIVEN** a tail containing `请你确认一下，另外等你拍板` in one case and `请你确认，请确认` in another
- **WHEN** each message is judged
- **THEN** the first line carries `asks=2` (`请你确认` and `等你拍板`) and the second also carries `asks=2`
  (`请你确认` and the remaining `请确认`), so `请你确认` is not counted as two markers

#### Scenario: A question mark is not an ask

- **GIVEN** a tail reading `这样行吗？那这样呢？还有别的问题吗？` with none of the closed markers
- **WHEN** its record line is written
- **THEN** the line carries no `asks=` field and `team digest` names no asking notice

#### Scenario: A marker outside the tail window does not count

- **GIVEN** a message whose only marker ends 400 characters or more before its end, followed by a plain report
- **WHEN** its record line is written
- **THEN** the line carries no `asks=` field

#### Scenario: A bounded message's marker is still counted

- **GIVEN** a message larger than the hard bound whose only marker sits in its last 400 characters
- **WHEN** its record line is written
- **THEN** the line carries `asks=<n>` for that marker although the marker's own text was outside the kept 65536 bytes

#### Scenario: Reading the inbox clears the count

- **GIVEN** one unread pointer line carrying `asks=1` that `team digest` counts
- **WHEN** `team inbox --ack` runs and then `team digest` runs again
- **THEN** the asking line is no longer printed

#### Scenario: A merged run is one asking notice

- **GIVEN** a run of three events whose last one asked a question, merged into one pointer line carrying `×3` and
  `asks=1`
- **WHEN** `team digest` reads it
- **THEN** its asking count is one, not three

#### Scenario: Asking does not change what wakes the PM

- **GIVEN** two projects whose PM inboxes hold the same unread pointer lines, one with `asks=` present
- **WHEN** the patrol computes its pending reasons in each
- **THEN** the two reason sets are identical — the asking line is a display surface only
