// ───────────────────────────────────────────────────────────────
// MODULE: Content Privacy
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation

/// Local content retention policy. Independent of anonymous event consent.
public final class ContentPrivacy: @unchecked Sendable {
    public static let preferenceKey = "transcriber.privateMode"
    /// Posted on every real change of the mode, after the lock released, so a listener such
    /// as the Agent terminal ends what the new mode turns off in the same turn.
    public static let didChangeNotification = Notification.Name("transcriber.contentPrivacy.didChange")
    public static let shared = ContentPrivacy(enabled: UserDefaults.standard.bool(forKey: preferenceKey))
    public struct Session: Sendable { let epoch: UUID; fileprivate let ephemeral: Bool }
    @TaskLocal public static var session: Session?
    public enum Failure: Error { case ephemeralContent }
    private let lock = NSCondition()
    private var activeWrites = 0
    private var enabled: Bool
    private var epoch = UUID()
    private var redactsLogs: Bool
    public init(enabled: Bool = false) { self.enabled = enabled; redactsLogs = enabled }
    public var isEnabled: Bool { lock.withLock { enabled } }
    public var mayLogContent: Bool { lock.withLock { !redactsLogs } }
    public func logDescription(_ error: Error) -> String {
        guard mayLogContent else { return String(describing: type(of: error)) }
        return (error as? any ServiceAnswerError)?.logReason ?? String(describing: error)
    }
    public func capture() -> Session { lock.withLock { Session(epoch: epoch, ephemeral: enabled) } }
    public func permits(_ session: Session?) -> Bool {
        lock.withLock { permitsUnlocked(session) }
    }
    private func permitsUnlocked(_ session: Session?) -> Bool {
        !enabled && session.map { !$0.ephemeral && $0.epoch == epoch } != false
    }
    public func setEnabled(_ value: Bool) {
        var changed = false
        lock.withLock {
            guard enabled != value else { return }
            enabled = value
            changed = true
            if value {
                epoch = UUID(); redactsLogs = true
            }
        }
        if changed {
            NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
        }
    }
    /// Writers do not serialize against other writers or hold the policy lock
    /// during disk work. Enabling revokes new admissions immediately.
    public func beginWrite(_ session: Session? = ContentPrivacy.session) throws {
        try lock.withLock {
            guard permitsUnlocked(session) else { throw Failure.ephemeralContent }
            activeWrites += 1
        }
    }
    /// Background synchronization point for callers that must observe completed writes.
    public func waitForAdmittedWrites() {
        lock.withLock { while activeWrites > 0 { lock.wait() } }
    }
    public func endWrite() {
        lock.withLock { activeWrites -= 1; if activeWrites == 0 { lock.broadcast() } }
    }
}

/// An error that can hold what a service wrote back, for the person to read in the app. That text
/// can repeat what was sent, so it stays out of every log line.
public protocol ServiceAnswerError: Error {
    /// What a log line says in place of the error when it holds text of the service, or nil.
    var logReason: String? { get }
}
