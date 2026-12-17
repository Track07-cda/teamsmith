# Spec Delta

## ADDED Requirements

### Requirement: Implementation approval covers qualified local development merges

The daily Teamsmith skill SHALL explain once that user approval to implement includes PM authority to merge the approved work cleanly into a local target explicitly designated for development integration only. The exact in-scope candidate must pass independent non-implementer verification and PM review of the actual diff and original evidence. With no unresolved major risk, pause or stricter restriction, guidance SHALL direct the PM to proceed without another request or a project setting.

#### Scenario: Purpose decides, not spelling or branch protection

- **GIVEN** all other conditions hold and the actual local target matches the user or project's explicit development-only designation
- **WHEN** the PM considers integration into that target, even if it is called `main` or `integration`
- **THEN** the PM proceeds without asking again, including for work already underway under this rule
- **AND** if instead `dev` also serves releases, only a name, protected status or VCS mode is known, or the instructions and actual target disagree, the default does not apply; resolve ambiguity and check separate authority before acting, without switching targets or changing settings by inference

#### Scenario: The decision uses the current scope and restrictions

- **WHEN** only a proposal was requested, a change exceeds approval, a major risk remains unresolved, or the user pauses work or requires individual consent
- **THEN** the PM respects that boundary even for an independently verified development candidate; a proposal does not authorize implementation, and the PM advances only unaffected work allowed by the instruction
- **AND** project restrictions, including a mandatory forge-first route, cannot be bypassed by landing locally first

#### Scenario: Local authority ends before remote and release operations

- **WHEN** the permitted local merge needs a subsequent push but no such permission exists
- **THEN** the PM stops before pushing; if separate standing approval covers only that specific synchronization, the PM may perform it as authorized without extending it to any other destination or action
- **AND** neither the default nor PM ownership, credentials or `--yes` authorize remote writes, PR/MR operations, release-branch changes, tags, publication or production work; a forge rejection does not authorize another route, a comment or closure

#### Scenario: Starting and adopting the instructions does not grant new project permissions

- **WHEN** a reviewer follows first setup, PM startup, daily work, shared instructions, merge examples and existing-project adoption guidance
- **THEN** setup can use known project rules without another required question; startup retains a local approval reminder and points to the daily merge rule; shared AGENTS and PROTOCOL do not duplicate that procedure or imply unconditional approval
- **AND** following the removed `team merge` or `team pr` command or its migration advice leads to the same decision: both commands still refuse with exit 2, no implied permission to push, open or merge a PR/MR or delete branches, and no completion before required delivery and PM acceptance of the original verifier's merged-revision evidence
- **AND** the reviewer checks the actual instruction source, target and local restrictions; new instructions do not automatically replace old copies, project or branch files or active session context, and conflicting restrictions are not silently relaxed
- **AND** explicit refresh and tool-source upgrade permissions remain separate, including each required preview and approval; a development merge is not an exception to those requirements
