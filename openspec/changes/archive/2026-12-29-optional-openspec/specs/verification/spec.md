## MODIFIED Requirements

### Requirement: The same verifier checks the merged revision before done and archive

After the PM merges the candidate, the same verifier MUST resume verification on the merged revision, recording its identity, revision, applicable gate commands/results and applicable assessment (OpenSpec for changes, approved scope and actual outcomes for brief projects). The PM MUST accept passing post-merge evidence before marking the work done or proceeding to archive. Pre-merge evidence or the inspection-only `team review --post-merge` MUST NOT substitute for that run.

#### Scenario: A merge creates a new verification target

- **GIVEN** a verifier completed the candidate review and PM merged the implementation
- **WHEN** the merged revision is ready for final verification
- **THEN** PM supplies a clean detached checkout of that revision and the same verifier resumes its assignment, runs the applicable gates and assessment, and retains both candidate and merged revision receipts in its report
- **AND** the latest centralized review identifies the verified merged SHA; a failed or incomplete result keeps the work pending and prevents archive authorization

#### Scenario: Execution ownership is consistent at each merged-tree instruction

- **WHEN** the merged-tree instructions in `references/workflows.md` phase 4 and `references/openspec.md` phase 4 and PM verify-checklist row are followed
- **THEN** all three name the same verifier as executor and PM as acceptance/done owner, without a PM-run gate or a missing post-merge check
- **AND** local/forge examples place done/close after accepted evidence; selected/full/milestone coverage semantics are preserved, and the two currently authorized changes require no retrospective rerun

#### Scenario: Two reviews of the implementation, not a review of the reviewer

- **GIVEN** the PM has pinned the implementation candidate and committed report and assigned an eligible non-author in a brief project
- **WHEN** the verifier evaluates the candidate and, after authorized integration, resumes on the actual merged commit
- **THEN** both runs use clean PM-prepared independent checkouts and the implementation ID with an explicit revision, identifying the actual worker, full commit, checkout, applicable brief version, checks, outputs, missing checks and scope findings
- **AND** before any replacement the original implementation review and log are retained separately; both receipts remain accessible from the verifier's committed report, and the latest central execution record identifies the merged version
- **AND** the PM checks original results and actual differences at each decision; a missing implementation report, wrong worker, missing applicable result, changed scope or unverified revision cannot be accepted on a passing summary alone
- **AND** the OpenSpec assessment is marked inapplicable with a reason; neither worker nor PM runs a substitute archive

### Requirement: Ordinary project reviews do not require Teamsmith maintenance files

From a runtime-only installation, `team review` SHALL run the project's unchanged `TEAM_GATES` in its independent checkout, with the existing review identity, timeout, verdict and record rules. A project command that fails because it calls an unavailable maintenance file SHALL still produce a failed review. Reviews MUST NOT rewrite, skip or replay project commands to adapt to the installation.

#### Scenario: The installed CLI runs the project's test once
- **GIVEN** a runtime-only package with no maintenance files and an independent checkout with a project test that records its working directory and an invocation receipt
- **WHEN** an eligible non-author runs `team review <ID> --dir <checkout>` with that test configured
- **THEN** the receipt shows one invocation in the independent checkout, and the review names that checkout's revision and configured command and reports its actual passing result
- **AND** it does not need Teamsmith smoke or section data to perform or report the review

#### Scenario: A legacy direct reference still fails if its file is gone
- **GIVEN** the same installation and a project's configured command that directly invokes the former installed `tests/smoke.sh`
- **WHEN** an eligible non-author reviews an independent checkout
- **THEN** the command's missing-file failure is recorded as `FAIL` with a nonzero review exit, and project settings and review command bytes are unchanged

#### Scenario: Matching workflows do not prove the right check ran

- **GIVEN** two projects using the same workflow and distinct checks in the intended project's main, approved external and worker-local command files
- **WHEN** the verifier runs the candidate and merged reviews from its own working directory using the approved external source
- **THEN** each independent checkout records exactly the agreed check once for its own revision; the verifier identifies the calling project, actual source, effective command and invocation evidence in each round, not just the workflow or settings listing
- **AND** checks from the main, worker-local or foreign source do not run. If a different invocation or environment would substitute another check, the PM and verifier reconcile the source and effective command before proceeding; even a passing substitute is not accepted

#### Scenario: The project itself can require OpenSpec even in a brief workflow

- **GIVEN** a configured project check which invokes a missing OpenSpec CLI directly or through a project script
- **WHEN** the independent verifier runs the project review
- **THEN** the original check runs once in the independent checkout and its failure is recorded, without stripping, bypassing or retrying it
- **AND** an empty check does not count as passing; the PM must arrange an agreed executable check before accepting delivery

## ADDED Requirements

### Requirement: An ordinary verification assignment identifies one independent subject

For a brief project's `phase: verify`, dispatch, preview and stopped-worker recovery SHALL require one distinct implementation task as the sole dependency, consistent task and board identities, a unique verification link and a different actual recipient. Missing, ambiguous or conflicting evidence MUST stop that launch before a window, assignment or board change, even with force. The PM MUST also exclude all actual authors including contributors to corrections.

#### Scenario: A delivered task can be reviewed before it is done

- **GIVEN** one ordinary implementation in review and a verification task created for a different worker with the implementation as its sole dependency
- **WHEN** the PM assigns that worker with the verification role in the header
- **THEN** the worker can start before implementation closure; neither completion of the dependency nor a Pulse suggestion is required
- **AND** the PM checks actual contributors against history and returns an assignment to a contributor for reassignment even when the recorded owner differs

#### Scenario: Conflict is not independence

- **WHEN** preview or launch encounters a missing, repeated, multiple, self or verification dependency, missing or duplicate task records, conflicting IDs, an unknown owner, a board/brief owner or target mismatch, an actual recipient other than the named verifier, or a verifier who owns the implementation
- **THEN** it refuses nonzero, identifies the conflicting task or field and leaves evidence intact
- **AND** a second matching verification task for the same verifier and subject, even an old done row still eligible for linking, does not establish a unique link

#### Scenario: Recovery checks the original assignment as well as the current pair

- **GIVEN** a stopped verifier with a valid prior assignment
- **WHEN** the PM previews recovery or attempts continuation after the verification role has disappeared, its dependency and board row have both moved to another otherwise valid implementation, or ownership now conflicts
- **THEN** no continuation starts; the PM must reconcile the records and assign different work separately; even `dispatch --fresh` cannot rebind a known subject or role on that task
- **AND** keeping the same subject while supplying the authorized merged revision permits the original verifier to continue; the PM and verifier separately check that revision against the intended delivery

#### Scenario: An unusable record is not a known change of subject

- **GIVEN** a legacy, incomplete or malformed assignment, including a missing subject on a brief-project assignment
- **WHEN** ordinary continuation is attempted
- **THEN** it stops without guessing an identity; after reconciling disk evidence for the original work the PM can still use explicit fresh takeover with full current validation, current policy or explicit model selection, a new SID and preserved evidence
- **AND** unresolved or known reassignment is not permission for the PM to use that remedy

#### Scenario: The delivered prompt and saved subject come from one checked decision

- **WHEN** a role, owner or dependency changes after the initial locked check during prompt or launch preparation but before the last comparison preceding publication
- **THEN** the changed inputs stop launch before a new prompt, assignment, window or board update is published
- **AND** a successful launch uses the same checked role and subject for the actual prompt and committed assignment; an edit after that comparison cannot splice a new subject into either, and a worker finding a later mismatch stops before work
