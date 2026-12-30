# teamsmith

**Give one agent real ownership of a project**: it plans, dispatches, accepts independent verification, merges and keeps the ledger.

Runs on Pi; the launch/notify seam is an **internal seam (frozen)** — reserved for a possible future non-Pi adapter, with no compatibility promise (ROADMAP M3.0).

In one line: teamsmith turns a single agent session into a **project owner with a crew that can be inspected** —
not "more agents chatting with each other".

## What it actually does

| Capability | Mechanism |
|---|---|
| Dispatch | Task briefs are self-contained (context / deliverables / boundaries / copy-pasteable acceptance commands); `team dispatch` puts a worker agent into its own tmux window and git worktree |
| **Independent verification** | The agent's report is a **claim**; a non-implementer verifier runs `team review <ID> --dir …` on the PM-prepared independent checkout, and the PM accepts that evidence without running the gates |
| Ledger | `BOARD.md` (state), `reviews/` (verification evidence), `threads/` (decision trail), `DECISIONS.md` (the "why") |
| Not rigid | The watchdog only wakes the owner when there is pending work; standby pauses ordinary Pulse wake-ups; when capacity is tight, work queues instead of thrashing |
| Boundaries | Cross-project interaction is discussion only (`team meeting`) — never command; git/forge work stays with the PM's own tools |

Design rationale: [references/philosophy.md](skills/teamsmith/references/philosophy.md) (8 principles) and
[references/protocol.md](skills/teamsmith/references/protocol.md) (why each rule exists).

## Included

| Skill | Notes |
|---|---|
| [`teamsmith`](skills/teamsmith/SKILL.md) | The PM daily page: scope, delegation, evidence acceptance, merge and follow-up; owns the PM authorization, no-code and default standby rules. Former name: `pi-team` (the `skills/pi-team` compatibility symlink was removed — old absolute paths must be updated) |
| [`teamsmith-worker`](skills/teamsmith-worker/SKILL.md) | The worker page: execution and reporting for the current brief, selecting only its phase's guidance; a seat is not its last task |
| [`teamsmith-config`](skills/teamsmith-config/SKILL.md) | Existing-project settings: read, preview, apply authorized changes, then read back and check the audit; `references/config.md` stays the key/command reference |
| [`teamsmith-init`](skills/teamsmith-init/SKILL.md) | The new-project entry point: settles the setup questions with the user, then runs the one command that writes config, the `docs/team/` skeleton and the protocol section |
| [`handover`](skills/handover/SKILL.md) | Cutting a long session over to a fresh one: land the state on disk, write a pointer-only `docs/team/HANDOVER.md`, then stand the old session down. For when compaction keeps the size right but the session's *shape* degrades |

The maintainers build teamsmith *with* teamsmith, and their ledger — board, task briefs, reports, reviews, decisions —
lives in `docs/team/` of their own checkout. That ledger is deliberately **not** part of the distributed package: what
you install is the product (this file, `skills/`, `bin/`, `openspec/specs/`), not the record of building it.

## Install

If Pi already offers the Teamsmith pages you need — from one Pi package, from project pages and a user package
together, or from the user-level Pi package — nothing further is needed: no CLI, new link, settings edit or
project refresh.

### Global CLI (optional) and project install

Before running `team install`, check that the invoked `team` is the installation you mean when several exist: inspect `type -a team` and the resolved executable. No project is required for that step.

Before project setup, check the [runtime prerequisites](#requirements), project rules and unfinished work. Stop on a conflict or unknown state.
Workflow is chosen once at first write: omit for OpenSpec, or pass `--workflow brief` to `team init` (or first `team bootstrap`) for brief-based tasks without OpenSpec. Never ask an extra question and never switch an existing project.

```bash
npm install -g teamsmith     # the `team` CLI: one npm bin entry, checks bash >= 5 and prints the fix if it is missing
team install                 # optional: one user-level link to the invoked package's whole skills/ directory
cd your-project
team init                    # config + docs skeleton + the bundled skills into the project's .pi/skills/
# team init --workflow brief    # alternative first-creation form for brief workflow
```

`team install` works outside any project and creates `~/.agents/skills/teamsmith.bundle` → the invoked
package's entire `skills/` directory, including the independent `handover` Skill and later bundled Skills.
A link that already resolves to that directory is skipped; any other occupant of the name is refused and left
unchanged. A same-path package upgrade needs no second `team install`: reload Pi and compare each selected
page's path and actual file with the package inventory, because old direct entries, filters and project pages
can still take precedence (see [`skills/teamsmith/references/migration.md` §6](skills/teamsmith/references/migration.md)).

**Workflow choice happens once, before the first write.** Omitting the flag selects `openspec` (also the
default when `init` ran first). Either pass `team init --workflow brief` and then plain `team bootstrap --print` /
`team bootstrap`, or create directly with `team bootstrap --workflow brief --agents "dev verify" --print` followed
by the same command without `--print` (direct bootstrap without `--agents` still defaults to one agent `dev`; plain
`init` defaults to `dev verify`). Brief projects approve work in DECISIONS and task briefs, use header `change: -`
/ `phase: -` without spec fields, and verify task T1 through a separate `phase: verify` task with `--deps T1` on a
different worker in two independent checkouts (candidate and actual merged commit) before closing both. Existing
projects never switch workflows; `TEAM_REQUIRE_OPENSPEC=0` alone is only a diagnostic downgrade. First installation
on a repository with existing unfinished work, active changes or conflicting rules: the PM checks project rules,
the actual spec root and unfinished records before writing and stops on conflict or unknown status.

A new project uses the default model saved in Pi user settings for `routine`, `analysis`, `verify`, and PM.
Use `--task-models` to replace the full task map or `--pm-model` to set just the PM model.

> First session in that project: Pi asks **“Project is not trusted”** before it will load project resources
> (`.pi/skills/` is one), and the skills stay invisible until you answer. `team init` prints the same line:
> answer `pi --approve` (this once) or approve the project in Pi's UI — nothing else is needed, and the skills are
> not modified either way.

`team init` installs the four team-guidance skills (`teamsmith`, `teamsmith-worker`, `teamsmith-config`, `teamsmith-init`) and `handover` into the project's **`.pi/skills/`** — Pi's project-level
skill search path — so any session in that project sees the toolkit (the `openspec init` model: per project, and
version-lockable). The default is a symlink to the package, so package updates are live; `--copy` copies the files
instead (for an ephemeral source such as an `npx` cache, excluding `.git/` and `node_modules/`), and `--no-skills`
skips the step. Re-running is idempotent, `team bootstrap` runs the same step, and a conflict is announced rather
than replaced (`--force` replaces only an entry recognised as this skill).

The first `team init` or `team bootstrap` in a new project creates eight common labels next to its board without
labeling any tasks. Existing projects can choose **Project settings → Task labels → Add common labels** or run
`team board label add-starters`. Both add only missing names. An upgrade alone adds nothing: a linked skill uses
its updated target, while a project with a copied skill must update that copy separately.

### As a Pi package (no global CLI)

If the tag below has not been published yet, substitute the latest released tag.

```bash
pi install git:git@github.com:Track07-cda/teamsmith@v0.5.2      # user level: every project
pi install -l git:git@github.com:Track07-cda/teamsmith@v0.5.2   # project level: recorded in .pi/settings.json
```

- **Pin a released tag**: `@v<version>`, the version `team version` prints. Latest tag:
  `git tag --sort=-v:refname | head -1`.
- The `git@github.com:` form (or `ssh://git@github.com/Track07-cda/teamsmith@v0.5.2`) uses your SSH key and works
  whether or not you have a token; the shorthand `git:github.com/Track07-cda/teamsmith@v0.5.2` takes the HTTPS
  route, so it works anonymously on the public repository and asks for credentials if your access is private.
- The clone lands in `~/.pi/agent/git/<host>/<path>` (user level) or `.pi/git/<host>/<path>` (project level); the
  skill directory — the `<skill>` used in every command below — is `<clone>/skills/teamsmith`.
- `pi list` shows what is installed (add `--approve` for a project you have not trusted in this session yet);
  uninstall with `pi remove [-l] --approve <source>`.
- A user-level package is available in every project; a project-level package is available only in that
  project. Add nothing else when a Pi package already offers the pages you need. After a same-path package
  upgrade, reload Pi and compare the selected file and source for each name with the package inventory.

### From a checkout (developers)

```bash
git clone git@github.com:Track07-cda/teamsmith.git ~/src/teamsmith
pi install -l ~/src/teamsmith    # project level; edits in the checkout are live (nothing is copied)
```

### Without Pi: `install.sh`

On a non-Pi host, `install.sh` puts the skill **files** where a skill directory can be read —
`~/.agents/skills` by default, next to other agent skills:

```bash
./install.sh                 # symlink every skill under skills/ into ~/.agents/skills (edit repo → live)
./install.sh --copy          # copy instead of symlink
./install.sh --target DIR    # custom target (e.g. ~/.pi/agent/skills)
./install.sh --uninstall     # removes its target's same-name links, real directories and the old pi-team alias
```

`install.sh` is the legacy name-based installer. It replaces same-name links in its target. Its
`install.sh --uninstall` removes same-name links, real directories and the old `pi-team` alias regardless of
who created them. Do not use it to undo `team install`; see the recovery and inventory checks in
`references/migration.md` §6.

### What the package declares — and what it deliberately does not

The manifest (`package.json`) declares the bundled skills (`pi.skills: ["./skills"]` loads `teamsmith`,
`teamsmith-worker`, `teamsmith-config`, `teamsmith-init` and `handover`) and exactly one npm `bin` entry — `team` → `bin/team.mjs`, a transparent wrapper that runs the
bash CLI with your argv, stdio and exit status. The files under `skills/teamsmith/extension/` (`team-notify.ts`, `team-bg.ts`,
`team-inbox-watch.ts`) are deliberately **not** in the manifest: teamsmith injects each of them with `-e` when it
starts a PM or a worker window, so they exist only inside team windows. Installing the package adds no global
extension, command or hook to your own session.

## Requirements

| Need | Why |
|---|---|
| **Pi ≥ 0.76.0** | The session harness needs `--session-id`, which `team doctor` fails without; it landed in Pi 0.76.0 and is verified working on 0.85.1. Package installs work from 0.74.0 on, but 0.74.0 lacks `--session-id`, so 0.76.0 is the floor |
| `bash` ≥ 5 | The CLI is bash (no jq/python); the npm `team` entry point checks this before running and prints the fix when it is missing. Measured: `team help` and `team init` exit 2 under bash 4.0; we test on 5.2, so 5 is what we can stand behind |
| `flock` (`util-linux`) | First setup uses it so two processes cannot overwrite project configuration |
| `git` ≥ 2.31 | One worktree per agent; the PM does all branching/merging |
| `tmux` | One window per agent, the PM window, and the pulse window |
| `node` ≥ 20 or `bun` ≥ 1.3 | Needed by the npm-installed `team` wrapper (its shebang is `node`) and by the pulse console/patrol (`scripts/panel`). The Pi-package route and `./install.sh` are bash-only and do not need it; point `TEAM_JS_BIN` at it when it is not on `PATH` |
| **Magic Context** | Recommended for long-lived PM sessions, not required for setup. Without it, continue from [project records](skills/teamsmith/references/memory.md). `team doctor` checks package metadata, not live recall |
| **OpenSpec CLI** (`openspec`) | Required by default for the `openspec` workflow (spec layer and `openspec validate --all --strict` in project gates). Not required by a project explicitly created with `--workflow brief` — that choice is saved once in `.pi/team/config.json` (shown read-only as `spec_workflow`), not `TEAM_REQUIRE_OPENSPEC=0` |
| `podman` | Optional: only for the tmux-touching tests (`skills/teamsmith/tests/container-tmux.sh`) |

No forge dependency: the PM uses `git`/`gh`/`glab` directly, and cross-project contact is `team meeting`.

## Quickstart (in a project repo)

1. **Bring the project up** — ask your agent to run the `teamsmith-init` skill. It settles the questions with you
   (session and roster, gates, VCS mode, patrol rhythm). Check the prerequisites above and existing work first.
   Preview the plan, then write it. For direct first creation with brief tasks, add `--workflow brief` to both
   bootstrap commands. If init already chose the workflow, omit that flag.

   ```bash
   bash <skill>/scripts/team bootstrap --agents "dev verify" --print    # the plan; writes nothing
   bash <skill>/scripts/team bootstrap --agents "dev verify"
   # Check project configuration. For OpenSpec only, make the CLI available and create a missing spec root:
   # openspec init --tools pi   # skip for brief or an existing spec root
   # A pin without a verify workflow (e.g. 1.8.0 core) does not generate opsx-verify; see references/openspec.md §6.
   bash <skill>/scripts/team doctor               # once after setup
   ```

   The plan shows the models bootstrap will save. If Pi has no saved default, pass only the missing model options.
   An existing valid policy is kept, and a config still on the retired worker keys is
   refused before any side effect and migrates through `team config upgrade-models` (see
   `skills/teamsmith/references/migration.md` §5b). `bootstrap` is idempotent and prints the `git worktree add`
   command for each agent (git stays with the PM).

2. **Have the PM dispatch the first task.** If the PM isn't running, follow the
   [handoff](skills/teamsmith-init/SKILL.md#2-handoff) to start it with `team up`. With the default categories,
   the PM starts the example with
   `bash <skill>/scripts/team task T1.1 --title "Document local checks" --category routine --agent dev`.
   Substitute a configured category if different. Use the [first dispatch example](skills/teamsmith/references/workflows.md#b-dispatching-the-first-task):
   cite the approved decision for brief. For OpenSpec, document the real basis, such as the docs-only reason
   in this example. Commit the completed brief, board and
   ownership, prepare a clean worker worktree on the brief's branch, then preview and dispatch.

3. **Verify the work.** After delivery the PM assigns a non-author to review the implementation on an independent
   checkout. The PM checks that evidence before an authorized merge; the same verifier checks the merged commit.

## Compatibility (former name: pi-team)

- The command is still **`team`**; project config is still **`.pi/team/config.sh`**; env vars are still **`TEAM_*`**;
  team docs are still **`docs/team/**`**.
- The `skills/pi-team` **compatibility symlink was removed** (the alias period ended early by the user's call).
  Existing projects that reference the old absolute path must change it to `skills/teamsmith` — see
  [`skills/teamsmith/references/migration.md` §2](skills/teamsmith/references/migration.md).
- An `AGENTS.md` section marked `<!-- pi-team:begin -->` is migrated in place to the new marker by the next
  `team init`/`bootstrap` (idempotent).
- The Pi command `/pi-team-reload` stays registered as an alias of `/teamsmith-reload` (a command name, unrelated
  to the removed path).

## License

MIT — see [LICENSE](LICENSE).
