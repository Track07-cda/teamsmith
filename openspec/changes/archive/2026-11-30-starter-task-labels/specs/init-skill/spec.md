## ADDED Requirements

### Requirement: First initialization creates the shipped starter task labels

If a project has no config, board or catalog, its first successful `team init` or `team bootstrap` SHALL create the bundled catalog beside the board without attachments. The skill SHALL ship one catalog, also used by `board label add-starters`. Concurrent creation MUST NOT overwrite the first catalog. Preview, reinitialization and tool upgrades MUST NOT add starter labels.

#### Scenario: Both first initialization routes produce the same eight definitions

- **GIVEN** fresh repositories that have neither project configuration nor a board or label catalog at the selected documents path
- **WHEN** `team init` runs in one with a non-default `--docs` path and `team bootstrap --no-pulse` in the other
- **THEN** each succeeds with `task-labels.tsv` beside its board containing only these definitions: `Feature` and `Improvement` in `#1a7f37`, `Documentation`, `Testing` and `Maintenance` in `#0969da`, and `Bug` in `#cf222e`, all at zero; `Urgent` and `Blocks users` in `#cf222e` at 20 and 40 respectively
- **AND** both catalogs have no task associations; the non-default project creates no catalog in the default documents directory
- **AND** a first direct Bash `init` or `bootstrap` with valid explicit model arguments still works without a JavaScript runner, including `init --no-skills`

#### Scenario: Initialization uses the directory subsequent label reads use

- **WHEN** first init selects a non-default documents directory by `--docs`, or first bootstrap selects it by the caller's `TEAM_DOCS_DIR` without a flag
- **THEN** the new config points to that directory, and a normal `team board label ls` started with the same environment or no override reads the eight definitions next to the board there, not from `docs/team`
- **AND** conflicting explicit `--docs` and environment selections on first config creation are reported before writing the config, board or catalog

#### Scenario: The first complete catalog wins even when the callers have different paths

- **GIVEN** an eligible init has started, the config and board exist, and `team board label define` has read the still-absent catalog with a different `PATH`
- **WHEN** one of the two commands publishes its complete catalog before the other attempts first publication
- **THEN** the first file stays intact and the second reports the conflict and exits nonzero; if init wins the eight starters remain, and if the manual definition wins its exact value remains and init does not claim it installed starter labels

#### Scenario: An old project does not acquire labels by reading, refreshing or upgrading

- **GIVEN** separate projects with an existing configuration and a missing, previously emptied or customized catalog, and separate initialization targets with no configuration but a prior board or catalog at the selected documents path
- **WHEN** the usable read and reinitialization paths run, including `init --force` for a refresh and bootstrap on a valid existing configuration, or the tools are upgraded or reopened
- **THEN** absent label files stay absent and existing label bytes stay unchanged; only an explicit request to add common labels can restore deleted starter names
- **AND** `bootstrap --print`, whether the project is new or existing, leaves all files it describes unchanged and creates no catalog

#### Scenario: The running installation supplies the catalog

- **GIVEN** a real npm tarball installed into a private prefix and a project skill linked to that package, and a separate project skill copied from it
- **WHEN** callers use the installed npm entry, the linked skill's Bash entry and the copied skill's Bash entry, with the original source unreachable for the copied-skill operation
- **THEN** each uses the catalog in its own skill tree; updating the global package does not replace a project's independent copy, scan other projects, or change their label files

#### Scenario: A failed initial catalog write is not a successful bootstrap

- **GIVEN** a fresh project where the bundled catalog cannot be read or the target catalog cannot be established
- **WHEN** `team init` or first `team bootstrap` tries to create the starter catalog
- **THEN** the command reports the failure and exits nonzero; bootstrap does not continue with configuration reload or later setup steps as if init succeeded
- **AND** it does not leave a partial catalog at the final path or promise rollback of already finished initialization steps

## MODIFIED Requirements

### Requirement: The CLI ships as one npm bin entry and the package carries what it runs

`package.json` SHALL declare exactly one `bin` entry, `team`, pointing at `bin/team.mjs` — a Node ESM file with
the `#!/usr/bin/env node` shebang — and the package's `files` whitelist SHALL carry `bin/` next to `skills/` and
`install.sh`, so `npm pack` ships the entry together with both skills and `install.sh`. The wrapper SHALL be a
transparent entry point: it runs the bash CLI (`skills/teamsmith/scripts/team`) with the caller's argv, stdio and
environment and exits with the CLI's own status (a signal is reported as `128 + signo`), so `team help`,
`team version` and a failing subcommand are byte- and exit-code-identical to invoking the bash CLI directly —
including through the shim npm generates in a global prefix. The wrapper MUST NOT implement, wrap or reinterpret
any subcommand.

#### Scenario: The packed tarball carries the entry and the two skills, and nothing of the ledger

- **WHEN** `npm pack --dry-run --json` runs from the repository root and its file list is walked
- **THEN** it lists `bin/team.mjs`, both `SKILL.md` files, `install.sh` and the single bundled starter task label catalog inside the Teamsmith skill
- **AND** it lists no path under `docs/team/`, `.pi/`, `openspec/` or `node_modules/`
- **AND** removing `bin/` from `files` makes the walk red, naming the missing `bin/team.mjs`

#### Scenario: The entry is the wrapper, and it is transparent through npm's own shim

- **GIVEN** a real tarball produced by `npm pack` from the same tree and a private npm prefix
- **WHEN** `node bin/team.mjs version`, `node bin/team.mjs help` and an unknown subcommand run, and then
  `npm install -g --prefix <T> ./teamsmith-<version>.tgz` is followed by `<T>/bin/team version` and
  `<T>/bin/team help`
- **THEN** the two `version` invocations print the same `teamsmith <version>` line as
  `bash skills/teamsmith/scripts/team version`, the two `help` outputs are byte-identical to the bash CLI's, and
  the unknown subcommand exits with the CLI's own exit code (2)
- **AND** `package.json`'s `bin` object has exactly one key, `team`, whose value is `bin/team.mjs`
