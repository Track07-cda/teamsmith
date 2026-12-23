---
name: teamsmith-config
description: teamsmith-config guides settings changes in an existing project — read the current values, preview the change, apply it only with authorization, and read back the result. Use for project configuration, task-category model mappings, the PM model and the settings console; not for starting a team, reinstalling or upgrading the tool, or changing assignments automatically.
license: MITNC-1.0
metadata:
  version: "0.5.1"
---

# teamsmith-config · settings in an existing project

Use this page for an already established teamsmith project. First setup belongs to the init skill, which hands
day-to-day operation to the PM daily page; this page neither creates a team nor upgrades the tool.

## Read, preview, authorize, read back

Choose one executable for the whole operation: the path you resolve becomes the writer, so use that same
executable for reading, previewing, writing and reading back.

1. **Confirm the CLI that will write.** Run `command -v team` (or the absolute path of the CLI you intend) and
   record that path. `/team` may prefer the project-installed CLI even after a global package update, and viewing
   or listing settings there or in the console does not make that entry the writer: all writes go through the
   owning CLI commands below, invoked with the same chosen executable. `team paths` does not print the skill
   directory, and identical version strings from a global wrapper and a project copy do not distinguish them:
   identify the chosen executable and its source from the resolved path and the project's installation record,
   not by version alone. An unchanged old copy has no new cross-links; a shared link can read new target bytes
   without gaining missing sibling entries. From this step onward invoke the same chosen executable for every
   command below.
2. **Read the current state with that executable.** `<chosen-team> config list [--json]` and
   `<chosen-team> config log [N]` are read-only and show the current values plus the current fingerprint. Run
   from the project's main checkout so the project identity and config file are unambiguous. Record the old
   value, the mapping or model you intend to change, and the current fingerprint before previewing. The sole key
   and command reference is [`../teamsmith/references/config.md`](../teamsmith/references/config.md); old
   references keep working (its §5 documents the console's display and read-only records).
3. **Preview with the same executable and compare against the old value.** Use the owning command's dry run:
   `config set <KEY> <VALUE> --dry-run`, `config set-task-model <category> <model> --dry-run`, or
   `config upgrade-models --task-models '<map>' --pm-model '<model>' --dry-run`. A dry run writes nothing to
   `.pi/team/config.sh` or `state/config.log`. For `set-task-model`, the preview prints the proposed value, not
   a diff or fingerprint: compare the proposed value with the old value you recorded from `config list` and keep
   the fingerprint from `list` as the baseline; check the validation and proposed output it does print.
4. **Apply only after explicit authorization.** A write needs the user's authorization for that change. `--yes`
   expresses authorization already given; it does not grant it. Apply the same command without `--dry-run`
   through the same executable: `config set ... --yes` and `config set-task-model <category> <model> --yes`; for
   `config upgrade-models`, the write form requires `--yes` explicitly (`config upgrade-models ... --yes`) —
   without it the command does not write. Every edit goes through the owning command — never edit
   `.pi/team/config.sh` directly, and do not use the init or bootstrap commands as settings routes.
5. **Read back and report the audit with the same executable.** Run `<chosen-team> config list` (and `config log`)
   again, verify the named key or mapping has the new value, compare it with the old value recorded in step 2, and
   confirm exactly the expected audit line was appended. State the readback and the audit line; a saved audit
   record is project-local evidence, not user delivery.

## Model-policy changes

The project maps task categories to models (`TEAM_TASK_MODELS`) and keeps one independent PM model
(`TEAM_PM_MODEL`); a seat is a roster name, not a model identity. Change one mapping with
`team config set-task-model <category> <model>` through that same chosen executable (preview with `--dry-run`). A
change affects new assignments only:
new tasks select the category's new model, while an ordinary same-task recovery keeps the recorded model and session
ID. Preview a new-task dispatch and a recovery with `team dispatch ... --print` if you need to show that boundary.

A PM model change applies to a fresh PM launch (`team up --fresh-pm`), never by continuing the old conversation; a
running task's model changes only with an explicit `--fresh` launch. A retired model-config shape migrates through
the startup transaction or the explicit `team config upgrade-models` transaction — never through `team init
--force`, `bootstrap` or inference. The full key list, danger list, fingerprint/CAS rules, console entries and
environment overrides live in [`../teamsmith/references/config.md`](../teamsmith/references/config.md).

## Not this page

- New project questionnaire and first setup: the init skill.
- Tool reinstall, package upgrade, AGENTS managed-text refresh or adopting a changed skill source: the existing
  migration guide ([`../teamsmith/references/migration.md`](../teamsmith/references/migration.md) §1b and §6) —
  existing projects are not adopted automatically, and an explicit refresh is a separate authorized operation.
- Changing a task's recorded assignment, branch, worktree or session: not a settings action; existing assignments
  keep their identity until an authorized route says otherwise.
