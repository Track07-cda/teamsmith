## Why

Pulse's agent table says “在跑 / running” when it has found a live agent process. The same label covers an open Pi waiting for input and a Pi handling a request. Detached checks can still be running after the request or agent has ended. A label change alone would not answer which agent is working; the user selected separate, evidence-based readings.

## What Changes

- Show the known work state of the current worker session, or just that the session is open if its activity cannot be confirmed.
- Show verified background work independently in the same row, including after the session exits. An unverified job does not contribute.
- Preserve the process state, exit/death evidence, and existing activity column. Keep the same layout and refresh entry; do not add a clock, service, configuration switch or history.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `panel`: Worker session work and verified background work in the agent table; the activity column remains a separate reading.

## Impact

The existing Pi background-job extension publishes a current value for the display; the existing agents reader and panel bundle consume it. Reuse existing background job evidence. Do not change launching or resuming a worker or PM, capacity and model counts, message delivery, job control, task state, patrol scheduling, standby or other projects. Only this plan is delivered now; implementation and a private real-Pi check require the subsequent authorized phases.
