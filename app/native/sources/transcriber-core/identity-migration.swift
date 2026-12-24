// ───────────────────────────────────────────────────────────────
// MODULE: Identity Migration
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import Foundation
import Security

// MARK: - 2. ERRORS
public enum IdentityMigrationError: Error, LocalizedError {
    case stopped(String)
    /// A file changed while it was read. A new copy can pick the change up.
    case changing(String)
    case earlierAppRunning
    case inUse([String])
    case conflict

    public var errorDescription: String? {
        switch self {
        case .stopped(let reason): reason
        case .changing(let name): "\(name) is still being written. Close every program that uses the library, then open the app again."
        case .earlierAppRunning: "The earlier version of this app is still running."
        case .inUse(let programs): "The earlier library is still open in \(programs.joined(separator: ", "))."
        case .conflict: "Both folders hold a library."
        }
    }
}

// MARK: - 3. IDENTITY MIGRATION
/// The copy itself. It reads the earlier library, builds the new one in a private folder on the
/// same volume, checks it, and moves it into place with one rename that refuses to replace
/// anything. No step writes to, renames or deletes an original.
struct IdentityMigration {
    typealias Environment = IdentityBootstrap.Environment
    typealias Journal = IdentityBootstrap.Journal

    let environment: Environment
    private let manager = FileManager.default
    private static let stagingPrefix = ".Skilled Transcriber.copy-"
    private static let publicationMark = ".library-copy"
    /// How often a copy starts over when the earlier library changes under it.
    private static let copyAttempts = 3

    /// Entries that never travel: data of features the app no longer has, and the credential file
    /// of a removed provider. They are not staged, published or set aside.
    static var excludedNames: Set<String> {
        Set(RetiredFeatureCleanup.folderNames + ["openrouter-auth.json"])
    }

    /// Whether an entry at the top of the earlier library stays behind. The Board's copies carry
    /// numbers, so their names are recognised and not listed.
    static func isExcluded(_ name: String) -> Bool {
        excludedNames.contains(name) || RetiredFeatureCleanup.isBoardFile(name)
    }

    // MARK: - 3.1 WHAT A FOLDER HOLDS
    /// True when a folder has settings, words, recordings or a database: something worth copying.
    static func holdsLibrary(_ root: URL) -> Bool {
        let manager = FileManager.default
        let names = (try? manager.contentsOfDirectory(atPath: root.path)) ?? []
        return names.contains { name in
            ["config.json", "dictionary.json"].contains(name) || isDatabase(name)
                || (name == "meeting-recordings" && !isEmptyFolder(root.appendingPathComponent(name)))
        }
    }

    /// True when a folder holds something of the person's. Logs, an empty database and its sidecar
    /// files do not count: a test run or an interrupted first launch leaves those behind.
    static func isPopulated(_ root: URL) throws -> Bool {
        let manager = FileManager.default
        guard manager.fileExists(atPath: root.path) else { return false }
        for name in try manager.contentsOfDirectory(atPath: root.path) {
            let url = root.appendingPathComponent(name)
            if ["config.json", "dictionary.json"].contains(name) { return true }
            if ["meeting-recordings", "Models", "ModelLicenses", "quill-recovery"].contains(name), !isEmptyFolder(url) { return true }
            if name.hasSuffix("-auth.json") { return true }
            if isDatabase(name) {
                // Unreadable is not empty.
                do { if try IdentityDatabaseCopy.holdsRows(at: url) { return true } } catch let error as IdentityMigrationError {
                    guard case .stopped = error else { throw error }
                    throw IdentityMigrationError.stopped("The folder \(root.lastPathComponent) in Application Support already holds \(name), and that file cannot be read. Nothing was changed. Move that folder to another place, then open the app again.")
                }
            }
        }
        return false
    }

    static func isDatabase(_ name: String) -> Bool { name.hasSuffix(".db") || name.hasSuffix(".sqlite") }

    private static func isSidecar(_ name: String) -> Bool {
        ["-wal", "-shm", "-journal"].contains { name.hasSuffix(".db" + $0) || name.hasSuffix(".sqlite" + $0) }
    }

    private static func isEmptyFolder(_ url: URL) -> Bool {
        guard let files = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.isRegularFileKey]) else { return true }
        for case let file as URL in files where (try? file.resourceValues(forKeys: [.isRegularFileKey]))?.isRegularFile == true {
            return false
        }
        return true
    }

    // MARK: - 3.2 PUBLISH
    /// Settles an interrupted copy. A folder this copy published keeps its mark, so a crash between
    /// the rename and the journal write is told apart from a library that was there before.
    func reconcile(_ journal: Journal) throws -> Journal? {
        if isPublished(journal) {
            var published = journal
            published.phase = .published
            try IdentityBootstrap.write(published, environment)
            return published
        }
        try removeStaging(journal.staging)
        return nil
    }

    /// A current folder that holds something of the person's stops the copy. After the person asked
    /// for a second copy, what is left in a folder without a library is moved to the backups instead.
    func blocksCopy(_ root: URL, _ journal: Journal?) throws -> Bool {
        if journal?.replacesRemains == true, !Self.holdsLibrary(root) { return false }
        return try Self.isPopulated(root)
    }

    func isPublished(_ journal: Journal) -> Bool { publicationID(environment.currentRoot) == journal.id }

    /// Stops while anything can still write to the earlier library.
    func requireQuietSource() throws {
        if environment.isLegacyAppRunning() { throw IdentityMigrationError.earlierAppRunning }
        let programs = environment.libraryWriters(environment.legacyRoot)
        if !programs.isEmpty { throw IdentityMigrationError.inUse(programs) }
    }

    /// Copies the earlier library and moves the copy into place. An earlier attempt keeps what it
    /// already settled outside the folder, so a sign-out is not undone by a second copy.
    func publishLibrary(after earlier: Journal? = nil) throws -> Journal {
        let source = environment.legacyRoot
        try checkRoot(source)
        try checkSpace(source)
        var journal = Journal(phase: .copying)
        journal.staging = Self.stagingPrefix + journal.id
        journal.copiedLibrary = true
        if let earlier {
            journal.credentials = earlier.credentials
            journal.defaultsDone = earlier.defaultsDone
            journal.modelsDone = earlier.modelsDone
            journal.modelAttempts = earlier.modelAttempts
            journal.askedForKeychain = earlier.askedForKeychain
            journal.askedAccounts = earlier.askedAccounts
            journal.replacesRemains = earlier.replacesRemains
            journal.setAsideFolders = earlier.setAsideFolders
        }
        try IdentityBootstrap.write(journal, environment)
        do {
            var attempt = 1
            while try !publishOnce(&journal) {
                guard attempt < Self.copyAttempts else {
                    throw IdentityMigrationError.stopped("The earlier library kept changing during the copy, so nothing was moved in. Close every program that uses it, then open the app again.")
                }
                attempt += 1
                environment.log("the earlier library changed during the copy, so the copy starts over")
            }
        } catch {
            try? removeStaging(journal.staging)
            throw error
        }
        try environment.checkpoint("renamed")
        journal.phase = .published
        try IdentityBootstrap.write(journal, environment)
        try environment.checkpoint("published")
        return journal
    }

    /// One attempt. False means the source changed since the copy began, the last moment before the
    /// rename included, and the copy was discarded.
    private func publishOnce(_ journal: inout Journal) throws -> Bool {
        let source = environment.legacyRoot, destination = environment.currentRoot
        let staging = environment.applicationSupport.appendingPathComponent(journal.staging!, isDirectory: true)
        try requireQuietSource()
        let before = Self.sourceState(source)
        do {
            try environment.checkpoint("staging")
            try manager.createDirectory(at: staging, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
            let copied = try copyTree(from: source, to: staging)
            journal.rowCounts = copied.rows
            journal.leftBehind = copied.leftBehind
            journal.sourceStamp = Self.databaseStamp(source)
            journal.sourceDigest = Self.databaseDigest(source)
            try Data(journal.id.utf8).write(to: staging.appendingPathComponent(Self.publicationMark))
            try environment.checkpoint("staged")
        } catch {
            // A file that vanished or grew under the copy is a change, not a failure of its own.
            guard Self.sourceState(source) != before || Self.isChange(error) else { throw error }
            try removeStaging(journal.staging)
            return false
        }
        guard Self.sourceState(source) == before else {
            try removeStaging(journal.staging)
            return false
        }
        if manager.fileExists(atPath: destination.path) {
            // The copy took time, and somebody can have started to use this folder meanwhile.
            if try blocksCopy(destination, journal) { throw IdentityMigrationError.conflict }
            let target = try unusedLibraryFolder()
            // Recorded before the move, so a stop in between cannot lose the name.
            journal.setAsideFolders = (journal.setAsideFolders ?? []) + [target.lastPathComponent]
            try IdentityBootstrap.write(journal, environment)
            try manager.moveItem(at: destination, to: target)
        }
        try environment.checkpoint("publish")
        try requireQuietSource()
        guard Self.sourceState(source) == before else {
            try removeStaging(journal.staging)
            return false
        }
        guard renamex_np(staging.path, destination.path, UInt32(RENAME_EXCL)) == 0 else {
            throw IdentityMigrationError.stopped("The copied library could not be moved into place. Open the app again to retry.")
        }
        return true
    }

    private static func isChange(_ error: Error) -> Bool {
        if case .changing? = error as? IdentityMigrationError { return true }
        return false
    }

    /// Size, change time and identity of every entry the copy reads. The shared-memory file is
    /// absent because a mere reader changes it, and folder times because they follow it.
    static func sourceState(_ root: URL) -> [String: String] {
        guard let entries = FileManager.default.enumerator(atPath: root.path) else { return [:] }
        var state: [String: String] = [:]
        for case let path as String in entries {
            if isExcluded(path) {
                entries.skipDescendants()
                continue
            }
            if !path.hasSuffix("-shm") { state[path] = fileState(root.appendingPathComponent(path).path) }
        }
        return state
    }

    static func fileState(_ path: String, withIdentity: Bool = true) -> String? {
        var status = stat()
        guard lstat(path, &status) == 0 else { return nil }
        guard [S_IFREG, S_IFLNK].contains(status.st_mode & S_IFMT) else { return "\(status.st_mode & S_IFMT)" }
        return (withIdentity ? "\(status.st_ino) " : "") + "\(status.st_size) \(status.st_mtimespec.tv_sec).\(status.st_mtimespec.tv_nsec)"
    }

    /// Shows cheaply that nobody touched the earlier database since its library was copied. A file
    /// number is absent, because every file gets a new one when a home folder is restored.
    static func databaseStamp(_ root: URL) -> String? {
        let database = root.appendingPathComponent(LegacyIdentityTable.databaseName).path
        guard let main = fileState(database, withIdentity: false) else { return nil }
        return ([main] + ["-wal", "-journal"].map { fileState(database + $0, withIdentity: false) ?? "none" }).joined(separator: "|")
    }

    /// Tells whether a touched database also holds something else.
    static func databaseDigest(_ root: URL) -> String? {
        try? IdentityDatabaseCopy.contentDigest(of: root.appendingPathComponent(LegacyIdentityTable.databaseName))
    }

    /// A free dated folder for leftovers that are in the way. They are kept, never deleted.
    private func unusedLibraryFolder() throws -> URL {
        let stamp = ISO8601DateFormatter().string(from: environment.now()).replacingOccurrences(of: ":", with: "")
        try manager.createDirectory(at: environment.backupRoot, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        var target = environment.backupRoot.appendingPathComponent("Unused library \(stamp)", isDirectory: true)
        var number = 2
        while manager.fileExists(atPath: target.path) {
            target = environment.backupRoot.appendingPathComponent("Unused library \(stamp) \(number)", isDirectory: true)
            number += 1
        }
        return target
    }

    /// Only a folder this copy named itself is ever removed.
    private func removeStaging(_ name: String?) throws {
        guard let name, name.hasPrefix(Self.stagingPrefix), !name.contains("/") else { return }
        let url = environment.applicationSupport.appendingPathComponent(name, isDirectory: true)
        if manager.fileExists(atPath: url.path) { try manager.removeItem(at: url) }
    }

    private func publicationID(_ root: URL) -> String? {
        try? String(contentsOf: root.appendingPathComponent(Self.publicationMark), encoding: .utf8)
    }

    // MARK: - 3.3 CHECKS
    private func checkRoot(_ root: URL) throws {
        var status = stat()
        guard lstat(root.path, &status) == 0 else { throw IdentityMigrationError.stopped("The earlier library cannot be read.") }
        guard status.st_mode & S_IFMT == S_IFDIR else {
            throw IdentityMigrationError.stopped("The earlier library folder is a link, so it was not copied. Replace the link with the folder itself, then open the app again.")
        }
        guard status.st_uid == getuid() else {
            throw IdentityMigrationError.stopped("The earlier library folder belongs to another user, so it was not copied.")
        }
        guard let entries = manager.enumerator(at: root, includingPropertiesForKeys: [.isSymbolicLinkKey]) else { return }
        let inside = root.resolvingSymlinksInPath().path + "/"
        for case let entry as URL in entries {
            if entry.deletingLastPathComponent().standardizedFileURL == root.standardizedFileURL,
               Self.isExcluded(entry.lastPathComponent) {
                // After a file this call would skip the next folder instead, with the links in it.
                if lstat(entry.path, &status) == 0, status.st_mode & S_IFMT == S_IFDIR { entries.skipDescendants() }
                continue
            }
            guard lstat(entry.path, &status) == 0 else { continue }
            guard status.st_uid == getuid() else {
                throw IdentityMigrationError.stopped("\(entry.lastPathComponent) in the earlier library belongs to another user, so nothing was copied.")
            }
            // A link back into the earlier folder would make the new library write to the originals.
            if status.st_mode & S_IFMT == S_IFLNK, (entry.resolvingSymlinksInPath().path + "/").hasPrefix(inside) {
                throw IdentityMigrationError.stopped("\(entry.lastPathComponent) in the earlier library links back into that library, so nothing was copied.")
            }
        }
    }

    /// Copies on this volume share their blocks, so only a volume without that support needs room
    /// for a second library. Databases are always rebuilt and always need room.
    private func checkSpace(_ root: URL) throws {
        guard let available = environment.availableBytes(environment.applicationSupport) else { return }
        let shares = (try? root.resourceValues(forKeys: [.volumeSupportsFileCloningKey]))?.volumeSupportsFileCloning ?? false
        var needed: Int64 = 0
        let files = manager.enumerator(at: root, includingPropertiesForKeys: [.fileSizeKey])
        while let file = files?.nextObject() as? URL {
            guard !shares || Self.isDatabase(file.lastPathComponent) else { continue }
            needed += Int64((try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0)
        }
        // Each database exists twice while it is checked, and a margin keeps the Mac usable.
        guard available > needed * 2 + 200_000_000 else {
            let missing = ByteCountFormatter.string(fromByteCount: needed * 2 + 200_000_000 - available, countStyle: .file)
            throw IdentityMigrationError.stopped("There is not enough free space to copy the library. Free up \(missing), then open the app again.")
        }
    }

    // MARK: - 3.4 COPY
    private func copyTree(from source: URL, to staging: URL) throws -> (rows: [String: Int], leftBehind: [String]) {
        let rewrite = IdentityRewrite(from: source, to: environment.currentRoot, modelRoots: environment.modelRoots)
        var rows: [String: Int] = [:]
        var leftBehind: [String] = []
        for name in try manager.contentsOfDirectory(atPath: source.path).sorted() {
            guard !Self.isExcluded(name), !Self.isSidecar(name), name != Self.publicationMark else { continue }
            let from = source.appendingPathComponent(name)
            let to = staging.appendingPathComponent(LegacyIdentityTable.currentFileName(name))
            var status = stat()
            guard lstat(from.path, &status) == 0 else {
                throw IdentityMigrationError.changing(name)
            }
            // A socket or pipe belongs to a running process and has no content to keep.
            guard [S_IFREG, S_IFDIR, S_IFLNK].contains(status.st_mode & S_IFMT) else { continue }
            guard !manager.fileExists(atPath: to.path) else {
                throw IdentityMigrationError.stopped("Two entries of the earlier library would share the name \(to.lastPathComponent).")
            }
            try environment.checkpoint("copy \(name)")
            let isFile = status.st_mode & S_IFMT == S_IFREG
            if name == LegacyIdentityTable.databaseName, isFile {
                rows = try IdentityDatabaseCopy.copy(from: from, to: to, work: staging, rewrite: rewrite)
            } else if isFile, try Self.isDatabase(name) || Self.isRetiredBackup(from) {
                if try !copySecondaryDatabase(from: from, to: to, work: staging, rewrite) { leftBehind.append(name) }
            } else {
                try manager.copyItem(at: from, to: to)
                if isFile, name.hasSuffix(".json"), !name.hasPrefix("config-backup") { try rewrite.rewriteFile(at: to) }
                if status.st_mode & S_IFMT == S_IFDIR {
                    leftBehind += try cleanNestedDatabases(in: to, copiedFrom: from, work: staging, rewrite).map { name + "/" + $0 }
                    try renameContents(of: to, rewrite)
                }
            }
        }
        return (rows, leftBehind)
    }

    /// A database under a name of its own, such as a dated backup, that holds data of a removed feature.
    private static func isRetiredBackup(_ url: URL) throws -> Bool {
        try IdentityDatabaseCopy.hasDatabaseHeader(url) && IdentityDatabaseCopy.namesRetiredTable(url)
    }

    /// Copies a database beside the library's own one. A damaged one is still the person's file, so it
    /// travels as it is and blocks nothing. Only a damaged one that names a removed feature stays
    /// behind, because its tables cannot be taken out. False means it stayed.
    private func copySecondaryDatabase(from: URL, to: URL, work: URL, _ rewrite: IdentityRewrite) throws -> Bool {
        do {
            _ = try IdentityDatabaseCopy.copy(from: from, to: to, work: work, rewrite: rewrite)
            return true
        } catch {
            if Self.isChange(error) { throw error }
        }
        for suffix in ["", "-wal", "-journal"] where manager.fileExists(atPath: to.path + suffix) {
            try manager.removeItem(atPath: to.path + suffix)
        }
        guard try !IdentityDatabaseCopy.namesRetiredTable(from) else {
            environment.log("\(to.lastPathComponent) is damaged and holds data of a removed feature, so it was not copied")
            return false
        }
        for suffix in ["", "-wal", "-journal"] where manager.fileExists(atPath: from.path + suffix) {
            try manager.copyItem(atPath: from.path + suffix, toPath: to.path + suffix)
        }
        environment.log("\(to.lastPathComponent) is damaged and was copied byte for byte")
        return true
    }

    /// Takes data of removed features out of databases deeper in a copied folder. Returns those that
    /// had to stay behind. Every other file keeps its bytes.
    private func cleanNestedDatabases(in folder: URL, copiedFrom source: URL, work: URL, _ rewrite: IdentityRewrite) throws -> [String] {
        guard let entries = manager.enumerator(atPath: source.path) else { return [] }
        var leftBehind: [String] = []
        for case let path as String in entries {
            let from = source.appendingPathComponent(path), to = folder.appendingPathComponent(path)
            var status = stat()
            guard lstat(from.path, &status) == 0, status.st_mode & S_IFMT == S_IFREG else { continue }
            guard try Self.isRetiredBackup(from) || (Self.isDatabase(path) && IdentityDatabaseCopy.namesRetiredTable(from)) else { continue }
            for suffix in ["", "-wal", "-shm", "-journal"] where manager.fileExists(atPath: to.path + suffix) {
                try manager.removeItem(atPath: to.path + suffix)
            }
            if try !copySecondaryDatabase(from: from, to: to, work: work, rewrite) { leftBehind.append(path) }
        }
        return leftBehind
    }

    /// Gives markers and files inside a copied folder their current names and values.
    /// A limit skips the large tokenizer files of a model, which hold no path and no id of ours.
    private func renameContents(of folder: URL, _ rewrite: IdentityRewrite, largestFile: Int = .max) throws {
        guard let entries = manager.enumerator(at: folder, includingPropertiesForKeys: [.isDirectoryKey]) else { return }
        // Deepest first, so a renamed folder never hides an entry that still has to change.
        for case let entry as URL in Array(entries).reversed() {
            let name = entry.lastPathComponent
            let current = LegacyIdentityTable.currentFileName(name)
            var url = entry
            if current != name {
                url = entry.deletingLastPathComponent().appendingPathComponent(current)
                if !manager.fileExists(atPath: url.path) { try manager.moveItem(at: entry, to: url) }
            }
            var status = stat()
            if name.hasSuffix(".json"), lstat(url.path, &status) == 0, status.st_mode & S_IFMT == S_IFREG, status.st_size <= largestFile {
                try rewrite.rewriteFile(at: url)
            }
        }
    }

    // MARK: - 3.5 FINISH
    /// Preferences, credentials and models. Each step records its result, so a restart repeats only
    /// what is still open.
    func finish(_ published: Journal) throws -> IdentityBootstrap.Summary {
        var journal = published
        var summary = IdentityBootstrap.Summary()
        try verifyPublished(journal)
        if !journal.defaultsDone {
            try environment.checkpoint("defaults")
            summary.defaults = copyDefaults()
            journal.defaultsDone = true
            try IdentityBootstrap.write(journal, environment)
        }
        try environment.checkpoint("credentials")
        Self.copyCredentials(environment, &journal, allowsPrompt: false)
        try IdentityBootstrap.write(journal, environment)
        try environment.checkpoint("models")
        if !journal.modelsDone { summary.failedModels = Self.settleModels(environment, &journal) }
        journal.phase = .completed
        try IdentityBootstrap.write(journal, environment)
        try? manager.removeItem(at: environment.currentRoot.appendingPathComponent(Self.publicationMark))
        summary.lockedAccounts = journal.credentials.filter { $0.value == .locked }.keys.sorted()
        summary.leftBehind = journal.leftBehind ?? []
        if journal.replacesRemains == true {
            // A name whose move never happened has no folder to point at.
            summary.setAside = Set(journal.setAsideFolders ?? []).sorted().filter {
                manager.fileExists(atPath: environment.backupRoot.appendingPathComponent($0).path)
            }
        }
        summary.files = ((try? manager.contentsOfDirectory(atPath: environment.currentRoot.path)) ?? []).count
        summary.databases = journal.rowCounts.isEmpty ? 0 : 1
        environment.log("library copied, \(summary.files) entries, \(summary.defaults) preferences, \(summary.lockedAccounts.count) sign-ins need permission")
        return summary
    }

    /// Reads the published database back and compares it with the counts taken from the original.
    private func verifyPublished(_ journal: Journal) throws {
        guard !journal.rowCounts.isEmpty else { return }
        let database = environment.currentRoot.appendingPathComponent(LegacyIdentityTable.currentFileName(LegacyIdentityTable.databaseName))
        let counts = try IdentityDatabaseCopy.rowCounts(at: database)
        for (table, count) in journal.rowCounts where counts[table, default: 0] < count {
            throw IdentityMigrationError.stopped("The copied library holds fewer \(table) rows than the original. The original is untouched. Move the folder \(environment.currentRoot.lastPathComponent) out of Application Support, then open the app again to copy it once more.")
        }
    }

    // MARK: - 3.6 PREFERENCES
    /// Preferences that travel. Sync state, permission requests, failed attempts and window state
    /// that belongs to macOS are absent on purpose.
    static let unchangedDefaults: Set<String> = [
        "dashboard.sidebar.order.v1", "dashboard.zoom.v1", "meetings_column_hidden", "meetings_column_width",
        "meetings.folderBrowser.v1", "meetings.folderBrowser.v1.responsive", "chat.window.frame.v1",
        "cotypistPreviousInputSourceID", "post_install_checker_kept_dmg_paths", "settings.window.tab.v1",
        "featureTour.lastLaunchedVersion", "calendarAccounts.v1", "microsoftCalendarClientID",
        "dictationFormatting.dismissedSuggestions", "overlayArtworkQuality", "overlayTheme", "overlayThemeLibrary",
        "sound", "soundVolume", "pauseMusic", "customSoundPath", "customSoundName", "spotifyLink", "myWidgets",
        "weatherCity", "weatherLookupAllowed", "spotifyClientID", "call_end_class_override",
        "bodhanWeightPrecision", "bodhanDecoderRuntime", "connectorThemeLibrarySync",
    ]

    static func currentDefaultsKey(_ key: String) -> String? {
        if let renamed = LegacyIdentityTable.defaultsKeyMap[key] { return renamed }
        if key.hasPrefix(LegacyIdentityTable.tableSortPrefix) {
            return "transcriber.tableSort." + key.dropFirst(LegacyIdentityTable.tableSortPrefix.count)
        }
        if key.hasPrefix("calendarAccountWriteConsent.") || key.hasPrefix("featureDiscovery.") { return key }
        return unchangedDefaults.contains(key) ? key : nil
    }

    private func copyDefaults() -> Int {
        let present = environment.currentDefaults()
        let rewrite = IdentityRewrite(from: environment.legacyRoot, to: environment.currentRoot, modelRoots: environment.modelRoots)
        var copied = 0
        for (key, value) in environment.legacyDefaults() {
            guard let current = Self.currentDefaultsKey(key), present[current] == nil else { continue }
            environment.setDefault(current, rewrite.rewritePreference(value))
            copied += 1
        }
        return copied
    }

    // MARK: - 3.7 CREDENTIALS
    static let credentialAccounts = [ConfigCredentials.account, "chatgpt-auth", "google-calendar-auth"]

    /// The fixed sign-ins, and one for each Microsoft calendar in the account list. That list travels
    /// with the preferences, so without its sign-ins it would show accounts that cannot be read.
    static func credentialAccounts(_ environment: Environment) -> [String] {
        struct Account: Decodable { let id: String; let provider: String }
        let stored = environment.currentDefaults()["calendarAccounts.v1"] as? Data
        let accounts = stored.flatMap { try? JSONDecoder().decode([Account].self, from: $0) } ?? []
        return credentialAccounts + accounts.filter { $0.provider == "microsoft" }.map { MicrosoftCalendarCredential.account(for: $0.id) }
    }

    /// True when a sign-in is still to be copied: macOS refused it before, or the copy was made by a
    /// build that did not know its kind. A person who kept the current library has an empty record,
    /// and nothing of the earlier one follows then.
    static func hasOpenCredentials(_ environment: Environment, _ journal: Journal) -> Bool {
        guard !journal.credentials.isEmpty else { return false }
        return journal.credentials.values.contains(.locked)
            || credentialAccounts(environment).contains { !credentialAccounts.contains($0) && journal.credentials[$0] == nil }
    }

    /// Copies each sign-in into the current vault. One already there wins, a removed one stays
    /// removed, and an item macOS refuses to open is recorded as locked, never as missing. With
    /// `only`, the other accounts stay as they are.
    static func copyCredentials(_ environment: Environment, _ journal: inout Journal, allowsPrompt: Bool, only: [String]? = nil) {
        let legacy = environment.legacyVault(allowsPrompt)
        for account in credentialAccounts(environment) where only?.contains(account) != false {
            if let state = journal.credentials[account], state != .locked { continue }
            do {
                if try environment.currentVault.read(account) != nil {
                    journal.credentials[account] = .kept
                    continue
                }
                var data = try legacy.read(account)
                if data == nil, account == "chatgpt-auth" { data = try environment.oldestTokens() }
                guard let data else {
                    journal.credentials[account] = .missing
                    continue
                }
                // The write reads the item back and compares it.
                try environment.currentVault.write(data, account: account)
                journal.credentials[account] = .copied
            } catch {
                journal.credentials[account] = .locked
                environment.log("the sign-in \(account) could not be copied yet")
            }
        }
    }

    /// The token items of the oldest builds, as the one record the current vault stores.
    static func oldestKeychainTokens() throws -> Data? {
        func read(_ account: String) throws -> String? {
            let query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: LegacyIdentityTable.chatGPTKeychainService,
                kSecAttrAccount as String: account,
                kSecUseAuthenticationUI as String: kSecUseAuthenticationUIFail,
                kSecUseDataProtectionKeychain as String: true,
                kSecReturnData as String: true,
                kSecMatchLimit as String: kSecMatchLimitOne,
            ]
            var result: AnyObject?
            let status = SecItemCopyMatching(query as CFDictionary, &result)
            // A build without the entitlement for that keychain cannot have written to it either.
            if status == errSecItemNotFound || status == errSecMissingEntitlement { return nil }
            guard status == errSecSuccess, let data = result as? Data else { throw CredentialVaultError.unavailable }
            return String(data: data, encoding: .utf8)
        }
        guard let access = try read("access_token"), !access.isEmpty else { return nil }
        return try JSONSerialization.data(withJSONObject: [
            "access_token": access,
            "refresh_token": read("refresh_token") ?? "",
            "expires_at": read("expires_at") ?? "0",
            "account_id": read("account_id") ?? "",
        ])
    }

    // MARK: - 3.8 MODELS
    /// How many launches try to copy a model that fails before the app leaves it to a download.
    static let modelAttempts = 3

    /// Folders that group models, and how many levels of grouping lie below their name.
    private static let modelGroups = ["mlx-speech": 1, "mlx-evaluation": 1, "typeahead": 2]

    /// Copies what is still missing and records it. Returns the names that failed.
    static func settleModels(_ environment: Environment, _ journal: inout Journal) -> [String] {
        let failed = copyModels(environment)
        journal.modelAttempts = (journal.modelAttempts ?? 0) + 1
        journal.modelsDone = failed.isEmpty || journal.modelAttempts! >= modelAttempts
        return failed
    }

    /// Downloaded models, so nothing has to download again. A model that already exists keeps its
    /// content. Each one stands alone: a failure is named, holds nothing else back and leaves that
    /// model to a later launch.
    static func copyModels(_ environment: Environment) -> [String] {
        let manager = FileManager.default
        var failed: [String] = []
        func attempt(_ name: String, _ body: () throws -> Void) {
            do { try body() } catch {
                failed.append(name)
                environment.log("\(name) was not copied: \(error.localizedDescription)")
            }
        }
        // The small settings file comes first, so a full disk cannot keep it from arriving.
        for (source, destination) in environment.fileCopies
            where manager.fileExists(atPath: source.path) && !manager.fileExists(atPath: destination.path) {
            attempt(source.lastPathComponent) {
                try manager.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true,
                                            attributes: [.posixPermissions: 0o700])
                try manager.copyItem(at: source, to: destination)
            }
        }
        for root in environment.sharedMarkerRoots {
            attempt(root.lastPathComponent) { try addMarkers(in: root, environment) }
        }
        func copyEntries(of source: URL, to destination: URL, groupLevels: Int?) throws {
            for name in try manager.contentsOfDirectory(atPath: source.path).sorted() {
                // Locks and half-finished swaps describe a running process, not a model.
                guard name != ".locks", !name.contains(LegacyIdentityTable.token + "-mirror-fallback-") else { continue }
                let from = source.appendingPathComponent(name)
                // A model the app no longer has stays with the earlier library.
                guard !RetiredFeatureCleanup.holdsRetiredModel(from, record: "." + LegacyIdentityTable.token + "-cleanup-release.json") else { continue }
                let to = destination.appendingPathComponent(LegacyIdentityTable.currentFileName(name))
                let levels = groupLevels.map { $0 - 1 } ?? modelGroups[name] ?? 0
                if levels > 0, isFolder(from), isFolder(to) {
                    attempt(name) { try copyEntries(of: from, to: to, groupLevels: levels) }
                } else {
                    attempt(name) { try copyModel(from, to: to, environment) }
                }
            }
        }
        for (source, destination) in environment.modelRoots where manager.fileExists(atPath: source.path) {
            attempt(source.lastPathComponent) {
                try manager.createDirectory(at: destination, withIntermediateDirectories: true)
                try copyEntries(of: source, to: destination, groupLevels: nil)
            }
        }
        return failed
    }

    private static func isFolder(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true
    }

    private static func copyModel(_ from: URL, to: URL, _ environment: Environment) throws {
        let manager = FileManager.default
        let folder = to.deletingLastPathComponent()
        if manager.fileExists(atPath: to.path) {
            // An empty folder is no model. A development run can leave one behind.
            guard isFolder(to), isEmptyFolder(to) else { return }
            try manager.removeItem(at: to)
        }
        let shares = (try? from.resourceValues(forKeys: [.volumeSupportsFileCloningKey]))?.volumeSupportsFileCloning ?? false
        if !shares, let available = environment.availableBytes(folder), available < folderSize(from) + 200_000_000 {
            throw IdentityMigrationError.stopped("There is not enough free space to copy it.")
        }
        // A partial copy stays under a name no model store reads.
        let partial = folder.appendingPathComponent(".copy-\(UUID().uuidString)")
        defer { try? manager.removeItem(at: partial) }
        try manager.copyItem(at: from, to: partial)
        if isFolder(partial) {
            let rewrite = IdentityRewrite(from: environment.legacyRoot, to: environment.currentRoot, modelRoots: environment.modelRoots)
            try IdentityMigration(environment: environment).renameContents(of: partial, rewrite, largestFile: 5_000_000)
        }
        try manager.moveItem(at: partial, to: to)
    }

    /// Shared model folders stay where they are. The marker that proves a complete download gets a
    /// twin under its current name beside the original.
    private static func addMarkers(in root: URL, _ environment: Environment) throws {
        let manager = FileManager.default
        guard manager.fileExists(atPath: root.path),
              let entries = manager.enumerator(at: root, includingPropertiesForKeys: nil) else { return }
        let rewrite = IdentityRewrite(from: environment.legacyRoot, to: environment.currentRoot, modelRoots: environment.modelRoots)
        for case let entry as URL in entries where entry.lastPathComponent.hasPrefix("." + LegacyIdentityTable.token + "-") {
            let twin = entry.deletingLastPathComponent().appendingPathComponent(LegacyIdentityTable.currentFileName(entry.lastPathComponent))
            guard entry.pathExtension == "json", !manager.fileExists(atPath: twin.path) else { continue }
            try manager.copyItem(at: entry, to: twin)
            try rewrite.rewriteFile(at: twin)
        }
    }

    private static func folderSize(_ url: URL) -> Int64 {
        var size: Int64 = 0
        let files = FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey])
        while let file = files?.nextObject() as? URL {
            size += Int64((try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0)
        }
        return size
    }
}

// MARK: - 4. IDENTITY REWRITE
/// Changes owned values inside copied records: stored ids and formats, and paths into the folders
/// that were copied. It replaces whole quoted values in the text, so every other byte, unknown
/// keys and the person's own words stay as they were.
struct IdentityRewrite {
    let values: [(String, String)]
    let paths: [(String, String)]

    init(from legacy: URL, to current: URL, modelRoots: [(source: URL, destination: URL)]) {
        values = (Array(LegacyIdentityTable.valueMap) + Array(LegacyIdentityTable.modelIDMap)).sorted { $0.key < $1.key }
        paths = [(legacy.path, current.path)] + modelRoots.map { ($0.source.path, $0.destination.path) }
    }

    func rewrite(_ text: String) -> String {
        guard text.range(of: LegacyIdentityTable.token, options: .caseInsensitive) != nil
            || text.contains(LegacyIdentityTable.modelOwners[1]) else { return text }
        var result = text
        for (old, new) in values {
            for (from, to) in Self.quotedForms(old, new) { result = result.replacingOccurrences(of: from, with: to) }
        }
        let icon = "(\"menu_bar_icon\"\\s*:\\s*\")\(NSRegularExpression.escapedPattern(for: LegacyIdentityTable.token))\""
        result = result.replacingOccurrences(of: icon, with: "$1transcriber\"", options: .regularExpression)
        for (old, _) in paths {
            for slash in ["/", "\\/"] {
                let root = NSRegularExpression.escapedPattern(for: old.replacingOccurrences(of: "/", with: slash))
                let rest = NSRegularExpression.escapedPattern(for: slash)
                guard let quoted = try? NSRegularExpression(pattern: "(?<=\")\(root)(?:\(rest)(?:[^\"\\\\]|\\\\.)*)?(?=\")") else { continue }
                for match in quoted.matches(in: result, range: NSRange(result.startIndex..., in: result)).reversed() {
                    guard let range = Range(match.range, in: result),
                          let current = currentPath(result[range].replacingOccurrences(of: slash, with: "/")) else { continue }
                    result.replaceSubrange(range, with: current.replacingOccurrences(of: "/", with: slash))
                }
            }
        }
        return result
    }

    /// JSON may write a slash plain or escaped.
    private static func quotedForms(_ old: String, _ new: String) -> [(String, String)] {
        let plain = ("\"\(old)\"", "\"\(new)\"")
        guard old.contains("/") else { return [plain] }
        return [plain, ("\"\(old.replacingOccurrences(of: "/", with: "\\/"))\"", "\"\(new.replacingOccurrences(of: "/", with: "\\/"))\"")]
    }

    func rewriteFile(at url: URL) throws {
        let data = try Data(contentsOf: url)
        guard let text = String(data: data, encoding: .utf8) else { return }
        let result = rewrite(text)
        guard result != text else { return }
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        try Data(result.utf8).write(to: url, options: .atomic)
        var kept: [FileAttributeKey: Any] = [:]
        for key in [FileAttributeKey.posixPermissions, .modificationDate] { kept[key] = attributes[key] }
        try FileManager.default.setAttributes(kept, ofItemAtPath: url.path)
    }

    /// A stored path or id that is a whole column value.
    func rewriteValue(_ value: String) -> String {
        currentPath(value) ?? values.first { $0.0 == value }?.1 ?? value
    }

    /// Where the copy keeps the file a stored path names. The copy renames entries as well as the
    /// folder, so each part of the path takes its current name.
    private func currentPath(_ stored: String) -> String? {
        for (old, new) in paths where stored == old || stored.hasPrefix(old + "/") {
            let parts = stored.dropFirst(old.count).components(separatedBy: "/")
            return new + parts.map(LegacyIdentityTable.currentFileName).joined(separator: "/")
        }
        return nil
    }

    /// A preference can be a path, a list of them or a record encoded as JSON.
    func rewritePreference(_ value: Any) -> Any {
        switch value {
        case let text as String: rewriteValue(text)
        case let list as [Any]: list.map(rewritePreference)
        case let record as [String: Any]: record.mapValues(rewritePreference)
        case let data as Data: String(data: data, encoding: .utf8).map { Data(rewrite($0).utf8) } ?? data
        default: value
        }
    }
}
