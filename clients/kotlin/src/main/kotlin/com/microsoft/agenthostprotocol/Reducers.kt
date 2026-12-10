// Reducers.kt — Pure state reducers for AHP protocol channels.
//
// Hand-written Kotlin port of the per-channel reducers in
// `types/channels-*/reducer.ts`. Behaviour parity with the TypeScript
// reference impl is verified by `FixtureDrivenReducerTest`, which replays
// the shared cross-language fixtures in `types/test-cases/reducers/`.

package com.microsoft.agenthostprotocol

import com.microsoft.agenthostprotocol.generated.*
import java.time.Instant
import java.time.format.DateTimeFormatterBuilder
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonPrimitive

// ─── Reducer Interface ──────────────────────────────────────────────────────

/**
 * A pure state reducer: `reduce(state, action)` returns the next state, with
 * no mutation of [state] and no side effects.
 *
 * The companion top-level functions ([rootReducer], [sessionReducer], [chatReducer], [canvasReducer],
 * [terminalReducer], [changesetReducer], [annotationsReducer], [resourceWatchReducer],
 * [searchReducer], [modelResponseReducer], [automationReducer], and [automationRunReducer]) are the
 * canonical implementations.
 * The object instances on this interface ([RootReducer], [SessionReducer], [ChatReducer], [CanvasReducer],
 * [TerminalReducer], [ChangesetReducer], [AnnotationsReducer], [ResourceWatchReducer],
 * [SearchReducer], [ModelResponseReducer], [AutomationReducer], and [AutomationRunReducer]) wrap them
 * for use as values where an instance is needed.
 */
public fun interface Reducer<S, A> {
    public fun reduce(state: S, action: A): S
}

/** Pure root reducer as a [Reducer] instance. Delegates to [rootReducer]. */
public object RootReducer : Reducer<RootState, StateAction> {
    override fun reduce(state: RootState, action: StateAction): RootState =
        rootReducer(state, action)
}

/** Pure session reducer as a [Reducer] instance. Delegates to [sessionReducer]. */
public object SessionReducer : Reducer<SessionState, StateAction> {
    override fun reduce(state: SessionState, action: StateAction): SessionState =
        sessionReducer(state, action)
}

/** Pure chat reducer as a [Reducer] instance. Delegates to [chatReducer]. */
public object ChatReducer : Reducer<ChatState, StateAction> {
    override fun reduce(state: ChatState, action: StateAction): ChatState =
        chatReducer(state, action)
}

/** Pure canvas reducer as a [Reducer] instance. */
public object CanvasReducer : Reducer<CanvasState, StateAction> {
    override fun reduce(state: CanvasState, action: StateAction): CanvasState =
        canvasReducer(state, action)
}

/** Pure terminal reducer as a [Reducer] instance. Delegates to [terminalReducer]. */
public object TerminalReducer : Reducer<TerminalState, StateAction> {
    override fun reduce(state: TerminalState, action: StateAction): TerminalState =
        terminalReducer(state, action)
}

/** Pure changeset reducer as a [Reducer] instance. Delegates to [changesetReducer]. */
public object ChangesetReducer : Reducer<ChangesetState, StateAction> {
    override fun reduce(state: ChangesetState, action: StateAction): ChangesetState =
        changesetReducer(state, action)
}

/** Pure annotations reducer as a [Reducer] instance. Delegates to [annotationsReducer]. */
public object AnnotationsReducer : Reducer<AnnotationsState, StateAction> {
    override fun reduce(state: AnnotationsState, action: StateAction): AnnotationsState =
        annotationsReducer(state, action)
}

/** Pure resource-watch reducer as a [Reducer] instance. Delegates to [resourceWatchReducer]. */
public object ResourceWatchReducer : Reducer<ResourceWatchState, StateAction> {
    override fun reduce(state: ResourceWatchState, action: StateAction): ResourceWatchState =
        resourceWatchReducer(state, action)
}

/** Pure search reducer as a [Reducer] instance. Delegates to [searchReducer]. */
public object SearchReducer : Reducer<SearchState, StateAction> {
    override fun reduce(state: SearchState, action: StateAction): SearchState =
        searchReducer(state, action)
}

/** Pure model-response reducer as a [Reducer] instance. Delegates to [modelResponseReducer]. */
public object ModelResponseReducer : Reducer<ModelResponseState, StateAction> {
    override fun reduce(state: ModelResponseState, action: StateAction): ModelResponseState =
        modelResponseReducer(state, action)
}

/** Pure automation reducer as a [Reducer] instance. Delegates to [automationReducer]. */
public object AutomationReducer : Reducer<AutomationState, StateAction> {
    override fun reduce(state: AutomationState, action: StateAction): AutomationState =
        automationReducer(state, action)
}

/** Pure automation-run reducer as a [Reducer] instance. Delegates to [automationRunReducer]. */
public object AutomationRunReducer : Reducer<AutomationRunState, StateAction> {
    override fun reduce(state: AutomationRunState, action: StateAction): AutomationRunState =
        automationRunReducer(state, action)
}

private val isoTimestampFormatter = DateTimeFormatterBuilder().appendInstant(3).toFormatter()

private fun addMillisecondsToTimestamp(timestamp: String, duration: Long): String =
    isoTimestampFormatter.format(Instant.parse(timestamp).plusMillis(duration))

// ─── Status Bitset Helpers ──────────────────────────────────────────────────

/** Bitmask covering the mutually-exclusive activity bits (bits 0–4). */
private val STATUS_ACTIVITY_MASK: UInt = (1u shl 5) - 1u

/** Sets or clears a metadata flag on a status value. */
private fun withStatusFlag(status: SessionStatus, flag: SessionStatus, set: Boolean): SessionStatus =
    if (set) {
        SessionStatus(status.rawValue or flag.rawValue)
    } else {
        SessionStatus(status.rawValue and flag.rawValue.inv())
    }

/**
 * Whether an entry blocks on the *user*.
 *
 * A client-execution entry is work delegated to a client, not a prompt: the
 * call has already cleared its confirmation gate and is simply running
 * somewhere else. Counting it would report a session as awaiting the user for
 * the entire duration of every client tool call.
 */
private fun awaitsUser(request: SessionInputRequest): Boolean =
    request !is SessionInputRequestToolClientExecution

/**
 * Reflects the session-level [SessionState.inputNeeded] queue into the activity
 * bits of [status]. A queue holding any user-blocking entry promotes the
 * activity to [SessionStatus.INPUT_NEEDED]; draining those entries clears the
 * input-needed-specific bit. Since INPUT_NEEDED implies
 * [SessionStatus.IN_PROGRESS], an unblocked turn falls back to IN_PROGRESS
 * while an already-idle session stays idle. Orthogonal flags (IS_READ /
 * IS_ARCHIVED) are preserved.
 */
private fun withInputNeededStatus(status: SessionStatus, inputNeeded: List<SessionInputRequest>): SessionStatus =
    if (inputNeeded.any(::awaitsUser)) {
        SessionStatus((status.rawValue and STATUS_ACTIVITY_MASK.inv()) or SessionStatus.INPUT_NEEDED.rawValue)
    } else {
        val inputBit = SessionStatus.INPUT_NEEDED.rawValue and SessionStatus.IN_PROGRESS.rawValue.inv()
        SessionStatus(status.rawValue and inputBit.inv())
    }

/** Derives the summary status from live session work, preserving orthogonal flags. */
private fun chatSummaryStatus(state: ChatState, terminalStatus: SessionStatus? = null): SessionStatus {
    val activity: SessionStatus = when {
        terminalStatus != null -> terminalStatus
        hasOpenInputRequest(state) || hasBlockingToolCall(state) ->
            SessionStatus.INPUT_NEEDED
        state.activeTurn != null -> SessionStatus.IN_PROGRESS
        else -> SessionStatus.IDLE
    }
    val preserved = state.status.rawValue and STATUS_ACTIVITY_MASK.inv()
    return SessionStatus(preserved or activity.rawValue)
}

private fun hasOpenInputRequest(state: ChatState): Boolean =
    state.activeTurn?.responseParts?.any { part ->
        part is ResponsePartInputRequest && part.value.response == null
    } == true

/**
 * Returns a state with chat [ChatState.status] recomputed. Use after reducers that
 * change data feeding into [chatSummaryStatus] (e.g. tool call lifecycle
 * transitions that may enter or leave a blocking state).
 */
private fun refreshChatSummaryStatus(state: ChatState): ChatState {
    val status = chatSummaryStatus(state)
    if (status.rawValue == state.status.rawValue) {
        return state
    }
    return state.copy(status = status)
}

/**
 * Returns `true` if the active turn has any tool call blocking on something
 * external to the turn itself — a pending confirmation/result-confirmation,
 * or a tool call paused on MCP authentication.
 */
private fun hasBlockingToolCall(state: ChatState): Boolean {
    val active = state.activeTurn ?: return false
    return active.responseParts.any { part ->
        part is ResponsePartToolCall &&
            (part.value.toolCall is ToolCallStatePendingConfirmation ||
                part.value.toolCall is ToolCallStatePendingResultConfirmation ||
                part.value.toolCall is ToolCallStateAuthRequired)
    }
}

// ─── Tool Call Helpers ──────────────────────────────────────────────────────

/** Common base fields shared by all tool call lifecycle states. */
private data class ToolCallBase(
    val toolCallId: String,
    val toolName: String,
    val displayName: String,
    val intention: String?,
    val toolInput: ToolInput?,
    val contributor: ToolCallContributor?,
    val meta: Map<String, JsonElement>?,
) {
    fun withMeta(meta: Map<String, JsonElement>?): ToolCallBase = copy(meta = meta ?: this.meta)
}

private fun refineToolCallContributor(
    current: ToolCallContributor?,
    next: ToolCallContributor?,
): ToolCallContributor? {
    if (next == null) return current
    if (current is ToolCallContributorClient) {
        if (next is ToolCallContributorClient && next.value.clientId == current.value.clientId) {
            return next
        }
        return current
    }
    if (next is ToolCallContributorClient) return current
    return next
}

private fun toolCallBase(tc: ToolCallState): ToolCallBase = when (tc) {
    is ToolCallStateStreaming -> tc.value.let {
        ToolCallBase(it.toolCallId, it.toolName, it.displayName, it.intention, null, it.contributor, it.meta)
    }
    is ToolCallStatePendingConfirmation -> tc.value.let {
        ToolCallBase(it.toolCallId, it.toolName, it.displayName, it.intention, it.toolInput, it.contributor, it.meta)
    }
    is ToolCallStateRunning -> tc.value.let {
        ToolCallBase(it.toolCallId, it.toolName, it.displayName, it.intention, it.toolInput, it.contributor, it.meta)
    }
    is ToolCallStateAuthRequired -> tc.value.let {
        ToolCallBase(it.toolCallId, it.toolName, it.displayName, it.intention, it.toolInput, it.contributor, it.meta)
    }
    is ToolCallStatePendingResultConfirmation -> tc.value.let {
        ToolCallBase(it.toolCallId, it.toolName, it.displayName, it.intention, it.toolInput, it.contributor, it.meta)
    }
    is ToolCallStateCompleted -> tc.value.let {
        ToolCallBase(it.toolCallId, it.toolName, it.displayName, it.intention, it.toolInput, it.contributor, it.meta)
    }
    is ToolCallStateCancelled -> tc.value.let {
        ToolCallBase(it.toolCallId, it.toolName, it.displayName, it.intention, it.toolInput, it.contributor, it.meta)
    }
    // Forward-compat: unknown lifecycle variants have no extractable base; mirror
    // Rust's `ToolCallState::Unknown(_) => (String::new(), ...)`. Combined with
    // `toolCallIdOf` returning `""`, this guarantees an unknown tool call never
    // matches a real `toolCallId` in delta/lookup paths.
    is ToolCallStateUnknown -> ToolCallBase("", "", "", null, null, null, null)
}

/** Resolves a selected confirmation option by ID from a pending-confirmation state. */
private fun resolveSelectedOption(options: List<ConfirmationOption>?, id: String?): ConfirmationOption? {
    if (id == null || options == null) return null
    return options.firstOrNull { it.id == id }
}

private fun toolCallIdOf(tc: ToolCallState): String = toolCallBase(tc).toolCallId

private fun customizationId(c: Customization): String? = when (c) {
    is CustomizationPlugin -> c.value.id
    is CustomizationDirectory -> c.value.id
    is CustomizationMcpServer -> c.value.id
    // Unknown variants carry an opaque `raw` JSON object — no id to expose.
    // Returning `null` mirrors Rust's `Customization::Unknown(_) => None`, so
    // an unknown container can never collide with a real id during lookups.
    is CustomizationUnknown -> null
}

private fun backgroundWorkId(w: BackgroundWork): String? = when (w) {
    is BackgroundWorkShell -> w.value.id
    is BackgroundWorkSubagent -> w.value.id
    // Kinds from newer hosts still carry the common `id`, so they can be replaced and removed.
    is BackgroundWorkUnknown -> (w.raw["id"] as? JsonPrimitive)?.takeIf { it.isString }?.content
}

private fun sessionInputRequestId(r: SessionInputRequest): String? = when (r) {
    is SessionInputRequestChatInput -> r.value.id
    is SessionInputRequestToolConfirmation -> r.value.id
    is SessionInputRequestToolClientExecution -> r.value.id
    is SessionInputRequestToolAuthentication -> r.value.id
    // Unknown variants carry an opaque `raw` JSON object — no id to expose.
    is SessionInputRequestUnknown -> null
}

private fun customizationChildren(c: Customization): List<ChildCustomization>? = when (c) {
    is CustomizationPlugin -> c.value.children
    is CustomizationDirectory -> c.value.children
    is CustomizationMcpServer -> null
    is CustomizationUnknown -> null
}

private fun withCustomizationChildren(c: Customization, children: List<ChildCustomization>): Customization = when (c) {
    is CustomizationPlugin -> CustomizationPlugin(c.value.copy(children = children))
    is CustomizationDirectory -> CustomizationDirectory(c.value.copy(children = children))
    // Pass-through: we can't structurally edit a payload we don't understand.
    is CustomizationMcpServer -> c
    is CustomizationUnknown -> c
}

private fun effectiveEnablement(enablement: List<CustomizationEnablement>): Boolean = when (val decision = enablement.firstOrNull()) {
    is CustomizationEnablement.Global -> decision.value.enabled
    is CustomizationEnablement.Workspace -> decision.value.enabled
    is CustomizationEnablement.Session -> decision.value.enabled
    null -> true
}

private fun withCustomizationEnablement(c: Customization, enablement: List<CustomizationEnablement>): Customization {
    val enabled = effectiveEnablement(enablement)
    val provenance = enablement.takeIf { it.isNotEmpty() }?.toList()
    return when (c) {
    is CustomizationPlugin -> CustomizationPlugin(c.value.copy(enablement = provenance))
    is CustomizationDirectory -> CustomizationDirectory(c.value.copy(enabled = enabled))
    is CustomizationMcpServer -> CustomizationMcpServer(c.value.copy(enablement = provenance))
    is CustomizationUnknown -> c
    }
}

private fun withChildCustomizationEnablement(c: ChildCustomization, enablement: List<CustomizationEnablement>): ChildCustomization {
    val enabled = effectiveEnablement(enablement)
    val provenance = enablement.takeIf { it.isNotEmpty() }?.toList()
    return when (c) {
    is ChildCustomizationAgent -> ChildCustomizationAgent(c.value.copy(enabled = enabled))
    is ChildCustomizationSkill -> ChildCustomizationSkill(c.value.copy(enabled = enabled))
    is ChildCustomizationPrompt -> ChildCustomizationPrompt(c.value.copy(enabled = enabled))
    is ChildCustomizationRule -> ChildCustomizationRule(c.value.copy(enabled = enabled))
    is ChildCustomizationHook -> ChildCustomizationHook(c.value.copy(enabled = enabled))
    is ChildCustomizationMcpServer -> ChildCustomizationMcpServer(c.value.copy(enablement = provenance))
    is ChildCustomizationUnknown -> c
    }
}

private fun toggleMcpServerSkill(server: McpServerCustomization, id: String, enablement: List<CustomizationEnablement>): McpServerCustomization? {
    val skills = server.children ?: return null
    val index = skills.indexOfFirst { it.id == id }
    if (index < 0) return null
    val updated = skills.toMutableList()
    updated[index] = skills[index].copy(enabled = effectiveEnablement(enablement))
    return server.copy(children = updated)
}

private fun toggleContainerChild(container: Customization, id: String, enablement: List<CustomizationEnablement>): Customization? {
    if (container is CustomizationMcpServer) {
        return toggleMcpServerSkill(container.value, id, enablement)?.let { CustomizationMcpServer(it) }
    }
    val children = customizationChildren(container) ?: return null
    val childIndex = children.indexOfFirst { childCustomizationId(it) == id }
    val updated = children.toMutableList()
    if (childIndex >= 0) {
        updated[childIndex] = withChildCustomizationEnablement(children[childIndex], enablement)
        return withCustomizationChildren(container, updated)
    }
    for (i in children.indices) {
        val child = children[i]
        if (child is ChildCustomizationMcpServer) {
            val toggled = toggleMcpServerSkill(child.value, id, enablement) ?: continue
            updated[i] = ChildCustomizationMcpServer(toggled)
            return withCustomizationChildren(container, updated)
        }
    }
    return null
}

private fun childCustomizationId(c: ChildCustomization): String? = when (c) {
    is ChildCustomizationAgent -> c.value.id
    is ChildCustomizationSkill -> c.value.id
    is ChildCustomizationPrompt -> c.value.id
    is ChildCustomizationRule -> c.value.id
    is ChildCustomizationHook -> c.value.id
    is ChildCustomizationMcpServer -> c.value.id
    is ChildCustomizationUnknown -> null
}

/**
 * Immutably updates the tool call inside a [ToolCallResponsePart] in the
 * active turn's `responseParts` array. Returns [state] unchanged if the
 * active turn or tool call doesn't match.
 */
private fun updateToolCallInParts(
    state: ChatState,
    turnId: String,
    toolCallId: String,
    updater: (ToolCallState) -> ToolCallState,
): ChatState {
    val activeTurn = state.activeTurn ?: return state
    if (activeTurn.id != turnId) return state

    var found = false
    val responseParts = activeTurn.responseParts.map { part ->
        if (part is ResponsePartToolCall && toolCallIdOf(part.value.toolCall) == toolCallId) {
            val updated = updater(part.value.toolCall)
            if (updated === part.value.toolCall) {
                part
            } else {
                found = true
                ResponsePartToolCall(part.value.copy(toolCall = updated))
            }
        } else {
            part
        }
    }
    if (!found) return state
    return state.copy(activeTurn = activeTurn.copy(responseParts = responseParts))
}

/**
 * Immutably updates a response part by `partId` in the active turn.
 * For markdown/reasoning parts, matches on `id`. For tool call parts,
 * matches on `toolCall.toolCallId`.
 */
private fun updateResponsePart(
    state: ChatState,
    turnId: String,
    partId: String,
    updater: (ResponsePart) -> ResponsePart,
): ChatState {
    val activeTurn = state.activeTurn ?: return state
    if (activeTurn.id != turnId) return state

    var found = false
    val responseParts = activeTurn.responseParts.map { part ->
        if (found) part else {
            val id: String? = when (part) {
                is ResponsePartToolCall -> toolCallIdOf(part.value.toolCall)
                is ResponsePartMarkdown -> part.value.id
                is ResponsePartReasoning -> part.value.id
                else -> null
            }
            if (id == partId) {
                found = true
                updater(part)
            } else {
                part
            }
        }
    }
    if (!found) return state
    return state.copy(activeTurn = activeTurn.copy(responseParts = responseParts))
}

/**
 * Ends the active turn, finalizing it into a completed turn record.
 *
 * Tool call parts with non-terminal states are forced to cancelled with
 * [ToolCallCancellationReason.SKIPPED]. Pending permissions / options are
 * stripped from those tool call parts in the process.
 */
private fun endTurn(
    state: ChatState,
    turnId: String,
    duration: Long,
    turnState: TurnState,
    terminalStatus: SessionStatus? = null,
    errorPart: ErrorResponsePart? = null,
): ChatState {
    val active = state.activeTurn ?: return state
    if (active.id != turnId) return state

    val finalizedParts: List<ResponsePart> = active.responseParts.map { part ->
        if (part !is ResponsePartToolCall) return@map part
        val tc = part.value.toolCall
        if (tc is ToolCallStateCompleted || tc is ToolCallStateCancelled) return@map part
        val base = toolCallBase(tc)
        // Streaming has no settled invocationMessage/toolInput yet; the TS
        // reducer normalises invocationMessage to '' and drops toolInput.
        val invocationMessage = when (tc) {
            is ToolCallStateStreaming -> tc.value.invocationMessage
                ?: com.microsoft.agenthostprotocol.generated.StringOrMarkdown.Plain("")
            is ToolCallStatePendingConfirmation -> tc.value.invocationMessage
            is ToolCallStateRunning -> tc.value.invocationMessage
            is ToolCallStateAuthRequired -> tc.value.invocationMessage
            is ToolCallStatePendingResultConfirmation -> tc.value.invocationMessage
            is ToolCallStateCompleted, is ToolCallStateCancelled -> error("filtered above")
            // Mirrors Rust's catch-all (`_ => Default::default()`). An unknown tool
            // call cancelled at turn end becomes a Cancelled state with empty
            // invocation message — destructive, but matches Rust parity exactly.
            is ToolCallStateUnknown -> com.microsoft.agenthostprotocol.generated.StringOrMarkdown.Plain("")
        }
        ResponsePartToolCall(
            part.value.copy(
                toolCall = ToolCallStateCancelled(
                    ToolCallCancelledState(
                        toolCallId = base.toolCallId,
                        toolName = base.toolName,
                        displayName = base.displayName,
                        intention = base.intention,
                        toolInput = base.toolInput,
                        contributor = base.contributor,
                        meta = base.meta,
                        invocationMessage = invocationMessage,
                        status = ToolCallStatus.CANCELLED,
                        reason = ToolCallCancellationReason.SKIPPED,
                    ),
                ),
            ),
        )
    }
    val responseParts = if (errorPart == null) {
        finalizedParts
    } else {
        finalizedParts + ResponsePartError(errorPart)
    }

    // Defensive clamp: `duration` is producer-supplied and opaque to this
    // reducer, but a negative value would be nonsensical to display.
    val turn = MaterializedTurn(
        id = active.id,
        startedAt = active.startedAt,
        duration = maxOf(0L, duration),
        message = active.message,
        responseParts = responseParts,
        usage = active.usage,
        state = turnState,
    )

    val withoutTurn = state.copy(
        turns = state.turns + Turn.Materialized(turn),
        activeTurn = null,
        modifiedAt = addMillisecondsToTimestamp(active.startedAt, turn.duration ?: 0L),
    )
    return withoutTurn.copy(status = chatSummaryStatus(withoutTurn, terminalStatus))
}

private fun upsertInputRequest(state: ChatState, request: ChatInputRequest): ChatState {
    val activeTurn = state.activeTurn ?: return state
    val idx = activeTurn.responseParts.indexOfFirst { part ->
        part is ResponsePartInputRequest
            && part.value.response == null
            && part.value.request.id == request.id
    }
    val updated = activeTurn.responseParts.toMutableList()
    if (idx >= 0) {
        val existing = (updated[idx] as ResponsePartInputRequest).value
        updated[idx] = ResponsePartInputRequest(
            InputRequestResponsePart(
                kind = ResponsePartKind.INPUT_REQUEST,
                request = request.copy(answers = request.answers ?: existing.request.answers),
            ),
        )
    } else {
        updated += ResponsePartInputRequest(
            InputRequestResponsePart(
                kind = ResponsePartKind.INPUT_REQUEST,
                request = request,
            ),
        )
    }
    val next = state.copy(activeTurn = activeTurn.copy(responseParts = updated))
    return next.copy(
        status = withStatusFlag(chatSummaryStatus(next), SessionStatus.IS_READ, false),
    )
}

// ─── Root Reducer ───────────────────────────────────────────────────────────

/**
 * Pure reducer for [RootState]. Handles the root-channel action variants;
 * actions belonging to other channels (or unknown variants) are no-ops that
 * return [state] unchanged.
 */
public fun rootReducer(state: RootState, action: StateAction): RootState = when (action) {
    is StateActionRootAgentsChanged ->
        state.copy(agents = action.value.agents)

    is StateActionRootActiveSessionsChanged ->
        state.copy(activeSessions = action.value.activeSessions)

    is StateActionRootTerminalsChanged ->
        state.copy(terminals = action.value.terminals)

    is StateActionRootConfigChanged -> {
        val config = state.config
        if (config == null) {
            state
        } else {
            val newValues = if (action.value.replace == true) {
                action.value.config
            } else {
                config.values + action.value.config
            }
            state.copy(config = config.copy(values = newValues))
        }
    }

    is StateActionRootModelSourceRegisterRequested -> state

    is StateActionRootModelSourceSet -> {
        val source = action.value.modelSource
        val list = state.modelSources.orEmpty()
        val idx = list.indexOfFirst { it.id == source.id }
        val updated = list.toMutableList()
        if (idx < 0) updated.add(source) else updated[idx] = source
        state.copy(modelSources = updated)
    }

    is StateActionRootModelSourceRemoved -> {
        val list = state.modelSources
        val idx = list?.indexOfFirst { it.id == action.value.modelSourceId } ?: -1
        if (list == null || idx < 0) {
            state
        } else {
            state.copy(modelSources = list.toMutableList().apply { removeAt(idx) })
        }
    }

    else -> state
}

// ─── Session Reducer ────────────────────────────────────────────────────────

/**
 * Pure reducer for [SessionState]. Handles all session-channel action
 * variants; actions belonging to other channels (or unknown variants) are
 * no-ops that return [state] unchanged.
 */
public fun sessionReducer(state: SessionState, action: StateAction): SessionState = when (action) {
    is StateActionSessionReady -> state.copy(lifecycle = SessionLifecycle.READY)

    is StateActionSessionCreationFailed -> state.copy(
        lifecycle = SessionLifecycle.FAILED,
        creationError = action.value.error,
    )

    is StateActionSessionChatAdded -> {
        val summary = action.value.summary
        val idx = state.chats.indexOfFirst { it.resource == summary.resource }
        if (idx < 0) {
            state.copy(chats = state.chats + summary)
        } else {
            val updated = state.chats.toMutableList()
            updated[idx] = summary
            state.copy(chats = updated)
        }
    }

    is StateActionSessionChatRemoved -> {
        val chat = action.value.chat
        val idx = state.chats.indexOfFirst { it.resource == chat }
        if (idx < 0) {
            state
        } else {
            val updated = state.chats.toMutableList()
            updated.removeAt(idx)
            state.copy(
                chats = updated,
                defaultChat = if (state.defaultChat == chat) null else state.defaultChat,
            )
        }
    }

    is StateActionSessionChatUpdated -> {
        val a = action.value
        val idx = state.chats.indexOfFirst { it.resource == a.chat }
        if (idx < 0) {
            state
        } else {
            val prior = state.chats[idx]
            val c = a.changes
            val updatedSummary = prior.copy(
                title = c.title ?: prior.title,
                status = c.status ?: prior.status,
                activity = c.activity ?: prior.activity,
                modifiedAt = c.modifiedAt ?: prior.modifiedAt,
                changes = c.changes ?: prior.changes,
                origin = c.origin ?: prior.origin,
                workingDirectories = c.workingDirectories ?: prior.workingDirectories,
            )
            val updated = state.chats.toMutableList()
            updated[idx] = updatedSummary
            state.copy(chats = updated)
        }
    }

    is StateActionSessionDefaultChatChanged -> state.copy(defaultChat = action.value.defaultChat)

    is StateActionSessionChatsReordered -> {
        val a = action.value
        val summaries = state.chats.associateBy { it.resource }
        if (a.chats.size != state.chats.size || a.chats.toSet().size != state.chats.size) {
            state
        } else {
            val reordered = a.chats.mapNotNull(summaries::get)
            if (reordered.size != state.chats.size) state else state.copy(chats = reordered)
        }
    }

    is StateActionSessionTitleChanged -> state.copy(title = action.value.title)

    is StateActionSessionIsReadChanged -> state.copy(
        status = withStatusFlag(state.status, SessionStatus.IS_READ, action.value.isRead),
    )

    is StateActionSessionIsArchivedChanged -> state.copy(
        status = withStatusFlag(state.status, SessionStatus.IS_ARCHIVED, action.value.isArchived),
    )

    is StateActionSessionActivityChanged -> state.copy(activity = action.value.activity)

    is StateActionSessionChangesetsChanged -> state.copy(changesets = action.value.changesets)

    is StateActionSessionRepositoriesChanged -> state.copy(repositories = action.value.repositories)

    is StateActionSessionConfigChanged -> {
        val a = action.value
        val config = state.config
        if (config == null) state else {
            val newValues = if (a.replace == true) a.config else config.values + a.config
            state.copy(config = config.copy(values = newValues))
        }
    }

    is StateActionSessionMetaChanged -> state.copy(meta = action.value.meta)

    is StateActionSessionServerToolsChanged -> state.copy(serverTools = action.value.tools)

    is StateActionSessionActiveClientSet -> {
        val client = action.value.activeClient
        val idx = state.activeClients.indexOfFirst { it.clientId == client.clientId }
        if (idx < 0) {
            state.copy(activeClients = state.activeClients + client)
        } else {
            val updated = state.activeClients.toMutableList()
            updated[idx] = client
            state.copy(activeClients = updated)
        }
    }

    is StateActionSessionActiveClientRemoved -> {
        val idx = state.activeClients.indexOfFirst { it.clientId == action.value.clientId }
        if (idx < 0) {
            state
        } else {
            val updated = state.activeClients.toMutableList()
            updated.removeAt(idx)
            state.copy(activeClients = updated)
        }
    }

    is StateActionSessionWorkingDirectorySet -> {
        val list = state.workingDirectories ?: emptyList()
        if (list.contains(action.value.directory)) {
            state
        } else {
            state.copy(workingDirectories = list + action.value.directory)
        }
    }

    is StateActionSessionWorkingDirectoryRemoved -> {
        val list = state.workingDirectories
        val idx = list?.indexOf(action.value.directory) ?: -1
        if (list == null || idx < 0) {
            state
        } else {
            val updated = list.toMutableList()
            updated.removeAt(idx)
            state.copy(workingDirectories = updated)
        }
    }

    is StateActionSessionWorkingDirectoryReplaced -> {
        val list = state.workingDirectories
        val idx = list?.indexOf(action.value.directory) ?: -1
        if (list == null || idx < 0) {
            state
        } else {
            val replacementIdx = list.indexOf(action.value.replacement)
            if (replacementIdx in 0 until idx) {
                state.copy(workingDirectories = list.filterIndexed { index, _ -> index != idx })
            } else {
                state.copy(
                    workingDirectories = list.mapIndexedNotNull { index, directory ->
                        when {
                            index == idx -> action.value.replacement
                            directory == action.value.replacement -> null
                            else -> directory
                        }
                    },
                )
            }
        }
    }

    is StateActionSessionInputNeededSet -> {
        val request = action.value.request
        val id = sessionInputRequestId(request)
        if (id == null) state else {
            val list = state.inputNeeded ?: emptyList()
            val idx = list.indexOfFirst { sessionInputRequestId(it) == id }
            val updated = if (idx < 0) {
                list + request
            } else {
                list.toMutableList().also { it[idx] = request }
            }
            state.copy(inputNeeded = updated, status = withInputNeededStatus(state.status, updated))
        }
    }

    is StateActionSessionInputNeededRemoved -> {
        val list = state.inputNeeded
        if (list == null) state else {
            val idx = list.indexOfFirst { sessionInputRequestId(it) == action.value.id }
            if (idx < 0) state else {
                val updated = list.toMutableList()
                updated.removeAt(idx)
                state.copy(
                    inputNeeded = if (updated.isEmpty()) null else updated,
                    status = withInputNeededStatus(state.status, updated),
                )
            }
        }
    }

    is StateActionSessionCustomizationsChanged -> state.copy(customizations = action.value.customizations)

    is StateActionSessionCustomizationToggled -> {
        val a = action.value
        val list = state.customizations
        if (list == null) state else {
            val idx = list.indexOfFirst { customizationId(it) == a.id }
            if (idx >= 0) {
                val updated = list.toMutableList()
                updated[idx] = withCustomizationEnablement(updated[idx], a.enablement)
                state.copy(customizations = updated)
            } else run {
                for (i in list.indices) {
                    val toggled = toggleContainerChild(list[i], a.id, a.enablement) ?: continue
                    val updated = list.toMutableList()
                    updated[i] = toggled
                    return@run state.copy(customizations = updated)
                }
                state
            }
        }
    }

    is StateActionSessionCustomizationUpdated -> {
        val a = action.value
        val targetId = customizationId(a.customization)
        if (targetId == null) state else {
            val list = state.customizations ?: emptyList()
            val idx = list.indexOfFirst { customizationId(it) == targetId }
            if (idx < 0) state.copy(customizations = list + a.customization) else {
                val updated = list.toMutableList()
                updated[idx] = a.customization
                state.copy(customizations = updated)
            }
        }
    }

    is StateActionSessionCustomizationRemoved -> {
        val a = action.value
        val list = state.customizations
        if (list == null) state else {
            val topIdx = list.indexOfFirst { customizationId(it) == a.id }
            if (topIdx >= 0) {
                val updated = list.toMutableList()
                updated.removeAt(topIdx)
                state.copy(customizations = updated)
            } else {
                var changed = false
                val updated = list.map { container ->
                    val children = customizationChildren(container)
                    if (children == null) container else {
                        val childIdx = children.indexOfFirst { childCustomizationId(it) == a.id }
                        if (childIdx < 0) container else {
                            changed = true
                            val newChildren = children.toMutableList()
                            newChildren.removeAt(childIdx)
                            withCustomizationChildren(container, newChildren)
                        }
                    }
                }
                if (!changed) state else state.copy(customizations = updated)
            }
        }
    }

    is StateActionSessionMcpServerStateChanged -> {
        val a = action.value
        updateMcpServerCustomizationState(state, a.id, a.state, a.channel)
    }

    is StateActionSessionMcpServerStartRequested -> {
        val a = action.value
        updateMcpServerCustomizationState(
            state,
            a.id,
            McpServerStateStarting(McpServerStartingState(McpServerStatus.STARTING)),
            null
        )
    }

    is StateActionSessionMcpServerBackgroundRequested -> {
        val a = action.value
        val entry = findMcpServerCustomization(state, a.id)
        val current = entry?.state
        if (entry == null || current !is McpServerStateStarting || current.value.blocking != true) state
        else updateMcpServerCustomizationState(
            state,
            a.id,
            McpServerStateStarting(current.value.copy(blocking = false)),
            entry.channel
        )
    }

    is StateActionSessionMcpServerStopRequested -> {
        val a = action.value
        updateMcpServerCustomizationState(
            state,
            a.id,
            McpServerStateStopped(McpServerStoppedState(McpServerStatus.STOPPED)),
            null
        )
    }

    else -> state
}

/**
 * Locates the [McpServerCustomization] with [id], searching the top-level list
 * first and then every container's children, using the same lookup rules as
 * [updateMcpServerCustomizationState].
 */
private fun findMcpServerCustomization(state: SessionState, id: String): McpServerCustomization? {
    val list = state.customizations ?: return null
    val top = list.firstOrNull { customizationId(it) == id }
    if (top != null) return (top as? CustomizationMcpServer)?.value
    for (container in list) {
        val children = customizationChildren(container) ?: continue
        val child = children.firstOrNull { childCustomizationId(it) == id } ?: continue
        if (child is ChildCustomizationMcpServer) return child.value
    }
    return null
}

private fun updateMcpServerCustomizationState(
    state: SessionState,
    id: String,
    nextState: McpServerState,
    channel: URI?
): SessionState {
        val list = state.customizations
    return if (list == null) state else {
            val topIdx = list.indexOfFirst { customizationId(it) == id }
            if (topIdx >= 0) {
                val entry = list[topIdx]
                if (entry !is CustomizationMcpServer) state else {
                    val updated = list.toMutableList()
                    updated[topIdx] = CustomizationMcpServer(entry.value.copy(state = nextState, channel = channel))
                    state.copy(customizations = updated)
                }
            } else {
                var changed = false
                val updated = list.map { container ->
                    val children = customizationChildren(container)
                    if (children == null) container else {
                        val childIdx = children.indexOfFirst { childCustomizationId(it) == id }
                        if (childIdx < 0) container else {
                            val child = children[childIdx]
                            if (child !is ChildCustomizationMcpServer) container else {
                                changed = true
                                val newChildren = children.toMutableList()
                                newChildren[childIdx] = ChildCustomizationMcpServer(child.value.copy(state = nextState, channel = channel))
                                withCustomizationChildren(container, newChildren)
                            }
                        }
                    }
                }
                if (!changed) state else state.copy(customizations = updated)
            }
        }
}

// ─── Chat Reducer ───────────────────────────────────────────────────────────

/** Pure reducer for [ChatState]. Handles all chat-channel action variants. */
public fun chatReducer(state: ChatState, action: StateAction): ChatState = when (action) {

    // ── Turn Lifecycle ────────────────────────────────────────────────────

    is StateActionChatTurnStarted -> {
        val a = action.value
        val withTurn = state.copy(
            activeTurn = ActiveTurn(
                id = a.turnId,
                startedAt = a.startedAt,
                message = a.message,
                responseParts = emptyList(),
                usage = null,
            ),
        )
        val withStatus = withTurn.copy(
            status = withStatusFlag(chatSummaryStatus(withTurn), SessionStatus.IS_READ, false),
            modifiedAt = a.startedAt,
        )
        if (a.queuedMessageId == null) {
            withStatus
        } else {
            var next = withStatus
            if (next.steeringMessage?.id == a.queuedMessageId) {
                next = next.copy(steeringMessage = null)
            }
            val queued = next.queuedMessages
            if (queued != null) {
                val filtered = queued.filter { it.id != a.queuedMessageId }
                next = next.copy(queuedMessages = filtered.ifEmpty { null })
            }
            next
        }
    }

    is StateActionChatDelta -> {
        val a = action.value
        updateResponsePart(state, a.turnId, a.partId) { part ->
            if (part is ResponsePartMarkdown) {
                ResponsePartMarkdown(part.value.copy(content = part.value.content + a.content))
            } else {
                part
            }
        }
    }

    is StateActionChatResponsePart -> {
        val a = action.value
        val activeTurn = state.activeTurn
        if (activeTurn == null || activeTurn.id != a.turnId || a.part is ResponsePartError) {
            state
        } else {
            state.copy(
                activeTurn = activeTurn.copy(responseParts = activeTurn.responseParts + a.part),
            )
        }
    }

    is StateActionChatTurnComplete ->
        endTurn(state, action.value.turnId, action.value.duration, TurnState.COMPLETE)

    is StateActionChatTurnCancelled ->
        endTurn(state, action.value.turnId, action.value.duration, TurnState.CANCELLED)

    is StateActionChatError ->
        endTurn(state, action.value.turnId, action.value.duration, TurnState.ERROR, SessionStatus.ERROR, action.value.part)

    is StateActionChatTurnResume -> {
        val a = action.value
        if (state.activeTurn != null || state.turns.isEmpty()) {
            state
        } else {
            val turnIndex = state.turns.lastIndex
            val turn = (state.turns[turnIndex] as? Turn.Materialized)?.value
            if (turn == null || turn.id != a.turnId || turn.state != TurnState.ERROR) {
                state
            } else {
                val errorPart = turn.responseParts.lastOrNull() as? ResponsePartError
                if (errorPart?.value?.resumable != true) {
                    state
                } else {
                    val withTurn = state.copy(
                        turns = state.turns.dropLast(1),
                        activeTurn = ActiveTurn(
                            id = turn.id,
                            startedAt = turn.startedAt ?: state.modifiedAt,
                            message = turn.message,
                            responseParts = turn.responseParts,
                            usage = turn.usage,
                        ),
                    )
                    withTurn.copy(
                        status = withStatusFlag(chatSummaryStatus(withTurn), SessionStatus.IS_READ, false),
                    )
                }
            }
        }
    }

    is StateActionChatActivityChanged ->
        state.copy(activity = action.value.activity)

    is StateActionChatBackgroundWorkSet -> {
        val work = action.value.work
        val id = backgroundWorkId(work)
        if (id == null) state else {
            val list = state.backgroundWork ?: emptyList()
            val idx = list.indexOfFirst { backgroundWorkId(it) == id }
            val updated = if (idx < 0) {
                list + work
            } else {
                list.toMutableList().also { it[idx] = work }
            }
            state.copy(backgroundWork = updated)
        }
    }

    is StateActionChatBackgroundWorkRemoved -> {
        val list = state.backgroundWork
        val idx = list?.indexOfFirst { backgroundWorkId(it) == action.value.id } ?: -1
        if (list == null || idx < 0) {
            state
        } else {
            val next = list.toMutableList()
            next.removeAt(idx)
            state.copy(backgroundWork = next)
        }
    }

    is StateActionChatMovableChanged ->
        state.copy(movable = action.value.movable)

    is StateActionChatChangesetsChanged ->
        state.copy(changesets = action.value.changesets)

    is StateActionChatRepositoriesChanged ->
        state.copy(repositories = action.value.repositories)

    is StateActionChatCanvasesChanged ->
        state.copy(canvases = action.value.canvases)

    is StateActionChatWorkingDirectorySet -> {
        val list = state.workingDirectories ?: emptyList()
        if (list.contains(action.value.directory)) {
            state
        } else {
            state.copy(workingDirectories = list + action.value.directory)
        }
    }

    is StateActionChatWorkingDirectoryRemoved -> {
        val list = state.workingDirectories
        val idx = list?.indexOf(action.value.directory) ?: -1
        if (list == null || idx < 0) {
            state
        } else {
            val updated = list.toMutableList()
            updated.removeAt(idx)
            state.copy(workingDirectories = updated)
        }
    }

    // ── Tool Call State Machine ───────────────────────────────────────────

    is StateActionChatToolCallStart -> {
        val a = action.value
        val activeTurn = state.activeTurn
        if (activeTurn == null || activeTurn.id != a.turnId) {
            state
        } else {
            val newPart = ResponsePartToolCall(
                ToolCallResponsePart(
                    kind = ResponsePartKind.TOOL_CALL,
                    toolCall = ToolCallStateStreaming(
                        ToolCallStreamingState(
                            toolCallId = a.toolCallId,
                            toolName = a.toolName,
                            displayName = a.displayName,
                            intention = a.intention,
                            contributor = a.contributor,
                            meta = a.meta,
                            status = ToolCallStatus.STREAMING,
                        ),
                    ),
                ),
            )
            state.copy(activeTurn = activeTurn.copy(responseParts = activeTurn.responseParts + newPart))
        }
    }

    is StateActionChatToolCallDelta -> {
        val a = action.value
        updateToolCallInParts(state, a.turnId, a.toolCallId) { tc ->
            if (tc !is ToolCallStateStreaming) tc else {
                ToolCallStateStreaming(
                    tc.value.copy(
                        meta = a.meta ?: tc.value.meta,
                        partialInput = a.content?.let { (tc.value.partialInput ?: "") + it }
                            ?: tc.value.partialInput,
                        invocationMessage = a.invocationMessage ?: tc.value.invocationMessage,
                    ),
                )
            }
        }
    }

    is StateActionChatToolCallReady -> {
        val a = action.value
        refreshChatSummaryStatus(
            updateToolCallInParts(state, a.turnId, a.toolCallId) { tc ->
                if (
                    tc !is ToolCallStateStreaming
                    && tc !is ToolCallStateRunning
                    && tc !is ToolCallStatePendingConfirmation
                ) {
                    tc
                } else {
                    val initialBase = toolCallBase(tc)
                    val base = initialBase.copy(
                        intention = a.intention ?: initialBase.intention,
                        toolInput = a.toolInput ?: initialBase.toolInput,
                        contributor = refineToolCallContributor(initialBase.contributor, a.contributor),
                    ).withMeta(a.meta)
                    val pending = (tc as? ToolCallStatePendingConfirmation)?.value
                    if (a.confirmed != null) {
                        ToolCallStateRunning(
                            ToolCallRunningState(
                                toolCallId = base.toolCallId,
                                toolName = base.toolName,
                                displayName = base.displayName,
                                intention = base.intention,
                                toolInput = base.toolInput,
                                contributor = base.contributor,
                                meta = base.meta,
                                invocationMessage = a.invocationMessage,
                                status = ToolCallStatus.RUNNING,
                                confirmed = a.confirmed,
                            ),
                        )
                    } else {
                        ToolCallStatePendingConfirmation(
                            ToolCallPendingConfirmationState(
                                toolCallId = base.toolCallId,
                                toolName = base.toolName,
                                displayName = base.displayName,
                                intention = base.intention,
                                toolInput = base.toolInput,
                                contributor = base.contributor,
                                meta = base.meta,
                                invocationMessage = a.invocationMessage,
                                status = ToolCallStatus.PENDING_CONFIRMATION,
                                confirmationTitle = a.confirmationTitle ?: pending?.confirmationTitle,
                                riskAssessment = a.riskAssessment ?: pending?.riskAssessment,
                                edits = a.edits ?: pending?.edits,
                                editable = a.editable ?: pending?.editable,
                                options = a.options ?: pending?.options,
                            ),
                        )
                    }
                }
            },
        )
    }

    is StateActionChatToolCallConfirmed -> {
        val a = action.value
        refreshChatSummaryStatus(
            updateToolCallInParts(state, a.turnId, a.toolCallId) { tc ->
                if (tc !is ToolCallStatePendingConfirmation) tc else {
                    val base = toolCallBase(tc).withMeta(a.meta)
                    val selectedOption = resolveSelectedOption(tc.value.options, a.selectedOptionId)
                    if (a.approved) {
                        val toolInput = if (
                            a.editedToolInput != null
                            && tc.value.toolInput is ToolInput.Inline
                        ) {
                            ToolInput.Inline(a.editedToolInput)
                        } else {
                            tc.value.toolInput
                        }
                        ToolCallStateRunning(
                            ToolCallRunningState(
                                toolCallId = base.toolCallId,
                                toolName = base.toolName,
                                displayName = base.displayName,
                                intention = base.intention,
                                toolInput = toolInput,
                                contributor = base.contributor,
                                meta = base.meta,
                                invocationMessage = tc.value.invocationMessage,
                                status = ToolCallStatus.RUNNING,
                                confirmed = a.confirmed
                                    ?: ToolCallConfirmationReason.USER_ACTION,
                                selectedOption = selectedOption,
                            ),
                        )
                    } else {
                        ToolCallStateCancelled(
                            ToolCallCancelledState(
                                toolCallId = base.toolCallId,
                                toolName = base.toolName,
                                displayName = base.displayName,
                                intention = base.intention,
                                toolInput = tc.value.toolInput,
                                contributor = base.contributor,
                                meta = base.meta,
                                invocationMessage = tc.value.invocationMessage,
                                status = ToolCallStatus.CANCELLED,
                                reason = a.reason ?: ToolCallCancellationReason.DENIED,
                                reasonMessage = a.reasonMessage,
                                userSuggestion = a.userSuggestion,
                                selectedOption = selectedOption,
                            ),
                        )
                    }
                }
            },
        )
    }

    is StateActionChatToolCallComplete -> {
        val a = action.value
        val result = a.result
        refreshChatSummaryStatus(
            updateToolCallInParts(state, a.turnId, a.toolCallId) { tc ->
                val (invocationMessage, toolInput, confirmed, selectedOption, preAuthContent, fromAuthRequired) = when (tc) {
                    is ToolCallStateRunning -> CompleteCtx(
                        tc.value.invocationMessage,
                        tc.value.toolInput,
                        tc.value.confirmed,
                        tc.value.selectedOption,
                        null,
                    )
                    is ToolCallStatePendingConfirmation -> CompleteCtx(
                        tc.value.invocationMessage,
                        tc.value.toolInput,
                        ToolCallConfirmationReason.NOT_NEEDED,
                        null,
                        null,
                    )
                    // A client MAY cancel an auth-required MCP tool call by dispatching a
                    // failed completion instead of authenticating. A successful completion
                    // is invalid here — execution never resumed after the auth challenge —
                    // and is ignored, leaving the call in auth-required. Any partial content
                    // produced before the call paused for auth is preserved unless the
                    // dispatched result supplies its own content.
                    is ToolCallStateAuthRequired -> {
                        if (result.success) {
                            return@updateToolCallInParts tc
                        }
                        CompleteCtx(
                            tc.value.invocationMessage,
                            tc.value.toolInput,
                            tc.value.confirmed,
                            tc.value.selectedOption,
                            tc.value.content,
                            fromAuthRequired = true,
                        )
                    }
                    else -> return@updateToolCallInParts tc
                }
                val base = toolCallBase(tc).withMeta(a.meta)
                val content = result.content ?: preAuthContent
                // Cancelling from auth-required always completes terminally: the
                // pending auth challenge isn't a "pending result" the client can
                // review, so requiresResultConfirmation is ignored for this path —
                // it must never enter pending-result-confirmation.
                if (a.requiresResultConfirmation == true && !fromAuthRequired) {
                    ToolCallStatePendingResultConfirmation(
                        ToolCallPendingResultConfirmationState(
                            toolCallId = base.toolCallId,
                            toolName = base.toolName,
                            displayName = base.displayName,
                            intention = base.intention,
                            toolInput = toolInput,
                            contributor = base.contributor,
                            meta = base.meta,
                            invocationMessage = invocationMessage,
                            success = result.success,
                            pastTenseMessage = result.pastTenseMessage,
                            content = content,
                            structuredContent = result.structuredContent,
                            resultMetadata = result.resultMetadata,
                            error = result.error,
                            status = ToolCallStatus.PENDING_RESULT_CONFIRMATION,
                            confirmed = confirmed,
                            selectedOption = selectedOption,
                        ),
                    )
                } else {
                    ToolCallStateCompleted(
                        ToolCallCompletedState(
                            toolCallId = base.toolCallId,
                            toolName = base.toolName,
                            displayName = base.displayName,
                            intention = base.intention,
                            toolInput = toolInput,
                            contributor = base.contributor,
                            meta = base.meta,
                            invocationMessage = invocationMessage,
                            success = result.success,
                            pastTenseMessage = result.pastTenseMessage,
                            content = content,
                            structuredContent = result.structuredContent,
                            resultMetadata = result.resultMetadata,
                            error = result.error,
                            status = ToolCallStatus.COMPLETED,
                            confirmed = confirmed,
                            selectedOption = selectedOption,
                        ),
                    )
                }
            },
        )
    }

    is StateActionChatToolCallResultConfirmed -> {
        val a = action.value
        refreshChatSummaryStatus(
            updateToolCallInParts(state, a.turnId, a.toolCallId) { tc ->
                if (tc !is ToolCallStatePendingResultConfirmation) tc else {
                    val base = toolCallBase(tc).withMeta(a.meta)
                    if (a.approved) {
                        ToolCallStateCompleted(
                            ToolCallCompletedState(
                                toolCallId = base.toolCallId,
                                toolName = base.toolName,
                                displayName = base.displayName,
                                intention = base.intention,
                                toolInput = tc.value.toolInput,
                                contributor = base.contributor,
                                meta = base.meta,
                                invocationMessage = tc.value.invocationMessage,
                                success = tc.value.success,
                                pastTenseMessage = tc.value.pastTenseMessage,
                                content = tc.value.content,
                                structuredContent = tc.value.structuredContent,
                                resultMetadata = tc.value.resultMetadata,
                                error = tc.value.error,
                                status = ToolCallStatus.COMPLETED,
                                confirmed = tc.value.confirmed,
                                selectedOption = tc.value.selectedOption,
                            ),
                        )
                    } else {
                        ToolCallStateCancelled(
                            ToolCallCancelledState(
                                toolCallId = base.toolCallId,
                                toolName = base.toolName,
                                displayName = base.displayName,
                                intention = base.intention,
                                toolInput = tc.value.toolInput,
                                contributor = base.contributor,
                                meta = base.meta,
                                invocationMessage = tc.value.invocationMessage,
                                status = ToolCallStatus.CANCELLED,
                                reason = ToolCallCancellationReason.RESULT_DENIED,
                                selectedOption = tc.value.selectedOption,
                            ),
                        )
                    }
                }
            },
        )
    }

    is StateActionChatToolCallContentChanged -> {
        val a = action.value
        updateToolCallInParts(state, a.turnId, a.toolCallId) { tc ->
            if (tc !is ToolCallStateRunning) tc else {
                ToolCallStateRunning(tc.value.copy(meta = a.meta ?: tc.value.meta, content = a.content))
            }
        }
    }

    is StateActionChatToolCallAuthRequired -> {
        val a = action.value
        refreshChatSummaryStatus(
            updateToolCallInParts(state, a.turnId, a.toolCallId) { tc ->
                if (tc !is ToolCallStateRunning) {
                    tc
                } else {
                    val contributor = tc.value.contributor
                    if (contributor !is ToolCallContributorMcp) {
                        tc
                    } else {
                        val base = toolCallBase(tc).withMeta(a.meta)
                        ToolCallStateAuthRequired(
                            ToolCallAuthRequiredState(
                                toolCallId = base.toolCallId,
                                toolName = base.toolName,
                                displayName = base.displayName,
                                intention = base.intention,
                                toolInput = tc.value.toolInput,
                                contributor = contributor,
                                meta = base.meta,
                                invocationMessage = tc.value.invocationMessage,
                                confirmed = tc.value.confirmed,
                                selectedOption = tc.value.selectedOption,
                                status = ToolCallStatus.AUTH_REQUIRED,
                                auth = a.auth,
                                content = tc.value.content,
                            ),
                        )
                    }
                }
            },
        )
    }

    is StateActionChatToolCallAuthResolved -> {
        val a = action.value
        refreshChatSummaryStatus(
            updateToolCallInParts(state, a.turnId, a.toolCallId) { tc ->
                if (tc !is ToolCallStateAuthRequired) {
                    tc
                } else {
                    val base = toolCallBase(tc).withMeta(a.meta)
                    ToolCallStateRunning(
                        ToolCallRunningState(
                            toolCallId = base.toolCallId,
                            toolName = base.toolName,
                            displayName = base.displayName,
                            intention = base.intention,
                            toolInput = tc.value.toolInput,
                            contributor = base.contributor,
                            meta = base.meta,
                            invocationMessage = tc.value.invocationMessage,
                            confirmed = tc.value.confirmed,
                            selectedOption = tc.value.selectedOption,
                            status = ToolCallStatus.RUNNING,
                            content = tc.value.content,
                        ),
                    )
                }
            },
        )
    }

    // ── Metadata ──────────────────────────────────────────────────────────
    is StateActionChatUsage -> {
        val a = action.value
        val activeTurn = state.activeTurn
        if (activeTurn == null || activeTurn.id != a.turnId) {
            state
        } else {
            state.copy(activeTurn = activeTurn.copy(usage = a.usage))
        }
    }

    is StateActionChatReasoning -> {
        val a = action.value
        updateResponsePart(state, a.turnId, a.partId) { part ->
            if (part is ResponsePartReasoning) {
                ResponsePartReasoning(part.value.copy(
                    content = part.value.content + a.content,
                    startedAt = a.startedAt ?: part.value.startedAt,
                    duration = a.duration ?: part.value.duration,
                ))
            } else {
                part
            }
        }
    }
    // ── Truncation ────────────────────────────────────────────────────────

    is StateActionChatTruncated -> {
        val a = action.value
        val turns = if (a.turnId == null) {
            emptyList()
        } else {
            val idx = state.turns.indexOfFirst { it.id == a.turnId }
            if (idx < 0) return@chatReducer state
            state.turns.subList(0, idx + 1).toList()
        }
        val next = state.copy(
            turns = turns,
            turnsNextCursor = if (a.turnId == null) null else state.turnsNextCursor,
            activeTurn = null,
        )
        next.copy(status = chatSummaryStatus(next))
    }

    is StateActionChatTurnsLoaded -> {
        val a = action.value
        val existingIds = state.turns.map { it.id }.toSet()
        val olderTurns = a.turns.filter { it.id !in existingIds }
        state.copy(
            turns = olderTurns + state.turns,
            turnsNextCursor = a.turnsNextCursor,
        )
    }

    is StateActionChatTurnsMaterialized -> {
        val materialized = action.value.turns.associateBy { it.id }
        var changed = false
        val turns = state.turns.map { turn ->
            val replacement = if (turn is Turn.Deferred) materialized[turn.id] else null
            if (replacement == null) {
                turn
            } else {
                changed = true
                Turn.Materialized(replacement)
            }
        }
        if (changed) state.copy(turns = turns) else state
    }

    // ── Session Input Requests ────────────────────────────────────────────

    is StateActionChatInputRequested ->
        upsertInputRequest(state, action.value.request)

    is StateActionChatInputAnswerChanged -> {
        val a = action.value
        val activeTurn = state.activeTurn
        val idx = activeTurn?.responseParts?.indexOfFirst { part ->
            part is ResponsePartInputRequest
                && part.value.response == null
                && part.value.request.id == a.requestId
        } ?: -1
        if (activeTurn == null || idx < 0) {
            state
        } else {
            val part = (activeTurn.responseParts[idx] as ResponsePartInputRequest).value
            val request = part.request
            val answers = (request.answers ?: emptyMap()).toMutableMap()
            if (a.answer == null) {
                answers.remove(a.questionId)
            } else {
                answers[a.questionId] = a.answer
            }
            val newRequest = request.copy(answers = if (answers.isEmpty()) null else answers)
            val updated = activeTurn.responseParts.toMutableList().also {
                it[idx] = ResponsePartInputRequest(part.copy(request = newRequest))
            }
            state.copy(
                activeTurn = activeTurn.copy(responseParts = updated),
            )
        }
    }

    is StateActionChatInputCompleted -> {
        val a = action.value
        val activeTurn = state.activeTurn
        val idx = activeTurn?.responseParts?.indexOfFirst { part ->
            part is ResponsePartInputRequest
                && part.value.response == null
                && part.value.request.id == a.requestId
        } ?: -1
        if (activeTurn == null || idx < 0) {
            state
        } else {
            val part = (activeTurn.responseParts[idx] as ResponsePartInputRequest).value
            val finalAnswers = (part.request.answers ?: emptyMap()) + (a.answers ?: emptyMap())
            val updated = activeTurn.responseParts.toMutableList().also {
                it[idx] = ResponsePartInputRequest(
                    part.copy(
                        request = part.request.copy(answers = finalAnswers.ifEmpty { null }),
                        response = a.response,
                    ),
                )
            }
            val next = state.copy(activeTurn = activeTurn.copy(responseParts = updated))
            next.copy(
                status = chatSummaryStatus(next),
            )
        }
    }

    // ── Pending Messages ──────────────────────────────────────────────────

    is StateActionChatPendingMessageSet -> {
        val a = action.value
        val entry = PendingMessage(id = a.id, kind = a.kind, message = a.message)
        val existing = state.queuedMessages ?: emptyList()
        val idx = existing.indexOfFirst { it.id == a.id }
        val next = existing.toMutableList()
        if (idx < 0) {
            next.add(entry)
        } else {
            next[idx] = entry
        }
        val steeringMessage = when {
            a.kind == PendingMessageKind.STEERING -> entry
            state.steeringMessage?.id == a.id -> null
            else -> state.steeringMessage
        }
        state.copy(queuedMessages = next, steeringMessage = steeringMessage)
    }

    is StateActionChatPendingMessageRemoved -> {
        val a = action.value
        var next = state
        if (a.kind == PendingMessageKind.STEERING && state.steeringMessage?.id == a.id) {
            next = next.copy(steeringMessage = null)
        }
        val existing = state.queuedMessages ?: return@chatReducer next
        val idx = existing.indexOfFirst { it.id == a.id && (it.kind ?: PendingMessageKind.QUEUED) == a.kind }
        if (idx < 0) {
            next
        } else {
            val queuedMessages = existing.toMutableList()
            queuedMessages.removeAt(idx)
            next.copy(queuedMessages = queuedMessages.ifEmpty { null })
        }
    }

    is StateActionChatQueuedMessagesReordered -> {
        val a = action.value
        val existing = state.queuedMessages ?: return@chatReducer state
        val byId = existing.associateBy { it.id }
        val ordered = LinkedHashSet<String>()
        val reordered = mutableListOf<PendingMessage>()
        for (id in a.order) {
            if (id in byId && ordered.add(id)) {
                reordered.add(byId.getValue(id))
            }
        }
        // Append any messages not mentioned in `order`, preserving original order.
        for (m in existing) {
            if (m.id !in ordered) {
                reordered.add(m)
            }
        }
        state.copy(queuedMessages = reordered)
    }

    is StateActionChatDraftChanged -> state.copy(draft = action.value.draft)

    is StateActionChatIsReadChanged -> state.copy(
        status = withStatusFlag(state.status, SessionStatus.IS_READ, action.value.isRead),
    )

    is StateActionChatIsArchivedChanged -> state.copy(
        status = withStatusFlag(state.status, SessionStatus.IS_ARCHIVED, action.value.isArchived),
    )

    is StateActionChatConfigChanged -> {
        val a = action.value
        val current = state.config
        val newValues = if (a.replace == true || current == null) a.config else current.values + a.config
        state.copy(config = current?.copy(values = newValues) ?: ChatConfigState(values = newValues))
    }

    is StateActionChatMoved -> {
        val a = action.value
        val current = state.config
        state.copy(
            provider = a.provider,
            config = when {
                current != null -> current.copy(schema = a.schema)
                a.schema != null -> ChatConfigState(schema = a.schema, values = emptyMap())
                else -> null
            },
        )
    }

    else -> state

}

/**
 * Locally scoped helper for tool-call completion to avoid Pair/Triple noise
 * when carrying the four context fields from the prior tool call state into
 * the new one.
 */
private data class CompleteCtx(
    val invocationMessage: com.microsoft.agenthostprotocol.generated.StringOrMarkdown,
    val toolInput: ToolInput?,
    val confirmed: ToolCallConfirmationReason,
    val selectedOption: ConfirmationOption?,
    val preAuthContent: List<ToolResultContent>?,
    /** Whether this context came from `auth-required` (a cancellation), which forces a terminal completion. */
    val fromAuthRequired: Boolean = false,
)


/** Pure reducer for live canvas state. */
public fun canvasReducer(state: CanvasState, action: StateAction): CanvasState = when (action) {
    is StateActionCanvasStateChanged -> action.value.canvas
    else -> state
}

// ─── Terminal Reducer ───────────────────────────────────────────────────────

/**
 * Pure reducer for [TerminalState]. Handles all terminal-channel action
 * variants; actions belonging to other channels (or unknown variants) are
 * no-ops that return [state] unchanged.
 */
public fun terminalReducer(state: TerminalState, action: StateAction): TerminalState = when (action) {
    is StateActionTerminalData -> {
        val data = action.value.data
        val content = state.content
        val tail = content.lastOrNull()
        val updated: List<TerminalContentPart> = when {
            tail is TerminalContentPartCommand && !tail.value.isComplete ->
                content.toMutableList().also {
                    it[it.lastIndex] = TerminalContentPartCommand(
                        tail.value.copy(output = tail.value.output + data),
                    )
                }
            tail is TerminalContentPartUnclassified ->
                content.toMutableList().also {
                    it[it.lastIndex] = TerminalContentPartUnclassified(
                        tail.value.copy(value = tail.value.value + data),
                    )
                }
            else -> content + TerminalContentPartUnclassified(
                TerminalUnclassifiedPart(type = "unclassified", value = data),
            )
        }
        state.copy(content = updated)
    }

    // Side-effect-only: the server forwards to the pty. No state change.
    is StateActionTerminalInput -> state

    is StateActionTerminalResized -> state.copy(
        cols = action.value.cols,
        rows = action.value.rows,
    )

    is StateActionTerminalClaimed -> state.copy(claim = action.value.claim)

    is StateActionTerminalTitleChanged -> state.copy(title = action.value.title)

    is StateActionTerminalCwdChanged -> state.copy(cwd = action.value.cwd)

    is StateActionTerminalExited -> state.copy(
        lifecycle = TerminalLifecycleStateExited(
            TerminalExitedLifecycleState(
                status = TerminalLifecycleStatus.EXITED,
                exitCode = action.value.exitCode,
            ),
        ),
    )

    is StateActionTerminalCleared -> state.copy(content = emptyList())

    is StateActionTerminalCommandDetectionAvailable ->
        state.copy(supportsCommandDetection = true)

    is StateActionTerminalCommandExecuted -> {
        val a = action.value
        val newPart = TerminalContentPartCommand(
            TerminalCommandPart(
                type = "command",
                commandId = a.commandId,
                commandLine = a.commandLine,
                output = "",
                timestamp = a.timestamp,
                isComplete = false,
            ),
        )
        state.copy(
            content = state.content + newPart,
            supportsCommandDetection = true,
        )
    }

    is StateActionTerminalCommandFinished -> {
        val a = action.value
        val content = state.content.map { part ->
            if (part is TerminalContentPartCommand && part.value.commandId == a.commandId) {
                TerminalContentPartCommand(
                    part.value.copy(
                        isComplete = true,
                        exitCode = a.exitCode,
                        durationMs = a.durationMs,
                    ),
                )
            } else {
                part
            }
        }
        state.copy(content = content)
    }

    else -> state
}

// ─── Changeset Reducer ──────────────────────────────────────────────────────

/**
 * Pure reducer for [ChangesetState]. Handles all changeset-channel action
 * variants; actions belonging to other channels (or unknown variants) are
 * no-ops that return [state] unchanged.
 */
public fun changesetReducer(state: ChangesetState, action: StateAction): ChangesetState = when (action) {
    is StateActionChangesetStatusChanged -> {
        // Carry `error` only when the new status is `Error` so we don't
        // leave a stale error sitting on a recovered changeset.
        if (action.value.status == ChangesetStatus.ERROR) {
            state.copy(status = action.value.status, error = action.value.error)
        } else {
            state.copy(status = action.value.status, error = null)
        }
    }

    is StateActionChangesetFileSet -> {
        val file = action.value.file
        val idx = state.files.indexOfFirst { it.id == file.id }
        if (idx < 0) {
            state.copy(files = state.files + file)
        } else {
            val next = state.files.toMutableList().also { it[idx] = file }
            state.copy(files = next)
        }
    }

    is StateActionChangesetFileRemoved -> {
        val idx = state.files.indexOfFirst { it.id == action.value.fileId }
        if (idx < 0) {
            state
        } else {
            val next: List<ChangesetFile> = state.files.toMutableList().also { it.removeAt(idx) }
            state.copy(files = next)
        }
    }

    is StateActionChangesetFilesReviewChanged -> {
        val ids = action.value.files.toSet()
        var changed = false
        val next = state.files.map { file ->
            if (file.id !in ids || file.reviewed == action.value.reviewed) {
                file
            } else {
                changed = true
                file.copy(reviewed = action.value.reviewed)
            }
        }
        if (changed) state.copy(files = next) else state
    }

    is StateActionChangesetContentChanged ->
        if (action.value.operations == null) {
            state.copy(files = action.value.files)
        } else {
            state.copy(files = action.value.files, operations = action.value.operations)
        }

    is StateActionChangesetOperationsChanged ->
        state.copy(operations = action.value.operations)

    is StateActionChangesetOperationStatusChanged -> {
        val operations = state.operations
        val idx = operations?.indexOfFirst { it.id == action.value.operationId } ?: -1
        if (operations == null || idx < 0) {
            state
        } else {
            // Carry `error` only when the new status is `Error` so we don't
            // leave a stale error on an operation that recovered or started
            // running.
            val current = operations[idx]
            val nextOp = if (action.value.status == ChangesetOperationStatus.ERROR) {
                current.copy(status = action.value.status, error = action.value.error)
            } else {
                current.copy(status = action.value.status, error = null)
            }
            val next = operations.toMutableList().also { it[idx] = nextOp }
            state.copy(operations = next)
        }
    }

    is StateActionChangesetCleared ->
        if (state.files.isEmpty()) state else state.copy(files = emptyList())

    else -> state
}

// ─── Annotations Reducer ──────────────────────────────────────────

/**
 * Pure reducer for [AnnotationsState]. Handles all annotations-channel action
 * variants; actions belonging to other channels (or unknown variants) are
 * no-ops that return [state] unchanged.
 *
 * The single-entry-minimum invariant is enforced by the server, not the
 * reducer — a malformed server that removes an annotation's last entry via
 * `annotations/entryRemoved` would leave an empty annotation, which is
 * observable but not catastrophic.
 */
public fun annotationsReducer(state: AnnotationsState, action: StateAction): AnnotationsState = when (action) {
    is StateActionAnnotationsSet -> {
        val annotation = action.value.annotation
        val idx = state.annotations.indexOfFirst { it.id == annotation.id }
        if (idx < 0) {
            state.copy(annotations = state.annotations + annotation)
        } else {
            val next = state.annotations.toMutableList().also { it[idx] = annotation }
            state.copy(annotations = next)
        }
    }

    is StateActionAnnotationsUpdated -> {
        val idx = state.annotations.indexOfFirst { it.id == action.value.annotationId }
        if (idx < 0) {
            state
        } else {
            val annotation = state.annotations[idx]
            val updated = annotation.copy(
                origin = action.value.origin ?: annotation.origin,
                resource = action.value.resource ?: annotation.resource,
                range = action.value.range ?: annotation.range,
                resolved = action.value.resolved ?: annotation.resolved
            )
            val next = state.annotations.toMutableList().also { it[idx] = updated }
            state.copy(annotations = next)
        }
    }

    is StateActionAnnotationsRemoved -> {
        val idx = state.annotations.indexOfFirst { it.id == action.value.annotationId }
        if (idx < 0) {
            state
        } else {
            val next = state.annotations.toMutableList().also { it.removeAt(idx) }
            state.copy(annotations = next)
        }
    }

    is StateActionAnnotationsEntrySet -> {
        val tIdx = state.annotations.indexOfFirst { it.id == action.value.annotationId }
        if (tIdx < 0) {
            state
        } else {
            val annotation = state.annotations[tIdx]
            val entry = action.value.entry
            val cIdx = annotation.entries.indexOfFirst { it.id == entry.id }
            val nextEntries = if (cIdx < 0) {
                annotation.entries + entry
            } else {
                annotation.entries.toMutableList().also { it[cIdx] = entry }
            }
            val nextAnnotations = state.annotations.toMutableList()
                .also { it[tIdx] = annotation.copy(entries = nextEntries) }
            state.copy(annotations = nextAnnotations)
        }
    }

    is StateActionAnnotationsEntryRemoved -> {
        val tIdx = state.annotations.indexOfFirst { it.id == action.value.annotationId }
        if (tIdx < 0) {
            state
        } else {
            val annotation = state.annotations[tIdx]
            val cIdx = annotation.entries.indexOfFirst { it.id == action.value.entryId }
            if (cIdx < 0) {
                state
            } else {
                val nextEntries: List<AnnotationEntry> = annotation.entries.toMutableList()
                    .also { it.removeAt(cIdx) }
                val nextAnnotations = state.annotations.toMutableList()
                    .also { it[tIdx] = annotation.copy(entries = nextEntries) }
                state.copy(annotations = nextAnnotations)
            }
        }
    }

    else -> state
}

/**
 * Pure reducer for an [ResourceWatchState]. Pattern-matches on the
 * `resourceWatch/changed` action; actions belonging to other channels
 * (or unknown variants) are no-ops that return [state] unchanged.
 *
 * Watches are intentionally event-pass-through: `resourceWatch/changed`
 * delivers events directly to subscribers and the reducer keeps no
 * history of them. The state captured at subscription time is therefore
 * immutable for the life of the watch.
 */
public fun resourceWatchReducer(state: ResourceWatchState, action: StateAction): ResourceWatchState = when (action) {
    is StateActionResourceWatchChanged -> state
    else -> state
}

// ─── Search Reducer ─────────────────────────────────────────────────────────

/**
 * Pure reducer for [SearchState]. Handles the search-channel action variants;
 * actions belonging to other channels (or unknown variants) return [state]
 * unchanged.
 */
public fun searchReducer(state: SearchState, action: StateAction): SearchState = when (action) {
    is StateActionSearchQueryChanged -> state.copy(
        query = action.value.query,
        lifecycle = SearchLifecycleStatePending(SearchPendingLifecycleState(status = SearchLifecycleStatus.PENDING)),
    )
    is StateActionSearchResultsChanged -> if (action.value.replace != true) {
        state.copy(results = state.results + action.value.results)
    } else {
        state.copy(
            results = action.value.results,
            lifecycle = if (state.lifecycle is SearchLifecycleStatePending) {
                SearchLifecycleStateRunning(SearchRunningLifecycleState(status = SearchLifecycleStatus.RUNNING))
            } else {
                state.lifecycle
            },
        )
    }
    is StateActionSearchLifecycleChanged -> state.copy(lifecycle = action.value.lifecycle)
    else -> state
}

// ─── Model Response Reducer ─────────────────────────────────────────────────

/** Whether [state] is completed or failed. An unknown lifecycle is not final. */
private fun isFinalModelResponse(state: ModelResponseState): Boolean =
    state.lifecycle is ModelResponseLifecycleStateCompleted ||
        state.lifecycle is ModelResponseLifecycleStateFailed

/**
 * Replaces the first part that [transform] maps to a non-null value. Returns
 * [state] unchanged when the response is final or no part is selected.
 */
private fun updateModelResponsePart(
    state: ModelResponseState,
    transform: (ModelAssistantPart) -> ModelAssistantPart?,
): ModelResponseState {
    if (isFinalModelResponse(state)) return state
    for ((index, part) in state.parts.withIndex()) {
        val updated = transform(part) ?: continue
        val parts = state.parts.toMutableList()
        parts[index] = updated
        return state.copy(parts = parts)
    }
    return state
}

/**
 * Pure reducer for [ModelResponseState]. Handles the model-response-channel
 * action variants; actions belonging to other channels (or unknown variants)
 * return [state] unchanged.
 */
public fun modelResponseReducer(state: ModelResponseState, action: StateAction): ModelResponseState = when (action) {
    is StateActionModelResponsePart ->
        if (isFinalModelResponse(state)) state else state.copy(parts = state.parts + action.value.part)

    is StateActionModelResponseDelta -> {
        val a = action.value
        updateModelResponsePart(state) { part ->
            if (part is ModelAssistantPartMarkdown && part.value.id == a.partId) {
                ModelAssistantPartMarkdown(part.value.copy(content = part.value.content + a.content))
            } else {
                null
            }
        }
    }

    is StateActionModelResponseReasoning -> {
        val a = action.value
        updateModelResponsePart(state) { part ->
            if (part is ModelAssistantPartReasoning && part.value.id == a.partId) {
                ModelAssistantPartReasoning(part.value.copy(
                    content = part.value.content + a.content,
                    startedAt = a.startedAt ?: part.value.startedAt,
                    duration = a.duration ?: part.value.duration,
                ))
            } else {
                null
            }
        }
    }

    is StateActionModelResponseLifecycleChanged -> state.copy(lifecycle = action.value.lifecycle)
    else -> state
}

// ─── Automation Reducer ─────────────────────────────────────────────────────

/** Pure reducer for [AutomationState]. Handles automation-channel action variants. */
public fun automationReducer(state: AutomationState, action: StateAction): AutomationState = when (action) {
    is StateActionAutomationCreateRequested,
    is StateActionAutomationUpdateRequested,
    -> state

    is StateActionAutomationSet -> {
        val automation = action.value.automation
        val index = state.entries.indexOfFirst { it.resource == automation.resource }
        if (index < 0) {
            state.copy(entries = state.entries + automation)
        } else {
            val entries = state.entries.toMutableList()
            entries[index] = automation
            state.copy(entries = entries)
        }
    }

    is StateActionAutomationRemoved -> {
        val index = state.entries.indexOfFirst { it.resource == action.value.resource }
        if (index < 0) {
            state
        } else {
            val entries = state.entries.toMutableList()
            entries.removeAt(index)
            state.copy(entries = entries)
        }
    }

    else -> state
}

// ─── Automation Run Reducer ─────────────────────────────────────────────────

/** Pure reducer for [AutomationRunState]. Handles automation-run-channel action variants. */
public fun automationRunReducer(state: AutomationRunState, action: StateAction): AutomationRunState = when (action) {
    is StateActionAutomationRunLifecycleChanged ->
        state.copy(lifecycle = action.value.lifecycle)

    is StateActionAutomationRunSessionSet ->
        if (action.value.session in state.sessions) {
            state
        } else {
            state.copy(sessions = state.sessions + action.value.session)
        }

    is StateActionAutomationRunSessionRemoved -> {
        val session = action.value.session
        val index = state.sessions.indexOf(session)
        if (index < 0) {
            state
        } else {
            val sessions = state.sessions.toMutableList()
            sessions.removeAt(index)
            state.copy(
                sessions = sessions,
                primarySession = if (state.primarySession == session) null else state.primarySession,
            )
        }
    }

    is StateActionAutomationRunPrimarySessionChanged ->
        state.copy(primarySession = action.value.primarySession)

    is StateActionAutomationRunCancelRequested -> state

    else -> state
}
