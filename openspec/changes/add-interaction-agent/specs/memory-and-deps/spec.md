## ADDED Requirements

### Requirement: Interaction model selection is independent of delivery policy

Project setup and direct PM use SHALL NOT require an interaction model. On first use of the interaction Agent, the user SHALL choose its model separately, without a PM preselection. The choice SHALL be saved and changeable independently through existing model validation and settings controls, not a worker category. Private conversation content MUST NOT be sent without permission covering that service and use.

#### Scenario: Independent changes and no silent switch
- **GIVEN** the saved PM model differs from its last launch
- **WHEN** the user first opens interaction, explicitly chooses the same model as the PM, later previews and authorizes a different interaction model with a nested name and suffix, then changes PM or task policy
- **THEN** preview writes nothing, the authorized change is auditable, the interaction choice survives the later changes, and neither active conversations nor recorded assignments switch identity
- **AND** neither saved nor running PM model was preselected; declining selection starts no interaction model, and users can distinguish the saved choice from an actual launch
- **AND** service and cost implications are visible before use; even with the same model, no private content is transmitted under PM permission alone, including restored history or handover on a service change
- **AND** an absent interaction choice alone does not invalidate an old project; invalid input is diagnosed, not silently replaced by another provider or a worker model

### Requirement: Private discussion and project evidence have separate recovery sources

Without a memory plugin, interaction SHALL recover the user's recorded reasons for choices, commitments and unanswered questions where available from its own history or handover, and obtain project facts and corrections only from the PM. The PM SHALL check current project evidence, not treat a handover, memory hit or conversation as the formal record. Unrelated private material MUST NOT be forwarded, injected into project records or exposed through shared diagnostics.

#### Scenario: Rejoin after a direct PM correction
- **GIVEN** a private reason an option was rejected, an outstanding promise, a completed step and a newer decision given directly to the PM
- **WHEN** both roles restart without memory tools, including a fresh conversation with a valid handover
- **THEN** interaction can explain the reason and promise, learns the correction and verified result from the PM, and follows up only on what remains; missing history is disclosed rather than invented
- **AND** the PM checks current project evidence before supplementing an answer; clearing outstanding questions does not erase stop or completion evidence while old submissions can return, and a missing original is not new permission

#### Scenario: A personal aside travels no further
- **WHEN** a request combines a personal detail with a necessary limit on execution
- **THEN** the PM and affected workers receive the necessary meaning and complete limit but not the aside; inseparable material is clarified before forwarding, not silently shortened
- **AND** unrelated detail is absent from peer input, ordinary inboxes, PM key replies, shared memory, diagnostic output and tracked project files
