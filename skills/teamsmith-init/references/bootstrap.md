# Bootstrapping teamsmith in a project

The shortest path for a new project (or a PM taking over a repository for the first time).
**The PM owns the setup, including configuring the pulse.**

> Upgrading a project that was set up earlier (including one still carrying the former name `pi-team`), or rolling a
> bad upgrade back: see [migration.md](../../teamsmith/references/migration.md).

## In one line

```bash
bash <skill>/scripts/team bootstrap --print      # show the planned models or missing inputs; write nothing
bash <skill>/scripts/team bootstrap
```

Or hand the contents of `templates/bootstrap-prompt.md.tmpl` (placeholders substituted) to the PM of the new project:
"read this, then execute it".

## What bootstrap actually does

| Step | Result | Idempotence |
|---|---|---|
| Detect tmux | adopts the `session:window` the PM itself runs in and writes it into the config (no manual fill-in) | recomputed every run |
| Write config | `.pi/team/config.sh` (identity/roster/**task-category model map + independent PM model**/gates/install command/forge/guards/pulse) | if it exists it is kept; only missing entries are filled in |
| Model policy | a fresh project uses the default model saved in Pi user settings for `routine`, `analysis`, `verify`, and PM; `--task-models` replaces the full map and `--pm-model` replaces only the PM model. Without a usable default, supply only the missing inputs. A valid v2 policy is kept on re-entry; a config still carrying the retired worker keys is refused **before** any install/ledger/worktree/pulse step and migrates on the next `team up` (the startup transaction) or through the explicit `team config upgrade-models` transaction | ✔ |
| Required dependencies | checks magic-context (Pi package `@cortexkit/pi-magic-context`) and OpenSpec (CLI resolvable + the spec dir); a missing one prints its exact fix/downgrade command, and does not block the setup | ✔ |
| Docs skeleton | `docs/team/{ROADMAP,BOARD,OWNERSHIP,DECISIONS,PROTOCOL}.md`, `tasks/`, `reports/`, `reviews/`, `threads/`, `inbox/` | skipped when present |
| Team protocol | injects the `<!-- teamsmith:begin --> … end -->` section into `AGENTS.md` (**refreshes** it instead of appending twice) | ✔ |
| `.gitignore` | `.pi/team/state/`, `docs/team/inbox/`, `docs/team/reviews/*.log`, `.worktrees/`, `.pi/skills/`, `.pi/extensions/` | ✔ |
| Project skills and the `/team` extension | installs the running skill entries it carries (`teamsmith`, `teamsmith-worker`, `teamsmith-config`, `teamsmith-init` when present, plus the separately owned `handover`; a partial source installs only what it carries and says so) into the project's `.pi/skills/` and the running CLI's own `extension/team.ts` into `.pi/extensions/team.ts` — link by default, `--copy` for an ephemeral source; one line per entry; because `.pi/skills/` and `.pi/extensions/` are resources Pi asks about, the step also prints one line naming the project-trust prompt the first interactive `pi` run will show and its answers (`pi --approve` for a single run, `/trust` in Pi to save, `team init --no-skills` to skip both); a conflict is announced with its routes and never replaced silently, and an unmarked regular file is never deleted even with `--force` | a rerun `skip`s what is already right, and says the trust line again; this runs even when the config already exists (the upgrade path) |
| Agent worktrees | one long-lived `.worktrees/<agent>` per roster member (branch `agent/<agent>`), installing dependencies when `TEAM_INSTALL_CMD` is set | skipped when present |
| Pulse | `team pulse up`: a `pulse` window in the same session runs the monitor (patrolling every 15 minutes by default) | skipped when already running |
| Checklist | prints "what next" (ROADMAP/OWNERSHIP → first task → dispatch → digest) | — |

## What the PM does afterwards

```bash
openspec init --tools none      # required dependency: create the project's spec root (TEAM_SPEC_DIR)
team pulse status               # pulse window / patrol interval / pending work / PM liveness / capacity
team config set-task-model analysis vendor/strong-model   # change one category's model (future dispatches only)
team task T1.1 --title "…" --agent dev --category routine
team dispatch dev T1.1 docs/team/tasks/T1.1-*.md
team digest                     # pending work: notifications + reports awaiting verification + board
```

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

## Common problems

| Symptom | What to do |
|---|---|
| `container not created` | stale error from before v1.12.0 (the container backend was removed) — `team pulse up` uses the tmux window, no image is built |
| The window is there but nothing patrols | `team pulse logs` to read the panel; `team watch --once` runs a single patrol tick to locate the problem |
| Stop the periodic patrol | `team pulse down` |
