# Extensions

AHP reserves the `x-` prefix for implementation-defined extensions across
channel URI schemes, command methods, notification methods, and action types.
AHP-defined names in these namespaces MUST NOT begin with `x-`, and future
protocol versions will not assign names with that prefix.

Implementations MAY use `x-` names by prior agreement between peers. Extension
semantics, discovery (typically via `_meta` fields on existing state objects),
and negotiation are implementation-defined and are not part of the core AHP
standard.

## Repository extensions

Selected extensions are hosted in this repository under
[`types/extensions/`](https://github.com/microsoft/agent-host-protocol/tree/main/types/extensions)
so participating implementations can share typechecked and tested TypeScript
definitions. These extensions are **not** part of the core specification, are
not included in the generated JSON Schemas or API reference, and are not built
into the standard language clients under `clients/`.

| Extension | Summary | Details |
|---|---|---|
| `ext-model-responses` | One-off, stateless model calls outside any chat (`x-model-response:`, `x-createModelResponse`, `x-modelResponse/*`) | [`types/extensions/ext-model-responses/README.md`](https://github.com/microsoft/agent-host-protocol/blob/main/types/extensions/ext-model-responses/README.md), and the design in the [model responses proposal](/proposals/model-responses) |
