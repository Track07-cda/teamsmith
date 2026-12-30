## ADDED Requirements

### Requirement: Project setup and direct PM work do not require starting interaction

New projects SHALL offer the interaction entry by default but start it only on use. Existing projects SHALL require explicit adoption. First-use and daily guidance SHALL keep direct PM access. The user need not start both to land the first task. PM data use SHALL be confirmed with PM model setup or change. Guidance SHALL distinguish discussion, asking the PM for facts and relaying a decision from PM ownership of project records, delegation, independent review and authorized delivery.

#### Scenario: First task with or without discussion
- **WHEN** a newcomer follows first init then startup, or direct bootstrap, in either supported workflow
- **THEN** the user can find both entries and their actual availability, with no extra required question, plugin, model lookup, planning document or additional step for a direct PM task
- **AND** whether the PM model is explicit or taken from the saved Pi default, the same setup decision covers the stated PM scope; model resolution alone grants nothing
- **AND** preview starts neither role and writes nothing; project setup and PM startup neither ask for the interaction model nor start interaction; actual setup does not replace the user's conversation or claim a renamed window has connected

#### Scenario: An existing project chooses when to participate
- **WHEN** an old project reads updated guidance, refreshes ordinary instructions, runs bootstrap again or starts the PM without adopting interaction
- **THEN** none of those actions alone enables a new conversation, changes historical settings for it, restarts a role or alters work in progress
- **AND** the documented adoption path names the actual source, additional process and model use, shows what will change before authorization and distinguishes saved choices from capabilities actually loaded afterwards

#### Scenario: The assistant can disagree without taking charge
- **WHEN** a user questions a PM recommendation but has not chosen a change
- **THEN** the interaction role can compare alternatives and seek missing facts from the PM, not inspect project materials, issue work, modify configuration or make the choice
- **AND** a later clear decision goes to the PM without asking the user to switch roles; the PM still delegates product work and obtains independent verification
