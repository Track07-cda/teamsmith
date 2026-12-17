# Retain each complete marked PM reply

## Why

A PM answer can be complete and already recorded by Pi, yet never reach the reply page: a queued reminder starts another assistant message before the activity settles. In a controlled comparison the same answer was saved once when the reminder arrived after settlement and not attempted at all when it was already queued.

## What Changes

- **BREAKING**: replace last-message-only selection. Keep each explicitly marked, independently completed, tool-free answer bound to its own live Pi entry. Later work does not erase it. A single activity may publish more than one reply, including distinct entries with identical text.
- Keep the wait for final, non-aborted settlement. Never publish a tool preamble from the message making the call, unmarked progress or a failed message. Retain at most one automatic attempt per source, not one per activity. Do not infer which text deserves a marker.
- Replace the contrary supersession checks with positive retention and negative early-publication and cancellation checks. Keep the existing capture tests and independent real Pi evidence.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `key-replies`: change selection in “A marked source earns one automatic attempt only after final settlement”; preserve source, branch, recovery and receipt constraints.
- `verification`: in “Marker reply evidence exercises product capture and real Pi boundaries” the required latest-message mutation and queued/abort supersession verdict would reject the fix. Replace that scenario’s contrary expectation. “A gate that cannot judge says so” separately freezes every old assertion; except only the conflicting supersession expectations within six state and three real Pi cases. Keep the cases, all other checks, prior exceptions and ordinary reply section intact.

## Impact

One implementation batch under `skills/teamsmith/`: `scripts/reply-capture.mjs`, the existing `tests/reply-capture.mjs`, `tests/reply-capture-real.mjs` and `tests/fixtures/reply-capture-provider.ts`, and the reply passages of `references/protocol.md`, `templates/pm-prompt.md.tmpl` and `SKILL.md` together. The protocol currently promises only the latest successful answer and one attempt per activity. No new installation or user step.

Keep the PM extension wiring, Pi, reminders, inbox, standby, project settings, parser, writer, storage format, manual publication and Pulse unchanged. No second queue/store, migration, historical backfill, experimental instrumentation in product, live-session change or release. Implementers do not edit baseline specs; a different worker verifies the candidate and merged revision. Release-time live PM evidence is separate.
