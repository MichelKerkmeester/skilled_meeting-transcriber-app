// ───────────────────────────────────────────────────────────────
// MODULE: Credential Vault
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import CryptoKit
import Foundation
import Security

public protocol CredentialVault: Sendable {
    func read(_ account: String) throws -> Data?
    func write(_ data: Data, account: String) throws
    func remove(_ account: String) throws
}

/// The vault entry with the tokens of one connected Microsoft calendar.
public enum MicrosoftCalendarCredential {
    public static func account(for accountID: String) -> String { "microsoft-calendar-auth." + accountID }
}

/// Stored only in Keychain. AppConfig remains the in-memory runtime snapshot.
public struct ConfigCredentials: Codable, Equatable, Sendable {
    public var openAI: String = ""
    public var anthropic: String = ""
    public var custom: String = ""
    public var customCommand: String = ""
    public var customHeaders: [CustomLLMRequestHeader] = []
    public var mistral: String = ""
    public init() {}
    public static let account = "provider-config"
    public var isEmpty: Bool {
        openAI.isEmpty && anthropic.isEmpty && custom.isEmpty && customCommand.isEmpty && customHeaders.isEmpty
            && mistral.isEmpty
    }

    private enum CodingKeys: String, CodingKey {
        case openAI, anthropic, custom, customCommand, customHeaders, mistral
    }

    /// The fields every stored item has carried stay required, so a damaged item still fails
    /// loudly. Only the later Mistral field may be absent, because an item saved before it
    /// existed must keep opening with its other credentials intact.
    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        openAI = try values.decode(String.self, forKey: .openAI)
        anthropic = try values.decode(String.self, forKey: .anthropic)
        custom = try values.decode(String.self, forKey: .custom)
        customCommand = try values.decode(String.self, forKey: .customCommand)
        customHeaders = try values.decode([CustomLLMRequestHeader].self, forKey: .customHeaders)
        mistral = try values.decodeIfPresent(String.self, forKey: .mistral) ?? ""
    }
}

public enum CredentialVaultError: Error, LocalizedError {
    case unavailable, verificationFailed
    /// Keychain answered with a status of its own, which tells a locked keychain from a denied item.
    /// The number stays in the value for logs. The person reads only Keychain's words for it.
    case refused(OSStatus)

    public var errorDescription: String? {
        let general = "Credentials could not be saved or read in Keychain. Unlock your login keychain and try again."
        guard case .refused(let status) = self,
              let message = SecCopyErrorMessageString(status, nil) as String? else { return general }
        // Keychain ends some messages with a period of its own, and answers a status it has no
        // words for with the number.
        let words = message.trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        guard !words.contains(String(status)) else { return general }
        return "Keychain refused: \(words). Unlock your login keychain and try again."
    }
}

/// Each application-support identity owns a distinct service. The packaged CLI uses
/// the same namespace as its app, while DevA/B/C cannot read production credentials.
public struct KeychainCredentialVault: CredentialVault {
    public let service: String
    /// Off for every background read. On only for one read the person asked for, so macOS may show
    /// its own Keychain access prompt.
    let allowsPrompt: Bool

    public init(supportDirectory: URL) {
        self.init(servicePrefix: "com.skilled.transcriber.credentials.", supportDirectory: supportDirectory)
    }

    init(servicePrefix: String, supportDirectory: URL, allowsPrompt: Bool = false) {
        let digest = SHA256.hash(data: Data(supportDirectory.standardizedFileURL.path.utf8))
        service = servicePrefix + digest.map { String(format: "%02x", $0) }.joined()
        self.allowsPrompt = allowsPrompt
    }

    public static func enclosingAppBundle(from url: URL = Bundle.main.bundleURL) -> URL? {
        var bundle = url
        while bundle.path != "/", bundle.pathExtension != "app" { bundle.deleteLastPathComponent() }
        return bundle.pathExtension == "app" ? bundle : nil
    }

    private func query(_ account: String) -> [String: Any] {
        var query: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                    kSecAttrService as String: service, kSecAttrAccount as String: account]
        // Background reads must fail promptly, never repeatedly ask for permission.
        if !allowsPrompt { query[kSecUseAuthenticationUI as String] = kSecUseAuthenticationUIFail }
        return query
    }

    public func read(_ account: String) throws -> Data? {
        guard TranscriberPaths.isPackagedProcess else { return UnpackagedCredentials.shared[service, account] }
        var query = query(account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw CredentialVaultError.refused(status) }
        guard let data = result as? Data else { throw CredentialVaultError.unavailable }
        return data
    }

    public func write(_ data: Data, account: String) throws {
        guard TranscriberPaths.isPackagedProcess else { return UnpackagedCredentials.shared[service, account] = data }
        let query = query(account)
        let values = [kSecValueData as String: data]
        var status = SecItemUpdate(query as CFDictionary, values as CFDictionary)
        if status == errSecItemNotFound {
            var item = query
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            item[kSecAttrSynchronizable as String] = false
            // Give only this signed app and its signed bundled CLI access. A shell
            // helper or another dev lane is not a trusted application for this item.
            if let bundle = Self.enclosingAppBundle() {
                let paths = [bundle.path, bundle.appendingPathComponent("Contents/MacOS/transcriber-cli").path]
                var applications: [SecTrustedApplication] = []
                for path in paths where FileManager.default.fileExists(atPath: path) {
                    var application: SecTrustedApplication?
                    let trusted = SecTrustedApplicationCreateFromPath(path, &application)
                    guard trusted == errSecSuccess, let application else { throw CredentialVaultError.refused(trusted) }
                    applications.append(application)
                }
                var access: SecAccess?
                guard !applications.isEmpty else { throw CredentialVaultError.unavailable }
                let created = SecAccessCreate("Skilled Transcriber credentials" as CFString, applications as CFArray, &access)
                guard created == errSecSuccess, let access else { throw CredentialVaultError.refused(created) }
                item[kSecAttrAccess as String] = access
            }
            status = SecItemAdd(item as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw CredentialVaultError.refused(status) }
        guard try read(account) == data else { throw CredentialVaultError.verificationFailed }
    }

    public func remove(_ account: String) throws {
        guard TranscriberPaths.isPackagedProcess else { return UnpackagedCredentials.shared[service, account] = nil }
        let status = SecItemDelete(query(account) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw CredentialVaultError.refused(status) }
        // A credential the person removes must not come back from an earlier build's item.
        IdentityBootstrap.noteCredentialRemoved(account, service: service)
    }
}

/// Stands in for the Keychain in a test host or a loose build, and ends with the process.
private final class UnpackagedCredentials: @unchecked Sendable {
    static let shared = UnpackagedCredentials()
    private let lock = NSLock()
    private var items: [[String]: Data] = [:]

    subscript(service: String, account: String) -> Data? {
        get { lock.withLock { items[[service, account]] } }
        set { lock.withLock { items[[service, account]] = newValue } }
    }
}

/// Existing plaintext is removed only after a verified Keychain write. A locked
/// keychain leaves the old file intact and readable so migration can retry safely.
public struct CredentialFileMigration: Sendable {
    public let legacyURL: URL
    public let account: String
    public let vault: any CredentialVault

    public init(legacyURL: URL, account: String, vault: any CredentialVault) {
        self.legacyURL = legacyURL; self.account = account; self.vault = vault
    }

    public func load(validating validate: (Data) throws -> Void = { _ in }) throws -> Data? {
        do {
            if let existing = try vault.read(account) {
                try validate(existing)
                // A stale file must never overwrite a newer credential.
                if FileManager.default.fileExists(atPath: legacyURL.path) { try? FileManager.default.removeItem(at: legacyURL) }
                return existing
            }
        } catch {
            if let legacy = try? Data(contentsOf: legacyURL) { try validate(legacy); return legacy }
            throw error
        }
        guard FileManager.default.fileExists(atPath: legacyURL.path) else { return nil }
        let legacy = try Data(contentsOf: legacyURL)
        try validate(legacy)
        do { try save(legacy) } catch { /* Retain the only working copy for retry. */ }
        return legacy
    }

    public func save(_ data: Data) throws {
        try vault.write(data, account: account)
        guard try vault.read(account) == data else { throw CredentialVaultError.verificationFailed }
        if FileManager.default.fileExists(atPath: legacyURL.path) { try FileManager.default.removeItem(at: legacyURL) }
    }

    public func delete() throws {
        try vault.remove(account)
        if FileManager.default.fileExists(atPath: legacyURL.path) { try FileManager.default.removeItem(at: legacyURL) }
    }
}
