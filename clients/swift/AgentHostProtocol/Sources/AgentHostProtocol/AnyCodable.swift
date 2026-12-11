// AnyCodable — type-erased Codable wrapper for unknown/Record<string, unknown> values.

import Foundation

/// A type-erased `Codable` value for handling `unknown` and `Record<string, unknown>` types.
///
/// Marked `@unchecked Sendable`: `value` is a `let`, so it cannot be mutated
/// after initialization, and the decoding path only ever stores immutable,
/// `Sendable`-safe types (Bool, Int, Double, String, NSNull, and recursive
/// `[Any]`/`[String: Any]` of those). The public `init(_:)` accepts arbitrary
/// `Any`, so Sendability is unchecked and relies on callers passing
/// `Sendable`-safe values.
public struct AnyCodable: Codable, @unchecked Sendable, Equatable {
    public let value: Any

    public init(_ value: Any) {
        self.value = (value as? AnyCodable)?.value ?? value
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self.value = NSNull()
        } else if let bool = try? container.decode(Bool.self) {
            self.value = bool
        } else if let int = try? container.decode(Int.self) {
            self.value = int
        } else if let uint = try? container.decode(UInt64.self) {
            self.value = uint
        } else if let double = try? container.decode(Double.self) {
            self.value = double
        } else if let string = try? container.decode(String.self) {
            self.value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            self.value = array.map { $0.value }
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            self.value = dict.mapValues { $0.value }
        } else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "AnyCodable cannot decode value"
            )
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch value {
        case is NSNull:
            try container.encodeNil()
        // Native Swift types are matched first with an exact metatype guard so
        // these arms stay reachable even though Swift also bridges them to NSNumber.
        case let bool as Bool where type(of: value) == Bool.self:
            try container.encode(bool)
        case let int as Int where type(of: value) == Int.self:
            try container.encode(int)
        case let uint as UInt64 where type(of: value) == UInt64.self:
            try container.encode(uint)
        case let double as Double where type(of: value) == Double.self:
            try container.encode(double)
        case let n as NSNumber:
            // Reached only for NSNumber objects not already matched above (e.g.
            // values produced by JSONSerialization.jsonObject). Use CFTypeID to
            // distinguish booleans, then objCType for float/integral and signed/unsigned.
            if CFGetTypeID(n) == CFBooleanGetTypeID() {
                try container.encode(n.boolValue)
            } else {
                // objCType distinguishes float/double from integral, and signed
                // from unsigned. A JSON integer above Int64.max is boxed as an
                // unsigned NSNumber; int64Value would corrupt it (it does not
                // round-trip), so those encode via uint64Value.
                let objCType = String(cString: n.objCType)
                switch objCType {
                case "f", "d":
                    try container.encode(n.doubleValue)
                case "C", "I", "S", "L", "Q":
                    try container.encode(n.uint64Value)
                default:
                    try container.encode(n.int64Value)
                }
            }
        case let string as String:
            try container.encode(string)
        case let array as [Any]:
            try container.encode(array.map { AnyCodable($0) })
        case let dict as [String: Any]:
            try container.encode(dict.mapValues { AnyCodable($0) })
        default:
            throw EncodingError.invalidValue(
                value,
                EncodingError.Context(codingPath: encoder.codingPath,
                    debugDescription: "AnyCodable cannot encode value of type \(type(of: value))")
            )
        }
    }

    private static func booleanValue(_ value: Any) -> Bool? {
        if type(of: value) == Bool.self { return value as? Bool }
        guard let number = value as? NSNumber,
              CFGetTypeID(number) == CFBooleanGetTypeID() else { return nil }
        return number.boolValue
    }

    private enum NumericValue: Equatable {
        case signed(Int64)
        case unsigned(UInt64)
        case float(Double)

        static func == (lhs: NumericValue, rhs: NumericValue) -> Bool {
            switch (lhs, rhs) {
            case let (.signed(a), .signed(b)):
                return a == b
            case let (.unsigned(a), .unsigned(b)):
                return a == b
            case let (.signed(a), .unsigned(b)):
                return a >= 0 && UInt64(a) == b
            case let (.unsigned(a), .signed(b)):
                return b >= 0 && a == UInt64(b)
            case let (.float(a), .float(b)):
                return a == b
            case let (.float(a), .signed(b)):
                return floatEqualsSigned(a, b)
            case let (.signed(a), .float(b)):
                return floatEqualsSigned(b, a)
            case let (.float(a), .unsigned(b)):
                return floatEqualsUnsigned(a, b)
            case let (.unsigned(a), .float(b)):
                return floatEqualsUnsigned(b, a)
            }
        }

        private static func floatEqualsSigned(_ d: Double, _ i: Int64) -> Bool {
            guard d.isFinite, d.rounded(.towardZero) == d else { return false }
            // Int64.min == -2^63 is exact in IEEE 754 Double; 2^63 is the
            // smallest positive Double outside Int64 range.
            guard d >= -0x1p63, d < 0x1p63 else { return false }
            return Int64(d) == i
        }

        private static func floatEqualsUnsigned(_ d: Double, _ u: UInt64) -> Bool {
            guard d.isFinite, d.rounded(.towardZero) == d else { return false }
            // 2^64 is the smallest Double outside UInt64 range.
            guard d >= 0, d < 0x1p64 else { return false }
            return UInt64(d) == u
        }
    }

    private static func numericValue(_ value: Any) -> NumericValue? {
        switch value {
        case let v as Int where type(of: value) == Int.self:
            return .signed(Int64(v))
        case let v as Int64 where type(of: value) == Int64.self:
            return .signed(v)
        case let v as Int32 where type(of: value) == Int32.self:
            return .signed(Int64(v))
        case let v as Int16 where type(of: value) == Int16.self:
            return .signed(Int64(v))
        case let v as Int8 where type(of: value) == Int8.self:
            return .signed(Int64(v))
        case let v as UInt where type(of: value) == UInt.self:
            return .unsigned(UInt64(v))
        case let v as UInt64 where type(of: value) == UInt64.self:
            return .unsigned(v)
        case let v as UInt32 where type(of: value) == UInt32.self:
            return .unsigned(UInt64(v))
        case let v as UInt16 where type(of: value) == UInt16.self:
            return .unsigned(UInt64(v))
        case let v as UInt8 where type(of: value) == UInt8.self:
            return .unsigned(UInt64(v))
        case let v as Double where type(of: value) == Double.self:
            return .float(v)
        case let v as Float where type(of: value) == Float.self:
            return .float(Double(v))
        case let n as NSNumber:
            guard CFGetTypeID(n) != CFBooleanGetTypeID() else { return nil }
            let objCType = String(cString: n.objCType)
            switch objCType {
            case "f", "d":
                return .float(n.doubleValue)
            case "C", "I", "S", "L", "Q":
                return .unsigned(n.uint64Value)
            default:
                return .signed(n.int64Value)
            }
        default:
            return nil
        }
    }

    public static func == (lhs: AnyCodable, rhs: AnyCodable) -> Bool {
        let lhsBool = booleanValue(lhs.value)
        let rhsBool = booleanValue(rhs.value)
        if lhsBool != nil || rhsBool != nil {
            return lhsBool == rhsBool
        }
        let lhsNum = numericValue(lhs.value)
        let rhsNum = numericValue(rhs.value)
        if lhsNum != nil || rhsNum != nil {
            return lhsNum == rhsNum
        }
        switch (lhs.value, rhs.value) {
        case is (NSNull, NSNull):
            return true
        case let (lhs as String, rhs as String):
            return lhs == rhs
        case let (lhs as [Any], rhs as [Any]):
            guard lhs.count == rhs.count else { return false }
            return zip(lhs, rhs).allSatisfy {
                ($0 as? AnyCodable ?? AnyCodable($0)) == ($1 as? AnyCodable ?? AnyCodable($1))
            }
        case let (lhs as [String: Any], rhs as [String: Any]):
            guard lhs.count == rhs.count else { return false }
            return lhs.allSatisfy { key, val in
                guard let other = rhs[key] else { return false }
                return (val as? AnyCodable ?? AnyCodable(val)) == (other as? AnyCodable ?? AnyCodable(other))
            }
        default:
            return false
        }
    }
}
