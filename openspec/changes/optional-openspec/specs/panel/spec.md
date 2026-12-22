## ADDED Requirements

### Requirement: Brief project summaries read existing material without invoking OpenSpec

In a brief project, Pulse SHALL obtain change and spec summaries without executing the OpenSpec CLI, preserving existing directory fallback, detail access boundaries, historical evidence and normal task visibility. It MUST NOT create a spec root or infer an assignment from historical material.

#### Scenario: Both summary sources respect the project choice

- **GIVEN** an executable OpenSpec command that records invocations and readable existing spec and change files
- **WHEN** both summary sources are freshly read in a brief project
- **THEN** the directory data and permitted details remain readable without any CLI invocation or file change; explicit change status remains available
- **AND** without either directory the ordinary task board remains usable and neither source creates data or calls the CLI
- **AND** in an OpenSpec project with the same readable directories the existing CLI-first and directory fallback behavior remains, including with warning-only diagnostics
