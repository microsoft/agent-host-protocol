import Foundation
import XCTest
@testable import AgentHostProtocol

final class UnknownMembersCodingTests: XCTestCase {
    func testGeneratedModelSelectionPreservesUnknownMembersAndProtectsKnownKeys() throws {
        let json = """
        {
          "id": "gpt-5",
          "config": { "temperature": 0.2 },
          "futureFlag": true,
          "nested": { "tier": "pro", "limits": [1, 2] }
        }
        """

        var decoded = try JSONDecoder().decode(ModelSelection.self, from: Data(json.utf8))
        XCTAssertEqual(decoded.id, "gpt-5")
        XCTAssertEqual(decoded.config?["temperature"], AnyCodable(0.2))
        XCTAssertEqual(Set(decoded.extra.keys), ["futureFlag", "nested"])
        XCTAssertEqual(decoded.extra["futureFlag"], AnyCodable(true))

        // Re-encoding preserves unknown members alongside known fields.
        let encoded = try JSONEncoder().encode(decoded)
        let obj = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        XCTAssertEqual(obj["id"] as? String, "gpt-5")
        XCTAssertEqual(obj["futureFlag"] as? Bool, true)
        let nested = try XCTUnwrap(obj["nested"] as? [String: Any])
        XCTAssertEqual(nested["tier"] as? String, "pro")

        // A colliding known key placed in `extra` must not overwrite the typed property.
        decoded.extra["id"] = AnyCodable("hijacked-id")
        let guardedEncoded = try JSONEncoder().encode(decoded)
        let guardedObj = try XCTUnwrap(JSONSerialization.jsonObject(with: guardedEncoded) as? [String: Any])
        XCTAssertEqual(guardedObj["id"] as? String, "gpt-5")
        XCTAssertEqual(guardedObj["futureFlag"] as? Bool, true)
    }

    func testGeneratedProtectedResourceMetadataPreservesUnknownMembersWithMappedCodingKeys() throws {
        let json = """
        {
          "resource": "https://api.example.com",
          "resource_name": "Example API",
          "scopes_supported": ["read", "write"],
          "vendor_extension": "v2",
          "vendor_count": 3
        }
        """

        var decoded = try JSONDecoder().decode(ProtectedResourceMetadata.self, from: Data(json.utf8))
        XCTAssertEqual(decoded.resource, "https://api.example.com")
        XCTAssertEqual(decoded.resourceName, "Example API")
        XCTAssertEqual(decoded.scopesSupported, ["read", "write"])
        // Mapped wire keys (`resource_name`, `scopes_supported`) must be recognized as known,
        // leaving only genuine unknown keys in `extra`.
        XCTAssertEqual(Set(decoded.extra.keys), ["vendor_extension", "vendor_count"])
        XCTAssertEqual(decoded.extra["vendor_extension"], AnyCodable("v2"))
        XCTAssertEqual(decoded.extra["vendor_count"], AnyCodable(3))

        // Colliding on a snake_case wire key must not overwrite the typed property.
        decoded.extra["resource_name"] = AnyCodable("Overwritten Name")
        let encoded = try JSONEncoder().encode(decoded)
        let obj = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        XCTAssertEqual(obj["resource"] as? String, "https://api.example.com")
        XCTAssertEqual(obj["resource_name"] as? String, "Example API")
        XCTAssertEqual(obj["vendor_extension"] as? String, "v2")
        XCTAssertEqual(obj["vendor_count"] as? Int, 3)
    }
}
