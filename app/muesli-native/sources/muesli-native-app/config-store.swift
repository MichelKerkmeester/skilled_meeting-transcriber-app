// ───────────────────────────────────────────────────────────────
// MODULE: Config Store
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import MuesliCore

final class ConfigStore {
    private let configURL: URL
    let credentialVault: any CredentialVault
    private var savedCredentials: ConfigCredentials?
    private(set) var credentialStorageError: String?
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
        let data = try? Data(contentsOf: configURL)
        var config = data.flatMap { try? decoder.decode(AppConfig.self, from: $0) } ?? AppConfig()
        deleteRemovedOpenRouterCredential()
        let legacy = credentials(in: config)
        let hadRemovedOpenRouterState = data.map(Self.containsRemovedOpenRouterState) ?? false
        do {
            if let data = try credentialVault.read(ConfigCredentials.account) {
                let stored = try decoder.decode(ConfigCredentials.self, from: data)
                apply(stored, to: &config)
                savedCredentials = stored
                if !legacy.isEmpty || hadRemovedOpenRouterState { try writeSanitized(config) }
            } else if !legacy.isEmpty {
                try storeCredentials(legacy)
                try writeSanitized(config)
            } else if hadRemovedOpenRouterState {
                try writeSanitized(config)
            }
            credentialStorageError = nil
        } catch {
            // Migration failure preserves the existing file and in-memory keys.
            credentialStorageError = CredentialVaultError.unavailable.localizedDescription
        }
        return config
    }

    /// Observers must not authorize writes from an independently held runtime
    /// config. Only the owner's load() may hydrate this store's save baseline.
    func loadForReading() -> AppConfig {
        ConfigStore(supportDirectory: supportDirectory(), vault: credentialVault).load()
    }

    @discardableResult
    func save(_ config: AppConfig) -> Bool {
        ensureDirectory()
        let persistedConfig = config
        do {
            try storeCredentials(credentials(in: persistedConfig))
        } catch {
            credentialStorageError = "Changes could not be saved. " + CredentialVaultError.unavailable.localizedDescription
            return false
        }
        do {
            try writeSanitized(persistedConfig)
            credentialStorageError = nil
            return true
        } catch {
            credentialStorageError = "Changes could not be saved to config.json. " + error.localizedDescription
            return false
        }
    }

    private func storeCredentials(_ value: ConfigCredentials) throws {
        if savedCredentials == nil {
            // An unread item is not an empty item. Only initialize a new store
            // after confirming absence; an existing item requires load() to
            // hydrate the caller's config before it can be replaced or cleared.
            guard try credentialVault.read(ConfigCredentials.account) == nil else {
                throw CredentialVaultError.unavailable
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
        return value
    }

    private func apply(_ value: ConfigCredentials, to config: inout AppConfig) {
        config.openAIAPIKey = value.openAI; config.anthropicAPIKey = value.anthropic
        config.customLLMAPIKey = value.custom; config.customLLMAPIKeyCommand = value.customCommand
        config.customLLMHeaders = value.customHeaders
    }

    private func writeSanitized(_ config: AppConfig) throws {
        var sanitized = config
        apply(ConfigCredentials(), to: &sanitized)
        let data = try encoder.encode(sanitized)
        try data.write(to: configURL, options: .atomic)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: configURL.path)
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
        if let recap = object["recap_model_selection"] as? [String: Any],
           let backend = recap["backend"] as? String, backend.lowercased() == "openrouter" { return true }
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
