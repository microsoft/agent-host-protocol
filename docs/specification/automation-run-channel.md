# Automation Run Channel

<StabilityIndex level="1.0" />

The automation-run channel represents one task-level execution of an
automation. A local run commonly links one session; hosted authorities may link
multiple attempts or workers.

## URI

```text
ahp-automation-run:/<id>
```

## State

`AutomationRunState` contains an immutable `origin` describing manual or
trigger provenance, a discriminated lifecycle, an ordered session catalogue,
and an optional primary session.

Linked `ahp-session:` and `ahp-chat:` channels remain authoritative for
conversation, tool-call, input-request, changeset, and per-session state.

## Lifecycle

```mermaid
stateDiagram-v2
  [*] --> pending
  pending --> running
  pending --> failed
  pending --> cancelled
  running --> completed
  running --> failed
  running --> cancelled
```

The run remains `running` while its work in linked sessions awaits interaction. Their
`SessionSummary.status` and `SessionState.inputNeeded` fields remain
authoritative for attention state and response routing.

When a run sends its message to an existing session (a `previousSession` or
`chat` target), its lifecycle follows its own queued message: the run is
`pending` while the message waits, `running` once a turn starts from it, and
ends with that turn's outcome. Withdrawing the queued message cancels the run, and cancelling the run
never affects other turns in the session.

When `InitializeResult.automations.runCancellation` is present, clients may
dispatch `automationRun/cancelRequested` for `pending` or `running` runs.
Terminal runs cannot be cancelled, and the host revalidates lifecycle when it
receives the request.

## Timeouts

Hosts advertising `InitializeResult.automations.timeouts` MUST enforce the
settings captured from the definition when the run was created:

- **Input limit:** `inputMinutes` measures a continuous wait for a person.
  The clock starts when the run's own work first has an outstanding
  `chatInput`, `toolConfirmation`, or `toolAuthentication` request, as
  represented in `SessionState.inputNeeded`. It resets only when no qualifying
  requests remain across the run's work. Adding another request or resolving
  only some of them MUST NOT restart the clock. `0` expires immediately when
  a qualifying request appears.
- **Overall run limit:** `runMinutes` measures elapsed time from the first
  `startedAt`. Time in `pending`, including queued-message time before
  execution, does not count. All time after starting counts, including input
  waits and client-side tool execution.

Requests belonging to unrelated work in a shared session MUST NOT count
toward the input limit. `toolClientExecution` is delegated work, not a request
for a person; only the overall run limit bounds it.

The host MUST persist deadlines so disconnects and host restarts do not reset
either clock. If a deadline passes while the host is stopped, it MUST enforce
the expiry before resuming the run's work. No new public deadline or duplicate
input-needed state is required.

When either deadline expires on a non-terminal run, the host MUST cancel only
that run's outstanding work, including its active turns and queued messages.
It MUST NOT cancel unrelated work in a shared session or answer, approve, or
decline requests on the user's behalf.

The host MUST publish `automationRun/lifecycleChanged` with status `cancelled`,
`completedAt`, and reason `inputTimeout` or `runTimeout`, and update the
catalogue's retained run summary accordingly. This outcome comes from the
host, not from the cancelled agent. Timeout cancellation does not require a
client `cancelRequested` action or the `runCancellation` capability.

The host sequences completion and expiry: an already-terminal run MUST NOT
be overwritten by a timeout. If both deadlines expire together, the host
records the timeout it processes first. Existing cancellations may omit
`reason`; clients MUST preserve unknown future reason values.

## Actions

- `automationRun/lifecycleChanged`
- `automationRun/sessionSet`
- `automationRun/sessionRemoved`
- `automationRun/primarySessionChanged`
- `automationRun/cancelRequested`

Only `cancelRequested` is client-dispatchable. It is a side-effect request; the
durable result arrives through `lifecycleChanged`.

## Reconciliation

The host persists a run before external side effects and records each session
URI before sending the run's message to it. Retrying `runAutomation` with the same
request ID returns the existing run URI.
