// Generated from types/*.ts — do not edit

import Foundation

// MARK: - ActionType

/// Discriminant values for all state actions.
public enum ActionType: Codable, Sendable, Equatable {
    case rootAgentsChanged
    case rootActiveSessionsChanged
    case sessionReady
    case sessionCreationFailed
    case sessionChatAdded
    case sessionChatRemoved
    case sessionChatUpdated
    case sessionChatsReordered
    case sessionDefaultChatChanged
    case chatTurnStarted
    case chatDelta
    case chatResponsePart
    case chatToolCallStart
    case chatToolCallDelta
    case chatToolCallReady
    case chatToolCallConfirmed
    case chatToolCallComplete
    case chatToolCallResultConfirmed
    case chatToolCallContentChanged
    case chatToolCallAuthRequired
    case chatToolCallAuthResolved
    case chatTurnComplete
    case chatTurnCancelled
    case chatError
    case chatTurnResume
    case chatActivityChanged
    case chatBackgroundWorkSet
    case chatBackgroundWorkRemoved
    case chatMovableChanged
    case chatChangesetsChanged
    case chatRepositoriesChanged
    case chatCanvasesChanged
    case canvasStateChanged
    case chatWorkingDirectorySet
    case chatWorkingDirectoryRemoved
    case sessionTitleChanged
    case chatUsage
    case chatReasoning
    case sessionServerToolsChanged
    case sessionActiveClientSet
    case sessionActiveClientRemoved
    case sessionWorkingDirectorySet
    case sessionWorkingDirectoryRemoved
    case sessionWorkingDirectoryReplaced
    case sessionInputNeededSet
    case sessionInputNeededRemoved
    case chatPendingMessageSet
    case chatPendingMessageRemoved
    case chatQueuedMessagesReordered
    case chatDraftChanged
    case chatIsReadChanged
    case chatIsArchivedChanged
    case chatConfigChanged
    case chatMoved
    case chatInputRequested
    case chatInputAnswerChanged
    case chatInputCompleted
    case sessionCustomizationsChanged
    case sessionCustomizationToggled
    case sessionCustomizationUpdated
    case sessionCustomizationRemoved
    case sessionMcpServerStateChanged
    case sessionMcpServerStartRequested
    case sessionMcpServerStopRequested
    case sessionMcpServerBackgroundRequested
    case chatTruncated
    case chatTurnsLoaded
    case chatTurnsMaterialized
    case sessionIsReadChanged
    case sessionIsArchivedChanged
    case sessionActivityChanged
    case sessionChangesetsChanged
    case sessionRepositoriesChanged
    case sessionConfigChanged
    case sessionMetaChanged
    case changesetStatusChanged
    case changesetFileSet
    case changesetFileRemoved
    case changesetFilesReviewChanged
    case changesetContentChanged
    case changesetOperationsChanged
    case changesetOperationStatusChanged
    case changesetCleared
    case annotationsSet
    case annotationsUpdated
    case annotationsRemoved
    case annotationsEntrySet
    case annotationsEntryRemoved
    case rootTerminalsChanged
    case rootConfigChanged
    case rootModelSourceRegisterRequested
    case rootModelSourceSet
    case rootModelSourceRemoved
    case terminalData
    case terminalInput
    case terminalResized
    case terminalClaimed
    case terminalTitleChanged
    case terminalCwdChanged
    case terminalExited
    case terminalCleared
    case terminalCommandDetectionAvailable
    case terminalCommandExecuted
    case terminalCommandFinished
    case resourceWatchChanged
    case searchQueryChanged
    case searchResultsChanged
    case searchLifecycleChanged
    case modelResponsePart
    case modelResponseDelta
    case modelResponseReasoning
    case modelResponseLifecycleChanged
    case automationCreateRequested
    case automationUpdateRequested
    case automationSet
    case automationRemoved
    case automationRunLifecycleChanged
    case automationRunSessionSet
    case automationRunSessionRemoved
    case automationRunPrimarySessionChanged
    case automationRunCancelRequested
    /// Unknown raw value from a newer protocol version, preserved verbatim.
    case unknown(String)

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw {
        case "root/agentsChanged": self = .rootAgentsChanged
        case "root/activeSessionsChanged": self = .rootActiveSessionsChanged
        case "session/ready": self = .sessionReady
        case "session/creationFailed": self = .sessionCreationFailed
        case "session/chatAdded": self = .sessionChatAdded
        case "session/chatRemoved": self = .sessionChatRemoved
        case "session/chatUpdated": self = .sessionChatUpdated
        case "session/chatsReordered": self = .sessionChatsReordered
        case "session/defaultChatChanged": self = .sessionDefaultChatChanged
        case "chat/turnStarted": self = .chatTurnStarted
        case "chat/delta": self = .chatDelta
        case "chat/responsePart": self = .chatResponsePart
        case "chat/toolCallStart": self = .chatToolCallStart
        case "chat/toolCallDelta": self = .chatToolCallDelta
        case "chat/toolCallReady": self = .chatToolCallReady
        case "chat/toolCallConfirmed": self = .chatToolCallConfirmed
        case "chat/toolCallComplete": self = .chatToolCallComplete
        case "chat/toolCallResultConfirmed": self = .chatToolCallResultConfirmed
        case "chat/toolCallContentChanged": self = .chatToolCallContentChanged
        case "chat/toolCallAuthRequired": self = .chatToolCallAuthRequired
        case "chat/toolCallAuthResolved": self = .chatToolCallAuthResolved
        case "chat/turnComplete": self = .chatTurnComplete
        case "chat/turnCancelled": self = .chatTurnCancelled
        case "chat/error": self = .chatError
        case "chat/turnResume": self = .chatTurnResume
        case "chat/activityChanged": self = .chatActivityChanged
        case "chat/backgroundWorkSet": self = .chatBackgroundWorkSet
        case "chat/backgroundWorkRemoved": self = .chatBackgroundWorkRemoved
        case "chat/movableChanged": self = .chatMovableChanged
        case "chat/changesetsChanged": self = .chatChangesetsChanged
        case "chat/repositoriesChanged": self = .chatRepositoriesChanged
        case "chat/canvasesChanged": self = .chatCanvasesChanged
        case "canvas/stateChanged": self = .canvasStateChanged
        case "chat/workingDirectorySet": self = .chatWorkingDirectorySet
        case "chat/workingDirectoryRemoved": self = .chatWorkingDirectoryRemoved
        case "session/titleChanged": self = .sessionTitleChanged
        case "chat/usage": self = .chatUsage
        case "chat/reasoning": self = .chatReasoning
        case "session/serverToolsChanged": self = .sessionServerToolsChanged
        case "session/activeClientSet": self = .sessionActiveClientSet
        case "session/activeClientRemoved": self = .sessionActiveClientRemoved
        case "session/workingDirectorySet": self = .sessionWorkingDirectorySet
        case "session/workingDirectoryRemoved": self = .sessionWorkingDirectoryRemoved
        case "session/workingDirectoryReplaced": self = .sessionWorkingDirectoryReplaced
        case "session/inputNeededSet": self = .sessionInputNeededSet
        case "session/inputNeededRemoved": self = .sessionInputNeededRemoved
        case "chat/pendingMessageSet": self = .chatPendingMessageSet
        case "chat/pendingMessageRemoved": self = .chatPendingMessageRemoved
        case "chat/queuedMessagesReordered": self = .chatQueuedMessagesReordered
        case "chat/draftChanged": self = .chatDraftChanged
        case "chat/isReadChanged": self = .chatIsReadChanged
        case "chat/isArchivedChanged": self = .chatIsArchivedChanged
        case "chat/configChanged": self = .chatConfigChanged
        case "chat/moved": self = .chatMoved
        case "chat/inputRequested": self = .chatInputRequested
        case "chat/inputAnswerChanged": self = .chatInputAnswerChanged
        case "chat/inputCompleted": self = .chatInputCompleted
        case "session/customizationsChanged": self = .sessionCustomizationsChanged
        case "session/customizationToggled": self = .sessionCustomizationToggled
        case "session/customizationUpdated": self = .sessionCustomizationUpdated
        case "session/customizationRemoved": self = .sessionCustomizationRemoved
        case "session/mcpServerStateChanged": self = .sessionMcpServerStateChanged
        case "session/mcpServerStartRequested": self = .sessionMcpServerStartRequested
        case "session/mcpServerStopRequested": self = .sessionMcpServerStopRequested
        case "session/mcpServerBackgroundRequested": self = .sessionMcpServerBackgroundRequested
        case "chat/truncated": self = .chatTruncated
        case "chat/turnsLoaded": self = .chatTurnsLoaded
        case "chat/turnsMaterialized": self = .chatTurnsMaterialized
        case "session/isReadChanged": self = .sessionIsReadChanged
        case "session/isArchivedChanged": self = .sessionIsArchivedChanged
        case "session/activityChanged": self = .sessionActivityChanged
        case "session/changesetsChanged": self = .sessionChangesetsChanged
        case "session/repositoriesChanged": self = .sessionRepositoriesChanged
        case "session/configChanged": self = .sessionConfigChanged
        case "session/metaChanged": self = .sessionMetaChanged
        case "changeset/statusChanged": self = .changesetStatusChanged
        case "changeset/fileSet": self = .changesetFileSet
        case "changeset/fileRemoved": self = .changesetFileRemoved
        case "changeset/filesReviewChanged": self = .changesetFilesReviewChanged
        case "changeset/contentChanged": self = .changesetContentChanged
        case "changeset/operationsChanged": self = .changesetOperationsChanged
        case "changeset/operationStatusChanged": self = .changesetOperationStatusChanged
        case "changeset/cleared": self = .changesetCleared
        case "annotations/set": self = .annotationsSet
        case "annotations/updated": self = .annotationsUpdated
        case "annotations/removed": self = .annotationsRemoved
        case "annotations/entrySet": self = .annotationsEntrySet
        case "annotations/entryRemoved": self = .annotationsEntryRemoved
        case "root/terminalsChanged": self = .rootTerminalsChanged
        case "root/configChanged": self = .rootConfigChanged
        case "root/modelSourceRegisterRequested": self = .rootModelSourceRegisterRequested
        case "root/modelSourceSet": self = .rootModelSourceSet
        case "root/modelSourceRemoved": self = .rootModelSourceRemoved
        case "terminal/data": self = .terminalData
        case "terminal/input": self = .terminalInput
        case "terminal/resized": self = .terminalResized
        case "terminal/claimed": self = .terminalClaimed
        case "terminal/titleChanged": self = .terminalTitleChanged
        case "terminal/cwdChanged": self = .terminalCwdChanged
        case "terminal/exited": self = .terminalExited
        case "terminal/cleared": self = .terminalCleared
        case "terminal/commandDetectionAvailable": self = .terminalCommandDetectionAvailable
        case "terminal/commandExecuted": self = .terminalCommandExecuted
        case "terminal/commandFinished": self = .terminalCommandFinished
        case "resourceWatch/changed": self = .resourceWatchChanged
        case "search/queryChanged": self = .searchQueryChanged
        case "search/resultsChanged": self = .searchResultsChanged
        case "search/lifecycleChanged": self = .searchLifecycleChanged
        case "modelResponse/part": self = .modelResponsePart
        case "modelResponse/delta": self = .modelResponseDelta
        case "modelResponse/reasoning": self = .modelResponseReasoning
        case "modelResponse/lifecycleChanged": self = .modelResponseLifecycleChanged
        case "automation/createRequested": self = .automationCreateRequested
        case "automation/updateRequested": self = .automationUpdateRequested
        case "automation/set": self = .automationSet
        case "automation/removed": self = .automationRemoved
        case "automationRun/lifecycleChanged": self = .automationRunLifecycleChanged
        case "automationRun/sessionSet": self = .automationRunSessionSet
        case "automationRun/sessionRemoved": self = .automationRunSessionRemoved
        case "automationRun/primarySessionChanged": self = .automationRunPrimarySessionChanged
        case "automationRun/cancelRequested": self = .automationRunCancelRequested
        default: self = .unknown(raw)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .rootAgentsChanged: try container.encode("root/agentsChanged")
        case .rootActiveSessionsChanged: try container.encode("root/activeSessionsChanged")
        case .sessionReady: try container.encode("session/ready")
        case .sessionCreationFailed: try container.encode("session/creationFailed")
        case .sessionChatAdded: try container.encode("session/chatAdded")
        case .sessionChatRemoved: try container.encode("session/chatRemoved")
        case .sessionChatUpdated: try container.encode("session/chatUpdated")
        case .sessionChatsReordered: try container.encode("session/chatsReordered")
        case .sessionDefaultChatChanged: try container.encode("session/defaultChatChanged")
        case .chatTurnStarted: try container.encode("chat/turnStarted")
        case .chatDelta: try container.encode("chat/delta")
        case .chatResponsePart: try container.encode("chat/responsePart")
        case .chatToolCallStart: try container.encode("chat/toolCallStart")
        case .chatToolCallDelta: try container.encode("chat/toolCallDelta")
        case .chatToolCallReady: try container.encode("chat/toolCallReady")
        case .chatToolCallConfirmed: try container.encode("chat/toolCallConfirmed")
        case .chatToolCallComplete: try container.encode("chat/toolCallComplete")
        case .chatToolCallResultConfirmed: try container.encode("chat/toolCallResultConfirmed")
        case .chatToolCallContentChanged: try container.encode("chat/toolCallContentChanged")
        case .chatToolCallAuthRequired: try container.encode("chat/toolCallAuthRequired")
        case .chatToolCallAuthResolved: try container.encode("chat/toolCallAuthResolved")
        case .chatTurnComplete: try container.encode("chat/turnComplete")
        case .chatTurnCancelled: try container.encode("chat/turnCancelled")
        case .chatError: try container.encode("chat/error")
        case .chatTurnResume: try container.encode("chat/turnResume")
        case .chatActivityChanged: try container.encode("chat/activityChanged")
        case .chatBackgroundWorkSet: try container.encode("chat/backgroundWorkSet")
        case .chatBackgroundWorkRemoved: try container.encode("chat/backgroundWorkRemoved")
        case .chatMovableChanged: try container.encode("chat/movableChanged")
        case .chatChangesetsChanged: try container.encode("chat/changesetsChanged")
        case .chatRepositoriesChanged: try container.encode("chat/repositoriesChanged")
        case .chatCanvasesChanged: try container.encode("chat/canvasesChanged")
        case .canvasStateChanged: try container.encode("canvas/stateChanged")
        case .chatWorkingDirectorySet: try container.encode("chat/workingDirectorySet")
        case .chatWorkingDirectoryRemoved: try container.encode("chat/workingDirectoryRemoved")
        case .sessionTitleChanged: try container.encode("session/titleChanged")
        case .chatUsage: try container.encode("chat/usage")
        case .chatReasoning: try container.encode("chat/reasoning")
        case .sessionServerToolsChanged: try container.encode("session/serverToolsChanged")
        case .sessionActiveClientSet: try container.encode("session/activeClientSet")
        case .sessionActiveClientRemoved: try container.encode("session/activeClientRemoved")
        case .sessionWorkingDirectorySet: try container.encode("session/workingDirectorySet")
        case .sessionWorkingDirectoryRemoved: try container.encode("session/workingDirectoryRemoved")
        case .sessionWorkingDirectoryReplaced: try container.encode("session/workingDirectoryReplaced")
        case .sessionInputNeededSet: try container.encode("session/inputNeededSet")
        case .sessionInputNeededRemoved: try container.encode("session/inputNeededRemoved")
        case .chatPendingMessageSet: try container.encode("chat/pendingMessageSet")
        case .chatPendingMessageRemoved: try container.encode("chat/pendingMessageRemoved")
        case .chatQueuedMessagesReordered: try container.encode("chat/queuedMessagesReordered")
        case .chatDraftChanged: try container.encode("chat/draftChanged")
        case .chatIsReadChanged: try container.encode("chat/isReadChanged")
        case .chatIsArchivedChanged: try container.encode("chat/isArchivedChanged")
        case .chatConfigChanged: try container.encode("chat/configChanged")
        case .chatMoved: try container.encode("chat/moved")
        case .chatInputRequested: try container.encode("chat/inputRequested")
        case .chatInputAnswerChanged: try container.encode("chat/inputAnswerChanged")
        case .chatInputCompleted: try container.encode("chat/inputCompleted")
        case .sessionCustomizationsChanged: try container.encode("session/customizationsChanged")
        case .sessionCustomizationToggled: try container.encode("session/customizationToggled")
        case .sessionCustomizationUpdated: try container.encode("session/customizationUpdated")
        case .sessionCustomizationRemoved: try container.encode("session/customizationRemoved")
        case .sessionMcpServerStateChanged: try container.encode("session/mcpServerStateChanged")
        case .sessionMcpServerStartRequested: try container.encode("session/mcpServerStartRequested")
        case .sessionMcpServerStopRequested: try container.encode("session/mcpServerStopRequested")
        case .sessionMcpServerBackgroundRequested: try container.encode("session/mcpServerBackgroundRequested")
        case .chatTruncated: try container.encode("chat/truncated")
        case .chatTurnsLoaded: try container.encode("chat/turnsLoaded")
        case .chatTurnsMaterialized: try container.encode("chat/turnsMaterialized")
        case .sessionIsReadChanged: try container.encode("session/isReadChanged")
        case .sessionIsArchivedChanged: try container.encode("session/isArchivedChanged")
        case .sessionActivityChanged: try container.encode("session/activityChanged")
        case .sessionChangesetsChanged: try container.encode("session/changesetsChanged")
        case .sessionRepositoriesChanged: try container.encode("session/repositoriesChanged")
        case .sessionConfigChanged: try container.encode("session/configChanged")
        case .sessionMetaChanged: try container.encode("session/metaChanged")
        case .changesetStatusChanged: try container.encode("changeset/statusChanged")
        case .changesetFileSet: try container.encode("changeset/fileSet")
        case .changesetFileRemoved: try container.encode("changeset/fileRemoved")
        case .changesetFilesReviewChanged: try container.encode("changeset/filesReviewChanged")
        case .changesetContentChanged: try container.encode("changeset/contentChanged")
        case .changesetOperationsChanged: try container.encode("changeset/operationsChanged")
        case .changesetOperationStatusChanged: try container.encode("changeset/operationStatusChanged")
        case .changesetCleared: try container.encode("changeset/cleared")
        case .annotationsSet: try container.encode("annotations/set")
        case .annotationsUpdated: try container.encode("annotations/updated")
        case .annotationsRemoved: try container.encode("annotations/removed")
        case .annotationsEntrySet: try container.encode("annotations/entrySet")
        case .annotationsEntryRemoved: try container.encode("annotations/entryRemoved")
        case .rootTerminalsChanged: try container.encode("root/terminalsChanged")
        case .rootConfigChanged: try container.encode("root/configChanged")
        case .rootModelSourceRegisterRequested: try container.encode("root/modelSourceRegisterRequested")
        case .rootModelSourceSet: try container.encode("root/modelSourceSet")
        case .rootModelSourceRemoved: try container.encode("root/modelSourceRemoved")
        case .terminalData: try container.encode("terminal/data")
        case .terminalInput: try container.encode("terminal/input")
        case .terminalResized: try container.encode("terminal/resized")
        case .terminalClaimed: try container.encode("terminal/claimed")
        case .terminalTitleChanged: try container.encode("terminal/titleChanged")
        case .terminalCwdChanged: try container.encode("terminal/cwdChanged")
        case .terminalExited: try container.encode("terminal/exited")
        case .terminalCleared: try container.encode("terminal/cleared")
        case .terminalCommandDetectionAvailable: try container.encode("terminal/commandDetectionAvailable")
        case .terminalCommandExecuted: try container.encode("terminal/commandExecuted")
        case .terminalCommandFinished: try container.encode("terminal/commandFinished")
        case .resourceWatchChanged: try container.encode("resourceWatch/changed")
        case .searchQueryChanged: try container.encode("search/queryChanged")
        case .searchResultsChanged: try container.encode("search/resultsChanged")
        case .searchLifecycleChanged: try container.encode("search/lifecycleChanged")
        case .modelResponsePart: try container.encode("modelResponse/part")
        case .modelResponseDelta: try container.encode("modelResponse/delta")
        case .modelResponseReasoning: try container.encode("modelResponse/reasoning")
        case .modelResponseLifecycleChanged: try container.encode("modelResponse/lifecycleChanged")
        case .automationCreateRequested: try container.encode("automation/createRequested")
        case .automationUpdateRequested: try container.encode("automation/updateRequested")
        case .automationSet: try container.encode("automation/set")
        case .automationRemoved: try container.encode("automation/removed")
        case .automationRunLifecycleChanged: try container.encode("automationRun/lifecycleChanged")
        case .automationRunSessionSet: try container.encode("automationRun/sessionSet")
        case .automationRunSessionRemoved: try container.encode("automationRun/sessionRemoved")
        case .automationRunPrimarySessionChanged: try container.encode("automationRun/primarySessionChanged")
        case .automationRunCancelRequested: try container.encode("automationRun/cancelRequested")
        case .unknown(let raw): try container.encode(raw)
        }
    }
}

// MARK: - Action Infrastructure

public struct ActionOrigin: Codable, Sendable, Equatable {
    public var clientId: String
    public var clientSeq: Int

    public init(
        clientId: String,
        clientSeq: Int
    ) {
        self.clientId = clientId
        self.clientSeq = clientSeq
    }
}

public struct ActionEnvelope: Codable, Sendable, Equatable {
    /// Channel URI this action belongs to.
    public var channel: String
    public var action: StateAction
    public var serverSeq: Int
    public var origin: ActionOrigin?
    public var rejectionReason: String?

    public init(
        channel: String,
        action: StateAction,
        serverSeq: Int,
        origin: ActionOrigin? = nil,
        rejectionReason: String? = nil
    ) {
        self.channel = channel
        self.action = action
        self.serverSeq = serverSeq
        self.origin = origin
        self.rejectionReason = rejectionReason
    }
}

// MARK: - Action Types

public struct RootAgentsChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Updated agent list
    public var agents: [AgentInfo]

    public init(
        type: ActionType,
        agents: [AgentInfo]
    ) {
        self.type = type
        self.agents = agents
    }
}

public struct RootActiveSessionsChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Current count of active sessions
    public var activeSessions: Int

    public init(
        type: ActionType,
        activeSessions: Int
    ) {
        self.type = type
        self.activeSessions = activeSessions
    }
}

public struct SessionReadyAction: Codable, Sendable, Equatable {
    public var type: ActionType

    public init(
        type: ActionType
    ) {
        self.type = type
    }
}

public struct SessionCreationFailedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Error details
    public var error: ErrorInfo

    public init(
        type: ActionType,
        error: ErrorInfo
    ) {
        self.type = type
        self.error = error
    }
}

public struct SessionChatAddedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The full summary of the newly added (or upserted) chat.
    public var summary: ChatSummary

    public init(
        type: ActionType,
        summary: ChatSummary
    ) {
        self.type = type
        self.summary = summary
    }
}

public struct SessionChatRemovedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The URI of the chat to remove.
    public var chat: String

    public init(
        type: ActionType,
        chat: String
    ) {
        self.type = type
        self.chat = chat
    }
}

public struct SessionChatUpdatedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The URI of the chat whose summary changed.
    public var chat: String
    /// Mutable summary fields that changed; omitted fields are unchanged.
    ///
    /// `resource` is an identity field and never changes. `provider` is reported
    /// relative to the owning session and changes only when the chat moves to
    /// another session, which republishes the whole summary through
    /// `session/chatAdded`. Senders MUST omit both fields here; receivers SHOULD
    /// ignore them if present.
    public var changes: PartialChatSummary

    public init(
        type: ActionType,
        chat: String,
        changes: PartialChatSummary
    ) {
        self.type = type
        self.chat = chat
        self.changes = changes
    }
}

public struct SessionChatsReorderedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Every chat URI in authoritative catalog order.
    public var chats: [String]

    public init(
        type: ActionType,
        chats: [String]
    ) {
        self.type = type
        self.chats = chats
    }
}

public struct SessionDefaultChatChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// New default chat URI, or `undefined` to clear the hint.
    public var defaultChat: String?

    public init(
        type: ActionType,
        defaultChat: String? = nil
    ) {
        self.type = type
        self.defaultChat = defaultChat
    }
}

public struct ChatTurnStartedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Turn identifier
    public var turnId: String
    /// ISO 8601 timestamp when this turn started.
    public var startedAt: String
    /// The new message
    public var message: Message
    /// If this turn consumes a pending message, its ID. Removes the matching
    /// entry from {@link ChatState.queuedMessages}.
    public var queuedMessageId: String?
    /// Additional provider-specific metadata for this action.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI, and
    /// agent hosts MAY use it to carry per-event context that does not fit any
    /// other field — for example, attributing the event to a specific agent
    /// (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
    /// convention.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case type
        case turnId
        case startedAt
        case message
        case queuedMessageId
        case meta = "_meta"
    }

    public init(
        type: ActionType,
        turnId: String,
        startedAt: String,
        message: Message,
        queuedMessageId: String? = nil,
        meta: [String: AnyCodable]? = nil
    ) {
        self.type = type
        self.turnId = turnId
        self.startedAt = startedAt
        self.message = message
        self.queuedMessageId = queuedMessageId
        self.meta = meta
    }
}

public struct ChatDeltaAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Turn identifier
    public var turnId: String
    /// Identifier of the response part to append to
    public var partId: String
    /// Text chunk
    public var content: String
    /// Additional provider-specific metadata for this action.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI, and
    /// agent hosts MAY use it to carry per-event context that does not fit any
    /// other field — for example, attributing the event to a specific agent
    /// (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
    /// convention.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case type
        case turnId
        case partId
        case content
        case meta = "_meta"
    }

    public init(
        type: ActionType,
        turnId: String,
        partId: String,
        content: String,
        meta: [String: AnyCodable]? = nil
    ) {
        self.type = type
        self.turnId = turnId
        self.partId = partId
        self.content = content
        self.meta = meta
    }
}

public struct ChatResponsePartAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Turn identifier
    public var turnId: String
    /// Response part to append; error parts are ignored.
    public var part: ResponsePart
    /// Additional provider-specific metadata for this action.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI, and
    /// agent hosts MAY use it to carry per-event context that does not fit any
    /// other field — for example, attributing the event to a specific agent
    /// (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
    /// convention.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case type
        case turnId
        case part
        case meta = "_meta"
    }

    public init(
        type: ActionType,
        turnId: String,
        part: ResponsePart,
        meta: [String: AnyCodable]? = nil
    ) {
        self.type = type
        self.turnId = turnId
        self.part = part
        self.meta = meta
    }
}

public struct ChatToolCallStartAction: Codable, Sendable, Equatable {
    /// Turn identifier
    public var turnId: String
    /// Tool call identifier
    public var toolCallId: String
    /// Additional provider-specific metadata for this tool call.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI.
    /// For example, a `ptyTerminal` key with `{ input: string; output: string }`
    /// indicates the tool operated on a terminal (both `input` and `output` may
    /// contain escape sequences).
    public var meta: [String: AnyCodable]?
    public var type: ActionType
    /// Internal tool name (for debugging/logging)
    public var toolName: String
    /// Human-readable tool name
    public var displayName: String
    /// Human-readable description of what the tool invocation intends to do
    public var intention: String?
    /// Reference to the contributor of the tool being called. Absent for
    /// server-side tools that are not contributed by a client or MCP server.
    public var contributor: ToolCallContributor?

    enum CodingKeys: String, CodingKey {
        case turnId
        case toolCallId
        case meta = "_meta"
        case type
        case toolName
        case displayName
        case intention
        case contributor
    }

    public init(
        turnId: String,
        toolCallId: String,
        meta: [String: AnyCodable]? = nil,
        type: ActionType,
        toolName: String,
        displayName: String,
        intention: String? = nil,
        contributor: ToolCallContributor? = nil
    ) {
        self.turnId = turnId
        self.toolCallId = toolCallId
        self.meta = meta
        self.type = type
        self.toolName = toolName
        self.displayName = displayName
        self.intention = intention
        self.contributor = contributor
    }
}

public struct ChatToolCallDeltaAction: Codable, Sendable, Equatable {
    /// Turn identifier
    public var turnId: String
    /// Tool call identifier
    public var toolCallId: String
    /// Additional provider-specific metadata for this tool call.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI.
    /// For example, a `ptyTerminal` key with `{ input: string; output: string }`
    /// indicates the tool operated on a terminal (both `input` and `output` may
    /// contain escape sequences).
    public var meta: [String: AnyCodable]?
    public var type: ActionType
    /// Partial parameter content to append, if provided by the host.
    public var content: String?
    /// Updated progress message
    public var invocationMessage: StringOrMarkdown?

    enum CodingKeys: String, CodingKey {
        case turnId
        case toolCallId
        case meta = "_meta"
        case type
        case content
        case invocationMessage
    }

    public init(
        turnId: String,
        toolCallId: String,
        meta: [String: AnyCodable]? = nil,
        type: ActionType,
        content: String? = nil,
        invocationMessage: StringOrMarkdown? = nil
    ) {
        self.turnId = turnId
        self.toolCallId = toolCallId
        self.meta = meta
        self.type = type
        self.content = content
        self.invocationMessage = invocationMessage
    }
}

public struct ChatToolCallReadyAction: Codable, Sendable, Equatable {
    /// Turn identifier
    public var turnId: String
    /// Tool call identifier
    public var toolCallId: String
    /// Additional provider-specific metadata for this tool call.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI.
    /// For example, a `ptyTerminal` key with `{ input: string; output: string }`
    /// indicates the tool operated on a terminal (both `input` and `output` may
    /// contain escape sequences).
    public var meta: [String: AnyCodable]?
    public var type: ActionType
    /// Final contributor metadata. MUST NOT change execution ownership established
    /// at `chat/toolCallStart`; a client contributor must keep the same `clientId`.
    public var contributor: ToolCallContributor?
    /// Final human-readable description of what the tool invocation intends to do.
    /// When present, replaces the provisional intention from `chat/toolCallStart`.
    public var intention: String?
    /// Message describing what the tool will do or what confirmation is needed
    public var invocationMessage: StringOrMarkdown
    /// Final tool input
    public var toolInput: ToolInput?
    /// Short title for the confirmation prompt (e.g. `"Run in terminal"`, `"Write file"`)
    public var confirmationTitle: StringOrMarkdown?
    /// Risk assessment that informed the confirmation requirement.
    public var riskAssessment: ToolCallRiskAssessment?
    /// File edits that this tool call will perform, for preview before confirmation
    public var edits: FileEditCollection?
    /// Whether the agent host allows the client to edit the tool's input parameters before confirming
    public var editable: Bool?
    /// If set, the tool was auto-confirmed and transitions directly to `running`
    public var confirmed: ToolCallConfirmationReason?
    /// Options the server offers for this confirmation. When present, the client
    /// SHOULD render these instead of a plain approve/deny UI. Each option
    /// belongs to a {@link ConfirmationOptionGroup} so the client can still
    /// categorise the choices.
    public var options: [ConfirmationOption]?

    enum CodingKeys: String, CodingKey {
        case turnId
        case toolCallId
        case meta = "_meta"
        case type
        case contributor
        case intention
        case invocationMessage
        case toolInput
        case confirmationTitle
        case riskAssessment
        case edits
        case editable
        case confirmed
        case options
    }

    public init(
        turnId: String,
        toolCallId: String,
        meta: [String: AnyCodable]? = nil,
        type: ActionType,
        contributor: ToolCallContributor? = nil,
        intention: String? = nil,
        invocationMessage: StringOrMarkdown,
        toolInput: ToolInput? = nil,
        confirmationTitle: StringOrMarkdown? = nil,
        riskAssessment: ToolCallRiskAssessment? = nil,
        edits: FileEditCollection? = nil,
        editable: Bool? = nil,
        confirmed: ToolCallConfirmationReason? = nil,
        options: [ConfirmationOption]? = nil
    ) {
        self.turnId = turnId
        self.toolCallId = toolCallId
        self.meta = meta
        self.type = type
        self.contributor = contributor
        self.intention = intention
        self.invocationMessage = invocationMessage
        self.toolInput = toolInput
        self.confirmationTitle = confirmationTitle
        self.riskAssessment = riskAssessment
        self.edits = edits
        self.editable = editable
        self.confirmed = confirmed
        self.options = options
    }
}

/// Client approves or denies a pending tool call (merged approved + denied variants).
public struct ChatToolCallConfirmedAction: Codable, Sendable, Equatable {
    /// Action type discriminant
    public var type: String
    /// Turn identifier
    public var turnId: String
    /// Tool call identifier
    public var toolCallId: String
    /// Whether the tool call was approved
    public var approved: Bool
    /// How the tool was confirmed (present when approved)
    public var confirmed: ToolCallConfirmationReason?
    /// Edited tool input parameters, if the client modified them before confirming
    public var editedToolInput: String?
    /// Why the tool was cancelled (present when denied)
    public var reason: ToolCallCancellationReason?
    /// What the user suggested instead (present when denied)
    public var userSuggestion: Message?
    /// Explanation for the denial
    public var reasonMessage: StringOrMarkdown?
    /// ID of the selected confirmation option, if the server provided options
    public var selectedOptionId: String?
    /// Additional provider-specific metadata
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case type, turnId, toolCallId, approved, confirmed, editedToolInput, reason, userSuggestion, reasonMessage, selectedOptionId
        case meta = "_meta"
    }

    public init(
        type: String = "chat/toolCallConfirmed",
        turnId: String,
        toolCallId: String,
        approved: Bool,
        confirmed: ToolCallConfirmationReason? = nil,
        editedToolInput: String? = nil,
        reason: ToolCallCancellationReason? = nil,
        userSuggestion: Message? = nil,
        reasonMessage: StringOrMarkdown? = nil,
        selectedOptionId: String? = nil,
        meta: [String: AnyCodable]? = nil
    ) {
        self.type = type
        self.turnId = turnId
        self.toolCallId = toolCallId
        self.approved = approved
        self.confirmed = confirmed
        self.editedToolInput = editedToolInput
        self.reason = reason
        self.userSuggestion = userSuggestion
        self.reasonMessage = reasonMessage
        self.selectedOptionId = selectedOptionId
        self.meta = meta
    }
}

public struct ChatToolCallCompleteAction: Codable, Sendable, Equatable {
    /// Turn identifier
    public var turnId: String
    /// Tool call identifier
    public var toolCallId: String
    /// Additional provider-specific metadata for this tool call.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI.
    /// For example, a `ptyTerminal` key with `{ input: string; output: string }`
    /// indicates the tool operated on a terminal (both `input` and `output` may
    /// contain escape sequences).
    public var meta: [String: AnyCodable]?
    public var type: ActionType
    /// Execution result
    public var result: ToolCallResult
    /// If true, the result requires client approval before finalizing
    public var requiresResultConfirmation: Bool?

    enum CodingKeys: String, CodingKey {
        case turnId
        case toolCallId
        case meta = "_meta"
        case type
        case result
        case requiresResultConfirmation
    }

    public init(
        turnId: String,
        toolCallId: String,
        meta: [String: AnyCodable]? = nil,
        type: ActionType,
        result: ToolCallResult,
        requiresResultConfirmation: Bool? = nil
    ) {
        self.turnId = turnId
        self.toolCallId = toolCallId
        self.meta = meta
        self.type = type
        self.result = result
        self.requiresResultConfirmation = requiresResultConfirmation
    }
}

public struct ChatToolCallResultConfirmedAction: Codable, Sendable, Equatable {
    /// Turn identifier
    public var turnId: String
    /// Tool call identifier
    public var toolCallId: String
    /// Additional provider-specific metadata for this tool call.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI.
    /// For example, a `ptyTerminal` key with `{ input: string; output: string }`
    /// indicates the tool operated on a terminal (both `input` and `output` may
    /// contain escape sequences).
    public var meta: [String: AnyCodable]?
    public var type: ActionType
    /// Whether the result was approved
    public var approved: Bool

    enum CodingKeys: String, CodingKey {
        case turnId
        case toolCallId
        case meta = "_meta"
        case type
        case approved
    }

    public init(
        turnId: String,
        toolCallId: String,
        meta: [String: AnyCodable]? = nil,
        type: ActionType,
        approved: Bool
    ) {
        self.turnId = turnId
        self.toolCallId = toolCallId
        self.meta = meta
        self.type = type
        self.approved = approved
    }
}

public struct ChatToolCallContentChangedAction: Codable, Sendable, Equatable {
    /// Turn identifier
    public var turnId: String
    /// Tool call identifier
    public var toolCallId: String
    /// Additional provider-specific metadata for this tool call.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI.
    /// For example, a `ptyTerminal` key with `{ input: string; output: string }`
    /// indicates the tool operated on a terminal (both `input` and `output` may
    /// contain escape sequences).
    public var meta: [String: AnyCodable]?
    public var type: ActionType
    /// The current partial content for the running tool call
    public var content: [ToolResultContent]

    enum CodingKeys: String, CodingKey {
        case turnId
        case toolCallId
        case meta = "_meta"
        case type
        case content
    }

    public init(
        turnId: String,
        toolCallId: String,
        meta: [String: AnyCodable]? = nil,
        type: ActionType,
        content: [ToolResultContent]
    ) {
        self.turnId = turnId
        self.toolCallId = toolCallId
        self.meta = meta
        self.type = type
        self.content = content
    }
}

public struct ChatToolCallAuthRequiredAction: Codable, Sendable, Equatable {
    /// Turn identifier
    public var turnId: String
    /// Tool call identifier
    public var toolCallId: String
    /// Additional provider-specific metadata for this tool call.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI.
    /// For example, a `ptyTerminal` key with `{ input: string; output: string }`
    /// indicates the tool operated on a terminal (both `input` and `output` may
    /// contain escape sequences).
    public var meta: [String: AnyCodable]?
    public var type: ActionType
    /// The authentication challenge blocking this invocation.
    public var auth: McpAuthRequirement

    enum CodingKeys: String, CodingKey {
        case turnId
        case toolCallId
        case meta = "_meta"
        case type
        case auth
    }

    public init(
        turnId: String,
        toolCallId: String,
        meta: [String: AnyCodable]? = nil,
        type: ActionType,
        auth: McpAuthRequirement
    ) {
        self.turnId = turnId
        self.toolCallId = toolCallId
        self.meta = meta
        self.type = type
        self.auth = auth
    }
}

public struct ChatToolCallAuthResolvedAction: Codable, Sendable, Equatable {
    /// Turn identifier
    public var turnId: String
    /// Tool call identifier
    public var toolCallId: String
    /// Additional provider-specific metadata for this tool call.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI.
    /// For example, a `ptyTerminal` key with `{ input: string; output: string }`
    /// indicates the tool operated on a terminal (both `input` and `output` may
    /// contain escape sequences).
    public var meta: [String: AnyCodable]?
    public var type: ActionType

    enum CodingKeys: String, CodingKey {
        case turnId
        case toolCallId
        case meta = "_meta"
        case type
    }

    public init(
        turnId: String,
        toolCallId: String,
        meta: [String: AnyCodable]? = nil,
        type: ActionType
    ) {
        self.turnId = turnId
        self.toolCallId = toolCallId
        self.meta = meta
        self.type = type
    }
}

public struct ChatTurnCompleteAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Turn identifier
    public var turnId: String
    /// Elapsed turn duration in milliseconds, measured by the producer's own
    /// clock. Clients MUST NOT derive this by subtracting timestamps — cross-
    /// client clocks may differ — and MUST treat it as opaque, producer-supplied
    /// data.
    public var duration: Int
    /// Additional provider-specific metadata for this action.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI, and
    /// agent hosts MAY use it to carry per-event context that does not fit any
    /// other field — for example, attributing the event to a specific agent
    /// (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
    /// convention.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case type
        case turnId
        case duration
        case meta = "_meta"
    }

    public init(
        type: ActionType,
        turnId: String,
        duration: Int,
        meta: [String: AnyCodable]? = nil
    ) {
        self.type = type
        self.turnId = turnId
        self.duration = duration
        self.meta = meta
    }
}

public struct ChatTurnCancelledAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Turn identifier
    public var turnId: String
    /// Elapsed turn duration in milliseconds, measured by the producer's own
    /// clock. Clients MUST NOT derive this by subtracting timestamps — cross-
    /// client clocks may differ — and MUST treat it as opaque, producer-supplied
    /// data.
    public var duration: Int
    /// Additional provider-specific metadata for this action.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI, and
    /// agent hosts MAY use it to carry per-event context that does not fit any
    /// other field — for example, attributing the event to a specific agent
    /// (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
    /// convention.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case type
        case turnId
        case duration
        case meta = "_meta"
    }

    public init(
        type: ActionType,
        turnId: String,
        duration: Int,
        meta: [String: AnyCodable]? = nil
    ) {
        self.type = type
        self.turnId = turnId
        self.duration = duration
        self.meta = meta
    }
}

public struct ChatErrorAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Turn identifier
    public var turnId: String
    /// Elapsed turn duration in milliseconds, measured by the producer's own
    /// clock. Clients MUST NOT derive this by subtracting timestamps — cross-
    /// client clocks may differ — and MUST treat it as opaque, producer-supplied
    /// data.
    public var duration: Int
    /// Error part to append to the response stream before finalizing the turn.
    /// Its optional `resumable` flag indicates whether the turn can be resumed.
    public var part: ErrorResponsePart
    /// Additional provider-specific metadata for this action.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI, and
    /// agent hosts MAY use it to carry per-event context that does not fit any
    /// other field — for example, attributing the event to a specific agent
    /// (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
    /// convention.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case type
        case turnId
        case duration
        case part
        case meta = "_meta"
    }

    public init(
        type: ActionType,
        turnId: String,
        duration: Int,
        part: ErrorResponsePart,
        meta: [String: AnyCodable]? = nil
    ) {
        self.type = type
        self.turnId = turnId
        self.duration = duration
        self.part = part
        self.meta = meta
    }
}

public struct ChatTurnResumeAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Identifier of the errored turn.
    public var turnId: String

    public init(
        type: ActionType,
        turnId: String
    ) {
        self.type = type
        self.turnId = turnId
    }
}

public struct ChatActivityChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Human-readable description of current activity; omit or set `undefined` to clear
    public var activity: String?

    public init(
        type: ActionType,
        activity: String? = nil
    ) {
        self.type = type
        self.activity = activity
    }
}

public struct ChatBackgroundWorkSetAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The complete entry.
    public var work: BackgroundWork

    public init(
        type: ActionType,
        work: BackgroundWork
    ) {
        self.type = type
        self.work = work
    }
}

public struct ChatBackgroundWorkRemovedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The {@link BackgroundWorkBase.id | id} of the entry to remove.
    public var id: String

    public init(
        type: ActionType,
        id: String
    ) {
        self.type = type
        self.id = id
    }
}

public struct ChatMovableChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Whether this chat is structurally eligible to be moved.
    public var movable: Bool

    public init(
        type: ActionType,
        movable: Bool
    ) {
        self.type = type
        self.movable = movable
    }
}

public struct ChatChangesetsChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// New catalogue, or `undefined` to clear it.
    public var changesets: [Changeset]?

    public init(
        type: ActionType,
        changesets: [Changeset]? = nil
    ) {
        self.type = type
        self.changesets = changesets
    }
}

/// The {@link Repository | repositories} this chat's effective working
/// directories contain changed. Replaces
/// {@link ChatState.repositories | `state.repositories`} entirely
/// (full-replacement semantics), so the host can also reorder the list. Set
/// to `undefined` when the host stops reporting repositories.
///
/// Every entry MUST also be in the owning session's
/// {@link SessionState.repositories | `repositories`}, with the same id.
///
/// Stability: 1.0 - Early development.
public struct ChatRepositoriesChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// New repository list, or `undefined` to clear it.
    public var repositories: [Repository]?

    public init(
        type: ActionType,
        repositories: [Repository]? = nil
    ) {
        self.type = type
        self.repositories = repositories
    }
}

public struct ChatCanvasesChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// New canvas channel references, or `undefined` to clear the collection.
    public var canvases: [CanvasReference]?

    public init(
        type: ActionType,
        canvases: [CanvasReference]? = nil
    ) {
        self.type = type
        self.canvases = canvases
    }
}

public struct CanvasStateChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// New authoritative canvas state.
    public var canvas: CanvasState

    public init(
        type: ActionType,
        canvas: CanvasState
    ) {
        self.type = type
        self.canvas = canvas
    }
}

public struct SessionTitleChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// New title
    public var title: String

    public init(
        type: ActionType,
        title: String
    ) {
        self.type = type
        self.title = title
    }
}

public struct ChatUsageAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Turn identifier
    public var turnId: String
    /// Token usage data
    public var usage: UsageInfo
    /// Additional provider-specific metadata for this action.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI, and
    /// agent hosts MAY use it to carry per-event context that does not fit any
    /// other field — for example, attributing the event to a specific agent
    /// (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
    /// convention.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case type
        case turnId
        case usage
        case meta = "_meta"
    }

    public init(
        type: ActionType,
        turnId: String,
        usage: UsageInfo,
        meta: [String: AnyCodable]? = nil
    ) {
        self.type = type
        self.turnId = turnId
        self.usage = usage
        self.meta = meta
    }
}

public struct ChatReasoningAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Turn identifier
    public var turnId: String
    /// Identifier of the reasoning response part to append to
    public var partId: String
    /// Reasoning text chunk
    public var content: String
    /// Producer-recorded ISO 8601 start of the reasoning interval; omitted to preserve the existing value.
    public var startedAt: String?
    /// Final elapsed reasoning time in non-negative integer milliseconds, measured by the producer's clock; omitted to preserve the existing value. Zero is a recorded duration, not unknown.
    public var duration: Int?
    /// Additional provider-specific metadata for this action.
    ///
    /// Clients MAY look for well-known keys here to provide enhanced UI, and
    /// agent hosts MAY use it to carry per-event context that does not fit any
    /// other field — for example, attributing the event to a specific agent
    /// (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
    /// convention.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case type
        case turnId
        case partId
        case content
        case startedAt
        case duration
        case meta = "_meta"
    }

    public init(
        type: ActionType,
        turnId: String,
        partId: String,
        content: String,
        startedAt: String? = nil,
        duration: Int? = nil,
        meta: [String: AnyCodable]? = nil
    ) {
        self.type = type
        self.turnId = turnId
        self.partId = partId
        self.content = content
        self.startedAt = startedAt
        self.duration = duration
        self.meta = meta
    }
}

public struct SessionIsReadChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Whether the session has been read
    public var isRead: Bool

    public init(
        type: ActionType,
        isRead: Bool
    ) {
        self.type = type
        self.isRead = isRead
    }
}

public struct SessionIsArchivedChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Whether the session is archived
    public var isArchived: Bool

    public init(
        type: ActionType,
        isArchived: Bool
    ) {
        self.type = type
        self.isArchived = isArchived
    }
}

public struct SessionActivityChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Human-readable description of current activity, or `undefined` to clear
    public var activity: String?

    public init(
        type: ActionType,
        activity: String? = nil
    ) {
        self.type = type
        self.activity = activity
    }
}

public struct SessionChangesetsChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// New catalogue, or `undefined` to clear it
    public var changesets: [Changeset]?

    public init(
        type: ActionType,
        changesets: [Changeset]? = nil
    ) {
        self.type = type
        self.changesets = changesets
    }
}

/// The {@link Repository | repositories} this session works in changed.
/// Replaces {@link SessionState.repositories | `state.repositories`} entirely
/// (full-replacement semantics), so the host can also reorder the list. Set
/// to `undefined` when the host stops reporting repositories.
///
/// Stability: 1.0 - Early development.
public struct SessionRepositoriesChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// New repository list, or `undefined` to clear it.
    public var repositories: [Repository]?

    public init(
        type: ActionType,
        repositories: [Repository]? = nil
    ) {
        self.type = type
        self.repositories = repositories
    }
}

public struct SessionServerToolsChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Updated server tools list (full replacement)
    public var tools: [ToolDefinition]

    public init(
        type: ActionType,
        tools: [ToolDefinition]
    ) {
        self.type = type
        self.tools = tools
    }
}

public struct SessionActiveClientSetAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The active client to add or update, matched by `clientId`.
    public var activeClient: SessionActiveClient

    public init(
        type: ActionType,
        activeClient: SessionActiveClient
    ) {
        self.type = type
        self.activeClient = activeClient
    }
}

public struct SessionActiveClientRemovedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The `clientId` of the active client to remove.
    public var clientId: String

    public init(
        type: ActionType,
        clientId: String
    ) {
        self.type = type
        self.clientId = clientId
    }
}

public struct SessionWorkingDirectorySetAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The working directory to grant the session's agent tool access to.
    public var directory: String

    public init(
        type: ActionType,
        directory: String
    ) {
        self.type = type
        self.directory = directory
    }
}

public struct SessionWorkingDirectoryRemovedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The working directory to revoke the session's agent tool access to.
    public var directory: String

    public init(
        type: ActionType,
        directory: String
    ) {
        self.type = type
        self.directory = directory
    }
}

public struct SessionWorkingDirectoryReplacedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// URI of the existing entry to replace.
    public var directory: String
    /// URI to place in the replaced entry's position.
    public var replacement: String

    public init(
        type: ActionType,
        directory: String,
        replacement: String
    ) {
        self.type = type
        self.directory = directory
        self.replacement = replacement
    }
}

public struct ChatWorkingDirectorySetAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The working directory to add to this chat's subset.
    public var directory: String

    public init(
        type: ActionType,
        directory: String
    ) {
        self.type = type
        self.directory = directory
    }
}

public struct ChatWorkingDirectoryRemovedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The working directory to remove from this chat's subset.
    public var directory: String

    public init(
        type: ActionType,
        directory: String
    ) {
        self.type = type
        self.directory = directory
    }
}

public struct SessionInputNeededSetAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The input request to add or update, matched by `id`.
    public var request: SessionInputRequest

    public init(
        type: ActionType,
        request: SessionInputRequest
    ) {
        self.type = type
        self.request = request
    }
}

public struct SessionInputNeededRemovedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The `id` of the input request to remove.
    public var id: String

    public init(
        type: ActionType,
        id: String
    ) {
        self.type = type
        self.id = id
    }
}

public struct ChatPendingMessageSetAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Whether this is a steering or queued message
    public var kind: PendingMessageKind
    /// Unique identifier for this pending message
    public var id: String
    /// The message content
    public var message: Message

    public init(
        type: ActionType,
        kind: PendingMessageKind,
        id: String,
        message: Message
    ) {
        self.type = type
        self.kind = kind
        self.id = id
        self.message = message
    }
}

public struct ChatPendingMessageRemovedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Whether this is a steering or queued message
    public var kind: PendingMessageKind
    /// Identifier of the pending message to remove
    public var id: String

    public init(
        type: ActionType,
        kind: PendingMessageKind,
        id: String
    ) {
        self.type = type
        self.kind = kind
        self.id = id
    }
}

public struct ChatQueuedMessagesReorderedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Pending message IDs in the desired raw order
    public var order: [String]

    public init(
        type: ActionType,
        order: [String]
    ) {
        self.type = type
        self.order = order
    }
}

public struct ChatDraftChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// New draft message, or `undefined` to clear it
    public var draft: Message?

    public init(
        type: ActionType,
        draft: Message? = nil
    ) {
        self.type = type
        self.draft = draft
    }
}

public struct ChatIsReadChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Whether the chat has been read
    public var isRead: Bool

    public init(
        type: ActionType,
        isRead: Bool
    ) {
        self.type = type
        self.isRead = isRead
    }
}

public struct ChatIsArchivedChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Whether the chat is archived
    public var isArchived: Bool

    public init(
        type: ActionType,
        isArchived: Bool
    ) {
        self.type = type
        self.isArchived = isArchived
    }
}

/// Config values set on a chat changed.
///
/// Merges `config` into the chat's
/// {@link ChatConfigState | `ChatState.config`} values, or replaces them when
/// `replace` is `true`; keys missing after a replace take their property's
/// `default`. Only properties with `chatMutable: true` in
/// the effective schema may be set.
///
/// Stability: 1.0 - Early development.
public struct ChatConfigChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Config values to set on the chat
    public var config: [String: AnyCodable]
    /// When `true`, replaces the chat's config values instead of merging
    public var replace: Bool?

    public init(
        type: ActionType,
        config: [String: AnyCodable],
        replace: Bool? = nil
    ) {
        self.type = type
        self.config = config
        self.replace = replace
    }
}

/// The chat moved to another session.
///
/// Dispatched by the host on the moved chat's channel after a cross-session
/// `moveChat`. `provider` and `schema` are the chat's
/// {@link ChatState.provider | agent provider} and
/// {@link ChatConfigState.schema | `config.schema`} relative to the new
/// session; absent clears them. `ChatState` has no session field, so the
/// reducer does not store `session`; it tells subscribers which session now
/// owns the chat.
///
/// Stability: 1.0 - Early development.
public struct ChatMovedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The new owning session URI.
    public var session: String
    /// The chat's agent provider ID in the new session; absent clears it.
    public var provider: String?
    /// The chat's config schema in the new session; absent clears it.
    public var schema: SessionConfigSchema?

    public init(
        type: ActionType,
        session: String,
        provider: String? = nil,
        schema: SessionConfigSchema? = nil
    ) {
        self.type = type
        self.session = session
        self.provider = provider
        self.schema = schema
    }
}

public struct ChatInputRequestedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Input request to create or replace
    public var request: ChatInputRequest

    public init(
        type: ActionType,
        request: ChatInputRequest
    ) {
        self.type = type
        self.request = request
    }
}

public struct ChatInputAnswerChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Input request identifier
    public var requestId: String
    /// Question identifier within the input request
    public var questionId: String
    /// Updated answer, or `undefined` to clear an answer draft
    public var answer: ChatInputAnswer?

    public init(
        type: ActionType,
        requestId: String,
        questionId: String,
        answer: ChatInputAnswer? = nil
    ) {
        self.type = type
        self.requestId = requestId
        self.questionId = questionId
        self.answer = answer
    }
}

public struct ChatInputCompletedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Input request identifier
    public var requestId: String
    /// Completion outcome
    public var response: ChatInputResponseKind
    /// Optional final answer replacement, keyed by question ID
    public var answers: [String: ChatInputAnswer]?

    public init(
        type: ActionType,
        requestId: String,
        response: ChatInputResponseKind,
        answers: [String: ChatInputAnswer]? = nil
    ) {
        self.type = type
        self.requestId = requestId
        self.response = response
        self.answers = answers
    }
}

public struct SessionCustomizationsChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Updated customization list (full replacement).
    public var customizations: [Customization]

    public init(
        type: ActionType,
        customizations: [Customization]
    ) {
        self.type = type
        self.customizations = customizations
    }
}

public struct SessionCustomizationToggledAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The id of the container or child to update.
    public var id: String
    /// Explicit enablement decisions, replacing the previous list entirely.
    public var enablement: [CustomizationEnablement]

    public init(
        type: ActionType,
        id: String,
        enablement: [CustomizationEnablement]
    ) {
        self.type = type
        self.id = id
        self.enablement = enablement
    }
}

public struct SessionCustomizationUpdatedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The customization to upsert (matched by `customization.id`).
    public var customization: Customization

    public init(
        type: ActionType,
        customization: Customization
    ) {
        self.type = type
        self.customization = customization
    }
}

public struct SessionCustomizationRemovedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The id of the customization to remove.
    public var id: String

    public init(
        type: ActionType,
        id: String
    ) {
        self.type = type
        self.id = id
    }
}

public struct SessionMcpServerStateChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The id of the {@link McpServerCustomization} to update.
    public var id: String
    /// The new lifecycle state.
    public var state: McpServerState
    /// Updated `mcp://` side-channel URI. Full-replacement: omit to clear
    /// an existing channel (typical when leaving
    /// {@link McpServerStatus.Ready | `Ready`}).
    public var channel: String?

    public init(
        type: ActionType,
        id: String,
        state: McpServerState,
        channel: String? = nil
    ) {
        self.type = type
        self.id = id
        self.state = state
        self.channel = channel
    }
}

public struct SessionMcpServerStartRequestedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The id of the {@link McpServerCustomization} to start.
    public var id: String

    public init(
        type: ActionType,
        id: String
    ) {
        self.type = type
        self.id = id
    }
}

public struct SessionMcpServerStopRequestedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The id of the {@link McpServerCustomization} to stop.
    public var id: String

    public init(
        type: ActionType,
        id: String
    ) {
        self.type = type
        self.id = id
    }
}

public struct SessionMcpServerBackgroundRequestedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The id of the {@link McpServerCustomization} to background.
    public var id: String

    public init(
        type: ActionType,
        id: String
    ) {
        self.type = type
        self.id = id
    }
}

public struct ChatTruncatedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Keep turns up to and including this turn. Omit to clear all turns.
    public var turnId: String?

    public init(
        type: ActionType,
        turnId: String? = nil
    ) {
        self.type = type
        self.turnId = turnId
    }
}

/// Loads older completed turns into this chat's state.
///
/// Hosts dispatch this before responding to `fetchTurns`, and before applying
/// any operation that references a turn older than the currently loaded window.
/// `turns` is ordered oldest-first and is prepended to the current `turns`
/// window. `turnsNextCursor` replaces the state's cursor; omit it when all
/// retained turns are now loaded. Entries may be {@link DeferredTurn | deferred}
/// only for clients that declared
/// {@link ClientCapabilities.deferredTurns | `deferredTurns`}.
///
/// This belongs to the legacy tail-window paging scheme, which deferred turns
/// replace. See {@link FetchTurnsParams | `fetchTurns`}.
///
/// Stability: 3 - Legacy.
public struct ChatTurnsLoadedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Older completed turns loaded into the state, ordered oldest-first.
    public var turns: [Turn]
    /// Opaque cursor for loading the next older page, if one remains.
    public var turnsNextCursor: String?

    public init(
        type: ActionType,
        turns: [Turn],
        turnsNextCursor: String? = nil
    ) {
        self.type = type
        self.turns = turns
        self.turnsNextCursor = turnsNextCursor
    }
}

/// Replaces {@link DeferredTurn | deferred turns} in place with their full
/// {@link MaterializedTurn | turns}.
///
/// Hosts dispatch this before responding to `fetchDeferredTurns`, and before
/// applying any operation that needs a deferred turn's response, such as
/// `chat/turnResume`. Each entry replaces the deferred turn with the same `id`.
/// Entries whose `id` does not name a deferred turn in state are ignored.
///
/// Stability: 1.0 - Early development.
public struct ChatTurnsMaterializedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Full turns to replace their deferred entries.
    public var turns: [MaterializedTurn]

    public init(
        type: ActionType,
        turns: [MaterializedTurn]
    ) {
        self.type = type
        self.turns = turns
    }
}

public struct SessionConfigChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Updated config values
    public var config: [String: AnyCodable]
    /// When `true`, replaces all config values instead of merging
    public var replace: Bool?

    public init(
        type: ActionType,
        config: [String: AnyCodable],
        replace: Bool? = nil
    ) {
        self.type = type
        self.config = config
        self.replace = replace
    }
}

public struct SessionMetaChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// New `_meta` payload, or `undefined` to clear it
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case type
        case meta = "_meta"
    }

    public init(
        type: ActionType,
        meta: [String: AnyCodable]? = nil
    ) {
        self.type = type
        self.meta = meta
    }
}

public struct ChangesetStatusChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// New computation lifecycle status.
    public var status: ChangesetStatus
    /// Cause when `status === ChangesetStatus.Error`; otherwise omitted.
    public var error: ErrorInfo?

    public init(
        type: ActionType,
        status: ChangesetStatus,
        error: ErrorInfo? = nil
    ) {
        self.type = type
        self.status = status
        self.error = error
    }
}

public struct ChangesetFileSetAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The new or replacement file entry.
    public var file: ChangesetFile

    public init(
        type: ActionType,
        file: ChangesetFile
    ) {
        self.type = type
        self.file = file
    }
}

public struct ChangesetFileRemovedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The {@link ChangesetFile.id} of the file to remove.
    public var fileId: String

    public init(
        type: ActionType,
        fileId: String
    ) {
        self.type = type
        self.fileId = fileId
    }
}

public struct ChangesetFilesReviewChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The {@link ChangesetFile.id | ids} of the files whose review state changed.
    public var files: [String]
    /// New review state applied to every listed file: `true` once reviewed, `false` to clear it.
    public var reviewed: Bool

    public init(
        type: ActionType,
        files: [String],
        reviewed: Bool
    ) {
        self.type = type
        self.files = files
        self.reviewed = reviewed
    }
}

public struct ChangesetContentChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Full replacement file list.
    public var files: [ChangesetFile]
    /// Full replacement operation list. Omit when operations are unchanged.
    public var operations: [ChangesetOperation]?

    public init(
        type: ActionType,
        files: [ChangesetFile],
        operations: [ChangesetOperation]? = nil
    ) {
        self.type = type
        self.files = files
        self.operations = operations
    }
}

public struct ChangesetOperationsChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Updated operation list. Pass `undefined` to clear all operations.
    public var operations: [ChangesetOperation]?

    public init(
        type: ActionType,
        operations: [ChangesetOperation]? = nil
    ) {
        self.type = type
        self.operations = operations
    }
}

public struct ChangesetOperationStatusChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The {@link ChangesetOperation.id} whose status changed.
    public var operationId: String
    /// New execution status.
    public var status: ChangesetOperationStatus
    /// Cause when `status === ChangesetOperationStatus.Error`; otherwise omitted.
    public var error: ErrorInfo?

    public init(
        type: ActionType,
        operationId: String,
        status: ChangesetOperationStatus,
        error: ErrorInfo? = nil
    ) {
        self.type = type
        self.operationId = operationId
        self.status = status
        self.error = error
    }
}

public struct ChangesetClearedAction: Codable, Sendable, Equatable {
    public var type: ActionType

    public init(
        type: ActionType
    ) {
        self.type = type
    }
}

public struct AnnotationsSetAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The new or replacement annotation. MUST contain at least one entry.
    public var annotation: Annotation

    public init(
        type: ActionType,
        annotation: Annotation
    ) {
        self.type = type
        self.annotation = annotation
    }
}

public struct AnnotationsUpdatedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The {@link Annotation.id} of the annotation to update.
    public var annotationId: String
    /// Replaces the annotation's provenance. Omit to leave it unchanged.
    public var origin: AnnotationOrigin?
    /// Re-anchors the annotation to this file. Omit to leave the current
    /// {@link Annotation.resource} unchanged.
    public var resource: String?
    /// Narrows the annotation to this range within {@link resource}. Omit to
    /// leave the current {@link Annotation.range} unchanged; this action cannot
    /// clear an existing range — dispatch {@link AnnotationsSetAction} to
    /// re-anchor to the whole file.
    public var range: TextRange?
    /// Marks the annotation resolved (`true`) or re-opens it (`false`). Omit to
    /// leave the current {@link Annotation.resolved} state unchanged.
    public var resolved: Bool?

    public init(
        type: ActionType,
        annotationId: String,
        origin: AnnotationOrigin? = nil,
        resource: String? = nil,
        range: TextRange? = nil,
        resolved: Bool? = nil
    ) {
        self.type = type
        self.annotationId = annotationId
        self.origin = origin
        self.resource = resource
        self.range = range
        self.resolved = resolved
    }
}

public struct AnnotationsRemovedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The {@link Annotation.id} of the annotation to remove.
    public var annotationId: String

    public init(
        type: ActionType,
        annotationId: String
    ) {
        self.type = type
        self.annotationId = annotationId
    }
}

public struct AnnotationsEntrySetAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The {@link Annotation.id} the entry belongs to.
    public var annotationId: String
    /// The new or replacement entry.
    public var entry: AnnotationEntry

    public init(
        type: ActionType,
        annotationId: String,
        entry: AnnotationEntry
    ) {
        self.type = type
        self.annotationId = annotationId
        self.entry = entry
    }
}

public struct AnnotationsEntryRemovedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The {@link Annotation.id} the entry belongs to.
    public var annotationId: String
    /// The {@link AnnotationEntry.id} to remove.
    public var entryId: String

    public init(
        type: ActionType,
        annotationId: String,
        entryId: String
    ) {
        self.type = type
        self.annotationId = annotationId
        self.entryId = entryId
    }
}

public struct RootTerminalsChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Updated terminal list (full replacement)
    public var terminals: [TerminalInfo]

    public init(
        type: ActionType,
        terminals: [TerminalInfo]
    ) {
        self.type = type
        self.terminals = terminals
    }
}

public struct RootConfigChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Updated config values
    public var config: [String: AnyCodable]
    /// When `true`, replaces all config values instead of merging
    public var replace: Bool?

    public init(
        type: ActionType,
        config: [String: AnyCodable],
        replace: Bool? = nil
    ) {
        self.type = type
        self.config = config
        self.replace = replace
    }
}

/// Adds a model source, or replaces the one with the same `id`. Only the host
/// dispatches it, to publish a registration, a source an agent provides
/// itself, or a change in a source's status.
///
/// Stability: 1.0 - Early development.
public struct RootModelSourceSetAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The model source to add or replace, matched by `id`.
    public var modelSource: ModelSource

    public init(
        type: ActionType,
        modelSource: ModelSource
    ) {
        self.type = type
        self.modelSource = modelSource
    }
}

/// Removes the model source with the given `modelSourceId`, for every client.
/// A no-op when none matches.
///
/// Stability: 1.0 - Early development.
public struct RootModelSourceRemovedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The model source's `id`.
    public var modelSourceId: String

    public init(
        type: ActionType,
        modelSourceId: String
    ) {
        self.type = type
        self.modelSourceId = modelSourceId
    }
}

/// Asks the host to register a model source, or to update the one with the
/// same `modelSourceId`. The reducer leaves state unchanged. The host counts
/// the dispatching client as a contributing client, validates the
/// registration, and publishes the result with
/// {@link RootModelSourceSetAction | `root/modelSourceSet`}. It keeps the
/// source's status and credential when the registration is unchanged.
///
/// Stability: 1.0 - Early development.
public struct RootModelSourceRegisterRequestedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The model source's `id`, chosen by the client.
    public var modelSourceId: String
    /// Agent provider whose agent serves the source's models.
    public var provider: String
    /// Human-readable name.
    public var displayName: String
    /// Icons for UI display.
    public var icons: [Icon]?
    /// The source's format and definition.
    public var registration: ModelSourceRegistration
    /// What happens to the source when the last contributing client leaves.
    /// Absent means `contributingClient`. The host keeps it privately.
    public var retention: ModelSourceRetentionPolicy?
    /// Additional implementation-defined metadata for this model source.
    /// MUST NOT contain a credential.
    public var meta: [String: AnyCodable]?

    enum CodingKeys: String, CodingKey {
        case type
        case modelSourceId
        case provider
        case displayName
        case icons
        case registration
        case retention
        case meta = "_meta"
    }

    public init(
        type: ActionType,
        modelSourceId: String,
        provider: String,
        displayName: String,
        icons: [Icon]? = nil,
        registration: ModelSourceRegistration,
        retention: ModelSourceRetentionPolicy? = nil,
        meta: [String: AnyCodable]? = nil
    ) {
        self.type = type
        self.modelSourceId = modelSourceId
        self.provider = provider
        self.displayName = displayName
        self.icons = icons
        self.registration = registration
        self.retention = retention
        self.meta = meta
    }
}

public struct TerminalDataAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Output data (may contain ANSI escape sequences)
    public var data: String

    public init(
        type: ActionType,
        data: String
    ) {
        self.type = type
        self.data = data
    }
}

public struct TerminalInputAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Input data to send to the pty
    public var data: String

    public init(
        type: ActionType,
        data: String
    ) {
        self.type = type
        self.data = data
    }
}

public struct TerminalResizedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Terminal width in columns
    public var cols: Int
    /// Terminal height in rows
    public var rows: Int

    public init(
        type: ActionType,
        cols: Int,
        rows: Int
    ) {
        self.type = type
        self.cols = cols
        self.rows = rows
    }
}

public struct TerminalClaimedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The new claim
    public var claim: TerminalClaim

    public init(
        type: ActionType,
        claim: TerminalClaim
    ) {
        self.type = type
        self.claim = claim
    }
}

public struct TerminalTitleChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// New terminal title
    public var title: String

    public init(
        type: ActionType,
        title: String
    ) {
        self.type = type
        self.title = title
    }
}

public struct TerminalCwdChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// New working directory
    public var cwd: String

    public init(
        type: ActionType,
        cwd: String
    ) {
        self.type = type
        self.cwd = cwd
    }
}

public struct TerminalExitedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Process exit code. `undefined` if the process was killed without an exit code.
    public var exitCode: Int?

    public init(
        type: ActionType,
        exitCode: Int? = nil
    ) {
        self.type = type
        self.exitCode = exitCode
    }
}

public struct TerminalClearedAction: Codable, Sendable, Equatable {
    public var type: ActionType

    public init(
        type: ActionType
    ) {
        self.type = type
    }
}

public struct TerminalCommandDetectionAvailableAction: Codable, Sendable, Equatable {
    public var type: ActionType

    public init(
        type: ActionType
    ) {
        self.type = type
    }
}

public struct TerminalCommandExecutedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Stable identifier for this command, scoped to the terminal URI.
    /// Allows correlating `commandExecuted` → `commandFinished` pairs.
    public var commandId: String
    /// The command line text that was submitted
    public var commandLine: String
    /// Unix timestamp (ms) of when the command started executing, as measured
    /// on the server.
    public var timestamp: Int

    public init(
        type: ActionType,
        commandId: String,
        commandLine: String,
        timestamp: Int
    ) {
        self.type = type
        self.commandId = commandId
        self.commandLine = commandLine
        self.timestamp = timestamp
    }
}

public struct TerminalCommandFinishedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Matches the `commandId` from the corresponding `commandExecuted`
    public var commandId: String
    /// Shell exit code. `undefined` if the shell did not report one.
    public var exitCode: Int?
    /// Wall-clock duration of the command in milliseconds, as measured by the
    /// shell integration script on the server side.
    public var durationMs: Int?

    public init(
        type: ActionType,
        commandId: String,
        exitCode: Int? = nil,
        durationMs: Int? = nil
    ) {
        self.type = type
        self.commandId = commandId
        self.exitCode = exitCode
        self.durationMs = durationMs
    }
}

public struct ResourceWatchChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The set of changes in this batch, wrapped for forward compatibility.
    public var changes: AnyCodable

    public init(
        type: ActionType,
        changes: AnyCodable
    ) {
        self.type = type
        self.changes = changes
    }
}

/// Replaces the search's query and restarts the search.
///
/// Keeps {@link SearchState.results} and sets {@link SearchState.lifecycle} to
/// {@link SearchLifecycleStatus.Pending | pending}. The old results stay
/// visible until the host replaces them, so the client does not flash an empty
/// list.
///
/// After the host applies this action, it stops the previous search and drops
/// any of its results that it has not dispatched yet. The host MUST then
/// dispatch {@link SearchResultsChangedAction | `search/resultsChanged`} with
/// `replace: true` before any other search action. The replacement can keep
/// old results that still match the new query, and can be empty. If the new
/// query is not valid,
/// for example because it contains an invalid regular expression, the host
/// replaces the results with an empty list and then changes the lifecycle to
/// {@link SearchLifecycleStatus.Failed | failed}.
///
/// Stability: 1.0 - Early development.
public struct SearchQueryChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The new query.
    public var query: SearchQuery

    public init(
        type: ActionType,
        query: SearchQuery
    ) {
        self.type = type
        self.query = query
    }
}

/// Adds results to {@link SearchState.results}, or replaces them.
///
/// By default, the reducer appends `results`. Set `replace` to `true` to
/// replace every result instead; if {@link SearchState.lifecycle} is
/// {@link SearchLifecycleStatus.Pending | pending}, a replacement also changes
/// it to {@link SearchLifecycleStatus.Running | running}.
///
/// The host MUST dispatch a replacement first after a
/// {@link SearchQueryChangedAction | `search/queryChanged`}. It MAY also
/// replace the results at other times, for example to re-rank them, to remove
/// duplicates, or to update a completed search when a watched file changes.
/// The host MUST NOT dispatch an empty `results` list unless `replace` is
/// `true`.
///
/// Stability: 1.0 - Early development.
public struct SearchResultsChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The results to append, in the order the host found them, or the replacement results.
    public var results: [SearchResult]
    /// When `true`, replaces every result instead of appending.
    public var replace: Bool?

    public init(
        type: ActionType,
        results: [SearchResult],
        replace: Bool? = nil
    ) {
        self.type = type
        self.results = results
        self.replace = replace
    }
}

/// Replaces {@link SearchState.lifecycle}.
///
/// The host dispatches this to complete or fail a search, or to move a
/// completed search back to {@link SearchLifecycleStatus.Running | running} when it
/// searches again, for example after a watched file changes. The host MUST NOT
/// change the lifecycle to {@link SearchLifecycleStatus.Pending | pending}; only
/// {@link SearchQueryChangedAction | `search/queryChanged`} does that.
///
/// Stability: 1.0 - Early development.
public struct SearchLifecycleChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The new lifecycle.
    public var lifecycle: SearchLifecycleState

    public init(
        type: ActionType,
        lifecycle: SearchLifecycleState
    ) {
        self.type = type
        self.lifecycle = lifecycle
    }
}

/// Appends a part to {@link ModelResponseState.parts}, as `chat/responsePart`
/// does for a turn.
///
/// The host adds each markdown and reasoning part before it streams into it
/// with {@link ModelResponseDeltaAction | `modelResponse/delta`} or
/// {@link ModelResponseReasoningAction | `modelResponse/reasoning`}. Part IDs
/// are unique within the response. A tool call is added whole, once its
/// `input` is complete.
///
/// The reducer ignores this action once the lifecycle is
/// {@link ModelResponseLifecycleStatus.Completed | completed} or
/// {@link ModelResponseLifecycleStatus.Failed | failed}.
///
/// Stability: 1.0 - Early development.
public struct ModelResponsePartAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The part to append.
    public var part: ModelAssistantPart

    public init(
        type: ActionType,
        part: ModelAssistantPart
    ) {
        self.type = type
        self.part = part
    }
}

/// Appends text to the markdown part whose `id` is `partId`, as `chat/delta`
/// does for a turn.
///
/// The reducer ignores this action when no markdown part has that ID, and once
/// the lifecycle is {@link ModelResponseLifecycleStatus.Completed | completed}
/// or {@link ModelResponseLifecycleStatus.Failed | failed}.
///
/// Stability: 1.0 - Early development.
public struct ModelResponseDeltaAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Identifier of the markdown part to append to.
    public var partId: String
    /// Text chunk.
    public var content: String

    public init(
        type: ActionType,
        partId: String,
        content: String
    ) {
        self.type = type
        self.partId = partId
        self.content = content
    }
}

/// Appends text to the reasoning part whose `id` is `partId`, and records its
/// timing when given, as `chat/reasoning` does for a turn. An empty `content`
/// updates only the supplied timing fields.
///
/// The reducer ignores this action when no reasoning part has that ID, and once
/// the lifecycle is {@link ModelResponseLifecycleStatus.Completed | completed}
/// or {@link ModelResponseLifecycleStatus.Failed | failed}.
///
/// Stability: 1.0 - Early development.
public struct ModelResponseReasoningAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Identifier of the reasoning part to append to.
    public var partId: String
    /// Reasoning text chunk.
    public var content: String
    /// Producer-recorded ISO 8601 start of the reasoning interval; omitted to preserve the existing value.
    public var startedAt: String?
    /// Final elapsed reasoning time in non-negative integer milliseconds, measured by the producer's clock; omitted to preserve the existing value. Zero is a recorded duration, not unknown.
    public var duration: Int?

    public init(
        type: ActionType,
        partId: String,
        content: String,
        startedAt: String? = nil,
        duration: Int? = nil
    ) {
        self.type = type
        self.partId = partId
        self.content = content
        self.startedAt = startedAt
        self.duration = duration
    }
}

/// Replaces {@link ModelResponseState.lifecycle}.
///
/// The host dispatches this to complete or fail the response.
/// {@link ModelResponseLifecycleStatus.Completed | Completed} and
/// {@link ModelResponseLifecycleStatus.Failed | failed} are final: after either,
/// the host dispatches nothing more on the channel.
///
/// Stability: 1.0 - Early development.
public struct ModelResponseLifecycleChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// The new lifecycle.
    public var lifecycle: ModelResponseLifecycleState

    public init(
        type: ActionType,
        lifecycle: ModelResponseLifecycleState
    ) {
        self.type = type
        self.lifecycle = lifecycle
    }
}

public struct AutomationCreateRequestedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Client-chosen `ahp-automation:` URI that becomes {@link AutomationEntry.resource}.
    public var resource: String
    /// Complete initial {@link AutomationEntry.definition}.
    public var definition: AutomationDefinition

    public init(
        type: ActionType,
        resource: String,
        definition: AutomationDefinition
    ) {
        self.type = type
        self.resource = resource
        self.definition = definition
    }
}

public struct AutomationUpdateRequestedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Target {@link AutomationEntry.resource}.
    public var resource: String
    /// Editable {@link AutomationDefinition} fields to replace.
    public var changes: AutomationDefinitionPatch

    public init(
        type: ActionType,
        resource: String,
        changes: AutomationDefinitionPatch
    ) {
        self.type = type
        self.resource = resource
        self.changes = changes
    }
}

public struct AutomationSetAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Full new or replacement automation state.
    public var automation: AutomationEntry

    public init(
        type: ActionType,
        automation: AutomationEntry
    ) {
        self.type = type
        self.automation = automation
    }
}

public struct AutomationRemovedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// {@link AutomationEntry.resource} to remove.
    public var resource: String

    public init(
        type: ActionType,
        resource: String
    ) {
        self.type = type
        self.resource = resource
    }
}

public struct AutomationRunLifecycleChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Complete replacement {@link AutomationRunState.lifecycle}.
    public var lifecycle: AutomationRunLifecycle

    public init(
        type: ActionType,
        lifecycle: AutomationRunLifecycle
    ) {
        self.type = type
        self.lifecycle = lifecycle
    }
}

public struct AutomationRunSessionSetAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Session URI to append to {@link AutomationRunState.sessions} when not already linked.
    public var session: String

    public init(
        type: ActionType,
        session: String
    ) {
        self.type = type
        self.session = session
    }
}

public struct AutomationRunSessionRemovedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// Entry in {@link AutomationRunState.sessions} to remove.
    public var session: String

    public init(
        type: ActionType,
        session: String
    ) {
        self.type = type
        self.session = session
    }
}

public struct AutomationRunPrimarySessionChangedAction: Codable, Sendable, Equatable {
    public var type: ActionType
    /// New {@link AutomationRunState.primarySession}, or omitted to clear the selection.
    public var primarySession: String?

    public init(
        type: ActionType,
        primarySession: String? = nil
    ) {
        self.type = type
        self.primarySession = primarySession
    }
}

public struct AutomationRunCancelRequestedAction: Codable, Sendable, Equatable {
    public var type: ActionType

    public init(
        type: ActionType
    ) {
        self.type = type
    }
}

// MARK: - Partial Summary Types

public struct PartialChatSummary: Codable, Sendable, Equatable {
    /// Chat URI
    public var resource: String?
    /// Chat title
    public var title: String?
    /// Current chat status (reuses SessionStatus shape)
    public var status: SessionStatus?
    /// Human-readable description of what the chat is currently doing
    public var activity: String?
    /// Last modification timestamp (ISO 8601, e.g. `"2025-03-10T18:42:03.123Z"`)
    public var modifiedAt: String?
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
        resource: String? = nil,
        title: String? = nil,
        status: SessionStatus? = nil,
        activity: String? = nil,
        modifiedAt: String? = nil,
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

// MARK: - StateAction Union

/// Discriminated union of all state actions.
public enum StateAction: Codable, Sendable, Equatable {
    case rootAgentsChanged(RootAgentsChangedAction)
    case rootActiveSessionsChanged(RootActiveSessionsChangedAction)
    case sessionReady(SessionReadyAction)
    case sessionCreationFailed(SessionCreationFailedAction)
    case sessionChatAdded(SessionChatAddedAction)
    case sessionChatRemoved(SessionChatRemovedAction)
    case sessionChatUpdated(SessionChatUpdatedAction)
    case sessionChatsReordered(SessionChatsReorderedAction)
    case sessionDefaultChatChanged(SessionDefaultChatChangedAction)
    case chatTurnStarted(ChatTurnStartedAction)
    case chatDelta(ChatDeltaAction)
    case chatResponsePart(ChatResponsePartAction)
    case chatToolCallStart(ChatToolCallStartAction)
    case chatToolCallDelta(ChatToolCallDeltaAction)
    case chatToolCallReady(ChatToolCallReadyAction)
    case chatToolCallConfirmed(ChatToolCallConfirmedAction)
    case chatToolCallComplete(ChatToolCallCompleteAction)
    case chatToolCallResultConfirmed(ChatToolCallResultConfirmedAction)
    case chatToolCallContentChanged(ChatToolCallContentChangedAction)
    case chatToolCallAuthRequired(ChatToolCallAuthRequiredAction)
    case chatToolCallAuthResolved(ChatToolCallAuthResolvedAction)
    case chatTurnComplete(ChatTurnCompleteAction)
    case chatTurnCancelled(ChatTurnCancelledAction)
    case chatError(ChatErrorAction)
    case chatTurnResume(ChatTurnResumeAction)
    case chatActivityChanged(ChatActivityChangedAction)
    case chatBackgroundWorkSet(ChatBackgroundWorkSetAction)
    case chatBackgroundWorkRemoved(ChatBackgroundWorkRemovedAction)
    case chatMovableChanged(ChatMovableChangedAction)
    case chatChangesetsChanged(ChatChangesetsChangedAction)
    case chatRepositoriesChanged(ChatRepositoriesChangedAction)
    case chatCanvasesChanged(ChatCanvasesChangedAction)
    case canvasStateChanged(CanvasStateChangedAction)
    case sessionTitleChanged(SessionTitleChangedAction)
    case chatUsage(ChatUsageAction)
    case chatReasoning(ChatReasoningAction)
    case sessionIsReadChanged(SessionIsReadChangedAction)
    case sessionIsArchivedChanged(SessionIsArchivedChangedAction)
    case sessionActivityChanged(SessionActivityChangedAction)
    case sessionChangesetsChanged(SessionChangesetsChangedAction)
    case sessionRepositoriesChanged(SessionRepositoriesChangedAction)
    case sessionServerToolsChanged(SessionServerToolsChangedAction)
    case sessionActiveClientSet(SessionActiveClientSetAction)
    case sessionActiveClientRemoved(SessionActiveClientRemovedAction)
    case sessionWorkingDirectorySet(SessionWorkingDirectorySetAction)
    case sessionWorkingDirectoryRemoved(SessionWorkingDirectoryRemovedAction)
    case sessionWorkingDirectoryReplaced(SessionWorkingDirectoryReplacedAction)
    case chatWorkingDirectorySet(ChatWorkingDirectorySetAction)
    case chatWorkingDirectoryRemoved(ChatWorkingDirectoryRemovedAction)
    case sessionInputNeededSet(SessionInputNeededSetAction)
    case sessionInputNeededRemoved(SessionInputNeededRemovedAction)
    case chatPendingMessageSet(ChatPendingMessageSetAction)
    case chatPendingMessageRemoved(ChatPendingMessageRemovedAction)
    case chatQueuedMessagesReordered(ChatQueuedMessagesReorderedAction)
    case chatDraftChanged(ChatDraftChangedAction)
    case chatIsReadChanged(ChatIsReadChangedAction)
    case chatIsArchivedChanged(ChatIsArchivedChangedAction)
    case chatConfigChanged(ChatConfigChangedAction)
    case chatMoved(ChatMovedAction)
    case chatInputRequested(ChatInputRequestedAction)
    case chatInputAnswerChanged(ChatInputAnswerChangedAction)
    case chatInputCompleted(ChatInputCompletedAction)
    case sessionCustomizationsChanged(SessionCustomizationsChangedAction)
    case sessionCustomizationToggled(SessionCustomizationToggledAction)
    case sessionCustomizationUpdated(SessionCustomizationUpdatedAction)
    case sessionCustomizationRemoved(SessionCustomizationRemovedAction)
    case sessionMcpServerStateChanged(SessionMcpServerStateChangedAction)
    case sessionMcpServerStartRequested(SessionMcpServerStartRequestedAction)
    case sessionMcpServerStopRequested(SessionMcpServerStopRequestedAction)
    case sessionMcpServerBackgroundRequested(SessionMcpServerBackgroundRequestedAction)
    case chatTruncated(ChatTruncatedAction)
    case chatTurnsLoaded(ChatTurnsLoadedAction)
    case chatTurnsMaterialized(ChatTurnsMaterializedAction)
    case sessionConfigChanged(SessionConfigChangedAction)
    case sessionMetaChanged(SessionMetaChangedAction)
    case changesetStatusChanged(ChangesetStatusChangedAction)
    case changesetFileSet(ChangesetFileSetAction)
    case changesetFileRemoved(ChangesetFileRemovedAction)
    case changesetFilesReviewChanged(ChangesetFilesReviewChangedAction)
    case changesetContentChanged(ChangesetContentChangedAction)
    case changesetOperationsChanged(ChangesetOperationsChangedAction)
    case changesetOperationStatusChanged(ChangesetOperationStatusChangedAction)
    case changesetCleared(ChangesetClearedAction)
    case annotationsSet(AnnotationsSetAction)
    case annotationsUpdated(AnnotationsUpdatedAction)
    case annotationsRemoved(AnnotationsRemovedAction)
    case annotationsEntrySet(AnnotationsEntrySetAction)
    case annotationsEntryRemoved(AnnotationsEntryRemovedAction)
    case rootTerminalsChanged(RootTerminalsChangedAction)
    case rootConfigChanged(RootConfigChangedAction)
    case rootModelSourceSet(RootModelSourceSetAction)
    case rootModelSourceRemoved(RootModelSourceRemovedAction)
    case rootModelSourceRegisterRequested(RootModelSourceRegisterRequestedAction)
    case terminalData(TerminalDataAction)
    case terminalInput(TerminalInputAction)
    case terminalResized(TerminalResizedAction)
    case terminalClaimed(TerminalClaimedAction)
    case terminalTitleChanged(TerminalTitleChangedAction)
    case terminalCwdChanged(TerminalCwdChangedAction)
    case terminalExited(TerminalExitedAction)
    case terminalCleared(TerminalClearedAction)
    case terminalCommandDetectionAvailable(TerminalCommandDetectionAvailableAction)
    case terminalCommandExecuted(TerminalCommandExecutedAction)
    case terminalCommandFinished(TerminalCommandFinishedAction)
    case resourceWatchChanged(ResourceWatchChangedAction)
    case searchQueryChanged(SearchQueryChangedAction)
    case searchResultsChanged(SearchResultsChangedAction)
    case searchLifecycleChanged(SearchLifecycleChangedAction)
    case modelResponsePart(ModelResponsePartAction)
    case modelResponseDelta(ModelResponseDeltaAction)
    case modelResponseReasoning(ModelResponseReasoningAction)
    case modelResponseLifecycleChanged(ModelResponseLifecycleChangedAction)
    case automationCreateRequested(AutomationCreateRequestedAction)
    case automationUpdateRequested(AutomationUpdateRequestedAction)
    case automationSet(AutomationSetAction)
    case automationRemoved(AutomationRemovedAction)
    case automationRunLifecycleChanged(AutomationRunLifecycleChangedAction)
    case automationRunSessionSet(AutomationRunSessionSetAction)
    case automationRunSessionRemoved(AutomationRunSessionRemovedAction)
    case automationRunPrimarySessionChanged(AutomationRunPrimarySessionChangedAction)
    case automationRunCancelRequested(AutomationRunCancelRequestedAction)
    /// Unknown or future action type; reducers treat this as a no-op.
    /// The raw payload (including its `type` discriminant) is preserved
    /// as an `AnyCodable` so a decode→encode round-trip re-emits it
    /// verbatim for forward-compatibility (mirrors .NET allowUnknown).
    case unknown(AnyCodable)

    private enum TypeKey: String, CodingKey { case type }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: TypeKey.self)
        let type = try container.decode(String.self, forKey: .type)
        switch type {
        case "root/agentsChanged":
            self = .rootAgentsChanged(try RootAgentsChangedAction(from: decoder))
        case "root/activeSessionsChanged":
            self = .rootActiveSessionsChanged(try RootActiveSessionsChangedAction(from: decoder))
        case "session/ready":
            self = .sessionReady(try SessionReadyAction(from: decoder))
        case "session/creationFailed":
            self = .sessionCreationFailed(try SessionCreationFailedAction(from: decoder))
        case "session/chatAdded":
            self = .sessionChatAdded(try SessionChatAddedAction(from: decoder))
        case "session/chatRemoved":
            self = .sessionChatRemoved(try SessionChatRemovedAction(from: decoder))
        case "session/chatUpdated":
            self = .sessionChatUpdated(try SessionChatUpdatedAction(from: decoder))
        case "session/chatsReordered":
            self = .sessionChatsReordered(try SessionChatsReorderedAction(from: decoder))
        case "session/defaultChatChanged":
            self = .sessionDefaultChatChanged(try SessionDefaultChatChangedAction(from: decoder))
        case "chat/turnStarted":
            self = .chatTurnStarted(try ChatTurnStartedAction(from: decoder))
        case "chat/delta":
            self = .chatDelta(try ChatDeltaAction(from: decoder))
        case "chat/responsePart":
            self = .chatResponsePart(try ChatResponsePartAction(from: decoder))
        case "chat/toolCallStart":
            self = .chatToolCallStart(try ChatToolCallStartAction(from: decoder))
        case "chat/toolCallDelta":
            self = .chatToolCallDelta(try ChatToolCallDeltaAction(from: decoder))
        case "chat/toolCallReady":
            self = .chatToolCallReady(try ChatToolCallReadyAction(from: decoder))
        case "chat/toolCallConfirmed":
            self = .chatToolCallConfirmed(try ChatToolCallConfirmedAction(from: decoder))
        case "chat/toolCallComplete":
            self = .chatToolCallComplete(try ChatToolCallCompleteAction(from: decoder))
        case "chat/toolCallResultConfirmed":
            self = .chatToolCallResultConfirmed(try ChatToolCallResultConfirmedAction(from: decoder))
        case "chat/toolCallContentChanged":
            self = .chatToolCallContentChanged(try ChatToolCallContentChangedAction(from: decoder))
        case "chat/toolCallAuthRequired":
            self = .chatToolCallAuthRequired(try ChatToolCallAuthRequiredAction(from: decoder))
        case "chat/toolCallAuthResolved":
            self = .chatToolCallAuthResolved(try ChatToolCallAuthResolvedAction(from: decoder))
        case "chat/turnComplete":
            self = .chatTurnComplete(try ChatTurnCompleteAction(from: decoder))
        case "chat/turnCancelled":
            self = .chatTurnCancelled(try ChatTurnCancelledAction(from: decoder))
        case "chat/error":
            self = .chatError(try ChatErrorAction(from: decoder))
        case "chat/turnResume":
            self = .chatTurnResume(try ChatTurnResumeAction(from: decoder))
        case "chat/activityChanged":
            self = .chatActivityChanged(try ChatActivityChangedAction(from: decoder))
        case "chat/backgroundWorkSet":
            self = .chatBackgroundWorkSet(try ChatBackgroundWorkSetAction(from: decoder))
        case "chat/backgroundWorkRemoved":
            self = .chatBackgroundWorkRemoved(try ChatBackgroundWorkRemovedAction(from: decoder))
        case "chat/movableChanged":
            self = .chatMovableChanged(try ChatMovableChangedAction(from: decoder))
        case "chat/changesetsChanged":
            self = .chatChangesetsChanged(try ChatChangesetsChangedAction(from: decoder))
        case "chat/repositoriesChanged":
            self = .chatRepositoriesChanged(try ChatRepositoriesChangedAction(from: decoder))
        case "chat/canvasesChanged":
            self = .chatCanvasesChanged(try ChatCanvasesChangedAction(from: decoder))
        case "canvas/stateChanged":
            self = .canvasStateChanged(try CanvasStateChangedAction(from: decoder))
        case "session/titleChanged":
            self = .sessionTitleChanged(try SessionTitleChangedAction(from: decoder))
        case "chat/usage":
            self = .chatUsage(try ChatUsageAction(from: decoder))
        case "chat/reasoning":
            self = .chatReasoning(try ChatReasoningAction(from: decoder))
        case "session/isReadChanged":
            self = .sessionIsReadChanged(try SessionIsReadChangedAction(from: decoder))
        case "session/isArchivedChanged":
            self = .sessionIsArchivedChanged(try SessionIsArchivedChangedAction(from: decoder))
        case "session/activityChanged":
            self = .sessionActivityChanged(try SessionActivityChangedAction(from: decoder))
        case "session/changesetsChanged":
            self = .sessionChangesetsChanged(try SessionChangesetsChangedAction(from: decoder))
        case "session/repositoriesChanged":
            self = .sessionRepositoriesChanged(try SessionRepositoriesChangedAction(from: decoder))
        case "session/serverToolsChanged":
            self = .sessionServerToolsChanged(try SessionServerToolsChangedAction(from: decoder))
        case "session/activeClientSet":
            self = .sessionActiveClientSet(try SessionActiveClientSetAction(from: decoder))
        case "session/activeClientRemoved":
            self = .sessionActiveClientRemoved(try SessionActiveClientRemovedAction(from: decoder))
        case "session/workingDirectorySet":
            self = .sessionWorkingDirectorySet(try SessionWorkingDirectorySetAction(from: decoder))
        case "session/workingDirectoryRemoved":
            self = .sessionWorkingDirectoryRemoved(try SessionWorkingDirectoryRemovedAction(from: decoder))
        case "session/workingDirectoryReplaced":
            self = .sessionWorkingDirectoryReplaced(try SessionWorkingDirectoryReplacedAction(from: decoder))
        case "chat/workingDirectorySet":
            self = .chatWorkingDirectorySet(try ChatWorkingDirectorySetAction(from: decoder))
        case "chat/workingDirectoryRemoved":
            self = .chatWorkingDirectoryRemoved(try ChatWorkingDirectoryRemovedAction(from: decoder))
        case "session/inputNeededSet":
            self = .sessionInputNeededSet(try SessionInputNeededSetAction(from: decoder))
        case "session/inputNeededRemoved":
            self = .sessionInputNeededRemoved(try SessionInputNeededRemovedAction(from: decoder))
        case "chat/pendingMessageSet":
            self = .chatPendingMessageSet(try ChatPendingMessageSetAction(from: decoder))
        case "chat/pendingMessageRemoved":
            self = .chatPendingMessageRemoved(try ChatPendingMessageRemovedAction(from: decoder))
        case "chat/queuedMessagesReordered":
            self = .chatQueuedMessagesReordered(try ChatQueuedMessagesReorderedAction(from: decoder))
        case "chat/draftChanged":
            self = .chatDraftChanged(try ChatDraftChangedAction(from: decoder))
        case "chat/isReadChanged":
            self = .chatIsReadChanged(try ChatIsReadChangedAction(from: decoder))
        case "chat/isArchivedChanged":
            self = .chatIsArchivedChanged(try ChatIsArchivedChangedAction(from: decoder))
        case "chat/configChanged":
            self = .chatConfigChanged(try ChatConfigChangedAction(from: decoder))
        case "chat/moved":
            self = .chatMoved(try ChatMovedAction(from: decoder))
        case "chat/inputRequested":
            self = .chatInputRequested(try ChatInputRequestedAction(from: decoder))
        case "chat/inputAnswerChanged":
            self = .chatInputAnswerChanged(try ChatInputAnswerChangedAction(from: decoder))
        case "chat/inputCompleted":
            self = .chatInputCompleted(try ChatInputCompletedAction(from: decoder))
        case "session/customizationsChanged":
            self = .sessionCustomizationsChanged(try SessionCustomizationsChangedAction(from: decoder))
        case "session/customizationToggled":
            self = .sessionCustomizationToggled(try SessionCustomizationToggledAction(from: decoder))
        case "session/customizationUpdated":
            self = .sessionCustomizationUpdated(try SessionCustomizationUpdatedAction(from: decoder))
        case "session/customizationRemoved":
            self = .sessionCustomizationRemoved(try SessionCustomizationRemovedAction(from: decoder))
        case "session/mcpServerStateChanged":
            self = .sessionMcpServerStateChanged(try SessionMcpServerStateChangedAction(from: decoder))
        case "session/mcpServerStartRequested":
            self = .sessionMcpServerStartRequested(try SessionMcpServerStartRequestedAction(from: decoder))
        case "session/mcpServerStopRequested":
            self = .sessionMcpServerStopRequested(try SessionMcpServerStopRequestedAction(from: decoder))
        case "session/mcpServerBackgroundRequested":
            self = .sessionMcpServerBackgroundRequested(try SessionMcpServerBackgroundRequestedAction(from: decoder))
        case "chat/truncated":
            self = .chatTruncated(try ChatTruncatedAction(from: decoder))
        case "chat/turnsLoaded":
            self = .chatTurnsLoaded(try ChatTurnsLoadedAction(from: decoder))
        case "chat/turnsMaterialized":
            self = .chatTurnsMaterialized(try ChatTurnsMaterializedAction(from: decoder))
        case "session/configChanged":
            self = .sessionConfigChanged(try SessionConfigChangedAction(from: decoder))
        case "session/metaChanged":
            self = .sessionMetaChanged(try SessionMetaChangedAction(from: decoder))
        case "changeset/statusChanged":
            self = .changesetStatusChanged(try ChangesetStatusChangedAction(from: decoder))
        case "changeset/fileSet":
            self = .changesetFileSet(try ChangesetFileSetAction(from: decoder))
        case "changeset/fileRemoved":
            self = .changesetFileRemoved(try ChangesetFileRemovedAction(from: decoder))
        case "changeset/filesReviewChanged":
            self = .changesetFilesReviewChanged(try ChangesetFilesReviewChangedAction(from: decoder))
        case "changeset/contentChanged":
            self = .changesetContentChanged(try ChangesetContentChangedAction(from: decoder))
        case "changeset/operationsChanged":
            self = .changesetOperationsChanged(try ChangesetOperationsChangedAction(from: decoder))
        case "changeset/operationStatusChanged":
            self = .changesetOperationStatusChanged(try ChangesetOperationStatusChangedAction(from: decoder))
        case "changeset/cleared":
            self = .changesetCleared(try ChangesetClearedAction(from: decoder))
        case "annotations/set":
            self = .annotationsSet(try AnnotationsSetAction(from: decoder))
        case "annotations/updated":
            self = .annotationsUpdated(try AnnotationsUpdatedAction(from: decoder))
        case "annotations/removed":
            self = .annotationsRemoved(try AnnotationsRemovedAction(from: decoder))
        case "annotations/entrySet":
            self = .annotationsEntrySet(try AnnotationsEntrySetAction(from: decoder))
        case "annotations/entryRemoved":
            self = .annotationsEntryRemoved(try AnnotationsEntryRemovedAction(from: decoder))
        case "root/terminalsChanged":
            self = .rootTerminalsChanged(try RootTerminalsChangedAction(from: decoder))
        case "root/configChanged":
            self = .rootConfigChanged(try RootConfigChangedAction(from: decoder))
        case "root/modelSourceSet":
            self = .rootModelSourceSet(try RootModelSourceSetAction(from: decoder))
        case "root/modelSourceRemoved":
            self = .rootModelSourceRemoved(try RootModelSourceRemovedAction(from: decoder))
        case "root/modelSourceRegisterRequested":
            self = .rootModelSourceRegisterRequested(try RootModelSourceRegisterRequestedAction(from: decoder))
        case "terminal/data":
            self = .terminalData(try TerminalDataAction(from: decoder))
        case "terminal/input":
            self = .terminalInput(try TerminalInputAction(from: decoder))
        case "terminal/resized":
            self = .terminalResized(try TerminalResizedAction(from: decoder))
        case "terminal/claimed":
            self = .terminalClaimed(try TerminalClaimedAction(from: decoder))
        case "terminal/titleChanged":
            self = .terminalTitleChanged(try TerminalTitleChangedAction(from: decoder))
        case "terminal/cwdChanged":
            self = .terminalCwdChanged(try TerminalCwdChangedAction(from: decoder))
        case "terminal/exited":
            self = .terminalExited(try TerminalExitedAction(from: decoder))
        case "terminal/cleared":
            self = .terminalCleared(try TerminalClearedAction(from: decoder))
        case "terminal/commandDetectionAvailable":
            self = .terminalCommandDetectionAvailable(try TerminalCommandDetectionAvailableAction(from: decoder))
        case "terminal/commandExecuted":
            self = .terminalCommandExecuted(try TerminalCommandExecutedAction(from: decoder))
        case "terminal/commandFinished":
            self = .terminalCommandFinished(try TerminalCommandFinishedAction(from: decoder))
        case "resourceWatch/changed":
            self = .resourceWatchChanged(try ResourceWatchChangedAction(from: decoder))
        case "search/queryChanged":
            self = .searchQueryChanged(try SearchQueryChangedAction(from: decoder))
        case "search/resultsChanged":
            self = .searchResultsChanged(try SearchResultsChangedAction(from: decoder))
        case "search/lifecycleChanged":
            self = .searchLifecycleChanged(try SearchLifecycleChangedAction(from: decoder))
        case "modelResponse/part":
            self = .modelResponsePart(try ModelResponsePartAction(from: decoder))
        case "modelResponse/delta":
            self = .modelResponseDelta(try ModelResponseDeltaAction(from: decoder))
        case "modelResponse/reasoning":
            self = .modelResponseReasoning(try ModelResponseReasoningAction(from: decoder))
        case "modelResponse/lifecycleChanged":
            self = .modelResponseLifecycleChanged(try ModelResponseLifecycleChangedAction(from: decoder))
        case "automation/createRequested":
            self = .automationCreateRequested(try AutomationCreateRequestedAction(from: decoder))
        case "automation/updateRequested":
            self = .automationUpdateRequested(try AutomationUpdateRequestedAction(from: decoder))
        case "automation/set":
            self = .automationSet(try AutomationSetAction(from: decoder))
        case "automation/removed":
            self = .automationRemoved(try AutomationRemovedAction(from: decoder))
        case "automationRun/lifecycleChanged":
            self = .automationRunLifecycleChanged(try AutomationRunLifecycleChangedAction(from: decoder))
        case "automationRun/sessionSet":
            self = .automationRunSessionSet(try AutomationRunSessionSetAction(from: decoder))
        case "automationRun/sessionRemoved":
            self = .automationRunSessionRemoved(try AutomationRunSessionRemovedAction(from: decoder))
        case "automationRun/primarySessionChanged":
            self = .automationRunPrimarySessionChanged(try AutomationRunPrimarySessionChangedAction(from: decoder))
        case "automationRun/cancelRequested":
            self = .automationRunCancelRequested(try AutomationRunCancelRequestedAction(from: decoder))
        default:
            self = .unknown(try AnyCodable(from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case .rootAgentsChanged(let v): try v.encode(to: encoder)
        case .rootActiveSessionsChanged(let v): try v.encode(to: encoder)
        case .sessionReady(let v): try v.encode(to: encoder)
        case .sessionCreationFailed(let v): try v.encode(to: encoder)
        case .sessionChatAdded(let v): try v.encode(to: encoder)
        case .sessionChatRemoved(let v): try v.encode(to: encoder)
        case .sessionChatUpdated(let v): try v.encode(to: encoder)
        case .sessionChatsReordered(let v): try v.encode(to: encoder)
        case .sessionDefaultChatChanged(let v): try v.encode(to: encoder)
        case .chatTurnStarted(let v): try v.encode(to: encoder)
        case .chatDelta(let v): try v.encode(to: encoder)
        case .chatResponsePart(let v): try v.encode(to: encoder)
        case .chatToolCallStart(let v): try v.encode(to: encoder)
        case .chatToolCallDelta(let v): try v.encode(to: encoder)
        case .chatToolCallReady(let v): try v.encode(to: encoder)
        case .chatToolCallConfirmed(let v): try v.encode(to: encoder)
        case .chatToolCallComplete(let v): try v.encode(to: encoder)
        case .chatToolCallResultConfirmed(let v): try v.encode(to: encoder)
        case .chatToolCallContentChanged(let v): try v.encode(to: encoder)
        case .chatToolCallAuthRequired(let v): try v.encode(to: encoder)
        case .chatToolCallAuthResolved(let v): try v.encode(to: encoder)
        case .chatTurnComplete(let v): try v.encode(to: encoder)
        case .chatTurnCancelled(let v): try v.encode(to: encoder)
        case .chatError(let v): try v.encode(to: encoder)
        case .chatTurnResume(let v): try v.encode(to: encoder)
        case .chatActivityChanged(let v): try v.encode(to: encoder)
        case .chatBackgroundWorkSet(let v): try v.encode(to: encoder)
        case .chatBackgroundWorkRemoved(let v): try v.encode(to: encoder)
        case .chatMovableChanged(let v): try v.encode(to: encoder)
        case .chatChangesetsChanged(let v): try v.encode(to: encoder)
        case .chatRepositoriesChanged(let v): try v.encode(to: encoder)
        case .chatCanvasesChanged(let v): try v.encode(to: encoder)
        case .canvasStateChanged(let v): try v.encode(to: encoder)
        case .sessionTitleChanged(let v): try v.encode(to: encoder)
        case .chatUsage(let v): try v.encode(to: encoder)
        case .chatReasoning(let v): try v.encode(to: encoder)
        case .sessionIsReadChanged(let v): try v.encode(to: encoder)
        case .sessionIsArchivedChanged(let v): try v.encode(to: encoder)
        case .sessionActivityChanged(let v): try v.encode(to: encoder)
        case .sessionChangesetsChanged(let v): try v.encode(to: encoder)
        case .sessionRepositoriesChanged(let v): try v.encode(to: encoder)
        case .sessionServerToolsChanged(let v): try v.encode(to: encoder)
        case .sessionActiveClientSet(let v): try v.encode(to: encoder)
        case .sessionActiveClientRemoved(let v): try v.encode(to: encoder)
        case .sessionWorkingDirectorySet(let v): try v.encode(to: encoder)
        case .sessionWorkingDirectoryRemoved(let v): try v.encode(to: encoder)
        case .sessionWorkingDirectoryReplaced(let v): try v.encode(to: encoder)
        case .chatWorkingDirectorySet(let v): try v.encode(to: encoder)
        case .chatWorkingDirectoryRemoved(let v): try v.encode(to: encoder)
        case .sessionInputNeededSet(let v): try v.encode(to: encoder)
        case .sessionInputNeededRemoved(let v): try v.encode(to: encoder)
        case .chatPendingMessageSet(let v): try v.encode(to: encoder)
        case .chatPendingMessageRemoved(let v): try v.encode(to: encoder)
        case .chatQueuedMessagesReordered(let v): try v.encode(to: encoder)
        case .chatDraftChanged(let v): try v.encode(to: encoder)
        case .chatIsReadChanged(let v): try v.encode(to: encoder)
        case .chatIsArchivedChanged(let v): try v.encode(to: encoder)
        case .chatConfigChanged(let v): try v.encode(to: encoder)
        case .chatMoved(let v): try v.encode(to: encoder)
        case .chatInputRequested(let v): try v.encode(to: encoder)
        case .chatInputAnswerChanged(let v): try v.encode(to: encoder)
        case .chatInputCompleted(let v): try v.encode(to: encoder)
        case .sessionCustomizationsChanged(let v): try v.encode(to: encoder)
        case .sessionCustomizationToggled(let v): try v.encode(to: encoder)
        case .sessionCustomizationUpdated(let v): try v.encode(to: encoder)
        case .sessionCustomizationRemoved(let v): try v.encode(to: encoder)
        case .sessionMcpServerStateChanged(let v): try v.encode(to: encoder)
        case .sessionMcpServerStartRequested(let v): try v.encode(to: encoder)
        case .sessionMcpServerStopRequested(let v): try v.encode(to: encoder)
        case .sessionMcpServerBackgroundRequested(let v): try v.encode(to: encoder)
        case .chatTruncated(let v): try v.encode(to: encoder)
        case .chatTurnsLoaded(let v): try v.encode(to: encoder)
        case .chatTurnsMaterialized(let v): try v.encode(to: encoder)
        case .sessionConfigChanged(let v): try v.encode(to: encoder)
        case .sessionMetaChanged(let v): try v.encode(to: encoder)
        case .changesetStatusChanged(let v): try v.encode(to: encoder)
        case .changesetFileSet(let v): try v.encode(to: encoder)
        case .changesetFileRemoved(let v): try v.encode(to: encoder)
        case .changesetFilesReviewChanged(let v): try v.encode(to: encoder)
        case .changesetContentChanged(let v): try v.encode(to: encoder)
        case .changesetOperationsChanged(let v): try v.encode(to: encoder)
        case .changesetOperationStatusChanged(let v): try v.encode(to: encoder)
        case .changesetCleared(let v): try v.encode(to: encoder)
        case .annotationsSet(let v): try v.encode(to: encoder)
        case .annotationsUpdated(let v): try v.encode(to: encoder)
        case .annotationsRemoved(let v): try v.encode(to: encoder)
        case .annotationsEntrySet(let v): try v.encode(to: encoder)
        case .annotationsEntryRemoved(let v): try v.encode(to: encoder)
        case .rootTerminalsChanged(let v): try v.encode(to: encoder)
        case .rootConfigChanged(let v): try v.encode(to: encoder)
        case .rootModelSourceSet(let v): try v.encode(to: encoder)
        case .rootModelSourceRemoved(let v): try v.encode(to: encoder)
        case .rootModelSourceRegisterRequested(let v): try v.encode(to: encoder)
        case .terminalData(let v): try v.encode(to: encoder)
        case .terminalInput(let v): try v.encode(to: encoder)
        case .terminalResized(let v): try v.encode(to: encoder)
        case .terminalClaimed(let v): try v.encode(to: encoder)
        case .terminalTitleChanged(let v): try v.encode(to: encoder)
        case .terminalCwdChanged(let v): try v.encode(to: encoder)
        case .terminalExited(let v): try v.encode(to: encoder)
        case .terminalCleared(let v): try v.encode(to: encoder)
        case .terminalCommandDetectionAvailable(let v): try v.encode(to: encoder)
        case .terminalCommandExecuted(let v): try v.encode(to: encoder)
        case .terminalCommandFinished(let v): try v.encode(to: encoder)
        case .resourceWatchChanged(let v): try v.encode(to: encoder)
        case .searchQueryChanged(let v): try v.encode(to: encoder)
        case .searchResultsChanged(let v): try v.encode(to: encoder)
        case .searchLifecycleChanged(let v): try v.encode(to: encoder)
        case .modelResponsePart(let v): try v.encode(to: encoder)
        case .modelResponseDelta(let v): try v.encode(to: encoder)
        case .modelResponseReasoning(let v): try v.encode(to: encoder)
        case .modelResponseLifecycleChanged(let v): try v.encode(to: encoder)
        case .automationCreateRequested(let v): try v.encode(to: encoder)
        case .automationUpdateRequested(let v): try v.encode(to: encoder)
        case .automationSet(let v): try v.encode(to: encoder)
        case .automationRemoved(let v): try v.encode(to: encoder)
        case .automationRunLifecycleChanged(let v): try v.encode(to: encoder)
        case .automationRunSessionSet(let v): try v.encode(to: encoder)
        case .automationRunSessionRemoved(let v): try v.encode(to: encoder)
        case .automationRunPrimarySessionChanged(let v): try v.encode(to: encoder)
        case .automationRunCancelRequested(let v): try v.encode(to: encoder)
        case .unknown(let value): try value.encode(to: encoder)
        }
    }
}
