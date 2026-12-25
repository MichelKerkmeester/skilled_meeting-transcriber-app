// ───────────────────────────────────────────────────────────────
// MODULE: Folder Order Config File
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

public struct FolderOrderConfigSnapshot: Equatable, Sendable {
    public enum State: String, Equatable, Sendable {
        case stored
        case absentKey
        case undecodable
    }

    public let url: URL
    public let bytes: Data
    public let order: [Int64]
    public let state: State

    public init(url: URL, bytes: Data, order: [Int64], state: State) {
        self.url = url
        self.bytes = bytes
        self.order = order
        self.state = state
    }
}

public struct FolderOrderConfigWrite: Equatable, Sendable {
    public let configURL: URL
    public let backupURL: URL
    public let before: [Int64]
    public let after: [Int64]
    public let readBack: [Int64]?

    public var verified: Bool { readBack == after }

    public init(configURL: URL, backupURL: URL, before: [Int64], after: [Int64], readBack: [Int64]?) {
        self.configURL = configURL
        self.backupURL = backupURL
        self.before = before
        self.after = after
        self.readBack = readBack
    }
}

/// Reads and writes only `folder_order`. The shared JSON writer keeps every other key's bytes.
public enum FolderOrderConfigFile {
    public static let key = "folder_order"
    private static let byteOrderMark: [UInt8] = [0xEF, 0xBB, 0xBF]

    private struct KeyShape: Decodable {
        let folderOrder: [Int64]

        enum CodingKeys: String, CodingKey {
            case folderOrder = "folder_order"
        }
    }

    public static func configURL(supportDirectory: URL) -> URL {
        DictionaryConfigFile.configURL(supportDirectory: supportDirectory)
    }

    public static func read(_ linkOrFile: URL) throws -> FolderOrderConfigSnapshot {
        let snapshot = try DictionaryConfigFile.readBytes(linkOrFile)
        guard let object = (try? JSONSerialization.jsonObject(with: snapshot.bytes)) as? [String: Any] else {
            throw DictionaryConfigFileError.notJSONObject(path: snapshot.url.path)
        }
        guard object[key] != nil else {
            return FolderOrderConfigSnapshot(url: snapshot.url, bytes: snapshot.bytes, order: [], state: .absentKey)
        }
        guard let order = storedOrder(in: snapshot.bytes) else {
            return FolderOrderConfigSnapshot(url: snapshot.url, bytes: snapshot.bytes, order: [], state: .undecodable)
        }
        return FolderOrderConfigSnapshot(url: snapshot.url, bytes: snapshot.bytes, order: order, state: .stored)
    }

    public static func readBack(_ linkOrFile: URL) -> [Int64]? {
        guard let bytes = DictionaryConfigFile.readBytesBack(linkOrFile),
              let object = (try? JSONSerialization.jsonObject(with: bytes)) as? [String: Any]
        else { return nil }
        if object[key] == nil { return [] }
        return storedOrder(in: bytes)
    }

    public static func render(_ order: [Int64], over snapshot: FolderOrderConfigSnapshot) throws -> Data {
        guard snapshot.state != .undecodable else {
            throw DictionaryConfigFileError.malformedResult("folder_order does not decode as a list of folder ids.")
        }
        let value = try encode(order)
        let bytes = try DictionaryConfigFile.renderValue(
            value,
            key: key,
            over: JSONConfigSnapshot(url: snapshot.url, bytes: snapshot.bytes)
        )
        guard storedOrder(in: bytes) != nil else {
            throw DictionaryConfigFileError.malformedResult("folder_order does not decode as a list of folder ids.")
        }
        return bytes
    }

    public static func write(
        _ order: [Int64],
        over snapshot: FolderOrderConfigSnapshot,
        now: Date = Date(),
        beforeSwap: () -> Void = {},
        afterSwap: () -> Void = {}
    ) throws -> FolderOrderConfigWrite {
        guard snapshot.state != .undecodable else {
            throw DictionaryConfigFileError.malformedResult("folder_order does not decode as a list of folder ids.")
        }
        let value = try encode(order)
        let written = try DictionaryConfigFile.writeValue(
            value,
            key: key,
            over: JSONConfigSnapshot(url: snapshot.url, bytes: snapshot.bytes),
            now: now,
            beforeSwap: beforeSwap,
            afterSwap: afterSwap
        )
        return FolderOrderConfigWrite(
            configURL: written.configURL,
            backupURL: written.backupURL,
            before: snapshot.order,
            after: order,
            readBack: written.readBack.flatMap { storedOrder(in: $0) }
        )
    }

    private static func storedOrder(in bytes: Data) -> [Int64]? {
        let body = bytes.starts(with: byteOrderMark) ? Data(bytes.dropFirst(byteOrderMark.count)) : bytes
        return try? JSONDecoder().decode(KeyShape.self, from: body).folderOrder
    }

    private static func encode(_ order: [Int64]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(order)
    }
}
