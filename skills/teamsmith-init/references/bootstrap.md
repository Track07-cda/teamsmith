# Bootstrapping teamsmith in a project

The shortest path for a new project (or a PM taking over a repository for the first time).
**The PM owns the setup, including configuring the pulse.**

> Upgrading a project that was set up earlier (including one still carrying the former name `pi-team`), or rolling a
> bad upgrade back: see [migration.md](../../teamsmith/references/migration.md).

## In one line

Check the [initialization prerequisites](../SKILL.md) first. Choose **one** route before the first write (no extra question): omit `--workflow` for default OpenSpec, or pass `--workflow brief` on the first creation write below (with `--agents "dev verify"` for direct brief bootstrap). Both choices require a CLI that reads `config.json`. If sources differ, stop and see [migration.md §7](../../teamsmith/references/migration.md). If this repo already has project rules, an active spec root, ongoing changes, unfinished tasks/reviews or accepted-undelivered proposals, the PM checks them first and stops on any conflict or unknown rather than converting the project.

```bash
# Default OpenSpec, or after team init --workflow brief (never repeat --workflow):
bash <skill>/scripts/team bootstrap --agents "dev verify" --print
bash <skill>/scripts/team bootstrap --agents "dev verify"
```

Alternatively, create a brief project directly without prior init. Only the real run saves the choice:

```bash
bash <skill>/scripts/team bootstrap --workflow brief --agents "dev verify" --print
bash <skill>/scripts/team bootstrap --workflow brief --agents "dev verify"
```

Or hand the contents of `templates/bootstrap-prompt.md.tmpl` (placeholders substituted) to the PM of the new project:
"read this, then execute it".

## What bootstrap actually does

| Step | Result | Idempotence |
|---|---|---|
| Detect tmux | adopts the `session:window` the PM itself runs in and writes it into the config (no manual fill-in) | recomputed every run |
| Write config | `.pi/team/config.sh` (identity/roster/**task-category model map + independent PM model**/gates/install command/forge/guards/pulse), paired on first creation with `.pi/team/config.json` and its pairing line for **both** default OpenSpec and brief; first pair write needs executable `flock` (`util-linux`) | if it exists it is kept; only missing entries are filled in |
| Model policy | a fresh project uses the default model saved in Pi user settings for `routine`, `analysis`, `verify`, and PM; `--task-models` replaces the full map and `--pm-model` replaces only the PM model. Without a usable default, supply only the missing inputs. A valid v2 policy is kept on re-entry; a config still carrying the retired worker keys is refused **before** any install/ledger/worktree/pulse step and migrates on the next `team up` (the startup transaction) or through the explicit `team config upgrade-models` transaction | ✔ |
| Dependency reminders | New projects save `TEAM_REQUIRE_MAGIC_CONTEXT=0`: Magic Context is recommended, not required. Only a strict check adds a missing-package reminder. OpenSpec requires its CLI and spec directory by default; brief marks both checks inapplicable by default. Bootstrap prints fixes, not installations | ✔ |
| Workflow | `team init` and direct `bootstrap` default to `openspec`, writing `{"workflow":"openspec"}` in `config.json` and `TEAM_REQUIRE_OPENSPEC=1`; `--workflow brief` writes `{"workflow":"brief"}` and `TEAM_REQUIRE_OPENSPEC=0`, accepted only on the first creation write. Under a CLI that reads `config.json`, existing configs, repeats and `--force` are rejected and environment overrides, re-entry or `config set` do not switch it (an incompatible CLI that cannot read `config.json` is unsupported on pairs — see [migration.md §7](../../teamsmith/references/migration.md)) | ✔ |
| Docs skeleton | `docs/team/{ROADMAP,BOARD,OWNERSHIP,DECISIONS,PROTOCOL}.md`, `tasks/`, `reports/`, `reviews/`, `threads/`, `inbox/` | skipped when present |
| Team protocol | injects the `<!-- teamsmith:begin --> … end -->` section into `AGENTS.md` (**refreshes** it instead of appending twice) | ✔ |
| `.gitignore` | `.pi/team/state/`, `docs/team/inbox/`, `docs/team/reviews/*.log`, `.worktrees/`, `.pi/skills/`, `.pi/extensions/` | ✔ |
| Project skills and the `/team` extension | installs the running skill entries it carries (`teamsmith`, `teamsmith-worker`, `teamsmith-config`, `teamsmith-init` when present, plus the separately owned `handover`; a partial source installs only what it carries and says so) into the project's `.pi/skills/` and the running CLI's own `extension/team.ts` into `.pi/extensions/team.ts` — link by default, `--copy` for an ephemeral source; one line per entry; because `.pi/skills/` and `.pi/extensions/` are resources Pi asks about, the step also prints one line naming the project-trust prompt the first interactive `pi` run will show and its answers (`pi --approve` for a single run, `/trust` in Pi to save, `team init --no-skills` to skip both); a conflict is announced with its routes and never replaced silently, and an unmarked regular file is never deleted even with `--force` | a rerun `skip`s what is already right, and says the trust line again; this runs even when the config already exists (the upgrade path) |
| Agent worktrees | by default prints the `git worktree add` commands for the roster; `--create-worktrees` creates missing `.worktrees/<agent>` worktrees and runs `TEAM_INSTALL_CMD` when configured | with `--create-worktrees`, existing worktree directories are not recreated and a configured `TEAM_INSTALL_CMD` still runs |
| Pulse | `team pulse up`: a `pulse` window in the same session runs the monitor (patrolling every 15 minutes by default) | skipped when already running |
| Checklist | prints "what next" (ROADMAP/OWNERSHIP → first task → dispatch → digest) | — |

## What the PM does afterwards

```bash
# Check the saved configuration. OpenSpec only: make the CLI available and create a missing spec root.
# openspec init --tools none    # skip for brief or an existing spec root
team doctor                     # once after setup; without Magic Context continue from project records
team pulse status               # pulse window / patrol interval / pending work / PM liveness / capacity
# Optional authorized model change for future dispatches: team config set-task-model analysis vendor/strong-model
# After PM handoff, follow teamsmith/references/workflows.md §B with two registered people and configured categories.
team task T1 --title "…" --agent dev --category routine
# Fill the workflow basis; commit the brief, BOARD and OWNERSHIP. Prepare a clean worktree on its named branch.
team dispatch dev T1 docs/team/tasks/T1-*.md --print
team dispatch dev T1 docs/team/tasks/T1-*.md
team digest                     # pending work: notifications + reports awaiting verification + board
```

Brief only, after T1 delivery: `team task V1 --title "Verify T1" --agent verify --category verify --deps T1`.
Set `phase: verify` in V1, commit and prepare its branch and worktree. Dispatch V1 to the non-author to review T1.

## The pulse is a window, configured by the PM

> The name: this was the `watchdog` until v1.36.0; its old command names are aliases (`team watchdog …`, `watchdog-status`,
> `install-watchdog`, `uninstall-watchdog`), the `watchdog` window name and the `TEAM_WATCH_*` variables keep
> working as aliases/fallbacks until v2.0.0 — an old project's patrol keeps running untouched, and
> `team pulse status` / `team doctor` name every legacy variable still in effect. The `state/watchdog.*` file
> names stay unchanged during the alias period (two patrols side by side is the one thing that must never happen).

- `team pulse up|down|restart|status|logs` (**there is exactly one backend**: a `pulse` window in the same session).
- **Default (tmux)**: start a `pulse` window in the same session that runs `team monitor` —
  the top half is team status (PM/pending work/capacity/standby), the bottom half is each agent's Pi session activity
  (who is doing what, how long they have been idle, recent events), and it patrols on `TEAM_PULSE_INTERVAL` at the same
  time. `team pulse logs` shows a snapshot of the screen.
- Why only one backend (since v1.12.0 there is no podman/container/systemd form): **fewer dependencies are more
  reliable** — one less runtime, one less layer of socket/permission/image problems, and only one place to look when
  something breaks. The pulse does not need to survive the tmux server: if the server is gone the PM is gone too,
  and rebuilding brings `team up` / `team pulse up` back together.
- What if the pulse itself died: `team pulse status` notices it is not there; `team pulse up` rebuilds the
  window. Nothing restarts it automatically (that is the price of "managing less", paid for with zero extra runtime).
- Changing the patrol period: edit `TEAM_PULSE_INTERVAL` in `.pi/team/config.sh`, then `team pulse restart`.
- Do not introduce a second backend (container/systemd): the little bit of extra survivability costs another runtime,
  permission model and socket, which is not worth it.

## First-creation checks and brief delivery

Before choosing `brief` on an empty Teamsmith config, the PM checks the project's rules, configured/actual spec
root, non-archived changes, unfinished tasks and reviews, and any accepted-but-unmerged proposals. Any conflict or
unknown state stops the choice before writing (completed history alone neither blocks nor chooses). Both creation
routes must leave two registered, available people (`dev` and `verify`, or project equivalents) in the saved and
loaded roster; a one-person direct bootstrap (`--agents` omitted defaults to `dev`) stops before work until another
person is authorized and added with `team add-agent <name> --register`. Brief tasks carry no `specs`/`anchor`/`deltas`;
V1's `phase: verify` header plus single `deps: T1` identifies the verification subject, not `--category verify`.
T1 stays in `review`; V1 is dispatched directly to a non-author of T1's implementation and corrections, reviews T1
from its own worktree against clean independent checkouts of the candidate and then the actual merged commit, and
preserves each round's native review record and log before the next run. After both pass and delivery requirements
are confirmed, the PM writes `reviews/V1.md` as PM acceptance (`判定: **PASS**`) and runs `team close T1` and
`team close V1` separately, reading back both rows and surviving records. A failed merged round keeps both pending.

## Common problems

| Symptom | What to do |
|---|---|
| `container not created` | stale error from before v1.12.0 (the container backend was removed) — `team pulse up` uses the tmux window, no image is built |
| The window is there but nothing patrols | `team pulse logs` to read the panel; `team watch --once` runs a single patrol tick to locate the problem |
| Stop the periodic patrol | `team pulse down` |
