// Generated from types/*.ts — do not edit

import Foundation

// MARK: - Type Aliases

public typealias URI = String

// MARK: - StringOrMarkdown

/// A value that is either a plain string or a markdown-formatted string.
public enum StringOrMarkdown: Codable, Sendable, Equatable {
    case string(String)
    case markdown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let str = try? container.decode(String.self) {
            self = .string(str)
            return
        }
        let obj = try MarkdownWrapper(from: decoder)
        self = .markdown(obj.markdown)
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .string(let value):
            var container = encoder.singleValueContainer()
            try container.encode(value)
        case .markdown(let value):
            try MarkdownWrapper(markdown: value).encode(to: encoder)
        }
    }

    private struct MarkdownWrapper: Codable, Equatable {
        let markdown: String
    }
}

// MARK: - Enums

/// How the server resumes sending data on a windowed subscription after
/// reconnection.
///
/// Stability: 1.0 - Early development.
public enum ChannelRecoveryKind: String, Codable, Sendable {
    /// The server sends a new `channel/snapshot`, and the client replaces its state.
    case snapshot = "snapshot"
    /// The server sends again each action with a `serverSeq` greater than `lastAppliedServerSeq`.
    case replay = "replay"
    /// The server sends only data created after reconnection.
    case live = "live"
}

/// Policy configuration state for a model.
public enum PolicyState: String, Codable, Sendable {
    case enabled = "enabled"
    case disabled = "disabled"
    case unconfigured = "unconfigured"
}

/// Discriminant for pending message kinds.
public enum PendingMessageKind: String, Codable, Sendable {
    /// Injected into the current turn at a convenient point
    case steering = "steering"
    /// Sent automatically as a new turn after the current turn finishes
    case queued = "queued"
}

/// Session initialization state.
public enum SessionLifecycle: Codable, Sendable, Equatable {
    case creating
    case ready
    case failed
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "creating": self = .creating
        case "ready": self = .ready
        case "failed": self = .failed
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .creating: try container.encode("creating")
        case .ready: try container.encode("ready")
        case .failed: try container.encode("failed")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Bitset of summary-level session status flags.
///
/// Use bitwise checks instead of equality for non-terminal activity. For example,
/// `status & SessionStatus.InProgress` matches both ordinary in-progress turns
/// and turns that are paused waiting for input.
public struct SessionStatus: OptionSet, Codable, Sendable, Hashable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }

    /// Session is idle — no turn is active.
    public static let idle = SessionStatus(rawValue: 1)
    /// Session ended with an error.
    public static let error = SessionStatus(rawValue: 2)
    /// A turn is actively streaming.
    public static let inProgress = SessionStatus(rawValue: 8)
    /// A turn is in progress but blocked waiting for user input or tool confirmation.
    public static let inputNeeded = SessionStatus(rawValue: 24)
    /// The client has viewed this session since its last modification.
    public static let isRead = SessionStatus(rawValue: 32)
    /// The session has been archived by the client.
    public static let isArchived = SessionStatus(rawValue: 64)
}

/// Discriminant for {@link ChatOrigin} — how a chat came into existence.
public enum ChatOriginKind: Codable, Sendable, Equatable {
    /// User created the chat explicitly (e.g. via the host UI).
    case user
    /// Forked from an existing chat at a specific turn.
    case fork
    /// Created as an independent side conversation from a specific turn.
    case sideChat
    /// Spawned by a tool call running in another chat (e.g. a sub-agent delegation).
    case tool
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "user": self = .user
        case "fork": self = .fork
        case "sideChat": self = .sideChat
        case "tool": self = .tool
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .user: try container.encode("user")
        case .fork: try container.encode("fork")
        case .sideChat: try container.encode("sideChat")
        case .tool: try container.encode("tool")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// How a user can interact with a chat.
///
/// - `Full` — user can send messages and watch (default when absent)
/// - `ReadOnly` — user can watch but not send messages (e.g. agent team workers)
/// - `Hidden` — internal worker not shown in UI at all
///
/// Supports the agent-team pattern where a lead chat is fully interactive and
/// worker chats are read-only (visible for observability) or hidden (internal
/// implementation detail). The harness sets this based on the chat's role;
/// the UI uses it to show appropriate controls.
public enum ChatInteractivity: String, Codable, Sendable {
    /// User can send messages and watch (default when absent)
    case full = "full"
    /// User can watch but not send messages
    case readOnly = "read-only"
    /// Internal worker not shown in UI at all
    case hidden = "hidden"
}

/// Answer lifecycle state.
public enum ChatInputAnswerState: String, Codable, Sendable {
    case draft = "draft"
    case submitted = "submitted"
    case skipped = "skipped"
}

/// Answer value kind.
public enum ChatInputAnswerValueKind: Codable, Sendable, Equatable {
    case text
    case number
    case boolean
    case selected
    case selectedMany
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "text": self = .text
        case "number": self = .number
        case "boolean": self = .boolean
        case "selected": self = .selected
        case "selected-many": self = .selectedMany
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .text: try container.encode("text")
        case .number: try container.encode("number")
        case .boolean: try container.encode("boolean")
        case .selected: try container.encode("selected")
        case .selectedMany: try container.encode("selected-many")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Question/input control kind.
public enum ChatInputQuestionKind: Codable, Sendable, Equatable {
    case text
    case number
    case integer
    case boolean
    case singleSelect
    case multiSelect
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "text": self = .text
        case "number": self = .number
        case "integer": self = .integer
        case "boolean": self = .boolean
        case "single-select": self = .singleSelect
        case "multi-select": self = .multiSelect
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .text: try container.encode("text")
        case .number: try container.encode("number")
        case .integer: try container.encode("integer")
        case .boolean: try container.encode("boolean")
        case .singleSelect: try container.encode("single-select")
        case .multiSelect: try container.encode("multi-select")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// How a client completed an input request.
public enum ChatInputResponseKind: String, Codable, Sendable {
    case accept = "accept"
    case decline = "decline"
    case cancel = "cancel"
}

/// Discriminant for the kinds of outstanding input a session can surface in
/// {@link SessionState.inputNeeded}.
///
/// This is a general/typological union (not a lifecycle), so the discriminant is
/// a `*Kind`.
public enum SessionInputRequestKind: Codable, Sendable, Equatable {
    /// A user-facing elicitation mirrored from an unresolved chat response part.
    case chatInput
    /// A tool call awaiting parameter- or result-confirmation.
    case toolConfirmation
    /// A running tool the session wants an active client to execute.
    case toolClientExecution
    /// A tool call blocked on MCP authentication mid-execution.
    case toolAuthentication
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "chatInput": self = .chatInput
        case "toolConfirmation": self = .toolConfirmation
        case "toolClientExecution": self = .toolClientExecution
        case "toolAuthentication": self = .toolAuthentication
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .chatInput: try container.encode("chatInput")
        case .toolConfirmation: try container.encode("toolConfirmation")
        case .toolClientExecution: try container.encode("toolClientExecution")
        case .toolAuthentication: try container.encode("toolAuthentication")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// How a turn ended.
public enum TurnState: String, Codable, Sendable {
    case complete = "complete"
    case cancelled = "cancelled"
    case error = "error"
}

/// Discriminant for {@link MessageOrigin} — identifies who produced a message.
public enum MessageKind: Codable, Sendable, Equatable {
    /// Sent directly by the user.
    case user
    /// Produced by the agent itself rather than the user — for example, an agent
    /// that seeds the first message of a chat it spawned.
    case agent
    /// Produced by a tool rather than the user — for example, a tool that spawns a
    /// worker chat whose first message carries a seed prompt.
    case tool
    /// Sent by an automation run.
    case automation
    /// A system-generated notification rather than a direct user message.
    case systemNotification
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "user": self = .user
        case "agent": self = .agent
        case "tool": self = .tool
        case "automation": self = .automation
        case "systemNotification": self = .systemNotification
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .user: try container.encode("user")
        case .agent: try container.encode("agent")
        case .tool: try container.encode("tool")
        case .automation: try container.encode("automation")
        case .systemNotification: try container.encode("systemNotification")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Discriminant for {@link MessageAttachment} variants.
public enum MessageAttachmentKind: Codable, Sendable, Equatable {
    /// A simple, opaque attachment whose representation is described by the producer.
    case simple
    /// An attachment whose data is embedded inline as a base64 string.
    case embeddedResource
    /// An attachment that references a resource by URI.
    case resource
    /// An attachment that references annotations on an annotations channel.
    case annotations
    /// An attachment that references a bounded transcript from another chat.
    case chat
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "simple": self = .simple
        case "embeddedResource": self = .embeddedResource
        case "resource": self = .resource
        case "annotations": self = .annotations
        case "chat": self = .chat
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .simple: try container.encode("simple")
        case .embeddedResource: try container.encode("embeddedResource")
        case .resource: try container.encode("resource")
        case .annotations: try container.encode("annotations")
        case .chat: try container.encode("chat")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Discriminant for response part types.
public enum ResponsePartKind: Codable, Sendable, Equatable {
    case markdown
    case contentRef
    case toolCall
    case reasoning
    case systemNotification
    case inputRequest
    case error
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "markdown": self = .markdown
        case "contentRef": self = .contentRef
        case "toolCall": self = .toolCall
        case "reasoning": self = .reasoning
        case "systemNotification": self = .systemNotification
        case "inputRequest": self = .inputRequest
        case "error": self = .error
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .markdown: try container.encode("markdown")
        case .contentRef: try container.encode("contentRef")
        case .toolCall: try container.encode("toolCall")
        case .reasoning: try container.encode("reasoning")
        case .systemNotification: try container.encode("systemNotification")
        case .inputRequest: try container.encode("inputRequest")
        case .error: try container.encode("error")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Status of a tool call in the lifecycle state machine.
public enum ToolCallStatus: Codable, Sendable, Equatable {
    case streaming
    case pendingConfirmation
    case running
    /// Running paused because the MCP server backing this call needs
    /// authentication (typically step-up auth for insufficient scope,
    /// surfacing mid-execution). See {@link ToolCallAuthRequiredState}.
    case authRequired
    case pendingResultConfirmation
    case completed
    case cancelled
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "streaming": self = .streaming
        case "pending-confirmation": self = .pendingConfirmation
        case "running": self = .running
        case "auth-required": self = .authRequired
        case "pending-result-confirmation": self = .pendingResultConfirmation
        case "completed": self = .completed
        case "cancelled": self = .cancelled
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .streaming: try container.encode("streaming")
        case .pendingConfirmation: try container.encode("pending-confirmation")
        case .running: try container.encode("running")
        case .authRequired: try container.encode("auth-required")
        case .pendingResultConfirmation: try container.encode("pending-result-confirmation")
        case .completed: try container.encode("completed")
        case .cancelled: try container.encode("cancelled")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// How a tool call was confirmed for execution.
///
/// - `NotNeeded` — No confirmation required (auto-approved)
/// - `UserAction` — User explicitly approved
/// - `Setting` — Approved by a persistent user setting
public enum ToolCallConfirmationReason: Codable, Sendable, Equatable {
    case notNeeded
    case userAction
    case setting
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "not-needed": self = .notNeeded
        case "user-action": self = .userAction
        case "setting": self = .setting
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .notNeeded: try container.encode("not-needed")
        case .userAction: try container.encode("user-action")
        case .setting: try container.encode("setting")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Identifies a model judge as the source of a confirmation requirement.
public enum ToolCallRiskAssessmentKind: Codable, Sendable, Equatable {
    case judge
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "judge": self = .judge
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .judge: try container.encode("judge")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Lifecycle status of an asynchronous model-judge confirmation decision.
public enum ToolCallRiskAssessmentStatus: Codable, Sendable, Equatable {
    case loading
    case complete
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "loading": self = .loading
        case "complete": self = .complete
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .loading: try container.encode("loading")
        case .complete: try container.encode("complete")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Why a tool call was cancelled.
public enum ToolCallCancellationReason: String, Codable, Sendable {
    case denied = "denied"
    case skipped = "skipped"
    case resultDenied = "result-denied"
}

/// Whether a confirmation option represents an approval or denial action.
public enum ConfirmationOptionKind: Codable, Sendable, Equatable {
    case approve
    case deny
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "approve": self = .approve
        case "deny": self = .deny
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .approve: try container.encode("approve")
        case .deny: try container.encode("deny")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Identifies the source of a tool call's implementation.
public enum ToolCallContributorKind: Codable, Sendable, Equatable {
    case client
    case mCP
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "client": self = .client
        case "mcp": self = .mCP
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .client: try container.encode("client")
        case .mCP: try container.encode("mcp")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Discriminant for tool result content types.
public enum ToolResultContentType: Codable, Sendable, Equatable {
    case text
    case embeddedResource
    case resource
    case fileEdit
    case terminal
    case subagent
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "text": self = .text
        case "embeddedResource": self = .embeddedResource
        case "resource": self = .resource
        case "fileEdit": self = .fileEdit
        case "terminal": self = .terminal
        case "subagent": self = .subagent
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .text: try container.encode("text")
        case .embeddedResource: try container.encode("embeddedResource")
        case .resource: try container.encode("resource")
        case .fileEdit: try container.encode("fileEdit")
        case .terminal: try container.encode("terminal")
        case .subagent: try container.encode("subagent")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Discriminant for the kind of customization.
///
/// Top-level entries in {@link SessionState.customizations} and
/// {@link AgentInfo.customizations} are either container customizations
/// ({@link CustomizationType.Plugin | `Plugin`} or
/// {@link CustomizationType.Directory | `Directory`}) or
/// {@link CustomizationType.McpServer | `McpServer`} entries surfaced
/// directly by the host. The remaining types appear as children of a
/// container; skills may also be served by an MCP server.
public enum CustomizationType: Codable, Sendable, Equatable {
    case plugin
    case directory
    case agent
    case skill
    case prompt
    case rule
    case hook
    case mcpServer
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "plugin": self = .plugin
        case "directory": self = .directory
        case "agent": self = .agent
        case "skill": self = .skill
        case "prompt": self = .prompt
        case "rule": self = .rule
        case "hook": self = .hook
        case "mcpServer": self = .mcpServer
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .plugin: try container.encode("plugin")
        case .directory: try container.encode("directory")
        case .agent: try container.encode("agent")
        case .skill: try container.encode("skill")
        case .prompt: try container.encode("prompt")
        case .rule: try container.encode("rule")
        case .hook: try container.encode("hook")
        case .mcpServer: try container.encode("mcpServer")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Scope at which customization enablement is decided.
public enum CustomizationEnablementKind: Codable, Sendable, Equatable {
    case global
    case workspace
    case session
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "global": self = .global
        case "workspace": self = .workspace
        case "session": self = .session
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .global: try container.encode("global")
        case .workspace: try container.encode("workspace")
        case .session: try container.encode("session")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Discriminant values for {@link CustomizationLoadState}.
public enum CustomizationLoadStatus: String, Codable, Sendable {
    case loading = "loading"
    case loaded = "loaded"
    case degraded = "degraded"
    case error = "error"
}

/// Discriminant for terminal claim kinds.
public enum TerminalClaimKind: String, Codable, Sendable {
    case client = "client"
    case session = "session"
}

/// Lifecycle status of a terminal process.
public enum TerminalLifecycleStatus: String, Codable, Sendable {
    case running = "running"
    case exited = "exited"
}

/// Kind of {@link BackgroundWork}.
///
/// This is a general/typological union (not a lifecycle), so the discriminant is
/// a `*Kind`.
public enum BackgroundWorkKind: Codable, Sendable, Equatable {
    /// A shell command that continues after its initiating tool call returns.
    case shell
    /// A subagent running in the background.
    case subagent
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "shell": self = .shell
        case "subagent": self = .subagent
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .shell: try container.encode("shell")
        case .subagent: try container.encode("subagent")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Discriminant for the {@link McpServerState} union.
public enum McpServerStatus: Codable, Sendable, Equatable {
    /// Server has been registered but is not yet running.
    case starting
    /// Server is running and serving requests.
    case ready
    /// Server is reachable but requires additional authentication before it
    /// can start, or before it can serve a particular request. Carries the
    /// RFC 9728 Protected Resource Metadata the client needs to obtain a
    /// token; the client then pushes the token via the existing
    /// `authenticate` command.
    case authRequired
    /// Server failed to start, crashed, or otherwise transitioned to a fatal error.
    case error
    /// Server has been shut down.
    case stopped
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "starting": self = .starting
        case "ready": self = .ready
        case "authRequired": self = .authRequired
        case "error": self = .error
        case "stopped": self = .stopped
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .starting: try container.encode("starting")
        case .ready: try container.encode("ready")
        case .authRequired: try container.encode("authRequired")
        case .error: try container.encode("error")
        case .stopped: try container.encode("stopped")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Why an MCP server is currently in the {@link McpServerStatus.AuthRequired}
/// state. Mirrors the three failure modes defined by the
/// [MCP authorization spec](https://modelcontextprotocol.io/specification/2025-11-25/basic/authorization.md).
public enum McpAuthRequiredReason: Codable, Sendable, Equatable {
    /// No token has been provided yet (HTTP 401, no prior token).
    case required
    /// A previously valid token expired or was revoked (HTTP 401).
    case expired
    /// Step-up auth: a token is present but its scopes are insufficient for
    /// the requested operation (HTTP 403 with
    /// `WWW-Authenticate: Bearer error="insufficient_scope"`).
    ///
    /// Unlike {@link Required} and {@link Expired} — which typically surface
    /// before any tool work is in flight — `InsufficientScope` is almost
    /// always triggered by an MCP request issued mid-turn (a `tools/call`,
    /// `resources/read`, etc.). The host SHOULD pair the
    /// {@link McpServerAuthRequiredState} transition with
    /// {@link SessionStatus.InputNeeded} on
    /// {@link SessionSummary.status | the session} so the activity becomes
    /// visible at the session-summary level, and clients SHOULD watch for
    /// this kind on any
    /// {@link McpServerCustomization | MCP server} backing a running tool
    /// call so they can present an explicit "grant more access" affordance
    /// tied to the blocked tool call.
    case insufficientScope
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "required": self = .required
        case "expired": self = .expired
        case "insufficientScope": self = .insufficientScope
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .required: try container.encode("required")
        case .expired: try container.encode("expired")
        case .insufficientScope: try container.encode("insufficientScope")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Discriminant for the {@link ModelSourceState} union.
///
/// Stability: 1.0 - Early development.
public enum ModelSourceStatus: Codable, Sendable, Equatable {
    /// The agent is reading and validating the definition.
    case starting
    /// The source is usable, and its models are in the agent's catalog.
    case ready
    /// The source needs a credential before it can be used.
    case authRequired
    /// The source failed, or the host declined it.
    case error
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "starting": self = .starting
        case "ready": self = .ready
        case "authRequired": self = .authRequired
        case "error": self = .error
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .starting: try container.encode("starting")
        case .ready: try container.encode("ready")
        case .authRequired: try container.encode("authRequired")
        case .error: try container.encode("error")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// How long a registered model source lasts once its last contributing client
/// leaves.
///
/// Stability: 1.0 - Early development.
public enum ModelSourceRetentionPolicy: Codable, Sendable, Equatable {
    /// Removed when the last contributing client leaves, once running turns finish.
    case contributingClient
    /// Kept until a client removes it, or host policy expires it.
    case host
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "contributingClient": self = .contributingClient
        case "host": self = .host
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .contributingClient: try container.encode("contributingClient")
        case .host: try container.encode("host")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Why a model source needs a credential. Specific to model sources: the
/// shared `AuthRequiredReason` folds rejection and revocation into `expired`.
///
/// Stability: 1.0 - Early development.
public enum ModelSourceAuthRequiredReason: Codable, Sendable, Equatable {
    /// The host holds no credential yet.
    case required
    /// The credential's lifetime or lease lapsed. A client may renew it.
    case expired
    /// The endpoint refused the credential. Clients don't send a credential with
    /// the same {@link ModelSource.accountId} again.
    case rejected
    /// A client revoked the credential. Clients don't send one again without a user's action.
    case revoked
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "required": self = .required
        case "expired": self = .expired
        case "rejected": self = .rejected
        case "revoked": self = .revoked
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .required: try container.encode("required")
        case .expired: try container.encode("expired")
        case .rejected: try container.encode("rejected")
        case .revoked: try container.encode("revoked")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Computation lifecycle of a {@link ChangesetState}.
public enum ChangesetStatus: Codable, Sendable, Equatable {
    /// The server is computing this changeset for the first time.
    case computing
    /// The server is recomputing this changeset. {@link ChangesetState.files}
    /// remains the previous completed result while recomputation is in progress,
    /// including when that result is an empty array.
    case recomputing
    /// The changeset has been fully computed and is up-to-date.
    case ready
    /// Computation failed. The cause is described by
    /// {@link ChangesetState.error}.
    case error
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "computing": self = .computing
        case "recomputing": self = .recomputing
        case "ready": self = .ready
        case "error": self = .error
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .computing: try container.encode("computing")
        case .recomputing: try container.encode("recomputing")
        case .ready: try container.encode("ready")
        case .error: try container.encode("error")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Bitset flags describing host-reported activity on a {@link ChangesetFile}.
public struct ChangesetFileStatus: OptionSet, Codable, Sendable, Hashable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }

    /// The host reports an ongoing edit to this file.
    public static let editing = ChangesetFileStatus(rawValue: 1)
}

/// Execution lifecycle of a {@link ChangesetOperation}.
///
/// An operation is invoked imperatively via `invokeChangesetOperation`, but
/// its progress and outcome are reflected back into changeset state so that
/// every subscriber observes a consistent view (e.g. a spinner on a "Create
/// Pull Request" button, or an inline error after a failed "revert").
public enum ChangesetOperationStatus: Codable, Sendable, Equatable {
    /// The operation is ready to be invoked. This is the default when
    /// {@link ChangesetOperation.status} is omitted.
    case idle
    /// An invocation of this operation is currently in flight.
    case running
    /// The most recent invocation failed. The cause is described by
    /// {@link ChangesetOperation.error}.
    case error
    /// The operation is currently disabled and cannot be invoked.
    case disabled
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "idle": self = .idle
        case "running": self = .running
        case "error": self = .error
        case "disabled": self = .disabled
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .idle: try container.encode("idle")
        case .running: try container.encode("running")
        case .error: try container.encode("error")
        case .disabled: try container.encode("disabled")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Where a {@link ChangesetOperation} can be invoked.
public enum ChangesetOperationScope: Codable, Sendable, Equatable {
    /// Applies to the whole changeset.
    case changeset
    /// Applies to a single file within the changeset.
    case resource
    /// Applies to a line range within a single file.
    case range
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "changeset": self = .changeset
        case "resource": self = .resource
        case "range": self = .range
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .changeset: try container.encode("changeset")
        case .resource: try container.encode("resource")
        case .range: try container.encode("range")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Discriminant for {@link ResourceChange.type}.
public enum ResourceChangeType: String, Codable, Sendable {
    case added = "added"
    case updated = "updated"
    case deleted = "deleted"
}

/// Discriminant describing the durable provenance of a session.
public enum SessionOriginKind: Codable, Sendable, Equatable {
    /// The session was created as part of an automation run.
    case automation
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "automation": self = .automation
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .automation: try container.encode("automation")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Operations the host currently permits for an automation.
///
/// The list on {@link AutomationEntry.operations} is authoritative and may
/// change over time. Clients MUST NOT infer permission from capabilities alone:
/// capabilities describe what the host implementation can support, while
/// operations describe what is allowed for this particular automation now.
public enum AutomationOperation: Codable, Sendable, Equatable {
    /// Replace editable fields using {@link AutomationUpdateRequestedAction | `automation/updateRequested`}.
    case update
    /// Permanently remove the automation using {@link AutomationRemovedAction | `automation/removed`}.
    case remove
    /// Start a manual run using {@link RunAutomationParams | runAutomation}.
    case run
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "update": self = .update
        case "remove": self = .remove
        case "run": self = .run
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .update: try container.encode("update")
        case .remove: try container.encode("remove")
        case .run: try container.encode("run")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// How a host handles schedule occurrences missed while automatic execution was
/// unavailable.
public enum AutomationMisfirePolicy: Codable, Sendable, Equatable {
    /// Discard missed occurrences and wait for the next future occurrence.
    case skip
    /// Start at most one catch-up run when execution becomes available, regardless
    /// of how many occurrences were missed.
    case runOnce
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "skip": self = .skip
        case "runOnce": self = .runOnce
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .skip: try container.encode("skip")
        case .runOnce: try container.encode("runOnce")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Discriminant for automatic trigger definitions.
public enum AutomationTriggerKind: String, Codable, Sendable {
    /// A portable recurring {@link AutomationSchedule}.
    case schedule = "schedule"
    /// A host-defined external event discovered from trigger definitions.
    case event = "event"
    /// A single {@link AutomationOneTimeTrigger.runAt | scheduled time}.
    case oneTime = "oneTime"
}

/// Discriminant for an {@link AutomationDisableCondition}.
public enum AutomationDisableConditionKind: String, Codable, Sendable {
    /// Stop scheduling after a fixed number of scheduled runs.
    case afterRuns = "afterRuns"
    /// Stop scheduling once a wall-clock date passes.
    case afterDate = "afterDate"
}

/// Discriminant for an {@link AutomationTarget}.
public enum AutomationTargetKind: Codable, Sendable, Equatable {
    /// Each run creates a session.
    case newSession
    /// Each run continues the session of the automation's previous run.
    case previousSession
    /// Each run sends its message to one existing chat.
    case chat
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "newSession": self = .newSession
        case "previousSession": self = .previousSession
        case "chat": self = .chat
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .newSession: try container.encode("newSession")
        case .previousSession: try container.encode("previousSession")
        case .chat: try container.encode("chat")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Lifecycle status of one automation run.
///
/// `completed`, `failed`, and `cancelled` are terminal. A run remains `running`
/// while its work in a linked session awaits input or client-side work; linked
/// session state is authoritative for those interactions.
public enum AutomationRunStatus: String, Codable, Sendable {
    /// The durable run record exists but execution has not started.
    case pending = "pending"
    /// The run's work in linked sessions is executing or awaiting interaction.
    case running = "running"
    /// Execution finished successfully.
    case completed = "completed"
    /// Execution ended with an error.
    case failed = "failed"
    /// Execution ended because cancellation was accepted.
    case cancelled = "cancelled"
}

/// Discriminant describing what created an automation run.
public enum AutomationRunOriginKind: String, Codable, Sendable {
    /// A client explicitly invoked {@link RunAutomationParams | runAutomation}.
    case manual = "manual"
    /// An automatic schedule or event trigger fired.
    case trigger = "trigger"
}

/// Discriminant for {@link SearchTarget}.
///
/// Stability: 1.0 - Early development.
public enum SearchTargetKind: Codable, Sendable, Equatable {
    /// File paths.
    case fileNames
    /// The text content of files.
    case fileText
    /// The host's sessions.
    case sessions
    /// The text of chat requests and responses.
    case chatMessages
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "fileNames": self = .fileNames
        case "fileText": self = .fileText
        case "sessions": self = .sessions
        case "chatMessages": self = .chatMessages
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .fileNames: try container.encode("fileNames")
        case .fileText: try container.encode("fileText")
        case .sessions: try container.encode("sessions")
        case .chatMessages: try container.encode("chatMessages")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Discriminant for {@link SearchResult}.
///
/// Stability: 1.0 - Early development.
public enum SearchResultKind: Codable, Sendable, Equatable {
    case fileName
    case fileText
    case session
    case chatMessage
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "fileName": self = .fileName
        case "fileText": self = .fileText
        case "session": self = .session
        case "chatMessage": self = .chatMessage
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .fileName: try container.encode("fileName")
        case .fileText: try container.encode("fileText")
        case .session: try container.encode("session")
        case .chatMessage: try container.encode("chatMessage")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Lifecycle status of a search.
///
/// Stability: 1.0 - Early development.
public enum SearchLifecycleStatus: Codable, Sendable, Equatable {
    /// The query changed and the host has not replaced the results yet.
    /// {@link SearchState.results} belong to the previous query.
    case pending
    /// The host is searching.
    case running
    /// The host found every result for the query.
    case completed
    /// The search failed.
    case failed
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "pending": self = .pending
        case "running": self = .running
        case "completed": self = .completed
        case "failed": self = .failed
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .pending: try container.encode("pending")
        case .running: try container.encode("running")
        case .completed: try container.encode("completed")
        case .failed: try container.encode("failed")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Why a search completed.
///
/// Stability: 1.0 - Early development.
public enum SearchCompletionReason: Codable, Sendable, Equatable {
    /// The host searched every target.
    case exhausted
    /// The host stopped at the result limit. More results may exist.
    case limitReached
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "exhausted": self = .exhausted
        case "limitReached": self = .limitReached
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .exhausted: try container.encode("exhausted")
        case .limitReached: try container.encode("limitReached")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Discriminant for {@link ModelMessage}.
///
/// Stability: 1.0 - Early development.
public enum ModelMessageRole: Codable, Sendable, Equatable {
    /// Instructions for the model.
    case system
    /// Input from the caller, including tool results.
    case user
    /// Output from a model.
    case assistant
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "system": self = .system
        case "user": self = .user
        case "assistant": self = .assistant
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .system: try container.encode("system")
        case .user: try container.encode("user")
        case .assistant: try container.encode("assistant")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Discriminant for {@link ModelUserPart}.
///
/// Stability: 1.0 - Early development.
public enum ModelInputPartKind: Codable, Sendable, Equatable {
    /// Plain text.
    case text
    /// Inline binary content, such as an image.
    case data
    /// The result of a tool call.
    case toolResult
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "text": self = .text
        case "data": self = .data
        case "toolResult": self = .toolResult
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .text: try container.encode("text")
        case .data: try container.encode("data")
        case .toolResult: try container.encode("toolResult")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Lifecycle status of a model response.
///
/// Stability: 1.0 - Early development.
public enum ModelResponseLifecycleStatus: Codable, Sendable, Equatable {
    /// The model call is queued or running.
    case running
    /// The model finished. Final.
    case completed
    /// The model call failed. Final.
    case failed
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "running": self = .running
        case "completed": self = .completed
        case "failed": self = .failed
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .running: try container.encode("running")
        case .completed: try container.encode("completed")
        case .failed: try container.encode("failed")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

/// Why a model stopped.
///
/// Stability: 1.0 - Early development.
public enum ModelStopReason: Codable, Sendable, Equatable {
    /// The model finished its answer.
    case endTurn
    /// The model reached an output limit: `maxOutputTokens`, a host limit, or its own.
    case maxOutputTokens
    /// The model stopped to call tools. Only when `parts` has a tool call.
    case toolCalls
    /// The provider stopped the output with a content filter.
    case contentFiltered
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "endTurn": self = .endTurn
        case "maxOutputTokens": self = .maxOutputTokens
        case "toolCalls": self = .toolCalls
        case "contentFiltered": self = .contentFiltered
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .endTurn: try container.encode("endTurn")
        case .maxOutputTokens: try container.encode("maxOutputTokens")
        case .toolCalls: try container.encode("toolCalls")
        case .contentFiltered: try container.encode("contentFiltered")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

// MARK: - State Types

/// Present when the host supports `createTcpConnection`.
///
/// A client creates a connection with `createTcpConnection`, then subscribes to
/// its channel with windowed delivery. A TCP channel's state is an
/// {@link EmptyState}; its data is sent in `tcp/data` and `tcp/eof`
/// notifications. TCP connections do not survive the loss of the AHP connection.
///
/// Stability: 1.0 - Early development.
public struct TcpConnectionsCapability: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

/// Limits on data that one peer receives on a windowed subscription.
///
/// All sizes are UTF-16 bytes: two bytes for each UTF-16 code unit of a JSON-RPC
/// message's complete text, as sent. For a `channel/frame` notification, this
/// includes its envelope and escape characters. The same size is used for the
/// window, credit, and `maxFrameBytes`. There is no negotiated limit on the
/// size of a complete data message. Outstanding data is always less than
/// `windowBytes + maxFrameBytes`.
///
/// Stability: 1.0 - Early development.
public struct ChannelReceiveLimits: Codable, Sendable, Equatable {
    /// The target amount of outstanding data. This is a soft target.
    /// The sender MUST NOT send a data message or frame while outstanding data
    /// is equal to or greater than this value. The last message or frame sent
    /// before the window is full can go past it, so a message that fits within
    /// `maxFrameBytes` can be sent whole even when it is larger than the
    /// remaining credit.
    public var windowBytes: Int
    /// The largest JSON-RPC message that the sender can send for a data message.
    /// This is a hard limit, and MUST be at least 1024. For a `channel/frame`
    /// notification, it includes the envelope and escape characters. A larger data
    /// message MUST be split into smaller messages or sent in frames.
    public var maxFrameBytes: Int

    public init(
        windowBytes: Int,
        maxFrameBytes: Int
    ) {
        self.windowBytes = windowBytes
        self.maxFrameBytes = maxFrameBytes
    }
}

/// The limits that the server accepted for a windowed subscription.
///
/// The client ID and channel URI identify the subscription. All counters start at
/// zero when the subscription starts.
///
/// Stability: 1.0 - Early development.
public struct ChannelFlowControl: Codable, Sendable, Equatable {
    /// Limits for data that the server sends to the client.
    public var clientReceive: ChannelReceiveLimits
    /// Limits for data that the client sends to the server.
    public var hostReceive: ChannelReceiveLimits

    public init(
        clientReceive: ChannelReceiveLimits,
        hostReceive: ChannelReceiveLimits
    ) {
        self.clientReceive = clientReceive
        self.hostReceive = hostReceive
    }
}

/// A windowed subscription that the server kept after reconnection.
///
/// The subscription's counters start at zero on the new connection. If a
/// channel that the client requested is not in the result, the subscription was
/// not kept. The client discards the old subscription and, for a byte stream,
/// closes the stream.
///
/// Stability: 1.0 - Early development.
public struct ResumedChannelSubscription: Codable, Sendable, Equatable {
    /// The URI of the windowed subscription.
    public var channel: String
    /// The limits that the server accepted for the new connection, as in a
    /// `subscribe` result. The server MAY lower the limits that the client offered
    /// in its request, and MUST NOT raise them.
    public var flowControl: ChannelFlowControl
    /// How the server resumes sending data.
    public var recovery: ChannelRecoveryKind

    public init(
        channel: String,
        flowControl: ChannelFlowControl,
        recovery: ChannelRecoveryKind
    ) {
        self.channel = channel
        self.flowControl = flowControl
        self.recovery = recovery
    }
}

public struct Icon: Codable, Sendable, Equatable {
    /// A standard URI pointing to an icon resource. May be an HTTP/HTTPS URL or a
    /// `data:` URI with Base64-encoded image data.
    ///
    /// Consumers SHOULD take steps to ensure URLs serving icons are from the
    /// same domain as the client/server or a trusted domain.
    ///
    /// Consumers SHOULD take appropriate precautions when consuming SVGs as they can contain
    /// executable JavaScript.
    public var src: String
    /// Optional MIME type override if the source MIME type is missing or generic.
    /// For example: `"image/png"`, `"image/jpeg"`, or `"image/svg+xml"`.
    public var contentType: String?
    /// Optional array of strings that specify sizes at which the icon can be used.
    /// Each string should be in WxH format (e.g., `"48x48"`, `"96x96"`) or `"any"` for scalable formats like SVG.
    ///
    /// If not provided, the client should assume that the icon can be used at any size.
    public var sizes: [String]?
    /// Optional specifier for the theme this icon is designed for. `"light"` indicates
    /// the icon is designed to be used with a light background, and `"dark"` indicates
    /// the icon is designed to be used with a dark background.
    ///
    /// If not provided, the client should assume the icon can be used with any theme.
    public var theme: String?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case src
        case contentType
        case sizes
        case theme
    }

    public init(
        src: String,
        contentType: String? = nil,
        sizes: [String]? = nil,
        theme: String? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.src = src
        self.contentType = contentType
        self.sizes = sizes
        self.theme = theme
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.src = try container.decode(String.self, forKey: .src)
        self.contentType = try container.decodeIfPresent(String.self, forKey: .contentType)
        self.sizes = try container.decodeIfPresent([String].self, forKey: .sizes)
        self.theme = try container.decodeIfPresent(String.self, forKey: .theme)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.src, forKey: .src)
        try container.encodeIfPresent(self.contentType, forKey: .contentType)
        try container.encodeIfPresent(self.sizes, forKey: .sizes)
        try container.encodeIfPresent(self.theme, forKey: .theme)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct ProtectedResourceMetadata: Codable, Sendable, Equatable {
    /// REQUIRED. The protected resource's resource identifier, a URL using the
    /// `https` scheme with no fragment component (e.g. `"https://api.github.com"`).
    public var resource: String
    /// OPTIONAL. Human-readable name of the protected resource.
    public var resourceName: String?
    /// OPTIONAL. JSON array of OAuth authorization server identifier URLs.
    public var authorizationServers: [String]?
    /// OPTIONAL. URL of the protected resource's JWK Set document.
    public var jwksUri: String?
    /// RECOMMENDED. JSON array of OAuth 2.0 scope values used in authorization requests.
    public var scopesSupported: [String]?
    /// OPTIONAL. JSON array of Bearer Token presentation methods supported.
    public var bearerMethodsSupported: [String]?
    /// OPTIONAL. JSON array of JWS signing algorithms supported.
    public var resourceSigningAlgValuesSupported: [String]?
    /// OPTIONAL. URL of human-readable documentation for the resource.
    public var resourceDocumentation: String?
    /// OPTIONAL. URL of the resource's data-usage policy.
    public var resourcePolicyUri: String?
    /// OPTIONAL. URL of the resource's terms of service.
    public var resourceTosUri: String?
    /// AHP extension. Whether authentication is required for this resource.
    ///
    /// - `true` (default) — the agent cannot be used without a valid token.
    /// The server SHOULD return `AuthRequired` (`-32007`) if the client
    /// attempts to use the agent without authenticating.
    /// - `false` — the agent works without authentication but MAY offer
    /// enhanced capabilities when a token is provided.
    ///
    /// Clients SHOULD treat an absent field the same as `true`.
    public var required: Bool?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case resource
        case resourceName = "resource_name"
        case authorizationServers = "authorization_servers"
        case jwksUri = "jwks_uri"
        case scopesSupported = "scopes_supported"
        case bearerMethodsSupported = "bearer_methods_supported"
        case resourceSigningAlgValuesSupported = "resource_signing_alg_values_supported"
        case resourceDocumentation = "resource_documentation"
        case resourcePolicyUri = "resource_policy_uri"
        case resourceTosUri = "resource_tos_uri"
        case required
    }

    public init(
        resource: String,
        resourceName: String? = nil,
        authorizationServers: [String]? = nil,
        jwksUri: String? = nil,
        scopesSupported: [String]? = nil,
        bearerMethodsSupported: [String]? = nil,
        resourceSigningAlgValuesSupported: [String]? = nil,
        resourceDocumentation: String? = nil,
        resourcePolicyUri: String? = nil,
        resourceTosUri: String? = nil,
        required: Bool? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.resource = resource
        self.resourceName = resourceName
        self.authorizationServers = authorizationServers
        self.jwksUri = jwksUri
        self.scopesSupported = scopesSupported
        self.bearerMethodsSupported = bearerMethodsSupported
        self.resourceSigningAlgValuesSupported = resourceSigningAlgValuesSupported
        self.resourceDocumentation = resourceDocumentation
        self.resourcePolicyUri = resourcePolicyUri
        self.resourceTosUri = resourceTosUri
        self.required = required
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.resource = try container.decode(String.self, forKey: .resource)
        self.resourceName = try container.decodeIfPresent(String.self, forKey: .resourceName)
        self.authorizationServers = try container.decodeIfPresent([String].self, forKey: .authorizationServers)
        self.jwksUri = try container.decodeIfPresent(String.self, forKey: .jwksUri)
        self.scopesSupported = try container.decodeIfPresent([String].self, forKey: .scopesSupported)
        self.bearerMethodsSupported = try container.decodeIfPresent([String].self, forKey: .bearerMethodsSupported)
        self.resourceSigningAlgValuesSupported = try container.decodeIfPresent([String].self, forKey: .resourceSigningAlgValuesSupported)
        self.resourceDocumentation = try container.decodeIfPresent(String.self, forKey: .resourceDocumentation)
        self.resourcePolicyUri = try container.decodeIfPresent(String.self, forKey: .resourcePolicyUri)
        self.resourceTosUri = try container.decodeIfPresent(String.self, forKey: .resourceTosUri)
        self.required = try container.decodeIfPresent(Bool.self, forKey: .required)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.resource, forKey: .resource)
        try container.encodeIfPresent(self.resourceName, forKey: .resourceName)
        try container.encodeIfPresent(self.authorizationServers, forKey: .authorizationServers)
        try container.encodeIfPresent(self.jwksUri, forKey: .jwksUri)
        try container.encodeIfPresent(self.scopesSupported, forKey: .scopesSupported)
        try container.encodeIfPresent(self.bearerMethodsSupported, forKey: .bearerMethodsSupported)
        try container.encodeIfPresent(self.resourceSigningAlgValuesSupported, forKey: .resourceSigningAlgValuesSupported)
        try container.encodeIfPresent(self.resourceDocumentation, forKey: .resourceDocumentation)
        try container.encodeIfPresent(self.resourcePolicyUri, forKey: .resourcePolicyUri)
        try container.encodeIfPresent(self.resourceTosUri, forKey: .resourceTosUri)
        try container.encodeIfPresent(self.required, forKey: .required)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct RootState: Codable, Sendable, Equatable {
    /// Available agent backends and their models
    public var agents: [AgentInfo]
    /// Number of active (non-disposed) sessions on the server
    public var activeSessions: Int?
    /// Known terminals on the server. Subscribe to individual terminal URIs for full state.
    public var terminals: [TerminalInfo]?
    /// Agent host configuration schema and current values
    public var config: RootConfigState?
    /// Model sources on this host, keyed by `id`: the sources agents offer
    /// models from, including ones clients registered. Clients use them to
    /// label and group each agent's {@link AgentInfo.models}.
    ///
    /// Stability: 1.0 - Early development.
    public var modelSources: [ModelSource]?
    /// Additional implementation-defined metadata about the agent host itself.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case agents
        case activeSessions
        case terminals
        case config
        case modelSources
        case meta = "_meta"
    }

    public init(
        agents: [AgentInfo],
        activeSessions: Int? = nil,
        terminals: [TerminalInfo]? = nil,
        config: RootConfigState? = nil,
        modelSources: [ModelSource]? = nil,
        meta: [String: AnyCodable]? = nil
    ) {
        self.agents = agents
        self.activeSessions = activeSessions
        self.terminals = terminals
        self.config = config
        self.modelSources = modelSources
        self.meta = meta
    }
}

public struct RootConfigState: Codable, Sendable, Equatable {
    /// JSON Schema describing available configuration properties
    public var schema: ConfigSchema
    /// Current configuration values
    public var values: [String: AnyCodable]

    public init(
        schema: ConfigSchema,
        values: [String: AnyCodable]
    ) {
        self.schema = schema
        self.values = values
    }
}

public struct AgentInfo: Codable, Sendable, Equatable {
    /// Agent provider ID (e.g. `'copilot'`)
    public var provider: String
    /// Human-readable name
    public var displayName: String
    /// Description string
    public var description: String
    /// Available models for this agent
    public var models: [SessionModelInfo]
    /// Protected resources this agent requires authentication for.
    ///
    /// Each entry describes an OAuth 2.0 protected resource using
    /// [RFC 9728](https://datatracker.ietf.org/doc/html/rfc9728) semantics.
    /// Clients should obtain tokens from the declared `authorization_servers`
    /// and push them via the `authenticate` command before creating sessions
    /// with this agent.
    public var protectedResources: [ProtectedResourceMetadata]?
    /// Customizations associated with this agent.
    ///
    /// Either container customizations —
    /// {@link PluginCustomization | `PluginCustomization`} entries the agent
    /// bundles, plus {@link DirectoryCustomization | `DirectoryCustomization`}
    /// entries it watches in any workspace it's used with — or top-level
    /// {@link McpServerCustomization | `McpServerCustomization`} entries
    /// the agent host declares directly. When a session is created with
    /// this agent, these entries are augmented (e.g. directory URIs are
    /// resolved against the workspace, children are parsed) and propagated
    /// into the session's `customizations` list.
    public var customizations: [Customization]?
    /// Static capabilities the agent advertises about itself. Clients use these
    /// to gate features (multi-chat, fork) instead of switching on the provider
    /// id.
    public var capabilities: AgentCapabilities?
    /// Icons for UI display, such as in an agent picker.
    public var icons: [Icon]?
    /// Additional implementation-defined metadata for this agent.
    /// MUST NOT contain a credential.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI.
    public var meta: [String: AnyCodable]?
    /// The model, and options, this agent recommends for small, fast utility
    /// requests, such as titles and summaries. It names a model in
    /// {@link models} that has {@link SessionModelInfo.modelResponses}, hidden or
    /// not. Advice only: a client still names a model in each call, and the host
    /// never substitutes one.
    ///
    /// Stability: 1.0 - Early development.
    public var utilityModel: ModelSelection?

    enum CodingKeys: String, CodingKey {
        case provider
        case displayName
        case description
        case models
        case protectedResources
        case customizations
        case capabilities
        case icons
        case meta = "_meta"
        case utilityModel
    }

    public init(
        provider: String,
        displayName: String,
        description: String,
        models: [SessionModelInfo],
        protectedResources: [ProtectedResourceMetadata]? = nil,
        customizations: [Customization]? = nil,
        capabilities: AgentCapabilities? = nil,
        icons: [Icon]? = nil,
        meta: [String: AnyCodable]? = nil,
        utilityModel: ModelSelection? = nil
    ) {
        self.provider = provider
        self.displayName = displayName
        self.description = description
        self.models = models
        self.protectedResources = protectedResources
        self.customizations = customizations
        self.capabilities = capabilities
        self.icons = icons
        self.meta = meta
        self.utilityModel = utilityModel
    }
}

public struct AgentCapabilities: Codable, Sendable, Equatable {
    /// The agent can host more than one concurrent chat per session. When absent,
    /// clients MUST NOT call `createChat` to open chats beyond the default one the
    /// session starts with. An empty object `{}` advertises multi-chat without
    /// source-based creation; set {@link MultipleChatsCapability.fork} or
    /// {@link MultipleChatsCapability.sideChat} to allow the corresponding
    /// creation mode.
    public var multipleChats: MultipleChatsCapability?
    /// The session's agent can be granted tool access to more than one working
    /// directory. The directories are treated as equal peers except where the
    /// agent advertises a protected primary-slot option (some backends pin or
    /// replace their first directory as a process root).
    ///
    /// When absent, clients MUST NOT mutate a session's or chat's working-directory
    /// set and MUST NOT set more than one entry in
    /// {@link CreateSessionParams.workingDirectories}.
    public var multipleWorkingDirectories: MultipleWorkingDirectoriesCapability?
    /// The agent serves models from registered model sources, in the listed
    /// definition formats.
    ///
    /// Stability: 1.0 - Early development.
    public var modelSourceRegistration: ModelSourceRegistrationCapability?

    public init(
        multipleChats: MultipleChatsCapability? = nil,
        multipleWorkingDirectories: MultipleWorkingDirectoriesCapability? = nil,
        modelSourceRegistration: ModelSourceRegistrationCapability? = nil
    ) {
        self.multipleChats = multipleChats
        self.multipleWorkingDirectories = multipleWorkingDirectories
        self.modelSourceRegistration = modelSourceRegistration
    }
}

public struct MultipleChatsCapability: Codable, Sendable, Equatable {
    /// The agent can fork a chat from a specific turn. When absent or `false`,
    /// clients MUST NOT pass a {@link ChatSource} with `kind: "fork"` to
    /// `createChat`.
    /// Forking always implies multi-chat support.
    public var fork: Bool?
    /// The agent can create a side chat from a specific turn. When absent or
    /// `false`, clients MUST NOT pass a {@link ChatSource} with
    /// `kind: "sideChat"` to `createChat`.
    ///
    /// A side chat receives the source turn as context without copying the source
    /// transcript into its own visible history. The source is identified by a
    /// stable `turnId`, which the host resolves against the source chat's current
    /// `activeTurn` or retained history. When it names the current active turn,
    /// the host snapshots the available partial assistant response at creation
    /// time. Side-chat support always implies multi-chat support.
    public var sideChat: Bool?

    public init(
        fork: Bool? = nil,
        sideChat: Bool? = nil
    ) {
        self.fork = fork
        self.sideChat = sideChat
    }
}

public struct MultipleWorkingDirectoriesCapability: Codable, Sendable, Equatable {
    /// The agent's **first** working directory (index `0` of
    /// {@link CreateSessionParams.workingDirectories}) is an immutable primary:
    /// its URI is fixed for the lifetime of the session — clients MUST NOT remove,
    /// reorder, or replace it. Additional directories after it remain equal peers
    /// that can be added and removed freely. When
    /// {@link primaryReplacement} is also `true`, clients that recognize that
    /// capability MUST instead treat the primary as protected and replaceable.
    ///
    /// Advertised by backends whose agent process is rooted at a single directory
    /// that cannot change once the session has started. A backend MAY also
    /// advertise this with {@link primaryReplacement} for compatibility with
    /// clients that do not recognize the newer capability: those clients retain
    /// the safe immutable-primary behavior, while newer clients allow only the
    /// targeted replacement action. When both are absent or `false`, all
    /// directories are equal peers.
    public var immutablePrimary: Bool?
    /// The agent's first working-directory slot (index `0`) is a protected primary
    /// whose URI can be atomically replaced with
    /// `session/workingDirectoryReplaced`. Clients MUST NOT remove that slot with
    /// generic membership actions; additional directories remain equal peers.
    ///
    /// Backends use this when their cwd-bearing directory can move during a
    /// session. It MAY be `true` together with {@link immutablePrimary}; this
    /// preserves the immutable-primary guarantee for older clients that do not
    /// recognize this capability. Clients that recognize this capability MUST
    /// allow a targeted replacement even when `immutablePrimary` is also `true`.
    public var primaryReplacement: Bool?

    public init(
        immutablePrimary: Bool? = nil,
        primaryReplacement: Bool? = nil
    ) {
        self.immutablePrimary = immutablePrimary
        self.primaryReplacement = primaryReplacement
    }
}

/// Options for the {@link AgentCapabilities.modelSourceRegistration} capability.
///
/// Stability: 1.0 - Early development.
public struct ModelSourceRegistrationCapability: Codable, Sendable, Equatable {
    /// Definition formats the agent reads, most preferred first.
    public var formats: [ModelSourceFormatInfo]

    public init(
        formats: [ModelSourceFormatInfo]
    ) {
        self.formats = formats
    }
}

/// A definition format an agent reads. An object so it can grow, for example
/// with a JSON Schema for the format's definitions.
///
/// Stability: 1.0 - Early development.
public struct ModelSourceFormatInfo: Codable, Sendable, Equatable {
    /// A {@link ModelSourceRegistration.format} value.
    public var format: String

    public init(
        format: String
    ) {
        self.format = format
    }
}

/// A source that an agent provider offers models from, such as a service,
/// subscription, or endpoint. The host lists the sources an agent provides
/// itself, and clients can register more with a definition.
///
/// Stability: 1.0 - Early development.
public struct ModelSource: Codable, Sendable, Equatable {
    /// Host-unique ID, chosen by whoever registers the source. Also the
    /// {@link SessionModelInfo.modelSourceId} of its models.
    public var id: String
    /// Agent provider whose agent serves the source's models.
    public var provider: String
    /// Human-readable name.
    public var displayName: String
    /// Icons for UI display.
    public var icons: [Icon]?
    /// How the source was registered. Absent on a source the agent provides
    /// itself.
    public var registration: ModelSourceRegistration?
    /// The source's status.
    public var state: ModelSourceState
    /// RFC 9728 metadata for the endpoint a registered source's credential is
    /// for. Present whenever the source takes a credential, in every state, so
    /// any client can deliver or rotate one.
    ///
    /// `credentialResource.resource` is the endpoint URL as the definition
    /// names it, in any scheme the agent supports (for example
    /// `http://localhost:11434/v1`). It's the value a client passes back as
    /// `authenticate({ resource })`.
    public var credentialResource: ProtectedResourceMetadata?
    /// The {@link AuthenticateParams.accountId} sent with the credential the
    /// host most recently accepted.
    public var accountId: String?
    /// Additional implementation-defined metadata for this model source.
    /// MUST NOT contain a credential.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case id
        case provider
        case displayName
        case icons
        case registration
        case state
        case credentialResource
        case accountId
        case meta = "_meta"
    }

    public init(
        id: String,
        provider: String,
        displayName: String,
        icons: [Icon]? = nil,
        registration: ModelSourceRegistration? = nil,
        state: ModelSourceState,
        credentialResource: ProtectedResourceMetadata? = nil,
        accountId: String? = nil,
        meta: [String: AnyCodable]? = nil
    ) {
        self.id = id
        self.provider = provider
        self.displayName = displayName
        self.icons = icons
        self.registration = registration
        self.state = state
        self.credentialResource = credentialResource
        self.accountId = accountId
        self.meta = meta
    }
}

/// How a client, or the host from its own configuration, registered a model
/// source.
///
/// Stability: 1.0 - Early development.
public struct ModelSourceRegistration: Codable, Sendable, Equatable {
    /// The format of `definition`: the `format` of one of the agent's
    /// {@link ModelSourceRegistrationCapability.formats}.
    ///
    /// Agents choose the formats they read. Some may read these common names:
    ///
    /// - `'openaiCompatible'`: an endpoint that implements OpenAI's API.
    /// - `'anthropic'`: an endpoint that implements Anthropic's Messages API.
    /// - `'azureOpenai'`: an Azure OpenAI deployment.
    /// - `'gemini'`: Google's Gemini API.
    ///
    /// Other formats are named with a namespace, such as
    /// `example.com/model-source@1`, so they don't collide.
    public var format: String
    /// How to reach the source, in `format`: endpoint, wire API, models, and so
    /// on. The agent reads it. Every client can read it, so it MUST NOT contain
    /// a credential.
    ///
    /// An agent that reads one of the common format names might expect a shape
    /// like `{ endpoint, wireApi?, apiVersion?, models? }`, where `endpoint` is
    /// the API's base URI and each `models` entry is `{ id, name?,
    /// maxContextWindow?, maxOutputTokens?, supportsVision?, supportsTools? }`,
    /// named as in {@link SessionModelInfo}.
    public var definition: [String: AnyCodable]

    public init(
        format: String,
        definition: [String: AnyCodable]
    ) {
        self.format = format
        self.definition = definition
    }
}

/// The agent is reading and validating the definition, or listing the
/// source's models again after a credential change.
///
/// Stability: 1.0 - Early development.
public struct ModelSourceStartingState: Codable, Sendable, Equatable {
    public var kind: ModelSourceStatus

    public init(
        kind: ModelSourceStatus
    ) {
        self.kind = kind
    }
}

/// The source is usable, and its models are in the catalog of the agent named
/// by the model source's `provider`. They stay listed through later `starting`
/// and `authRequired` states.
///
/// Stability: 1.0 - Early development.
public struct ModelSourceReadyState: Codable, Sendable, Equatable {
    public var kind: ModelSourceStatus

    public init(
        kind: ModelSourceStatus
    ) {
        self.kind = kind
    }
}

/// Why a model source needs a credential before it can be ready. Deliberately
/// carries no credential. The endpoint the credential is for is the
/// model source's {@link ModelSource.credentialResource}.
///
/// Stability: 1.0 - Early development.
public struct ModelSourceAuthRequirement: Codable, Sendable, Equatable {
    /// Why a credential is needed.
    public var reason: ModelSourceAuthRequiredReason
    /// Human-readable hint the host writes, for example "The endpoint rejected
    /// the API key."
    public var description: String?

    public init(
        reason: ModelSourceAuthRequiredReason,
        description: String? = nil
    ) {
        self.reason = reason
        self.description = description
    }
}

/// The source needs a credential before it can be used. A client answers with
/// `authenticate`, the model source's `credentialResource.resource`, and a
/// {@link ModelSourceAuthenticateTarget}.
///
/// Stability: 1.0 - Early development.
public struct ModelSourceAuthRequiredState: Codable, Sendable, Equatable {
    /// Why a credential is needed.
    public var reason: ModelSourceAuthRequiredReason
    /// Human-readable hint the host writes, for example "The endpoint rejected
    /// the API key."
    public var description: String?
    public var kind: ModelSourceStatus

    public init(
        reason: ModelSourceAuthRequiredReason,
        description: String? = nil,
        kind: ModelSourceStatus
    ) {
        self.reason = reason
        self.description = description
        self.kind = kind
    }
}

/// The source failed, or the host declined it, for example by policy.
///
/// Stability: 1.0 - Early development.
public struct ModelSourceErrorState: Codable, Sendable, Equatable {
    public var kind: ModelSourceStatus
    /// Error details the host writes. MUST NOT contain the credential.
    public var error: ErrorInfo

    public init(
        kind: ModelSourceStatus,
        error: ErrorInfo
    ) {
        self.kind = kind
        self.error = error
    }
}

public struct SessionModelInfo: Codable, Sendable, Equatable {
    /// Model identifier, unique within the agent's {@link AgentInfo.models}.
    /// When several model sources serve the same upstream model, the host gives
    /// each entry its own ID. A host SHOULD keep a model's ID across catalog
    /// updates and MUST NOT reuse an ID for a different source or upstream model.
    public var id: String
    /// Agent provider that owns this model. Matches {@link AgentInfo.provider}.
    public var provider: String
    /// Human-readable model name
    public var name: String
    /// Maximum context window size
    public var maxContextWindow: Int?
    /// Maximum number of output tokens the model can generate
    public var maxOutputTokens: Int?
    /// Maximum number of prompt (input) tokens the model accepts
    public var maxPromptTokens: Int?
    /// Whether the model supports vision
    public var supportsVision: Bool?
    /// Policy configuration state
    public var policyState: PolicyState?
    /// Configuration schema describing model-specific options (e.g. thinking
    /// level). Clients present this as a form and pass the resolved values in
    /// {@link ModelSelection.config} when creating or changing sessions.
    public var configSchema: ConfigSchema?
    /// Additional provider-specific metadata for this model.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI.
    /// For example, a `pricing` key may carry model pricing metadata.
    public var meta: [String: AnyCodable]?
    /// Vendor of this model as the provider reports it, for example `Anthropic`
    /// or `Azure OpenAI`. This is sometimes the company that serves the model
    /// rather than the one that built it. Not the same as {@link provider},
    /// which names the agent provider that owns this model. Absent when the
    /// provider does not report a vendor. Providers MAY send any value; clients
    /// SHOULD fall back to a generic presentation for values they do not
    /// recognize.
    public var vendor: String?
    /// The source this model comes from: the {@link ModelSource.id} of an entry
    /// in {@link RootState.modelSources} whose `provider` is this model's
    /// {@link provider}.
    public var modelSourceId: String?
    /// Present when the host can run model responses on this model with
    /// `createModelResponse`, with tools. The model takes images when
    /// {@link supportsVision} is `true`.
    ///
    /// A host omits this for any model it can't call with tools. Root state is
    /// shared, so a client that negotiated a protocol version older than 1.2.0
    /// still sees this field, and doesn't use it.
    ///
    /// Stability: 1.0 - Early development.
    public var modelResponses: ModelResponsesCapability?
    /// Clients don't list this model in model pickers. Hosts still accept it
    /// wherever a model is selected, such as turns and model responses. For
    /// example, a host can offer a small model for utility requests without it
    /// appearing in every picker. Applies to any model.
    ///
    /// Stability: 1.0 - Early development.
    public var isHidden: Bool?

    enum CodingKeys: String, CodingKey {
        case id
        case provider
        case name
        case maxContextWindow
        case maxOutputTokens
        case maxPromptTokens
        case supportsVision
        case policyState
        case configSchema
        case meta = "_meta"
        case vendor
        case modelSourceId
        case modelResponses
        case isHidden
    }

    public init(
        id: String,
        provider: String,
        name: String,
        maxContextWindow: Int? = nil,
        maxOutputTokens: Int? = nil,
        maxPromptTokens: Int? = nil,
        supportsVision: Bool? = nil,
        policyState: PolicyState? = nil,
        configSchema: ConfigSchema? = nil,
        meta: [String: AnyCodable]? = nil,
        vendor: String? = nil,
        modelSourceId: String? = nil,
        modelResponses: ModelResponsesCapability? = nil,
        isHidden: Bool? = nil
    ) {
        self.id = id
        self.provider = provider
        self.name = name
        self.maxContextWindow = maxContextWindow
        self.maxOutputTokens = maxOutputTokens
        self.maxPromptTokens = maxPromptTokens
        self.supportsVision = supportsVision
        self.policyState = policyState
        self.configSchema = configSchema
        self.meta = meta
        self.vendor = vendor
        self.modelSourceId = modelSourceId
        self.modelResponses = modelResponses
        self.isHidden = isHidden
    }
}

/// Presence-only capability for {@link SessionModelInfo.modelResponses}. On the
/// wire it is an empty object, `{}`, which can take options later.
///
/// Stability: 1.0 - Early development.
public struct ModelResponsesCapability: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct ModelSelection: Codable, Sendable, Equatable {
    /// Model identifier
    public var id: String
    /// Model-specific configuration values. Values are JSON primitives: most
    /// pickers produce strings, but some (e.g. a numeric context-size picker)
    /// produce numbers or booleans, which are carried through as-is.
    public var config: [String: AnyCodable]?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case config
    }

    public init(
        id: String,
        config: [String: AnyCodable]? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.id = id
        self.config = config
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.config = try container.decodeIfPresent([String: AnyCodable].self, forKey: .config)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encodeIfPresent(self.config, forKey: .config)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct AgentSelection: Codable, Sendable, Equatable {
    /// Stable agent URI (matches an {@link AgentCustomization.uri}).
    public var uri: String
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case uri
    }

    public init(
        uri: String,
        extra: [String: AnyCodable] = [:]
    ) {
        self.uri = uri
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.uri = try container.decode(String.self, forKey: .uri)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.uri, forKey: .uri)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public final class ConfigPropertySchema: Codable, @unchecked Sendable, Equatable {
    /// JSON Schema: property type
    public var type: String
    /// JSON Schema: human-readable label for the property
    public var title: String
    /// JSON Schema: description / tooltip
    public var description: String?
    /// JSON Schema: default value
    public var `default`: AnyCodable?
    /// JSON Schema: allowed values. May be primitives of any JSON type.
    public var `enum`: [AnyCodable]?
    /// Display extension: human-readable label per enum value (parallel array)
    public var enumLabels: [String]?
    /// Display extension: description per enum value (parallel array)
    public var enumDescriptions: [String]?
    /// JSON Schema: when `true`, the property is displayed but cannot be modified by the user
    public var readOnly: Bool?
    /// JSON Schema: schema for array items (used when `type` is `'array'`)
    public var items: ConfigPropertySchema?
    /// JSON Schema: minimum number of array items (used when `type` is `'array'`)
    public var minItems: Int?
    /// JSON Schema: maximum number of array items (used when `type` is `'array'`)
    public var maxItems: Int?
    /// JSON Schema: property descriptors for object properties (used when `type` is `'object'`)
    public var properties: [String: ConfigPropertySchema]?
    /// JSON Schema: list of required property ids (used when `type` is `'object'`)
    public var required: [String]?
    /// JSON Schema: schema for additional properties not listed in `properties` (used when `type` is `'object'`).
    public var additionalProperties: ConfigPropertySchema?

    enum CodingKeys: String, CodingKey {
        case type
        case title
        case description
        case `default` = "default"
        case `enum` = "enum"
        case enumLabels
        case enumDescriptions
        case readOnly
        case items
        case minItems
        case maxItems
        case properties
        case required
        case additionalProperties
    }

    public init(
        type: String,
        title: String,
        description: String? = nil,
        `default`: AnyCodable? = nil,
        `enum`: [AnyCodable]? = nil,
        enumLabels: [String]? = nil,
        enumDescriptions: [String]? = nil,
        readOnly: Bool? = nil,
        items: ConfigPropertySchema? = nil,
        minItems: Int? = nil,
        maxItems: Int? = nil,
        properties: [String: ConfigPropertySchema]? = nil,
        required: [String]? = nil,
        additionalProperties: ConfigPropertySchema? = nil
    ) {
        self.type = type
        self.title = title
        self.description = description
        self.`default` = `default`
        self.`enum` = `enum`
        self.enumLabels = enumLabels
        self.enumDescriptions = enumDescriptions
        self.readOnly = readOnly
        self.items = items
        self.minItems = minItems
        self.maxItems = maxItems
        self.properties = properties
        self.required = required
        self.additionalProperties = additionalProperties
    }

    public static func == (lhs: ConfigPropertySchema, rhs: ConfigPropertySchema) -> Bool {
        lhs.type == rhs.type &&
        lhs.title == rhs.title &&
        lhs.description == rhs.description &&
        lhs.`default` == rhs.`default` &&
        lhs.`enum` == rhs.`enum` &&
        lhs.enumLabels == rhs.enumLabels &&
        lhs.enumDescriptions == rhs.enumDescriptions &&
        lhs.readOnly == rhs.readOnly &&
        lhs.items == rhs.items &&
        lhs.minItems == rhs.minItems &&
        lhs.maxItems == rhs.maxItems &&
        lhs.properties == rhs.properties &&
        lhs.required == rhs.required &&
        lhs.additionalProperties == rhs.additionalProperties
    }
}

public struct ConfigSchema: Codable, Sendable, Equatable {
    /// JSON Schema: always `'object'`
    public var type: String
    /// JSON Schema: property descriptors keyed by property id
    public var properties: [String: ConfigPropertySchema]
    /// JSON Schema: list of required property ids
    public var required: [String]?

    public init(
        type: String,
        properties: [String: ConfigPropertySchema],
        required: [String]? = nil
    ) {
        self.type = type
        self.properties = properties
        self.required = required
    }
}

public struct PendingMessage: Codable, Sendable, Equatable {
    /// Unique identifier for this pending message
    public var id: String
    /// Delivery kind, defaults to {@link PendingMessageKind.Queued}.
    public var kind: PendingMessageKind?
    /// The queued or steering message
    public var message: Message

    public init(
        id: String,
        kind: PendingMessageKind? = nil,
        message: Message
    ) {
        self.id = id
        self.kind = kind
        self.message = message
    }
}

public struct ChatState: Codable, Sendable, Equatable {
    /// Chat URI
    public var resource: String
    /// Chat title
    public var title: String
    /// Current chat status (reuses SessionStatus shape)
    public var status: SessionStatus
    /// Human-readable description of what the chat is currently doing
    public var activity: String?
    /// Last modification timestamp (ISO 8601, e.g. `"2025-03-10T18:42:03.123Z"`)
    public var modifiedAt: String
    /// Aggregate summary of file changes associated with this chat. Servers may
    /// populate this to give clients a quick at-a-glance view of the chat's
    /// footprint without requiring the client to subscribe to a changeset.
    public var changes: ChangesSummary?
    /// How this chat came into existence
    public var origin: ChatOrigin?
    /// Whether this chat is eligible to be the source of `moveChat`, including
    /// same-session ordering.
    ///
    /// The host is authoritative. Absence means `false`. A `true` value does not
    /// guarantee that a particular request will succeed. A chat referenced by its
    /// owning session's `defaultChat` MUST NOT be movable.
    public var movable: Bool?
    /// How the user can interact with this chat. See {@link ChatInteractivity}.
    ///
    /// Supports agent-team patterns where worker chats are read-only or hidden.
    /// Absence defaults to {@link ChatInteractivity.Full} for backward
    /// compatibility.
    public var interactivity: ChatInteractivity?
    /// Agent provider ID backing this chat. Absent means the session's
    /// {@link SessionMetadata.provider | agent provider}; hosts set it when it
    /// differs. The chat's agent provider never changes, but `provider` is
    /// reported relative to its session, so `chat/moved` may set or clear it.
    /// `session/chatUpdated` does not carry it. Forks and side chats use the
    /// source chat's agent provider.
    ///
    /// Stability: 1.0 - Early development.
    public var provider: String?
    /// The subset of the session's
    /// {@link SessionState.workingDirectories | `workingDirectories`} that this
    /// chat's agent has tool access to. Every entry MUST be present in the owning
    /// session's `workingDirectories`; servers MUST reject a
    /// `chat/workingDirectorySet` action that violates this constraint.
    ///
    /// When absent, the chat inherits the full session set. When present but empty
    /// (not recommended), the chat has no working-directory tool access at all.
    ///
    /// Dispatch `chat/workingDirectorySet` / `chat/workingDirectoryRemoved` to
    /// update the subset on a running chat.
    public var workingDirectories: [String]?
    /// Catalogue of changesets the server can produce for this chat. Each entry
    /// advertises a subscribable view of file changes scoped to the chat's
    /// effective working directories and the URI template the client expands
    /// before subscribing. See {@link Changeset} for the full shape and
    /// {@link /guide/changesets | Changesets} for an overview of the model.
    ///
    /// This catalogue is intentionally absent from {@link ChatSummary}; clients
    /// obtain it by subscribing to the chat channel.
    public var changesets: [Changeset]?
    /// The repositories of the owning session's
    /// {@link SessionState.repositories | `repositories`} that this chat's
    /// effective working directories contain, with the same ids. The repository
    /// of the chat's first effective working directory comes first, and clients
    /// use the first entry as the default selection. Absent means the host
    /// doesn't report repositories; empty means the chat has none. Updated with
    /// `chat/repositoriesChanged`.
    ///
    /// Like {@link ChatState.changesets | changesets}, this is intentionally
    /// absent from {@link ChatSummary}.
    ///
    /// Stability: 1.0 - Early development.
    public var repositories: [Repository]?
    /// Work running in the background for this chat, such as shells and
    /// subagents. Only active work is listed: hosts remove an entry once the work
    /// ends. An entry may have been started by an earlier turn rather than the
    /// {@link ChatState.activeTurn | activeTurn}.
    ///
    /// Like {@link ChatState.changesets | changesets}, this is intentionally
    /// absent from {@link ChatSummary}; clients obtain it by subscribing to the
    /// chat channel.
    public var backgroundWork: [BackgroundWork]?
    /// Live canvases currently exposed by this chat.
    ///
    /// Entries intentionally contain only subscribable channel references.
    /// Clients subscribe to each resource for the experimental presentation
    /// state, including its current live source URL.
    public var canvases: [CanvasReference]?
    /// This chat's configuration. See {@link ChatConfigState}.
    public var config: ChatConfigState?
    /// Completed turns, oldest first.
    ///
    /// Entries may be {@link DeferredTurn | deferred} only for clients that
    /// declared {@link ClientCapabilities.deferredTurns | `deferredTurns`}.
    public var turns: [Turn]
    /// Cursor for loading older completed turns into this chat state.
    ///
    /// Presence means `turns` is a tail window and more historical turns are
    /// available. Pass this opaque cursor to `fetchTurns`; the host MUST insert
    /// the loaded turns into state and update or clear this cursor before
    /// responding. Absence means the state contains all retained turns.
    ///
    /// Hosts SHOULD NOT set this for clients that declared
    /// {@link ClientCapabilities.deferredTurns | `deferredTurns`}. Instead, they
    /// SHOULD send every retained turn and defer the ones the client doesn't need
    /// yet.
    ///
    /// Stability: 3 - Legacy.
    public var turnsNextCursor: String?
    /// Currently in-progress turn
    public var activeTurn: ActiveTurn?
    /// Legacy steering input retained only when reading old snapshots.
    public var steeringMessage: PendingMessage?
    /// Pending messages of both kinds, in host acceptance order unless explicitly
    /// reordered.
    ///
    /// This raw order is not consumption priority. UIs SHOULD group steering
    /// messages before queued messages, preserving relative order within each
    /// group without changing the underlying array.
    public var queuedMessages: [PendingMessage]?
    /// The user's in-progress draft input for this chat — the message they are
    /// composing but have not sent yet, including its
    /// {@link Message.model | model} / {@link Message.agent | agent} selection
    /// and attachments.
    ///
    /// Clients MAY periodically sync their local input state into this field so
    /// a draft survives reloads and is visible to other clients viewing the same
    /// chat. Eager syncing is **not** required — clients SHOULD debounce and MAY
    /// sync only at convenient points. When presenting input UI for an existing
    /// chat, clients SHOULD use any `draft` to initialize their input state.
    /// Cleared (set to `undefined`) once the message is sent.
    public var draft: Message?
    /// Additional provider-specific metadata for this chat.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case resource
        case title
        case status
        case activity
        case modifiedAt
        case changes
        case origin
        case movable
        case interactivity
        case provider
        case workingDirectories
        case changesets
        case repositories
        case backgroundWork
        case canvases
        case config
        case turns
        case turnsNextCursor
        case activeTurn
        case steeringMessage
        case queuedMessages
        case draft
        case meta = "_meta"
    }

    public init(
        resource: String,
        title: String,
        status: SessionStatus,
        activity: String? = nil,
        modifiedAt: String,
        changes: ChangesSummary? = nil,
        origin: ChatOrigin? = nil,
        movable: Bool? = nil,
        interactivity: ChatInteractivity? = nil,
        provider: String? = nil,
        workingDirectories: [String]? = nil,
        changesets: [Changeset]? = nil,
        repositories: [Repository]? = nil,
        backgroundWork: [BackgroundWork]? = nil,
        canvases: [CanvasReference]? = nil,
        config: ChatConfigState? = nil,
        turns: [Turn],
        turnsNextCursor: String? = nil,
        activeTurn: ActiveTurn? = nil,
        steeringMessage: PendingMessage? = nil,
        queuedMessages: [PendingMessage]? = nil,
        draft: Message? = nil,
        meta: [String: AnyCodable]? = nil
    ) {
        self.resource = resource
        self.title = title
        self.status = status
        self.activity = activity
        self.modifiedAt = modifiedAt
        self.changes = changes
        self.origin = origin
        self.movable = movable
        self.interactivity = interactivity
        self.provider = provider
        self.workingDirectories = workingDirectories
        self.changesets = changesets
        self.repositories = repositories
        self.backgroundWork = backgroundWork
        self.canvases = canvases
        self.config = config
        self.turns = turns
        self.turnsNextCursor = turnsNextCursor
        self.activeTurn = activeTurn
        self.steeringMessage = steeringMessage
        self.queuedMessages = queuedMessages
        self.draft = draft
        self.meta = meta
    }
}

public struct ChatSummary: Codable, Sendable, Equatable {
    /// Chat URI
    public var resource: String
    /// Chat title
    public var title: String
    /// Current chat status (reuses SessionStatus shape)
    public var status: SessionStatus
    /// Human-readable description of what the chat is currently doing
    public var activity: String?
    /// Last modification timestamp (ISO 8601, e.g. `"2025-03-10T18:42:03.123Z"`)
    public var modifiedAt: String
    /// Aggregate summary of file changes associated with this chat. Servers may
    /// populate this to give clients a quick at-a-glance view of the chat's
    /// footprint without requiring the client to subscribe to a changeset.
    public var changes: ChangesSummary?
    /// How this chat came into existence
    public var origin: ChatOrigin?
    /// Whether this chat is structurally eligible to be the source of
    /// `moveChat`. Absence means `false`.
    ///
    /// See {@link ChatState.movable} for the full semantics.
    public var movable: Bool?
    /// How the user can interact with this chat. See {@link ChatInteractivity}.
    ///
    /// Supports agent-team patterns where worker chats are read-only or hidden.
    /// Absence defaults to {@link ChatInteractivity.Full} for backward
    /// compatibility.
    public var interactivity: ChatInteractivity?
    /// Agent provider ID backing this chat. See {@link ChatState.provider}.
    ///
    /// Stability: 1.0 - Early development.
    public var provider: String?
    /// The subset of the session's working directories this chat uses.
    /// See {@link ChatState.workingDirectories} for the full semantics.
    public var workingDirectories: [String]?

    public init(
        resource: String,
        title: String,
        status: SessionStatus,
        activity: String? = nil,
        modifiedAt: String,
        changes: ChangesSummary? = nil,
        origin: ChatOrigin? = nil,
        movable: Bool? = nil,
        interactivity: ChatInteractivity? = nil,
        provider: String? = nil,
        workingDirectories: [String]? = nil
    ) {
        self.resource = resource
        self.title = title
        self.status = status
        self.activity = activity
        self.modifiedAt = modifiedAt
        self.changes = changes
        self.origin = origin
        self.movable = movable
        self.interactivity = interactivity
        self.provider = provider
        self.workingDirectories = workingDirectories
    }
}

public struct SideChatSelection: Codable, Sendable, Equatable {
    /// Exact selected-text snapshot captured at `createChat` acceptance.
    ///
    /// MUST be non-empty.
    public var text: String
    /// Optional provenance for the response part that contained {@link text} when
    /// the host took the snapshot.
    ///
    /// Advisory only: this is not a live range or offset and MUST NOT be used to
    /// recompute `text`.
    public var responsePartId: String?

    public init(
        text: String,
        responsePartId: String? = nil
    ) {
        self.text = text
        self.responsePartId = responsePartId
    }
}

public struct SessionState: Codable, Sendable, Equatable {
    /// Agent provider ID
    public var provider: String
    /// Session title
    public var title: String
    /// Current session status
    public var status: SessionStatus
    /// Human-readable description of what the session is currently doing
    public var activity: String?
    /// Durable {@link AutomationSessionOrigin}, when an automation run created this session.
    public var origin: SessionOrigin?
    /// Server-owned project for this session
    public var project: ProjectInfo?
    /// The working directories the session's agent has tool access to, as
    /// maintained by working-directory actions. Directories are equal peers except
    /// when the agent advertises
    /// {@link MultipleWorkingDirectoriesCapability.immutablePrimary} without
    /// {@link MultipleWorkingDirectoriesCapability.primaryReplacement} (the first
    /// entry is then a fixed process root), or advertises `primaryReplacement`
    /// (the first entry is a protected, replaceable primary slot). Individual chats
    /// MAY restrict to a subset via
    /// {@link ChatSummary.workingDirectories | their own `workingDirectories`}; a
    /// chat that sets none operates against this full set.
    public var workingDirectories: [String]?
    /// Lightweight summary of this session's inline annotations channel
    /// (`ahp-annotations:/<uuid>`). Surfaced so badge UI can render
    /// annotation / entry counts without subscribing. Absent when the session
    /// does not expose an annotations channel.
    public var annotations: AnnotationsSummary?
    /// Session initialization state
    public var lifecycle: SessionLifecycle
    /// Error details if creation failed
    public var creationError: ErrorInfo?
    /// Tools provided by the server (agent host) for this session
    public var serverTools: [ToolDefinition]?
    /// The clients currently providing tools and interactive capabilities to this
    /// session. If multiple tools or customizations are provided by the same
    /// active client, an agent host MAY deduplicate them when exposed to a model,
    /// with a preference given to the client that started the turn.
    ///
    /// Membership is host-managed: clients add (or refresh) themselves with
    /// `session/activeClientSet`, and the host removes them with
    /// `session/activeClientRemoved` when they unsubscribe, disconnect without
    /// reconnecting in time, or reconnect without resubscribing to the session.
    public var activeClients: [SessionActiveClient]
    /// Catalog of chats in this session.
    ///
    /// Order is host-authoritative and durable. Catalog order is independent of
    /// `defaultChat`.
    public var chats: [ChatSummary]
    /// The chat that receives input when the user addresses the session without
    /// selecting a specific chat. This routing designation does not determine the
    /// chat's catalog position. Hosts MAY change it over the session's lifetime.
    public var defaultChat: String?
    /// Session configuration schema and current values
    public var config: SessionConfigState?
    /// Top-level customizations active in this session.
    ///
    /// Always one of the {@link Customization} variants:
    ///
    /// - Container customizations ({@link PluginCustomization},
    /// {@link DirectoryCustomization}) whose children — agents, skills,
    /// prompts, rules, hooks, MCP servers — live in each container's
    /// {@link ContainerCustomizationBase.children | `children`} array.
    /// - Top-level {@link McpServerCustomization} entries the host
    /// surfaces directly (for example a globally-configured MCP server
    /// that isn't bundled in a plugin or directory). MCP servers may
    /// also appear as children of a container, and may serve skills in
    /// their own {@link McpServerCustomization.children | `children`} array.
    ///
    /// Client-published plugins arrive via
    /// {@link SessionActiveClient.customizations | `activeClients[].customizations`}
    /// and the host propagates them into this list (typically with the
    /// container's `clientId` set and `children` populated). Clients
    /// publish in container shape only; bare MCP servers at the top level
    /// are server-originated.
    public var customizations: [Customization]?
    /// Catalogue of changesets the server can produce for this session. Each
    /// entry advertises a subscribable view of file changes (uncommitted,
    /// session-wide, per-turn, etc.) and the URI template the client expands
    /// before subscribing. See {@link Changeset} for the full shape and
    /// {@link /guide/changesets | Changesets} for an overview of the model.
    public var changesets: [Changeset]?
    /// Git repositories this session works in. Clients expand the
    /// `{repositoryId}` variable of a {@link Changeset.uriTemplate} with an
    /// entry's {@link Repository.id}.
    ///
    /// The repository of the first working directory comes first, and clients
    /// use the first entry as the default selection. Absent means the host
    /// doesn't report repositories; empty means the session has none. Updated
    /// with `session/repositoriesChanged`.
    ///
    /// Stability: 1.0 - Early development.
    public var repositories: [Repository]?
    /// Outstanding input the session is blocked on, aggregated across every chat
    /// so a client can discover and answer it from the session channel alone,
    /// without subscribing to individual chats.
    ///
    /// Each entry is self-sufficient: it carries the owning chat's URI plus every
    /// identifier the client needs to respond. A client answers by dispatching the
    /// ordinary `chat/*` action to that chat's channel — see
    /// {@link SessionInputRequest} for the per-variant response path. A list
    /// holding any entry other than
    /// {@link SessionInputRequestKind.ToolClientExecution} implies
    /// {@link SessionStatus.InputNeeded} on {@link SessionSummary.status};
    /// client-execution entries are work delegated to a client rather than a
    /// prompt, so they leave the session's activity unchanged.
    ///
    /// Host-managed: the host upserts entries with `session/inputNeededSet` as
    /// chats raise requests and removes them with `session/inputNeededRemoved`
    /// once the underlying request resolves.
    public var inputNeeded: [SessionInputRequest]?
    /// Additional provider-specific metadata for this session.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI.
    /// For example, a `git` key may provide extra git metadata about the session's
    /// working directories.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case provider
        case title
        case status
        case activity
        case origin
        case project
        case workingDirectories
        case annotations
        case lifecycle
        case creationError
        case serverTools
        case activeClients
        case chats
        case defaultChat
        case config
        case customizations
        case changesets
        case repositories
        case inputNeeded
        case meta = "_meta"
    }

    public init(
        provider: String,
        title: String,
        status: SessionStatus,
        activity: String? = nil,
        origin: SessionOrigin? = nil,
        project: ProjectInfo? = nil,
        workingDirectories: [String]? = nil,
        annotations: AnnotationsSummary? = nil,
        lifecycle: SessionLifecycle,
        creationError: ErrorInfo? = nil,
        serverTools: [ToolDefinition]? = nil,
        activeClients: [SessionActiveClient],
        chats: [ChatSummary],
        defaultChat: String? = nil,
        config: SessionConfigState? = nil,
        customizations: [Customization]? = nil,
        changesets: [Changeset]? = nil,
        repositories: [Repository]? = nil,
        inputNeeded: [SessionInputRequest]? = nil,
        meta: [String: AnyCodable]? = nil
    ) {
        self.provider = provider
        self.title = title
        self.status = status
        self.activity = activity
        self.origin = origin
        self.project = project
        self.workingDirectories = workingDirectories
        self.annotations = annotations
        self.lifecycle = lifecycle
        self.creationError = creationError
        self.serverTools = serverTools
        self.activeClients = activeClients
        self.chats = chats
        self.defaultChat = defaultChat
        self.config = config
        self.customizations = customizations
        self.changesets = changesets
        self.repositories = repositories
        self.inputNeeded = inputNeeded
        self.meta = meta
    }
}

public struct SessionActiveClient: Codable, Sendable, Equatable {
    /// Client identifier (matches `clientId` from `initialize`)
    public var clientId: String
    /// Human-readable client name (e.g. `"VS Code"`)
    public var displayName: String?
    /// Tools this client provides to the session
    public var tools: [ToolDefinition]
    /// Plugin customizations this client contributes to the session.
    ///
    /// Clients publish in [Open Plugins](https://open-plugins.com/) format
    /// — i.e. always container-shaped plugins. They MAY synthesize virtual
    /// plugins in memory and rely on the host to expand them into concrete
    /// children inside {@link SessionState.customizations}.
    public var customizations: [ClientPluginCustomization]?

    public init(
        clientId: String,
        displayName: String? = nil,
        tools: [ToolDefinition],
        customizations: [ClientPluginCustomization]? = nil
    ) {
        self.clientId = clientId
        self.displayName = displayName
        self.tools = tools
        self.customizations = customizations
    }
}

public struct BackgroundShellWork: Codable, Sendable, Equatable {
    /// Identifier of this entry, unique within the owning chat across all kinds.
    /// The host derives it however it likes (for example from the kind plus the
    /// agent's own task id); consumers MUST treat it as opaque. It is the key for
    /// the `chat/backgroundWorkSet` / `chat/backgroundWorkRemoved` upsert
    /// convention.
    public var id: String
    /// Human-readable label, such as the command's purpose or the subagent's name.
    public var label: String
    /// ISO 8601 timestamp when the work started.
    public var startedAt: String
    /// Provider-specific metadata.
    public var meta: [String: AnyCodable]?
    public var kind: BackgroundWorkKind
    /// Command line, displayed as plain text.
    public var command: String
    /// Terminal carrying this shell's output. Hosts SHOULD set this whenever they
    /// can show that output. Clients open it like
    /// {@link ToolResultTerminalContent.resource}; `isPty` on its
    /// {@link TerminalState} says whether the output is plain text.
    public var terminal: String?

    enum CodingKeys: String, CodingKey {
        case id
        case label
        case startedAt
        case meta = "_meta"
        case kind
        case command
        case terminal
    }

    public init(
        id: String,
        label: String,
        startedAt: String,
        meta: [String: AnyCodable]? = nil,
        kind: BackgroundWorkKind,
        command: String,
        terminal: String? = nil
    ) {
        self.id = id
        self.label = label
        self.startedAt = startedAt
        self.meta = meta
        self.kind = kind
        self.command = command
        self.terminal = terminal
    }
}

public struct BackgroundSubagentWork: Codable, Sendable, Equatable {
    /// Identifier of this entry, unique within the owning chat across all kinds.
    /// The host derives it however it likes (for example from the kind plus the
    /// agent's own task id); consumers MUST treat it as opaque. It is the key for
    /// the `chat/backgroundWorkSet` / `chat/backgroundWorkRemoved` upsert
    /// convention.
    public var id: String
    /// Human-readable label, such as the command's purpose or the subagent's name.
    public var label: String
    /// ISO 8601 timestamp when the work started.
    public var startedAt: String
    /// Provider-specific metadata.
    public var meta: [String: AnyCodable]?
    public var kind: BackgroundWorkKind
    /// The subagent's chat: the same chat the spawning tool call's
    /// {@link ToolResultSubagentContent.resource} points to.
    public var chat: String

    enum CodingKeys: String, CodingKey {
        case id
        case label
        case startedAt
        case meta = "_meta"
        case kind
        case chat
    }

    public init(
        id: String,
        label: String,
        startedAt: String,
        meta: [String: AnyCodable]? = nil,
        kind: BackgroundWorkKind,
        chat: String
    ) {
        self.id = id
        self.label = label
        self.startedAt = startedAt
        self.meta = meta
        self.kind = kind
        self.chat = chat
    }
}

public struct SessionChatInputRequest: Codable, Sendable, Equatable {
    /// Stable key for this entry, unique within the session's
    /// {@link SessionState.inputNeeded} list. The host derives it however it likes
    /// (for example from the chat URI plus the underlying request or tool-call
    /// id); consumers MUST treat it as opaque. It is the key for the
    /// `session/inputNeededSet` / `session/inputNeededRemoved` upsert convention.
    public var id: String
    /// The chat the underlying request lives in. This is the channel a client
    /// dispatches its response to — it does not need to have subscribed to that
    /// chat first.
    public var chat: String
    public var kind: SessionInputRequestKind
    /// The mirrored chat input request.
    public var request: ChatInputRequest

    public init(
        id: String,
        chat: String,
        kind: SessionInputRequestKind,
        request: ChatInputRequest
    ) {
        self.id = id
        self.chat = chat
        self.kind = kind
        self.request = request
    }
}

public struct SessionToolConfirmationRequest: Codable, Sendable, Equatable {
    /// Stable key for this entry, unique within the session's
    /// {@link SessionState.inputNeeded} list. The host derives it however it likes
    /// (for example from the chat URI plus the underlying request or tool-call
    /// id); consumers MUST treat it as opaque. It is the key for the
    /// `session/inputNeededSet` / `session/inputNeededRemoved` upsert convention.
    public var id: String
    /// The chat the underlying request lives in. This is the channel a client
    /// dispatches its response to — it does not need to have subscribed to that
    /// chat first.
    public var chat: String
    public var kind: SessionInputRequestKind
    /// The turn the tool call belongs to.
    public var turnId: String
    /// The tool call awaiting confirmation.
    public var toolCall: ToolCallConfirmationState

    public init(
        id: String,
        chat: String,
        kind: SessionInputRequestKind,
        turnId: String,
        toolCall: ToolCallConfirmationState
    ) {
        self.id = id
        self.chat = chat
        self.kind = kind
        self.turnId = turnId
        self.toolCall = toolCall
    }
}

public struct SessionToolClientExecutionRequest: Codable, Sendable, Equatable {
    /// Stable key for this entry, unique within the session's
    /// {@link SessionState.inputNeeded} list. The host derives it however it likes
    /// (for example from the chat URI plus the underlying request or tool-call
    /// id); consumers MUST treat it as opaque. It is the key for the
    /// `session/inputNeededSet` / `session/inputNeededRemoved` upsert convention.
    public var id: String
    /// The chat the underlying request lives in. This is the channel a client
    /// dispatches its response to — it does not need to have subscribed to that
    /// chat first.
    public var chat: String
    public var kind: SessionInputRequestKind
    /// The turn the tool call belongs to.
    public var turnId: String
    /// The `clientId` expected to execute the tool. Matches the `clientId` of the
    /// tool call's client {@link ToolCallContributor}.
    public var clientId: String
    /// The running tool call the session wants the owning client to execute. The
    /// host only ever populates this with a {@link ToolCallRunningState}.
    public var toolCall: ToolCallRunningState

    public init(
        id: String,
        chat: String,
        kind: SessionInputRequestKind,
        turnId: String,
        clientId: String,
        toolCall: ToolCallRunningState
    ) {
        self.id = id
        self.chat = chat
        self.kind = kind
        self.turnId = turnId
        self.clientId = clientId
        self.toolCall = toolCall
    }
}

public struct SessionToolAuthenticationRequest: Codable, Sendable, Equatable {
    /// Stable key for this entry, unique within the session's
    /// {@link SessionState.inputNeeded} list. The host derives it however it likes
    /// (for example from the chat URI plus the underlying request or tool-call
    /// id); consumers MUST treat it as opaque. It is the key for the
    /// `session/inputNeededSet` / `session/inputNeededRemoved` upsert convention.
    public var id: String
    /// The chat the underlying request lives in. This is the channel a client
    /// dispatches its response to — it does not need to have subscribed to that
    /// chat first.
    public var chat: String
    public var kind: SessionInputRequestKind
    /// The turn the tool call belongs to.
    public var turnId: String
    /// The tool call awaiting authentication.
    public var toolCall: ToolCallAuthRequiredState

    public init(
        id: String,
        chat: String,
        kind: SessionInputRequestKind,
        turnId: String,
        toolCall: ToolCallAuthRequiredState
    ) {
        self.id = id
        self.chat = chat
        self.kind = kind
        self.turnId = turnId
        self.toolCall = toolCall
    }
}

public struct SessionSummary: Codable, Sendable, Equatable {
    /// Agent provider ID
    public var provider: String
    /// Session title
    public var title: String
    /// Current session status
    public var status: SessionStatus
    /// Human-readable description of what the session is currently doing
    public var activity: String?
    /// Durable {@link AutomationSessionOrigin}, when an automation run created this session.
    public var origin: SessionOrigin?
    /// Server-owned project for this session
    public var project: ProjectInfo?
    /// The working directories the session's agent has tool access to, as
    /// maintained by working-directory actions. Directories are equal peers except
    /// when the agent advertises
    /// {@link MultipleWorkingDirectoriesCapability.immutablePrimary} without
    /// {@link MultipleWorkingDirectoriesCapability.primaryReplacement} (the first
    /// entry is then a fixed process root), or advertises `primaryReplacement`
    /// (the first entry is a protected, replaceable primary slot). Individual chats
    /// MAY restrict to a subset via
    /// {@link ChatSummary.workingDirectories | their own `workingDirectories`}; a
    /// chat that sets none operates against this full set.
    public var workingDirectories: [String]?
    /// Lightweight summary of this session's inline annotations channel
    /// (`ahp-annotations:/<uuid>`). Surfaced so badge UI can render
    /// annotation / entry counts without subscribing. Absent when the session
    /// does not expose an annotations channel.
    public var annotations: AnnotationsSummary?
    /// Session URI
    public var resource: String
    /// Creation timestamp (ISO 8601, e.g. `"2025-03-10T18:42:03.123Z"`)
    public var createdAt: String
    /// Last modification timestamp (ISO 8601, e.g. `"2025-03-10T18:42:03.123Z"`)
    public var modifiedAt: String
    /// Aggregate summary of file changes associated with this session. Servers
    /// may populate this to give clients a quick at-a-glance view of the
    /// session's footprint (e.g., for list rendering) without requiring the
    /// client to subscribe to a changeset.
    public var changes: ChangesSummary?
    /// Lightweight server-defined metadata clients may use for the session
    /// presentation. The protocol does not interpret these values; producers
    /// SHOULD keep the payload small because summaries appear in session lists
    /// and session notifications.
    public var meta: [String: AnyCodable]?
    /// Lightweight host-authoritative ordered chat catalog.
    public var chats: [SessionChatSummary]?
    /// Chat that receives input when none is selected, independent of catalog position.
    public var defaultChat: String?

    enum CodingKeys: String, CodingKey {
        case provider
        case title
        case status
        case activity
        case origin
        case project
        case workingDirectories
        case annotations
        case resource
        case createdAt
        case modifiedAt
        case changes
        case meta = "_meta"
        case chats
        case defaultChat
    }

    public init(
        provider: String,
        title: String,
        status: SessionStatus,
        activity: String? = nil,
        origin: SessionOrigin? = nil,
        project: ProjectInfo? = nil,
        workingDirectories: [String]? = nil,
        annotations: AnnotationsSummary? = nil,
        resource: String,
        createdAt: String,
        modifiedAt: String,
        changes: ChangesSummary? = nil,
        meta: [String: AnyCodable]? = nil,
        chats: [SessionChatSummary]? = nil,
        defaultChat: String? = nil
    ) {
        self.provider = provider
        self.title = title
        self.status = status
        self.activity = activity
        self.origin = origin
        self.project = project
        self.workingDirectories = workingDirectories
        self.annotations = annotations
        self.resource = resource
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.changes = changes
        self.meta = meta
        self.chats = chats
        self.defaultChat = defaultChat
    }
}

public struct SessionChatSummary: Codable, Sendable, Equatable {
    /// Canonical chat URI
    public var resource: String
    /// Human-readable chat title
    public var title: String
    /// How this chat was created, when known
    public var origin: ChatOrigin?
    /// How the user can interact with this chat.
    ///
    /// Generic clients use this to omit hidden chats and disable input for
    /// read-only chats. Absence defaults to {@link ChatInteractivity.Full} for
    /// backward compatibility.
    public var interactivity: ChatInteractivity?
    /// Agent provider ID backing this chat. See {@link ChatState.provider}.
    ///
    /// Stability: 1.0 - Early development.
    public var provider: String?
    /// Current chat status, matching {@link ChatSummary.status}.
    ///
    /// Includes the activity bits and the orthogonal {@link SessionStatus.IsRead}
    /// and {@link SessionStatus.IsArchived} flags. Generic clients use these bits
    /// to present read, unread, or archived chats in session lists without
    /// subscribing to the session or chat channel. Absence means the host did
    /// not provide the status; clients MUST treat it as unknown, not as unread
    /// or unarchived.
    public var status: SessionStatus?
    /// Aggregate summary of file changes associated with this chat.
    ///
    /// Servers may populate this so session lists can show per-chat change
    /// counts without subscribing to the session or chat channel. Updates travel
    /// with the rest of the catalog in `root/sessionSummaryChanged`.
    public var changes: ChangesSummary?

    public init(
        resource: String,
        title: String,
        origin: ChatOrigin? = nil,
        interactivity: ChatInteractivity? = nil,
        provider: String? = nil,
        status: SessionStatus? = nil,
        changes: ChangesSummary? = nil
    ) {
        self.resource = resource
        self.title = title
        self.origin = origin
        self.interactivity = interactivity
        self.provider = provider
        self.status = status
        self.changes = changes
    }
}

public struct ChangesSummary: Codable, Sendable, Equatable {
    /// Total number of inserted lines across all changed files.
    public var additions: Int?
    /// Total number of deleted lines across all changed files.
    public var deletions: Int?
    /// Number of files that have changes.
    public var files: Int?

    public init(
        additions: Int? = nil,
        deletions: Int? = nil,
        files: Int? = nil
    ) {
        self.additions = additions
        self.deletions = deletions
        self.files = files
    }
}

public struct ProjectInfo: Codable, Sendable, Equatable {
    /// Project URI
    public var uri: String
    /// Human-readable project name
    public var displayName: String

    public init(
        uri: String,
        displayName: String
    ) {
        self.uri = uri
        self.displayName = displayName
    }
}

public struct SessionConfigState: Codable, Sendable, Equatable {
    /// JSON Schema describing available configuration properties
    public var schema: SessionConfigSchema
    /// Current configuration values
    public var values: [String: AnyCodable]

    public init(
        schema: SessionConfigSchema,
        values: [String: AnyCodable]
    ) {
        self.schema = schema
        self.values = values
    }
}

public struct ChatConfigState: Codable, Sendable, Equatable {
    /// Config schema for this chat's `chatMutable` properties. Absent means the
    /// session's schema. Hosts set it, as the chat's own schema, when the chat's
    /// {@link ChatState.provider | agent provider} differs from the session's; when
    /// present, clients use it instead of the session's schema.
    ///
    /// Stability: 1.0 - Early development.
    public var schema: SessionConfigSchema?
    /// The chat's values for the `chatMutable` properties of the effective
    /// schema, keyed by property id. A missing key takes that property's
    /// `default`.
    public var values: [String: AnyCodable]

    public init(
        schema: SessionConfigSchema? = nil,
        values: [String: AnyCodable]
    ) {
        self.schema = schema
        self.values = values
    }
}

public struct ActiveTurn: Codable, Sendable, Equatable {
    /// Turn identifier
    public var id: String
    /// ISO 8601 timestamp when this turn started.
    public var startedAt: String
    /// The message that initiated the turn
    public var message: Message
    /// All response content in stream order: text, tool calls, reasoning, and content refs.
    ///
    /// Tool call parts include `pendingPermissions` when permissions are awaiting user approval.
    public var responseParts: [ResponsePart]
    /// Token usage info
    public var usage: UsageInfo?

    public init(
        id: String,
        startedAt: String,
        message: Message,
        responseParts: [ResponsePart],
        usage: UsageInfo? = nil
    ) {
        self.id = id
        self.startedAt = startedAt
        self.message = message
        self.responseParts = responseParts
        self.usage = usage
    }
}

public struct Message: Codable, Sendable, Equatable {
    /// Message text
    public var text: String
    /// The origin of the message
    public var origin: MessageOrigin
    /// File/selection attachments
    public var attachments: [MessageAttachment]?
    /// The model this message was, or will be, sent with.
    ///
    /// For historic user/agent messages this records the model actually used, so
    /// a client editing or resending the message can retain that selection. For a
    /// {@link ChatState.draft | draft} it carries the model the user picked for
    /// the message they are composing. Absent means the agent host's default
    /// model applies.
    public var model: ModelSelection?
    /// The custom agent this message was, or will be, sent with.
    ///
    /// For historic messages this records the agent actually used; for a
    /// {@link ChatState.draft | draft} it carries the agent the user picked.
    /// Absent means no custom agent — the provider's default behavior applies.
    public var agent: AgentSelection?
    /// Additional provider-specific metadata for this message.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI, and
    /// agent hosts MAY use it to carry context that does not fit any other
    /// field. Mirrors the MCP `_meta` convention.
    public var meta: [String: AnyCodable]?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case text
        case origin
        case attachments
        case model
        case agent
        case meta = "_meta"
    }

    public init(
        text: String,
        origin: MessageOrigin,
        attachments: [MessageAttachment]? = nil,
        model: ModelSelection? = nil,
        agent: AgentSelection? = nil,
        meta: [String: AnyCodable]? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.text = text
        self.origin = origin
        self.attachments = attachments
        self.model = model
        self.agent = agent
        self.meta = meta
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.text = try container.decode(String.self, forKey: .text)
        self.origin = try container.decode(MessageOrigin.self, forKey: .origin)
        self.attachments = try container.decodeIfPresent([MessageAttachment].self, forKey: .attachments)
        self.model = try container.decodeIfPresent(ModelSelection.self, forKey: .model)
        self.agent = try container.decodeIfPresent(AgentSelection.self, forKey: .agent)
        self.meta = try container.decodeIfPresent([String: AnyCodable].self, forKey: .meta)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.text, forKey: .text)
        try container.encode(self.origin, forKey: .origin)
        try container.encodeIfPresent(self.attachments, forKey: .attachments)
        try container.encodeIfPresent(self.model, forKey: .model)
        try container.encodeIfPresent(self.agent, forKey: .agent)
        try container.encodeIfPresent(self.meta, forKey: .meta)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct MessageOrigin: Codable, Sendable, Equatable {
    /// The kind of actor that produced the message.
    public var kind: MessageKind
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
    }

    public init(
        kind: MessageKind,
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(MessageKind.self, forKey: .kind)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct ChatInputOption: Codable, Sendable, Equatable {
    /// Stable option identifier; for MCP enum values this is the enum string
    public var id: String
    /// Display label
    public var label: String
    /// Optional secondary text
    public var description: String?
    /// Whether this option is the recommended/default choice
    public var recommended: Bool?

    public init(
        id: String,
        label: String,
        description: String? = nil,
        recommended: Bool? = nil
    ) {
        self.id = id
        self.label = label
        self.description = description
        self.recommended = recommended
    }
}

public struct ChatInputTextAnswerValue: Codable, Sendable, Equatable {
    public var kind: ChatInputAnswerValueKind
    public var value: String

    public init(
        kind: ChatInputAnswerValueKind,
        value: String
    ) {
        self.kind = kind
        self.value = value
    }
}

public struct ChatInputNumberAnswerValue: Codable, Sendable, Equatable {
    public var kind: ChatInputAnswerValueKind
    public var value: Double

    public init(
        kind: ChatInputAnswerValueKind,
        value: Double
    ) {
        self.kind = kind
        self.value = value
    }
}

public struct ChatInputBooleanAnswerValue: Codable, Sendable, Equatable {
    public var kind: ChatInputAnswerValueKind
    public var value: Bool

    public init(
        kind: ChatInputAnswerValueKind,
        value: Bool
    ) {
        self.kind = kind
        self.value = value
    }
}

public struct ChatInputSelectedAnswerValue: Codable, Sendable, Equatable {
    public var kind: ChatInputAnswerValueKind
    public var value: String
    /// Free-form text entered instead of selecting an option
    public var freeformValues: [String]?

    public init(
        kind: ChatInputAnswerValueKind,
        value: String,
        freeformValues: [String]? = nil
    ) {
        self.kind = kind
        self.value = value
        self.freeformValues = freeformValues
    }
}

public struct ChatInputSelectedManyAnswerValue: Codable, Sendable, Equatable {
    public var kind: ChatInputAnswerValueKind
    public var value: [String]
    /// Free-form text entered in addition to selected options
    public var freeformValues: [String]?

    public init(
        kind: ChatInputAnswerValueKind,
        value: [String],
        freeformValues: [String]? = nil
    ) {
        self.kind = kind
        self.value = value
        self.freeformValues = freeformValues
    }
}

public struct ChatInputAnswered: Codable, Sendable, Equatable {
    /// Answer state
    public var state: ChatInputAnswerState
    /// Answer value
    public var value: ChatInputAnswerValue

    public init(
        state: ChatInputAnswerState,
        value: ChatInputAnswerValue
    ) {
        self.state = state
        self.value = value
    }
}

public struct ChatInputSkipped: Codable, Sendable, Equatable {
    /// Answer state
    public var state: ChatInputAnswerState
    /// Free-form reason or value captured while skipping, if any
    public var freeformValues: [String]?

    public init(
        state: ChatInputAnswerState,
        freeformValues: [String]? = nil
    ) {
        self.state = state
        self.freeformValues = freeformValues
    }
}

public struct ChatInputTextQuestion: Codable, Sendable, Equatable {
    /// Stable question identifier used as the key in `answers`
    public var id: String
    /// Short display title
    public var title: String?
    /// Prompt shown to the user
    public var message: String
    /// Whether the user must answer this question to accept the request
    public var required: Bool?
    public var kind: ChatInputQuestionKind
    /// Format hint for text questions, such as `email`, `uri`, `date`, or `date-time`
    public var format: String?
    /// Minimum string length
    public var min: Int?
    /// Maximum string length
    public var max: Int?
    /// Default text
    public var defaultValue: String?

    public init(
        id: String,
        title: String? = nil,
        message: String,
        required: Bool? = nil,
        kind: ChatInputQuestionKind,
        format: String? = nil,
        min: Int? = nil,
        max: Int? = nil,
        defaultValue: String? = nil
    ) {
        self.id = id
        self.title = title
        self.message = message
        self.required = required
        self.kind = kind
        self.format = format
        self.min = min
        self.max = max
        self.defaultValue = defaultValue
    }
}

public struct ChatInputNumberQuestion: Codable, Sendable, Equatable {
    /// Stable question identifier used as the key in `answers`
    public var id: String
    /// Short display title
    public var title: String?
    /// Prompt shown to the user
    public var message: String
    /// Whether the user must answer this question to accept the request
    public var required: Bool?
    public var kind: ChatInputQuestionKind
    /// Minimum value
    public var min: Double?
    /// Maximum value
    public var max: Double?
    /// Default numeric value
    public var defaultValue: Double?

    public init(
        id: String,
        title: String? = nil,
        message: String,
        required: Bool? = nil,
        kind: ChatInputQuestionKind,
        min: Double? = nil,
        max: Double? = nil,
        defaultValue: Double? = nil
    ) {
        self.id = id
        self.title = title
        self.message = message
        self.required = required
        self.kind = kind
        self.min = min
        self.max = max
        self.defaultValue = defaultValue
    }
}

public struct ChatInputBooleanQuestion: Codable, Sendable, Equatable {
    /// Stable question identifier used as the key in `answers`
    public var id: String
    /// Short display title
    public var title: String?
    /// Prompt shown to the user
    public var message: String
    /// Whether the user must answer this question to accept the request
    public var required: Bool?
    public var kind: ChatInputQuestionKind
    /// Default boolean value
    public var defaultValue: Bool?

    public init(
        id: String,
        title: String? = nil,
        message: String,
        required: Bool? = nil,
        kind: ChatInputQuestionKind,
        defaultValue: Bool? = nil
    ) {
        self.id = id
        self.title = title
        self.message = message
        self.required = required
        self.kind = kind
        self.defaultValue = defaultValue
    }
}

public struct ChatInputSingleSelectQuestion: Codable, Sendable, Equatable {
    /// Stable question identifier used as the key in `answers`
    public var id: String
    /// Short display title
    public var title: String?
    /// Prompt shown to the user
    public var message: String
    /// Whether the user must answer this question to accept the request
    public var required: Bool?
    public var kind: ChatInputQuestionKind
    /// Options the user may select from
    public var options: [ChatInputOption]
    /// Whether the user may enter text instead of selecting an option
    public var allowFreeformInput: Bool?

    public init(
        id: String,
        title: String? = nil,
        message: String,
        required: Bool? = nil,
        kind: ChatInputQuestionKind,
        options: [ChatInputOption],
        allowFreeformInput: Bool? = nil
    ) {
        self.id = id
        self.title = title
        self.message = message
        self.required = required
        self.kind = kind
        self.options = options
        self.allowFreeformInput = allowFreeformInput
    }
}

public struct ChatInputMultiSelectQuestion: Codable, Sendable, Equatable {
    /// Stable question identifier used as the key in `answers`
    public var id: String
    /// Short display title
    public var title: String?
    /// Prompt shown to the user
    public var message: String
    /// Whether the user must answer this question to accept the request
    public var required: Bool?
    public var kind: ChatInputQuestionKind
    /// Options the user may select from
    public var options: [ChatInputOption]
    /// Whether the user may enter text in addition to selecting options
    public var allowFreeformInput: Bool?
    /// Minimum selected item count
    public var min: Int?
    /// Maximum selected item count
    public var max: Int?

    public init(
        id: String,
        title: String? = nil,
        message: String,
        required: Bool? = nil,
        kind: ChatInputQuestionKind,
        options: [ChatInputOption],
        allowFreeformInput: Bool? = nil,
        min: Int? = nil,
        max: Int? = nil
    ) {
        self.id = id
        self.title = title
        self.message = message
        self.required = required
        self.kind = kind
        self.options = options
        self.allowFreeformInput = allowFreeformInput
        self.min = min
        self.max = max
    }
}

public struct ChatInputRequest: Codable, Sendable, Equatable {
    /// Stable request identifier
    public var id: String
    /// Display message for the request as a whole
    public var message: String?
    /// URL the user should review or open, for URL-style elicitations
    public var url: String?
    /// Ordered questions to ask the user
    public var questions: [ChatInputQuestion]?
    /// Current draft or submitted answers, keyed by question ID
    public var answers: [String: ChatInputAnswer]?

    public init(
        id: String,
        message: String? = nil,
        url: String? = nil,
        questions: [ChatInputQuestion]? = nil,
        answers: [String: ChatInputAnswer]? = nil
    ) {
        self.id = id
        self.message = message
        self.url = url
        self.questions = questions
        self.answers = answers
    }
}

public struct TextPosition: Codable, Sendable, Equatable {
    /// Zero-based line number.
    public var line: Int
    /// Zero-based character offset within the line.
    public var character: Int
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case line
        case character
    }

    public init(
        line: Int,
        character: Int,
        extra: [String: AnyCodable] = [:]
    ) {
        self.line = line
        self.character = character
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.line = try container.decode(Int.self, forKey: .line)
        self.character = try container.decode(Int.self, forKey: .character)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.line, forKey: .line)
        try container.encode(self.character, forKey: .character)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct TextRange: Codable, Sendable, Equatable {
    /// Start position of the range.
    public var start: TextPosition
    /// End position of the range.
    public var end: TextPosition
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case start
        case end
    }

    public init(
        start: TextPosition,
        end: TextPosition,
        extra: [String: AnyCodable] = [:]
    ) {
        self.start = start
        self.end = end
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.start = try container.decode(TextPosition.self, forKey: .start)
        self.end = try container.decode(TextPosition.self, forKey: .end)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.start, forKey: .start)
        try container.encode(self.end, forKey: .end)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct TextSelection: Codable, Sendable, Equatable {
    /// The range covered by the selection.
    public var range: TextRange
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case range
    }

    public init(
        range: TextRange,
        extra: [String: AnyCodable] = [:]
    ) {
        self.range = range
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.range = try container.decode(TextRange.self, forKey: .range)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.range, forKey: .range)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct SimpleMessageAttachment: Codable, Sendable, Equatable {
    /// A human-readable label for the attachment (e.g. the filename of a file
    /// attachment). Used for display in UI.
    public var label: String
    /// If defined, the range in {@link Message.text} that references this
    /// attachment. This is a text range, not a byte range.
    public var range: TextRange?
    /// Advisory display hint for clients rendering this attachment. Recognized
    /// values include:
    ///
    /// - `'image'`: the attachment is an image
    /// - `'document'`: the attachment is a textual document
    /// - `'symbol'`: the attachment is a code symbol (e.g. a function or class)
    /// - `'directory'`: the attachment is a folder
    /// - `'selection'`: the attachment is a selection within a document
    ///
    /// Implementations MAY provide additional values; clients SHOULD fall back
    /// to a reasonable default when an unknown value is encountered.
    public var displayKind: String?
    /// Additional implementation-defined metadata for the attachment.
    ///
    /// If the attachment was produced by the `completions` command, the client
    /// MUST preserve every property of `_meta` originally returned by the agent
    /// host when sending the user message containing the accepted completion.
    public var meta: [String: AnyCodable]?
    /// Discriminant
    public var type: MessageAttachmentKind
    /// Representation of the attachment as it should be shown to the model.
    ///
    /// If the attachment was produced by the client, this property MUST be
    /// defined so the agent host can correctly interpret the attachment. This
    /// property MAY be omitted when the attachment originated from a
    /// `completions` response.
    public var modelRepresentation: String?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case label
        case range
        case displayKind
        case meta = "_meta"
        case type
        case modelRepresentation
    }

    public init(
        label: String,
        range: TextRange? = nil,
        displayKind: String? = nil,
        meta: [String: AnyCodable]? = nil,
        type: MessageAttachmentKind,
        modelRepresentation: String? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.label = label
        self.range = range
        self.displayKind = displayKind
        self.meta = meta
        self.type = type
        self.modelRepresentation = modelRepresentation
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.label = try container.decode(String.self, forKey: .label)
        self.range = try container.decodeIfPresent(TextRange.self, forKey: .range)
        self.displayKind = try container.decodeIfPresent(String.self, forKey: .displayKind)
        self.meta = try container.decodeIfPresent([String: AnyCodable].self, forKey: .meta)
        self.type = try container.decode(MessageAttachmentKind.self, forKey: .type)
        self.modelRepresentation = try container.decodeIfPresent(String.self, forKey: .modelRepresentation)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.label, forKey: .label)
        try container.encodeIfPresent(self.range, forKey: .range)
        try container.encodeIfPresent(self.displayKind, forKey: .displayKind)
        try container.encodeIfPresent(self.meta, forKey: .meta)
        try container.encode(self.type, forKey: .type)
        try container.encodeIfPresent(self.modelRepresentation, forKey: .modelRepresentation)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct MessageEmbeddedResourceAttachment: Codable, Sendable, Equatable {
    /// A human-readable label for the attachment (e.g. the filename of a file
    /// attachment). Used for display in UI.
    public var label: String
    /// If defined, the range in {@link Message.text} that references this
    /// attachment. This is a text range, not a byte range.
    public var range: TextRange?
    /// Advisory display hint for clients rendering this attachment. Recognized
    /// values include:
    ///
    /// - `'image'`: the attachment is an image
    /// - `'document'`: the attachment is a textual document
    /// - `'symbol'`: the attachment is a code symbol (e.g. a function or class)
    /// - `'directory'`: the attachment is a folder
    /// - `'selection'`: the attachment is a selection within a document
    ///
    /// Implementations MAY provide additional values; clients SHOULD fall back
    /// to a reasonable default when an unknown value is encountered.
    public var displayKind: String?
    /// Additional implementation-defined metadata for the attachment.
    ///
    /// If the attachment was produced by the `completions` command, the client
    /// MUST preserve every property of `_meta` originally returned by the agent
    /// host when sending the user message containing the accepted completion.
    public var meta: [String: AnyCodable]?
    /// Discriminant
    public var type: MessageAttachmentKind
    /// Base64-encoded binary data
    public var data: String
    /// Content MIME type (e.g. `"image/png"`, `"application/pdf"`)
    public var contentType: String
    /// Optional selection within the attached textual resource.
    ///
    /// Only meaningful for textual resources.
    public var selection: TextSelection?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case label
        case range
        case displayKind
        case meta = "_meta"
        case type
        case data
        case contentType
        case selection
    }

    public init(
        label: String,
        range: TextRange? = nil,
        displayKind: String? = nil,
        meta: [String: AnyCodable]? = nil,
        type: MessageAttachmentKind,
        data: String,
        contentType: String,
        selection: TextSelection? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.label = label
        self.range = range
        self.displayKind = displayKind
        self.meta = meta
        self.type = type
        self.data = data
        self.contentType = contentType
        self.selection = selection
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.label = try container.decode(String.self, forKey: .label)
        self.range = try container.decodeIfPresent(TextRange.self, forKey: .range)
        self.displayKind = try container.decodeIfPresent(String.self, forKey: .displayKind)
        self.meta = try container.decodeIfPresent([String: AnyCodable].self, forKey: .meta)
        self.type = try container.decode(MessageAttachmentKind.self, forKey: .type)
        self.data = try container.decode(String.self, forKey: .data)
        self.contentType = try container.decode(String.self, forKey: .contentType)
        self.selection = try container.decodeIfPresent(TextSelection.self, forKey: .selection)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.label, forKey: .label)
        try container.encodeIfPresent(self.range, forKey: .range)
        try container.encodeIfPresent(self.displayKind, forKey: .displayKind)
        try container.encodeIfPresent(self.meta, forKey: .meta)
        try container.encode(self.type, forKey: .type)
        try container.encode(self.data, forKey: .data)
        try container.encode(self.contentType, forKey: .contentType)
        try container.encodeIfPresent(self.selection, forKey: .selection)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct MessageResourceAttachment: Codable, Sendable, Equatable {
    /// A human-readable label for the attachment (e.g. the filename of a file
    /// attachment). Used for display in UI.
    public var label: String
    /// If defined, the range in {@link Message.text} that references this
    /// attachment. This is a text range, not a byte range.
    public var range: TextRange?
    /// Advisory display hint for clients rendering this attachment. Recognized
    /// values include:
    ///
    /// - `'image'`: the attachment is an image
    /// - `'document'`: the attachment is a textual document
    /// - `'symbol'`: the attachment is a code symbol (e.g. a function or class)
    /// - `'directory'`: the attachment is a folder
    /// - `'selection'`: the attachment is a selection within a document
    ///
    /// Implementations MAY provide additional values; clients SHOULD fall back
    /// to a reasonable default when an unknown value is encountered.
    public var displayKind: String?
    /// Additional implementation-defined metadata for the attachment.
    ///
    /// If the attachment was produced by the `completions` command, the client
    /// MUST preserve every property of `_meta` originally returned by the agent
    /// host when sending the user message containing the accepted completion.
    public var meta: [String: AnyCodable]?
    /// Content URI
    public var uri: String
    /// Approximate size in bytes
    public var sizeHint: Int?
    /// Content MIME type
    public var contentType: String?
    /// Content nonce
    public var nonce: String?
    /// Discriminant
    public var type: MessageAttachmentKind
    /// Optional selection within the referenced textual resource.
    ///
    /// Only meaningful for textual resources.
    public var selection: TextSelection?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case label
        case range
        case displayKind
        case meta = "_meta"
        case uri
        case sizeHint
        case contentType
        case nonce
        case type
        case selection
    }

    public init(
        label: String,
        range: TextRange? = nil,
        displayKind: String? = nil,
        meta: [String: AnyCodable]? = nil,
        uri: String,
        sizeHint: Int? = nil,
        contentType: String? = nil,
        nonce: String? = nil,
        type: MessageAttachmentKind,
        selection: TextSelection? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.label = label
        self.range = range
        self.displayKind = displayKind
        self.meta = meta
        self.uri = uri
        self.sizeHint = sizeHint
        self.contentType = contentType
        self.nonce = nonce
        self.type = type
        self.selection = selection
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.label = try container.decode(String.self, forKey: .label)
        self.range = try container.decodeIfPresent(TextRange.self, forKey: .range)
        self.displayKind = try container.decodeIfPresent(String.self, forKey: .displayKind)
        self.meta = try container.decodeIfPresent([String: AnyCodable].self, forKey: .meta)
        self.uri = try container.decode(String.self, forKey: .uri)
        self.sizeHint = try container.decodeIfPresent(Int.self, forKey: .sizeHint)
        self.contentType = try container.decodeIfPresent(String.self, forKey: .contentType)
        self.nonce = try container.decodeIfPresent(String.self, forKey: .nonce)
        self.type = try container.decode(MessageAttachmentKind.self, forKey: .type)
        self.selection = try container.decodeIfPresent(TextSelection.self, forKey: .selection)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.label, forKey: .label)
        try container.encodeIfPresent(self.range, forKey: .range)
        try container.encodeIfPresent(self.displayKind, forKey: .displayKind)
        try container.encodeIfPresent(self.meta, forKey: .meta)
        try container.encode(self.uri, forKey: .uri)
        try container.encodeIfPresent(self.sizeHint, forKey: .sizeHint)
        try container.encodeIfPresent(self.contentType, forKey: .contentType)
        try container.encodeIfPresent(self.nonce, forKey: .nonce)
        try container.encode(self.type, forKey: .type)
        try container.encodeIfPresent(self.selection, forKey: .selection)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct MessageAnnotationsAttachment: Codable, Sendable, Equatable {
    /// A human-readable label for the attachment (e.g. the filename of a file
    /// attachment). Used for display in UI.
    public var label: String
    /// If defined, the range in {@link Message.text} that references this
    /// attachment. This is a text range, not a byte range.
    public var range: TextRange?
    /// Advisory display hint for clients rendering this attachment. Recognized
    /// values include:
    ///
    /// - `'image'`: the attachment is an image
    /// - `'document'`: the attachment is a textual document
    /// - `'symbol'`: the attachment is a code symbol (e.g. a function or class)
    /// - `'directory'`: the attachment is a folder
    /// - `'selection'`: the attachment is a selection within a document
    ///
    /// Implementations MAY provide additional values; clients SHOULD fall back
    /// to a reasonable default when an unknown value is encountered.
    public var displayKind: String?
    /// Additional implementation-defined metadata for the attachment.
    ///
    /// If the attachment was produced by the `completions` command, the client
    /// MUST preserve every property of `_meta` originally returned by the agent
    /// host when sending the user message containing the accepted completion.
    public var meta: [String: AnyCodable]?
    /// Discriminant
    public var type: MessageAttachmentKind
    /// The annotations channel URI (`ahp-annotations:/<uuid>`).
    /// Matches {@link AnnotationsSummary.resource}.
    public var resource: String
    /// Specific {@link Annotation.id | annotation ids} to reference. When
    /// omitted, the attachment references all annotations on the channel.
    public var annotationIds: [String]?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case label
        case range
        case displayKind
        case meta = "_meta"
        case type
        case resource
        case annotationIds
    }

    public init(
        label: String,
        range: TextRange? = nil,
        displayKind: String? = nil,
        meta: [String: AnyCodable]? = nil,
        type: MessageAttachmentKind,
        resource: String,
        annotationIds: [String]? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.label = label
        self.range = range
        self.displayKind = displayKind
        self.meta = meta
        self.type = type
        self.resource = resource
        self.annotationIds = annotationIds
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.label = try container.decode(String.self, forKey: .label)
        self.range = try container.decodeIfPresent(TextRange.self, forKey: .range)
        self.displayKind = try container.decodeIfPresent(String.self, forKey: .displayKind)
        self.meta = try container.decodeIfPresent([String: AnyCodable].self, forKey: .meta)
        self.type = try container.decode(MessageAttachmentKind.self, forKey: .type)
        self.resource = try container.decode(String.self, forKey: .resource)
        self.annotationIds = try container.decodeIfPresent([String].self, forKey: .annotationIds)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.label, forKey: .label)
        try container.encodeIfPresent(self.range, forKey: .range)
        try container.encodeIfPresent(self.displayKind, forKey: .displayKind)
        try container.encodeIfPresent(self.meta, forKey: .meta)
        try container.encode(self.type, forKey: .type)
        try container.encode(self.resource, forKey: .resource)
        try container.encodeIfPresent(self.annotationIds, forKey: .annotationIds)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct MessageChatAttachment: Codable, Sendable, Equatable {
    /// A human-readable label for the attachment (e.g. the filename of a file
    /// attachment). Used for display in UI.
    public var label: String
    /// If defined, the range in {@link Message.text} that references this
    /// attachment. This is a text range, not a byte range.
    public var range: TextRange?
    /// Advisory display hint for clients rendering this attachment. Recognized
    /// values include:
    ///
    /// - `'image'`: the attachment is an image
    /// - `'document'`: the attachment is a textual document
    /// - `'symbol'`: the attachment is a code symbol (e.g. a function or class)
    /// - `'directory'`: the attachment is a folder
    /// - `'selection'`: the attachment is a selection within a document
    ///
    /// Implementations MAY provide additional values; clients SHOULD fall back
    /// to a reasonable default when an unknown value is encountered.
    public var displayKind: String?
    /// Additional implementation-defined metadata for the attachment.
    ///
    /// If the attachment was produced by the `completions` command, the client
    /// MUST preserve every property of `_meta` originally returned by the agent
    /// host when sending the user message containing the accepted completion.
    public var meta: [String: AnyCodable]?
    /// Discriminant
    public var type: MessageAttachmentKind
    /// URI of the referenced chat.
    public var resource: String
    /// Last completed turn included in the referenced transcript. When omitted,
    /// the host pins the latest completed turn when accepting the message.
    public var endTurn: String?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case label
        case range
        case displayKind
        case meta = "_meta"
        case type
        case resource
        case endTurn
    }

    public init(
        label: String,
        range: TextRange? = nil,
        displayKind: String? = nil,
        meta: [String: AnyCodable]? = nil,
        type: MessageAttachmentKind,
        resource: String,
        endTurn: String? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.label = label
        self.range = range
        self.displayKind = displayKind
        self.meta = meta
        self.type = type
        self.resource = resource
        self.endTurn = endTurn
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.label = try container.decode(String.self, forKey: .label)
        self.range = try container.decodeIfPresent(TextRange.self, forKey: .range)
        self.displayKind = try container.decodeIfPresent(String.self, forKey: .displayKind)
        self.meta = try container.decodeIfPresent([String: AnyCodable].self, forKey: .meta)
        self.type = try container.decode(MessageAttachmentKind.self, forKey: .type)
        self.resource = try container.decode(String.self, forKey: .resource)
        self.endTurn = try container.decodeIfPresent(String.self, forKey: .endTurn)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.label, forKey: .label)
        try container.encodeIfPresent(self.range, forKey: .range)
        try container.encodeIfPresent(self.displayKind, forKey: .displayKind)
        try container.encodeIfPresent(self.meta, forKey: .meta)
        try container.encode(self.type, forKey: .type)
        try container.encode(self.resource, forKey: .resource)
        try container.encodeIfPresent(self.endTurn, forKey: .endTurn)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct MarkdownResponsePart: Codable, Sendable, Equatable {
    /// Discriminant
    public var kind: ResponsePartKind
    /// Part identifier, used by `chat/delta` to target this part for content appends
    public var id: String
    /// Markdown content
    public var content: String

    public init(
        kind: ResponsePartKind,
        id: String,
        content: String
    ) {
        self.kind = kind
        self.id = id
        self.content = content
    }
}

public struct ContentRef: Codable, Sendable, Equatable {
    /// Content URI
    public var uri: String
    /// Approximate size in bytes
    public var sizeHint: Int?
    /// Content MIME type
    public var contentType: String?
    /// Content nonce
    public var nonce: String?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case uri
        case sizeHint
        case contentType
        case nonce
    }

    public init(
        uri: String,
        sizeHint: Int? = nil,
        contentType: String? = nil,
        nonce: String? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.uri = uri
        self.sizeHint = sizeHint
        self.contentType = contentType
        self.nonce = nonce
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.uri = try container.decode(String.self, forKey: .uri)
        self.sizeHint = try container.decodeIfPresent(Int.self, forKey: .sizeHint)
        self.contentType = try container.decodeIfPresent(String.self, forKey: .contentType)
        self.nonce = try container.decodeIfPresent(String.self, forKey: .nonce)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.uri, forKey: .uri)
        try container.encodeIfPresent(self.sizeHint, forKey: .sizeHint)
        try container.encodeIfPresent(self.contentType, forKey: .contentType)
        try container.encodeIfPresent(self.nonce, forKey: .nonce)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct ResourceResponsePart: Codable, Sendable, Equatable {
    /// Content URI
    public var uri: String
    /// Approximate size in bytes
    public var sizeHint: Int?
    /// Content MIME type
    public var contentType: String?
    /// Content nonce
    public var nonce: String?
    /// Discriminant
    public var kind: ResponsePartKind

    public init(
        uri: String,
        sizeHint: Int? = nil,
        contentType: String? = nil,
        nonce: String? = nil,
        kind: ResponsePartKind
    ) {
        self.uri = uri
        self.sizeHint = sizeHint
        self.contentType = contentType
        self.nonce = nonce
        self.kind = kind
    }
}

public struct ToolCallResponsePart: Codable, Sendable, Equatable {
    /// Discriminant
    public var kind: ResponsePartKind
    /// Full tool call lifecycle state
    public var toolCall: ToolCallState

    public init(
        kind: ResponsePartKind,
        toolCall: ToolCallState
    ) {
        self.kind = kind
        self.toolCall = toolCall
    }
}

public struct ReasoningResponsePart: Codable, Sendable, Equatable {
    /// Discriminant
    public var kind: ResponsePartKind
    /// Part identifier, used by `chat/reasoning` to target this part for content appends
    public var id: String
    /// Accumulated reasoning text
    public var content: String
    /// Producer-recorded ISO 8601 start of this reasoning interval; absent when unknown.
    public var startedAt: String?
    /// Final elapsed reasoning time in non-negative integer milliseconds, measured by the producer's clock; absent while unfinished or unknown. Clients MUST NOT derive it from their own clock.
    public var duration: Int?

    public init(
        kind: ResponsePartKind,
        id: String,
        content: String,
        startedAt: String? = nil,
        duration: Int? = nil
    ) {
        self.kind = kind
        self.id = id
        self.content = content
        self.startedAt = startedAt
        self.duration = duration
    }
}

public struct SystemNotificationResponsePart: Codable, Sendable, Equatable {
    /// Discriminant
    public var kind: ResponsePartKind
    /// The text of the system notification
    public var content: StringOrMarkdown
    /// Additional provider-specific metadata for this notification.
    ///
    /// A host MAY attach a machine-readable descriptor of what triggered the
    /// notification so clients can categorize, icon, group, filter, or localize
    /// it without parsing `content`. Clients MAY look for well-known keys here to
    /// provide enhanced UI, and MUST render coherently from `content` alone when
    /// `_meta` is absent or unrecognized.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case kind
        case content
        case meta = "_meta"
    }

    public init(
        kind: ResponsePartKind,
        content: StringOrMarkdown,
        meta: [String: AnyCodable]? = nil
    ) {
        self.kind = kind
        self.content = content
        self.meta = meta
    }
}

public struct InputRequestResponsePart: Codable, Sendable, Equatable {
    /// Discriminant
    public var kind: ResponsePartKind
    /// The request, carrying its `id`, `message`, `url`, `questions`, and current
    /// draft or submitted `answers`.
    public var request: ChatInputRequest
    /// How the request was resolved. Absent until a client submits `accept`,
    /// `decline`, or `cancel` with `chat/inputCompleted`.
    public var response: ChatInputResponseKind?

    public init(
        kind: ResponsePartKind,
        request: ChatInputRequest,
        response: ChatInputResponseKind? = nil
    ) {
        self.kind = kind
        self.request = request
        self.response = response
    }
}

public struct ErrorResponsePart: Codable, Sendable, Equatable {
    /// Discriminant
    public var kind: ResponsePartKind
    /// Error details.
    public var error: ErrorInfo
    /// Whether the host can resume the turn from this error. Only `true` enables resume.
    public var resumable: Bool?

    public init(
        kind: ResponsePartKind,
        error: ErrorInfo,
        resumable: Bool? = nil
    ) {
        self.kind = kind
        self.error = error
        self.resumable = resumable
    }
}

public struct ToolCallResult: Codable, Sendable, Equatable {
    /// Whether the tool succeeded
    public var success: Bool
    /// Past-tense description of what the tool did
    public var pastTenseMessage: StringOrMarkdown
    /// Unstructured result content blocks.
    ///
    /// This mirrors the `content` field of MCP `CallToolResult`.
    public var content: [ToolResultContent]?
    /// Optional structured result object.
    ///
    /// This mirrors the `structuredContent` field of MCP `CallToolResult`.
    public var structuredContent: [String: AnyCodable]?
    /// Optional result metadata.
    ///
    /// This mirrors the `_meta` field of MCP `CallToolResult`.
    public var resultMetadata: [String: AnyCodable]?
    /// Error details if the tool failed
    public var error: AnyCodable?

    public init(
        success: Bool,
        pastTenseMessage: StringOrMarkdown,
        content: [ToolResultContent]? = nil,
        structuredContent: [String: AnyCodable]? = nil,
        resultMetadata: [String: AnyCodable]? = nil,
        error: AnyCodable? = nil
    ) {
        self.success = success
        self.pastTenseMessage = pastTenseMessage
        self.content = content
        self.structuredContent = structuredContent
        self.resultMetadata = resultMetadata
        self.error = error
    }
}

public struct ToolCallStreamingState: Codable, Sendable, Equatable {
    /// Unique tool call identifier
    public var toolCallId: String
    /// Internal tool name (for debugging/logging)
    public var toolName: String
    /// Human-readable tool name
    public var displayName: String
    /// Human-readable description of what the tool invocation intends to do
    public var intention: String?
    /// Reference to the contributor of the tool being called.
    public var contributor: ToolCallContributor?
    /// Additional provider-specific metadata for this tool call.
    ///
    /// This MAY include a `ui` field corresponding to the MCP Apps (SEP-1865)
    /// `McpUiToolMeta` found in MCP tool calls, which may be used in combination
    /// with the {@link contributor} to serve MCP Apps.
    public var meta: [String: AnyCodable]?
    public var status: ToolCallStatus
    /// Partial parameters accumulated from tool-call deltas.
    public var partialInput: String?
    /// Progress message shown while parameters are streaming
    public var invocationMessage: StringOrMarkdown?

    enum CodingKeys: String, CodingKey {
        case toolCallId
        case toolName
        case displayName
        case intention
        case contributor
        case meta = "_meta"
        case status
        case partialInput
        case invocationMessage
    }

    public init(
        toolCallId: String,
        toolName: String,
        displayName: String,
        intention: String? = nil,
        contributor: ToolCallContributor? = nil,
        meta: [String: AnyCodable]? = nil,
        status: ToolCallStatus,
        partialInput: String? = nil,
        invocationMessage: StringOrMarkdown? = nil
    ) {
        self.toolCallId = toolCallId
        self.toolName = toolName
        self.displayName = displayName
        self.intention = intention
        self.contributor = contributor
        self.meta = meta
        self.status = status
        self.partialInput = partialInput
        self.invocationMessage = invocationMessage
    }
}

public struct ToolCallPendingConfirmationState: Codable, Sendable, Equatable {
    /// Unique tool call identifier
    public var toolCallId: String
    /// Internal tool name (for debugging/logging)
    public var toolName: String
    /// Human-readable tool name
    public var displayName: String
    /// Human-readable description of what the tool invocation intends to do
    public var intention: String?
    /// Reference to the contributor of the tool being called.
    public var contributor: ToolCallContributor?
    /// Additional provider-specific metadata for this tool call.
    ///
    /// This MAY include a `ui` field corresponding to the MCP Apps (SEP-1865)
    /// `McpUiToolMeta` found in MCP tool calls, which may be used in combination
    /// with the {@link contributor} to serve MCP Apps.
    public var meta: [String: AnyCodable]?
    /// Message describing what the tool will do
    public var invocationMessage: StringOrMarkdown
    /// Final tool input.
    ///
    /// Referenced input is mutable until the tool call leaves
    /// `pending-confirmation`. When the client confirms with `editedToolInput`,
    /// the host MUST replace the resource contents before echoing the accepted
    /// confirmation action. Clients MUST NOT cache tool input across confirmation.
    public var toolInput: ToolInput?
    public var status: ToolCallStatus
    /// Short title for the confirmation prompt (e.g. `"Run in terminal"`, `"Write file"`)
    public var confirmationTitle: StringOrMarkdown?
    /// Risk assessment that informed the confirmation requirement.
    public var riskAssessment: ToolCallRiskAssessment?
    /// File edits that this tool call will perform, for preview before confirmation
    public var edits: FileEditCollection?
    /// Whether the agent host allows the client to edit the tool's input parameters before confirming
    public var editable: Bool?
    /// Options the server offers for this confirmation. When present, the client
    /// SHOULD render these instead of a plain approve/deny UI. Each option
    /// belongs to a {@link ConfirmationOptionGroup} so the client can still
    /// categorise the choices.
    public var options: [ConfirmationOption]?

    enum CodingKeys: String, CodingKey {
        case toolCallId
        case toolName
        case displayName
        case intention
        case contributor
        case meta = "_meta"
        case invocationMessage
        case toolInput
        case status
        case confirmationTitle
        case riskAssessment
        case edits
        case editable
        case options
    }

    public init(
        toolCallId: String,
        toolName: String,
        displayName: String,
        intention: String? = nil,
        contributor: ToolCallContributor? = nil,
        meta: [String: AnyCodable]? = nil,
        invocationMessage: StringOrMarkdown,
        toolInput: ToolInput? = nil,
        status: ToolCallStatus,
        confirmationTitle: StringOrMarkdown? = nil,
        riskAssessment: ToolCallRiskAssessment? = nil,
        edits: FileEditCollection? = nil,
        editable: Bool? = nil,
        options: [ConfirmationOption]? = nil
    ) {
        self.toolCallId = toolCallId
        self.toolName = toolName
        self.displayName = displayName
        self.intention = intention
        self.contributor = contributor
        self.meta = meta
        self.invocationMessage = invocationMessage
        self.toolInput = toolInput
        self.status = status
        self.confirmationTitle = confirmationTitle
        self.riskAssessment = riskAssessment
        self.edits = edits
        self.editable = editable
        self.options = options
    }
}

public struct ToolCallRunningState: Codable, Sendable, Equatable {
    /// Unique tool call identifier
    public var toolCallId: String
    /// Internal tool name (for debugging/logging)
    public var toolName: String
    /// Human-readable tool name
    public var displayName: String
    /// Human-readable description of what the tool invocation intends to do
    public var intention: String?
    /// Reference to the contributor of the tool being called.
    public var contributor: ToolCallContributor?
    /// Additional provider-specific metadata for this tool call.
    ///
    /// This MAY include a `ui` field corresponding to the MCP Apps (SEP-1865)
    /// `McpUiToolMeta` found in MCP tool calls, which may be used in combination
    /// with the {@link contributor} to serve MCP Apps.
    public var meta: [String: AnyCodable]?
    /// Message describing what the tool will do
    public var invocationMessage: StringOrMarkdown
    /// Final tool input.
    ///
    /// Referenced input is mutable until the tool call leaves
    /// `pending-confirmation`. When the client confirms with `editedToolInput`,
    /// the host MUST replace the resource contents before echoing the accepted
    /// confirmation action. Clients MUST NOT cache tool input across confirmation.
    public var toolInput: ToolInput?
    /// How the tool was confirmed for execution
    public var confirmed: ToolCallConfirmationReason
    /// The confirmation option the user selected, if confirmation options were provided
    public var selectedOption: ConfirmationOption?
    public var status: ToolCallStatus
    /// Partial content produced while the tool is still executing.
    ///
    /// For example, a terminal content block lets clients subscribe to live
    /// output before the tool completes.
    public var content: [ToolResultContent]?

    enum CodingKeys: String, CodingKey {
        case toolCallId
        case toolName
        case displayName
        case intention
        case contributor
        case meta = "_meta"
        case invocationMessage
        case toolInput
        case confirmed
        case selectedOption
        case status
        case content
    }

    public init(
        toolCallId: String,
        toolName: String,
        displayName: String,
        intention: String? = nil,
        contributor: ToolCallContributor? = nil,
        meta: [String: AnyCodable]? = nil,
        invocationMessage: StringOrMarkdown,
        toolInput: ToolInput? = nil,
        confirmed: ToolCallConfirmationReason,
        selectedOption: ConfirmationOption? = nil,
        status: ToolCallStatus,
        content: [ToolResultContent]? = nil
    ) {
        self.toolCallId = toolCallId
        self.toolName = toolName
        self.displayName = displayName
        self.intention = intention
        self.contributor = contributor
        self.meta = meta
        self.invocationMessage = invocationMessage
        self.toolInput = toolInput
        self.confirmed = confirmed
        self.selectedOption = selectedOption
        self.status = status
        self.content = content
    }
}

public struct ToolCallAuthRequiredState: Codable, Sendable, Equatable {
    /// Unique tool call identifier
    public var toolCallId: String
    /// Internal tool name (for debugging/logging)
    public var toolName: String
    /// Human-readable tool name
    public var displayName: String
    /// Human-readable description of what the tool invocation intends to do
    public var intention: String?
    /// Reference to the contributor of the tool being called.
    public var contributor: ToolCallContributor?
    /// Additional provider-specific metadata for this tool call.
    ///
    /// This MAY include a `ui` field corresponding to the MCP Apps (SEP-1865)
    /// `McpUiToolMeta` found in MCP tool calls, which may be used in combination
    /// with the {@link contributor} to serve MCP Apps.
    public var meta: [String: AnyCodable]?
    /// Message describing what the tool will do
    public var invocationMessage: StringOrMarkdown
    /// Final tool input.
    ///
    /// Referenced input is mutable until the tool call leaves
    /// `pending-confirmation`. When the client confirms with `editedToolInput`,
    /// the host MUST replace the resource contents before echoing the accepted
    /// confirmation action. Clients MUST NOT cache tool input across confirmation.
    public var toolInput: ToolInput?
    /// How the tool was confirmed for execution
    public var confirmed: ToolCallConfirmationReason
    /// The confirmation option the user selected, if confirmation options were provided
    public var selectedOption: ConfirmationOption?
    public var status: ToolCallStatus
    /// The authentication challenge blocking this invocation.
    public var auth: McpAuthRequirement
    /// Partial content produced before the call paused for authentication.
    public var content: [ToolResultContent]?

    enum CodingKeys: String, CodingKey {
        case toolCallId
        case toolName
        case displayName
        case intention
        case contributor
        case meta = "_meta"
        case invocationMessage
        case toolInput
        case confirmed
        case selectedOption
        case status
        case auth
        case content
    }

    public init(
        toolCallId: String,
        toolName: String,
        displayName: String,
        intention: String? = nil,
        contributor: ToolCallContributor? = nil,
        meta: [String: AnyCodable]? = nil,
        invocationMessage: StringOrMarkdown,
        toolInput: ToolInput? = nil,
        confirmed: ToolCallConfirmationReason,
        selectedOption: ConfirmationOption? = nil,
        status: ToolCallStatus,
        auth: McpAuthRequirement,
        content: [ToolResultContent]? = nil
    ) {
        self.toolCallId = toolCallId
        self.toolName = toolName
        self.displayName = displayName
        self.intention = intention
        self.contributor = contributor
        self.meta = meta
        self.invocationMessage = invocationMessage
        self.toolInput = toolInput
        self.confirmed = confirmed
        self.selectedOption = selectedOption
        self.status = status
        self.auth = auth
        self.content = content
    }
}

public struct ToolCallPendingResultConfirmationState: Codable, Sendable, Equatable {
    /// Unique tool call identifier
    public var toolCallId: String
    /// Internal tool name (for debugging/logging)
    public var toolName: String
    /// Human-readable tool name
    public var displayName: String
    /// Human-readable description of what the tool invocation intends to do
    public var intention: String?
    /// Reference to the contributor of the tool being called.
    public var contributor: ToolCallContributor?
    /// Additional provider-specific metadata for this tool call.
    ///
    /// This MAY include a `ui` field corresponding to the MCP Apps (SEP-1865)
    /// `McpUiToolMeta` found in MCP tool calls, which may be used in combination
    /// with the {@link contributor} to serve MCP Apps.
    public var meta: [String: AnyCodable]?
    /// Message describing what the tool will do
    public var invocationMessage: StringOrMarkdown
    /// Final tool input.
    ///
    /// Referenced input is mutable until the tool call leaves
    /// `pending-confirmation`. When the client confirms with `editedToolInput`,
    /// the host MUST replace the resource contents before echoing the accepted
    /// confirmation action. Clients MUST NOT cache tool input across confirmation.
    public var toolInput: ToolInput?
    /// Whether the tool succeeded
    public var success: Bool
    /// Past-tense description of what the tool did
    public var pastTenseMessage: StringOrMarkdown
    /// Unstructured result content blocks.
    ///
    /// This mirrors the `content` field of MCP `CallToolResult`.
    public var content: [ToolResultContent]?
    /// Optional structured result object.
    ///
    /// This mirrors the `structuredContent` field of MCP `CallToolResult`.
    public var structuredContent: [String: AnyCodable]?
    /// Optional result metadata.
    ///
    /// This mirrors the `_meta` field of MCP `CallToolResult`.
    public var resultMetadata: [String: AnyCodable]?
    /// Error details if the tool failed
    public var error: AnyCodable?
    /// How the tool was confirmed for execution
    public var confirmed: ToolCallConfirmationReason
    /// The confirmation option the user selected, if confirmation options were provided
    public var selectedOption: ConfirmationOption?
    public var status: ToolCallStatus

    enum CodingKeys: String, CodingKey {
        case toolCallId
        case toolName
        case displayName
        case intention
        case contributor
        case meta = "_meta"
        case invocationMessage
        case toolInput
        case success
        case pastTenseMessage
        case content
        case structuredContent
        case resultMetadata
        case error
        case confirmed
        case selectedOption
        case status
    }

    public init(
        toolCallId: String,
        toolName: String,
        displayName: String,
        intention: String? = nil,
        contributor: ToolCallContributor? = nil,
        meta: [String: AnyCodable]? = nil,
        invocationMessage: StringOrMarkdown,
        toolInput: ToolInput? = nil,
        success: Bool,
        pastTenseMessage: StringOrMarkdown,
        content: [ToolResultContent]? = nil,
        structuredContent: [String: AnyCodable]? = nil,
        resultMetadata: [String: AnyCodable]? = nil,
        error: AnyCodable? = nil,
        confirmed: ToolCallConfirmationReason,
        selectedOption: ConfirmationOption? = nil,
        status: ToolCallStatus
    ) {
        self.toolCallId = toolCallId
        self.toolName = toolName
        self.displayName = displayName
        self.intention = intention
        self.contributor = contributor
        self.meta = meta
        self.invocationMessage = invocationMessage
        self.toolInput = toolInput
        self.success = success
        self.pastTenseMessage = pastTenseMessage
        self.content = content
        self.structuredContent = structuredContent
        self.resultMetadata = resultMetadata
        self.error = error
        self.confirmed = confirmed
        self.selectedOption = selectedOption
        self.status = status
    }
}

public struct ToolCallCompletedState: Codable, Sendable, Equatable {
    /// Unique tool call identifier
    public var toolCallId: String
    /// Internal tool name (for debugging/logging)
    public var toolName: String
    /// Human-readable tool name
    public var displayName: String
    /// Human-readable description of what the tool invocation intends to do
    public var intention: String?
    /// Reference to the contributor of the tool being called.
    public var contributor: ToolCallContributor?
    /// Additional provider-specific metadata for this tool call.
    ///
    /// This MAY include a `ui` field corresponding to the MCP Apps (SEP-1865)
    /// `McpUiToolMeta` found in MCP tool calls, which may be used in combination
    /// with the {@link contributor} to serve MCP Apps.
    public var meta: [String: AnyCodable]?
    /// Message describing what the tool will do
    public var invocationMessage: StringOrMarkdown
    /// Final tool input.
    ///
    /// Referenced input is mutable until the tool call leaves
    /// `pending-confirmation`. When the client confirms with `editedToolInput`,
    /// the host MUST replace the resource contents before echoing the accepted
    /// confirmation action. Clients MUST NOT cache tool input across confirmation.
    public var toolInput: ToolInput?
    /// Whether the tool succeeded
    public var success: Bool
    /// Past-tense description of what the tool did
    public var pastTenseMessage: StringOrMarkdown
    /// Unstructured result content blocks.
    ///
    /// This mirrors the `content` field of MCP `CallToolResult`.
    public var content: [ToolResultContent]?
    /// Optional structured result object.
    ///
    /// This mirrors the `structuredContent` field of MCP `CallToolResult`.
    public var structuredContent: [String: AnyCodable]?
    /// Optional result metadata.
    ///
    /// This mirrors the `_meta` field of MCP `CallToolResult`.
    public var resultMetadata: [String: AnyCodable]?
    /// Error details if the tool failed
    public var error: AnyCodable?
    /// How the tool was confirmed for execution
    public var confirmed: ToolCallConfirmationReason
    /// The confirmation option the user selected, if confirmation options were provided
    public var selectedOption: ConfirmationOption?
    public var status: ToolCallStatus

    enum CodingKeys: String, CodingKey {
        case toolCallId
        case toolName
        case displayName
        case intention
        case contributor
        case meta = "_meta"
        case invocationMessage
        case toolInput
        case success
        case pastTenseMessage
        case content
        case structuredContent
        case resultMetadata
        case error
        case confirmed
        case selectedOption
        case status
    }

    public init(
        toolCallId: String,
        toolName: String,
        displayName: String,
        intention: String? = nil,
        contributor: ToolCallContributor? = nil,
        meta: [String: AnyCodable]? = nil,
        invocationMessage: StringOrMarkdown,
        toolInput: ToolInput? = nil,
        success: Bool,
        pastTenseMessage: StringOrMarkdown,
        content: [ToolResultContent]? = nil,
        structuredContent: [String: AnyCodable]? = nil,
        resultMetadata: [String: AnyCodable]? = nil,
        error: AnyCodable? = nil,
        confirmed: ToolCallConfirmationReason,
        selectedOption: ConfirmationOption? = nil,
        status: ToolCallStatus
    ) {
        self.toolCallId = toolCallId
        self.toolName = toolName
        self.displayName = displayName
        self.intention = intention
        self.contributor = contributor
        self.meta = meta
        self.invocationMessage = invocationMessage
        self.toolInput = toolInput
        self.success = success
        self.pastTenseMessage = pastTenseMessage
        self.content = content
        self.structuredContent = structuredContent
        self.resultMetadata = resultMetadata
        self.error = error
        self.confirmed = confirmed
        self.selectedOption = selectedOption
        self.status = status
    }
}

public struct ToolCallCancelledState: Codable, Sendable, Equatable {
    /// Unique tool call identifier
    public var toolCallId: String
    /// Internal tool name (for debugging/logging)
    public var toolName: String
    /// Human-readable tool name
    public var displayName: String
    /// Human-readable description of what the tool invocation intends to do
    public var intention: String?
    /// Reference to the contributor of the tool being called.
    public var contributor: ToolCallContributor?
    /// Additional provider-specific metadata for this tool call.
    ///
    /// This MAY include a `ui` field corresponding to the MCP Apps (SEP-1865)
    /// `McpUiToolMeta` found in MCP tool calls, which may be used in combination
    /// with the {@link contributor} to serve MCP Apps.
    public var meta: [String: AnyCodable]?
    /// Message describing what the tool will do
    public var invocationMessage: StringOrMarkdown
    /// Final tool input.
    ///
    /// Referenced input is mutable until the tool call leaves
    /// `pending-confirmation`. When the client confirms with `editedToolInput`,
    /// the host MUST replace the resource contents before echoing the accepted
    /// confirmation action. Clients MUST NOT cache tool input across confirmation.
    public var toolInput: ToolInput?
    public var status: ToolCallStatus
    /// Why the tool was cancelled
    public var reason: ToolCallCancellationReason
    /// Optional message explaining the cancellation
    public var reasonMessage: StringOrMarkdown?
    /// What the user suggested doing instead
    public var userSuggestion: Message?
    /// The confirmation option the user selected, if confirmation options were provided
    public var selectedOption: ConfirmationOption?

    enum CodingKeys: String, CodingKey {
        case toolCallId
        case toolName
        case displayName
        case intention
        case contributor
        case meta = "_meta"
        case invocationMessage
        case toolInput
        case status
        case reason
        case reasonMessage
        case userSuggestion
        case selectedOption
    }

    public init(
        toolCallId: String,
        toolName: String,
        displayName: String,
        intention: String? = nil,
        contributor: ToolCallContributor? = nil,
        meta: [String: AnyCodable]? = nil,
        invocationMessage: StringOrMarkdown,
        toolInput: ToolInput? = nil,
        status: ToolCallStatus,
        reason: ToolCallCancellationReason,
        reasonMessage: StringOrMarkdown? = nil,
        userSuggestion: Message? = nil,
        selectedOption: ConfirmationOption? = nil
    ) {
        self.toolCallId = toolCallId
        self.toolName = toolName
        self.displayName = displayName
        self.intention = intention
        self.contributor = contributor
        self.meta = meta
        self.invocationMessage = invocationMessage
        self.toolInput = toolInput
        self.status = status
        self.reason = reason
        self.reasonMessage = reasonMessage
        self.userSuggestion = userSuggestion
        self.selectedOption = selectedOption
    }
}

public struct ToolCallRiskAssessmentLoadingState: Codable, Sendable, Equatable {
    public var kind: ToolCallRiskAssessmentKind
    public var status: ToolCallRiskAssessmentStatus

    public init(
        kind: ToolCallRiskAssessmentKind,
        status: ToolCallRiskAssessmentStatus
    ) {
        self.kind = kind
        self.status = status
    }
}

public struct ToolCallRiskAssessmentCompleteState: Codable, Sendable, Equatable {
    public var kind: ToolCallRiskAssessmentKind
    public var status: ToolCallRiskAssessmentStatus
    public var reason: StringOrMarkdown
    /// The judge's normalized safety score, where `0` is unsafe and `1` is safe.
    public var safety: Double

    public init(
        kind: ToolCallRiskAssessmentKind,
        status: ToolCallRiskAssessmentStatus,
        reason: StringOrMarkdown,
        safety: Double
    ) {
        self.kind = kind
        self.status = status
        self.reason = reason
        self.safety = safety
    }
}

public struct ConfirmationOption: Codable, Sendable, Equatable {
    /// Unique identifier for the option, returned in the confirmed action
    public var id: String
    /// Human-readable label displayed to the user
    public var label: String
    /// Whether this option represents an approval or denial
    public var kind: ConfirmationOptionKind
    /// Logical group number for visual categorisation.
    ///
    /// Clients SHOULD display options in the order they are defined and MAY
    /// use differing group numbers to insert dividers between logical clusters
    /// of options.
    public var group: Int?

    public init(
        id: String,
        label: String,
        kind: ConfirmationOptionKind,
        group: Int? = nil
    ) {
        self.id = id
        self.label = label
        self.kind = kind
        self.group = group
    }
}

public struct ToolDefinition: Codable, Sendable, Equatable {
    /// Unique tool identifier
    public var name: String
    /// Human-readable display name
    public var title: String?
    /// Description of what the tool does
    public var description: String?
    /// JSON Schema defining the expected input parameters.
    ///
    /// Optional because client-provided tools may not have formal schemas.
    /// Mirrors MCP `Tool.inputSchema`.
    public var inputSchema: AnyCodable?
    /// JSON Schema defining the structure of the tool's output.
    ///
    /// Mirrors MCP `Tool.outputSchema`.
    public var outputSchema: AnyCodable?
    /// Behavioral hints about the tool. All properties are advisory.
    public var annotations: ToolAnnotations?
    /// Additional provider-specific metadata.
    ///
    /// Mirrors the MCP `_meta` convention.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case name
        case title
        case description
        case inputSchema
        case outputSchema
        case annotations
        case meta = "_meta"
    }

    public init(
        name: String,
        title: String? = nil,
        description: String? = nil,
        inputSchema: AnyCodable? = nil,
        outputSchema: AnyCodable? = nil,
        annotations: ToolAnnotations? = nil,
        meta: [String: AnyCodable]? = nil
    ) {
        self.name = name
        self.title = title
        self.description = description
        self.inputSchema = inputSchema
        self.outputSchema = outputSchema
        self.annotations = annotations
        self.meta = meta
    }
}

public struct ToolAnnotations: Codable, Sendable, Equatable {
    /// Alternate human-readable title
    public var title: String?
    /// Tool does not modify its environment (default: false)
    public var readOnlyHint: Bool?
    /// Tool may perform destructive updates (default: true)
    public var destructiveHint: Bool?
    /// Repeated calls with the same arguments have no additional effect (default: false)
    public var idempotentHint: Bool?
    /// Tool may interact with external entities (default: true)
    public var openWorldHint: Bool?

    public init(
        title: String? = nil,
        readOnlyHint: Bool? = nil,
        destructiveHint: Bool? = nil,
        idempotentHint: Bool? = nil,
        openWorldHint: Bool? = nil
    ) {
        self.title = title
        self.readOnlyHint = readOnlyHint
        self.destructiveHint = destructiveHint
        self.idempotentHint = idempotentHint
        self.openWorldHint = openWorldHint
    }
}

public struct ToolResultTextContent: Codable, Sendable, Equatable {
    public var type: ToolResultContentType
    /// The text content
    public var text: String

    public init(
        type: ToolResultContentType,
        text: String
    ) {
        self.type = type
        self.text = text
    }
}

public struct ToolResultEmbeddedResourceContent: Codable, Sendable, Equatable {
    public var type: ToolResultContentType
    /// Base64-encoded data
    public var data: String
    /// Content type (e.g. `"image/png"`, `"application/pdf"`)
    public var contentType: String

    public init(
        type: ToolResultContentType,
        data: String,
        contentType: String
    ) {
        self.type = type
        self.data = data
        self.contentType = contentType
    }
}

public struct ToolResultResourceContent: Codable, Sendable, Equatable {
    /// Content URI
    public var uri: String
    /// Approximate size in bytes
    public var sizeHint: Int?
    /// Content MIME type
    public var contentType: String?
    /// Content nonce
    public var nonce: String?
    public var type: ToolResultContentType

    public init(
        uri: String,
        sizeHint: Int? = nil,
        contentType: String? = nil,
        nonce: String? = nil,
        type: ToolResultContentType
    ) {
        self.uri = uri
        self.sizeHint = sizeHint
        self.contentType = contentType
        self.nonce = nonce
        self.type = type
    }
}

public struct ToolResultFileEditContent: Codable, Sendable, Equatable {
    /// The file state before the edit. Absent for file creations or for in-place file edits.
    public var before: FileEditSide?
    /// The file state after the edit. Absent for file deletions.
    public var after: FileEditSide?
    /// Optional diff display metadata
    public var diff: FileEditDiffStats?
    public var type: ToolResultContentType

    public init(
        before: FileEditSide? = nil,
        after: FileEditSide? = nil,
        diff: FileEditDiffStats? = nil,
        type: ToolResultContentType
    ) {
        self.before = before
        self.after = after
        self.diff = diff
        self.type = type
    }
}

public struct ToolResultTerminalContent: Codable, Sendable, Equatable {
    public var type: ToolResultContentType
    /// Terminal URI (subscribable for live or retained terminal state)
    public var resource: String
    /// Display title for the terminal content
    public var title: String
    /// Whether this terminal-style resource is backed by a pseudoterminal.
    /// When `false`, output is plain text and clients do not need to parse
    /// VT sequences.
    public var isPty: Bool?
    /// Outcome of the command, present once it has exited.
    public var result: TerminalCommandResult?

    public init(
        type: ToolResultContentType,
        resource: String,
        title: String,
        isPty: Bool? = nil,
        result: TerminalCommandResult? = nil
    ) {
        self.type = type
        self.resource = resource
        self.title = title
        self.isPty = isPty
        self.result = result
    }
}

public struct ToolResultSubagentContent: Codable, Sendable, Equatable {
    public var type: ToolResultContentType
    /// Worker chat URI (subscribable for full chat state)
    public var resource: String
    /// Display title for the subagent
    public var title: String
    /// Internal agent name
    public var agentName: String?
    /// Human-readable description of the subagent's task
    public var description: String?

    public init(
        type: ToolResultContentType,
        resource: String,
        title: String,
        agentName: String? = nil,
        description: String? = nil
    ) {
        self.type = type
        self.resource = resource
        self.title = title
        self.agentName = agentName
        self.description = description
    }
}

public struct CustomizationLoadingState: Codable, Sendable, Equatable {
    public var kind: CustomizationLoadStatus
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
    }

    public init(
        kind: CustomizationLoadStatus,
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(CustomizationLoadStatus.self, forKey: .kind)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct CustomizationLoadedState: Codable, Sendable, Equatable {
    public var kind: CustomizationLoadStatus
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
    }

    public init(
        kind: CustomizationLoadStatus,
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(CustomizationLoadStatus.self, forKey: .kind)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct CustomizationDegradedState: Codable, Sendable, Equatable {
    public var kind: CustomizationLoadStatus
    /// Human-readable description of the warning.
    public var message: String
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
        case message
    }

    public init(
        kind: CustomizationLoadStatus,
        message: String,
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.message = message
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(CustomizationLoadStatus.self, forKey: .kind)
        self.message = try container.decode(String.self, forKey: .message)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try container.encode(self.message, forKey: .message)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct CustomizationErrorState: Codable, Sendable, Equatable {
    public var kind: CustomizationLoadStatus
    /// Human-readable error message.
    public var message: String
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
        case message
    }

    public init(
        kind: CustomizationLoadStatus,
        message: String,
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.message = message
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(CustomizationLoadStatus.self, forKey: .kind)
        self.message = try container.decode(String.self, forKey: .message)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try container.encode(self.message, forKey: .message)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct PluginCustomization: Codable, Sendable, Equatable {
    /// Session-unique opaque identifier. Used by every action that targets a
    /// specific customization. Minted by whoever publishes the customization
    /// (typically the agent host).
    public var id: String
    /// Source URI for this customization. A plugin URL, a file URI, or a
    /// directory URI.
    ///
    /// For declarations that live inside a larger file — e.g. an MCP
    /// server declared inline in a `plugins.json` manifest — `uri` points
    /// to the containing file and {@link CustomizationBase.range | `range`}
    /// narrows it to the declaration's span.
    public var uri: String
    /// Human-readable name.
    public var name: String
    /// Icons for UI display.
    public var icons: [Icon]?
    /// Optional span within {@link CustomizationBase.uri | `uri`} when this
    /// customization is a subset of a larger file (for example, one entry
    /// in an inline `mcpServers` block of a `plugins.json` manifest).
    /// Absent when the customization covers the whole resource.
    public var range: TextRange?
    /// Additional provider-specific metadata for this customization.
    ///
    /// Mirrors the MCP `_meta` convention. Optional and opaque to the
    /// protocol; producers and consumers agree on its contents
    /// out-of-band.
    public var meta: [String: AnyCodable]?
    /// `clientId` of the client that contributed this container. Absent for
    /// server-originated entries.
    public var clientId: String?
    /// Host-reported load state. Absent means the host has not yet reported
    /// a load state for this container.
    public var load: CustomizationLoadState?
    /// Children discovered inside this container.
    ///
    /// Absent means the host has not parsed this container yet. An empty
    /// array means the host parsed the container and it contributes
    /// nothing.
    public var children: [ChildCustomization]?
    public var type: CustomizationType
    /// Explicit enablement decisions. See {@link McpServerCustomization.enablement}.
    public var enablement: [CustomizationEnablement]?
    /// Version of the plugin, sourced from the
    /// [Open Plugins](https://open-plugins.com/) manifest's optional
    /// `version` field (semver, e.g. `"1.2.0"`). Absent when the manifest
    /// declares no version — the field is optional there — or the source
    /// has no version concept. Provenance / display only: the host neither
    /// parses nor enforces it.
    public var version: String?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case uri
        case name
        case icons
        case range
        case meta = "_meta"
        case clientId
        case load
        case children
        case type
        case enablement
        case version
    }

    public init(
        id: String,
        uri: String,
        name: String,
        icons: [Icon]? = nil,
        range: TextRange? = nil,
        meta: [String: AnyCodable]? = nil,
        clientId: String? = nil,
        load: CustomizationLoadState? = nil,
        children: [ChildCustomization]? = nil,
        type: CustomizationType,
        enablement: [CustomizationEnablement]? = nil,
        version: String? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.id = id
        self.uri = uri
        self.name = name
        self.icons = icons
        self.range = range
        self.meta = meta
        self.clientId = clientId
        self.load = load
        self.children = children
        self.type = type
        self.enablement = enablement
        self.version = version
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.uri = try container.decode(String.self, forKey: .uri)
        self.name = try container.decode(String.self, forKey: .name)
        self.icons = try container.decodeIfPresent([Icon].self, forKey: .icons)
        self.range = try container.decodeIfPresent(TextRange.self, forKey: .range)
        self.meta = try container.decodeIfPresent([String: AnyCodable].self, forKey: .meta)
        self.clientId = try container.decodeIfPresent(String.self, forKey: .clientId)
        self.load = try container.decodeIfPresent(CustomizationLoadState.self, forKey: .load)
        self.children = try container.decodeIfPresent([ChildCustomization].self, forKey: .children)
        self.type = try container.decode(CustomizationType.self, forKey: .type)
        self.enablement = try container.decodeIfPresent([CustomizationEnablement].self, forKey: .enablement)
        self.version = try container.decodeIfPresent(String.self, forKey: .version)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.uri, forKey: .uri)
        try container.encode(self.name, forKey: .name)
        try container.encodeIfPresent(self.icons, forKey: .icons)
        try container.encodeIfPresent(self.range, forKey: .range)
        try container.encodeIfPresent(self.meta, forKey: .meta)
        try container.encodeIfPresent(self.clientId, forKey: .clientId)
        try container.encodeIfPresent(self.load, forKey: .load)
        try container.encodeIfPresent(self.children, forKey: .children)
        try container.encode(self.type, forKey: .type)
        try container.encodeIfPresent(self.enablement, forKey: .enablement)
        try container.encodeIfPresent(self.version, forKey: .version)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct ClientPluginCustomization: Codable, Sendable, Equatable {
    /// Session-unique opaque identifier. Used by every action that targets a
    /// specific customization. Minted by whoever publishes the customization
    /// (typically the agent host).
    public var id: String
    /// Source URI for this customization. A plugin URL, a file URI, or a
    /// directory URI.
    ///
    /// For declarations that live inside a larger file — e.g. an MCP
    /// server declared inline in a `plugins.json` manifest — `uri` points
    /// to the containing file and {@link CustomizationBase.range | `range`}
    /// narrows it to the declaration's span.
    public var uri: String
    /// Human-readable name.
    public var name: String
    /// Icons for UI display.
    public var icons: [Icon]?
    /// Optional span within {@link CustomizationBase.uri | `uri`} when this
    /// customization is a subset of a larger file (for example, one entry
    /// in an inline `mcpServers` block of a `plugins.json` manifest).
    /// Absent when the customization covers the whole resource.
    public var range: TextRange?
    /// Additional provider-specific metadata for this customization.
    ///
    /// Mirrors the MCP `_meta` convention. Optional and opaque to the
    /// protocol; producers and consumers agree on its contents
    /// out-of-band.
    public var meta: [String: AnyCodable]?
    /// `clientId` of the client that contributed this container. Absent for
    /// server-originated entries.
    public var clientId: String?
    /// Host-reported load state. Absent means the host has not yet reported
    /// a load state for this container.
    public var load: CustomizationLoadState?
    /// Children discovered inside this container.
    ///
    /// Absent means the host has not parsed this container yet. An empty
    /// array means the host parsed the container and it contributes
    /// nothing.
    public var children: [ChildCustomization]?
    public var type: CustomizationType
    /// Explicit enablement decisions. See {@link McpServerCustomization.enablement}.
    public var enablement: [CustomizationEnablement]?
    /// Version of the plugin, sourced from the
    /// [Open Plugins](https://open-plugins.com/) manifest's optional
    /// `version` field (semver, e.g. `"1.2.0"`). Absent when the manifest
    /// declares no version — the field is optional there — or the source
    /// has no version concept. Provenance / display only: the host neither
    /// parses nor enforces it.
    public var version: String?
    /// Opaque version token used by the host to detect changes.
    public var nonce: String?
    /// Explicit enablement decisions for children this plugin contributes,
    /// keyed by child name (for MCP servers, the server name as it appears in
    /// the bundled `.mcp.json`).
    ///
    /// Bundled children are discovered by the host rather than published by the
    /// client, so the client cannot attach `enablement` to them directly. This
    /// carries the client's global decision for each one; the host applies it
    /// under the child's durable key.
    public var childEnablement: [String: [CustomizationEnablement]]?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case uri
        case name
        case icons
        case range
        case meta = "_meta"
        case clientId
        case load
        case children
        case type
        case enablement
        case version
        case nonce
        case childEnablement
    }

    public init(
        id: String,
        uri: String,
        name: String,
        icons: [Icon]? = nil,
        range: TextRange? = nil,
        meta: [String: AnyCodable]? = nil,
        clientId: String? = nil,
        load: CustomizationLoadState? = nil,
        children: [ChildCustomization]? = nil,
        type: CustomizationType,
        enablement: [CustomizationEnablement]? = nil,
        version: String? = nil,
        nonce: String? = nil,
        childEnablement: [String: [CustomizationEnablement]]? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.id = id
        self.uri = uri
        self.name = name
        self.icons = icons
        self.range = range
        self.meta = meta
        self.clientId = clientId
        self.load = load
        self.children = children
        self.type = type
        self.enablement = enablement
        self.version = version
        self.nonce = nonce
        self.childEnablement = childEnablement
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.uri = try container.decode(String.self, forKey: .uri)
        self.name = try container.decode(String.self, forKey: .name)
        self.icons = try container.decodeIfPresent([Icon].self, forKey: .icons)
        self.range = try container.decodeIfPresent(TextRange.self, forKey: .range)
        self.meta = try container.decodeIfPresent([String: AnyCodable].self, forKey: .meta)
        self.clientId = try container.decodeIfPresent(String.self, forKey: .clientId)
        self.load = try container.decodeIfPresent(CustomizationLoadState.self, forKey: .load)
        self.children = try container.decodeIfPresent([ChildCustomization].self, forKey: .children)
        self.type = try container.decode(CustomizationType.self, forKey: .type)
        self.enablement = try container.decodeIfPresent([CustomizationEnablement].self, forKey: .enablement)
        self.version = try container.decodeIfPresent(String.self, forKey: .version)
        self.nonce = try container.decodeIfPresent(String.self, forKey: .nonce)
        self.childEnablement = try container.decodeIfPresent([String: [CustomizationEnablement]].self, forKey: .childEnablement)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.uri, forKey: .uri)
        try container.encode(self.name, forKey: .name)
        try container.encodeIfPresent(self.icons, forKey: .icons)
        try container.encodeIfPresent(self.range, forKey: .range)
        try container.encodeIfPresent(self.meta, forKey: .meta)
        try container.encodeIfPresent(self.clientId, forKey: .clientId)
        try container.encodeIfPresent(self.load, forKey: .load)
        try container.encodeIfPresent(self.children, forKey: .children)
        try container.encode(self.type, forKey: .type)
        try container.encodeIfPresent(self.enablement, forKey: .enablement)
        try container.encodeIfPresent(self.version, forKey: .version)
        try container.encodeIfPresent(self.nonce, forKey: .nonce)
        try container.encodeIfPresent(self.childEnablement, forKey: .childEnablement)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct DirectoryCustomization: Codable, Sendable, Equatable {
    /// Session-unique opaque identifier. Used by every action that targets a
    /// specific customization. Minted by whoever publishes the customization
    /// (typically the agent host).
    public var id: String
    /// Source URI for this customization. A plugin URL, a file URI, or a
    /// directory URI.
    ///
    /// For declarations that live inside a larger file — e.g. an MCP
    /// server declared inline in a `plugins.json` manifest — `uri` points
    /// to the containing file and {@link CustomizationBase.range | `range`}
    /// narrows it to the declaration's span.
    public var uri: String
    /// Human-readable name.
    public var name: String
    /// Icons for UI display.
    public var icons: [Icon]?
    /// Optional span within {@link CustomizationBase.uri | `uri`} when this
    /// customization is a subset of a larger file (for example, one entry
    /// in an inline `mcpServers` block of a `plugins.json` manifest).
    /// Absent when the customization covers the whole resource.
    public var range: TextRange?
    /// Additional provider-specific metadata for this customization.
    ///
    /// Mirrors the MCP `_meta` convention. Optional and opaque to the
    /// protocol; producers and consumers agree on its contents
    /// out-of-band.
    public var meta: [String: AnyCodable]?
    /// `clientId` of the client that contributed this container. Absent for
    /// server-originated entries.
    public var clientId: String?
    /// Host-reported load state. Absent means the host has not yet reported
    /// a load state for this container.
    public var load: CustomizationLoadState?
    /// Children discovered inside this container.
    ///
    /// Absent means the host has not parsed this container yet. An empty
    /// array means the host parsed the container and it contributes
    /// nothing.
    public var children: [ChildCustomization]?
    public var type: CustomizationType
    /// Whether this container is currently enabled.
    public var enabled: Bool
    /// Which child customization type this directory holds.
    public var contents: CustomizationType
    /// Whether clients may write into this directory.
    public var writable: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case uri
        case name
        case icons
        case range
        case meta = "_meta"
        case clientId
        case load
        case children
        case type
        case enabled
        case contents
        case writable
    }

    public init(
        id: String,
        uri: String,
        name: String,
        icons: [Icon]? = nil,
        range: TextRange? = nil,
        meta: [String: AnyCodable]? = nil,
        clientId: String? = nil,
        load: CustomizationLoadState? = nil,
        children: [ChildCustomization]? = nil,
        type: CustomizationType,
        enabled: Bool,
        contents: CustomizationType,
        writable: Bool
    ) {
        self.id = id
        self.uri = uri
        self.name = name
        self.icons = icons
        self.range = range
        self.meta = meta
        self.clientId = clientId
        self.load = load
        self.children = children
        self.type = type
        self.enabled = enabled
        self.contents = contents
        self.writable = writable
    }
}

public struct AgentCustomization: Codable, Sendable, Equatable {
    /// Session-unique opaque identifier. Used by every action that targets a
    /// specific customization. Minted by whoever publishes the customization
    /// (typically the agent host).
    public var id: String
    /// Source URI for this customization. A plugin URL, a file URI, or a
    /// directory URI.
    ///
    /// For declarations that live inside a larger file — e.g. an MCP
    /// server declared inline in a `plugins.json` manifest — `uri` points
    /// to the containing file and {@link CustomizationBase.range | `range`}
    /// narrows it to the declaration's span.
    public var uri: String
    /// Human-readable name.
    public var name: String
    /// Icons for UI display.
    public var icons: [Icon]?
    /// Optional span within {@link CustomizationBase.uri | `uri`} when this
    /// customization is a subset of a larger file (for example, one entry
    /// in an inline `mcpServers` block of a `plugins.json` manifest).
    /// Absent when the customization covers the whole resource.
    public var range: TextRange?
    /// Additional provider-specific metadata for this customization.
    ///
    /// Mirrors the MCP `_meta` convention. Optional and opaque to the
    /// protocol; producers and consumers agree on its contents
    /// out-of-band.
    public var meta: [String: AnyCodable]?
    /// Whether this child is individually enabled. Absent means enabled, so a
    /// producer only needs to set it to surface a child that exists but is
    /// turned off on its own.
    ///
    /// This flag is independent of the parent container's: the **effective**
    /// enabled state of a plugin child is the plugin's derived enabled value and
    /// `(child.enabled ?? true)`, so a disabled plugin disables every child
    /// regardless of each child's own flag. A directory child instead uses the
    /// directory's `enabled` value and its own flag. An MCP-served skill uses the
    /// server's effective enabled value and its own flag.
    ///
    /// A child is turned on or off by id with
    /// {@link SessionCustomizationToggledAction | `session/customizationToggled`}.
    public var enabled: Bool?
    public var type: CustomizationType
    /// Short description of what the agent specializes in and when to
    /// invoke it. Sourced from the agent file's frontmatter `description`.
    public var description: String?
    /// Model the agent is pinned to, sourced from the agent file's
    /// frontmatter `model`. Absent means the agent inherits the session's
    /// default model.
    public var model: String?
    /// Allowlist of tool names the agent is scoped to, sourced from the
    /// agent file's frontmatter `tools`. A non-empty list restricts the
    /// agent to exactly those tools. Absent — or an empty list — imposes no
    /// restriction beyond the session default: the agent may use any
    /// available tool. Producers express "no restriction" by omitting the
    /// field rather than sending an empty array, so an empty list carries no
    /// meaning distinct from absence.
    public var tools: [String]?
    /// When `true`, the agent will not auto-delegate to this custom agent
    /// as a sub-agent; it can only be selected by the user. Absent or
    /// `false` means the agent may delegate to it.
    public var disableModelInvocation: Bool?
    /// When `true`, the user cannot select this custom agent (for example,
    /// in a picker); it remains available for the agent to auto-delegate
    /// to. Absent or `false` means the user may select it.
    public var disableUserInvocation: Bool?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case uri
        case name
        case icons
        case range
        case meta = "_meta"
        case enabled
        case type
        case description
        case model
        case tools
        case disableModelInvocation
        case disableUserInvocation
    }

    public init(
        id: String,
        uri: String,
        name: String,
        icons: [Icon]? = nil,
        range: TextRange? = nil,
        meta: [String: AnyCodable]? = nil,
        enabled: Bool? = nil,
        type: CustomizationType,
        description: String? = nil,
        model: String? = nil,
        tools: [String]? = nil,
        disableModelInvocation: Bool? = nil,
        disableUserInvocation: Bool? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.id = id
        self.uri = uri
        self.name = name
        self.icons = icons
        self.range = range
        self.meta = meta
        self.enabled = enabled
        self.type = type
        self.description = description
        self.model = model
        self.tools = tools
        self.disableModelInvocation = disableModelInvocation
        self.disableUserInvocation = disableUserInvocation
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.uri = try container.decode(String.self, forKey: .uri)
        self.name = try container.decode(String.self, forKey: .name)
        self.icons = try container.decodeIfPresent([Icon].self, forKey: .icons)
        self.range = try container.decodeIfPresent(TextRange.self, forKey: .range)
        self.meta = try container.decodeIfPresent([String: AnyCodable].self, forKey: .meta)
        self.enabled = try container.decodeIfPresent(Bool.self, forKey: .enabled)
        self.type = try container.decode(CustomizationType.self, forKey: .type)
        self.description = try container.decodeIfPresent(String.self, forKey: .description)
        self.model = try container.decodeIfPresent(String.self, forKey: .model)
        self.tools = try container.decodeIfPresent([String].self, forKey: .tools)
        self.disableModelInvocation = try container.decodeIfPresent(Bool.self, forKey: .disableModelInvocation)
        self.disableUserInvocation = try container.decodeIfPresent(Bool.self, forKey: .disableUserInvocation)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.uri, forKey: .uri)
        try container.encode(self.name, forKey: .name)
        try container.encodeIfPresent(self.icons, forKey: .icons)
        try container.encodeIfPresent(self.range, forKey: .range)
        try container.encodeIfPresent(self.meta, forKey: .meta)
        try container.encodeIfPresent(self.enabled, forKey: .enabled)
        try container.encode(self.type, forKey: .type)
        try container.encodeIfPresent(self.description, forKey: .description)
        try container.encodeIfPresent(self.model, forKey: .model)
        try container.encodeIfPresent(self.tools, forKey: .tools)
        try container.encodeIfPresent(self.disableModelInvocation, forKey: .disableModelInvocation)
        try container.encodeIfPresent(self.disableUserInvocation, forKey: .disableUserInvocation)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct SkillCustomization: Codable, Sendable, Equatable {
    /// Session-unique opaque identifier. Used by every action that targets a
    /// specific customization. Minted by whoever publishes the customization
    /// (typically the agent host).
    public var id: String
    /// Source URI for this customization. A plugin URL, a file URI, or a
    /// directory URI.
    ///
    /// For declarations that live inside a larger file — e.g. an MCP
    /// server declared inline in a `plugins.json` manifest — `uri` points
    /// to the containing file and {@link CustomizationBase.range | `range`}
    /// narrows it to the declaration's span.
    public var uri: String
    /// Human-readable name.
    public var name: String
    /// Icons for UI display.
    public var icons: [Icon]?
    /// Optional span within {@link CustomizationBase.uri | `uri`} when this
    /// customization is a subset of a larger file (for example, one entry
    /// in an inline `mcpServers` block of a `plugins.json` manifest).
    /// Absent when the customization covers the whole resource.
    public var range: TextRange?
    /// Additional provider-specific metadata for this customization.
    ///
    /// Mirrors the MCP `_meta` convention. Optional and opaque to the
    /// protocol; producers and consumers agree on its contents
    /// out-of-band.
    public var meta: [String: AnyCodable]?
    /// Whether this child is individually enabled. Absent means enabled, so a
    /// producer only needs to set it to surface a child that exists but is
    /// turned off on its own.
    ///
    /// This flag is independent of the parent container's: the **effective**
    /// enabled state of a plugin child is the plugin's derived enabled value and
    /// `(child.enabled ?? true)`, so a disabled plugin disables every child
    /// regardless of each child's own flag. A directory child instead uses the
    /// directory's `enabled` value and its own flag. An MCP-served skill uses the
    /// server's effective enabled value and its own flag.
    ///
    /// A child is turned on or off by id with
    /// {@link SessionCustomizationToggledAction | `session/customizationToggled`}.
    public var enabled: Bool?
    public var type: CustomizationType
    /// Short description used for help text and auto-invocation matching.
    /// Sourced from the skill's frontmatter `description`.
    public var description: String?
    /// When `true`, only the user can invoke this skill — the agent will not
    /// auto-invoke it. Sourced from the command skill's frontmatter
    /// `disable-model-invocation` flag.
    public var disableModelInvocation: Bool?
    /// When `true`, the user cannot directly invoke this skill (for example,
    /// as a slash command); it remains available for the agent to
    /// auto-invoke. Absent or `false` means the user may invoke it.
    public var disableUserInvocation: Bool?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case uri
        case name
        case icons
        case range
        case meta = "_meta"
        case enabled
        case type
        case description
        case disableModelInvocation
        case disableUserInvocation
    }

    public init(
        id: String,
        uri: String,
        name: String,
        icons: [Icon]? = nil,
        range: TextRange? = nil,
        meta: [String: AnyCodable]? = nil,
        enabled: Bool? = nil,
        type: CustomizationType,
        description: String? = nil,
        disableModelInvocation: Bool? = nil,
        disableUserInvocation: Bool? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.id = id
        self.uri = uri
        self.name = name
        self.icons = icons
        self.range = range
        self.meta = meta
        self.enabled = enabled
        self.type = type
        self.description = description
        self.disableModelInvocation = disableModelInvocation
        self.disableUserInvocation = disableUserInvocation
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.uri = try container.decode(String.self, forKey: .uri)
        self.name = try container.decode(String.self, forKey: .name)
        self.icons = try container.decodeIfPresent([Icon].self, forKey: .icons)
        self.range = try container.decodeIfPresent(TextRange.self, forKey: .range)
        self.meta = try container.decodeIfPresent([String: AnyCodable].self, forKey: .meta)
        self.enabled = try container.decodeIfPresent(Bool.self, forKey: .enabled)
        self.type = try container.decode(CustomizationType.self, forKey: .type)
        self.description = try container.decodeIfPresent(String.self, forKey: .description)
        self.disableModelInvocation = try container.decodeIfPresent(Bool.self, forKey: .disableModelInvocation)
        self.disableUserInvocation = try container.decodeIfPresent(Bool.self, forKey: .disableUserInvocation)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.uri, forKey: .uri)
        try container.encode(self.name, forKey: .name)
        try container.encodeIfPresent(self.icons, forKey: .icons)
        try container.encodeIfPresent(self.range, forKey: .range)
        try container.encodeIfPresent(self.meta, forKey: .meta)
        try container.encodeIfPresent(self.enabled, forKey: .enabled)
        try container.encode(self.type, forKey: .type)
        try container.encodeIfPresent(self.description, forKey: .description)
        try container.encodeIfPresent(self.disableModelInvocation, forKey: .disableModelInvocation)
        try container.encodeIfPresent(self.disableUserInvocation, forKey: .disableUserInvocation)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct PromptCustomization: Codable, Sendable, Equatable {
    /// Session-unique opaque identifier. Used by every action that targets a
    /// specific customization. Minted by whoever publishes the customization
    /// (typically the agent host).
    public var id: String
    /// Source URI for this customization. A plugin URL, a file URI, or a
    /// directory URI.
    ///
    /// For declarations that live inside a larger file — e.g. an MCP
    /// server declared inline in a `plugins.json` manifest — `uri` points
    /// to the containing file and {@link CustomizationBase.range | `range`}
    /// narrows it to the declaration's span.
    public var uri: String
    /// Human-readable name.
    public var name: String
    /// Icons for UI display.
    public var icons: [Icon]?
    /// Optional span within {@link CustomizationBase.uri | `uri`} when this
    /// customization is a subset of a larger file (for example, one entry
    /// in an inline `mcpServers` block of a `plugins.json` manifest).
    /// Absent when the customization covers the whole resource.
    public var range: TextRange?
    /// Additional provider-specific metadata for this customization.
    ///
    /// Mirrors the MCP `_meta` convention. Optional and opaque to the
    /// protocol; producers and consumers agree on its contents
    /// out-of-band.
    public var meta: [String: AnyCodable]?
    /// Whether this child is individually enabled. Absent means enabled, so a
    /// producer only needs to set it to surface a child that exists but is
    /// turned off on its own.
    ///
    /// This flag is independent of the parent container's: the **effective**
    /// enabled state of a plugin child is the plugin's derived enabled value and
    /// `(child.enabled ?? true)`, so a disabled plugin disables every child
    /// regardless of each child's own flag. A directory child instead uses the
    /// directory's `enabled` value and its own flag. An MCP-served skill uses the
    /// server's effective enabled value and its own flag.
    ///
    /// A child is turned on or off by id with
    /// {@link SessionCustomizationToggledAction | `session/customizationToggled`}.
    public var enabled: Bool?
    public var type: CustomizationType
    /// Short description of what the prompt does.
    public var description: String?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case uri
        case name
        case icons
        case range
        case meta = "_meta"
        case enabled
        case type
        case description
    }

    public init(
        id: String,
        uri: String,
        name: String,
        icons: [Icon]? = nil,
        range: TextRange? = nil,
        meta: [String: AnyCodable]? = nil,
        enabled: Bool? = nil,
        type: CustomizationType,
        description: String? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.id = id
        self.uri = uri
        self.name = name
        self.icons = icons
        self.range = range
        self.meta = meta
        self.enabled = enabled
        self.type = type
        self.description = description
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.uri = try container.decode(String.self, forKey: .uri)
        self.name = try container.decode(String.self, forKey: .name)
        self.icons = try container.decodeIfPresent([Icon].self, forKey: .icons)
        self.range = try container.decodeIfPresent(TextRange.self, forKey: .range)
        self.meta = try container.decodeIfPresent([String: AnyCodable].self, forKey: .meta)
        self.enabled = try container.decodeIfPresent(Bool.self, forKey: .enabled)
        self.type = try container.decode(CustomizationType.self, forKey: .type)
        self.description = try container.decodeIfPresent(String.self, forKey: .description)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.uri, forKey: .uri)
        try container.encode(self.name, forKey: .name)
        try container.encodeIfPresent(self.icons, forKey: .icons)
        try container.encodeIfPresent(self.range, forKey: .range)
        try container.encodeIfPresent(self.meta, forKey: .meta)
        try container.encodeIfPresent(self.enabled, forKey: .enabled)
        try container.encode(self.type, forKey: .type)
        try container.encodeIfPresent(self.description, forKey: .description)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct RuleCustomization: Codable, Sendable, Equatable {
    /// Session-unique opaque identifier. Used by every action that targets a
    /// specific customization. Minted by whoever publishes the customization
    /// (typically the agent host).
    public var id: String
    /// Source URI for this customization. A plugin URL, a file URI, or a
    /// directory URI.
    ///
    /// For declarations that live inside a larger file — e.g. an MCP
    /// server declared inline in a `plugins.json` manifest — `uri` points
    /// to the containing file and {@link CustomizationBase.range | `range`}
    /// narrows it to the declaration's span.
    public var uri: String
    /// Human-readable name.
    public var name: String
    /// Icons for UI display.
    public var icons: [Icon]?
    /// Optional span within {@link CustomizationBase.uri | `uri`} when this
    /// customization is a subset of a larger file (for example, one entry
    /// in an inline `mcpServers` block of a `plugins.json` manifest).
    /// Absent when the customization covers the whole resource.
    public var range: TextRange?
    /// Additional provider-specific metadata for this customization.
    ///
    /// Mirrors the MCP `_meta` convention. Optional and opaque to the
    /// protocol; producers and consumers agree on its contents
    /// out-of-band.
    public var meta: [String: AnyCodable]?
    /// Whether this child is individually enabled. Absent means enabled, so a
    /// producer only needs to set it to surface a child that exists but is
    /// turned off on its own.
    ///
    /// This flag is independent of the parent container's: the **effective**
    /// enabled state of a plugin child is the plugin's derived enabled value and
    /// `(child.enabled ?? true)`, so a disabled plugin disables every child
    /// regardless of each child's own flag. A directory child instead uses the
    /// directory's `enabled` value and its own flag. An MCP-served skill uses the
    /// server's effective enabled value and its own flag.
    ///
    /// A child is turned on or off by id with
    /// {@link SessionCustomizationToggledAction | `session/customizationToggled`}.
    public var enabled: Bool?
    public var type: CustomizationType
    /// Description of what the rule enforces.
    public var description: String?
    /// When `true`, the rule is always active (subject to `globs` if any).
    /// When `false` or absent, the agent or user decides whether to apply
    /// the rule.
    public var alwaysApply: Bool?
    /// Glob patterns the rule applies to. When present, the rule is only
    /// active for matching files.
    public var globs: [String]?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case uri
        case name
        case icons
        case range
        case meta = "_meta"
        case enabled
        case type
        case description
        case alwaysApply
        case globs
    }

    public init(
        id: String,
        uri: String,
        name: String,
        icons: [Icon]? = nil,
        range: TextRange? = nil,
        meta: [String: AnyCodable]? = nil,
        enabled: Bool? = nil,
        type: CustomizationType,
        description: String? = nil,
        alwaysApply: Bool? = nil,
        globs: [String]? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.id = id
        self.uri = uri
        self.name = name
        self.icons = icons
        self.range = range
        self.meta = meta
        self.enabled = enabled
        self.type = type
        self.description = description
        self.alwaysApply = alwaysApply
        self.globs = globs
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.uri = try container.decode(String.self, forKey: .uri)
        self.name = try container.decode(String.self, forKey: .name)
        self.icons = try container.decodeIfPresent([Icon].self, forKey: .icons)
        self.range = try container.decodeIfPresent(TextRange.self, forKey: .range)
        self.meta = try container.decodeIfPresent([String: AnyCodable].self, forKey: .meta)
        self.enabled = try container.decodeIfPresent(Bool.self, forKey: .enabled)
        self.type = try container.decode(CustomizationType.self, forKey: .type)
        self.description = try container.decodeIfPresent(String.self, forKey: .description)
        self.alwaysApply = try container.decodeIfPresent(Bool.self, forKey: .alwaysApply)
        self.globs = try container.decodeIfPresent([String].self, forKey: .globs)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.uri, forKey: .uri)
        try container.encode(self.name, forKey: .name)
        try container.encodeIfPresent(self.icons, forKey: .icons)
        try container.encodeIfPresent(self.range, forKey: .range)
        try container.encodeIfPresent(self.meta, forKey: .meta)
        try container.encodeIfPresent(self.enabled, forKey: .enabled)
        try container.encode(self.type, forKey: .type)
        try container.encodeIfPresent(self.description, forKey: .description)
        try container.encodeIfPresent(self.alwaysApply, forKey: .alwaysApply)
        try container.encodeIfPresent(self.globs, forKey: .globs)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct HookCustomization: Codable, Sendable, Equatable {
    /// Session-unique opaque identifier. Used by every action that targets a
    /// specific customization. Minted by whoever publishes the customization
    /// (typically the agent host).
    public var id: String
    /// Source URI for this customization. A plugin URL, a file URI, or a
    /// directory URI.
    ///
    /// For declarations that live inside a larger file — e.g. an MCP
    /// server declared inline in a `plugins.json` manifest — `uri` points
    /// to the containing file and {@link CustomizationBase.range | `range`}
    /// narrows it to the declaration's span.
    public var uri: String
    /// Human-readable name.
    public var name: String
    /// Icons for UI display.
    public var icons: [Icon]?
    /// Optional span within {@link CustomizationBase.uri | `uri`} when this
    /// customization is a subset of a larger file (for example, one entry
    /// in an inline `mcpServers` block of a `plugins.json` manifest).
    /// Absent when the customization covers the whole resource.
    public var range: TextRange?
    /// Additional provider-specific metadata for this customization.
    ///
    /// Mirrors the MCP `_meta` convention. Optional and opaque to the
    /// protocol; producers and consumers agree on its contents
    /// out-of-band.
    public var meta: [String: AnyCodable]?
    /// Whether this child is individually enabled. Absent means enabled, so a
    /// producer only needs to set it to surface a child that exists but is
    /// turned off on its own.
    ///
    /// This flag is independent of the parent container's: the **effective**
    /// enabled state of a plugin child is the plugin's derived enabled value and
    /// `(child.enabled ?? true)`, so a disabled plugin disables every child
    /// regardless of each child's own flag. A directory child instead uses the
    /// directory's `enabled` value and its own flag. An MCP-served skill uses the
    /// server's effective enabled value and its own flag.
    ///
    /// A child is turned on or off by id with
    /// {@link SessionCustomizationToggledAction | `session/customizationToggled`}.
    public var enabled: Bool?
    public var type: CustomizationType
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case uri
        case name
        case icons
        case range
        case meta = "_meta"
        case enabled
        case type
    }

    public init(
        id: String,
        uri: String,
        name: String,
        icons: [Icon]? = nil,
        range: TextRange? = nil,
        meta: [String: AnyCodable]? = nil,
        enabled: Bool? = nil,
        type: CustomizationType,
        extra: [String: AnyCodable] = [:]
    ) {
        self.id = id
        self.uri = uri
        self.name = name
        self.icons = icons
        self.range = range
        self.meta = meta
        self.enabled = enabled
        self.type = type
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.uri = try container.decode(String.self, forKey: .uri)
        self.name = try container.decode(String.self, forKey: .name)
        self.icons = try container.decodeIfPresent([Icon].self, forKey: .icons)
        self.range = try container.decodeIfPresent(TextRange.self, forKey: .range)
        self.meta = try container.decodeIfPresent([String: AnyCodable].self, forKey: .meta)
        self.enabled = try container.decodeIfPresent(Bool.self, forKey: .enabled)
        self.type = try container.decode(CustomizationType.self, forKey: .type)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.uri, forKey: .uri)
        try container.encode(self.name, forKey: .name)
        try container.encodeIfPresent(self.icons, forKey: .icons)
        try container.encodeIfPresent(self.range, forKey: .range)
        try container.encodeIfPresent(self.meta, forKey: .meta)
        try container.encodeIfPresent(self.enabled, forKey: .enabled)
        try container.encode(self.type, forKey: .type)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct McpServerCustomization: Codable, Sendable, Equatable {
    /// Session-unique opaque identifier. Used by every action that targets a
    /// specific customization. Minted by whoever publishes the customization
    /// (typically the agent host).
    public var id: String
    /// Source URI for this customization. A plugin URL, a file URI, or a
    /// directory URI.
    ///
    /// For declarations that live inside a larger file — e.g. an MCP
    /// server declared inline in a `plugins.json` manifest — `uri` points
    /// to the containing file and {@link CustomizationBase.range | `range`}
    /// narrows it to the declaration's span.
    public var uri: String
    /// Human-readable name.
    public var name: String
    /// Icons for UI display.
    public var icons: [Icon]?
    /// Optional span within {@link CustomizationBase.uri | `uri`} when this
    /// customization is a subset of a larger file (for example, one entry
    /// in an inline `mcpServers` block of a `plugins.json` manifest).
    /// Absent when the customization covers the whole resource.
    public var range: TextRange?
    /// Additional provider-specific metadata for this customization.
    ///
    /// Mirrors the MCP `_meta` convention. Optional and opaque to the
    /// protocol; producers and consumers agree on its contents
    /// out-of-band.
    public var meta: [String: AnyCodable]?
    public var type: CustomizationType
    /// Explicit enablement decisions for this customization, one entry per scope
    /// that has one. This is a wire contract: producers MUST publish entries
    /// sorted by descending specificity (Session, Workspace, then Global).
    /// The agent host emits at most one Workspace entry, for the session's primary
    /// working directory. Consumers MAY treat
    /// `enablement[0]` as the decisive decision and
    /// `enablement?.[0]?.enabled ?? true` as the effective enabled value. An
    /// absent or empty array means no explicit decision exists, so the
    /// customization is enabled by default.
    ///
    /// Flows in both directions. A client publishes this alongside a customization
    /// to assert its global decision, which is authoritative for the Global scope;
    /// a client always includes its global entry, even when enabled. The host
    /// publishes the fully resolved set across all scopes, and consumers derive
    /// the effective enabled value from that set.
    public var enablement: [CustomizationEnablement]?
    /// Current lifecycle state of the MCP server.
    public var state: McpServerState
    /// An `mcp://`-protocol channel the client uses to side-channel traffic
    /// into the upstream MCP server itself. The channel is NOT a fresh raw MCP
    /// connection: it piggybacks on the AHP transport
    /// and skips the MCP `initialize` sequence.
    ///
    /// The agent host MAY only serve a subset of MCP on this
    /// channel; the served subset is described by domain-specific
    /// capabilities such as those in
    /// {@link McpServerCustomizationApps.capabilities}.
    ///
    /// The channel URI SHOULD be stable across the server's lifetime, but
    /// the agent host MAY change it (for example across a restart) and
    /// MAY only expose it while the server is in
    /// {@link McpServerStatus.Ready | `Ready`}. Absence means no
    /// side-channel is currently available.
    public var channel: String?
    /// MCP App support. This property SHOULD be advertised for MCP servers
    /// which support apps.
    public var mcpApp: McpServerCustomizationApps?
    /// Skills served by this MCP server, for example through the MCP skills
    /// extension (SEP-2640).
    ///
    /// Absent means the host has not discovered skills for this server, or
    /// does not support MCP-served skills. An empty array means the server
    /// was queried and serves none.
    ///
    /// A skill's effective enabled state is the server's effective enabled
    /// value and `(skill.enabled ?? true)`. A skill is turned on or off by id
    /// with [`session/customizationToggled`](/reference/session#sessioncustomizationtoggledaction).
    public var children: [SkillCustomization]?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case uri
        case name
        case icons
        case range
        case meta = "_meta"
        case type
        case enablement
        case state
        case channel
        case mcpApp
        case children
    }

    public init(
        id: String,
        uri: String,
        name: String,
        icons: [Icon]? = nil,
        range: TextRange? = nil,
        meta: [String: AnyCodable]? = nil,
        type: CustomizationType,
        enablement: [CustomizationEnablement]? = nil,
        state: McpServerState,
        channel: String? = nil,
        mcpApp: McpServerCustomizationApps? = nil,
        children: [SkillCustomization]? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.id = id
        self.uri = uri
        self.name = name
        self.icons = icons
        self.range = range
        self.meta = meta
        self.type = type
        self.enablement = enablement
        self.state = state
        self.channel = channel
        self.mcpApp = mcpApp
        self.children = children
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.uri = try container.decode(String.self, forKey: .uri)
        self.name = try container.decode(String.self, forKey: .name)
        self.icons = try container.decodeIfPresent([Icon].self, forKey: .icons)
        self.range = try container.decodeIfPresent(TextRange.self, forKey: .range)
        self.meta = try container.decodeIfPresent([String: AnyCodable].self, forKey: .meta)
        self.type = try container.decode(CustomizationType.self, forKey: .type)
        self.enablement = try container.decodeIfPresent([CustomizationEnablement].self, forKey: .enablement)
        self.state = try container.decode(McpServerState.self, forKey: .state)
        self.channel = try container.decodeIfPresent(String.self, forKey: .channel)
        self.mcpApp = try container.decodeIfPresent(McpServerCustomizationApps.self, forKey: .mcpApp)
        self.children = try container.decodeIfPresent([SkillCustomization].self, forKey: .children)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.uri, forKey: .uri)
        try container.encode(self.name, forKey: .name)
        try container.encodeIfPresent(self.icons, forKey: .icons)
        try container.encodeIfPresent(self.range, forKey: .range)
        try container.encodeIfPresent(self.meta, forKey: .meta)
        try container.encode(self.type, forKey: .type)
        try container.encodeIfPresent(self.enablement, forKey: .enablement)
        try container.encode(self.state, forKey: .state)
        try container.encodeIfPresent(self.channel, forKey: .channel)
        try container.encodeIfPresent(self.mcpApp, forKey: .mcpApp)
        try container.encodeIfPresent(self.children, forKey: .children)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct McpServerCustomizationApps: Codable, Sendable, Equatable {
    /// The subset of MCP App
    /// [`HostCapabilities`](https://github.com/modelcontextprotocol/ext-apps/blob/main/specification/draft/apps.mdx)
    /// the AHP host can satisfy for Views backed by this server. The
    /// client feeds these straight through into the `hostCapabilities` of
    /// the `ui/initialize` response delivered to the View.
    public var capabilities: AhpMcpUiHostCapabilities
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case capabilities
    }

    public init(
        capabilities: AhpMcpUiHostCapabilities,
        extra: [String: AnyCodable] = [:]
    ) {
        self.capabilities = capabilities
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.capabilities = try container.decode(AhpMcpUiHostCapabilities.self, forKey: .capabilities)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.capabilities, forKey: .capabilities)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct AhpMcpUiHostCapabilities: Codable, Sendable, Equatable {
    /// Producer proxies the MCP `tools/*` methods to the upstream server.
    public var serverTools: AnyCodable?
    /// Producer proxies the MCP `resources/*` methods to the upstream server.
    public var serverResources: AnyCodable?
    /// Producer accepts `notifications/message` log entries from the App via `mcpNotification`.
    public var logging: [String: AnyCodable]?
    /// Producer serves `sampling/createMessage` via `mcpMethodCall`.
    public var sampling: AnyCodable?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case serverTools
        case serverResources
        case logging
        case sampling
    }

    public init(
        serverTools: AnyCodable? = nil,
        serverResources: AnyCodable? = nil,
        logging: [String: AnyCodable]? = nil,
        sampling: AnyCodable? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.serverTools = serverTools
        self.serverResources = serverResources
        self.logging = logging
        self.sampling = sampling
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.serverTools = try container.decodeIfPresent(AnyCodable.self, forKey: .serverTools)
        self.serverResources = try container.decodeIfPresent(AnyCodable.self, forKey: .serverResources)
        self.logging = try container.decodeIfPresent([String: AnyCodable].self, forKey: .logging)
        self.sampling = try container.decodeIfPresent(AnyCodable.self, forKey: .sampling)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(self.serverTools, forKey: .serverTools)
        try container.encodeIfPresent(self.serverResources, forKey: .serverResources)
        try container.encodeIfPresent(self.logging, forKey: .logging)
        try container.encodeIfPresent(self.sampling, forKey: .sampling)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct McpServerStartingState: Codable, Sendable, Equatable {
    public var kind: McpServerStatus
    /// Hosts SHOULD set this to `true` when this server's startup will hold back
    /// the processing of new messages (for example, the next turn) while the
    /// server's contributions — such as its tools — are discovered.
    ///
    /// Clients MAY dispatch
    /// {@link SessionMcpServerBackgroundRequestedAction | `session/mcpServerBackgroundRequested`}
    /// through an appropriate affordance to ask the host to background the
    /// startup.
    public var blocking: Bool?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
        case blocking
    }

    public init(
        kind: McpServerStatus,
        blocking: Bool? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.blocking = blocking
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(McpServerStatus.self, forKey: .kind)
        self.blocking = try container.decodeIfPresent(Bool.self, forKey: .blocking)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try container.encodeIfPresent(self.blocking, forKey: .blocking)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct McpServerReadyState: Codable, Sendable, Equatable {
    public var kind: McpServerStatus
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
    }

    public init(
        kind: McpServerStatus,
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(McpServerStatus.self, forKey: .kind)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct McpServerAuthRequiredState: Codable, Sendable, Equatable {
    /// Why authentication is required.
    public var reason: McpAuthRequiredReason
    /// Pre-registered OAuth client to use for authorization. When present, clients
    /// MUST use these credentials instead of dynamic client registration.
    public var oauthClient: McpOAuthClient?
    /// RFC 9728 Protected Resource Metadata. The `resource` field is the
    /// canonical MCP server URI per RFC 8707, used as the OAuth `resource`
    /// indicator. `authorization_servers` is REQUIRED by the MCP
    /// authorization spec.
    public var resource: ProtectedResourceMetadata
    /// Scopes required for the current challenge, parsed from the
    /// `WWW-Authenticate: Bearer scope="…"` header (or `scopes_supported`
    /// fallback). Authoritative for the next authorization request — clients
    /// MUST NOT assume any subset/superset relationship to
    /// `resource.scopes_supported`.
    public var requiredScopes: [String]?
    /// Human-readable hint, typically from the OAuth `error_description`.
    public var description: String?
    public var kind: McpServerStatus
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case reason
        case oauthClient
        case resource
        case requiredScopes
        case description
        case kind
    }

    public init(
        reason: McpAuthRequiredReason,
        oauthClient: McpOAuthClient? = nil,
        resource: ProtectedResourceMetadata,
        requiredScopes: [String]? = nil,
        description: String? = nil,
        kind: McpServerStatus,
        extra: [String: AnyCodable] = [:]
    ) {
        self.reason = reason
        self.oauthClient = oauthClient
        self.resource = resource
        self.requiredScopes = requiredScopes
        self.description = description
        self.kind = kind
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.reason = try container.decode(McpAuthRequiredReason.self, forKey: .reason)
        self.oauthClient = try container.decodeIfPresent(McpOAuthClient.self, forKey: .oauthClient)
        self.resource = try container.decode(ProtectedResourceMetadata.self, forKey: .resource)
        self.requiredScopes = try container.decodeIfPresent([String].self, forKey: .requiredScopes)
        self.description = try container.decodeIfPresent(String.self, forKey: .description)
        self.kind = try container.decode(McpServerStatus.self, forKey: .kind)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.reason, forKey: .reason)
        try container.encodeIfPresent(self.oauthClient, forKey: .oauthClient)
        try container.encode(self.resource, forKey: .resource)
        try container.encodeIfPresent(self.requiredScopes, forKey: .requiredScopes)
        try container.encodeIfPresent(self.description, forKey: .description)
        try container.encode(self.kind, forKey: .kind)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct McpServerErrorState: Codable, Sendable, Equatable {
    public var kind: McpServerStatus
    /// Error details.
    public var error: ErrorInfo
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
        case error
    }

    public init(
        kind: McpServerStatus,
        error: ErrorInfo,
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.error = error
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(McpServerStatus.self, forKey: .kind)
        self.error = try container.decode(ErrorInfo.self, forKey: .error)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try container.encode(self.error, forKey: .error)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct McpServerStoppedState: Codable, Sendable, Equatable {
    public var kind: McpServerStatus
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
    }

    public init(
        kind: McpServerStatus,
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(McpServerStatus.self, forKey: .kind)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct McpOAuthClient: Codable, Sendable, Equatable {
    /// OAuth client identifier registered with the authorization server.
    public var clientId: String
    /// OAuth client secret for a confidential client. Absence means the client is
    /// public and uses a secretless flow such as authorization code with PKCE.
    public var clientSecret: String?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case clientId
        case clientSecret
    }

    public init(
        clientId: String,
        clientSecret: String? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.clientId = clientId
        self.clientSecret = clientSecret
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.clientId = try container.decode(String.self, forKey: .clientId)
        self.clientSecret = try container.decodeIfPresent(String.self, forKey: .clientSecret)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.clientId, forKey: .clientId)
        try container.encodeIfPresent(self.clientSecret, forKey: .clientSecret)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct McpAuthRequirement: Codable, Sendable, Equatable {
    /// Why authentication is required.
    public var reason: McpAuthRequiredReason
    /// Pre-registered OAuth client to use for authorization. When present, clients
    /// MUST use these credentials instead of dynamic client registration.
    public var oauthClient: McpOAuthClient?
    /// RFC 9728 Protected Resource Metadata. The `resource` field is the
    /// canonical MCP server URI per RFC 8707, used as the OAuth `resource`
    /// indicator. `authorization_servers` is REQUIRED by the MCP
    /// authorization spec.
    public var resource: ProtectedResourceMetadata
    /// Scopes required for the current challenge, parsed from the
    /// `WWW-Authenticate: Bearer scope="…"` header (or `scopes_supported`
    /// fallback). Authoritative for the next authorization request — clients
    /// MUST NOT assume any subset/superset relationship to
    /// `resource.scopes_supported`.
    public var requiredScopes: [String]?
    /// Human-readable hint, typically from the OAuth `error_description`.
    public var description: String?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case reason
        case oauthClient
        case resource
        case requiredScopes
        case description
    }

    public init(
        reason: McpAuthRequiredReason,
        oauthClient: McpOAuthClient? = nil,
        resource: ProtectedResourceMetadata,
        requiredScopes: [String]? = nil,
        description: String? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.reason = reason
        self.oauthClient = oauthClient
        self.resource = resource
        self.requiredScopes = requiredScopes
        self.description = description
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.reason = try container.decode(McpAuthRequiredReason.self, forKey: .reason)
        self.oauthClient = try container.decodeIfPresent(McpOAuthClient.self, forKey: .oauthClient)
        self.resource = try container.decode(ProtectedResourceMetadata.self, forKey: .resource)
        self.requiredScopes = try container.decodeIfPresent([String].self, forKey: .requiredScopes)
        self.description = try container.decodeIfPresent(String.self, forKey: .description)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.reason, forKey: .reason)
        try container.encodeIfPresent(self.oauthClient, forKey: .oauthClient)
        try container.encode(self.resource, forKey: .resource)
        try container.encodeIfPresent(self.requiredScopes, forKey: .requiredScopes)
        try container.encodeIfPresent(self.description, forKey: .description)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct ToolCallClientContributor: Codable, Sendable, Equatable {
    public var kind: ToolCallContributorKind
    /// If this tool is provided by a client, the `clientId` of the owning client.
    /// Absent for server-side tools.
    ///
    /// When set, the identified client is responsible for executing the tool and
    /// dispatching `chat/toolCallComplete` with the result.
    public var clientId: String

    public init(
        kind: ToolCallContributorKind,
        clientId: String
    ) {
        self.kind = kind
        self.clientId = clientId
    }
}

public struct ToolCallMcpContributor: Codable, Sendable, Equatable {
    public var kind: ToolCallContributorKind
    /// Customization ID of the corresponding MCP server in {@link SessionState.customizations}.
    public var customizationId: String

    public init(
        kind: ToolCallContributorKind,
        customizationId: String
    ) {
        self.kind = kind
        self.customizationId = customizationId
    }
}

public struct FileEditSide: Codable, Sendable, Equatable {
    /// URI of the file on this side of the edit
    public var uri: String
    /// Reference to the file content on this side of the edit
    public var content: ContentRef

    public init(
        uri: String,
        content: ContentRef
    ) {
        self.uri = uri
        self.content = content
    }
}

public struct FileEditDiffStats: Codable, Sendable, Equatable {
    /// Number of items added (e.g., lines for text files, cells for notebooks)
    public var added: Int?
    /// Number of items removed (e.g., lines for text files, cells for notebooks)
    public var removed: Int?

    public init(
        added: Int? = nil,
        removed: Int? = nil
    ) {
        self.added = added
        self.removed = removed
    }
}

public struct FileEdit: Codable, Sendable, Equatable {
    /// The file state before the edit. Absent for file creations or for in-place file edits.
    public var before: FileEditSide?
    /// The file state after the edit. Absent for file deletions.
    public var after: FileEditSide?
    /// Optional diff display metadata
    public var diff: FileEditDiffStats?

    public init(
        before: FileEditSide? = nil,
        after: FileEditSide? = nil,
        diff: FileEditDiffStats? = nil
    ) {
        self.before = before
        self.after = after
        self.diff = diff
    }
}

public struct FileEditCollection: Codable, Sendable, Equatable {
    public var items: [FileEdit]

    public init(
        items: [FileEdit]
    ) {
        self.items = items
    }
}

public struct TerminalCommandResult: Codable, Sendable, Equatable {
    /// Exit code from the completed command, if reported by the runtime
    public var exitCode: Int?
    /// Preview of the command's output, for clients that are not subscribed
    /// to the terminal or that arrive after it is disposed. When `isPty` is
    /// `true` the preview may contain VT sequences; when `false` it is plain
    /// text.
    public var preview: String?
    /// Whether `preview` is known to be incomplete or truncated
    public var truncated: Bool?

    public init(
        exitCode: Int? = nil,
        preview: String? = nil,
        truncated: Bool? = nil
    ) {
        self.exitCode = exitCode
        self.preview = preview
        self.truncated = truncated
    }
}

public struct TerminalInfo: Codable, Sendable, Equatable {
    /// Terminal URI (subscribable for full terminal state)
    public var resource: String
    /// Human-readable terminal title
    public var title: String
    /// Who currently holds this terminal
    public var claim: TerminalClaim
    /// Current terminal process lifecycle.
    public var lifecycle: TerminalLifecycleState

    public init(
        resource: String,
        title: String,
        claim: TerminalClaim,
        lifecycle: TerminalLifecycleState
    ) {
        self.resource = resource
        self.title = title
        self.claim = claim
        self.lifecycle = lifecycle
    }
}

public struct TerminalClientClaim: Codable, Sendable, Equatable {
    /// Discriminant
    public var kind: TerminalClaimKind
    /// The `clientId` of the claiming client
    public var clientId: String

    public init(
        kind: TerminalClaimKind,
        clientId: String
    ) {
        self.kind = kind
        self.clientId = clientId
    }
}

public struct TerminalSessionClaim: Codable, Sendable, Equatable {
    /// Discriminant
    public var kind: TerminalClaimKind
    /// Session URI that claimed the terminal
    public var session: String
    /// Chat URI that claimed the terminal.
    public var chat: String
    /// Optional turn identifier within the chat.
    public var turnId: String?
    /// Optional tool call identifier within the turn
    public var toolCallId: String?

    public init(
        kind: TerminalClaimKind,
        session: String,
        chat: String,
        turnId: String? = nil,
        toolCallId: String? = nil
    ) {
        self.kind = kind
        self.session = session
        self.chat = chat
        self.turnId = turnId
        self.toolCallId = toolCallId
    }
}

public struct TerminalRunningLifecycleState: Codable, Sendable, Equatable {
    public var status: TerminalLifecycleStatus

    public init(
        status: TerminalLifecycleStatus
    ) {
        self.status = status
    }
}

public struct TerminalExitedLifecycleState: Codable, Sendable, Equatable {
    public var status: TerminalLifecycleStatus
    /// Process exit code, if the runtime reported one.
    public var exitCode: Int?

    public init(
        status: TerminalLifecycleStatus,
        exitCode: Int? = nil
    ) {
        self.status = status
        self.exitCode = exitCode
    }
}

public struct TerminalState: Codable, Sendable, Equatable {
    /// Human-readable terminal title
    public var title: String
    /// Current working directory of the terminal process
    public var cwd: String?
    /// Terminal width in columns
    public var cols: Int?
    /// Terminal height in rows
    public var rows: Int?
    /// Typed content parts, replacing the flat `content: string`.
    ///
    /// Naive consumers that only need the raw VT stream can reconstruct it with:
    /// `content.map(p => p.type === 'command' ? p.output : p.value).join('')`
    ///
    /// Consumers that need command boundaries can filter by part type.
    public var content: [TerminalContentPart]
    /// Current terminal process lifecycle.
    public var lifecycle: TerminalLifecycleState
    /// Who currently holds this terminal
    public var claim: TerminalClaim
    /// Whether this terminal emits `terminal/commandExecuted` and
    /// `terminal/commandFinished` actions and populates `command`-typed parts.
    ///
    /// Clients MUST check this flag before relying on command detection.
    /// Do NOT use the presence of a `command` part as a feature flag — parts
    /// are absent in the normal idle state.
    public var supportsCommandDetection: Bool?
    /// Whether this terminal-style resource is backed by a pseudoterminal.
    /// When `false`, output is plain text and clients do not need to parse
    /// VT sequences.
    public var isPty: Bool?

    public init(
        title: String,
        cwd: String? = nil,
        cols: Int? = nil,
        rows: Int? = nil,
        content: [TerminalContentPart],
        lifecycle: TerminalLifecycleState,
        claim: TerminalClaim,
        supportsCommandDetection: Bool? = nil,
        isPty: Bool? = nil
    ) {
        self.title = title
        self.cwd = cwd
        self.cols = cols
        self.rows = rows
        self.content = content
        self.lifecycle = lifecycle
        self.claim = claim
        self.supportsCommandDetection = supportsCommandDetection
        self.isPty = isPty
    }
}

public struct TerminalUnclassifiedPart: Codable, Sendable, Equatable {
    public var type: String
    /// Accumulated VT output. Appended to by `terminal/data` when no command is executing.
    public var value: String

    public init(
        type: String,
        value: String
    ) {
        self.type = type
        self.value = value
    }
}

public struct TerminalCommandPart: Codable, Sendable, Equatable {
    public var type: String
    /// Stable id matching the `commandId` on the corresponding
    /// `terminal/commandExecuted` and `terminal/commandFinished` actions.
    public var commandId: String
    /// The command line submitted to the shell.
    public var commandLine: String
    /// Accumulated VT output. Appended to by `terminal/data` while `isComplete`
    /// is false. Shell integration escape sequences are stripped by the server.
    public var output: String
    /// Unix timestamp (ms) when execution started, as reported by the server.
    public var timestamp: Int
    /// Whether the command has finished.
    public var isComplete: Bool
    /// Shell exit code. Set at completion. `undefined` if unknown.
    public var exitCode: Int?
    /// Wall-clock duration in milliseconds. Set at completion.
    public var durationMs: Int?

    public init(
        type: String,
        commandId: String,
        commandLine: String,
        output: String,
        timestamp: Int,
        isComplete: Bool,
        exitCode: Int? = nil,
        durationMs: Int? = nil
    ) {
        self.type = type
        self.commandId = commandId
        self.commandLine = commandLine
        self.output = output
        self.timestamp = timestamp
        self.isComplete = isComplete
        self.exitCode = exitCode
        self.durationMs = durationMs
    }
}

public struct UsageInfo: Codable, Sendable, Equatable {
    /// Input tokens consumed
    public var inputTokens: Int?
    /// Output tokens generated
    public var outputTokens: Int?
    /// Model used
    public var model: String?
    /// Tokens read from cache
    public var cacheReadTokens: Int?
    /// Additional provider-specific metadata for this usage report.
    /// Clients MAY look for well-known optional keys here to provide enhanced UI.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case inputTokens
        case outputTokens
        case model
        case cacheReadTokens
        case meta = "_meta"
    }

    public init(
        inputTokens: Int? = nil,
        outputTokens: Int? = nil,
        model: String? = nil,
        cacheReadTokens: Int? = nil,
        meta: [String: AnyCodable]? = nil
    ) {
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.model = model
        self.cacheReadTokens = cacheReadTokens
        self.meta = meta
    }
}

public struct ErrorInfo: Codable, Sendable, Equatable {
    /// Error type identifier. Hosts MAY send any value; clients treat one they
    /// don't recognize as a generic failure. These values are well-known
    /// wherever an `ErrorInfo` appears, including turn errors and model
    /// responses:
    ///
    /// - `rateLimited`: the host or the provider is over a rate or capacity
    /// limit. Retry later, with backoff.
    /// - `quotaExceeded`: the account's quota is used up. Don't retry until the
    /// user acts.
    /// - `timeout`: the host's time limit passed. May retry.
    /// - `invalidToolCall`: a model called a tool that wasn't offered, or with
    /// arguments that aren't a JSON object. May retry.
    public var errorType: String
    /// The {@link AhpErrorCodes} value for this error, when one applies. For
    /// example, a turn whose registered model source can't serve it ends with
    /// `ModelSourceUnavailable`.
    ///
    /// Stability: 1.0 - Early development.
    public var errorCode: Int?
    /// Human-readable error message
    public var message: String
    /// Stack trace
    public var stack: String?
    /// Additional provider-specific metadata for this error.
    /// Clients MAY look for well-known optional keys here to provide enhanced UI
    /// (e.g. a structured chat fetch error for richer, localized messaging).
    public var meta: [String: AnyCodable]?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case errorType
        case errorCode
        case message
        case stack
        case meta = "_meta"
    }

    public init(
        errorType: String,
        errorCode: Int? = nil,
        message: String,
        stack: String? = nil,
        meta: [String: AnyCodable]? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.errorType = errorType
        self.errorCode = errorCode
        self.message = message
        self.stack = stack
        self.meta = meta
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.errorType = try container.decode(String.self, forKey: .errorType)
        self.errorCode = try container.decodeIfPresent(Int.self, forKey: .errorCode)
        self.message = try container.decode(String.self, forKey: .message)
        self.stack = try container.decodeIfPresent(String.self, forKey: .stack)
        self.meta = try container.decodeIfPresent([String: AnyCodable].self, forKey: .meta)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.errorType, forKey: .errorType)
        try container.encodeIfPresent(self.errorCode, forKey: .errorCode)
        try container.encode(self.message, forKey: .message)
        try container.encodeIfPresent(self.stack, forKey: .stack)
        try container.encodeIfPresent(self.meta, forKey: .meta)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct Snapshot: Codable, Sendable, Equatable {
    /// The subscribed channel URI (e.g. `ahp-root://`, `ahp-session:/<uuid>`, `ahp-chat:/<uuid>`, or `ahp-canvas:/<uuid>`)
    public var resource: String
    /// The current state of the resource. A channel with no state fields, such as a
    /// telemetry channel, has an {@link EmptyState}. Later protocol versions can add
    /// new kinds of state; a client MUST NOT fail on a state that it does not
    /// recognize, and ignores that snapshot.
    public var state: SnapshotState
    /// The `serverSeq` at which this snapshot was taken. Subsequent actions will have `serverSeq > fromSeq`.
    public var fromSeq: Int

    enum CodingKeys: String, CodingKey {
        case resource
        case state
        case fromSeq
    }

    public init(
        resource: String,
        state: SnapshotState,
        fromSeq: Int
    ) {
        self.resource = resource
        self.state = state
        self.fromSeq = fromSeq
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.resource = try container.decode(String.self, forKey: .resource)
        self.state = try SnapshotState.decode(resource: resource, from: container.superDecoder(forKey: .state))
        self.fromSeq = try container.decode(Int.self, forKey: .fromSeq)
    }
}

/// The state of a channel that has no state fields, such as a telemetry
/// channel. It is always the empty object `{}`.
///
/// Every windowed subscription starts with a snapshot, including subscriptions
/// to these channels, so a channel can gain state fields in a later revision
/// without changing how windowed subscriptions start. With ordinary delivery,
/// the server MAY omit a snapshot whose state is an `EmptyState`.
///
/// Stability: 1.0 - Early development.
public struct EmptyState: Codable, Sendable, Equatable {

    public init(

    ) {
    }
}

public struct CanvasReference: Codable, Sendable, Equatable {
    /// Canvas channel URI. Subscribe to this resource for the full state.
    public var resource: String

    public init(
        resource: String
    ) {
        self.resource = resource
    }
}

public struct CanvasState: Codable, Sendable, Equatable {
    /// Stable caller-supplied instance identifier.
    public var instanceId: String
    /// Owning extension/provider identifier.
    public var extensionId: String
    /// Owning extension display name, when available.
    public var extensionName: String?
    /// Provider-local canvas type identifier.
    public var canvasId: String
    /// Provider-supplied title, when available.
    public var title: String?
    /// Provider-supplied status text, when available.
    public var status: String?
    /// Absolute URI of the canvas's live content, typically an HTTP(S) URL;
    /// absent when the live source is unavailable. Hosts MUST clear this field
    /// when the provider becomes unavailable.
    ///
    /// A client that can't load this URI directly, for example because it is a
    /// loopback address in the host's environment or uses a scheme that the
    /// client doesn't load, reads it with `resourceRead`. The client resolves the
    /// relative references in its content and reads them the same way. Hosts
    /// SHOULD serve reads of this URI, and of other URLs on its origin when it is
    /// an HTTP(S) URL, to clients that can subscribe to the canvas. The provider
    /// chooses the URI, so the host decides which sources it is willing to read.
    ///
    /// Source URIs MUST be redacted from diagnostic logs and MUST NOT be reused
    /// from persisted state after a provider or host restart.
    public var uri: String?

    public init(
        instanceId: String,
        extensionId: String,
        extensionName: String? = nil,
        canvasId: String,
        title: String? = nil,
        status: String? = nil,
        uri: String? = nil
    ) {
        self.instanceId = instanceId
        self.extensionId = extensionId
        self.extensionName = extensionName
        self.canvasId = canvasId
        self.title = title
        self.status = status
        self.uri = uri
    }
}

/// A Git repository that a session or chat works in.
///
/// Listed in {@link SessionState.repositories} and
/// {@link ChatState.repositories}. Clients expand the `{repositoryId}`
/// variable of a {@link Changeset.uriTemplate} with {@link Repository.id}.
///
/// Stability: 1.0 - Early development.
public struct Repository: Codable, Sendable, Equatable {
    /// Opaque host-issued identifier. The host persists it with the session, so
    /// it stays the same across host and client restarts, and when the
    /// repository moves into a worktree. The host never reuses it for another
    /// repository of the same session. MUST NOT contain `/`.
    public var id: String
    /// Current repository root: the worktree root when the session works in a
    /// worktree. Lets clients match {@link Repository.id} to repository data
    /// they already have. Clients MUST NOT use it as an identity.
    public var root: String

    public init(
        id: String,
        root: String
    ) {
        self.id = id
        self.root = root
    }
}

public struct Changeset: Codable, Sendable, Equatable {
    /// Human-readable label, e.g. `"Uncommitted Changes"`.
    public var label: String
    /// RFC 6570 URI template. Clients parse the variables directly out of the
    /// template using the standard `{name}` syntax — they are not redeclared
    /// here.
    ///
    /// Only the following template shapes are defined by this protocol; any
    /// other variable name MUST be ignored by clients (there is no
    /// protocol-defined way to obtain values for unknown variables):
    ///
    /// | Variables in template                       | Meaning                                                                              |
    /// | ------------------------------------------- | ------------------------------------------------------------------------------------ |
    /// | _(none)_                                    | A static changeset scoped to the advertising session or chat. The template is itself a subscribable URI. |
    /// | `{turnId}`                                  | Per-turn slice. Expand with a `Turn.id` from the advertising chat or session.        |
    /// | `{originalTurnId}` and `{modifiedTurnId}`   | Diff between two turns. Both variables MUST be present.                              |
    /// | `{repositoryId}`                            | One repository's changeset. Required: expand with a {@link Repository.id} from the advertising session's or chat's `repositories`. |
    ///
    /// Hosts MUST NOT advertise `{repositoryId}` to clients that don't declare
    /// {@link ClientCapabilities.repositoryChangesets | `repositoryChangesets`}.
    ///
    /// Future protocol versions MAY add new well-known variables.
    public var uriTemplate: String
    /// Optional longer description.
    public var description: String?
    /// Advisory hint describing what kind of changeset this is, so clients can
    /// group, sort, or render an appropriate icon without parsing
    /// {@link uriTemplate}. Recognized values include:
    ///
    /// - `'session'`: a static, session-wide changeset covering all changes the
    /// agent has produced in this session.
    /// - `'branch'`: changes relative to a base branch (e.g. a feature branch
    /// diffed against `main`).
    /// - `'uncommitted'`: the workspace's current uncommitted changes.
    /// - `'turn'`: changes produced by a single turn. Typically paired with a
    /// `{turnId}` variable in {@link uriTemplate}.
    /// - `'compare-turns'`: a diff between two turns. Typically paired with
    /// `{originalTurnId}` and `{modifiedTurnId}` variables in
    /// {@link uriTemplate}.
    ///
    /// When the advertising session or chat lists `repositories` and the client
    /// declared
    /// {@link ClientCapabilities.repositoryChangesets | `repositoryChangesets`},
    /// the host MUST advertise `'branch'` and `'uncommitted'` once each, with a
    /// `{repositoryId}` variable, rather than once per repository.
    ///
    /// Implementations MAY provide additional values; clients SHOULD fall back
    /// to a reasonable default when an unknown value is encountered.
    public var changeKind: String
    /// Optional capability declarations for this changeset. Absent (or an empty
    /// object) means the changeset advertises no optional capabilities.
    ///
    /// Because the catalogue entry is delivered up-front on the advertising
    /// session or chat's changeset list, clients can decide whether to surface
    /// capability-gated UI (such as review checkboxes) without first subscribing
    /// to the changeset URI. Mirrors the presence-flag convention of
    /// `ClientCapabilities`.
    public var capabilities: ChangesetCapabilities?

    public init(
        label: String,
        uriTemplate: String,
        description: String? = nil,
        changeKind: String,
        capabilities: ChangesetCapabilities? = nil
    ) {
        self.label = label
        self.uriTemplate = uriTemplate
        self.description = description
        self.changeKind = changeKind
        self.capabilities = capabilities
    }
}

public struct ChangesetCapabilities: Codable, Sendable, Equatable {
    /// The changeset supports the per-file **review** workflow. When declared,
    /// clients MAY surface a GitHub-style "Viewed" toggle per file and dispatch
    /// {@link ChangesetFilesReviewChangedAction | `changeset/filesReviewChanged`} to
    /// set each file's {@link ChangesetFile.reviewed} flag. Clients that omit
    /// handling MUST treat the changeset as non-reviewable.
    public var review: [String: AnyCodable]?

    public init(
        review: [String: AnyCodable]? = nil
    ) {
        self.review = review
    }
}

public struct ChangesetState: Codable, Sendable, Equatable {
    /// Computation lifecycle.
    public var status: ChangesetStatus
    /// Present iff `status === ChangesetStatus.Error`.
    public var error: ErrorInfo?
    /// Files in this changeset, keyed by {@link ChangesetFile.id}.
    public var files: [ChangesetFile]
    /// Operations the client may invoke against this changeset. Omit when no
    /// operations are available.
    public var operations: [ChangesetOperation]?

    public init(
        status: ChangesetStatus,
        error: ErrorInfo? = nil,
        files: [ChangesetFile],
        operations: [ChangesetOperation]? = nil
    ) {
        self.status = status
        self.error = error
        self.files = files
        self.operations = operations
    }
}

public struct ChangesetFile: Codable, Sendable, Equatable {
    /// Stable identifier within the changeset. Typically `after.uri`
    /// (or `before.uri` for deletions).
    public var id: String
    /// Reuses the existing {@link FileEdit} shape. Clients derive line
    /// additions, deletions, and rename/create/delete semantics from this.
    public var edit: FileEdit
    /// Whether a reviewer has marked this file as reviewed (the GitHub-style
    /// "Viewed" checkbox). Absent is equivalent to `false` — clients MUST treat
    /// a missing value as not-yet-reviewed.
    ///
    /// Requires the changeset to advertise {@link ChangesetCapabilities.review}.
    /// Clients toggle it by dispatching
    /// {@link ChangesetFilesReviewChangedAction | `changeset/filesReviewChanged`};
    /// the server MAY also originate it (e.g. an agent self-reviewing its own
    /// output).
    ///
    /// Review is **not** reset automatically when a file's contents or nonce
    /// change under a stable id. The server,
    /// which is the authority on what changed, resets review explicitly — either
    /// by re-emitting the file (via {@link ChangesetFileSetAction} or
    /// {@link ChangesetContentChangedAction}) without `reviewed: true`, or by
    /// dispatching `changeset/filesReviewChanged` with `reviewed: false`.
    public var reviewed: Bool?
    /// Server-defined opaque metadata, surfaced to operations and tooling
    /// but not interpreted by the protocol.
    public var meta: [String: AnyCodable]?
    /// Optional host-issued token for this reviewable change, which clients MAY
    /// echo in {@link ChangesetOperationTarget.nonce}.
    /// Hosts SHOULD update a published nonce whenever contents of the file change.
    public var nonce: String?
    /// Host-reported activity on this file, as a bitset of
    /// {@link ChangesetFileStatus} flags. Absent or `0` means no activity is
    /// reported. This is advisory; the absence of
    /// {@link ChangesetFileStatus.Editing} does not guarantee that modifying the
    /// file is safe.
    public var status: ChangesetFileStatus?

    enum CodingKeys: String, CodingKey {
        case id
        case edit
        case reviewed
        case meta = "_meta"
        case nonce
        case status
    }

    public init(
        id: String,
        edit: FileEdit,
        reviewed: Bool? = nil,
        meta: [String: AnyCodable]? = nil,
        nonce: String? = nil,
        status: ChangesetFileStatus? = nil
    ) {
        self.id = id
        self.edit = edit
        self.reviewed = reviewed
        self.meta = meta
        self.nonce = nonce
        self.status = status
    }
}

public struct ChangesetOperation: Codable, Sendable, Equatable {
    /// Stable identifier, unique within this changeset.
    public var id: String
    /// Human-readable button/menu label.
    public var label: String
    /// Optional longer description shown on hover or in tooltips.
    public var description: String?
    /// Where this operation can be invoked.
    public var scopes: [ChangesetOperationScope]
    /// Optional confirmation prompt to show before invoking. When present,
    /// the client MUST display this message to the user (typically in a
    /// confirmation dialog) and only invoke the operation after the user
    /// accepts. The presence of this field also signals that the operation
    /// is destructive — clients SHOULD style the affirmative button
    /// accordingly (e.g. with a warning colour).
    public var confirmation: StringOrMarkdown?
    /// Optional generic icon hint, e.g. `"check"`, `"trash"`.
    public var icon: String?
    /// Optional group identifier, used to group related operations together.
    public var group: String?
    /// Current execution status. The server sets
    /// {@link ChangesetOperationStatus.Running | Running} while an invocation
    /// is in flight, {@link ChangesetOperationStatus.Error | Error} when the
    /// most recent invocation failed, and
    /// {@link ChangesetOperationStatus.Idle | Idle} otherwise.
    ///
    /// Clients SHOULD reflect this state in the UI — e.g. disabling the
    /// control or showing a spinner while `Running`, and surfacing
    /// {@link error} while `Error`.
    public var status: ChangesetOperationStatus
    /// Cause of failure. Present iff
    /// `status === ChangesetOperationStatus.Error`; otherwise omitted.
    public var error: ErrorInfo?

    public init(
        id: String,
        label: String,
        description: String? = nil,
        scopes: [ChangesetOperationScope],
        confirmation: StringOrMarkdown? = nil,
        icon: String? = nil,
        group: String? = nil,
        status: ChangesetOperationStatus,
        error: ErrorInfo? = nil
    ) {
        self.id = id
        self.label = label
        self.description = description
        self.scopes = scopes
        self.confirmation = confirmation
        self.icon = icon
        self.group = group
        self.status = status
        self.error = error
    }
}

public struct AnnotationsSummary: Codable, Sendable, Equatable {
    /// The subscribable annotations channel URI for the owning session
    /// (`ahp-annotations:/<uuid>`, where `<uuid>` is the owning session's id).
    /// Clients should use this value rather than derive it from the session URI.
    public var resource: String
    /// Total number of {@link Annotation} entries in the channel.
    public var annotationCount: Int
    /// Total number of {@link AnnotationEntry} entries across every annotation.
    public var entryCount: Int

    public init(
        resource: String,
        annotationCount: Int,
        entryCount: Int
    ) {
        self.resource = resource
        self.annotationCount = annotationCount
        self.entryCount = entryCount
    }
}

public struct AnnotationsState: Codable, Sendable, Equatable {
    /// Annotations in this channel, keyed by {@link Annotation.id}.
    public var annotations: [Annotation]

    public init(
        annotations: [Annotation]
    ) {
        self.annotations = annotations
    }
}

public struct AnnotationOrigin: Codable, Sendable, Equatable {
    /// Owning session URI.
    public var session: String
    /// Owning chat URI, when the annotation is scoped to a chat.
    public var chat: String?
    /// Turn identifier within {@link chat}, when the annotation is scoped to a turn.
    public var turnId: String?

    public init(
        session: String,
        chat: String? = nil,
        turnId: String? = nil
    ) {
        self.session = session
        self.chat = chat
        self.turnId = turnId
    }
}

public struct Annotation: Codable, Sendable, Equatable {
    /// Stable identifier within the annotations channel. Assigned by the client
    /// that dispatches the creating {@link AnnotationsSetAction}.
    public var id: String
    /// Provenance of the content this annotation is anchored to.
    public var origin: AnnotationOrigin
    /// The file the annotation is anchored to.
    public var resource: String
    /// Range within {@link resource} the annotation is anchored to. When
    /// omitted the annotation is anchored to the entire file.
    public var range: TextRange?
    /// Whether the annotation has been resolved. Newly created annotations are
    /// always unresolved (`false`); a client marks an annotation resolved (or
    /// re-opens it) by dispatching an {@link AnnotationsUpdatedAction} carrying
    /// the updated flag (or an {@link AnnotationsSetAction} when replacing the
    /// whole annotation).
    public var resolved: Bool
    /// Entries in this annotation, in dispatch order (oldest first). MUST
    /// contain at least one entry.
    public var entries: [AnnotationEntry]
    /// Producer-defined opaque metadata, surfaced to tooling but not
    /// interpreted by the protocol.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case id
        case origin
        case resource
        case range
        case resolved
        case entries
        case meta = "_meta"
    }

    public init(
        id: String,
        origin: AnnotationOrigin,
        resource: String,
        range: TextRange? = nil,
        resolved: Bool,
        entries: [AnnotationEntry],
        meta: [String: AnyCodable]? = nil
    ) {
        self.id = id
        self.origin = origin
        self.resource = resource
        self.range = range
        self.resolved = resolved
        self.entries = entries
        self.meta = meta
    }
}

public struct AnnotationEntry: Codable, Sendable, Equatable {
    /// Stable identifier within the enclosing annotation. Assigned by the client
    /// that dispatches the {@link AnnotationsEntrySetAction} (or the enclosing
    /// {@link AnnotationsSetAction}) introducing the entry.
    public var id: String
    /// Entry body. A bare `string` is rendered as plain text; pass
    /// `{ markdown: "…" }` to opt into Markdown rendering. See
    /// {@link StringOrMarkdown}.
    public var text: StringOrMarkdown
    /// Producer-defined opaque metadata, surfaced to tooling but not
    /// interpreted by the protocol.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case id
        case text
        case meta = "_meta"
    }

    public init(
        id: String,
        text: StringOrMarkdown,
        meta: [String: AnyCodable]? = nil
    ) {
        self.id = id
        self.text = text
        self.meta = meta
    }
}

public struct TelemetryCapabilities: Codable, Sendable, Equatable {
    /// Channel URI (or RFC 6570 URI template) for OTLP log records
    /// (`otlp/exportLogs` notifications).
    ///
    /// The following template variables are defined by this protocol; any
    /// other variable name MUST be ignored by clients (there is no
    /// protocol-defined way to obtain values for unknown variables):
    ///
    /// | Variables in template | Meaning                                                                                                 |
    /// | --------------------- | ------------------------------------------------------------------------------------------------------- |
    /// | _(none)_              | The host does not support subscriber-side severity filtering. The template is itself a subscribable URI. |
    /// | `{level}`             | Minimum OTLP severity to deliver. Expand to one of the [OTLP `SeverityNumber`](https://opentelemetry.io/docs/specs/otel/logs/data-model/#field-severitynumber) short names (case-insensitive): `trace`, `debug`, `info`, `warn`, `error`, `fatal`. The server delivers log records whose `severityNumber` falls in the corresponding band or above. |
    ///
    /// Hosts SHOULD honour the expanded `{level}`; clients MUST still filter
    /// defensively in case a host ignores the parameter. Hosts that do not
    /// advertise `{level}` deliver all severities.
    ///
    /// Future protocol versions MAY add new well-known variables (e.g. scope
    /// or attribute filters).
    public var logs: String?
    /// Channel URI for OTLP spans (`otlp/exportTraces` notifications). No
    /// template variables are defined by this protocol version.
    public var traces: String?
    /// Channel URI for OTLP metric data points (`otlp/exportMetrics`
    /// notifications). No template variables are defined by this protocol
    /// version.
    public var metrics: String?

    public init(
        logs: String? = nil,
        traces: String? = nil,
        metrics: String? = nil
    ) {
        self.logs = logs
        self.traces = traces
        self.metrics = metrics
    }
}

public struct ResourceWatchState: Codable, Sendable, Equatable {
    /// The URI being watched. For recursive watches this is the root of the
    /// subtree; for non-recursive watches this is the single file or
    /// directory.
    public var root: String
    /// `true` if the watcher reports changes for descendants of `root`;
    /// `false` if it only reports changes to `root` itself (and, when
    /// `root` is a directory, its direct children).
    public var recursive: Bool
    /// Optional glob patterns or paths relative to `root` to exclude from
    /// change reporting.
    public var excludes: AnyCodable?
    /// Optional glob patterns or paths relative to `root` to restrict
    /// change reporting to. Omit to report every change under `root`
    /// subject to `excludes`.
    public var includes: AnyCodable?

    public init(
        root: String,
        recursive: Bool,
        excludes: AnyCodable? = nil,
        includes: AnyCodable? = nil
    ) {
        self.root = root
        self.recursive = recursive
        self.excludes = excludes
        self.includes = includes
    }
}

public struct ResourceChange: Codable, Sendable, Equatable {
    /// The URI of the resource that changed.
    public var uri: String
    /// The kind of change observed.
    public var type: ResourceChangeType

    public init(
        uri: String,
        type: ResourceChangeType
    ) {
        self.uri = uri
        self.type = type
    }
}

public struct AutomationSessionOrigin: Codable, Sendable, Equatable {
    public var kind: SessionOriginKind
    /// Owning {@link AutomationEntry.resource}.
    public var automation: String
    /// Owning {@link AutomationRunState.resource}.
    public var run: String

    public init(
        kind: SessionOriginKind,
        automation: String,
        run: String
    ) {
        self.kind = kind
        self.automation = automation
        self.run = run
    }
}

public struct AutomationSchedule: Codable, Sendable, Equatable {
    /// Five-field AHP cron expression described by {@link AutomationSchedule}.
    public var expression: String
    /// IANA Time Zone Database identifier used to interpret the expression, for
    /// example `"UTC"` or `"Europe/Berlin"`.
    public var timeZone: String
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case expression
        case timeZone
    }

    public init(
        expression: String,
        timeZone: String,
        extra: [String: AnyCodable] = [:]
    ) {
        self.expression = expression
        self.timeZone = timeZone
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.expression = try container.decode(String.self, forKey: .expression)
        self.timeZone = try container.decode(String.self, forKey: .timeZone)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.expression, forKey: .expression)
        try container.encode(self.timeZone, forKey: .timeZone)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct AutomationScheduleTrigger: Codable, Sendable, Equatable {
    /// Identifier unique and stable within this automation definition. Recorded in
    /// {@link AutomationTriggeredRunOrigin.triggerId} when this trigger creates a
    /// run.
    public var id: String
    public var kind: AutomationTriggerKind
    /// Recurrence and time zone evaluated by the host.
    public var schedule: AutomationSchedule
    /// Policy for missed occurrences. Omission is equivalent to
    /// {@link AutomationMisfirePolicy.RunOnce}.
    public var misfirePolicy: AutomationMisfirePolicy?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case kind
        case schedule
        case misfirePolicy
    }

    public init(
        id: String,
        kind: AutomationTriggerKind,
        schedule: AutomationSchedule,
        misfirePolicy: AutomationMisfirePolicy? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.id = id
        self.kind = kind
        self.schedule = schedule
        self.misfirePolicy = misfirePolicy
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.kind = try container.decode(AutomationTriggerKind.self, forKey: .kind)
        self.schedule = try container.decode(AutomationSchedule.self, forKey: .schedule)
        self.misfirePolicy = try container.decodeIfPresent(AutomationMisfirePolicy.self, forKey: .misfirePolicy)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.kind, forKey: .kind)
        try container.encode(self.schedule, forKey: .schedule)
        try container.encodeIfPresent(self.misfirePolicy, forKey: .misfirePolicy)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct AutomationEventTrigger: Codable, Sendable, Equatable {
    /// Identifier unique and stable within this automation definition. Recorded in
    /// {@link AutomationTriggeredRunOrigin.triggerId} when this trigger creates a
    /// run.
    public var id: String
    public var kind: AutomationTriggerKind
    /// Matches {@link AutomationTriggerDefinition.type}.
    public var type: String
    /// Host-normalized human-readable trigger type name.
    public var title: String
    /// Optional host-normalized explanation of the trigger source.
    public var description: String?
    /// Selected events for this trigger type.
    ///
    /// Event ids carry the trigger semantics. Titles and descriptions are
    /// last-known display metadata and do not indicate current availability.
    public var events: [AutomationTriggerEventDefinition]
    /// Values described by {@link AutomationTriggerDefinition.configSchema}.
    /// Clients MUST preserve unknown entries when editing other fields.
    public var config: [String: AnyCodable]?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case kind
        case type
        case title
        case description
        case events
        case config
    }

    public init(
        id: String,
        kind: AutomationTriggerKind,
        type: String,
        title: String,
        description: String? = nil,
        events: [AutomationTriggerEventDefinition],
        config: [String: AnyCodable]? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.id = id
        self.kind = kind
        self.type = type
        self.title = title
        self.description = description
        self.events = events
        self.config = config
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.kind = try container.decode(AutomationTriggerKind.self, forKey: .kind)
        self.type = try container.decode(String.self, forKey: .type)
        self.title = try container.decode(String.self, forKey: .title)
        self.description = try container.decodeIfPresent(String.self, forKey: .description)
        self.events = try container.decode([AutomationTriggerEventDefinition].self, forKey: .events)
        self.config = try container.decodeIfPresent([String: AnyCodable].self, forKey: .config)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.kind, forKey: .kind)
        try container.encode(self.type, forKey: .type)
        try container.encode(self.title, forKey: .title)
        try container.encodeIfPresent(self.description, forKey: .description)
        try container.encode(self.events, forKey: .events)
        try container.encodeIfPresent(self.config, forKey: .config)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct AutomationOneTimeTrigger: Codable, Sendable, Equatable {
    /// Identifier unique and stable within this automation definition. Recorded in
    /// {@link AutomationTriggeredRunOrigin.triggerId} when this trigger creates a
    /// run.
    public var id: String
    public var kind: AutomationTriggerKind
    /// Scheduled run timestamp in ISO 8601 format.
    public var runAt: String
    /// Policy when {@link runAt} passes while automatic execution is unavailable.
    /// Omission is equivalent to {@link AutomationMisfirePolicy.RunOnce}.
    public var misfirePolicy: AutomationMisfirePolicy?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case kind
        case runAt
        case misfirePolicy
    }

    public init(
        id: String,
        kind: AutomationTriggerKind,
        runAt: String,
        misfirePolicy: AutomationMisfirePolicy? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.id = id
        self.kind = kind
        self.runAt = runAt
        self.misfirePolicy = misfirePolicy
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.kind = try container.decode(AutomationTriggerKind.self, forKey: .kind)
        self.runAt = try container.decode(String.self, forKey: .runAt)
        self.misfirePolicy = try container.decodeIfPresent(AutomationMisfirePolicy.self, forKey: .misfirePolicy)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.kind, forKey: .kind)
        try container.encode(self.runAt, forKey: .runAt)
        try container.encodeIfPresent(self.misfirePolicy, forKey: .misfirePolicy)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct AutomationTriggerEventDefinition: Codable, Sendable, Equatable {
    /// Stable event id.
    public var id: String
    /// Human-readable event name.
    public var title: String
    /// Optional longer explanation of when this event fires.
    public var description: String?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id
        case title
        case description
    }

    public init(
        id: String,
        title: String,
        description: String? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try container.decode(String.self, forKey: .id)
        self.title = try container.decode(String.self, forKey: .title)
        self.description = try container.decodeIfPresent(String.self, forKey: .description)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.id, forKey: .id)
        try container.encode(self.title, forKey: .title)
        try container.encodeIfPresent(self.description, forKey: .description)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct AutomationTriggerDefinition: Codable, Sendable, Equatable {
    /// Stable type id stored in {@link AutomationEventTrigger.type}.
    public var type: String
    /// Human-readable trigger type name.
    public var title: String
    /// Optional longer explanation of the trigger source.
    public var description: String?
    /// Events available for selection. Saved triggers retain their selected event descriptors.
    public var events: [AutomationTriggerEventDefinition]
    /// Optional schema for {@link AutomationEventTrigger.config}.
    public var configSchema: ConfigSchema?

    public init(
        type: String,
        title: String,
        description: String? = nil,
        events: [AutomationTriggerEventDefinition],
        configSchema: ConfigSchema? = nil
    ) {
        self.type = type
        self.title = title
        self.description = description
        self.events = events
        self.configSchema = configSchema
    }
}

public struct AutomationSessionTemplate: Codable, Sendable, Equatable {
    /// Provider id matching {@link AgentInfo.provider}. Omit to use the host's default provider.
    public var provider: String?
    /// Optional model selection resolved when a run starts. Its
    /// {@link ModelSelection.id} matches a {@link SessionModelInfo.id} advertised
    /// by the selected provider.
    public var model: ModelSelection?
    /// Optional custom agent selection identified by {@link AgentSelection.uri}.
    public var agent: AgentSelection?
    /// Ordered working-directory URIs for each created session, equivalent to
    /// {@link CreateSessionParams.workingDirectories}. Absence means a
    /// workspace-less session.
    public var workingDirectories: [String]?
    /// Session configuration values equivalent to
    /// {@link CreateSessionParams.config}, normally obtained from
    /// {@link ResolveSessionConfigResult.values}.
    public var config: [String: AnyCodable]?
    /// Client plugins to make available in every session a run creates, in the same
    /// published shape as
    /// {@link SessionActiveClient.customizations | `activeClients[].customizations`}.
    /// Entries are keyed by `id`.
    ///
    /// Runs usually start when no client is connected, so the host does not
    /// resolve these URIs at run time. Instead, when it accepts a
    /// {@link AutomationCreateRequestedAction | `automation/createRequested`} or
    /// {@link AutomationUpdateRequestedAction | `automation/updateRequested`}
    /// that adds an entry or changes an entry's `uri` or `nonce`, the host
    /// captures a host-owned copy of the plugin. For client-served URIs such as
    /// `virtual://…`, it reads the contents from the dispatching client with
    /// server→client `resource*` requests. If a capture fails, the host rejects
    /// the whole action. Entries whose `id`, `uri`, and `nonce` are unchanged keep
    /// their existing copy, so any client can re-submit a template it received
    /// without being able to serve the plugin itself. The resulting copies are
    /// reported in {@link AutomationEntry.customizations}.
    ///
    /// The host MAY share one stored copy between entries with equal `uri` and
    /// `nonce`, including across automations; this is not observable to clients.
    ///
    /// Clients MUST NOT set this field unless the host advertises
    /// {@link AutomationCapabilities.customizations}.
    public var customizations: [ClientPluginCustomization]?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case provider
        case model
        case agent
        case workingDirectories
        case config
        case customizations
    }

    public init(
        provider: String? = nil,
        model: ModelSelection? = nil,
        agent: AgentSelection? = nil,
        workingDirectories: [String]? = nil,
        config: [String: AnyCodable]? = nil,
        customizations: [ClientPluginCustomization]? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.provider = provider
        self.model = model
        self.agent = agent
        self.workingDirectories = workingDirectories
        self.config = config
        self.customizations = customizations
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.provider = try container.decodeIfPresent(String.self, forKey: .provider)
        self.model = try container.decodeIfPresent(ModelSelection.self, forKey: .model)
        self.agent = try container.decodeIfPresent(AgentSelection.self, forKey: .agent)
        self.workingDirectories = try container.decodeIfPresent([String].self, forKey: .workingDirectories)
        self.config = try container.decodeIfPresent([String: AnyCodable].self, forKey: .config)
        self.customizations = try container.decodeIfPresent([ClientPluginCustomization].self, forKey: .customizations)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(self.provider, forKey: .provider)
        try container.encodeIfPresent(self.model, forKey: .model)
        try container.encodeIfPresent(self.agent, forKey: .agent)
        try container.encodeIfPresent(self.workingDirectories, forKey: .workingDirectories)
        try container.encodeIfPresent(self.config, forKey: .config)
        try container.encodeIfPresent(self.customizations, forKey: .customizations)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct AutomationDefinition: Codable, Sendable, Equatable {
    /// Human-readable automation name.
    public var title: String
    /// Message each run sends (see {@link AutomationDefinition.target}). Its
    /// {@link Message.origin} kind MUST be {@link MessageKind.Automation}.
    public var message: Message
    /// Template for the sessions runs create. Its model and agent also apply to
    /// a run's turn in a continued session.
    public var session: AutomationSessionTemplate
    /// Whether automatic triggers may create runs. Manual runs remain available
    /// whenever {@link AutomationOperation.Run} is advertised.
    public var enabled: Bool
    /// Automatic triggers. An empty list means manual-only.
    public var triggers: [AutomationTrigger]
    /// Self-disable rules combined with logical OR: the host sets
    /// {@link AutomationDefinition.enabled} to `false` when any condition is met.
    /// Absent or empty means no automatic disable conditions. Each
    /// {@link AutomationDisableConditionKind} may appear at most once; hosts MUST
    /// reject create or update requests containing duplicate kinds.
    ///
    /// Only automatic (scheduled) runs are governed; manual runs via
    /// {@link RunAutomationParams | runAutomation} are never blocked. For a
    /// {@link AutomationAfterRunsCondition}, usage is tracked by the host-owned
    /// {@link AutomationEntry.runCount}. Adding that kind when absent or
    /// a disabled→enabled transition starts a fresh allowance. Clearing the
    /// conditions does not re-enable a disabled automation. See the
    /// {@link /guide/automations | Automations Guide}.
    public var disableConditions: [AutomationDisableCondition]?
    /// Opaque implementation-defined metadata. Clients MUST preserve unknown
    /// entries when updating the definition.
    public var meta: [String: AnyCodable]?
    /// Where each run sends {@link AutomationDefinition.message}. Absence means
    /// {@link AutomationTargetKind.NewSession}.
    public var target: AutomationTarget?

    enum CodingKeys: String, CodingKey {
        case title
        case message
        case session
        case enabled
        case triggers
        case disableConditions
        case meta = "_meta"
        case target
    }

    public init(
        title: String,
        message: Message,
        session: AutomationSessionTemplate,
        enabled: Bool,
        triggers: [AutomationTrigger],
        disableConditions: [AutomationDisableCondition]? = nil,
        meta: [String: AnyCodable]? = nil,
        target: AutomationTarget? = nil
    ) {
        self.title = title
        self.message = message
        self.session = session
        self.enabled = enabled
        self.triggers = triggers
        self.disableConditions = disableConditions
        self.meta = meta
        self.target = target
    }
}

public struct AutomationDefinitionPatch: Codable, Sendable, Equatable {
    /// Replacement {@link AutomationDefinition.title}.
    public var title: String?
    /// Replacement {@link AutomationDefinition.message}.
    public var message: Message?
    /// Replacement {@link AutomationDefinition.session}. The host revalidates
    /// affected event triggers when their discovery context changes, and
    /// captures {@link AutomationSessionTemplate.customizations} entries that
    /// are new or whose `uri` or `nonce` changed.
    public var session: AutomationSessionTemplate?
    /// Replacement {@link AutomationDefinition.enabled}.
    public var enabled: Bool?
    /// Complete replacement {@link AutomationDefinition.triggers}. The host
    /// validates event ids and normalizes event-trigger titles and descriptions.
    public var triggers: [AutomationTrigger]?
    /// Complete replacement {@link AutomationDefinition.disableConditions}.
    /// Omit to leave unchanged; supply an empty array to remove all conditions.
    /// Each kind may appear at most once; hosts MUST reject duplicate kinds.
    /// Clearing conditions does not change {@link AutomationDefinition.enabled}.
    public var disableConditions: [AutomationDisableCondition]?
    /// Complete replacement {@link AutomationDefinition._meta}.
    public var meta: [String: AnyCodable]?
    /// Replacement {@link AutomationDefinition.target}.
    public var target: AutomationTarget?

    enum CodingKeys: String, CodingKey {
        case title
        case message
        case session
        case enabled
        case triggers
        case disableConditions
        case meta = "_meta"
        case target
    }

    public init(
        title: String? = nil,
        message: Message? = nil,
        session: AutomationSessionTemplate? = nil,
        enabled: Bool? = nil,
        triggers: [AutomationTrigger]? = nil,
        disableConditions: [AutomationDisableCondition]? = nil,
        meta: [String: AnyCodable]? = nil,
        target: AutomationTarget? = nil
    ) {
        self.title = title
        self.message = message
        self.session = session
        self.enabled = enabled
        self.triggers = triggers
        self.disableConditions = disableConditions
        self.meta = meta
        self.target = target
    }
}

public struct AutomationAfterRunsCondition: Codable, Sendable, Equatable {
    public var kind: AutomationDisableConditionKind
    /// Positive-integer cap on scheduled runs.
    public var max: Int
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
        case max
    }

    public init(
        kind: AutomationDisableConditionKind,
        max: Int,
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.max = max
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(AutomationDisableConditionKind.self, forKey: .kind)
        self.max = try container.decode(Int.self, forKey: .max)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try container.encode(self.max, forKey: .max)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct AutomationAfterDateCondition: Codable, Sendable, Equatable {
    public var kind: AutomationDisableConditionKind
    /// ISO 8601 timestamp after which scheduling stops.
    public var date: String
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
        case date
    }

    public init(
        kind: AutomationDisableConditionKind,
        date: String,
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.date = date
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(AutomationDisableConditionKind.self, forKey: .kind)
        self.date = try container.decode(String.self, forKey: .date)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try container.encode(self.date, forKey: .date)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct AutomationNewSessionTarget: Codable, Sendable, Equatable {
    public var kind: AutomationTargetKind
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
    }

    public init(
        kind: AutomationTargetKind,
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(AutomationTargetKind.self, forKey: .kind)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct AutomationPreviousSessionTarget: Codable, Sendable, Equatable {
    public var kind: AutomationTargetKind
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
    }

    public init(
        kind: AutomationTargetKind,
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(AutomationTargetKind.self, forKey: .kind)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct AutomationChatTarget: Codable, Sendable, Equatable {
    public var kind: AutomationTargetKind
    /// Session that currently owns {@link AutomationChatTarget.chat}. The host
    /// maintains it: when the chat moves to another session, the host updates
    /// the definition and publishes it with
    /// {@link AutomationSetAction | `automation/set`}.
    public var session: String
    /// Chat that receives each run's message.
    public var chat: String
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
        case session
        case chat
    }

    public init(
        kind: AutomationTargetKind,
        session: String,
        chat: String,
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.session = session
        self.chat = chat
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(AutomationTargetKind.self, forKey: .kind)
        self.session = try container.decode(String.self, forKey: .session)
        self.chat = try container.decode(String.self, forKey: .chat)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try container.encode(self.session, forKey: .session)
        try container.encode(self.chat, forKey: .chat)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct AutomationEntry: Codable, Sendable, Equatable {
    /// Stable `ahp-automation:/<id>` resource identifier.
    public var resource: String
    /// Current durable definition.
    public var definition: AutomationDefinition
    /// Earliest schedule or one-time occurrence awaiting evaluation, as an ISO 8601 timestamp. It may be in the past while catch-up is pending.
    public var nextRunAt: String?
    /// Host-owned count of scheduled runs consumed against the current
    /// {@link AutomationAfterRunsCondition} allowance. Authoritative usage for the
    /// **current** allowance, not a lifetime total: the host resets it to `0` when
    /// a disabled→enabled transition starts a fresh allowance or a
    /// {@link AutomationAfterRunsCondition} is added when none was present. It is NOT
    /// reconstructed from {@link runs} (a bounded, prunable window). The host
    /// increments it atomically when it admits a scheduled run, including runs
    /// later cancelled or failed.
    ///
    /// Absent when {@link AutomationDefinition.disableConditions} contains no
    /// {@link AutomationAfterRunsCondition}.
    public var runCount: Int?
    /// Newest-first retained run summaries. This is a bounded window; use
    /// {@link FetchAutomationRunsParams | fetchAutomationRuns} when
    /// {@link AutomationEntry.runsNextCursor} is present.
    public var runs: [AutomationRunSummary]
    /// Opaque cursor passed as {@link FetchAutomationRunsParams.cursor} for the next older run-history page.
    public var runsNextCursor: String?
    /// Operations currently permitted for this automation.
    public var operations: [AutomationOperation]
    /// Host-owned copies of the plugins in
    /// {@link AutomationSessionTemplate.customizations}, one per template entry
    /// with the same `id`. Absent when the template has no customizations.
    ///
    /// Each copy's `uri` identifies the captured contents, which clients can
    /// browse with `resourceRead`. `children` and `load` report what the host
    /// found in that copy, independent of whether the originating client is
    /// connected. `clientId` is absent because the copy no longer depends on a
    /// client.
    ///
    /// Every session a run creates receives these plugins in
    /// {@link SessionState.customizations}, with the enablement from the
    /// matching template entry.
    public var customizations: [PluginCustomization]?
    /// Creation timestamp in ISO 8601 format.
    public var createdAt: String
    /// Last definition modification timestamp in ISO 8601 format.
    public var modifiedAt: String
    /// Opaque host-defined state metadata.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case resource
        case definition
        case nextRunAt
        case runCount
        case runs
        case runsNextCursor
        case operations
        case customizations
        case createdAt
        case modifiedAt
        case meta = "_meta"
    }

    public init(
        resource: String,
        definition: AutomationDefinition,
        nextRunAt: String? = nil,
        runCount: Int? = nil,
        runs: [AutomationRunSummary],
        runsNextCursor: String? = nil,
        operations: [AutomationOperation],
        customizations: [PluginCustomization]? = nil,
        createdAt: String,
        modifiedAt: String,
        meta: [String: AnyCodable]? = nil
    ) {
        self.resource = resource
        self.definition = definition
        self.nextRunAt = nextRunAt
        self.runCount = runCount
        self.runs = runs
        self.runsNextCursor = runsNextCursor
        self.operations = operations
        self.customizations = customizations
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.meta = meta
    }
}

public struct AutomationState: Codable, Sendable, Equatable {
    /// Full automation entries keyed by {@link AutomationEntry.resource}.
    public var entries: [AutomationEntry]
    /// Opaque host-defined catalogue metadata.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case entries
        case meta = "_meta"
    }

    public init(
        entries: [AutomationEntry],
        meta: [String: AnyCodable]? = nil
    ) {
        self.entries = entries
        self.meta = meta
    }
}

public struct AutomationManualRunOrigin: Codable, Sendable, Equatable {
    public var kind: AutomationRunOriginKind

    public init(
        kind: AutomationRunOriginKind
    ) {
        self.kind = kind
    }
}

public struct AutomationTriggeredRunOrigin: Codable, Sendable, Equatable {
    public var kind: AutomationRunOriginKind
    /// Matches the stable {@link AutomationScheduleTrigger.id},
    /// {@link AutomationEventTrigger.id}, or {@link AutomationOneTimeTrigger.id}
    /// in the definition.
    public var triggerId: String
    /// Intended schedule occurrence as an ISO 8601 timestamp. Present for
    /// schedule and one-time triggers and normally absent for event triggers.
    public var scheduledFor: String?
    /// `true` when this is a catch-up run created by
    /// {@link AutomationMisfirePolicy.RunOnce}.
    public var catchUp: Bool?
    /// Host-defined, non-secret event provenance suitable for display or audit.
    /// This is descriptive context, not an input that clients replay.
    public var event: [String: AnyCodable]?

    public init(
        kind: AutomationRunOriginKind,
        triggerId: String,
        scheduledFor: String? = nil,
        catchUp: Bool? = nil,
        event: [String: AnyCodable]? = nil
    ) {
        self.kind = kind
        self.triggerId = triggerId
        self.scheduledFor = scheduledFor
        self.catchUp = catchUp
        self.event = event
    }
}

public struct AutomationPendingRunLifecycle: Codable, Sendable, Equatable {
    public var status: AutomationRunStatus
    /// Run creation timestamp in ISO 8601 format.
    public var createdAt: String

    public init(
        status: AutomationRunStatus,
        createdAt: String
    ) {
        self.status = status
        self.createdAt = createdAt
    }
}

public struct AutomationRunningRunLifecycle: Codable, Sendable, Equatable {
    public var status: AutomationRunStatus
    /// Run creation timestamp in ISO 8601 format.
    public var createdAt: String
    /// First execution start timestamp in ISO 8601 format.
    public var startedAt: String

    public init(
        status: AutomationRunStatus,
        createdAt: String,
        startedAt: String
    ) {
        self.status = status
        self.createdAt = createdAt
        self.startedAt = startedAt
    }
}

public struct AutomationCompletedRunLifecycle: Codable, Sendable, Equatable {
    public var status: AutomationRunStatus
    /// Run creation timestamp in ISO 8601 format.
    public var createdAt: String
    /// First execution start timestamp in ISO 8601 format.
    public var startedAt: String
    /// Completion timestamp in ISO 8601 format.
    public var completedAt: String
    /// Optional aggregate model usage of the run's work in its linked sessions.
    public var usage: UsageInfo?

    public init(
        status: AutomationRunStatus,
        createdAt: String,
        startedAt: String,
        completedAt: String,
        usage: UsageInfo? = nil
    ) {
        self.status = status
        self.createdAt = createdAt
        self.startedAt = startedAt
        self.completedAt = completedAt
        self.usage = usage
    }
}

public struct AutomationFailedRunLifecycle: Codable, Sendable, Equatable {
    public var status: AutomationRunStatus
    /// Run creation timestamp in ISO 8601 format.
    public var createdAt: String
    /// First execution start timestamp in ISO 8601 format, when execution began.
    public var startedAt: String?
    /// Failure timestamp in ISO 8601 format.
    public var completedAt: String
    /// Stable machine-readable and human-readable failure information.
    public var error: ErrorInfo

    public init(
        status: AutomationRunStatus,
        createdAt: String,
        startedAt: String? = nil,
        completedAt: String,
        error: ErrorInfo
    ) {
        self.status = status
        self.createdAt = createdAt
        self.startedAt = startedAt
        self.completedAt = completedAt
        self.error = error
    }
}

public struct AutomationCancelledRunLifecycle: Codable, Sendable, Equatable {
    public var status: AutomationRunStatus
    /// Run creation timestamp in ISO 8601 format.
    public var createdAt: String
    /// First execution start timestamp in ISO 8601 format, when execution began.
    public var startedAt: String?
    /// Cancellation completion timestamp in ISO 8601 format.
    public var completedAt: String

    public init(
        status: AutomationRunStatus,
        createdAt: String,
        startedAt: String? = nil,
        completedAt: String
    ) {
        self.status = status
        self.createdAt = createdAt
        self.startedAt = startedAt
        self.completedAt = completedAt
    }
}

public struct AutomationRunSummary: Codable, Sendable, Equatable {
    /// Subscribable `ahp-automation-run:` URI matching {@link AutomationRunState.resource}.
    public var resource: String
    /// Owning `ahp-automation:` URI matching {@link AutomationRunState.automation}.
    public var automation: String
    /// Immutable provenance matching {@link AutomationRunState.origin}.
    public var origin: AutomationRunOrigin
    /// Current or terminal lifecycle snapshot matching {@link AutomationRunState.lifecycle}.
    public var lifecycle: AutomationRunLifecycle
    /// Session matching {@link AutomationRunState.primarySession}, when selected.
    public var primarySession: String?
    /// Number of entries in {@link AutomationRunState.sessions}.
    public var sessionCount: Int
    /// Opaque host-defined summary metadata.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case resource
        case automation
        case origin
        case lifecycle
        case primarySession
        case sessionCount
        case meta = "_meta"
    }

    public init(
        resource: String,
        automation: String,
        origin: AutomationRunOrigin,
        lifecycle: AutomationRunLifecycle,
        primarySession: String? = nil,
        sessionCount: Int,
        meta: [String: AnyCodable]? = nil
    ) {
        self.resource = resource
        self.automation = automation
        self.origin = origin
        self.lifecycle = lifecycle
        self.primarySession = primarySession
        self.sessionCount = sessionCount
        self.meta = meta
    }
}

public struct AutomationRunState: Codable, Sendable, Equatable {
    /// URI of this automation-run channel.
    public var resource: String
    /// Owning `ahp-automation:` URI matching {@link AutomationEntry.resource}.
    public var automation: String
    /// Immutable provenance describing how this run was created.
    public var origin: AutomationRunOrigin
    /// Current or terminal lifecycle.
    public var lifecycle: AutomationRunLifecycle
    /// Ordered, unique session URIs belonging to this run, each matching
    /// {@link SessionState.resource}. Entries may represent retries, parallel
    /// workers, delegated attempts, or a session continued from an earlier run.
    public var sessions: [String]
    /// Member of {@link AutomationRunState.sessions} that the host recommends opening first.
    public var primarySession: String?
    /// Opaque host-defined run metadata.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case resource
        case automation
        case origin
        case lifecycle
        case sessions
        case primarySession
        case meta = "_meta"
    }

    public init(
        resource: String,
        automation: String,
        origin: AutomationRunOrigin,
        lifecycle: AutomationRunLifecycle,
        sessions: [String],
        primarySession: String? = nil,
        meta: [String: AnyCodable]? = nil
    ) {
        self.resource = resource
        self.automation = automation
        self.origin = origin
        self.lifecycle = lifecycle
        self.sessions = sessions
        self.primarySession = primarySession
        self.meta = meta
    }
}

/// Present when the host supports `createSearch`.
///
/// Stability: 1.0 - Early development.
public struct SearchCapability: Codable, Sendable, Equatable {
    /// The target kinds the host can search. A client MUST NOT send a
    /// {@link SearchTarget} whose kind is not listed here.
    public var targets: [SearchTargetKind]

    public init(
        targets: [SearchTargetKind]
    ) {
        self.targets = targets
    }
}

/// What a search looks for and where.
///
/// The client sends a query in `createSearch` and replaces it with
/// {@link SearchQueryChangedAction | `search/queryChanged`}.
///
/// Stability: 1.0 - Early development.
public struct SearchQuery: Codable, Sendable, Equatable {
    /// The text to search for. Its meaning depends on the target: see
    /// {@link SearchTarget}. An empty `text` matches nothing; the host completes
    /// the search with no results.
    public var text: String
    /// Match case. Defaults to `false`.
    public var matchCase: Bool?
    /// Match only whole words. Defaults to `false`.
    public var wholeWord: Bool?
    /// Treat `text` as a regular expression. Defaults to `false`.
    public var isRegex: Bool?
    /// A hint that precise matching isn't expected, for example because the
    /// search powers a quick-find picker. The host MAY then match loosely, rank
    /// results by how well they match, and ignore {@link isRegex} and
    /// {@link wholeWord}. Defaults to `false`.
    public var fuzzy: Bool?
    /// Where to search. MUST contain at least one target.
    public var targets: [SearchTarget]
    /// The maximum number of results. The host MAY apply a lower limit, and
    /// completes the search with {@link SearchCompletionReason.LimitReached}
    /// when it reaches the limit that applies.
    public var maxResults: Int?
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case text
        case matchCase
        case wholeWord
        case isRegex
        case fuzzy
        case targets
        case maxResults
    }

    public init(
        text: String,
        matchCase: Bool? = nil,
        wholeWord: Bool? = nil,
        isRegex: Bool? = nil,
        fuzzy: Bool? = nil,
        targets: [SearchTarget],
        maxResults: Int? = nil,
        extra: [String: AnyCodable] = [:]
    ) {
        self.text = text
        self.matchCase = matchCase
        self.wholeWord = wholeWord
        self.isRegex = isRegex
        self.fuzzy = fuzzy
        self.targets = targets
        self.maxResults = maxResults
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.text = try container.decode(String.self, forKey: .text)
        self.matchCase = try container.decodeIfPresent(Bool.self, forKey: .matchCase)
        self.wholeWord = try container.decodeIfPresent(Bool.self, forKey: .wholeWord)
        self.isRegex = try container.decodeIfPresent(Bool.self, forKey: .isRegex)
        self.fuzzy = try container.decodeIfPresent(Bool.self, forKey: .fuzzy)
        self.targets = try container.decode([SearchTarget].self, forKey: .targets)
        self.maxResults = try container.decodeIfPresent(Int.self, forKey: .maxResults)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.text, forKey: .text)
        try container.encodeIfPresent(self.matchCase, forKey: .matchCase)
        try container.encodeIfPresent(self.wholeWord, forKey: .wholeWord)
        try container.encodeIfPresent(self.isRegex, forKey: .isRegex)
        try container.encodeIfPresent(self.fuzzy, forKey: .fuzzy)
        try container.encode(self.targets, forKey: .targets)
        try container.encodeIfPresent(self.maxResults, forKey: .maxResults)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

/// Searches file paths under {@link FileSearchTargetBase.roots}.
///
/// The host decides how to match {@link SearchQuery.text} against file paths,
/// for example with fuzzy matching, and which query options apply. Results
/// are {@link FileNameSearchResult}s.
///
/// Stability: 1.0 - Early development.
public struct FileNamesSearchTarget: Codable, Sendable, Equatable {
    /// The folders to search. MUST contain at least one URI.
    public var roots: [String]
    /// Glob patterns relative to a root. When present, only matching files are searched.
    public var includes: [String]?
    /// Glob patterns relative to a root. Matching files are not searched.
    public var excludes: [String]?
    /// Also search files that the host's ignore rules, such as `.gitignore`
    /// files, would otherwise skip. Defaults to `false`. `excludes` still apply.
    public var includeIgnored: Bool?
    public var kind: SearchTargetKind
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case roots
        case includes
        case excludes
        case includeIgnored
        case kind
    }

    public init(
        roots: [String],
        includes: [String]? = nil,
        excludes: [String]? = nil,
        includeIgnored: Bool? = nil,
        kind: SearchTargetKind,
        extra: [String: AnyCodable] = [:]
    ) {
        self.roots = roots
        self.includes = includes
        self.excludes = excludes
        self.includeIgnored = includeIgnored
        self.kind = kind
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.roots = try container.decode([String].self, forKey: .roots)
        self.includes = try container.decodeIfPresent([String].self, forKey: .includes)
        self.excludes = try container.decodeIfPresent([String].self, forKey: .excludes)
        self.includeIgnored = try container.decodeIfPresent(Bool.self, forKey: .includeIgnored)
        self.kind = try container.decode(SearchTargetKind.self, forKey: .kind)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.roots, forKey: .roots)
        try container.encodeIfPresent(self.includes, forKey: .includes)
        try container.encodeIfPresent(self.excludes, forKey: .excludes)
        try container.encodeIfPresent(self.includeIgnored, forKey: .includeIgnored)
        try container.encode(self.kind, forKey: .kind)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

/// Searches the text content of files under {@link FileSearchTargetBase.roots}.
/// Results are {@link FileTextSearchResult}s.
///
/// Stability: 1.0 - Early development.
public struct FileTextSearchTarget: Codable, Sendable, Equatable {
    /// The folders to search. MUST contain at least one URI.
    public var roots: [String]
    /// Glob patterns relative to a root. When present, only matching files are searched.
    public var includes: [String]?
    /// Glob patterns relative to a root. Matching files are not searched.
    public var excludes: [String]?
    /// Also search files that the host's ignore rules, such as `.gitignore`
    /// files, would otherwise skip. Defaults to `false`. `excludes` still apply.
    public var includeIgnored: Bool?
    public var kind: SearchTargetKind
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case roots
        case includes
        case excludes
        case includeIgnored
        case kind
    }

    public init(
        roots: [String],
        includes: [String]? = nil,
        excludes: [String]? = nil,
        includeIgnored: Bool? = nil,
        kind: SearchTargetKind,
        extra: [String: AnyCodable] = [:]
    ) {
        self.roots = roots
        self.includes = includes
        self.excludes = excludes
        self.includeIgnored = includeIgnored
        self.kind = kind
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.roots = try container.decode([String].self, forKey: .roots)
        self.includes = try container.decodeIfPresent([String].self, forKey: .includes)
        self.excludes = try container.decodeIfPresent([String].self, forKey: .excludes)
        self.includeIgnored = try container.decodeIfPresent(Bool.self, forKey: .includeIgnored)
        self.kind = try container.decode(SearchTargetKind.self, forKey: .kind)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.roots, forKey: .roots)
        try container.encodeIfPresent(self.includes, forKey: .includes)
        try container.encodeIfPresent(self.excludes, forKey: .excludes)
        try container.encodeIfPresent(self.includeIgnored, forKey: .includeIgnored)
        try container.encode(self.kind, forKey: .kind)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

/// Searches the host's sessions, the same sessions that `listSessions`
/// returns. The host decides which session content it matches, for example
/// titles or requests. Results are {@link SessionSearchResult}s.
///
/// Stability: 1.0 - Early development.
public struct SessionsSearchTarget: Codable, Sendable, Equatable {
    public var kind: SearchTargetKind
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
    }

    public init(
        kind: SearchTargetKind,
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(SearchTargetKind.self, forKey: .kind)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

/// Searches the visible text of chat requests and responses, including the
/// responses of deferred turns. Results are
/// {@link ChatMessageSearchResult}s.
///
/// Stability: 1.0 - Early development.
public struct ChatMessagesSearchTarget: Codable, Sendable, Equatable {
    public var kind: SearchTargetKind
    /// The chats to search. MUST contain at least one chat URI.
    public var chats: [String]
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kind
        case chats
    }

    public init(
        kind: SearchTargetKind,
        chats: [String],
        extra: [String: AnyCodable] = [:]
    ) {
        self.kind = kind
        self.chats = chats
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try container.decode(SearchTargetKind.self, forKey: .kind)
        self.chats = try container.decode([String].self, forKey: .chats)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.kind, forKey: .kind)
        try container.encode(self.chats, forKey: .chats)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

/// A matched span within {@link SearchMatch.text}: the half-open interval
/// `[rangeStart, rangeEnd)` of character offsets, measured in UTF-16 code
/// units, as in {@link CompletionItem.rangeStart}.
///
/// Stability: 1.0 - Early development.
public struct SearchHighlight: Codable, Sendable, Equatable {
    /// The start of the span.
    public var rangeStart: Int
    /// The end of the span, exclusive. MUST be greater than {@link rangeStart}
    /// and at most the length of {@link SearchMatch.text}.
    public var rangeEnd: Int

    public init(
        rangeStart: Int,
        rangeEnd: Int
    ) {
        self.rangeStart = rangeStart
        self.rangeEnd = rangeEnd
    }
}

/// The matched text of a result, with the matched spans highlighted. The host
/// chooses how much text around the match to include.
///
/// Stability: 1.0 - Early development.
public struct SearchMatch: Codable, Sendable, Equatable {
    /// The text to display.
    public var text: String
    /// The matched spans, in order. Spans MUST NOT overlap.
    public var highlights: [SearchHighlight]

    public init(
        text: String,
        highlights: [SearchHighlight]
    ) {
        self.text = text
        self.highlights = highlights
    }
}

/// A file whose path matches. {@link SearchResultBase.resource} is the file;
/// the match text is its path, usually relative to the root that contains it.
///
/// Stability: 1.0 - Early development.
public struct FileNameSearchResult: Codable, Sendable, Equatable {
    /// The resource that contains the match.
    public var resource: String
    /// The text to display, with the matched spans highlighted.
    public var match: SearchMatch
    /// How well the result matches; higher is better. Scores have no fixed
    /// range, and are comparable across all results of one search. Clients
    /// SHOULD show results in descending score order. A host that does not rank
    /// results omits the score.
    public var score: Double?
    public var kind: SearchResultKind

    public init(
        resource: String,
        match: SearchMatch,
        score: Double? = nil,
        kind: SearchResultKind
    ) {
        self.resource = resource
        self.match = match
        self.score = score
        self.kind = kind
    }
}

/// A match in the text of a file. {@link SearchResultBase.resource} is the
/// file; the match text is the text around the match, usually its line.
///
/// Stability: 1.0 - Early development.
public struct FileTextSearchResult: Codable, Sendable, Equatable {
    /// The resource that contains the match.
    public var resource: String
    /// The text to display, with the matched spans highlighted.
    public var match: SearchMatch
    /// How well the result matches; higher is better. Scores have no fixed
    /// range, and are comparable across all results of one search. Clients
    /// SHOULD show results in descending score order. A host that does not rank
    /// results omits the score.
    public var score: Double?
    public var kind: SearchResultKind
    /// The location of the match in the file.
    public var range: TextRange

    public init(
        resource: String,
        match: SearchMatch,
        score: Double? = nil,
        kind: SearchResultKind,
        range: TextRange
    ) {
        self.resource = resource
        self.match = match
        self.score = score
        self.kind = kind
        self.range = range
    }
}

/// A session whose content matches. {@link SearchResultBase.resource} is the
/// session URI.
///
/// Stability: 1.0 - Early development.
public struct SessionSearchResult: Codable, Sendable, Equatable {
    /// The resource that contains the match.
    public var resource: String
    /// The text to display, with the matched spans highlighted.
    public var match: SearchMatch
    /// How well the result matches; higher is better. Scores have no fixed
    /// range, and are comparable across all results of one search. Clients
    /// SHOULD show results in descending score order. A host that does not rank
    /// results omits the score.
    public var score: Double?
    public var kind: SearchResultKind
    /// The session's title.
    public var title: String

    public init(
        resource: String,
        match: SearchMatch,
        score: Double? = nil,
        kind: SearchResultKind,
        title: String
    ) {
        self.resource = resource
        self.match = match
        self.score = score
        self.kind = kind
        self.title = title
    }
}

/// A match in a chat request or response. {@link SearchResultBase.resource}
/// is the chat URI.
///
/// Stability: 1.0 - Early development.
public struct ChatMessageSearchResult: Codable, Sendable, Equatable {
    /// The resource that contains the match.
    public var resource: String
    /// The text to display, with the matched spans highlighted.
    public var match: SearchMatch
    /// How well the result matches; higher is better. Scores have no fixed
    /// range, and are comparable across all results of one search. Clients
    /// SHOULD show results in descending score order. A host that does not rank
    /// results omits the score.
    public var score: Double?
    public var kind: SearchResultKind
    /// The chat's title.
    public var title: String
    /// The ID of the turn that contains the match.
    public var turnId: String

    public init(
        resource: String,
        match: SearchMatch,
        score: Double? = nil,
        kind: SearchResultKind,
        title: String,
        turnId: String
    ) {
        self.resource = resource
        self.match = match
        self.score = score
        self.kind = kind
        self.title = title
        self.turnId = turnId
    }
}

/// The query changed and the host has not replaced the results yet. Clients
/// MAY show the previous query's results differently, for example dimmed.
///
/// Stability: 1.0 - Early development.
public struct SearchPendingLifecycleState: Codable, Sendable, Equatable {
    public var status: SearchLifecycleStatus

    public init(
        status: SearchLifecycleStatus
    ) {
        self.status = status
    }
}

/// The host is searching and may add more results.
///
/// Stability: 1.0 - Early development.
public struct SearchRunningLifecycleState: Codable, Sendable, Equatable {
    public var status: SearchLifecycleStatus

    public init(
        status: SearchLifecycleStatus
    ) {
        self.status = status
    }
}

/// The host found every result for the query. A host that watches the
/// searched files, sessions, or chats MAY still change the results later.
///
/// Stability: 1.0 - Early development.
public struct SearchCompletedLifecycleState: Codable, Sendable, Equatable {
    public var status: SearchLifecycleStatus
    /// Why the search completed.
    public var reason: SearchCompletionReason

    public init(
        status: SearchLifecycleStatus,
        reason: SearchCompletionReason
    ) {
        self.status = status
        self.reason = reason
    }
}

/// The search failed. Results found before the failure remain in
/// {@link SearchState.results}.
///
/// Stability: 1.0 - Early development.
public struct SearchFailedLifecycleState: Codable, Sendable, Equatable {
    public var status: SearchLifecycleStatus
    /// Why the search failed, for example an invalid regular expression.
    public var error: ErrorInfo

    public init(
        status: SearchLifecycleStatus,
        error: ErrorInfo
    ) {
        self.status = status
        self.error = error
    }
}

/// Full state for one search, returned when a client subscribes to its
/// `ahp-search:` URI.
///
/// Stability: 1.0 - Early development.
public struct SearchState: Codable, Sendable, Equatable {
    /// The current query.
    public var query: SearchQuery
    /// Results in the order the host found them. Sort by
    /// {@link SearchResultBase.score} to rank them. While {@link lifecycle} is
    /// {@link SearchLifecycleStatus.Pending | pending}, these are results for the
    /// previous query.
    public var results: [SearchResult]
    /// Where the search is in its lifecycle.
    public var lifecycle: SearchLifecycleState

    public init(
        query: SearchQuery,
        results: [SearchResult],
        lifecycle: SearchLifecycleState
    ) {
        self.query = query
        self.results = results
        self.lifecycle = lifecycle
    }
}

/// Instructions for the model.
///
/// System messages come before every other message. A host whose model takes
/// one system prompt joins them in order.
///
/// Stability: 1.0 - Early development.
public struct ModelSystemMessage: Codable, Sendable, Equatable {
    public var role: ModelMessageRole
    /// The message's text. At least one part.
    public var parts: [ModelTextPart]

    public init(
        role: ModelMessageRole,
        parts: [ModelTextPart]
    ) {
        self.role = role
        self.parts = parts
    }
}

/// Input from the caller: text, inline data, and the results of tool calls.
///
/// A user message that answers tool calls lists its
/// {@link ModelToolResultPart | `toolResult`} parts before any other parts.
///
/// Stability: 1.0 - Early development.
public struct ModelUserMessage: Codable, Sendable, Equatable {
    public var role: ModelMessageRole
    /// The message's parts. At least one part.
    public var parts: [ModelUserPart]

    public init(
        role: ModelMessageRole,
        parts: [ModelUserPart]
    ) {
        self.role = role
        self.parts = parts
    }
}

/// Output from a model, sent back as history.
///
/// A client builds one from a completed response's
/// {@link ModelResponseState.parts | parts}, or from its own API's history.
/// Every tool call part is answered by exactly one
/// {@link ModelToolResultPart | `toolResult`} with the same `toolCallId` in the
/// user message that immediately follows.
///
/// Stability: 1.0 - Early development.
public struct ModelAssistantMessage: Codable, Sendable, Equatable {
    public var role: ModelMessageRole
    /// The message's parts. At least one part.
    public var parts: [ModelAssistantPart]
    /// The {@link ModelResponseCompletedLifecycleState.continuation | continuation}
    /// of the response these parts came from, if any. Opaque to clients.
    public var continuation: String?

    public init(
        role: ModelMessageRole,
        parts: [ModelAssistantPart],
        continuation: String? = nil
    ) {
        self.role = role
        self.parts = parts
        self.continuation = continuation
    }
}

/// A tool call the model made. The caller runs the tool and sends its result
/// back in a {@link ModelToolResultPart} in a later call.
///
/// Stability: 1.0 - Early development.
public struct ModelToolCall: Codable, Sendable, Equatable {
    /// Identifier of the call, unique within a model call.
    public var toolCallId: String
    /// The name of a tool in the call's `tools`.
    public var toolName: String
    /// The tool's arguments: a JSON object that matches the tool's `inputSchema`.
    public var input: [String: AnyCodable]

    public init(
        toolCallId: String,
        toolName: String,
        input: [String: AnyCodable]
    ) {
        self.toolCallId = toolCallId
        self.toolName = toolName
        self.input = input
    }
}

/// A tool call in a model response, with the same envelope as the chat
/// channel's {@link ToolCallResponsePart}. It carries a request for the caller
/// to run instead of a {@link ToolCallState}.
///
/// Stability: 1.0 - Early development.
public struct ModelToolCallResponsePart: Codable, Sendable, Equatable {
    public var kind: ResponsePartKind
    /// The tool call.
    public var toolCall: ModelToolCall

    public init(
        kind: ResponsePartKind,
        toolCall: ModelToolCall
    ) {
        self.kind = kind
        self.toolCall = toolCall
    }
}

/// Plain text in a user or system message.
///
/// Stability: 1.0 - Early development.
public struct ModelTextPart: Codable, Sendable, Equatable {
    public var kind: ModelInputPartKind
    /// The text.
    public var text: String

    public init(
        kind: ModelInputPartKind,
        text: String
    ) {
        self.kind = kind
        self.text = text
    }
}

/// Inline binary content, such as an image.
///
/// An image needs a model whose {@link SessionModelInfo.supportsVision} is
/// `true`. A host MAY reject a content type it can't pass to the model with
/// `InvalidParams`.
///
/// Stability: 1.0 - Early development.
public struct ModelDataPart: Codable, Sendable, Equatable {
    public var kind: ModelInputPartKind
    /// Base64-encoded data.
    public var data: String
    /// Content type, for example `image/png`.
    public var contentType: String

    public init(
        kind: ModelInputPartKind,
        data: String,
        contentType: String
    ) {
        self.kind = kind
        self.data = data
        self.contentType = contentType
    }
}

/// The result of a tool call, sent back by the caller.
///
/// It answers a call from the assistant message just before the user message
/// that carries it.
///
/// Stability: 1.0 - Early development.
public struct ModelToolResultPart: Codable, Sendable, Equatable {
    public var kind: ModelInputPartKind
    /// The {@link ModelToolCall.toolCallId | toolCallId} of the call this answers.
    public var toolCallId: String
    /// The tool's output.
    public var content: [ModelToolResultContent]
    /// The tool failed. Defaults to `false`.
    public var isError: Bool?

    public init(
        kind: ModelInputPartKind,
        toolCallId: String,
        content: [ModelToolResultContent],
        isError: Bool? = nil
    ) {
        self.kind = kind
        self.toolCallId = toolCallId
        self.content = content
        self.isError = isError
    }
}

/// The model call is queued or running, and the host may add parts.
///
/// Stability: 1.0 - Early development.
public struct ModelResponseRunningLifecycleState: Codable, Sendable, Equatable {
    public var status: ModelResponseLifecycleStatus

    public init(
        status: ModelResponseLifecycleStatus
    ) {
        self.status = status
    }
}

/// The model finished. The host dispatches nothing more on the channel.
///
/// Stability: 1.0 - Early development.
public struct ModelResponseCompletedLifecycleState: Codable, Sendable, Equatable {
    public var status: ModelResponseLifecycleStatus
    /// Why the model stopped.
    public var reason: ModelStopReason
    /// Token usage, when the host knows it.
    public var usage: UsageInfo?
    /// Opaque provider state for continuing the conversation. The client sends
    /// it back as {@link ModelAssistantMessage.continuation} on the assistant
    /// message it builds from {@link ModelResponseState.parts}.
    public var continuation: String?

    public init(
        status: ModelResponseLifecycleStatus,
        reason: ModelStopReason,
        usage: UsageInfo? = nil,
        continuation: String? = nil
    ) {
        self.status = status
        self.reason = reason
        self.usage = usage
        self.continuation = continuation
    }
}

/// The model call failed. Parts produced before the failure remain in
/// {@link ModelResponseState.parts}. The host dispatches nothing more on the
/// channel.
///
/// Stability: 1.0 - Early development.
public struct ModelResponseFailedLifecycleState: Codable, Sendable, Equatable {
    public var status: ModelResponseLifecycleStatus
    /// Why the call failed. Its `errorCode` is set when an AHP code applies, and
    /// its `errorType` is a well-known value such as `rateLimited` when one fits.
    public var error: ErrorInfo

    public init(
        status: ModelResponseLifecycleStatus,
        error: ErrorInfo
    ) {
        self.status = status
        self.error = error
    }
}

/// Full state for one model response, returned when the creating client
/// subscribes to its `ahp-model-response:` URI.
///
/// A new response starts with no parts and a
/// {@link ModelResponseLifecycleStatus.Running | running} lifecycle.
///
/// Stability: 1.0 - Early development.
public struct ModelResponseState: Codable, Sendable, Equatable {
    /// The model's output so far, in order.
    public var parts: [ModelAssistantPart]
    /// Where the response is in its lifecycle.
    public var lifecycle: ModelResponseLifecycleState

    public init(
        parts: [ModelAssistantPart],
        lifecycle: ModelResponseLifecycleState
    ) {
        self.parts = parts
        self.lifecycle = lifecycle
    }
}

// MARK: - Customization Enablement Union

/// A single explicit customization enablement decision.
public enum CustomizationEnablement: Codable, Sendable, Equatable {
    case global(CustomizationEnablementGlobal)
    case workspace(CustomizationEnablementWorkspace)
    case session(CustomizationEnablementSession)

    private enum DiscriminantKey: String, CodingKey {
        case kind
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        switch try container.decode(String.self, forKey: .kind) {
        case "global":
            self = .global(try CustomizationEnablementGlobal(from: decoder))
        case "workspace":
            self = .workspace(try CustomizationEnablementWorkspace(from: decoder))
        case "session":
            self = .session(try CustomizationEnablementSession(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(forKey: .kind, in: container, debugDescription: "Unknown CustomizationEnablement kind")
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .global(let value): try value.encode(to: encoder)
        case .workspace(let value): try value.encode(to: encoder)
        case .session(let value): try value.encode(to: encoder)
        }
    }
}

public struct CustomizationEnablementGlobal: Codable, Sendable, Equatable {
    public var enabled: Bool
    public var kind: String = "global"
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case enabled
        case kind
    }

    public init(
        enabled: Bool,
        kind: String = "global",
        extra: [String: AnyCodable] = [:]
    ) {
        self.enabled = enabled
        self.kind = kind
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.enabled = try container.decode(Bool.self, forKey: .enabled)
        self.kind = try container.decode(String.self, forKey: .kind)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.enabled, forKey: .enabled)
        try container.encode(self.kind, forKey: .kind)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct CustomizationEnablementWorkspace: Codable, Sendable, Equatable {
    public var uri: URI
    public var enabled: Bool
    public var kind: String = "workspace"
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case uri
        case enabled
        case kind
    }

    public init(
        uri: URI,
        enabled: Bool,
        kind: String = "workspace",
        extra: [String: AnyCodable] = [:]
    ) {
        self.uri = uri
        self.enabled = enabled
        self.kind = kind
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.uri = try container.decode(URI.self, forKey: .uri)
        self.enabled = try container.decode(Bool.self, forKey: .enabled)
        self.kind = try container.decode(String.self, forKey: .kind)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.uri, forKey: .uri)
        try container.encode(self.enabled, forKey: .enabled)
        try container.encode(self.kind, forKey: .kind)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

public struct CustomizationEnablementSession: Codable, Sendable, Equatable {
    public var enabled: Bool
    public var kind: String = "session"
    /// Unrecognized wire members retained for full-object edits.
    public var extra: [String: AnyCodable]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case enabled
        case kind
    }

    public init(
        enabled: Bool,
        kind: String = "session",
        extra: [String: AnyCodable] = [:]
    ) {
        self.enabled = enabled
        self.kind = kind
        self.extra = extra
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.enabled = try container.decode(Bool.self, forKey: .enabled)
        self.kind = try container.decode(String.self, forKey: .kind)
        self.extra = try decodeUnknownMembers(from: decoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(self.enabled, forKey: .enabled)
        try container.encode(self.kind, forKey: .kind)
        try encodeUnknownMembers(extra, to: encoder, known: Set(CodingKeys.allCases.map(\.rawValue)))
    }
}

// MARK: - Tool Input

/// Raw tool input represented inline or by content reference.
public enum ToolInput: Codable, Sendable, Equatable {
    case inline(String)
    case contentRef(ContentRef)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let value = try? container.decode(String.self) {
            self = .inline(value)
        } else {
            self = .contentRef(try container.decode(ContentRef.self))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .inline(let value): try container.encode(value)
        case .contentRef(let value): try container.encode(value)
        }
    }
}

// MARK: - Discriminated Unions

public struct ChatOriginUser: Codable, Sendable, Equatable {
    public var kind: ChatOriginKind

    public init(kind: ChatOriginKind = .user) {
        self.kind = kind
    }
}

public struct ChatOriginFork: Codable, Sendable, Equatable {
    public var kind: ChatOriginKind
    public var chat: String
    public var turnId: String

    public init(kind: ChatOriginKind = .fork, chat: String, turnId: String) {
        self.kind = kind
        self.chat = chat
        self.turnId = turnId
    }
}

public struct ChatOriginTool: Codable, Sendable, Equatable {
    public var kind: ChatOriginKind
    public var chat: String
    public var toolCallId: String

    public init(kind: ChatOriginKind = .tool, chat: String, toolCallId: String) {
        self.kind = kind
        self.chat = chat
        self.toolCallId = toolCallId
    }
}

public struct ChatOriginSideChat: Codable, Sendable, Equatable {
    public var kind: ChatOriginKind
    public var chat: String
    public var turnId: String
    public var selection: SideChatSelection?

    public init(kind: ChatOriginKind = .sideChat, chat: String, turnId: String, selection: SideChatSelection? = nil) {
        self.kind = kind
        self.chat = chat
        self.turnId = turnId
        self.selection = selection
    }
}

public enum ChatOrigin: Codable, Sendable, Equatable {
    case user(ChatOriginUser)
    case fork(ChatOriginFork)
    case sideChat(ChatOriginSideChat)
    case tool(ChatOriginTool)

    private enum DiscriminatorCodingKeys: String, CodingKey { case kind }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminatorCodingKeys.self)
        let discriminant = try container.decode(String.self, forKey: .kind)
        switch discriminant {
        case "user": self = .user(try ChatOriginUser(from: decoder))
        case "fork": self = .fork(try ChatOriginFork(from: decoder))
        case "sideChat": self = .sideChat(try ChatOriginSideChat(from: decoder))
        case "tool": self = .tool(try ChatOriginTool(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(forKey: .kind, in: container, debugDescription: "Unknown ChatOrigin kind: \(discriminant)")
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .user(let value): try value.encode(to: encoder)
        case .fork(let value): try value.encode(to: encoder)
        case .sideChat(let value): try value.encode(to: encoder)
        case .tool(let value): try value.encode(to: encoder)
        }
    }
}

public struct MaterializedTurn: Codable, Sendable, Equatable {
    /// Turn identifier
    public var id: String
    /// ISO 8601 timestamp when this turn started.
    public var startedAt: String?
    /// Turn duration in milliseconds.
    public var duration: Int?
    /// The message that initiated the turn
    public var message: Message
    /// All response content in stream order: text, tool calls, reasoning, and content refs.
    ///
    /// Consumers should derive display text by concatenating markdown parts,
    /// and find tool calls by filtering for `ToolCall` parts.
    public var responseParts: [ResponsePart]
    /// Token usage info
    public var usage: UsageInfo?
    /// How the turn ended
    public var state: TurnState

    public init(
        id: String,
        startedAt: String? = nil,
        duration: Int? = nil,
        message: Message,
        responseParts: [ResponsePart],
        usage: UsageInfo? = nil,
        state: TurnState
    ) {
        self.id = id
        self.startedAt = startedAt
        self.duration = duration
        self.message = message
        self.responseParts = responseParts
        self.usage = usage
        self.state = state
    }
}

/// A completed turn whose response the host has not sent yet.
///
/// The turn keeps its position in {@link ChatState.turns}, so clients can show
/// the initiating message and outcome without downloading the response.
/// Request the response with {@link FetchDeferredTurnsParams | `fetchDeferredTurns`};
/// the host replaces the entry in place with a {@link MaterializedTurn} via
/// {@link ChatTurnsMaterializedAction | `chat/turnsMaterialized`}.
///
/// Hosts MUST NOT send a `DeferredTurn` to a client that did not declare
/// {@link ClientCapabilities.deferredTurns | `deferredTurns`}, in a snapshot,
/// action, or command result. Those clients receive the corresponding
/// {@link MaterializedTurn}.
///
/// Stability: 1.0 - Early development.
public struct DeferredTurn: Codable, Sendable, Equatable {
    /// Turn identifier
    public var id: String
    /// ISO 8601 timestamp when this turn started.
    public var startedAt: String?
    /// Turn duration in milliseconds.
    public var duration: Int?
    /// The message that initiated the turn
    public var message: Message
    /// Token usage info
    public var usage: UsageInfo?
    /// How the turn ended
    public var state: TurnState
    /// Discriminant: always `true` for a turn without `responseParts`.
    public var isDeferred: Bool { true }

    private enum CodingKeys: String, CodingKey {
        case isDeferred
        case id
        case startedAt
        case duration
        case message
        case usage
        case state
    }

    public init(
        id: String,
        startedAt: String? = nil,
        duration: Int? = nil,
        message: Message,
        usage: UsageInfo? = nil,
        state: TurnState
    ) {
        self.id = id
        self.startedAt = startedAt
        self.duration = duration
        self.message = message
        self.usage = usage
        self.state = state
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        guard try container.decode(Bool.self, forKey: .isDeferred) else {
            throw DecodingError.dataCorruptedError(forKey: .isDeferred, in: container, debugDescription: "Expected DeferredTurn isDeferred true")
        }
        self.id = try container.decode(String.self, forKey: .id)
        self.startedAt = try container.decodeIfPresent(String.self, forKey: .startedAt)
        self.duration = try container.decodeIfPresent(Int.self, forKey: .duration)
        self.message = try container.decode(Message.self, forKey: .message)
        self.usage = try container.decodeIfPresent(UsageInfo.self, forKey: .usage)
        self.state = try container.decode(TurnState.self, forKey: .state)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(true, forKey: .isDeferred)
        try container.encode(id, forKey: .id)
        try container.encodeIfPresent(startedAt, forKey: .startedAt)
        try container.encodeIfPresent(duration, forKey: .duration)
        try container.encode(message, forKey: .message)
        try container.encodeIfPresent(usage, forKey: .usage)
        try container.encode(state, forKey: .state)
    }
}

/// A completed request/response cycle: either a ``MaterializedTurn`` with
/// its full response or a ``DeferredTurn``, discriminated by `isDeferred`.
public enum Turn: Codable, Sendable, Equatable {
    /// A turn with its full response (`isDeferred` absent or `false`).
    case materialized(MaterializedTurn)
    /// A turn whose response has not been sent yet (`isDeferred: true`).
    case deferred(DeferredTurn)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "isDeferred"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        if (try? container.decodeIfPresent(Bool.self, forKey: .discriminant)) == true {
            self = .deferred(try DeferredTurn(from: decoder))
        } else {
            self = .materialized(try MaterializedTurn(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .materialized(let value): try value.encode(to: encoder)
        case .deferred(let value): try value.encode(to: encoder)
        }
    }

    /// `true` when this entry is a ``DeferredTurn``.
    public var isDeferred: Bool {
        if case .deferred = self { return true }
        return false
    }

    /// Turn identifier
    public var id: String {
        switch self {
        case .materialized(let value): return value.id
        case .deferred(let value): return value.id
        }
    }

    /// ISO 8601 timestamp when this turn started.
    public var startedAt: String? {
        switch self {
        case .materialized(let value): return value.startedAt
        case .deferred(let value): return value.startedAt
        }
    }

    /// Turn duration in milliseconds.
    public var duration: Int? {
        switch self {
        case .materialized(let value): return value.duration
        case .deferred(let value): return value.duration
        }
    }

    /// The message that initiated the turn
    public var message: Message {
        switch self {
        case .materialized(let value): return value.message
        case .deferred(let value): return value.message
        }
    }

    /// Token usage info
    public var usage: UsageInfo? {
        switch self {
        case .materialized(let value): return value.usage
        case .deferred(let value): return value.usage
        }
    }

    /// How the turn ended
    public var state: TurnState {
        switch self {
        case .materialized(let value): return value.state
        case .deferred(let value): return value.state
        }
    }
}

public enum ResponsePart: Codable, Sendable, Equatable {
    case markdown(MarkdownResponsePart)
    case contentRef(ResourceResponsePart)
    case toolCall(ToolCallResponsePart)
    case reasoning(ReasoningResponsePart)
    case systemNotification(SystemNotificationResponsePart)
    case inputRequest(InputRequestResponsePart)
    case error(ErrorResponsePart)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "markdown":
            self = .markdown(try MarkdownResponsePart(from: decoder))
        case "contentRef":
            self = .contentRef(try ResourceResponsePart(from: decoder))
        case "toolCall":
            self = .toolCall(try ToolCallResponsePart(from: decoder))
        case "reasoning":
            self = .reasoning(try ReasoningResponsePart(from: decoder))
        case "systemNotification":
            self = .systemNotification(try SystemNotificationResponsePart(from: decoder))
        case "inputRequest":
            self = .inputRequest(try InputRequestResponsePart(from: decoder))
        case "error":
            self = .error(try ErrorResponsePart(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .markdown(let value): try value.encode(to: encoder)
        case .contentRef(let value): try value.encode(to: encoder)
        case .toolCall(let value): try value.encode(to: encoder)
        case .reasoning(let value): try value.encode(to: encoder)
        case .systemNotification(let value): try value.encode(to: encoder)
        case .inputRequest(let value): try value.encode(to: encoder)
        case .error(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ToolCallState: Codable, Sendable, Equatable {
    case streaming(ToolCallStreamingState)
    case pendingConfirmation(ToolCallPendingConfirmationState)
    case running(ToolCallRunningState)
    case authRequired(ToolCallAuthRequiredState)
    case pendingResultConfirmation(ToolCallPendingResultConfirmationState)
    case completed(ToolCallCompletedState)
    case cancelled(ToolCallCancelledState)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "status"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "streaming":
            self = .streaming(try ToolCallStreamingState(from: decoder))
        case "pending-confirmation":
            self = .pendingConfirmation(try ToolCallPendingConfirmationState(from: decoder))
        case "running":
            self = .running(try ToolCallRunningState(from: decoder))
        case "auth-required":
            self = .authRequired(try ToolCallAuthRequiredState(from: decoder))
        case "pending-result-confirmation":
            self = .pendingResultConfirmation(try ToolCallPendingResultConfirmationState(from: decoder))
        case "completed":
            self = .completed(try ToolCallCompletedState(from: decoder))
        case "cancelled":
            self = .cancelled(try ToolCallCancelledState(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .streaming(let value): try value.encode(to: encoder)
        case .pendingConfirmation(let value): try value.encode(to: encoder)
        case .running(let value): try value.encode(to: encoder)
        case .authRequired(let value): try value.encode(to: encoder)
        case .pendingResultConfirmation(let value): try value.encode(to: encoder)
        case .completed(let value): try value.encode(to: encoder)
        case .cancelled(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ToolCallConfirmationState: Codable, Sendable, Equatable {
    case pendingConfirmation(ToolCallPendingConfirmationState)
    case pendingResultConfirmation(ToolCallPendingResultConfirmationState)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "status"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "pending-confirmation":
            self = .pendingConfirmation(try ToolCallPendingConfirmationState(from: decoder))
        case "pending-result-confirmation":
            self = .pendingResultConfirmation(try ToolCallPendingResultConfirmationState(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .pendingConfirmation(let value): try value.encode(to: encoder)
        case .pendingResultConfirmation(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum TerminalClaim: Codable, Sendable, Equatable {
    case client(TerminalClientClaim)
    case session(TerminalSessionClaim)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        let discriminant = try container.decode(String.self, forKey: .discriminant)
        switch discriminant {
        case "client":
            self = .client(try TerminalClientClaim(from: decoder))
        case "session":
            self = .session(try TerminalSessionClaim(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(forKey: .discriminant, in: container, debugDescription: "Unknown TerminalClaim discriminant: \(discriminant)")
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .client(let value): try value.encode(to: encoder)
        case .session(let value): try value.encode(to: encoder)
        }
    }
}

public enum TerminalContentPart: Codable, Sendable, Equatable {
    case unclassified(TerminalUnclassifiedPart)
    case command(TerminalCommandPart)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "type"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "unclassified":
            self = .unclassified(try TerminalUnclassifiedPart(from: decoder))
        case "command":
            self = .command(try TerminalCommandPart(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .unclassified(let value): try value.encode(to: encoder)
        case .command(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ChatInputQuestion: Codable, Sendable, Equatable {
    case text(ChatInputTextQuestion)
    case number(ChatInputNumberQuestion)
    case integer(ChatInputNumberQuestion)
    case boolean(ChatInputBooleanQuestion)
    case singleSelect(ChatInputSingleSelectQuestion)
    case multiSelect(ChatInputMultiSelectQuestion)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "text":
            self = .text(try ChatInputTextQuestion(from: decoder))
        case "number":
            self = .number(try ChatInputNumberQuestion(from: decoder))
        case "integer":
            self = .integer(try ChatInputNumberQuestion(from: decoder))
        case "boolean":
            self = .boolean(try ChatInputBooleanQuestion(from: decoder))
        case "single-select":
            self = .singleSelect(try ChatInputSingleSelectQuestion(from: decoder))
        case "multi-select":
            self = .multiSelect(try ChatInputMultiSelectQuestion(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .text(let value): try value.encode(to: encoder)
        case .number(let value): try value.encode(to: encoder)
        case .integer(let value): try value.encode(to: encoder)
        case .boolean(let value): try value.encode(to: encoder)
        case .singleSelect(let value): try value.encode(to: encoder)
        case .multiSelect(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ChatInputAnswerValue: Codable, Sendable, Equatable {
    case text(ChatInputTextAnswerValue)
    case number(ChatInputNumberAnswerValue)
    case boolean(ChatInputBooleanAnswerValue)
    case selected(ChatInputSelectedAnswerValue)
    case selectedMany(ChatInputSelectedManyAnswerValue)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "text":
            self = .text(try ChatInputTextAnswerValue(from: decoder))
        case "number":
            self = .number(try ChatInputNumberAnswerValue(from: decoder))
        case "boolean":
            self = .boolean(try ChatInputBooleanAnswerValue(from: decoder))
        case "selected":
            self = .selected(try ChatInputSelectedAnswerValue(from: decoder))
        case "selected-many":
            self = .selectedMany(try ChatInputSelectedManyAnswerValue(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .text(let value): try value.encode(to: encoder)
        case .number(let value): try value.encode(to: encoder)
        case .boolean(let value): try value.encode(to: encoder)
        case .selected(let value): try value.encode(to: encoder)
        case .selectedMany(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ChatInputAnswer: Codable, Sendable, Equatable {
    case draft(ChatInputAnswered)
    case submitted(ChatInputAnswered)
    case skipped(ChatInputSkipped)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "state"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        let discriminant = try container.decode(String.self, forKey: .discriminant)
        switch discriminant {
        case "draft":
            self = .draft(try ChatInputAnswered(from: decoder))
        case "submitted":
            self = .submitted(try ChatInputAnswered(from: decoder))
        case "skipped":
            self = .skipped(try ChatInputSkipped(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(forKey: .discriminant, in: container, debugDescription: "Unknown ChatInputAnswer discriminant: \(discriminant)")
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .draft(let value): try value.encode(to: encoder)
        case .submitted(let value): try value.encode(to: encoder)
        case .skipped(let value): try value.encode(to: encoder)
        }
    }
}

public enum MessageAttachment: Codable, Sendable, Equatable {
    case simple(SimpleMessageAttachment)
    case embeddedResource(MessageEmbeddedResourceAttachment)
    case resource(MessageResourceAttachment)
    case annotations(MessageAnnotationsAttachment)
    case chat(MessageChatAttachment)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "type"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "simple":
            self = .simple(try SimpleMessageAttachment(from: decoder))
        case "embeddedResource":
            self = .embeddedResource(try MessageEmbeddedResourceAttachment(from: decoder))
        case "resource":
            self = .resource(try MessageResourceAttachment(from: decoder))
        case "annotations":
            self = .annotations(try MessageAnnotationsAttachment(from: decoder))
        case "chat":
            self = .chat(try MessageChatAttachment(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .simple(let value): try value.encode(to: encoder)
        case .embeddedResource(let value): try value.encode(to: encoder)
        case .resource(let value): try value.encode(to: encoder)
        case .annotations(let value): try value.encode(to: encoder)
        case .chat(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum Customization: Codable, Sendable, Equatable {
    case plugin(PluginCustomization)
    case directory(DirectoryCustomization)
    case mcpServer(McpServerCustomization)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "type"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "plugin":
            self = .plugin(try PluginCustomization(from: decoder))
        case "directory":
            self = .directory(try DirectoryCustomization(from: decoder))
        case "mcpServer":
            self = .mcpServer(try McpServerCustomization(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .plugin(let value): try value.encode(to: encoder)
        case .directory(let value): try value.encode(to: encoder)
        case .mcpServer(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ChildCustomization: Codable, Sendable, Equatable {
    case agent(AgentCustomization)
    case skill(SkillCustomization)
    case prompt(PromptCustomization)
    case rule(RuleCustomization)
    case hook(HookCustomization)
    case mcpServer(McpServerCustomization)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "type"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "agent":
            self = .agent(try AgentCustomization(from: decoder))
        case "skill":
            self = .skill(try SkillCustomization(from: decoder))
        case "prompt":
            self = .prompt(try PromptCustomization(from: decoder))
        case "rule":
            self = .rule(try RuleCustomization(from: decoder))
        case "hook":
            self = .hook(try HookCustomization(from: decoder))
        case "mcpServer":
            self = .mcpServer(try McpServerCustomization(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .agent(let value): try value.encode(to: encoder)
        case .skill(let value): try value.encode(to: encoder)
        case .prompt(let value): try value.encode(to: encoder)
        case .rule(let value): try value.encode(to: encoder)
        case .hook(let value): try value.encode(to: encoder)
        case .mcpServer(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum CustomizationLoadState: Codable, Sendable, Equatable {
    case loading(CustomizationLoadingState)
    case loaded(CustomizationLoadedState)
    case degraded(CustomizationDegradedState)
    case error(CustomizationErrorState)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        let discriminant = try container.decode(String.self, forKey: .discriminant)
        switch discriminant {
        case "loading":
            self = .loading(try CustomizationLoadingState(from: decoder))
        case "loaded":
            self = .loaded(try CustomizationLoadedState(from: decoder))
        case "degraded":
            self = .degraded(try CustomizationDegradedState(from: decoder))
        case "error":
            self = .error(try CustomizationErrorState(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(forKey: .discriminant, in: container, debugDescription: "Unknown CustomizationLoadState discriminant: \(discriminant)")
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .loading(let value): try value.encode(to: encoder)
        case .loaded(let value): try value.encode(to: encoder)
        case .degraded(let value): try value.encode(to: encoder)
        case .error(let value): try value.encode(to: encoder)
        }
    }
}

public enum McpServerState: Codable, Sendable, Equatable {
    case starting(McpServerStartingState)
    case ready(McpServerReadyState)
    case authRequired(McpServerAuthRequiredState)
    case error(McpServerErrorState)
    case stopped(McpServerStoppedState)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "starting":
            self = .starting(try McpServerStartingState(from: decoder))
        case "ready":
            self = .ready(try McpServerReadyState(from: decoder))
        case "authRequired":
            self = .authRequired(try McpServerAuthRequiredState(from: decoder))
        case "error":
            self = .error(try McpServerErrorState(from: decoder))
        case "stopped":
            self = .stopped(try McpServerStoppedState(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .starting(let value): try value.encode(to: encoder)
        case .ready(let value): try value.encode(to: encoder)
        case .authRequired(let value): try value.encode(to: encoder)
        case .error(let value): try value.encode(to: encoder)
        case .stopped(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ModelSourceState: Codable, Sendable, Equatable {
    case starting(ModelSourceStartingState)
    case ready(ModelSourceReadyState)
    case authRequired(ModelSourceAuthRequiredState)
    case error(ModelSourceErrorState)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "starting":
            self = .starting(try ModelSourceStartingState(from: decoder))
        case "ready":
            self = .ready(try ModelSourceReadyState(from: decoder))
        case "authRequired":
            self = .authRequired(try ModelSourceAuthRequiredState(from: decoder))
        case "error":
            self = .error(try ModelSourceErrorState(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .starting(let value): try value.encode(to: encoder)
        case .ready(let value): try value.encode(to: encoder)
        case .authRequired(let value): try value.encode(to: encoder)
        case .error(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ToolCallContributor: Codable, Sendable, Equatable {
    case client(ToolCallClientContributor)
    case mcp(ToolCallMcpContributor)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "client":
            self = .client(try ToolCallClientContributor(from: decoder))
        case "mcp":
            self = .mcp(try ToolCallMcpContributor(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .client(let value): try value.encode(to: encoder)
        case .mcp(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ToolCallRiskAssessment: Codable, Sendable, Equatable {
    case loading(ToolCallRiskAssessmentLoadingState)
    case complete(ToolCallRiskAssessmentCompleteState)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "status"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "loading":
            self = .loading(try ToolCallRiskAssessmentLoadingState(from: decoder))
        case "complete":
            self = .complete(try ToolCallRiskAssessmentCompleteState(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .loading(let value): try value.encode(to: encoder)
        case .complete(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum TerminalLifecycleState: Codable, Sendable, Equatable {
    case running(TerminalRunningLifecycleState)
    case exited(TerminalExitedLifecycleState)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "status"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        let discriminant = try container.decode(String.self, forKey: .discriminant)
        switch discriminant {
        case "running":
            self = .running(try TerminalRunningLifecycleState(from: decoder))
        case "exited":
            self = .exited(try TerminalExitedLifecycleState(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(forKey: .discriminant, in: container, debugDescription: "Unknown TerminalLifecycleState discriminant: \(discriminant)")
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .running(let value): try value.encode(to: encoder)
        case .exited(let value): try value.encode(to: encoder)
        }
    }
}

public enum SessionInputRequest: Codable, Sendable, Equatable {
    case chatInput(SessionChatInputRequest)
    case toolConfirmation(SessionToolConfirmationRequest)
    case toolClientExecution(SessionToolClientExecutionRequest)
    case toolAuthentication(SessionToolAuthenticationRequest)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "chatInput":
            self = .chatInput(try SessionChatInputRequest(from: decoder))
        case "toolConfirmation":
            self = .toolConfirmation(try SessionToolConfirmationRequest(from: decoder))
        case "toolClientExecution":
            self = .toolClientExecution(try SessionToolClientExecutionRequest(from: decoder))
        case "toolAuthentication":
            self = .toolAuthentication(try SessionToolAuthenticationRequest(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .chatInput(let value): try value.encode(to: encoder)
        case .toolConfirmation(let value): try value.encode(to: encoder)
        case .toolClientExecution(let value): try value.encode(to: encoder)
        case .toolAuthentication(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}
public enum BackgroundWork: Codable, Sendable, Equatable {
    case shell(BackgroundShellWork)
    case subagent(BackgroundSubagentWork)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "shell":
            self = .shell(try BackgroundShellWork(from: decoder))
        case "subagent":
            self = .subagent(try BackgroundSubagentWork(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .shell(let value): try value.encode(to: encoder)
        case .subagent(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum SessionOrigin: Codable, Sendable, Equatable {
    case automation(AutomationSessionOrigin)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "automation":
            self = .automation(try AutomationSessionOrigin(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .automation(var value):
            value.kind = .automation
            try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum AutomationTrigger: Codable, Sendable, Equatable {
    case schedule(AutomationScheduleTrigger)
    case event(AutomationEventTrigger)
    case oneTime(AutomationOneTimeTrigger)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        let discriminant = try container.decode(String.self, forKey: .discriminant)
        switch discriminant {
        case "schedule":
            self = .schedule(try AutomationScheduleTrigger(from: decoder))
        case "event":
            self = .event(try AutomationEventTrigger(from: decoder))
        case "oneTime":
            self = .oneTime(try AutomationOneTimeTrigger(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(forKey: .discriminant, in: container, debugDescription: "Unknown AutomationTrigger discriminant: \(discriminant)")
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .schedule(var value):
            value.kind = .schedule
            try value.encode(to: encoder)
        case .event(var value):
            value.kind = .event
            try value.encode(to: encoder)
        case .oneTime(var value):
            value.kind = .oneTime
            try value.encode(to: encoder)
        }
    }
}

public enum AutomationDisableCondition: Codable, Sendable, Equatable {
    case afterRuns(AutomationAfterRunsCondition)
    case afterDate(AutomationAfterDateCondition)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        let discriminant = try container.decode(String.self, forKey: .discriminant)
        switch discriminant {
        case "afterRuns":
            self = .afterRuns(try AutomationAfterRunsCondition(from: decoder))
        case "afterDate":
            self = .afterDate(try AutomationAfterDateCondition(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(forKey: .discriminant, in: container, debugDescription: "Unknown AutomationDisableCondition discriminant: \(discriminant)")
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .afterRuns(var value):
            value.kind = .afterRuns
            try value.encode(to: encoder)
        case .afterDate(var value):
            value.kind = .afterDate
            try value.encode(to: encoder)
        }
    }
}

public enum AutomationTarget: Codable, Sendable, Equatable {
    case newSession(AutomationNewSessionTarget)
    case previousSession(AutomationPreviousSessionTarget)
    case chat(AutomationChatTarget)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "newSession":
            self = .newSession(try AutomationNewSessionTarget(from: decoder))
        case "previousSession":
            self = .previousSession(try AutomationPreviousSessionTarget(from: decoder))
        case "chat":
            self = .chat(try AutomationChatTarget(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .newSession(var value):
            value.kind = .newSession
            try value.encode(to: encoder)
        case .previousSession(var value):
            value.kind = .previousSession
            try value.encode(to: encoder)
        case .chat(var value):
            value.kind = .chat
            try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum AutomationRunOrigin: Codable, Sendable, Equatable {
    case manual(AutomationManualRunOrigin)
    case trigger(AutomationTriggeredRunOrigin)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        let discriminant = try container.decode(String.self, forKey: .discriminant)
        switch discriminant {
        case "manual":
            self = .manual(try AutomationManualRunOrigin(from: decoder))
        case "trigger":
            self = .trigger(try AutomationTriggeredRunOrigin(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(forKey: .discriminant, in: container, debugDescription: "Unknown AutomationRunOrigin discriminant: \(discriminant)")
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .manual(var value):
            value.kind = .manual
            try value.encode(to: encoder)
        case .trigger(var value):
            value.kind = .trigger
            try value.encode(to: encoder)
        }
    }
}

public enum AutomationRunLifecycle: Codable, Sendable, Equatable {
    case pending(AutomationPendingRunLifecycle)
    case running(AutomationRunningRunLifecycle)
    case completed(AutomationCompletedRunLifecycle)
    case failed(AutomationFailedRunLifecycle)
    case cancelled(AutomationCancelledRunLifecycle)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "status"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        let discriminant = try container.decode(String.self, forKey: .discriminant)
        switch discriminant {
        case "pending":
            self = .pending(try AutomationPendingRunLifecycle(from: decoder))
        case "running":
            self = .running(try AutomationRunningRunLifecycle(from: decoder))
        case "completed":
            self = .completed(try AutomationCompletedRunLifecycle(from: decoder))
        case "failed":
            self = .failed(try AutomationFailedRunLifecycle(from: decoder))
        case "cancelled":
            self = .cancelled(try AutomationCancelledRunLifecycle(from: decoder))
        default:
            throw DecodingError.dataCorruptedError(forKey: .discriminant, in: container, debugDescription: "Unknown AutomationRunLifecycle discriminant: \(discriminant)")
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .pending(var value):
            value.status = .pending
            try value.encode(to: encoder)
        case .running(var value):
            value.status = .running
            try value.encode(to: encoder)
        case .completed(var value):
            value.status = .completed
            try value.encode(to: encoder)
        case .failed(var value):
            value.status = .failed
            try value.encode(to: encoder)
        case .cancelled(var value):
            value.status = .cancelled
            try value.encode(to: encoder)
        }
    }
}

public enum SearchTarget: Codable, Sendable, Equatable {
    case fileNames(FileNamesSearchTarget)
    case fileText(FileTextSearchTarget)
    case sessions(SessionsSearchTarget)
    case chatMessages(ChatMessagesSearchTarget)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "fileNames":
            self = .fileNames(try FileNamesSearchTarget(from: decoder))
        case "fileText":
            self = .fileText(try FileTextSearchTarget(from: decoder))
        case "sessions":
            self = .sessions(try SessionsSearchTarget(from: decoder))
        case "chatMessages":
            self = .chatMessages(try ChatMessagesSearchTarget(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .fileNames(let value): try value.encode(to: encoder)
        case .fileText(let value): try value.encode(to: encoder)
        case .sessions(let value): try value.encode(to: encoder)
        case .chatMessages(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum SearchResult: Codable, Sendable, Equatable {
    case fileName(FileNameSearchResult)
    case fileText(FileTextSearchResult)
    case session(SessionSearchResult)
    case chatMessage(ChatMessageSearchResult)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "fileName":
            self = .fileName(try FileNameSearchResult(from: decoder))
        case "fileText":
            self = .fileText(try FileTextSearchResult(from: decoder))
        case "session":
            self = .session(try SessionSearchResult(from: decoder))
        case "chatMessage":
            self = .chatMessage(try ChatMessageSearchResult(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .fileName(let value): try value.encode(to: encoder)
        case .fileText(let value): try value.encode(to: encoder)
        case .session(let value): try value.encode(to: encoder)
        case .chatMessage(let value): try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum SearchLifecycleState: Codable, Sendable, Equatable {
    case pending(SearchPendingLifecycleState)
    case running(SearchRunningLifecycleState)
    case completed(SearchCompletedLifecycleState)
    case failed(SearchFailedLifecycleState)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "status"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "pending":
            self = .pending(try SearchPendingLifecycleState(from: decoder))
        case "running":
            self = .running(try SearchRunningLifecycleState(from: decoder))
        case "completed":
            self = .completed(try SearchCompletedLifecycleState(from: decoder))
        case "failed":
            self = .failed(try SearchFailedLifecycleState(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .pending(var value):
            value.status = .pending
            try value.encode(to: encoder)
        case .running(var value):
            value.status = .running
            try value.encode(to: encoder)
        case .completed(var value):
            value.status = .completed
            try value.encode(to: encoder)
        case .failed(var value):
            value.status = .failed
            try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ModelMessage: Codable, Sendable, Equatable {
    case system(ModelSystemMessage)
    case user(ModelUserMessage)
    case assistant(ModelAssistantMessage)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "role"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "system":
            self = .system(try ModelSystemMessage(from: decoder))
        case "user":
            self = .user(try ModelUserMessage(from: decoder))
        case "assistant":
            self = .assistant(try ModelAssistantMessage(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .system(var value):
            value.role = .system
            try value.encode(to: encoder)
        case .user(var value):
            value.role = .user
            try value.encode(to: encoder)
        case .assistant(var value):
            value.role = .assistant
            try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ModelAssistantPart: Codable, Sendable, Equatable {
    case markdown(MarkdownResponsePart)
    case reasoning(ReasoningResponsePart)
    case toolCall(ModelToolCallResponsePart)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "markdown":
            self = .markdown(try MarkdownResponsePart(from: decoder))
        case "reasoning":
            self = .reasoning(try ReasoningResponsePart(from: decoder))
        case "toolCall":
            self = .toolCall(try ModelToolCallResponsePart(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .markdown(var value):
            value.kind = .markdown
            try value.encode(to: encoder)
        case .reasoning(var value):
            value.kind = .reasoning
            try value.encode(to: encoder)
        case .toolCall(var value):
            value.kind = .toolCall
            try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ModelUserPart: Codable, Sendable, Equatable {
    case text(ModelTextPart)
    case data(ModelDataPart)
    case toolResult(ModelToolResultPart)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "kind"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "text":
            self = .text(try ModelTextPart(from: decoder))
        case "data":
            self = .data(try ModelDataPart(from: decoder))
        case "toolResult":
            self = .toolResult(try ModelToolResultPart(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .text(var value):
            value.kind = .text
            try value.encode(to: encoder)
        case .data(var value):
            value.kind = .data
            try value.encode(to: encoder)
        case .toolResult(var value):
            value.kind = .toolResult
            try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ModelToolResultContent: Codable, Sendable, Equatable {
    case text(ToolResultTextContent)
    case embeddedResource(ToolResultEmbeddedResourceContent)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "type"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "text":
            self = .text(try ToolResultTextContent(from: decoder))
        case "embeddedResource":
            self = .embeddedResource(try ToolResultEmbeddedResourceContent(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .text(var value):
            value.type = .text
            try value.encode(to: encoder)
        case .embeddedResource(var value):
            value.type = .embeddedResource
            try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ModelResponseLifecycleState: Codable, Sendable, Equatable {
    case running(ModelResponseRunningLifecycleState)
    case completed(ModelResponseCompletedLifecycleState)
    case failed(ModelResponseFailedLifecycleState)
    /// Unknown or future discriminant; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum DiscriminantKey: String, CodingKey {
        case discriminant = "status"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminantKey.self)
        guard let discriminant = try container.decodeIfPresent(String.self, forKey: .discriminant) else {
            self = .unknown(try AnyCodable(from: decoder))
            return
        }
        switch discriminant {
        case "running":
            self = .running(try ModelResponseRunningLifecycleState(from: decoder))
        case "completed":
            self = .completed(try ModelResponseCompletedLifecycleState(from: decoder))
        case "failed":
            self = .failed(try ModelResponseFailedLifecycleState(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .running(var value):
            value.status = .running
            try value.encode(to: encoder)
        case .completed(var value):
            value.status = .completed
            try value.encode(to: encoder)
        case .failed(var value):
            value.status = .failed
            try value.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}

public enum ToolResultContent: Codable, Sendable, Equatable {
    case text(ToolResultTextContent)
    case embeddedResource(ToolResultEmbeddedResourceContent)
    case resource(ToolResultResourceContent)
    case fileEdit(ToolResultFileEditContent)
    case terminal(ToolResultTerminalContent)
    case subagent(ToolResultSubagentContent)
    /// Unknown or future tool result content type; the raw payload is preserved
    /// and re-encoded verbatim for forward-compatibility.
    case unknown(AnyCodable)

    private enum Keys: String, CodingKey {
        case type
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: Keys.self)
        if let type = try container.decodeIfPresent(String.self, forKey: .type) {
            switch type {
            case "text":
                self = .text(try ToolResultTextContent(from: decoder))
            case "embeddedResource":
                self = .embeddedResource(try ToolResultEmbeddedResourceContent(from: decoder))
            case "resource":
                self = .resource(try ToolResultResourceContent(from: decoder))
            case "fileEdit":
                self = .fileEdit(try ToolResultFileEditContent(from: decoder))
            case "terminal":
                self = .terminal(try ToolResultTerminalContent(from: decoder))
            case "subagent":
                self = .subagent(try ToolResultSubagentContent(from: decoder))
            default:
                self = .unknown(try AnyCodable(from: decoder))
            }
        } else {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(codingPath: decoder.codingPath,
                    debugDescription: "ToolResultContent missing type")
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .text(let v): try v.encode(to: encoder)
        case .embeddedResource(let v): try v.encode(to: encoder)
        case .resource(let v): try v.encode(to: encoder)
        case .fileEdit(let v): try v.encode(to: encoder)
        case .terminal(let v): try v.encode(to: encoder)
        case .subagent(let v): try v.encode(to: encoder)
        case .unknown(let v): try v.encode(to: encoder)
        }
    }
}

/// The state payload of a snapshot, selected by its resource's URI scheme.
/// Standalone decoding preserves any JSON value as unknown; use Snapshot or
/// decode(resource:from:) for typed decoding, which propagates known-channel errors.
public enum SnapshotState: Codable, Sendable, Equatable {
    case empty(EmptyState)
    case root(RootState)
    case session(SessionState)
    case chat(ChatState)
    case canvas(CanvasState)
    case terminal(TerminalState)
    case changeset(ChangesetState)
    case resourceWatch(ResourceWatchState)
    case annotations(AnnotationsState)
    case automations(AutomationState)
    case automationRun(AutomationRunState)
    case search(SearchState)
    case modelResponse(ModelResponseState)
    /// A state that this version does not recognize, kept as raw JSON so it
    /// re-encodes unchanged.
    case unknown(AnyCodable)

    public init(from decoder: Decoder) throws {
        self = .unknown(try AnyCodable(from: decoder))
    }

    /// Decodes a known channel strictly, or preserves any JSON value for an unknown scheme.
    public static func decode(resource: String, from decoder: Decoder) throws -> SnapshotState {
        let scheme = resource.firstIndex(of: ":").map { resource[..<$0] } ?? ""
        switch scheme {
        case "ahp-root": return .root(try RootState(from: decoder))
        case "ahp-automations": return .automations(try AutomationState(from: decoder))
        case "ahp-session": return .session(try SessionState(from: decoder))
        case "ahp-chat": return .chat(try ChatState(from: decoder))
        case "ahp-canvas": return .canvas(try CanvasState(from: decoder))
        case "ahp-terminal": return .terminal(try TerminalState(from: decoder))
        case "ahp-changeset": return .changeset(try ChangesetState(from: decoder))
        case "ahp-resource-watch": return .resourceWatch(try ResourceWatchState(from: decoder))
        case "ahp-annotations": return .annotations(try AnnotationsState(from: decoder))
        case "ahp-automation-run": return .automationRun(try AutomationRunState(from: decoder))
        case "ahp-search": return .search(try SearchState(from: decoder))
        case "ahp-model-response": return .modelResponse(try ModelResponseState(from: decoder))
        case "ahp-tcp": return .empty(try EmptyState(from: decoder))
        case "ahp-otlp": return .empty(try EmptyState(from: decoder))
        default: return .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .empty(let state): try state.encode(to: encoder)
        case .root(let state): try state.encode(to: encoder)
        case .session(let state): try state.encode(to: encoder)
        case .chat(let state): try state.encode(to: encoder)
        case .canvas(let state): try state.encode(to: encoder)
        case .terminal(let state): try state.encode(to: encoder)
        case .changeset(let state): try state.encode(to: encoder)
        case .resourceWatch(let state): try state.encode(to: encoder)
        case .annotations(let state): try state.encode(to: encoder)
        case .automations(let state): try state.encode(to: encoder)
        case .automationRun(let state): try state.encode(to: encoder)
        case .search(let state): try state.encode(to: encoder)
        case .modelResponse(let state): try state.encode(to: encoder)
        case .unknown(let raw): try raw.encode(to: encoder)
        }
    }
}
