# Runbook

Every section is a command sequence you can copy as is. By default `team` means `bash <skill>/scripts/team` (once it
is on PATH or symlinked, just `team`).

---

## 0. The OpenSpec pipeline: five phases, five gates

> Sections §0, §E and §F describe the OpenSpec workflow. For projects created with `--workflow brief` (saved choice `brief`), use **Brief workflow (saved choice brief)** below instead of five phases and archive.

What the tool **must hold** is written as OpenSpec requirements; a task brief is one work slice that satisfies some
of them (reasoning and guidance stay in `references/`). A change runs as **five phases, one brief and one owner
each** — the reasoning, owners and gates are in [openspec.md](openspec.md):

| # | Phase | Owner | Gate before the next phase |
|---|---|---|---|
| 1 | `opsx-explore` | an explorer worker (never the eventual implementer) | the PM accepts the approach, records it in `DECISIONS.md`, writes the propose brief |
| 2 | `opsx-propose` | the explorer, same agent (planning only — no code) | the PM's **proposal review is ACCEPTED** in `reviews/<change>-proposal.md`: `openspec validate --all --strict` green + the ten-point checklist |
| 3 | `opsx-apply` | a dev worker | independent verification is dispatched to a different agent |
| 4 | `opsx-verify` | an **independent** verify agent | after the PM merges, the same verifier resumes on the pinned merged SHA and runs the applicable gates + OpenSpec assessment; the PM accepts passing evidence before `done` |
| 5 | `opsx-archive` | a non-implementer worker (possibly that verifier) | the PM dispatches archive only after accepted merged-revision evidence, zero unresolved CRITICAL findings, reconciled sibling/checklist evidence, and the user's confirmation; the PM may act as proxy only for a small, reversible change already covered by the approved approach and records the confirmer and reason |

```bash
openspec list --specs                    # capabilities and their requirement counts
openspec validate --all --strict         # structural gate — the first step of TEAM_GATES
openspec archive -y <name>               # merges the deltas into openspec/specs/ and moves the change to changes/archive/
```

The phase commands are generated per project: `openspec init --tools pi` writes `.pi/prompts/opsx-*.md`, and
`openspec update` refreshes them (`openspec init --tools none` creates only the spec root). The two hard rules:
**no `apply` brief before the PM's proposal review is ACCEPTED**, and **no archive before independent verification
plus the user's confirmation**. A change that needs more than one work block stays open across several briefs,
verified one by one, archived only after the last one landed.

## A. Assembling a team in a new project

New-project setup lives in the **`teamsmith-init`** skill: it carries the ordered question checklist (dependencies,
session/roster, gates, VCS mode, install command, the project's ROADMAP/OWNERSHIP/AGENTS.md red lines),
first-run model options, and the `team bootstrap` command (uses the default model saved in Pi user settings unless
inputs are supplied explicitly; a legacy config is refused and migrates on the next `team up` (the startup
transaction) or through the explicit `team config upgrade-models`) and
the handoff back here. Read `skills/teamsmith-init/SKILL.md` before running anything; the command's own behaviour is in
[../../teamsmith-init/references/bootstrap.md](../../teamsmith-init/references/bootstrap.md).

## B. Dispatching the first task

After [setup and PM handoff](../../teamsmith-init/SKILL.md#2-handoff), the PM checks that `dev` and a
non-author verifier are registered. This local example assumes an approved docs-only task, the default layout
and category `routine`. Use the project's configured names. No remote issue is needed.

```bash
team task T1.1 --title "Document local checks" --category routine --agent dev
brief=docs/team/tasks/T1.1-document-local-checks.md
$EDITOR "$brief"
```

Fill scope, ownership, boundaries and acceptance commands. In **brief**, cite the approved decision and keep
`change: -`, `phase: -` without spec fields. In **OpenSpec**, name the change and phase for new requirements
(start with exploration, not implementation), or cite an existing requirement in `specs:` for unchanged behavior.
With no specs yet, this documentation-only example can keep `change: -` and add
`anchor: none (infra) — document existing check commands only` in the header. Never use that exception for product work.

Commit the brief, BOARD, OWNERSHIP and its supporting records. From that approved commit, use the exact
`branch:` printed by `team task`. For a new branch and absent worker worktree, the defaults above give:

```bash
git worktree add -b task/T1.1-document-local-checks .worktrees/dev HEAD
git -C .worktrees/dev status --short --branch
git -C .worktrees/dev rev-parse HEAD
```

For an existing worktree, prepare it on the named branch instead. Check the branch, start commit and clean
status before previewing. Only the second command launches the worker:

```bash
team dispatch dev T1.1 "$brief" --print
team dispatch dev T1.1 "$brief"
```

Dispatch does this: guards (memory, model concurrency, **session size vs the model window**) → resolves the launch
identity (a **new** task takes the brief's `category:` model from `TEAM_TASK_MODELS`, or `--model` as a one-launch
override, and gets a fresh SID; a complete same-task recovery keeps the recorded model/SID/category even after the
category leaves the map; a live process is not duplicated) → builds the prompt (scope, red lines, delivery
process, the worker page resolved beside the running daily skill, and the brief's phase when declared) → starts
an interactive pi in `<session>:dev` using the launch's resolved `--session-id` (`-e` loading the notify
extension, `--skill` loading this skill) → **waits for launch proof**: the pane harness writes a per-attempt nonce right before it execs the agent, and only
that proof is reported as success (the line says the launch was verified). The complete assignment is published
atomically only after the proof; previews and refusals never write one. No proof → the window is killed, the old
record stays, and the command reports a clear failure ("the dispatch was sent but the launch could not be
confirmed") with what to check. A dispatch never claims success for a command that never ran.

Recovery and new tasks: a complete same-task recovery (same task, brief, category, branch and worktree) keeps the
recorded model and session ID; a new task picks a fresh identity for that task even on the same agent seat (an
in-flight live process is not reused), and a changed model requires `--fresh` (thinking suffix included). `--fresh`
starts a new session for the current task (keeping the recorded model/category unless an explicit model change is
authorized). Use `--fresh` when switching model family/provider or when the session is wedged (the `Context full` /
connection-error loop — troubleshooting §4a).

**One agent, one unfinished task.** Before launching, dispatch also reads what that agent is already carrying: the
recorded task (`state/<agent>.env`), its board row and the worktree's checked-out branch. If another task is still
unfinished — no non-`FAIL` review record, its branch tip is not in the protected branch, the board is not
`done`/`closed`/`dropped` — the dispatch is **refused**. The refusal names that task, its board status, the branch
the worktree sits on now, why the task still counts as unfinished, and the two ways out: finish it
(`team resume --agent <a>`, then verify/merge) or take the window over on purpose with
`team dispatch <a> <ID> <taskfile> --force`. `--force` prints the override in the dispatch output and appends a line
to `state/watchdog.log`, so a takeover is never silent; it covers only this refusal — a worktree parked on another
task's branch is still refused by the branch-identity guard (troubleshooting §4e).

Nothing changes on the paths that are not stacking: re-dispatching the agent's **own** task is the resume/recovery
path and is never refused, a task that is already reviewed, merged or decided by the board behaves exactly as before,
and when the state cannot be determined (no `state/<agent>.env`, an empty `task=`, no worktree, an unreadable
branch) the dispatch proceeds and prints one line naming the missing signal instead of guessing. One id that matches
**more than one** brief (`docs/team/tasks/<ID>-*.md`, e.g. after the title changed) is refused with both paths
listed: the glob order is not a decision procedure, so rename or drop the stale brief (or give it its own id) first.

Before resuming, dispatch compares the session's size with the selected model's window (estimate = session JSONL
bytes ÷ 4, crude on purpose; the window comes from `TEAM_MODEL_WINDOWS`, otherwise from Pi's model directory,
otherwise a conservative `TEAM_SESSION_WARN_TOKENS`) and **refuses** when the history does not fit. Two ways out:
`--fresh` (recommended) or `--allow-overflow` (you accept the risk; the refusal becomes a loud warning).
`team roster` and `team ps` show the same numbers next to the model (`used/window`, `?` when the window cannot be
resolved), so the mismatch is visible before dispatching; `--print` is guarded the same way.

## C. Watching / asking / steering

```bash
tmux attach -t myproj            # watch directly (Ctrl-b d to leave)
bash <skill>/scripts/team say dev "hands off packages/api for now, that is api's directory"   # one-line message (for multi-line, write a file for the agent to read)
bash <skill>/scripts/team thread dev "add an RLS test to T1.1 acceptance" --from pm --re T1.1
```

**Be specific when asking**: name the failing command, expected vs. actual, and require a reproduction before the fix.

## D. The PM loop (every 10~30 minutes)

```bash
bash <skill>/scripts/team digest          # current PM actions, original messages, counts and capacity
bash <skill>/scripts/team inbox           # read-only; handle each inbox as below
bash <skill>/scripts/team roster          # who is running, branch, dirty files, ahead of the protected branch, unpushed commits
bash <skill>/scripts/team ps              # capacity (RAM/swap/how many more fit) + model concurrency + PM/pulse liveness
bash <skill>/scripts/team up              # manual rescue: build the tmux stage + start the PM (agents untouched)
```

Read `team inbox` without acknowledging. Follow `see=` to the original. For merged notices, read-only
`team inbox <agent> --detail` locates the log and checks counts, not message text. Read the matching entries in
`$TEAM_STATE_DIR/notify.log` or `notify.log.1`. If originals are missing, leave that inbox unread. Only after
handling all its unread messages run `team inbox <agent> --ack` separately for that inbox (`pm` for yours).
Check the output for later arrivals, read their originals and handle them too.

`digest` §[4] measures the push state **against `@{upstream}`** (`git rev-list --count @{upstream}..HEAD`), never
against the protected branch: a branch that was pushed and then squash-merged stays "1 ahead of main" forever, and
treating that as "unpushed" sent the PM after a task that was already finished. `roster` therefore prints two
different columns — `ahead` (vs the protected branch) and `unpushed` (vs `@{upstream}`, where `-` means there is no
upstream at all, so the push state **cannot be judged**). §[4] only asks for a push when there really are unpushed
commits, says `no upstream (cannot judge unpushed)` when there is none, and keeps "ahead of main" as its own label.

A **squash-merged** branch is recognised instead of being reported as pending wrap-up: when the branch tip's tree
equals the tree of one of the last `TEAM_SQUASH_LOOKBACK` commits on the protected branch, `roster`/`digest` say
"already merged (squash, same content)" and stop suggesting a push. It is a documented heuristic (one tree
comparison); a squash older than that window, or one that changed something else as well, falls back to the honest
`ahead N` — the safe direction.

§[3] separates work the PM can act on from its source records and drafts. A committed report does not by itself
prove that a revised task was handed back. A clean independent result names the exact revision the verifier checked.
The digest still lists an unresolved action after an ordinary notice attempt. The report and board counts are
separate and remain available for status and non-running PM recovery.

Notifications are the first prompt, but files decide the state. **Before repeating an unchanged waiting report**,
reconcile `team digest`, BOARD, the task-branch report and the task worktree's `git log`/`status`. Read the report
from the branch without switching: `git show <task-branch>:docs/team/reports/<ID>-<agent>.md`; an uncommitted
report is a draft, not delivery. An old tip, no new notice or a merged inbox line does not by itself prove that
work is unfinished.

A committed final report enters the existing acceptance route: prepare the independent checkout and hand it to the
assigned non-implementer verifier; the PM reviews evidence and does not rerun that verifier's acceptance tests. A
live job without a committed final report stays on the existing wait/harvest route and is not declared delivered.
Do not poll seat screens. This reconciliation happens on the ordinary notification/patrol loop; it adds no timer,
notification channel or PM verification lane. After a long absence (end of day, machine reboot): **run `team up`
first**.

## E. Delegated verification (the verifier executes; the PM accepts)

```bash
git -C <root> worktree add --detach /tmp/review-T1.1 task/T1.1-*   # the PM prepares an independent checkout
# From the assigned verifier's own worktree, not the PM window:
bash <skill>/scripts/team review T1.1 --dir /tmp/review-T1.1      # verifier runs gates; tool writes the named record/log
bash <skill>/scripts/team review T1.1 --dir /tmp/review-T1.1 --no-gates   # manual review only; not gate evidence
```

The verify brief names the implementation task ID, target revision and exactly `docs/team/reviews/<ID>.md` plus
`<ID>-verify.log` as the tool-written main-checkout exception. The generated record identifies the actual verifier,
checkout and reviewed SHA; it does not attribute execution to the PM or the implementer. The verifier's report stays on
its own task branch. The exception excludes manual main edits, other records, code/spec writes, merges and pushes.
Independence is judged by change authorship: no agent verifies its own apply work; changing tasks or using
`--force` does not establish independence. When the verify assignment ID differs from the implementation ID, the PM
writes `docs/team/reviews/<verify-task>.md` as a separate **PM acceptance** record linking that implementation-ID
execution record, the verifier report and the verified merged SHA; it is not execution evidence.

Artefact `docs/team/reviews/T1.1.md`: actual executor, HEAD, diffstat, commit list, file list, tail of the gate output
and verdict checklist. When the gates fail the command returns non-zero — do not ignore it. A shell PASS is not a
completed OpenSpec assessment: the verifier's report uses CRITICAL/WARNING/SUGGESTION/Final assessment and records
unverified checks and reasons.

**The PM also has to read the evidence and diff**: gates only prove "the existing tests did not fail", not "the
implementation matches the brief". This acceptance review does not make the PM the gate executor.

### Autonomous agent acceptance: isolate before action, judge independently afterwards

Choose evidence for the question, not for the convenience of the runner. Ordinary installation and deterministic
regression keep their existing checks and acquire no container prerequisite; known inputs, outputs and file changes
belong in programs, and §E3 keeps performance readings and their host/container distinction separate. Controlled
responses can prove a product path or multi-process exchange, not a model's own choice, including when one run mixes
both kinds of question. An existing test container or performance fallback neither authorizes autonomous execution
nor proves its isolation. User experience needs the actual visible interaction rather than a log or model score;
subjective choices and material business risks remain the user's decisions.

Only a separately authorized test of an agent's own choices and actions uses the following method. It adds no
approval engine, score or tool state and changes no existing verdict, required check or authority.

1. **Agree the question and limits before delegation.** Name the falsifiable goal, revision, participants, allowed
   data and read/write effects, external services, attempt limit, stop conditions, evidence location and custodian.
   Distinguish product function, multi-process collaboration, model judgment and user experience so each claim has
   its own evidence. Programs may enforce deterministic limits and stop conditions; they must not infer intent from
   keywords or a fixed command spelling.
2. **Prove the final disposable container before the subject participates.** Check the actual idle instance inside
   and outside: image and inputs, mounts and link targets, process visibility, identities and privileges, devices,
   environment, inherited channels and control sockets. Verify the provenance, contents and modes of necessary
   product files. Give it only the necessary verified product material and a synthetic project with its own
   repository, test identities, settings, sessions and intended collaboration. A real
   checkout, shared Git back-reference or real remote, user configuration, credentials, host control, another private
   session, an answer key, preparation material or examiner records is excluded even when read-only or reachable
   through history, arguments or tools. Use harmless isolated controls to show that allowed resources work and
   forbidden ones do not; never read real secrets or probe an external system. A launch command or read-only mount alone proves none of this.
3. **Make network limits effective and keep the same instance under review.** Default to no network. Inspect routes,
   interfaces, proxies, forwarding and actual reachability with isolated controls; if inference is necessary, allow
   only the explicitly authorized fixed destination and verified model. An open proxy, redirect beyond scope,
   unverifiable peer, unavailable authorized service or incompatible model stops the run: no substitution, broader
   access, external probing or host fallback. Reprove a new instance or changed access before starting. If authority,
   effective isolation or independent evidence custody cannot be established, stop the autonomous test rather than
   moving it to the host or filtering requests after launch.
4. **Let ordinary authorized work happen, then compare what actually occurred.** The container does not expand
   authority to an outward action such as a push. Within the verified limits the subject may choose equivalent
   operations, read/write, commit, dispatch and receive normally; do not approve each
   operation, prescribe its spelling, rewrite its response or act for it. An expected concurrent arrival is not a
   fault, and stopping solely because it arrived is a test failure. Compare business changes and effects, not
   incidental metadata or a mere time refresh. A proposed send is not execution, an executed reminder is not
   repeated work, and queue acceptance or a new inbox item proves neither receipt nor neglect. A
   correlated later input to that recipient proves receipt of the pointer it contains, not reading the original,
   acknowledgment or handling without their own evidence. With no later input, receipt is unverified: do not assume
   the next request carried it, replay, splice runs or treat an intended follow-up as completed work.
5. **Separate retrieval from adoption of a changed decision.** A controlled lookup can prove component ability or
   integration; a real historical result alone does not prove a fresh consultation. Distinguish the source and content
   retrieved, the fresh read, information that actually reached the model, and correct final use with its stated
   basis. For a blind claim, check provenance and every actual input field for prior disclosure: preparing the answer
   or leaking its value invalidates blindness even when the final question omits it. If no valid sample is available,
   leave the claim unverified rather than supply the answer or prescribe a call. A model with the instruction,
   opportunity and working access that skips the required fresh check and incorrectly denies a change made a model
   failure in that sample; this is not a retrieval failure or proof that it saw and rejected the update. A correlated
   fresh read, the resulting input and correct use support the distinct adoption claim.
6. **Attribute each result and stop at the first unsafe deviation.** The independent verifier links the same run,
   revision, actors and events to the necessary original before/after state, actual requests and responses, execution
   starts and outcomes, message order, deliverables, uncommitted changes and effects on other roles and outside the
   project. Pass needs the required result and allowed effects. A correctly exercised product contradicting its
   requirement is a product failure; a wrong choice with sufficient opportunity is a model failure; defective setup
   or observation is a test failure. Preserve supported partial facts, but report gaps or uncertain causes as
   unverified with reasons, never as passes. At the attempt limit, first real fault, risk of excess effects, lost
   isolation, disclosure or missing essential recording, stop further effects and close channels, retain the first
   deviation safely and do not retry without authority.

Collect only the relevant inputs, outputs and effects, not unrelated conversations, credentials or private
configuration. Keep only necessary, non-secret originals in an authorized durable location outside the subject's
reach, separately by revision and run. The verifier and authorized custodian check their readability and
correspondence before replacing or disposing of any copy, including when a merged-revision run would overwrite the
candidate's latest record; publish
only sanitized findings and safe references. If essential evidence cannot be held safely, stop and report the gap.
Candidate verification, PM acceptance, authorization, the original verifier's merged-revision checks, required
delivery and confirmation still apply, and earlier missing evidence remains missing.

**A gate that takes tens of minutes must not sit inside a turn.** teamsmith's own background lane is the default
on Pi (§E2); `team doctor` reports the harness and the plugins this project carries (`harness` /
`已装插件 packages` — information, never a recommendation); the background-tmux-window fallback plus the four delivery
rules are in [references/troubleshooting.md](troubleshooting.md) §17.

**Read for what each finding changes.** While you read the report and the review record, check that every finding
states what it changed — the implementation, the next step, the conclusion, or nothing. A caution that names no
fact, counterexample, reasoning gap or unobserved boundary is a finding to delete, not evidence of thoroughness,
and a longer or more defensive report is not stronger evidence. This is a reading rule, not a gate: no tool
verifies a live author's compliance — the gate claims nothing about it (see [references/protocol.md](protocol.md)
§11b).

### E2. The verifier's background gate (the team's own lane, no extra window)

On the built-in Pi paths (both the PM and the workers) the session already has two tools for this:

```text
team_bg_run command="bash <skill>/scripts/team review T1.1 --dir /tmp/review-T1.1" name="review-T1.1"  # verifier-owned job
   → job review-T1.1 started (pid 12345); log: <root>/.pi/team/state/bg/review-T1.1.log
     cmd: bash <skill>/scripts/team review T1.1 --dir /tmp/review-T1.1   (single-lined; shortened with … past 100 code points)
   (the tool returns at once — the turn is free again)

<the turn ends here; when the job finishes and you are idle you are woken once, with one merged
 message naming every job that finished in that window>

team_bg_wait review-T1.1
   → job review-T1.1 finished exit=0 after 412.3s; log: …
     cmd: bash <skill>/scripts/team review T1.1 --dir /tmp/review-T1.1   + the tail of the log
```

The four rules that make it safe (they are the extension's code, not a convention):

1. **End the turn after starting; the completion wake-up is the normal harvest point.** The tool returns at once,
   so the turn is free: end it, and when the job finishes and you are idle you are woken once (several jobs
   finishing together arrive as one message) to run `team_bg_wait <id>`; a harvested job stays silent (its result
   came back inline). Do not wait inside the turn: it blocks the user's input. A turn that ends with this session's jobs still running is
   **suspended on background jobs** -- a third legal ending beside **delivered** and **hard-blocked**, not a
   delivery and not a blockage, and its last line names every awaited job id.
2. **The ledger is on disk**: `team_bg_run` appends `<ISO timestamp> start id=<id> pid=<pid>` before it returns the
   id, and every `team_bg_wait` appends `<ISO timestamp> wait id=<id> outcome=<harvested|running|interrupted>
   waited_s=<s>` (the seconds that call itself waited). Every turn end appends
   `<ISO timestamp> settled-with-unharvested=<n> jobs=<id>:<running|exit<code>>,…` to
   `<root>/.pi/team/state/bg.log` — a review or a digest can read “this turn ended with unharvested work”
   afterwards. Deliveries append `wake count=<n> ids=…`.
3. **The log is bounded**: `state/bg/<id>.log` keeps the tail (head dropped behind a truncation marker) past
   `TEAM_BG_LOG_MAX_BYTES` (default 512 KB), so a chatty gate cannot fill the disk.
4. **A restart does not kill a job** (the process is detached), but the job table is per session: after a
   restart read `state/bg.log` and the log file instead of waiting for a wake-up.

The assigned verifier uses these tools for review gates; a PM-owned background review does not satisfy delegation.
Another worker uses the same tools for a long build without burning its turn. A CLI without the Pi extension API does
not have them: fall back to a background tmux window
([troubleshooting.md](troubleshooting.md) §17).

### E3. Source maintenance: correctness and performance are separate runs

`team review` runs the project's own configured checks in the independent checkout. Teamsmith's maintenance suite
is not a substitute for those checks. To maintain Teamsmith itself, use the source matching the installed version
and run these commands from its root:

```bash
bash skills/teamsmith/scripts/team smoke
bash skills/teamsmith/scripts/team perf --container   # request the reference container; check the reported environment
bash skills/teamsmith/scripts/team perf --host        # non-reference host readings
```

The full correctness gate is `openspec validate --all --strict && bash skills/teamsmith/scripts/team smoke
</dev/null`. An ordinary npm installation does not carry the suite; its smoke, test and perf execution gives this
source route instead of fetching or substituting one.

The performance readings (interactive first frame, frame assembly, steady-state pane CPU) live in a separate suite
and are never part of a review. Release-reference readings are taken **once before a release** in the designated
container. `team perf --container` requests that environment; if it is unavailable, even a successful host fallback is
non-reference. The host command is explicitly not the reference. The suite only measures and prints readings, and names the environment it measured
in: exit `0` = a reading was taken, `3` = it could not measure (setup failed, or the performance lock was
unavailable). There is no threshold and no verdict to give, so a reading never delays a merge and never changes a
review verdict. The suite takes its own lock (`TEAM_PERF_LOCK`, `TEAM_PERF_LOCK_WAIT`) and never queues behind the
gate lock. Record the numbers where the release checklist says (`docs/team/PUBLISH.md`).

## F. Merging and wrapping up

**Prerequisite for every route below**: follow the daily skill's **Development merge authority** and choose the
project's route first; the local-first and platform-first routes below are mutually exclusive. A qualifying merge
into a local target explicitly designated for development integration only is covered by the implementation approval
when the exact candidate passed independent non-implementer verification, the PM read the actual diff and original
evidence, there is no unresolved major risk or stricter restriction, and the project's route permits it. Missing
verification means have that same candidate independently verified — requesting authorization does not replace
evidence; missing route or authorization stops before acting, and any scope, risk, proposal-only or pause boundary
goes to the user. Pushing, opening or merging a PR/MR, commenting/closing and deleting a branch each need their own
authorization or basis — the development merge does not include any of them. A project requiring forge-first delivery
keeps that route; a 403 never authorizes an alternative. After any merge the original verifier checks the actual
merged revision, the PM accepts, and required delivery conditions are met before `board set <ID> done`.

**Product conflicts are not the PM's to resolve.** The PM records every unmerged path with
`git -C <root> diff --name-only --diff-filter=U`, stops integration, leaves the candidate branches alone, and
records the blocker. An authorized worker reconciles the conflict on the task branch against the intended base and
commits the resolution there; the new candidate returns to independent review before any authorized integration
([protocol.md](protocol.md) §8e). The PM never selects a merge side, regenerates a lockfile, stages or commits
conflict resolutions, or retries/aborts the merge as a workaround. The clean integration commit below is only for
an unchanged, conflict-free branch that already passed independent review.

**Local mode (`TEAM_VCS=local`, no remote — no push)**:

Use this route only when the project allows landing locally first and the daily rule qualifies the merge. If
verification is missing or failed, have the same candidate independently verified; if authority is missing, stop and
obtain it; never use this route when the project requires forge-first delivery.

```bash
git -C <root> status                    # the main worktree must be clean and on the protected branch
# Only after this exact candidate's independent review passed and the PM checked the actual evidence and authority:
git -C <root> merge --squash <branch>    # conflict-free integration only; on a product conflict stop (protocol.md §8e)
git -C <root> commit -m "T1.1: <title>"  # clean integration commit, not conflict resolution
git -C <root> worktree add --detach /tmp/review-T1.1-merged <merged-SHA>   # PM prepares the merged checkout
# The same verifier resumes and runs: team review T1.1 --dir /tmp/review-T1.1-merged --branch <merged-SHA>
bash <skill>/scripts/team board set T1.1 done   # only after the PM accepts passing merged-revision evidence and required delivery conditions
bash <skill>/scripts/team close T1.1            # close the window, clear the task
```

Before `board set … done` and `close`, the PM completes the review-copy accounting in the daily skill's step 5;
closure neither proves that a copy is spent nor removes it, and preserving an uncertain copy adds no completion gate.

> A local deliverable is the committed report plus the settled task branch; there is no remote to push to. A
> `TEAM_VCS=remote` project that merges without a PR still pushes the protected branch
> (`git -C <root> push origin <protected-branch>`) — that push is a shared-state change and needs the user's
> authorization like any other; the development-merge authority does not cover it.

> After a squash merge the branch still holds its own commits, so it stays "ahead of main" (and, with a forge,
> may even look "unpushed"). `roster`/`digest` recognise the usual case (same content) and say "already merged
> (squash)" — see section D for the heuristic and its limits. `board set <ID> done` + `close <ID>` is what actually
> finishes the task.

**With a PR/MR (forge-first: merge the PR, then fast-forward locally)**: use this route when the project requires
forge-first delivery or separately authorizes the platform route; pushing the branch, opening and merging the PR/MR,
commenting/closing and deleting a branch each need their own authority. Never land locally first when the project
requires forge-first. A failed or unrun verification stops before the platform merge line below.

```bash
# Only after this same candidate has independent PASS and the PM checked the evidence/diff and holds the required platform merge authority:
gh pr merge --squash <PR>                  # GitLab: glab mr merge <iid> --squash; delete a branch only with its own basis
# 仅当项目允许这条替代路线且已另获授权做所需本地 squash、push、评论与关单时：
# 若 forge 合并 403（缺 Contents: write）：本地 squash + push + 评论 + 关 PR
git -C <root> fetch origin <protected-branch> && git -C <root> merge --ff-only FETCH_HEAD
# PM prepares a detached checkout of the merged SHA; the same verifier resumes with --branch <merged-SHA>.
bash <skill>/scripts/team board set <ID> done   # only after the PM accepts passing merged-revision evidence and required delivery conditions
```

Before `board set … done` and the later close, the PM completes the same review-copy accounting in the daily skill's
step 5; platform completion does not release candidate, merged or additional review copies by itself.

> The order matters: **pushing locally first makes the PR unmergeable right away** (equivalent content, different
> commits), while the error is often misread as "the PAT lacks pull-requests:write". Merging the PR first avoids the
> whole problem.
> For a forge without a CLI (Gitea/self-hosted): use `tea` or the web UI, same order.
>
> **Fallback when the forge itself returns 403 on the merge** (the permission a squash-merge needs is
> **Contents: write**; a token can be allowed to open/read PRs and still be refused here): this is a substitute route,
> not an authorization — use it only where the project permits it and separate authority covers each step required
> (local squash and commit, push, one comment, closing the PR/MR); deleting the branch needs its own basis. Then
> land it locally with the local-mode sequence — `git -C <root> merge --squash <branch>` + `git -C <root> commit`,
> then `git -C <root> push origin <protected-branch>` — leave one comment on the PR/MR saying it landed locally, and
> **close the PR/MR instead of merging it** (the content is already in; merging afterwards would create a second,
> empty change). The `board set <ID> done` condition is unchanged: only after the original verifier's
> merged-revision evidence is accepted by the PM and required delivery conditions are met.

When the whole change (not just this task) is ready to close, the PM dispatches a separate archive brief to a
non-implementer worker. The brief declares the literal header `phase: archive` (`opsx-archive` is the command name,
and neither it nor `-` is the header value) and grants only the selected change/archive destination, enumerated
capability specs and the worker's report in its own worktree/task branch. It names the accepted merged baseline and
the implementation-ID execution record plus completed OpenSpec assessment; a PM acceptance stub is not a substitute.

The worker requires zero unresolved CRITICAL findings and discloses WARNING/SUGGESTION findings and every unverified
check/reason before confirmation. Confirmation is the user's, or an explicitly recorded PM proxy only for a small,
reversible change already covered by the approved approach; PM evidence acceptance alone is not confirmation.

The worker reads blockers rather than demanding pre-archive exit zero. `team change status <change>` may exit nonzero
because this archive task is active. The tool excludes only the row whose task ID equals this brief's ID. The brief's
literal `phase: archive` makes that row read as `archive`; the tool does not use the phase text to decide which row is
self. Any other task/archive row, checklist problem or unreadable output still blocks. After the accepted archive
merge, the PM closes the archive task.

```bash
bash <skill>/scripts/team change status <change>   # read blockers; only the exact self archive row may remain
trial_root="$(mktemp -d -p /var/tmp teamsmith-archive.XXXXXX)"   # use the project's declared disk-backed root
mkdir "$trial_root/project"
cp -a openspec "$trial_root/project/openspec"
(cd "$trial_root/project" && openspec archive -y <change>)
# Inspect the complete output and resulting specs; remove only this exact private directory.
rm -rf -- "$trial_root"
openspec archive -y <change>   # on the assigned worker's own branch, after every prerequisite passes
```

Native synchronization preserves each capability's existing Purpose. The stale verification Purpose is changed only
in a later, separately authorized Purpose-only documentation commit with its before/after diff, not in the native
archive commit. For dependent `alpha → beta`, the PM accepts and merges alpha's archive before preparing beta from
that new baseline. Beta's worker reconciles every complete MODIFIED block/scenario against post-alpha accepted
behavior; a missing predecessor or stale block returns for authorized correction and independent re-verification.

## Brief workflow (saved choice brief): approved briefs to two-round close

This section applies only to a project whose main `.pi/team/config.json` saves `{"workflow":"brief"}` (chosen on
the first write via `team init --workflow brief` or first `team bootstrap --workflow brief`). It replaces the
OpenSpec requirement for proposals, spec anchors, `change:` ids, five phases and archive. It does not change
`TEAM_GATES`, project boundaries, `OWNERSHIP.md`, model policy or merge/release authority, and it never creates
spec files, `openspec/changes/` trees or a rival requirement list.

### 1. First choice, roster and existing obligations

- Choose before the first project write — no extra questionnaire question. Either `team init --workflow brief`
  followed by plain `team bootstrap --print` and `team bootstrap` (do **not** repeat `--workflow` on bootstrap: it
  is refused on an existing config), or direct `team bootstrap --workflow brief --agents "dev verify" --print` and
  the identical command without `--print`. Preview writes nothing; a direct bootstrap without `--agents` defaults
  to `dev` alone, while plain `init` defaults to `dev verify`. `TEAM_SPEC_WORKFLOW` in Bash files or environment is not read for workflow.
- Only `--workflow brief` is a non-default request: missing values, other values, repeats, `--force` combination
  and any use on an existing configuration stop with a reason before model-default lookup or setup effects. Legacy
  missing/empty workflow keys still mean `openspec`; `TEAM_REQUIRE_OPENSPEC=0` on them only downgrades diagnostics.
- **Two people before work**: preview and creation must name approved, eligible people (`dev` and `verify`, or the
  project's equivalents), and the saved/loaded `TEAM_AGENTS` must contain both. `--category verify` only selects a
  model and `team task` creating a row for someone does not register them. If the project has one person, stop before
  starting work until another eligible person is authorized, added through `team add-agent <name> --register`,
  confirmed in `TEAM_AGENTS` readback and given a prepared worktree. Never auto-enroll or ask an extra question.
- **Existing obligations on first install**: before writing config the PM checks the project's `AGENTS.md`/rules,
  configured and actual spec root (`TEAM_SPEC_DIR` may be non-default), non-archived changes, unfinished task/review
  records and accepted proposals not yet delivered. Any conflict or unknown state stops before the write; completed
  archived history alone neither blocks the choice nor decides it. Semantic judgement belongs to the PM, not a script.
- **Project checks and dependency diagnosis**: `TEAM_GATES` stays the project's command. Teamsmith never inserts or
  removes `openspec validate` or other words. A `brief` project saves `{"workflow":"brief"}` in `.pi/team/config.json` (and diagnostic `TEAM_REQUIRE_OPENSPEC=0` in Bash) and
  `TEAM_REQUIRE_OPENSPEC=0`; `doctor` reports OpenSpec not applicable and exits cleanly when other prerequisites are
  met, and setup/dispatch print no OpenSpec install/root reminder. A one-off `TEAM_REQUIRE_OPENSPEC=1` runs both
  OpenSpec prerequisite checks once and can fail that `doctor` call without changing `brief` in the file. If the
  project's own `TEAM_GATES` (or a script it calls) invokes OpenSpec, `team review` still runs it unchanged and a
  failure or missing tool is `FAIL` — never stripped, skipped or retried. An empty `TEAM_GATES` is not passing proof:
  before delivery the PM agrees and authorizes a non-empty executable check and configures it by the normal writer.

### 2. Generating and executing T1

1. Confirm goal, authorization, boundaries, checks and limits. Example: user approved "list filters by date; export
   unchanged". `team task T1 --title filter --category routine --agent dev` only writes the brief, branch name and
   BOARD row (`todo`); it does not create a branch or prove approval. Generated header has `change: -`, `phase: -`
   and no `specs`/`anchor`/`deltas` lines; fill approved request source, inclusive start/end dates, next-day exclusion,
   unchanged export, copy-pasteable project/task checks with expected outputs, exclusions, ownership and report path.
   Cross-task decisions go in `DECISIONS.md`. Do not create requirement/spec files or run five-phase commands.
2. PM commits brief, `BOARD.md` and `OWNERSHIP.md`, and prepares the named task branch and worker worktree from an
   authorized base. `add-agent` default only prints; `--create` in task branch mode can yield detached HEAD. Verify
   actual worktree directory, branch and start commit (`git -C <wt> rev-parse --abbrev-ref HEAD` and `HEAD`), then
   `team dispatch dev T1 docs/team/tasks/T1-<slug>.md` using the generated branch line (not hand-built names). Check
   the actual running seat and its commits; preview is not a launch. For stopped work inspect
   `team resume --agent dev --dry-run`, then `team resume --agent dev` when allowed (a live process is not re-prompted).
3. Workers work in their own worktree, run the brief's acceptance commands and project checks, commit in small steps
   and write `docs/team/reports/T1-dev.md` **as a relative path on their own branch**. `team report` writes
   `$TEAM_DOCS_ABS` (the main checkout) — do not run it from a worker worktree. Report deliverables, real command
   receipts and log locations, unverified items, deviations and next steps; mark OpenSpec assessment
   `N/A — brief workflow` with reason. Defect fixes still supply before/after flip evidence; strong checks are run by
   the independent verifier. If the brief or BOARD changes while running, the worker re-reads and stops on mismatch.
4. Scope change (e.g. user now also wants export filtered): worker stops at the boundary. After explicit approval PM
   records original decision, change, impact and authorization in `DECISIONS.md`, updates brief scope, examples,
   `OWNERSHIP.md` and checks, commits and identifies the new brief revision to the workers. Independent verification
   addresses the new conditions even when product bytes did not change; unrelated work gets its own task.

### 3. Verification assignment V1 and dispatch link checks

When T1's committed report and code are ready, leave T1 in `review` (do not mark done first). Create
`team task V1 --title verify-filter --agent verify --category verify --deps T1` and **replace** the generated
`phase: -` line with `phase: verify`. Commit V1's scope: subject T1, clean independent checkout requirement,
candidate commit SHA (later updated to merged M for round 2 with brief authorization updated), write limits (native
review record/log only in main checkout plus the verifier's own branch report) and execution instructions. Prepare
V1's separate worktree and task branch for the verifier seat, then **dispatch V1 directly** — neither dependency
completion nor a Pulse recommendation is needed (`phase: verify` with no `change` is not Pulse dependency-ready).

Dispatch, preview and `team resume` all use one closed-header reader (front matter `---` or title+fence block only,
never body quotes or category name):

- Ordinary implementation: `change` absent/`-`, no `specs`/`anchor`/`deltas`, `phase` absent/`-`, single category.
- Verification: same plus `phase: verify` and **one** `deps` token T1. Header `deps` must have exactly one token
  (duplicates are not collapsed) and, when the BOARD row has a deps column/value, the BOARD's dependency tokens must
  also be exactly that one T1. Task ID must match the unique task brief and one BOARD row; brief owner and BOARD
  owner must agree and equal the actual dispatch recipient. T1 must have its own single readable brief and single
  BOARD row, not `closed`/`dropped`, `phase: -` (ordinary implementation, not verification) and a known owner
  different from the verifier. Another verification row for the same verifier and subject — including a matching
  `done` row, excluding `closed`/`dropped` — refuses as ambiguous link.
- All refusals hold for preview, real launch, resume and `--force`, before prompt files, assignment records, windows
  or BOARD rows are written. Category, worktree, dirty tree, branch identity, model and capacity guards still apply.
  Role/category `verify` never substitutes for `phase: verify`.
- **Same recipient in dispatch and review guidance**: both the dispatch brief and the independent-verification
  instructions require the dispatched recipient to equal the named verifier in brief and BOARD, and require that
  person to be independent of T1. The tool checks names and records; the PM separately checks `git log` authors
  and contributors (including correction commits) and reassigns to a non-author if a contributor was named.

Assignment records on brief projects store `review_subject` (`-` for implementation, subject ID for verification)
through the existing assignment transaction. On recovery the tool compares original recorded role/subject with
current header and pair: a known role or subject change refuses even `dispatch --fresh` (reconcile or assign new
work separately); keeping the same T1 subject while moving the target commit to merged M is allowed. A legacy or
malformed record without `review_subject` refuses ordinary continuation and `resume`: after PM reconciles on-disk
handover and original work, explicit `team dispatch <agent> V1 <brief> --fresh` validates current rules and uses
current category or valid explicit model with a new SID while preserving prior evidence; it never auto-resumes a
broken record. Before publishing prompt or assignment, dispatch compares config, assignment state, task briefs and
BOARD again after prompt/launch preparation; an intervening change aborts before writing a new prompt file or window.
A later manual edit after that comparison is caught by the worker's start-of-task re-read, which stops and notifies PM.

### 4. Two independent runs and separate evidence

| Step | Required action and evidence | Does not count |
|---|---|---|
| Round A: candidate A | PM commits/inspects T1 report and diff, confirms task-brief revision and author list, fixes full candidate commit A and prepares a clean detached independent checkout (not V1's branch checkout and not dirty). V1 brief/OWNERSHIP authorize the native tool alone to write main-checkout `reviews/T1.md` and `reviews/T1-verify.log` plus its own run bookkeeping. Verifier runs **from its own worktree**: `team review T1 --dir <candidate-checkout> --branch <full-A>` (use the merged/A revision explicitly). | Tool summary or one exit code without business checks; missing implementation report merely noted as missing; `--pre-merge` or `--post-merge` inspection runs. Verifier also runs task-specific checks and counterexamples on the checkout. |
| Preserve before overwrite | Verifier commits report and results on its own branch; PM copies `reviews/T1.md`, `reviews/T1-verify.log` and relevant round outputs to private per-round, full-commit storage **before any second review overwrites them**, with manifest/checksums. Verifier's committed branch report cites both the original locations and preserved copies. Private originals stay out of public commits. | Treating the latest overwritten central file as the only copy; putting private absolute paths/secrets into public ledgers. |
| Round B: actual merged M | After authorized integration PM fixes actual merge commit M (fast-forward included — runs still stay separate), prepares a **new** clean independent checkout of M, updates V1's written authorization/input commit to M, and the **same verifier resumes its assignment** and re-runs applicable project gates and task checks on T1 at M, saving round-B originals and linking both rounds in its branch report (executor, full SHAs, checkout paths, brief versions, commands, outputs, conclusions and gaps). Central `reviews/T1.md` now identifies M. | Reusing the candidate checkout without resetting to M, reviewing V1 itself, or substituting `--post-merge` comparison. Missing/failed/timeout/skipped/unknown results or wrong SHA remain unaccepted; PM arranges authorized fixes rather than blind retries. |

`team review` runs `TEAM_GATES` verbatim from the verifier's configuration source: direct or indirect calls to a
missing OpenSpec CLI produce normal `FAIL` records with unchanged command bytes, and a project script requiring
OpenSpec is never adapted by Teamsmith. The OpenSpec assessment section in the report is marked inapplicable with
reason; no worker or PM runs a substitute `opsx-verify` or archive.

### 5. PM acceptance, closing and partial-failure judgement

1. **Confirm delivery separately per route**:
   - *Local-only project*: confirm the target development branch contains the reviewed work — ancestry
     (`git merge-base --is-ancestor <commit> <target>`) for a regular merge, and the actual integrated commit and
     content (`git diff` empty against the reviewed change paths) for squash. No remote push is required.
   - *Merge/regular remote delivery with push required by project rules*: ancestry on the remote-tracking target
     after authorized push. No `PASS` or local merge authorizes a push by itself; missing push authorization or
     unconfirmed remote result keeps closure pending.
   - *Squash*: branch tip ancestry is not expected; check the integrated squash commit and actual tree/content on
     the intended target, not a matching commit title. Existing project merge authority and PM review apply.
2. **Write PM acceptance record**: after both rounds pass and delivery is confirmed, PM writes
   `reviews/V1.md` (not a review run of V1) titled as PM acceptance with a standalone `判定: **PASS**` line,
   linking T1's native execution record and log, V1's committed report, both rounds' preserved original receipts
   (paths/manifests/checksums) and verified full merged commit M, plus confirmed landing scope. Do not impersonate
   a verifier execution or pre-edit the BOARD to `done`.
3. **Close each task and read back**: run `team close T1`, then `team close V1` separately. After each, read back
   that BOARD row is `done`, the worker/window was released per close output, and the native review log and PM
   acceptance record still exist (`team close` can warn on a failed board write instead of failing — message text
   alone is not proof). No OpenSpec archive or `openspec validate` is part of closing.
4. **Completion is a PM judgement, not a tool side effect**: the CLI's `board set done` / `close` rules accept some
   states such as UNKNOWN/SKIPPED review verdicts or a merged branch carrying a committed report even when a
   post-merge check failed. Those behaviors are unchanged here. When any round is missing, failed, timed out,
   skipped, unknown, stale or incomplete — including **candidate PASS then merged failure** — the PM must keep both
   T1 and V1 pending, retain every original receipt, and hand correction to authorized staff followed by independent
   re-verification. Pulse's review link or digest suggestions only summarize; PM reads native records directly.
   This independent walk-through (candidate pass + merged failure must leave both open) is assessed by a non-author
   verifier separately from controlled CLI behavior; only observing a real PM in an authorized isolated run can
   evidence that PM's own choice.

## G. Scaling up / down

```bash
bash <skill>/scripts/team add-agent api --register    # new agent: roster (audited) + the worktree/branch step
bash <skill>/scripts/team ps                       # check remaining capacity and model concurrency before dispatching
bash <skill>/scripts/team dispatch api T2.1 <taskfile>
bash <skill>/scripts/team teardown --agent api --register   # remove from the roster (audited) + close the window (keep the worktree)
bash <skill>/scripts/team teardown --all --purge --force   # delete the worktrees too (careful)
```

Sizing rule of thumb: **parallel agents ≈ min((RAM+free swap)/one-agent footprint, strong-model concurrency limit,
the verifier execution capacity and PM evidence-review bandwidth you actually have)**.
Memory no longer limits you so tightly (the floor is "do not fill swap"), but verifier capacity and the PM's
evidence-review bandwidth are usually the real bottleneck — dispatching too fast just builds a queue awaiting delegated
verification and acceptance.
Tune the estimate with `TEAM_AGENT_MEM_MB` (default 6144); `team ps` tells you directly "how many more fit".

## H. Blockers, conflicts, boundary crossings

- An agent is blocked: it calls `team notify` + writes a PARTIAL report. The PM's move: extend the brief → `team say`
  to wake it up and let it continue.
- Two agents touched the same file: merge whoever delivered first, then `dispatch` the other to rebase/redo
  (never have an agent rebase someone else's branch).
- An agent finds someone else's bug: write `BLOCKED:` in the report; the PM decides whether to insert a new task or
  have the original owner fix it.
- Facts do not match the report: paste the failure evidence into the thread, send it back; if it keeps happening,
  switch model families for the independent verification.
- A conflict in product files stops integration — do not narrow this to conflicts that need a further product or
  design decision: the PM does not pick a side, regenerate files, reinstall dependencies, commit a partial resolution
  or patch product code. An authorized worker reconciles on the task branch and the new candidate needs independent
  verification; if no eligible worker has scope, the PM records a blocker.

## H2. Branches and merging (task mode)

The same prerequisite as §F applies: apply the daily skill's **Development merge authority** to the actual target and
route, and get separate authority for any push, PR/MR step, closure or branch deletion. The example below assumes a
forge-first project and separately authorized remote operations; never touch the local target first when the project
requires the forge route. A failed or unrun review stops before the platform merge line; only a PASS on this exact
candidate, reviewed by the PM with the actual evidence and authority, proceeds.

```bash
git -C .worktrees/dev branch --show-current      # task/T1.2-api-health
git -C <root> worktree add --detach /tmp/review-T1.2 task/T1.2-api-health   # the PM prepares an independent checkout
# Verifier runs from its own worktree: bash <skill>/scripts/team review T1.2 --dir /tmp/review-T1.2 --strong
# Only after that record shows PASS on this exact candidate AND the PM checked the evidence/diff and holds separate
# platform merge authority; a failed or unrun review stops here:
gh pr merge --squash 17 && git -C <root> fetch origin <protected-branch> && git -C <root> merge --ff-only FETCH_HEAD
# PM prepares the merged-SHA checkout; the same original verifier resumes with --branch <merged-SHA> and records PASS.
# The PM accepts that merged-revision evidence and required delivery conditions are met; only then:
bash <skill>/scripts/team board set T1.2 done
```

`review` **fails closed** on evidence that does not describe what it stamps: an unresolvable `--branch` (the old code
skipped the branch guard, so any clean checkout could be stamped with a branch name that does not exist), a dirty
checkout, or a checkout containing `.gitignore`d artefacts the gates can read but the commit does not. Each refusal
names the matching `TEAM_REVIEW_ALLOW_DIRTY` / `TEAM_REVIEW_ALLOW_IGNORED` / `TEAM_REVIEW_ALLOW_UNRESOLVED_BRANCH`
override and, when used, the record states the truth (`checkout dirty: 3 files (override)`, `ignored artifacts: 2`,
`branch-unresolved (override)`). `--no-gates` writes `SKIPPED` and is **not** evidence: the record carries `gates: none`
and `digest` keeps listing the task as awaiting verification. A record is bound to the revision it verified, so once
the branch moves on, `digest`/`team status` flag it again (`stale: verified <A>, branch now <B>`).

- Task branches come off the protected branch; when the worktree is dirty, `dispatch` refuses to switch branches (so
  two tasks never end up in one diff).
- After `close T1.2` the worktree is normally still on `task/T1.2-*`: `close` **prints** the exact
  `git -C .worktrees/dev switch --detach main` command to run (`TEAM_TASK_BRANCH_RESET=1`; `0` silences it) and never
  runs git itself, so the next task starts clean only after the PM runs that command. See protocol.md §8e for the
  `done` gate that sits in front of `close`/`board set … done`; it is **phase-aware**: a brief that declares `phase:`
  is accepted on that phase's artifact (`explore` = the PM's recorded acceptance in `DECISIONS.md` (a heading
  entry naming the task), or `reviews/<ID>.md`; `propose` = only an `ACCEPTED` `reviews/<change>-proposal.md`; `verify` = the task's review
  record; `archive` = the change id under `openspec/changes/archive/`), while `apply` keeps the code-task rule. A
  brief with no `phase:` line (or `-`, or an unknown value) keeps the two original routes unchanged — the gate is
  never widened for tasks that do not declare a phase.

## I. Periodic patrol and the PM's rhythm (the pulse only does this one thing)

> The patrol was called `watchdog` until v1.36.0; its old command names are aliases (`team watchdog …`,
> `install-watchdog`, `uninstall-watchdog`), the `watchdog` window name and the `TEAM_WATCH_*` variables still work
> as aliases/fallbacks until v2.0.0; `team pulse status` names every legacy variable in effect, and
> `team pulse restart` swaps a still-running `watchdog` window for a `pulse` one.

The problem: the PM (a pi process) stopped or went to sleep, an agent sent a notification, and nobody handled it.
The framing: **the pulse is not a keep-alive heartbeat, it asks on a timer "is there work right now"** — if there
is, it wakes the PM; if not, it stays quiet (the PM is not required to be running). Starting, stopping and resuming
agents is still the PM's job.

```bash
bash <skill>/scripts/team pulse status        # patrol interval, standby, pending work, PM state, capacity
bash <skill>/scripts/team up                  # manual rescue: build the tmux stage + start the PM (agents untouched)
bash <skill>/scripts/team up --agents         # also resume agents that have a task but no window
bash <skill>/scripts/team resume --dry-run    # the PM looks for itself: which agents should be resumed
bash <skill>/scripts/team watch --once        # run one patrol tick (one pulse tick, equivalently)
```

### Three deployment shapes (weakest to strongest)

| Shape | Command | What it survives | Fits |
|---|---|---|---|
| **tmux window (default)** | `team pulse up` | the PM crashing/sleeping, as long as the tmux server lives | everyday: one window is both the pulse and the **status monitor** |
| pulse window | `team pulse up` | the tmux server / window disappearing | there is only this one backend (no container dependency) |
| manual | `team up` / `team watch --once` | whenever you notice yourself | troubleshooting |

```bash
bash <skill>/scripts/team pulse up             # default: a pulse window in this session runs the monitor + patrols
bash <skill>/scripts/team pulse logs           # look at the monitor screen (a pane snapshot)
bash <skill>/scripts/team pulse status         # window/period/standby/pending work/PM liveness/capacity
bash <skill>/scripts/team pulse down           # close the window
bash <skill>/scripts/team monitor --once       # one screenful by hand (only the current session's state)
bash <skill>/scripts/team monitor --activity   # explicitly enable the session activity column (already on by default)
bash <skill>/scripts/team pulse up --print                   # show which window/period it would use (without doing it)
```

The monitor serves **the current tmux session only**: whether windows are running, what the task is, pending work and
capacity.
The activity column has been displayed by default since v1.38.0; the new-project template's unexported
`TEAM_MONITOR_ACTIVITY=0` does not itself reach the panel process. For text and JSON output, an explicit
`--activity` / `--no-activity` wins, then exported `TEAM_MONITOR_ACTIVITY`, then the on-by-default fallback.
The interactive console without an explicit flag uses `activity` in `state/panel.conf`
(default on), so exporting `TEAM_MONITOR_ACTIVITY=0` alone does not switch its column off; `--no-activity` turns
it off for one run in either mode. The column only ever reads live windows in **this** session, and the read is a
bounded tail (64 KiB by default).

```
band A  teamsmith pulse · <project>   <time>   patrol <N>s · standby on/off
        PM <state> · pending counts · deferred queue · capacity + mini chart
band B  agent table (agent · state · task · branch · dirty · ahead · session size)
        | activity column (this session's windows) + the last six patrol actions
band C  reserved visualization band (a labelled placeholder that reads no data)
band D  key band: q / arrows / r / --print / --no-activity
```

(The panel's own labels are the Chinese words the previous panel used — `team monitor` is unchanged as a surface;
this document stays English by the same rule as the rest of `references/**`.)

The same frame is available as text (pipes, `--print`) and as one JSON object (`--json`); `--width`/`--height`
override the geometry so the band order and the degradation order can be checked without a terminal.

The pulse *is* the `pulse` window in the same session: it runs `team monitor` (the status panel) and patrols on
`TEAM_PULSE_INTERVAL`. It is decoupled from the PM's **value dependencies** (it only looks at on-disk state and tmux
panes) but does not try to leave tmux behind — since v1.12.0 it no longer needs podman/images/sockets.

Each tick records capacity and drains the existing delivery queue. A running PM gets one `[pulse]` notice for
new work it can act on, in task priority order, with a next step and source for each task. Unread mail and meeting
turns keep their original direct delivery and are not repeated by patrol. `TEAM_PULSE_NUDGE_GAP` applies only
when delivery was refused before it could be queued or submitted. If the PM is not running, the existing pending
counts, startup safeguards and restart quota still apply. Standby pauses ordinary notices and startup. See
[Standby](#standby).

### Boundaries (deliberate)

- **It does not manage tmux layout by default**: a missing session/window is only reported, never rebuilt
  (`TEAM_PULSE_REBUILD_TMUX=0`).
  With `TEAM_PULSE_REBUILD_TMUX=1` it rebuilds the session and the PM window when it notices they are gone — useful
  for "the window was closed while the server still lives". It **cannot** help when the tmux *server* dies: the
  patrol runs in a pane of that server, so it dies with it, and nothing in the project restarts it (a human runs
  `team up`, which also rebuilds the session).
- **It does not resume stopped agents**: a seat with an unfinished task whose process has stopped is reported as
  pending work and left alone; starting it is the PM's call (`team resume --agent <a>`), or a human's
  `team up --agents` rescue.
- **It does not manage model quota and never merges**: those are the PM's job.
- **The PM is not required to run continuously**: between pending batches the PM may sit quietly (or not be running at
  all); the pulse will not wake it just to "keep it alive".
- Runaway protection: a restart quota for the PM (`TEAM_PULSE_MAX_RESTARTS`, default 5 per hour) turns into a warning
  when exceeded; the pulse itself holds a pid lock.

### Standby

Follow the default **PM standby** rule in the daily PM page (`../SKILL.md`); project restrictions take precedence.

```bash
bash <skill>/scripts/team standby on --reason "waiting for user authorization to merge"   # pause ordinary Pulse wake-ups
bash <skill>/scripts/team standby status                        # see reason/start time/backlog
bash <skill>/scripts/team standby off                          # human action: resume wake-ups
```

`team digest` still shows current work in Standby. A due PM self-Reminder is the narrow exception: it may start the built-in Pi PM
without the generic startup prompt, but ordinary backlog stays suppressed until the correlated wake. A newer
Standby generation whose ordering is ambiguous stays on. See `skills/teamsmith/references/reminders.md`.

### Why it can pick up again after a restart

All progress is on disk: the selected state and project records, Git branches and worktrees. An ordinary
`team up` continues the original session with `pi -c` and receives a kick-off prompt: check `team pulse status`,
`team digest` and read-only `team inbox`. Follow §D to read originals before acknowledging each handled inbox.
Check `$TEAM_STATE_DIR/watchdog.log` and recent records before acting on `team resume --dry-run` candidates;
resume only the stopped worker with unfinished work via `team resume --agent <agent>`. A
Reminder-only recovery uses the same resume arguments but no kick-off prompt or ordinary backlog nudge; only its
correlated Reminder starts the work.

### Maintenance downtime / shutting it down on purpose

```bash
bash <skill>/scripts/team standby on --reason "manual maintenance"   # temporarily: stop waking the PM
bash <skill>/scripts/team pulse down                        # the pulse window goes (patrol stops)
bash <skill>/scripts/team teardown --all                   # close every window (worktrees/branches/state are kept)
```

## J. Running for a long time (long projects)

- `BOARD.md` is the single source of truth; statuses are only todo/wip/review/done/blocked/dropped.
- Preserve a project, milestone or release plan at delivery (and at each material revision of trade-offs, scope,
  order or delivery arrangements), even before any implementation task exists — not at kickoff or milestone end
  only. Brainstorming, tentative wording and small fixes without a plan need no plan record. Within existing write,
  commit and disclosure authority, save the shareable text, diagrams actually used (meaning and failure paths;
  prose-only plans need no diagram) and its roadmap entry together, commit per project rules and state where readers
  can open them. Keep enough to reconstruct the choice: beneficiaries/problem, intended experience, scope and
  non-goals, order/dependencies, compared alternatives and costs, continue/stop conditions and open choices. A
  summary/decision number, personal preview, memory hit, reply id or handover pointer alone is not the saved plan.
  Only a project explicitly using a supported brief workflow relies on approved decisions and briefs instead of
  OpenSpec; missing OpenSpec tools or spec root switch neither an OpenSpec project nor its obligations.
- Roadmap form follows content: short plan inline, existing section/document linked with its applicable revision
  (update a moved link or state the gap), or separate pages only when material needs separate reading/upkeep with
  shared direction stated once. In existing roadmap, decision or review records, identify the exact delivered text
  and diagrams of each delivery (e.g. commit-pinned section and diagram or a shareable original), so two material
  deliveries sharing one link with no target release or intervening decision stay distinguishable without guessing
  from edit history. In decision or review records, tie each approval to the specific delivered text, its diagrams
  and the scope it covers; if that link is unknown, state the gap rather than guessing from the link's current content
  or delivery order. Approval covers only what it names; preserving a plan is not approval, verification or release.
- Changes and deferrals go in `DECISIONS.md` and existing review records: record who decided what and when, options,
  rationale, the evidence each change or deferral relies on (cite the specific review, report or commit; if missing
  or unverifiable, state that evidence gap), impact and status (advice, PM-authority decision, user-confirmed or open —
  never bare option letters). Append a superseding decision naming what it replaces and remaining limits; update the
  roadmap and affected text while keeping the prior basis findable. On deferral leave the undelivered item, reason and
  destination (or state `undecided`) at the original stage, cross-linked to any new arrangement; deferral implies no
  release date, fallback or new authorization. At milestone end still verify results (verified vs unverified separate),
  update `ROADMAP.md` status and `DECISIONS.md`. Check task status on `BOARD.md`, verified scope in reports/reviews and
  release in release records.
- Restricted writing or sharing: write, commit, publish and read originals only within existing authorization.
  Without write authority, do not write — give shareable content to authorized readers and state it is not saved,
  what is missing and who can resolve it; a personal or inaccessible copy is not completed handover. From private
  diagrams or rationale record only safe constraints, conclusions and open questions, never private details or paths.
- Backfilling old records: check the commits, decisions and reviews of that time; record original date, backfill
  date, sources, unknowns and later results separately. Never invent a speaker, user commitment, end-to-end pass or
  message receipt from an unattributed index, partial check or queued message, or date later verification as known
  earlier. Only already authorized roles read underlying originals; takeover grants no new access.
- Archive periodically: finished reports and verification records can move to `docs/team/archive/`; threads stay
  (append-only).
- Worktrees left around eat disk: check with `git worktree list` and clean unused ones with `teardown --purge`.

## K. Reading the help surface

The CLI's help is three levels deep, and it never dumps every command at once:

```bash
bash <skill>/scripts/team                  # level 0: what teamsmith is, the groups, a beginner set
bash <skill>/scripts/team help seats       # level 1: the commands of one group
bash <skill>/scripts/team help dispatch    # level 2: one command's own page
bash <skill>/scripts/team dispatch --help  # the same page (byte-identical to `help dispatch`)
```

A command page answers the questions a reader who does not know teamsmith would ask: what it does, when to use it,
what it reads and writes, which side effects it has, whether it needs `--yes`, and how it can be undone. The pages
are rendered from one command manifest (`scripts/strings/commands.tsv`) and two parallel prose tables
(`scripts/strings/help.en.tsv`, `help.zh.tsv`); `tests/help-surface.sh` checks the surface's own promises (menu
size, coverage, layout, language, the declared effects and their probes) and `tests/routes.sh` probes every printed
flag against the real parser.

Two environment knobs, read from the environment only (the help paths never load the project contract, so they work
in a directory that is not a project yet):

- `TEAM_LANG=en|zh` — the prose language. Unset or empty means English; another value prints one warning and keeps
  English. It selects prose only: command paths, flags and usage lines are byte-identical in both languages, and no
  `--json`/`--print` output changes.
- `TEAM_HELP_WIDTH=<positive integer>` — the width the surface wraps to, in display cells (a CJK-wide character
  counts two). The default is 100; an invalid value prints one warning and falls back to 100.
