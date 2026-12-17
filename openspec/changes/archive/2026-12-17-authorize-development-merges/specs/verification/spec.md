# Spec Delta

## ADDED Requirements

### Requirement: Review guidance separates evidence from merge authority and completion

Generated review checklists and follow-up instructions SHALL distinguish the result for the reviewed revision from PM acceptance, applicable merge and remote permissions, and completion. They SHALL apply the daily development-merge rule without inferring permission from PASS or inviting PM product edits. This guidance MUST NOT change verdicts, execution, delivery requirements or prior records.

#### Scenario: A passing run still needs a decision about this candidate

- **WHEN** a PM follows the PASS checklist for a candidate
- **THEN** it calls for checking the brief against the actual change, revision and original independent evidence, including the applicable assessment, and checking authority before integration, not automatic merge, push or closure
- **AND** the PM can use standing authority for a qualifying local development merge; missing evidence, self-review, or a different candidate requires independent verification of the intended revision before merging
- **AND** guidance settles task records before pinning the candidate, limits any authorized record commit to reviewed record paths without including other staged work, and leaves product changes to the authorized worker
- **AND** if late records move reviewed A to B, even a clean `--pre-merge` result does not clear B: inspect the actual A-to-B diff, have a non-author verify B for the affected scope with unchanged evidence reused, and reassess B before merging

#### Scenario: A failed or incomplete run grants nothing

- **WHEN** the result is failure, timeout, skipped, incomplete or a refusal before checks ran
- **THEN** the work remains pending, without a go-ahead or PM self-repair instruction; distinguish absent evidence from a product failure and arrange appropriate independent verification or return product corrections to an authorized worker
- **AND** on a product conflict the PM stops integration rather than choosing a side or regenerating files; an authorized worker reconciles on the task branch and the new candidate needs independent verification, or the PM records the blocker if no eligible worker has scope

#### Scenario: The same evidence is not used twice

- **WHEN** an authorized merge has occurred or a late product change is found by `team review --post-merge`
- **THEN** the original verifier checks the actual merged revision; neither inspection nor candidate PASS substitutes for that verification, and any new candidate needs fresh independent review and applicable authority before another merge
- **AND** PM acceptance of passing merged-revision evidence remains necessary before done, close as done or archive; outstanding required delivery, including any required but unauthorized push, remains pending, and archive confirmation is still separate
