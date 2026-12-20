# Proposal

## Why

An npm upgrade updates the contents of existing per-page links but does not add sibling names. In the reported case `pi install …` preceded `/reload`; the current session uses two project pages and two from the Pi user package. Reload alone does not explain the installation.

## What Changes

- If Pi already offers the intended pages from the intended sources, do nothing. No global CLI, second package, project refresh or extra links are required for that route.
- For shared discovery from a stable npm CLI, `team install` creates **one** entry: `~/.agents/skills/teamsmith.bundle` → the invoked package's entire `skills/` directory, including `handover`. No project is required. Keep the shared parent and all old direct entries, including hand-maintained ones.
- A same-path package upgrade exposes changed contents and newly bundled Skills on the next ordinary Pi discovery without another install command. Distinguish eligible files from the page Pi selects for each name. Existing sources, filters and broken links matter.
- Report the single link result, handle conflicts without replacement, and document selective recovery. Separate npm upgrades from optional first adoption in startup advice, remove misleading version-check advice, and describe the legacy script's name-based deletion.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `init-skill`: explicit whole-directory linking, discovery after upgrades, recovery and the existing newer-release notice.

## Impact

One Bash command on the existing CLI, shared Skill installation code, help tables and checks, upgrade and version-check wording, README and migration recipe. No new installer, package hook, index, settings editor, dependency or background process. Keep the transparent wrapper, legacy `install.sh` behavior, project setup, launch paths, extensions and Pi's selection rules. Adding a discovery source can affect later reads across projects even without changing old files. No live installation, settings, project or process changes in development or verification.
