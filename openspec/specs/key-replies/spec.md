# key-replies Specification

## Purpose
Let users return to complete answers that an Agent explicitly chooses to preserve, without searching chat history. Keep this project-local publication and read surface separate from message delivery, patrol work, and any Pi session reader.

## Requirements

### Requirement: Key replies are explicitly published from bounded stdin

The system SHALL provide `team reply post --from <label> --title <title> --stdin` for manual publication, backfill and recovery. Its body MUST come only from stdin, never inferred from chats, task reports or historical Pi messages. The only automatic capture exception SHALL be an explicitly marked live assistant message of the directed PM extension's current activity, or recovery of that same source's durably eligible, never-attempted operation under `key-replies#A marked source earns one automatic attempt only after final settlement`. The extension MUST pass the complete sanitized body through the existing stdin writer into the same reply store; no historical import command or session scan to infer missing publication SHALL be introduced. The publisher label MUST remain an explicit, self-declared flat identifier of 1–48 ASCII letters, digits, dots, underscores or hyphens, not an authenticated identity or a claim about the currently running seat. The title MUST be nonblank, single-line UTF-8 of at most 160 Unicode codepoints, without terminal controls or bidi/invisible formatting controls. The body MUST be nonempty valid UTF-8, without NUL, and at most 131072 bytes. Other body controls MUST remain in the original stored bytes but not in safe displays. Invalid input MUST be refused without publishing; oversized stdin MUST be detected using a bounded read rather than unbounded buffering. No overwrite, edit, deletion, body-content deduplication or automatic import command SHALL be introduced. Source-attempt serialization MUST NOT deduplicate different entries or explicit manual posts.

#### Scenario: Explicit body rather than chat inference
- **WHEN** an Agent submits a title, its declared label and stdin body containing markdown, CJK text and a trailing newline
- **THEN** one new reply preserves that exact body and the explicit metadata
- **AND** no session/history/report reader or notification sender is invoked by the manual publication

#### Scenario: Input boundary is enforced before publication
- **WHEN** input has a missing or unsafe label, blank/multiline/overlong/controlled title, empty body, invalid UTF-8, NUL, or 131073 body bytes
- **THEN** the command exits 2 with a bounded diagnostic and no published reply
- **AND** a valid 131072-byte body is accepted without truncation

#### Scenario: Repeated submissions are distinct
- **WHEN** identical valid input is explicitly posted twice
- **THEN** two distinct replies are published rather than silently deduplicated or overwritten

#### Scenario: Directed capture is the only automatic exception
- **WHEN** an eligible marked PM source is published and an ordinary unmarked answer or an arbitrary old session entry is observed
- **THEN** only the eligible source is passed to the existing writer, whose raw body equals the full answer minus recognized control-line ranges
- **AND** the old entry and unmarked answer cause no publication; Pulse still reads only the existing numbered store

### Requirement: Saved replies have stable concurrent numbers and atomic visibility
Successful publications SHALL receive a project-local positive decimal `no` in strictly increasing commit order, starting at 1 and bounded by 999999999999. A committed number MUST remain stable across restarts and MUST NOT be reused or overwritten. Concurrent publishers MUST serialize commits without lost bodies or duplicate numbers. A publication MUST become visible to summary, list and show readers only as a complete entry whose original body is already durable. Readers MUST NOT wait for the writer lock or consume temporary/uncommitted bodies. A reader concurrent with a publication SHALL see either the earlier committed snapshot or the complete new entry, not half metadata/body.

#### Scenario: Simultaneous publishers preserve both bodies
- **WHEN** two isolated processes post different valid bodies at the same time
- **THEN** both successful publications have distinct ordered numbers and exact retrievable originals
- **AND** repeated list/show reads never observe an entry with a partially saved body

#### Scenario: Restart retains numbering
- **WHEN** publishers and readers restart after several successful posts
- **THEN** prior numbers still address the same bodies and the next successful post uses the next number
- **AND** number exhaustion is diagnosed as storage unavailable rather than wrapping or overwriting

### Requirement: Publication receipts distinguish saved failed busy and unconfirmed
`post` SHALL return exit 0 and a body-free JSON receipt `{outcome:"saved",no,title,from,at,bytes,sha256}` only after durable publication. Usage/input failure SHALL return 2, unavailable/corrupt storage SHALL return 4, and writer-lock contention SHALL return 5 after at most 2000 ms of lock waiting. The end-to-end command is not claimed to have a 2000 ms filesystem I/O deadline. A failure after visibility whose durability cannot be confirmed SHALL return 6 with `outcome:"unconfirmed"` and `candidate_no`, never a saved receipt; automatic retry MUST NOT occur. Failure diagnostics MUST NOT echo body text. A killed process need not emit a receipt, and lack of a receipt MUST NOT be interpreted as proof that nothing was committed.

#### Scenario: Unwritable directory does not produce false success
- **WHEN** the reply directory cannot be created or written
- **THEN** post returns 4 and a bounded stderr reason, without a saved receipt or claims of delivery/screen refresh
- **AND** it does not depend on writing an audit file in that same directory or elsewhere to report the failure

#### Scenario: Bounded lock contention
- **WHEN** another live publisher holds the writer lock beyond 2000 ms
- **THEN** the contender returns 5 without a published reply or deletion of the live writer's lock
- **AND** list and show remain usable without acquiring that lock

#### Scenario: Durability uncertainty after publication
- **WHEN** publication has become visible but the final durability confirmation fails
- **THEN** the command returns 6 and the candidate number without claiming saved or automatically posting again
- **AND** the caller can check that number with show before deciding on an explicit later post

### Requirement: Interrupted publication is recoverable without reader writes
Readers SHALL ignore uncommitted body artifacts and an incomplete index tail, report an incomplete-tail warning, and continue serving earlier committed entries. The next publisher, under exclusive serialization, SHALL recover only a provably incomplete uncommitted tail before appending; it MUST NOT silently discard or rewrite a fully sized corrupt committed slot. Stale writer ownership from a killed local process SHALL be recoverable by a later publisher; unknown or demonstrably live ownership MUST NOT be stolen. Reader commands and the panel MUST NOT perform recovery writes or garbage collection.

#### Scenario: Killed before the visibility point
- **WHEN** a publisher is killed after staging the original but before a complete committed entry is visible
- **THEN** readers expose no new reply and preserve old numbers/bodies
- **AND** a later publisher can recover the incomplete operation without exposing or overwriting an old committed reply

#### Scenario: Killed after the visibility point
- **WHEN** a publisher is killed after durable publication but before printing its receipt
- **THEN** readers can find the complete committed reply under its stable number
- **AND** the next publication neither duplicates that operation automatically nor reuses its number

#### Scenario: Complete corrupt tail is not erased as an interruption
- **WHEN** the last fully sized committed index slot is corrupted
- **THEN** readers diagnose it and a later post refuses with exit 4 rather than truncating that slot as uncommitted

### Requirement: Bounded pages keep every older committed number reachable
`team reply list [--before <no>] [--json]` SHALL return the newest numbered slots first, at most 50 per page, with metadata but no bodies. `before` SHALL be a positive decimal exclusive cursor; absent cursor means newest snapshot. Results SHALL include `next_before` when earlier slots exist, and SHALL include an unavailable placeholder for a corrupt slot instead of losing its number or cursor position. An empty/missing store SHALL return exit 0 with an explicit empty result. Source-level permission/path failures SHALL return 4 with an explicit unavailable result; individual corrupt slots SHALL remain numbered unavailable rows in an otherwise successful page. Invalid cursors SHALL exit 2. Paging MUST progress toward older slots even when every slot in a page is corrupt. Total slot count MUST NOT be described as a verified count of readable replies. Concurrent new posts MUST NOT cause an older-page cursor to repeat/skip preexisting slots.

#### Scenario: More than one page is actually accessible
- **WHEN** 123 replies exist and the caller follows list cursors from newest to oldest
- **THEN** the pages cover numbers 123 through 1 exactly once in descending order, without reading their bodies
- **AND** the final page has no older cursor

#### Scenario: All corrupt page still advances
- **WHEN** one entire 50-slot page has invalid records but older valid replies exist
- **THEN** unavailable numbered rows and a usable older cursor are returned
- **AND** following that cursor reaches the older valid replies rather than an endless empty page

#### Scenario: New posts do not disturb older continuation
- **WHEN** a new publication occurs after the caller obtained the first page
- **THEN** continuing with that page's cursor still reaches every earlier slot without duplicates
- **AND** an explicit newest refresh discovers the new publication

### Requirement: Numbered show preserves originals and provides safe exports
`team reply show <no> [--json|--raw]` SHALL address only a committed numbered entry. Default text and JSON SHALL sanitize terminal controls while keeping surrounding visible text and markdown content; JSON SHALL identify its body as safe display text and include original byte length and SHA-256. `--raw` SHALL export the exact stored bytes only to non-TTY stdout, with no implicit newline, without executing text, following links or invoking an editor. `--raw` on a TTY and invalid number/option combinations SHALL exit 2. Missing, invalid, oversized, substituted or unreadable committed bodies SHALL exit 4 with a body-free reason, never an apparent complete but truncated success. The bounded body read MUST check both stored byte length and hash.

#### Scenario: Byte-exact export and safe visible text
- **WHEN** an original contains CRLF, a trailing newline, OSC/CSI/BEL and visible text before and after those controls
- **THEN** non-TTY raw export hashes identically to the input
- **AND** default/JSON output preserves the surrounding visible text but contains no executable controls and is labelled as a display representation

#### Scenario: Broken body is not silently abbreviated
- **WHEN** a body is missing, hash-mismatched, invalid UTF-8 or larger than 131072 bytes
- **THEN** show returns 4 and the panel can mark that number unavailable
- **AND** no truncated body is passed off as the saved answer

### Requirement: Reply readers remain bounded as history grows
Latest-summary reads SHALL examine only the latest committed index slot; an invalid latest slot SHALL be shown as unavailable rather than silently replaced by an older answer labelled latest. Each list request SHALL examine at most 50 index slots, and each show SHALL examine one slot and at most one 131072-byte body plus a one-byte overflow check. These reads MUST NOT enumerate all body files or scan the full index/history, regardless of stored reply count, and MUST NOT spawn session/history readers. The latest summary SHALL carry metadata or an explicit empty/unavailable state, never body text. Verification MUST distinguish unavailable read-volume evidence from a satisfied bound and from a product failure; absence of an observer MUST NOT relax these reader bounds.

#### Scenario: Large history does not turn every refresh into a scan
- **WHEN** a fixture holds 100000 numbered slots and the user requests summary, one list page and one show
- **THEN** observed storage reads stay within the respective slot/body bounds rather than increasing with history size
- **AND** unopened bodies are never read

#### Scenario: Latest metadata cannot be validated
- **WHEN** the newest committed index slot is malformed or unreadable
- **THEN** the latest summary reports unavailable for that slot
- **AND** a valid older title is not labelled as the latest reply

#### Scenario: Missing read-volume evidence is not a satisfied bound
- **GIVEN** the reply fixture cannot read the process I/O observer, including its existing test-only forced-absence input
- **WHEN** its bounded read-volume check and full_scan negative control reach their normal absence paths
- **THEN** each is named as skipped with the unavailable observer and reason, neither earns a pass or a product failure, and the fixture exits 0 if no other assertion fails
- **AND** latest-slot corruption, non-enumeration, unreadable bodies and other observer-independent assertions are demonstrated once by the normal bounded run, before it invokes the shared observation entry
- **AND** the focused absence sample calls that same entry and proves it returns before observer-specific preparation; it does not claim to repeat the independent file assertions

#### Scenario: Available read-volume evidence still detects a full scan
- **GIVEN** a working process I/O observer and the existing independent 60-slot and 100000-slot stores
- **WHEN** the normal full_scan mutation changes one-page reading into a full-index scan and the clean source is then restored
- **THEN** the real kernel read-volume comparison rejects the mutated source and accepts the restored source with its original 65536-byte delta bound and source-hash restoration evidence
- **AND** the other eight original mutation controls retain their real bad-source and restored-source executions; a missing-observer sample does not replace them

### Requirement: Reply storage paths and declared identity are untrusted data

Storage SHALL use only this project's resolved state directory and validated flat internal record names. Readers and publishers MUST reject symlink/nonregular index, lock or body artifacts, path traversal, foreign-root substitution and unsafe directory ancestry instead of following them. No read API SHALL accept an arbitrary file path. Publisher labels SHALL be displayed exactly as the record carries them — the label itself, with no qualifier about whether it was verified — and that display rule is the same for the panel and for the human output of `team reply list` / `team reply show`, while every machine output (`--json`, the raw store read) keeps the label byte for byte and the record keeps the label the publisher wrote. Displaying the label as recorded MUST NOT be read as a verification: the tool authenticates nothing, the label is what the caller wrote, and no output may claim a check that did not happen (the sentences that say so belong in the documentation and in this requirement, not as a suffix on the label). Markdown links/images and embedded commands MUST remain inert text; display MUST NOT fetch content, read local linked files, send terminal hyperlinks or execute shell syntax. Safe displays SHALL sanitize every external string, including corruption diagnostics.

#### Scenario: Traversal and nonregular sources are refused
- **WHEN** a selector contains traversal or the store/index/body is replaced by a symlink, FIFO, directory or foreign path
- **THEN** the operation rejects without reading the target or blocking on the FIFO
- **AND** outside-root files and processes remain untouched

#### Scenario: Declared label and hostile markdown remain data
- **WHEN** a reply claims another seat's label and contains shell syntax, local links, remote images and terminal controls
- **THEN** the label is displayed as the record carries it (the label alone, no qualifier beside it) and the body is only safely rendered
- **AND** no shell, network fetch, local-link reader or delivery operation runs

#### Scenario: The recorded label is what the reader sees
- **GIVEN** a reply posted with `--from pm` and a body the publisher wrote
- **WHEN** the panel shows its latest summary, a list row and the open body, and `team reply list` / `team reply show <no>` run
- **THEN** every human output names the label `pm` exactly as the record carries it and adds no qualifier about verification, and the machine outputs still carry `from` with the same bytes
- **AND** a scratch copy of the display that renders a qualifier beside the label makes the display fixture red, while the store, the readers and the refusal rules are untouched by that flip

### Requirement: Publication does not gate the normal answer or create work

Publishing is a standing PM duty that travels with the tool, and its selection criterion SHALL remain the reader: a reply written for the user MUST be explicitly marked for publication in the normal answer, including answers, status or progress, conclusions, rulings, decision requests and delivery or verification summaries regardless of length or whether they read like process. A reply whose reader cannot be settled SHALL be treated as written for the user. Coordination with the patrol, another seat or another project's PM stays in its own channel; a tool receipt is not a reply. The complete substance the user needs to read, not a summary or work play-by-play, SHALL be the published body; a batch of user-facing replies MAY be one reply. The default workflow SHALL be a marked normal answer followed by extension publication, not a temporary file/heredoc, a manual post followed by repeating its body, or an automatic fallback to that old workflow. Unmarked normal answers MUST NOT be published by inference. `team reply post` SHALL remain available for explicit human-directed backfill or recovery.

The normal answer MUST remain available with recognized complete control lines removed whether publication succeeds, fails, is busy, remains unconfirmed or cannot obtain journal eligibility. Failure notices MUST be separate from the answer; writer failure MUST NOT withhold, replace or request a model retry of that answer. A saved receipt SHALL mean only project-local durable publication, not user delivery, approval, read status or a refreshed Pulse screen. Key replies MUST NOT increment pending work, affect BOARD tasks/outbox/inbox, wake the PM, or introduce a confirmation/reminder/approval lifecycle. No new project configuration key SHALL be required. The shipped instruction duty and its honest verification limit SHALL be held by `key-replies#The key-conclusion duty is shipped on its instruction surfaces and held by the gate`.

#### Scenario: Normal answer survives every publication result
- **WHEN** a fixture Agent obtains saved, input-error, storage-error, busy or unconfirmed from its publication attempt
- **THEN** it still emits the same normal answer minus recognized control lines and any failure notice is separate from that answer
- **AND** no new pending item, outbox/inbox message, task or patrol wake is created by reply publication

#### Scenario: An unmarked answer is not silently imported
- **WHEN** the PM emits an unmarked answer or the capture path is unavailable
- **THEN** the answer remains a normal conversation reply and no inferred publication or automatic default CLI backfill runs
- **AND** a later explicit manual post remains possible without turning that post into a source recovery attempt

### Requirement: Read operations do not create or repair storage
List, show and summary readers SHALL be observation-only: they MUST NOT create directories, write logs/caches/locks, repair index/body files, modify drafts/preferences or invoke patrol. A missing store SHALL remain absent after reads. Ordinary TUI navigation retains only its preexisting allowed page/preference persistence; reading replies adds no storage writes. On read errors, explicit diagnostics MUST distinguish empty from unavailable.

#### Scenario: Missing and damaged stores remain unchanged by observation
- **WHEN** CLI list/show, panel summary/list/detail and machine exits observe absent or damaged reply storage
- **THEN** before/after filesystem hashes and existence checks show no reader writes
- **AND** absence is reported as empty while damage/permission failure is reported as unavailable

### Requirement: The key-conclusion duty is shipped on its instruction surfaces and held by the gate

The PM prompt template, protocol reference and skill command table SHALL ship the same reader-based duty described by `key-replies#Publication does not gate the normal answer or create work`: write a normal complete answer and mark its final control line; the directed PM extension publishes its sanitized body; `team reply post` is manual/backfill only. Each surface SHALL distinguish replies written for the user from patrol/seat/other-PM coordination and tool receipts, allow a batch of user-facing replies as one, and retain failure non-blocking and saved-is-not-delivered meanings. The three surfaces MUST change together with an executable capture path; instructions MUST NOT promise capture before injection exists. Literal marker examples SHALL be protected as code or otherwise explicitly quoted. The correctness gate SHALL replace its old default post-then-repeat guide judgement with marker-example behaviour against the product parser and capture/writer path, retaining real CLI checks for the manual example. Removing a duty or reader criterion SHALL fail naming the affected surface and missing criterion; the judgement MUST NOT demand byte-identical prose, tone, sentence shape or particular examples. An unknown flag added to a manual example MUST still be refused by the real CLI. A broken marker example MUST fail rather than vacuously pass. The gate MUST NOT claim that a live model obeys the duty, that a particular reply's reader is known, that all conclusions were marked or that controlled-model tests measure real-model compliance. No automatic inference of which replies deserve a marker SHALL be promised.

#### Scenario: A surface that loses the duty names itself
- **WHEN** the duty section is removed from the prompt template, the duty statement is removed from the protocol reference, or the command table stops presenting the user-facing outlet
- **THEN** the correctness gate fails and names the surface that lost it
- **AND** restoring that surface makes the gate pass again

#### Scenario: A surface that loses the reader criterion names itself
- **WHEN** the reader criterion is removed from the prompt template, the protocol reference or command table while the other anchors remain
- **THEN** the gate fails naming the surface and missing criterion rather than demanding particular wording
- **AND** restoring the criterion makes the gate pass

#### Scenario: The printed example command is a command the CLI accepts
- **WHEN** the printed manual/backfill example is run against the real CLI in a fixture project
- **THEN** the parser accepts its command words and flags and the exact body can be retrieved
- **AND** the same probe with an unknown flag is refused; the example is not described as the daily default

#### Scenario: The marked example exercises publication rather than prose alone
- **WHEN** the shipped default marker example is processed through the product parser and eligible fixture capture path
- **THEN** the real writer saves the full sanitized answer once, and an invalid marker mutation makes that assertion fail
- **AND** neither matching text in a document alone nor a fake receipt counts as that evidence

#### Scenario: What the gate cannot prove stays stated
- **WHEN** the shipped surfaces and gate are read
- **THEN** they state that no tool verifies live-agent obedience and the gate judges shipped duty and working examples only
- **AND** no output claims to have checked which conclusions a PM actually published

### Requirement: Complete control lines are removed without rewriting answer content

The directed extension SHALL recognize only case-sensitive, column-zero standalone lines `[[team-reply]]` or `[[team-reply:标题]]`, with no trailing spaces. The explicit title is the raw substring after the colon and before the final `]]`, without an escape syntax or an internal `]]`; an empty explicit title is invalid, not omitted. LF and CRLF SHALL both be supported. A publishable marker MUST be the last nonblank logical line, followed only by blank lines containing spaces/tabs. All complete recognized control lines outside protected code SHALL be removed at every assistant terminal state independently of eligibility, title validity or journal success. No complete lines means no mutation; multiple lines mean ambiguous, one nonfinal line means misplaced, and either case means no publication. Whitespace-only sanitized bodies and invalid explicit titles mean no publication. Malformed/incomplete prefixes and protected examples MUST remain literal rather than being guess-deleted.

Protected regions SHALL include fences opened after at most three spaces with at least three matching backticks or tildes, closed only by the same type with at least the opener length and a whitespace-only suffix; a backtick fence's opening info string cannot contain a backtick. Unclosed fences protect through end of message. Outside fences, only successfully paired maximal backtick runs of exactly equal length SHALL protect an inline span, including across logical lines and text blocks. An unmatched opener MUST remain literal and MUST NOT hide the rest of the answer; other opener lengths MUST still be considered. Outside a span, backslash escapes MUST be consumed before forming maximal opener runs: odd backslash parity escapes only the first following tick, so an unescaped suffix can open a span; even parity does not escape that tick. An unescaped maximal run MUST NOT be split. Inside an open span backslashes are ordinary content and an exact-length closer still closes. This SHALL be a narrow lexical contract, not a promise to infer arbitrary Markdown list/quote continuation or an author's intent. Explicit quote/list prefixes, indentation, escapes and fenced/paired-inline examples are not column-zero control lines; an otherwise bare reserved line remains an opt-in even when introduced as an example in prose.

Removal MUST delete only original control-line character ranges and their own LF/CRLF, retaining preceding line endings, trailing blank lines, empty text blocks, original block order, all non-text content and metadata. Adjacent text blocks SHALL be scanned in order without inserted separators and removal projected onto original offsets without merging blocks or splitting Unicode codepoints. The published UTF-8 bytes MUST equal concatenated original text bytes with only those ranges removed. An omitted title SHALL derive from the first nonblank sanitized text line, ignoring a leading Magic Context `§<decimal integer>§` and adjacent spaces/tabs in the title view only, continuing to the next line when that leaves no text. That view SHALL trim whitespace, remove unsafe title controls, take at most 160 complete Unicode codepoints and fall back to `关键回复` when needed; the body MUST NOT be changed by title derivation. An explicit title SHALL instead pass existing writer validation unchanged. Existing body limits MUST fail explicitly, never truncate, split or retry automatically.

Streamed control text MAY be temporarily visible with no fixed latency bound; raw stream events and terminal bytes already emitted are not retroactively erased. Finalized Pi transcript, final print stdout and subsequent model history SHALL contain no recognized complete control lines, as SHALL stored/Pulse current and historical bodies. Literal protected examples and incomplete aborted prefixes are not control metadata and remain visible.

#### Scenario: Exact grammar and invalid placement do not guess intent
- **WHEN** ordinary, malformed, indented, quoted, escaped, multiple, misplaced, empty-title and empty-body cases are parsed
- **THEN** only complete unprotected control lines are removed, and only one valid final line with a nonblank valid body/title can become a candidate
- **AND** a bare reserved final line introduced by prose still counts, while a code-protected example does not

#### Scenario: An escaped first tick leaves a suffix opener
- **GIVEN** the following literal input, whose first line has one backslash and two backticks and whose last line has one backtick:

````text
示例：\``
[[team-reply]]
`
````

- **WHEN** the product parser processes it alone, then with `答复。\n[[team-reply]]` appended (the latter `\n` denotes an actual LF)
- **THEN** the first case is entirely unchanged with no intent or writer; the second preserves the example and removes only the real final control line, leaving exactly one candidate
- **AND** treating the whole physical two-tick run as escaped makes this test fail

#### Scenario: Pairing obeys parity maximal runs and span closers
- **WHEN** odd/even backslash prefixes, backslashes before an in-span exact closer, differing run lengths, an unmatched opener followed by a valid pair, and cross-line/cross-block spans are parsed
- **THEN** only matched exact-length spans protect marker-looking lines; an unmatched opener does not protect to end, and an unescaped run is never split
- **AND** ignoring escapes entirely, ignoring the suffix of an escaped first tick, or treating backslashes as closer escapes each fails its respective control

#### Scenario: Offset deletion preserves CRLF and original blocks
- **WHEN** text blocks `甲\r\n[[team-` and `reply]]\r\n\r\n` are parsed alongside empty blocks, Unicode and non-text metadata
- **THEN** the corresponding blocks become `甲\r\n` and `\r\n`, with other fields unchanged, and the full published body is `甲\r\n\r\n`
- **AND** cross-block code examples retain their original bytes and no text blocks are merged or reordered

#### Scenario: Cleanup does not depend on successful publication
- **WHEN** a complete marker occurs in tool-use, length, error, aborted, invalid-title or journal-failure terminal messages
- **THEN** final messages omit its control range without publishing those ineligible sources or altering non-control content
- **AND** aborting at `[[team-` retains that literal incomplete prefix without publication

#### Scenario: Numbering is skipped only for a derived title
- **WHEN** a marked answer starts with a line containing only a Magic Context number and then a Unicode answer line, or carries an explicit unsafe title
- **THEN** the omitted title derives from the next nonblank line with no number and a codepoint-safe bound while the body retains every original number and whitespace
- **AND** the unsafe explicit title is rejected without being silently replaced by a derived title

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
