## MODIFIED Requirements

### Requirement: The PM is an adapter too

teamsmith SHALL launch the PM through the same template engine, configured by `TEAM_PM_CMD` (the PM placeholder set
plus the PM-only `{resume_args}`), `TEAM_PM_BIN` (the executable for the start-time existence check and the liveness
identity check: `TEAM_PM_BIN` > the first word of `TEAM_PM_CMD` > `TEAM_PI_BIN`) and `TEAM_PM_RESUME_ARGS`. With all
three empty, `team up` SHALL use the existing built-in Pi launcher, with independent required `TEAM_PM_MODEL` and the PM lifecycle continuity guard — `TEAM_PI_BIN --provider <p> --model <m>
--skill <skill dir> <guarded continuity arguments> @state/pm-prompt.md`, with the briefing passed as the window harness' `argv[0]` and never on
the command line. A configured template MUST be expanded under the same placeholder rules and fail the same way as
the worker side: a blank, multi-line or unknown-token `TEAM_PM_CMD` (including the worker-only `{notify_ext}` and
`{summary}`) MUST fail before the PM window is respawned, naming `TEAM_PM_CMD` and the supported placeholders; an
unresolvable `TEAM_PM_BIN` MUST fail the same way, naming the key and the `PATH`. When `TEAM_PM_RESUME_ARGS` is
empty on a custom CLI the start MUST state that the session history is **not** continued and name the handover
(`docs/team/**`, `team inbox`, `team digest`); when the key is set but the template does not reference
`{resume_args}`, that too MUST be reported as not continued. A launched attempt that fails MUST write
`state/pm-launch-failed.log` (failure stage and reason, rendered command, resolved binary, exit code when available
and the original text of independently identifiable startup errors) and exit non-zero. Neither this log nor
`state/pm-launch-tail.txt` SHALL receive unattributed terminal output, including restored conversation, on exit
or failure. Where the error cannot be separated, diagnostics SHALL explain how to reproduce it instead. Why the
PM side is deliberately asymmetric (no turn-end notification, no guaranteed continuity):
`references/agent-adapters.md` §2.

#### Scenario: The empty keys keep the built-in Pi launch path

- **GIVEN** a fixture project with `TEAM_PM_CMD`, `TEAM_PM_BIN` and `TEAM_PM_RESUME_ARGS` empty and `TEAM_PI_BIN`
  pointing at a CLI that stays alive, and a valid same-model PM launch record
- **WHEN** `team up` starts the PM
- **THEN** the argv of the process recorded in `state/pm.pid` is the built-in one: `<TEAM_PI_BIN> --provider <p>
  --model <m> --skill <skill dir> -c @.pi/team/state/pm-prompt.md`, with no leftover `{` token and no briefing text
- **AND** `team paths` reports the worker adapter as `built-in (Pi)`

#### Scenario: A malformed PM template fails before the window is respawned

- **GIVEN** `TEAM_PM_CMD` is one of `'mycli {sessionid} {prompt}'`, `'mycli { cwd } {prompt}'`, `'   '`, a
  two-line template whose second line is `touch <sentinel>`, or a template using the worker-only `{notify_ext}` /
  `{summary}`
- **WHEN** `team up` runs
- **THEN** it exits non-zero, the message names `TEAM_PM_CMD` and the supported placeholder list (including
  `{resume_args}`), no PM window is respawned, and the sentinel file of the multi-line template does not exist

#### Scenario: An unresolvable PM CLI fails before the start

- **GIVEN** `TEAM_PM_CMD='nosuchcli {prompt}'` and no such executable
- **WHEN** `team up` runs
- **THEN** it exits non-zero naming the resolved binary and `TEAM_PM_BIN`, instead of respawning a window and
  reporting a missing agent afterwards

#### Scenario: A custom PM CLI receives the briefing and runs in the main worktree

- **GIVEN** `TEAM_PM_CMD='fake-pm.sh --pf {prompt_file} --ask {prompt}'` with `TEAM_PM_BIN` pointing at that script
- **WHEN** `team up` starts the PM
- **THEN** the window runs that CLI with its working directory set to the project's main worktree
- **AND** the single argument delivered as `{prompt}` is byte-identical to `state/pm-prompt.md`, and the process
  recorded in `state/pm.pid` is the CLI itself (not the harness shell that outlives it)

#### Scenario: An empty resume setting is reported as not continuing

- **GIVEN** a custom `TEAM_PM_CMD` and empty `TEAM_PM_RESUME_ARGS`
- **WHEN** `team up` starts the PM
- **THEN** the output says the history is not continued and points at `docs/team/**`, `team inbox` and
  `team digest` as the handover
- **AND** in a separate fixture with trusted same-model PM metadata, `TEAM_PM_RESUME_ARGS=--continue` and a template consuming `{provider}`, `{model}` and `{resume_args}`, the output reports how the session is continued and the arguments really appear in the CLI's argv
- **AND** with the key set but `{resume_args}` missing from the template, the output reports that the arguments
  are not used

#### Scenario: A failed PM start leaves evidence and exits non-zero

- **GIVEN** a custom PM CLI that prints an error and exits 7
- **WHEN** `team up` runs
- **THEN** it exits non-zero and names `state/pm-launch-failed.log`
- **AND** that file holds the failure stage and reason, rendered command, resolved binary and `exit   : 7`;
  error text independently attributable to this launch is preserved verbatim, even with trailing blank lines
- **AND** if the only text is undifferentiated terminal output, neither diagnostic file receives it;
  the log and failure guidance direct users to check the binary and arguments first. The rendered command is
  for comparison only. Authorized reproduction uses a disposable test project with independent state and session,
  never the original project. If isolation or necessary conditions cannot be maintained, report that reproduction
  is not possible
- **AND** the diagnostic survives stopping the uncommitted PM under the existing PM lifecycle rules

#### Scenario: Resuming old conversation is not evidence of a startup error

- **GIVEN** a previous conversation has a distinctive line and no new question is sent
- **WHEN** a custom PM resumes it and exits normally or abnormally, or a built-in, reminder-only or custom
  launch displays it before publication of launch metadata fails
- **THEN** neither the exit capture nor the failure log receives that line, even if shown on stderr next to
  an error, before launch confirmation or as the last non-blank output
- **AND** a later exit alone does not turn a successful start into a failed launch; on publication failure
  the original identifiable publication error and launch details are retained, the command fails, previous
  metadata stays unchanged, no success is reported and the uncommitted PM is stopped
