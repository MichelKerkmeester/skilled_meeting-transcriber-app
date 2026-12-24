// ───────────────────────────────────────────────────────────────
// MODULE: Config Store
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import TranscriberCore

final class ConfigStore {
    private let configURL: URL
    let credentialVault: any CredentialVault
    private var savedCredentials: ConfigCredentials?
    private(set) var credentialStorageError: String?
    /// Why the last save could not put a changed key into the vault. Nil when the vault took it,
    /// also when config.json itself could not be written.
    private(set) var credentialFailure: String?
    /// The copy this store made of a settings file it could not read in full, before it wrote over it.
    private(set) var setAsideConfig: SetAsideConfig?
    private var fileMayBeReplaced = false
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()
    private static let removedOpenRouterKeys: Set<String> = [
        "openrouter_api_key", "openrouter_model", "openrouter_dictation_model", "post_processor_openrouter_model",
    ]

    init(supportDirectory: URL = AppIdentity.supportDirectoryURL, vault: (any CredentialVault)? = nil) {
        let vault = vault ?? KeychainCredentialVault(supportDirectory: supportDirectory)
        self.credentialVault = vault
        self.configURL = supportDirectory.appendingPathComponent("config.json")
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    }

    func load() -> AppConfig {
        ensureDirectory()
        // A failed reload must not leave an earlier credential snapshot trusted
        // while the caller receives a sanitized configuration without those keys.
        savedCredentials = nil
        fileMayBeReplaced = false
        let data = try? Data(contentsOf: configURL)
        var config = data.flatMap { try? decoder.decode(AppConfig.self, from: $0) } ?? AppConfig()
        deleteRemovedOpenRouterCredential()
        let legacy = credentials(in: config)
        let hadRemovedState = data.map {
            Self.containsRemovedOpenRouterState($0) || RetiredFeatureCleanup.containsRemovedConfigKeys($0)
        } ?? false
        do {
            if let data = try credentialVault.read(ConfigCredentials.account) {
                let stored = try decoder.decode(ConfigCredentials.self, from: data)
                apply(stored, to: &config)
                savedCredentials = stored
                if !legacy.isEmpty || hadRemovedState { try writeSanitized(config) }
            } else if !legacy.isEmpty {
                try storeCredentials(legacy)
                try writeSanitized(config)
            } else if hadRemovedState {
                try writeSanitized(config)
            }
            credentialStorageError = nil
        } catch {
            // Migration failure preserves the existing file and in-memory keys.
            credentialStorageError = Self.vaultReason(of: error)
        }
        return config
    }

    /// Observers must not authorize writes from an independently held runtime
    /// config. Only the owner's load() may hydrate this store's save baseline.
    func loadForReading() -> AppConfig {
        ConfigStore(supportDirectory: supportDirectory(), vault: credentialVault).load()
    }

    /// False when anything was left unsaved, with the reason in `credentialStorageError`. A vault
    /// that fails costs the keys only, so every other setting still reaches config.json.
    @discardableResult
    func save(_ config: AppConfig) -> Bool {
        ensureDirectory()
        credentialFailure = nil
        do {
            try storeCredentials(credentials(in: config))
        } catch {
            let reason = Self.vaultReason(of: error)
            credentialFailure = reason
            // A file that still holds the only copy of a key stays as it is.
            guard !fileHoldsCredentials() else {
                credentialStorageError = "Changes could not be saved. " + reason
                return false
            }
            if writeSettings(config) {
                credentialStorageError = "Your other settings are saved, your keys are not. " + reason
            }
            return false
        }
        guard writeSettings(config) else { return false }
        credentialStorageError = nil
        return true
    }

    private func writeSettings(_ config: AppConfig) -> Bool {
        do {
            try writeSanitized(config)
            return true
        } catch {
            credentialStorageError = "Changes could not be saved to config.json. " + error.localizedDescription
            return false
        }
    }

    /// True while config.json holds a key that never reached the vault.
    private func fileHoldsCredentials() -> Bool {
        guard let data = try? Data(contentsOf: configURL),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return false }
        return Self.credentialKeys.contains { key in
            if let text = object[key] as? String { return !text.isEmpty }
            return (object[key] as? [Any])?.isEmpty == false
        }
    }

    private static func vaultReason(of error: Error) -> String {
        if let error = error as? KeysNotReadAtStart { return error.localizedDescription }
        return (error as? CredentialVaultError ?? .unavailable).localizedDescription
    }

    /// Keys are stored that this run never read, so writing would replace them unseen. Only a new
    /// start reads them.
    private struct KeysNotReadAtStart: LocalizedError {
        var errorDescription: String? {
            "Your saved keys were not read when the app opened. Quit the app, unlock your login keychain and open it again."
        }
    }

    private func storeCredentials(_ value: ConfigCredentials) throws {
        if savedCredentials == nil {
            // An unread item is not an empty item. Only initialize a new store
            // after confirming absence; an existing item requires load() to
            // hydrate the caller's config before it can be replaced or cleared.
            guard try credentialVault.read(ConfigCredentials.account) == nil else {
                throw KeysNotReadAtStart()
            }
            savedCredentials = ConfigCredentials()
        }
        guard savedCredentials != value else { return }
        if value.isEmpty {
            try credentialVault.remove(ConfigCredentials.account)
        } else {
            let data = try encoder.encode(value)
            try credentialVault.write(data, account: ConfigCredentials.account)
            guard try credentialVault.read(ConfigCredentials.account) == data else { throw CredentialVaultError.verificationFailed }
        }
        savedCredentials = value
    }

    private func credentials(in config: AppConfig) -> ConfigCredentials {
        var value = ConfigCredentials()
        value.openAI = config.openAIAPIKey; value.anthropic = config.anthropicAPIKey
        value.custom = config.customLLMAPIKey; value.customCommand = config.customLLMAPIKeyCommand
        value.customHeaders = config.customLLMHeaders
        value.mistral = config.mistralAPIKey
        return value
    }

    private func apply(_ value: ConfigCredentials, to config: inout AppConfig) {
        config.openAIAPIKey = value.openAI; config.anthropicAPIKey = value.anthropic
        config.customLLMAPIKey = value.custom; config.customLLMAPIKeyCommand = value.customCommand
        config.customLLMHeaders = value.customHeaders
        config.mistralAPIKey = value.mistral
    }

    /// Keeps a copy of a settings file the app cannot read in full, so no save can lose what a person
    /// typed in it. Throws when there is something to lose and no copy could be made, and nothing is
    /// written then.
    func setAsideUnreadableFile() throws {
        guard !fileMayBeReplaced else { return }
        var isDirectory: ObjCBool = false
        if FileManager.default.fileExists(atPath: configURL.path, isDirectory: &isDirectory) {
            // Only a settings file is set aside. A directory at its place stays where it is, so
            // the save fails and names config.json instead of moving a folder aside.
            guard !isDirectory.boolValue else { return }
            if let data = try? Data(contentsOf: configURL) {
                if let loss = Self.loss(in: data, decoder: decoder) {
                    setAsideConfig = SetAsideConfig(url: try keepCopy(of: data), loss: loss)
                }
            } else {
                // Not even its bytes can be read, so the file itself moves aside.
                let copy = Self.unusedCopyURL(in: supportDirectory())
                try FileManager.default.moveItem(at: configURL, to: copy)
                setAsideConfig = SetAsideConfig(url: copy, loss: .wholeFile)
            }
        }
        fileMayBeReplaced = true
    }

    private func keepCopy(of data: Data) throws -> URL {
        let folder = supportDirectory()
        let earlier = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix(SetAsideConfig.namePrefix) }
        if let same = earlier?.first(where: { (try? Data(contentsOf: $0)) == data }) { return same }
        let copy = Self.unusedCopyURL(in: folder)
        try data.write(to: copy, options: .withoutOverwriting)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: copy.path)
        return copy
    }

    private static func unusedCopyURL(in folder: URL) -> URL {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd-HHmmss"
        let name = SetAsideConfig.namePrefix + formatter.string(from: Date())
        let url = folder.appendingPathComponent(name + ".json")
        guard FileManager.default.fileExists(atPath: url.path) else { return url }
        return folder.appendingPathComponent("\(name)-\(UUID().uuidString.prefix(8)).json")
    }

    /// What a save over this file would lose: everything when it does not decode, or the entries of a
    /// list that were left out because they do not decode.
    private static func loss(in data: Data, decoder: JSONDecoder) -> SetAsideConfig.Loss? {
        guard let config = try? decoder.decode(AppConfig.self, from: data),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return .wholeFile }
        let lists: [(key: AppConfig.CodingKeys, kept: Int)] = [
            (.customWords, config.customWords.count),
            (.customMeetingTemplates, config.customMeetingTemplates.count),
            (.customTranscriptCleanupPrompts, config.customTranscriptCleanupPrompts.count),
            (.dictionarySuggestions, config.dictionarySuggestions.count),
        ]
        let losesEntries = lists.contains { list in
            guard let stored = object[list.key.rawValue], !(stored is NSNull) else { return false }
            return (stored as? [Any])?.count != list.kept
        }
        return losesEntries ? .someEntries : nil
    }

    private func writeSanitized(_ config: AppConfig) throws {
        try setAsideUnreadableFile()
        var sanitized = config
        apply(ConfigCredentials(), to: &sanitized)
        let data = try encoder.encode(sanitized)
        try Self.strippingCredentialKeys(from: data).write(to: configURL, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: configURL.path)
    }

    /// The credential keys a sanitized file does not carry. Their values live in the vault,
    /// so the keys stay out of config.json the way the removed feature keys do.
    private static let credentialKeys = [
        "openai_api_key", "anthropic_api_key",
        "custom_llm_api_key", "custom_llm_api_key_command", "custom_llm_headers",
    ]

    /// AppConfig encodes every key it declares, so the store drops the credential keys from
    /// the encoded file here. A file that cannot be read as an object is written as it is.
    private static func strippingCredentialKeys(from data: Data) throws -> Data {
        guard var object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { return data }
        for key in credentialKeys { object.removeValue(forKey: key) }
        return try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
    }

    /// Removes the credential a removed provider left in the vault or legacy file.
    private func deleteRemovedOpenRouterCredential() {
        let migration = CredentialFileMigration(
            legacyURL: supportDirectory().appendingPathComponent("openrouter-auth.json"),
            account: "openrouter-auth",
            vault: credentialVault
        )
        do {
            try migration.delete()
        } catch {
            // A locked vault retries on the next load; the rest of the config stays usable.
            fputs("[config-store] failed to remove OpenRouter credential\n", stderr)
        }
    }

    /// True when config.json still carries state from the removed provider, so one
    /// sanitized write clears those keys and selections from disk.
    private static func containsRemovedOpenRouterState(_ data: Data) -> Bool {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return false }
        if removedOpenRouterKeys.contains(where: { object[$0] != nil }) { return true }
        for key in ["meeting_summary_backend", "post_processor_backend", "quil_backend", "dictation_provider"] {
            if let value = object[key] as? String, value.lowercased() == "openrouter" { return true }
        }
        if let chatDefault = object["chat_default"] as? [String: Any],
           let backend = chatDefault["backend"] as? String, backend.lowercased() == "openrouter" { return true }
        return false
    }

    func configPath() -> URL {
        configURL
    }

    func supportDirectory() -> URL {
        configURL.deletingLastPathComponent()
    }

    private func ensureDirectory() {
        try? FileManager.default.createDirectory(
            at: configURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
    }
}

/// A settings file that could not be read in full, and where its copy is.
struct SetAsideConfig: Equatable {
    enum Loss: Equatable { case wholeFile, someEntries }

    static let namePrefix = "config-unreadable-"

    let url: URL
    let loss: Loss

    var title: String {
        loss == .wholeFile ? "Your settings could not be read" : "Some entries in your settings could not be read"
    }

    var message: String {
        let start = loss == .wholeFile
            ? "\(AppIdentity.displayName) started with its default settings. Your file is kept"
            : "\(AppIdentity.displayName) left those entries out and read the rest. The file as it was is kept"
        return "\(start) as \(url.lastPathComponent) in the app's data folder. To go back to it, quit the app, repair the file and name it config.json again."
    }
}
