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

Without a memory plugin, interaction SHALL recover available reasons, commitments and open questions from its own history or handover, and obtain project facts and corrections only from the PM. The PM SHALL distinguish current decisions, formal records and verified results. Authorized question and evidence content may remain in PM context. Neither role gains the other's history. Private discussion MUST NOT be forwarded or entered in project records.

#### Scenario: Rejoin after a direct PM correction
- **GIVEN** a private reason an option was rejected, an outstanding promise, a completed step and a newer decision given directly to the PM
- **WHEN** both roles restart without memory tools, including a fresh conversation with a valid handover
- **THEN** interaction can explain the reason and promise, learns the evidenced correction and verified result only from the PM where available, and follows up only on what remains; missing history is disclosed rather than invented
- **AND** the PM checks current decisions, records and actual results before supplementing an answer; conversation, handover and memory do not replace formal records; where the correction cannot be recovered from available evidence the gap is reported, not inferred from an old plan, summary or session identity
- **AND** clearing outstanding questions does not erase stop or completion evidence while old submissions can return, and a missing original is not new permission

#### Scenario: A personal aside travels no further
- **WHEN** a project question or instruction includes a personal detail
- **THEN** only the shareable question goes to the PM for a fact check; for an instruction the PM and affected workers receive the necessary meaning and complete limits but not the aside; inseparable material is clarified before forwarding, not silently shortened
- **AND** unrelated detail is absent from peer input, ordinary inboxes, PM key replies, shared memory, diagnostic output and tracked project files
- **AND** even when the PM sees the necessary exchange in later prompts, continuation or compaction, neither it nor a later retelling of the internal correspondence appears in key replies, ordinary inboxes, notifications or shared diagnostic captures; independently eligible marked user answers before and after still publish under the usual rules, even about the same project fact
