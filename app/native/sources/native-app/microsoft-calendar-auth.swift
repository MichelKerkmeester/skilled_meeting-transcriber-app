// ───────────────────────────────────────────────────────────────
// MODULE: Microsoft Calendar Auth
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/MicrosoftAuth.swift lines 8-131
import AppKit
import CryptoKit
import Foundation
import TranscriberCore
import Network
import Security

enum MicrosoftCalendarAuthError: LocalizedError {
    case notConfigured
    case notSignedIn
    case server(String)
    case timedOut
    case stateMismatch
    case callbackMissingCode
    case randomGenerationFailed

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return "Microsoft Graph is not configured. Add a Microsoft Graph client ID in Settings."
        case .notSignedIn:
            return "That Outlook account is not signed in."
        case .server(let message):
            return message
        case .timedOut:
            return "Sign-in timed out."
        case .stateMismatch:
            return "OAuth state mismatch. Please try again."
        case .callbackMissingCode:
            return "Sign-in did not return an authorization code."
        case .randomGenerationFailed:
            return "Could not generate secure random bytes for sign-in."
        }
    }
}

/// Reads the operator-held Microsoft Graph client id from settings. An empty default keeps the
/// feature in its clear not-configured state until the operator supplies an app registration.
struct MicrosoftCalendarAuthSettings: Equatable {
    static let clientIDKey = "microsoftCalendarClientID"

    let clientID: String

    init(clientID: String = "") {
        self.clientID = clientID.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func load(from defaults: UserDefaults = .standard) -> MicrosoftCalendarAuthSettings {
        MicrosoftCalendarAuthSettings(clientID: defaults.string(forKey: clientIDKey) ?? "")
    }

    var isConfigured: Bool { !clientID.isEmpty }
}

/// The delegated scopes Microsoft Graph asks for. Write access is added only when the account
/// consented to editing, so a read-only sign-in never requests Calendars.ReadWrite.
enum MicrosoftCalendarScopes {
    static let offlineAccess = "offline_access"
    static let userRead = "User.Read"
    static let read = "Calendars.Read"
    static let edit = "Calendars.ReadWrite"

    static func scope(editing: Bool) -> String {
        [offlineAccess, userRead, read, editing ? edit : nil]
            .compactMap { $0 }
            .joined(separator: " ")
    }
}

struct MicrosoftPKCE: Equatable {
    let verifier: String
    let challenge: String
    let state: String

    static func generate() throws -> MicrosoftPKCE {
        try generate { buffer, count in
            SecRandomCopyBytes(kSecRandomDefault, count, buffer)
        }
    }

    static func generate(_ fill: (UnsafeMutableRawPointer, Int) -> Int32) throws -> MicrosoftPKCE {
        let verifierBytes = try randomBytes(count: 32, fill: fill)
        let verifier = base64URL(Data(verifierBytes))
        let challenge = base64URL(Data(SHA256.hash(data: Data(verifier.utf8))))
        let stateBytes = try randomBytes(count: 32, fill: fill)
        return MicrosoftPKCE(verifier: verifier, challenge: challenge, state: base64URL(Data(stateBytes)))
    }

    private static func randomBytes(count: Int, fill: (UnsafeMutableRawPointer, Int) -> Int32) throws -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: count)
        let status = bytes.withUnsafeMutableBytes { buffer -> Int32 in
            guard let base = buffer.baseAddress else { return errSecParam }
            return fill(base, count)
        }
        guard status == errSecSuccess else { throw MicrosoftCalendarAuthError.randomGenerationFailed }
        return bytes
    }

    static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

struct MicrosoftTokenSet: Codable, Equatable {
    var accessToken: String
    var refreshToken: String
    var expiresAt: Date
    var scopes: String?
}

/// Tiny HTTP server on 127.0.0.1 that catches the Microsoft sign-in redirect with its auth code.
final class MicrosoftLoopbackCallback: @unchecked Sendable {
    private let expectedState: String
    private let port: UInt16?
    private let timeoutSeconds: TimeInterval
    private let queue = DispatchQueue(label: "skilled-transcriber.microsoft-loopback")
    private var listener: NWListener?
    private var codeContinuation: CheckedContinuation<String, Error>?
    private var result: Result<String, Error>?

    init(expectedState: String, port: UInt16? = nil, timeoutSeconds: TimeInterval = 300) {
        self.expectedState = expectedState
        self.port = port
        self.timeoutSeconds = timeoutSeconds
    }

    /// Starts listening and returns the redirect URI registered for the app.
    func start() async throws -> String {
        let params = NWParameters.tcp
        params.requiredLocalEndpoint = .hostPort(
            host: "127.0.0.1",
            port: port.flatMap(NWEndpoint.Port.init(rawValue:)) ?? .any
        )
        params.allowLocalEndpointReuse = true
        let listener = try NWListener(using: params)
        self.listener = listener
        listener.newConnectionHandler = { [weak self] connection in self?.handle(connection) }

        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<String, Error>) in
            final class Flag: @unchecked Sendable { var done = false }
            let flag = Flag()
            listener.stateUpdateHandler = { [weak listener] state in
                guard !flag.done else { return }
                switch state {
                case .ready:
                    guard let listener else { return }
                    flag.done = true
                    continuation.resume(returning: "http://127.0.0.1:\(listener.port?.rawValue ?? 0)")
                case .failed(let error):
                    flag.done = true
                    continuation.resume(throwing: MicrosoftCalendarAuthError.server(error.localizedDescription))
                default:
                    break
                }
            }
            listener.start(queue: queue)
        }
    }

    /// Waits for the browser redirect with an authorization code.
    func waitForCode() async throws -> String {
        queue.asyncAfter(deadline: .now() + timeoutSeconds) { [weak self] in
            self?.finish(.failure(MicrosoftCalendarAuthError.timedOut))
        }
        return try await withCheckedThrowingContinuation { continuation in
            queue.async {
                if let result = self.result {
                    continuation.resume(with: result)
                } else {
                    self.codeContinuation = continuation
                }
            }
        }
    }

    func stop() {
        queue.async { self.finish(.failure(CancellationError())) }
    }

    private func handle(_ connection: NWConnection) {
        connection.start(queue: queue)
        connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { [weak self] data, _, _, _ in
            guard let self else { return }
            let request = data.flatMap { String(data: $0, encoding: .utf8) } ?? ""
            let requestLine = request.split(separator: "\r\n", omittingEmptySubsequences: false).first.map(String.init) ?? ""
            let path = requestLine.split(separator: " ").dropFirst().first.map(String.init) ?? "/"
            let items = URLComponents(string: "http://127.0.0.1\(path)")?.queryItems ?? []
            let value = { (name: String) in items.first { $0.name == name }?.value }

            var status = "200 OK"
            var message = "You can close this tab and return to \(AppIdentity.displayName)."
            var outcome: Result<String, Error>?
            if let error = value("error") {
                status = "400 Bad Request"
                message = "Sign-in failed: \(error)"
                outcome = .failure(MicrosoftCalendarAuthError.server("Sign-in failed: \(error)"))
            } else if let code = value("code"), value("state") == self.expectedState {
                message = "Sign-in complete. You can close this tab and return to \(AppIdentity.displayName)."
                outcome = .success(code)
            } else if let state = value("state"), state != self.expectedState {
                status = "400 Bad Request"
                message = "Security validation failed. Please try again."
                outcome = .failure(MicrosoftCalendarAuthError.stateMismatch)
            } else {
                status = "400 Bad Request"
                message = "Access was denied or no authorization code was received."
                outcome = .failure(MicrosoftCalendarAuthError.callbackMissingCode)
            }

            let html = "<!DOCTYPE html><html><body><h2>\(Self.htmlEscaped(AppIdentity.displayName))</h2><p>\(Self.htmlEscaped(message))</p></body></html>"
            let response = "HTTP/1.1 \(status)\r\nContent-Type: text/html; charset=utf-8\r\n"
                + "Content-Length: \(html.utf8.count)\r\nConnection: close\r\n\r\n\(html)"
            connection.send(content: Data(response.utf8), completion: .contentProcessed { _ in connection.cancel() })
            if let outcome { self.finish(outcome) }
        }
    }

    static func htmlEscaped(_ value: String) -> String {
        value
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&#39;")
    }

    /// Must run on `queue`.
    private func finish(_ outcome: Result<String, Error>) {
        guard result == nil else { return }
        result = outcome
        listener?.stateUpdateHandler = nil
        listener?.cancel()
        listener = nil
        codeContinuation?.resume(with: outcome)
        codeContinuation = nil
    }
}

/// Microsoft (Outlook.com, Microsoft 365) sign-in: the Microsoft identity platform's
/// authorization-code flow for public clients, with PKCE and a loopback redirect. There is no
/// client secret. The app registration lists http://127.0.0.1 as a mobile and desktop redirect.
@MainActor
final class MicrosoftCalendarAuth {
    static let shared = MicrosoftCalendarAuth()
    static let authority = "https://login.microsoftonline.com/common/oauth2/v2.0"
    nonisolated static let defaultTokenEndpoint = URL(string: "\(authority)/token")!

    let settings: () -> MicrosoftCalendarAuthSettings
    let vault: any CredentialVault
    let tokenEndpoint: URL
    let transport: CalendarHTTPTransport
    let loopbackPort: UInt16?
    let timeoutSeconds: TimeInterval

    init(
        settings: @escaping () -> MicrosoftCalendarAuthSettings = { .load() },
        vault: any CredentialVault = KeychainCredentialVault(supportDirectory: AppIdentity.supportDirectoryURL),
        tokenEndpoint: URL = MicrosoftCalendarAuth.defaultTokenEndpoint,
        transport: @escaping CalendarHTTPTransport = CalendarHTTP.urlSession,
        loopbackPort: UInt16? = nil,
        timeoutSeconds: TimeInterval = 300
    ) {
        self.settings = settings
        self.vault = vault
        self.tokenEndpoint = tokenEndpoint
        self.transport = transport
        self.loopbackPort = loopbackPort
        self.timeoutSeconds = timeoutSeconds
    }

    var isConfigured: Bool { settings().isConfigured }

    static func scope(editing: Bool) -> String {
        MicrosoftCalendarScopes.scope(editing: editing)
    }

    static func authorizationURL(
        clientID: String,
        redirectURI: String,
        scope: String,
        challenge: String,
        state: String,
        loginHint: String? = nil
    ) -> URL {
        var components = URLComponents(string: "\(authority)/authorize")!
        var items: [URLQueryItem] = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "response_mode", value: "query"),
            URLQueryItem(name: "scope", value: scope),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "prompt", value: "select_account"),
        ]
        if let loginHint, !loginHint.isEmpty {
            items.append(URLQueryItem(name: "login_hint", value: loginHint))
        }
        components.queryItems = items
        return components.url!
    }

    /// Runs the consent flow and returns the tokens. `edit` asks to add and change events too;
    /// read-only sign-in never requests the write scope.
    func signIn(
        edit: Bool = false,
        loginHint: String? = nil,
        openBrowser: @escaping (URL) -> Void = { NSWorkspace.shared.open($0) }
    ) async throws -> MicrosoftTokenSet {
        let config = settings()
        guard config.isConfigured else { throw MicrosoftCalendarAuthError.notConfigured }
        let pkce = try MicrosoftPKCE.generate()
        let server = MicrosoftLoopbackCallback(expectedState: pkce.state,
                                               port: loopbackPort,
                                               timeoutSeconds: timeoutSeconds)
        let redirect = try await server.start()
        let scope = Self.scope(editing: edit)
        let url = Self.authorizationURL(
            clientID: config.clientID,
            redirectURI: redirect,
            scope: scope,
            challenge: pkce.challenge,
            state: pkce.state,
            loginHint: loginHint
        )
        openBrowser(url)
        let code = try await server.waitForCode()
        return try await exchangeAuthorizationCode(
            code: code,
            verifier: pkce.verifier,
            redirectURI: redirect,
            clientID: config.clientID,
            scope: scope
        )
    }

    func exchangeAuthorizationCode(
        code: String,
        verifier: String,
        redirectURI: String,
        clientID: String,
        scope: String
    ) async throws -> MicrosoftTokenSet {
        let json = try await tokenRequest([
            "client_id": clientID,
            "code": code,
            "redirect_uri": redirectURI,
            "grant_type": "authorization_code",
            "code_verifier": verifier,
            "scope": scope,
        ])
        guard let refresh = json["refresh_token"] as? String, !refresh.isEmpty else {
            throw MicrosoftCalendarAuthError.server("Microsoft did not return a refresh token.")
        }
        guard let access = json["access_token"] as? String, !access.isEmpty else {
            throw MicrosoftCalendarAuthError.server("Microsoft did not return an access token.")
        }
        let expiresIn = (json["expires_in"] as? Double) ?? Double(json["expires_in"] as? Int ?? 3600)
        return MicrosoftTokenSet(
            accessToken: access,
            refreshToken: refresh,
            expiresAt: Date().addingTimeInterval(expiresIn),
            scopes: json["scope"] as? String ?? scope
        )
    }

    /// Refreshes a Microsoft access token. Microsoft rotates refresh tokens, so the new one is saved each time.
    func refreshTokens(
        accountID: String,
        refreshToken: String,
        editing: Bool,
        clientID: String? = nil
    ) async throws -> MicrosoftTokenSet {
        let resolvedClientID = clientID ?? settings().clientID
        guard !resolvedClientID.isEmpty else { throw MicrosoftCalendarAuthError.notConfigured }
        let scope = Self.scope(editing: editing)
        do {
            let json = try await tokenRequest([
                "client_id": resolvedClientID,
                "refresh_token": refreshToken,
                "grant_type": "refresh_token",
                "scope": scope,
            ])
            guard let access = json["access_token"] as? String, !access.isEmpty else {
                throw MicrosoftCalendarAuthError.server("Microsoft did not return an access token.")
            }
            let rotated = (json["refresh_token"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? refreshToken
            let expiresIn = (json["expires_in"] as? Double) ?? Double(json["expires_in"] as? Int ?? 3600)
            let tokens = MicrosoftTokenSet(
                accessToken: access,
                refreshToken: rotated,
                expiresAt: Date().addingTimeInterval(expiresIn),
                scopes: json["scope"] as? String ?? scope
            )
            try saveTokens(tokens, for: accountID)
            return tokens
        } catch MicrosoftCalendarAuthError.server(let message)
                    where message.contains("invalid_grant") || message.contains("interaction_required") {
            throw MicrosoftCalendarAuthError.notSignedIn
        }
    }

    /// A valid access token for `account`, refreshing it when it is near expiry or `forceRefresh` is set.
    func accessToken(
        for account: CalendarAccount,
        editing: Bool = false,
        forceRefresh: Bool = false
    ) async throws -> String {
        let stored = try loadTokens(for: account.id)
        if let stored, !forceRefresh, stored.expiresAt > Date().addingTimeInterval(30) {
            return stored.accessToken
        }
        guard let stored else { throw MicrosoftCalendarAuthError.notSignedIn }
        let refreshed = try await refreshTokens(
            accountID: account.id,
            refreshToken: stored.refreshToken,
            editing: editing
        )
        return refreshed.accessToken
    }

    /// The signed-in user's address: `mail`, or for accounts without a mailbox, the sign-in name.
    func accountEmail(token: String) async throws -> String? {
        guard let url = URL(string: "https://graph.microsoft.com/v1.0/me?$select=mail,userPrincipalName") else {
            return nil
        }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let response = try await transport(request)
        guard (200..<300).contains(response.statusCode) else { return nil }
        let json = (try? JSONSerialization.jsonObject(with: response.data)) as? [String: Any]
        let mail = (json?["mail"] as? String).flatMap { $0.isEmpty ? nil : $0 }
        return mail ?? json?["userPrincipalName"] as? String
    }

    // MARK: Token storage

    private static func vaultAccount(for accountID: String) -> String {
        MicrosoftCalendarCredential.account(for: accountID)
    }

    func saveTokens(_ tokens: MicrosoftTokenSet, for accountID: String) throws {
        let data = try JSONEncoder().encode(tokens)
        try vault.write(data, account: Self.vaultAccount(for: accountID))
    }

    func loadTokens(for accountID: String) throws -> MicrosoftTokenSet? {
        guard let data = try vault.read(Self.vaultAccount(for: accountID)) else { return nil }
        return try JSONDecoder().decode(MicrosoftTokenSet.self, from: data)
    }

    func removeTokens(for accountID: String) throws {
        try vault.remove(Self.vaultAccount(for: accountID))
    }

    // MARK: HTTP

    private func tokenRequest(_ params: [String: String]) async throws -> [String: Any] {
        var request = URLRequest(url: tokenEndpoint)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = Self.formBody(params)
        let response = try await transport(request)
        let body = String(data: response.data, encoding: .utf8) ?? ""
        guard (200..<300).contains(response.statusCode) else {
            throw MicrosoftCalendarAuthError.server(body.isEmpty ? "HTTP \(response.statusCode)" : body)
        }
        guard let json = try? JSONSerialization.jsonObject(with: response.data) as? [String: Any] else {
            throw MicrosoftCalendarAuthError.server("Microsoft returned an unreadable token response.")
        }
        return json
    }

    static func formBody(_ params: [String: String]) -> Data {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        let pairs = params.map { key, value in
            let encodedKey = key.addingPercentEncoding(withAllowedCharacters: allowed) ?? key
            let encodedValue = value.addingPercentEncoding(withAllowedCharacters: allowed) ?? value
            return "\(encodedKey)=\(encodedValue)"
        }
        return Data(pairs.joined(separator: "&").utf8)
    }
}
