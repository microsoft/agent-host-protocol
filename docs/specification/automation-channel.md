# Automation Catalogue Channel

<StabilityIndex level="1.0" />

The automation catalogue channel synchronizes every durable automation
definition visible to a client. Automations start or continue agent sessions
manually or from host-owned triggers.

## URI

```text
ahp-automations://
```

Each `AutomationEntry.resource` is a stable `ahp-automation:/<id>` identifier
chosen by `automation/createRequested`. Those identifiers target commands,
actions, and relationships but are not independently subscribable channels. The
host owns persistence, action ordering, trigger evaluation, run claims, and run
history.

## State

`AutomationState.entries` contains the full `AutomationEntry` for
every visible automation, keyed by `resource`. Each entry contains the complete
definition, host-computed next scheduled run, a newest-first window of
`AutomationRunSummary` entries, and allowed operations.

An empty trigger list means manual-only. Schedule triggers use the portable
five-field AHP cron format plus an IANA time zone. Event triggers use a
host-defined type plus schema-defined configuration returned by
`listAutomationTriggerDefinitions`.

The session template can select a provider, model, and custom agent, and carries
the same schema-defined configuration values used for ordinary session
creation. Hosts revalidate the provider and configuration whenever a run
creates a session, and the model and custom agent for every run's message.

The optional `target` says where each run sends its message. Omitting it, or
`newSession`, creates a session per run. `previousSession` continues the
primary session of the automation's previous run while it is usable, adding the
message to that session's default chat as a queued pending message; otherwise
the run creates a session. `chat` sends every run's message to one existing
chat as a queued pending message and never creates a session; the host keeps
its `session` field set to the chat's current owner. Clients SHOULD NOT author
a `previousSession` or `chat` target unless
`InitializeResult.automations.targets.previousSession` or
`InitializeResult.automations.targets.chat`, respectively, is present.
See the [Automations guide](/guide/automations#run-targets) for target
resolution and run lifecycle.

## Subscription and reconnect

When `InitializeResult.automations` is present, clients subscribe to
`ahp-automations://`. The subscription returns the complete
`AutomationState` snapshot. Later catalogue changes use normal ordered
actions and therefore participate in reconnect replay. If replay is unavailable,
the host returns a fresh catalogue snapshot.

## Commands

Run and run-history commands use `channel: "ahp-automations://"` and carry the
target entry's identifier as `automation`.

- `runAutomation` idempotently creates a run by `requestId` and returns its
  `resource`.
- `fetchAutomationRuns` loads older summaries and publishes the updated full
  entry through `automation/set`.
- `listAutomationTriggerDefinitions` returns host trigger schemas.

## Actions

- `automation/createRequested` asks the host to persist a complete definition
  at a client-chosen `resource` (client-dispatchable).
- `automation/updateRequested` asks the host to apply a definition patch
  in action order (client-dispatchable).
- `automation/set` adds or replaces one full `AutomationEntry` by `resource`
  (server-only).
- `automation/removed` permanently deletes one entry by `resource`
  (client-dispatchable or server-originated).

The host sequences all actions on `ahp-automations://`.

Create and update requests are side-effect-only: their reducers leave catalogue
state unchanged. The host validates and persists the requested mutation, then
publishes the resulting full `AutomationEntry` through `automation/set`. A
rejected request carries `ActionEnvelope.rejectionReason` and produces no
catalogue mutation.

The host applies accepted update patches to its current authoritative
definition in action order. Omitted fields remain unchanged, so disjoint
patches compose. If accepted actions replace the same field, the later action
in server order wins. The host MUST reject an action that is unauthorized, is
not permitted by the current operations, or is invalid for the current
definition.

Before dispatching `automation/removed`, a client SHOULD verify that the target
advertises `AutomationOperation.Remove`. The host MUST revalidate the operation
and the client's authorization. If removal is no longer allowed, the host
rejects the action with `ActionEnvelope.rejectionReason`; the originating client
restores its optimistic removal. An accepted action permanently deletes the
automation before it is echoed to catalogue subscribers. Removing an unknown
resource is an idempotent no-op.

## Scheduling

Scheduling belongs to the host. A schedule contains exactly five cron fields
(`minute hour day-of-month month day-of-week`) and an IANA time zone. The
portable grammar supports wildcards, values, inclusive ranges,
comma-separated lists, and steps over wildcards or ranges. It does not support
seconds, years, macros, or Quartz extensions. See the
[Automations guide](/guide/automations#scheduled-triggers) for the complete
grammar and day-field semantics.

When `automations.oneTime` is advertised, a `oneTime` trigger fires at most
once for a given `runAt`; updating `runAt` moves the occurrence to the new time,
and the previous time no longer fires. See the
[Automations guide](/guide/automations#one-time-triggers).

`enabled` controls automatic triggers only; manual runs remain available when
the operation is advertised. A host atomically associates a scheduled
occurrence with at most one run.

### Connected-client requirements

`InitializeResult.automations.execution`, when present, MUST include
`unattended`. `true` means automatic runs can start without a connected client;
`false` means they require a connected client authenticated for the run's
required resources. Absence of `execution` leaves this unspecified.

When `unattended` is `false` and no such client is connected, the host MUST
apply the trigger's misfire policy to recurring and one-time occurrences.
Other triggered runs MUST remain `pending` until that requirement is met.
Clients SHOULD warn users when authoring automatic triggers on such hosts.
This capability describes a host-wide requirement, not per-run authorization
or a guarantee that every dependency is available. Disconnecting a client does
not by itself require cancellation of a running automation.

## Timeout settings

Clients MUST NOT author `AutomationDefinition.timeouts` or patch it unless
`InitializeResult.automations.timeouts` is present. Advertising this capability
commits the host to enforcing both limits, even with no client connected.
It does not depend on the separate `runCancellation` capability.

`AutomationTimeouts.inputMinutes` is a non-negative integer;
`AutomationTimeouts.runMinutes` is a positive integer. Both are in whole
minutes. Hosts MUST reject malformed values, including negative values,
fractions, and a zero run limit, rather than silently ignoring them.

The existing create and update actions carry these settings. A supplied
`changes.timeouts` replaces the complete object: omitted members are cleared,
`{}` clears both definition-imposed limits, and omitting `changes.timeouts`
leaves the stored settings unchanged. Clients MUST preserve unknown members
of a timeout object when editing and replacing it.

Hosts MAY enforce a lower run maximum and advertise it through
`automations.timeouts.maxRunMinutes` (a positive integer). If a host shortens a
requested run limit, it MUST publish the effective value in the stored
definition through `automation/set`. Missing timeout settings impose no
definition-level limit and do not override host policy.

The host MUST durably capture the effective timeout settings when it creates
each run, including manual runs. Later definition edits apply only to future
runs. See [Automation Run Channel: Timeouts](./automation-run-channel.md#timeouts)
for enforcement and terminal outcomes.

## Security

Definitions contain no credentials or durable permission grants. The host
authorizes every operation, revalidates the session template whenever a run
creates a session, and checks that the automation may still drive a session
before a run continues it.
Timeouts only stop work sooner; they never grant permissions or approve input.
