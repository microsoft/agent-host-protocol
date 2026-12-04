// AHPStateMirror — thin reducer façade for an in-memory state copy.
//
// Wraps the existing pure reducers (`rootReducer`, `sessionReducer`) so a
// consumer can keep an in-memory mirror by just routing every inbound
// `ActionEnvelope` (and any seed `Snapshot`) through `apply` /
// `applySnapshot`. Rejected envelopes leave state unchanged. Multi-host
// runtimes can compose a mirror per host.

import Foundation
import AgentHostProtocol

/// In-memory mirror of stateful AHP channels, fed by `ActionEnvelope` and
/// `Snapshot` values from `AHPClient`.
public actor AHPStateMirror {
    public private(set) var rootState: RootState = RootState(agents: [])
    public private(set) var sessions: [String: SessionState] = [:]
    public private(set) var chats: [String: ChatState] = [:]
    public private(set) var canvases: [String: CanvasState] = [:]
    public private(set) var terminals: [String: TerminalState] = [:]
    public private(set) var changesets: [String: ChangesetState] = [:]
    public private(set) var annotations: [String: AnnotationsState] = [:]
    public private(set) var resourceWatches: [String: ResourceWatchState] = [:]
    public private(set) var automationCatalog = AutomationState(entries: [])
    public private(set) var automations: [String: AutomationEntry] = [:]
    public private(set) var automationRuns: [String: AutomationRunState] = [:]
    public private(set) var searches: [String: SearchState] = [:]
    public private(set) var modelResponses: [String: ModelResponseState] = [:]

    public init() {}

    /// Apply a single action envelope, routing by `envelope.channel`.
    /// Rejected envelopes leave state unchanged.
    ///
    /// - Root state lives at `RootResourceURI`; all other channels are
    ///   identified by the URI the server announces. If we have no state for
    ///   the channel yet, the reducer can't initialise one — only
    ///   `applySnapshot` can do that, so the action is dropped.
    public func apply(_ envelope: ActionEnvelope) {
        guard envelope.rejectionReason == nil else { return }
        let channel = envelope.channel
        let action = envelope.action
        if channel == RootResourceURI {
            rootState = rootReducer(state: rootState, action: action)
            return
        }
        if channel.hasPrefix("ahp-session:"), var session = sessions[channel] {
            session = sessionReducer(state: session, action: action)
            sessions[channel] = session
            return
        }
        if channel.hasPrefix("ahp-chat:"), var chat = chats[channel] {
            chat = chatReducer(state: chat, action: action)
            chats[channel] = chat
            return
        }
        if channel.hasPrefix("ahp-canvas:"), let canvas = canvases[channel] {
            canvases[channel] = canvasReducer(state: canvas, action: action)
            return
        }
        if channel.hasPrefix("ahp-search:"), let search = searches[channel] {
            searches[channel] = searchReducer(state: search, action: action)
            return
        }
        if channel.hasPrefix("ahp-model-response:"), let response = modelResponses[channel] {
            modelResponses[channel] = modelResponseReducer(state: response, action: action)
            return
        }
        if channel.hasPrefix("ahp-terminal:"), var terminal = terminals[channel] {
            terminal = terminalReducer(state: terminal, action: action)
            terminals[channel] = terminal
            return
        }
        if let changeset = changesets[channel] {
            changesets[channel] = changesetReducer(state: changeset, action: action)
            return
        }
        if let annotationState = annotations[channel] {
            annotations[channel] = annotationsReducer(state: annotationState, action: action)
            return
        }
        if let watch = resourceWatches[channel] {
            resourceWatches[channel] = resourceWatchReducer(state: watch, action: action)
            return
        }
        if channel == "ahp-automations://" {
            automationCatalog = automationReducer(state: automationCatalog, action: action)
            rebuildAutomationIndex()
            return
        }
        if var run = automationRuns[channel] {
            run = automationRunReducer(state: run, action: action)
            automationRuns[channel] = run
            return
        }
    }

    /// Seed the mirror from a `Snapshot`, routing by its `state` discriminator.
    public func applySnapshot(_ snapshot: Snapshot) {
        switch snapshot.state {
        case .empty, .unknown:
            // An empty or unrecognized state has nothing to mirror.
            break
        case .root(let state):
            rootState = state
        case .session(let state):
            sessions[snapshot.resource] = state
        case .chat(let state):
            chats[snapshot.resource] = state
        case .canvas(let state):
            canvases[snapshot.resource] = state
        case .terminal(let state):
            terminals[snapshot.resource] = state
        case .changeset(let state):
            changesets[snapshot.resource] = state
        case .resourceWatch(let state):
            resourceWatches[snapshot.resource] = state
        case .annotations(let state):
            annotations[snapshot.resource] = state
        case .automations(let state):
            automationCatalog = state
            rebuildAutomationIndex()
        case .automationRun(let state):
            automationRuns[snapshot.resource] = state
        case .search(let state):
            searches[snapshot.resource] = state
        case .modelResponse(let state):
            modelResponses[snapshot.resource] = state
        }
    }

    private func rebuildAutomationIndex() {
        var indexed: [String: AutomationEntry] = [:]
        for automation in automationCatalog.entries {
            indexed[automation.resource] = automation
        }
        automations = indexed
    }

    /// Reset the mirror to its initial empty state.
    public func reset() {
        rootState = RootState(agents: [])
        sessions.removeAll()
        chats.removeAll()
        canvases.removeAll()
        terminals.removeAll()
        changesets.removeAll()
        annotations.removeAll()
        resourceWatches.removeAll()
        automationCatalog = AutomationState(entries: [])
        automations.removeAll()
        automationRuns.removeAll()
        searches.removeAll()
        modelResponses.removeAll()
    }
}
