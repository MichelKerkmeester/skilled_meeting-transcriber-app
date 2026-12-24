// ───────────────────────────────────────────────────────────────
// MODULE: Meeting Markdown Auto Exporter
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import CryptoKit
import Foundation
import TranscriberCore
import Darwin
import os

extension MeetingExportContent: Codable {}

/// One exported file as the index remembers it. The entry keeps file identity only,
/// never a title or meeting text, so a later export can recognise the file this tool
/// wrote and leave it alone once anything about it changed. A Markdown entry also has a
/// hash of the text and the start of the meeting, because the notes export script moves
/// or replaces a file only when both prove whose export it is.
struct ExportIndexEntry: Codable, Equatable {
    var path: String
    var kind: MeetingExportContent?
    var size: UInt64?
    var modified: Double?
    var sha256: String?
    var start: String?
    /// The hashes of the versions the app itself wrote over, so one that is put back later
    /// is never taken for the last one.
    var earlier: [String]?
    /// Set once another entry names the same file. The hash still tells the notes export
    /// script what was written last, but the file is no longer this entry's to replace.
    var retired: Bool?

    private enum CodingKeys: String, CodingKey {
        case path
        case kind
        case size
        case modified
        case sha256
        case start
        case earlier
        case retired
    }

    init(
        path: String,
        kind: MeetingExportContent? = nil,
        size: UInt64? = nil,
        modified: Double? = nil,
        sha256: String? = nil,
        start: String? = nil
    ) {
        self.path = path
        self.kind = kind
        self.size = size
        self.modified = modified
        self.sha256 = sha256
        self.start = start
    }

    /// Indexes written before an entry carried a kind stored the bare path string, so
    /// a single string value still decodes as a path with nothing recorded about the
    /// file beyond its name.
    init(from decoder: Decoder) throws {
        if let single = try? decoder.singleValueContainer(), let path = try? single.decode(String.self) {
            self.init(path: path)
            return
        }
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            path: try container.decode(String.self, forKey: .path),
            kind: try container.decodeIfPresent(MeetingExportContent.self, forKey: .kind),
            size: try container.decodeIfPresent(UInt64.self, forKey: .size),
            modified: try container.decodeIfPresent(Double.self, forKey: .modified),
            sha256: try container.decodeIfPresent(String.self, forKey: .sha256),
            start: try container.decodeIfPresent(String.self, forKey: .start)
        )
        earlier = try container.decodeIfPresent([String].self, forKey: .earlier)
        retired = try container.decodeIfPresent(Bool.self, forKey: .retired)
    }
}

/// Automatically writes completed meeting exports to a
/// user-configured folder. Mirrors the meeting-hook dispatch pattern by
/// dispatching export work away from the meeting persistence path.
protocol MeetingMarkdownAutoExporting {
    func exportIfConfigured(meeting: MeetingRecord, config: AppConfig)
    func exportIfConfigured(meeting: MeetingRecord, config: AppConfig, speakerNames: [String: String])
    func recordMeetingLookupFailure(meetingID: Int64, error: Error?)
}

extension MeetingMarkdownAutoExporting {
    /// A conformer that takes no names exports the generic labels.
    func exportIfConfigured(meeting: MeetingRecord, config: AppConfig, speakerNames: [String: String]) {
        exportIfConfigured(meeting: meeting, config: config)
    }
}

final class MeetingMarkdownAutoExporter: MeetingMarkdownAutoExporting {
    private static let logger = Logger(subsystem: "com.skilled.transcriber.native", category: "MarkdownAutoExport")
    private static let maxLogBytes: UInt64 = 1_048_576

    private let supportDirectory: URL
    private let fileManager: FileManager
    private let logQueue = DispatchQueue(label: "com.skilled.transcriber.native.markdown-auto-export-log")
    private let indexQueue = DispatchQueue(label: "com.skilled.transcriber.native.markdown-auto-export-index")
    private let dateProvider: () -> Date
    private let lastExportLock = NSLock()
    private var lastExport: Task<Void, Never>?

    init(
        supportDirectory: URL = AppIdentity.supportDirectoryURL,
        fileManager: FileManager = .default,
        dateProvider: @escaping () -> Date = Date.init
    ) {
        self.supportDirectory = supportDirectory
        self.fileManager = fileManager
        self.dateProvider = dateProvider
    }

    var logURL: URL {
        supportDirectory.appendingPathComponent("meeting-markdown-export.log")
    }

    var indexURL: URL {
        supportDirectory.appendingPathComponent("meeting-markdown-export-index.json")
    }

    func exportIfConfigured(meeting: MeetingRecord, config: AppConfig) {
        exportIfConfigured(meeting: meeting, config: config, speakerNames: [:])
    }

    func exportIfConfigured(meeting: MeetingRecord, config: AppConfig, speakerNames: [String: String]) {
        guard config.autoExportMarkdownEnabled else { return }
        lastExportLock.lock()
        defer { lastExportLock.unlock() }
        let earlier = lastExport
        // One after the other, so a slow export of the first text never lands over a newer one.
        lastExport = Task.detached(priority: .utility) { [self] in
            await earlier?.value
            await performExport(meeting: meeting, config: config, speakerNames: speakerNames)
        }
    }

    func recordMeetingLookupFailure(meetingID: Int64, error: Error?) {
        if let error {
            writeLog("export failed: could not load persisted meeting id=\(meetingID) error=\(error.localizedDescription)")
        } else {
            writeLog("export failed: persisted meeting not found id=\(meetingID)")
        }
    }

    /// Builds the export payloads and writes them to disk. Returns the written URLs on
    /// success (exposed for testing); logs and returns nil on any failure.
    @discardableResult
    func performExport(meeting: MeetingRecord, config: AppConfig, speakerNames: [String: String] = [:]) async -> [URL]? {
        let trimmedFolder = config.autoExportMarkdownFolderPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedFolder.isEmpty else {
            writeLog("skipped: auto-export enabled but no destination folder configured")
            return nil
        }
        guard NSString(string: trimmedFolder).isAbsolutePath else {
            writeLog("skipped: destination folder must be an absolute path path=\(trimmedFolder)")
            return nil
        }

        let folderURL = URL(fileURLWithPath: trimmedFolder, isDirectory: true)
        do {
            try fileManager.createDirectory(at: folderURL, withIntermediateDirectories: true)
        } catch {
            writeLog("export failed: could not create destination folder path=\(folderURL.path) error=\(error.localizedDescription)")
            return nil
        }

        let content = config.resolvedAutoExportMarkdownContent
        let fileFormat = config.resolvedAutoExportFileFormat
        let markdown = MeetingExporter.buildMarkdown(meeting: meeting, content: content, speakerNames: speakerNames)
        var writtenURLs: [URL] = []

        if fileFormat.includesMarkdown {
            do {
                let destinationURL = try writeMarkdown(markdown, in: folderURL, meeting: meeting, content: content)
                writtenURLs.append(destinationURL)
            } catch {
                writeLog("export failed: id=\(meeting.id) format=markdown error=\(error.localizedDescription)")
            }
        }

        if fileFormat.includesPDF {
            do {
                let destinationURL = try await writePDF(markdown, in: folderURL, meeting: meeting, content: content)
                writtenURLs.append(destinationURL)
            } catch {
                writeLog("export failed: id=\(meeting.id) format=pdf error=\(error.localizedDescription)")
            }
        }

        guard !writtenURLs.isEmpty else {
            return nil
        }

        let paths = writtenURLs.map(\.path).joined(separator: ", ")
        writeLog("exported: id=\(meeting.id) paths=\(paths)")
        return writtenURLs
    }

    // MARK: - 1. FILENAME

    private func writeMarkdown(
        _ markdown: String,
        in folder: URL,
        meeting: MeetingRecord,
        content: MeetingExportContent
    ) throws -> URL {
        let data = Data(markdown.utf8)
        return try place(.bytes(data), in: folder, meeting: meeting, content: content, fileExtension: "md")
    }

    private func writePDF(
        _ markdown: String,
        in folder: URL,
        meeting: MeetingRecord,
        content: MeetingExportContent
    ) async throws -> URL {
        // The PDF is rendered beside its destination so the finished file can be moved
        // into place on the same volume instead of being read back into memory.
        let temporaryFile = folder.appendingPathComponent(".transcriber-export-\(UUID().uuidString).pdf.partial")
        defer { try? fileManager.removeItem(at: temporaryFile) }

        try await MainActor.run {
            let attributed = MeetingExporter.buildAttributedString(from: markdown)
            try MeetingExporter.writePDF(attributed: attributed, to: temporaryFile)
        }

        return try place(.file(temporaryFile), in: folder, meeting: meeting, content: content, fileExtension: "pdf")
    }

    /// Where the bytes of one export come from. Markdown is written straight to its
    /// destination, while a rendered PDF arrives as a file so its bytes never have to
    /// be held in memory.
    private enum ExportSource {
        case bytes(Data)
        case file(URL)
    }

    // MARK: - 2. DESTINATION

    /// Writes one export into the destination folder and returns its URL. A meeting
    /// that was exported before replaces its own earlier file so resuming a meeting
    /// does not leave a numbered copy behind. Every other case keeps the no-overwrite
    /// rule, so a file the operator owns is never replaced by another meeting, by a
    /// different kind of content, or by an export after the operator edited, moved or
    /// replaced that file. An export without a summary has an entry of its own beside the
    /// summary's, so it only ever replaces a page like itself. A summary replaces the
    /// earlier summary, or the page when there is no earlier summary it may replace.
    private func place(
        _ source: ExportSource,
        in folder: URL,
        meeting: MeetingRecord,
        content: MeetingExportContent,
        fileExtension: String
    ) throws -> URL {
        return try indexQueue.sync {
            let summaryKey = "\(meeting.id).\(fileExtension)"
            let pageKey = "\(meeting.id).page.\(fileExtension)"
            let lacksSummary = MeetingExporter.lacksSummary(meeting: meeting, content: content)
            let key = lacksSummary ? pageKey : summaryKey
            let baseName = baseFilename(meeting: meeting, content: content, fileExtension: fileExtension)
            var index = loadIndex()

            // The hash is of the bytes in hand and not of the file, which somebody can have edited by then.
            func written(at path: String, over replaced: ExportIndexEntry? = nil) -> ExportIndexEntry {
                var entry = fingerprintedEntry(path: path, kind: content)
                if case .bytes(let data) = source {
                    let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
                    entry.sha256 = digest
                    entry.start = meeting.startTime
                    // An id can be given out again, and the start tells the two meetings apart.
                    let own = [index[key], replaced].compactMap { $0 }.filter { $0.start == meeting.startTime }
                    var earlier = Set(own.flatMap { $0.earlier ?? [] })
                    if let last = replaced?.sha256, replaced?.start == meeting.startTime { earlier.insert(last) }
                    earlier.remove(digest)
                    entry.earlier = earlier.isEmpty ? nil : earlier.sorted()
                }
                return entry
            }

            var replaceFailure: (key: String, path: String, message: String)?
            for earlier in lacksSummary ? [pageKey] : [summaryKey, pageKey] {
                guard let entry = index[earlier], canReplace(entry, content: content, in: folder) else { continue }
                do {
                    if try replaceFile(at: URL(fileURLWithPath: entry.path), with: source, entry: entry, in: folder) {
                        let replacement = written(at: entry.path, over: entry)
                        // The page is gone, and its entry with it.
                        if earlier != key { index.removeValue(forKey: earlier) }
                        record(index: &index, key: key, entry: replacement)
                        saveIndex(index)
                        writeLog("replaced: id=\(meeting.id) path=\(entry.path)")
                        return URL(fileURLWithPath: entry.path)
                    }
                } catch {
                    replaceFailure = (earlier, entry.path, error.localizedDescription)
                    break
                }
            }

            let destination = try claimName(for: source, in: folder, baseName: baseName, fileExtension: fileExtension)
            if let replaceFailure {
                writeLog("replace failed: id=\(meeting.id) old=\(replaceFailure.path) new=\(destination.path) error=\(replaceFailure.message)")
            }
            // After a failed replace the old entry stays put so the next export retries the
            // file the operator still holds, while this export survives as a numbered copy.
            if replaceFailure?.key != key {
                let entry = written(at: destination.path)
                record(index: &index, key: key, entry: entry)
                saveIndex(index)
            }
            return destination
        }
    }

    /// True only when the indexed entry was written for the same kind of content and
    /// the file it names is still exactly the file this tool wrote. An entry without a
    /// kind predates kind tracking and is never replaceable.
    private func canReplace(
        _ entry: ExportIndexEntry,
        content: MeetingExportContent,
        in folder: URL
    ) -> Bool {
        guard entry.retired != true else { return false }
        guard let kind = entry.kind, kind == content else { return false }
        return matchesRecordedFile(entry, in: folder)
    }

    /// True only when the entry names a regular file directly inside the folder
    /// receiving this export and that file still carries the size and modification
    /// date recorded for it. An operator edit, a moved original, or another file that
    /// took over the name all fail the check, which keeps the no-overwrite rule.
    private func matchesRecordedFile(_ entry: ExportIndexEntry, in folder: URL) -> Bool {
        let parent = URL(fileURLWithPath: entry.path).deletingLastPathComponent().standardizedFileURL.path
        guard parent == folder.standardizedFileURL.path else { return false }
        guard let size = entry.size, let modified = entry.modified else { return false }
        guard let attributes = try? fileManager.attributesOfItem(atPath: entry.path) else { return false }
        guard (attributes[.type] as? FileAttributeType) == .typeRegular else { return false }
        guard (attributes[.size] as? NSNumber)?.uint64Value == size else { return false }
        guard (attributes[.modificationDate] as? Date)?.timeIntervalSince1970 == modified else { return false }
        return true
    }

    /// The entry for a file just written, carrying the size and modification time read
    /// back from disk so a later export can prove nobody touched the file since.
    private func fingerprintedEntry(path: String, kind: MeetingExportContent) -> ExportIndexEntry {
        guard let attributes = try? fileManager.attributesOfItem(atPath: path),
              let size = (attributes[.size] as? NSNumber)?.uint64Value,
              let modified = (attributes[.modificationDate] as? Date)?.timeIntervalSince1970 else {
            return ExportIndexEntry(path: path, kind: kind)
        }
        return ExportIndexEntry(path: path, kind: kind, size: size, modified: modified)
    }

    /// Replaces the existing file with the export only while the recorded entry still
    /// matches it. Bytes are staged in a same-volume replacement directory first, while
    /// an already written file is swapped in directly because it was rendered beside
    /// its destination. Returns false when the file stopped matching the recorded entry
    /// while this export was being built, in which case nothing is replaced.
    private func replaceFile(
        at existing: URL,
        with source: ExportSource,
        entry: ExportIndexEntry,
        in folder: URL
    ) throws -> Bool {
        switch source {
        case .bytes(let data):
            let replacementDirectory = try fileManager.url(
                for: .itemReplacementDirectory,
                in: .userDomainMask,
                appropriateFor: existing,
                create: true
            )
            defer { try? fileManager.removeItem(at: replacementDirectory) }

            let stagedFile = replacementDirectory.appendingPathComponent(existing.lastPathComponent)
            try data.write(to: stagedFile)
            return try swapIn(stagedFile, over: existing, entry: entry, in: folder)
        case .file(let stagedFile):
            return try swapIn(stagedFile, over: existing, entry: entry, in: folder)
        }
    }

    /// Checks the recorded entry one last time and swaps the staged file over the
    /// existing one. Returns false when the existing file no longer matches.
    private func swapIn(
        _ stagedFile: URL,
        over existing: URL,
        entry: ExportIndexEntry,
        in folder: URL
    ) throws -> Bool {
        // The operator can move or edit the file while this export is being built, so
        // the recorded entry is checked again right before the swap claims the name.
        guard matchesRecordedFile(entry, in: folder) else { return false }
        _ = try fileManager.replaceItemAt(existing, withItemAt: stagedFile)
        return true
    }

    /// Puts the export at the first name no other file holds, writing bytes or moving
    /// an already written file as the source allows.
    private func claimName(
        for source: ExportSource,
        in folder: URL,
        baseName: String,
        fileExtension: String
    ) throws -> URL {
        try claim(in: folder, baseName: baseName, fileExtension: fileExtension) { candidate in
            switch source {
            case .bytes(let data):
                return try write(data, toNewFileAt: candidate)
            case .file(let temporaryFile):
                return try move(temporaryFile, toNewFileAt: candidate)
            }
        }
    }

    /// Walks the candidate names for one export and asks `placeAt` to take one at a
    /// time. The UUID-suffixed name comes last so a folder saturated with the same name
    /// still terminates instead of looping.
    private func claim(
        in folder: URL,
        baseName: String,
        fileExtension: String,
        placeAt: (URL) throws -> Bool
    ) throws -> URL {
        let plain = folder.appendingPathComponent("\(baseName).\(fileExtension)")
        if try placeAt(plain) { return plain }

        for attempt in 2...Self.maxCollisionAttempts {
            let numbered = folder.appendingPathComponent("\(baseName)-\(attempt).\(fileExtension)")
            if try placeAt(numbered) { return numbered }
        }

        let fallback = folder.appendingPathComponent("\(baseName)-\(UUID().uuidString).\(fileExtension)")
        guard try placeAt(fallback) else {
            throw CocoaError(.fileWriteFileExists)
        }
        return fallback
    }

    /// Moves a completed file to a name that does not exist yet, without ever replacing
    /// one. A name that gained a file since the last check fails the move instead of
    /// overwriting it.
    private func move(_ source: URL, toNewFileAt url: URL) throws -> Bool {
        guard renamex_np(source.path, url.path, UInt32(RENAME_EXCL)) == 0 else {
            if errno == EEXIST { return false }
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        return true
    }

    // MARK: - 3. EXPORT INDEX

    /// Records the entry just written for one meeting and format. A path belongs to
    /// exactly one entry, so any other key pointing at it is dropped, and a bounded
    /// slice of neighbouring keys is swept for files that disappeared. No file on disk
    /// is touched beyond the swept slice. An entry with a hash is never dropped, only
    /// retired when its path went to another entry: without the hash of the last version,
    /// the notes export script would take an earlier one that was put back for the last.
    private func record(index: inout [String: ExportIndexEntry], key: String, entry: ExportIndexEntry) {
        index[key] = entry
        let reusedKeys = index
            .filter { $0.key != key && $0.value.path == entry.path }
            .map { $0.key }
        for reusedKey in reusedKeys {
            if index[reusedKey]?.sha256 == nil {
                index.removeValue(forKey: reusedKey)
            } else {
                index[reusedKey]?.retired = true
            }
        }
        for candidate in sweepCandidates(in: index, after: key) where candidate != key {
            guard let candidateEntry = index[candidate], candidateEntry.sha256 == nil,
                  !fileManager.fileExists(atPath: candidateEntry.path) else { continue }
            index.removeValue(forKey: candidate)
        }
    }

    /// The keys one export may inspect on disk, in sorted key order starting after the
    /// key just written. The bound keeps a single export from stat-ing the whole index.
    private func sweepCandidates(in index: [String: ExportIndexEntry], after key: String) -> [String] {
        let sortedKeys = index.keys.sorted()
        guard let position = sortedKeys.firstIndex(of: key) else {
            return Array(sortedKeys.prefix(Self.indexSweepLimit))
        }
        let rotated = sortedKeys[(position + 1)...] + sortedKeys[...position]
        return Array(rotated.prefix(Self.indexSweepLimit))
    }

    private func loadIndex() -> [String: ExportIndexEntry] {
        guard fileManager.fileExists(atPath: indexURL.path) else { return [:] }
        do {
            let data = try Data(contentsOf: indexURL)
            return try JSONDecoder().decode([String: ExportIndexEntry].self, from: data)
        } catch {
            writeLog("export index unreadable error=\(error.localizedDescription)")
            return [:]
        }
    }

    private func saveIndex(_ index: [String: ExportIndexEntry]) {
        do {
            try fileManager.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            try encoder.encode(index).write(to: indexURL, options: .atomic)
        } catch {
            writeLog("export index not saved error=\(error.localizedDescription)")
        }
    }

    /// Atomically reserves a path before writing so concurrent exports cannot
    /// choose the same destination after a preflight existence check.
    private func write(_ data: Data, toNewFileAt url: URL) throws -> Bool {
        let descriptor = open(url.path, O_WRONLY | O_CREAT | O_EXCL, S_IRUSR | S_IWUSR | S_IRGRP | S_IROTH)
        guard descriptor >= 0 else {
            if errno == EEXIST { return false }
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }

        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        do {
            try handle.write(contentsOf: data)
            try handle.close()
            return true
        } catch {
            try? fileManager.removeItem(at: url)
            throw error
        }
    }

    private static let maxCollisionAttempts = 1000

    /// How many other index entries one export may check on disk to prune dead ones.
    private static let indexSweepLimit = 16

    private func baseFilename(
        meeting: MeetingRecord,
        content: MeetingExportContent,
        fileExtension: String
    ) -> String {
        let filename = MeetingExporter.suggestedFilename(meeting: meeting, content: content, fileExtension: fileExtension)
        let stem = (filename as NSString).deletingPathExtension
        if let datePrefix = Self.datePrefix(from: meeting.startTime) {
            return "\(datePrefix)-\(stem)"
        }
        return stem
    }

    private static func datePrefix(from startTime: String) -> String? {
        guard let date = MeetingBrowserLogic.parseDate(startTime) else { return nil }
        return fileDateFormatter.string(from: date)
    }

    // MARK: - 4. LOGGING

    /// Blocks until all queued log writes have drained. Intended for tests that
    /// assert on log file contents after a synchronous `performExport` call.
    func waitForPendingLogWrites() {
        logQueue.sync {}
    }

    /// Moves an oversized export log aside so it cannot grow for the life of the
    /// install. The log is the only record of what the exporter wrote, so exactly one
    /// older generation is kept and any previous rotated copy is replaced. The new
    /// generation is staged under a temporary name in the same folder and swapped in
    /// with rename(2), so a failed rotation leaves the log and its previous generation
    /// untouched. Returns the failure description when the rotation did not complete.
    private func rotateLogIfNeeded() -> String? {
        let rotatedURL = supportDirectory.appendingPathComponent("meeting-markdown-export.log.1")
        let stagedURL = supportDirectory.appendingPathComponent("meeting-markdown-export.log.1.new")
        var staged = false
        do {
            let attributes = try fileManager.attributesOfItem(atPath: logURL.path)
            guard let size = attributes[.size] as? NSNumber, size.uint64Value > Self.maxLogBytes else {
                return nil
            }
            // An interrupted earlier rotation can leave this name behind and the move
            // below needs it free. unlink(2) refuses a directory, so a directory at this
            // name is never removed along with its contents.
            if fileManager.fileExists(atPath: stagedURL.path), unlink(stagedURL.path) != 0 {
                throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
            }
            try fileManager.moveItem(at: logURL, to: stagedURL)
            staged = true
            // rename(2) replaces the previous generation in one atomic step and refuses
            // a destination that is not a regular file, so nothing is lost when the
            // destination cannot be replaced.
            guard rename(stagedURL.path, rotatedURL.path) == 0 else {
                throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
            }
            return nil
        } catch {
            if staged {
                try? fileManager.moveItem(at: stagedURL, to: logURL)
            }
            return error.localizedDescription
        }
    }

    private func writeLog(_ message: String) {
        let stamp = "[\(Self.isoFormatter.string(from: dateProvider()))] "
        let line = "\(stamp)\(message)\n"
        Self.logger.log("\(line, privacy: .private)")

        logQueue.async { [self] in
            do {
                try fileManager.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
                var text = ""
                if let rotationFailure = rotateLogIfNeeded() {
                    fputs("[markdown-auto-export] log rotation failed: \(rotationFailure)\n", stderr)
                    text += "\(stamp)log rotation failed: error=\(rotationFailure)\n"
                }
                text += line
                if !fileManager.fileExists(atPath: logURL.path) {
                    guard fileManager.createFile(atPath: logURL.path, contents: nil) else {
                        throw CocoaError(.fileWriteUnknown)
                    }
                }
                let handle = try FileHandle(forWritingTo: logURL)
                defer { try? handle.close() }
                try handle.seekToEnd()
                try handle.write(contentsOf: Data(text.utf8))
            } catch {
                fputs("[markdown-auto-export] log write failed: \(error)\n", stderr)
            }
        }
    }

    // MARK: - 5. FORMATTERS

    private static let fileDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.autoupdatingCurrent
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let isoFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()
}
