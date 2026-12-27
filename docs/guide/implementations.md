# Implementations

These projects implement or consume the Agent Host Protocol.

## Clients

The five clients shipped from this repository are released to the
package registry idiomatic for each ecosystem. See [Clients](/guide/clients)
for install snippets and per-language entry points.

- **Rust** — three crates on crates.io (`ahp-types`, `ahp`, `ahp-ws`). See [the Rust client crates](https://github.com/microsoft/agent-host-protocol/tree/main/clients/rust).
- **TypeScript** — `npm install @microsoft/agent-host-protocol` for wire types, reducers, `AhpClient`, `MultiHostClient`, and `WebSocketTransport`. See [the TypeScript client](https://github.com/microsoft/agent-host-protocol/tree/main/clients/typescript). Browser-friendly; works in any environment that exposes the global `WebSocket`.
- **Kotlin / JVM** — `com.microsoft.agenthostprotocol:agent-host-protocol` on Maven Central. Pure Kotlin/JVM (Java 8 bytecode) so it works unchanged on Android, server-side JVM, and KMP/JVM targets. See [the Kotlin client](https://github.com/microsoft/agent-host-protocol/tree/main/clients/kotlin).
- **Swift** — add `https://github.com/microsoft/agent-host-protocol` as a Swift Package Manager dependency for the `AgentHostProtocol` and `AgentHostProtocolClient` libraries. See [the Swift client](https://github.com/microsoft/agent-host-protocol/tree/main/clients/swift) for an example iOS client. The `Package.swift` manifest lives at the repository root because SwiftPM only resolves manifests at the root of a remote git repo; the actual Swift sources live under `clients/swift/AgentHostProtocol/`.
- **Go** — `go get github.com/microsoft/agent-host-protocol/clients/go@latest` for the `ahptypes`, `ahp`, and `ahpws` packages, mirroring the Rust three-crate split. See [the Go client](https://github.com/microsoft/agent-host-protocol/tree/main/clients/go).
- **[AHPX](https://github.com/TylerLeonhardt/ahpx)** — A command-line and Node.js client for connecting to AHP servers, managing sessions, and sending prompts.
- **[VS Code](https://github.com/microsoft/vscode)** — VS Code includes Agent Sessions client code for working with AHP hosts.
- **[ahpc](https://github.com/softov/ahpc)** — A terminal client for AHP: commands, an interactive chat TUI, and a tool server that lets an agent elsewhere drive the sessions on a host.
- **[WeChat AHP](https://github.com/formulahendry/vscode-wechat-ahp)** — A VS Code extension for continuing an existing local Agent Host conversation from WeChat and receiving completed text replies.
- **[Hostline](https://github.com/GreenJeans/ahp-android-client)** — A native Android and iOS client for watching sessions, approving tool calls, and steering agents from your phone.
- **[ahp-devtunnel-cli](https://github.com/GreenJeans/ahp-devtunnel-cli)** — A headless CLI for AHP hosts over VS Code Dev Tunnels: read-tier by default, with writes gated by a flag file, session allowlist, and a sha256 ticket of the exact text.

## Servers

- **[VS Code agent host](https://github.com/microsoft/vscode)** — The reference AHP server implementation. Start in [`src/vs/platform/agentHost/node/`](https://github.com/microsoft/vscode/tree/main/src/vs/platform/agentHost/node) when browsing the repository.
- **[pi-ahp](https://github.com/Qusic/pi-ahp)** — An open-source AHP host for the [pi coding agent](https://github.com/earendil-works/pi), exposing pi sessions to AHP clients over WebSocket.
- **[ahpd](https://github.com/softov/ahpd)** — An open-source AHP host over WebSocket, that runs plugins: the agent, the ports and the server tools are all installed rather than built in, and `@ahpd/sdk` is the library to build a host of your own.
- **[hydra-ahp](https://github.com/smagnuso/hydra-ahp)** — An open-source AHP host for [Hydra](https://github.com/smagnuso/hydra-acp), a multi-client ACP session daemon, exposing Hydra sessions to AHP clients such as VS Code's agent UI.
- **[AHP-ACP Gateway](https://github.com/formulahendry/ahp-acp-gateway)** — A universal AHP WebSocket host that runs configured ACP agents, with persistent sessions, replay and reconnect, permissions, and cancellation.
- **[AgentConnect](https://github.com/agentconnect-md/agentconnect)** — An open-source multi-agent platform that brings Claude Code, Codex and other ACP agents into Slack, Telegram, Discord and webchat, and serves each agent as an AHP 1.0 host over WebSocket.
- **[go-ahp](https://github.com/gosuda/go-ahp)**: An open-source Go library for building AHP 1.1 hosts. It keeps the root, session and chat state with the official Go client's types and reducers, orders every action under one `serverSeq`, replays or sends snapshots on reconnect, and serves WebSocket. Includes `ahp-echo`, a demo host.
- **[agy-ahp](https://github.com/FixpointOfBeing/agy-ahp)** — An open-source MoonBit native ACP-to-AHP 1.2.0 bridge for Google Antigravity (`agy acp`) and any ACP v1 coding agent, plus a reusable MoonBit AHP SDK (`ahp`, `ahp_client`, `ahp_host`, `ahp_ws`).
