# init-skill Specification

## Purpose
New-project initialization guidance lives in its own `teamsmith-init` skill so the daily `teamsmith` skill stays
lean and each skill's description routes cleanly; this capability holds the split's invariants — one CLI, one
version source, an unchanged session-fingerprint scope, and zero changes for existing projects.

## Requirements

### Requirement: Initialization guidance lives in a dedicated teamsmith-init skill

The repository SHALL contain `skills/teamsmith-init/SKILL.md` (at most 100 lines) whose frontmatter names
`teamsmith-init`, and whose body begins with the **installation beat** — install the CLI
(`npm install -g teamsmith`) and, before the first write, offer the optional brief workflow without a required answer, then run `team init` in the project, which installs the skills into the project's
`.pi/skills/` (the "team init installs the project skills" requirement below) — and then continues the
new-project entry point in three beats: an ordered checklist that requires the PM to settle dependencies,
session/roster, gates, VCS mode, install command and ROADMAP/OWNERSHIP/AGENTS.md red lines with the user and
also covers model setup (task categories and a separate PM model); the instruction to run
`bash <teamsmith>/scripts/team bootstrap`; and a closing handoff sentence
that points day-to-day operation at the `teamsmith` skill. The installation beat SHALL name the npm command and
`team init` before it names `team bootstrap`, SHALL name the project target `.pi/skills/`, and SHALL keep the
two alternative routes on the same page with what each is for — the Pi package install (`pi install …`, which
needs no global CLI) and `./install.sh` (a checkout, or a `~/.agents/skills` layout). The init skill SHALL own
exactly two files moved from the daily skill — `references/bootstrap.md` and
`templates/bootstrap-prompt.md.tmpl` — moved, not copied, and MUST NOT contain `scripts/`, `extension/` or
`tests/` directories, nor claim ownership of the pulse, dispatch, review or merge.

The checklist SHALL explain the Pi-user default model and optional overrides, and MUST NOT ask for model inputs
up front when the saved default provides them and the user has not requested an override.

The checklist's roster bullet SHALL name the route that really changes the roster: `team add-agent <name>
--register` to grow it and `team teardown --agent <name> --register` to shrink it, each write audited. It MUST NOT
promise that a bare `team add-agent <name>` changes the roster — that command refuses a seat the roster does not
carry — and its claim SHALL stay true for the tree that ships it (the command it names is the one the route walk
of `dispatch` proves works in a fixture).

#### Scenario: The init skill exists, parses and stays small

- **WHEN** `test -f skills/teamsmith-init/SKILL.md`, `wc -l < skills/teamsmith-init/SKILL.md` and
  `bun skills/teamsmith/tests/skill-load.mjs skills/teamsmith-init` run
- **THEN** the file exists, the line count is at most 100, and the parser exits 0 with frontmatter
  `name: teamsmith-init`

#### Scenario: The body carries the three beats

- **WHEN** `skills/teamsmith-init/SKILL.md` is searched for the checklist, the bootstrap command and the handoff
- **THEN** it contains an ordered checklist covering roster/models/gates/VCS, a line invoking
  `scripts/team bootstrap`, and a closing sentence naming `teamsmith` as the skill for day-to-day operation
- **AND** the model item explains the saved default and optional overrides without asking for model inputs up
  front when the default is usable and the user has not requested an override

#### Scenario: The two moved files have exactly one home

- **WHEN** `test -f skills/teamsmith-init/references/bootstrap.md`,
  `test -f skills/teamsmith-init/templates/bootstrap-prompt.md.tmpl`,
  `test ! -e skills/teamsmith/references/bootstrap.md` and
  `test ! -e skills/teamsmith/templates/bootstrap-prompt.md.tmpl` run
- **THEN** all four checks pass (present at the new home, absent at the old)

#### Scenario: The init skill carries no code

- **WHEN** `find skills/teamsmith-init -maxdepth 1 -type d` runs
- **THEN** no `scripts/`, `extension/` or `tests/` directory is listed

#### Scenario: The installation beat comes first, on every installation-facing surface

- **GIVEN** the line number of the first `npm install -g teamsmith` hit, of the first `team init` hit and of the
  first `team bootstrap` hit in `skills/teamsmith-init/SKILL.md`
- **WHEN** the install beat is compared with the beats after it, and the same routes are searched on the other
  surfaces
- **THEN** the npm line and the `team init` line are both above the `team bootstrap` line, the body names
  `.pi/skills/`, and the body still carries both alternatives (`pi install` and `install.sh`)
- **AND** README §Install names the npm route above the two alternative routes, `team help`'s `init` line names
  `.pi/skills`, `--copy` and `--no-skills`, and the daily skill's command table row for `init` names the project
  skill install

#### Scenario: The roster sentence names the register route

- **WHEN** the roster bullet of `skills/teamsmith-init/SKILL.md` is read and searched for `team add-agent` and
  `--register`
- **THEN** the bullet names `team add-agent <name> --register` (and `team teardown --agent <name> --register`),
  says the write is audited, and no sentence in the file promises that a bare `team add-agent <name>` changes the
  roster
- **AND** the pre-change sentence is the red side of this check: it read "`team add-agent <name>` adds more at any
  time", which the measured tool refused with `未知 agent` when the seat was not in the roster

#### Scenario: The choice is available before either installation route commits it

- **WHEN** a newcomer follows README, the init skill, bootstrap reference or starter prompt from installation through first assignment
- **THEN** the optional selection appears before the first project write, including the install example using init; silence uses OpenSpec without another question
- **AND** only the OpenSpec route requires the CLI, correct root, strict validation and applicable phase guidance; the final environment check follows setup, not the reverse
- **AND** both routes use a mapped category, approved scope, a prepared branch and worker directory, project checks and an independent verifier before completion

#### Scenario: Each first-use example can staff both assignments

- **GIVEN** two approved eligible workers `dev` and `verify`, valid models and separate fresh projects without roster overrides
- **WHEN** one follows brief init then bootstrap and the other follows direct brief bootstrap with `--agents "dev verify"` in both preview and creation
- **THEN** the previewed, saved and loaded rosters agree on both people; in **each** project the generated implementation actually dispatches to dev and the generated verification task for it actually dispatches to verify once the implementation is ready for review
- **AND** bare init still defaults to both people and direct bootstrap without a roster still defaults to dev alone; neither gains a mandatory question
- **AND** with one person the PM stops before starting work until another eligible person is authorized, registered and confirmed; model category or successful task creation is not registration

### Requirement: The daily skill no longer carries initialization guidance

`skills/teamsmith/SKILL.md` MUST NOT contain the `## New project` or `## 30-second start` sections, and SHALL
carry a pointer line sending new-project setup to the `teamsmith-init` skill. Its `description` MUST NOT contain
any of the three init phrases (`organize multiple agents into a team`,
`set up an agent collaboration protocol`, `bootstrap this skill into a new project`) and SHALL contain one clause
naming `teamsmith-init` for initialization. Stale links to the moved files MUST NOT remain: no reference to the
old in-skill paths `references/bootstrap.md` or `templates/bootstrap-prompt.md.tmpl` may survive under
`skills/teamsmith/` except inside `CHANGELOG.md` history entries.

#### Scenario: The two sections are gone and the pointer is there

- **WHEN** `grep -cE '^## (New project|30-second start)' skills/teamsmith/SKILL.md` and
  `grep -c 'teamsmith-init' skills/teamsmith/SKILL.md` run
- **THEN** the first prints `0` and the second prints at least `1`

#### Scenario: The daily description has no init phrases but names the init skill

- **WHEN** the `description` value of `skills/teamsmith/SKILL.md` is extracted and searched
- **THEN** none of the three init phrases is present, and the string `teamsmith-init` is present

#### Scenario: No stale links to the moved files

- **WHEN** `grep -rn 'references/bootstrap\.md\|templates/bootstrap-prompt\.md\.tmpl' skills/teamsmith/SKILL.md
  skills/teamsmith/references/ skills/teamsmith/templates/` runs
- **THEN** every remaining hit names the new cross-skill path (`../../teamsmith-init/…`), and
  `skills/teamsmith/SKILL.md` has no hit at all

### Requirement: Both descriptions route cleanly and both skills load

The four team-guidance skills’ `description` values SHALL distinguish PM daily work, current worker tasks, existing-project configuration and first setup. Teamsmith MUST NOT filter the Skill list by role or seat. In a complete and trusted installation using the same Pi discovery route, all four entries SHALL be discoverable together. The daily description
carries none of the init phrases (above), and the init description MUST NOT carry day-to-day operation phrases
(`dispatch tasks to worker agents`, `run the patrol`, `review an agent's work independently`). Each description
MUST stay within the 1024-character frontmatter limit, and each bundled skill directory SHALL be loadable by Pi's own
skill parser.

#### Scenario: skill-load passes for both directories

- **WHEN** `bun skills/teamsmith/tests/skill-load.mjs` is run on each of `skills/teamsmith`, `skills/teamsmith-init`, `skills/teamsmith-worker` and `skills/teamsmith-config`
- **THEN** each exits 0 and prints its injected XML block

#### Scenario: No cross-contamination between the two descriptions

- **WHEN** the four `description` values are read and the original two are searched
- **THEN** the daily one contains none of the three init phrases, the init one contains none of the three
  day-to-day phrases, and all lengths are at most 1024 characters
- **AND** the worker description directs execution to the current brief and the config description directs existing-project settings there, not to first setup

#### Scenario: One Pi discovery route makes all four entries visible without role filtering

- **GIVEN** one complete installation on a trusted Pi discovery route, without duplicate names from other sources, with the same discovery inputs for both roles
- **WHEN** the actual available-Skill list is inspected in the PM and worker contexts using that discovery route
- **THEN** it contains all four entries in both; the role-specific startup pointer does not remove the other entries
- **AND** separately parsing four files, finding their installed paths, or opening one by an explicit path does not prove the list; old or partial installs, untrusted projects, `--no-skills`, and same-name source conflicts are outside this visibility claim

### Requirement: One CLI, one copy of every tool file

`scripts/`, `extension/` and `tests/` SHALL exist only under `skills/teamsmith/`; the `team` CLI is the single
entry point and its behavior is unchanged by the split — in particular `team bootstrap` stays a subcommand of
that same CLI, rendered templates stay anchored at the CLI's own location, and nothing under
`skills/teamsmith/scripts/` or `skills/teamsmith/extension/` references `teamsmith-init`.

#### Scenario: bootstrap still runs from the one CLI

- **WHEN** `bash skills/teamsmith/scripts/team bootstrap --print` runs in a fresh fixture repository without invalid explicit inputs or an unusable selected config path
- **THEN** it exits 0 and keeps the plan's five stages (detect / config / docs skeleton / worktrees / pulse); the
  model information follows the initialization model requirement below

#### Scenario: The tooling never references the init skill

- **WHEN** `grep -rn 'teamsmith-init' skills/teamsmith/scripts/ skills/teamsmith/extension/` and
  `grep -rn 'bootstrap-prompt' skills/teamsmith/scripts/` run
- **THEN** both print nothing and exit non-zero (no hits)

### Requirement: One version source, unchanged fingerprint scope

All four bundled SKILL.md files’ `metadata.version` SHALL equal `TEAM_VERSION` from `skills/teamsmith/scripts/lib/common.sh`
(the single version source), and the repository SHALL keep exactly one changelog at
`skills/teamsmith/CHANGELOG.md` whose top version equals `TEAM_VERSION` (the three guidance-only skills have none). The session fingerprint SHALL keep the running daily `SKILL.md`, `extension/team-notify.ts`, `extension/team-bg.ts`, `extension/team-reply.ts`, `scripts/reply-capture.mjs`, and `scripts/replies.mjs` as its inputs. Changes to the separate init, worker or config guidance MUST NOT change that fingerprint. The fingerprint reports changed source bytes; it does not establish that a running process has loaded them (see `references/memory.md`, the skill-version-state rows).

#### Scenario: Four version strings are equal, one changelog exists

- **WHEN** `TEAM_VERSION` from `common.sh`, `metadata.version` from the four team-guidance SKILL.md files and the top
  version from `skills/teamsmith/CHANGELOG.md` are compared, and the three guidance-only directories are checked for a changelog
- **THEN** all six version strings are equal and only the daily skill has a changelog

#### Scenario: Init-skill edits leave the fingerprint unchanged

- **GIVEN** one fixture containing all six current fingerprint inputs and the three separate guidance pages
- **WHEN** `team_skill_hash` is recomputed after changing each file independently from the same baseline
- **THEN** changing any of the separate init, worker or config pages leaves the hash unchanged, while changing the daily page or any of the five background/notification/reply inputs changes the hash
- **AND** restoring the input restores the baseline hash

### Requirement: Existing projects and running sessions see zero change

Private non-deployed source development SHALL NOT rewrite existing project configuration, ledger, skill links/copies or running processes. This routing upgrade is explicitly breaking: a project still carrying the retired worker keys is migrated by the startup transaction or the dedicated `config upgrade-models` transaction; `init --force` and bootstrap are not model-migration shortcuts. A shared skill link reads its target's current bytes: changing that source can affect the next CLI/skill read without invoking an installer or restarting an already-running process. Guidance SHALL not claim zero shared impact merely from avoiding installers. Before product changes reach a shared source/main, the separately authorized source-isolation or explicitly approved shared-impact adoption gate specified below must be satisfied. Launch commands SHALL still use the daily skill directory and never an init-skill runtime dependency.

#### Scenario: Templates gain no init-skill dependency

- **WHEN** `grep -rn 'teamsmith-init' skills/teamsmith/templates/config.sh.tmpl
  skills/teamsmith/templates/AGENTS.section.md.tmpl skills/teamsmith/templates/pm-prompt.md.tmpl` runs
- **THEN** it prints nothing and exits non-zero (no hits)

#### Scenario: The rendered launch command is unchanged in shape

- **GIVEN** a fixture project with a configured agent
- **WHEN** `team dispatch <agent> <ID> <taskfile> --print` renders the launch command
- **THEN** the command contains `--skill` followed by the `skills/teamsmith` directory and does not contain the
  string `teamsmith-init`

### Requirement: The new-project questionnaire checks Pi's version and its plugins, and asks nothing about adapters

The `teamsmith-init` skill's checklist SHALL keep its detection surface to the two facts the project actually
promises: the Pi version floor (`README.md`'s requirement — Pi ≥ 0.76.0, the `--session-id` floor
`team doctor` fails on) and the plugins `team doctor` reports (`已装插件 packages`). It MUST NOT ask which
harness the user's sessions run, MUST NOT name or branch on another harness (`omp`, "another CLI"), and MUST
NOT mention the four adapter keys (`TEAM_AGENT_CMD`, `TEAM_AGENT_NOTIFY_CMD`, `TEAM_AGENT_LOG_GLOB`,
`TEAM_AGENT_BIN`) or send the reader to `references/agent-adapters.md`. The doctor rows behind the two facts
SHALL keep their behaviour: the `pi` row judges the floor by `--session-id` (a probe whose `--help` goes to
stderr, as Pi 0.76.0–0.79.0 did, still passes), and the plugin row only reports what is installed — it never
asks the user to install a third-party plugin and recommends only what teamsmith requires or ships itself.
The questionnaire SHALL explain the task map and separate PM model. It SHALL ask for a model input only if that
input has not already been provided and either the user wants to override its default or the saved Pi user default
cannot supply it; rendering is covered by the task-policy initialization requirement. This does not change the Pi-version/plugin
checks or advertise the adapter seam.

#### Scenario: The checklist is Pi-only

- **WHEN** `skills/teamsmith-init/SKILL.md` is searched for a harness question and for the seam
  (`which harness`, `\bomp\b`, `another CLI`, `TEAM_AGENT_CMD`, `TEAM_AGENT_BIN`, `TEAM_AGENT_NOTIFY_CMD`,
  `TEAM_AGENT_LOG_GLOB`, `agent-adapters.md`)
- **THEN** the search prints nothing, while the same file names `team doctor`, the Pi floor (Pi ≥ 0.76.0) and
  the `已装插件 packages` row it prescribes
- **AND** the fixture's red side — a scratch copy with `omp` or `TEAM_AGENT_CMD` appended to the checklist —
  makes the same search print that line and exit non-zero

#### Scenario: The two doctor rows still answer the check

- **GIVEN** a stub `TEAM_PI_BIN` whose `--help` carries `--session-id` on stdout, a second stub whose
  `--help` writes to stderr (the 0.76.0–0.79.0 shape), a third stub without `--session-id`, and settings
  files naming two installed packages
- **WHEN** `team doctor` runs against each stub and against a settings file without packages
- **THEN** the first two runs pass the `pi` row, the third fails naming the missing flag, and the plugin row
  lists the installed packages (or says none were detected) without naming any third-party package to install
- **AND** the existing gate sections §15b (Pi-version probes) and §15c (harness and plugin list: inform only,
  never recommend) retain the same floor/stdout/stderr/report-only assertions and adversarial controls; fixtures may adopt valid new model configuration/assignment inputs, but no safety assertion may be weakened, deleted or skipped

#### Scenario: No rendered contract and no existing project moves

- **GIVEN** a fixture project
- **WHEN** `team bootstrap --print` runs and a rendered `.pi/team/config.sh` is compared with the previous
  revision's rendering
- **THEN** the plan still lists its five stages, the four `TEAM_AGENT_*` keys are still rendered empty, the new task mapping and required PM key appear and retired worker keys do not; the updated `config-cli.sh` completeness walk (schema ↔ template ↔ `references/config.md`) stays green

### Requirement: The project-local install names Pi's trust consequence

When the install step leaves the project-local entries present under `<main worktree>/.pi/skills/` and
`<main worktree>/.pi/extensions/` — installed by this run, or already there and reported `skip` — the command
SHALL print one line naming the consequence: because `.pi/skills/` and `.pi/extensions/` are project resources Pi
asks about, the first interactive `pi` run in this project shows a project-trust prompt. The line SHALL name how to answer it — `pi --approve` for a single run, `/trust` in Pi to
save the decision, and `team init --no-skills` to skip the install — and it MUST NOT change the step's exit
status. It SHALL come from the one install implementation that both `team init` and `team bootstrap` call
(including bootstrap's existing-config upgrade path), and it MUST NOT be printed when nothing is installed
(`--no-skills`). The `teamsmith-init` skill's install beat and `references/bootstrap.md`'s project-skills row
SHALL carry the same fact: the triggering resource and the answers.

#### Scenario: A fresh init prints the consequence, --no-skills stays silent

- **GIVEN** two fresh git repositories with one commit
- **WHEN** `team init --session <s> --agents "dev" --vcs local --gates true --task-models 'routine=vendor/light' --pm-model vendor/strong` runs in the first, and the same
  command with `--no-skills` runs in the second
- **THEN** the first exits 0, its output carries one line containing `.pi/skills/`, `.pi/extensions/`,
  `pi --approve` and `/trust`, and both `.pi/skills/teamsmith` and `.pi/extensions/team.ts` exist; the second
  exits 0, prints no such line, and has neither `.pi/skills/` nor `.pi/extensions/`

#### Scenario: The rerun and the bootstrap upgrade path say it too

- **GIVEN** the first repository after one init (its entries exist, so the step reports `skip`), and a copy of it
  whose valid new-policy `.pi/team/config.sh` already exists
- **WHEN** the same `team init` runs a second time, and `team bootstrap --no-pulse --agents "dev"` runs in the copy
- **THEN** both exit 0 and both outputs carry the line — one implementation and one wording at both call points

#### Scenario: The documentation carries the fact

- **GIVEN** `skills/teamsmith-init/SKILL.md` and `skills/teamsmith-init/references/bootstrap.md`
- **WHEN** both are searched for `.pi/skills/`, `.pi/extensions/`, `pi --approve` and `/trust`
- **THEN** both name the triggering resources and the answers, and a scratch copy with the note deleted fails the
  same search — the red side proving the check is not vacuous

### Requirement: team init installs the project skills

`team init` SHALL install the bundled skills carried by the running source into the project it initialises, in the same run and
without a second command, and SHALL install this repository's `/team` extension with them. The target
directories SHALL be `<main worktree>/.pi/skills/` — Pi's project-level skill search path — and
`<main worktree>/.pi/extensions/` with the entry `team.ts` — Pi's project-level extension search path — so init
run inside a linked worktree still installs for the project. Each skill SHALL land as its own entry
(including `teamsmith`, `teamsmith-init`, `teamsmith-worker` and `teamsmith-config` in a complete distribution). The source SHALL be the running CLI's own daily directory and eligible siblings from that source, not arbitrary directories from a user's Pi list; a partial installation installs only the entries it carries and says so. Independently bundled entries such as `handover` retain their existing installation and discovery behavior. The
extension's source SHALL be the running CLI's own `extension/team.ts`; it MUST NOT be a second, independently
maintained copy of that file.

- **Modes**: the default is a symlink to the source (one copy of the code; package updates are live);
  `--copy` copies the files instead, excluding `.git/` and `node_modules/` and nothing else (for an ephemeral
  source such as an `npx` cache); `--no-skills` skips this step entirely and says that it skipped. The `/team`
  extension follows the same mode in the same run: a symlink to the source by default, a copy under `--copy`, and
  skipped with the rest under `--no-skills`.
- **Idempotence**: repeating `team init` MUST NOT install twice and MUST NOT overwrite: an entry that already
  resolves to the same source (link), or whose bytes equal the source (copy), SHALL be reported as skipped and
  the run SHALL still exit 0. This holds for the extension entry as for a skill: a symlink to its source, or a
  regular file whose bytes equal the source's, is skipped, not reinstalled.
- **Conflicts**: an entry that exists and is not this source SHALL NOT be replaced silently. The run SHALL name
  the path, what it found and the routes (`team init --force` to replace it, remove it by hand, or `--no-skills`
  to skip), and SHALL exit non-zero; the entry's bytes SHALL be unchanged. `--force` SHALL replace an entry that
  is a symlink, or a directory carrying a `SKILL.md` whose frontmatter `name` is that skill; a directory that is
  not recognisable as that skill MUST NOT be deleted even with `--force` (the run exits non-zero and names the
  manual route). For the extension entry, `--force` SHALL replace an entry that is a symlink or a regular file
  carrying the source's marker line, and a regular file that does not carry it MUST NOT be deleted even with
  `--force` (the run exits non-zero and names the manual route).
- **`.gitignore`**: each install directory (`.pi/skills/`, `.pi/extensions/`) SHALL be added to the project's
  teamsmith block, once (an absolute symlink must not be committed, and a copy is re-creatable).
- **`bootstrap`**: `team bootstrap` SHALL perform this same step through the same code path for fresh or valid-new-policy projects with or without `.pi/team/config.sh`; legacy model configuration SHALL refuse before this step and name the dedicated model upgrade route, not a bootstrap migration —
  and `bootstrap --print` SHALL name the step in its plan and write nothing. There MUST NOT be a second install
  semantics beside this one.
- The step SHALL print one line per installed entry — each skill and the extension
  (`link <dest> → <src>` / `copy <dest>` / `skip <dest>`) — so the result is auditable from the command's own
  output.

#### Scenario: The default install links both skills into the project

- **GIVEN** a fresh git repository with one commit, and a `team` CLI running from this tree
- **WHEN** `team init --session <s> --agents "dev verify" --vcs local --gates true --task-models 'routine=vendor/light' --pm-model vendor/strong` runs in it
- **THEN** it exits 0, the four team-guidance `.pi/skills/` entries are symlinks whose resolved targets are the running CLI's daily directory and its corresponding siblings, `.pi/extensions/team.ts` is a symlink to that skill's
  `extension/team.ts`, the output names each installed entry with `link`, and `.gitignore` carries `.pi/skills/` and
  `.pi/extensions/`
- **AND** running the same init from a linked worktree of that repository puts the entries in the main
  worktree's `.pi/skills/` and `.pi/extensions/`, not in the worktree's

#### Scenario: A second init skips instead of installing again or overwriting

- **GIVEN** the same repository after one init, with the installed entries' targets and the copy's content hash
  recorded
- **WHEN** `team init …` runs a second time, and again with `--copy` against the existing links
- **THEN** the first run exits 0 and its output names each installed entry with `skip`, the recorded
  targets/hashes are unchanged, `.pi/skills/` gains no additional entry, and `.pi/extensions/` holds only `team.ts`

#### Scenario: --no-skills skips the step; --copy copies the files without the build directory

- **GIVEN** two fresh repositories and valid explicit `--task-models 'routine=vendor/light' --pm-model vendor/strong` inputs for each init
- **WHEN** `team init … --no-skills` runs in the first, and `team init … --copy` runs in the second
- **THEN** the first has no `.pi/skills/` and no `.pi/extensions/` directory at all and its output says the step
  was skipped, while the second has real directories whose `SKILL.md` bytes equal the source's, the daily skill's
  `scripts/team`, and an `.pi/extensions/team.ts` whose bytes equal the source extension's
- **AND** the second has no `scripts/panel/node_modules` and no `.git` inside any of the four entries

#### Scenario: A conflicting entry is announced, and --force replaces only what it recognises

- **GIVEN** valid explicit task mapping/PM init inputs and a fresh repository whose `.pi/skills/teamsmith` is first a directory without a `SKILL.md`, and then
  (a second fixture) a directory carrying a hand-edited `SKILL.md` that names `teamsmith`
- **WHEN** `team init …` runs against each, and then each with `--force`
- **THEN** the runs without `--force` exit non-zero, name the path and the two routes, and leave the directory's
  bytes unchanged (hash before = hash after) — including the unrecognisable one, which `--force` still refuses
  and still leaves untouched
- **AND** against the hand-edited copy, `--force` replaces it with the source's (the `SKILL.md` bytes equal the
  source's afterwards)
- **AND** the same two runs against a `.pi/extensions/team.ts` that is first a hand-written file without the
  source's marker and then (a second fixture) a copy carrying it: the unmarked file is refused by `--force` too
  and its bytes are unchanged, while the marked copy is replaced by the source's bytes

#### Scenario: bootstrap runs the install step on an existing project too, and --print writes nothing

- **GIVEN** an existing repository with valid new model policy — `.pi/team/config.sh` present, no `.pi/skills/` — and a
  copy of its `.pi` directory's hash taken before the run
- **WHEN** `team bootstrap --agents dev` runs in it, and then, in a second fixture, `team bootstrap --print` runs
- **THEN** the first run installs the four bundled skills and the extension entry and exits 0 without rewriting the
  existing config
- **AND** the second run names the install step in its printed plan, creates no `.pi/skills/` or
  `.pi/extensions/` entry and leaves every file it printed about unchanged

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

### Requirement: The project-local install is visible in team doctor, and repairable with team init

`team doctor` SHALL report the project-local teamsmith install when the project has one, and MUST stay silent
when it has none (a project using the Pi package, a `~/.agents/skills` link or a settings `skills` entry must not
be nagged). The row SHALL name what is installed: an entry that is a symlink to the running skill directory, or
a directory whose `SKILL.md` version equals the running CLI's, SHALL be informational (doctor's exit code
unchanged); an entry that is a copy from another version, a symlink to another source, or carries no readable
`SKILL.md` SHALL be a warning naming the found version or target and the one-line repair (`team init --force`),
and SHALL NOT by itself make doctor exit non-zero. The same run SHALL report the `/team` extension whenever the
project has a project-local install: `.pi/extensions/team.ts` as a symlink to the running skill's
`extension/team.ts`, or as a file whose bytes equal that source's, is informational; a missing entry is a warning
naming the path and the repair `team init`; a symlink elsewhere or a file whose bytes differ from the running
skill's is a warning naming what was found and the repair `team init --force`. When the project has no
project-local install, neither row is printed.

#### Scenario: A linked install is named, and no install is silent

- **GIVEN** one fixture repository initialised by `team init`, and a second left without `.pi/skills/`
- **WHEN** `team doctor` runs in each
- **THEN** the first prints a row naming `.pi/skills/teamsmith` and its link and a row naming
  `.pi/extensions/team.ts` and its link, exits 0 and warns about nothing
- **AND** the second prints no teamsmith-install row and exits 0

#### Scenario: A copy from another version is warned with its repair

- **GIVEN** a fixture whose `.pi/skills/teamsmith` is a copy of the skill with `SKILL.md`'s
  `metadata.version` edited to a different value
- **WHEN** `team doctor` runs, and then `team init --force` runs and `team doctor` runs again
- **THEN** the first run prints a warning naming the found version and `team init --force` and exits 0
- **AND** the second run's row names the running version and warns about nothing

#### Scenario: An entry pointing elsewhere is warned, and --force repairs it

- **GIVEN** a fixture whose `.pi/skills/teamsmith` is a symlink into another directory
- **WHEN** `team doctor` runs, then `team init --force` runs, then `team doctor` runs again
- **THEN** the first run warns naming both paths and the repair, and exits 0
- **AND** the second run repoints the entry at the running skill directory (the resolved target equals
  `$TEAM_SKILL_DIR`), and the third run warns about nothing

#### Scenario: The extension entry's absence and drift are warned with a repair that runs

- **GIVEN** a fixture repository initialised by `team init` whose `.pi/extensions/team.ts` is first removed, and
  then (a second fixture) a copy of it with one line edited
- **WHEN** `team doctor` runs in each, and then `team init` (the first) and `team init --force` (the second) run
  and `team doctor` runs again
- **THEN** the first run prints a warning naming the missing `.pi/extensions/team.ts` and the repair `team init`
  and exits 0
- **AND** the second fixture's first run warns naming the drifted copy and the repair `team init --force`, and
  after that run its row warns about nothing (the file's bytes equal the source's)

### Requirement: Initialization teaches category policy and breaking upgrades without live adoption

On a fresh project, `team init` and `team bootstrap` SHALL resolve two values before writing: a complete task-model map and a separate PM model. Valid explicit `--task-models` replaces the entire map; valid explicit `--pm-model` sets only the PM model. For each missing input on the first-run path, use the default model actually saved in Pi's user settings: a missing map gets exactly `routine`, `analysis`, `verify` with that model, and a missing PM input gets that same model separately. When both are explicit, there is no Pi default lookup. Invalid explicit inputs or a configuration-path refusal MUST NOT trigger a default lookup, including in preview. Existing plugin and dependency checks do not take part in model selection and SHALL remain unchanged except for the OpenSpec check in a brief project.

The only file consulted for a Pi model SHALL be user `settings.json` under `PI_CODING_AGENT_DIR` or, if unset, `~/.pi/agent`. Use only the saved `defaultProvider` and `defaultModel` and the optional saved thinking level. Prefer the saved level for that exact model, then the saved general level; use only a level that can be appended unambiguously using the existing suffix syntax and can be stored in every field it supplies. Otherwise retain the original saved model ID unchanged. Selection MUST NOT require a Pi executable or process, read project Pi settings, trust, credentials, the model catalog or sessions, or run Pi or its extensions. Do not guess a provider/model or claim authentication or availability.

If a fresh project still lacks either value, real init/bootstrap SHALL refuse before any config/ledger/install/worktree/pulse write. Bootstrap preview SHALL keep the read-only plan and show values actually resolved, explicitly mark unresolved inputs and not present the incomplete plan as runnable. Both missing-input diagnostics SHALL name the current command and only the missing flags as alternatives to saving a Pi default; they MUST NOT suggest a migration for a fresh project.

An unavailable selected configuration or an unusable existing init target MUST NOT be treated as a fresh project. The affected entry point, including bootstrap preview, SHALL name the path and stop before effects, even when both model flags are present; it MUST NOT create configuration elsewhere. If bootstrap finds no config while its init target already exists, it SHALL stop and point to that path instead of calling fresh init. Readable configuration links remain valid. An existing configuration, including an incomplete or damaged one, MUST NOT use Pi defaults. Valid existing projects may re-enter without model inputs and SHALL retain both saved values, even if the Pi default changes; bootstrap preview SHALL show the configuration will be retained, not print an init command it will not run. An explicit re-render SHALL use only valid existing values and validated explicit replacements; it is not a first-run default or migration path. Retired model flags are refused with a correction appropriate to new or existing configuration, without looking up a Pi default. Config templates SHALL declare task map/independent PM, never retired worker keys; init/bootstrap install/protocol/ownership/task/PM/memory guidance SHALL describe task category rather than a permanent seat model. `team task --category` is the brief generator only; it is not a dispatch override. Ownership stays about files/roles, not model strength. The explicit two-model example is routine=opencode-go/deepseek-v4.1-flash and analysis/verify=openai-codex/gpt-6.1-sol:high, independent PM=openai-codex/gpt-6.1-sol:high; examples are not engine defaults or a provider availability claim.

PM guidance SHALL recommend routine for bounded ordinary implementation, analysis for complex planning/judgment and verify for independent adversarial review, record category rationale in brief prose and choose configured names in other projects. Tools do not infer difficulty or phase/category equivalence. Worker guidance SHALL preserve scope, reports and disk handover through fresh takeover; independent verification cannot be waived by a strong model. An existing project's retired model keys SHALL be migrated by the mechanical startup transaction the next requirement defines, or by the explicit `team config upgrade-models` transaction; `init --force` and bootstrap MUST NOT migrate them, and legacy bootstrap refuses before install or other effects naming both routes. Auto-inference MUST NOT invent a model value or a category's meaning beyond that declared table. A write path that refuses a project for carrying the retired keys SHALL print the repair advice derived from that project's own configuration — once per run, above unrelated blockers — and SHALL print a paste-ready command only when the derivation is unambiguous. Private source verification, protected-branch source landing, project configuration/fresh-launch activation and shared-source adoption SHALL be distinct recorded gates. S1→S2→S3 dependencies and shared-file handoffs SHALL use a private non-deployed integration tree that is not a target of global/project-live skill links or live CLI source paths; it is not the shared main checkout. Partial implementation SHALL NOT reach shared source/main before a separately approved safe adoption plan. Private review/handoff is not protected-branch delivery and SHALL NOT mark apply tasks done merely because they are integrated privately. Before full validated source reaches shared main, PM SHALL either obtain per-operation user authorization to isolate known shared consumers to preserved stable source and verify that isolation, or obtain explicit approval of the identified shared-source impact, including later reads by unmigrated projects. No automatic scanning/deployment system is required, and unknown consumers cannot be promised unaffected. This change does not execute link changes/installers or other-project adoption. Source changes still SHALL NOT silently rewrite live config, ledgers or running processes; project config migration, fresh launches, shared-source adoption and any other-project work each require their separate existing authorization.

#### Scenario: A fresh project saves the Pi user default and exactly three task types
- **GIVEN** a private Git project with no team configuration and a Pi user settings file saving `vendor/nested/model` with thinking level `high`
- **WHEN** init runs without model flags, with no Pi executable on PATH
- **THEN** config readback contains exactly `routine`, `analysis`, `verify` and a separate PM value, all `vendor/nested/model:high`, with no retired keys and the existing identity/layout

#### Scenario: Bootstrap preview and actual initialization use the same inputs
- **GIVEN** a fresh private project with a saved default and no saved thinking level
- **WHEN** bootstrap is previewed and then run without model flags, with no change to those inputs
- **THEN** the preview changes no project files or processes, and shows the same three task-model values and separate PM value that the real run writes, with no inserted thinking suffix

#### Scenario: Fresh initialization has explicit model inputs and no retired keys
- **GIVEN** fresh private projects with a different saved Pi default
- **WHEN** init or bootstrap runs with an explicit PM model only, an explicit task map only, or both
- **THEN** only the supplied value overrides the default in the first two cases, the explicit map contains exactly its supplied categories, and supplying both persists just those explicit values without a Pi default lookup
- **AND** the rendered configuration contains only the new model keys and retains the existing identity/layout
- **AND** a supplied invalid map or PM model is refused before effects even with a usable saved default, including in bootstrap preview; retired `--default-model` is still rejected with a correction

#### Scenario: Missing models do not create a project
- **GIVEN** a fresh private project without a usable saved default
- **WHEN** init or bootstrap lacks one or both model inputs, or bootstrap previews that plan
- **THEN** a real run refuses before any writes and the preview exits successfully as a read-only plan, showing only the unresolved inputs as missing and not printing a runnable init command with placeholders
- **AND** the next step names the invoked command and only the missing flags, not an already supplied flag or a migration

#### Scenario: Existing project model values do not follow the Pi default
- **GIVEN** an existing valid project and a different saved Pi user default
- **WHEN** init or bootstrap is re-entered without model flags, or bootstrap previews the existing configuration
- **THEN** the existing model values and categories remain unchanged with no Pi default lookup; preview says that configuration will be retained and does not print an init step as an executable command
- **AND** an existing incomplete project is not automatically repaired by Pi defaults, and explicit re-render keeps its existing rules without a Pi default lookup

#### Scenario: An unavailable selected config is not a first run
- **GIVEN** a private Git project, a path explicitly selected with `--config` that does not exist, a usable Pi default and two valid explicit model flags
- **WHEN** init, bootstrap and bootstrap preview are called against that path
- **THEN** they name the selected path and refuse before effects without looking up a Pi default, creating the selected path or writing under the main checkout

#### Scenario: Legacy bootstrap is not an implicit migration
- **WHEN** bootstrap runs on legacy config even with force, or bootstrap --print previews it
- **THEN** it diagnoses upgrade before writes/install/worktree/pulse; print remains read-only; the named migration routes are the startup transaction (`team up`, which migrates the mechanical shape) and the dedicated explicit config upgrade, never init --force

#### Scenario: The legacy refusal carries a command derived from the project's own configuration
- **GIVEN** a legacy configuration the derivation can locate, met by a write path that is not `team up` (`team dispatch … --print`, `team config set`, `team init`)
- **WHEN** each command refuses the project
- **THEN** the output carries one pastable `team config upgrade-models --task-models '…' --pm-model '…'` command whose category pairs are exactly the retired keys' pairs (fallback included), printed once per run and above the unrelated blockers, and pasting it with `--dry-run` in that project exits 0
- **AND** a shape the derivation cannot locate falls back to the placeholder route and names the obstacle instead of printing a command

#### Scenario: Templates and guidance change without touching history
- **WHEN** completeness/guidance fixtures inspect config/task/ownership/PM/protocol/bootstrap/memory templates and both skills/references
- **THEN** no active worker default/seat policy remains, category/independent PM and original-vs-recovery guidance appear, historical reports/changelog examples are not rewritten and independence/authorization boundaries remain

#### Scenario: Private slice integration leaves shared source unchanged
- **GIVEN** scratch global/project skill links pointing at a preserved main source, and an unlinked private integration tree
- **WHEN** S1 is privately integrated and handed off to S2/S3 for tests and independent verification
- **THEN** shared source/link/consumer configuration hashes remain unchanged, no live installer/restart/other-project action occurs, and handoff evidence records the private commit and released paths while apply tasks remain unfinished until authorized protected-branch delivery

#### Scenario: A source-target change is shared adoption even without an installer
- **GIVEN** fixture skills linked to a source main, as opposed to an unlinked private clone
- **WHEN** rollout guidance and ownership/acceptance evidence are checked
- **THEN** they identify changing that target as affecting later shared reads, prohibit premature partial-main landing, and require either separately authorized and verified stable-source isolation or explicit approval of the identified shared impact before full validated source landing
- **AND** approval of private source tests or this project's config transaction alone does not authorize that shared-source change, link replacement, installation, process restart or another project's adoption; no zero-impact guarantee is made for unknown consumers

#### Scenario: Model-use guidance is not an engine classifier
- **WHEN** a project defines maintenance and audit instead of the initial labels
- **THEN** guidance directs PM to choose configured names and state rationale, the CLI accepts mapped legal names and phase/seat never automatically picks a model

### Requirement: Retired model keys migrate on the startup path with their values unchanged

`team up` SHALL migrate a project whose configuration still carries the retired worker keys (`TEAM_AGENT_MODELS`,
`TEAM_DEFAULT_MODEL`) before it guards the launch identity, before it builds the tmux site and before it starts the
PM: it SHALL print the plan, write a timestamped backup of the configuration under the project's runtime state
directory, commit the migration through the same checked writer the explicit transaction uses (temporary file,
`bash -n`, fingerprint compare-and-swap, atomic rename, one audit line), print the result, and then continue the
same startup against the migrated file — re-entering itself so that every later guard reads the new bytes. No
model value SHALL change: every model string held by the retired keys SHALL appear byte-identical in the project's
new task map or PM model, and the run SHALL print the pairs before → after with the values visible, the backup
path and the command that restores it.

The derivation is a declared table, not a guess. Each `TEAM_AGENT_MODELS` `<seat>=<model>` becomes a category named
after that seat, normalized to `[a-z][a-z0-9-]*` (lower-cased, other characters folded to `-`, a leading
non-letter removed, printed with both spellings when normalization changed it); `TEAM_DEFAULT_MODEL` becomes the
category `default`; `TEAM_PM_MODEL` carries over unchanged, and when that key is absent or empty the value of
`TEAM_DEFAULT_MODEL` SHALL be used and the run SHALL say so. A configuration carrying a retired key next to a
contradicting new value SHALL be refused.

The migration SHALL fail closed — no configuration byte, no backup, no audit line — on every shape it cannot
locate: a relevant line that is not a top-level single-line literal, a duplicate key, an expanding value, a model
value that is not a valid model, a category name that cannot be normalized, a normalized category colliding with
another, the fallback name `default` colliding with a seat-derived category, a retired key present in the
environment instead of the file (whose route is `unset`), or a configuration shape newer than this tool knows. A
refusal SHALL name the file and the exact obstacle; when the derivation itself is unambiguous it SHALL also print
one paste-ready `team config upgrade-models --task-models '<derived map>' --pm-model '<derived model>'` command,
and when it is not, it SHALL print no such command.

Detection SHALL be a version table with one row per migration — the shape it matches, the transform it applies,
the version that introduced it — applied in order and idempotently. A freshly initialised project SHALL carry the
current shape number (`TEAM_CONFIG_VERSION`) and a migration SHALL write it; a configuration without that key
SHALL be classified by its keys; a shape number higher than the newest known one SHALL be refused rather than
migrated with an older row.

`team up --print` SHALL write nothing (no configuration byte, no backup, no audit line, no cache) and SHALL print
the same prediction — the pairs it would write and the backup path it would use — exiting zero when the migration
is available or not needed, and refusing when it is not. `team up --no-migrate` SHALL write nothing and refuse,
naming the manual transaction; against an already-current configuration it is a no-op. When a migration ran and a
later step of the same startup fails, the run SHALL name the backup path and the restore command alongside that
failure. `init` and `bootstrap` SHALL NOT migrate: they keep refusing a retired-config project, naming the startup
route next to the manual one.

#### Scenario: An old project migrates on the next start, values unchanged

- **GIVEN** a fixture project whose configuration carries `TEAM_AGENT_MODELS='dev=vendor/light verify=vendor/strong:high'`, `TEAM_DEFAULT_MODEL=vendor/base` and no new-policy keys
- **WHEN** `team up` runs in it
- **THEN** it exits 0, the resulting configuration lists the pairs `dev=vendor/light`, `verify=vendor/strong:high` (retired keys gone) plus the fallback pair, byte-identical to the old values, the run prints each pair before → after, the backup path and the restore command, `team config list` exits 0 afterwards, and `team dispatch <agent> <ID> <brief> --print` renders the fallback model for a brief whose `category:` is the fallback name

#### Scenario: A shape that cannot be located is refused with zero bytes written

- **GIVEN** configurations whose relevant line is not a top-level single-line literal (a duplicate key, an expanding value, a key set through an exported environment variable) and a configuration whose seat-derived category normalizes onto the fallback name
- **WHEN** `team up` runs against each
- **THEN** each run exits non-zero, the configuration file's hash is unchanged, no backup and no audit line was added, and the output names the file plus the exact obstacle (the line and its shape) or the colliding fallback name

#### Scenario: The preview predicts, and --no-migrate returns to the manual route

- **GIVEN** the old-project fixture above
- **WHEN** `team up --print` runs, then `team up --no-migrate` runs on the same starting bytes, then the real `team up` runs
- **THEN** the preview exits 0, prints the pairs it would write and the backup path, and leaves the configuration's hash, the audit file and the backup directory unchanged
- **AND** `--no-migrate` exits non-zero, prints the paste-ready derived command and writes nothing; the following real run applies exactly the pairs the preview printed

#### Scenario: An unknown shape is neither passed through nor guessed

- **GIVEN** a configuration carrying a shape number higher than this tool's newest known shape
- **WHEN** `team up` runs in it
- **THEN** it exits non-zero, names the shape number it read and the newest one it knows, writes nothing and applies no older migration row

### Requirement: The startup path reports a newer tool release without installing it

`team up` SHALL compare its own version with the version published for `teamsmith` on the npm registry at most
once per 24 hours: the lookup is bounded — abandoned after two seconds — and its result is cached in the project's
runtime state directory as the check time, the version found and the local version at check time. When the local
version is older than the published one, the run SHALL print exactly one line naming both versions, the pastable
upgrade command (`npm i -g teamsmith@<published> --registry https://registry.npmjs.org`), `team install` as a
separate option for first-time shared discovery, and the fact that the tool never installs itself. Every other outcome — no npm, no
network, a timeout, a failing or unparsable answer, an equal or older published version — SHALL print nothing and
SHALL NOT change `team up`'s exit code or whether the PM is started.

The lookup SHALL run after the start decision, and a failed lookup SHALL be remembered for the same window so an
offline project does not pay it on every start. `TEAM_UPDATE_CHECK=0` SHALL suppress the lookup entirely. `team up
--print` SHALL perform no lookup and write no cache, and SHALL say that the check was skipped.

#### Scenario: Only a newer published version prints the line

- **GIVEN** a scratch project and a stub npm on `PATH` answering (a) a newer version, (b) the same version, (c) an older version, (d) a failing command and (e) an unparsable answer
- **WHEN** `team up` runs against each with no cache
- **THEN** only (a) prints a line, and that line carries the local version, the published version and the pastable upgrade command and the optional first-time link step, not an instruction to repeat it after upgrades or a call to `install.sh`; neither installation runs; (b) to (e) print nothing
- **AND** in all five runs the exit code and the start decision equal a run with `TEAM_UPDATE_CHECK=0`

#### Scenario: The cache bounds the lookups and the escape hatch removes them

- **GIVEN** a stub npm counting its invocations, and a cache recording the check time
- **WHEN** `team up` runs twice with a fresh cache row, twice with an expired one, and once with `TEAM_UPDATE_CHECK=0`, all against the newer-version stub
- **THEN** the first two runs invoke the stub zero times, the next two exactly once each, and the last zero times and prints nothing

#### Scenario: The preview says it skipped the check

- **WHEN** `team up --print` runs with an expired cache and the stub npm on `PATH`
- **THEN** the stub is invoked zero times, the cache file's bytes are unchanged, and the output says the check was skipped

### Requirement: Installed team instructions separate shared rules from role procedures without losing required duties

The generated AGENTS managed section SHALL retain shared roles, boundaries and reading order, not role procedures or PM-specific authority. The PM prompt SHALL retain the startup, pending-work inspection and authorized dispatch/verification decisions without requiring every reference first. The worker prompt SHALL retain assignment identity, worktree/branch, brief and ownership scope, security and cross-project boundaries, endings, evidence, report and applicable settled delivery. The daily skill SHALL keep its useful team command/reference index; the PROTOCOL summary SHALL point to the authoritative procedure homes, not restate them.

The split SHALL preserve dispatch, writing, key-replies, watchdog, verification, adapter, boundary and initialization obligations on each still-specified surface. Required local statements MUST NOT become bare links. In particular, retain the PM reply duty, independent verification, category/recorded-model recovery, legal endings and disk handover. Substantive independent reading, not a keyword total, length limit, benchmark or AI score, judges preservation; no rule registry or new prose gate. No dispatch, publication, lifecycle, model selection, capacity or gate-scope behavior changes.

The daily skill SHALL be the authoritative PM source for acting within user authorization: fact-checking, decomposition/delegation, small reversible choices, correction coordination, independent review and closeout need no repeat approval. Proposal-only work stops at the proposal. For a user decision, advance unaffected work, then bring a recommendation and concrete impact. Product trade-offs, scope changes, production operations, merges, pushes and releases retain their authorization boundaries. The PM MUST NOT make any product change, including code, shipped guidance, templates, tests, build files and lockfiles, on any branch or worktree, directly or through another execution tool or model acting under the PM assignment. Directory ownership authorizes administration of scope, not PM implementation. The PM assigns eligible workers explicit write authority, or reports the blocker; authorized project-management records and authorized clean integration of independently verified worker changes remain PM work. The startup prompt SHALL point to the daily authority and remove the small-fix exception, and shipped merge instructions and the ownership template MUST NOT authorize PM product edits by another route. Existing local files are not automatically rewritten.

The PM startup prompt and daily adoption guidance SHALL retain the four separately recorded tool-source upgrade steps with per-command preview and authorization, distinct from routine work. The daily skill SHALL be the single complete default standby rule: PM may enter with a reason only when no work can advance, no task or verification is running and no result is expected to return automatically. Project restrictions take precedence. Waiting only for a human decision may qualify; an empty board or turn ending alone does not. Manual exit remains human-only; ordinary Pulse wake-ups are suppressed, with the existing correlated scheduled Reminder and provably bound standby state exception. No new automatic state change.

The startup checklist SHALL only instruct starting Pulse when it is down and the PM is not on standby. Its later guidance and the generated PROTOCOL summary SHALL point to the daily standby rule. PM legal endings and return on background completion remain. New projects receive the new default; existing projects may explicitly adopt via the existing refresh paths. Changing source, restarting Pulse, or resuming a conversation does not replace existing project or branch files or erase conversation history.

#### Scenario: Each role can enter through the shipped instructions

- **WHEN** a reviewer follows the shared AGENTS reading order, PM and worker startup pointers, daily command index and generated PROTOCOL links in a complete source
- **THEN** shared text states shared duties and applicable project restrictions; PM finds daily workflow and decision boundaries; the worker finds the applicable task guidance and delivery essentials; config and first setup have separate starts; each pointer resolves to its authoritative text
- **AND** another capability's still-required local statement remains stated where required, not replaced with only a link

#### Scenario: Removing a required local statement is not accepted as slimming

- **GIVEN** a candidate replaces a required writing statement on a role surface, a locally required PM reply duty, or a prompt's background-ending statement with only a link
- **WHEN** a non-author compares the actual surface against its controlling capability
- **THEN** the missing statement is reported even if structural or behavioral checks pass; it is restored locally or returned for separately scoped change review

#### Scenario: Worker variants retain their applicable contracts

- **WHEN** local and remote workers are prompted by built-in Pi and by templates with and without the background-lane placeholder
- **THEN** each gets identity, assignment/safety/evidence/report essentials and three endings, with local or authorized remote delivery as applicable
- **AND** lane-tool instructions appear only where supplied and direct workers to end the turn, harvest on completion wake-up without waiting in-turn, and use dispatch's on-disk recovery evidence

#### Scenario: The default instruction distinguishes PM work from a user decision

- **WHEN** a reviewer reads the daily authorization rule used by all PM models
- **THEN** it permits fact-checking, decomposition/delegation, reversible choices, correction coordination, independent review and closeout only within authorization; it stops proposal-only work at the proposal even where goal and scope are agreed
- **AND** it advances unaffected work before a recommendation with impact, and reserves product, scope, production, merge, push and release decisions as before

#### Scenario: Startup and daily instructions keep authorization without prescribing upgrade steps for routine work

- **WHEN** a reviewer compares the PM startup and daily passages with the existing tool-source upgrade guidance
- **THEN** startup points to daily authorization; the upgrade passages limit the same four recorded steps to upgrades and retain preview and authorization per command, including configuration and first fresh launch
- **AND** the linked-source risk and local shared-state approval remain explicit; a non-implementer still executes independent review

#### Scenario: The new rule does not change installation or refresh

- **WHEN** a reviewer compares how the relocated authorization rule ships and is adopted with the existing explicit-init refresh behavior
- **THEN** it comes from the selected tool source; existing project AGENTS changes only through explicit refresh, with user rules outside markers preserved
- **AND** no automatic refresh, relocation, AGENTS-only write or update to running sessions is promised; adding bundled skill entries does not change the managed-file writer or widen refresh authority

#### Scenario: Standby entry has one default rule and does not bypass project policy

- **WHEN** a non-author reads AGENTS, startup, daily, PROTOCOL, references, README and the ordinary running-PM Pulse message
- **THEN** only daily grants entry with a reason under the adopted idle conditions and defers to stricter project policy; human-only waits can qualify, but an empty board or a finished turn alone cannot, and awaiting background completion is distinct
- **AND** startup checks only that Pulse is down and PM is not on standby; human exit, ordinary suppression and the correlated Reminder exception are unchanged
- **AND** ordinary notices retain `[pulse]` and `team digest` guidance and name actions under `watchdog`, without standby commands or wake promises; the split changes no wake selection, counting, retry, delivery, queueing or recovery and promises no unattended project, state or session updates

#### Scenario: A review correction and a product conflict are not PM implementation

- **GIVEN** a review finds a one-line product defect in a PM-administered path, or the proposed integration conflicts in a product file
- **WHEN** the adopted PM guidance is followed
- **THEN** PM records and delegates it with explicit write scope, or reports the blocker; candidate provenance and the observed PM work show no product edit by PM on any branch or worktree, including edits left uncommitted, performed via a tool, or later handed to a worker
- **AND** a worker resolves product conflicts on the task branch against the agreed base, then submits a new candidate for independent review and authorized integration; PM ledger work remains allowed, and obsolete generated prose is not treated as permission or automatically rewritten

### Requirement: Explicit init refreshes a well-formed managed AGENTS block and describes its other effects honestly

For an existing project with valid current model policy, normal `team init` without `--force` SHALL refresh the managed AGENTS block from the current rendered template. The explicit `<!-- teamsmith:begin -->` and `<!-- teamsmith:end -->` delimiter lines are the update boundary: a delimiter is recognized only as an exact standalone full line outside a fenced code block, never by matching the word teamsmith or a heading name in arbitrary content. The writer SHALL scan the whole file and count every eligible delimiter candidate before it decides anything; it MUST NOT act on the first match and stop. From that complete set exactly three outcomes follow: one balanced eligible pair → refresh it; no eligible delimiter line at all → append one block; any other set → refuse (see below). A marker-looking string that is quoted in prose, indented, shares a line with other text or sits inside a fenced example is ordinary content — never a delimiter candidate and never an error. Text within the eligible pair is managed and replaced; both delimiter lines themselves and every other byte of the file — preceding and following sections, ordinary non-Teamsmith headings, project-specific rules, those non-delimiter marker examples, line order, line-ending style and whitespace — SHALL be preserved unchanged. The update SHALL be a byte-range replacement between those two lines, and the replacement body's line terminator SHALL be the existing begin-delimiter line's own terminator (`\n` or `\r\n`), used for every inserted line, including in a file whose endings are mixed. LF, CRLF, mixed line endings and a final line without a newline are supported inputs, and the writer MUST NOT normalize them, add a final newline or otherwise change a byte outside that range. An old `pi-team` pair without a current pair SHALL migrate to the current markers and receive the same replacement, and that conversion SHALL replace only that pair's two delimiter lines: a `pi-team` example outside the pair MUST remain byte-identical. A file with no eligible delimiter line SHALL retain its prior contents and gain one current block, allowing the separating newline; a missing file SHALL be created. Repeating the same init inputs SHALL leave AGENTS bytes stable with one current pair. `--no-skills` SHALL skip skill/extension installation, not AGENTS refresh. Refusal is reserved for genuine ambiguity and for a file where the boundary cannot be placed safely: two or more eligible pairs, an eligible begin without its end, an end without its begin, current and legacy delimiter lines mixed so that one would have to be guessed, or no eligible pair in a file that ends inside an unclosed fenced block (an appended block would land inside that fence and be appended again on every run). In those cases the writer MUST leave the file byte-identical and report a named failure instead of guessing, rewriting, refreshing the first pair or claiming a refresh.

Guidance shipped on the AGENTS managed section and the PM startup prompt SHALL state that project-specific rules belong outside the Teamsmith markers and that the managed block is not a customization surface; the detailed existing-project recipe SHALL stay in `references/migration.md`, including the PM's duty to inventory local rules currently inside the block and preserve them outside under the project's actual authorization before a later refresh. That guidance MUST NOT authorize automatic classification or relocation of arbitrary existing text.

Non-force refresh SHALL retain the bytes of an existing valid config and existing ledger documents that init normally skips. Guidance MUST NOT extend that promise to all other paths or to file metadata: init also creates missing document scaffolding, writes ignore/support files, normalizes config permissions and, unless skipped, handles project-local installation. The sequence SHALL be described as non-transactional: a later failure is not proof that earlier AGENTS/docs/ignore writes did not occur. Guidance SHALL distinguish explicit init refresh from existing-config bootstrap, which does not refresh AGENTS, and from force re-rendering, which can replace config/ledger and is not necessary for AGENTS refresh. Existing legacy-model refusal and install-conflict behavior SHALL remain unchanged.

Refresh guidance SHALL disclose the render parameters it uses and the actual main-root write target. When a valid existing contract is being refreshed without `--force`, a render parameter not supplied on the command line SHALL take that contract's present value; the ordinary defaults (main-root basename session, `dev verify` roster, `docs/team` docs, `pm` PM window) apply only to a fresh project or an absent key, and an explicitly supplied value still wins. Guidance SHALL keep the current AGENTS render's `main` protected-branch value visible as a limitation, require a private-copy preview with the project's actual inputs before live adoption, and disclose that customization inside markers is not protected. No automatic live adoption or repair of malformed/multiple/mixed marker blocks is promised by this contract.

#### Scenario: Verbose old current block becomes the rendered shorter block without losing outside text

- **GIVEN** a project with valid current config and existing ledger documents, and a normal AGENTS block longer than the replacement with unique complete custom text before and after it, including an ordinary non-Teamsmith heading, Chinese project rules, an indented marker-looking line and a fenced example quoting both delimiter lines
- **WHEN** non-force init runs with matching explicit render inputs
- **THEN** the extracted inclusive managed block equals the independently rendered current template, the old managed-only text is absent, exactly one current pair remains, and the whole AGENTS file is shorter
- **AND** the outside custom text, its line order and whitespace, the fenced example and existing config/ledger document bytes are byte-identical to before

#### Scenario: Legacy markers migrate line-scoped and repeated refresh stabilizes

- **GIVEN** the same file shape using only the `pi-team` marker pair, plus an outside fenced example that also quotes the legacy delimiter lines
- **WHEN** non-force init runs twice with identical inputs
- **THEN** no legacy delimiter line remains at the managed pair's position, one current block equals the rendered template, the outside example still reads `pi-team` byte-for-byte, outside text survives, and the AGENTS bytes after the first and second run are identical

#### Scenario: Quoted and indented marker examples are ordinary content, not a failure

- **WHEN** non-force init runs on a file whose prose quotes the delimiter inline, whose example indents it, or whose **closed** fenced example contains both delimiter lines, while no eligible fence-outside delimiter line exists
- **THEN** the file keeps every existing byte and gains exactly one appended current block, and the command reports an appended block rather than a refresh or a failure
- **AND** repeating the invocation still leaves one pair and rewrites none of those examples

#### Scenario: Genuine ambiguity is refused instead of guessed

- **GIVEN** a file with two or more eligible pairs, an eligible begin without its end, an end without its begin, or current and legacy delimiter lines mixed so that one must be guessed
- **WHEN** non-force init scans every eligible delimiter candidate and finds that set
- **THEN** the file is byte-identical after the run and the command names that file as a failure rather than printing a refresh or an append message; no pair is refreshed in place of the refusal
- **AND** repeating the invocation neither resolves the shape by itself nor adds a block

#### Scenario: Line-ending style and a missing final newline survive the range update

- **GIVEN** a supported pair inside a CRLF file, a file with mixed line endings, and a file whose last line has no terminating newline, each with unique outside text
- **WHEN** non-force init refreshes the pair
- **THEN** only the bytes between the two delimiter lines change, both delimiter lines are byte-identical to before, and every inserted body line uses the begin delimiter line's own terminator — so a CRLF block receives CRLF body lines and a mixed-ending file follows its begin line
- **AND** every outside byte — including other CRLF/LF endings and the absence of a final newline — is identical to before, and none of these inputs is refused as a formatting violation or rewritten into a normalized form

#### Scenario: A block is never appended inside an unclosed fenced example

- **GIVEN** a file with no eligible delimiter line that ends inside an unclosed fenced block quoting the delimiter lines
- **WHEN** non-force init runs twice
- **THEN** each run leaves the file byte-identical and names the unresolved fence as the reason instead of appending a block inside it
- **AND** the file does not grow a new block per run, and the project resolves the fence before refreshing

#### Scenario: Placement guidance reaches the PM without a relocation promise

- **WHEN** the rendered AGENTS managed section, the PM startup prompt and the existing-project recipe in `references/migration.md` are read
- **THEN** the first two carry a short statement that project-specific rules go outside the markers and that the managed block is not a customization surface, and the third owns the detailed preview/preserve/authorize sequence
- **AND** the guidance requires the PM to inventory in-block local rules and preserve them outside under the project's authorization, and does not claim that init moves or classifies any outside text

#### Scenario: No marker appends and a missing file is created

- **WHEN** non-force init runs in one valid project whose AGENTS has custom text but no eligible delimiter line and another whose AGENTS is absent
- **THEN** the first retains its custom contents and appends one rendered current block with the permitted separator, the second receives that block, and repeating each invocation does not add another block

#### Scenario: Skipping skills does not skip refresh

- **GIVEN** a valid project with an old supported AGENTS block and no project-local skills/extensions
- **WHEN** matching non-force init runs with `--no-skills`
- **THEN** AGENTS becomes the rendered current block with outside text preserved, skill/extension installation is reported skipped and neither install directory is created
- **AND** the command is not described as an AGENTS-only or globally write-free operation

#### Scenario: Non-default project parameters are previewed rather than inferred from a skipped config

- **GIVEN** a valid project with a non-default session, roster, docs path and PM window, its existing config bytes recorded, and a main protected branch
- **WHEN** the explicit matching non-force init invocation is previewed in a private copy and then exercised there
- **THEN** the rendered section names those parameters and correct paths, equals the template rendered with those inputs, and preserves the existing config and existing ledger documents
- **AND** guidance names the different bare-init defaults and current hard-coded protected-branch render value rather than promising that all non-default configuration is inferred

#### Scenario: A bare refresh on a valid contract renders that contract's own parameters

- **GIVEN** a project with a valid current config whose session, roster, docs path, PM window and gates differ from the ordinary defaults, and its existing config bytes recorded
- **WHEN** ordinary non-force `team init` runs without `--session`, `--agents`, `--docs`, `--pm-window` or `--gates`
- **THEN** the refreshed managed section names that contract's values, matches the block rendered with the same parameters supplied explicitly, and the existing config bytes are byte-identical
- **AND** the same command in a project with no config still renders the main-root basename session and the `dev verify` roster, an explicitly supplied flag still wins over the contract value, and `--force` still re-renders from explicit inputs or the ordinary defaults

#### Scenario: Force, bootstrap and late failure are not mistaken for safe refresh shortcuts

- **WHEN** refresh guidance and the existing force/bootstrap/install-conflict fixtures are reviewed alongside the normal-init refresh results
- **THEN** ordinary init needs no force for AGENTS replacement, existing-config bootstrap leaves AGENTS unrefreshed, force is identified as a broader config/ledger re-render and not a legacy-model migration, and a late install failure is not described as rolling back earlier writes
- **AND** no supported-shape claim is extended to duplicate or mixed marker pairs, to preservation of project customization inside the managed pair, or to a repair heuristic that guesses which delimiter is the real one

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

### Requirement: An established project has a settings entry separate from first setup

`teamsmith-config` SHALL guide existing projects through read, preview, authorized write and readback. `teamsmith-init` SHALL lead first setup and hand off to daily work, not serve as the settings manual. Updated entry surfaces SHALL use short pointers, without implying an unchanged old copy acquired them.

#### Scenario: Change a category model in an existing project

- **GIVEN** a working project with an existing task-model mapping and a recorded assignment, and a known current guidance source
- **WHEN** a reader follows that source's updated daily pointer or opens its config page directly, checks which CLI will actually write the project's settings, and receives authorization to change one mapping
- **THEN** the page leads through `team config list`, `team config set-task-model <category> <model> --dry-run`, the existing write and readback/audit, not through init, bootstrap, or direct file editing
- **AND** the dry run leaves configuration and audit unchanged; the write changes the named mapping, new assignments read it, and ordinary same-task recovery uses the recorded model and SID

### Requirement: The role entry points do not require automatic adoption by an existing project

A normal new launch from a complete source SHALL name its applicable role page by resolved path, independently of project-local copies or Pi discovery. Guidance SHALL distinguish actual tool source, installed entries, project/branch text and session history. Missing pages leave self-contained instructions, with no search for same-name replacements or automatic installation.

#### Scenario: An old project uses a new launch source without refreshing

- **GIVEN** an older project-local copy or pinned link, old AGENTS and an unfinished branch
- **WHEN** a PM or worker is normally started using the complete newer CLI, without init or install
- **THEN** the startup briefing points to the matching new source page, while the old project copies, local rules and branch remain unchanged
- **AND** a launch still using the old CLI, a live reused process, or a special Reminder resume without startup briefing is not presented as a new briefing; an unchanged old copy has no new cross-links and a shared link can read new target bytes without gaining missing sibling entries

#### Scenario: Explicit adoption keeps local rules and does not replace in-flight work

- **WHEN** an existing project follows the documented authorized ordinary-refresh path
- **THEN** the advice preserves custom text outside the managed boundaries, names any conflict and other init effects, and leaves assignment identity, branches and live processes alone; a missing role page points to a complete source rather than silently changing installation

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

### Requirement: One shared directory link from the invoked CLI

`team install` SHALL expose the invoked package's entire `skills/` directory, including `handover`, via the single link `~/.agents/skills/teamsmith.bundle`. It SHALL work outside projects and report the destination, source and link result. It MUST NOT replace the parent, manage individual Skill names, install packages or extensions, alter project files, source bytes or permissions, edit Pi settings or refresh sessions.

#### Scenario: One entry, not one per page

- **GIVEN** complete CLI A, the shell's npm belonging to B, no Git project or Pi setup and no shared entries
- **WHEN** A's npm command runs `team install`
- **THEN** it exits 0, reports one creation and creates only the necessary parent directories and the single directory link to A's `skills/`, without consulting npm
- **AND** the four Teamsmith pages and independent `handover` are reachable through that link, with no direct per-page entries added

#### Scenario: Old direct paths and projects survive

- **GIVEN** direct links to current and older sources, a handwritten `handover`, a broken old entry and unrelated Skills
- **WHEN** installing from A inside an old project with an unusable project configuration
- **THEN** the same link is added without loading that configuration, replacing the parent or changing any existing entry, project copy, rule or extension
- **AND** direct `install.sh` retains its options, defaults and link replacement; project installation retains link, copy, skip and extension behavior

#### Scenario: No substitution for an incomplete source

- **GIVEN** A's npm entry but A's entire `skills/teamsmith` directory redirected into complete package B
- **WHEN** installation runs with other complete sources available
- **THEN** it exits nonzero naming the source problem without creating a target, even if all resolved pages belong to B
- **AND** a project-only copy, redirected `skills/` tree or declared page, missing declared directory or missing or misnamed declared page, including `handover`, also fails without borrowing pages
- **AND** restoring A and invoking its normal npm command through a prefix alias succeeds with the single target in A even while npm on PATH belongs to B

#### Scenario: Help is not installation

- **WHEN** the start group, `team help install`, `team install -h` and `team install --help` are read outside a project in each supported help language
- **THEN** the group lists the command, the three command pages agree within each language and identify the user-level whole-directory link including independent Skills, and nothing is installed
- **AND** `--target`, `--copy`, `--uninstall` and `--force` each exit 2 without writing

### Requirement: One shared entry is never replaced

Installation SHALL skip a link resolving to the intended directory without rewriting it. Any other occupancy of the single destination SHALL fail without removal, replacement or nested writes. An unsuccessful creation SHALL return nonzero and identify the failed operation without claiming a completed install.

#### Scenario: Repeat and conflict at the bundle name

- **WHEN** installation repeats with a matching link, including a relative link
- **THEN** it reports a skip and exits 0 with link identity and text unchanged
- **AND** a foreign link even to the same version, dangling link, ordinary file or real directory at that name instead yields nonzero, identifying the obstacle, link target where applicable and intended source, with no change to the entry or its contents

#### Scenario: A destination appears during creation

- **GIVEN** the destination was free but a directory or a link to a foreign package directory appears just before the sole link creation
- **WHEN** the actual creation is attempted
- **THEN** it fails without replacing the late entry or writing inside either directory, and reports no additions
- **AND** any newly created empty parents can remain; after separately moving the obstacle aside a retry creates just the bundle link

### Requirement: Pi can rediscover the linked tree without reinstalling

With ordinary recursive Pi discovery enabled, an intact package at the same linked path and no competing names or exclusions, all bundled Skills SHALL be discoverable together after reload. New names SHALL require no repeat installation. Guidance SHALL distinguish filesystem availability from per-name selection, including user filters, old entries and project precedence.

#### Scenario: An upgrade adds a previously unknown Skill

- **GIVEN** only the shared directory link and a Pi session listing the four Teamsmith names and `handover` from A
- **WHEN** A is replaced at the same path with changed page content and an additional valid uniquely named Skill and that session reloads
- **THEN** Pi lists the new name from A and reads the updated page without another `team install`, settings change, per-name registration or link rewrite
- **AND** if a later replacement lacks a page, reload no longer supplies that page from A; no old entry is pruned or page restored by Teamsmith

#### Scenario: Selected sources need not be uniform

- **GIVEN** trusted older project pages, a separate Pi user package and then the additional shared link
- **WHEN** following the documented checks before and after adding the link and outside the project
- **THEN** the reader can compare each selected path and actual file with the independent inventory, distinguishing a shadowed page from a missing page and identical files from different same-name files
- **AND** guidance warns that old direct entries including a hand-maintained `handover` remain intact but need not win, and neither a filtered path nor a dangling link guarantees an available page

### Requirement: Global installation guidance separates adoption, upgrade and recovery

The installation and upgrade instructions SHALL present a usable Pi package and optional first-time CLI linking as alternatives. They SHALL distinguish discovery from installation, show how to check sources and reverse only a confirmed creation, and not prescribe project initialization, per-page repair or legacy bulk uninstall.

#### Scenario: A working Pi package needs no second install

- **GIVEN** Pi already offers the intended pages, whether from one desired package or a chosen mix of project pages and a Pi user package
- **WHEN** following the documented route for that case
- **THEN** no npm CLI, new links, Pi settings edit or project refresh is required; the guidance distinguishes local availability from user-wide availability
- **AND** for CLI adoption it identifies the invoked CLI before linking, checks actual selections after reload and distinguishes same-path updates from a changed prefix, stale copy or broken target

#### Scenario: Version checks do not prescribe a legacy installer

- **GIVEN** a configured project, an npm CLI installed outside Git and a foreign shared `handover` link
- **WHEN** `team version --check` runs in the project
- **THEN** it still reports the source directory, disk version and existing session assessment, without inferring a copy install from the absence of Git or requiring `install.sh`
- **AND** neither the check nor the startup upgrade notice changes any shared links

#### Scenario: Reverse only a confirmed creation

- **WHEN** following the recovery instructions after a successful creation, a skip, redirection or interruption
- **THEN** only the confirmed creation still linked to its recorded source is unlinked; skipped, redirected or uncertain entries and direct paths survive, originals return only to free names, and discovery is checked again without promising a package downgrade
- **AND** README distinguishes this recovery from `install.sh --uninstall`, which can remove same-name links, real directories and the old `pi-team` alias regardless of who created them

### Requirement: Workflow selection is a first-creation decision

First `team init` or direct `team bootstrap` SHALL save one project JSON choice: `openspec` by default, `brief` only with `--workflow brief`. The Bash diagnostic defaults to 1 and 0 respectively, never selecting workflow. Legacy projects stay on OpenSpec without conversion. The PM SHALL check provenance before adoption. No environment, command file, tool availability, upgrade, refresh or rebuild SHALL switch workflows.

Selected source SHALL govern startup guidance in both workflows.

#### Scenario: Startup guidance follows the selected source in both workflows

- **GIVEN** either a `brief` or an `openspec` project started with a default or an approved selected Bash source
- **WHEN** Teamsmith renders shared guidance and PM/worker launch prompts (including prompts rebuilt on resume) and the roles run their normal startup
- **THEN** the shared `AGENTS.md` managed block embeds no fixed documents directory or PM session/window target: ordinary `team init` refreshes only the main-root block, branch copies change only through authorized branch sync, and existing `PROTOCOL.md`/`OWNERSHIP.md` differences are settled manually by their owner under original authority, never by forced rebuild or startup disk writes
- **AND** prompts distinguish main-root filesystem read paths under the selected ledger from the worker's own worktree report relative path on its branch and repository-relative paths for `git show <branch>:<path>`; notification targets stay tool-determined and path/session examples explain generated defaults only, without overriding project rules, permissions or ownership grants
- **AND** when the selected source is confirmable and free of real rule/permission conflicts, roles proceed with the selected locations without stopping over stale default-path examples and without a forced `team paths` step; optional absent files such as a missing thread are skipped normally and no new mandatory reads are added. Only when the source cannot be confirmed or a real rule/permission conflict exists do they avoid guessing or reading the wrong place and stop only the affected part

#### Scenario: Preview, creation, immediate reload and later use agree

- **GIVEN** fresh projects with valid setup inputs and no explicit diagnostic overrides
- **WHEN** one uses init then bootstrap and another previews and performs direct bootstrap, with the option on the first write in each, and controls omit it
- **THEN** preview changes nothing and shows the prospective choice, including the option on the proposed init for a brief project; only the actual first write decides, so omitting the option after a brief preview saves OpenSpec
- **AND** only the workflow is saved in the main checkout's `.pi/team/config.json`; the diagnostic, commands, roster and models stay in `.pi/team/config.sh`. Generated instructions, immediate reload, dependency messages, subsequent paths, doctor, startup, task creation and stopped recovery agree
- **AND** supplying either workflow name in the environment changes neither selection nor saved settings, even on first bootstrap; invalid or repeated selection arguments fail before setup effects and an incomplete model plan remains read-only and not runnable
- **AND** reading the first saved choice does not require executing a JSON file, finding a new interpreter or starting the panel

#### Scenario: No migration through a repeat command

- **GIVEN** a genuine pre-choice installation with a missing, empty, 0 or 1 diagnostic setting, or a project created with either JSON choice
- **WHEN** ordinary init, bootstrap preview and bootstrap are repeated without the option
- **THEN** the existing choice and diagnostic entries remain as found, no JSON appears for a legacy project, absent or empty legacy diagnostics still default to 1, and the managed refresh and preservation rules apply
- **AND** the first-use option on an existing project or with forced initialization stops before effects. A separately authorized full re-render without that option resets the Bash settings to the applicable template defaults without creating, replacing or dropping any project JSON
- **AND** a failure after both files are saved, including failure to start Pulse, does not permit another first choice

#### Scenario: Saved choices survive incomplete installation

- **GIVEN** a first creation that saved both files but failed during document generation, skill installation, starter catalog creation or Pulse startup
- **WHEN** the PM follows recovery guidance
- **THEN** the original choice stands. The PM checks the actual files and steps, distinguishes missing new outputs from damaged or lost existing work, and does not treat a retained-config bootstrap or a successful exit as proof of complete instructions
- **AND** ordinary init without reselecting may supply never-created documents after checking affected targets. Existing fragments require preservation, comparison and authorized repair, not force or automatic replacement. Installation and startup are verified separately
- **AND** re-entry never silently adds starter labels. Missing first-run steps are disclosed; any later starter addition requires the existing explicit route

#### Scenario: A lost file does not turn a new installation into an old one

- **GIVEN** a newly created installation of either kind, even with an approved alternative command file available
- **WHEN** its main Bash file or expected JSON is missing, unreadable, dangling or not a regular file, the pair is inconsistent, or the JSON is malformed, empty, ambiguous, incomplete or unsupported
- **THEN** setup including preview and rebuild, project reads, startup, task creation, launch preview and execution, recovery, Pulse refresh and review report the affected path and stop the affected action without changing settings, launching workers, publishing assignments, fetching lists or running checks
- **AND** no alternate file, workflow, default, automatic repair or overwrite is used. Restoring the verified original pair allows the same work to resume
- **AND** a genuine old installation without the JSON requirement still works, including one using only an explicitly selected external Bash file; init cannot create a competing pair or rewrite that external file

#### Scenario: Matching files do not prove adoption

- **GIVEN** an old Bash configuration with the exact reserved pairing line in a comment or example body
- **WHEN** the PM assesses first use of the new version, both without a JSON file and with an unapproved example matching the complete brief format
- **THEN** the PM stops adoption in both cases before changing sources or invoking the new tools, preserves the originals and checks prior use and authority with the owner; neither case authorizes a workflow change
- **AND** in isolated controls bypassing that review the reader reports a missing file in the first case but reads brief in the second, indistinguishable from an intentionally created pair. No automatic recognition of provenance is claimed

#### Scenario: Ordinary edits preserve the choice and the ability to detect loss

- **GIVEN** a saved brief project
- **WHEN** the owner prepends a comment, blank line or another setting to the main Bash file and reformats the JSON with standard whitespace
- **THEN** the project still uses brief and the owner can still use the selected commands; subsequently removing just the JSON stops operation rather than reverting to OpenSpec
- **AND** the supported first format uses literal unescaped names and values as in `{"workflow":"brief"}` or `{"workflow":"openspec"}`. Escaped equivalents, duplicate members and objects with additional settings are reported as unsupported or invalid, never silently normalized, discarded or rewritten, even on rebuild

#### Scenario: First writes cannot claim a partial or competing setup

- **WHEN** two first creations with different choices compete, or a write fails before, between or after publication of the configuration files
- **THEN** at most one initial choice is published; a later attempt cannot replace it. No partial file counts as valid or produces a success message
- **AND** before publication there is no saved choice, an incomplete pair stops further setup pending recovery, and after both files are committed later failures report what is already saved; preview never completes a failed write

#### Scenario: Changing command sources cannot change workflow

- **GIVEN** the main project's saved choice, an approved alternate Bash source with a distinct check, and a linked worktree outside the main directory
- **WHEN** commands use `--config`, inherited `TEAM_CONFIG_FILE`, local discovery, or a legal file or directory link
- **THEN** only the main project's JSON determines workflow. Neither a worktree JSON copy, JSON beside the alternate source, a Bash variable or example nor another project's selection overrides it
- **AND** absent local configuration uses the main source; an unavailable selected path or unusable discovered copy stops rather than falling through. A known foreign inherited source is rejected before execution or forwarding even when both projects chose the same workflow
- **AND** the choice and approved command source survive cleaned PM and worker environments, actual dispatch and stopped resumption, notifications, patrol and cold reads of both Pulse summaries, including panel children; no shared terminal environment is changed

#### Scenario: The chosen command file belongs to a linked worktree outside the main directory

- **GIVEN** a PM in the main checkout, a worker in a recognized seat directory, and a selected standard Bash file in an external linked worktree of that repository
- **WHEN** the selected file changes only the session, only the documents directory, then both, compared with the main file
- **THEN** both extensions recognize that selected source. The intended live recipient registers under the selected session, the sender targets it, and the durable message and actual read agree on the selected documents directory under the main checkout
- **AND** registration, queueing, receipt and reading the full text are evidenced separately. An alternate session, main-file default directory and worktree copy are not substitutes
- **AND** a separate repository nested below the main directory or reached through a link is not an eligible same-project source. Failed identification or a changed selected destination cannot silently redirect a launched operation
- **AND** where the selected file's documents directory differs from the main file's, startup reads and receipts use the selected main-root locations while default-ledger same-named files/bodies carry decoy content, verified from each role's natural read paths and returned bodies, with full-body receipt (including a preview-absent tail marker) and decoy-misread checks reported separately on this single 4.2 flow reusing its one natural resume (no extra mandatory reads or extra stop-resume rounds), never prompt string counts or directory hashes alone

#### Scenario: First installation can encounter existing obligations

- **GIVEN** a project without Teamsmith configuration but with an active change under its actual spec root, unresolved project work or conflicting project rules
- **WHEN** the PM follows first-use guidance for a requested brief setup
- **THEN** the PM checks the project rules, actual root, ongoing changes and unfinished records before writing and stops on conflict or unknown status, preserving the work rather than converting it
- **AND** completed historical material alone does not select either workflow, block the choice or get removed

#### Scenario: First pair write needs flock without JavaScript and keeps label creation rules

- **GIVEN** fresh repositories with explicit model arguments and all other prerequisites met, compared between a private `PATH` with working `flock` and no JavaScript runner and private `PATH`s where `flock` is absent or fails to lock
- **WHEN** direct Bash `$BASH …/scripts/team` runs its first real `team init` (including `--no-skills`) or `team bootstrap --no-pulse`
- **THEN** the first configuration pair write itself SHALL NOT require a JavaScript runner: with working `flock` and no JavaScript runner both stated direct Bash commands publish the pair under an exclusive `flock` on the main configuration directory handle (no lock file, released before later setup); this promise covers that configuration write only, not the npm wrapper (needs Node), default Pulse startup (needs JavaScript) or other later steps
- **AND** a qualifying first pair write does not by itself qualify for starter labels: the bundled eight-label catalog is created only under its existing conditions (no project configuration existed, the selected documents directory has neither a board nor a catalog, the label step succeeds and wins concurrent publication); an existing board or catalog (including an empty or custom catalog) is never overwritten or removed, concurrent no-overwrite rules stand, and label publication itself acquires no extra `flock` while independent label editing keeps its own directory lock
- **AND** when `flock` is missing on `PATH` the command stops non-zero naming `flock` and advising to install `util-linux` or place an executable `flock` on `PATH` and retry; when the configuration directory cannot be opened for locking it stops non-zero naming the target directory and access/permission failure and advising to fix directory access and retry; when `flock` is visible but fails to acquire the lock it stops non-zero naming `flock`, the target directory and lock failure and advising to check `flock` executability, directory permissions and whether that filesystem supports directory locks before retrying, without asserting the cause must be the filesystem or telling users with an executable tool only to reinstall
- **AND** in each of these failure cases (directory-open failure meaning after path checks pass, when opening the directory to lock) neither `config.sh` nor `config.json` is published and no label, board, staging file, skill install, AGENTS update or later output is created; this run creates at most the missing configuration directory and its parent directories and changes no existing content
- **AND** first preview (`bootstrap --print`) takes no lock and needs no `flock`; ordinary non-first re-entry (`init` and existing `bootstrap --no-pulse`) without `flock` on `PATH` adds no new lock restriction, converts no legacy file, adds no `config.json` to a legacy single file and neither adds nor replaces starter labels (where the configuration is usable and no commands need filling, configuration bytes also stay unchanged; existing filling of empty commands and other commands' own dependencies are unchanged)
