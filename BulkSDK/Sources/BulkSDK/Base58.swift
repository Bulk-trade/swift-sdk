import Foundation

/// Minimal pure-Swift Base58 encoder/decoder (Bitcoin alphabet).
public enum Base58 {
    private static let alphabet = Array("123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz")
    private static let baseCount = UInt(alphabet.count)

    private static let decodeMap: [Character: UInt] = {
        var map = [Character: UInt]()
        for (i, c) in alphabet.enumerated() { map[c] = UInt(i) }
        return map
    }()

    public static func encode(_ bytes: Data) -> String {
        encode(Array(bytes))
    }

    public static func encode(_ bytes: [UInt8]) -> String {
        guard !bytes.isEmpty else { return "" }

        var digits: [UInt] = [0]
        for byte in bytes {
            var carry = UInt(byte)
            for j in 0..<digits.count {
                carry += digits[j] << 8
                digits[j] = carry % baseCount
                carry /= baseCount
            }
            while carry > 0 {
                digits.append(carry % baseCount)
                carry /= baseCount
            }
        }

        var result = bytes.prefix(while: { $0 == 0 }).map { _ in alphabet[0] }
        for digit in digits.reversed() {
            result.append(alphabet[Int(digit)])
        }
        return String(result)
    }

    public static func decode(_ string: String) -> Data? {
        decodeBytes(string).map { Data($0) }
    }

    public static func decodeBytes(_ string: String) -> [UInt8]? {
        guard !string.isEmpty else { return [] }

        var bytes: [UInt] = [0]
        for char in string {
            guard let value = decodeMap[char] else { return nil }
            var carry = value
            for j in 0..<bytes.count {
                carry += bytes[j] * baseCount
                bytes[j] = carry & 0xFF
                carry >>= 8
            }
            while carry > 0 {
                bytes.append(carry & 0xFF)
                carry >>= 8
            }
        }

        let leadingZeros = string.prefix(while: { $0 == alphabet[0] }).count
        let prefix = [UInt](repeating: 0, count: leadingZeros)
        return (prefix + bytes.reversed()).map { UInt8($0) }
    }
}
