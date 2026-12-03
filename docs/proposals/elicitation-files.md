# File Answers to Input Requests

> Status: sketch, **1.0 - Early development**. Normative text is in the [Elicitation guide](/guide/elicitation#file-answers).

## Motivation

Agents ask users for files ("attach a screenshot", "upload the contract"), but input requests only carry text, numbers, booleans, and selections. The Copilot SDK's `ask_user` already accepts images, and MCP is converging on `x-mcp-file` fields.

## Design

| Concept | AHP shape |
|---|---|
| A question answered with files | `ChatInputFileQuestion` (`kind: 'file'`) → `{ kind: 'files', value: ChatInputFile[] }` |
| Limits | `contentTypes?`, `maxSize?`, `maxCount?` on the file question |
| Negotiation | `ClientCapabilities.inputFiles` |

A `ChatInputFile` is `embeddedResource` (inline base64) or `resource` (a `ContentRef` the host fetches from the client with `resourceRead`), matching tool result content. No new actions or reducers are needed.

```jsonc
// host
{ "id": "screenshot", "kind": "file", "message": "Attach a screenshot",
  "contentTypes": ["image/*"], "maxSize": 5242880, "maxCount": 3 }

// client
{ "state": "submitted", "value": { "kind": "files", "value": [
  { "type": "embeddedResource", "name": "shot.png", "contentType": "image/png", "data": "iVBORw0KGgo..." }] } }
```

Since client-served URIs go away when the client disconnects, hosts fetch `resource` files when they accept the answer. Hosts MAY then replace them in persisted state with host-served references.

## Mapping to MCP

| MCP (`io.modelcontextprotocol/files`) | AHP |
|---|---|
| `x-mcp-file: { accept, maxSize }` | `ChatInputFileQuestion { contentTypes, maxSize }` |
| Array of `x-mcp-file` items with `maxItems` | `maxCount` |
| `FileInput { name, mimeType, size, data }` | `name`, `contentType`, `sizeHint`, `data` |
| `FileInput` without `data` (out of band) | `resource` file |

MCP defines `x-mcp-file` for tools only so far; elicitation is listed as future work. The host owns the MCP-side transfer. MCP's `accept` also allows file extensions; AHP's `contentTypes` does not, so hosts convert extensions to content types or drop them from the filter and validate the files themselves.

## Mapping to the Copilot SDK

The SDK attaches images to another answer rather than using a separate field. Hosts add an optional `file` question for them and map it back. Both SDK shapes take inline base64, so the host reads `resource` files before replying.

| SDK | AHP |
|---|---|
| Legacy `imageAttachmentConstraints { allowedMimeTypes, maxBytesPerImage, maxCount }` | An extra optional `file` question with `contentTypes`, `maxSize`, `maxCount` |
| Legacy response `attachments: [{ type: 'image', data, mimeType, displayName? }]` | That question's `files` answer |
| Image-only answer (`answer: ''`, `wasFreeform: true`) | Empty or skipped text answer plus the `files` answer |
| Elicitation `_meta["github.com/copilot/ask-user-images"]` `fieldNames` | One extra optional `file` question per listed field |
| Elicitation response meta `attachments` keyed by field | Each extra question's `files` answer, keyed back to its field |

The SDK reports accepted images in the `tool.execution_complete` result, so hosts rebuild those answers from it when restoring history.

## Open Questions

1. Should clients render a file question next to the question it belongs to (for example, a text reply with an image)? Doing so would need a link between the two questions.
2. Should files carry MCP's optional SHA-256 `digest`?
3. Should hosts be allowed to reject `resource` files and require inline data?
