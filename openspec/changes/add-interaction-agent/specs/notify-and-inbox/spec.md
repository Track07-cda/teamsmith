## ADDED Requirements

### Requirement: Interaction follows a question through to a verified answer

Interaction SHALL continue discussion while the PM is busy. The current PM SHALL check only the necessary shareable question separately with its own model against the latest permitted records, replacing ordinary chat investigation. Questions and answers MUST NOT authorize work, override instructions or holds, or settle disputes. Both ways SHALL keep necessary content and distinguish save failure, queue, receipt, handling and results. Follow-up SHALL require no task or change of entry.

#### Scenario: Discussion while the PM is busy
- **GIVEN** the plan still says landscape, the user has just chosen portrait for this preview only in the ordinary PM conversation, interaction does not know the change and no output has been verified
- **WHEN** the PM has a long operation and an unsent draft and the user asks interaction to compare ideas and check which layout is planned and what has been produced
- **THEN** discussion can progress before the PM returns; suggestions, older facts with scope and date, and outstanding facts are distinguished; no task, product change or draft edit results
- **AND** under an existing PM authorization covering both checks, neither activation nor either question requires further approval. The PM reports landscape as the recorded plan, the current choice and output as unverified, with scope, check time, sources and gaps in the original discussion; it neither imports portrait from chat nor confirms landscape as the current choice
- **AND** on a new question after that decision is recorded and accessible, the same PM reports portrait with the new source, not a verified output or a revision of the earlier answer; neither question updates the plan or starts production
- **AND** receipt requires the live recipient to take in and match the actual content to the original, project, source, role, instance, session, model and attempt. For the PM this is the separate check bound to the current session, not ordinary chat. Its intake, actual request, service receipt, successful reads, confirmed answer, original conversation's receipt and terminal output are separately verifiable; no one of these establishes the next or user readership
- **AND** with the same questions but an unproven prior scope or a change outside it, the affected request stays unsent and visibly pending. Only the missing or changed scope needs confirmation through PM model settings, never a per-question approval
- **AND** busy or standby periods defer new checks. If direct work arrives during a check, direct contact remains available; the PM yields and cancels further affected calls without treating in-flight effects as undone, reviving paused work or deciding a conflict from an old answer

#### Scenario: Offline, interrupted or unanswered
- **WHEN** persistence fails, or either endpoint is offline, on standby or restarted before delivery, after send without proof, after receipt before handling, or after handling before reply
- **THEN** failed saves are visible; saved work remains traceable to its original request and stage, with unknown outcomes marked unknown, no forced input, standby exit, duplicate action or automatic reply loop
- **AND** queue, wake, preview, API return, ordinary history, matching process or session label, input event or prepared request alone do not count as receipt; proven non-dispatch can continue under the original ID, but uncertain delivery is reconciled before any further send, not automatically repeated
- **AND** inspecting the original and attempt triggers neither delivery nor investigation. A saved answer needs only the missing return to the original conversation if still applicable and permitted at actual handoff; uncertain return requires checking that end first. If no longer permitted before first disclosure, both automatic return and first local viewing show only pending status, not the answer
- **AND** without a saved answer, only an independently verifiable confirmed conclusion tied to that question, intake, attempt and actual evidence permits the PM to supply just that still-applicable answer under the same ID, without repeating the investigation or recording a new receipt
- **AND** a citation to a failed or different read, an altered result, a different attempt with identical text, or a conclusion lost before confirmation cannot support recovery. Where preparation and unsaved completion cannot be distinguished the result stays unknown: no invented answer, automatic reinvestigation or claim of completion or non-processing; late results cannot overwrite a newer attempt or answer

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
