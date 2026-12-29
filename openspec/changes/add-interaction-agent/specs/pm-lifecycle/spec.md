## ADDED Requirements

### Requirement: Interaction stays separate from PM and worker launches

The interaction entry SHALL identify its project, role, live instance, session and complete model independently, and distinguish local readiness from a verified link to the intended PM. It MUST NOT become a worker, occupy a worker admission place, impersonate the PM or inherit either role's tools or automatic reporting.

#### Scenario: Two opens and an old PM
- **WHEN** the same project opens interaction concurrently with a manually started, starting, old or unsupported PM
- **THEN** at most one interaction instance owns the conversation; a name, PID or PM liveness alone never reports a connected peer, replaces an occupant, changes PM startup or resumes workers
- **AND** until a matching PM actually connects, the user can distinguish local discussion from a pending request and see how to connect without interrupting ongoing work; a failed start does not replace the last good session identity

#### Scenario: No role exchange on restart
- **WHEN** the PM continues normally or starts fresh after the last activity was private discussion, or interaction reopens after a model suffix change, missing history, stale registration or foreign project match
- **THEN** the PM never resumes private discussion and interaction never selects a merely recent session; exact matches can continue, otherwise the user sees the mismatch and can make a distinct fresh start retaining valid handover and history
- **AND** late shutdown or reply from a previous instance cannot retire the current owner or acknowledge on its behalf; incompatible participants or an unverified handover leave affected steps pending, not restarted by a fallback to older commands, without blocking direct PM contact or independent work

#### Scenario: Actual access matches the role
- **WHEN** interaction starts, reloads or changes session, including where local extensions or context would normally supply project files and commands
- **THEN** only its own authorized context and directed exchange are available to the model; arbitrary reads, commands, other recipients, worker notices, PM reminder and key-reply tools are absent; unverified isolation prevents model use rather than relying on instructions
- **AND** worker discovery, same-name targeting, ordinary draft delivery, queued traffic, teardown and PM diagnostics do not read, type into, count as a worker or terminate this private conversation
