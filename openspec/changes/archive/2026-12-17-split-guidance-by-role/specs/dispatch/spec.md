# dispatch delta

## MODIFIED Requirements

### Requirement: The worker prompt makes suspension on background jobs a third legal turn end and teaches the lane by purpose

The dispatch prompt SHALL present the background lane by its purpose: start a long job with `team_bg_run`,
end the turn, and let the job's completion wake-up bring the result back for harvesting in the woken turn. It
MUST NOT instruct the worker to wait inside the turn (including `sleep`, `team wait` or a blocking harvest) or demand a harvest before the turn ends. It MUST NOT frame the wake-up as a cost, a penalty or a loss.

The prompt SHALL name exactly three legal turn-end states: **delivered** (the acceptance commands ran, the
report is written and the branch is settled), **hard-blocked** (the PM is notified and the report states
`BLOCKED:`), and **suspended on background jobs** — jobs this session started are still running and every
step that does not depend on their results is done. A suspension SHALL require the turn's last line to name
every awaited job id; it is not a delivery and not a blockage, so the worker SHALL NOT write the report's
final verdict and SHALL NOT notify `BLOCKED:` for it. The prompt SHALL tell a resumed or restarted session
that a previous session's wake-ups died with its process, so jobs it left running are checked on disk —
`state/bg.log` and `team bg list` — before their results are awaited or re-run.

The lane block SHALL be injected only where the lane exists: the built-in Pi path or a custom adapter
template carrying `{bg_ext}`, under the same condition that governs it today. The worker Skill and `references/protocol.md` SHALL state the same endings and point to the complete procedure in `references/workflows.md` §E2. Where a surface teaches the lane, it SHALL tell the worker to end the turn and harvest on completion wake-up, not to wait in the turn. The PM prompt's own rule (`templates/pm-prompt.md.tmpl`) SHALL NOT be weakened. The shared AGENTS managed section need not carry this worker procedure.

#### Scenario: The built-in Pi prompt carries the three states and the suspend default

- **GIVEN** a fixture project with every adapter key empty
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** the printed prompt contains the lane block stating the end-the-turn default, the completion
  wake-up as the normal harvest point and no in-turn waiting; it names all three turn-end states and requires a
  suspension's last line to name the awaited job ids; it does not frame the wake-up as a cost

#### Scenario: A template without the lane placeholder gets no lane block

- **GIVEN** `TEAM_AGENT_CMD='myagent run --ask {prompt}'` (no `{bg_ext}`)
- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** the printed prompt carries the three-state contract but no lane block, and with
  `{bg_ext}` present in the template the lane block appears

#### Scenario: One contract across the shipped surfaces

- **WHEN** the built-in worker prompt, worker Skill, `references/protocol.md`, `references/workflows.md` §E2 and `templates/pm-prompt.md.tmpl` are read
- **THEN** each names the same three turn-end states; where the lane is taught, the worker ends the turn and takes the result on completion wake-up, without an inline waiting allowance; the PM template's existing rule is unchanged
- **AND** dropping a state from the worker Skill fails the coverage review; restoring in-turn waiting or harvest-before-ending in the prompt fails the existing background check

#### Scenario: The resume guidance points at the on-disk evidence

- **WHEN** `team dispatch dev T1.1 <brief> --print` runs
- **THEN** the printed prompt's resume guidance names `state/bg.log` and `team bg list` as the way to find
  jobs a previous session left running, and states that the previous session's wake-ups died with its
  process

## ADDED Requirements

### Requirement: Worker guidance follows the active brief, not the seat name or previous task

Built-in dispatch and stopped-seat recovery, and custom commands consuming that briefing, SHALL point to the worker instructions in the invoked source and the present brief's applicable phase or task. A single entry covers all eligible workers without changing Pi launch arguments, routing or identity rules. An absent page does not remove self-contained obligations or cause automatic installation.

#### Scenario: A former implementer takes an independent verification assignment

- **GIVEN** a worker has settled an implementation on one change and is eligible to verify a different change it did not implement
- **WHEN** the worker is dispatched on the new verification brief
- **THEN** the briefing points to the worker entry and the present brief, from which the worker finds verification instructions, and the new assignment uses its own route and session; it does not imply write authority over the candidate
- **AND** when the same seat is instead assigned to verify its own change, normal dispatch still refuses; the existing `--force` warning and audit remain and an override does not make the seat independent

#### Scenario: Stopped-seat recovery does not adopt a new branch or route

- **GIVEN** an unfinished assignment on an old branch and a newer launch source that includes the worker page
- **WHEN** the matching stopped assignment is resumed
- **THEN** the rendered prompt can point to the current worker page, while the recorded branch, worktree, task, full model and session ID stay the same; the branch's instructions and evidence remain unchanged
- **AND** the guidance does not claim a live skipped seat got a new prompt or that a continued conversation forgot old instructions
