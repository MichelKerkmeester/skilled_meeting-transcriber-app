// ───────────────────────────────────────────────────────────────
// MODULE: JSON Config File
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Darwin
import Foundation

/// The bytes of one settings file as read, with links resolved to the file a write replaces.
public struct JSONConfigSnapshot: Equatable, Sendable {
    public let url: URL
    public let bytes: Data

    public init(url: URL, bytes: Data) {
        self.url = url
        self.bytes = bytes
    }
}

/// One atomic settings write and the bytes read back from its target.
public struct JSONConfigWrite: Equatable, Sendable {
    public let configURL: URL
    public let backupURL: URL
    public let bytes: Data
    public let readBack: Data?

    public init(configURL: URL, backupURL: URL, bytes: Data, readBack: Data?) {
        self.configURL = configURL
        self.backupURL = backupURL
        self.bytes = bytes
        self.readBack = readBack
    }
}

extension DictionaryConfigFile {
    /// Reads one settings object without decoding any of its values. The resolved URL is the
    /// file an atomic write replaces, not a link that points to it.
    public static func readBytes(_ linkOrFile: URL) throws -> JSONConfigSnapshot {
        let configURL = followingLinks(linkOrFile)
        let bytes: Data
        do {
            bytes = try Data(contentsOf: configURL)
        } catch {
            if !FileManager.default.fileExists(atPath: configURL.path) {
                throw DictionaryConfigFileError.configMissing(path: configURL.path)
            }
            throw DictionaryConfigFileError.ioFailure(error.localizedDescription)
        }
        guard (try? JSONSerialization.jsonObject(with: bytes)) as? [String: Any] != nil else {
            throw DictionaryConfigFileError.notJSONObject(path: configURL.path)
        }
        return JSONConfigSnapshot(url: configURL, bytes: bytes)
    }

    /// The current bytes of a settings file, or nil when they cannot be read.
    public static func readBytesBack(_ linkOrFile: URL) -> Data? {
        try? Data(contentsOf: followingLinks(linkOrFile))
    }

    /// Replaces one top-level value and keeps every other byte and value as it was. The
    /// caller decodes the new value in its own type, so the same writer serves different keys.
    public static func renderValue(_ value: Data, key: String, over snapshot: JSONConfigSnapshot) throws -> Data {
        let source = [UInt8](snapshot.bytes)
        guard let layout = TopLevelObject(source) else { throw DictionaryConfigFileError.notJSONObject(path: snapshot.url.path) }
        let found = layout.members.filter { $0.key == key }
        if found.count > 1 {
            if key == Self.key { throw DictionaryConfigFileError.duplicateKey }
            throw DictionaryConfigFileError.malformedResult("config.json holds the key \(key) more than once.")
        }

        let output: [UInt8]
        if let member = found.first {
            let indent = layout.indent(of: member)
            output = Array(source[..<member.valueStart]) + indented(value, indent) + Array(source[member.valueEnd...])
        } else if let last = layout.members.last {
            let indent = layout.indent(of: last)
            let inserted = Array(",\n\(indent)\"\(key)\" : ".utf8) + indented(value, indent)
            output = Array(source[..<last.valueEnd]) + inserted + Array(source[last.valueEnd...])
        } else {
            let inserted = Array("\n  \"\(key)\" : ".utf8) + indented(value, "  ") + Array("\n".utf8)
            output = Array(source[...layout.openBrace]) + inserted + Array(source[(layout.openBrace + 1)...])
        }

        let bytes = Data(output)
        guard let object = (try? JSONSerialization.jsonObject(with: bytes)) as? [String: Any] else {
            throw DictionaryConfigFileError.malformedResult("the file is not a JSON object.")
        }
        let original = (try? JSONSerialization.jsonObject(with: snapshot.bytes)) as? [String: Any] ?? [:]
        guard NSDictionary(dictionary: object.filter { $0.key != key }) == NSDictionary(dictionary: original.filter { $0.key != key }) else {
            throw DictionaryConfigFileError.malformedResult("another key would change.")
        }
        return bytes
    }

    /// Writes one top-level value with the same backup, compare-and-swap and read-back as a
    /// dictionary write. No other key is decoded for encoding or written from a whole object.
    public static func writeValue(
        _ value: Data,
        key: String,
        over snapshot: JSONConfigSnapshot,
        now: Date = Date(),
        beforeSwap: () -> Void = {},
        afterSwap: () -> Void = {}
    ) throws -> JSONConfigWrite {
        let bytes = try renderValue(value, key: key, over: snapshot)
        return try writeRendered(bytes, over: snapshot, now: now, beforeSwap: beforeSwap, afterSwap: afterSwap)
    }

    private static func writeRendered(
        _ bytes: Data,
        over snapshot: JSONConfigSnapshot,
        now: Date,
        beforeSwap: () -> Void,
        afterSwap: () -> Void
    ) throws -> JSONConfigWrite {
        let folder = snapshot.url.deletingLastPathComponent()
        let backup = try createBackup(of: snapshot.bytes, in: folder, now: now)
        let temporary = folder.appendingPathComponent(".config.json.\(UUID().uuidString).tmp")
        do {
            try createFile(temporary, bytes: bytes)
        } catch {
            unlink(backup.path)
            throw error
        }

        beforeSwap()
        guard (try? Data(contentsOf: snapshot.url)) == snapshot.bytes else {
            unlink(temporary.path)
            unlink(backup.path)
            throw DictionaryConfigFileError.configChanged
        }
        guard rename(temporary.path, snapshot.url.path) == 0 else {
            let reason = String(cString: strerror(errno))
            unlink(temporary.path)
            throw DictionaryConfigFileError.ioFailure("config.json could not be replaced: \(reason)")
        }
        afterSwap()

        return JSONConfigWrite(
            configURL: snapshot.url,
            backupURL: backup,
            bytes: bytes,
            readBack: readBytesBack(snapshot.url)
        )
    }
}
