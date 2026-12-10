// Reducers.swift — Pure state reducers for AHP root and session state.
// Hand-written Swift port of types/reducers.ts.

import Foundation

private let iso8601TimestampFormatter: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    return formatter
}()

private let iso8601TimestampParser = ISO8601DateFormatter()

// MARK: - Status Bitset Helpers

/// Bitmask covering the mutually-exclusive activity bits (bits 0–4).
private let statusActivityMask = SessionStatus(rawValue: (1 << 5) - 1)

/// Sets or clears a metadata flag on a status value.
private func withStatusFlag(_ status: SessionStatus, _ flag: SessionStatus, _ set: Bool) -> SessionStatus {
    set ? status.union(flag) : status.subtracting(flag)
}

/// Whether an entry blocks on the *user*.
///
/// `.toolClientExecution` is work delegated to a client, not a prompt: the call
/// has already cleared its confirmation gate and is simply running somewhere
/// else. Counting it would report a session as awaiting the user for the entire
/// duration of every client tool call.
private func awaitsUser(_ request: SessionInputRequest) -> Bool {
    if case .toolClientExecution = request {
        return false
    }
    return true
}

/// Reflects the session-level input queue into the activity bits of `status`.
/// A queue holding any user-blocking entry promotes the activity to
/// `.inputNeeded`; draining those entries clears the input-needed-specific bit.
/// Since `.inputNeeded` implies `.inProgress`, an unblocked turn falls back to
/// `.inProgress` while an already-idle session stays idle. Orthogonal flags
/// (`.isRead` / `.isArchived`) are preserved.
private func withInputNeededStatus(_ status: SessionStatus, _ inputNeeded: [SessionInputRequest]) -> SessionStatus {
    if inputNeeded.contains(where: awaitsUser) {
        return status.subtracting(statusActivityMask).union(.inputNeeded)
    }
    return status.subtracting(SessionStatus.inputNeeded.subtracting(.inProgress))
}

/// Resolves a selected confirmation option by ID from a pending-confirmation state.
private func resolveSelectedOption(_ options: [ConfirmationOption]?, id: String?) -> ConfirmationOption? {
    guard let id, let options else {
        return nil
    }
    return options.first { $0.id == id }
}

private func refineToolCallContributor(_ current: ToolCallContributor?, _ next: ToolCallContributor?) -> ToolCallContributor? {
    guard let next else {
        return current
    }
    if let current, case .client(let currentClient) = current {
        if case .client(let nextClient) = next, nextClient.clientId == currentClient.clientId {
            return next
        }
        return current
    }
    if case .client = next {
        return current
    }
    return next
}

/// Extracts the stable `id` of background work, including kinds from newer hosts.
private func backgroundWorkID(_ w: BackgroundWork) -> String? {
    switch w {
    case .shell(let x): return x.id
    case .subagent(let x): return x.id
    // Kinds from newer hosts still carry the common `id`, so they can be replaced and removed.
    case .unknown(let raw): return (raw.value as? [String: Any])?["id"] as? String
    }
}

/// Extracts the stable `id` of a session input request, or `nil` for unknown variants.
private func sessionInputRequestID(_ r: SessionInputRequest) -> String? {
    switch r {
    case .chatInput(let x): return x.id
    case .toolConfirmation(let x): return x.id
    case .toolClientExecution(let x): return x.id
    case .toolAuthentication(let x): return x.id
    case .unknown: return nil
    }
}

// MARK: - Root Reducer

/// Pure reducer for root state.
public func rootReducer(state: RootState, action: StateAction) -> RootState {
    switch action {
    case .rootAgentsChanged(let a):
        var next = state
        next.agents = a.agents
        return next

    case .rootActiveSessionsChanged(let a):
        var next = state
        next.activeSessions = a.activeSessions
        return next

    case .rootTerminalsChanged(let a):
        var next = state
        next.terminals = a.terminals
        return next

    case .rootConfigChanged(let a):
        guard var config = state.config else {
            return state
        }
        config.values = a.replace == true ? a.config : config.values.merging(a.config) { _, new in new }
        var next = state
        next.config = config
        return next

    case .rootModelSourceSet(let a):
        var next = state
        applyModelSourceSet(&next, a.modelSource)
        return next

    case .rootModelSourceRemoved(let a):
        var next = state
        guard applyModelSourceRemoved(&next, id: a.modelSourceId) else { return state }
        return next

    default:
        return state
    }
}


// MARK: - Chat Reducer

/// Pure reducer for chat state.
public func chatReducer(state: ChatState, action: StateAction) -> ChatState {
    switch action {

    // ── Turn Lifecycle ────────────────────────────────────────────────────

    case .chatTurnStarted(let a):
        var next = state
        next.modifiedAt = a.startedAt
        next.activeTurn = ActiveTurn(
            id: a.turnId,
            startedAt: a.startedAt,
            message: a.message,
            responseParts: [],
            usage: nil
        )
        if let queuedId = a.queuedMessageId {
            if next.steeringMessage?.id == queuedId {
                next.steeringMessage = nil
            }
            if var queued = next.queuedMessages {
                queued.removeAll { $0.id == queuedId }
                next.queuedMessages = queued.isEmpty ? nil : queued
            }
        }
        next.status = withStatusFlag(chatSummaryStatus(next), .isRead, false)
        return next

    case .chatDelta(let a):
        return updateResponsePart(state: state, turnId: a.turnId, partId: a.partId) { part in
            guard case .markdown(var md) = part else { return part }
            md.content += a.content
            return .markdown(md)
        }

    case .chatResponsePart(let a):
        guard var activeTurn = state.activeTurn, activeTurn.id == a.turnId else {
            return state
        }
        if case .error = a.part {
            return state
        }
        activeTurn.responseParts.append(a.part)
        var next = state
        next.activeTurn = activeTurn
        return next

    case .chatTurnComplete(let a):
        return endTurn(state: state, turnId: a.turnId, duration: a.duration, turnState: .complete)

    case .chatTurnCancelled(let a):
        return endTurn(state: state, turnId: a.turnId, duration: a.duration, turnState: .cancelled)

    case .chatError(let a):
        return endTurn(state: state, turnId: a.turnId, duration: a.duration, turnState: .error, terminalStatus: .error, errorPart: a.part)

    case .chatTurnResume(let a):
        guard state.activeTurn == nil,
              case .materialized(let turn) = state.turns.last,
              turn.id == a.turnId,
              turn.state == .error,
              case .error(let errorPart) = turn.responseParts.last,
              errorPart.resumable == true
        else {
            return state
        }

        var next = state
        next.turns.removeLast()
        next.activeTurn = ActiveTurn(
            id: turn.id,
            startedAt: turn.startedAt ?? state.modifiedAt,
            message: turn.message,
            responseParts: turn.responseParts,
            usage: turn.usage
        )
        next.status = withStatusFlag(chatSummaryStatus(next), .isRead, false)
        return next

    case .chatActivityChanged(let a):
        var next = state
        next.activity = a.activity
        return next

    case .chatBackgroundWorkSet(let a):
        guard let id = backgroundWorkID(a.work) else { return state }
        var next = state
        var work = state.backgroundWork ?? []
        if let idx = work.firstIndex(where: { backgroundWorkID($0) == id }) {
            work[idx] = a.work
        } else {
            work.append(a.work)
        }
        next.backgroundWork = work
        return next

    case .chatBackgroundWorkRemoved(let a):
        guard let idx = state.backgroundWork?.firstIndex(where: { backgroundWorkID($0) == a.id }) else { return state }
        var next = state
        next.backgroundWork?.remove(at: idx)
        return next

    case .chatMovableChanged(let a):
        var next = state
        next.movable = a.movable
        return next

    case .chatChangesetsChanged(let a):
        var next = state
        next.changesets = a.changesets
        return next

    case .chatRepositoriesChanged(let a):
        var next = state
        next.repositories = a.repositories
        return next

    case .chatCanvasesChanged(let a):
        var next = state
        next.canvases = a.canvases
        return next

    case .chatWorkingDirectorySet(let a):
        if (state.workingDirectories ?? []).contains(a.directory) { return state }
        var next = state
        next.workingDirectories = (next.workingDirectories ?? []) + [a.directory]
        return next

    case .chatWorkingDirectoryRemoved(let a):
        guard let idx = state.workingDirectories?.firstIndex(of: a.directory) else { return state }
        var next = state
        next.workingDirectories?.remove(at: idx)
        return next

    // ── Tool Call State Machine ───────────────────────────────────────────

    case .chatToolCallStart(let a):
        guard var activeTurn = state.activeTurn, activeTurn.id == a.turnId else {
            return state
        }
        let toolCallPart = ToolCallResponsePart(
            kind: .toolCall,
            toolCall: .streaming(ToolCallStreamingState(
                toolCallId: a.toolCallId,
                toolName: a.toolName,
                displayName: a.displayName,
                intention: a.intention,
                contributor: a.contributor,
                meta: a.meta,
                status: .streaming
            ))
        )
        activeTurn.responseParts.append(.toolCall(toolCallPart))
        var next = state
        next.activeTurn = activeTurn
        return next

    case .chatToolCallDelta(let a):
        return updateToolCall(state: state, turnId: a.turnId, toolCallId: a.toolCallId) { tc in
            guard case .streaming(var s) = tc else { return tc }
            if let content = a.content {
                s.partialInput = (s.partialInput ?? "") + content
            }
            s.invocationMessage = a.invocationMessage ?? s.invocationMessage
            s.meta = a.meta ?? s.meta
            return .streaming(s)
        }

    case .chatToolCallReady(let a):
        return refreshChatSummaryStatus(updateToolCall(state: state, turnId: a.turnId, toolCallId: a.toolCallId) { tc in
            switch tc {
            case .streaming, .running, .pendingConfirmation: break
            default: return tc
            }
            let base = tc.baseFields
            let intention = a.intention ?? base.intention
            let toolInput = a.toolInput ?? base.toolInput
            let contributor = refineToolCallContributor(base.contributor, a.contributor)
            let meta = a.meta ?? base.meta
            let pending: ToolCallPendingConfirmationState?
            if case .pendingConfirmation(let value) = tc {
                pending = value
            } else {
                pending = nil
            }
            if let confirmed = a.confirmed {
                return .running(ToolCallRunningState(
                    toolCallId: base.toolCallId,
                    toolName: base.toolName,
                    displayName: base.displayName,
                    intention: intention,
                    contributor: contributor,
                    meta: meta,
                    invocationMessage: a.invocationMessage,
                    toolInput: toolInput,
                    confirmed: confirmed,
                    status: .running
                ))
            }
            return .pendingConfirmation(ToolCallPendingConfirmationState(
                toolCallId: base.toolCallId,
                toolName: base.toolName,
                displayName: base.displayName,
                intention: intention,
                contributor: contributor,
                meta: meta,
                invocationMessage: a.invocationMessage,
                toolInput: toolInput,
                status: .pendingConfirmation,
                confirmationTitle: a.confirmationTitle ?? pending?.confirmationTitle,
                riskAssessment: a.riskAssessment ?? pending?.riskAssessment,
                edits: a.edits ?? pending?.edits,
                editable: a.editable ?? pending?.editable,
                options: a.options ?? pending?.options
            ))
        })

    case .chatToolCallConfirmed(let a):
        return refreshChatSummaryStatus(updateToolCall(state: state, turnId: a.turnId, toolCallId: a.toolCallId) { tc in
            guard case .pendingConfirmation(let pending) = tc else { return tc }
            let base = tc.baseFields
            let meta = a.meta ?? base.meta
            let selectedOption = resolveSelectedOption(pending.options, id: a.selectedOptionId)
            if a.approved {
                let toolInput: ToolInput?
                if let edited = a.editedToolInput, case .inline = pending.toolInput {
                    toolInput = .inline(edited)
                } else {
                    toolInput = pending.toolInput
                }
                return .running(ToolCallRunningState(
                    toolCallId: base.toolCallId,
                    toolName: base.toolName,
                    displayName: base.displayName,
                    intention: base.intention,
                    contributor: base.contributor,
                    meta: meta,
                    invocationMessage: pending.invocationMessage,
                    toolInput: toolInput,
                    confirmed: a.confirmed ?? .notNeeded,
                    selectedOption: selectedOption,
                    status: .running
                ))
            }
            return .cancelled(ToolCallCancelledState(
                toolCallId: base.toolCallId,
                toolName: base.toolName,
                displayName: base.displayName,
                intention: base.intention,
                contributor: base.contributor,
                meta: meta,
                invocationMessage: pending.invocationMessage,
                toolInput: pending.toolInput,
                status: .cancelled,
                reason: a.reason ?? .denied,
                reasonMessage: a.reasonMessage,
                userSuggestion: a.userSuggestion,
                selectedOption: selectedOption
            ))
        })

    case .chatToolCallComplete(let a):
        return refreshChatSummaryStatus(updateToolCall(state: state, turnId: a.turnId, toolCallId: a.toolCallId) { tc in
            let base = tc.baseFields
            let meta = a.meta ?? base.meta
            let confirmed: ToolCallConfirmationReason
            let invocationMessage: StringOrMarkdown
            let toolInput: ToolInput?
            let selectedOption: ConfirmationOption?
            let preAuthContent: [ToolResultContent]?
            let fromAuthRequired: Bool
            switch tc {
            case .running(let r):
                confirmed = r.confirmed
                invocationMessage = r.invocationMessage
                toolInput = r.toolInput
                selectedOption = r.selectedOption
                preAuthContent = nil
                fromAuthRequired = false
            case .pendingConfirmation(let p):
                confirmed = .notNeeded
                invocationMessage = p.invocationMessage
                toolInput = p.toolInput
                selectedOption = nil
                preAuthContent = nil
                fromAuthRequired = false
            // A client MAY cancel an auth-required MCP tool call by dispatching a
            // failed completion instead of authenticating. A successful completion
            // is invalid here — execution never resumed after the auth challenge —
            // and is ignored, leaving the call in auth-required. Any partial content
            // produced before the call paused for auth is preserved unless the
            // dispatched result supplies its own content.
            case .authRequired(let ar):
                if a.result.success {
                    return tc
                }
                confirmed = ar.confirmed
                invocationMessage = ar.invocationMessage
                toolInput = ar.toolInput
                selectedOption = ar.selectedOption
                preAuthContent = ar.content
                fromAuthRequired = true
            default:
                return tc
            }
            let content = a.result.content ?? preAuthContent

            // Cancelling from auth-required always completes terminally: the
            // pending auth challenge isn't a "pending result" the client can
            // review, so requiresResultConfirmation is ignored for this path —
            // it must never enter pending-result-confirmation.
            if a.requiresResultConfirmation == true && !fromAuthRequired {
                return .pendingResultConfirmation(ToolCallPendingResultConfirmationState(
                    toolCallId: base.toolCallId,
                    toolName: base.toolName,
                    displayName: base.displayName,
                    intention: base.intention,
                    contributor: base.contributor,
                    meta: meta,
                    invocationMessage: invocationMessage,
                    toolInput: toolInput,
                    success: a.result.success,
                    pastTenseMessage: a.result.pastTenseMessage,
                    content: content,
                    structuredContent: a.result.structuredContent,
                    resultMetadata: a.result.resultMetadata,
                    error: a.result.error,
                    confirmed: confirmed,
                    selectedOption: selectedOption,
                    status: .pendingResultConfirmation
                ))
            }
            return .completed(ToolCallCompletedState(
                toolCallId: base.toolCallId,
                toolName: base.toolName,
                displayName: base.displayName,
                intention: base.intention,
                contributor: base.contributor,
                meta: meta,
                invocationMessage: invocationMessage,
                toolInput: toolInput,
                success: a.result.success,
                pastTenseMessage: a.result.pastTenseMessage,
                content: content,
                structuredContent: a.result.structuredContent,
                resultMetadata: a.result.resultMetadata,
                error: a.result.error,
                confirmed: confirmed,
                selectedOption: selectedOption,
                status: .completed
            ))
        })

    case .chatToolCallResultConfirmed(let a):
        return refreshChatSummaryStatus(updateToolCall(state: state, turnId: a.turnId, toolCallId: a.toolCallId) { tc in
            guard case .pendingResultConfirmation(let prc) = tc else { return tc }
            let base = tc.baseFields
            let meta = a.meta ?? base.meta
            if a.approved {
                return .completed(ToolCallCompletedState(
                    toolCallId: base.toolCallId,
                    toolName: base.toolName,
                    displayName: base.displayName,
                    intention: base.intention,
                    contributor: base.contributor,
                    meta: meta,
                    invocationMessage: prc.invocationMessage,
                    toolInput: prc.toolInput,
                    success: prc.success,
                    pastTenseMessage: prc.pastTenseMessage,
                    content: prc.content,
                    structuredContent: prc.structuredContent,
                    resultMetadata: prc.resultMetadata,
                    error: prc.error,
                    confirmed: prc.confirmed,
                    selectedOption: prc.selectedOption,
                    status: .completed
                ))
            }
            return .cancelled(ToolCallCancelledState(
                toolCallId: base.toolCallId,
                toolName: base.toolName,
                displayName: base.displayName,
                intention: base.intention,
                contributor: base.contributor,
                meta: meta,
                invocationMessage: prc.invocationMessage,
                toolInput: prc.toolInput,
                status: .cancelled,
                reason: .resultDenied,
                selectedOption: prc.selectedOption
            ))
        })

    case .chatToolCallContentChanged(let a):
        return updateToolCall(state: state, turnId: a.turnId, toolCallId: a.toolCallId) { tc in
            guard case .running(var r) = tc else { return tc }
            r.meta = a.meta ?? r.meta
            r.content = a.content
            return .running(r)
        }

    case .chatToolCallAuthRequired(let a):
        return refreshChatSummaryStatus(updateToolCall(state: state, turnId: a.turnId, toolCallId: a.toolCallId) { tc in
            guard case .running(let running) = tc else { return tc }
            guard let contributor = running.contributor, case .mcp = contributor else { return tc }

            let base = tc.baseFields
            let meta = a.meta ?? base.meta
            return .authRequired(ToolCallAuthRequiredState(
                toolCallId: base.toolCallId,
                toolName: base.toolName,
                displayName: base.displayName,
                intention: base.intention,
                contributor: contributor,
                meta: meta,
                invocationMessage: running.invocationMessage,
                toolInput: running.toolInput,
                confirmed: running.confirmed,
                selectedOption: running.selectedOption,
                status: .authRequired,
                auth: a.auth,
                content: running.content
            ))
        })

    case .chatToolCallAuthResolved(let a):
        return refreshChatSummaryStatus(updateToolCall(state: state, turnId: a.turnId, toolCallId: a.toolCallId) { tc in
            guard case .authRequired(let authRequired) = tc else { return tc }

            let base = tc.baseFields
            let meta = a.meta ?? base.meta
            return .running(ToolCallRunningState(
                toolCallId: base.toolCallId,
                toolName: base.toolName,
                displayName: base.displayName,
                intention: base.intention,
                contributor: base.contributor,
                meta: meta,
                invocationMessage: authRequired.invocationMessage,
                toolInput: authRequired.toolInput,
                confirmed: authRequired.confirmed,
                selectedOption: authRequired.selectedOption,
                status: .running,
                content: authRequired.content
            ))
        })

    case .chatUsage(let a):
        guard var activeTurn = state.activeTurn, activeTurn.id == a.turnId else {
            return state
        }
        activeTurn.usage = a.usage
        var next = state
        next.activeTurn = activeTurn
        return next

    case .chatReasoning(let a):
        return updateResponsePart(state: state, turnId: a.turnId, partId: a.partId) { part in
            guard case .reasoning(var r) = part else { return part }
            r.content += a.content
            r.startedAt = a.startedAt ?? r.startedAt
            r.duration = a.duration ?? r.duration
            return .reasoning(r)
        }

    // ── Truncation ────────────────────────────────────────────────────────

    case .chatTruncated(let a):
        let turns: [Turn]
        if let turnId = a.turnId {
            guard let idx = state.turns.firstIndex(where: { $0.id == turnId }) else {
                return state
            }
            turns = Array(state.turns.prefix(idx + 1))
        } else {
            turns = []
        }
        var next = state
        next.turns = turns
        if a.turnId == nil {
            next.turnsNextCursor = nil
        }
        next.activeTurn = nil
        next.status = chatSummaryStatus(next)
        return next

    case .chatTurnsLoaded(let a):
        let existingIds = Set(state.turns.map(\.id))
        let olderTurns = a.turns.filter { !existingIds.contains($0.id) }
        var next = state
        next.turns = olderTurns + state.turns
        next.turnsNextCursor = a.turnsNextCursor
        return next

    case .chatTurnsMaterialized(let a):
        let materialized = Dictionary(a.turns.map { ($0.id, $0) }, uniquingKeysWith: { _, last in last })
        var changed = false
        let turns = state.turns.map { turn -> Turn in
            guard case .deferred(let deferred) = turn, let replacement = materialized[deferred.id] else {
                return turn
            }
            changed = true
            return .materialized(replacement)
        }
        guard changed else { return state }
        var next = state
        next.turns = turns
        return next

    // ── Session Input Requests ─────────────────────────────────────────────

    case .chatInputRequested(let a):
        return upsertInputRequest(state: state, request: a.request)

    case .chatInputAnswerChanged(let a):
        guard var activeTurn = state.activeTurn,
              let idx = activeTurn.responseParts.firstIndex(where: { part in
                  guard case .inputRequest(let input) = part else { return false }
                  return input.response == nil && input.request.id == a.requestId
              }),
              case .inputRequest(var part) = activeTurn.responseParts[idx] else {
            return state
        }
        var request = part.request
        var answers = request.answers ?? [:]
        if let answer = a.answer {
            answers[a.questionId] = answer
        } else {
            answers.removeValue(forKey: a.questionId)
        }
        request.answers = answers.isEmpty ? nil : answers
        part.request = request
        activeTurn.responseParts[idx] = .inputRequest(part)
        var next = state
        next.activeTurn = activeTurn
        return next

    case .chatInputCompleted(let a):
        guard var activeTurn = state.activeTurn,
              let idx = activeTurn.responseParts.firstIndex(where: { part in
                  guard case .inputRequest(let input) = part else { return false }
                  return input.response == nil && input.request.id == a.requestId
              }),
              case .inputRequest(var part) = activeTurn.responseParts[idx] else {
            return state
        }
        var finalAnswers = part.request.answers ?? [:]
        if let answers = a.answers {
            for (k, v) in answers {
                finalAnswers[k] = v
            }
        }
        part.request.answers = finalAnswers.isEmpty ? nil : finalAnswers
        part.response = a.response
        activeTurn.responseParts[idx] = .inputRequest(part)
        var next = state
        next.activeTurn = activeTurn
        next.status = chatSummaryStatus(next)
        return next

    // ── Pending Messages ──────────────────────────────────────────────────

    case .chatPendingMessageSet(let a):
        let entry = PendingMessage(id: a.id, kind: a.kind, message: a.message)
        var next = state
        if a.kind == .steering {
            next.steeringMessage = entry
        } else if next.steeringMessage?.id == a.id {
            next.steeringMessage = nil
        }
        var existing = next.queuedMessages ?? []
        if let idx = existing.firstIndex(where: { $0.id == a.id }) {
            existing[idx] = entry
        } else {
            existing.append(entry)
        }
        next.queuedMessages = existing
        return next

    case .chatPendingMessageRemoved(let a):
        var next = state
        if a.kind == .steering && next.steeringMessage?.id == a.id {
            next.steeringMessage = nil
        }
        guard var existing = next.queuedMessages,
              let idx = existing.firstIndex(where: { $0.id == a.id && ($0.kind ?? .queued) == a.kind }) else { return next }
        existing.remove(at: idx)
        next.queuedMessages = existing.isEmpty ? nil : existing
        return next

    case .chatQueuedMessagesReordered(let a):
        guard let existing = state.queuedMessages else { return state }
        let byId = Dictionary(uniqueKeysWithValues: existing.map { ($0.id, $0) })
        var ordered = Set<String>()
        var reordered: [PendingMessage] = a.order.compactMap { id in
            guard let msg = byId[id], !ordered.contains(id) else { return nil }
            ordered.insert(id)
            return msg
        }
        for m in existing where !ordered.contains(m.id) {
            reordered.append(m)
        }
        var next = state
        next.queuedMessages = reordered
        return next

    case .chatDraftChanged(let a):
        var next = state
        next.draft = a.draft
        return next

    case .chatIsReadChanged(let a):
        var next = state
        next.status = withStatusFlag(next.status, .isRead, a.isRead)
        return next

    case .chatIsArchivedChanged(let a):
        var next = state
        next.status = withStatusFlag(next.status, .isArchived, a.isArchived)
        return next

    case .chatConfigChanged(let a):
        var config = state.config ?? ChatConfigState(values: [:])
        config.values = a.replace == true ? a.config : config.values.merging(a.config) { _, new in new }
        var next = state
        next.config = config
        return next

    case .chatMoved(let a):
        var next = state
        next.provider = a.provider
        if var config = next.config {
            config.schema = a.schema
            next.config = config
        } else if let schema = a.schema {
            next.config = ChatConfigState(schema: schema, values: [:])
        }
        return next

    default:
        return state
    }
}

// MARK: - Session Reducer

/// Pure reducer for session state.
public func sessionReducer(state: SessionState, action: StateAction) -> SessionState {
    switch action {

    // ── Lifecycle ──────────────────────────────────────────────────────────

    case .sessionReady:
        var next = state
        next.lifecycle = .ready
        return next

    case .sessionCreationFailed(let a):
        var next = state
        next.lifecycle = .failed
        next.creationError = a.error
        return next

    case .sessionChatAdded(let a):
        var next = state
        if let idx = next.chats.firstIndex(where: { $0.resource == a.summary.resource }) {
            next.chats[idx] = a.summary
        } else {
            next.chats.append(a.summary)
        }
        return next

    case .sessionChatRemoved(let a):
        guard let idx = state.chats.firstIndex(where: { $0.resource == a.chat }) else {
            return state
        }
        var next = state
        next.chats.remove(at: idx)
        if next.defaultChat == a.chat {
            next.defaultChat = nil
        }
        return next

    case .sessionChatUpdated(let a):
        guard let idx = state.chats.firstIndex(where: { $0.resource == a.chat }) else {
            return state
        }
        var next = state
        mergeChatSummaryChanges(&next.chats[idx], changes: a.changes)
        return next

    case .sessionDefaultChatChanged(let a):
        var next = state
        next.defaultChat = a.defaultChat
        return next

    case .sessionChatsReordered(let a):
        guard a.chats.count == state.chats.count, Set(a.chats).count == state.chats.count else {
            return state
        }
        let reordered = a.chats.compactMap { resource in
            state.chats.first { $0.resource == resource }
        }
        guard reordered.count == state.chats.count else {
            return state
        }
        var next = state
        next.chats = reordered
        return next

    // ── Metadata ──────────────────────────────────────────────────────────

    case .sessionTitleChanged(let a):
        var next = state
        next.title = a.title
        return next

    case .sessionIsReadChanged(let a):
        var next = state
        next.status = withStatusFlag(next.status, .isRead, a.isRead)
        return next

    case .sessionIsArchivedChanged(let a):
        var next = state
        next.status = withStatusFlag(next.status, .isArchived, a.isArchived)
        return next

    case .sessionActivityChanged(let a):
        var next = state
        next.activity = a.activity
        return next

    case .sessionChangesetsChanged(let a):
        var next = state
        next.changesets = a.changesets
        return next

    case .sessionRepositoriesChanged(let a):
        var next = state
        next.repositories = a.repositories
        return next

    case .sessionConfigChanged(let a):
        guard var config = state.config else { return state }
        config.values = a.replace == true ? a.config : config.values.merging(a.config) { _, new in new }
        var next = state
        next.config = config
        return next

    case .sessionMetaChanged(let a):
        var next = state
        next.meta = a.meta
        return next

    case .sessionServerToolsChanged(let a):
        var next = state
        next.serverTools = a.tools
        return next

    case .sessionActiveClientSet(let a):
        var next = state
        if let idx = next.activeClients.firstIndex(where: { $0.clientId == a.activeClient.clientId }) {
            next.activeClients[idx] = a.activeClient
        } else {
            next.activeClients.append(a.activeClient)
        }
        return next

    case .sessionActiveClientRemoved(let a):
        guard let idx = state.activeClients.firstIndex(where: { $0.clientId == a.clientId }) else { return state }
        var next = state
        next.activeClients.remove(at: idx)
        return next

    case .sessionWorkingDirectorySet(let a):
        if (state.workingDirectories ?? []).contains(a.directory) { return state }
        var next = state
        next.workingDirectories = (next.workingDirectories ?? []) + [a.directory]
        return next

    case .sessionWorkingDirectoryRemoved(let a):
        guard let idx = state.workingDirectories?.firstIndex(of: a.directory) else { return state }
        var next = state
        next.workingDirectories?.remove(at: idx)
        return next

    case .sessionWorkingDirectoryReplaced(let a):
        guard let directories = state.workingDirectories,
              let idx = directories.firstIndex(of: a.directory) else { return state }
        var next = state
        if let replacementIdx = directories.firstIndex(of: a.replacement), replacementIdx < idx {
            next.workingDirectories = directories.enumerated().compactMap { index, directory in
                index == idx ? nil : directory
            }
        } else {
            next.workingDirectories = directories.enumerated().compactMap { index, directory in
                if index == idx { return a.replacement }
                return directory == a.replacement ? nil : directory
            }
        }
        return next

    case .sessionInputNeededSet(let a):
        guard let id = sessionInputRequestID(a.request) else { return state }
        var next = state
        var list = next.inputNeeded ?? []
        if let idx = list.firstIndex(where: { sessionInputRequestID($0) == id }) {
            list[idx] = a.request
        } else {
            list.append(a.request)
        }
        next.inputNeeded = list
        next.status = withInputNeededStatus(next.status, list)
        return next

    case .sessionInputNeededRemoved(let a):
        guard var list = state.inputNeeded,
              let idx = list.firstIndex(where: { sessionInputRequestID($0) == a.id }) else { return state }
        var next = state
        list.remove(at: idx)
        next.inputNeeded = list.isEmpty ? nil : list
        next.status = withInputNeededStatus(next.status, list)
        return next

    // ── Customizations ──────────────────────────────────────────────────

    case .sessionCustomizationsChanged(let a):
        var next = state
        next.customizations = a.customizations
        return next

    case .sessionCustomizationToggled(let a):
        guard var list = state.customizations else { return state }
        guard toggleCustomization(in: &list, id: a.id, enablement: a.enablement) else { return state }
        var next = state
        next.customizations = list
        return next

    case .sessionCustomizationUpdated(let a):
        var list = state.customizations ?? []
        if let idx = list.firstIndex(where: { customizationId($0) == customizationId(a.customization) }) {
            list[idx] = a.customization
        } else {
            list.append(a.customization)
        }
        var next = state
        next.customizations = list
        return next

    case .sessionCustomizationRemoved(let a):
        guard var list = state.customizations else { return state }
        if let idx = list.firstIndex(where: { customizationId($0) == a.id }) {
            list.remove(at: idx)
            var next = state
            next.customizations = list
            return next
        }
        for containerIdx in list.indices {
            var container = list[containerIdx]
            guard var children = customizationChildren(container) else { continue }
            if let idx = children.firstIndex(where: { childId($0) == a.id }) {
                children.remove(at: idx)
                setCustomizationChildren(&container, children)
                list[containerIdx] = container
                var next = state
                next.customizations = list
                return next
            }
        }
        return state

    case .sessionMcpServerStateChanged(let a):
        return updateMcpServerCustomizationState(state, id: a.id, state: a.state, channel: a.channel)

    case .sessionMcpServerStartRequested(let a):
        return updateMcpServerCustomizationState(
            state,
            id: a.id,
            state: .starting(McpServerStartingState(kind: .starting)),
            channel: nil
        )

    case .sessionMcpServerBackgroundRequested(let a):
        guard let entry = findMcpServerCustomization(state, id: a.id),
              case .starting(var starting) = entry.state,
              starting.blocking == true else { return state }
        starting.blocking = false
        return updateMcpServerCustomizationState(
            state,
            id: a.id,
            state: .starting(starting),
            channel: entry.channel
        )

    case .sessionMcpServerStopRequested(let a):
        return updateMcpServerCustomizationState(
            state,
            id: a.id,
            state: .stopped(McpServerStoppedState(kind: .stopped)),
            channel: nil
        )

    default:
        return state
    }
}

// MARK: - Helpers

private func addMillisecondsToTimestamp(_ timestamp: String, _ duration: Int) -> String {
    guard let start = iso8601TimestampFormatter.date(from: timestamp)
        ?? iso8601TimestampParser.date(from: timestamp) else {
        preconditionFailure("Invalid ISO 8601 timestamp: \(timestamp)")
    }
    return iso8601TimestampFormatter.string(
        from: start.addingTimeInterval(Double(duration) / 1_000)
    )
}

/// Locates the `McpServerCustomization` with `id`, searching the top-level
/// list first and then every container's children, using the same lookup
/// rules as `updateMcpServerCustomizationState`.
private func findMcpServerCustomization(_ state: SessionState, id: String) -> McpServerCustomization? {
    guard let list = state.customizations else { return nil }
    if let top = list.first(where: { customizationId($0) == id }) {
        guard case .mcpServer(let entry) = top else { return nil }
        return entry
    }
    for container in list {
        guard let children = customizationChildren(container),
              let child = children.first(where: { childId($0) == id }),
              case .mcpServer(let entry) = child else { continue }
        return entry
    }
    return nil
}

private func updateMcpServerCustomizationState(
    _ state: SessionState,
    id: String,
    state nextState: McpServerState,
    channel: URI?
) -> SessionState {
    guard var list = state.customizations else { return state }
    if let topIdx = list.firstIndex(where: { customizationId($0) == id }) {
        guard case .mcpServer(var entry) = list[topIdx] else { return state }
        entry.state = nextState
        entry.channel = channel
        list[topIdx] = .mcpServer(entry)
        var next = state
        next.customizations = list
        return next
    }
    for containerIdx in list.indices {
        var container = list[containerIdx]
        guard var children = customizationChildren(container) else { continue }
        guard let childIdx = children.firstIndex(where: { childId($0) == id }) else { continue }
        guard case .mcpServer(var child) = children[childIdx] else { continue }
        child.state = nextState
        child.channel = channel
        children[childIdx] = .mcpServer(child)
        setCustomizationChildren(&container, children)
        list[containerIdx] = container
        var next = state
        next.customizations = list
        return next
    }
    return state
}

private func mergeChatSummaryChanges(_ summary: inout ChatSummary, changes: PartialChatSummary) {
    if let title = changes.title { summary.title = title }
    if let status = changes.status { summary.status = status }
    if let activity = changes.activity { summary.activity = activity }
    if let modifiedAt = changes.modifiedAt { summary.modifiedAt = modifiedAt }
    if let changesSummary = changes.changes { summary.changes = changesSummary }
    if let origin = changes.origin { summary.origin = origin }
    if let workingDirectories = changes.workingDirectories { summary.workingDirectories = workingDirectories }
}

private func chatSummaryStatus(_ state: ChatState, terminalStatus: SessionStatus? = nil) -> SessionStatus {
    let activity: SessionStatus
    if let terminalStatus {
        activity = terminalStatus
    } else if hasOpenInputRequest(state) || hasBlockingToolCall(state) {
        activity = .inputNeeded
    } else if state.activeTurn != nil {
        activity = .inProgress
    } else {
        activity = .idle
    }
    return state.status.subtracting(statusActivityMask).union(activity)
}

private func hasOpenInputRequest(_ state: ChatState) -> Bool {
    guard let activeTurn = state.activeTurn else { return false }
    return activeTurn.responseParts.contains { part in
        guard case .inputRequest(let input) = part else { return false }
        return input.response == nil
    }
}

/// Returns `true` if the active turn has any tool call blocked on external input.
private func hasBlockingToolCall(_ state: ChatState) -> Bool {
    guard let activeTurn = state.activeTurn else { return false }
    for part in activeTurn.responseParts {
        guard case .toolCall(let tcPart) = part else { continue }
        switch tcPart.toolCall {
        case .pendingConfirmation, .authRequired, .pendingResultConfirmation:
            return true
        default:
            continue
        }
    }
    return false
}

private func refreshChatSummaryStatus(_ state: ChatState) -> ChatState {
    let status = chatSummaryStatus(state)
    guard status != state.status else { return state }
    var next = state
    next.status = status
    return next
}

private func upsertInputRequest(state: ChatState, request: ChatInputRequest) -> ChatState {
    guard var activeTurn = state.activeTurn else { return state }
    if let idx = activeTurn.responseParts.firstIndex(where: { part in
        guard case .inputRequest(let input) = part else { return false }
        return input.response == nil && input.request.id == request.id
    }), case .inputRequest(let existing) = activeTurn.responseParts[idx] {
        var replacement = request
        replacement.answers = request.answers ?? existing.request.answers
        activeTurn.responseParts[idx] = .inputRequest(InputRequestResponsePart(
            kind: .inputRequest,
            request: replacement
        ))
    } else {
        activeTurn.responseParts.append(.inputRequest(InputRequestResponsePart(
            kind: .inputRequest,
            request: request
        )))
    }
    var next = state
    next.activeTurn = activeTurn
    next.status = withStatusFlag(chatSummaryStatus(next), .isRead, false)
    return next
}

/// Ends the active turn, producing a completed Turn record.
/// Non-terminal tool calls are forced to cancelled.
private func endTurn(
    state: ChatState,
    turnId: String,
    duration: Int,
    turnState: TurnState,
    terminalStatus: SessionStatus? = nil,
    errorPart: ErrorResponsePart? = nil
) -> ChatState {
    guard let activeTurn = state.activeTurn, activeTurn.id == turnId else {
        return state
    }

    var responseParts: [ResponsePart] = activeTurn.responseParts.map { part in
        guard case .toolCall(let tcPart) = part else { return part }
        let tc = tcPart.toolCall
        switch tc {
        case .completed, .cancelled:
            return part
        default:
            let base = tc.baseFields
            let invocationMessage: StringOrMarkdown
            switch tc {
            case .streaming(let s):
                invocationMessage = s.invocationMessage ?? .string("")
            case .pendingConfirmation(let p):
                invocationMessage = p.invocationMessage
            case .running(let r):
                invocationMessage = r.invocationMessage
            case .authRequired(let a):
                invocationMessage = a.invocationMessage
            case .pendingResultConfirmation(let r):
                invocationMessage = r.invocationMessage
            default:
                invocationMessage = .string("")
            }
            return .toolCall(ToolCallResponsePart(
                kind: .toolCall,
                toolCall: .cancelled(ToolCallCancelledState(
                    toolCallId: base.toolCallId,
                    toolName: base.toolName,
                    displayName: base.displayName,
                    intention: base.intention,
                    contributor: base.contributor,
                    meta: base.meta,
                    invocationMessage: invocationMessage,
                    toolInput: base.toolInput,
                    status: .cancelled,
                    reason: .skipped
                ))
            ))
        }
    }
    if let errorPart {
        responseParts.append(.error(errorPart))
    }

    // Defensive clamp: `duration` is producer-supplied and opaque to this
    // reducer, but a negative value would be nonsensical to display.
    let turn = MaterializedTurn(
        id: activeTurn.id,
        startedAt: activeTurn.startedAt,
        duration: max(0, duration),
        message: activeTurn.message,
        responseParts: responseParts,
        usage: activeTurn.usage,
        state: turnState
    )

    var next = state
    next.turns.append(.materialized(turn))
    next.activeTurn = nil
    next.status = chatSummaryStatus(next, terminalStatus: terminalStatus)
    next.modifiedAt = addMillisecondsToTimestamp(activeTurn.startedAt, turn.duration ?? 0)
    return next
}

/// Updates a tool call inside the active turn's response parts.
private func updateToolCall(
    state: ChatState,
    turnId: String,
    toolCallId: String,
    updater: (ToolCallState) -> ToolCallState
) -> ChatState {
    guard var activeTurn = state.activeTurn, activeTurn.id == turnId else {
        return state
    }

    var found = false
    let parts: [ResponsePart] = activeTurn.responseParts.map { part in
        guard case .toolCall(var tcPart) = part else { return part }
        guard tcPart.toolCall.toolCallId == toolCallId else { return part }
        found = true
        tcPart.toolCall = updater(tcPart.toolCall)
        return .toolCall(tcPart)
    }

    guard found else { return state }
    activeTurn.responseParts = parts
    var next = state
    next.activeTurn = activeTurn
    return next
}

/// Updates a response part identified by partId in the active turn.
private func updateResponsePart(
    state: ChatState,
    turnId: String,
    partId: String,
    updater: (ResponsePart) -> ResponsePart
) -> ChatState {
    guard var activeTurn = state.activeTurn, activeTurn.id == turnId else {
        return state
    }

    var found = false
    let parts: [ResponsePart] = activeTurn.responseParts.map { part in
        guard !found else { return part }
        guard part.partId == partId else { return part }
        found = true
        return updater(part)
    }

    guard found else { return state }
    activeTurn.responseParts = parts
    var next = state
    next.activeTurn = activeTurn
    return next
}

/// Pure reducer for live canvas state.
public func canvasReducer(state: CanvasState, action: StateAction) -> CanvasState {
    guard case .canvasStateChanged(let a) = action else {
        return state
    }
    return a.canvas
}

// MARK: - Search Reducer

/// Pure reducer for search state. Handles the `search/*` actions.
public func searchReducer(state: SearchState, action: StateAction) -> SearchState {
    var next = state
    switch action {
    case .searchQueryChanged(let a):
        next.query = a.query
        next.lifecycle = .pending(SearchPendingLifecycleState(status: .pending))
    case .searchResultsChanged(let a):
        guard a.replace == true else {
            guard !a.results.isEmpty else { return state }
            next.results.append(contentsOf: a.results)
            return next
        }
        next.results = a.results
        if case .pending = state.lifecycle {
            next.lifecycle = .running(SearchRunningLifecycleState(status: .running))
        }
    case .searchLifecycleChanged(let a):
        next.lifecycle = a.lifecycle
    default:
        return state
    }
    return next
}

// MARK: - Model Response Reducer

/// Pure reducer for model response state. Handles the `modelResponse/*`
/// actions. Once the lifecycle is completed or failed, streaming actions
/// (`part`, `delta`, `reasoning`) are ignored.
public func modelResponseReducer(state: ModelResponseState, action: StateAction) -> ModelResponseState {
    switch action {
    case .modelResponsePart(let a):
        guard !isFinalModelResponse(state) else { return state }
        var next = state
        next.parts.append(a.part)
        return next

    case .modelResponseDelta(let a):
        return updateFirstModelResponsePart(state: state) { part in
            guard case .markdown(var md) = part, md.id == a.partId else { return nil }
            md.content += a.content
            return .markdown(md)
        }

    case .modelResponseReasoning(let a):
        return updateFirstModelResponsePart(state: state) { part in
            guard case .reasoning(var r) = part, r.id == a.partId else { return nil }
            r.content += a.content
            r.startedAt = a.startedAt ?? r.startedAt
            r.duration = a.duration ?? r.duration
            return .reasoning(r)
        }

    case .modelResponseLifecycleChanged(let a):
        var next = state
        next.lifecycle = a.lifecycle
        return next

    default:
        return state
    }
}

/// An unknown lifecycle is not final: only `completed` and `failed` are.
private func isFinalModelResponse(_ state: ModelResponseState) -> Bool {
    switch state.lifecycle {
    case .completed, .failed:
        return true
    case .running, .unknown:
        return false
    }
}

/// Replaces the first part for which `update` returns a value. Returns `state`
/// unchanged when the response is final or no part matches.
private func updateFirstModelResponsePart(
    state: ModelResponseState,
    update: (ModelAssistantPart) -> ModelAssistantPart?
) -> ModelResponseState {
    guard !isFinalModelResponse(state) else { return state }
    for (index, part) in state.parts.enumerated() {
        if let updated = update(part) {
            var next = state
            next.parts[index] = updated
            return next
        }
    }
    return state
}

// MARK: - Terminal Reducer

/// Pure reducer for terminal state. Handles all terminal-scoped actions.
public func terminalReducer(state: TerminalState, action: StateAction) -> TerminalState {
    switch action {
    case .terminalData(let a):
        var content = state.content
        if let tail = content.last {
            switch tail {
            case .command(var cmd) where !cmd.isComplete:
                cmd.output += a.data
                content[content.count - 1] = .command(cmd)
            case .unclassified(var u):
                u.value += a.data
                content[content.count - 1] = .unclassified(u)
            default:
                content.append(.unclassified(TerminalUnclassifiedPart(type: "unclassified", value: a.data)))
            }
        } else {
            content.append(.unclassified(TerminalUnclassifiedPart(type: "unclassified", value: a.data)))
        }
        var next = state
        next.content = content
        return next

    case .terminalInput:
        // Side-effect-only: forwarded to pty by the server.
        return state

    case .terminalResized(let a):
        var next = state
        next.cols = a.cols
        next.rows = a.rows
        return next

    case .terminalClaimed(let a):
        var next = state
        next.claim = a.claim
        return next

    case .terminalTitleChanged(let a):
        var next = state
        next.title = a.title
        return next

    case .terminalCwdChanged(let a):
        var next = state
        next.cwd = a.cwd
        return next

    case .terminalExited(let a):
        var next = state
        next.lifecycle = .exited(TerminalExitedLifecycleState(
            status: .exited,
            exitCode: a.exitCode
        ))
        return next

    case .terminalCleared:
        var next = state
        next.content = []
        return next

    case .terminalCommandDetectionAvailable:
        var next = state
        next.supportsCommandDetection = true
        return next

    case .terminalCommandExecuted(let a):
        let part = TerminalCommandPart(
            type: "command",
            commandId: a.commandId,
            commandLine: a.commandLine,
            output: "",
            timestamp: a.timestamp,
            isComplete: false,
            exitCode: nil,
            durationMs: nil
        )
        var next = state
        next.content.append(.command(part))
        next.supportsCommandDetection = true
        return next

    case .terminalCommandFinished(let a):
        var next = state
        next.content = next.content.map { part in
            if case .command(var cmd) = part, cmd.commandId == a.commandId {
                cmd.isComplete = true
                cmd.exitCode = a.exitCode
                cmd.durationMs = a.durationMs
                return .command(cmd)
            }
            return part
        }
        return next

    default:
        return state
    }
}

// MARK: - Changeset Reducer

/// Pure reducer for changeset state. Handles all changeset-scoped actions.
///
/// Per the spec, every changeset action is server-only. New files are
/// appended via `changeset/fileSet` when the id is unknown and replaced in
/// place when it matches an existing entry, preserving a stable file order.
public func changesetReducer(state: ChangesetState, action: StateAction) -> ChangesetState {
    switch action {
    case .changesetStatusChanged(let a):
        // Carry `error` only when the new status is `error` so we don't leave a
        // stale error sitting on a recovered changeset.
        var next = state
        next.status = a.status
        next.error = a.status == .error ? a.error : nil
        return next

    case .changesetFileSet(let a):
        var next = state
        if let idx = next.files.firstIndex(where: { $0.id == a.file.id }) {
            next.files[idx] = a.file
        } else {
            next.files.append(a.file)
        }
        return next

    case .changesetFileRemoved(let a):
        guard let idx = state.files.firstIndex(where: { $0.id == a.fileId }) else {
            return state
        }
        var next = state
        next.files.remove(at: idx)
        return next

    case .changesetFilesReviewChanged(let a):
        let ids = Set(a.files)
        var next = state
        var changed = false
        for idx in next.files.indices {
            guard ids.contains(next.files[idx].id), next.files[idx].reviewed != a.reviewed else {
                continue
            }
            next.files[idx].reviewed = a.reviewed
            changed = true
        }
        return changed ? next : state

    case .changesetContentChanged(let a):
        var next = state
        next.files = a.files
        if let operations = a.operations {
            next.operations = operations
        }
        return next

    case .changesetOperationsChanged(let a):
        // `operations` is nil when the action omits the field, which clears the
        // operation list.
        var next = state
        next.operations = a.operations
        return next

    case .changesetOperationStatusChanged(let a):
        guard var operations = state.operations,
              let idx = operations.firstIndex(where: { $0.id == a.operationId }) else {
            return state
        }
        var op = operations[idx]
        op.status = a.status
        // Carry `error` only when the new status is `error` so we don't leave a
        // stale error on an operation that recovered or started running.
        op.error = a.status == .error ? a.error : nil
        operations[idx] = op
        var next = state
        next.operations = operations
        return next

    case .changesetCleared:
        guard !state.files.isEmpty else { return state }
        var next = state
        next.files = []
        return next

    default:
        return state
    }
}

// MARK: - Annotations Reducer

/// Pure reducer for annotations state. Handles all annotations-scoped actions.
///
/// Preserves dispatch order of annotations (and of entries within an annotation):
/// new entries are appended; `*Set` actions with a matching id replace in place,
/// while actions whose target id is unknown are no-ops.
public func annotationsReducer(state: AnnotationsState, action: StateAction) -> AnnotationsState {
    switch action {
    case .annotationsSet(let a):
        var next = state
        if let idx = next.annotations.firstIndex(where: { $0.id == a.annotation.id }) {
            next.annotations[idx] = a.annotation
        } else {
            next.annotations.append(a.annotation)
        }
        return next

    case .annotationsUpdated(let a):
        guard let idx = state.annotations.firstIndex(where: { $0.id == a.annotationId }) else {
            return state
        }
        var next = state
        var annotation = next.annotations[idx]
        if let origin = a.origin { annotation.origin = origin }
        if let resource = a.resource { annotation.resource = resource }
        if let range = a.range { annotation.range = range }
        if let resolved = a.resolved { annotation.resolved = resolved }
        next.annotations[idx] = annotation
        return next

    case .annotationsRemoved(let a):
        guard let idx = state.annotations.firstIndex(where: { $0.id == a.annotationId }) else {
            return state
        }
        var next = state
        next.annotations.remove(at: idx)
        return next

    case .annotationsEntrySet(let a):
        guard let tIdx = state.annotations.firstIndex(where: { $0.id == a.annotationId }) else {
            return state
        }
        var next = state
        if let cIdx = next.annotations[tIdx].entries.firstIndex(where: { $0.id == a.entry.id }) {
            next.annotations[tIdx].entries[cIdx] = a.entry
        } else {
            next.annotations[tIdx].entries.append(a.entry)
        }
        return next

    case .annotationsEntryRemoved(let a):
        guard let tIdx = state.annotations.firstIndex(where: { $0.id == a.annotationId }) else {
            return state
        }
        guard let cIdx = state.annotations[tIdx].entries.firstIndex(where: { $0.id == a.entryId }) else {
            return state
        }
        var next = state
        next.annotations[tIdx].entries.remove(at: cIdx)
        return next

    default:
        return state
    }
}

// MARK: - Resource-Watch Reducer

/// Pure reducer for resource-watch state. Handles every resource-watch action.
///
/// Watches are intentionally event-pass-through: change events are delivered
/// via `resourceWatch/changed` actions but the reducer keeps no history of
/// them. The state therefore tracks only the watch descriptor, which is set at
/// subscription time and never mutates over the life of the watch. Unknown
/// action types degrade gracefully so a client speaking an older protocol stays
/// correct if the server adds new `resourceWatch/*` actions in a future version.
public func resourceWatchReducer(state: ResourceWatchState, action: StateAction) -> ResourceWatchState {
    switch action {
    case .resourceWatchChanged:
        return state

    default:
        return state
    }
}

/// Pure reducer for automation catalogue state.
public func automationReducer(state: AutomationState, action: StateAction) -> AutomationState {
    var next = state
    switch action {
    case .automationCreateRequested, .automationUpdateRequested:
        return state
    case .automationSet(let value):
        if let index = next.entries.firstIndex(where: { $0.resource == value.automation.resource }) {
            next.entries[index] = value.automation
        } else {
            next.entries.append(value.automation)
        }
    case .automationRemoved(let value):
        guard let index = next.entries.firstIndex(where: { $0.resource == value.resource }) else {
            return state
        }
        next.entries.remove(at: index)
    default:
        return state
    }
    return next
}

/// Pure reducer for automation-run state.
public func automationRunReducer(state: AutomationRunState, action: StateAction) -> AutomationRunState {
    var next = state
    switch action {
    case .automationRunLifecycleChanged(let value):
        next.lifecycle = value.lifecycle
    case .automationRunSessionSet(let value):
        guard !next.sessions.contains(value.session) else { return state }
        next.sessions.append(value.session)
    case .automationRunSessionRemoved(let value):
        guard let index = next.sessions.firstIndex(of: value.session) else { return state }
        next.sessions.remove(at: index)
        if next.primarySession == value.session {
            next.primarySession = nil
        }
    case .automationRunPrimarySessionChanged(let value):
        next.primarySession = value.primarySession
    case .automationRunCancelRequested:
        return state
    default:
        return state
    }
    return next
}
