## MODIFIED Requirements

### Requirement: Dependency checks respect the project workflow

Magic Context SHALL be recommended for long-lived PM sessions, not required for new projects. OpenSpec is required by default for the OpenSpec workflow. `team doctor` SHALL fail with a concrete fix for each missing required dependency (memory package, CLI, spec directory). Each switch at 0 reduces only its own failures to warnings, except that both OpenSpec checks at 0 in brief are inapplicable. Diagnostic switches MUST NOT select a workflow. Package detection MUST NOT imply live recall.

#### Scenario: A missing dependency fails the environment check

- **GIVEN** an otherwise healthy OpenSpec project with `TEAM_REQUIRE_MAGIC_CONTEXT=1`, the default OpenSpec requirement, `TEAM_PI_SETTINGS_FILE` pointing at a fixture without Magic Context and `TEAM_OPENSPEC_BIN=/nonexistent`
- **WHEN** `team doctor` runs
- **THEN** it exits non-zero, names both dependencies, and prints the fix command for each, including the Pi package, settings override and strictness override for Magic Context
- **AND** with only `TEAM_REQUIRE_MAGIC_CONTEXT=0` it still fails for the CLI; with only `TEAM_REQUIRE_OPENSPEC=0` it still fails for Magic Context
- **AND** the same command with `TEAM_REQUIRE_MAGIC_CONTEXT=0 TEAM_REQUIRE_OPENSPEC=0` exits 0 and only warns

#### Scenario: A missing spec directory is a failure with a fix

- **GIVEN** the default OpenSpec workflow and requirement, and `TEAM_SPEC_DIR` points at a directory that does not exist
- **WHEN** `team doctor` runs
- **THEN** it exits non-zero and the message contains the `openspec init --tools none` fix
- **AND** with only that directory missing, `TEAM_REQUIRE_OPENSPEC=0` makes it warn and exit 0, independently of the Magic Context setting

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

#### Scenario: A first project can proceed without the package

- **GIVEN** fresh projects without configuration, overrides or detectable Magic Context
- **WHEN** the user checks the environment, creates each project with `team init` or direct `team bootstrap` and checks again with the other prerequisites for its workflow satisfied
- **THEN** before creation `team paths` reports `require_magic_context` as `"0"` and `require_openspec` as `"1"`; without a workflow option creation saves those settings in Bash and `openspec` in the project JSON, and paths still reports those values
- **AND** with `--workflow brief` on the first write the project JSON saves `brief`, Bash saves both checks at 0 and paths reports both as `"0"`; neither preview nor a diagnostic override selects the workflow
- **AND** on both routes the Magic Context row warns that the package was not detected and points to project records; it does not block setup or require installation, and the post-setup `team doctor` exits 0
- **AND** a missing recommended package is not reported as a missing requirement during bootstrap or dispatch; neither command installs it or changes Pi settings for it
- **AND** in a second equally fresh project with only `TEAM_REQUIRE_MAGIC_CONTEXT=1` supplied for the first bootstrap, **that bootstrap** warns about missing Magic Context but succeeds; it saves 0, and without the override `team paths` reports `"0"` for memory and `team doctor` succeeds

#### Scenario: Existing policy survives reuse and temporary overrides

- **GIVEN** otherwise valid existing projects (legacy OpenSpec or either saved workflow) with `TEAM_REQUIRE_MAGIC_CONTEXT` saved as 1, 0, absent or empty respectively, and no detectable package
- **WHEN** the user reads configuration, checks paths and runs doctor before and after ordinary init or bootstrap re-entry
- **THEN** saved values and absence remain intact, including a legacy OpenSpec diagnostic 0 without project JSON; `team config list --json` distinguishes unset from explicitly empty, `team paths` reports respectively `"1"`, `"0"`, `"1"`, `"1"`, and only the second doctor run among those four projects succeeds
- **AND** an environment override of 0 or 1 changes the corresponding effective check and paths for that invocation only; removing the override restores the original result without changing the file
- **AND** in strict mode bootstrap and an otherwise eligible dispatch warn about missing Magic Context without blocking; in recommended mode they omit that dependency warning

#### Scenario: Explicit full re-render is not ordinary reuse

- **GIVEN** an otherwise valid main-worktree target requiring Magic Context and a distinct approved same-project file selected by `--config` with the memory setting at 0
- **WHEN** a separately authorized `team init --force` succeeds without `--workflow` or an environment override
- **THEN** the selected file is unchanged and the main target explicitly carries the new template value 0; guidance warns before use that a full re-render can replace settings including strict checks
- **AND** the workflow does not change: the main Bash OpenSpec diagnostic resets to 0 for brief and 1 for OpenSpec (including legacy 0); existing project JSON is byte-identical and none is created for legacy projects
- **AND** reversing the two files' memory values or supplying a temporary 1 over a target at 0 still yields a saved memory value of 0, not the selected or effective value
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
- **AND** the PM guidance directs the PM to use available recall tools as aids even with `TEAM_REQUIRE_MAGIC_CONTEXT=0`, check against project files and, before answering what applies now, re-read and follow the latest relevant decision on file
- **AND** project records remain authoritative even if recall fails or disagrees; decisions, pending work and evidence must be recoverable from those records without recall
