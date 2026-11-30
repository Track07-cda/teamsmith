# Proposal

## Why

A running PM can be reminded about the same unread traffic repeatedly while a new verification result with the same count goes unnoticed. The patrol should name the new thing the PM can act on; `team digest` should still show what remains to be done and where to check the evidence.

## What Changes

- Ordinary patrol notices to a running PM describe newly actionable facts in plain English. A notice names the task, what changed, the PM's next step and where to look. It groups only new items for the PM, not the whole team's pending counts. Without existing evidence explicitly binding an updated delivery to its handoff, digest shows the revision and its sources without another ordinary notice. Manual mail and meetings remain available at their original sources and keep their direct delivery; neither produces an additional ordinary notice in this change.
- `team digest` and the running-PM patrol use one read of current actions. Digest also shows actions already noticed but not resolved, and points to original records when the facts do not establish an action. Rank eligible tasks by existing exact label weight after selecting them; an unlabelled task still qualifies.
- Replace reminder-by-count/category and periodic replay for a running PM. A new fact can be noticed immediately; the existing gap only limits another attempt when the preceding attempt is known not to have entered any delivery path. Overlapping ordinary ticks cannot both send the same new action; unreadable Standby state does not permit sending. Do not infer acceptance from a generated, queued or submitted notice.
- Keep the recovery signals and quota when the PM is not running, existing Standby authority, direct delivery, dedicated death notices, scheduled self-Reminders, unread tracking, and current count surfaces. No new configuration, required project fields, services, automatic decisions or task actions.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `watchdog`: replace ordinary running-PM selection and repeat policy; retain the separate startup and delivery paths.
- `board-and-status`: show source-backed current actions in digest separately from counts, drafts, history and uncertainty.
- `init-skill`: align the ordinary message example with the new notice; keep the existing standby instructions and adoption boundaries.
- `notify-and-inbox`: replace outdated examples of periodic category wakes without changing messages, inbox counts or delivery evidence.
- `panel`: keep current count values and read-only observers without assuming category-based reminders.

## Impact

One later apply task can cover the existing patrol and digest readers, the ordinary notice caller, and related reference/configuration descriptions. The panel, templates' runtime behavior, the delivery channels and state authorities are not being redesigned. Replace old checks in the existing §59 suite and the ordinary-notice premises in §11b, §12b-h and §55; keep their unrelated assertions. This proposal does not authorize implementation, a change to live Pulse, or a release.
