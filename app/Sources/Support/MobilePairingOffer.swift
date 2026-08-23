import CryptoKit
import Foundation

struct MobilePairingOffer: Equatable, Sendable {
    static let minimumProtocolVersion: UInt16 = 1
    static let protocolVersion: UInt16 = 2
    static let memoryReadScope = "memory_read"

    let pairingID: UUID
    let endpoint: URL
    let hostFingerprint: Data
    let nonce: Data
    let expiresAt: Date
    let requestedScope: String
    let offerDigest: Data

    static func parse(
        _ rawURL: String,
        now: Date = Date()
    ) throws -> MobilePairingOffer {
        let fields = try PairingURLFields.parse(rawURL)
        let versions = try PairingVersions.parse(fields)
        let pairingID = try parsePairingID(fields.required("pairingId"))
        let endpoint = try parseEndpoint(fields.required("endpoint"))
        let fingerprint = try decodeCanonicalBase64URL32(
            fields.required("fingerprint")
        )
        let nonce = try decodeCanonicalBase64URL32(fields.required("nonce"))
        let expiry = try parseExpiry(fields.required("expires"), now: now)
        let scope = fields.required("scope")
        guard scope == memoryReadScope else {
            throw MobilePairingOfferError.unsupportedScope
        }
        let suppliedDigest = try decodeCanonicalBase64URL32(
            fields.required("offerDigest")
        )
        let expectedDigest = canonicalOfferDigest(
            versions: versions,
            hostFingerprint: fingerprint,
            pairingID: pairingID,
            nonce: nonce,
            expiryUnixSeconds: Int64(expiry.timeIntervalSince1970),
            scope: scope
        )
        guard suppliedDigest == expectedDigest else {
            throw MobilePairingOfferError.digestMismatch
        }

        return MobilePairingOffer(
            pairingID: pairingID,
            endpoint: endpoint,
            hostFingerprint: fingerprint,
            nonce: nonce,
            expiresAt: expiry,
            requestedScope: scope,
            offerDigest: suppliedDigest
        )
    }

    private static func parsePairingID(_ value: String) throws -> UUID {
        guard let pairingID = UUID(uuidString: value),
              pairingID.uuidString.lowercased() == value
        else {
            throw MobilePairingOfferError.invalidPairingID
        }
        return pairingID
    }

    private static func parseEndpoint(_ value: String) throws -> URL {
        guard let components = URLComponents(string: value),
              components.scheme == "https",
              components.host != nil,
              components.user == nil,
              components.password == nil,
              components.query == nil,
              components.fragment == nil,
              components.path.isEmpty,
              let endpoint = components.url
        else {
            throw MobilePairingOfferError.invalidEndpoint
        }
        return endpoint
    }

    private static func parseExpiry(
        _ value: String,
        now: Date
    ) throws -> Date {
        guard let seconds = Int64(value), String(seconds) == value else {
            throw MobilePairingOfferError.invalidExpiry
        }
        let expiry = Date(timeIntervalSince1970: TimeInterval(seconds))
        guard expiry > now else {
            throw MobilePairingOfferError.expired
        }
        return expiry
    }

    private static func decodeCanonicalBase64URL32(
        _ value: String
    ) throws -> Data {
        guard value.count == 43,
              value.allSatisfy({
                  $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_")
              })
        else {
            throw MobilePairingOfferError.invalidEncoding
        }
        var base64 = value.replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        base64.append("=")
        guard let decoded = Data(base64Encoded: base64),
              decoded.count == 32,
              canonicalBase64URL(decoded) == value
        else {
            throw MobilePairingOfferError.invalidEncoding
        }
        return decoded
    }

    private static func canonicalBase64URL(_ value: Data) -> String {
        value.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private static func canonicalOfferDigest(
        versions: PairingVersions,
        hostFingerprint: Data,
        pairingID: UUID,
        nonce: Data,
        expiryUnixSeconds: Int64,
        scope: String
    ) -> Data {
        var encoded = Data()
        encoded.appendLengthPrefixed(Data("COVEN-PAIR-OFFER/2".utf8))
        encoded.appendLengthPrefixed(Data.bigEndian(versions.minimum))
        encoded.appendLengthPrefixed(Data.bigEndian(versions.maximum))
        encoded.appendLengthPrefixed(hostFingerprint)
        encoded.appendLengthPrefixed(pairingID.canonicalBytes)
        encoded.appendLengthPrefixed(nonce)
        encoded.appendLengthPrefixed(Data.bigEndian(expiryUnixSeconds))
        encoded.appendLengthPrefixed(Data(scope.utf8))
        return Data(SHA256.hash(data: encoded))
    }
}

enum MobilePairingOfferError: Error, Equatable {
    case invalidURL
    case unknownField
    case duplicateField
    case missingField
    case unsupportedProtocol
    case invalidPairingID
    case invalidEndpoint
    case invalidEncoding
    case invalidExpiry
    case expired
    case unsupportedScope
    case digestMismatch
}

private struct PairingVersions {
    let selected: UInt16
    let minimum: UInt16
    let maximum: UInt16

    static func parse(_ fields: PairingURLFields) throws -> PairingVersions {
        let selected = try canonicalUInt16(fields.required("version"))
        let minimum = try canonicalUInt16(fields.required("minimumVersion"))
        let maximum = try canonicalUInt16(fields.required("maximumVersion"))
        guard selected == MobilePairingOffer.protocolVersion,
              minimum == MobilePairingOffer.minimumProtocolVersion,
              maximum == MobilePairingOffer.protocolVersion,
              minimum <= selected,
              selected <= maximum
        else {
            throw MobilePairingOfferError.unsupportedProtocol
        }
        return PairingVersions(
            selected: selected,
            minimum: minimum,
            maximum: maximum
        )
    }

    private static func canonicalUInt16(_ value: String) throws -> UInt16 {
        guard let parsed = UInt16(value), String(parsed) == value else {
            throw MobilePairingOfferError.unsupportedProtocol
        }
        return parsed
    }
}

private struct PairingURLFields {
    private static let expectedNames: Set<String> = [
        "version",
        "minimumVersion",
        "maximumVersion",
        "pairingId",
        "endpoint",
        "fingerprint",
        "nonce",
        "expires",
        "scope",
        "offerDigest"
    ]

    private let values: [String: String]

    static func parse(_ rawURL: String) throws -> PairingURLFields {
        guard let components = URLComponents(string: rawURL),
              components.scheme == "coven-memory",
              components.host == "pair",
              components.user == nil,
              components.password == nil,
              components.port == nil,
              components.path.isEmpty,
              components.fragment == nil,
              let queryItems = components.queryItems
        else {
            throw MobilePairingOfferError.invalidURL
        }

        var values: [String: String] = [:]
        for item in queryItems {
            guard expectedNames.contains(item.name) else {
                throw MobilePairingOfferError.unknownField
            }
            guard let value = item.value, !value.isEmpty else {
                throw MobilePairingOfferError.missingField
            }
            guard values.updateValue(value, forKey: item.name) == nil else {
                throw MobilePairingOfferError.duplicateField
            }
        }
        guard values.count == expectedNames.count else {
            throw MobilePairingOfferError.missingField
        }
        return PairingURLFields(values: values)
    }

    func required(_ name: String) throws -> String {
        guard let value = values[name] else {
            throw MobilePairingOfferError.missingField
        }
        return value
    }
}

private extension Data {
    mutating func appendLengthPrefixed(_ field: Data) {
        append(Data.bigEndian(UInt32(field.count)))
        append(field)
    }

    static func bigEndian(_ value: UInt16) -> Data {
        var encoded = value.bigEndian
        return withUnsafeBytes(of: &encoded) { Data($0) }
    }

    static func bigEndian(_ value: UInt32) -> Data {
        var encoded = value.bigEndian
        return withUnsafeBytes(of: &encoded) { Data($0) }
    }

    static func bigEndian(_ value: Int64) -> Data {
        var encoded = value.bigEndian
        return withUnsafeBytes(of: &encoded) { Data($0) }
    }
}

private extension UUID {
    var canonicalBytes: Data {
        let hex = uuidString.lowercased().replacingOccurrences(of: "-", with: "")
        var bytes = Data()
        bytes.reserveCapacity(16)
        var index = hex.startIndex
        while index < hex.endIndex {
            let next = hex.index(index, offsetBy: 2)
            guard let byte = UInt8(hex[index..<next], radix: 16) else {
                return Data()
            }
            bytes.append(byte)
            index = next
        }
        return bytes
    }
}
