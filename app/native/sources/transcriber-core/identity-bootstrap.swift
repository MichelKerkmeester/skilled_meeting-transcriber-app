// ───────────────────────────────────────────────────────────────
// MODULE: Identity Bootstrap
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation

// MARK: - 2. IDENTITY BOOTSTRAP
/// Runs before anything opens the library. It copies the library an earlier build kept under its
/// former name into the current folder once, and leaves every original file, preference and
/// Keychain item as it was. A lock and a journal outside both folders make the copy safe to
/// interrupt and to start twice.
public enum IdentityBootstrap {
    // MARK: - 2.1 ENVIRONMENT
    /// Everything the copy touches, so a test can point it at folders and vaults of its own.
    public struct Environment {
        public var applicationSupport: URL
        public var modelRoots: [(source: URL, destination: URL)]
        /// Shared model folders where only a download marker is added beside the old one.
        public var sharedMarkerRoots: [URL]
        public var fileCopies: [(source: URL, destination: URL)]
        public var legacyDefaults: () -> [String: Any]
        public var currentDefaults: () -> [String: Any]
        public var setDefault: (String, Any) -> Void
        public var legacyVault: (_ allowsPrompt: Bool) -> any CredentialVault
        public var currentVault: any CredentialVault
        /// Tokens of the oldest builds, which kept them outside the per-folder vault.
        public var oldestTokens: () throws -> Data?
        public var isLegacyAppRunning: () -> Bool
        /// Names of the programs that hold a file below a folder open for writing.
        public var libraryWriters: (URL) -> [String] = { _ in [] }
        public var availableBytes: (URL) -> Int64?
        /// A test throws here to stop the copy at a named step.
        public var checkpoint: (String) throws -> Void = { _ in }
        public var log: (String) -> Void = { fputs("[identity] \($0)\n", stderr) }
        public var now: () -> Date = Date.init

        public var legacyRoot: URL {
            applicationSupport.appendingPathComponent(LegacyIdentityTable.supportDirectoryName, isDirectory: true)
        }
        public var currentRoot: URL { applicationSupport.appendingPathComponent("Skilled Transcriber", isDirectory: true) }
        public var backupRoot: URL { applicationSupport.appendingPathComponent("Skilled Transcriber Backups", isDirectory: true) }
        public var journalFolder: URL { applicationSupport.appendingPathComponent("Skilled Transcriber Migration", isDirectory: true) }
        var journalURL: URL { journalFolder.appendingPathComponent("journal.json") }
        var lockURL: URL { journalFolder.appendingPathComponent("lock") }
    }

    // MARK: - 2.2 OUTCOME
    public enum Outcome: Equatable, Sendable {
        /// Nothing to copy: a clean install, or a library that was already settled.
        case ready
        /// The library was copied during this call.
        case migrated(Summary)
        /// Both folders hold a library. Nothing was changed.
        case conflict
        /// The earlier app still runs, so its library can change under the copy.
        case legacyAppRunning
        /// Another program has the earlier library open, such as a command or a script.
        case libraryInUse([String])
        /// The copied library is no longer in its folder, and the earlier one still exists.
        case currentLibraryMissing
        /// The earlier version was used after its library was copied. This library is settled.
        case earlierLibraryUsed
        /// The copy stopped. The originals are untouched and the next launch tries again.
        case failed(String)
    }

    public struct Summary: Equatable, Sendable {
        public var files = 0
        public var databases = 0
        public var defaults = 0
        /// Credential accounts macOS did not let this build read without asking.
        public var lockedAccounts: [String] = []
        /// Models and settings files that could not be copied. A later launch tries them again.
        public var failedModels: [String] = []
        /// Damaged backups that hold data of a removed feature and therefore were not copied.
        public var leftBehind: [String] = []
        /// Backup folders that got what was left in the current folder before a second copy.
        public var setAside: [String] = []
    }

    /// macOS ties these to the app's identity, so a copy can never carry them.
    public static let accessToGrantAgain = [
        "Microphone", "Accessibility", "Screen Recording", "Calendars", "Contacts", "Automation",
        "opening at login", "the typing input source", "Shortcuts",
    ]

    // MARK: - 2.3 JOURNAL
    enum Phase: String, Codable { case copying, published, completed }
    enum CredentialState: String, Codable { case copied, kept, missing, locked, removed }

    /// Progress on disk. It names resources and states, never a value from the library or a secret.
    struct Journal: Codable, Equatable {
        static let currentSchema = 1
        var schema = currentSchema
        var id = UUID().uuidString
        var phase: Phase
        var staging: String?
        var defaultsDone = false
        var modelsDone = false
        var credentials: [String: CredentialState] = [:]
        var rowCounts: [String: Int] = [:]
        var askedForKeychain = false
        var copiedLibrary = false
        // Optional, so a record of an earlier build still reads.
        var modelAttempts: Int?
        /// Sign-ins the person was asked about by name. A record without it is of a build that asked
        /// about the fixed sign-ins only.
        var askedAccounts: [String]?
        var leftBehind: [String]?
        /// Every attempt adds the folder it moved out of the way, so the last notice names them all.
        var setAsideFolders: [String]?
        /// State of the earlier database when it was copied or last reported to the person.
        var sourceStamp: String?
        var sourceDigest: String?
        /// The person asked for a second copy, so remains in the current folder may be set aside.
        var replacesRemains: Bool?
    }

    static func readJournal(_ environment: Environment) throws -> Journal? {
        guard FileManager.default.fileExists(atPath: environment.journalURL.path) else { return nil }
        guard let journal = try? JSONDecoder().decode(Journal.self, from: Data(contentsOf: environment.journalURL)) else {
            throw IdentityMigrationError.stopped("The record of the library copy cannot be read. Move journal.json out of the folder \(environment.journalFolder.lastPathComponent) in Application Support, then open the app again.")
        }
        guard journal.schema <= Journal.currentSchema else {
            throw IdentityMigrationError.stopped("The record of the library copy was written by a newer version of the app.")
        }
        return journal
    }

    static func write(_ journal: Journal, _ environment: Environment) throws {
        let manager = FileManager.default
        try manager.createDirectory(at: environment.journalFolder, withIntermediateDirectories: true,
                                    attributes: [.posixPermissions: 0o700])
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(journal).write(to: environment.journalURL, options: .atomic)
        try manager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: environment.journalURL.path)
    }

    // MARK: - 2.4 ENTRY POINTS
    /// Settles the library before the first reader. Two processes that start together take turns.
    public static func ensureReady(_ environment: Environment = .live()) -> Outcome {
        do {
            if let journal = try readJournal(environment), journal.phase == .completed,
               isCurrentLibraryMissing(environment) || (journal.modelsDone && !IdentityMigration.hasOpenCredentials(environment, journal)) {
                return settledOutcome(journal, environment)
            }
            if !needsJournal(environment) { return .ready }
            return try withLock(environment) { try settle(environment) }
        } catch IdentityMigrationError.earlierAppRunning {
            return .legacyAppRunning
        } catch IdentityMigrationError.inUse(let programs) {
            return .libraryInUse(programs)
        } catch IdentityMigrationError.conflict {
            return .conflict
        } catch {
            environment.log("the library copy stopped: \(error.localizedDescription)")
            return .failed(error.localizedDescription)
        }
    }

    /// True when only the app can settle the library: it was never copied, or the copy is gone.
    public static func hasLibraryToCopy(_ environment: Environment = .live()) -> Bool {
        guard IdentityMigration.holdsLibrary(environment.legacyRoot) else { return false }
        guard let journal = try? readJournal(environment), journal.phase == .completed else { return true }
        return isCurrentLibraryMissing(environment)
    }

    /// True when a launch copies files, so the app can show progress before it starts.
    public static func copiesFiles(_ environment: Environment = .live()) -> Bool {
        guard let journal = try? readJournal(environment), journal.phase == .completed else {
            return IdentityMigration.holdsLibrary(environment.legacyRoot)
        }
        return !journal.modelsDone && !isCurrentLibraryMissing(environment)
    }

    /// The command line never copies a library. It answers whether the app has to be opened first.
    public static func requiresAppLaunch(_ environment: Environment = .live()) -> Bool {
        hasLibraryToCopy(environment)
    }

    /// Allows a second copy after the person saw that the copied library is gone. Sign-ins and
    /// preferences that were settled stay settled.
    public static func copyLibraryAgain(_ environment: Environment = .live()) throws {
        try withLock(environment) {
            guard var journal = try readJournal(environment), journal.phase == .completed,
                  isCurrentLibraryMissing(environment) else { return }
            if !journal.copiedLibrary {
                journal.defaultsDone = false
                journal.modelsDone = false
            }
            journal.phase = .copying
            journal.staging = nil
            journal.setAsideFolders = nil
            journal.replacesRemains = true
            try write(journal, environment)
        }
    }

    /// Records that the person was told about later use of the earlier version.
    public static func acknowledgeEarlierUse(_ environment: Environment = .live()) throws {
        try withLock(environment) {
            guard var journal = try readJournal(environment) else { return }
            journal.sourceStamp = IdentityMigration.databaseStamp(environment.legacyRoot)
            journal.sourceDigest = IdentityMigration.databaseDigest(environment.legacyRoot)
            try write(journal, environment)
        }
    }

    /// Two populated libraries need a person's choice. This records that the current one stays, and
    /// changes neither of them.
    public static func keepCurrentLibrary(_ environment: Environment = .live()) throws {
        try withLock(environment) {
            var journal = Journal(phase: .completed)
            journal.defaultsDone = true
            journal.modelsDone = true
            try write(journal, environment)
        }
    }

    /// Accounts that still wait for the person's permission. Each one is asked for once, so a kind of
    /// sign-in that a later build adds gets its question and an answered one never comes back.
    public static func accountsToAskFor(_ environment: Environment = .live()) -> [String] {
        (try? readJournal(environment)).map { openQuestions(in: $0) } ?? []
    }

    private static func openQuestions(in journal: Journal) -> [String] {
        journal.credentials.filter { account, state in
            state == .locked && journal.askedAccounts?.contains(account) != true
                && !(journal.askedForKeychain && IdentityMigration.credentialAccounts.contains(account))
        }.keys.sorted()
    }

    /// Reads the items the question was about with macOS's own access prompt allowed, after the person
    /// asked for it. Returns every account that is still locked.
    @discardableResult
    public static func copyLockedCredentials(allowed: Bool, _ environment: Environment = .live()) -> [String] {
        (try? withLock(environment) {
            guard var journal = try readJournal(environment) else { return [] }
            let asked = openQuestions(in: journal)
            journal.askedForKeychain = true
            journal.askedAccounts = (journal.askedAccounts ?? []) + asked
            if allowed { IdentityMigration.copyCredentials(environment, &journal, allowsPrompt: true, only: asked) }
            try write(journal, environment)
            return journal.credentials.filter { $0.value == .locked }.keys.sorted()
        }) ?? []
    }

    static func noteCredentialRemoved(_ account: String, service: String) {
        guard TranscriberPaths.isPackagedProcess else { return }
        noteCredentialRemoved(account, service: service, .live())
    }

    static func noteCredentialRemoved(_ account: String, service: String, _ environment: Environment) {
        guard (environment.currentVault as? KeychainCredentialVault).map({ $0.service == service }) ?? true,
              var journal = try? readJournal(environment), journal.credentials[account] == .locked else { return }
        journal.credentials[account] = .removed
        try? write(journal, environment)
    }

    // MARK: - 2.5 STATES
    /// The record says a library is in place, but the person or a tool took it away. Without this
    /// check the app would make an empty one and look as if everything was lost.
    private static func isCurrentLibraryMissing(_ environment: Environment) -> Bool {
        !IdentityMigration.holdsLibrary(environment.currentRoot) && IdentityMigration.holdsLibrary(environment.legacyRoot)
    }

    private static func settledOutcome(_ journal: Journal, _ environment: Environment) -> Outcome {
        if isCurrentLibraryMissing(environment) { return .currentLibraryMissing }
        if let copied = journal.sourceStamp, let now = IdentityMigration.databaseStamp(environment.legacyRoot), now != copied {
            // A restored home folder or a log that was folded in changes the file and not its content.
            if let known = journal.sourceDigest, known == IdentityMigration.databaseDigest(environment.legacyRoot) {
                var same = journal
                same.sourceStamp = now
                try? write(same, environment)
                return .ready
            }
            return .earlierLibraryUsed
        }
        return .ready
    }

    /// A launch with no earlier library and no open journal leaves the disk alone.
    private static func needsJournal(_ environment: Environment) -> Bool {
        FileManager.default.fileExists(atPath: environment.journalURL.path)
            || IdentityMigration.holdsLibrary(environment.legacyRoot)
    }

    private static func settle(_ environment: Environment) throws -> Outcome {
        var journal = try readJournal(environment)
        if var done = journal, done.phase == .completed {
            // Another process finished while this one waited, or a small part is still open.
            if IdentityMigration.hasOpenCredentials(environment, done) { IdentityMigration.copyCredentials(environment, &done, allowsPrompt: false) }
            if !done.modelsDone, !isCurrentLibraryMissing(environment) { _ = IdentityMigration.settleModels(environment, &done) }
            try write(done, environment)
            return settledOutcome(done, environment)
        }
        let migration = IdentityMigration(environment: environment)
        let earlier = journal
        // A published folder that is gone again is copied anew: nothing opened it yet.
        if let open = journal, open.phase == .copying || !migration.isPublished(open) {
            journal = try migration.reconcile(open)
        }
        if journal?.phase != .published {
            guard IdentityMigration.holdsLibrary(environment.legacyRoot) else {
                // The earlier library went away before anything was published.
                try? FileManager.default.removeItem(at: environment.journalURL)
                return .ready
            }
            try migration.requireQuietSource()
            if try migration.blocksCopy(environment.currentRoot, earlier) { return .conflict }
            journal = try migration.publishLibrary(after: earlier)
        }
        guard let published = journal else { return .ready }
        return .migrated(try migration.finish(published))
    }

    // MARK: - 2.6 LOCK
    private static func withLock<Value>(_ environment: Environment, _ body: () throws -> Value) throws -> Value {
        try FileManager.default.createDirectory(at: environment.journalFolder, withIntermediateDirectories: true,
                                                attributes: [.posixPermissions: 0o700])
        let descriptor = open(environment.lockURL.path, O_CREAT | O_RDWR | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard descriptor >= 0 else {
            throw IdentityMigrationError.stopped("The lock file for the library copy cannot be opened.")
        }
        defer { close(descriptor) }
        while flock(descriptor, LOCK_EX) != 0 {
            guard errno == EINTR else { throw IdentityMigrationError.stopped("The library copy is locked by another process.") }
        }
        defer { flock(descriptor, LOCK_UN) }
        return try body()
    }
}

// MARK: - 3. LIVE ENVIRONMENT
extension IdentityBootstrap.Environment {
    /// The person's own folders, preferences and Keychain. A process outside a packaged app gets
    /// its temporary folder and empty vaults, so a test run can never reach the real library.
    public static func live(isLegacyAppRunning: @escaping () -> Bool = { false }) -> Self {
        let support = TranscriberPaths.applicationSupportRoot
        let packaged = TranscriberPaths.isPackagedProcess
        let home = packaged ? FileManager.default.homeDirectoryForCurrentUser : support.deletingLastPathComponent()
        let legacyRoot = support.appendingPathComponent(LegacyIdentityTable.supportDirectoryName, isDirectory: true)
        let currentRoot = support.appendingPathComponent("Skilled Transcriber", isDirectory: true)
        let currentVault: any CredentialVault = packaged ? KeychainCredentialVault(supportDirectory: currentRoot) : EmptyCredentialVault()
        var environment = Self(
            applicationSupport: support,
            modelRoots: [(home.appendingPathComponent(".cache/\(LegacyIdentityTable.cacheFolderName)/models"),
                          home.appendingPathComponent(".cache/transcriber/models"))],
            sharedMarkerRoots: [support.appendingPathComponent("FluidAudio/Models")],
            fileCopies: [(home.appendingPathComponent(".config/\(LegacyIdentityTable.cacheFolderName)/google-oauth.json"),
                          home.appendingPathComponent(".config/transcriber/google-oauth.json"))],
            legacyDefaults: { packaged ? UserDefaults.standard.persistentDomain(forName: LegacyIdentityTable.bundleIdentifier) ?? [:] : [:] },
            currentDefaults: { packaged ? UserDefaults.standard.persistentDomain(forName: "com.skilled.transcriber") ?? [:] : [:] },
            setDefault: { key, value in if packaged { UserDefaults.standard.set(value, forKey: key) } },
            legacyVault: { allowsPrompt in
                guard packaged else { return EmptyCredentialVault() }
                return KeychainCredentialVault(servicePrefix: LegacyIdentityTable.keychainServicePrefix,
                                               supportDirectory: legacyRoot, allowsPrompt: allowsPrompt)
            },
            currentVault: currentVault,
            oldestTokens: { packaged ? try IdentityMigration.oldestKeychainTokens() : nil },
            isLegacyAppRunning: { isLegacyAppRunning() || IdentityProcesses.isEarlierVersionRunning() },
            availableBytes: { url in
                (try? url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]))?.volumeAvailableCapacityForImportantUsage
            })
        environment.libraryWriters = IdentityProcesses.writers(below:)
        return environment
    }
}

// MARK: - 4. PROCESSES
/// What other programs do with the earlier library. Asking the kernel changes nothing, and it sees
/// a command or a script that never appears in the list of running apps.
enum IdentityProcesses {
    private static var others: [pid_t] {
        var pids = [pid_t](repeating: 0, count: Int(proc_listallpids(nil, 0)) + 64)
        let count = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        return pids.prefix(max(0, Int(count))).filter { $0 > 0 && $0 != getpid() }
    }

    static func executable(of pid: pid_t) -> String? {
        var buffer = [CChar](repeating: 0, count: Int(MAXPATHLEN) * 4)
        return proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 ? String(cString: buffer) : nil
    }

    /// The app of an earlier build, or its command, wherever it is installed and however it started.
    static func isEarlierVersionRunning() -> Bool {
        others.contains { executable(of: $0).map(isEarlierExecutable) ?? false }
    }

    static func isEarlierExecutable(_ path: String) -> Bool {
        guard path.contains(".app/Contents/MacOS/") else { return false }
        return [LegacyIdentityTable.displayName, LegacyIdentityTable.token + "-cli"].contains((path as NSString).lastPathComponent)
    }

    static func writers(below folder: URL) -> [String] {
        guard let real = realpath(folder.path, nil) else { return [] }
        defer { free(real) }
        let root = String(cString: real) + "/"
        return Set(others.filter { writes(pid: $0, below: root) }.map { executable(of: $0).map { ($0 as NSString).lastPathComponent } ?? "process \($0)" }).sorted()
    }

    private static func writes(pid: pid_t, below root: String) -> Bool {
        let size = proc_pidinfo(pid, PROC_PIDLISTFDS, 0, nil, 0)
        guard size > 0 else { return false }
        var files = [proc_fdinfo](repeating: proc_fdinfo(), count: Int(size) / MemoryLayout<proc_fdinfo>.stride + 16)
        let used = proc_pidinfo(pid, PROC_PIDLISTFDS, 0, &files, Int32(files.count * MemoryLayout<proc_fdinfo>.stride))
        for file in files.prefix(max(0, Int(used)) / MemoryLayout<proc_fdinfo>.stride) where file.proc_fdtype == UInt32(PROX_FDTYPE_VNODE) {
            var info = vnode_fdinfowithpath()
            let length = Int32(MemoryLayout<vnode_fdinfowithpath>.size)
            guard proc_pidfdinfo(pid, file.proc_fd, PROC_PIDFDVNODEPATHINFO, &info, length) == length,
                  info.pfi.fi_openflags & UInt32(FWRITE) != 0 else { continue }
            let path = withUnsafeBytes(of: &info.pvip.vip_path) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
            if path.hasPrefix(root) { return true }
        }
        return false
    }
}

private struct EmptyCredentialVault: CredentialVault {
    func read(_ account: String) throws -> Data? { nil }
    func write(_ data: Data, account: String) throws {}
    func remove(_ account: String) throws {}
}
