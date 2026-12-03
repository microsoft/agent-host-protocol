// MultiHostStateMirrorTests — host-aware reducer façade tests.

import XCTest
import AgentHostProtocol
@testable import AgentHostProtocolClient

final class MultiHostStateMirrorTests: XCTestCase {

    func testRejectedActionEnvelopesLeaveStateUnchanged() async {
        let mirror = MultiHostStateMirror()
        let resource = "ahp-session:/s1"
        let initial = SessionState(
            provider: "test", title: "Old", status: .idle,
            lifecycle: .ready, activeClients: [], chats: []
        )
        let snapshot = Snapshot(resource: resource, state: .session(initial), fromSeq: 0)
        await mirror.applySnapshot(host: "alpha", snapshot: snapshot)
        var envelope = ActionEnvelope(
            channel: resource,
            action: .sessionTitleChanged(SessionTitleChangedAction(
                type: .sessionTitleChanged, title: "New"
            )),
            serverSeq: 1
        )

        for reason in ["not allowed", ""] {
            envelope.rejectionReason = reason
            await mirror.apply(host: "alpha", envelope: envelope)
            let sessions = await mirror.sessions
            XCTAssertEqual(sessions[HostedResourceKey(hostId: "alpha", uri: resource)]?.title, "Old")
        }

        envelope.rejectionReason = nil
        envelope.serverSeq = 2
        await mirror.apply(host: "alpha", envelope: envelope)
        let sessions = await mirror.sessions
        XCTAssertEqual(sessions[HostedResourceKey(hostId: "alpha", uri: resource)]?.title, "New")
    }

    func testCanvasUpdatesAndResetAreIsolatedPerHost() async {
        let mirror = MultiHostStateMirror()
        let resource = "ahp-canvas:/preview"
        let initial = CanvasState(
            instanceId: "preview", extensionId: "project:preview", canvasId: "preview",
            uri: "https://example.test/original"
        )
        let snapshot = Snapshot(resource: resource, state: .canvas(initial), fromSeq: 1)
        await mirror.applySnapshot(host: "alpha", snapshot: snapshot)
        await mirror.applySnapshot(host: "beta", snapshot: snapshot)
        var unavailable = initial
        unavailable.uri = nil
        await mirror.apply(host: "alpha", envelope: ActionEnvelope(
            channel: resource,
            action: .canvasStateChanged(CanvasStateChangedAction(type: .canvasStateChanged, canvas: unavailable)),
            serverSeq: 2
        ))
        let targeted = await mirror.canvases
        await mirror.reset(host: "alpha")
        let afterReset = await mirror.canvases
        await mirror.reset()
        let remaining = await mirror.canvases
        let alphaKey = HostedResourceKey(hostId: "alpha", uri: resource)
        let betaKey = HostedResourceKey(hostId: "beta", uri: resource)
        XCTAssertEqual(
            [targeted[alphaKey]?.uri, targeted[betaKey]?.uri, afterReset[alphaKey]?.instanceId, afterReset[betaKey]?.uri],
            [nil, "https://example.test/original", nil, "https://example.test/original"]
        )
        XCTAssertTrue(remaining.isEmpty)
    }

    func testSearchUpdatesAndResetAreIsolatedPerHost() async {
        let mirror = MultiHostStateMirror()
        let resource = "ahp-search:/s1"
        let initial = SearchState(
            query: SearchQuery(text: "parseConfig", targets: [.sessions(SessionsSearchTarget(kind: .sessions))]),
            results: [],
            lifecycle: .pending(SearchPendingLifecycleState(status: .pending))
        )
        let snapshot = Snapshot(resource: resource, state: .search(initial), fromSeq: 1)
        await mirror.applySnapshot(host: "alpha", snapshot: snapshot)
        await mirror.applySnapshot(host: "beta", snapshot: snapshot)
        await mirror.apply(host: "alpha", envelope: ActionEnvelope(
            channel: resource,
            action: .searchLifecycleChanged(SearchLifecycleChangedAction(
                type: .searchLifecycleChanged,
                lifecycle: .completed(SearchCompletedLifecycleState(status: .completed, reason: .exhausted))
            )),
            serverSeq: 2
        ))
        let targeted = await mirror.searches
        await mirror.reset(host: "alpha")
        let afterReset = await mirror.searches
        await mirror.reset()
        let remaining = await mirror.searches
        let alphaKey = HostedResourceKey(hostId: "alpha", uri: resource)
        let betaKey = HostedResourceKey(hostId: "beta", uri: resource)
        XCTAssertEqual(targeted[alphaKey]?.lifecycle, .completed(SearchCompletedLifecycleState(status: .completed, reason: .exhausted)))
        XCTAssertEqual(targeted[betaKey]?.lifecycle, .pending(SearchPendingLifecycleState(status: .pending)))
        XCTAssertNil(afterReset[alphaKey])
        XCTAssertNotNil(afterReset[betaKey])
        XCTAssertTrue(remaining.isEmpty)
    }

    func testModelResponseUpdatesAndResetAreIsolatedPerHost() async {
        let mirror = MultiHostStateMirror()
        let resource = "ahp-model-response:/r1"
        let running = ModelResponseLifecycleState.running(ModelResponseRunningLifecycleState(status: .running))
        let completed = ModelResponseLifecycleState.completed(
            ModelResponseCompletedLifecycleState(status: .completed, reason: .endTurn)
        )
        let initial = ModelResponseState(parts: [], lifecycle: running)
        let snapshot = Snapshot(resource: resource, state: .modelResponse(initial), fromSeq: 1)
        await mirror.applySnapshot(host: "alpha", snapshot: snapshot)
        await mirror.applySnapshot(host: "beta", snapshot: snapshot)
        await mirror.apply(host: "alpha", envelope: ActionEnvelope(
            channel: resource,
            action: .modelResponseLifecycleChanged(ModelResponseLifecycleChangedAction(
                type: .modelResponseLifecycleChanged,
                lifecycle: completed
            )),
            serverSeq: 2
        ))
        let targeted = await mirror.modelResponses
        await mirror.reset(host: "alpha")
        let afterReset = await mirror.modelResponses
        await mirror.reset()
        let remaining = await mirror.modelResponses
        let alphaKey = HostedResourceKey(hostId: "alpha", uri: resource)
        let betaKey = HostedResourceKey(hostId: "beta", uri: resource)
        XCTAssertEqual(targeted[alphaKey]?.lifecycle, completed)
        XCTAssertEqual(targeted[betaKey]?.lifecycle, running)
        XCTAssertNil(afterReset[alphaKey])
        XCTAssertNotNil(afterReset[betaKey])
        XCTAssertTrue(remaining.isEmpty)
    }

    // MARK: - root_states_are_isolated_per_host

    func testRootStatesAreIsolatedPerHost() async {
        let mirror = MultiHostStateMirror()
        let agentsA = [AgentInfo(provider: "a", displayName: "A", description: "", models: [])]
        let agentsB = [AgentInfo(provider: "b", displayName: "B", description: "", models: [])]

        await mirror.applySnapshot(
            host: "alpha",
            snapshot: Snapshot(resource: RootResourceURI, state: .root(RootState(agents: agentsA)), fromSeq: 0)
        )
        await mirror.applySnapshot(
            host: "beta",
            snapshot: Snapshot(resource: RootResourceURI, state: .root(RootState(agents: agentsB)), fromSeq: 0)
        )

        let roots = await mirror.rootStates
        XCTAssertEqual(roots["alpha"]?.agents.first?.provider, "a")
        XCTAssertEqual(roots["beta"]?.agents.first?.provider, "b")
    }

    // MARK: - session_uri_collisions_across_hosts_do_not_clobber

    /// The core multi-host invariant: two hosts can legitimately
    /// advertise the same session URI; the mirror MUST key by
    /// `(hostId, uri)` so they don't overwrite each other.
    func testSessionUriCollisionAcrossHostsDoesNotClobber() async {
        let mirror = MultiHostStateMirror()
        let sessionA = SessionState(
            provider: "x", title: "A title", status: .idle,
            lifecycle: .ready, activeClients: [], chats: []
        )
        let sessionB = SessionState(
            provider: "x", title: "B title", status: .idle,
            lifecycle: .ready, activeClients: [], chats: []
        )

        await mirror.applySnapshot(
            host: "alpha",
            snapshot: Snapshot(resource: "ahp-session:/s1", state: .session(sessionA), fromSeq: 0)
        )
        await mirror.applySnapshot(
            host: "beta",
            snapshot: Snapshot(resource: "ahp-session:/s1", state: .session(sessionB), fromSeq: 0)
        )

        let sessions = await mirror.sessions
        XCTAssertEqual(sessions[HostedResourceKey(hostId: "alpha", uri: "ahp-session:/s1")]?.title, "A title")
        XCTAssertEqual(sessions[HostedResourceKey(hostId: "beta", uri: "ahp-session:/s1")]?.title, "B title")
    }

    // MARK: - apply_root_action_updates_only_the_target_host

    func testApplyRootActionUpdatesOnlyTargetHost() async {
        let mirror = MultiHostStateMirror()
        await mirror.applySnapshot(
            host: "alpha",
            snapshot: Snapshot(resource: RootResourceURI, state: .root(RootState(agents: [])), fromSeq: 0)
        )
        await mirror.applySnapshot(
            host: "beta",
            snapshot: Snapshot(resource: RootResourceURI, state: .root(RootState(agents: [])), fromSeq: 0)
        )

        let envelope = ActionEnvelope(
            channel: RootResourceURI,
            action: .rootAgentsChanged(RootAgentsChangedAction(
                type: .rootAgentsChanged,
                agents: [AgentInfo(provider: "new", displayName: "New", description: "", models: [])]
            )),
            serverSeq: 5
        )
        await mirror.apply(host: "alpha", envelope: envelope)

        let roots = await mirror.rootStates
        XCTAssertEqual(roots["alpha"]?.agents.first?.provider, "new")
        XCTAssertEqual(roots["beta"]?.agents.count, 0,
                       "applying an action to alpha must not touch beta's root state")
    }

    // MARK: - apply_session_action_updates_only_the_target_session

    func testApplySessionActionUpdatesOnlyTargetSession() async {
        let mirror = MultiHostStateMirror()
        let initial = SessionState(
            provider: "x", title: "Old", status: .idle,
            lifecycle: .ready, activeClients: [], chats: []
        )
        await mirror.applySnapshot(
            host: "alpha",
            snapshot: Snapshot(resource: "ahp-session:/s1", state: .session(initial), fromSeq: 0)
        )
        await mirror.applySnapshot(
            host: "beta",
            snapshot: Snapshot(resource: "ahp-session:/s1", state: .session(initial), fromSeq: 0)
        )

        let envelope = ActionEnvelope(
            channel: "ahp-session:/s1",
            action: .sessionTitleChanged(SessionTitleChangedAction(
                type: .sessionTitleChanged,
                title: "New on alpha"
            )),
            serverSeq: 7
        )
        await mirror.apply(host: "alpha", envelope: envelope)

        let sessions = await mirror.sessions
        XCTAssertEqual(sessions[HostedResourceKey(hostId: "alpha", uri: "ahp-session:/s1")]?.title, "New on alpha")
        XCTAssertEqual(sessions[HostedResourceKey(hostId: "beta", uri: "ahp-session:/s1")]?.title, "Old",
                       "session-scoped action on alpha must not touch beta's identically-named session")
    }

    func testAutomationAndRunActionsUpdateMirroredSnapshots() async {
        let mirror = MultiHostStateMirror()
        let automationResource = "ahp-automation:/a1"
        let runResource = "ahp-automation-run:/r1"
        let initialDefinition = makeAutomationDefinition(title: "Old")
        let initialLifecycle = AutomationRunLifecycle.pending(AutomationPendingRunLifecycle(
            status: .pending,
            createdAt: "2026-08-05T12:00:00Z"
        ))

        await mirror.applySnapshot(
            host: "alpha",
            snapshot: Snapshot(
                resource: "ahp-automations://",
                state: .automations(AutomationState(entries: [
                    AutomationEntry(
                        resource: automationResource,
                        definition: initialDefinition,
                        nextRunAt: "2026-08-06T12:00:00Z",
                        runs: [],
                        operations: [.update, .run],
                        createdAt: "2026-08-05T12:00:00Z",
                        modifiedAt: "2026-08-05T12:00:00Z"
                    )
                ])),
                fromSeq: 0
            )
        )
        await mirror.applySnapshot(
            host: "alpha",
            snapshot: Snapshot(
                resource: runResource,
                state: .automationRun(AutomationRunState(
                    resource: runResource,
                    automation: automationResource,
                    origin: .manual(AutomationManualRunOrigin(kind: .manual)),
                    lifecycle: initialLifecycle,
                    sessions: []
                )),
                fromSeq: 0
            )
        )

        await mirror.apply(
            host: "alpha",
            envelope: ActionEnvelope(
                channel: "ahp-automations://",
                action: .automationSet(AutomationSetAction(
                    type: .automationSet,
                    automation: AutomationEntry(
                        resource: automationResource,
                        definition: makeAutomationDefinition(title: "New"),
                        runs: [],
                        operations: [.update, .run],
                        createdAt: "2026-08-05T12:00:00Z",
                        modifiedAt: "2026-08-05T13:00:00Z"
                    )
                )),
                serverSeq: 1
            )
        )
        await mirror.apply(
            host: "alpha",
            envelope: ActionEnvelope(
                channel: runResource,
                action: .automationRunSessionSet(AutomationRunSessionSetAction(
                    type: .automationRunSessionSet,
                    session: "ahp-session:/s1"
                )),
                serverSeq: 2
            )
        )

        let key = HostedResourceKey(hostId: "alpha", uri: automationResource)
        let runKey = HostedResourceKey(hostId: "alpha", uri: runResource)
        let automations = await mirror.automations
        let runs = await mirror.automationRuns
        XCTAssertEqual(automations[key]?.definition.title, "New")
        XCTAssertNil(automations[key]?.nextRunAt)
        XCTAssertEqual(runs[runKey]?.sessions, ["ahp-session:/s1"])
    }

    // MARK: - apply_host_subscription_event_forwards_to_per_host_apply

    func testApplyHostSubscriptionEventForwardsToPerHostApply() async {
        let mirror = MultiHostStateMirror()
        await mirror.applySnapshot(
            host: "alpha",
            snapshot: Snapshot(resource: RootResourceURI, state: .root(RootState(agents: [])), fromSeq: 0)
        )

        let envelope = ActionEnvelope(
            channel: RootResourceURI,
            action: .rootAgentsChanged(RootAgentsChangedAction(
                type: .rootAgentsChanged,
                agents: [AgentInfo(provider: "via-event", displayName: "V", description: "", models: [])]
            )),
            serverSeq: 9
        )
        let hostEvent = HostSubscriptionEvent(
            hostId: "alpha",
            resource: RootResourceURI,
            event: .action(envelope)
        )
        await mirror.apply(event: hostEvent)

        let roots = await mirror.rootStates
        XCTAssertEqual(roots["alpha"]?.agents.first?.provider, "via-event")
    }

    // MARK: - reset_host_drops_only_that_host

    func testResetHostDropsOnlyThatHost() async {
        let mirror = MultiHostStateMirror()
        await mirror.applySnapshot(
            host: "alpha",
            snapshot: Snapshot(resource: RootResourceURI, state: .root(RootState(agents: [])), fromSeq: 0)
        )
        await mirror.applySnapshot(
            host: "beta",
            snapshot: Snapshot(resource: RootResourceURI, state: .root(RootState(agents: [])), fromSeq: 0)
        )

        await mirror.reset(host: "alpha")
        let roots = await mirror.rootStates
        XCTAssertNil(roots["alpha"])
        XCTAssertNotNil(roots["beta"])
    }

    func testChangesetActionsUpdateOnlyTargetHost() async {
        let mirror = MultiHostStateMirror()
        let resource = "ahp-changeset:/c1"
        let snapshot = Snapshot(
            resource: resource,
            state: .changeset(ChangesetState(status: .computing, files: [])),
            fromSeq: 1
        )
        await mirror.applySnapshot(host: "alpha", snapshot: snapshot)
        await mirror.applySnapshot(host: "beta", snapshot: snapshot)

        await mirror.apply(host: "alpha", envelope: ActionEnvelope(
            channel: resource,
            action: .changesetStatusChanged(ChangesetStatusChangedAction(
                type: .changesetStatusChanged,
                status: .ready
            )),
            serverSeq: 2
        ))

        let changesets = await mirror.changesets
        XCTAssertEqual(changesets[HostedResourceKey(hostId: "alpha", uri: resource)]?.status, .ready)
        XCTAssertEqual(changesets[HostedResourceKey(hostId: "beta", uri: resource)]?.status, .computing)
    }

    func testAnnotationsActionsUpdateOnlyTargetHost() async {
        let mirror = MultiHostStateMirror()
        let resource = "ahp-annotations:/s1"
        let snapshot = Snapshot(
            resource: resource,
            state: .annotations(AnnotationsState(annotations: [])),
            fromSeq: 1
        )
        await mirror.applySnapshot(host: "alpha", snapshot: snapshot)
        await mirror.applySnapshot(host: "beta", snapshot: snapshot)

        let annotation = Annotation(
            id: "ann-1",
            origin: AnnotationOrigin(session: "ahp-session:/s1"),
            resource: "file:///workspace/main.swift",
            resolved: false,
            entries: [AnnotationEntry(id: "e-1", text: .string("Check this"))]
        )
        await mirror.apply(host: "alpha", envelope: ActionEnvelope(
            channel: resource,
            action: .annotationsSet(AnnotationsSetAction(
                type: .annotationsSet,
                annotation: annotation
            )),
            serverSeq: 2
        ))

        let annotations = await mirror.annotations
        XCTAssertEqual(annotations[HostedResourceKey(hostId: "alpha", uri: resource)]?.annotations.count, 1)
        XCTAssertEqual(annotations[HostedResourceKey(hostId: "beta", uri: resource)]?.annotations.count, 0)
    }
}

private func makeAutomationDefinition(title: String) -> AutomationDefinition {
    AutomationDefinition(
        title: title,
        message: Message(text: "Run", origin: MessageOrigin(kind: .user)),
        session: AutomationSessionTemplate(),
        enabled: true,
        triggers: []
    )
}
