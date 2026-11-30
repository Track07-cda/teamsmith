## MODIFIED Requirements

### Requirement: Project labels are managed by name beside the board

`team board label` SHALL manage definitions by name, with name, RGB color and integer weight (zero by default). Definitions and associations MUST live in one `task-labels.tsv` beside the configured project's board, replaced as one change. Reads, unsuccessful pre-publication operations and no-ops MUST NOT create or rewrite it. A missing file is an empty catalog; a broken file is not.

#### Scenario: A project starts with no labels and defines its first by name

- **GIVEN** an already initialized board project without a label file (for example, one created before starter labels shipped) and a normally writable ledger
- **WHEN** `team board label ls` and `team board ls --sort priority` run, then `team board label define '用户反馈' --color '#0969da'` runs
- **THEN** the initial reads list no definitions and create no file; the write creates only `task-labels.tsv`; `label ls` lists the new name, RGB color and zero weight; board and configuration bytes do not change

#### Scenario: Names are literal and a signed weight is allowed

- **WHEN** two names differing only in case, or names with internal spaces or non-ASCII text, are defined using `team board label define <name> --color <#RRGGBB> [--weight <n>]`, one with a negative decimal weight
- **THEN** `label ls` shows the exact distinct names and supplied weights, and `--label` uses the full exact name, not its case-folded, split or shortened form; the shipped starter names and weights do not restrict user-defined names or integer weights

#### Scenario: Invalid definitions and rename collisions do not replace the catalog

- **GIVEN** a ledger with a 664 label file in a 775 directory, containing two distinct names
- **WHEN** `team board label edit <name> --color '#1a7f37'` runs, then a duplicate `define`, a rename to the other name, a blank name or a name with surrounding whitespace, tabs, line breaks or characters removed by the panel's terminal sanitization (for example `Bug` with U+200B between `B` and `u`), a color not in `#RRGGBB` form and a non-integer decimal weight are tried individually
- **THEN** the color edit succeeds without changing associations; each rejected command exits nonzero naming the problem and its before/after file bytes are identical

#### Scenario: Rename moves associations and deletion requires explicit detach

- **GIVEN** a label applied to a task with two board rows and to an ID whose last row was removed by hand
- **WHEN** `team board label edit <name> --name <new>` renames the label, `team board label delete <new>` is attempted, both IDs are detached by the new name and deletion is tried again
- **THEN** both board rows list only the new name after the rename, with their previous score; the first deletion fails naming each of the two IDs once and writes nothing; detaching the absent ID is possible and the final deletion succeeds without editing the board

#### Scenario: A second writer or an interrupted write cannot lose the catalog

- **GIVEN** an existing valid catalog and two commands writing unrelated names
- **WHEN** they overlap, and on a separate attempt writing the replacement fails before publication
- **THEN** readers see only complete catalogs, successful writes are not lost and any refused writer reports its failure; the pre-publication failure leaves exactly the previously published bytes

#### Scenario: A failure after replacement is not claimed as a rollback

- **WHEN** replacement succeeds but persistence cannot be confirmed
- **THEN** the writer reports a nonzero result, says which new file may already be visible and does not claim success or that the old bytes were restored

#### Scenario: Explicit addition fills only missing exact names

- **GIVEN** an existing project with a custom `Bug` at `#123456` and weight `-9007199254740993`, attached to a task, and additional project names including `bug`
- **WHEN** `team board label add-starters` runs
- **THEN** one catalog update adds the other seven shipped names at their shipped colors and weights; `Bug`, `bug`, all other existing definitions and every attachment keep their values; the board and project configuration are unchanged
- **AND** running the command again when every exact name exists succeeds without replacing or rewriting the catalog

#### Scenario: Missing, valid empty and broken catalogs are distinct

- **WHEN** `team board label add-starters` runs separately with a missing catalog, a valid empty catalog and a malformed or unreadable catalog in initialized projects
- **THEN** it creates all eight definitions and no attachments in the first two cases; in the last case it reports the read failure and does not change the catalog

### Requirement: Project label definition commands can report a structured outcome

The `team board label define|edit|delete|add-starters` commands SHALL offer an opt-in `--json` result from the same command and write path as their default output. The result MUST distinguish confirmed success, definite refusal and an unconfirmed write. This does not redefine `Project labels are managed by name beside the board`; default output, exit status and `label ls` remain unchanged.

#### Scenario: Opting into a result does not opt into a different write

- **GIVEN** an accepted project-label catalog and a task that uses one of its definitions
- **WHEN** a definition is saved, a duplicate name or invalid field is submitted, an edit names a now absent label, or an in-use definition is deleted, each with `--json`
- **THEN** stdout yields one UTF-8 object with `result` equal to `ok` on confirmed success or `rejected` on a definite refusal, with `reason` equal to `duplicate`, `invalid_field`, `not_found`, `in_use`, `read_failed` or `not_written` as applicable; `invalid_field` supplies `field` (`name`, `color` or `weight`), and `in_use` supplies a `task_ids` array of blocking task IDs as strings
- **AND** the existing exit status still agrees with success or failure, and the bytes resulting from each operation agree with the same operation without `--json`; consumers need not parse a diagnostic sentence or split a list of IDs from that sentence

#### Scenario: Unconfirmed publication is not a definite refusal

- **WHEN** a write using `--json` has replaced the catalog but cannot confirm persistence
- **THEN** it gives a nonzero status and `result: "unconfirmed"` without claiming that the prior bytes were restored; a separate `label ls` can report what is currently visible without converting the earlier attempt into a confirmed success

#### Scenario: The batch uses the existing structured outcome

- **WHEN** `team board label add-starters --json` runs with missing names, with every name present, with an unreadable catalog, and in separate attempts when publication fails before replacement or cannot be confirmed after replacement
- **THEN** the first two return zero and `result: "ok"`; the read failure and definite write refusal return nonzero and `result: "rejected"` with `read_failed` or `not_written` respectively and no project catalog change; the unconfirmed publication returns nonzero and `result: "unconfirmed"`
- **AND** a separate catalog read reports what is currently visible, without reclassifying an unconfirmed write as a success
