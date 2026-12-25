// ───────────────────────────────────────────────────────────────
// MODULE: Sidebar State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of the sidebar, for the screenshot reference. Every
// name, title and address in them is invented.
import Foundation
import TranscriberCore
@testable import TranscriberApp

@MainActor
enum SidebarStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    static func screens() -> [Shot] {
        picture("23v-sidebar-deep-tree", "Three folder levels: Design reviews with 14 meetings one level deep and with 10 as a folded parent, a very long name, 128 meetings in one folder and the selected folder") { fixture in
            fixture.showFolderBrowser(.columns, folder: "Workshops")
            let folded = seedDeepTree(fixture)
            fixture.sidebarRenderState = SidebarRenderState(collapsedFolderIDs: [folded])
        }
        + picture("23x-sidebar-live-many-folders", "A meeting of over an hour with a long title records while thirty folders cut the list above Settings: the title is cut at the pill edge, the state word and the clock stand whole") { fixture in
            fixture.showToday()
            seedManyFolders(fixture)
            fixture.startLiveCapture()
            fixture.meetingRecordingElapsedText = "1:21:09"
            retitleRecording(fixture, "Halvik launch standup with the Quillet design partners")
        }
        + picture("23y-sidebar-paused", "A paused recording: the amber word Paused and the standing clock beside Stop") { fixture in
            fixture.showToday()
            fixture.startLiveCapture()
            fixture.appState.isMeetingRecordingPaused = true
        }
        + picture("23w-sidebar-focus-cut-list", "Thirty folders cut the list and the keyboard holds the last one, which the list scrolls to its lower edge over Templates standing whole and bright above More below") { fixture in
            fixture.showToday()
            seedManyFolders(fixture)
            fixture.sidebarRenderState = SidebarRenderState(focusedFolderID: 9_130)
        }
        + picture("23w-sidebar-focus-cut-list-top", "The same list scrolled into its middle, the keyboard on the first row clear of the top fade, its ring whole") { fixture in
            fixture.showToday()
            seedManyFolders(fixture)
            fixture.sidebarRenderState = SidebarRenderState(focusedFolderID: 9_112, focusMovesUp: true)
        }
        + picture("23y-sidebar-paused-and-processing", "A paused recording beside a meeting that processes: the amber Paused pill, and the processing pill under Start meeting") { fixture in
            fixture.showToday()
            fixture.startLiveCapture()
            fixture.appState.isMeetingRecordingPaused = true
            // The processing meeting is the one whose recording ended, so pill, card and row
            // all read Processing for it.
            fixture.appState.meetingProcessingStageByMeeting[fixture.processingMeetingID] = .transcribingAudio
        }
        + picture("23y-sidebar-processing", "A meeting that only processes: its pill stands under Start meeting, which stays usable") { fixture in
            fixture.showToday()
            // A meeting whose recording ended processes; one still open would read Interrupted.
            fixture.appState.meetingProcessingStageByMeeting[fixture.processingMeetingID] = .transcribingAudio
        }
        // Tall enough that the Dictations row under the pointer is in view at 150 percent too.
        + picture("23z-sidebar-hover", "The pointer on Dictations, whose key takes the place of its count, and on a folder, which shows its grip",
                  size: NSSize(width: 1225, height: 960)) { fixture in
            fixture.showFolderBrowser(.columns)
            fixture.sidebarRenderState = SidebarRenderState(hoveredTab: .dictations, hoveredFolderID: fixture.folderID("Hiring"))
        }
        + picture("23ae-sidebar-long-folder-name", "The pointer rests on a folder whose name is cut: the whole name and the folders above it stand beside the row, past the edge of the sidebar") { fixture in
            fixture.showFolderBrowser(.columns, folder: "Workshops")
            _ = seedDeepTree(fixture)
            fixture.sidebarRenderState = SidebarRenderState(hoveredFolderID: 9_003)
        }
        + picture("23p-sidebar-live-rail-long", "The rail while a meeting of over an hour records: the whole clock in the pill and Stop below it",
                  size: NSSize(width: 740, height: 900)) { fixture in
            fixture.sidebarPresentation.update(isCompact: true)
            fixture.showToday()
            fixture.startLiveCapture()
            fixture.meetingRecordingElapsedText = "1:21:09"
        }
        + picture("23aa-sidebar-capture-first", "Capture above Library: Dictations and Insights draw first, then the Library rows, with Chat and Terminal under App and Settings at the foot") { fixture in
            fixture.showFolderBrowser(.columns)
            fixture.sidebarRenderState = SidebarRenderState(sidebarOrder: savedOrder([.capture, .library, .app]))
        }
        + picture("23ab-sidebar-app-first", "App on top: Chat and Terminal draw before Library and Capture, with Settings remaining at the foot") { fixture in
            fixture.showToday()
            fixture.sidebarRenderState = SidebarRenderState(sidebarOrder: savedOrder([.app, .library, .capture]))
        }
        + picture("23ac-sidebar-section-drag", "A section mid-drag: the pointer is in the lower half of Capture and the row-style mark stands below the whole section") { fixture in
            fixture.showFolderBrowser(.columns)
            fixture.sidebarRenderState = SidebarRenderState(
                sidebarOrder: savedOrder([.library, .capture, .app]),
                sectionDrop: SidebarSectionDropRenderState(section: .capture, after: true)
            )
        }
        + picture("23ad-sidebar-capture-first-rail", "The rail with Capture first: Dictations and Insights lead the scrolling icons, then Library and App, with Settings pinned at the foot",
                  size: NSSize(width: 740, height: 900)) { fixture in
            fixture.sidebarPresentation.update(isCompact: true)
            fixture.showToday()
            fixture.sidebarRenderState = SidebarRenderState(sidebarOrder: savedOrder([.capture, .library, .app]))
        }
    }

    static func components() -> [Shot] { [] }

    private static func savedOrder(_ sections: [SidebarSection]) -> String {
        SidebarOrder.encode(SidebarOrder.defaults, sectionOrder: sections)
    }

    /// One state, drawn at the zoom the run asks for.
    private static func picture(_ name: String, _ state: String, size: NSSize = NSSize(width: 1225, height: 800),
                                prepare: @escaping (Fixture) -> Void) -> [Shot] {
        [Shot(name: name, state: state, size: size, prepare: prepare, view: { $0.dashboard })]
    }

    /// Folders that live in the published state alone, so the next sync of the fixture drops them.
    /// Each counts the published meetings filed in it and in the folders under it, as the app
    /// counts, so the sidebar never claims a count the folder column does not show.
    private static func publish(_ fixture: Fixture, _ folders: [(id: Int64, name: String, parent: Int64?)]) {
        fixture.appState.folders = folders.map { MeetingFolder(id: $0.id, name: $0.name, parentID: $0.parent, createdAt: "") }
        var direct: [Int64: Int] = [:]
        for folderID in fixture.appState.folderBrowserMeetings.compactMap(\.folderID) { direct[folderID, default: 0] += 1 }
        func count(_ id: Int64) -> Int {
            folders.filter { $0.parent == id }.reduce(direct[id] ?? 0) { $0 + count($1.id) }
        }
        fixture.appState.meetingCountsByFolder = Dictionary(uniqueKeysWithValues: folders.map { ($0.id, count($0.id)) })
    }

    /// Adds meetings to the published rows of one folder, older than any the fixture seeded, so no
    /// list of the day or of the open folder draws them.
    private static func publishMeetings(_ fixture: Fixture, _ count: Int, in folderID: Int64) {
        let oldest = fixture.appState.folderBrowserMeetings.map(\.startTime).min() ?? ""
        let next = 900_000 + Int64(fixture.appState.folderBrowserMeetings.count)
        fixture.appState.folderBrowserMeetings += (0..<Int64(count)).map { offset in
            FolderMeetingRow(id: next + offset, title: "Example review", startTime: oldest,
                             durationSeconds: 1_800, folderID: folderID)
        }
        fixture.appState.totalMeetingCount += count
    }

    /// Lives in the published state alone, as the folders do.
    private static func retitleRecording(_ fixture: Fixture, _ title: String) {
        fixture.appState.folderBrowserMeetings = fixture.appState.folderBrowserMeetings.map { row in
            guard row.id == fixture.recordingMeetingID else { return row }
            return FolderMeetingRow(id: row.id, title: title, startTime: row.startTime,
                                    durationSeconds: row.durationSeconds, folderID: row.folderID)
        }
    }

    /// Returns the folder the picture folds. The open folder sits inside it and keeps the meetings
    /// the fixture filed there, which are all that folder counts.
    private static func seedDeepTree(_ fixture: Fixture) -> Int64 {
        let open = fixture.appState.selectedFolderID ?? 9_004
        publishMeetings(fixture, 114, in: 9_001)
        publishMeetings(fixture, 5, in: 9_002)
        publishMeetings(fixture, 9, in: 9_003)
        publish(fixture, [
            (9_001, "Client projects", nil),
            (9_002, "Design reviews", 9_001),
            (9_003, "Quarterly partner workshops and follow-ups", 9_002),
            (9_005, "Studio", nil),
            (9_006, "Design reviews", 9_005),
            (open, "Workshops", 9_006),
        ])
        return 9_006
    }

    /// Thirty folders that cut the sidebar list above Settings. No seeded meeting is filed in one
    /// of them, so each reads the same empty count the app gives any empty folder, and the total
    /// stays the one the column reads.
    private static func seedManyFolders(_ fixture: Fixture) {
        publish(fixture, (1...30).map { index in (Int64(9_100 + index), "Project \(index)", nil) })
    }
}
