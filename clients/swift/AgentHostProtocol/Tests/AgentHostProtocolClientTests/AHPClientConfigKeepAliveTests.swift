import XCTest
@testable import AgentHostProtocolClient

final class AHPClientConfigKeepAliveTests: XCTestCase {

    func testKeepAliveEnabledNormalizesNonPositiveDurationsToDisabled() {
        XCTAssertEqual(
            AHPKeepAlivePolicy.enabled(interval: .zero, timeout: .seconds(5)),
            .disabled
        )
        XCTAssertEqual(
            AHPKeepAlivePolicy.enabled(interval: .seconds(-1), timeout: .seconds(5)),
            .disabled
        )
        XCTAssertEqual(
            AHPKeepAlivePolicy.enabled(interval: .seconds(30), timeout: .zero),
            .disabled
        )
        XCTAssertEqual(
            AHPKeepAlivePolicy.enabled(interval: .seconds(30), timeout: .milliseconds(-10)),
            .disabled
        )
    }

    func testKeepAliveEnabledPreservesPositiveDurations() {
        XCTAssertEqual(
            AHPKeepAlivePolicy.enabled(interval: .milliseconds(50), timeout: .milliseconds(10)),
            .ping(interval: .milliseconds(50), timeout: .milliseconds(10))
        )
    }

    func testClientConfigInitNormalizesNonPositivePingPolicyToDisabled() {
        let zeroInterval = AHPClientConfig(keepAlive: .ping(interval: .zero, timeout: .seconds(5)))
        XCTAssertEqual(zeroInterval.keepAlive, .disabled)

        let negativeInterval = AHPClientConfig(
            keepAlive: .ping(interval: .seconds(-5), timeout: .seconds(5))
        )
        XCTAssertEqual(negativeInterval.keepAlive, .disabled)

        let zeroTimeout = AHPClientConfig(keepAlive: .ping(interval: .seconds(10), timeout: .zero))
        XCTAssertEqual(zeroTimeout.keepAlive, .disabled)

        let negativeTimeout = AHPClientConfig(
            keepAlive: .ping(interval: .seconds(10), timeout: .seconds(-1))
        )
        XCTAssertEqual(negativeTimeout.keepAlive, .disabled)
    }

    func testClientConfigInitPreservesValidPingPolicy() {
        let valid = AHPClientConfig(
            keepAlive: .ping(interval: .seconds(15), timeout: .seconds(3))
        )
        XCTAssertEqual(valid.keepAlive, .ping(interval: .seconds(15), timeout: .seconds(3)))
    }
}
