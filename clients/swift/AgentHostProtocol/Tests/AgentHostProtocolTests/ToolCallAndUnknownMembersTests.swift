// ToolCallAndUnknownMembersTests — unit tests for `ToolCallStateExtensions.swift`
// (`ToolCallState.toolCallId`, `ToolCallState.baseFields`, `ResponsePart.partId`)
// and `UnknownMembersCoding.swift` (`decodeUnknownMembers`, `encodeUnknownMembers`).

import Foundation
import XCTest
@testable import AgentHostProtocol

final class ToolCallAndUnknownMembersTests: XCTestCase {

    private func decode<T: Decodable>(_ type: T.Type, json: String) throws -> T {
        try JSONDecoder().decode(type, from: Data(json.utf8))
    }

    func testToolCallStateIdAndBaseFieldsAcrossAllVariants() {
        let sampleInput = ToolInput.inline(#"{"command":"ls"}"#)
        let msg = StringOrMarkdown.string("Run ls")
        let doneMsg = StringOrMarkdown.string("Ran ls")
        let authReq = McpAuthRequirement(
            reason: .required,
            resource: ProtectedResourceMetadata(resource: "https://api.example.com")
        )

        let streaming = ToolCallState.streaming(
            ToolCallStreamingState(
                toolCallId: "tc-stream",
                toolName: "read_file",
                displayName: "Read File",
                intention: "Inspect config",
                status: .streaming
            )
        )
        XCTAssertEqual(streaming.toolCallId, "tc-stream")
        XCTAssertEqual(streaming.baseFields.toolCallId, "tc-stream")
        XCTAssertEqual(streaming.baseFields.toolName, "read_file")
        XCTAssertEqual(streaming.baseFields.displayName, "Read File")
        XCTAssertEqual(streaming.baseFields.intention, "Inspect config")
        XCTAssertNil(streaming.baseFields.toolInput)

        let variantsWithInput: [(ToolCallState, String)] = [
            (
                .pendingConfirmation(
                    ToolCallPendingConfirmationState(
                        toolCallId: "tc-confirm",
                        toolName: "run_shell",
                        displayName: "Run Shell",
                        invocationMessage: msg,
                        toolInput: sampleInput,
                        status: .pendingConfirmation
                    )
                ),
                "tc-confirm"
            ),
            (
                .running(
                    ToolCallRunningState(
                        toolCallId: "tc-running",
                        toolName: "run_shell",
                        displayName: "Run Shell",
                        invocationMessage: msg,
                        toolInput: sampleInput,
                        confirmed: .notNeeded,
                        status: .running
                    )
                ),
                "tc-running"
            ),
            (
                .authRequired(
                    ToolCallAuthRequiredState(
                        toolCallId: "tc-auth",
                        toolName: "fetch_pr",
                        displayName: "Fetch PR",
                        invocationMessage: msg,
                        toolInput: sampleInput,
                        confirmed: .notNeeded,
                        status: .authRequired,
                        auth: authReq
                    )
                ),
                "tc-auth"
            ),
            (
                .pendingResultConfirmation(
                    ToolCallPendingResultConfirmationState(
                        toolCallId: "tc-result-confirm",
                        toolName: "edit_file",
                        displayName: "Edit File",
                        invocationMessage: msg,
                        toolInput: sampleInput,
                        success: true,
                        pastTenseMessage: doneMsg,
                        confirmed: .notNeeded,
                        status: .pendingResultConfirmation
                    )
                ),
                "tc-result-confirm"
            ),
            (
                .completed(
                    ToolCallCompletedState(
                        toolCallId: "tc-done",
                        toolName: "read_file",
                        displayName: "Read File",
                        invocationMessage: msg,
                        toolInput: sampleInput,
                        success: true,
                        pastTenseMessage: doneMsg,
                        confirmed: .notNeeded,
                        status: .completed
                    )
                ),
                "tc-done"
            ),
            (
                .cancelled(
                    ToolCallCancelledState(
                        toolCallId: "tc-cancel",
                        toolName: "read_file",
                        displayName: "Read File",
                        invocationMessage: msg,
                        toolInput: sampleInput,
                        status: .cancelled,
                        reason: .denied
                    )
                ),
                "tc-cancel"
            ),
        ]

        for (state, expectedId) in variantsWithInput {
            XCTAssertEqual(state.toolCallId, expectedId)
            let fields = state.baseFields
            XCTAssertEqual(fields.toolCallId, expectedId)
            XCTAssertEqual(fields.toolInput, sampleInput)
        }

        let unknown = ToolCallState.unknown(AnyCodable(["status": AnyCodable("future")]))
        XCTAssertEqual(unknown.toolCallId, "")
    }

    func testResponsePartIdAcrossAllVariants() {
        let markdown = ResponsePart.markdown(
            MarkdownResponsePart(kind: .markdown, id: "md-1", content: "hi")
        )
        XCTAssertEqual(markdown.partId, "md-1")

        let reasoning = ResponsePart.reasoning(
            ReasoningResponsePart(kind: .reasoning, id: "rs-1", content: "thinking")
        )
        XCTAssertEqual(reasoning.partId, "rs-1")

        let toolCall = ResponsePart.toolCall(
            ToolCallResponsePart(
                kind: .toolCall,
                toolCall: .streaming(
                    ToolCallStreamingState(
                        toolCallId: "tc-42",
                        toolName: "search",
                        displayName: "Search",
                        status: .streaming
                    )
                )
            )
        )
        XCTAssertEqual(toolCall.partId, "tc-42")

        let contentRef = ResponsePart.contentRef(
            ResourceResponsePart(uri: "ahp-session:/1/file.txt", kind: .contentRef)
        )
        XCTAssertNil(contentRef.partId)

        let systemNotification = ResponsePart.systemNotification(
            SystemNotificationResponsePart(kind: .systemNotification, content: .string("notice"))
        )
        XCTAssertNil(systemNotification.partId)

        let inputRequest = ResponsePart.inputRequest(
            InputRequestResponsePart(kind: .inputRequest, request: ChatInputRequest(id: "req-1"))
        )
        XCTAssertNil(inputRequest.partId)

        let errorPart = ResponsePart.error(
            ErrorResponsePart(
                kind: .error,
                error: ErrorInfo(errorType: "internal", message: "oops")
            )
        )
        XCTAssertNil(errorPart.partId)

        let unknownPart = ResponsePart.unknown(AnyCodable(["kind": AnyCodable("future")]))
        XCTAssertNil(unknownPart.partId)
    }

    func testUnknownMembersCodingPreservesExtrasAndDoesNotOverwriteKnownKeys() throws {
        struct SampleRecord: Codable, Equatable {
            var known: String
            var unknownMembers: [String: AnyCodable]

            enum CodingKeys: String, CodingKey {
                case known
            }

            private static let knownKeys: Set<String> = ["known"]

            init(known: String, unknownMembers: [String: AnyCodable] = [:]) {
                self.known = known
                self.unknownMembers = unknownMembers
            }

            init(from decoder: Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                self.known = try container.decode(String.self, forKey: .known)
                self.unknownMembers = try decodeUnknownMembers(from: decoder, known: Self.knownKeys)
            }

            func encode(to encoder: Encoder) throws {
                var container = encoder.container(keyedBy: CodingKeys.self)
                try container.encode(known, forKey: .known)
                try encodeUnknownMembers(unknownMembers, to: encoder, known: Self.knownKeys)
            }
        }

        let decoded = try decode(SampleRecord.self, json: """
            { "known": "primary", "futureFlag": true, "futureCount": 7 }
            """)
        XCTAssertEqual(decoded.known, "primary")
        XCTAssertEqual(decoded.unknownMembers["futureFlag"], AnyCodable(true))
        XCTAssertEqual(decoded.unknownMembers["futureCount"], AnyCodable(7))
        XCTAssertNil(decoded.unknownMembers["known"])

        let withCollision = SampleRecord(
            known: "authoritative",
            unknownMembers: [
                "known": AnyCodable("stale"),
                "extra": AnyCodable("kept"),
            ]
        )
        let encoded = try JSONEncoder().encode(withCollision)
        let obj = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        XCTAssertEqual(obj["known"] as? String, "authoritative")
        XCTAssertEqual(obj["extra"] as? String, "kept")
    }
}
