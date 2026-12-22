// ───────────────────────────────────────────────────────────────
// MODULE: Legacy Identity Table
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. LEGACY IDENTITY TABLE
/// Every value an earlier build of this app wrote to disk under its former name. The values are
/// kept encoded, so source text, tests and tools never spell the former name, and this file can
/// be deleted whole once no installation needs the first-launch copy any more.
public enum LegacyIdentityTable {
    private static func decode(_ value: String) -> String {
        guard let data = Data(base64Encoded: value), let text = String(data: data, encoding: .utf8) else {
            preconditionFailure("The legacy identity table holds a value that does not decode.")
        }
        return text
    }

    // MARK: - 2.1 NAMES AND SERVICES
    public static let token = decode("bXVlc2xp")
    public static let displayName = decode("TXVlc2xp")
    public static let supportDirectoryName = decode("TXVlc2xp")
    public static let databaseName = decode("bXVlc2xpLmRi")
    public static let bundleIdentifier = decode("Y29tLm11ZXNsaS5hcHA=")
    public static let keychainServicePrefix = decode("Y29tLm11ZXNsaS5jcmVkZW50aWFscy4=")
    public static let chatGPTKeychainService = decode("Y29tLm11ZXNsaS5hcHAuY2hhdGdwdC1hdXRo")
    public static let cacheFolderName = decode("bXVlc2xp")
    public static let templateFormat = decode("bXVlc2xpLXRlbXBsYXRlcw==")
    public static let citationScheme = decode("bXVlc2xpLWNpdGF0aW9u")

    /// Defaults keys of table sorting: the prefix, followed by the page and `.key` or `.ascending`.
    public static let tableSortPrefix = decode("bXVlc2xpLnRhYmxlU29ydC4=")

    // MARK: - 2.2 STORED VALUES
    /// Whole stored values: skill ids, planner records, trace records, cleanup model ids and formats.
    public static let valueMap: [String: String] = [
        decode("bXVlc2xpLWhpc3Rvcnk="): "transcriber-history",
        decode("bXVlc2xpLWN1YS10b29scy12MQ=="): "transcriber-cua-tools-v1",
        decode("aW5zcGVjdF9tdWVzbGlfc2V0dGluZw=="): "inspect_transcriber_setting",
        decode("c2V0X211ZXNsaV9zZXR0aW5n"): "set_transcriber_setting",
        decode("Y29uZmlndXJlX211ZXNsaV9zZXR0aW5n"): "configure_transcriber_setting",
        decode("bXVlc2xpX3NldHRpbmdz"): "transcriber_settings",
        decode("bXVlc2xpLWNsZWFudXAtdjItZ2VtbWEtdjEw"): "transcriber-cleanup-v2-gemma-v12",
        decode("bXVlc2xpLWNsZWFudXAtdjItZ2VtbWEtdjEy"): "transcriber-cleanup-v2-gemma-v12",
        decode("dHdlZXRfYWJvdXRfbXVlc2xp"): "tweet_about_transcriber",
        decode("bXVlc2xpLXRlbXBsYXRlcw=="): "transcriber-templates",
    ]

    /// Whole file names inside the copied folders.
    public static let fileNameMap: [String: String] = [
        decode("bXVlc2xpLXRlbXBsYXRlcy5qc29u"): "transcriber-templates.json",
        decode("bXVlc2xpLWRpY3Rpb25hcnkuanNvbg=="): "transcriber-dictionary.json",
        decode("cXdlbjM1LTAuOGItbXVlc2xpLXYxMi1RNF9LX00uZ2d1Zg=="): "qwen35-0.8b-cleanup-v12-Q4_K_M.gguf",
        decode("cXdlbjM1LTJiLW11ZXNsaS12MTItUTRfS19NLmdndWY="): "qwen35-2b-cleanup-v12-Q4_K_M.gguf",
    ]

    /// Defaults keys that carried the former name.
    public static let defaultsKeyMap: [String: String] = [
        decode("bXVlc2xpLnByaXZhdGVNb2Rl"): "transcriber.privateMode",
        decode("TXVlc2xpQ2hhdFNraWxsc1RpcERpc21pc3NlZA=="): "TranscriberChatSkillsTipDismissed",
        decode("TXVlc2xpVUlJbnNwZWN0aW9u"): "TranscriberUIInspection",
    ]

    /// Owner parts of model ids, newest first. The older one is a former spelling of the same owner.
    public static let modelOwners = [decode("TXVlc2xpLUhRLw=="), decode("cGhlcXVhbHMv")]

    /// Repository names under a former owner whose files now come from the project's own mirror.
    private static let mirroredModelNames: [(String, String)] = [
        (decode("cGhvbm9uLTIuNS1jb3JlbWw="), ModelSourceTable.phonon25),
        (decode("cXdlbjMtcG9zdHByb2MtdjI="), ModelSourceTable.qwen3PostprocV2),
        (decode("cXdlbjM1LXBvc3Rwcm9jLXYzLWdndWY="), ModelSourceTable.qwen35PostprocV3),
        (decode("cXdlbjM1LTAuOGItbXVlc2xpLWNsZWFudXAtdjEyLWdndWY="), ModelSourceTable.qwen08CleanupV12GGUF),
        (decode("cXdlbjM1LTJiLW11ZXNsaS1jbGVhbnVwLXYxMi1nZ3Vm"), ModelSourceTable.qwen2BCleanupV12GGUF),
        (decode("cXdlbjM1LTAuOGItbXVlc2xpLWNsZWFudXAtdjEyLW1seC04Yml0"), ModelSourceTable.qwen08CleanupV12MLX),
        (decode("cXdlbjM1LTJiLW11ZXNsaS1jbGVhbnVwLXYxMi1tbHgtOGJpdA=="), ModelSourceTable.qwen2BCleanupV12MLX),
        (decode("cXdlbjM1LTAuOGItbXVlc2xpLWNsZWFudXAtdjE0LW1seC04Yml0"), ModelSourceTable.qwen08CleanupV14MLX),
        (decode("cXdlbjM1LTJiLW11ZXNsaS1jbGVhbnVwLXYxNC1tbHgtOGJpdA=="), ModelSourceTable.qwen2BCleanupV14MLX),
        (decode("cXdlbjM1LTAuOGItYmFzZS1jb3R5cGlzdC1tbHgtNGJpdA=="), ModelSourceTable.qwen08Cotypist),
        (decode("cXdlbjM1LTJiLWJhc2UtY290eXBpc3QtbWx4LTRiaXQ="), ModelSourceTable.qwen2BCotypist),
    ]

    // MARK: - 2.3 LOOKUPS
    /// The current id of a stored model id. A mirrored model gets its new id, an older owner
    /// spelling of a model that stays with its publisher gets the publisher's id, and any other
    /// value comes back unchanged.
    public static func currentModelID(_ stored: String) -> String {
        for owner in modelOwners where stored.hasPrefix(owner) {
            let name = String(stored.dropFirst(owner.count))
            if let mirrored = mirroredModelNames.first(where: { $0.0 == name }) { return mirrored.1 }
            return modelOwners[0] + name
        }
        return stored
    }

    /// Every whole value that changes, for a token-exact rewrite of copied records.
    public static var modelIDMap: [String: String] {
        var map: [String: String] = [:]
        for owner in modelOwners {
            for (name, current) in mirroredModelNames { map[owner + name] = current }
        }
        let pinned = [ModelSourceTable.medASR, ModelSourceTable.cohereTranscribe, ModelSourceTable.bodhanCore,
                      ModelSourceTable.bodhanCoreInt8, ModelSourceTable.bodhanFlex, ModelSourceTable.bodhanFlexInt8,
                      ModelSourceTable.lfm25CleanupGGUF, ModelSourceTable.gemma4CleanupLiteRT]
        for id in pinned { map[modelOwners[1] + id.dropFirst(modelOwners[0].count)] = id }
        return map
    }

    /// The current name of a file or folder inside a copied tree.
    public static func currentFileName(_ name: String) -> String {
        if let mapped = fileNameMap[name] { return mapped }
        let current = "transcriber"
        for prefix in ["", "."] where name.hasPrefix(prefix + token) {
            let rest = name.dropFirst(prefix.count + token.count)
            if rest.first == "-" || rest.first == "." { return prefix + current + rest }
        }
        return name
    }
}
