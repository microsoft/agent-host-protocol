// AHPClientTests — request/response, subscription fan-out, events tap,
// unsubscribe, and shutdown behaviour for `AHPClient`.

import XCTest
import AgentHostProtocol
@testable import AgentHostProtocolClient

final class AHPClientTests: XCTestCase {

    // MARK: - request_response_round_trip

    func testInitializeHandshakeRoundTrip() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        // Server task: respond to `initialize`.
        let serverTask = Task {
            let request = try await readRequest(from: serverSide, expectedMethod: "initialize")
            let result = InitializeResult(
                protocolVersion: "0.2.0",
                serverSeq: 0,
                snapshots: []
            )
            try await respond(to: request.id, with: result, on: serverSide)
        }

        let init1 = try await client.initialize(
            clientId: "test-client",
            protocolVersions: ["0.2.0"],
            initialSubscriptions: []
        )
        XCTAssertEqual(init1.protocolVersion, "0.2.0")
        XCTAssertEqual(init1.serverSeq, 0)

        try await serverTask.value
        await client.shutdown()
    }

    // MARK: - typed requests

    func testTypedRequestInfersResultAndPreservesParams() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        let serverTask = Task {
            let request = try await readRequest(from: serverSide, expectedMethod: "listSessions")
            let paramsData = try JSONEncoder().encode(XCTUnwrap(request.params))
            let params = try JSONDecoder().decode(ListSessionsParams.self, from: paramsData)
            XCTAssertEqual(params.channel, RootResourceURI)
            XCTAssertEqual(params.limit, 7)
            XCTAssertEqual(params.cursor, "page-1")
            XCTAssertEqual(params.meta?["trace"]?.value as? String, "trace-1")
            let result = ListSessionsResult(nextCursor: "page-2", items: [SessionSummary(
                provider: "test",
                title: "Session",
                status: .idle,
                resource: "ahp-session:/s1",
                createdAt: "1970-01-01T00:00:00.001Z",
                modifiedAt: "1970-01-01T00:00:00.001Z"
            )])
            try await respond(to: request.id, with: result, on: serverSide)
        }

        let result = try await client.request(ListSessionsParams(
            channel: RootResourceURI,
            meta: ["trace": AnyCodable("trace-1")],
            limit: 7,
            cursor: "page-1"
        ))
        XCTAssertEqual(result.items.map(\.resource), ["ahp-session:/s1"])
        XCTAssertEqual(result.nextCursor, "page-2")

        try await serverTask.value
        await client.shutdown()
    }

    func testTypedNullResultAcceptsNullAndRejectsPayload() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        let serverTask = Task {
            let create = try await readRequest(from: serverSide, expectedMethod: "createSession")
            let paramsData = try JSONEncoder().encode(XCTUnwrap(create.params))
            let params = try JSONDecoder().decode(CreateSessionParams.self, from: paramsData)
            XCTAssertEqual(params.channel, "ahp-session:/s1")
            XCTAssertEqual(params.provider, "test")
            try await respond(to: create.id, with: AnyCodable(NSNull()), on: serverSide)

            let dispose = try await readRequest(from: serverSide, expectedMethod: "disposeSession")
            try await respond(to: dispose.id, with: [String: String](), on: serverSide)
        }

        let _: AHPNullResult = try await client.request(CreateSessionParams(
            channel: "ahp-session:/s1", provider: "test"
        ))
        do {
            try await client.request(DisposeSessionParams(channel: "ahp-session:/s1"))
            XCTFail("expected a decoding error for a non-null result")
        } catch let error as AHPClientError {
            guard case .decoding = error else {
                XCTFail("expected .decoding, got \(error)")
                return
            }
        }

        try await serverTask.value
        await client.shutdown()
    }

    // MARK: - ping

    func testPingTargetsRootChannelAndResolvesOnNullResult() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        // Server task: answer a single `ping` with a null result.
        let serverTask = Task {
            let request = try await readRequest(from: serverSide, expectedMethod: "ping")
            // `ping` is a connection-level command scoped to the root channel.
            let params = try XCTUnwrap(request.params)
            let paramsData = try JSONEncoder().encode(params)
            let obj = try JSONSerialization.jsonObject(with: paramsData) as? [String: Any]
            XCTAssertEqual(obj?["channel"] as? String, RootResourceURI)

            // The response itself is the signal; `ping` carries a null result.
            let dict: [String: Any] = ["jsonrpc": "2.0", "id": request.id, "result": NSNull()]
            let wireBytes = try JSONSerialization.data(withJSONObject: dict)
            try await serverSide.send(.text(String(data: wireBytes, encoding: .utf8)!))
        }

        try await client.ping()

        try await serverTask.value
        await client.shutdown()
    }

    // MARK: - subscribe_streams_actions

    func testSubscribeStreamsActions() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        let serverTask = Task {
            // Respond to subscribe with a session snapshot.
            let request = try await readRequest(from: serverSide, expectedMethod: "subscribe")
            let snap = SubscribeResult(snapshot: Snapshot(
                resource: "ahp-session:/s1",
                state: .session(SessionState(
                    provider: "test",
                    title: "T",
                    status: .idle,
                    lifecycle: .ready,
                    activeClients: [],
                    chats: []
                )),
                fromSeq: 0
            ))
            try await respond(to: request.id, with: snap, on: serverSide)

            // Push an action notification scoped to the subscribed URI.
            let envelope = ActionEnvelope(
                channel: "ahp-session:/s1",
                action: .sessionTitleChanged(SessionTitleChangedAction(
                    type: .sessionTitleChanged,
                    title: "Hello"
                )),
                serverSeq: 1
            )
            try await pushNotification(
                method: "action",
                params: envelope,
                on: serverSide
            )
        }

        let (_, stream) = try await client.subscribe("ahp-session:/s1")
        var iter = stream.makeAsyncIterator()
        let event = try await nextWithTimeout(&iter)
        guard case .action(let envelope) = event else {
            XCTFail("expected an action event, got \(String(describing: event))")
            return
        }
        XCTAssertEqual(envelope.serverSeq, 1)
        XCTAssertEqual(envelope.channel, "ahp-session:/s1")
        guard case .sessionTitleChanged(let action) = envelope.action else {
            XCTFail("unexpected action variant")
            return
        }
        XCTAssertEqual(action.title, "Hello")

        try await serverTask.value
        await client.shutdown()
    }

    func testActionDecodingFailurePreservesHeaderAndReachesBothStreams() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        let events = await client.events
        let subscription = await client.attachSubscription("ahp-session:/s1")
        try await client.connect()

        try await pushNotification(
            method: "action",
            params: AnyCodable([
                "channel": "ahp-session:/s1",
                "serverSeq": 42,
                "origin": ["clientId": "test-client", "clientSeq": 7],
                "rejectionReason": "rejected",
                "action": ["type": "session/titleChanged"],
            ]),
            on: serverSide
        )

        var subscriptionIter = subscription.makeAsyncIterator()
        let nextSubscriptionEvent = try await nextWithTimeout(&subscriptionIter)
        let subscriptionEvent = try XCTUnwrap(nextSubscriptionEvent)
        var eventIter = events.makeAsyncIterator()
        let nextClientEvent = try await nextWithTimeout(&eventIter)
        let clientEvent = try XCTUnwrap(nextClientEvent)
        XCTAssertEqual(clientEvent.resource, "ahp-session:/s1")

        for event in [subscriptionEvent, clientEvent.event] {
            guard case .actionDecodingFailed(
                let channel, let seq, let origin, let rejectionReason, let error
            ) = event else {
                XCTFail("expected actionDecodingFailed, got \(event)")
                await client.shutdown()
                return
            }
            XCTAssertEqual(channel, "ahp-session:/s1")
            XCTAssertEqual(seq, 42)
            XCTAssertEqual(origin?.clientId, "test-client")
            XCTAssertEqual(origin?.clientSeq, 7)
            XCTAssertEqual(rejectionReason, "rejected")
            guard case DecodingError.keyNotFound(let key, let context) = error else {
                XCTFail("expected the original missing-title decoding error, got \(error)")
                await client.shutdown()
                return
            }
            XCTAssertEqual(key.stringValue, "title")
            XCTAssertEqual(context.codingPath.map(\.stringValue), ["action"])
        }
        let lastSeen = await client.lastSeenServerSeq
        XCTAssertEqual(lastSeen, 42)
        await client.shutdown()
    }

    func testActionDecodingFailureWithoutOriginKeepsCursorMonotonic() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        let subscription = await client.attachSubscription("ahp-session:/s1")
        try await client.connect()
        var iter = subscription.makeAsyncIterator()

        for seq in [4, 2] {
            try await pushNotification(
                method: "action",
                params: AnyCodable([
                    "channel": "ahp-session:/s1",
                    "serverSeq": seq,
                    "action": ["type": "session/titleChanged"],
                ]),
                on: serverSide
            )
            let event = try await nextWithTimeout(&iter)
            guard case .actionDecodingFailed(_, let serverSeq, let origin, let reason, _) = event else {
                XCTFail("expected actionDecodingFailed, got \(String(describing: event))")
                await client.shutdown()
                return
            }
            XCTAssertEqual(serverSeq, seq)
            XCTAssertNil(origin)
            XCTAssertNil(reason)
            let lastSeen = await client.lastSeenServerSeq
            XCTAssertEqual(lastSeen, 4)
        }
        await client.shutdown()
    }

    func testMalformedActionHeadersAreDroppedAndUnknownActionsStillDecode() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        let events = await client.events
        let subscription = await client.attachSubscription("ahp-session:/s1")
        try await client.connect()

        // Neither malformed header should emit an event or move the cursor.
        for params in [
            AnyCodable([
                "serverSeq": 99,
                "action": ["type": "session/titleChanged"],
            ]),
            AnyCodable([
                "channel": "ahp-session:/s1",
                "serverSeq": 98,
                "origin": ["clientId": "test-client"],
                "action": ["type": "session/titleChanged"],
            ]),
        ] {
            try await pushNotification(method: "action", params: params, on: serverSide)
        }
        // A later valid header is a barrier: earlier notifications are handled first.
        try await pushNotification(
            method: "action",
            params: AnyCodable([
                "channel": "ahp-session:/s1",
                "serverSeq": 1,
                "action": ["type": "future/action"],
            ]),
            on: serverSide
        )

        var subscriptionIter = subscription.makeAsyncIterator()
        let nextSubscriptionEvent = try await nextWithTimeout(&subscriptionIter)
        let subscriptionEvent = try XCTUnwrap(nextSubscriptionEvent)
        var eventIter = events.makeAsyncIterator()
        let nextClientEvent = try await nextWithTimeout(&eventIter)
        let clientEvent = try XCTUnwrap(nextClientEvent)
        XCTAssertEqual(clientEvent.resource, "ahp-session:/s1")
        for event in [subscriptionEvent, clientEvent.event] {
            guard case .action(let envelope) = event, case .unknown = envelope.action else {
                XCTFail("expected an unknown action, got \(event)")
                await client.shutdown()
                return
            }
            XCTAssertEqual(envelope.serverSeq, 1)
        }
        let lastSeen = await client.lastSeenServerSeq
        XCTAssertEqual(lastSeen, 1)
        await client.shutdown()
    }

    // MARK: - events_tap_captures_handshake_notifications

    func testEventsTapCapturesHandshakeNotifications() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)

        // Attach the events tap BEFORE connect so the receive loop has a
        // continuation to deliver into. This is the contract that guards
        // against the bug PR 1 caught (handshake notifications dropped when
        // the events stream isn't attached early).
        let events = await client.events
        var eventIter = events.makeAsyncIterator()

        try await client.connect()

        let serverTask = Task {
            let request = try await readRequest(from: serverSide, expectedMethod: "initialize")
            let result = InitializeResult(
                protocolVersion: "0.2.0",
                serverSeq: 0,
                snapshots: []
            )
            try await respond(to: request.id, with: result, on: serverSide)

            // Push a protocol notification *during* the handshake window.
            let params = SessionAddedParams(
                channel: RootResourceURI,
                summary: SessionSummary(
                    provider: "test",
                    title: "T",
                    status: .idle,
                    resource: "ahp-session:/s1",
                    createdAt: "1970-01-01T00:00:00.001Z",
                    modifiedAt: "1970-01-01T00:00:00.001Z"
                )
            )
            try await pushNotification(
                method: "root/sessionAdded",
                params: params,
                on: serverSide
            )
        }

        _ = try await client.initialize(
            clientId: "test-client",
            protocolVersions: ["0.2.0"],
            initialSubscriptions: []
        )

        let event = try await nextWithTimeout(&eventIter)
        guard let event else {
            XCTFail("events stream finished before delivering the notification")
            return
        }
        XCTAssertEqual(event.resource, RootResourceURI, "session-added notifications carry the root channel")
        guard case .sessionAdded = event.event else {
            XCTFail("expected sessionAdded notification, got \(event.event)")
            return
        }

        try await serverTask.value
        await client.shutdown()
    }

    func testAutomationCatalogueActionsDispatchToSubscriptionsAndEvents() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        let events = await client.events
        let subscription = await client.attachSubscription("ahp-automations://")
        try await client.connect()

        let resource = "ahp-automation:/a1"

        let serverTask = Task {
            try await pushNotification(
                method: "action",
                params: ActionEnvelope(
                    channel: "ahp-automations://",
                    action: .automationRemoved(AutomationRemovedAction(
                        type: .automationRemoved,
                        resource: resource
                    )),
                    serverSeq: 1
                ),
                on: serverSide
            )
        }

        var subscriptionIter = subscription.makeAsyncIterator()
        let event = try await nextWithTimeout(&subscriptionIter)
        guard case .action(let envelope) = event,
              case .automationRemoved(let removed) = envelope.action else {
            XCTFail("expected automation/removed action, got \(String(describing: event))")
            return
        }
        XCTAssertEqual(removed.resource, resource)

        var eventIter = events.makeAsyncIterator()
        let nextEvent = try await nextWithTimeout(&eventIter)
        let clientEvent = try XCTUnwrap(nextEvent)
        XCTAssertEqual(clientEvent.resource, "ahp-automations://")
        guard case .action(let envelope) = clientEvent.event,
              case .automationRemoved(let removed) = envelope.action else {
            XCTFail("expected automation/removed client event")
            return
        }
        XCTAssertEqual(removed.resource, resource)

        try await serverTask.value
        await client.shutdown()
    }

    // MARK: - unexpected_close_fails_pending_requests

    func testUnexpectedCloseFailsPendingRequests() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        // Server side closes before responding.
        let serverTask = Task {
            // Wait for the request to arrive but don't reply.
            _ = try await readRequest(from: serverSide, expectedMethod: "initialize")
            try await serverSide.close()
        }

        do {
            _ = try await client.initialize(
                clientId: "test-client",
                protocolVersions: ["0.2.0"],
                initialSubscriptions: []
            )
            XCTFail("expected an error from initialize")
        } catch let error as AHPClientError {
            switch error {
            case .shutdown, .transport:
                break
            default:
                XCTFail("expected .shutdown or .transport, got \(error)")
            }
        }

        try await serverTask.value
        await client.shutdown()
    }

    // MARK: - unsubscribe_drops_per_uri_stream

    func testUnsubscribeFinishesPerUriStream() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        let stream = await client.attachSubscription("ahp-session:/s1")

        // Server task: drain the unsubscribe notification so the writer
        // doesn't park forever when the test ends.
        let serverTask = Task {
            _ = try await readNotification(from: serverSide, expectedMethod: "unsubscribe")
        }

        try await client.unsubscribe("ahp-session:/s1")

        // Drain the stream: it should finish cleanly.
        var collected: [SubscriptionEvent] = []
        for await event in stream {
            collected.append(event)
        }
        XCTAssertTrue(collected.isEmpty, "expected stream to finish without delivering events")

        try await serverTask.value
        await client.shutdown()
    }

    func testUnsubscribeFinishesAllStreamsForUri() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        let firstStream = await client.attachSubscription("ahp-session:/s1")
        let secondStream = await client.attachSubscription("ahp-session:/s1")

        let serverTask = Task {
            _ = try await readNotification(from: serverSide, expectedMethod: "unsubscribe")
        }

        try await client.unsubscribe("ahp-session:/s1")

        var firstIter = firstStream.makeAsyncIterator()
        let firstEvent = try await nextWithTimeout(&firstIter)
        XCTAssertNil(firstEvent)

        var secondIter = secondStream.makeAsyncIterator()
        let secondEvent = try await nextWithTimeout(&secondIter)
        XCTAssertNil(secondEvent)

        try await serverTask.value
        await client.shutdown()
    }

    // MARK: - shutdown finishes streams

    func testShutdownTerminatesAllStreams() async throws {
        let (clientSide, _) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        let events = await client.events
        let stateChanges = await client.stateChanges
        let subStream = await client.attachSubscription("ahp-session:/s1")

        await client.shutdown()

        var subCollected = 0
        for await _ in subStream { subCollected += 1 }
        XCTAssertEqual(subCollected, 0)

        var eventsCollected = 0
        for await _ in events { eventsCollected += 1 }
        XCTAssertEqual(eventsCollected, 0)

        // stateChanges receives a final `.disconnected` then finishes.
        var lastState: ConnectionState?
        for await state in stateChanges {
            lastState = state
        }
        XCTAssertEqual(lastState, .disconnected)
    }

    // MARK: - subscribe failure cleans up the listener

    func testSubscribeFailureCleansUpListener() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        // Server task: respond to `subscribe` with a JSON-RPC error.
        let serverTask = Task {
            let request = try await readRequest(from: serverSide, expectedMethod: "subscribe")
            let dict: [String: Any] = [
                "jsonrpc": "2.0",
                "id": request.id,
                "error": [
                    "code": -32602,
                    "message": "no such resource",
                ] as [String: Any],
            ]
            let bytes = try JSONSerialization.data(withJSONObject: dict)
            try await serverSide.send(.text(String(data: bytes, encoding: .utf8)!))
        }

        do {
            _ = try await client.subscribe("ahp-session:/missing")
            XCTFail("expected an RPC error")
        } catch let error as AHPClientError {
            guard case .rpc(let code, _, _) = error else {
                XCTFail("expected .rpc, got \(error)")
                return
            }
            XCTAssertEqual(code, -32602)
        }

        try await serverTask.value

        // The listener attached optimistically by `subscribe` must have been
        // removed when the request failed. Otherwise it would accumulate
        // unread events forever (the consumer never received the stream).
        let count = await client._listenerCount(forUri: "ahp-session:/missing")
        XCTAssertEqual(count, 0, "subscribe failure should clean up its listener")

        // The pending continuation should also have been cleared.
        let pendingCount = await client._pendingCount()
        XCTAssertEqual(pendingCount, 0, "errored request must clear its pending entry")

        await client.shutdown()
    }

    // MARK: - dispatch supports caller-owned clientSeq

    func testDispatchCanUseExplicitClientSeq() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        let action = StateAction.sessionTitleChanged(SessionTitleChangedAction(
            type: .sessionTitleChanged,
            title: "From app outbox"
        ))

        let serverTask = Task {
            let first = try await readDispatchNotification(from: serverSide)
            XCTAssertEqual(first.clientSeq, 42)
            XCTAssertEqual(first.channel, "ahp-session:/s1")

            let second = try await readDispatchNotification(from: serverSide)
            XCTAssertEqual(second.clientSeq, 43)
            XCTAssertEqual(second.channel, "ahp-session:/s1")
        }

        let explicit = try await client.dispatch(action, channel: "ahp-session:/s1", clientSeq: 42)
        XCTAssertEqual(explicit.clientSeq, 42)

        let automatic = try await client.dispatch(action, channel: "ahp-session:/s1")
        XCTAssertEqual(automatic.clientSeq, 43)

        try await serverTask.value
        await client.shutdown()
    }

    // MARK: - keepalive

    func testKeepAlivePingsCapableTransport() async throws {
        let transport = PingCountingTransport()
        let client = AHPClient(
            transport: transport,
            config: AHPClientConfig(keepAlive: .enabled(
                interval: .milliseconds(10),
                timeout: .milliseconds(10)
            ))
        )

        try await client.connect()
        await waitUntil { await transport.pingCount() >= 2 }

        await client.shutdown()
    }

    func testKeepAliveDisabledDoesNotPing() async throws {
        let transport = PingCountingTransport()
        let client = AHPClient(transport: transport, config: AHPClientConfig(keepAlive: .disabled))

        try await client.connect()
        try? await Task.sleep(for: .milliseconds(50))

        let pingCount = await transport.pingCount()
        XCTAssertEqual(pingCount, 0)

        await client.shutdown()
    }

    func testKeepAliveFailureDisconnectsClient() async throws {
        let transport = PingCountingTransport(failPing: true)
        let client = AHPClient(
            transport: transport,
            config: AHPClientConfig(keepAlive: .enabled(
                interval: .milliseconds(10),
                timeout: .milliseconds(10)
            ))
        )

        try await client.connect()
        await waitUntil { await client.connectionState == .disconnected }

        let closeCount = await transport.closeCount()
        XCTAssertEqual(closeCount, 1)
    }


    // MARK: - request_throws_cancellation_when_task_is_cancelled

    /// When the surrounding `Task` is cancelled while a
    /// `request` is in flight (server hasn't responded yet), the call
    /// throws `CancellationError()` and the pending entry is removed.
    func testRequestThrowsCancellationWhenTaskIsCancelled() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        // Server: drain the request frame but never respond.
        let serverDrain = Task {
            _ = try? await serverSide.recv()
        }

        // Start a child Task issuing the request, then cancel it.
        let requestTask = Task {
            do {
                let _: InitializeResult = try await client.request(
                    method: "initialize",
                    params: InitializeParams(
                        channel: RootResourceURI,
                        protocolVersions: ["0.1.0"],
                        clientId: "test"
                    )
                )
                return Result<Void, Error>.success(())
            } catch {
                return Result<Void, Error>.failure(error)
            }
        }

        // Give the request a moment to register the pending entry and
        // push the wire bytes.
        try await Task.sleep(for: .milliseconds(50))
        let pendingBefore = await client._pendingCount()
        XCTAssertEqual(pendingBefore, 1, "request should be in flight before cancel")

        requestTask.cancel()
        let outcome = await requestTask.value
        switch outcome {
        case .success:
            XCTFail("expected cancellation to surface, got success")
        case .failure(let error):
            XCTAssertTrue(error is CancellationError,
                          "expected CancellationError, got \(type(of: error)): \(error)")
        }
        let pendingAfter = await client._pendingCount()
        XCTAssertEqual(pendingAfter, 0,
                       "cancellation should clean up the pending entry")

        await client.shutdown()
        _ = await serverDrain.value
    }

    // MARK: - request_fast_fails_when_task_already_cancelled

    /// If the surrounding `Task` is already cancelled before
    /// `request` is awaited, the method fast-fails with
    /// `CancellationError()` without minting a request id or pushing
    /// wire bytes.
    func testRequestFastFailsWhenTaskAlreadyCancelled() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        // Drain anything on the server side just in case.
        let serverDrain = Task {
            while let _ = try? await serverSide.recv() {}
        }

        let outerTask = Task {
            // Sleep so we have time to externally cancel the task before
            // the request call is reached.
            try? await Task.sleep(for: .milliseconds(100))
            do {
                let _: InitializeResult = try await client.request(
                    method: "initialize",
                    params: InitializeParams(
                        channel: RootResourceURI,
                        protocolVersions: ["0.1.0"],
                        clientId: "test"
                    )
                )
                return Result<Void, Error>.success(())
            } catch {
                return Result<Void, Error>.failure(error)
            }
        }

        // Cancel the task BEFORE its sleep completes.
        try await Task.sleep(for: .milliseconds(20))
        outerTask.cancel()

        let outcome = await outerTask.value
        switch outcome {
        case .success:
            XCTFail("expected cancellation to surface, got success")
        case .failure(let error):
            XCTAssertTrue(error is CancellationError,
                          "expected CancellationError, got \(type(of: error)): \(error)")
        }
        let pendingCount = await client._pendingCount()
        XCTAssertEqual(pendingCount, 0,
                       "fast-fail path should not register a pending entry")

        await client.shutdown()
        serverDrain.cancel()
        _ = await serverDrain.value
    }

    // MARK: - request_completes_normally_when_not_cancelled

    /// Regression: cancellation support must not break the happy-path
    /// where the server responds before any cancellation.
    func testRequestCompletesNormallyWhenNotCancelled() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        let serverTask = Task {
            let request = try await readRequest(from: serverSide, expectedMethod: "initialize")
            let result = InitializeResult(
                protocolVersion: "0.1.0",
                serverSeq: 0,
                snapshots: []
            )
            try await respond(to: request.id, with: result, on: serverSide)
        }

        let result: InitializeResult = try await client.request(
            method: "initialize",
            params: InitializeParams(
                channel: RootResourceURI,
                protocolVersions: ["0.1.0"],
                clientId: "test"
            )
        )
        XCTAssertEqual(result.serverSeq, 0)
        try await serverTask.value
        let pendingCount = await client._pendingCount()
        XCTAssertEqual(pendingCount, 0)

        await client.shutdown()
    }

    // MARK: - request_raw_round_trips_json

    /// `requestRaw` accepts and returns raw JSON `Data`, useful
    /// as an escape hatch for extension RPCs whose params types can't
    /// satisfy `Sendable` (e.g. Swift 6 default-isolation interaction).
    func testRequestRawRoundTripsJSON() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        let serverTask = Task {
            let request = try await readRequest(from: serverSide, expectedMethod: "extensions/echo")
            // Echo a static JSON blob back as the result.
            let resultJSON: [String: Any] = ["echoed": true, "n": 7]
            let respDict: [String: Any] = [
                "jsonrpc": "2.0",
                "id": request.id,
                "result": resultJSON,
            ]
            let bytes = try JSONSerialization.data(withJSONObject: respDict)
            try await serverSide.send(.text(String(data: bytes, encoding: .utf8)!))
        }

        let paramsBytes = try JSONSerialization.data(
            withJSONObject: ["greeting": "hi"] as [String: Any]
        )
        let resultBytes = try await client.requestRaw(
            method: "extensions/echo",
            paramsData: paramsBytes
        )
        let resultObj = try JSONSerialization.jsonObject(with: resultBytes) as? [String: Any]
        XCTAssertEqual(resultObj?["echoed"] as? Bool, true)
        XCTAssertEqual(resultObj?["n"] as? Int, 7)

        try await serverTask.value
        await client.shutdown()
    }


    func testResourceReadSendWrapperTargetsRootChannel() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        let serverTask = Task {
            let request = try await readRequest(from: serverSide, expectedMethod: "resourceRead")
            let paramsCodable = try XCTUnwrap(request.params)
            let paramsData = try JSONEncoder().encode(paramsCodable)
            let params = try JSONDecoder().decode(ResourceReadParams.self, from: paramsData)
            // The wrapper must force the root channel regardless of caller input.
            XCTAssertEqual(params.channel, RootResourceURI)
            XCTAssertEqual(params.uri, "ahp-resource:/notes.txt")
            try await respond(
                to: request.id,
                with: ResourceReadResult(data: "hi", encoding: .utf8),
                on: serverSide
            )
        }

        let result = try await client.resourceRead(
            ResourceReadParams(channel: "", uri: "ahp-resource:/notes.txt")
        )
        XCTAssertEqual(result.data, "hi")
        XCTAssertEqual(result.encoding, .utf8)

        try await serverTask.value
        await client.shutdown()
    }

    func testCompletionsSendWrapperPreservesChannel() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        let serverTask = Task {
            let request = try await readRequest(from: serverSide, expectedMethod: "completions")
            let paramsCodable = try XCTUnwrap(request.params)
            let paramsData = try JSONEncoder().encode(paramsCodable)
            let params = try JSONDecoder().decode(CompletionsParams.self, from: paramsData)
            // The wrapper must preserve the caller-supplied chat channel.
            XCTAssertEqual(params.channel, "ahp-chat:/abc")
            XCTAssertEqual(params.kind, .userMessage)
            XCTAssertEqual(params.text, "look at @foo")
            XCTAssertEqual(params.offset, 12)
            try await respond(
                to: request.id,
                with: CompletionsResult(items: []),
                on: serverSide
            )
        }

        let result = try await client.completions(
            CompletionsParams(channel: "ahp-chat:/abc", kind: .userMessage, text: "look at @foo", offset: 12)
        )
        XCTAssertEqual(result.items.count, 0)

        try await serverTask.value
        await client.shutdown()
    }

    func testSessionConfigCompletionsSendWrapperTargetsRootChannel() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        let serverTask = Task {
            let request = try await readRequest(from: serverSide, expectedMethod: "sessionConfigCompletions")
            let paramsCodable = try XCTUnwrap(request.params)
            let paramsData = try JSONEncoder().encode(paramsCodable)
            let params = try JSONDecoder().decode(SessionConfigCompletionsParams.self, from: paramsData)
            // The wrapper must force the root channel regardless of caller input.
            XCTAssertEqual(params.channel, RootResourceURI)
            XCTAssertEqual(params.property, "baseBranch")
            XCTAssertEqual(params.query, "ma")
            try await respond(
                to: request.id,
                with: SessionConfigCompletionsResult(items: [
                    SessionConfigValueItem(value: "main", label: "main", description: nil),
                ]),
                on: serverSide
            )
        }

        let result = try await client.sessionConfigCompletions(
            SessionConfigCompletionsParams(channel: "", property: "baseBranch", query: "ma")
        )
        XCTAssertEqual(result.items.first?.value, "main")

        try await serverTask.value
        await client.shutdown()
    }

    func testInboundResourceRequestRoutesToTypedHandler() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        await client.setResourceRequestHandlers(ResourceRequestHandlers(
            onResourceRead: { params in
                XCTAssertEqual(params.uri, "ahp-resource:/from-server.txt")
                return ResourceReadResult(data: "server-data", encoding: .utf8)
            }
        ))

        // A registered method is answered by the typed handler.
        let readReq = JsonRpcMessage.request(
            id: 100,
            method: "resourceRead",
            params: AnyCodable([
                "channel": "ahp-root://",
                "uri": "ahp-resource:/from-server.txt",
            ])
        )
        try await serverSide.send(TransportMessage.encoded(readReq))

        let readReply = try await readParsed(from: serverSide)
        guard case .successResponse(let id, let result) = readReply else {
            return XCTFail("expected successResponse, got \(readReply)")
        }
        XCTAssertEqual(id, 100)
        let resultData = try JSONEncoder().encode(result)
        let decoded = try JSONDecoder().decode(ResourceReadResult.self, from: resultData)
        XCTAssertEqual(decoded.data, "server-data")

        // An unregistered method falls through to MethodNotFound.
        let writeReq = JsonRpcMessage.request(
            id: 101,
            method: "resourceWrite",
            params: AnyCodable([
                "channel": "ahp-root://",
                "uri": "ahp-resource:/x.txt",
                "data": "y",
                "encoding": "utf-8",
            ])
        )
        try await serverSide.send(TransportMessage.encoded(writeReq))

        let writeReply = try await readParsed(from: serverSide)
        guard case .errorResponse(let errId, let error) = writeReply else {
            return XCTFail("expected errorResponse, got \(writeReply)")
        }
        XCTAssertEqual(errId, 101)
        XCTAssertEqual(error.code, -32601)

        await client.shutdown()
    }

    private func readParsed(from transport: InMemoryTransport) async throws -> JsonRpcMessage {
        guard let raw = try await transport.recv() else {
            throw TestError.unexpectedClose
        }
        return try raw.intoParsed()
    }

    private struct ParsedRequest { let id: Int; let method: String; let params: AnyCodable? }

    private func readRequest(
        from transport: InMemoryTransport,
        expectedMethod: String
    ) async throws -> ParsedRequest {
        guard let raw = try await transport.recv() else {
            throw TestError.unexpectedClose
        }
        let parsed = try raw.intoParsed()
        guard case .request(let id, let method, let params) = parsed else {
            throw TestError.unexpectedMessage("expected request, got \(parsed)")
        }
        XCTAssertEqual(method, expectedMethod)
        return ParsedRequest(id: id, method: method, params: params)
    }

    private func readNotification(
        from transport: InMemoryTransport,
        expectedMethod: String
    ) async throws -> AnyCodable? {
        guard let raw = try await transport.recv() else {
            throw TestError.unexpectedClose
        }
        let parsed = try raw.intoParsed()
        guard case .notification(let method, let params) = parsed else {
            throw TestError.unexpectedMessage("expected notification, got \(parsed)")
        }
        XCTAssertEqual(method, expectedMethod)
        return params
    }

    private func readDispatchNotification(from transport: InMemoryTransport) async throws -> DispatchActionParams {
        guard let params = try await readNotification(from: transport, expectedMethod: "dispatchAction") else {
            throw TestError.unexpectedMessage("dispatchAction notification missing params")
        }
        let data = try JSONEncoder().encode(params)
        return try JSONDecoder().decode(DispatchActionParams.self, from: data)
    }

    private func respond<R: Encodable>(
        to id: Int,
        with result: R,
        on transport: InMemoryTransport
    ) async throws {
        let wire = try makeResponseWire(id: id, result: result)
        try await transport.send(wire)
    }

    private func pushNotification<P: Encodable>(
        method: String,
        params: P,
        on transport: InMemoryTransport
    ) async throws {
        let wire = try makeNotificationWire(method: method, params: params)
        try await transport.send(wire)
    }

    func testStreamsCreatedAfterShutdownFinishImmediately() async throws {
        let (clientSide, _) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()
        await client.shutdown()

        let events = await client.events
        let states = await client.stateChanges
        let sub = await client.attachSubscription("ahp-session:/s1")

        for await _ in events {}
        for await _ in states {}
        for await _ in sub {}

        let count = await client._listenerCount(forUri: "ahp-session:/s1")
        XCTAssertEqual(count, 0)
    }

    func testConnectThrowsAfterTransportDropOnSingleShotClient() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        let states = await client.stateChanges

        try await client.connect()
        try await serverSide.close()

        // Wait for the receive loop to observe the close and transition to .disconnected.
        for await state in states {
            if state == .disconnected { break }
        }

        do {
            try await client.connect()
            XCTFail("expected single-shot AHPClient.connect() to throw after disconnect")
        } catch let error as AHPClientError {
            guard case .shutdown = error else {
                XCTFail("expected AHPClientError.shutdown, got \(error)")
                return
            }
        }

        await client.shutdown()
    }

    func testBooleanAndFloatJsonRpcIdsDoNotMatchIntegerRequest() async throws {
        let (clientSide, serverSide) = InMemoryTransport.pair()
        let client = AHPClient(transport: clientSide)
        try await client.connect()

        // Launch a ping request (which gets id = 1).
        let pingTask = Task {
            try await client.ping()
        }

        // Wait until the server receives the ping request so we know id = 1 is pending.
        let reqMsg = try await serverSide.recv()
        XCTAssertNotNil(reqMsg)

        // Send a malformed response with boolean id: true (which bridges to NSNumber(1) on Apple)
        // and a float id: 1.5; neither may resolve or reject request id = 1.
        try await serverSide.send(.text("{\"jsonrpc\":\"2.0\",\"id\":true,\"error\":{\"code\":-32000,\"message\":\"bool id\"}}"))
        try await serverSide.send(.text("{\"jsonrpc\":\"2.0\",\"id\":1.5,\"error\":{\"code\":-32000,\"message\":\"float id\"}}"))

        // Now send the real success response for integer id = 1.
        try await serverSide.send(.text("{\"jsonrpc\":\"2.0\",\"id\":1,\"result\":null}"))

        try await pingTask.value
        await client.shutdown()
    }

    func testConcurrentShutdownWaitsForTransportCloseAndTeardown() async throws {
        let transport = SlowCloseTransport()
        let client = AHPClient(transport: transport)
        let states = await client.stateChanges
        try await client.connect()

        let first = Task { await client.shutdown() }
        await transport.waitUntilClosing()

        let secondFinished = LockedFlag()
        let second = Task {
            await client.shutdown()
            secondFinished.set()
        }

        // Yield briefly to confirm the second shutdown() does not return early
        // while transport.close() is still in progress.
        try await Task.sleep(for: .milliseconds(20))
        XCTAssertFalse(secondFinished.get())

        transport.finishClose()
        await first.value
        await second.value

        XCTAssertTrue(secondFinished.get())
        let state = await client.connectionState
        XCTAssertEqual(state, .disconnected)
        for await _ in states {}
    }
}

private enum TestError: Error {
    case unexpectedClose
    case unexpectedMessage(String)
}

private actor PingCountingTransport: AHPKeepAliveTransport {
    private let failPing: Bool
    private var closed = false
    private var pings = 0
    private var closes = 0
    private var recvContinuation: CheckedContinuation<TransportMessage?, Error>?

    init(failPing: Bool = false) {
        self.failPing = failPing
    }

    func send(_ message: TransportMessage) async throws {
        if closed { throw TransportError.closed }
    }

    func recv() async throws -> TransportMessage? {
        if closed { return nil }
        return try await withCheckedThrowingContinuation { continuation in
            recvContinuation = continuation
        }
    }

    func close() async throws {
        guard !closed else { return }
        closed = true
        closes += 1
        recvContinuation?.resume(returning: nil)
        recvContinuation = nil
    }

    func sendPing(timeout: Duration) async throws {
        if closed { throw TransportError.closed }
        pings += 1
        if failPing {
            throw TransportError.io("ping failed")
        }
    }

    func pingCount() -> Int { pings }
    func closeCount() -> Int { closes }
}


private final class LockedFlag: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false

    func set() {
        lock.lock(); defer { lock.unlock() }
        value = true
    }

    func get() -> Bool {
        lock.lock(); defer { lock.unlock() }
        return value
    }
}

private actor SlowCloseTransport: AHPTransport {
    private var closeStarted = false
    private var closeStartWaiter: CheckedContinuation<Void, Never>?
    private var closeGate: CheckedContinuation<Void, Never>?
    private var recvWaiter: CheckedContinuation<TransportMessage?, Error>?
    private var closed = false

    func send(_ message: TransportMessage) async throws {}

    func recv() async throws -> TransportMessage? {
        if closed { return nil }
        return try await withCheckedThrowingContinuation { cont in
            recvWaiter = cont
        }
    }

    func close() async throws {
        closeStarted = true
        closeStartWaiter?.resume()
        closeStartWaiter = nil
        await withCheckedContinuation { cont in
            closeGate = cont
        }
        closed = true
        recvWaiter?.resume(returning: nil)
        recvWaiter = nil
    }

    func waitUntilClosing() async {
        if closeStarted { return }
        await withCheckedContinuation { cont in
            closeStartWaiter = cont
        }
    }

    nonisolated func finishClose() {
        Task { await self.resumeCloseGate() }
    }

    private func resumeCloseGate() {
        closeGate?.resume()
        closeGate = nil
    }
}
