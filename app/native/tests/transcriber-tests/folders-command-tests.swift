// ───────────────────────────────────────────────────────────────
// MODULE: Folders Command Tests
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
import Foundation
import SQLite3
import Testing
import TranscriberCore
@testable import TranscriberCLI
@testable import TranscriberApp

final class FoldersWriteProbe {
    let now = Date(timeIntervalSince1970: 1_800_000_700)
    var running = false
    var notices = 0
    var waits: [TimeInterval] = []
    var duringWait: (Int) -> Void = { _ in }
    var beforeSwap: () -> Void = {}
    var beforeWrite: () -> Void = {}

    var environment: FoldersWriteEnvironment {
        FoldersWriteEnvironment(
            now: { self.now },
            isTranscriberRunning: { self.running },
            wait: { seconds in
                self.waits.append(seconds)
                self.duringWait(self.waits.count)
            },
            postNotice: { self.notices += 1 },
            beforeSwap: { self.beforeSwap() },
            beforeWrite: { self.beforeWrite() }
        )
    }
}

private final class FolderNoticePoster: DictionaryChanges.Poster {
    struct Post: Equatable {
        let name: Notification.Name
        let object: String?
        let hasContent: Bool
        let deliverImmediately: Bool
    }

    private(set) var posts: [Post] = []

    func postNotificationName(_ name: Notification.Name, object: String?, userInfo: [AnyHashable: Any]?, deliverImmediately: Bool) {
        posts.append(Post(
            name: name,
            object: object,
            hasContent: object != nil || userInfo?.isEmpty == false,
            deliverImmediately: deliverImmediately
        ))
    }
}

@Suite("Folders command", .serialized)
struct FoldersCommandTests {
    private struct Fixture {
        let root: URL
        let store: DictationStore
        let global: GlobalOptions
        let configURL: URL
        let start = Date(timeIntervalSince1970: 1_775_000_000)

        init() throws {
            root = FileManager.default.temporaryDirectory
                .appendingPathComponent("transcriber-folders-cli-\(UUID().uuidString)", isDirectory: true)
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            let databaseURL = root.appendingPathComponent("transcriber.db")
            store = DictationStore(databaseURL: databaseURL)
            try store.migrateIfNeeded()
            global = try GlobalOptions.parse(["--db-path", databaseURL.path, "--support-dir", root.path])
            configURL = root.appendingPathComponent("config.json")
            try setOrder([])
        }

        func remove() { try? FileManager.default.removeItem(at: root) }

        func run<Value>(dryRun: Bool, _ body: (CLIContext) throws -> (Value, [String])) throws -> (Value, [String]) {
            try FoldersCLI.withContext(global: global, dryRun: dryRun, command: "transcriber-cli folders test", body: body)
        }

        func folder(_ name: String, parent: Int64? = nil) throws -> Int64 {
            try store.createFolder(name: name, parentID: parent)
        }

        func meeting(_ title: String, folderID: Int64? = nil) throws -> Int64 {
            try store.insertMeeting(
                title: title,
                calendarEventID: nil,
                startTime: start,
                endTime: start.addingTimeInterval(120),
                rawTranscript: "synthetic transcript",
                formattedNotes: "",
                micAudioPath: nil,
                systemAudioPath: nil,
                savedRecordingPath: root.appendingPathComponent("\(title).m4a").path,
                folderID: folderID
            )
        }

        func setOrder(_ order: [Int64]) throws {
            let ids = order.map(String.init).joined(separator: ", ")
            let text = """
            {
              "folder_order" : [
                \(ids)
              ],
              "sentinel" : {
                "value" : 2.50
              },
              "tail" : "SENTINEL-TAIL-0001"
            }

            """
            try Data(text.utf8).write(to: configURL)
        }

        func rules() throws -> URL {
            let url = root.appendingPathComponent("rules.json")
            let text = """
            {
              "filing_rules" : [
                {
                  "rule" : 7,
                  "folder" : "Old name",
                  "title_contains" : "RULE-TEXT-SECRET"
                }
              ]
            }

            """
            try Data(text.utf8).write(to: url)
            return url
        }

        func execute(_ sql: String) {
            var db: OpaquePointer?
            defer { sqlite3_close(db) }
            #expect(sqlite3_open(store.resolvedDatabaseURL.path, &db) == SQLITE_OK)
            #expect(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK)
        }

        func files(_ prefix: String) throws -> [URL] {
            try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
                .filter { $0.lastPathComponent.hasPrefix(prefix) }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
        }

        func mode(_ url: URL) throws -> Int {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            return try #require(attributes[.posixPermissions] as? Int)
        }
    }

    private func cliError(_ body: () throws -> Void) -> CLIError? {
        do {
            try body()
            return nil
        } catch let error as CLIError {
            return error
        } catch {
            Issue.record("Expected CLIError, got \(error)")
            return nil
        }
    }

    @Test("list includes every folder in a broken tree and counts direct and recursive meetings")
    func listIncludesBrokenTree() throws {
        let fixture = try Fixture()
        defer { fixture.remove() }
        let first = try fixture.folder("First")
        let second = try fixture.folder("Second")
        let child = try fixture.folder("Child", parent: first)
        let meeting = try fixture.meeting("Synthetic meeting", folderID: child)
        fixture.execute("UPDATE meeting_folders SET parent_id = \(second) WHERE id = \(first)")
        fixture.execute("UPDATE meeting_folders SET parent_id = \(first) WHERE id = \(second)")
        fixture.execute("UPDATE meeting_folders SET parent_id = 999 WHERE id = \(child)")
        try fixture.setOrder([second, first, child])

        let (payload, _) = try fixture.run(dryRun: true) { context in
            try FoldersCLI.list(context: context)
        }

        #expect(payload.before == payload.after)
        #expect(payload.folders?.count == 3)
        #expect(Set(payload.folders?.map(\.id) ?? []) == Set([first, second, child]))
        let row = try #require(payload.folders?.first(where: { $0.id == child }))
        #expect(row.directMeetingCount == 1)
        #expect(row.meetingCount == 1)
        #expect(payload.totalMeetingCount == 1)
        #expect(try fixture.store.meeting(id: meeting) != nil)
    }

    @Test("create predicts then writes one folder with a private dated backup and refuses bad names and parents")
    func createAndRefusals() throws {
        let fixture = try Fixture()
        defer { fixture.remove() }
        let probe = FoldersWriteProbe()
        let parent = try fixture.folder("Parent")
        let meeting = try fixture.meeting("TITLE-MUST-NOT-LEAK", folderID: parent)

        let (dry, _) = try fixture.run(dryRun: true) { context in
            try FoldersCLI.create(context: context, name: "  Child  ", parentID: parent, dryRun: true, environment: probe.environment)
        }
        #expect(dry.changed)
        #expect(!dry.written)
        #expect(dry.after.folders.count == 2)
        #expect(dry.backupPath == nil)
        #expect(try fixture.files("folders-backup-").isEmpty)

        let (payload, _) = try fixture.run(dryRun: false) { context in
            try FoldersCLI.create(context: context, name: "  Child  ", parentID: parent, dryRun: false, environment: probe.environment)
        }
        #expect(payload.written)
        #expect(payload.verified == true)
        #expect(payload.noticeCount == 1)
        #expect(payload.after.folders.last?.name == "Child")
        let backup = URL(fileURLWithPath: try #require(payload.backupPath))
        #expect(try fixture.mode(backup) == 0o600)
        let bytes = try Data(contentsOf: backup)
        #expect(!String(decoding: bytes, as: UTF8.self).contains("TITLE-MUST-NOT-LEAK"))
        #expect(try fixture.store.meeting(id: meeting) != nil)

        let duplicate = try #require(cliError {
            _ = try fixture.run(dryRun: false) { context in
                try FoldersCLI.create(context: context, name: " child ", parentID: parent, dryRun: false, environment: probe.environment)
            }
        })
        #expect(duplicate.exitCode == 4)
        #expect(duplicate.errorBody.fix?.contains("Choose another name") == true)
        let unknown = try #require(cliError {
            _ = try fixture.run(dryRun: false) { context in
                try FoldersCLI.create(context: context, name: "Other", parentID: 999, dryRun: false, environment: probe.environment)
            }
        })
        #expect(unknown.exitCode == 3)
        let empty = try #require(cliError {
            _ = try fixture.run(dryRun: false) { context in
                try FoldersCLI.create(context: context, name: "  ", parentID: nil, dryRun: false, environment: probe.environment)
            }
        })
        #expect(empty.exitCode == 4)
    }

    @Test("rename warns with only the filing rule number and refuses a sibling name")
    func renameWarningAndDuplicate() throws {
        let fixture = try Fixture()
        defer { fixture.remove() }
        let probe = FoldersWriteProbe()
        let folder = try fixture.folder("Old name")
        _ = try fixture.folder("Sibling")
        let rules = try fixture.rules()

        let (payload, warnings) = try fixture.run(dryRun: true) { context in
            try FoldersCLI.rename(
                context: context,
                id: folder,
                name: "New name",
                dryRun: true,
                filingRulesURL: rules,
                environment: probe.environment
            )
        }
        #expect(payload.warningRuleNumbers == [7])
        #expect(warnings.joined(separator: " ").contains("Filing rule 7"))
        #expect(!warnings.joined(separator: " ").contains("RULE-TEXT-SECRET"))
        #expect(!warnings.joined(separator: " ").contains("title_contains"))
        #expect(try fixture.store.listFolders().first(where: { $0.id == folder })?.name == "Old name")

        let duplicate = try #require(cliError {
            _ = try fixture.run(dryRun: false) { context in
                try FoldersCLI.rename(
                    context: context,
                    id: folder,
                    name: " sibling ",
                    dryRun: false,
                    filingRulesURL: nil,
                    environment: probe.environment
                )
            }
        })
        #expect(duplicate.exitCode == 4)
    }

    @Test("move accepts the present parent as a no-op and refuses cycles and duplicate destinations")
    func moveChecks() throws {
        let fixture = try Fixture()
        defer { fixture.remove() }
        let probe = FoldersWriteProbe()
        let parent = try fixture.folder("Parent")
        let child = try fixture.folder("Child", parent: parent)
        let other = try fixture.folder("Other")
        _ = try fixture.folder("Child", parent: other)

        let (noop, warnings) = try fixture.run(dryRun: false) { context in
            try FoldersCLI.move(context: context, id: child, parentID: parent, dryRun: false, environment: probe.environment)
        }
        #expect(!noop.changed)
        #expect(!noop.written)
        #expect(warnings.joined(separator: " ").contains("already has that parent"))

        let cycle = try #require(cliError {
            _ = try fixture.run(dryRun: false) { context in
                try FoldersCLI.move(context: context, id: parent, parentID: child, dryRun: false, environment: probe.environment)
            }
        })
        #expect(cycle.exitCode == 4)
        #expect(cycle.errorBody.fix?.contains("--top") == true)
        let duplicate = try #require(cliError {
            _ = try fixture.run(dryRun: false) { context in
                try FoldersCLI.move(context: context, id: child, parentID: other, dryRun: false, environment: probe.environment)
            }
        })
        #expect(duplicate.exitCode == 4)
    }

    @Test("file changes a whole list in one transaction and backs up only touched meeting placements")
    func fileAllOrNothing() throws {
        let fixture = try Fixture()
        defer { fixture.remove() }
        let probe = FoldersWriteProbe()
        let source = try fixture.folder("Source")
        let destination = try fixture.folder("Destination")
        let first = try fixture.meeting("FIRST-TITLE-SECRET", folderID: source)
        let second = try fixture.meeting("SECOND-TITLE-SECRET", folderID: source)

        let unknown = try #require(cliError {
            _ = try fixture.run(dryRun: false) { context in
                try FoldersCLI.file(
                    context: context,
                    meetingIDs: [first, 999],
                    folderID: destination,
                    dryRun: false,
                    environment: probe.environment
                )
            }
        })
        #expect(unknown.exitCode == 3)
        #expect(try fixture.store.meeting(id: first)?.folderID == source)
        #expect(try fixture.store.meeting(id: second)?.folderID == source)

        let (payload, _) = try fixture.run(dryRun: false) { context in
            try FoldersCLI.file(
                context: context,
                meetingIDs: [first, second],
                folderID: destination,
                dryRun: false,
                environment: probe.environment
            )
        }
        #expect(payload.written)
        #expect(payload.after.meetings.filter { $0.folderID == destination }.count == 2)
        let backup = URL(fileURLWithPath: try #require(payload.backupPath))
        let text = String(decoding: try Data(contentsOf: backup), as: UTF8.self)
        #expect(text.contains("\(first)"))
        #expect(text.contains("\(second)"))
        #expect(!text.contains("FIRST-TITLE-SECRET"))
        #expect(!text.contains("SECOND-TITLE-SECRET"))
        #expect(try fixture.mode(backup) == 0o600)
    }

    @Test("delete lists first and confirmation preserves every meeting and recording")
    func deleteListAndConfirm() throws {
        let fixture = try Fixture()
        defer { fixture.remove() }
        let probe = FoldersWriteProbe()
        let parent = try fixture.folder("Parent")
        let folder = try fixture.folder("Old name", parent: parent)
        let child = try fixture.folder("Child", parent: folder)
        let first = try fixture.meeting("First synthetic", folderID: folder)
        let second = try fixture.meeting("Second synthetic", folderID: folder)
        let recording = try #require(try fixture.store.meeting(id: first)?.savedRecordingPath)
        let rules = try fixture.rules()
        let before = try fixture.store.folderSnapshot()

        let (plan, warnings) = try fixture.run(dryRun: true) { context in
            try FoldersCLI.delete(
                context: context,
                id: folder,
                confirm: false,
                dryRun: false,
                filingRulesURL: rules,
                filingRulesArgument: "",
                environment: probe.environment
            )
        }
        #expect(plan.confirmationRequired)
        #expect(!plan.written)
        #expect(plan.deletePlan?.meetingCount == 2)
        #expect(plan.deletePlan?.meetingIDs == [first, second])
        #expect(plan.deletePlan?.subfolders == [FolderReparent(folderID: child, newParentID: parent)])
        #expect(plan.confirmationCommand?.contains("--confirm") == true)
        #expect(plan.warningRuleNumbers == [7])
        #expect(warnings.joined(separator: " ").contains("No meeting and no recording is deleted"))
        #expect(try fixture.store.folderSnapshot() == before)
        #expect(try fixture.files("folders-backup-").isEmpty)

        let (payload, _) = try fixture.run(dryRun: false) { context in
            try FoldersCLI.delete(
                context: context,
                id: folder,
                confirm: true,
                dryRun: false,
                filingRulesURL: rules,
                filingRulesArgument: "",
                environment: probe.environment
            )
        }
        #expect(payload.written)
        #expect(payload.verified == true)
        #expect(payload.noticeCount == 1)
        #expect(try fixture.store.listFolders().contains(where: { $0.id == folder }) == false)
        #expect(try fixture.store.listFolders().first(where: { $0.id == child })?.parentID == parent)
        #expect(try fixture.store.meeting(id: first)?.folderID == nil)
        #expect(try fixture.store.meeting(id: second)?.folderID == nil)
        #expect(try fixture.store.meeting(id: first)?.savedRecordingPath == recording)
        #expect(try fixture.store.meeting(id: second) != nil)
        #expect(try fixture.files("folders-backup-").count == 1)
    }

    @Test("delete moves a subfolder beside a folder with the same name, as the app does, and says so")
    func deleteWithAnEqualName() throws {
        let fixture = try Fixture()
        defer { fixture.remove() }
        let probe = FoldersWriteProbe()
        let folder = try fixture.folder("Old name")
        let child = try fixture.folder("Notes", parent: folder)
        let other = try fixture.folder("notes")

        for confirm in [false, true] {
            let (payload, warnings) = try fixture.run(dryRun: !confirm) { context in
                try FoldersCLI.delete(
                    context: context,
                    id: folder,
                    confirm: confirm,
                    dryRun: false,
                    filingRulesURL: nil,
                    filingRulesArgument: "",
                    environment: probe.environment
                )
            }
            #expect(payload.written == confirm)
            #expect(payload.deletePlan?.sameNameFolderIDs == [child])
            #expect(warnings.joined(separator: " ").contains("same name as a folder beside them"))
        }
        let left = try fixture.store.listFolders()
        #expect(left.map(\.id) == [child, other])
        #expect(left.allSatisfy { $0.parentID == nil })
    }

    @Test("reorder changes only folder_order and retries one overwritten write with both backups")
    func reorderAndRetry() throws {
        let fixture = try Fixture()
        defer { fixture.remove() }
        let first = try fixture.folder("First")
        let second = try fixture.folder("Second")
        let third = try fixture.folder("Third")
        try fixture.setOrder([first, second, third])
        let probe = FoldersWriteProbe()

        let (dry, _) = try fixture.run(dryRun: true) { context in
            try FoldersCLI.reorder(
                context: context,
                folderID: third,
                beforeID: first,
                afterID: nil,
                dryRun: true,
                environment: probe.environment
            )
        }
        #expect(dry.afterOrder == [third, first, second])
        #expect(!dry.written)
        #expect(try FolderOrderConfigFile.readBack(fixture.configURL) == [first, second, third])

        let (payload, _) = try fixture.run(dryRun: false) { context in
            try FoldersCLI.reorder(
                context: context,
                folderID: third,
                beforeID: first,
                afterID: nil,
                dryRun: false,
                environment: probe.environment
            )
        }
        #expect(payload.written)
        #expect(payload.verified == true)
        #expect(payload.afterOrder == [third, first, second])
        #expect(payload.noticeCount == 1)
        #expect(payload.configBackupPath != nil)
        #expect(payload.backupPath != nil)
        #expect(try FolderOrderConfigFile.readBack(fixture.configURL) == [third, first, second])
        let configText = String(decoding: try Data(contentsOf: fixture.configURL), as: UTF8.self)
        #expect(configText.contains("2.50"))
        #expect(configText.contains("SENTINEL-TAIL-0001"))

        try fixture.setOrder([first, second, third])
        let retryProbe = FoldersWriteProbe()
        retryProbe.running = true
        retryProbe.duringWait = { count in
            if count == 1 { try? fixture.setOrder([first, second, third]) }
        }
        let (retried, warnings) = try fixture.run(dryRun: false) { context in
            try FoldersCLI.reorder(
                context: context,
                folderID: third,
                beforeID: first,
                afterID: nil,
                dryRun: false,
                environment: retryProbe.environment
            )
        }
        #expect(retried.retried)
        #expect(retried.verified == true)
        #expect(retried.noticeCount == 2)
        #expect(retried.retryBackupPath != nil)
        #expect(retried.retryConfigBackupPath != nil)
        #expect(warnings.joined(separator: " ").contains("second time"))
        #expect(try FolderOrderConfigFile.readBack(fixture.configURL) == [third, first, second])
    }

    @Test("reorder refuses a target outside the siblings and fails loudly after two overwritten writes")
    func reorderRefusals() throws {
        let fixture = try Fixture()
        defer { fixture.remove() }
        let parent = try fixture.folder("Parent")
        let child = try fixture.folder("Child", parent: parent)
        let other = try fixture.folder("Other")
        try fixture.setOrder([parent, child, other])
        let probe = FoldersWriteProbe()
        let sibling = try #require(cliError {
            _ = try fixture.run(dryRun: false) { context in
                try FoldersCLI.reorder(
                    context: context,
                    folderID: child,
                    beforeID: other,
                    afterID: nil,
                    dryRun: false,
                    environment: probe.environment
                )
            }
        })
        #expect(sibling.exitCode == 4)

        let first = try fixture.folder("First")
        let second = try fixture.folder("Second")
        try fixture.setOrder([first, second])
        let overwritten = FoldersWriteProbe()
        overwritten.running = true
        overwritten.duringWait = { _ in try? fixture.setOrder([first, second]) }
        let failure = try #require(cliError {
            _ = try fixture.run(dryRun: false) { context in
                try FoldersCLI.reorder(
                    context: context,
                    folderID: second,
                    beforeID: first,
                    afterID: nil,
                    dryRun: false,
                    environment: overwritten.environment
                )
            }
        })
        #expect(failure.exitCode == 8)
        #expect(failure.errorBody.code == "config_overwritten")
        #expect(failure.errorBody.message.contains("First backups") == true)
        #expect(failure.errorBody.message.contains("Second backups") == true)
    }

    @MainActor
    @Test("relay takes the disk order, rereads folders and meetings and drops gone references without saving old state")
    func relayRefreshesAndReconciles() throws {
        let fixture = try Fixture()
        defer { fixture.remove() }
        let first = try fixture.folder("First")
        let second = try fixture.folder("Second")
        let meeting = try fixture.meeting("Synthetic meeting", folderID: second)
        try fixture.setOrder([first, second])
        let configStore = makeTestConfigStore(supportDirectory: fixture.root)
        let controller = TranscriberController(
            runtime: .init(repoRoot: fixture.root, menuIcon: nil, appIcon: nil, bundlePath: nil),
            dictationStore: fixture.store,
            configStore: configStore
        )
        controller.appState.selectedFolderID = second
        controller.appState.folderBrowserHistory = FolderBrowserHistory(
            location: .folder(second),
            back: [.folder(first)],
            forward: []
        )
        controller.appState.filingNotice = FilingNotice(title: "Synthetic", message: "Synthetic", failed: false) {}
        try fixture.store.deleteFolder(id: second)
        try fixture.setOrder([first])

        var deliver: DictionaryExternalChangeRelay.Handler?
        var refreshCount = 0
        let relay = DictionaryExternalChangeRelay(
            controller: controller,
            configURL: fixture.configURL,
            subscription: { handler in
                deliver = handler
                return NSObject()
            },
            cancellation: { _ in },
            folderSubscription: { handler in
                deliver = handler
                return NSObject()
            },
            folderRefresh: { current in
                refreshCount += 1
                let folders = try? fixture.store.listFolders()
                let meetings = try? fixture.store.recentMeetings()
                current.appState.folders = FolderTree.ordered(folders ?? [], order: [first])
                current.appState.meetingRows = meetings ?? []
            }
        )
        defer { relay.stop() }
        let handler = try #require(deliver)
        handler()

        #expect(refreshCount > 0)
        #expect(controller.config.folderOrder == [first])
        #expect(controller.appState.folders.map(\.id) == [first])
        #expect(controller.appState.selectedFolderID == nil)
        #expect(controller.appState.filingNotice == nil)
        #expect(controller.appState.folderBrowserHistory.location.folderID != second)
        #expect(controller.appState.meetingRows.contains(where: { $0.id == meeting }))
        controller.updateConfig { $0.soundEnabled.toggle() }
        #expect(try FolderOrderConfigFile.readBack(fixture.configURL) == [first])
    }

    @Test("spec lists every folder command and notices carry no content and speakers keep their backup advice")
    func specNoticeAndSpeakerBoundary() {
        let names = Set(TranscriberCLI.specPayload().commands.map(\.name))
        for name in [
            "folders list", "folders create", "folders rename", "folders move",
            "folders reorder", "folders file", "folders delete",
        ] {
            #expect(names.contains(name), "\(name)")
        }
        let poster = FolderNoticePoster()
        FolderChanges.postAcrossProcesses(through: poster)
        #expect(poster.posts == [
            FolderNoticePoster.Post(
                name: FolderChanges.crossProcessDidChange,
                object: nil,
                hasContent: false,
                deliverImmediately: true
            ),
        ])
        #expect(!SpeakerUndoNote.personRemovedBackup.contains("quit"))
        #expect(SpeakerUndoNote.personRemovedBackup.contains(".backup"))
    }
}
