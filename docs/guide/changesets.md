# Changesets

A **changeset** is a named, individually subscribable view of file changes
associated with a session or one of its chats. Changesets generalise the v0.1.0
`SessionSummary.diffs` field: a session can expose any number of
changesets — uncommitted working-tree edits, the diff between two turns,
the cumulative changes for the whole session, the staged index, etc. —
each with its own URI, lifecycle, and update stream. A chat can additionally
advertise its own Branch and Uncommitted Changes views, scoped to that chat's
effective working directories.

## Concepts

### Changeset Catalogue

Each session's `SessionState` can advertise session-level changesets, and each
subscribed `ChatState` can advertise changesets for that chat. The catalogue
entry is intentionally lightweight — just enough to render a chip or list row
without subscribing — and references a full subscribable `ChangesetState` by
URI. `ChatSummary` does not carry this catalogue; clients that need per-chat
changesets subscribe to that chat.

```typescript
SessionState {
  // ...existing fields...
  changesets?: Changeset[]
}

ChatState {
  // ...existing fields...
  changesets?: Changeset[]
}

Changeset {
  /** Human-readable label, e.g. `"Uncommitted Changes"`. */
  label: string
  /** RFC 6570 URI template; expand to obtain a subscribable URI. */
  uriTemplate: string
  description?: string
  /**
   * Advisory hint: one of `'session'`, `'branch'`, `'uncommitted'`,
   * `'turn'`, or `'compare-turns'`. Other values allowed.
   */
  changeKind: string
  /** Optional capability declarations (presence-flag objects). */
  capabilities?: {
    /** Present ⇒ this changeset supports the per-file review workflow. */
    review?: {}
  }
}
```

### URI Templates and Variables

`uriTemplate` is an [RFC 6570](https://www.rfc-editor.org/rfc/rfc6570)
URI template. Clients expand it with concrete values to obtain a
subscribable changeset URI. Only the following variable names are
defined by this protocol; clients SHOULD ignore templates containing
unknown variables.

| Variables in template                     | Meaning                                                                      |
| ----------------------------------------- | ---------------------------------------------------------------------------- |
| _(none)_                                  | A static changeset scoped to the advertising session or chat. The template is itself a subscribable URI. |
| `{turnId}`                                | Per-turn slice. Expand with a `Turn.id` from the advertising chat or session. |
| `{originalTurnId}` and `{modifiedTurnId}` | Diff between two turns. Both must be present.                                |
| `{repositoryId}`                          | One repository's changeset. Required: expand with a `Repository.id` from the advertising session's or chat's `repositories`. See [Repository-scoped changesets](#repository-scoped-changesets). |
| `{?repositoryId}`                         | Optional repository filter in RFC 6570 form-style query syntax. May follow any other row. See [Repository-scoped changesets](#repository-scoped-changesets). |

The URI layout behind a template is up to the host. Clients get changeset URIs
only by expanding an advertised template, and never parse identity, such as a
repository, out of a URI or path.

### Multiroot Sessions

A changeset is not scoped to a single working directory — a per-turn or
session-wide changeset naturally spans every directory the agent touched. A
client that wants to present changes grouped by directory does so itself, by
matching each file's URI against the session's
[`workingDirectories`](/guide/state-model#multiroot-sessions) (a list the
client already has); a client that does not care simply renders one tree.

When the working directories are Git repositories, a host can list them in
`repositories` and let clients narrow changesets to one repository through
repository-scoped templates. See
[Repository-scoped changesets](#repository-scoped-changesets). Otherwise, a host
MAY advertise dedicated per-directory changesets — one catalogue entry per
working directory — for clients that prefer server-scoped views. This needs no
extra field: the `changesets` catalogue is already a list, so a host lists one
entry per directory alongside the spanning ones.

For a chat catalogue, "session-wide" above means the chat's effective working
directory set: `ChatState.workingDirectories` when present, otherwise the
owning session's full `workingDirectories`. A host SHOULD scope each advertised
chat changeset to that set. This allows chats backed by different repositories
or worktrees to expose independent Branch and Uncommitted Changes entries while
reusing the same changeset state and action contract.

### Repository-scoped changesets

A session or chat can work in several Git repositories. Branch and Uncommitted
Changes are always about one repository, and a client may want to see only one
repository's part of the session, turn, or compare views. The host lists the
repositories in state, and its templates carry a repository variable that the
client expands with an id from that list.

```typescript
SessionState {
  // ...existing fields...
  repositories?: Repository[]
}

ChatState {
  // ...existing fields...
  repositories?: Repository[]    // the chat's subset, with the session's ids
}

Repository {
  /** Opaque host-issued id. Persisted with the session. Never contains `/`. */
  id: string
  /** Current root (the worktree root in a worktree). Not an identity. */
  root: URI
}
```

- `SessionState.repositories` lists every repository of the session.
  `ChatState.repositories` lists the ones that the chat's effective working
  directories contain, with the same ids.
- The repository of the first working directory comes first: the session's
  first working directory for `SessionState.repositories`, and the chat's first
  effective working directory for `ChatState.repositories`. Clients use the
  first entry as the default selection.
- The host replaces the whole list with `session/repositoriesChanged` or
  `chat/repositoriesChanged`.
- Absent means the host doesn't report repositories. Empty means there are
  none.
- The host persists ids with the session. A restored session lists the same
  ids, so a client's saved selection still resolves after a restart. An id
  stays the same when its repository moves into a worktree; only `root`
  changes. Clients match an id to repository data they already have, such as
  Git status in `_meta`, by `root`, but never use `root` as an identity.

#### Branch and Uncommitted Changes

For a client that declares `repositoryChangesets` (see
[Negotiation](#negotiation)), a host that lists `repositories` MUST advertise
`branch` and `uncommitted` once each per session or chat, with a required
`{repositoryId}` variable, never as one entry per repository:

```json
[
  { "label": "Branch Changes", "changeKind": "branch", "uriTemplate": "ahp-changeset:/s1/branch/{repositoryId}" },
  { "label": "Uncommitted Changes", "changeKind": "uncommitted", "uriTemplate": "ahp-changeset:/s1/uncommitted/{repositoryId}" }
]
```

The client expands `{repositoryId}` with an id from the same session's or
chat's `repositories`. The changeset, including its `operations`, is about
that repository only, so operations such as commit, discard, or creating a
pull request act on it alone. Because one entry serves every repository, its
`label` and `description` don't name a repository. Clients show the selected
repository's branch and base from the repository data they already have.

#### Filtering session, turn, and compare views

`session`, `turn`, and `compare-turns` templates MAY end in `{?repositoryId}`,
RFC 6570 form-style query expansion:

```text
ahp-changeset:/s1/session{?repositoryId}
ahp-changeset:/s1/turn/{turnId}{?repositoryId}
ahp-changeset:/s1/compare/{originalTurnId}/{modifiedTurnId}{?repositoryId}
```

Leave the variable unset, and the changeset covers every working directory of
the session or chat, as without the filter. Expand it, for example to
`ahp-changeset:/s1/turn/t3?repositoryId=r1`, and the host keeps only the files
inside that repository's root. Operations stay the same, but only target those
files. Clients percent-encode the id on expansion. Hosts MAY advertise these
templates without `{?repositoryId}`; a client that wants one repository then
filters the files itself.

#### Unknown repositories

When the client expands either variable with an id that isn't in the current
`repositories` (the repository left the chat, or its folder was removed), the
host sets the changeset's `status` to `error`. The `error` carries
`errorCode` [`RepositoryNotFound`](/reference/error-codes#ahp-application-codes)
(`-32014`) and `errorType` `'repositoryNotFound'`. The subscription stays open,
and the client picks another repository from the current list.

#### Negotiation

Clients opt in with the `repositoryChangesets` capability:

```typescript
initialize({
  // ...
  capabilities: { repositoryChangesets: {} },
})
```

- Hosts MUST NOT advertise `{repositoryId}` or `{?repositoryId}` to clients
  that don't declare it. Those clients skip templates with unknown variables,
  so the host keeps sending them static `branch` and `uncommitted` entries,
  which cover every repository, and session, turn, and compare templates
  without the filter.
- A client that declares the capability, connected to a host that doesn't list
  `repositories`, uses the static entries.
- The `repositories` lists themselves aren't gated. Clients that don't read
  them ignore them.

### Changeset State

Each concrete (expanded) changeset URI is its own subscribable resource.

```typescript
ChangesetState {
  status: 'computing' | 'recomputing' | 'ready' | 'error'
  error?: ErrorInfo
  files: ChangesetFile[]
  operations?: ChangesetOperation[]
}

ChangesetFile {
  id: string                               // typically `after.uri` (or `before.uri` for deletions)
  edit: FileEdit                           // reuses the existing FileEdit shape
  reviewed?: boolean                       // GitHub-style "Viewed" flag; absent ⇒ not reviewed
  _meta?: Record<string, unknown>
  nonce?: string                           // optional host-issued token for this change
  status?: ChangesetFileStatus             // optional bitset of host-reported activity (e.g. Editing)
}
```

`computing` means the host is producing the first result and no completed
result is available yet. `recomputing` means the host is refreshing an existing
result; while it does so, `files` remains the previous completed result,
including when that result is an empty array. This lets clients distinguish an
initial empty placeholder from a cached empty result without inspecting the
array.

Updates flow through changeset-scoped actions, broadcast to subscribers
of the changeset URI:

| Type                                | Client-dispatchable? | When                                                                         |
| ----------------------------------- | -------------------- | ---------------------------------------------------------------------------- |
| `changeset/statusChanged`           | No                   | `status` transitioned (e.g. `computing → ready` or `ready → recomputing`).   |
| `changeset/fileSet`                 | No                   | Upsert a `ChangesetFile` (new or replacing existing by `id`).                |
| `changeset/fileRemoved`             | No                   | A file is no longer in the changeset.                                        |
| `changeset/filesReviewChanged`      | Yes                  | A reviewer toggled the `reviewed` flag on one or more files.                 |
| `changeset/contentChanged`          | No                   | Full replacement of files, optionally with operations.                        |
| `changeset/operationsChanged`       | No                   | The set of available `operations` changed.                                   |
| `changeset/operationStatusChanged`  | No                   | A single operation's `status` transitioned (e.g. `idle → running → error`).  |
| `changeset/cleared`                 | No                   | All files dropped (e.g. branch switched, or the owning session ended).       |

### Per-file Editing Activity

`ChangesetFile.status` is an optional bitset of
[`ChangesetFileStatus`](/reference/changeset#changesetfilestatus) flags. A host
MAY set the `Editing` flag (`1`) to report an ongoing edit to that file. Clients
MAY use it to show progress or temporarily disable that file's review actions
while other files remain reviewable. Clients test flags with a bitwise check
and MUST preserve bits they don't recognize. Clearing the flag, or omitting
`status`, clears the editing indication; neither guarantees that the file is
safe to modify. Hosts remain responsible for operation validation and write
coordination.

The field travels through existing snapshots, `changeset/fileSet`, and `changeset/contentChanged`; no new action, command, or capability is needed. Hosts SHOULD keep it set until the file entry reflects the completed edit, then clear it together with the refreshed `edit` and any updated `nonce`, or remove the file if it no longer belongs to the changeset. An older refresh should not clear the indication for a newer ongoing edit.

This is distinct from changeset `computing`/`recomputing` status, which describes calculating the changeset, and from an operation's `running` status, which describes an invoked operation. The `reviewed` flag and nonce semantics are unchanged. Clients that do not understand the optional field can ignore it, and hosts that do not report editing activity can omit it.

### Typed file-edit models

The client API uses three shared model types:

| Type | Purpose |
| --- | --- |
| `FileEditSide` | A file URI and its required `ContentRef`. |
| `FileEditDiffStats` | Optional added and removed item counts. |
| `FileEditCollection` | The preview wrapper with required `items`. |

`FileEdit.before` and `after` use the same side type.
`ToolResultFileEditContent` exposes the same fields.
The ready action and pending-confirmation state both expose previews through
`edits.items`.

When migrating from a client with raw-JSON file-edit properties, replace JSON
lookups and construction with these typed properties and constructors.
This changes the affected SDK APIs, not the JSON structure. Kotlin consumers
must also rebuild dependent binaries.

Sides remain optional. In Kotlin, a present side requires its file URI and
content reference. The existing serializer reports missing required fields
and incompatible values. A file that causes a serialization error fails the
containing payload. Callers must handle that error rather than apply a partial
snapshot.

Each SDK keeps its native validation rules. Go can use zero values for missing
fields. TypeScript types do not perform runtime validation.

Runtime model decoders accept unknown keys but generally do not retain them on
recognized objects. Types annotated `@preserveUnknownMembers` are the exception:
automation patch replacement objects and their nested types retain unknown
members on re-encode, including shared types such as `Message` and `ContentRef`.
For other recognized objects, keep the original raw payload separately if
forwarding must be lossless. Intentional extension fields and unknown variants
keep their existing raw-data behavior.

The statistics count items, such as text lines or notebook cells. They are not
patch data. `ContentRef` retains its existing URI, size hint, content type, and
nonce. This API change does not add diff computation or a new resource protocol.

### File Review

**Review is a capability of the changeset.** A changeset advertises support for
the review workflow on its catalogue `Changeset` entry via
`capabilities.review` (a presence-flag object). Clients see this up-front on the
session's changeset list, so they can decide whether to surface review UI
without first subscribing. When the capability is absent, the changeset is not
reviewable.

For a reviewable changeset, each `ChangesetFile` carries an optional `reviewed`
flag — the equivalent of GitHub's per-file **"Viewed"** checkbox. A missing
value is treated as **not reviewed**.

Unlike the rest of the `changeset/*` family, the
`changeset/filesReviewChanged` action is **client-dispatchable**: a reviewer
toggles files' review state directly, applying it optimistically through the
write-ahead reducer and letting the server echo it back on the normal `action`
envelope stream. The server MAY also originate it (e.g. an agent marking its own
output reviewed). The action is **batched** — it carries a list of file ids that
all move to the same `reviewed` value.

```typescript
// dispatched by a client (or the server)
{
  type: 'changeset/filesReviewChanged'
  files: string[]       // ChangesetFile.id values
  reviewed: boolean     // true marks the files reviewed, false clears them
}
```

The reducer sets `reviewed` on every listed file that is present in the
changeset, leaving each file's `edit`, `nonce`, and `_meta` untouched. Ids that don't
match a current file are ignored; the action is a no-op when none match.

**Reset on edit.** Review is **not** reset automatically when a file's contents or nonce change under a stable id. The server, which is the authority on what changed, resets review explicitly — either by re-emitting the file (via `changeset/fileSet` or `changeset/contentChanged`) without `reviewed: true`, or by dispatching `changeset/filesReviewChanged` with `reviewed: false`.

### Changeset Operations

A **changeset operation** is a server-declared invokable verb the client
can run against a changeset, a file, or a range — "revert", and similar
file-level actions. Richer SCM workflows such as staging changes or
creating pull requests are better expressed as dedicated commands or
skill buttons rather than changeset operations.

```typescript
ChangesetOperation {
  id: string
  label: string
  description?: string
  scopes: ChangesetOperationScope[]   // 'changeset' | 'resource' | 'range'
  /**
   * When set, the client should prompt the user for confirmation before
   * invoking the operation, using this text as the prompt body.
   */
  confirmation?: StringOrMarkdown
  icon?: string
  /**
   * Execution status of the operation. The server sets `'running'` while
   * an invocation is in flight, `'error'` (with `error`) when the most
   * recent invocation failed, `'disabled'` when the operation cannot
   * currently be invoked, and `'idle'` otherwise.
   */
  status: 'idle' | 'running' | 'error' | 'disabled'
  /** Present iff `status === 'error'`. */
  error?: ErrorInfo
}
```

Because `invokeChangesetOperation` is a request/response command, an
operation's progress and outcome are reflected back into changeset state
via the `changeset/operationStatusChanged` action so that every subscriber
observes a consistent view (e.g. a spinner on a "Create Pull Request"
button, or an inline error after a failed "revert"). The action targets a
single operation by `operationId` and is a no-op if no operation with that
id is currently present.

Operations are invoked via the `invokeChangesetOperation` JSON-RPC
command (not via dispatched actions, because they return data and may
fail per-call). State changes resulting from the operation flow back
through the normal `changeset/*` action stream.

```typescript
invokeChangesetOperation(params: {
  channel: URI
  operationId: string
  target?:
    | { kind: ChangesetOperationTargetKind.Resource; resource: URI; side?: 'before' | 'after'; nonce?: string }
    | { kind: ChangesetOperationTargetKind.Range; resource: URI; side?: 'before' | 'after'; range: TextRange; nonce?: string }
}) → {
  message?: StringOrMarkdown
  followUp?: {
    content: ContentRef
    /** When true, open in an external handler (e.g. browser) rather than inline. */
    external?: boolean
  }
}
```

The server validates that `operationId` exists in the changeset's
current `operations` list and that the requested target's `kind` is
contained in the operation's `scopes`. Invalid combinations result in
a JSON-RPC error.

### Optional operation nonces

A host MAY attach an opaque `nonce` to a `ChangesetFile`. Hosts SHOULD update a published nonce whenever the contents of the file change. A client MAY echo the nonce of the file it displayed in a resource or range operation's `target.nonce`. Nonces are compared for equality, not interpreted as timestamps, ordered counters, tool identifiers, filesystem ETags, or parts of a URI.

When both the current file and the target carry a nonce, the host MUST compare them at the point where it applies the operation, after any wait for concurrent work. A mismatch MAY reject the invocation with [`AhpErrorCodes.Conflict`](/reference/error-codes) (`-32011`), at the host's discretion. The client should refresh the displayed changes and let the user decide again rather than automatically retrying with a newer nonce.

```json
{
  "channel": "ahp-changeset:/opaque-review",
  "operationId": "accept-changes",
  "target": {
    "kind": "resource",
    "resource": "file:///src/example.ts",
    "nonce": "opaque-change-token"
  }
}
```


## Lifecycle

1. The server publishes a catalogue on `SessionState.changesets` and/or
   `ChatState.changesets`. Updates ride on `session/changesetsChanged` or
   `chat/changesetsChanged`, respectively. When templates carry a repository
   variable, the server also publishes `repositories`, updated with
   `session/repositoriesChanged` or `chat/repositoriesChanged`.
2. The client picks catalogue entries whose template variables it can
   satisfy and subscribes to the resulting URIs.
3. The server returns a `ChangesetState` snapshot (`status: 'computing'`
   is allowed if the initial scan is async). For a later refresh, the server
   transitions to `recomputing` and keeps the previous completed `files` until
   the replacement is available. It can push `changeset/contentChanged` for a
   batched file snapshot, optionally including operations or error details,
   followed by narrower `changeset/*` actions as files or operations change.
4. The user invokes a `ChangesetOperation`. The client calls
   `invokeChangesetOperation`. The server applies the operation and
   emits any resulting changeset updates.
5. When a chat ends, its chat-scoped changesets implicitly become
   un-subscribable. When a session ends, all remaining changesets implicitly become
   un-subscribable. Existing subscriptions receive `changeset/cleared`
   and the server unsubscribes them.

## Migration from v0.1.0

The `summary.diffs` field and the `session/diffsChanged` action were
removed in v0.2.0. Servers that previously populated `summary.diffs`
should expose an equivalent server-side changeset with a static
`uriTemplate` ending in `/changeset/session` and surface its
aggregate counts on the new `summary.changes` field. Clients that
want a single "session-wide" diff view subscribe to that one
changeset URI.
