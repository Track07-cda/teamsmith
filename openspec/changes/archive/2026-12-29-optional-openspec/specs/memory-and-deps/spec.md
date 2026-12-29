## REMOVED Requirements

### Requirement: magic-context and OpenSpec are required dependencies

**Reason**: The unconditional OpenSpec title no longer describes all projects.

**Migration**: Replace it with “Dependency checks respect the project workflow” below, retaining both failure cases. No existing project changes workflow or memory policy.

## ADDED Requirements

### Requirement: Dependency checks respect the project workflow

Magic-context remains required by default. OpenSpec is required by default for the OpenSpec workflow. `team doctor` SHALL fail with a concrete fix for each missing required dependency (memory package, CLI, spec directory). Each requirement switch at 0 downgrades its own failure to a warning; in the brief workflow the OpenSpec check at 0 is inapplicable, not a repair warning. The diagnostic switches MUST NOT select a workflow.

#### Scenario: A missing dependency fails the environment check

- **GIVEN** the default workflow, `TEAM_PI_SETTINGS_FILE` points at a fixture without magic-context and `TEAM_OPENSPEC_BIN=/nonexistent`
- **WHEN** `team doctor` runs
- **THEN** it exits non-zero, names both dependencies, and prints the fix command for each
- **AND** the same command with `TEAM_REQUIRE_MAGIC_CONTEXT=0 TEAM_REQUIRE_OPENSPEC=0` exits 0 and only warns

#### Scenario: A missing spec directory is a failure with a fix

- **GIVEN** the default workflow and `TEAM_SPEC_DIR` points at a directory that does not exist
- **WHEN** `team doctor` runs
- **THEN** it exits non-zero and the message contains the `openspec init --tools none` fix

#### Scenario: No implicit OpenSpec work for an opted-in project

- **GIVEN** an otherwise healthy brief project without the CLI or spec root
- **WHEN** setup finishes, doctor runs and an eligible worker is dispatched
- **THEN** doctor succeeds, none asks to install OpenSpec or initialize a root, and no spec root or phase files are created
- **AND** an explicit temporary `TEAM_REQUIRE_OPENSPEC=1` checks both prerequisites for that invocation and fails doctor, without changing the brief workflow or saved settings
- **AND** missing required memory still fails independently

#### Scenario: Warning-only diagnostics never exempt old work

- **GIVEN** an OpenSpec project with an unfinished change and a missing CLI or spec directory
- **WHEN** the effective `TEAM_REQUIRE_OPENSPEC` is 0
- **THEN** doctor warns rather than failing for that absence, setup and dispatch omit that required-dependency reminder, but spec anchors, change checks, independent assessment and archive prerequisites still apply
- **AND** a step needing the absent resource remains incomplete; a missing generated verification page uses the disclosed equivalent review, not the brief route

## MODIFIED Requirements

### Requirement: Tool resolution is visible

The OpenSpec CLI and spec root SHALL be configurable (`TEAM_OPENSPEC_BIN`, default `openspec`, an absolute path
allowed; `TEAM_SPEC_DIR`, default `openspec`) and the resolved values MUST be reported by `team paths` together with
the requirement switches and effective `spec_workflow` (`openspec` or `brief`), so the PM never has to guess which binary and directory are in use.

The resolved JS runtime SHALL be reported the same way: `team paths` MUST carry `js_runner` (the resolved path —
`TEAM_JS_BIN` first, else `node`, `bun` or `tsx` on `PATH`) and `require_js` (the effective value of
`TEAM_REQUIRE_JS`, default `1`) next to the existing keys.

The `flock` utility needed for serialized Standby/Reminder mutation SHALL likewise be resolved and shown as `flock_runner` by `team paths`. `team doctor` SHALL name a missing or unusable executable and its concrete repair; it MUST NOT claim serialized mutations are available without it. Mutation against a filesystem that does not support the exclusive lock SHALL fail visibly without an unlocked fallback. This is an additional OS utility requirement even for Standby in a project without Reminders, not a new scheduler service.
#### Scenario: Paths expose the resolved tools

- **WHEN** `team paths` runs with `TEAM_OPENSPEC_BIN=/usr/bin/true TEAM_SPEC_DIR=openspec`
- **THEN** the output contains `"/usr/bin/true"` as the OpenSpec binary and `"openspec"` as the spec directory

#### Scenario: Paths expose the resolved runtime

- **WHEN** `team paths` runs with `TEAM_JS_BIN=/usr/bin/node`, and then with `TEAM_REQUIRE_JS=0`
- **THEN** the first output contains `"/usr/bin/node"` as `js_runner` and `"1"` as `require_js`, and the second
  contains `"0"` as `require_js`

#### Scenario: Missing flock is visible and does not silently downgrade Standby

- **GIVEN** a verified project on a PATH without `flock` and with no Reminders
- **WHEN** `team paths`, `team doctor` and `team standby on --reason test` run
- **THEN** paths exposes the unresolved lock utility, doctor identifies it and its repair, and Standby fails without an unlocked write

#### Scenario: Unsupported lock operation is diagnosed

- **GIVEN** `flock` resolves but exclusive locking the actual canonical project-state filesystem fails
- **WHEN** a Reminder mutation is attempted
- **THEN** it fails visibly without changing the authority and the diagnostic identifies the lock or filesystem failure

#### Scenario: Settings distinguish selection from diagnostics

- **GIVEN** an old project and a new brief project both using `TEAM_REQUIRE_OPENSPEC=0`, and a new project created without a workflow option
- **WHEN** the caller compares `team paths`, `team config list` and `team config list --json` before and after selecting another approved command file
- **THEN** all three distinguish legacy OpenSpec from saved `brief` and saved `openspec`, identify the selected command file and show the same effective project workflow and its source, separately from the diagnostic setting
- **AND** paths reports `require_openspec` as "0" for both original zero settings, but `spec_workflow` as "openspec" and "brief" respectively; an invocation override changes the effective check, not the stored setting or choice
- **AND** the workflow is not a Bash key or an editable setting; the existing key records and write fingerprint still describe the selected command file only. A settings edit cannot change the choice or rewrite the JSON, and a stale read cannot present a new file version with the previous choice

### Requirement: Spec management belongs to OpenSpec

teamsmith MUST NOT grow a second, rival requirement/specification format: the only specification artifacts in an OpenSpec
project are the OpenSpec specs under `TEAM_SPEC_DIR`, and its change workflow is OpenSpec's. A brief project SHALL use existing decisions and task records for approved work, not a substitute spec tree. A behavior promise that
cannot be made falsifiable yet MUST be written as prose in `references/` instead of being turned into a requirement.

#### Scenario: No rival requirement tree

- **WHEN** every Markdown file in the repository is searched for `### Requirement:` blocks
- **THEN** all of them live under `openspec/specs/`, and none under `skills/teamsmith/`

#### Scenario: An invalid spec fails the project gate

- **GIVEN** a change whose delta would drop a scenario from an existing requirement (the measured defect class:
  both arbiters were run against exactly this shape on 2026-09-16)
- **WHEN** the project gate runs (`TEAM_GATES`), and when the phase-5 trial archive runs on a scratch copy
- **THEN** `openspec validate --all --strict` refuses the change at gate time, and the trial archive refuses it with
  "scenario(s) not present in the modified block" — the base specs themselves are only ever written through archive
  (direct edits are out of process), so no gate can see a base spec that archive did not produce
- **AND** restoring the scenario in the delta makes both pass

### Requirement: A JS runtime is a required dependency

The JS runtime the panel bundle runs on SHALL be required: `team doctor` MUST fail (non-zero) when none of
`node`, `bun` and `tsx` resolves on `PATH` and `TEAM_JS_BIN` names nothing usable, and when the resolved runtime's
major version is below the minimum the shipped panel bundle declares (`node` 20 or `bun` 1.3 today). The failure MUST
name the path or version it resolved and print the fix. `TEAM_REQUIRE_JS=0` SHALL downgrade this one check to a
warning; it does not give the panel a degraded mode of its own — the panel still requires a runtime (`panel`).

#### Scenario: A machine without a JS runtime fails the environment check

- **GIVEN** a `PATH` without `node`, `bun` and `tsx`, `TEAM_JS_BIN` unset, and the other required dependencies still
  resolvable (a stub OpenSpec CLI on `PATH` and `TEAM_REQUIRE_MAGIC_CONTEXT=0`)
- **WHEN** `team doctor` runs, and then `TEAM_REQUIRE_JS=0 team doctor` runs
- **THEN** the first run exits non-zero, names node and bun and prints the fix
- **AND** the second exits 0 and only warns

#### Scenario: An unusable or too-old runtime is named

- **GIVEN** `TEAM_JS_BIN` pointing first at a file that is not executable and then at a shim that prints `v18.0.0`
- **WHEN** `team doctor` runs against each of the two
- **THEN** the first run exits non-zero and names that path, and the second exits non-zero naming the version `18` and
  the required minimum
