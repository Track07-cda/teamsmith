## MODIFIED Requirements

### Requirement: Project settings manage the current project's task label definitions

Task labels SHALL open a project-local definition list with name, color and weight. Users SHALL be able to add and edit a definition with one save, cancel without writing, delete only after a separate confirmation, and add missing starter labels from the list. The view MUST use the same reads, identity and writes as `team board label`, not a board card's displayed data.

#### Scenario: The first label can be saved from a normal form

- **GIVEN** the current project's catalog is absent or valid and empty
- **WHEN** Task labels is opened and a user fills Name, chooses a named color and saves Weight as an integer, initially zero
- **THEN** opening the empty list neither prefills nor writes labels; the saved row shows the exact name, the named color with a swatch and its weight; listing definitions through the CLI for that project shows that same row
- **AND** no field asks for a color code, configuration expression, path or command

#### Scenario: Editing one field preserves unedited fields and existing links

- **GIVEN** a definition with a custom color and an existing task association
- **WHEN** its weight alone is changed to an integer such as `-9007199254740993`, or separately its name alone is changed
- **THEN** only the changed field is submitted with its full value, the exact decimal and original custom color survive, and the association still refers to the edited definition under its current name
- **AND** a custom color has text and a keep-current choice; opening and leaving the color picker without a choice does not modify the draft color; a name with spaces, a leading dash or non-ASCII text is passed literally

#### Scenario: Cancel and refused deletion do not change current definitions

- **GIVEN** a label in use and another unused label
- **WHEN** an edit is changed and cancelled, deletion of the in-use label is confirmed, then deletion of the unused label is confirmed
- **THEN** after cancellation the list reads the current catalog and reopening has no cancelled draft; in-use deletion reports the refusal and its blocking IDs, shows fresh definitions and removes no association or definition; only the confirmed deletion of the unused label succeeds
- **AND** duplicate names and invalid fields show the command's reason in ordinary words, keep the entered draft for correction and do not show a save receipt

#### Scenario: A failed catalog read is not an empty project

- **WHEN** opening or reloading the list fails to read the catalog, or reading back after a refusal fails
- **THEN** the view reports that it could not read labels rather than showing No labels yet or offering a write on an assumed empty catalog; any rejected draft remains separate from the current catalog

#### Scenario: The console does not automatically retry an unconfirmed write

- **WHEN** the write cannot be confirmed, including a missing or invalid command result after launch
- **THEN** the form shows that the outcome is unconfirmed, not that the change succeeded or that nothing changed, keeps the draft and separately reads the catalog to show what is now visible
- **AND** it makes no automatic or blind repeat write; a further write requires a fresh read and a new explicit decision with the current values available

#### Scenario: The board observes the completed edit rather than a read already in flight

- **GIVEN** a board read started before a successful definition edit and has not yet completed
- **WHEN** the console finishes the save and returns to the board or selects priority
- **THEN** the labels list and interactive board use reads started after that write, not the earlier sample as the post-save result
- **AND** if a read fails, the console identifies the refresh failure rather than presenting old data as current; the board still defaults to recent updates, explicit priority still uses the existing weights and original-row tie-break, and task times do not change

#### Scenario: Label controls work within the settings stack in either language

- **GIVEN** a narrow terminal and the setting opened by keyboard or mouse in either supported language
- **WHEN** the user selects a row, uses the fields and color picker, and returns from the list
- **THEN** text identifies the actions and colors, controls remain reachable, and the active list or picker, not the view behind it, receives its keys, clicks and scroll
- **AND** returning restores the Task labels entry and then the original settings overlay position; no label entry is available on the top-level pages or in machine output

#### Scenario: Common labels are added only from the Task labels list

- **GIVEN** the existing project's Task labels list has a readable catalog with a custom exact-name starter and a task association
- **WHEN** the list is opened and reloaded, and then the user activates `添加常用标签` / `Add common labels`
- **THEN** neither read writes; the activation invokes one `team board label add-starters --json` write for that project and separately reads back the definitions, showing the missing names added and the existing definition and association unchanged
- **AND** the action is available in the list in both supported languages, including for a missing or valid empty catalog, not on the top-level Project settings page, and existing names can still be edited or deleted
- **AND** an unreadable catalog is not treated as empty; a refusal or an unconfirmed result is not shown as success or retried automatically, and a separate read shows what is currently visible or reports a read failure
