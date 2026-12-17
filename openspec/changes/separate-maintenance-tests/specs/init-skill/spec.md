# init-skill delta

## ADDED Requirements

### Requirement: The ordinary package does not ship the Teamsmith maintenance suite

The npm distribution SHALL carry the runtime of the existing CLI, Pi resources and project installation, but no Teamsmith maintenance suites, fixtures or maintenance-only data. The sole operational exception under `skills/teamsmith/tests/` SHALL be the existing temp-directory inventory and sweep entry. Git and local-source installs SHALL remain source-based, without a second package or installer.

#### Scenario: The real package contains runtime files and only the operational exception

- **WHEN** the manifest of one candidate tarball and the files installed from that tarball are inspected
- **THEN** the existing npm entry, bundled Skills, runtime extensions, scripts, templates, starter labels and Pulse runtime are present, with `skills/teamsmith/tests/tmp-hygiene.sh` the only file under that `tests/` directory
- **AND** that file offers inventory and project-root sweep, but does not run machine-wide tmux cleanup, maintenance lint, document checks or self-tests; the tarball contains no smoke or perf suite, test sample, section table or release self-test
- **AND** a manifest with the cleanup file missing fails, naming that file independently of an omitted CLI wrapper; a previous real manifest that includes the maintenance suite fails, naming the unwanted files

#### Scenario: A project install reflects the selected source

- **GIVEN** a CLI from the ordinary package and separate fresh local projects, one for the default link and one for `--copy`
- **WHEN** each project initializes using that CLI
- **THEN** its installed Skills and `/team` extension resolve to that source or its copy as selected, its project CLI runs, and neither route adds any maintenance suite
- **AND** a Git-backed Pi installation and a local-checkout installation still use the original source files; a link uses that checkout, and a copy from a full checkout can still include its tests

## MODIFIED Requirements

### Requirement: The CLI ships as one npm bin entry and the package carries what it runs

`package.json` SHALL declare exactly one `bin` entry, `team`, pointing at `bin/team.mjs` — a Node ESM file with
the `#!/usr/bin/env node` shebang — and the package's `files` whitelist SHALL carry `bin/` next to `skills/` and
`install.sh`, so `npm pack` ships the entry together with all four bundled skills and `install.sh`. The wrapper SHALL be a
transparent entry point: it runs the bash CLI (`skills/teamsmith/scripts/team`) with the caller's argv, stdio and
environment and exits with the CLI's own status (a signal is reported as `128 + signo`), so `team help`,
`team version` and a failing subcommand are byte- and exit-code-identical to invoking the bash CLI directly —
including through the shim npm generates in a global prefix. The wrapper MUST NOT implement, wrap or reinterpret
any subcommand.

#### Scenario: The packed tarball carries the entry and the team guidance skills, and nothing of the ledger

- **WHEN** the file list is read from the actual `npm pack` tarball used for the private prefix installation
- **THEN** it lists `bin/team.mjs`, all four bundled `SKILL.md` files, `install.sh` and the single bundled starter task label catalog inside the Teamsmith skill
- **AND** it lists no path under `docs/team/`, `.pi/`, `openspec/` or `node_modules/`
- **AND** the `package.json` declaration check rejects a `files` whitelist missing `bin/`, even when npm still includes the declared bin target
- **AND** the file-list check rejects an actual tarball or private inventory that lacks `bin/team.mjs`, naming that path
- **AND** the same check rejects a package missing either `skills/teamsmith-worker/SKILL.md` or `skills/teamsmith-config/SKILL.md`, naming the missing path even if it was omitted from the source under test

#### Scenario: The entry is the wrapper, and it is transparent through npm's own shim

- **GIVEN** that same real tarball and a private npm prefix
- **WHEN** `node bin/team.mjs version`, `node bin/team.mjs help` and an unknown subcommand run, and then
  `npm install -g --prefix <T> ./teamsmith-<version>.tgz` is followed by `<T>/bin/team version` and
  `<T>/bin/team help`
- **THEN** the two `version` invocations print the same `teamsmith <version>` line as
  `bash skills/teamsmith/scripts/team version`, the two `help` outputs are byte-identical to the bash CLI's, and
  the unknown subcommand exits with the CLI's own exit code (2)
- **AND** `package.json`'s `bin` object has exactly one key, `team`, whose value is `bin/team.mjs`
