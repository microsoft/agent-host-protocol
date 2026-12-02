// ReducersTests.swift — Swift-specific reducer tests.
//
// Fixture-driven tests (covering all reducer logic) are in FixtureDrivenReducerTests.swift.
// This file only contains tests that CANNOT be expressed as JSON fixtures:
//   - Immutability checks (require identity/reference checks)
//   - isClientDispatchable (not part of reducer output)
//   - Timestamp behavior (fixtures mock to fixed value)

import XCTest
@testable import AgentHostProtocol

final class ReducersTests: XCTestCase {

    // MARK: - Constants

    private let S = "ahp-session:/test-session"
    private let C = "ahp-chat:/test-session/default"
    private let T = "turn-1"

    // MARK: - Fixtures

    private func makeRootState(agents: [AgentInfo] = []) -> RootState {
        RootState(agents: agents)
    }

    private func makeSessionState(
        lifecycle: SessionLifecycle = .creating,
        status: SessionStatus = .idle
    ) -> SessionState {
        SessionState(
            provider: "copilot",
            title: "Test Session",
            status: status,
            lifecycle: lifecycle,
            activeClients: [],
            chats: []
        )
    }

    private func makeChatStateWithActiveTurn() -> ChatState {
        ChatState(
            resource: C,
            title: "Test Chat",
            status: .inProgress,
            modifiedAt: "1970-01-01T00:00:02.000Z",
            turns: [],
            activeTurn: ActiveTurn(
                id: T,
                startedAt: "2026-07-09T20:00:00.000Z",
                message: Message(text: "Hello", origin: MessageOrigin(kind: .user)),
                responseParts: [],
                usage: nil
            )
        )
    }

    // MARK: - Immutability Checks

    func testRootReducerDoesNotMutateOriginalState() {
        let state = makeRootState(agents: [])
        let agents = [AgentInfo(provider: "x", displayName: "X", description: "x", models: [])]
        _ = rootReducer(
            state: state,
            action: .rootAgentsChanged(RootAgentsChangedAction(type: .rootAgentsChanged, agents: agents))
        )
        XCTAssertEqual(state.agents.count, 0)
    }

    func testChatReducerDoesNotMutateTurnsArray() {
        let turn1 = MaterializedTurn(id: "t1", message: Message(text: "First", origin: MessageOrigin(kind: .user)), responseParts: [], state: .complete)
        let turn2 = MaterializedTurn(id: "t2", message: Message(text: "Second", origin: MessageOrigin(kind: .user)), responseParts: [], state: .complete)
        let turn3 = MaterializedTurn(id: "t3", message: Message(text: "Third", origin: MessageOrigin(kind: .user)), responseParts: [], state: .complete)
        let state = ChatState(
            resource: C,
            title: "T",
            status: .idle,
            modifiedAt: "1970-01-01T00:00:01.000Z",
            turns: [.materialized(turn1), .materialized(turn2), .materialized(turn3)]
        )
        let original = state.turns
        _ = chatReducer(
            state: state,
            action: .chatTruncated(ChatTruncatedAction(type: .chatTruncated, turnId: "t1"))
        )
        XCTAssertEqual(state.turns.count, original.count)
    }

    // MARK: - Dispatch Validation

    func testPreviouslyMissingClientDispatchableActions() {
        XCTAssertTrue(isClientDispatchable(.rootConfigChanged(
            RootConfigChangedAction(type: .rootConfigChanged, config: [:])
        )))
        XCTAssertTrue(isClientDispatchable(.terminalInput(
            TerminalInputAction(type: .terminalInput, data: "hello")
        )))
        XCTAssertTrue(isClientDispatchable(.chatToolCallConfirmed(
            ChatToolCallConfirmedAction(turnId: T, toolCallId: "tool-1", approved: true)
        )))
        XCTAssertFalse(isClientDispatchable(.unknown(AnyCodable(["type": "root/configChanged"]))))
    }

    func testClientDispatchableReturnsTrue() {
        let actions: [StateAction] = [
            .chatTurnStarted(ChatTurnStartedAction(
                type: .chatTurnStarted, turnId: T, startedAt: "2026-07-09T20:00:00.000Z",
                message: Message(text: "Hello", origin: MessageOrigin(kind: .user))
            )),
            .chatTurnResume(ChatTurnResumeAction(
                type: .chatTurnResume,
                turnId: T
            )),
        ]
        XCTAssertTrue(actions.allSatisfy(isClientDispatchable))
    }

    func testAutomationCancellationIsClientDispatchable() {
        let action: StateAction = .automationRunCancelRequested(
            AutomationRunCancelRequestedAction(type: .automationRunCancelRequested)
        )
        XCTAssertTrue(isClientDispatchable(action))
    }

    func testChatArchiveIsClientDispatchable() {
        let action: StateAction = .chatIsArchivedChanged(
            ChatIsArchivedChangedAction(type: .chatIsArchivedChanged, isArchived: true)
        )
        XCTAssertTrue(isClientDispatchable(action))
    }

    func testChatConfigChangeIsClientDispatchable() {
        let action: StateAction = .chatConfigChanged(
            ChatConfigChangedAction(type: .chatConfigChanged, config: ["autoApprove": AnyCodable(true)])
        )
        XCTAssertTrue(isClientDispatchable(action))
        XCTAssertTrue(clientDispatchableActions.contains("chat/configChanged"))
    }

    func testChatReadStateIsClientDispatchable() {
        let action: StateAction = .chatIsReadChanged(
            ChatIsReadChangedAction(type: .chatIsReadChanged, isRead: true)
        )
        XCTAssertTrue(isClientDispatchable(action))
    }

    func testClientDispatchableReturnsFalse() {
        let action: StateAction = .sessionReady(SessionReadyAction(type: .sessionReady))
        XCTAssertFalse(isClientDispatchable(action))
    }

    // MARK: - Timestamp Behavior

    func testChatTurnStartedUpdatesModifiedAt() {
        let state = ChatState(
            resource: C,
            title: "Test Chat",
            status: .idle,
            modifiedAt: "1970-01-01T00:00:01.000Z",
            turns: []
        )
        let next = chatReducer(
            state: state,
            action: .chatTurnStarted(ChatTurnStartedAction(
                type: .chatTurnStarted, turnId: T, startedAt: "2026-07-09T20:00:00.000Z",
                message: Message(text: "Hello", origin: MessageOrigin(kind: .user))
            ))
        )
        XCTAssertEqual(next.modifiedAt, "2026-07-09T20:00:00.000Z")
        XCTAssertEqual(next.activeTurn?.startedAt, "2026-07-09T20:00:00.000Z")
    }

    func testChatTurnCompleteIgnoresInvalidTimestampWithoutCrashingOrMutatingState() {
        var state = makeChatStateWithActiveTurn()
        state.activeTurn?.startedAt = "not-a-timestamp"

        let next = chatReducer(
            state: state,
            action: .chatTurnComplete(ChatTurnCompleteAction(
                type: .chatTurnComplete,
                turnId: T,
                duration: 250
            ))
        )

        XCTAssertEqual(next, state)
        XCTAssertNotNil(next.activeTurn)
        XCTAssertTrue(next.turns.isEmpty)
    }

    func testChatTurnCompleteIgnoresOverflowingDurationWithoutMutatingState() {
        let state = makeChatStateWithActiveTurn()

        let next = chatReducer(
            state: state,
            action: .chatTurnComplete(ChatTurnCompleteAction(
                type: .chatTurnComplete,
                turnId: T,
                duration: Int.max
            ))
        )

        XCTAssertEqual(next, state)
        XCTAssertNotNil(next.activeTurn)
        XCTAssertTrue(next.turns.isEmpty)
    }

    func testChatTurnCancelledIgnoresInvalidTimestampWithoutMutatingState() {
        var state = makeChatStateWithActiveTurn()
        state.activeTurn?.startedAt = "bad-ts"

        let next = chatReducer(
            state: state,
            action: .chatTurnCancelled(ChatTurnCancelledAction(
                type: .chatTurnCancelled,
                turnId: T,
                duration: 100
            ))
        )

        XCTAssertEqual(next, state)
    }

    func testTitleChangedUpdatesTitle() {
        let state = makeSessionState(lifecycle: .ready)
        let next = sessionReducer(
            state: state,
            action: .sessionTitleChanged(SessionTitleChangedAction(
                type: .sessionTitleChanged, title: "New Title"
            ))
        )
        XCTAssertEqual(next.title, "New Title")
    }
}
