## REMOVED Requirements

### Requirement: magic-context and OpenSpec are required dependencies

**Reason**: A shared mandatory default no longer describes new projects.

**Migration**: Use “Magic Context and OpenSpec have independent dependency checks” below in place of this requirement. Both original failure scenarios continue there; OpenSpec policy is unchanged. Do not migrate project files.

## ADDED Requirements

### Requirement: Magic Context and OpenSpec have independent dependency checks

Magic Context SHALL be recommended for long-lived PM sessions, not required for a new project. OpenSpec SHALL remain required by default. `team doctor` MUST fail with a concrete fix for each missing required dependency: undetected Magic Context in strict mode, unresolved OpenSpec CLI or missing spec directory. Each switch at 0 SHALL downgrade only its own check to a warning. Detection MUST NOT be presented as proof of live recall.

#### Scenario: A missing dependency fails the environment check

- **GIVEN** an otherwise healthy project with `TEAM_REQUIRE_MAGIC_CONTEXT=1`, the default OpenSpec requirement, `TEAM_PI_SETTINGS_FILE` pointing at a fixture without Magic Context and `TEAM_OPENSPEC_BIN=/nonexistent`
- **WHEN** `team doctor` runs
- **THEN** it exits non-zero, names both dependencies, and prints the fix command for each, including the Pi package, settings override and strictness override for Magic Context
- **AND** with only `TEAM_REQUIRE_MAGIC_CONTEXT=0` it still fails for the CLI; with only `TEAM_REQUIRE_OPENSPEC=0` it still fails for Magic Context
- **AND** the same command with `TEAM_REQUIRE_MAGIC_CONTEXT=0 TEAM_REQUIRE_OPENSPEC=0` exits 0 and only warns

#### Scenario: A missing spec directory is a failure with a fix

- **GIVEN** `TEAM_SPEC_DIR` points at a directory that does not exist
- **WHEN** `team doctor` runs
- **THEN** it exits non-zero and the message contains the `openspec init --tools none` fix
- **AND** with only that directory missing, `TEAM_REQUIRE_OPENSPEC=0` makes it warn and exit 0, independently of the Magic Context setting

#### Scenario: A first project can proceed without the package

- **GIVEN** no project configuration, no overrides and no detectable Magic Context package
- **WHEN** the user checks the environment, initializes with `team init` or `team bootstrap` and checks again with all other prerequisites satisfied
- **THEN** `team paths` reports `require_magic_context` as `"0"` and `require_openspec` as `"1"` before and after; the generated configuration explicitly saves those values
- **AND** the Magic Context row warns that the package was not detected and points to project records; it does not block setup or require installation, and the post-setup `team doctor` exits 0
- **AND** a missing recommended package is not reported as a missing requirement during bootstrap or dispatch; neither command installs it or changes Pi settings for it
- **AND** in a second equally fresh project with only `TEAM_REQUIRE_MAGIC_CONTEXT=1` supplied for the first bootstrap, **that bootstrap** warns about missing Magic Context but succeeds; it saves 0, and without the override `team paths` reports `"0"` and `team doctor` succeeds

#### Scenario: Existing policy survives reuse and temporary overrides

- **GIVEN** otherwise valid existing projects with `TEAM_REQUIRE_MAGIC_CONTEXT` saved as 1, 0, absent or empty respectively, and no detectable package
- **WHEN** the user reads configuration, checks paths and runs doctor before and after ordinary init or bootstrap re-entry
- **THEN** saved values and absence remain intact; `team config list --json` distinguishes unset from explicitly empty, `team paths` reports respectively `"1"`, `"0"`, `"1"`, `"1"`, and only the second doctor run among those four projects succeeds
- **AND** an environment override of 0 or 1 changes the corresponding effective check and paths for that invocation only; removing the override restores the original result without changing the file
- **AND** in strict mode bootstrap and an otherwise eligible dispatch warn about missing Magic Context without blocking; in recommended mode they omit that dependency warning

#### Scenario: Explicit full re-render is not ordinary reuse

- **GIVEN** an otherwise valid main-worktree target with a strict setting and a distinct readable file selected by `--config` with the setting at 0
- **WHEN** a separately authorized `team init --force` succeeds with no environment override
- **THEN** the selected file is unchanged and the main target explicitly carries the new template value 0; guidance warns before use that a full re-render can replace settings including strict checks
- **AND** reversing the two files' values or supplying a temporary 1 over a target at 0 still yields a saved 0, not the selected or effective value
- **AND** for prior target values 1, 0, unset and empty, reading the rebuilt target without selection or override shows an explicit 0 in the file, `set=true` and `value="0"` in `team config list --json`, and `"0"` in `team paths`

#### Scenario: Package metadata is not a session check

- **GIVEN** a selected Pi settings file mentioning the package and an adjacent package manifest with a version, but no live tool in the PM session
- **WHEN** `team doctor` runs even in strict mode
- **THEN** it reports the detected version without claiming a loaded extension, usable tools or accessible history; the metadata check itself passes
- **AND** a settings mention alone or an entry only in the project plugin inventory without the selected settings and version evidence yields “not detected” under the applicable policy, not a claim that the tool is absent from the session

#### Scenario: Handover works without recall and recall does not replace evidence

- **GIVEN** a valid project with a documented decision, a completed task and a separate unfinished assignment
- **WHEN** a fresh PM without Magic Context takes over and continues the unfinished work
- **THEN** the PM can identify the decision and next action from project records, dispatch eligible work, receive a worker notification and resume a stopped valid assignment with its recorded identity without repeating the completed task
- **AND** when actual recall tools are available, even with `TEAM_REQUIRE_MAGIC_CONTEXT=0`, the PM can use them to find earlier context but checks against the project records and preserves decisions, pending work and evidence there even if recall fails or disagrees

## MODIFIED Requirements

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
