// ───────────────────────────────────────────────────────────────
// MODULE: Transcriber CLI
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// MARK: - 1. IMPORTS
import ArgumentParser
import Foundation
import TranscriberCore
import TranscriberApp

// MARK: - 2. CLI CONTEXT
struct CLIContext {
    let supportDirectory: URL
    let databaseURL: URL
    /// True when no --db-path, --support-dir or environment choice named the folder, so the
    /// default below applies. A command that reads the app's own settings can then prefer the
    /// folder of the app that contains it.
    private(set) var supportDirectoryIsDefault = false
    /// A read-only context opens the store without write access, so a caller that promises to write
    /// nothing cannot, not even the journal mode a read-write open sets.
    var readOnly = false
    /// The store options the caller gave on the command line, repeated in every printed follow-up
    /// command, so running that command reaches the same store rather than the default library.
    private(set) var storeArguments = ""

    init(options: GlobalOptions, readOnly: Bool = false) {
        self.init(dbPath: options.dbPath, supportDir: options.supportDir)
        self.readOnly = readOnly
    }

    init(dbPath: String?, supportDir: String?) {
        var arguments = ""
        if let dbPath, !dbPath.isEmpty { arguments += " --db-path " + SpeakerCLI.shellQuoted(dbPath) }
        if let supportDir, !supportDir.isEmpty { arguments += " --support-dir " + SpeakerCLI.shellQuoted(supportDir) }
        storeArguments = arguments
        if let dbPath, !dbPath.isEmpty {
            self.databaseURL = URL(fileURLWithPath: dbPath)
            self.supportDirectory = URL(fileURLWithPath: supportDir ?? self.databaseURL.deletingLastPathComponent().path)
            return
        }

        if let supportDir, !supportDir.isEmpty {
            self.supportDirectory = URL(fileURLWithPath: supportDir)
            self.databaseURL = self.supportDirectory.appendingPathComponent("transcriber.db")
            return
        }

        if let envDB = ProcessInfo.processInfo.environment["TRANSCRIBER_DB_PATH"], !envDB.isEmpty {
            self.databaseURL = URL(fileURLWithPath: envDB)
            self.supportDirectory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["TRANSCRIBER_SUPPORT_DIR"] ?? self.databaseURL.deletingLastPathComponent().path)
            return
        }

        if let envSupport = ProcessInfo.processInfo.environment["TRANSCRIBER_SUPPORT_DIR"], !envSupport.isEmpty {
            self.supportDirectory = URL(fileURLWithPath: envSupport)
            self.databaseURL = self.supportDirectory.appendingPathComponent("transcriber.db")
            return
        }

        self.supportDirectory = TranscriberPaths.defaultSupportDirectoryURL()
        self.databaseURL = self.supportDirectory.appendingPathComponent("transcriber.db")
        supportDirectoryIsDefault = true
    }

    var store: DictationStore { DictationStore(databaseURL: databaseURL, readOnly: readOnly) }
}

// MARK: - 3. ERROR BODY
struct ErrorBody: Encodable {
    let code: String
    let message: String
    let fix: String?
}

// MARK: - 4. META BODY
struct MetaBody: Encodable {
    let schemaVersion: Int
    let generatedAt: String
    let dbPath: String
    let warnings: [String]
    var nextCursor: String? = nil
    var hasMore: Bool? = nil
}

// MARK: - 5. SUCCESS ENVELOPE
struct SuccessEnvelope<T: Encodable>: Encodable {
    let ok = true
    let command: String
    let data: T
    let meta: MetaBody
}

// MARK: - 6. FAILURE ENVELOPE
struct FailureEnvelope: Encodable {
    let ok = false
    let command: String
    let error: ErrorBody
    let meta: MetaBody
}

// MARK: - 7. CLI ERROR
enum CLIError: Error {
    case invalidInput(String, fix: String? = nil)
    case notFound(String, fix: String? = nil)
    case databaseUnavailable(String, fix: String? = nil)
    case databaseError(String, fix: String? = nil)
    // A dictionary write refused because config.json changed after it was read,
    // and one that a running app overwrote twice. Each has its own exit code, so
    // a caller can tell them from a database failure without reading the body.
    case configChanged(String, fix: String? = nil)
    case configOverwritten(String, fix: String? = nil)

    var errorBody: ErrorBody {
        switch self {
        case .invalidInput(let message, let fix):
            return ErrorBody(code: "invalid_input", message: message, fix: fix)
        case .notFound(let message, let fix):
            return ErrorBody(code: "not_found", message: message, fix: fix)
        case .databaseUnavailable(let message, let fix):
            return ErrorBody(code: "database_unavailable", message: message, fix: fix)
        case .databaseError(let message, let fix):
            return ErrorBody(code: "database_error", message: message, fix: fix)
        case .configChanged(let message, let fix):
            return ErrorBody(code: "config_changed", message: message, fix: fix)
        case .configOverwritten(let message, let fix):
            return ErrorBody(code: "config_overwritten", message: message, fix: fix)
        }
    }

    var exitCode: Int32 {
        switch self {
        case .invalidInput: return 4
        case .notFound: return 3
        case .databaseUnavailable: return 5
        case .databaseError: return 6
        case .configChanged: return 7
        case .configOverwritten: return 8
        }
    }
}

// MARK: - 8. TIMESTAMP STRING
func timestampString(_ date: Date = Date()) -> String {
    ISO8601DateFormatter().string(from: date)
}

// MARK: - 9. APP BUNDLE PATH
func appBundlePath() -> String? {
    let executableURL = URL(fileURLWithPath: CommandLine.arguments[0]).standardizedFileURL
    let components = executableURL.pathComponents
    if let contentsIndex = components.lastIndex(of: "Contents"), contentsIndex >= 1 {
        let bundlePath = NSString.path(withComponents: Array(components.prefix(contentsIndex)))
        if bundlePath.hasSuffix(".app") {
            return bundlePath
        }
    }
    let defaultPath = "/Applications/Skilled Transcriber.app"
    return FileManager.default.fileExists(atPath: defaultPath) ? defaultPath : nil
}

// MARK: - 10. EMIT SUCCESS
func emitSuccess<T: Encodable>(command: String, data: T, dbPath: URL?, warnings: [String] = [], nextCursor: String? = nil, hasMore: Bool? = nil, dateEncodingStrategy: JSONEncoder.DateEncodingStrategy = .deferredToDate) {
    let envelope = SuccessEnvelope(
        command: command,
        data: data,
        meta: MetaBody(schemaVersion: 1, generatedAt: timestampString(), dbPath: dbPath?.path ?? "", warnings: warnings, nextCursor: nextCursor, hasMore: hasMore)
    )
    emitJSON(envelope, dateEncodingStrategy: dateEncodingStrategy)
}

// MARK: - 11. EMIT FAILURE
func emitFailure(command: String, error: ErrorBody, dbPath: URL?) {
    let envelope = FailureEnvelope(
        command: command,
        error: error,
        meta: MetaBody(schemaVersion: 1, generatedAt: timestampString(), dbPath: dbPath?.path ?? "", warnings: [])
    )
    emitJSON(envelope)
}

// MARK: - 12. EMIT JSON
func emitJSON<T: Encodable>(_ value: T, dateEncodingStrategy: JSONEncoder.DateEncodingStrategy = .deferredToDate) {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    encoder.dateEncodingStrategy = dateEncodingStrategy
    do {
        let data = try encoder.encode(value)
        FileHandle.standardOutput.write(data)
        FileHandle.standardOutput.write(Data("\n".utf8))
    } catch {
        fputs("Failed to encode JSON output: \(error)\n", stderr)
    }
}

// MARK: - 13. ENSURE DATABASE AVAILABLE
func ensureDatabaseAvailable(_ context: CLIContext, command: String) throws {
    guard context.store.databaseExists else {
        throw CLIError.databaseUnavailable(
            "No Skilled Transcriber database exists at the resolved path.",
            fix: "Launch Skilled Transcriber once or pass --db-path/--support-dir to point at the correct data directory."
        )
    }
}

// MARK: - 14. MIGRATION WARNINGS
/// Best-effort schema upgrade before touching the store, returning any warnings
/// for the response envelope. The app migrates its own database at launch, but
/// the CLI can be pointed at a database an older app version created
/// (--support-dir, or an updated bundle before the app's first relaunch), where
/// newer column lists fail with "no such column". Migration only adds tables and
/// columns, so older apps keep working.
///
/// A failure is reported rather than thrown because the migration write can fail
/// transiently (a busy database while the app is running) against a schema that
/// is already current, where the read would otherwise succeed. Reporting keeps
/// that read working while making a genuinely stale schema visible instead of
/// surfacing only an opaque "no such column" error.
func migrationWarnings(_ context: CLIContext) -> [String] {
    do {
        try context.store.migrateIfNeeded()
        return []
    } catch {
        return ["Schema migration failed: \(error.localizedDescription). "
                + "Results may be missing fields added by newer Skilled Transcriber versions."]
    }
}

// MARK: - 15. WITH MIGRATION
/// Migrates, then runs a schema-dependent store operation, returning it with any
/// migration warnings for the response envelope. When the operation fails after
/// a failed migration, the migration error is attached as the fix so the caller
/// learns the schema is stale instead of seeing only SQLite's "no such column".
func withMigration<T>(
    _ context: CLIContext,
    migrate: (CLIContext) -> [String] = migrationWarnings,
    _ body: () throws -> T
) throws -> (T, [String]) {
    let warnings = migrate(context)
    do {
        return (try body(), warnings)
    } catch let error as CLIError {
        // A deliberate refusal keeps its own code and message; only a raw store failure is blamed on the schema.
        // A reader that already wrapped a raw store failure, with no fix of its own, still gets the failed
        // migration as its fix, because that failure is the likely reason the read broke.
        if case .databaseError(let message, nil) = error, let migrationFailure = warnings.first {
            throw CLIError.databaseError(message, fix: migrationFailure)
        }
        throw error
    } catch {
        guard let migrationFailure = warnings.first else { throw error }
        throw CLIError.databaseError(error.localizedDescription, fix: migrationFailure)
    }
}

// MARK: - 16. GLOBAL OPTIONS
struct GlobalOptions: ParsableArguments {
    @Option(name: .long, help: "Override the absolute path to transcriber.db.")
    var dbPath: String?

    @Option(name: .long, help: "Override the Skilled Transcriber support directory. The CLI will look for transcriber.db inside it.")
    var supportDir: String?
}

// MARK: - 17. MEETING LIST ROW
struct MeetingListRow: Encodable {
    let id: Int64
    let title: String
    let startTime: String
    let durationSeconds: Double
    let wordCount: Int
    let folderID: Int64?
    let status: String
    let manualNotes: String
    let notesState: String
    let selectedTemplateID: String
    let selectedTemplateName: String
    let selectedTemplateKind: String
    let captureMode: String?

    init(_ record: MeetingRecord) {
        id = record.id
        title = record.title
        startTime = record.startTime
        durationSeconds = record.durationSeconds
        wordCount = record.wordCount
        folderID = record.folderID
        status = record.status.rawValue
        manualNotes = record.manualNotes
        notesState = record.notesState.rawValue
        selectedTemplateID = record.appliedTemplateID
        selectedTemplateName = record.appliedTemplateName
        selectedTemplateKind = record.appliedTemplateKind.rawValue
        captureMode = record.captureMode?.rawValue
    }
}

// MARK: - 18. MEETING SEARCH ROW
struct MeetingSearchRow: Encodable {
    let id: Int64
    let title: String
    let startTime: String
    let excerpt: String
}

// MARK: - 19. MEETING DETAIL PAYLOAD
struct MeetingDetailPayload: Encodable {
    let id: Int64
    let title: String
    let startTime: String
    let durationSeconds: Double
    let rawTranscript: String
    let formattedNotes: String
    let wordCount: Int
    let folderID: Int64?
    let status: String
    let manualNotes: String
    let notesState: String
    let calendarEventID: String?
    let micAudioPath: String?
    let systemAudioPath: String?
    let savedRecordingPath: String?
    let selectedTemplateID: String
    let selectedTemplateName: String
    let selectedTemplateKind: String
    let selectedTemplatePrompt: String?
    let visualContext: String?
    let captureMode: String?
    let captureModeSegments: [MeetingCaptureModeSegment]
    let transcriptionModel: String?

    init(_ record: MeetingRecord, speakerNames: [String: String] = [:]) {
        id = record.id
        title = record.title
        startTime = record.startTime
        durationSeconds = record.durationSeconds
        rawTranscript = SpeakerNameLayer.resolve(transcript: record.rawTranscript, names: speakerNames)
        formattedNotes = record.formattedNotes
        wordCount = record.wordCount
        folderID = record.folderID
        status = record.status.rawValue
        manualNotes = record.manualNotes
        notesState = record.notesState.rawValue
        calendarEventID = record.calendarEventID
        micAudioPath = record.micAudioPath
        systemAudioPath = record.systemAudioPath
        savedRecordingPath = record.savedRecordingPath
        selectedTemplateID = record.appliedTemplateID
        selectedTemplateName = record.appliedTemplateName
        selectedTemplateKind = record.appliedTemplateKind.rawValue
        selectedTemplatePrompt = record.selectedTemplatePrompt
        visualContext = record.visualContext
        captureMode = record.captureMode?.rawValue
        captureModeSegments = record.captureModeSegments
        transcriptionModel = record.transcriptionModel
    }
}

// MARK: - 20. DICTATION LIST ROW
struct DictationListRow: Encodable {
    let id: Int64
    let timestamp: String
    let durationSeconds: Double
    let wordCount: Int
    let appContext: String

    init(_ record: DictationRecord) {
        id = record.id
        timestamp = record.timestamp
        durationSeconds = record.durationSeconds
        wordCount = record.wordCount
        appContext = record.appContext
    }
}

// MARK: - 21. DICTATION DETAIL PAYLOAD
struct DictationDetailPayload: Encodable {
    let id: Int64
    let timestamp: String
    let durationSeconds: Double
    let wordCount: Int
    let appContext: String
    let rawText: String

    init(_ record: DictationRecord) {
        id = record.id
        timestamp = record.timestamp
        durationSeconds = record.durationSeconds
        wordCount = record.wordCount
        appContext = record.appContext
        rawText = record.rawText
    }
}

// MARK: - 22. COMMAND SPEC PAYLOAD
struct CommandSpecPayload: Encodable {
    struct SpecCommand: Encodable {
        let name: String
        let usage: String
        let summary: String
        let examples: [String]
    }

    let schemaVersion = 1
    let commands: [SpecCommand]
}

// MARK: - 23. TRANSCRIBER CLI
@main
struct TranscriberCLI: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "transcriber-cli",
        abstract: "Agent-friendly CLI for local Skilled Transcriber meetings and dictations.",
        subcommands: [SpecCommand.self, InfoCommand.self, ModelTermsCommand.self, TranscribeCommand.self, MistralCheckCommand.self, MeetingsCommand.self, SpeakersCommand.self, DictionaryCommand.self, FoldersCommand.self, DictationsCommand.self, HistoryCommand.self, SkillsCommand.self, UICommand.self, ConnectorCommand.self]
    )

    static func main() async {
        // Match packaged app MLX precision even when invoked from a shell, where
        // the app's LSEnvironment Info.plist entry does not apply.
        setenv("MLX_ENABLE_TF32", "0", 1)
        // ArgumentParser's async extension driver uses its own error exit.
        // Route speakers, dictionary and folders explicitly so parser and runtime errors share our envelope.
        let group = CommandLine.arguments.dropFirst().first
        if let refusal = libraryCopyRefusal(arguments: Array(CommandLine.arguments.dropFirst())) { exit(withError: refusal) }
        if group == "speakers" || group == "dictionary" || group == "folders" {
            do {
                var command = try parseAsRoot()
                if var asyncCommand = command as? AsyncParsableCommand { try await asyncCommand.run() }
                else { try command.run() }
            } catch {
                if Self.exitCode(for: error).rawValue == 0 {
                    if group == "speakers" { SpeakersCommand.exit(withError: error) }
                    if group == "dictionary" { DictionaryCommand.exit(withError: error) } else if group == "folders" { FoldersCommand.exit(withError: error) }
                }
                exit(withError: error)
            }
            return
        }
        await main(nil)
    }

    /// The app copies a library that an earlier build kept under its former name. Until it has, the
    /// default library does not exist, and a command that made one would look like a second library.
    static func libraryCopyRefusal(arguments: [String],
                                   variables: [String: String] = ProcessInfo.processInfo.environment,
                                   needsApp: () -> Bool = { IdentityBootstrap.requiresAppLaunch() }) -> CLIError? {
        let ownPath = arguments.contains { argument in
            ["--db-path", "--support-dir"].contains { argument == $0 || argument.hasPrefix($0 + "=") }
        } || ["TRANSCRIBER_DB_PATH", "TRANSCRIBER_SUPPORT_DIR"].contains { variables[$0]?.isEmpty == false }
        let readsNothing = arguments.isEmpty || arguments.first == "spec" || arguments.first == "help"
            || arguments.contains("--help") || arguments.contains("-h")
        guard !ownPath, !readsNothing, needsApp() else { return nil }
        return .databaseUnavailable("The library of an earlier version has not been copied yet.",
                                    fix: "Open Skilled Transcriber once so it copies the library, then run the command again.")
    }

    static func exit(withError error: Error? = nil) -> Never {
        guard let error else {
            Foundation.exit(0)
        }

        let arguments = Array(CommandLine.arguments.dropFirst())
        if let failure = CLICommandFailure.context(arguments: arguments), Self.exitCode(for: error).rawValue != 0 {
            let error = CLICommandFailure.error(error, arguments: arguments)
            emitFailure(command: failure.command, error: error.errorBody, dbPath: failure.context.databaseURL)
            Foundation.exit(error.exitCode)
        }

        // A dictionary call the parser refuses is invalid input, as the command's own refusals are,
        // so a caller reads one documented code for a bad call instead of the parser's usage exit.
        if CommandLine.arguments.dropFirst().first == "dictionary", !(error is CLIError),
           Self.exitCode(for: error).rawValue == ExitCode.validationFailure.rawValue {
            let error = CLIError.invalidInput(Self.message(for: error), fix: "Run `transcriber-cli spec` for valid usage.")
            emitFailure(command: CommandLine.arguments.joined(separator: " "), error: error.errorBody, dbPath: nil)
            Foundation.exit(error.exitCode)
        }

        if let cliError = error as? CLIError {
            emitFailure(command: CommandLine.arguments.joined(separator: " "), error: cliError.errorBody, dbPath: nil)
            Foundation.exit(cliError.exitCode)
        }

        if let validation = error as? ValidationError {
            emitFailure(
                command: CommandLine.arguments.joined(separator: " "),
                error: ErrorBody(code: "invalid_input", message: validation.message, fix: "Run `transcriber-cli spec` for valid usage."),
                dbPath: nil
            )
            Foundation.exit(4)
        }

        let code = Int32(Self.exitCode(for: error).rawValue)
        emitFailure(
            command: CommandLine.arguments.joined(separator: " "),
            error: ErrorBody(code: "usage_error", message: error.localizedDescription, fix: "Run `transcriber-cli spec` for valid usage."),
            dbPath: nil
        )
        Foundation.exit(code)
    }

    func run() throws {
        let payload = Self.specPayload()
        emitSuccess(command: "transcriber-cli", data: payload, dbPath: CLIContext(options: .init()).databaseURL)
    }

    static func specPayload() -> CommandSpecPayload {
        CommandSpecPayload(commands: [
            .init(name: "skills list", usage: "transcriber-cli skills list", summary: "List history skills and meeting templates available in Chat.", examples: ["transcriber-cli skills list"]),
            .init(name: "skills get", usage: "transcriber-cli skills get <id> [--markdown] [--support-dir PATH]", summary: "Load full retrieval instructions and a task template; no execution or installation.", examples: ["transcriber-cli skills get transcriber-history --markdown", "transcriber-cli skills get resume-work"]),
            .init(name: "history sample", usage: "transcriber-cli history sample --from <ISO8601> --until <ISO8601> --sources <meetings,dictations,commands,quill,cotypist,chat> [--query <topic>] [--support-dir <dir>]", summary: "Bounded cross-source evidence using the same retrieval and validation as app tasks. Partial coverage.", examples: ["transcriber-cli history sample --from 2026-11-04T00:00:00Z --until 2026-11-05T00:00:00Z --sources meetings,dictations"]),
            .init(name: "history read", usage: "transcriber-cli history read <dictations|commands|quill|cotypist|chat> <id> [--support-dir <dir>]", summary: "Read current source text and revision, excluding stale/deleted evidence.", examples: ["transcriber-cli history read dictations 42"]),
            .init(name: "spec", usage: "transcriber-cli spec", summary: "Show all commands, usage, and examples as JSON.", examples: ["transcriber-cli spec"]),
            .init(name: "info", usage: "transcriber-cli info [--db-path <path>] [--support-dir <dir>]", summary: "Show resolved support and database paths.", examples: ["transcriber-cli info", "transcriber-cli info --support-dir ~/Library/Application\\ Support/Skilled\\ Transcriber"]),
            .init(name: "model-terms", usage: "transcriber-cli model-terms medasr [--accept]", summary: "Read MedASR's terms and optionally record acceptance on this Mac.", examples: ["transcriber-cli model-terms medasr", "transcriber-cli model-terms medasr --accept"]),
            .init(name: "transcribe", usage: "transcriber-cli transcribe <file> [--format text|json|markdown] [--model \(TranscribeModel.allCases.map(\.rawValue).joined(separator: "|"))] [--summarize] [--save-meeting] [--title <title>] [--output <path>] [--dictionary <path>] [--send-audio-to-mistral]", summary: "Transcribe a local mp3, mp4, m4a or wav file with Skilled Transcriber's bundled local ASR models, or with voxtral-small-3.1 at Mistral. It refuses --model voxtral-small-3.1 while Privacy mode is on in the app, and --send-audio-to-mistral does not lift that refusal. The reason is \"Privacy mode sends no audio to Mistral.\" and the fix is \"Turn Privacy mode off in the app, or choose a local --model.\"", examples: ["transcriber-cli transcribe call.mp3", "transcriber-cli transcribe call.m4a --format json", "transcriber-cli transcribe call.wav --model nemotron35 --dictionary dictionary.json"]),
            .init(name: "mistral-check", usage: "transcriber-cli mistral-check <file>... [--realtime] [--support-dir <dir>]", summary: "Send audio files to Mistral with the stored key and print timing, speakers and text. Costs money on the account. It refuses while Privacy mode is on in the app. The reason is \"Privacy mode sends no audio to Mistral.\" and the fix is \"Turn Privacy mode off in the app, or choose a local --model.\"", examples: ["transcriber-cli mistral-check sample.wav --realtime"]),
            .init(name: "meetings list", usage: "transcriber-cli meetings list [--limit <n>] [--folder-id <id>]", summary: "List recent meetings.", examples: ["transcriber-cli meetings list --limit 5", "transcriber-cli meetings list --folder-id 2"]),
            .init(name: "meetings get", usage: "transcriber-cli meetings get <id>", summary: "Return a full meeting record.", examples: ["transcriber-cli meetings get 42"]),
            .init(name: "meetings search", usage: "transcriber-cli meetings search <query> [--limit <1-50>] [--from <ISO8601>] [--until <ISO8601>]", summary: "Search meetings by words. Read-only.", examples: ["transcriber-cli meetings search budget --limit 3"]),
            .init(name: "meetings update-notes", usage: "transcriber-cli meetings update-notes <id> (--stdin | --file <path>)", summary: "Replace stored meeting notes only.", examples: ["transcriber-cli meetings update-notes 42 --file notes.md", "cat notes.md | transcriber-cli meetings update-notes 42 --stdin"]),
            .init(name: "meetings repair-transcript", usage: "transcriber-cli meetings repair-transcript <id> (--dry-run | --apply) [--mode filter|recording] [--threshold 0.4-0.9] [--force] [--db-path <path>] [--support-dir <dir>]", summary: "Remove microphone bleed from a stored meeting transcript after a backup. Refuses a drop above 60 percent without --force, a missing recording in recording mode and a transcript that changed. Leaves the audio file and edited summaries unchanged; an untouched recovery copy in notes follows the transcript, and recording mode also updates pauses, session metadata and speaker names.", examples: ["transcriber-cli meetings repair-transcript 42 --dry-run", "transcriber-cli meetings repair-transcript 42 --apply --mode filter"]),
            .init(name: "dictations list", usage: "transcriber-cli dictations list [--limit <n>]", summary: "List recent dictations.", examples: ["transcriber-cli dictations list --limit 10"]),
            .init(name: "dictations get", usage: "transcriber-cli dictations get <id>", summary: "Return a full dictation record.", examples: ["transcriber-cli dictations get 7"]),
            .init(name: "speakers people", usage: "transcriber-cli speakers people [--query <text>] [--limit <1-100>] [--db-path <path>] [--support-dir <dir>]", summary: "List the known people with the count of their confirmed voice samples. Read-only.", examples: ["transcriber-cli speakers people --query Ada"]),
            .init(name: "speakers show", usage: "transcriber-cli speakers show <meeting-id> [--db-path <path>] [--support-dir <dir>]", summary: "List the speaker labels of one meeting with the applied name, suggestions, confidence and rejected people. Read-only.", examples: ["transcriber-cli speakers show 42"]),
            .init(name: "speakers assign", usage: "transcriber-cli speakers assign <meeting-id> --label <label> --person <id-or-name> [--create] [--route system|microphone|mixed] [--dry-run] [--db-path <path>] [--support-dir <dir>]", summary: "Name a speaker label that has no name yet. Locks the label and teaches the voice, as the app does. With --create, a name no person has makes a new person, added to the meeting's people as the app does for a typed name; a name someone has uses that person, a person the app adds with the name while the command runs makes it refuse and write nothing, an id that names nobody is not found, and an address or a phone number is refused unless exactly one person has it as their name, who is then used. Prints before, after, createdPerson and the undo command, which also removes a created person, or undo null and an undoNote when no command restores the label exactly.", examples: ["transcriber-cli speakers assign 42 --label 'Speaker 1' --person 'Ada Synthetic' --dry-run", "transcriber-cli speakers assign 42 --label 'Speaker 1' --person 'Ada Synthetic' --create --dry-run"]),
            .init(name: "speakers rename", usage: "transcriber-cli speakers rename <meeting-id> --label <label> --person <id-or-name> [--create] [--remove-person <person-id>] [--route system|microphone|mixed] [--dry-run] [--db-path <path>] [--support-dir <dir>]", summary: "Change the person on a speaker label that already has a name. --create works as for assign. --remove-person, given the id of the person the label has now, also removes that person from the meeting's people and deletes them when nothing else uses them, and otherwise keeps them, still changes the label, prints the undo of that label change and says why in meta.warnings; it is how the undo of a rename --create takes the created person back. Prints before, after, createdPerson, removedPerson and the undo command, or undo null and an undoNote when no command restores the label exactly.", examples: ["transcriber-cli speakers rename 42 --label 'Speaker 1' --person 'Ada Synthetic' --dry-run"]),
            .init(name: "speakers clear", usage: "transcriber-cli speakers clear <meeting-id> --label <label> [--remove-person <person-id>] [--route system|microphone|mixed] [--dry-run] [--db-path <path>] [--support-dir <dir>]", summary: "Remove the name from a speaker label. It undoes an assign on a label that had no name or suggestion. A label with only a suggestion is left as it is. --remove-person, given the id of the person the label has now, also removes that person from the meeting's people and deletes them when nothing else uses them, and otherwise keeps them, still changes the label, prints the undo of that label change and says why in meta.warnings; it is how the undo of an assign --create takes the created person back.", examples: ["transcriber-cli speakers clear 42 --label 'Speaker 1' --dry-run"]),
            .init(name: "speakers accept", usage: "transcriber-cli speakers accept <meeting-id> --label <label> [--person <id-or-name>] [--route system|microphone|mixed] [--dry-run] [--db-path <path>] [--support-dir <dir>]", summary: "Accept the suggestion on a speaker label.", examples: ["transcriber-cli speakers accept 42 --label 'Speaker 2' --dry-run"]),
            .init(name: "speakers reject", usage: "transcriber-cli speakers reject <meeting-id> --label <label> [--person <id-or-name>] [--route system|microphone|mixed] [--dry-run] [--db-path <path>] [--support-dir <dir>]", summary: "Say a speaker label is not a person, so the matcher stops proposing them. Assigning that person again clears the rejection.", examples: ["transcriber-cli speakers reject 42 --label 'Speaker 2' --dry-run"]),
            .init(name: "speakers remove-person", usage: "transcriber-cli speakers remove-person <person> [--dry-run] [--db-path <path>] [--support-dir <dir>]", summary: "Delete a person nothing refers to, given by id or exact name as --person is elsewhere: no voice sample, speaker name, suggestion, rejection, unplaced name, people merge, address, contact or calendar link, and no place in any meeting's people. Otherwise it refuses with invalid_input, writes nothing and lists what still refers to the person by kind and count, with the meeting ids. --dry-run says what would be removed and writes nothing. No command brings a removed person back, so copy the database named in meta.dbPath first if you may want them back.", examples: ["transcriber-cli speakers remove-person 'Ada Synthetic' --dry-run", "transcriber-cli speakers remove-person person:00000000-0000-0000-0000-000000000000"]),
            .init(name: "speakers review run", usage: "transcriber-cli speakers review run [--limit <n>] [--allow-download] [--dry-run] [--db-path <path>] [--support-dir <dir>]", summary: "Listen again to kept recordings and store suggestions from stored voices. Names nothing. Progress lines go to stderr; Ctrl-C cancels, removes the rows of the run and exits 130. The speaker model is never downloaded without --allow-download.", examples: ["transcriber-cli speakers review run --dry-run", "transcriber-cli speakers review run --limit 10"]),
            .init(name: "speakers review list", usage: "transcriber-cli speakers review list [--db-path <path>] [--support-dir <dir>]", summary: "List review batches with their meetings, voice prints and suggested and applied counts. Read-only.", examples: ["transcriber-cli speakers review list"]),
            .init(name: "speakers review show", usage: "transcriber-cli speakers review show <batch-id> [--db-path <path>] [--support-dir <dir>]", summary: "Show the suggestions of one review batch with names and confidence. Read-only.", examples: ["transcriber-cli speakers review show <batch-id>"]),
            .init(name: "speakers review accept", usage: "transcriber-cli speakers review accept <batch-id> [--dry-run] [--db-path <path>] [--support-dir <dir>]", summary: "Accept every undecided suggestion of a review batch. The accepted names keep the batch, so review undo removes them too.", examples: ["transcriber-cli speakers review accept <batch-id> --dry-run"]),
            .init(name: "speakers review reject", usage: "transcriber-cli speakers review reject <batch-id> [--dry-run] [--db-path <path>] [--support-dir <dir>]", summary: "Reject every undecided suggestion of a review batch and remember each rejection.", examples: ["transcriber-cli speakers review reject <batch-id> --dry-run"]),
            .init(name: "speakers review undo", usage: "transcriber-cli speakers review undo <batch-id> [--dry-run] [--db-path <path>] [--support-dir <dir>]", summary: "Remove the rows of a review, the names it applied and the rejections made on its labels since it began. This undo has no undo.", examples: ["transcriber-cli speakers review undo <batch-id> --dry-run"]),
            .init(name: "dictionary list", usage: "transcriber-cli dictionary list [--query <text>] [--tag <tag> | --untagged] [--replacement with|plain] [--threshold strict|standard|loose] [--sort newest|oldest|az|za] [--limit <n>] [--support-dir <dir>]", summary: "List the dictionary words with the Dictionary screen's search, filters, sort, counts and tag counts. Read-only.", examples: ["transcriber-cli dictionary list --query kube", "transcriber-cli dictionary list --tag client --sort az"]),
            .init(name: "dictionary show", usage: "transcriber-cli dictionary show <word-or-id> [--support-dir <dir>]", summary: "Show one dictionary word by its id or its text. Read-only.", examples: ["transcriber-cli dictionary show Kubernetes"]),
            .init(name: "dictionary add", usage: "transcriber-cli dictionary add <word>... [--replacement <text>] [--threshold <70-95>] [--tag <tag>]... [--dry-run] [--support-dir <dir>]", summary: "Add words to config.json. Refuses a word already present and a threshold outside 70 to 95. Makes a dated backup, tells a running Skilled Transcriber and prints before, after and verified.", examples: ["transcriber-cli dictionary add Kubernetes --dry-run", "transcriber-cli dictionary add Kubernetes --replacement Kubernetes --tag work"]),
            .init(name: "dictionary edit", usage: "transcriber-cli dictionary edit <word-or-id>... [--replacement <text> | --clear-replacement] [--threshold <70-95>] [--add-tag <tag>]... [--remove-tag <tag>]... [--rename <text>] [--dry-run] [--support-dir <dir>]", summary: "Change words in config.json, keeping their ids. --rename takes one word. Makes a dated backup and prints before, after and verified.", examples: ["transcriber-cli dictionary edit Kubernetes --threshold 90 --dry-run"]),
            .init(name: "dictionary remove", usage: "transcriber-cli dictionary remove <word-or-id>... [--dry-run] [--support-dir <dir>]", summary: "Remove words from config.json. Makes a dated backup and prints before, after and verified.", examples: ["transcriber-cli dictionary remove Kubernetes --dry-run"]),
            .init(name: "dictionary import", usage: "transcriber-cli dictionary import <file> [--dry-run] [--support-dir <dir>]", summary: "Merge a portable dictionary file or a Skilled Transcriber config.json as the Dictionary screen's import does, with added, updated, skipped and adjusted counts.", examples: ["transcriber-cli dictionary import words.json --dry-run"]),
            .init(name: "dictionary export", usage: "transcriber-cli dictionary export [--output <new-file>] [--dry-run] [--support-dir <dir>]", summary: "Write the Dictionary screen's portable JSON file to a new path, or return its words in data.words. Never changes config.json.", examples: ["transcriber-cli dictionary export", "transcriber-cli dictionary export --output words.json"]),
            .init(name: "dictionary apply", usage: "transcriber-cli dictionary apply (--text <text> | --stdin | --meeting <id>) [--only-changed] [--db-path <path>] [--support-dir <dir>]", summary: "List what the dictionary would replace in a text or a meeting transcript, line by line. Saves nothing.", examples: ["transcriber-cli dictionary apply --text \"we deployed kubernetes\"", "transcriber-cli dictionary apply --meeting 42 --only-changed"]),
        ] + FoldersCommand.specEntries + UICommand.specEntries + MeetingsEndCommandSpec.entries + ConnectorCommand.specEntries)
    }
}

// MARK: - 24. SPEC COMMAND
struct SpecCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "spec", abstract: "Show all commands, usage, and examples as JSON.")
    @OptionGroup var global: GlobalOptions
    func run() throws {
        let context = CLIContext(options: global)
        emitSuccess(command: "transcriber-cli spec", data: TranscriberCLI.specPayload(), dbPath: context.databaseURL)
    }
}

// MARK: - 25. INFO COMMAND
struct InfoCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "info", abstract: "Show resolved support and database paths.")
    @OptionGroup var global: GlobalOptions

    struct Payload: Encodable {
        let supportDirectory: String
        let databasePath: String
        let databaseExists: Bool
        let appBundlePath: String?
        let executablePath: String
        let schemaVersion = 1
    }

    func run() throws {
        let context = CLIContext(options: global)
        emitSuccess(
            command: "transcriber-cli info",
            data: Payload(
                supportDirectory: context.supportDirectory.path,
                databasePath: context.databaseURL.path,
                databaseExists: context.store.databaseExists,
                appBundlePath: appBundlePath(),
                executablePath: URL(fileURLWithPath: CommandLine.arguments[0]).standardizedFileURL.path
            ),
            dbPath: context.databaseURL
        )
    }
}

// MARK: - 26. MEETINGS COMMAND
struct MeetingsCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "meetings", abstract: "Inspect and update Skilled Transcriber meetings.", subcommands: [MeetingsListCommand.self, MeetingsGetCommand.self, MeetingsUpdateNotesCommand.self, MeetingsSearchCommand.self, MeetingsRepairTranscriptCommand.self, MeetingsSignalsCommand.self, MeetingsSplitCommand.self])
}

// MARK: - 27. MEETINGS LIST COMMAND
struct MeetingsListCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "list", abstract: "List recent meetings.")
    @OptionGroup var global: GlobalOptions
    @Option(name: .long, help: "Maximum number of meetings to return.") var limit: Int = 10
    @Option(name: .long, help: "Restrict results to a specific folder ID.") var folderID: Int64?

    func run() throws {
        let context = CLIContext(options: global)
        guard limit > 0 else {
            throw CLIError.invalidInput("--limit must be greater than zero.", fix: "Pass a positive integer such as --limit 10.")
        }
        if !context.store.databaseExists {
            emitSuccess(command: "transcriber-cli meetings list", data: [MeetingListRow](), dbPath: context.databaseURL, warnings: ["No Skilled Transcriber database exists at the resolved path."])
            return
        }
        let (rows, warnings) = try withMigration(context) {
            try context.store.recentMeetings(limit: limit, folderID: folderID).map(MeetingListRow.init)
        }
        emitSuccess(command: "transcriber-cli meetings list", data: rows, dbPath: context.databaseURL, warnings: warnings)
    }
}

// MARK: - 28. MEETINGS GET COMMAND
struct MeetingsGetCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "get", abstract: "Return a full meeting record.")
    @OptionGroup var global: GlobalOptions
    @Argument(help: "Meeting ID") var id: Int64

    func run() throws {
        let context = CLIContext(options: global)
        try ensureDatabaseAvailable(context, command: "transcriber-cli meetings get")
        let (found, warnings) = try withMigration(context) { try context.store.meeting(id: id) }
        guard let meeting = found else {
            throw CLIError.notFound("No meeting exists with id \(id).", fix: "Run `transcriber-cli meetings list` to find a valid ID.")
        }
        let speakerNames = (try? context.store.speakerDisplayNames(meetingID: meeting.id)) ?? [:]
        emitSuccess(command: "transcriber-cli meetings get", data: MeetingDetailPayload(meeting, speakerNames: speakerNames), dbPath: context.databaseURL, warnings: warnings)
    }
}

// MARK: - 29. MEETINGS SEARCH COMMAND
struct MeetingsSearchCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "search", abstract: "Search meetings by words. Read-only.")
    @OptionGroup var global: GlobalOptions
    @Argument(help: "Words to find. Put a phrase in double quotes.") var query: String
    @Option(name: .long, help: "Maximum number of meetings to return, 1 to 50.") var limit: Int = 10
    @Option(name: .long, help: "Only meetings at or after this ISO-8601 time.") var from: String?
    @Option(name: .long, help: "Only meetings before this ISO-8601 time.") var until: String?

    /// Runs the search without touching the store or the schema, so a read-only
    /// database and a test-supplied context both work.
    static func rows(context: CLIContext, query: String, limit: Int, from: Date?, until: Date?) throws -> [MeetingSearchRow] {
        guard (1...50).contains(limit) else {
            throw CLIError.invalidInput("--limit must be between 1 and 50.", fix: "Pass a value such as --limit 10.")
        }
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else {
            throw CLIError.invalidInput("The search query is empty.", fix: "Pass the words to find, such as: transcriber-cli meetings search budget")
        }
        guard FileManager.default.fileExists(atPath: context.databaseURL.path) else {
            throw CLIError.databaseUnavailable(
                "No Skilled Transcriber database exists at \(context.databaseURL.path).",
                fix: "Check the --db path, or open Skilled Transcriber once so it creates the library."
            )
        }

        let hits: [GlobalSearchResult]
        do {
            let index = try GlobalSearchIndex(databaseURL: context.databaseURL, readOnly: true)
            hits = try index.search(GlobalSearchQuery(
                text: trimmedQuery,
                kinds: [.meeting],
                from: from ?? .distantPast,
                until: until ?? .distantFuture,
                limit: 200
            ))
        } catch {
            throw CLIError.notFound("The search index is not available.", fix: "Open Skilled Transcriber once so it builds the index, then retry.")
        }

        let terms = GlobalSearchIndex.searchTerms(for: trimmedQuery)
        func titleMatchesEveryTerm(_ hit: GlobalSearchResult) -> Bool {
            guard !terms.isEmpty else { return false }
            return terms.allSatisfy { hit.title.localizedCaseInsensitiveContains($0) }
        }

        // Full title matches come first, then the newest meeting, then the lowest source ID.
        let ordered = hits.sorted { lhs, rhs in
            let lhsTitle = titleMatchesEveryTerm(lhs)
            let rhsTitle = titleMatchesEveryTerm(rhs)
            if lhsTitle != rhsTitle { return lhsTitle }
            if lhs.date != rhs.date { return lhs.date > rhs.date }
            let lhsID = Int64(lhs.sourceID) ?? Int64.max
            let rhsID = Int64(rhs.sourceID) ?? Int64.max
            if lhsID != rhsID { return lhsID < rhsID }
            return lhs.sourceID < rhs.sourceID
        }

        return ordered.prefix(limit).compactMap { hit in
            guard let id = Int64(hit.sourceID) else { return nil }
            return MeetingSearchRow(id: id, title: hit.title, startTime: timestampString(hit.date), excerpt: hit.excerpt)
        }
    }

    func run() throws {
        let context = CLIContext(options: global)

        let fromDate: Date?
        if let from {
            guard let parsed = ISO8601DateFormatter().date(from: from) else {
                throw CLIError.invalidInput("--from must be an ISO-8601 date and time.", fix: "Use a value such as 2026-11-04T00:00:00Z.")
            }
            fromDate = parsed
        } else {
            fromDate = nil
        }

        let untilDate: Date?
        if let until {
            guard let parsed = ISO8601DateFormatter().date(from: until) else {
                throw CLIError.invalidInput("--until must be an ISO-8601 date and time.", fix: "Use a value such as 2026-11-04T00:00:00Z.")
            }
            untilDate = parsed
        } else {
            untilDate = nil
        }

        let rows = try Self.rows(context: context, query: query, limit: limit, from: fromDate, until: untilDate)
        emitSuccess(command: "transcriber-cli meetings search", data: rows, dbPath: context.databaseURL)
    }
}

// MARK: - 30. MEETINGS UPDATE NOTES COMMAND
struct MeetingsUpdateNotesCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "update-notes", abstract: "Replace stored meeting notes only.")
    @OptionGroup var global: GlobalOptions
    @Argument(help: "Meeting ID") var id: Int64
    @Flag(name: .long, help: "Read the new notes body from stdin.") var stdin = false
    @Option(name: .long, help: "Read the new notes body from a file.") var file: String?

    mutating func validate() throws {
        if stdin == (file != nil) {
            throw ValidationError("Use exactly one of --stdin or --file.")
        }
    }

    func run() throws {
        let context = CLIContext(options: global)
        try ensureDatabaseAvailable(context, command: "transcriber-cli meetings update-notes")
        let (existing, warnings) = try withMigration(context) { try context.store.meeting(id: id) }
        guard existing != nil else {
            throw CLIError.notFound("No meeting exists with id \(id).", fix: "Run `transcriber-cli meetings list` to find a valid ID.")
        }

        let notes: String
        if stdin {
            let data = FileHandle.standardInput.readDataToEndOfFile()
            notes = String(decoding: data, as: UTF8.self)
        } else if let file {
            notes = try String(contentsOfFile: file, encoding: .utf8)
        } else {
            throw CLIError.invalidInput("No notes source was provided.", fix: "Use --stdin or --file <path>.")
        }

        let trimmed = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw CLIError.invalidInput("Meeting notes cannot be empty.", fix: "Provide a non-empty markdown or plain text notes body.")
        }

        try context.store.updateMeetingNotes(id: id, formattedNotes: notes)
        TranscriberNotifications.postDataDidChange()

        guard let updated = try context.store.meeting(id: id) else {
            throw CLIError.databaseError("The meeting was updated but could not be reloaded.")
        }
        let speakerNames = (try? context.store.speakerDisplayNames(meetingID: updated.id)) ?? [:]
        emitSuccess(command: "transcriber-cli meetings update-notes", data: MeetingDetailPayload(updated, speakerNames: speakerNames), dbPath: context.databaseURL, warnings: warnings)
    }
}

// MARK: - 30b. MEETINGS REPAIR TRANSCRIPT COMMAND
enum RepairTranscriptMode: String, ExpressibleByArgument, CaseIterable {
    case filter
    case recording

    var repairMode: MeetingTranscriptRepairMode {
        switch self {
        case .filter: return .filter
        case .recording: return .recording
        }
    }
}

struct MeetingsRepairTranscriptCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "repair-transcript",
        abstract: "Remove microphone bleed from a stored meeting transcript after a backup."
    )
    @OptionGroup var global: GlobalOptions
    @Argument(help: "Meeting ID") var id: Int64
    @Flag(name: .customLong("dry-run"), help: "Show the counts without writing anything.") var dryRun = false
    @Flag(name: .customLong("apply"), help: "Write one backup and one transcript change.") var apply = false
    @Option(name: .long, help: "Repair mode: filter or recording.") var mode: RepairTranscriptMode = .filter
    @Option(name: .long, help: "Overlap ratio between 0.4 and 0.9.") var threshold: Double = 0.6
    @Flag(name: .long, help: "Apply a drop above 60 percent of microphone words.") var force = false

    mutating func validate() throws {
        if dryRun == apply {
            throw ValidationError("Use exactly one of --dry-run or --apply.")
        }
        guard (0.4...0.9).contains(threshold) else {
            throw ValidationError("The threshold must be between 0.4 and 0.9.")
        }
    }

    func run() async throws {
        let context = CLIContext(options: global)
        try ensureDatabaseAvailable(context, command: "transcriber-cli meetings repair-transcript")
        let warnings = migrationWarnings(context)
        let store = context.store
        let result: MeetingTranscriptRepairResult
        do {
            result = try await MeetingTranscriptRepair.repair(
                store: store,
                meetingID: id,
                request: MeetingTranscriptRepairRequest(
                    mode: mode.repairMode,
                    apply: apply,
                    threshold: threshold,
                    force: force
                ),
                supportDirectory: context.supportDirectory
            )
        } catch let error as MeetingTranscriptRepairError {
            throw Self.cliError(for: error)
        } catch {
            throw CLIError.databaseError(
                error.localizedDescription,
                fix: warnings.first ?? "Run `transcriber-cli spec` for valid usage."
            )
        }
        if result.applied {
            TranscriberNotifications.postDataDidChange()
        }
        emitSuccess(
            command: "transcriber-cli meetings repair-transcript",
            data: result,
            dbPath: context.databaseURL,
            warnings: warnings + [result.notice].compactMap { $0 }
        )
    }

    private static func cliError(for error: MeetingTranscriptRepairError) -> CLIError {
        let message = error.errorDescription ?? "The transcript repair was refused."
        let fix = error.recoverySuggestion
        switch error {
        case .meetingNotFound:
            return .notFound(message, fix: fix)
        default:
            return .invalidInput(message, fix: fix)
        }
    }
}

// MARK: - 31. DICTATIONS COMMAND
struct DictationsCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "dictations", abstract: "Inspect Skilled Transcriber dictations.", subcommands: [DictationsListCommand.self, DictationsGetCommand.self])
}

// MARK: - 32. DICTATIONS LIST COMMAND
struct DictationsListCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "list", abstract: "List recent dictations.")
    @OptionGroup var global: GlobalOptions
    @Option(name: .long, help: "Maximum number of dictations to return.") var limit: Int = 10

    func run() throws {
        let context = CLIContext(options: global)
        guard limit > 0 else {
            throw CLIError.invalidInput("--limit must be greater than zero.", fix: "Pass a positive integer such as --limit 10.")
        }
        if !context.store.databaseExists {
            emitSuccess(command: "transcriber-cli dictations list", data: [DictationListRow](), dbPath: context.databaseURL, warnings: ["No Skilled Transcriber database exists at the resolved path."])
            return
        }
        let (rows, warnings) = try withMigration(context) {
            try context.store.recentDictations(limit: limit).map(DictationListRow.init)
        }
        emitSuccess(command: "transcriber-cli dictations list", data: rows, dbPath: context.databaseURL, warnings: warnings)
    }
}

// MARK: - 33. DICTATIONS GET COMMAND
struct DictationsGetCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "get", abstract: "Return a full dictation record.")
    @OptionGroup var global: GlobalOptions
    @Argument(help: "Dictation ID") var id: Int64

    func run() throws {
        let context = CLIContext(options: global)
        try ensureDatabaseAvailable(context, command: "transcriber-cli dictations get")
        let (found, warnings) = try withMigration(context) { try context.store.dictation(id: id) }
        guard let dictation = found else {
            throw CLIError.notFound("No dictation exists with id \(id).", fix: "Run `transcriber-cli dictations list` to find a valid ID.")
        }
        emitSuccess(command: "transcriber-cli dictations get", data: DictationDetailPayload(dictation), dbPath: context.databaseURL, warnings: warnings)
    }
}

// MARK: - 34. MEETINGS END COMMAND SPEC
enum MeetingsEndCommandSpec {
    static let entries: [CommandSpecPayload.SpecCommand] = [
        .init(
            name: "meetings signals",
            usage: "transcriber-cli meetings signals [--bundle <id>] [--watch] [--seconds 120] [--follow-log] [--json]",
            summary: "Print the assertion names, mic clients, camera attribution, room state and default output state for a source. Read-only, prints no meeting title, URL text or file path.",
            examples: ["transcriber-cli meetings signals --bundle com.tinyspeck.slackmacgap --json", "transcriber-cli meetings signals --watch --seconds 120 --follow-log"]
        ),
        .init(
            name: "meetings split",
            usage: "transcriber-cli meetings split <id> (--at HH:mm:ss,... | --detect-silence [--min-silence 90]) [--dry-run | --apply] [--force]",
            summary: "Split one stored long recording into separate meetings at clock cuts or long silences. Dry run writes nothing; --apply writes one backup, one transaction, keeps the original .m4a and moves transcript lines by clock time.",
            examples: ["transcriber-cli meetings split 42 --at 00:20:00,00:40:00 --dry-run", "transcriber-cli meetings split 42 --detect-silence --apply"]
        ),
    ]
}

// MARK: - 35. MEETINGS SIGNALS COMMAND
struct MeetingsSignalsCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(commandName: "signals", abstract: "Print the call end signals for one source. Read-only.")
    @OptionGroup var global: GlobalOptions
    @Option(name: .long, help: "Bundle identifier to probe; when omitted, all processes are sampled and any browser meeting window reports a match.") var bundle: String?
    @Flag(name: .long, help: "Print one sample per second until --seconds passes.") var watch = false
    @Option(name: .long, help: "How long --watch keeps sampling.") var seconds: Double = 120
    @Flag(name: .long, help: "Also include the latest call_signal line from the detection log.") var followLog = false
    @Flag(name: .long, help: "Print the JSON envelope, which is the only format.") var json = false

    static func payload(
        probe: MeetingSignalProbe,
        bundle: String?,
        watch: Bool,
        seconds: Double,
        followLog: Bool,
        liveCallSignal: String? = nil
    ) async -> MeetingSignalsPayload {
        let samples = await MeetingsSignalsRunner.samples(
            probe: probe,
            bundle: bundle,
            watch: watch,
            seconds: seconds
        )
        return MeetingSignalsPayload(
            samples: samples,
            groups: MeetingsSignalsRunner.signalGroups,
            bundle: bundle,
            watch: watch,
            followLog: followLog,
            liveCallSignal: liveCallSignal
        )
    }

    func run() async throws {
        guard seconds > 0 else {
            throw CLIError.invalidInput("--seconds must be greater than zero.", fix: "Pass a positive number of seconds such as --seconds 120.")
        }
        _ = json
        let payload = await Self.payload(
            probe: MeetingSignalProbe.live(),
            bundle: bundle,
            watch: watch,
            seconds: seconds,
            followLog: followLog,
            liveCallSignal: followLog ? MeetingsSignalsRunner.latestCallSignalLine() : nil
        )
        emitSuccess(command: "transcriber-cli meetings signals", data: payload, dbPath: nil)
    }
}

// MARK: - 36. MEETINGS SPLIT COMMAND
struct MeetingsSplitCommand: ParsableCommand {
    static let configuration = CommandConfiguration(commandName: "split", abstract: "Split one stored long recording into separate meetings.")
    @OptionGroup var global: GlobalOptions
    @Argument(help: "Meeting ID") var id: Int64
    @Option(name: .long, help: "Comma separated cuts as HH:mm:ss.") var at: String?
    @Flag(name: .long, help: "Propose cuts at long silences.") var detectSilence = false
    @Option(name: .long, help: "Minimum silence in seconds for --detect-silence.") var minSilence: Double = 90
    @Flag(name: .long, help: "Print the plan and write nothing (the default).") var dryRun = false
    @Flag(name: .long, help: "Apply the split (--apply): writes one backup and one transaction.") var apply = false
    @Flag(name: .long, help: "Allow a cut that leaves under 60 seconds on a side.") var force = false

    static func payload(context: CLIContext, meetingID: Int64, request: MeetingSplitRequest) throws -> MeetingSplitPayload {
        do {
            return try MeetingsSplitRunner.run(meetingID: meetingID, request: request, store: context.store)
        } catch let error as MeetingSplitError {
            if case .meetingNotFound = error {
                throw CLIError.notFound(error.errorDescription ?? "", fix: error.cliFix)
            }
            throw CLIError.invalidInput(error.errorDescription ?? "", fix: error.cliFix)
        }
    }

    func run() throws {
        guard !(dryRun && apply) else {
            throw CLIError.invalidInput("Choose one of --dry-run or --apply.", fix: "Run with --dry-run to inspect the plan, or --apply to write it.")
        }
        let request = try MeetingsSplitRunner.request(
            at: at,
            detectSilence: detectSilence,
            minSilence: minSilence,
            apply: apply,
            force: force
        )
        let context = CLIContext(options: global, readOnly: !request.apply)
        try ensureDatabaseAvailable(context, command: "transcriber-cli meetings split")
        // The dry run reads any library. A split writes into tables an older one does not have yet.
        let warnings = request.apply ? migrationWarnings(context) : []
        let payload = try Self.payload(context: context, meetingID: id, request: request)
        if payload.changed {
            TranscriberNotifications.postDataDidChange()
        }
        emitSuccess(command: "transcriber-cli meetings split", data: payload, dbPath: context.databaseURL, warnings: warnings)
    }
}
