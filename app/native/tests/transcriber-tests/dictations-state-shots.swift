// ───────────────────────────────────────────────────────────────
// MODULE: Dictations State Shots
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// The pictures of the states of Dictations and Activity, for the screenshot reference. Every
// name, title and address in them is invented.
import AppKit
import Foundation
import SwiftUI
import Testing
import TranscriberCore
@testable import TranscriberApp

@MainActor
enum DictationsStateShots {
    typealias Shot = ScreenshotReferenceRenderTests.Shot

    private static let window = NSSize(width: 1225, height: 800)
    private static let short = NSSize(width: 1410, height: 690)
    private static let missing = "Zorvanex"

    static func screens() -> [Shot] {
        [
            page("15g-dictations-nothing-found", "Dictations searched for a word none holds: the word in the title, what to do and Clear search") { fixture in
                fixture.show(.dictations)
                fixture.listSearch = missing
            },
            noMicrophone(),
            own("15m-dictations-1410x690-150",
                "Dictations in a 1410 by 690 window at 150 percent with sixty dictations over three days, the list scrolled so one whole dictation row stands at the top under the pinned head at both zooms",
                size: short, zoom: .percent150, prepare: seedMany)
                .opening { _, window in
                    // Anchored to a row, not to a fraction of the scroll distance, so 100 and 150
                    // top the same dictation. The third row carrying these words stands realized
                    // at both zooms.
                    LibraryStateShots.scrollList(window, anchoringRow: "Move the design review to Friday.", occurrence: 2)
                },
            failedShot(),
            own("15h-dictations-many", "Sixty dictations over three days: every row in one form and every day heading with its first row", prepare: seedMany),
            own("15i-dictations-long", "One dictation of many lines among short ones: closed it stays one line") { fixture in
                seedMany(fixture)
                store(String(repeating: "The harbour lantern draft needs one more pass before the review on Friday. ", count: 14), at: SampleLibrary.base, in: fixture)
            },
            longOpen(),
            page("14-activity-1920", "Activity in a large window: the search row, figures and rows in one centred column", size: NSSize(width: 1920, height: 1080)) { fixture in
                fixture.show(.meetings)
                fixture.appState.meetingsActivity = .all
            },
            privacyOn(),
            rowMarks(),
        ]
    }

    /// A page over a library of its own with no microphone access: the recovery block stands in
    /// place of the list and names where the permission is granted.
    private static func noMicrophone() -> Shot {
        Shot(name: "15g3-dictations-no-microphone",
             state: "Dictations with no microphone access and an empty library: Microphone access is off, the sentence that says where to allow it and Open Microphone settings",
             size: window, view: { _ in
            guard let fixture = try? Fixture.make(empty: true) else {
                Issue.record("15g3-dictations-no-microphone has no library")
                return AnyView(EmptyView())
            }
            fixture.show(.dictations)
            fixture.appState.interactionPermissionSnapshot = InteractionPermissionSnapshot(
                microphone: false, accessibility: false, inputMonitoring: false, screenRecording: false)
            return fixture.dashboard
        })
    }

    /// The two failed recordings with the first folded open by the user's choice, so its reason
    /// and partial transcript show at every zoom.
    private static func failedShot() -> Shot {
        Shot(name: "15f-dictations-failed",
             state: "Two dictations that failed stand above the list, the first opened with its reason and what was heard, as a press on its caret leaves it",
             size: window, prepare: { fixture in
            fixture.show(.dictations)
            fixture.appState.failedDictations = failed
        }, view: { fixture in
            AnyView(fixture.dashboard.environment(\.failedDictationsChosenRow, failed[0].id))
        }).opening { fixture, _ in fixture.appState.failedDictations = failed }
    }

    /// The long dictation opened in place, so its whole text starts on the cleared row line.
    private static func longOpen() -> Shot {
        let text = String(repeating: "The harbour lantern draft needs one more pass before the review on Friday. ", count: 14)
        return Shot(name: "15j-dictations-long-open",
                    state: "The long dictation opened among the short ones: its whole text starts on the row line, on the baseline of the time and 76 u inside the plate",
                    size: window, view: { _ in
            guard let fixture = try? Fixture.make(empty: true) else {
                Issue.record("15j-dictations-long-open has no library")
                return AnyView(EmptyView())
            }
            seedMany(fixture)
            let id = store(text, at: SampleLibrary.base, in: fixture)
            fixture.show(.dictations)
            return AnyView(fixture.dashboard.environment(\.dictationsInitialExpanded, "dictation:\(id)"))
        })
    }

    /// Activity with privacy mode on: the privacy note stands under the figures line.
    private static func privacyOn() -> Shot {
        own("14c2-activity-privacy-on",
            "Activity with privacy mode on: the stats line with the privacy note under it and the activity rows below",
            tab: .meetings, prepare: { fixture in
            store("Book the rehearsal room for Thursday morning.", at: SampleLibrary.base.addingTimeInterval(-120), in: fixture)
            store("Send the revised rota to the team.", at: SampleLibrary.base.addingTimeInterval(-240), in: fixture)
        }, afterShow: { fixture in
            fixture.appState.meetingsActivity = .all
            fixture.appState.privateMode = true
        })
    }

    /// Two activity rows that carry the marks the row layout centres: a synced dictation's iOS
    /// badge beside its app chip, and a computer-use dictation with its own leading glyph and
    /// target application chip.
    private static func rowMarks() -> Shot {
        let mail = DictationTargetApplication(name: "Mail", bundleID: "com.example.mail")
        return own("14d-activity-row-marks",
                   "Activity rows with a synced dictation's iOS badge beside its app chip and a computer-use dictation with its own leading glyph and target app",
                   tab: .meetings, prepare: { fixture in
            store("Send the harbour notes to the design channel.", at: SampleLibrary.base.addingTimeInterval(-120),
                  source: "ios", targetAppName: "Notes", in: fixture)
            store("Move Friday's review to the small room.", at: SampleLibrary.base.addingTimeInterval(-240),
                  source: "cua", targetAppName: mail.name, targetAppBundleID: mail.bundleID, in: fixture)
        }, afterShow: { fixture in
            fixture.appState.meetingsActivity = .all
            fixture.appState.timelineTargetApplications = [mail]
        })
    }

    private static func page(_ name: String, _ state: String, size: NSSize = window, zoom: TranscriberZoomStep? = nil,
                             prepare: @escaping (Fixture) -> Void) -> Shot {
        .init(name: name, state: state, size: size, zoom: zoom, prepare: prepare, view: { $0.dashboard })
    }

    private static let failed = [
        FailedDictation(id: SampleLibrary.fixedID(91), startedAt: SampleLibrary.base, durationSeconds: 42, modelName: "Parakeet Unified",
                        failureMessage: "The model stopped before the text was ready.",
                        partialTranscript: "Send the harbour notes to"),
        FailedDictation(id: SampleLibrary.fixedID(92), startedAt: SampleLibrary.base.addingTimeInterval(-3_600), durationSeconds: 7,
                        modelName: "Parakeet Unified", failureMessage: "No speech was found in the recording."),
    ]

    /// A page over a library of its own, so its dictations reach no other picture.
    private static func own(_ name: String, _ state: String, tab: DashboardTab = .dictations,
                            size: NSSize = window, zoom: TranscriberZoomStep? = nil,
                            prepare: @escaping (Fixture) -> Void, afterShow: ((Fixture) -> Void)? = nil) -> Shot {
        Shot(name: name, state: state, size: size, zoom: zoom, view: { _ in
            guard let fixture = try? Fixture.make(empty: true) else {
                Issue.record("\(name) has no library")
                return AnyView(EmptyView())
            }
            prepare(fixture)
            fixture.show(tab)
            afterShow?(fixture)
            return fixture.dashboard
        })
    }

    @discardableResult
    private static func store(_ text: String, at start: Date, source: String = "dictation", targetAppName: String? = "Notes",
                              targetAppBundleID: String? = nil, in fixture: Fixture) -> Int64 {
        do {
            return try fixture.store.insertDictation(text: text, durationSeconds: 12, source: source,
                                                     targetAppName: targetAppName, targetAppBundleID: targetAppBundleID,
                                                     startedAt: start, endedAt: start.addingTimeInterval(12))
        } catch {
            Issue.record("a dictation was not saved: \(error)")
            return 0
        }
    }

    private static func seedMany(_ fixture: Fixture) {
        let lines = ["Move the design review to Friday.", "The export keeps its headings and every task has an owner now.", "Thanks, that works."]
        for index in 0..<60 {
            store(lines[index % lines.count], at: SampleLibrary.base.addingTimeInterval(Double(-index) * 4_300 - 60), in: fixture)
        }
    }

    static func components() -> [Shot] { [] }
}

extension ActivityHeaderTests {
    @Test("A Dictations day heading leaves with its first row")
    func dayHeadingLeavesWithFirstRow() throws {
        let source = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("sources/native-app/dictations-view.swift"), encoding: .utf8)
        let heading = try #require(source.range(of: "TranscriberListSectionHeader(title: group.header)"))
        let modifier = try #require(source.range(
            of: ".modifier(SidebarWholeRow(room: rem(TranscriberListMetrics.avatarRowHeight)))",
            range: heading.upperBound..<source.endIndex))
        let between = source[heading.upperBound..<modifier.lowerBound]
        #expect(between.count < 160)
        #expect(!between.contains("ForEach"))
    }
}
