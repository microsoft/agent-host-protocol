// Generated from types/*.ts — do not edit

package com.microsoft.agenthostprotocol.generated

import kotlinx.serialization.KSerializer
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.descriptors.PrimitiveKind
import kotlinx.serialization.descriptors.PrimitiveSerialDescriptor
import kotlinx.serialization.descriptors.SerialDescriptor
import kotlinx.serialization.descriptors.buildClassSerialDescriptor
import kotlinx.serialization.encoding.Decoder
import kotlinx.serialization.encoding.Encoder
import kotlinx.serialization.json.JsonDecoder
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonEncoder
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.contentOrNull

// ─── ActionType ─────────────────────────────────────────────────────────────

/**
 * Discriminant values for all state actions.
 */
@Serializable(with = ActionTypeSerializer::class)
@JvmInline
value class ActionType(val rawValue: String) {
    companion object {
        val ROOT_AGENTS_CHANGED: ActionType = ActionType("root/agentsChanged")
        val ROOT_ACTIVE_SESSIONS_CHANGED: ActionType = ActionType("root/activeSessionsChanged")
        val SESSION_READY: ActionType = ActionType("session/ready")
        val SESSION_CREATION_FAILED: ActionType = ActionType("session/creationFailed")
        val SESSION_CHAT_ADDED: ActionType = ActionType("session/chatAdded")
        val SESSION_CHAT_REMOVED: ActionType = ActionType("session/chatRemoved")
        val SESSION_CHAT_UPDATED: ActionType = ActionType("session/chatUpdated")
        val SESSION_CHATS_REORDERED: ActionType = ActionType("session/chatsReordered")
        val SESSION_DEFAULT_CHAT_CHANGED: ActionType = ActionType("session/defaultChatChanged")
        val CHAT_TURN_STARTED: ActionType = ActionType("chat/turnStarted")
        val CHAT_DELTA: ActionType = ActionType("chat/delta")
        val CHAT_RESPONSE_PART: ActionType = ActionType("chat/responsePart")
        val CHAT_TOOL_CALL_START: ActionType = ActionType("chat/toolCallStart")
        val CHAT_TOOL_CALL_DELTA: ActionType = ActionType("chat/toolCallDelta")
        val CHAT_TOOL_CALL_READY: ActionType = ActionType("chat/toolCallReady")
        val CHAT_TOOL_CALL_CONFIRMED: ActionType = ActionType("chat/toolCallConfirmed")
        val CHAT_TOOL_CALL_COMPLETE: ActionType = ActionType("chat/toolCallComplete")
        val CHAT_TOOL_CALL_RESULT_CONFIRMED: ActionType = ActionType("chat/toolCallResultConfirmed")
        val CHAT_TOOL_CALL_CONTENT_CHANGED: ActionType = ActionType("chat/toolCallContentChanged")
        val CHAT_TOOL_CALL_AUTH_REQUIRED: ActionType = ActionType("chat/toolCallAuthRequired")
        val CHAT_TOOL_CALL_AUTH_RESOLVED: ActionType = ActionType("chat/toolCallAuthResolved")
        val CHAT_TURN_COMPLETE: ActionType = ActionType("chat/turnComplete")
        val CHAT_TURN_CANCELLED: ActionType = ActionType("chat/turnCancelled")
        val CHAT_ERROR: ActionType = ActionType("chat/error")
        val CHAT_TURN_RESUME: ActionType = ActionType("chat/turnResume")
        val CHAT_ACTIVITY_CHANGED: ActionType = ActionType("chat/activityChanged")
        val CHAT_BACKGROUND_WORK_SET: ActionType = ActionType("chat/backgroundWorkSet")
        val CHAT_BACKGROUND_WORK_REMOVED: ActionType = ActionType("chat/backgroundWorkRemoved")
        val CHAT_MOVABLE_CHANGED: ActionType = ActionType("chat/movableChanged")
        val CHAT_CHANGESETS_CHANGED: ActionType = ActionType("chat/changesetsChanged")
        val CHAT_REPOSITORIES_CHANGED: ActionType = ActionType("chat/repositoriesChanged")
        val CHAT_CANVASES_CHANGED: ActionType = ActionType("chat/canvasesChanged")
        val CANVAS_STATE_CHANGED: ActionType = ActionType("canvas/stateChanged")
        val CHAT_WORKING_DIRECTORY_SET: ActionType = ActionType("chat/workingDirectorySet")
        val CHAT_WORKING_DIRECTORY_REMOVED: ActionType = ActionType("chat/workingDirectoryRemoved")
        val SESSION_TITLE_CHANGED: ActionType = ActionType("session/titleChanged")
        val CHAT_USAGE: ActionType = ActionType("chat/usage")
        val CHAT_REASONING: ActionType = ActionType("chat/reasoning")
        val SESSION_SERVER_TOOLS_CHANGED: ActionType = ActionType("session/serverToolsChanged")
        val SESSION_ACTIVE_CLIENT_SET: ActionType = ActionType("session/activeClientSet")
        val SESSION_ACTIVE_CLIENT_REMOVED: ActionType = ActionType("session/activeClientRemoved")
        val SESSION_WORKING_DIRECTORY_SET: ActionType = ActionType("session/workingDirectorySet")
        val SESSION_WORKING_DIRECTORY_REMOVED: ActionType = ActionType("session/workingDirectoryRemoved")
        val SESSION_WORKING_DIRECTORY_REPLACED: ActionType = ActionType("session/workingDirectoryReplaced")
        val SESSION_INPUT_NEEDED_SET: ActionType = ActionType("session/inputNeededSet")
        val SESSION_INPUT_NEEDED_REMOVED: ActionType = ActionType("session/inputNeededRemoved")
        val CHAT_PENDING_MESSAGE_SET: ActionType = ActionType("chat/pendingMessageSet")
        val CHAT_PENDING_MESSAGE_REMOVED: ActionType = ActionType("chat/pendingMessageRemoved")
        val CHAT_QUEUED_MESSAGES_REORDERED: ActionType = ActionType("chat/queuedMessagesReordered")
        val CHAT_DRAFT_CHANGED: ActionType = ActionType("chat/draftChanged")
        val CHAT_IS_READ_CHANGED: ActionType = ActionType("chat/isReadChanged")
        val CHAT_IS_ARCHIVED_CHANGED: ActionType = ActionType("chat/isArchivedChanged")
        val CHAT_CONFIG_CHANGED: ActionType = ActionType("chat/configChanged")
        val CHAT_MOVED: ActionType = ActionType("chat/moved")
        val CHAT_INPUT_REQUESTED: ActionType = ActionType("chat/inputRequested")
        val CHAT_INPUT_ANSWER_CHANGED: ActionType = ActionType("chat/inputAnswerChanged")
        val CHAT_INPUT_COMPLETED: ActionType = ActionType("chat/inputCompleted")
        val SESSION_CUSTOMIZATIONS_CHANGED: ActionType = ActionType("session/customizationsChanged")
        val SESSION_CUSTOMIZATION_TOGGLED: ActionType = ActionType("session/customizationToggled")
        val SESSION_CUSTOMIZATION_UPDATED: ActionType = ActionType("session/customizationUpdated")
        val SESSION_CUSTOMIZATION_REMOVED: ActionType = ActionType("session/customizationRemoved")
        val SESSION_MCP_SERVER_STATE_CHANGED: ActionType = ActionType("session/mcpServerStateChanged")
        val SESSION_MCP_SERVER_START_REQUESTED: ActionType = ActionType("session/mcpServerStartRequested")
        val SESSION_MCP_SERVER_STOP_REQUESTED: ActionType = ActionType("session/mcpServerStopRequested")
        val SESSION_MCP_SERVER_BACKGROUND_REQUESTED: ActionType = ActionType("session/mcpServerBackgroundRequested")
        val CHAT_TRUNCATED: ActionType = ActionType("chat/truncated")
        val CHAT_TURNS_LOADED: ActionType = ActionType("chat/turnsLoaded")
        val CHAT_TURNS_MATERIALIZED: ActionType = ActionType("chat/turnsMaterialized")
        val SESSION_IS_READ_CHANGED: ActionType = ActionType("session/isReadChanged")
        val SESSION_IS_ARCHIVED_CHANGED: ActionType = ActionType("session/isArchivedChanged")
        val SESSION_ACTIVITY_CHANGED: ActionType = ActionType("session/activityChanged")
        val SESSION_CHANGESETS_CHANGED: ActionType = ActionType("session/changesetsChanged")
        val SESSION_REPOSITORIES_CHANGED: ActionType = ActionType("session/repositoriesChanged")
        val SESSION_CONFIG_CHANGED: ActionType = ActionType("session/configChanged")
        val SESSION_META_CHANGED: ActionType = ActionType("session/metaChanged")
        val CHANGESET_STATUS_CHANGED: ActionType = ActionType("changeset/statusChanged")
        val CHANGESET_FILE_SET: ActionType = ActionType("changeset/fileSet")
        val CHANGESET_FILE_REMOVED: ActionType = ActionType("changeset/fileRemoved")
        val CHANGESET_FILES_REVIEW_CHANGED: ActionType = ActionType("changeset/filesReviewChanged")
        val CHANGESET_CONTENT_CHANGED: ActionType = ActionType("changeset/contentChanged")
        val CHANGESET_OPERATIONS_CHANGED: ActionType = ActionType("changeset/operationsChanged")
        val CHANGESET_OPERATION_STATUS_CHANGED: ActionType = ActionType("changeset/operationStatusChanged")
        val CHANGESET_CLEARED: ActionType = ActionType("changeset/cleared")
        val ANNOTATIONS_SET: ActionType = ActionType("annotations/set")
        val ANNOTATIONS_UPDATED: ActionType = ActionType("annotations/updated")
        val ANNOTATIONS_REMOVED: ActionType = ActionType("annotations/removed")
        val ANNOTATIONS_ENTRY_SET: ActionType = ActionType("annotations/entrySet")
        val ANNOTATIONS_ENTRY_REMOVED: ActionType = ActionType("annotations/entryRemoved")
        val ROOT_TERMINALS_CHANGED: ActionType = ActionType("root/terminalsChanged")
        val ROOT_CONFIG_CHANGED: ActionType = ActionType("root/configChanged")
        val ROOT_MODEL_SOURCE_REGISTER_REQUESTED: ActionType = ActionType("root/modelSourceRegisterRequested")
        val ROOT_MODEL_SOURCE_SET: ActionType = ActionType("root/modelSourceSet")
        val ROOT_MODEL_SOURCE_REMOVED: ActionType = ActionType("root/modelSourceRemoved")
        val TERMINAL_DATA: ActionType = ActionType("terminal/data")
        val TERMINAL_INPUT: ActionType = ActionType("terminal/input")
        val TERMINAL_RESIZED: ActionType = ActionType("terminal/resized")
        val TERMINAL_CLAIMED: ActionType = ActionType("terminal/claimed")
        val TERMINAL_TITLE_CHANGED: ActionType = ActionType("terminal/titleChanged")
        val TERMINAL_CWD_CHANGED: ActionType = ActionType("terminal/cwdChanged")
        val TERMINAL_EXITED: ActionType = ActionType("terminal/exited")
        val TERMINAL_CLEARED: ActionType = ActionType("terminal/cleared")
        val TERMINAL_COMMAND_DETECTION_AVAILABLE: ActionType = ActionType("terminal/commandDetectionAvailable")
        val TERMINAL_COMMAND_EXECUTED: ActionType = ActionType("terminal/commandExecuted")
        val TERMINAL_COMMAND_FINISHED: ActionType = ActionType("terminal/commandFinished")
        val RESOURCE_WATCH_CHANGED: ActionType = ActionType("resourceWatch/changed")
        val SEARCH_QUERY_CHANGED: ActionType = ActionType("search/queryChanged")
        val SEARCH_RESULTS_CHANGED: ActionType = ActionType("search/resultsChanged")
        val SEARCH_LIFECYCLE_CHANGED: ActionType = ActionType("search/lifecycleChanged")
        val MODEL_RESPONSE_PART: ActionType = ActionType("modelResponse/part")
        val MODEL_RESPONSE_DELTA: ActionType = ActionType("modelResponse/delta")
        val MODEL_RESPONSE_REASONING: ActionType = ActionType("modelResponse/reasoning")
        val MODEL_RESPONSE_LIFECYCLE_CHANGED: ActionType = ActionType("modelResponse/lifecycleChanged")
        val AUTOMATION_CREATE_REQUESTED: ActionType = ActionType("automation/createRequested")
        val AUTOMATION_UPDATE_REQUESTED: ActionType = ActionType("automation/updateRequested")
        val AUTOMATION_SET: ActionType = ActionType("automation/set")
        val AUTOMATION_REMOVED: ActionType = ActionType("automation/removed")
        val AUTOMATION_RUN_LIFECYCLE_CHANGED: ActionType = ActionType("automationRun/lifecycleChanged")
        val AUTOMATION_RUN_SESSION_SET: ActionType = ActionType("automationRun/sessionSet")
        val AUTOMATION_RUN_SESSION_REMOVED: ActionType = ActionType("automationRun/sessionRemoved")
        val AUTOMATION_RUN_PRIMARY_SESSION_CHANGED: ActionType = ActionType("automationRun/primarySessionChanged")
        val AUTOMATION_RUN_CANCEL_REQUESTED: ActionType = ActionType("automationRun/cancelRequested")
    }
}

internal object ActionTypeSerializer : KSerializer<ActionType> {
    override val descriptor: SerialDescriptor =
        PrimitiveSerialDescriptor("ActionType", PrimitiveKind.STRING)
    override fun serialize(encoder: Encoder, value: ActionType) {
        encoder.encodeString(value.rawValue)
    }
    override fun deserialize(decoder: Decoder): ActionType =
        ActionType(decoder.decodeString())
}

// ─── Action Infrastructure ──────────────────────────────────────────────────

@Serializable
data class ActionOrigin(
    val clientId: String,
    val clientSeq: Long
)

@Serializable
data class ActionEnvelope(
    /**
     * Channel URI this action belongs to.
     */
    val channel: String,
    val action: StateAction,
    val serverSeq: Long,
    val origin: ActionOrigin? = null,
    val rejectionReason: String? = null
)

// ─── Action Types ───────────────────────────────────────────────────────────

@Serializable
data class RootAgentsChangedAction(
    val type: ActionType,
    /**
     * Updated agent list
     */
    val agents: List<AgentInfo>
)

@Serializable
data class RootActiveSessionsChangedAction(
    val type: ActionType,
    /**
     * Current count of active sessions
     */
    val activeSessions: Long
)

@Serializable
data class SessionReadyAction(
    val type: ActionType
)

@Serializable
data class SessionCreationFailedAction(
    val type: ActionType,
    /**
     * Error details
     */
    val error: ErrorInfo
)

@Serializable
data class SessionChatAddedAction(
    val type: ActionType,
    /**
     * The full summary of the newly added (or upserted) chat.
     */
    val summary: ChatSummary
)

@Serializable
data class SessionChatRemovedAction(
    val type: ActionType,
    /**
     * The URI of the chat to remove.
     */
    val chat: String
)

@Serializable
data class SessionChatUpdatedAction(
    val type: ActionType,
    /**
     * The URI of the chat whose summary changed.
     */
    val chat: String,
    /**
     * Mutable summary fields that changed; omitted fields are unchanged.
     *
     * `resource` is an identity field and never changes. `provider` is reported
     * relative to the owning session and changes only when the chat moves to
     * another session, which republishes the whole summary through
     * `session/chatAdded`. Senders MUST omit both fields here; receivers SHOULD
     * ignore them if present.
     */
    val changes: PartialChatSummary
)

@Serializable
data class SessionChatsReorderedAction(
    val type: ActionType,
    /**
     * Every chat URI in authoritative catalog order.
     */
    val chats: List<String>
)

@Serializable
data class SessionDefaultChatChangedAction(
    val type: ActionType,
    /**
     * New default chat URI, or `undefined` to clear the hint.
     */
    val defaultChat: String? = null
)

@Serializable
data class ChatTurnStartedAction(
    val type: ActionType,
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * ISO 8601 timestamp when this turn started.
     */
    val startedAt: String,
    /**
     * The new message
     */
    val message: Message,
    /**
     * If this turn consumes a pending message, its ID. Removes the matching
     * entry from {@link ChatState.queuedMessages}.
     */
    val queuedMessageId: String? = null,
    /**
     * Additional provider-specific metadata for this action.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI, and
     * agent hosts MAY use it to carry per-event context that does not fit any
     * other field — for example, attributing the event to a specific agent
     * (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
     * convention.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null
)

@Serializable
data class ChatDeltaAction(
    val type: ActionType,
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * Identifier of the response part to append to
     */
    val partId: String,
    /**
     * Text chunk
     */
    val content: String,
    /**
     * Additional provider-specific metadata for this action.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI, and
     * agent hosts MAY use it to carry per-event context that does not fit any
     * other field — for example, attributing the event to a specific agent
     * (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
     * convention.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null
)

@Serializable
data class ChatResponsePartAction(
    val type: ActionType,
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * Response part to append; error parts are ignored.
     */
    val part: ResponsePart,
    /**
     * Additional provider-specific metadata for this action.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI, and
     * agent hosts MAY use it to carry per-event context that does not fit any
     * other field — for example, attributing the event to a specific agent
     * (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
     * convention.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null
)

@Serializable
data class ChatToolCallStartAction(
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * Tool call identifier
     */
    val toolCallId: String,
    /**
     * Additional provider-specific metadata for this tool call.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI.
     * For example, a `ptyTerminal` key with `{ input: string; output: string }`
     * indicates the tool operated on a terminal (both `input` and `output` may
     * contain escape sequences).
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    val type: ActionType,
    /**
     * Internal tool name (for debugging/logging)
     */
    val toolName: String,
    /**
     * Human-readable tool name
     */
    val displayName: String,
    /**
     * Human-readable description of what the tool invocation intends to do
     */
    val intention: String? = null,
    /**
     * Reference to the contributor of the tool being called. Absent for
     * server-side tools that are not contributed by a client or MCP server.
     */
    val contributor: ToolCallContributor? = null
)

@Serializable
data class ChatToolCallDeltaAction(
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * Tool call identifier
     */
    val toolCallId: String,
    /**
     * Additional provider-specific metadata for this tool call.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI.
     * For example, a `ptyTerminal` key with `{ input: string; output: string }`
     * indicates the tool operated on a terminal (both `input` and `output` may
     * contain escape sequences).
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    val type: ActionType,
    /**
     * Partial parameter content to append, if provided by the host.
     */
    val content: String? = null,
    /**
     * Updated progress message
     */
    val invocationMessage: StringOrMarkdown? = null
)

@Serializable
data class ChatToolCallReadyAction(
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * Tool call identifier
     */
    val toolCallId: String,
    /**
     * Additional provider-specific metadata for this tool call.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI.
     * For example, a `ptyTerminal` key with `{ input: string; output: string }`
     * indicates the tool operated on a terminal (both `input` and `output` may
     * contain escape sequences).
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    val type: ActionType,
    /**
     * Final contributor metadata. MUST NOT change execution ownership established
     * at `chat/toolCallStart`; a client contributor must keep the same `clientId`.
     */
    val contributor: ToolCallContributor? = null,
    /**
     * Final human-readable description of what the tool invocation intends to do.
     * When present, replaces the provisional intention from `chat/toolCallStart`.
     */
    val intention: String? = null,
    /**
     * Message describing what the tool will do or what confirmation is needed
     */
    val invocationMessage: StringOrMarkdown,
    /**
     * Final tool input
     */
    val toolInput: ToolInput? = null,
    /**
     * Short title for the confirmation prompt (e.g. `"Run in terminal"`, `"Write file"`)
     */
    val confirmationTitle: StringOrMarkdown? = null,
    /**
     * Risk assessment that informed the confirmation requirement.
     */
    val riskAssessment: ToolCallRiskAssessment? = null,
    /**
     * File edits that this tool call will perform, for preview before confirmation
     */
    val edits: FileEditCollection? = null,
    /**
     * Whether the agent host allows the client to edit the tool's input parameters before confirming
     */
    val editable: Boolean? = null,
    /**
     * If set, the tool was auto-confirmed and transitions directly to `running`
     */
    val confirmed: ToolCallConfirmationReason? = null,
    /**
     * Options the server offers for this confirmation. When present, the client
     * SHOULD render these instead of a plain approve/deny UI. Each option
     * belongs to a {@link ConfirmationOptionGroup} so the client can still
     * categorise the choices.
     */
    val options: List<ConfirmationOption>? = null
)

/**
 * Client approves or denies a pending tool call (merged approved + denied variants).
 */
@Serializable
data class ChatToolCallConfirmedAction(
    /** Action type discriminant */
    val type: ActionType = ActionType.CHAT_TOOL_CALL_CONFIRMED,
    /** Turn identifier */
    val turnId: String,
    /** Tool call identifier */
    val toolCallId: String,
    /** Whether the tool call was approved */
    val approved: Boolean,
    /** How the tool was confirmed (present when approved) */
    val confirmed: ToolCallConfirmationReason? = null,
    /** Edited tool input parameters, if the client modified them before confirming */
    val editedToolInput: String? = null,
    /** Why the tool was cancelled (present when denied) */
    val reason: ToolCallCancellationReason? = null,
    /** What the user suggested instead (present when denied) */
    val userSuggestion: Message? = null,
    /** Explanation for the denial */
    val reasonMessage: StringOrMarkdown? = null,
    /** ID of the selected confirmation option, if the server provided options */
    val selectedOptionId: String? = null,
    /** Additional provider-specific metadata */
    @SerialName("_meta") val meta: Map<String, JsonElement>? = null,
)

@Serializable
data class ChatToolCallCompleteAction(
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * Tool call identifier
     */
    val toolCallId: String,
    /**
     * Additional provider-specific metadata for this tool call.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI.
     * For example, a `ptyTerminal` key with `{ input: string; output: string }`
     * indicates the tool operated on a terminal (both `input` and `output` may
     * contain escape sequences).
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    val type: ActionType,
    /**
     * Execution result
     */
    val result: ToolCallResult,
    /**
     * If true, the result requires client approval before finalizing
     */
    val requiresResultConfirmation: Boolean? = null
)

@Serializable
data class ChatToolCallResultConfirmedAction(
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * Tool call identifier
     */
    val toolCallId: String,
    /**
     * Additional provider-specific metadata for this tool call.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI.
     * For example, a `ptyTerminal` key with `{ input: string; output: string }`
     * indicates the tool operated on a terminal (both `input` and `output` may
     * contain escape sequences).
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    val type: ActionType,
    /**
     * Whether the result was approved
     */
    val approved: Boolean
)

@Serializable
data class ChatToolCallContentChangedAction(
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * Tool call identifier
     */
    val toolCallId: String,
    /**
     * Additional provider-specific metadata for this tool call.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI.
     * For example, a `ptyTerminal` key with `{ input: string; output: string }`
     * indicates the tool operated on a terminal (both `input` and `output` may
     * contain escape sequences).
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    val type: ActionType,
    /**
     * The current partial content for the running tool call
     */
    val content: List<ToolResultContent>
)

@Serializable
data class ChatToolCallAuthRequiredAction(
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * Tool call identifier
     */
    val toolCallId: String,
    /**
     * Additional provider-specific metadata for this tool call.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI.
     * For example, a `ptyTerminal` key with `{ input: string; output: string }`
     * indicates the tool operated on a terminal (both `input` and `output` may
     * contain escape sequences).
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    val type: ActionType,
    /**
     * The authentication challenge blocking this invocation.
     */
    val auth: McpAuthRequirement
)

@Serializable
data class ChatToolCallAuthResolvedAction(
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * Tool call identifier
     */
    val toolCallId: String,
    /**
     * Additional provider-specific metadata for this tool call.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI.
     * For example, a `ptyTerminal` key with `{ input: string; output: string }`
     * indicates the tool operated on a terminal (both `input` and `output` may
     * contain escape sequences).
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null,
    val type: ActionType
)

@Serializable
data class ChatTurnCompleteAction(
    val type: ActionType,
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * Elapsed turn duration in milliseconds, measured by the producer's own
     * clock. Clients MUST NOT derive this by subtracting timestamps — cross-
     * client clocks may differ — and MUST treat it as opaque, producer-supplied
     * data.
     */
    val duration: Long,
    /**
     * Additional provider-specific metadata for this action.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI, and
     * agent hosts MAY use it to carry per-event context that does not fit any
     * other field — for example, attributing the event to a specific agent
     * (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
     * convention.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null
)

@Serializable
data class ChatTurnCancelledAction(
    val type: ActionType,
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * Elapsed turn duration in milliseconds, measured by the producer's own
     * clock. Clients MUST NOT derive this by subtracting timestamps — cross-
     * client clocks may differ — and MUST treat it as opaque, producer-supplied
     * data.
     */
    val duration: Long,
    /**
     * Additional provider-specific metadata for this action.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI, and
     * agent hosts MAY use it to carry per-event context that does not fit any
     * other field — for example, attributing the event to a specific agent
     * (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
     * convention.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null
)

@Serializable
data class ChatErrorAction(
    val type: ActionType,
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * Elapsed turn duration in milliseconds, measured by the producer's own
     * clock. Clients MUST NOT derive this by subtracting timestamps — cross-
     * client clocks may differ — and MUST treat it as opaque, producer-supplied
     * data.
     */
    val duration: Long,
    /**
     * Error part to append to the response stream before finalizing the turn.
     * Its optional `resumable` flag indicates whether the turn can be resumed.
     */
    val part: ErrorResponsePart,
    /**
     * Additional provider-specific metadata for this action.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI, and
     * agent hosts MAY use it to carry per-event context that does not fit any
     * other field — for example, attributing the event to a specific agent
     * (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
     * convention.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null
)

@Serializable
data class ChatTurnResumeAction(
    val type: ActionType,
    /**
     * Identifier of the errored turn.
     */
    val turnId: String
)

@Serializable
data class ChatActivityChangedAction(
    val type: ActionType,
    /**
     * Human-readable description of current activity; omit or set `undefined` to clear
     */
    val activity: String? = null
)

@Serializable
data class ChatBackgroundWorkSetAction(
    val type: ActionType,
    /**
     * The complete entry.
     */
    val work: BackgroundWork
)

@Serializable
data class ChatBackgroundWorkRemovedAction(
    val type: ActionType,
    /**
     * The {@link BackgroundWorkBase.id | id} of the entry to remove.
     */
    val id: String
)

@Serializable
data class ChatMovableChangedAction(
    val type: ActionType,
    /**
     * Whether this chat is structurally eligible to be moved.
     */
    val movable: Boolean
)

@Serializable
data class ChatChangesetsChangedAction(
    val type: ActionType,
    /**
     * New catalogue, or `undefined` to clear it.
     */
    val changesets: List<Changeset>? = null
)

/**
 * The {@link Repository | repositories} this chat's effective working
 * directories contain changed. Replaces
 * {@link ChatState.repositories | `state.repositories`} entirely
 * (full-replacement semantics), so the host can also reorder the list. Set
 * to `undefined` when the host stops reporting repositories.
 *
 * Every entry MUST also be in the owning session's
 * {@link SessionState.repositories | `repositories`}, with the same id.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class ChatRepositoriesChangedAction(
    val type: ActionType,
    /**
     * New repository list, or `undefined` to clear it.
     */
    val repositories: List<Repository>? = null
)

@Serializable
data class ChatCanvasesChangedAction(
    val type: ActionType,
    /**
     * New canvas channel references, or `undefined` to clear the collection.
     */
    val canvases: List<CanvasReference>? = null
)

@Serializable
data class CanvasStateChangedAction(
    val type: ActionType,
    /**
     * New authoritative canvas state.
     */
    val canvas: CanvasState
)

@Serializable
data class SessionTitleChangedAction(
    val type: ActionType,
    /**
     * New title
     */
    val title: String
)

@Serializable
data class ChatUsageAction(
    val type: ActionType,
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * Token usage data
     */
    val usage: UsageInfo,
    /**
     * Additional provider-specific metadata for this action.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI, and
     * agent hosts MAY use it to carry per-event context that does not fit any
     * other field — for example, attributing the event to a specific agent
     * (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
     * convention.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null
)

@Serializable
data class ChatReasoningAction(
    val type: ActionType,
    /**
     * Turn identifier
     */
    val turnId: String,
    /**
     * Identifier of the reasoning response part to append to
     */
    val partId: String,
    /**
     * Reasoning text chunk
     */
    val content: String,
    /**
     * Producer-recorded ISO 8601 start of the reasoning interval; omitted to preserve the existing value.
     */
    val startedAt: String? = null,
    /**
     * Final elapsed reasoning time in non-negative integer milliseconds, measured by the producer's clock; omitted to preserve the existing value. Zero is a recorded duration, not unknown.
     */
    val duration: Long? = null,
    /**
     * Additional provider-specific metadata for this action.
     *
     * Clients MAY look for well-known keys here to provide enhanced UI, and
     * agent hosts MAY use it to carry per-event context that does not fit any
     * other field — for example, attributing the event to a specific agent
     * (such as a sub-agent acting within the turn). Mirrors the MCP `_meta`
     * convention.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null
)

@Serializable
data class SessionIsReadChangedAction(
    val type: ActionType,
    /**
     * Whether the session has been read
     */
    val isRead: Boolean
)

@Serializable
data class SessionIsArchivedChangedAction(
    val type: ActionType,
    /**
     * Whether the session is archived
     */
    val isArchived: Boolean
)

@Serializable
data class SessionActivityChangedAction(
    val type: ActionType,
    /**
     * Human-readable description of current activity, or `undefined` to clear
     */
    val activity: String? = null
)

@Serializable
data class SessionChangesetsChangedAction(
    val type: ActionType,
    /**
     * New catalogue, or `undefined` to clear it
     */
    val changesets: List<Changeset>? = null
)

/**
 * The {@link Repository | repositories} this session works in changed.
 * Replaces {@link SessionState.repositories | `state.repositories`} entirely
 * (full-replacement semantics), so the host can also reorder the list. Set
 * to `undefined` when the host stops reporting repositories.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class SessionRepositoriesChangedAction(
    val type: ActionType,
    /**
     * New repository list, or `undefined` to clear it.
     */
    val repositories: List<Repository>? = null
)

@Serializable
data class SessionServerToolsChangedAction(
    val type: ActionType,
    /**
     * Updated server tools list (full replacement)
     */
    val tools: List<ToolDefinition>
)

@Serializable
data class SessionActiveClientSetAction(
    val type: ActionType,
    /**
     * The active client to add or update, matched by `clientId`.
     */
    val activeClient: SessionActiveClient
)

@Serializable
data class SessionActiveClientRemovedAction(
    val type: ActionType,
    /**
     * The `clientId` of the active client to remove.
     */
    val clientId: String
)

@Serializable
data class SessionWorkingDirectorySetAction(
    val type: ActionType,
    /**
     * The working directory to grant the session's agent tool access to.
     */
    val directory: String
)

@Serializable
data class SessionWorkingDirectoryRemovedAction(
    val type: ActionType,
    /**
     * The working directory to revoke the session's agent tool access to.
     */
    val directory: String
)

@Serializable
data class SessionWorkingDirectoryReplacedAction(
    val type: ActionType,
    /**
     * URI of the existing entry to replace.
     */
    val directory: String,
    /**
     * URI to place in the replaced entry's position.
     */
    val replacement: String
)

@Serializable
data class ChatWorkingDirectorySetAction(
    val type: ActionType,
    /**
     * The working directory to add to this chat's subset.
     */
    val directory: String
)

@Serializable
data class ChatWorkingDirectoryRemovedAction(
    val type: ActionType,
    /**
     * The working directory to remove from this chat's subset.
     */
    val directory: String
)

@Serializable
data class SessionInputNeededSetAction(
    val type: ActionType,
    /**
     * The input request to add or update, matched by `id`.
     */
    val request: SessionInputRequest
)

@Serializable
data class SessionInputNeededRemovedAction(
    val type: ActionType,
    /**
     * The `id` of the input request to remove.
     */
    val id: String
)

@Serializable
data class ChatPendingMessageSetAction(
    val type: ActionType,
    /**
     * Whether this is a steering or queued message
     */
    val kind: PendingMessageKind,
    /**
     * Unique identifier for this pending message
     */
    val id: String,
    /**
     * The message content
     */
    val message: Message
)

@Serializable
data class ChatPendingMessageRemovedAction(
    val type: ActionType,
    /**
     * Whether this is a steering or queued message
     */
    val kind: PendingMessageKind,
    /**
     * Identifier of the pending message to remove
     */
    val id: String
)

@Serializable
data class ChatQueuedMessagesReorderedAction(
    val type: ActionType,
    /**
     * Pending message IDs in the desired raw order
     */
    val order: List<String>
)

@Serializable
data class ChatDraftChangedAction(
    val type: ActionType,
    /**
     * New draft message, or `undefined` to clear it
     */
    val draft: Message? = null
)

@Serializable
data class ChatIsReadChangedAction(
    val type: ActionType,
    /**
     * Whether the chat has been read
     */
    val isRead: Boolean
)

@Serializable
data class ChatIsArchivedChangedAction(
    val type: ActionType,
    /**
     * Whether the chat is archived
     */
    val isArchived: Boolean
)

/**
 * Config values set on a chat changed.
 *
 * Merges `config` into the chat's
 * {@link ChatConfigState | `ChatState.config`} values, or replaces them when
 * `replace` is `true`; keys missing after a replace take their property's
 * `default`. Only properties with `chatMutable: true` in
 * the effective schema may be set.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class ChatConfigChangedAction(
    val type: ActionType,
    /**
     * Config values to set on the chat
     */
    val config: Map<String, JsonElement>,
    /**
     * When `true`, replaces the chat's config values instead of merging
     */
    val replace: Boolean? = null
)

/**
 * The chat moved to another session.
 *
 * Dispatched by the host on the moved chat's channel after a cross-session
 * `moveChat`. `provider` and `schema` are the chat's
 * {@link ChatState.provider | agent provider} and
 * {@link ChatConfigState.schema | `config.schema`} relative to the new
 * session; absent clears them. `ChatState` has no session field, so the
 * reducer does not store `session`; it tells subscribers which session now
 * owns the chat.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class ChatMovedAction(
    val type: ActionType,
    /**
     * The new owning session URI.
     */
    val session: String,
    /**
     * The chat's agent provider ID in the new session; absent clears it.
     */
    val provider: String? = null,
    /**
     * The chat's config schema in the new session; absent clears it.
     */
    val schema: SessionConfigSchema? = null
)

@Serializable
data class ChatInputRequestedAction(
    val type: ActionType,
    /**
     * Input request to create or replace
     */
    val request: ChatInputRequest
)

@Serializable
data class ChatInputAnswerChangedAction(
    val type: ActionType,
    /**
     * Input request identifier
     */
    val requestId: String,
    /**
     * Question identifier within the input request
     */
    val questionId: String,
    /**
     * Updated answer, or `undefined` to clear an answer draft
     */
    val answer: ChatInputAnswer? = null
)

@Serializable
data class ChatInputCompletedAction(
    val type: ActionType,
    /**
     * Input request identifier
     */
    val requestId: String,
    /**
     * Completion outcome
     */
    val response: ChatInputResponseKind,
    /**
     * Optional final answer replacement, keyed by question ID
     */
    val answers: Map<String, ChatInputAnswer>? = null
)

@Serializable
data class SessionCustomizationsChangedAction(
    val type: ActionType,
    /**
     * Updated customization list (full replacement).
     */
    val customizations: List<Customization>
)

@Serializable
data class SessionCustomizationToggledAction(
    val type: ActionType,
    /**
     * The id of the container or child to update.
     */
    val id: String,
    /**
     * Explicit enablement decisions, replacing the previous list entirely.
     */
    val enablement: List<CustomizationEnablement>
)

@Serializable
data class SessionCustomizationUpdatedAction(
    val type: ActionType,
    /**
     * The customization to upsert (matched by `customization.id`).
     */
    val customization: Customization
)

@Serializable
data class SessionCustomizationRemovedAction(
    val type: ActionType,
    /**
     * The id of the customization to remove.
     */
    val id: String
)

@Serializable
data class SessionMcpServerStateChangedAction(
    val type: ActionType,
    /**
     * The id of the {@link McpServerCustomization} to update.
     */
    val id: String,
    /**
     * The new lifecycle state.
     */
    val state: McpServerState,
    /**
     * Updated `mcp://` side-channel URI. Full-replacement: omit to clear
     * an existing channel (typical when leaving
     * {@link McpServerStatus.Ready | `Ready`}).
     */
    val channel: String? = null
)

@Serializable
data class SessionMcpServerStartRequestedAction(
    val type: ActionType,
    /**
     * The id of the {@link McpServerCustomization} to start.
     */
    val id: String
)

@Serializable
data class SessionMcpServerStopRequestedAction(
    val type: ActionType,
    /**
     * The id of the {@link McpServerCustomization} to stop.
     */
    val id: String
)

@Serializable
data class SessionMcpServerBackgroundRequestedAction(
    val type: ActionType,
    /**
     * The id of the {@link McpServerCustomization} to background.
     */
    val id: String
)

@Serializable
data class ChatTruncatedAction(
    val type: ActionType,
    /**
     * Keep turns up to and including this turn. Omit to clear all turns.
     */
    val turnId: String? = null
)

/**
 * Loads older completed turns into this chat's state.
 *
 * Hosts dispatch this before responding to `fetchTurns`, and before applying
 * any operation that references a turn older than the currently loaded window.
 * `turns` is ordered oldest-first and is prepended to the current `turns`
 * window. `turnsNextCursor` replaces the state's cursor; omit it when all
 * retained turns are now loaded. Entries may be {@link DeferredTurn | deferred}
 * only for clients that declared
 * {@link ClientCapabilities.deferredTurns | `deferredTurns`}.
 *
 * This belongs to the legacy tail-window paging scheme, which deferred turns
 * replace. See {@link FetchTurnsParams | `fetchTurns`}.
 *
 * Stability: 3 - Legacy.
 */
@Serializable
data class ChatTurnsLoadedAction(
    val type: ActionType,
    /**
     * Older completed turns loaded into the state, ordered oldest-first.
     */
    val turns: List<Turn>,
    /**
     * Opaque cursor for loading the next older page, if one remains.
     */
    val turnsNextCursor: String? = null
)

/**
 * Replaces {@link DeferredTurn | deferred turns} in place with their full
 * {@link MaterializedTurn | turns}.
 *
 * Hosts dispatch this before responding to `fetchDeferredTurns`, and before
 * applying any operation that needs a deferred turn's response, such as
 * `chat/turnResume`. Each entry replaces the deferred turn with the same `id`.
 * Entries whose `id` does not name a deferred turn in state are ignored.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class ChatTurnsMaterializedAction(
    val type: ActionType,
    /**
     * Full turns to replace their deferred entries.
     */
    val turns: List<MaterializedTurn>
)

@Serializable
data class SessionConfigChangedAction(
    val type: ActionType,
    /**
     * Updated config values
     */
    val config: Map<String, JsonElement>,
    /**
     * When `true`, replaces all config values instead of merging
     */
    val replace: Boolean? = null
)

@Serializable
data class SessionMetaChangedAction(
    val type: ActionType,
    /**
     * New `_meta` payload, or `undefined` to clear it
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null
)

@Serializable
data class ChangesetStatusChangedAction(
    val type: ActionType,
    /**
     * New computation lifecycle status.
     */
    val status: ChangesetStatus,
    /**
     * Cause when `status === ChangesetStatus.Error`; otherwise omitted.
     */
    val error: ErrorInfo? = null
)

@Serializable
data class ChangesetFileSetAction(
    val type: ActionType,
    /**
     * The new or replacement file entry.
     */
    val file: ChangesetFile
)

@Serializable
data class ChangesetFileRemovedAction(
    val type: ActionType,
    /**
     * The {@link ChangesetFile.id} of the file to remove.
     */
    val fileId: String
)

@Serializable
data class ChangesetFilesReviewChangedAction(
    val type: ActionType,
    /**
     * The {@link ChangesetFile.id | ids} of the files whose review state changed.
     */
    val files: List<String>,
    /**
     * New review state applied to every listed file: `true` once reviewed, `false` to clear it.
     */
    val reviewed: Boolean
)

@Serializable
data class ChangesetContentChangedAction(
    val type: ActionType,
    /**
     * Full replacement file list.
     */
    val files: List<ChangesetFile>,
    /**
     * Full replacement operation list. Omit when operations are unchanged.
     */
    val operations: List<ChangesetOperation>? = null
)

@Serializable
data class ChangesetOperationsChangedAction(
    val type: ActionType,
    /**
     * Updated operation list. Pass `undefined` to clear all operations.
     */
    val operations: List<ChangesetOperation>? = null
)

@Serializable
data class ChangesetOperationStatusChangedAction(
    val type: ActionType,
    /**
     * The {@link ChangesetOperation.id} whose status changed.
     */
    val operationId: String,
    /**
     * New execution status.
     */
    val status: ChangesetOperationStatus,
    /**
     * Cause when `status === ChangesetOperationStatus.Error`; otherwise omitted.
     */
    val error: ErrorInfo? = null
)

@Serializable
data class ChangesetClearedAction(
    val type: ActionType
)

@Serializable
data class AnnotationsSetAction(
    val type: ActionType,
    /**
     * The new or replacement annotation. MUST contain at least one entry.
     */
    val annotation: Annotation
)

@Serializable
data class AnnotationsUpdatedAction(
    val type: ActionType,
    /**
     * The {@link Annotation.id} of the annotation to update.
     */
    val annotationId: String,
    /**
     * Replaces the annotation's provenance. Omit to leave it unchanged.
     */
    val origin: AnnotationOrigin? = null,
    /**
     * Re-anchors the annotation to this file. Omit to leave the current
     * {@link Annotation.resource} unchanged.
     */
    val resource: String? = null,
    /**
     * Narrows the annotation to this range within {@link resource}. Omit to
     * leave the current {@link Annotation.range} unchanged; this action cannot
     * clear an existing range — dispatch {@link AnnotationsSetAction} to
     * re-anchor to the whole file.
     */
    val range: TextRange? = null,
    /**
     * Marks the annotation resolved (`true`) or re-opens it (`false`). Omit to
     * leave the current {@link Annotation.resolved} state unchanged.
     */
    val resolved: Boolean? = null
)

@Serializable
data class AnnotationsRemovedAction(
    val type: ActionType,
    /**
     * The {@link Annotation.id} of the annotation to remove.
     */
    val annotationId: String
)

@Serializable
data class AnnotationsEntrySetAction(
    val type: ActionType,
    /**
     * The {@link Annotation.id} the entry belongs to.
     */
    val annotationId: String,
    /**
     * The new or replacement entry.
     */
    val entry: AnnotationEntry
)

@Serializable
data class AnnotationsEntryRemovedAction(
    val type: ActionType,
    /**
     * The {@link Annotation.id} the entry belongs to.
     */
    val annotationId: String,
    /**
     * The {@link AnnotationEntry.id} to remove.
     */
    val entryId: String
)

@Serializable
data class RootTerminalsChangedAction(
    val type: ActionType,
    /**
     * Updated terminal list (full replacement)
     */
    val terminals: List<TerminalInfo>
)

@Serializable
data class RootConfigChangedAction(
    val type: ActionType,
    /**
     * Updated config values
     */
    val config: Map<String, JsonElement>,
    /**
     * When `true`, replaces all config values instead of merging
     */
    val replace: Boolean? = null
)

/**
 * Adds a model source, or replaces the one with the same `id`. Only the host
 * dispatches it, to publish a registration, a source an agent provides
 * itself, or a change in a source's status.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class RootModelSourceSetAction(
    val type: ActionType,
    /**
     * The model source to add or replace, matched by `id`.
     */
    val modelSource: ModelSource
)

/**
 * Removes the model source with the given `modelSourceId`, for every client.
 * A no-op when none matches.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class RootModelSourceRemovedAction(
    val type: ActionType,
    /**
     * The model source's `id`.
     */
    val modelSourceId: String
)

/**
 * Asks the host to register a model source, or to update the one with the
 * same `modelSourceId`. The reducer leaves state unchanged. The host counts
 * the dispatching client as a contributing client, validates the
 * registration, and publishes the result with
 * {@link RootModelSourceSetAction | `root/modelSourceSet`}. It keeps the
 * source's status and credential when the registration is unchanged.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class RootModelSourceRegisterRequestedAction(
    val type: ActionType,
    /**
     * The model source's `id`, chosen by the client.
     */
    val modelSourceId: String,
    /**
     * Agent provider whose agent serves the source's models.
     */
    val provider: String,
    /**
     * Human-readable name.
     */
    val displayName: String,
    /**
     * Icons for UI display.
     */
    val icons: List<Icon>? = null,
    /**
     * The source's format and definition.
     */
    val registration: ModelSourceRegistration,
    /**
     * What happens to the source when the last contributing client leaves.
     * Absent means `contributingClient`. The host keeps it privately.
     */
    val retention: ModelSourceRetentionPolicy? = null,
    /**
     * Additional implementation-defined metadata for this model source.
     * MUST NOT contain a credential.
     */
    @SerialName("_meta")
    val meta: Map<String, JsonElement>? = null
)

@Serializable
data class TerminalDataAction(
    val type: ActionType,
    /**
     * Output data (may contain ANSI escape sequences)
     */
    val data: String
)

@Serializable
data class TerminalInputAction(
    val type: ActionType,
    /**
     * Input data to send to the pty
     */
    val data: String
)

@Serializable
data class TerminalResizedAction(
    val type: ActionType,
    /**
     * Terminal width in columns
     */
    val cols: Long,
    /**
     * Terminal height in rows
     */
    val rows: Long
)

@Serializable
data class TerminalClaimedAction(
    val type: ActionType,
    /**
     * The new claim
     */
    val claim: TerminalClaim
)

@Serializable
data class TerminalTitleChangedAction(
    val type: ActionType,
    /**
     * New terminal title
     */
    val title: String
)

@Serializable
data class TerminalCwdChangedAction(
    val type: ActionType,
    /**
     * New working directory
     */
    val cwd: String
)

@Serializable
data class TerminalExitedAction(
    val type: ActionType,
    /**
     * Process exit code. `undefined` if the process was killed without an exit code.
     */
    val exitCode: Long? = null
)

@Serializable
data class TerminalClearedAction(
    val type: ActionType
)

@Serializable
data class TerminalCommandDetectionAvailableAction(
    val type: ActionType
)

@Serializable
data class TerminalCommandExecutedAction(
    val type: ActionType,
    /**
     * Stable identifier for this command, scoped to the terminal URI.
     * Allows correlating `commandExecuted` → `commandFinished` pairs.
     */
    val commandId: String,
    /**
     * The command line text that was submitted
     */
    val commandLine: String,
    /**
     * Unix timestamp (ms) of when the command started executing, as measured
     * on the server.
     */
    val timestamp: Long
)

@Serializable
data class TerminalCommandFinishedAction(
    val type: ActionType,
    /**
     * Matches the `commandId` from the corresponding `commandExecuted`
     */
    val commandId: String,
    /**
     * Shell exit code. `undefined` if the shell did not report one.
     */
    val exitCode: Long? = null,
    /**
     * Wall-clock duration of the command in milliseconds, as measured by the
     * shell integration script on the server side.
     */
    val durationMs: Long? = null
)

@Serializable
data class ResourceWatchChangedAction(
    val type: ActionType,
    /**
     * The set of changes in this batch, wrapped for forward compatibility.
     */
    val changes: JsonElement
)

/**
 * Replaces the search's query and restarts the search.
 *
 * Keeps {@link SearchState.results} and sets {@link SearchState.lifecycle} to
 * {@link SearchLifecycleStatus.Pending | pending}. The old results stay
 * visible until the host replaces them, so the client does not flash an empty
 * list.
 *
 * After the host applies this action, it stops the previous search and drops
 * any of its results that it has not dispatched yet. The host MUST then
 * dispatch {@link SearchResultsChangedAction | `search/resultsChanged`} with
 * `replace: true` before any other search action. The replacement can keep
 * old results that still match the new query, and can be empty. If the new
 * query is not valid,
 * for example because it contains an invalid regular expression, the host
 * replaces the results with an empty list and then changes the lifecycle to
 * {@link SearchLifecycleStatus.Failed | failed}.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class SearchQueryChangedAction(
    val type: ActionType,
    /**
     * The new query.
     */
    val query: SearchQuery
)

/**
 * Adds results to {@link SearchState.results}, or replaces them.
 *
 * By default, the reducer appends `results`. Set `replace` to `true` to
 * replace every result instead; if {@link SearchState.lifecycle} is
 * {@link SearchLifecycleStatus.Pending | pending}, a replacement also changes
 * it to {@link SearchLifecycleStatus.Running | running}.
 *
 * The host MUST dispatch a replacement first after a
 * {@link SearchQueryChangedAction | `search/queryChanged`}. It MAY also
 * replace the results at other times, for example to re-rank them, to remove
 * duplicates, or to update a completed search when a watched file changes.
 * The host MUST NOT dispatch an empty `results` list unless `replace` is
 * `true`.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class SearchResultsChangedAction(
    val type: ActionType,
    /**
     * The results to append, in the order the host found them, or the replacement results.
     */
    val results: List<SearchResult>,
    /**
     * When `true`, replaces every result instead of appending.
     */
    val replace: Boolean? = null
)

/**
 * Replaces {@link SearchState.lifecycle}.
 *
 * The host dispatches this to complete or fail a search, or to move a
 * completed search back to {@link SearchLifecycleStatus.Running | running} when it
 * searches again, for example after a watched file changes. The host MUST NOT
 * change the lifecycle to {@link SearchLifecycleStatus.Pending | pending}; only
 * {@link SearchQueryChangedAction | `search/queryChanged`} does that.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class SearchLifecycleChangedAction(
    val type: ActionType,
    /**
     * The new lifecycle.
     */
    val lifecycle: SearchLifecycleState
)

/**
 * Appends a part to {@link ModelResponseState.parts}, as `chat/responsePart`
 * does for a turn.
 *
 * The host adds each markdown and reasoning part before it streams into it
 * with {@link ModelResponseDeltaAction | `modelResponse/delta`} or
 * {@link ModelResponseReasoningAction | `modelResponse/reasoning`}. Part IDs
 * are unique within the response. A tool call is added whole, once its
 * `input` is complete.
 *
 * The reducer ignores this action once the lifecycle is
 * {@link ModelResponseLifecycleStatus.Completed | completed} or
 * {@link ModelResponseLifecycleStatus.Failed | failed}.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class ModelResponsePartAction(
    val type: ActionType,
    /**
     * The part to append.
     */
    val part: ModelAssistantPart
)

/**
 * Appends text to the markdown part whose `id` is `partId`, as `chat/delta`
 * does for a turn.
 *
 * The reducer ignores this action when no markdown part has that ID, and once
 * the lifecycle is {@link ModelResponseLifecycleStatus.Completed | completed}
 * or {@link ModelResponseLifecycleStatus.Failed | failed}.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class ModelResponseDeltaAction(
    val type: ActionType,
    /**
     * Identifier of the markdown part to append to.
     */
    val partId: String,
    /**
     * Text chunk.
     */
    val content: String
)

/**
 * Appends text to the reasoning part whose `id` is `partId`, and records its
 * timing when given, as `chat/reasoning` does for a turn. An empty `content`
 * updates only the supplied timing fields.
 *
 * The reducer ignores this action when no reasoning part has that ID, and once
 * the lifecycle is {@link ModelResponseLifecycleStatus.Completed | completed}
 * or {@link ModelResponseLifecycleStatus.Failed | failed}.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class ModelResponseReasoningAction(
    val type: ActionType,
    /**
     * Identifier of the reasoning part to append to.
     */
    val partId: String,
    /**
     * Reasoning text chunk.
     */
    val content: String,
    /**
     * Producer-recorded ISO 8601 start of the reasoning interval; omitted to preserve the existing value.
     */
    val startedAt: String? = null,
    /**
     * Final elapsed reasoning time in non-negative integer milliseconds, measured by the producer's clock; omitted to preserve the existing value. Zero is a recorded duration, not unknown.
     */
    val duration: Long? = null
)

/**
 * Replaces {@link ModelResponseState.lifecycle}.
 *
 * The host dispatches this to complete or fail the response.
 * {@link ModelResponseLifecycleStatus.Completed | Completed} and
 * {@link ModelResponseLifecycleStatus.Failed | failed} are final: after either,
 * the host dispatches nothing more on the channel.
 *
 * Stability: 1.0 - Early development.
 */
@Serializable
data class ModelResponseLifecycleChangedAction(
    val type: ActionType,
    /**
     * The new lifecycle.
     */
    val lifecycle: ModelResponseLifecycleState
)

@Serializable
data class AutomationCreateRequestedAction(
    val type: ActionType,
    /**
     * Client-chosen `ahp-automation:` URI that becomes {@link AutomationEntry.resource}.
     */
    val resource: String,
    /**
     * Complete initial {@link AutomationEntry.definition}.
     */
    val definition: AutomationDefinition
)

@Serializable
data class AutomationUpdateRequestedAction(
    val type: ActionType,
    /**
     * Target {@link AutomationEntry.resource}.
     */
    val resource: String,
    /**
     * Editable {@link AutomationDefinition} fields to replace.
     */
    val changes: AutomationDefinitionPatch
)

@Serializable
data class AutomationSetAction(
    val type: ActionType,
    /**
     * Full new or replacement automation state.
     */
    val automation: AutomationEntry
)

@Serializable
data class AutomationRemovedAction(
    val type: ActionType,
    /**
     * {@link AutomationEntry.resource} to remove.
     */
    val resource: String
)

@Serializable
data class AutomationRunLifecycleChangedAction(
    val type: ActionType,
    /**
     * Complete replacement {@link AutomationRunState.lifecycle}.
     */
    val lifecycle: AutomationRunLifecycle
)

@Serializable
data class AutomationRunSessionSetAction(
    val type: ActionType,
    /**
     * Session URI to append to {@link AutomationRunState.sessions} when not already linked.
     */
    val session: String
)

@Serializable
data class AutomationRunSessionRemovedAction(
    val type: ActionType,
    /**
     * Entry in {@link AutomationRunState.sessions} to remove.
     */
    val session: String
)

@Serializable
data class AutomationRunPrimarySessionChangedAction(
    val type: ActionType,
    /**
     * New {@link AutomationRunState.primarySession}, or omitted to clear the selection.
     */
    val primarySession: String? = null
)

@Serializable
data class AutomationRunCancelRequestedAction(
    val type: ActionType
)

// ─── Partial Summary Types ──────────────────────────────────────────────────

@Serializable
data class PartialChatSummary(
    /**
     * Chat URI
     */
    val resource: String? = null,
    /**
     * Chat title
     */
    val title: String? = null,
    /**
     * Current chat status (reuses SessionStatus shape)
     */
    val status: SessionStatus? = null,
    /**
     * Human-readable description of what the chat is currently doing
     */
    val activity: String? = null,
    /**
     * Last modification timestamp (ISO 8601, e.g. `"2025-03-10T18:42:03.123Z"`)
     */
    val modifiedAt: String? = null,
    /**
     * Aggregate summary of file changes associated with this chat. Servers may
     * populate this to give clients a quick at-a-glance view of the chat's
     * footprint without requiring the client to subscribe to a changeset.
     */
    val changes: ChangesSummary? = null,
    /**
     * How this chat came into existence
     */
    val origin: ChatOrigin? = null,
    /**
     * Whether this chat is structurally eligible to be the source of
     * `moveChat`. Absence means `false`.
     *
     * See {@link ChatState.movable} for the full semantics.
     */
    val movable: Boolean? = null,
    /**
     * How the user can interact with this chat. See {@link ChatInteractivity}.
     *
     * Supports agent-team patterns where worker chats are read-only or hidden.
     * Absence defaults to {@link ChatInteractivity.Full} for backward
     * compatibility.
     */
    val interactivity: ChatInteractivity? = null,
    /**
     * Agent provider ID backing this chat. See {@link ChatState.provider}.
     *
     * Stability: 1.0 - Early development.
     */
    val provider: String? = null,
    /**
     * The subset of the session's working directories this chat uses.
     * See {@link ChatState.workingDirectories} for the full semantics.
     */
    val workingDirectories: List<String>? = null
)

// ─── StateAction Union ──────────────────────────────────────────────────────

/**
 * Discriminated union of all state actions.
 *
 * Unknown wire types decode to [StateActionUnknown], which captures the full
 * raw JSON object (mirrors the state-channel `XUnknown` variants and Rust's
 * `Unknown(serde_json::Value)`). Reducers should treat unknown actions as
 * no-ops; the captured payload is re-emitted unchanged on encode so unknown
 * actions can round-trip across protocol versions.
 */
@Serializable(with = StateActionSerializer::class)
sealed interface StateAction

@JvmInline value class StateActionRootAgentsChanged(val value: RootAgentsChangedAction) : StateAction
@JvmInline value class StateActionRootActiveSessionsChanged(val value: RootActiveSessionsChangedAction) : StateAction
@JvmInline value class StateActionSessionReady(val value: SessionReadyAction) : StateAction
@JvmInline value class StateActionSessionCreationFailed(val value: SessionCreationFailedAction) : StateAction
@JvmInline value class StateActionSessionChatAdded(val value: SessionChatAddedAction) : StateAction
@JvmInline value class StateActionSessionChatRemoved(val value: SessionChatRemovedAction) : StateAction
@JvmInline value class StateActionSessionChatUpdated(val value: SessionChatUpdatedAction) : StateAction
@JvmInline value class StateActionSessionChatsReordered(val value: SessionChatsReorderedAction) : StateAction
@JvmInline value class StateActionSessionDefaultChatChanged(val value: SessionDefaultChatChangedAction) : StateAction
@JvmInline value class StateActionChatTurnStarted(val value: ChatTurnStartedAction) : StateAction
@JvmInline value class StateActionChatDelta(val value: ChatDeltaAction) : StateAction
@JvmInline value class StateActionChatResponsePart(val value: ChatResponsePartAction) : StateAction
@JvmInline value class StateActionChatToolCallStart(val value: ChatToolCallStartAction) : StateAction
@JvmInline value class StateActionChatToolCallDelta(val value: ChatToolCallDeltaAction) : StateAction
@JvmInline value class StateActionChatToolCallReady(val value: ChatToolCallReadyAction) : StateAction
@JvmInline value class StateActionChatToolCallConfirmed(val value: ChatToolCallConfirmedAction) : StateAction
@JvmInline value class StateActionChatToolCallComplete(val value: ChatToolCallCompleteAction) : StateAction
@JvmInline value class StateActionChatToolCallResultConfirmed(val value: ChatToolCallResultConfirmedAction) : StateAction
@JvmInline value class StateActionChatToolCallContentChanged(val value: ChatToolCallContentChangedAction) : StateAction
@JvmInline value class StateActionChatToolCallAuthRequired(val value: ChatToolCallAuthRequiredAction) : StateAction
@JvmInline value class StateActionChatToolCallAuthResolved(val value: ChatToolCallAuthResolvedAction) : StateAction
@JvmInline value class StateActionChatTurnComplete(val value: ChatTurnCompleteAction) : StateAction
@JvmInline value class StateActionChatTurnCancelled(val value: ChatTurnCancelledAction) : StateAction
@JvmInline value class StateActionChatError(val value: ChatErrorAction) : StateAction
@JvmInline value class StateActionChatTurnResume(val value: ChatTurnResumeAction) : StateAction
@JvmInline value class StateActionChatActivityChanged(val value: ChatActivityChangedAction) : StateAction
@JvmInline value class StateActionChatBackgroundWorkSet(val value: ChatBackgroundWorkSetAction) : StateAction
@JvmInline value class StateActionChatBackgroundWorkRemoved(val value: ChatBackgroundWorkRemovedAction) : StateAction
@JvmInline value class StateActionChatMovableChanged(val value: ChatMovableChangedAction) : StateAction
@JvmInline value class StateActionChatChangesetsChanged(val value: ChatChangesetsChangedAction) : StateAction
@JvmInline value class StateActionChatRepositoriesChanged(val value: ChatRepositoriesChangedAction) : StateAction
@JvmInline value class StateActionChatCanvasesChanged(val value: ChatCanvasesChangedAction) : StateAction
@JvmInline value class StateActionCanvasStateChanged(val value: CanvasStateChangedAction) : StateAction
@JvmInline value class StateActionSessionTitleChanged(val value: SessionTitleChangedAction) : StateAction
@JvmInline value class StateActionChatUsage(val value: ChatUsageAction) : StateAction
@JvmInline value class StateActionChatReasoning(val value: ChatReasoningAction) : StateAction
@JvmInline value class StateActionSessionIsReadChanged(val value: SessionIsReadChangedAction) : StateAction
@JvmInline value class StateActionSessionIsArchivedChanged(val value: SessionIsArchivedChangedAction) : StateAction
@JvmInline value class StateActionSessionActivityChanged(val value: SessionActivityChangedAction) : StateAction
@JvmInline value class StateActionSessionChangesetsChanged(val value: SessionChangesetsChangedAction) : StateAction
@JvmInline value class StateActionSessionRepositoriesChanged(val value: SessionRepositoriesChangedAction) : StateAction
@JvmInline value class StateActionSessionServerToolsChanged(val value: SessionServerToolsChangedAction) : StateAction
@JvmInline value class StateActionSessionActiveClientSet(val value: SessionActiveClientSetAction) : StateAction
@JvmInline value class StateActionSessionActiveClientRemoved(val value: SessionActiveClientRemovedAction) : StateAction
@JvmInline value class StateActionSessionWorkingDirectorySet(val value: SessionWorkingDirectorySetAction) : StateAction
@JvmInline value class StateActionSessionWorkingDirectoryRemoved(val value: SessionWorkingDirectoryRemovedAction) : StateAction
@JvmInline value class StateActionSessionWorkingDirectoryReplaced(val value: SessionWorkingDirectoryReplacedAction) : StateAction
@JvmInline value class StateActionChatWorkingDirectorySet(val value: ChatWorkingDirectorySetAction) : StateAction
@JvmInline value class StateActionChatWorkingDirectoryRemoved(val value: ChatWorkingDirectoryRemovedAction) : StateAction
@JvmInline value class StateActionSessionInputNeededSet(val value: SessionInputNeededSetAction) : StateAction
@JvmInline value class StateActionSessionInputNeededRemoved(val value: SessionInputNeededRemovedAction) : StateAction
@JvmInline value class StateActionChatPendingMessageSet(val value: ChatPendingMessageSetAction) : StateAction
@JvmInline value class StateActionChatPendingMessageRemoved(val value: ChatPendingMessageRemovedAction) : StateAction
@JvmInline value class StateActionChatQueuedMessagesReordered(val value: ChatQueuedMessagesReorderedAction) : StateAction
@JvmInline value class StateActionChatDraftChanged(val value: ChatDraftChangedAction) : StateAction
@JvmInline value class StateActionChatIsReadChanged(val value: ChatIsReadChangedAction) : StateAction
@JvmInline value class StateActionChatIsArchivedChanged(val value: ChatIsArchivedChangedAction) : StateAction
@JvmInline value class StateActionChatConfigChanged(val value: ChatConfigChangedAction) : StateAction
@JvmInline value class StateActionChatMoved(val value: ChatMovedAction) : StateAction
@JvmInline value class StateActionChatInputRequested(val value: ChatInputRequestedAction) : StateAction
@JvmInline value class StateActionChatInputAnswerChanged(val value: ChatInputAnswerChangedAction) : StateAction
@JvmInline value class StateActionChatInputCompleted(val value: ChatInputCompletedAction) : StateAction
@JvmInline value class StateActionSessionCustomizationsChanged(val value: SessionCustomizationsChangedAction) : StateAction
@JvmInline value class StateActionSessionCustomizationToggled(val value: SessionCustomizationToggledAction) : StateAction
@JvmInline value class StateActionSessionCustomizationUpdated(val value: SessionCustomizationUpdatedAction) : StateAction
@JvmInline value class StateActionSessionCustomizationRemoved(val value: SessionCustomizationRemovedAction) : StateAction
@JvmInline value class StateActionSessionMcpServerStateChanged(val value: SessionMcpServerStateChangedAction) : StateAction
@JvmInline value class StateActionSessionMcpServerStartRequested(val value: SessionMcpServerStartRequestedAction) : StateAction
@JvmInline value class StateActionSessionMcpServerStopRequested(val value: SessionMcpServerStopRequestedAction) : StateAction
@JvmInline value class StateActionSessionMcpServerBackgroundRequested(val value: SessionMcpServerBackgroundRequestedAction) : StateAction
@JvmInline value class StateActionChatTruncated(val value: ChatTruncatedAction) : StateAction
@JvmInline value class StateActionChatTurnsLoaded(val value: ChatTurnsLoadedAction) : StateAction
@JvmInline value class StateActionChatTurnsMaterialized(val value: ChatTurnsMaterializedAction) : StateAction
@JvmInline value class StateActionSessionConfigChanged(val value: SessionConfigChangedAction) : StateAction
@JvmInline value class StateActionSessionMetaChanged(val value: SessionMetaChangedAction) : StateAction
@JvmInline value class StateActionChangesetStatusChanged(val value: ChangesetStatusChangedAction) : StateAction
@JvmInline value class StateActionChangesetFileSet(val value: ChangesetFileSetAction) : StateAction
@JvmInline value class StateActionChangesetFileRemoved(val value: ChangesetFileRemovedAction) : StateAction
@JvmInline value class StateActionChangesetFilesReviewChanged(val value: ChangesetFilesReviewChangedAction) : StateAction
@JvmInline value class StateActionChangesetContentChanged(val value: ChangesetContentChangedAction) : StateAction
@JvmInline value class StateActionChangesetOperationsChanged(val value: ChangesetOperationsChangedAction) : StateAction
@JvmInline value class StateActionChangesetOperationStatusChanged(val value: ChangesetOperationStatusChangedAction) : StateAction
@JvmInline value class StateActionChangesetCleared(val value: ChangesetClearedAction) : StateAction
@JvmInline value class StateActionAnnotationsSet(val value: AnnotationsSetAction) : StateAction
@JvmInline value class StateActionAnnotationsUpdated(val value: AnnotationsUpdatedAction) : StateAction
@JvmInline value class StateActionAnnotationsRemoved(val value: AnnotationsRemovedAction) : StateAction
@JvmInline value class StateActionAnnotationsEntrySet(val value: AnnotationsEntrySetAction) : StateAction
@JvmInline value class StateActionAnnotationsEntryRemoved(val value: AnnotationsEntryRemovedAction) : StateAction
@JvmInline value class StateActionRootTerminalsChanged(val value: RootTerminalsChangedAction) : StateAction
@JvmInline value class StateActionRootConfigChanged(val value: RootConfigChangedAction) : StateAction
@JvmInline value class StateActionRootModelSourceSet(val value: RootModelSourceSetAction) : StateAction
@JvmInline value class StateActionRootModelSourceRemoved(val value: RootModelSourceRemovedAction) : StateAction
@JvmInline value class StateActionRootModelSourceRegisterRequested(val value: RootModelSourceRegisterRequestedAction) : StateAction
@JvmInline value class StateActionTerminalData(val value: TerminalDataAction) : StateAction
@JvmInline value class StateActionTerminalInput(val value: TerminalInputAction) : StateAction
@JvmInline value class StateActionTerminalResized(val value: TerminalResizedAction) : StateAction
@JvmInline value class StateActionTerminalClaimed(val value: TerminalClaimedAction) : StateAction
@JvmInline value class StateActionTerminalTitleChanged(val value: TerminalTitleChangedAction) : StateAction
@JvmInline value class StateActionTerminalCwdChanged(val value: TerminalCwdChangedAction) : StateAction
@JvmInline value class StateActionTerminalExited(val value: TerminalExitedAction) : StateAction
@JvmInline value class StateActionTerminalCleared(val value: TerminalClearedAction) : StateAction
@JvmInline value class StateActionTerminalCommandDetectionAvailable(val value: TerminalCommandDetectionAvailableAction) : StateAction
@JvmInline value class StateActionTerminalCommandExecuted(val value: TerminalCommandExecutedAction) : StateAction
@JvmInline value class StateActionTerminalCommandFinished(val value: TerminalCommandFinishedAction) : StateAction
@JvmInline value class StateActionResourceWatchChanged(val value: ResourceWatchChangedAction) : StateAction
@JvmInline value class StateActionSearchQueryChanged(val value: SearchQueryChangedAction) : StateAction
@JvmInline value class StateActionSearchResultsChanged(val value: SearchResultsChangedAction) : StateAction
@JvmInline value class StateActionSearchLifecycleChanged(val value: SearchLifecycleChangedAction) : StateAction
@JvmInline value class StateActionModelResponsePart(val value: ModelResponsePartAction) : StateAction
@JvmInline value class StateActionModelResponseDelta(val value: ModelResponseDeltaAction) : StateAction
@JvmInline value class StateActionModelResponseReasoning(val value: ModelResponseReasoningAction) : StateAction
@JvmInline value class StateActionModelResponseLifecycleChanged(val value: ModelResponseLifecycleChangedAction) : StateAction
@JvmInline value class StateActionAutomationCreateRequested(val value: AutomationCreateRequestedAction) : StateAction
@JvmInline value class StateActionAutomationUpdateRequested(val value: AutomationUpdateRequestedAction) : StateAction
@JvmInline value class StateActionAutomationSet(val value: AutomationSetAction) : StateAction
@JvmInline value class StateActionAutomationRemoved(val value: AutomationRemovedAction) : StateAction
@JvmInline value class StateActionAutomationRunLifecycleChanged(val value: AutomationRunLifecycleChangedAction) : StateAction
@JvmInline value class StateActionAutomationRunSessionSet(val value: AutomationRunSessionSetAction) : StateAction
@JvmInline value class StateActionAutomationRunSessionRemoved(val value: AutomationRunSessionRemovedAction) : StateAction
@JvmInline value class StateActionAutomationRunPrimarySessionChanged(val value: AutomationRunPrimarySessionChangedAction) : StateAction
@JvmInline value class StateActionAutomationRunCancelRequested(val value: AutomationRunCancelRequestedAction) : StateAction
@JvmInline value class StateActionUnknown(val raw: JsonObject) : StateAction

internal object StateActionSerializer : KSerializer<StateAction> {
    override val descriptor: SerialDescriptor =
        buildClassSerialDescriptor("StateAction")

    override fun deserialize(decoder: Decoder): StateAction {
        val input = decoder as? JsonDecoder
            ?: error("StateAction can only be deserialized from JSON")
        val element = input.decodeJsonElement()
        val obj = element as? JsonObject
            ?: error("Expected JsonObject for StateAction")
        val type = (obj["type"] as? JsonPrimitive)?.contentOrNull
            ?: return StateActionUnknown(obj)
        return when (type) {
            "root/agentsChanged" -> StateActionRootAgentsChanged(input.json.decodeFromJsonElement(RootAgentsChangedAction.serializer(), element))
            "root/activeSessionsChanged" -> StateActionRootActiveSessionsChanged(input.json.decodeFromJsonElement(RootActiveSessionsChangedAction.serializer(), element))
            "session/ready" -> StateActionSessionReady(input.json.decodeFromJsonElement(SessionReadyAction.serializer(), element))
            "session/creationFailed" -> StateActionSessionCreationFailed(input.json.decodeFromJsonElement(SessionCreationFailedAction.serializer(), element))
            "session/chatAdded" -> StateActionSessionChatAdded(input.json.decodeFromJsonElement(SessionChatAddedAction.serializer(), element))
            "session/chatRemoved" -> StateActionSessionChatRemoved(input.json.decodeFromJsonElement(SessionChatRemovedAction.serializer(), element))
            "session/chatUpdated" -> StateActionSessionChatUpdated(input.json.decodeFromJsonElement(SessionChatUpdatedAction.serializer(), element))
            "session/chatsReordered" -> StateActionSessionChatsReordered(input.json.decodeFromJsonElement(SessionChatsReorderedAction.serializer(), element))
            "session/defaultChatChanged" -> StateActionSessionDefaultChatChanged(input.json.decodeFromJsonElement(SessionDefaultChatChangedAction.serializer(), element))
            "chat/turnStarted" -> StateActionChatTurnStarted(input.json.decodeFromJsonElement(ChatTurnStartedAction.serializer(), element))
            "chat/delta" -> StateActionChatDelta(input.json.decodeFromJsonElement(ChatDeltaAction.serializer(), element))
            "chat/responsePart" -> StateActionChatResponsePart(input.json.decodeFromJsonElement(ChatResponsePartAction.serializer(), element))
            "chat/toolCallStart" -> StateActionChatToolCallStart(input.json.decodeFromJsonElement(ChatToolCallStartAction.serializer(), element))
            "chat/toolCallDelta" -> StateActionChatToolCallDelta(input.json.decodeFromJsonElement(ChatToolCallDeltaAction.serializer(), element))
            "chat/toolCallReady" -> StateActionChatToolCallReady(input.json.decodeFromJsonElement(ChatToolCallReadyAction.serializer(), element))
            "chat/toolCallConfirmed" -> StateActionChatToolCallConfirmed(input.json.decodeFromJsonElement(ChatToolCallConfirmedAction.serializer(), element))
            "chat/toolCallComplete" -> StateActionChatToolCallComplete(input.json.decodeFromJsonElement(ChatToolCallCompleteAction.serializer(), element))
            "chat/toolCallResultConfirmed" -> StateActionChatToolCallResultConfirmed(input.json.decodeFromJsonElement(ChatToolCallResultConfirmedAction.serializer(), element))
            "chat/toolCallContentChanged" -> StateActionChatToolCallContentChanged(input.json.decodeFromJsonElement(ChatToolCallContentChangedAction.serializer(), element))
            "chat/toolCallAuthRequired" -> StateActionChatToolCallAuthRequired(input.json.decodeFromJsonElement(ChatToolCallAuthRequiredAction.serializer(), element))
            "chat/toolCallAuthResolved" -> StateActionChatToolCallAuthResolved(input.json.decodeFromJsonElement(ChatToolCallAuthResolvedAction.serializer(), element))
            "chat/turnComplete" -> StateActionChatTurnComplete(input.json.decodeFromJsonElement(ChatTurnCompleteAction.serializer(), element))
            "chat/turnCancelled" -> StateActionChatTurnCancelled(input.json.decodeFromJsonElement(ChatTurnCancelledAction.serializer(), element))
            "chat/error" -> StateActionChatError(input.json.decodeFromJsonElement(ChatErrorAction.serializer(), element))
            "chat/turnResume" -> StateActionChatTurnResume(input.json.decodeFromJsonElement(ChatTurnResumeAction.serializer(), element))
            "chat/activityChanged" -> StateActionChatActivityChanged(input.json.decodeFromJsonElement(ChatActivityChangedAction.serializer(), element))
            "chat/backgroundWorkSet" -> StateActionChatBackgroundWorkSet(input.json.decodeFromJsonElement(ChatBackgroundWorkSetAction.serializer(), element))
            "chat/backgroundWorkRemoved" -> StateActionChatBackgroundWorkRemoved(input.json.decodeFromJsonElement(ChatBackgroundWorkRemovedAction.serializer(), element))
            "chat/movableChanged" -> StateActionChatMovableChanged(input.json.decodeFromJsonElement(ChatMovableChangedAction.serializer(), element))
            "chat/changesetsChanged" -> StateActionChatChangesetsChanged(input.json.decodeFromJsonElement(ChatChangesetsChangedAction.serializer(), element))
            "chat/repositoriesChanged" -> StateActionChatRepositoriesChanged(input.json.decodeFromJsonElement(ChatRepositoriesChangedAction.serializer(), element))
            "chat/canvasesChanged" -> StateActionChatCanvasesChanged(input.json.decodeFromJsonElement(ChatCanvasesChangedAction.serializer(), element))
            "canvas/stateChanged" -> StateActionCanvasStateChanged(input.json.decodeFromJsonElement(CanvasStateChangedAction.serializer(), element))
            "session/titleChanged" -> StateActionSessionTitleChanged(input.json.decodeFromJsonElement(SessionTitleChangedAction.serializer(), element))
            "chat/usage" -> StateActionChatUsage(input.json.decodeFromJsonElement(ChatUsageAction.serializer(), element))
            "chat/reasoning" -> StateActionChatReasoning(input.json.decodeFromJsonElement(ChatReasoningAction.serializer(), element))
            "session/isReadChanged" -> StateActionSessionIsReadChanged(input.json.decodeFromJsonElement(SessionIsReadChangedAction.serializer(), element))
            "session/isArchivedChanged" -> StateActionSessionIsArchivedChanged(input.json.decodeFromJsonElement(SessionIsArchivedChangedAction.serializer(), element))
            "session/activityChanged" -> StateActionSessionActivityChanged(input.json.decodeFromJsonElement(SessionActivityChangedAction.serializer(), element))
            "session/changesetsChanged" -> StateActionSessionChangesetsChanged(input.json.decodeFromJsonElement(SessionChangesetsChangedAction.serializer(), element))
            "session/repositoriesChanged" -> StateActionSessionRepositoriesChanged(input.json.decodeFromJsonElement(SessionRepositoriesChangedAction.serializer(), element))
            "session/serverToolsChanged" -> StateActionSessionServerToolsChanged(input.json.decodeFromJsonElement(SessionServerToolsChangedAction.serializer(), element))
            "session/activeClientSet" -> StateActionSessionActiveClientSet(input.json.decodeFromJsonElement(SessionActiveClientSetAction.serializer(), element))
            "session/activeClientRemoved" -> StateActionSessionActiveClientRemoved(input.json.decodeFromJsonElement(SessionActiveClientRemovedAction.serializer(), element))
            "session/workingDirectorySet" -> StateActionSessionWorkingDirectorySet(input.json.decodeFromJsonElement(SessionWorkingDirectorySetAction.serializer(), element))
            "session/workingDirectoryRemoved" -> StateActionSessionWorkingDirectoryRemoved(input.json.decodeFromJsonElement(SessionWorkingDirectoryRemovedAction.serializer(), element))
            "session/workingDirectoryReplaced" -> StateActionSessionWorkingDirectoryReplaced(input.json.decodeFromJsonElement(SessionWorkingDirectoryReplacedAction.serializer(), element))
            "chat/workingDirectorySet" -> StateActionChatWorkingDirectorySet(input.json.decodeFromJsonElement(ChatWorkingDirectorySetAction.serializer(), element))
            "chat/workingDirectoryRemoved" -> StateActionChatWorkingDirectoryRemoved(input.json.decodeFromJsonElement(ChatWorkingDirectoryRemovedAction.serializer(), element))
            "session/inputNeededSet" -> StateActionSessionInputNeededSet(input.json.decodeFromJsonElement(SessionInputNeededSetAction.serializer(), element))
            "session/inputNeededRemoved" -> StateActionSessionInputNeededRemoved(input.json.decodeFromJsonElement(SessionInputNeededRemovedAction.serializer(), element))
            "chat/pendingMessageSet" -> StateActionChatPendingMessageSet(input.json.decodeFromJsonElement(ChatPendingMessageSetAction.serializer(), element))
            "chat/pendingMessageRemoved" -> StateActionChatPendingMessageRemoved(input.json.decodeFromJsonElement(ChatPendingMessageRemovedAction.serializer(), element))
            "chat/queuedMessagesReordered" -> StateActionChatQueuedMessagesReordered(input.json.decodeFromJsonElement(ChatQueuedMessagesReorderedAction.serializer(), element))
            "chat/draftChanged" -> StateActionChatDraftChanged(input.json.decodeFromJsonElement(ChatDraftChangedAction.serializer(), element))
            "chat/isReadChanged" -> StateActionChatIsReadChanged(input.json.decodeFromJsonElement(ChatIsReadChangedAction.serializer(), element))
            "chat/isArchivedChanged" -> StateActionChatIsArchivedChanged(input.json.decodeFromJsonElement(ChatIsArchivedChangedAction.serializer(), element))
            "chat/configChanged" -> StateActionChatConfigChanged(input.json.decodeFromJsonElement(ChatConfigChangedAction.serializer(), element))
            "chat/moved" -> StateActionChatMoved(input.json.decodeFromJsonElement(ChatMovedAction.serializer(), element))
            "chat/inputRequested" -> StateActionChatInputRequested(input.json.decodeFromJsonElement(ChatInputRequestedAction.serializer(), element))
            "chat/inputAnswerChanged" -> StateActionChatInputAnswerChanged(input.json.decodeFromJsonElement(ChatInputAnswerChangedAction.serializer(), element))
            "chat/inputCompleted" -> StateActionChatInputCompleted(input.json.decodeFromJsonElement(ChatInputCompletedAction.serializer(), element))
            "session/customizationsChanged" -> StateActionSessionCustomizationsChanged(input.json.decodeFromJsonElement(SessionCustomizationsChangedAction.serializer(), element))
            "session/customizationToggled" -> StateActionSessionCustomizationToggled(input.json.decodeFromJsonElement(SessionCustomizationToggledAction.serializer(), element))
            "session/customizationUpdated" -> StateActionSessionCustomizationUpdated(input.json.decodeFromJsonElement(SessionCustomizationUpdatedAction.serializer(), element))
            "session/customizationRemoved" -> StateActionSessionCustomizationRemoved(input.json.decodeFromJsonElement(SessionCustomizationRemovedAction.serializer(), element))
            "session/mcpServerStateChanged" -> StateActionSessionMcpServerStateChanged(input.json.decodeFromJsonElement(SessionMcpServerStateChangedAction.serializer(), element))
            "session/mcpServerStartRequested" -> StateActionSessionMcpServerStartRequested(input.json.decodeFromJsonElement(SessionMcpServerStartRequestedAction.serializer(), element))
            "session/mcpServerStopRequested" -> StateActionSessionMcpServerStopRequested(input.json.decodeFromJsonElement(SessionMcpServerStopRequestedAction.serializer(), element))
            "session/mcpServerBackgroundRequested" -> StateActionSessionMcpServerBackgroundRequested(input.json.decodeFromJsonElement(SessionMcpServerBackgroundRequestedAction.serializer(), element))
            "chat/truncated" -> StateActionChatTruncated(input.json.decodeFromJsonElement(ChatTruncatedAction.serializer(), element))
            "chat/turnsLoaded" -> StateActionChatTurnsLoaded(input.json.decodeFromJsonElement(ChatTurnsLoadedAction.serializer(), element))
            "chat/turnsMaterialized" -> StateActionChatTurnsMaterialized(input.json.decodeFromJsonElement(ChatTurnsMaterializedAction.serializer(), element))
            "session/configChanged" -> StateActionSessionConfigChanged(input.json.decodeFromJsonElement(SessionConfigChangedAction.serializer(), element))
            "session/metaChanged" -> StateActionSessionMetaChanged(input.json.decodeFromJsonElement(SessionMetaChangedAction.serializer(), element))
            "changeset/statusChanged" -> StateActionChangesetStatusChanged(input.json.decodeFromJsonElement(ChangesetStatusChangedAction.serializer(), element))
            "changeset/fileSet" -> StateActionChangesetFileSet(input.json.decodeFromJsonElement(ChangesetFileSetAction.serializer(), element))
            "changeset/fileRemoved" -> StateActionChangesetFileRemoved(input.json.decodeFromJsonElement(ChangesetFileRemovedAction.serializer(), element))
            "changeset/filesReviewChanged" -> StateActionChangesetFilesReviewChanged(input.json.decodeFromJsonElement(ChangesetFilesReviewChangedAction.serializer(), element))
            "changeset/contentChanged" -> StateActionChangesetContentChanged(input.json.decodeFromJsonElement(ChangesetContentChangedAction.serializer(), element))
            "changeset/operationsChanged" -> StateActionChangesetOperationsChanged(input.json.decodeFromJsonElement(ChangesetOperationsChangedAction.serializer(), element))
            "changeset/operationStatusChanged" -> StateActionChangesetOperationStatusChanged(input.json.decodeFromJsonElement(ChangesetOperationStatusChangedAction.serializer(), element))
            "changeset/cleared" -> StateActionChangesetCleared(input.json.decodeFromJsonElement(ChangesetClearedAction.serializer(), element))
            "annotations/set" -> StateActionAnnotationsSet(input.json.decodeFromJsonElement(AnnotationsSetAction.serializer(), element))
            "annotations/updated" -> StateActionAnnotationsUpdated(input.json.decodeFromJsonElement(AnnotationsUpdatedAction.serializer(), element))
            "annotations/removed" -> StateActionAnnotationsRemoved(input.json.decodeFromJsonElement(AnnotationsRemovedAction.serializer(), element))
            "annotations/entrySet" -> StateActionAnnotationsEntrySet(input.json.decodeFromJsonElement(AnnotationsEntrySetAction.serializer(), element))
            "annotations/entryRemoved" -> StateActionAnnotationsEntryRemoved(input.json.decodeFromJsonElement(AnnotationsEntryRemovedAction.serializer(), element))
            "root/terminalsChanged" -> StateActionRootTerminalsChanged(input.json.decodeFromJsonElement(RootTerminalsChangedAction.serializer(), element))
            "root/configChanged" -> StateActionRootConfigChanged(input.json.decodeFromJsonElement(RootConfigChangedAction.serializer(), element))
            "root/modelSourceSet" -> StateActionRootModelSourceSet(input.json.decodeFromJsonElement(RootModelSourceSetAction.serializer(), element))
            "root/modelSourceRemoved" -> StateActionRootModelSourceRemoved(input.json.decodeFromJsonElement(RootModelSourceRemovedAction.serializer(), element))
            "root/modelSourceRegisterRequested" -> StateActionRootModelSourceRegisterRequested(input.json.decodeFromJsonElement(RootModelSourceRegisterRequestedAction.serializer(), element))
            "terminal/data" -> StateActionTerminalData(input.json.decodeFromJsonElement(TerminalDataAction.serializer(), element))
            "terminal/input" -> StateActionTerminalInput(input.json.decodeFromJsonElement(TerminalInputAction.serializer(), element))
            "terminal/resized" -> StateActionTerminalResized(input.json.decodeFromJsonElement(TerminalResizedAction.serializer(), element))
            "terminal/claimed" -> StateActionTerminalClaimed(input.json.decodeFromJsonElement(TerminalClaimedAction.serializer(), element))
            "terminal/titleChanged" -> StateActionTerminalTitleChanged(input.json.decodeFromJsonElement(TerminalTitleChangedAction.serializer(), element))
            "terminal/cwdChanged" -> StateActionTerminalCwdChanged(input.json.decodeFromJsonElement(TerminalCwdChangedAction.serializer(), element))
            "terminal/exited" -> StateActionTerminalExited(input.json.decodeFromJsonElement(TerminalExitedAction.serializer(), element))
            "terminal/cleared" -> StateActionTerminalCleared(input.json.decodeFromJsonElement(TerminalClearedAction.serializer(), element))
            "terminal/commandDetectionAvailable" -> StateActionTerminalCommandDetectionAvailable(input.json.decodeFromJsonElement(TerminalCommandDetectionAvailableAction.serializer(), element))
            "terminal/commandExecuted" -> StateActionTerminalCommandExecuted(input.json.decodeFromJsonElement(TerminalCommandExecutedAction.serializer(), element))
            "terminal/commandFinished" -> StateActionTerminalCommandFinished(input.json.decodeFromJsonElement(TerminalCommandFinishedAction.serializer(), element))
            "resourceWatch/changed" -> StateActionResourceWatchChanged(input.json.decodeFromJsonElement(ResourceWatchChangedAction.serializer(), element))
            "search/queryChanged" -> StateActionSearchQueryChanged(input.json.decodeFromJsonElement(SearchQueryChangedAction.serializer(), element))
            "search/resultsChanged" -> StateActionSearchResultsChanged(input.json.decodeFromJsonElement(SearchResultsChangedAction.serializer(), element))
            "search/lifecycleChanged" -> StateActionSearchLifecycleChanged(input.json.decodeFromJsonElement(SearchLifecycleChangedAction.serializer(), element))
            "modelResponse/part" -> StateActionModelResponsePart(input.json.decodeFromJsonElement(ModelResponsePartAction.serializer(), element))
            "modelResponse/delta" -> StateActionModelResponseDelta(input.json.decodeFromJsonElement(ModelResponseDeltaAction.serializer(), element))
            "modelResponse/reasoning" -> StateActionModelResponseReasoning(input.json.decodeFromJsonElement(ModelResponseReasoningAction.serializer(), element))
            "modelResponse/lifecycleChanged" -> StateActionModelResponseLifecycleChanged(input.json.decodeFromJsonElement(ModelResponseLifecycleChangedAction.serializer(), element))
            "automation/createRequested" -> StateActionAutomationCreateRequested(input.json.decodeFromJsonElement(AutomationCreateRequestedAction.serializer(), element))
            "automation/updateRequested" -> StateActionAutomationUpdateRequested(input.json.decodeFromJsonElement(AutomationUpdateRequestedAction.serializer(), element))
            "automation/set" -> StateActionAutomationSet(input.json.decodeFromJsonElement(AutomationSetAction.serializer(), element))
            "automation/removed" -> StateActionAutomationRemoved(input.json.decodeFromJsonElement(AutomationRemovedAction.serializer(), element))
            "automationRun/lifecycleChanged" -> StateActionAutomationRunLifecycleChanged(input.json.decodeFromJsonElement(AutomationRunLifecycleChangedAction.serializer(), element))
            "automationRun/sessionSet" -> StateActionAutomationRunSessionSet(input.json.decodeFromJsonElement(AutomationRunSessionSetAction.serializer(), element))
            "automationRun/sessionRemoved" -> StateActionAutomationRunSessionRemoved(input.json.decodeFromJsonElement(AutomationRunSessionRemovedAction.serializer(), element))
            "automationRun/primarySessionChanged" -> StateActionAutomationRunPrimarySessionChanged(input.json.decodeFromJsonElement(AutomationRunPrimarySessionChangedAction.serializer(), element))
            "automationRun/cancelRequested" -> StateActionAutomationRunCancelRequested(input.json.decodeFromJsonElement(AutomationRunCancelRequestedAction.serializer(), element))
            else -> StateActionUnknown(obj)
        }
    }

    override fun serialize(encoder: Encoder, value: StateAction) {
        val output = encoder as? JsonEncoder
            ?: error("StateAction can only be serialized to JSON")
        val element: JsonElement = when (value) {
            is StateActionRootAgentsChanged -> output.json.encodeToJsonElement(RootAgentsChangedAction.serializer(), value.value)
            is StateActionRootActiveSessionsChanged -> output.json.encodeToJsonElement(RootActiveSessionsChangedAction.serializer(), value.value)
            is StateActionSessionReady -> output.json.encodeToJsonElement(SessionReadyAction.serializer(), value.value)
            is StateActionSessionCreationFailed -> output.json.encodeToJsonElement(SessionCreationFailedAction.serializer(), value.value)
            is StateActionSessionChatAdded -> output.json.encodeToJsonElement(SessionChatAddedAction.serializer(), value.value)
            is StateActionSessionChatRemoved -> output.json.encodeToJsonElement(SessionChatRemovedAction.serializer(), value.value)
            is StateActionSessionChatUpdated -> output.json.encodeToJsonElement(SessionChatUpdatedAction.serializer(), value.value)
            is StateActionSessionChatsReordered -> output.json.encodeToJsonElement(SessionChatsReorderedAction.serializer(), value.value)
            is StateActionSessionDefaultChatChanged -> output.json.encodeToJsonElement(SessionDefaultChatChangedAction.serializer(), value.value)
            is StateActionChatTurnStarted -> output.json.encodeToJsonElement(ChatTurnStartedAction.serializer(), value.value)
            is StateActionChatDelta -> output.json.encodeToJsonElement(ChatDeltaAction.serializer(), value.value)
            is StateActionChatResponsePart -> output.json.encodeToJsonElement(ChatResponsePartAction.serializer(), value.value)
            is StateActionChatToolCallStart -> output.json.encodeToJsonElement(ChatToolCallStartAction.serializer(), value.value)
            is StateActionChatToolCallDelta -> output.json.encodeToJsonElement(ChatToolCallDeltaAction.serializer(), value.value)
            is StateActionChatToolCallReady -> output.json.encodeToJsonElement(ChatToolCallReadyAction.serializer(), value.value)
            is StateActionChatToolCallConfirmed -> output.json.encodeToJsonElement(ChatToolCallConfirmedAction.serializer(), value.value)
            is StateActionChatToolCallComplete -> output.json.encodeToJsonElement(ChatToolCallCompleteAction.serializer(), value.value)
            is StateActionChatToolCallResultConfirmed -> output.json.encodeToJsonElement(ChatToolCallResultConfirmedAction.serializer(), value.value)
            is StateActionChatToolCallContentChanged -> output.json.encodeToJsonElement(ChatToolCallContentChangedAction.serializer(), value.value)
            is StateActionChatToolCallAuthRequired -> output.json.encodeToJsonElement(ChatToolCallAuthRequiredAction.serializer(), value.value)
            is StateActionChatToolCallAuthResolved -> output.json.encodeToJsonElement(ChatToolCallAuthResolvedAction.serializer(), value.value)
            is StateActionChatTurnComplete -> output.json.encodeToJsonElement(ChatTurnCompleteAction.serializer(), value.value)
            is StateActionChatTurnCancelled -> output.json.encodeToJsonElement(ChatTurnCancelledAction.serializer(), value.value)
            is StateActionChatError -> output.json.encodeToJsonElement(ChatErrorAction.serializer(), value.value)
            is StateActionChatTurnResume -> output.json.encodeToJsonElement(ChatTurnResumeAction.serializer(), value.value)
            is StateActionChatActivityChanged -> output.json.encodeToJsonElement(ChatActivityChangedAction.serializer(), value.value)
            is StateActionChatBackgroundWorkSet -> output.json.encodeToJsonElement(ChatBackgroundWorkSetAction.serializer(), value.value)
            is StateActionChatBackgroundWorkRemoved -> output.json.encodeToJsonElement(ChatBackgroundWorkRemovedAction.serializer(), value.value)
            is StateActionChatMovableChanged -> output.json.encodeToJsonElement(ChatMovableChangedAction.serializer(), value.value)
            is StateActionChatChangesetsChanged -> output.json.encodeToJsonElement(ChatChangesetsChangedAction.serializer(), value.value)
            is StateActionChatRepositoriesChanged -> output.json.encodeToJsonElement(ChatRepositoriesChangedAction.serializer(), value.value)
            is StateActionChatCanvasesChanged -> output.json.encodeToJsonElement(ChatCanvasesChangedAction.serializer(), value.value)
            is StateActionCanvasStateChanged -> output.json.encodeToJsonElement(CanvasStateChangedAction.serializer(), value.value)
            is StateActionSessionTitleChanged -> output.json.encodeToJsonElement(SessionTitleChangedAction.serializer(), value.value)
            is StateActionChatUsage -> output.json.encodeToJsonElement(ChatUsageAction.serializer(), value.value)
            is StateActionChatReasoning -> output.json.encodeToJsonElement(ChatReasoningAction.serializer(), value.value)
            is StateActionSessionIsReadChanged -> output.json.encodeToJsonElement(SessionIsReadChangedAction.serializer(), value.value)
            is StateActionSessionIsArchivedChanged -> output.json.encodeToJsonElement(SessionIsArchivedChangedAction.serializer(), value.value)
            is StateActionSessionActivityChanged -> output.json.encodeToJsonElement(SessionActivityChangedAction.serializer(), value.value)
            is StateActionSessionChangesetsChanged -> output.json.encodeToJsonElement(SessionChangesetsChangedAction.serializer(), value.value)
            is StateActionSessionRepositoriesChanged -> output.json.encodeToJsonElement(SessionRepositoriesChangedAction.serializer(), value.value)
            is StateActionSessionServerToolsChanged -> output.json.encodeToJsonElement(SessionServerToolsChangedAction.serializer(), value.value)
            is StateActionSessionActiveClientSet -> output.json.encodeToJsonElement(SessionActiveClientSetAction.serializer(), value.value)
            is StateActionSessionActiveClientRemoved -> output.json.encodeToJsonElement(SessionActiveClientRemovedAction.serializer(), value.value)
            is StateActionSessionWorkingDirectorySet -> output.json.encodeToJsonElement(SessionWorkingDirectorySetAction.serializer(), value.value)
            is StateActionSessionWorkingDirectoryRemoved -> output.json.encodeToJsonElement(SessionWorkingDirectoryRemovedAction.serializer(), value.value)
            is StateActionSessionWorkingDirectoryReplaced -> output.json.encodeToJsonElement(SessionWorkingDirectoryReplacedAction.serializer(), value.value)
            is StateActionChatWorkingDirectorySet -> output.json.encodeToJsonElement(ChatWorkingDirectorySetAction.serializer(), value.value)
            is StateActionChatWorkingDirectoryRemoved -> output.json.encodeToJsonElement(ChatWorkingDirectoryRemovedAction.serializer(), value.value)
            is StateActionSessionInputNeededSet -> output.json.encodeToJsonElement(SessionInputNeededSetAction.serializer(), value.value)
            is StateActionSessionInputNeededRemoved -> output.json.encodeToJsonElement(SessionInputNeededRemovedAction.serializer(), value.value)
            is StateActionChatPendingMessageSet -> output.json.encodeToJsonElement(ChatPendingMessageSetAction.serializer(), value.value)
            is StateActionChatPendingMessageRemoved -> output.json.encodeToJsonElement(ChatPendingMessageRemovedAction.serializer(), value.value)
            is StateActionChatQueuedMessagesReordered -> output.json.encodeToJsonElement(ChatQueuedMessagesReorderedAction.serializer(), value.value)
            is StateActionChatDraftChanged -> output.json.encodeToJsonElement(ChatDraftChangedAction.serializer(), value.value)
            is StateActionChatIsReadChanged -> output.json.encodeToJsonElement(ChatIsReadChangedAction.serializer(), value.value)
            is StateActionChatIsArchivedChanged -> output.json.encodeToJsonElement(ChatIsArchivedChangedAction.serializer(), value.value)
            is StateActionChatConfigChanged -> output.json.encodeToJsonElement(ChatConfigChangedAction.serializer(), value.value)
            is StateActionChatMoved -> output.json.encodeToJsonElement(ChatMovedAction.serializer(), value.value)
            is StateActionChatInputRequested -> output.json.encodeToJsonElement(ChatInputRequestedAction.serializer(), value.value)
            is StateActionChatInputAnswerChanged -> output.json.encodeToJsonElement(ChatInputAnswerChangedAction.serializer(), value.value)
            is StateActionChatInputCompleted -> output.json.encodeToJsonElement(ChatInputCompletedAction.serializer(), value.value)
            is StateActionSessionCustomizationsChanged -> output.json.encodeToJsonElement(SessionCustomizationsChangedAction.serializer(), value.value)
            is StateActionSessionCustomizationToggled -> output.json.encodeToJsonElement(SessionCustomizationToggledAction.serializer(), value.value)
            is StateActionSessionCustomizationUpdated -> output.json.encodeToJsonElement(SessionCustomizationUpdatedAction.serializer(), value.value)
            is StateActionSessionCustomizationRemoved -> output.json.encodeToJsonElement(SessionCustomizationRemovedAction.serializer(), value.value)
            is StateActionSessionMcpServerStateChanged -> output.json.encodeToJsonElement(SessionMcpServerStateChangedAction.serializer(), value.value)
            is StateActionSessionMcpServerStartRequested -> output.json.encodeToJsonElement(SessionMcpServerStartRequestedAction.serializer(), value.value)
            is StateActionSessionMcpServerStopRequested -> output.json.encodeToJsonElement(SessionMcpServerStopRequestedAction.serializer(), value.value)
            is StateActionSessionMcpServerBackgroundRequested -> output.json.encodeToJsonElement(SessionMcpServerBackgroundRequestedAction.serializer(), value.value)
            is StateActionChatTruncated -> output.json.encodeToJsonElement(ChatTruncatedAction.serializer(), value.value)
            is StateActionChatTurnsLoaded -> output.json.encodeToJsonElement(ChatTurnsLoadedAction.serializer(), value.value)
            is StateActionChatTurnsMaterialized -> output.json.encodeToJsonElement(ChatTurnsMaterializedAction.serializer(), value.value)
            is StateActionSessionConfigChanged -> output.json.encodeToJsonElement(SessionConfigChangedAction.serializer(), value.value)
            is StateActionSessionMetaChanged -> output.json.encodeToJsonElement(SessionMetaChangedAction.serializer(), value.value)
            is StateActionChangesetStatusChanged -> output.json.encodeToJsonElement(ChangesetStatusChangedAction.serializer(), value.value)
            is StateActionChangesetFileSet -> output.json.encodeToJsonElement(ChangesetFileSetAction.serializer(), value.value)
            is StateActionChangesetFileRemoved -> output.json.encodeToJsonElement(ChangesetFileRemovedAction.serializer(), value.value)
            is StateActionChangesetFilesReviewChanged -> output.json.encodeToJsonElement(ChangesetFilesReviewChangedAction.serializer(), value.value)
            is StateActionChangesetContentChanged -> output.json.encodeToJsonElement(ChangesetContentChangedAction.serializer(), value.value)
            is StateActionChangesetOperationsChanged -> output.json.encodeToJsonElement(ChangesetOperationsChangedAction.serializer(), value.value)
            is StateActionChangesetOperationStatusChanged -> output.json.encodeToJsonElement(ChangesetOperationStatusChangedAction.serializer(), value.value)
            is StateActionChangesetCleared -> output.json.encodeToJsonElement(ChangesetClearedAction.serializer(), value.value)
            is StateActionAnnotationsSet -> output.json.encodeToJsonElement(AnnotationsSetAction.serializer(), value.value)
            is StateActionAnnotationsUpdated -> output.json.encodeToJsonElement(AnnotationsUpdatedAction.serializer(), value.value)
            is StateActionAnnotationsRemoved -> output.json.encodeToJsonElement(AnnotationsRemovedAction.serializer(), value.value)
            is StateActionAnnotationsEntrySet -> output.json.encodeToJsonElement(AnnotationsEntrySetAction.serializer(), value.value)
            is StateActionAnnotationsEntryRemoved -> output.json.encodeToJsonElement(AnnotationsEntryRemovedAction.serializer(), value.value)
            is StateActionRootTerminalsChanged -> output.json.encodeToJsonElement(RootTerminalsChangedAction.serializer(), value.value)
            is StateActionRootConfigChanged -> output.json.encodeToJsonElement(RootConfigChangedAction.serializer(), value.value)
            is StateActionRootModelSourceSet -> output.json.encodeToJsonElement(RootModelSourceSetAction.serializer(), value.value)
            is StateActionRootModelSourceRemoved -> output.json.encodeToJsonElement(RootModelSourceRemovedAction.serializer(), value.value)
            is StateActionRootModelSourceRegisterRequested -> output.json.encodeToJsonElement(RootModelSourceRegisterRequestedAction.serializer(), value.value)
            is StateActionTerminalData -> output.json.encodeToJsonElement(TerminalDataAction.serializer(), value.value)
            is StateActionTerminalInput -> output.json.encodeToJsonElement(TerminalInputAction.serializer(), value.value)
            is StateActionTerminalResized -> output.json.encodeToJsonElement(TerminalResizedAction.serializer(), value.value)
            is StateActionTerminalClaimed -> output.json.encodeToJsonElement(TerminalClaimedAction.serializer(), value.value)
            is StateActionTerminalTitleChanged -> output.json.encodeToJsonElement(TerminalTitleChangedAction.serializer(), value.value)
            is StateActionTerminalCwdChanged -> output.json.encodeToJsonElement(TerminalCwdChangedAction.serializer(), value.value)
            is StateActionTerminalExited -> output.json.encodeToJsonElement(TerminalExitedAction.serializer(), value.value)
            is StateActionTerminalCleared -> output.json.encodeToJsonElement(TerminalClearedAction.serializer(), value.value)
            is StateActionTerminalCommandDetectionAvailable -> output.json.encodeToJsonElement(TerminalCommandDetectionAvailableAction.serializer(), value.value)
            is StateActionTerminalCommandExecuted -> output.json.encodeToJsonElement(TerminalCommandExecutedAction.serializer(), value.value)
            is StateActionTerminalCommandFinished -> output.json.encodeToJsonElement(TerminalCommandFinishedAction.serializer(), value.value)
            is StateActionResourceWatchChanged -> output.json.encodeToJsonElement(ResourceWatchChangedAction.serializer(), value.value)
            is StateActionSearchQueryChanged -> output.json.encodeToJsonElement(SearchQueryChangedAction.serializer(), value.value)
            is StateActionSearchResultsChanged -> output.json.encodeToJsonElement(SearchResultsChangedAction.serializer(), value.value)
            is StateActionSearchLifecycleChanged -> output.json.encodeToJsonElement(SearchLifecycleChangedAction.serializer(), value.value)
            is StateActionModelResponsePart -> output.json.encodeToJsonElement(ModelResponsePartAction.serializer(), value.value)
            is StateActionModelResponseDelta -> output.json.encodeToJsonElement(ModelResponseDeltaAction.serializer(), value.value)
            is StateActionModelResponseReasoning -> output.json.encodeToJsonElement(ModelResponseReasoningAction.serializer(), value.value)
            is StateActionModelResponseLifecycleChanged -> output.json.encodeToJsonElement(ModelResponseLifecycleChangedAction.serializer(), value.value)
            is StateActionAutomationCreateRequested -> output.json.encodeToJsonElement(AutomationCreateRequestedAction.serializer(), value.value)
            is StateActionAutomationUpdateRequested -> output.json.encodeToJsonElement(AutomationUpdateRequestedAction.serializer(), value.value)
            is StateActionAutomationSet -> output.json.encodeToJsonElement(AutomationSetAction.serializer(), value.value)
            is StateActionAutomationRemoved -> output.json.encodeToJsonElement(AutomationRemovedAction.serializer(), value.value)
            is StateActionAutomationRunLifecycleChanged -> output.json.encodeToJsonElement(AutomationRunLifecycleChangedAction.serializer(), value.value)
            is StateActionAutomationRunSessionSet -> output.json.encodeToJsonElement(AutomationRunSessionSetAction.serializer(), value.value)
            is StateActionAutomationRunSessionRemoved -> output.json.encodeToJsonElement(AutomationRunSessionRemovedAction.serializer(), value.value)
            is StateActionAutomationRunPrimarySessionChanged -> output.json.encodeToJsonElement(AutomationRunPrimarySessionChangedAction.serializer(), value.value)
            is StateActionAutomationRunCancelRequested -> output.json.encodeToJsonElement(AutomationRunCancelRequestedAction.serializer(), value.value)
            is StateActionUnknown -> value.raw
        }
        output.encodeJsonElement(element)
    }
}
