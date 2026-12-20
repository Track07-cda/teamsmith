## ADDED Requirements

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

## MODIFIED Requirements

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
