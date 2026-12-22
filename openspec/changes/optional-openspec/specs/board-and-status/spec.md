## MODIFIED Requirements

### Requirement: `done` means landed and pushed

In the OpenSpec workflow a task SHALL be marked `done` only after the review record says `PASS` **and** the task branch is an ancestor of the
protected branch **and** the protected branch is pushed. The PM verifies this with git (`git merge-base
--is-ancestor <branch> <protected>` must exit 0; `git status -sb` must not be ahead of the upstream) — status is not
evidence by itself.

#### Scenario: An unmerged branch cannot be done

- **GIVEN** task branch `task/T1.1-*` whose commits are not in the protected branch
- **WHEN** `git merge-base --is-ancestor task/T1.1-* <protected-branch>` runs
- **THEN** it exits 1, so the task must stay `review` (or `wip`) and must not be closed as `done`

#### Scenario: A merged and pushed branch may be done

- **GIVEN** the same branch after `merge --squash` + commit + push to the protected branch, and a review record with
  `PASS`
- **WHEN** `git merge-base --is-ancestor <the squash commit> <protected-branch>` runs and the branch is pushed
- **THEN** it exits 0 and `team board set <ID> done` may be used

## ADDED Requirements

### Requirement: Brief-project completion requires accepted implementation and verification evidence

The PM SHALL mark or close ordinary implementation and verification tasks as done only after accepting both passing independent runs and confirming actual delivery under the project's existing authority. The implementation record documents execution; the verification task record documents PM acceptance. A successful board operation or Pulse notice MUST NOT be treated as that decision.

#### Scenario: A local delivery can close both tasks normally

- **GIVEN** both reviews passed, the authorized local target contains the reviewed work, the two reports are committed and the project's delivery requirements are met
- **WHEN** the PM accepts the merged evidence
- **THEN** the implementation ID has its latest native PASS and log, and the verification ID has a distinct PM acceptance record with `判定: **PASS**` linking the execution record, verifier report, both receipts and verified merged commit
- **AND** the PM can close both IDs directly without a prior board edit, force, a fabricated verification run against the verifier, a push or an archive; the PM confirms both rows read done, both workers are released and both records survive closure rather than relying on a success message

#### Scenario: Completion is not implied by a tool result

- **WHEN** a result is absent, failed, timed out, skipped, unknown, stale or incomplete, including a merged failure after candidate success
- **THEN** the PM keeps both tasks pending, preserves the results and arranges correction or independent verification even if a status command would accept a committed report plus ancestry or a zero exit
- **AND** an ambiguous or source-only Pulse entry neither prevents manual inspection of the native records nor proves acceptance

#### Scenario: Landing and remote obligations are checked separately

- **WHEN** the project uses a regular merge, a squash or required remote delivery
- **THEN** the PM checks inclusion in the intended target by ancestry for a normal merge or the actual integrated commit and content for a squash, not merely a matching title
- **AND** a required push must be authorized and confirmed against the remote before completion; neither PASS nor a local merge authorizes any additional action
