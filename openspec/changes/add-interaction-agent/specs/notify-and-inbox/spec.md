## ADDED Requirements

### Requirement: Interaction follows a question through to a verified answer

Interaction SHALL continue discussion independently of PM availability. Only the necessary shareable question goes to the user's current PM conversation, where the PM SHALL answer using the latest applicable explicit user decision and project evidence. Asking MUST NOT authorize work. Both directions SHALL preserve necessary content and distinguish save failure, queue, receipt, handling and results. Users SHALL be able to follow up in the original conversation without opening a task.

#### Scenario: Discussion while the PM is busy
- **GIVEN** the plan still says landscape, the user has just chosen portrait for this preview only in the ordinary PM conversation, interaction does not know the change and no output has been verified
- **WHEN** the PM has a long operation and an unsent draft and the user asks interaction to compare ideas and check which layout is planned and what has been produced
- **THEN** discussion can progress before the PM returns; suggestions, older facts with scope and date, and outstanding facts are distinguished; no task, product change or draft edit results
- **AND** the current PM, not a separate records-only conversation, receives the actual question alongside that decision, checks the plan and result evidence, and returns portrait as the choice, landscape as the outdated record and output as unverified, with scope, check time, sources and gaps in the matching discussion
- **AND** receipt matches the original content, project, source, role, live instance, session and attempt in each direction; a matching process, session label, stored pointer or prepared request alone is not receipt, and terminal output is not proof the user read it

#### Scenario: Offline, interrupted or unanswered
- **WHEN** persistence fails, or either endpoint is offline, on standby or restarted before delivery, after send without proof, after receipt before handling, or after handling before reply
- **THEN** failed saves are visible; saved work remains traceable to its original request and stage, with unknown outcomes marked unknown, no forced input, standby exit, duplicate action or automatic reply loop
- **AND** queue, wake, preview, API return and ordinary read marks alone do not count as receipt; proven non-dispatch can continue under the original ID, but uncertain delivery is reconciled before any further send, not automatically repeated
- **AND** after checking the original, attempt and current applicability, a saved answer needs only the missing return to the original conversation; uncertain return requires checking that end first
- **AND** without a saved answer, only an independently verifiable confirmed conclusion tied to that question and investigation attempt permits the PM to supply just the missing answer under the same ID, without repeating the investigation
- **AND** when preparation and completed but unsaved investigation are indistinguishable, the result stays unknown: no invented answer, automatic reinvestigation or claim of completion or non-processing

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
