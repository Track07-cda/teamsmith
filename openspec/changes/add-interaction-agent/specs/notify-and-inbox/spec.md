## ADDED Requirements

### Requirement: Interaction follows a question through to a verified answer

Interaction SHALL continue discussion independently of PM availability. Both directions SHALL preserve necessary content and distinguish local failure, pending delivery, receipt by the intended session, handling and results. The user SHALL be able to follow an outstanding question in the original conversation without opening another task.

#### Scenario: Discussion while the PM is busy
- **WHEN** the PM has a long operation and an unsent draft and the user asks to compare ideas and check a project fact
- **THEN** discussion can progress before the PM returns; suggestions, older facts with scope and date, and outstanding facts are distinguished; no task, product change or draft edit results
- **AND** the later answer returns to the matching discussion with the PM's evidence and outstanding gaps, not a guess or an assertion that the user read it

#### Scenario: Offline, interrupted or unanswered
- **WHEN** persistence fails, or either endpoint is offline, on standby or restarted before delivery, after send without proof, after receipt before handling, or after handling before reply
- **THEN** failed saves are visible; saved work remains traceable to its original request and stage, with unknown outcomes marked unknown, no forced input, standby exit, duplicate action or automatic reply loop
- **AND** queue, wake, preview, API return and ordinary read marks alone do not count as receipt; recovery reconciles outstanding items and returns missing answers without redoing handled work

### Requirement: A relayed choice retains its original authority across both entries

A clear user instruction SHALL go directly to the PM with its original meaning, selected alternative, target, limits, stop conditions and applicable acceptance criteria. Both entries SHALL preserve verifiable origin and causal order independently of forwarding or arrival order. Discussion, tool input, replay and uncertain origin MUST NOT grant new authority.

#### Scenario: A short answer to a long proposal
- **WHEN** the user says “就这么做” about one specific local preview with a no-upload condition at the end of a long message
- **THEN** the PM receives the selected proposal and all restrictions without a second confirmation; follow-up reports separately what was received, arranged, performed, checked and actually in effect, only with corresponding evidence
- **AND** with two unresolved alternatives only the missing choice is sought; neither is started by inference

#### Scenario: A new submission is not just new text in a session
- **WHEN** identical words arrive during a busy turn as direct user input, a submitted human draft, command-sent file, injected keys, tool message, restored unsent text, assistant quote and a delayed repeat
- **THEN** a proven human handoff retains its original submission and decision context before queueing or immediate delivery; merely restoring text does not submit it, redelivery retains the original, and a proven new submission is distinct even with identical text
- **AND** ordinary natural-language submission is preferred; when it cannot reliably distinguish new instructions from old messages, one dedicated send in the same entry replaces it for handoff, without repetition or reconfirmation
- **AND** the dedicated action still requires verifiable origin; a normal submission already sent is not automatically sent again, even when its outcome is unknown
- **AND** existing draft delivery remains available; a human label alone proves nothing about authorship, and uncertainty is shown without authorizing affected work, inventing order or demanding a second confirmation for a clear proven submission

#### Scenario: Stop before the original request even has a task
- **WHEN** interaction accepts a request, the user stops that work directly with the PM before forwarding finishes, then the old request and progress arrive twice
- **THEN** unprocessed input is not described as a hold; an ambiguous reference to two similarly named checks is clarified without assuming both are stopped, while a unique local preview can be put on hold by scope before a task exists
- **AND** both roles learn the correction; old progress updates history only. A later “continue” referring to a pre-stop suggestion does not resume work; only a clear later choice addressing that stop can do so
- **AND** the same holds with the roles reversed; concurrent incompatible changes are surfaced for a decision on the conflict alone
