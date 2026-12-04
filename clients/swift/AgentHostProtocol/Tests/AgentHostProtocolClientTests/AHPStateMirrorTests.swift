// AHPStateMirrorTests — smoke test for the reducer façade.

import XCTest
import AgentHostProtocol
@testable import AgentHostProtocolClient

final class AHPStateMirrorTests: XCTestCase {

    func testRejectedActionEnvelopesLeaveStateUnchanged() async {
        let mirror = AHPStateMirror()
        let resource = "ahp-session:/s1"
        let initial = SessionState(
            provider: "test", title: "Old", status: .idle,
            lifecycle: .ready, activeClients: [], chats: []
        )
        let snapshot = Snapshot(resource: resource, state: .session(initial), fromSeq: 0)
        await mirror.applySnapshot(snapshot)
        var envelope = ActionEnvelope(
            channel: resource,
            action: .sessionTitleChanged(SessionTitleChangedAction(
                type: .sessionTitleChanged, title: "New"
            )),
            serverSeq: 1
        )

        for reason in ["not allowed", ""] {
            envelope.rejectionReason = reason
            await mirror.apply(envelope)
            let sessions = await mirror.sessions
            XCTAssertEqual(sessions[resource]?.title, "Old")
        }

        envelope.rejectionReason = nil
        envelope.serverSeq = 2
        await mirror.apply(envelope)
        let sessions = await mirror.sessions
        XCTAssertEqual(sessions[resource]?.title, "New")
    }

    func testCanvasSourcesAreReplacedClearedAndReset() async {
        let mirror = AHPStateMirror()
        let resource = "ahp-canvas:/preview"
        let initial = CanvasState(
            instanceId: "preview", extensionId: "project:preview", canvasId: "preview",
            uri: "https://example.test/old"
        )
        await mirror.applySnapshot(Snapshot(resource: resource, state: .canvas(initial), fromSeq: 1))
        var replacement = initial
        replacement.uri = "https://example.test/new"
        await mirror.apply(ActionEnvelope(
            channel: resource,
            action: .canvasStateChanged(CanvasStateChangedAction(type: .canvasStateChanged, canvas: replacement)),
            serverSeq: 2
        ))
        let replaced = await mirror.canvases
        replacement.uri = nil
        await mirror.apply(ActionEnvelope(
            channel: resource,
            action: .canvasStateChanged(CanvasStateChangedAction(type: .canvasStateChanged, canvas: replacement)),
            serverSeq: 3
        ))
        let unavailable = await mirror.canvases
        await mirror.reset()
        let remaining = await mirror.canvases
        XCTAssertEqual(
            [replaced[resource]?.uri, unavailable[resource]?.instanceId, unavailable[resource]?.uri],
            ["https://example.test/new", "preview", nil]
        )
        XCTAssertTrue(remaining.isEmpty)
    }

    func testSearchQueryChangeKeepsResultsAndResetsLifecycle() async {
        let mirror = AHPStateMirror()
        let resource = "ahp-search:/s1"
        let initial = SearchState(
            query: SearchQuery(text: "parseConfig", targets: [.sessions(SessionsSearchTarget(kind: .sessions))]),
            results: [],
            lifecycle: .completed(SearchCompletedLifecycleState(status: .completed, reason: .exhausted))
        )
        await mirror.applySnapshot(Snapshot(resource: resource, state: .search(initial), fromSeq: 1))
        let next = SearchQuery(text: "loadConfig", targets: [.sessions(SessionsSearchTarget(kind: .sessions))])
        await mirror.apply(ActionEnvelope(
            channel: resource,
            action: .searchQueryChanged(SearchQueryChangedAction(type: .searchQueryChanged, query: next)),
            serverSeq: 2
        ))
        let changed = await mirror.searches
        await mirror.reset()
        let remaining = await mirror.searches
        XCTAssertEqual(changed[resource]?.query.text, "loadConfig")
        XCTAssertEqual(changed[resource]?.lifecycle, .pending(SearchPendingLifecycleState(status: .pending)))
        XCTAssertTrue(remaining.isEmpty)
    }

    func testModelResponseDeltaAppendsToPartAndResetClears() async {
        let mirror = AHPStateMirror()
        let resource = "ahp-model-response:/r1"
        let initial = ModelResponseState(
            parts: [.markdown(MarkdownResponsePart(kind: .markdown, id: "p1", content: "Hel"))],
            lifecycle: .running(ModelResponseRunningLifecycleState(status: .running))
        )
        await mirror.applySnapshot(Snapshot(resource: resource, state: .modelResponse(initial), fromSeq: 1))
        await mirror.apply(ActionEnvelope(
            channel: resource,
            action: .modelResponseDelta(ModelResponseDeltaAction(type: .modelResponseDelta, partId: "p1", content: "lo")),
            serverSeq: 2
        ))
        let changed = await mirror.modelResponses
        await mirror.reset()
        let remaining = await mirror.modelResponses
        XCTAssertEqual(changed[resource]?.parts, [.markdown(MarkdownResponsePart(kind: .markdown, id: "p1", content: "Hello"))])
        XCTAssertEqual(changed[resource]?.lifecycle, .running(ModelResponseRunningLifecycleState(status: .running)))
        XCTAssertTrue(remaining.isEmpty)
    }

    func testApplySnapshotSeedsRootState() async {
        let mirror = AHPStateMirror()
        let agents = [
            AgentInfo(provider: "copilot", displayName: "Copilot", description: "", models: [])
        ]
        let snapshot = Snapshot(
            resource: RootResourceURI,
            state: .root(RootState(agents: agents)),
            fromSeq: 0
        )
        await mirror.applySnapshot(snapshot)
        let root = await mirror.rootState
        XCTAssertEqual(root.agents.count, 1)
        XCTAssertEqual(root.agents.first?.provider, "copilot")
    }

    func testApplySnapshotSeedsSessionState() async {
        let mirror = AHPStateMirror()
        let session = SessionState(
            provider: "test",
            title: "T",
            status: .idle,
            lifecycle: .ready,
            activeClients: [],
            chats: []
        )
        let snapshot = Snapshot(
            resource: "ahp-session:/s1",
            state: .session(session),
            fromSeq: 0
        )
        await mirror.applySnapshot(snapshot)
        let sessions = await mirror.sessions
        XCTAssertNotNil(sessions["ahp-session:/s1"])
    }

    func testAutomationIndexUsesLastDuplicateResourceAcrossSnapshotAndAction() async {
        let mirror = AHPStateMirror()
        let resource = "ahp-automation:/a1"
        let first = makeAutomationEntry(resource: resource, title: "First")
        let latest = makeAutomationEntry(resource: resource, title: "Latest")

        await mirror.applySnapshot(Snapshot(
            resource: "ahp-automations://",
            state: .automations(AutomationState(entries: [first, latest])),
            fromSeq: 0
        ))

        var automations = await mirror.automations
        XCTAssertEqual(automations.count, 1)
        XCTAssertEqual(automations[resource]?.definition.title, "Latest")

        let added = makeAutomationEntry(resource: "ahp-automation:/a2", title: "Added")
        await mirror.apply(ActionEnvelope(
            channel: "ahp-automations://",
            action: .automationSet(AutomationSetAction(
                type: .automationSet,
                automation: added
            )),
            serverSeq: 1
        ))

        automations = await mirror.automations
        XCTAssertEqual(automations.count, 2)
        XCTAssertEqual(automations[resource]?.definition.title, "Latest")
        XCTAssertEqual(automations[added.resource]?.definition.title, "Added")
    }

    func testApplyRootActionUpdatesRoot() async {
        let mirror = AHPStateMirror()
        let agents = [
            AgentInfo(provider: "x", displayName: "X", description: "", models: [])
        ]
        let envelope = ActionEnvelope(
            channel: RootResourceURI,
            action: .rootAgentsChanged(RootAgentsChangedAction(
                type: .rootAgentsChanged,
                agents: agents
            )),
            serverSeq: 1
        )
        await mirror.apply(envelope)
        let root = await mirror.rootState
        XCTAssertEqual(root.agents.count, 1)
        XCTAssertEqual(root.agents.first?.provider, "x")
    }

    func testApplySessionActionUpdatesSession() async {
        let mirror = AHPStateMirror()
        let initial = SessionState(
            provider: "test",
            title: "Old",
            status: .idle,
            lifecycle: .ready,
            activeClients: [],
            chats: []
        )
        await mirror.applySnapshot(Snapshot(
            resource: "ahp-session:/s1",
            state: .session(initial),
            fromSeq: 0
        ))

        let envelope = ActionEnvelope(
            channel: "ahp-session:/s1",
            action: .sessionTitleChanged(SessionTitleChangedAction(
                type: .sessionTitleChanged,
                title: "New"
            )),
            serverSeq: 1
        )
        await mirror.apply(envelope)
        let sessions = await mirror.sessions
        XCTAssertEqual(sessions["ahp-session:/s1"]?.title, "New")
    }

    func testResetClearsState() async {
        let mirror = AHPStateMirror()
        await mirror.applySnapshot(Snapshot(
            resource: RootResourceURI,
            state: .root(RootState(agents: [
                AgentInfo(provider: "copilot", displayName: "Copilot", description: "", models: [])
            ])),
            fromSeq: 0
        ))
        await mirror.reset()
        let root = await mirror.rootState
        XCTAssertEqual(root.agents.count, 0)
    }

    func testChangesetActionsUpdateSeededChangeset() async {
        let mirror = AHPStateMirror()
        let resource = "ahp-changeset:/c1"
        let initial = ChangesetState(status: .computing, files: [])
        await mirror.applySnapshot(Snapshot(resource: resource, state: .changeset(initial), fromSeq: 1))

        await mirror.apply(ActionEnvelope(
            channel: resource,
            action: .changesetStatusChanged(ChangesetStatusChangedAction(
                type: .changesetStatusChanged,
                status: .ready
            )),
            serverSeq: 2
        ))

        let changesets = await mirror.changesets
        XCTAssertEqual(changesets[resource]?.status, .ready)
    }

    func testAnnotationsActionsUpdateSeededAnnotations() async {
        let mirror = AHPStateMirror()
        let resource = "ahp-annotations:/s1"
        await mirror.applySnapshot(Snapshot(
            resource: resource,
            state: .annotations(AnnotationsState(annotations: [])),
            fromSeq: 1
        ))

        let annotation = Annotation(
            id: "ann-1",
            origin: AnnotationOrigin(session: "ahp-session:/s1"),
            resource: "file:///workspace/main.swift",
            resolved: false,
            entries: [AnnotationEntry(id: "e-1", text: .string("Looks good"))]
        )
        await mirror.apply(ActionEnvelope(
            channel: resource,
            action: .annotationsSet(AnnotationsSetAction(
                type: .annotationsSet,
                annotation: annotation
            )),
            serverSeq: 2
        ))

        let annotations = await mirror.annotations
        XCTAssertEqual(annotations[resource]?.annotations.count, 1)
        XCTAssertEqual(annotations[resource]?.annotations.first?.id, "ann-1")
    }
}

private func makeAutomationEntry(resource: String, title: String) -> AutomationEntry {
    AutomationEntry(
        resource: resource,
        definition: AutomationDefinition(
            title: title,
            message: Message(text: "Run", origin: MessageOrigin(kind: .user)),
            session: AutomationSessionTemplate(),
            enabled: true,
            triggers: []
        ),
        runs: [],
        operations: [.update, .run],
        createdAt: "2026-08-05T12:00:00Z",
        modifiedAt: "2026-08-05T12:00:00Z"
    )
}
