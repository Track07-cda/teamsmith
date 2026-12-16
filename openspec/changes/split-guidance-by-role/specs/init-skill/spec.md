# init-skill delta

## MODIFIED Requirements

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

#### Scenario: The packed tarball carries the entry and the two skills, and nothing of the ledger

- **WHEN** `npm pack --dry-run --json` runs from the repository root and its file list is walked
- **THEN** it lists `bin/team.mjs`, all four bundled `SKILL.md` files, `install.sh` and the single bundled starter task label catalog inside the Teamsmith skill
- **AND** it lists no path under `docs/team/`, `.pi/`, `openspec/` or `node_modules/`
- **AND** the `package.json` declaration check rejects a `files` whitelist missing `bin/`, even when npm still includes the declared bin target
- **AND** the file-list check rejects a package missing `bin/team.mjs`, naming that path; a package missing either new role entry also fails, naming that entry even if it was omitted from the source under test

#### Scenario: The entry is the wrapper, and it is transparent through npm's own shim

- **GIVEN** a real tarball produced by `npm pack` from the same tree and a private npm prefix
- **WHEN** `node bin/team.mjs version`, `node bin/team.mjs help` and an unknown subcommand run, and then
  `npm install -g --prefix <T> ./teamsmith-<version>.tgz` is followed by `<T>/bin/team version` and
  `<T>/bin/team help`
- **THEN** the two `version` invocations print the same `teamsmith <version>` line as
  `bash skills/teamsmith/scripts/team version`, the two `help` outputs are byte-identical to the bash CLI's, and
  the unknown subcommand exits with the CLI's own exit code (2)
- **AND** `package.json`'s `bin` object has exactly one key, `team`, whose value is `bin/team.mjs`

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

## ADDED Requirements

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
