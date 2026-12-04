// MultiHostStateMirror — host-aware reducer façade for multi-host
// consumers.
//
// Wraps the existing pure reducers (`rootReducer`, `sessionReducer`) the
// same way `AHPStateMirror` does, but keys state by `(hostId, uri)` so
// channel URIs that collide across hosts (which is the normal case)
// don't clobber each other. Drop-in for any multi-host consumer; can
// be fed directly from `MultiHostClient.events(host:uri:)` or from a
// `HostSubscriptionEvent` stream.

import Foundation
import AgentHostProtocol

/// Compound key tagging a channel URI with the host that produced it.
///
/// Session and terminal URIs aren't globally unique across hosts —
/// `ahp-session:/s1` on Host A and `ahp-session:/s1` on Host B are
/// different resources. Use this struct as the key in any multi-host
/// state map.
public struct HostedResourceKey: Hashable, Sendable {
    public let hostId: HostId
    public let uri: String

    public init(hostId: HostId, uri: String) {
        self.hostId = hostId
        self.uri = uri
    }
}

/// In-memory mirror of stateful AHP channels, fed by `ActionEnvelope` and
/// `Snapshot` values tagged with their host of origin.
///
/// Single-host consumers should keep using `AHPStateMirror`; this type
/// adds the host dimension necessary for multi-host UIs. Apply
/// `HostSubscriptionEvent`s directly via `apply(event:)`, or feed
/// individual envelopes/snapshots via `apply(host:envelope:)` /
/// `applySnapshot(host:snapshot:)`.
///
/// **Feed from the reliable per-channel stream.** Pump events into
/// this mirror from `MultiHostClient.events(host:uri:)` (which is
/// unbounded, delivers replayed envelopes, and survives reconnects) —
/// **not** from `MultiHostClient.events()` (which is lossy by design).
/// Dropping action envelopes desyncs the mirror irreversibly.
public actor MultiHostStateMirror {
    public private(set) var rootStates: [HostId: RootState] = [:]
    public private(set) var sessions: [HostedResourceKey: SessionState] = [:]
    public private(set) var chats: [HostedResourceKey: ChatState] = [:]
    public private(set) var canvases: [HostedResourceKey: CanvasState] = [:]
    public private(set) var terminals: [HostedResourceKey: TerminalState] = [:]
    public private(set) var changesets: [HostedResourceKey: ChangesetState] = [:]
    public private(set) var annotations: [HostedResourceKey: AnnotationsState] = [:]
    public private(set) var resourceWatches: [HostedResourceKey: ResourceWatchState] = [:]
    public private(set) var automationCatalogs: [HostId: AutomationState] = [:]
    public private(set) var automations: [HostedResourceKey: AutomationEntry] = [:]
    public private(set) var automationRuns: [HostedResourceKey: AutomationRunState] = [:]
    public private(set) var searches: [HostedResourceKey: SearchState] = [:]
    public private(set) var modelResponses: [HostedResourceKey: ModelResponseState] = [:]

    public init() {}

    /// Convenience: apply a `HostSubscriptionEvent` produced by
    /// `MultiHostClient.events()`. Action envelopes are routed through
    /// the reducer; non-action events are dropped (they don't affect
    /// reducer state). On `actionDecodingFailed`, the caller should resubscribe
    /// and apply the fresh snapshot to restore this mirror's consistency.
    public func apply(event: HostSubscriptionEvent) {
        if case .action(let envelope) = event.event {
            apply(host: event.hostId, envelope: envelope)
        }
    }

    /// Apply a single action envelope, scoped to `host`. Routing uses
    /// `envelope.channel`: `RootResourceURI` is the root channel, every
    /// other channel is identified by the URI the server announces.
    /// Rejected envelopes leave state unchanged.
    public func apply(host: HostId, envelope: ActionEnvelope) {
        guard envelope.rejectionReason == nil else { return }
        let channel = envelope.channel
        let action = envelope.action
        if channel == RootResourceURI {
            let current = rootStates[host, default: RootState(agents: [])]
            rootStates[host] = rootReducer(state: current, action: action)
            return
        }
        let key = HostedResourceKey(hostId: host, uri: channel)
        if channel.hasPrefix("ahp-session:"), var session = sessions[key] {
            session = sessionReducer(state: session, action: action)
            sessions[key] = session
            return
        }
        if channel.hasPrefix("ahp-chat:"), var chat = chats[key] {
            chat = chatReducer(state: chat, action: action)
            chats[key] = chat
            return
        }
        if channel.hasPrefix("ahp-canvas:"), let canvas = canvases[key] {
            canvases[key] = canvasReducer(state: canvas, action: action)
            return
        }
        if channel.hasPrefix("ahp-search:"), let search = searches[key] {
            searches[key] = searchReducer(state: search, action: action)
            return
        }
        if channel.hasPrefix("ahp-model-response:"), let response = modelResponses[key] {
            modelResponses[key] = modelResponseReducer(state: response, action: action)
            return
        }
        if channel.hasPrefix("ahp-terminal:"), var terminal = terminals[key] {
            terminal = terminalReducer(state: terminal, action: action)
            terminals[key] = terminal
            return
        }
        if let changeset = changesets[key] {
            changesets[key] = changesetReducer(state: changeset, action: action)
            return
        }
        if let annotationState = annotations[key] {
            annotations[key] = annotationsReducer(state: annotationState, action: action)
            return
        }
        if let watch = resourceWatches[key] {
            resourceWatches[key] = resourceWatchReducer(state: watch, action: action)
            return
        }
        if channel == "ahp-automations://", var catalog = automationCatalogs[host] {
            catalog = automationReducer(state: catalog, action: action)
            setAutomationCatalog(host: host, catalog: catalog)
            return
        }
        if var run = automationRuns[key] {
            run = automationRunReducer(state: run, action: action)
            automationRuns[key] = run
            return
        }
        // No state for this `(host, channel)` yet — the reducer can't
        // initialise one; only `applySnapshot(host:snapshot:)` can.
    }

    /// Seed the mirror from a `Snapshot` scoped to `host`, routing by its
    /// `state` discriminator.
    public func applySnapshot(host: HostId, snapshot: Snapshot) {
        let key = HostedResourceKey(hostId: host, uri: snapshot.resource)
        switch snapshot.state {
        case .empty, .unknown:
            // An empty or unrecognized state has nothing to mirror.
            break
        case .root(let state):
            rootStates[host] = state
        case .session(let state):
            sessions[key] = state
        case .chat(let state):
            chats[key] = state
        case .canvas(let state):
            canvases[key] = state
        case .terminal(let state):
            terminals[key] = state
        case .changeset(let state):
            changesets[key] = state
        case .resourceWatch(let state):
            resourceWatches[key] = state
        case .annotations(let state):
            annotations[key] = state
        case .automations(let state):
            setAutomationCatalog(host: host, catalog: state)
        case .automationRun(let state):
            automationRuns[key] = state
        case .search(let state):
            searches[key] = state
        case .modelResponse(let state):
            modelResponses[key] = state
        }
    }

    /// Reset every state slot keyed under `host`.
    public func reset(host: HostId) {
        rootStates.removeValue(forKey: host)
        sessions = sessions.filter { $0.key.hostId != host }
        chats = chats.filter { $0.key.hostId != host }
        canvases = canvases.filter { $0.key.hostId != host }
        terminals = terminals.filter { $0.key.hostId != host }
        changesets = changesets.filter { $0.key.hostId != host }
        annotations = annotations.filter { $0.key.hostId != host }
        resourceWatches = resourceWatches.filter { $0.key.hostId != host }
        automationCatalogs.removeValue(forKey: host)
        automations = automations.filter { $0.key.hostId != host }
        automationRuns = automationRuns.filter { $0.key.hostId != host }
        searches = searches.filter { $0.key.hostId != host }
        modelResponses = modelResponses.filter { $0.key.hostId != host }
    }

    /// Reset every host's state.
    public func reset() {
        rootStates.removeAll()
        sessions.removeAll()
        chats.removeAll()
        canvases.removeAll()
        terminals.removeAll()
        changesets.removeAll()
        annotations.removeAll()
        resourceWatches.removeAll()
        automationCatalogs.removeAll()
        automations.removeAll()
        automationRuns.removeAll()
        searches.removeAll()
        modelResponses.removeAll()
    }

    private func setAutomationCatalog(host: HostId, catalog: AutomationState) {
        automationCatalogs[host] = catalog
        automations = automations.filter { $0.key.hostId != host }
        for automation in catalog.entries {
            automations[HostedResourceKey(hostId: host, uri: automation.resource)] = automation
        }
    }
}
