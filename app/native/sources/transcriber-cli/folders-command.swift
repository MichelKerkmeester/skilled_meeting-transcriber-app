// ───────────────────────────────────────────────────────────────
// MODULE: Folders Command
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import ArgumentParser
import Foundation
import TranscriberCore

// MARK: - 2. PAYLOADS
struct FolderListRow: Encodable, Equatable {
    let id: Int64
    let name: String
    let parentID: Int64?
    let order: Int
    let depth: Int
    let meetingCount: Int
    let directMeetingCount: Int
}

struct FoldersPayload: Encodable {
    let action: String
    let dryRun: Bool
    let changed: Bool
    let written: Bool
    let before: FolderSnapshot
    let after: FolderSnapshot
    let noticePosted: Bool
    let noticeCount: Int
    var backupPath: String? = nil
    var retryBackupPath: String? = nil
    var configPath: String? = nil
    var configBackupPath: String? = nil
    var retryConfigBackupPath: String? = nil
    var retried = false
    var transcriberRunning: Bool? = nil
    var verified: Bool? = nil
    var folders: [FolderListRow]? = nil
    var createdFolderID: Int64? = nil
    var deletePlan: FolderDeletePlan? = nil
    var confirmationRequired = false
    var confirmationCommand: String? = nil
    var beforeOrder: [Int64]? = nil
    var afterOrder: [Int64]? = nil
    var warningRuleNumbers: [Int] = []
    var unfiledMeetingCount = 0
    var totalMeetingCount = 0

    init(action: String, snapshot: FolderSnapshot, rows: [FolderListRow]) {
        self.action = action
        dryRun = true
        changed = false
        written = false
        before = snapshot
        after = snapshot
        noticePosted = false
        noticeCount = 0
        folders = rows
        unfiledMeetingCount = Self.unfiledCount(in: snapshot)
        totalMeetingCount = snapshot.meetings.count
    }

    init(
        action: String,
        result: FolderChangeResult,
        noticeCount: Int,
        dryRun: Bool? = nil,
        written: Bool? = nil,
        confirmationRequired: Bool = false,
        confirmationCommand: String? = nil,
        warningRuleNumbers: [Int] = []
    ) {
        self.action = action
        self.dryRun = dryRun ?? result.dryRun
        changed = result.changed
        self.written = written ?? result.written
        before = result.before
        after = result.after
        self.noticeCount = noticeCount
        noticePosted = noticeCount > 0
        backupPath = result.backupURL?.path
        verified = result.verified
        createdFolderID = result.createdFolderID
        deletePlan = result.deletePlan
        self.confirmationRequired = confirmationRequired
        self.confirmationCommand = confirmationCommand
        self.warningRuleNumbers = warningRuleNumbers
        unfiledMeetingCount = Self.unfiledCount(in: result.after)
        totalMeetingCount = result.after.meetings.count
    }

    init(
        action: String,
        result: FolderOrderChangeResult,
        noticeCount: Int,
        configPath: String,
        backupPath: String?,
        retryBackupPath: String?,
        configBackupPath: String?,
        retryConfigBackupPath: String?,
        retried: Bool,
        transcriberRunning: Bool?,
        verified: Bool?
    ) {
        self.action = action
        dryRun = result.dryRun
        changed = result.changed
        written = result.written
        before = result.before
        after = result.after
        self.noticeCount = noticeCount
        noticePosted = noticeCount > 0
        self.configPath = configPath
        self.backupPath = backupPath
        self.retryBackupPath = retryBackupPath
        self.configBackupPath = configBackupPath
        self.retryConfigBackupPath = retryConfigBackupPath
        self.retried = retried
        self.transcriberRunning = transcriberRunning
        self.verified = verified
        beforeOrder = result.beforeOrder
        afterOrder = result.afterOrder
        unfiledMeetingCount = Self.unfiledCount(in: result.after)
        totalMeetingCount = result.after.meetings.count
    }

    private static func unfiledCount(in snapshot: FolderSnapshot) -> Int {
        let ids = Set(snapshot.folders.map(\.id))
        return snapshot.meetings.filter { meeting in
            guard let folderID = meeting.folderID else { return true }
            return !ids.contains(folderID)
        }.count
    }
}

// MARK: - 3. WRITE ENVIRONMENT
struct FoldersWriteEnvironment {
    var now: () -> Date = { Date() }
    var isTranscriberRunning: () -> Bool = DictionaryCLI.transcriberIsRunning
    var wait: (TimeInterval) -> Void = { Thread.sleep(forTimeInterval: $0) }
    var postNotice: () -> Void = { FolderChanges.postAcrossProcesses() }
    var beforeSwap: () -> Void = {}
    var beforeWrite: () -> Void = {}

    static func live(through poster: DictionaryChanges.Poster = DistributedNotificationCenter.default()) -> FoldersWriteEnvironment {
        var environment = FoldersWriteEnvironment()
        environment.postNotice = { FolderChanges.postAcrossProcesses(through: poster) }
        return environment
    }
}

// MARK: - 4. FOLDER CLI
enum FoldersCLI {
    static func withContext<Value>(
        global: GlobalOptions,
        dryRun: Bool,
        command: String,
        body: (CLIContext) throws -> (Value, [String])
    ) throws -> (Value, [String]) {
        let context = CLIContext(options: global, readOnly: dryRun)
        try ensureDatabaseAvailable(context, command: command)
        let migration = dryRun ? [] : migrationWarnings(context)
        do {
            let (value, warnings) = try body(context)
            return (value, migration + warnings)
        } catch let error as CLIError {
            if case .databaseError(let message, nil) = error, let failure = migration.first {
                throw CLIError.databaseError(message, fix: failure)
            }
            throw error
        } catch let error as FolderChangeError {
            throw cliError(error)
        } catch let error as DictionaryConfigFileError {
            throw DictionaryCLI.cliError(error)
        } catch {
            let fix = migration.first ?? (dryRun ? SpeakerCLI.dryRunFix(for: error) : nil)
            throw CLIError.databaseError(error.localizedDescription, fix: fix)
        }
    }

    static func cliError(_ error: FolderChangeError) -> CLIError {
        let message = error.errorDescription ?? "The folder change was refused."
        switch error {
        case .folderNotFound, .parentNotFound:
            return .notFound(message, fix: "Run `transcriber-cli folders list` to see the valid folder ids.")
        case .meetingNotFound:
            return .notFound(message, fix: "Run `transcriber-cli meetings list` to find valid meeting ids, then pass the whole list again.")
        case .emptyName:
            return .invalidInput(message, fix: "Pass a folder name with at least one non-space character.")
        case .duplicateName:
            return .invalidInput(message, fix: "Choose another name or another parent.")
        case .cycle:
            return .invalidInput(message, fix: "Choose a parent outside this folder's tree, or pass --top.")
        case .duplicateMeetingID:
            return .invalidInput(message, fix: "Pass each meeting id once, then run the whole list again.")
        case .emptyMeetingList:
            return .invalidInput(message, fix: "Pass at least one meeting id.")
        case .invalidReorderTarget:
            return .invalidInput(message, fix: "Pass exactly one of --before or --after with another folder id.")
        case .reorderTargetNotSibling:
            return .invalidInput(message, fix: "Pass --before or --after with a sibling from `transcriber-cli folders list`.")
        case .readBackMismatch:
            return .databaseError(message, fix: "Run `transcriber-cli folders list` to see the current tree, then try again.")
        }
    }

    static func list(context: CLIContext) throws -> (FoldersPayload, [String]) {
        let snapshot = try context.store.folderSnapshot()
        let configURL = FolderOrderConfigFile.configURL(supportDirectory: context.supportDirectory)
        var order: [Int64] = []
        var warnings: [String] = []
        do {
            order = try FolderOrderConfigFile.read(configURL).order
        } catch {
            order = []
            warnings.append("The folder order in config.json could not be read, so folders without a place stand last by id.")
        }
        let rows = listRows(snapshot: snapshot, order: order)
        return (FoldersPayload(action: "list", snapshot: snapshot, rows: rows), warnings)
    }

    static func create(
        context: CLIContext,
        name: String,
        parentID: Int64?,
        dryRun: Bool,
        environment: FoldersWriteEnvironment
    ) throws -> (FoldersPayload, [String]) {
        let result = try context.store.applyFolderChange(
            .create(name: name, parentID: parentID),
            dryRun: dryRun,
            backupDirectory: context.supportDirectory,
            now: environment.now(),
            beforeWrite: { environment.beforeWrite() }
        )
        return try finish(action: "create", result: result, environment: environment)
    }

    static func rename(
        context: CLIContext,
        id: Int64,
        name: String,
        dryRun: Bool,
        filingRulesURL: URL?,
        environment: FoldersWriteEnvironment
    ) throws -> (FoldersPayload, [String]) {
        let result = try context.store.applyFolderChange(
            .rename(id: id, name: name),
            dryRun: dryRun,
            backupDirectory: context.supportDirectory,
            now: environment.now(),
            beforeWrite: { environment.beforeWrite() }
        )
        let ruleNumbers = result.before.folders.first(where: { $0.id == id }).map {
            filingRuleNumbers(named: $0.name, file: filingRulesURL)
        } ?? []
        return try finish(
            action: "rename",
            result: result,
            warningRuleNumbers: ruleNumbers,
            environment: environment
        )
    }

    static func move(
        context: CLIContext,
        id: Int64,
        parentID: Int64?,
        dryRun: Bool,
        environment: FoldersWriteEnvironment
    ) throws -> (FoldersPayload, [String]) {
        let result = try context.store.applyFolderChange(
            .move(id: id, parentID: parentID),
            dryRun: dryRun,
            backupDirectory: context.supportDirectory,
            now: environment.now(),
            beforeWrite: { environment.beforeWrite() }
        )
        return try finish(action: "move", result: result, environment: environment)
    }

    static func file(
        context: CLIContext,
        meetingIDs: [Int64],
        folderID: Int64?,
        dryRun: Bool,
        environment: FoldersWriteEnvironment
    ) throws -> (FoldersPayload, [String]) {
        let result = try context.store.applyFolderChange(
            .file(meetingIDs: meetingIDs, folderID: folderID),
            dryRun: dryRun,
            backupDirectory: context.supportDirectory,
            now: environment.now(),
            beforeWrite: { environment.beforeWrite() }
        )
        return try finish(action: "file", result: result, environment: environment)
    }

    static func delete(
        context: CLIContext,
        id: Int64,
        confirm: Bool,
        dryRun: Bool,
        filingRulesURL: URL?,
        filingRulesArgument: String,
        environment: FoldersWriteEnvironment
    ) throws -> (FoldersPayload, [String]) {
        let result = try context.store.applyFolderChange(
            .delete(id: id),
            dryRun: dryRun || !confirm,
            backupDirectory: context.supportDirectory,
            now: environment.now(),
            beforeWrite: { environment.beforeWrite() }
        )
        let ruleNumbers = result.before.folders.first(where: { $0.id == id }).map {
            filingRuleNumbers(named: $0.name, file: filingRulesURL)
        } ?? []
        let confirmation = "transcriber-cli folders delete \(id) --confirm\(context.storeArguments)\(filingRulesArgument)"
        let (payload, initialWarnings) = try finish(
            action: "delete",
            result: result,
            noticeCount: confirm ? (result.written ? 1 : 0) : 0,
            dryRun: dryRun,
            written: confirm ? result.written : false,
            confirmationRequired: !confirm,
            confirmationCommand: confirm ? nil : confirmation,
            warningRuleNumbers: ruleNumbers,
            environment: environment,
            postsNotice: confirm
        )
        var warnings = initialWarnings
        if let same = result.deletePlan?.sameNameFolderIDs, !same.isEmpty {
            let ids = same.map(String.init).joined(separator: ", ")
            warnings.append("These subfolders get the same name as a folder beside them, as in the app: \(ids).")
        }
        if !confirm {
            let plan = result.deletePlan
            let ids = plan?.meetingIDs.map(String.init).joined(separator: ", ") ?? ""
            let count = plan?.meetingCount ?? 0
            let moves = plan?.subfolders.map { reparent in
                let parent = reparent.newParentID.map(String.init) ?? "top level"
                return "folder \(reparent.folderID) to parent \(parent)"
            }.joined(separator: ", ") ?? ""
            warnings.append(
                "No meeting and no recording is deleted. \(count) meetings become unfiled, with ids: \(ids). "
                    + "Subfolders and their new parents: \(moves.isEmpty ? "none" : moves)."
            )
            warnings.append("Review this list, then run `\(confirmation)` to delete only the folder.")
        } else if result.written {
            warnings.append("Only the folder was deleted. No meeting and no recording was deleted.")
        }
        return (payload, warnings)
    }

    private static func finish(
        action: String,
        result: FolderChangeResult,
        noticeCount: Int? = nil,
        dryRun: Bool? = nil,
        written: Bool? = nil,
        confirmationRequired: Bool = false,
        confirmationCommand: String? = nil,
        warningRuleNumbers: [Int] = [],
        environment: FoldersWriteEnvironment,
        postsNotice: Bool = true
    ) throws -> (FoldersPayload, [String]) {
        let notices = noticeCount ?? (result.written && postsNotice ? 1 : 0)
        if result.written && postsNotice && notices > 0 { environment.postNotice() }
        let payload = FoldersPayload(
            action: action,
            result: result,
            noticeCount: notices,
            dryRun: dryRun,
            written: written,
            confirmationRequired: confirmationRequired,
            confirmationCommand: confirmationCommand,
            warningRuleNumbers: warningRuleNumbers
        )
        var warnings = result.note.map { [$0] } ?? []
        warnings.append(contentsOf: warningRuleNumbers.map {
            "Filing rule \($0) may no longer resolve after this folder change. Review the rule in local settings."
        })
        return (payload, warnings)
    }

    private struct OrderAttempt {
        let result: FolderOrderChangeResult
        let configURL: URL
        let verified: Bool?
        let running: Bool?
        let notices: Int
    }

    static func reorder(
        context: CLIContext,
        folderID: Int64,
        beforeID: Int64?,
        afterID: Int64?,
        dryRun: Bool,
        environment: FoldersWriteEnvironment
    ) throws -> (FoldersPayload, [String]) {
        var notices = 0
        var first: OrderAttempt?
        for index in 1...2 {
            let attempt: OrderAttempt
            do {
                attempt = try orderAttempt(
                    context: context,
                    folderID: folderID,
                    beforeID: beforeID,
                    afterID: afterID,
                    dryRun: dryRun,
                    environment: environment
                )
            } catch {
                if let first { throw afterFirstWrite(error, first: first) }
                throw error
            }
            notices += attempt.notices
            if !attempt.result.written || attempt.verified == true {
                let previous: OrderAttempt? = index == 2 ? first : nil
                let payload = FoldersPayload(
                    action: "reorder",
                    result: attempt.result,
                    noticeCount: notices,
                    configPath: attempt.configURL.path,
                    backupPath: previous?.result.backupURL?.path ?? attempt.result.backupURL?.path,
                    retryBackupPath: previous == nil ? nil : attempt.result.backupURL?.path,
                    configBackupPath: previous?.result.orderWrite?.configBackupURL.path ?? attempt.result.orderWrite?.configBackupURL.path,
                    retryConfigBackupPath: previous == nil ? nil : attempt.result.orderWrite?.configBackupURL.path,
                    retried: previous != nil,
                    transcriberRunning: attempt.running,
                    verified: attempt.verified
                )
                var warnings = attempt.result.note.map { [$0] } ?? []
                if previous != nil {
                    warnings.append("The first folder order was overwritten, so the change was written a second time and then confirmed.")
                }
                return (payload, warnings)
            }
            if index == 1 {
                first = attempt
            } else {
                let firstBackups = backupDescription(first)
                let secondBackups = backupDescription(attempt)
                throw CLIError.configOverwritten(
                    "The folder order was written twice and did not hold when read back. First backups: \(firstBackups). Second backups: \(secondBackups).",
                    fix: "Close Skilled Transcriber, then run the command again."
                )
            }
        }
        throw CLIError.configOverwritten("The folder order did not hold when read back.", fix: "Run the command again.")
    }

    private static func orderAttempt(
        context: CLIContext,
        folderID: Int64,
        beforeID: Int64?,
        afterID: Int64?,
        dryRun: Bool,
        environment: FoldersWriteEnvironment
    ) throws -> OrderAttempt {
        do {
            let configURL = FolderOrderConfigFile.configURL(supportDirectory: context.supportDirectory)
            let snapshot = try FolderOrderConfigFile.read(configURL)
            guard snapshot.state != .undecodable else {
                throw DictionaryConfigFileError.malformedResult("folder_order does not decode as a list of folder ids.")
            }
            let now = environment.now()
            let result = try context.store.changeFolderOrder(
                folderID: folderID,
                beforeID: beforeID,
                afterID: afterID,
                currentOrder: snapshot.order,
                dryRun: dryRun,
                backupDirectory: context.supportDirectory,
                now: now,
                writeOrder: { newOrder, _ in
                    let write = try FolderOrderConfigFile.write(
                        newOrder,
                        over: snapshot,
                        now: now,
                        beforeSwap: environment.beforeSwap
                    )
                    return FolderOrderWrite(configBackupURL: write.backupURL, verified: write.verified)
                }
            )
            guard result.written else {
                return OrderAttempt(result: result, configURL: configURL, verified: nil, running: nil, notices: 0)
            }
            environment.postNotice()
            let running = environment.isTranscriberRunning()
            if running { environment.wait(DictionaryCLI.settleSeconds) }
            let readBack = FolderOrderConfigFile.readBack(configURL)
            return OrderAttempt(
                result: result,
                configURL: configURL,
                verified: readBack == result.afterOrder,
                running: running,
                notices: 1
            )
        } catch let error as CLIError {
            throw error
        } catch let error as FolderChangeError {
            throw cliError(error)
        } catch let error as DictionaryConfigFileError {
            throw DictionaryCLI.cliError(error)
        } catch {
            throw CLIError.databaseError(error.localizedDescription, fix: dryRun ? SpeakerCLI.dryRunFix(for: error) : nil)
        }
    }

    private static func backupDescription(_ attempt: OrderAttempt?) -> String {
        guard let attempt else { return "none" }
        let folder = attempt.result.backupURL?.path ?? "none"
        let config = attempt.result.orderWrite?.configBackupURL.path ?? "none"
        return "folder \(folder), config \(config)"
    }

    private static func afterFirstWrite(_ error: Error, first: OrderAttempt) -> Error {
        let detail = (error as? CLIError)?.errorBody.message ?? error.localizedDescription
        let message = "The folder order was written once and then the retry failed. First backups: \(backupDescription(first)). \(detail)"
        guard let cli = error as? CLIError else {
            return CLIError.databaseError(message, fix: "Run `transcriber-cli folders list` and check the backups before trying again.")
        }
        switch cli {
        case let .invalidInput(_, fix): return CLIError.invalidInput(message, fix: fix)
        case let .notFound(_, fix): return CLIError.notFound(message, fix: fix)
        case let .databaseUnavailable(_, fix): return CLIError.databaseUnavailable(message, fix: fix)
        case let .databaseError(_, fix): return CLIError.databaseError(message, fix: fix)
        case let .configChanged(_, fix): return CLIError.configChanged(message, fix: fix)
        case let .configOverwritten(_, fix): return CLIError.configOverwritten(message, fix: fix)
        }
    }

    private static func listRows(snapshot: FolderSnapshot, order: [Int64]) -> [FolderListRow] {
        let ordered = FolderTree.ordered(snapshot.folders, order: order)
        let byID = Dictionary(snapshot.folders.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var direct: [Int64: Int] = [:]
        for meeting in snapshot.meetings {
            if let folderID = meeting.folderID, byID[folderID] != nil { direct[folderID, default: 0] += 1 }
        }
        var children: [Int64: [Int64]] = [:]
        for folder in snapshot.folders {
            if let parentID = folder.parentID { children[parentID, default: []].append(folder.id) }
        }
        func count(_ id: Int64) -> Int {
            var seen: Set<Int64> = [id]
            var queue: [Int64] = [id]
            var total = 0
            while !queue.isEmpty {
                let current = queue.removeFirst()
                total += direct[current] ?? 0
                for child in children[current] ?? [] where seen.insert(child).inserted { queue.append(child) }
            }
            return total
        }
        func depth(_ folder: MeetingFolder) -> Int {
            var value = 0
            var current = folder
            var seen: Set<Int64> = [folder.id]
            while let parentID = current.parentID, let parent = byID[parentID], seen.insert(parentID).inserted {
                value += 1
                current = parent
            }
            return value
        }
        return ordered.enumerated().map { index, folder in
            FolderListRow(
                id: folder.id,
                name: folder.name,
                parentID: folder.parentID,
                order: index,
                depth: depth(folder),
                meetingCount: count(folder.id),
                directMeetingCount: direct[folder.id] ?? 0
            )
        }
    }

    private struct FilingSettings: Decodable {
        let filingRules: [FilingRule]?

        enum CodingKeys: String, CodingKey {
            case filingRules = "filing_rules"
        }
    }

    private struct FilingRule: Decodable {
        let rule: Int
        let folder: String
    }

    static func filingRuleNumbers(named folderName: String, file url: URL?) -> [Int] {
        guard let url, let data = try? Data(contentsOf: url),
              let settings = try? JSONDecoder().decode(FilingSettings.self, from: data)
        else { return [] }
        let key = folderName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return Set(settings.filingRules?.compactMap { rule in
            rule.folder.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == key ? rule.rule : nil
        } ?? []).sorted()
    }

    static func filingRulesURL(_ path: String?) -> URL? {
        guard let path else { return nil }
        return URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
    }

    static func filingRulesArgument(_ path: String?) -> String {
        guard let path else { return "" }
        return " --filing-rules " + SpeakerCLI.shellQuoted(path)
    }
}

// MARK: - 5. COMMANDS
enum CLICommandFailure {
    static func context(arguments: [String]) -> (command: String, context: CLIContext)? {
        if arguments.first == "folders" { return FoldersCommand.failureContext(arguments: arguments) }
        return SpeakersCommand.failureContext(arguments: arguments)
    }

    static func error(_ error: Error, arguments: [String]) -> CLIError {
        if arguments.first == "folders" { return FoldersCommand.failureError(error) }
        return SpeakersCommand.failureError(error, arguments: arguments)
    }
}

struct FoldersCommand: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "folders",
        abstract: "List, create, rename, move, reorder and delete meeting folders, and file meetings.",
        subcommands: [
            FoldersListCommand.self,
            FoldersCreateCommand.self,
            FoldersRenameCommand.self,
            FoldersMoveCommand.self,
            FoldersReorderCommand.self,
            FoldersFileCommand.self,
            FoldersDeleteCommand.self,
        ]
    )

    static let usageFix = "Run `transcriber-cli spec` for valid usage."

    static func failureContext(arguments: [String]) -> (command: String, context: CLIContext)? {
        guard arguments.first == "folders" else { return nil }
        let known = Set(configuration.subcommands.compactMap { $0.configuration.commandName })
        var command = "transcriber-cli folders"
        if arguments.count > 1, known.contains(arguments[1]) { command += " " + arguments[1] }
        func option(_ name: String) -> String? {
            var value: String?
            for (index, argument) in arguments.enumerated() {
                if argument == name, index + 1 < arguments.count, !arguments[index + 1].hasPrefix("-") {
                    value = arguments[index + 1]
                }
                if argument.hasPrefix(name + "=") { value = String(argument.dropFirst(name.count + 1)) }
            }
            return value
        }
        return (command, CLIContext(dbPath: option("--db-path"), supportDir: option("--support-dir")))
    }

    static func failureError(_ error: Error) -> CLIError {
        if let error = error as? CLIError { return error }
        if TranscriberCLI.exitCode(for: error).rawValue == ExitCode.validationFailure.rawValue {
            return .invalidInput(TranscriberCLI.message(for: error), fix: usageFix)
        }
        return .databaseError(error.localizedDescription)
    }

    static let specEntries: [CommandSpecPayload.SpecCommand] = [
        .init(
            name: "folders list",
            usage: "transcriber-cli folders list [--db-path <path>] [--support-dir <dir>]",
            summary: "List the folder tree with ids, parents, order, depth and meeting counts. Read-only.",
            examples: ["transcriber-cli folders list"]
        ),
        .init(
            name: "folders create",
            usage: "transcriber-cli folders create <name> [--parent <id>] [--dry-run] [--db-path <path>] [--support-dir <dir>]",
            summary: "Create a folder at the top level or under a parent, with a dated folder backup and before and after states.",
            examples: ["transcriber-cli folders create 'Project reviews' --dry-run", "transcriber-cli folders create 'Reviews' --parent 4"]
        ),
        .init(
            name: "folders rename",
            usage: "transcriber-cli folders rename <id> <name> [--dry-run] [--filing-rules <path>] [--db-path <path>] [--support-dir <dir>]",
            summary: "Rename a folder, refusing an empty name or a sibling's name. Warns with filing rule numbers only, never rule text.",
            examples: ["transcriber-cli folders rename 4 'Project reviews' --dry-run"]
        ),
        .init(
            name: "folders move",
            usage: "transcriber-cli folders move <id> (--parent <id> | --top) [--dry-run] [--db-path <path>] [--support-dir <dir>]",
            summary: "Move a folder to another parent or the top level, refusing unknown ids, cycles and duplicate sibling names.",
            examples: ["transcriber-cli folders move 7 --parent 4 --dry-run", "transcriber-cli folders move 7 --top"]
        ),
        .init(
            name: "folders reorder",
            usage: "transcriber-cli folders reorder <id> (--before <id> | --after <id>) [--dry-run] [--db-path <path>] [--support-dir <dir>]",
            summary: "Move a folder and its branch before or after a sibling. Backs up the folder rows and config.json, changes only folder_order and reads it back with one retry.",
            examples: ["transcriber-cli folders reorder 7 --before 4 --dry-run", "transcriber-cli folders reorder 7 --after 4"]
        ),
        .init(
            name: "folders file",
            usage: "transcriber-cli folders file <meeting-id>... (--folder <id> | --unfiled) [--dry-run] [--db-path <path>] [--support-dir <dir>]",
            summary: "File one or more meetings in one transaction. An unknown meeting or folder id changes none of them.",
            examples: ["transcriber-cli folders file 42 43 --folder 7 --dry-run", "transcriber-cli folders file 42 --unfiled"]
        ),
        .init(
            name: "folders delete",
            usage: "transcriber-cli folders delete <id> [--confirm] [--dry-run] [--filing-rules <path>] [--db-path <path>] [--support-dir <dir>]",
            summary: "Without --confirm, lists the meetings that become unfiled and the subfolders with their new parents, and writes nothing. With --confirm, deletes only the folder. No meeting and no recording is deleted.",
            examples: ["transcriber-cli folders delete 7", "transcriber-cli folders delete 7 --confirm"]
        ),
    ]
}

struct FoldersListCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "list", abstract: "List the folder tree with ids, order and meeting counts. Read-only.")
    @OptionGroup var global: GlobalOptions

    func output() throws -> (FoldersPayload, [String]) {
        try FoldersCLI.withContext(global: global, dryRun: true, command: "transcriber-cli folders list") { context in
            try FoldersCLI.list(context: context)
        }
    }

    func run() throws {
        let (payload, warnings) = try output()
        emitSuccess(command: "transcriber-cli folders list", data: payload, dbPath: CLIContext(options: global).databaseURL, warnings: warnings)
    }
}

struct FoldersCreateCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "create", abstract: "Create a folder with a dated backup. Try --dry-run first.")
    @OptionGroup var global: GlobalOptions
    @Argument(help: "The new folder name.") var name: String
    @Option(name: .long, help: "Parent folder id. Leave out for the top level.") var parent: Int64?
    @Flag(name: .long, help: "Print the change and write nothing.") var dryRun = false

    func output(environment: FoldersWriteEnvironment = .live()) throws -> (FoldersPayload, [String]) {
        try FoldersCLI.withContext(global: global, dryRun: dryRun, command: "transcriber-cli folders create") { context in
            try FoldersCLI.create(context: context, name: name, parentID: parent, dryRun: dryRun, environment: environment)
        }
    }

    func run() throws {
        let (payload, warnings) = try output()
        emitSuccess(command: "transcriber-cli folders create", data: payload, dbPath: CLIContext(options: global).databaseURL, warnings: warnings)
    }
}

struct FoldersRenameCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "rename", abstract: "Rename a folder with a dated backup. Try --dry-run first.")
    @OptionGroup var global: GlobalOptions
    @Argument(help: "Folder id.") var id: Int64
    @Argument(help: "The new folder name.") var name: String
    @Option(name: .customLong("filing-rules"), help: "Local settings JSON to read for filing rule number warnings.") var filingRules: String?
    @Flag(name: .long, help: "Print the change and write nothing.") var dryRun = false

    func output(environment: FoldersWriteEnvironment = .live()) throws -> (FoldersPayload, [String]) {
        try FoldersCLI.withContext(global: global, dryRun: dryRun, command: "transcriber-cli folders rename") { context in
            try FoldersCLI.rename(
                context: context,
                id: id,
                name: name,
                dryRun: dryRun,
                filingRulesURL: FoldersCLI.filingRulesURL(filingRules),
                environment: environment
            )
        }
    }

    func run() throws {
        let (payload, warnings) = try output()
        emitSuccess(command: "transcriber-cli folders rename", data: payload, dbPath: CLIContext(options: global).databaseURL, warnings: warnings)
    }
}

struct FoldersMoveCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "move", abstract: "Move a folder to another parent or the top level.")
    @OptionGroup var global: GlobalOptions
    @Argument(help: "Folder id.") var id: Int64
    @Option(name: .long, help: "New parent folder id.") var parent: Int64?
    @Flag(name: .long, help: "Move the folder to the top level.") var top = false
    @Flag(name: .long, help: "Print the change and write nothing.") var dryRun = false

    mutating func validate() throws {
        if (parent == nil) == !top {
            throw ValidationError("Use exactly one of --parent or --top.")
        }
    }

    func output(environment: FoldersWriteEnvironment = .live()) throws -> (FoldersPayload, [String]) {
        try FoldersCLI.withContext(global: global, dryRun: dryRun, command: "transcriber-cli folders move") { context in
            try FoldersCLI.move(context: context, id: id, parentID: top ? nil : parent, dryRun: dryRun, environment: environment)
        }
    }

    func run() throws {
        let (payload, warnings) = try output()
        emitSuccess(command: "transcriber-cli folders move", data: payload, dbPath: CLIContext(options: global).databaseURL, warnings: warnings)
    }
}

struct FoldersReorderCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "reorder", abstract: "Move a folder branch before or after a sibling, with config backup and read-back.")
    @OptionGroup var global: GlobalOptions
    @Argument(help: "Folder id.") var id: Int64
    @Option(name: .customLong("before"), help: "Sibling id to move before.") var beforeID: Int64?
    @Option(name: .customLong("after"), help: "Sibling id to move after.") var afterID: Int64?
    @Flag(name: .long, help: "Print the change and write nothing.") var dryRun = false

    mutating func validate() throws {
        if (beforeID == nil) == (afterID == nil) {
            throw ValidationError("Use exactly one of --before or --after.")
        }
    }

    func output(environment: FoldersWriteEnvironment = .live()) throws -> (FoldersPayload, [String]) {
        try FoldersCLI.withContext(global: global, dryRun: dryRun, command: "transcriber-cli folders reorder") { context in
            try FoldersCLI.reorder(
                context: context,
                folderID: id,
                beforeID: beforeID,
                afterID: afterID,
                dryRun: dryRun,
                environment: environment
            )
        }
    }

    func run() throws {
        let (payload, warnings) = try output()
        emitSuccess(command: "transcriber-cli folders reorder", data: payload, dbPath: CLIContext(options: global).databaseURL, warnings: warnings)
    }
}

struct FoldersFileCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "file", abstract: "File one or more meetings in one transaction.")
    @OptionGroup var global: GlobalOptions
    @Argument(help: "Meeting ids.") var meetingIDs: [Int64] = []
    @Option(name: .long, help: "Destination folder id.") var folder: Int64?
    @Flag(name: .long, help: "Make the meetings unfiled.") var unfiled = false
    @Flag(name: .long, help: "Print the change and write nothing.") var dryRun = false

    mutating func validate() throws {
        if meetingIDs.isEmpty { throw ValidationError("Pass at least one meeting id.") }
        if (folder == nil) == !unfiled {
            throw ValidationError("Use exactly one of --folder or --unfiled.")
        }
    }

    func output(environment: FoldersWriteEnvironment = .live()) throws -> (FoldersPayload, [String]) {
        try FoldersCLI.withContext(global: global, dryRun: dryRun, command: "transcriber-cli folders file") { context in
            try FoldersCLI.file(
                context: context,
                meetingIDs: meetingIDs,
                folderID: unfiled ? nil : folder,
                dryRun: dryRun,
                environment: environment
            )
        }
    }

    func run() throws {
        let (payload, warnings) = try output()
        emitSuccess(command: "transcriber-cli folders file", data: payload, dbPath: CLIContext(options: global).databaseURL, warnings: warnings)
    }
}

struct FoldersDeleteCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "delete", abstract: "List what a folder delete moves, then delete only the folder with --confirm.")
    @OptionGroup var global: GlobalOptions
    @Argument(help: "Folder id.") var id: Int64
    @Flag(name: .long, help: "Delete only the folder after reviewing the list.") var confirm = false
    @Option(name: .customLong("filing-rules"), help: "Local settings JSON to read for filing rule number warnings.") var filingRules: String?
    @Flag(name: .long, help: "Print the change and write nothing.") var dryRun = false

    func output(environment: FoldersWriteEnvironment = .live()) throws -> (FoldersPayload, [String]) {
        try FoldersCLI.withContext(global: global, dryRun: dryRun || !confirm, command: "transcriber-cli folders delete") { context in
            try FoldersCLI.delete(
                context: context,
                id: id,
                confirm: confirm,
                dryRun: dryRun,
                filingRulesURL: FoldersCLI.filingRulesURL(filingRules),
                filingRulesArgument: FoldersCLI.filingRulesArgument(filingRules),
                environment: environment
            )
        }
    }

    func run() throws {
        let (payload, warnings) = try output()
        emitSuccess(command: "transcriber-cli folders delete", data: payload, dbPath: CLIContext(options: global).databaseURL, warnings: warnings)
    }
}
