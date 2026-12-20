# Design

## Context

The reported sequence was `pi install …`, then `/reload`; arguments and earlier selections are unknown. Daily and setup currently come from the project, configuration and worker guidance from the Pi user package. This is a working mixed route, not evidence that npm created shared entries. `package.json` exposes `./skills` to Pi, but installing the npm CLI alone does not place that directory on Pi's automatic search path.

## Goals / Non-Goals

1. If the intended pages are already usable from Pi's package or other chosen sources, stop. No `team install`, additional CLI, settings edit or project refresh. Check the intended scope: project visibility need not extend elsewhere.
2. For shared discovery from a stable npm CLI, use `npm install -g teamsmith` only if needed. Check `type -a team` and the resolved executable when installations compete. Run the chosen `team install` once from any directory. Reload Pi and check each selected source. No Git project, `team init`, extension or model setup is needed for linking.

No automatic migration, cleanup, per-name fallback, copy, uninstall, force, alternate target, registry, process restart or settings management. No changes to project setup, trust, dependencies or role-specific startup pointers. Temporary caches can look like durable packages; do not recommend linking from `npx` or guess permanence from path strings.

## Decisions

### One visible directory entry, including independent Skills

The chosen layout is `~/.agents/skills/teamsmith.bundle` → `<A>/skills`. This is a visibility choice, not a filter: it includes `handover` and future valid Skills, with no separate registration or runtime list. The child name is visible, has no leading dot, and differs from every current direct Skill path. It is a container, not another Skill; do not add `SKILL.md` at the container root. A per-name layout would require another install for new names. Replacing `~/.agents/skills` would displace unrelated resources; using `teamsmith` would break old `teamsmith/scripts/team` callers. Do neither. A non-recursive reader may still need its existing direct paths; this command does not create or repair them.

### One source and one write

- Leave `bin/team.mjs` transparent. Handle `install)` after help and before `team_load_config` in `scripts/team`, with no command-specific arguments. Preserve the incoming Bash script pathname before `cd -P`. The npm wrapper already resolves the bin link and passes `<A>/skills/teamsmith/scripts/team`. Strip that suffix lexically **before** resolving A; walking physically from a daily directory redirected into complete B would select B. Resolve prefix and package-root aliases normally. Compare A's expected paths with the physical CLI, daily directory, tree and declared pages; never recover A from B, `TEAM_SKILL_DIR`, cwd, npm or Pi.
- Reuse `cmd-init.sh`'s package check, `team_skill_inventory` and page-name checks against A before creating parents. The existing declaration includes `handover`; do not split it or turn it into a filter. Refuse an incomplete or misdirected declared set even when a matching bundle link exists. A valid additional page needs no list change. After an upgrade the link is live, not monitored: missing pages can disappear before the next explicit check. Do not silently borrow alternatives to repair the installation.
- Inspect **only the bundle destination** for occupancy. A link resolving to A's tree, even relative, is a skip. Report other occupants including dangling links before writing. Old direct names are neither conflicts nor proof of installation. Reuse the existing single-link writer with exact-destination creation for this route. The basenames `skills` and `teamsmith.bundle` differ, so linking into the parent would create the wrong name. Use `ln -sT -- "$src" "$dest"` without replacement (`-T` already used in `cmd-project.sh`); propagate failure, never retry with nesting semantics. Do not change project options, copy rules or the legacy script.
- One link replaces the former batch. There is no second creation, pending subset or per-page rollback. Parent creation can leave empty directories; a failure before linking must not claim an addition. If output is lost after creation, inspect the destination and retry for availability, not to infer ownership. A retry can skip a link another process created.
- Register the start-group command in `scripts/strings/commands.tsv` using `skills`, `writes-skills`, `none`, `idempotent`. Make `face.skills` neutral in both help tables; name the whole-directory target and independent Skills on the command page. Preserve `.pi/skills` on project help. Include the private shared path in the existing help effect comparison and check project invariance separately. No new vocabulary or command registry.

### Discovery is not a promise to win a name

For Pi 1.10.0 ordinary discovery, `dist/core/package-manager.js` scans user `~/.agents/skills` recursively, follows working directory links and skips failed link stats, dot names and `node_modules`. An unignored `SKILL.md` stops descent at that directory. `.gitignore`, `.ignore`, `.fdignore`, path overrides and disabled Skills can suppress resources; project discovery also depends on trust. A filter written for the old direct path need not cover the nested path. Do not change filters to force a result.

Enabled distinct files normally compete in this order: project explicit, project automatic, user explicit, user automatic, package. Pi checks the user Pi Skills directory before the shared agents directory. Within one automatic directory Pi takes entries in traversal order, not by version or a rule preferring direct links. An earlier old page or handwritten `handover` can still win; conversely the new path can change the winner without editing the old file. A second path to the same actual file is deduplicated, not a second independent candidate. A dangling old direct link supplies nothing and does not prevent a valid nested page being discovered. If the bundle link itself breaks, all of its contributions vanish; other sources can mask that loss. Inspect the actual file and origin per name, not just names, link count or launch arguments. Do not promise this ordering across Pi versions or with explicit overrides.

## Risks / Trade-offs

- **Shared adoption changes later reads.** Subsequent same-path updates can expose new independent Skills across projects. Existing links follow changed bytes; copies do not. A package switch to a different prefix does not move this link. Name removals do not remove old direct entries. Do not auto-prune, switch prefixes or imply that a selected page proves a complete package.
- **Older advice can replace user links.** In `cmd-watch.sh` separate the npm upgrade from optional **first** adoption, never chain `install.sh` or advise rerunning for new names. In `cmd-update.sh` remove the non-Git copy inference and installer advice from `team version --check`, retaining path, disk and session reporting. Keep old clients' already-issued advice distinct in `references/migration.md` §6. Do not blindly run it or assume an older target has the new command. Preserve all project migration steps.

## Migration Plan

Record the chosen CLI, source, consumers and existing entries before authorized adoption. Existing users who only have individual links can opt into the single bundle link without moving them. For a conflict at the bundle name, identify the occupant and, only if separately authorized, preserve it outside discovery first. Upgrade the package at the same path separately. Reload Pi to rescan; no second installation for new names. Check the resolved tree, then Pi selections. If required pages are missing, restore a complete package through an authorized package operation; re-linking cannot recreate them.

Undo only a creation confirmed by this invocation and still identifiable as the same link to the recorded source. Check `readlink` and the actual target, then `unlink "$HOME/.agents/skills/teamsmith.bundle"` only in that case. Preserve skipped, changed and unproven entries, including another terminal's same-source link. A baseline difference is not proof. Restore moved originals to vacant names only; `rmdir` only confirmed new empty parents. Reload and compare actual selections with the baseline plus external changes. Do not run the legacy script alongside recovery: its uninstall can delete same-name foreign links, real directories and the historical `pi-team` alias. Removing the link cannot revert package bytes or Pi declarations.
