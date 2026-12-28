---
name: teamsmith-init
description: teamsmith-init is the new-project entry point of the teamsmith toolkit — organize multiple agents into a team, set up an agent collaboration protocol, and bootstrap this skill into a new project. It walks the questions to settle with the user first (dependencies, session and roster, gates, VCS mode, install command, and the project's ROADMAP/OWNERSHIP/AGENTS.md red lines), then runs the one command that writes `.pi/team/config.sh` + the `docs/team/` skeleton + the `AGENTS.md` protocol section and starts the pulse, and finally hands day-to-day operation to the `teamsmith` skill. Use when the user wants to bootstrap teamsmith into a new repository, set up a brand-new team, organize multiple agents into a team, or set up an agent collaboration protocol where none exists yet.
license: MIT
metadata:
  version: "0.5.1"
---

# teamsmith-init · bring a new project to "ready to dispatch"

You are the first session in a repository that has no team yet. **Install first**, then settle the questions below with the user, run one command, then hand day-to-day operation to the **`teamsmith`** skill.
## 0. Install the CLI and the project's skills

Before first write check project rules, actual spec root, ongoing changes and unfinished work (stop on conflict or unknown), then choose once: leave init unflagged for OpenSpec, or add `--workflow brief`. Either choice writes a `config.sh` + `config.json` pair (default OpenSpec included): never switch or undo workflow with a CLI that cannot read `config.json`. Only if an incompatible older CLI or mixed tool sources are present, stop and check [migration.md §7](../teamsmith/references/migration.md) before changing anything.
```bash
npm install -g teamsmith     # the `team` CLI (one npm bin entry; it checks bash >= 5 and prints the fix)
team init                    # in this project: config + docs skeleton + the skills and the /team extension
```

`team init` installs the bundled team-guidance skills (`teamsmith`, `teamsmith-worker`, `teamsmith-config`, `teamsmith-init`) into the
project's **`.pi/skills/`** (Pi's project-level search path) and the `/team` extension into **`.pi/extensions/`**; the default is a
symlink to the package, `--copy` copies, `--no-skills` skips both. Workflow is chosen once before first write: omit `--workflow` for OpenSpec, or pass `team init --workflow brief` here (no extra question; existing projects never switch). Because they are project resources Pi asks about, the
**first interactive `pi` run shows a project-trust prompt** — one line names the answers: `pi --approve`, `/trust` in Pi, `team init --no-skills`. Alternatives to npm: `pi install …` at a released tag, `./install.sh` from a checkout. Everything after setup
(dispatch, the pulse, review, merge) belongs to the daily skill; existing-project settings start at the `teamsmith-config` page,
and explicit adoption of updated managed text or installed entries uses the daily skill's `references/migration.md` §1b with §7's pair rule (stay on a pair-reading CLI and sources), not this setup.

## 1. Settle these with the user, in this order

1. **Preconditions.** A git repository with at least one commit, `tmux` in the room, bash ≥ 5 and `flock` for the first config write (`util-linux`). After setup,
   `team doctor` checks magic-context, a JS runtime and (only for the `openspec` workflow) OpenSpec CLI and spec
   root; run the final environment check after setup, not before it. On `brief`, OpenSpec is not a prerequisite.
2. **Identity, a minimal starting roster, and models.** The tmux session name (`TEAM_SESSION` must match the
   session the PM lives in — the pulse and every notification is delivered inside it), the PM window name,
   the roster (`TEAM_AGENTS`) and `TEAM_MODEL_LIMITS` when a provider quota is tight. **Start the roster minimal —
   one `dev` plus one `verify`**; `team add-agent <name> --register` grows the roster and
   `team teardown --agent <name> --register` shrinks it (both audited; a bare `team add-agent <name>` refuses a
   seat the roster does not carry), so the roster follows the board. (A PM-only start is legal too — `team doctor`
   warns only.) The default model saved in Pi user settings is saved separately for the PM and for the initial
   task categories: `routine` for ordinary work, `analysis` for planning or judgment, `verify` for independent review.
   `--task-models` replaces the full map; `--pm-model` replaces only the PM model. Ask only for a model input not
   already provided, and only when the user wants an override or Pi has no usable default for it.
3. **Gates, install command, VCS mode, patrol rhythm.** `TEAM_GATES` is the command that decides pass/fail during
   every verification (it must run from a clean checkout of a task branch); `TEAM_INSTALL_CMD` runs after a worktree
   is created; `TEAM_VCS` is a label for the wording (`local` = no forge, the PM squash-merges locally);
   `TEAM_PULSE_INTERVAL` is the patrol rhythm (default 15 minutes).
4. **Pi version and installed plugins.** Check Pi against the floor `README.md` states (Pi ≥ 0.76.0 — the
   `--session-id` criterion `team doctor`'s `pi` row fails on), then let `team doctor` report the plugins this
   project already has (`已装插件 packages`: the names, and whether each is project- or user-level). That row is
   information only: **teamsmith never asks the user to install a third-party plugin** — the team's own background
   lane ships with the skill (`team-bg`), and the only package worth recommending is a teamsmith requirement such
   as magic-context, which `doctor` already checks. A long task can always fall back to a background tmux window
   plus `team notify` (`references/troubleshooting.md` §17 of the daily skill).
5. **The project's own documents** — the PM writes these, the tool does not: `docs/team/ROADMAP.md` (goal,
   executable exit criteria, non-goals), `docs/team/OWNERSHIP.md` (directory owners; unlisted belongs to the PM) and
   the project-specific red lines in `AGENTS.md` (protocol section is injected automatically). Record known branch
   purpose (development-only vs also releases), restrictions and separately authorized sync scope as project rules;
   no branch name is a purpose default — the daily skill's development-merge rule decides when approval covers a merge.
6. **Then run it.** Show the plan first — it writes nothing:

   ```bash
   bash <teamsmith>/scripts/team bootstrap --print      # plan only; if `init` used brief, do not repeat --workflow here
   bash <teamsmith>/scripts/team bootstrap --agents "dev verify"
   # direct bootstrap alternative: add --workflow brief and --agents "dev verify" to BOTH --print and the real run
   bash <teamsmith>/scripts/team doctor                  # after setup; OpenSpec projects also run `openspec init --tools pi` (or --tools none)
   ```

   A valid model policy is kept on re-entry. A **legacy** config (retired TEAM_AGENT_MODELS / TEAM_DEFAULT_MODEL) is refused before any
   install/ledger/worktree/pulse work and migrates on the next `team up` (the startup transaction derives the
   category pairs from the old keys, prints them, backs the file up and re-enters itself) or through the explicit
   `team config upgrade-models --task-models '<map>' --pm-model '<model>'` transaction; `bootstrap`, `init --force`
   and inference are not migration routes.

   `bootstrap` is idempotent (a rerun fills in what is missing and leaves the rest alone, including the project's
   `.pi/skills/` install — that is the upgrade route for a project set up before this skill version) and it
   **prints** the `git worktree add` command for each agent — git stays with the PM (`--create-worktrees`
   delegates creation).
   The command's own behaviour is in `references/bootstrap.md`; a prompt you can hand to a new project's PM is
   `templates/bootstrap-prompt.md.tmpl`.
7. **The first task.** `team task T1 --title "…" --category routine --agent dev` → fill and commit brief → prepare the named branch and worktree → `team dispatch dev T1 docs/team/tasks/T1-*.md`.
   Both `dev` and `verify` must be registered (`team add-agent verify --register` after authorization if one person). Brief projects use `phase: -` for T1 and a `--deps T1` V1 with `phase: verify` on a non-author (see workflows brief section).

## 2. Handoff

Day-to-day operation lives in the **`teamsmith`** skill: the PM dispatches and accepts evidence while non-implementer
workers execute independent verification and archive; merging, the pulse, updates and troubleshooting are all there —
read `skills/teamsmith/SKILL.md` and follow it. The three
commands that answer "what now?": `team digest` (pending work), `team pulse status` (patrol and PM liveness),
`team doctor` (environment). The handover is three steps, and the middle one is the one people skip:
1. **Bootstrap** — already done in step 6 above (a rerun is idempotent; `--print` shows the plan).
2. **Leave the room — or prove you are the PM.** `team up` starts the PM in this project's tmux session, and the
   PM is a *different* conversation from this one. Exit this session once bootstrap is done (keep it only if this
   session already lives in the PM window).
3. **Start the PM.** `bash <teamsmith>/scripts/team up [--fresh-pm]`. By default `up` continues **the last
   conversation in this directory** (`pi -c`) — *this init conversation* — so the PM wakes up with the init
   history. `--fresh-pm` starts it on a clean conversation instead (the old session file stays as the kickoff
   record); it wins over `TEAM_PM_SESSION_ID` / `TEAM_PM_RESUME_ARGS` for that one launch and is not written into
   the config. `team up --print` shows the decision and the exact command.

   If step 3 prints `检测到同目录 … 还有 … 活着的 … 会话`, a session started here is still running: exit it first,
   or rerun with `--fresh-pm` — two processes continuing one session file would fight over it.
