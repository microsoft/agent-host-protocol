# Automations

Automations are durable, host-owned definitions that start or continue agent
sessions manually or in response to recurring schedules and external events.
They let multiple AHP clients share one catalogue, scheduler, execution claim,
and run history instead of each client maintaining a local copy.

## Key design points

- **The host is the single writable authority.** It persists definitions,
  evaluates triggers, claims occurrences, creates runs, and records history.
- **Definitions and executions have separate channels.** The
  `ahp-automations://` catalogue channel owns every reusable definition; each
  `ahp-automation-run:` channel owns one task-level execution.
- **Sessions remain ordinary AHP sessions.** A run may link one or more
  `ahp-session:` channels, which remain authoritative for transcripts, tool
  calls, confirmations, changesets, and per-session lifecycle.
- **Automatic execution never belongs to the client.** A client may render,
  edit, run, and cancel automations, but it does not run a fallback scheduler
  after an uncertain host response.
- **Capabilities and per-automation operations are distinct.** Initialize
  capabilities say what a host implementation supports. An automation's
  `operations` say which definition controls are allowed for that catalogue
  entry.

## Negotiating support

A host advertises automation support in `InitializeResult.automations`:

```typescript
AutomationCapabilities {
  create?: {}
  schedules?: {
    minIntervalMinutes?: number
  }
  oneTime?: {}
  runCancellation?: {}
  runHistoryLimit?: number
  customizations?: {}
  targets?: {
    previousSession?: {}
    chat?: {}
  }
  execution?: {
    unattended: boolean
  }
  timeouts?: {
    maxRunMinutes?: number
  }
}
```

If `automations` is absent, the client treats the authority as having no
automation catalogue.

An empty `automations` object advertises the baseline catalogue. Additional
fields describe optional features and restrictions; clients use each
automation's `operations` to determine which definition actions are currently
allowed.

`create`, `oneTime`, `runCancellation`, and `customizations` are presence capabilities: an empty object means
the feature is supported, and absence means it is not. The object shape leaves
room for future feature-specific options without changing capability detection.

`targets` describes the [run targets](#run-targets) a definition may use.
`newSession` is always supported. `targets.previousSession` and
`targets.chat` are presence capabilities for the `previousSession` and `chat`
targets; clients shouldn't author those targets without them. When `targets`
is absent, every run creates a session.

### Unattended execution

`execution.unattended` describes the host, not an individual automation:

- `true`: automatic runs can start with no client connected.
- `false`: starting automatic runs requires a connected client authenticated
  for the run's required resources. Without one, recurring and one-time
  occurrences follow their misfire policy; other triggered runs wait in
  `pending`.
- `execution` absent: the requirement is unspecified, preserving older hosts'
  behavior.

Clients should warn users when they add automatic triggers on a host that
advertises `false`. Neither value grants credentials or permissions.
`true` does not promise that a run will finish without a person or
client-provided tools. Losing the last client does not itself cancel an
already-running automation.

`timeouts` separately advertises enforcement of both [timeout settings](#timeouts).
A host can support timeouts regardless of its unattended execution support.

## Resource model

```mermaid
flowchart TD
  R["ahp-root:// capabilities"] --> C["ahp-automations:// catalogue"]
  C --> A["AutomationEntry identified by ahp-automation:/&lt;id&gt;"]
  A --> RS["newest-first run summaries"]
  RS --> AR["ahp-automation-run:/&lt;id&gt;"]
  AR --> S1["ahp-session:/&lt;id&gt;"]
  AR --> S2["ahp-session:/&lt;id&gt;"]
```

The resource layers answer different questions:

| Resource | Owns |
| --- | --- |
| `ahp-root://` | Automation capability negotiation |
| `ahp-automations://` | Full states for every visible automation |
| `ahp-automation:/<id>` | Stable command and relationship identifier for one catalogue entry; it is not independently subscribable |
| `ahp-automation-run:` | Execution provenance, lifecycle, linked sessions, and cancellation |
| `ahp-session:` / `ahp-chat:` | Conversation, tools, confirmations, input requests, changesets, and session-specific state |

## Catalogue and subscriptions

When `InitializeResult.automations` is present, clients subscribe to
`ahp-automations://`. The snapshot contains the complete catalogue:

```typescript
AutomationState {
  entries: AutomationEntry[]
}
```

The host keeps the catalogue synchronized with full-entry actions:

| Action | Meaning |
| --- | --- |
| `automation/createRequested` | Ask the host to persist a complete definition at a client-chosen resource. |
| `automation/updateRequested` | Ask the host to apply a definition patch in action order. |
| `automation/set` | Add or replace one complete `AutomationEntry`, keyed by `resource`. |
| `automation/removed` | Permanently delete the entry identified by `resource`; clients may dispatch this while `remove` is advertised. |

These are ordinary ordered AHP actions. After reconnect, the host either replays
missed catalogue actions or returns a fresh snapshot; clients do not issue a
special list command. The `ahp-automation:/<id>` value on each entry identifies
the target of mutation commands and relationships but is not a separate
subscription.

## Definitions

An `AutomationDefinition` is the durable, editable part of an automation:

```typescript
AutomationDefinition {
  title: string
  message: Message
  session: AutomationSessionTemplate
  enabled: boolean
  triggers: AutomationTrigger[]
  disableConditions?: AutomationDisableCondition[]
  _meta?: Record<string, unknown>
  target?: AutomationTarget
  timeouts?: AutomationTimeouts
}
```

`message` is the message each run sends (see [Run targets](#run-targets)). Its
origin must be `automation`, allowing clients to distinguish the generated turn
from direct user input. The definition does not carry credentials,
confirmation decisions, or durable permission grants.

### Timeouts

When `automations.timeouts` is present, each definition may set limits in
**whole minutes**:

```typescript
AutomationTimeouts {
  inputMinutes?: number // >= 0; 0 cancels immediately when input is needed
  runMinutes?: number   // >= 1; counted from execution start, not admission
}
```

For example, `timeouts: { inputMinutes: 5, runMinutes: 30 }` allows up to five
continuous minutes waiting for a person and thirty minutes of elapsed run time.
Both limits apply to manual and automatic runs. The host captures the effective
settings when it creates a run; editing the definition affects future runs,
not runs already pending or running.

An update replaces the whole `timeouts` object. Omit it to leave settings
unchanged, send `{}` to clear both definition-imposed limits, or send only
`{ runMinutes: 30 }` to keep that limit and remove the input limit. Preserve
unknown members when reading, editing, and replacing this object.

The host may shorten a requested run limit to its own maximum, optionally
advertised as `automations.timeouts.maxRunMinutes`. It publishes the effective
limit in the stored definition so all clients see it. An omitted setting
imposes no limit from the definition; it does not disable host policy.

On either timeout the host cancels the run's work and records a **cancelled**
outcome, with reason `inputTimeout` or `runTimeout`. It never answers input
requests on the user's behalf. See [timeout enforcement](/specification/automation-run-channel#timeouts)
for clocks, restart behavior, and cancellation scope.

### Session template

The session template selects the context used to create a session for a
run:

```typescript
AutomationSessionTemplate {
  provider?: string
  model?: ModelSelection
  agent?: AgentSelection
  workingDirectories?: URI[]
  config?: Record<string, unknown>
  customizations?: ClientPluginCustomization[]
}
```

Omitting `provider` uses the host's default provider. Omitting
`workingDirectories` creates a workspace-less session. The host revalidates
the provider, directories, and configuration every time it creates a session,
and the model and agent for every run's message, because availability and
policy may have changed since the definition was saved.

After a run creates a session, that session's `SessionState.workingDirectories`
is authoritative for the directories it actually uses. This keeps per-run
workspace preparation out of the durable automation definition and catalogue.

### Customizations

A client usually contributes plugins (skills, agents, prompts, rules, and so
on) to a session as an [active client](./customizations.md#client-published-plugins).
That doesn't work for automations: runs typically start when no client is
connected, so there is no active client to read the plugins from. The session
template instead lists the plugins each run should get, in the same
`ClientPluginCustomization` shape clients publish with
`session/activeClientSet`. Hosts that support this advertise
`automations.customizations`.

The host captures a copy of each plugin when the definition is saved, not
when a run starts:

```mermaid
sequenceDiagram
    participant Client
    participant Host

    Client->>Host: automation/createRequested (session.customizations)
    Host->>Client: resourceList / resourceRead (virtual://…)
    Client-->>Host: plugin contents
    Note over Host: stores a host-owned copy
    Host->>Client: automation/set (entry.customizations)
    Note over Host: later, with no client connected
    Host->>Host: run session gets the copied plugins
```

- On `automation/createRequested` or `automation/updateRequested`, the host
  captures every entry that is new or whose `uri` or `nonce` changed, reading
  client-served URIs from the dispatching client. If any capture fails, the
  host rejects the whole action.
- Entries whose `id`, `uri`, and `nonce` are unchanged keep their existing
  copy. A client that can't serve a plugin can still edit the rest of the
  definition by re-submitting the template it received.
- `AutomationEntry.customizations` reports the host-owned copies, matched to
  template entries by `id`. Each copy has a host `uri` that clients can browse,
  plus `children` and `load` describing what the host found.
- Every session a run creates receives the copies in `SessionState.customizations`
  without a `clientId`, using the template entry's enablement.
- To pick up local changes, a client compares its current `nonce` with the
  template entry and re-submits the entry with the new `nonce`. Hosts never
  refresh copies on their own, so unattended runs use exactly what the user
  saved.
- Copies are per automation. Hosts may store identical copies (same `uri`
  and `nonce`) once and share them between automations.

### Enabled state

`enabled` controls automatic triggers only. A disabled automation can still be
started manually when its state advertises the `run` operation. This allows a
user to pause scheduling without losing the definition or its ability to run
on demand.

### Run targets

`target` decides where each run sends `message`:

```typescript
AutomationTarget =
  | { kind: 'newSession' }       // default: each run creates a session
  | { kind: 'previousSession' }  // each run continues the previous run's session
  | { kind: 'chat', session: URI, chat: URI }  // each run sends to one chat
```

`AutomationTargetKind` is non-exhaustive, and later protocol versions may add
kinds. Clients author `previousSession` or `chat` only when the host
advertises `automations.targets.previousSession` or
`automations.targets.chat`. An update that omits `target` leaves it
unchanged; `{ kind: 'newSession' }` resets it.

#### Continuing the previous session

With `previousSession`, a recurring automation keeps one conversation, such as
a daily report that builds on yesterday's.

The previous run's session is the `primarySession` of the most recently
created earlier run of the automation that has one, even if that run was
pruned from history. The host decides whether that session is still usable. A
session that was removed or archived, that has no default chat, or that the
automation may no longer drive, is never usable, so archiving the session
starts the conversation over. The host may also start over when the session
can't honor the current template, for example after the user changes the
agent provider or working directories. When there is no usable session, the
run creates one from the template, and later runs continue that session.

The host resolves targets and starts turns in run creation order. When runs
overlap, a later run continues the session an earlier run is still creating,
rather than creating another.

```mermaid
sequenceDiagram
    participant Host
    participant Run as ahp-automation-run:/run-2
    participant Chat as default chat of session S

    Note over Host: run-1 created session S
    Host->>Run: automationRun/sessionSet (S), primarySessionChanged (S)
    Host->>Chat: chat/pendingMessageSet (kind: queued, message)
    Note over Run: pending while the message waits
    Host->>Chat: chat/turnStarted (from the queued message)
    Host->>Run: automationRun/lifecycleChanged (running)
    Host->>Chat: chat/turnComplete
    Host->>Run: automationRun/lifecycleChanged (completed)
```

When a run reuses a session, the host:

- links the session to the run with `automationRun/sessionSet` and makes it
  the run's `primarySession` before delivering the message;
- adds `message` to the session's `defaultChat` as a **queued** pending
  message. It never steers an active turn: a busy chat starts it after the
  current turn, and an idle chat starts it right away;
- doesn't reapply the session template, so the session keeps its agent
  provider, configuration, and working directories. The template's `model`
  and `agent` still apply to the queued message, as for every run, unless the
  message sets its own. The host may update the session's copies of the
  automation's [customizations](#customizations).

The run's lifecycle follows its own message, not the rest of the session:

- It stays `pending` while its message waits in the queue, and becomes
  `running` when a turn starts from that message.
- It becomes `completed`, `failed`, or `cancelled` when that turn completes,
  errors, or is cancelled.
- If its queued message is withdrawn without a turn starting from it, the run
  is `cancelled`.
- Cancelling the run removes its queued message, or cancels its turn if the
  turn has started. It never affects other turns in the session.
- If the session becomes unusable before a turn starts from the message, the
  host removes the queued message, if its chat still exists, and the run
  fails.

Several runs may link the same session. The session's `origin` keeps recording
the run that created it.

#### Sending to a chat

With `chat`, every run sends `message` to one existing chat, such as the
conversation in which a user asked for an hourly check on a deployment.

The host rejects a create or update whose chat doesn't exist or that the
automation may not drive. When it accepts one, it sets `session` to the session
that currently owns the chat, replacing any submitted value, so clients can't
write back an outdated session. When the chat moves to another session, the
host updates `session` and publishes the definition with `automation/set`.

Each run delivers its message as a `previousSession` run does when it reuses a
session, with the same run lifecycle: the host links the session to the run,
makes it the `primarySession`, and queues `message` in the chat. Unlike
`previousSession`, a `chat` run never creates a session:

- The host applies only the template's `model` and `agent`, to the queued
  message. It doesn't change the session's agent provider, configuration,
  working directories, or customizations, because the automation doesn't own
  that session.
- If the chat no longer exists, or the automation may no longer drive it, the
  run fails. When that happens after the message was queued, the host first
  removes the queued message, if the chat still exists.

## Triggers

An empty `triggers` list means manual-only. Automatic triggers are portable
schedules, one-time triggers, or host-defined events.

Each trigger has an `id` that is unique and stable within its definition. Runs
created automatically record that id in `AutomationTriggeredRunOrigin`, so
clients can explain why the run exists even if they do not understand the
trigger's configuration.

### Scheduled triggers

A scheduled trigger contains a five-field AHP cron expression and an IANA time
zone:

```typescript
AutomationScheduleTrigger {
  id: string
  kind: 'schedule'
  schedule: {
    expression: string
    timeZone: string
  }
  misfirePolicy?: 'skip' | 'runOnce'
}
```

The expression has exactly five whitespace-separated fields:

```text
minute hour day-of-month month day-of-week
```

| Field | Allowed values |
| --- | --- |
| minute | `0`–`59` |
| hour | `0`–`23` |
| day of month | `1`–`31` |
| month | `1`–`12` or the case-insensitive names `JAN`–`DEC` |
| day of week | `0`–`7` or the case-insensitive names `SUN`–`SAT`; both `0` and `7` mean Sunday |

Each field supports:

- `*` for every value;
- one value, such as `9` or `MON`;
- an inclusive range, such as `1-5` or `MON-FRI`;
- a comma-separated list of values or ranges, such as `1,3,8-10`; and
- a positive step on `*` or a range, such as `*/15` or `1-30/2`.

AHP does not support a seconds field, a year field, macros such as `@daily`, or
Quartz extensions such as `?`, `L`, `W`, and `#`.

Minute, hour, and month must all match. If both day-of-month and day-of-week
are restricted (not `*`), the occurrence matches when **either** day field
matches, following Unix cron behavior.

Examples:

| Desired schedule | Expression |
| --- | --- |
| Every hour | `0 * * * *` |
| Every day at 09:30 | `30 9 * * *` |
| Every weekday at 09:30 | `30 9 * * MON-FRI` |
| Midnight on the 1st and 15th | `0 0 1,15 * *` |
| Every 15 minutes | `*/15 * * * *` |

The host evaluates the fields against local calendar time in `timeZone`. A
nonexistent local minute during a daylight-saving transition produces no
occurrence; a repeated local minute represents each matching instant. Clients
that preview schedules apply these same portable evaluation rules. The host's
`nextRunAt` projection is authoritative after the automation is persisted.

When `AutomationCapabilities.schedules.minIntervalMinutes` is present, the
host rejects schedules that can produce consecutive occurrences more
frequently than that limit. Without it, the cron format's one-minute resolution
is the only interval restriction.

### Misfires

A misfire is a scheduled occurrence that happens while automatic execution is
unavailable, for example while the host's scheduler is stopped:

| Policy | Behavior |
| --- | --- |
| `skip` | Discard missed occurrences and wait for the next future occurrence. |
| `runOnce` | Start at most one catch-up run when execution becomes available, regardless of how many occurrences were missed. |

Omitting `misfirePolicy` is equivalent to `runOnce`. A catch-up run records
`origin.catchUp: true` and the original `scheduledFor` timestamp.

### One-time triggers

When `AutomationCapabilities.oneTime` is present, a definition may contain a
trigger that starts one run at a fixed time:

```typescript
AutomationOneTimeTrigger {
  id: string
  kind: 'oneTime'
  runAt: string // ISO 8601
  misfirePolicy?: 'skip' | 'runOnce'
}
```

The trigger fires at most once for a given `runAt`. Updating `runAt` moves the
occurrence to the new time; the previous time no longer fires. `misfirePolicy` applies as it does for scheduled triggers
when `runAt` passes while automatic execution is unavailable. The run records
`runAt` as `origin.scheduledFor`.

### Event triggers

Event triggers are defined by the host rather than standardized by AHP. A
GitHub-aware host service might expose events such as pull-request creation;
another host may expose no event triggers.

While creating or editing a trigger, clients discover the currently available
event types with `listAutomationTriggerDefinitions`, passing the prospective
provider, working directories, and resolved session configuration. The host
returns:

```typescript
AutomationTriggerDefinition {
  type: string
  title: string
  description?: string
  events: {
    id: string
    title: string
    description?: string
  }[]
  configSchema?: ConfigSchema
}
```

The durable trigger stores the selected type and its human-readable metadata,
the selected event descriptors, and schema-defined configuration:

```typescript
AutomationEventTrigger {
  id: string
  kind: 'event'
  type: string
  title: string
  description?: string
  events: {
    id: string
    title: string
    description?: string
  }[]
  config?: Record<string, unknown>
}
```

Routine catalogue rendering does not repeat that potentially expensive
contextual discovery because the trigger is self-contained. The `type` and
event `id` values carry its semantics. The titles and descriptions are
last-known display metadata and do not prove that the trigger or event is
currently available.

When accepting a create request, a trigger replacement, or a session-context
change, the host validates affected semantic ids and configuration against
current discovery, normalizes the titles and descriptions, and publishes the
authoritative definition through `automation/set`. An unrelated update
preserves the saved trigger as a whole, including its labels.

Clients call `listAutomationTriggerDefinitions` when editing and use that
current result for availability, selectable events, configuration schema,
validation, and current editing labels. If an existing trigger later disappears
from discovery, its saved descriptors still keep the catalogue readable.

Unknown configuration entries must survive client edits. Event provenance
recorded on a run must contain no secrets; it is descriptive context, not a
payload clients should replay.

## Disable conditions

A definition may stop itself automatically through the optional
`disableConditions` array. Each element is an `AutomationDisableCondition`
discriminated union:

- `{ kind: "afterRuns", max }` — stop after a fixed number of **scheduled**
  runs (`max` is a positive integer).
- `{ kind: "afterDate", date }` — stop once the ISO 8601 `date`
  passes.

Conditions combine with **logical OR**: meeting any condition disables automatic
scheduling. For example, `[ { kind: "afterRuns", max: 3 },
{ kind: "afterDate", date: "2026-10-01T00:00:00Z" } ]` stops after three
scheduled runs or when the date passes, whichever happens first. Order does not
matter. Each kind may appear **at most once**; hosts MUST reject create and
update requests with duplicate kinds, even if their values are identical.
An absent field or an empty array means there are no automatic disable
conditions; neither overrides `enabled` or the configured triggers.

Conditions govern only runs created by automatic triggers. Manual runs via
`runAutomation` never consume an `afterRuns` allowance and are never blocked by
either condition — a host continues to advertise the `run` operation even after
the automation has stopped scheduling, exactly as it does for a disabled
automation.

For an `afterRuns` condition the host owns usage through the authoritative
`AutomationEntry.runCount`. It is the count for the **current
allowance**, not a lifetime total, and it is not reconstructed from the bounded
`runs` window. The host increments it atomically when it admits a scheduled run,
so a slot is spent even if that run is later cancelled or fails before startup.
Catch-up runs are scheduled runs and consume the allowance; manual runs do not.
Clients display remaining allowance as `max - runCount` and never
keep their own count.

Meeting any condition sets `enabled` to `false`,
while the definition retains its `disableConditions`. An `afterDate` condition
stays in the definition after it passes, and clients should warn before re-enabling. For an
`afterRuns` condition, the allowance resets — the host sets `runCount`
back to `0` — in exactly two cases:

- a disabled→enabled transition (`enabled` changes from `false` to `true`), and
- adding an `afterRuns` condition when none was present, including alongside an
  existing `afterDate` condition.

Editing an `afterRuns` condition while enabled preserves usage: with two of
three runs spent, raising `max` to five leaves three remaining. Changing,
adding, or removing only the `afterDate` condition preserves that count, as
does reordering the conditions. Removing `afterRuns` makes
`runCount` absent. Other edits that do not change `enabled` never reset
the count.

Edit conditions through `automation/updateRequested`, using the existing
full-array replacement semantics of `AutomationDefinitionPatch`:

| `changes` content | Effect |
| --- | --- |
| Omit `disableConditions` | Leave current conditions unchanged. |
| `disableConditions: []` | Remove all disable conditions. |
| `disableConditions: [...]` | Replace all conditions with the supplied array. |

To keep an existing condition while editing another, include both in the
replacement array. `null` is not a clear value. Clearing the conditions does
not itself re-enable an automation; change `enabled` explicitly to do that.
Create and update requests containing duplicate kinds are rejected without
changing the definition or scheduled-run count.

## Creating, updating, and removing

| Action | Purpose |
| --- | --- |
| `automation/createRequested` | Persist a complete definition at a client-chosen `ahp-automation:/<id>` resource. |
| `automation/updateRequested` | Replace selected editable fields in action order. |
| `automation/removed` | Permanently remove a definition when removal is currently allowed. |

Create and update requests are side-effect-only. They leave catalogue state
unchanged until the host validates and persists the mutation, then publishes
the authoritative full state through `automation/set`.

```typescript
{
  channel: 'ahp-automations://'
  clientSeq: 7
  action: {
    type: 'automation/updateRequested'
    resource: 'ahp-automation:/triage'
    changes: {
      enabled: false
    }
  }
}
```

The host evaluates the patch against its current authoritative definition in
action order. Omitted fields remain unchanged, so concurrent patches to
different fields compose. Supplied arrays and objects replace their fields in
full rather than merging recursively. When accepted actions replace the same
field, the later action in server order wins. The host rejects actions that are
unauthorized, no longer permitted, or invalid for the current definition.

Runtime-decoder clients preserve unknown members on `message`, `session`,
`triggers`, `disableConditions`, and `target`, including nested objects and shared types
annotated `@preserveUnknownMembers`. Editors should modify decoded values (or
copy them with their preserved members), not rebuild replacements from known
fields alone, so they do not erase fields added by newer protocol versions.

To permanently remove an automation, a client dispatches
`automation/removed` on `ahp-automations://`:

```typescript
{
  channel: 'ahp-automations://'
  clientSeq: 8
  action: {
    type: 'automation/removed'
    resource: 'ahp-automation:/triage'
  }
}
```

The client checks that the automation advertises `remove` and may remove it
optimistically. The host revalidates permission and current operation
availability. If the host rejects the action, `ActionEnvelope.rejectionReason`
causes the originating client to restore its prediction; accepted removals are
permanent and ordered for every catalogue subscriber. Removing an unknown
resource is a no-op.

## Runs

`runAutomation` starts a manual run and returns its
`ahp-automation-run:` URI as `resource`:

```typescript
{
  channel: 'ahp-automations://'
  automation: 'ahp-automation:/triage'
  requestId: 'client-generated-idempotency-key'
}

// result
{
  resource: 'ahp-automation-run:/run-123'
}
```

`requestId` is durable. Retrying with the same automation and request id
returns the existing run URI, including after reconnect or an uncertain
response. The host persists the run record before creating sessions or sending
the first message.

### Run lifecycle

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

`completed`, `failed`, and `cancelled` are terminal. `failed.startedAt` and
`cancelled.startedAt` are optional because validation, workspace preparation,
or cancellation may finish before execution begins.

The run remains `running` while its work in a linked session awaits user input,
confirmation, authentication, or client-side tool execution. Linked
`SessionSummary.status` values provide lightweight attention state, and
`SessionState.inputNeeded` contains the actionable requests. The run channel
does not duplicate that interaction state.

### Linked sessions

A run's `sessions` list may contain one local attempt, several retries,
parallel workers, or a session continued from an earlier run (see
[Run targets](#run-targets)). `primarySession` tells clients which one to open
first.

Every automation-created session records:

```typescript
origin: {
  kind: 'automation'
  automation: URI
  run: URI
}
```

This provenance survives persistence and allows navigation in both directions.
The run channel does not duplicate session transcript or tool state.

### Cancellation

Cancellation is available when
`InitializeResult.automations.runCancellation` is present and the run lifecycle
is `pending` or `running`. Terminal runs cannot be cancelled.

The client dispatches `automationRun/cancelRequested`. This action is
side-effect-only and does not optimistically change lifecycle. The host
revalidates that the run is still non-terminal, then later emits
`automationRun/lifecycleChanged` with the authoritative result. The run may
become `cancelled`, or it may complete or fail before cancellation takes effect.

## Run history and retention

`AutomationEntry.runs` is a newest-first, bounded window of
`AutomationRunSummary` values. If `runsNextCursor` is present, the client calls
`fetchAutomationRuns`; the host then publishes the updated full state through
`automation/set` so every catalogue subscriber applies the same reducer update.

`AutomationCapabilities.runHistoryLimit` advertises the maximum number of
terminal summaries retained per automation. Active runs do not count toward
that limit. Once the host prunes a run, clients must not assume its
automation-run channel remains subscribable.

## Multiple clients and reconciliation

Several clients may subscribe to the same `ahp-automations://` catalogue:

- the host sequences every catalogue and run action;
- ordered patches preserve disjoint changes and deterministically resolve
  overlapping writes;
- manual `requestId` values prevent duplicate runs after retry;
- one trigger occurrence is atomically associated with at most one run;
- `automation/set` and `automation/removed` keep live clients updated; and
- reconnecting clients receive replayed actions or a fresh catalogue snapshot
  instead of re-listing or replaying local scheduling decisions.

The core invariant is:

> Once an automation belongs to an AHP authority, clients never schedule or
> execute a fallback copy.

This is what prevents duplicate runs across windows, devices, and
applications.

## Security

- Definitions contain no credentials or reusable confirmation decisions.
  Captured customizations follow the same rule; they carry plugin content,
  not secrets.
- The host revalidates provider, workspace, and session configuration
  whenever a run creates a session, and the model and agent for every run.
- A run continues a previous session only while the automation may still
  drive it.
- State-level operations are authoritative; clients do not infer permission
  from capabilities.
- Event provenance and `_meta` values must not contain secrets.
- Linked session channels use the ordinary AHP confirmation, authentication,
  and client-execution mechanisms.
