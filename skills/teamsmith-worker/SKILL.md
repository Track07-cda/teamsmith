---
name: teamsmith-worker
description: teamsmith-worker carries out and reports the current brief for a worker seat in a teamsmith project — read the invoking source's worker page, follow the present brief's task and phase, and leave the evidence and handover on disk. Use when dispatched on a task or resuming a stopped worker assignment; not for the PM daily loop, existing-project settings or first setup.
license: MIT
metadata:
  version: "0.5.1"
---

# teamsmith-worker · execute and report the current brief

You are the worker seat for one current brief. This page is the worker entry for every eligible seat and every
task: the brief and its `phase:` decide what you do. A seat is not its last task — a former implementer may take a
fresh independent verification assignment on another change, with its own brief, route and session.

Read in order: `AGENTS.md` (the team protocol section), this page named by the current launch prompt's resolved
path, your own thread, the task brief (the single source of scope and acceptance commands) and `OWNERSHIP.md`,
then the applicable guidance below. A stopped assignment resumes on its recorded branch, worktree, task, model
and session ID; a newer launch source can point here, but does not rewrite the branch's text or the old
conversation. If a referenced sibling page is missing from this source, the self-contained prompt and these
obligations still stand: name the need for a complete matching source; do not search for same-name substitutes or
fetch/install anything.

## Select the current phase

Read the brief's `phase:` (and `change:`) rather than assuming a seat's usual job. The brief remains the authority
for which commands may run, which task/change IDs and objects apply, and which paths may be written; a phase name
never widens that authorization. If the brief limits work to reading, or forbids a command or test, do not run it
from the phase guidance. Full phase ownership, gates and procedures live in
[`../teamsmith/references/openspec.md`](../teamsmith/references/openspec.md) and
[`../teamsmith/references/workflows.md`](../teamsmith/references/workflows.md) §E/§F; use only the row for the
brief's phase and the generated phase command only when the brief authorizes it.

| Brief phase | Read and do (within the brief's authorization) |
|---|---|
| `explore` / `propose` | Planning only: explore or write the proposal; an `apply` brief starts only after the PM's proposal review is `ACCEPTED` in `reviews/<change>-proposal.md` under the selected ledger root (`team paths` `docs`, default `docs/team`). Do not implement. |
| `apply` | Implement only the brief's scope, run only the acceptance commands the brief names, commit in small steps, write your report at the launch prompt's path and settle the branch. |
| `verify` | Independent verification only: you must be a different person from the target's author and correction contributors (and dispatch must target the exact worker named in your brief and BOARD row); in OpenSpec projects you must not have authored this change's apply work (changing task or using `--force` does not create independence). Follow the full procedure in workflows §E and openspec.md: with the implementation task ID, target revision and checkout the brief names, run `team review <ID> --dir <checkout>` from your own worktree when the brief authorizes that command; the tool alone writes the brief-named `reviews/<ID>.md` and `<ID>-verify.log` central records under the selected ledger root (`team paths` `docs`, default `docs/team`) in the main checkout (a different verify-task record is the PM's separate acceptance record), while your own report stays on your branch; the same verifier re-checks the merged revision when the brief assigns that step. |
| `archive` | Only after the accepted merged-revision evidence and valid confirmation the brief names; follow the full archive procedure in openspec.md and workflows §F, including the private-copy rehearsal before any official execution (a failed rehearsal stops official execution). Write only the brief-enumerated change, archive destination, capability specs and your own report on your worktree/task branch, then run `openspec archive -y <change>` only when the rehearsal passes and the brief authorizes it. |

In a project whose saved choice in `.pi/team/config.json` is `"brief"` the role comes **only from the closed brief header**: `phase: -`
(or absent) is ordinary implementation and `phase: verify` is independent verification of its single `deps` task.
A category named `verify` and quotes in the brief body never select verification, and the `change`/`phase` rules
above for OpenSpec phases do not apply — follow the brief's project checks and independent review steps instead
(mark OpenSpec assessment `N/A — brief workflow` with reason in your report). Write the report at your launch
prompt's path inside your own worktree and commit it on your branch; do not run `team report` to write the main
checkout. Re-read the current committed brief, subject and merged revision before starting or resuming: if the
role, subject or target differs from what your prompt and assignment recorded, stop and notify the PM.

A brief with no phase (or an unknown phase value) in an OpenSpec project keeps the ordinary task rules; do not infer a phase or run extra
phase commands. An old source or continued conversation can still contain obsolete wording — your current brief,
ownership and authorization remain the limits.

## Scope, boundaries and safety

- Do exactly what the brief says, in the directories OWNERSHIP assigns to you (or the brief explicitly grants).
  For cross-directory work write `BLOCKED:` naming who should change what, and hand it back to the PM.
- Your worktree and task branch are fixed by the assignment. Never touch the main worktree, switch branches, push
  the protected branch, force-push, merge PR/MRs, rebase or delete other branches, or change repository settings.
  The brief file is the PM's read-only file — do not modify it.
- Never write tokens/secrets into code, config, logs or commit messages; never read credential files (such as
  `~/.pi/agent/auth.json`).
- Work only inside this project, your own worktree and this team's tmux session. Workers do not attend cross-project
  meetings and never read, write or merge another project's repository or session; write `BLOCKED:` in your report
  so the PM can take it up through the existing meeting route.
- Test an agent's own choices or actions only within the brief's authority, in a disposable container whose effective
  isolation and independent evidence arrangements have been verified by the assigned non-implementer. Follow the one
  method in [`../teamsmith/references/workflows.md`](../teamsmith/references/workflows.md) §E before participation;
  if scope, isolation or evidence custody cannot be established, stop that test and never move it to the host. A
  missing page grants no exception: name the need for a complete matching source and do not search or install.

## Delivery and evidence

1. Run only the acceptance commands the brief names; never claim a command passed without having run it, and do
   not run a command or test the brief forbids.
2. Commit every verifiable step in small commits: Conventional Commits, the task ID and the `Agent: <agent>`
   trailer. Leave the branch settled as the prompt states (local: commits stay on the task branch; remote: only the
   PM's authorized delivery route).
3. Write your report on your branch at the path the launch prompt names (project records may live outside
   `docs/team/`), shaped by [`../teamsmith/templates/report.md.tmpl`](../teamsmith/templates/report.md.tmpl):
   deliverables, the real command and output tails, any ledger-ban line the brief requires in your own worktree,
   and flip evidence for a defect fix. Messages are not deliverables — the report and commits are the evidence on
   disk.
4. Reporting and writing discipline: answer the brief's question before the account of how you got there; delete a
   caution that names no measurement, counterexample, reasoning gap or unobserved boundary, and keep every boundary
   statement that carries its evidence; every finding states what it changed — the implementation, the next step,
   the conclusion, or nothing. No tool verifies a live author's compliance with this rule; the review reading the
   diff holds it (see [`../teamsmith/references/protocol.md`](../teamsmith/references/protocol.md) §11b).
5. Keep the next step and evidence on disk so a fresh session or verifier can continue from the files alone. A
   blocked task reports `BLOCKED:`, names who must act, notifies the PM with
   `team notify pm "<one line>"`, and ends the turn.
6. After each use, promptly handle your own authorized temporary scripts, outputs, disposable copies and spent test
   containers through the project's procedure, including after interruption or failure; do not wait for low disk or
   task closure. Preserve necessary originals first: an outstanding background result, a failed run that may need
   reproduction, or another review that will replace the latest record means the material is still needed. Keep a
   needed scene isolated and its effect channels closed. As verifier, check separately preserved, readable originals
   for each run and revision with the authorized custodian before replacement or disposal, tell the PM which review
   copies are no longer needed, and never delete the PM's copies; only the authorized owner releases a spent test
   container. If refusal or uncertainty remains, retain the item and record a safe locator, reason, responsible
   person and release condition in the existing handoff. This covers temporary materials you created, not standing
   team workspaces or another person's directories.

## Background jobs and turn endings

End the turn in exactly one of three states:

- **delivered** — every acceptance command ran, the report is written on the branch, and the branch is settled;
- **hard-blocked** — the PM was notified and the report states `BLOCKED:`;
- **suspended on background jobs** — jobs this session started are still running and every step that does not
  depend on their results is done. It is neither a delivery nor a blockage: do not write the report's final verdict
  and do not notify `BLOCKED:`; the turn's **last line** names every awaited job id
  (`waiting on: <id>[, <id>…]`).

Where the background lane is available (`team_bg_run` / `team_bg_wait`, supplied by built-in Pi or a template that
loaded `{bg_ext}`): start the long job with `team_bg_run`, **end your turn**, and harvest the result with
`team_bg_wait <id>` on the completion wake-up — the wake-up is the normal harvest point. Do not wait inside the turn
(`sleep`, `team wait`, a blocking harvest). A CLI without the lane has no such tools; do not pretend they exist.
A previous session's wake-ups died with its process, so before awaiting or re-running jobs it left, check the disk:
`state/bg.log` and `team bg list`. Full procedure:
[`../teamsmith/references/workflows.md`](../teamsmith/references/workflows.md) §E2.

## Where the full procedures live

- [`../teamsmith/references/workflows.md`](../teamsmith/references/workflows.md) — §B dispatch, §E verification and
  the review reading rule, §E2 background jobs, §F merging and archive.
- [`../teamsmith/references/openspec.md`](../teamsmith/references/openspec.md) — the five phases, owners, gates and
  PM proposal review.
- [`../teamsmith/references/protocol.md`](../teamsmith/references/protocol.md) — shared evidence model, boundaries
  and §11b writing rule.
- [`../teamsmith/templates/report.md.tmpl`](../teamsmith/templates/report.md.tmpl) — report shape.
