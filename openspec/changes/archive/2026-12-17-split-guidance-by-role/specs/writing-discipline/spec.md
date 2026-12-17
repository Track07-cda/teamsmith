# writing-discipline delta

## MODIFIED Requirements

### Requirement: The rule travels on its surfaces, and the review holds it rather than the gate

The writing rule SHALL travel with the tool on the worker Skill's report guidance, PM template, protocol reference and PM review runbook rather than living only in project memory. Those surfaces SHALL state the answer-first, evidence-backed-caution and finding-consequence obligations assigned to them. Human review SHALL hold the rule; no gate assertion or exit code SHALL claim to judge live wording. The shared AGENTS managed section need not reproduce the worker's report guidance.

#### Scenario: Each surface carries what it owes

- **WHEN** the worker Skill's report guidance, the PM template, the protocol reference and the review runbook are read
- **THEN** each states the obligations listed for it, and the protocol's user-facing section still carries the vocabulary rule it already had
- **AND** no gate section holds this wording, so the correctness gate is green whether or not those sentences are present

#### Scenario: A surface that loses the rule is a reading finding, not a silent pass

- **WHEN** a later change removes the block from one of the surfaces and its diff is reviewed
- **THEN** the reviewer reports the surface that lost the rule, because reading — not the gate — is what holds this requirement
- **AND** the shipped text states that limit instead of claiming a check that does not exist

#### Scenario: Evidence-backed boundary statements survive the change

- **WHEN** the change's diff over the shipped surfaces is read
- **THEN** every deleted sentence is shown to name no fact or gap, or its evidence and consequence are shown preserved at the designated home
- **AND** no sentence that carries its evidence is lost in the move

#### Scenario: The named surfaces carry their distinct obligations
- **WHEN** `skills/teamsmith-worker/SKILL.md`, `templates/pm-prompt.md.tmpl`, the protocol reference's user-facing section and `references/workflows.md`'s verification section are read
- **THEN** the worker guidance tells the worker to answer the brief's question before its evidence, delete unsupported cautions, keep evidence-backed boundaries and state what each finding changed
- **AND** the PM template carries those four obligations in its existing user-facing-output section
- **AND** the protocol reference states the criterion and its reason while preserving its vocabulary rule
- **AND** the review runbook requires every finding to state its consequence and rejects unsupported cautions and the idea that longer or more defensive reports are stronger evidence

#### Scenario: Review owns the wording judgement
- **WHEN** the protocol reference, review runbook and gate are inspected
- **THEN** the reference and runbook state that no tool verifies a live author's compliance and the gate claims nothing about it
- **AND** the writing discipline adds, changes or removes no gate assertion or exit code, so a later wording loss is a review finding rather than a gate result
