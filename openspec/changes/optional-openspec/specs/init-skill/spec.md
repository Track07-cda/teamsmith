## MODIFIED Requirements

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

## ADDED Requirements

### Requirement: Workflow selection is a first-creation decision

First `team init` and first `team bootstrap` SHALL save `TEAM_SPEC_WORKFLOW=openspec` with `TEAM_REQUIRE_OPENSPEC=1` by default or `brief` with 0 on explicit `--workflow brief`. Only a saved project choice selects the brief workflow after setup. A missing or empty workflow means OpenSpec. Neither re-entry, refresh, rebuild, upgrade, environment overrides nor tool availability SHALL switch an existing project.

#### Scenario: Preview, creation, immediate reload and later use agree

- **GIVEN** fresh projects with valid setup inputs and no explicit diagnostic overrides
- **WHEN** one uses init then bootstrap and another previews and performs direct bootstrap, with the option on the first write in each, and controls omit it
- **THEN** preview changes nothing and shows the actual prospective choice, including the option on the proposed init for a brief project
- **AND** the written pair, rendered instructions, same-command dependency messages, subsequent paths, doctor, startup, task creation and stopped-worker recovery agree on each choice
- **AND** supplying either workflow name in the environment alone changes neither the selection nor the saved pair, even on first bootstrap
- **AND** invalid or repeated selection arguments are diagnosed before setup writes; an incomplete model plan remains read-only and not runnable

#### Scenario: No migration through a repeat command

- **GIVEN** a project with no workflow key and a missing, empty, 0 or 1 diagnostic setting, or an existing brief project
- **WHEN** ordinary init, bootstrap preview and bootstrap are repeated without the option
- **THEN** workflow and diagnostic entries remain as found, absent or empty legacy diagnostics still default to 1, and the existing managed refresh and preservation rules apply
- **AND** trying the first-use option on an existing project or with forced initialization stops before effects; a separately authorized full re-render without that option and with no selection conflict uses the target's workflow and its template defaults
- **AND** an unknown stored workflow or ambiguous selection stops setup and dispatch with the configuration path, not a fallback to brief mode

#### Scenario: Selecting another file cannot change the project's workflow

- **GIVEN** one Git project, session and board with its first choice in the main checkout's `.pi/team/config.sh` and a second readable file choosing the other workflow, in both directions including legacy missing keys
- **WHEN** the second file is selected by `--config`, inherited `TEAM_CONFIG_FILE` or worker-local discovery
- **THEN** setup including retained configuration, startup, task creation, dispatch preview and launch, stopped recovery, Pulse reads and review identify the conflicting sources and stop before their respective effects; no fallback, rewritten setting, launch, assignment change, list call or project check resolves the conflict
- **AND** explicitly selecting the original source again restores normal operation without a migration or another stored choice

#### Scenario: Compatible selections survive the actual process boundaries

- **GIVEN** a legitimate link to the project configuration or another explicitly selected same-workflow file with a distinguishable agreed project check
- **WHEN** the PM previews and dispatches, the worker runs from its own directory, a stopped worker resumes, Pulse reads both summaries cold and the verifier runs the review
- **THEN** the selected source and workflow remain effective across cleaned launch environments and panel children; the actual independent checkout records that selected command once, not a substituted default
- **AND** directory-derived identity checks remain in force; existing explicit-only setups without a main file still use their selected file and are not treated as new installations

#### Scenario: First installation can encounter existing obligations

- **GIVEN** a project without Teamsmith configuration but with an active change under its actual spec root, unresolved project work or conflicting project rules
- **WHEN** the PM follows first-use guidance for a requested brief setup
- **THEN** the PM checks the project rules, actual root, ongoing changes and unfinished records before writing and stops on conflict or unknown status, preserving the work rather than converting it
- **AND** completed historical material alone does not select either workflow, block the choice or get removed
